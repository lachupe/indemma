class_name BandGrowth
extends RefCounted
## What grows or lies in a band (RoomBands.band_body()): a hedge side's thicket with its outliers and trees, a rock side's
## bank of boulders with its rubble, and the trees, scrub and boulders of a steep or falling hillside; and the hedge the
## words name drawn as a thicket (build_prop_thicket()). Functions of the band's ctx alone, so they may run on a worker.
## Moved out of RoomBands (R4 of docs/tasks/optimize/PLAN.md).

## How tall a thicket's body and its fringe stand, and the tallest any piece of it stands.
const BAND_BODY := Vector2(2.0, 3.1)
const BAND_FRINGE := Vector2(1.0, 1.9)
const BAND_TALLEST: float = 3.6
## How tall the trees of a wooded slope stand, and how far down or up a hillside from the edge they and what grows under
## them are strewn, at most (band_hillside()): past BAND_REACH only on ground that still slopes, short of the level cross.
const BAND_TREES := Vector2(3.6, 5.4)
const STEEP_REACH: float = 4.6
## The rocks a band draws on beyond the pools of its country (NatureKit.ROCK_POOLS): the big ones standing up out of it
## here and there; what lies on a steep slope, round and never a slab, which lay level as a shelf jutting out of it
## (FIX.20); and the flat ones, kept to gentle ground.
const BAND_BIG_ROCKS: Array[String] = ["boulder", "rock", "rocks_large", "outcrop", "outcrop_b", "boulder_round_a",
	"boulder_round_b", "cobble_b"]
const BAND_ROUND_ROCKS: Array[String] = ["boulder_round_a", "boulder_round_b", "boulder_round_c", "rock", "cobble_b",
	"cobble_c", "boulder", "rock_c"]
## The trees of a wooded slope: broadleaves in open country, pines and firs where the country is wooded or high.
const BAND_BROADLEAVES: Array[String] = ["tree_broadleaf", "tree_broadleaf_b", "tree_broadleaf_c", "tree_broadleaf_d",
	"tree_slender"]
const BAND_CONIFERS: Array[String] = ["tree_conifer", "tree_conifer_b", "tree_conifer_c", "fir_round", "fir_small"]
## What grows under them.
const BAND_UNDERGROWTH: Array[String] = ["fern", "hedge_leaf_a", "hedge_leaf_wide", "grass_large"]

## The size a rock `mesh` is drawn to stand about `height` high and `width` along and `depth` across: never pulled up
## past 1.4 times, or pressed under seven tenths of, its own shape, so a flat stone stays a flat stone and a tall one
## tall; pulled up twice, an outcrop stood as a grey pillar.
static func rock_size(mesh: Mesh, width: float, height: float, depth: float) -> Vector3:
	var native: Vector3 = mesh.get_aabb().size.max(Vector3.ONE * 0.001)
	var across: float = width / native.x
	return Vector3(width, clampf(height / native.y, across * 0.7, across * 1.4) * native.y, depth)

