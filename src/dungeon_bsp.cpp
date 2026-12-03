// BSP dungeon shape generator (rooms and corridors), ported from Remere's Map Editor (bsp_generator.cpp), GPLv3.
#include "otpch.h"
#include "dungeongen.h"

#include <random>
#include <set>
#include <algorithm>
#include <queue>
#include <functional>
#include <limits>
#include <cstdlib>

namespace
{
	// Tiny wrapper so the ported algorithm below can stay close to the
	// server's original DungeonRandom call shapes (next()/nextInt()).
	struct Rng
	{
		explicit Rng(uint32_t seed) : engine(seed), dist(0.0, 1.0) {}
		double next() { return dist(engine); }
		int nextInt(int bound) { return bound > 0 ? (int)(next() * bound) : 0; }

		std::mt19937 engine;
		std::uniform_real_distribution<double> dist;
	};

	struct Room
	{
		int x, y, w, h;
	};

	inline size_t idx(int x, int y, int width) { return (size_t)y * width + x; }

	inline void setFloor(std::vector<bool>& floor, int width, int x, int y)
	{
		floor[idx(x, y, width)] = true;
	}

	void carveRoom(std::vector<bool>& floor, int width, int x, int y, int w, int h)
	{
		for(int j = y; j < y + h; ++j) {
			for(int i = x; i < x + w; ++i) {
				setFloor(floor, width, i, j);
			}
		}
	}

	void carveH(std::vector<bool>& floor, int width, int height, int x1, int x2, int y, int corridorWidth)
	{
		int a = std::min(x1, x2), b = std::max(x1, x2);
		int half = (corridorWidth - 1) / 2;
		int fromY = std::max(1, y - half);
		int toY = std::min(height - 2, fromY + corridorWidth - 1);

		for(int yy = fromY; yy <= toY; ++yy) {
			for(int x = a; x <= b; ++x) {
				setFloor(floor, width, x, yy);
			}
		}
	}

	void carveV(std::vector<bool>& floor, int width, int height, int y1, int y2, int x, int corridorWidth)
	{
		int a = std::min(y1, y2), b = std::max(y1, y2);
		int half = (corridorWidth - 1) / 2;
		int fromX = std::max(1, x - half);
		int toX = std::min(width - 2, fromX + corridorWidth - 1);

		for(int y = a; y <= b; ++y) {
			for(int xx = fromX; xx <= toX; ++xx) {
				setFloor(floor, width, xx, y);
			}
		}
	}

	void carveCorridor(std::vector<bool>& floor, int width, int height, const Room& a, const Room& b, Rng& rng, int corridorWidth)
	{
		int acx = a.x + a.w / 2, acy = a.y + a.h / 2;
		int bcx = b.x + b.w / 2, bcy = b.y + b.h / 2;
		if(rng.nextInt(2) == 0) {
			carveH(floor, width, height, acx, bcx, acy, corridorWidth);
			carveV(floor, width, height, acy, bcy, bcx, corridorWidth);
		} else {
			carveV(floor, width, height, acy, bcy, acx, corridorWidth);
			carveH(floor, width, height, acx, bcx, bcy, corridorWidth);
		}
	}

	bool insideRoom(const Room& r, int x, int y)
	{
		return x >= r.x && x < r.x + r.w && y >= r.y && y < r.y + r.h;
	}

	bool sameRoom(const Room& a, const Room& b)
	{
		return a.x == b.x && a.y == b.y && a.w == b.w && a.h == b.h;
	}

	void carveSquare(std::vector<bool>& floor, int width, int height, int x, int y, int corridorWidth)
	{
		int half = (corridorWidth - 1) / 2;
		int fromX = std::max(1, x - half), fromY = std::max(1, y - half);
		int toX = std::min(width - 2, fromX + corridorWidth - 1), toY = std::min(height - 2, fromY + corridorWidth - 1);
		for(int yy = fromY; yy <= toY; ++yy) {
			for(int xx = fromX; xx <= toX; ++xx) {
				setFloor(floor, width, xx, yy);
			}
		}
	}

