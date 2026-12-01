class_name RoomBands
extends RefCounted
## The closed sides of open country, moved out of MapRoomView (the architecture plan's phase 3): a side's band of growth or
## rock across the edge (build_band()) -- what it reads of the room and the map, the wandering line it follows, how far it
## runs into either room, and each of its pieces laid on the ground (band_piece()) --, its body (band_body(), a function of
## ctx alone that may run on a worker). Split in R4 of docs/tasks/optimize/PLAN.md: a side's accents and the run of a bank
## (RoomBorders), the kit's table and the batches (BandKit), and what grows or lies in a band (BandGrowth) are their own.
## Each function takes the room it builds in as `view`; what the room is built from (its catalogue, overlay and layout) is
## the view's RoomBuild for the length of build_map_room() (`view.room_build`, null otherwise). Callers call each module.

## What a closed side of open country is (build_band()), as the user asked of the thin lines drawn along the edges: "I do
## not like the separation lines we have right now. We probably should make them more blending in, more natural. If it's
## a bush preventing us to go, make it bigger, visible, covering all the path, be random and intruding into the territory
## of both rooms. If it's on the hillside like this, make it grow, with trees on the whole area of this down-flowing
## hillside. If it's rocks, place some bigger rocks here and there, make the path look not passable."
##
## How far a band's pieces reach from its line (band_line(); from the edge before Y.2b, and still on a side the line has
## not swung to) into either room, at most, as they are turned and leaned: short of where a
## way up or down stands clear of a natural side (RoomWays.WALL_NATURAL), since the room across builds its copy of the
## band without this room's ways. How deep it runs into each room, drawn along the edge from fields of the map, and how
## far its middle wanders either way of the edge.
const BAND_REACH: float = 2.6
## Its depth into a room runs from the least, where only its body stands (a thicket's core, a bank's boulders), to the
## most, by a slow field of the map and a quicker one over it, so that from above its outline wanders in stretches and
## bulges rather than running as a ruler line (the user, of the level hedge along the Hedge-trail, 5055: "less straight
## line and more natural").
const BAND_DEPTH := Vector2(0.7, 2.6)
const BAND_WANDER: float = 1.5
## How wide the clear way through a band is either side of an opening's middle (build_band()): a way out, a wide way
## on, and a door, whose posts the band comes up to; and how far from it the band thins to its fullest.
const BAND_GAP: float = 2.2
const BAND_WIDE_GAP: float = 4.2
const BAND_DOOR_GAP: float = 1.45
const BAND_THIN: float = 3.5
## How far past the cell's corner a band's piece may reach where the band ends there (band_piece()).
const BAND_END_OVER: float = 0.2
## How far a rocky shore reaches into its water from the edge, on the bank before it drops (band_shore()), and out over
## the edge onto the land beyond, which nobody builds.
const BAND_SHORE: float = 1.4
const BAND_SHORE_OUT: float = 0.8
## How round a band turns a corner into the next closed side of its kind (band_joins()): the radius of its curve, least
## and most, from a field at the corner, short of half a side so that a run of corners is one wave.
const BAND_FILLET := Vector2(5.5, 7.0)
## How much more of its height a leaning piece of a band is bedded at STEEP_BANK than on the level, from a slope of 0.1 on
## (band_piece()), drawn as much taller.
const BAND_SLOPE_BED: float = 0.15
## How far the ground falls across a band, from BAND_REACH on one side of the edge to BAND_REACH on the other, for its
## edge to be a hillside that trees grow on (band_hill_at()): on the Hermite ground (2026-09-30) a room's rise is spread
## over its width, so a hillside is a fall across the band rather than an edge steeper than STEEP_BANK. The Shire's
## wooded hillsides (2548, 7385) fall 1.6 to 2.3 across theirs; its hedges on gentler ground, 1.1 at most.
const BAND_HILL_DROP: float = 1.2
## What of a band casts a shadow: its body, its boulders and its trees; its fringe, stones, scrub and tufts are low
## enough that theirs is not worth its draws.
const BAND_SHADOWED: Array[String] = ["body", "boulder", "big", "tree", "hedge_tree", "outlier_tree"]
const BAND_FLAT: Array[String] = ["rock_flat", "grey_slab", "grey_boulder", "scree", "slab", "rock_small_flat", "rock_shelf",
	"slab_grass", "cathead_a", "rock_ledge", "rock_slice", "stones", "pebble_f", "pebble_g", "pebble_j"]

## A side of open country, built as one band of growth or rock across the edge rather than a line along it: it wanders,
## runs into both rooms by depths of its own (band_range()) and leaves no way through but its openings.
## - A hedge side on level or sloping ground is a thicket (band_thicket()): a body of tall masses of growth, each running
##   into the next, a lower fringe either side of it reaching further in here and less there, with gaps, outlying bushes
##   and now and then a small tree beyond it (band_outliers()), now and then a tree standing out of it.
## - A rock side is a bank of boulders (band_rocks()), a big one standing up out of it here and there, broken stones
##   strewn in clusters on both sides of it and a tuft now and then.
## - Where the ground at the edge is steeper than STEEP_BANK (band_steep()), a hedge side is a wooded slope: trees
##   standing upright across the band, scrub and ferns under them lying with the slope; a rock side a slope of round
##   boulders bedded in it, scrub between them and, below the mountains, a tree now and then. Where the ground falls
##   across the band by BAND_HILL_DROP without being so steep (band_hill_at()), the hillside's trees, scrub and ferns
##   stand over and round the band.
## A side with a way out (`opening`) or a door in it (`door`) keeps its way clear, BAND_GAP (BAND_WIDE_GAP for a wide way
## on, BAND_DOOR_GAP up to a door's posts) either side of `centre`, and the band thins and lowers towards it over
## BAND_THIN (band_open()), framing it; a free door's stretch (`half_span` either side of `centre`, build_side()) is
## banded only there. A long side's piece a cell long at full size (build_segments(), _piece) is the band of that cell's
## edge, as a room of one cell there would build it; the part of it on a room of several cells is laid only where that
## room has no way up or down and no space's footprint (band_clear_room()), the same from either side.
## What it puts on the other room's side of the edge stands on that room's ground (band_across(), ground_here()); it
## keeps off water, whichever room is wet, and off a room indoors; where nobody stands across, it keeps to this room.
## Every draw is seeded from the edge (edge_key()) and its fields read the map position, so both rooms build the same
## band and the window may show either copy (MapWindow.update_owners()); it is in the side's wall group and fades with
## the side, its trees hidden while it does (Chamber.update_wall_visibility()). Its line wanders off the edge (band_line(),
## TODO Y.2b); nothing reaches further than BAND_LINE_MOST from the edge (BAND_REACH either way of a line that has not
## swung that way), onto a way up or down against the side or onto a space's footprint (clear_for_hedge()). Drawn in
## batches, one MultiMeshInstance3D a piece and material (meta "band" the side's kind, "role" what the first of its
## pieces is, "placements" the transforms in the wall group's frame), the low pieces casting no shadow. False where it
## does not apply (a piece of a long side shorter or smaller than a cell, a room indoors or in a miniature, a cave's
## mouth, water with no land across), and the side is built as it was. A miniature's room of one cell drawn in the frame
## round it (MapLayout.realised()) builds its band as the room beside it does, on its level floor.
static func build_band(view: MapRoomView, surface: Node3D, side: int, kind: String, side_lift: float, opening: bool = false, door: bool = false,
		centre: float = 0.0, half_span: float = INF, reach: Dictionary = {}) -> bool:
	var clock: int = BuildClock.now()
	if reach.is_empty():
		reach = band_reach(view, side, kind, opening)
	if reach.is_empty():
		return false
	clock = BuildClock.lap(&"band.setup.across", clock)
	var normal: Vector3 = view.normals[side]
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	# Which way across the edge, along the map's axis, this room lies.
	var into: float = -normal.dot(across_axis)
	var across: Dictionary = reach["across"]
	var layout: MapLayout = view.room_build.layout if view.room_build != null else null
	var beside: Array = reach["beside"]
	var near_ok: bool = reach["near_ok"]
	var far_ok: bool = reach["far_ok"]
	var other_unit: bool = reach["other_unit"]
	var shore_only: bool = reach["shore_only"]
	# A way up or down standing against the side keeps its stretch and a margin (way_spans()).
	var gaps: Array[Vector2] = []
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if int(anchor.get("border", -1)) == side and view.segment == Transform3D.IDENTITY:
			var rect: Rect2 = RoomLayout.stairwell_rect(direction, anchor)
			var from: float = rect.position.x if side % 2 == 1 else rect.position.y
			var to: float = rect.end.x if side % 2 == 1 else rect.end.y
			gaps.append(Vector2(from - 0.8, to + 0.8))
	# The way through an opening, and the stretch a free door's piece is.
	var openings: Array[Vector2] = []
	if opening:
		var half: float = BAND_DOOR_GAP if door else BAND_WIDE_GAP if side < view.wide_sides.size() and view.wide_sides[side] else BAND_GAP
		openings.append(Vector2(centre - half, centre + half))
		gaps.append(openings[0])
	var span := Vector2(-INF, INF) if half_span == INF else Vector2(centre - half_span, centre + half_span)
	var key: String = view.edge_key(side) + ":" + kind + ":band"
	# The edge the band is laid into (band_done(), RoomBorders.shared_edges()), "" where it stays in the side.
	var edge: String = view.edge_key(side) if RoomBorders.shared_edges(view, side) != null else ""
	var cell: Vector3i = view.piece_cell()
	var origin := Vector2(cell.x * Grid.SIZE, -cell.y * Grid.SIZE)
	var looks := RandomNumberGenerator.new()
	looks.seed = (key + ":looks").hash()
	var shade: int = RoomHedges.hedge_shade(origin + Vector2(normal.x, normal.z) * Grid.SIZE * 0.5, looks)
	var shades: Array[int] = [shade, clampi(shade + (1 if looks.randf() < 0.5 else -1), 0, NatureKit.HEDGE_SHADES.size() - 1)]
	var stone_shades: Array[int] = [looks.randi() % view.SHADES.size(), looks.randi() % view.SHADES.size()]
	var foreign: Array[Rect2] = []
	if other_unit:
		band_foreign(view, side, str(beside[0]), foreign, gaps)
	var ctx: Dictionary = {"side": side, "kind": kind, "foreign": foreign, "normal": normal, "axis": axis, "across_axis": across_axis,
		"key": key, "edge": edge, "lift": side_lift, "gaps": gaps, "origin": origin, "openings": openings, "span": span,
		"high": ((BAND_SHORE if into > 0.0 else BAND_SHORE_OUT) if shore_only else BAND_REACH) if (near_ok if into > 0.0 else far_ok) else -0.15,
		"low": -((BAND_SHORE_OUT if into > 0.0 else BAND_SHORE) if shore_only else BAND_REACH) if (far_ok if into > 0.0 else near_ok) else 0.15,
		"near_ok": near_ok, "far_ok": far_ok,
		"shades": shades, "stone_shades": stone_shades,
		"across_room": str(beside[0]) if not beside.is_empty() else "",
		"tones": [RoomBorders.bank_tone(view, side, key, -1), RoomBorders.bank_tone(view, side, key + ":other", -1)]}
	ctx["shore"] = near_ok != far_ok or shore_only
	# What the side is, finer than its kind (TODO Y.10): the readings' `side_kinds` of either room, read first
	# (MapPresentation.side_style()); none, and the band is its kind's as before.
	var style: Dictionary = {} if view.room_build == null or shore_only \
		else MapPresentation.side_style(view.room_build.catalogue, view.room_build.overlay, view.id, side, beside, kind)
	ctx["style"] = str(style.get("kind", ""))
	ctx["tall"] = style_tall(style)
	# A bank (TODO Y.10) is laid in the ground's colour of the two rooms it lies in, alike from either.
	if ctx["style"] == "bank":
		var tone: Color = GroundEdges.ground_colour(view.room_build.catalogue, view.room_build.overlay, view.id)
		ctx["ground_tone"] = tone if beside.is_empty() \
			else tone.lerp(GroundEdges.ground_colour(view.room_build.catalogue, view.room_build.overlay, str(beside[0])), 0.5)
	ctx["floors_apart"] = absf(layout.ground.room_floor(str(beside[0])) - layout.ground.room_floor(view.id)) \
		if layout != null and not beside.is_empty() else 0.0
	clock = BuildClock.lap(&"band.setup.facts", clock)
	if layout != null:
		band_joins(view, ctx, layout, cell, beside)
	clock = BuildClock.lap(&"band.setup.joins", clock)
	# A side the words limit to a part of it (`along`) is banded there only, tapering towards its ends (band_open(),
	# band_piece()).
	ctx["part"] = style_part(style, side)
	band_line_setup(view, ctx, into, beside, shore_only)
	clock = BuildClock.lap(&"band.setup.line", clock)
	view.band_ends[side] = ctx.get("ends", Vector2(-INF, INF))
	# The country of both rooms, whichever builds the band, so both build it alike: wooded where both are wood or scrub and
	# one of them wood, or either is mountain.
	var lands: Array[String] = [view.terrain]
	lands.append(view.room_build.catalogue.field(str(beside[0]), "terrain", view.terrain) if not beside.is_empty() and view.room_build != null else view.terrain)
	ctx["lands"] = lands
	ctx["wooded"] = ("FOREST" in lands and lands.all(func(land: String) -> bool: return land in ["FOREST", "BRUSH"])) \
		or "MOUNTAINS" in lands
	band_site(view, ctx, across)
	clock = BuildClock.lap(&"band.setup", clock)
	# The body as a plan job (BandSite): a room built in steps (RoomPlans, the reach preload's rooms out of sight) leaves it to a
	# worker thread and lays its batches when it is made, where they would stand now; any other room has it made and lays it here.
	if RoomPlans.plan(view, BandSite.new(surface, ctx)):
		return true
	clock = BuildClock.lap(&"band.body", clock)
	band_done(view, surface, ctx)
	BuildClock.lap(&"band.done_flush", clock)
	return true

