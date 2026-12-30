class_name BakedFixture
extends RefCounted

const ROOMS_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake.tools import room_facts_fixture; sys.exit(room_facts_fixture.main(sys.argv[2:]))"
const LAYOUT_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake.layout import transform_layout; sys.exit(transform_layout.main(sys.argv[2:]))"
const LAND_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake import land_fixture; sys.exit(land_fixture.main(sys.argv[2:]))"
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const FoundToolScript = preload("res://tools/found_gd/steps/found_tool.gd")
const LAND_MARGIN: int = 16


class SampledLand extends RefCounted:
	var reads: Callable = Callable()
	var land_cells: LandCellFacts = null
	var side_banks: WorldRows = null
	var land_folder: String = ""
	var banks: Dictionary = {}

	func height_at(x: int, y: int) -> float:
		return float(reads.call(x, y))
const TWIN_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake.shared import game_rows; sys.exit(game_rows.main(sys.argv[2:]))"
const STEP_CODE: Array[String] = ["res://bake"]
const STEP_SUFFIXES: Array[String] = [".py", ".c", ".cpp", ".json"]
const ROWS_CODE: Array[String] = ["res://bake/shared/game_rows.py", "res://bake/shared/game_defaults.py", "res://bake/shared/game_file.py", "res://bake/shared/godot_bytes.py", "res://bake/shared/godot_variant.py"]
const WAYS_CODE: Array[String] = ["res://bake", "res://tools/found_gd", "res://src"]
const STEP_DATA: Array[String] = ["res://data/vocab", "res://data/props", "res://data/world/bake.json", "res://data/world/rule_settings.json", "res://data/house_kit/plots"]
const CACHE: String = "baked-fixture-cache"
const LEFT_OUT: String = "left_out_houses.txt"


static func folder_for(name: String) -> String:
	return OS.get_user_data_dir().path_join("baked-fixture-%s-%d" % [name, OS.get_process_id()])


static func _layer_pair(path: String) -> Array[String]:
	return [path, path if path.begins_with("res://") else ProjectSettings.globalize_path(path)]


static func _is_found_layer(path: String) -> bool:
	if path == OverlaySchema.FOUND_LAYER:
		return true
	var parsed: Variant = JsonFile.read_quiet(path)
	return parsed is Dictionary and OverlaySchema.is_found(parsed as Dictionary)


static func _derive_found(map_path: String, edited_overlay: String, layers: Array[String], folder: String) -> Dictionary:
	var stack: Array[String] = layers.duplicate() if not layers.is_empty() else (
		OverlayMerge.stack(edited_overlay) if not edited_overlay.is_empty() else MapOverlay.shipped())
	var map := MapCatalogue.new()
	if not map.load_map(map_path):
		return {"error": map.error}
	var overlay := MapOverlay.new()
	if not OverlayMerge.load_files(overlay, stack, map, not edited_overlay.is_empty()):
		return {"error": overlay.error}
	var stamp: String = RulesHash.stamp(RuleSettings.of_map(map))
	var fp: String = SpaceRulesLoad.fingerprint_of(overlay.data)
	var found: Dictionary = overlay.found
	var top: Dictionary = found.get("found", {}) if found.get("found") is Dictionary else {}
	var made_with: String = str((top.get("layers", {}) as Dictionary).get("rule_inputs", "")) if top.get("layers") is Dictionary else ""
	var stored_ok: bool = str(FoundLayer.check(found, stamp).get("state", "")) == "fresh" and made_with == fp
	if stored_ok and found.get("spaces") is Dictionary and not (found["spaces"] as Dictionary).is_empty():
		var stored: SpaceRules = SpaceRulesLoad.from_found(found, map)
		stored_ok = not stored.entries.is_empty()
	if stored_ok:
		return {"layers": stack, "temp": ""}
	var rules: SpaceRules = SpaceRulesLoad.derive(map, overlay, false)
	var header: Dictionary = FoundLayer.header({"tool": 1, "rules": stamp, "layers": {"rule_inputs": fp}})
	var found_file: Dictionary = FoundLayer.empty(header)
	var spaces: Dictionary = found_file["spaces"]
	var tool := FoundToolScript.new()
	tool.catalogue = map
	var today: Dictionary = {}
	for id: StringName in rules.entries:
		today[str(id)] = tool.portable_id(str(id))
	for id: StringName in rules.entries:
		var space: Dictionary = tool.stored_space(rules.entries[id] as Dictionary, today)
		space.erase("family_read")
		spaces[today[str(id)]] = space
	var temp_path: String = folder.path_join("fixture-found-%d.json" % OS.get_process_id())
	var wrote: Error = FoundLayer.write(temp_path, found_file)
	if wrote != OK:
		return {"error": "Could not write %s (%s)" % [temp_path, error_string(wrote)]}
	var effective: Array[String] = []
	var replaced: bool = false
	for path: String in stack:
		if _is_found_layer(path):
			if not replaced:
				effective.append(temp_path)
				replaced = true
		else:
			effective.append(path)
	if not replaced:
		effective.push_front(temp_path)
	return {"layers": effective, "temp": temp_path}


