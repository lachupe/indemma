class_name StandInOpenings
extends RefCounted
## The opening kinds of the procedural stand-ins (borders design 2026-11-03, section 9; slice A2b). StandIns.mesh() delegates
## here for these kinds and finishes them the same way (cached per kind and seed bucket, standing on y 0, scaled to height);
## this file only draws the soup and says what the opening is. Coverage first, looks later.
##
## Every opening is drawn in one local frame: the passage runs along +x (`axis`), the piece faces +z (`facing`), the passage
## stands on the ground at `passage_center`. Frames (arch_*, gate_frame, stile, tunnel_mouth, cave_mouth, portal_front) add:
##   passage_width, passage_height   the clear rectangle a body walks through (inside the extent, smaller than the frame),
##   passage_center                  Vector3 at the base middle of that rectangle (mesh space),
##   axis, facing                    Vector3.RIGHT and Vector3.BACK.
## A leaf (door_leaf_*) adds leaf_size (Vector2, what it closes), hinge_side (-1 hinge at -x, 1 at +x), hinge_point (the hinge's
## foot, mesh space) and states ("closed", "ajar", "open"); a state is a transform (leaf_transform), never another mesh.
## fit_leaf() gives the scale that makes a leaf close a frame's passage. The cut into the land is the bake's job.
## ford_stones and the ornaments carry no passage.

const KINDS: PackedStringArray = ["arch_built", "arch_natural", "arch_grown", "gate_frame", "stile", "door_leaf_planks",
	"door_leaf_slab", "door_leaf_bars", "door_leaf_hide", "tunnel_mouth", "cave_mouth", "portal_front", "ford_stones",
	"ornament_lantern", "ornament_carved", "ornament_cairn"]
const STATES: PackedStringArray = ["closed", "ajar", "open"]
## The swing of each state, radians, about the hinge.
const SWING: Dictionary[String, float] = {"closed": 0.0, "ajar": 0.45, "open": 1.55}

static func is_leaf(kind: String) -> bool:
	return kind.begins_with("door_leaf")

## Draws `kind` into `tris`; returns the meta (passage or leaf, in nominal units) that add_facts() scales.
static func build(kind: String, rng: RandomNumberGenerator, bucket: int, tris: PackedVector3Array) -> Dictionary:
	match kind:
		"arch_built": return _arch_built(tris, rng)
		"arch_natural": return _arch_natural(tris, rng)
		"arch_grown": return _arch_grown(tris, rng)
		"gate_frame": return _gate_frame(tris, rng)
		"stile": return _stile(tris, rng)
		"door_leaf_planks", "door_leaf_slab", "door_leaf_bars", "door_leaf_hide": return _leaf(kind, tris, rng, bucket)
		"tunnel_mouth": return _tunnel(tris, rng)
		"cave_mouth": return _cave(tris, rng, bucket)
		"portal_front": return _portal(tris, rng)
		"ford_stones": _ford(tris, rng)
		"ornament_lantern": _lantern(tris, rng)
		"ornament_carved": _carved(tris, rng)
		"ornament_cairn": _cairn(tris, rng)
	return {}

## Writes the opening facts into `facts`, the meta moved into the finished mesh's space (`shift` then `scale`).
static func add_facts(facts: Dictionary, meta: Dictionary, shift: Vector3, scale: float) -> void:
	if meta.has("width"):
		facts["passage_width"] = float(meta["width"]) * scale
		facts["passage_height"] = float(meta["height"]) * scale
		facts["passage_center"] = _grounded(((meta["center"] as Vector3) - shift) * scale)
		facts["axis"] = Vector3.RIGHT
		facts["facing"] = Vector3.BACK
	if meta.has("hinge_side"):
		facts["leaf_size"] = (meta["leaf_size"] as Vector2) * scale
		facts["hinge_side"] = int(meta["hinge_side"])
		facts["hinge_point"] = _grounded(((meta["hinge_point"] as Vector3) - shift) * scale)
		facts["states"] = STATES

## The ground is y 0 (the mesh stands on it); a jittered piece's own lowest point may differ a hair.
static func _grounded(p: Vector3) -> Vector3:
	return Vector3(p.x, 0.0, p.z)

## The transform of a leaf in `state` ("closed", "ajar", "open"): a swing about the hinge's foot, toward the facing side.
static func leaf_transform(leaf_facts: Dictionary, state: String) -> Transform3D:
	var pivot: Vector3 = leaf_facts["hinge_point"]
	var turn := Basis(Vector3.UP, SWING.get(state, 0.0) * float(leaf_facts["hinge_side"]))
	return Transform3D(turn, pivot - turn * pivot)

