# tier: fast
extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const Graded = preload("res://src/runtime/rooms/graded_hall.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")
const MeshRays = preload("res://tests/mesh_rays.gd")

const ORIGIN := 1.5333
const EDGE := 6.56
const OVER_97325 := 5.2
const ALONG_51 := Vector2(-8.0, -1.6)


func floor_of(u: float) -> float:
	return ORIGIN - 4.6 * maxf(0.0, 10.0 - 2.5 * u) / 30.0


func ramp() -> PackedFloat32Array:
	var edge := PackedFloat32Array([0.0, 0.0, 0.0])
	for _row: int in ReliefMaths.GRID_COUNT:
		for column: int in ReliefMaths.GRID_COUNT:
			edge.append(floor_of((column - ReliefMaths.GRID_REACH) * ReliefMaths.RELIEF_STEP))
	return edge


func hall_plan(turn: int = 0) -> Dictionary:
	var hall := Rect2(-8, -16, 28.8, 24)
	var tops: Array = []
	for side: int in 4:
		var middle := Ceiling.NORMALS[side] * Grid.SIZE * 0.5
		tops.append(Ceiling.profile(EDGE, 1.3, hall, 0, middle.x, middle.z) if side % 2 == 1 else EDGE)
	var room_sides: Array[String] = ["open", "wall", "open", "open"]
	var sides: Array[String] = []
	for m: int in 4:
		sides.append(room_sides[posmod(m - turn, 4)])
	return {"kind": Ceiling.HEWN, "family": "worked", "variant": 0, "edge": EDGE, "rise": 1.3, "dwarven": true, "large": true, "turn": turn,
		"hole": Rect2(), "sides": sides, "room_sides": room_sides, "through": [false, false, false, false], "tops": tops,
		"hall": Ceiling.turn_rect(hall, -turn), "skirts": [OVER_97325, 3.7, -1.0, -1.0], "run_skirts": [[], [], [], []], "scale": 1.0,
		"dwarven_openings": 0, "brackets_only": false}


func graded_plan(turn: int = 0) -> Dictionary:
	var plan := hall_plan(turn)
	plan["grade"] = Graded.lay(plan, ramp(), openings(), 1.0, [], beyond(level_way()))
	return plan


func level_way() -> PackedFloat32Array:
	var levels := PackedFloat32Array()
	levels.resize(Graded.kerb_steps(ALONG_51) + 1)
	levels.fill(ORIGIN)
	return levels


func beyond(way_51: PackedFloat32Array) -> Array[Array]:
	return [[PackedFloat32Array()], [], [PackedFloat32Array()], [way_51]]


func openings() -> Array[Array]:
	return [[Vector2(-8, 0)], [], [Vector2(-8, 0)], [ALONG_51]]


func check_piers() -> void:
	for turn: int in [0, 2]:
		var plan := graded_plan(turn)
		for row: Array in [[1, -4.0, true], [1, 4.0, true], [3, 4.0, true], [3, -4.0, false]]:
			var side: int = row[0]
			var u: float = row[1] if side == 1 else -row[1]
			var rib := u if turn == 0 else -u
			var foot := Hall.pier_foot(plan, posmod(side + turn, 4), rib)
			if not row[2]:
				check(is_nan(foot), "No pier stands in the passage to 51")
				continue
			check(foot <= floor_of(u) and foot > floor_of(u) - 0.5, "A pier stands on the ramp under its rib at %.0f: %.2f over %.2f" % [u, foot, floor_of(u)])
		check(Hall.piers(plan, 1).size() == 2 and Hall.piers(plan, 3).size() == 1, "The props keep clear of the three standing piers")
		check(is_equal_approx((TypedRead.num(Hall.piers(plan, 3)[0], "from") + TypedRead.num(Hall.piers(plan, 3)[0], "to")) * 0.5, 4.0), "The south pier is by the ramp's low end")
		check(Hall.bears(plan, 1) and Hall.bears(plan, 3), "The vault springs from both long sides")


func closed_at(plan: Dictionary, side: int, along: float, height: float) -> bool:
	for field: Array in plan["grade"]["fields"]:
		if field[0] == side and field[1] <= along and along <= field[2] and field[3] <= height and height <= field[4]:
			return true
	return false


