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
#include "titles.h"

#include "player.h"
#include "game.h"
#include "monsters.h"
#include "bestiary.h"
#include "condition.h"
#include "tools.h"

//extended opcode of the client titles window (data/creaturescripts/scripts/extendedopcode.lua)
#define TITLES_OPCODE 102

extern Game g_game;
extern Monsters g_monsters;

static const uint32_t TITLES_PER_PAGE = 12;

//buff names of the "buff" attribute of titles.xml (the ones ConditionAttributes supports)
struct TitleBuffName
{
	const char* key;
	const char* label;
	ConditionParam_t param;
	bool percent;
};

static const TitleBuffName buffNames[] =
{
	{"melee", "melee skills", CONDITIONPARAM_SKILL_MELEE, false},
	{"fist", "fist fighting", CONDITIONPARAM_SKILL_FIST, false},
	{"club", "club fighting", CONDITIONPARAM_SKILL_CLUB, false},
	{"sword", "sword fighting", CONDITIONPARAM_SKILL_SWORD, false},
	{"axe", "axe fighting", CONDITIONPARAM_SKILL_AXE, false},
	{"distance", "distance fighting", CONDITIONPARAM_SKILL_DISTANCE, false},
	{"shield", "shielding", CONDITIONPARAM_SKILL_SHIELD, false},
	{"fishing", "fishing", CONDITIONPARAM_SKILL_FISHING, false},
	{"maxhealth", "max health", CONDITIONPARAM_STAT_MAXHEALTH, false},
	{"maxmana", "max mana", CONDITIONPARAM_STAT_MAXMANA, false},
	{"soul", "max soul", CONDITIONPARAM_STAT_SOUL, false},
	{"magic", "magic level", CONDITIONPARAM_STAT_MAGICLEVEL, false},
	{"armor", "armor", CONDITIONPARAM_BONUS_ARMOR, false},
	{"armorpercent", "armor", CONDITIONPARAM_BONUS_ARMORPERCENT, true},
	{"defense", "defense", CONDITIONPARAM_BONUS_DEFENSE, false},
	{"defensepercent", "defense", CONDITIONPARAM_BONUS_DEFENSEPERCENT, true},
	{"soulamount", "soul amount", CONDITIONPARAM_BONUS_SOULAMOUNT, false},
	{"lifeleech", "life leech", CONDITIONPARAM_BONUS_LIFELEECH, true},
	{"manaleech", "mana leech", CONDITIONPARAM_BONUS_MANALEECH, true},
	{"experience", "experience", CONDITIONPARAM_BONUS_EXPERIENCE, true},
	{"loot", "loot", CONDITIONPARAM_BONUS_LOOT, true},
	{"dodge", "dodge", CONDITIONPARAM_BONUS_DODGE, true},
	{"criticalchance", "critical chance", CONDITIONPARAM_BONUS_CRITICALCHANCE, true},
	{"criticaldamage", "critical damage", CONDITIONPARAM_BONUS_CRITICALDAMAGE, true},
	{"cooldownreduction", "cooldown reduction", CONDITIONPARAM_BONUS_COOLDOWNREDUCTION, true},
	{"basedamage", "base damage", CONDITIONPARAM_BONUS_BASE_DAMAGE, true},
	{"ampphysical", "physical damage", CONDITIONPARAM_ELEMAMP_PHYSICAL, true},
	{"ampenergy", "energy damage", CONDITIONPARAM_ELEMAMP_ENERGY, true},
	{"ampearth", "earth damage", CONDITIONPARAM_ELEMAMP_EARTH, true},
	{"ampfire", "fire damage", CONDITIONPARAM_ELEMAMP_FIRE, true},
	{"ampice", "ice damage", CONDITIONPARAM_ELEMAMP_ICE, true},
	{"ampholy", "holy damage", CONDITIONPARAM_ELEMAMP_HOLY, true},
	{"ampdeath", "death damage", CONDITIONPARAM_ELEMAMP_DEATH, true},
	{"ampdrown", "drown damage", CONDITIONPARAM_ELEMAMP_DROWN, true}
};

static const char* getSkillText(skills_t skill)
{
	switch(skill)
	{
		case SKILL_FIST: return "fist fighting";
		case SKILL_CLUB: return "club fighting";
		case SKILL_SWORD: return "sword fighting";
		case SKILL_AXE: return "axe fighting";
		case SKILL_DIST: return "distance fighting";
		case SKILL_SHIELD: return "shielding";
		case SKILL_FISH: return "fishing";
		default: break;
	}

	return "magic level";
}

