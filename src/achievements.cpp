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
#include "achievements.h"

#include "player.h"
#include "game.h"
#include "item.h"
#include "tools.h"
#include "database.h"
#include "vocation.h"

//extended opcode of the client achievements window (data/creaturescripts/scripts/extendedopcode.lua)
#define ACHIEVEMENTS_OPCODE 101

extern Game g_game;

static const uint32_t ACHIEVEMENTS_PER_PAGE = 12;

bool Achievements::load()
{
	definitions.clear();

	xmlDocPtr doc = xmlParseFile(getFilePath(FILE_TYPE_XML, "achievements.xml").c_str());
	if(!doc)
	{
		std::clog << "[Warning - Achievements::load] Cannot load achievements.xml." << std::endl;
		std::clog << getLastXMLError() << std::endl;
		return false;
	}

	xmlNodePtr root = xmlDocGetRootElement(doc);
	if(xmlStrcmp(root->name, (const xmlChar*)"achievements"))
	{
		std::clog << "[Error - Achievements::load] Malformed achievements.xml." << std::endl;
		xmlFreeDoc(doc);
		return false;
	}

	std::string strValue;
	int32_t intValue;
	int64_t longValue;
	for(xmlNodePtr p = root->children; p; p = p->next)
	{
		if(xmlStrcmp(p->name, (const xmlChar*)"achievement"))
			continue;

		AchievementDef def;
		if(!readXMLString(p, "id", def.id) || def.id.empty() || def.id.length() > 60)
		{
			std::clog << "[Warning - Achievements::load] Achievement without a valid id (1 to 60 characters)." << std::endl;
			continue;
		}

		def.id = asLowerCaseString(def.id);
		if(getAchievement(def.id))
		{
			std::clog << "[Warning - Achievements::load] Duplicated achievement \"" << def.id << "\"." << std::endl;
			continue;
		}

		if(!readXMLString(p, "name", def.name) || def.name.empty())
			def.name = def.id;

		readXMLString(p, "description", def.description);
		readXMLString(p, "category", def.category);

		if(readXMLString(p, "type", strValue))
		{
			strValue = asLowerCaseString(strValue);
			if(strValue == "kill")
				def.type = ACHIEVEMENT_KILL;
			else if(strValue == "level")
				def.type = ACHIEVEMENT_LEVEL;
			else if(strValue == "skill")
				def.type = ACHIEVEMENT_SKILL;
			else if(strValue == "custom")
				def.type = ACHIEVEMENT_CUSTOM;
			else
			{
				std::clog << "[Warning - Achievements::load] Unknown type \"" << strValue << "\" in achievement \"" << def.id << "\"." << std::endl;
				continue;
			}
		}

		if(def.type == ACHIEVEMENT_SKILL)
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
				std::clog << "[Warning - Achievements::load] Unknown skill \"" << skillName << "\" in achievement \"" << def.id << "\"." << std::endl;
				continue;
			}
		}

		if(readXMLInteger(p, "goal", intValue) && intValue > 0)
			def.goal = intValue;

		//every achievement gives at least 1 achievement point to the account ("points" gives more)
		if(readXMLInteger(p, "points", intValue) && intValue > 0)
			def.points = intValue;

		if(readXMLInteger(p, "hidden", intValue))
			def.hidden = intValue != 0;

		if(readXMLInteger(p, "gold", intValue) && intValue > 0)
			def.gold = intValue;

		if(readXMLInteger64(p, "exp", longValue) && longValue > 0)
			def.exp = longValue;

		if(readXMLInteger(p, "item", intValue) && intValue > 0)
		{
			def.itemId = intValue;
			if(readXMLInteger(p, "count", intValue) && intValue > 0)
				def.itemCount = intValue;
		}

		if(readXMLString(p, "vocation", strValue))
		{
			StringVec names = explodeString(strValue, ";");
			for(StringVec::iterator it = names.begin(); it != names.end(); ++it)
			{
				std::string name = trimString(*it);
				name = asLowerCaseString(name);
				if(!name.empty())
					def.vocations.insert(name);
			}
		}

		if(def.type == ACHIEVEMENT_KILL && readXMLString(p, "monster", strValue))
		{
			StringVec names = explodeString(strValue, ";");
			for(StringVec::iterator it = names.begin(); it != names.end(); ++it)
			{
				std::string name = trimString(*it);
				name = asLowerCaseString(name);
				if(!name.empty())
					def.monsters.insert(name);
			}
		}

		definitions.push_back(def);
	}

	xmlFreeDoc(doc);
	std::clog << ">> " << definitions.size() << " achievements loaded." << std::endl;
	return true;
}