	// Cheap deterministic per-cell noise in [0, 1) so paths wobble a little
	// instead of always taking the same straight line.
	float cellNoise(int x, int y, uint32_t seed)
	{
		uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + seed * 2246822519u;
		h = (h ^ (h >> 13)) * 1274126177u;
		h ^= h >> 16;
		return (h & 0xFFFF) / 65536.0f;
	}

	// A* corridor from room a's center to room b's center, restricted to the
	// given region (inclusive) so it can't wander into unrelated partitions.
	// Costs: open floor already carved is cheap (corridors merge and reuse
	// each other), the inside of any other room is very expensive (the path
	// goes around instead of through), turning costs a bit (fewer zigzags)
	// and a little noise makes the route organic. Returns false if no path.
	bool carveCorridorAStar(std::vector<bool>& floor, int width, int height, const Room& a, const Room& b, Rng& rng,
		int corridorWidth, const std::vector<Room>& rooms, int regionX, int regionY, int regionW, int regionH)
	{
		const int x0 = std::max(1, regionX), y0 = std::max(1, regionY);
		const int x1 = std::min(width - 2, regionX + regionW - 1), y1 = std::min(height - 2, regionY + regionH - 1);
		if(x1 < x0 || y1 < y0) {
			return false;
		}

		auto clampX = [&](int v) { return std::max(x0, std::min(x1, v)); };
		auto clampY = [&](int v) { return std::max(y0, std::min(y1, v)); };
		const int sx = clampX(a.x + a.w / 2), sy = clampY(a.y + a.h / 2);
		const int tx = clampX(b.x + b.w / 2), ty = clampY(b.y + b.h / 2);

		const int rW = x1 - x0 + 1, rH = y1 - y0 + 1;
		const size_t cellCount = (size_t)rW * rH;
		const float INF = std::numeric_limits<float>::max();
		const float TURN_COST = 0.7f, ROOM_COST = 8.0f, FLOOR_COST = 0.4f, NOISE = 0.5f;
		const uint32_t noiseSeed = (uint32_t)rng.engine();

		// state = cell * 5 + direction (0..3 = how we arrived, 4 = start)
		std::vector<float> best(cellCount * 5, INF);
		std::vector<int> parent(cellCount * 5, -1);

		auto cellOf = [&](int x, int y) { return (size_t)(y - y0) * rW + (x - x0); };
		auto stepCost = [&](int x, int y) -> float {
			float c = 1.0f;
			if(floor[idx(x, y, width)]) {
				c = FLOOR_COST;
			} else {
				for(size_t i = 0; i < rooms.size(); ++i) {
					if(!sameRoom(rooms[i], a) && !sameRoom(rooms[i], b) && insideRoom(rooms[i], x, y)) {
						c = ROOM_COST;
						break;
					}
				}
			}
			return c + cellNoise(x, y, noiseSeed) * NOISE;
		};
		auto heuristic = [&](int x, int y) -> float {
			return (float)(std::abs(x - tx) + std::abs(y - ty)) * FLOOR_COST;
		};

		typedef std::pair<float, int> QueueItem;
		std::priority_queue<QueueItem, std::vector<QueueItem>, std::greater<QueueItem> > open;

		int startState = (int)(cellOf(sx, sy) * 5 + 4);
		best[startState] = 0.0f;
		open.push(QueueItem(heuristic(sx, sy), startState));

		const int dxs[4] = {1, -1, 0, 0}, dys[4] = {0, 0, 1, -1};
		int goalState = -1;

		while(!open.empty()) {
			QueueItem top = open.top();
			open.pop();
			int state = top.second;
			size_t cell = (size_t)state / 5;
			int dir = state % 5;
			int cx = x0 + (int)(cell % rW), cy = y0 + (int)(cell / rW);

			if(top.first - heuristic(cx, cy) > best[state] + 0.0001f) {
				continue; // stale queue entry
			}
			if(cx == tx && cy == ty) {
				goalState = state;
				break;
			}

			for(int nd = 0; nd < 4; ++nd) {
				int nx = cx + dxs[nd], ny = cy + dys[nd];
				if(nx < x0 || ny < y0 || nx > x1 || ny > y1) {
					continue;
				}
				float cost = best[state] + stepCost(nx, ny) + ((dir != 4 && dir != nd) ? TURN_COST : 0.0f);
				int ns = (int)(cellOf(nx, ny) * 5 + nd);
				if(cost < best[ns]) {
					best[ns] = cost;
					parent[ns] = state;
					open.push(QueueItem(cost + heuristic(nx, ny), ns));
				}
			}
		}

		if(goalState < 0) {
			return false;
		}

		for(int state = goalState; state >= 0; state = parent[state]) {
			size_t cell = (size_t)state / 5;
			carveSquare(floor, width, height, x0 + (int)(cell % rW), y0 + (int)(cell / rW), corridorWidth);
		}
		return true;
	}

