class_name HungOnRock
extends RefCounted
const LapSpy_hung_on_rock = preload("res://tools/lap_spy.gd")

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
	LapSpy_hung_on_rock.lap("hung_on_rock:17")
	return overlay != null and catalogue.room_table.has(id) and overlay.room_items(catalogue, id).any(
		func(item: Dictionary) -> bool: return _hangs(PropNames.kind_row(PropNames.kind_of(str(item["prop"])))))

static func _hangs(spec: Variant) -> bool:
	LapSpy_hung_on_rock.lap("hung_on_rock:21")
	if spec is Dictionary:
		LapSpy_hung_on_rock.lap("hung_on_rock:22")
		return (spec as Dictionary).has("hang") or (spec as Dictionary).values().any(_hangs)
	LapSpy_hung_on_rock.lap("hung_on_rock:23")
	return spec is Array and (spec as Array).any(_hangs)

static func note(holder: Node3D, slot: Dictionary) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:26")
	if slot.has("off_wall") and not slot.has("fresco") and not slot.has("wall_art"):
		LapSpy_hung_on_rock.lap("hung_on_rock:27")
		holder.set_meta(AGAINST, true)

static func set_on(thing: Node3D, host: Node3D) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:30")
	thing.set_meta(HOST, host)

static func hang(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:33")
	if holder == null or holder.has_meta("exact"):
		LapSpy_hung_on_rock.lap("hung_on_rock:34")
		return
	LapSpy_hung_on_rock.lap("hung_on_rock:35")
	var planned: Transform3D = holder.transform
	LapSpy_hung_on_rock.lap("hung_on_rock:36")
	_seat(holder, room, catalogue)
	LapSpy_hung_on_rock.lap("hung_on_rock:37")
	if holder.transform != planned:
		LapSpy_hung_on_rock.lap("hung_on_rock:38")
		_carry(holder, planned)

static func _carry(host: Node3D, from: Transform3D) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:41")
	var by: Transform3D = host.transform * from.affine_inverse()
	LapSpy_hung_on_rock.lap("hung_on_rock:42")
	for carried: Node3D in riding(host):
		LapSpy_hung_on_rock.lap("hung_on_rock:43")
		carried.transform = by * carried.transform
		LapSpy_hung_on_rock.lap("hung_on_rock:44")
		var held: HungSeat = HungSeat.kept(carried)
		LapSpy_hung_on_rock.lap("hung_on_rock:45")
		if held != null:
			LapSpy_hung_on_rock.lap("hung_on_rock:46")
			held.moved(carried)

static func riding(host: Node3D) -> Array[Node3D]:
	LapSpy_hung_on_rock.lap("hung_on_rock:49")
	var all: Array[Node3D] = []
	LapSpy_hung_on_rock.lap("hung_on_rock:50")
	if host.get_parent() == null:
		LapSpy_hung_on_rock.lap("hung_on_rock:51")
		return all
	LapSpy_hung_on_rock.lap("hung_on_rock:52")
	for thing: Node in host.get_parent().get_children():
		LapSpy_hung_on_rock.lap("hung_on_rock:53")
		if thing.has_meta(HOST) and thing.get_meta(HOST) == host:
			LapSpy_hung_on_rock.lap("hung_on_rock:54")
			all.append(thing as Node3D)
			LapSpy_hung_on_rock.lap("hung_on_rock:55")
			all.append_array(riding(thing as Node3D))
	LapSpy_hung_on_rock.lap("hung_on_rock:56")
	return all

static func _seat(holder: Node3D, room: MapRoomView, catalogue: MapCatalogue) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:59")
	var hung: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false).filter(
		func(node: Node) -> bool: return node.has_meta("hung"))
	LapSpy_hung_on_rock.lap("hung_on_rock:61")
	if hung.is_empty():
		LapSpy_hung_on_rock.lap("hung_on_rock:62")
		_stand_off(holder, room)
		LapSpy_hung_on_rock.lap("hung_on_rock:63")
		return
	LapSpy_hung_on_rock.lap("hung_on_rock:64")
	var job: CaveWebSeats = CaveWebSeats.of(room)
	LapSpy_hung_on_rock.lap("hung_on_rock:65")
	if job == null:
		LapSpy_hung_on_rock.lap("hung_on_rock:66")
		return
	LapSpy_hung_on_rock.lap("hung_on_rock:67")
	job.wait_done()
	LapSpy_hung_on_rock.lap("hung_on_rock:68")
	var children: Array[Node] = holder.get_children()
	LapSpy_hung_on_rock.lap("hung_on_rock:69")
	var stood: Array[Vector3] = _stood(children)
	LapSpy_hung_on_rock.lap("hung_on_rock:70")
	if not _fits(job, holder, hung, room, catalogue) and not _beside(job, holder, hung, room, catalogue, children, stood):
		LapSpy_hung_on_rock.lap("hung_on_rock:71")
		_put(children, stood)
		LapSpy_hung_on_rock.lap("hung_on_rock:72")
		_fits(job, holder, hung, room, catalogue, true)
	LapSpy_hung_on_rock.lap("hung_on_rock:73")
	_mounts(job, holder, holder.basis.z.normalized())
	LapSpy_hung_on_rock.lap("hung_on_rock:74")
	holder.set_meta("extent", MapProps.extent_of(holder))

