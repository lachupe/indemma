class_name OpeningDark
extends RefCounted

# The one dark of a way in (FIX.715; the user, 2026-11-29: "the black oval/circle/square marking the exit must fit the opening, and
# should NOT be plain black: some colour variation, some depth"). Every drawer of an opening's dark asks here, never for a flat near-black
# material of its own (tests/test_opening_dark.py forbids one): a cave mouth's plug and its arch panel, a portal's way in, a barrow's or a
# hill's doorway, a burrow, a hollow under roots, a door's recess, a shaft's and a stair well's bottom, a chimney's mouths, a recess's
# back. One shader (opening_dark.gdshader, its colour from opening_dark.gdshaderinc): lighter at the opening's rim, near black toward its
# middle and its back, a little hue and noise; lit, so it goes dark with the night and never glows.

const OpeningDarkShader: Shader = preload("res://src/runtime/world/shaders/opening_dark.gdshader")

## The rock round an opening where its drawer knows no tint of its own: a cool grey stone.
const ROCK := Color(0.46, 0.45, 0.43)

const VOLUME: int = 0
const ARCH: int = 1
const FLAT: int = 2
const FAN: int = 3
const SHAFT: int = 4
const PASSAGE: int = 5
const WANDER: float = 0.24
const BEND_PARTS: int = 12

static func volume(mesh: Mesh, facing: Vector3, tint: Color = ROCK, lift: float = 0.0, cut: Dictionary = {}) -> ShaderMaterial:
	var bounds: AABB = mesh.get_aabb()
	return made({"tint": Color(tint, 1.0), "shape": VOLUME,
		"centre": snapped_vector(bounds.get_center()), "half_size": snapped_vector(bounds.size * 0.5), "facing": facing.abs(), "lift": lift}.merged(cut))

static func passage(into: Vector3, gate: Vector4, floor_in: Color, wall: Color, lift: float = 0.0, cut: Dictionary = {}) -> ShaderMaterial:
	return made({"tint": Color(wall, 1.0), "floor_tint": Color(floor_in, 1.0), "shape": PASSAGE, "facing": into,
		"gate": Vector4(snappedf(gate.x, 0.01), snappedf(gate.y, 0.01), snappedf(gate.z, 0.001), snappedf(gate.w, 0.001)), "lift": lift}.merged(cut))

static func opening_cut(into: Vector3, half: float, top: float, depth: float, low: Vector2 = Vector2.INF) -> Dictionary:
	var cut: Dictionary = {"cut": snapped_vector(Vector3(half, top, depth)), "cut_into": into}
	if low.is_finite():
		cut["low"] = low.snapped(Vector2.ONE * 0.01)
	return cut

## The dark of an arch-shaped panel (MouthFrame.dark()): straight sides to `spring`, a round crown of half width `half_width`.
static func arch(half_width: float, spring: float, tint: Color = ROCK) -> ShaderMaterial:
	return made({"tint": Color(tint, 1.0), "shape": ARCH,
		"half_width": snappedf(half_width, 0.01), "spring": snappedf(spring, 0.01)})

## The dark of a flat bottom: a shaft's or a pit's floor, a mouth's quad, laid with UVs 0..1 across the opening (a QuadMesh's own).
static func flat(tint: Color = ROCK) -> ShaderMaterial:
	return made({"tint": Color(tint, 1.0), "shape": FLAT})

## The dark of a fan of an opening's own outline (PlaceEnvelope.back_of()): its vertex colour's red the rim, 0 at the foot, 1 on the
## outline.
static func fan(tint: Color = ROCK) -> ShaderMaterial:
	return made({"tint": Color(tint, 1.0), "shape": FAN})

## The walls of a shaft or a well seen from over it (RoomWaysBuilder lining()): their UV.y 0 at the lip, 1 at the bottom; the stone
## `tint` at the lip going down into the dark.
static func shaft(tint: Color = ROCK, coursed: bool = false, middle: Vector3 = Vector3.ZERO) -> ShaderMaterial:
	return made({"tint": Color(tint, 1.0), "shape": SHAFT}.merged({"coursed": true, "centre": snapped_vector(middle)} if coursed else {}))

