class_name OneWayMark
extends RefCounted
const LapSpy_one_way_mark = preload("res://tools/lap_spy.gd")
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
	LapSpy_one_way_mark.lap("one_way_mark:35")
	var holder := Node3D.new()
	LapSpy_one_way_mark.lap("one_way_mark:36")
	for look: String in COLOURS:
		LapSpy_one_way_mark.lap("one_way_mark:37")
		for vertical: int in [0, 1]:
			LapSpy_one_way_mark.lap("one_way_mark:38")
			stand(holder, look, Vector3.ZERO, Vector3.FORWARD, vertical)
	LapSpy_one_way_mark.lap("one_way_mark:39")
	return [{"piece": holder}]

static func stand(parent: Node3D, look: String, at: Vector3, normal: Vector3, vertical: int = 0) -> MeshInstance3D:
	LapSpy_one_way_mark.lap("one_way_mark:42")
	var mark := MeshInstance3D.new()
	LapSpy_one_way_mark.lap("one_way_mark:43")
	mark.name = NAME
	LapSpy_one_way_mark.lap("one_way_mark:44")
	mark.mesh = MaterialLibrary.shapes().built("one_way_mark|%s|%d" % [look, vertical], func() -> Mesh: return make(look, vertical))
	LapSpy_one_way_mark.lap("one_way_mark:45")
	var flags: int = MaterialLibrary.UNSHADED | MaterialLibrary.VERTEX_COLOURS | MaterialLibrary.CULL_OFF
	LapSpy_one_way_mark.lap("one_way_mark:46")
	if vertical != 0:
		LapSpy_one_way_mark.lap("one_way_mark:47")
		flags |= MaterialLibrary.BILLBOARD_Y
	LapSpy_one_way_mark.lap("one_way_mark:48")
	var paint: StandardMaterial3D = MaterialLibrary.standard(Color.WHITE, 1.0, flags)
	LapSpy_one_way_mark.lap("one_way_mark:49")
	mark.material_override = paint
	LapSpy_one_way_mark.lap("one_way_mark:50")
	mark.set_meta("opaque_material", paint)
	LapSpy_one_way_mark.lap("one_way_mark:51")
	mark.set_meta("one_way_mark", look)
	LapSpy_one_way_mark.lap("one_way_mark:52")
	DrawReach.none(mark)
	LapSpy_one_way_mark.lap("one_way_mark:53")
	mark.position = at
	LapSpy_one_way_mark.lap("one_way_mark:54")
	if vertical == 0:
		LapSpy_one_way_mark.lap("one_way_mark:55")
		mark.rotation.y = Vector3.FORWARD.signed_angle_to(Vector3(normal.x, 0.0, normal.z), Vector3.UP)
	LapSpy_one_way_mark.lap("one_way_mark:56")
	parent.add_child(mark)
	LapSpy_one_way_mark.lap("one_way_mark:57")
	return mark

