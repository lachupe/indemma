# tier: map
extends "res://tests/test_support.gd"


const SpaceFixture = preload("res://tests/space_fixture.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")
const MapSource = preload("res://tests/map_source.gd")

const HOT_SPOTS: Array[Dictionary] = [
	{"name": "Bree-land, the farms on the Road to Fornost", "room": "117418", "after": 9, "inside": 4, "before": 16, "none": true},
	{"name": "the Mirkwood edge on the Old Forest Road", "room": "112272", "after": 17, "inside": 7, "before": 44},
	{"name": "the Carrock", "room": "9601", "after": 12, "inside": 0, "before": 19},
	{"name": "the Lorien flets", "room": "21880", "after": 18, "inside": 1, "before": 24},
	{"name": "Fornost", "room": "102573", "after": 10, "inside": 8, "before": 14},
]
const IN_SPACES: Array[Dictionary] = [
	{"name": "inside Bree", "room": "117064"},
	{"name": "inside Elostirion", "room": "1494"},
]

var failed: bool = false
var app: Node3D

class EngineErrors extends Logger:
	var said: PackedStringArray = []

	func _log_error(_function: String, _file: String, _line: int, code: String, rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_ERROR:
			said.append(rationale if not rationale.is_empty() else code)

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}, flags: Dictionary = {},
		name: String = "", loadflag: Array = [], terrain: String = "FIELD") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var way_flags: Array = ["EXIT"]
		way_flags.append_array(flags.get(direction, []))
		built[direction] = {"flags": way_flags, "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": name if not name.is_empty() else "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "loadflag": loadflag}, "exits": built})

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "2"})
	add_room(map, "2", Vector3i(1, 0, 0), {"west": "1", "east": "3", "up": "26"})
	add_room(map, "3", Vector3i(2, 0, 0), {"west": "2", "east": "4", "up": "27"})
	add_room(map, "4", Vector3i(3, 0, 0), {"west": "3", "east": "5", "up": "28"})
	add_room(map, "5", Vector3i(4, 0, 0), {"west": "4", "north": "29"})
	add_room(map, "26", Vector3i(3, 2, 0), {"down": "2"})
	add_room(map, "27", Vector3i(3, 1, 1), {"down": "3"})
	add_room(map, "28", Vector3i(3, 0, 1), {"down": "4"})
	add_room(map, "29", Vector3i(4, 1, 1), {"south": "5"})
	add_room(map, "10", Vector3i(0, 3, 0), {"east": "11"})
	add_room(map, "11", Vector3i(5, 3, 0), {"west": "10"})
	add_room(map, "12", Vector3i(-3, 3, 0), {"north": "13"})
	add_room(map, "13", Vector3i(-3, 7, 0), {})
	add_room(map, "14", Vector3i(2, -3, 0), {"south": "15"})
	add_room(map, "15", Vector3i(2, -30, 0), {"north": "14"})
	add_room(map, "16", Vector3i(-5, -2, 0), {"west": "17"})
	add_room(map, "17", Vector3i(-40, -2, 0), {"east": "16"})
	add_room(map, "18", Vector3i(6, 2, 0), {"east": "19"}, {"east": ["RANDOM"]})
	add_room(map, "19", Vector3i(6, 6, 0), {})
	add_room(map, "20", Vector3i(6, -2, 0), {"east": "21"}, {"east": ["SPECIAL"]})
	add_room(map, "21", Vector3i(6, -6, 0), {})
	add_room(map, "22", Vector3i(-6, 4, 0), {"down": "23"}, {"down": ["FALL"]})
	add_room(map, "23", Vector3i(0, 5, 0), {})
	add_room(map, "24", Vector3i(7, 5, 0), {"up": "25"})
	add_room(map, "25", Vector3i(7, 0, 0), {"down": "24"})
	add_room(map, "30", Vector3i(-7, -6, 0), {"east": "31"}, {}, "A Twisty Maze")
	add_room(map, "31", Vector3i(-3, -6, 0), {"west": "30"}, {}, "A Twisty Maze")
	add_room(map, "32", Vector3i(-7, 8, 0), {"north": "34", "east": "33"})
	add_room(map, "33", Vector3i(-6, 8, 0), {"north": "34", "west": "32"})
	add_room(map, "34", Vector3i(-4, 8, 0), {}, {}, "Canyon", ["DEATHTRAP"])
	add_room(map, "40", Vector3i(0, -2, 0), {"east": "42"})
	add_room(map, "41", Vector3i(1, -2, 0), {}, {}, "", [], "INDOORS")
	add_room(map, "42", Vector3i(3, -2, 0), {"west": "40"}, {}, "", [], "INDOORS")
	add_room(map, "43", Vector3i(2, -2, 0))
	BakedFixture.rooms(map, MapOverlay.new())
	return map

