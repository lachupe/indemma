class_name SideKindBands
extends RefCounted
## The finer kinds of a closed side the room readings name (TODO Y.10, data/overlays/readings_sides.json `side_kinds`,
## MapPresentation.side_style()), each drawn as its own band along the band's wandering line (RoomBands.band_line()),
## through RoomBands' band machinery: its places along the edge (band_places()), how far it runs across (band_range()),
## where it thins (band_open()), and each piece seated and held within the band (band_piece()). The user, 2026-10-03:
## "Make sure they are variating and natural (less of a straight line)." So every piece varies in size, turn, lean and
## shade, the bands have gaps in stretches by fields of the map, taper at their free ends, and none runs along the cell's
## edge: they follow the band's line.
##
## - cliff (rock): a short face of tall crags where the land steps (the data writes a cliff only there), from the lower
##   ground over the higher, a second row standing on the higher ground, broken top, scree at its foot.
## - crag (rock): where the words say cliff and the land is level across the side (the user, 2026-10-04: "a broken rock
##   band, scree at its foot, along a natural line, no fake drop"): low crags and boulders along the line, the top broken,
##   gaps in stretches, tapering at free ends, scree strewn at their foot. Stands on the ground as it is: no face, no rise.
## - scree (rock): low loose stones strewn across the band, a bigger one now and then.
## - ruin_wall (stone, drawn as a band in open country: RoomSides.build_side()): the ruined Mannish wall models (a standing
##   run, a breach) along the line, 1 to 2.2 high, gaps, fallen masonry either side.
## - thorns (hedge): low, dense tangles of bramble and thorn scrub, two deep, each reaching into the next; a great one
##   the words call high or tall the hedgerow's own tall thicket.
## - brush (hedge): scattered low bushes and scrub, with gaps.
## - wood_edge (hedge): a line of trees with undergrowth and masses of wood scrub between their trunks, a log now and then.
## - fence (hedge): wooden post-and-rail sections laid end to end along the line, small bends where it wanders, a section
##   missing or leaning now and then; a gate in it is its WayObject's leaf (FIX.794).
## - bank (hedge): where the words say slope or bank (the user, 2026-10-04: "a grassy or earthen rise, no rock, height from
##   the words; the land still decides the real drop"): a soft mound strip in the two rooms' ground colour, laid on the
##   drawn ground along the line, its top uneven, gaps in stretches, tapering to nothing at free ends and openings; never
##   over a step between the floors, which is the land's, and no shadow (it is ground).
## `ctx["tall"]` (RoomBands.style_tall(), the words' `height`) scales each band's height. Every function is a function of
## ctx alone (RoomBands.band_body() may run on a worker thread): the kit only through BandKit.kit_mesh() and its kin,
## materials only as tokens.

## The names of the finer kinds the band dispatches on (ctx "style"; RoomBands.band_body() matches them, and C++ is handed them by
## NativeBandConfig.styles()). They are members of OverlaySchema.SIDE_KINDS (tests/side_kinds_smoke.gd).
const STYLE_CLIFF: String = "cliff"
const STYLE_RUIN_WALL: String = "ruin_wall"
const STYLE_FENCE: String = "fence"
const STYLE_SCREE: String = "scree"
const STYLE_CRAG: String = "crag"
const STYLE_BANK: String = "bank"
const STYLE_THORNS: String = "thorns"
const STYLE_BRUSH: String = "brush"
const STYLE_WOOD_EDGE: String = "wood_edge"
const RUIN_RUN: String = "desolation_models_ruin_wall_mannish_run"
const RUIN_BREACH: String = "desolation_models_ruin_wall_mannish_breach"
const RUIN_FALLEN: String = "ruins1219_fallen_masonry_blocks"
const RUIN_BREACHES: float = 0.35
const RUIN_FALLS: float = 0.3
const RUIN_LOW: float = 1.0
const RUIN_HIGH: float = 2.2
## The tall rocks of a cliff's face: the Nature Kit's crags.
const CLIFF_ROCKS: Array[String] = ["outcrop", "outcrop_b", "outcrop_c", "outcrop_d", "outcrop_f", "outcrop_g", "rock_tall",
	"grey_crag"]
## The tangles of a thorny side (NatureKit.HEDGE_MASSES).
const THORN_PIECES: Array[String] = ["scrub_thorn", "scrub_bramble", "scrub_mixed"]
## Its body: the brambly masses (full, so the line has no hole through it).
const THORN_BODIES: Array[String] = ["hedge_bramble", "hedge_mixed", "hedge_bramble"]
## How high a thorny side's tangle stands, times the words' height.
const THORNS_LOW := Vector2(0.9, 1.6)
## The fence's height, a man's chest, before the words' `height`.
const FENCE_HIGH: float = 1.25
## How far a fence bends off the band's line either way, by a field of the map, at most.
const FENCE_BEND: float = 1.1
## How far the ground must rise across a cliff's band, or the two rooms' floors stand apart, for its face to be drawn
## (the data writes a cliff only where the baked land steps; a room's floor may be settled level with its neighbour's
## all the same, and a face standing on level ground is what the user does not want): less, and it is the rock band.
const CLIFF_RISE: float = 1.0
## How far a fence leans with the ground at most.
const FENCE_LEAN: float = deg_to_rad(12.0)
## The crags of a crag's band (the kit's outcrops, drawn low) and how high they stand before the words' `height`: a low
## band, never a face.
const CRAG_ROCKS: Array[String] = ["outcrop", "outcrop_b", "outcrop_c", "outcrop_d", "outcrop_f", "outcrop_g", "grey_crag"]
const CRAG_HIGH := Vector2(0.7, 1.4)
## How high a bank's mound stands at its ridge before the words' `height` (RoomBands.style_tall(): low 0.65, high 1.4),
## at most; how far apart its rows are along the line, and how many points it has across.
const BANK_HIGH: float = 0.95
const BANK_STEP: float = 0.5
const BANK_COLUMNS: int = 8
## How far the ground may jump between two of the mound's neighbouring points before the strip leaves that cell out: a step
## between the floors (a face), which the land draws, not the bank.
const BANK_JUMP: float = 0.6
## How far the mound's rims are sunk into the ground, so that no seam shows between the strip and the floor.
const BANK_SINK: float = 0.06