const AchievementDef* Achievements::getAchievement(const std::string& id) const
{
	for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(it->id == id)
			return &*it;
	}

	return NULL;
}

const AchievementDef* Achievements::findAchievement(const std::string& nameOrId, bool includeHiddenLocked, uint32_t accountId)
{
	std::string search = nameOrId;
	trimString(search);
	search = asLowerCaseString(search);
	for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(it->id != search && asLowerCaseString(it->name) != search)
			continue;

		if(!includeHiddenLocked && it->hidden && !has(accountId, it->id))
			continue;

		return &*it;
	}

	return NULL;
}

bool Achievements::matchesVocation(const AchievementDef& def, const Player* player) const
{
	if(def.vocations.empty())
		return true;

	//promoted vocations (Master Sorcerer...) count as their base vocation
	const Vocation* voc = player->getVocation();
	if(voc && voc->getFromVocation())
	{
		if(const Vocation* base = Vocations::getInstance()->getVocation(voc->getFromVocation()))
			voc = base;
	}

	return voc && def.vocations.find(asLowerCaseString(voc->getName())) != def.vocations.end();
}

Achievements::AccountData& Achievements::getData(uint32_t accountId)
{
	std::map<uint32_t, AccountData>::iterator it = accounts.find(accountId);
	if(it != accounts.end())
		return it->second;

	AccountData& data = accounts[accountId];
	Database* db = Database::getInstance();
	DBQuery query;
	query << "SELECT `achievement`, `progress`, `unlocked_at`, `player_id` FROM `account_achievements` WHERE `account_id` = " << accountId;

	DBResult* result;
	if((result = db->storeQuery(query.str())))
	{
		do
		{
			Entry entry;
			entry.progress = result->getDataInt("progress");
			entry.unlockedAt = (time_t)result->getDataLong("unlocked_at");
			entry.playerId = result->getDataInt("player_id");
			data.entries[result->getDataString("achievement")] = entry;
		}
		while(result->next());
		result->free();
	}

	return data;
}

void Achievements::write(uint32_t accountId, const std::string& id, const Entry& entry)
{
	Database* db = Database::getInstance();
	DBQuery query;
	query << "REPLACE INTO `account_achievements` (`account_id`, `achievement`, `progress`, `unlocked_at`, `player_id`) VALUES ("
		<< accountId << ", " << db->escapeString(id) << ", " << entry.progress << ", " << (int64_t)entry.unlockedAt << ", " << entry.playerId << ")";
	db->query(query.str());
}

void Achievements::save(uint32_t accountId)
{
	std::map<uint32_t, AccountData>::iterator it = accounts.find(accountId);
	if(it == accounts.end() || it->second.dirty.empty())
		return;

	AccountData& data = it->second;
	for(std::set<std::string>::iterator dit = data.dirty.begin(); dit != data.dirty.end(); ++dit)
		write(accountId, *dit, data.entries[*dit]);

	data.dirty.clear();
}

bool Achievements::has(uint32_t accountId, const std::string& id)
{
	AccountData& data = getData(accountId);
	std::map<std::string, Entry>::const_iterator it = data.entries.find(id);
	return it != data.entries.end() && it->second.unlockedAt > 0;
}

uint32_t Achievements::getProgress(uint32_t accountId, const std::string& id)
{
	AccountData& data = getData(accountId);
	std::map<std::string, Entry>::const_iterator it = data.entries.find(id);
	return it == data.entries.end() ? 0 : it->second.progress;
}

