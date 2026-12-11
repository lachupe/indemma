# tier: fast
extends "res://tests/test_support.gd"

# The one placer's rank-and-class path (FEAT.306 step B; PiecePlacer): rules any numbers in data/render/distance_dial.json satisfy.
# - Ranks are stable for a seed: extra_ranks() with the same darts gives the same ranks, place() the same poses.
# - The far count is never below the near one: the pieces showing at a dial value t (their rank's start at most t) never fall as t
#   rises, for a room's extra ranks (extra_ranks(), its own pieces always there) and for place()'s ranks alike; the extra ranks'
#   starts rise with their slot and lie between the dial's starts; a class whose count_far is 1 gets none.
# - class_of(): ground pieces off, a feature's piece PIECE (never multiplied), a counted kind or a counted pose COUNTED, trees TREE, a
#   small rock STONE and a big one ROCK; tree_custom() is off where the dial is.
# - Counted (FEAT.319): a counted piece's count is the same at every dial value in every tier (no extra ranks; place()'s counted
#   amount all near ranks); its drawn size is 1 near and never under its floor (size_far), which holds more than any multiplying
#   class's; the cover's counted pieces are the same class with the same numbers. A crown hung from a counted trunk is drawn with
#   that trunk as one piece: at every t its middle stands where the trunk's base, scaled by the trunk's size, puts it.
# - Landmark (FEAT.328): a room's one striking thing among its props (PiecePlacer.landmark_of()) is one at every dial value in every
#   tier (never multiplied, no extra ranks), the tallest of the kinds the dial names that the words give as one; its drawn size
#   (DistanceDial.landmark_at()) is 1 near, never under its floor (size_far) and, past its ramp, never under its pixels on screen
#   (at most `most` times its size); drawn at it (DialRanks.size_landmark()) its meshes' lod_bias covers the scale, and it is
#   drawn as far as its room (PropDetail.keep()).
# That no other source names a standing piece's class or rank: tests/test_dial_class_forbid.py.
#
#   ./run.sh --headless --script tests/piece_placer_smoke.gd

func run() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	check_extra_ranks(dial)
	check_place(dial)
	check_classes(dial)
	check_counted(dial)
	check_landmark(dial)
	print("Piece placer smoke: %d checks" % checks_run)
	end_test(0)

## A room's extra ranks of `kind_class` for `own` pieces, darts from a draw seeded `seed`: [the starts that stood, rising].
func ranks_of(dial: Dictionary, kind_class: int, own: int, seed: int, tier: String = "") -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var crowd := PiecePlacer.Crowd.new()
	for i: int in range(own):
		crowd.add(Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-7.0, 7.0)), 0.4)
	var stood: Array = []
	var dart: Callable = func(_slot: int, _attempt: int, _start: float) -> Array:
		return ["bush", Vector3(rng.randf_range(-7.0, 7.0), 0.0, rng.randf_range(-7.0, 7.0)), 0.4]
	var take: Callable = func(d: Array, start: float, _foot: float) -> int:
		stood.append([d[1], start])
		return PiecePlacer.TAKEN
	var n: int = PiecePlacer.extra_ranks(dial, kind_class, own, tier, crowd, dart, take)
	check_eq(n, stood.size(), "extra_ranks() counts what its take let stand")
	return stood

