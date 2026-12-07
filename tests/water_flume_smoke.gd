# tier: fast
extends "res://tests/test_support.gd"

# The river in the flume of the Misty Mountains (8196-8198, 8197 River: "The flume through which the water flows here is cut deep
# into the mountains") draws no spikes of water and its swimmers swim on it (FIX, the user, 2026-10-21: "the water spikes are still
# there"; the stands were held at their reach's level over the water ramped round them, a pyramid 7 high at 8197). On the shipped
# bake (data/world), no map, the sheet as the bake ships it (water_sheet.bin):
#   - SPIKES: no two joined water points side by side in the flume differ by SPIKE_LEAST or more (bake/tools/water_spikes.py counts them
#     map-wide);
#   - STAND: where each room's figure stands (its plate's middle), the water it stands on (WorldSurface.water_sheet_at(), what
#     GroundHeight.swum_level() reads) is the sheet drawn round it: within SMOOTH of every water point of its sheet within a point (along each axis),
#     never over its reach's level by more than RISE_MOST; and the bed under it lies under that water (the bake let it
#     down under the sheet: water_verdict.sheet_beds()), so the figure swims, neither flying nor standing on a dry bed;
#   - BANK: on a dry point of 8197's bank, the water stood on is the sheet at its nearest water point, not the reach's level over it.
#
#   ./run.sh --headless --script tests/water_flume_smoke.gd

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const ROOMS: Array[String] = ["8196", "8197", "8198"]
## bake/tools/water_spikes.py SPIKE_LEAST.
const SPIKE_LEAST: float = 2.5
## How far the water a figure stands on may lie from the sheet's points round it (a ramp's step a point, SLOPE * UNIT * sqrt 2).
const SMOOTH: float = 0.9
## The most a sheet rises over its own reach's level (the bake's rounding): the smoke's allowance.
const RISE_MOST: float = 0.15
## The flume's water (water.json reaches' bboxes of 8194-8198 and 8210, fine points).
const FLUME := Rect2i(6394, 1871, 60, 10)

var failed: bool = false

func run() -> void:
	var surface := WorldSurfaceScript.new()
	if not surface.load_file() or surface.water_chunks.is_empty() or surface.fine == null:
		check(false, "the shipped bake loads with its water and its fine grid: %s %s" % [surface.error, surface.fine_error])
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
	var spikes: int = 0
	var worst: float = 0.0
	for j: int in range(FLUME.position.y, FLUME.end.y + 1):
		for i: int in range(FLUME.position.x, FLUME.end.x + 1):
			var r: int = surface.reach_at(i, j)
			if r <= 0:
				continue
			for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
				var q: int = surface.reach_at(i + d.x, j + d.y)
				if q <= 0 or not WaterSheet.joined(r, q, group, parted):
					continue
				var rise: float = absf(surface.sheet_height_at(i + d.x, j + d.y) - surface.sheet_height_at(i, j))
				worst = maxf(worst, rise)
				spikes += int(rise >= SPIKE_LEAST)
	check(spikes == 0, "SPIKES: %d steps of %.1f or more between joined water points in the flume (the steepest %.2f)" % [spikes, SPIKE_LEAST, worst])
	for id: String in ROOMS:
		var reach: int = int(surface.water_rooms.get(id, 0))
		var plate: Variant = surface.plates.get(id)
		if reach <= 0 or not plate is Dictionary or not (plate as Dictionary).get("c") is Array:
			check(false, "STAND: %s is a room of water of the bake with a plate" % id)
			continue
		var c: Array = (plate as Dictionary)["c"]
		var si: float = (float(c[0]) - surface.west + 0.5) * 8.0 - 0.5
		var sj: float = (surface.north + 0.5 - float(c[1])) * 8.0 - 0.5
		var stood: float = surface.water_sheet_at(si, sj, reach)
		# the water points within a point of the stand along each axis: a plate's middle may lie between points (a room of water's plate
		# keeps the bake's middle, a cell's, FIX.271), and round(si) +- 1 then reached a point and a half away, a step and a half of the
		# ramp over SMOOTH (8197 0.92, 8198 0.92 on the combined trial's bake)
		var far: float = 0.0
		for pj: int in range(ceili(sj - 1.0), floori(sj + 1.0) + 1):
			for pi: int in range(ceili(si - 1.0), floori(si + 1.0) + 1):
				var round_it: float = surface.water_sheet_at(float(pi), float(pj), reach)
				if not is_nan(round_it) and not is_nan(stood):
					far = maxf(far, absf(round_it - stood))
		var bed: float = surface.fine.get_pixel(roundi(si), roundi(sj)).r
		check(not is_nan(stood) and far <= SMOOTH and stood <= levels[reach] + RISE_MOST + 0.001 and bed < stood,
			"STAND: %s's figure stands on the water at %.2f (its reach's level %.2f), %.2f at most from the sheet round it, the bed %.2f under it" % [
				id, stood, levels[reach], far, bed])
	# BANK: a point on 8197's bank inside its room (the flume's banks lie under its level): the water there is the sheet at its nearest
	# water point, not the reach's level 6.7 over it.
	var r8197: int = int(surface.water_rooms.get("8197", 0))
	var bank: float = surface.water_sheet_at(6435.0, 1871.0, r8197)
	var near: float = surface.water_sheet_at(6435.0, 1872.0, r8197)
	check(r8197 > 0 and surface.water_rooms.has("8197") and not is_nan(bank) and not is_nan(near) and absf(bank - near) <= SMOOTH,
		"BANK: on 8197's bank the water stood on is %.2f, the nearest water %.2f (its reach's level %.2f)" % [bank, near, levels[r8197] if r8197 > 0 else NAN])
	end_test(1 if failed else 0)
