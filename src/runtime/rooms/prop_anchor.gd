class_name PropAnchor
extends RefCounted
const LapSpy_prop_anchor = preload("res://tools/lap_spy.gd")

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const GradedHall = preload("res://src/runtime/rooms/graded_hall.gd")

const AIR: float = 0.35
const LID_OUT: float = 0.5

static func exact(item: Dictionary) -> bool:
	LapSpy_prop_anchor.lap("prop_anchor:12")
	return item.has("anchor")

static func resolve(line: Dictionary, room: MapRoomView = null, catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> Dictionary:
	LapSpy_prop_anchor.lap("prop_anchor:15")
	if str(line["anchor"]) == "ceiling":
		LapSpy_prop_anchor.lap("prop_anchor:16")
		var at: Array = line["at"]
		LapSpy_prop_anchor.lap("prop_anchor:17")
		var point := Vector3(float(at[0]), 0.0, -float(at[1]))
		LapSpy_prop_anchor.lap("prop_anchor:18")
		var ceiling: float = RoomCeiling.height_over(room, catalogue, overlay, point) if room != null else Grid.SIZE / 2.0
		LapSpy_prop_anchor.lap("prop_anchor:19")
		return {"position": point + Vector3.UP * (ceiling - float(line["drop"]) - float(line["height"])),
			"yaw": Compass.yaw_of(float(line.get("facing", 0.0))), "hung": true, "side": -1}
	LapSpy_prop_anchor.lap("prop_anchor:21")
	if room != null and line.has("id"):
		LapSpy_prop_anchor.lap("prop_anchor:22")
		var saved: Dictionary = room.prop_plan.get(line["id"], {})
		LapSpy_prop_anchor.lap("prop_anchor:23")
		if saved.has("anchor") and saved["anchor"] == PropPlan.anchor_key(line):
			LapSpy_prop_anchor.lap("prop_anchor:24")
			return on_the_ramp(on_the_rock((saved["slot"] as Dictionary).duplicate(), line, room), line, room, catalogue)
	LapSpy_prop_anchor.lap("prop_anchor:25")
	return on_the_ramp(on_the_rock(PropPlan.anchored(line), line, room), line, room, catalogue)

static func on_the_ramp(slot: Dictionary, line: Dictionary, room: MapRoomView, catalogue: MapCatalogue) -> Dictionary:
	LapSpy_prop_anchor.lap("prop_anchor:28")
	if room == null or catalogue == null or slot.is_empty() or str(line["anchor"]) != "wall" or not RoomCeiling.DwarvenHall.fitted(room, catalogue):
		LapSpy_prop_anchor.lap("prop_anchor:29")
		return slot
	LapSpy_prop_anchor.lap("prop_anchor:30")
	var edge := GradedHall.edge_of(catalogue, room.id)
	LapSpy_prop_anchor.lap("prop_anchor:31")
	if not edge.is_empty():
		LapSpy_prop_anchor.lap("prop_anchor:32")
		var flat: Vector3 = slot["position"]
		LapSpy_prop_anchor.lap("prop_anchor:33")
		slot["position"] = flat + Vector3.UP * GradedHall.floor_at(edge, flat)
	LapSpy_prop_anchor.lap("prop_anchor:34")
	return slot

static func on_the_rock(slot: Dictionary, line: Dictionary, room: MapRoomView) -> Dictionary:
	LapSpy_prop_anchor.lap("prop_anchor:37")
	if str(line["anchor"]) != "wall" or slot.is_empty():
		LapSpy_prop_anchor.lap("prop_anchor:38")
		return slot
	LapSpy_prop_anchor.lap("prop_anchor:39")
	var flat: Vector3 = slot["position"]
	LapSpy_prop_anchor.lap("prop_anchor:40")
	var off: float = float(line["off"])
	LapSpy_prop_anchor.lap("prop_anchor:41")
	var field: CaveRoomField = CaveRoomField.of(room)
	LapSpy_prop_anchor.lap("prop_anchor:42")
	if field == null:
		LapSpy_prop_anchor.lap("prop_anchor:43")
		return slot
	LapSpy_prop_anchor.lap("prop_anchor:44")
	var seat: Vector3 = Vector3.INF
	LapSpy_prop_anchor.lap("prop_anchor:45")
	if CaveRoomField.in_rock(room, flat, 0.0):
		LapSpy_prop_anchor.lap("prop_anchor:46")
		seat = CaveRoomField.clear_of_rock(room, flat, off)
	elif in_the_air(field, flat, line):
		LapSpy_prop_anchor.lap("prop_anchor:48")
		seat = field.nearest_wall(flat, off)
	LapSpy_prop_anchor.lap("prop_anchor:49")
	if seat == Vector3.INF:
		LapSpy_prop_anchor.lap("prop_anchor:50")
		return slot
	LapSpy_prop_anchor.lap("prop_anchor:51")
	slot["position"] = Vector3(seat.x, flat.y, seat.z)
	LapSpy_prop_anchor.lap("prop_anchor:52")
	var out: Vector3 = field.into(seat.x, seat.z)
	LapSpy_prop_anchor.lap("prop_anchor:53")
	if out != Vector3.ZERO:
		LapSpy_prop_anchor.lap("prop_anchor:54")
		slot["yaw"] = atan2(out.x, out.z) - deg_to_rad(float(line.get("facing", 0.0)))
	LapSpy_prop_anchor.lap("prop_anchor:55")
	return slot

static func hung_up(line: Dictionary) -> bool:
	LapSpy_prop_anchor.lap("prop_anchor:58")
	return str(line["anchor"]) == "wall" and float(line["up"]) > 0.0

static func in_the_air(field: CaveRoomField, flat: Vector3, line: Dictionary) -> bool:
	LapSpy_prop_anchor.lap("prop_anchor:61")
	if not hung_up(line) or field.depth_at(flat.x, flat.z) <= float(line["off"]) + AIR:
		LapSpy_prop_anchor.lap("prop_anchor:62")
		return false
	LapSpy_prop_anchor.lap("prop_anchor:63")
	var behind: Vector3 = PropPlan.OUTWARD[str(line["side"])]
	LapSpy_prop_anchor.lap("prop_anchor:64")
	for step: int in range(roundi(CaveRoomField.LOOK_MOST / CaveRoomField.WALL_STEP) + 1):
		LapSpy_prop_anchor.lap("prop_anchor:65")
		var at: Vector3 = flat + behind * (step * CaveRoomField.WALL_STEP)
		LapSpy_prop_anchor.lap("prop_anchor:66")
		if field.depth_at(at.x, at.z) <= 0.0:
			LapSpy_prop_anchor.lap("prop_anchor:67")
			return false
	LapSpy_prop_anchor.lap("prop_anchor:68")
	return true

static func under_the_lid(holder: Node3D, field: CaveRoomField, facing: float) -> void:
	LapSpy_prop_anchor.lap("prop_anchor:71")
	if not field.rock.is_valid():
		LapSpy_prop_anchor.lap("prop_anchor:72")
		return
	LapSpy_prop_anchor.lap("prop_anchor:73")
	var toward: Vector3 = Basis(Vector3.UP, holder.rotation.y + deg_to_rad(facing)).z
	LapSpy_prop_anchor.lap("prop_anchor:74")
	var high: float = MapProps.extent_of(holder).size.y * holder.scale.y
	LapSpy_prop_anchor.lap("prop_anchor:75")
	var middle: Vector3 = holder.position + Vector3.UP * (high * 0.5)
	LapSpy_prop_anchor.lap("prop_anchor:76")
	if field.rock.call(field.to_rock * (middle + toward * field.clearest(middle, toward)), field.to_rock * (middle - toward * CaveRoomField.LOOK_MOST)) != null:
		LapSpy_prop_anchor.lap("prop_anchor:77")
		return
	LapSpy_prop_anchor.lap("prop_anchor:78")
	var at: Vector3 = holder.position + toward * LID_OUT
	LapSpy_prop_anchor.lap("prop_anchor:79")
	var floor: float = field.floor_at(at.x, at.z)
	LapSpy_prop_anchor.lap("prop_anchor:80")
	var low := Vector3(at.x, floor + LID_OUT, at.z)
	LapSpy_prop_anchor.lap("prop_anchor:81")
	var met: Variant = field.rock.call(field.to_rock * low, field.to_rock * Vector3(at.x, holder.position.y + high, at.z))
	LapSpy_prop_anchor.lap("prop_anchor:82")
	if met == null:
		LapSpy_prop_anchor.lap("prop_anchor:83")
		return
	LapSpy_prop_anchor.lap("prop_anchor:84")
	var lid: float = (field.to_rock.affine_inverse() * (met as Vector3)).y
	LapSpy_prop_anchor.lap("prop_anchor:85")
	if lid - high > floor:
		LapSpy_prop_anchor.lap("prop_anchor:86")
		Placement.hang_at(holder, lid - high)

static func meet_the_rock(holder: Node3D, anchor: String, room: MapRoomView, group: Node3D, facing: float = 0.0) -> void:
	LapSpy_prop_anchor.lap("prop_anchor:89")
	var field: CaveRoomField = CaveRoomField.of(room)
	LapSpy_prop_anchor.lap("prop_anchor:90")
	if field == null:
		LapSpy_prop_anchor.lap("prop_anchor:91")
		return
	LapSpy_prop_anchor.lap("prop_anchor:92")
	match anchor:
		"wall":
			LapSpy_prop_anchor.lap("prop_anchor:94")
			if holder.position.y > 0.0:
				LapSpy_prop_anchor.lap("prop_anchor:95")
				under_the_lid(holder, field, facing)
			LapSpy_prop_anchor.lap("prop_anchor:96")
			CaveWallArt.onto_rock(holder)
			LapSpy_prop_anchor.lap("prop_anchor:97")
			if holder.find_child("ArtOnRock*", true, false) == null:
				LapSpy_prop_anchor.lap("prop_anchor:98")
				hang_on_rock(holder, field, facing)
		"floor":
			LapSpy_prop_anchor.lap("prop_anchor:100")
			var from: Vector3 = holder.position
			LapSpy_prop_anchor.lap("prop_anchor:101")
			var clear: Vector3 = field.room_for(Vector3(from.x, 0.0, from.z), feet_of(holder))
			LapSpy_prop_anchor.lap("prop_anchor:102")
			move_over_ground(holder, clear, Placement.under_ground(room, group))

static func move_over_ground(holder: Node3D, to: Vector3, ground: Callable) -> void:
	LapSpy_prop_anchor.lap("prop_anchor:105")
	var from: Vector3 = holder.position
	LapSpy_prop_anchor.lap("prop_anchor:106")
	var rise: float = ground.call(to) - ground.call(from)
	LapSpy_prop_anchor.lap("prop_anchor:107")
	holder.position = Vector3(to.x, from.y + rise, to.z)

static func hang_on_rock(holder: Node3D, field: CaveRoomField, facing: float) -> void:
	LapSpy_prop_anchor.lap("prop_anchor:110")
	var toward: Vector3 = Basis(Vector3.UP, holder.rotation.y + deg_to_rad(facing)).z
	LapSpy_prop_anchor.lap("prop_anchor:111")
	var tangent := Vector3(toward.z, 0.0, -toward.x)
	LapSpy_prop_anchor.lap("prop_anchor:112")
	var extent: AABB = MapProps.extent_of(holder)
	LapSpy_prop_anchor.lap("prop_anchor:113")
	var low := Vector3.ONE * INF
	LapSpy_prop_anchor.lap("prop_anchor:114")
	var high := Vector3.ONE * -INF
	LapSpy_prop_anchor.lap("prop_anchor:115")
	for index: int in range(8):
		LapSpy_prop_anchor.lap("prop_anchor:116")
		var corner: Vector3 = holder.transform * extent.get_endpoint(index)
		LapSpy_prop_anchor.lap("prop_anchor:117")
		var seen := Vector3(corner.dot(tangent), corner.y, corner.dot(toward))
		LapSpy_prop_anchor.lap("prop_anchor:118")
		low = low.min(seen)
		LapSpy_prop_anchor.lap("prop_anchor:119")
		high = high.max(seen)
	LapSpy_prop_anchor.lap("prop_anchor:120")
	var back: Vector3 = tangent * ((low.x + high.x) * 0.5) + Vector3.UP * ((low.y + high.y) * 0.5) + toward * low.z
	LapSpy_prop_anchor.lap("prop_anchor:121")
	holder.position += toward * field.stand_off(back, toward, high.x - low.x, high.y - low.y)

static func feet_of(holder: Node3D) -> PackedVector2Array:
	LapSpy_prop_anchor.lap("prop_anchor:124")
	var extent: AABB = MapProps.extent_of(holder)
	LapSpy_prop_anchor.lap("prop_anchor:125")
	var feet := PackedVector2Array()
	LapSpy_prop_anchor.lap("prop_anchor:126")
	for share: Vector2 in [Vector2(0.5, 0.5), Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN]:
		LapSpy_prop_anchor.lap("prop_anchor:127")
		var foot: Vector3 = holder.basis * (extent.position + extent.size * Vector3(share.x, 0.0, share.y))
		LapSpy_prop_anchor.lap("prop_anchor:128")
		feet.append(Vector2(foot.x, foot.z))
	LapSpy_prop_anchor.lap("prop_anchor:129")
	return feet