func check_extra_ranks(dial: Dictionary) -> void:
	var span: Vector2 = DistanceDial.starts(dial)
	for kind_class: int in [DistanceDial.TREE, DistanceDial.UNDERGROWTH, DistanceDial.STONE, DistanceDial.ROCK, DistanceDial.PIECE]:
		for own: int in [0, 1, 7, 30]:
			var a: Array = ranks_of(dial, kind_class, own, 11 + own)
			check(a == ranks_of(dial, kind_class, own, 11 + own), "the ranks are the same for the same seed (%s, %d own)" % [DistanceDial.NAMES[kind_class], own])
			check(a.size() <= PiecePlacer.wanted(dial, kind_class, own), "no more ranks than asked")
			if DistanceDial.count_far(dial, kind_class) <= 1.0:
				check(a.is_empty(), "a class never multiplied gets no extra ranks (%s)" % DistanceDial.NAMES[kind_class])
			var last: float = -1.0
			for r: Array in a:
				var start: float = r[1]
				check(start >= last and start >= span.x - 1e-6 and start <= span.y + 1e-6,
					"an extra rank's start rises with its slot, between the dial's starts")
				last = start
			# the count showing at t: the own pieces and every rank started by then
			var shown: int = -1
			for step: int in range(0, 11):
				var t: float = float(step) / 10.0
				var now: int = own + a.filter(func(r: Array) -> bool: return float(r[1]) <= t).size()
				check(now >= shown, "the far count never falls below the near one (%s at t %.1f)" % [DistanceDial.NAMES[kind_class], t])
				shown = now
		var unbudgeted: Dictionary = dial.duplicate()
		unbudgeted.erase("budget")
		for tier: String in (dial.get("budget", {}) as Dictionary).keys():
			if tier == "about":
				continue
			check(PiecePlacer.wanted(dial, kind_class, 30, tier) <= PiecePlacer.wanted(unbudgeted, kind_class, 30), "a tier's budget never raises the ranks (%s)" % tier)
	check(PiecePlacer.wanted(DistanceDial.with("on", false), DistanceDial.TREE, 30) == 0, "the dial off: no extra ranks")
	# a take that drops gives the slot up, one that asks again tries the slot's next dart, at most tries() of them
	var tried: Array = [0]
	var dart: Callable = func(_slot: int, _attempt: int, _start: float) -> Array:
		tried[0] += 1
		return ["bush", Vector3(float(tried[0]) * 50.0, 0.0, 0.0), 0.1]
	var again: Callable = func(_d: Array, _start: float, _foot: float) -> int: return PiecePlacer.AGAIN
	var want: int = PiecePlacer.wanted(dial, DistanceDial.TREE, 5)
	check_eq(PiecePlacer.extra_ranks(dial, DistanceDial.TREE, 5, "", PiecePlacer.Crowd.new(), dart, again), 0, "AGAIN on every dart: none stands")
	check_eq(tried[0], want * PiecePlacer.tries(dial), "AGAIN tries each slot's every dart")
	tried[0] = 0
	var drop: Callable = func(_d: Array, _start: float, _foot: float) -> int: return PiecePlacer.DROP
	PiecePlacer.extra_ranks(dial, DistanceDial.TREE, 5, "", PiecePlacer.Crowd.new(), dart, drop)
	check_eq(tried[0], want, "DROP gives a slot up after its first dart")

func check_place(dial: Dictionary) -> void:
	var area: PiecePlacer.Area = PiecePlacer.area_of(Rect2(0, 0, 16, 16))
	for kind: String in ["blades", "stump"]:
		var row: Dictionary = CoverPlan.row_of(kind, 1.0, 1.0, dial)
		for amount: String in [PiecePlacer.WHOLE, PiecePlacer.FEW, PiecePlacer.MANY, PiecePlacer.LITTERED]:
			var how: Dictionary = PiecePlacer.amount(amount)
			var poses: Array = PiecePlacer.place(area, [], row, how, 5)
			check(poses == PiecePlacer.place(area, [], row, how, 5), "place() gives the same ranks for the same seed (%s, %s)" % [kind, amount])
			var near: int = poses.filter(func(p: Array) -> bool: return float(p[3]) == 0.0).size()
			var shown: int = near
			for step: int in range(1, 11):
				var t: float = float(step) / 10.0
				var now: int = poses.filter(func(p: Array) -> bool: return float(p[3]) <= t).size()
				check(now >= shown, "place(): the far count never falls below the near one (%s, %s, t %.1f)" % [kind, amount, t])
				shown = now
	# One amount scale (FEAT.306 step 2b): littered stands far more than many near, many more than whole; counted is exactly n at
	# every tier's share and every t (start 0, never multiplied), whatever the kind's own class.
	var near_of := func(amount: String) -> int:
		return PiecePlacer.place(area, [], CoverPlan.row_of("blades", 1.0, 1.0, dial), PiecePlacer.amount(amount), 5).filter(
			func(p: Array) -> bool: return float(p[3]) == 0.0).size()
	check(near_of.call(PiecePlacer.LITTERED) > near_of.call(PiecePlacer.MANY) and near_of.call(PiecePlacer.MANY) > near_of.call(PiecePlacer.WHOLE),
		"place(): littered stands more than many near, many more than whole")
	for share: float in [0.3, 0.6, 1.0]:
		for kind: String in ["blades", "stump"]:
			for n: int in [1, 3, 6]:
				var counted: Array = PiecePlacer.place(area, [], CoverPlan.row_of(kind, 1.0, share, dial), PiecePlacer.amount(PiecePlacer.COUNTED, n), 7)
				check(counted.size() == n and counted.all(func(p: Array) -> bool: return float(p[3]) == 0.0),
					"place(): counted %d of %s stands exactly %d at share %.1f, near and far alike: %d" % [n, kind, n, share, counted.size()])

