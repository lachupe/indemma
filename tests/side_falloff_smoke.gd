# tier: fast
extends "res://tests/test_support.gd"

# The neighbour's effect at a side (FEAT.306 step A and step 5's pairs; SideFalloff, the GDScript port of the land shader's
# cover_edge_pull()), on a made-up cover map of a wood with one soft side beside an open cell: the pull is 1 on the line from either side
# (continuous across it), falls monotonically and is 0 beyond the widest band (the edge kind's band, EDGE_TABLE column 0, with its grain) in
# the wood and beyond EDGE_OUT in the open ground; a piece stands by keep(), on the line a share 1 - the kind's thin (trees or undergrowth),
# all of them where there is no pull. pairs(): the across cell's edge kind (open, road, brush, water) sets the band, ground and accent. Its
# numbers are CoverCodecs', the values tools/gen_cover_codecs.py writes from the bake's, so the shader and this share them.
#
#   ./run.sh --headless --script tests/side_falloff_smoke.gd

func run() -> void:
	# soft toward the east (EDGE order west, north, east, south: bit 2)
	var wood := PackedByteArray([CoverCodecs.BASE_KINDS.find("grass") | (4 << CoverCodecs.EDGE_SHIFT), 0, 255, 0])
	var open := PackedByteArray([CoverCodecs.BASE_KINDS.find("grass"), 0, 255, 0])
	# the wood in cell (5, 5), the open ground east of it
	var base := func(c: Vector2i) -> PackedByteArray:
		return wood if c == Vector2i(5, 5) else (open if c == Vector2i(6, 5) else PackedByteArray([0, 0, 0, 0]))
	var widest: float = float(SideFalloff.row(CoverCodecs.EDGE_OPEN)[0]) * (1.0 + CoverCodecs.EDGE_GRAIN_AMP)
	var y: float = 5.5
	var line: float = 6.0
	var eps: float = 0.0005
	for pa: Vector2 in [Vector2(3.0, 4.0), Vector2(40.0, -9.0), Vector2(-17.0, 22.0)]:
		var inside: float = SideFalloff.pull(base, Vector2(line - eps, y), pa)[0]
		var outside: float = SideFalloff.pull(base, Vector2(line + eps, y), pa)[0]
		check(inside > 0.99 and outside > 0.99, "the pull is 1 on the line from both sides (%f, %f)" % [inside, outside])
		check(absf(inside - outside) < 0.02, "the pull is continuous across the line")
		var last: float = 1.0
		for i: int in range(1, 41):
			var d: float = widest * float(i) / 40.0
			var p: float = SideFalloff.pull(base, Vector2(line - d, y), pa)[0]
			check(p <= last + 1e-6, "the pull only falls into the wood (at %f)" % d)
			last = p
		check(SideFalloff.pull(base, Vector2(line - widest - 0.01, y), pa)[0] == 0.0, "no pull beyond the widest band in the wood")
		last = 1.0
		for i: int in range(1, 21):
			var p: float = SideFalloff.pull(base, Vector2(line + CoverCodecs.EDGE_OUT * float(i) / 20.0, y), pa)[0]
			check(p <= last + 1e-6, "the pull only falls into the open ground")
			last = p
		check(SideFalloff.pull(base, Vector2(line + CoverCodecs.EDGE_OUT + 0.01, y), pa)[0] == 0.0, "no pull beyond EDGE_OUT in the open ground")
		check(SideFalloff.pull(base, Vector2(5.5, 5.0 - 0.3), pa)[0] == 0.0, "no pull on a side that is not soft")
	for kind: int in range(CoverCodecs.EDGE_KINDS.size()):
		for tree: bool in [true, false]:
			check(is_equal_approx(SideFalloff.keep(0.0, kind, tree), 1.0), "all pieces stand where there is no pull")
			check(is_equal_approx(SideFalloff.keep(1.0, kind, tree), 1.0 - float(SideFalloff.row(kind)[1 if tree else 2])),
				"on the line only 1 - thin of them stand")
			check(SideFalloff.keep(0.3, kind, tree) >= SideFalloff.keep(0.6, kind, tree), "the fewer the nearer the line")
	check(SideFalloff.edges_of(wood) == 4 and SideFalloff.edges_of(open) == 0, "the soft sides are read from the base texel")
	pairs()
	print("Side falloff smoke: %d checks" % checks_run)
	end_test(0)

