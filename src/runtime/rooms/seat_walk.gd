class_name SeatWalk
extends RefCounted

const BESIDE: int = 20

var field: CaveRoomField
var ground: Callable
var from: Transform3D
var turned: Vector3
var level: float = 0.0
var keep: float = 0.0
var others: Array[Vector3] = []
var ends: Array[Vector3] = []
var stood: Array[Vector3] = []
var step: int = 0
var found: bool = false

static func beside(holder: Node3D, held: HungSeat, room: MapRoomView, children_at: Array[Vector3]) -> SeatWalk:
	var walk := SeatWalk.new()
	walk.field = CaveRoomField.of(room)
	walk.ground = Placement.under_ground(room, holder.get_parent() as Node3D)
	walk.from = holder.transform
	walk.turned = holder.rotation
	walk.level = walk.ground.call(walk.from.origin)
	walk.keep = walk.field.depth_at(walk.from.origin.x, walk.from.origin.z)
	walk.others = held.others()
	walk.ends = [walk.from.origin, walk.from.origin]
	walk.stood = children_at
	return walk

func run(holder: Node3D, held: HungSeat, room: MapRoomView, fits: Callable, until: int) -> bool:
	while step < BESIDE * 2:
		if _seat(holder, held, room) and fits.call():
			held.moved(holder)
			found = true
			return true
		if step < BESIDE * 2 and Time.get_ticks_usec() >= until:
			holder.position = from.origin
			holder.rotation = turned
			return false
	holder.transform = from
	return true

func _seat(holder: Node3D, held: HungSeat, room: MapRoomView) -> bool:
	var turn: int = step % 2
	step += 1
	if ends[turn] == Vector3.INF:
		return false
	var seat: Vector3 = field.along_wall(ends[turn], 1.0 - 2.0 * turn, PropSlots.SEAT_STEP, keep)
	ends[turn] = seat
	if seat == Vector3.INF or not held.free_at(room, seat, others):
		return false
	var out: Vector3 = field.into(seat.x, seat.z)
	holder.position = Vector3(seat.x, from.origin.y + float(ground.call(seat)) - level, seat.z)
	holder.rotation.y = atan2(out.x, out.z)
	return true
