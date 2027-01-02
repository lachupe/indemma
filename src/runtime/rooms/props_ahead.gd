class_name PropsAhead
extends RefCounted

var used_manifest: bool = false
var _events: Array[Array] = []
var _next_room: int = 0
var _room_count: int = 0
var _instances_by_name: Dictionary[String, int] = {}
var baked_rooms: int = 0
var live_rooms: int = 0
var demand_usec: int = 0
var prefab_usec: int = 0
var model_usec: int = 0
var house_usec: int = 0
var _wanted: Dictionary[String, Array] = {}
var _to_make: Array = []
var instances: int = 0
var _counts_by_kind: Dictionary[String, LookCounts] = {}
var _models: Dictionary[String, bool] = {}
var _arched: Dictionary[String, bool] = {}
var _to_model: PackedStringArray = []
var _houses: Dictionary[String, Callable] = {}
var _to_house: Array[Callable] = []
var models_made: int = 0
var _catalogue: WeakRef = null
var _overlay: MapOverlay = null
var _staged_prefabs: Array[PropPrefabs.StagedPrefab] = []
var _staged_keys: Dictionary[String, bool] = {}
var _merge_parts: Array[PropPrefabs.StagedPart] = []
var _tops_meshes: Array[Mesh] = []
var _tops_surfaces: Array[Array] = []
var _tops_seen: Dictionary[int, bool] = {}
var _tops_results: Array[PackedFloat32Array] = []
var _merge_task: int = -1
var _tops_task: int = -1
var _workers_started: bool = false
var _commit_index: int = 0

