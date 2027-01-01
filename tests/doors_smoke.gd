# tier: fast
extends "res://tests/test_support.gd"

# Doors: that the game hangs a door's leaf, shut, and swings it, and that
# a door is named in the room panel and in the world whenever the map names it on either side, a secret
# one with a ◇ before its name; a secret door named on neither side has no words over it. The walls, arches, mouths and
# lintels round a door are the bake's (SideDraw, FEAT.67): this made-up map has no bake, so how a leaf fits them is not
# measured here (the checks that measured the game's own wall builders went with them, 2026-11-11).
#
#   ./run.sh --headless --script tests/doors_smoke.gd

const WayFixture = preload("res://tests/way_fixture.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String) -> void:
	map.index_room({"room_id": id, "server_id": str(500 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func door(map: MapCatalogue, id: String, direction: String, target: String, name: String, hidden: bool) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"] if hidden else [],
		"door_name": name, "outgoing": [target]})

## A piece's bounds in the frame of the side it stands on: +Z out of the room, X along the side.
func side_bounds(view: MapRoomView, side: int, node: MeshInstance3D, local: Transform3D) -> AABB:
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), view.normals[side] * Grid.SIZE / 2.0)
	return turn.affine_inverse() * local * node.mesh.get_aabb()

func run() -> void:
	var wording: String = check_wording()
	var map := MapCatalogue.new()
	BakedFixture.bake_input(map)
	var overlay := MapOverlay.new()
	var pairs: Dictionary = {"natural": ["10", "11", "CAVERN"], "worked": ["20", "21", "INDOORS"], "field": ["30", "31", "FIELD"]}
	var row: int = 0
	for family: String in pairs:
		var pair: Array = pairs[family]
		add_room(map, pair[0], Vector3i(0, row, 0), pair[2])
		add_room(map, pair[1], Vector3i(1, row, 0), pair[2])
		row += 1
	for at: int in [0, 1]: add_room(map, str(22 + at), Vector3i(3 + at, 1, 0), "INDOORS")
	door(map, "22", "east", "23", "", false); door(map, "23", "west", "22", "", false)
	pairs.erase("worked"); pairs["plain"] = ["22", "23", "INDOORS"]
	door(map, "10", "east", "11", "", true)
	door(map, "11", "west", "10", "boulder", true)
	door(map, "20", "east", "21", "", true)
	door(map, "21", "west", "20", "", true)
	door(map, "30", "east", "31", "gate", false)
	door(map, "31", "west", "30", "gate", false)
	add_room(map, "32", Vector3i(0, 2, 1), "FIELD")
	door(map, "30", "up", "32", "trapdoor", false)
	door(map, "32", "down", "30", "trapdoor", false)
	add_room(map, "40", Vector3i(0, 3, 0), "CAVERN")
	add_room(map, "41", Vector3i(1, 3, 0), "FIELD")
	map.room_table.set_exit("40", "east", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["41"]})
	map.room_table.set_exit("41", "west", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["40"]})
	add_room(map, "50", Vector3i(0, 4, 0), "CAVERN")
	add_room(map, "51", Vector3i(1, 4, 0), "FIELD")
	door(map, "50", "east", "51", "", false)
	door(map, "51", "west", "50", "", false)
	add_room(map, "60", Vector3i(0, 5, 0), "FIELD")
	add_room(map, "61", Vector3i(1, 5, 0), "FIELD")
	door(map, "60", "east", "61", "bushes", true)
	door(map, "61", "west", "60", "bushes", true)
	add_room(map, "70", Vector3i(0, 6, 0), "FIELD")
	add_room(map, "71", Vector3i(4, 6, 0), "FIELD")
	add_room(map, "72", Vector3i(0, 6, 1), "FIELD")
	door(map, "70", "east", "71", "gate", false)
	door(map, "71", "west", "70", "gate", false)
	map.room_table.set_exit("70", "up", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["72"]})
	map.room_table.set_exit("72", "down", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["70"]})
	overlay.set_room_entry("70", {"place": {"exit:up": {"at": [6.0, 0.0], "facing": 0.0}}})
	add_named_doors(map)
	add_flagged_doors(map)
	check(MapPresentation.door_family("hedge") == "growth" and MapPresentation.door_family("tangledroots") == "growth"
		and MapPresentation.door_family("boulder") == "rock" and MapPresentation.door_family("crack") == "rock"
		and MapPresentation.door_family("trapdoor").is_empty() and MapPresentation.door_family("").is_empty(),
		"A door is growth, rock or built by its name")
	check(MapPresentation.boundary(map, BakedFixture.baking(overlay), "60", 2)["kind"] == "hedge", "and a door of growth between fields stands in hedge, not in a wall")
	check(MapPresentation.door_name(map, "10", "east") == "boulder", "A door unnamed on this side takes the far side's name")
	check(str(MapPresentation.door_entry(map, "10", 2).get("door_name", "")) == "boulder", "and so does the entry the room builds from")
	check(str(map.room_table.exit_of("10", "east")["door_name"]).is_empty(), "without writing the name into the catalogue")
	check(MapPresentation.door_name(map, "20", "east").is_empty(), "A door named on neither side has no name")

	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout and edges are baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	for id: String in map.room_table.ids():
		for direction: String in map.room_table.exits(id):
			if "HIDDEN" in map.room_table.exit_of(id, direction).get("door_flags", []):
				DiscoveryPolicy.of(map).learn(id, direction)
	WayRecords.sides(map)["70:east|71:west"]["faces"]["a"]["window"]["at"] = [2.0, -3.0]
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	app.hud.menu.registry.set_developer(true)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "20")
	app.body_view.place_synced(MapMatch.CONFIRMED)
	app.navigator.confirm_room("20", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(30): await process_frame
	var fits: PackedStringArray = []
	var gate_leaves: int = 0
	for id: String in [pairs["field"][0], pairs["field"][1]]:
		var copy: Array = app.window.shown_copy(id, 2 if id == pairs["field"][0] else 0)
		var field: MapRoomView = copy[0]
		var field_side: int = copy[1]
		check(field.boundary_styles[field_side] == "fence" and field.wall_groups[field_side].get_node_or_null("DoorArch") == null,
			"A gate between two fields is a timber gate in a fence, not an arch in worked stone, in %s" % id)
		gate_leaves += way_leaf_pieces(field, Grid.SIDES[field_side])
	check(gate_leaves > 0, "and WayObject hangs its leaf, one to the way: %d pieces" % gate_leaves)
	fits.append("field: a gate in a fence")
	var view: MapRoomView = app.window.views["20"]
	fits.append(check_box_doorway(view))
	fits.append(check_box_pair(view))
	check_box_fittings(view)
	if NatureKit.available():
		var bushes: MapRoomView = app.window.views.get("60")
		var posts: int = 0
		var clump: Array[MeshInstance3D] = []
		for way: WayObject in (WayObject.of_view(bushes) if bushes != null else ([] as Array[WayObject])):
			clump.append_array(WayFixture.pieces(way))
		for piece: MeshInstance3D in clump:
			posts += 0 if piece.name.begins_with("LeafPiece") or piece.has_meta("made") else 1
		check(posts == 0 and clump.any(func(one: MeshInstance3D) -> bool: return str(one.get_meta("made", "")).begins_with("growth")),
			"Its leaf is a clump of the hedge, with no posts or lintel of timber: %d pieces, %d not leaf" % [clump.size(), posts])

	check(label_text(app.window.views["10"], 2) == "◇ boulder" and label_text(app.window.views["11"], 0) == "◇ boulder"
		and label_text(app.window.views["20"], 2).is_empty(),
		"A named secret door is labelled ◇ and its name from both sides, an unnamed one not at all: %s" % [[label_text(app.window.views["10"], 2),
			label_text(app.window.views["11"], 0), label_text(app.window.views["20"], 2)]])
	var secret: Array = app.window.shown_copy("10", 2)
	var plain: Array = app.window.shown_copy("20", 2)
	check(way_leaf_pieces(secret[0], Grid.SIDES[secret[1]]) + way_leaf_pieces(app.window.views["11"], "west") > 0 \
		and way_leaf_pieces(plain[0], Grid.SIDES[plain[1]]) + way_leaf_pieces(app.window.views["21"], "west") > 0,
		"but it keeps its leaf in its doorway")
	var marked: Array = box_colours(view)
	check(marked == [Color(0.32, 0.23, 0.14)], "and a box doorway, a secret's too, its timber leaf, never a grey slab (FIX.430): %s" % [marked])
	check(label_text(app.window.views["30"], 2) == "gate", "An ordinary named door is labelled with its name alone")
	app.navigator.confirm_room("10", true)
	var panel: String = app.hud.info.exits_text()
	check("[east]" in panel.get_slice("\n", 0) and "e: boulder" in panel, "With no session a secret door is shut: [east] on the exits line, named under it: " + panel)
	app.navigator.confirm_room("20", true)
	panel = app.hud.info.exits_text()
	check("[east]" in panel.get_slice("\n", 0) and "e: door" in panel, "and an unnamed one too, named \"door\": " + panel)
	var walk_out: String = await check_walk_out()
	var live: String = await check_live_doors()
	var named: String = await check_named_doors(map, overlay)
	var flagged: String = await check_flagged_doors(map, overlay)
	var gaps: String = await check_door_gaps()
	print(("PASS: doors fill their openings (%s); %s; %s; %s; %s; %s; %s" % [", ".join(fits), wording, walk_out, live, named,
		flagged, gaps]) if not failed else "FAIL: doors")
	end_test(1 if failed else 0)

## FIX.13: people come in and go out where the room draws its way, not at the middle of the side. The
## gate of room 70 stands off the middle, beside its way up; the gate of room 30 in the middle.
func check_walk_out() -> String:
	app.navigator.confirm_room("70", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(10): await process_frame
	var view: MapRoomView = app.window.views.get("70")
	check(view != null and WayObject.middle_of(view, 2) != Vector3.INF, "Room 70 is built with its gate")
	if view == null or WayObject.middle_of(view, 2) == Vector3.INF:
		return "walk out: room 70 not built"
	var gate: Vector3 = view.global_transform * WayObject.middle_of(view, 2)
	var doors: Dictionary = app.walker.doors_of("70")
	var centre: Vector3 = app.window.center("70")
	var along: float = doors["east"].z - centre.z
	check(absf(doors["east"].z - gate.z) < 0.05 and absf(doors["east"].x - (centre.x + RoomOccupants.ENTRY_RADIUS)) < 0.05,
		"Leaving east walks to the gate, just inside the wall: %s, the gate at %s" % [doors["east"], gate])
	check(absf(doors["west"].z - centre.z) < 0.05 and absf(doors["west"].x - (centre.x - RoomOccupants.ENTRY_RADIUS)) < 0.05,
		"and a side with no door is left by its middle: %s" % [doors["west"]])
	app.navigator.confirm_room("30", true)
	var middle: Dictionary = app.walker.doors_of("30")
	var at: Vector3 = app.window.center("30")
	check(absf(middle["east"].z - at.z) < 0.05 and absf(middle["east"].x - (at.x + RoomOccupants.ENTRY_RADIUS)) < 0.05,
		"A gate in the middle of its side is left by the middle: %s" % [middle["east"]])
	return "walk out by the gate %.1f off the middle" % along

## The doors of the body's room follow MUME's Room.Info and Room.UpdateExits, and swing no more
## than about once a second whatever the fight sends.
func check_live_doors() -> String:
	var doors: Node = app.get_node_or_null("DoorState")
	check(doors != null, "The explorer keeps the doors' state")
	if doors == null:
		return "no door state"
	var near: MapRoomView = app.window.views["30"]
	var far_copy: Array = app.window.shown_copy("31", 0)
	var far: MapRoomView = far_copy[0]
	var far_way: String = Grid.SIDES[far_copy[1]]
	app.navigator.confirm_room("30", true)
	check(not door_open(near, "east") and not door_open(far, far_way) and not door_open(near, "up"), "Every door starts shut")
	check("[east]" in app.hud.info.exits_text() and not "e: gate" in app.hud.info.exits_text(), "and the panel writes it in square brackets: " + app.hud.info.exits_text())
	app.link.feed([["Room.Info", {"id": 530, "name": "Room 30", "exits": {
		"e": {"id": 531, "name": "gate", "flags": ["closed"]}, "u": {"id": 532, "name": "trapdoor"}}}]])
	check(not door_open(near, "east") and not door_open(far, far_way), "Room.Info's closed flag keeps a door shut")
	check(door_open(near, "up") and is_equal_approx(leaf_angle(near, "up"), RoomExits.HATCH_SWING),
		"and a door it names without the flag is open, put there at once on arrival")
	check("[east]" in app.hud.info.exits_text() and "(up)" in app.hud.info.exits_text() and not "u: trapdoor" in app.hud.info.exits_text(),
		"The panel writes a shut door in brackets and an open one in parentheses: " + app.hud.info.exits_text())
	var before: int = doors.swings
	app.link.feed([["Room.Info", {"id": 530, "name": "Room 30", "exits": {
		"e": {"id": 531, "name": "gate"}, "u": {"id": 532, "name": "trapdoor"}}}]])
	check(door_open(near, "east") and door_open(far, far_way), "Room.Info opening the gate opens it from both rooms")
	check(doors.swings == before + 1, "with one swing of DoorState's, not two")
	check("(east)" in app.hud.info.exits_text(), "and the panel writes (east): " + app.hud.info.exits_text())
	await create_timer(Door.SWING_SECONDS + 0.15).timeout
	check(is_equal_approx(leaf_angle(near, "east"), WayLid.DOOR_SWING) and is_equal_approx(leaf_angle(far, far_way), WayLid.DOOR_SWING),
		"The swing ends with the leaf open: %.2f" % leaf_angle(near, "east"))
	app.window.rebuild_rooms([far.id] as Array[String])
	await process_frame
	far = app.window.shown_copy("31", 0)[0]
	near = app.window.views["30"]
	check(door_open(far, far_way) and is_equal_approx(leaf_angle(far, far_way), WayLid.DOOR_SWING),
		"A neighbour built again shows the open door at once")
	app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate", "flags": ["closed"]}}]])
	check("[east]" in app.hud.info.exits_text(), "Room.UpdateExits shutting the gate shows in the panel at once")
	await create_timer(0.6 + Door.SWING_SECONDS).timeout
	check(not door_open(near, "east") and is_zero_approx(leaf_angle(near, "east")), "and then swings shut")
	app.link.feed([["Room.UpdateExits", {"u": false}]])
	check(not door_open(near, "up"), "An exit Room.UpdateExits takes away is a door shut")
	await create_timer(1.05).timeout
	before = doors.swings
	var opened: bool = false
	for toggle: int in range(8):
		opened = not opened
		app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate", "flags": [] if opened else ["closed"]}}]])
		await create_timer(0.25).timeout
	await create_timer(1.0 + Door.SWING_SECONDS).timeout
	var burst: int = doors.swings - before
	check(burst >= 1 and burst <= 3, "Eight toggles in two seconds swing the door at most three times: %d" % burst)
	check(door_open(near, "east") == opened and is_zero_approx(leaf_angle(near, "east")), "and it comes to rest as MUME left it, shut")
	before = doors.swings
	for toggle: int in range(3):
		opened = not opened
		app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate", "flags": [] if opened else ["closed"]}}]])
		await create_timer(0.1).timeout
	await create_timer(1.0 + Door.SWING_SECONDS).timeout
	var short: int = doors.swings - before
	check(short <= 2 and door_open(near, "east") and is_equal_approx(leaf_angle(near, "east"), WayLid.DOOR_SWING),
		"Three quick ones end open, in at most two swings: %d" % short)
	app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate", "flags": ["closed"]}}]])
	await create_timer(1.05).timeout
	app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate"}}]])
	app.link.feed([["Room.Info", {"id": 520, "name": "Room 20", "exits": {"e": {"id": 521, "flags": ["closed", "hidden"]}}}]])
	check(not door_open(near, "east") and is_zero_approx(leaf_angle(near, "east")) and is_zero_approx(leaf_angle(far, far_way)),
		"settles shut at once when the body leaves the room")
	check(not doors.is_open("530", "east"), "and nothing is kept of the room left")
	check("[east]" in app.hud.info.exits_text(), "The room left is written shut again: " + app.hud.info.exits_text())
	app.link.feed([["Room.Info", {"id": 510, "name": "Room 10", "exits": {"e": {"id": 511, "name": "boulder", "flags": ["hidden"]}}}]])
	app.navigator.confirm_room("10", true)
	check("(east)" in app.hud.info.exits_text() and "e: boulder" in app.hud.info.exits_text(), "An open secret door is written, open: " + app.hud.info.exits_text())
	var secret_open: bool = door_open(app.window.views["10"], "east")
	app.session_controller.on_link_state("disconnected")
	check(not door_open(app.window.views["10"], "east") and "[east]" in app.hud.info.exits_text().get_slice("\n", 0)
		and "e: boulder" in app.hud.info.exits_text(),
		"A disconnect shuts every door again: " + app.hud.info.exits_text())
	return "live doors: shut by default, Room.Info and Room.UpdateExits open and shut them (%s), eight toggles gave %d swings, three gave %d%s" % [
		"both rooms' leaves", burst, short, "" if secret_open else " (secret leaf not built)"]

## How far a leaf stands open, or -1 for one that was not hung as a door (or is missing).
func angle_of(leaf: Node) -> float:
	var door: Door = Door.of(leaf)
	return door.angle if door != null else -1.0

## How far the leaf of the door in one direction stands open, or -1 without one.
func leaf_angle(view: MapRoomView, direction: String) -> float:
	for leaf: MeshInstance3D in WayLid.door_leaves(view, direction):
		return Door.of(leaf).angle
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			var node: Node = way.get_node_or_null(WayObject.LEAF_NODE)
			var hung: Array[MeshInstance3D] = WayObject.hung_leaves(node) if node != null else ([] as Array[MeshInstance3D])
			if not hung.is_empty():
				return Door.of(hung[0]).angle
			return WayLid.DOOR_SWING if WayObject.open_at(view, direction) else 0.0
	return -1.0

## Whether the door of `view` in `direction` stands open: a way's WayObject, else a hatch's leaves (WayLid).
func door_open(view: MapRoomView, direction: String) -> bool:
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			return WayObject.open_at(view, direction)
	return WayLid.door_open(view, direction)

## The words, without a map: the label and the panel's line.
func check_wording() -> String:
	var named: Dictionary = {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab"}
	var unnamed: Dictionary = {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": ""}
	check(MapPresentation.door_label(named) == "◇ slab", "A named secret door is labelled ◇ and its name")
	check(MapPresentation.door_label(unnamed).is_empty(), "and one named on neither side has no label")
	check(MapPresentation.door_label({"flags": ["EXIT", "DOOR"], "door_name": "gate"}) == "gate", "An ordinary door shows its name")
	check(MapPresentation.door_label({"flags": ["EXIT", "DOOR"], "door_name": ""}).is_empty(), "and no label without one")
	var entries: Array[Dictionary] = [{"direction": "north", "door": true, "door_name": "slab", "flags": PackedStringArray(["hidden"])}]
	var line: String = InfoBar.exit_line(entries)
	check(line.contains("[lb]north[rb]") and InfoBar.door_line(entries).contains("]n: slab[") and InfoBar.flag_line(entries).contains("hidden:n"),
		"The panel writes a shut secret door as [north], names it \"n: slab\" and flags it hidden:n: '%s'" % line)
	entries[0]["open"] = true
	line = InfoBar.exit_line(entries)
	check(line.contains("(north)") and not line.contains("[lb]"), "and writes an open one as (north): " + line)
	return "a named secret door reads \"◇ slab\" over it, an unnamed one nothing; shut it reads [north] with \"n: slab\" under it"

## A cave's mouth onto a field: a wall of rock across the side (its rock with a hole in it is the bake's, SideDraw).
func check_mouths(map: MapCatalogue, overlay: MapOverlay) -> String:
	for pair: Array in [["40", 2], ["41", 0], ["50", 2], ["51", 0]]:
		var edge: Dictionary = MapPresentation.boundary(map, BakedFixture.baking(overlay), pair[0], pair[1])
		check(bool(edge.get("mouth", false)) and bool(edge["opening"]), "The way between a cave and a field is the cave's mouth (%s)" % pair[0])
	check(MapPresentation.boundary(map, BakedFixture.baking(overlay), "40", 2)["kind"] == "rock", "and a mouth with no door is a wall of rock")
	return "a cave's mouth, a wall of rock (the bake lays its rock and hole)"

## A box doorway's leaf hung in a gap of the side record's size (the plain door of tests/fixtures/way_sides_rows.json: its leaf.size, the
## one home of a door's size, FIX.794): the leaf fills the gap and stands as tall as the record says, and opens into the room.
func check_box_doorway(view: MapRoomView) -> String:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/way_sides_rows.json"))
	var size: Array = doc["rows"]["1:east|2:west"]["leaf"]["size"]
	var gap: float = float(size[0])
	var tall: float = float(size[1])
	var frame := Node3D.new()
	view.add_child(frame)
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[1])), view.normals[1] * Grid.SIZE / 2.0)
	WayLooks.build_box_doorway(view, frame, turn, false, gap, tall)
	var leaf := frame.get_node_or_null(WayLooks.PIECE) as MeshInstance3D
	check(leaf != null, "The box doorway has a leaf")
	if leaf == null:
		return "box missing"
	var shut: AABB = side_bounds(view, 1, leaf, leaf.transform)
	var half: float = gap * 0.5
	check(shut.position.x >= -half - 0.01 and shut.end.x <= half + 0.01 and shut.size.x >= gap - 0.1, "The box leaf fills the record's gap: %s" % shut)
	check(absf(shut.position.y) < 0.02 and absf(shut.end.y - tall) < 0.01, "and stands as tall as the record's leaf: %s" % shut)
	WayLid.turn_leaf(view, Door.of(leaf).open_angle, leaf)
	var open: AABB = side_bounds(view, 1, leaf, leaf.transform)
	check(open.size.x < 0.13, "Only the thickness of the open plank occupies the passage")
	check(open.position.x >= -half - 0.01 and open.end.x <= half + 0.01, "Open, the box leaf keeps inside the gap: %s" % open)
	check(open.end.z <= shut.end.z + 0.05, "and swings into the room")
	view.remove_child(frame)
	frame.free()
	return "box %.2fx%.2f leaf in a gap of %.2f" % [maxf(open.size.x, open.size.z), open.size.y, gap]

func check_box_fittings(view: MapRoomView) -> void:
	for room: String in ["117248", "1"]:
		var frame := Node3D.new()
		view.add_child(frame)
		WayLooks.build_box_doorway(view, frame, Transform3D.IDENTITY, false, 1.5 + WayLooks.BOX_REBATE, 2.7, 0.1, true, "", "timber", HouseKitCrown.room_fittings(room))
		var leaf := frame.get_node_or_null(WayLooks.PIECE) as MeshInstance3D
		check(leaf != null and frame.get_child_count() == 1, "%s: one leaf hangs in the doorway" % room)
		if leaf != null:
			var laid := leaf.get_children().filter(func(piece: Node) -> bool: return piece.has_meta(WayLid.OUTSIDE_BOUNDS))
			check_eq(laid.size(), 3 if room == "117248" else 0, "%s: its own fittings lie on the leaf itself" % room)
			var boards := leaf.get_node("Planks") as MeshInstance3D
			var straps := leaf.get_node("Straps") as MeshInstance3D
			for piece: MeshInstance3D in laid:
				var bounds := piece.mesh.get_aabb()
				var board := boards.mesh.get_aabb()
				check(bounds.end.z > board.end.z and bounds.position.z > 0.0, "%s: they lie on the outer face alone: %s" % [room, bounds])
				check(bounds.position.x > board.position.x and bounds.end.x < board.end.x, "%s: within the leaf: %s" % [room, bounds])
				check(bounds.size.y < 0.1 or bounds.end.z < straps.mesh.get_aabb().end.z, "%s: a cloth lies under the straps: %s" % [room, bounds])
		view.remove_child(frame)
		frame.free()

## FIX.922, Fable's call: a board in an opening wider than DoorwayOpenings.PAIR_WIDTH (a look's 2.7 built gate) is a pair, each half the opening,
## hinged on its own jamb at the opening's room face (its depth) and meeting in the middle; both swing into the room and keep inside the gap.
func check_box_pair(view: MapRoomView) -> String:
	var gap: float = 2.7
	var tall: float = 3.41
	var depth: float = 1.12
	var frame := Node3D.new()
	view.add_child(frame)
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[1])), view.normals[1] * Grid.SIZE / 2.0)
	WayLooks.build_box_doorway(view, frame, turn, false, gap, tall, depth)
	var right := frame.get_node_or_null(WayLooks.PIECE) as MeshInstance3D
	var left := frame.get_node_or_null(WayLooks.PIECE_B) as MeshInstance3D
	check(right != null and left != null, "A board in a %.2f opening is a pair of leaves" % gap)
	if right == null or left == null:
		return "pair missing"
	var a: AABB = side_bounds(view, 1, right, right.transform)
	var b: AABB = side_bounds(view, 1, left, left.transform)
	var both: AABB = a.merge(b)
	var half: float = gap * 0.5
	check(both.position.x >= -half - 0.01 and both.end.x <= half + 0.01 and both.size.x >= gap - 0.1 and absf(a.size.x - b.size.x) < 0.01,
		"The pair fills the opening, each half of it: %s, %s" % [a, b])
	check(absf(both.end.y - tall) < 0.01, "and stands as tall as the opening: %s" % both)
	var face: float = depth * 0.5
	check(absf(a.position.z + face) < 0.05 and absf(b.position.z + face) < 0.05,
		"and hangs at the room face of the opening, %.2f in from the side: %s, %s" % [face, a, b])
	for leaf: MeshInstance3D in [right, left]:
		WayLid.turn_leaf(view, WayLid.DOOR_SWING, leaf)
	var open_a: AABB = side_bounds(view, 1, right, right.transform)
	var open_b: AABB = side_bounds(view, 1, left, left.transform)
	check(open_a.position.x >= -half - 0.01 and open_a.end.x <= half + 0.01 and open_b.position.x >= -half - 0.01 and open_b.end.x <= half + 0.01,
		"Open, both leaves keep inside the opening: %s, %s" % [open_a, open_b])
	check(open_a.end.z <= a.end.z + 0.05 and open_b.end.z <= b.end.z + 0.05, "and both swing into the room")
	check(DoorwayOpenings.leaves("plank", 1.4) == 1 and DoorwayOpenings.leaves("kit", gap) == 1, "A narrow board, and the arched leaf, stay one leaf")
	view.remove_child(frame)
	frame.free()
	return "a pair of %.2f boards in a %.2f opening" % [a.size.x, gap]

