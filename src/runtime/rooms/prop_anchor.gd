class_name PropAnchor
extends RefCounted

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const GradedHall = preload("res://src/runtime/rooms/graded_hall.gd")

const AIR: float = 0.35
const LID_OUT: float = 0.5

static func exact(item: Dictionary) -> bool:
	return item.has("anchor")

static func resolve(line: Dictionary, room: MapRoomView = null, catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> Dictionary:
	if str(line["anchor"]) == "ceiling":
		var at: Array = line["at"]
		var point := Vector3(float(at[0]), 0.0, -float(at[1]))
		var ceiling: float = RoomCeiling.height_over(room, catalogue, overlay, point) if room != null else Grid.SIZE / 2.0
		return {"position": point + Vector3.UP * (ceiling - float(line["drop"]) - float(line["height"])),
			"yaw": Compass.yaw_of(float(line.get("facing", 0.0))), "hung": true, "side": -1}
	if room != null and line.has("id"):
		var saved: Dictionary = room.prop_plan.get(line["id"], {})
		if saved.has("anchor") and saved["anchor"] == PropPlan.anchor_key(line):
			return on_the_ramp(on_the_rock((saved["slot"] as Dictionary).duplicate(), line, room), line, room, catalogue)
	return on_the_ramp(on_the_rock(PropPlan.anchored(line), line, room), line, room, catalogue)

## A wall prop of a hall on a ramp has its `up` over the floor under it, not over the room's one level (MAPEDIT.1625).
static func on_the_ramp(slot: Dictionary, line: Dictionary, room: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	if room == null or catalogue == null or slot.is_empty() or str(line["anchor"]) != "wall" or not RoomCeiling.DwarvenHall.fitted(room, catalogue):
		return slot
	var edge := GradedHall.edge_of(catalogue, room.id)
	if not edge.is_empty():
		var flat: Vector3 = slot["position"]
		slot["position"] = flat + Vector3.UP * GradedHall.floor_at(edge, flat)
	return slot

static func on_the_rock(slot: Dictionary, line: Dictionary, room: MapRoomView) -> Dictionary:
	if str(line["anchor"]) != "wall" or slot.is_empty():
		return slot
	var flat: Vector3 = slot["position"]
	var off: float = float(line["off"])
	var field: CaveRoomField = CaveRoomField.of(room)
	if field == null:
		return slot
	var seat: Vector3 = Vector3.INF
	if CaveRoomField.in_rock(room, flat, 0.0):
		seat = CaveRoomField.clear_of_rock(room, flat, off)
	elif in_the_air(field, flat, line):
		seat = field.nearest_wall(flat, off)
	if seat == Vector3.INF:
		return slot
	slot["position"] = Vector3(seat.x, flat.y, seat.z)
	var out: Vector3 = field.into(seat.x, seat.z)
	if out != Vector3.ZERO:
		slot["yaw"] = atan2(out.x, out.z) - deg_to_rad(float(line.get("facing", 0.0)))
	return slot

static func hung_up(line: Dictionary) -> bool:
	return str(line["anchor"]) == "wall" and float(line["up"]) > 0.0

static func in_the_air(field: CaveRoomField, flat: Vector3, line: Dictionary) -> bool:
	if not hung_up(line) or field.depth_at(flat.x, flat.z) <= float(line["off"]) + AIR:
		return false
	var behind: Vector3 = PropPlan.OUTWARD[str(line["side"])]
	for step: int in range(roundi(CaveRoomField.LOOK_MOST / CaveRoomField.WALL_STEP) + 1):
		var at: Vector3 = flat + behind * (step * CaveRoomField.WALL_STEP)
		if field.depth_at(at.x, at.z) <= 0.0:
			return false
	return true

static func under_the_lid(holder: Node3D, field: CaveRoomField, facing: float) -> void:
	if not field.rock.is_valid():
		return
	var toward: Vector3 = Basis(Vector3.UP, holder.rotation.y + deg_to_rad(facing)).z
	var high: float = MapProps.extent_of(holder).size.y * holder.scale.y
	var middle: Vector3 = holder.position + Vector3.UP * (high * 0.5)
	if field.rock.call(field.to_rock * (middle + toward * field.clearest(middle, toward)), field.to_rock * (middle - toward * CaveRoomField.LOOK_MOST)) != null:
		return
	var at: Vector3 = holder.position + toward * LID_OUT
	var floor: float = field.floor_at(at.x, at.z)
	var low := Vector3(at.x, floor + LID_OUT, at.z)
	var met: Variant = field.rock.call(field.to_rock * low, field.to_rock * Vector3(at.x, holder.position.y + high, at.z))
	if met == null:
		return
	var lid: float = (field.to_rock.affine_inverse() * (met as Vector3)).y
	if lid - high > floor:
		Placement.hang_at(holder, lid - high)

static func meet_the_rock(holder: Node3D, anchor: String, room: MapRoomView, group: Node3D, facing: float = 0.0) -> void:
	var field: CaveRoomField = CaveRoomField.of(room)
	if field == null:
		return
	match anchor:
		"wall":
			if holder.position.y > 0.0:
				under_the_lid(holder, field, facing)
			CaveWallArt.onto_rock(holder)
			if holder.find_child("ArtOnRock*", true, false) == null:
				hang_on_rock(holder, field, facing)
		"floor":
			var from: Vector3 = holder.position
			var clear: Vector3 = field.room_for(Vector3(from.x, 0.0, from.z), feet_of(holder))
			move_over_ground(holder, clear, Placement.under_ground(room, group))

static func move_over_ground(holder: Node3D, to: Vector3, ground: Callable) -> void:
	var from: Vector3 = holder.position
	var rise: float = ground.call(to) - ground.call(from)
	holder.position = Vector3(to.x, from.y + rise, to.z)

static func hang_on_rock(holder: Node3D, field: CaveRoomField, facing: float) -> void:
	var toward: Vector3 = Basis(Vector3.UP, holder.rotation.y + deg_to_rad(facing)).z
	var tangent := Vector3(toward.z, 0.0, -toward.x)
	var extent: AABB = MapProps.extent_of(holder)
	var low := Vector3.ONE * INF
	var high := Vector3.ONE * -INF
	for index: int in range(8):
		var corner: Vector3 = holder.transform * extent.get_endpoint(index)
		var seen := Vector3(corner.dot(tangent), corner.y, corner.dot(toward))
		low = low.min(seen)
		high = high.max(seen)
	var back: Vector3 = tangent * ((low.x + high.x) * 0.5) + Vector3.UP * ((low.y + high.y) * 0.5) + toward * low.z
	holder.position += toward * field.stand_off(back, toward, high.x - low.x, high.y - low.y)

static func feet_of(holder: Node3D) -> PackedVector2Array:
	var extent: AABB = MapProps.extent_of(holder)
	var feet := PackedVector2Array()
	for share: Vector2 in [Vector2(0.5, 0.5), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		var foot: Vector3 = holder.basis * (extent.position + extent.size * Vector3(share.x, 0.0, share.y))
		feet.append(Vector2(foot.x, foot.z))
	return feet
