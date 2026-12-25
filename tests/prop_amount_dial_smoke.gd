# tier: fast
extends "res://tests/test_support.gd"

# FIX.873: a many or littered cover accent follows the same rule (PiecePlacer.place(), DistanceDial.size_at()).
# FIX.754: a scattered or littered prop changes with the dial (the user, 2026-11-26, at A Scorched Trail 17755: "the skulls and bones
# here do not seem to react on zooming in and out. Shouldn't they?"; the amount rule of FEAT.306, 2026-11-17: "when zooming in the
# amount should go up"). The rules, for every prop kind that scatters (its `scatter_max` over 1), without a map:
#   - a many or littered installation (PropAmounts.expand()) stands more pieces near (t 0) than far (t 1), at least one far: each
#     spare past its far count is owned by a dial rank (PropAmounts.DIAL_END, PiecePlacer.thinning());
#   - a counted one (a stated number, "one") and a few never change: no copy of theirs carries a rank;
#   - DialRanks.size_thinned() draws a thinning prop whole near and hides it far, and shows it again as the camera comes back.
#
#   ./run.sh --headless --script tests/prop_amount_dial_smoke.gd

var failed: bool = false

func run() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	if not DistanceDial.on(dial):
		skip("the distance dial is off")
		return
	var kinds: Dictionary = PropNames.kind_rows()
	var unowned: Array[String] = []
	var still: Array[String] = []
	var scattering: int = 0
	for kind: String in kinds:
		var spec: Dictionary = kinds[kind]
		if int(spec.get("scatter_max", 1)) <= 1 or (spec.has("arranged") and (spec["arranged"] is Dictionary or bool(spec["arranged"]))):
			continue
		scattering += 1
		for word: String in ["many", "littered"]:
			var copies: Array[Dictionary] = PropAmounts.expand([item(kind, word, 0)], "test-room", 1.0)
			var near: int = shown(dial, copies, 0.0)
			var far: int = shown(dial, copies, 1.0)
			if copies.size() > 1 and not (far >= 1 and far < near and near == copies.size()):
				unowned.append("%s %s: %d pieces, %d near, %d far" % [kind, word, copies.size(), near, far])
		for counted: Array in [["one", 0], ["many", 3], ["few", 0]]:
			for copy: Dictionary in PropAmounts.expand([item(kind, counted[0], counted[1])], "test-room", 1.0):
				if copy.has(PropAmounts.DIAL_END):
					still.append("%s %s n %d" % [kind, counted[0], counted[1]])
					break
	check(scattering > 0, "some kinds scatter: %d" % scattering)
	check(unowned.is_empty(), "every scattered or littered installation thins out far off, its spares owned by dial ranks: %d break it:\n  %s"
		% [unowned.size(), "\n  ".join(unowned)])
	check(still.is_empty(), "a counted or few installation never changes with the dial: %d break it: %s" % [still.size(), still])

	check_cover(dial)

	# DialRanks draws a thinning prop: whole near, hidden far, whole again near.
	var room := Node3D.new()
	root.add_child(room)
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * 0.7
	room.add_child(holder)
	DialRanks.thin(room, holder, 0.5)
	var t: Array[float] = [0.0]
	var t_of: Callable = func(_point: Vector3) -> float: return t[0]
	DialRanks.size_thinned(room, dial, t_of)
	check(holder.visible and holder.scale.is_equal_approx(Vector3.ONE * 0.7), "near, a thinning prop stands whole: %s" % holder.scale)
	t[0] = 1.0
	DialRanks.size_thinned(room, dial, t_of)
	check(not holder.visible, "far, it is gone")
	t[0] = 0.0
	DialRanks.size_thinned(room, dial, t_of)
	check(holder.visible and holder.scale.is_equal_approx(Vector3.ONE * 0.7), "near again, whole again: %s" % holder.scale)
	room.free()
	print("prop amount dial smoke: %d kinds scatter %s" % [scattering, "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

func check_cover(dial: Dictionary) -> void:
	var area: PiecePlacer.Area = PiecePlacer.area_of(Rect2(0, 0, 16, 16))
	var unowned: Array[String] = []
	var still: Array[String] = []
	for accent: String in CoverPlan.ACCENT_PIECES:
		if CoverCodecs.ACCENT_COUNTS.has(accent) or (CoverPlan.ACCENT_PIECES[accent] as Array).is_empty():
			continue
		var piece: String = CoverPlan.ACCENT_PIECES[accent][0]
		var row: Dictionary = CoverPlan.row_of(piece, 2.0, 1.0, dial)
		for word: String in [PiecePlacer.MANY, PiecePlacer.LITTERED]:
			var poses: Array = PiecePlacer.place(area, [], row, PiecePlacer.amount(word), 3)
			var near: int = drawn(dial, poses, 0.0)
			var far: int = drawn(dial, poses, 1.0)
			if not (far >= 1 and far < near and near == poses.size()):
				unowned.append("%s %s: %d pieces, %d near, %d far" % [piece, word, poses.size(), near, far])
		for word: String in [PiecePlacer.FEW, PiecePlacer.PATCHES, PiecePlacer.WHOLE]:
			if PiecePlacer.place(area, [], row, PiecePlacer.amount(word), 3).any(func(p: Array) -> bool: return float(p[3]) < 0.0):
				still.append("%s %s" % [piece, word])
	check(unowned.is_empty(), "every many or littered cover accent thins out far off: %d break it:\n  %s" % [unowned.size(), "\n  ".join(unowned)])
	check(still.is_empty(), "no other cover amount thins: %d break it: %s" % [still.size(), still])

## How many cover poses stand at dial value `t`, their custom data as CoverSettle.settle_row() packs it.
func drawn(dial: Dictionary, poses: Array, t: float) -> int:
	return poses.filter(func(p: Array) -> bool: return DistanceDial.size_at(dial, t, Color(float(p[3]), float(p[4]), float(p[5]), 0.0)) > 0.001).size()

func item(kind: String, word: String, n: int) -> Dictionary:
	return {"id": "%s-%s-%d" % [kind, word, n], "prop": kind, "origin": "read", "amount": word, "n": n}

## How many of `copies` stand at dial value `t` (DistanceDial.faded_at() over 0).
func shown(dial: Dictionary, copies: Array[Dictionary], t: float) -> int:
	var count: int = 0
	for copy: Dictionary in copies:
		if DistanceDial.faded_at(dial, t, float(copy.get(PropAmounts.DIAL_END, INF))) > 0.001:
			count += 1
	return count
