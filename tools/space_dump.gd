extends SceneTree

# Where the rooms of one local space stand as the layout lays them out, as JSON: for measuring a placement against
# another one. Headless; it loads the map and the
# layers as the map report does and writes nothing but --out.
#
#   ./run.sh --headless --script tools/space_dump.gd -- --map=$(tools/store_paths.py map) --space=patch:mume:1399634 \
#       --out=/tmp/moria-today.json [--overlay=PATH ...]
#
# --overlay=PATH, repeatable, lays files over the shipped layers (the shipped layers alone with none). Each room:
# its key, name, terrain, MMapper's cell, its centre in cells of the space's frame, storey, size, elevation, the
# height it is drawn at in the space's frame, and its exits to rooms of the space with, for a way up or down,
# whether the layout holds the two rooms stacked (WayRules.stacked()), and for every exit: `jump`, whether its two
# rooms do not touch (ExitLines.jump(), but for a RANDOM or SPECIAL exit as there; a maze's rooms, which the game draws
# no lines for, are not told apart here), which until 2026-10-02 was a line; `stub`, whether it is then a way to
# another storey of the space, drawn as a stair or a doorway and no line (FarWays); `line`, a jump that is no stub: a
# level way between two rooms of the space that do not touch, which the placer counts as left over, and which the game
# draws as a line only with Map > Exit lines inside places ticked (a doorway and its words otherwise).
#
#   ./run.sh --headless --script tools/space_dump.gd -- --map=$(tools/store_paths.py map) --all --out=<scratch>/spaces.json
#       [--against=<scratch>/spaces-before.json]
#
# --all writes the layout fingerprint of every space instead (FEAT.83, docs/tasks/archive/space-model/DESIGN.md 3.1): each
# space's parent, display, icon, kind, main way (front_room, front_side, front_stair, front_into), front_fit
# (LayoutPlacement.put_fit()), scale, box, fallbacks and transforms, and its Portals
# (`portals`: key, look, at, size, facing, storey; MapLayout.portals_of()); each room's
# frame, space, centre, storey, size and whether it is realised; the stale positions, the rooms the map moved
# (`base_moved`) and the warnings. --against compares with a file written before and prints the first differences;
# exit 1 if any. A part the file written before lacks is not compared (a part added since).
#
#   ./run.sh --headless --script tools/space_dump.gd -- --map=$(tools/store_paths.py map) --discovery|--walker
#       --out=/tmp/discovery.json [--against=/tmp/discovery-before.json]
#
# The two fixtures of DESIGN 3.1, compared as --all is. --discovery: Discovery mode on, a fixed walk (seeded steps from
# every WALK_EVERY-th room, a secret door found where one is walked through), then each space's way_in_known,
# space_drawn and space_streamed, each side door's and each way door's space drawn, and every footprint and side-door
# cell of the world with building_drawn(). --walker: every crossing of every space, in and out, with
# RectIndex.crossing() (enter or leave, main, side, arrival side, jump), whether it is walked (RectIndex.adjacent()
# across a compass side) and RectIndex.main_door().
#
#   ./run.sh --headless --script tools/space_dump.gd -- --map=$(tools/store_paths.py map) --nodes
#       --out=/tmp/nodes.json [--against=/tmp/nodes-before.json]
#
# --nodes (FEAT.83 step 1b, DESIGN 3.2): after the discovery fixture's walk, the LocalSpaceRoot of every space with a
# Portal or its main way (MapLayout.front_way()) from a room the walk visited, and of every side door of the map, built at the origin cell in the frame a
# window draws it in (a miniature's rooms are not built; its lids are, by follow()), each as its nodes (name, class,
# place, mesh, material, metas; RoomFingerprint.walk()), compared as --all is.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")
const RoomFingerprint = preload("res://tools/room_fingerprint.gd")

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var space: StringName = &""
	var out: String = ""
	var all: bool = false
	var fixture: String = ""
	var against: String = ""
	all = all or HeadlessWorld.flag("all")
	for kind: String in ["discovery", "walker", "nodes"]:
		if HeadlessWorld.flag(kind):
			fixture = kind
	against = HeadlessWorld.argument("against", against)
	space = StringName(HeadlessWorld.argument("space", String(space)))
	out = HeadlessWorld.argument("out", out)
	if map_path.is_empty() or (space == &"" and not all and fixture.is_empty()) or out.is_empty():
		push_error("space_dump: --map=, --space= (or --all, --discovery, --walker) and --out= are needed")
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var layout: MapLayout = catalogue.layout
	if all:
		quit(dump_all(catalogue, out, against))
		return
	if fixture == "discovery":
		quit(write_compared(discovery_fixture(catalogue), "discovery", out, against))
		return
	if fixture == "walker":
		quit(write_compared(walker_fixture(catalogue), "walker", out, against))
		return
	if fixture == "nodes":
		quit(write_compared(nodes_fixture(catalogue, loaded["overlay"]), "nodes", out, against))
		return
	var record: Dictionary = layout.space(space)
	if record.is_empty():
		push_error("space_dump: no space %s" % space)
		quit(1)
		return
	var rooms: Dictionary = {}
	for id: String in record["members"]:
		var centre: Vector2 = layout.centre_of(id)
		var dims: Vector2 = layout.dims_of(id)
		var exits: Dictionary = {}
		for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
			var targets: Array = []
			var flags: Array = catalogue.rooms[id]["exits"].get(direction, {}).get("flags", [])
			var plain: bool = "EXIT" in flags and not "RANDOM" in flags and not "SPECIAL" in flags
			for target: String in ExitRule.of_room(layout.rooms, id, direction):
				if target == id or layout.space_of(target) != space:
					continue
				var jump: bool = plain and ExitLines.jump(layout, id, direction, target)
				var way: Dictionary = {"to": SpaceRead.key_of(layout, target), "jump": jump, "stub": jump and FarWays.leaves_storey(layout, id, target),
					"line": jump and not FarWays.leaves_storey(layout, id, target)}
				if direction in MapLayout.VERTICAL:
					way["stacked"] = WayRules.stacked(layout, id, target, direction)
				else:
					way["adjacent"] = RectIndex.adjacent(layout, id, target, MapLayout.HORIZONTAL.find(direction))
				targets.append(way)
			if not targets.is_empty():
				exits[direction] = targets
		rooms[SpaceRead.key_of(layout, id)] = {
			"id": id, "name": str(catalogue.rooms[id].get("name", "")), "terrain": catalogue.field(id, "terrain", ""),
			"mm": catalogue.rooms[id]["map_position_enu"], "at": [centre.x, centre.y], "storey": layout.storey_of(id),
			"size": [dims.x, dims.y], "elevation": layout.ground.raise_of(id),
			"height": RectIndex.room_transform(layout, id, space).origin.y, "exits": exits,
		}
	var stale: Array = []
	for item: Dictionary in layout.places.stale:
		if layout.space_of(str(item["room"])) == space:
			stale.append("%s: %s" % [item["room"], item["text"]])
	var warnings: Array = []
	for warning: String in layout.warnings:
		if warning.contains(str(space)):
			warnings.append(warning)
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"space": str(space), "front_room": SpaceRead.key_of(layout, SpaceSchema.front_room(record)),
		"front_to": SpaceRead.key_of(layout, SpaceSchema.front_into(record)), "display": str(record.get("display", "")), "rooms": rooms,
		"stale": stale, "warnings": warnings}, " "))
	file.close()
	print("space_dump: %s, %d rooms, %d stale, %d warnings -> %s" % [space, rooms.size(), stale.size(), warnings.size(), out])
	quit(0)

