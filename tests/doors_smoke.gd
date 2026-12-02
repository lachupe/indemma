# tier: fast
extends "res://tests/test_support.gd"

# Doors: that the game hangs a door's leaf, shut, and swings it, and that
# a door is named in the room panel and in the world whenever the map names it on either side, a secret
# one with a ◇ before its name; a secret door named on neither side has no words over it. The walls, arches, mouths and
# lintels round a door are the bake's (SideDraw, FEAT.67): this made-up map has no bake, so how a leaf fits them is not
# measured here (the checks that measured the game's own wall builders went with them, 2026-11-11).
#
#   ./run.sh --headless --script tests/doors_smoke.gd

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String) -> void:
	map.index_room({"room_id": id, "server_id": str(500 + int(id)), "name": "Room " + id,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func door(map: MapCatalogue, id: String, direction: String, target: String, name: String, hidden: bool) -> void:
	map.rooms[id]["exits"][direction] = {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"] if hidden else [],
		"door_name": name, "outgoing": [target]}

## Whether any triangle of `faces` lies across the point (x, y) of the plane z = 0.
func covered(faces: PackedVector3Array, x: float, y: float) -> bool:
	for i: int in range(0, faces.size(), 3):
		if Geometry3D.ray_intersects_triangle(Vector3(x, y, -5.0), Vector3.BACK, faces[i], faces[i + 1], faces[i + 2]) != null:
			return true
	return false

## A piece's bounds in the frame of the side it stands on: +Z out of the room, X along the side.
func side_bounds(view: MapRoomView, side: int, node: MeshInstance3D, local: Transform3D) -> AABB:
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), view.normals[side] * Grid.SIZE / 2.0)
	return turn.affine_inverse() * local * node.mesh.get_aabb()