uint32_t Achievements::getPoints(uint32_t accountId)
{
	uint32_t points = 0;
	for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(has(accountId, it->id))
			points += it->points;
	}

	return points;
}

uint32_t Achievements::getUnlockedCount(uint32_t accountId)
{
	uint32_t count = 0;
	for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(has(accountId, it->id))
			++count;
	}

	return count;
}

void Achievements::complete(Player* player, const AchievementDef* def, Entry& entry)
{
	entry.progress = def->goal;
	entry.unlockedAt = time(NULL);
	entry.playerId = player->getGUID();

	//unlocks are written right away
	uint32_t accountId = player->getAccount();
	AccountData& data = getData(accountId);
	data.dirty.erase(def->id);
	write(accountId, def->id, entry);

	std::stringstream ss;
	ss << "Achievement unlocked: " << def->name;
	if(def->points)
		ss << " (+" << def->points << " points)";

	ss << ".";
	player->sendTextMessage(MSG_EVENT_ADVANCE, ss.str());
	g_game.addMagicEffect(player->getPosition(), MAGIC_EFFECT_FIREWORK_YELLOW);
	if(player->isUsingOtclient())
		player->sendExtendedOpcode(ACHIEVEMENTS_OPCODE, "U|" + def->name); //the client window refreshes itself

	//rewards are given once per account (the unlock happens only once)
	std::stringstream reward;
	if(def->gold)
	{
		g_game.addMoney(player, def->gold);
		reward << " " << def->gold << " gold";
	}

	if(def->itemId)
	{
		if(Item* item = Item::CreateItem(def->itemId, def->itemCount))
		{
			if(g_game.internalPlayerAddItem(NULL, player, item, true) != RET_NOERROR)
				delete item;
			else
				reward << " " << (def->itemCount > 1 ? def->itemCount : 1) << "x " << Item::items[def->itemId].name;
		}
	}

	if(def->exp)
	{
		player->addExperience(def->exp);
		reward << " " << def->exp << " experience";
	}

	if(!reward.str().empty())
		player->sendTextMessage(MSG_INFO_DESCR, "Achievement reward:" + reward.str() + ".");
}

bool Achievements::unlock(Player* player, const std::string& id)
{
	const AchievementDef* def = getAchievement(asLowerCaseString(id));
	if(!def)
		return false;

	AccountData& data = getData(player->getAccount());
	Entry& entry = data.entries[def->id];
	if(entry.unlockedAt > 0)
		return false;

	complete(player, def, entry);
	return true;
}

bool Achievements::addProgress(Player* player, const std::string& id, uint32_t amount)
{
	const AchievementDef* def = getAchievement(asLowerCaseString(id));
	if(!def || !amount)
		return false;

	AccountData& data = getData(player->getAccount());
	Entry& entry = data.entries[def->id];
	if(entry.unlockedAt > 0)
		return false;

	if(amount >= def->goal - std::min(entry.progress, def->goal))
	{
		complete(player, def, entry);
		return true;
	}

	entry.progress += amount;
	data.dirty.insert(def->id);
	return false;
}

void Achievements::onKill(Player* player, const std::string& monsterName)
{
	std::string name = asLowerCaseString(monsterName);
	for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(it->type != ACHIEVEMENT_KILL)
			continue;

		if(!it->monsters.empty() && it->monsters.find(name) == it->monsters.end())
			continue;

		if(!matchesVocation(*it, player))
			continue;

		addProgress(player, it->id, 1);
	}
}

void Achievements::onLevel(Player* player)
{
	for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(it->type == ACHIEVEMENT_LEVEL && player->getLevel() >= it->goal && matchesVocation(*it, player))
			unlock(player, it->id);
	}
}

void Achievements::onSkill(Player* player, skills_t skill)
{
	for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if(it->type != ACHIEVEMENT_SKILL || it->skill != skill || !matchesVocation(*it, player))
			continue;

		uint32_t value = skill == SKILL__MAGLEVEL ? player->getBaseMagicLevel() : player->getBaseSkillLevel(skill);
		if(value >= it->goal)
			unlock(player, it->id);
	}
}