## The x, y scale that makes a leaf of `leaf_facts` close the passage of `frame_facts`, to be placed at its passage_center.
static func fit_leaf(frame_facts: Dictionary, leaf_facts: Dictionary) -> Vector2:
	var size: Vector2 = leaf_facts["leaf_size"]
	return Vector2(float(frame_facts["passage_width"]) / size.x, float(frame_facts["passage_height"]) / size.y)

# ---- soup helpers ----

static func _sheet(tris: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	tris.append_array([a, b, c, a, c, d, a, c, b, a, d, c])

static func _meta(centre_x: float, centre_z: float, width: float, height: float) -> Dictionary:
	return {"center": Vector3(centre_x, 0.0, centre_z), "width": width, "height": height}

# ---- frames ----

## Box voussoirs round a half ring on two piers.
static func _arch_built(tris: PackedVector3Array, rng: RandomNumberGenerator) -> Dictionary:
	var spring: float = 1.4
	var ring: float = 1.1
	for side: float in [-1.0, 1.0]:
		StandInMesh.box(tris, rng, Vector3(side * ring, spring * 0.5, 0.0), Vector3(0.2, spring * 0.5, 0.3), 0.0, 0.04)
	var n: int = 9
	for i: int in range(n):
		var a: float = (float(i) + 0.5) / float(n) * PI
		StandInMesh.box(tris, rng, Vector3(cos(a) * ring, spring + sin(a) * ring, 0.0), Vector3(0.2, 0.2, 0.3), 0.0, 0.05, a)
	return _meta(0.0, 0.0, 1.4, 1.9)

## A bent rock: noise blobs along a half circle, a blob at each foot.
static func _arch_natural(tris: PackedVector3Array, rng: RandomNumberGenerator) -> Dictionary:
	var spring: float = 1.2
	var ring: float = 1.3
	for side: float in [-1.0, 1.0]:
		StandInMesh.blob(tris, rng, Vector3(0.45, 0.6, 0.45), 0.18, 1, -0.8, Vector3(side * ring, 0.5, 0.0))
	for i: int in range(7):
		var a: float = float(i) / 6.0 * PI
		StandInMesh.blob(tris, rng, Vector3(0.42, 0.42, 0.4) * rng.randf_range(0.9, 1.1), 0.18, 1, -1.0,
			Vector3(cos(a) * ring, spring + sin(a) * ring, 0.0))
	return _meta(0.0, 0.0, 1.4, 1.6)

## Two trunks leaning together, a leaf mound across their tops.
static func _arch_grown(tris: PackedVector3Array, rng: RandomNumberGenerator) -> Dictionary:
	for side: float in [-1.0, 1.0]:
		StandInMesh.rod(tris, Vector3(side * 1.0, 0.0, 0.0), Vector3(side * (0.55 + rng.randf_range(0.0, 0.1)), 2.3, 0.0), 0.2, 0.15, 7)
	StandInMesh.blob(tris, rng, Vector3(1.1, 0.45, 0.6), 0.25, 2, -1.0, Vector3(0.0, 2.45, 0.0))
	return _meta(0.0, 0.0, 1.0, 1.8)

## Two posts and a lintel.
static func _gate_frame(tris: PackedVector3Array, rng: RandomNumberGenerator) -> Dictionary:
	for side: float in [-1.0, 1.0]:
		StandInMesh.box(tris, rng, Vector3(side * 0.95, 1.05, 0.0), Vector3(0.1, 1.05, 0.1), 0.0, 0.04)
	StandInMesh.box(tris, rng, Vector3(0.0, 2.15, 0.0), Vector3(1.15, 0.1, 0.1), 0.0, 0.04)
	return _meta(0.0, 0.0, 1.6, 1.9)

## A wall cap to step on and a low step each side, between two posts.
static func _stile(tris: PackedVector3Array, rng: RandomNumberGenerator) -> Dictionary:
	for side: float in [-1.0, 1.0]:
		StandInMesh.box(tris, rng, Vector3(side * 0.6, 0.55, 0.0), Vector3(0.07, 0.55, 0.07), 0.0, 0.04)
	StandInMesh.box(tris, rng, Vector3(0.0, 0.25, 0.0), Vector3(0.45, 0.25, 0.3), 0.0, 0.04)
	for side: float in [-1.0, 1.0]:
		StandInMesh.box(tris, rng, Vector3(0.0, 0.1, side * 0.6), Vector3(0.4, 0.1, 0.22), 0.0, 0.05)
	return _meta(0.0, 0.0, 0.9, 1.0)

## Two timber props with a lintel and slanted braces, a dark recess quad behind.
static func _tunnel(tris: PackedVector3Array, rng: RandomNumberGenerator) -> Dictionary:
	for side: float in [-1.0, 1.0]:
		StandInMesh.box(tris, rng, Vector3(side * 1.0, 1.1, 0.0), Vector3(0.12, 1.1, 0.12), 0.0, 0.04)
		StandInMesh.rod(tris, Vector3(side * 1.55, 0.2, -0.1), Vector3(side * 1.1, 1.9, 0.0), 0.08, 0.07, 5)
	StandInMesh.box(tris, rng, Vector3(0.0, 2.3, 0.0), Vector3(1.25, 0.14, 0.14), 0.0, 0.03)
	_sheet(tris, Vector3(-0.9, 0.0, -0.25), Vector3(0.9, 0.0, -0.25), Vector3(0.9, 2.1, -0.25), Vector3(-0.9, 2.1, -0.25))
	return _meta(0.0, 0.0, 1.7, 2.1)

## A rim of rocks round a dark recess; the bucket picks the verb: duck (wide, low), fissure (narrow, tall), overhang.
static func _cave(tris: PackedVector3Array, rng: RandomNumberGenerator, bucket: int) -> Dictionary:
	var size: Vector2 = [Vector2(2.0, 0.9), Vector2(0.7, 2.0), Vector2(2.4, 1.4)][bucket % 3]
	var a: float = size.x * 0.5 + 0.4
	var b: float = size.y + 0.3
	for i: int in range(9):
		var t: float = float(i) / 8.0 * PI
		StandInMesh.blob(tris, rng, Vector3(0.4, 0.4, 0.4) * rng.randf_range(0.85, 1.2), 0.2, 1, -1.0, Vector3(cos(t) * a, sin(t) * b, 0.0))
	for side: float in [-1.0, 1.0]:
		StandInMesh.blob(tris, rng, Vector3(0.45, 0.35, 0.45), 0.2, 1, -0.8, Vector3(side * a, 0.2, 0.0))
	_sheet(tris, Vector3(-size.x * 0.5, 0.0, -0.3), Vector3(size.x * 0.5, 0.0, -0.3), Vector3(size.x * 0.5, size.y, -0.3), Vector3(-size.x * 0.5, size.y, -0.3))
	return _meta(0.0, 0.0, size.x, size.y)

## A face with a shallow recess, a frame and a leaf drawn on it, and a faint inlay outline round the lot.
static func _portal(tris: PackedVector3Array, rng: RandomNumberGenerator) -> Dictionary:
	for side: float in [-1.0, 1.0]:
		StandInMesh.box(tris, rng, Vector3(side * 1.15, 1.5, 0.0), Vector3(0.55, 1.5, 0.15), 0.0, 0.01)
	StandInMesh.box(tris, rng, Vector3(0.0, 2.65, 0.0), Vector3(0.6, 0.35, 0.15), 0.0, 0.01)
	StandInMesh.box(tris, rng, Vector3(0.0, 1.15, -0.12), Vector3(0.6, 1.15, 0.02))
	for side: float in [-1.0, 1.0]:
		StandInMesh.box(tris, rng, Vector3(side * 0.66, 1.2, 0.2), Vector3(0.07, 1.2, 0.05))
	StandInMesh.box(tris, rng, Vector3(0.0, 2.42, 0.2), Vector3(0.76, 0.07, 0.05))
	StandInMesh.box(tris, rng, Vector3(0.0, 1.05, -0.04), Vector3(0.5, 1.05, 0.04), 0.0, 0.02)
	for side: float in [-1.0, 1.0]:
		StandInMesh.box(tris, rng, Vector3(side * 1.5, 1.4, 0.16), Vector3(0.02, 1.4, 0.01))
	StandInMesh.box(tris, rng, Vector3(0.0, 2.8, 0.16), Vector3(1.5, 0.02, 0.01))
	return _meta(0.0, 0.0, 1.1, 2.2)

# ---- leaves: drawn closed, hinge at the chosen side, standing on y 0; leaf_transform swings them ----

static func _leaf(kind: String, tris: PackedVector3Array, rng: RandomNumberGenerator, bucket: int) -> Dictionary:
	var w: float = 1.1
	var h: float = 2.0
	var hinge: int = -1 if bucket % 2 == 0 else 1
	var f: float = -float(hinge)  # mirrors the leaf drawn with its hinge at -x
	match kind:
		"door_leaf_planks":
			for i: int in range(5):
				StandInMesh.box(tris, rng, Vector3(f * (-w * 0.5 + (float(i) + 0.5) * w / 5.0), h * 0.5, 0.0),
					Vector3(w / 10.0, h * 0.5 - rng.randf_range(0.0, 0.04), 0.04), 0.0, 0.03)
			for y: float in [0.35, 1.6]:
				StandInMesh.box(tris, rng, Vector3(f * (-w * 0.5 + 0.38), y, 0.05), Vector3(0.38, 0.06, 0.02))
			StandInMesh.box(tris, rng, Vector3(f * (w * 0.5 - 0.15), 1.0, 0.07), Vector3(0.06, 0.06, 0.03))
		"door_leaf_slab":
			StandInMesh.box(tris, rng, Vector3(0.0, h * 0.5, 0.0), Vector3(w * 0.5, h * 0.5, 0.1), 0.0, 0.02)
		"door_leaf_bars":
			for i: int in range(6):
				var x: float = f * (-w * 0.5 + 0.05 + float(i) * (w - 0.1) / 5.0)
				StandInMesh.rod(tris, Vector3(x, 0.0, 0.0), Vector3(x, h, 0.0), 0.035, 0.035, 5)
			for y: float in [0.3, 1.0, 1.7]:
				StandInMesh.box(tris, rng, Vector3(0.0, y, 0.0), Vector3(w * 0.5, 0.03, 0.03))
		"door_leaf_hide":
			StandInMesh.rod(tris, Vector3(-w * 0.5 - 0.05, h, 0.0), Vector3(w * 0.5 + 0.05, h, 0.0), 0.04, 0.04, 5)
			for i: int in range(4):
				var x0: float = -w * 0.5 + float(i) * w / 4.0
				var x1: float = x0 + w / 4.0
				var z0: float = 0.05 * sin(float(i) * 1.7)
				var z1: float = 0.05 * sin(float(i + 1) * 1.7)
				_sheet(tris, Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(x1, h - 0.03, z1), Vector3(x0, h - 0.03, z0))
	return {"leaf_size": Vector2(w, h), "hinge_side": hinge, "hinge_point": Vector3(float(hinge) * w * 0.5, 0.0, 0.0)}

# ---- fords and ornaments ----

## Flat stones across a bed, a cobble strip of low boxes between them.
static func _ford(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(rng.randi_range(6, 8)):
		StandInMesh.blob(tris, rng, Vector3(rng.randf_range(0.3, 0.5), 0.12, rng.randf_range(0.25, 0.4)), 0.15, 1, -0.3,
			Vector3(float(i) * 0.55 - 1.6 + rng.randf_range(-0.08, 0.08), 0.0, rng.randf_range(-0.2, 0.2)))
	for i: int in range(14):
		StandInMesh.box(tris, rng, Vector3(float(i) * 0.28 - 1.8, 0.04, rng.randf_range(-0.55, -0.35)),
			Vector3(0.1, 0.04, 0.09), rng.randf_range(0.0, PI), 0.15)

## A post with a base, a lantern box and a cap.
static func _lantern(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.box(tris, rng, Vector3(0.0, 0.1, 0.0), Vector3(0.2, 0.1, 0.2), 0.0, 0.03)
	StandInMesh.rod(tris, Vector3(0.0, 0.1, 0.0), Vector3(0.0, 1.7, 0.0), 0.07, 0.06, 6)
	StandInMesh.box(tris, rng, Vector3(0.0, 1.9, 0.0), Vector3(0.15, 0.2, 0.15))
	StandInMesh.rod(tris, Vector3(0.0, 2.1, 0.0), Vector3(0.0, 2.35, 0.0), 0.22, 0.0, 6)

## A tapering post with carved bands and a blob head.
static func _carved(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	StandInMesh.rod(tris, Vector3.ZERO, Vector3(0.0, 1.6, 0.0), 0.13, 0.1, 6)
	for y: float in [0.4, 0.8, 1.2]:
		StandInMesh.box(tris, rng, Vector3(0.0, y, 0.0), Vector3(0.16, 0.05, 0.16), rng.randf_range(0.0, PI), 0.05)
	StandInMesh.blob(tris, rng, Vector3(0.17, 0.2, 0.17), 0.15, 1, -0.5, Vector3(0.0, 1.75, 0.0))

## Four stacked, shrinking stones.
static func _cairn(tris: PackedVector3Array, rng: RandomNumberGenerator) -> void:
	var y: float = 0.0
	for r: float in [0.4, 0.3, 0.22, 0.14]:
		StandInMesh.blob(tris, rng, Vector3(r, r * 0.6, r) * rng.randf_range(0.9, 1.1), 0.15, 1, -0.7,
			Vector3(rng.randf_range(-0.04, 0.04), y + r * 0.42, rng.randf_range(-0.04, 0.04)))
		y += r * 0.9