	// Connects two rooms with the chosen corridor style. The region is the
	// area the corridor may use (the BSP partition holding both rooms).
	void connectRooms(std::vector<bool>& floor, int width, int height, const Room& a, const Room& b, Rng& rng,
		int corridorWidth, int corridorStyle, const std::vector<Room>& rooms, int regionX, int regionY, int regionW, int regionH)
	{
		if(corridorStyle == BspGenerator::CORRIDOR_ASTAR
				&& carveCorridorAStar(floor, width, height, a, b, rng, corridorWidth, rooms, regionX, regionY, regionW, regionH)) {
			return;
		}
		carveCorridor(floor, width, height, a, b, rng, corridorWidth);
	}

	// After a room is carved, each of its 4 corners independently rolls a
	// chance to get a small notch carved back into wall, so rooms don't all
	// come out as perfect rectangles.
	const int CORNER_BITE_SIZE = 2;
	const double CORNER_BITE_CHANCE = 0.3;
	const int CORNER_BITE_MIN_ROOM = CORNER_BITE_SIZE * 3;

	void carveCornerBites(std::vector<bool>& floor, int width, int x, int y, int w, int h, Rng& rng)
	{
		if(w < CORNER_BITE_MIN_ROOM || h < CORNER_BITE_MIN_ROOM) {
			return;
		}

		const int size = CORNER_BITE_SIZE;
		const int dx[4] = {0, w - size, 0, w - size};
		const int dy[4] = {0, 0, h - size, h - size};

		for(int i = 0; i < 4; ++i) {
			if(rng.next() >= CORNER_BITE_CHANCE) {
				continue;
			}

			int bx = x + dx[i], by = y + dy[i];
			for(int j = by; j < by + size; ++j) {
				for(int k = bx; k < bx + size; ++k) {
					floor[idx(k, j, width)] = false;
				}
			}
		}
	}

	// ---- Room shape variety --------------------------------------------
	// Every shape is carved inside the room's bounding box and ALWAYS
	// includes the box center (corridors are dug to the center), so the
	// corridor logic doesn't need to know what shape a room has.

	enum RoomShape
	{
		SHAPE_RECT,
		SHAPE_ELLIPSE,
		SHAPE_OCTAGON,
		SHAPE_CROSS,
		SHAPE_L,
		SHAPE_CAVE,
		SHAPE_COUNT
	};

	void carveEllipse(std::vector<bool>& floor, int width, int x, int y, int w, int h)
	{
		double cx = x + (w - 1) / 2.0, cy = y + (h - 1) / 2.0;
		double rx = w / 2.0, ry = h / 2.0;
		for(int j = y; j < y + h; ++j) {
			for(int i = x; i < x + w; ++i) {
				double dx = (i - cx) / rx, dy = (j - cy) / ry;
				if(dx * dx + dy * dy <= 1.0) {
					setFloor(floor, width, i, j);
				}
			}
		}
	}