## The layout fingerprint of every space and room (--all) into `out`; with `against`, the differences from that file
## printed, and 1 where there are any.
func dump_all(catalogue: MapCatalogue, out: String, against: String) -> int:
	var layout: MapLayout = catalogue.layout
	var spaces: Dictionary = {}
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		var said: Dictionary = {}
		# The main way (`front`, FEAT.83 step 5): the room outside, its side or its stair, the room inside.
		var front: Dictionary = {"front_room": SpaceSchema.front_room(record), "front_side": SpaceSchema.front_side(record),
			"front_stair": SpaceSchema.front_stair(record), "front_into": SpaceSchema.front_into(record)}
		for field: String in ["parent", "display", "display_by", "icon", "icon_by", "kind", "front_room", "front_side", "front_stair",
				"front_into", "door", "front_fit", "footprint_by", "scale", "fit", "front_level", "box", "fallbacks", "transform", "placement"]:
			if front.has(field):
				said[field] = told(front[field])
			elif record.has(field):
				said[field] = told(record[field])
		said["members"] = (record.get("members", []) as Array).size()
		spaces[str(id)] = said
	var rooms: Dictionary = {}
	for id: String in catalogue.rooms:
		rooms[id] = told([str(layout.frame_of(id)), str(layout.space_of(id)), layout.centre_of(id), layout.storey_of(id),
			layout.dims_of(id), layout.realised(id)])
	# Each space's Portals (MapLayout.portals_of()), the front first: key, look, at, size, facing and storey.
	var portals: Dictionary = {}
	for id: StringName in SpaceRead.space_ids(layout):
		portals[str(id)] = told(layout.portals_of(id).map(func(portal: Dictionary) -> Array:
			return [portal["key"], portal["look"], portal["at"], portal["size"], portal["facing"], portal["storey"]]))
	var dump: Dictionary = {"spaces": spaces, "portals": portals, "rooms": rooms, "stale": told(layout.places.stale),
		"base_moved": told(layout.places.base_moved), "warnings": told(layout.warnings)}
	print("space_dump: all, %d spaces, %d rooms, %d stale, %d warnings -> %s" % [spaces.size(), rooms.size(),
		layout.places.stale.size(), layout.warnings.size(), out])
	return write_compared(dump, "all", out, against)

