class_name HungSeat
extends RefCounted

const META: StringName = &"hung_seat"

var record: Dictionary = {}
var piece: Node3D
var pinned: bool = false
var side: int = -1
var radius: float = 0.0
var spec: Dictionary = {}
var slot: Dictionary = {}
var sides: Array[Dictionary] = []
var circles: Array[Vector3] = []
var taken: Array[Vector3] = []
var walk: SeatWalk

static func keep(holder: Node3D, own: Dictionary, laid: Dictionary, at: Dictionary, around: Array[Dictionary], held: Array[Vector3]) -> void:
	var seat := HungSeat.new()
	seat.piece = holder
	seat.pinned = bool(own["pinned"])
	seat.record = own
	seat.side = Grid.SIDES.find(PropNames.side_of(str(own["name"])))
	seat.radius = float(laid.get("footprint", 0.5))
	seat.spec = laid
	seat.slot = at
	seat.sides = around
	seat.circles = PropSlots.footprints(laid, at)
	seat.taken = held
	holder.set_meta(META, seat)

static func of(holder: Node3D) -> HungSeat:
	var held: HungSeat = kept(holder)
	return null if held == null or held.pinned else held

static func kept(holder: Node3D) -> HungSeat:
	if not holder.has_meta(META):
		return null
	var held: Object = holder.get_meta(META)
	return held as HungSeat

func free_at(room: MapRoomView, at: Vector3, around: Array[Vector3]) -> bool:
	if side >= 0 and PropSlots.nearest_side(room, at) != side or PropSlots.in_stairwell(room, at, radius):
		return false
	return PropSlots.unoccupied(at, radius, around)

func stands(room: MapRoomView, holder: Node3D) -> bool:
	return PropSlots.usable(room, _slot_of(holder), spec, others())

func stands_beside(room: MapRoomView, holder: Node3D, around: Array[Vector3]) -> bool:
	var next: Dictionary = _slot_of(holder)
	next.merge({"side": PropSlots.nearest_side(room, holder.position), "lane_ok": false}, true)
	return not PropSlots.way_through(room, next["side"]) and PropSlots.clear_of_opening(room, sides, next, radius) \
		and PropSlots.usable(room, next, spec, around)

func moved(holder: Node3D) -> void:
	for circle: Vector3 in circles:
		taken.erase(circle)
	circles = PropSlots.footprints(spec, _slot_of(holder))
	taken.append_array(circles)
	record["position"] = holder.position
	record["yaw"] = holder.rotation.y

func _slot_of(holder: Node3D) -> Dictionary:
	return slot.merged({"position": holder.position, "yaw": holder.rotation.y}, true)

func others() -> Array[Vector3]:
	var mine: Array[Vector3] = circles.duplicate()
	for thing: Node3D in HungOnRock.riding(piece):
		var held: HungSeat = kept(thing)
		if held != null:
			mine.append_array(held.circles)
	return taken.filter(func(circle: Vector3) -> bool: return not circle in mine)
