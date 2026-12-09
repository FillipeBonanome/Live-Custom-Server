////////////////////////////////////////////////////////////////////////
// OpenTibia - an opensource roleplaying game
////////////////////////////////////////////////////////////////////////
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <http://www.gnu.org/licenses/>.
////////////////////////////////////////////////////////////////////////
#include "otpch.h"
#include "bestiary.h"

#include <iomanip>

#include "player.h"
#include "monsters.h"
#include "items.h"
#include "tools.h"
#include "configmanager.h"
#include "spells.h"
#include "combat.h"

extern ConfigManager g_config;
extern Monsters g_monsters;

//knowledge level needed to reveal each piece of information (clamped to the last level)
enum BestiaryReveal_t
{
	BESTIARY_REVEAL_BASIC = 1, //hitpoints, experience, suggested level
	BESTIARY_REVEAL_DEFENSE = 1, //armor, defense, speed
	BESTIARY_REVEAL_ELEMENTS = 2, //resistances and immunities
	BESTIARY_REVEAL_ATTACKS = 2, //attacks: element, damage, interval, range
	BESTIARY_REVEAL_LOOT = 3, //loot list
	BESTIARY_REVEAL_FULL = 4 //loot chances
};

//one damaging attack of a monster (the ones without damage in the file, scripts and named spells, are not listed)
struct BestiaryAttack
{
	const char* kind; //melee, ranged or area
	const char* element;
	int32_t minDamage, maxDamage;
	uint32_t interval, chance, range;
};

static const char* getAttackElement(CombatType_t type)
{
	switch(type)
	{
		case COMBAT_PHYSICALDAMAGE: return "physical";
		case COMBAT_ENERGYDAMAGE: return "energy";
		case COMBAT_EARTHDAMAGE: return "earth";
		case COMBAT_FIREDAMAGE: return "fire";
		case COMBAT_ICEDAMAGE: return "ice";
		case COMBAT_HOLYDAMAGE: return "holy";
		case COMBAT_DEATHDAMAGE: return "death";
		case COMBAT_DROWNDAMAGE: return "drown";
		case COMBAT_LIFEDRAIN: return "lifedrain";
		case COMBAT_MANADRAIN: return "manadrain";
		case COMBAT_HEALING: return "healing";
		default: break;
	}

	return "undefined";
}

//damage of the attacks with the monster rate (rateMonsterAttack) applied, the same numbers the monster level uses
static void collectAttacks(const MonsterType* mType, std::vector<BestiaryAttack>& out)
{
	const double rate = g_config.getDouble(ConfigManager::RATE_MONSTER_ATTACK);
	for(SpellList::const_iterator it = mType->spellAttackList.begin(); it != mType->spellAttackList.end() && out.size() < 20; ++it)
	{
		int32_t low = (int32_t)(std::abs(it->minCombatValue) * rate), high = (int32_t)(std::abs(it->maxCombatValue) * rate);
		if(low > high)
			std::swap(low, high);

		if(high <= 0)
			continue;

		BestiaryAttack attack;
		attack.element = "physical";
		attack.kind = "ranged";
		if(it->isMelee)
			attack.kind = "melee";
		else if(CombatSpell* spell = dynamic_cast<CombatSpell*>(it->spell))
		{
			if(Combat* combat = spell->getCombat())
			{
				attack.element = getAttackElement(combat->getCombatType());
				if(combat->hasArea())
					attack.kind = "area";
			}
		}

		attack.minDamage = low;
		attack.maxDamage = high;
		attack.interval = it->speed;
		attack.chance = it->chance;
		attack.range = it->range;
		out.push_back(attack);
	}
}

typedef std::vector<std::pair<std::string, uint32_t> > BestiaryLoot;

static void collectLoot(const LootItems& list, BestiaryLoot& out)
{
	for(LootItems::const_iterator it = list.begin(); it != list.end(); ++it)
	{
		//containers (backpacks, bags...) are not interesting, only what is inside of them
		if(!it->childLoot.empty())
		{
			collectLoot(it->childLoot, out);
			continue;
		}

		if(it->ids.empty())
			continue;

		const std::string& name = Item::items[it->ids[0]].name;
		if(!name.empty())
			out.push_back(std::make_pair(name, it->chance));
	}
}

void Bestiary::parseKillsList(const std::string& str, std::vector<uint32_t>& out)
{
	out.clear();
	std::string normalized = str;
	std::replace(normalized.begin(), normalized.end(), ';', ',');

	StringVec parts = explodeString(normalized, ",");
	for(StringVec::iterator it = parts.begin(); it != parts.end(); ++it)
	{
		int32_t value = atoi(trimString(*it).c_str());
		if(value > 0)
			out.push_back((uint32_t)value);
	}

	std::sort(out.begin(), out.end());
	out.erase(std::unique(out.begin(), out.end()), out.end());
}