## A cliff's band (see the class).
static func cliff(ctx: Dictionary) -> void:
	var key: String = str(ctx["key"]) + ":cliff"
	var tall: float = float(ctx.get("tall", 1.0))
	var pools := RandomNumberGenerator.new()
	pools.seed = (key + ":pools").hash()
	var crags: Array[String] = BandKit.kit_present(ctx, CLIFF_ROCKS)
	var round_rocks: Array[String] = BandKit.kit_present(ctx, BandGrowth.BAND_ROUND_ROCKS)
	var small: Array[String] = BandKit.kit_pool(ctx, "stones")
	# A body on a worker whose copy of the kit's table lacked a piece is made again with the table filled (RoomPlans
	# _again(), finish()) from this same ctx: it must find the style it was given. Falling back to the plain rock band
	# here (and writing "" over the style, as this did until 2026-10-05) drew every cliff a room built in steps first
	# met before its pieces were in the table as a plain rock band for good, where the room built at once drew the cliff
	# (instance_cache_smoke's cached != fresh by Bree's gate).
	if bool((ctx["out"] as Dictionary)["missed"]):
		return
	if crags.is_empty() or round_rocks.is_empty() or small.is_empty() or not land_rises(ctx):
		ctx["style"] = ""
		BandGrowth.band_rocks(ctx)
		BandGrowth.band_steep(ctx, bool(ctx["wooded"]))
		return
	var mine: Array[String] = [crags[pools.randi() % crags.size()]]
	mine.append(MapRoomView.pick_varied(pools, crags, mine[0]))
	mine.append(MapRoomView.pick_varied(pools, crags, mine[1]))
	var stones: Array[String] = [small[pools.randi() % small.size()]]
	stones.append(MapRoomView.pick_varied(pools, small, stones[0]))
	var tuft: String = NatureKit.FOOT_TUFTS[pools.randi() % NatureKit.FOOT_TUFTS.size()]
	var places: Array[float] = RoomBands.band_places(key, 1.2, 1.9)
	var last: String = ""
	for step: int in range(places.size()):
		var along: float = places[step]
		var gap: float = maxf(along - places[step - 1] if step > 0 else 0.0,
			places[step + 1] - along if step + 1 < places.size() else 0.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var piece: String = MapRoomView.pick_varied(rng, mine, last)
		last = piece
		var extra: float = rng.randf_range(0.8, 1.8) * tall
		var roll: float = rng.randf()
		var turn := Vector3(rng.randf_range(-0.07, 0.07), rng.randf_range(0.0, TAU), rng.randf_range(-0.07, 0.07))
		var upper_turn := Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(0.0, TAU), rng.randf_range(-0.09, 0.09))
		var upper_piece: String = mine[rng.randi() % mine.size()]
		var shade: int = (ctx["stone_shades"] as Array)[step % 2]
		var tone: Color = (ctx["tones"] as Array)[0 if roll < 0.7 else 1]
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var limits: Vector2 = RoomBands.band_limits(ctx, along)
		# Which way across the band the land is higher: the face stands on the lower ground and reaches over the higher.
		var near_x: float = clampf(band.x, limits.x, limits.y)
		var near_y: float = clampf(band.y, limits.x, limits.y)
		var ground_x: float = RoomBands.site_ground(ctx, RoomBands.band_at(ctx, along, near_x), true)
		var ground_y: float = RoomBands.site_ground(ctx, RoomBands.band_at(ctx, along, near_y), true)
		var high: float = maxf(ground_x, ground_y)
		var low_edge: float = near_x if ground_x < ground_y else near_y
		var high_edge: float = near_y if ground_x < ground_y else near_x
		var middle: float = (band.x + band.y) * 0.5
		var lower: float = lerpf(middle, low_edge, 0.3) + rng.randf_range(-0.45, 0.45)
		var here: float = RoomBands.site_ground(ctx, RoomBands.band_at(ctx, along, lower), true)
		var open: float = lerpf(0.55, 1.0, inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along)))
		# The face: from the lower ground over the higher, its top broken (a dip now and then, a crag standing up).
		var height: float = clampf(high - here + extra, 1.4 * tall, 7.5)
		if roll > 0.85:
			height *= 0.65
		elif roll < 0.12:
			height += 0.8 * tall
		height *= open
		var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
		if mesh == null:
			continue
		# Kept near its own shape: a crag pulled up far past it stood as a pillar.
		var width: float = clampf(maxf(gap + 0.5, height * 0.7), 1.5, 3.8)
		var fit: float = BandGrowth.band_fit(ctx, along, width * 1.1) / 1.1
		if fit < 0.8:
			continue
		var depth: float = clampf(width * rng.randf_range(0.65, 0.95), 1.0, maxf((band.y - band.x) * 0.7, 1.0))
		var face: Dictionary = RoomBands.band_piece(ctx, piece, "big", mesh, BandKit.token_shaded(mesh, shade, tone),
			Vector3(fit, minf(height, fit * 2.0) / 0.88, depth), turn, along, lower, RoomBands.MAX_BANK_LEAN * 0.5, 0.12)
		# Where the land rises further than the face reaches, a second crag on the higher ground, over it.
		var rest: float = high - here + extra * 0.5 - minf(height, fit * 2.0)
		var upper: Mesh = BandKit.kit_mesh(ctx, upper_piece)
		if face.is_empty() or rest < 0.6 or upper == null:
			continue
		var up_height: float = clampf(rest + extra * 0.5, 1.0, 3.6) * open
		var up_width: float = BandGrowth.band_fit(ctx, along, clampf(up_height * 0.9, 1.2, 3.0))
		if up_width < 0.8:
			continue
		RoomBands.band_piece(ctx, upper_piece, "big", upper, BandKit.token_shaded(upper, shade, tone),
			Vector3(up_width, up_height / 0.88, up_width * 0.8), upper_turn, along + rng.randf_range(-0.4, 0.4),
			lerpf(middle, high_edge, 0.45), RoomBands.MAX_BANK_LEAN * 0.5, 0.15)
	BandGrowth.band_rubble(ctx, pools, stones, round_rocks[0], tuft)

