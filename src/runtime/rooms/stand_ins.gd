class_name StandIns
extends RefCounted
## Procedural stand-in models for the border kinds that have no real model yet (docs borders design 2026-11-03, section 6;
## slice A2; the user: "For the missing models, just place a real simple generated one ... We have to iterate fast here.").
## Coverage first, looks later: each kind is one plain generator (rock, log, wall, five fences, mound, reed, snow, ice).
##
## mesh(kind, seed) is deterministic and built once per kind and seed bucket (BUCKETS of them; the seed is folded into a
## bucket), shared through MaterialLibrary.shapes().built() like BarrierRocks.mesh(); never made per piece. The bucket picks the
## height inside the kind's range, so a few sizes of each kind exist. The mesh stands on y 0, centred on x and z by its
## bounds, flat shaded white (the tint is a fact: the caller colours it), every mesh scaled so its height is exactly `height`.
##
## facts(kind, seed) is what placement needs (the mesh, a Shape, carries them as `facts`):
##   kind, bucket, tint,
##   height      the mesh's height (inside HEIGHT[kind]),
##   extent      the bounds' size (x, y, z),
##   radius      the footprint radius: the farthest a vertex lies from the origin on the ground plane,
##   Openings (StandInOpenings.KINDS; kinds beside KINDS) add passage_width, passage_height, passage_center, axis, facing and,
##   for a door leaf, leaf_size, hinge_side, hinge_point, states; see stand_in_openings.gd.
##   seat        underside points (Vector3, in mesh space): the lowest vertex in each of 8 sectors round the origin,
##               the one nearest the middle and the lowest of all, all within SEAT_BAND of the base; A3 sinks the piece until these
##               meet the land ("nothing floats or is buried").

## The mesh of a stand-in, with its placement facts.
class Shape extends ArrayMesh:
	var facts: Dictionary = {}

const KINDS: PackedStringArray = ["rock", "log", "wall", "fence_post_rail", "fence_split_rail", "fence_wattle",
	"fence_palisade", "fence_gate", "mound", "reed", "snow", "ice"]
const BUCKETS: int = 8
## The height range of each kind, metres; a mesh's height lies inside it.
const HEIGHT: Dictionary[String, Vector2] = {
	"rock": Vector2(0.3, 8.0), "log": Vector2(0.3, 1.4), "wall": Vector2(0.6, 2.0),
	"fence_post_rail": Vector2(0.8, 1.6), "fence_split_rail": Vector2(0.8, 1.6), "fence_wattle": Vector2(0.8, 1.6),
	"fence_palisade": Vector2(1.5, 3.0), "fence_gate": Vector2(1.0, 2.0), "mound": Vector2(0.6, 2.5),
	"reed": Vector2(1.5, 2.5), "snow": Vector2(1.5, 4.0), "ice": Vector2(0.5, 2.5),
	# openings (StandInOpenings.KINDS)
	"arch_built": Vector2(2.2, 3.5), "arch_natural": Vector2(2.5, 4.0), "arch_grown": Vector2(2.5, 4.0),
	"gate_frame": Vector2(1.8, 2.6), "stile": Vector2(0.9, 1.3), "door_leaf_planks": Vector2(1.6, 2.4),
	"door_leaf_slab": Vector2(1.6, 2.4), "door_leaf_bars": Vector2(1.6, 2.4), "door_leaf_hide": Vector2(1.6, 2.4),
	"tunnel_mouth": Vector2(2.4, 3.4), "cave_mouth": Vector2(1.2, 3.6), "portal_front": Vector2(2.4, 4.0),
	"ford_stones": Vector2(0.15, 0.4), "ornament_lantern": Vector2(1.6, 2.6), "ornament_carved": Vector2(1.2, 2.2),
	"ornament_cairn": Vector2(0.4, 1.2),
}
const TINT: Dictionary[String, Color] = {
	"rock": Color(0.66, 0.66, 0.67), "log": Color(0.38, 0.28, 0.2), "wall": Color(0.6, 0.58, 0.54),
	"fence_post_rail": Color(0.5, 0.4, 0.28), "fence_split_rail": Color(0.5, 0.4, 0.28), "fence_wattle": Color(0.55, 0.45, 0.3),
	"fence_palisade": Color(0.45, 0.36, 0.25), "fence_gate": Color(0.5, 0.4, 0.28), "mound": Color(0.25, 0.4, 0.2),
	"reed": Color(0.55, 0.6, 0.3), "snow": Color(0.95, 0.96, 0.98), "ice": Color(0.75, 0.88, 0.95),
	"arch_built": Color(0.6, 0.58, 0.54), "arch_natural": Color(0.66, 0.66, 0.67), "arch_grown": Color(0.3, 0.38, 0.2),
	"gate_frame": Color(0.5, 0.4, 0.28), "stile": Color(0.55, 0.5, 0.42), "door_leaf_planks": Color(0.45, 0.33, 0.22),
	"door_leaf_slab": Color(0.6, 0.6, 0.6), "door_leaf_bars": Color(0.3, 0.3, 0.32), "door_leaf_hide": Color(0.55, 0.42, 0.3),
	"tunnel_mouth": Color(0.4, 0.3, 0.2), "cave_mouth": Color(0.55, 0.55, 0.56), "portal_front": Color(0.58, 0.56, 0.52),
	"ford_stones": Color(0.6, 0.6, 0.58), "ornament_lantern": Color(0.4, 0.32, 0.22), "ornament_carved": Color(0.5, 0.38, 0.26),
	"ornament_cairn": Color(0.64, 0.64, 0.65),
}
## Underside points lie within this fraction of the height (plus SEAT_FLAT) above the base.
const SEAT_BAND: float = 0.15
const SEAT_FLAT: float = 0.02

