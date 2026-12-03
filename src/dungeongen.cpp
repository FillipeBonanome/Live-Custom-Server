////////////////////////////////////////////////////////////////////////
// Dungeon generator (see dungeongen.h). The border logic, the floor variants and the decoration are ported from Remere's Map Editor
// (ground_brush.cpp, editor.cpp), GPLv3.
////////////////////////////////////////////////////////////////////////
#include "otpch.h"

#include <algorithm>
#include <cmath>
#include <iostream>
#include <queue>
#include <random>
#include <set>

#include "dungeongen.h"
#include "tools.h"
#include "game.h"
#include "tile.h"
#include "item.h"
#include "iomap.h"

extern Game g_game;

namespace
{
	const uint32_t ANY_BRUSH = 0xFFFFFFFF;

	float valueHash(int x, int y, uint32_t seed)
	{
		uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + seed * 2246822519u;
		h = (h ^ (h >> 13)) * 1274126177u;
		h ^= h >> 16;
		return (h & 0xFFFF) / 65536.0f;
	}

	// smooth value noise with a feature size of about `size` tiles
	float smoothNoise(float x, float y, float size, uint32_t seed)
	{
		float fx = x / size, fy = y / size;
		int ix = (int)std::floor(fx), iy = (int)std::floor(fy);
		float tx = fx - ix, ty = fy - iy;
		tx = tx * tx * (3.0f - 2.0f * tx);
		ty = ty * ty * (3.0f - 2.0f * ty);
		float a = valueHash(ix, iy, seed), b = valueHash(ix + 1, iy, seed);
		float c = valueHash(ix, iy + 1, seed), d = valueHash(ix + 1, iy + 1, seed);
		return (a + (b - a) * tx) + ((c + (d - c) * tx) - (a + (b - a) * tx)) * ty;
	}

	int edgeToType(const std::string& edge)
	{
		if(edge == "n") return DungeonGen::NORTH_HORIZONTAL;
		if(edge == "e") return DungeonGen::EAST_HORIZONTAL;
		if(edge == "s") return DungeonGen::SOUTH_HORIZONTAL;
		if(edge == "w") return DungeonGen::WEST_HORIZONTAL;
		if(edge == "cnw") return DungeonGen::NORTHWEST_CORNER;
		if(edge == "cne") return DungeonGen::NORTHEAST_CORNER;
		if(edge == "csw") return DungeonGen::SOUTHWEST_CORNER;
		if(edge == "cse") return DungeonGen::SOUTHEAST_CORNER;
		if(edge == "dnw") return DungeonGen::NORTHWEST_DIAGONAL;
		if(edge == "dne") return DungeonGen::NORTHEAST_DIAGONAL;
		if(edge == "dsw") return DungeonGen::SOUTHWEST_DIAGONAL;
		if(edge == "dse") return DungeonGen::SOUTHEAST_DIAGONAL;
		return DungeonGen::BORDER_NONE;
	}

	bool nodeIs(xmlNodePtr node, const char* name)
	{
		return node->type == XML_ELEMENT_NODE && xmlStrcmp(node->name, (const xmlChar*)name) == 0;
	}

	std::string attr(xmlNodePtr node, const char* name)
	{
		std::string value;
		readXMLString(node, name, value);
		return value;
	}

	struct Cluster
	{
		uint32_t alignment;
		int z;
		const void* border;
		bool operator<(const Cluster& other) const {return other.z > z;}
	};
}

// ---------------------------------------------------------------------------------------------------------------------------
// Materials
// ---------------------------------------------------------------------------------------------------------------------------

bool DungeonGen::loadMaterials()
{
	loaded = false;
	borders.clear();
	grounds.clear();
	groundByName.clear();
	doodads.clear();
	walls.clear();
	initBorderTypes(borderTypes);
	initWallTypes(wallFull, wallHalf);

	if(!loadBorders(getFilePath(FILE_TYPE_OTHER, "dungeons/materials/borders.xml")) ||
		!loadGrounds(getFilePath(FILE_TYPE_OTHER, "dungeons/materials/grounds.xml")) ||
		!loadDoodads(getFilePath(FILE_TYPE_OTHER, "dungeons/materials/doodads.xml")) ||
		!loadWalls(getFilePath(FILE_TYPE_OTHER, "dungeons/materials/walls.xml")))
		return false;

	// names -> ids, now that every brush is known
	for(std::vector<Ground>::iterator it = grounds.begin(); it != grounds.end(); ++it)
	{
		for(std::vector<BorderBlock>::iterator bit = it->borders.begin(); bit != it->borders.end(); ++bit)
		{
			if(bit->toName.empty())
				continue;

			std::map<std::string, uint32_t>::const_iterator found = groundByName.find(bit->toName);
			if(found == groundByName.end())
				bit->to = 0xFFFFFFFE; // an unknown brush never matches
			else
				bit->to = found->second;
		}

		for(std::vector<std::string>::const_iterator fit = it->friendNames.begin(); fit != it->friendNames.end(); ++fit)
		{
			if(*fit == "all")
				it->friends.push_back(ANY_BRUSH);
			else
			{
				std::map<std::string, uint32_t>::const_iterator found = groundByName.find(*fit);
				if(found != groundByName.end())
					it->friends.push_back(found->second);
			}
		}
	}

	std::clog << "> Dungeon materials: " << grounds.size() << " ground brushes, " << walls.size() << " wall brushes, " << borders.size() << " borders, " << doodads.size() << " doodads." << std::endl;
	loaded = true;
	return true;
}

bool DungeonGen::loadBorders(const std::string& path)
{
	xmlDocPtr doc = xmlParseFile(path.c_str());
	if(!doc)
	{
		std::clog << "[Error - DungeonGen::loadBorders] Cannot load " << path << std::endl;
		return false;
	}

	xmlNodePtr root = xmlDocGetRootElement(doc);
	for(xmlNodePtr node = root ? root->children : NULL; node; node = node->next)
	{
		int32_t id = 0;
		if(!nodeIs(node, "border") || !readXMLInteger(node, "id", id))
			continue;

		Border& border = borders[id];
		for(xmlNodePtr item = node->children; item; item = item->next)
		{
			int32_t itemId = 0;
			if(!nodeIs(item, "borderitem") || !readXMLInteger(item, "item", itemId))
				continue;

			int type = edgeToType(attr(item, "edge"));
			if(type != BORDER_NONE)
				border.tiles[type] = (uint16_t)itemId;
		}
	}

	xmlFreeDoc(doc);
	return true;
}

