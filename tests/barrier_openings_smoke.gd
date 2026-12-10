# tier: fast
extends "res://tests/test_support.gd"

# Openings in barriers (FEAT.91 package 18), the rule and the pieces, read off BarrierOpening for many seeds, no map:
#   rule      one opening for every barrier accent (RoomBorders.ACCENTS, a growth side), a way across water open, a door RoomDoors',
#             a hidden door of natural cover "hidden"; nothing where there is no barrier and no door;
#   cover     a hidden door of rock is "rocks" (a screen of the barrier's rocks), one of lichen or creepers a "curtain", bushes and
#             branches keep package 4's screen;
#   portal    a way into a space is its entrance's: "portal" whatever the barrier, the door or the water;
#   clear     the way is 2.6 to 3.2 wide (GrowthBarrier.EXIT_GAP), wider for a road; nothing but a step stands in it, and a step is low;
#   flanks    a gate's, a gateway's, a stile's and a cleft's posts and flanks stand taller than the run (FLANK_RISE);
#   closes    the run closes in to the flanks (run_gap() past the clear way by FLANK_ROOM), not ACCENT_GAP's hole, where the opening
#             builds; a door and a gap of growth keep their own;
#   off line  nothing stands on the cell line (OFF_LINE);
#   natural   a cleft and a ford are no mirror image: the cleft's two rocks differ and lean, the ford's stones wander;
#   arch      an archway the words stand on the side is the opening (nothing more built, the run closing in); in a barrier of growth
#             it is the green arch (the user, 2026-10-25, at 4590), nothing of it in the way under its head.
#
#   ./run.sh --headless --script tests/barrier_openings_smoke.gd

var failed: bool = false
const TOLERANCE: float = 0.01