func check_sides() -> void:
	var plan := graded_plan()
	for side: int in [0, 1, 3]:
		var low := {0: 0.0, 1: -8.0, 3: -1.6}[side] as float
		var along := low + 0.05
		while along < 8.0:
			var here := Graded.floor_at(ramp(), Graded.at(side, along, 8.0))
			var height := here
			while height <= float(plan["tops"][side]):
				if not closed_at(plan, side, along, height):
					check(false, "Side %d is open at %.2f, %.2f up" % [side, along, height])
					return
				height += 0.1
			along += 0.1
	check(plan["grade"]["fields"].all(func(field: Array) -> bool: return field[0] != 0 or field[1] >= -0.31), "The passage to 97325 stays open")
	var heads: Array = plan["grade"]["heads"]
	check(heads.size() == 2 and plan["grade"]["posts"].size() == 2, "A beam over the way to 51, one over the way to 97325 and the two posts of the west wall")
	check(heads[0][0] == 0 and heads[0][3] == OVER_97325 and heads[0][4] >= plan["tops"][0], "The stone over the way to 97325 starts at the vault behind it: %s" % [heads[0]])
	check(heads[1][0] == 3 and heads[1][1] == ALONG_51.x and absf(heads[1][2] - ALONG_51.y) < 0.35, "The passage to 51 has a beam over it")
	check(heads[1][3] - ORIGIN >= 3.62, "The way to 51 keeps its head room: %.2f" % [heads[1][3] - ORIGIN])
	var kerbs: Array = plan["grade"]["kerbs"]
	check(not kerbs.is_empty(), "Stone closes the step from the ramp up to the way to 51")
	for kerb: Array in kerbs:
		var low := Graded.floor_at(ramp(), Graded.at(3, kerb[1], 8.0))
		check(kerb[0] == 3 and kerb[3] <= low and absf(kerb[3] + kerb[5] - ORIGIN) < 0.05, "The stone stands on the ramp and ends at the floor of 51: %s" % [kerb])
	check(kerbs.all(func(kerb: Array) -> bool: return kerb[1] >= -4.55), "No stone stands where the ramp has reached the floor of 51: %s" % [kerbs])
	for post: Array in plan["grade"]["posts"]:
		check(post[0] == 0 and post[2] <= floor_of(-8.0) and post[2] > floor_of(-8.0) - 0.2, "The west posts stand on the low floor")


func check_kerbs_follow_the_floor() -> void:
	var same := PackedFloat32Array()
	var under := PackedFloat32Array()
	var steps := Graded.kerb_steps(ALONG_51)
	for i: int in steps + 1:
		var here := Graded.floor_at(ramp(), Graded.at(3, lerpf(ALONG_51.x, ALONG_51.y, float(i) / steps), 8.0))
		same.append(here)
		under.append(here - 1.0)
	var none: Array = Graded.lay(hall_plan(), ramp(), openings(), 1.0, [], beyond(same))["kerbs"]
	check(none.is_empty(), "Two floors that climb together meet without a kerb: %s" % [none])
	var kerbs: Array = Graded.lay(hall_plan(), ramp(), openings(), 1.0, [], beyond(under))["kerbs"]
	check(kerbs.size() == steps, "A floor a step lower is closed along the whole way: %d" % kerbs.size())
	for kerb: Array in kerbs:
		for end: int in 2:
			var here := Graded.floor_at(ramp(), Graded.at(3, kerb[1 + end], 8.0))
			var top: float = kerb[3 + end] + kerb[5]
			check(top <= here and top > here - 0.05, "The kerb's top follows the higher floor: %.2f under %.2f" % [top, here])


