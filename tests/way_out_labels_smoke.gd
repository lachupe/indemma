# tier: fast
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const WayFixture = preload("res://tests/way_fixture.gd")

const HOLDER: String = "ExitWayOut_"
const ARROWS: String = "↑↗→↘↓↙←↖"
const SIX: Array[String] = ["north", "east", "south", "west", "up", "down"]

var failed: bool = false
var app: MapExplorer
var map: MapCatalogue

func _initialize() -> void: call_deferred("run")

func add_room(id: String, name: String, cell: Vector3i, exits: Dictionary, secret: Array[String] = [], loadflag: Array[String] = []) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		var hidden: bool = direction in secret
		built[direction] = {"flags": ["EXIT", "DOOR"] if hidden else ["EXIT"], "door_flags": ["HIDDEN"] if hidden else [],
			"door_name": "crack" if hidden else "", "outgoing": [str(exits[direction])], "fields": {}}
	map.index_room({"room_id": id, "server_id": str(700 + int(id)), "name": name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": ["INDOORS"], "loadflag": loadflag}, "exits": built})

func made_up_overlay() -> MapOverlay:
	add_room("1", "A Hidden Trail", Vector3i(0, 0, 0), {"east": "60"})
	add_room("60", "Deep Hall", Vector3i(1, 0, 0), {"west": "1", "east": "61", "up": "5", "south": "6"})
	add_room("61", "Far Hall", Vector3i(2, 0, 0), {"west": "60", "east": "3", "north": "4", "down": "70", "south": "7", "up": "80"}, ["north"])
	add_room("6", "The Deep Shaft", Vector3i(1, -1, 0), {"north": "60"}, [], ["DEATHTRAP"])
	add_room("7", "", Vector3i(2, -1, 0), {"north": "61"})
	add_room("80", "The Den", Vector3i(2, 0, 1), {"down": "61", "east": "8", "north": "9"})
	add_room("9", "The Sink", Vector3i(2, 1, 1), {})
	add_room("8", "The Moor", Vector3i(3, 0, 1), {"west": "80"})
	add_room("70", "The Pit", Vector3i(2, 0, -1), {"up": "61"})
	add_room("3", "The Far Field", Vector3i(3, 0, 0), {"west": "61"})
	add_room("4", "The Back Lane", Vector3i(2, 1, 0), {"south": "61"}, ["south"])
	add_room("5", "An Open Hill", Vector3i(1, 0, 1), {"down": "60"})
	add_room("90", "Crossing Cave", Vector3i(10, 0, 0), {"north": "91", "east": "92", "south": "93", "west": "94", "up": "95", "down": "96"})
	for side: Array in [["91", "south", 10, 1, 0], ["92", "west", 11, 0, 0], ["93", "north", 10, -1, 0], ["94", "east", 9, 0, 0],
			["95", "down", 10, 0, 1], ["96", "up", 10, 0, -1]]:
		add_room(str(side[0]), "Out " + str(side[0]), Vector3i(int(side[2]), int(side[3]), int(side[4])), {str(side[1]): "90"})
	var path: String = "user://way-out-labels-%d.json" % OS.get_process_id()
	check(AtomicFile.write_text(path, OverlayIO.layout(SpaceFixture.file({
		"cave:test": {"rooms": ["60", "61"], "front": "1 east", "origin": "hand", "display": "instance"},
		"cross:test": {"rooms": ["90"], "front": "93 north", "origin": "hand", "display": "instance"},
		"den:test": {"rooms": ["80"], "front": "8 west", "origin": "hand", "display": "instance"},
		"pit:test": {"rooms": ["70"], "front": "61 down", "origin": "hand", "display": "instance"}}))) == OK, "the overlay is written")
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, OverlayMerge.stack(path), map), "the overlay loads: " + overlay.error)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	return overlay

func turn(degrees: float) -> void:
	app.rig.yaw = deg_to_rad(degrees)
	app.rig.update_camera()
	for frame: int in range(3):
		await process_frame

func arrows_read(view: MapRoomView, wanted: String, what: String) -> void:
	for index: int in wanted.length():
		var label: SteadyLabel = exit_label(view, HOLDER + SIX[index])
		check(label != null, "the way %s is named" % SIX[index])
		if label != null:
			check_eq(label.text, "%s Out %d" % [wanted[index], 91 + index], "%s: the way %s" % [what, SIX[index]])

func check_arrows() -> void:
	var font: Font = ThemeDB.get_project_theme().default_font
	for arrow: String in ARROWS:
		check(font.has_char(arrow.unicode_at(0)), "the labels' font holds " + arrow)
	var view: MapRoomView = await go("90")
	await turn(0.0)
	arrows_read(view, "↑→↓←", "seen from the south")
	var north: SteadyLabel = exit_label(view, HOLDER + "north")
	if north == null:
		return
	var held: Array = [north.position, north.offset.x, north.horizontal_alignment]
	check(north.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT, "the name ends at a fixed place, whatever the arrow's width")
	await turn(90.0)
	arrows_read(view, "→↓←↑", "seen from the east")
	await turn(180.0)
	arrows_read(view, "↓←↑→", "seen from the north")
	check_eq([north.position, north.offset.x, north.horizontal_alignment], held, "and the name has not moved")
	for step: Array in [[0.0, "↑"], [26.0, "↑"], [31.0, "↗"], [20.0, "↗"], [14.0, "↑"]]:
		await turn(float(step[0]))
		check_eq(north.text.left(1), str(step[1]), "turned to %.0f the north arrow holds near a boundary" % float(step[0]))
	await turn(0.0)