void Achievements::onLogin(Player* player)
{
	//also gives the level/skill achievements the account earned before they existed
	onLevel(player);
	for(int32_t skill = SKILL_FIRST; skill <= SKILL_LAST; ++skill)
		onSkill(player, (skills_t)skill);

	onSkill(player, SKILL__MAGLEVEL);
}

std::string Achievements::getRanking(Player* player)
{
	//points of every account (only unlocked achievements count)
	Database* db = Database::getInstance();
	std::map<uint32_t, uint32_t> points;
	{
		DBQuery query;
		query << "SELECT `account_id`, `achievement` FROM `account_achievements` WHERE `unlocked_at` > 0";

		DBResult* result;
		if((result = db->storeQuery(query.str())))
		{
			do
			{
				const AchievementDef* def = getAchievement(result->getDataString("achievement"));
				if(def)
					points[result->getDataInt("account_id")] += def->points;
			}
			while(result->next());
			result->free();
		}
	}

	std::vector<std::pair<uint32_t, uint32_t> > sorted; //(points, account)
	for(std::map<uint32_t, uint32_t>::const_iterator it = points.begin(); it != points.end(); ++it)
		sorted.push_back(std::make_pair(it->second, it->first));

	std::sort(sorted.begin(), sorted.end(), std::greater<std::pair<uint32_t, uint32_t> >());

	std::stringstream ss;
	ss << "Achievement ranking (account points)" << std::endl << std::endl;

	uint32_t position = 0, shown = 0, ownPosition = 0;
	for(size_t i = 0; i < sorted.size(); ++i)
	{
		//the account is shown by its highest level character. Accounts that have ANY staff character (tutor, gamemaster, community
		//manager, god: group id 2 or more, even a deleted one) are not ranked: the staff tests with them and levels up fast
		{
			DBQuery query;
			query << "SELECT 1 FROM `players` WHERE `account_id` = " << sorted[i].second << " AND `group_id` >= 2 LIMIT 1";

			DBResult* result;
			if((result = db->storeQuery(query.str())))
			{
				result->free();
				continue;
			}
		}

		std::string name;
		{
			DBQuery query;
			query << "SELECT `name` FROM `players` WHERE `account_id` = " << sorted[i].second << " AND `deleted` = 0 ORDER BY `level` DESC LIMIT 1";

			DBResult* result;
			if(!(result = db->storeQuery(query.str())))
				continue;

			name = result->getDataString("name");
			result->free();
		}

		if(name.empty())
			continue;

		++position;
		bool own = sorted[i].second == player->getAccount();
		if(own)
			ownPosition = position;

		if(shown < 20)
		{
			ss << position << ". " << name << " - " << sorted[i].first << " points" << (own ? "  <- you" : "") << std::endl;
			++shown;
		}

		if(shown >= 20 && ownPosition)
			break;
	}

	if(!shown)
		ss << "Nobody has unlocked achievements yet." << std::endl;

	ss << std::endl << "Your account: " << getPoints(player->getAccount()) << " points";
	if(ownPosition)
		ss << " (position " << ownPosition << ")";

	ss << "." << std::endl;
	return ss.str();
}

//text of the client protocol: no separators or line breaks inside the fields
static std::string clientField(std::string text)
{
	for(std::string::iterator it = text.begin(); it != text.end(); ++it)
	{
		if(*it == '|' || *it == '\n' || *it == '\r')
			*it = ' ';
	}

	return text;
}

static std::string capitalizeWords(std::string text)
{
	bool start = true;
	for(std::string::iterator it = text.begin(); it != text.end(); ++it)
	{
		if(start && *it >= 'a' && *it <= 'z')
			*it = *it - 'a' + 'A';

		start = (*it == ' ');
	}

	return text;
}

//"Knight", "Blood Mage/Knight"... (empty when the achievement is for every vocation)
static std::string vocationLabel(const AchievementDef& def)
{
	std::string label;
	for(std::set<std::string>::const_iterator it = def.vocations.begin(); it != def.vocations.end(); ++it)
		label += (label.empty() ? "" : "/") + capitalizeWords(*it);

	return label;
}

