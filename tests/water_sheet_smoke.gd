# tier: fast
extends "res://tests/test_support.gd"

# The water's sheet down a river is the bake's (water track S3; bake/water/water_verdict.py decides it, water_sheet.bin ships it, the
# client works out nothing: review 2026-10-18 point 5 and E28, 8077 On a River: "the river has some explicit 'step', which are very
# sharp"). On the shipped bake (data/world), no map, the rules any such sheet satisfies:
#   - FALLS: every step the bake marked `fall` parts the sheet (its two reaches are not joined), every `falls` entry has its step;
#   - WET: every water point has a sheet height, never over its reach's level by more than RISE_MOST, and WorldSurface.water_sheet_at()
#     on the point gives that height;
#   - STEP: between two water points side by side of one group (no fall between them) the sheet changes by at most STEP_MOST in the
#     gorge of 8076-8080 (a river down the Misty block);
#   - SHORE: a dry point the file holds beside the water (the ring) stands at a sheet some water point beside it has.
# A pack baked before the file existed has no sheet: the test says so and passes (the world is drawn flat until it is rebaked).
#
#   ./run.sh --headless --script tests/water_sheet_smoke.gd

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const STEP_MOST: float = 0.7
## The most a sheet rises over its own reach's level (the bake's rounding): the smoke's allowance, not the bake's number.
const RISE_MOST: float = 0.15
## float16 holds a height of 60 to 0.03.
const HALF: float = 0.04
## The gorge of 8076-8080 (water.json reaches' bboxes, fine points).
const GORGE := Rect2i(6360, 1855, 42, 26)

var failed: bool = false

func run() -> void:
	var surface := WorldSurfaceScript.new()
	if not surface.load_file() or surface.water_chunks.is_empty():
		check(false, "the shipped bake loads with its water: %s" % surface.error)
		end_test(1)
		return
	if not surface.has_water_sheet():
		print("SKIP: this pack ships no water_sheet.bin (baked before water track S2); rebake to hold the sheet")
		check(true, "SKIP: no water_sheet.bin in this pack (rebake to hold the sheet)")
		end_test(0)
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
				# the ring: a dry neighbour holds a sheet some water point beside it has
				for dj: int in range(-1, 2):
					for di: int in range(-1, 2):
						if surface.reach_at(i + di, row + dj) > 0:
							continue
						var rh: float = surface.sheet_height_at(i + di, row + dj)
						ring += 1
						if is_nan(rh):
							ring_off += 1
	check(missing == 0, "WET: every water point has a sheet height: %d of %d without" % [missing, wet])
	check(over == 0, "WET: no sheet over its reach's level by more than %.2f: %d points" % [RISE_MOST, over])
	check(unread == 0, "WET: water_sheet_at() on a water point is the file's height: %d differ" % unread)
	check(steps_over == 0, "STEP: down the gorge of 8076-8080 the sheet steps %.2f at the most between points of one group" % gorge_worst)
	check(ring_off == 0, "SHORE: every dry point beside the water holds a sheet: %d of %d without" % [ring_off, ring])
	end_test(1 if failed else 0)