func run() -> void:
	var wording: String = check_wording()
	check_arch_measurements()
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	# Pairs of rooms joined by a door across the east side of the first: a cave, a hall and a field (a gate between fields
	# is a timber gate in a fence, docs/current/room-rendering.md "Doors").
	var pairs: Dictionary = {"natural": ["10", "11", "CAVERN"], "worked": ["20", "21", "INDOORS"], "field": ["30", "31", "FIELD"]}
	var row: int = 0
	for family: String in pairs:
		var pair: Array = pairs[family]
		add_room(map, pair[0], Vector3i(0, row, 0), pair[2])
		add_room(map, pair[1], Vector3i(1, row, 0), pair[2])
		row += 1
	# A hidden nameless door is flush (door_words_smoke): the worked hall's kit doorway is measured on a plain one.
	for at: int in [0, 1]: add_room(map, str(22 + at), Vector3i(3 + at, 1, 0), "INDOORS")
	door(map, "22", "east", "23", "", false); door(map, "23", "west", "22", "", false)
	pairs.erase("worked"); pairs["plain"] = ["22", "23", "INDOORS"]
	# Named on the far side only, as 36 secret doors in adra.xml are.
	door(map, "10", "east", "11", "", true)
	door(map, "11", "west", "10", "boulder", true)
	door(map, "20", "east", "21", "", true)
	door(map, "21", "west", "20", "", true)
	door(map, "30", "east", "31", "gate", false)
	door(map, "31", "west", "30", "gate", false)
	# A trapdoor up out of the field.
	add_room(map, "32", Vector3i(0, 2, 1), "FIELD")
	door(map, "30", "up", "32", "trapdoor", false)
	door(map, "32", "down", "30", "trapdoor", false)
	# Two caves with a way out east onto a field, open and through a door: each a wall of rock with a hole (CaveKit.segments()).
	add_room(map, "40", Vector3i(0, 3, 0), "CAVERN")
	add_room(map, "41", Vector3i(1, 3, 0), "FIELD")
	map.rooms["40"]["exits"]["east"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["41"]}
	map.rooms["41"]["exits"]["west"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["40"]}
	add_room(map, "50", Vector3i(0, 4, 0), "CAVERN")
	add_room(map, "51", Vector3i(1, 4, 0), "FIELD")
	door(map, "50", "east", "51", "", false)
	door(map, "51", "west", "50", "", false)
	# A secret door named bushes between two fields: made of growth (MapPresentation.door_family()).
	add_room(map, "60", Vector3i(0, 5, 0), "FIELD")
	add_room(map, "61", Vector3i(1, 5, 0), "FIELD")
	door(map, "60", "east", "61", "bushes", true)
	door(map, "61", "west", "60", "bushes", true)
	# A gate on open ground to a room further off, with the field's way up in the middle of that side: the gate stands off
	# the middle (MapRoomView.door_slot()), and people leaving by it walk to it (FIX.13).
	add_room(map, "70", Vector3i(0, 6, 0), "FIELD")
	add_room(map, "71", Vector3i(4, 6, 0), "FIELD")
	add_room(map, "72", Vector3i(0, 6, 1), "FIELD")
	door(map, "70", "east", "71", "gate", false)
	door(map, "71", "west", "70", "gate", false)
	map.rooms["70"]["exits"]["up"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["72"]}
	map.rooms["72"]["exits"]["down"] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["70"]}
	overlay.set_room_entry("70", {"place": {"exit:up": {"at": [6.0, 0.0], "facing": 0.0}}})
	add_named_doors(map)
	add_flagged_doors(map)
	check(MapPresentation.door_family("hedge") == "growth" and MapPresentation.door_family("tangledroots") == "growth"
		and MapPresentation.door_family("boulder") == "rock" and MapPresentation.door_family("crack") == "rock"
		and MapPresentation.door_family("trapdoor").is_empty() and MapPresentation.door_family("").is_empty(),
		"A door is growth, rock or built by its name")
	check(MapPresentation.boundary(map, overlay, "60", 2)["kind"] == "hedge", "and a door of growth between fields stands in hedge, not in a wall")
	check(MapPresentation.door_name(map, "10", "east") == "boulder", "A door unnamed on this side takes the far side's name")
	check(str(MapPresentation.door_entry(map, "10", 2).get("door_name", "")) == "boulder", "and so does the entry the room builds from")
	check(str(map.rooms["10"]["exits"]["east"]["door_name"]).is_empty(), "without writing the name into the catalogue")
	check(MapPresentation.door_name(map, "20", "east").is_empty(), "A door named on neither side has no name")

	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	# The exits' raw flags are a developer's since the room card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"): read with the Developer menu on.
	app.hud.menu.registry.set_developer(true)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "20")
	app.navigator.confirm_room("20", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(30): await process_frame
	var fits: PackedStringArray = []
	# The arch and walls round a doorway are the bake's (SideDraw, FEAT.67): a made-up map has no bake, so only the field's gate is asked here.
	for id: String in [pairs["field"][0], pairs["field"][1]]:
		# The copy the window shows (MapWindow.shown_copy(); the other is freed, ARCH.15).
		var copy: Array = app.window.shown_copy(id, 2 if id == pairs["field"][0] else 0)
		var field: MapRoomView = copy[0]
		var field_side: int = copy[1]
		var gate_leaf := field.wall_groups[field_side].get_node_or_null("DoorLeaf") as MeshInstance3D
		check(gate_leaf != null and str(gate_leaf.get_meta("made", "")) == "fence" and field.boundary_styles[field_side] == "fence"
			and field.wall_groups[field_side].get_node_or_null("DoorArch") == null,
			"A gate between two fields is a timber gate in a fence, not an arch in worked stone, in %s" % id)
	fits.append("field: a gate in a fence")
	var view: MapRoomView = app.window.views["20"]
	fits.append(check_box_doorway(view))
	if CaveRule.available("natural") and CaveKit.door_leaf() != null:
		fits.append(check_mouths(map, overlay))
	if NatureKit.available():
		var bushes: MapRoomView = app.window.views.get("60")
		var clump: Node = bushes.wall_shells[2].get_node_or_null("DoorFrame/DoorLeaf") if bushes != null else null
		var posts: int = 0
		if clump != null:
			for piece: Node in clump.get_parent().get_children():
				# A door of growth parts in two: its other half (DoorLeafB) is a leaf, not a post.
				posts += 1 if piece is MeshInstance3D and not str(piece.name).begins_with("DoorLeaf") else 0
		check(clump != null and str(clump.get_meta("made", "")) == "growth" and posts == 0,
			"Its leaf is a clump of the hedge, with no posts or lintel of timber: %s" % [clump])

	# A secret door's name stands over it with a ◇, from both sides when the map names it on one ("◇ name"
	# over named secret doors, the user, 2026-09-30); one named on neither side has no words over it
	# ("Why do we write 'secret exit' over some exits at all?", the user, 2026-09-30).
	check(label_text(app.window.views["10"], 2) == "◇ boulder" and label_text(app.window.views["11"], 0) == "◇ boulder"
		and label_text(app.window.views["20"], 2).is_empty(),
		"A named secret door is labelled ◇ and its name from both sides, an unnamed one not at all: %s" % [[label_text(app.window.views["10"], 2),
			label_text(app.window.views["11"], 0), label_text(app.window.views["20"], 2)]])
	# On the copy the window shows (MapWindow.shown_copy(); the other is freed, ARCH.15).
	var secret: Array = app.window.shown_copy("10", 2)
	var plain: Array = app.window.shown_copy("20", 2)
	check(not RoomDoors.door_leaves(secret[0], Grid.SIDES[secret[1]]).is_empty() and not RoomDoors.door_leaves(plain[0], Grid.SIDES[plain[1]]).is_empty()
		and (plain[0] as MapRoomView).wall_shells[plain[1]].get_node_or_null("DoorFrame") != null, "but it keeps its leaf in its doorway")
	var marked: Array = secret_box_colours(view)
	check(marked == [Color("91b1b0"), Color("48545a")], "and a secret box doorway its silver-blue frame and grey leaf: %s" % [marked])
	check(label_text(app.window.views["30"], 2) == "gate", "An ordinary named door is labelled with its name alone")
	app.navigator.confirm_room("10", true)
	var panel: String = app.hud.info.exits_text()
	# HUD v1 round 4 (the user, 2026-10-11): a known door, secret or not, is on the exits line, [east] shut and (east)
	# open, named on the doors' line under it ("e: boulder"); the flags line is the Developer menu's.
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
	check(view != null and not RoomDoors.door_leaves(view, "east").is_empty(), "Room 70 is built with its gate")
	if view == null or RoomDoors.door_leaves(view, "east").is_empty():
		return "walk out: room 70 not built"
	var leaf: MeshInstance3D = RoomDoors.door_leaves(view, "east")[0]
	# The doorway's middle, in the world, from the leaf's frame.
	var gate: Vector3 = (leaf.get_parent() as Node3D).global_transform * Door.of(leaf).frame.origin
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
	# The gate as 31 has it is the copy the window shows of its west side: 30's own where 30's is shown, the other copy being freed
	# (MapWindow.shown_copy(), ARCH.15).
	var far_copy: Array = app.window.shown_copy("31", 0)
	var far: MapRoomView = far_copy[0]
	var far_way: String = Grid.SIDES[far_copy[1]]
	app.navigator.confirm_room("30", true)
	check(not RoomDoors.door_open(near, "east") and not RoomDoors.door_open(far, far_way) and not RoomDoors.door_open(near, "up"), "Every door starts shut")
	# An ordinary door is named nowhere but on the exits line (FEAT.27, 2026-10-15: the doors' line lists secret doors only).
	check("[east]" in app.hud.info.exits_text() and not "e: gate" in app.hud.info.exits_text(), "and the panel writes it in square brackets: " + app.hud.info.exits_text())
	# Arriving: the doors are put as MUME says at once, with no swing.
	app.link.feed([["Room.Info", {"id": 530, "name": "Room 30", "exits": {
		"e": {"id": 531, "name": "gate", "flags": ["closed"]}, "u": {"id": 532, "name": "trapdoor"}}}]])
	check(not RoomDoors.door_open(near, "east") and not RoomDoors.door_open(far, far_way), "Room.Info's closed flag keeps a door shut")
	check(RoomDoors.door_open(near, "up") and is_equal_approx(leaf_angle(near, "up"), RoomExits.HATCH_SWING),
		"and a door it names without the flag is open, put there at once on arrival")
	check("[east]" in app.hud.info.exits_text() and "(up)" in app.hud.info.exits_text() and not "u: trapdoor" in app.hud.info.exits_text(),
		"The panel writes a shut door in brackets and an open one in parentheses: " + app.hud.info.exits_text())
	# The same room again, the gate now open: it swings.
	var before: int = doors.swings
	app.link.feed([["Room.Info", {"id": 530, "name": "Room 30", "exits": {
		"e": {"id": 531, "name": "gate"}, "u": {"id": 532, "name": "trapdoor"}}}]])
	check(RoomDoors.door_open(near, "east") and RoomDoors.door_open(far, far_way), "Room.Info opening the gate opens it from both rooms")
	check(doors.swings == before + 1 and leaf_angle(near, "east") < RoomDoors.DOOR_SWING - 0.01, "with a swing, not a jump")
	check("(east)" in app.hud.info.exits_text(), "and the panel writes (east): " + app.hud.info.exits_text())
	await create_timer(Door.SWING_SECONDS + 0.15).timeout
	check(is_equal_approx(leaf_angle(near, "east"), RoomDoors.DOOR_SWING) and is_equal_approx(leaf_angle(far, far_way), RoomDoors.DOOR_SWING),
		"The swing ends with the leaf open: %.2f" % leaf_angle(near, "east"))
	# A room built again while a door of the body's room is open is given it as it stands.
	app.window.rebuild_rooms([far.id] as Array[String])
	await process_frame
	far = app.window.shown_copy("31", 0)[0]
	near = app.window.views["30"]
	check(RoomDoors.door_open(far, far_way) and is_equal_approx(leaf_angle(far, far_way), RoomDoors.DOOR_SWING),
		"A neighbour built again shows the open door at once")
	# Room.UpdateExits shuts it, but not before a second has passed since it swung open.
	app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate", "flags": ["closed"]}}]])
	check("[east]" in app.hud.info.exits_text(), "Room.UpdateExits shutting the gate shows in the panel at once")
	check(RoomDoors.door_open(near, "east"), "while the leaf waits out its second")
	await create_timer(0.6 + Door.SWING_SECONDS).timeout
	check(not RoomDoors.door_open(near, "east") and is_zero_approx(leaf_angle(near, "east")), "and then swings shut")
	app.link.feed([["Room.UpdateExits", {"u": false}]])
	check(not RoomDoors.door_open(near, "up"), "An exit Room.UpdateExits takes away is a door shut")
	# A fight's open and close: eight within two seconds.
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
	check(RoomDoors.door_open(near, "east") == opened and is_zero_approx(leaf_angle(near, "east")), "and it comes to rest as MUME left it, shut")
	before = doors.swings
	for toggle: int in range(3):
		opened = not opened
		app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate", "flags": [] if opened else ["closed"]}}]])
		await create_timer(0.1).timeout
	await create_timer(1.0 + Door.SWING_SECONDS).timeout
	var short: int = doors.swings - before
	check(short <= 2 and RoomDoors.door_open(near, "east") and is_equal_approx(leaf_angle(near, "east"), RoomDoors.DOOR_SWING),
		"Three quick ones end open, in at most two swings: %d" % short)
	# Leaving: the room's doors settle shut where they are, with no swing, and are forgotten.
	app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate", "flags": ["closed"]}}]])
	await create_timer(1.05).timeout
	app.link.feed([["Room.UpdateExits", {"e": {"id": 531, "name": "gate"}}]])
	check(leaf_angle(near, "east") < RoomDoors.DOOR_SWING - 0.01, "A door swinging open")
	app.link.feed([["Room.Info", {"id": 520, "name": "Room 20", "exits": {"e": {"id": 521, "flags": ["closed", "hidden"]}}}]])
	check(not RoomDoors.door_open(near, "east") and is_zero_approx(leaf_angle(near, "east")) and is_zero_approx(leaf_angle(far, far_way)),
		"settles shut at once when the body leaves the room")
	check(not doors.is_open("530", "east"), "and nothing is kept of the room left")
	check("[east]" in app.hud.info.exits_text(), "The room left is written shut again: " + app.hud.info.exits_text())
	# A secret door the body has opened.
	app.link.feed([["Room.Info", {"id": 510, "name": "Room 10", "exits": {"e": {"id": 511, "name": "boulder", "flags": ["hidden"]}}}]])
	app.navigator.confirm_room("10", true)
	check("(east)" in app.hud.info.exits_text() and "e: boulder" in app.hud.info.exits_text(), "An open secret door is written, open: " + app.hud.info.exits_text())
	var secret_open: bool = RoomDoors.door_open(app.window.views["10"], "east")
	# The link going: everything shut.
	app.session_controller.on_link_state("disconnected")
	check(not RoomDoors.door_open(app.window.views["10"], "east") and "[east]" in app.hud.info.exits_text().get_slice("\n", 0)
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
	for leaf: MeshInstance3D in RoomDoors.door_leaves(view, direction):
		return Door.of(leaf).angle
	return -1.0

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
	check(line == "[lb]north[rb]" and InfoBar.door_line(entries) == "n: slab" and InfoBar.flag_line(entries).contains("hidden:n"),
		"The panel writes a shut secret door as [north], names it \"n: slab\" and flags it hidden:n: '%s'" % line)
	entries[0]["open"] = true
	line = InfoBar.exit_line(entries)
	check(line == "(north)", "and writes an open one as (north): " + line)
	return "a named secret door reads \"◇ slab\" over it, an unnamed one nothing; shut it reads [north] with \"n: slab\" under it"

## The arch's clear opening is what the leaf is cut to, so the numbers CaveKit keeps for it are
## measured again here, by casting through each family's arch.
func check_arch_measurements() -> void:
	for family: String in ["natural", "worked"]:
		var arch: Mesh = CaveKit.mesh("gate", family)
		if arch == null:
			continue
		var faces: PackedVector3Array = arch.get_faces()
		for x: float in [-1.0, 1.0]:
			check(not covered(faces, x * (CaveKit.GATE_CLEAR_HALF - 0.03), 1.0), "The %s arch is open inside its jambs" % family)
			check(covered(faces, x * (CaveKit.GATE_CLEAR_HALF + 0.05), 1.0), "and closed just beyond them (%s)" % family)
		check(not covered(faces, 0.0, CaveKit.GATE_CLEAR_TOP - 0.03), "The %s arch is open under its crown" % family)
		check(covered(faces, 0.0, CaveKit.GATE_CLEAR_TOP + 0.05), "and closed just over it (%s)" % family)
		var box: AABB = arch.get_aabb()
		check(absf(box.end.z - CaveKit.GATE_HALF_DEPTH) < 0.02 and absf(box.position.z + CaveKit.GATE_HALF_DEPTH) < 0.02,
			"CaveKit.GATE_HALF_DEPTH matches the %s arch" % family)
	# The same for the rock with a hole in it that a cave's mouth is.
	var rock: Mesh = CaveKit.mesh("gate_rock", "natural")
	if rock != null:
		var faces: PackedVector3Array = rock.get_faces()
		for x: float in [-1.0, 1.0]:
			check(not covered(faces, x * (CaveKit.ROCK_GATE_CLEAR_HALF - 0.03), 1.0), "The rock's hole is open inside its sides")
			check(covered(faces, x * (CaveKit.ROCK_GATE_CLEAR_HALF + 0.05), 1.0), "and closed just beyond them")
		check(not covered(faces, 0.0, CaveKit.ROCK_GATE_CLEAR_TOP - 0.03), "The rock's hole is open under its crown")
		check(covered(faces, 0.0, CaveKit.ROCK_GATE_CLEAR_TOP + 0.05), "and closed just over it")
		var span: AABB = rock.get_aabb()
		check(absf(span.end.z - CaveKit.ROCK_GATE_HALF_DEPTH) < 0.02 and absf(span.position.z + CaveKit.ROCK_GATE_HALF_DEPTH) < 0.02,
			"CaveKit.ROCK_GATE_HALF_DEPTH matches the rock")

## A cave's mouth onto a field: a wall of rock across the side (its rock with a hole in it is the bake's, SideDraw).
func check_mouths(map: MapCatalogue, overlay: MapOverlay) -> String:
	for pair: Array in [["40", 2], ["41", 0], ["50", 2], ["51", 0]]:
		var edge: Dictionary = MapPresentation.boundary(map, overlay, pair[0], pair[1])
		check(bool(edge.get("mouth", false)) and bool(edge["opening"]), "The way between a cave and a field is the cave's mouth (%s)" % pair[0])
	check(MapPresentation.boundary(map, overlay, "40", 2)["kind"] == "rock", "and a mouth with no door is a wall of rock")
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
	RoomDoors.build_box_doorway(view, frame, turn, false, false, gap, tall)
	var leaf := frame.get_node_or_null("DoorLeaf") as MeshInstance3D
	check(leaf != null, "The box doorway has a leaf")
	if leaf == null:
		return "box missing"
	var shut: AABB = side_bounds(view, 1, leaf, leaf.transform)
	var half: float = gap * 0.5
	check(shut.position.x >= -half - 0.01 and shut.end.x <= half + 0.01 and shut.size.x >= gap - 0.1, "The box leaf fills the record's gap: %s" % shut)
	check(absf(shut.position.y) < 0.02 and absf(shut.end.y - tall) < 0.01, "and stands as tall as the record's leaf: %s" % shut)
	RoomDoors.turn_leaf(view, RoomDoors.DOOR_SWING, leaf)
	var open: AABB = side_bounds(view, 1, leaf, leaf.transform)
	check(open.position.x >= -half - 0.01 and open.end.x <= half + 0.01, "Open, the box leaf keeps inside the gap: %s" % open)
	check(open.end.z <= shut.end.z + 0.05, "and swings into the room")
	view.remove_child(frame)
	frame.free()
	return "box %.2fx%.2f leaf in a gap of %.2f" % [maxf(open.size.x, open.size.z), open.size.y, gap]

## The colours a secret box doorway is built in, built apart in `view` and taken down again: its frame's
## (the posts and the lintel, which share one) and its leaf's.
func secret_box_colours(view: MapRoomView) -> Array:
	var frame := Node3D.new()
	view.add_child(frame)
	RoomDoors.build_box_doorway(view, frame, Transform3D.IDENTITY, true)
	var colours: Array = []
	for piece: Node in frame.get_children():
		var material: StandardMaterial3D = null
		if piece is MeshInstance3D:
			material = piece.get_meta("opaque_material", null) as StandardMaterial3D
		if material != null and not colours.has(material.albedo_color):
			colours.append(material.albedo_color)
	view.remove_child(frame)
	frame.free()
	return colours

## The text of the label over a side's door, or "" when it has none.
func label_text(view: MapRoomView, side: int) -> String:
	# The words over the copy of the side the window shows (MapWindow.shown_copy(); the other is freed, ARCH.15).
	if app.window.views.get(view.id) == view:
		var shown: Array = app.window.shown_copy(view.id, side)
		view = shown[0]
		side = shown[1]
	var frame: Node = view.wall_shells[side].get_node_or_null("DoorFrame")
	if frame == null:
		return ""
	for child: Node in frame.get_children():
		if child is Label3D:
			return (child as Label3D).text
	return ""

# ---------------------------------------------------------------------------------------------------
# Doors by name (TODO 3.1): a door called wall, a tapestry, a bookcase, and ways down under a
# sarcophagus, roots and a carpet.

## The rooms of the doors by name, north of the others: halls joined by a secret door called wall, by a
## tapestry the first hall's words speak of, and by a bookcase; ways down under a sarcophagus, under roots
## out of a field and under a carpet.
func add_named_doors(map: MapCatalogue) -> void:
	add_room(map, "80", Vector3i(0, 7, 0), "INDOORS")
	add_room(map, "81", Vector3i(1, 7, 0), "INDOORS")
	door(map, "80", "east", "81", "wall", true)
	door(map, "81", "west", "80", "wall", true)
	add_room(map, "90", Vector3i(0, 8, 0), "INDOORS")
	add_room(map, "91", Vector3i(1, 8, 0), "INDOORS")
	map.rooms["90"]["fields"]["description"] = ["A faded tapestry of a hunt hangs on the east wall."]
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
			if child is MeshInstance3D and child.name != "DoorLeaf":
				return true
	return view.wall_groups[side].get_node_or_null("DoorArch") != null

func check_named_doors(map: MapCatalogue, overlay: MapOverlay) -> String:
	var words: Dictionary = {"wall": "wall", "panel": "wall", "plank": "wall", "brickwall": "wall", "stonewall": "rock",
		"bushwall": "growth", "stonedoor": "", "irongate": "", "tapestry": "cloth", "curtain": "cloth", "carpet": "cloth",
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
		check(MapPresentation.boundary(map, overlay, id, 2)["kind"] == "stone", "A door by name between halls stands in a wall (%s)" % id)
	var said: PackedStringArray = []
	said.append(await check_wall_door())
	said.append(check_box_slab())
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
	var leaf := view.wall_groups[2].get_node_or_null("DoorLeaf") as MeshInstance3D
	check(leaf != null and str(leaf.get_meta("made", "")) == "wall", "The door called wall is a leaf of the wall, in the wall group: %s" % [leaf])
	check(not framed(view, 2), "with no frame, no arch and no pale trim")
	# Its copy is freed where the window shows this hall's (RoomSides.free_side(), ARCH.15): what it built is told by the door's middle kept.
	check(not RoomDoors.door_leaves(other, "west").is_empty() or (other.freed_sides.has(0) and RoomDoors.door_middle(other, 0) != Vector3.INF),
		"and the hall across built its own copy, which DoorState swings with it")
	if leaf == null:
		return "wall: no leaf"
	# How it fits the gap and the wall either side is the bake's wall (SideDraw); a made-up map has none.
	var box: AABB = side_bounds(view, 2, leaf, leaf.transform)
	check(not RoomDoors.door_open(view, "east") and is_zero_approx(angle_of(leaf)), "It is built shut")
	RoomDoors.set_door_open(view, "east", true, false)
	var open: AABB = side_bounds(view, 2, leaf, leaf.transform)
	check(RoomDoors.door_open(view, "east") and is_equal_approx(Door.of(leaf).angle, RoomDoors.SLAB_SWING), "Opened, it turns")
	check(open.end.z <= (leaf as DoorSlab).far + 0.05 and open.position.z > -(Grid.SIZE * 0.5 - ActiveArea.RADIUS),
		"into the room out of the jamb, short of the active area round the middle: %s" % open)
	RoomDoors.set_door_open(view, "east", false, false)
	check(is_zero_approx(angle_of(leaf)), "and shuts again")
	return "a wall's slab %.2fx%.2fx%.2f" % [box.size.x, box.size.y, box.size.z]

## The same in a wall of boxes, where the packs are missing: a box of the wall's stone under the lintel.
func check_box_slab() -> String:
	var view: MapRoomView = app.window.views["80"]
	var holder := Node3D.new()
	view.add_child(holder)
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[1])), view.normals[1] * Grid.SIZE / 2.0)
	var leaf: DoorSlab = RoomDoors.hang_slab_leaf(view, holder, turn, 1, "")
	var box: AABB = side_bounds(view, 1, leaf, leaf.transform)
	var half: float = MapRoomView.SLAB_GAP
	check(leaf.get_meta("opaque_material") == view.stone[0], "A box wall's slab is of the wall's own stone")
	check(box.position.x >= -half - 0.01 and box.end.x <= half + 0.01 and box.size.x >= 2.0 * half - 0.1
		and absf(box.position.y) < 0.02 and box.end.y <= MapRoomView.SLAB_LINTEL + 0.01 and box.end.y >= MapRoomView.SLAB_LINTEL - 0.1
		and absf(box.position.z + MapRoomView.SLAB_THICKNESS * 0.5) < 0.01, "and fills the gap under the lintel, flush: %s" % box)
	RoomDoors.turn_leaf(view, RoomDoors.SLAB_SWING, leaf)
	box = side_bounds(view, 1, leaf, leaf.transform)
	check(box.position.x >= half - 0.1 and box.end.z <= MapRoomView.SLAB_THICKNESS * 0.5 + 0.01, "Open, it stands beside the gap in the room: %s" % box)
	view.remove_child(holder)
	holder.free()
	return "a box wall's slab"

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
	var leaf := view.wall_groups[2].get_node_or_null("DoorLeaf") as MeshInstance3D
	check(leaf != null and str(leaf.get_meta("made", "")) == "cloth" and int(leaf.get_meta("face", 0)) == 1,
		"The tapestry is a hanging on the face of the hall that speaks of it")
	check(view.wall_shells[2].get_node_or_null("DoorFrame/DoorLeaf") == null and not framed(view, 2),
		"with no frame and nothing on the far face")
	# The hall across's copy, where the window has not freed it (RoomSides.free_side(), ARCH.15: then only its door's middle is kept).
	var far := other.wall_shells[0].get_node_or_null("DoorFrame/DoorLeaf") as MeshInstance3D
	check((other.freed_sides.has(0) and RoomDoors.door_middle(other, 0) != Vector3.INF) or (far != null and int(far.get_meta("face", 0)) == 2
		and other.wall_groups[0].get_node_or_null("DoorLeaf") == null and RoomDoors.door_leaves(other, "west").size() == 1),
		"From the hall across it hangs on that same face, the far one")
	check(label_text(view, 2) == "tapestry", "An ordinary door by name keeps its label: %s" % label_text(view, 2))
	if leaf == null:
		return "cloth: no leaf"
	# Its fit to the gap and the lintel over it are the bake's wall (SideDraw); a made-up map has none.
	var box: AABB = side_bounds(view, 2, leaf, leaf.transform)
	check(box.end.z <= 0.0, "in front of the wall, on the hall's side: %s" % box)
	RoomDoors.set_door_open(view, "east", true, false)
	var open: AABB = side_bounds(view, 2, leaf, leaf.transform)
	check(is_equal_approx(Door.of(leaf).angle, MapRoomView.CLOTH_SWING) and open.position.y > 1.0 and open.end.z <= 0.0,
		"Opened, it is lifted into the hall about its top: %s" % open)
	RoomDoors.set_door_open(view, "east", false, false)
	return "a tapestry %.2fx%.2f on the named face" % [box.size.x, box.size.y]

