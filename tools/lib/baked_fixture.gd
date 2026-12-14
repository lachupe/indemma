class_name BakedFixture
extends RefCounted

const ROOMS_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake.tools import room_facts_fixture; sys.exit(room_facts_fixture.main(sys.argv[2:]))"
const LAYOUT_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake.layout import transform_layout; sys.exit(transform_layout.main(sys.argv[2:]))"
const LAND_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake import land_fixture; sys.exit(land_fixture.main(sys.argv[2:]))"
const LAND_MARGIN: int = 16


class SampledLand extends RefCounted:
	var reads: Callable = Callable()
	var land_cells: LandCellFacts = null
	var side_banks: WorldRows = null

	func height_at(x: int, y: int) -> float:
		return float(reads.call(x, y))
const TWIN_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake.shared import game_rows; sys.exit(game_rows.main(sys.argv[2:]))"
const STEP_CODE: Array[String] = ["res://bake"]
const ROWS_CODE: Array[String] = ["res://bake/shared/game_rows.py", "res://bake/shared/game_defaults.py", "res://bake/shared/game_file.py", "res://bake/shared/godot_bytes.py", "res://bake/shared/godot_variant.py"]
const WAYS_CODE: Array[String] = ["res://bake", "res://src"]
const STEP_DATA: Array[String] = ["res://data/vocab", "res://data/props/rules.json", "res://data/world/bake.json", "res://data/world/rule_settings.json"]
const CACHE: String = "baked-fixture-cache"


static func folder_for(name: String) -> String:
	return OS.get_user_data_dir().path_join("baked-fixture-%s-%d" % [name, OS.get_process_id()])


static func _layer_pair(path: String) -> Array[String]:
	return [path, path if path.begins_with("res://") else ProjectSettings.globalize_path(path)]


static func bake(map_path: String, edited_overlay: String, folder: String, layers: Array[String] = [], land_dir: String = "") -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var arguments: Array[String] = [
		"--bake=" + ProjectSettings.globalize_path(folder),
		"--map=" + ProjectSettings.globalize_path(map_path),
	]
	if not edited_overlay.is_empty():
		var pair: Array[String] = _layer_pair(edited_overlay)
		arguments.append("--edited=" + pair[0])
		arguments.append("--edited-file=" + pair[1])
	if not layers.is_empty():
		for layer: String in layers:
			var pair: Array[String] = _layer_pair(layer)
			arguments.append("--layer=" + pair[0])
			arguments.append("--layer-file=" + pair[1])
	var selected_land: String = land_dir if not land_dir.is_empty() else BakeFolder.folder()
	if not selected_land.is_empty():
		arguments.append("--land=" + ProjectSettings.globalize_path(selected_land))
	if not BakeFolder.story_on():
		arguments.append("--no-story")
	var printed: Array = []
	var code: int = OS.execute("python3", ["-c", ROOMS_STEP, ProjectSettings.globalize_path("res://")] + arguments, printed, true)
	WorldPack.forget()
	if code != 0:
		return "".join(printed).strip_edges()
	return ""


static func _write_layout_state(catalogue: MapCatalogue, path: String) -> String:
	var refused: Array[String] = []
	var state: Dictionary = BakedLayout.state_of(catalogue, refused)
	if not refused.is_empty():
		return BakedLayout.refused_state(refused)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return "Could not write %s (%s)" % [path, error_string(FileAccess.get_open_error())]
	file.store_string(JSON.stringify(state, "", true, true))
	file.close()
	return ""


static func layout_file(catalogue: MapCatalogue, folder: String) -> String:
	var emitted: String = folder.path_join("layout-%d.json" % OS.get_process_id())
	var why: String = _write_layout_state(catalogue, emitted)
	if not why.is_empty():
		return why
	_python(LAYOUT_STEP, ["pack", ProjectSettings.globalize_path(emitted), ProjectSettings.globalize_path(BakedLayout.path_in(folder))])
	DirAccess.remove_absolute(emitted)
	WorldPack.forget()
	return ""


