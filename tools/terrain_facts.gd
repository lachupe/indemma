extends SceneTree


const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const MapElevation = preload("res://bake/ground/map_elevation.gd")

func _initialize() -> void:
	var map_path: String = ""
	var out: String = ""
	var area: String = ""
	var rooms_file: String = ""
	map_path = HeadlessWorld.argument("map", map_path)
	out = HeadlessWorld.argument("out", out)
	area = HeadlessWorld.argument("area", area)
	rooms_file = HeadlessWorld.argument("rooms", rooms_file)
	if map_path.is_empty() or out.is_empty() or not MapSeed.is_seed(map_path):
		push_error("terrain_facts.gd needs --map=<existing MMapper XML> and --out=<file>")
		quit(1)
		return
	if BakeFolder.story_on() or FileAccess.file_exists(BakeFolder.world_path()) or BakeFolder.trial().is_empty():
		push_error("terrain_facts.gd reads no land: run it with MUME_WORLD_FINE=<an empty folder> INDEMMA_HEIGHTS=off (bake/facts/terrain_facts.py)")
		quit(2)
		return
	var keep: Dictionary = {}
	if not rooms_file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(rooms_file))
		if not parsed is Array:
			push_error("--rooms must be a JSON list of room ids")
			quit(1)
			return
		for id: Variant in parsed:
			keep[str(int(id))] = true
	var result: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, false, false, "", true)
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
