# tier: fast
extends "res://tests/test_support.gd"

# The arched deck of a bridge whose banks cannot rise, and a natural bridge of rock (BridgeArch, BridgeAbutment; the user,
# 2026-10-07 and MAPEDIT.26). Their geometry only: the profile is 0 and level at both ends and 1 and level at the middle,
# with no step; a plank bridge and a stone one bent by it keep their pieces and materials, stand at their own height at
# both ends and the rise higher at the middle, with every long piece curved; the record a view carries gives the walk
# the same height; the natural bridge is turf over rock with legs that wander off the cell's line.
#
# This was the second half of deck_level_smoke.gd, whose first half checked the layout's own settle_surface() on made-up
# land (the deck at its banks, the river's trough, the bridge cleared of it): since the height field's step 2b the bake
# does that (tools/world_bake.py settle_surface(), tests/test_bake_rules.py's check_settle), and the layout reads its floors from
# GroundHeight. Where a bridge arches is the bake's `fixed` floor against its river's (heights.json `fixed` arch, GroundHeight.deck_arch()).
#
#   ./run.sh --headless --script tests/bridge_arch_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	arch_checks()
	natural_checks()
	print("Bridge arch smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## A natural bridge of rock (MAPEDIT.26, A Natural Bridge over a Fissure, 17898: "Natural rock arch twenty feet wide, grass
## and flowers on top"; it was drawn as the stone bridge's paved slab with a parapet over flat walls on the cell's lines):
## the prop is turf over rock, no box of paving or parapet, its top at the floor, thin at the crown and deeper at its
## ends (an arch), as wide as the deck at least and wandering, a closed solid whose ends run on into the banks under their ground; the legs under it (BridgeAbutment.add_leg()) stand
## off the cell's line, wandering, and lean in as they rise.
func natural_checks() -> void:
	var deck := RoomObjectView.new()
	root.add_child(deck)
	deck.build("bridge", "natural")
	var boxes: int = 0
	var shaded: int = 0
	var points := PackedVector3Array()
	for found: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		if piece.mesh is BoxMesh:
			boxes += 1
		var material := piece.material_override as ShaderMaterial
		if material != null and material.shader == Palette.SHADER:
			shaded += 1
		if piece.mesh is ArrayMesh:
			for surface: int in range(piece.mesh.get_surface_count()):
				points.append_array(piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	check(boxes == 0 and shaded == 2 and not points.is_empty(),
		"A natural bridge is one mass of turf and rock, no paving or parapet: %d boxes, %d palette pieces" % [boxes, shaded])
	var top: float = -INF
	var crown: float = INF
	var haunch: float = INF
	var waist := Vector2(INF, -INF)
	for point: Vector3 in points:
		top = maxf(top, point.y)
		if absf(point.x) < 1.0:
			crown = minf(crown, point.y)
			waist = Vector2(minf(waist.x, absf(point.z)), maxf(waist.y, absf(point.z)))
		if absf(point.x) > ObjectBridges.DECK_LENGTH / 2.0 - 1.0 and absf(point.x) < ObjectBridges.DECK_LENGTH / 2.0:
			haunch = minf(haunch, point.y)
	check(top < 0.1 and top > -0.1, "Its turf is the floor's level: top %.2f" % top)
	# D4 (the user, 2026-10-17): a rough slab of rock, thicker in the middle than between, its ends flaring down into the banks' rock.
	check(crown < -1.4 and crown > -3.4 and haunch < crown - 0.8, "A slab: %.2f deep at the crown, %.2f at its ends" % [crown, haunch])
	var widths := PackedFloat32Array()
	for x: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		var reach: float = 0.0
		for point: Vector3 in points:
			if absf(point.x - x) < 0.3 and point.y > -0.3:
				reach = maxf(reach, point.z)
		widths.append(reach)
	var narrowest: float = INF
	var widest: float = 0.0
	for width: float in widths:
		narrowest = minf(narrowest, width)
		widest = maxf(widest, width)
	# The user at A Sloping Bridge (8088): "The bridge is not 'full'. You can see through". It was narrower than the deck at its
	# waist; it is as wide as the deck at least, its sides wandering outside the deck's edge.
	check(narrowest >= ObjectBridges.DECK_WIDTH / 2.0 and widest - narrowest > 0.3,
		"Its top is as wide as the deck at least, and its sides wander: %s" % widths)
	# A closed solid: every edge of its triangles, turf and rock together, is the edge of exactly two of them.
	var edges: Dictionary = {}
	for k: int in range(0, points.size() - 2, 3):
		for e: int in range(3):
			var a: Vector3 = points[k + e].snappedf(0.001)
			var b: Vector3 = points[k + (e + 1) % 3].snappedf(0.001)
			if a == b:
				continue
			var key: String = str([a, b]) if str(a) < str(b) else str([b, a])
			edges[key] = int(edges.get(key, 0)) + 1
	var open: int = 0
	for key: String in edges:
		if int(edges[key]) != 2:
			open += 1
	check(not edges.is_empty() and open == 0, "and it is closed all round, nothing to see through: %d of %d edges open" % [open, edges.size()])
	# Its ends run on past the deck's into the banks, sunk under the deck's level there.
	var end_x: float = 0.0
	var end_top: float = -INF
	for point: Vector3 in points:
		end_x = maxf(end_x, absf(point.x))
	for point: Vector3 in points:
		if absf(point.x) > end_x - 0.01:
			end_top = maxf(end_top, point.y)
	check(end_x > ObjectBridges.DECK_LENGTH / 2.0 + 1.0 and end_top < -0.3,
		"Its ends run %.2f past the deck's into the banks, their top %.2f under its level" % [end_x - ObjectBridges.DECK_LENGTH / 2.0, end_top])
	deck.free()
	# The legs: against the north side (1), from 6 under the deck up to 0.4 under it.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops := PackedFloat32Array()
	for k: int in range(29):
		tops.append(-BridgeAbutment.UNDER_DECK)
	BridgeAbutment.add_leg(tool, 1, tops, -6.0)
	var legs: PackedVector3Array = tool.commit().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var edge: float = -Grid.SIZE * 0.5
	var foot := Vector2(INF, -INF)
	var high := Vector2(INF, -INF)
	var on_line: int = 0
	var middle: int = 0
	for point: Vector3 in legs:
		var inward: float = point.z - edge
		# The middle 60 per cent of the leg's reach (3.5 of 5.7 at the old deck's 12; FEAT.124 narrowed it).
		if absf(point.x) < BridgeAbutment.REACH * 0.6:
			middle += 1
			if inward < 0.3:
				on_line += 1
			if point.y < -5.9:
				foot = Vector2(minf(foot.x, inward), maxf(foot.y, inward))
			elif point.y > -1.0 and inward > 0.01:
				high = Vector2(minf(high.x, inward), maxf(high.y, inward))
	check(on_line * 5 < middle, "The legs stand off the cell's line: %d of %d points within 0.3 of it" % [on_line, middle])
	check(foot.y - foot.x > 0.5 and foot.x > 0.3, "Their foot wanders over the floor, off the line: %.2f to %.2f in" % [foot.x, foot.y])
	check(high.y > foot.y, "and they lean in as they rise, under the haunch: %.2f in at the top, %.2f at the foot" % [high.y, foot.y])

## The arched deck (BridgeArch): the profile, the bent prop and the walked record.
func arch_checks() -> void:
	check(is_zero_approx(GroundHeight.deck_profile(0.0)) and is_zero_approx(GroundHeight.deck_profile(1.0)) and is_equal_approx(GroundHeight.deck_profile(0.5), 1.0)
		and is_zero_approx(GroundHeight.deck_profile(-0.2)) and is_zero_approx(GroundHeight.deck_profile(1.3)),
		"The arch is 0 at its ends and past them and 1 at its middle")
	check(absf(BridgeArch.slope(0.0)) < 0.001 and absf(BridgeArch.slope(1.0)) < 0.001 and absf(BridgeArch.slope(0.5)) < 0.001,
		"level at both ends (no kink where the road meets it) and at the crown")
	var steepest: float = 0.0
	var previous: float = 0.0
	var rising: bool = true
	for n: int in range(1, 201):
		var t: float = float(n) / 200.0
		var here: float = GroundHeight.deck_profile(t)
		steepest = maxf(steepest, absf(here - previous) * 200.0)
		rising = rising and ((here >= previous - 0.000001) if t <= 0.5 else (here <= previous + 0.000001))
		check(absf((here - previous) * 200.0 - BridgeArch.slope(t - 0.0025)) < 0.01 or n % 20 != 0, "slope() is the profile's slope at %.2f" % t)
		previous = here
	check(rising and steepest <= PI + 0.01, "It rises to the middle and falls from it with no step: steepest %.3f of the rise per length" % steepest)
	const RISE: float = 3.5
	var length: float = ObjectBridges.DECK_LENGTH
	for look: String in ["", "stone", "rope", "covered"]:
		var level := RoomObjectView.new()
		root.add_child(level)
		level.build("bridge", look)
		var bent := RoomObjectView.new()
		root.add_child(bent)
		bent.build("bridge", look)
		BridgeArch.bend(bent, RISE)
		var before: Array[Node] = level.find_children("*", "MeshInstance3D", true, false)
		var after: Array[Node] = bent.find_children("*", "MeshInstance3D", true, false)
		check(before.size() == after.size() and not after.is_empty(), "A bent '%s' bridge keeps its %d pieces: %d" % [look, before.size(), after.size()])
		var worst: float = 0.0
		var straight: float = 0.0
		var materials: bool = true
		var ends := Vector2(-INF, -INF)
		var crown: float = -INF
		var flat_top: float = -INF
		for k: int in range(mini(before.size(), after.size())):
			var was := before[k] as MeshInstance3D
			var now := after[k] as MeshInstance3D
			materials = materials and now.material_override == was.material_override and now.transform.is_equal_approx(was.transform)
			var frame: Transform3D = BridgeArch.within(now, bent)
			var roofed: bool = now.get_parent().name == ObjectBridges.COVER_NODE
			# What is walked on reaches across the deck: a plank, a slab. Not a rail, a post or a beam along it.
			var reach: AABB = BridgeArch.within(was, level) * was.mesh.get_aabb()
			var floor_piece: bool = not roofed and reach.size.z >= ObjectBridges.DECK_WIDTH * 0.8 and reach.end.y <= 0.01
			for surface: int in range(now.mesh.get_surface_count()):
				var vertices: PackedVector3Array = now.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				var low_x: float = INF
				var high_x: float = -INF
				for vertex: Vector3 in vertices:
					var at: Vector3 = frame * vertex
					low_x = minf(low_x, at.x)
					high_x = maxf(high_x, at.x)
					if floor_piece and absf(at.x) > length * 0.5 - 0.3:
						if at.x < 0.0: ends.x = maxf(ends.x, at.y)
						else: ends.y = maxf(ends.y, at.y)
					if floor_piece and absf(at.x) < 0.3:
						crown = maxf(crown, at.y)
				# Every vertex of the piece is one of the level piece's, lifted by the arch there (the cut pieces have more
				# vertices than the level ones: each is held against the box it was, by its height within it).
				var box: AABB = (BridgeArch.within(was, level) * was.mesh.get_aabb())
				for vertex: Vector3 in vertices:
					var at: Vector3 = frame * vertex
					var lifted: float = at.y - RISE * GroundHeight.deck_profile(at.x / length + 0.5)
					worst = maxf(worst, maxf(box.position.y - lifted, lifted - box.end.y))
				# A long piece curves: no stretch of it along the deck longer than a segment stays straight.
				if high_x - low_x > 1.0:
					var xs: Array[float] = []
					for vertex: Vector3 in vertices:
						xs.append(snappedf((frame * vertex).x, 0.001))
					xs.sort()
					for i: int in range(1, xs.size()):
						straight = maxf(straight, xs[i] - xs[i - 1])
			if floor_piece:
				flat_top = maxf(flat_top, reach.end.y)
		check(materials, "its pieces keep their places and materials ('%s')" % look)
		check(worst < 0.002, "every vertex is its level piece's, lifted by the arch there ('%s'): %.4f off" % [look, worst])
		check(straight <= BridgeArch.SEGMENT + 0.001, "its long pieces are cut to curve ('%s'): %.2f straight at the most" % [look, straight])
		check(absf(crown - flat_top - RISE) < 0.02, "the middle stands the rise higher ('%s'): %.2f over the level deck's %.2f" % [look, crown, flat_top])
		check(absf(ends.x - flat_top) < 0.05 and absf(ends.y - flat_top) < 0.05, "and the ends where they were ('%s'): %s against %.2f" % [look, ends, flat_top])
		level.free()
		bent.free()
	# The walked record: the rise at the middle, nothing at and past the ends, the same across the deck, and turned
	# with a deck that runs north to south.
	var record: Dictionary = {"rise": RISE, "origin": Vector3.ZERO, "along": Vector3.RIGHT, "length": length}
	var deck := Node3D.new()
	root.add_child(deck)
	deck.set_meta(GroundHeight.DECK_ARCH, record)
	check(is_equal_approx(GroundHeight.deck_lift(deck, Vector3.ZERO), RISE) and is_zero_approx(GroundHeight.deck_lift(deck, Vector3(8.0, 0.0, 0.0)))
		and is_zero_approx(GroundHeight.deck_lift(deck, Vector3(-9.0, 0.0, 3.0))) and is_equal_approx(GroundHeight.deck_lift(deck, Vector3(0.0, 2.0, 5.0)), RISE)
		and is_equal_approx(GroundHeight.deck_lift(deck, Vector3(4.0, 0.0, 0.0)), RISE * 0.5),
		"The walked height is the arch's: %.2f at the middle, %.2f a quarter along" % [GroundHeight.deck_lift(deck, Vector3.ZERO), GroundHeight.deck_lift(deck, Vector3(4.0, 0.0, 0.0))])
	record["along"] = Vector3.BACK
	check(is_equal_approx(GroundHeight.deck_lift(deck, Vector3(4.0, 0.0, 0.0)), RISE) and is_equal_approx(GroundHeight.deck_lift(deck, Vector3(0.0, 0.0, -4.0)), RISE * 0.5),
		"and along a deck that runs the other way")
	deck.free()
	# On a view: found by deck_lift() at the world's point.
	var view := MapRoomView.new()
	root.add_child(view)
	view.position = Vector3(100.0, 7.0, -40.0)
	view.set_meta(GroundHeight.DECK_ARCH, {"rise": RISE, "origin": Vector3.ZERO, "along": Vector3.RIGHT, "length": length})
	check(is_equal_approx(GroundHeight.deck_lift(view, Vector3(100.0, 9.0, -38.0)), RISE) and is_zero_approx(GroundHeight.deck_lift(view, Vector3(108.5, 7.0, -40.0)))
		and is_zero_approx(GroundHeight.deck_lift(root.get_child(0) as Node3D, Vector3.ZERO) if root.get_child(0) is Node3D else 0.0),
		"A view with the record lifts the deck over it; one without lifts nothing")
	view.free()
