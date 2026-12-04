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

#ifndef __ACHIEVEMENTS__
#define __ACHIEVEMENTS__
#include "otsystem.h"
#include "enums.h"

class Player;

enum AchievementType_t
{
	ACHIEVEMENT_KILL = 0, //kill monsters (any monster when the list is empty), progress counts kills
	ACHIEVEMENT_LEVEL, //reach a level
	ACHIEVEMENT_SKILL, //reach a skill (fist, club, sword, axe, distance, shield, fishing) or the magic level
	ACHIEVEMENT_CUSTOM //progress/unlock done by scripts (doPlayerAddAchievementProgress / doPlayerAddAchievement)
};

struct AchievementDef
{
	AchievementDef(): type(ACHIEVEMENT_CUSTOM), skill(SKILL_FIST), goal(1), points(1), hidden(false), gold(0), exp(0), itemId(0), itemCount(1) {}

	std::string id, name, description, category;
	AchievementType_t type;
	skills_t skill; //skill type (SKILL__MAGLEVEL = magic level)
	std::set<std::string> monsters; //lower case names (kill)
	std::set<std::string> vocations; //lower case names of base vocations (empty = any); promoted vocations count as the base one
	uint32_t goal, points;
	bool hidden; //name and description are only shown after it is unlocked
	uint32_t gold;
	uint64_t exp;
	uint16_t itemId, itemCount;
};

//Account achievements: shared by every character of the account (table `account_achievements`).
//The progress is kept in memory and written when a character of the account is saved; unlocks are written at once.
class Achievements
{
	public:
		virtual ~Achievements() {}
		static Achievements* getInstance()
		{
			static Achievements instance;
			return &instance;
		}

		//reads data/XML/achievements.xml
		bool load();

		const AchievementDef* getAchievement(const std::string& id) const;
		//by id or name; hidden achievements that are still locked are skipped unless includeHiddenLocked
		const AchievementDef* findAchievement(const std::string& nameOrId, bool includeHiddenLocked, uint32_t accountId);

		bool has(uint32_t accountId, const std::string& id);
		uint32_t getProgress(uint32_t accountId, const std::string& id);
		uint32_t getPoints(uint32_t accountId);
		uint32_t getUnlockedCount(uint32_t accountId);
		uint32_t getTotalCount() const {return definitions.size();}

		//false when the achievement does not exist or it was already unlocked
		bool unlock(Player* player, const std::string& id);
		//true when this made it unlock
		bool addProgress(Player* player, const std::string& id, uint32_t amount);

		//events
		void onKill(Player* player, const std::string& monsterName);
		void onLevel(Player* player);
		void onSkill(Player* player, skills_t skill);
		void onLogin(Player* player);

		//writes the pending progress of the account
		void save(uint32_t accountId);

		//ranking of the accounts by achievement points ("!rank achievements"); the account of the player is highlighted
		std::string getRanking(Player* player);

		//text of "!achievements [page|name]" (empty when the name is not found)
		std::string getDescription(Player* player, const std::string& param);

		//data of the OTClient achievements window (extended opcode, see data/creaturescripts/scripts/extendedopcode.lua):
		//request "overview" -> totals, categories, vocation sub categories and the achievements closest to be completed;
		//request "list|Category|Sub" (Sub may be empty) -> the achievements of that category (hidden locked ones are masked)
		std::string getClientData(Player* player, const std::string& request);

	private:
		Achievements() {}

		struct Entry
		{
			Entry(): progress(0), unlockedAt(0), playerId(0) {}
			uint32_t progress;
			time_t unlockedAt;
			uint32_t playerId;
		};

		struct AccountData
		{
			std::map<std::string, Entry> entries;
			std::set<std::string> dirty;
		};

		bool matchesVocation(const AchievementDef& def, const Player* player) const;
		uint32_t getCurrent(Player* player, const AchievementDef& def, bool done);
		AccountData& getData(uint32_t accountId);
		void write(uint32_t accountId, const std::string& id, const Entry& entry);
		void complete(Player* player, const AchievementDef* def, Entry& entry);

		typedef std::vector<AchievementDef> AchievementList;
		AchievementList definitions;
		std::map<uint32_t, AccountData> accounts;
};

#define g_achievements Achievements::getInstance()
#endif
