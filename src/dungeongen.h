////////////////////////////////////////////////////////////////////////
// Dungeon generator: shapes (cave, drunkard's walk), ground brushes with automatic borders and decoration, ported from
// Remere's Map Editor (GPLv3). The materials (borders.xml, grounds.xml, doodads.xml) and the presets are the ones of the editor,
// copied to data/dungeons/. The Lua side (data/lib/410-dungeons.lua) only asks for a preset to be generated in a region of the
// map and gets back the points it needs (start, boss, gate, monsters).
////////////////////////////////////////////////////////////////////////

#ifndef __DUNGEONGEN__
#define __DUNGEONGEN__

#include "position.h"

#include <string>
#include <random>
#include <vector>
#include <map>
#include <stdint.h>

// Cellular-automata cave shape: noise smoothed by majority voting, trimmed to its largest connected region.
// outFloor: width*height bools (row-major), true = floor. The outer ring is always wall. Returns false when nothing is left.
class CaveGenerator
{
	public:
		static bool generate(std::vector<bool>& outFloor, int width, int height, double fillRatio, int iterations, uint32_t seed);
};

// Drunkard's walk shape: walkers carve random 4-directional paths until `fillRatio` of the interior is floor.
class DrunkardWalkGenerator
{
	public:
		static bool generate(std::vector<bool>& outFloor, int width, int height, double fillRatio, int walkerCount, uint32_t seed);
};

// BSP shape: recursively splits the area, carves a room in every leaf and connects sibling rooms with corridors (plus a few loops).
class BspGenerator
{
	public:
		enum CorridorStyle
		{
			CORRIDOR_STRAIGHT = 0, // two straight legs (an "L") between room centers
			CORRIDOR_ASTAR = 1 // A* path: winds, reuses existing corridors, avoids cutting through other rooms
		};

		struct Params
		{
			Params(): corridorStyle(CORRIDOR_STRAIGHT), minLeafSize(10), maxDepth(5), corridorWidth(2), extraLoopChance(0.15), shapeVariety(0.6) {}
			int corridorStyle;
			int minLeafSize; // smallest partition before it becomes a room
			int maxDepth; // recursion depth cap
			int corridorWidth; // tiles wide
			double extraLoopChance; // chance per nearby unconnected room pair to add a loop corridor
			double shapeVariety; // chance a room is not a rectangle
		};

		// one room (bounding box) and how many corridor hops it is from the entrance room (room 0)
		struct RoomInfo
		{
			int x, y, w, h;
			int depth;
		};

		// outFloor: width*height bools (row-major), true = floor; the outer ring is always wall. When outPillars is not NULL the pillar
		// spots are reported there (they stay floor in outFloor). Returns false when the area is too small for even one room.
		static bool generate(std::vector<bool>& outFloor, int width, int height, uint32_t seed, const Params& params,
			std::vector<std::pair<int, int> >* outPillars = NULL, std::vector<RoomInfo>* outRooms = NULL);
};

struct DungeonPoint
{
	int x, y;
};

// What the generator gives back (all positions are absolute map positions)
struct DungeonResult
{
	int width, height;
	Position origin;
	Position start, boss;
	std::vector<Position> gate; // closes the arena of the boss: every floor tile at the same walking distance from the boss
	std::vector<Position> spots; // spread points for elites, altars... (farthest first)
	std::vector<Position> spawns; // monster points (spaced), already outside the arena and away from the start
	std::vector<Position> arena; // floor tiles of the boss arena
	int pathLength;
};

class DungeonGen
{
	public:
		// the border types and the neighbour masks of the editor
		enum BorderType
		{
			BORDER_NONE = 0, NORTH_HORIZONTAL = 1, EAST_HORIZONTAL = 2, SOUTH_HORIZONTAL = 3, WEST_HORIZONTAL = 4,
			NORTHWEST_CORNER = 5, NORTHEAST_CORNER = 6, SOUTHWEST_CORNER = 7, SOUTHEAST_CORNER = 8,
			NORTHWEST_DIAGONAL = 9, NORTHEAST_DIAGONAL = 10, SOUTHEAST_DIAGONAL = 11, SOUTHWEST_DIAGONAL = 12
		};

		enum TileAlignment
		{
			TILE_NORTHWEST = 1, TILE_NORTH = 2, TILE_NORTHEAST = 4, TILE_WEST = 8, TILE_EAST = 16,
			TILE_SOUTHWEST = 32, TILE_SOUTH = 64, TILE_SOUTHEAST = 128
		};

		// wall alignments (a wall brush has one item list per alignment) and the neighbour bits of the walls
		enum WallType
		{
			WALL_POLE = 0, WALL_SOUTH_END = 1, WALL_EAST_END = 2, WALL_NORTHWEST_DIAGONAL = 3, WALL_WEST_END = 4, WALL_NORTHEAST_DIAGONAL = 5,
			WALL_HORIZONTAL = 6, WALL_SOUTH_T = 7, WALL_NORTH_END = 8, WALL_VERTICAL = 9, WALL_SOUTHWEST_DIAGONAL = 10, WALL_EAST_T = 11,
			WALL_SOUTHEAST_DIAGONAL = 12, WALL_WEST_T = 13, WALL_NORTH_T = 14, WALL_INTERSECTION = 15, WALL_UNTOUCHABLE = 16
		};

