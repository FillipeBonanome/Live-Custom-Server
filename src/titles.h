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

#ifndef __TITLES__
#define __TITLES__
#include "otsystem.h"
#include "enums.h"

class Player;

enum TitleType_t
{
	TITLE_LEVEL = 0, //reach a level (the character)
	TITLE_SKILL, //reach a skill or the magic level (the character)
	TITLE_KILL, //kills of a monster by the character (bestiary count)
	TITLE_CUSTOM, //given by scripts: doPlayerAddTitle(cid, "id")
	TITLE_CATEGORY //kills of every monster of a bestiary category (data/XML/bestiary_categories.xml), counted from the bestiary of the character
};

struct TitleDef
{
	TitleDef(): type(TITLE_CUSTOM), skill(SKILL_FIST), goal(1), hidden(false), bestiaryId(0) {}

	std::string id, name, namePt, description;
	TitleType_t type;
	skills_t skill; //TITLE_SKILL (SKILL__MAGLEVEL = magic level)
	uint32_t goal;
	std::string monster; //TITLE_KILL: monster name
	std::string category; //TITLE_CATEGORY: bestiary category
	bool hidden; //only shown after it is unlocked
	uint32_t bestiaryId; //TITLE_KILL: resolved from the monster
	std::vector<std::pair<ConditionParam_t, int32_t> > buffs;
	std::string buffText; //"+2 sword fighting, +3% dodge"

	//name in the language of the player (namePt is optional, falls back to the english name)
	const std::string& getName(bool portuguese) const {return portuguese && !namePt.empty() ? namePt : name;}
};

//Titles: unlocked and worn per character. The worn title gives its buffs (a permanent CONDITION_ATTRIBUTES) and shows when
//somebody looks at the player. The characters unlock them by their own progress (level, skill, kills) or by scripts.
class Titles
{
	public:
		virtual ~Titles() {}
		static Titles* getInstance()
		{
			static Titles instance;
			return &instance;
		}

		static const uint32_t CONDITION_SUBID = 8300;

		//reads data/XML/titles.xml (after the monsters are loaded)
		bool load();

		const TitleDef* getTitle(const std::string& id) const;
		std::string getName(const std::string& id, bool portuguese = false) const;

		//titles the player has, in the order of the catalog
		std::vector<const TitleDef*> getOwned(const Player* player) const;

		//true when it was new
		bool unlock(Player* player, const std::string& id, bool announce = true);

		//param = number in the owned list (as shown by getOwnedText) or title name/id; empty/"none" removes the title.
		//returns false when the player does not have it; name receives the worn title ("" when removed)
		bool equip(Player* player, const std::string& param, std::string& name);

		//re-creates the buff condition of the worn title (login, equip)
		void apply(Player* player);

		//events
		void onLogin(Player* player);
		void onLevel(Player* player);
		void onSkill(Player* player, skills_t skill);
		void onKill(Player* player, uint32_t bestiaryId);

		//numbered list of the titles of the player (NPC)
		std::string getOwnedText(const Player* player) const;
		//all the titles ("!titles [page]")
		std::string getListText(const Player* player, const std::string& param) const;
		//data of the OTClient titles window (extended opcode): "overview" -> totals, worn title and categories;
		//"list|Category" -> the titles of the category (Level, Skills, Kills, Bosses, Collection); hidden locked ones are masked
		std::string getClientData(Player* player, const std::string& request) const;

	private:
		Titles() {}

		bool check(Player* player, const TitleDef& def) const;
		void checkAll(Player* player, bool announce, TitleType_t type, int32_t skill = -1, uint32_t bestiaryId = 0);
		std::string getRequirement(const TitleDef& def) const;

		typedef std::vector<TitleDef> TitleList;
		TitleList definitions;
};

#define g_titles Titles::getInstance()
#endif