## The colours a box doorway is built in, built apart in `view` and taken down again.
func box_colours(view: MapRoomView) -> Array:
	var frame := Node3D.new()
	view.add_child(frame)
	WayLooks.build_box_doorway(view, frame, Transform3D.IDENTITY, false, 1.4, 2.4)
	var colours: Array = []
	for piece: Node in frame.get_children():
		var material: StandardMaterial3D = null
		if piece is MeshInstance3D:
			material = TypedRead.meta(piece, "opaque_material") as StandardMaterial3D
		if material != null and not colours.has(material.albedo_color):
			colours.append(material.albedo_color)
	view.remove_child(frame)
	frame.free()
	return colours

## The text of the label over a side's door, or "" when it has none (WayObject's, shown while the way is not covered).
func label_text(view: MapRoomView, side: int) -> String:
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == Grid.SIDES[side] and way.label != null and way.label.visible:
			return way.label.text
	return ""

## The first piece the ways of `view` out of `direction` draw that has the meta `key` ("made", "piece" ...), null for none.
func way_piece(view: MapRoomView, direction: String, key: String) -> MeshInstance3D:
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction:
			for piece: MeshInstance3D in WayFixture.pieces(way):
				if piece.has_meta(key):
					return piece
	return null

## How many pieces the leaves of the ways of `view` out of `direction` draw now (WayObject: the hinge face draws the leaf, so ask both rooms).
func way_leaf_pieces(view: MapRoomView, direction: String) -> int:
	var count: int = 0
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction and way.shown == WayObject.LEAF:
			count += WayFixture.pieces(way).size()
	return count