static func _stand_off(holder: Node3D, room: MapRoomView) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:77")
	var field: CaveRoomField = CaveRoomField.of(room)
	LapSpy_hung_on_rock.lap("hung_on_rock:78")
	if field == null or not holder.has_meta(AGAINST):
		LapSpy_hung_on_rock.lap("hung_on_rock:79")
		return
	LapSpy_hung_on_rock.lap("hung_on_rock:80")
	var ground: Callable = Placement.under_ground(room, holder.get_parent() as Node3D)
	LapSpy_hung_on_rock.lap("hung_on_rock:81")
	var planned: Transform3D = holder.transform
	LapSpy_hung_on_rock.lap("hung_on_rock:82")
	if not _off_rock(holder, field, ground):
		LapSpy_hung_on_rock.lap("hung_on_rock:83")
		return
	LapSpy_hung_on_rock.lap("hung_on_rock:84")
	var held: HungSeat = HungSeat.of(holder)
	LapSpy_hung_on_rock.lap("hung_on_rock:85")
	if held == null:
		LapSpy_hung_on_rock.lap("hung_on_rock:86")
		return
	LapSpy_hung_on_rock.lap("hung_on_rock:87")
	if held.stands(room, holder):
		LapSpy_hung_on_rock.lap("hung_on_rock:88")
		held.moved(holder)
		LapSpy_hung_on_rock.lap("hung_on_rock:89")
		return
	LapSpy_hung_on_rock.lap("hung_on_rock:90")
	holder.transform = planned
	LapSpy_hung_on_rock.lap("hung_on_rock:91")
	var others: Array[Vector3] = held.others()
	LapSpy_hung_on_rock.lap("hung_on_rock:92")
	_along(holder, held, room, ground, func() -> bool:
		_off_rock(holder, field, ground)
		return held.stands_beside(room, holder, others))

static func _off_rock(holder: Node3D, field: CaveRoomField, ground: Callable) -> bool:
	LapSpy_hung_on_rock.lap("hung_on_rock:97")
	var from: Vector3 = holder.position
	LapSpy_hung_on_rock.lap("hung_on_rock:98")
	PropAnchor.hang_on_rock(holder, field, 0.0)
	LapSpy_hung_on_rock.lap("hung_on_rock:99")
	var to: Vector3 = holder.position
	LapSpy_hung_on_rock.lap("hung_on_rock:100")
	holder.position = from
	LapSpy_hung_on_rock.lap("hung_on_rock:101")
	PropAnchor.move_over_ground(holder, to, ground)
	LapSpy_hung_on_rock.lap("hung_on_rock:102")
	return not to.is_equal_approx(from)