## `dump` written to `out`; with `against`, the differences from that file printed, part by part (each top-level part a
## dictionary compared key by key), and 1 where there are any. A part `against` lacks is not compared.
func write_compared(dump: Dictionary, what: String, out: String, against: String) -> int:
	var text: String = JSON.stringify(dump, "", true)
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	if what != "all":
		var counted: PackedStringArray = []
		for part: Variant in dump:
			counted.append("%d %s" % [(dump[part] as Dictionary).size(), part])
		print("space_dump: %s, %s -> %s" % [what, ", ".join(counted), out])
	if against.is_empty():
		return 0
	var before: Variant = JSON.parse_string(FileAccess.get_file_as_string(against))
	if not before is Dictionary:
		push_error("space_dump: %s does not read" % against)
		return 1
	var now: Dictionary = JSON.parse_string(text)
	var differing: Array[String] = []
	for part: Variant in before:
		if not now.has(part):
			differing.append("%s gone" % part)
	for part: Variant in now:
		if not (before as Dictionary).has(part):
			continue
		if not now.get(part) is Dictionary or not (before as Dictionary).get(part) is Dictionary:
			if now.get(part) != (before as Dictionary).get(part):
				differing.append("%s differs" % part)
			continue
		var was: Dictionary = before[part]
		var is_now: Dictionary = now[part]
		var keys: Dictionary = {}
		for key: Variant in was:
			keys[key] = true
		for key: Variant in is_now:
			keys[key] = true
		var sorted: Array = keys.keys()
		sorted.sort()
		for key: Variant in sorted:
			if JSON.stringify(was.get(key), "", true) != JSON.stringify(is_now.get(key), "", true):
				differing.append("%s %s: %s -> %s" % [part, key, JSON.stringify(was.get(key), "", true).left(200), JSON.stringify(is_now.get(key), "", true).left(200)])
	for line: String in differing.slice(0, 40):
		print("  " + line)
	print("space_dump: %s against %s: %d differences" % [what, against, differing.size()])
	return 1 if not differing.is_empty() else 0