## Whether side `side` of `kind` bands at all, and how far (build_band(), SidePlan): {"across" (band_across()), "beside" (the rooms
## across), "near_ok" and "far_ok" (it runs into this room, into the room across), "other_unit" (the room across is of one cell),
## "shore_only" (a rocky shore on the water's own bank)}, or empty where it bands nothing (a piece of a long side shorter or smaller
## than a cell, a room indoors or drawn small, a cave's mouth, nowhere to lie).
static func band_reach(view: MapRoomView, side: int, kind: String, opening: bool) -> Dictionary:
	var drawn_small: bool = view.miniature and not (view.room_build != null and view.room_build.layout.realised(view.id)
		and RoomFacts.unit_room(view.room_build.layout, view.id))
	if not kind in ["rock", "hedge"] or (view.segment != Transform3D.IDENTITY and view._piece.is_empty()) or view.indoor or drawn_small \
			or not NatureKit.available():
		return {}
	if opening and side < view.mouth_sides.size() and view.mouth_sides[side]:
		return {}
	var across: Dictionary = band_across(view, side)
	var layout: MapLayout = view.room_build.layout if view.room_build != null else null
	var near_ok: bool = not view.terrain in RoomHedges.HEDGE_WET and (layout == null or RoomFacts.unit_room(layout, view.id) or band_clear_room(view, view.id))
	# Where somebody stands across whose ground is not read (a room of several cells, a bridge), the band runs on to its
	# side all the same, on this room's ground carried on; where nobody does, it keeps to this room. On a room of several
	# cells only where it has nothing the band must keep off (band_clear_room()).
	var beside: Array = []
	if not view._piece.is_empty():
		beside.assign(view._piece["rooms"])
	elif layout != null:
		beside = layout.beside(view.id, side)
	var far_ok: bool = not bool(across.get("wet", false)) and not bool(across.get("indoor", false)) and not beside.is_empty()
	var other_unit: bool = not beside.is_empty() and layout != null and RoomFacts.unit_room(layout, str(beside[0]))
	if far_ok and not other_unit and layout != null:
		var other: String = str(beside[0])
		far_ok = beside.size() == 1 and band_clear_room(view, other) and not view.room_build.catalogue.field(other, "terrain", "FIELD") in RoomHedges.HEDGE_WET \
			and not MapPresentation.is_indoor(view.room_build.catalogue, view.room_build.overlay, other)
	# A rock side of water with nobody across (a pool, a river through open land) is a rocky shore on the water's own
	# bank, BAND_SHORE deep, rather than a row of stones along the square edge of its cell.
	var shore_only: bool = not near_ok and not far_ok and band_shore(view, view.id, beside, kind)
	near_ok = near_ok or shore_only
	far_ok = far_ok or shore_only
	if not near_ok and not far_ok:
		return {}
	return {"across": across, "beside": beside, "near_ok": near_ok, "far_ok": far_ok, "other_unit": other_unit, "shore_only": shore_only}

## How much taller or lower than its kind's own a side the words call high or low stands (`height` of a `side_kinds`
## entry, TODO Y.10): low 0.65, high 1.4, a number as it is (0.4 to 2); 1 where they say nothing.
static func style_tall(style: Dictionary) -> float:
	var height: Variant = style.get("height", null)
	if height is float or height is int:
		return clampf(float(height), 0.4, 2.0)
	return 0.65 if str(height) == "low" else 1.4 if str(height) == "high" else 1.0

## The part of a side, along the band's axis (east along a north or south side, south along a west or east one), the
## words keep its finer kind to (`along` of a `side_kinds` entry, TODO Y.10): the half towards a compass way, or its
## end, the outer three tenths; the whole side where they say nothing (or name a way across it).
static func style_part(style: Dictionary, side: int) -> Vector2:
	var along: String = str(style.get("along", ""))
	var way: String = along.get_slice(" ", 0)
	if along.is_empty() or not way in (["west", "east"] if side % 2 == 1 else ["north", "south"]):
		return Vector2(-INF, INF)
	var reach: float = 0.0 if along.ends_with("half") else Grid.SIZE * 0.5 * 0.4
	return Vector2(-INF, -reach) if way in ["west", "north"] else Vector2(reach, INF)

## What a room's closed side is, finer than its coarse `kind` (TODO Y.10, MapPresentation.side_style()), as the band of
## the side reads it (build_band()): with the room or rooms across the side (a long side's piece's, or the layout's).
static func side_style(view: MapRoomView, side: int, kind: String) -> Dictionary:
	if view.room_build == null:
		return {}
	var beside: Array = view._piece["rooms"] if not view._piece.is_empty() else view.room_build.layout.beside(view.id, side)
	return MapPresentation.side_style(view.room_build.catalogue, view.room_build.overlay, view.id, side, beside, kind)

## Whether a room's side is open country a band may stand on in place of a wall (RoomSides.build_side(): a ruined wall,
## TODO Y.10): under the open sky, not a town's, a building's or a cave's, not indoors, no cave's rock on the side.
static func open_country(view: MapRoomView, side: int) -> bool:
	return view.sky == RoomSky.OPEN and not view.indoor and not view.terrain in ["CITY", "INDOORS", "TUNNEL", "CAVERN"] \
		and (side >= view.cave_sides.size() or view.cave_sides[side].is_empty()) and NatureKit.available()