## Every opening's material, with the dark's own colours (CaveLight, FIX.796): no black of this file.
static func made(values: Dictionary) -> ShaderMaterial:
	values["deep"] = CaveLight.OPENING_DEEP
	values["haze"] = CaveLight.OPENING_HAZE
	return MaterialLibrary.shaded_with(OpeningDarkShader, values)

static func warm_drawn() -> Array[Dictionary]:
	var fanned := MeshInstance3D.new()
	fanned.mesh = arch_fan(Vector3.ZERO, Vector3.BACK, 1.0, 2.0)
	fanned.material_override = fan()
	var floor_quad := MeshInstance3D.new()
	floor_quad.mesh = QuadMesh.new()
	floor_quad.material_override = flat()
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	box.material_override = volume(box.mesh, Vector3.BACK)
	return [{"piece": fanned}, {"piece": floor_quad}, {"piece": box},
		{"material": Palette.faded(fan()), "on": [OpeningDarkShader.resource_path]}]

static func arch_fan(base: Vector3, out: Vector3, half: float, high: float, bend: Callable = Callable()) -> ArrayMesh:
	var along := Vector3(-out.z, 0.0, out.x)
	var shoulder: float = high * 0.55
	var points := PackedVector3Array([base, base + along * half])
	var steps: int = 12
	for k: int in range(steps + 1):
		var a: float = PI * float(k) / steps
		var wander: float = 1.0 + (ValueHash.cell(int(roundf(base.x * 4.0)), int(roundf(base.z * 4.0)), 700 + k) - 0.5) * WANDER
		points.append(base + along * cos(a) * half * wander + Vector3.UP * (shoulder + sin(a) * (high - shoulder) * wander))
	points.append(base - along * half)
	var indices := PackedInt32Array()
	for k: int in range(1, steps + 3):
		indices.append_array([0, k, k + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var rim := PackedColorArray()
	for k: int in range(points.size()):
		rim.append(Color.BLACK if k == 0 else Color.WHITE)
	arrays[Mesh.ARRAY_COLOR] = rim
	arrays[Mesh.ARRAY_INDEX] = indices
	if bend.is_valid():
		divide(arrays, bend)
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

static func divide(arrays: Array, bend: Callable) -> void:
	var from: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tones: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var kept := PackedInt32Array()
	for face: int in range(0, corners.size(), 3):
		var a: int = corners[face]
		var b: int = corners[face + 1]
		var c: int = corners[face + 2]
		var first: int = points.size()
		for i: int in range(BEND_PARTS + 1):
			for j: int in range(BEND_PARTS + 1 - i):
				var u: float = float(i) / BEND_PARTS
				var v: float = float(j) / BEND_PARTS
				points.append(bend.call(from[a] + (from[b] - from[a]) * u + (from[c] - from[a]) * v))
				colours.append(tones[a] + (tones[b] - tones[a]) * u + (tones[c] - tones[a]) * v)
		var row: int = first
		for i: int in range(BEND_PARTS):
			var next: int = row + BEND_PARTS + 1 - i
			for j: int in range(BEND_PARTS - i):
				indices.append_array([row + j, next + j, row + j + 1])
				if j < BEND_PARTS - i - 1:
					indices.append_array([row + j + 1, next + j, next + j + 1])
			row = next
	var moved := PackedInt32Array()
	var held := PackedVector3Array()
	var tinted := PackedColorArray()
	for i: int in points.size():
		moved.append(held.size() if points[i].is_finite() else -1)
		if points[i].is_finite():
			held.append(points[i])
			tinted.append(colours[i])
	for face: int in range(0, indices.size(), 3):
		if moved[indices[face]] >= 0 and moved[indices[face + 1]] >= 0 and moved[indices[face + 2]] >= 0:
			kept.append_array([moved[indices[face]], moved[indices[face + 1]], moved[indices[face + 2]]])
	arrays[Mesh.ARRAY_VERTEX] = held
	arrays[Mesh.ARRAY_COLOR] = tinted
	arrays[Mesh.ARRAY_INDEX] = kept

static func snapped_vector(v: Vector3) -> Vector3:
	return Vector3(snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001))