## A hedge side's band on level or sloping ground (build_band()): at each of its places along the edge, one of two tall
## masses of the hedgerow's (NatureKit.HEDGE_TALL and its body) in the middle of the band, as long as reaches well into
## the next and as deep as its shape, BAND_BODY high; either side of it, mostly, a lower mass of scrub (BAND_FRINGE) out
## to where the band ends there, into the body by 0.4; now and then a tuft beyond. Neighbours stand within a third of
## their depth of each other across the edge, so the body is one mass that wanders, not a zigzag. One or two trees stand
## up out of it now and then. Where the edge is steep, nothing: band_steep() plants the slope.
static func band_thicket(ctx: Dictionary, wooded: bool) -> void:
	var key: String = ctx["key"]
	var side: int = ctx["side"]
	var pools := RandomNumberGenerator.new()
	pools.seed = (key + ":pools").hash()
	var body_pool: Array[String] = NatureKit.HEDGE_WOOD if wooded else NatureKit.HEDGE_BODY
	var bodies: Array[String] = [NatureKit.HEDGE_TALL[pools.randi() % NatureKit.HEDGE_TALL.size()],
		body_pool[pools.randi() % body_pool.size()]]
	var first: String = NatureKit.HEDGE_SCRUB[pools.randi() % NatureKit.HEDGE_SCRUB.size()]
	var fringes: Array[String] = [first, MapRoomView.pick_varied(pools, NatureKit.HEDGE_SCRUB, first)]
	var tuft: String = NatureKit.FOOT_TUFTS[pools.randi() % NatureKit.FOOT_TUFTS.size()]
	var shades: Array = ctx["shades"]
	var places: Array[float] = RoomBands.band_places(key, 1.3, 2.1)
	var before: float = NAN
	var drawn: Array[Dictionary] = []
	for step: int in range(places.size()):
		var along: float = places[step]
		var gap: float = maxf(along - places[step - 1] if step > 0 else 0.0,
			places[step + 1] - along if step + 1 < places.size() else 0.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var spot: Vector2 = RoomBands.band_map(ctx, RoomBands.band_at(ctx, along, 0.0))
		var kind: int = rng.randi() % bodies.size()
		var piece: String = bodies[kind]
		var height: float = lerpf(BAND_BODY.x, BAND_BODY.y, clampf(RoomHedges.hedge_noise(spot * 0.1 + Vector2(-41.7, 23.9)) * 0.9 + 0.5,
			0.0, 1.0)) * rng.randf_range(0.88, 1.12)
		# Now and then one stands up out of it, and now and then its top dips.
		var roll: float = rng.randf()
		if roll < 0.15:
			height = minf(height * 1.2, BAND_TALLEST)
		elif roll > 0.82:
			height = lerpf(1.3, 1.7, rng.randf())
		# A hedge the words call high or tall (`side_kinds` hedge with `height`, RoomBands.style_tall(); the High Hay at
		# Buckland's North-Gate, MAPEDIT.24): taller by as much. 1 for every hedge the words say nothing of.
		height *= float(ctx.get("tall", 1.0))
		var shade: int = shades[kind]
		var turn: Vector3 = RoomHedges.hedge_turn(side, rng, 0.05)
		var jitter: float = rng.randf_range(-0.5, 0.5)
		var stretch: float = rng.randf_range(0.9, 1.12)
		var sides: Array = [[rng.randf(), rng.randf_range(1.3, 2.4), rng.randf_range(BAND_FRINGE.x, BAND_FRINGE.y),
			rng.randf_range(-0.6, 0.6), rng.randf(), rng.randf()] as Array, [rng.randf(), rng.randf_range(1.3, 2.4),
			rng.randf_range(BAND_FRINGE.x, BAND_FRINGE.y), rng.randf_range(-0.6, 0.6), rng.randf(), rng.randf()] as Array]
		if RoomBands.band_steep_at(ctx, along):
			before = NAN
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		# Lower towards an opening, as it thins there (band_open()).
		height *= lerpf(0.6, 1.0, inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along, false)))
		var mesh: Mesh = BandKit.kit_hedge(ctx, piece)
		if mesh == null:
			continue
		var native: Vector3 = mesh.get_aabb().size.max(Vector3.ONE * 0.01)
		# As long as reaches into the next, but short of an opening's way through (band_fit()).
		var width: float = band_fit(ctx, along, clampf(maxf(height * native.x / native.y * stretch, gap + 1.1), 1.6, 3.8)
			* sqrt(1.0 + pow(RoomBands.band_curve(ctx, along).y, 2.0)))
		if width < 0.8:
			before = NAN
			continue
		# No deeper than three fifths of the band, so that its fringe has room either side.
		var depth: float = clampf(width * clampf(native.z / native.x, 0.5, 0.85), 1.1, maxf((band.y - band.x) * 0.6, 1.1))
		var middle: float = (band.x + band.y) * 0.5 + jitter
		if not is_nan(before):
			middle = clampf(middle, before - depth * 0.5, before + depth * 0.5)
		# Drawn taller by as much as it is sunk, so it stands its height.
		var body: Dictionary = RoomBands.band_piece(ctx, piece, "body", mesh, BandKit.token_hedge(mesh, shade), Vector3(width, height / 0.85, depth),
			turn, along, middle, RoomBands.MAX_HEDGE_LEAN, 0.15)
		if body.is_empty():
			before = NAN
			continue
		before = body["across"]
		drawn.append(body)
		for i: int in range(2):
			var towards: float = -1.0 if i == 0 else 1.0
			var draw: Array = sides[i]
			var edge: float = float(body["across"]) + towards * float((body["half"] as Vector2).y)
			var room: float = ((band.y if towards > 0.0 else band.x) - edge) * towards
			# The fringe has gaps, in stretches by a field of the map, either side on its own; the body never does.
			if room < 0.3 or float(draw[0]) > 0.92 or RoomHedges.hedge_noise(spot * 0.21 + Vector2(19.3 + i * 31.7, -7.1)) > 0.25:
				continue
			var which: int = 0 if float(draw[4]) < 0.5 else 1
			var fringe: String = fringes[which]
			# Now and then the body itself bulges out there instead, as tall as a person or more, more often where the band
			# runs deep.
			var bulge: bool = float(draw[4]) > 0.8 or (room > 1.3 and float(draw[4]) > 0.62)
			if bulge:
				fringe = bodies[1 - kind]
				draw[2] = lerpf(BAND_FRINGE.y, BAND_BODY.x + 0.4, float(draw[5]))
			var low: Mesh = BandKit.kit_hedge(ctx, fringe)
			if low == null:
				continue
			var reach: float = clampf(room + 0.4, 0.9, 2.0)
			var long: float = band_fit(ctx, along + float(draw[3]), float(draw[1]))
			if long < 0.8:
				continue
			var placed: Dictionary = RoomBands.band_piece(ctx, fringe, "body" if bulge else "fringe", low,
				BandKit.token_hedge(low, shades[1 - kind] if bulge else shades[which]),
				Vector3(long, float(draw[2]) / 0.85, reach), RoomHedges.hedge_turn(side, rng, 0.04), along + float(draw[3]),
				edge + towards * (reach * 0.5 - 0.4), RoomBands.MAX_HEDGE_LEAN, 0.15)
			# Now and then a tuft of grass or a fern beyond it.
			var grass: Mesh = BandKit.kit_mesh(ctx, tuft)
			if not placed.is_empty() and float(draw[5]) < 0.3 and grass != null:
				var tuft_size: float = rng.randf_range(0.7, 1.1)
				RoomBands.band_piece(ctx, tuft, "tuft", grass, BandKit.token_kit(grass), Vector3.ONE * tuft_size, Vector3(0.0, rng.randf_range(0.0, TAU), 0.0),
					along + rng.randf_range(-0.8, 0.8), float(placed["across"]) + towards * (float((placed["half"] as Vector2).y)
					+ tuft_size * 0.3), RoomBands.MAX_HEDGE_LEAN, 0.0)
	band_hedge_trees(ctx, drawn, wooded)
	band_outliers(ctx, bodies, fringes, wooded)