void Bestiary::parsePointsList(const std::string& str, std::vector<uint32_t>& out)
{
	out.clear();
	std::string normalized = str;
	std::replace(normalized.begin(), normalized.end(), ';', ',');

	StringVec parts = explodeString(normalized, ",");
	for(StringVec::iterator it = parts.begin(); it != parts.end(); ++it)
	{
		int32_t value = atoi(trimString(*it).c_str());
		if(value > 0)
			out.push_back((uint32_t)value);
	}
}

bool Bestiary::load()
{
	parseKillsList(g_config.getString(ConfigManager::BESTIARY_KILLS_PER_LEVEL), defaultKillsPerLevel);
	if(defaultKillsPerLevel.empty())
	{
		std::clog << "[Warning - Bestiary::load] Invalid bestiaryKillsPerLevel, using default values." << std::endl;
		defaultKillsPerLevel.push_back(10);
		defaultKillsPerLevel.push_back(100);
		defaultKillsPerLevel.push_back(500);
		defaultKillsPerLevel.push_back(1000);
	}

	parsePointsList(g_config.getString(ConfigManager::BESTIARY_POINTS_PER_LEVEL), defaultPointsPerLevel);
	if(defaultPointsPerLevel.empty())
	{
		std::clog << "[Warning - Bestiary::load] Invalid bestiaryPointsPerLevel, using default values." << std::endl;
		defaultPointsPerLevel.push_back(1);
		defaultPointsPerLevel.push_back(2);
		defaultPointsPerLevel.push_back(3);
		defaultPointsPerLevel.push_back(5);
	}

	//"minExperience:multiplier, ..."
	pointsByExperience.clear();
	StringVec brackets = explodeString(g_config.getString(ConfigManager::BESTIARY_POINTS_BY_EXPERIENCE), ",");
	for(StringVec::iterator it = brackets.begin(); it != brackets.end(); ++it)
	{
		StringVec pair = explodeString(trimString(*it), ":");
		if(pair.size() != 2)
			continue;

		double multiplier = atof(trimString(pair[1]).c_str());
		int64_t minExperience = atoll(trimString(pair[0]).c_str());
		if(multiplier > 0 && minExperience >= 0)
			pointsByExperience.push_back(std::make_pair((uint64_t)minExperience, multiplier));
	}

	std::sort(pointsByExperience.begin(), pointsByExperience.end());

	monsters.clear();
	lastId = 0;

	StringVec missing;
	const Monsters::MonsterMap& all = g_monsters.getMonsters();
	for(Monsters::MonsterMap::const_iterator it = all.begin(); it != all.end(); ++it)
	{
		MonsterType* mType = it->second;
		if(!mType->bestiaryId)
		{
			missing.push_back(mType->name);
			continue;
		}

		//monsters registered under several names share the same file (and so the same id), that is fine
		BestiaryMap::const_iterator mit = monsters.find(mType->bestiaryId);
		if(mit == monsters.end())
			monsters[mType->bestiaryId] = mType;
		else if(asLowerCaseString(mit->second->name) != asLowerCaseString(mType->name))
		{
			std::clog << "[Warning - Bestiary::load] Duplicated monster id " << mType->bestiaryId << " ("
				<< mit->second->name << " and " << mType->name << ")." << std::endl;
		}

		lastId = std::max(lastId, mType->bestiaryId);
	}

	if(!missing.empty())
	{
		std::clog << "[Warning - Bestiary::load] " << missing.size() << " monster(s) without monsterId, they will not be counted: ";
		for(uint32_t i = 0; i < missing.size() && i < 10; ++i)
			std::clog << (i ? ", " : "") << missing[i];

		if(missing.size() > 10)
			std::clog << "...";

		std::clog << std::endl;
	}

	loadCategories();
	std::clog << "> Last registered bestiary monster id: " << lastId << " (next free id: " << (lastId + 1) << ")" << std::endl;
	return true;
}

MonsterType* Bestiary::getMonsterType(uint32_t id) const
{
	BestiaryMap::const_iterator it = monsters.find(id);
	if(it != monsters.end())
		return it->second;

	return NULL;
}

const std::vector<uint32_t>& Bestiary::getKillsPerLevel(const MonsterType* mType) const
{
	if(mType && !mType->bestiaryKills.empty())
		return mType->bestiaryKills;

	return defaultKillsPerLevel;
}

uint32_t Bestiary::getLevel(const MonsterType* mType, uint32_t kills) const
{
	const std::vector<uint32_t>& levels = getKillsPerLevel(mType);
	uint32_t level = 0;
	while(level < levels.size() && kills >= levels[level])
		++level;

	return level;
}

