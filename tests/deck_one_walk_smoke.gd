# tier: fast
extends "res://tests/test_support.gd"

# FIX.525: a deck has one walking surface (the user, 2026-11-15, at On a Small Bridge 1196: "Never ending issue - why is this
# bridge flickering ALL THE TIME"; before it MAPEDIT.214 at 902, MAPEDIT.413 / FIX.378 at the Mighty Tree Bridge 116166). Two
# faces at one height fight in the depth buffer: the deck's top showed in two tones, patches that move with the camera. The
# trunk's look clamped its bark to the walk's level and laid its worn walk there too. The rule, for every look a bridge or a
# waterfront's deck is built in (ObjectBridges.build_bridge(), straight, covered and turning a corner): over every point of
# the deck where the topmost face turned up is the walk (within WALK_BAND of the floor's level), no other face turned up lies
# within ObjectBridges.WALK_CLEAR under it and parallel to it (PARALLEL: a board tilted across another meets it along a line, which
# does not fight). The land under a deck keeps the same clearance (bake/water/bridges_under.py, the bake's
# test tests/test_bridges_under.py). Ratchet: 0 decks break it.
#
#   ./run.sh --headless --script tests/deck_one_walk_smoke.gd

var failed: bool = false
## How near the floor's level the topmost face must be for the point to be the walk (a rail's top, a post, is not).
const WALK_BAND: float = 0.15
## The grid the deck is read on (units).
const STEP: float = 0.25
## Two faces this near parallel (the cosine of the angle between them) lie in one plane where they are near.
const PARALLEL: float = 0.998
## Every look build_bridge() has an arm or a build for ("" is the plank deck), besides ObjectBridges.PLACEHOLDERS and
## WATERFRONT_DECKS.
const LOOKS: Array[String] = ["", "silver", "silver_hung", "gilded", "iron", "natural", "natural_turf", "stone", "marble", "rope", "log", "fallen",
	"elven", "covered", "covered_stone", "covered_rope", "covered_hide"]

func run() -> void:
	var looks: Array[String] = []
	for look: String in LOOKS + ObjectBridges.PLACEHOLDERS + ObjectBridges.WATERFRONT_DECKS:
		if look not in looks:
			looks.append(look)
	var broken: Array[String] = []
	var decks: Array = []
	for look: String in looks:
		for turn: int in [0, 1]:
			decks.append(["bridge", look, turn])
	# the other deck kinds (DeckShape.DECKS): a drawbridge, where bridges meet
	for look: String in ["", "rotten"]:
		decks.append(["drawbridge", look, 0])
	for look: String in ["", "stone", "marble"]:
		decks.append(["bridge_cross", look, 0])
	for deck: Array in decks:
		var fights: Array[String] = fights_of(deck[0], deck[1], deck[2])
		if not fights.is_empty():
			broken.append("%s %s%s: %d points, e.g. %s" % [deck[0], deck[1] if not str(deck[1]).is_empty() else "plank",
				" (turning)" if deck[2] != 0 else "", fights.size(), fights.slice(0, 3)])
	check(broken.is_empty(), "every deck has one walking surface, nothing else within WALK_CLEAR (%.2f) under it: %d decks break it: %s"
		% [ObjectBridges.WALK_CLEAR, broken.size(), "\n  ".join(broken)])
	print("deck one walk smoke: %d decks, %d break the rule %s" % [decks.size(), broken.size(), "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

## The points of the deck of `kind` and `look` (turning a corner where `turn` is not 0) where a second face turned up lies within WALK_CLEAR
## under the walk: ["(x, z) walk h, other h"].
func fights_of(kind: String, look: String, turn: int) -> Array[String]:
	var deck := RoomObjectView.new()
	deck.turn = turn
	deck.build(kind, look)
	root.add_child(deck)
	# Every face turned up near the floor's level, rasterised onto the grid: {Vector2i: [[height, face, normal], ...]}.
	var cells: Dictionary = {}
	var face: int = 0
	for child: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		if piece.mesh == null or not piece.is_visible_in_tree():
			continue
		var xform: Transform3D = NatureMeshes.relative_transform(piece, deck)
		var tris: PackedVector3Array = piece.mesh.get_faces()
		for i: int in range(0, tris.size() - 2, 3):
			var a: Vector3 = xform * tris[i]
			var b: Vector3 = xform * tris[i + 1]
			var c: Vector3 = xform * tris[i + 2]
			face += 1
			# (Godot winds a front face clockwise seen from its front.)
			var n: Vector3 = (c - a).cross(b - a)
			if n.length() < 1e-8 or n.normalized().y < 0.5:
				continue
			if maxf(a.y, maxf(b.y, c.y)) < -WALK_BAND - ObjectBridges.WALK_CLEAR or minf(a.y, minf(b.y, c.y)) > WALK_BAND:
				continue
			var x0: int = ceili(minf(a.x, minf(b.x, c.x)) / STEP)
			var x1: int = floori(maxf(a.x, maxf(b.x, c.x)) / STEP)
			var z0: int = ceili(minf(a.z, minf(b.z, c.z)) / STEP)
			var z1: int = floori(maxf(a.z, maxf(b.z, c.z)) / STEP)
			for gx: int in range(x0, x1 + 1):
				for gz: int in range(z0, z1 + 1):
					# (a point a little off the grid, so it lies on no edge shared by two faces)
					var h: float = height_in(a, b, c, Vector2(gx * STEP + 0.0131, gz * STEP + 0.0071))
					if is_nan(h):
						continue
					var key := Vector2i(gx, gz)
					if not cells.has(key):
						cells[key] = []
					cells[key].append([h, face, n.normalized()])
	var out: Array[String] = []
	for key: Vector2i in cells:
		var faces: Array = cells[key]
		var top: Array = faces[0]
		for f: Array in faces:
			if f[0] > top[0]:
				top = f
		if absf(top[0]) > WALK_BAND:
			continue
		for f: Array in faces:
			if f[1] != top[1] and top[0] - f[0] < ObjectBridges.WALK_CLEAR and (f[2] as Vector3).dot(top[2]) > PARALLEL:
				out.append("(%.2f, %.2f) walk %.3f, %.3f" % [key.x * STEP, key.y * STEP, top[0], f[0]])
				break
	deck.queue_free()
	return out

## The height of triangle (a, b, c) over point p (x, z), NAN where p is not strictly inside it.
static func height_in(a: Vector3, b: Vector3, c: Vector3, p: Vector2) -> float:
	var v0 := Vector2(b.x - a.x, b.z - a.z)
	var v1 := Vector2(c.x - a.x, c.z - a.z)
	var v2 := Vector2(p.x - a.x, p.y - a.z)
	var den: float = v0.x * v1.y - v1.x * v0.y
	if absf(den) < 1e-9:
		return NAN
	var u: float = (v2.x * v1.y - v1.x * v2.y) / den
	var w: float = (v0.x * v2.y - v2.x * v0.y) / den
	if u <= 0.0 or w <= 0.0 or u + w >= 1.0:
		return NAN
	return a.y + u * (b.y - a.y) + w * (c.y - a.y)