static func bake(map_path: String, edited_overlay: String, folder: String, layers: Array[String] = [], land_dir: String = "") -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var derived: Dictionary = _derive_found(map_path, edited_overlay, layers, folder)
	if derived.has("error"):
		return str(derived["error"])
	var effective: Array[String] = []
	effective.assign(derived["layers"])
	var temp_found: String = str(derived["temp"])
	var arguments: Array[String] = [
		"--bake=" + ProjectSettings.globalize_path(folder),
		"--map=" + ProjectSettings.globalize_path(map_path),
	]
	for layer: String in effective:
		var pair: Array[String] = _layer_pair(layer)
		arguments.append("--layer=" + pair[0])
		arguments.append("--layer-file=" + pair[1])
	if not land_dir.is_empty():
		arguments.append("--land=" + ProjectSettings.globalize_path(land_dir))
	else:
		var default_land: String = BakeFolder.folder()
		if not default_land.is_empty():
			arguments.append("--default-land=" + ProjectSettings.globalize_path(default_land))
	if not BakeFolder.story_on():
		arguments.append("--no-story")
	var why: String = python(ROOMS_STEP, arguments)
	if not temp_found.is_empty():
		DirAccess.remove_absolute(temp_found)
	WorldPack.forget()
	if not why.is_empty():
		return "fixture bake failed: " + why
	_say_left_out(folder)
	return _write_wall_facts(map_path, folder)


static func _write_wall_facts(map_path: String, folder: String) -> String:
	var world: BakedWorld = BakedWorld.open(map_path, folder)
	if not world.error.is_empty():
		return "fixture bake failed: " + world.error
	world.catalogue.begin_with(UnfoundWays.new())
	var facts := WallFacts.new()
	facts.make(world.catalogue, world.overlay, PackedStringArray())
	WorldPack.forget()
	if not facts.left_out.is_empty():
		return "fixture bake failed: the wall facts cannot say %s" % facts.left_out
	var file := FileAccess.open(folder.path_join(BakeFolder.WALL_FACTS), FileAccess.WRITE)
	if file == null or not file.store_buffer(facts.bytes()):
		return "Could not write %s (%s)" % [folder.path_join(BakeFolder.WALL_FACTS), error_string(FileAccess.get_open_error())]
	file.close()
	return ""


static func world(map_path: String, layers: Array[String], edited_overlay: String = "") -> Dictionary:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(("%s\n%s\n%s\n%s\n%s\n%s\n%s" % [code_key(), ways_key(), land_key(BakeFolder.folder()), _stamp(map_path),
		edited_overlay, _stamp(edited_overlay), map_path]).to_utf8_buffer())
	for layer: String in layers:
		hashing.update(("\n%s %s" % [layer, _stamp(layer)]).to_utf8_buffer())
	var folder: String = OS.get_user_data_dir().path_join(CACHE).path_join("world-" + hashing.finish().hex_encode())
	var held: bool = whole_world(folder)
	var why: String = cached(folder, whole_world, func(making: String) -> String: return bake(map_path, edited_overlay, making, layers))
	if not why.is_empty():
		return {"error": why}
	if held:
		_say_left_out(folder)
	return {"folder": folder}


static func cached(folder: String, whole: Callable, make: Callable) -> String:
	if whole.call(folder):
		return ""
	var making: String = folder + "-%d" % OS.get_process_id()
	_remove_tree(making)
	DirAccess.make_dir_recursive_absolute(making)
	var why: String = make.call(making)
	WorldPack.forget()
	if why.is_empty():
		return settle(making, folder, whole)
	_remove_tree(making)
	return why


