class_name GrowthStems
extends RefCounted
## The generated wood of a growth barrier (FEAT.91 package 4, GrowthBarrier): a bare stem with twigs (a living stem or, in DEAD's
## colour and thicker, a deadwood snag), a fallen trunk with its upturned root plate, an arching bramble of canes. Each one mesh of
## one surface in BARK (one draw a batch, BarrierBatch), made once per variant and shared (MaterialLibrary.shapes().built(); VARIANTS
## of each, a side takes one of each by its seed, so a side draws three meshes of them), drawn as any kit piece is
## (MapRoomView.shaded_material() of its surface's material, RoomBorders.lay_border()): a snag's grey, a cane's green and the shade are
## the instance's colour. No download, no licence: tapered cylinders (ShapeLibrary.make_cylinder()) joined by SurfaceTool.
##
## Frames: a stem stands from the origin up +y, one unit long (the instance scales it to its length); a trunk lies along x about the
## origin, one unit long, its root plate across its -x end; a bramble stands on the origin, about a unit wide along x, 0.7 high.

const VARIANTS: int = 3
## A fallen trunk's radius at its root end, and its root plate's reach, shares of its length.
const TRUNK_RADIUS: float = 0.055
const ROOT_REACH: float = 0.16
## Bark: a living stem's, and what deadwood's instance colour multiplies it by (weathered grey).
const BARK := Color(0.3, 0.25, 0.19)
const DEAD := Color(1.35, 1.32, 1.3)
## A bramble's canes, green-brown.
const CANE := Color(0.62, 0.66, 0.42)

## The colour a piece of `kind` is drawn in over BARK, its tone (RoomBorders.lay_border()): deadwood's grey, a cane's green, else white.
static func tone_of(kind: String) -> Color:
	match kind:
		"snag", "trunk":
			return DEAD
		"bramble":
			return Color(CANE.r / BARK.r, CANE.g / BARK.g, CANE.b / BARK.b)
	return Color.WHITE

## The mesh of `kind` ("stem", "trunk", "bramble") of variant `variant` (0..VARIANTS-1), made on first use and shared.
static func mesh(kind: String, variant: int) -> Mesh:
	var key: String = key_of(kind, variant)
	return MaterialLibrary.shapes().built(key, func() -> Mesh:
		FrameBudget.begin(&"kit.mesh.barrier")
		var made: Mesh = make(kind, key, MaterialLibrary.standard(BARK))
		FrameBudget.end(&"kit.mesh.barrier")
		return made)

## The shared mesh's key (mesh()), and every kind (BarrierPreload makes them ahead).
const KINDS: Array[String] = ["stem", "trunk", "bramble"]

static func key_of(kind: String, variant: int) -> String:
	return "growth_stems:%s:%d" % [kind, posmod(variant, VARIANTS)]

## Takes a mesh made ahead (make() on a worker, BarrierPreload) as the shared one of `key` where none is yet. Main thread.
static func adopt(key: String, made: Mesh) -> void:
	MaterialLibrary.shapes().built(key, func() -> Mesh: return made)

## The mesh of `kind` seeded by `key`, in `material` (MaterialLibrary.standard(BARK)), nothing kept. Thread-safe: no static
## state (BarrierPreload makes it on a worker).
static func make(kind: String, key: String, material: Material) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	match kind:
		"stem":
			_stem(tool, rng)
		"trunk":
			_trunk(tool, rng)
		_:
			_bramble(tool, rng)
	return GpuReadback.made(tool)

## A tapered piece from `from` along `dir` for `length`, radius `bottom` to `top`, into `tool`, in `frame`.
static func _segment(tool: SurfaceTool, from: Vector3, dir: Vector3, length: float, bottom: float, top: float, sides: int = 5,
		frame := Transform3D.IDENTITY) -> void:
	var piece := ShapeLibrary.make_cylinder(bottom, top, length, sides, 1)
	piece.cap_top = false
	piece.cap_bottom = false
	var aim: Vector3 = dir.normalized()
	GpuReadback.append(tool, piece, 0, frame * Transform3D(Basis(Quaternion(Vector3.UP, aim)), from + aim * length * 0.5))

