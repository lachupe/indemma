# tier: map
extends "res://tests/test_support.gd"

# The headless geometry tool (tools/geo.gd, its logic tools/geo_tool.gd, docs/current/editor-and-map-edits.md, "From the shell: tools/geo.gd"),
# in-process on a made-up map: `query room` with every key the design names, `query space` and `query box`,
# the command line's JSON and exit codes, `plan` writing nothing, `apply` writing the file with a journal
# entry of the design's shape, `undo` giving back the file byte for byte, taking back only the entries an
# apply touched where the file changed elsewhere since, and refusing where those changed; `verify`; `query
# area`; `rekey` of a file with old keys, dry and written; `render` refused where xvfb-run is missing or the
# view is unknown; `relax` dry, in-process, and its refusals. With --map it loads the real map as the game does and runs
# `query room`, `query box` over Hobbiton, `query area Shire`, `verify --area=Shire`, a plan of ten lines and
# a dry `rekey` of the shipped spaces, reads their JSON back and prints how long each took. With --render too (the
# capture tier's geo_tool_smoke@render, tests/tiers.txt; never the map tier's run) and xvfb-run installed, one
# `render` off screen (inside xvfb-run, never on the screen) that must write a PNG: 30 s of software drawing, and
# off-screen pictures are made only when the user asks for one (AGENTS.md "Verify"), so not on every full run (2026-10-08).
#
#   ./run.sh --headless --script tests/geo_tool_smoke.gd
#   ./run.sh --headless --script tests/geo_tool_smoke.gd -- --map=$(tools/store_paths.py map)
#   ./run.sh --headless --script tests/geo_tool_smoke.gd -- --map=$(tools/store_paths.py map) --render

const GeoTool = preload("res://tools/geo_tool.gd")
## The overlay laid over the shipped layers on the real map, as the game lays the one it edits: the committed fixture
## with a hand's Hobbiton, never the user's live overlay (tests/map_source.gd). Nothing here writes it: the plan and
## the dry rekey write nothing, and the render only reads.
const HAND: String = "data/fixtures/hobbiton_hand.json"

## The keys the design gives `query room`, and those of its parts.
const ROOM_KEYS: Array[String] = ["key", "ids", "name", "area", "mmapper_cell", "frame", "chain", "at", "size", "scale", "elevation",
	"why", "kept", "stale", "exits", "spaces_entered"]
const EXIT_KEYS: Array[String] = ["dir", "to", "to_at", "beside", "jump"]
const JOURNAL_KEYS: Array[String] = ["overlay", "script", "before", "after", "written"]

var failed: bool = false
var map: MapCatalogue
## The house of two rooms the rules find (40 and 41), by its id in the rules.
var house_id: StringName = &""
var scratch: Array[String] = []

func _initialize() -> void:
	call_deferred("run_all")

func add_room(id: String, cell: Vector3i, terrain: String, room_name: String) -> void:
	map.index_room({"room_id": id, "server_id": str(5000 + int(id)), "name": room_name,
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "area": ["the Shire"]}, "exits": {}})

func link(id: String, direction: String, target: String) -> void:
	map.room_table.set_exit(id, direction, {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]})

func both(a: String, direction: String, b: String) -> void:
	link(a, direction, b)
	link(b, MapPresentation.opposite(direction), a)

## The made-up map of tests/room_moves_smoke.gd.
func make_map() -> void:
	map = MapCatalogue.new()
	BakedFixture.bake_input(map)
	add_room("1", Vector3i(0, 0, 0), "ROAD", "West End")
	add_room("2", Vector3i(1, 0, 0), "ROAD", "At the Old Oak")
	add_room("3", Vector3i(2, 0, 0), "ROAD", "East End")
	both("1", "east", "2")
	both("2", "east", "3")
	add_room("5", Vector3i(0, 1, 0), "FIELD", "A Garden")
	both("1", "north", "5")
	add_room("40", Vector3i(0, 2, 0), "INDOORS", "Front Room")
	add_room("41", Vector3i(1, 2, 0), "INDOORS", "Back Room")
	both("5", "north", "40")
	both("40", "east", "41")
	add_room("10", Vector3i(8, 3, 0), "FIELD", "Backyard")
	both("3", "east", "10")
	add_room("20", Vector3i(5, -3, 0), "FOREST", "Up in a Tree")
	both("2", "up", "20")