bool DungeonGen::loadGrounds(const std::string& path)
{
	xmlDocPtr doc = xmlParseFile(path.c_str());
	if(!doc)
	{
		std::clog << "[Error - DungeonGen::loadGrounds] Cannot load " << path << std::endl;
		return false;
	}

	xmlNodePtr root = xmlDocGetRootElement(doc);
	for(xmlNodePtr node = root ? root->children : NULL; node; node = node->next)
	{
		if(!nodeIs(node, "brush") || attr(node, "type") != "ground")
			continue;

		Ground ground;
		ground.name = attr(node, "name");
		ground.id = (uint32_t)grounds.size() + 1;
		int32_t intValue = 0;
		if(readXMLInteger(node, "z-order", intValue))
			ground.zOrder = intValue;

		for(xmlNodePtr child = node->children; child; child = child->next)
		{
			if(nodeIs(child, "item"))
			{
				int32_t id = 0, chance = 0;
				if(readXMLInteger(child, "id", id) && readXMLInteger(child, "chance", chance))
				{
					ground.totalChance += chance;
					ground.items.push_back(std::make_pair(ground.totalChance, (uint16_t)id));
				}
			}
			else if(nodeIs(child, "border"))
			{
				BorderBlock block;
				int32_t borderId = 0;
				if(readXMLInteger(child, "id", borderId))
				{
					if(borderId != 0)
					{
						std::map<int, Border>::const_iterator found = borders.find(borderId);
						if(found == borders.end())
						{
							std::clog << "[Warning - DungeonGen] Brush '" << ground.name << "': unknown border id " << borderId << std::endl;
							continue;
						}

						block.border = &found->second;
					}
				}
				else if(readXMLInteger(child, "ground_equivalent", intValue))
				{
					// inline border: its borderitem children
					Border& inlineBorder = borders[-(int)(ground.id * 100 + ground.borders.size())];
					for(xmlNodePtr item = child->children; item; item = item->next)
					{
						int32_t itemId = 0;
						if(!nodeIs(item, "borderitem") || !readXMLInteger(item, "item", itemId))
							continue;

						int type = edgeToType(attr(item, "edge"));
						if(type != BORDER_NONE)
							inlineBorder.tiles[type] = (uint16_t)itemId;
					}

					block.border = &inlineBorder;
				}
				else
					continue;

				std::string to = attr(child, "to");
				if(to.empty() || to == "all")
					block.to = ANY_BRUSH;
				else if(to == "none")
					block.to = 0;
				else
					block.toName = to;

				block.outer = attr(child, "align") != "inner";
				if(block.outer)
				{
					if(block.to == 0)
						ground.hasOuterZilch = true;
					else
						ground.hasOuter = true;
				}
				else
				{
					if(block.to == 0)
						ground.hasInnerZilch = true;
					else
						ground.hasInner = true;
				}

				ground.borders.push_back(block);
			}
			else if(nodeIs(child, "friend") || nodeIs(child, "enemy"))
			{
				std::string name = attr(child, "name");
				if(!name.empty())
					ground.friendNames.push_back(name);

				ground.hateFriends = nodeIs(child, "enemy");
			}
		}

		if(ground.items.empty())
			continue;

		groundByName[ground.name] = ground.id;
		grounds.push_back(ground);
	}

	xmlFreeDoc(doc);
	return true;
}

bool DungeonGen::loadDoodads(const std::string& path)
{
	xmlDocPtr doc = xmlParseFile(path.c_str());
	if(!doc)
	{
		std::clog << "[Error - DungeonGen::loadDoodads] Cannot load " << path << std::endl;
		return false;
	}

	xmlNodePtr root = xmlDocGetRootElement(doc);
	for(xmlNodePtr node = root ? root->children : NULL; node; node = node->next)
	{
		if(!nodeIs(node, "brush") || attr(node, "type") != "doodad")
			continue;

		Doodad doodad;
		doodad.name = attr(node, "name");
		doodad.totalChance = 0;
		for(xmlNodePtr child = node->children; child; child = child->next)
		{
			int32_t id = 0, chance = 0;
			if(nodeIs(child, "item") && readXMLInteger(child, "id", id) && readXMLInteger(child, "chance", chance))
			{
				doodad.totalChance += chance;
				doodad.items.push_back(std::make_pair(doodad.totalChance, (uint16_t)id));
			}
		}

		if(!doodad.items.empty())
			doodads[doodad.name] = doodad;
	}

	xmlFreeDoc(doc);
	return true;
}

bool DungeonGen::loadWalls(const std::string& path)
{
	xmlDocPtr doc = xmlParseFile(path.c_str());
	if(!doc)
	{
		std::clog << "[Error - DungeonGen::loadWalls] Cannot load " << path << std::endl;
		return false;
	}

	static const char* types[17] = {"pole", "south end", "east end", "corner", "west end", "northeast diagonal", "horizontal", "south T",
		"north end", "vertical", "southwest diagonal", "east T", "southeast diagonal", "west T", "north T", "intersection", "untouchable"};

	xmlNodePtr root = xmlDocGetRootElement(doc);
	for(xmlNodePtr node = root ? root->children : NULL; node; node = node->next)
	{
		if(!nodeIs(node, "brush") || attr(node, "type") != "wall")
			continue;

		Wall wall;
		wall.name = attr(node, "name");
		wall.id = (uint32_t)walls.size() + 1;
		for(xmlNodePtr child = node->children; child; child = child->next)
		{
			if(nodeIs(child, "friend"))
			{
				std::string name = attr(child, "name");
				if(!name.empty())
					wall.friendNames.push_back(name);

				continue;
			}

			if(!nodeIs(child, "wall"))
				continue;

			std::string type = attr(child, "type");
			int alignment = -1;
			if(type == "northwest diagonal" || type == "corner")
				alignment = WALL_NORTHWEST_DIAGONAL;
			else
			{
				for(int i = 0; i < 17 && alignment < 0; ++i)
				{
					if(type == types[i] && i != WALL_NORTHWEST_DIAGONAL)
						alignment = i;
				}
			}

			if(alignment < 0)
				continue;

			for(xmlNodePtr item = child->children; item; item = item->next)
			{
				int32_t id = 0, chance = 0;
				if(!nodeIs(item, "item") || !readXMLInteger(item, "id", id))
					continue;

				readXMLInteger(item, "chance", chance);
				wall.total[alignment] += chance;
				wall.items[alignment].push_back(std::make_pair(wall.total[alignment], (uint16_t)id));
			}
		}

		walls.push_back(wall);
	}

	xmlFreeDoc(doc);
	return true;
}

const DungeonGen::Wall* DungeonGen::getWall(const std::string& name) const
{
	for(size_t i = 0; i < walls.size(); ++i)
	{
		if(walls[i].name == name)
			return &walls[i];
	}

	return NULL;
}

// an item of the wall for the alignment, 0 when the brush has none (the editor takes the first item when every chance is 0)
uint16_t DungeonGen::pickWallItem(const Wall& wall, int alignment)
{
	if(alignment < 0 || alignment > 16 || wall.items[alignment].empty())
		return 0;

	if(wall.total[alignment] <= 0)
		return wall.items[alignment].front().second;

	int chance = 1 + (int)(rng() % wall.total[alignment]);
	for(size_t i = 0; i < wall.items[alignment].size(); ++i)
	{
		if(chance <= wall.items[alignment][i].first)
			return wall.items[alignment][i].second;
	}

	return wall.items[alignment].front().second;
}