static func overlay_file(overlay: MapOverlay, catalogue: MapCatalogue, folder: String) -> String:
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	var raw: Dictionary = {
		"room_ids": ids,
		"data": overlay.data,
		"sources": Array(overlay.sources),
		"found": overlay.found,
		"found_land": overlay.found_land,
		"unplaced": overlay.unplaced,
		"warnings": Array(overlay.warnings),
		"provenance_index": overlay.provenance_index,
		"provenance_paths": Array(overlay.provenance_paths),
	}
	var refused: Array[String] = []
	var encoded: Variant = BakedLayout.encode(raw, refused)
	if not refused.is_empty():
		return "Could not encode overlay for %s: %s" % [folder, "; ".join(PackedStringArray(refused.slice(0, 5)))]
	DirAccess.make_dir_recursive_absolute(folder)
	var input: String = folder.path_join("overlay-%d.json" % OS.get_process_id())
	var file := FileAccess.open(input, FileAccess.WRITE)
	if file == null:
		return "Could not write %s (%s)" % [input, error_string(FileAccess.get_open_error())]
	file.store_string(JSON.stringify(encoded, "", true, true))
	file.close()
	_python(ROOMS_STEP, ["--in=" + ProjectSettings.globalize_path(input), "--overlay=" + ProjectSettings.globalize_path(folder)])
	DirAccess.remove_absolute(input)
	return ""


static func twin(path: String) -> String:
	_python(TWIN_STEP, ["twin", ProjectSettings.globalize_path(path)])
	WorldPack.forget()
	return WorldPack.twin_of(path)


static func _python(step: String, arguments: Array[String]) -> void:
	var printed: Array = []
	var code: int = OS.execute("python3", ["-c", step, ProjectSettings.globalize_path("res://")] + arguments, printed, true)
	assert(code == 0, "%s failed: %s" % [" ".join(arguments), "".join(printed)])


static func layout(catalogue: MapCatalogue, overlay: MapOverlay = null) -> String:
	if overlay == null:
		overlay = MapOverlay.new()
	return str(SecretsHidden.known(catalogue, _layout.bind(catalogue, overlay)))


static func _layout(catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	var bake_overlay: MapOverlay = baking(overlay)
	LayoutFacts.fill(catalogue, bake_overlay)
	rooms(catalogue, bake_overlay)
	var refused: Array[String] = []
	var state: Dictionary = BakedLayout.state_of(catalogue, refused)
	if not refused.is_empty():
		return "the made-up layout cannot be baked: " + "; ".join(PackedStringArray(refused.slice(0, 5)))
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + JSON.stringify(state)).to_utf8_buffer())
	var folder: String = OS.get_user_data_dir().path_join(CACHE).path_join("layout-" + hashing.finish().hex_encode())
	if not FileAccess.file_exists(BakedLayout.path_in(folder)):
		var making: String = folder + "-%d" % OS.get_process_id()
		DirAccess.make_dir_recursive_absolute(making)
		var wrote: String = layout_file(catalogue, making)
		if not wrote.is_empty():
			return wrote
		_settle(making, folder)
	catalogue.layout.ground = GroundHeight.new(catalogue.layout).hold(catalogue.layout.ground.land if catalogue.layout.ground != null else null)
	var why: String = BakedLayout.fill(catalogue, BakedLayout.open(folder))
	if not why.is_empty():
		return why
	overlay.looks = BakedRooms.looks(catalogue)
	return ""


static func _json(path: String) -> Variant:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	return JSON.parse_string(bytes.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8() if path.ends_with(".gz") \
		else bytes.get_string_from_utf8())


