class_name OneWayMark
extends RefCounted
## The small mark of a one-way (the user, 2026-10-29, FEAT.159 Q2: "a small cyan or pink arrow similar to the arrow down
## drawn instead of two messages and lines. Something smaller and like -|-> And the way back should be more or less
## clearly not approachable, with may be -x-> But not very big"). It replaces the floor labels "ONE WAY" and
## "NO RETURN" and the bar, the same for every kind of one-way (OneWayKind): in the room the way leaves, a cyan arrow
## with a stroke across its tail pointing out through the exit ("-|->", LEAVE); in the room beyond, on the side the way
## comes in by, a small red cross ("x", BLOCKED; the user's look, 2026-10-29: "Make it red cross x instead of this new
## no return").
##
## Flat on the floor across a side, its tip to the side; over a way up or down it stands upright and turns to the eye,
## its tip up or down, as the way's arrow does (MapRoomView.way_arrow()). One shared mesh per look (ShapeLibrary.built()),
## a dark rim under the colour so it reads on grass, snow and stone alike, unshaded as the other floor marks.

const LEAVE: String = "leave"
const BLOCKED: String = "blocked"
## The colours: a cyan for the way out, a muted brick red for the way back that is not; set apart from every other mark
## (death's paler red, a climb's ochre, a fall's orange) and from the ground.
const COLOURS: Dictionary = {LEAVE: Color("5fd3e0"), BLOCKED: Color("b23a2c")}
const RIM: Color = Color(0.1, 0.11, 0.12)
## How long the arrow is, tail to tip, and how wide its head: "not very big", a twelfth of a room's side.
const LENGTH: float = 1.3
const HEAD: float = 0.46
const STROKE: float = 0.1
const RIM_GROW: float = 0.05
## The cross's span, each way, and its strokes' width.
const CROSS: float = 0.72
const CROSS_STROKE: float = 0.14
## The node's name, under the marker's "Marks".
const NAME: String = "OneWayMark"

## Stands the mark of `look` (LEAVE, BLOCKED) under `parent` at `at`: flat on the floor pointing along `normal`
## (horizontal), or, with `vertical` +1 or -1, upright pointing up or down and turned to the eye.
static func warm_drawn() -> Array[Dictionary]:
	var holder := Node3D.new()
	for look: String in COLOURS:
		for vertical: int in [0, 1]:
			stand(holder, look, Vector3.ZERO, Vector3.FORWARD, vertical)
	return [{"piece": holder}]

static func stand(parent: Node3D, look: String, at: Vector3, normal: Vector3, vertical: int = 0) -> MeshInstance3D:
	var mark := MeshInstance3D.new()
	mark.name = NAME
	mark.mesh = MaterialLibrary.shapes().built("one_way_mark|%s|%d" % [look, vertical], func() -> Mesh: return make(look, vertical))
	var flags: int = MaterialLibrary.UNSHADED | MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF
	if vertical != 0:
		flags |= MaterialLibrary.BILLBOARD_Y
	var paint: StandardMaterial3D = MaterialLibrary.standard(Color.WHITE, 1.0, flags)
	mark.material_override = paint
	mark.set_meta("opaque_material", paint)
	mark.set_meta("one_way_mark", look)
	DrawReach.none(mark)
	mark.position = at
	if vertical == 0:
		mark.rotation.y = Vector3.FORWARD.signed_angle_to(Vector3(normal.x, 0.0, normal.z), Vector3.UP)
	parent.add_child(mark)
	return mark

## The mesh of a look: the rim first, the colour over it. BLOCKED is the cross alone, centred, pointing nowhere. `vertical` 0 lies in the floor's plane with the tip at -Z;
## +1 / -1 stands in the XY plane with the tip up / down (for a Y billboard).
static func make(look: String, vertical: int = 0) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer: int in range(2):
		var grow: float = RIM_GROW if layer == 0 else 0.0
		var colour: Color = RIM if layer == 0 else COLOURS.get(look, COLOURS[LEAVE])
		var lift: float = 0.004 * layer
		if look == BLOCKED:
			# The cross alone: two strokes at a slant, about as wide as the arrow is long.
			var reach: float = CROSS * 0.5 + grow
			for slant: float in [1.0, -1.0]:
				_strip(surface, colour, vertical, lift, Vector2(-reach, -reach * slant), Vector2(reach, reach * slant), CROSS_STROKE + 2.0 * grow)
			continue
		var tail: float = -LENGTH * 0.5
		var neck: float = LENGTH * 0.5 - HEAD * 0.8
		# The shaft, tail to the head's base.
		_quad(surface, colour, vertical, lift, Vector2(0.0, tail - grow), Vector2(0.0, neck), STROKE + 2.0 * grow)
		# The head.
		_triangle(surface, colour, vertical, lift, [Vector2(-HEAD * 0.5 - grow * 1.6, neck - grow), Vector2(HEAD * 0.5 + grow * 1.6, neck - grow),
			Vector2(0.0, LENGTH * 0.5 + grow * 1.8)])
		var at: float = tail + LENGTH * 0.24
		# The stroke across the tail.
		_strip(surface, colour, vertical, lift, Vector2(-HEAD * 0.4 - grow, at), Vector2(HEAD * 0.4 + grow, at), STROKE + 2.0 * grow)
	return GpuReadback.made(surface)

## A point of the mark's plane: `p.x` across, `p.y` along the arrow (tip positive); `lift` out of the plane.
static func _point(vertical: int, p: Vector2, lift: float) -> Vector3:
	if vertical == 0:
		return Vector3(p.x, lift, -p.y)
	return Vector3(p.x, p.y * float(vertical), lift)

static func _triangle(surface: SurfaceTool, colour: Color, vertical: int, lift: float, points: Array) -> void:
	for p: Variant in points:
		surface.set_color(colour)
		surface.add_vertex(_point(vertical, p as Vector2, lift))

## A strip `width` wide from `from` to `to`.
static func _strip(surface: SurfaceTool, colour: Color, vertical: int, lift: float, from: Vector2, to: Vector2, width: float) -> void:
	var across: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	_triangle(surface, colour, vertical, lift, [from - across, from + across, to + across])
	_triangle(surface, colour, vertical, lift, [from - across, to + across, to - across])

## The shaft: a strip along the arrow.
static func _quad(surface: SurfaceTool, colour: Color, vertical: int, lift: float, from: Vector2, to: Vector2, width: float) -> void:
	_strip(surface, colour, vertical, lift, from, to, width)
