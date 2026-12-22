class_name SignKit
extends RefCounted

# How a sign looks, all of it in one place (the user, 2026-10-29: "the 'road signs' look way too modern. We need to
# redesign them into normal middle ages signs, with may be some hand drawn stuff on them"): weathered wooden posts, boards
# cut by hand -- uneven edges, a pointed, notched or clipped end, never a perfect rectangle or a disc -- nailed on with
# iron nails and painted by hand in tar black, ochre and madder. Muted earthy colours only, shaded, nothing glowing.
#
# Three kinds of sign, each its own silhouette so that they never read for one another:
#   - the warnings (warning_sign(); the user, 2026-10-29: special and recognisable at once): a short sturdy post and a
#     diamond edged in a band of madder or ochre, one big symbol, no words -- a climb, no riding, a fall, a way that
#     hurts, no fleeing, a deathtrap (on a taller, darker post), the sun's death for a troll, no portal. RoomExits
#     stands them at their exit, a room's warning at the way into it;
#   - the signpost the rooms' words name (fingerpost(): the prop kind `signpost`, data/props/rules.json), for help and
#     immersion: fingerboards on a tall post under a cap;
#   - a shop's trade sign (trade_sign(): the kind `sign_trade`, its appearance the trade's emblem, EMBLEMS): a board hung
#     from an iron bracket with the emblem painted on it.
# Each is built of a RoomObjectView's shared shapes and looks (ShapeLibrary.built(), MaterialLibrary), its front at +Z.
# No words anywhere: the map does not hold what a sign reads, and a warning's symbol says it.

## The warning signs (warning_sign()), by what they warn of: an exit's flags (a climb across a side, a fall, a way that
## hurts, a way no one flees by) and the room a way leads into (no riding there, a deathtrap, the sun's death for a
## troll, no portal reaching it).
const CLIMB: String = "climb"
const NO_RIDE: String = "no_ride"
const FALL: String = "fall"
const DAMAGE: String = "damage"
const NO_FLEE: String = "no_flee"
const DEATH: String = "death"
const SUNDEATH: String = "sundeath"
const NO_PORTAL: String = "no_portal"
const WARNINGS: Array[String] = [CLIMB, NO_RIDE, FALL, DAMAGE, NO_FLEE, DEATH, SUNDEATH, NO_PORTAL]
## The warnings of harm, banded in madder; the others, advice, in ochre.
const HARMS: Array[String] = [FALL, DAMAGE, NO_FLEE, DEATH, SUNDEATH]

## The looks: the post's old dark wood, the boards' paler weathered planks (one silvered grey), the cap's darker
## shingle wood, tar-black paint, a worn ochre, a faded madder red and the nails' iron.
const POST_WOOD := Color(0.31, 0.26, 0.2)
const BOARD_WOOD := Color(0.5, 0.42, 0.31)
const GREY_BOARD := Color(0.46, 0.43, 0.37)
const CAP_WOOD := Color(0.26, 0.21, 0.16)
const INK := Color(0.15, 0.12, 0.1)
const OCHRE := Color(0.57, 0.44, 0.24)
const MADDER := Color(0.46, 0.2, 0.14)
const IRON := Color(0.17, 0.16, 0.15)

## How high a signpost stands; a warning's short sturdy post and the middle of its diamond (a death sign's taller,
## thicker and darker); and how wide the diamond is from corner to corner.
const FINGERPOST_HEIGHT: float = 2.1
const WARNING_HEIGHT: float = 1.15
const WARNING_CENTRE: float = 1.12
const DEATH_HEIGHT: float = 1.45
const DEATH_CENTRE: float = 1.02
const DIAMOND: float = 0.74
const WARNING_POST := Color(0.29, 0.24, 0.19)
const DEATH_POST := Color(0.17, 0.14, 0.12)
## The skull on a deathtrap's post (the user, 2026-10-29: "For the deathtrap though - keep the skull, ok?"): old bone.
const BONE := Color(0.72, 0.68, 0.58)
## The post's square, hewn section, and how deep a board is.
const POST_WIDTH: float = 0.11
const BOARD_THICK: float = 0.035
# --- The pieces every sign is made of -------------------------------------------------------------------------------