func leaves_swung_open(view: MapRoomView, direction: String) -> bool:
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == direction and way.shown == WayObject.LEAF and not WayFixture.swung_open(way):
			return false
	return true

# ---------------------------------------------------------------------------------------------------
# Doors by name (TODO 3.1): a door called wall, a tapestry, a bookcase, and ways down under a
# sarcophagus, roots and a carpet.

func add_named_doors(map: MapCatalogue) -> void:
	add_room(map, "80", Vector3i(0, 7, 0), "INDOORS")
	add_room(map, "81", Vector3i(1, 7, 0), "INDOORS")
	door(map, "80", "east", "81", "wall", true)
	door(map, "81", "west", "80", "wall", true)
	add_room(map, "90", Vector3i(0, 8, 0), "INDOORS")
	add_room(map, "91", Vector3i(1, 8, 0), "INDOORS")
	map.room_table.set_field("90", "description", ["A faded tapestry of a hunt hangs on the east wall."])
	door(map, "90", "east", "91", "tapestry", false)
	door(map, "91", "west", "90", "tapestry", false)
	add_room(map, "100", Vector3i(0, 9, 0), "INDOORS")
	add_room(map, "101", Vector3i(1, 9, 0), "INDOORS")
	door(map, "100", "east", "101", "bookcase", true)
	door(map, "101", "west", "100", "bookcase", true)
	add_room(map, "104", Vector3i(0, 9, -1), "INDOORS")
	door(map, "100", "down", "104", "sarcophagus", true)
	door(map, "104", "up", "100", "sarcophagus", true)
	add_room(map, "110", Vector3i(0, 10, 0), "FIELD")
	add_room(map, "111", Vector3i(0, 10, -1), "CAVERN")
	door(map, "110", "down", "111", "roots", true)
	door(map, "111", "up", "110", "roots", true)
	add_room(map, "120", Vector3i(0, 11, 0), "INDOORS")
	add_room(map, "121", Vector3i(0, 11, -1), "INDOORS")
	door(map, "120", "down", "121", "carpet", true)
	door(map, "121", "up", "120", "carpet", true)

