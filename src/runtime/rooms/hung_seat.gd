class_name HungSeat
extends RefCounted

const META: StringName = &"hung_seat"

var record: Dictionary = {}
var side: int = -1
var radius: float = 0.0
var circles: Array[Vector3] = []
var taken: Array[Vector3] = []

static func keep(holder: Node3D, own: Dictionary, reach: float, held: Array[Vector3], around: Array[Vector3]) -> void:
	if bool(own["pinned"]):
		return
	var seat := HungSeat.new()
	seat.record = own
	seat.side = Grid.SIDES.find(PropNames.side_of(str(own["name"])))
	seat.radius = reach
	seat.circles = held
	seat.taken = around
	holder.set_meta(META, seat)

static func of(holder: Node3D) -> HungSeat:
	if not holder.has_meta(META):
		return null
	var held: Object = holder.get_meta(META)
	return held as HungSeat

func free_at(room: MapRoomView, at: Vector3) -> bool:
	if side >= 0 and PropSlots.nearest_side(room, at) != side or PropSlots.in_stairwell(room, at, radius):
		return false
	return PropSlots.unoccupied(at, radius, taken.filter(func(circle: Vector3) -> bool: return not circle in circles))

func moved(holder: Node3D) -> void:
	for circle: Vector3 in circles:
		taken.erase(circle)
	circles = [Vector3(holder.position.x, holder.position.z, radius)]
	taken.append_array(circles)
	record["position"] = holder.position
	record["yaw"] = holder.rotation.y