## A board's outline in its own plane, `length` along X and `height` along Y, centred: its two ends each "point" (an
## arrow's head), "notch" (a swallowtail cut in), "gable" (a pointed top, along Y) or "cut" (sawn a little askew), its
## long edges wandering by a few millimetres, `seed` choosing how.
static func outline(length: float, height: float, start: String, end: String, seed: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var half_l: float = length * 0.5
	var half_h: float = height * 0.5
	var wobble: float = height * 0.05
	var points := PackedVector2Array()
	# The bottom edge, left to right, then the end, the top edge right to left and the start: counter-clockwise.
	var steps: int = 4
	var right: Array[Vector2] = end_points(half_l, half_h, end, rng)
	var left: Array[Vector2] = end_points(half_l, half_h, start, rng)
	var bottom_from: float = -left[0].x
	var bottom_to: float = right[0].x
	for i: int in range(steps + 1):
		var x: float = lerpf(bottom_from, bottom_to, float(i) / steps)
		var y: float = -half_h + (rng.randf_range(-wobble, wobble) if i > 0 and i < steps else 0.0)
		points.append(Vector2(x, y))
	for i: int in range(1, right.size() - 1):
		points.append(right[i])
	var top_from: float = right[right.size() - 1].x
	var top_to: float = -left[left.size() - 1].x
	for i: int in range(steps + 1):
		var x: float = lerpf(top_from, top_to, float(i) / steps)
		var y: float = half_h + (rng.randf_range(-wobble, wobble) if i > 0 and i < steps else 0.0)
		points.append(Vector2(x, y))
	for i: int in range(left.size() - 2, 0, -1):
		points.append(Vector2(-left[i].x, left[i].y))
	return points

## The right-hand end of a board of half-length `half_l` and half-height `half_h`, bottom to top, as `shape` cuts it
## (outline()); its first and last points are where the long edges meet it. The left end is its mirror.
static func end_points(half_l: float, half_h: float, shape: String, rng: RandomNumberGenerator) -> Array[Vector2]:
	var skew: float = rng.randf_range(-0.012, 0.012)
	match shape:
		"point":
			var reach: float = half_h * 1.15
			return [Vector2(half_l - reach, -half_h), Vector2(half_l, rng.randf_range(-0.01, 0.01)), Vector2(half_l - reach, half_h)]
		"notch":
			var depth: float = half_h * 0.8
			return [Vector2(half_l, -half_h), Vector2(half_l - depth, 0.0), Vector2(half_l, half_h)]
		_:
			return [Vector2(half_l + skew, -half_h), Vector2(half_l - skew, half_h)]

## A board standing up instead (a tall board with a pointed top, a hanging board): its outline turned a quarter, its
## `top` "gable" or "cut", its foot "cut", its corners clipped where `clipped`.
static func upright_outline(width: float, height: float, top: String, seed: int, clipped: bool = false) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var half_w: float = width * 0.5
	var half_h: float = height * 0.5
	var wobble: float = width * 0.025
	var clip: float = width * 0.12 if clipped else 0.0
	var points := PackedVector2Array()
	points.append(Vector2(-half_w + clip, -half_h + rng.randf_range(-0.01, 0.01)))
	points.append(Vector2(half_w - clip, -half_h + rng.randf_range(-0.01, 0.01)))
	if clipped:
		points.append(Vector2(half_w, -half_h + clip))
	for i: int in range(1, 4):
		points.append(Vector2(half_w + rng.randf_range(-wobble, wobble), lerpf(-half_h, half_h, i / 4.0)))
	if top == "gable":
		var rise: float = width * 0.42
		points.append(Vector2(half_w, half_h - rise))
		points.append(Vector2(rng.randf_range(-0.01, 0.01), half_h))
		points.append(Vector2(-half_w, half_h - rise))
	else:
		if clipped:
			points.append(Vector2(half_w, half_h - clip))
		points.append(Vector2(half_w - clip, half_h + rng.randf_range(-0.01, 0.01)))
		points.append(Vector2(-half_w + clip, half_h + rng.randf_range(-0.01, 0.01)))
		if clipped:
			points.append(Vector2(-half_w, half_h - clip))
	for i: int in range(3, 0, -1):
		points.append(Vector2(-half_w + rng.randf_range(-wobble, wobble), lerpf(-half_h, half_h, i / 4.0)))
	if clipped:
		points.append(Vector2(-half_w, -half_h + clip))
	return points

## A board of `points` (outline(), upright_outline(): counter-clockwise in X and Y), `thick` deep about Z: its two
## faces and its sawn edges, flat-shaded, the face a little darker towards its foot where the rain runs off it.
static func board_mesh(points: PackedVector2Array, thick: float) -> ArrayMesh:
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low: float = INF
	var high: float = -INF
	for point: Vector2 in points:
		low = minf(low, point.y)
		high = maxf(high, point.y)
	var shade := func(point: Vector2) -> Color:
		var up: float = clampf((point.y - low) / maxf(high - low, 0.001), 0.0, 1.0)
		return Color.WHITE.darkened(0.22 * (1.0 - up))
	var half: float = thick * 0.5
	# Godot's front faces wind clockwise as seen: the counter-clockwise outline turned for the front, kept for the back.
	for i: int in range(0, triangles.size(), 3):
		for k: int in [0, 2, 1]:
			var point: Vector2 = points[triangles[i + k]]
			tool.set_normal(Vector3.BACK)
			var shaded: Color = shade.call(point)
			tool.set_color(shaded)
			tool.add_vertex(Vector3(point.x, point.y, half))
		for k: int in [0, 1, 2]:
			var point: Vector2 = points[triangles[i + k]]
			tool.set_normal(Vector3.FORWARD)
			var shaded: Color = shade.call(point)
			tool.set_color(shaded)
			tool.add_vertex(Vector3(point.x, point.y, -half))
	for i: int in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		var out := Vector3(b.y - a.y, a.x - b.x, 0.0).normalized()
		var grain := Color(0.82, 0.82, 0.82)
		for corner: Vector3 in [Vector3(a.x, a.y, half), Vector3(b.x, b.y, half), Vector3(b.x, b.y, -half),
				Vector3(a.x, a.y, half), Vector3(b.x, b.y, -half), Vector3(a.x, a.y, -half)]:
			tool.set_normal(out)
			tool.set_color(grain)
			tool.add_vertex(corner)
	return GpuReadback.made(tool)

## A shared board (board_mesh()) by its shape: the same key, the same mesh.
static func board(view: RoomObjectView, key: String, points: PackedVector2Array, thick: float = BOARD_THICK) -> Mesh:
	return view.shapes.built("signboard|%s|%.3f" % [key, thick], func() -> Mesh: return board_mesh(points, thick))

## The look of a board's wood, weathered by its vertex colours (board_mesh()).
static func wood(view: RoomObjectView, colour: Color) -> StandardMaterial3D:
	return view.material(colour, 0.93, MaterialLibrary.VERTEX_COLOURS)

## A piece of `shape` in `look` under `parent`, at `at`, turned by `basis`.
static func piece(parent: Node3D, shape: Mesh, at: Vector3, look: Material, basis: Basis = Basis.IDENTITY, name: String = "") -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = shape
	part.material_override = look
	part.transform = Transform3D(basis, at)
	if not name.is_empty():
		part.name = name
	# Readable names for the pieces of one name (Nail, Nail2, ...), so that they are known by them.
	parent.add_child(part, not name.is_empty())
	return part

## The post: a square hewn baulk `height` tall (a little of it in the ground), a carved pyramid finial on its top and
## over it a small gabled cap of two shingle boards, so that rain runs off the end grain.
static func post(view: RoomObjectView, height: float, with_cap: bool = true) -> void:
	var dark: StandardMaterial3D = view.material(POST_WOOD, 0.95)
	piece(view, view.shapes.box(Vector3(POST_WIDTH, height + 0.12, POST_WIDTH)), Vector3(0, (height - 0.12) * 0.5, 0), dark,
		Basis.IDENTITY, "Post")
	# The finial: a four-sided point on a collar.
	piece(view, view.shapes.box(Vector3(POST_WIDTH + 0.03, 0.035, POST_WIDTH + 0.03)), Vector3(0, height + 0.0175, 0), dark)
	piece(view, view.shapes.cylinder(0.085, 0.0, 0.17, 4), Vector3(0, height + 0.12, 0), dark, Basis(Vector3.UP, PI * 0.25), "Finial")
	if with_cap:
		cap(view, view, Vector3(0, height - 0.02, 0), POST_WIDTH + 0.12, POST_WIDTH + 0.18)

## A little gabled cap of two boards meeting at a ridge along X, `across` wide and `deep` from eave to eave, its ridge at
## `at` (the finial's collar pokes through it).
static func cap(view: RoomObjectView, parent: Node3D, at: Vector3, across: float, deep: float) -> void:
	var shingle: StandardMaterial3D = view.material(CAP_WOOD, 0.95)
	var slope: float = 0.6
	var leaf: float = deep * 0.5 / cos(slope)
	for side: float in [-1.0, 1.0]:
		var basis := Basis(Vector3.RIGHT, slope * side)
		var centre: Vector3 = at + Vector3(0, -sin(slope) * leaf * 0.5, side * cos(slope) * leaf * 0.5)
		piece(parent, view.shapes.box(Vector3(across, 0.02, leaf)), centre, shingle, basis, "Cap")

## Iron nail heads on a board's face at `z`, one at each of `points` (x, y in the board's plane).
static func nails(view: RoomObjectView, parent: Node3D, points: Array[Vector2], z: float) -> void:
	var iron: StandardMaterial3D = view.material(IRON, 0.7, 0, 0.3)
	for point: Vector2 in points:
		piece(parent, view.shapes.cylinder(0.011, 0.009, 0.01, 6), Vector3(point.x, point.y, z), iron, Basis(Vector3.RIGHT, PI * 0.5), "Nail")

## A brush stroke of paint on a board's face at `z`, from `a` to `b` in its plane, `width` wide.
static func stroke(view: RoomObjectView, parent: Node3D, a: Vector2, b: Vector2, width: float, paint: Material, z: float) -> MeshInstance3D:
	var along: Vector2 = b - a
	var middle: Vector2 = (a + b) * 0.5
	return piece(parent, view.shapes.box(Vector3(maxf(along.length(), width), width, 0.004)), Vector3(middle.x, middle.y, z), paint,
		Basis(Vector3.BACK, along.angle()), "Stroke")

## A wobbly hand-drawn line through `points`, each stroke a little off the true.
static func line(view: RoomObjectView, parent: Node3D, points: Array[Vector2], width: float, paint: Material, z: float) -> void:
	for i: int in range(points.size() - 1):
		stroke(view, parent, points[i], points[i + 1], width, paint, z)

## A frame on a board's face: a child of `board` turned so that its +Z is the face's outward normal (`front` true:
## the board's +Z; false: its -Z, the frame turned half round so that what is painted on it reads the right way).
static func face(plank: Node3D, front: bool) -> Node3D:
	var frame := Node3D.new()
	frame.name = "Face" if front else "Back"
	if not front:
		frame.rotation.y = PI
	plank.add_child(frame)
	return frame

# --- The warning signs -----------------------------------------------------------------------------------------------

## A diamond board's outline, `size` from corner to corner, each corner clipped a little and its edges wandering.
static func diamond_outline(size: float, seed: int) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var h: float = size * 0.5
	var clip: float = size * 0.05
	var points := PackedVector2Array()
	for corner: Vector2 in [Vector2(0, -h), Vector2(h, 0), Vector2(0, h), Vector2(-h, 0)]:
		var next: Vector2 = Vector2(-corner.y, corner.x)
		var toward_prev: Vector2 = (Vector2(corner.y, -corner.x) - corner).normalized()
		var toward_next: Vector2 = (next - corner).normalized()
		points.append(corner + toward_prev * clip)
		points.append(corner + toward_next * clip)
		var middle: Vector2 = (corner + next) * 0.5
		points.append(middle + middle.normalized() * rng.randf_range(-0.008, 0.008))
	return points

## A warning sign of `kind` (WARNINGS) standing at its origin, its front at +Z: the one shape every warning shares, so
## that it is known at once and never taken for a shop's board or a signpost -- a short sturdy post and on it a
## diamond board edged in a band of madder (harm, HARMS) or ochre (advice), one big symbol painted on it and no words.
## A deathtrap's stands taller on a thicker, nearly black post with a skull on its top (the user: "keep the skull"), its
## diamond lower down. `seed` leans it a little its own way.
const SKULL_TURN_STEP: float = 0.1

static func warning_sign(kind: String, seed: int = 0) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var sign := RoomObjectView.new()
	var deadly: bool = kind == DEATH
	var skull_turn: float = snappedf(rng.randf_range(-0.2, 0.2), SKULL_TURN_STEP) if deadly else 0.0
	if PropPrefabs.on():
		PropPrefabs.held().shape(sign, "warning|%s|%.1f" % [kind, skull_turn], warning_board.bind(sign, kind, skull_turn))
	else:
		warning_board(sign, kind, skull_turn)
	sign.rotation = Vector3(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.1, 0.1), rng.randf_range(-0.03, 0.03))
	var holder := Node3D.new()
	holder.add_child(sign)
	return holder

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for kind: String in WARNINGS:
		drawn.append({"piece": warning_sign(kind)})
	for emblem_name: String in PAINTED:
		var view := RoomObjectView.new()
		trade_sign(view, emblem_name)
		drawn.append({"piece": view})
	return drawn

