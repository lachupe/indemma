class_name BakedFixture
extends RefCounted


static func folder_for(name: String) -> String:
	return OS.get_user_data_dir().path_join("baked-fixture-%s-%d" % [name, OS.get_process_id()])


static func bake(map_path: String, edited_overlay: String, folder: String, layers: Array[String] = []) -> String:
	var laid: LayoutPipeline.LayoutResult = BakeLoad.load(map_path, true, false, edited_overlay, false, layers)
	if not laid.error.is_empty():
		return laid.error
	DirAccess.make_dir_recursive_absolute(folder)
	var text: String = JSON.stringify(BakedLayout.state_of(laid.catalogue), "", true, true)
	if AtomicFile.write_text(BakedLayout.path_in(folder), text) != OK:
		return "Could not write " + BakedLayout.path_in(folder)
	var wrote: String = OverlayBake.write(laid.overlay, laid.catalogue, folder)
	if not wrote.is_empty():
		return wrote
	var rooms: BakedRooms = RoomFactFixture.bake(laid.catalogue, laid.overlay)
	var file := FileAccess.open_compressed(folder.path_join(BakedRooms.NAME), FileAccess.WRITE, FileAccess.COMPRESSION_GZIP)
	if file == null:
		return "Could not write " + folder.path_join(BakedRooms.NAME)
	file.store_string(JSON.stringify({"rooms": rooms.rooms}))
	file.close()
	return ""


static var _before: Array[String] = []


static func use(folder: String) -> void:
	_before.append(OS.get_environment(BakeFolder.WORLD_FINE_ENV))
	OS.set_environment(BakeFolder.WORLD_FINE_ENV, folder)


static func leave() -> void:
	var was: String = _before.pop_back() if not _before.is_empty() else ""
	if was.is_empty():
		OS.unset_environment(BakeFolder.WORLD_FINE_ENV)
	else:
		OS.set_environment(BakeFolder.WORLD_FINE_ENV, was)


static func forget(folder: String) -> void:
	leave()
	for name: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
