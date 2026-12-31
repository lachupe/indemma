class_name HouseApproaches
extends RefCounted

class Reveals:
	var source: RefCounted
	var revision: int
	var whole: bool = true
	var rooms: Array[String] = []

class Doorway:
	var row: Dictionary
	var at: int
	var height: float

var _catalogue: MapCatalogue
var _kept_from := Callable()
var _basis: Array = []
var _doorways: Dictionary[String, Array] = {}
var _ramped: Dictionary[String, bool] = {}
var _heard: Dictionary[String, Dictionary] = {}
var _followed: Reveals = null
var _standing: Dictionary = {}

func standing(catalogue: MapCatalogue, sockets: Dictionary, kept_from: Callable, revealed_since: Callable) -> Dictionary:
	var layout := catalogue.layout
	var edges := BakedEdges.of(catalogue) if BakedEdges.stands(catalogue) else null
	var basis: Array = [catalogue, layout, layout.version, layout.places.version, sockets, WayRecords.sides(catalogue), edges, kept_from]
	var indexed := same_basis(_basis, basis)
	if not indexed:
		_catalogue = catalogue
		_kept_from = kept_from
		_basis = basis
		_index(sockets, edges)
	var reveals: Reveals = revealed_since.call(catalogue, _followed) if revealed_since.is_valid() else Reveals.new()
	var whole := not indexed or reveals.whole
	var asked: Dictionary[String, bool] = {}
	if whole:
		for room: String in _doorways:
			asked[room] = true
		asked.merge(_ramped)
	else:
		for room: String in reveals.rooms:
			if _heard.has(room):
				asked.merge(_heard[room])
	_followed = reveals
	if asked.is_empty() and not whole:
		return _standing
	var next: Dictionary = {} if whole else _standing.duplicate()
	for room: String in asked:
		var relief := _relief_of(room)
		if relief.is_empty():
			next.erase(room)
		else:
			next[room] = relief
	_standing = next
	return _standing

static func same_basis(one: Array, other: Array) -> bool:
	return one.size() == other.size() and range(one.size()).all(func(at: int) -> bool: return is_same(one[at], other[at]))

func _index(sockets: Dictionary, edges: BakedEdges) -> void:
	_doorways.clear()
	_ramped.clear()
	_heard.clear()
	for id: String in sockets:
		for pair: Array in WayRecords.sides_of(_catalogue, id):
			var row := TypedRead.dict(WayRecords.sides(_catalogue), str(pair[0]))
			_index_doorway(sockets, id, row, TypedRead.dict(TypedRead.dict(row, "faces"), str(pair[1])))
	var secrets: Dictionary[String, int] = {}
	if edges != null:
		secrets = edges.secret_sides()
	var near: Dictionary[String, bool] = {}
	for key: String in secrets:
		var id := key.get_slice(":", 0)
		if _catalogue.layout.room_table.has(id):
			near[id] = true
			for other: String in _catalogue.layout.beside(id, secrets[key]):
				near[other] = true
	for id: String in near:
		if not sockets.has(id):
			_index_ramps(id)

func _index_doorway(sockets: Dictionary, id: String, row: Dictionary, face: Dictionary) -> void:
	var layout := _catalogue.layout
	var far := TypedRead.text(face, "far")
	var side := Grid.SIDES.find(TypedRead.text(face, "dir"))
	if side < 0 or sockets.has(far) or not layout.room_table.has(far) or layout.frame_of(far) != layout.frame_of(id):
		return
	if layout.storey_of(far) != layout.storey_of(id) or not is_equal_approx(layout.scale_of(far), 1.0) or layout.ground.surfaced(far):
		return
	var socket: Vector2 = sockets[id]
	var doorway := Doorway.new()
	doorway.row = row
	doorway.at = ReliefMaths.LIFT_AT + 1 + (side + 2) % 4
	doorway.height = socket.x - SpaceRead.floor_in_frame(layout, far, layout.frame_of(far))
	if not _doorways.has(far):
		_doorways[far] = []
	_doorways[far].append(doorway)
	_hear_row(row, far)

func _index_ramps(id: String) -> void:
	var found := _catalogue.layout.ground.found_relief(id)
	for at: int in _ramp_rows(id, found):
		var side := int(found[at]) % ReliefMaths.ABUTMENT_CODE
		_ramped[id] = true
		_hear(id, id)
		_hear_row(WayRecords.side_row(_catalogue, id, Grid.SIDES[side]), id)
		for other: String in _catalogue.layout.beside(id, side):
			_hear(other, id)
			_hear_row(WayRecords.side_row(_catalogue, other, Grid.SIDES[(side + 2) % 4]), id)

func _hear_row(row: Dictionary, recipient: String) -> void:
	for face: Dictionary in TypedRead.dict(row, "faces").values():
		_hear(TypedRead.text(face, "room"), recipient)

func _hear(room: String, recipient: String) -> void:
	if not _heard.has(room):
		_heard[room] = {} as Dictionary[String, bool]
	_heard[room][recipient] = true

func _relief_of(room: String) -> PackedFloat32Array:
	var ground := _catalogue.layout.ground
	var every: Array = _doorways.get(room, [])
	var doorways := every.filter(func(doorway: Doorway) -> bool: return not _keeps(doorway.row, room))
	var ramps := _found_ramps(room) if _ramped.has(room) else PackedFloat32Array()
	if doorways.is_empty() and ramps.is_empty():
		return PackedFloat32Array()
	var relief := ground.baked_relief(room).duplicate()
	if not ramps.is_empty() and relief.size() < ReliefMaths.LIFT_AT + 10:
		var head := ground.found_relief(room).slice(0, ReliefMaths.LIFT_AT + 10)
		if not relief.is_empty():
			for at: int in range(ReliefMaths.LAND_AT):
				head[at] = relief[at]
		relief = head
	elif relief.size() < ReliefMaths.LIFT_AT + 9:
		var hilled := not relief.is_empty()
		relief.resize(ReliefMaths.LIFT_AT + 9)
		if not hilled:
			relief[2] = -1.0
	for doorway: Doorway in doorways:
		relief[doorway.at] = doorway.height
	relief.append_array(ramps)
	return relief

func _keeps(row: Dictionary, room: String) -> bool:
	return _kept_from.call(_catalogue, row, room) == true if _kept_from.is_valid() else _catalogue.side_concealed(row)

func _ramp_rows(id: String, found: PackedFloat32Array) -> Array:
	return range(maxi(_catalogue.layout.ground.baked_relief(id).size(), ReliefMaths.LIFT_AT + 10), found.size() - 5, 6)

func _found_ramps(id: String) -> PackedFloat32Array:
	var known := PackedFloat32Array()
	var found := _catalogue.layout.ground.found_relief(id)
	for at: int in _ramp_rows(id, found):
		if not _catalogue.side_unknown(id, int(found[at]) % ReliefMaths.ABUTMENT_CODE):
			known.append_array(found.slice(at, at + 6))
	return known