## Whether the land rises at a cliff's side (cliff()): the two rooms' floors CLIFF_RISE apart (ctx "floors_apart",
## RoomBands.build_band()), or the drawn ground across the band, from BAND_REACH one way of the line to the other, at the
## side's middle or a quarter either way.
static func land_rises(ctx: Dictionary) -> bool:
	if float(ctx.get("floors_apart", 0.0)) >= CLIFF_RISE:
		return true
	for along: float in [-Grid.SIZE * 0.25, 0.0, Grid.SIZE * 0.25]:
		var limits: Vector2 = RoomBands.band_limits(ctx, along)
		var near: float = RoomBands.site_ground(ctx, RoomBands.band_at(ctx, along, maxf(limits.x, -RoomBands.BAND_REACH)))
		var far: float = RoomBands.site_ground(ctx, RoomBands.band_at(ctx, along, minf(limits.y, RoomBands.BAND_REACH)))
		if absf(far - near) >= CLIFF_RISE:
			return true
	return false

## A scree's band (see the class): one to three loose stones at each place, across the band, in stretches.
static func scree(ctx: Dictionary) -> void:
	var key: String = str(ctx["key"]) + ":scree"
	var tall: float = float(ctx.get("tall", 1.0))
	var small: Array[String] = BandKit.kit_pool(ctx, "stones")
	var round_rocks: Array[String] = BandKit.kit_present(ctx, BandGrowth.BAND_ROUND_ROCKS)
	var boulders: Array[String] = BandKit.kit_pool(ctx, "boulders")
	if small.is_empty() or round_rocks.is_empty():
		BandGrowth.band_rocks(ctx)
		return
	var places: Array[float] = RoomBands.band_places(key, 0.7, 1.3)
	for step: int in range(places.size()):
		var along: float = places[step]
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var count: int = rng.randi_range(1, 3)
		var spot: Vector2 = RoomBands.band_map(ctx, RoomBands.band_at(ctx, along, 0.0))
		# Gaps in stretches, by a field of the map.
		if RoomHedges.hedge_noise(spot * 0.27 + Vector2(3.1, 9.3)) > 0.45:
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var open: float = lerpf(0.6, 1.0, inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along)))
		for i: int in range(count):
			var big: bool = i == 0 and not boulders.is_empty() and rng.randf() < 0.2
			var piece: String = boulders[rng.randi() % boulders.size()] if big \
				else small[rng.randi() % small.size()] if rng.randf() < 0.65 else round_rocks[rng.randi() % round_rocks.size()]
			var height: float = (rng.randf_range(0.8, 1.3) if big else rng.randf_range(0.25, 0.6)) * tall * open
			var width: float = height * rng.randf_range(1.3, 2.2)
			var across: float = rng.randf_range(band.x, band.y)
			var at: float = along + rng.randf_range(-0.5, 0.5)
			var turn := Vector3(rng.randf_range(-0.15, 0.15), rng.randf_range(0.0, TAU), rng.randf_range(-0.15, 0.15))
			if piece in RoomBands.BAND_FLAT and not RoomBands.band_flat_ok(ctx, at, across, 0.8):
				piece = round_rocks[0]
			var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
			if mesh == null:
				continue
			RoomBands.band_piece(ctx, piece, "boulder" if big else "rubble", mesh,
				BandKit.token_shaded(mesh, (ctx["stone_shades"] as Array)[i % 2], (ctx["tones"] as Array)[i % 2]),
				BandGrowth.rock_size(mesh, width, height, width * 0.85), turn, at, across, RoomMarks.MARK_SCREE_LEAN, 0.25)