static func has_keys(value: Variant, keys: Array[String]) -> bool:
	if not value is Dictionary:
		return false
	for key: String in keys:
		if not (value as Dictionary).has(key):
			return false
	return true

## A value through JSON and back, as a program reading the tool's output has it.
static func through_json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(GeoTool.plain(value)))

func run_all() -> void:
	make_map()
	var user_file: String = "user://geo-tool-%d.json" % OS.get_process_id()
	var journal: String = "user://geo-journal-test-%d" % OS.get_process_id()
	scratch.append(user_file)
	AtomicFile.write_text(user_file, OverlayIO.layout({"schema": 2, "world": "mume", "rooms": {}, "spaces": {}}))
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, [MapOverlay.REGIONS, user_file], map), overlay.error)
	var rules: SpaceRules = SpaceRulesLoad.derive(map, overlay, false)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces(), rules, OverlayPositions.room_positions(overlay))
	for id: StringName in rules.entries:
		if "40" in ((rules.entries[id] as Dictionary).get("members", []) as Array):
			house_id = id
	var tool := GeoTool.new()
	tool.journal.dir = journal
	tool.use_world(map, overlay, user_file)
	var laid: Array[String] = [MapOverlay.REGIONS, user_file]
	tool.layers = laid
	check_queries(tool)
	check_plan_apply_undo(tool, user_file)
	check_command_line(tool)
	check_normalise(tool, user_file)
	check_relax(tool, user_file)
	check_area_rekey_render(tool)
	# The journal kept by the test, and its files.
	var dir := DirAccess.open(journal)
	if dir != null:
		for name: String in dir.get_files():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(journal + "/" + name))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(journal))
	for path: String in scratch:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		check_real_map(map_path)
	print("Geo tool smoke: %s" % ("FAILED" if failed else "passed"))
	end_test(1 if failed else 0)

func check_queries(tool: RefCounted) -> void:
	var room: Variant = through_json(tool.query_room("mume:5003"))
	check(has_keys(room, ROOM_KEYS) and has_keys(room["ids"], ["mume", "map", "mm"]) and has_keys(room["elevation"], ["value", "origin"])
		and has_keys(room["why"], ["placed_by", "evidence"]), "query room has every key of the design: %s" % [room.keys() if room is Dictionary else room])
	check(room["key"] == "mume:5003" and room["ids"]["map"] == "3" and room["ids"]["mume"] == "5003" and room["name"] == "East End" and room["area"] == "the Shire"
		and room["mmapper_cell"] == [2.0, 0.0, 0.0] and room["frame"] == "" and room["chain"] == [] and room["at"] == [2.0, 0.0, 0.0] and room["size"] == [1.0, 1.0]
		and room["scale"] == 1.0 and room["kept"] == false and room["stale"] == null and room["why"]["placed_by"] == "map", "and says the east end: %s" % [room])
	var exits: Array = room["exits"]
	var east: Dictionary = {}
	for exit: Dictionary in exits:
		check(has_keys(exit, EXIT_KEYS), "each exit has the design's keys: %s" % [exit])
		if exit["dir"] == "east":
			east = exit
	check(east.get("to") == "mume:5010" and east.get("beside") == true and east.get("to_at") == [3.0, 0.0, 0.0] and east.get("jump") == 0.0,
		"its way east leads to the backyard, which a rule stands beside it: %s" % [east])
	var yard: Dictionary = tool.query_room("map:10")
	check(yard["why"]["placed_by"] == "rule" and "across the side it opens onto" in str(yard["why"]["evidence"]), "the backyard was placed by a rule: %s" % [yard["why"]])
	var platform: Dictionary = tool.query_room("mume:5020")
	check(platform["at"] == [1, 0, 1] and platform["mmapper_cell"] == [5, -3, 0], "the platform stands over the oak: %s" % [platform["at"]])
	check(tool.query_room("mume:99999").has("error"), "a room the map lacks is an error")
	# The house standing on its own cells is rooms of the world (FEAT.119); query space is checked on it drawn as a
	# miniature by hand (check_normalise()).
	check(not house_id.is_empty() and house_id in map.layout.in_world and map.layout.space_of("40") == MapLayout.WORLD,
		"the rules' house of two rooms on their own cells is rooms of the world: %s in %s" % [house_id, map.layout.in_world])
	check(tool.query_space(&"nowhere:at:all").has("error"), "a space nobody names is an error")
	var box: Variant = through_json(tool.query_box(Vector2(0, 0), Vector2(2, 1)))
	var keys: Array = []
	for each: Dictionary in box["rooms"]:
		keys.append(each["key"])
	# On every level: the platform the rules stood over the oak is in it too.
	check(keys == ["mume:5001", "mume:5002", "mume:5003", "mume:5005", "mume:5020"] and has_keys((box["rooms"] as Array)[0], ROOM_KEYS) and (box["exits"] as Array).size() == 8,
		"query box gives the rooms in it, each as query room does, and the exits between them: %s, %d exits" % [keys, (box["exits"] as Array).size()])