uint32_t Bestiary::getLevelPoints(const MonsterType* mType, uint32_t level) const
{
	if(!mType || !level)
		return 0;

	//the xml can set the exact points of each level (the last value is used for the levels after it)
	if(!mType->bestiaryPoints.empty())
		return mType->bestiaryPoints[std::min<uint32_t>(level, mType->bestiaryPoints.size()) - 1];

	double multiplier = 1.;
	for(std::vector<std::pair<uint64_t, double> >::const_iterator it = pointsByExperience.begin(); it != pointsByExperience.end(); ++it)
	{
		if(mType->experience < it->first)
			break;

		multiplier = it->second;
	}

	uint32_t base = defaultPointsPerLevel[std::min<uint32_t>(level, defaultPointsPerLevel.size()) - 1];
	return std::max<uint32_t>(1, (uint32_t)(base * multiplier + 0.5));
}

uint32_t Bestiary::getPointsUpToLevel(const MonsterType* mType, uint32_t level) const
{
	uint32_t points = 0;
	for(uint32_t i = 1; i <= level; ++i)
		points += getLevelPoints(mType, i);

	return points;
}

uint32_t Bestiary::getPoints(const Player* player) const
{
	uint32_t points = 0;
	const BestiaryKillMap& kills = player->getBestiaryKills();
	for(BestiaryKillMap::const_iterator it = kills.begin(); it != kills.end(); ++it)
	{
		const MonsterType* mType = getMonsterType(it->first);
		if(mType)
			points += getPointsUpToLevel(mType, getLevel(mType, it->second));
	}

	return points;
}

uint32_t Bestiary::getTotalPoints() const
{
	uint32_t points = 0;
	for(BestiaryMap::const_iterator it = monsters.begin(); it != monsters.end(); ++it)
		points += getPointsUpToLevel(it->second, getMaxLevel(it->second));

	return points;
}

double Bestiary::getExperienceMultiplier(const Player* player, const MonsterType* mType) const
{
	if(!mType->bestiaryId)
		return 1.;

	uint32_t level = getLevel(mType, player->getBestiaryKills(mType->bestiaryId));
	return 1. + level * g_config.getDouble(ConfigManager::BESTIARY_EXP_PER_LEVEL) / 100.;
}

std::string Bestiary::getProgress(const MonsterType* mType, uint32_t kills) const
{
	const std::vector<uint32_t>& levels = getKillsPerLevel(mType);
	uint32_t level = getLevel(mType, kills);

	std::stringstream ss;
	ss << mType->name << " [" << kills << "/";
	if(level < levels.size())
		ss << levels[level];
	else
		ss << "MAX";

	ss << "]";
	return ss.str();
}

void Bestiary::onKill(Player* player, const MonsterType* mType) const
{
	if(!mType->bestiaryId)
		return;

	uint32_t oldLevel = getLevel(mType, player->getBestiaryKills(mType->bestiaryId)),
		kills = player->addBestiaryKill(mType->bestiaryId), level = getLevel(mType, kills);
	if(level > oldLevel)
	{
		std::stringstream ss;
		ss << "Bestiary: your knowledge about " << mType->name << " is now level " << level << "/" << getMaxLevel(mType)
			<< " (+" << (level * g_config.getDouble(ConfigManager::BESTIARY_EXP_PER_LEVEL)) << "% experience from this creature, +" << getLevelPoints(mType, level) << " bestiary point(s)).";
		player->sendTextMessage(MSG_STATUS_CONSOLE_ORANGE, ss.str());
	}

	if(player->isBestiaryTracking())
		player->sendTextMessage(MSG_STATUS_CONSOLE_ORANGE, getProgress(mType, kills));
}

//"lookType,head,body,legs,feet,addons,itemClientId": the sprite of the monster for the OTClient (itemClientId is the sprite id of the item
//when the monster looks like an item, 0 otherwise)
static std::string getOutfitText(const MonsterType* mType)
{
	const Outfit_t& o = mType->outfit;
	std::stringstream ss;
	ss << o.lookType << "," << (int32_t)o.lookHead << "," << (int32_t)o.lookBody << "," << (int32_t)o.lookLegs << ","
		<< (int32_t)o.lookFeet << "," << (int32_t)o.lookAddons << "," << (o.lookTypeEx ? Item::items[o.lookTypeEx].clientId : 0);
	return ss.str();
}

//lower case, everything that is not a letter or a digit becomes a space, with a space at both ends: " giant spider " (whole word matching)
static std::string normalizeWords(const std::string& text)
{
	std::string out = " ";
	bool space = true;
	for(std::string::const_iterator it = text.begin(); it != text.end(); ++it)
	{
		unsigned char c = (unsigned char)*it;
		if(isalnum(c))
		{
			out += (char)tolower(c);
			space = false;
		}
		else if(!space)
		{
			out += ' ';
			space = true;
		}
	}

	if(!space)
		out += ' ';

	return out;
}