## The hedge the room's words name (data/props/rules.json "hedge", MapProps.place()), drawn with a thicket's pieces
## (band_thicket()) rather than lone leafy bushes: into `holder` (a prop standing on a closed side, its +Z into the room),
## `length` along the side, tall masses of the hedgerow (NatureKit.HEDGE_TALL and its body, 1.8 to 2.8 high) each running
## into the next and wandering in and out, a lower fringe of scrub before them into the room here and there, a mass
## bulging further in now and then and a bush or two standing out beyond, in the hedgerow's shades at the place
## (hedge_shade()); each on the ground under it, bedded a little. Seeded from `key`, so it is the same in every build.
static func build_prop_thicket(view: MapRoomView, holder: Node3D, length: float, key: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var body_pool: Array[String] = NatureKit.HEDGE_WOOD if view.terrain in ["FOREST", "BRUSH"] else NatureKit.HEDGE_BODY
	var bodies: Array[String] = [NatureKit.HEDGE_TALL[rng.randi() % NatureKit.HEDGE_TALL.size()],
		body_pool[rng.randi() % body_pool.size()]]
	var first: String = NatureKit.HEDGE_SCRUB[rng.randi() % NatureKit.HEDGE_SCRUB.size()]
	var fringes: Array[String] = [first, MapRoomView.pick_varied(rng, NatureKit.HEDGE_SCRUB, first)]
	var shade: int = RoomHedges.hedge_shade(RoomBands.map_point(view, holder.position), rng)
	var shades: Array[int] = [shade, clampi(shade + (1 if rng.randf() < 0.5 else -1), 0, NatureKit.HEDGE_SHADES.size() - 1)]
	var turn := Basis(Vector3.UP, holder.rotation.y)
	var place := func(piece: String, size: Vector3, x: float, z: float, tone: int) -> void:
		var mesh: Mesh = NatureKit.hedge_mesh(piece)
		if mesh == null:
			return
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.scale = size / mesh.get_aabb().size.max(Vector3.ONE * 0.01)
		node.rotation.y = (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.2, 0.2)
		var at: Vector3 = holder.position + turn * Vector3(x, 0.0, z)
		node.position = Vector3(x, CaveRoomField.height_in(view, Vector3(at.x, 0.0, at.z)) - holder.position.y - size.y * 0.12, z)
		node.material_override = RoomHedges.hedge_material(view, mesh, shades[tone])
		holder.add_child(node)
	var along: float = -length * 0.5 + rng.randf_range(0.0, 0.4)
	var back: float = rng.randf_range(-0.4, 0.2)
	while along < length * 0.5:
		var kind: int = rng.randi() % 2
		var width: float = rng.randf_range(1.6, 2.4)
		var height: float = rng.randf_range(1.8, 2.8)
		var depth: float = rng.randf_range(1.0, 1.5)
		back = clampf(back + rng.randf_range(-0.35, 0.35), -0.6, 0.3)
		var middle: float = along + width * 0.5
		place.call(bodies[kind], Vector3(width, height / 0.88, depth), middle, back, kind)
		var roll: float = rng.randf()
		if roll < 0.2:
			# A mass bulging further into the room.
			place.call(bodies[1 - kind], Vector3(width * 0.8, height * 0.8 / 0.88, depth), middle + rng.randf_range(-0.4, 0.4),
				back + depth * 0.8, 1 - kind)
		elif roll < 0.75:
			var which: int = rng.randi() % 2
			place.call(fringes[which], Vector3(rng.randf_range(1.2, 2.0), rng.randf_range(0.9, 1.5) / 0.88, rng.randf_range(0.8, 1.2)),
				middle + rng.randf_range(-0.5, 0.5), back + depth * 0.5 + rng.randf_range(0.2, 0.5), which)
		along += width * rng.randf_range(0.62, 0.78)
	# A bush or two standing out before it.
	for i: int in range(rng.randi_range(1, 2)):
		var which: int = rng.randi() % 2
		var size: float = rng.randf_range(0.9, 1.3)
		place.call(fringes[which], Vector3(size * 1.2, size / 0.88, size), rng.randf_range(-length * 0.4, length * 0.4),
			rng.randf_range(1.6, 2.3), which)

## How long a band's piece `along` its edge may be drawn, asked `width` (build_band()): short of the way through an
## opening and of a way up or down against the side (ctx "gaps") by 0.15, turned as it may be; 0 where it stands in one.
static func band_fit(ctx: Dictionary, along: float, width: float) -> float:
	var fit: float = width
	for gap: Vector2 in ctx["gaps"]:
		if along > gap.x and along < gap.y:
			return 0.0
		var clear: float = (gap.x - along) if along <= gap.x else (along - gap.y)
		fit = minf(fit, 2.0 * (clear - 0.15) / 1.12)
	return maxf(fit, 0.0)

## What stands out beyond a thicket's fringe (band_thicket()), so that its outline from above is not a line: where the
## band runs short of its reach, a bush of the fringe's or a mass of the body's standing on its own 0.3 to 1.2 off it, or
## now and then a small tree (BAND_BROADLEAVES, or BAND_CONIFERS where the country is wooded), never further than
## BAND_REACH from the edge nor on a steep edge. Up to seven a side, seeded from the edge; the bushes join the band's
## batches, a tree is one of its own.
static func band_outliers(ctx: Dictionary, bodies: Array[String], fringes: Array[String], wooded: bool) -> void:
	var key: String = str(ctx["key"]) + ":out"
	var side: int = ctx["side"]
	var shades: Array = ctx["shades"]
	var trees: Array[String] = BandKit.kit_present(ctx, BAND_CONIFERS if wooded else BAND_BROADLEAVES)
	for i: int in range(7):
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(i)).hash()
		var along: float = rng.randf_range(-7.2, 7.2)
		var towards: float = -1.0 if rng.randf() < 0.5 else 1.0
		var off: float = rng.randf_range(0.3, 1.2)
		var roll: float = rng.randf()
		var which: int = 0 if rng.randf() < 0.5 else 1
		var size: float = rng.randf_range(0.8, 1.25)
		var turn: Vector3 = RoomHedges.hedge_turn(side, rng, 0.05)
		var tall: float = rng.randf_range(2.4, 3.3)
		if RoomBands.band_steep_at(ctx, along):
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var edge: float = band.y if towards > 0.0 else band.x
		# At most BAND_REACH from the band's line on the side it swings to (band_line()) and from the edge on the other, as
		# before it wandered: held only to how far the band may reach from the edge, twice as many stood out of it.
		var swing: float = RoomBands.band_line(ctx, along)
		var limits: Vector2 = RoomBands.band_limits(ctx, along).clamp(Vector2(-RoomBands.BAND_REACH - maxf(swing, 0.0), -RoomBands.BAND_REACH),
			Vector2(RoomBands.BAND_REACH, RoomBands.BAND_REACH - minf(swing, 0.0)))
		var limit: float = limits.y if towards > 0.0 else limits.x
		# Only where the band stops well short of how far it may reach.
		# (A hair short of BAND_REACH: band_limits() hands its numbers back in a Vector2, in single precision.)
		if (limit - edge) * towards < 1.0 or absf(limit) < RoomBands.BAND_REACH - 0.001:
			continue
		if roll < 0.85 or trees.is_empty():
			var piece: String = fringes[which] if roll < 0.55 else bodies[which]
			var mesh: Mesh = BandKit.kit_hedge(ctx, piece)
			if mesh == null:
				continue
			var high: float = (lerpf(BAND_FRINGE.x, BAND_FRINGE.y, size - 0.8) if roll < 0.55 else lerpf(1.5, 2.2, size - 0.8))
			var long: float = band_fit(ctx, along, lerpf(1.1, 1.9, size - 0.8))
			if long < 0.8:
				continue
			var deep: float = long * 0.75
			# Standing clear of the band by `off`, and wholly short of its reach: never pressed against it in a row.
			var spare: float = (limit - edge) * towards - deep * 0.6 - 0.1
			if spare < 0.3:
				continue
			RoomBands.band_piece(ctx, piece, "outlier", mesh, BandKit.token_hedge(mesh, shades[which]), Vector3(long, high / 0.85, deep), turn,
				along, edge + towards * (minf(off, spare) + deep * 0.5), RoomBands.MAX_HEDGE_LEAN, 0.15)
		else:
			var piece: String = trees[which % trees.size()]
			var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
			if mesh == null:
				continue
			var bounds: AABB = mesh.get_aabb()
			var drawn: Vector3 = bounds.size * (tall / maxf(bounds.size.y, 0.01))
			if band_fit(ctx, along, maxf(drawn.x, drawn.z)) < maxf(drawn.x, drawn.z):
				continue
			RoomBands.band_piece(ctx, piece, "outlier_tree", mesh, null, drawn, Vector3(0.0, turn.y, 0.0), along,
				edge + towards * (off + maxf(drawn.x, drawn.z) * 0.5), 0.0, 0.1 / tall, 0.3)

