extends RefCounted
## The open land of a frame whose country round it is farmland (MAPEDIT.1491): parcels of pasture, meadow, corn and
## plough, with hedges and trees along their bounds. Fixed in frame coordinates, so that every window of a frame agrees.

const PARCEL := Vector2(40.0, 30.0)
const WARP: float = 6.0
const FIELD_SHARE: float = 0.25
const TINT: float = 0.65
const TINTS: Array[Color] = [Color(0.36, 0.48, 0.24), Color(0.66, 0.57, 0.30), Color(0.42, 0.31, 0.21)]
const HEDGE_HALF: float = 1.0
const HEDGE_SHARE: float = 0.6
const PLANT_SHARE: float = 0.35
const TREE_SHARE: float = 0.3
## The clear ground between a plant and any room, water, rock or cut.
const CLEAR: float = 10.0
const TREES: Array[String] = ["tree_broadleaf", "tree_broadleaf_b"]
const BUSH: String = "bush_large"
const TREE_HEIGHT := Vector2(3.6, 6.0)
const BUSH_HEIGHT := Vector2(0.9, 1.5)

static func place(at: Vector3, origin: Vector3i) -> Vector2:
	var x: float = at.x + float(origin.x) * Grid.SIZE
	var z: float = at.z - float(origin.y) * Grid.SIZE
	return Vector2(x + WARP * sin(z / 23.0), z + WARP * sin(x / 31.0))

static func parcel(at: Vector2) -> Vector2i:
	var row: int = floori(at.y / PARCEL.y)
	return Vector2i(floori(at.x / PARCEL.x + 0.5 * float(row & 1)), row)

static func tinted(soil: Color, at: Vector3, origin: Vector3i) -> Color:
	var kind: int = posmod(hash(parcel(place(at, origin))), TINTS.size() + 1)
	if kind == TINTS.size():
		return soil
	var made: Color = soil.lerp(TINTS[kind], TINT)
	made.a = soil.a
	return made

## Tints the dry vertices of the land's ground (a bed's alpha is below one).
static func tint(verts: PackedVector3Array, cols: PackedColorArray, origin: Vector3i) -> void:
	for n: int in range(verts.size()):
		if cols[n].a >= 0.9:
			cols[n] = tinted(cols[n], verts[n], origin)

## {piece: [Transform3D]} on the open, dry, level points; each basis is scaled by the plant's height in world units.
static func plants(land: Dictionary, per: int, origin: Vector3i, kinds: PackedByteArray, waters: PackedByteArray,
		heights: PackedFloat32Array, corners: PackedFloat32Array, blocked: PackedByteArray) -> Dictionary:
	var wide: int = int(land["wide"]) * per
	var deep: int = int(land["deep"]) * per
	var clear: int = ceili(CLEAR * per / Grid.SIZE)
	var found: Dictionary = {}
	for j: int in range(clear, deep - clear):
		for i: int in range(clear, wide - clear):
			var k: int = j * wide + i
			if FrameLand.tapered(corners, wide, j, i):
				continue
			var at := Vector3(FrameLand.window_x(land, per, origin, i) + Grid.SIZE / per * 0.5, heights[k],
				FrameLand.window_z(land, per, origin, j) + Grid.SIZE / per * 0.5)
			var point: Vector2 = place(at, origin)
			var cell: Vector2i = parcel(point)
			var across: float = fposmod(point.x + 0.5 * float(cell.y & 1) * PARCEL.x, PARCEL.x)
			var down: float = fposmod(point.y, PARCEL.y)
			var west: bool = across < HEDGE_HALF * 2.0
			var north: bool = down < HEDGE_HALF * 2.0
			if not west and not north:
				continue
			if float(posmod(hash(Vector3i(cell.x, cell.y, 0 if north else 1)), 100)) >= HEDGE_SHARE * 100.0:
				continue
			var roll: int = hash(Vector2i(floori(point.x), floori(point.y)))
			if float(posmod(roll, 100)) >= PLANT_SHARE * 100.0 or not _open(kinds, waters, blocked, wide, k, clear):
				continue
			var tree: bool = float(posmod(roll >> 8, 100)) < TREE_SHARE * 100.0
			var span: Vector2 = TREE_HEIGHT if tree else BUSH_HEIGHT
			var height: float = lerpf(span.x, span.y, float(posmod(roll >> 16, 100)) / 99.0)
			var piece: String = TREES[posmod(roll >> 4, TREES.size())] if tree else BUSH
			if not found.has(piece):
				found[piece] = []
			(found[piece] as Array).append(Transform3D(Basis(Vector3.UP, float(posmod(roll, 628)) / 100.0).scaled(Vector3.ONE * height), at))
	return found

static func _open(kinds: PackedByteArray, waters: PackedByteArray, blocked: PackedByteArray, wide: int, k: int, clear: int) -> bool:
	var steps: Array[int] = [-clear, -(clear >> 1), 0, clear >> 1, clear]
	for dj: int in steps:
		for di: int in steps:
			var n: int = k + dj * wide + di
			if kinds[n] != FrameLand.OPEN or waters[n] != 0 or (not blocked.is_empty() and blocked[n] != 0):
				return false
	return true

static func add_to(parent: Node3D, plants_of: Dictionary) -> void:
	for piece: String in plants_of:
		var mesh: Mesh = NatureMeshes.mesh(piece)
		var places: Array = plants_of[piece]
		if mesh == null or places.is_empty():
			continue
		var box: AABB = mesh.get_aabb()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batch.instance_count = places.size()
		for n: int in range(places.size()):
			var made: Transform3D = places[n]
			var basis: Basis = made.basis.scaled(Vector3.ONE / box.size.y)
			batch.set_instance_transform(n, Transform3D(basis, made.origin - Vector3.UP * box.position.y * basis.get_scale().y))
		var node: MultiMeshInstance3D = DrawReach.batch(batch, TREE_HEIGHT.y / box.size.y)
		node.name = "Field_" + piece
		DrawReach.none(node)
		node.layers = RenderLayers.OUTSIDE_LAYER
		parent.add_child(node)