## A crag's band (see the class): at each place along the line one low crag or boulder, its height broken (a dip now and
## then, one standing up), gaps in stretches by a field of the map; at its foot, on the side a field chooses, a few stones;
## then the band's scree (BandGrowth.band_rubble()).
static func crag(ctx: Dictionary) -> void:
	var key: String = str(ctx["key"]) + ":crag"
	var tall: float = float(ctx.get("tall", 1.0))
	var pools := RandomNumberGenerator.new()
	pools.seed = (key + ":pools").hash()
	var crags: Array[String] = BandKit.kit_present(ctx, CRAG_ROCKS)
	var boulders: Array[String] = BandKit.kit_pool(ctx, "boulders")
	var small: Array[String] = BandKit.kit_pool(ctx, "stones")
	var round_rocks: Array[String] = BandKit.kit_present(ctx, BandGrowth.BAND_ROUND_ROCKS)
	if crags.is_empty() or small.is_empty() or round_rocks.is_empty():
		BandGrowth.band_rocks(ctx)
		return
	# Two or three crags of the kit a side, and a boulder among them now and then.
	var mine: Array[String] = [crags[pools.randi() % crags.size()]]
	mine.append(MapRoomView.pick_varied(pools, crags, mine[0]))
	mine.append(MapRoomView.pick_varied(pools, crags, mine[1]))
	var tuft: String = NatureKit.FOOT_TUFTS[pools.randi() % NatureKit.FOOT_TUFTS.size()]
	var places: Array[float] = RoomBands.band_places(key, 1.3, 2.3)
	var last: String = ""
	for step: int in range(places.size()):
		var along: float = places[step]
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var boulder: bool = not boulders.is_empty() and rng.randf() < 0.3
		var piece: String = boulders[rng.randi() % boulders.size()] if boulder else MapRoomView.pick_varied(rng, mine, last)
		var roll: float = rng.randf()
		var height: float = rng.randf_range(CRAG_HIGH.x, CRAG_HIGH.y) * tall
		var width: float = rng.randf_range(1.1, 1.9)
		var jitter: float = rng.randf_range(-0.45, 0.45)
		var turn := Vector3(rng.randf_range(-0.08, 0.08), rng.randf_range(0.0, TAU), rng.randf_range(-0.08, 0.08))
		var tone: Color = (ctx["tones"] as Array)[0 if rng.randf() < 0.7 else 1]
		var shade: int = (ctx["stone_shades"] as Array)[step % 2]
		var foot_count: int = rng.randi_range(1, 3)
		var foot_seed: int = rng.randi()
		var depth_share: float = rng.randf_range(0.6, 0.9)
		var spot: Vector2 = RoomBands.band_map(ctx, RoomBands.band_at(ctx, along, 0.0))
		# Broken in stretches, by a field of the map, and where the ground is too steep for it (band_steep() plants that).
		if RoomHedges.hedge_noise(spot * 0.19 + Vector2(-14.3, 6.6)) > 0.42 or RoomBands.band_steep_at(ctx, along):
			continue
		# The top broken: a dip now and then, a crag standing up out of the line now and then.
		if roll < 0.15:
			height *= 0.55
		elif roll > 0.88:
			height += 0.35 * tall
		# Tapering towards an opening, a free end or the end of the part the words keep it to.
		var open: float = clampf(inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along)), 0.0, 1.0)
		if open < 0.15:
			continue
		height *= lerpf(0.45, 1.0, open)
		var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
		if mesh == null:
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var middle: float = (band.x + band.y) * 0.5 + jitter
		var fit: float = BandGrowth.band_fit(ctx, along, width)
		if fit < 0.8:
			continue
		var body: Dictionary = RoomBands.band_piece(ctx, piece, "boulder" if boulder else "big", mesh,
			BandKit.token_shaded(mesh, shade, tone), BandGrowth.rock_size(mesh, fit, height, fit * depth_share), turn, along,
			middle, RoomBands.MAX_BANK_LEAN * 0.5, 0.15)
		if body.is_empty():
			continue
		last = piece
		# Scree at its foot, on the side a field of the map chooses, in stretches.
		var foot := RandomNumberGenerator.new()
		foot.seed = foot_seed
		var towards: float = 1.0 if RoomHedges.hedge_noise(spot * 0.09 + Vector2(31.7, -2.2)) > 0.0 else -1.0
		var edge: float = float(body["across"]) + towards * float((body["half"] as Vector2).y)
		for i: int in range(foot_count):
			var stone: String = small[foot.randi() % small.size()] if foot.randf() < 0.7 \
				else round_rocks[foot.randi() % round_rocks.size()]
			var high: float = foot.randf_range(0.2, 0.5)
			var at: float = along + foot.randf_range(-0.9, 0.9)
			var across: float = edge + towards * foot.randf_range(0.0, 0.9)
			var stone_turn := Vector3(foot.randf_range(-0.15, 0.15), foot.randf_range(0.0, TAU), foot.randf_range(-0.15, 0.15))
			var spread: float = high * foot.randf_range(1.3, 2.0)
			if stone in RoomBands.BAND_FLAT and not RoomBands.band_flat_ok(ctx, at, across, 0.8):
				stone = round_rocks[0]
			var pebble: Mesh = BandKit.kit_mesh(ctx, stone)
			if pebble == null:
				continue
			RoomBands.band_piece(ctx, stone, "rubble", pebble, BandKit.token_shaded(pebble, shade, tone),
				BandGrowth.rock_size(pebble, spread, high, spread * 0.85), stone_turn, at, across, RoomMarks.MARK_SCREE_LEAN, 0.25)
	BandGrowth.band_rubble(ctx, pools, small, round_rocks[0], tuft)

