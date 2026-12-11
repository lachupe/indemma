# tier: fast
extends "res://tests/test_support.gd"

# FIX.795 step 5: a way down's opening, the rules every map satisfies (no map numbers).
#   - a way down whose plate cannot hold its own opening takes the small kind (1.1 x 0.95: a natural room's hole, a rough or built room's
#     trapdoor, WayRules.small_kind()), recorded
#     as `small_kind`, and its opening then fits the plate; a plate too small even for that keeps the way's own spot (never the plate's
#     middle) and says WayRules.NOWHERE, which bake_ways.gd names as a bake error;
#   - a way down's lid (WayShape.hatch(), the one owner, facts.json way.lid) lies over exactly the opening the throat is built on
#     (WayShape.hole()), for every kind, and the record's `opening` is that outline and WayShape.OPENING_MARGIN round it.
# Drawn on the map (the cover of a hidden way down until found, the leaf over the outline, the throat when opened): door_ways_down_smoke.

var failed: bool = false

func disc(radius: float) -> Dictionary:
	var rim: Array = []
	rim.resize(PlateRim.BEARINGS)
	rim.fill(radius)
	return PlateRim.plate_from({"rim": rim, "c": [0.0, 0.0]}, Vector2.ZERO)

func shut_lids_cover(anchor: Dictionary, kind: String) -> void:
	for finish: String in [WayShape.FINISH_NATURAL, WayShape.FINISH_ROUGH, WayShape.FINISHED]:
		for variant: int in range(WayMouth.SEEDS):
			for shell: bool in [false, true]:
				var end: Dictionary = anchor.duplicate()
				end[WayMouth.FINISH] = finish
				end[WayMouth.SEED] = variant
				if shell:
					end["shell_cut"] = true
				var place: Dictionary = WayMouth.cover(end, "down")
				var middle: Vector3 = place["center"]
				var lid_leaves: Array = [""] + RoomExits.LID_MADE.keys()
				for leaf: String in lid_leaves:
					var size: Vector3 = RoomExits.lid_size(leaf, place["size"])
					var shut := Rect2(Vector2(middle.x, middle.z) - Vector2(size.x, size.z) / 2.0, Vector2(size.x, size.z)).grow(0.001)
					var hole: Rect2 = WayShape.hole(end)
					var open: Array[Vector2] = [hole.position, hole.end, hole.grow(WayShape.OPENING_MARGIN).position, hole.grow(WayShape.OPENING_MARGIN).end]
					if WayMouth.round_opening(end) and not shell:
						for p: Vector2 in WayMouth.ring(hole, variant):
							open.append(p)
					var bare: int = 0
					for p: Vector2 in open:
						if not shut.has_point(p):
							bare += 1
					check(bare == 0, "A %s's shut lid '%s' (%s room, variant %d, shell %s) covers its whole opening: %d points bare" % [kind, leaf, finish, variant, shell, bare])

