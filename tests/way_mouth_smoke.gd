# tier: fast
extends "res://tests/test_support.gd"

# What the end of a way up or down looks like (fact way.mouth, WayMouth; FIX.795's look step). The user, 2026-12-02: "square form,
# unnatural. ... Cave probably needs just a dark opening, with some ornament, stones, rope hanging or ladder visibly going down and arrow
# down pointing towards it." Built into the way's Mesher (RoomWaysBuilder.shape()) for every kind, as the game builds it:
#   - a natural opening has no straight edge, lies round the floor's whole cut, and has 5-9 stones on its rim, none toward its mouth;
#   - the piece one goes down by stands over the rim and goes down into the dark (a natural hole or climb: a rope);
#   - the arrow lies on the floor at the record's arrow point (RoomWays.mouth()), pointing at the opening;
#   - a way up draws no block: a rope or a ladder from the floor to its top;
#   - where the cave shell cut the opening (shell_cut) the game draws no second well.
#
#   ./run.sh --headless --script tests/way_mouth_smoke.gd

var failed: bool = false

const DOWN_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "hole", "climb", "stairs", "winding", "slope", "tree"]
## The kinds one climbs: their piece stands over the rim.
const CLIMBED: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "hole", "climb"]
const UP_KINDS: Array[String] = ["ladder", "rope", "rope_ladder", "hole", "climb"]

func run() -> void:
	for variant: int in range(WayMouth.SEEDS):
		for kind: String in DOWN_KINDS:
			down_checks(kind, variant)
	for kind: String in UP_KINDS:
		up_checks(kind)
	shell_checks()
	end_test(1 if failed else 0)

func anchor_of(kind: String, variant: int, finish: String = WayMouth.NATURAL) -> Dictionary:
	return {"way": kind, WayMouth.FINISH: finish, WayMouth.SEED: variant}

func built(kind: String, direction: String, anchor: Dictionary) -> RoomWaysBuilder.Mesher:
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	var material: String = RoomWays.material_for(kind, "", ["CAVERN"])
	RoomWaysBuilder.shape(m, kind, direction, RoomWays.size_of(anchor), material, "rock", false, anchor)
	return m

