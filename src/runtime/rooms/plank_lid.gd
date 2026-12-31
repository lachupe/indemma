class_name PlankLid
extends RefCounted
const LapSpy_plank_lid = preload("res://tools/lap_spy.gd")

const BOARD: float = 0.24
const GAP: float = 0.012
const THICK: float = 0.07
const STRAP: float = 0.09
const RING: float = 0.09
const RING_SIDES: int = 8

static func boards(across: float) -> int:
	LapSpy_plank_lid.lap("plank_lid:12")
	return maxi(roundi(across / BOARD), 2)

static func meshes(opening: Vector2) -> Array:
	LapSpy_plank_lid.lap("plank_lid:15")
	var size: Vector2 = opening.snappedf(0.01)
	LapSpy_plank_lid.lap("plank_lid:16")
	var key: String = "plank_lid|%s|%s" % [size.x, size.y]
	LapSpy_plank_lid.lap("plank_lid:17")
	return [ModelMeshes.of(key + "|timber", func() -> Mesh: return build(size)[0]),
		ModelMeshes.of(key + "|plain", func() -> Mesh: return build(size)[1])]

static func build(size: Vector2) -> Array:
	LapSpy_plank_lid.lap("plank_lid:21")
	var made := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	LapSpy_plank_lid.lap("plank_lid:22")
	var count: int = boards(size.x)
	LapSpy_plank_lid.lap("plank_lid:23")
	var wide: float = size.x / count
	LapSpy_plank_lid.lap("plank_lid:24")
	for k: int in range(count):
		LapSpy_plank_lid.lap("plank_lid:25")
		var shade: float = 0.88 + 0.2 * ValueHash.noise(Vector2(k * 1.7 + 0.3, size.x * 3.1))
		LapSpy_plank_lid.lap("plank_lid:26")
		made.box(Vector3((k + 0.5) * wide - size.x / 2.0, -0.05 + THICK / 2.0, 0.0), Vector3(wide - GAP, THICK, size.y), "wood", 0.0, shade)
	LapSpy_plank_lid.lap("plank_lid:27")
	made.box(Vector3(0.0, -0.045, 0.0), Vector3(size.x - 0.02, 0.01, size.y - 0.02), "wood_dark")
	LapSpy_plank_lid.lap("plank_lid:28")
	for along: float in [-1.0, 1.0]:
		LapSpy_plank_lid.lap("plank_lid:29")
		var z: float = along * (size.y / 2.0 - minf(0.3, size.y * 0.22))
		LapSpy_plank_lid.lap("plank_lid:30")
		made.box(Vector3(0.03, THICK - 0.04, z), Vector3(size.x - 0.1, 0.02, STRAP), "iron")
	LapSpy_plank_lid.lap("plank_lid:31")
	var pull := Vector3(-size.x / 2.0 + 0.24, THICK - 0.025, 0.0)
	LapSpy_plank_lid.lap("plank_lid:32")
	for k: int in range(RING_SIDES):
		LapSpy_plank_lid.lap("plank_lid:33")
		var a: float = TAU * k / RING_SIDES
		LapSpy_plank_lid.lap("plank_lid:34")
		var b: float = TAU * (k + 1) / RING_SIDES
		LapSpy_plank_lid.lap("plank_lid:35")
		made.tube(pull + Vector3(cos(a), 0.0, sin(a)) * RING, pull + Vector3(cos(b), 0.0, sin(b)) * RING, 0.014, 0.014, "iron", 4)
	LapSpy_plank_lid.lap("plank_lid:36")
	return [made.timber_mesh(), made.plain_mesh()]

static func leaf(view: MapRoomView, hatch: Node3D, opening: Vector2) -> MeshInstance3D:
	LapSpy_plank_lid.lap("plank_lid:39")
	var parts: Array = meshes(opening)
	LapSpy_plank_lid.lap("plank_lid:40")
	var planks := MeshInstance3D.new()
	LapSpy_plank_lid.lap("plank_lid:41")
	planks.mesh = parts[0]
	LapSpy_plank_lid.lap("plank_lid:42")
	planks.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.TIMBER)
	LapSpy_plank_lid.lap("plank_lid:43")
	var iron := MeshInstance3D.new()
	LapSpy_plank_lid.lap("plank_lid:44")
	iron.name = "Iron"
	LapSpy_plank_lid.lap("plank_lid:45")
	iron.mesh = parts[1]
	LapSpy_plank_lid.lap("plank_lid:46")
	iron.material_override = WayMaterial.plain(view.kit_tint, WayMaterial.STONE)
	LapSpy_plank_lid.lap("plank_lid:47")
	planks.add_child(iron)
	LapSpy_plank_lid.lap("plank_lid:48")
	hatch.add_child(planks)
	LapSpy_plank_lid.lap("plank_lid:49")
	return planks