func check_open_side() -> void:
	var stood_open: Array[int] = [1]
	var plan := hall_plan()
	plan["grade"] = Graded.lay(plan, ramp(), openings(), 1.0, stood_open, beyond(level_way()))
	var whole := graded_plan()
	for part: String in ["fields", "heads", "crowns", "posts", "plinths", "kerbs"]:
		var rows: Array = plan["grade"][part]
		var kept: Array = (whole["grade"][part] as Array).filter(func(row: Array) -> bool: return row[0] != 1 or part == "kerbs")
		check_eq(str(rows), str(kept), "A side open to a hall below has no stone of its own, the other sides keep theirs: %s" % part)
	check(not Hall.bears(plan, 1) and Hall.bears(plan, 3), "No vault springs from the open side")
	check(is_nan(Hall.pier_foot(plan, 1, 4.0)), "No pier stands on the open side")


func check_high_passage() -> void:
	var raised := ramp()
	for i: int in range(ReliefMaths.GRID_AT, raised.size()):
		raised[i] += 0.6
	var plan := hall_plan()
	var head: Array = Graded.lay(plan, raised, openings(), 1.0)["heads"].back()
	check(head[3] >= ORIGIN + 0.6 + 3.59 and head[3] < head[4], "The beam rises to leave head room: %.2f" % [head[3] - ORIGIN - 0.6])


func check_low_neighbour() -> void:
	var plan := hall_plan()
	plan["skirts"][3] = 5.3
	var head: Array = Graded.lay(plan, ramp(), openings(), 1.0)["heads"].back()
	check(head[0] == 3 and head[3] == 5.3, "The beam reaches down to a lower vault behind it: %s" % [head])


func check_vault_height() -> void:
	var hall := str(TypedRead.arr(WallKits.row("dwarven"), "fitted_halls")[0])
	var map := MapCatalogue.new()
	var ways := {"low": {"east": "ramp"}, "ramp": {"west": "low", "east": "head"}, "head": {"west": "ramp"}}
	var positions: Dictionary[String, Dictionary] = {}
	add_room(map, "1", Vector3i.ZERO, {"east": "ramp"})
	for id: String in ways:
		var cell: Array = [ways.keys().find(id), 0, -1]
		add_room(map, id, Vector3i(10 + cell[0], 0, -1), ways[id])
		positions[id] = {"local": {"space": hall, "at": cell, "origin": "hand"}}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({hall: {"rooms": ways.keys(), "front": "1 east", "origin": "hand", "display": "instance", "name": hall}}), null, positions)
	map.layout.ground = GroundHeight.new(map.layout)
	map.layout.grounds["ramp"] = {"f": -ORIGIN, "ed": ramp()}
	map.layout.grounds["head"] = {"f": 0.0}
	var free := {"edge": 5.03, "rise": 1.3, "cap": INF}
	check(absf(Graded.high_end(map, "ramp", free) - ORIGIN) < 0.01, "The vault is measured from the ramp's high end: %.2f" % Graded.high_end(map, "ramp", free))
	check(is_zero_approx(Graded.high_end(map, "head", free)), "A level hall keeps its vault")
	check(is_equal_approx(Graded.high_end(map, "ramp", free.merged({"cap": 7.0}, true)), 0.67), "The vault stays under the room above it")


func faces_outward(points: PackedVector3Array, normals: PackedVector3Array) -> bool:
	for i: int in range(0, points.size(), 3):
		var front := (points[i + 2] - points[i]).cross(points[i + 1] - points[i])
		if front.length() > 0.0001 and front.dot(normals[i]) <= 0.0:
			return false
	return true


