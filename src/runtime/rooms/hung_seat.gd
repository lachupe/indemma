class_name HungSeat
extends RefCounted
const LapSpy_hung_seat = preload("res://tools/lap_spy.gd")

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

static func keep(holder: Node3D, own: Dictionary, laid: Dictionary, at: Dictionary, around: Array[Dictionary], held: Array[Vector3]) -> void:
	LapSpy_hung_seat.lap("hung_seat:18")
	var seat := HungSeat.new()
	LapSpy_hung_seat.lap("hung_seat:19")
	seat.piece = holder
	LapSpy_hung_seat.lap("hung_seat:20")
	seat.pinned = bool(own["pinned"])
	LapSpy_hung_seat.lap("hung_seat:21")
	seat.record = own
	LapSpy_hung_seat.lap("hung_seat:22")
	seat.side = Grid.SIDES.find(PropNames.side_of(str(own["name"])))
	LapSpy_hung_seat.lap("hung_seat:23")
	seat.radius = float(laid.get("footprint", 0.5))
	LapSpy_hung_seat.lap("hung_seat:24")
	seat.spec = laid
	LapSpy_hung_seat.lap("hung_seat:25")
	seat.slot = at
	LapSpy_hung_seat.lap("hung_seat:26")
	seat.sides = around
	LapSpy_hung_seat.lap("hung_seat:27")
	seat.circles = PropSlots.footprints(laid, at)
	LapSpy_hung_seat.lap("hung_seat:28")
	seat.taken = held
	LapSpy_hung_seat.lap("hung_seat:29")
	holder.set_meta(META, seat)

static func of(holder: Node3D) -> HungSeat:
	LapSpy_hung_seat.lap("hung_seat:32")
	var held: HungSeat = kept(holder)
	LapSpy_hung_seat.lap("hung_seat:33")
	return null if held == null or held.pinned else held

static func kept(holder: Node3D) -> HungSeat:
	LapSpy_hung_seat.lap("hung_seat:36")
	if not holder.has_meta(META):
		LapSpy_hung_seat.lap("hung_seat:37")
		return null
	LapSpy_hung_seat.lap("hung_seat:38")
	var held: Object = holder.get_meta(META)
	LapSpy_hung_seat.lap("hung_seat:39")
	return held as HungSeat

func free_at(room: MapRoomView, at: Vector3, around: Array[Vector3]) -> bool:
	LapSpy_hung_seat.lap("hung_seat:42")
	if side >= 0 and PropSlots.nearest_side(room, at) != side or PropSlots.in_stairwell(room, at, radius):
		LapSpy_hung_seat.lap("hung_seat:43")
		return false
	LapSpy_hung_seat.lap("hung_seat:44")
	return PropSlots.unoccupied(at, radius, around)

func stands(room: MapRoomView, holder: Node3D) -> bool:
	LapSpy_hung_seat.lap("hung_seat:47")
	return PropSlots.usable(room, _slot_of(holder), spec, others())

func stands_beside(room: MapRoomView, holder: Node3D, around: Array[Vector3]) -> bool:
	LapSpy_hung_seat.lap("hung_seat:50")
	var next: Dictionary = _slot_of(holder)
	LapSpy_hung_seat.lap("hung_seat:51")
	next.merge({"side": PropSlots.nearest_side(room, holder.position), "lane_ok": false}, true)
	LapSpy_hung_seat.lap("hung_seat:52")
	return not PropSlots.way_through(room, next["side"]) and PropSlots.clear_of_opening(room, sides, next, radius) \
		and PropSlots.usable(room, next, spec, around)

func moved(holder: Node3D) -> void:
	LapSpy_hung_seat.lap("hung_seat:56")
	for circle: Vector3 in circles:
		LapSpy_hung_seat.lap("hung_seat:57")
		taken.erase(circle)
	LapSpy_hung_seat.lap("hung_seat:58")
	circles = PropSlots.footprints(spec, _slot_of(holder))
	LapSpy_hung_seat.lap("hung_seat:59")
	taken.append_array(circles)
	LapSpy_hung_seat.lap("hung_seat:60")
	record["position"] = holder.position
	LapSpy_hung_seat.lap("hung_seat:61")
	record["yaw"] = holder.rotation.y

func _slot_of(holder: Node3D) -> Dictionary:
	LapSpy_hung_seat.lap("hung_seat:64")
	return slot.merged({"position": holder.position, "yaw": holder.rotation.y}, true)

func others() -> Array[Vector3]:
	LapSpy_hung_seat.lap("hung_seat:67")
	var mine: Array[Vector3] = circles.duplicate()
	LapSpy_hung_seat.lap("hung_seat:68")
	for thing: Node3D in HungOnRock.riding(piece):
		LapSpy_hung_seat.lap("hung_seat:69")
		var held: HungSeat = kept(thing)
		LapSpy_hung_seat.lap("hung_seat:70")
		if held != null:
			LapSpy_hung_seat.lap("hung_seat:71")
			mine.append_array(held.circles)
	LapSpy_hung_seat.lap("hung_seat:72")
	return taken.filter(func(circle: Vector3) -> bool: return not circle in mine)