//reads data/XML/bestiary_categories.xml and gives every monster of the bestiary one category (see the comment of the file)
void Bestiary::loadCategories()
{
	categories.clear();
	categoryOfId.clear();

	xmlDocPtr doc = xmlParseFile(getFilePath(FILE_TYPE_XML, "bestiary_categories.xml").c_str());
	if(!doc)
	{
		std::clog << "[Warning - Bestiary::loadCategories] Cannot load bestiary_categories.xml." << std::endl;
		std::clog << getLastXMLError() << std::endl;
		return;
	}

	xmlNodePtr root = xmlDocGetRootElement(doc);
	if(xmlStrcmp(root->name, (const xmlChar*)"bestiaryCategories"))
	{
		std::clog << "[Error - Bestiary::loadCategories] Malformed bestiary_categories.xml." << std::endl;
		xmlFreeDoc(doc);
		return;
	}

	std::vector<std::vector<std::string> > keywords; //per category, normalized (" giant spider ")
	std::map<std::string, std::string> forced; //normalized monster name -> category name
	std::string strValue;
	for(xmlNodePtr p = root->children; p; p = p->next)
	{
		if(!xmlStrcmp(p->name, (const xmlChar*)"category"))
		{
			if(!readXMLString(p, "name", strValue) || strValue.empty())
				continue;

			categories.push_back(strValue);
			keywords.push_back(std::vector<std::string>());
			std::string list;
			if(readXMLString(p, "keywords", list))
			{
				StringVec parts = explodeString(list, ",");
				for(StringVec::const_iterator it = parts.begin(); it != parts.end(); ++it)
				{
					std::string word = normalizeWords(*it);
					if(word.length() > 2)
						keywords.back().push_back(word);
				}
			}
		}
		else if(!xmlStrcmp(p->name, (const xmlChar*)"monster"))
		{
			std::string name, category;
			if(readXMLString(p, "name", name) && readXMLString(p, "category", category))
				forced[normalizeWords(name)] = category;
		}
	}

	xmlFreeDoc(doc);

	//the category of the monsters that match nothing
	int32_t fallback = -1;
	for(uint32_t i = 0; i < categories.size(); ++i)
	{
		if(asLowerCaseString(categories[i]) == "other")
			fallback = i;
	}

	for(BestiaryMap::const_iterator it = monsters.begin(); it != monsters.end(); ++it)
	{
		std::string name = normalizeWords(it->second->name);
		int32_t found = -1;
		std::map<std::string, std::string>::const_iterator f = forced.find(name);
		if(f != forced.end())
		{
			for(uint32_t i = 0; i < categories.size(); ++i)
			{
				if(asLowerCaseString(categories[i]) == asLowerCaseString(f->second))
					found = i;
			}
		}

		for(uint32_t i = 0; found < 0 && i < categories.size(); ++i)
		{
			for(std::vector<std::string>::const_iterator k = keywords[i].begin(); k != keywords[i].end(); ++k)
			{
				if(name.find(*k) != std::string::npos)
				{
					found = i;
					break;
				}
			}
		}

		if(found < 0)
			found = fallback;

		if(found >= 0)
			categoryOfId[it->first] = found;
	}
}

int32_t Bestiary::getCategoryIndex(uint32_t bestiaryId) const
{
	std::map<uint32_t, uint32_t>::const_iterator it = categoryOfId.find(bestiaryId);
	return it != categoryOfId.end() ? (int32_t)it->second : -1;
}

std::string Bestiary::getCategory(uint32_t bestiaryId) const
{
	int32_t index = getCategoryIndex(bestiaryId);
	return index >= 0 ? categories[index] : std::string();
}

//kills of the player in the monsters of a category (names compared without case)
uint32_t Bestiary::getCategoryKills(const Player* player, const std::string& category) const
{
	int32_t index = -1;
	for(uint32_t i = 0; i < categories.size(); ++i)
	{
		if(asLowerCaseString(categories[i]) == asLowerCaseString(category))
			index = i;
	}

	if(index < 0)
		return 0;

	uint32_t kills = 0;
	const BestiaryKillMap& all = player->getBestiaryKills();
	for(BestiaryKillMap::const_iterator it = all.begin(); it != all.end(); ++it)
	{
		if(getCategoryIndex(it->first) == index)
			kills += it->second;
	}

	return kills;
}

struct BestiaryByExperience
{
	bool operator()(const MonsterType* a, const MonsterType* b) const
	{
		if(a->experience != b->experience)
			return a->experience < b->experience;

		return a->bestiaryId < b->bestiaryId;
	}
};