func run() -> void:
	check_helpers()
	check_hidden_set()
	await synthetic()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await real_map(map_path)
	print("Exit lines smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func check_helpers() -> void:
	check(is_equal_approx(ExitLines.camera_strength(null), 1.0), "With no camera the lines are drawn")
	var rig := OrbitRig.new()
	check(is_equal_approx(ExitLines.camera_strength(rig.camera), 1.0), "The map camera at room framing sees them")
	rig.camera.size = 340.0
	check(is_equal_approx(ExitLines.camera_strength(rig.camera), 1.0), "and from the nearby view")
	rig.camera.size = (ExitLines.FADE_NEAR + ExitLines.FADE_FAR) * 0.5
	check(is_equal_approx(ExitLines.camera_strength(rig.camera), 0.5), "Pulled back, they fade")
	rig.camera.size = ExitLines.FADE_FAR + 1.0
	check(is_equal_approx(ExitLines.camera_strength(rig.camera), 0.0), "and further back they are gone")
	rig.camera.free()
	rig.free()
	var eyes := FirstPersonView.new()
	eyes.add_child(eyes.camera)
	check(is_equal_approx(ExitLines.camera_strength(eyes.camera), 0.0), "The character's eyes do not see them")
	eyes.free()
	var high := PackedVector3Array([Vector3(-20.0, 2.0, 0.0), Vector3(20.0, 2.0, 0.0)])
	var kept: Array = ExitLines.keep_low(high, PackedFloat32Array([1.0, 0.5]), Vector3.ZERO, 8.0, 0.18)
	var low: PackedVector3Array = kept[0]
	check(low.size() == 4 and low[1].is_equal_approx(Vector3(-8.0, 0.18, 0.0)) and low[2].is_equal_approx(Vector3(8.0, 0.18, 0.0))
		and low[0] == high[0] and low[3] == high[1], "A line over the body's room keeps to its floor there: %s" % [low])
	check(absf((kept[1] as PackedFloat32Array)[1] - 0.85) < 0.001, "and keeps its fading where it is cut: %s" % [kept[1]])
	var level := PackedVector3Array([Vector3(-20.0, 0.18, 0.0), Vector3(20.0, 0.18, 0.0)])
	check((ExitLines.keep_low(level, PackedFloat32Array([1.0, 1.0]), Vector3.ZERO, 8.0, 0.18)[0] as PackedVector3Array) == level,
		"A line already on the floor is left as it was")
	var beside := PackedVector3Array([Vector3(-20.0, 3.0, 12.0), Vector3(20.0, 3.0, 12.0)])
	check((ExitLines.keep_low(beside, PackedFloat32Array([1.0, 1.0]), Vector3.ZERO, 8.0, 0.18)[0] as PackedVector3Array) == beside,
		"and so is one that passes beside the room")

func check_hidden_set() -> void:
	var errors := EngineErrors.new()
	var piece: ExitLines = ExitLines.new()
	var points := PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.RIGHT * 2.0])
	piece.lines = [{"points": points, "alphas": PackedFloat32Array([0.0, 0.0, 0.0]), "arrow": true}]
	OS.add_logger(errors)
	piece.draw()
	OS.remove_logger(errors)
	var mesh: Mesh = piece.mesh_instance.mesh
	check(errors.said.is_empty() and mesh.get_surface_count() == 0,
		"A set whose every segment is hidden opens no surface: %d surfaces, %s" % [mesh.get_surface_count(), errors.said])
	piece.lines.append({"points": points, "alphas": PackedFloat32Array([0.0, 0.0, 1.0]), "arrow": false})
	piece.draw()
	check(mesh.get_surface_count() == 1, "and one shown segment among hidden ones is drawn: %d surfaces" % mesh.get_surface_count())
	piece.free()