static func _fits(job: CaveWebSeats, holder: Node3D, hung: Array[Node], room: MapRoomView, catalogue: MapCatalogue,
		every_part: bool = false) -> bool:
	LapSpy_hung_on_rock.lap("hung_on_rock:106")
	var ways: Array[Vector3] = [holder.basis.z.normalized(), -room.normals[PropSlots.nearest_side(room, holder.position)]]
	LapSpy_hung_on_rock.lap("hung_on_rock:107")
	var reached: bool = PropSlots.reaches_way(catalogue, room, holder)
	LapSpy_hung_on_rock.lap("hung_on_rock:108")
	var fits: bool = true
	LapSpy_hung_on_rock.lap("hung_on_rock:109")
	var field: CaveRoomField = CaveRoomField.of(room)
	LapSpy_hung_on_rock.lap("hung_on_rock:110")
	var parts: Array[Array] = _parts(holder, hung)
	LapSpy_hung_on_rock.lap("hung_on_rock:111")
	for index: int in range(parts.size()):
		LapSpy_hung_on_rock.lap("hung_on_rock:112")
		var part: Array[Node] = parts[index]
		LapSpy_hung_on_rock.lap("hung_on_rock:113")
		if field != null and holder.has_meta(AGAINST):
			LapSpy_hung_on_rock.lap("hung_on_rock:114")
			var seat: Vector3 = _field_seat(field, holder, hung[index] as MeshInstance3D, ways[0])
			LapSpy_hung_on_rock.lap("hung_on_rock:115")
			if not seat.is_zero_approx():
				LapSpy_hung_on_rock.lap("hung_on_rock:116")
				_move(holder, part, seat)
				LapSpy_hung_on_rock.lap("hung_on_rock:117")
				if not reached and PropSlots.reaches_way(catalogue, room, holder):
					LapSpy_hung_on_rock.lap("hung_on_rock:118")
					_move(holder, part, -seat)
		LapSpy_hung_on_rock.lap("hung_on_rock:119")
		for way: Vector3 in ways:
			LapSpy_hung_on_rock.lap("hung_on_rock:120")
			var by := Vector3.ZERO
			LapSpy_hung_on_rock.lap("hung_on_rock:121")
			for step: int in range(STEPS):
				LapSpy_hung_on_rock.lap("hung_on_rock:122")
				var next: Vector3 = way * _shift(job, holder, part, way)
				LapSpy_hung_on_rock.lap("hung_on_rock:123")
				if next.is_zero_approx():
					LapSpy_hung_on_rock.lap("hung_on_rock:124")
					break
				LapSpy_hung_on_rock.lap("hung_on_rock:125")
				_move(holder, part, next)
				LapSpy_hung_on_rock.lap("hung_on_rock:126")
				by += next
			LapSpy_hung_on_rock.lap("hung_on_rock:127")
			if by.is_zero_approx():
				LapSpy_hung_on_rock.lap("hung_on_rock:128")
				break
			LapSpy_hung_on_rock.lap("hung_on_rock:129")
			if reached or not PropSlots.reaches_way(catalogue, room, holder):
				LapSpy_hung_on_rock.lap("hung_on_rock:130")
				for node: Node in part:
					LapSpy_hung_on_rock.lap("hung_on_rock:131")
					node.set_meta(SHIFT, by)
				LapSpy_hung_on_rock.lap("hung_on_rock:132")
				break
			LapSpy_hung_on_rock.lap("hung_on_rock:133")
			_move(holder, part, -by)
		LapSpy_hung_on_rock.lap("hung_on_rock:134")
		fits = fits and _held(job, holder, part, ways[0])
		LapSpy_hung_on_rock.lap("hung_on_rock:135")
		if not fits and not every_part:
			LapSpy_hung_on_rock.lap("hung_on_rock:136")
			return false
	LapSpy_hung_on_rock.lap("hung_on_rock:137")
	return fits

