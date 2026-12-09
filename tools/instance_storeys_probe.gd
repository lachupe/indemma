extends SceneTree

# Lists every instance (a frame of its own) storey by storey: how many rooms each storey's cells hold, whether the
# window builds the storey whole (MapWindow.storey_reach(): no more rooms than the window's `limit`), and of its rooms
# how many stand under the open sky, roofed or underground (SkyRule.on().sky()), how many have a RANDOM exit (the maze
# fact, MazeMist.has_random()), and what the space's floor is laid with (SpaceFloor). Headless, read only, the shipped
# layers alone:
#
#   ./run.sh --headless --no-header --script tools/instance_storeys_probe.gd -- --map=$(tools/store_paths.py map) [--limit=289] [--json]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MazeMist = preload("res://src/runtime/world/maze_mist.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = ""
	var limit: int = 289
	var as_json: bool = false
	map_path = HeadlessWorld.argument("map", map_path)
	limit = int(HeadlessWorld.argument("limit", str(limit)))
	as_json = as_json or HeadlessWorld.flag("json")
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, OverlayMerge.stack(MapOverlay.SPACES), options)
	if not result.error.is_empty():
		printerr(result.error)
		quit(2)
		return
	LayoutPipeline.commit(result)
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var layout: MapLayout = result.layout
	var rows: Array[Dictionary] = []
	for frame: StringName in layout.frames.cells.keys():
		var index: Dictionary = layout.index_of(frame)
		var by_storey: Dictionary = {}
		for cell: Vector3i in index:
			if not by_storey.has(cell.z):
				by_storey[cell.z] = {}
			for room: String in index[cell]:
				(by_storey[cell.z] as Dictionary)[room] = true
		var entry: Dictionary = layout.space(frame)
		for storey: int in by_storey:
			var rooms: Dictionary = by_storey[storey]
			var skies: Dictionary = {}
			var maze: int = 0
			var spaces: Dictionary = {}
			var open_rooms: Array[String] = []
			var maze_rooms: Array[String] = []
			for room: String in rooms:
				var sky: String = SkyRule.on(catalogue, overlay, layout).sky(room)
				skies[sky] = int(skies.get(sky, 0)) + 1
				if sky == SkyRule.OPEN:
					open_rooms.append(room)
				if MazeMist.has_random(catalogue, room):
					maze += 1
					maze_rooms.append(room)
				var holder: String = str(layout.space_of(room))
				if holder != str(frame):
					spaces[holder] = true
			rows.append({"frame": str(frame), "name": str(entry.get("name", "")), "storey": storey, "rooms": rooms.size(),
				"whole": rooms.size() <= limit, "skies": skies, "maze": maze, "floor": SpaceFloor.of_space(layout, frame),
				"nested": spaces.size(), "open_sample": open_rooms.slice(0, 4), "maze_sample": maze_rooms.slice(0, 4), "kind": str(entry.get("kind", "")), "icon": str(entry.get("icon", ""))})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["rooms"]) > int(b["rooms"]))
	if as_json:
		print(JSON.stringify(rows, "\t"))
	else:
		for row: Dictionary in rows:
			print("%-28s %-36s z=%3d rooms=%4d whole=%s skies=%s maze=%d floor=%s nested=%d open=%s maze=%s" % [row["frame"], row["name"],
				row["storey"], row["rooms"], row["whole"], JSON.stringify(row["skies"]), row["maze"], row["floor"], row["nested"],
				",".join(row["open_sample"]), ",".join(row["maze_sample"])])
	quit(0)