func plan(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	_room_count = catalogue.room_table.size()
	_catalogue = weakref(catalogue)
	_overlay = overlay

func planning() -> bool:
	return _next_room < _room_count or not _to_make.is_empty() or not _to_model.is_empty() or not _to_house.is_empty() \
		or _merge_task >= 0 or _tops_task >= 0 or _commit_index < _staged_prefabs.size() or not _tops_meshes.is_empty()

func end_workers() -> void:
	if _merge_task >= 0:
		FanOut.wait(_merge_task)
		_merge_task = -1
	if _tops_task >= 0:
		FanOut.wait(_tops_task)
		_tops_task = -1

func collect_some(until: int, fill: RoomFill = null) -> bool:
	var began: int = Time.get_ticks_usec()
	var held: Object = _catalogue.get_ref() if _catalogue != null else null
	var catalogue: MapCatalogue = held as MapCatalogue
	if catalogue == null or _overlay == null:
		_next_room = _room_count
		return true
	var baked: bool = fill != null and RoomTiles.matching_looks(catalogue, _overlay, fill.store)
	if baked and _next_room == 0 and _room_count > 0:
		_use_manifest(catalogue, fill.store.prop_preload)
		if _room_count == 0:
			gather()
	while _next_room < _room_count:
		if used_manifest:
			var event: Array = _events[_next_room]
			var key: String = event[0]
			if event.size() == 1:
				_collect_room(catalogue, key, fill, baked)
			else:
				_want_name(catalogue, "", key)
				instances += (int(event[1]) - 1) * int(_instances_by_name.get(key, 0))
		else:
			_collect_room(catalogue, catalogue.room_table.id_at(_next_room), fill, baked)
		_next_room += 1
		if _next_room == _room_count:
			gather()
			_instances_by_name.clear()
		if until >= 0 and Time.get_ticks_usec() >= until:
			demand_usec += Time.get_ticks_usec() - began
			return false
	demand_usec += Time.get_ticks_usec() - began
	return true

func _use_manifest(catalogue: MapCatalogue, manifest: Dictionary) -> void:
	if catalogue.layout == null or not manifest.get("events") is Array:
		return
	if manifest.get("order") != FloorNumbers.digest_of_bytes(catalogue.room_table.order_bytes()):
		return
	var events: Array = manifest["events"]
	var contextual: Dictionary[String, bool] = {}
	for item: Variant in events:
		if not item is Array:
			return
		var event: Array = item
		if event.size() not in [1, 2] or not event[0] is String:
			return
		var key: String = event[0]
		if event.size() == 1:
			if contextual.has(key) or not catalogue.room_table.has(key):
				return
			contextual[key] = true
		elif not event[1] is int or int(event[1]) < 1 or PropNames.kind_of(key) in PropNames.BRIDGE_KINDS:
			return
	for id: String in catalogue.layout.doors.portals_from:
		if not contextual.has(id) and catalogue.room_table.has(id):
			return
	used_manifest = true
	_events.assign(events)
	baked_rooms = _room_count - contextual.size()
	_room_count = events.size()

func _collect_room(catalogue: MapCatalogue, id: String, fill: RoomFill, baked: bool) -> void:
	var demand: Variant = _demand_of(catalogue, id, fill, baked)
	if demand is PackedStringArray:
		baked_rooms += 1
	else:
		live_rooms += 1
		demand = RoomTileKeys.prop_demand(_overlay.room_items(catalogue, id, false))
	var names: PackedStringArray = demand
	for name: String in names:
		_want_name(catalogue, id, name)

func _demand_of(catalogue: MapCatalogue, id: String, fill: RoomFill, baked: bool) -> Variant:
	if fill == null or fill.store == null or (catalogue.layout != null and not catalogue.layout.portals_from(id).is_empty()):
		return null
	var row: int = fill.store.room_row(id)
	if row < 0:
		return null
	var geometry: Dictionary = TypedRead.dict(fill.tile_of_room(row), TileStore.GEOMETRY)
	var slots: Array = TypedRead.arr(TypedRead.dict(geometry, &"records"), fill.store.room_index(row))
	if slots.size() <= RoomTileKeys.DEMAND_SLOT:
		return null
	if not baked and fill.store.room_overlay(row) != RoomTileKeys.overlay_digest(catalogue, _overlay, id):
		return null
	return slots[RoomTileKeys.DEMAND_SLOT]

func prepare_some(until: int, fill: RoomFill = null) -> bool:
	if _next_room < _room_count and not collect_some(until, fill):
		return false
	var began: int = Time.get_ticks_usec()
	var prefabs: PropPrefabs = PropPrefabs.held()
	prefabs.preparing = true
	while not _to_make.is_empty():
		var wanted: Array = _to_make.pop_back()
		var view := RoomObjectView.new()
		var variety: int = wanted[2]
		view.variety = variety
		MapProps.hand_model(view, str(wanted[0]), str(wanted[3]))
		var base: String = "%s|%s" % [wanted[0], wanted[1]]
		view.read = 0
		view.build(str(wanted[0]), str(wanted[1]))
		var key: String = prefabs.record_reads(base, view)
		if not prefabs.has_key(key) and not _staged_keys.has(key):
			var staged: PropPrefabs.StagedPrefab = prefabs.stage_fold(key, view)
			_staged_keys[key] = true
			_staged_prefabs.append(staged)
			for sp: PropPrefabs.StagedPart in staged.staged_parts:
				_merge_parts.append(sp)
			if view.model != null:
				_queue_tops(view.model)
			_queue_view_tops(view)
		view.free()
		if variety == 0 and prefabs.reads_variety(base):
			for other: int in range(PropPrefabs.VARIETIES - 1, 0, -1):
				_to_make.append([wanted[0], wanted[1], other, wanted[3]])
		if until >= 0 and Time.get_ticks_usec() >= until:
			prefabs.preparing = false
			prefab_usec += Time.get_ticks_usec() - began
			return false
	prefab_usec += Time.get_ticks_usec() - began
	began = Time.get_ticks_usec()
	while not _to_model.is_empty():
		var model: String = _to_model[_to_model.size() - 1]
		_to_model.resize(_to_model.size() - 1)
		var mesh: Mesh = NatureMeshes.mesh(model)
		if mesh != null:
			models_made += 1
			_queue_tops(mesh)
			if _arched.has(model):
				BridgeModel.road_profile(mesh)
		if until >= 0 and Time.get_ticks_usec() >= until:
			prefabs.preparing = false
			model_usec += Time.get_ticks_usec() - began
			return false
	model_usec += Time.get_ticks_usec() - began
	began = Time.get_ticks_usec()
	while not _to_house.is_empty():
		var house: Callable = _to_house.pop_back()
		var raw: Variant = house.call()
		if raw is Array:
			var items: Array = raw
			for item: Variant in items:
				if item is Mesh:
					var mesh: Mesh = item
					_queue_tops(mesh)
		if until >= 0 and Time.get_ticks_usec() >= until:
			prefabs.preparing = false
			house_usec += Time.get_ticks_usec() - began
			return false
	house_usec += Time.get_ticks_usec() - began
	if not _workers_started:
		_workers_started = true
		if not _merge_parts.is_empty():
			_merge_task = Workers.start_fan_out(_run_merge, _merge_parts.size(), "PropsAhead.merge")
		if not _tops_meshes.is_empty():
			_tops_results.resize(_tops_meshes.size())
			_tops_task = Workers.start_fan_out(_run_tops, _tops_meshes.size(), "PropsAhead.tops")
	if until >= 0 and (not FanOut.finished(_merge_task) or not FanOut.finished(_tops_task)):
		prefabs.preparing = false
		return false
	end_workers()
	began = Time.get_ticks_usec()
	while _commit_index < _staged_prefabs.size():
		prefabs.commit_staged(_staged_prefabs[_commit_index], FloorClear.apply_tops)
		_staged_prefabs[_commit_index] = null
		_commit_index += 1
		if until >= 0 and Time.get_ticks_usec() >= until:
			prefabs.preparing = false
			prefab_usec += Time.get_ticks_usec() - began
			return false
	prefab_usec += Time.get_ticks_usec() - began
	began = Time.get_ticks_usec()
	for i: int in _tops_meshes.size():
		FloorClear.apply_tops(_tops_meshes[i], _tops_results[i])
	model_usec += Time.get_ticks_usec() - began
	_staged_prefabs.clear()
	_staged_keys.clear()
	_merge_parts.clear()
	_tops_meshes.clear()
	_tops_surfaces.clear()
	_tops_seen.clear()
	_tops_results.clear()
	_commit_index = 0
	_workers_started = false
	prefabs.preparing = false
	_overlay = null
	return true

func _queue_view_tops(view: Node3D) -> void:
	for drawn: MeshInstance3D in FloorClear.drawn_under(view):
		_queue_tops(drawn.mesh)

func _queue_tops(mesh: Mesh) -> void:
	if mesh == null or mesh.has_meta(FloorClear.META):
		return
	var id: int = mesh.get_instance_id()
	if not _tops_seen.has(id):
		_tops_seen[id] = true
		_tops_meshes.append(mesh)
		_tops_surfaces.append(GpuReadback.surface_triangles(mesh))

func _run_merge(index: int) -> void:
	var sp: PropPrefabs.StagedPart = _merge_parts[index]
	sp.built = PropPrefabs.merged_arrays(sp.entries)
	sp.tops = FloorClear.tops_of_arrays(sp.built)
	sp.entries = []

func _run_tops(index: int) -> void:
	_tops_results[index] = FloorClear.tops_of_surfaces(_tops_surfaces[index])
	_tops_surfaces[index] = []

func wanted() -> int:
	return _wanted.size()

func gather() -> void:
	_counts_by_kind.clear()
	for look: String in SignKit.warning_looks():
		_wanted["warning|" + look] = ["warning", look, 0, ""]
	for key: String in _wanted:
		_to_make.append(_wanted[key])
	_to_make.reverse()
	_to_model = PackedStringArray(_models.keys())
	_to_house = _houses.values()

class LookCounts:
	var pieces: Dictionary[String, int] = {}

func want(kind: String, spec: Dictionary, looks: Array[String]) -> void:
	var by_look: LookCounts = _counts_by_kind.get(kind)
	if by_look == null:
		by_look = LookCounts.new()
		_counts_by_kind[kind] = by_look
		_name_models(spec)
		if kind == TreeWords.KIND:
			_name_models(NamedTrees.pieces_wanted())
		for look: String in TypedRead.dict_of(spec.get("appearances", {})):
			if not look in looks:
				looks.append(look)
	for look: String in looks:
		if not by_look.pieces.has(look):
			by_look.pieces[look] = _queue_look(spec, look)
		if look == looks[0]:
			instances += by_look.pieces[look]

func _queue_look(spec: Dictionary, look: String) -> int:
	var models: Dictionary[String, String] = procedural_models(spec, look)
	for made: String in models:
		var key: String = "%s|%s" % [made, look]
		if not _wanted.has(key):
			_wanted[key] = [made, look, 0, models[made]]
	return models.size()

func _want_name(catalogue: MapCatalogue, id: String, name: String) -> void:
	if _instances_by_name.has(name):
		instances += _instances_by_name[name]
		return
	var kind: String = PropNames.kind_of(name)
	var spec: Dictionary = PropNames.kind_row(kind)
	if spec.is_empty():
		return
	var looks: Array[String] = [PropNames.appearance_of(name)]
	if kind in PropLooks.BRIDGE_KINDS:
		looks[0] = _bridge_look(catalogue, id, kind, looks[0])
		want(kind, spec, looks)
		return
	var before: int = instances
	want(kind, spec, looks)
	_instances_by_name[name] = instances - before

func _bridge_look(catalogue: MapCatalogue, id: String, kind: String, said: String) -> String:
	var look: String = PropLooks.bridge_look(catalogue, id, OverlayKeys.stable_key(catalogue, id), kind, said, {})
	var model: String = BridgeModel.piece_of(look)
	if look == "rope":
		model = RopeBridgeModel.PIECE
	if not model.is_empty() and NatureKit.has(model):
		_models[model] = true
		if bool(PropLooks.bridge_fit(OverlayKeys.stable_key(catalogue, id)).get(BridgeModel.FIT_ARCH, false)):
			_arched[model] = true
	return look

func _name_models(value: Variant) -> void:
	if value is Dictionary:
		var found: Dictionary = value
		for key: Variant in found:
			if str(key) == "piece" and found[key] is String and NatureKit.has(str(found[key])):
				_models[str(found[key])] = true
			elif str(key) == "town" and found[key] is String:
				_houses["town|" + str(found[key])] = _ready_town.bind(str(found[key]))
			elif str(key) == "smial" and found[key] is String:
				_houses["smial|" + str(found[key])] = _ready_smial.bind(str(found[key]))
			elif str(key) == "mound" and found[key] is String:
				_houses["mound|" + str(found[key])] = _ready_mound.bind(str(found[key]))
			elif str(key) == "any" and found[key] is Array:
				for model: Variant in TypedRead.arr_of(found[key]):
					var named: String = PropLooks.model_name(model)
					if NatureKit.has(named):
						_models[named] = true
			else:
				_name_models(found[key])
	elif value is Array:
		for each: Variant in TypedRead.arr_of(value):
			_name_models(each)

static func _ready_town(piece: String) -> Array[Mesh]:
	var out: Array[Mesh] = []
	var mesh: Mesh = TownKit.mesh(piece)
	if mesh != null:
		out.append(mesh)
	return out

static func _ready_smial(model: String) -> Array[Mesh]:
	var out: Array[Mesh] = []
	for part: Array in SmialModel.parts(model):
		if part[0] is Mesh:
			var mesh: Mesh = part[0]
			out.append(mesh)
	return out

static func _ready_mound(style: String) -> Array[Mesh]:
	var out: Array[Mesh] = []
	for part: Array in MoundModel.drawn_of(style, MoundModel.build(style)):
		if part[0] is Mesh:
			var mesh: Mesh = part[0]
			out.append(mesh)
	return out

static func procedural_of(spec: Dictionary, appearance: String) -> Array[String]:
	return procedural_models(spec, appearance).keys()

static func procedural_models(spec: Dictionary, appearance: String) -> Dictionary[String, String]:
	var swaps: Dictionary = TypedRead.dict_of(TypedRead.dict_of(spec.get("appearances", {})).get(appearance, {}))
	var pieces: Array = TypedRead.arr_of(spec.get("pieces", []))
	if swaps.get("pieces") is Array:
		pieces = TypedRead.arr_of(swaps["pieces"])
		swaps = {}
	if swaps.get("add") is Array:
		pieces = pieces + TypedRead.arr_of(swaps["add"])
	var found: Dictionary[String, String] = {}
	if swaps.has("piece"):
		return found
	for entry: Variant in pieces:
		if not entry is Dictionary:
			continue
		var piece: Dictionary = MapProps.swapped_piece(TypedRead.dict_of(entry), swaps)
		if piece.has("procedural") and not found.has(str(piece["procedural"])):
			found[str(piece["procedural"])] = str(piece.get("model", ""))
	return found

func said() -> String:
	if not PropPrefabs.on():
		return ""
	var prefabs: PropPrefabs = PropPrefabs.held()
	return "; %d prop prefabs, %d parts, %.1f MB (%d made late), %d prop models, %d prop tops (%d made late)" % [prefabs.size(), prefabs.parts_made,
		prefabs.bytes / 1048576.0, prefabs.made_late, models_made, prefabs.tops_made, prefabs.tops_late]

func counts() -> Dictionary:
	var found: Dictionary = PropPrefabs.held().counts()
	found.merge({"wanted": _wanted.size(), "instances": instances, "models": _models.size(), "models_made": models_made,
		"manifest_used": int(used_manifest), "manifest_events": _events.size(),
		"baked_rooms": baked_rooms, "live_rooms": live_rooms, "demand_usec": demand_usec, "prefab_usec": prefab_usec, "model_usec": model_usec, "house_usec": house_usec})
	return found
