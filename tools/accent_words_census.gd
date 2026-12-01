extends SceneTree

# A census of the border accents a room's words name (worker borders6, 2026-10-18, review E14): over every room of a terrain the
# borders dress (RoomBorders.border_place()), the accent its description names -- hedge, fence, wall or none -- by the words alone
# before the natural-walls rule (ACCENT_WORDS' first match) and after it (EdgeRules.accent_of_words(): no wall where the walls are
# the land's cliff, natural_walls()), the counts by accent and the rooms the rule moves. Headless, writes nothing.
#
#   ./run.sh --headless --script tools/accent_words_census.gd -- --map=/path/to/adra.xml

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const TERRAINS: Array[String] = ["MOUNTAINS", "HILLS", "FOREST", "FIELD", "BRUSH", "ROAD", "SHALLOW"]

func _initialize() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var words := WordLists.rx("room_borders.ACCENT_WORDS")
	var before: Dictionary = {}
	var after: Dictionary = {}
	var moved: Array[String] = []
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		var terrain: String = catalogue.field(id, "terrain", "")
		if not terrain in TERRAINS or not catalogue.drawn(id):
			continue
		var text: String = catalogue.field(id, "description", "")
		var old: String = ""
		var found: RegExMatch = words.search(text)
		if found != null:
			var word: String = found.get_string(1).to_lower()
			old = "hedge" if word.begins_with("hedge") else "fence" if word.begins_with("fence") else "wall"
		var now: String = EdgeRules.accent_of_words(text, terrain, str(catalogue.rooms[id].get("name", "")))
		before[old] = int(before.get(old, 0)) + 1
		after[now] = int(after.get(now, 0)) + 1
		if old != now:
			moved.append("%s %s (%s): %s -> %s" % [id, str(catalogue.rooms[id].get("name", "")), terrain, old if not old.is_empty() else "-",
				now if not now.is_empty() else "-"])
	print("accent words, before: %s" % before)
	print("accent words, after:  %s" % after)
	print("moved: %d" % moved.size())
	moved.sort()
	for line: String in moved:
		print("  " + line)
	quit(0)