## One or two trees standing up out of a thicket (band_thicket()), never within 2.5 of the side's ends: a broadleaf in
## open country, a small fir where both rooms are wooded, 3.6 to 4.6 tall, at the middle of the mass they stand in.
## Drawn whole in their leaves' colour, one mesh that fades with the side: the thicket hides their trunks.
static func band_hedge_trees(ctx: Dictionary, drawn: Array[Dictionary], wooded: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (str(ctx["key"]) + ":trees").hash()
	var pool: Array[String] = NatureKit.HEDGE_FIRS if wooded else NatureKit.HEDGE_TREES
	var chances: Array[float] = []
	chances.assign([0.3, 0.45] if wooded else [0.45, 0.2])
	var taken: Array[float] = []
	for chance: float in chances:
		var roll: float = rng.randf()
		var target: float = rng.randf_range(-5.5, 5.5)
		var piece: String = pool[rng.randi() % pool.size()]
		var tall: float = rng.randf_range(3.6, 4.6)
		var yaw: float = rng.randf_range(0.0, TAU)
		if roll >= chance:
			continue
		var host: Dictionary = {}
		for mass: Dictionary in drawn:
			var along: float = mass["along"]
			if absf(along) > Grid.SIZE * 0.5 - 2.5 or taken.any(func(t: float) -> bool: return absf(t - along) < 4.0):
				continue
			if host.is_empty() or absf(along - target) < absf(float(host["along"]) - target):
				host = mass
		var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
		if host.is_empty() or mesh == null:
			continue
		var bounds: AABB = mesh.get_aabb()
		var placed: Dictionary = RoomBands.band_piece(ctx, piece, "hedge_tree", mesh, BandKit.token_hedge(mesh, (ctx["shades"] as Array)[0]),
			bounds.size * (tall / maxf(bounds.size.y, 0.01)), Vector3(0.0, yaw, 0.0), host["along"], host["across"], 0.0,
			0.1 / tall, 0.3)
		if not placed.is_empty():
			taken.append(float(host["along"]))

## A rock side's band on level or sloping ground (build_band()): at each of its places along the edge a boulder of three
## of its country's (NatureKit.ROCK_POOLS "boulders"), never the one before, as long as reaches into the next, low,
## middling or tall, round the middle of the band; one to three big ones (BAND_BIG_ROCKS, 2.4 to 3.4 high) standing up out
## of it here and there; clusters of broken stones out to either end of the band, and a tuft or two. Flat stones only
## where the ground is gentle. In the edge's tone, now and then another (bank_tone()). Where the edge is steep, nothing
## but the stones: band_steep() covers the slope.
static func band_rocks(ctx: Dictionary) -> void:
	var key: String = ctx["key"]
	var pools := RandomNumberGenerator.new()
	pools.seed = (key + ":pools").hash()
	var own: Array[String] = BandKit.kit_pool(ctx, "boulders")
	var round_rocks: Array[String] = BandKit.kit_present(ctx, BAND_ROUND_ROCKS)
	var big_rocks: Array[String] = BandKit.kit_present(ctx, BAND_BIG_ROCKS)
	# The round ones that stand at least half as high as they are wide.
	var stout: Array[String] = round_rocks.filter(func(rock: String) -> bool:
		var mesh: Mesh = BandKit.kit_mesh(ctx, rock)
		return mesh != null and mesh.get_aabb().size.y >= mesh.get_aabb().size.x * 0.5)
	var small: Array[String] = BandKit.kit_pool(ctx, "stones")
	if own.is_empty() or round_rocks.is_empty() or small.is_empty():
		return
	var boulders: Array[String] = [own[pools.randi() % own.size()]]
	boulders.append(MapRoomView.pick_varied(pools, own, boulders[0]))
	boulders.append(MapRoomView.pick_varied(pools, round_rocks, boulders[1]))
	# By the water, rounded stones mostly: the angular ones read as blocks set along the square edge of a pool.
	if bool(ctx.get("shore", false)):
		boulders[0] = round_rocks[pools.randi() % round_rocks.size()]
	var bigs: Array[String] = boulders.duplicate()
	if not big_rocks.is_empty():
		bigs.assign([big_rocks[pools.randi() % big_rocks.size()]])
	var stones: Array[String] = [small[pools.randi() % small.size()]]
	stones.append(MapRoomView.pick_varied(pools, small, stones[0]))
	var tuft: String = NatureKit.FOOT_TUFTS[pools.randi() % NatureKit.FOOT_TUFTS.size()]
	var places: Array[float] = RoomBands.band_places(key, 1.5, 2.4)
	var last: String = ""
	for step: int in range(places.size()):
		var along: float = places[step]
		var gap: float = maxf(along - places[step - 1] if step > 0 else 0.0,
			places[step + 1] - along if step + 1 < places.size() else 0.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var piece: String = MapRoomView.pick_varied(rng, boulders, last)
		last = piece
		var kind: int = boulders.find(piece)
		var width: float = clampf(gap + 0.6, 1.7, 3.0) * rng.randf_range(0.95, 1.12)
		var roll: float = rng.randf()
		var height: float = rng.randf_range(0.7, 1.0) if roll < 0.2 else rng.randf_range(1.1, 1.8) if roll < 0.8 \
			else rng.randf_range(1.8, 2.3)
		var depth: float = width * rng.randf_range(0.75, 1.05)
		var turn := Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.0, TAU), rng.randf_range(-0.1, 0.1))
		var jitter: float = rng.randf_range(-0.45, 0.45)
		var shade: int = (ctx["stone_shades"] as Array)[kind % 2]
		var tone: Color = (ctx["tones"] as Array)[0 if kind < 2 else 1]
		rng.randi()
		rng.randf()
		if RoomBands.band_steep_at(ctx, along):
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var middle: float = (band.x + band.y) * 0.5 + jitter
		if piece in RoomBands.BAND_FLAT and not RoomBands.band_flat_ok(ctx, along, middle):
			piece = boulders[2]
		var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
		if mesh == null:
			continue
		# Lower towards an opening and short of its way through, turned as it may be (band_open(), band_fit()).
		height *= lerpf(0.6, 1.0, inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along, false)))
		# A stone too squat to stand its height at its width (rock_size()) is a stout round one instead, so the bank stays
		# a barrier over its length rather than a row of slabs knee-high.
		if rock_size(mesh, width, height / 0.85, depth).y * 0.85 < minf(height, 1.0) and not stout.is_empty() \
				and not piece in stout:
			piece = stout[step % stout.size()]
			mesh = BandKit.kit_mesh(ctx, piece)
			if mesh == null:
				continue
		var fit: float = band_fit(ctx, along, maxf(width, depth) * 1.2) / 1.2
		if fit < 0.7:
			continue
		depth *= minf(fit / width, 1.0)
		width = minf(width, fit)
		RoomBands.band_piece(ctx, piece, "boulder", mesh, BandKit.token_shaded(mesh, shade, tone), rock_size(mesh, width, height / 0.85, depth),
			turn, along, middle, RoomBands.MAX_BANK_LEAN, 0.15)
	# Big ones here and there, three apart at least.
	var taken: Array[float] = []
	for i: int in range(pools.randi_range(1, 3)):
		var along: float = pools.randf_range(-6.0, 6.0)
		var height: float = pools.randf_range(2.4, 3.4)
		var width: float = pools.randf_range(2.8, 3.8)
		var turn := Vector3(pools.randf_range(-0.08, 0.08), pools.randf_range(0.0, TAU), pools.randf_range(-0.08, 0.08))
		var piece: String = bigs[pools.randi() % bigs.size()]
		var shade: int = (ctx["stone_shades"] as Array)[0]
		var tone: Color = (ctx["tones"] as Array)[1]
		pools.randi()
		pools.randi()
		var jitter: float = pools.randf_range(-0.3, 0.3)
		if taken.any(func(t: float) -> bool: return absf(t - along) < 3.0) or RoomBands.band_steep_at(ctx, along):
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var middle: float = (band.x + band.y) * 0.5 + jitter
		if piece in RoomBands.BAND_FLAT and not RoomBands.band_flat_ok(ctx, along, middle, 1.8):
			piece = boulders[2]
		var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
		if mesh == null:
			continue
		if not RoomBands.band_piece(ctx, piece, "big", mesh, BandKit.token_shaded(mesh, shade, tone), rock_size(mesh, width, height / 0.82,
				width * 0.85), turn, along, middle, RoomBands.MAX_BANK_LEAN, 0.18).is_empty():
			taken.append(along)
	band_rubble(ctx, pools, stones, boulders[2], tuft)

