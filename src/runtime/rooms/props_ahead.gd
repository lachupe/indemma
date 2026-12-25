class_name PropsAhead
extends RefCounted

var _rooms: PackedStringArray = []
var _wanted: Dictionary[String, Array] = {}
var _to_make: Array = []
var instances: int = 0
var _kinds_seen: Dictionary[String, bool] = {}
var _models: Dictionary[String, bool] = {}
var _arched: Dictionary[String, bool] = {}
var _to_model: PackedStringArray = []
var _houses: Dictionary[String, Callable] = {}
var _to_house: Array[Callable] = []
var models_made: int = 0
var _catalogue: WeakRef = null
var _overlay: MapOverlay = null

func plan(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	_rooms = PackedStringArray(catalogue.room_table.ids())
	_rooms.reverse()
	_catalogue = weakref(catalogue)
	_overlay = overlay

func planning() -> bool:
	return not _rooms.is_empty() or not _to_make.is_empty() or not _to_model.is_empty() or not _to_house.is_empty()

func prepare_some(until: int) -> bool:
	var held: Object = _catalogue.get_ref() if _catalogue != null else null
	var catalogue: MapCatalogue = held as MapCatalogue
	while not _rooms.is_empty() and catalogue != null and _overlay != null:
		_want_room(catalogue, _rooms[_rooms.size() - 1])
		_rooms.resize(_rooms.size() - 1)
		if _rooms.is_empty():
			gather()
		if until >= 0 and Time.get_ticks_usec() >= until:
			return false
	_rooms.clear()
	var prefabs: PropPrefabs = PropPrefabs.held()
	prefabs.preparing = true
	while not _to_make.is_empty():
		var wanted: Array = _to_make.pop_back()
		var view := RoomObjectView.new()
		var variety: int = wanted[2]
		view.variety = variety
		MapProps.hand_model(view, str(wanted[0]), str(wanted[3]))
		var base: String = "%s|%s" % [wanted[0], wanted[1]]
		prefabs.shape(view, base, view.build.bind(str(wanted[0]), str(wanted[1])))
		FloorClear.make_ready(view)
		view.free()
		if variety == 0 and prefabs.reads_variety(base):
			for other: int in range(PropPrefabs.VARIETIES - 1, 0, -1):
				_to_make.append([wanted[0], wanted[1], other, wanted[3]])
		if until >= 0 and Time.get_ticks_usec() >= until:
			prefabs.preparing = false
			return false
	while not _to_model.is_empty():
		var model: String = _to_model[_to_model.size() - 1]
		_to_model.resize(_to_model.size() - 1)
		var mesh: Mesh = NatureMeshes.mesh(model)
		if mesh != null:
			models_made += 1
			FloorClear.tops(mesh)
			if _arched.has(model):
				BridgeModel.road_profile(mesh)
		if until >= 0 and Time.get_ticks_usec() >= until:
			prefabs.preparing = false
			return false
	while not _to_house.is_empty():
		var house: Callable = _to_house.pop_back()
		house.call()
		if until >= 0 and Time.get_ticks_usec() >= until:
			prefabs.preparing = false
			return false
	prefabs.preparing = false
	_overlay = null
	return true

func wanted() -> int:
	return _wanted.size()

func gather() -> void:
	for look: String in SignKit.warning_looks():
		_wanted["warning|" + look] = ["warning", look, 0, ""]
	for key: String in _wanted:
		_to_make.append(_wanted[key])
	_to_make.reverse()
	_to_model = PackedStringArray(_models.keys())
	_to_house = _houses.values()

func want(kind: String, spec: Dictionary, looks: Array[String]) -> void:
	if not _kinds_seen.has(kind):
		_kinds_seen[kind] = true
		_name_models(spec)
		if kind == TreeWords.KIND:
			_name_models(NamedTrees.pieces_wanted())
	for look: String in TypedRead.dict_of(spec.get("appearances", {})):
		if not look in looks:
			looks.append(look)
	for look: String in looks:
		for made: String in procedural_of(spec, look):
			instances += int(look == looks[0])
			var key: String = "%s|%s" % [made, look]
			if not _wanted.has(key):
				_wanted[key] = [made, look, 0, named_model(spec, made, look)]

func _want_room(catalogue: MapCatalogue, id: String) -> void:
	for item: Dictionary in _overlay.room_items(catalogue, id, false):
		var name: String = str(item.get("prop", ""))
		var spec: Dictionary = PropNames.kind_row(PropNames.kind_of(name))
		if spec.is_empty():
			continue
		var looks: Array[String] = [PropNames.appearance_of(name)]
		if PropNames.kind_of(name) in PropLooks.BRIDGE_KINDS:
			looks[0] = _bridge_look(catalogue, id, PropNames.kind_of(name), looks[0])
		want(PropNames.kind_of(name), spec, looks)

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

static func _ready_town(piece: String) -> void:
	FloorClear.tops(TownKit.mesh(piece))

static func _ready_smial(model: String) -> void:
	for part: Array in SmialModel.parts(model):
		FloorClear.tops(part[0])

static func named_model(spec: Dictionary, kind: String, look: String) -> String:
	return procedural_models(spec, look).get(kind, "")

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
	found.merge({"wanted": _wanted.size(), "instances": instances, "models": _models.size(), "models_made": models_made})
	return found
