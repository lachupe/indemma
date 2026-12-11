class_name GrowthBarrier
extends RefCounted
## The barrier of growth on a closed side of a wood or of brush (FEAT.91 package 4, track A; the user, 2026-10-23: "it must be
## clear, there is NO WAY in this direction"; the trees and bushes "should twist a bit, not stand like | | | | | but build more of
## XXX, this is instantly a much harder passage for a human brain"). plan() lays one side out as data in the side's own terms and
## RoomBorders._plan_growth() turns each piece into an instance of a BarrierBatch. Pure data in, pure data out: no node, no kit,
## so tests/growth_barrier_smoke.gd reads the rules straight off the plan.
##
## A piece's frame: x along the side (from -SPAN to SPAN, the same way for both rooms of the edge), y up, z its depth in from the
## cell line toward the room. Layers, from the cell line in:
## - trees: a few crowned trees of the wood behind, leaning TREE_LEAN (a crowned tree leaning 30 degrees reads as broken);
## - the core: masses of dark undergrowth CORE_MIN_HEIGHT high and more, overlapping (no gap over MAX_GAP but at an exit);
## - stems: bare trunks, saplings and deadwood snags leaning STEM_LEAN either way, alternating, most in pairs whose stems cross at
##   CROSS of their height, just in front of the core: the XXX against its dark;
## - brambles: arching canes between the stems (the thicket's most, a wood's few);
## - logs: fallen trunks lying diagonally (LOG_ANGLE off the side's line), one end propped, an upturned root plate at the other;
## - scrub: low brush in front, toward the room.
## The line all of it follows wanders (line_at(): a seeded field, never the cell line); nothing stands at even spacing; an exit keeps
## a gap EXIT_GAP wide with the core beside it FLANK_RISE taller, and no stem leans into it.

## The stretch along the side a plan fills, either way of its middle: the neighbouring side's barrier closes the corner.
const SPAN: float = 6.8
## How tall the barrier stands at least (eye level 1.7 and a margin): the core's masses, and the stems' crossings over them.
const CORE_MIN_HEIGHT: float = 2.4
## The widest gap between the core's footprints anywhere but at an exit.
const MAX_GAP: float = 0.8
## The clear way at an exit (least, most), and how much taller the core stands beside it, how far from the gap.
const EXIT_GAP := Vector2(2.6, 3.2)
const FLANK_RISE: float = 0.6
const FLANK_REACH: float = 2.6
## How far in from the cell line the barrier's line stands, and its wander (two waves' amplitudes and paces, per unit along).
const DEPTH: float = 3.1
const WANDER_A: float = 0.6
const WANDER_B: float = 0.3
const WANDER_PACE := Vector2(0.41, 0.97)
## The core's masses: how far apart (a share of their summed radii: under 1 they overlap), radius as a share of height, jitter.
const CORE_APART := Vector2(0.55, 0.9)
## The chance a mass huddles into the last (0.3 of their radii apart and up to CORE_APART.x): the core in clumps, not a row.
const CORE_HUDDLE: float = 0.3
const CORE_RADIUS: float = 0.48
const CORE_JITTER: float = 0.3
## The lean of a stem (radians): 10 to 35 degrees, along the side, either way; across the side at most STEM_ACROSS.
const STEM_LEAN := Vector2(0.175, 0.61)
const STEM_ACROSS: float = 0.2
## How far in front of the core (toward the room) the stems stand, so their X reads against its dark: least, most.
const STEM_IN := Vector2(0.3, 0.9)
## The lean of a crowned tree, and of a core mass.
const TREE_LEAN := Vector2(0.09, 0.26)
const MASS_LEAN: float = 0.12
## The footprint of a tree kept off the cell lines and what the room keeps clear: its trunk and low boughs, not its crown.
const TREE_FOOT: float = 0.6
## Where the two stems of a pair cross, a share of the lower one's height.
const CROSS := Vector2(0.4, 0.7)
## How far apart in depth the two stems of a pair stand, so they pass each other.
const PAIR_DEPTH := Vector2(0.15, 0.4)
## The chance the next stem leans the other way from the last (alternating, not a rule a pattern shows).
const ALTERNATE: float = 0.85
## The most stems in a row a plan leans the same way.
const SAME_WAY: int = 2
## A fallen trunk: how far off the side's line it lies (radians), how far its high end is propped up (radians).
const LOG_ANGLE := Vector2(0.52, 1.05)
const LOG_PROP := Vector2(0.05, 0.28)
## Barrier detail "light" (GraphicsSettings.live_barrier_detail()): no scrub, no brambles, the core's masses this much wider (so
## fewer of them, overlapping all the same) and the stems this much further apart.
const LIGHT_CORE: float = 1.4
const LIGHT_STEMS: float = 1.5
## The words: denser (taller, closer, darker) and thorny (a thicket's brambles in a wood).
const THORN_WORDS: Array[String] = ["thorn", "bramble", "briar"]
const DENSE_WORDS: Array[String] = ["dense", "tangle", "impassable", "impenetrable", "thicket", "choked"]
const DENSE_RISE: float = 1.15
const DENSE_DARK: float = 0.25