## The shared mesh of `kind` for `seed`; an unknown kind gives null.
static func mesh(kind: String, seed: int) -> Mesh:
	if not HEIGHT.has(kind):
		return null
	var bucket: int = posmod(seed, BUCKETS)
	return MaterialLibrary.shapes().built("stand_in:%s:%d" % [kind, bucket], func() -> Mesh: return _make(kind, bucket))

## The placement facts of mesh(kind, seed) (see the header); empty for an unknown kind.
static func facts(kind: String, seed: int) -> Dictionary:
	var made: Mesh = mesh(kind, seed)
	if made == null:
		return {}
	return (made as Shape).facts

static func _make(kind: String, bucket: int) -> Mesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("stand_in:%s:%d" % [kind, bucket]).hash()
	var range_h: Vector2 = HEIGHT[kind]
	var t: float = (float(bucket) + rng.randf_range(0.0, 0.9)) / float(BUCKETS)
	var tall: float = range_h.x * pow(range_h.y / range_h.x, t) if kind == "rock" else lerpf(range_h.x, range_h.y, t)
	tall = clampf(tall, range_h.x, range_h.y)
	var tris := PackedVector3Array()
	var smooth: bool = false
	var meta: Dictionary = {}
	match kind:
		"rock": _rock(tris, rng)
		"log": _log(tris, rng)
		"wall": _wall(tris, rng)
		"fence_post_rail": _post_rail(tris, rng)
		"fence_split_rail": _split_rail(tris, rng)
		"fence_wattle": _wattle(tris, rng)
		"fence_palisade": _palisade(tris, rng)
		"fence_gate": _gate(tris, rng)
		"mound": _mound(tris, rng, bucket)
		"reed": _reed(tris, rng)
		"snow":
			_drift(tris, rng, bucket)
			smooth = true
		"ice": _ice(tris, rng)
		_: meta = StandInOpenings.build(kind, rng, bucket, tris)
	return _finish(kind, bucket, tris, tall, smooth, meta)

## Centres `tris` on x and z, stands it on y 0, scales it to `tall`, builds the mesh and its facts.
static func _finish(kind: String, bucket: int, tris: PackedVector3Array, tall: float, smooth: bool, meta: Dictionary = {}) -> Mesh:
	var low := Vector3(INF, INF, INF)
	var high := Vector3(-INF, -INF, -INF)
	for p: Vector3 in tris:
		low = low.min(p)
		high = high.max(p)
	var scale: float = tall / maxf(high.y - low.y, 0.0001)
	var shift := Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
	for i: int in range(tris.size()):
		tris[i] = (tris[i] - shift) * scale
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0 if smooth else -1)
	var radius: float = 0.0
	var bounds_low := Vector3(INF, INF, INF)
	var bounds_high := Vector3(-INF, -INF, -INF)
	for p: Vector3 in tris:
		tool.set_uv(Vector2(p.x, p.z))
		tool.add_vertex(p)
		radius = maxf(radius, Vector2(p.x, p.z).length())
		bounds_low = bounds_low.min(p)
		bounds_high = bounds_high.max(p)
	tool.generate_normals()
	tool.set_material(MaterialLibrary.standard(Color.WHITE))
	var made := Shape.new()
	tool.commit(made)
	made.facts = ({"kind": kind, "bucket": bucket, "tint": TINT[kind], "height": bounds_high.y - bounds_low.y,
		"extent": bounds_high - bounds_low, "radius": radius, "seat": _seat(tris, bounds_high.y - bounds_low.y)})
	StandInOpenings.add_facts(made.facts, meta, shift, scale)
	return made