bool DungeonGen::loadPreset(const std::string& name, Preset& preset, std::string& error)
{
	std::string file = name;
	for(size_t i = 0; i < file.size(); ++i)
	{
		if(file[i] == '/' || file[i] == '\\' || file[i] == ':')
		{
			error = "invalid preset name";
			return false;
		}
	}

	xmlDocPtr doc = xmlParseFile(getFilePath(FILE_TYPE_OTHER, "dungeons/presets/" + file + ".xml").c_str());
	if(!doc)
	{
		error = "preset '" + name + "' not found";
		return false;
	}

	xmlNodePtr root = xmlDocGetRootElement(doc);
	for(xmlNodePtr node = root ? root->children : NULL; node; node = node->next)
	{
		int32_t value = 0;
		if(nodeIs(node, "v"))
		{
			std::string key = attr(node, "key");
			readXMLInteger(node, "value", value);
			if(key == "algorithm") preset.algorithm = value;
			else if(key == "floor_brush") preset.floorBrush = attr(node, "name");
			else if(key == "wall_brush") preset.wallBrush = attr(node, "name");
			else if(key == "fill_brush") preset.fillBrush = attr(node, "name");
			else if(key == "corridor_floor") preset.corridorFloor = attr(node, "name");
			else if(key == "pillars") preset.pillars = value;
			else if(key == "min_room_size") preset.minRoomSize = value;
			else if(key == "corridor_width") preset.corridorWidth = value;
			else if(key == "corridor_style") preset.corridorStyle = value;
			else if(key == "extra_loops") preset.extraLoops = value;
			else if(key == "room_variety") preset.roomVariety = value;
			else if(key == "cave_fill") preset.caveFill = value;
			else if(key == "cave_iterations") preset.caveIterations = value;
			else if(key == "drunkard_fill") preset.drunkardFill = value;
			else if(key == "drunkard_walkers") preset.drunkardWalkers = value;
		}
		else if(nodeIs(node, "floor"))
		{
			FloorEntry entry;
			entry.brush = attr(node, "brush");
			entry.mode = 0;
			entry.percent = 25;
			entry.size = 6;
			readXMLInteger(node, "mode", entry.mode);
			readXMLInteger(node, "percent", entry.percent);
			readXMLInteger(node, "size", entry.size);
			preset.floors.push_back(entry);
		}
		else if(nodeIs(node, "decor"))
		{
			DecorEntry entry;
			entry.brush = attr(node, "brush");
			entry.where = 0;
			entry.placement = 0;
			entry.chance = 10;
			readXMLInteger(node, "where", entry.where);
			readXMLInteger(node, "placement", entry.placement);
			readXMLInteger(node, "chance", entry.chance);
			preset.decor.push_back(entry);
		}
	}

	xmlFreeDoc(doc);
	return true;
}

const DungeonGen::Ground* DungeonGen::getGround(const std::string& name) const
{
	std::map<std::string, uint32_t>::const_iterator it = groundByName.find(name);
	return it == groundByName.end() ? NULL : getGroundById(it->second);
}

uint16_t DungeonGen::pickItem(const std::vector<std::pair<int, uint16_t> >& items, int total) const
{
	if(items.empty())
		return 0;

	// the editor draws a number in [1, total] and takes the first block whose cumulative chance is greater
	int chance = 1 + (int)(const_cast<DungeonGen*>(this)->rng() % std::max(1, total));
	for(size_t i = 0; i < items.size(); ++i)
	{
		if(chance < items[i].first)
			return items[i].second;
	}

	return items.front().second;
}

// ---------------------------------------------------------------------------------------------------------------------------
// Borders (GroundBrush::getBrushTo / doBorders of the editor, without optional borders and specific cases)
// ---------------------------------------------------------------------------------------------------------------------------

bool DungeonGen::friendOf(const Ground* a, const Ground* b) const
{
	for(size_t i = 0; i < a->friends.size(); ++i)
	{
		if(a->friends[i] == b->id || a->friends[i] == ANY_BRUSH)
			return !a->hateFriends;
	}

	return a->hateFriends;
}

const DungeonGen::BorderBlock* DungeonGen::getBrushTo(const Ground* first, const Ground* second) const
{
	if(first)
	{
		if(second)
		{
			if(first->zOrder < second->zOrder && second->hasOuter)
			{
				if(first->hasInner)
				{
					for(size_t i = 0; i < first->borders.size(); ++i)
					{
						const BorderBlock& bb = first->borders[i];
						if(!bb.outer && (bb.to == second->id || bb.to == ANY_BRUSH))
							return &bb;
					}
				}

				for(size_t i = 0; i < second->borders.size(); ++i)
				{
					const BorderBlock& bb = second->borders[i];
					if(bb.outer && (bb.to == first->id || bb.to == ANY_BRUSH))
						return &bb;
				}
			}
			else if(first->hasInner)
			{
				for(size_t i = 0; i < first->borders.size(); ++i)
				{
					const BorderBlock& bb = first->borders[i];
					if(!bb.outer && (bb.to == second->id || bb.to == ANY_BRUSH))
						return &bb;
				}
			}
		}
		else if(first->hasInnerZilch)
		{
			for(size_t i = 0; i < first->borders.size(); ++i)
			{
				const BorderBlock& bb = first->borders[i];
				if(!bb.outer && bb.to == 0)
					return &bb;
			}
		}
	}
	else if(second && second->hasOuterZilch)
	{
		for(size_t i = 0; i < second->borders.size(); ++i)
		{
			const BorderBlock& bb = second->borders[i];
			if(bb.outer && bb.to == 0)
				return &bb;
		}
	}

	return NULL;
}