uint32_t Achievements::getCurrent(Player* player, const AchievementDef& def, bool done)
{
	if(done)
		return def.goal;

	switch(def.type)
	{
		case ACHIEVEMENT_LEVEL:
			return matchesVocation(def, player) ? std::min(player->getLevel(), def.goal) : 0;

		case ACHIEVEMENT_SKILL:
		{
			if(!matchesVocation(def, player))
				return 0;

			uint32_t value = def.skill == SKILL__MAGLEVEL ? player->getBaseMagicLevel() : player->getBaseSkillLevel(def.skill);
			return std::min(value, def.goal);
		}

		default:
			break;
	}

	return std::min(getProgress(player->getAccount(), def.id), def.goal);
}

std::string Achievements::getClientData(Player* player, const std::string& request)
{
	uint32_t accountId = player->getAccount();
	StringVec parts = explodeString(request, "|");
	std::stringstream ss;

	if(parts.empty() || parts[0] != "list")
	{
		//overview
		struct Close {double ratio; const AchievementDef* def; uint32_t current;};
		std::vector<std::string> categories;
		std::map<std::string, std::pair<uint32_t, uint32_t> > categoryCount; //unlocked, total
		std::vector<std::string> subKeys;
		std::map<std::string, std::pair<uint32_t, uint32_t> > subCount;
		std::map<std::string, bool> subMine;
		std::vector<Close> closest;
		for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
		{
			std::string category = it->category.empty() ? "Other" : it->category;
			bool done = has(accountId, it->id);
			if(categoryCount.find(category) == categoryCount.end())
				categories.push_back(category);

			categoryCount[category].second++;
			if(done)
				categoryCount[category].first++;

			std::string sub = vocationLabel(*it);
			if(!sub.empty())
			{
				std::string key = category + '\x01' + sub;
				if(subCount.find(key) == subCount.end())
				{
					subKeys.push_back(key);
					subMine[key] = matchesVocation(*it, player);
				}

				subCount[key].second++;
				if(done)
					subCount[key].first++;
			}

			if(!done && !it->hidden && it->goal > 1 && matchesVocation(*it, player))
			{
				uint32_t current = getCurrent(player, *it, false);
				if(current > 0)
				{
					Close close = {(double)current / it->goal, &*it, current};
					closest.push_back(close);
				}
			}
		}

		ss << "O\n" << "T|" << getPoints(accountId) << "|" << getUnlockedCount(accountId) << "|" << definitions.size() << "\n";
		for(std::vector<std::string>::const_iterator it = categories.begin(); it != categories.end(); ++it)
			ss << "C|" << clientField(*it) << "|" << categoryCount[*it].first << "|" << categoryCount[*it].second << "\n";

		for(std::vector<std::string>::const_iterator it = subKeys.begin(); it != subKeys.end(); ++it)
		{
			size_t separator = it->find('\x01');
			ss << "S|" << clientField(it->substr(0, separator)) << "|" << clientField(it->substr(separator + 1)) << "|"
				<< subCount[*it].first << "|" << subCount[*it].second << "|" << (subMine[*it] ? 1 : 0) << "\n";
		}

		//the 6 pending achievements with the highest completion ratio
		for(uint32_t n = 0; n < 6 && !closest.empty(); ++n)
		{
			uint32_t best = 0;
			for(uint32_t i = 1; i < closest.size(); ++i)
			{
				if(closest[i].ratio > closest[best].ratio)
					best = i;
			}

			ss << "N|" << clientField(closest[best].def->name) << "|" << closest[best].current << "|" << closest[best].def->goal << "|"
				<< closest[best].def->points << "|" << clientField(closest[best].def->category) << "\n";
			closest.erase(closest.begin() + best);
		}

		return ss.str();
	}

	std::string category = parts.size() > 1 ? parts[1] : "", sub = parts.size() > 2 ? parts[2] : "";
	ss << "L|" << clientField(category) << "|" << clientField(sub) << "\n";
	for(AchievementList::const_iterator it = definitions.begin(); it != definitions.end(); ++it)
	{
		if((it->category.empty() ? "Other" : it->category) != category || (!sub.empty() && vocationLabel(*it) != sub))
			continue;

		bool done = has(accountId, it->id);
		bool masked = it->hidden && !done;
		std::stringstream reward;
		if(!masked)
		{
			if(it->gold)
				reward << it->gold << " gold  ";

			if(it->exp)
				reward << it->exp << " exp  ";

			if(it->itemId)
				reward << (it->itemCount > 1 ? it->itemCount : 1) << "x " << Item::items[it->itemId].name;
		}

		std::stringstream line;
		line << (masked ? "???" : clientField(it->name)) << "|" << (masked ? "Hidden achievement." : clientField(it->description)) << "|"
			<< it->points << "|" << (masked ? 0 : getCurrent(player, *it, done)) << "|" << (masked ? 0 : it->goal) << "|" << (done ? 1 : 0) << "|"
			<< (masked ? 1 : 0) << "|" << clientField(reward.str()) << "|"
			<< (done ? clientField(formatDateEx(getData(accountId).entries[it->id].unlockedAt, "%d %b %Y")) : std::string()) << "|"
			<< (matchesVocation(*it, player) ? 1 : 0) << "\n";
		if(ss.tellp() + (std::streamoff)line.str().length() > 12000)
		{
			ss << "TRUNC\n";
			break;
		}

		ss << line.str();
	}

	return ss.str();
}

