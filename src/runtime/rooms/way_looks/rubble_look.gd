class_name WayRubbleLook
extends RefCounted

const MODEL: String = "res://assets/props/meshy-cave-formations/Cave_Rubble_Collapse.glb"
const LIP: float = 0.3
const DEPTH: float = 1.1
const MAX_DEPTH: float = 2.0
const DEPTH_RATIO: float = 0.38
const SINK: float = 0.9
const TINT: float = 1.05
const LIFT: float = 0.02
const TALL: float = 3.0
const WIDEN: float = 0.12
const FOOT_STONES: int = 5
const SHOULDER_DEPTH: float = 0.7
const STONE_SIZE := Vector2(0.75, 1.35)
const PILE: String = "DoorPile"
const PILE_GROUND: int = 6
const PILE_LEAST: float = 0.6
const PILE_HIGH: float = 0.75
const PILE_SUNK: float = 0.12
const PILE_REST: float = 0.3
const PILE_BACK: float = 0.45
const PILE_SPOT: float = 0.3
const PILE_WIDE: float = 5.0
const PILE_TOUCH: float = 0.4
const LANE: float = 0.7
const ROLL_CLEAR: float = 0.05
const ROLL_STEP: float = 0.25
const REST_BACK: float = 3.0
const REST_ROUND: int = 8
const REST_SLACK: float = 0.25

static func hang(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, clear: Vector3, colour: Color, face: int = 0,
		catalogue: MapCatalogue = null, one_stone: bool = false) -> bool:
	var mesh: Mesh = model()
	if mesh == null:
		return false
	var box: AABB = mesh.get_aabb()
	var half: float = clear.x + LIP + WIDEN * maxf(clear.y - TALL, 0.0)
	var ground: float = lowest_floor(view, holder, turn, half) - SINK
	var tall: float = clear.y + LIP - ground
	var depth: float = clampf(tall * DEPTH_RATIO, DEPTH, MAX_DEPTH)
	var stretch := Vector3(2.0 * half / box.size.x, tall / box.size.y, depth / box.size.z)
	var rock: Material = tinted(mesh, colour)
	var leaf := MeshInstance3D.new()
	leaf.name = WayLooks.PIECE
	leaf.mesh = mesh
	leaf.material_override = rock
	leaf.set_meta("opaque_material", rock)
	leaf.set_meta("made", "rock")
	holder.add_child(leaf)
	var foot := Vector3(box.get_center().x, box.position.y, box.position.z)
	if face == 0:
		var twin := MeshInstance3D.new()
		twin.name = "DoorHeap"
		twin.mesh = mesh
		twin.material_override = rock
		twin.set_meta("opaque_material", rock)
		twin.transform = Transform3D(Basis(Vector3.UP, PI), Vector3(2.0 * foot.x, 0.0, 2.0 * foot.z))
		leaf.add_child(twin, true)
	else:
		var shoulder := MeshInstance3D.new()
		shoulder.name = "DoorHeap"
		shoulder.mesh = mesh
		shoulder.material_override = rock
		shoulder.set_meta("opaque_material", rock)
		shoulder.transform = Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, SHOULDER_DEPTH)),
				Vector3(2.0 * foot.x, 0.0, (1.0 - SHOULDER_DEPTH) * foot.z))
		leaf.add_child(shoulder, true)
	foot_stones(view, leaf, side, foot, stretch, clear, ground, depth, colour, face)
	var toward: float = -1.0 if face < 0 else 1.0
	var rot := Basis(Vector3.UP, 0.0 if toward > 0.0 else PI)
	var pre := Transform3D(Basis.from_scale(stretch) * rot, Vector3(0.0, ground, 0.0)) * Transform3D(Basis(), -foot)
	var whole: AABB = WayLid.leaf_bounds(leaf, pre)
	var pivot: Vector3 = WayLid.aside_hinge(clear.x, whole.position.z, whole.end.z)
	var offset := Transform3D(rot, Vector3(-pivot.x / stretch.x, ground / stretch.y, -pivot.z / stretch.z)) * Transform3D(Basis(), -foot)
	WayLid.hang_leaf(view, leaf, turn, Vector3.DOWN, pivot, stretch, offset, WayLid.ASIDE)
	if one_stone:
		roll_aside(view, holder, turn, leaf, side, clear.x, whole, stone_bounds(leaf, pre), catalogue if catalogue != null or view.room_build == null else view.room_build.catalogue)
	else:
		lay(view, holder, turn, leaf, side, clear.x, tall, colour, catalogue)
	return true