## A node's bounds with everything under it, in the frame of the side it stands on (+Z out of the room).
func side_extent(view: MapRoomView, side: int, node: Node3D) -> AABB:
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), view.normals[side] * Grid.SIZE / 2.0)
	var into: Transform3D = turn.affine_inverse() * view.global_transform.affine_inverse()
	var found: Array[Node] = node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		found.append(node)
	var extent := AABB()
	var first: bool = true
	for child: Node in found:
		var piece := child as MeshInstance3D
		var local: AABB = into * piece.global_transform * piece.mesh.get_aabb()
		extent = local if first else extent.merge(local)
		first = false
	return extent

## Whether a side's doorway has a frame: any mesh in its DoorFrame other than a leaf, or an arch.
func framed(view: MapRoomView, side: int) -> bool:
	var frame: Node = view.wall_shells[side].get_node_or_null("DoorFrame")
	if frame != null:
		for child: Node in frame.get_children():
			if child is MeshInstance3D and not str(child.name).begins_with("LeafPiece"):
				return true
	return view.wall_groups[side].get_node_or_null("DoorArch") != null

func check_named_doors(map: MapCatalogue, overlay: MapOverlay) -> String:
	var words: Dictionary = {"wall": "wall", "panel": "wall", "plank": "wall", "brickwall": "wall", "stonewall": "rock",
		"bushwall": "growth", "stonedoor": "", "stonestair": "", "stairtop": "", "irongate": "", "tapestry": "cloth", "curtain": "cloth", "carpet": "cloth",
		"cobwebs": "cloth", "bookcase": "furniture", "shelf": "furniture", "barrel": "furniture", "sarcophagus": "furniture",
		"coffin": "furniture", "crack": "rock", "ruggedfloor": "", "trapdoor": ""}
	for name: String in words:
		check(MapPresentation.door_family(name) == words[name], "The door called %s is %s by its name: %s" % [name, words[name], MapPresentation.door_family(name)])
	check(MapPresentation.door_wall("stonewall") and MapPresentation.door_wall("slab") and not MapPresentation.door_wall("boulder"),
		"and a door of rock called a wall or a slab is a piece of a wall of rock")
	check(MapPresentation.door_faces(map, "90", 2, "tapestry") == 1 and MapPresentation.door_faces(map, "91", 0, "tapestry") == 2
		and MapPresentation.door_faces(map, "100", 2, "bookcase") == 3,
		"A tapestry hangs on the face of the room whose words speak of it, a bookcase nobody names on both")
	for id: String in ["80", "90", "100"]:
		check(MapPresentation.boundary(map, BakedFixture.baking(overlay), id, 2)["kind"] == "stone", "A door by name between halls stands in a wall (%s)" % id)
	var said: PackedStringArray = []
	said.append(await check_wall_door())
	said.append(check_box_slab())
	said.append(check_finished_slab())
	said.append(await check_cloth_door())
	said.append(await check_furniture_door())
	said.append(await check_lids(map))
	said.append(await check_unfound_named(map, overlay))
	return "doors by name: " + ", ".join(said)

