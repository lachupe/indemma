extends SceneTree

# Where every room of the map stands and what sky it has, one line a room, for a whole-map comparison before and after
# a change to found.json or to a layer (docs/current/map-knowledge.md, "The found layer"; tools/found_refresh.sh --compare): the
# map laid out as the game lays it out with the shipped layers (MapOverlay.DEFAULTS, found.json among them; never the
# user's overlay), and per room, tab-separated and sorted by key: its key, its name, its frame, its space, the space's
# display, its cell in the frame, its place in the world to a hundredth, its rectangle, its sky (RoomSky.sky_of()).
# `diff` of two such files names the rooms a change moved or gave another sky, and nothing else differs.
#
#   ./run.sh --headless --no-header --script tools/found_stands.gd -- --map=$(tools/store_paths.py map) --out=FILE \
#       [--found=PATH] [--layer=SHIPPED=PATH ...]
#
# --found=PATH reads that file in place of data/overlays/found.json (the file as it was before a run, say);
# --layer=res://data/overlays/readings.json=PATH reads PATH in place of that shipped layer. Nothing is written but --out.
# Exit codes: 0 written; 1 the map did not lay out; 2 usage.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var map_path: String = HeadlessWorld.require()
	var out: String = ""
	var swaps: Dictionary = {}
	out = HeadlessWorld.argument("out", out)
	if not HeadlessWorld.argument("found").is_empty():
		swaps[FoundLayer.PATH] = HeadlessWorld.argument("found")
	for layer_swap: String in HeadlessWorld.values("layer"):
		var parts: PackedStringArray = layer_swap.split("=", true, 1)
		if parts.size() == 2:
			swaps[parts[0]] = parts[1]
	if map_path.is_empty() or out.is_empty():
		push_error("found_stands: --map= and --out= are needed")
		quit(2)
		return
	var stack: Array[String] = []
	for shipped: String in HeadlessWorld.layers():
		stack.append(str(swaps.get(shipped, shipped)))
	var loaded: Dictionary = MapReportTool.load_map(map_path, stack, false)
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var lines: PackedStringArray = []
	for id: Variant in catalogue.rooms:
		var room: String = str(id)
		var frame: StringName = layout.frame_of(room)
		var space: StringName = layout.space_of(room)
		var local: Vector3 = layout.local_position(room)
		var world: Vector3 = RectIndex.frame_in(layout, frame, MapLayout.WORLD) * Vector3(local.x * Grid.SIZE, local.z * Grid.LEVEL_HEIGHT, -local.y * Grid.SIZE)
		var rect: Rect2 = layout.rect_of(room)
		lines.append("\t".join(PackedStringArray([OverlayKeys.stable_key(catalogue, room), str(catalogue.rooms[room].get("name", "")),
			str(frame), str(space), str(layout.space(space).get("display", "")) if space != MapLayout.WORLD else "",
			"%.3f,%.3f,%.3f" % [local.x, local.y, local.z], "%.2f,%.2f,%.2f" % [world.x, world.y, world.z],
			"%.3f,%.3f,%.3f,%.3f" % [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
			RoomSky.sky_of(catalogue, overlay, room, layout)])))
	lines.sort()
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("found_stands: cannot write %s" % out)
		quit(1)
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("found_stands: %d rooms, %d spaces -> %s" % [lines.size(), SpaceNesting.space_ids(layout).size(), out])
	quit(0)
