class_name GemReady
extends RefCounted

const WORK: StringName = &"gem_ready_work"
const MESH: int = -1

static func step(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	if not view.has_meta(WORK):
		view.set_meta(WORK, work_of(view.id, catalogue))
	var work: Array = view.get_meta(WORK)
	if work.is_empty():
		view.remove_meta(WORK)
		return true
	var unit: Array = work.pop_back()
	var piece: String = unit[0]
	var surface: int = unit[1]
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if surface != MESH:
		Palette.mean_colour(mesh, surface)
	elif mesh != null and unit[2]:
		for each: int in range(mesh.get_surface_count()):
			work.append([piece, each, false])
	return false

static func work_of(id: String, catalogue: MapCatalogue) -> Array:
	var layout: MapLayout = catalogue.layout if catalogue != null else null
	if layout == null or layout.ground == null or layout.ground.land.surface == null:
		return []
	var lifted: Dictionary[String, bool] = {}
	for floor_row: Variant in layout.ground.land.surface.floor_gems_of(id):
		_add(lifted, GemStand.piece_of(floor_row as Dictionary), false)
	var row: Dictionary = layout.ground.land.surface.socket_of(id)
	if row.is_empty():
		var failed: Dictionary = layout.ground.land.surface.failed_socket_of(id)
		if not failed.is_empty() and GemStand.carrier(failed) == id:
			_add(lifted, GemStand.piece_of(failed), false)
	elif GemStand.pictured(row):
		_row_pieces(lifted, row, id)
	var work: Array = []
	for piece: String in lifted:
		work.append([piece, MESH, lifted[piece]])
	return work

static func _row_pieces(lifted: Dictionary[String, bool], row: Dictionary, id: String) -> void:
	var model: String = GemStand.piece_of(row)
	var dark: bool = TypedRead.flag(TypedRead.dict(NatureKit.entry_of(model), "gem"), "lift")
	for leaf: Variant in TypedRead.arr(row, "leaves"):
		if str((leaf as Dictionary).get("room", "")) != id:
			continue
		var own: String = str((leaf as Dictionary).get("piece", ""))
		_add(lifted, model if own.is_empty() else own, dark)
	if GemStand.carrier(row) != id or HouseKitCrown.gem_ids().has(TypedRead.text(row, "space")):
		return
	_add(lifted, model, dark)
	for part: Variant in TypedRead.arr(row, "parts") + TypedRead.arr(row, "plug"):
		_add(lifted, str((part as Dictionary)["piece"]), true)

static func _add(lifted: Dictionary[String, bool], piece: String, dark: bool) -> void:
	if not piece.is_empty():
		lifted[piece] = dark or lifted.get(piece, false)
