# tier: fast
extends "res://tests/test_support.gd"

const FixtureSmoke = preload("res://tests/ground_model_fixture_smoke.gd")


class Foreign:
	extends RefCounted
	var held: int = 1


func run() -> void:
	_check_neighbours()
	var opts := LayoutPipeline.Options.new()
	opts.check_edits = false
	opts.use_rules_cache = false
	opts.surface = FixtureSmoke.fixture_surface()
	var layers: Array[String] = [FixtureSmoke.FIXTURE_LAYER]
	var map_path: String = ProjectSettings.globalize_path(FixtureSmoke.FIXTURE_MAP)
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, layers, opts)
	check(laid.error.is_empty(), "the fixture is laid out: %s" % laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	LayoutPipeline.commit(laid)
	check(not laid.layout.frames.spaces.is_empty(), "the fixture holds spaces: %d" % laid.layout.frames.spaces.size())
	_hold_every_class(laid.layout)
	var refused: Array[String] = []
	var text: String = JSON.stringify(BakedLayout.state_of(laid.catalogue, refused), "", true, true)
	check(refused.is_empty(), "the encoder holds every value of the fixture's layout: %s" % [refused.slice(0, 5)])
	var state: Variant = JSON.parse_string(text)
	var kept: Dictionary = _objects_in(state)
	var missing: Array[String] = []
	for name: String in BakedLayout.CLASSES:
		if not kept.has(name):
			missing.append(name)
	check(missing.is_empty(), "every class of the table is baked at least once: missing %s" % [missing])
	var folder: String = test_path("baked-layout")
	DirAccess.make_dir_recursive_absolute(folder)
	var wrote: String = BakedFixture.layout_file(laid.catalogue, folder)
	check(wrote.is_empty(), "the producer's layout is packed as the game's row file: %s" % wrote)
	var fresh := LayoutPipeline.LayoutResult.new()
	fresh.catalogue = MapCatalogue.new()
	check(fresh.catalogue.load_map(map_path), "the fixture reads again")
	fresh.layout = fresh.catalogue.layout
	LayoutLand.set_land(fresh.layout, opts.surface.height_at)
	var why: String = BakedLayout.fill(fresh.catalogue, BakedLayout.open(folder), true)
	check(why.is_empty() and fresh.layout.has_neighbours(), "the row file fills the holders and neighbour columns: %s" % why)
	check(fresh.layout.grounds.is_empty() and fresh.layout.has_ground_records(), "the ground records stay in the row file, read a room at a time")
	var again: Array[String] = []
	var filled: Dictionary = BakedLayout.state_of(fresh.catalogue, again)
	var grounds: Dictionary = {}
	for id: String in laid.catalogue.room_table.ids():
		if BakedLayout.baked_room(fresh.catalogue, id):
			grounds[id] = BakedLayout.encode(fresh.layout.ground_record(id), again)
	(filled["layout"] as Dictionary)["grounds"] = grounds
	var round_trip: String = JSON.stringify(filled, "", true, true)
	var drift: String = _first_difference(state, JSON.parse_string(round_trip))
	check(again.is_empty() and drift.is_empty(), "the filled layout bakes to the same state (an int or a name the same whether its holder is typed or not), floats to their last bit of JSON: %s %s" % [again, drift])
	check(_objects_in(JSON.parse_string(round_trip)) == kept, "no object is dropped on the way back: %s against %s" % [_objects_in(JSON.parse_string(round_trip)), kept])
	var before: PackedStringArray = LayoutPipeline.fingerprint_lines(laid)
	var after: PackedStringArray = LayoutPipeline.fingerprint_lines(fresh)
	var differing: Array[String] = []
	for i: int in mini(before.size(), after.size()):
		if before[i] != after[i]:
			differing.append("%s / %s" % [before[i], after[i]])
	check(before.size() == after.size() and differing.is_empty(), "every room and space stands where the bake laid it: %d of %d lines differ %s" % [
		differing.size(), before.size(), differing.slice(0, 5)])
	for id: String in laid.catalogue.room_table.ids():
		if laid.layout.fall_cell(id) != fresh.layout.fall_cell(id) or laid.layout.storey_of(id) != fresh.layout.storey_of(id) \
				or laid.layout.rect_of(id) != fresh.layout.rect_of(id):
			differing.append(id)
		for side: int in range(4):
			if laid.layout.beside(id, side) != fresh.layout.beside(id, side):
				differing.append("%s %s" % [id, Grid.SIDES[side]])
	check(differing.is_empty(), "the game's queries answer as the bake's layout: %s" % [differing.slice(0, 5)])
	check(not BakedLayout.fill(fresh.catalogue, null).is_empty(), "no baked layout is said, never laid out live")
	check(BakedLayout.open(test_path("baked-layout-none")) == null, "a folder without the layout opens nothing")
	_check_foreign_refused(laid)
	_check_table_complete(laid.layout, laid.catalogue)
	end_test(0)


func _columns(ids: PackedStringArray, starts: PackedInt32Array, rooms: PackedInt32Array) -> WorldRows:
	var rows := WorldRows.new()
	rows.fill({"head": {"room_ids": ids, "neighbour_starts": starts, "neighbours": rooms}})
	return rows


func _check_neighbours() -> void:
	var map := MapCatalogue.new()
	var table: RoomTable = map.room_table
	table.add({"room_id": "hall", "map_position_enu": [0, 0, 0]})
	for id: String in ["z", "a", "raised"]:
		table.add({"room_id": id, "map_position_enu": [1, 0, 0]})
	table.add({"room_id": "hill", "map_position_enu": [3, 0, 0]})
	var layout: MapLayout = map.layout
	var ids := PackedStringArray(table.ids())
	var starts := PackedInt32Array([0, 0, 0, 2, 2, 3, 4, 4, 4, 5, 5, 5, 6, 6, 6, 6, 6, 8, 8, 8, 8])
	var rooms := PackedInt32Array([1, 2, 0, 2, 0, 1, 2, 1])
	var rows: WorldRows = _columns(ids, starts, rooms)
	check(BakedLayout.take_neighbours(layout, rows).is_empty(), "a complete set of side ranges reads")
	check(is_same(layout.beside("hall", 2), table.rooms_at(Vector3i(1, 0, 0))), "the seed keeps its original cell array")
	layout.rects.sizes["z"] = Vector2(1.0, 0.5)
	layout.rects.sizes["a"] = Vector2(1.0, 0.5)
	layout.rects.centres["z"] = Vector2(1.0, -0.25)
	layout.rects.centres["a"] = Vector2(1.0, 0.25)
	layout.lifted.lifts["raised"] = Grid.LEVEL_HEIGHT
	layout.frames.frame_of["hill"] = &"local"
	layout.take_grounds({"hill": {"hb": [["a", "z"], [], [], []]}})
	check(not layout.has_neighbours(), "replacing grounds drops the previous columns")
	check(layout.beside("hall", 2) == ["z", "a"], "fractional neighbours exclude a different lift")
	check(BakedLayout.take_neighbours(layout, rows).is_empty(), "ready to read the packed fixture")
	var columns: MapLayout.Neighbours = layout.neighbours
	for id: String in ids:
		for side: int in range(4):
			var packed := layout.beside(id, side)
			layout.neighbours = null
			check(layout.beside(id, side) == packed, "geometry and packed agree for %s %s" % [id, Grid.SIDES[side]])
			layout.neighbours = columns
	layout.beside("hill", 0).clear()
	layout.beside("hall", 0).append("a")
	check(layout.beside("hill", 0) == ["a", "z"] and layout.beside("hall", 0).is_empty(), "callers own both empty and populated results")
	check(layout.beside("a", 2).is_empty(), "a hillside override need not have a reverse")
	var swapped := rooms.duplicate()
	swapped[0] = 2
	swapped[1] = 1
	check(BakedLayout.take_neighbours(layout, _columns(ids, starts, swapped)).is_empty() and layout.beside("hall", 2) == ["a", "z"], "the lookup follows packed order")
	var missing := WorldRows.new()
	missing.fill({"head": {"room_ids": ids}})
	var reversed := starts.duplicate()
	reversed[4] = 0
	var reordered := ids.duplicate()
	reordered.reverse()
	var outside := rooms.duplicate()
	outside[4] = -1
	for broken: WorldRows in [missing, _columns(reordered, starts, rooms), _columns(ids, PackedInt32Array([0]), rooms), _columns(ids, reversed, rooms), _columns(ids, starts, outside)]:
		check(not BakedLayout.take_neighbours(layout, broken).is_empty() and not layout.has_neighbours(), "a missing or damaged neighbour index is rejected")
	check(BakedLayout.take_neighbours(layout, rows).is_empty(), "restore original columns")
	layout.version += 1
	layout.lifted.lifts.clear()
	check(layout.beside("hall", 2) == ["z", "a", "raised"], "a layout revision reads changed lifts")
	layout.lifted.lifts["raised"] = Grid.LEVEL_HEIGHT
	check(BakedLayout.take_neighbours(layout, rows).is_empty(), "restore the lifted fixture")
	layout.places.version += 1
	layout.rects.centres["a"] = Vector2(5.0, 0.25)
	check(layout.beside("hall", 2) == ["z"], "a placement revision reads changed rectangles")
	layout.rects.centres["a"] = Vector2(1.0, 0.25)
	check(BakedLayout.take_neighbours(layout, rows).is_empty(), "restore the unchanged rectangles")
	table.add({"room_id": "new", "map_position_enu": [-1, 0, 0]})
	check(layout.beside("hall", 0) == ["new"], "a room revision reads new cells")


func _hold_every_class(layout: MapLayout) -> void:
	if layout.story == null:
		var story := HeightStory.new()
		story.data = {"rooms": {}}
		story.path = "fixture"
		layout.story = story
	var held: bool = false
	for id: String in layout.paths:
		held = held or not layout.paths[id].crossings.is_empty()
	if held:
		return
	var ids: Array = layout.room_table.ids()
	ids.sort()
	var record := PathRecord.new()
	record.kind = PathRecord.W
	record.from = str(ids[0])
	record.to = str(ids[1])
	record.dir = "north"
	record.cells = [Vector2i(0, 1)]
	record.crossings = [PathRecord.Crossing.new(Vector2i(0, 1), 1, 0.25)]
	var paths: Dictionary[String, PathRecord] = layout.paths.duplicate()
	paths[record.from + ":north"] = record
	layout.paths = paths


func _objects_in(value: Variant) -> Dictionary:
	var counts: Dictionary = {}
	_count_objects(value, counts)
	return counts


func _count_objects(value: Variant, counts: Dictionary) -> void:
	if value is Array:
		for item: Variant in value:
			_count_objects(item, counts)
	elif value is Dictionary:
		var record: Dictionary = value
		if str(record.get(BakedLayout.TAG, "")) == "o":
			counts[str(record["c"])] = int(counts.get(str(record["c"]), 0)) + 1
		for key: Variant in record:
			_count_objects(record[key], counts)


func _check_foreign_refused(laid: LayoutPipeline.LayoutResult) -> void:
	var refused: Array[String] = []
	check(BakedLayout.encode([Foreign.new()], refused) == [null] and refused.size() == 1, "an object of a class outside the table is refused: %s" % [refused])
	refused.clear()
	BakedLayout.encode({"words": RegEx.create_from_string("a")}, refused)
	check(refused.size() == 1, "an engine object in a saved container is refused: %s" % [refused])
	laid.layout.grounds["foreign"] = Foreign.new()
	var folder: String = test_path("baked-layout-refused")
	DirAccess.make_dir_recursive_absolute(folder)
	var why: String = BakedFixture.layout_file(laid.catalogue, folder)
	laid.layout.grounds.erase("foreign")
	check(not why.is_empty() and not FileAccess.file_exists(BakedLayout.path_in(folder)), "the bake hands over no layout that would lose an object: %s" % why)
	var ids: Array = laid.catalogue.room_table.ids()
	var stored := WorldRows.new()
	stored.fill({"head": {"room_ids": PackedStringArray(ids), "world_cells": null}, "tables": {
		BakedLayout.FIELD_TABLE: _table({"layout/found_moves": {BakedLayout.VALUE: {"held": {BakedLayout.REFERENCE: 0}}}}),
		BakedLayout.OBJECT_TABLE: _table({"0": {BakedLayout.CLASS: "Foreign"}})}})
	var fresh := MapCatalogue.new()
	fresh.load_map(ProjectSettings.globalize_path(FixtureSmoke.FIXTURE_MAP))
	check(not BakedLayout.fill(fresh, stored).is_empty(), "a baked layout naming a class outside the table is not read")


func _table(records: Dictionary) -> Dictionary:
	var index: Dictionary = {}
	var starts := PackedInt64Array([0])
	var bytes := PackedByteArray()
	for key: String in records:
		index[key] = starts.size() - 1
		bytes.append_array(var_to_bytes(records[key]))
		starts.append(bytes.size())
	return {"index": index, "starts": starts, "bytes": bytes}


func _check_table_complete(layout: MapLayout, catalogue: MapCatalogue) -> void:
	var unknown: Array[String] = []
	var seen: Dictionary = {}
	var walked: int = 0
	for property: Dictionary in (MapLayout as Script).get_script_property_list():
		if BakedLayout.FIELDS.has(StringName(str(property["name"]))):
			_walk_declared(property, layout, MapLayout as Script, seen, unknown)
			walked += 1
	for property: Dictionary in (MapCatalogue as Script).get_script_property_list():
		if BakedLayout.CATALOGUE_FIELDS.has(StringName(str(property["name"]))):
			_walk_declared(property, catalogue, MapCatalogue as Script, seen, unknown)
			walked += 1
	check(walked == BakedLayout.FIELDS.size() + BakedLayout.CATALOGUE_FIELDS.size(), "every saved field is declared: %d" % walked)
	check(unknown.is_empty(), "every class a saved field can hold by its declared type is in BakedLayout.CLASSES: %s" % [unknown])
	check(seen.size() == BakedLayout.CLASSES.size(), "the table holds no class the saved fields cannot reach: reached %s" % [seen.keys()])


func _walk_declared(property: Dictionary, holder: Object, owner: Script, seen: Dictionary, unknown: Array[String]) -> void:
	if BakedLayout.runtime_handle(property, null):
		return
	var where: String = "%s.%s" % [owner.resource_path.get_file(), property["name"]]
	var declared: Array[Script] = []
	var engine: Array[String] = []
	var value: Variant = holder.get(property["name"])
	match int(property["type"]):
		TYPE_OBJECT:
			var named: Script = _script_named(str(property["class_name"]), owner)
			if named != null:
				declared.append(named)
			else:
				engine.append(str(property["class_name"]))
		TYPE_ARRAY:
			var list: Array = value
			if list.get_typed_builtin() == TYPE_OBJECT:
				_element(list.get_typed_script(), list.get_typed_class_name(), declared, engine)
		TYPE_DICTIONARY:
			var table: Dictionary = value
			if table.get_typed_key_builtin() == TYPE_OBJECT:
				_element(table.get_typed_key_script(), table.get_typed_key_class_name(), declared, engine)
			if table.get_typed_value_builtin() == TYPE_OBJECT:
				_element(table.get_typed_value_script(), table.get_typed_value_class_name(), declared, engine)
	for name: String in engine:
		unknown.append("%s holds engine objects (%s)" % [where, name])
	for script: Script in declared:
		var key: String = ""
		for held: String in BakedLayout.CLASSES:
			if BakedLayout.CLASSES[held] == script:
				key = held
		if key.is_empty():
			unknown.append("%s holds %s" % [where, script.resource_path if not script.resource_path.is_empty() else str(script)])
			continue
		if seen.has(key):
			continue
		seen[key] = true
		var made: Object = (script as GDScript).new()
		for field: Dictionary in script.get_script_property_list():
			if int(field["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
				_walk_declared(field, made, script, seen, unknown)


func _element(script: Variant, name: StringName, declared: Array[Script], engine: Array[String]) -> void:
	if script is Script:
		declared.append(script)
	else:
		engine.append(str(name))


func _script_named(name: String, owner: Script) -> Script:
	if name.begins_with("res://"):
		return load(name) as Script
	for entry: Dictionary in ProjectSettings.get_global_class_list():
		if str(entry["class"]) == name:
			return load(str(entry["path"])) as Script
	var inner: Variant = owner.get_script_constant_map().get(name)
	return inner as Script



func _untyped(value: Variant) -> Variant:
	if value is Dictionary and str((value as Dictionary).get(BakedLayout.TAG, "")) in ["i", "n"]:
		return (value as Dictionary)["v"]
	return value


func _first_difference(before: Variant, after: Variant, at: String = "") -> String:
	before = _untyped(before)
	after = _untyped(after)
	if before is float and after is float:
		return "" if is_equal_approx(before, after) or (is_nan(before) and is_nan(after)) else "%s: %s / %s" % [at, before, after]
	if typeof(before) != typeof(after):
		return "%s: %s / %s" % [at, str(before).left(200), str(after).left(200)]
	if before is Dictionary:
		if (before as Dictionary).size() != (after as Dictionary).size():
			return "%s: %s / %s keys" % [at, (before as Dictionary).keys(), (after as Dictionary).keys()]
		for key: Variant in before:
			if not (after as Dictionary).has(key):
				return "%s.%s: only before" % [at, key]
			var inside: String = _first_difference(before[key], after[key], "%s.%s" % [at, key])
			if not inside.is_empty():
				return inside
		return ""
	if before is Array:
		if (before as Array).size() != (after as Array).size():
			return "%s: %d / %d items" % [at, (before as Array).size(), (after as Array).size()]
		for item: int in (before as Array).size():
			var inside: String = _first_difference(before[item], after[item], "%s[%d]" % [at, item])
			if not inside.is_empty():
				return inside
		return ""
	return "" if before == after else "%s: %s / %s" % [at, str(before).left(200), str(after).left(200)]