func check_plan_apply_undo(tool: RefCounted, user_file: String) -> void:
	var original: PackedByteArray = FileAccess.get_file_as_bytes(user_file)
	var planned: Dictionary = tool.plan_script("# the west end a cell south\nselect mume:5001\nmincy -1\n")
	check(bool(planned["ok"]) and (planned["steps"] as Array).size() == 2 and planned["steps"][1]["line"] == 3
		and ((planned["diff"]["rooms"] as Dictionary).get("mume:5001", {}) as Dictionary).has("after") and FileAccess.get_file_as_bytes(user_file) == original
		and (planned["after"] as Dictionary).has("jumps"), "plan says what the script would write, by line, and writes nothing: %s" % [planned["diff"]])
	var bare: Dictionary = tool.plan_script("mselect 1\n")
	check(not bool(bare["ok"]) and bare["steps"][0]["code"] == "bad_args", "a script's bare id is refused: %s" % [bare["steps"]])
	var refused: Dictionary = tool.apply_script("select mume:5001\nmincx nonsense\nmincy -1\n")
	check(not bool(refused["ok"]) and not bool(refused["written"]) and FileAccess.get_file_as_bytes(user_file) == original and tool.journal.entries_for(ProjectSettings.globalize_path(tool.edited)).is_empty(),
		"an apply refused at its second line writes nothing and keeps no journal entry")
	# Applied, then undone: the file byte for byte as it was.
	var applied: Dictionary = tool.apply_script("select mume:5001\nmincy -1\n")
	check(bool(applied["ok"]) and bool(applied["written"]) and FileAccess.get_file_as_bytes(user_file) != original
		and "\"mume:5001\": {\n\t\t\t\"position\": {\"at\": [0, -1, 0], \"was\": [0, 0, 0]}" in FileAccess.get_file_as_string(user_file),
		"apply writes the file: %s" % FileAccess.get_file_as_string(user_file))
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(str(applied.get("journal", ""))))
	check(has_keys(kept, JOURNAL_KEYS) and kept["overlay"] == user_file and kept["script"] == ["mselect mume:5001", "mincy -1"]
		and (kept["before"]["rooms"] as Dictionary).has("mume:5001") and kept["before"]["rooms"]["mume:5001"] == {}
		and kept["after"]["rooms"]["mume:5001"]["position"]["at"] == [0.0, -1.0, 0.0] and str(applied["journal"]).begins_with(tool.journal.dir + "/"),
		"the journal entry has the design's shape: %s" % [kept])
	var undone: Dictionary = tool.undo()
	check(bool(undone.get("ok", false)) and FileAccess.get_file_as_bytes(user_file) == original and tool.journal.entries_for(ProjectSettings.globalize_path(tool.edited)).is_empty(),
		"undo gives the file back byte for byte, and the entry is spent: %s" % [undone])
	check(not bool(tool.undo().get("ok", true)), "with nothing left, undo is refused")
	# Changed elsewhere since the apply, in another room: only the entries the apply touched are taken back.
	tool.reload_overlay()
	tool.apply_script("select mume:5001\nmincy -1\n")
	var elsewhere: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(user_file))
	elsewhere["rooms"]["mume:5005"] = {"environment": "outdoor", "server_id": "5005"}
	AtomicFile.write_text(user_file, OverlayIO.layout(elsewhere))
	var partly: Dictionary = tool.undo()
	var now: String = FileAccess.get_file_as_string(user_file)
	check(bool(partly.get("ok", false)) and "mume:5005" in now and not "mume:5001" in now, "undo takes back only what the apply touched, keeping a change made since: %s %s" % [partly, now])
	# Changed since in a room the apply touched: refused, and nothing written.
	tool.reload_overlay()
	tool.apply_script("select mume:5001\nmincy -1\n")
	var clash: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(user_file))
	clash["rooms"]["mume:5001"] = {"environment": "interior", "server_id": "5001"}
	AtomicFile.write_text(user_file, OverlayIO.layout(clash))
	var before_refusal: PackedByteArray = FileAccess.get_file_as_bytes(user_file)
	var refused_undo: Dictionary = tool.undo()
	check(not bool(refused_undo.get("ok", true)) and "changed since" in str(refused_undo.get("error", "")) and FileAccess.get_file_as_bytes(user_file) == before_refusal,
		"undo is refused where the apply's rooms changed since: %s" % [refused_undo])
	AtomicFile.write_text(user_file, original.get_string_from_utf8())
	tool.reload_overlay()
	var report: Dictionary = tool.verify(PackedStringArray())
	check((report.get("totals", {}) as Dictionary).has("jumps") and report.has("jumps"), "verify gives the map report: %s" % [report.keys()])

