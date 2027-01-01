# tier: fast
extends "res://tests/test_support.gd"

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const WaterReachesScript = preload("res://src/runtime/world/water_reaches.gd")

const DOORWAY_BACK: float = 10.0
const DOORWAY_HALF: float = 1.5

var failed: bool = false

static func hill(i: int, j: int) -> float:
	return 0.5 * float(i + 100) + 0.25 * float(j * j)

func room(id: String, terrain: String, position: Array, ways: Dictionary) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {}, "map_position_enu": position,
		"fields": {"terrain": [terrain], "description": ["A plain place."], "sundeath": ["NO_SUNDEATH"], "loadflag": []}, "exits": {}}
	for direction: String in ways:
		entry["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [ways[direction]]}
	return entry

static func slopes(i: int, j: int) -> float:
	return 0.05 * float(i * i) + 0.07 * float(j * j) + 0.3 * float(i)

func directions() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "TUNNEL", [0, 0, 0], {"north": "2", "east": "3", "south": "4", "west": "5"}))
	catalogue.index_room(room("2", "FIELD", [3, 40, 0], {"south": "1"}))
	catalogue.index_room(room("3", "FIELD", [30, 12, 0], {"west": "1"}))
	catalogue.index_room(room("4", "FIELD", [-7, -25, 0], {"north": "1"}))
	catalogue.index_room(room("5", "FIELD", [-33, 4, 0], {"east": "1"}))
	catalogue.index_room(room("6", "TUNNEL", [0, 2, 0], {"east": "7"}))
	catalogue.index_room(room("7", "FIELD", [20, 40, 0], {"south": "6"}))
	bake_made_up(catalogue)
	for id: String in ["1", "6"]:
		catalogue.layout.frames.frame_of[id] = &"space:cave"
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, false)
	var ground: GroundHeight = catalogue.layout.ground
	ground.land = GroundLand.of_sampler(slopes)
	var window := MapWindow.new()
	window.origin = Vector3i(5, -3, 0)
	for case: Array in [["1", "north", Vector2(48.0, -632.0), Vector2(0.0, -1.0)], ["1", "east", Vector2(472.0, -192.0), Vector2(1.0, 0.0)],
			["1", "south", Vector2(-112.0, 392.0), Vector2(0.0, 1.0)], ["1", "west", Vector2(-520.0, -64.0), Vector2(-1.0, 0.0)],
			["6", "east", Vector2(320.0, -632.0), Vector2(0.0, -1.0)]]:
		var found: Array[Dictionary] = WayLand.of(catalogue, window, &"space:cave", 0, [[case[0], case[1]]])
		check(found.size() == 1, "%s %s has a way out" % [case[0], case[1]])
		if found.size() != 1:
			continue
		var way: Dictionary = found[0]
		var anchor: Vector2 = case[2]
		var world_out: Vector2 = case[3]
		check((way["anchor"] as Vector2).is_equal_approx(anchor), "%s %s is anchored on the far room's near side in metres" % [case[0], case[1]])
		var at: Vector2 = (way["mouth"] as Vector2) + (way["out"] as Vector2) * 20.0
		var there: Vector2 = anchor + world_out * 20.0
		check(WayLand.world_point(way, at).is_equal_approx(there), "%s %s looks the way the world does" % [case[0], case[1]])
		var wanted: float = float(way["floor"]) - WayLand.SINK + ground.land_at_point(there.x, there.y) - ground.land_at_point(anchor.x, anchor.y)
		check(absf(WayLand.height_at(way, ground, at, 0.5) - wanted) < 0.001, "%s %s has the world's heights" % [case[0], case[1]])
		check((way["tones"][0][0] as Vector2).is_equal_approx(anchor + world_out * 8.0), "%s %s takes its colours from the far room" % [case[0], case[1]])
	var surface := WorldSurfaceScript.new()
	surface.water_rooms = {"2": 1}
	surface.water_levels = PackedFloat32Array([0.0, -2.5])
	ground.land.surface = surface
	var onto: Array[Dictionary] = WayLand.of(catalogue, window, &"space:cave", 0, [["1", "north"]])
	check(onto.size() == 1 and is_equal_approx(float(onto[0].get("level", NAN)), -2.5), "a way onto water carries the level of the far room's water")
	window.free()

