extends SceneTree

# Exits census (FEAT.142 package 0; from the 2026-10-28 exits and openings study): what the client draws today at every exit of the map, as JSON. Read-only;
# nothing is written but --out. Same layout load as Indemma tools/readings_dryrun_today.gd and the fixtures study's
# fixtures_today.gd (shipped layers, Discovery off). Run from the Indemma checkout:
#
#   ./run.sh --headless --script tools/exits_today.gd -- --map=$(tools/store_paths.py map) --out=<file>
# then tools/exits_census.py --today=<file> classifies every exit.
#
# Per room (all rooms of the map):
#   frame, space, family, storey, realised, deathtrap
#   sides:   per side (west north east south), MapPresentation.boundary(): kind, opening, door, mouth, named, bank, sea;
#            climb_side(); the model standing at a portal's way in there (layout.side_door()), door_only()
#   exits:   per exit: door name as the client derives it (EdgeRules.door_called() for a side, MapPresentation.door_name()
#            otherwise), door_family(), secret_door(), EdgeRules.hidden_cover(); for up/down RoomWays.way_of()
#            (kind, origin, material) and layout.way_door()
#   props:   the room's props on a side (kind[:look]@side) of the doorway kinds and gate-like kinds
#   portals: layout.portals_from(room): dir, look, icon, model, by, front, inside, space
# Per space: name, family, display, icon, kind, rule, origin, model, members, front way.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const SIDE_PROPS: Array[String] = ["archway", "portcullis", "gate", "door", "arch", "stair", "ladder", "trapdoor", "well", "bridge"]

func _initialize() -> void:
	var map_path: String = ""
	var out: String = ""
	map_path = HeadlessWorld.argument("map", map_path)
	out = HeadlessWorld.argument("out", out)
	if map_path.is_empty() or out.is_empty() or not FileAccess.file_exists(map_path):
		push_error("exits_today.gd needs --map=<MMapper XML> --out=<file>")
		quit(1)
		return
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, HeadlessWorld.stack([]), options)
	if not result.error.is_empty():
		push_error(result.error)
		quit(1)
		return
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = catalogue.layout
	var rooms: Dictionary = {}
	var done: int = 0
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.rooms[id].get("exits", {})
		var space: StringName = layout.space_of(id)
		var record: Dictionary = {"frame": str(layout.frame_of(id)), "space": str(space), "family": layout.family_of(space),
			"storey": layout.storey_of(id), "realised": layout.realised(id), "deathtrap": layout.deathtrap(id),
			"drawn": catalogue.drawn(id)}
		var sides: Dictionary = {}
		for side: int in range(4):
			var direction: String = MapPresentation.SIDES[side]
			var b: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side, null, true, result.layout)
			var s: Dictionary = {"kind": str(b.get("kind", "")), "opening": bool(b.get("opening", false)),
				"door": bool(b.get("door", false)), "mouth": bool(b.get("mouth", false)), "named": bool(b.get("named", false)),
				"bank": str(b.get("bank", "")), "sea": bool(b.get("sea", false)),
				"climb": MapPresentation.climb_side(catalogue, id, side)}
			var side_door: Dictionary = layout.side_door(id, side)
			if not side_door.is_empty():
				s["side_door"] = str(side_door.get("space", ""))
			var only: StringName = layout.door_only(id, side)
			if not str(only).is_empty():
				s["door_only"] = str(only)
			sides[direction] = s
		record["sides"] = sides
		var exits_out: Dictionary = {}
		for direction: String in exits:
			var entry: Dictionary = exits[direction]
			var side: int = MapPresentation.SIDES.find(direction)
			var called: String = ""
			var cover: String = ""
			if side >= 0:
				called = EdgeRules.door_called(catalogue, overlay, id, side, entry)
				cover = EdgeRules.hidden_cover(catalogue, overlay, id, side, entry)
			else:
				called = MapPresentation.door_name(catalogue, id, direction)
			var e: Dictionary = {"called": called, "family": MapPresentation.door_family(called),
				"secret": MapPresentation.secret_door(entry), "cover": cover,
				"visible": MapPresentation.visible_exit(entry)}
			# FEAT.158: the one-way's kind, from its one owner (OneWayKind), of the room a step takes; "" both ways.
			var taken: String = MapPresentation.step_target(catalogue, id, direction)
			if not taken.is_empty() and taken != id and MapPresentation.one_way(catalogue, id, direction, taken):
				e["one_way_kind"] = str(OneWayKind.of(catalogue, id, direction, taken).get("kind", ""))
				e["says_one_way"] = MapPresentation.says_one_way(catalogue, id, direction, taken, false)
				# FIX.321: the way back exists but nobody mapped it; said one way before the fix where neither at random nor in a maze.
				e["back_unmapped"] = MapPresentation.back_unmapped(catalogue, direction, taken)
				e["was_said_one_way"] = not MapPresentation.shifting_exit(entry) and not MapPresentation.maze_room(catalogue, id)
			if side < 0:
				var way: Dictionary = RoomWays.way_of(catalogue, overlay, id, direction)
				e["way"] = {"kind": str(way.get("kind", "")), "origin": str(way.get("origin", "")),
					"material": str(way.get("material", "")), "said": str(way.get("said", ""))}
				var way_door: Dictionary = layout.way_door(id, direction)
				if not way_door.is_empty():
					e["way_door"] = str(way_door.get("space", ""))
			exits_out[direction] = e
		record["exits"] = exits_out
		var props: Array = []
		for item: Dictionary in overlay.room_items(catalogue, id, false):
			var prop: String = str(item.get("prop", ""))
			var kind: String = prop.split("@")[0].split(":")[0]
			if kind in SIDE_PROPS or prop.contains("@"):
				props.append({"prop": prop, "origin": str(item.get("origin", ""))})
		record["props"] = props
		var portals: Array = []
		for portal: Dictionary in layout.portals_from(id):
			portals.append({"dir": str(portal.get("dir", "")), "look": str(portal.get("look", "")),
				"icon": str(portal.get("icon", "")), "model": str(portal.get("model", "")), "by": str(portal.get("by", "")),
				"front": bool(portal.get("front", false)), "inside": bool(portal.get("inside", false)),
				"to": str(portal.get("to", "")), "space": str(portal.get("space", portal.get("id", "")))})
		record["portals"] = portals
		rooms[id] = record
		done += 1
		if done % 5000 == 0:
			print("exits_today: %d rooms" % done)
	var spaces: Dictionary = {}
	for space_id: StringName in SpaceNesting.space_ids(layout):
		var sr: Dictionary = layout.space(space_id)
		var said: Dictionary = {}
		for field: String in ["name", "family", "display", "display_by", "icon", "icon_by", "kind", "rule", "origin", "model",
				"outside", "parent", "dark"]:
			if sr.has(field):
				said[field] = str(sr[field])
		said["members"] = (sr.get("members", []) as Array).size()
		var front: Dictionary = layout.front_way(space_id)
		said["front"] = {"room": str(front.get("room", "")), "dir": str(front.get("dir", "")), "to": str(front.get("to", ""))}
		spaces[str(space_id)] = said
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema": 1, "rooms": rooms, "spaces": spaces}))
	file.close()
	print("exits_today: %d rooms -> %s" % [rooms.size(), out])
	quit(0)
