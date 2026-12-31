class_name HungOnRock
extends RefCounted

const SHIFT: StringName = &"rock_shift"
const AGAINST: StringName = &"against_rock"
const HOST: StringName = &"set_on_host"
const COVERED: float = -0.08
const FLOATING: float = 0.08
const SUNK: float = 0.02
const PLATE_OFF: float = 0.02
const STEPS: int = 3
const ACROSS: Array[float] = [0.1, 0.3, 0.5, 0.7, 0.9]
const BESIDE: int = 20
const UP: Array[float] = [0.1, 0.3, 0.5, 0.7, 0.9, 1.0]

static func wanted(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	return overlay != null and catalogue.room_table.has(id) and overlay.room_items(catalogue, id).any(
		func(item: Dictionary) -> bool: return _hangs(PropNames.kind_row(PropNames.kind_of(str(item["prop"])))))

static func _hangs(spec: Variant) -> bool:
	if spec is Dictionary:
		return (spec as Dictionary).has("hang") or (spec as Dictionary).values().any(_hangs)
	return spec is Array and (spec as Array).any(_hangs)

static func note(holder: Node3D, slot: Dictionary) -> void:
	if slot.has("off_wall") and not slot.has("fresco") and not slot.has("wall_art"):
		holder.set_meta(AGAINST, true)

static func set_on(thing: Node3D, host: Node3D) -> void:
	thing.set_meta(HOST, host)

static func hang(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue) -> void:
	if holder == null or holder.has_meta("exact"):
		return
	var planned: Transform3D = holder.transform
	_seat(holder, room, catalogue)
	if holder.transform != planned:
		_carry(holder, planned)

static func _carry(host: Node3D, from: Transform3D) -> void:
	var by: Transform3D = host.transform * from.affine_inverse()
	for carried: Node3D in riding(host):
		carried.transform = by * carried.transform
		var held: HungSeat = HungSeat.kept(carried)
		if held != null:
			held.moved(carried)

static func riding(host: Node3D) -> Array[Node3D]:
	var all: Array[Node3D] = []
	if host.get_parent() == null:
		return all
	for thing: Node in host.get_parent().get_children():
		if thing.has_meta(HOST) and thing.get_meta(HOST) == host:
			all.append(thing as Node3D)
			all.append_array(riding(thing as Node3D))
	return all

static func _seat(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue) -> void:
	var hung: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false).filter(
		func(node: Node) -> bool: return node.has_meta("hung"))
	if hung.is_empty():
		_stand_off(holder, room)
		return
	var job: CaveWebSeats = CaveWebSeats.of(room)
	if job == null:
		return
	job.wait_done()
	var children: Array[Node] = holder.get_children()
	var stood: Array[Vector3] = _stood(children)
	if not _fits(job, holder, hung, room, catalogue) and not _beside(job, holder, hung, room, catalogue, children, stood):
		_put(children, stood)
		_fits(job, holder, hung, room, catalogue, true)
	_mounts(job, holder, holder.basis.z.normalized())
	holder.set_meta("extent", MapProps.extent_of(holder))

static func _stand_off(holder: Node3D, room: MapRoomView) -> void:
	var field: CaveRoomField = CaveRoomField.of(room)
	if field == null or not holder.has_meta(AGAINST):
		return
	var ground: Callable = Placement.under_ground(room, holder.get_parent() as Node3D)
	var planned: Transform3D = holder.transform
	if not _off_rock(holder, field, ground):
		return
	var held: HungSeat = HungSeat.of(holder)
	if held == null:
		return
	if held.stands(room, holder):
		held.moved(holder)
		return
	holder.transform = planned
	var others: Array[Vector3] = held.others()
	_along(holder, held, room, ground, func() -> bool:
		_off_rock(holder, field, ground)
		return held.stands_beside(room, holder, others))

static func _off_rock(holder: Node3D, field: CaveRoomField, ground: Callable) -> bool:
	var from: Vector3 = holder.position
	PropAnchor.hang_on_rock(holder, field, 0.0)
	var to: Vector3 = holder.position
	holder.position = from
	PropAnchor.move_over_ground(holder, to, ground)
	return not to.is_equal_approx(from)