static func _field_seat(field: CaveRoomField, holder: Node3D, mesh: MeshInstance3D, out: Vector3) -> Vector3:
	LapSpy_hung_on_rock.lap("hung_on_rock:140")
	var box: AABB = _box_in(holder, mesh)
	LapSpy_hung_on_rock.lap("hung_on_rock:141")
	var back: Vector3 = holder.transform * Vector3(box.get_center().x, 0.0, box.position.z)
	LapSpy_hung_on_rock.lap("hung_on_rock:142")
	var depth: float = field.depth_at(back.x, back.z)
	LapSpy_hung_on_rock.lap("hung_on_rock:143")
	if depth >= 0.0:
		LapSpy_hung_on_rock.lap("hung_on_rock:144")
		return Vector3.ZERO
	LapSpy_hung_on_rock.lap("hung_on_rock:145")
	var reach: float = (holder.position - back).dot(out)
	LapSpy_hung_on_rock.lap("hung_on_rock:146")
	var run: float = 0.0
	LapSpy_hung_on_rock.lap("hung_on_rock:147")
	while run < reach:
		LapSpy_hung_on_rock.lap("hung_on_rock:148")
		var next: float = minf(run + CaveRoomField.WALL_STEP, reach)
		LapSpy_hung_on_rock.lap("hung_on_rock:149")
		var at: Vector3 = back + out * next
		LapSpy_hung_on_rock.lap("hung_on_rock:150")
		var ahead: float = field.depth_at(at.x, at.z)
		LapSpy_hung_on_rock.lap("hung_on_rock:151")
		if ahead >= 0.0:
			LapSpy_hung_on_rock.lap("hung_on_rock:152")
			var wall: float = lerpf(run, next, -depth / (ahead - depth))
			LapSpy_hung_on_rock.lap("hung_on_rock:153")
			return out * (wall + PropSlots.HANG_GAP)
		LapSpy_hung_on_rock.lap("hung_on_rock:154")
		depth = ahead
		LapSpy_hung_on_rock.lap("hung_on_rock:155")
		run = next
	LapSpy_hung_on_rock.lap("hung_on_rock:156")
	return Vector3.ZERO

static func _held(job: CaveWebSeats, holder: Node3D, part: Array[Node], way: Vector3) -> bool:
	LapSpy_hung_on_rock.lap("hung_on_rock:159")
	var meshes: Array[MeshInstance3D] = _hung_in(part)
	LapSpy_hung_on_rock.lap("hung_on_rock:160")
	return _head_in(job, holder, meshes, way) <= 0.0 and _proudest(job, holder, meshes, way, -FLOATING) >= -FLOATING

static func _beside(job: CaveWebSeats, holder: Node3D, hung: Array[Node], room: MapRoomView, catalogue: MapCatalogue,
		children: Array[Node], stood: Array[Vector3]) -> bool:
	LapSpy_hung_on_rock.lap("hung_on_rock:164")
	var held: HungSeat = HungSeat.of(holder)
	LapSpy_hung_on_rock.lap("hung_on_rock:165")
	if CaveRoomField.of(room) == null or held == null:
		LapSpy_hung_on_rock.lap("hung_on_rock:166")
		return false
	LapSpy_hung_on_rock.lap("hung_on_rock:167")
	return _along(holder, held, room, Placement.under_ground(room, holder.get_parent() as Node3D), func() -> bool:
		_put(children, stood)
		return not PropSlots.reaches_way(catalogue, room, holder) and _fits(job, holder, hung, room, catalogue) \
			and not PropSlots.reaches_way(catalogue, room, holder))