func points_of(mesh: ArrayMesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mesh == null:
		return out
	for surface: int in range(mesh.get_surface_count()):
		out.append_array(mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	return out

func down_checks(kind: String, variant: int) -> void:
	var anchor: Dictionary = anchor_of(kind, variant)
	var said: String = "%s down (variant %d)" % [kind, variant]
	var cut: Rect2 = RoomWays.hole(anchor)
	var ring: PackedVector2Array = WayMouth.ring(cut, variant)
	# No straight edge: along any stretch of the ring a unit long, some point stands off the chord between its ends.
	var straight: String = ""
	for k: int in range(ring.size()):
		var run: float = 0.0
		var j: int = k
		while run < 1.0 and j < k + ring.size():
			run += ring[j % ring.size()].distance_to(ring[(j + 1) % ring.size()])
			j += 1
		var a: Vector2 = ring[k]
		var b: Vector2 = ring[j % ring.size()]
		var off: float = 0.0
		for i: int in range(k + 1, j):
			off = maxf(off, Geometry2D.get_closest_point_to_segment(ring[i % ring.size()], a, b).distance_to(ring[i % ring.size()]))
		if j > k + 1 and off < 0.008:
			straight = "from %s to %s (off %.3f)" % [a, b, off]
			break
	check(straight.is_empty(), "%s: the opening has no straight edge: %s" % [said, straight])
	# Round the whole cut: the lip covers every straight edge the floor's cut leaves.
	var inside: int = 0
	for p: Vector2 in ring:
		if cut.grow(0.05).has_point(p):
			inside += 1
	check(inside == 0, "%s: the ring lies round the floor's whole cut (%d points inside it)" % [said, inside])
	var m: RoomWaysBuilder.Mesher = built(kind, "down", anchor)
	check(m.shaft_mesh() != null, "%s: a dark well down" % said)
	# The stones: 5-9, on the rim, none toward the mouth (-z).
	var stones: Array[Array] = WayMouth.stones(ring, PackedFloat32Array(), cut.get_center(), variant)
	check(stones.size() >= WayMouth.STONES_LEAST and stones.size() <= WayMouth.STONES_MOST, "%s: %d stones on its rim" % [said, stones.size()])
	for corners: Array in stones:
		var middle := Vector3.ZERO
		for p: Vector3 in corners:
			middle += p / 8.0
		var from: Vector2 = Vector2(middle.x, middle.z) - cut.get_center()
		check(absf(angle_difference(from.angle(), -PI / 2.0)) > WayMouth.GAP * 0.5, "%s: no stone in the gap toward the mouth: %s" % [said, middle])
		check(not cut.has_point(Vector2(middle.x, middle.z)), "%s: a stone stands on the rim, not in the opening: %s" % [said, middle])
	# The piece over the rim, going down into the dark.
	if kind in CLIMBED:
		var piece: AABB = AABB()
		var any: bool = false
		for mesh: ArrayMesh in [m.timber_mesh(), m.plain_mesh()]:
			for p: Vector3 in points_of(mesh):
				if cut.grow(1.3).has_point(Vector2(p.x, p.z)):
					piece = AABB(p, Vector3.ZERO) if not any else piece.expand(p)
					any = true
		check(any and piece.end.y >= 0.35 and piece.position.y <= -2.0,
			"%s: what one goes down by stands over the rim and goes down into the dark: %s" % [said, piece])
	arrow_checks(m, anchor, said, cut.get_center())

## The arrow on the floor at the record's arrow point, pointing at `target`: drawn alone into a Mesher, it lies along the line from the
## arrow point to `target`, on the floor, and its wide head is on the target's side.
func arrow_checks(_built: RoomWaysBuilder.Mesher, anchor: Dictionary, said: String, target: Vector2) -> void:
	var m := RoomWaysBuilder.Mesher.new(false, Vector2.ZERO)
	WayMouth.arrow(m, anchor, target)
	var points: PackedVector3Array = points_of(m.plain_mesh())
	var mouth: Vector3 = RoomWays.mouth(anchor)
	var from := Vector2(mouth.x, mouth.z)
	var dir: Vector2 = (target - from).normalized()
	var wide_behind: int = 0
	var off_line: int = 0
	var middle := Vector2.ZERO
	for p: Vector3 in points:
		var at := Vector2(p.x, p.z) - from
		var across: float = absf(at.dot(Vector2(-dir.y, dir.x)))
		if across > 0.3:
			off_line += 1
		if across > 0.15 and at.dot(dir) < -0.1:
			wide_behind += 1
		middle += at / points.size()
		check(p.y > 0.0 and p.y < 0.1, "%s: the arrow lies on the floor (%.3f)" % [said, p.y])
	check(not points.is_empty() and off_line == 0 and wide_behind == 0 and middle.length() < 0.2,
		"%s: the arrow at the arrow point points at the opening (%d off its line, %d wide behind, middle %s)" % [said, off_line, wide_behind, middle])

func up_checks(kind: String) -> void:
	var anchor: Dictionary = anchor_of(kind, 0)
	var said: String = "%s up" % kind
	var m: RoomWaysBuilder.Mesher = built(kind, "up", anchor)
	var h: float = RoomWays.reach_of(anchor, "up")
	# No block: nothing of rock or stone stands up thick in all three ways (the arrow is flat, a rope and a ladder thin).
	for mesh: ArrayMesh in [m.solid_mesh(), m.rough_mesh()]:
		check(mesh == null, "%s: no rock or stone block" % said)
	var plain: PackedVector3Array = points_of(m.plain_mesh())
	for p: Vector3 in plain:
		check(p.y < 0.2, "%s: nothing plain stands up (%s)" % [said, p])
	var piece: AABB = m.timber_mesh().get_aabb() if m.timber_mesh() != null else AABB()
	check(piece.position.y <= 0.35 and piece.end.y >= h - 0.35, "%s: a rope or ladder from the floor to its top (%.2f): %s" % [said, h, piece])
	check(minf(piece.size.x, piece.size.z) < 0.7, "%s: the piece is a rope or a ladder, not a block: %s" % [said, piece])
	arrow_checks(m, anchor, said, WayMouth.arrow_target(anchor, "up"))

## The cave shell cut the opening (the record's shell_cut): the shell is its one drawer, so the game lays no well, kerb or stone there, and a
## natural slope no ramp; only what one goes down by.
func shell_checks() -> void:
	for kind: String in ["ladder", "hole", "stairs", "slope"]:
		for finish: String in [WayMouth.NATURAL, WayMouth.FINISHED]:
			var anchor: Dictionary = anchor_of(kind, 3, finish)
			anchor["shell_cut"] = true
			var m: RoomWaysBuilder.Mesher = built(kind, "down", anchor)
			check(m.shaft_mesh() == null and m.dark_mesh() == null and m.edges == 0, "%s down in a %s shell room: no well, kerb or stones" % [kind, finish])
		var natural: Dictionary = anchor_of(kind, 3)
		natural["shell_cut"] = true
		var piece: RoomWaysBuilder.Mesher = built(kind, "down", natural)
		if kind == "slope":
			check(piece.ramps == 0 and piece.bare == 0 and piece.steps == 0, "a natural slope down in a shell: no ramp, no wedge")
	# A finished room keeps its straight well and kerb.
	var built_stairs: RoomWaysBuilder.Mesher = built("stairs", "down", anchor_of("stairs", 0, WayMouth.FINISHED))
	check(built_stairs.shaft_mesh() != null and built_stairs.edges > 0, "stairs down in a built room: its straight well and kerb")
