extends SceneTree

# What the path rules (src/shared/map/path_rules.gd, docs/current/ground-and-ways.md, "Trodden paths") make of a map's exit lines: of the exit ends the
# client draws as lines today (ExitLines.jumps_of(), the world's frame and every other, inside places off, Discovery
# off), how many are paths of each kind (X, W, K, UNDER), how many are steep (a course that fails only the height limits,
# PathRecord.steep: drawn as a path that climbs since package P8), how many lead into a deathtrap (the death mark only), and how
# many lines are left besides, with why each stays one. For the whole world, and for a box of rooms round a room. Headless; it
# loads the map and the layers as the map report does (MapReportTool.load_map(), which keeps the land) and writes
# nothing.
#
#   ./run.sh --headless --script tools/path_rules_report.gd -- --map=$(tools/store_paths.py map) [--overlay=PATH ...] \
#       [--around=7519 --radius=6] [--list]
#
# --around=ROOM keeps the ends either of whose rooms stands within --radius cells (default 6) of ROOM's cell, east and
# north, on any storey and in the world's frame. --mask=AREA keeps those of an area's rooms in
# data/world/pandora_match.json (`areas.<AREA>.mask`, overlay keys): --mask=misty-block is the block the design's counts
# were made on. --list prints every path and every line left in the box (or in the world without either).

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var around: String = ""
	var radius: int = 6
	var listed: bool = false
	var mask: String = ""
	mask = HeadlessWorld.argument("mask", mask)
	around = HeadlessWorld.argument("around", around)
	radius = int(HeadlessWorld.argument("radius", str(radius)))
	listed = listed or HeadlessWorld.flag("list")
	if map_path.is_empty():
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var result: LayoutPipeline.LayoutResult = loaded["result"]
	var layout: MapLayout = catalogue.layout
	print("Path rules on %s: %d ends are paths, worked out in %d ms (%s)" % [map_path.get_file(), layout.paths.size(),
		int(result.timings.get("paths_ms", -1)), "with the land's classes" if result.surface != null and result.surface.loaded else "no land"])
	var lines: Node = ExitLines.new()
	lines._catalogue = catalogue
	lines._overlay = overlay
	# The lines the client drew before the path rules' switch (on since 2026-10-03): the paths are counted against them.
	lines.set_use_paths(false)
	catalogue.maze.adopt(overlay)
	var ctx: PathRules.Context = PathRules.context(layout, catalogue, overlay, result.surface)
	var box: Dictionary[String, bool] = {}
	if not around.is_empty():
		if not catalogue.rooms.has(around):
			push_error("No room %s on the map" % around)
			quit(1)
			return
		var centre: Vector3i = layout.cell_of(around)
		for id: String in catalogue.rooms:
			var cell: Vector3i = layout.cell_of(id)
			if layout.frame_of(id) == MapLayout.WORLD and absi(cell.x - centre.x) <= radius and absi(cell.y - centre.y) <= radius:
				box[id] = true
	if not mask.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/world/pandora_match.json"))
		var area: Variant = (parsed as Dictionary).get("areas", {}).get(mask) if parsed is Dictionary else null
		if not area is Dictionary:
			push_error("No area %s in data/world/pandora_match.json" % mask)
			quit(1)
			return
		for key: Variant in (area as Dictionary).get("mask", []):
			var id: String = SpaceNesting.resolve_key(layout, str(key))
			if not id.is_empty():
				box[id] = true
	var world: Dictionary = tally(catalogue, layout, lines, ctx, {}, listed and box.is_empty())
	print_tally("World", world)
	if not around.is_empty():
		var near: Dictionary = tally(catalogue, layout, lines, ctx, box, listed)
		print_tally("Round %s (%s), %d cells either way: %d rooms" % [around, catalogue.rooms[around].get("name", ""), radius, box.size()], near)
	elif not mask.is_empty():
		print_tally("The area %s: %d rooms" % [mask, box.size()], tally(catalogue, layout, lines, ctx, box, listed))
	lines.free()
	quit(0)