func check_classes(dial: Dictionary) -> void:
	var one := Transform3D.IDENTITY
	for ground: String in TerrainDressing.GROUND_PIECES:
		check_eq(PiecePlacer.class_of(dial, ground, one, false), DistanceDial.OFF, "a ground piece (%s) is off the dial" % ground)
	for counted: Variant in dial.get("counted_kinds", []):
		check_eq(PiecePlacer.class_of(dial, str(counted), one, false), DistanceDial.COUNTED, "a counted kind (%s) is counted" % counted)
	check_eq(PiecePlacer.class_of(dial, "bush", one, true), DistanceDial.PIECE, "a feature's piece is a piece")
	check_eq(PiecePlacer.class_of(dial, "tree_oak", one, false), DistanceDial.TREE, "a tree is a tree")
	var stone_most: float = float(dial.get("stone_most", 0.5))
	var tiny: float = stone_most * 0.5 / PiecePlacer.footprint("rock_small", 1.0)
	var huge: float = stone_most * 2.0 / PiecePlacer.footprint("rock_small", 1.0)
	check_eq(PiecePlacer.class_of(dial, "rock_small", one.scaled(Vector3.ONE * tiny), false), DistanceDial.STONE, "a small rock is a stone")
	check_eq(PiecePlacer.class_of(dial, "rock_small", one.scaled(Vector3.ONE * huge), false), DistanceDial.ROCK, "a big rock is a rock")
	check(PiecePlacer.tree_custom(DistanceDial.with("on", false), 0.3).g < 0.5, "the dial off: a wood's tree is off")
	check(absf(PiecePlacer.tree_custom(dial, 0.0).g - DistanceDial.TREE) < 0.5 or not DistanceDial.on(dial), "a wood's tree is class tree")

func check_counted(dial: Dictionary) -> void:
	if not DistanceDial.on(dial):
		return
	var trunk := Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(1.3, 2.1, 1.3)), Vector3(6.4, 0.3, -1.0))
	check_eq(PiecePlacer.class_of(dial, "tree_oak", trunk, false, [trunk]), DistanceDial.COUNTED, "a counted pose of a tree is counted")
	check_eq(PiecePlacer.class_of(dial, "tree_oak", trunk, false, [Transform3D.IDENTITY]), DistanceDial.TREE, "another tree is a tree")
	check(not PiecePlacer.multiplies(dial, DistanceDial.COUNTED), "counted is never multiplied")
	for tier: String in ["", "near", "normal", "far"]:
		check_eq(PiecePlacer.wanted(dial, DistanceDial.COUNTED, 12, tier), 0, "counted takes no extra ranks (tier '%s')" % tier)
	var floor_: float = DistanceDial.size_far(dial, DistanceDial.COUNTED)
	var own: Color = PiecePlacer.row_custom(dial, PiecePlacer.own_class(dial, "tree_oak", trunk, [], [trunk]), 0.0)
	check(absf(own.g - DistanceDial.COUNTED) < 0.5 and own.r == 0.0, "a counted piece is a near rank of class counted")
	check_eq(DistanceDial.size_at(dial, 0.0, own), 1.0, "near, a counted piece is its own size")
	for step: int in range(0, 11):
		var t: float = float(step) / 10.0
		check(DistanceDial.size_at(dial, t, own) >= floor_ - 1e-6, "a counted piece is never drawn under its floor (t %.1f)" % t)
	for kind_class: int in DistanceDial.NAMES:
		if PiecePlacer.multiplies(dial, kind_class):
			check(floor_ > DistanceDial.size_far(dial, kind_class), "counted holds more of its size far off than %s" % DistanceDial.NAMES[kind_class])
	check_eq(int(PiecePlacer.CODES[PiecePlacer.COUNT]), DistanceDial.COUNTED, "the cover's counted pieces are class counted")
	var cover: Dictionary = PiecePlacer.cover_classes(dial.get("cover", {}), dial)
	check_eq(float((cover.get(PiecePlacer.COUNT, {}) as Dictionary).get("size_far", -1.0)), floor_, "the cover's counted pieces take the counted floor")
	# A crown hung 4 in and 10 up from the counted trunk: one piece with it about the trunk's base, at every t.
	var foot: Vector3 = trunk.origin
	var crown := Transform3D(Basis(Vector3.UP, 2.2).scaled(Vector3(3.2, 1.3, 2.9)), foot + Vector3(-4.0, 10.0, 0.6))
	var data: Color = WoodCrowns.custom_of(dial, crown, foot, true)
	check(absf(data.g - DistanceDial.COUNTED) < 0.5, "a counted trunk's crown is counted")
	var pivot: Vector3 = crown * DistanceDial.pivot_of(data)
	check(pivot.distance_to(foot) < 0.1, "a crown's pivot is its trunk's foot (%s, %s)" % [pivot, foot])
	for step: int in range(0, 11):
		var t: float = float(step) / 10.0
		var size: float = DistanceDial.size_at(dial, t, own)
		var middle: Vector3 = crown * DistanceDial.drawn_at(dial, t, data, Vector3.ZERO)
		var wanted_at: Vector3 = foot + (crown.origin - foot) * size
		check(middle.distance_to(wanted_at) < 0.1, "a counted trunk's crown stays on it at t %.1f (%s, %s)" % [t, middle, wanted_at])
	# A crown with no trunk of its own (a wood's roof) comes straight down, as before.
	var roof: Color = WoodCrowns.custom_of(dial, crown, Vector3(crown.origin.x, 0.0, crown.origin.z), false)
	check(roof.r == 0.0 and absf(roof.g - DistanceDial.TREE) < 0.5, "a roof's crown is a tree with no pivot across")