## Three arrangements a look, one per side by its seed. `core` heights of the masses (least, most); `stems` pitch between stem groups
## along the side; `pair` the chance a group is a crossing pair; `stem_len` stems' length; `snag` the share that is deadwood;
## `trees` pitch between crowned trees (0: none), `tree_h`; `logs` fallen trunks (least, most); `brambles` how many; `scrub` pitch;
## `dark` how dark the core stands (0..1).
const ARRANGEMENTS: Dictionary = {
	"forest": [
		{"name": "leaning wood", "core": Vector2(2.4, 3.0), "stems": Vector2(1.5, 2.6), "pair": 0.7, "stem_len": Vector2(3.2, 4.6),
			"snag": 0.3, "trees": Vector2(3.6, 5.2), "tree_h": Vector2(5.0, 7.0), "logs": Vector2i(1, 2), "brambles": Vector2i(1, 3),
			"scrub": Vector2(2.4, 3.6), "dark": 0.55},
		{"name": "windfall", "core": Vector2(2.4, 2.8), "stems": Vector2(1.8, 3.0), "pair": 0.55, "stem_len": Vector2(3.0, 4.4),
			"snag": 0.6, "trees": Vector2(4.6, 6.4), "tree_h": Vector2(4.6, 6.4), "logs": Vector2i(2, 4), "brambles": Vector2i(2, 4),
			"scrub": Vector2(2.6, 4.0), "dark": 0.5},
		{"name": "dark wall", "core": Vector2(2.6, 3.4), "stems": Vector2(1.4, 2.2), "pair": 0.8, "stem_len": Vector2(3.4, 4.8),
			"snag": 0.2, "trees": Vector2(3.2, 4.4), "tree_h": Vector2(5.4, 7.2), "logs": Vector2i(1, 2), "brambles": Vector2i(1, 2),
			"scrub": Vector2(2.2, 3.2), "dark": 0.8},
	],
	"thicket": [
		{"name": "bramble tangle", "core": Vector2(2.4, 2.8), "stems": Vector2(1.2, 2.0), "pair": 0.75, "stem_len": Vector2(2.8, 3.8),
			"snag": 0.35, "trees": Vector2.ZERO, "tree_h": Vector2.ZERO, "logs": Vector2i(0, 1), "brambles": Vector2i(5, 8),
			"scrub": Vector2(1.8, 2.8), "dark": 0.55},
		{"name": "briar and deadwood", "core": Vector2(2.4, 2.9), "stems": Vector2(1.4, 2.4), "pair": 0.6, "stem_len": Vector2(3.0, 4.2),
			"snag": 0.7, "trees": Vector2(8.0, 12.0), "tree_h": Vector2(3.8, 5.0), "logs": Vector2i(1, 3), "brambles": Vector2i(4, 6),
			"scrub": Vector2(2.2, 3.2), "dark": 0.6},
		{"name": "saplings in brush", "core": Vector2(2.4, 3.0), "stems": Vector2(1.1, 1.8), "pair": 0.85, "stem_len": Vector2(3.2, 4.4),
			"snag": 0.15, "trees": Vector2(6.0, 9.0), "tree_h": Vector2(4.0, 5.4), "logs": Vector2i(0, 1), "brambles": Vector2i(3, 5),
			"scrub": Vector2(1.8, 2.6), "dark": 0.45},
	],
}
## The core's and the scrub's masses by look (NatureMeshes.hedge_mesh() pieces); two of the core's pool stand on a side (few batches).
const CORE_POOL: Dictionary = {
	"forest": ["wood_dark", "wood_fir", "wood_mixed"],
	"thicket": ["hedge_bramble", "hedge_mixed", "tall_mixed"],
}
const SCRUB_POOL: Dictionary = {
	"forest": ["scrub_low", "scrub_mixed"],
	"thicket": ["scrub_thorn", "scrub_bramble"],
}

