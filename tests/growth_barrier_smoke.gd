# tier: fast
extends "res://tests/test_support.gd"

# A barrier of growth's rules (FEAT.91 package 4; the user, 2026-10-23: trees and bushes "should twist a bit, not stand like
# | | | | | but build more of XXX"), read off GrowthBarrier.plan() for many seeds, no map:
#   lean       every stem and snag leans STEM_LEAN (10 to 35 degrees) along the side; a crowned tree TREE_LEAN (5 to 15);
#   alternate  along the side, between the crossing pairs (each an X), no more than MAX_SAME_WAY single stems in a row lean one way;
#   crossing   the two stems of a pair cross at CROSS (0.4 to 0.7) of the lower one's height;
#   uneven     the stems' feet are not evenly spaced (UNEVEN_STEMS, UNEVEN_CORE), nor the core's;
#   off line   every foot stands in from the cell line past ACCENT_IN and its own reach (BorderSite.off_the_lines() moves none), and
#              the barrier's line wanders (the core's depths spread over half a unit at least);
#   clear      the core stands CORE_MIN_HEIGHT and more with no gap over MAX_GAP; with an exit, its gap EXIT_GAP wide is the one
#              hole, and no piece stands or leans into it;
#   variety    each look shows its three arrangements.
#
#   ./run.sh --headless --script tests/growth_barrier_smoke.gd

var failed: bool = false
## The most single stems in a row along the side, no crossing pair between them, that lean the same way (alternate): a plan leans
## at most GrowthBarrier.SAME_WAY so; two singles about one middle may swap.
const MAX_SAME_WAY: int = 3
## The least spread of the gaps between neighbouring stems' feet and the core's masses (their deviation over their mean: 0 is a ruler's
## even row), and the least spread of the core's depths along a closed side (half that with an exit, fewer masses).
const UNEVEN_STEMS: float = 0.15
const UNEVEN_CORE: float = 0.08
const WANDER: float = 0.5

## Where a stem's middle stands along the side.
func middle(piece: Dictionary) -> float:
	return (piece["foot"] as Vector3).x + (piece["dir"] as Vector3).x * float(piece["size"]) * 0.5

## The coefficient of variation of the gaps between sorted values.
func spread(values: Array[float]) -> float:
	values.sort()
	var gaps: Array[float] = []
	for i: int in range(1, values.size()):
		gaps.append(values[i] - values[i - 1])
	if gaps.size() < 2:
		return 1.0
	var mean: float = 0.0
	for g: float in gaps:
		mean += g
	mean /= gaps.size()
	var variance: float = 0.0
	for g: float in gaps:
		variance += (g - mean) * (g - mean)
	return sqrt(variance / gaps.size()) / maxf(mean, 0.001)