static func land(layout: MapLayout, sampler: Callable, sea: Array[Vector2i] = [], banks: Dictionary = {}) -> void:
	var box: Array[int] = land_box(layout)
	var rows: Array = []
	for y: int in range(box[3], box[2] - 1, -1):
		var row: Array = []
		for x: int in range(box[0], box[1] + 1):
			row.append(float(sampler.call(x, y)))
		rows.append(row)
	var seas: Array = []
	for cell: Vector2i in sea:
		seas.append([cell.x, cell.y])
	var text: String = JSON.stringify({"box": box, "rows": rows, "sea": seas})
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + text).to_utf8_buffer())
	var folder: String = OS.get_user_data_dir().path_join(CACHE).path_join("land-" + hashing.finish().hex_encode())
	if not FileAccess.file_exists(folder.path_join(LandCellFacts.FILE)):
		var making: String = folder + "-%d" % OS.get_process_id()
		DirAccess.make_dir_recursive_absolute(making)
		var input: String = making.path_join("cells.json")
		var file := FileAccess.open(input, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		_python(LAND_STEP, [ProjectSettings.globalize_path(input), ProjectSettings.globalize_path(making)])
		_settle(making, folder)
	var spec: Dictionary = {"file": LandCellFacts.FILE, "width": box[1] - box[0] + 1, "height": box[3] - box[2] + 1}
	var read: Dictionary = LandCellFacts.read(folder, spec, {"west": box[0], "east": box[1], "south": box[2], "north": box[3]})
	assert(read["facts"] != null, str(read["reason"]))
	var held := SampledLand.new()
	held.reads = sampler
	held.land_cells = read["facts"]
	held.side_banks = rows_of(LandRead.SIDE_BANKS, {"schema": 1, LandRead.BANKS: banks})
	LandRead.take_land(layout, held.height_at)


static func land_box(layout: MapLayout) -> Array[int]:
	var low := Vector2i(0, 0)
	var high := Vector2i(0, 0)
	var first: bool = true
	for key: Variant in layout.rooms:
		var id: String = str(key)
		if layout.frame_of(id) != MapLayout.WORLD:
			continue
		var cell := Vector2i(layout.cell_of(id).x, layout.cell_of(id).y)
		low = cell if first else low.min(cell)
		high = cell if first else high.max(cell)
		first = false
	var box: Array[int] = [low.x - LAND_MARGIN, high.x + LAND_MARGIN, low.y - LAND_MARGIN, high.y + LAND_MARGIN]
	return box


static func rows_of(name: String, table: Dictionary) -> WorldRows:
	return WorldRows.open(rows_file(name, table))


static func rows_file(name: String, table: Dictionary) -> String:
	var text: String = JSON.stringify(table)
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + name + "\n" + text).to_utf8_buffer())
	var made: String = OS.get_user_data_dir().path_join(CACHE).path_join("rows-" + hashing.finish().hex_encode() + ".var")
	_write_rows(name, text, made)
	return made