static func warning_board(sign: RoomObjectView, kind: String, skull_turn: float) -> void:
	sign.shape_kind = "warning_" + kind
	var deadly: bool = kind == DEATH
	var height: float = DEATH_HEIGHT if deadly else WARNING_HEIGHT
	var centre: float = DEATH_CENTRE if deadly else WARNING_CENTRE
	var width: float = POST_WIDTH * (1.7 if deadly else 1.3)
	var dark: StandardMaterial3D = sign.material(DEATH_POST if deadly else WARNING_POST, 0.95)
	piece(sign, sign.shapes.box(Vector3(width, height + 0.12, width)), Vector3(0, (height - 0.12) * 0.5, 0), dark, Basis.IDENTITY, "Post")
	piece(sign, sign.shapes.box(Vector3(width + 0.04, 0.04, width + 0.04)), Vector3(0, height + 0.02, 0), dark, Basis.IDENTITY, "Cap")
	var size: float = DIAMOND * (1.08 if deadly else 1.0)
	var front_z: float = width * 0.5 + BOARD_THICK * 0.5
	var band_look: Color = MADDER if kind in HARMS else OCHRE
	var band: MeshInstance3D = piece(sign, board(sign, "diamond|%.2f" % size, diamond_outline(size, 5)), Vector3(0, centre, front_z),
		wood(sign, band_look), Basis.IDENTITY, "Band")
	var plank: MeshInstance3D = piece(sign, board(sign, "diamond|%.2f" % (size * 0.8), diamond_outline(size * 0.8, 9), BOARD_THICK * 0.6),
		Vector3(0, centre, front_z + BOARD_THICK * 0.8), wood(sign, BOARD_WOOD), Basis.IDENTITY, "Board")
	var paint_z: float = BOARD_THICK * 0.3 + 0.002
	var front: Node3D = face(plank, true)
	var field := Node3D.new()
	field.name = "Symbol"
	field.scale = Vector3(1.25, 1.25, 1.0) * (1.08 if deadly else 1.0)
	front.add_child(field)
	symbol(sign, field, kind, paint_z)
	nails(sign, band, [Vector2(0, size * 0.42), Vector2(0, -size * 0.42)] as Array[Vector2], BOARD_THICK * 0.5 + 0.002)
	if deadly:
		sign.skull(Vector3(0, height + 0.02, 0.0), skull_turn, sign.material(BONE, 0.9))
		sign.get_child(sign.get_child_count() - 1).name = "Skull"
	sign.set_meta("warning", kind)