//data of the OTClient bestiary window (extended opcode 107):
//"overview" -> "O" / "T|discovered|total|points|totalPoints" / "C|category|discovered|total"
//"category|Name" -> "L|Name" and one line per monster of the category, easiest first:
//   "id|discovered|name|kills|level|maxLevel|nextKills|outfit" (an undiscovered monster has the name "???" and zeros: only its sprite is shown)
std::string Bestiary::getClientData(const Player* player, const std::string& request) const
{
	const BestiaryKillMap& kills = player->getBestiaryKills();
	std::stringstream ss;
	StringVec parts = explodeString(request, "|");
	if(parts.empty() || parts[0] != "category")
	{
		std::vector<uint32_t> total(categories.size(), 0), found(categories.size(), 0);
		//the sprite of each category card: its strongest discovered monster, or the weakest one when nothing was discovered yet
		std::vector<const MonsterType*> strongest(categories.size(), (const MonsterType*)NULL), weakest(categories.size(), (const MonsterType*)NULL);
		uint32_t discovered = 0;
		for(BestiaryMap::const_iterator it = monsters.begin(); it != monsters.end(); ++it)
		{
			int32_t index = getCategoryIndex(it->first);
			BestiaryKillMap::const_iterator kit = kills.find(it->first);
			bool known = kit != kills.end() && kit->second > 0;
			if(known)
				++discovered;

			if(index >= 0)
			{
				++total[index];
				if(known)
				{
					++found[index];
					if(!strongest[index] || it->second->experience > strongest[index]->experience)
						strongest[index] = it->second;
				}

				if(!weakest[index] || it->second->experience < weakest[index]->experience)
					weakest[index] = it->second;
			}
		}

		ss << "O\n" << "T|" << discovered << "|" << monsters.size() << "|" << getPoints(player) << "|" << getTotalPoints() << "\n";
		for(uint32_t i = 0; i < categories.size(); ++i)
		{
			if(total[i])
			{
				const MonsterType* sprite = strongest[i] ? strongest[i] : weakest[i];
				ss << "C|" << categories[i] << "|" << found[i] << "|" << total[i] << "|" << getOutfitText(sprite) << "\n";
			}
		}

		return ss.str();
	}

	std::string wanted = parts.size() > 1 ? asLowerCaseString(parts[1]) : "";
	std::vector<const MonsterType*> list;
	std::string title;
	for(uint32_t i = 0; i < categories.size(); ++i)
	{
		if(asLowerCaseString(categories[i]) == wanted)
			title = categories[i];
	}

	for(BestiaryMap::const_iterator it = monsters.begin(); it != monsters.end(); ++it)
	{
		int32_t index = getCategoryIndex(it->first);
		if(index >= 0 && categories[index] == title)
			list.push_back(it->second);
	}

	std::sort(list.begin(), list.end(), BestiaryByExperience());
	ss << "L|" << title << "\n";
	for(std::vector<const MonsterType*>::const_iterator it = list.begin(); it != list.end(); ++it)
	{
		const MonsterType* mType = *it;
		BestiaryKillMap::const_iterator kit = kills.find(mType->bestiaryId);
		uint32_t killCount = kit != kills.end() ? kit->second : 0;
		const std::vector<uint32_t>& levels = getKillsPerLevel(mType);
		uint32_t level = getLevel(mType, killCount);
		std::stringstream line;
		line << mType->bestiaryId << "|" << (killCount > 0 ? 1 : 0) << "|";
		if(killCount > 0)
		{
			line << mType->name << "|" << killCount << "|" << level << "|" << levels.size() << "|"
				<< (level < levels.size() ? levels[level] : 0);
		}
		else
			line << "???|0|0|0|0";

		line << "|" << getOutfitText(mType) << "\n";
		if(ss.tellp() + (std::streamoff)line.str().length() > 12000)
		{
			ss << "TRUNC\n";
			break;
		}

		ss << line.str();
	}

	return ss.str();
}

//loot ids with the best chance of each item (containers are opened; an item that appears twice keeps the bigger chance)
static void collectLootIds(const LootItems& list, std::map<uint16_t, uint32_t>& out)
{
	for(LootItems::const_iterator it = list.begin(); it != list.end(); ++it)
	{
		if(!it->childLoot.empty())
		{
			collectLootIds(it->childLoot, out);
			continue;
		}

		if(it->ids.empty() || Item::items[it->ids[0]].name.empty())
			continue;

		uint32_t& chance = out[it->ids[0]];
		chance = std::max(chance, it->chance);
	}
}