static func roll_aside(view: MapRoomView, holder: Node3D, turn: Transform3D, leaf: MeshInstance3D, side: int, half: float, shut: AABB,
		stone: AABB, catalogue: MapCatalogue) -> void:
	var seen: WayLookSide = WayLookSide.of(view, holder, side)
	var rest := Vector2(1.0, 0.0)
	if catalogue != null and catalogue.room_table.has(seen.room):
		rest = resting(catalogue, WayRecords.side_row(catalogue, seen.room, Grid.SIDES[seen.side]))
	var whole: Transform3D = to_view(view, holder) * turn
	var hand: float = rest.x * (-1.0 if whole.basis.x.dot(along_of(seen.side)) < 0.0 else 1.0)
	var across: float = half + ROLL_CLEAR - shut.position.x if hand > 0.0 else -(half + ROLL_CLEAR + shut.end.x)
	var door: Door = Door.of(leaf)
	door.open_angle = 1.0
	door.slide = Vector3(across, 0.0, -rest.y - stone.get_center().z)
	door.fixed = true
	WayLid.turn_leaf(view, 0.0, leaf)
	var middle: Vector3 = whole * (shut.get_center() + door.slide)
	var wide: Vector2 = Vector2(shut.size.x, shut.size.z)
	if absf(along_of(seen.side).z) > 0.5:
		wide = Vector2(wide.y, wide.x)
	PropSlots.keep_off(view, Rect2(Vector2(middle.x, middle.z) - wide * 0.5, wide))

static func stone_bounds(leaf: MeshInstance3D, pre: Transform3D) -> AABB:
	var out: AABB = pre * leaf.mesh.get_aabb()
	for found: Node in leaf.get_children():
		var part := found as MeshInstance3D
		if part != null and part.mesh == leaf.mesh:
			out = out.merge(pre * part.transform * part.mesh.get_aabb())
	return out

static func along_of(side: int) -> Vector3:
	return Vector3.RIGHT if absf(RectIndex.side_normal(side).z) > 0.5 else Vector3.FORWARD

static func resting(catalogue: MapCatalogue, row: Dictionary) -> Vector2:
	var places: Array[Dictionary] = rest_places(catalogue, row)
	var best := Vector2(1.0, 0.0)
	var most: float = -1.0
	var back: float = 0.0
	while back <= REST_BACK and most < 1.0:
		for hand: float in [1.0, -1.0]:
			var share: float = 1.0
			for place: Dictionary in places:
				share = minf(share, free_share(place, hand, back))
			if share > most:
				most = share
				best = Vector2(hand, back)
		back += ROLL_STEP
	return best