static func _along(holder: Node3D, held: HungSeat, room: MapRoomView, ground: Callable, fits: Callable) -> bool:
	LapSpy_hung_on_rock.lap("hung_on_rock:173")
	var field: CaveRoomField = CaveRoomField.of(room)
	LapSpy_hung_on_rock.lap("hung_on_rock:174")
	var from: Transform3D = holder.transform
	LapSpy_hung_on_rock.lap("hung_on_rock:175")
	var level: float = ground.call(from.origin)
	LapSpy_hung_on_rock.lap("hung_on_rock:176")
	var keep: float = field.depth_at(from.origin.x, from.origin.z)
	LapSpy_hung_on_rock.lap("hung_on_rock:177")
	var others: Array[Vector3] = held.others()
	LapSpy_hung_on_rock.lap("hung_on_rock:178")
	var ends: Array[Vector3] = [from.origin, from.origin]
	LapSpy_hung_on_rock.lap("hung_on_rock:179")
	for step: int in range(BESIDE * 2):
		LapSpy_hung_on_rock.lap("hung_on_rock:180")
		var turn: int = step % 2
		LapSpy_hung_on_rock.lap("hung_on_rock:181")
		if ends[turn] == Vector3.INF:
			LapSpy_hung_on_rock.lap("hung_on_rock:182")
			continue
		LapSpy_hung_on_rock.lap("hung_on_rock:183")
		var seat: Vector3 = field.along_wall(ends[turn], 1.0 - 2.0 * turn, PropSlots.SEAT_STEP, keep)
		LapSpy_hung_on_rock.lap("hung_on_rock:184")
		ends[turn] = seat
		LapSpy_hung_on_rock.lap("hung_on_rock:185")
		if seat == Vector3.INF or not held.free_at(room, seat, others):
			LapSpy_hung_on_rock.lap("hung_on_rock:186")
			continue
		LapSpy_hung_on_rock.lap("hung_on_rock:187")
		var out: Vector3 = field.into(seat.x, seat.z)
		LapSpy_hung_on_rock.lap("hung_on_rock:188")
		holder.position = Vector3(seat.x, from.origin.y + float(ground.call(seat)) - level, seat.z)
		LapSpy_hung_on_rock.lap("hung_on_rock:189")
		holder.rotation.y = atan2(out.x, out.z)
		LapSpy_hung_on_rock.lap("hung_on_rock:190")
		if fits.call():
			LapSpy_hung_on_rock.lap("hung_on_rock:191")
			held.moved(holder)
			LapSpy_hung_on_rock.lap("hung_on_rock:192")
			return true
	LapSpy_hung_on_rock.lap("hung_on_rock:193")
	holder.transform = from
	LapSpy_hung_on_rock.lap("hung_on_rock:194")
	return false

static func _stood(children: Array[Node]) -> Array[Vector3]:
	LapSpy_hung_on_rock.lap("hung_on_rock:197")
	var at: Array[Vector3] = []
	LapSpy_hung_on_rock.lap("hung_on_rock:198")
	for child: Node in children:
		LapSpy_hung_on_rock.lap("hung_on_rock:199")
		at.append((child as Node3D).position if child is Node3D else Vector3.ZERO)
	LapSpy_hung_on_rock.lap("hung_on_rock:200")
	return at

static func _put(children: Array[Node], stood: Array[Vector3]) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:203")
	for index: int in range(children.size()):
		LapSpy_hung_on_rock.lap("hung_on_rock:204")
		if children[index] is Node3D:
			LapSpy_hung_on_rock.lap("hung_on_rock:205")
			(children[index] as Node3D).position = stood[index]
		LapSpy_hung_on_rock.lap("hung_on_rock:206")
		children[index].remove_meta(SHIFT)

static func _parts(holder: Node3D, hung: Array[Node]) -> Array[Array]:
	LapSpy_hung_on_rock.lap("hung_on_rock:209")
	var parts: Array[Array] = []
	LapSpy_hung_on_rock.lap("hung_on_rock:210")
	if hung.size() == 1:
		LapSpy_hung_on_rock.lap("hung_on_rock:211")
		parts.append(holder.get_children())
		LapSpy_hung_on_rock.lap("hung_on_rock:212")
		return parts
	LapSpy_hung_on_rock.lap("hung_on_rock:213")
	for mesh: Node3D in hung:
		LapSpy_hung_on_rock.lap("hung_on_rock:214")
		var part: Array[Node] = [mesh]
		LapSpy_hung_on_rock.lap("hung_on_rock:215")
		part.append_array(holder.get_children().filter(func(node: Node) -> bool:
			return node.name.begins_with("Mount") and is_equal_approx((node as Node3D).position.x, mesh.position.x)))
		LapSpy_hung_on_rock.lap("hung_on_rock:217")
		parts.append(part)
	LapSpy_hung_on_rock.lap("hung_on_rock:218")
	return parts