	void carveOctagon(std::vector<bool>& floor, int width, int x, int y, int w, int h)
	{
		int cut = std::max(1, std::min(w, h) / 3);
		for(int j = 0; j < h; ++j) {
			for(int i = 0; i < w; ++i) {
				int ex = std::min(i, w - 1 - i), ey = std::min(j, h - 1 - j);
				if(ex + ey >= cut) {
					setFloor(floor, width, x + i, y + j);
				}
			}
		}
	}

	void carveCross(std::vector<bool>& floor, int width, int x, int y, int w, int h)
	{
		int armW = std::max(2, w / 3), armH = std::max(2, h / 3);
		int vx = x + (w - armW) / 2, hy = y + (h - armH) / 2;
		carveRoom(floor, width, vx, y, armW, h);
		carveRoom(floor, width, x, hy, w, armH);
	}

	// Rectangle with one quadrant removed (an "L"). The removed quadrant
	// starts one tile past the center so the center stays floor.
	void carveL(std::vector<bool>& floor, int width, int x, int y, int w, int h, Rng& rng)
	{
		int cx = w / 2, cy = h / 2;
		bool right = rng.nextInt(2) == 0, bottom = rng.nextInt(2) == 0;
		for(int j = 0; j < h; ++j) {
			for(int i = 0; i < w; ++i) {
				bool cutX = right ? (i > cx) : (i < cx);
				bool cutY = bottom ? (j > cy) : (j < cy);
				if(!(cutX && cutY)) {
					setFloor(floor, width, x + i, y + j);
				}
			}
		}
	}