static func _write_rows(name: String, text: String, made: String) -> void:
	if FileAccess.file_exists(made):
		return
	DirAccess.make_dir_recursive_absolute(made.get_base_dir())
	var input: String = made.get_basename() + "-%d.in.json" % OS.get_process_id()
	var file := FileAccess.open(input, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var output: String = made.get_basename() + "-%d.out.var" % OS.get_process_id()
	_python(TWIN_STEP, ["game", name, input, output])
	DirAccess.remove_absolute(input)
	DirAccess.rename_absolute(output, made)


static func unbaked_folder() -> String:
	var files: Array[String] = []
	files.assign(ROWS_CODE)
	var folder: String = OS.get_user_data_dir().path_join(CACHE).path_join("unbaked-" + _key_of(files))
	_write_rows(BakedRooms.NAME, JSON.stringify({BakedRooms.TABLE: {}}), WorldPack.twin_of(folder.path_join(BakedRooms.NAME)))
	return folder


static func room_rows(catalogue: MapCatalogue, rooms_table: Dictionary) -> BakedRooms:
	return BakedRooms.install(catalogue, rows_of(BakedRooms.NAME, {"rooms": rooms_table}))


static func edge_rows(catalogue: MapCatalogue, table: Dictionary) -> BakedEdges:
	return BakedEdges.install(catalogue, rows_of(BakedEdges.NAME, table))


static func loaded(result: Dictionary) -> Dictionary:
	if result.has("error"):
		return result
	var catalogue: MapCatalogue = result["catalogue"]
	var overlay := MapOverlay.new()
	overlay.seeding = (result["overlay"] as MapOverlay).seeding
	if not OverlayMerge.load_files(overlay, OverlayMerge.stack(str(result["overlay_path"])), catalogue):
		return {"error": "the made-up map's overlay stack cannot be read: " + overlay.error}
	var why: String = layout(catalogue, overlay)
	if why.is_empty():
		why = ways(catalogue, overlay)
	if not why.is_empty():
		return {"error": why}
	var baked: Dictionary = result.duplicate()
	baked["overlay"] = overlay
	return baked


static func rooms(catalogue: MapCatalogue, overlay: MapOverlay = null) -> BakedRooms:
	var table: String = str(SecretsHidden.known(catalogue, _table.bind(catalogue, overlay)))
	return BakedRooms.install(catalogue, rows_of(BakedRooms.NAME, JSON.parse_string(FileAccess.get_file_as_string(table)) as Dictionary))


static func baking(overlay: MapOverlay) -> MapOverlay:
	if overlay.look_rule.is_valid():
		return overlay
	var made: MapOverlay = RoomLook.adopt(overlay.snapshot())
	made.claim()
	return made


static func _fine_land(catalogue: MapCatalogue) -> String:
	if catalogue.layout == null or catalogue.layout.ground == null or not catalogue.layout.ground.has_fine():
		return ""
	var surface: Variant = catalogue.layout.ground.land.surface
	if surface != null and not str(surface.bake_dir).is_empty():
		return ProjectSettings.globalize_path(str(surface.bake_dir))
	return ProjectSettings.globalize_path(BakeFolder.folder())


static func _land_key(land_dir: String) -> String:
	return land_key(land_dir)


static func land_key(land_dir: String) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(("dir=%s\nstory=%s\n" % [land_dir, str(BakeFolder.story_on())]).to_utf8_buffer())
	if land_dir.is_empty() or not DirAccess.dir_exists_absolute(land_dir):
		return hashing.finish().hex_encode()
	var seen: Dictionary = {}
	var add_name: Callable = func(name: String) -> void:
		if name.is_empty():
			return
		var path: String = land_dir.path_join(name)
		if FileAccess.file_exists(path):
			seen[name] = path
		if name.ends_with(".json") or name.ends_with(".json.gz"):
			var twin_name: String = WorldPack.twin_of(name)
			var twin_path: String = land_dir.path_join(twin_name)
			if FileAccess.file_exists(twin_path):
				seen[twin_name] = twin_path
	for name: String in BakeFolder.NAMED:
		add_name.call(name)
	for name: String in [BakeFolder.WAYS, BakeFolder.PEOPLE, BakeFolder.FRONT_STAIRS, BakeFolder.CAVE_SHELL,
			LandCellFacts.FILE, LandRead.SIDE_BANKS]:
		add_name.call(name)
	for name: String in DirAccess.get_files_at(land_dir):
		if name.ends_with(".json"):
			add_name.call(name)
	var world_path: String = land_dir.path_join(BakeFolder.WORLD)
	var meta: Variant = WorldPack.read(world_path) if FileAccess.file_exists(WorldPack.twin_of(world_path)) else _json(world_path)
	if meta is Dictionary:
		for section: Variant in (meta as Dictionary).values():
			if section is Dictionary:
				for field: String in ["file", "document"]:
					var ref: Variant = (section as Dictionary).get(field)
					if ref is String and not (ref as String).is_empty():
						add_name.call(ref as String)
	var names: Array = seen.keys()
	names.sort()
	for name: Variant in names:
		var path: String = str(seen[name])
		hashing.update(("%s %s\n" % [str(name), FileAccess.get_sha256(path)]).to_utf8_buffer())
	return hashing.finish().hex_encode()


static func _sampled_land(layout: MapLayout) -> Dictionary:
	if layout == null or layout.ground == null:
		return {}
	var ground: GroundHeight = layout.ground
	if ground.land.source != GroundHeight.Source.SAMPLER:
		return {}
	var box: Array[int] = land_box(layout)
	var rows: Array = []
	for y: int in range(box[3], box[2] - 1, -1):
		var row: Array = []
		for x: int in range(box[0], box[1] + 1):
			row.append(float(ground.land.sampler.call(x, y)))
		rows.append(row)
	return {"box": box, "rows": rows}


static func _table(catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	overlay = baking(overlay if overlay != null else MapOverlay.new())
	var doc: Dictionary = _map_of(catalogue, overlay)
	if catalogue.layout != null:
		catalogue.layout.build_incoming()
		var refused: Array[String] = []
		doc["layout_state"] = BakedLayout.state_of(catalogue, refused)
		if not refused.is_empty():
			assert(false, BakedLayout.refused_state(refused))
		var sampled: Dictionary = _sampled_land(catalogue.layout)
		if not sampled.is_empty():
			doc["land"] = sampled
	var land_dir: String = _fine_land(catalogue)
	var given: String = JSON.stringify(doc, "", true, true)
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + _land_key(land_dir) + "\n" + given).to_utf8_buffer())
	var folder: String = OS.get_user_data_dir().path_join(CACHE)
	var made: String = folder.path_join(hashing.finish().hex_encode() + ".json")
	if not FileAccess.file_exists(made):
		DirAccess.make_dir_recursive_absolute(folder)
		var input: String = made.get_basename() + "-%d.in.json" % OS.get_process_id()
		var output: String = made.get_basename() + "-%d.out.json" % OS.get_process_id()
		var file := FileAccess.open(input, FileAccess.WRITE)
		file.store_string(given)
		file.close()
		var arguments: Array[String] = ["--in=" + input, "--out=" + output]
		if not land_dir.is_empty():
			arguments.append("--land=" + land_dir)
		_python(ROOMS_STEP, arguments)
		DirAccess.remove_absolute(input)
		DirAccess.rename_absolute(output, made)
	return made