func check_mesh() -> void:
	var level := hall_plan()
	var before := Ceiling.mesh_for(level)
	var plan := graded_plan()
	var mesh := Ceiling.mesh_for(plan)
	check(mesh != before and mesh == Ceiling.mesh_for(plan) and Ceiling.mesh_for(level) == before, "A hall on a level floor keeps its own mesh")
	check(mesh.get_aabb().position.y < floor_of(-8.0) and mesh.get_aabb().position.y > floor_of(-8.0) - 0.3, "The stone ends at the low floor")
	var points: PackedVector3Array = GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_VERTEX]
	var free := true
	for point: Vector3 in points:
		var west := point.x < -7.0 and point.z > 0.4 and point.z < 6.5
		var south := point.y > ORIGIN and point.z > 6.7 and point.x > 2.0 and point.x < 7.0
		if point.y < ORIGIN + 3.45 and (west or south or (point.x > 7.0 and absf(point.z) < 6.0)):
			free = false
	check(free, "No stone stands in the three passages")
	var floated := 0
	for point: Vector3 in points:
		if absf(point.z) < 6.0 and absf(point.x) < 6.8 and point.y < ORIGIN + 3.0:
			floated += 1
	check(floated == 0, "Nothing hangs out in the hall")
	for turn: int in [0, 2]:
		var turned := graded_plan(turn)
		var faces := Ceiling.mesh_for(turned).get_faces()
		for along: float in [1.9, 2.8, 3.7, 4.0, 4.3, 5.4, 6.6, 7.5]:
			for out: float in [0.5, 3.0, 5.5, 6.7, 6.9, 7.3, 7.7, 7.9]:
				var clear := MeshRays.over(faces, Basis(Vector3.UP, -turn * PI / 2.0) * Vector3(along, ORIGIN, out))
				check(clear >= 3.6 and clear < 7.0, "Rib, corbel and beam leave 3.6 m on the way to 51 at %.1f, %.1f: %.2f" % [along, out, clear])
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		Graded.build(tool, turned, Vector2.ZERO)
		var stone := tool.commit().get_aabb()
		var laid := tool.commit().surface_get_arrays(0)
		check(faces_outward(laid[Mesh.ARRAY_VERTEX], laid[Mesh.ARRAY_NORMAL]), "Every face of the hall's stone is seen from outside the stone")
		check(maxf(absf(stone.position.x), stone.end.x) <= 8.01 and maxf(absf(stone.position.z), stone.end.z) <= 8.01,
			"The hall's stone keeps out of the rooms behind its walls: %s" % stone)


func check_lamps() -> void:
	var map := MapCatalogue.new()
	var frame := StringName(TypedRead.arr(WallKits.row("dwarven"), "fitted_halls")[0])
	map.index_room({"room_id": "1", "server_id": "", "map_position_enu": [1, 0, 0]})
	map.layout.frames.frame_of["1"] = frame
	map.layout.ground = GroundHeight.new(map.layout)
	map.layout.grounds["1"] = {"f": -ORIGIN, "ed": ramp()}
	var room := MapRoomView.new()
	room.id = "1"
	room.masonry = "worked"
	room.wall_kit = "dwarven"
	var line := {"id": "lamp", "anchor": "wall", "side": "north", "along": 0.342, "up": 1.7, "off": 0.35, "facing": 0.0}
	var at: Vector3 = PropAnchor.resolve(line, room, map)["position"]
	check(is_equal_approx(at.y, floor_of(at.x) + 1.7), "A lamp hangs over the ramp under it: %.2f" % at.y)
	map.layout.grounds["1"] = {"f": 0.0}
	check(is_equal_approx((PropAnchor.resolve(line, room, map)["position"] as Vector3).y, 1.7), "On a level floor a lamp hangs where it did")
	room.free()


func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary) -> void:
	var built := {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [cell.x, cell.y, cell.z],
		"fields": {"terrain": ["CITY"], "description": [""]}, "exits": built})


func sight(map: MapCatalogue, from: String, to: String) -> void:
	var shells := TileStore.new()
	shells.frames = {str(map.layout.frame_of(from)): {"sights": {from: [to]}}}
	map.set_meta(TileStore.SHELL_META, shells)


func follow(window: MapWindow, id: String) -> void:
	window.desired = window.window_rooms(id, Grid.SIZE * 5.0)
	window.follow_linked(id, window.routed_rooms(id, Grid.SIZE * 5.0))


