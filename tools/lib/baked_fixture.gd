class_name BakedFixture
extends RefCounted

const LAYOUT_ROOMS = preload("res://bake/steps/layout_rooms.gd")
const ROOMS_STEP: String = "import sys; sys.path.insert(0, sys.argv[1]); from bake.room_facts import fixture; sys.exit(fixture.main(sys.argv[2:]))"
const STEP_CODE: Array[String] = ["res://bake"]
const STEP_DATA: Array[String] = ["res://data/vocab", "res://data/props/rules.json", "res://data/world/bake.json", "res://data/world/rule_settings.json"]
const CACHE: String = "baked-fixture-cache"

static var _code_key: String = ""


static func folder_for(name: String) -> String:
	return OS.get_user_data_dir().path_join("baked-fixture-%s-%d" % [name, OS.get_process_id()])


static func bake(map_path: String, edited_overlay: String, folder: String, layers: Array[String] = []) -> String:
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, false, edited_overlay, false, layers)
	if not laid.error.is_empty():
		return laid.error
	DirAccess.make_dir_recursive_absolute(folder)
	var laid_out: String = BakedLayout.write(laid.catalogue, folder)
	if not laid_out.is_empty():
		return laid_out
	var wrote: String = OverlayBake.write(laid.overlay, laid.catalogue, folder)
	if not wrote.is_empty():
		return wrote
	var baked: BakedRooms = rooms(laid.catalogue, laid.overlay)
	var file := FileAccess.open_compressed(folder.path_join(BakedRooms.NAME), FileAccess.WRITE, FileAccess.COMPRESSION_GZIP)
	if file == null:
		return "Could not write " + folder.path_join(BakedRooms.NAME)
	file.store_string(JSON.stringify({"rooms": baked.rooms}))
	file.close()
	return ""


static func rooms(catalogue: MapCatalogue, overlay: MapOverlay = null) -> BakedRooms:
	if overlay == null:
		overlay = MapOverlay.new()
	var layout: Dictionary = {}
	var paths_drawn: bool = true
	if catalogue.layout != null:
		catalogue.layout.build_incoming()
		paths_drawn = catalogue.layout.paths_drawn
		for key: Variant in catalogue.rooms:
			layout[str(key)] = LAYOUT_ROOMS.room_of(catalogue, catalogue.layout, str(key))
	var trees: Array[String] = []
	for key: Variant in catalogue.rooms:
		if RoomFacts.up_a_tree(catalogue, overlay, str(key)):
			trees.append(str(key))
	var given: String = JSON.stringify({"rooms": catalogue.rooms, "overlay": overlay.data, "layout": layout, "paths_drawn": paths_drawn,
		"found": {"facts": {"aloft": trees}}})
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update((code_key() + "\n" + given).to_utf8_buffer())
	var folder: String = OS.get_user_data_dir().path_join(CACHE)
	var made: String = folder.path_join(hashing.finish().hex_encode() + ".json")
	if not FileAccess.file_exists(made):
		DirAccess.make_dir_recursive_absolute(folder)
		var input: String = made.get_basename() + "-%d.in.json" % OS.get_process_id()
		var output: String = made.get_basename() + "-%d.out.json" % OS.get_process_id()
		var file := FileAccess.open(input, FileAccess.WRITE)
		file.store_string(given)
		file.close()
		var printed: Array = []
		var code: int = OS.execute("python3", ["-c", ROOMS_STEP, ProjectSettings.globalize_path("res://"), "--in=" + input, "--out=" + output], printed, true)
		DirAccess.remove_absolute(input)
		assert(code == 0, "bake.room_facts.fixture failed: %s" % "".join(printed))
		DirAccess.rename_absolute(output, made)
	return BakedRooms.install(catalogue, JSON.parse_string(FileAccess.get_file_as_string(made)) as Dictionary)


static func code_key() -> String:
	if _code_key.is_empty():
		var files: Array[String] = []
		for root: String in STEP_CODE:
			_gather(root, ".py", files)
		for path: String in STEP_DATA:
			if DirAccess.dir_exists_absolute(path):
				_gather(path, "", files)
			else:
				files.append(path)
		files.sort()
		var hashing := HashingContext.new()
		hashing.start(HashingContext.HASH_SHA256)
		for path: String in files:
			hashing.update(("%s %s\n" % [path, FileAccess.get_sha256(path)]).to_utf8_buffer())
		_code_key = hashing.finish().hex_encode()
	return _code_key


static func _gather(folder: String, suffix: String, into: Array[String]) -> void:
	for name: String in DirAccess.get_files_at(folder):
		if name.ends_with(suffix):
			into.append(folder.path_join(name))
	for name: String in DirAccess.get_directories_at(folder):
		if not name.begins_with(".") and name != "__pycache__":
			_gather(folder.path_join(name), suffix, into)


static func use(folder: String) -> String:
	var held: String = OS.get_environment(BakeFolder.WORLD_FINE_ENV)
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, folder)
	return held


static func leave(held: String) -> void:
	if held.is_empty():
		OS.unset_environment(BakeFolder.WORLD_FINE_ENV)
	else:
		OS.set_environment(BakeFolder.WORLD_FINE_ENV, held)


static func forget(folder: String, held: String) -> void:
	leave(held)
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