static func settle(making: String, folder: String, whole: Callable) -> String:
	if not whole.call(making):
		_remove_tree(making)
		return "the run made for %s left no finished output" % folder
	if DirAccess.rename_absolute(making, folder) == OK:
		return ""
	if whole.call(folder):
		_remove_tree(making)
		return ""
	var stale: String = folder + "-stale-%d" % OS.get_process_id()
	if DirAccess.rename_absolute(folder, stale) == OK:
		if not (whole.call(stale) and DirAccess.rename_absolute(stale, folder) == OK):
			_remove_tree(stale)
	DirAccess.rename_absolute(making, folder)
	_remove_tree(making)
	WorldPack.forget()
	return "" if whole.call(folder) else "the cache folder %s cannot be replaced" % folder


static func _say_left_out(folder: String) -> void:
	var path: String = folder.path_join(LEFT_OUT)
	if FileAccess.file_exists(path):
		print(FileAccess.get_file_as_string(path).strip_edges())


static func whole_world(folder: String) -> bool:
	return FileAccess.file_exists(OverlayCompiled.path_in(folder)) and FileAccess.file_exists(BakedLayout.path_in(folder)) \
		and WorldPack.exists(folder.path_join(BakedEdges.NAME)) and WayRecords.present(folder) \
		and FileAccess.file_exists(folder.path_join(BakeFolder.WALL_FACTS))


static func _remove_tree(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for name: String in DirAccess.get_directories_at(folder):
		_remove_tree(folder.path_join(name))
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)


static func _stamp(path: String) -> String:
	if path.is_empty():
		return ""
	if DirAccess.dir_exists_absolute(path):
		var files: Array[String] = []
		_gather(path, "", files)
		return _key_of(files)
	return FileAccess.get_sha256(path) if FileAccess.file_exists(path) else ""


static func _write_layout_state(catalogue: MapCatalogue, path: String) -> String:
	var refused: Array[String] = []
	var state: Dictionary = BakedLayout.state_of(catalogue, refused)
	if not refused.is_empty():
		return BakedLayout.refused_state(refused)
	var neighbours: Dictionary[String, Array] = {}
	for id: String in catalogue.room_table.ids():
		var lists: Array[Array] = []
		for side: int in range(4):
			lists.append(catalogue.layout.beside(id, side))
		neighbours[id] = lists
	state["layout"]["neighbours"] = neighbours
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
	why = python(LAYOUT_STEP, ["pack", ProjectSettings.globalize_path(emitted), ProjectSettings.globalize_path(BakedLayout.path_in(folder))])
	DirAccess.remove_absolute(emitted)
	WorldPack.forget()
	return why


static func overlay_file(overlay: MapOverlay, catalogue: MapCatalogue, folder: String) -> String:
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	var raw: Dictionary = {
		"room_ids": ids,
		"data": overlay.data,
		"sources": Array(overlay.sources),
		"found": overlay.found,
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
	var why: String = python(ROOMS_STEP, ["--in=" + ProjectSettings.globalize_path(input), "--overlay=" + ProjectSettings.globalize_path(folder)])
	DirAccess.remove_absolute(input)
	return why


static func twin(path: String) -> String:
	var why: String = python(TWIN_STEP, ["twin", ProjectSettings.globalize_path(path)])
	assert(why.is_empty(), why)
	WorldPack.forget()
	return WorldPack.twin_of(path)


static func python(step: String, arguments: Array[String]) -> String:
	var printed: Array = []
	var code: int = OS.execute("python3", ["-c", step, ProjectSettings.globalize_path("res://")] + arguments, printed, true)
	return "" if code == 0 else "%s failed (exit %d): %s" % [" ".join(arguments), code, "".join(printed).strip_edges()]


static func _keep(why: String, output: String, made: String) -> String:
	if why.is_empty():
		DirAccess.rename_absolute(output, made)
	else:
		DirAccess.remove_absolute(output)
	return why


static func layout(catalogue: MapCatalogue, overlay: MapOverlay = null) -> String:
	bake_input(catalogue)
	if overlay == null:
		overlay = MapOverlay.new()
	return _layout(catalogue, overlay)


static func _layout(catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	var bake_overlay: MapOverlay = baking(overlay)
	if catalogue.layout == null:
		return "the made-up map has no layout to bake"
	var doc: Dictionary = _edge_doc(catalogue, bake_overlay)
	var land_dir: String = _fine_land(catalogue)
	var missing: String = _fine_missing(catalogue, land_dir, doc)
	if not missing.is_empty():
		return missing
	rooms(catalogue, bake_overlay)
	doc = _edge_doc(catalogue, bake_overlay)
	var given: String = JSON.stringify(doc, "", true, true)
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + land_key(land_dir) + "\n" + given).to_utf8_buffer())
	var folder: String = OS.get_user_data_dir().path_join(CACHE).path_join("layout-" + hashing.finish().hex_encode())
	var unmade: String = cached(folder, func(at: String) -> bool: return FileAccess.file_exists(BakedLayout.path_in(at)),
		_write_layout.bind(given, land_dir))
	if not unmade.is_empty():
		return "the made-up map's layout is not baked: " + unmade
	catalogue.layout.ground = GroundHeight.new(catalogue.layout).hold(catalogue.layout.ground.land if catalogue.layout.ground != null else null)
	var why: String = BakedLayout.fill(catalogue, BakedLayout.open(folder))
	if not why.is_empty():
		return why
	overlay.looks = BakedRooms.looks(catalogue)
	return ""