## A prop's holder as MapProps.build() leaves it: one box `tall` high.
func prop_of(tall: float) -> Node3D:
	var holder := Node3D.new()
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	(box.mesh as BoxMesh).size = Vector3(1.0, tall, 1.0)
	holder.add_child(box)
	return holder

func check_landmark(dial: Dictionary) -> void:
	if not DistanceDial.on(dial):
		return
	check(not PiecePlacer.multiplies(dial, DistanceDial.LANDMARK), "a landmark is never multiplied")
	for tier: String in ["", "near", "normal", "far"]:
		check_eq(PiecePlacer.wanted(dial, DistanceDial.LANDMARK, 12, tier), 0, "a landmark takes no extra ranks (tier '%s')" % tier)
	# The choice rule on a made-up kind list (which kinds are landmarks is data: the user, 2026-11-20, wells only)
	var rule := dial.duplicate()
	rule["landmark_kinds"] = ["standing_stone", "cairn", "statue", "boulder", "well"]
	var statue: Node3D = prop_of(2.6)
	var stood: Array = [[prop_of(2.0), {"prop": "standing_stone", "amount": "one"}], [statue, {"prop": "statue@north"}],
		[prop_of(3.0), {"prop": "boulder", "amount": "few"}], [prop_of(4.0), {"prop": "cairn", "amount_copy": 1}],
		[prop_of(5.0), {"prop": "barrel"}], [prop_of(6.0), {"prop": "cairn", "origin": "seeded"}], [prop_of(7.0), {"prop": "well", "n": 2}]]
	check(PiecePlacer.landmark_of(rule, stood) == statue, "the landmark is the tallest of the landmark kinds given as one")
	check(PiecePlacer.landmark_of(rule, stood.slice(2)) == null, "no landmark where the words give none as one")
	check(PiecePlacer.landmark_of(DistanceDial.with("on", false), stood) == null, "no landmark with the dial off")
	var floor_: float = DistanceDial.size_far(dial, DistanceDial.LANDMARK)
	var numbers: Dictionary = DistanceDial.class_numbers(dial, DistanceDial.LANDMARK)
	var pixels: float = float(numbers.get("pixels", 0.0))
	var most: float = maxf(float(numbers.get("most", 1.0)), 1.0)
	var ramp: float = float(numbers.get("ramp", 1.0))
	check(pixels > 0.0, "a landmark has a floor on screen")
	for seen: float in [0.5, 4.0, 12.0, 30.0, 120.0, 900.0]:
		check_eq(DistanceDial.landmark_at(dial, 0.0, seen), 1.0, "near, a landmark is its own size (%.1f px)" % seen)
		for step: int in range(0, 11):
			var t: float = float(step) / 10.0
			var size: float = DistanceDial.landmark_at(dial, t, seen)
			check(size >= floor_ - 1e-6 and size <= most + 1e-6, "a landmark is drawn between its floor and its most (t %.1f, %.1f px)" % [t, seen])
			if t >= ramp:
				check(size * seen >= minf(pixels, seen * most) - 1e-3, "a landmark is never under its pixels on screen (t %.1f, %.1f px)" % [t, seen])
	# Drawn at a size: its scale that size of its own, its meshes' detail for it; drawn as far as its room.
	var room := Node3D.new()
	var mesh := statue.get_child(0) as MeshInstance3D
	mesh.visibility_range_end = 70.0
	room.add_child(statue)
	statue.scale = Vector3.ONE * 1.2
	DialRanks.mark_landmark(room, statue)
	check_eq(mesh.visibility_range_end, 0.0, "a landmark is drawn as far as its room")
	for factor: float in [3.0, 0.8, 1.0]:
		DialRanks.size_landmark(room, factor)
		check(statue.scale.is_equal_approx(Vector3.ONE * 1.2 * factor), "a landmark is drawn at its size (%.1f)" % factor)
		check(mesh.lod_bias >= factor - 1e-6 and mesh.lod_bias >= 1.0, "a landmark's lod_bias covers its scale (%.1f)" % factor)
	room.free()
	for pair: Array in stood:
		if pair[0] != statue:
			(pair[0] as Node3D).free()