## The discovery fixture's walk: from every WALK_EVERY-th room of the map (by id), WALK_STEPS steps, seeded.
const WALK_EVERY: int = 25
const WALK_STEPS: int = 60
const WALK_SEED: int = 83

## The discovery fixture (DESIGN 3.1): what Discovery mode draws after a fixed walk. See the header.
func discovery_fixture(catalogue: MapCatalogue) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var walked: int = fixture_walk(catalogue)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var spaces: Dictionary = {}
	for id: StringName in SpaceRead.space_ids(layout):
		spaces[str(id)] = [policy.way_in_known(catalogue, id), policy.space_drawn(catalogue, id), policy.space_streamed(catalogue, id)]
	var doors: Dictionary = {}
	for room: String in layout.doors.side_door_rooms():
		var at: Dictionary = layout.side_models_of(room)
		for side: Variant in at:
			var space := StringName(str((at[side] as Dictionary)["space"]))
			doors["%s|%s" % [room, side]] = [str(space), policy.mapped(room), policy.space_drawn(catalogue, space)]
	var way_table: Dictionary = layout.doors.way_door_table()
	for room: String in way_table:
		for direction: Variant in way_table[room]:
			var space := StringName(str((way_table[room][direction] as Dictionary)["space"]))
			doors["%s|%s" % [room, direction]] = [str(space), policy.mapped(room), policy.space_drawn(catalogue, space)]
	var cells: Dictionary = {}
	for cell: Vector3i in SpaceRead.footprints(layout, MapLayout.WORLD):
		cells[str(cell)] = policy.building_drawn(catalogue, MapLayout.WORLD, cell)
	for cell: Vector3i in layout.doors.side_cells_of(MapLayout.WORLD):
		cells[str(cell)] = policy.building_drawn(catalogue, MapLayout.WORLD, cell)
	var visited: Array = policy.visited.keys()
	visited.sort()
	return {"walk": {"steps": walked, "visited": visited.size(), "secrets": policy.secrets.size(),
		"rooms": ",".join(PackedStringArray(visited)).md5_text()}, "spaces": spaces, "doors": doors, "cells": cells}

## The nodes fixture (--nodes, FEAT.83 step 1b): the LocalSpaceRoots round the discovery fixture's walk. See the header.
func nodes_fixture(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	fixture_walk(catalogue)
	var visited: Array = DiscoveryPolicy.of(catalogue).visited.keys()
	visited.sort()
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var wanted: Dictionary[StringName, bool] = {}
	for room: Variant in visited:
		for portal: Dictionary in layout.portals_from(str(room)):
			wanted[StringName(portal["space"])] = true
	# And a space entered by a way out only (no Portal; MapLayout.front_way()) from such a room.
	for id: StringName in SpaceRead.space_ids(layout):
		if DiscoveryPolicy.of(catalogue).visited.has(str(layout.front_way(id).get("room", ""))):
			wanted[id] = true
	var ids: Array = wanted.keys()
	ids.sort()
	var spaces: Dictionary = {}
	for id: StringName in ids:
		var made := LocalSpaceRoot.new()
		root.add_child(made)
		made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, drawn_in(layout, id))
		made.follow("")
		spaces[str(id)] = node_lines(made)
		made.free()
	var doors: Dictionary = {}
	var rooms: Array = layout.doors.side_door_rooms()
	rooms.sort()
	for room: Variant in rooms:
		var held: Dictionary = layout.side_models_of(str(room))
		var sides: Array = held.keys()
		sides.sort()
		for side: int in sides:
			var made := LocalSpaceRoot.new()
			root.add_child(made)
			made.configure_portal(catalogue, overlay, layout.side_portal(str(room), side), buildings, Vector3i.ZERO, layout.frame_of(str(room)))
			doors["%s|%s|%d" % [held[side]["space"], room, side]] = node_lines(made)
			made.free()
	var count: int = 0
	for lines: Variant in spaces.values() + doors.values():
		count += (lines as Array).size()
	print("space_dump: nodes, %d spaces, %d side doors, %d node lines" % [spaces.size(), doors.size(), count])
	return {"spaces": spaces, "doors": doors}

