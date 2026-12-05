# ticket: FEAT.144
extends SceneTree

# FEAT.144 T10: the ways whose way_kind becomes "arch" or "gateway" from the rooms' words (RoomFacts.arch_word(): an open way with no
# door, no doorway prop), counted over the map, one count a way, and how many of those the bake draws (SidePieces.drawer_of()
# "bake" or "city" on either face: they wait for FEAT.67 P2.2's walls). Headless; prints counts and a few examples.
#
#   ./run.sh --headless --script tools/arches_probe.gd -- --map=$(tools/store_paths.py map)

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
				if not RoomFacts.arch_word(map, room, side).is_empty():
					var any: EdgeWay = EdgeWays.owner_for(map, overlay).record(room, Grid.SIDES[side])
					var tag: String = "worded %s/%s" % [any.way_kind if any != null else "none", "door" if any != null and not any.door.is_empty() else "-"]
					counts[tag] = int(counts.get(tag, 0)) + 1
				var record: EdgeWay = EdgeWays.owner_for(map, overlay).record(room, Grid.SIDES[side])
				if record == null or not record.way_kind in ["arch", "gateway"] or not record.doorway_prop.is_empty() \
						or RoomFacts.arch_word(map, room, side).is_empty():
					continue
				var drawers: String = "%s/%s" % [SidePieces.drawer_of(map, overlay, room, side), SidePieces.drawer_of(map, overlay, other, back)]
				var baked: bool = drawers.contains("bake") or drawers.contains("city")
				var label: String = "%s %s" % [record.way_kind, "bake-drawn" if baked else "client-drawn"]
				counts[label] = int(counts.get(label, 0)) + 1
				if not examples.has(label):
					examples[label] = []
				if examples[label].size() < 6 or room in ["1684", "1500"]:
					examples[label].append("%s %s %s -> %s %s (%s)" % [room, Grid.SIDES[side], map.rooms[room].get("name", ""), other, map.rooms[other].get("name", ""), drawers])
	for label: String in counts:
		print("arches_probe: %s: %d ways" % [label, counts[label]])
		for line: String in examples.get(label, []):
			print("    ", line)
	quit(0)
