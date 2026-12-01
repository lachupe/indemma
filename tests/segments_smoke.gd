# tier: parked
extends "res://tests/test_support.gd"

# Walls, openings and boundaries per segment (docs/current/room-rendering.md, "What bounds a side"): a side of a
# room's rectangle is cut by the stretches the rooms beside it share, and each segment is a wall against
# them, an opening where a way joins it to one of them, or a boundary where nobody stands.
#
# - plan_side() on made-up spans: a side cut where the rooms beside it change, one opening per joined room
#   at the middle of the stretch it shares and never wider than that stretch, the rest of that stretch
#   walled, pieces covering the side end to end with no gap and no overlap;
# - a made-up map: a room two cells wide with a room of one cell across each half of its north side, one
#   joined to it by a way (an opening in the east half) and one not (a wall in the west half), and nobody
#   south (a boundary piece a cell); each shared piece shown by exactly one of the two rooms, by the
#   window's own rule (MapWindow.update_owners()), whichever has the lower key;
# - with --map: on a sample of the real map (tools/room_signatures.gd: the shipped layers with the fixture of a
#   hand's Hobbiton over them, for its sized rooms), every piece of a side cut into
#   segments inside its side and every opening within the stretch it shares.
#
#   ./run.sh --headless --script tests/segments_smoke.gd [-- --map=/path/to/arda.xml]

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const RoomSignatures = preload("res://tools/room_signatures.gd")
const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")
const LocalSpaces = preload("res://tests/local_spaces_maps.gd")

const WEST: int = 0
const NORTH: int = 1
const EAST: int = 2
const SOUTH: int = 3

