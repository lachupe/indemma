class_name HouseFronts
extends WindowHook

const WAYS: StringName = &"house_front_ways"

var fronts: Dictionary[String, MapRoomView] = {}
var doors: Dictionary[String, PackedStringArray] = {}
var _houses: Dictionary = {}
var _stale: bool = true
var _known: int = -1
var _lids: int = -1

static func doors_of(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	var ways := PackedStringArray()
	var homes := BuildingIndex.resolved(catalogue, "homes")
	for pair: Array in WayRecords.sides_of(catalogue, room):
		var key := str(pair[0])
		var face := str(pair[1])
		var row := TypedRead.dict(WayRecords.sides(catalogue), key)
		var faces := TypedRead.dict(row, "faces")
		var inner := faces.size() > 1 and faces.values().all(func(end: Dictionary) -> bool: return homes.has(room) and homes.get(TypedRead.text(end, "room")) == homes[room])
		var here := WayObject.placed(catalogue, row)
		if Grid.SIDES.has(TypedRead.text(TypedRead.dict(faces, face), "dir")) and not inner and (WayObject.seats(here).has(face) or WaySeat.waits(here, face)):
			ways.append(key + " " + face)
	return ways

static func open_ways(catalogue: MapCatalogue, ways: PackedStringArray) -> PackedStringArray:
	var open := PackedStringArray()
	for way: String in ways:
		var row := TypedRead.dict(WayRecords.sides(catalogue), way.get_slice(" ", 0))
		if not HouseDoor.kept_from_beyond(catalogue, row, TypedRead.text(TypedRead.dict(TypedRead.dict(row, "faces"), way.get_slice(" ", 1)), "room")):
			open.append(way)
	return open

static func ways_shown(catalogue: MapCatalogue, room: String) -> PackedStringArray:
	return open_ways(catalogue, doors_of(catalogue, room))

func _process(_delta: float) -> void:
	FrameBudget.begin(&"house_fronts")
	step()
	FrameBudget.end(&"house_fronts")

func look_again() -> void:
	_stale = true

func step() -> void:
	if attached == null or attached.catalogue == null or (fronts.is_empty() and attached.far_houses.is_empty()):
		return
	var known := DiscoveryPolicy.of(attached.catalogue).revision
	var lids := attached.lids_version()
	if _stale or known != _known or lids != _lids:
		_stale = false
		_known = known
		_lids = lids
		follow()
	for room: String in fronts:
		fronts[room].visible = attached.details_shown and not faded(room)

func follow() -> void:
	var catalogue := attached.catalogue
	var houses := BuildingIndex.resolved(catalogue, "houses")
	if not is_same(houses, _houses):
		_houses = houses
		doors.clear()
	for room: String in fronts.keys():
		if not wants(room):
			let_go(room)
	for room: String in attached.far_houses:
		if not doors.has(room):
			doors[room] = doors_of(catalogue, room)
		if not doors[room].is_empty() and wants(room):
			hang(room, open_ways(catalogue, doors[room]))

func wants(room: String) -> bool:
	if attached.views.has(room) or attached.lid_of(room) == null:
		return false
	if attached.catalogue.drawn(room):
		return fronts.has(room) and attached.desired.has(room)
	return attached.far_houses.has(room) and BuildingIndex.outside_stands(attached.catalogue, room)

func faded(room: String) -> bool:
	var lid := attached.lid_of(room)
	return (lid != null and lid.faded) or attached.wall_fade.kit_faded_rooms.has(room)

func hang(room: String, ways: PackedStringArray) -> void:
	var front: MapRoomView = fronts.get(room)
	if front != null and front.get_meta(WAYS) == ways:
		front.transform = attached.placement(room)
		return
	let_go(room)
	if not ways.is_empty():
		stand(room, ways, {})

func stand(room: String, ways: PackedStringArray, waited: Dictionary[String, bool]) -> void:
	var front := MapRoomView.new()
	front.set_meta(WAYS, ways)
	front.miniature = attached.catalogue.layout.realised(room)
	add_child(front)
	front.transform = attached.placement(room)
	fill(front, room, ways)
	fronts[room] = front
	var waits := PackedStringArray()
	for path: String in ModelMeshes.under(front, false):
		if not waited.has(path):
			waited[path] = true
			waits.append(path)
	KitLoad.when_in(waits, _arrived.bind(room, front.get_instance_id(), waited))

func fill(front: MapRoomView, room: String, ways: PackedStringArray) -> void:
	front.build_front(attached.catalogue, attached.overlay, room, attached.buildings, ways)
	LocalSpaceRoot.unstretch_by(front, attached.catalogue.layout.dims_of(room), attached.drawn_scale(room))

func _arrived(room: String, id: int, waited: Dictionary[String, bool]) -> void:
	var front: MapRoomView = fronts.get(room)
	if front == null or front.get_instance_id() != id:
		return
	var ways: PackedStringArray = front.get_meta(WAYS)
	let_go(room)
	stand(room, ways, waited)

func let_go(room: String) -> void:
	if not fronts.has(room):
		return
	var front := fronts[room]
	fronts.erase(room)
	remove_child(front)
	front.queue_free()

func clear() -> void:
	for room: String in fronts.keys():
		let_go(room)
	_stale = true