func run() -> void:
	var stairs: Dictionary = {"at": [0.4, 0.3], "facing": 0.0, "way": "stairs", "size": [1.8, 5.0]}
	var wide: Dictionary = WayRules.fit_on(disc(6.0), stairs)
	check(str(wide["way"]) == "stairs" and not wide.has("small_kind") and str(wide["plate_fit"]) in ["kept", "moved"],
		"A plate that holds the way's own opening keeps its kind: %s" % [wide])
	var small: Dictionary = WayRules.fit_on(disc(2.0), stairs)
	check(str(small["way"]) == WayRules.SMALL_KIND and str(small.get("small_kind", "")) == "stairs" and str(small["plate_fit"]) != WayRules.NOWHERE,
		"A plate too small for a flight's opening takes the small kind, recorded: %s" % [small])
	var at: Array = small["at"]
	check(PlateRim.opening_on(disc(2.0), WayRules.opening_outline(small, Vector2(float(at[0]), float(at[1])))),
		"and the small kind's opening fits the plate")
	# A natural room's small kind is a hole with the same small opening (no square frame, the user's "square form, unnatural").
	var natural: Dictionary = WayRules.fit_on(disc(2.0), stairs, WayRules.small_kind(WayShape.FINISH_NATURAL))
	var natural_cut: Rect2 = WayShape.hole(natural)
	check(str(natural["way"]) == "hole" and str(natural.get("small_kind", "")) == "stairs"
			and natural_cut.size.is_equal_approx(WayShape.hole({"way": WayRules.SMALL_KIND}).size),
		"A natural room's small kind is a hole with the trapdoor's small opening: %s, opening %s" % [natural, natural_cut])
	# A way with a door keeps a leaf: the trapdoor in any room, a natural one too (ways trial 2026-12-03, 7211 shut and open alike).
	for finish: String in [WayShape.FINISH_NATURAL, WayShape.FINISH_ROUGH, WayShape.FINISHED]:
		check(str(WayRules.small_kind(finish, true)["way"]) == WayRules.SMALL_KIND,
			"A way with a door takes the trapdoor (frame and leaf) in a %s room, never a leafless hole" % finish)
	check(str(WayRules.small_kind(WayShape.FINISH_ROUGH)["way"]) == WayRules.SMALL_KIND
			and str(WayRules.small_kind(WayShape.FINISHED)["way"]) == WayRules.SMALL_KIND, "A rough or built room's is the trapdoor")
	var none: Dictionary = WayRules.fit_on(disc(0.9), stairs)
	check(str(none["plate_fit"]) == WayRules.NOWHERE and not none.has("small_kind") and str(none["way"]) == "stairs",
		"A plate that holds no opening says so (a bake error): %s" % [none])
	check(Vector2(float(none["at"][0]), float(none["at"][1])).is_equal_approx(Vector2(0.4, 0.3)),
		"and the way keeps its own spot, never the plate's middle: %s" % [none["at"]])
	# FIX.731: a plate whose every radius reaches WayRules.small_plate_reach() (what the bake's planes stage grows a way down's core to)
	# holds either small kind, from a spot anywhere on it; a plate just short of it may not.
	var reach: float = WayRules.small_plate_reach()
	for finish: String in [WayShape.FINISH_NATURAL, WayShape.FINISHED]:
		var grown: Dictionary = WayRules.fit_on(disc(reach + 0.01), stairs, WayRules.small_kind(finish))
		check(str(grown["plate_fit"]) != WayRules.NOWHERE,
			"A plate of the small reach %.2f holds the %s room's small kind: %s" % [reach, finish, grown])
	var records := {"7": {"down": WayRecords.encode("down", none)}}
	check(load("res://bake/steps/bake_ways.gd").unfitted(records).size() == 1, "The bake names it")

	for kind: String in WayShape.KINDS:
		if kind in ["water", "ledge"]:
			continue
		for facing: float in [0.0, 90.0, 180.0]:
			var anchor: Dictionary = {"at": [1.0, -2.0], "facing": facing, "way": kind}
			var hole: Rect2 = WayShape.hole(anchor)
			var lid: Dictionary = WayShape.hatch(anchor, "down")
			var centre: Vector3 = lid["center"]
			var cut: Rect2 = hole.grow(WayShape.OPENING_MARGIN)
			check(Vector2(centre.x, centre.z).is_equal_approx(cut.get_center()) and (lid["size"] as Vector2).is_equal_approx(cut.size),
				"A %s's lid lies over exactly its opening and the one cut margin: lid %s %s, opening %s" % [kind, centre, lid["size"], cut])
			shut_lids_cover(anchor, kind)
			var row: Dictionary = WayRecords.encode("down", anchor)
			var turned: Rect2 = RoomSpots.hole_rect(anchor).grow(WayShape.OPENING_MARGIN)
			var off: Array = row["opening_off"]
			var here := Vector2(1.0, -2.0)
			check(absf(float(off[0]) + here.x - turned.position.x) < 0.02 and absf(float(off[2]) + here.x - turned.end.x) < 0.02
					and absf(float(off[1]) + here.y + turned.end.y) < 0.02 and absf(float(off[3]) + here.y + turned.position.y) < 0.02,
				"A %s facing %s: the record's opening is its outline and the one cut margin: %s against %s" % [kind, facing, off, turned])
	print("Way openings smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