func lines_of(lines: Node, from: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for line: Dictionary in lines.lines:
		if line["from"] == from:
			found.append(line)
	return found

func lines_between(lines: Node, a: String, b: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for line: Dictionary in lines.lines:
		if (line["from"] == a and line["to"] == b) or (line["from"] == b and line["to"] == a):
			found.append(line)
	return found

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func synthetic() -> void:
	var map: MapCatalogue = made_up_map()
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, MapOverlay.new(), "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	await frames(2)
	var lines: Node = window.exit_lines
	check(lines != null and lines.get_parent() == window, "The window has its exit lines")
	check(lines.build_count >= 1, "They were built for the window's rooms")
	var lift := Vector3.UP * ExitLines.LIFT
	var half: float = Grid.SIZE * 0.5
	var stub: float = half + ExitLines.STUB
	for id: String in ["1", "2", "3", "4", "26"]:
		check(lines_of(lines, id).is_empty(), "Room %s's ways lead where the window shows them: no line" % id)
	var pair: Array[Dictionary] = lines_between(lines, "10", "11")
	check(pair.size() == 1, "A way both ways is one line: %d" % pair.size())
	if pair.size() == 1:
		var line: Dictionary = pair[0]
		var west: Vector3 = window.center("10")
		var east: Vector3 = window.center("11")
		var run := PackedVector3Array([west + Vector3(half, 0, 0) + lift, west + Vector3(stub, 0, 0) + lift,
			east - Vector3(stub, 0, 0) + lift, east - Vector3(half, 0, 0) + lift])
		if line["from"] == "11":
			run.reverse()
		var points: PackedVector3Array = line["points"]
		var same: bool = points.size() == 4
		for index: int in range(mini(points.size(), 4)):
			same = same and points[index].is_equal_approx(run[index])
		check(same, "It runs from the middle of one room's east side, out a stub, to the other's west side: %s" % [points])
		check(bool(line["two_way"]) and bool(line["joined"]) and not bool(line["arrow"]), "with no arrowhead: %s" % [line])
	check(window.desired.has("41") and BakedRooms.indoor(map, "41"), "The room between two others is an indoor room of the window")
	var past: Array[Dictionary] = lines_between(lines, "40", "42")
	check(past.size() == 1, "A way past an indoor room is a line: %d" % past.size())
	if past.size() == 1:
		var points: PackedVector3Array = past[0]["points"]
		var alphas: PackedFloat32Array = past[0]["alphas"]
		var into: Transform3D = window.placement("41").affine_inverse()
		var seen: float = 0.0
		var inside: float = 0.0
		for index: int in range(1, points.size()):
			if alphas[index - 1] <= 0.0 and alphas[index] <= 0.0:
				continue
			var span: float = points[index].distance_to(points[index - 1])
			seen += span
			for step: int in range(int(span / 0.25)):
				var at: Vector3 = into * points[index - 1].lerp(points[index], (float(step) + 0.5) * 0.25 / span)
				if absf(at.x) < half and absf(at.z) < half:
					inside += 0.25
		check(inside < 0.01, "Nothing of it is drawn inside that room: %.2f m" % inside)
		check(seen > Grid.SIZE * 0.9, "The stretch beyond it, over a room under the sky, is drawn: %.2f m" % seen)
		check(BakedRooms.indoor(map, "42") and alphas[0] > 0.0 and alphas[alphas.size() - 1] > 0.0, "It reaches the room it leads to, indoors or not: %s" % [alphas])
	var one_way: Array[Dictionary] = lines_of(lines, "12")
	check(one_way.size() == 1, "A way with none back is a line")
	if one_way.size() == 1:
		var points: PackedVector3Array = one_way[0]["points"]
		check(bool(one_way[0]["arrow"]) and not bool(one_way[0]["two_way"]) and one_way[0]["arrival"] == "south",
			"with an arrowhead, arriving by the side opposite: %s" % [one_way[0]])
		check(points[0].is_equal_approx(window.center("12") + Vector3(0, 0, -half) + lift)
			and points[points.size() - 1].is_equal_approx(window.center("13") + Vector3(0, 0, half) + lift),
			"from the north side to the south side: %s" % [points])
	var far: Array[Dictionary] = lines_of(lines, "14")
	check(far.size() == 1 and not window.desired.has("15"), "A way to a room outside the window is a line")
	if far.size() == 1:
		var points: PackedVector3Array = far[0]["points"]
		var alphas: PackedFloat32Array = far[0]["alphas"]
		var start: Vector3 = window.center("14") + Vector3(0, 0, half) + lift
		var turn: Vector3 = window.center("14") + Vector3(0, 0, stub) + lift
		check(points.size() == 3 and points[0].is_equal_approx(start) and points[1].is_equal_approx(turn)
			and points[2].is_equal_approx(turn + Vector3(0, 0, ExitLines.FAR_REACH)),
			"a stub out of the south side and a short run on south: %s" % [points])
		check(bool(far[0]["arrow"]) and not bool(far[0]["joined"]) and is_equal_approx(alphas[2], ExitLines.FAR_FADE),
			"ending in an arrowhead, fading: %s" % [far[0]])
	var stair: Array[Dictionary] = lines_between(lines, "24", "25")
	check(stair.size() == 1, "A way up far aside and its way down are one line: %d" % stair.size())
	if stair.size() == 1:
		var points: PackedVector3Array = stair[0]["points"]
		var up_room: Vector3 = window.center("24")
		var down_room: Vector3 = window.center("25")
		var first: Vector3 = points[0] if stair[0]["from"] == "24" else points[points.size() - 1]
		var last: Vector3 = points[points.size() - 1] if stair[0]["from"] == "24" else points[0]
		check(absf(first.x - up_room.x) < half and absf(first.z - up_room.z) < half and is_equal_approx(first.y, up_room.y + ExitLines.LIFT)
			and absf(last.x - down_room.x) < half and absf(last.z - down_room.z) < half,
			"from a stairwell inside the one room to a stairwell inside the other: %s" % [points])
		check(not bool(stair[0]["arrow"]) and stair[0]["arrival"] in ["up", "down"], "arriving at the way back: %s" % [stair[0]])
	var fall: Array[Dictionary] = lines_of(lines, "22")
	check(fall.size() == 1 and bool(fall[0]["fall"]) and bool(fall[0]["arrow"]) and fall[0]["arrival"] == "",
		"A fall is a line with an arrowhead into the middle of the room below: %s" % [fall])
	if fall.size() == 1:
		var points: PackedVector3Array = fall[0]["points"]
		check(points[points.size() - 1].is_equal_approx(window.center("23") + lift), "ending in its middle: %s" % [points])
	var climb: Array[Dictionary] = lines_of(lines, "5")
	check(climb.size() == 1 and not bool(climb[0]["joined"]), "A way along the ground to another level is a line towards it")
	if climb.size() == 1:
		var points: PackedVector3Array = climb[0]["points"]
		check(points[2].is_equal_approx(window.center("5") + Vector3(0, 0, -stub - ExitLines.FAR_REACH) + lift),
			"straight on out of the side it leaves by, the room being over the next cell: %s" % [points])
	for id: String in ["18", "20", "30", "31"]:
		check(lines_of(lines, id).is_empty(), "Room %s's way is RANDOM, SPECIAL or a maze's: no line" % id)
	check(MazeRule.of(map).is_maze("30") and MazeRule.of(map).is_maze("31") and not MazeRule.of(map).is_maze("10"), "The maze is known by its name")
	for id: String in ["32", "33"]:
		check(lines_of(lines, id).is_empty() and lines.jumps_of(id).is_empty(), "Room %s's way north is into a deathtrap: no line" % id)
		check(ExitSigns.warning(map, id, "north") == "DEATH", "and its way north warns of death")
		var view: MapRoomView = window.view_of(id)
		var post: Node = view.get_node_or_null("ExitWarning_north/" + RoomExits.POST_NAME) if view != null else null
		check(post != null, "Room %s's way north has its death post" % id)
	check(lines.lines.size() == 8, "Eight lines in all: %d, %s" % [lines.lines.size(), lines.stats()])
	print("The made-up map: %s" % [lines.stats()])
	var corners: int = 0
	for line: Dictionary in lines.lines:
		var points: PackedVector3Array = line["points"]
		var alphas: PackedFloat32Array = line["alphas"]
		for index: int in range(1, points.size()):
			var drawn: bool = points[index].distance_to(points[index - 1]) >= 0.001 and (alphas[index - 1] > 0.0 or alphas[index] > 0.0)
			corners += 6 if drawn else 0
		corners += 6 if bool(line["arrow"]) and alphas[alphas.size() - 1] > 0.0 else 0
	check(int(lines.stats()["corners"]) == corners, "Every line is in the one mesh: %d corners of %d" % [lines.stats()["corners"], corners])
	check(lines.mesh_instance.mesh.get_surface_count() == 1 and lines.mesh_instance.visible, "and it is shown")
	var body: Vector3 = window.center(window.current)
	for line: Dictionary in lines.lines:
		for point: Vector3 in line["points"]:
			if absf(point.x - body.x) <= half and absf(point.z - body.z) <= half:
				check(absf(point.y - body.y - ExitLines.LIFT) < 0.01, "A line keeps to the floor of the body's room: %s" % [point])

	var built: int = lines.build_count
	await frames(20)
	check(lines.build_count == built, "Standing still, the lines are not built again: %d then %d" % [built, lines.build_count])
	window.refresh("1")
	await frames(3)
	check(lines.build_count == built, "nor when the window is made again of the same rooms round the same room")
	window.refresh("2")
	await frames(3)
	check(lines.build_count == built + 1, "A step builds them once: %d then %d" % [built, lines.build_count])
	await frames(20)
	check(lines.build_count == built + 1, "and then no more")
	check(lines.lines.size() == 8, "The same lines round the next room: %d" % lines.lines.size())

	lines.set_shown(false)
	await frames(2)
	check(not lines.mesh_instance.visible and not lines.lines.is_empty(), "Unticked, the lines are hidden, and kept")
	lines.toggle()
	await wait(1.0)
	check(lines.is_shown() and lines.mesh_instance.visible and lines.strength > 0.98, "Ticked again, they are shown")

	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.camera.current = true
	rig.camera.size = ExitLines.FADE_FAR * 2.0
	await wait(1.0)
	check(lines.strength < 0.02 and not lines.mesh_instance.visible, "From far out they are gone: %.3f" % lines.strength)
	rig.camera.size = 21.0
	await wait(1.0)
	check(lines.strength > 0.98 and lines.mesh_instance.visible, "At room framing they are back: %.3f" % lines.strength)
	window.set_details_shown(false)
	await wait(1.0)
	check(not lines.mesh_instance.visible, "In the whole-map view they are not drawn")
	window.set_details_shown(true)
	await wait(1.0)
	check(lines.mesh_instance.visible, "and back in the nearer views they are")
	rig.queue_free()

	check(lines_of(lines, "16").size() == 1, "Before the space, the way west is a line")
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"closet": {"rooms": ["17"], "front": "16 west", "origin": "hand"}}))
	check(map.layout.space_of("17") == &"closet" and RectIndex.main_door(map.layout, "16", "17"), "The way west is the closet's door now")
	window.reload_visuals()
	for _i: int in 60:
		await frames(1)
		if lines_of(lines, "16").is_empty() and lines.lines.size() <= 7:
			break
	check(lines_of(lines, "16").is_empty(), "and draws no line: %s" % [lines_of(lines, "16")])
	check(lines.lines.size() == 7, "The other lines stay: %d %s" % [lines.lines.size(), lines.lines.map(func(l: Dictionary) -> String: return "%s|%s|%s" % [l.get("from"), l.get("dir", ""), l.get("to")])])
	window.queue_free()
	await process_frame