	// Organic blob: random fill + a few cellular-automata passes inside the
	// box, keeping only the region connected to the center.
	void carveCaveBlob(std::vector<bool>& floor, int width, int x, int y, int w, int h, Rng& rng)
	{
		std::vector<char> g((size_t)w * h, 0), t;
		for(int j = 1; j < h - 1; ++j) {
			for(int i = 1; i < w - 1; ++i) {
				g[(size_t)j * w + i] = rng.next() < 0.62 ? 1 : 0;
			}
		}
		for(int pass = 0; pass < 3; ++pass) {
			t = g;
			for(int j = 1; j < h - 1; ++j) {
				for(int i = 1; i < w - 1; ++i) {
					int n = 0;
					for(int dj = -1; dj <= 1; ++dj)
						for(int di = -1; di <= 1; ++di)
							n += g[(size_t)(j + dj) * w + (i + di)];
					t[(size_t)j * w + i] = n >= 5 ? 1 : 0;
				}
			}
			g.swap(t);
		}

		int cx = w / 2, cy = h / 2;
		g[(size_t)cy * w + cx] = 1;

		std::vector<char> seen((size_t)w * h, 0);
		std::vector<std::pair<int, int> > stack;
		stack.push_back(std::make_pair(cx, cy));
		seen[(size_t)cy * w + cx] = 1;
		while(!stack.empty()) {
			std::pair<int, int> c = stack.back();
			stack.pop_back();
			setFloor(floor, width, x + c.first, y + c.second);
			const int ox[4] = {1, -1, 0, 0}, oy[4] = {0, 0, 1, -1};
			for(int k = 0; k < 4; ++k) {
				int nx = c.first + ox[k], ny = c.second + oy[k];
				if(nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
				size_t id = (size_t)ny * w + nx;
				if(g[id] && !seen[id]) {
					seen[id] = 1;
					stack.push_back(std::make_pair(nx, ny));
				}
			}
		}
	}

	// Scatters isolated 1-tile pillars inside big rooms. Never touches the
	// center row/column (where corridors enter), and only removes a tile if
	// all 8 neighbors are floor so pillars can't pinch the room apart.
	void carvePillars(std::vector<bool>& floor, int width, int x, int y, int w, int h, Rng& rng,
		std::vector<std::pair<int, int> >* outPillars)
	{
		if(!outPillars || w < 9 || h < 9) {
			return;
		}
		int cx = x + w / 2, cy = y + h / 2;
		int count = (w * h) / 40;
		for(int n = 0; n < count; ++n) {
			int px = x + 2 + rng.nextInt(w - 4), py = y + 2 + rng.nextInt(h - 4);
			if(std::abs(px - cx) <= 1 || std::abs(py - cy) <= 1) continue;
			bool ok = true;
			for(int dj = -1; dj <= 1 && ok; ++dj)
				for(int di = -1; di <= 1 && ok; ++di)
					if((di || dj) && !floor[idx(px + di, py + dj, width)]) ok = false;
			if(!ok) continue;
			// Pillars stay floor in the grid; the caller decides what to put
			// there (wall, a doodad brush, ...) via outPillars. Keep them from
			// touching each other so they never pinch a room apart.
			for(size_t k = 0; k < outPillars->size() && ok; ++k) {
				if(std::abs((*outPillars)[k].first - px) <= 1 && std::abs((*outPillars)[k].second - py) <= 1) ok = false;
			}
			if(ok) outPillars->push_back(std::make_pair(px, py));
		}
	}

	void carveRoomShaped(std::vector<bool>& floor, int width, int x, int y, int w, int h, Rng& rng, double shapeVariety,
		std::vector<std::pair<int, int> >* outPillars)
	{
		RoomShape shape = SHAPE_RECT;
		// Shapes other than a rectangle need some room to read as that shape.
		if(w >= 6 && h >= 6 && rng.next() < shapeVariety) {
			shape = (RoomShape)(1 + rng.nextInt(SHAPE_COUNT - 1));
			if((shape == SHAPE_CAVE || shape == SHAPE_CROSS) && (w < 8 || h < 8)) {
				shape = SHAPE_ELLIPSE;
			}
		}

		switch(shape) {
			case SHAPE_ELLIPSE: carveEllipse(floor, width, x, y, w, h); break;
			case SHAPE_OCTAGON: carveOctagon(floor, width, x, y, w, h); break;
			case SHAPE_CROSS: carveCross(floor, width, x, y, w, h); break;
			case SHAPE_L: carveL(floor, width, x, y, w, h, rng); break;
			case SHAPE_CAVE: carveCaveBlob(floor, width, x, y, w, h, rng); break;
			default:
				carveRoom(floor, width, x, y, w, h);
				carveCornerBites(floor, width, x, y, w, h, rng);
				if(rng.next() < 0.5) {
					carvePillars(floor, width, x, y, w, h, rng, outPillars);
				}
				break;
		}
	}

	typedef std::set<std::pair<size_t, size_t> > RoomLinkSet;

	void markLinked(RoomLinkSet& linked, size_t a, size_t b)
	{
		linked.insert(a < b ? std::make_pair(a, b) : std::make_pair(b, a));
	}

	// Averaging 3 uniform samples approximates a bell curve centered on 0.5,
	// so room padding mostly lands near the middle of its range rather than
	// at either extreme.
	double biasedUnit(Rng& rng)
	{
		return (rng.next() + rng.next() + rng.next()) / 3.0;
	}

	const double ROOM_PAD_MAX_FRAC = 0.4;

	struct SplitResult
	{
		Room room;
		size_t index;
	};

	SplitResult split(std::vector<bool>& floor, int width, int height, int x, int y, int w, int h,
		int depth, Rng& rng, int corridorWidth, int minLeafSize, int maxDepth, double shapeVariety,
		int corridorStyle, std::vector<std::pair<int, int> >* outPillars, std::vector<Room>& rooms, RoomLinkSet& linked)
	{
		bool leaf = w <= minLeafSize * 2 || h <= minLeafSize * 2 || depth > maxDepth;
		if(leaf) {
			int maxPadX = std::min(w > 4 ? (w - 4) / 2 : 0, (int)(w * ROOM_PAD_MAX_FRAC));
			int maxPadY = std::min(h > 4 ? (h - 4) / 2 : 0, (int)(h * ROOM_PAD_MAX_FRAC));
			int padX = (int)(biasedUnit(rng) * maxPadX), padY = (int)(biasedUnit(rng) * maxPadY);
			int rw = std::max(4, w - padX * 2), rh = std::max(4, h - padY * 2);
			int rx = x + (w - rw) / 2, ry = y + (h - rh) / 2;

			carveRoomShaped(floor, width, rx, ry, rw, rh, rng, shapeVariety, outPillars);

			Room room{rx, ry, rw, rh};
			rooms.push_back(room);

			SplitResult result;
			result.room = room;
			result.index = rooms.size() - 1;
			return result;
		}

		bool vertical = (w == h) ? (rng.nextInt(2) == 0) : (w > h);
		SplitResult a, b;
		if(vertical) {
			int splitX = std::max(minLeafSize, (int)(w * (0.35 + rng.next() * 0.3)));
			a = split(floor, width, height, x, y, splitX, h, depth + 1, rng, corridorWidth, minLeafSize, maxDepth, shapeVariety, corridorStyle, outPillars, rooms, linked);
			b = split(floor, width, height, x + splitX, y, w - splitX, h, depth + 1, rng, corridorWidth, minLeafSize, maxDepth, shapeVariety, corridorStyle, outPillars, rooms, linked);
		} else {
			int splitY = std::max(minLeafSize, (int)(h * (0.35 + rng.next() * 0.3)));
			a = split(floor, width, height, x, y, w, splitY, depth + 1, rng, corridorWidth, minLeafSize, maxDepth, shapeVariety, corridorStyle, outPillars, rooms, linked);
			b = split(floor, width, height, x, y + splitY, w, h - splitY, depth + 1, rng, corridorWidth, minLeafSize, maxDepth, shapeVariety, corridorStyle, outPillars, rooms, linked);
		}

		connectRooms(floor, width, height, a.room, b.room, rng, corridorWidth, corridorStyle, rooms, x, y, w, h);
		markLinked(linked, a.index, b.index);
		return rng.nextInt(2) == 0 ? a : b;
	}

	const int EXTRA_LOOP_MAX_DISTANCE = 20;

	void addExtraLoops(std::vector<bool>& floor, int width, int height, const std::vector<Room>& rooms,
		Rng& rng, int corridorWidth, double extraLoopChance, RoomLinkSet& linked, int corridorStyle)
	{
		const int maxDistSq = EXTRA_LOOP_MAX_DISTANCE * EXTRA_LOOP_MAX_DISTANCE;
		for(size_t i = 0; i < rooms.size(); ++i) {
			for(size_t j = i + 1; j < rooms.size(); ++j) {
				if(linked.find(std::make_pair(i, j)) != linked.end()) {
					continue;
				}

				const Room& a = rooms[i];
				const Room& b = rooms[j];
				int dx = (a.x + a.w / 2) - (b.x + b.w / 2);
				int dy = (a.y + a.h / 2) - (b.y + b.h / 2);
				if(dx * dx + dy * dy > maxDistSq) {
					continue;
				}

				if(rng.next() >= extraLoopChance) {
					continue;
				}

				connectRooms(floor, width, height, a, b, rng, corridorWidth, corridorStyle, rooms, 1, 1, width - 2, height - 2);
				markLinked(linked, i, j);
			}
		}
	}

	// Hop count from room 0 across the corridor graph (BFS).
	std::vector<int> computeDepths(size_t roomCount, const RoomLinkSet& linked)
	{
		std::vector<std::vector<size_t> > adj(roomCount);
		for(RoomLinkSet::const_iterator it = linked.begin(); it != linked.end(); ++it) {
			adj[it->first].push_back(it->second);
			adj[it->second].push_back(it->first);
		}

		std::vector<int> depth(roomCount, -1);
		std::vector<size_t> queue;
		if(roomCount > 0) {
			depth[0] = 0;
			queue.push_back(0);
		}
		for(size_t head = 0; head < queue.size(); ++head) {
			size_t cur = queue[head];
			for(size_t k = 0; k < adj[cur].size(); ++k) {
				size_t next = adj[cur][k];
				if(depth[next] < 0) {
					depth[next] = depth[cur] + 1;
					queue.push_back(next);
				}
			}
		}
		for(size_t i = 0; i < roomCount; ++i) {
			if(depth[i] < 0) depth[i] = 0;
		}
		return depth;
	}

	// Closes short wall slivers along a room's 4 sides: a run of consecutive
	// wall cells shorter than minGap tiles that has floor on both sides of
	// it gets carved to floor too (two nearby corridors can otherwise leave
	// a 1-tile sliver too thin for any wall tileset to render sensibly).
	void closeLineGaps(std::vector<bool>& floor, int width, const std::vector<std::pair<int, int> >& line, int minGap)
	{
		size_t i = 0;
		while(i < line.size()) {
			if(floor[idx(line[i].first, line[i].second, width)]) {
				++i;
				continue;
			}

			size_t wallStart = i;
			while(i < line.size() && !floor[idx(line[i].first, line[i].second, width)]) {
				++i;
			}

			bool hasFloorBefore = wallStart > 0;
			bool hasFloorAfter = i < line.size();
			if(hasFloorBefore && hasFloorAfter && (i - wallStart) < (size_t)minGap) {
				for(size_t k = wallStart; k < i; ++k) {
					floor[idx(line[k].first, line[k].second, width)] = true;
				}
			}
		}
	}

	void closeNarrowWallGaps(std::vector<bool>& floor, int width, int height, const std::vector<Room>& rooms, int minGap)
	{
		if(minGap <= 1) {
			return;
		}

		std::vector<std::pair<int, int> > line;
		for(const Room& room : rooms) {
			int top = room.y - 1, bottom = room.y + room.h;
			int left = room.x - 1, right = room.x + room.w;

			line.clear();
			for(int x = room.x; x < room.x + room.w; ++x) {
				line.push_back(std::make_pair(x, top));
			}
			closeLineGaps(floor, width, line, minGap);

			line.clear();
			for(int x = room.x; x < room.x + room.w; ++x) {
				line.push_back(std::make_pair(x, bottom));
			}
			closeLineGaps(floor, width, line, minGap);

			line.clear();
			for(int y = room.y; y < room.y + room.h; ++y) {
				line.push_back(std::make_pair(left, y));
			}
			closeLineGaps(floor, width, line, minGap);

			line.clear();
			for(int y = room.y; y < room.y + room.h; ++y) {
				line.push_back(std::make_pair(right, y));
			}
			closeLineGaps(floor, width, line, minGap);
		}
	}
}

bool BspGenerator::generate(std::vector<bool>& outFloor, int width, int height, uint32_t seed, const Params& params,
	std::vector<std::pair<int, int> >* outPillars, std::vector<RoomInfo>* outRooms)
{
	int minLeafSize = std::max(4, params.minLeafSize);
	if(width < minLeafSize * 2 + 2 || height < minLeafSize * 2 + 2) {
		return false;
	}

	int corridorWidth = params.corridorWidth;
	if(corridorWidth < 1) {
		corridorWidth = 1;
	} else if(corridorWidth > minLeafSize) {
		corridorWidth = minLeafSize;
	}

	outFloor.assign((size_t)width * height, false);
	if(outPillars) {
		outPillars->clear();
	}

	Rng rng(seed ? seed : 1);
	std::vector<Room> rooms;
	RoomLinkSet linked;

	split(outFloor, width, height, 1, 1, width - 2, height - 2, 0, rng, corridorWidth, minLeafSize,
		params.maxDepth, params.shapeVariety, params.corridorStyle, outPillars, rooms, linked);
	addExtraLoops(outFloor, width, height, rooms, rng, corridorWidth, params.extraLoopChance, linked, params.corridorStyle);
	closeNarrowWallGaps(outFloor, width, height, rooms, 2);

	if(outRooms) {
		std::vector<int> depth = computeDepths(rooms.size(), linked);
		outRooms->clear();
		for(size_t i = 0; i < rooms.size(); ++i) {
			RoomInfo info = {rooms[i].x, rooms[i].y, rooms[i].w, rooms[i].h, depth[i]};
			outRooms->push_back(info);
		}
	}

	for(bool isFloor : outFloor) {
		if(isFloor) {
			return true;
		}
	}
	return false;
}