## The mesh of a look: the rim first, the colour over it. BLOCKED is the cross alone, centred, pointing nowhere. `vertical` 0 lies in the floor's plane with the tip at -Z;
## +1 / -1 stands in the XY plane with the tip up / down (for a Y billboard).
static func make(look: String, vertical: int = 0) -> ArrayMesh:
	LapSpy_one_way_mark.lap("one_way_mark:62")
	var surface := SurfaceTool.new()
	LapSpy_one_way_mark.lap("one_way_mark:63")
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_one_way_mark.lap("one_way_mark:64")
	for layer: int in range(2):
		LapSpy_one_way_mark.lap("one_way_mark:65")
		var grow: float = RIM_GROW if layer == 0 else 0.0
		LapSpy_one_way_mark.lap("one_way_mark:66")
		var colour: Color = RIM if layer == 0 else COLOURS.get(look, COLOURS[LEAVE])
		LapSpy_one_way_mark.lap("one_way_mark:67")
		var lift: float = 0.004 * layer
		LapSpy_one_way_mark.lap("one_way_mark:68")
		if look == BLOCKED:
			# The cross alone: two strokes at a slant, about as wide as the arrow is long.
			LapSpy_one_way_mark.lap("one_way_mark:70")
			var reach: float = CROSS * 0.5 + grow
			LapSpy_one_way_mark.lap("one_way_mark:71")
			for slant: float in [1.0, -1.0]:
				LapSpy_one_way_mark.lap("one_way_mark:72")
				_strip(surface, colour, vertical, lift, Vector2(-reach, -reach * slant), Vector2(reach, reach * slant), CROSS_STROKE + 2.0 * grow)
			LapSpy_one_way_mark.lap("one_way_mark:73")
			continue
		LapSpy_one_way_mark.lap("one_way_mark:74")
		var tail: float = -LENGTH * 0.5
		LapSpy_one_way_mark.lap("one_way_mark:75")
		var neck: float = LENGTH * 0.5 - HEAD * 0.8
		# The shaft, tail to the head's base.
		LapSpy_one_way_mark.lap("one_way_mark:77")
		_quad(surface, colour, vertical, lift, Vector2(0.0, tail - grow), Vector2(0.0, neck), STROKE + 2.0 * grow)
		# The head.
		LapSpy_one_way_mark.lap("one_way_mark:79")
		_triangle(surface, colour, vertical, lift, [Vector2(-HEAD * 0.5 - grow * 1.6, neck - grow), Vector2(HEAD * 0.5 + grow * 1.6, neck - grow),
			Vector2(0.0, LENGTH * 0.5 + grow * 1.8)])
		LapSpy_one_way_mark.lap("one_way_mark:81")
		var at: float = tail + LENGTH * 0.24
		# The stroke across the tail.
		LapSpy_one_way_mark.lap("one_way_mark:83")
		_strip(surface, colour, vertical, lift, Vector2(-HEAD * 0.4 - grow, at), Vector2(HEAD * 0.4 + grow, at), STROKE + 2.0 * grow)
	LapSpy_one_way_mark.lap("one_way_mark:84")
	return GpuReadback.made(surface)

## A point of the mark's plane: `p.x` across, `p.y` along the arrow (tip positive); `lift` out of the plane.
static func _point(vertical: int, p: Vector2, lift: float) -> Vector3:
	LapSpy_one_way_mark.lap("one_way_mark:88")
	if vertical == 0:
		LapSpy_one_way_mark.lap("one_way_mark:89")
		return Vector3(p.x, lift, -p.y)
	LapSpy_one_way_mark.lap("one_way_mark:90")
	return Vector3(p.x, p.y * float(vertical), lift)

static func _triangle(surface: SurfaceTool, colour: Color, vertical: int, lift: float, points: Array) -> void:
	LapSpy_one_way_mark.lap("one_way_mark:93")
	for p: Variant in points:
		LapSpy_one_way_mark.lap("one_way_mark:94")
		surface.set_color(colour)
		LapSpy_one_way_mark.lap("one_way_mark:95")
		surface.add_vertex(_point(vertical, p as Vector2, lift))

## A strip `width` wide from `from` to `to`.
static func _strip(surface: SurfaceTool, colour: Color, vertical: int, lift: float, from: Vector2, to: Vector2, width: float) -> void:
	LapSpy_one_way_mark.lap("one_way_mark:99")
	var across: Vector2 = (to - from).normalized().orthogonal() * width * 0.5
	LapSpy_one_way_mark.lap("one_way_mark:100")
	_triangle(surface, colour, vertical, lift, [from - across, from + across, to + across])
	LapSpy_one_way_mark.lap("one_way_mark:101")
	_triangle(surface, colour, vertical, lift, [from - across, to + across, to - across])

## The shaft: a strip along the arrow.
static func _quad(surface: SurfaceTool, colour: Color, vertical: int, lift: float, from: Vector2, to: Vector2, width: float) -> void:
	LapSpy_one_way_mark.lap("one_way_mark:105")
	_strip(surface, colour, vertical, lift, from, to, width)