func judge(key: String, pieces: Array[Dictionary], gaps: Array[Vector2], light: bool = false) -> void:
	var stems: Array[Dictionary] = []
	var core_x: Array[float] = []
	var core_depth: Array[float] = []
	var pairs: Dictionary = {}
	for piece: Dictionary in pieces:
		var layer: String = piece["layer"]
		var foot: Vector3 = piece["foot"]
		var dir: Vector3 = piece["dir"]
		var lean: float = absf(GrowthBarrier.lean_of(dir))
		var least_in: float = RoomBorders.ACCENT_IN.x + minf(float(piece["radius"]) * 0.5, 1.0)
		check(foot.z >= least_in - 0.001, "%s: %s at %.2f stands %.2f from the cell line (least %.2f)" % [key, layer, foot.x, foot.z, least_in])
		for gap: Vector2 in gaps:
			check(foot.x <= gap.x + 0.01 or foot.x >= gap.y - 0.01, "%s: %s's foot %.2f in the exit %s" % [key, layer, foot.x, gap])
		match layer:
			"stem", "snag":
				stems.append(piece)
				check(lean >= GrowthBarrier.STEM_LEAN.x - 0.001 and lean <= GrowthBarrier.STEM_LEAN.y + 0.001,
					"%s: a stem leans %.1f degrees" % [key, rad_to_deg(lean)])
				var tip: float = foot.x + dir.x * float(piece["size"])
				for gap: Vector2 in gaps:
					check(maxf(foot.x, tip) <= gap.x + 0.01 or minf(foot.x, tip) >= gap.y - 0.01, "%s: a stem leans into the exit" % key)
				if int(piece["pair"]) >= 0:
					if not pairs.has(piece["pair"]):
						pairs[piece["pair"]] = []
					(pairs[piece["pair"]] as Array).append(piece)
			"tree":
				check(lean >= GrowthBarrier.TREE_LEAN.x - 0.001 and lean <= GrowthBarrier.TREE_LEAN.y + 0.001,
					"%s: a tree leans %.1f degrees" % [key, rad_to_deg(lean)])
			"core":
				core_x.append(foot.x)
				core_depth.append(foot.z)
				check(float(piece["size"]) >= GrowthBarrier.CORE_MIN_HEIGHT, "%s: a core mass %.2f high" % [key, float(piece["size"])])
			"log":
				var off_line: float = absf(atan2(dir.z, dir.x))
				off_line = minf(off_line, PI - off_line)
				check(off_line >= GrowthBarrier.LOG_ANGLE.x - 0.01, "%s: a fallen trunk %.0f degrees off the line" % [key, rad_to_deg(off_line)])
	check(stems.size() >= (3 if not gaps.is_empty() or light else 4), "%s: %d stems" % [key, stems.size()])
	for id: Variant in pairs:
		var pair: Array = pairs[id]
		check(pair.size() == 2, "%s: pair %s of %d" % [key, id, pair.size()])
		if pair.size() == 2:
			var at: float = GrowthBarrier.crossing(pair[0], pair[1])
			check(at >= GrowthBarrier.CROSS.x - 0.01 and at <= GrowthBarrier.CROSS.y + 0.01, "%s: a pair crosses at %.2f of its height" % [key, at])
	# The groups along the side by their middles: a crossing pair is an X (it leans both ways), a single leans one way; no more than
	# MAX_SAME_WAY singles in a row lean the same way with no X between them.
	var groups: Array[Vector2] = []
	var feet: Array[float] = []
	for stem: Dictionary in stems:
		feet.append((stem["foot"] as Vector3).x)
		if int(stem["pair"]) < 0:
			groups.append(Vector2(middle(stem), signf((stem["dir"] as Vector3).x)))
	for id: Variant in pairs:
		var pair: Array = pairs[id]
		groups.append(Vector2((middle(pair[0]) + middle(pair[-1])) * 0.5, 0.0))
	groups.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var run: int = 0
	var longest: int = 0
	for i: int in range(groups.size()):
		run = 0 if groups[i].y == 0.0 else (run + 1 if i > 0 and groups[i].y == groups[i - 1].y else 1)
		longest = maxi(longest, run)
	check(longest <= MAX_SAME_WAY, "%s: %d single stems in a row lean one way" % [key, longest])
	check(spread(feet) >= UNEVEN_STEMS, "%s: stems evenly spaced (%.2f)" % [key, spread(feet)])
	if gaps.is_empty() and not light:
		check(spread(core_x) >= UNEVEN_CORE, "%s: the core evenly spaced (%.2f)" % [key, spread(core_x)])
	check(core_depth.max() - core_depth.min() >= (WANDER if gaps.is_empty() else WANDER * 0.5), "%s: the line does not wander (%.2f)" % [key, core_depth.max() - core_depth.min()])
	var wide: int = 0
	for hole: Vector2 in GrowthBarrier.holes(pieces):
		if hole.y - hole.x > GrowthBarrier.MAX_GAP + 0.001:
			wide += 1
			var at_exit: bool = gaps.any(func(gap: Vector2) -> bool: return hole.x >= gap.x - 0.05 and hole.y <= gap.y + 0.05)
			check(at_exit, "%s: a hole %s in the core off any exit" % [key, hole])
	check(wide == gaps.size(), "%s: %d wide holes, %d exits" % [key, wide, gaps.size()])
	check(pieces.size() <= 70, "%s: %d pieces" % [key, pieces.size()])

func run() -> void:
	for look: String in ["forest", "thicket"]:
		var names: Dictionary = {}
		for n: int in range(80):
			var key: String = "t%d:%s" % [n, look]
			judge(key, GrowthBarrier.plan(key, look, n % 5 == 0, [] as Array[Vector2]), [] as Array[Vector2])
			var gap: Vector2 = GrowthBarrier.exit_gap(key)
			check(gap.y - gap.x >= GrowthBarrier.EXIT_GAP.x - 0.001 and gap.y - gap.x <= GrowthBarrier.EXIT_GAP.y + 0.001, "%s: exit width" % key)
			judge(key + " exit", GrowthBarrier.plan(key, look, n % 3 == 0, [gap] as Array[Vector2]), [gap] as Array[Vector2])
			# the arrangement a seed picks, as plan() draws it first
			var rng := RandomNumberGenerator.new()
			rng.seed = (key + ":growth").hash()
			names[rng.randi() % (GrowthBarrier.ARRANGEMENTS[look] as Array).size()] = true
		check(names.size() == 3, "%s: %d arrangements in 80 seeds" % [look, names.size()])
		# Barrier detail light: the same rules, no scrub and no brambles, fewer pieces.
		for n: int in range(40):
			var key: String = "l%d:%s" % [n, look]
			var full: Array[Dictionary] = GrowthBarrier.plan(key, look, false, [] as Array[Vector2])
			var light: Array[Dictionary] = GrowthBarrier.plan(key, look, false, [] as Array[Vector2], true)
			judge(key + " light", light, [] as Array[Vector2], true)
			check(not light.any(func(p: Dictionary) -> bool: return p["layer"] in ["scrub", "bramble"]), "%s light: no scrub or brambles" % key)
			check(light.size() < full.size(), "%s light: %d pieces against %d" % [key, light.size(), full.size()])
	var words: Dictionary = GrowthBarrier.words_of("A dense thorn thicket blocks the way.")
	check(bool(words["dense"]) and bool(words["thorny"]), "the words: dense and thorny")
	check(GrowthBarrier.look_of(true, {"thorny": false}) == "forest" and GrowthBarrier.look_of(false, {}) == "thicket", "the looks")
	if not failed:
		print("PASS: growth barrier: leaning, crossing, uneven, off the cell line, clear but at its exit")
	end_test(1 if failed else 0)