## geo normalise (R4): the house of two rooms the rules find, rooms of the world on their own cells (FEAT.119), drawn as a
## miniature by hand (sdraw miniature: a hand's display keeps it a space), then
## `normalise` makes it a group through apply -- its rooms written as the world's, a journal entry -- and `undo` gives
## the file back byte for byte; `--dry-run` writes nothing.
func check_normalise(tool: RefCounted, user_file: String) -> void:
	tool.reload_overlay()
	var house: StringName = house_id
	var drawn: Dictionary = tool.apply_script("space %s\nsdraw miniature\n" % house)
	check(bool(drawn.get("ok", false)), "the house of two rooms is drawn as a miniature to normalise: %s" % [drawn.get("steps")])
	tool.reload_overlay()
	var layout: MapLayout = tool.ops.fresh_layout()
	tool.ops.laid_out_again(layout)
	tool.catalogue.layout = layout
	check(layout.miniature_space(house), "and it is a miniature: %s %s" % [house, layout.space(house).get("display")])
	var space: Variant = through_json(tool.query_space(house))
	check(space is Dictionary and space.get("laid_out") == true and (space.get("rooms_at", {}) as Dictionary).has("mume:5040")
		and space.get("front_fit") is Dictionary, "query space gives the layout's record, with where its rooms stand: %s" % [space.keys() if space is Dictionary else space])
	var squashed_bytes: PackedByteArray = FileAccess.get_file_as_bytes(user_file)
	var dry: Dictionary = tool.run(PackedStringArray(["normalise", str(house)]), PackedStringArray(["--dry-run"]))
	check(int(dry["code"]) == GeoTool.DONE and FileAccess.get_file_as_bytes(user_file) == squashed_bytes and "Draw" in str(dry["out"]),
		"normalise --dry-run says what it would do and writes nothing: %s %s" % [dry["out"], dry["err"]])
	var done: Dictionary = tool.run(PackedStringArray(["normalise", str(house)]), PackedStringArray([]))
	var text: String = FileAccess.get_file_as_string(user_file)
	check(int(done["code"]) == GeoTool.DONE and "\"display\": \"group\"" in text and "sdraw group %s" % house in text and "Written to" in str(done["out"]),
		"normalise makes it a group, its rooms' lines with the macro's evidence, and keeps a journal: %s %s" % [done["out"], done["err"]])
	var undone: Dictionary = tool.run(PackedStringArray(["undo"]), PackedStringArray([]))
	check(int(undone["code"]) == GeoTool.DONE and FileAccess.get_file_as_bytes(user_file) == squashed_bytes, "and undo gives the file back byte for byte: %s" % [undone])
	var usage: Dictionary = GeoTool.new().main(PackedStringArray(["--map=/nowhere.xml", "normalise"]))
	check(int(usage["code"]) == GeoTool.USAGE and "takes the id of one space" in str(usage["err"]), "normalise with no space exits 2: %s" % [usage["err"]])
	# Back as the rest of the test found it.
	tool.undo()
	tool.reload_overlay()