## A bank's band (see the class): one mound strip along the band's line, laid on the drawn ground (RoomBands.site_ground()),
## BANK_STEP apart along it and BANK_COLUMNS across the middle of the band's range, rising from rims sunk in the ground to
## an uneven ridge that wanders either way of the middle; its height by slow and quick fields of the map, nothing in the
## gaps of a third field, tapering to nothing towards openings, free ends, a way's stretch, the end of its part and where
## the edge is steep. A cell where the ground jumps by BANK_JUMP between two neighbouring points (a face between the floors)
## is left out, so the bank never draws a slope over the land's own drop. Into ctx "out"."strips" ({points, colours,
## indices, material, role, ridge}), made into a mesh on the main thread (BandKit.band_flush()).
static func bank(ctx: Dictionary) -> void:
	var key: String = str(ctx["key"]) + ":bank"
	var tall: float = float(ctx.get("tall", 1.0))
	var tone: Color = ctx.get("ground_tone", Color("8a8a5c"))
	var normal: Vector3 = ctx["normal"]
	var across_axis: Vector3 = ctx["across_axis"]
	var lift: float = float(ctx["lift"])
	var edge_at: float = (normal * Grid.SIZE * 0.5).dot(across_axis)
	var into: float = -normal.dot(across_axis)
	# Where along the edge it may run: within the corner's curve (ends), the part the words keep it to and a free door's span.
	var ends: Vector2 = ctx.get("ends", Vector2(-INF, INF))
	var part: Vector2 = ctx.get("part", Vector2(-INF, INF))
	var span: Vector2 = ctx.get("span", Vector2(-INF, INF))
	var first: float = maxf(maxf(-Grid.SIZE * 0.5, ends.x), maxf(part.x, span.x))
	var final: float = minf(minf(Grid.SIZE * 0.5, ends.y), minf(part.y, span.y))
	if final - first < BANK_STEP * 2.0:
		return
	var rows: int = ceili((final - first) / BANK_STEP)
	var points := PackedVector3Array()
	var grounds := PackedFloat32Array()
	var colours := PackedColorArray()
	var heights := PackedFloat32Array()
	var ridge: Array[Transform3D] = []
	var depth: float = 0.0
	for row: int in range(rows + 1):
		var along: float = lerpf(first, final, float(row) / rows)
		var spot: Vector2 = RoomBands.band_map(ctx, RoomBands.band_at(ctx, along, 0.0))
		# Its height: a slow swell, a quicker unevenness over it, and gaps in stretches (key's own offset of the fields).
		var swell: float = lerpf(0.6, 1.15, clampf(RoomHedges.hedge_noise(spot * 0.17 + Vector2(8.3, -21.4)) * 0.8 + 0.5, 0.0, 1.0))
		var uneven: float = 1.0 + 0.14 * RoomHedges.hedge_noise(spot * 0.85 + Vector2(-3.7, 12.9))
		var gap: float = 1.0 - smoothstep(0.2, 0.45, RoomHedges.hedge_noise(spot * 0.12 + Vector2(19.1, 4.4)))
		var open: float = clampf(inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along)), 0.0, 1.0)
		var clear: float = 1.0
		for kept: Vector2 in ctx["gaps"]:
			clear = minf(clear, smoothstep(0.0, 1.2, maxf(kept.x - along, along - kept.y)))
		var height: float = BANK_HIGH * tall * swell * uneven * gap * smoothstep(0.0, 1.0, open) * clear
		if RoomBands.band_steep_at(ctx, along):
			height = 0.0
		# Across: the middle of the band's range, its ridge wandering a little either way of the middle.
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var limits: Vector2 = RoomBands.band_limits(ctx, along)
		var half: float = clampf((band.y - band.x) * 0.5, 0.9, 2.4)
		# Its middle swaying across the band by a field of its own, so its ridge never runs as a ruler line.
		var middle: float = (band.x + band.y) * 0.5 + RoomHedges.hedge_noise(spot * 0.33 + Vector2(17.7, -9.1)) * half * 0.6
		var low: float = maxf(middle - half, limits.x)
		var high: float = minf(middle + half, limits.y)
		var crest: float = 0.5 + 0.3 * RoomHedges.hedge_noise(spot * 0.45 + Vector2(-40.2, 2.8))
		var shade: float = 0.95 + 0.05 * RoomHedges.hedge_noise(spot * 0.5 + Vector2(5.5, 5.5))
		heights.append(height)
		for column: int in range(BANK_COLUMNS + 1):
			var t: float = float(column) / BANK_COLUMNS
			var rise: float = smoothstep(0.0, 1.0, t / crest if t < crest else (1.0 - t) / (1.0 - crest))
			var at: Vector3 = RoomBands.band_at(ctx, along, lerpf(low, high, t))
			var ground: float = RoomBands.site_ground(ctx, at, true)
			grounds.append(ground)
			var sink: float = BANK_SINK if column == 0 or column == BANK_COLUMNS else 0.0
			points.append(Vector3(at.x, ground + height * rise - sink - lift, at.z))
			var tint: float = shade * lerpf(0.93, 1.0, rise)
			colours.append(Color(tint, tint, tint))
			if height > 0.05:
				var off: float = at.dot(across_axis) - edge_at
				depth = maxf(depth, off if into > 0.0 else -off)
		if height > 0.15:
			var top: Vector3 = RoomBands.band_at(ctx, along, lerpf(low, high, crest))
			ridge.append(Transform3D(Basis(), Vector3(top.x, RoomBands.site_ground(ctx, top, true) + height - lift, top.z)))
	var indices := PackedInt32Array()
	var stride: int = BANK_COLUMNS + 1
	for row: int in range(rows):
		if heights[row] <= 0.04 and heights[row + 1] <= 0.04:
			continue
		for column: int in range(BANK_COLUMNS):
			var a: int = row * stride + column
			var b: int = a + 1
			var c: int = a + stride
			var d: int = c + 1
			var jump: float = maxf(maxf(absf(grounds[a] - grounds[b]), absf(grounds[c] - grounds[d])),
				maxf(absf(grounds[a] - grounds[c]), absf(grounds[b] - grounds[d])))
			if jump > BANK_JUMP:
				continue
			var box := AABB(points[a], Vector3.ZERO).expand(points[b]).expand(points[c]).expand(points[d])
			box.position.y += lift
			if RoomBands.band_blocked(ctx, box).has_area():
				continue
			# Wound clockwise as seen from above (Godot's front face), whichever way the side's axes run.
			if (points[b] - points[a]).cross(points[c] - points[a]).y < 0.0:
				indices.append_array(PackedInt32Array([a, b, c, b, d, c]))
			else:
				indices.append_array(PackedInt32Array([a, c, b, b, c, d]))
	if indices.is_empty():
		return
	var out: Dictionary = ctx["out"]
	out["depth"] = maxf(float(out["depth"]), depth)
	if not out.has("strips"):
		out["strips"] = []
	(out["strips"] as Array).append({"points": points, "colours": colours, "indices": indices,
		"material": BandKit.token_ground(tone), "role": "mound", "ridge": ridge, "key": key})