## The underside points: the lowest vertex of each of 8 sectors among those in the base band, plus the one nearest the middle.
static func _seat(tris: PackedVector3Array, tall: float) -> PackedVector3Array:
	var band: float = tall * SEAT_BAND + SEAT_FLAT
	var best: Array[Vector3] = []
	for k: int in range(8):
		best.append(Vector3.INF)
	var middle := Vector3.INF
	var lowest := Vector3.INF
	for p: Vector3 in tris:
		if p.y > band:
			continue
		var flat := Vector2(p.x, p.z)
		var sector: int = clampi(int((flat.angle() + PI) / TAU * 8.0), 0, 7)
		if best[sector] == Vector3.INF or p.y < best[sector].y - 0.0001 or (absf(p.y - best[sector].y) <= 0.0001 and flat.length() > Vector2(best[sector].x, best[sector].z).length()):
			best[sector] = p
		if lowest == Vector3.INF or p.y < lowest.y:
			lowest = p
		if middle == Vector3.INF or flat.length() < Vector2(middle.x, middle.z).length():
			middle = p
	var out := PackedVector3Array()
	for p: Vector3 in best:
		if p != Vector3.INF:
			out.append(p)
	out.append(middle)
	out.append(lowest)
	return out

# ---- soup helpers: a part is triangles round a reference point inside it, wound so the front face (clockwise) looks out ----

static func _tri(tris: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, inside: Vector3) -> void:
	var outward: Vector3 = (a + b + c) / 3.0 - inside
	if (b - a).cross(c - a).dot(outward) > 0.0:
		tris.append_array([a, c, b])
	else:
		tris.append_array([a, b, c])

static func _quad(tris: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, inside: Vector3) -> void:
	_tri(tris, a, b, c, inside)
	_tri(tris, a, c, d, inside)

## A box of half size `half` at `at`, turned `yaw` about y and leaned `lean` about z, each corner moved by up to `jitter` of it.
static func _box(tris: PackedVector3Array, rng: RandomNumberGenerator, at: Vector3, half: Vector3, yaw: float = 0.0,
		jitter: float = 0.0, lean: float = 0.0) -> void:
	var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, lean)
	var c: Array[Vector3] = []
	for i: int in range(8):
		var s := Vector3(1.0 if i & 1 else -1.0, 1.0 if i & 2 else -1.0, 1.0 if i & 4 else -1.0)
		var j := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * jitter
		c.append(at + basis * (s * half + j * half))
	for f: Array in [[0, 1, 3, 2], [4, 5, 7, 6], [0, 1, 5, 4], [2, 3, 7, 6], [0, 2, 6, 4], [1, 3, 7, 5]]:
		_quad(tris, c[f[0]], c[f[1]], c[f[2]], c[f[3]], at)

## A tapered cylinder from `a` (radius ra) to `b` (radius rb); rb 0 makes a point (a stake's tip).
static func _rod(tris: PackedVector3Array, a: Vector3, b: Vector3, ra: float, rb: float, sides: int = 6) -> void:
	var axis: Vector3 = (b - a).normalized()
	var side: Vector3 = axis.cross(Vector3.UP if absf(axis.y) < 0.95 else Vector3.RIGHT).normalized()
	var up: Vector3 = axis.cross(side)
	var middle: Vector3 = (a + b) * 0.5
	for i: int in range(sides):
		var u0: float = TAU * float(i) / float(sides)
		var u1: float = TAU * float(i + 1) / float(sides)
		var d0: Vector3 = side * cos(u0) + up * sin(u0)
		var d1: Vector3 = side * cos(u1) + up * sin(u1)
		_quad(tris, a + d0 * ra, a + d1 * ra, b + d1 * rb, b + d0 * rb, middle)
		_tri(tris, a, a + d0 * ra, a + d1 * ra, middle)
		if rb > 0.0:
			_tri(tris, b, b + d0 * rb, b + d1 * rb, middle)