// item ids of the borders of the tile (x, y), in the order the editor adds them (the first one ends on top)
void DungeonGen::borderize(const std::vector<int>& grid, int width, int height, int x, int y, std::vector<uint16_t>& out) const
{
	out.clear();
	const Ground* borderBrush = getGroundById((uint32_t)grid[(size_t)y * width + x]);

	std::pair<bool, const Ground*> neighbours[8];
	static const int offsets[8][2] = {{-1, -1}, {0, -1}, {1, -1}, {-1, 0}, {1, 0}, {-1, 1}, {0, 1}, {1, 1}};
	for(int i = 0; i < 8; ++i)
	{
		int nx = x + offsets[i][0], ny = y + offsets[i][1];
		const Ground* other = NULL;
		if(nx >= 0 && ny >= 0 && nx < width && ny < height)
			other = getGroundById((uint32_t)grid[(size_t)ny * width + nx]);

		neighbours[i] = std::make_pair(false, other);
	}

	std::vector<Cluster> borderList;
	for(int i = 0; i < 8; ++i)
	{
		if(neighbours[i].first)
			continue;

		const Ground* other = neighbours[i].second;
		if(borderBrush)
		{
			if(other)
			{
				if(other->id == borderBrush->id)
					continue;

				if(other->hasOuter || borderBrush->hasInner)
				{
					if(friendOf(other, borderBrush) || friendOf(borderBrush, other))
						continue;

					uint32_t tiledata = 0;
					for(int j = i; j < 8; ++j)
					{
						if(!neighbours[j].first && neighbours[j].second && neighbours[j].second->id == other->id)
						{
							neighbours[j].first = true;
							tiledata |= 1 << j;
						}
					}

					if(tiledata != 0)
					{
						const BorderBlock* block = getBrushTo(borderBrush, other);
						if(block)
						{
							bool found = false;
							for(size_t c = 0; c < borderList.size(); ++c)
							{
								if(borderList[c].border == block->border)
								{
									borderList[c].alignment |= tiledata;
									if(borderList[c].z < other->zOrder)
										borderList[c].z = other->zOrder;

									found = true;
									break;
								}
							}

							if(!found)
							{
								Cluster cluster = {tiledata, other->zOrder, block->border};
								borderList.push_back(cluster);
							}
						}
					}
				}
			}
			else if(borderBrush->hasInnerZilch)
			{
				// border against nothing
				uint32_t tiledata = 0;
				for(int j = i; j < 8; ++j)
				{
					if(!neighbours[j].first && !neighbours[j].second)
					{
						neighbours[j].first = true;
						tiledata |= 1 << j;
					}
				}

				if(tiledata != 0)
				{
					const BorderBlock* block = getBrushTo(borderBrush, NULL);
					if(block && block->border)
					{
						Cluster cluster = {tiledata, 5000, block->border};
						borderList.push_back(cluster);
					}
				}

				continue;
			}
		}
		else if(other && other->hasOuterZilch)
		{
			uint32_t tiledata = 0;
			for(int j = i; j < 8; ++j)
			{
				if(!neighbours[j].first && neighbours[j].second && neighbours[j].second->id == other->id)
				{
					neighbours[j].first = true;
					tiledata |= 1 << j;
				}
			}

			if(tiledata != 0)
			{
				const BorderBlock* block = getBrushTo(NULL, other);
				if(block && block->border)
				{
					Cluster cluster = {tiledata, other->zOrder, block->border};
					borderList.push_back(cluster);
				}
			}
		}

		neighbours[i].first = true;
	}

	std::sort(borderList.begin(), borderList.end());
	while(!borderList.empty())
	{
		Cluster cluster = borderList.back();
		borderList.pop_back();
		const Border* border = (const Border*)cluster.border;
		if(!border)
			continue;

		BorderType directions[4] = {
			(BorderType)((borderTypes[cluster.alignment] & 0x000000FF) >> 0),
			(BorderType)((borderTypes[cluster.alignment] & 0x0000FF00) >> 8),
			(BorderType)((borderTypes[cluster.alignment] & 0x00FF0000) >> 16),
			(BorderType)((borderTypes[cluster.alignment] & 0xFF000000) >> 24)
		};

		for(int i = 0; i < 4; ++i)
		{
			BorderType direction = directions[i];
			if(direction == BORDER_NONE)
				break;

			if(border->tiles[direction])
				out.push_back(border->tiles[direction]);
			else if(direction == NORTHWEST_DIAGONAL)
			{
				out.push_back(border->tiles[WEST_HORIZONTAL]);
				out.push_back(border->tiles[NORTH_HORIZONTAL]);
			}
			else if(direction == NORTHEAST_DIAGONAL)
			{
				out.push_back(border->tiles[EAST_HORIZONTAL]);
				out.push_back(border->tiles[NORTH_HORIZONTAL]);
			}
			else if(direction == SOUTHWEST_DIAGONAL)
			{
				out.push_back(border->tiles[SOUTH_HORIZONTAL]);
				out.push_back(border->tiles[WEST_HORIZONTAL]);
			}
			else if(direction == SOUTHEAST_DIAGONAL)
			{
				out.push_back(border->tiles[SOUTH_HORIZONTAL]);
				out.push_back(border->tiles[EAST_HORIZONTAL]);
			}
		}
	}
}

// ---------------------------------------------------------------------------------------------------------------------------
// Generation
// ---------------------------------------------------------------------------------------------------------------------------

namespace
{
	const int DX8[8] = {-1, 0, 1, -1, 1, -1, 0, 1};
	const int DY8[8] = {-1, -1, -1, 0, 0, 1, 1, 1};

	// walking distance (8 directions) over the floor from the sources; -1 = unreachable
	void flood(const std::vector<bool>& floor, int width, int height, const std::vector<size_t>& sources, std::vector<int>& dist, bool diagonal = true)
	{
		dist.assign((size_t)width * height, -1);
		std::queue<size_t> queue;
		for(size_t i = 0; i < sources.size(); ++i)
		{
			dist[sources[i]] = 0;
			queue.push(sources[i]);
		}

		while(!queue.empty())
		{
			size_t id = queue.front();
			queue.pop();
			int x = (int)(id % width), y = (int)(id / width);
			for(int d = 0; d < 8; ++d)
			{
				if(!diagonal && DX8[d] != 0 && DY8[d] != 0)
					continue;

				int nx = x + DX8[d], ny = y + DY8[d];
				if(nx < 0 || ny < 0 || nx >= width || ny >= height)
					continue;

				size_t nid = (size_t)ny * width + nx;
				if(!floor[nid] || dist[nid] != -1)
					continue;

				dist[nid] = dist[id] + 1;
				queue.push(nid);
			}
		}
	}

	size_t farthest(const std::vector<int>& dist)
	{
		size_t best = 0;
		for(size_t i = 0; i < dist.size(); ++i)
		{
			if(dist[i] > dist[best])
				best = i;
		}

		return best;
	}
}