static func _map_of(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var trees: Array[String] = []
	var people: Dictionary = {}
	for key: Variant in catalogue.rooms:
		if RoomFacts.up_a_tree(catalogue, overlay, str(key)):
			trees.append(str(key))
		var folk: String = PlacePeople.of(catalogue, str(key))
		if not folk.is_empty():
			people[str(key)] = [folk, PlacePeople.by(catalogue, str(key))]
	return {"rooms": catalogue.rooms, "overlay": overlay.data, "found": {"facts": {"aloft": trees}}, "people": people}


static func ways(catalogue: MapCatalogue, overlay: MapOverlay = null) -> String:
	return str(SecretsHidden.known(catalogue, _ways.bind(catalogue, overlay)))


static func _ways(catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	var refused: String = _edges_refused(catalogue)
	if not refused.is_empty():
		return refused
	var bake_overlay: MapOverlay = baking(overlay if overlay != null else MapOverlay.new())
	var doc: Dictionary = _edge_doc(catalogue, bake_overlay)
	var land_dir: String = _fine_land(catalogue)
	var edge_folder: String = _edge_folder(JSON.stringify(doc, "", true, true), land_dir)
	var ways_map: String = _ways_map(catalogue, doc)
	var table: Variant = _json(edge_folder.path_join(BakedEdges.NAME))
	var edge_file: WorldRows = WorldRows.open(WorldPack.twin_of(edge_folder.path_join(BakedEdges.NAME)))
	if not table is Dictionary or edge_file == null:
		return "the made-up map's edge table cannot be read: " + edge_folder
	catalogue.bake_folder = edge_folder
	BakedEdges.install(catalogue, edge_file)
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + ways_key() + "\n" + _land_key(land_dir) + "\n" + edge_folder.get_file() + "\n" + ways_map).to_utf8_buffer())
	var folder: String = OS.get_user_data_dir().path_join(CACHE).path_join("ways-" + hashing.finish().hex_encode())
	var path: String = folder.path_join(WayRecords.NAME)
	if not FileAccess.file_exists(WorldPack.twin_of(path)):
		var making: String = folder + "-%d" % OS.get_process_id()
		DirAccess.make_dir_recursive_absolute(making)
		for name: String in DirAccess.get_files_at(edge_folder):
			DirAccess.copy_absolute(edge_folder.path_join(name), making.path_join(name))
		var wrote: String = _write_ways(catalogue, ways_map, making)
		if not wrote.is_empty():
			return wrote
		_settle(making, folder)
	WorldPack.forget()
	catalogue.bake_folder = folder
	BakedEdges.install(catalogue, edge_file)
	WayRecords.forget(catalogue)
	if catalogue.has_meta(WayRecords.OURS):
		catalogue.remove_meta(WayRecords.OURS)
	return ""


static func _write_ways(catalogue: MapCatalogue, ways_map: String, folder: String) -> String:
	var input: String = folder.path_join("ways_map-%d.json" % OS.get_process_id())
	var file := FileAccess.open(input, FileAccess.WRITE)
	file.store_string(ways_map)
	file.close()
	var arguments: Array[String] = ["--in=" + ProjectSettings.globalize_path(input),
		"--ways=" + ProjectSettings.globalize_path(folder)]
	var land_dir: String = _fine_land(catalogue)
	if not land_dir.is_empty():
		arguments.append("--land=" + land_dir)
	_python(ROOMS_STEP, arguments)
	DirAccess.remove_absolute(input)
	WorldPack.forget()
	return ""


