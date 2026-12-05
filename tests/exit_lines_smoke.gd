# tier: map
extends "res://tests/test_support.gd"

# Exit lines (src/runtime/world/exit_lines.gd): MMapper's connecting lines for exits that jump across the
# map, drawn for the rooms the window holds.
#
# First a made-up map in a window of its own, headless: a street of ordinary steps, which draws
# nothing; a way five cells east with its way back, which is one line from the east side of one room
# to the west side of the other; a way with none back, which carries an arrowhead; a way out to a
# room far outside the window, which is a stub and a short line towards it ending in an arrowhead; a
# way up to a room five cells aside and its way down, one line between the two stairwells; a fall,
# with its arrowhead; a way along the ground to another level; steps, stairs and ways straight up,
# RANDOM and SPECIAL ways, a maze and two ways into a deathtrap, which draw nothing; and a way that stops being a line once the
# room it leads to is made a local space and the way a crossing, since the lines are worked out from
# the layout each time. Then the Map menu's switch, the fading with the camera, the rule that keeps a
# line to the floor of the body's room, and that the lines are built again only when the window's
# rooms change.
#
#   ./run.sh --headless --script tests/exit_lines_smoke.gd
#   ./run.sh --headless --script tests/exit_lines_smoke.gd -- --map=/path/to/arda.xml
#
# With a map the explorer is stood in five of the map survey's hot spots of 2026-09-25 -- Bree-land's
# farms, the Mirkwood edge, the Carrock, the Lorien flets and Fornost -- and every line there is
# checked against the exits of the window's rooms worked out afresh, with both its ends where their
# rooms are drawn, and counted beside what the survey counted. The survey counted with every
# candidate space in place, which the layout may not have yet, so the counts are printed rather than
# required to match. Two windows inside local spaces, Bree and Elostirion, are checked the same way
# in their own frames. Then the ways over the whole map that want a line are counted, and the maze
# rooms beside the survey's 353.

const SpaceFixture = preload("res://tests/space_fixture.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")
const MapSource = preload("res://tests/map_source.gd")