bool Titles::load()
{
	definitions.clear();

	xmlDocPtr doc = xmlParseFile(getFilePath(FILE_TYPE_XML, "titles.xml").c_str());
	if(!doc)
	{
		std::clog << "[Warning - Titles::load] Cannot load titles.xml." << std::endl;
		std::clog << getLastXMLError() << std::endl;
		return false;
	}

	xmlNodePtr root = xmlDocGetRootElement(doc);
	if(xmlStrcmp(root->name, (const xmlChar*)"titles"))
	{
		std::clog << "[Error - Titles::load] Malformed titles.xml." << std::endl;
		xmlFreeDoc(doc);
		return false;
	}

	std::string strValue;
	int32_t intValue;
	for(xmlNodePtr p = root->children; p; p = p->next)
	{
		if(xmlStrcmp(p->name, (const xmlChar*)"title"))
			continue;

		TitleDef def;
		if(!readXMLString(p, "id", def.id) || def.id.empty() || def.id.length() > 60)
		{
			std::clog << "[Warning - Titles::load] Title without a valid id (1 to 60 characters)." << std::endl;
			continue;
		}

		def.id = asLowerCaseString(def.id);
		if(getTitle(def.id))
		{
			std::clog << "[Warning - Titles::load] Duplicated title \"" << def.id << "\"." << std::endl;
			continue;
		}

		if(!readXMLString(p, "name", def.name) || def.name.empty())
			def.name = def.id;

		readXMLString(p, "namePt", def.namePt);
		readXMLString(p, "description", def.description);
		if(readXMLInteger(p, "hidden", intValue))
			def.hidden = intValue != 0;

		if(readXMLString(p, "type", strValue))
		{
			strValue = asLowerCaseString(strValue);
			if(strValue == "level")
				def.type = TITLE_LEVEL;
			else if(strValue == "skill")
				def.type = TITLE_SKILL;
			else if(strValue == "kill")
				def.type = TITLE_KILL;
			else if(strValue == "custom")
				def.type = TITLE_CUSTOM;
			else if(strValue == "category")
				def.type = TITLE_CATEGORY;
			else
			{
				std::clog << "[Warning - Titles::load] Unknown type \"" << strValue << "\" in title \"" << def.id << "\"." << std::endl;
				continue;
			}
		}

		if(readXMLInteger(p, "goal", intValue) && intValue > 0)
			def.goal = intValue;

		if(def.type == TITLE_SKILL)
		{
			std::string skillName;
			readXMLString(p, "skill", skillName);
			skillName = asLowerCaseString(skillName);
			if(skillName == "fist")
				def.skill = SKILL_FIST;
			else if(skillName == "club")
				def.skill = SKILL_CLUB;
			else if(skillName == "sword")
				def.skill = SKILL_SWORD;
			else if(skillName == "axe")
				def.skill = SKILL_AXE;
			else if(skillName == "distance" || skillName == "dist")
				def.skill = SKILL_DIST;
			else if(skillName == "shield" || skillName == "shielding")
				def.skill = SKILL_SHIELD;
			else if(skillName == "fishing" || skillName == "fish")
				def.skill = SKILL_FISH;
			else if(skillName == "magic" || skillName == "ml" || skillName == "magiclevel")
				def.skill = SKILL__MAGLEVEL;
			else
			{
				std::clog << "[Warning - Titles::load] Unknown skill \"" << skillName << "\" in title \"" << def.id << "\"." << std::endl;
				continue;
			}
		}
		else if(def.type == TITLE_CATEGORY)
		{
			if(!readXMLString(p, "category", def.category) || def.category.empty())
			{
				std::clog << "[Warning - Titles::load] Category title \"" << def.id << "\" without category." << std::endl;
				continue;
			}
		}
		else if(def.type == TITLE_KILL)
		{
			readXMLString(p, "monster", def.monster);
			MonsterType* mType = g_monsters.getMonsterType(def.monster);
			if(!mType || !mType->bestiaryId)
			{
				std::clog << "[Warning - Titles::load] Monster \"" << def.monster << "\" of title \"" << def.id << "\" does not exist or is not in the bestiary." << std::endl;
				continue;
			}

			def.bestiaryId = mType->bestiaryId;
			def.monster = mType->name;
		}

		//buff="sword:2;dodge:3"
		std::stringstream text;
		if(readXMLString(p, "buff", strValue))
		{
			StringVec parts = explodeString(strValue, ";");
			for(StringVec::iterator it = parts.begin(); it != parts.end(); ++it)
			{
				StringVec pair = explodeString(*it, ":");
				if(pair.size() != 2)
					continue;

				std::string key = trimString(pair[0]);
				key = asLowerCaseString(key);
				int32_t value = atoi(trimString(pair[1]).c_str());
				bool found = false;
				for(uint32_t i = 0; i < sizeof(buffNames) / sizeof(TitleBuffName); ++i)
				{
					if(key != buffNames[i].key)
						continue;

					found = true;
					if(value)
					{
						def.buffs.push_back(std::make_pair(buffNames[i].param, value));
						if(!text.str().empty())
							text << ", ";

						text << (value > 0 ? "+" : "") << value << (buffNames[i].percent ? "% " : " ") << buffNames[i].label;
					}

					break;
				}

				if(!found)
					std::clog << "[Warning - Titles::load] Unknown buff \"" << key << "\" in title \"" << def.id << "\"." << std::endl;
			}
		}

		def.buffText = text.str();
		definitions.push_back(def);
	}

	xmlFreeDoc(doc);
	std::clog << ">> " << definitions.size() << " titles loaded." << std::endl;
	return true;
}

