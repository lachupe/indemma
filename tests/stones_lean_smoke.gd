# tier: fast
extends "res://tests/test_support.gd"

# A stone leans with the slope (MapProps.seat_stone(); the user, 2026-11-29, option A: two boulders on Pebbled Path 8536's bank
# sank 0.68 of their 0.76 upright into the slope and read as flat green plates). Synthetic: no map, a stone's holder over made-up
# grounds (planes as Callables), at every turn of a few:
#
#   - on a slope it can lean with (up to 25 degrees) its top stands at least SHOWS of its height over the ground at its middle;
#   - on any slope, steeper than its lean included, no point of its foot floats more than FLOAT_MOST over the ground (FIX.268: a
#     boulder's low side 0.3 to 0.5 over a bank at 15161, the ground audit counting those over 0.1);
#   - on level ground it stands upright on it, neither raised nor sunk (nothing on a level floor);
#   - its lean is STONE_LEAN at the most.
#
#   ./run.sh --headless --script tests/stones_lean_smoke.gd

const SHOWS: float = 0.75
const FLOAT_MOST: float = 0.1

var failed: bool = false

func run() -> void:
	var extent := AABB(Vector3(-0.7, 0.0, -0.4), Vector3(1.4, 0.8, 0.8))     # a boulder 1.4 by 0.8, 0.8 tall, its origin at its foot
	for size: float in [1.0, 1.6]:
		for turn: float in [0.0, 0.7, 1.9, 3.3]:
			for slope_deg: float in [0.0, 10.0, 25.0, 40.0]:
				for downhill: float in [0.0, 2.2]:
					seat_one(extent, size, turn, slope_deg, downhill)
	end_test(1 if failed else 0)

func seat_one(extent: AABB, size: float, turn: float, slope_deg: float, downhill: float) -> void:
	var grade: float = tan(deg_to_rad(slope_deg))
	var fall := Vector3(cos(downhill), 0.0, sin(downhill))
	var ground: Callable = func(p: Vector3) -> float: return 3.0 - grade * p.dot(fall)
	var holder := Node3D.new()
	holder.position = Vector3(2.0, 0.0, -1.0)
	holder.rotation.y = turn
	holder.scale = Vector3.ONE * size
	var reach_x: float = clampf(extent.size.x * 0.5 * MapProps.SEAT_EDGE, 0.05, MapProps.SEAT_REACH / size)
	var reach_z: float = clampf(extent.size.z * 0.5 * MapProps.SEAT_EDGE, 0.05, MapProps.SEAT_REACH / size)
	MapProps.seat_stone(holder, extent, ground, 0.0, reach_x, reach_z)
	var what: String = "a stone x%.1f turned %.1f on a %d degree slope" % [size, turn, int(slope_deg)]
	var height: float = extent.size.y * size
	var centre: Vector3 = extent.get_center()
	var top: Vector3 = holder.position + holder.basis * Vector3(centre.x, extent.end.y, centre.z)
	var middle_ground: float = float(ground.call(holder.position + holder.basis * Vector3(centre.x, 0.0, centre.z)))
	var lean: float = Vector3.UP.angle_to(holder.basis.y.normalized())
	check(lean <= MapProps.STONE_LEAN + 0.001, "%s leans %.2f, at most %.2f" % [what, lean, MapProps.STONE_LEAN])
	if slope_deg <= 25.0:
		check(top.y - middle_ground >= SHOWS * height - 0.001,
			"%s shows %.2f of its %.2f height over the ground at its middle, at least %.2f" % [what, top.y - middle_ground, height, SHOWS])
	var floating: float = -INF
	for offset: Vector2 in MapProps.SEAT_POINTS:
		var foot: Vector3 = holder.position + holder.basis * Vector3(centre.x + offset.x * reach_x, extent.position.y, centre.z + offset.y * reach_z)
		floating = maxf(floating, foot.y - float(ground.call(Vector3(foot.x, 0.0, foot.z))))
	check(floating <= FLOAT_MOST, "%s: no foot point floats more than %.2f (the most %.3f)" % [what, FLOAT_MOST, floating])
	if slope_deg == 0.0:
		check(is_equal_approx(holder.position.y, 3.0) and lean < 0.001, "%s stands upright on level ground at its height (y %.3f)" % [what, holder.position.y])
	holder.free()