## A bookcase nobody's words speak of: a piece of the wall with a bookcase against each face, turning as one.
func check_furniture_door() -> String:
	app.navigator.confirm_room("100", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(10): await process_frame
	var view: MapRoomView = app.window.views.get("100")
	check(view != null, "The hall with the bookcase is built")
	if view == null:
		return "furniture: not built"
	var leaf := view.wall_groups[2].get_node_or_null("DoorLeaf") as MeshInstance3D
	check(leaf != null and str(leaf.get_meta("made", "")) == "furniture" and str(leaf.get_meta("piece", "")) == "shelf",
		"The bookcase is a leaf of the wall with a shelf on it: %s" % [leaf])
	check(not framed(view, 2), "with no frame")
	if leaf == null:
		return "furniture: no leaf"
	var near: Node3D = leaf.get_node_or_null("Furniture1")
	var far: Node3D = leaf.get_node_or_null("Furniture2")
	check(near != null and far != null, "standing against both faces, since no hall speaks of it")
	if near == null or far == null:
		return "furniture: no shelves"
	# Where the shelves stand against the wall's faces and the gap's jambs is the bake's wall (SideDraw); a made-up map has none.
	var shelf: AABB = side_extent(view, 2, near)
	RoomDoors.set_door_open(view, "east", true, false)
	check(RoomDoors.door_open(view, "east"), "Opened, it says so")
	RoomDoors.set_door_open(view, "east", false, false)
	return "a bookcase %.2fx%.2f on a turning wall" % [shelf.size.x, shelf.size.y]

## Ways down closed by what their names say: a sarcophagus, roots and a carpet for lids, with no rails. They are secret
## ways, which draw no lid until found (RoomExits.hidden_hatch(), ADR 0039, MAPEDIT.1239), so found first (check_unfound_named() starts afresh).
func check_lids(map: MapCatalogue) -> String:
	var said: PackedStringArray = []
	var rooms: Array[String] = ["100", "110", "120"]
	for id: String in rooms:
		map.discovery.learn(id, "down")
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
		RoomDoors.set_door_open(view, "down", true, false)
		var open: AABB = leaf.transform * leaf.mesh.get_aabb()
		check(RoomDoors.door_open(view, "down") and open.get_center().distance_to(shut.get_center()) > 0.5, "which lifts when the way opens (%s): %s from %s" % [pair[1], open, shut])
		RoomDoors.set_door_open(view, "down", false, false)
		said.append(pair[1])
	return "lids of " + "/".join(said)

## With Discovery mode on, a secret door called wall or bookcase not found is the plain wall: no opening, no leaf,
## no gap; found, it is the door again.
func check_unfound_named(map: MapCatalogue, overlay: MapOverlay) -> String:
	map.discovery.configure(map, {}, true)
	for id: String in ["80", "81", "100", "101"]:
		map.discovery.visit(id)
	for id: String in ["80", "100"]:
		var edge: Dictionary = MapPresentation.boundary(map, overlay, id, 2)
		check(not bool(edge["opening"]) and not bool(edge["door"]) and MapPresentation.door_entry(map, id, 2).is_empty(),
			"An unfound secret door by name opens nothing in its wall (%s): %s" % [id, edge])
	app.navigator.confirm_room("80", true)
	app.window.rebuild_rooms(["80", "100"] as Array[String])
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(6): await process_frame
	var view: MapRoomView = app.window.views.get("80")
	var gap: String = "not built"
	if view != null:
		check(RoomDoors.door_leaves(view, "east").is_empty() and view.wall_shells[2].get_node_or_null("DoorFrame") == null,
			"and the hall builds no leaf and no frame there")
		gap = "no leaf, no frame"   # its wall whole is the bake's (SideDraw); a made-up map has none
	map.discovery.learn("80", "east")
	check(bool(MapPresentation.boundary(map, overlay, "80", 2)["opening"]), "Found, the door by name opens its wall again")
	map.discovery.configure(map, {}, false)
	app.window.rebuild_rooms(["80", "100"] as Array[String])
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(4): await process_frame
	return "unfound: %s" % gap

# --- Doors by flag (TODO 3.2) and the gaps in door state (TODO 3.3) --------------------------------------

func flagged(map: MapCatalogue, id: String, direction: String, target: String, name: String, exit_flags: Array,
		door_flags: Array) -> void:
	map.rooms[id]["exits"][direction] = {"flags": ["EXIT"] + exit_flags, "door_flags": door_flags, "door_name": name,
		"outgoing": [target]}

## The rooms of the doors by flag, north of the doors by name: a climb between hills and one between woods (flagged
## from one side only), a door nobody can block, break or pick (flagged from one side only), a DELAYED door, a secret
## from one side (hidden and unmatched from 160, an ordinary door from 161), and two halls with no way between them.
func add_flagged_doors(map: MapCatalogue) -> void:
	for pair: Array in [["130", "131", 12, "HILLS"], ["132", "133", 13, "FOREST"], ["140", "141", 14, "INDOORS"],
			["150", "151", 15, "INDOORS"], ["160", "161", 16, "INDOORS"], ["170", "171", 17, "INDOORS"],
			["180", "181", 18, "INDOORS"], ["190", "191", 19, "INDOORS"]]:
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
	# The statuary door of A Great Hall (34276 south, to the Small Alcove): hidden and named from 180, unnamed back.
	flagged(map, "180", "east", "181", "statuary", ["DOOR", "NO_MATCH"], ["HIDDEN"])
	flagged(map, "181", "west", "180", "", ["DOOR"], [])
	# A door the map hides from both rooms (no NO_MATCH), which a hand's `one_sided_doors` makes a secret from 190 only (MAPEDIT.600).
	flagged(map, "190", "east", "191", "", ["DOOR"], ["HIDDEN"])
	flagged(map, "191", "west", "190", "", ["DOOR"], ["HIDDEN"])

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
	# FIX.775: the hand's word is read once (MapPresentation.hand_face_secret()), by the client's face and by the edge bake's per-face secret.
	overlay.set_room_entry("190", {"one_sided_doors": {"east": "test: a secret from 190 only"}})
	var ways := EdgeWays.new(map, overlay)
	check(MapPresentation.hand_face_secret(map, overlay, "190", 2) == 1 and MapPresentation.hand_face_secret(map, overlay, "191", 0) == -1
		and MapPresentation.one_sided_face(map, "190", 2, overlay) == 2 and MapPresentation.one_sided_face(map, "191", 0, overlay) == 1
		and ways.face_secret("190", "east") and not ways.face_secret("191", "west"),
		"A door the map hides from both rooms and a hand's one_sided_doors names from one is a secret from that face only, for the client and the edge bake")
	overlay.set_room_entry("190", {})
	check(str(MapPresentation.boundary(map, overlay, "130", 2)["kind"]) == "none", "A climb between hills stands in no wall")
	said.append(await check_scramble("130", "rock"))
	said.append(await check_scramble("132", "roots"))
	said.append(await check_seamless())
	said.append(await check_delayed())
	said.append(await check_one_sided())
	said.append(await check_door_model())
	return "doors by flag: " + ", ".join(said)

## A climb across a side is a scramble of rock (or roots in a wood) where the way crosses it, the same from both
## rooms: low where the way goes over, taller either side, and no wall with a gap.
func check_scramble(id: String, kind: String) -> String:
	if not NatureKit.available():
		return "climb: no nature pack"
	app.navigator.confirm_room(id, true)
	# The rooms round the room relocated to, by the clock: they are built in steps (MapWindow.drawn_whole()).
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var view: MapRoomView = app.window.views.get(id)
	var other: MapRoomView = app.window.views.get(str(int(id) + 1))
	check(view != null and other != null, "The rooms either side of the climb are built (%s)" % id)
	if view == null or other == null:
		return "climb: not built"
	var mine: Array = scramble_of(view, 2)
	var theirs: Array = scramble_of(other, 0)
	# The copy the window does not show is freed (RoomSides.free_side(), ARCH.15): alike is asked of two copies that both stand.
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
	check(RoomDoors.door_leaves(view, "east").is_empty() and view.wall_groups[2].get_node_or_null("DoorArch") == null, "with no door or arch")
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
	# The rooms round the room relocated to, by the clock: they are built in steps (MapWindow.drawn_whole()).
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var said: PackedStringArray = []
	for pair: Array in [["140", 2], ["141", 0]]:
		var view: MapRoomView = app.window.views.get(pair[0])
		# A copy the window does not show is freed (RoomSides.free_side(), ARCH.15): the copy shown is the other pair's.
		if view != null and view.freed_sides.has(pair[1]):
			continue
		var leaf := view.wall_groups[pair[1]].get_node_or_null("DoorLeaf") as MeshInstance3D if view != null else null
		check(leaf != null and str(leaf.get_meta("made", "")) == "wall" and not framed(view, pair[1]),
			"The seamless door is a slab of the wall with no frame from %s: %s" % [pair[0], leaf])
		said.append(pair[0])
	return "seamless from " + "/".join(said)

## A DELAYED door's leaves swing slower, from both rooms.
func check_delayed() -> String:
	app.navigator.confirm_room("150", true)
	# The rooms round the room relocated to, by the clock: they are built in steps (MapWindow.drawn_whole()).
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var near: MapRoomView = app.window.views["150"]
	var far: MapRoomView = app.window.views["151"]
	for leaf: MeshInstance3D in RoomDoors.door_leaves(near, "east") + RoomDoors.door_leaves(far, "west"):
		check(is_equal_approx(Door.of(leaf).seconds, Door.DELAYED_SWING_SECONDS), "A DELAYED door's leaf is slow")
	RoomDoors.set_door_open(near, "east", true, true)
	await create_timer(Door.SWING_SECONDS + 0.15).timeout
	var part: float = leaf_angle(near, "east")
	check(part > 0.01 and part < RoomDoors.DOOR_SWING * 0.8, "and is still swinging when an ordinary one has opened: %.2f" % part)
	await create_timer(Door.DELAYED_SWING_SECONDS - Door.SWING_SECONDS).timeout
	check(is_equal_approx(leaf_angle(near, "east"), RoomDoors.DOOR_SWING), "and opens in the end: %.2f" % leaf_angle(near, "east"))
	RoomDoors.set_door_open(near, "east", false, false)
	return "delayed %.2f open after %.2f s" % [part, Door.SWING_SECONDS + 0.15]

## A secret from one side: from both rooms a slab of the wall, with a door's leaf and frame on the face of the room it
## is an ordinary door from, and no words over it.
func check_one_sided() -> String:
	app.navigator.confirm_room("160", true)
	# The rooms round the room relocated to, by the clock: they are built in steps (MapWindow.drawn_whole()).
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var faces: PackedStringArray = []
	for pair: Array in [["160", 2, 2], ["161", 0, 1]]:
		var view: MapRoomView = app.window.views.get(pair[0])
		# A copy the window does not show is freed (RoomSides.free_side(), ARCH.15): the copy shown is the other pair's.
		if view != null and view.freed_sides.has(pair[1]):
			continue
		var leaf := view.wall_groups[pair[1]].get_node_or_null("DoorLeaf") as MeshInstance3D if view != null else null
		check(leaf != null and str(leaf.get_meta("made", "")) == "wall", "The one-sided secret is a slab of the wall from %s" % pair[0])
		if leaf == null:
			continue
		var dressed: int = 0
		var outside: bool = true
		for child: Node in leaf.get_children():
			if child.has_meta("one_sided"):
				dressed += 1
				var bounds: AABB = side_bounds(view, pair[1], child as MeshInstance3D, leaf.transform * (child as MeshInstance3D).transform)
				var skin: float = (leaf as DoorSlab).far if pair[2] == 2 else -(leaf as DoorSlab).near
				outside = outside and (bounds.position.z >= skin - 0.06 if pair[2] == 2 else bounds.end.z <= skin + 0.06)
				check(int(child.get_meta("one_sided")) == pair[2], "on the face of 161 (%s): %d" % [pair[0], int(child.get_meta("one_sided"))])
		check(dressed == 4 and outside, "with a leaf, two posts and a lintel laid on that face only: %d, %s" % [dressed, outside])
		check(label_text(view, pair[1]).is_empty(), "and no words over it")
		faces.append("%s:%d" % [pair[0], pair[2]])
	return "one-sided on face " + "/".join(faces)

## A door with a model by its name (data/door_models.json, TODO MAPEDIT.21): from both rooms the model over the slab,
## its carved face to the room it is hidden from (180), in place of the statue its name reads as (furniture).
func check_door_model() -> String:
	check(RoomDoors.carved_face({"door_flags": ["HIDDEN"], "flags_both": ["HIDDEN"]}) == 1
		and RoomDoors.carved_face({"door_flags": [], "flags_both": ["HIDDEN"]}) == 2,
		"Hidden from both rooms' words (34276 and 38018), the carving faces the room flagged HIDDEN")
	app.navigator.confirm_room("180", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(8): await process_frame
	var carved: PackedStringArray = []
	for pair: Array in [["180", 2, 1], ["181", 0, 2]]:
		var view: MapRoomView = app.window.views.get(pair[0])
		# A copy the window does not show is freed (RoomSides.free_side(), ARCH.15): the copy shown is the other pair's.
		if view != null and view.freed_sides.has(pair[1]):
			continue
		var leaf := view.wall_groups[pair[1]].get_node_or_null("DoorLeaf") as MeshInstance3D if view != null else null
		check(leaf != null and str(leaf.get_meta("made", "")) == "furniture", "The statuary door is a slab of the wall from %s" % pair[0])
		if leaf == null:
			continue
		var model := leaf.get_node_or_null("DoorModel") as MeshInstance3D
		check(model != null and model.mesh != null, "with the statuary model on it from %s" % pair[0])
		check(leaf.get_children().filter(func(child: Node) -> bool: return child.has_meta("one_sided") or child.has_meta("face")).is_empty(),
			"and no timber leaf or code-built statue on it from %s" % pair[0])
		if model != null:
			check(int(model.get_meta("carved_face")) == pair[2], "carved on the face of 180 (%s): %d" % [pair[0], int(model.get_meta("carved_face"))])
			carved.append("%s:%d" % [pair[0], int(model.get_meta("carved_face"))])
	return "door model carved " + "/".join(carved)

## TODO 3.3: a door opens away from the character, in both rooms' copies; a way MUME lists by a side the map walls
## is an open doorway in it while the body is there; a hatch's far side built again is given the door as it stands.
func check_door_gaps() -> String:
	var said: PackedStringArray = []
	said.append(await check_swing_away())
	said.append(await check_listed_exit())
	said.append(await check_hatch_rebuilt())
	return "gaps: " + ", ".join(said)

## How far a door's leaves stand, all told, out of the side along its normal: + into the room across it.
func open_towards(view: MapRoomView, direction: String) -> float:
	var side: int = Grid.SIDES.find(direction)
	var plane: Vector3 = view.global_transform * (view.normals[side] * Grid.SIZE * 0.5)
	var towards: Vector3 = (view.global_transform.basis * view.normals[side]).normalized()
	var total: float = 0.0
	for leaf: MeshInstance3D in RoomDoors.door_leaves(view, direction):
		total += (leaf.global_transform * leaf.mesh.get_aabb().get_center() - plane).dot(towards)
	return total

func check_swing_away() -> String:
	app.navigator.confirm_room("150", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	for frame: int in range(6): await process_frame
	var near: MapRoomView = app.window.views["150"]
	var far: MapRoomView = app.window.views["151"]
	# 151's copy is freed where the window shows 150's (RoomSides.free_side(), ARCH.15): then how far into 151 is read off 150's.
	var far_stands: bool = not far.freed_sides.has(0)
	var into_far: Callable = func() -> float: return -open_towards(far, "west") if far_stands else open_towards(near, "east")
	var shut: float = open_towards(near, "east")
	var shut_far: float = into_far.call()
	app.link.feed([["Room.Info", {"id": 650, "name": "Room 150", "exits": {"e": {"id": 651, "name": "door"}}}]])
	var mine: float = open_towards(near, "east")
	var theirs: float = into_far.call()
	check(RoomDoors.door_open(near, "east") and (not far_stands or RoomDoors.door_open(far, "west")), "A door MUME says is open is open from both rooms")
	check(mine > shut + 0.5 and theirs > shut_far + 0.5,
		"From the lower room it swings away, into the room across, in both copies: %.2f, %.2f from %.2f, %.2f" % [mine, theirs, shut, shut_far])
	var hinged: bool = true
	for leaf: MeshInstance3D in RoomDoors.door_leaves(near, "east"):
		var bounds: AABB = side_bounds(near, 2, leaf, leaf.transform)
		hinged = hinged and bounds.position.x >= -Grid.SIZE * 0.25 and bounds.end.x <= Grid.SIZE * 0.25
	check(hinged, "turned about its jamb, not flung along the wall")
	app.link.feed([["Room.Info", {"id": 651, "name": "Room 151", "exits": {"w": {"id": 650, "name": "door"}}}]])
	var back_mine: float = into_far.call()
	var back_theirs: float = open_towards(near, "east")
	check(back_mine < shut_far - 0.5 and back_theirs < shut - 0.5,
		"and from the higher room away again, into the lower: %.2f, %.2f" % [back_mine, back_theirs])
	app.session_controller.on_link_state("disconnected")
	check(not RoomDoors.door_open(near, "east") and absf(open_towards(near, "east") - shut) < 0.01, "and shut, it is where it was")
	return "swings away both ways (%.1f, %.1f)" % [mine, back_mine]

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
		check(RoomDoors.door_leaves(view, "east").is_empty() and RoomDoors.door_leaves(other, "west").is_empty(), "with no leaf")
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
	# The window builds the body's storey: the room above is not built when MUME speaks. Built after, as it would be
	# in a space drawn with its storeys, it is given the open hatch at once (DoorState.dress_view()).
	check(not app.window.views.has("32"), "The room above the hatch is not built from the storey below")
	app.link.feed([["Room.Info", {"id": 530, "name": "Room 30", "exits": {"u": {"id": 532, "name": "trapdoor"}}}]])
	check(RoomDoors.door_open(app.window.views["30"], "up"), "The hatch opens from below")
	app.window.create_room("32")
	await process_frame
	await process_frame
	var above: MapRoomView = app.window.views.get("32")
	check(above != null and RoomDoors.door_open(above, "down") and is_equal_approx(leaf_angle(above, "down"), RoomExits.HATCH_SWING),
		"and the room above, built after, shows it open at once")
	app.window.rebuild_rooms(["32"] as Array[String])
	await process_frame
	await process_frame
	above = app.window.views.get("32")
	check(above != null and RoomDoors.door_open(above, "down"), "and again when it is built again")
	app.session_controller.on_link_state("disconnected")
	check(above == null or not RoomDoors.door_open(above, "down"), "until the link goes")
	if above != null:
		app.window.views.erase("32")
		app.window.retire(above)
	return "a hatch's far side built later is open"
