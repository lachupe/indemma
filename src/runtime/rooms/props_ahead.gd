class_name PropsAhead
extends RefCounted
const LapSpy_props_ahead = preload("res://tools/lap_spy.gd")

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

func plan(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_props_ahead.lap("props_ahead:29")
	_room_count = catalogue.room_table.size()
	LapSpy_props_ahead.lap("props_ahead:30")
	_catalogue = weakref(catalogue)
	LapSpy_props_ahead.lap("props_ahead:31")
	_overlay = overlay

func planning() -> bool:
	LapSpy_props_ahead.lap("props_ahead:34")
	return _next_room < _room_count or not _to_make.is_empty() or not _to_model.is_empty() or not _to_house.is_empty()

func collect_some(until: int, fill: RoomFill = null) -> bool:
	LapSpy_props_ahead.lap("props_ahead:37")
	var began: int = Time.get_ticks_usec()
	LapSpy_props_ahead.lap("props_ahead:38")
	var held: Object = _catalogue.get_ref() if _catalogue != null else null
	LapSpy_props_ahead.lap("props_ahead:39")
	var catalogue: MapCatalogue = held as MapCatalogue
	LapSpy_props_ahead.lap("props_ahead:40")
	if catalogue == null or _overlay == null:
		LapSpy_props_ahead.lap("props_ahead:41")
		_next_room = _room_count
		LapSpy_props_ahead.lap("props_ahead:42")
		return true
	LapSpy_props_ahead.lap("props_ahead:43")
	var baked: bool = fill != null and RoomTiles.matching_looks(catalogue, _overlay, fill.store)
	LapSpy_props_ahead.lap("props_ahead:44")
	if baked and _next_room == 0 and _room_count > 0:
		LapSpy_props_ahead.lap("props_ahead:45")
		_use_manifest(catalogue, fill.store.prop_preload)
		LapSpy_props_ahead.lap("props_ahead:46")
		if _room_count == 0:
			LapSpy_props_ahead.lap("props_ahead:47")
			gather()
	LapSpy_props_ahead.lap("props_ahead:48")
	while _next_room < _room_count:
		LapSpy_props_ahead.lap("props_ahead:49")
		if used_manifest:
			LapSpy_props_ahead.lap("props_ahead:50")
			var event: Array = _events[_next_room]
			LapSpy_props_ahead.lap("props_ahead:51")
			var key: String = event[0]
			LapSpy_props_ahead.lap("props_ahead:52")
			if event.size() == 1:
				LapSpy_props_ahead.lap("props_ahead:53")
				_collect_room(catalogue, key, fill, baked)
			else:
				LapSpy_props_ahead.lap("props_ahead:55")
				_want_name(catalogue, "", key)
				LapSpy_props_ahead.lap("props_ahead:56")
				instances += (int(event[1]) - 1) * int(_instances_by_name.get(key, 0))
		else:
			LapSpy_props_ahead.lap("props_ahead:58")
			_collect_room(catalogue, catalogue.room_table.id_at(_next_room), fill, baked)
		LapSpy_props_ahead.lap("props_ahead:59")
		_next_room += 1
		LapSpy_props_ahead.lap("props_ahead:60")
		if _next_room == _room_count:
			LapSpy_props_ahead.lap("props_ahead:61")
			gather()
			LapSpy_props_ahead.lap("props_ahead:62")
			_instances_by_name.clear()
		LapSpy_props_ahead.lap("props_ahead:63")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_props_ahead.lap("props_ahead:64")
			demand_usec += Time.get_ticks_usec() - began
			LapSpy_props_ahead.lap("props_ahead:65")
			return false
	LapSpy_props_ahead.lap("props_ahead:66")
	demand_usec += Time.get_ticks_usec() - began
	LapSpy_props_ahead.lap("props_ahead:67")
	return true

func _use_manifest(catalogue: MapCatalogue, manifest: Dictionary) -> void:
	LapSpy_props_ahead.lap("props_ahead:70")
	if catalogue.layout == null or not manifest.get("events") is Array:
		LapSpy_props_ahead.lap("props_ahead:71")
		return
	LapSpy_props_ahead.lap("props_ahead:72")
	if manifest.get("order") != FloorNumbers.digest_of_bytes(catalogue.room_table.order_bytes()):
		LapSpy_props_ahead.lap("props_ahead:73")
		return
	LapSpy_props_ahead.lap("props_ahead:74")
	var events: Array = manifest["events"]
	LapSpy_props_ahead.lap("props_ahead:75")
	var contextual: Dictionary[String, bool] = {}
	LapSpy_props_ahead.lap("props_ahead:76")
	for item: Variant in events:
		LapSpy_props_ahead.lap("props_ahead:77")
		if not item is Array:
			LapSpy_props_ahead.lap("props_ahead:78")
			return
		LapSpy_props_ahead.lap("props_ahead:79")
		var event: Array = item
		LapSpy_props_ahead.lap("props_ahead:80")
		if event.size() not in [1, 2] or not event[0] is String:
			LapSpy_props_ahead.lap("props_ahead:81")
			return
		LapSpy_props_ahead.lap("props_ahead:82")
		var key: String = event[0]
		LapSpy_props_ahead.lap("props_ahead:83")
		if event.size() == 1:
			LapSpy_props_ahead.lap("props_ahead:84")
			if contextual.has(key) or not catalogue.room_table.has(key):
				LapSpy_props_ahead.lap("props_ahead:85")
				return
			LapSpy_props_ahead.lap("props_ahead:86")
			contextual[key] = true
		elif not event[1] is int or int(event[1]) < 1 or PropNames.kind_of(key) in PropNames.BRIDGE_KINDS:
			LapSpy_props_ahead.lap("props_ahead:88")
			return
	LapSpy_props_ahead.lap("props_ahead:89")
	for id: String in catalogue.layout.doors.portals_from:
		LapSpy_props_ahead.lap("props_ahead:90")
		if not contextual.has(id) and catalogue.room_table.has(id):
			LapSpy_props_ahead.lap("props_ahead:91")
			return
	LapSpy_props_ahead.lap("props_ahead:92")
	used_manifest = true
	LapSpy_props_ahead.lap("props_ahead:93")
	_events.assign(events)
	LapSpy_props_ahead.lap("props_ahead:94")
	baked_rooms = _room_count - contextual.size()
	LapSpy_props_ahead.lap("props_ahead:95")
	_room_count = events.size()

func _collect_room(catalogue: MapCatalogue, id: String, fill: RoomFill, baked: bool) -> void:
	LapSpy_props_ahead.lap("props_ahead:98")
	var demand: Variant = _demand_of(catalogue, id, fill, baked)
	LapSpy_props_ahead.lap("props_ahead:99")
	if demand is PackedStringArray:
		LapSpy_props_ahead.lap("props_ahead:100")
		baked_rooms += 1
	else:
		LapSpy_props_ahead.lap("props_ahead:102")
		live_rooms += 1
		LapSpy_props_ahead.lap("props_ahead:103")
		demand = RoomTileKeys.prop_demand(_overlay.room_items(catalogue, id, false))
	LapSpy_props_ahead.lap("props_ahead:104")
	var names: PackedStringArray = demand
	LapSpy_props_ahead.lap("props_ahead:105")
	for name: String in names:
		LapSpy_props_ahead.lap("props_ahead:106")
		_want_name(catalogue, id, name)

func _demand_of(catalogue: MapCatalogue, id: String, fill: RoomFill, baked: bool) -> Variant:
	LapSpy_props_ahead.lap("props_ahead:109")
	if fill == null or fill.store == null or (catalogue.layout != null and not catalogue.layout.portals_from(id).is_empty()):
		LapSpy_props_ahead.lap("props_ahead:110")
		return null
	LapSpy_props_ahead.lap("props_ahead:111")
	var row: int = fill.store.room_row(id)
	LapSpy_props_ahead.lap("props_ahead:112")
	if row < 0:
		LapSpy_props_ahead.lap("props_ahead:113")
		return null
	LapSpy_props_ahead.lap("props_ahead:114")
	var geometry: Dictionary = TypedRead.dict(fill.tile_of_room(row), TileStore.GEOMETRY)
	LapSpy_props_ahead.lap("props_ahead:115")
	var slots: Array = TypedRead.arr(TypedRead.dict(geometry, &"records"), fill.store.room_index(row))
	LapSpy_props_ahead.lap("props_ahead:116")
	if slots.size() <= RoomTileKeys.DEMAND_SLOT:
		LapSpy_props_ahead.lap("props_ahead:117")
		return null
	LapSpy_props_ahead.lap("props_ahead:118")
	if not baked and fill.store.room_overlay(row) != RoomTileKeys.overlay_digest(catalogue, _overlay, id):
		LapSpy_props_ahead.lap("props_ahead:119")
		return null
	LapSpy_props_ahead.lap("props_ahead:120")
	return slots[RoomTileKeys.DEMAND_SLOT]

func prepare_some(until: int, fill: RoomFill = null) -> bool:
	LapSpy_props_ahead.lap("props_ahead:123")
	if _next_room < _room_count and not collect_some(until, fill):
		LapSpy_props_ahead.lap("props_ahead:124")
		return false
	LapSpy_props_ahead.lap("props_ahead:125")
	var began: int = Time.get_ticks_usec()
	LapSpy_props_ahead.lap("props_ahead:126")
	var prefabs: PropPrefabs = PropPrefabs.held()
	LapSpy_props_ahead.lap("props_ahead:127")
	prefabs.preparing = true
	LapSpy_props_ahead.lap("props_ahead:128")
	while not _to_make.is_empty():
		LapSpy_props_ahead.lap("props_ahead:129")
		var wanted: Array = _to_make.pop_back()
		LapSpy_props_ahead.lap("props_ahead:130")
		var view := RoomObjectView.new()
		LapSpy_props_ahead.lap("props_ahead:131")
		var variety: int = wanted[2]
		LapSpy_props_ahead.lap("props_ahead:132")
		view.variety = variety
		LapSpy_props_ahead.lap("props_ahead:133")
		MapProps.hand_model(view, str(wanted[0]), str(wanted[3]))
		LapSpy_props_ahead.lap("props_ahead:134")
		var base: String = "%s|%s" % [wanted[0], wanted[1]]
		LapSpy_props_ahead.lap("props_ahead:135")
		prefabs.shape(view, base, view.build.bind(str(wanted[0]), str(wanted[1])))
		LapSpy_props_ahead.lap("props_ahead:136")
		FloorClear.make_ready(view)
		LapSpy_props_ahead.lap("props_ahead:137")
		view.free()
		LapSpy_props_ahead.lap("props_ahead:138")
		if variety == 0 and prefabs.reads_variety(base):
			LapSpy_props_ahead.lap("props_ahead:139")
			for other: int in range(PropPrefabs.VARIETIES - 1, 0, -1):
				LapSpy_props_ahead.lap("props_ahead:140")
				_to_make.append([wanted[0], wanted[1], other, wanted[3]])
		LapSpy_props_ahead.lap("props_ahead:141")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_props_ahead.lap("props_ahead:142")
			prefabs.preparing = false
			LapSpy_props_ahead.lap("props_ahead:143")
			prefab_usec += Time.get_ticks_usec() - began
			LapSpy_props_ahead.lap("props_ahead:144")
			return false
	LapSpy_props_ahead.lap("props_ahead:145")
	prefab_usec += Time.get_ticks_usec() - began
	LapSpy_props_ahead.lap("props_ahead:146")
	began = Time.get_ticks_usec()
	LapSpy_props_ahead.lap("props_ahead:147")
	while not _to_model.is_empty():
		LapSpy_props_ahead.lap("props_ahead:148")
		var model: String = _to_model[_to_model.size() - 1]
		LapSpy_props_ahead.lap("props_ahead:149")
		_to_model.resize(_to_model.size() - 1)
		LapSpy_props_ahead.lap("props_ahead:150")
		var mesh: Mesh = NatureMeshes.mesh(model)
		LapSpy_props_ahead.lap("props_ahead:151")
		if mesh != null:
			LapSpy_props_ahead.lap("props_ahead:152")
			models_made += 1
			LapSpy_props_ahead.lap("props_ahead:153")
			FloorClear.tops(mesh)
			LapSpy_props_ahead.lap("props_ahead:154")
			if _arched.has(model):
				LapSpy_props_ahead.lap("props_ahead:155")
				BridgeModel.road_profile(mesh)
		LapSpy_props_ahead.lap("props_ahead:156")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_props_ahead.lap("props_ahead:157")
			prefabs.preparing = false
			LapSpy_props_ahead.lap("props_ahead:158")
			model_usec += Time.get_ticks_usec() - began
			LapSpy_props_ahead.lap("props_ahead:159")
			return false
	LapSpy_props_ahead.lap("props_ahead:160")
	model_usec += Time.get_ticks_usec() - began
	LapSpy_props_ahead.lap("props_ahead:161")
	began = Time.get_ticks_usec()
	LapSpy_props_ahead.lap("props_ahead:162")
	while not _to_house.is_empty():
		LapSpy_props_ahead.lap("props_ahead:163")
		var house: Callable = _to_house.pop_back()
		LapSpy_props_ahead.lap("props_ahead:164")
		house.call()
		LapSpy_props_ahead.lap("props_ahead:165")
		if until >= 0 and Time.get_ticks_usec() >= until:
			LapSpy_props_ahead.lap("props_ahead:166")
			prefabs.preparing = false
			LapSpy_props_ahead.lap("props_ahead:167")
			house_usec += Time.get_ticks_usec() - began
			LapSpy_props_ahead.lap("props_ahead:168")
			return false
	LapSpy_props_ahead.lap("props_ahead:169")
	house_usec += Time.get_ticks_usec() - began
	LapSpy_props_ahead.lap("props_ahead:170")
	prefabs.preparing = false
	LapSpy_props_ahead.lap("props_ahead:171")
	_overlay = null
	LapSpy_props_ahead.lap("props_ahead:172")
	return true

func wanted() -> int:
	LapSpy_props_ahead.lap("props_ahead:175")
	return _wanted.size()

func gather() -> void:
	LapSpy_props_ahead.lap("props_ahead:178")
	_counts_by_kind.clear()
	LapSpy_props_ahead.lap("props_ahead:179")
	for look: String in SignKit.warning_looks():
		LapSpy_props_ahead.lap("props_ahead:180")
		_wanted["warning|" + look] = ["warning", look, 0, ""]
	LapSpy_props_ahead.lap("props_ahead:181")
	for key: String in _wanted:
		LapSpy_props_ahead.lap("props_ahead:182")
		_to_make.append(_wanted[key])
	LapSpy_props_ahead.lap("props_ahead:183")
	_to_make.reverse()
	LapSpy_props_ahead.lap("props_ahead:184")
	_to_model = PackedStringArray(_models.keys())
	LapSpy_props_ahead.lap("props_ahead:185")
	_to_house = _houses.values()

class LookCounts:
	var pieces: Dictionary[String, int] = {}

func want(kind: String, spec: Dictionary, looks: Array[String]) -> void:
	LapSpy_props_ahead.lap("props_ahead:191")
	var by_look: LookCounts = _counts_by_kind.get(kind)
	LapSpy_props_ahead.lap("props_ahead:192")
	if by_look == null:
		LapSpy_props_ahead.lap("props_ahead:193")
		by_look = LookCounts.new()
		LapSpy_props_ahead.lap("props_ahead:194")
		_counts_by_kind[kind] = by_look
		LapSpy_props_ahead.lap("props_ahead:195")
		_name_models(spec)
		LapSpy_props_ahead.lap("props_ahead:196")
		if kind == TreeWords.KIND:
			LapSpy_props_ahead.lap("props_ahead:197")
			_name_models(NamedTrees.pieces_wanted())
		LapSpy_props_ahead.lap("props_ahead:198")
		for look: String in TypedRead.dict_of(spec.get("appearances", {})):
			LapSpy_props_ahead.lap("props_ahead:199")
			if not look in looks:
				LapSpy_props_ahead.lap("props_ahead:200")
				looks.append(look)
	LapSpy_props_ahead.lap("props_ahead:201")
	for look: String in looks:
		LapSpy_props_ahead.lap("props_ahead:202")
		if not by_look.pieces.has(look):
			LapSpy_props_ahead.lap("props_ahead:203")
			by_look.pieces[look] = _queue_look(spec, look)
		LapSpy_props_ahead.lap("props_ahead:204")
		if look == looks[0]:
			LapSpy_props_ahead.lap("props_ahead:205")
			instances += by_look.pieces[look]

func _queue_look(spec: Dictionary, look: String) -> int:
	LapSpy_props_ahead.lap("props_ahead:208")
	var models: Dictionary[String, String] = procedural_models(spec, look)
	LapSpy_props_ahead.lap("props_ahead:209")
	for made: String in models:
		LapSpy_props_ahead.lap("props_ahead:210")
		var key: String = "%s|%s" % [made, look]
		LapSpy_props_ahead.lap("props_ahead:211")
		if not _wanted.has(key):
			LapSpy_props_ahead.lap("props_ahead:212")
			_wanted[key] = [made, look, 0, models[made]]
	LapSpy_props_ahead.lap("props_ahead:213")
	return models.size()

func _want_name(catalogue: MapCatalogue, id: String, name: String) -> void:
	LapSpy_props_ahead.lap("props_ahead:216")
	if _instances_by_name.has(name):
		LapSpy_props_ahead.lap("props_ahead:217")
		instances += _instances_by_name[name]
		LapSpy_props_ahead.lap("props_ahead:218")
		return
	LapSpy_props_ahead.lap("props_ahead:219")
	var kind: String = PropNames.kind_of(name)
	LapSpy_props_ahead.lap("props_ahead:220")
	var spec: Dictionary = PropNames.kind_row(kind)
	LapSpy_props_ahead.lap("props_ahead:221")
	if spec.is_empty():
		LapSpy_props_ahead.lap("props_ahead:222")
		return
	LapSpy_props_ahead.lap("props_ahead:223")
	var looks: Array[String] = [PropNames.appearance_of(name)]
	LapSpy_props_ahead.lap("props_ahead:224")
	if kind in PropLooks.BRIDGE_KINDS:
		LapSpy_props_ahead.lap("props_ahead:225")
		looks[0] = _bridge_look(catalogue, id, kind, looks[0])
		LapSpy_props_ahead.lap("props_ahead:226")
		want(kind, spec, looks)
		LapSpy_props_ahead.lap("props_ahead:227")
		return
	LapSpy_props_ahead.lap("props_ahead:228")
	var before: int = instances
	LapSpy_props_ahead.lap("props_ahead:229")
	want(kind, spec, looks)
	LapSpy_props_ahead.lap("props_ahead:230")
	_instances_by_name[name] = instances - before

func _bridge_look(catalogue: MapCatalogue, id: String, kind: String, said: String) -> String:
	LapSpy_props_ahead.lap("props_ahead:233")
	var look: String = PropLooks.bridge_look(catalogue, id, OverlayKeys.stable_key(catalogue, id), kind, said, {})
	LapSpy_props_ahead.lap("props_ahead:234")
	var model: String = BridgeModel.piece_of(look)
	LapSpy_props_ahead.lap("props_ahead:235")
	if look == "rope":
		LapSpy_props_ahead.lap("props_ahead:236")
		model = RopeBridgeModel.PIECE
	LapSpy_props_ahead.lap("props_ahead:237")
	if not model.is_empty() and NatureKit.has(model):
		LapSpy_props_ahead.lap("props_ahead:238")
		_models[model] = true
		LapSpy_props_ahead.lap("props_ahead:239")
		if bool(PropLooks.bridge_fit(OverlayKeys.stable_key(catalogue, id)).get(BridgeModel.FIT_ARCH, false)):
			LapSpy_props_ahead.lap("props_ahead:240")
			_arched[model] = true
	LapSpy_props_ahead.lap("props_ahead:241")
	return look

func _name_models(value: Variant) -> void:
	LapSpy_props_ahead.lap("props_ahead:244")
	if value is Dictionary:
		LapSpy_props_ahead.lap("props_ahead:245")
		var found: Dictionary = value
		LapSpy_props_ahead.lap("props_ahead:246")
		for key: Variant in found:
			LapSpy_props_ahead.lap("props_ahead:247")
			if str(key) == "piece" and found[key] is String and NatureKit.has(str(found[key])):
				LapSpy_props_ahead.lap("props_ahead:248")
				_models[str(found[key])] = true
			elif str(key) == "town" and found[key] is String:
				LapSpy_props_ahead.lap("props_ahead:250")
				_houses["town|" + str(found[key])] = _ready_town.bind(str(found[key]))
			elif str(key) == "smial" and found[key] is String:
				LapSpy_props_ahead.lap("props_ahead:252")
				_houses["smial|" + str(found[key])] = _ready_smial.bind(str(found[key]))
			elif str(key) == "any" and found[key] is Array:
				LapSpy_props_ahead.lap("props_ahead:254")
				for model: Variant in TypedRead.arr_of(found[key]):
					LapSpy_props_ahead.lap("props_ahead:255")
					var named: String = PropLooks.model_name(model)
					LapSpy_props_ahead.lap("props_ahead:256")
					if NatureKit.has(named):
						LapSpy_props_ahead.lap("props_ahead:257")
						_models[named] = true
			else:
				LapSpy_props_ahead.lap("props_ahead:259")
				_name_models(found[key])
	elif value is Array:
		LapSpy_props_ahead.lap("props_ahead:261")
		for each: Variant in TypedRead.arr_of(value):
			LapSpy_props_ahead.lap("props_ahead:262")
			_name_models(each)

static func _ready_town(piece: String) -> void:
	LapSpy_props_ahead.lap("props_ahead:265")
	FloorClear.tops(TownKit.mesh(piece))

static func _ready_smial(model: String) -> void:
	LapSpy_props_ahead.lap("props_ahead:268")
	for part: Array in SmialModel.parts(model):
		LapSpy_props_ahead.lap("props_ahead:269")
		FloorClear.tops(part[0])

static func procedural_of(spec: Dictionary, appearance: String) -> Array[String]:
	LapSpy_props_ahead.lap("props_ahead:272")
	return procedural_models(spec, appearance).keys()

static func procedural_models(spec: Dictionary, appearance: String) -> Dictionary[String, String]:
	LapSpy_props_ahead.lap("props_ahead:275")
	var swaps: Dictionary = TypedRead.dict_of(TypedRead.dict_of(spec.get("appearances", {})).get(appearance, {}))
	LapSpy_props_ahead.lap("props_ahead:276")
	var pieces: Array = TypedRead.arr_of(spec.get("pieces", []))
	LapSpy_props_ahead.lap("props_ahead:277")
	if swaps.get("pieces") is Array:
		LapSpy_props_ahead.lap("props_ahead:278")
		pieces = TypedRead.arr_of(swaps["pieces"])
		LapSpy_props_ahead.lap("props_ahead:279")
		swaps = {}
	LapSpy_props_ahead.lap("props_ahead:280")
	if swaps.get("add") is Array:
		LapSpy_props_ahead.lap("props_ahead:281")
		pieces = pieces + TypedRead.arr_of(swaps["add"])
	LapSpy_props_ahead.lap("props_ahead:282")
	var found: Dictionary[String, String] = {}
	LapSpy_props_ahead.lap("props_ahead:283")
	if swaps.has("piece"):
		LapSpy_props_ahead.lap("props_ahead:284")
		return found
	LapSpy_props_ahead.lap("props_ahead:285")
	for entry: Variant in pieces:
		LapSpy_props_ahead.lap("props_ahead:286")
		if not entry is Dictionary:
			LapSpy_props_ahead.lap("props_ahead:287")
			continue
		LapSpy_props_ahead.lap("props_ahead:288")
		var piece: Dictionary = MapProps.swapped_piece(TypedRead.dict_of(entry), swaps)
		LapSpy_props_ahead.lap("props_ahead:289")
		if piece.has("procedural") and not found.has(str(piece["procedural"])):
			LapSpy_props_ahead.lap("props_ahead:290")
			found[str(piece["procedural"])] = str(piece.get("model", ""))
	LapSpy_props_ahead.lap("props_ahead:291")
	return found

func said() -> String:
	LapSpy_props_ahead.lap("props_ahead:294")
	if not PropPrefabs.on():
		LapSpy_props_ahead.lap("props_ahead:295")
		return ""
	LapSpy_props_ahead.lap("props_ahead:296")
	var prefabs: PropPrefabs = PropPrefabs.held()
	LapSpy_props_ahead.lap("props_ahead:297")
	return "; %d prop prefabs, %d parts, %.1f MB (%d made late), %d prop models, %d prop tops (%d made late)" % [prefabs.size(), prefabs.parts_made,
		prefabs.bytes / 1048576.0, prefabs.made_late, models_made, prefabs.tops_made, prefabs.tops_late]

func counts() -> Dictionary:
	LapSpy_props_ahead.lap("props_ahead:301")
	var found: Dictionary = PropPrefabs.held().counts()
	LapSpy_props_ahead.lap("props_ahead:302")
	found.merge({"wanted": _wanted.size(), "instances": instances, "models": _models.size(), "models_made": models_made,
		"manifest_used": int(used_manifest), "manifest_events": _events.size(),
		"baked_rooms": baked_rooms, "live_rooms": live_rooms, "demand_usec": demand_usec, "prefab_usec": prefab_usec, "model_usec": model_usec, "house_usec": house_usec})
	LapSpy_props_ahead.lap("props_ahead:305")
	return found