func drawn_arrow(view: MapRoomView, direction: String) -> SteadyLabel:
	var found: Array[Node] = view.find_children(RoomExits.WAY_ARROW + direction, "", true, false)
	return found[0] as SteadyLabel if found.size() == 1 and (found[0] as SteadyLabel).is_visible_in_tree() else null

func hang_over_wall(view: MapRoomView, direction: String, far: String) -> void:
	var row: Dictionary = WayFixture.row_between(view.id, Grid.SIDES.find(direction), far, {"kind": "none"})
	(row["faces"]["a"] as Dictionary)["far"] = far
	var way: WayObject = WayObject.make(row, "a")
	var holder := Node3D.new()
	view.add_child(holder)
	holder.add_child(way)
	way.over_wall = "made up"
	way.follow(map, null, DiscoveryPolicy.of(map))
	check_eq(way.shown, WayObject.MARKER, "%s %s: the way is drawn over a wall" % [view.id, direction])

func told(view: MapRoomView, name: String) -> Array[String]:
	var out: Array[String] = []
	for node: Node in view.find_children("*", "Label3D", true, false):
		var label := node as Label3D
		if label.text.ends_with(name) and label.is_visible_in_tree():
			out.append(label.text)
	return out

func named_once_over_wall(id: String, direction: String, far: String, wanted: Array[String]) -> void:
	var view: MapRoomView = await go(id)
	hang_over_wall(view, direction, far)
	for frame: int in range(3):
		await process_frame
	check_eq(told(view, str((map.rooms[far] as Dictionary)["name"])), wanted, "%s %s, over a wall too: one name, one arrow at most" % [id, direction])

func keeps_its_box_shrunk(named: SteadyLabel, said_at: String) -> void:
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var full: Rect2 = named.word_box(camera)
	LabelKinds.live.crowding = true
	LabelKinds.live.room_left[named.get_instance_id()] = 0.25
	named.steady()
	var shrunk: Rect2 = named.word_box(camera)
	check(shrunk.position.distance_to(full.position) < 0.5 and shrunk.size.distance_to(full.size) < 0.5,
		"%s: a name giving way is still measured where it stands whole (%s, shrunk %s)" % [said_at, full, shrunk])
	LabelKinds.live.room_left.erase(named.get_instance_id())
	named.steady()

func named_at_arrow(id: String, direction: String, name: String) -> void:
	var view: MapRoomView = await go(id)
	var said_at: String = "%s %s" % [id, direction]
	var arrow: SteadyLabel = drawn_arrow(view, direction)
	var named: SteadyLabel = exit_label(view, HOLDER + direction)
	check(arrow != null and named != null, said_at + ": the way has its one drawn arrow and its name")
	if arrow == null or named == null:
		return
	check_eq(named.text, name, said_at + ": the name brings no second arrow")
	check(named.global_position.is_equal_approx(arrow.global_position), said_at + ": the name is at the drawn arrow")
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	LabelKinds.words_changed()
	LabelKinds.declutter(camera, 1.0)
	named.steady()
	var mark: Rect2 = arrow.word_box(camera)
	var word: Rect2 = named.word_box(camera)
	check(word.position.x > mark.end.x + 2.0 and word.position.x < mark.end.x + 12.0 and absf(word.get_center().y - mark.get_center().y) < 3.0,
		"%s: the name stands right beside the arrow (%s, %s)" % [said_at, mark, word])
	check(LabelKinds.room(named) == 1.0 and LabelKinds.lift(named) == 0.0, said_at + ": and does not give way to its own arrow")
	keeps_its_box_shrunk(named, said_at)

func go(id: String) -> MapRoomView:
	app.navigator.confirm_room(id, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8):
		await process_frame
	await turn(0.0)
	return app.window.views.get(id)

func said() -> Array[String]:
	var out: Array[String] = []
	for id: String in app.window.views:
		var view: MapRoomView = app.window.views[id]
		for label: Label3D in view.exit_labels:
			if String(label.get_parent().name).begins_with(HOLDER) and label.is_visible_in_tree():
				out.append("%s %s %s" % [id, String(label.get_parent().name).trim_prefix(HOLDER), label.text])
	out.sort()
	return out

func standing(id: String, wanted: Array[String], what: String) -> void:
	await go(id)
	check_eq(said(), wanted, what)

func exit_label(view: MapRoomView, holder: String) -> SteadyLabel:
	for label: Label3D in view.exit_labels:
		if String(label.get_parent().name) == holder:
			return label as SteadyLabel
	return null