bool DungeonGen::generate(const std::string& presetName, const Position& origin, int width, int height, uint32_t seed, DungeonResult& result, std::string& error)
{
	if(!loaded && !loadMaterials())
	{
		error = "dungeon materials could not be loaded";
		return false;
	}

	if(width < 20 || height < 20 || width > 120 || height > 120)
	{
		error = "the size must be between 20 and 120 tiles";
		return false;
	}

	Preset preset;
	if(!loadPreset(presetName, preset, error))
		return false;

	const Ground* floorGround = getGround(preset.floorBrush);
	if(!floorGround)
	{
		error = "the floor brush of the preset does not exist in the materials";
		return false;
	}

	// the wall brush is either a ground (caves: rock, earth...) or a real wall brush (walls with corners and ends)
	const Ground* wallGround = getGround(preset.wallBrush);
	const Wall* wallBrush = wallGround ? NULL : getWall(preset.wallBrush);
	if(!wallGround && !wallBrush)
	{
		error = "the wall brush of the preset does not exist in the materials";
		return false;
	}

	const Ground* fillGround = preset.fillBrush.empty() ? NULL : getGround(preset.fillBrush);
	const Ground* corridorGround = preset.corridorFloor.empty() ? NULL : getGround(preset.corridorFloor);

	if(preset.algorithm != 0 && preset.algorithm != 1 && preset.algorithm != 2)
	{
		error = "the algorithm of the preset is not supported yet (cave, BSP and drunkard's walk work)";
		return false;
	}

	// The outer borders of a ground wall (earth...) usually BLOCK and sit on the floor tiles next to the wall: one tile on each side of a
	// corridor or room is lost. The rooms and the corridors of the preset are widened by 2 so the walkable size is the one the preset asks.
	int widen = 0;
	if(wallGround)
	{
		for(size_t b = 0; b < wallGround->borders.size() && !widen; ++b)
		{
			const BorderBlock& block = wallGround->borders[b];
			if(!block.outer || !block.border)
				continue;

			for(int t = 1; t <= 12; ++t)
			{
				if(block.border->tiles[t] && Item::items[block.border->tiles[t]].blockSolid)
				{
					widen = 2;
					break;
				}
			}
		}
	}

	const int roomSizeEff = preset.minRoomSize + widen, corridorEff = preset.corridorWidth + widen;
	if(preset.algorithm == 1 && (width < std::max(4, roomSizeEff) * 2 + 2 || height < std::max(4, roomSizeEff) * 2 + 2))
	{
		error = "the area is too small for the room size of the preset";
		return false;
	}

	rng.seed(seed);
	const size_t cellCount = (size_t)width * height;
	enum {R_FLOOR = 0, R_WALL = 1, R_FILL = 2, R_NONE = 3, R_OUT = 4};

	std::vector<bool> floor;
	std::vector<char> role(cellCount, R_NONE);
	std::vector<int> grid2, grid3;
	std::vector<std::vector<uint16_t> > borderOf;
	std::vector<uint16_t> wallItem;
	std::vector<char> walk;
	std::vector<int> distStart, distBoss;
	std::vector<int> roomOf;
	std::vector<char> corridorMask;
	std::vector<BspGenerator::RoomInfo> rooms;
	std::vector<char> cornerFill;
	size_t startId = 0, bossId = 0;
	int bestD = -1;
	bool built = false;

	// a shape may smooth itself down to nothing, be too small or too cramped once the blocking items are counted: a few seeds are tried
	for(int attempt = 0; attempt < 10 && !built; ++attempt)
	{
		const uint32_t shapeSeed = seed + 7919u * attempt;
		rooms.clear();
		bool ok = false;
		if(preset.algorithm == 0)
			ok = CaveGenerator::generate(floor, width, height, preset.caveFill / 100.0, preset.caveIterations, shapeSeed);
		else if(preset.algorithm == 2)
			ok = DrunkardWalkGenerator::generate(floor, width, height, preset.drunkardFill / 100.0, preset.drunkardWalkers, shapeSeed);
		else
		{
			BspGenerator::Params bsp;
			bsp.minLeafSize = roomSizeEff;
			bsp.corridorWidth = corridorEff;
			bsp.extraLoopChance = preset.extraLoops / 100.0;
			bsp.shapeVariety = preset.roomVariety / 100.0;
			bsp.corridorStyle = preset.corridorStyle == 1 ? BspGenerator::CORRIDOR_ASTAR : BspGenerator::CORRIDOR_STRAIGHT;
			std::vector<std::pair<int, int> > pillars;
			ok = BspGenerator::generate(floor, width, height, shapeSeed, bsp, preset.pillars == 1 ? &pillars : NULL, &rooms);
			if(ok)
			{
				// solid pillars: a hole in the floor that is painted with the wall brush
				for(size_t i = 0; i < pillars.size(); ++i)
					floor[(size_t)pillars[i].second * width + pillars[i].first] = false;

				roomOf.assign(cellCount, -1);
				for(size_t i = 0; i < rooms.size(); ++i)
				{
					for(int y = rooms[i].y; y < rooms[i].y + rooms[i].h; ++y)
					{
						for(int x = rooms[i].x; x < rooms[i].x + rooms[i].w; ++x)
						{
							size_t id = (size_t)y * width + x;
							if(id < cellCount && floor[id] && roomOf[id] < 0)
								roomOf[id] = (int)i;
						}
					}
				}

				corridorMask.assign(cellCount, 0);
				for(size_t id = 0; id < cellCount; ++id)
				{
					if(floor[id] && roomOf[id] < 0)
						corridorMask[id] = 1;
				}
			}
		}

		if(!ok)
			continue;

		size_t floorCount = 0;
		for(size_t i = 0; i < cellCount; ++i)
		{
			if(floor[i])
				++floorCount;
		}

		if(floorCount < cellCount / (preset.algorithm == 1 ? 14 : 6))
			continue;

		// roles: floor; wall (with a fill brush only the ring that touches the floor, which is the wall); fill beyond the ring
		auto isFloorAt = [&](int x, int y) -> bool {return x >= 0 && y >= 0 && x < width && y < height && floor[(size_t)y * width + x];};
		for(int y = 0; y < height; ++y)
		{
			for(int x = 0; x < width; ++x)
			{
				size_t id = (size_t)y * width + x;
				if(floor[id])
				{
					role[id] = R_FLOOR;
					continue;
				}

				bool nearFloor = false;
				for(int d = 0; d < 8 && !nearFloor; ++d)
					nearFloor = isFloorAt(x + DX8[d], y + DY8[d]);

				if(fillGround)
					role[id] = nearFloor ? R_WALL : R_FILL;
				else if(wallGround || nearFloor)
					role[id] = R_WALL; // a ground wall covers everything; real walls only the ring (the rest stays empty)
				else
					role[id] = R_NONE;
			}
		}

		auto roleAt = [&](int x, int y) -> int {
			if(x < 0 || y < 0 || x >= width || y >= height)
				return R_OUT;

			return role[(size_t)y * width + x];
		};

		// which ground each floor tile uses (floor variants of the editor)
		std::vector<const Ground*> variantBrushes(1, floorGround);
		std::vector<uint8_t> variant(cellCount, 0);
		if(corridorGround && !corridorMask.empty())
		{
			variantBrushes.push_back(corridorGround);
			for(size_t id = 0; id < cellCount; ++id)
			{
				if(floor[id] && corridorMask[id])
					variant[id] = 1;
			}
		}

		for(size_t i = 0; i < preset.floors.size() && i < 250; ++i)
		{
			const FloorEntry& e = preset.floors[i];
			const Ground* brush = getGround(e.brush);
			if(!brush || e.percent <= 0)
				continue;

			variantBrushes.push_back(brush);
			const uint8_t index = (uint8_t)(variantBrushes.size() - 1);
			std::mt19937 vrng(shapeSeed * 2654435761u + 977u * (uint32_t)(i + 1));
			std::uniform_real_distribution<double> dist(0.0, 1.0);

			if(e.mode == 0) // random
			{
				for(size_t id = 0; id < cellCount; ++id)
				{
					if(floor[id] && dist(vrng) * 100.0 < e.percent)
						variant[id] = index;
				}
			}
			else if(e.mode == 1) // patches
			{
				const float size = (float)std::max(2, e.size);
				const uint32_t noiseSeed = (uint32_t)vrng();
				std::vector<size_t> ids;
				std::vector<float> values;
				for(size_t id = 0; id < cellCount; ++id)
				{
					if(!floor[id])
						continue;

					float x = (float)(id % width), y = (float)(id / width);
					float v = (smoothNoise(x, y, size, noiseSeed) + 0.5f * smoothNoise(x, y, size / 2.5f, noiseSeed + 1)) / 1.5f;
					ids.push_back(id);
					values.push_back(v);
				}

				if(ids.empty())
					continue;

				float threshold = -1.0f;
				if(e.percent < 100)
				{
					std::vector<float> sorted(values);
					size_t cut = (size_t)((100 - e.percent) / 100.0 * sorted.size());
					if(cut >= sorted.size())
						cut = sorted.size() - 1;

					std::nth_element(sorted.begin(), sorted.begin() + cut, sorted.end());
					threshold = sorted[cut];
				}

				for(size_t k = 0; k < ids.size(); ++k)
				{
					if(values[k] >= threshold)
						variant[ids[k]] = index;
				}
			}
			else // along walls
			{
				const int reach = std::max(1, std::min(6, e.size));
				for(int y = 0; y < height; ++y)
				{
					for(int x = 0; x < width; ++x)
					{
						if(!floor[(size_t)y * width + x])
							continue;

						bool nearWall = false;
						for(int dy = -reach; dy <= reach && !nearWall; ++dy)
						{
							for(int dx = -reach; dx <= reach && !nearWall; ++dx)
							{
								int nx = x + dx, ny = y + dy;
								if(nx < 0 || ny < 0 || nx >= width || ny >= height || !floor[(size_t)ny * width + nx])
									nearWall = true;
							}
						}

						if(nearWall && dist(vrng) * 100.0 < e.percent)
							variant[(size_t)y * width + x] = index;
					}
				}
			}
		}

		// phase 2 grid (the fill has no ground yet, so its borders never cut through the wall) and phase 3 grid (with the fill)
		grid2.assign(cellCount, 0);
		cornerFill.assign(cellCount, 0);
		for(int y = 0; y < height; ++y)
		{
			for(int x = 0; x < width; ++x)
			{
				size_t id = (size_t)y * width + x;
				if(role[id] == R_FLOOR)
					grid2[id] = (int)variantBrushes[variant[id]]->id;
				else if(role[id] == R_WALL)
				{
					if(wallGround)
						grid2[id] = (int)wallGround->id;
					else
					{
						// a real wall does not cover the whole tile (diagonal pieces), so the floor goes under it...
						grid2[id] = (int)floorGround->id;
						// ...except in a dungeon corner whose see-through half faces the fill: there the fill ground goes under it
						if(fillGround && roleAt(x + 1, y) != R_FLOOR && roleAt(x - 1, y) != R_FLOOR && roleAt(x, y + 1) != R_FLOOR && roleAt(x, y - 1) != R_FLOOR)
						{
							bool fillUnder = false;
							for(int dy = -1; dy <= 1 && !fillUnder; dy += 2)
							{
								for(int dx = -1; dx <= 1 && !fillUnder; dx += 2)
								{
									if(roleAt(x + dx, y + dy) == R_FLOOR && roleAt(x - dx, y - dy) == R_FILL)
										fillUnder = true;
								}
							}

							if(fillUnder)
							{
								grid2[id] = 0;
								cornerFill[id] = 1;
							}
						}
					}
				}
			}
		}

		grid3 = grid2;
		for(size_t id = 0; id < cellCount; ++id)
		{
			if(role[id] == R_FILL || cornerFill[id])
				grid3[id] = (int)fillGround->id;
		}

		borderOf.assign(cellCount, std::vector<uint16_t>());
		walk.assign(cellCount, 0);
		wallItem.assign(cellCount, 0);
		for(int y = 0; y < height; ++y)
		{
			for(int x = 0; x < width; ++x)
			{
				size_t id = (size_t)y * width + x;
				if(role[id] == R_FLOOR || role[id] == R_WALL)
					borderize(grid2, width, height, x, y, borderOf[id]);
				else if(role[id] == R_FILL)
				{
					// fill tiles that only touch other fill tiles need no borders
					bool interior = true;
					for(int d = 0; d < 8 && interior; ++d)
						interior = roleAt(x + DX8[d], y + DY8[d]) == R_FILL;

					if(!interior)
						borderize(grid3, width, height, x, y, borderOf[id]);
				}

				if(role[id] == R_WALL && wallBrush)
				{
					// the alignment of the wall depends on which of the 4 neighbours are walls
					uint32_t tiledata = 0;
					if(roleAt(x, y - 1) == R_WALL) tiledata |= WALLTILE_NORTH;
					if(roleAt(x - 1, y) == R_WALL) tiledata |= WALLTILE_WEST;
					if(roleAt(x + 1, y) == R_WALL) tiledata |= WALLTILE_EAST;
					if(roleAt(x, y + 1) == R_WALL) tiledata |= WALLTILE_SOUTH;

					uint16_t itemId = pickWallItem(*wallBrush, (int)wallFull[tiledata]);
					if(!itemId)
						itemId = pickWallItem(*wallBrush, (int)wallHalf[tiledata]);

					if(!itemId)
					{
						// the brush has no piece for this shape: any straight piece is better than a hole
						static const int fallback[3] = {WALL_HORIZONTAL, WALL_VERTICAL, WALL_POLE};
						for(int f = 0; f < 3 && !itemId; ++f)
							itemId = pickWallItem(*wallBrush, fallback[f]);
					}

					wallItem[id] = itemId;
				}

				if(role[id] != R_FLOOR)
					continue;

				// some border and wall items block: the walkable area is smaller than the floor
				bool blocked = false;
				for(size_t b = 0; b < borderOf[id].size() && !blocked; ++b)
				{
					if(borderOf[id][b] && Item::items[borderOf[id][b]].blockSolid)
						blocked = true;
				}

				walk[id] = blocked ? 0 : 1;
			}
		}

		// the biggest walkable region (8 directions); the rest is sealed
		std::vector<bool> walkBool(cellCount, false);
		for(size_t k = 0; k < cellCount; ++k)
			walkBool[k] = walk[k] != 0;

		// regions are 4-connected (no squeezing through diagonals between blocked tiles): nothing may depend on a diagonal step
		std::vector<int> label(cellCount, -1);
		int bestLabel = -1;
		size_t bestCount = 0, walkTotal = 0;
		for(size_t k = 0; k < cellCount; ++k)
		{
			if(walk[k])
				++walkTotal;
		}

		for(size_t id = 0; id < cellCount; ++id)
		{
			if(!walk[id] || label[id] != -1)
				continue;

			std::vector<size_t> source(1, id);
			std::vector<int> tmp;
			flood(walkBool, width, height, source, tmp, false);
			size_t count = 0;
			for(size_t k = 0; k < cellCount; ++k)
			{
				if(tmp[k] >= 0)
				{
					label[k] = (int)id;
					++count;
				}
			}

			if(count > bestCount)
			{
				bestCount = count;
				bestLabel = (int)id;
			}
		}

		// the shape must not trap the player: almost all the walkable floor has to be one connected region
		if(bestLabel < 0 || bestCount < 150 || bestCount * 100 < walkTotal * 93)
			continue;

		std::vector<bool> region(cellCount, false);
		for(size_t id = 0; id < cellCount; ++id)
		{
			region[id] = walk[id] && label[id] == bestLabel;
			if(!region[id])
				walk[id] = 0;
		}

		// ...and in a BSP dungeon every room has to be reachable
		if(!rooms.empty())
		{
			bool stranded = false;
			for(size_t r = 0; r < rooms.size() && !stranded; ++r)
			{
				bool reachable = false;
				for(int y = rooms[r].y; y < rooms[r].y + rooms[r].h && !reachable; ++y)
				{
					for(int x = rooms[r].x; x < rooms[r].x + rooms[r].w && !reachable; ++x)
					{
						size_t id = (size_t)y * width + x;
						if(id < cellCount && region[id])
							reachable = true;
					}
				}

				stranded = !reachable;
			}

			if(stranded)
				continue;
		}

		// the start and the boss: in a BSP dungeon the entrance room and the room farthest from it, otherwise the two ends of the region
		bool picked = false;
		if(!rooms.empty())
		{
			std::vector<size_t> centers;
			for(size_t r = 0; r < rooms.size(); ++r)
			{
				int cx = rooms[r].x + rooms[r].w / 2, cy = rooms[r].y + rooms[r].h / 2;
				size_t found = cellCount;
				for(int radius = 0; radius <= 8 && found == cellCount; ++radius)
				{
					for(int dy = -radius; dy <= radius && found == cellCount; ++dy)
					{
						for(int dx = -radius; dx <= radius && found == cellCount; ++dx)
						{
							int nx = cx + dx, ny = cy + dy;
							if(nx >= 0 && ny >= 0 && nx < width && ny < height && region[(size_t)ny * width + nx])
								found = (size_t)ny * width + nx;
						}
					}
				}

				centers.push_back(found);
			}

			if(centers[0] != cellCount)
			{
				startId = centers[0];
				std::vector<size_t> source(1, startId);
				flood(region, width, height, source, distStart);
				bossId = startId;
				for(size_t r = 1; r < centers.size(); ++r)
				{
					if(centers[r] != cellCount && distStart[centers[r]] > distStart[bossId])
						bossId = centers[r];
				}

				picked = bossId != startId;
			}
		}

		if(!picked)
		{
			std::vector<size_t> source(1, (size_t)bestLabel);
			std::vector<int> tmp;
			flood(region, width, height, source, tmp);
			startId = farthest(tmp);
			source.assign(1, startId);
			flood(region, width, height, source, distStart);
			bossId = farthest(distStart);
		}

		std::vector<size_t> source(1, bossId);
		flood(region, width, height, source, distBoss);
		if(distStart[bossId] < 28)
			continue;

		// the gate is the cheapest "ring" of tiles at the same walking distance from the boss; inside it is the arena
		bestD = -1;
		size_t bestSize = 0;
		for(int d = 7; d <= 16 && d < distStart[bossId] - 8; ++d)
		{
			size_t size = 0, inside = 0;
			for(size_t id = 0; id < cellCount; ++id)
			{
				if(distBoss[id] == d)
					++size;
				else if(distBoss[id] >= 0 && distBoss[id] < d)
					++inside;
			}

			if(size == 0 || inside < 40)
				continue;

			if(bestD < 0 || size < bestSize)
			{
				bestD = d;
				bestSize = size;
			}
		}

		if(bestD >= 0)
			built = true;
	}

	if(!built)
	{
		error = "could not generate a usable shape with this preset (try another seed)";
		return false;
	}

	result.width = width;
	result.height = height;
	result.origin = origin;
	result.pathLength = distStart[bossId];
	result.start = Position(origin.x + (int)(startId % width), origin.y + (int)(startId / width), origin.z);
	result.boss = Position(origin.x + (int)(bossId % width), origin.y + (int)(bossId / width), origin.z);

	std::vector<char> taken(cellCount, 0); // tiles that keep free of decoration
	for(int dy = -2; dy <= 2; ++dy)
	{
		for(int dx = -2; dx <= 2; ++dx)
		{
			int sx = (int)(startId % width) + dx, sy = (int)(startId / width) + dy;
			int bx = (int)(bossId % width) + dx, by = (int)(bossId / width) + dy;
			if(sx >= 0 && sy >= 0 && sx < width && sy < height) taken[(size_t)sy * width + sx] = 1;
			if(bx >= 0 && by >= 0 && bx < width && by < height) taken[(size_t)by * width + bx] = 1;
		}
	}

	for(size_t id = 0; id < cellCount; ++id)
	{
		if(!walk[id] || distBoss[id] < 0)
			continue;

		Position pos(origin.x + (int)(id % width), origin.y + (int)(id / width), origin.z);
		if(distBoss[id] == bestD)
		{
			result.gate.push_back(pos);
			taken[id] = 1;
		}
		else if(distBoss[id] < bestD)
			result.arena.push_back(pos);
	}

	// monster points: outside the arena, away from the start, spaced; then points spread over the dungeon (for elites, altars...)
	{
		std::vector<size_t> candidates;
		for(size_t id = 0; id < cellCount; ++id)
		{
			if(!walk[id] || taken[id] || distBoss[id] <= bestD + 1 || distStart[id] < 10)
				continue;

			candidates.push_back(id);
		}

		std::mt19937 engine(seed * 2654435761u + 31337u);
		for(size_t i = candidates.size(); i > 1; --i)
			std::swap(candidates[i - 1], candidates[engine() % i]);

		const int spacing = 2;
		std::vector<size_t> accepted;
		for(size_t k = 0; k < candidates.size(); ++k)
		{
			size_t id = candidates[k];
			int x = (int)(id % width), y = (int)(id / width);
			bool tooClose = false;
			for(size_t a = 0; a < accepted.size() && !tooClose; ++a)
			{
				if(std::abs(x - (int)(accepted[a] % width)) < spacing && std::abs(y - (int)(accepted[a] / width)) < spacing)
					tooClose = true;
			}

			if(!tooClose)
				accepted.push_back(id);
		}

		for(size_t a = 0; a < accepted.size(); ++a)
		{
			taken[accepted[a]] = 1;
			result.spawns.push_back(Position(origin.x + (int)(accepted[a] % width), origin.y + (int)(accepted[a] / width), origin.z));
		}

		if(!accepted.empty())
		{
			std::vector<size_t> chosen;
			size_t first = accepted[0];
			for(size_t a = 0; a < accepted.size(); ++a)
			{
				if(distStart[accepted[a]] > distStart[first])
					first = accepted[a];
			}

			chosen.push_back(first);
			while(chosen.size() < 16 && chosen.size() < accepted.size())
			{
				size_t best = accepted[0];
				double bestDistance = -1.0;
				for(size_t a = 0; a < accepted.size(); ++a)
				{
					double nearest = 1e9;
					for(size_t c = 0; c < chosen.size(); ++c)
					{
						double dx = (double)((int)(accepted[a] % width) - (int)(chosen[c] % width));
						double dy = (double)((int)(accepted[a] / width) - (int)(chosen[c] / width));
						nearest = std::min(nearest, dx * dx + dy * dy);
					}

					if(nearest > bestDistance)
					{
						bestDistance = nearest;
						best = accepted[a];
					}
				}

				chosen.push_back(best);
			}

			for(size_t c = 0; c < chosen.size(); ++c)
				result.spots.push_back(Position(origin.x + (int)(chosen[c] % width), origin.y + (int)(chosen[c] / width), origin.z));
		}
	}

	// decoration (ComputeDecorPlans of the editor); never on the points above or on blocked tiles. In a BSP dungeon "rooms" and
	// "corridors" are told apart and the cross at the center of each room (where the corridors enter) stays free.
	std::vector<uint16_t> decorItem(cellCount, 0);
	{
		const bool hasRooms = !rooms.empty();
		const int band = corridorEff / 2 + 1;
		std::mt19937 engine(seed * 2654435761u + 424242u);
		std::uniform_real_distribution<double> dist(0.0, 1.0);
		std::vector<size_t> cells;
		for(size_t id = 0; id < cellCount; ++id)
		{
			if(walk[id])
				cells.push_back(id);
		}

		for(size_t e = 0; e < preset.decor.size(); ++e)
		{
			const DecorEntry& entry = preset.decor[e];
			std::map<std::string, Doodad>::const_iterator doodadIt = doodads.find(entry.brush);
			if(doodadIt == doodads.end() || entry.chance <= 0)
				continue;

			for(size_t i = cells.size(); i > 1; --i)
			{
				size_t j = (size_t)(dist(engine) * i);
				if(j >= i)
					j = i - 1;

				std::swap(cells[i - 1], cells[j]);
			}

			for(size_t k = 0; k < cells.size(); ++k)
			{
				size_t id = cells[k];
				int x = (int)(id % width), y = (int)(id / width);
				if(taken[id])
					continue;

				int room = hasRooms ? roomOf[id] : -1;
				bool inRoom = hasRooms ? room >= 0 : true;
				if(hasRooms)
				{
					if(inRoom && entry.where == 1)
						continue; // corridors only
					if(!inRoom && entry.where == 0)
						continue; // rooms only

					if(inRoom && (size_t)room < rooms.size())
					{
						int cx = rooms[room].x + rooms[room].w / 2, cy = rooms[room].y + rooms[room].h / 2;
						if(std::abs(x - cx) <= band || std::abs(y - cy) <= band)
							continue;
					}
				}

				bool up = y > 0 && floor[id - width], down = y + 1 < height && floor[id + width];
				bool left = x > 0 && floor[id - 1], right = x + 1 < width && floor[id + 1];
				int wall4 = (up ? 0 : 1) + (down ? 0 : 1) + (left ? 0 : 1) + (right ? 0 : 1);
				int floor8 = 0;
				for(int d = 0; d < 8; ++d)
				{
					int nx = x + DX8[d], ny = y + DY8[d];
					if(nx >= 0 && ny >= 0 && nx < width && ny < height && floor[(size_t)ny * width + nx])
						++floor8;
				}

				bool ok = false;
				if(entry.placement == 0) ok = wall4 >= 1 && floor8 >= 5; // along a wall, never in a 1-wide path
				else if(entry.placement == 1) ok = inRoom && wall4 == 2 && (up != down) && (left != right); // a real corner
				else if(entry.placement == 2) ok = inRoom && wall4 == 0 && floor8 == 8; // scattered in the open
				else ok = true;
				if(!ok)
					continue;

				if(entry.placement != 3)
				{
					bool crowded = false;
					for(int dy = -1; dy <= 1 && !crowded; ++dy)
					{
						for(int dx = -1; dx <= 1 && !crowded; ++dx)
						{
							int nx = x + dx, ny = y + dy;
							if(nx >= 0 && ny >= 0 && nx < width && ny < height && taken[(size_t)ny * width + nx])
								crowded = true;
						}
					}

					if(crowded)
						continue;
				}

				if(dist(engine) * 100.0 >= entry.chance)
					continue;

				uint16_t itemId = pickItem(doodadIt->second.items, doodadIt->second.totalChance);
				if(!itemId || Item::items[itemId].blockSolid)
					continue; // a blocking doodad could close a passage

				taken[id] = 1;
				decorItem[id] = itemId;
			}
		}
	}

	// create the tiles: ground, then borders, walls and decoration
	for(int y = 0; y < height; ++y)
	{
		for(int x = 0; x < width; ++x)
		{
			size_t id = (size_t)y * width + x;
			Position pos(origin.x + x, origin.y + y, origin.z);
			const Ground* ground = getGroundById((uint32_t)grid3[id]);
			Tile* tile = g_game.getTile(pos);
			if(tile)
			{
				clear(pos, 1, 1);
				tile = g_game.getTile(pos);
			}

			if(role[id] == R_NONE)
				continue;

			Item* groundItem = ground ? Item::CreateItem(pickItem(ground->items, ground->totalChance)) : NULL;
			if(!groundItem)
			{
				if(!ground && wallItem[id])
				{
					// a wall with nothing under it (no floor to show): the tile still needs a ground to exist
					ground = floorGround;
					groundItem = Item::CreateItem(pickItem(ground->items, ground->totalChance));
				}

				if(!groundItem)
				{
					error = "a ground item of the brush does not exist in items.otb";
					return false;
				}
			}

			if(!tile)
			{
				tile = IOMap::createTile(groundItem, NULL, pos.x, pos.y, pos.z);
				g_game.setTile(tile);
			}
			else
			{
				tile->__internalAddThing(groundItem);
				groundItem->__startDecaying();
			}

			// the editor puts the first border on top; here the last one added is on top
			for(size_t i = borderOf[id].size(); i > 0; --i)
			{
				if(!borderOf[id][i - 1])
					continue;

				Item* border = Item::CreateItem(borderOf[id][i - 1]);
				if(border)
				{
					tile->__internalAddThing(border);
					border->__startDecaying();
				}
			}

			if(wallItem[id])
			{
				Item* wall = Item::CreateItem(wallItem[id]);
				if(wall)
				{
					tile->__internalAddThing(wall);
					wall->__startDecaying();
				}
			}

			if(decorItem[id])
			{
				Item* decor = Item::CreateItem(decorItem[id]);
				if(decor)
				{
					tile->__internalAddThing(decor);
					decor->__startDecaying();
				}
			}
		}
	}

	return true;
}

void DungeonGen::clear(const Position& origin, int width, int height)
{
	for(int y = 0; y < height; ++y)
	{
		for(int x = 0; x < width; ++x)
		{
			Tile* tile = g_game.getTile(origin.x + x, origin.y + y, origin.z);
			if(!tile)
				continue;

			// copy: removing items changes the lists
			std::vector<Item*> items;
			if(TileItemVector* list = tile->getItemList())
			{
				for(ItemVector::iterator it = list->begin(); it != list->end(); ++it)
					items.push_back(*it);
			}

			for(size_t i = 0; i < items.size(); ++i)
				g_game.internalRemoveItem(NULL, items[i]);

			if(tile->ground)
				g_game.internalRemoveItem(NULL, tile->ground);
		}
	}
}