//rarity group of a drop chance (percent): the client shows the items grouped by it
static const char* getLootTier(double percent)
{
	if(percent >= 5.)
		return "common";

	if(percent >= 1.)
		return "uncommon";

	if(percent >= 0.2)
		return "rare";

	return "veryrare";
}

//data of the OTClient bestiary sheet of a monster (extended opcode 108), one record per line:
//"D|name|id" / "S|outfit" / "K|kills|level|maxLevel|expBonus|points|maxPoints|killsToNext|killsPerLevel"
//"H|hitpoints" "E|experience" "N|suggestedLevel" / "A|armor|defense|speed" (? when not known yet) / "V|elementsKnown|lootKnown|chancesKnown|attacksKnown"
//"B|kind|element|min|max|intervalMs|chance|range" (one damaging attack; kind = melee, ranged or area)
//"R|element|percent" (positive = resistance, negative = weakness, 100 = immune) / "L|itemId|clientId|name|tier|chance" (chance in percent, -1 hidden)
std::string Bestiary::getDetailData(const Player* player, const MonsterType* mType, uint32_t suggestedLevel/* = 0*/) const
{
	const std::vector<uint32_t>& levels = getKillsPerLevel(mType);
	uint32_t kills = player->getBestiaryKills(mType->bestiaryId), level = getLevel(mType, kills), maxLevel = levels.size();
	const bool god = player->getAccess() >= 5;
	#define BESTIARY_KNOWS(reveal) (god || level >= std::min<uint32_t>(reveal, maxLevel))

	std::stringstream ss;
	ss << "D|" << mType->name << "|" << mType->bestiaryId << "\n";
	ss << "S|" << getOutfitText(mType) << "\n";
	ss << "K|" << kills << "|" << level << "|" << maxLevel << "|" << (level * g_config.getDouble(ConfigManager::BESTIARY_EXP_PER_LEVEL)) << "|"
		<< getPointsUpToLevel(mType, level) << "|" << getPointsUpToLevel(mType, maxLevel) << "|" << (level < maxLevel ? levels[level] - kills : 0) << "|";
	for(uint32_t i = 0; i < levels.size(); ++i)
		ss << (i ? "," : "") << levels[i];

	ss << "\n";
	const bool basic = BESTIARY_KNOWS(BESTIARY_REVEAL_BASIC), defense = BESTIARY_KNOWS(BESTIARY_REVEAL_DEFENSE),
		elements = BESTIARY_KNOWS(BESTIARY_REVEAL_ELEMENTS), attacks = BESTIARY_KNOWS(BESTIARY_REVEAL_ATTACKS),
		loot = BESTIARY_KNOWS(BESTIARY_REVEAL_LOOT), chances = god || (maxLevel > 0 && level >= maxLevel);
	if(basic)
	{
		ss << "H|" << mType->healthMax << "\n" << "E|" << mType->experience << "\n";
		if(suggestedLevel)
			ss << "N|" << suggestedLevel << "\n";
	}

	if(defense)
		ss << "A|" << mType->armor << "|" << mType->defense << "|" << mType->baseSpeed << "\n";
	else
		ss << "A|?|?|?\n";

	ss << "V|" << (elements ? 1 : 0) << "|" << (loot ? 1 : 0) << "|" << (chances ? 1 : 0) << "|" << (attacks ? 1 : 0) << "\n";
	if(attacks)
	{
		std::vector<BestiaryAttack> list;
		collectAttacks(mType, list);
		for(uint32_t i = 0; i < list.size(); ++i)
			ss << "B|" << list[i].kind << "|" << list[i].element << "|" << list[i].minDamage << "|" << list[i].maxDamage << "|"
				<< list[i].interval << "|" << list[i].chance << "|" << list[i].range << "\n";
	}

	static const struct {CombatType_t type; const char* name;} resists[] = {
		{COMBAT_PHYSICALDAMAGE, "physical"}, {COMBAT_ENERGYDAMAGE, "energy"}, {COMBAT_EARTHDAMAGE, "earth"},
		{COMBAT_FIREDAMAGE, "fire"}, {COMBAT_ICEDAMAGE, "ice"}, {COMBAT_HOLYDAMAGE, "holy"},
		{COMBAT_DEATHDAMAGE, "death"}, {COMBAT_DROWNDAMAGE, "drown"}
	};
	for(uint32_t i = 0; elements && i < sizeof(resists) / sizeof(resists[0]); ++i)
	{
		int32_t value = 0;
		ElementMap::const_iterator it = mType->elementMap.find(resists[i].type);
		if(it != mType->elementMap.end())
			value = it->second;

		if(mType->damageImmunities & (uint32_t)resists[i].type)
			value = 100;

		ss << "R|" << resists[i].name << "|" << std::min(100, value) << "\n";
	}

	std::map<uint16_t, uint32_t> lootIds;
	if(loot)
		collectLootIds(mType->lootItems, lootIds);

	for(std::map<uint16_t, uint32_t>::const_iterator it = lootIds.begin(); it != lootIds.end(); ++it)
	{
		const ItemType& type = Item::items[it->first];
		double percent = it->second * 100. / MAX_LOOTCHANCE;
		ss << "L|" << it->first << "|" << type.clientId << "|" << type.name << "|" << getLootTier(percent) << "|";
		if(chances)
			ss << std::fixed << std::setprecision(2) << percent << std::defaultfloat;
		else
			ss << -1;

		ss << "\n";
	}

	#undef BESTIARY_KNOWS
	return ss.str();
}