## geo relax (docs/current/map-layout.md, "Groups, macros and the relax solver"): the street's three rooms relaxed into a box of two cells, dry --
## the mrelax step and what the solver says printed, the file untouched, "Nothing written." -- and the refusals of its
## command line: no way to name the rooms, a box of three numbers, an unknown room.
func check_relax(tool: RefCounted, user_file: String) -> void:
	tool.reload_overlay()
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(user_file)
	var dry: Dictionary = tool.run(PackedStringArray(["relax", "0", "0", "1", "0"]), PackedStringArray(["--select=mume:5001,mume:5002,mume:5003", "--dry-run"]))
	var out: String = str(dry["out"])
	check(int(dry["code"]) == GeoTool.DONE and FileAccess.get_file_as_bytes(user_file) == bytes and "mrelax 0 0 1 0" in out and "Done: Relax" in out
		and "relax: 3 rooms" in out and "Relax: 3 rooms in the box 0 0 1 0, jumps between them 0 before, 0 after." in out and "Nothing written." in out,
		"relax --dry-run lays the street out in two cells and writes nothing: %s %s" % [out, dry["err"]])
	var as_json: Dictionary = tool.run(PackedStringArray(["relax", "0", "0", "1", "0"]), PackedStringArray(["--select=mume:5001,mume:5002,mume:5003", "--dry-run", "--json"]))
	var parsed: Variant = JSON.parse_string(str(as_json["out"]))
	check(parsed is Dictionary and bool(parsed["ok"]) and int(parsed["relax"]["rooms"]) == 3 and (parsed["diff"]["rooms"] as Dictionary).size() == 3
		and FileAccess.get_file_as_bytes(user_file) == bytes, "and as JSON, the three rooms' lines in its diff: %s" % [as_json["out"]])
	# Applied: the file written with the relax's lines and a journal entry, and undo gives it back byte for byte.
	var applied: Dictionary = tool.run(PackedStringArray(["relax", "0", "0", "1", "0"]), PackedStringArray(["--select=mume:5001,mume:5002,mume:5003"]))
	var written_text: String = FileAccess.get_file_as_string(user_file)
	check(int(applied["code"]) == GeoTool.DONE and "Written to" in str(applied["out"]) and "\"origin\": \"relax\"" in written_text
		and "relax box 0 0 1 0 scale auto" in written_text, "relax applied writes the rooms' lines with origin relax and keeps a journal: %s %s" % [applied["out"], applied["err"]])
	var undone: Dictionary = tool.run(PackedStringArray(["undo"]), PackedStringArray([]))
	check(int(undone["code"]) == GeoTool.DONE and FileAccess.get_file_as_bytes(user_file) == bytes, "and undo gives the file back byte for byte: %s" % [undone])
	tool.reload_overlay()
	for arguments: Array in [[["relax", "0", "0", "1", "0"], ["--dry-run"]], [["relax", "0", "0", "1", "0"], ["--select=mume:99999", "--dry-run"]],
			[["relax"], ["--select=mume:5001", "--dry-run"]]]:
		var refused: Dictionary = tool.run(PackedStringArray(arguments[0]), PackedStringArray(arguments[1]))
		check(int(refused["code"]) == GeoTool.REFUSED and not str(refused["err"]).is_empty() and FileAccess.get_file_as_bytes(user_file) == bytes,
			"relax %s is refused, writing nothing: %s" % [arguments, refused["err"]])
	var usage: Dictionary = GeoTool.new().main(PackedStringArray(["--map=/nowhere.xml", "relax", "1", "2", "3"]))
	check(int(usage["code"]) == GeoTool.USAGE and "takes the box" in str(usage["err"]), "relax with three numbers exits 2: %s" % [usage["err"]])
	var flagged: Dictionary = GeoTool.new().main(PackedStringArray(["relax", "--space=village:hobbiton", "--pin=mume:1", "--scale=0.7", "--keep-order=2", "--iterations=50", "--dry-run"]))
	check("--map" in str(flagged["err"]) and not "does not know" in str(flagged["err"]), "relax's flags are known, the map wanted: %s" % [flagged["err"]])

