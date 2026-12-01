extends SceneTree

# The rules' answers for a list of rooms, to set beside their readings (docs/current/map-knowledge.md, "Room readings"): per room
# the sky (K-1..K-4, RoomSky), whether it is drawn up a tree (E-15, RoomFacts.stands_aloft) and by which branch
# (name/words, E-2's raised tree, a climb into a tree), whether it is indoor, its raised height and the elevation
# record's kind and origin (E-1..E-4), and the props the words earn (P-1). Read only: the shipped layers, nothing
# written. One JSON object a line on stdout.
#
#   tools/godot_slot.sh ./run.sh --headless --no-header --script tools/room_reading_probe.gd -- \
#       --map=$(tools/store_paths.py map) --keys=/tmp/keys.txt > /tmp/rules.jsonl

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GeoTool = preload("res://tools/geo_tool.gd")

func _initialize() -> void:
	var map_path: String = ""
	var keys_path: String = ""
	map_path = HeadlessWorld.argument("map", map_path)
	keys_path = HeadlessWorld.argument("keys", keys_path)
	if map_path.is_empty() or keys_path.is_empty():
		printerr("room_reading_probe needs --map= and --keys=")
		quit(2)
		return
	var tool := GeoTool.new()
	var stack: Dictionary = GeoTool.stack_for(PackedStringArray(["--shipped"]))
	var trouble: String = tool.load_world(map_path, stack["layers"], "")
	if not trouble.is_empty():
		printerr(trouble)
		quit(1)
		return
	var catalogue: MapCatalogue = tool.catalogue
	var overlay: MapOverlay = tool.overlay
	var layout: MapLayout = catalogue.layout
	for line: String in FileAccess.get_file_as_string(keys_path).split("\n", false):
		var key: String = line.strip_edges()
		var id: String = tool.ops.resolve_room(key, true)
		if id.is_empty():
			print(JSON.stringify({"key": key, "error": "no such room"}))
			continue
		var record: Dictionary = layout.elevation_record(id)
		print(JSON.stringify({"key": key, "map_key": SpaceNesting.key_of(layout, id), "name": str(catalogue.rooms[id]["name"]),
			"sky": RoomSky.sky_of(catalogue, overlay, id, layout),
			"indoor": MapPresentation.is_indoor(catalogue, overlay, id, layout),
			"aloft": RoomFacts.stands_aloft(catalogue, overlay, id, layout),
			"aloft_by": {"said": RoomFacts.said_up_a_tree(overlay, id), "climbed": RoomFacts.climbed_into_tree(catalogue, id)},
			"height": snappedf(layout.ground.raise_of(id), 0.01),
			"elevation": {"kind": record.get("kind"), "origin": record.get("origin"), "evidence": record.get("evidence")},
			"props": overlay.room_props(catalogue, id)}))
	quit(0)