std::string Bestiary::getDescription(const Player* player, const MonsterType* mType, uint32_t suggestedLevel/* = 0*/) const
{
	const std::vector<uint32_t>& levels = getKillsPerLevel(mType);
	uint32_t kills = player->getBestiaryKills(mType->bestiaryId), level = getLevel(mType, kills), maxLevel = levels.size();
	double bonus = level * g_config.getDouble(ConfigManager::BESTIARY_EXP_PER_LEVEL);

	std::stringstream ss;
	ss << "Bestiary - " << mType->name << " (ID " << mType->bestiaryId << ")\n\n";
	if(player->isUsingOtclient())
		ss << "Sprite: " << getOutfitText(mType) << "\n";

	ss << "Kills: " << getProgress(mType, kills) << "\n";
	ss << "Knowledge level: " << level << "/" << maxLevel << "\n";
	ss << "Experience bonus: +" << bonus << "%\n";
	ss << "Bestiary points: " << getPointsUpToLevel(mType, level) << "/" << getPointsUpToLevel(mType, maxLevel) << "\n";
	ss << "Kills needed per level: ";
	for(uint32_t i = 0; i < levels.size(); ++i)
		ss << (i ? ", " : "") << levels[i];

	ss << "\n\n";
	// god (access 5): everything is revealed whatever the kills; the progress shown above stays the real one
	const bool god = player->getAccess() >= 5;
	if(!level && !god)
	{
		ss << "You know nothing about this creature yet. Defeat " << levels[0] << " of them to start learning.";
		return ss.str();
	}

	#define BESTIARY_KNOWS(reveal) (god || level >= std::min<uint32_t>(reveal, maxLevel))
	ss << "Hitpoints: " << mType->healthMax << "\n";
	ss << "Experience: " << mType->experience << "\n";
	if(suggestedLevel)
		ss << "Suggested level: " << suggestedLevel << "\n";

	if(BESTIARY_KNOWS(BESTIARY_REVEAL_DEFENSE))
	{
		ss << "Armor: " << mType->armor << "\n";
		ss << "Defense: " << mType->defense << "\n";
		ss << "Speed: " << mType->baseSpeed << "\n";
	}
	else
		ss << "Armor / Defense / Speed: ???\n";

	if(BESTIARY_KNOWS(BESTIARY_REVEAL_ELEMENTS))
	{
		std::stringstream elements;
		for(ElementMap::const_iterator it = mType->elementMap.begin(); it != mType->elementMap.end(); ++it)
		{
			if(!it->second)
				continue;

			elements << "  " << getCombatName(it->first) << ": ";
			if(it->second >= 100)
				elements << "immune";
			else if(it->second > 0)
				elements << it->second << "% resistant";
			else
				elements << -it->second << "% weak";

			elements << "\n";
		}

		static const struct {CombatType_t type; const char* name;} immunities[] = {
			{COMBAT_PHYSICALDAMAGE, "physical"}, {COMBAT_ENERGYDAMAGE, "energy"}, {COMBAT_EARTHDAMAGE, "earth"},
			{COMBAT_FIREDAMAGE, "fire"}, {COMBAT_ICEDAMAGE, "ice"}, {COMBAT_HOLYDAMAGE, "holy"},
			{COMBAT_DEATHDAMAGE, "death"}, {COMBAT_DROWNDAMAGE, "drown"}, {COMBAT_LIFEDRAIN, "life drain"},
			{COMBAT_MANADRAIN, "mana drain"}
		};
		for(uint32_t i = 0; i < sizeof(immunities) / sizeof(immunities[0]); ++i)
		{
			if(mType->damageImmunities & (uint32_t)immunities[i].type)
				elements << "  " << immunities[i].name << ": immune\n";
		}

		ss << "\nElemental properties:\n" << (elements.str().empty() ? "  none\n" : elements.str());

		std::vector<BestiaryAttack> attackList;
		collectAttacks(mType, attackList);
		ss << "\nAttacks:\n";
		if(attackList.empty())
			ss << "  no damaging attacks\n";

		for(uint32_t i = 0; i < attackList.size(); ++i)
		{
			const BestiaryAttack& attack = attackList[i];
			ss << "  " << attack.kind << " " << attack.element << " " << attack.minDamage << "-" << attack.maxDamage
				<< " (every " << std::fixed << std::setprecision(1) << attack.interval / 1000. << std::defaultfloat << "s, " << attack.chance << "%";
			if(attack.range)
				ss << ", range " << attack.range;

			ss << ")\n";
		}

		BestiaryLoot loot;
		const bool lootKnown = BESTIARY_KNOWS(BESTIARY_REVEAL_LOOT);
		if(lootKnown)
			collectLoot(mType->lootItems, loot);

		ss << "\nLoot:\n";
		if(!lootKnown)
			ss << "  ???\n";
		else if(loot.empty())
			ss << "  none\n";

		std::string footer;
		if(god)
			footer = "\nGod: every value is shown, regardless of your kills.";
		else if(level < maxLevel)
		{
			std::stringstream next;
			next << "\nNext level in " << (levels[level] - kills) << " kill(s).";
			footer = next.str();
		}
		else
			footer = "\nYou know everything about this creature.";

		// the text window message holds at most NETWORK_MAX_SIZE (15360) bytes: cut the loot list to fit
		const size_t limit = 12000 - footer.length() - 24; // 24 = room for the "... and N more" line
		bool chances = BESTIARY_KNOWS(BESTIARY_REVEAL_FULL);
		size_t shown = 0;
		for(BestiaryLoot::const_iterator it = loot.begin(); it != loot.end(); ++it, ++shown)
		{
			std::stringstream line;
			line << "  " << it->first;
			if(chances)
				line << " (" << std::fixed << std::setprecision(2) << (it->second * 100. / MAX_LOOTCHANCE) << "%)";

			line << "\n";
			if((size_t)ss.tellp() + line.str().length() > limit)
			{
				ss << "  ... and " << (loot.size() - shown) << " more\n";
				break;
			}

			ss << line.str();
		}

		ss << footer;
		#undef BESTIARY_KNOWS
		return ss.str();
	}

	ss << "\nElemental properties, attacks and loot: ???\n";
	if(god)
		ss << "\nGod: every value is shown, regardless of your kills.";
	else if(level < maxLevel)
		ss << "\nNext level in " << (levels[level] - kills) << " kill(s).";
	else
		ss << "\nYou know everything about this creature.";

	#undef BESTIARY_KNOWS
	return ss.str();
}