## A figure drawn as a child draws one: a head, a body, arms and legs, `pose` "stand", "run" or "fall", centred on `at`,
## `tall` from head to foot, turned by `turn` (radians).
static func figure(view: RoomObjectView, parent: Node3D, at: Vector2, tall: float, pose: String, turn: float, paint: Material, z: float) -> void:
	var w: float = tall * 0.09
	var place := func(p: Vector2) -> Vector2: return at + p.rotated(turn) * tall
	var head: Array[Vector2] = []
	for point: Vector2 in arc(Vector2(0, 0.4), Vector2(0.09, 0.09), 0.0, TAU, 6):
		head.append(place.call(point))
	line(view, parent, head, w * 0.8, paint, z)
	var neck: Vector2 = Vector2(0, 0.3)
	var hip: Vector2 = Vector2(0, -0.05) if pose != "run" else Vector2(-0.05, -0.05)
	line(view, parent, [place.call(neck), place.call(hip)] as Array[Vector2], w, paint, z)
	var limbs: Array = []
	match pose:
		"run":
			limbs = [[neck + Vector2(0, -0.05), Vector2(0.22, 0.2)], [neck + Vector2(0, -0.05), Vector2(-0.18, 0.05)],
				[hip, Vector2(0.18, -0.25)], [hip, Vector2(-0.22, -0.4)]]
		"fall":
			limbs = [[neck + Vector2(0, -0.05), Vector2(-0.22, 0.32)], [neck + Vector2(0, -0.05), Vector2(0.22, 0.34)],
				[hip, Vector2(-0.16, -0.42)], [hip, Vector2(0.2, -0.3)]]
		_:
			limbs = [[neck + Vector2(0, -0.05), Vector2(-0.16, 0.0)], [neck + Vector2(0, -0.05), Vector2(0.16, 0.0)],
				[hip, Vector2(-0.1, -0.45)], [hip, Vector2(0.1, -0.45)]]
	for limb: Array in limbs:
		var limb_from: Vector2 = limb[0]
		var limb_to: Vector2 = limb[1]
		var placed_from: Vector2 = place.call(limb_from)
		var placed_to: Vector2 = place.call(limb_to)
		line(view, parent, [placed_from, placed_to] as Array[Vector2], w * 0.85, paint, z)

## A warning's symbol (WARNINGS), big and bold, painted on its diamond's face at `z` within about 0.42 square: tar black
## for the drawing, madder where a thing is crossed out or hurts, ochre for light.
static func symbol(view: RoomObjectView, side: Node3D, kind: String, z: float) -> void:
	var ink: StandardMaterial3D = view.material(INK, 0.95)
	var ochre: StandardMaterial3D = view.material(OCHRE, 0.95)
	var madder: StandardMaterial3D = view.material(MADDER, 0.95)
	var w: float = 0.022
	var paint := func(points: Array, look: Material, width: float) -> void:
		var through: Array[Vector2] = []
		through.assign(points)
		line(view, side, through, width, look, z)
	var cross := func(r: float) -> void:
		var strike: MeshInstance3D = stroke(view, side, Vector2(-r, -r), Vector2(r, r), 0.03, madder, z + 0.002)
		strike.name = "Strike"
		stroke(view, side, Vector2(-r, r), Vector2(r, -r), 0.03, madder, z + 0.002)
	match kind:
		CLIMB:
			paint.call(pts([-0.06, -0.16, -0.055, 0.0, -0.062, 0.16]), ink, w)
			paint.call(pts([0.06, -0.16, 0.065, 0.0, 0.058, 0.16]), ink, w)
			for rung: float in [-0.11, -0.04, 0.03, 0.1]:
				paint.call(pts([-0.065, rung, 0.065, rung + 0.006]), ink, w * 0.8)
		NO_RIDE:
			horse(view, side, Vector2(0.0, 0.0), ink, z)
			cross.call(0.13)
		FALL:
			# A ledge, the drop under it, and one going over it head first.
			paint.call(pts([-0.17, 0.04, -0.03, 0.04, -0.03, -0.17]), ink, w * 1.3)
			figure(view, side, Vector2(0.07, -0.04), 0.22, "fall", 2.4, ink, z)
			paint.call(pts([0.0, 0.1, 0.03, 0.15]), ochre, 0.012)
			paint.call(pts([0.06, 0.1, 0.09, 0.16]), ochre, 0.012)
		DAMAGE:
			paint.call(pts([0.04, 0.17, -0.07, 0.02, 0.03, 0.0, -0.06, -0.17, 0.09, 0.03, -0.01, 0.05, 0.08, 0.17]), madder, 0.03)
			paint.call(pts([0.04, 0.17, -0.07, 0.02, 0.03, 0.0, -0.06, -0.17]), ink, 0.01)
		NO_FLEE:
			figure(view, side, Vector2(0.0, 0.0), 0.3, "run", 0.0, ink, z)
			cross.call(0.13)
		DEATH:
			# A skull: the cranium, the eyes and nose painted in, the jaw and its teeth.
			paint.call(arc(Vector2(0, 0.03), Vector2(0.11, 0.11), -0.35, PI + 0.35, 9), ink, w)
			paint.call(pts([-0.105, -0.01, -0.07, -0.08, 0.07, -0.08, 0.105, -0.01]), ink, w)
			for x: float in [-0.045, 0.045]:
				paint.call(arc(Vector2(x, 0.02), Vector2(0.022, 0.022), 0.0, TAU, 5), ink, 0.026)
			paint.call(pts([0.0, -0.02, -0.012, -0.045, 0.012, -0.045, 0.0, -0.02]), ink, 0.012)
			for x: float in [-0.04, 0.0, 0.04]:
				paint.call(pts([x, -0.08, x, -0.12]), ink, 0.014)
			paint.call(pts([-0.06, -0.12, 0.06, -0.12]), ink, 0.014)
			# Two bones crossed under it.
			paint.call(pts([-0.15, -0.17, 0.15, -0.1]), ochre, 0.018)
			paint.call(pts([-0.15, -0.1, 0.15, -0.17]), ochre, 0.018)
		SUNDEATH:
			# The sun over a troll's head: a ring with rays, and under it the head, its ears and tusks.
			paint.call(arc(Vector2(0, 0.1), Vector2(0.045, 0.045), 0.0, TAU, 7), ochre, 0.03)
			for k: int in range(8):
				var t: float = k * TAU / 8.0
				paint.call([Vector2(0, 0.1) + Vector2(cos(t), sin(t)) * 0.065, Vector2(0, 0.1) + Vector2(cos(t), sin(t)) * 0.1], madder, 0.014)
			paint.call(arc(Vector2(0, -0.09), Vector2(0.085, 0.075), 0.0, TAU, 8), ink, w)
			paint.call(pts([-0.085, -0.07, -0.13, -0.04]), ink, w * 0.8)
			paint.call(pts([0.085, -0.07, 0.13, -0.04]), ink, w * 0.8)
			for x: float in [-0.03, 0.03]:
				paint.call(pts([x, -0.06, x, -0.075]), madder, 0.016)
			paint.call(pts([-0.035, -0.12, 0.035, -0.12]), ink, 0.012)
			paint.call(pts([-0.03, -0.12, -0.03, -0.1]), ochre, 0.01)
			paint.call(pts([0.03, -0.12, 0.03, -0.1]), ochre, 0.01)
		NO_PORTAL:
			# A portal's swirl, crossed out.
			var spiral: Array[Vector2] = []
			for k: int in range(16):
				var t: float = k * 0.75
				spiral.append(Vector2(cos(t), sin(t)) * (0.02 + k * 0.008))
			paint.call(spiral, ink, w * 0.9)
			cross.call(0.13)