static func _ways_map(_catalogue: MapCatalogue, edges: Dictionary) -> String:
	return JSON.stringify(edges, "", true, true)


static func _edge_folder(given: String, land_dir: String = "") -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + _land_key(land_dir) + "\n" + given).to_utf8_buffer())
	var folder: String = OS.get_user_data_dir().path_join(CACHE).path_join("edges-" + hashing.finish().hex_encode())
	if not FileAccess.file_exists(WorldPack.twin_of(folder.path_join(BakedEdges.NAME))):
		var making: String = folder + "-%d" % OS.get_process_id()
		_write_edges(given, making, land_dir)
		_settle(making, folder)
	WorldPack.forget()
	return folder


static func _settle(making: String, folder: String) -> void:
	if DirAccess.rename_absolute(making, folder) != OK:
		for name: String in DirAccess.get_files_at(making):
			DirAccess.remove_absolute(making.path_join(name))
		DirAccess.remove_absolute(making)


static func _edges_refused(catalogue: MapCatalogue) -> String:
	if catalogue.layout == null:
		return "the made-up map has no layout to bake its edges on"
	var named: Array = catalogue.rooms.keys().filter(func(id: Variant) -> bool: return not str(id).is_valid_int())
	if not named.is_empty():
		return "the edge step reads MMapper's integer room ids, not %s" % str(named.slice(0, 5))
	return ""


static func _edge_doc(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var bake_overlay: MapOverlay = baking(overlay if overlay != null else MapOverlay.new())
	catalogue.layout.build_incoming()
	var refused: Array[String] = []
	var state: Dictionary = BakedLayout.state_of(catalogue, refused)
	if not refused.is_empty():
		assert(false, BakedLayout.refused_state(refused))
	var doc: Dictionary = _map_of(catalogue, bake_overlay).merged({"layout_state": state})
	var sampled: Dictionary = _sampled_land(catalogue.layout)
	if not sampled.is_empty():
		doc["land"] = sampled
	return doc


static func _write_edges(given: String, folder: String, land_dir: String = "") -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	var input: String = folder.path_join("edge_map.json")
	var file := FileAccess.open(input, FileAccess.WRITE)
	file.store_string(given)
	file.close()
	var arguments: Array[String] = ["--in=" + ProjectSettings.globalize_path(input), "--edges=" + ProjectSettings.globalize_path(folder)]
	if not land_dir.is_empty():
		arguments.append("--land=" + land_dir)
	_python(ROOMS_STEP, arguments)
	DirAccess.remove_absolute(input)


static func code_key() -> String:
	var files: Array[String] = []
	for root: String in STEP_CODE:
		_gather(root, ".py", files)
	for path: String in STEP_DATA:
		if DirAccess.dir_exists_absolute(path):
			_gather(path, "", files)
		else:
			files.append(path)
	return _key_of(files)


static func ways_key() -> String:
	var files: Array[String] = []
	for root: String in WAYS_CODE:
		_gather(root, ".gd", files)
	return _key_of(files)


static func _key_of(files: Array[String]) -> String:
	files.sort()
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	for path: String in files:
		hashing.update(("%s %s\n" % [path, FileAccess.get_sha256(path)]).to_utf8_buffer())
	return hashing.finish().hex_encode()


static func _gather(folder: String, suffix: String, into: Array[String]) -> void:
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(suffix):
			into.append(folder.path_join(name))
	for name: String in DirAccess.get_directories_at(folder):
		if not name.begins_with(".") and name != "__pycache__":
			_gather(folder.path_join(name), suffix, into)


static func within(folder: String, body: Callable) -> Variant:
	var held: String = OS.get_environment(BakeFolder.WORLD_FINE_ENV)
	var was_set: bool = OS.has_environment(BakeFolder.WORLD_FINE_ENV)
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, folder)
	var result: Variant = await body.call()
	if was_set:
		OS.set_environment(BakeFolder.WORLD_FINE_ENV, held)
	else:
		OS.unset_environment(BakeFolder.WORLD_FINE_ENV)
	return result