static func rest_places(catalogue: MapCatalogue, row: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var faces: Dictionary = TypedRead.dict(row, "faces")
	var names: Array = faces.keys()
	names.sort()
	var one: bool = str(row.get("drawer", "")) == WayObject.DRAWER and names.size() == 2 \
			and TypedRead.dict(faces, names[0]).get("frame") == TypedRead.dict(faces, names[1]).get("frame") \
			and not names.any(func(f: Variant) -> bool: return TypedRead.flag(TypedRead.dict(faces, str(f)), "secret"))
	var shell: TileStore = TileStore.of(catalogue)
	var clear := Vector3.ZERO
	for f: Variant in names:
		var face: Dictionary = TypedRead.dict(faces, str(f))
		if clear.x <= 0.0:
			clear = shell.door_clear(TypedRead.text(face, "room"), TypedRead.text(face, "dir"))
	for f: Variant in names:
		var face: Dictionary = TypedRead.dict(faces, str(f))
		var room: String = TypedRead.text(face, "room")
		var direction: String = TypedRead.text(face, "dir")
		var side: int = Grid.SIDES.find(direction)
		if side < 0 or clear.x <= 0.0 or not catalogue.room_table.has(room) or not WayObject.hangs_leaf(row, str(f)) \
				or one and str(f) != WayObject.hinge_of(row):
			continue
		var ways: Array[Vector3] = []
		for named: String in catalogue.exits_of(room):
			var other: int = Grid.SIDES.find(named)
			if other >= 0 and other != side:
				ways.append(RectIndex.side_normal(other))
		var field: CaveRoomField = CaveRoomField.of_room(catalogue, room)
		var through: float = 1.0 if CaveSecretFaces.face_of(catalogue, room, side) == 0 else 0.5
		out.append({
			"at": WayObject.window_transform(face).origin,
			"into": -RectIndex.side_normal(side),
			"along": along_of(side),
			"arch": clear.x,
			"half": clear.x + LIP + WIDEN * maxf(clear.y - TALL, 0.0),
			"deep": through * clampf((clear.y + LIP + SINK) * DEPTH_RATIO, DEPTH, MAX_DEPTH),
			"field": field,
			"ways": ways,
			"solid": CaveFormations.footprints_of(field, shell.formation_kinds),
		})
	return out

static func free_share(place: Dictionary, hand: float, back: float) -> float:
	var field: CaveRoomField = place["field"] as CaveRoomField
	var at: Vector3 = place["at"]
	var into: Vector3 = place["into"]
	var along: Vector3 = place["along"]
	var half: float = place["half"]
	var deep: float = place["deep"]
	var middle: float = hand * (float(place["arch"]) + ROLL_CLEAR + half)
	var free: int = 0
	for index: int in range(REST_ROUND * 2 + 1):
		var reach: float = 0.0 if index == 0 else (1.0 if index <= REST_ROUND else 0.5)
		var angle: float = TAU * index / REST_ROUND
		var out: float = back + sin(angle) * reach * deep
		var point: Vector3 = at + along * (middle + cos(angle) * reach * half) + into * out
		var barred: bool = field.depth_at(point.x, point.z) < -REST_SLACK if field != null else out < -REST_SLACK
		var flat := Vector3(point.x, 0.0, point.z)
		for way: Vector3 in place["ways"]:
			barred = barred or flat.dot(way) > 0.0 and flat.cross(way).length() < LANE
		for circle: Vector3 in place["solid"]:
			barred = barred or Vector2(point.x - circle.x, point.z - circle.y).length() < circle.z
		if not barred:
			free += 1
	return float(free) / (REST_ROUND * 2 + 1)

static func lay(view: MapRoomView, holder: Node3D, turn: Transform3D, leaf: MeshInstance3D, side: int, half: float, tall: float,
		colour: Variant = null, catalogue: MapCatalogue = null) -> void:
	var stones: Array[String] = NatureKit.present(NatureKit.BANK_ROCKS)
	if stones.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = (WayLookSide.of(view, holder, side).edge + ":pile").hash()
	var pile := Node3D.new()
	pile.name = PILE
	pile.transform = turn
	holder.add_child(pile, true)
	var field: CaveRoomField = CaveRoomField.of(view)
	var whole: Transform3D = to_view(view, holder) * turn
	var spots: Array[PackedVector3Array] = [
			pile_spots(view, catalogue, field, whole, side, half, -1.0), pile_spots(view, catalogue, field, whole, side, half, 1.0)]
	var taken := PackedVector3Array()
	var below: Array[Array] = [[], []]
	for index: int in range(PILE_GROUND * 2):
		if taken.size() == PILE_GROUND:
			break
		var mesh: Mesh = NatureMeshes.mesh(stones[rng.randi() % stones.size()])
		if mesh == null:
			continue
		var own: AABB = mesh.get_aabb()
		var widest: float = maxf(maxf(own.size.x, own.size.z), 0.01)
		var across: float = rng.randf_range(STONE_SIZE.x, STONE_SIZE.y)
		var spot: Vector3 = Vector3.INF
		var radius: float = 0.0
		while across >= PILE_LEAST and spot == Vector3.INF:
			radius = across * 0.5 * Vector2(own.size.x, own.size.z).length() / widest
			spot = free_spot(spots[index % 2], radius, taken, PILE_TOUCH)
			if spot == Vector3.INF:
				spot = free_spot(spots[index % 2], radius, taken, INF)
			if spot == Vector3.INF:
				across *= 0.8
		if spot == Vector3.INF:
			continue
		var at := Vector3(spot.x, 0.0, -spot.y)
		if field != null:
			var there: Vector3 = whole * at
			at.y = field.floor_at(there.x, there.z) - there.y
		else:
			at.y = RoomDoors.ground_at(view, holder, turn, at)
		var scale: float = across / widest
		var high: float = minf(own.size.y * scale, across * PILE_HIGH)
		at.y -= high * PILE_SUNK
		pile_stone(view, pile, mesh, at, Vector3(scale, high / maxf(own.size.y, 0.01), scale), colour, rng)
		taken.append(Vector3(spot.x, spot.y, radius))
		below[index % 2].append(Vector4(at.x, at.y + high, at.z, across))
	for heap: Array in below:
		var mesh: Mesh = NatureMeshes.mesh(stones[rng.randi() % stones.size()])
		if mesh == null or heap.is_empty():
			continue
		var under: Vector4 = heap[0]
		var own: AABB = mesh.get_aabb()
		var scale: float = under.w * rng.randf_range(0.65, 0.8) / maxf(maxf(own.size.x, own.size.z), 0.01)
		var high: float = minf(own.size.y * scale, under.w * 0.5)
		pile_stone(view, pile, mesh, Vector3(under.x, under.y - high * PILE_REST, under.z),
				Vector3(scale, high / maxf(own.size.y, 0.01), scale), colour, rng)
	var door: Door = Door.of(leaf)
	door.open_angle = 1.0
	door.slide = Vector3.DOWN * tall
	door.fixed = true
	door.laid = pile
	WayLid.turn_leaf(view, 0.0, leaf)

static func pile_spots(view: MapRoomView, catalogue: MapCatalogue, field: CaveRoomField, whole: Transform3D, side: int, half: float,
		hand: float) -> PackedVector3Array:
	var spots := PackedVector3Array()
	var reach: float = Vector2(whole.origin.x, whole.origin.z).length()
	var ways: Array[Vector3] = []
	for named: String in (catalogue.exits_of(view.id) if catalogue != null else {}):
		var other: int = Grid.SIDES.find(named)
		if other >= 0 and other != side:
			ways.append(Vector3(Grid.OFFSETS[other].x, 0.0, -Grid.OFFSETS[other].y))
	var widest: float = reach + PILE_WIDE if field != null else maxf(half, LANE) + STONE_SIZE.y * 2.0
	var back: float = PILE_BACK
	while back <= maxf(reach, PILE_BACK):
		var across: float = 0.0
		while across <= widest:
			var at: Vector3 = whole * Vector3(hand * across, 0.0, -back)
			var depth: float = field.depth_at(at.x, at.z) if field != null else -1.0
			if field != null and depth < 0.0:
				break
			var flat := Vector3(at.x, 0.0, at.z)
			var barred: bool = ways.any(func(way: Vector3) -> bool: return flat.dot(way) > 0.0 and flat.cross(way).length() < LANE + PILE_LEAST)
			if across > LANE and depth <= STONE_SIZE.y + PILE_TOUCH and not barred:
				spots.append(Vector3(hand * across, back, depth))
			across += PILE_SPOT
		back += PILE_SPOT
	return spots

static func free_spot(spots: PackedVector3Array, radius: float, taken: PackedVector3Array, off: float) -> Vector3:
	var best: Vector3 = Vector3.INF
	var nearest: float = INF
	for spot: Vector3 in spots:
		var from_mouth: float = spot.x * spot.x + spot.y * spot.y
		if from_mouth >= nearest or absf(spot.x) < LANE + radius:
			continue
		if spot.z >= 0.0 and (spot.z < radius * 0.85 or spot.z > radius + off):
			continue
		var clear: bool = true
		for other: Vector3 in taken:
			if Vector2(spot.x - other.x, spot.y - other.y).length() < (radius + other.z) * 0.8:
				clear = false
				break
		if clear:
			best = spot
			nearest = from_mouth
	return best

static func pile_stone(view: MapRoomView, pile: Node3D, mesh: Mesh, at: Vector3, stretch: Vector3, colour: Variant,
		rng: RandomNumberGenerator) -> void:
	var own: AABB = mesh.get_aabb()
	var stone := MeshInstance3D.new()
	stone.name = "DoorPileStone"
	stone.mesh = mesh
	var material: Material = tinted(mesh, colour as Color) if colour != null else view.shaded_material(mesh, rng.randi() % view.SHADES.size())
	stone.material_override = material
	stone.set_meta("opaque_material", material)
	stone.set_meta("made", "rock")
	stone.transform = Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(stretch), at) \
			* Transform3D(Basis(), -Vector3(own.get_center().x, own.position.y, own.get_center().z))
	pile.add_child(stone, true)