## Clusters of broken stones round a rock band (band_rocks()), at the ends of the band on either side, out to where it
## reaches, 0.2 to 0.55 high and one in a cluster up to 1, in the edge's tone; flat ones only on gentle ground; and a few
## tufts at the band's edge. On a steep slope too, round ones lying with it.
static func band_rubble(ctx: Dictionary, pools: RandomNumberGenerator, stones: Array[String], round_rock: String,
		tuft: String) -> void:
	for cluster: int in range(pools.randi_range(3, 5)):
		var rng := RandomNumberGenerator.new()
		rng.seed = (str(ctx["key"]) + ":rubble:" + str(cluster)).hash()
		var centre: float = rng.randf_range(-7.4, 7.4)
		var towards: float = -1.0 if rng.randf() < 0.5 else 1.0
		var inset: float = rng.randf_range(0.1, 0.7)
		var count: int = rng.randi_range(3, 6)
		var band: Vector2 = RoomBands.band_range(ctx, centre)
		var out: float = (band.y - inset) if towards > 0.0 else (band.x + inset)
		for i: int in range(count):
			var along: float = centre + rng.randf_range(-1.3, 1.3)
			var across: float = out + rng.randf_range(-0.7, 0.7)
			var tall: float = rng.randf_range(0.6, 1.0) if i == 0 else rng.randf_range(0.2, 0.55)
			var piece: String = stones[rng.randi() % stones.size()] if i > 0 else round_rock
			var turn := Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)
			var shade: int = (ctx["stone_shades"] as Array)[0]
			var stretch: float = rng.randf_range(1.1, 1.6)
			if piece in RoomBands.BAND_FLAT and not RoomBands.band_flat_ok(ctx, along, across, 0.8):
				piece = round_rock
			var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
			if mesh == null:
				continue
			RoomBands.band_piece(ctx, piece, "rubble", mesh, BandKit.token_shaded(mesh, shade, (ctx["tones"] as Array)[0]),
				rock_size(mesh, tall * stretch, tall, tall * stretch * 0.85), turn, along, across, RoomMarks.MARK_SCREE_LEAN, 0.25)
		var grass: Mesh = BandKit.kit_mesh(ctx, tuft)
		if grass != null and rng.randf() < 0.7:
			var along: float = centre + rng.randf_range(-1.5, 1.5)
			var across: float = out + towards * rng.randf_range(0.0, 0.5)
			var size: float = rng.randf_range(0.7, 1.1)
			if RoomBands.site_slope(ctx, RoomBands.band_at(ctx, along, across), ctx["axis"], ctx["across_axis"]).length() <= RoomBands.STEEP_BANK:
				RoomBands.band_piece(ctx, tuft, "tuft", grass, BandKit.token_kit(grass), Vector3.ONE * size / maxf(grass.get_aabb().size.x, 0.01)
					* grass.get_aabb().size, Vector3(0.0, rng.randf_range(0.0, TAU), 0.0), along, across, RoomBands.MAX_HEDGE_LEAN, 0.0)

