# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const STEP_MOST: float = 0.7
const RISE_MOST: float = 0.15
const HALF: float = 0.04
const GORGE := Rect2i(6360, 1855, 42, 26)

var failed: bool = false

func run() -> void:
	var surface := WorldSurfaceScript.new()
	if not surface.load_file() or surface.water_chunks.is_empty() or not surface.has_water_sheet():
		check(false, "the shipped bake loads with its water and its water sheet: %s" % surface.error)
		end_test(1)
		return
	var levels: PackedFloat32Array = surface.water_levels
	var group: PackedInt32Array = WaterSheet.groups(levels.size() - 1, surface.water_steps)
	var parted: Dictionary = WaterSheet.apart(surface.water_steps)
	var falls: int = 0
	var kept: int = 0
	for step: Variant in surface.water_steps:
		if bool((step as Dictionary).get("fall", false)):
			falls += 1
			kept += int(not WaterSheet.joined(int(step["upper"]), int(step["lower"]), group, parted))
	check(kept == falls and falls > 0, "FALLS: every fall the bake marked parts the sheet: %d of %d" % [kept, falls])
	check(surface.water_falls.size() == falls, "FALLS: the bake lists a curtain for each: %d entries, %d falls" % [surface.water_falls.size(), falls])
	var chunk: int = WorldSurfaceScript.WATER_CHUNK
	var wet: int = 0
	var missing: int = 0
	var over: int = 0
	var unread: int = 0
	var steps_over: int = 0
	var gorge_worst: float = 0.0
	var ring: int = 0
	var ring_off: int = 0
	var banks: int = 0
	var bank_off: int = 0
	for key: Vector2i in surface.water_chunks:
		var runs: PackedInt32Array = surface.water_chunks[key]
		for k: int in range(0, runs.size(), 4):
			var row: int = runs[k]
			var r: int = runs[k + 3]
			for i: int in range(runs[k + 1], runs[k + 1] + runs[k + 2]):
				wet += 1
				var h: float = surface.sheet_height_at(i, row)
				if is_nan(h):
					missing += 1
					continue
				over += int(h > levels[r] + RISE_MOST)
				if (wet % 97) == 0:
					unread += int(absf(surface.water_sheet_at(float(i), float(row), r) - h) > 0.001)
				for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
					var q: int = surface.reach_at(i + d.x, row + d.y)
					if q <= 0 or not WaterSheet.joined(r, q, group, parted):
						continue
					var step: float = absf(surface.sheet_height_at(i + d.x, row + d.y) - h)
					if GORGE.has_point(Vector2i(i, row)):
						gorge_worst = maxf(gorge_worst, step)
						steps_over += int(step > STEP_MOST + HALF)
				for dj: int in range(-1, 2):
					for di: int in range(-1, 2):
						if surface.reach_at(i + di, row + dj) > 0:
							continue
						var rh: float = surface.sheet_height_at(i + di, row + dj)
						ring += 1
						if is_nan(rh):
							ring_off += 1
						if (ring % 97) == 0:
							banks += 1
							bank_off += int(not beside_water(surface, Vector2i(i + di, row + dj), r, group, parted))
	check(missing == 0, "WET: every water point has a sheet height: %d of %d without" % [missing, wet])
	check(over == 0, "WET: no sheet over its reach's level by more than %.2f: %d points" % [RISE_MOST, over])
	check(unread == 0, "WET: water_sheet_at() on a water point is the file's height: %d differ" % unread)
	check(steps_over == 0, "STEP: down the gorge of 8076-8080 the sheet steps %.2f at the most between points of one group" % gorge_worst)
	check(ring_off == 0, "SHORE: every dry point beside the water holds a sheet: %d of %d without" % [ring_off, ring])
	check(banks > 0 and bank_off == 0, "BANK: on a dry point beside a reach the water stood on is its nearest water's height, not the reach's level: %d of %d off" % [bank_off, banks])
	end_test(1 if failed else 0)

func beside_water(surface: WorldSurfaceScript, at: Vector2i, reach: int, group: PackedInt32Array, parted: Dictionary) -> bool:
	var stood: float = surface.water_sheet_at(at.x, at.y, reach)
	if is_nan(stood):
		return false
	var nearest: int = 3
	var heights: Array[float] = []
	for dj: int in range(-1, 2):
		for di: int in range(-1, 2):
			var label: int = surface.reach_at(at.x + di, at.y + dj)
			var far: int = di * di + dj * dj
			if label <= 0 or far > nearest or not WaterSheet.joined(reach, label, group, parted):
				continue
			if far < nearest:
				heights.clear()
			nearest = far
			heights.append(surface.sheet_height_at(at.x + di, at.y + dj))
	return heights.any(func(height: float) -> bool: return absf(height - stood) <= 0.001)
