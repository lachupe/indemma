class_name OverlayCompiled
extends RefCounted
const LapSpy_overlay_compiled = preload("res://tools/lap_spy.gd")


const FILE: String = BakeFolder.OVERLAY
const VERSION: int = 4


static func path_in(folder: String) -> String:
	LapSpy_overlay_compiled.lap("overlay_compiled:10")
	return folder.path_join(FILE)


static func read(folder: String) -> Dictionary:
	LapSpy_overlay_compiled.lap("overlay_compiled:14")
	var path: String = path_in(folder)
	LapSpy_overlay_compiled.lap("overlay_compiled:15")
	if not FileAccess.file_exists(path):
		LapSpy_overlay_compiled.lap("overlay_compiled:16")
		return {}
	LapSpy_overlay_compiled.lap("overlay_compiled:17")
	var file: CompressedFile = CompressedFile.read(path)
	LapSpy_overlay_compiled.lap("overlay_compiled:18")
	if not file.error.is_empty() or not file.value is Dictionary:
		LapSpy_overlay_compiled.lap("overlay_compiled:19")
		push_error("OverlayCompiled: %s %s" % [path, file.error if not file.error.is_empty() else "holds no overlay"])
		LapSpy_overlay_compiled.lap("overlay_compiled:20")
		return {}
	LapSpy_overlay_compiled.lap("overlay_compiled:21")
	return file.value


static func malformed(state: Dictionary) -> String:
	LapSpy_overlay_compiled.lap("overlay_compiled:25")
	if state.is_empty():
		LapSpy_overlay_compiled.lap("overlay_compiled:26")
		return "no baked overlay (%s): run the bake" % FILE
	LapSpy_overlay_compiled.lap("overlay_compiled:27")
	if int(state.get("version", -1)) != VERSION:
		LapSpy_overlay_compiled.lap("overlay_compiled:28")
		return "the baked overlay (%s) is version %s, the game reads %d: run the bake" % [FILE, state.get("version"), VERSION]
	LapSpy_overlay_compiled.lap("overlay_compiled:29")
	var ids: Variant = state.get("room_ids")
	LapSpy_overlay_compiled.lap("overlay_compiled:30")
	if not ids is Array or (ids as Array).is_empty():
		LapSpy_overlay_compiled.lap("overlay_compiled:31")
		return "the baked overlay (%s) names no rooms: run the bake" % FILE
	LapSpy_overlay_compiled.lap("overlay_compiled:32")
	return ""


static func made_for(catalogue: MapCatalogue, state: Dictionary) -> bool:
	LapSpy_overlay_compiled.lap("overlay_compiled:36")
	var ids: Array = state.get("room_ids", [])
	LapSpy_overlay_compiled.lap("overlay_compiled:37")
	return not ids.is_empty() and _known(catalogue, ids) * 2 > ids.size()


static func _known(catalogue: MapCatalogue, ids: Array) -> int:
	LapSpy_overlay_compiled.lap("overlay_compiled:41")
	return ids.filter(func(id: Variant) -> bool: return catalogue.room_table.has(str(id))).size()


static func fill(overlay: MapOverlay, catalogue: MapCatalogue, state: Dictionary) -> String:
	LapSpy_overlay_compiled.lap("overlay_compiled:45")
	var bad: String = malformed(state)
	LapSpy_overlay_compiled.lap("overlay_compiled:46")
	if not bad.is_empty():
		LapSpy_overlay_compiled.lap("overlay_compiled:47")
		return bad
	LapSpy_overlay_compiled.lap("overlay_compiled:48")
	if not made_for(catalogue, state):
		LapSpy_overlay_compiled.lap("overlay_compiled:49")
		var ids: Array = state.get("room_ids", [])
		LapSpy_overlay_compiled.lap("overlay_compiled:50")
		return "the baked overlay (%s) was not made for this map (%d of its %d rooms here): run the bake" % [FILE, _known(catalogue, ids), ids.size()]
	LapSpy_overlay_compiled.lap("overlay_compiled:51")
	overlay.data = state.get("data", OverlaySchema.empty())
	LapSpy_overlay_compiled.lap("overlay_compiled:52")
	overlay.base = overlay.data.duplicate(true)
	LapSpy_overlay_compiled.lap("overlay_compiled:53")
	overlay.sources.assign(state.get("sources", []))
	LapSpy_overlay_compiled.lap("overlay_compiled:54")
	overlay.found = state.get("found", {})
	LapSpy_overlay_compiled.lap("overlay_compiled:55")
	overlay.unplaced = state.get("unplaced", {})
	LapSpy_overlay_compiled.lap("overlay_compiled:56")
	overlay.warnings.assign(state.get("warnings", []))
	LapSpy_overlay_compiled.lap("overlay_compiled:57")
	overlay.provenance_index = state.get("provenance_index", {})
	LapSpy_overlay_compiled.lap("overlay_compiled:58")
	overlay.provenance_paths.assign(state.get("provenance_paths", []))
	LapSpy_overlay_compiled.lap("overlay_compiled:59")
	overlay.compiled = "baked"
	LapSpy_overlay_compiled.lap("overlay_compiled:60")
	overlay.bound_to = catalogue
	LapSpy_overlay_compiled.lap("overlay_compiled:61")
	overlay.forget_resolved()
	LapSpy_overlay_compiled.lap("overlay_compiled:62")
	return ""