## What a room's words say of its growth: {"dense": bool, "thorny": bool}.
static func words_of(text: String) -> Dictionary:
	var low: String = text.to_lower()
	return {"dense": DENSE_WORDS.any(func(word: String) -> bool: return low.contains(word)),
		"thorny": THORN_WORDS.any(func(word: String) -> bool: return low.contains(word))}

## The look of a growth side: "thicket" for brush or thorny words, else "forest".
static func look_of(wood: bool, words: Dictionary) -> String:
	return "forest" if wood and not bool(words.get("thorny", false)) else "thicket"

## The clear way at an exit about `centre` along the side: its width from the side's seed, within EXIT_GAP.
static func exit_gap(key: String, centre: float = 0.0) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":exit").hash()
	var half: float = rng.randf_range(EXIT_GAP.x, EXIT_GAP.y) * 0.5
	return Vector2(centre - half, centre + half)

## How far in from the cell line the barrier's line stands `along` the side: DEPTH and the side's seeded wander.
static func line_at(key: String, along: float) -> float:
	var phases: Vector2 = _phases(key)
	return _line(phases, along)

static func _phases(key: String) -> Vector2:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":line").hash()
	return Vector2(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))

static func _line(phases: Vector2, along: float) -> float:
	return DEPTH + WANDER_A * sin(along * WANDER_PACE.x + phases.x) + WANDER_B * sin(along * WANDER_PACE.y + phases.y)

## The unit direction of a piece leaning `along` radians along the side (+ toward +x) and `across` radians across it (+ toward the room).
static func lean_dir(along: float, across: float) -> Vector3:
	return Vector3(sin(along), cos(along) * cos(across), cos(along) * sin(across)).normalized()

## The lean of a direction along the side, radians (signed: + toward +x).
static func lean_of(dir: Vector3) -> float:
	return atan2(dir.x, Vector2(dir.y, dir.z).length())

static func _distance_to_gap(gaps: Array[Vector2], at: float) -> float:
	var near: float = INF
	for gap: Vector2 in gaps:
		near = minf(near, maxf(maxf(gap.x - at, at - gap.y), 0.0))
	return near

static func _in_gap(gaps: Array[Vector2], from: float, to: float) -> bool:
	for gap: Vector2 in gaps:
		if maxf(from, to) > gap.x and minf(from, to) < gap.y:
			return true
	return false

## One piece of a plan. `layer`: tree, core, stem, snag, bramble, log, scrub. `foot` (x along, y 0, z depth in from the cell
## line); `dir` the unit direction it stands (or a log lies) along; `size` its height (a mass, a tree), length (a stem, a log) or
## scale (a bramble); `radius` its footprint's; `yaw` its turn about its own axis; `pick` 0..1 (which of a pool);
## `dark` 0..1; `pair` the crossing pair it belongs to (-1 none).
static func _piece(layer: String, foot: Vector3, dir: Vector3, size: float, radius: float, yaw: float, pick: float, dark: float,
		pair: int = -1) -> Dictionary:
	# never on or by the cell line: in past ACCENT_IN and half the piece's reach, as BorderSite.off_the_lines() keeps it
	foot.z = maxf(foot.z, RoomBorders.ACCENT_IN.x + minf(radius * 0.5, 1.0))
	return {"layer": layer, "foot": foot, "dir": dir, "size": size, "radius": radius, "yaw": yaw, "pick": pick,
		"dark": clampf(dark, 0.0, 1.0), "pair": pair}