## Where the ground at a closed side's edge is steeper than STEEP_BANK (build_band()), the slope itself is the boundary,
## and the band covers the hillside rather than lining the edge. Where it is a hillside, steep or falling across the band
## by BAND_HILL_DROP (band_hill_at()), the hillside is strewn as below; where it only falls, over the band of level or
## sloping ground (band_thicket(), band_rocks()). Along the edge, at each place where it is steep, a low
## mass of scrub lying with the slope (NatureKit.HEDGE_SCRUB; on a rock side a round boulder, BAND_ROUND_ROCKS, and scrub
## now and then), so no way leads through; then, strewn over the slope in clumps by a field of the map, as far as it
## runs down or up from the edge (band_hillside()), trees standing upright with their trunks on the ground (on a hedge
## side BAND_BROADLEAVES, or BAND_CONIFERS where the country is wooded or high, one or two kinds a side; on a rock side
## fewer and smaller, and none between two rooms of mountains), bushes and ferns and scrub under them, and on a rock side boulders of
## every size, bedded in by two fifths of their height and lying with the slope, so that none stands as a shelf (FIX.20).
static func band_steep(ctx: Dictionary, wooded: bool) -> void:
	var key: String = str(ctx["key"]) + ":steep"
	var hedge: bool = ctx["kind"] == "hedge"
	var side: int = ctx["side"]
	var pools := RandomNumberGenerator.new()
	pools.seed = (key + ":pools").hash()
	# A copy: kit_present(ctx, ) hands out the list it remembers, and the conifers appended to that one stayed in it,
	# once more for every such side built -- so the trees a side drew, here and in band_outliers(), followed how many
	# sides had been built before it in the process, and two builds of one room differed (the band's batches left out of
	# MapWindowDigest.frame_digest() and tests/instance_cache_smoke.gd's counts for it).
	var trees: Array[String] = BandKit.kit_present(ctx, BAND_CONIFERS if wooded else BAND_BROADLEAVES).duplicate()
	var lands: Array[String] = []
	lands.assign(ctx["lands"])
	if ("FOREST" in lands or "BRUSH" in lands) and not wooded:
		trees.append_array(BandKit.kit_present(ctx, BAND_CONIFERS))
	var kinds: Array[String] = []
	if not trees.is_empty():
		kinds.append(trees[pools.randi() % trees.size()])
		kinds.append(MapRoomView.pick_varied(pools, trees, kinds[0]))
	var first: String = NatureKit.HEDGE_SCRUB[pools.randi() % NatureKit.HEDGE_SCRUB.size()]
	var scrubs: Array[String] = [first, MapRoomView.pick_varied(pools, NatureKit.HEDGE_SCRUB, first)]
	var under: String = BAND_UNDERGROWTH[pools.randi() % BAND_UNDERGROWTH.size()]
	var round_rocks: Array[String] = BandKit.kit_present(ctx, BAND_ROUND_ROCKS)
	var boulders: Array[String] = []
	if not round_rocks.is_empty():
		boulders.append(round_rocks[pools.randi() % round_rocks.size()])
		boulders.append(MapRoomView.pick_varied(pools, round_rocks, boulders[0]))
	var places: Array[float] = RoomBands.band_places(key, 1.7, 2.5)
	var any: bool = false
	for step: int in range(places.size()):
		var along: float = places[step]
		var gap: float = maxf(along - places[step - 1] if step > 0 else 0.0,
			places[step + 1] - along if step + 1 < places.size() else 0.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var draws: Array[float] = []
		for i: int in range(8):
			draws.append(rng.randf())
		# Steep there or a unit either way, so that where the edge turns steep this and the band beside it
		# (band_thicket(), band_rocks(), which leave out only the places steep themselves) overlap, with no way between.
		if not (RoomBands.band_steep_at(ctx, along) or RoomBands.band_steep_at(ctx, along - 1.0) or RoomBands.band_steep_at(ctx, along + 1.0)):
			any = any or RoomBands.band_hill_at(ctx, along)
			continue
		any = true
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var middle: float = (band.x + band.y) * 0.5 + (draws[4] - 0.5) * 0.8
		if hedge or draws[0] < 0.55:
			var which: int = 0 if draws[1] < 0.5 else 1
			var mesh: Mesh = BandKit.kit_hedge(ctx, scrubs[which])
			if mesh != null:
				var high: float = lerpf(0.7, 1.1, draws[2]) if hedge else lerpf(0.5, 0.8, draws[2])
				RoomBands.band_piece(ctx, scrubs[which], "scrub", mesh, BandKit.token_hedge(mesh, (ctx["shades"] as Array)[which]),
					Vector3(clampf(gap + 0.8, 1.6, 2.8) if hedge else lerpf(1.4, 2.2, draws[3]), high / 0.75, lerpf(0.8, 1.3, draws[3])),
					RoomHedges.hedge_turn(side, rng, 0.03), along, middle, RoomBands.MAX_BANK_LEAN, 0.25)
		if not hedge and not boulders.is_empty():
			var which: int = 0 if draws[5] < 0.5 else 1
			var mesh: Mesh = BandKit.kit_mesh(ctx, boulders[which])
			# Long enough to meet the next, as the bank's own boulders do.
			var width: float = maxf(lerpf(1.3, 2.4, draws[6]), gap + 0.5)
			if mesh != null:
				RoomBands.band_piece(ctx, boulders[which], "boulder", mesh, BandKit.token_shaded(mesh, (ctx["stone_shades"] as Array)[which],
					(ctx["tones"] as Array)[0]), rock_size(mesh, width, lerpf(0.9, 2.1, draws[7]) / 0.6, width * 0.9),
					Vector3(0.0, draws[3] * TAU, 0.0), along, middle + (draws[2] - 0.5) * 1.6, RoomBands.MAX_BANK_LEAN, 0.4)
	if not any:
		return
	# Over the hillside, in clumps.
	var hill: Dictionary = band_hillside(ctx)
	var standing: Array[Vector3] = []
	var mountains: int = lands.count("MOUNTAINS")
	var tree_count: int = 34 if hedge else (10 if mountains == 0 else 5 if mountains == 1 else 0)
	for i: int in range(tree_count):
		if kinds.is_empty():
			break
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":tree:" + str(i)).hash()
		var along: float = rng.randf_range(-7.8, 7.8)
		var spot := Vector2(along, band_hill_across(ctx, hill, rng, along))
		var piece: String = kinds[0 if rng.randf() < 0.6 else 1]
		var tall: float = rng.randf_range(BAND_TREES.x, BAND_TREES.y) if rng.randf() < 0.75 else rng.randf_range(2.4, 3.4)
		if not hedge:
			tall *= 0.8
		var yaw: float = rng.randf_range(0.0, TAU)
		var keep: float = rng.randf()
		if not band_on_hillside(ctx, hill, spot, keep) or standing.any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(spot) < 1.5):
			continue
		var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
		if mesh == null:
			continue
		var bounds: AABB = mesh.get_aabb()
		var placed: Dictionary = RoomBands.band_piece(hill, piece, "tree", mesh, null,
			bounds.size * (tall / maxf(bounds.size.y, 0.01)), Vector3(0.0, yaw, 0.0), spot.x, spot.y, 0.0, 0.12 / tall, 0.3)
		if not placed.is_empty():
			standing.append(Vector3(float(placed["along"]), float(placed["across"]), 1.0))
	var low_count: int = 26 if hedge else 24
	for i: int in range(low_count):
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":low:" + str(i)).hash()
		var along: float = rng.randf_range(-7.8, 7.8)
		var spot := Vector2(along, band_hill_across(ctx, hill, rng, along))
		var roll: float = rng.randf()
		var keep: float = rng.randf()
		var size: float = rng.randf_range(0.8, 1.4)
		var high: float = rng.randf_range(0.5, 1.0)
		var turn: Vector3 = RoomHedges.hedge_turn(side, rng, 0.03)
		if not band_on_hillside(ctx, hill, spot, keep) or standing.any(func(o: Vector3) -> bool: return Vector2(o.x, o.y).distance_to(spot) < 0.9):
			continue
		var placed: Dictionary = {}
		if roll < 0.45:
			var which: int = 0 if roll < 0.22 else 1
			var mesh: Mesh = BandKit.kit_hedge(ctx, scrubs[which])
			if mesh != null:
				placed = RoomBands.band_piece(hill, scrubs[which], "scrub", mesh, BandKit.token_hedge(mesh, (ctx["shades"] as Array)[which]),
					Vector3(size * 1.5, high / 0.75, size), turn, spot.x, spot.y, RoomBands.MAX_BANK_LEAN, 0.25)
		elif roll < 0.75 or boulders.is_empty():
			var mesh: Mesh = BandKit.kit_mesh(ctx, under)
			if mesh != null:
				placed = RoomBands.band_piece(hill, under, "undergrowth", mesh, BandKit.token_kit(mesh), mesh.get_aabb().size * (size
					/ maxf(mesh.get_aabb().size.x, 0.01)), Vector3(0.0, turn.y, 0.0), spot.x, spot.y, RoomBands.MAX_HEDGE_LEAN, 0.1)
		else:
			# A boulder, of any size from a stone to one taller than a person.
			var which: int = 0 if roll < 0.87 else 1
			var mesh: Mesh = BandKit.kit_mesh(ctx, boulders[which])
			var tall: float = high * 0.8 if keep < 0.5 else high * 2.2
			if mesh != null:
				placed = RoomBands.band_piece(hill, boulders[which], "boulder", mesh, BandKit.token_shaded(mesh,
					(ctx["stone_shades"] as Array)[which], (ctx["tones"] as Array)[0]), rock_size(mesh, tall * 1.4, tall / 0.6,
					tall * 1.2), Vector3(0.0, turn.y, 0.0), spot.x, spot.y, RoomBands.MAX_BANK_LEAN, 0.4)
		if not placed.is_empty():
			standing.append(Vector3(float(placed["along"]), float(placed["across"]), 0.0))