## A ruined wall's band (see the class): blocks of masonry end to end along the line, its top stepping by a field of
## the map, gaps in stretches, a fallen block beside it now and then.
static func ruin(ctx: Dictionary) -> void:
	var key: String = str(ctx["key"]) + ":ruin"
	var side: int = ctx["side"]
	var tall: float = float(ctx.get("tall", 1.0))
	var walls: Array[Mesh] = [BandKit.kit_mesh(ctx, RUIN_RUN), BandKit.kit_mesh(ctx, RUIN_BREACH)]
	var fallen_mesh: Mesh = BandKit.kit_mesh(ctx, RUIN_FALLEN)
	if walls.has(null) or fallen_mesh == null:
		BandGrowth.band_rocks(ctx)
		return
	var base_yaw: float = 0.0 if side % 2 == 1 else PI * 0.5
	var start := RandomNumberGenerator.new()
	start.seed = (key + ":start").hash()
	var along: float = -Grid.SIZE * 0.5 + start.randf_range(0.0, 0.4)
	var step: int = 0
	while along < Grid.SIZE * 0.5:
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		step += 1
		var wall: Mesh = walls[1 if rng.randf() < RUIN_BREACHES else 0]
		var box: AABB = wall.get_aabb()
		var along_z: bool = box.size.z > box.size.x
		var course: float = clampf(RoomHedges.hedge_noise(RoomBands.band_map(ctx, RoomBands.band_at(ctx, along, 0.0)) * 0.33 + Vector2(2.1, 4.4)) * 0.9 + 0.55, 0.15, 1.0)
		var height: float = lerpf(RUIN_LOW, RUIN_HIGH, course) * tall * rng.randf_range(0.9, 1.1) \
			* lerpf(0.7, 1.0, inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along)))
		var grown: float = height / box.size.y
		var length: float = (box.size.z if along_z else box.size.x) * grown
		var centre: float = along + length * 0.5
		along += length * rng.randf_range(1.0, 1.15)
		var spot: Vector2 = RoomBands.band_map(ctx, RoomBands.band_at(ctx, centre, 0.0))
		var shade: int = (ctx["stone_shades"] as Array)[step % 2]
		var tone: Color = (ctx["tones"] as Array)[0 if rng.randf() < 0.75 else 1]
		var turn := Vector3(0.0, base_yaw + (PI * 0.5 if along_z else 0.0) + (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.05, 0.05), 0.0)
		var limits: Vector2 = RoomBands.band_limits(ctx, centre)
		var across: float = clampf(rng.randf_range(-0.2, 0.2), limits.x + 0.4, maxf(limits.y - 0.4, limits.x + 0.4))
		var whole: bool = RoomHedges.hedge_noise(spot * 0.21 + Vector2(-5.3, 8.8)) <= 0.4 and rng.randf() >= 0.1
		if whole and BandGrowth.band_fit(ctx, centre, length) >= 0.9:
			RoomBands.band_piece(ctx, RUIN_RUN, "body", wall, BandKit.token_shaded(wall, shade, tone), box.size * grown, turn,
				centre, across, deg_to_rad(4.0), 0.06)
		if rng.randf() < RUIN_FALLS:
			var fallen_box: AABB = fallen_mesh.get_aabb()
			var fallen_grown: float = rng.randf_range(0.35, 0.6) / fallen_box.size.y
			var towards: float = -1.0 if rng.randf() < 0.5 else 1.0
			RoomBands.band_piece(ctx, RUIN_FALLEN, "rubble", fallen_mesh, BandKit.token_shaded(fallen_mesh, shade, tone),
				fallen_box.size * fallen_grown, Vector3(0.0, rng.randf_range(0.0, TAU), 0.0), centre + rng.randf_range(-0.8, 0.8),
				across + towards * rng.randf_range(0.9, 1.6), RoomBands.MAX_BANK_LEAN, 0.1)

## A thorny side's band (see the class).
static func thorns(ctx: Dictionary) -> void:
	var key: String = str(ctx["key"]) + ":thorns"
	var side: int = ctx["side"]
	var tall: float = float(ctx.get("tall", 1.0))
	var shades: Array = ctx["shades"]
	# A great line of thorns the words call high or tall (the High Hay of the Hedge-trail, 5055) is the hedgerow's own
	# thicket (BandGrowth.band_thicket()), tall masses; otherwise the tangle stands about chest high.
	if tall > 1.0:
		BandGrowth.band_thicket(ctx, false)
		return
	var heights: Vector2 = THORNS_LOW * tall
	var bodies: Array[String] = THORN_BODIES
	var places: Array[float] = RoomBands.band_places(key, 0.9, 1.5)
	for step: int in range(places.size()):
		var along: float = places[step]
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var spot: Vector2 = RoomBands.band_map(ctx, RoomBands.band_at(ctx, along, 0.0))
		var piece: String = bodies[rng.randi() % bodies.size()]
		var low_piece: String = THORN_PIECES[rng.randi() % THORN_PIECES.size()]
		var height: float = lerpf(0.9, 1.6, clampf(RoomHedges.hedge_noise(spot * 0.17 + Vector2(13.7, -2.9)) * 0.9 + 0.5, 0.0, 1.0)) \
			* rng.randf_range(0.85, 1.15) * tall
		var turn: Vector3 = RoomHedges.hedge_turn(side, rng, 0.08)
		var low_turn: Vector3 = RoomHedges.hedge_turn(side, rng, 0.06)
		var second: float = rng.randf()
		var towards: float = -1.0 if rng.randf() < 0.5 else 1.0
		var jitter: float = rng.randf_range(-0.4, 0.4)
		var asked: float = rng.randf_range(1.3, 2.2)
		var shift: float = rng.randf_range(-0.5, 0.5)
		var shade: int = shades[rng.randi() % shades.size()]
		if RoomBands.band_steep_at(ctx, along):
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		height *= lerpf(0.6, 1.0, inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along, false)))
		var mesh: Mesh = BandKit.kit_hedge(ctx, piece)
		if mesh == null:
			continue
		# As long as reaches into the next, so no way through is left between them (an impassable thicket).
		var gap: float = maxf(along - places[step - 1] if step > 0 else 0.0,
			places[step + 1] - along if step + 1 < places.size() else 0.0)
		var width: float = BandGrowth.band_fit(ctx, along, maxf(asked, gap + 1.4))
		if width < 0.7:
			continue
		var depth: float = clampf((band.y - band.x) * 0.55, 1.0, 2.2)
		var body: Dictionary = RoomBands.band_piece(ctx, piece, "body", mesh, BandKit.token_hedge(mesh, shade),
			Vector3(width, height / 0.85, depth), turn, along, (band.x + band.y) * 0.5 + jitter, RoomBands.MAX_HEDGE_LEAN, 0.15)
		# Left out (too deep for the band there, on a way's stretch): a narrower one in the band's middle, so the line of
		# thorns has no hole.
		if body.is_empty():
			body = RoomBands.band_piece(ctx, piece, "body", mesh, BandKit.token_hedge(mesh, shade),
				Vector3(width, height / 0.85, 1.0), turn, along, (band.x + band.y) * 0.5, RoomBands.MAX_HEDGE_LEAN, 0.15)
		# A second, lower tangle beside it at most places, so the thorns run deep and dense.
		if body.is_empty() or second > 0.85:
			continue
		var edge: float = float(body["across"]) + towards * float((body["half"] as Vector2).y)
		var room: float = ((band.y if towards > 0.0 else band.x) - edge) * towards
		var low: Mesh = BandKit.kit_hedge(ctx, low_piece)
		var long: float = BandGrowth.band_fit(ctx, along + shift, width * 0.85)
		if room < 0.3 or low == null or long < 0.6:
			continue
		var reach: float = clampf(room + 0.3, 0.8, 1.8)
		RoomBands.band_piece(ctx, low_piece, "fringe", low, BandKit.token_hedge(low, shade), Vector3(long, height * 0.65 / 0.85,
			reach), low_turn, along + shift, edge + towards * (reach * 0.5 - 0.3), RoomBands.MAX_HEDGE_LEAN, 0.15)