## A horse drawn in a few brush strokes, facing +X, centred on `at`: back, belly, neck, head, four legs and a tail.
static func horse(view: RoomObjectView, parent: Node3D, at: Vector2, paint: Material, z: float) -> void:
	var o: Vector2 = at
	var w: float = 0.016
	line(view, parent, [o + Vector2(-0.1, 0.03), o + Vector2(0.0, 0.035), o + Vector2(0.08, 0.035)], w * 1.6, paint, z)
	line(view, parent, [o + Vector2(-0.1, -0.005), o + Vector2(0.08, 0.0)], w * 1.6, paint, z)
	line(view, parent, [o + Vector2(0.075, 0.03), o + Vector2(0.11, 0.09), o + Vector2(0.15, 0.065)], w * 1.2, paint, z)
	for leg: Array in [[-0.09, -0.01], [-0.06, 0.01], [0.05, -0.008], [0.075, 0.012]]:
		var leg_x: float = TypedRead.num_of(leg[0])
		var leg_slant: float = TypedRead.num_of(leg[1])
		line(view, parent, [o + Vector2(leg_x, -0.005), o + Vector2(leg_x + leg_slant, -0.09)], w * 0.8, paint, z)
	line(view, parent, [o + Vector2(-0.1, 0.03), o + Vector2(-0.135, -0.02), o + Vector2(-0.13, -0.05)], w * 0.8, paint, z)

# --- The signpost and the trade post --------------------------------------------------------------------------------

## A signpost (the prop kind `signpost`): a tall post under its cap with two or three fingerboards at different heights
## and bearings, each with a pointed end and a notched or sawn tail, nailed on, an arrow painted towards its point and
## a line of worn hand-painted letters no longer to be read. `variety` chooses the arms (the same for the same slot).
static func fingerpost(view: RoomObjectView, variety: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = variety
	post(view, FINGERPOST_HEIGHT)
	var ink: StandardMaterial3D = view.material(INK, 0.95)
	var ochre: StandardMaterial3D = view.material(OCHRE, 0.95)
	var paint_z: float = BOARD_THICK * 0.5 + 0.002
	var bearings: Array[float] = [0.0, PI * 0.5, PI, -PI * 0.5, PI * 0.25, -PI * 0.75]
	var count: int = 2 + rng.randi_range(0, 1)
	var first: int = rng.randi_range(0, 3)
	for i: int in range(count):
		var bearing: float = bearings[(first + i * 2 + int(i == 2)) % bearings.size()] + rng.randf_range(-0.12, 0.12)
		var length: float = rng.randf_range(0.78, 0.95)
		var height: float = 0.17
		var arm := Node3D.new()
		arm.name = "Arm"
		arm.position = Vector3(0, FINGERPOST_HEIGHT - 0.3 - 0.24 * i, 0)
		arm.rotation.y = bearing
		view.add_child(arm, true)
		# Along X out from the post's face, its tail behind the post, tipped a little as an old arm sags.
		var tail: String = "notch" if rng.randf() < 0.5 else "cut"
		var shape: int = (variety + i) % 4
		var plank: MeshInstance3D = piece(arm, board(view, "finger|%s|%d|%.2f" % [tail, shape, length],
			outline(length, height, tail, "point", shape)), Vector3(length * 0.5 - 0.12, 0, POST_WIDTH * 0.5 + BOARD_THICK * 0.5),
			wood(view, BOARD_WOOD if i != 1 else GREY_BOARD), Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), "Board")
		for front: bool in [true, false]:
			var side: Node3D = face(plank, front)
			var dir: float = 1.0 if front else -1.0
			var tip: float = length * 0.5 * dir
			line(view, side, [Vector2(tip - 0.34 * dir, -0.045), Vector2(tip - 0.13 * dir, -0.043)], 0.016, ochre, paint_z)
			line(view, side, [Vector2(tip - 0.19 * dir, -0.01), Vector2(tip - 0.12 * dir, -0.043), Vector2(tip - 0.19 * dir, -0.075)], 0.015, ochre, paint_z)
			# The worn lettering: short strokes of a hand in a row, most of the paint gone.
			var x: float = -length * 0.5 + 0.12
			while x < length * 0.5 - 0.3:
				if rng.randf() < 0.75:
					var lean: float = rng.randf_range(-0.012, 0.012)
					stroke(view, side, Vector2((x + lean) * dir, 0.005), Vector2((x - lean) * dir, 0.05 + rng.randf_range(-0.01, 0.005)),
						0.011, ink, paint_z)
				x += rng.randf_range(0.03, 0.055)
			nails(view, side, [Vector2(-length * 0.5 + 0.12, 0.05), Vector2(-length * 0.5 + 0.12, -0.05)] as Array[Vector2], paint_z)
	view.set_meta("arms", count)