func check_command_line(tool: RefCounted) -> void:
	var answer: Dictionary = tool.run(PackedStringArray(["query", "room", "mume:5003"]), PackedStringArray(["--json"]))
	var parsed: Variant = JSON.parse_string(str(answer["out"]))
	check(int(answer["code"]) == GeoTool.DONE and parsed is Dictionary and parsed["key"] == "mume:5003", "the command line prints query room as JSON: %s" % [answer])
	var missing: Dictionary = tool.run(PackedStringArray(["query", "room", "mume:99999"]), PackedStringArray(["--json"]))
	check(int(missing["code"]) == GeoTool.REFUSED and "No room" in str(missing["err"]), "a room the map lacks exits 1: %s" % [missing])
	var text: Dictionary = tool.run(PackedStringArray(["query", "room", "mume:5003"]), PackedStringArray())
	check(int(text["code"]) == GeoTool.DONE and str(text["out"]).begins_with("mume:5003  East End"), "and as text without --json: %s" % [text["out"]])
	for words: Array in [["normalise"], ["relax"], ["nonsense"], [], ["render", "--view=whole:4951:overview"], ["rekey"], ["query", "area", "Shire"]]:
		var none: Dictionary = GeoTool.new().main(PackedStringArray(words))
		check(int(none["code"]) == GeoTool.USAGE and not str(none["err"]).is_empty(), "%s exits 2 with a word why: %s" % [words, none["err"]])
		# Every command is built (relax since phase 3); render, rekey, relax and query area want a map.
		check(not "not built" in str(none["err"]), "%s: %s" % [words, none["err"]])
	for flags: Array in [["rekey", "--dry-run"], ["render", "--view=whole:4951:overview", "--out=/tmp/x.png"]]:
		var flagged: Dictionary = GeoTool.new().main(PackedStringArray(flags))
		check("--map" in str(flagged["err"]) and not "does not know" in str(flagged["err"]), "%s: the flags are known, the map wanted: %s" % [flags, flagged["err"]])
	var no_map: Dictionary = GeoTool.new().main(PackedStringArray(["query", "room", "mume:1"]))
	check(int(no_map["code"]) == GeoTool.USAGE and "--map" in str(no_map["err"]), "a query without a map exits 2: %s" % [no_map["err"]])