## A noise-displaced icosphere of radii `radii`, divided `depth` times, its underside cut flat at y `floor_y` (in radii);
## `bumps` the displacement. Rock, mound, snow and the root disc are this.
static func _blob(tris: PackedVector3Array, rng: RandomNumberGenerator, radii: Vector3, bumps: float, depth: int,
		floor_y: float, at: Vector3 = Vector3.ZERO, chip: bool = false) -> void:
	var points: PackedVector3Array = []
	var faces: PackedInt32Array = []
	_icosphere(points, faces, depth)
	var phase := Vector3(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))
	var freq: float = rng.randf_range(2.0, 4.0)
	var cuts: Array[Vector4] = []
	if chip:
		for k: int in range(rng.randi_range(5, 8)):
			var n := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
			cuts.append(Vector4(n.x, n.y, n.z, rng.randf_range(0.6, 0.85)))
	for i: int in range(points.size()):
		var p: Vector3 = points[i]
		var bump: float = sin(p.x * freq + phase.x) * 0.5 + sin(p.y * freq * 1.7 + phase.y) * 0.3 + sin(p.z * freq * 1.3 + phase.z) * 0.2
		p *= 1.0 + bumps * bump
		for cut: Vector4 in cuts:
			var n := Vector3(cut.x, cut.y, cut.z)
			var over: float = p.dot(n) - cut.w
			if over > 0.0:
				p -= n * over
		p.y = maxf(p.y, floor_y)
		points[i] = at + p * radii
	for f: int in range(0, faces.size(), 3):
		_tri(tris, points[faces[f]], points[faces[f + 1]], points[faces[f + 2]], at)

static func _icosphere(points: PackedVector3Array, faces: PackedInt32Array, depth: int) -> void:
	var t: float = (1.0 + sqrt(5.0)) * 0.5
	for p: Vector3 in [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0), Vector3(0, -1, t), Vector3(0, 1, t),
			Vector3(0, -1, -t), Vector3(0, 1, -t), Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]:
		points.append(p.normalized())
	faces.append_array([0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8,
		3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1])
	for d: int in range(depth):
		var halves: Dictionary[int, int] = {}
		var next: PackedInt32Array = []
		for f: int in range(0, faces.size(), 3):
			var a: int = faces[f]
			var b: int = faces[f + 1]
			var c: int = faces[f + 2]
			var ab: int = _half(points, halves, a, b)
			var bc: int = _half(points, halves, b, c)
			var ca: int = _half(points, halves, c, a)
			next.append_array([a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca])
		faces.clear()
		faces.append_array(next)

static func _half(points: PackedVector3Array, halves: Dictionary[int, int], a: int, b: int) -> int:
	var key: int = mini(a, b) * 100000 + maxi(a, b)
	if halves.has(key):
		return halves[key]
	points.append(((points[a] + points[b]) * 0.5).normalized())
	halves[key] = points.size() - 1
	return points.size() - 1

# ---- the kinds (nominal units about a metre; _finish scales each to its height) ----

