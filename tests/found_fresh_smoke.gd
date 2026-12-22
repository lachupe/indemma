# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const FoundTool = preload("res://tools/found_gd/steps/found_tool.gd")

var failed: bool = false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var catalogue := MapCatalogue.new()
	check(catalogue.load_map(map_path), "the map reads")
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, MapSource.layers(), catalogue, false), "the shipped layers read: " + overlay.error)
	check(not overlay.found.is_empty(), "found.json is read with them, kept apart")
	var state: Dictionary = FoundLayer.check(overlay.found, RulesHash.stamp(RuleSettings.of_map(catalogue)))
	check(state["state"] == "fresh", "found.json is fresh for the code's rules: %s %s (if the rules' output changed with RULES_VERSION as stored: raise it)" % [state["state"], state["why"]])
	var top: Dictionary = overlay.found.get("found", {})
	var made_with: String = str((top.get("layers", {}) as Dictionary).get("rule_inputs", "")) if top.get("layers") is Dictionary else ""
	check(made_with == SpaceRulesLoad.fingerprint(overlay), "it was made with the shipped layers' statements: %s, the layers' %s" % [
		made_with, SpaceRulesLoad.fingerprint(overlay)])
	var placed_with: String = str((top.get("layers", {}) as Dictionary).get("layout_inputs", "")) if top.get("layers") is Dictionary else ""
	check(placed_with == RoomPositions.inputs_fingerprint(overlay.data), "and with the shipped layers' positions, sizes and spaces: %s, the layers' %s" % [
		placed_with, RoomPositions.inputs_fingerprint(overlay.data)])
	check(not (top.get("layers", {}) as Dictionary).has("land"), "found.json carries no land stamp: %s" % [top.get("layers", {})])
	var has_placed: bool = false
	for id: Variant in overlay.found.get("spaces", {}):
		has_placed = has_placed or (overlay.found["spaces"][id] as Dictionary).has("placed")
	check(not has_placed, "and no placement answer")
	if FileAccess.file_exists(BakeFolder.folder().path_join(FoundLayer.LAND_FILE)):
		var answers: Dictionary = FoundLayer.read_land(catalogue)
		check(not answers.is_empty(), "found_land.json is of this format")
		check(str(answers.get("land", "")) == FoundLayer.land_stamp(), "found_land.json was searched on the folder's land: %s, the land's %s" % [
			answers.get("land", ""), FoundLayer.land_stamp()])
	else:
		print("  note: no %s in %s (the world pack predates it); the next release writes it" % [FoundLayer.LAND_FILE, BakeFolder.folder()])
	check(str(RoomPositions.found_holds(overlay.found).get("state", "x")).is_empty(), "it holds the rule's moves (step 5): %s" % [
		RoomPositions.found_holds(overlay.found)])
	var stored: SpaceRules = SpaceRulesLoad.from_found(overlay.found, catalogue)
	var live: SpaceRules = SpaceRulesLoad.derive(catalogue, overlay, false)
	var turned_down: Dictionary[String, bool] = {}
	var section: Dictionary = overlay.data.get("spaces", {})
	for id: Variant in section:
		if section[id] is Dictionary and str((section[id] as Dictionary).get("state", "")) == "rejected":
			turned_down[str(id)] = true
	var by_rooms: Dictionary[String, StringName] = {}
	for id: StringName in stored.entries:
		by_rooms[rooms_text(stored.entries[id])] = id
	var stored_id: Dictionary[StringName, StringName] = {}
	for id: StringName in live.entries:
		if stored.entries.has(id) and rooms_text(stored.entries[id]) == rooms_text(live.entries[id]):
			stored_id[id] = id
		elif by_rooms.has(rooms_text(live.entries[id])) and not stored.entries.has(id):
			stored_id[id] = by_rooms[rooms_text(live.entries[id])]
		elif stored.entries.has(id):
			stored_id[id] = id
	var matched: Dictionary[StringName, bool] = {}
	var unequal: Array[String] = []
	for id: StringName in live.entries:
		if not stored_id.has(id):
			if not turned_down.has(str(id)):
				unequal.append("%s is not stored" % id)
			continue
		var kept: StringName = stored_id[id]
		matched[kept] = true
		var now: Dictionary = live.entries[id].duplicate()
		var parent: StringName = StringName(str(now.get("parent_id", "")))
		if stored_id.has(parent):
			now["parent_id"] = stored_id[parent]
		if not SpaceRulesLoad.same_space(stored.entries[kept], now):
			unequal.append("%s differs%s" % [kept, "" if kept == id else " (the rules' %s)" % id])
	for id: StringName in stored.entries:
		if not matched.has(id):
			unequal.append("%s is no longer found" % id)
	check(unequal.is_empty(), "found.json holds the rules' %d spaces as they find them now (%d turned down by a shipped layer): %s" % [
		stored.entries.size(), live.entries.size() - stored.entries.size(), unequal.slice(0, 10)])
	var bake: Dictionary = overlay.found.get("bake", {})
	check(not bake.is_empty(), "found.json holds the bake's section (found bake-input)")
	check(str(bake.get("layers", "")) == placed_with and not placed_with.is_empty(),
		"the bake is stamped for the layers the header names: %s, the header's %s" % [bake.get("layers", ""), placed_with])
	var data_world: String = ProjectSettings.globalize_path(BakeFolder.DATA)
	var seen: Dictionary = await BakedFixture.within(data_world, func() -> Dictionary: return FoundTool.without_world(world_seen))
	check(seen["folder"] != data_world and (seen["files"] as PackedStringArray).is_empty() and seen["heights"] == "off",
		"found's bake input is made over an empty bake folder with the heights off, whichever bake folder is set: %s" % [seen])
	var made: Dictionary = await BakedFixture.within(data_world, func() -> Dictionary: return FoundTool.new().bake_answer(map_path))
	check(not made.is_empty(), "the map lays out for the bake")
	if not made.is_empty():
		var shape: Array[String] = BakeAnswer.schema_problems(made)
		check(shape.is_empty(), "BakeAnswer.of() emits exactly data/schemas/bake_answer.json: %s" % "; ".join(shape))
		for part: String in ["spaces", "positions", "rects", "held", "rooms", "paths", "realised", "land_rooms"]:
			check(OverlayIO.same(bake.get(part), made[part]), "the bake's %s are the layers' now (run found bake-input if not): %d stored, %d now" % [
				part, (bake.get(part) as Dictionary).size() if bake.get(part) is Dictionary else int(bake.get(part, -1)),
				(made[part] as Dictionary).size() if made[part] is Dictionary else int(made[part])])
	print("Found fresh smoke: %s (%d checks)" % ["FAILED" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

static func world_seen() -> Dictionary:
	var folder: String = BakeFolder.folder()
	return {"folder": folder, "files": DirAccess.get_files_at(folder), "heights": OS.get_environment(BakeFolder.HEIGHTS_ENV)}

static func rooms_text(entry: Dictionary) -> String:
	var rooms: Array = (entry.get("members", []) as Array).duplicate()
	rooms.sort()
	return ",".join(PackedStringArray(rooms))