static func _fits(job: CaveWebSeats, holder: Node3D, hung: Array[Node], room: MapRoomView, catalogue: MapCatalogue,
		every_part: bool = false) -> bool:
	var ways: Array[Vector3] = [holder.basis.z.normalized(), -room.normals[PropSlots.nearest_side(room, holder.position)]]
	var reached: bool = PropSlots.reaches_way(catalogue, room, holder)
	var fits: bool = true
	var field: CaveRoomField = CaveRoomField.of(room)
	var parts: Array[Array] = _parts(holder, hung)
	for index: int in range(parts.size()):
		var part: Array[Node] = parts[index]
		if field != null and holder.has_meta(AGAINST):
			var seat: Vector3 = _field_seat(field, holder, hung[index] as MeshInstance3D, ways[0])
			if not seat.is_zero_approx():
				_move(holder, part, seat)
				if not reached and PropSlots.reaches_way(catalogue, room, holder):
					_move(holder, part, -seat)
		for way: Vector3 in ways:
			var by := Vector3.ZERO
			for step: int in range(STEPS):
				var next: Vector3 = way * _shift(job, holder, part, way)
				if next.is_zero_approx():
					break
				_move(holder, part, next)
				by += next
			if by.is_zero_approx():
				break
			if reached or not PropSlots.reaches_way(catalogue, room, holder):
				for node: Node in part:
					node.set_meta(SHIFT, by)
				break
			_move(holder, part, -by)
		fits = fits and _held(job, holder, part, ways[0])
		if not fits and not every_part:
			return false
	return fits

static func _field_seat(field: CaveRoomField, holder: Node3D, mesh: MeshInstance3D, out: Vector3) -> Vector3:
	var box: AABB = _box_in(holder, mesh)
	var back: Vector3 = holder.transform * Vector3(box.get_center().x, 0.0, box.position.z)
	var depth: float = field.depth_at(back.x, back.z)
	if depth >= 0.0:
		return Vector3.ZERO
	var reach: float = (holder.position - back).dot(out)
	var run: float = 0.0
	while run < reach:
		var next: float = minf(run + CaveRoomField.WALL_STEP, reach)
		var at: Vector3 = back + out * next
		var ahead: float = field.depth_at(at.x, at.z)
		if ahead >= 0.0:
			var wall: float = lerpf(run, next, -depth / (ahead - depth))
			return out * (wall + PropSlots.HANG_GAP)
		depth = ahead
		run = next
	return Vector3.ZERO

static func _held(job: CaveWebSeats, holder: Node3D, part: Array[Node], way: Vector3) -> bool:
	var meshes: Array[MeshInstance3D] = _hung_in(part)
	return _head_in(job, holder, meshes, way) <= 0.0 and _proudest(job, holder, meshes, way, -FLOATING) >= -FLOATING

static func _beside(job: CaveWebSeats, holder: Node3D, hung: Array[Node], room: MapRoomView, catalogue: MapCatalogue,
		children: Array[Node], stood: Array[Vector3]) -> bool:
	var held: HungSeat = HungSeat.of(holder)
	if CaveRoomField.of(room) == null or held == null:
		return false
	return _along(holder, held, room, Placement.under_ground(room, holder.get_parent() as Node3D), func() -> bool:
		_put(children, stood)
		return not PropSlots.reaches_way(catalogue, room, holder) and _fits(job, holder, hung, room, catalogue) \
			and not PropSlots.reaches_way(catalogue, room, holder))

static func _along(holder: Node3D, held: HungSeat, room: MapRoomView, ground: Callable, fits: Callable) -> bool:
	var field: CaveRoomField = CaveRoomField.of(room)
	var from: Transform3D = holder.transform
	var level: float = ground.call(from.origin)
	var keep: float = field.depth_at(from.origin.x, from.origin.z)
	var others: Array[Vector3] = held.others()
	var ends: Array[Vector3] = [from.origin, from.origin]
	for step: int in range(BESIDE * 2):
		var turn: int = step % 2
		if ends[turn] == Vector3.INF:
			continue
		var seat: Vector3 = field.along_wall(ends[turn], 1.0 - 2.0 * turn, PropSlots.SEAT_STEP, keep)
		ends[turn] = seat
		if seat == Vector3.INF or not held.free_at(room, seat, others):
			continue
		var out: Vector3 = field.into(seat.x, seat.z)
		holder.position = Vector3(seat.x, from.origin.y + float(ground.call(seat)) - level, seat.z)
		holder.rotation.y = atan2(out.x, out.z)
		if fits.call():
			held.moved(holder)
			return true
	holder.transform = from
	return false

