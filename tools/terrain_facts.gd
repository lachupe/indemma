extends SceneTree

# MapElevation's word records as a JSON file, for tools/terrain_facts.py (the bake's knowledge layer, package P2 of
# docs/current/map-knowledge.md, "Terrain facts"; not the TerrainFacts class). The Python side reads this file instead of copying
# MapElevation's regexes (STEP_WORDS, PATTERNS). Headless, from the shared slot:
#
#   tools/godot_slot.sh ./run.sh --headless --script tools/terrain_facts.gd -- --map=$(tools/store_paths.py map) \
#       --area=noc --rooms=/tmp/noc_rooms.json --out=/tmp/noc_elevation.json
#
# --map=PATH      the MMapper XML export (required).
# --area=NAME     only a label, written into the file; the area is the room list below.
# --rooms=FILE    a JSON list of MMapper room ids (strings or numbers): keep the pairs with a room in it. Without
#                 it every pair of the map is written.
# --out=FILE      where the JSON goes (required; Godot prints its own first line, so stdout carries none).
#
# The map is laid out as the game lays it out (LayoutPipeline, the shipped layers alone), SpaceElevation.solve() runs, and
# each pair of a group it raises whose words say something (words[0] is not "none") is written:
#   {"schema": 1, "map_sha256", "area", "records": [{"upper", "lower", "group_kind", "word", "step",
#     "found", "where", "sentence", "step_by"}]}
# `upper` and `lower` are MMapper room ids as strings; `word` is the step class (cliff, rock, hill, slope), `step`
# its height in units, `found` the words matched, `where` which text they were in. Exit 1 when the map cannot be read.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

func _initialize() -> void:
	var map_path: String = ""
	var out: String = ""
	var area: String = ""
	var rooms_file: String = ""
	map_path = HeadlessWorld.argument("map", map_path)
	out = HeadlessWorld.argument("out", out)
	area = HeadlessWorld.argument("area", area)
	rooms_file = HeadlessWorld.argument("rooms", rooms_file)
	if map_path.is_empty() or out.is_empty() or not FileAccess.file_exists(map_path):
		push_error("terrain_facts.gd needs --map=<existing MMapper XML> and --out=<file>")
		quit(1)
		return
	var keep: Dictionary = {}
	if not rooms_file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(rooms_file))
		if not parsed is Array:
			push_error("--rooms must be a JSON list of room ids")
			quit(1)
			return
		for id: Variant in parsed:
			keep[str(int(id))] = true  # JSON numbers parse as floats: 170.0 is room "170"
	var result: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, false)
	if not result.error.is_empty():
		push_error(result.error)
		quit(1)
		return
	var solved: Dictionary = SpaceElevation.solve(result.catalogue, result.overlay, null, false)
	var records: Array = []
	for group: Dictionary in solved["groups"]:
		if not bool(group["raised"]):
			continue
		for pair: Dictionary in group["pairs"]:
			var words: Array = pair.get("words", ["none"])
			if str(words[0]) == "none":
				continue
			var upper: String = str(pair["upper"])
			var lower: String = str(pair["lower"])
			if not keep.is_empty() and not (keep.has(upper) or keep.has(lower)):
				continue
			var sentence: String = str(pair.get("sentence_lower", ""))
			if sentence.is_empty():
				sentence = str(pair.get("sentence_upper", ""))
			records.append({"upper": upper, "lower": lower, "group_kind": str(group["kind"]), "word": str(words[0]),
				"step": float(pair.get("step", words[1])), "found": str(words[2]), "where": str(words[3]),
				"sentence": sentence, "step_by": str(pair.get("step_by", ""))})
	records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return [int(a["lower"]), int(a["upper"])] < [int(b["lower"]), int(b["upper"])])
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("cannot write " + out)
		quit(1)
		return
	file.store_string(JSON.stringify({"schema": 1, "map_sha256": result.catalogue.source_hash, "area": area,
		"records": records}, "\t", true) + "\n")
	file.close()
	print("terrain_facts.gd: %d records for %s" % [records.size(), area if not area.is_empty() else "the whole map"])
	quit(0)