## How far over a hillside a band's trees and what grows under them are strewn (band_steep()): into a room the band may
## reach into, down or up the slope as far as STEEP_REACH, short of the level cross where its people stand; only as far
## as BAND_REACH into a room with a way up or down, which stands RoomWays.WALL_NATURAL off the side. The band's own
## frame (ctx) with those bounds.
static func band_hillside(ctx: Dictionary) -> Dictionary:
	var hill: Dictionary = ctx.duplicate()
	var into: float = -(ctx["normal"] as Vector3).dot(ctx["across_axis"])
	# Whether this room and the room across have no way up or down (band_site(), from the map, on the main thread).
	var mine: bool = ctx["hill_mine"]
	var theirs: bool = ctx["hill_theirs"]
	var deep_high: bool = mine if into > 0.0 else theirs
	var deep_low: bool = theirs if into > 0.0 else mine
	# As far from the edge as before the band's line wandered (band_line()): STEEP_REACH at most.
	if float(ctx["high"]) > 0.0 and deep_high:
		hill["high"] = STEEP_REACH
		hill["abs_high"] = STEEP_REACH
	if float(ctx["low"]) < 0.0 and deep_low:
		hill["low"] = -STEEP_REACH
		hill["abs_low"] = -STEEP_REACH
	return hill