## A secret door called wall between two halls: a piece of the wall, flush and frameless, that turns on a jamb.
func check_wall_door() -> String:
	app.navigator.confirm_room("80", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(10): await process_frame
	var view: MapRoomView = app.window.views.get("80")
	var other: MapRoomView = app.window.views.get("81")
	check(view != null and other != null, "The halls either side of the door called wall are built")
	if view == null or other == null:
		return "wall: not built"
	var leaf: MeshInstance3D = way_piece(view, "east", "made")
	if leaf == null:
		leaf = way_piece(other, "west", "made")
	check(leaf != null and str(leaf.get_meta("made", "")) == "wall", "The door called wall is a leaf of the wall, WayObject's: %s" % [leaf])
	check(not framed(view, 2), "with no frame, no arch and no pale trim")
	check(leaf != null and way_leaf_pieces(view, "east") + way_leaf_pieces(other, "west") > 0, "and the way's leaf stands, one to the way")
	if leaf == null:
		return "wall: no leaf"
	var ways: Array[WayObject] = WayObject.of_view(view).filter(func(one: WayObject) -> bool: return one.direction() == "east")
	check(not door_open(view, "east"), "It is built shut")
	WayObject.hold_open(view, true)
	check(door_open(view, "east") and leaves_swung_open(view, "east"), "Opened, its leaf stands swung open, nothing shut in the window")
	WayObject.hold_open(view, false)
	check(not door_open(view, "east") and not ways.is_empty() and ways[0].shown in [WayObject.LEAF, WayObject.NOTHING], "and shut again")
	return "a wall's slab"

## The same in a wall of boxes, where the packs are missing: a box of the wall's stone under the lintel.
func check_box_slab() -> String:
	var view: MapRoomView = app.window.views["80"]
	var holder := Node3D.new()
	view.add_child(holder)
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[1])), view.normals[1] * Grid.SIZE / 2.0)
	var leaf: WayLooks.Slab = WayLooks.hang_slab_leaf(view, holder, turn, 1, "", Vector2(2.0 * MapRoomView.SLAB_GAP, MapRoomView.SLAB_LINTEL))
	var box: AABB = side_bounds(view, 1, leaf, leaf.transform)
	var half: float = MapRoomView.SLAB_GAP
	check(leaf.get_meta("opaque_material") == view.stone[0], "A box wall's slab is of the wall's own stone")
	check(box.position.x >= -half - 0.01 and box.end.x <= half + 0.01 and box.size.x >= 2.0 * half - 0.1
		and absf(box.position.y) < 0.02 and box.end.y <= MapRoomView.SLAB_LINTEL + 0.01 and box.end.y >= MapRoomView.SLAB_LINTEL - 0.1
		and absf(box.position.z + MapRoomView.SLAB_THICKNESS * 0.5) < 0.01, "and fills the gap under the lintel, flush: %s" % box)
	WayLid.turn_leaf(view, WayLooks.SLAB_SWING, leaf)
	box = side_bounds(view, 1, leaf, leaf.transform)
	check(box.position.x >= half - 0.1 and box.end.z <= MapRoomView.SLAB_THICKNESS * 0.5 + 0.01, "Open, it stands beside the gap in the room: %s" % box)
	view.remove_child(holder)
	holder.free()
	return "a box wall's slab"

func check_finished_slab() -> String:
	var view: MapRoomView = app.window.views["80"]
	var space := "space:ground-floor-of-a-tower"
	var row := {"key": "117141:north|117249:south", "drawer": "model:" + space,
		"faces": {"a": {"room": "117141", "dir": "north"}, "b": {"room": "117249", "dir": "south"}}}
	var finish := HouseKitCrown.slab_finish(row)
	check(not finish.is_empty(), "A tower whose outside door has its own finish gives it to the leaf inside")
	check(HouseKitCrown.slab_finish(row.merged({"drawer": "way_object"}, true)).is_empty(), "A way no tower draws has no such finish")
	check(HouseKitCrown.slab_finish(row.merged({"faces": {"a": {"room": "80", "dir": "east"}}}, true)).is_empty(), "nor has another way of the same tower")
	if finish.is_empty():
		return "a tower's slab: no finish"
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[1])), view.normals[1] * Grid.SIZE / 2.0)
	var size := Vector2(4.0, 4.15)
	var was := KitLoad.mode
	KitLoad.mode = KitLoad.Mode.OFFLINE
	var holder := Node3D.new()
	view.add_child(holder)
	var leaf := WayLooks.hang_finished_slab(view, holder, turn, finish, size)
	KitLoad.mode = was
	check(leaf.mesh != null and leaf.material_override == HouseScans.material_for(str(finish["material"]), str(finish["colour"])), "It wears the outside leaf's stone")
	if leaf.mesh != null:
		var box: AABB = leaf.rest * leaf.mesh.get_aabb()
		check(box.size.x <= size.x and box.size.x >= size.x - 0.1 and box.end.y <= size.y and box.end.y >= size.y - 0.1 and absf(box.position.y) < 0.02,
			"and fills the room's opening: %s" % box)
	var front: Array[AABB] = []
	var back: Array[AABB] = []
	for node: Node in leaf.get_children():
		var piece := node as MeshInstance3D
		var reach: AABB = piece.transform * piece.mesh.get_aabb()
		(front if reach.get_center().z > 0.0 else back).append(reach)
	check(front.size() == TypedRead.dict(finish, "surfaces").size() and back.size() == front.size(), "Its trim and iron stand on both faces: %s %s" % [front, back])
	for i: int in mini(front.size(), back.size()):
		check(absf(front[i].get_center().x - back[i].get_center().x) < 0.01 and absf(front[i].end.z + back[i].position.z) < 0.01,
			"each at the same hand and as far out: %s %s" % [front[i], back[i]])
	var thick: float = leaf.near + leaf.far
	WayLid.turn_leaf(view, WayLooks.SLAB_SWING, leaf)
	var open: AABB = (turn.affine_inverse() * leaf.transform) * leaf.mesh.get_aabb()
	check(open.size.x <= thick + 0.01 and open.position.x >= leaf.half - thick - 0.01, "Open, it stands beside the gap: %s" % open)
	view.remove_child(holder)
	holder.free()
	return "a tower's own slab"