# Step 5's pairs: the across cell's edge kind sets the band's depth, the ground and the accent; a field beside water has its own band; a road
# between two woods is a verge on both sides; a planted field shows open (its row step is no kind).
func pairs() -> void:
	var grass: int = CoverCodecs.BASE_KINDS.find("grass")
	var region := PackedByteArray([CoverCodecs.BASE_KINDS.find("dry_grass"), 0, 255, 0])
	for kind: int in range(CoverCodecs.EDGE_KINDS.size()):
		var soft := PackedByteArray([grass | (4 << CoverCodecs.EDGE_SHIFT), 0, 255, 0])
		var across := PackedByteArray([grass, kind << CoverCodecs.EDGE_KIND_SHIFT, 255, 0])
		var base := func(c: Vector2i) -> PackedByteArray:
			return soft if c == Vector2i(5, 5) else (across if c == Vector2i(6, 5) else PackedByteArray([0, 0, 0, 0]))
		check(SideFalloff.kind_of(across) == kind and SideFalloff.edges_of(across) == 0, "the edge kind rides G's top bits, no side")
		var on_line: Array = SideFalloff.pull(base, Vector2(6.0 - 0.0005, 5.5), Vector2(3.0, 4.0))
		check(on_line[0] > 0.99 and on_line[1] == Vector2i(6, 5) and on_line[2] == kind, "the pull on the line looks into the across cell's kind")
		var narrowest: float = float(SideFalloff.row(kind)[0]) * (1.0 - CoverCodecs.EDGE_GRAIN_AMP)
		var widest: float = float(SideFalloff.row(kind)[0]) * (1.0 + CoverCodecs.EDGE_GRAIN_AMP)
		check(SideFalloff.pull(base, Vector2(6.0 - widest - 0.01, 5.5), Vector2(3.0, 4.0))[0] == 0.0, "no pull past the kind's band")
		check(SideFalloff.pull(base, Vector2(6.0 - narrowest * 0.5, 5.5), Vector2(3.0, 4.0))[0] > 0.0, "a pull inside the kind's band")
		var outside: Array = SideFalloff.pull(base, Vector2(6.0 + 0.0005, 5.5), Vector2(3.0, 4.0))
		if kind == CoverCodecs.EDGE_WATER:
			check(outside[0] == 0.0, "the water itself takes no band")
		else:
			check(outside[2] == kind, "from the across side the kind is the point's own cell's")
		var g: Array = SideFalloff.ground(kind, region)
		var r: Array = SideFalloff.row(kind)
		if int(r[3]) >= 0:
			check(g[0] == int(r[3]) and g[1] == int(r[4]), "a kind with its own ground turns to it (%s)" % CoverCodecs.EDGE_KINDS[kind])
		else:
			check(g[0] == region[0], "a kind with no ground of its own takes the across region (%s)" % CoverCodecs.EDGE_KINDS[kind])
	check(SideFalloff.ground(CoverCodecs.EDGE_ROAD, region)[0] == grass, "a road's verge is grass")
	check(SideFalloff.accent(CoverCodecs.EDGE_WATER)[0] == CoverCodecs.ACCENT_KINDS.find("reeds"), "a bank brings reeds")
	check(SideFalloff.accent(CoverCodecs.EDGE_BRUSH)[0] == CoverCodecs.ACCENT_KINDS.find("bushes"), "brush brings its bushes")
	check(SideFalloff.accent(CoverCodecs.EDGE_OPEN)[0] == 0, "open ground brings no accent")
	check(SideFalloff.keep(1.0, CoverCodecs.EDGE_BRUSH, false) > SideFalloff.keep(1.0, CoverCodecs.EDGE_OPEN, false), "a brush edge keeps more undergrowth")
	check(SideFalloff.keep(1.0, CoverCodecs.EDGE_ROAD, false) > SideFalloff.keep(1.0, CoverCodecs.EDGE_ROAD, true), "a verge keeps more bushes than trees")
	# a planted field shows open whatever its row step
	var crop := PackedByteArray([CoverCodecs.CROP_FIRST | (7 << CoverCodecs.ROW_SHIFT), CoverCodecs.CROP_FIRST | (7 << CoverCodecs.ROW_SHIFT), 255, 0])
	check(SideFalloff.kind_of(crop) == CoverCodecs.EDGE_OPEN and SideFalloff.edges_of(crop) == 0, "a planted field shows open, no side")
	# a road between two woods: a verge both sides, the pull meets the road from west and east
	var w_soft := PackedByteArray([grass | (4 << CoverCodecs.EDGE_SHIFT), 0, 255, 0])
	var e_soft := PackedByteArray([grass | (1 << CoverCodecs.EDGE_SHIFT), 0, 255, 0])
	var road := PackedByteArray([grass, CoverCodecs.EDGE_ROAD << CoverCodecs.EDGE_KIND_SHIFT, 255, 0])
	var three := func(c: Vector2i) -> PackedByteArray:
		return w_soft if c == Vector2i(4, 5) else (road if c == Vector2i(5, 5) else (e_soft if c == Vector2i(6, 5) else PackedByteArray([0, 0, 0, 0])))
	var west: Array = SideFalloff.pull(three, Vector2(5.0 - 0.0005, 5.5), Vector2(1.0, 2.0))
	var east: Array = SideFalloff.pull(three, Vector2(6.0 + 0.0005, 5.5), Vector2(1.0, 2.0))
	check(west[0] > 0.99 and west[2] == CoverCodecs.EDGE_ROAD and east[0] > 0.99 and east[2] == CoverCodecs.EDGE_ROAD, "a verge on both sides of the road")
	# a bank follows the shore, not the meander: the wandered point lies past the band, the unwandered one on the line
	var bank := PackedByteArray([grass | (4 << CoverCodecs.EDGE_SHIFT), 0, 255, 0])
	var lake := PackedByteArray([grass, CoverCodecs.EDGE_WATER << CoverCodecs.EDGE_KIND_SHIFT, 255, 0])
	var shore := func(c: Vector2i) -> PackedByteArray:
		return bank if c == Vector2i(5, 5) else (lake if c == Vector2i(6, 5) else PackedByteArray([0, 0, 0, 0]))
	var at_shore: Array = SideFalloff.pull(shore, Vector2(5.55, 5.5), Vector2(3.0, 4.0), Vector2(5.99, 5.5))
	check(at_shore[0] > 0.9 and at_shore[2] == CoverCodecs.EDGE_WATER and at_shore[1] == Vector2i(6, 5), "a bank's pull at the shore, whatever the wander")
	check(SideFalloff.pull(shore, Vector2(5.99, 5.5), Vector2(3.0, 4.0), Vector2(5.4, 5.5))[0] == 0.0, "no bank where the shore is far, whatever the wander")