static func _stood(children: Array[Node]) -> Array[Vector3]:
	var at: Array[Vector3] = []
	for child: Node in children:
		at.append((child as Node3D).position if child is Node3D else Vector3.ZERO)
	return at

static func _put(children: Array[Node], stood: Array[Vector3]) -> void:
	for index: int in range(children.size()):
		if children[index] is Node3D:
			(children[index] as Node3D).position = stood[index]
		children[index].remove_meta(SHIFT)

static func _parts(holder: Node3D, hung: Array[Node]) -> Array[Array]:
	var parts: Array[Array] = []
	if hung.size() == 1:
		parts.append(holder.get_children())
		return parts
	for mesh: Node3D in hung:
		var part: Array[Node] = [mesh]
		part.append_array(holder.get_children().filter(func(node: Node) -> bool:
			return node.name.begins_with("Mount") and is_equal_approx((node as Node3D).position.x, mesh.position.x)))
		parts.append(part)
	return parts

static func _shift(job: CaveWebSeats, holder: Node3D, part: Array[Node], way: Vector3) -> float:
	var meshes: Array[MeshInstance3D] = _hung_in(part)
	var covered: bool = _head_in(job, holder, meshes, way) > COVERED
	var most: float = _proudest(job, holder, meshes, way, INF if covered else -FLOATING)
	if most == -INF or not (covered and most > 0.0 or most < -FLOATING):
		return 0.0
	return most - SUNK

static func _hung_in(part: Array[Node]) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	for child: Node in part:
		var nodes: Array[Node] = child.find_children("*", "MeshInstance3D", true, false)
		nodes.append(child)
		for node: Node in nodes:
			var mesh := node as MeshInstance3D
			if mesh != null and mesh.has_meta("hung"):
				meshes.append(mesh)
	return meshes

static func _box_in(holder: Node3D, mesh: MeshInstance3D) -> AABB:
	return NatureMeshes.relative_transform(mesh, holder) * mesh.mesh.get_aabb()

static func _head_in(job: CaveWebSeats, holder: Node3D, meshes: Array[MeshInstance3D], way: Vector3) -> float:
	var head_in: float = -INF
	for mesh: MeshInstance3D in meshes:
		var flames: Array[Node] = mesh.find_children("*", "FireView", true, false)
		var head: Vector3 = _box_in(holder, mesh).get_center() if flames.is_empty() \
			else NatureMeshes.relative_transform(flames[0] as Node3D, holder).origin
		head_in = maxf(head_in, job.proud(holder.transform * head, way))
	return head_in

static func _proudest(job: CaveWebSeats, holder: Node3D, meshes: Array[MeshInstance3D], way: Vector3, enough: float) -> float:
	var most: float = -INF
	for mesh: MeshInstance3D in meshes:
		var box: AABB = _box_in(holder, mesh)
		for u: float in ACROSS:
			for v: float in UP:
				most = maxf(most, job.proud(holder.transform * (box.position + Vector3(box.size.x * u, box.size.y * v, 0.0)), way))
				if most >= enough:
					return most
	return most

static func _move(holder: Node3D, part: Array[Node], by: Vector3) -> void:
	var local: Vector3 = holder.basis.inverse() * by
	for child: Node in part:
		if child is Node3D:
			(child as Node3D).position += local

static func _mounts(job: CaveWebSeats, holder: Node3D, out: Vector3) -> void:
	var plates: Array[Node] = holder.get_children().filter(
		func(node: Node) -> bool: return node.name.begins_with("Mount") and not node.name.begins_with("MountArm"))
	for node: MeshInstance3D in plates:
		var back: float = job.proud(holder.transform * node.position, out)
		if back == -INF or absf(back + PLATE_OFF) <= FLOATING:
			continue
		var was: float = node.position.z
		node.position.z += (back + PLATE_OFF) / holder.scale.z
		for other: Node in holder.get_children():
			var arm := other as MeshInstance3D
			if arm == null or not arm.name.begins_with("MountArm") \
					or not is_equal_approx(arm.position.x, node.position.x) or absf(arm.position.y - node.position.y) > 0.1:
				continue
			var size: Vector3 = arm.mesh.get_aabb().size
			var end: float = arm.position.z + size.z * 0.5
			var start: float = arm.position.z - size.z * 0.5 + node.position.z - was
			var reach: float = maxf(end - start, 0.1)
			arm.mesh = MaterialLibrary.shapes().box(Vector3(size.x, size.y, reach))
			arm.position.z = end - reach * 0.5