static func _shift(job: CaveWebSeats, holder: Node3D, part: Array[Node], way: Vector3) -> float:
	LapSpy_hung_on_rock.lap("hung_on_rock:221")
	var meshes: Array[MeshInstance3D] = _hung_in(part)
	LapSpy_hung_on_rock.lap("hung_on_rock:222")
	var covered: bool = _head_in(job, holder, meshes, way) > COVERED
	LapSpy_hung_on_rock.lap("hung_on_rock:223")
	var most: float = _proudest(job, holder, meshes, way, INF if covered else -FLOATING)
	LapSpy_hung_on_rock.lap("hung_on_rock:224")
	if most == -INF or not (covered and most > 0.0 or most < -FLOATING):
		LapSpy_hung_on_rock.lap("hung_on_rock:225")
		return 0.0
	LapSpy_hung_on_rock.lap("hung_on_rock:226")
	return most - SUNK

static func _hung_in(part: Array[Node]) -> Array[MeshInstance3D]:
	LapSpy_hung_on_rock.lap("hung_on_rock:229")
	var meshes: Array[MeshInstance3D] = []
	LapSpy_hung_on_rock.lap("hung_on_rock:230")
	for child: Node in part:
		LapSpy_hung_on_rock.lap("hung_on_rock:231")
		var nodes: Array[Node] = child.find_children("*", "MeshInstance3D", true, false)
		LapSpy_hung_on_rock.lap("hung_on_rock:232")
		nodes.append(child)
		LapSpy_hung_on_rock.lap("hung_on_rock:233")
		for node: Node in nodes:
			LapSpy_hung_on_rock.lap("hung_on_rock:234")
			var mesh := node as MeshInstance3D
			LapSpy_hung_on_rock.lap("hung_on_rock:235")
			if mesh != null and mesh.has_meta("hung"):
				LapSpy_hung_on_rock.lap("hung_on_rock:236")
				meshes.append(mesh)
	LapSpy_hung_on_rock.lap("hung_on_rock:237")
	return meshes

static func _box_in(holder: Node3D, mesh: MeshInstance3D) -> AABB:
	LapSpy_hung_on_rock.lap("hung_on_rock:240")
	return NatureMeshes.relative_transform(mesh, holder) * mesh.mesh.get_aabb()

static func _head_in(job: CaveWebSeats, holder: Node3D, meshes: Array[MeshInstance3D], way: Vector3) -> float:
	LapSpy_hung_on_rock.lap("hung_on_rock:243")
	var head_in: float = -INF
	LapSpy_hung_on_rock.lap("hung_on_rock:244")
	for mesh: MeshInstance3D in meshes:
		LapSpy_hung_on_rock.lap("hung_on_rock:245")
		var flames: Array[Node] = mesh.find_children("*", "FireView", true, false)
		LapSpy_hung_on_rock.lap("hung_on_rock:246")
		var head: Vector3 = _box_in(holder, mesh).get_center() if flames.is_empty() \
			else NatureMeshes.relative_transform(flames[0] as Node3D, holder).origin
		LapSpy_hung_on_rock.lap("hung_on_rock:248")
		head_in = maxf(head_in, job.proud(holder.transform * head, way))
	LapSpy_hung_on_rock.lap("hung_on_rock:249")
	return head_in