		enum WallTileAlignment
		{
			WALLTILE_NORTH = 1, WALLTILE_WEST = 2, WALLTILE_EAST = 4, WALLTILE_SOUTH = 8
		};

		static DungeonGen* getInstance()
		{
			static DungeonGen instance;
			return &instance;
		}

		// reads data/dungeons/materials/{borders,grounds,doodads}.xml; returns false (and logs) when something is wrong
		bool loadMaterials();
		bool isLoaded() const {return loaded;}

		// generates the preset (data/dungeons/presets/<name>.xml) in the region [origin, origin + size). The tiles are created in
		// the map. Returns false and sets `error` on failure.
		bool generate(const std::string& preset, const Position& origin, int width, int height, uint32_t seed, DungeonResult& result, std::string& error);

		// removes every item (ground included) of the region
		void clear(const Position& origin, int width, int height);

		static void initBorderTypes(uint32_t* borderTypes);
		static void initWallTypes(uint32_t* full, uint32_t* half);

	private:
		DungeonGen(): loaded(false), rng(1) {}

		struct Border
		{
			Border() {for(int i = 0; i < 13; ++i) tiles[i] = 0;}
			uint16_t tiles[13]; // by BorderType
		};

		struct BorderBlock
		{
			BorderBlock(): outer(true), border(NULL), to(0xFFFFFFFF) {}
			bool outer;
			const Border* border; // NULL = no border item
			uint32_t to; // brush id, 0 = nothing, 0xFFFFFFFF = anything
			std::string toName;
		};

		struct Ground
		{
			Ground(): id(0), zOrder(0), totalChance(0), hasOuter(false), hasInner(false), hasOuterZilch(false), hasInnerZilch(false), hateFriends(false) {}
			uint32_t id;
			std::string name;
			int zOrder, totalChance;
			std::vector<std::pair<int, uint16_t> > items; // cumulative chance, item id
			std::vector<BorderBlock> borders;
			bool hasOuter, hasInner, hasOuterZilch, hasInnerZilch;
			std::vector<std::string> friendNames;
			std::vector<uint32_t> friends;
			bool hateFriends;
		};

		struct Doodad
		{
			std::string name;
			std::vector<std::pair<int, uint16_t> > items; // cumulative chance, item id
			int totalChance;
		};

		struct FloorEntry
		{
			std::string brush;
			int mode, percent, size;
		};

		struct DecorEntry
		{
			std::string brush;
			int where, placement, chance;
		};

		// a wall brush: wall items per alignment (cumulative chance, item id)
		struct Wall
		{
			Wall(): id(0) {for(int i = 0; i < 17; ++i) total[i] = 0;}
			uint32_t id;
			std::string name;
			int total[17];
			std::vector<std::pair<int, uint16_t> > items[17];
			std::vector<std::string> friendNames;
			std::vector<uint32_t> friends;
		};

		struct Preset
		{
			Preset(): algorithm(0), caveFill(45), caveIterations(5), drunkardFill(40), drunkardWalkers(1), pillars(0), minRoomSize(10),
				corridorWidth(2), corridorStyle(0), extraLoops(15), roomVariety(60) {}
			int algorithm, caveFill, caveIterations, drunkardFill, drunkardWalkers;
			int pillars, minRoomSize, corridorWidth, corridorStyle, extraLoops, roomVariety;
			std::string floorBrush, wallBrush, fillBrush, corridorFloor;
			std::vector<FloorEntry> floors;
			std::vector<DecorEntry> decor;
		};

		bool loadBorders(const std::string& path);
		bool loadGrounds(const std::string& path);
		bool loadDoodads(const std::string& path);
		bool loadWalls(const std::string& path);
		const Wall* getWall(const std::string& name) const;
		const Wall* getWallById(uint32_t id) const {return id > 0 && id <= walls.size() ? &walls[id - 1] : NULL;}
		uint16_t pickWallItem(const Wall& wall, int alignment);
		bool loadPreset(const std::string& name, Preset& preset, std::string& error);

		const Ground* getGround(const std::string& name) const;
		const Ground* getGroundById(uint32_t id) const {return id > 0 && id <= grounds.size() ? &grounds[id - 1] : NULL;}
		uint16_t pickItem(const std::vector<std::pair<int, uint16_t> >& items, int total) const;
		const BorderBlock* getBrushTo(const Ground* first, const Ground* second) const;
		bool friendOf(const Ground* a, const Ground* b) const;
		void borderize(const std::vector<int>& grid, int width, int height, int x, int y, std::vector<uint16_t>& out) const;

		bool loaded;
		std::mt19937 rng;
		uint32_t borderTypes[256];
		uint32_t wallFull[16], wallHalf[16];
		std::vector<Wall> walls; // id - 1
		std::map<int, Border> borders;
		std::vector<Ground> grounds; // id - 1
		std::map<std::string, uint32_t> groundByName;
		std::map<std::string, Doodad> doodads;
};

#define g_dungeonGen DungeonGen::getInstance()

#endif