## The ends the client draws as lines today, either of whose rooms is in `box` (every end for an empty box), counted:
## "today", each path kind, "death", "left", and the lines left by why (PathRules.classify()'s reasons, "up/down" and
## "frame" for the ends it does not classify).
static func tally(catalogue: MapCatalogue, layout: MapLayout, lines: Node, ctx: PathRules.Context, box: Dictionary[String, bool],
		listed: bool) -> Dictionary:
	var counts: Dictionary = {"today": 0, "X": 0, "W": 0, "W-river": 0, "K": 0, "UNDER": 0, "steep": 0, "death": 0, "left": 0}
	var why: Dictionary = {}
	for id: String in catalogue.rooms:
		for way: Dictionary in lines.jumps_of(id):
			var to: String = str(way["to"])
			if not box.is_empty() and not box.has(id) and not box.has(to):
				continue
			var direction: String = str(way["direction"])
			counts["today"] = int(counts["today"]) + 1
			var path: PathRecord = layout.path_of(id, direction) if direction in Grid.SIDES else null
			if path != null and path.steep and (path.to == to or path.from == to):
				counts["steep"] = int(counts["steep"]) + 1
				if listed:
					print("  steep %s %s (%s) %s to %s (%s): %s" % [path.kind, id, catalogue.rooms[id].get("name", ""), direction, to,
						catalogue.rooms[to].get("name", ""), path])
				continue
			if path != null and (path.to == to or path.from == to):
				var kind: String = path.kind + ("-river" if path.kind == PathRecord.W and path.river else "")
				counts[kind] = int(counts[kind]) + 1
				if path.kind == PathRecord.W and path.river:
					counts["W"] = int(counts["W"]) + 1
				if listed:
					print("  path %s %s (%s) %s to %s (%s): %s" % [kind, id, catalogue.rooms[id].get("name", ""), direction, to,
						catalogue.rooms[to].get("name", ""), path])
				continue
			var reason: String = "up/down"
			if direction in Grid.SIDES:
				reason = str(PathRules.classify(ctx, id, direction, to))
			if reason == "death":
				counts["death"] = int(counts["death"]) + 1
				continue
			counts["left"] = int(counts["left"]) + 1
			why[reason] = int(why.get(reason, 0)) + 1
			if listed:
				print("  line %s %s (%s) %s to %s (%s) %s -> %s" % [reason, id, catalogue.rooms[id].get("name", ""), direction, to,
					catalogue.rooms[to].get("name", ""), layout.cell_of(id), layout.cell_of(to)])
	counts["why"] = why
	# Sideways climbs (package P8): up or down exit ends drawn as a steep W; no line today (ExitLines.jump()), so their own
	# column, apart from the lines.
	counts["sideways"] = 0
	for key: String in layout.paths:
		var parts: PackedStringArray = key.split("|")
		if parts.size() != 2 or not parts[1] in ["up", "down"]:
			continue
		var path: PathRecord = layout.paths[key]
		var other: String = path.to if path.from == parts[0] else path.from
		if not box.is_empty() and not box.has(parts[0]) and not box.has(other):
			continue
		counts["sideways"] = int(counts["sideways"]) + 1
		if listed:
			print("  climb %s (%s) %s to %s (%s): %s" % [parts[0], catalogue.rooms[parts[0]].get("name", ""), parts[1], other,
				catalogue.rooms[other].get("name", ""), path])
	return counts

static func print_tally(title: String, counts: Dictionary) -> void:
	print("%s: %d ends drawn as lines today; paths X %d, W %d (river %d), K %d, UNDER %d; steep %d; death %d; %d lines left; sideways climbs %d" % [title,
		counts["today"], counts["X"], counts["W"], counts["W-river"], counts["K"], counts["UNDER"], counts["steep"], counts["death"],
		counts["left"], counts["sideways"]])
	var why: Dictionary = counts["why"]
	var keys: Array = why.keys()
	keys.sort()
	var parts: PackedStringArray = []
	for key: Variant in keys:
		parts.append("%s %d" % [key, why[key]])
	print("  lines left by why: %s" % ", ".join(parts))
