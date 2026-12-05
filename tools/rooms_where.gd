extends SceneTree

# Where a list of rooms stands as the layout lays them out with the shipped layers, by MAP id (the id the user's
# screenshots and TODO.md name), and where every room of the map stands, for a before/after of a hand placement:
# what moved, and that nothing else did (tools/rooms_where_diff.py compares two outputs). Headless; writes only --out.
#
#   ./run.sh --headless --script tools/rooms_where.gd -- --map=$(tools/store_paths.py map) --out=FILE \
#       [--rooms=1636,1633,...] [--box=x0,y0,x1,y1 (MMapper cells, every room drawn by MMapper in the box)]
#       [--spaces=patch:mume:10231973,...] [--overlay=PATH ...]
#
# "rooms": {<map id>: {name, key, terrain, mm (MMapper's cell), space, chain (the spaces round it, innermost first),
# frame, at (its centre in cells of its frame), storey, size, world (its place in the world's frame, x y z),
# exits: {<direction>: [{to, name, space, jump (the two rooms do not touch: ExitLines.jump()), adjacent | stacked}]}}}
# "stands": {<map id>: [frame, space, x, y, z, w, h]} for EVERY room of the map (the world place and the size).

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ExitLines = preload("res://src/runtime/world/exit_lines.gd")

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var out: String = ""
	var wanted: Dictionary = {}
	var spaces: Array = []
	var box: Array = []
	out = HeadlessWorld.argument("out", out)
	for id: String in HeadlessWorld.list("rooms"):
		wanted[id] = true
	spaces = Array(HeadlessWorld.list("spaces", PackedStringArray(spaces)))
	for part: String in HeadlessWorld.list("box"):
		box.append(part.to_float())
	if map_path.is_empty() or out.is_empty():
		push_error("rooms_where: --map= and --out= are needed")
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var layout: MapLayout = catalogue.layout
	var stands: Dictionary = {}
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		var mm: Variant = catalogue.rooms[id].get("map_position_enu", [])
		if box.size() == 4 and mm is Array and (mm as Array).size() >= 2:
			var x: float = float(mm[0])
			var y: float = float(mm[1])
			if x >= minf(box[0], box[2]) and x <= maxf(box[0], box[2]) and y >= minf(box[1], box[3]) and y <= maxf(box[1], box[3]):
				wanted[id] = true
		if str(layout.space_of(id)) in spaces:
			wanted[id] = true
		var place: Vector3 = world_of(layout, id)
		var dims: Vector2 = layout.dims_of(id)
		stands[id] = [str(layout.frame_of(id)), str(layout.space_of(id)), snappedf(place.x, 0.001), snappedf(place.y, 0.001),
			snappedf(place.z, 0.001), dims.x, dims.y]
	var rooms: Dictionary = {}
	for id: String in wanted:
		if not catalogue.rooms.has(id):
			rooms[id] = {"missing": true}
			continue
		var centre: Vector2 = layout.centre_of(id)
		var dims: Vector2 = layout.dims_of(id)
		var place: Vector3 = world_of(layout, id)
		var exits: Dictionary = {}
		for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
			var targets: Array = []
			var flags: Array = catalogue.rooms[id]["exits"].get(direction, {}).get("flags", [])
			var plain: bool = "EXIT" in flags and not "RANDOM" in flags and not "SPECIAL" in flags
			for target: String in ExitRule.of_room(layout.rooms, id, direction):
				var way: Dictionary = {"to": target, "name": str(catalogue.rooms.get(target, {}).get("name", "")),
					"space": str(layout.space_of(target)), "jump": plain and ExitLines.jump(layout, id, direction, target),
					"door": "DOOR" in flags}
				if layout.frame_of(target) == layout.frame_of(id):
					if direction in MapLayout.VERTICAL:
						way["stacked"] = WayRules.stacked(layout, id, target, direction)
					else:
						way["adjacent"] = RectIndex.adjacent(layout, id, target, MapLayout.HORIZONTAL.find(direction))
				targets.append(way)
			if not targets.is_empty():
				exits[direction] = targets
		var chain: Array = []
		var space: StringName = layout.space_of(id)
		while space != &"" and chain.size() < 8:
			chain.append(str(space))
			space = StringName(str(layout.space(space).get("parent", "")))
		rooms[id] = {"name": str(catalogue.rooms[id].get("name", "")), "key": SpaceNesting.key_of(layout, id),
			"terrain": catalogue.field(id, "terrain", ""), "mm": catalogue.rooms[id]["map_position_enu"],
			"space": str(layout.space_of(id)), "chain": chain, "frame": str(layout.frame_of(id)), "at": [centre.x, centre.y],
			"storey": layout.storey_of(id), "size": [dims.x, dims.y], "world": [snappedf(place.x, 0.001), snappedf(place.y, 0.001),
			snappedf(place.z, 0.001)], "exits": exits}
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"rooms": rooms, "stands": stands, "warnings": layout.warnings}, " "))
	file.close()
	print("rooms_where: %d rooms described, %d stand -> %s" % [rooms.size(), stands.size(), out])
	quit(0)

## A room's centre in the world's frame (tools/place_reading_today.gd's stands()).
func world_of(layout: MapLayout, id: String) -> Vector3:
	var frame: StringName = layout.frame_of(id)
	var local: Vector3 = layout.local_position(id)
	return RectIndex.frame_in(layout, frame, MapLayout.WORLD) * Vector3(local.x * Grid.SIZE, local.z * Grid.LEVEL_HEIGHT, -local.y * Grid.SIZE)