## The plan of one side seeded by `key`: `look` forest or thicket, `dense` the words', `gaps` the stretches kept clear for exits
## (exit_gap()), none on a wholly closed side.
static func plan(key: String, look: String, dense: bool, gaps: Array[Vector2], light: bool = false) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":growth").hash()
	var set: Array = ARRANGEMENTS[look]
	var arrangement: Dictionary = set[rng.randi() % set.size()]
	var rise: float = DENSE_RISE if dense else 1.0
	var pace: float = 0.75 if dense else 1.0
	var dark: float = float(arrangement["dark"]) + (DENSE_DARK if dense else 0.0)
	var phases: Vector2 = _phases(key)
	var out: Array[Dictionary] = []
	# The core: masses end to end, each overlapping the last; a gap kept open at an exit, the masses beside it taller.
	var core: Vector2 = arrangement["core"]
	var at: float = -SPAN
	var last_radius: float = 0.0
	var floor_at: float = -INF
	var first: bool = true
	for guard: int in range(60):
		var height: float = rng.randf_range(core.x, core.y) * rise
		var radius: float = height * CORE_RADIUS * rng.randf_range(0.8, 1.25) * (LIGHT_CORE if light else 1.0)
		var apart: float = rng.randf_range(CORE_APART.x, CORE_APART.y) if rng.randf() > CORE_HUDDLE else rng.randf_range(0.3, CORE_APART.x)
		var jitter: float = rng.randf_range(-CORE_JITTER, CORE_JITTER)
		var tip: Vector2 = Vector2(rng.randf_range(-MASS_LEAN, MASS_LEAN), rng.randf_range(-MASS_LEAN, MASS_LEAN) * 0.5)
		var yaw: float = rng.randf_range(-0.5, 0.5) + (PI if rng.randf() < 0.5 else 0.0)
		var pick: float = rng.randf()
		var shade: float = dark + rng.randf_range(-0.1, 0.1)
		at = -SPAN + radius * 0.5 if first else at + (last_radius + radius) * apart
		first = false
		at = maxf(at, floor_at + radius)
		for gap: Vector2 in gaps:
			if at + radius > gap.x and at - radius < gap.y:
				if at <= (gap.x + gap.y) * 0.5:
					at = gap.x - radius
					floor_at = gap.y
				else:
					at = gap.y + radius
		if at > SPAN + radius * 0.3:
			break
		var near: float = minf(_distance_to_gap(gaps, at - radius), _distance_to_gap(gaps, at + radius))
		if near < FLANK_REACH:
			height += FLANK_RISE * (1.0 - near / FLANK_REACH)
		out.append(_piece("core", Vector3(at, 0.0, _line(phases, at) + jitter), lean_dir(tip.x, tip.y), height, radius, yaw, pick, shade))
		last_radius = radius
		if at >= SPAN - radius * 0.5:
			break
	# The stems: groups along the side at uneven pitch; a pair crossing at CROSS of the lower one's height, a single leaning the
	# other way from the last most of the time. Deadwood (snags) among them. None leans into an exit's gap.
	var pitch: Vector2 = arrangement["stems"]
	var stem_len: Vector2 = arrangement["stem_len"]
	var sign_of: float = 1.0 if rng.randf() < 0.5 else -1.0
	var pair_id: int = 0
	var same_way: int = 0
	var s: float = -SPAN + rng.randf_range(0.2, pitch.x)
	while s < SPAN:
		var pair: bool = rng.randf() < float(arrangement["pair"])
		var length_a: float = rng.randf_range(stem_len.x, stem_len.y) * rise
		var length_b: float = rng.randf_range(stem_len.x, stem_len.y) * rise
		var lean_a: float = rng.randf_range(STEM_LEAN.x, STEM_LEAN.y)
		var lean_b: float = rng.randf_range(STEM_LEAN.x, STEM_LEAN.y)
		var across_a: float = rng.randf_range(-STEM_ACROSS, STEM_ACROSS)
		var across_b: float = rng.randf_range(-STEM_ACROSS, STEM_ACROSS)
		var cross: float = rng.randf_range(CROSS.x, CROSS.y)
		var depth_apart: float = rng.randf_range(PAIR_DEPTH.x, PAIR_DEPTH.y)
		var in_out: float = rng.randf_range(STEM_IN.x, STEM_IN.y)
		var snag_a: bool = rng.randf() < float(arrangement["snag"])
		var snag_b: bool = rng.randf() < float(arrangement["snag"])
		var yaw_a: float = rng.randf_range(0.0, TAU)
		var yaw_b: float = rng.randf_range(0.0, TAU)
		var pick: float = rng.randf()
		var flip: bool = rng.randf() < ALTERNATE
		var advance: float = rng.randf_range(pitch.x * 0.6, pitch.y * 1.25) * pace * (LIGHT_STEMS if light else 1.0)
		var depth: float = _line(phases, s) + in_out
		var placed: bool = false
		if pair:
			# Stem A leans toward +x from the left foot, B toward -x from the right one: they cross where both have come the same way.
			var dir_a: Vector3 = lean_dir(lean_a, across_a)
			var dir_b: Vector3 = lean_dir(-lean_b, across_b)
			var high: float = cross * minf(length_a * dir_a.y, length_b * dir_b.y)
			var apart_feet: float = high * (dir_a.x / dir_a.y - dir_b.x / dir_b.y)
			var foot_a := Vector3(s - apart_feet * 0.5, 0.0, depth - depth_apart * 0.5)
			var foot_b := Vector3(s + apart_feet * 0.5, 0.0, depth + depth_apart * 0.5)
			var tips: Array[float] = [foot_a.x, foot_a.x + dir_a.x * length_a, foot_b.x, foot_b.x + dir_b.x * length_b]
			if not _in_gap(gaps, tips.min(), tips.max()) and tips.min() > -SPAN - 0.6 and tips.max() < SPAN + 0.6:
				out.append(_piece("snag" if snag_a else "stem", foot_a, dir_a, length_a, 0.15, yaw_a, pick, dark, pair_id))
				out.append(_piece("snag" if snag_b else "stem", foot_b, dir_b, length_b, 0.15, yaw_b, fmod(pick + 0.5, 1.0), dark, pair_id))
				pair_id += 1
				placed = true
				sign_of = -1.0
				same_way = 1
		if not placed:
			# a single, or a pair that would reach into an exit or past the side's ends; never a third leaning the way of the last two
			var lean_sign: float = -sign_of if flip or same_way >= SAME_WAY else sign_of
			var dir: Vector3 = lean_dir(lean_sign * lean_a, across_a)
			if _in_gap(gaps, s, s + dir.x * length_a):
				lean_sign = -lean_sign
				dir = lean_dir(lean_sign * lean_a, across_a)
			if not _in_gap(gaps, s, s + dir.x * length_a) and not (lean_sign == sign_of and same_way >= SAME_WAY):
				out.append(_piece("snag" if snag_a else "stem", Vector3(s, 0.0, depth), dir, length_a, 0.15, yaw_a, pick, dark))
				same_way = same_way + 1 if lean_sign == sign_of else 1
				sign_of = lean_sign
		s += advance
	# The crowned trees of the wood behind, nearer the cell line, leaning a little either way.
	var trees: Vector2 = arrangement["trees"]
	if trees.x > 0.0:
		var tree_h: Vector2 = arrangement["tree_h"]
		var t: float = -SPAN + rng.randf_range(0.4, trees.x)
		var tree_sign: float = 1.0 if rng.randf() < 0.5 else -1.0
		while t < SPAN:
			var height: float = rng.randf_range(tree_h.x, tree_h.y) * rise
			var lean: float = rng.randf_range(TREE_LEAN.x, TREE_LEAN.y)
			var back: float = rng.randf_range(0.2, 0.5)
			var yaw: float = rng.randf_range(0.0, TAU)
			var pick: float = rng.randf()
			var advance: float = rng.randf_range(trees.x, trees.y) * pace
			tree_sign = -tree_sign if rng.randf() < ALTERNATE else tree_sign
			if _distance_to_gap(gaps, t) > 1.0:
				out.append(_piece("tree", Vector3(t, 0.0, _line(phases, t) - back), lean_dir(tree_sign * lean, 0.0), height, TREE_FOOT,
					yaw, pick, dark * 0.5))
			t += advance
	# Brambles: arching canes in and before the core.
	var brambles: Vector2i = arrangement["brambles"]
	var count: int = 0 if light else rng.randi_range(brambles.x, brambles.y) + (2 if dense else 0)
	for i: int in range(count):
		var along: float = rng.randf_range(-SPAN, SPAN)
		var size: float = rng.randf_range(0.8, 1.5) * rise
		var off: float = rng.randf_range(0.2, 1.2)
		var yaw: float = rng.randf_range(-0.6, 0.6) + (PI if rng.randf() < 0.5 else 0.0)
		var pick: float = rng.randf()
		if _distance_to_gap(gaps, along) > size * 0.9:
			out.append(_piece("bramble", Vector3(along, 0.0, _line(phases, along) + off), Vector3.UP, size, size * 0.8, yaw, pick, dark))
	# Fallen trunks lying diagonally, one end propped on the growth, the root plate at the other.
	var logs: Vector2i = arrangement["logs"]
	var log_count: int = rng.randi_range(logs.x, logs.y) + (1 if dense else 0)
	for i: int in range(log_count):
		var along: float = rng.randf_range(-SPAN + 1.5, SPAN - 1.5)
		var angle: float = rng.randf_range(LOG_ANGLE.x, LOG_ANGLE.y) * (1.0 if rng.randf() < 0.5 else -1.0)
		var prop: float = rng.randf_range(LOG_PROP.x, LOG_PROP.y)
		var length: float = rng.randf_range(2.6, 4.0)
		var off: float = rng.randf_range(0.0, 0.9)
		var pick: float = rng.randf()
		# its root end (the root plate, GrowthStems "trunk") toward the room, its top end propped in the core
		var dir := Vector3(signf(angle) * cos(angle) * cos(prop), sin(prop), -absf(sin(angle)) * cos(prop))
		var half: float = length * 0.5 * absf(dir.x) + 0.6
		if _distance_to_gap(gaps, along) < half:
			continue
		out.append(_piece("log", Vector3(along, 0.0, _line(phases, along) + off), dir, length, length * 0.5, 0.0, pick, dark))
	# Low scrub in front, toward the room.
	var scrub: Vector2 = arrangement["scrub"]
	var b: float = -SPAN + rng.randf_range(0.3, scrub.x)
	while b < SPAN and not light:
		var height: float = rng.randf_range(0.7, 1.4)
		var off: float = rng.randf_range(0.8, 1.4)
		var tip: float = rng.randf_range(-MASS_LEAN, MASS_LEAN)
		var yaw: float = rng.randf_range(0.0, TAU)
		var pick: float = rng.randf()
		var advance: float = rng.randf_range(scrub.x, scrub.y)
		if _distance_to_gap(gaps, b) > height * 0.6:
			out.append(_piece("scrub", Vector3(b, 0.0, _line(phases, b) + off), lean_dir(tip, 0.0), height, height * 0.55, yaw, pick, dark * 0.7))
		b += advance
	return out