std::string Bestiary::getList(const Player* player) const
{
	const BestiaryKillMap& kills = player->getBestiaryKills();
	std::stringstream body;
	uint32_t discovered = 0;
	for(BestiaryMap::const_iterator it = monsters.begin(); it != monsters.end(); ++it)
	{
		BestiaryKillMap::const_iterator kit = kills.find(it->first);
		if(kit == kills.end() || !kit->second)
			continue;

		++discovered;
		const MonsterType* mType = it->second;
		const std::vector<uint32_t>& levels = getKillsPerLevel(mType);
		uint32_t level = getLevel(mType, kit->second);
		std::stringstream line;
		line << mType->name << "|" << kit->second << "|" << level << "|" << levels.size() << "|"
			<< (level < levels.size() ? levels[level] : 0) << "|" << getOutfitText(mType) << "\n";
		if(body.tellp() + (std::streamoff)line.str().length() < 12000)
			body << line.str();
	}

	std::stringstream ss;
	ss << "Bestiary list\n" << discovered << "|" << monsters.size() << "|" << getPoints(player) << "|" << getTotalPoints() << "\n" << body.str();
	return ss.str();
}

std::string Bestiary::getHelp() const
{
	std::stringstream ss;
	ss << "Bestiary\n\n"
		<< "Every creature you defeat is registered in your bestiary. The more you kill, the more you learn about it "
		<< "(hitpoints, experience, armor, defense, resistances and loot) and the more experience you get from it.\n\n"
		<< "Default kills needed per level: ";
	for(uint32_t i = 0; i < defaultKillsPerLevel.size(); ++i)
		ss << (i ? ", " : "") << defaultKillsPerLevel[i];

	ss << "\nExperience bonus per completed level: +" << g_config.getDouble(ConfigManager::BESTIARY_EXP_PER_LEVEL) << "%\n\n"
		<< "Every completed level also gives bestiary points, spent on spell glyphs (at the glyph masters).\n\n"
		<< "Commands:\n"
		<< "  !bestiary <monster name> - shows what you know about a creature\n"
		<< "  !trackbestiary on/off - shows your kills progress (e.g. Rotworm [766/1000]) every time you kill a creature";
	return ss.str();
}