const TitleDef* Titles::getTitle(const std::string& id) const
{
	for(TitleList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(it->id == id)
			return &*it;
	}

	return NULL;
}

std::string Titles::getName(const std::string& id, bool portuguese/* = false*/) const
{
	const TitleDef* def = getTitle(id);
	return def ? def->getName(portuguese) : "";
}

std::vector<const TitleDef*> Titles::getOwned(const Player* player) const
{
	std::vector<const TitleDef*> owned;
	for(TitleList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(player->hasTitle(it->id))
			owned.push_back(&*it);
	}

	return owned;
}

bool Titles::unlock(Player* player, const std::string& id, bool announce/* = true*/)
{
	const TitleDef* def = getTitle(asLowerCaseString(id));
	if(!def || player->hasTitle(def->id))
		return false;

	player->addTitle(def->id, time(NULL));
	if(player->isUsingOtclient())
		player->sendExtendedOpcode(TITLES_OPCODE, "U|" + def->name); //the client window refreshes itself
	if(announce)
	{
		if(player->isPortuguese())
			player->sendTextMessage(MSG_EVENT_ADVANCE, "Novo titulo desbloqueado: " + def->getName(true) + ". Fale com o King Johnny para usa-lo.");
		else
			player->sendTextMessage(MSG_EVENT_ADVANCE, "New title unlocked: " + def->name + ". Speak with King Johnny to wear it.");
		g_game.addMagicEffect(player->getPosition(), MAGIC_EFFECT_FIREWORK_BLUE);
	}

	return true;
}

bool Titles::equip(Player* player, const std::string& param, std::string& name)
{
	std::string text = param;
	trimString(text);
	text = asLowerCaseString(text);
	name.clear();
	if(text.empty() || text == "none" || text == "remove")
	{
		player->setEquippedTitle("");
		apply(player);
		return true;
	}

	std::vector<const TitleDef*> owned = getOwned(player);
	const TitleDef* chosen = NULL;
	int32_t number = atoi(text.c_str());
	if(number > 0 && (uint32_t)number <= owned.size())
		chosen = owned[number - 1];
	else
	{
		for(std::vector<const TitleDef*>::const_iterator it = owned.begin(); it != owned.end(); ++it)
		{
			if((*it)->id == text || asLowerCaseString((*it)->name) == text || (!(*it)->namePt.empty() && asLowerCaseString((*it)->namePt) == text))
			{
				chosen = *it;
				break;
			}
		}
	}

	if(!chosen)
		return false;

	player->setEquippedTitle(chosen->id);
	apply(player);
	name = chosen->getName(player->isPortuguese());
	return true;
}

void Titles::apply(Player* player)
{
	//only the title condition (subId), the food and other buffs use the same condition type
	while(Condition* old = player->getCondition(CONDITION_ATTRIBUTES, CONDITIONID_DEFAULT, CONDITION_SUBID))
		player->removeCondition(old);

	const TitleDef* def = getTitle(player->getEquippedTitle());
	if(!def || def->buffs.empty())
		return;

	Condition* condition = Condition::createCondition(CONDITIONID_DEFAULT, CONDITION_ATTRIBUTES, -1, 0, false, CONDITION_SUBID);
	if(!condition)
		return;

	for(std::vector<std::pair<ConditionParam_t, int32_t> >::const_iterator it = def->buffs.begin(); it != def->buffs.end(); ++it)
		condition->setParam(it->first, it->second);

	player->addCondition(condition);
}