func onto_water(ground: GroundHeight, dry: Dictionary) -> void:
	var way: Dictionary = dry.duplicate()
	way["level"] = ground.land_at_point(200.0, -40.0) - 5.0
	var water_y: float = 3.0 - WayLand.SINK - WayLand.WATER_DROP
	for at: Vector2 in [Vector2(20.0, 0.0), Vector2(28.0, 9.0), Vector2(44.0, -6.0)]:
		check(is_equal_approx(WayLand.laid_at(way, ground, at, 0.5).y, water_y), "from a high bank the water still lies a little below the sill at %s" % at)
	var ahead: Vector2 = WayLand.laid_at(way, ground, Vector2(28.0, 0.0), 0.5)
	check(ahead.x < ahead.y, "the water is open straight ahead of the mouth")
	check(WayLand.height_at(way, ground, Vector2(28.0, 9.0), 0.5) <= water_y + WayLand.STEEP * 5.0 + 0.001, "the bank beside it is no cliff")
	check(WayLand.height_at(way, ground, Vector2(28.0, 25.0), 1.0) < water_y, "the water reaches the rim")
	check(is_equal_approx(WayLand.height_at(way, ground, Vector2(8.0, 2.0), 0.2), 3.0 - WayLand.SINK), "it still starts at the floor of the mouth")
	check(not WayLand.covers([way], Vector2(24.0, 0.0), 7), "the old ground is not cut open over water")
	check(WayLand.sunk([way], Vector3(24.0, 3.0, 0.0), 7).y < water_y - WayLand.RIM_SINK, "it goes under the water, below the bed")
	check(WayLand.sunk([way], Vector3(0.0, 3.0, 0.0), 7).y == 3.0 and WayLand.sunk([dry], Vector3(24.0, 3.0, 0.0), 7).y == 3.0,
		"and stays behind the mouth and before dry land")

func running_water() -> void:
	var surface := WorldSurfaceScript.new()
	surface.water_rooms = {"2": 1}
	surface.water_levels = PackedFloat32Array([0.0, -2.5])
	surface.water_flows = PackedVector2Array([Vector2.ZERO, Vector2(1.0, 0.0)])
	surface.water_steps = [{"upper": 1, "drop": 2.0}]
	var pace: PackedFloat32Array = WaterReachesScript.pace_of(surface)
	var look: Array = WayLand.look_of({"turn": 0.0, "gravel": true}, surface, 1, pace)
	check(pace[1] > 0.0 and is_equal_approx((look[0] as Color).b, WaterReachesScript.RUN_BASE + pace[1]),
		"the water of a way runs as fast as the world draws its reach")
	check((look[2] as Vector2).y == 1.0, "and lies over gravel where the far room's bed is gravel")

func rocks(ground: GroundHeight, field_way: Dictionary) -> void:
	var rocky: Dictionary = field_way.duplicate()
	rocky["tones"] = [[Vector2(200.0, -40.0), Color.GRAY, 1.0, 0.0]]
	var at := Vector2(20.0, 0.0)
	check(WayLand.tint_at(field_way, ground, at, 0.0, 1.02).a == 1.0, "flat ground by a field is soil")
	check(WayLand.tint_at(field_way, ground, at, WayLand.STEEP * 2.0, 1.0).a < 0.92, "a steep bank is rock")
	var tint: Color = WayLand.tint_at(rocky, ground, at, 0.0, 1.02)
	check(tint.a < 0.92 and tint.a > 0.9, "flat ground by a mountain is rock, and still takes the soil shader")
	var faces := SurroundFaces.new()
	SurroundMesh.add_face(faces, [Vector3.ZERO, Vector3.RIGHT, Vector3.BACK], [tint, tint, tint], [], false)
	check(is_equal_approx(faces.colours[0].a, tint.a), "the mesh keeps the rock share")