## The emblems a trade sign may carry (its kind's appearance), each painted in a few brush strokes (emblem()): the
## shops' trades as the map gives them (data/props/rules.json, the sign-* rules: a shop's flags or its name) and a
## simple mark for each guild.
const EMBLEMS: Array[String] = ["tankard", "anvil", "loaf", "bottle", "sword", "shield", "needle", "scroll", "sack", "meat",
	"fish", "gem", "boot", "key", "bow", "jug", "pipe", "saw", "horseshoe", "coin",
	"warrior", "mage", "cleric", "ranger", "scout", "guild"]
## How high a trade sign's post stands, and where its iron bracket holds the board out over the way (+X).
const TRADE_POST_HEIGHT: float = 2.15
const BRACKET_HEIGHT: float = 1.95
const BRACKET_REACH: float = 0.8
const TRADE_BOARD := Vector2(0.56, 0.46)
## The inns whose own painted board hangs there (materials.json holds the picture), from a post as tall as a street-lamp's.
const PAINTED: Array[String] = ["prancing_pony"]
const INN_POST_HEIGHT: float = 3.6

## A shop's trade sign (the kind `sign_trade`, the trade's emblem its appearance): a post under its cap, an iron bracket
## from it with a brace and a curl, and a board with clipped corners hung from the bracket by rings, its trade's
## emblem painted on both faces by hand inside a painted border. No words: the map does not say what the shop is called.
static func trade_sign(view: RoomObjectView, emblem_name: String) -> void:
	if emblem_name in PAINTED:
		post(view, INN_POST_HEIGHT)
		view.set_meta("emblem", emblem_name)
		return
	post(view, TRADE_POST_HEIGHT)
	var iron: StandardMaterial3D = view.material(IRON, 0.7, 0, 0.3)
	piece(view, view.shapes.box(Vector3(BRACKET_REACH, 0.035, 0.035)), Vector3(BRACKET_REACH * 0.5, BRACKET_HEIGHT, 0), iron,
		Basis.IDENTITY, "Bracket")
	# The brace from the post up to the bracket, and a curl of iron in the corner they make.
	var foot := Vector2(POST_WIDTH * 0.5, BRACKET_HEIGHT - 0.42)
	var head := Vector2(0.48, BRACKET_HEIGHT - 0.02)
	var along: Vector2 = head - foot
	piece(view, view.shapes.box(Vector3(along.length(), 0.025, 0.025)), Vector3((foot.x + head.x) * 0.5, (foot.y + head.y) * 0.5, 0), iron,
		Basis(Vector3.BACK, along.angle()), "Brace")
	piece(view, view.shapes.torus(0.07, 0.09, 6, 12), Vector3(0.2, BRACKET_HEIGHT - 0.1, 0), iron, Basis(Vector3.RIGHT, PI * 0.5), "Curl")
	var centre := Vector3(BRACKET_REACH * 0.56, BRACKET_HEIGHT - 0.1 - TRADE_BOARD.y * 0.5, 0)
	for x: float in [-0.18, 0.18]:
		piece(view, view.shapes.torus(0.016, 0.028, 6, 8), Vector3(centre.x + x, BRACKET_HEIGHT - 0.035, 0), iron,
			Basis(Vector3.BACK, PI * 0.5), "Ring")
		piece(view, view.shapes.torus(0.016, 0.028, 6, 8), Vector3(centre.x + x, BRACKET_HEIGHT - 0.075, 0), iron,
			Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, PI * 0.5), "Ring")
	var plank: MeshInstance3D = piece(view, board(view, "trade", upright_outline(TRADE_BOARD.x, TRADE_BOARD.y, "cut", 41, true)), centre,
		wood(view, BOARD_WOOD), Basis(Vector3.BACK, 0.02), "Board")
	var ink: StandardMaterial3D = view.material(INK, 0.95)
	var paint_z: float = BOARD_THICK * 0.5 + 0.002
	var hx: float = TRADE_BOARD.x * 0.5 - 0.05
	var hy: float = TRADE_BOARD.y * 0.5 - 0.05
	for front: bool in [true, false]:
		var side: Node3D = face(plank, front)
		# A border painted a little off true, then the emblem.
		line(view, side, [Vector2(-hx, -hy), Vector2(hx, -hy + 0.004), Vector2(hx + 0.003, hy), Vector2(-hx + 0.002, hy + 0.003), Vector2(-hx, -hy)],
			0.012, ochre_of(view), paint_z)
		# The emblem a little larger than its drawing, to fill the board.
		var field := Node3D.new()
		field.name = "Emblem"
		field.scale = Vector3(1.2, 1.2, 1.0)
		side.add_child(field)
		emblem(view, field, emblem_name, paint_z)
	view.set_meta("emblem", emblem_name if emblem_name in EMBLEMS else "")

static func ochre_of(view: RoomObjectView) -> StandardMaterial3D:
	return view.material(OCHRE, 0.95)

## Points round an ellipse of radii `r` about `c`, from angle `from` to `to` (radians), `steps` strokes.
static func arc(c: Vector2, r: Vector2, from: float, to: float, steps: int) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i: int in range(steps + 1):
		var t: float = lerpf(from, to, float(i) / steps)
		points.append(c + Vector2(cos(t) * r.x, sin(t) * r.y))
	return points

## Points given as [x, y, x, y, ...].
static func pts(values: Array) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i: int in range(0, values.size(), 2):
		points.append(Vector2(TypedRead.num_of(values[i]), TypedRead.num_of(values[i + 1])))
	return points

