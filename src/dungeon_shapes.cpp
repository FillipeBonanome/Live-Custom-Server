// Cave and drunkard's walk shape generators, ported from Remere's Map Editor (cave_generator.cpp, drunkard_walk_generator.cpp),
// licensed under the GPLv3.
#include "otpch.h"
#include "dungeongen.h"

#include <random>
#include <queue>
#include <utility>

namespace
{
	const int CAVE_WALL_THRESHOLD = 5; // of 8 Moore neighbors - classic cave-CA rule

	inline size_t idx(int x, int y, int width)
	{
		return (size_t)y * width + x;
	}

	// Out-of-bounds counts as wall, so the blob is pulled inward and away
	// from the permanent 1-tile margin.
	int countWallNeighbors(const std::vector<bool>& floor, int width, int height, int x, int y)
	{
		int count = 0;
		for(int dy = -1; dy <= 1; ++dy) {
			for(int dx = -1; dx <= 1; ++dx) {
				if(dx == 0 && dy == 0) {
					continue;
				}

				int nx = x + dx, ny = y + dy;
				if(nx < 0 || ny < 0 || nx >= width || ny >= height || !floor[idx(nx, ny, width)]) {
					++count;
				}
			}
		}
		return count;
	}

	// One majority-vote pass over the interior (the margin ring is excluded
	// so it never budges from solid wall); reads from a snapshot so every
	// cell votes off the same previous generation instead of a mix of
	// old/already-updated neighbors.
	void smoothOnce(std::vector<bool>& floor, int width, int height)
	{
		std::vector<bool> snapshot = floor;

		for(int y = 1; y + 1 < height; ++y) {
			for(int x = 1; x + 1 < width; ++x) {
				floor[idx(x, y, width)] = countWallNeighbors(snapshot, width, height, x, y) < CAVE_WALL_THRESHOLD;
			}
		}
	}

	// Seals every floor cell that isn't part of the single largest
	// 4-connected region - a freshly smoothed noise field is rarely one
	// unbroken blob, and disconnected pockets would be unreachable.
	void keepLargestRegion(std::vector<bool>& floor, int width, int height)
	{
		const size_t total = (size_t)width * height;
		std::vector<int32_t> label(total, -1);
		std::vector<size_t> sizes;

		const int dx[4] = {1, -1, 0, 0};
		const int dy[4] = {0, 0, 1, -1};

		for(int y = 0; y < height; ++y) {
			for(int x = 0; x < width; ++x) {
				size_t i = idx(x, y, width);
				if(!floor[i] || label[i] != -1) {
					continue;
				}

				int32_t id = (int32_t)sizes.size();
				size_t count = 0;

				std::queue<std::pair<int, int> > queue;
				label[i] = id;
				queue.push(std::make_pair(x, y));
				while(!queue.empty()) {
					std::pair<int, int> cur = queue.front();
					queue.pop();
					++count;

					for(int d = 0; d < 4; ++d) {
						int nx = cur.first + dx[d], ny = cur.second + dy[d];
						if(nx < 0 || ny < 0 || nx >= width || ny >= height) {
							continue;
						}

						size_t ni = idx(nx, ny, width);
						if(!floor[ni] || label[ni] != -1) {
							continue;
						}

						label[ni] = id;
						queue.push(std::make_pair(nx, ny));
					}
				}

				sizes.push_back(count);
			}
		}

		if(sizes.empty()) {
			return;
		}

		size_t best = 0;
		for(size_t i = 1; i < sizes.size(); ++i) {
			if(sizes[i] > sizes[best]) {
				best = i;
			}
		}

		for(size_t i = 0; i < total; ++i) {
			if(floor[i] && label[i] != (int32_t)best) {
				floor[i] = false;
			}
		}
	}
}

bool CaveGenerator::generate(std::vector<bool>& outFloor, int width, int height,
	double fillRatio, int iterations, uint32_t seed)
{
	outFloor.assign((size_t)width * height, false);

	std::mt19937 rng(seed);
	std::uniform_real_distribution<double> dist(0.0, 1.0);

	for(int y = 1; y + 1 < height; ++y) {
		for(int x = 1; x + 1 < width; ++x) {
			outFloor[idx(x, y, width)] = dist(rng) < fillRatio;
		}
	}

	for(int i = 0; i < iterations; ++i) {
		smoothOnce(outFloor, width, height);
	}

	keepLargestRegion(outFloor, width, height);

	for(bool isFloor : outFloor) {
		if(isFloor) {
			return true;
		}
	}
	return false;
}


bool DrunkardWalkGenerator::generate(std::vector<bool>& outFloor, int width, int height,
	double fillRatio, int walkerCount, uint32_t seed)
{
	outFloor.assign((size_t)width * height, false);

	// Interior bounds - the outermost ring is always left as wall.
	int left = 1, top = 1, right = width - 2, bottom = height - 2;
	if(right < left || bottom < top) {
		return false;
	}

	std::mt19937 rng(seed);
	std::uniform_int_distribution<int> dirDist(0, 3);
	const int dx[4] = {1, -1, 0, 0};
	const int dy[4] = {0, 0, 1, -1};

	size_t interiorArea = (size_t)(right - left + 1) * (size_t)(bottom - top + 1);
	size_t targetFloor = std::max((size_t)1, (size_t)(fillRatio * interiorArea));
	targetFloor = std::min(targetFloor, interiorArea);

	std::vector<std::pair<int, int> > floorCells;
	size_t floorCount = 0;

	auto carve = [&](int x, int y) {
		size_t i = idx(x, y, width);
		if(!outFloor[i]) {
			outFloor[i] = true;
			++floorCount;
			floorCells.push_back(std::make_pair(x, y));
		}
	};

	int startX = (left + right) / 2;
	int startY = (top + bottom) / 2;
	carve(startX, startY);

	// A generous failsafe budget so a stubborn seed can't loop forever
	// before reaching the target (e.g. a tiny interior with a high ratio).
	size_t stepBudget = interiorArea * 80 + 1000;

	int walkers = std::max(1, walkerCount);
	for(int w = 0; w < walkers && floorCount < targetFloor; ++w) {
		int x = startX, y = startY;
		if(w > 0) {
			std::uniform_int_distribution<size_t> pick(0, floorCells.size() - 1);
			const std::pair<int, int>& cell = floorCells[pick(rng)];
			x = cell.first;
			y = cell.second;
		}

		size_t budgetThisWalker = stepBudget / (size_t)walkers;
		for(size_t step = 0; step < budgetThisWalker && floorCount < targetFloor; ++step) {
			int dir = dirDist(rng);
			int nx = x + dx[dir];
			int ny = y + dy[dir];
			if(nx >= left && nx <= right && ny >= top && ny <= bottom) {
				x = nx;
				y = ny;
				carve(x, y);
			}
		}
	}

	return floorCount > 0;
}