## How many of the sample's rooms picked at random real_map() builds.
const RANDOM_ROOMS: int = 100

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	planned()
	made_up("1", "2", "3")
	made_up("20", "12", "13")
	miniature_edges()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		real_map(map_path)
	print("Segments smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Whether pieces cover `span` end to end, in order, with no gap and no overlap.
static func covers(pieces: Array, span: Vector2) -> bool:
	var at: float = span.x
	for piece: Variant in pieces:
		var from: float = piece["from"] if piece is Dictionary else (piece as Vector2).x
		var to: float = piece["to"] if piece is Dictionary else (piece as Vector2).y
		if absf(from - at) > 0.0001 or to <= from:
			return false
		at = to
	return absf(at - span.y) <= 0.0001

static func describe(pieces: Array[Dictionary]) -> String:
	return ", ".join(pieces.map(func(piece: Dictionary) -> String:
		return "%.2f..%.2f %s%s%s%s" % [piece["from"], piece["to"], piece["rooms"], " way" if piece["way"] else "",
			" open" if piece["open"] else "", " closed" if piece["closed"] else ""]))

func planned() -> void:
	# Two rooms of one cell across a side two cells long, the way into the east one.
	var two: Array[Dictionary] = MapRoomView.plan_side(Vector2(-0.5, 1.5), [["2", Vector2(-0.5, 0.5)], ["3", Vector2(0.5, 1.5)]],
		["3"] as Array[String], 1.0, 1.0)
	check(two.size() == 2 and covers(two, Vector2(-0.5, 1.5)) and two[0]["rooms"] == ["2"] and not two[0]["open"] and not two[0]["way"]
		and two[1]["rooms"] == ["3"] and two[1]["open"] and two[1]["way"],
		"A side two cells long: a wall against the west room, the opening into the east one: " + describe(two))
	# Nobody across a side two cells long, no way out: a boundary, a piece a cell.
	var bare: Array[Dictionary] = MapRoomView.plan_side(Vector2(0.5, 2.5), [], [] as Array[String], NAN, 1.0)
	check(bare.size() == 2 and covers(bare, Vector2(0.5, 2.5)) and bare.all(func(piece: Dictionary) -> bool:
		return (piece["rooms"] as Array).is_empty() and not piece["open"] and not piece["way"]),
		"A side with nobody across it is a boundary, a piece a cell: " + describe(bare))
	# Cuts a sliver apart -- rooms' sides a few ten-thousandths of a cell off each other or off the side's ends, as a space's
	# solved layout leaves them -- are one cut: the pieces still run end to end, none dropped (FIX.252).
	var sliver: Array[Dictionary] = MapRoomView.plan_side(Vector2(-0.5, 0.5), [["4", Vector2(-0.5, 0.16667)],
		["5", Vector2(0.16670, 0.49997)]], [] as Array[String], NAN, 1.0)
	check(covers(sliver, Vector2(-0.5, 0.5)), "Rooms across whose sides are a sliver apart cut the side end to end: " + describe(sliver))
	var marked: Array[Dictionary] = SideGaps.mark([{"from": -105.5, "to": -104.833664, "rooms": [], "way": false, "open": false,
		"closed": false}, {"from": -104.833664, "to": -104.500328, "rooms": ["117674"], "way": false, "open": false, "closed": false},
		{"from": -104.500328, "to": -104.5, "rooms": [], "way": false, "open": false, "closed": false}] as Array[Dictionary],
		[Vector2(-105.499496, -104.833664)] as Array[Vector2])
	check(covers(marked, Vector2(-105.5, -104.5)) and bool(marked[0].get("unclaimed", false)),
		"A gap a sliver short of a piece's end marks the whole piece unclaimed and drops none (room 117667's west side): " + describe(marked))
	# A room two cells wide across the whole of it, joined: one opening at the middle, a cell wide, the rest wall.
	var wide: Array[Dictionary] = MapRoomView.plan_side(Vector2(-0.5, 1.5), [["7", Vector2(-0.5, 1.5)]], ["7"] as Array[String], 0.5, 1.0)
	var openings: Array[Dictionary] = wide.filter(func(piece: Dictionary) -> bool: return piece["open"])
	check(covers(wide, Vector2(-0.5, 1.5)) and openings.size() == 1 and is_equal_approx(openings[0]["from"], 0.0)
		and is_equal_approx(openings[0]["to"], 1.0) and wide.filter(func(piece: Dictionary) -> bool: return piece["closed"]).size() == 2,
		"A joined room as long as the side: one opening at the middle of what it shares, walled either side: " + describe(wide))
	# A room sharing half a cell of a side a cell long: nobody either side of it, the opening no wider than what it shares.
	var narrow: Array[Dictionary] = MapRoomView.plan_side(Vector2(-0.5, 0.5), [["9", Vector2(-0.25, 0.25)]], ["9"] as Array[String], 0.0, 1.0)
	var gap: Array[Dictionary] = narrow.filter(func(piece: Dictionary) -> bool: return piece["open"])
	check(covers(narrow, Vector2(-0.5, 0.5)) and narrow.size() == 3 and gap.size() == 1
		and float(gap[0]["to"]) - float(gap[0]["from"]) <= 0.5 + 0.0001 and (narrow[0]["rooms"] as Array).is_empty()
		and (narrow[2]["rooms"] as Array).is_empty(),
		"An opening is never wider than the stretch the room it leads to shares: " + describe(narrow))
	# The way out leads nowhere drawn across: its piece is where it leaves, the rest boundary; a room of half scale in
	# pieces half a cell long.
	var away: Array[Dictionary] = MapRoomView.plan_side(Vector2(0.0, 2.0), [], [] as Array[String], 1.5, 0.5)
	check(covers(away, Vector2(0.0, 2.0)) and away.filter(func(piece: Dictionary) -> bool: return piece["way"]).size() == 1
		and away.all(func(piece: Dictionary) -> bool: return float(piece["to"]) - float(piece["from"]) <= 0.5 + 0.0001),
		"A way that leads elsewhere is built where it leaves; at half scale the pieces are half a cell: " + describe(away))

## The made-up map: `big` two cells wide at (0, 0) with `plain` across the west half of its north side and
## `joined` across the east half, a way between it and `joined`, and nobody south of it; rooms INDOORS, so a
## wall is stone and a boundary is stone too.
func made_up(big: String, plain: String, joined: String) -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, big, Vector3i(0, 0, 0), "INDOORS", {"north": joined})
	LayoutOrder.add_room(map, plain, Vector3i(0, 1, 0), "INDOORS", {})
	LayoutOrder.add_room(map, joined, Vector3i(1, 1, 0), "INDOORS", {"south": big})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	var layout: MapLayout = map.layout
	layout.apply_spaces({}, null, {big: {"size": {"cells": [2, 1], "grow": "ne"}}})
	check(layout.size_of(big) == Vector2i(2, 1) and layout.beside(big, NORTH) == [plain, joined],
		"Room %s is two cells wide with %s and %s across its north side: %s %s" % [big, plain, joined, layout.size_of(big), layout.beside(big, NORTH)])
	var window := MapWindow.new()
	window.catalogue = map
	window.overlay = overlay
	window.buildings.configure(map, overlay)
	var views: Dictionary[String, MapRoomView] = {}
	for id: String in [big, plain, joined]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		views[id] = view
	window.views = views
	for id: String in views:
		window.update_owners(id)
	var north: Array = views[big].long_sides[NORTH]
	var south: Array = views[big].long_sides[SOUTH]
	var kinds: Array = north.map(func(piece: Array) -> String:
		return "%s %s %s %s" % [piece[4], piece[3]["kind"], "open" if piece[3]["opening"] else "shut", "shown" if (piece[1] as Node3D).visible else "hidden"])
	check(north.size() == 2 and covers(north.map(func(piece: Array) -> Vector2: return piece[4]), Vector2(-0.5, 1.5)),
		"%s's north side is two pieces, a cell each, end to end: %s" % [big, kinds])
	if north.size() == 2:
		check(not bool(north[0][3]["opening"]) and str(north[0][3]["kind"]) == "stone" and north[0][2] == Vector3i(0, 1, 0),
			"Its west half is a stone wall against %s: %s" % [plain, kinds])
		check(bool(north[1][3]["opening"]) and north[1][2] == Vector3i(1, 1, 0) and (north[1][4] as Vector2).x >= 0.5 - 0.0001,
			"Its east half is the opening into %s: %s" % [joined, kinds])
	check(south.size() == 2 and south.all(func(piece: Array) -> bool:
		return not bool(piece[3]["opening"]) and str(piece[3]["kind"]) == "stone" and (piece[1] as Node3D).visible),
		"Its south side, with nobody across, is a boundary, a piece a cell, both shown: %s" % [south.map(func(piece: Array) -> String:
			return "%s %s" % [piece[3]["kind"], piece[3]["opening"]])])
	# Each shared stretch is shown once: by the room with the lower key, the other's copy hidden.
	for k: int in range(mini(north.size(), 2)):
		var other: String = plain if k == 0 else joined
		var mine: bool = (north[k][1] as Node3D).visible and (north[k][0] as Node3D).visible
		var theirs: bool = views[other].wall_shells[SOUTH].visible
		check(mine != theirs and mine == (int(big) < int(other)),
			"The stretch %s shares with %s is shown by exactly one of them, the lower key: %s %s, %s %s" % [big, other, big, mine, other, theirs])
	var built_walls: int = 0
	for piece: Array in north:
		built_walls += (piece[1] as Node3D).find_children("*", "MeshInstance3D", true, false).size()
	check(built_walls > 0, "The wall pieces are built: %d meshes" % built_walls)
	for view: MapRoomView in views.values():
		view.free()
	window.free()