## What a band's body reads of its room, kept in ctx (build_band()), so that the body (band_body()) is a function of ctx
## alone and may run on a worker thread: the ground of the side being built -- the room's relief and its edge eased to
## the land (GroundHeight.in_room()), where the side stands in the room (`segment`) and the ground of the room
## across (band_across()) --, what the band keeps off in this room (the spaces' footprints, the floor its ways up and
## down take), whether either room has a way up or down (band_hillside()), the kit's table (kit_mesh()), and where the
## body puts what it makes (ctx "out": the pieces in order, how far the band reaches into this room, and whether a body
## on a worker missed something of the kit).
static func band_site(view: MapRoomView, ctx: Dictionary, across: Dictionary) -> void:
	ctx["has_relief"] = view.ground_facts.has_relief()
	ctx["relief"] = view.ground_facts.relief
	ctx["land_edge"] = view.ground_facts.land_edge
	ctx["segment"] = view.segment
	ctx["across"] = {} if across.is_empty() else {"normal": ctx["normal"], "ground": across["ground"], "relief": across["relief"],
		"edge": across["edge"], "shift": across["shift"], "squash": across["squash"]}
	var own: Array[Rect2] = []
	own.append_array(view.kept_clear)
	for direction: String in view.vertical_exits:
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		if not anchor.is_empty():
			own.append(RoomLayout.stairwell_rect(direction, anchor))
	ctx["own_rects"] = own
	# Past the line onto the land (no room across): a room across builds the same band from its side, on its own floor,
	# and the two copies must stand alike (terrain_smoke), so there the room's ground stays the room's.
	ctx["beyond"] = beyond_ground(view, ctx["normal"]) if across.is_empty() else PackedFloat32Array()
	ctx["hill_mine"] = view.vertical_exits.is_empty()
	var theirs: bool = true
	var other: String = str(ctx.get("across_room", ""))
	if view.room_build != null and not other.is_empty():
		var exits: Dictionary = view.room_build.catalogue.exits_of(other)
		for direction: String in ["up", "down"]:
			theirs = theirs and not MapPresentation.visible_exit(exits.get(direction, {}))
	elif other.is_empty():
		theirs = false
	ctx["hill_theirs"] = theirs
	ctx["kit"] = view.plans.kit if view.plans != null else {}
	ctx["frozen"] = false
	ctx["out"] = fresh_out()

## Where BEYOND_ALONG and BEYOND_OUT lay the ground past the side's line read for a band (beyond_ground()): along the
## side every BEYOND_ALONG.y from BEYOND_ALONG.x to its negative, and out from the line at BEYOND_OUT.
const BEYOND_ALONG := Vector2(10.0, 2.0)
const BEYOND_OUT: Array[float] = [0.0, 1.0, 2.0, 3.2]

## The ground drawn past the side's line (`normal` its outward), as the pieces standing on the line stand on it
## (MapRoomView.foot_ground(), R.3 P3's lower-ground rule): the lower of this room's and the ground there, the room across
## or the land, on a lattice (BEYOND_ALONG, BEYOND_OUT) the body reads off the main thread (site_ground()). Empty where the
## map is not at hand.
static func beyond_ground(view: MapRoomView, normal: Vector3) -> PackedFloat32Array:
	var lattice := PackedFloat32Array()
	if view.room_build == null:
		return lattice
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var along: float = -BEYOND_ALONG.x
	while along <= BEYOND_ALONG.x + 0.001:
		for out: float in BEYOND_OUT:
			lattice.append(RoomGroundFrame.foot_ground(view, normal * (Grid.SIZE * 0.5 + out) + tangent * along))
		along += BEYOND_ALONG.y
	return lattice

## The lattice of beyond_ground() at `point` of the side's frame past its line, bilinear; NAN off it or with none.
static func beyond_at(ctx: Dictionary, point: Vector3) -> float:
	var lattice: PackedFloat32Array = ctx.get("beyond", PackedFloat32Array())
	if lattice.is_empty():
		return NAN
	var normal: Vector3 = ctx["normal"]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var out: float = point.dot(normal) - Grid.SIZE * 0.5
	var along: float = clampf((point.dot(tangent) + BEYOND_ALONG.x) / BEYOND_ALONG.y, 0.0, BEYOND_ALONG.x * 2.0 / BEYOND_ALONG.y - 0.001)
	var rows: int = BEYOND_OUT.size()
	var o: int = 0
	while o < rows - 2 and out > BEYOND_OUT[o + 1]:
		o += 1
	var fo: float = clampf((out - BEYOND_OUT[o]) / (BEYOND_OUT[o + 1] - BEYOND_OUT[o]), 0.0, 1.0)
	var a: int = floori(along)
	var fa: float = along - a
	var at := func(i: int, j: int) -> float: return lattice[i * rows + j]
	return lerpf(lerpf(at.call(a, o), at.call(a, o + 1), fo), lerpf(at.call(a + 1, o), at.call(a + 1, o + 1), fo), fa)