## A tapestry the first hall speaks of: hung over the gap on that hall's face, under a lintel of the wall, lifted
## into the hall when the way opens; from the hall across it hangs on the far face.
func check_cloth_door() -> String:
	app.navigator.confirm_room("90", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(10): await process_frame
	var view: MapRoomView = app.window.views.get("90")
	var other: MapRoomView = app.window.views.get("91")
	check(view != null and other != null, "The halls either side of the tapestry are built")
	if view == null or other == null:
		return "cloth: not built"
	var leaf: MeshInstance3D = way_piece(view, "east", "made")
	if leaf == null:
		leaf = way_piece(other, "west", "made")
	check(leaf != null and str(leaf.get_meta("made", "")) == "cloth" and int(leaf.get_meta("face", 0)) in [1, 2],
		"The tapestry is a hanging on a face of the hall that speaks of it: %s" % [leaf])
	check(not framed(view, 2), "with no frame")
	check(label_text(view, 2) == "tapestry" or label_text(other, 0) == "tapestry", "An ordinary door by name keeps its label: %s" % label_text(view, 2))
	WayObject.hold_open(view, true)
	check(leaves_swung_open(view, "east") and leaves_swung_open(other, "west"), "Opened, nothing hangs shut in the window")
	WayObject.hold_open(view, false)
	return "a tapestry"

## A bookcase nobody's words speak of: a piece of the wall with a bookcase against each face, turning as one.
func check_furniture_door() -> String:
	app.navigator.confirm_room("100", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(10): await process_frame
	var view: MapRoomView = app.window.views.get("100")
	check(view != null, "The hall with the bookcase is built")
	if view == null:
		return "furniture: not built"
	var leaf: MeshInstance3D = way_piece(view, "east", "made")
	if leaf == null:
		leaf = way_piece(app.window.views["101"], "west", "made")
	check(leaf != null and str(leaf.get_meta("made", "")) == "furniture" and str(leaf.get_meta("piece", "")) == "shelf",
		"The bookcase is a leaf of the wall with a shelf on it: %s" % [leaf])
	check(not framed(view, 2), "with no frame")
	if leaf == null:
		return "furniture: no leaf"
	check(leaf.get_node_or_null("Furniture1") != null and leaf.get_node_or_null("Furniture2") != null, "standing against both faces, since no hall speaks of it")
	WayObject.hold_open(view, true)
	check(door_open(view, "east"), "Opened, it says so")
	WayObject.hold_open(view, false)
	return "a bookcase on a turning wall"

## Ways down closed by what their names say: a sarcophagus, roots and a carpet for lids, with no rails. They are secret
## ways, which draw no lid until found (DiscoveryPolicy.vertical_way_hidden(), ADR 0504, MAPEDIT.1239), so found first (check_unfound_named() starts afresh).
func check_lids(map: MapCatalogue) -> String:
	var said: PackedStringArray = []
	var rooms: Array[String] = ["100", "110", "120"]
	for id: String in rooms:
		DiscoveryPolicy.of(map).learn(id, "down")
	app.window.rebuild_rooms(rooms)
	for pair: Array in [["100", "furniture"], ["110", "growth"], ["120", "cloth"]]:
		if pair[1] != "cloth" and not NatureKit.available():
			continue
		app.navigator.confirm_room(pair[0], true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		for frame: int in range(6): await process_frame
		var view: MapRoomView = app.window.views.get(pair[0])
		var hatch: Node = view.get_node_or_null("Hatch_down") if view != null else null
		var leaf := hatch.get_node_or_null("DoorLeaf") as MeshInstance3D if hatch != null else null
		var meshes: int = 0
		if hatch != null:
			for child: Node in hatch.get_children():
				meshes += 1 if child is MeshInstance3D else 0
		check(leaf != null and str(leaf.get_meta("made", "")) == pair[1] and meshes == 1,
			"The way down from %s is closed by a lid of %s with no rails: %s, %d meshes" % [pair[0], pair[1], leaf, meshes])
		if leaf == null:
			continue
		var shut: AABB = leaf.transform * leaf.mesh.get_aabb()
		WayLid.set_door_open(view, "down", true, false)
		var open: AABB = leaf.transform * leaf.mesh.get_aabb()
		check(door_open(view, "down") and open.get_center().distance_to(shut.get_center()) > 0.5, "which lifts when the way opens (%s): %s from %s" % [pair[1], open, shut])
		WayLid.set_door_open(view, "down", false, false)
		said.append(pair[1])
	return "lids of " + "/".join(said)

## With Discovery mode on, a secret door called wall or bookcase not found is the plain wall: no opening, no leaf,
## no gap; found, it is the door again.
func check_unfound_named(map: MapCatalogue, overlay: MapOverlay) -> String:
	DiscoveryPolicy.of(map).configure(map, {}, true)
	for id: String in ["80", "81", "100", "101"]:
		DiscoveryPolicy.of(map).visit(id)
	for id: String in ["80", "100"]:
		var edge: Dictionary = MapPresentation.boundary(map, BakedFixture.baking(overlay), id, 2)
		check(not bool(edge["opening"]) and not bool(edge["door"]) and MapPresentation.door_entry(map, id, 2).is_empty(),
			"An unfound secret door by name opens nothing in its wall (%s): %s" % [id, edge])
	app.navigator.confirm_room("80", true)
	app.window.rebuild_rooms(["80", "100"] as Array[String])
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(6): await process_frame
	var view: MapRoomView = app.window.views.get("80")
	var gap: String = "not built"
	if view != null:
		check(way_leaf_pieces(view, "east") == 0 and view.wall_shells[2].get_node_or_null("DoorFrame") == null
			and WayObject.of_view(view).all(func(one: WayObject) -> bool: return one.direction() != "east" or one.shown == WayObject.COVER),
			"and the hall draws no leaf and no frame there, the cover only")
		gap = "no leaf, no frame"   # its wall whole is the bake's (SideDraw); a made-up map has none
	DiscoveryPolicy.of(map).learn("80", "east")
	check(bool(MapPresentation.boundary(map, BakedFixture.baking(overlay), "80", 2)["opening"]), "Found, the door by name opens its wall again")
	DiscoveryPolicy.of(map).configure(map, {}, false)
	app.window.rebuild_rooms(["80", "100"] as Array[String])
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(4): await process_frame
	return "unfound: %s" % gap

# --- Doors by flag (TODO 3.2) and the gaps in door state (TODO 3.3) --------------------------------------

func flagged(map: MapCatalogue, id: String, direction: String, target: String, name: String, exit_flags: Array,
		door_flags: Array) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"] + exit_flags, "door_flags": door_flags, "door_name": name,
		"outgoing": [target]})

## The rooms of the doors by flag, north of the doors by name: a climb between hills and one between woods (flagged
## from one side only), a door nobody can block, break or pick (flagged from one side only), a DELAYED door, a secret
## from one side (hidden and unmatched from 160, an ordinary door from 161), and two halls with no way between them.
func add_flagged_doors(map: MapCatalogue) -> void:
	for pair: Array in [["130", "131", 12, "HILLS"], ["132", "133", 13, "FOREST"], ["140", "141", 14, "INDOORS"],
			["150", "151", 15, "INDOORS"], ["160", "161", 16, "INDOORS"], ["170", "171", 17, "INDOORS"],
			["180", "181", 18, "INDOORS"], ["190", "191", 19, "INDOORS"], ["200", "201", 20, "INDOORS"]]:
		add_room(map, pair[0], Vector3i(0, pair[2], 0), pair[3])
		add_room(map, pair[1], Vector3i(1, pair[2], 0), pair[3])
	flagged(map, "130", "east", "131", "", ["CLIMB"], [])
	flagged(map, "131", "west", "130", "", [], [])
	flagged(map, "132", "east", "133", "", [], [])
	flagged(map, "133", "west", "132", "", ["CLIMB"], [])
	flagged(map, "140", "east", "141", "", ["DOOR"], ["NO_BLOCK", "NO_BREAK", "NO_PICK"])
	flagged(map, "141", "west", "140", "", ["DOOR"], [])
	flagged(map, "150", "east", "151", "door", ["DOOR"], ["DELAYED"])
	flagged(map, "151", "west", "150", "door", ["DOOR"], [])
	flagged(map, "160", "east", "161", "", ["DOOR", "NO_MATCH"], ["HIDDEN"])
	flagged(map, "161", "west", "160", "door", ["DOOR"], [])
	flagged(map, "180", "east", "181", "statuary", ["DOOR", "NO_MATCH"], ["HIDDEN"])
	flagged(map, "181", "west", "180", "", ["DOOR"], [])
	flagged(map, "190", "east", "191", "", ["DOOR"], ["HIDDEN"])
	flagged(map, "191", "west", "190", "", ["DOOR"], ["HIDDEN"])
	flagged(map, "200", "east", "201", "curtain", ["DOOR", "NO_MATCH"], ["HIDDEN"])
	flagged(map, "201", "west", "200", "curtain", ["DOOR"], [])

func check_flagged_doors(map: MapCatalogue, overlay: MapOverlay) -> String:
	var said: PackedStringArray = []
	check(MapPresentation.climb_side(map, "130", 2) and MapPresentation.climb_side(map, "131", 0)
		and not MapPresentation.climb_side(map, "130", 0), "A climb flagged from either side is a climb from both")
	check(MapPresentation.seamless_door(MapPresentation.door_entry(map, "141", 0))
		and not MapPresentation.seamless_door(MapPresentation.door_entry(map, "150", 2)),
		"A door flagged NO_BLOCK, NO_BREAK and NO_PICK on either side is seamless from both")
	check(MapPresentation.delayed_door(MapPresentation.door_entry(map, "151", 0)), "and one flagged DELAYED on either side slow from both")
	check(MapPresentation.one_sided_face(map, "160", 2) == 2 and MapPresentation.one_sided_face(map, "161", 0) == 1
		and MapPresentation.one_sided_face(map, "150", 2) == 0 and MapPresentation.one_sided_face(map, "10", 2) == 0,
		"A hidden door on an unmatched exit, an ordinary door back, is a door on the far room's face only")
	overlay.set_room_entry("190", {"one_sided_doors": {"east": "test: a secret from 190 only"}})
	var rules: MapOverlay = BakedFixture.baking(overlay)
	check(MapPresentation.hand_face_secret(map, rules, "190", 2) == 1 and MapPresentation.hand_face_secret(map, rules, "191", 0) == -1
		and MapPresentation.one_sided_face(map, "190", 2, rules) == 2 and MapPresentation.one_sided_face(map, "191", 0, rules) == 1,
		"A door the map hides from both rooms and a hand's one_sided_doors names from one is a secret from that face only, for the client")
	overlay.set_room_entry("190", {})
	check(str(MapPresentation.boundary(map, BakedFixture.baking(overlay), "130", 2)["kind"]) == "none", "A climb between hills stands in no wall")
	said.append(await check_scramble("130", "rock"))
	said.append(await check_scramble("132", "roots"))
	said.append(await check_seamless())
	said.append(await check_one_sided())
	said.append(await check_door_model())
	said.append(await check_hanging_model(map))
	return "doors by flag: " + ", ".join(said)

## A climb across a side is a scramble of rock (or roots in a wood) where the way crosses it, the same from both
## rooms: low where the way goes over, taller either side, and no wall with a gap.
func check_scramble(id: String, kind: String) -> String:
	if not NatureKit.available():
		return "climb: no nature pack"
	app.navigator.confirm_room(id, true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var view: MapRoomView = app.window.views.get(id)
	var other: MapRoomView = app.window.views.get(str(int(id) + 1))
	check(view != null and other != null, "The rooms either side of the climb are built (%s)" % id)
	if view == null or other == null:
		return "climb: not built"
	var mine: Array = scramble_of(view, 2)
	var theirs: Array = scramble_of(other, 0)
	var both: bool = not view.freed_sides.has(2) and not other.freed_sides.has(0)
	if not both:
		var shown: Array = app.window.shown_copy(id, 2)
		mine = scramble_of(shown[0], shown[1])
		theirs = mine
	check(mine.size() >= 6 and mine.size() == theirs.size(), "The climb out of %s is a scramble, built alike from both rooms: %d and %d pieces" % [id, mine.size(), theirs.size()])
	var pieces: PackedStringArray = []
	var low: bool = true
	var tall: float = 0.0
	for node: MeshInstance3D in mine:
		pieces.append(str(node.get_meta("scramble")))
		var bounds: AABB = side_bounds(view, 2, node, node.transform)
		var ground: float = RoomGroundFrame.ground_here(view, view.normals[2] * Grid.SIZE * 0.5)
		if absf(bounds.get_center().x) < 1.2:
			low = low and bounds.end.y - ground < 0.45
		else:
			tall = maxf(tall, bounds.end.y - ground)
		check(absf(bounds.get_center().x) <= MapRoomView.SCRAMBLE_REACH + 0.6 and absf(bounds.get_center().z) < 1.2,
			"each on the side where the way crosses it: %s" % bounds)
	var roots: bool = "stump" in pieces
	check(roots == (kind == "roots"), "of %s: %s" % [kind, pieces])
	check(low and tall > 0.35, "low where the way goes over it, taller either side (%.2f)" % tall)
	check(way_leaf_pieces(view, "east") == 0 and view.wall_groups[2].get_node_or_null("DoorArch") == null, "with no door or arch")
	return "a climb of %s, %d pieces up to %.2f" % [kind, mine.size(), tall]

func scramble_of(view: MapRoomView, side: int) -> Array:
	var found: Array = []
	for child: Node in view.wall_groups[side].get_children():
		if child is MeshInstance3D and child.has_meta("scramble"):
			found.append(child)
	return found

## A door nobody can block, break or pick is a piece of the wall, flush, with no frame, from both rooms.
func check_seamless() -> String:
	app.navigator.confirm_room("140", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var said: PackedStringArray = []
	for pair: Array in [["140", 2], ["141", 0]]:
		var view: MapRoomView = app.window.views.get(pair[0])
		if view != null and view.freed_sides.has(pair[1]):
			continue
		var leaf: MeshInstance3D = way_piece(view, Grid.SIDES[pair[1]], "made") if view != null else null
		if leaf != null:
			check(str(leaf.get_meta("made", "")) == "wall" and not framed(view, pair[1]),
				"The seamless door is a slab of the wall with no frame from %s: %s" % [pair[0], leaf])
		said.append(pair[0])
	return "seamless from " + "/".join(said)

## A secret from one side: from both rooms a slab of the wall, with a door's leaf and frame on the face of the room it
## is an ordinary door from, and no words over it.
func check_one_sided() -> String:
	app.navigator.confirm_room("160", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var faces: PackedStringArray = []
	for pair: Array in [["160", 2, 2], ["161", 0, 1]]:
		var view: MapRoomView = app.window.views.get(pair[0])
		if view != null and view.freed_sides.has(pair[1]):
			continue
		var leaf: MeshInstance3D = way_piece(view, Grid.SIDES[pair[1]], "made") if view != null else null
		if leaf == null:
			continue
		check(str(leaf.get_meta("made", "")) == "wall", "The one-sided secret is a slab of the wall from %s" % pair[0])
		var dressed: int = 0
		var planked: int = 0
		for child: Node in leaf.get_children():
			if child.has_meta("one_sided"):
				dressed += 1
				planked += 1 if child.get_node_or_null("Planks") != null or child.get_node_or_null("Carving") != null else 0
				check(int(child.get_meta("one_sided")) == pair[2], "on the face of 161 (%s): %d" % [pair[0], int(child.get_meta("one_sided"))])
		check(planked > 0 and dressed == planked + 3, "with a leaf of planks, two posts and a lintel laid on that face only: %d, planked %d" % [dressed, planked])
		check(label_text(view, pair[1]).is_empty(), "and no words over it")
		faces.append("%s:%d" % [pair[0], pair[2]])
	return "one-sided on face " + "/".join(faces)

## A door with a model by its name (data/door_models.json, TODO MAPEDIT.21): from both rooms the model over the slab,
## its carved face to the room it is hidden from (180), in place of the statue its name reads as (furniture).
func check_door_model() -> String:
	check(WayLooks.carved_face({"door_flags": ["HIDDEN"], "flags_both": ["HIDDEN"]}) == 1
		and WayLooks.carved_face({"door_flags": [], "flags_both": ["HIDDEN"]}) == 2,
		"Hidden from both rooms' words (34276 and 38018), the carving faces the room flagged HIDDEN")
	app.navigator.confirm_room("180", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var carved: PackedStringArray = []
	for pair: Array in [["180", 2, 1], ["181", 0, 2]]:
		var view: MapRoomView = app.window.views.get(pair[0])
		if view != null and view.freed_sides.has(pair[1]):
			continue
		var leaf: MeshInstance3D = way_piece(view, Grid.SIDES[pair[1]], "made") if view != null else null
		if leaf == null:
			continue
		check(str(leaf.get_meta("made", "")) == "furniture", "The statuary door is a slab of the wall from %s" % pair[0])
		var model := leaf.get_node_or_null("DoorModel") as MeshInstance3D
		check(model != null and model.mesh != null, "with the statuary model on it from %s" % pair[0])
		check(leaf.get_children().filter(func(child: Node) -> bool: return child.has_meta("one_sided") or child.has_meta("face")).is_empty(),
			"and no timber leaf or code-built statue on it from %s" % pair[0])
		if model != null:
			check(int(model.get_meta("carved_face")) == pair[2], "carved on the face of 180 (%s): %d" % [pair[0], int(model.get_meta("carved_face"))])
			carved.append("%s:%d" % [pair[0], int(model.get_meta("carved_face"))])
	return "door model carved " + "/".join(carved)

func check_hanging_model(map: MapCatalogue) -> String:
	app.navigator.confirm_room("200", true)
	DiscoveryPolicy.of(map).learn("200", "east")
	app.window.rebuild_rooms(["200", "201"] as Array[String])
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var hung: PackedStringArray = []
	for pair: Array in [["200", "east"], ["201", "west"]]:
		var view: MapRoomView = app.window.views.get(pair[0])
		if view == null:
			continue
		for way: WayObject in WayObject.of_view(view):
			if way.direction() != pair[1]:
				continue
			for piece: MeshInstance3D in WayFixture.pieces(way, WayObject.COVER_NODE if way.shown == WayObject.COVER else WayObject.LEAF_NODE):
				if str(piece.get_meta("made", "")) != "cloth":
					continue
				check(str(piece.get_meta("door_model", "")) == "curtain" and piece.mesh != null,
					"The curtain is its door model hung in the opening from %s, not a woven sheet" % pair[0])
				hung.append(pair[0])
	check(not hung.is_empty(), "A door named curtain hangs as a cloth leaf from a room of its way")
	return "hanging model " + "/".join(hung)

## TODO 3.3: a door opens away from the character, in both rooms' copies; a way MUME lists by a side the map walls
## is an open doorway in it while the body is there; a hatch's far side built again is given the door as it stands.
func check_door_gaps() -> String:
	var said: PackedStringArray = []
	said.append(await check_swing_away())
	said.append(await check_listed_exit())
	said.append(await check_hatch_rebuilt())
	return "gaps: " + ", ".join(said)

func check_swing_away() -> String:
	app.navigator.confirm_room("150", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(6): await process_frame
	var near: MapRoomView = app.window.views["150"]
	var far: MapRoomView = app.window.views["151"]
	var far_stands: bool = not far.freed_sides.has(0)
	check(not door_open(near, "east"), "A shut door stands shut")
	app.link.feed([["Room.Info", {"id": 650, "name": "Room 150", "exits": {"e": {"id": 651, "name": "door"}}}]])
	check(door_open(near, "east") and (not far_stands or door_open(far, "west")), "A door MUME says is open is open from both rooms")
	check(leaves_swung_open(near, "east") and (not far_stands or leaves_swung_open(far, "west")), "its window holds nothing shut in either")
	app.link.feed([["Room.Info", {"id": 651, "name": "Room 151", "exits": {"w": {"id": 650, "name": "door"}}}]])
	check(door_open(far, "west") or far.freed_sides.has(0) or door_open(near, "east"), "and from the higher room too")
	app.session_controller.on_link_state("disconnected")
	check(not door_open(near, "east") and way_leaf_pieces(near, "east") + way_leaf_pieces(far, "west") > 0, "and shut, the leaf stands again")
	return "a door opens from both rooms"

func check_listed_exit() -> String:
	app.navigator.confirm_room("170", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(6): await process_frame
	check(not app.window.views["170"].open_sides[2], "Two halls with no way between them are walled")
	app.link.feed([["Room.Info", {"id": 670, "name": "Room 170", "exits": {"e": {"id": 999}}}]])
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(4): await process_frame
	var view: MapRoomView = app.window.views.get("170")
	var other: MapRoomView = app.window.views.get("171")
	check(view != null and other != null and view.open_sides[2] and other.open_sides[0],
		"A way MUME lists by a side the map walls opens it from both rooms")
	if view != null and other != null:
		check(way_leaf_pieces(view, "east") == 0 and way_leaf_pieces(other, "west") == 0, "with no leaf")
	app.link.feed([["Room.Info", {"id": 671, "name": "Room 171", "exits": {"e": {"id": 998}}}]])
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(4): await process_frame
	view = app.window.views.get("170")
	check(view != null and not view.open_sides[2], "Left, the side is walled again (171's own east side opens): %s" % [MapRoomView.listed_openings])
	app.session_controller.on_link_state("disconnected")
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(4): await process_frame
	check(MapRoomView.listed_openings.is_empty(), "and nothing is kept once the link goes: %s" % [MapRoomView.listed_openings])
	return "a listed way the map walls opens"

func check_hatch_rebuilt() -> String:
	app.navigator.confirm_room("30", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(4): await process_frame
	check(not app.window.views.has("32"), "The room above the hatch is not built from the storey below")
	app.link.feed([["Room.Info", {"id": 530, "name": "Room 30", "exits": {"u": {"id": 532, "name": "trapdoor"}}}]])
	check(door_open(app.window.views["30"], "up"), "The hatch opens from below")
	var below: MapRoomView = app.window.views["30"]
	app.window.renew_rooms(["30"] as Array[String])
	app.window.settle_now()
	await process_frame
	await process_frame
	check(app.window.views["30"] != below and door_open(app.window.views["30"], "up")
		and is_equal_approx(leaf_angle(app.window.views["30"], "up"), RoomExits.HATCH_SWING), "and still stands open when the room is renewed")
	app.window.create_room("32")
	await process_frame
	await process_frame
	var above: MapRoomView = app.window.views.get("32")
	check(above != null and door_open(above, "down") and is_equal_approx(leaf_angle(above, "down"), RoomExits.HATCH_SWING),
		"and the room above, built after, shows it open at once")
	app.window.rebuild_rooms(["32"] as Array[String])
	await process_frame
	await process_frame
	above = app.window.views.get("32")
	check(above != null and door_open(above, "down"), "and again when it is built again")
	app.session_controller.on_link_state("disconnected")
	check(above == null or not door_open(above, "down"), "until the link goes")
	if above != null:
		app.window.views.erase("32")
		app.window.retire(above)
	return "a hatch's far side built later is open"