func check_window() -> void:
	var map := MapCatalogue.new()
	var cells := {"beside": [0, 1, -2], "low": [0, 0, -2], "ramp": [1, 0, -1], "head": [2, 0, -1], "next": [3, 0, -1], "far": [4, 0, -1], "over": [0, 1, -1]}
	var ways := {"beside": {"south": "low"}, "low": {"north": "beside", "east": "ramp"}, "ramp": {"west": "low", "east": "head"},
		"head": {"west": "ramp", "east": "next"}, "next": {"west": "head", "east": "far"}, "far": {"west": "next"}, "over": {}}
	add_room(map, "1", Vector3i.ZERO, {"east": "ramp"})
	var positions: Dictionary[String, Dictionary] = {}
	var indoors := {}
	for id: String in cells:
		add_room(map, id, Vector3i(10 + cells[id][0], cells[id][1], cells[id][2]), ways[id])
		positions[id] = {"local": {"space": "hall", "at": cells[id], "origin": "hand"}}
		indoors[id] = {"indoor": true, "bridge": false, "look_sky": BakedRooms.UNDERGROUND}
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"hall": {"rooms": cells.keys(), "front": "1 east", "origin": "hand", "display": "instance", "name": "hall"}}), null, positions)
	map.layout.ground = GroundHeight.new(map.layout)
	BakedFixture.room_rows(map, indoors)
	map.layout.grounds["ramp"] = {"f": -2.3, "ed": ramp(), "hb": [["low"], [], ["head"], []]}
	map.layout.grounds["low"] = {"f": 0.0, "hb": [[], ["beside"], ["ramp"], []]}
	var window := MapWindow.new()
	window.catalogue = map
	window.regime = ViewRegime.EYES
	var seen := window.window_rooms("beside", Grid.SIZE * 5.0)
	check("ramp" in seen and "head" in seen and "next" in seen, "The apartments beside the landing see the ramp and the street past it: %s" % [seen])
	check("far" not in seen and "over" not in seen, "Neither the end of the street nor the storey over the apartments is drawn")
	check("ramp" in window.window_rooms("low", Grid.SIZE * 5.0), "The landing still sees its ramp")
	var down := window.window_rooms("ramp", Grid.SIZE * 5.0)
	check("low" in down and "beside" in down, "The ramp sees the apartments past the landing: %s" % [down])
	check("low" in window.window_rooms("next", Grid.SIZE * 1.6), "The street looks down its ramp to the landing")
	check("beside" not in window.window_rooms("head", Grid.SIZE * 0.6), "Nothing is drawn out of sight")
	map.layout.grounds["ramp"] = {"f": -2.3}
	map.layout.grounds["low"] = {"f": 0.0}
	check("ramp" not in window.window_rooms("beside", Grid.SIZE * 5.0), "A stair between storeys opens no view")
	map.layout.grounds["far"] = {"f": 0.0, "hb": [[], [], [], ["next"]]}
	sight(map, "beside", "far")
	var through := window.window_rooms("beside", Grid.SIZE * 5.0)
	check("far" in through and "next" not in through, "A room seen through open rock shows itself, not the rooms past it: %s" % [through])
	follow(window, "beside")
	check(window.grade_doors.is_empty() and window.sight_rooms == (["far"] as Array[String]), "It is no door across a slope: %s" % [window.grade_doors])
	map.layout.grounds["ramp"] = {"f": -2.3, "ed": ramp(), "hb": [["low"], [], ["head"], []]}
	map.layout.grounds["low"] = {"f": 0.0, "hb": [[], ["beside"], ["ramp"], []]}
	sight(map, "beside", "ramp")
	var both := window.window_rooms("beside", Grid.SIZE * 5.0)
	check("ramp" in both and "head" in both and "next" in both and "far" not in both, "A ramp also seen through open rock is still looked over: %s" % [both])
	follow(window, "beside")
	check("ramp" in window.grade_doors and "head" in window.grade_doors and "next" in window.grade_doors, "and its rooms stay doors across it: %s" % [window.grade_doors])
	sight(map, "low", "far")
	follow(window, "low")
	check("far" in window.desired and "ramp" in window.grade_doors and "far" not in window.grade_doors,
		"From a landing on a slope a room seen only through open rock is no door across it: %s" % [window.grade_doors])
	window.active_frame = map.layout.frame_of("low")
	window.surround_level = map.layout.storey_of("low")
	check(InstanceSurround.open_rock(window, window.active_frame, window.surround_level) == (["far"] as Array[String]), "and the rock over it stays open")
	window.free()


func run() -> void:
	check_piers()
	check_sides()
	check_kerbs_follow_the_floor()
	check_open_side()
	check_high_passage()
	check_low_neighbour()
	check_vault_height()
	check_mesh()
	check_lamps()
	check_window()
	end_test()