## A trade's or a guild's emblem (EMBLEMS) painted in brush strokes on a face at `z`, inside about 0.36 by 0.3 about
## the face's middle: tar black for its lines, ochre and madder for what is filled in. Nothing for a name not known.
static func emblem(view: RoomObjectView, side: Node3D, name: String, z: float) -> void:
	var ink: StandardMaterial3D = view.material(INK, 0.95)
	var ochre: StandardMaterial3D = view.material(OCHRE, 0.95)
	var madder: StandardMaterial3D = view.material(MADDER, 0.95)
	var w: float = 0.018
	var paint := func(points: Array, look: Material, width: float) -> void:
		var through: Array[Vector2] = []
		through.assign(points)
		line(view, side, through, width, look, z)
	match name:
		"tankard":
			paint.call(pts([-0.07, -0.11, 0.07, -0.11, 0.08, 0.09, -0.08, 0.09, -0.07, -0.11]), ink, w)
			paint.call(arc(Vector2(0.09, -0.01), Vector2(0.06, 0.07), PI * 0.5, -PI * 0.5, 5), ink, w)
			paint.call(pts([-0.075, -0.05, 0.075, -0.05]), ink, 0.012)
			paint.call(pts([-0.08, 0.04, 0.08, 0.04]), ink, 0.012)
			paint.call(arc(Vector2(-0.03, 0.11), Vector2(0.06, 0.035), 0.0, PI, 4), ochre, 0.03)
			paint.call(arc(Vector2(0.04, 0.11), Vector2(0.05, 0.03), 0.0, PI, 4), ochre, 0.03)
		"anvil":
			paint.call(pts([-0.16, 0.06, 0.1, 0.06]), ink, 0.04)
			paint.call(pts([0.1, 0.075, 0.19, 0.045, 0.1, 0.035]), ink, 0.02)
			paint.call(pts([-0.04, 0.03, -0.05, -0.08]), ink, 0.04)
			paint.call(pts([0.03, 0.03, 0.04, -0.08]), ink, 0.04)
			paint.call(pts([-0.11, -0.1, 0.1, -0.1]), ink, 0.04)
			paint.call(pts([-0.02, 0.14, 0.06, 0.1]), ochre, 0.016)
			paint.call(pts([0.04, 0.16, 0.08, 0.1]), ochre, 0.016)
		"loaf":
			paint.call(arc(Vector2(0, -0.06), Vector2(0.16, 0.14), 0.0, PI, 8), ink, w)
			paint.call(pts([-0.16, -0.06, 0.16, -0.06]), ink, w)
			for x: float in [-0.07, 0.0, 0.07]:
				paint.call(pts([x - 0.025, -0.02, x + 0.025, 0.04]), ochre, 0.02)
		"bottle":
			paint.call(pts([-0.07, -0.13, 0.07, -0.13, 0.075, 0.02, 0.025, 0.07, 0.025, 0.13, -0.025, 0.13, -0.025, 0.07, -0.075, 0.02, -0.07, -0.13]), ink, w)
			paint.call(pts([0.0, 0.13, 0.0, 0.17]), ochre, 0.04)
			paint.call(pts([-0.05, -0.05, 0.05, -0.05]), madder, 0.05)
		"sword":
			paint.call(pts([0.0, -0.03, 0.0, 0.15, 0.0, 0.17]), ink, 0.026)
			paint.call(pts([-0.08, -0.03, 0.08, -0.03]), ink, 0.022)
			paint.call(pts([0.0, -0.03, 0.0, -0.12]), ochre, 0.024)
			paint.call(arc(Vector2(0.0, -0.14), Vector2(0.02, 0.02), 0.0, TAU, 5), ink, 0.012)
		"shield":
			paint.call(pts([-0.12, 0.13, 0.12, 0.13, 0.12, 0.0, 0.0, -0.16, -0.12, 0.0, -0.12, 0.13]), ink, w)
			paint.call(pts([0.0, 0.12, 0.0, -0.13]), madder, 0.04)
			paint.call(pts([-0.11, 0.05, 0.11, 0.05]), madder, 0.04)
		"needle":
			paint.call(pts([-0.13, -0.13, 0.11, 0.11]), ink, 0.012)
			paint.call(arc(Vector2(0.12, 0.12), Vector2(0.02, 0.02), 0.0, TAU, 5), ink, 0.008)
			paint.call([Vector2(0.12, 0.12)] + arc(Vector2(0.04, 0.0), Vector2(0.09, 0.12), 0.9, -2.5, 6) + arc(Vector2(-0.08, -0.02), Vector2(0.06, 0.06), 0.6, 3.6, 4), madder, 0.012)
		"scroll":
			paint.call(pts([-0.12, 0.09, 0.12, 0.09]), ink, w)
			paint.call(pts([-0.12, -0.09, 0.12, -0.09]), ink, w)
			paint.call(arc(Vector2(-0.13, 0.0), Vector2(0.03, 0.09), PI * 0.5, PI * 1.5, 4), ink, w)
			paint.call(arc(Vector2(0.13, 0.0), Vector2(0.03, 0.09), -PI * 0.5, PI * 0.5, 4), ink, w)
			for y: float in [0.04, 0.0, -0.04]:
				paint.call(pts([-0.08, y, 0.07, y + 0.003]), ochre, 0.01)
			paint.call(arc(Vector2(0.04, -0.06), Vector2(0.025, 0.025), 0.0, TAU, 5), madder, 0.02)
		"sack":
			paint.call(arc(Vector2(0, -0.04), Vector2(0.13, 0.1), PI * 0.85, PI * 2.15, 8), ink, w)
			paint.call(pts([-0.12, 0.0, -0.04, 0.08, -0.05, 0.13]), ink, w)
			paint.call(pts([0.12, 0.0, 0.04, 0.08, 0.05, 0.13]), ink, w)
			paint.call(pts([-0.06, 0.08, 0.06, 0.08]), ochre, 0.02)
		"meat":
			# A haunch: its outline, the meat painted in, the bone out of its narrow end with a knuckle.
			paint.call(pts([-0.15, 0.02, -0.1, 0.1, 0.0, 0.11, 0.07, 0.05, 0.08, -0.03, 0.0, -0.08, -0.1, -0.08, -0.15, 0.02]), ink, w)
			for y: float in [0.05, 0.0, -0.045]:
				paint.call(pts([-0.11, y, 0.04, y + 0.01]), madder, 0.04)
			paint.call(pts([0.07, -0.02, 0.15, -0.1]), ochre, 0.026)
			paint.call(arc(Vector2(0.15, -0.085), Vector2(0.018, 0.018), 0.0, TAU, 5), ochre, 0.014)
			paint.call(arc(Vector2(0.135, -0.115), Vector2(0.018, 0.018), 0.0, TAU, 5), ochre, 0.014)
		"fish":
			paint.call(arc(Vector2(-0.01, 0.0), Vector2(0.13, 0.06), 0.0, TAU, 10), ink, w)
			paint.call(pts([0.11, 0.0, 0.18, 0.06, 0.18, -0.06, 0.11, 0.0]), ink, w)
			paint.call(arc(Vector2(-0.09, 0.015), Vector2(0.012, 0.012), 0.0, TAU, 4), ochre, 0.012)
		"gem":
			paint.call(pts([-0.13, 0.05, -0.07, 0.11, 0.07, 0.11, 0.13, 0.05, 0.0, -0.13, -0.13, 0.05, 0.13, 0.05]), ink, w)
			paint.call(pts([-0.07, 0.11, 0.0, 0.05, 0.07, 0.11]), ink, 0.01)
			paint.call(pts([0.0, 0.05, 0.0, -0.11]), ochre, 0.012)
		"boot":
			paint.call(pts([-0.06, 0.14, -0.06, -0.08, -0.07, -0.12, 0.14, -0.12, 0.13, -0.06, 0.04, -0.03, 0.04, 0.14]), ink, w)
			paint.call(pts([-0.06, 0.1, 0.04, 0.1]), ochre, 0.02)
		"key":
			paint.call(arc(Vector2(-0.1, 0.0), Vector2(0.05, 0.05), 0.0, TAU, 7), ink, w)
			paint.call(pts([-0.05, 0.0, 0.15, 0.0]), ink, w)
			paint.call(pts([0.15, 0.0, 0.15, -0.06]), ink, 0.02)
			paint.call(pts([0.1, 0.0, 0.1, -0.05]), ink, 0.02)
		"bow":
			paint.call(arc(Vector2(-0.04, 0.0), Vector2(0.08, 0.15), -PI * 0.5, PI * 0.5, 6), ink, w)
			paint.call(pts([-0.04, -0.15, -0.04, 0.15]), ink, 0.006)
			paint.call(pts([-0.12, 0.0, 0.14, 0.0]), ochre, 0.012)
			paint.call(pts([0.1, 0.03, 0.15, 0.0, 0.1, -0.03]), ochre, 0.014)
		"jug":
			paint.call(arc(Vector2(0, -0.04), Vector2(0.1, 0.09), PI * 0.6, PI * 2.4, 8), ink, w)
			paint.call(pts([-0.03, 0.045, -0.035, 0.13, 0.04, 0.13, 0.03, 0.045]), ink, w)
			paint.call(arc(Vector2(0.11, 0.0), Vector2(0.05, 0.06), PI * 0.5, -PI * 0.5, 4), ink, w)
			paint.call(pts([-0.08, -0.04, 0.08, -0.04]), madder, 0.02)
		"pipe":
			paint.call(pts([0.06, 0.06, 0.06, -0.04, 0.13, -0.04, 0.13, 0.06]), ink, 0.026)
			paint.call(pts([0.06, -0.02, -0.06, 0.0, -0.15, 0.04]), ink, 0.018)
			paint.call(arc(Vector2(0.09, 0.11), Vector2(0.03, 0.025), 0.0, PI, 3), ochre, 0.012)
		"saw":
			paint.call(pts([-0.08, 0.04, 0.16, 0.0, 0.16, -0.04, -0.08, -0.04]), ink, w)
			for x: float in [-0.04, 0.0, 0.04, 0.08, 0.12]:
				paint.call(pts([x, -0.04, x + 0.015, -0.065, x + 0.03, -0.04]), ink, 0.008)
			paint.call(pts([-0.08, 0.05, -0.15, 0.05, -0.15, -0.06, -0.08, -0.06]), ochre, 0.026)
		"horseshoe":
			paint.call(arc(Vector2(0, 0.0), Vector2(0.11, 0.13), PI * 0.75, PI * 2.25, 10), ink, 0.03)
			for t: float in [PI * 1.0, PI * 1.3, PI * 1.7, PI * 2.0]:
				paint.call([Vector2(cos(t) * 0.11, sin(t) * 0.13), Vector2(cos(t) * 0.11, sin(t) * 0.13) + Vector2(0.008, 0.0)], ochre, 0.012)
		"coin":
			paint.call(arc(Vector2.ZERO, Vector2(0.12, 0.12), 0.0, TAU, 12), ochre, 0.03)
			paint.call(arc(Vector2.ZERO, Vector2(0.07, 0.07), 0.0, TAU, 8), ink, 0.012)
		"warrior":
			# Two swords crossed, points up, each with its cross-guard low on the blade.
			for lean: float in [-1.0, 1.0]:
				paint.call(pts([-0.12 * lean, -0.13, 0.12 * lean, 0.13]), ink, 0.024)
				paint.call(pts([-0.105 * lean, -0.04, -0.035 * lean, -0.11]), madder, 0.02)
		"mage":
			var star: Array[Vector2] = []
			for k: int in range(6):
				var t: float = PI * 0.5 + k * TAU * 2.0 / 5.0
				star.append(Vector2(cos(t), sin(t)) * 0.14)
			paint.call(star, ink, 0.016)
			paint.call(arc(Vector2.ZERO, Vector2(0.03, 0.03), 0.0, TAU, 5), ochre, 0.02)
		"cleric":
			paint.call(arc(Vector2.ZERO, Vector2(0.06, 0.06), 0.0, TAU, 8), ochre, 0.03)
			for k: int in range(8):
				var t: float = k * TAU / 8.0
				paint.call([Vector2(cos(t), sin(t)) * 0.09, Vector2(cos(t), sin(t)) * 0.15], ink, 0.016)
		"ranger":
			# A leaf on its stem, its veins drawn in.
			paint.call(pts([0.0, -0.11, 0.08, -0.03, 0.085, 0.05, 0.0, 0.16, -0.085, 0.05, -0.08, -0.03, 0.0, -0.11]), ink, w)
			paint.call(pts([0.0, -0.17, 0.0, 0.13]), ochre, 0.014)
			for y: float in [-0.04, 0.02, 0.08]:
				paint.call(pts([0.0, y, 0.055, y + 0.04]), ochre, 0.01)
				paint.call(pts([0.0, y, -0.055, y + 0.04]), ochre, 0.01)
		"scout":
			paint.call(arc(Vector2(0, -0.08), Vector2(0.15, 0.13), PI * 0.2, PI * 0.8, 6), ink, w)
			paint.call(arc(Vector2(0, 0.08), Vector2(0.15, 0.13), PI * 1.2, PI * 1.8, 6), ink, w)
			paint.call(arc(Vector2.ZERO, Vector2(0.035, 0.035), 0.0, TAU, 6), madder, 0.03)
		"guild":
			paint.call(arc(Vector2.ZERO, Vector2(0.12, 0.12), 0.0, TAU, 10), ink, w)
			paint.call(pts([0.0, -0.12, 0.0, 0.12]), ochre, 0.02)
			paint.call(pts([-0.12, 0.0, 0.12, 0.0]), ochre, 0.02)