## Where the stems of a crossing pair cross, as a share of the lower stem's height (NAN where they do not cross): the two lines
## seen from the room (x along, y up).
static func crossing(a: Dictionary, b: Dictionary) -> float:
	var foot_a: Vector3 = a["foot"]
	var foot_b: Vector3 = b["foot"]
	var dir_a: Vector3 = a["dir"]
	var dir_b: Vector3 = b["dir"]
	var slope: float = dir_a.x / dir_a.y - dir_b.x / dir_b.y
	if absf(slope) < 0.0001:
		return NAN
	var high: float = (foot_b.x - foot_a.x) / slope
	var lower: float = minf(float(a["size"]) * dir_a.y, float(b["size"]) * dir_b.y)
	return high / lower if lower > 0.0 else NAN

## The core's uncovered stretches along the side between -SPAN and SPAN: the gaps between the footprints of the core's masses
## CORE_MIN_HEIGHT high or more. The clarity rule (a test): none wider than MAX_GAP except where an exit's gap lies.
static func holes(pieces: Array[Dictionary]) -> Array[Vector2]:
	var covers: Array[Vector2] = []
	for piece: Dictionary in pieces:
		if str(piece["layer"]) == "core" and float(piece["size"]) >= CORE_MIN_HEIGHT:
			var x: float = (piece["foot"] as Vector3).x
			covers.append(Vector2(x - float(piece["radius"]), x + float(piece["radius"])))
	covers.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	var found: Array[Vector2] = []
	var reached: float = -SPAN
	for cover: Vector2 in covers:
		if cover.x > reached:
			found.append(Vector2(reached, cover.x))
		reached = maxf(reached, cover.y)
	if reached < SPAN:
		found.append(Vector2(reached, SPAN))
	return found