func run() -> void:
	# the rule
	for accent: String in RoomBorders.ACCENTS:
		check(not EdgeRules.kind_of(accent, false, "").is_empty(), "the accent %s has an opening" % accent)
		check(EdgeRules.kind_of(accent, true, "") == "open", "a way from %s across water is open, no barrier across it" % accent)
		check(EdgeRules.kind_of(accent, true, "door") == "door", "a door through %s is RoomDoors'" % accent)
		check(EdgeRules.kind_of(accent, false, "hidden") == "hidden", "a hidden door of cover through %s is hidden" % accent)
	var expected: Dictionary = {"hedge": "gate", "fence": "gateway", "wall": "stile", "rocks": "cleft", "lip": "cleft", "cairns": "cleft",
		"trees": "gap", "growth": "gap", "reeds": "ford", "city_wall": "stile", "palisade": "gateway"}
	for accent: String in expected:
		check_eq(EdgeRules.kind_of(accent, false, ""), expected[accent], "the opening of %s" % accent)
	check(EdgeRules.kind_of("hedge", true, "hidden", true) == "portal" and BarrierOpening.run_gap("portal", "k", RoomBorders.ACCENT_GAP)
		== RoomBorders.ACCENT_GAP and BarrierOpening.plan("portal", "k", 1.9).is_empty(), "a way into a space is its entrance's")
	check(EdgeRules.kind_of("", false, "").is_empty() and EdgeRules.kind_of("", false, "door") == "door", "no barrier: nothing, a door")
	check(EdgeRules.crosses_water("FIELD", "WATER") and EdgeRules.crosses_water("SHALLOW", "SHALLOW")
		and not EdgeRules.crosses_water("FIELD", "FOREST") and not EdgeRules.crosses_water("WATER", "RAPIDS"), "water crossings")
	# the cover of a hidden door
	for case: Array in [["rock", "looserocks", "rocks"], ["rock", "rubble", "rocks"], ["growth", "lichen", "curtain"],
			["growth", "ivy", "curtain"], ["rock", "boulder", "rocks"], ["rock", "crevice", "rocks"], ["growth", "bushes", ""], ["growth", "branches", ""], ["ground", "burrow", ""]]:
		check_eq(EdgeRules.cover_of(case[0], case[1]), case[2], "the cover of a hidden %s door \"%s\"" % [case[0], case[1]])
	# the pieces
	for kind: String in BarrierOpening.BUILT:
		for n: int in range(60):
			var key: String = "o%d:%s" % [n, kind]
			var accent: String = {"gate": "hedge", "gateway": "fence", "stile": "wall", "cleft": "rocks", "ford": "reeds"}[kind]
			var run_tall: float = (RoomBorders.ACCENTS[accent]["tall"] as Vector2).y
			var road: float = 3.8 if n % 4 == 0 else 0.0
			var way: Vector2 = BarrierOpening.clear(key, road)
			check(way.y - way.x >= GrowthBarrier.EXIT_GAP.x - TOLERANCE and (road > 0.0 or way.y - way.x <= GrowthBarrier.EXIT_GAP.y + TOLERANCE),
				"%s: the way %.2f wide" % [key, way.y - way.x])
			if road > 0.0:
				check(way.y >= road * 0.5 + BarrierOpening.ROAD_MARGIN - TOLERANCE, "%s: the way takes the road" % key)
			check(BarrierOpening.run_gap(kind, key, RoomBorders.ACCENT_GAP, road) >= way.y + BarrierOpening.FLANK_ROOM - TOLERANCE
				and BarrierOpening.run_gap(kind, key, RoomBorders.ACCENT_GAP, road) < RoomBorders.ACCENT_GAP, "%s: the run closes in" % key)
			var plan: Array[Dictionary] = BarrierOpening.plan(kind, key, run_tall, road)
			check(not plan.is_empty(), "%s: pieces" % key)
			var flanks: Array[Dictionary] = []
			var steps: Array[float] = []
			for piece: Dictionary in plan:
				var along: float = piece["along"]
				var role: String = piece["role"]
				check(float(piece["in"]) >= BarrierOpening.OFF_LINE - TOLERANCE, "%s: %s on the cell line" % [key, role])
				if role == "step":
					check(along > way.x - TOLERANCE and along < way.y + TOLERANCE, "%s: a step off the way" % key)
					check(float(piece["tall"]) <= BarrierOpening.STEP_HIGH, "%s: a step %.2f high" % [key, float(piece["tall"])])
					steps.append(along)
				elif role == "leaf":
					check(absf(along) >= way.y - TOLERANCE, "%s: the gate hung in the way" % key)
				else:
					check(absf(along) >= way.y - TOLERANCE, "%s: %s at %.2f in the way %s" % [key, role, along, way])
				if role in ["flank", "post"]:
					check(float(piece["tall"]) >= run_tall + BarrierOpening.FLANK_RISE - TOLERANCE, "%s: a %s %.2f, no taller than the run" % [key, role, float(piece["tall"])])
					flanks.append(piece)
			if kind == "cleft":
				check(flanks.size() == 2, "%s: two rocks" % key)
				if flanks.size() == 2:
					check(absf(absf(float(flanks[0]["along"])) - absf(float(flanks[1]["along"]))) > 0.02
						or absf(float(flanks[0]["tall"]) - float(flanks[1]["tall"])) > 0.2, "%s: the cleft a mirror image" % key)
					for flank: Dictionary in flanks:
						check((flank["tilt"] as Vector2).length() > 0.05, "%s: a cleft's rock stands upright" % key)
						check(float(flank["along"]) * (flank["tilt"] as Vector2).x < 0.0, "%s: a cleft's rock leans away from the way, not in over it" % key)
			if kind == "ford":
				check(steps.size() >= 4, "%s: %d stepping stones" % [key, steps.size()])
				var wanders: bool = false
				for i: int in range(1, steps.size()):
					wanders = wanders or absf(steps[i] - steps[0]) > 0.05
				check(wanders, "%s: the stones on a line" % key)
	# the kinds built elsewhere keep their own gaps
	for kind: String in ["door", "gap", ""]:
		check_eq(BarrierOpening.run_gap(kind, "k", RoomBorders.ACCENT_GAP), RoomBorders.ACCENT_GAP, "the run's gap at a %s" % kind)
		check(BarrierOpening.plan(kind, "k", 1.9).is_empty(), "no pieces of %s here" % kind)
	check(BarrierOpening.run_gap("hidden", "k", RoomBorders.ACCENT_GAP) < RoomBorders.ACCENT_GAP, "the run closes on a hidden door's gap")
	# a doorway the words stand on the side (an archway) is the opening: nothing more built, the run closing in to it; a door or a
	# way into a space still wins, and with no barrier there is nothing to open
	check(EdgeRules.kind_of("hedge", false, "", false, true) == "arch" and EdgeRules.kind_of("rocks", true, "", false, true) == "arch"
		and EdgeRules.kind_of("hedge", false, "door", false, true) == "door" and EdgeRules.kind_of("hedge", false, "", true, true) == "portal"
		and EdgeRules.kind_of("", false, "", false, true).is_empty(), "an archway on the side is its opening")
	check(BarrierOpening.plan("arch", "k", 1.9).is_empty() and BarrierOpening.run_gap("arch", "k", RoomBorders.ACCENT_GAP) < RoomBorders.ACCENT_GAP,
		"an archway's side builds nothing more and closes in to it")
	# the archway of a barrier of growth is the bake's (arch kind growth); its model:
	var arch := RoomObjectView.new()
	arch.build("archway", "growth")
	var in_way: int = 0
	var top: float = 0.0
	for child: Node in arch.get_children():
		var piece := child as MeshInstance3D
		if piece == null:
			continue
		var bounds: AABB = piece.transform * piece.mesh.get_aabb()
		top = maxf(top, bounds.end.y)
		# nothing in the way under the head: the clear way's width, below the beam
		if bounds.position.x < ObjectBridges.GROWTH_ARCH_CLEAR - 0.1 and bounds.end.x > -ObjectBridges.GROWTH_ARCH_CLEAR + 0.1 \
				and bounds.position.y < ObjectBridges.GROWTH_ARCH_HEAD - 0.1:
			in_way += 1
	check(arch.get_child_count() == ObjectBridges.GROWTH_ARCH_MASSES.size() * ObjectBridges.GROWTH_ARCH_CLUMPS.size() + 3 and in_way == 0 and top > ObjectBridges.GROWTH_ARCH_HEAD + 0.5,
		"the green arch: its growth over the beam (%.2f high), nothing in the way under it (%d)" % [top, in_way])
	arch.free()
	if not failed:
		print("PASS: barrier openings: one rule, a clear way, taller flanks, the run closing in, natural ones uneven")
	end_test(1 if failed else 0)