bool Titles::check(Player* player, const TitleDef& def) const
{
	switch(def.type)
	{
		case TITLE_LEVEL:
			return player->getLevel() >= def.goal;
		case TITLE_SKILL:
			return (def.skill == SKILL__MAGLEVEL ? player->getBaseMagicLevel() : player->getBaseSkillLevel(def.skill)) >= def.goal;
		case TITLE_KILL:
			return player->getBestiaryKills(def.bestiaryId) >= def.goal;
		case TITLE_CATEGORY:
			return g_bestiary->getCategoryKills(player, def.category) >= def.goal;
		default:
			break;
	}

	return false;
}

void Titles::checkAll(Player* player, bool announce, TitleType_t type, int32_t skill/* = -1*/, uint32_t bestiaryId/* = 0*/)
{
	for(TitleList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(it->type != type || player->hasTitle(it->id))
			continue;

		if(type == TITLE_SKILL && skill >= 0 && it->skill != skill)
			continue;

		if(type == TITLE_KILL && bestiaryId && it->bestiaryId != bestiaryId)
			continue;

		if(type == TITLE_CATEGORY && bestiaryId && asLowerCaseString(g_bestiary->getCategory(bestiaryId)) != asLowerCaseString(it->category))
			continue;

		if(check(player, *it))
			unlock(player, it->id, announce);
	}
}

void Titles::onLogin(Player* player)
{
	//gives, in one message, the titles the character already earned (new titles in the catalog or old progress)
	uint32_t before = player->getTitles().size();
	checkAll(player, false, TITLE_LEVEL);
	checkAll(player, false, TITLE_SKILL);
	checkAll(player, false, TITLE_KILL);
	checkAll(player, false, TITLE_CATEGORY);

	uint32_t gained = player->getTitles().size() - before;
	if(gained)
	{
		std::stringstream ss;
		ss << "You unlocked " << gained << " new title" << (gained > 1 ? "s" : "") << ". Speak with King Johnny to wear one.";
		player->sendTextMessage(MSG_EVENT_ADVANCE, ss.str());
	}

	apply(player);
}

void Titles::onLevel(Player* player)
{
	checkAll(player, true, TITLE_LEVEL);
}

void Titles::onSkill(Player* player, skills_t skill)
{
	checkAll(player, true, TITLE_SKILL, (int32_t)skill);
}

void Titles::onKill(Player* player, uint32_t bestiaryId)
{
	if(bestiaryId)
	{
		checkAll(player, true, TITLE_KILL, -1, bestiaryId);
		checkAll(player, true, TITLE_CATEGORY, -1, bestiaryId);
	}
}

std::string Titles::getRequirement(const TitleDef& def) const
{
	if(!def.description.empty())
		return def.description;

	std::stringstream ss;
	switch(def.type)
	{
		case TITLE_LEVEL:
			ss << "Reach level " << def.goal << ".";
			break;
		case TITLE_SKILL:
			ss << "Reach " << getSkillText(def.skill) << " " << def.goal << ".";
			break;
		case TITLE_KILL:
			ss << "Kill " << def.goal << " " << def.monster << ".";
			break;
		case TITLE_CATEGORY:
			ss << "Defeat " << def.goal << " creatures of the " << def.category << " category.";
			break;
		default:
			break;
	}

	return ss.str();
}

std::string Titles::getOwnedText(const Player* player) const
{
	std::vector<const TitleDef*> owned = getOwned(player);
	std::stringstream ss;
	uint32_t number = 0;
	for(std::vector<const TitleDef*>::const_iterator it = owned.begin(); it != owned.end(); ++it)
	{
		if(number)
			ss << ", ";

		ss << "[" << ++number << "] " << (*it)->getName(player->isPortuguese());
		if(!(*it)->buffText.empty())
			ss << " (" << (*it)->buffText << ")";
	}

	return ss.str();
}

//the client protocol has no separators or line breaks inside the fields
static std::string titleField(std::string text)
{
	for(std::string::iterator it = text.begin(); it != text.end(); ++it)
	{
		if(*it == '|' || *it == '\n' || *it == '\r')
			*it = ' ';
	}

	return text;
}

static const char* TITLE_CATEGORIES[] = {"Level", "Skills", "Kills", "Bosses", "Collection", "Bestiary"};
#define TITLE_CATEGORY_COUNT 6

static uint32_t titleCategory(const TitleDef& def)
{
	switch(def.type)
	{
		case TITLE_LEVEL:
			return 0;
		case TITLE_SKILL:
			return 1;
		case TITLE_KILL:
			return 2;
		case TITLE_CATEGORY:
			return 5;
		default:
			break;
	}

	return def.id.compare(0, 5, "boss_") == 0 ? 3 : 4;
}

