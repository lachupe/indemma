# tier: fast
extends "res://tests/test_support.gd"

const SeedMaps = preload("res://tests/seed_maps.gd")

const FoundTool = preload("res://tools/found_gd/steps/found_tool.gd")
const LocalSpaces = preload("res://tests/local_spaces_maps.gd")

var failed: bool = false
var dir: String = ""
var base: PackedStringArray = []

func tool_run(words: Array) -> Array:
	var tool := FoundTool.new()
	tool.echo = false
	var arguments: PackedStringArray = base.duplicate()
	for word: Variant in words:
		arguments.append(str(word))
	var answer: Dictionary = tool.main(arguments)
	return [answer, tool]

func tool_decide(words: Array) -> Array:
	var command: PackedStringArray = ["-c", FoundTool.PYTHON_RUN, ProjectSettings.globalize_path("res://"), "bake.layout_py.found_review"]
	for word: Variant in words:
		command.append(str(word))
	for option: String in base:
		for flag: String in ["--found=", "--spaces=", "--dir="]:
			if option.begins_with(flag):
				command.append(flag + ProjectSettings.globalize_path(option.trim_prefix(flag)))
	var out: Array = []
	var code: int = OS.execute("python3", command, out, true)
	return [{"code": code, "out": "\n".join(out), "err": "" if code == FoundTool.DONE else "\n".join(out)}]

func tool_loaded(extra: Array = []) -> FoundTool:
	var tool := FoundTool.new()
	tool.echo = false
	var arguments: PackedStringArray = base.duplicate()
	for word: Variant in extra:
		arguments.append(str(word))
	arguments.append("run")
	var parsed: Dictionary = tool.configure(arguments)
	tool.load_map(str((parsed["options"] as Dictionary).get("--map", "")))
	return tool

func tool_status(extra: Array = []) -> Array:
	var tool := FoundTool.new()
	tool.echo = false
	var arguments: PackedStringArray = base.duplicate()
	for word: Variant in extra:
		arguments.append(str(word))
	arguments.append("status")
	var parsed: Dictionary = tool.configure(arguments)
	return [tool.status(str((parsed["options"] as Dictionary).get("--map", ""))), tool]

func refresh_made_with(found_path: String, names: Array[String], layers: String, since: String, placements: String = "") -> Dictionary:
	var errors: Array[String] = []
	var found: Dictionary = FoundLayer.read(found_path, errors)
	var made: Dictionary = (found["found"] as Dictionary)["layers"]
	made[FoundLayer.PLACEMENTS] = placements if not placements.is_empty() else tool_loaded().base_placements(since, names)
	made[FoundLayer.PLACEMENT_LAYERS] = names
	check(FoundLayer.write(found_path, found) == OK, "found.json is stamped with %s" % [names])
	return tool_run(["refresh", "--since=" + since, "--dry-run", layers])[0]