static func to_view(view: MapRoomView, holder: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var node: Node = holder
	while node != null and node != view:
		if node is Node3D:
			out = (node as Node3D).transform * out
		node = node.get_parent()
	return out

static func foot_stones(view: MapRoomView, leaf: MeshInstance3D, side: int, foot: Vector3, stretch: Vector3,
		clear: Vector3, ground: float, depth: float, colour: Color, face: int) -> void:
	var stones: Array[String] = NatureKit.present(NatureKit.BANK_ROCKS)
	if stones.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = (WayLookSide.of(view, leaf.get_parent(), side).edge + ":rubble").hash()
	var unstretch := Basis.from_scale(Vector3(1.0 / stretch.x, 1.0 / stretch.y, 1.0 / stretch.z))
	var faces: Array[float] = [1.0, -1.0]
	if face != 0:
		faces = [1.0]
	for local_face: float in faces:
		for index: int in range(FOOT_STONES):
			var stone_mesh: Mesh = NatureMeshes.mesh(stones[rng.randi() % stones.size()])
			if stone_mesh == null:
				continue
			var own: AABB = stone_mesh.get_aabb()
			var size: float = rng.randf_range(STONE_SIZE.x, STONE_SIZE.y)
			var scale: float = size / maxf(maxf(own.size.x, own.size.z), 0.01)
			var radius: float = maxf(own.size.x, own.size.z) * scale * 0.5
			var sx: float = lerpf(-0.72, 0.72, (index + rng.randf_range(0.15, 0.85)) / float(FOOT_STONES)) * clear.x
			var upper: bool = index % 2 == 1
			var sy: float = minf(clear.y * 0.35, 1.1) * rng.randf_range(0.55, 1.0) if upper else rng.randf_range(-0.1, 0.12)
			var out: float = maxf(depth * (rng.randf_range(0.32, 0.56) if upper else rng.randf_range(0.55, 0.82)), radius + 0.05)
			var at := Vector3(sx, sy - ground, local_face * out)
			var stone := MeshInstance3D.new()
			stone.name = "DoorHeap"
			stone.mesh = stone_mesh
			var material: Material = tinted(stone_mesh, colour)
			stone.material_override = material
			stone.set_meta("opaque_material", material)
			stone.transform = Transform3D(unstretch * Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * scale),
				foot + unstretch * at) * Transform3D(Basis(), -Vector3(own.get_center().x, own.position.y, own.get_center().z))
			leaf.add_child(stone, true)

static func lowest_floor(view: MapRoomView, holder: Node3D, turn: Transform3D, half: float) -> float:
	var field: CaveRoomField = CaveRoomField.of(view)
	if field == null:
		return RoomDoors.ground_at(view, holder, turn, Vector3.ZERO)
	var whole: Transform3D = to_view(view, holder) * turn
	var lowest: float = INF
	for k: int in range(-2, 3):
		var foot: Vector3 = whole * Vector3(half * k * 0.5, 0.0, 0.0)
		lowest = minf(lowest, field.floor_at(foot.x, foot.z) - foot.y)
	return lowest

static func model() -> Mesh:
	return CaveKit.loaded("cave_formation/rubble_door", MODEL)

static func tinted(mesh: Mesh, colour: Color) -> Material:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Color(minf(colour.r * TINT, 1.0), minf(colour.g * TINT, 1.0), minf(colour.b * TINT, 1.0)), 1.0, LIFT)
