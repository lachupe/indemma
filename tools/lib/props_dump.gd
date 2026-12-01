extends RefCounted

# The word rules' answer for every room (FEAT.126 stage 2): the one engine, RoomProps.derive(), run headless for the
# props bake (tools/props_bake.py). Called by `tools/bake_props.gd --dump`; it absorbs tools/readings_dryrun_today.gd.
#
#   ./run.sh --headless --script tools/bake_props.gd -- --dump --map=$(tools/store_paths.py map) --out=<file> [--rooms=<json ids>]
#
# Per room (MMapper id): `words` (derive()'s records), `tally` (its doorway outcomes), `variant` (derive_variant(), -1 for
# none), `today` (MapOverlay.room_items() without the seeded accents: what the room shows now, the diff report's
# "before"), `doors` (sides whose way out has a door) and `open` (sides with a way out a player sees).
# Nothing is written but --out. Exit 1 when the map cannot be read.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

static func run(tree: SceneTree) -> void:
	var map_path: String = HeadlessWorld.argument("map")
	var out: String = HeadlessWorld.argument("out")
	var rooms_file: String = HeadlessWorld.argument("rooms")
	if map_path.is_empty() or out.is_empty() or not FileAccess.file_exists(map_path):
		push_error("bake_props.gd --dump needs --map=<MMapper XML> --out=<file> [--rooms=<json list of ids>]")
		tree.quit(1)
		return
	var wanted: Dictionary = {}
	if not rooms_file.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(rooms_file))
		if not parsed is Array:
			push_error("--rooms must be a JSON list of room ids")
			tree.quit(1)
			return
		for raw: Variant in parsed:
			wanted[str(int(raw))] = true
	var options := LayoutPipeline.Options.new()
	options.check_edits = false
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, HeadlessWorld.stack([]), options)
	if not result.error.is_empty():
		push_error(result.error)
		tree.quit(1)
		return
	var catalogue: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var rooms: Dictionary = {}
	for id: String in catalogue.rooms:
		if not wanted.is_empty() and not wanted.has(id):
			continue
		var tally: Dictionary = {}
		var words: Array = []
		for record: Dictionary in RoomProps.derive(catalogue, id, tally):
			words.append({"kind": str(record["kind"]), "appearance": str(record["appearance"]), "side": str(record["side"]),
				"source": str(record["source"]), "rule": str(record["rule"]), "evidence": str(record["evidence"])})
		var today: Array = []
		for item: Dictionary in overlay.room_items(catalogue, id, false):
			today.append({"prop": str(item.get("prop", "")), "origin": str(item.get("origin", ""))})
		var doors: Array = []
		var open: Array = []
		var exits: Dictionary = catalogue.exits_of(id)
		for side: String in MapPresentation.SIDES:
			if RoomProps.exits_towards(catalogue, id, side):
				open.append(side)
				if "DOOR" in (exits[side] as Dictionary).get("flags", []):
					doors.append(side)
		rooms[id] = {"words": words, "tally": tally, "variant": RoomProps.derive_variant(catalogue, id),
			"today": today, "doors": doors, "open": open}
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"schema": 1, "map": map_path, "rooms": rooms}))
	file.close()
	print("bake_props --dump: %d rooms -> %s" % [rooms.size(), out])
	tree.quit(0)
