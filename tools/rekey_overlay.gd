extends SceneTree

# Rewrites the room keys of overlay files to the keys that outlast an export of the map
# (docs/current/map-layout.md, "The grid and the catalogue"). A room MUME gave no id was keyed by its map id, which the next export
# numbers afresh; it is keyed by its fingerprint now, `fp:<twelve hex>` (MapCatalogue.room_fingerprint(),
# MapOverlay.stable_key()). The game reads the old keys and writes the new ones when it saves the file it
# edits; this rewrites the files it does not save, the shipped layers among them, in one go:
#
#   ./run.sh --headless --script tools/rekey_overlay.gd -- --map=$(tools/store_paths.py map) data/overlays/spaces.json data/world_overlay.json
#   ./run.sh --headless --script tools/rekey_overlay.gd -- --map=$(tools/store_paths.py map) --dry-run data/overlays/readings.json
#
# Every room key is rewritten wherever a file holds one: the rooms section; a space's rooms, add, remove,
# seed and anchor; and a space's own id and the frame of a room's position or size, where they embed a
# room's key (`house:2447` is `house:fp:...`). A map id is read as the room with that id in the map named,
# which must be the export the file was written against. An entry that recorded the `server_id` it was
# written against is keyed by that id. A key by map id within the map's lineage, `id:<map id>`, is
# read as that room (MapCatalogue.room_of_key()) and rewritten to its key in the map named. A map id of a room with a MUME id becomes `mume:<id>`
# as a room key, and is left as it is, and said, inside a space's id, which the rules make from the MUME id
# anyway. A key the map cannot resolve is kept and said. Two keys that come to name one room are merged
# as the game merges them when it reads a file (MapOverlay.bind_rooms()).
#
# A file that needs nothing is not written. One that does is written whole in the layout the editor
# writes (MapOverlay.layout()), numbers as the editor writes them, and is read back through the
# overlay's own checks before it replaces the file. --dry-run says what would change and writes nothing.
#
# geo does the same (`tools/geo.gd -- --map=... rekey [FILE ...] [--dry-run]`, docs/current/editor-and-map-edits.md, "From the shell: tools/geo.gd"): the logic
# lives in tools/geo_tool.gd now, and this is a thin door kept for the command lines and the test that name it
# (GeoTool owns rekey_text(), rekey_file(), census_line() and summary()).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GeoTool = preload("res://tools/geo_tool.gd")

func _initialize() -> void:
	var map_path: String = ""
	var dry_run: bool = false
	var paths: Array[String] = []
	map_path = HeadlessWorld.argument("map", map_path)
	dry_run = dry_run or HeadlessWorld.flag("dry-run")
	paths.assign(HeadlessWorld.positional())
	if map_path.is_empty() or paths.is_empty():
		print("Usage: --map=<MMapper XML map> [--dry-run] <overlay.json>...; see the header of tools/rekey_overlay.gd")
		quit(1)
		return
	var map := MapCatalogue.new()
	if not map.load_xml(map_path):
		push_error("Cannot read the map: " + map.error)
		quit(1)
		return
	print(GeoTool.census_line(map, map_path))
	var failed: bool = false
	for path: String in paths:
		var outcome: Dictionary = GeoTool.rekey_file(path, map, dry_run)
		if not str(outcome.get("error", "")).is_empty():
			push_error("%s: %s" % [path, outcome["error"]])
			failed = true
			continue
		for line: String in outcome["changes"]:
			print("  " + line)
		for line: String in outcome["kept"]:
			print("  kept: " + line)
		print("%s: %s" % [path, GeoTool.summary(outcome, dry_run)])
	quit(1 if failed else 0)