func settle_scene() -> void:
	check(await await_frames_until(func() -> bool: return app.window.drawn_whole()), "The window is drawn whole")
	await frames(3)

func rebuilt(lines: Node, built: int) -> int:
	var waited: int = 0
	var limit: int = Time.get_ticks_msec() + 20000
	while lines.build_count <= built and Time.get_ticks_msec() < limit:
		await process_frame
		waited += 1
	return waited

static func off_grid(layout: MapLayout, id: String) -> bool:
	var cell: Vector3i = layout.cell_of(id)
	return not layout.dims_of(id).is_equal_approx(Vector2.ONE) or not layout.centre_of(id).is_equal_approx(Vector2(cell.x, cell.y))

static func leaps(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	var offset: Vector3i = layout.cell_of(to) - layout.cell_of(from)
	var side: int = Grid.SIDES.find(direction)
	if side >= 0 and (layout.realised(from) or layout.realised(to) or off_grid(layout, from) or off_grid(layout, to)):
		return not RectIndex.adjacent(layout, from, to, side)
	if side >= 0:
		return offset != Grid.OFFSETS[side] and not to in layout.beside(from, side)
	var rise: int = 1 if direction == "up" else -1
	var aside: int = maxi(absi(offset.x), absi(offset.y))
	return not ((offset.z == rise and aside <= 1) or (offset.z == 0 and aside <= ExitLines.STEP_REACH))

static func expected(window: MapWindow, lines: Node) -> Dictionary:
	var catalogue: MapCatalogue = window.catalogue
	var layout: MapLayout = catalogue.layout
	var found: Dictionary = {}
	for id: String in window.desired:
		for direction: String in catalogue.room_table.exits(id):
			if not direction in ["north", "east", "south", "west", "up", "down"]:
				continue
			var flags: Array = catalogue.room_table.exit_of(id, direction)["flags"]
			if "RANDOM" in flags or "SPECIAL" in flags:
				continue
			for to: String in catalogue.room_table.leads(id, direction):
				if to == id or layout.frame_of(to) != layout.frame_of(id) or not leaps(layout, id, direction, to):
					continue
				if not lines.inside_places and ExitLines.inside_place(layout, id, to):
					continue
				if MazeRule.of(catalogue).is_maze(id) or MazeRule.of(catalogue).is_maze(to):
					continue
				if lines.use_paths and direction in Grid.SIDES:
					var path: PathRecord = layout.path_of(id, direction)
					if path != null and (path.to == to or path.from == to):
						continue
				var back: String = MapPresentation.opposite(direction)
				var back_flags: Array = catalogue.room_table.exit_of(to, back).get("flags", [])
				var two_way: bool = not "FALL" in flags and id in catalogue.room_table.leads(to, back) \
					and not ("FALL" in back_flags or "RANDOM" in back_flags or "SPECIAL" in back_flags)
				found[key_of(id, direction, to, two_way)] = true
	return found

func check_window(window: MapWindow, lines: Node, spot: Dictionary) -> void:
	var layout: MapLayout = window.catalogue.layout
	var half: float = Grid.SIZE * 0.5
	var lift := Vector3.UP * ExitLines.LIFT
	var wanted: Dictionary = expected(window, lines)
	var drawn: Dictionary = {}
	for line: Dictionary in lines.lines:
		var key: String = key_of(line["from"], line["direction"], line["to"], bool(line["two_way"]))
		check(not drawn.has(key), "At %s the line %s is drawn once" % [spot["name"], key])
		drawn[key] = true
		check(layout.frame_of(line["from"]) == layout.frame_of(line["to"]), "No line crosses into a local space: %s" % key)
		check(bool(line["joined"]) == window.desired.has(line["to"]), "A line runs all the way only to a room of the window: %s" % key)
		var points: PackedVector3Array = line["points"]
		var start: Vector3 = points[0]
		var middle: Vector3 = window.center(line["from"])
		var side: int = Grid.SIDES.find(line["direction"])
		if side >= 0 and line["from"] != window.current:
			var reach: float = (layout.dims_of(line["from"]).x if side % 2 == 0 else layout.dims_of(line["from"]).y) * half
			var at: Vector3 = middle + ExitLines.NORMALS[side] * reach + lift
			check(start.is_equal_approx(at), "%s starts at the middle of its side: %s, not %s" % [key, start, at])
		elif side < 0:
			check(absf(start.x - middle.x) <= half and absf(start.z - middle.z) <= half and absf(start.y - middle.y - ExitLines.LIFT) < 0.01,
				"%s starts at its stairwell, on its room's floor: %s, the room at %s" % [key, start, middle])
		if bool(line["joined"]) and line["to"] != window.current:
			var end: Vector3 = points[points.size() - 1]
			var there: Vector3 = window.center(line["to"])
			var arrival: String = line["arrival"]
			var arrives: int = Grid.SIDES.find(arrival)
			if arrives >= 0:
				var reach: float = (layout.dims_of(line["to"]).x if arrives % 2 == 0 else layout.dims_of(line["to"]).y) * half
				var at: Vector3 = there + ExitLines.NORMALS[arrives] * reach + lift
				check(end.is_equal_approx(at), "%s ends at the middle of its room's %s side: %s, not %s" % [key, arrival, end, at])
			elif arrival.is_empty():
				check(end.is_equal_approx(there + lift), "%s ends in its room's middle: %s" % [key, end])
			else:
				check(absf(end.x - there.x) <= half and absf(end.z - there.z) <= half and absf(end.y - there.y - ExitLines.LIFT) < 0.01,
					"%s ends at the stairwell of the way back, on its room's floor: %s, the room at %s" % [key, end, there])
	var missing: Array = wanted.keys().filter(func(key: String) -> bool: return not drawn.has(key))
	var extra: Array = drawn.keys().filter(func(key: String) -> bool: return not wanted.has(key))
	check(missing.is_empty() and extra.is_empty(), "At %s the lines are the exits that jump: missing %s, extra %s" % [spot["name"], missing, extra])

static func key_of(from: String, direction: String, to: String, two_way: bool) -> String:
	if two_way and int(to) < int(from):
		return "%s|%s|%s" % [to, MapPresentation.opposite(direction), from]
	return "%s|%s|%s" % [from, direction, to]

func item_of(menu: PopupMenu, label: String) -> int:
	for index: int in range(menu.item_count):
		if menu.get_item_text(index) == label:
			return menu.get_item_id(index)
	return -1

func path_switch(lines: Node, layout: MapLayout) -> void:
	check(lines.use_paths and layout.paths_drawn, "The path rules' switch is on: use_paths %s, paths_drawn %s" % [lines.use_paths, layout.paths_drawn])
	for pair: Array in [["7519", "7522"], ["8579", "8580"], ["8738", "8739"], ["8195", "8196"]]:
		var a: String = pair[0]
		var b: String = pair[1]
		check(app.catalogue.room_table.has(a) and app.catalogue.room_table.has(b), "Rooms %s and %s are in the map" % [a, b])
		check(lines_between(lines, a, b).is_empty() and jumps_between(lines, a, b).is_empty(),
			"With the paths on, no line joins %s and %s: %s" % [a, b, jumps_between(lines, a, b)])

func jumps_between(lines: Node, a: String, b: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for way: Dictionary in lines.jumps_of(a):
		if str(way["to"]) == b:
			found.append(way)
	for way: Dictionary in lines.jumps_of(b):
		if str(way["to"]) == a:
			found.append(way)
	return found

func real_map(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	check(app.catalogue != null, "The explorer loaded the map")
	if app.catalogue == null:
		return
	var layout: MapLayout = app.layout
	print("The layout holds %d local spaces" % SpaceRead.space_ids(layout).size())
	var menu: PopupMenu = app.hud.menu.popup_of("Settings/" + SettingsWindow.CAMERA)
	var item: int = -1
	for index: int in range(menu.item_count):
		if menu.get_item_text(index) == "Exit lines":
			item = menu.get_item_id(index)
	check(item >= 0 and menu.is_item_checkable(menu.get_item_index(item)), "The View menu has an Exit lines switch, with no key")
	for spot: Dictionary in HOT_SPOTS + IN_SPACES:
		var room: String = spot["room"]
		if not app.catalogue.room_table.has(room):
			check(false, "Room %s is in the map" % room)
			continue
		var before: int = app.window.exit_lines.build_count
		app.navigator.request_room(room, true)
		await settle_scene()
		var window: MapWindow = app.window
		var lines: Node = window.exit_lines
		await rebuilt(lines, before)
		check(lines.build_count > before, "At %s the lines were built for the window" % spot["name"])
		check(window.active_frame == layout.frame_of(room), "At %s the window draws the room's frame" % spot["name"])
		check_window(window, lines, spot)
		var stats: Dictionary = lines.stats()
		var heights: int = 0
		for line: Dictionary in lines.lines:
			heights += int(absf(window.center(line["from"]).y - window.center(line["to"]).y) > 0.01)
		var said: String = "%s (%s %s, %s): %d lines joining %d pairs of rooms -- %d to rooms of the window, %d towards rooms outside it, %d with an arrowhead, %d between rooms at different heights -- built in %.1f ms, %d corners" % [
			spot["name"], room, app.catalogue.room_table.name_of(room), "the world" if window.active_frame == MapLayout.WORLD else str(window.active_frame),
			stats["lines"], stats["pairs"], stats["joined"], stats["far"], stats["arrows"], heights, stats["ms"], stats["corners"]]
		var in_place: bool = window.active_frame != MapLayout.WORLD
		if spot.has("after"):
			if bool(spot.get("none", false)):
				check(int(stats["lines"]) == 0, "There are no lines at %s since the stored arrow fixes: %d" % [spot["name"], int(stats["lines"])])
			said += "; the survey: %d pairs touching the window once every space exists (%d with both ends in it), %d before" % [
				spot["after"], spot["inside"], spot["before"]]
		else:
			check(in_place, "%s is a local space's frame" % spot["name"])
		if in_place:
			check(lines.lines.is_empty(), "Inside a place no exit draws a line: %d at %s" % [lines.lines.size(), spot["name"]])
			var map_menu: PopupMenu = app.hud.menu.popup_of("Minimap/Map")
			var inside_item: int = item_of(map_menu, FarWays.MENU_LABEL)
			check(inside_item >= 0, "The Map menu has the switch %s" % FarWays.MENU_LABEL)
			for feature: Node in app.features:
				if feature is FarWays:
					(feature as FarWays).persist = false
			var built: int = lines.build_count
			map_menu.id_pressed.emit(inside_item)
			var ticked_frames: int = await rebuilt(lines, built)
			await settle_scene()
			check(lines.inside_places and lines.build_count > built, "Ticked, the lines are built again")
			check_window(window, lines, spot)
			said += "; with the lines inside places ticked %d lines" % lines.lines.size()
			built = lines.build_count
			map_menu.id_pressed.emit(inside_item)
			var unticked_frames: int = await rebuilt(lines, built)
			await settle_scene()
			check(not lines.inside_places and lines.build_count > built and lines.lines.is_empty(), "Unticked, they are gone again: %d" % lines.lines.size())
			said += " (built again %d and %d frames after the switch)" % [ticked_frames, unticked_frames]
		print(said)
	var lines: Node = app.window.exit_lines
	menu.id_pressed.emit(item)
	check(not lines.is_shown(), "The menu's switch hides the lines")
	menu.id_pressed.emit(item)
	check(lines.is_shown(), "and shows them again")
	path_switch(lines, layout)
	var started: int = Time.get_ticks_msec()
	var ways: int = 0
	var pairs: Dictionary = {}
	var two_way: int = 0
	var mazes: int = 0
	var deadly: int = 0
	for id: String in app.catalogue.room_table.ids():
		if MazeRule.of(app.catalogue).is_maze(id):
			mazes += 1
		for direction: String in app.catalogue.room_table.exits(id):
			if not ExitLines.OPPOSITE.has(direction):
				continue
			for to: String in app.catalogue.room_table.leads(id, direction):
				if to != id and MapPresentation.is_deathtrap(app.catalogue, to) and layout.frame_of(to) == layout.frame_of(id) \
						and ExitLines.jump(layout, id, direction, to):
					deadly += 1
		for way: Dictionary in lines.jumps_of(id):
			ways += 1
			var ends: Array = [id, str(way["to"])]
			ends.sort()
			pairs["%s|%s" % ends] = true
			if not bool(way["fall"]) and lines.plain_way(way["to"], MapPresentation.opposite(way["direction"]), id):
				two_way += 1
	print("Over the whole map: %d ways want a line, %d of them one of a pair both ways, joining %d pairs of rooms; %d ways into a deathtrap that jump and are no line; %d maze rooms (the survey: 353); %d ms" % [
		ways, two_way, pairs.size(), deadly, mazes, Time.get_ticks_msec() - started])
	check(mazes > 300 and mazes < 420, "The mazes come out near the survey's 353: %d" % mazes)
	app.queue_free()
	app = null
	await process_frame