## A bent line of segments from `from` along `dir`, bending by `bend` a joint, tapering `bottom` to `top`, in `frame`; its end.
static func _bough(tool: SurfaceTool, rng: RandomNumberGenerator, from: Vector3, dir: Vector3, length: float, bottom: float, top: float,
		joints: int, bend: float, sides: int = 5, frame := Transform3D.IDENTITY) -> Vector3:
	var at: Vector3 = from
	var aim: Vector3 = dir.normalized()
	for j: int in range(joints):
		var r0: float = lerpf(bottom, top, float(j) / joints)
		var r1: float = lerpf(bottom, top, float(j + 1) / joints)
		_segment(tool, at, aim, length / joints, r0, r1, sides, frame)
		at += aim * length / joints
		aim = (aim + Vector3(rng.randf_range(-bend, bend), 0.0, rng.randf_range(-bend, bend))).normalized()
	return at

## A stem: one unit long, a little crooked, with a few twigs in its upper half.
static func _stem(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var base: float = 0.038
	_bough(tool, rng, Vector3.ZERO, Vector3.UP, 1.0, base, 0.01, 4, 0.12)
	for k: int in range(rng.randi_range(2, 4)):
		var up: float = rng.randf_range(0.4, 0.9)
		var turn: float = rng.randf_range(0.0, TAU)
		var out := Vector3(cos(turn), rng.randf_range(0.5, 1.2), sin(turn))
		_bough(tool, rng, Vector3(0.0, up, 0.0), out, rng.randf_range(0.1, 0.22), base * 0.45, 0.003, 2, 0.3, 4)

## A fallen trunk: one unit long along x about its middle, thick at its root end (-x), a little crooked, broken at the top, a few
## branch stubs, and the root plate it was torn up with standing across its root end: roots spreading out of the butt, bent back
## along the trunk.
static func _trunk(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var at := Vector3(-0.5, 0.0, 0.0)
	var aim := Vector3.RIGHT
	for j: int in range(4):
		var r0: float = lerpf(TRUNK_RADIUS, TRUNK_RADIUS * 0.6, j / 4.0)
		var r1: float = lerpf(TRUNK_RADIUS, TRUNK_RADIUS * 0.6, (j + 1) / 4.0)
		_segment(tool, at, aim, 0.25, r0, r1, 7)
		at += aim * 0.25
		aim = (aim + Vector3(0.0, rng.randf_range(-0.06, 0.06), rng.randf_range(-0.1, 0.1))).normalized()
	for k: int in range(rng.randi_range(2, 4)):
		var along: float = rng.randf_range(-0.3, 0.4)
		var turn: float = rng.randf_range(0.0, TAU)
		var out := Vector3(rng.randf_range(0.2, 0.6), cos(turn), sin(turn))
		_segment(tool, Vector3(along, 0.0, 0.0), out, rng.randf_range(0.1, 0.22), TRUNK_RADIUS * 0.35, TRUNK_RADIUS * 0.15, 4)
	# the root plate: in its own frame the roots spread in x-y and bend toward +z, which is the trunk's +x
	var plate := Transform3D(Basis(Quaternion(Vector3.BACK, Vector3.RIGHT)).scaled(Vector3.ONE * ROOT_REACH * 2.0), Vector3(-0.48, 0.0, 0.0))
	var count: int = rng.randi_range(7, 9)
	for k: int in range(count):
		var turn: float = TAU * (float(k) + rng.randf_range(-0.3, 0.3)) / count
		var out := Vector3(cos(turn), sin(turn), rng.randf_range(-0.15, 0.25))
		_bough(tool, rng, out * 0.08, out, rng.randf_range(0.35, 0.6), 0.07, 0.008, 3, 0.25, 4, plate)

## A bramble: canes arching up out of the ground and down again, crossing each other.
static func _bramble(tool: SurfaceTool, rng: RandomNumberGenerator) -> void:
	for k: int in range(rng.randi_range(6, 8)):
		var from := Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.2, 0.2))
		var reach: float = rng.randf_range(0.45, 0.75) * (1.0 if rng.randf() < 0.5 else -1.0)
		var high: float = rng.randf_range(0.45, 0.75)
		var side: float = rng.randf_range(-0.25, 0.25)
		var last: Vector3 = from
		for j: int in range(1, 6):
			var f: float = float(j) / 5.0
			var at: Vector3 = from + Vector3(reach * f, high * sin(f * PI * 0.85), side * f)
			_segment(tool, last, at - last, (at - last).length(), lerpf(0.014, 0.006, f - 0.2), lerpf(0.014, 0.006, f), 4)
			last = at