## Five of the survey's hot spots, each by the room the window stands round, with what the survey
## counted in that window: the lines left once every candidate space exists, touching the window and
## with both ends in it, and the pairs of rooms MMapper joins there before any space exists.
const HOT_SPOTS: Array[Dictionary] = [
	# No line left here since the stored arrow fixes (6d314e630, arrows-apply): A053 squashed 119653 beside 116818 two
	# cells north of the window's room, A052 116937 beside 116924, and their jumps went (FIX.163); `none` asks for none.
	{"name": "Bree-land, the farms on the Road to Fornost", "room": "117418", "after": 9, "inside": 4, "before": 16, "none": true},
	{"name": "the Mirkwood edge on the Old Forest Road", "room": "112272", "after": 17, "inside": 7, "before": 44},
	{"name": "the Carrock", "room": "9601", "after": 12, "inside": 0, "before": 19},
	{"name": "the Lorien flets", "room": "21880", "after": 18, "inside": 1, "before": 24},
	{"name": "Fornost", "room": "102573", "after": 10, "inside": 8, "before": 14},
]
## Two windows inside local spaces, where the lines are drawn in the space's own frame: the town of
## Bree from inside its east gate, and Elostirion, whose storeys the local layout stacks.
const IN_SPACES: Array[Dictionary] = [
	{"name": "inside Bree", "room": "117064"},
	{"name": "inside Elostirion", "room": "1494"},
]

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, exits: Dictionary = {}, flags: Dictionary = {},
		name: String = "", loadflag: Array = []) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var way_flags: Array = ["EXIT"]
		way_flags.append_array(flags.get(direction, []))
		built[direction] = {"flags": way_flags, "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": name if not name.is_empty() else "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["FIELD"], "loadflag": loadflag}, "exits": built})

## The made-up map, round the street's first room at (0, 0).
func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	# A street of ordinary steps, each way back, with a step up onto a room beside it, a stair up to
	# the next level a cell aside, a way straight up and a way north to a room on the next level.
	add_room(map, "1", Vector3i(0, 0, 0), {"east": "2"})
	add_room(map, "2", Vector3i(1, 0, 0), {"west": "1", "east": "3", "up": "26"})
	add_room(map, "3", Vector3i(2, 0, 0), {"west": "2", "east": "4", "up": "27"})
	add_room(map, "4", Vector3i(3, 0, 0), {"west": "3", "east": "5", "up": "28"})
	add_room(map, "5", Vector3i(4, 0, 0), {"west": "4", "north": "29"})
	add_room(map, "26", Vector3i(3, 2, 0), {"down": "2"})
	add_room(map, "27", Vector3i(3, 1, 1), {"down": "3"})
	add_room(map, "28", Vector3i(3, 0, 1), {"down": "4"})
	add_room(map, "29", Vector3i(4, 1, 1), {"south": "5"})
	# Five cells east and back; north to a room with no way back.
	add_room(map, "10", Vector3i(0, 3, 0), {"east": "11"})
	add_room(map, "11", Vector3i(5, 3, 0), {"west": "10"})
	add_room(map, "12", Vector3i(-3, 3, 0), {"north": "13"})
	add_room(map, "13", Vector3i(-3, 7, 0), {})
	# South to a room far outside the window, and back.
	add_room(map, "14", Vector3i(2, -3, 0), {"south": "15"})
	add_room(map, "15", Vector3i(2, -30, 0), {"north": "14"})
	# West to a room far away, and back: a local space's, once the space is applied.
	add_room(map, "16", Vector3i(-5, -2, 0), {"west": "17"})
	add_room(map, "17", Vector3i(-40, -2, 0), {"east": "16"})
	# A RANDOM way and a SPECIAL one.
	add_room(map, "18", Vector3i(6, 2, 0), {"east": "19"}, {"east": ["RANDOM"]})
	add_room(map, "19", Vector3i(6, 6, 0), {})
	add_room(map, "20", Vector3i(6, -2, 0), {"east": "21"}, {"east": ["SPECIAL"]})
	add_room(map, "21", Vector3i(6, -6, 0), {})
	# A fall down to a room six cells aside, which has no way back up.
	add_room(map, "22", Vector3i(-6, 4, 0), {"down": "23"}, {"down": ["FALL"]})
	add_room(map, "23", Vector3i(0, 5, 0), {})
	# Up to a room five cells south, and down again.
	add_room(map, "24", Vector3i(7, 5, 0), {"up": "25"})
	add_room(map, "25", Vector3i(7, 0, 0), {"down": "24"})
	# A maze, by its name.
	add_room(map, "30", Vector3i(-7, -6, 0), {"east": "31"}, {}, "A Twisty Maze")
	add_room(map, "31", Vector3i(-3, -6, 0), {"west": "30"}, {}, "A Twisty Maze")
	# Two rooms side by side whose ways north lead to one deathtrap three cells east, as 6572 and 6573 to the Canyon
	# 6587 (MAPEDIT.110): no line, the death post says it.
	add_room(map, "32", Vector3i(-7, 8, 0), {"north": "34", "east": "33"})
	add_room(map, "33", Vector3i(-6, 8, 0), {"north": "34", "west": "32"})
	add_room(map, "34", Vector3i(-4, 8, 0), {}, {}, "Canyon", ["DEATHTRAP"])
	RoomFactFixture.bake(map, MapOverlay.new())
	return map

func run() -> void:
	check_helpers()
	await synthetic()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await real_map(map_path)
	print("Exit lines smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## The camera's fade and the rule that keeps a line to a floor, on their own.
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
	# A line two units up crossing a room's square keeps to its floor inside, and meets it at the edges.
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

func lines_of(lines: Node, from: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for line: Dictionary in lines.lines:
		if line["from"] == from:
			found.append(line)
	return found

## The lines between two rooms, either way.
func lines_between(lines: Node, a: String, b: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for line: Dictionary in lines.lines:
		if (line["from"] == a and line["to"] == b) or (line["from"] == b and line["to"] == a):
			found.append(line)
	return found

## Waits a while of real time, for what eases with the frame's time rather than its count.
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
	# The street, its steps up, its stair and its way straight up: nothing.
	for id: String in ["1", "2", "3", "4", "26"]:
		check(lines_of(lines, id).is_empty(), "Room %s's ways lead where the window shows them: no line" % id)
	# Five cells east and back: one line, from the east side to the west side.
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
	# North to a room with no way back: an arrowhead into its south side.
	var one_way: Array[Dictionary] = lines_of(lines, "12")
	check(one_way.size() == 1, "A way with none back is a line")
	if one_way.size() == 1:
		var points: PackedVector3Array = one_way[0]["points"]
		check(bool(one_way[0]["arrow"]) and not bool(one_way[0]["two_way"]) and one_way[0]["arrival"] == "south",
			"with an arrowhead, arriving by the side opposite: %s" % [one_way[0]])
		check(points[0].is_equal_approx(window.center("12") + Vector3(0, 0, -half) + lift)
			and points[points.size() - 1].is_equal_approx(window.center("13") + Vector3(0, 0, half) + lift),
			"from the north side to the south side: %s" % [points])
	# South to a room far outside the window: a stub and a short line on towards it.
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
	# Up to a room five cells aside and down again: one line between the stairwells.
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
	# A fall to a room with no way back up: an arrowhead into the room's middle.
	var fall: Array[Dictionary] = lines_of(lines, "22")
	check(fall.size() == 1 and bool(fall[0]["fall"]) and bool(fall[0]["arrow"]) and fall[0]["arrival"] == "",
		"A fall is a line with an arrowhead into the middle of the room below: %s" % [fall])
	if fall.size() == 1:
		var points: PackedVector3Array = fall[0]["points"]
		check(points[points.size() - 1].is_equal_approx(window.center("23") + lift), "ending in its middle: %s" % [points])
	# North to a room on the next level: a stub out of the north side, and on north.
	var climb: Array[Dictionary] = lines_of(lines, "5")
	check(climb.size() == 1 and not bool(climb[0]["joined"]), "A way along the ground to another level is a line towards it")
	if climb.size() == 1:
		var points: PackedVector3Array = climb[0]["points"]
		check(points[2].is_equal_approx(window.center("5") + Vector3(0, 0, -stub - ExitLines.FAR_REACH) + lift),
			"straight on out of the side it leaves by, the room being over the next cell: %s" % [points])
	# RANDOM, SPECIAL and the maze: nothing.
	for id: String in ["18", "20", "30", "31"]:
		check(lines_of(lines, id).is_empty(), "Room %s's way is RANDOM, SPECIAL or a maze's: no line" % id)
	check(map.maze.is_maze("30") and map.maze.is_maze("31") and not map.maze.is_maze("10"), "The maze is known by its name")
	# Into a deathtrap: no line, and the way says death at the room's side (MAPEDIT.110).
	for id: String in ["32", "33"]:
		check(lines_of(lines, id).is_empty() and lines.jumps_of(id).is_empty(), "Room %s's way north is into a deathtrap: no line" % id)
		check(ExitSigns.warning(map, id, "north") == "DEATH", "and its way north warns of death")
		var view: MapRoomView = window.view_of(id)
		var post: Node = view.get_node_or_null("ExitWarning_north/" + RoomExits.POST_NAME) if view != null else null
		check(post != null, "Room %s's way north has its death post" % id)
	check(lines.lines.size() == 7, "Seven lines in all: %d, %s" % [lines.lines.size(), lines.stats()])
	print("The made-up map: %s" % [lines.stats()])
	# The mesh: six corners for every run of every line, and six for every arrowhead, its dark edge and
	# its ochre.
	var corners: int = 0
	for line: Dictionary in lines.lines:
		var points: PackedVector3Array = line["points"]
		for index: int in range(1, points.size()):
			corners += 6 if points[index].distance_to(points[index - 1]) >= 0.001 else 0
		corners += 6 if bool(line["arrow"]) else 0
	check(int(lines.stats()["corners"]) == corners, "Every line is in the one mesh: %d corners of %d" % [lines.stats()["corners"], corners])
	check(lines.mesh_instance.mesh.get_surface_count() == 1 and lines.mesh_instance.visible, "and it is shown")
	# Nothing of any line stands in the body's room above its floor.
	var body: Vector3 = window.center(window.current)
	for line: Dictionary in lines.lines:
		for point: Vector3 in line["points"]:
			if absf(point.x - body.x) <= half and absf(point.z - body.z) <= half:
				check(absf(point.y - body.y - ExitLines.LIFT) < 0.01, "A line keeps to the floor of the body's room: %s" % [point])

	# Built again only when the window's rooms change.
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
	check(lines.lines.size() == 7, "The same lines round the next room: %d" % lines.lines.size())

	# The Map menu's switch hides them and shows them again.
	lines.set_shown(false)
	await frames(2)
	check(not lines.mesh_instance.visible and not lines.lines.is_empty(), "Unticked, the lines are hidden, and kept")
	lines.toggle()
	await wait(1.0)
	check(lines.is_shown() and lines.mesh_instance.visible and lines.strength > 0.98, "Ticked again, they are shown")

	# The camera: pulled far back they fade out, and back at room framing they return.
	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.camera.current = true
	rig.camera.size = ExitLines.FADE_FAR * 2.0
	await wait(1.0)
	check(lines.strength < 0.02 and not lines.mesh_instance.visible, "From far out they are gone: %.3f" % lines.strength)
	rig.camera.size = 21.0
	await wait(1.0)
	check(lines.strength > 0.98 and lines.mesh_instance.visible, "At room framing they are back: %.3f" % lines.strength)
	# Nor in the whole-map view, where the window's rooms are not drawn in detail.
	window.set_details_shown(false)
	await wait(1.0)
	check(not lines.mesh_instance.visible, "In the whole-map view they are not drawn")
	window.set_details_shown(true)
	await wait(1.0)
	check(lines.mesh_instance.visible, "and back in the nearer views they are")
	rig.queue_free()

	# The room far west made a local space: the way into it is the space's door now, and no line. The
	# lines follow the layout as it is, not a list made before.
	check(lines_of(lines, "16").size() == 1, "Before the space, the way west is a line")
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"closet": {"rooms": ["17"], "front": "16 west", "origin": "hand"}}))
	check(map.layout.space_of("17") == &"closet" and RectIndex.main_door(map.layout, "16", "17"), "The way west is the closet's door now")
	window.reload_visuals()
	# Under load the rebuild can take more than a few frames (the land of 2026-10-04 at load 12-13 counted a stale 7th
	# line): wait for the lines to settle, up to a second's worth of frames, before counting them.
	for _i: int in 60:
		await frames(1)
		if lines_of(lines, "16").is_empty() and lines.lines.size() <= 6:
			break
	check(lines_of(lines, "16").is_empty(), "and draws no line: %s" % [lines_of(lines, "16")])
	check(lines.lines.size() == 6, "The other lines stay: %d %s" % [lines.lines.size(), lines.lines.map(func(l: Dictionary) -> String: return "%s|%s|%s" % [l.get("from"), l.get("dir", ""), l.get("to")])])
	window.queue_free()
	await process_frame

# --- The real map --------------------------------------------------------------------------------

func settle_scene() -> void:
	check(await await_frames_until(func() -> bool: return app.window.drawn_whole()), "The window is drawn whole")
	await frames(3)

## Waits, by the clock, for the lines to be built again after a switch, and says how many frames that took. The switch
## reaches the lines a frame later (FarWays.follow()), and ExitLines then works out its rooms' ways in slices of
## PREPARE_BUDGET (1.5 ms by the clock) a frame: settle_scene()'s three frames were enough on an idle machine and too few in
## a suite run (2026-10-02, twice: "Ticked, the lines are built again", "Unticked, they are gone again: 11"), the window
## having nothing left to build that settle_scene() could wait for. The checks after it still say that they were built.
func rebuilt(lines: Node, built: int) -> int:
	var waited: int = 0
	var limit: int = Time.get_ticks_msec() + 20000
	while lines.build_count <= built and Time.get_ticks_msec() < limit:
		await process_frame
		waited += 1
	return waited

## Whether a way is a jump, worked out here from the cells without asking ExitLines.
## Whether a room is a rectangle other than its cell: sized, or centred off its cell's middle.
static func off_grid(layout: MapLayout, id: String) -> bool:
	var cell: Vector3i = layout.cell_of(id)
	return not layout.dims_of(id).is_equal_approx(Vector2.ONE) or not layout.centre_of(id).is_equal_approx(Vector2(cell.x, cell.y))

static func leaps(layout: MapLayout, from: String, direction: String, to: String) -> bool:
	var offset: Vector3i = layout.cell_of(to) - layout.cell_of(from)
	var side: int = Grid.SIDES.find(direction)
	# A room of a miniature is a rectangle of the world, not a cell (MapLayout.realise(), R3): beside or walked. So is a
	# room a hand sized or put between cells (half and quarter cells, TODO 2.1b's squeezes): its cell is only where its
	# middle falls, and two quarters of one cell stand beside each other.
	if side >= 0 and (layout.realised(from) or layout.realised(to) or off_grid(layout, from) or off_grid(layout, to)):
		return not RectIndex.adjacent(layout, from, to, side)
	# A room hand data has grown over several cells (2.1b's long streets at Fornost) is beside whatever its rectangle
	# touches across that side (MapLayout.beside()), not only the room one cell over.
	if side >= 0:
		return offset != Grid.OFFSETS[side] and not to in layout.beside(from, side)
	var rise: int = 1 if direction == "up" else -1
	var aside: int = maxi(absi(offset.x), absi(offset.y))
	return not ((offset.z == rise and aside <= 1) or (offset.z == 0 and aside <= ExitLines.STEP_REACH))

## The lines the window's rooms want, worked out afresh: "from|direction|to" for a way with none
## back, and the lower room's end first for a way both ways.
static func expected(window: MapWindow, lines: Node) -> Dictionary:
	var catalogue: MapCatalogue = window.catalogue
	var layout: MapLayout = catalogue.layout
	var found: Dictionary = {}
	for id: String in window.desired:
		for direction: String in catalogue.rooms[id]["exits"]:
			if not direction in ["north", "east", "south", "west", "up", "down"]:
				continue
			var flags: Array = catalogue.rooms[id]["exits"][direction]["flags"]
			if "RANDOM" in flags or "SPECIAL" in flags:
				continue
			for to: String in ExitRule.of_room(catalogue.rooms, id, direction):
				if to == id or layout.frame_of(to) != layout.frame_of(id) or not leaps(layout, id, direction, to):
					continue
				# Inside a place no exit is a line since 2026-10-02 (a stair or a doorway and its words, FarWays),
				# unless Map > Exit lines inside places is ticked.
				if not lines.inside_places and ExitLines.inside_place(layout, id, to):
					continue
				if catalogue.maze.is_maze(id) or catalogue.maze.is_maze(to):
					continue
				# A way the layout draws as a trodden path is no line with use_paths (on since the path rules' switch,
				# 2026-10-03).
				if lines.use_paths and direction in Grid.SIDES:
					var path: PathRecord = layout.path_of(id, direction)
					if path != null and (path.to == to or path.from == to):
						continue
				var back: String = MapPresentation.opposite(direction)
				var back_flags: Array = (catalogue.rooms[to]["exits"].get(back, {}) as Dictionary).get("flags", [])
				var two_way: bool = not "FALL" in flags and id in ExitRule.of_room(catalogue.rooms, to, back) \
					and not ("FALL" in back_flags or "RANDOM" in back_flags or "SPECIAL" in back_flags)
				found[key_of(id, direction, to, two_way)] = true
	return found

## Every line of the window checked against the exits of its rooms worked out afresh, and where each
## starts and ends against where its rooms are drawn.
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
		# Where it starts: the middle of the side it leaves by, or its stairwell inside the room.
		var start: Vector3 = points[0]
		var middle: Vector3 = window.center(line["from"])
		var side: int = Grid.SIDES.find(line["direction"])
		if side >= 0 and line["from"] != window.current:
			# Its side's middle on its rectangle: a room of a miniature is smaller than a cell (R3).
			var reach: float = (layout.dims_of(line["from"]).x if side % 2 == 0 else layout.dims_of(line["from"]).y) * half
			var at: Vector3 = middle + ExitLines.NORMALS[side] * reach + lift
			check(start.is_equal_approx(at), "%s starts at the middle of its side: %s, not %s" % [key, start, at])
		elif side < 0:
			check(absf(start.x - middle.x) <= half and absf(start.z - middle.z) <= half and absf(start.y - middle.y - ExitLines.LIFT) < 0.01,
				"%s starts at its stairwell, on its room's floor: %s, the room at %s" % [key, start, middle])
		# Where a line to a room of the window ends: the middle of the side it arrives by, the stairwell
		# of the way back, or the room's middle; at that room's own height, raised or not.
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

## The path rules' switch (docs/current/ground-and-ways.md, "Trodden paths", 8; on since 2026-10-03): the ways the layout draws as trodden
## paths draw no line, among them four of the design's five pairs.
func path_switch(lines: Node, layout: MapLayout) -> void:
	check(lines.use_paths and layout.paths_drawn, "The path rules' switch is on: use_paths %s, paths_drawn %s" % [lines.use_paths, layout.paths_drawn])
	# The fifth, 8309 - 8415, is a line again since MAPEDIT.36's first pass (437af8348) moved 8309 two cells north and
	# 8415 one: four cells apart across the crevice, past a W course's MOST_FREE (the edit's census lists it as a new
	# arrow); MAPEDIT.75 has the crevice still open.
	for pair: Array in [["7519", "7522"], ["8579", "8580"], ["8738", "8739"], ["8195", "8196"]]:
		var a: String = pair[0]
		var b: String = pair[1]
		check(app.catalogue.rooms.has(a) and app.catalogue.rooms.has(b), "Rooms %s and %s are in the map" % [a, b])
		check(lines_between(lines, a, b).is_empty() and jumps_between(lines, a, b).is_empty(),
			"With the paths on, no line joins %s and %s: %s" % [a, b, jumps_between(lines, a, b)])

## The ways of `a` to `b` and of `b` to `a` that want a line (ExitLines.jumps_of()).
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
	print("The layout holds %d local spaces" % SpaceNesting.space_ids(layout).size())
	# The Settings window's Interface row (FEAT.59; the View menu's item until then), with no key.
	var menu: PopupMenu = app.hud.menu.popup_of("Settings/Interface")
	var item: int = -1
	for index: int in range(menu.item_count):
		if menu.get_item_text(index) == "Exit lines":
			item = menu.get_item_id(index)
	check(item >= 0 and menu.is_item_checkable(menu.get_item_index(item)), "The View menu has an Exit lines switch, with no key")
	for spot: Dictionary in HOT_SPOTS + IN_SPACES:
		var room: String = spot["room"]
		if not app.catalogue.rooms.has(room):
			check(false, "Room %s is in the map" % room)
			continue
		var before: int = app.window.exit_lines.build_count
		app.navigator.request_room(room, true)
		await settle_scene()
		var window: MapWindow = app.window
		var lines: Node = window.exit_lines
		check(lines.build_count > before, "At %s the lines were built for the window" % spot["name"])
		# The room's own frame, or for a room of an open space -- the foot of the Carrock under its top, a
		# perch -- the frame round it, walked in place.
		check(window.active_frame == layout.frame_of(room), "At %s the window draws the room's frame" % spot["name"])
		check_window(window, lines, spot)
		var stats: Dictionary = lines.stats()
		var heights: int = 0
		for line: Dictionary in lines.lines:
			heights += int(absf(window.center(line["from"]).y - window.center(line["to"]).y) > 0.01)
		var said: String = "%s (%s %s, %s): %d lines joining %d pairs of rooms -- %d to rooms of the window, %d towards rooms outside it, %d with an arrowhead, %d between rooms at different heights -- built in %.1f ms, %d corners" % [
			spot["name"], room, app.catalogue.rooms[room]["name"], "the world" if window.active_frame == MapLayout.WORLD else str(window.active_frame),
			stats["lines"], stats["pairs"], stats["joined"], stats["far"], stats["arrows"], heights, stats["ms"], stats["corners"]]
		var in_place: bool = window.active_frame != MapLayout.WORLD
		if spot.has("after"):
			# Fornost is a place of its own since the spaces were laid: its lines are the setting's.
			if bool(spot.get("none", false)):
				check(int(stats["lines"]) == 0, "There are no lines at %s since the stored arrow fixes: %d" % [spot["name"], int(stats["lines"])])
			said += "; the survey: %d pairs touching the window once every space exists (%d with both ends in it), %d before" % [
				spot["after"], spot["inside"], spot["before"]]
		else:
			check(in_place, "%s is a local space's frame" % spot["name"])
		if in_place:
			# Inside a place no exit draws a line; with Map > Exit lines inside places ticked they all do, as they
			# did until 2026-10-02, and unticked again they are gone: read live, through the menu's own row.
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
	# The switch, through the menu itself.
	var lines: Node = app.window.exit_lines
	menu.id_pressed.emit(item)
	check(not lines.is_shown(), "The menu's switch hides the lines")
	menu.id_pressed.emit(item)
	check(lines.is_shown(), "and shows them again")
	path_switch(lines, layout)
	# Every way of the map that wants a line under the layout as it stands, and the mazes.
	var started: int = Time.get_ticks_msec()
	var ways: int = 0
	var pairs: Dictionary = {}
	var two_way: int = 0
	var mazes: int = 0
	# The ways into a deathtrap across the map that would jump and are no line since MAPEDIT.110.
	var deadly: int = 0
	for id: String in app.catalogue.rooms:
		if app.catalogue.maze.is_maze(id):
			mazes += 1
		for direction: String in app.catalogue.rooms[id]["exits"]:
			if not ExitLines.OPPOSITE.has(direction):
				continue
			for to: String in ExitRule.of_room(app.catalogue.rooms, id, direction):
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