## The frame a window draws the space `id` in: its parent, or past every miniature it is nested in, the frame that stands in.
static func drawn_in(layout: MapLayout, id: StringName) -> StringName:
	var frame: StringName = StringName(str(layout.space(id).get("parent", MapLayout.WORLD)))
	while frame != MapLayout.WORLD and layout.miniature_space(frame):
		frame = StringName(str(layout.space(frame).get("parent", MapLayout.WORLD)))
	return frame

## A root as text: its own name, place and metas, then every node under it (RoomFingerprint.walk()).
static func node_lines(made: LocalSpaceRoot) -> Array[String]:
	var lines: Array[String] = ["%s %s %s" % [made.name, made.display, RoomFingerprint.place(made.transform)]]
	for meta: String in RoomFingerprint.sorted_metas(made):
		lines.append("meta %s %s" % [meta, RoomFingerprint.told(made.get_meta(meta))])
	RoomFingerprint.walk(null, made, "", lines)
	return lines

## The discovery fixture's walk with Discovery mode on: from every WALK_EVERY-th room (by id), WALK_STEPS seeded steps, a
## secret door found where one is walked through. How many steps were taken.
func fixture_walk(catalogue: MapCatalogue) -> int:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	policy.configure(catalogue, {}, true)
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	var random := RandomNumberGenerator.new()
	random.seed = WALK_SEED
	var walked: int = 0
	for start: int in range(0, ids.size(), WALK_EVERY):
		var at: String = str(ids[start])
		policy.visit(at)
		for step: int in range(WALK_STEPS):
			var ways: Array[Array] = []
			var directions: Array = (catalogue.rooms[at]["exits"] as Dictionary).keys()
			directions.sort()
			for direction: String in directions:
				for target: String in ExitRule.of_room(catalogue.rooms, at, direction):
					if catalogue.rooms.has(target):
						ways.append([direction, target])
			if ways.is_empty():
				break
			var way: Array = ways[random.randi_range(0, ways.size() - 1)]
			if policy.way_unknown(catalogue, at, str(way[0])):
				policy.learn(at, str(way[0]))
			at = str(way[1])
			policy.visit(at)
			walked += 1
	return walked

## The walker crossing fixture (DESIGN 3.1): every crossing of every space, in and out. See the header.
func walker_fixture(catalogue: MapCatalogue) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var crossings: Dictionary = {}
	for id: StringName in SpaceRead.space_ids(layout):
		for crossing: Array in SpaceRead.crossings_of(layout, id):
			for step: Array in [[str(crossing[0]), str(crossing[2])], [str(crossing[2]), str(crossing[0])]]:
				var key: String = "%s>%s" % [step[0], step[1]]
				if crossings.has(key):
					continue
				var side: int = -1
				for direction: String in MapLayout.HORIZONTAL:
					if str(step[1]) in ExitRule.of_room(layout.rooms, str(step[0]), direction):
						side = MapLayout.HORIZONTAL.find(direction)
						break
				crossings[key] = {"crossing": told(RectIndex.crossing(layout, str(step[0]), str(step[1]))),
					"walked": side >= 0 and RectIndex.adjacent(layout, str(step[0]), str(step[1]), side),
					"main_door": RectIndex.main_door(layout, str(step[0]), str(step[1]))}
	return {"crossings": crossings}

## `value` with every vector, transform and other non-JSON value as its text, so that two dumps compare as text.
func told(value: Variant) -> Variant:
	if value is Dictionary:
		var copy: Dictionary = {}
		for key: Variant in value:
			copy[str(key)] = told(value[key])
		return copy
	if value is Array:
		return (value as Array).map(func(item: Variant) -> Variant: return told(item))
	if value is String or value is bool or value is int or value is float or value == null:
		return value
	return str(value)