func check_area_rekey_render(tool: RefCounted) -> void:
	# query area: every room of the tag, as query room gives it, the house the rules made of two of them, and
	# the exits between: seven pairs of rooms linked both ways.
	var area: Variant = through_json(tool.query_area("Shire"))
	var keys: Array = []
	for each: Dictionary in area["rooms"]:
		keys.append(each["key"])
	var house: String = str(map.layout.space_of("40"))
	var spaces: Array = (area["spaces"] as Array).map(func(space: Dictionary) -> String: return str(space.get("id", "")))
	check(area["area"] == "the Shire" and keys == ["mume:5001", "mume:5002", "mume:5003", "mume:5005", "mume:5010", "mume:5020", "mume:5040", "mume:5041"]
		and has_keys((area["rooms"] as Array)[0], ROOM_KEYS) and (area["exits"] as Array).size() == 14 and house in spaces,
		"query area gives the area's rooms, its spaces and the exits between the rooms: %s, %s, %d exits" % [keys, spaces, (area["exits"] as Array).size()])
	check(tool.query_area("Mordor").has("error"), "an area no room carries is an error")
	var line: Dictionary = tool.run(PackedStringArray(["query", "area", "the", "Shire"]), PackedStringArray(["--json"]))
	var parsed: Variant = JSON.parse_string(str(line["out"]))
	check(int(line["code"]) == GeoTool.DONE and parsed is Dictionary and (parsed["rooms"] as Array).size() == 8, "the command line takes an area's name of several words")
	var text: Dictionary = tool.run(PackedStringArray(["query", "area", "Shire"]), PackedStringArray())
	check(str(text["out"]).begins_with("Area the Shire: 8 rooms"), "and says it as text: %s" % [str(text["out"]).get_slice("\n", 0)])
	# rekey: a file keyed by map ids, as an old export wrote it; a dry run writes nothing, the real one the keys
	# that outlast an export, and a second finds nothing to do.
	var old_file: String = "user://geo-rekey-%d.json" % OS.get_process_id()
	scratch.append(old_file)
	AtomicFile.write_text(old_file, OverlayIO.layout({"schema": 2, "world": "mume", "rooms": {"3": {"environment": "outdoor"}, "mume:5005": {"environment": "outdoor"}, "4711": {"note": "elsewhere"}}, "spaces": {}}))
	var before: PackedByteArray = FileAccess.get_file_as_bytes(old_file)
	var dry: Dictionary = tool.run(PackedStringArray(["rekey", old_file]), PackedStringArray(["--dry-run", "--json"]))
	var dry_answer: Variant = JSON.parse_string(str(dry["out"]))
	check(int(dry["code"]) == GeoTool.DONE and dry_answer is Dictionary and dry_answer["files"][0]["changes"] == ["rooms: 3 -> mume:5003"]
		and dry_answer["files"][0]["kept"] == ["rooms: 4711, not in this map"] and not bool(dry_answer["files"][0]["written"]) and FileAccess.get_file_as_bytes(old_file) == before,
		"rekey --dry-run says what it would change and writes nothing: %s" % [dry["out"]])
	var done: Dictionary = tool.rekey([old_file] as Array[String])
	var now: Variant = JSON.parse_string(FileAccess.get_file_as_string(old_file))
	check(bool(done["ok"]) and bool(done["files"][0]["written"]) and now is Dictionary and (now["rooms"] as Dictionary).has("mume:5003") and not (now["rooms"] as Dictionary).has("3")
		and (now["rooms"] as Dictionary).has("4711"), "rekey writes the new keys and keeps the one the map lacks: %s" % [now])
	var again: Dictionary = tool.rekey([old_file] as Array[String])
	check(not bool(again["files"][0]["written"]) and (again["files"][0]["changes"] as Array).is_empty() and "nothing to rekey" in str(again["files"][0]["summary"]),
		"a second rekey finds nothing to do: %s" % [again["files"][0]])
	var missing: Dictionary = tool.run(PackedStringArray(["rekey", "user://no-such-overlay.json"]), PackedStringArray())
	check(int(missing["code"]) == GeoTool.REFUSED and "no such file" in str(missing["err"]) and "no such file" in str(missing["out"]), "rekey of a file that is not there exits 1: %s" % [missing])
	# render: refused, with nothing drawn, where xvfb-run is missing, the view unknown or not given.
	var capture := GeoTool.new()
	capture.xvfb = "no-such-xvfb-run-%d" % OS.get_process_id()
	var refused: Dictionary = capture.run(PackedStringArray(["render"]), PackedStringArray(["--view=whole:4951:overview", "--json"]))
	check(int(refused["code"]) == GeoTool.REFUSED and "not installed" in str(refused["err"]), "render without xvfb-run is refused: %s" % [refused["err"]])
	var unknown: Dictionary = GeoTool.new().run(PackedStringArray(["render"]), PackedStringArray(["--view=nowhere-at-all"]))
	check(int(unknown["code"]) == GeoTool.REFUSED and "A view is NAME:ROOM:CAMERA" in str(unknown["err"]), "render of a name alone, no spec, is refused: %s" % [unknown["err"]])
	var bare: Dictionary = GeoTool.new().run(PackedStringArray(["render"]), PackedStringArray())
	check(int(bare["code"]) == GeoTool.REFUSED and "--view" in str(bare["err"]), "render without a view is refused: %s" % [bare["err"]])