std::string Titles::getClientData(Player* player, const std::string& request) const
{
	StringVec parts = explodeString(request, "|");
	bool portuguese = player->isPortuguese();
	std::stringstream ss;

	if(parts.empty() || parts[0] != "list")
	{
		uint32_t owned[TITLE_CATEGORY_COUNT] = {0, 0, 0, 0, 0, 0}, total[TITLE_CATEGORY_COUNT] = {0, 0, 0, 0, 0, 0};
		for(TitleList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
		{
			uint32_t index = titleCategory(*it);
			++total[index];
			if(player->hasTitle(it->id))
				++owned[index];
		}

		const TitleDef* worn = getTitle(player->getEquippedTitle());
		ss << "O\n" << "T|" << player->getTitles().size() << "|" << definitions.size() << "|" << (worn ? worn->id : std::string()) << "|"
			<< (worn ? titleField(worn->getName(portuguese)) : std::string()) << "|" << (worn ? titleField(worn->buffText) : std::string()) << "\n";
		for(uint32_t i = 0; i < TITLE_CATEGORY_COUNT; ++i)
			ss << "C|" << TITLE_CATEGORIES[i] << "|" << owned[i] << "|" << total[i] << "\n";

		return ss.str();
	}

	std::string category = parts.size() > 1 ? parts[1] : "";
	ss << "L|" << titleField(category) << "\n";
	for(TitleList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(category != TITLE_CATEGORIES[titleCategory(*it)])
			continue;

		bool owned = player->hasTitle(it->id), masked = it->hidden && !owned;
		uint32_t current = 0, goal = it->goal;
		if(owned)
			current = goal;
		else if(it->type == TITLE_LEVEL)
			current = std::min(player->getLevel(), goal);
		else if(it->type == TITLE_SKILL)
			current = std::min((uint32_t)(it->skill == SKILL__MAGLEVEL ? player->getBaseMagicLevel() : player->getBaseSkillLevel(it->skill)), goal);
		else if(it->type == TITLE_KILL)
			current = std::min(player->getBestiaryKills(it->bestiaryId), goal);
		else if(it->type == TITLE_CATEGORY)
			current = std::min(g_bestiary->getCategoryKills(player, it->category), goal);

		ss << (masked ? "?" : it->id) << "|" << (masked ? "???" : titleField(it->getName(portuguese))) << "|"
			<< (masked ? "Hidden title." : titleField(getRequirement(*it))) << "|" << (masked ? "" : titleField(it->buffText)) << "|"
			<< (masked ? 0 : current) << "|" << (masked ? 0 : goal) << "|" << (owned ? 1 : 0) << "|" << (masked ? 1 : 0) << "|"
			<< (owned && player->getEquippedTitle() == it->id ? 1 : 0) << "\n";
	}

	return ss.str();
}

std::string Titles::getListText(const Player* player, const std::string& param) const
{
	std::string text = param;
	trimString(text);

	uint32_t pages = std::max<uint32_t>(1, (definitions.size() + TITLES_PER_PAGE - 1) / TITLES_PER_PAGE);
	uint32_t page = std::max(1, atoi(text.c_str()));
	if(page > pages)
		page = pages;

	std::stringstream ss;
	ss << "Titles of " << player->getName() << ": " << player->getTitles().size() << "/" << definitions.size() << " unlocked.";
	if(!player->getEquippedTitle().empty())
		ss << " Wearing: " << getName(player->getEquippedTitle(), player->isPortuguese()) << ".";

	ss << std::endl << "Page " << page << "/" << pages << ". Use !titles <page>. Speak with King Johnny to change your title." << std::endl << std::endl;

	uint32_t first = (page - 1) * TITLES_PER_PAGE;
	for(uint32_t i = first; i < definitions.size() && i < first + TITLES_PER_PAGE; ++i)
	{
		const TitleDef& def = definitions[i];
		if(player->hasTitle(def.id))
		{
			ss << "[x] " << def.getName(player->isPortuguese());
			if(!def.buffText.empty())
				ss << " - " << def.buffText;
		}
		else if(def.hidden)
			ss << "[ ] ??? (hidden)";
		else
		{
			ss << "[ ] " << def.getName(player->isPortuguese()) << " (" << getRequirement(def) << ")";
			if(!def.buffText.empty())
				ss << " - " << def.buffText;
		}

		ss << std::endl;
	}

	return ss.str();
}