func warning_outranks(id: String, direction: String) -> void:
	var view: MapRoomView = app.window.views[id]
	var warning: SteadyLabel = exit_label(view, "ExitWarning_" + direction)
	var named: SteadyLabel = exit_label(view, HOLDER + direction)
	check(warning != null and named != null, "the deathtrap's side has its warning and its name")
	if warning == null or named == null:
		return
	LabelKinds.live.focus = named.global_position
	warning.global_position = named.global_position + Vector3(0.01, 0.0, 0.0)
	warning.steady()
	named.steady()
	LabelKinds.words_changed()
	LabelKinds.declutter(app.get_viewport().get_camera_3d(), 1.0)
	check(LabelKinds.room(warning) == 1.0 and LabelKinds.lift(warning) == 0.0 and LabelKinds.room(named) == 1.0 and LabelKinds.lift(named) > 0.0,
		"where they crowd the warning stays put and the name stacks above it (%.2f, %.2f, lift %.1f)" % [LabelKinds.room(warning),
		LabelKinds.room(named), LabelKinds.lift(named)])
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var own: Rect2 = named.word_box(camera)
	named.steady()
	check(named.offset.y > 0.0 and named.word_box(camera).position.is_equal_approx(own.position),
		"it is drawn higher, and the crowding still measures it at its own place (offset %.1f)" % named.offset.y)

func run() -> void:
	map = MapCatalogue.new()
	var overlay: MapOverlay = made_up_overlay()
	bake_made_up(map, overlay)
	check(map.layout.frame_of("60") != MapLayout.WORLD and map.layout.frame_of("1") == MapLayout.WORLD, "rooms 60 and 61 are an instance")
	check(map.layout.parent_of(map.layout.frame_of("70")) == map.layout.frame_of("61"), "and room 70 an instance inside it")
	check(map.layout.frame_of("80") != map.layout.frame_of("61") and map.layout.parent_of(map.layout.frame_of("80")) == MapLayout.WORLD,
		"and room 80 an instance beside it")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "60")
	app.body_view.place_synced(MapMatch.CONFIRMED)

	var hall: Array[String] = ["60 south ↓ The Deep Shaft", "60 up An Open Hill", "60 west ← A Hidden Trail"]
	var far: Array[String] = ["61 east → The Far Field", "61 north ↑ The Back Lane", "61 up The Den"]
	var nothing: Array[String] = []
	await standing("60", hall, "Discovery off: each way out of the room stood in names what is outside, and no other room's")
	var hall_view: MapRoomView = await go("60")
	var named: SteadyLabel = exit_label(hall_view, HOLDER + "west")
	check(named != null and named.no_depth_test, "no wall or door post cuts the name of a way out")
	warning_outranks("60", "south")
	await standing("61", far, "walked on, the next room's ways out are named and the first's are gone")
	await standing("70", ["70 up Far Hall"] as Array[String], "an instance inside another names its way out to the outer place")
	await standing("80", ["80 down Far Hall", "80 east → The Moor", "80 north The Sink"] as Array[String], "an instance beside another names its way straight into it")
	var den: MapRoomView = await go("80")
	var sink: Node = den.get_node_or_null("ExitSign_north/Marks/" + OneWayMark.NAME)
	if sink == null:
		sink = den.find_child(OneWayMark.NAME, true, false)
	check(sink != null and (sink as Node3D).is_visible_in_tree(), "the one-way north has its drawn arrow, so its name brings none")
	await named_once_over_wall("60", "west", "1", ["← A Hidden Trail"] as Array[String])
	await named_once_over_wall("80", "north", "9", ["The Sink"] as Array[String])
	await named_at_arrow("60", "up", "An Open Hill")
	await named_at_arrow("80", "down", "Far Hall")
	await check_arrows()
	await named_at_arrow("90", "up", "Out 95")
	await named_at_arrow("90", "down", "Out 96")
	await standing("1", nothing, "a room of the world names no way out")

	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	for id: String in ["1", "60", "61", "70"]:
		policy.visit(id)
	app.window.rebuild_rooms(["60", "61", "70", "80"])
	await standing("60", ["60 west ← A Hidden Trail"] as Array[String], "Discovery on: an unvisited place outside is not named")
	await standing("61", nothing, "nor is any of the far room's")
	check(drawn_arrow(await go("61"), "up") != null, "the drawn arrow stays where the name is not yet given")
	await named_once_over_wall("61", "east", "3", [] as Array[String])
	policy.visit("3")
	policy.visit("4")
	policy.visit("80")
	await standing("60", ["60 west ← A Hidden Trail"] as Array[String], "back in the first room")
	await standing("61", ["61 east → The Far Field", "61 up The Den"] as Array[String], "once visited it is named, and a secret way out not yet found is not")
	check(policy.way_unknown(map, "61", "north"), "the way north is still unknown")
	policy.learn("61", "north")
	await standing("60", ["60 west ← A Hidden Trail"] as Array[String], "away from it")
	await standing("61", far, "found, the secret way out is named")
	print("Way out labels smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