## A band's body (build_band()): its pieces, in order, into ctx "out". A function of ctx alone (band_site()): on the main
## thread for a room built at once, on a worker for a room built in steps (RoomPlans.work()).
static func band_body(ctx: Dictionary) -> void:
	var wooded: bool = ctx["wooded"]
	# The finer kinds the readings name (TODO Y.10): each its own band along the same wandering line.
	match str(ctx.get("style", "")):
		SideKindBands.STYLE_CLIFF:
			SideKindBands.cliff(ctx)
			return
		SideKindBands.STYLE_RUIN_WALL:
			SideKindBands.ruin(ctx)
			return
		SideKindBands.STYLE_FENCE:
			SideKindBands.fence(ctx)
			return
		SideKindBands.STYLE_SCREE:
			SideKindBands.scree(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_CRAG:
			SideKindBands.crag(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_BANK:
			SideKindBands.bank(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_THORNS:
			SideKindBands.thorns(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_BRUSH:
			SideKindBands.brush(ctx)
			BandGrowth.band_steep(ctx, wooded)
			return
		SideKindBands.STYLE_WOOD_EDGE:
			SideKindBands.wood_edge(ctx, wooded)
			BandGrowth.band_steep(ctx, wooded)
			return
	if str(ctx["kind"]) == "hedge":
		BandGrowth.band_thicket(ctx, wooded)
	else:
		BandGrowth.band_rocks(ctx)
	BandGrowth.band_steep(ctx, wooded)

## A band whose body is made (band_body()) into its room: how far it reaches into the room (band_depths), and its
## batches into the side's wall group (band_flush()), at `at` among its children. Main thread.
static func band_done(view: MapRoomView, surface: Node3D, ctx: Dictionary, at: int = -1) -> void:
	var side: int = ctx["side"]
	view.band_depths[side] = maxf(view.band_depths[side], float((ctx["out"] as Dictionary)["depth"]))
	var before: Dictionary = {}
	for child: Node in surface.get_children():
		before[child.get_instance_id()] = true
	BandKit.band_flush(view, surface, ctx, at)
	# The band is the edge's (EdgeLayer.adopt(), FEAT.132): its batches go to the edge's node, keyed when the band was set up (a band
	# laid later, RoomPlans.finish(), no longer reads what the room was built from).
	var edges: EdgeLayer = EdgeLayer.of(view) if not str(ctx.get("edge", "")).is_empty() else null
	if edges != null:
		var laid: Array[Node] = []
		for child: Node in surface.get_children():
			if not before.has(child.get_instance_id()):
				laid.append(child)
		edges.adopt(str(ctx["edge"]), view, side, surface, laid)

## How the band meets what lies beyond each end of its edge (build_band()), from the map alone, so every room building a
## piece of the same shape finds the same: where the closed side turns a corner into another of its kind and runs on no
## other way, the shape is one line round it, a curve (band_curve()) of a radius of its own (BAND_FILLET, from the corner's
## place) cutting the corner into the cell both sides bound, so that it swells into that cell and waves along a run of
## corners (a staircase, a U round a pocket) rather than meeting at right angles; this side draws its half, up to the
## curve's middle (ctx "ends"), the next side the other. Where it meets no other side of its kind, it tapers (band_open(),
## ctx "free_ends"). Where it runs straight on, or three or four sides meet, it runs to the corner as it is. `cell` is this
## room's cell the edge bounds, `beside` the room or rooms across.
static func band_joins(view: MapRoomView, ctx: Dictionary, layout: MapLayout, cell: Vector3i, beside: Array) -> void:
	var side: int = ctx["side"]
	var frame: StringName = layout.frame_of(view.id)
	var outward: Vector3i = Grid.OFFSETS[side]
	var other: Vector3i = cell + outward
	# Along the edge on the grid, as the band's `axis` runs: east for a north or south side, south for a west or east one.
	var run := Vector3i(1, 0, 0) if side % 2 == 1 else Vector3i(0, -1, 0)
	var into: float = -(ctx["normal"] as Vector3).dot(ctx["across_axis"])
	var kind: String = ctx["kind"]
	var fillets: Array[Dictionary] = []
	var free: Array[float] = []
	var ends := Vector2(-INF, INF)
	for e: int in [-1, 1]:
		var step: Vector3i = run * e
		var on: bool = band_closed(view, layout, frame, cell + step, other + step, side, kind)
		var here: bool = band_closed(view, layout, frame, cell, cell + step, band_side_of(step), kind)
		var there: bool = band_closed(view, layout, frame, other, other + step, band_side_of(step), kind)
		if not on and not here and not there:
			free.append(e * Grid.SIZE * 0.5)
		elif not on and here != there and bool(ctx["near_ok"] if here else ctx["far_ok"]):
			# The corner's point on the map, and its own radius from it.
			var corner: Vector2 = band_map(ctx, (ctx["normal"] as Vector3) * Grid.SIZE * 0.5 + (ctx["axis"] as Vector3) * (e * Grid.SIZE * 0.5))
			var radius: float = lerpf(BAND_FILLET.x, BAND_FILLET.y, clampf(RoomHedges.hedge_noise(corner * 0.37 + Vector2(3.3, 77.1)) * 0.8 + 0.5, 0.0, 1.0))
			fillets.append({"e": float(e), "radius": radius, "inner": into if here else -into})
			var cut: float = Grid.SIZE * 0.5 - radius * (1.0 - sqrt(0.5))
			if e < 0:
				ends.x = -cut
			else:
				ends.y = cut
	ctx["fillets"] = fillets
	ctx["free_ends"] = free
	ctx["ends"] = ends

## Whether `room`'s side with `beside` across it, of `kind`, is a rocky shore (build_band()): rock, the room water on
## the surface, nobody across.
static func band_shore(view: MapRoomView, room: String, beside: Array, kind: String) -> bool:
	if kind != "rock" or not beside.is_empty() or view.room_build == null:
		return false
	var land: String = view.room_build.catalogue.field(room, "terrain", "FIELD")
	return land in RoomHedges.HEDGE_WET and land != "UNDERWATER"

## The side of a cell facing a step to the next cell along the grid (band_joins()).
static func band_side_of(step: Vector3i) -> int:
	return Grid.OFFSETS.find(step)

## Whether the cells `a` and `b` (b across a's side `side`) of `frame` are two rooms, not both water, closed from each other
## by a side of `kind`, no way and no door through it, as both rooms have it (MapPresentation.boundary()), each a room a band
## may lie on (band_clear_room() for one of several cells): a side of the same shape (band_joins()).
static func band_closed(view: MapRoomView, layout: MapLayout, frame: StringName, a: Vector3i, b: Vector3i, side: int, kind: String) -> bool:
	var here: Array = layout.rooms_at(frame, a)
	var there: Array = layout.rooms_at(frame, b)
	# A rocky shore with nobody across (band_shore()) is a side of the shape as well.
	if here.size() == 1 and there.is_empty() or here.is_empty() and there.size() == 1:
		var room: String = str(here[0]) if not here.is_empty() else str(there[0])
		var facing: int = side if not here.is_empty() else (side + 2) % 4
		if not band_shore(view, room, [], kind) or MapPresentation.is_indoor(view.room_build.catalogue, view.room_build.overlay, room):
			return false
		var bound: Dictionary = MapPresentation.boundary(view.room_build.catalogue, view.room_build.overlay, room, facing, [])
		return str(bound["kind"]) == kind and not bool(bound["opening"]) and not bool(bound["door"])
	if here.size() != 1 or there.size() != 1 or str(here[0]) == str(there[0]):
		return false
	var wet: int = 0
	for pair: Array in [[str(here[0]), side, str(there[0])], [str(there[0]), (side + 2) % 4, str(here[0])]]:
		var room: String = pair[0]
		wet += 1 if view.room_build.catalogue.field(room, "terrain", "FIELD") in RoomHedges.HEDGE_WET else 0
		if wet == 2 or MapPresentation.is_indoor(view.room_build.catalogue, view.room_build.overlay, room):
			return false
		if not RoomFacts.unit_room(layout, room) and not band_clear_room(view, room):
			return false
		var bound: Dictionary = MapPresentation.boundary(view.room_build.catalogue, view.room_build.overlay, room, int(pair[1]), [pair[2]])
		if str(bound["kind"]) != kind or bool(bound["opening"]) or bool(bound["door"]):
			return false
	return true

## Where the band's line runs `along` its edge (band_joins(), band_line()): (how far off the edge, across it, as the
## band's across runs; how steeply that changes along it). The wandering line off the edge (band_line()), and where it
## rounds a corner into the next side the arc of the corner's radius from where it leaves the edge, into the cell both
## sides bound.
static func band_curve(ctx: Dictionary, along: float) -> Vector2:
	var fillet: Vector2 = band_fillet(ctx, along)
	if not ctx.has("line"):
		return fillet
	var step: float = 0.25
	return fillet + Vector2(band_line(ctx, along), (band_line(ctx, along + step) - band_line(ctx, along - step)) / (2.0 * step))

## The wandering line a natural band follows (TODO Y.2b, R.3; the user, 2026-10-02: "We should eliminate straight lines
## in the nature"): before, a band's body was laid round the cell's edge, and a long run of hedge or rock read as a
## ruler line from the overview camera (Y.2's capture b3-overview, the farmland near Fornost). Now the band's line leaves
## the edge, by the same wandering the room's floors and faces are cut along (TerrainFacts.cliff_noise(): sweeps of
## about 44, 7 and 3.6 units, no straight run of 6; and where a band faces the open land, the line the floor gives way
## to it along, TerrainFacts.edge_reach()), read off the map's point of the edge, so that both rooms of the edge and the
## edges before and after it along a run find the same line: one line over the run, no break at a cell's corner.
## - Between two rooms the band may lie in (band_range()), the line swings either way of the edge by up to
##   BAND_LINE_WANDER, into a room only as far as it may reach there: BAND_LINE_MOST from the edge, or a little past
##   BAND_REACH into a room with a way up or down (RoomWays.WALL_NATURAL), whose way the band keeps off.
## - Where the band lies on one side only (water, a room indoors or nobody across), the line runs into that side: by up
##   to BAND_LINE_ONE where the open land is across, a share of it by the land's own line, so that the band stands on the
##   floor's fraying edge rather than on the cell's straight one; by up to BAND_LINE_BY by water or a building.
## - Round a corner into the next side of its shape (band_joins()), the line comes back to the corner's curve, so that
##   the two sides' bands meet at its middle.
## Only the natural kinds (rock and hedge, the band's own: build_band()) wander; built boundaries -- walls, fences, a
## town's stone -- are not bands and keep the cell's straight line (RoomSides).
const BAND_LINE_WANDER: float = 1.6
const BAND_LINE_MOST: float = 4.8
const BAND_LINE_ONE: float = 2.2
## A one-sided band with water or a room indoors across: nearer the edge, where the water's own bank begins (the water is
## drawn BANK_LEAST in from the cells' line, wandering on its own) or the building stands.
const BAND_LINE_BY: float = 1.2
## How much of a one-sided band's line, facing the open land, is the land's own line (edge_reach()), at most.
const BAND_LINE_LAND: float = 0.5
## A rocky shore's line, either way.
const BAND_LINE_SHORE: float = 0.6
## Between two rooms whose floors stand this far apart, the line swings less, and from the most of it not at all.
const BAND_LINE_STEP := Vector2(0.6, 2.0)
## Over how far before a corner's curve the line comes back to it.
const BAND_LINE_TAPER: float = 3.0

## The band's line (band_line()) worked out for its edge into ctx "line" (build_band()), and how far either way of the
## edge the band may reach at most, along the map's axis across it (ctx "abs_low", "abs_high"; band_limits()), from the
## map alone, so both rooms find the same. `into` which way across the edge this room lies.
static func band_line_setup(view: MapRoomView, ctx: Dictionary, into: float, beside: Array, shore_only: bool) -> void:
	var near_ok: bool = ctx["near_ok"]
	var far_ok: bool = ctx["far_ok"]
	# Whether each room, this one and the one across, has a way up or down (MapRoomView.vertical_exits, from the map).
	var mine: bool = not view.vertical_exits.is_empty()
	var theirs: bool = false
	var other: String = str(ctx.get("across_room", ""))
	if view.room_build != null and not other.is_empty():
		var exits: Dictionary = view.room_build.catalogue.exits_of(other)
		for direction: String in ["up", "down"]:
			theirs = theirs or MapPresentation.visible_exit(exits.get(direction, {}))
	# The rooms on the across axis's plus and minus sides.
	var plus_ok: bool = near_ok if into > 0.0 else far_ok
	var minus_ok: bool = far_ok if into > 0.0 else near_ok
	var plus_ways: bool = mine if into > 0.0 else theirs
	var minus_ways: bool = theirs if into > 0.0 else mine
	var reach_plus: float = (BAND_LINE_MOST if not plus_ways else RoomWays.WALL_NATURAL) if plus_ok else float(ctx["high"])
	var reach_minus: float = (BAND_LINE_MOST if not minus_ways else RoomWays.WALL_NATURAL) if minus_ok else -float(ctx["low"])
	var line: Dictionary = {"mode": "two", "plus": 0.0, "minus": 0.0, "land": false}
	if shore_only:
		line["plus"] = BAND_LINE_SHORE
		line["minus"] = BAND_LINE_SHORE
		reach_plus = INF
		reach_minus = INF
	elif plus_ok and minus_ok:
		# Less where the two rooms' floors stand apart (a step or a face between them, GroundHeight.room_floor()): swung over
		# the step, the band's pieces stood on the one floor and over the other (the ground audit's check a).
		var calm: float = 1.0
		if view.room_build != null and not other.is_empty():
			var layout: MapLayout = view.room_build.layout
			calm = 1.0 - smoothstep(BAND_LINE_STEP.x, BAND_LINE_STEP.y, absf(layout.ground.room_floor(other) - layout.ground.room_floor(view.id)))
		line["plus"] = clampf(reach_plus - float(ctx["high"]), 0.0, BAND_LINE_WANDER) * calm
		line["minus"] = clampf(reach_minus + float(ctx["low"]), 0.0, BAND_LINE_WANDER) * calm
	else:
		line["mode"] = "one"
		var ways: bool = plus_ways if plus_ok else minus_ways
		var most: float = (BAND_LINE_ONE if beside.is_empty() else BAND_LINE_BY) if not ways else RoomWays.WALL_NATURAL - BAND_REACH
		line["plus"] = most if plus_ok else 0.0
		line["minus"] = most if minus_ok else 0.0
		line["land"] = beside.is_empty()
	ctx["abs_high"] = reach_plus
	ctx["abs_low"] = -reach_minus
	ctx["line"] = line
	# Either way of the line the band runs as far as it may reach from the edge there, no more: held to BAND_REACH either
	# way of a line that had swung into one room, its outline on the other side ran along that limit, a ruler line again
	# a unit or so off the edge (tests/variance_smoke.gd's outline).
	if not shore_only:
		if plus_ok:
			ctx["high"] = reach_plus
		if minus_ok:
			ctx["low"] = -reach_minus

## How far the band's line lies off its edge `along` it, along the map's axis across it (band_line_setup()): read off
## the map's point of the edge there, so both rooms and the edges along a run find the same. 0 where it has none.
static func band_line(ctx: Dictionary, along: float) -> float:
	var line: Dictionary = ctx.get("line", {})
	if line.is_empty():
		return 0.0
	var spot: Vector2 = band_map(ctx, (ctx["normal"] as Vector3) * Grid.SIZE * 0.5 + (ctx["axis"] as Vector3) * along)
	var wander: float = line_wander(spot)
	var off: float
	if str(line["mode"]) == "two":
		var swing: float = wander * 2.0 - 1.0
		off = swing * (float(line["plus"]) if swing > 0.0 else float(line["minus"]))
	else:
		var share: float = wander
		if bool(line["land"]):
			share = lerpf(wander, TerrainFacts.edge_reach(spot) / TerrainFacts.EDGE_WANDER, BAND_LINE_LAND)
		off = share * (float(line["plus"]) - float(line["minus"]))
	# Back to the edge at an opening's way through and at a free door's stretch's ends, where the way crosses the edge and a
	# door's frame stands on it (build_band()).
	var near: float = INF
	for gap: Vector2 in ctx.get("openings", []):
		near = minf(near, maxf(maxf(gap.x - along, along - gap.y), 0.0))
	var span: Vector2 = ctx.get("span", Vector2(-INF, INF))
	if span.x > -INF:
		near = 0.0
	if near < INF:
		off *= smoothstep(0.0, BAND_THIN + BAND_LINE_TAPER, near)
	# Back to the corner's curve before it (band_joins()), at whose middle the next side's band meets this one.
	for fillet: Dictionary in ctx.get("fillets", []):
		var e: float = fillet["e"]
		var radius: float = fillet["radius"]
		var leaves: float = Grid.SIZE * 0.5 - radius
		var middle: float = Grid.SIZE * 0.5 - radius * (1.0 - sqrt(0.5))
		off *= 1.0 - smoothstep(leaves - BAND_LINE_TAPER, middle, along * e)
	return off

## The band's line's wandering at the map's point `spot` of an edge, 0 to 1 (band_line(), RoomHedges.hedge_run()):
## the cliff's wandering (TerrainFacts.cliff_noise()), read elsewhere on the map at half its scale (sweeps of about 88,
## 14 and 7 units: at the cliff's own the line turned by up to 45 degrees within a few units, and the band's pieces,
## turned with it, stood across the band and were left out), and spread wider: the sum of its three sweeps keeps within
## about 0.12 of its middle, so the cliff's own 0.15 to 0.85 swung a band's line by under a unit.
static func line_wander(spot: Vector2) -> float:
	return smoothstep(0.3, 0.7, TerrainFacts.cliff_noise(spot * 0.5 + Vector2(-63.0, 29.0)))

## How far either way of the band's line `along` its edge it may run (ctx "low", "high"), held within how far either way
## of the edge it may reach at most (ctx "abs_low", "abs_high"; band_line_setup()) as the line wanders: (low, high).
static func band_limits(ctx: Dictionary, along: float) -> Vector2:
	var off: float = band_line(ctx, along)
	return Vector2(maxf(float(ctx["low"]), float(ctx.get("abs_low", -INF)) - off),
		minf(float(ctx["high"]), float(ctx.get("abs_high", INF)) - off))

## The corner's curve of the band's line (band_curve()): on the edge, but where it rounds a corner into the next side.
static func band_fillet(ctx: Dictionary, along: float) -> Vector2:
	for fillet: Dictionary in ctx.get("fillets", []):
		var e: float = fillet["e"]
		var radius: float = fillet["radius"]
		var inner: float = fillet["inner"]
		var past: float = (along - e * (Grid.SIZE * 0.5 - radius)) * e
		if past > 0.0:
			past = minf(past, radius * 0.999)
			var root: float = sqrt(radius * radius - past * past)
			return Vector2(inner * (radius - root), inner * e * past / root)
	return Vector2.ZERO

## The point of the band `along` its edge and `across` its line (band_curve()), off the line square to it, in the frame of
## the side being built.
static func band_at(ctx: Dictionary, along: float, across: float) -> Vector3:
	var curve: Vector2 = band_curve(ctx, along)
	var square: Vector2 = Vector2(-curve.y, 1.0).normalized()
	return (ctx["normal"] as Vector3) * Grid.SIZE * 0.5 + (ctx["axis"] as Vector3) * (along + square.x * across) \
		+ (ctx["across_axis"] as Vector3) * (curve.x + square.y * across)

## Whether a room of several cells lets a band lie on it (build_band()): it has no way up or down and no space's
## footprint standing in it, whose places the band would have to read in that room's frame. Asked alike by the room
## itself and by a room of one cell beside it, so both build the same band.
static func band_clear_room(view: MapRoomView, room: String) -> bool:
	if view.room_build == null:
		return false
	var exits: Dictionary = view.room_build.catalogue.exits_of(room)
	for direction: String in ["up", "down"]:
		if MapPresentation.visible_exit(exits.get(direction, {})):
			return false
	for facing: int in range(4):
		if not SpaceNesting.inner_footprint(view.room_build.layout, room, facing).is_empty():
			return false
	return true

## Where a point of the edge a band is laid along lies on the map, in room units (map_point() for a room of one cell): the
## band's cell (ctx "origin") and the point in it, so a room of several cells finds for its piece of a side the place the
## room of one cell across finds.
static func band_map(ctx: Dictionary, point: Vector3) -> Vector2:
	return (ctx["origin"] as Vector2) + Vector2(point.x, point.z)

## How full a band stands `along` its edge (build_band()): 1 away from an opening, down to 0.35 at the opening's edge over
## BAND_THIN, and at a free door's stretch's ends over half that, so that it thins and lowers towards the way through,
## framing it, and tapers off where it ends.
static func band_open(ctx: Dictionary, along: float, ends: bool = true) -> float:
	var near: float = INF
	for gap: Vector2 in ctx.get("openings", []):
		near = minf(near, maxf(maxf(gap.x - along, along - gap.y), 0.0) / BAND_THIN)
	var span: Vector2 = ctx.get("span", Vector2(-INF, INF))
	if span.x > -INF:
		near = minf(near, maxf(minf(along - span.x, span.y - along), 0.0) / (BAND_THIN * 0.5))
	# Where the shape ends, its closed side meeting no other of its kind (band_joins()), it tapers off.
	for end: float in ctx.get("free_ends", []) if ends else []:
		near = minf(near, absf(end - along) / (BAND_THIN * 1.2))
	# And towards the ends of the part of the side the words keep it to (`along`, TODO Y.10).
	var part: Vector2 = ctx.get("part", Vector2(-INF, INF))
	if ends and part.x > -Grid.SIZE * 0.5:
		near = minf(near, maxf(along - part.x, 0.0) / BAND_THIN)
	if ends and part.y < Grid.SIZE * 0.5:
		near = minf(near, maxf(part.y - along, 0.0) / BAND_THIN)
	if near == INF:
		return 1.0
	return lerpf(0.35, 1.0, smoothstep(0.0, 1.0, clampf(near, 0.0, 1.0)))

## The room across `side` whose ground a band reads (build_band()), where this room is a room of one cell (or a cell's
## piece of a long side), the room across one of the same frame, of one cell or of several, and it is not a bridge,
## whose ground is its deck: {"room", "ground" (its floor over this room's), "relief" (TerrainFacts.relief_of()), "shift"
## and "squash" (from the cell across to the room's own frame, ground_here()), "indoor", "wet"}; empty where there is
## none or the map is not at hand.
static func band_across(view: MapRoomView, side: int) -> Dictionary:
	if view.room_build == null:
		return {}
	var layout: MapLayout = view.room_build.layout
	# A piece of a long side a cell long (_piece) reads the room of one cell across that cell as the cell's own would.
	var beyond: Array = view._piece["rooms"] if not view._piece.is_empty() else layout.beside(view.id, side)
	if beyond.size() != 1 or not (RoomFacts.unit_room(layout, view.id) or not view._piece.is_empty()):
		return {}
	var other: String = str(beyond[0])
	var cell: Vector3i = view.piece_cell()
	if layout.frame_of(other) != layout.frame_of(view.id):
		return {}
	# A fall (a deathtrap) is never drawn: what lies across is the land in its cell (MapRoomView.foot_ground()), not its
	# floor. Read as a room, the stones of the rock beside Bottom of a Crevice (15252) hung 0.4 to 1.0 over the land.
	if layout.deathtrap(other):
		return {}
	# A room of several cells across, drawn at full size and clear for a band (band_clear_room()), is read at the cell
	# across as its own piece of the side reads itself there (build_segments(): its ground stretched over its rectangle),
	# so that both rooms build the same band: read as this room's ground carried on, the pieces the ground leans or holds
	# to the band's reach would stand differently from either side.
	var there_cell: Vector3i = cell + Grid.OFFSETS[side]
	var shift := Vector2.ZERO
	var squash := Vector2.ONE
	if not RoomFacts.unit_room(layout, other):
		var rect: Rect2 = layout.rect_of(other)
		if not is_equal_approx(RoomFacts.room_scale(layout, other), 1.0) or not band_clear_room(view, other) \
				or not rect.has_point(Vector2(there_cell.x, there_cell.y)):
			return {}
		var centre: Vector2 = rect.get_center()
		shift = Vector2((there_cell.x - centre.x) * Grid.SIZE, -(there_cell.y - centre.y) * Grid.SIZE)
		squash = Vector2(1.0 / rect.size.x, 1.0 / rect.size.y)
	elif layout.cell_of(other) != there_cell:
		return {}
	for prop: String in view.room_build.overlay.room_props(view.room_build.catalogue, other):
		if MapOverlay.is_span(RoomProps.kind_of(prop)):
			return {}
	var indoors: bool = MapPresentation.is_indoor(view.room_build.catalogue, view.room_build.overlay, other)
	# A miniature's room drawn in the frame round it (MapLayout.realised()) is built level (MapTerrain, MapWindow): read
	# so. Left out, the room beside it carried its own ground over the edge where the realised room's copy of the band
	# stood on level ground, and the two copies differed (15819 and 15820 beside the realised 103124).
	var relief: PackedFloat32Array = PackedFloat32Array() if layout.realised(other) \
		else TerrainFacts.relief_of(view.room_build.catalogue, other, not indoors)
	# Its ground as it is drawn: eased down to the land near it in steep country (TerrainFacts.land_edge(), R.2 L4-A).
	var edge: PackedFloat32Array = PackedFloat32Array() if layout.realised(other) or indoors \
		else TerrainFacts.land_edge(view.room_build.catalogue, other)
	if relief.is_empty() and not edge.is_empty():
		relief = TerrainFacts.flat_relief(view.room_build.catalogue, other)
	return {"room": other, "ground": layout.ground.room_floor(other) - layout.ground.room_floor(view.id), "relief": relief, "edge": edge, "indoor": indoors, "shift": shift, "squash": squash,
		"wet": view.room_build.catalogue.field(other, "terrain", "FIELD") in RoomHedges.HEDGE_WET}

## What of the room across `side`, `other`, a band keeps off as this room's own (clear_for_hedge(), build_band()), so that
## both rooms build it alike: the floor its ways up and down take, and the footprints of the spaces standing in it, in
## this room's frame, into `rects`; the stretch along the edge a way standing against the side takes, into `gaps`.
static func band_foreign(view: MapRoomView, side: int, other: String, rects: Array[Rect2], gaps: Array[Vector2]) -> void:
	if view.room_build == null:
		return
	var shift: Vector2 = Vector2(view.normals[side].x, view.normals[side].z) * Grid.SIZE
	var exits: Dictionary = view.room_build.catalogue.exits_of(other)
	var ways: Array[String] = []
	for direction: String in ["up", "down"]:
		if MapPresentation.visible_exit(exits.get(direction, {})):
			ways.append(direction)
	if not ways.is_empty():
		var theirs: Dictionary = RoomLayout.resolve(view.room_build.catalogue, view.room_build.overlay, other, ways)
		for direction: String in ways:
			var anchor: Dictionary = theirs.get("exit:" + direction, {})
			if anchor.is_empty():
				continue
			var rect: Rect2 = RoomLayout.stairwell_rect(direction, anchor)
			rect.position += shift
			rects.append(rect)
			if int(anchor.get("border", -1)) == (side + 2) % 4:
				var from: float = rect.position.x if side % 2 == 1 else rect.position.y
				var to: float = rect.end.x if side % 2 == 1 else rect.end.y
				gaps.append(Vector2(from - 0.8, to + 0.8))
	for facing: int in range(4):
		var inner: Dictionary = SpaceNesting.inner_footprint(view.room_build.layout, other, facing)
		if not inner.is_empty():
			var at: Vector2 = inner["at"]
			var size: Vector2 = inner["size"]
			rects.append(Rect2(Vector2(at.x - size.x * 0.5, -at.y - size.y * 0.5) + shift, size))

## Where a band's pieces stand along the edge (build_band()), `key` its: from one end to the other, `low` to `high` apart.
static func band_places(key: String, low: float, high: float) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":pitch").hash()
	var places: Array[float] = []
	var at: float = -Grid.SIZE * 0.5 + rng.randf_range(0.0, low * 0.5)
	while at <= Grid.SIZE * 0.5:
		places.append(at)
		at += rng.randf_range(low, high)
	return places

## How far across the edge a band runs `along` it (build_band()), as (from, to) along the map's axis across it: its
## middle wanders either way of the edge by a field of the map (BAND_WANDER), and it runs into each room by a depth of its
## own (band_depth()), so that it reaches further into one room here and into the other there, in stretches: here only
## its body, there out to BAND_REACH. Narrower and nearer the edge towards an opening (band_open()). Where one side is not
## the band's, all of it lies on the other.
static func band_range(ctx: Dictionary, along: float) -> Vector2:
	var spot: Vector2 = band_map(ctx, band_at(ctx, along, 0.0))
	var open: float = band_open(ctx, along)
	var middle: float = clampf(RoomHedges.hedge_noise(spot * 0.11) * 1.8, -1.0, 1.0) * BAND_WANDER * open
	var ahead: float = band_depth(spot, Vector2(-17.9, 41.3)) * open
	var behind: float = band_depth(spot, Vector2(53.1, -8.7)) * open
	var limits: Vector2 = band_limits(ctx, along)
	var low: float = limits.x
	var high: float = limits.y
	# On one side only (a shore, water across): off the water's edge by as much as a field says here, so that it does not
	# follow the square edge of the water's cell (the user, of the Withywindle and the Hidden Pool: "way too square rocks
	# and edges").
	var shore: float = clampf(RoomHedges.hedge_noise(spot * 0.13 + Vector2(5.1, 9.7)) * 1.6 + 0.35, 0.0, 1.3) * open
	if high < 0.0:
		return Vector2(maxf(high - shore - (ahead + behind) * 0.75, low), maxf(high - shore, low + 0.6))
	if low > 0.0:
		return Vector2(minf(low + shore, high - 0.6), minf(low + shore + (ahead + behind) * 0.75, high))
	# However it wanders, some way into each room: past the edge, which lies off the band's line as far as the line wanders
	# from it (band_line()).
	var least: float = BAND_DEPTH.x * open
	var edge: float = -band_line(ctx, along)
	return Vector2(maxf(-band_soft(-minf(middle - behind, minf(-least, edge - least)), -low), low),
		minf(band_soft(maxf(middle + ahead, maxf(least, edge + least)), high), high))

## A band's depth `depth` eased towards the most it may reach, `most` (band_range()), rather than cut at it: cut, every
## stretch deeper than that ran along the one line at the band's reach, straight as a ruler.
static func band_soft(depth: float, most: float) -> float:
	var knee: float = most * 0.68
	if depth <= knee or most <= knee:
		return depth
	return knee + (most - knee) * tanh((depth - knee) / (most - knee))

## How deep a band runs into one room at `spot` on the map (band_range()), `shift` that room's own offset of the fields:
## a slow field, over about eight units, and a quicker one over it, between BAND_DEPTH's least and most.
static func band_depth(spot: Vector2, shift: Vector2) -> float:
	var slow: float = RoomHedges.hedge_noise(spot * 0.085 + shift)
	var quick: float = RoomHedges.hedge_noise(spot * 0.29 + shift * 1.7)
	return lerpf(BAND_DEPTH.x, BAND_DEPTH.y, clampf(0.45 + slow * 0.9 + quick * 0.75, 0.0, 1.0))

## Whether the ground round the edge `along` it is steeper than STEEP_BANK, as both rooms read it (band_across()): on the
## edge, or one or two units either side of it on the band's ground, since where both rooms' ground rises from the edge,
## a fold between two slopes, the slope across the edge itself reads level, and a hill may rise out of the band.
static func band_steep_at(ctx: Dictionary, along: float) -> bool:
	var edge: Vector3 = band_at(ctx, along, 0.0)
	var across_axis: Vector3 = ctx["across_axis"]
	var limits: Vector2 = band_limits(ctx, along)
	for across: float in [0.0, -1.0, 1.0, -2.0, 2.0]:
		if across != 0.0 and (across < limits.x or across > limits.y):
			continue
		if site_slope(ctx, band_at(ctx, along, across), ctx["axis"], across_axis).length() > STEEP_BANK:
			return true
	# Or the ground rises or falls across the band as steeply, all told.
	for across: float in [-2.4, 2.4]:
		if across >= limits.x and across <= limits.y \
				and absf(site_ground(ctx, band_at(ctx, along, across)) - site_ground(ctx, edge)) / 2.4 > STEEP_BANK * 0.8:
			return true
	return false

## Whether a flat stone may lie at `across` the edge `along` it (band_piece() leaves one out past SLOPED_BANK): the ground
## no steeper than that there, nor within `spread` either way across and half of it along, where the piece may be moved
## as it is held within the band. The caller chooses a round stone where not.
static func band_flat_ok(ctx: Dictionary, along: float, across: float, spread: float = 1.2) -> bool:
	for offset: Vector2 in [Vector2.ZERO, Vector2(0.0, -spread), Vector2(0.0, spread), Vector2(-spread * 0.5, 0.0),
			Vector2(spread * 0.5, 0.0), Vector2(0.0, -spread * 0.5), Vector2(0.0, spread * 0.5)]:
		var limits: Vector2 = band_limits(ctx, along + offset.x)
		var at: float = clampf(across + offset.y, limits.x, limits.y)
		if site_slope(ctx, band_at(ctx, along + offset.x, at), ctx["axis"], ctx["across_axis"]).length() > SLOPED_BANK - 0.02:
			return false
	return true

## Whether the edge `along` it is a hillside (band_steep()): steep there (band_steep_at()), or the ground falls across the
## band by BAND_HILL_DROP or more, from BAND_REACH on one side of the edge to BAND_REACH on the other, whether or not the
## band lies on both.
static func band_hill_at(ctx: Dictionary, along: float) -> bool:
	if band_steep_at(ctx, along):
		return true
	return absf(site_ground(ctx, band_at(ctx, along, BAND_REACH)) - site_ground(ctx, band_at(ctx, along, -BAND_REACH))) >= BAND_HILL_DROP

## One piece of a band (build_band()): `mesh`, drawn `size` (along the edge, high, across it, in its own frame before
## `turn`, Euler angles) at `along` the edge and `across` it, along the map's axes. Leaning with the ground by at most
## `lean` (upright with none), held within the band's reach either way of the edge as it is turned and leaned, and left
## out where it would stand on a way's stretch or a space's footprint. Its base on the lowest ground under it (over its
## own extent, or `foot` either way of its middle, a tree's trunk), nowhere off it, sunk by `bed` of its height and as
## much again as it is tipped. One that leans is bedded deeper the steeper the ground under it, by up to BAND_SLOPE_BED
## more of its height at STEEP_BANK, and drawn taller by that and by what its base sinks under the ground's highest, under
## its middle or at its reach round it (FIX.178; the middle alone before), where
## it leans less than the ground falls, so that it stands as high over the ground on a slope as on the level (the
## Hermite ground of 2026-09-30 spreads a room's rise over its whole width, so a band stands on a slope more often than
## not). A flat stone (BAND_FLAT) on ground steeper than SLOPED_BANK is left out: its caller chooses a round one there
## (band_flat_ok()). Where it stands ({"along", "across", "height" over the ground, "half" its extents along and
## across}), or nothing where it was left out.
static func band_piece(ctx: Dictionary, piece: String, role: String, mesh: Mesh, material: Variant, size: Vector3, turn: Vector3,
		along: float, across: float, lean: float, bed: float, foot: float = -1.0) -> Dictionary:
	if mesh == null or material == null and not role in ["tree", "outlier_tree"]:
		return {}
	# Where the band turns round a corner into the next side (band_curve()), this side's share of it ends.
	var ends: Vector2 = ctx.get("ends", Vector2(-INF, INF))
	if along < ends.x or along > ends.y:
		return {}
	# Only on the part of the side the words keep the band to (`along`, TODO Y.10).
	var part: Vector2 = ctx.get("part", Vector2(-INF, INF))
	if along < part.x or along > part.y:
		return {}
	var normal: Vector3 = ctx["normal"]
	var axis: Vector3 = ctx["axis"]
	var across_axis: Vector3 = ctx["across_axis"]
	var bounds: AABB = mesh.get_aabb()
	# Turned with the band's line where it curves.
	var curve: Vector2 = band_curve(ctx, along)
	turn.y += atan(curve.y) * (1.0 if int(ctx["side"]) % 2 == 0 else -1.0)
	var shape := Basis.from_euler(turn) * Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
	var at: Vector3 = band_at(ctx, along, across)
	var spread: AABB = Transform3D(shape, Vector3.ZERO) * bounds
	var half := Vector2(maxf(-spread.position.dot(axis), spread.end.dot(axis)),
		maxf(-spread.position.dot(across_axis), spread.end.dot(across_axis)))
	var up := Vector3.UP
	var reach: Vector2 = half * 0.8 if foot < 0.0 else Vector2(foot, foot)
	if lean > 0.0:
		var slope: Vector3 = site_slope(ctx, at, axis, across_axis, clampf(minf(half.x, half.y), 0.3, 1.0))
		up = slope_up(slope, lean)
		# Its base on the ground over less of its extent the steeper the slope, down to half of it at STEEP_BANK: the rest
		# is bedded in (so its lowest side on a steep slope does not drag it under).
		if foot < 0.0:
			reach = half * lerpf(0.8, 0.5, smoothstep(SLOPED_BANK, STEEP_BANK, slope.length()))
		# Bedded by the slope, continuously, and drawn taller by that and by what its base sinks where it leans less than
		# the ground falls, so that it keeps the height over the ground it has on the level.
		var deeper: float = BAND_SLOPE_BED * smoothstep(0.1, STEEP_BANK, slope.length())
		# What it sinks under the highest of the ground under its middle and round it, where the burial check below reads the
		# ground (`clear`): on a hillside across the band its uphill side buried a boulder whose middle stood clear, and the
		# band's boulder was left out or stood under half a unit over the ground there, a way through the rock band where
		# Y.1's readings steepened the land (78d06d507; Grassy Field 2548 east, Bottom of a Ravine 113164 west, FIX.178).
		var highest: float = site_ground(ctx, at, true)
		for offset: Vector3 in [axis * reach.x, -axis * reach.x, across_axis * reach.y, -across_axis * reach.y]:
			highest = maxf(highest, site_ground(ctx, at + offset, true))
		var sinks: float = maxf(highest - site_base(ctx, at, up, reach.x, reach.y, axis, across_axis), 0.0)
		var tall: float = (Transform3D(Basis(Quaternion(Vector3.UP, up)) * shape, Vector3.ZERO) * bounds).size.y
		var stretch: float = clampf((tall * (1.0 - bed) + sinks) / maxf(tall * (1.0 - bed - deeper), 0.01), 1.0, 1.6)
		bed += deeper
		size.y *= stretch
		shape = Basis.from_euler(turn) * Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
	var basis: Basis = Basis(Quaternion(Vector3.UP, up)) * shape
	var turned: AABB = Transform3D(basis, Vector3.ZERO) * bounds
	# Deeper, as it is leaned, than the band may be here (one side of the edge only, where the other is water or nobody's):
	# drawn smaller, down to three fifths.
	var limits: Vector2 = band_limits(ctx, along)
	var room: float = limits.y - limits.x
	var deep: float = turned.size.dot(across_axis) * 1.05
	# Turned first to lie along the edge, the narrower of its ways across the band.
	if deep > room:
		var odd: bool = int(ctx["side"]) % 2 == 1
		var square: float = (0.0 if odd else PI * 0.5) + atan(curve.y) * (-1.0 if odd else 1.0)
		for yaw: float in [square, square + PI * 0.5]:
			var lying: Basis = Basis.from_euler(Vector3(turn.x, yaw, turn.z)) \
				* Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
			var narrower: float = (Transform3D(Basis(Quaternion(Vector3.UP, up)) * lying, Vector3.ZERO) * bounds).size \
				.dot(across_axis) * 1.05
			if narrower < deep:
				deep = narrower
				turn.y = yaw
				shape = lying
		basis = Basis(Quaternion(Vector3.UP, up)) * shape
		turned = Transform3D(basis, Vector3.ZERO) * bounds
	if deep > room:
		if room < deep * 0.6:
			return {}
		size *= room / deep
		shape = Basis.from_euler(turn) * Basis.from_scale(size / bounds.size.max(Vector3.ONE * 0.001))
		basis = Basis(Quaternion(Vector3.UP, up)) * shape
		turned = Transform3D(basis, Vector3.ZERO) * bounds
	var least: float = limits.x - turned.position.dot(across_axis)
	var most: float = limits.y - turned.end.dot(across_axis)
	if least > most:
		return {}
	across = clampf(across, least, most)
	at = band_at(ctx, along, across)
	var from: float = at.dot(axis) + turned.position.dot(axis)
	var to: float = at.dot(axis) + turned.end.dot(axis)
	# Where the shape ends, its side meeting no other of its kind (band_joins()), within the cell's corner by no more than
	# BAND_END_OVER: a stone hanging past it stood over whatever lies beyond the corner, the land under a face there 9
	# lower (the ground audit's check a, 16260 Sloping Ridge). Moved back along the edge rather than left out, so the band
	# runs on to its end.
	for end: float in ctx.get("free_ends", []):
		var over: float = (to - end - BAND_END_OVER) if end > 0.0 else (end - BAND_END_OVER - from) if end < 0.0 else 0.0
		if over > 0.0:
			along -= over * signf(end)
			at = band_at(ctx, along, across)
			from = at.dot(axis) + turned.position.dot(axis)
			to = at.dot(axis) + turned.end.dot(axis)
	for gap: Vector2 in ctx["gaps"]:
		if to > gap.x and from < gap.y:
			return {}
	# Within a free door's stretch, by no more than a little over its ends.
	var span: Vector2 = ctx.get("span", Vector2(-INF, INF))
	if from < span.x - 0.5 or to > span.y + 0.5:
		return {}
	# Off the ways and the spaces' footprints of both rooms; where one is in the way, pushed wholly to the other side of
	# the edge, if the band may be there.
	var edge: float = (normal * Grid.SIZE * 0.5).dot(across_axis)
	var blocked: Rect2 = band_blocked(ctx, Transform3D(basis, at) * bounds)
	if blocked.has_area():
		var beyond: bool = blocked.get_center().dot(Vector2(across_axis.x, across_axis.z)) > edge
		across = ((-0.1 - turned.end.dot(across_axis)) if beyond else (0.1 - turned.position.dot(across_axis))) - curve.x
		if across < least - 0.001 or across > most + 0.001:
			return {}
		at = band_at(ctx, along, across)
		if band_blocked(ctx, Transform3D(basis, at) * bounds).has_area():
			return {}
	# A flat stone lies on gentle ground only (FIX.20's shelves), where it stands at last.
	if piece in BAND_FLAT and site_slope(ctx, at, axis, across_axis).length() > SLOPED_BANK:
		return {}
	var tipped: float = (absf(turn.x) * size.z + absf(turn.z) * size.x) * 0.5
	var height: float = turned.size.y
	at.y = site_base(ctx, at, up, reach.x, reach.y, axis, across_axis) - bed * height - tipped \
		- (basis * Vector3(0.0, bounds.position.y, 0.0)).y - float(ctx["lift"])
	var standing: float = height * (1.0 - bed) - tipped
	# How far it stands over the ground under its middle, and over the highest round it: one the slope would bury is left
	# out; one standing out of a steep slope, its uphill side in it, is an outcrop and stays.
	var crown: float = at.y + float(ctx["lift"]) + turned.end.y
	var shows: float = crown - site_ground(ctx, Vector3(at.x, 0.0, at.z), true)
	var clear: float = INF
	for offset: Vector3 in [axis * reach.x, -axis * reach.x, across_axis * reach.y, -across_axis * reach.y]:
		clear = minf(clear, crown - site_ground(ctx, Vector3(at.x, 0.0, at.z) + offset, true))
	if shows < maxf(0.2, standing * 0.4) or clear < 0.1:
		return {}
	standing = minf(standing, shows)
	# How far into this room the band reaches (band_depths): what a prop keeps clear of (MapProps).
	var into: float = -normal.dot(across_axis)
	var off: float = at.dot(across_axis) - edge
	var inward: float = (off + turned.end.dot(across_axis)) if into > 0.0 else -(off + turned.position.dot(across_axis))
	var out: Dictionary = ctx["out"]
	out["depth"] = maxf(float(out["depth"]), inward)
	band_add(ctx, piece, role, mesh, material, Transform3D(basis, at), role in BAND_SHADOWED)
	return {"along": along, "across": across, "height": standing, "half": Vector2(turned.size.dot(axis), turned.size.dot(across_axis)) * 0.5}

## What a band's piece standing in `box` (build_band()) would stand on, as a rectangle on the floor: a way up or down or a
## space's footprint of either room (band_foreign(), clear_for_hedge()); an empty one where it stands clear.
static func band_blocked(ctx: Dictionary, box: AABB) -> Rect2:
	var flat := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	# This room's own (band_site(): the footprints of the spaces in it and the floor its ways up and down take).
	var own: Array[Rect2] = ctx["own_rects"]
	var rects: Array[Rect2] = []
	rects.assign(ctx["foreign"])
	# This room's own, in the frame of the piece of a long side being built (`segment`).
	var back: Transform3D = (ctx["segment"] as Transform3D).affine_inverse()
	for rect: Rect2 in own:
		var moved: AABB = back * AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, 0.0, rect.size.y))
		rects.append(Rect2(moved.position.x, moved.position.z, moved.size.x, moved.size.z))
	for rect: Rect2 in rects:
		if rect.grow(0.1).intersects(flat):
			return rect
	return Rect2()

## A piece of a band, in the order the body lays them (band_body()): [piece, role, mesh, the material's token
## (token_hedge(), token_shaded(), token_kit(); null for a tree in its own colours), where it stands, whether it casts a
## shadow]. band_flush() makes the batches of them.
static func band_add(ctx: Dictionary, piece: String, role: String, mesh: Mesh, material: Variant, placement: Transform3D,
		shadow: bool) -> void:
	((ctx["out"] as Dictionary)["adds"] as Array).append([piece, role, mesh, material, placement, shadow])

## The ground under a band, as its body reads it (band_site()): MapRoomView.ground_here(), ground_slope() and
## base_ground() of the side being built, from what build_band() kept of the room in ctx rather than from the room, so
## that the body is a function of ctx alone.
## As the floor is drawn (GroundHeight.room_drawn_at(): the triangles of its grid, which stand up to 0.19 off the function
## between their points on steep ground), so that a piece's foot is on the ground drawn under it (the ground audit's check
## a; TODO Y.2b, where the band's line took its pieces further into rooms of hills) where `drawn`: a piece's base and
## how far it shows over the ground (band_piece(), site_base()); a room across of several cells, read in its own squashed
## frame, and the slopes and steepness the band reads, by the function, at a third of the cost.
static func site_ground(ctx: Dictionary, point: Vector3, drawn: bool = false) -> float:
	# What stands past the line stands on the lower ground drawn there (beyond_ground(), R.3 P3).
	if drawn and point.dot(ctx["normal"]) > Grid.SIZE * 0.5:
		var beyond: float = beyond_at(ctx, point)
		if not is_nan(beyond):
			return minf(site_ground(ctx, point), beyond)
	var across: Dictionary = ctx["across"]
	if not across.is_empty() and point.dot(across["normal"]) > Grid.SIZE * 0.5:
		var there: Vector3 = point - (across["normal"] as Vector3) * Grid.SIZE
		var squash: Vector2 = across["squash"]
		var local: Vector2 = (Vector2(there.x, there.z) + (across["shift"] as Vector2)) * squash
		var edge: PackedFloat32Array = across.get("edge", PackedFloat32Array())
		if drawn and squash == Vector2.ONE:
			return float(across["ground"]) + GroundHeight.room_drawn_at(across["relief"], edge, local)
		return float(across["ground"]) + GroundHeight.room_ground_at(across["relief"], edge, local)
	if not bool(ctx["has_relief"]):
		return 0.0
	var at: Vector3 = (ctx["segment"] as Transform3D) * point
	if drawn:
		return GroundHeight.room_drawn_at(ctx["relief"], ctx["land_edge"], Vector2(at.x, at.z))
	return GroundHeight.room_ground_at(ctx["relief"], ctx["land_edge"], Vector2(at.x, at.z))

static func site_slope(ctx: Dictionary, point: Vector3, tangent: Vector3, normal: Vector3, reach: float = 1.0) -> Vector3:
	if not bool(ctx["has_relief"]) and (ctx["across"] as Dictionary).is_empty():
		return Vector3.ZERO
	var across: float = (site_ground(ctx, point + normal * reach) - site_ground(ctx, point - normal * reach)) * 0.5 / reach
	var along: float = (site_ground(ctx, point + tangent * reach) - site_ground(ctx, point - tangent * reach)) * 0.5 / reach
	return normal * across + tangent * along

static func site_base(ctx: Dictionary, point: Vector3, up: Vector3, along: float, across: float, tangent: Vector3, normal: Vector3) -> float:
	var lowest: float = INF
	for offset: Vector3 in [Vector3.ZERO, tangent * along, -tangent * along, normal * across, -normal * across,
			(tangent * along + normal * across) * 0.7, (tangent * along - normal * across) * 0.7,
			(normal * across - tangent * along) * 0.7, -(tangent * along + normal * across) * 0.7]:
		# The tilted base's height at this point over the origin: the plane through the origin across `up`.
		var base: float = -(up.x * offset.x + up.z * offset.z) / up.y
		lowest = minf(lowest, site_ground(ctx, point + offset, true) - base)
	return lowest

## Which way is up for a piece leaning with ground of `slope` (ground_slope()) by at most `max_lean`, as lie_on_slope()
## leans it.
static func slope_up(slope: Vector3, max_lean: float) -> Vector3:
	var up: Vector3 = (Vector3.UP - slope).normalized()
	var lean: float = Vector3.UP.angle_to(up)
	if lean > max_lean:
		up = Vector3.UP.slerp(up, max_lean / lean)
	return up

## Where a point of the side being built lies on the map, in room units: its room's cell on the grid of the room's frame
## (MapTerrain keeps it on the room) and the point in the room, as the ground's hills read it (GroundHeight.room_hills_at()),
## so that the two rooms sharing a side find the same place for the same point of it.
static func map_point(view: MapRoomView, point: Vector3) -> Vector2:
	var cell: Vector3i = view.cell()
	var at: Vector3 = view.segment * point
	return Vector2(cell.x * Grid.SIZE + at.x, -cell.y * Grid.SIZE + at.z)

## A bank or a hedge on a slope (FIX.20), by the ground's rise per unit where a slot meets the edge: past
## SLOPED_BANK (about 14 degrees) its stones and plants lean with the ground, by at most MAX_BANK_LEAN and
## MAX_HEDGE_LEAN, and are bedded in; past STEEP_BANK (about 35 degrees) the slope is the boundary, so no hedge
## grows on it and a bank keeps about a third of its stones, smaller and deeper in, and the side is marked low where the
## slope breaks, by a scree line or low scrub (lay_steep_mark()).
const SLOPED_BANK: float = 0.25
const STEEP_BANK: float = 0.7
const MAX_BANK_LEAN: float = deg_to_rad(30.0)
const MAX_HEDGE_LEAN: float = deg_to_rad(15.0)

## The empty result a band's body writes into its context ("out"): the pieces it lays ("adds"), its depth, whether the kit lacked a
## piece ("missed"). The one place that spells it (a band's setup, and RoomPlans where a body is run again).
static func fresh_out() -> Dictionary:
	var adds: Array = []
	return {"adds": adds, "depth": 0.0, "missed": false}
