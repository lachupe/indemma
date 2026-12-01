# ticket: FEAT.144
extends SceneTree

# FEAT.144 T11 and T12: the sides whose kind changes to a wall with a doorway (MapBuildings.doorless_wall()), counted over the
# map, one count a way (both its faces), and how many of those the bake draws (SidePieces.drawer_of() "bake" or "city" on
# either face: FEAT.67's, left alone). Headless; prints counts and a few examples.
#
#   ./run.sh --headless --script tools/doorways_probe.gd -- --map=$(tools/store_paths.py map)

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var map: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var seen: Dictionary[String, bool] = {}
	var counts: Dictionary[String, int] = {}
	var examples: Dictionary[String, Array] = {}
	var ids: Array = map.rooms.keys()
	ids.sort()
	for id: Variant in ids:
		var room: String = str(id)
		if not map.drawn(room):
			continue
		for side: int in range(4):
			for other: String in map.layout.beside(room, side):
				var key: String = "%s|%s" % [room, other] if room < other else "%s|%s" % [other, room]
				if seen.has(key) or not map.drawn(other):
					continue
				seen[key] = true
				var back: int = (side + 2) % 4
				var told: Dictionary = MapPresentation.boundary(map, overlay, room, side)
				if not bool(told["opening"]) or bool(told["door"]) or str(told["kind"]) != "stone" or bool(told.get("named", false)):
					continue
				if MapBuildings.doorless_wall(map, overlay, room, other, side, map.layout).is_empty():
					continue
				var rule: String = "T12" if MapBuildings.under_ground(map, room) or MapBuildings.under_ground(map, other) else "T11"
				var was: bool = MapBuildings.encloses(map, overlay, room, map.layout) and MapBuildings.encloses(map, overlay, other, map.layout)
				if rule == "T11" and (was or not MapBuildings.built_inside(map, overlay, room, map.layout) \
						or not MapBuildings.built_inside(map, overlay, other, map.layout)):
					continue   # walled before this change, or a building and the open ground (walled before)
				var drawers: String = "%s/%s" % [SidePieces.drawer_of(map, overlay, room, side), SidePieces.drawer_of(map, overlay, other, back)]
				var baked: bool = drawers.contains("bake") or drawers.contains("city")
				var label: String = "%s %s" % [rule, "bake-drawn" if baked else "client-drawn"]
				counts[label] = int(counts.get(label, 0)) + 1
				if not examples.has(label):
					examples[label] = []
				if examples[label].size() < 6 or room in ["596", "36", "1129"]:
					examples[label].append("%s %s %s -> %s %s (%s)" % [room, Grid.SIDES[side], map.rooms[room].get("name", ""), other, map.rooms[other].get("name", ""), drawers])
	for label: String in counts:
		print("doorways_probe: %s: %d ways" % [label, counts[label]])
		for line: String in examples[label]:
			print("    ", line)
	quit(0)