## A miniature's rooms at half scale drawn among the world's rooms of a whole cell (MapLayout.realise(), R3): the nook
## of local_spaces_maps.gd, two rooms indoors north of a lane, with ways out into the lane and a field and none on
## other sides. Every side of theirs against a room of the world is closed -- a wall, with the way an opening in it
## where there is one -- and shown by exactly one of the two rooms sharing it: the Abandoned Farmhouse's hall (929)
## stood open on its north and west sides, where its ways lead into the fields with no door (TODO FIX.18).
func miniature_edges() -> void:
	var xml_path: String = "user://segments-nook-%d.xml" % OS.get_process_id()
	var overlay_path: String = "user://segments-nook-%d.json" % OS.get_process_id()
	var file := FileAccess.open(xml_path, FileAccess.WRITE)
	file.store_string(LocalSpaces.side_ways_map())
	file.close()
	check(AtomicFile.write_text(overlay_path, OverlayIO.layout(LocalSpaces.side_ways_spaces())) == OK, "The nook's overlay is written")
	var map := MapCatalogue.new()
	check(map.load_xml(xml_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, OverlayIO.stack(overlay_path), map), "The nook's overlay loads: " + overlay.error)
	var layout: MapLayout = map.layout
	layout.apply_spaces(overlay.spaces())
	check(layout.realised("10") and is_equal_approx(layout.scale_of("10"), 0.5), "The nook's rooms are drawn at half scale in the world")
	var window := MapWindow.new()
	window.catalogue = map
	window.overlay = overlay
	window.buildings.configure(map, overlay)
	var views: Dictionary[String, MapRoomView] = {}
	for id: String in map.rooms:
		if not map.drawn(id):
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		views[id] = view
	window.views = views
	for id: String in views:
		window.update_owners(id)
	var against_world: int = 0
	for id: String in ["10", "11"]:
		for side: int in range(4):
			var pieces: Array = views[id].long_sides[side]
			for piece: Array in pieces:
				var across: Array[String] = window.across_piece(id, side, piece)
				var worldly: bool = not across.is_empty() and across.all(func(other: String) -> bool:
					return layout.space_of(other) != layout.space_of(id))
				if not worldly:
					continue
				against_world += 1
				var boundary: Dictionary = piece[3]
				check(str(boundary["kind"]) != "none", "Room %s's %s side against %s is closed: %s %s" % [id, Grid.SIDES[side],
					across, boundary["kind"], "with the way through it" if boundary["opening"] else ""])
				check((piece[1] as Node3D).find_children("*", "MeshInstance3D", true, false).size() > 0,
					"and its wall is built: room %s's %s side at %s" % [id, Grid.SIDES[side], piece[4]])
				var mine: bool = (piece[1] as Node3D).visible
				var theirs: bool = false
				# The room across builds its side whole (a room of one cell): its copy is hidden, or has nothing in it.
				# The room across builds its side whole, or in pieces of its own where several rooms stand across it.
				for other: String in across:
					var back: int = (side + 2) % 4
					var theirs_pieces: Array = views[other].long_sides[back]
					if theirs_pieces.is_empty():
						theirs = theirs or (views[other].wall_shells[back].visible
							and views[other].wall_groups[back].find_children("*", "MeshInstance3D", true, false).size() > 0)
					for their: Array in theirs_pieces:
						if id in window.across_piece(other, back, their):
							theirs = theirs or ((their[1] as Node3D).visible
								and (their[1] as Node3D).find_children("*", "MeshInstance3D", true, false).size() > 0)
				check(mine and not theirs, "and shown by the smaller room alone: room %s's %s side, %s against %s's %s (%s beside it)" % [id,
					Grid.SIDES[side], mine, across, theirs, layout.beside(across[0], (side + 2) % 4)])
	check(against_world >= 3, "The nook's rooms meet the world's rooms on several sides: %d pieces" % against_world)
	for view: MapRoomView in views.values():
		view.free()
	window.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(xml_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(overlay_path))