## The real map, loaded as the game loads it: the queries and verify read back as JSON, and how long each took.
func check_real_map(map_path: String) -> void:
	var tool := GeoTool.new()
	var stack: Dictionary = GeoTool.stack_for(PackedStringArray(["--overlay=" + HAND]))
	var trouble: String = tool.load_world(map_path, stack["layers"], stack["edited"])
	check(trouble.is_empty(), "the real map loads: " + trouble)
	if not trouble.is_empty():
		return
	var started: int = Time.get_ticks_msec()
	var room: Variant = through_json(tool.query_room("mume:2137388"))
	var room_ms: int = Time.get_ticks_msec() - started
	check(has_keys(room, ROOM_KEYS) and room["name"] == "Bywater Road", "query room mume:2137388 on the real map: %s" % [room.get("name") if room is Dictionary else room])
	started = Time.get_ticks_msec()
	var box: Variant = through_json(tool.query_box(Vector2(158, -78), Vector2(165, -74)))
	var box_ms: int = Time.get_ticks_msec() - started
	check(box is Dictionary and not (box["rooms"] as Array).is_empty(), "query box over Hobbiton finds its rooms: %d" % [(box["rooms"] as Array).size() if box is Dictionary else 0])
	started = Time.get_ticks_msec()
	var report: Variant = through_json(tool.verify(PackedStringArray(["Shire"])))
	var verify_ms: int = Time.get_ticks_msec() - started
	check(report is Dictionary and int(report["totals"]["rooms"]) > 0 and report["areas"] == ["Shire"], "verify --area=Shire on the real map")
	var script: String = "\n".join(PackedStringArray(["select mume:11103010", "mraise 1.5", "mraise off", "mraise auto", "mwhere",
		"select mume:11836158", "mkeep", "mreset", "mcarry off", "mcarry on"]))
	started = Time.get_ticks_msec()
	var planned: Dictionary = tool.plan_script(script)
	var plan_ms: int = Time.get_ticks_msec() - started
	check(bool(planned["ok"]) and (planned["steps"] as Array).size() == 10 and int(planned["after"].get("jumps", -1)) >= 0,
		"a plan of ten lines on the real map: %s" % [planned["steps"].map(func(step: Dictionary) -> String: return str(step["message"]).get_slice("\n", 0))])
	print("  geo on %s: loaded in %d ms; query room %d ms, query box over Hobbiton %d ms (%d rooms, %d spaces), verify --area=Shire %d ms, plan of ten lines %d ms (%d jumps after)" % [
		map_path.get_file(), tool.load_ms, room_ms, box_ms, (box["rooms"] as Array).size(), (box["spaces"] as Array).size(), verify_ms, plan_ms,
		int(planned["after"].get("jumps", -1))])
	started = Time.get_ticks_msec()
	var area: Variant = through_json(tool.query_area("Shire"))
	var area_ms: int = Time.get_ticks_msec() - started
	check(area is Dictionary and (area["rooms"] as Array).size() > (box["rooms"] as Array).size() and not (area["spaces"] as Array).is_empty(),
		"query area Shire on the real map finds more than Hobbiton")
	print("  query area Shire %d ms (%d rooms, %d spaces, %d exits between them, %d bytes of JSON)" % [area_ms, (area["rooms"] as Array).size(),
		(area["spaces"] as Array).size(), (area["exits"] as Array).size(), JSON.stringify(area).length()])
	started = Time.get_ticks_msec()
	var spaces_before: PackedByteArray = FileAccess.get_file_as_bytes(MapOverlay.SPACES)
	var rekeyed: Dictionary = tool.rekey([MapOverlay.SPACES] as Array[String], true)
	var rekey_ms: int = Time.get_ticks_msec() - started
	check(bool(rekeyed["ok"]) and FileAccess.get_file_as_bytes(MapOverlay.SPACES) == spaces_before, "a dry rekey of the shipped spaces writes nothing: %s" % [rekeyed.get("error", "")])
	print("  rekey --dry-run %s %d ms: %s" % [MapOverlay.SPACES, rekey_ms, rekeyed["files"][0]["summary"]])
	if "--render" not in OS.get_cmdline_user_args():
		print("  render not tried: it is the capture tier's (geo_tool_smoke@render, or --render)")
		return
	if not GeoTool.on_path("xvfb-run"):
		print("  render not tried: xvfb-run is not installed")
		return
	# One picture off screen, inside xvfb-run: never on the user's screen.
	var png: String = "user://geo-render-test-%d/hobbiton.png" % OS.get_process_id()
	started = Time.get_ticks_msec()
	var drawn: Dictionary = tool.run(PackedStringArray(["render"]), PackedStringArray(["--view=hobbiton-bridge:2434:orbit:0:0.7:80", "--out=" + png, "--overlay=" + HAND, "--json"]))
	var render_ms: int = Time.get_ticks_msec() - started
	var shown: Variant = JSON.parse_string(str(drawn["out"]))
	var file: String = ProjectSettings.globalize_path(png)
	var size: int = FileAccess.get_file_as_bytes(file).size() if FileAccess.file_exists(file) else 0
	check(int(drawn["code"]) == GeoTool.DONE and shown is Dictionary and shown["png"] == file and size > 1000,
		"render draws hobbiton-bridge off screen to a PNG: %s %s" % [drawn["err"], drawn["out"]])
	print("  render --view=hobbiton-bridge under xvfb-run %d ms: %s, %d bytes" % [render_ms, file, size])
	if FileAccess.file_exists(file):
		DirAccess.remove_absolute(file)
	DirAccess.remove_absolute(file.get_base_dir())