func read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func run() -> void:
	dir = test_path("found_tool_smoke")
	DirAccess.make_dir_recursive_absolute(dir)
	var map_path: String = dir + "/map.xml"
	var layer_path: String = dir + "/spaces.json"
	var found_path: String = dir + "/found.json"
	var work: String = dir + "/work"
	SeedMaps.write(map_path, LocalSpaces.made_up_map())
	check(AtomicFile.write_text(layer_path, OverlayIO.layout(OverlaySchema.empty())) == OK, "the spaces layer is written")
	base = PackedStringArray(["--map=" + map_path, "--found=" + found_path, "--spaces=" + layer_path, "--layers=" + layer_path,
		"--dir=" + work])

	var first: Array = tool_run(["run"])
	var answer: Dictionary = first[0]
	var tool: FoundTool = first[1]
	check(answer["code"] == FoundTool.DONE, "the first run is done: %s %s" % [answer["out"], answer["err"]])
	var rules: SpaceRules = tool.rules
	var junk: String = dir + "/generated.json.gz"
	AtomicFile.write_text(junk, "not json")
	var with_gz := FoundTool.new()
	with_gz.layer_paths.assign([layer_path, junk])
	var written: Dictionary = with_gz.written_layers()
	check(written.has("spaces.json") and not written.has("generated.json.gz"), "a .gz layer is skipped by rule: %s" % [written.keys()])
	check(FoundTool.read_layer(junk).is_empty(), "read_layer leaves a .gz layer alone")
	check(rules != null and rules.entries.size() >= 5, "the rules find the made-up map's spaces: %s" % [rules.entries.keys() if rules != null else []])
	check(tool.problems.is_empty(), "the migration check holds: %s" % [tool.problems])
	var errors: Array[String] = []
	var entries: Array[Dictionary] = FoundReview.read_diff(work + "/found.diff.json", errors)
	var added: Array = entries.filter(func(change: Dictionary) -> bool: return change["type"] == "added")
	var skies: Array = entries.filter(func(change: Dictionary) -> bool: return change["type"] == "sky")
	var masonry_entries: Array = entries.filter(func(change: Dictionary) -> bool: return change["type"] == "masonry")
	check(entries.all(func(change: Dictionary) -> bool: return change["type"] == "added" or FoundLayer.facts_spec().has(change["type"]))
		and not masonry_entries.is_empty(),
		"against nothing stored the diff is only added spaces and facts (including masonry): %s" % [FoundTool.type_counts(entries)])
	var ids: Array = added.map(func(change: Dictionary) -> String: return str(change["id"]))
	ids.sort()
	var today: Array = []
	for id: StringName in rules.entries:
		today.append(OverlayKeys.portable_space_id(str(id), tool.catalogue))
	today.sort()
	check(ids == today, "every space is added under today's id, as a file writes it: %s against %s" % [ids, today])
	check(today.all(func(id: String) -> bool: return id.begins_with(SpaceIds.PREFIX) and not id.contains(":fp:") and not id.contains(":mume:")),
		"every space's id is minted from its name, no room in it: %s" % [today])
	var stored_first: Dictionary = FoundLayer.read(work + "/found.next.json", errors)
	var shaped: bool = not (stored_first.get("spaces", {}) as Dictionary).is_empty()
	for space: Dictionary in (stored_first.get("spaces", {}) as Dictionary).values():
		if space.has("anchor") or space.has("entrance") or space.has("portals") or str(space.get("name", "")).is_empty() \
				or not (space.has("front") or space.has("frame")):
			shaped = false
	check(shaped, "every stored space has a name and its front or frame, no anchor, entrance or Portal set")
	var next: Dictionary = FoundLayer.read(work + "/found.next.json", errors)
	check(errors.is_empty() and FoundLayer.validate(next).is_empty(), "the next file reads and checks: %s" % [errors])
	var header: Dictionary = next.get("found", {})
	check(int(header.get("format", 0)) == FoundLayer.FORMAT and int(header.get("tool", 0)) == FoundTool.TOOL and header.get("steps") == "1-5"
		and not header.has("map")
		and not str(header.get("rules", "")).is_empty() and (header.get("layers", {}) as Dictionary).has("rule_inputs")
		and str((header.get("layers", {}) as Dictionary).get("layout_inputs", "")) == RoomPositions.inputs_fingerprint(tool.overlay.data)
		and str((header.get("layers", {}) as Dictionary).get("placements", "")) == FoundLayer.placement_inputs(tool.overlay.data),
		"the header names no map (ADR 0255), the tool, the steps, the rules and the layers (the statements and the positions): %s" % [header])
	check(str(answer["out"]).contains("the step-5 check holds"), "step 5 runs, and the map laid out from the stored form stands as the rule laid it out: %s" % answer["out"])
	var text: String = FileAccess.get_file_as_string(work + "/found.next.json")
	check(text == FoundLayer.layout(next), "the file is in the found layer's own layout")
	for id: Variant in next["spaces"]:
		var space: Dictionary = next["spaces"][id]
		check(text.contains("\n\t\t%s: %s" % [JSON.stringify(str(id)), OverlayIO.inline(JsonFile.whole_numbers(space))]),
			"%s is one line of the file" % id)
		check(space.get("origin") == "rule" and str(space.get("rule_id", "")).begins_with("S-") and (space.get("rooms", []) as Array).all(
			func(key: Variant) -> bool: return OverlaySchema.valid_room_key(key)), "%s keeps its rule, its rule id and its rooms by key: %s" % [id, space])
	check(not (next.get("facts", {}) as Dictionary).is_empty() and (next["facts"] as Dictionary).has("masonry"), "the facts are in the next file")
	check(tool_decide(["accept"])[0]["code"] == FoundTool.USAGE, "accept with nothing named is a usage error")
	check(tool_run(["accept", "--all"])[0]["code"] == FoundTool.USAGE, "accept is no command of the Godot tool")

	answer = tool_decide(["accept", "--all"])[0]
	check(answer["code"] == FoundTool.DONE, "accept --all is done: %s %s" % [answer["out"], answer["err"]])
	var found: Dictionary = FoundLayer.read(found_path, errors)
	check(errors.is_empty() and FoundLayer.validate(found).is_empty(), "found.json reads and checks")
	check((found.get("spaces", {}) as Dictionary).size() == added.size()
		and ((found.get("facts", {}) as Dictionary).get("sky", {}) as Dictionary).size() == skies.size()
		and OverlayIO.same(found.get("facts", {}), next.get("facts", {})),
		"found.json holds every space and all five fact families accepted")
	answer = tool_run(["run"])[0]
	check(answer["code"] == FoundTool.DONE and FileAccess.get_file_as_string(work + "/found.diff.json") == "[]\n",
		"a second run over what was accepted proposes nothing: %s" % FileAccess.get_file_as_string(work + "/found.diff.json"))

	var spaces: Array = (found["spaces"] as Dictionary).keys()
	spaces.sort()
	var taken: String = str(spaces[0])
	var renamed: String = ""
	for id: Variant in spaces.slice(1):
		if (found["spaces"][id] as Dictionary).has("name"):
			renamed = str(id)
			break
	check(not renamed.is_empty(), "a space has a name")
	var keyed: String = str(found["spaces"][renamed]["rooms"][0])
	var masonry_keys: Array = (found["facts"]["masonry"] as Dictionary).keys()
	masonry_keys.sort()
	var masonry_room: String = str(masonry_keys[0])
	var chamber_list: Array = (found["facts"]["chamber"] as Array).duplicate()
	chamber_list.sort()
	var chamber_room: String = str(chamber_list[0])
	(found["spaces"] as Dictionary).erase(taken)
	found["spaces"][renamed]["name"] = "Renamed by Hand"
	var sky: Dictionary = (found.get_or_add("facts", {}) as Dictionary).get_or_add("sky", {})
	sky[keyed] = "open" if sky.get(keyed) != "open" else "roofed"
	(found["facts"]["masonry"] as Dictionary).erase(masonry_room)
	(found["facts"]["chamber"] as Array).erase(chamber_room)
	(found["found"] as Dictionary)["made"] = "2020-01-01T00:00:00"
	check(FoundLayer.write(found_path, found) == OK, "the hand's found.json is written")
	answer = tool_run(["run"])[0]
	entries = FoundReview.read_diff(work + "/found.diff.json", errors)
	var said: Array = entries.map(func(change: Dictionary) -> String: return "%s %s" % [change["type"], change["id"]])
	said.sort()
	var expected: Array = ["added " + taken, "chamber " + chamber_room, "masonry " + masonry_room, "name " + renamed, "sky " + keyed]
	expected.sort()
	check(said == expected, "the third run proposes the space, name, sky, masonry and chamber back: %s" % [said])
	var number: Callable = func(type: String) -> int:
		for change: Dictionary in entries:
			if change["type"] == type:
				return int(change["n"])
		return -1
	var as_run: String = FileAccess.get_file_as_string(found_path)
	AtomicFile.write_text(found_path, as_run.replace("Renamed by Hand", "Renamed Again"))
	check(tool_decide(["accept", number.call("sky")])[0]["code"] == FoundTool.REFUSED, "accept refuses a found.json changed since the run")
	AtomicFile.write_text(found_path, as_run)
	answer = tool_decide(["accept", number.call("sky")])[0]
	check(answer["code"] == FoundTool.DONE, "the sky is accepted: %s %s" % [answer["out"], answer["err"]])
	check(str((FoundLayer.read(found_path, errors)["found"] as Dictionary).get("made", "")) == "2020-01-01T00:00:00",
		"partial accept does not advance the header while other entries remain open")
	answer = tool_decide(["reject", number.call("name"), "--why=the hand's name stays"])[0]
	check(answer["code"] == FoundTool.DONE, "the rename is rejected: %s %s" % [answer["out"], answer["err"]])
	answer = tool_decide(["reject", number.call("added"), "--why=not a place"])[0]
	check(answer["code"] == FoundTool.DONE, "the space is rejected: %s %s" % [answer["out"], answer["err"]])
	answer = tool_decide(["reject", number.call("masonry"), "--why=keep masonry off"])[0]
	check(answer["code"] == FoundTool.DONE, "the masonry is rejected: %s %s" % [answer["out"], answer["err"]])
	answer = tool_decide(["accept", number.call("chamber")])[0]
	check(answer["code"] == FoundTool.DONE, "the chamber is accepted: %s %s" % [answer["out"], answer["err"]])
	check(tool_decide(["accept", number.call("sky")])[0]["code"] == FoundTool.REFUSED, "an entry decided already is not open")
	found = FoundLayer.read(found_path, errors)
	check(str((found["found"] as Dictionary).get("made", "")) != "2020-01-01T00:00:00",
		"once every open entry is decided the header advances")
	check(str((((found.get("held", {}) as Dictionary).get(renamed, {}) as Dictionary).get("name", {}) as Dictionary).get("why", "")) == "the hand's name stays"
		and found["spaces"][renamed]["name"] == "Renamed by Hand", "the rejected rename is held and the stored name stays: %s" % [found.get("held")])
	check(str((((found.get("held", {}) as Dictionary).get(masonry_room, {}) as Dictionary).get("masonry", {}) as Dictionary).get("why", "")) == "keep masonry off"
		and not (found["facts"]["masonry"] as Dictionary).has(masonry_room)
		and chamber_room in (found["facts"]["chamber"] as Array),
		"rejected masonry stays held while accepted chamber is stored")
	var layer: Variant = read_json(layer_path)
	check(layer is Dictionary and str(((layer as Dictionary).get("spaces", {}) as Dictionary).get(taken, {}).get("state", "")) == "rejected",
		"the rejected space is turned down in the spaces layer: %s" % [layer])
	check(not (found["spaces"] as Dictionary).has(taken), "and is not stored")
	(found["found"] as Dictionary)["rules"] = "0".repeat(32)
	check(FoundLayer.write(found_path, found) == OK, "header rules stamp dirtied to exercise zero-proposal refresh")
	answer = tool_run(["run"])[0]
	check(FileAccess.get_file_as_string(work + "/found.diff.json") == "[]\n",
		"a fourth run proposes nothing: the hold and the rejection keep their proposals from being asked again: %s" % FileAccess.get_file_as_string(work + "/found.diff.json"))
	found = FoundLayer.read(found_path, errors)
	check(not (found["facts"]["masonry"] as Dictionary).has(masonry_room),
		"zero-proposal header refresh does not overwrite a held masonry rejection")
	var stored_sky: Variant = ((found.get("facts", {}) as Dictionary).get("sky", {}) as Dictionary).get(keyed)
	var next_sky: Variant = ((((FoundLayer.read(work + "/found.next.json", errors)).get("facts", {}) as Dictionary).get("sky", {})) as Dictionary).get(keyed)
	check(OverlayIO.same(stored_sky, next_sky), "the sky accepted is the rule's: %s, %s" % [stored_sky, next_sky])

	check(tool_run(["status"])[0]["code"] == FoundTool.USAGE, "status is no command of the Godot tool")
	answer = tool_status()[0]
	check(answer["code"] == FoundTool.REFUSED and str(answer["out"]).contains("bake"), "status refuses before bake-input: %s %s" % [answer["out"], answer["err"]])
	check(tool_run(["run", "--steps=1-7"])[0]["code"] == FoundTool.REFUSED, "a step past 6 is refused")
	var out_path: String = dir + "/rooms.json"
	answer = tool_run(["bake-input", "--out=" + out_path])[0]
	check(answer["code"] == FoundTool.DONE, "bake-input --out writes the bake's list: %s %s" % [answer["out"], answer["err"]])
	var rooms_file: Variant = read_json(out_path)
	var shape: Array[String] = ["not a dictionary"]
	if rooms_file is Dictionary:
		shape = BakeAnswer.schema_problems(rooms_file)
	check(shape.is_empty() and (rooms_file["spaces"] as Dictionary).size() > 0
		and rooms_file.get("paths") is Dictionary and rooms_file.get("realised") is Dictionary,
		"in the shape data/schemas/bake_answer.json says, with spaces, paths and the realised rooms: %s" % [shape])
	check((FoundLayer.read(found_path, errors).get("bake", {}) as Dictionary).is_empty(), "--out leaves found.json alone: %s" % [
		str(FoundLayer.read(found_path, errors).get("bake", {})).left(200)])
	answer = tool_run(["bake-input"])[0]
	check(answer["code"] == FoundTool.DONE, "bake-input writes the section: %s %s" % [answer["out"], answer["err"]])
	answer = tool_status()[0]
	check(answer["code"] == FoundTool.DONE and str(answer["out"]).contains("fresh"), "status says fresh after bake-input: %s %s" % [answer["out"], answer["err"]])
	found = FoundLayer.read(found_path, errors)
	var section: Dictionary = found["bake"]
	var made_with: String = str(found["found"]["layers"]["layout_inputs"])
	check(str(section.get("layers", "")) == made_with and not made_with.is_empty(),
		"the section is stamped with the layers' hash the header names: %s, %s" % [section.get("layers"), made_with])
	var same: bool = true
	for part: String in ["spaces", "positions", "rects", "paths"]:
		same = same and OverlayIO.same(section[part], (rooms_file as Dictionary)[part])
	check(same and section["map"] == "map.xml" and int(section["held"]) == int((rooms_file as Dictionary)["held"]),
		"and holds what --out wrote")
	check(not FileAccess.get_file_as_string(found_path).contains("\"layers\": \"\""), "a stamp is set")
	var edited: Dictionary = FoundLayer.read(found_path, errors)
	var dropped: String = str((edited["spaces"] as Dictionary).keys()[0])
	(edited["spaces"] as Dictionary).erase(dropped)
	check(FoundLayer.write(found_path, edited) == OK, "a space is taken out of found.json by hand")
	tool_run(["run"])
	answer = tool_decide(["accept", "--all"])[0]
	check(answer["code"] == FoundTool.DONE, "the space is proposed and accepted: %s %s" % [answer["out"], answer["err"]])
	found = FoundLayer.read(found_path, errors)
	check(str((found["bake"] as Dictionary).get("layers", "x")).is_empty() and (found["spaces"] as Dictionary).has(dropped),
		"accepting a change to the spaces clears the bake's stamp")
	check(tool_run(["frobnicate"])[0]["code"] == FoundTool.USAGE, "an unknown verb is a usage error")
	check(MapOverlay.DEFAULTS[0] == FoundLayer.PATH and not FoundLayer.PATH in FoundTool.new().layer_paths,
		"found.json is the lowest of the layers a load reads (landing 4), and not one the tool reads its layers from")
	refresh_leg(map_path)
	patch_text_leg()
	print("Found tool smoke: %s (%d checks)" % ["FAIL" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

func patch_text_leg() -> void:
	var hand: String = "{\n\t\"rooms\": {},\n\t\"schema\": 4,\n\t\"spaces\": {\n\t\t\"a:1\": {\"state\": \"rejected\"},\n" \
		+ "\t\t\"c:3\": {\n\t\t\t\"display\": \"portal\",\n\t\t\t\"portals\": {\"main\": {\"at\": [162, 7], \"size\": [2, 1]}}\n\t\t}\n\t},\n" \
		+ "\t\"world\": \"mume\"\n}\n"
	var entry: Dictionary = {"state": "rejected"}
	var patched: String = OverlayIO.patch_text(hand, "spaces", {"b:2": entry})
	var expected: String = hand.replace("\t\t\"c:3\"", "\t\t\"b:2\": {\"state\": \"rejected\"},\n\t\t\"c:3\"")
	check(patched == expected, "patch_text sets one entry in its sorted place and keeps every other line (162, 7 as written): %s" % patched)
	var again: String = OverlayIO.patch_text(patched, "spaces", {"c:3": {"display": "hidden", "state": "rejected"}})
	check(again.contains("\"a:1\": {\"state\": \"rejected\"},\n\t\t\"b:2\"") and again.contains("\"display\": \"hidden\"") and not again.contains("162"),
		"an entry set again is laid as layout_entry() lays it and replaces the old one: %s" % again)
	var empty: String = OverlayIO.patch_text("{\n\t\"rooms\": {},\n\t\"spaces\": {},\n\t\"world\": \"mume\"\n}\n", "spaces", {"z:9": {"state": "rejected"}})
	var parsed: Variant = JSON.parse_string(empty)
	check(parsed is Dictionary and ((parsed as Dictionary)["spaces"] as Dictionary).keys() == ["z:9"] and empty.contains("\t\"world\": \"mume\""),
		"an empty section takes the entry: %s" % empty)
	check(OverlayIO.patch_text(hand, "areas", {"x": {}}).is_empty(), "a section the text does not lay out is refused with \"\"")
	var rooms: String = OverlayIO.patch_text(OverlayIO.layout({"rooms": {"1": {"name": "x"}}, "schema": 4}), "rooms", {"2": {"name": "y"}})
	check(rooms == OverlayIO.layout({"rooms": {"1": {"name": "x"}, "2": {"name": "y"}}, "schema": 4}),
		"in `rooms` a one-field entry is laid on lines as layout() lays it: %s" % rooms)
	patch_layer_leg(hand)
	var fixture: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/layer_layout_input.txt"))
	check(fixture is Dictionary and OverlayIO.layout(fixture) == FileAccess.get_file_as_string("res://tests/fixtures/layer_layout.txt"),
		"OverlayIO.layout() lays the fixture out as tests/fixtures/layer_layout.txt, the text tools/overlay_layer.py's layout() is tested against")

func patch_layer_leg(hand: String) -> void:
	var file: Variant = JSON.parse_string(hand)
	var layer: Dictionary = (file as Dictionary).duplicate(true)
	layer["spaces"]["b:2"] = {"state": "rejected"}
	layer["spaces"].erase("a:1")
	var patched: String = OverlayIO.patch_layer(hand, layer)
	check(not patched.is_empty() and patched.contains("\"c:3\"") and patched.contains("\"b:2\": {\"state\": \"rejected\"},") and not patched.contains("a:1"),
		"patch_layer adds, replaces and removes entries: %s" % patched)
	check(patched.contains("\"size\": [2, 1]") and patched.contains("[162, 7]") and patched.contains("\"c:3\": {\n"), "patch_layer keeps the lines it did not change as they were")
	var same_layer: String = OverlayIO.patch_layer(hand, (file as Dictionary).duplicate(true))
	check(same_layer == hand, "patch_layer of an unchanged layer is the file as it was, byte for byte")
	var cleared: Dictionary = (file as Dictionary).duplicate(true)
	cleared["spaces"] = {}
	var none: String = OverlayIO.patch_layer(hand, cleared)
	check(none == "{\n\t\"rooms\": {},\n\t\"schema\": 4,\n\t\"spaces\": {},\n\t\"world\": \"mume\"\n}\n", "a section emptied by patch_layer is written {}: %s" % none)
	var top: Dictionary = (file as Dictionary).duplicate(true)
	top["world"] = "other"
	check(OverlayIO.patch_layer(hand, top).is_empty(), "a changed top-level value is refused")
	check(OverlayIO.patch_layer(JSON.stringify(file, " "), layer).is_empty(), "a file laid out another way is refused")
	var path: String = dir + "/patch_layer.json"
	AtomicFile.write_text(path, hand)
	var overlay: MapOverlay = MapOverlay.new()
	check(overlay != null, "an overlay exists")

func refresh_leg(map_path: String) -> void:
	var layer_path: String = dir + "/refresh_spaces.json"
	var found_path: String = dir + "/refresh_found.json"
	var since: String = dir + "/since"
	var other: String = dir + "/since_other"
	for folder: String in [since, other]:
		DirAccess.make_dir_recursive_absolute(folder)
	var empty_layer: String = OverlayIO.layout(OverlaySchema.empty())
	check(AtomicFile.write_text(layer_path, empty_layer) == OK, "the refresh's spaces layer is written")
	base = PackedStringArray(["--map=" + map_path, "--found=" + found_path, "--spaces=" + layer_path, "--layers=" + layer_path,
		"--dir=" + dir + "/refresh_work"])
	tool_run(["run"])
	check(tool_decide(["accept", "--all"])[0]["code"] == FoundTool.DONE and tool_run(["bake-input"])[0]["code"] == FoundTool.DONE,
		"a found.json of the refresh's own is made")
	AtomicFile.write_text(since + "/refresh_spaces.json", empty_layer)
	var reader: FoundTool = tool_loaded()
	var both: Dictionary = {}
	for id: Variant in reader.catalogue.room_table.ids():
		var stable: String = OverlayKeys.stable_key(reader.catalogue, str(id))
		both[stable.get_slice(":", 0)] = true
		check(reader.room_key(stable) == stable and reader.grid_cell(stable) != FoundTool.NO_CELL, "a layer's key %s is the room's" % stable)
	check(both.has("mume") and both.has("mm") and reader.room_key("mume:no-such-room").is_empty(),
		"keys by the game's id and by MMapper id both (ADR 0255), and none for a room the map lacks: %s" % [both.keys()])
	var read_errors: Array[String] = []
	check((FoundLayer.read(found_path, read_errors).get("facts", {}) as Dictionary).has("masonry"), "accept already brought masonry facts in")
	var bytes: String = FileAccess.get_file_as_string(found_path)
	var answer: Dictionary = tool_run(["refresh", "--since=" + since])[0]
	check(answer["code"] == FoundTool.DONE and FileAccess.get_file_as_string(found_path) == bytes and str(answer["out"]).contains("byte for byte as it was"),
		"a refresh with nothing changed is done and leaves found.json byte for byte: %s %s" % [answer["out"], answer["err"]])
	var errors: Array[String] = []
	var found: Dictionary = FoundLayer.read(found_path, errors)
	var parents: Dictionary = {}
	for id: Variant in found["spaces"]:
		parents[str((found["spaces"][id] as Dictionary).get("parent", ""))] = true
	var ids: Array = (found["spaces"] as Dictionary).keys()
	ids.sort()
	var today: String = ""
	for id: Variant in ids:
		if today.is_empty() and not parents.has(str(id)):
			today = str(id)
	check(not today.is_empty(), "a space that holds no other: %s" % [ids])
	var kept_id: String = today + "#2"
	found["spaces"][kept_id] = found["spaces"][today]
	(found["spaces"] as Dictionary).erase(today)
	check(FoundLayer.write(found_path, found) == OK, "it is stored as %s" % kept_id)
	var ran: Array = tool_run(["run"])
	check(ran[0]["code"] == FoundTool.DONE and (ran[1] as FoundTool).problems.is_empty()
		and FileAccess.get_file_as_string(dir + "/refresh_work/found.diff.json") == "[]\n",
		"the run keeps the stored id and proposes nothing: %s %s" % [ran[0]["out"], ran[0]["err"]])
	check(tool_run(["bake-input"])[0]["code"] == FoundTool.DONE, "the bake's section is made for it")
	var layer: Dictionary = OverlaySchema.empty()
	layer["spaces"] = {kept_id: {"evidence": "the test's hand turns it down", "origin": "hand", "state": "rejected"}}
	var rejecting: String = OverlayIO.layout(layer)
	check(AtomicFile.write_text(layer_path, rejecting) == OK, "the hand's rejection is written")
	ran = tool_run(["run"])
	check(ran[0]["code"] == FoundTool.DONE and (ran[1] as FoundTool).problems.is_empty(),
		"FIX.88: with a hand's rejection under a stored id that is not today's, the run passes its own checks: %s %s" % [ran[0]["out"], (ran[1] as FoundTool).problems])
	bytes = FileAccess.get_file_as_string(found_path)
	answer = tool_run(["refresh", "--since=" + since, "--dry-run"])[0]
	check(answer["code"] == FoundTool.DONE and FileAccess.get_file_as_string(found_path) == bytes and str(answer["out"]).contains("a dry run"),
		"a dry run explains every entry and writes nothing: %s %s" % [answer["out"], answer["err"]])
	answer = tool_run(["refresh", "--since=" + since])[0]
	check(answer["code"] == FoundTool.DONE and str(answer["out"]).contains("found.json is fresh") and not str(answer["out"]).contains("UNEXPLAINED"),
		"the refresh after the hand's rejection is done and fresh: %s %s" % [answer["out"], answer["err"]])
	check(str(answer["out"]).contains("refresh_spaces.json spaces %s added" % kept_id) or not str(answer["out"]).contains(" open entries (placed"),
		"and names the hand's entry that explains what it took: %s" % [answer["out"]])
	found = FoundLayer.read(found_path, errors)
	check(str((found["bake"] as Dictionary).get("layers", "")) == str(found["found"]["layers"]["layout_inputs"])
		and str(found["found"]["layers"]["placements"]) == FoundLayer.placement_inputs(tool_loaded().overlay.data),
		"the header is the layers' and the bake's section is stamped with it")
	check(FoundLayer.placements_made(found)["layers"] == ["refresh_spaces.json"], "the header names the layers its placements hash covered: %s" % [FoundLayer.placements_made(found)["layers"]])
	bytes = FileAccess.get_file_as_string(found_path)
	AtomicFile.write_text(since + "/refresh_spaces.json", rejecting)
	answer = tool_run(["refresh", "--since=" + since])[0]
	check(answer["code"] == FoundTool.DONE and FileAccess.get_file_as_string(found_path) == bytes, "a second refresh changes nothing: %s" % [answer["out"]])
	var gone: String = ""
	for id: Variant in ids:
		if gone.is_empty() and str(id) != today and not parents.has(str(id)):
			gone = str(id)
	(found["spaces"] as Dictionary).erase(gone)
	check(FoundLayer.write(found_path, found) == OK, "%s is taken out of found.json by hand" % gone)
	bytes = FileAccess.get_file_as_string(found_path)
	answer = tool_run(["refresh", "--since=" + since])[0]
	check(answer["code"] == FoundTool.REFUSED and str(answer["out"]).contains("UNEXPLAINED") and str(answer["out"]).contains(gone)
		and FileAccess.get_file_as_string(found_path) == bytes,
		"an entry no change to a layer explains is refused, named, and found.json left as it was: %s" % [answer["out"]])
	var extra_path: String = dir + "/refresh_extra.json"
	var extra: Dictionary = OverlaySchema.empty()
	extra["spaces"] = {"space:the-extra-layers-own": {"evidence": "the test's second layer says it", "origin": "hand", "state": "rejected"}}
	var extra_text: String = OverlayIO.layout(extra)
	check(AtomicFile.write_text(extra_path, extra_text) == OK and AtomicFile.write_text(since + "/refresh_extra.json", extra_text) == OK,
		"an older list of the layers has a second layer in it")
	var older: FoundTool = tool_loaded(["--layers=%s,%s" % [layer_path, extra_path]])
	var now_list: FoundTool = tool_loaded()
	var older_said: String = FoundLayer.placement_inputs(older.overlay.data)
	var older_names: Array[String] = []
	for path: String in older.layer_paths:
		older_names.append(path.get_file())
	check(now_list.base_placements(since) != older_said and now_list.base_placements(since, older_names) == older_said,
		"a header made with an older list of the layers is read with that list, not today's: %s %s %s" % [now_list.base_placements(since), now_list.base_placements(since, older_names), older_said])
	var kept_found: String = FileAccess.get_file_as_string(found_path)
	var listed_two: Array[String] = ["refresh_spaces.json", "refresh_extra.json"]
	var swapped: Array[String] = ["refresh_extra.json", "refresh_spaces.json"]
	var narrower: String = "--layers=" + layer_path
	var wider: String = "--layers=%s,%s" % [layer_path, extra_path]
	answer = refresh_made_with(found_path, listed_two, narrower, since)
	check(answer["code"] == FoundTool.REFUSED and str(answer["out"]).contains("refresh_extra.json spaces 1") and not str(answer["out"]).contains("are not those"),
		"a header that names a layer today's list lacks: its entries are taken out, and the base is the folder found.json was made from: %s" % [answer["out"]])
	answer = refresh_made_with(found_path, ["refresh_spaces.json"], wider, since)
	check(answer["code"] == FoundTool.REFUSED and str(answer["out"]).contains("refresh_extra.json spaces 1") and not str(answer["out"]).contains("are not those"),
		"a layer today's list has and the header lacks is added in full, though the folder holds its file: %s" % [answer["out"]])
	answer = refresh_made_with(found_path, swapped, wider, since)
	check(answer["code"] == FoundTool.REFUSED and str(answer["out"]).contains("(the list) order (wide)"),
		"the same layers in another order are one wide change: %s" % [answer["out"]])
	var with_extra: String = tool_loaded().base_placements(since, listed_two)
	DirAccess.remove_absolute(since + "/refresh_extra.json")
	answer = refresh_made_with(found_path, listed_two, narrower, since, with_extra)
	check(answer["code"] == FoundTool.REFUSED and str(answer["out"]).contains("are not those") and str(answer["out"]).contains("lacks: refresh_extra.json"),
		"a layer the header names that the folder lacks is named in the refusal: %s" % [answer["out"]])
	AtomicFile.write_text(since + "/refresh_extra.json", extra_text)
	check(AtomicFile.write_text(found_path, kept_found) == OK, "found.json is put back as it was")
	AtomicFile.write_text(other + "/refresh_spaces.json", empty_layer)
	answer = tool_run(["refresh", "--since=" + other])[0]
	check(answer["code"] == FoundTool.REFUSED and str(answer["out"]).contains("are not those found.json was made from")
		and FileAccess.get_file_as_string(found_path) == bytes,
		"layers that are not those found.json was made from are refused as a base: %s" % [answer["out"]])
	answer = tool_run(["refresh", "--since=%s,%s" % [other, since], "--dry-run"])[0]
	check(answer["code"] == FoundTool.REFUSED and str(answer["out"]).contains("UNEXPLAINED") and not str(answer["out"]).contains("are not those"),
		"of several folders the one found.json was made from is the base: %s" % [answer["out"]])