## How far across the edge something of a hillside's (band_steep()) is drawn to stand: mostly within the band's own
## reach, where the slope is steepest, and a third of the time anywhere down or up the hillside (band_hillside()).
static func band_hill_across(ctx: Dictionary, hill: Dictionary, rng: RandomNumberGenerator, along: float) -> float:
	var wide: bool = rng.randf() < 0.33
	var at: float = rng.randf()
	var limits: Vector2 = RoomBands.band_limits(hill if wide else ctx, along)
	return lerpf(limits.x, limits.y, at)

## Whether something of a hillside's (band_steep()) stands at `spot` (along the edge, across it): where the edge is a
## hillside there (band_hill_at()), and past BAND_REACH only on ground still sloping; kept as a field of the map says, so
## that it stands in clumps with clearings between them, `keep` its own draw.
static func band_on_hillside(ctx: Dictionary, hill: Dictionary, spot: Vector2, keep: float) -> bool:
	var limits: Vector2 = RoomBands.band_limits(hill, spot.x)
	if spot.y < limits.x or spot.y > limits.y:
		return false
	if not RoomBands.band_hill_at(ctx, spot.x):
		return false
	var at: Vector3 = RoomBands.band_at(ctx, spot.x, spot.y)
	# Still sloping as the hillside does across the band, three quarters as steep.
	if absf(spot.y) > RoomBands.BAND_REACH and RoomBands.site_slope(ctx, at, ctx["axis"], ctx["across_axis"], 0.5).length() \
			< RoomBands.BAND_HILL_DROP / (RoomBands.BAND_REACH * 2.0) * 0.75:
		return false
	var clump: float = clampf(RoomHedges.hedge_noise(RoomBands.band_map(ctx, at) * 0.3 + Vector2(71.3, -12.9)) * 0.9 + 0.5, 0.0, 1.0)
	return keep < 0.35 + clump * 0.65