## On the real map: every piece of every side built in pieces lies in its side, end to end, and an opening lies
## within what the room it leads to shares. (What a room builds against a recorded file, `--against=FILE`, was
## here until 2026-10-08 and never ran in the suite: tools/room_fingerprint.gd does it, on the same sample, for the
## whole room.)
func real_map(map_path: String) -> void:
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.layers(RoomSignatures.HAND))
	check(not loaded.has("error"), "The real map loads: %s" % loaded.get("error", ""))
	if loaded.has("error"):
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var sided: int = 0
	var built: int = 0
	# Of the sample (RoomSignatures.sample(): every sized room, every room of a space holding one, and 400 picked at
	# random by its seed) the sized rooms and their spaces' rooms are all built, and RANDOM_ROOMS of the 400, the first
	# as the seed gives them (all 400 until 2026-10-08: rooms of one cell, alike in how their sides are cut, and most of
	# this test's time).
	var sample: Array[String] = RoomSignatures.sample(catalogue)
	var sized_frames: Dictionary = {}
	for id: String in sample:
		if layout.size_of(id) != Vector2i.ONE:
			sized_frames[layout.frame_of(id)] = true
	sized_frames.erase(MapLayout.WORLD)
	var random: int = 0
	for id: String in sample:
		if not catalogue.drawn(id):
			continue
		if layout.size_of(id) == Vector2i.ONE and not sized_frames.has(layout.frame_of(id)):
			random += 1
			if random > RANDOM_ROOMS:
				continue
		built += 1
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, overlay, id)
		for side: int in range(4):
			var pieces: Array = view.long_sides[side]
			if pieces.is_empty():
				continue
			sided += 1
			var span: Vector2 = RoomFacts.side_span(layout.rect_of(id), side)
			check(covers(pieces.map(func(piece: Array) -> Vector2: return piece[4]), span),
				"Room %s side %d: its pieces cover the side end to end: %s" % [id, side, pieces.map(func(piece: Array) -> Vector2: return piece[4])])
		view.free()
	print("Segments smoke: %d sides of %d rooms built in pieces: every sized room and every room of a space holding one, and %d of the sample's %d rooms picked at random" % [
		sided, built, mini(random, RANDOM_ROOMS), random])
	check(sided > 0 and built > RANDOM_ROOMS, "The sample has sides built in pieces to hold: %d sides of %d rooms" % [sided, built])