func woods(ground: GroundHeight, field_way: Dictionary) -> void:
	var holes: Array[Dictionary] = [{"rect": Rect2(-8.0, -4.0, 16.0, 8.0), "floor": 3.0, "sky": InstanceSurround.UNDERGROUND}]
	var field := SurroundField.new(holes, {}, 7)
	check(WayLand.groves([field_way], ground, field, 7).is_empty(), "a mouth into a field has no trees")
	var wooded: Dictionary = field_way.duplicate()
	wooded["tones"] = [[Vector2(200.0, -40.0), Color.GREEN, 0.0, 1.0]]
	var trees: Dictionary = WayLand.groves([wooded], ground, field, 7)
	var count: int = 0
	var clear: bool = true
	var stands: bool = true
	var seen: int = 0
	for species: String in trees:
		for tree: Transform3D in trees[species]:
			var at := Vector2(tree.origin.x, tree.origin.z)
			count += 1
			clear = clear and (WayLand.ahead_of(wooded, at) >= WayLand.GROVE_PATH_REACH or absf(at.y) >= WayLand.GROVE_PATH)
			if WayLand.ahead_of(wooded, at) < 24.0 and absf(at.y) < (WayLand.ahead_of(wooded, at) + DOORWAY_BACK) * DOORWAY_HALF / DOORWAY_BACK:
				seen += 1
			stands = stands and absf(tree.origin.y + ForestBand.SINK - WayLand.height_at(wooded, ground, at, WayLand.edge_of(wooded, at, 7))) < 0.001
	check(count >= 12 and count <= 90, "a mouth into a forest has a bounded stand of trees, %d" % count)
	check(clear, "none stands in the way straight out")
	check(stands, "each stands on the land")
	check(seen > 0, "from behind a doorway the wood is seen through it, %d trees in sight" % seen)

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "TUNNEL", [0, 0, 0], {"east": "2"}))
	catalogue.index_room(room("2", "FIELD", [1, 0, 0], {"west": "1"}))
	catalogue.index_room(room("3", "TUNNEL", [10, 0, 0], {}))
	catalogue.index_room(room("4", "FIELD", [11, 0, 0], {}))
	catalogue.room_table.set_exit("3", "east", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["4"]})
	catalogue.room_table.set_exit("4", "west", {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab", "outgoing": ["3"]})
	bake_made_up(catalogue)
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, true)
	check(WayRecords.side_concealed(catalogue, "3", "east"), "the row of a way hidden from its far side conceals it")
	check(catalogue.known_targets("3", "east") == ["4"], "the near side's exits alone do not hide it")
	check(WayLand.world_beyond(catalogue, "3", "east").is_empty(), "an unfound hidden way has no land beyond it")
	check(WayLand.world_beyond(catalogue, "3", "north").is_empty(), "a side with no way has none")
	DiscoveryPolicy.of(catalogue).configure(catalogue, {}, false)
	check_eq(WayLand.world_beyond(catalogue, "3", "east"), "4", "the same way has land once Discovery is off")
	check(WayLand.world_beyond(catalogue, "1", "east") == "2", "a known way into the world has the far room's land")

	var ground: GroundHeight = catalogue.layout.ground
	ground.land = GroundLand.of_sampler(hill)
	var way: Dictionary = {"mouth": Vector2(8.0, 0.0), "out": Vector2(1.0, 0.0), "half": 4.0, "floor": 3.0, "anchor": Vector2(200.0, -40.0),
		"turn": 0.0, "tones": [[Vector2(200.0, -40.0), Color.WHITE, 0.0, 0.0]], "rooms": []}
	for at: Vector2 in [Vector2(20.0, 0.0), Vector2(28.0, 9.0), Vector2(24.0, -11.0)]:
		var there: Vector2 = WayLand.world_point(way, at)
		var wanted: float = 3.0 - WayLand.SINK + ground.land_at_point(there.x, there.y) - ground.land_at_point(200.0, -40.0)
		check(is_equal_approx(WayLand.height_at(way, ground, at, 0.5), wanted), "the piece has the world's heights at %s" % at)
	check(is_equal_approx(WayLand.height_at(way, ground, Vector2(8.0, 2.0), 0.2), 3.0 - WayLand.SINK), "it starts at the floor of the mouth")
	var nearest: float = INF
	var furthest: float = 0.0
	var turns: int = 0
	var last: Array[float] = []
	for step: int in range(41):
		var reach: float = WayLand.reach_of(way, lerpf(-WayLand.SPREAD, WayLand.SPREAD, step / 40.0), 7)
		nearest = minf(nearest, reach)
		furthest = maxf(furthest, reach)
		if last.size() == 2 and (last[1] - last[0]) * (reach - last[1]) < 0.0:
			turns += 1
		last.append(reach)
		if last.size() > 2:
			last.pop_front()
	check(furthest > nearest * 1.3 and turns >= 3, "the outline wanders: no square and no straight edge")
	check(not WayLand.covers([way], Vector2(0.0, 0.0), 7) and WayLand.covers([way], Vector2(24.0, 0.0), 7), "the old ground gives way only in front of the mouth")
	directions()
	onto_water(ground, way)
	rocks(ground, way)
	woods(ground, way)
	running_water()
	var bank: Vector2 = WayLand.lay(3.0, 10.0, 8.0, 9.0, 20.0, 0.5)
	check(is_equal_approx(bank.x, 1.0) and is_equal_approx(bank.y, 2.0 - WayLand.WATER_DROP), "the bed lies under its water, below the sill")
	var above: Vector2 = WayLand.lay(3.0, 10.0, 11.0, 12.0, 20.0, 0.5)
	check(is_equal_approx(above.y, 3.0 - WayLand.WATER_DROP) and above.x < above.y, "water higher than the mouth is drawn under the sill, over its bed")
	check(is_nan(WayLand.lay(3.0, 10.0, 11.0, NAN, 20.0, 0.5).y), "dry land has no water")
	print("Way land smoke: %s" % ("FAIL" if failed else "ok"))
	end_test(1 if failed else 0)