std::string Achievements::getDescription(Player* player, const std::string& param)
{
	uint32_t accountId = player->getAccount();
	std::string text = param;
	trimString(text);
	std::stringstream ss;

	//details of one achievement
	if(!text.empty() && atoi(text.c_str()) <= 0)
	{
		const AchievementDef* def = findAchievement(text, false, accountId);
		if(!def)
			return "";

		bool done = has(accountId, def->id);
		ss << def->name << (done ? " [completed]" : "") << std::endl;
		if(!def->category.empty())
			ss << "Category: " << def->category << std::endl;

		if(!def->description.empty())
			ss << def->description << std::endl;

		if(!done && def->goal > 1)
			ss << "Progress: " << std::min(getProgress(accountId, def->id), def->goal) << "/" << def->goal << std::endl;

		if(def->points)
			ss << "Points: " << def->points << std::endl;

		if(def->gold || def->exp || def->itemId)
		{
			ss << "Reward:";
			if(def->gold)
				ss << " " << def->gold << " gold";

			if(def->exp)
				ss << " " << def->exp << " experience";

			if(def->itemId)
				ss << " " << (def->itemCount > 1 ? def->itemCount : 1) << "x " << Item::items[def->itemId].name;

			ss << std::endl;
		}

		if(done)
			ss << "Unlocked on " << formatDateEx(getData(accountId).entries[def->id].unlockedAt, "%d %b %Y") << std::endl;

		return ss.str();
	}

	uint32_t pages = std::max<uint32_t>(1, (definitions.size() + ACHIEVEMENTS_PER_PAGE - 1) / ACHIEVEMENTS_PER_PAGE);
	uint32_t page = std::max(1, atoi(text.c_str()));
	if(page > pages)
		page = pages;

	ss << "Achievements of your account: " << getUnlockedCount(accountId) << "/" << definitions.size() << " completed, "
		<< getPoints(accountId) << " points." << std::endl << "Page " << page << "/" << pages
		<< ". Use !achievements <page> or !achievements <name>." << std::endl << std::endl;

	uint32_t first = (page - 1) * ACHIEVEMENTS_PER_PAGE;
	for(uint32_t i = first; i < definitions.size() && i < first + ACHIEVEMENTS_PER_PAGE; ++i)
	{
		const AchievementDef& def = definitions[i];
		if(has(accountId, def.id))
		{
			ss << "[x] " << def.name;
			if(def.points)
				ss << " (" << def.points << " pts)";
		}
		else if(def.hidden)
			ss << "[ ] ??? (hidden)";
		else
		{
			ss << "[ ] " << def.name;
			if(def.goal > 1)
				ss << " (" << std::min(getProgress(accountId, def.id), def.goal) << "/" << def.goal << ")";
		}

		ss << std::endl;
	}

	return ss.str();
}
