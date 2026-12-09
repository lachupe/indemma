# ticket: FEAT.144
extends SceneTree

# FEAT.144 T2: the way props (an archway or a portcullis named on a side by the props layer) that no longer stand loose, one count a way:
# where a door hangs (the door's doorway, a portcullis its barred leaf), where a portal's model draws it (dropped before and now), and
# the rest, which the side stands as its own arch (RoomArches; with raised bars for a portcullis). Headless.
#
#   ./run.sh --headless --script tools/way_props_probe.gd -- --map=$(tools/store_paths.py map)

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
	var ids: Array = map.rooms.keys()
	ids.sort()
	for id: Variant in ids:
		var room: String = str(id)
		if not map.drawn(room):
			continue
		for side: int in range(4):
			var record: EdgeWay = EdgeWays.owner_for(map, overlay).record(room, Grid.SIDES[side])
			if record == null or record.doorway_prop.is_empty() or bool(record.doorway_prop.get("dropped", false)):
				continue
			var key: String = "%s|%s" % [record.a, record.b]
			if seen.has(key):
				continue
			seen[key] = true
			var kind: String = str(record.doorway_prop["kind"])
			var fate: String = "the door's (barred leaf)" if kind == "portcullis" and not record.door.is_empty() else "the door's doorway, no extra" if not record.door.is_empty() \
				else "the side's raised-bars arch" if kind == "portcullis" else "the side's arch"
			var tag: String = "%s -> %s" % [kind, fate]
			counts[tag] = int(counts.get(tag, 0)) + 1
	for tag: String in counts:
		print("way_props_probe: %s: %d ways" % [tag, counts[tag]])
	quit(0)
