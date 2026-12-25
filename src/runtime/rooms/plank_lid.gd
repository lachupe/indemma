class_name PlankLid
extends RefCounted

const BOARD: float = 0.24
const GAP: float = 0.012
const THICK: float = 0.07
const STRAP: float = 0.09
const RING: float = 0.09
const RING_SIDES: int = 8

static func boards(across: float) -> int:
	return maxi(roundi(across / BOARD), 2)

static func meshes(opening: Vector2) -> Array:
	var size: Vector2 = opening.snappedf(0.01)
	var key: String = "plank_lid|%s|%s" % [size.x, size.y]
	return [ModelMeshes.of(key + "|timber", func() -> Mesh: return build(size)[0]),
		ModelMeshes.of(key + "|plain", func() -> Mesh: return build(size)[1])]

static func build(size: Vector2) -> Array:
	var made := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var count: int = boards(size.x)
	var wide: float = size.x / count
	for k: int in range(count):
		var shade: float = 0.88 + 0.2 * ValueHash.noise(Vector2(k * 1.7 + 0.3, size.x * 3.1))
		made.box(Vector3((k + 0.5) * wide - size.x / 2.0, -0.05 + THICK / 2.0, 0.0), Vector3(wide - GAP, THICK, size.y), "wood", 0.0, shade)
	made.box(Vector3(0.0, -0.045, 0.0), Vector3(size.x - 0.02, 0.01, size.y - 0.02), "wood_dark")
	for along: float in [-1.0, 1.0]:
		var z: float = along * (size.y / 2.0 - minf(0.3, size.y * 0.22))
		made.box(Vector3(0.03, THICK - 0.04, z), Vector3(size.x - 0.1, 0.02, STRAP), "iron")
	var pull := Vector3(-size.x / 2.0 + 0.24, THICK - 0.025, 0.0)
	for k: int in range(RING_SIDES):
		var a: float = TAU * k / RING_SIDES
		var b: float = TAU * (k + 1) / RING_SIDES
		made.tube(pull + Vector3(cos(a), 0.0, sin(a)) * RING, pull + Vector3(cos(b), 0.0, sin(b)) * RING, 0.014, 0.014, "iron", 4)
	return [made.timber_mesh(), made.plain_mesh()]

static func leaf(view: MapRoomView, hatch: Node3D, opening: Vector2) -> MeshInstance3D:
	var parts: Array = meshes(opening)
	var planks := MeshInstance3D.new()
	planks.mesh = parts[0]
	planks.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.TIMBER)
	var iron := MeshInstance3D.new()
	iron.name = "Iron"
	iron.mesh = parts[1]
	iron.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.STONE)
	planks.add_child(iron)
	hatch.add_child(planks)
	return planks