static func _write_layout(folder: String, given: String, land_dir: String) -> String:
	var input: String = folder.path_join("layout_map.json")
	var file := FileAccess.open(input, FileAccess.WRITE)
	file.store_string(given)
	file.close()
	var arguments: Array[String] = ["--in=" + ProjectSettings.globalize_path(input), "--layout=" + ProjectSettings.globalize_path(folder)]
	if not land_dir.is_empty():
		arguments.append("--land=" + land_dir)
	var why: String = python(ROOMS_STEP, arguments)
	DirAccess.remove_absolute(input)
	return why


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
	var finished: Callable = func(at: String) -> bool: return FileAccess.file_exists(at.path_join(LandCellFacts.FILE))
	var make: Callable = func(making: String) -> String:
		var input: String = making.path_join("cells.json")
		var file := FileAccess.open(input, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		return python(LAND_STEP, [ProjectSettings.globalize_path(input), ProjectSettings.globalize_path(making)])
	var unmade: String = cached(folder, finished, make)
	assert(unmade.is_empty(), unmade)
	var spec: Dictionary = {"file": LandCellFacts.FILE, "width": box[1] - box[0] + 1, "height": box[3] - box[2] + 1}
	var read: Dictionary = LandCellFacts.read(folder, spec, {"west": box[0], "east": box[1], "south": box[2], "north": box[3]})
	assert(read["facts"] != null, str(read["reason"]))
	var held := SampledLand.new()
	held.reads = sampler
	held.land_cells = read["facts"]
	held.side_banks = rows_of(BakeFolder.SIDE_BANKS, {"schema": 1, LandRead.BANKS: banks})
	held.land_folder = folder
	held.banks = banks.duplicate(true)
	LandRead.take_land(layout, held.height_at)


static func land_box(layout: MapLayout) -> Array[int]:
	var low := Vector2i(0, 0)
	var high := Vector2i(0, 0)
	var first: bool = true
	for id: String in layout.room_table.ids():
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
	var why: String = _keep(python(TWIN_STEP, ["game", name, input, output]), output, made)
	DirAccess.remove_absolute(input)
	assert(why.is_empty(), why)


static func unbaked_folder() -> String:
	var files: Array[String] = []
	files.assign(ROWS_CODE)
	var folder: String = OS.get_user_data_dir().path_join(CACHE).path_join("unbaked-" + _key_of(files))
	_write_rows(BakedRooms.NAME, JSON.stringify({BakedRooms.TABLE: {}}), WorldPack.twin_of(folder.path_join(BakedRooms.NAME)))
	return folder


static func bake_input(catalogue: MapCatalogue) -> void:
	if catalogue.bake_folder.is_empty():
		catalogue.bake_folder = unbaked_folder()


static func room_rows(catalogue: MapCatalogue, rooms_table: Dictionary) -> BakedRooms:
	bake_input(catalogue)
	return BakedRooms.install(catalogue, rows_of(BakedRooms.NAME, {"rooms": rooms_table}))


static func edge_rows(catalogue: MapCatalogue, table: Dictionary) -> BakedEdges:
	bake_input(catalogue)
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
	bake_input(catalogue)
	var table: String = _table(catalogue, overlay)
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
	return ""


static func _fine_missing(catalogue: MapCatalogue, land_dir: String, doc: Dictionary) -> String:
	if catalogue.layout == null or catalogue.layout.ground == null or not catalogue.layout.ground.has_fine():
		return ""
	if land_dir.is_empty() and not doc.has("surface"):
		return "the layout claims fine land with neither bake_dir nor an attached fine surface"
	return ""


static func _image_doc(image: Image) -> Dictionary:
	if image == null or image.is_empty():
		return {}
	return {
		"width": image.get_width(),
		"height": image.get_height(),
		"data": Marshalls.raw_to_base64(image.get_data().compress(FileAccess.COMPRESSION_DEFLATE)),
	}


static func _surface_doc(layout: MapLayout) -> Dictionary:
	if layout == null or layout.ground == null or not layout.ground.has_fine():
		return {}
	var surface: Variant = layout.ground.land.surface
	if surface == null or not str(surface.bake_dir).is_empty() or surface.fine == null:
		return {}
	var out: Dictionary = {
		"west": int(surface.west),
		"east": int(surface.east),
		"south": int(surface.south),
		"north": int(surface.north),
		"width": int(surface.width),
		"height": int(surface.height),
		"texels": int(surface.texels),
		"fine": _image_doc(surface.fine),
		"room_heights": surface.room_heights,
		"space_heights": surface.space_heights,
		"room_fixed": surface.room_fixed,
		"plates": surface.plates,
		"sockets": surface.sockets,
		"massif_rooms": surface.massif_rooms,
		"water_levels": Array(surface.water_levels),
		"water_rooms": surface.water_rooms,
		"water_waded": surface.water_waded,
		"water_decks": surface.water_decks,
		"water_steps": surface.water_steps,
		"water_falls": surface.water_falls,
	}
	var coarse: Image = surface.baked if surface.baked != null else surface.heights
	if coarse != null:
		out["heights"] = _image_doc(coarse)
	if surface.cuts != null:
		out["cuts"] = _image_doc(surface.cuts)
	if not surface.owned.is_empty():
		out["owned"] = Marshalls.raw_to_base64(surface.owned.compress(FileAccess.COMPRESSION_DEFLATE))
		out["owned_source"] = str(surface.owned_source)
		out["owned_cells"] = int(surface.owned_cells)
	if not surface.water_chunks.is_empty():
		var chunks_out: Array = []
		for key: Variant in surface.water_chunks:
			var cell: Vector2i = key
			chunks_out.append([cell.x, cell.y, Array(surface.water_chunks[key])])
		out["water_chunks"] = chunks_out
	assert(surface.land_cells != null and surface.side_banks != null and not str(surface.side_banks.path).is_empty(),
		"a made-up surface needs its land cell facts and side banks, as a bake writes them: BakedFixture.whole_land(surface)")
	var lc: LandCellFacts = surface.land_cells
	out["land_cells"] = {
		"west": lc.west,
		"north": lc.north,
		"width": lc.width,
		"height": lc.height,
		"bits": Marshalls.raw_to_base64(lc.bits.compress(FileAccess.COMPRESSION_DEFLATE)),
	}
	out["side_banks_path"] = ProjectSettings.globalize_path(str(surface.side_banks.path))
	return out


static func whole_land(surface: WorldSurfaceScript) -> void:
	var bits := PackedByteArray()
	bits.resize(surface.width * surface.height)
	bits.fill(LandCellFacts.LAND)
	var cells := LandCellFacts.new()
	cells.west = surface.west
	cells.north = surface.north
	cells.width = surface.width
	cells.height = surface.height
	cells.bits = bits
	surface.land_cells = cells
	surface.side_banks = rows_of(BakeFolder.SIDE_BANKS, {"schema": 1, LandRead.BANKS: {}})


static func _land_key(land_dir: String) -> String:
	return land_key(land_dir)


static func land_key(land_dir: String) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(("dir=%s\nstory=%s\ncuts=%s\n" % [land_dir, str(BakeFolder.story_on()), str(BakeFolder.cuts_on())]).to_utf8_buffer())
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
	for name: String in WorldSurfaceScript.input_files(land_dir):
		seen[name] = land_dir.path_join(name)
	for name: String in [BakeFolder.WAYS, BakeFolder.PEOPLE, BakeFolder.FRONT_STAIRS, BakeFolder.CAVE_SHELL]:
		add_name.call(name)
	for name: String in DirAccess.get_files_at(land_dir):
		if name.ends_with(".json"):
			add_name.call(name)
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
	var out: Dictionary = {"box": box, "rows": rows}
	var holder: Variant = ground.land.sampler.get_object()
	if holder is SampledLand:
		var sampled: SampledLand = holder as SampledLand
		if not sampled.land_folder.is_empty():
			out["land_folder"] = ProjectSettings.globalize_path(sampled.land_folder)
		if not sampled.banks.is_empty():
			out["banks"] = sampled.banks
	return out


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
		var surface_doc: Dictionary = _surface_doc(catalogue.layout)
		if not surface_doc.is_empty():
			doc["surface"] = surface_doc
	var land_dir: String = _fine_land(catalogue)
	var missing: String = _fine_missing(catalogue, land_dir, doc)
	assert(missing.is_empty(), missing)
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
		var why: String = _keep(python(ROOMS_STEP, arguments), output, made)
		DirAccess.remove_absolute(input)
		assert(why.is_empty(), why)
	return made


static func _map_of(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var trees: Array[String] = []
	var people: Dictionary = {}
	for key: String in catalogue.room_table.ids():
		if RoomFacts.up_a_tree(catalogue, overlay, str(key)):
			trees.append(str(key))
		var folk: String = PlacePeople.of(catalogue, str(key))
		if not folk.is_empty():
			people[str(key)] = [folk, PlacePeople.by(catalogue, str(key))]
	return {"rooms": catalogue.room_table.records(), "overlay": overlay.data, "found": {"facts": {"aloft": trees}}, "people": people}


static func ways(catalogue: MapCatalogue, overlay: MapOverlay = null) -> String:
	bake_input(catalogue)
	return _ways(catalogue, overlay)


static func _ways(catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	var refused: String = _edges_refused(catalogue)
	if not refused.is_empty():
		return refused
	var bake_overlay: MapOverlay = baking(overlay if overlay != null else MapOverlay.new())
	var doc: Dictionary = _edge_doc(catalogue, bake_overlay)
	var land_dir: String = _fine_land(catalogue)
	var missing: String = _fine_missing(catalogue, land_dir, doc)
	if not missing.is_empty():
		return missing
	var given: String = JSON.stringify(doc, "", true, true)
	var edge_folder: String = _edge_folder(given, land_dir)
	var unmade: String = cached(edge_folder, func(at: String) -> bool: return FileAccess.file_exists(WorldPack.twin_of(at.path_join(BakedEdges.NAME))),
		_write_edges.bind(given, land_dir))
	if not unmade.is_empty():
		return "the made-up map's edges are not baked: " + unmade
	WorldPack.forget()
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
	var finished: Callable = func(at: String) -> bool: return FileAccess.file_exists(WorldPack.twin_of(at.path_join(WayRecords.NAME)))
	var make: Callable = func(making: String) -> String:
		for name: String in DirAccess.get_files_at(edge_folder):
			DirAccess.copy_absolute(edge_folder.path_join(name), making.path_join(name))
		return _write_ways(catalogue, ways_map, making)
	unmade = cached(folder, finished, make)
	if not unmade.is_empty():
		return "the made-up map's ways are not baked: " + unmade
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
	var why: String = python(ROOMS_STEP, arguments)
	DirAccess.remove_absolute(input)
	WorldPack.forget()
	return why


static func _ways_map(_catalogue: MapCatalogue, edges: Dictionary) -> String:
	return JSON.stringify(edges, "", true, true)


static func _edge_folder(given: String, land_dir: String) -> String:
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + _land_key(land_dir) + "\n" + given).to_utf8_buffer())
	return OS.get_user_data_dir().path_join(CACHE).path_join("edges-" + hashing.finish().hex_encode())


static func _edges_refused(catalogue: MapCatalogue) -> String:
	if catalogue.layout == null:
		return "the made-up map has no layout to bake its edges on"
	var named: Array = catalogue.room_table.ids().filter(func(id: Variant) -> bool: return not str(id).is_valid_int())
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
	var surface_doc: Dictionary = _surface_doc(catalogue.layout)
	if not surface_doc.is_empty():
		doc["surface"] = surface_doc
	return doc


static func _write_edges(folder: String, given: String, land_dir: String) -> String:
	var input: String = folder.path_join("edge_map.json")
	var file := FileAccess.open(input, FileAccess.WRITE)
	file.store_string(given)
	file.close()
	var arguments: Array[String] = ["--in=" + ProjectSettings.globalize_path(input), "--edges=" + ProjectSettings.globalize_path(folder)]
	if not land_dir.is_empty():
		arguments.append("--land=" + land_dir)
	var why: String = python(ROOMS_STEP, arguments)
	DirAccess.remove_absolute(input)
	return why


static func code_key() -> String:
	return _key_of(code_files())


static func code_files() -> Array[String]:
	var files: Array[String] = []
	for root: String in STEP_CODE:
		for suffix: String in STEP_SUFFIXES:
			_gather(root, suffix, files)
	for path: String in STEP_DATA:
		if DirAccess.dir_exists_absolute(path):
			_gather(path, "", files)
		else:
			files.append(path)
	return files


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