## A chipped, squashed icosphere with a flat underside: wider than tall, sunk a little.
static func _rock(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	_blob(tris, rng, Vector3(rng.randf_range(0.9, 1.5), 1.0, rng.randf_range(0.8, 1.3)), 0.18, 2, -0.6, Vector3.ZERO, true)

## A tapered trunk lying along x, a flattened root disc standing at one end, a snag stub up from the middle.
static func _log(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var length: float = rng.randf_range(4.0, 7.0)
	var r: float = 0.5
	var y: float = r * 1.7
	var bend: float = rng.randf_range(-0.25, 0.25)
	var parts: int = 4
	for i: int in range(parts):
		var u0: float = float(i) / float(parts)
		var u1: float = float(i + 1) / float(parts)
		_rod(tris, Vector3(u0 * length, y, bend * sin(u0 * PI)), Vector3(u1 * length, y, bend * sin(u1 * PI)),
			r * lerpf(1.0, 0.7, u0), r * lerpf(1.0, 0.7, u1), 8)
	_blob(tris, rng, Vector3(0.3, 1.0, 1.0) * r * 1.7, 0.2, 2, -1.0, Vector3(0.0, y, 0.0))
	var base := Vector3(length * 0.55, y + r * 0.5, 0.0)
	_rod(tris, base, base + Vector3(0.3, 1.1, rng.randf_range(-0.3, 0.3)), r * 0.22, r * 0.12, 5)

## Stacked jittered blocks in courses, each course shorter than the last (stepped), upper blocks knocked out here and there.
static func _wall(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	# FIX.439: every course spans the whole run (5 long), the joints staggered by a shorter first stone on the odd courses. The courses used to
	# shorten toward the top, so the shape fitted to a wall piece was a stepped pile whose pieces stood apart as columns with sky between them.
	var courses: int = rng.randi_range(3, 5)
	var row_h: float = 0.32
	for j: int in range(courses):
		var x: float = 0.0
		while x < 5.0:
			var w: float = rng.randf_range(0.5, 1.1)
			if x == 0.0 and j % 2 == 1:
				w *= 0.5
			w = minf(w, 5.0 - x)
			if 5.0 - x - w < 0.3:
				w = 5.0 - x
			_box(tris, rng, Vector3(x + w * 0.5, (float(j) + 0.5) * row_h, rng.randf_range(-0.05, 0.05)),
				Vector3(w * 0.5, row_h * 0.5, rng.randf_range(0.22, 0.32)), rng.randf_range(-0.12, 0.12), 0.08)
			x += w

## Square posts and two rails between them.
static func _post_rail(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var bays: int = rng.randi_range(2, 3)
	var gap: float = 1.6
	for i: int in range(bays + 1):
		_box(tris, rng, Vector3(float(i) * gap, 0.5, 0.0), Vector3(0.12, 0.5 + rng.randf_range(0.0, 0.08), 0.12), 0.0, 0.1)
	# Stout posts and rails (MAPEDIT.901, the user 2026-11-16: the fence "thicker"): the old 0.07 posts and 0.035 rails read as a thread.
	for level: float in [0.35, 0.75]:
		_box(tris, rng, Vector3(float(bays) * gap * 0.5, level, 0.14), Vector3(float(bays) * gap * 0.5, 0.06, 0.05), 0.0, 0.05)

## Rails laid in a zigzag, three high, crossing at the ends.
static func _split_rail(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var bays: int = rng.randi_range(2, 3)
	for level: int in range(3):
		for i: int in range(bays):
			var sign_z: float = 1.0 if (i + level) % 2 == 0 else -1.0
			var a := Vector3(float(i) * 1.5 - 0.2, 0.15 + float(level) * 0.25, -0.3 * sign_z)
			var b := Vector3(float(i + 1) * 1.5 + 0.2, 0.15 + float(level) * 0.25, 0.3 * sign_z)
			_rod(tris, a, b, 0.06, 0.05, 5)

## A woven panel: stakes with horizontal bands passing in front and behind in turn.
static func _wattle(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var stakes: int = rng.randi_range(6, 8)
	var width: float = float(stakes - 1) * 0.28
	for i: int in range(stakes):
		_rod(tris, Vector3(float(i) * 0.28, 0.0, 0.0), Vector3(float(i) * 0.28, 0.9 + rng.randf_range(0.0, 0.1), 0.0), 0.04, 0.03, 5)
	for k: int in range(5):
		for i: int in range(stakes - 1):
			var z: float = 0.05 if (i + k) % 2 == 0 else -0.05
			_box(tris, rng, Vector3((float(i) + 0.5) * 0.28, 0.12 + float(k) * 0.16, z), Vector3(0.14, 0.04, 0.025), 0.0, 0.1)
	_box(tris, rng, Vector3(width * 0.5, 0.01, 0.0), Vector3(width * 0.5, 0.01, 0.03))

## Close-set pointed stakes of uneven height.
static func _palisade(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(rng.randi_range(8, 11)):
		var x: float = float(i) * 0.3
		var top: float = 2.0 + rng.randf_range(-0.2, 0.2)
		_rod(tris, Vector3(x, 0.0, rng.randf_range(-0.03, 0.03)), Vector3(x, top, 0.0), 0.13, 0.13, 6)
		_rod(tris, Vector3(x, top, 0.0), Vector3(x, top + 0.35, 0.0), 0.13, 0.0, 6)

## A gate leaf: two stiles, three rails and a diagonal brace.
static func _gate(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var w: float = rng.randf_range(1.4, 1.8)
	for x: float in [0.0, w]:
		_box(tris, rng, Vector3(x, 0.55, 0.0), Vector3(0.06, 0.55, 0.05), 0.0, 0.05)
	for y: float in [0.15, 0.55, 0.95]:
		_box(tris, rng, Vector3(w * 0.5, y, 0.0), Vector3(w * 0.5, 0.05, 0.03), 0.0, 0.05)
	_rod(tris, Vector3(0.0, 0.15, 0.04), Vector3(w, 0.95, 0.04), 0.035, 0.035, 4)

## A noise blob in leaf or thorn colour: bucket 0 mod 3 a hedge chunk (long), 1 a bramble (wide, low), 2 a thicket core (tall).
static func _mound(tris: PackedVector3Array, rng: RandomNumberGenerator, bucket: int) -> void:
	var radii: Vector3 = [Vector3(1.8, 1.0, 0.8), Vector3(1.5, 0.7, 1.5), Vector3(0.9, 1.4, 0.9)][bucket % 3]
	_blob(tris, rng, radii, 0.3, 2, -0.5)

## A clump of thin leaning blades, each a narrow quad tapering to a tip, drawn from both sides.
static func _reed(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(rng.randi_range(9, 14)):
		var foot := Vector3(rng.randf_range(-0.35, 0.35), 0.0, rng.randf_range(-0.35, 0.35))
		var lean := Vector3(rng.randf_range(-0.25, 0.25), 0.0, rng.randf_range(-0.25, 0.25))
		var tall: float = rng.randf_range(0.65, 1.0)
		var side := Vector3(cos(float(i)), 0.0, sin(float(i))) * 0.03
		var tip: Vector3 = foot + lean + Vector3(0.0, tall, 0.0)
		var mid: Vector3 = foot + lean * 0.4 + Vector3(0.0, tall * 0.5, 0.0)
		tris.append_array([foot - side, foot + side, mid + side * 0.7, foot - side, mid + side * 0.7, mid - side * 0.7])
		tris.append_array([mid - side * 0.7, mid + side * 0.7, tip])
		tris.append_array([foot + side, foot - side, mid - side * 0.7, foot + side, mid - side * 0.7, mid + side * 0.7])
		tris.append_array([mid + side * 0.7, mid - side * 0.7, tip])

## A long wind-shaped drift along x: a gentle windward slope (-z), one steep lee face (+z), low at its ends; the higher buckets
## carry a cornice lip overhanging the lee side at the crest. Tall enough to close a side.
static func _drift(tris: PackedVector3Array, rng: RandomNumberGenerator, bucket: int) -> void:
	var first: int = tris.size()
	_blob(tris, rng, Vector3(3.2, 1.0, 1.2), 0.1, 3, -0.25)
	for i: int in range(first, tris.size()):
		var p: Vector3 = tris[i]
		var end: float = clampf(absf(p.x) / 3.2, 0.0, 1.0)
		p.y *= 1.0 - 0.4 * end * end
		if p.z > 0.0:
			p.z *= 0.4
		else:
			p.z *= 1.3
		tris[i] = p
	if bucket >= 4:
		_blob(tris, rng, Vector3(1.8, 0.22, 0.45), 0.08, 2, -1.0, Vector3(rng.randf_range(-0.5, 0.5), 0.88, 0.3))

## A faceted pale block: two or three jittered, leaning prisms together.
static func _ice(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(rng.randi_range(2, 3)):
		var h: float = rng.randf_range(0.6, 1.0) if i == 0 else rng.randf_range(0.3, 0.7)
		_box(tris, rng, Vector3(float(i) * 0.5 - 0.3, h, rng.randf_range(-0.2, 0.2)), Vector3(rng.randf_range(0.3, 0.5), h, rng.randf_range(0.25, 0.4)),
			rng.randf_range(0.0, PI), 0.18, rng.randf_range(-0.25, 0.25))
