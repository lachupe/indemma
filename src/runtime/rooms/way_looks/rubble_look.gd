class_name WayRubbleLook
extends RefCounted

const MODEL: String = "res://assets/props/meshy-cave-formations/Cave_Rubble_Collapse.glb"
## Units past the opening's sides and top that the rubble reaches; how deep one face of it is at least and at most, and as a share of its height; how far its foot is sunk.
const LIP: float = 0.3
const DEPTH: float = 1.1
const MAX_DEPTH: float = 2.0
const DEPTH_RATIO: float = 0.38
const SINK: float = 0.9
## The model is painted pale, to be tinted to its cave's rock.
const TINT: float = 1.05
## How much the palette lifts the rubble's colour (tinted()).
const LIFT: float = 0.02
## The heap narrows toward its top: how much wider it stands, per unit of an opening taller than TALL, to fill the arch's shoulders.
const TALL: float = 3.0
const WIDEN: float = 0.12
const FOOT_STONES: int = 5
const SHOULDER_DEPTH: float = 0.7
const STONE_SIZE := Vector2(0.75, 1.35)
const PILE: String = "DoorPile"
## The stones of an opened heap: how many lie on the ground, the least one may shrink to, the grid they are sought on, how far past the room's middle to
## either side, and how far off the wall one may lie and still be against it.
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

## Hangs the rubble in the opening `clear` (half its width, its top, half its depth) of `view`'s side, in the frame `turn`. False where the model is not
## installed. `face` 1 or -1: a door hidden from the other room, on this face of the side only (+Z or -Z), so that the rock of the other stays whole;
## a mirrored heap fills its other shoulder (FIX.432).
static func hang(view: MapRoomView, holder: Node3D, turn: Transform3D, side: int, clear: Vector3, colour: Color, face: int = 0,
		catalogue: MapCatalogue = null) -> bool:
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
	lay(view, holder, turn, leaf, side, clear.x, tall, colour, catalogue)
	return true

static func lay(view: MapRoomView, holder: Node3D, turn: Transform3D, leaf: MeshInstance3D, side: int, half: float, tall: float,
		colour: Variant = null, catalogue: MapCatalogue = null) -> void:
	var stones: Array[String] = NatureKit.present(NatureKit.BANK_ROCKS)
	if stones.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":pile").hash()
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

## Where a stone of an opened heap may lie at the `hand` side of the way, as (across, back into the room, distance from the wall) in the side's frame
## `whole`: the free ground reached sideways from the way's middle, outside the ways to the room's other exits. No distance (-1) without a cave's field.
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

## The spot nearest the way's mouth where a stone of `radius` lies, clear of the wall, of the way and of the stones `taken` (across, back, radius)
## and at most `off` out from the wall; INF where there is none.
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
	rng.seed = (view.edge_key(side) + ":rubble").hash()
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

## The lowest the shell's floor stands across the opening, `half` either side of its middle, over the frame `turn`: the rubble's foot reaches it all along.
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

## The model's mesh, loaded once (CaveKit's cache); null where it is not installed.
static func model() -> Mesh:
	return CaveKit.loaded("cave_formation/rubble_door", MODEL)

## The model's own paint, multiplied by its cave's rock, through the palette (one material a colour, Palette's cache); lifted a little, for the map
## camera, which looks down where no lamp reaches.
static func tinted(mesh: Mesh, colour: Color) -> Material:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, Color(minf(colour.r * TINT, 1.0), minf(colour.g * TINT, 1.0), minf(colour.b * TINT, 1.0)), 1.0, LIFT)