static func _proudest(job: CaveWebSeats, holder: Node3D, meshes: Array[MeshInstance3D], way: Vector3, enough: float) -> float:
	LapSpy_hung_on_rock.lap("hung_on_rock:252")
	var most: float = -INF
	LapSpy_hung_on_rock.lap("hung_on_rock:253")
	for mesh: MeshInstance3D in meshes:
		LapSpy_hung_on_rock.lap("hung_on_rock:254")
		var box: AABB = _box_in(holder, mesh)
		LapSpy_hung_on_rock.lap("hung_on_rock:255")
		for u: float in ACROSS:
			LapSpy_hung_on_rock.lap("hung_on_rock:256")
			for v: float in UP:
				LapSpy_hung_on_rock.lap("hung_on_rock:257")
				most = maxf(most, job.proud(holder.transform * (box.position + Vector3(box.size.x * u, box.size.y * v, 0.0)), way))
				LapSpy_hung_on_rock.lap("hung_on_rock:258")
				if most >= enough:
					LapSpy_hung_on_rock.lap("hung_on_rock:259")
					return most
	LapSpy_hung_on_rock.lap("hung_on_rock:260")
	return most

static func _move(holder: Node3D, part: Array[Node], by: Vector3) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:263")
	var local: Vector3 = holder.basis.inverse() * by
	LapSpy_hung_on_rock.lap("hung_on_rock:264")
	for child: Node in part:
		LapSpy_hung_on_rock.lap("hung_on_rock:265")
		if child is Node3D:
			LapSpy_hung_on_rock.lap("hung_on_rock:266")
			(child as Node3D).position += local

static func _mounts(job: CaveWebSeats, holder: Node3D, out: Vector3) -> void:
	LapSpy_hung_on_rock.lap("hung_on_rock:269")
	var plates: Array[Node] = holder.get_children().filter(
		func(node: Node) -> bool: return node.name.begins_with("Mount") and not node.name.begins_with("MountArm"))
	LapSpy_hung_on_rock.lap("hung_on_rock:271")
	for node: MeshInstance3D in plates:
		LapSpy_hung_on_rock.lap("hung_on_rock:272")
		var back: float = job.proud(holder.transform * node.position, out)
		LapSpy_hung_on_rock.lap("hung_on_rock:273")
		if back == -INF or absf(back + PLATE_OFF) <= FLOATING:
			LapSpy_hung_on_rock.lap("hung_on_rock:274")
			continue
		LapSpy_hung_on_rock.lap("hung_on_rock:275")
		var was: float = node.position.z
		LapSpy_hung_on_rock.lap("hung_on_rock:276")
		node.position.z += (back + PLATE_OFF) / holder.scale.z
		LapSpy_hung_on_rock.lap("hung_on_rock:277")
		for other: Node in holder.get_children():
			LapSpy_hung_on_rock.lap("hung_on_rock:278")
			var arm := other as MeshInstance3D
			LapSpy_hung_on_rock.lap("hung_on_rock:279")
			if arm == null or not arm.name.begins_with("MountArm") \
					or not is_equal_approx(arm.position.x, node.position.x) or absf(arm.position.y - node.position.y) > 0.1:
				LapSpy_hung_on_rock.lap("hung_on_rock:281")
				continue
			LapSpy_hung_on_rock.lap("hung_on_rock:282")
			var size: Vector3 = arm.mesh.get_aabb().size
			LapSpy_hung_on_rock.lap("hung_on_rock:283")
			var end: float = arm.position.z + size.z * 0.5
			LapSpy_hung_on_rock.lap("hung_on_rock:284")
			var start: float = arm.position.z - size.z * 0.5 + node.position.z - was
			LapSpy_hung_on_rock.lap("hung_on_rock:285")
			var reach: float = maxf(end - start, 0.1)
			LapSpy_hung_on_rock.lap("hung_on_rock:286")
			arm.mesh = MaterialLibrary.shapes().box(Vector3(size.x, size.y, reach))
			LapSpy_hung_on_rock.lap("hung_on_rock:287")
			arm.position.z = end - reach * 0.5
