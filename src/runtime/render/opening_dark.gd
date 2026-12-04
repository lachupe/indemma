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

## The dark of a volume set behind its opening (a box, a half sphere, a cylinder): its rim fits the mesh's own bounds across `facing`,
## the axis of the mesh the opening looks along (the mesh's own, before the piece's transform turns or scales it).
static func volume(mesh: Mesh, facing: Vector3, tint: Color = ROCK) -> ShaderMaterial:
	var bounds: AABB = mesh.get_aabb()
	return made({"tint": Color(tint, 1.0), "shape": VOLUME,
		"centre": snapped_vector(bounds.get_center()), "half_size": snapped_vector(bounds.size * 0.5), "facing": facing.abs()})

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
static func shaft(tint: Color = ROCK) -> ShaderMaterial:
	return made({"tint": Color(tint, 1.0), "shape": SHAFT})

## Every opening's material, with the dark's own colours (CaveLight, FIX.796): no black of this file.
static func made(values: Dictionary) -> ShaderMaterial:
	values["deep"] = CaveLight.OPENING_DEEP
	values["haze"] = CaveLight.OPENING_HAZE
	return MaterialLibrary.shaded_with(OpeningDarkShader, values)

static func snapped_vector(v: Vector3) -> Vector3:
	return Vector3(snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001))