## A side of brush (see the class): low bushes and scrub, scattered across the band, with gaps in stretches.
static func brush(ctx: Dictionary) -> void:
	var key: String = str(ctx["key"]) + ":brush"
	var side: int = ctx["side"]
	var tall: float = float(ctx.get("tall", 1.0))
	var shades: Array = ctx["shades"]
	var leafy: Array[String] = BandKit.kit_present(ctx, NatureKit.HEDGE_LEAFY)
	var places: Array[float] = RoomBands.band_places(key, 1.0, 1.9)
	for step: int in range(places.size()):
		var along: float = places[step]
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var spot: Vector2 = RoomBands.band_map(ctx, RoomBands.band_at(ctx, along, 0.0))
		var scrub: bool = leafy.is_empty() or rng.randf() < 0.55
		var piece: String = NatureKit.HEDGE_SCRUB[rng.randi() % NatureKit.HEDGE_SCRUB.size()] if scrub \
			else leafy[rng.randi() % leafy.size()]
		var height: float = rng.randf_range(0.7, 1.4) * tall
		var width: float = rng.randf_range(1.0, 1.8)
		var pick: float = rng.randf()
		var at: float = along + rng.randf_range(-0.4, 0.4)
		var shade: int = shades[rng.randi() % shades.size()]
		var turn: Vector3 = RoomHedges.hedge_turn(side, rng, 0.06)
		if RoomHedges.hedge_noise(spot * 0.19 + Vector2(7.7, -3.1)) > 0.3 or RoomBands.band_steep_at(ctx, along):
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var across: float = lerpf(band.x + 0.4, band.y - 0.4, pick) if band.y - band.x > 0.8 else (band.x + band.y) * 0.5
		height *= lerpf(0.6, 1.0, inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, along, false)))
		if scrub:
			var mass: Mesh = BandKit.kit_hedge(ctx, piece)
			var long: float = BandGrowth.band_fit(ctx, at, width)
			if mass == null or long < 0.6:
				continue
			RoomBands.band_piece(ctx, piece, "fringe", mass, BandKit.token_hedge(mass, shade),
				Vector3(long, height / 0.85, long * 0.8), turn, at, across, RoomBands.MAX_HEDGE_LEAN, 0.12)
		else:
			var plant: Mesh = BandKit.kit_mesh(ctx, piece)
			if plant == null:
				continue
			var native: Vector3 = plant.get_aabb().size.max(Vector3.ONE * 0.01)
			var size: Vector3 = native * (height / native.y)
			if BandGrowth.band_fit(ctx, at, maxf(size.x, size.z)) < maxf(size.x, size.z):
				continue
			RoomBands.band_piece(ctx, piece, "fringe", plant, BandKit.token_shaded(plant, (ctx["stone_shades"] as Array)[0]),
				size, Vector3(0.0, turn.y, 0.0), at, across, RoomBands.MAX_HEDGE_LEAN, 0.1)

## A wood's edge (see the class): trees along the line, wood scrub between their trunks, undergrowth, a log now and then.
static func wood_edge(ctx: Dictionary, wooded: bool) -> void:
	var key: String = str(ctx["key"]) + ":wood"
	var side: int = ctx["side"]
	var tall: float = float(ctx.get("tall", 1.0))
	var shades: Array = ctx["shades"]
	var lands: Array = ctx["lands"]
	var high: bool = wooded or "MOUNTAINS" in lands
	var trees: Array[String] = BandKit.kit_present(ctx, BandGrowth.BAND_CONIFERS if high else BandGrowth.BAND_BROADLEAVES)
	var odd: Array[String] = BandKit.kit_present(ctx, BandGrowth.BAND_BROADLEAVES if high else BandGrowth.BAND_CONIFERS)
	var under: Array[String] = BandKit.kit_present(ctx, BandGrowth.BAND_UNDERGROWTH)
	if trees.is_empty():
		BandGrowth.band_thicket(ctx, true)
		return
	var places: Array[float] = RoomBands.band_places(key, 2.2, 3.6)
	var trees_tall: Vector2 = TreeHeights.span("side_band")
	for step: int in range(places.size()):
		var along: float = places[step]
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var piece: String = trees[rng.randi() % trees.size()] if odd.is_empty() or rng.randf() < 0.85 \
			else odd[rng.randi() % odd.size()]
		var height: float = lerpf(trees_tall.x, trees_tall.y, rng.randf()) * tall
		var yaw: float = rng.randf_range(0.0, TAU)
		var jitter: float = rng.randf_range(-1.0, 1.0)
		var mass_piece: String = NatureKit.HEDGE_WOOD[rng.randi() % NatureKit.HEDGE_WOOD.size()]
		var mass_height: float = rng.randf_range(1.1, 1.8) * tall
		var mass_width: float = rng.randf_range(1.6, 2.4)
		var mass_shift: float = rng.randf_range(-0.6, 0.6)
		var mass_turn: Vector3 = RoomHedges.hedge_turn(side, rng, 0.05)
		var under_roll: float = rng.randf()
		var under_piece: String = under[rng.randi() % under.size()] if not under.is_empty() else ""
		var under_size: float = rng.randf_range(0.6, 1.1)
		var under_at := Vector2(rng.randf_range(-1.0, 1.0), rng.randf())
		var log_roll: float = rng.randf()
		var log_piece: String = "log" if rng.randf() < 0.6 else "stump"
		var log_length: float = rng.randf_range(1.6, 2.4)
		if RoomBands.band_steep_at(ctx, along):
			continue
		var band: Vector2 = RoomBands.band_range(ctx, along)
		var open: float = RoomBands.band_open(ctx, along, false)
		height *= lerpf(0.7, 1.0, inverse_lerp(0.35, 1.0, open))
		var middle: float = (band.x + band.y) * 0.5 + jitter * minf(1.0, (band.y - band.x) * 0.3)
		var mesh: Mesh = BandKit.kit_mesh(ctx, piece)
		if mesh != null:
			var bounds: AABB = mesh.get_aabb()
			var drawn: Vector3 = bounds.size * (height / maxf(bounds.size.y, 0.01))
			var crown: float = maxf(drawn.x, drawn.z)
			if BandGrowth.band_fit(ctx, along, crown) >= crown * 0.8:
				RoomBands.band_piece(ctx, piece, "tree", mesh, null, drawn, Vector3(0.0, yaw, 0.0), along, middle, 0.0,
					0.1 / height, 0.3)
		# Between the trunks, a low mass of wood scrub, so the edge reads closed.
		var between: float = along + (places[step + 1] - along) * 0.5 if step + 1 < places.size() else along + 1.2
		var mass: Mesh = BandKit.kit_hedge(ctx, mass_piece)
		var long: float = BandGrowth.band_fit(ctx, between, mass_width)
		if mass != null and long >= 0.8:
			RoomBands.band_piece(ctx, mass_piece, "body", mass, BandKit.token_hedge(mass, shades[step % shades.size()]),
				Vector3(long, mass_height / 0.85, clampf((band.y - band.x) * 0.5, 1.0, 2.0)), mass_turn, between,
				(band.x + band.y) * 0.5 + mass_shift, RoomBands.MAX_HEDGE_LEAN, 0.15)
		if not under_piece.is_empty() and under_roll < 0.6:
			var plant: Mesh = BandKit.kit_mesh(ctx, under_piece)
			if plant != null:
				var native: Vector3 = plant.get_aabb().size.max(Vector3.ONE * 0.01)
				RoomBands.band_piece(ctx, under_piece, "undergrowth", plant, BandKit.token_kit(plant),
					native * (under_size / native.y), Vector3(0.0, yaw, 0.0), along + under_at.x,
					lerpf(band.x, band.y, under_at.y), RoomBands.MAX_HEDGE_LEAN, 0.05)
		if log_roll < 0.12:
			var wood: Mesh = BandKit.kit_mesh(ctx, log_piece)
			if wood != null:
				var native: Vector3 = wood.get_aabb().size.max(Vector3.ONE * 0.01)
				var size: Vector3 = Vector3(log_length, log_length * native.y / native.x, log_length * native.z / native.x) \
					if log_piece == "log" else native * (0.7 / native.y)
				RoomBands.band_piece(ctx, log_piece, "log", wood, BandKit.token_kit(wood), size,
					Vector3(0.0, (0.0 if side % 2 == 1 else PI * 0.5) + yaw * 0.1, 0.0), along - 1.0, middle + jitter * 0.5,
					RoomBands.MAX_BANK_LEAN, 0.2)

## A fence's band (see the class): its sections end to end on the band's line.
static func fence(ctx: Dictionary) -> void:
	var key: String = str(ctx["key"]) + ":fence"
	var side: int = ctx["side"]
	var tall: float = float(ctx.get("tall", 1.0))
	var mesh: Mesh = BandKit.kit_mesh(ctx, "fence")
	if mesh == null:
		BandGrowth.band_thicket(ctx, false)
		return
	var native: Vector3 = mesh.get_aabb().size.max(Vector3.ONE * 0.01)
	var base_yaw: float = 0.0 if side % 2 == 1 else PI * 0.5
	var start := RandomNumberGenerator.new()
	start.seed = (key + ":start").hash()
	var along: float = -Grid.SIZE * 0.5 + start.randf_range(0.0, 0.4)
	var step: int = 0
	while along < Grid.SIZE * 0.5:
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		step += 1
		var length: float = rng.randf_range(1.8, 2.3)
		var centre: float = along + length * 0.5
		along += length * rng.randf_range(0.97, 1.0)
		var roll: float = rng.randf()
		var turn := Vector3(rng.randf_range(-0.05, 0.05), base_yaw + rng.randf_range(-0.07, 0.07), rng.randf_range(-0.04, 0.04))
		var height: float = FENCE_HIGH * tall * rng.randf_range(0.92, 1.06)
		var spot: Vector2 = RoomBands.band_map(ctx, RoomBands.band_at(ctx, centre, 0.0))
		# A section missing now and then, more in stretches by a field of the map; another leaning, half fallen.
		if roll < 0.04 or RoomHedges.hedge_noise(spot * 0.23 + Vector2(11.1, -4.7)) > 0.62:
			continue
		if roll > 0.9:
			turn.z += 0.3 * (1.0 if roll > 0.95 else -1.0)
		var fit: float = BandGrowth.band_fit(ctx, centre, length)
		if fit < 0.8:
			continue
		var limits: Vector2 = RoomBands.band_limits(ctx, centre)
		# Off the band's line by a field of its own (bends of a few units), and each section set a hand's breadth in or out:
		# a farmer's fence, not a surveyor's.
		var bend: float = (RoomHedges.hedge_noise(spot * 0.29 + Vector2(-23.9, 6.1)) * FENCE_BEND + rng.randf_range(-0.2, 0.2)) \
			* inverse_lerp(0.35, 1.0, RoomBands.band_open(ctx, centre, false))
		var across: float = clampf(bend, limits.x + 0.3, maxf(limits.y - 0.3, limits.x + 0.3))
		RoomBands.band_piece(ctx, "fence", "fence", mesh, BandKit.token_kit(mesh),
			Vector3(fit * 1.03, height, clampf(native.z * height / native.y * 0.6, 0.18, 0.35)), turn, centre, across,
			FENCE_LEAN, 0.08)
