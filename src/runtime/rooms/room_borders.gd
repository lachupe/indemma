class_name RoomBorders
extends RefCounted
## The borders of a room's closed sides that are not a band (RoomBands.build_band()): the run of a bank or a hedge along a
## side (build_natural_boundary()), the accents of a side the land holds (build_land_border(): rocks, a lip, cairns, a wall,
## a hedge, a fence, trees, reeds) and whether a side is a cliff whose face is its border (cliff_side()), a town's fence, and
## the tone of a bank's stones. Moved out of RoomBands as a group (R4 of docs/tasks/optimize/PLAN.md); each function takes
## the room it builds in as `view`, and reads what the room is built from through `view.room_build` (RoomBuild).

## The rectangles, in room `view`'s frame (as MapRoomView.kept_clear), of the tops of single boulders or rocks beside it
## (faces_clean_top()): no piece of its sides' runs stands on one. The land of a boulder's top reaches past the side the two rooms
## share, and 101918 Sharply Rising Plain's lip along its other side stood a rock on 101929 Top of a Huge Boulder's rim.
static func clean_tops_beside(view: MapRoomView) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	if view.room_build == null:
		return rects
	var layout: MapLayout = view.room_build.layout
	var catalogue: MapCatalogue = view.room_build.catalogue
	var centre: Vector2 = layout.centre_of(view.id)
	for side: int in range(4):
		for other: Variant in layout.beside(view.id, side):
			if not TerrainDressing.clean_top(str(catalogue.rooms.get(str(other), {}).get("name", ""))):
				continue
			var rect: Rect2 = layout.rect_of(str(other))
			var middle: Vector2 = rect.get_center() - centre
			var size: Vector2 = rect.size * Grid.SIZE
			rects.append(Rect2(Vector2(middle.x * Grid.SIZE, -middle.y * Grid.SIZE) - size * 0.5, size))
	return rects

## Whether the cell across room `view`'s `side` holds the top of a single boulder or rock (TerrainDressing.clean_top()).
static func faces_clean_top(view: MapRoomView, side: int) -> bool:
	if view.room_build == null:
		return false
	var catalogue: MapCatalogue = view.room_build.catalogue
	for other: Variant in view.room_build.layout.beside(view.id, side):
		if TerrainDressing.clean_top(str(catalogue.rooms.get(str(other), {}).get("name", ""))):
			return true
	return false

## The group of a side's frame that holds a natural barrier (hedge, bank, rock, growth; a group, not a meta, so that room_fingerprint does not see it): tools/frame_cost_probe.gd and
## tools/long_frames_probe.gd find the barrier sides by it. Nothing reads it in the game.
const BARRIER: StringName = &"barrier_side"

## `stretches` (SidePlan.stretch()): what of the side is laid: the whole side's, a free door's, or several.
static func build_natural_boundary(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, kind: String, side_lift: float,
		stretches: Array) -> void:
	lay_plan(view, surface, side, plane, SidePlan.decide(side_facts(view, side, kind, stretches)), side_lift)

## What SidePlan.decide() reads of side `side` (its facts, as SidePlan lists them). A fact that cannot change the plan once an earlier
## one has settled it is not read (the band's reach on a side the land holds or nothing lays): the rule is decide()'s alone.
static func side_facts(view: MapRoomView, side: int, kind: String, stretches: Array) -> Dictionary:
	var facts: Dictionary = {"kind": kind, "stretches": stretches, "surfaced": view.surfaced, "band": {}, "town_fence": false}
	var opening: bool = stretches.any(func(one: Variant) -> bool: return bool((one as Dictionary).get("opening", false)))
	var whole: bool = stretches.size() == 1 and float((stretches[0] as Dictionary).get("half_span", INF)) == INF
	facts["clean_top"] = view.room_build != null and TerrainDressing.clean_top(str(view.room_build.catalogue.rooms.get(view.id, {}).get("name", "")))
	facts["faces_clean_top"] = kind == "rock" and faces_clean_top(view, side)
	if SidePlan.decide(facts).kind in [SidePlan.NONE, SidePlan.LAND]:
		return facts
	FrameBudget.begin(&"room.side.band")
	facts["band"] = RoomBands.band_reach(view, side, kind, opening)
	FrameBudget.end(&"room.side.band")
	if kind == "hedge" and not opening and whole and view.room_build != null and (facts["band"] as Dictionary).is_empty():
		facts["town_fence"] = str(RoomBands.side_style(view, side, kind).get("evidence", "")) == MapPresentation.TOWN_FENCE_EVIDENCE
	return facts

## Draws side `side`'s plan (SidePlan): the land's border, the band, or one BarrierBatch of the fence, the hedgerow or the inline run,
## laid as the edge's into the window's layer where the side's edge is shared (shared_edges(), EdgeLayer.adopt(), FEAT.132): one copy
## of the edge, shown while a room that laid it shows, whichever copy of the side the window shows. A room outside a window, or whose
## cell's lines are not its edges, keeps them under `surface`. Where the side is too steep for its run, a low mark (lay_steep_mark()).
static func lay_plan(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, plan: SidePlan, side_lift: float) -> void:
	if plan.kind == SidePlan.NONE:
		return
	# LAND, BAND, FENCE and HEDGE lay one stretch (SidePlan.decide()); INLINE each of its stretches into one batch.
	var stretch: Dictionary = plan.stretches[0]
	# Where the surface owns the ground the side's band is gone (R2): the land's own relief is the border (FEAT.67), and its accents
	# stand on it (build_land_border()), a gap left where a way leaves. The short banks round a free door's frame stay.
	if plan.kind == SidePlan.LAND:
		FrameBudget.begin(&"room.side.land")
		build_land_border(view, surface, side, plane, plan.material, plan.opening())
		FrameBudget.end(&"room.side.land")
		return
	# A side of open country is a band of growth or rock across the edge (build_band()): closed, or its closed stretches
	# either side of an opening or a door, or the short stretch round a free door's frame. Its batches go to the edge itself
	# (band_done()).
	if plan.kind == SidePlan.BAND:
		FrameBudget.begin(&"room.side.band")
		RoomBands.build_band(view, surface, side, plan.material, side_lift, stretch["opening"], stretch["door"], stretch["centre"],
			stretch["half_span"], plan.band)
		FrameBudget.end(&"room.side.band")
		return
	var clock: int = BuildClock.now()
	var batch := BarrierBatch.new(surface, side)
	var edges: EdgeLayer = shared_edges(view, side)
	if edges != null:
		batch.to_edge(edges, view.edge_key(side), view)
	match plan.kind:
		SidePlan.FENCE:
			FrameBudget.begin(&"room.side.hedge")
			fence_run(view, batch, side, plane)
			batch.commit()
			FrameBudget.end(&"room.side.hedge")
			BuildClock.lap(&"natural.fence_run", clock)
		SidePlan.HEDGE:
			FrameBudget.begin(&"room.side.hedge")
			RoomHedges.hedge_run(view, batch, side, plane, side_lift)
			batch.commit()
			FrameBudget.end(&"room.side.hedge")
			BuildClock.lap(&"natural.hedge_run", clock)
			# Where the side is too steep for a hedge, low scrub instead.
			RoomMarks.lay_steep_mark(view, side, plane, "hedge")
		SidePlan.INLINE:
			for each: Dictionary in plan.stretches:
				inline_run(view, batch, side, plane, plan.material, each, side_lift)
			batch.commit()
			# Where the side is too steep for the run, a low mark of its own (FIX.20, the user: "mark the boundary on steep
			# sides with something low").
			for each: Dictionary in plan.stretches:
				RoomMarks.lay_steep_mark(view, side, plane, plan.material, each["opening"], each["door"], each["centre"], each["half_span"])

## The accents an inline run's pieces are batched under (BarrierBatch's "border_accent"): a bank of stones, a row of shrubs.
const INLINE_ROCK: String = "bank"
const INLINE_HEDGE: String = "shrubs"

## An inline run (SidePlan.INLINE): a rocky bank or a row of shrubs from the outdoor pack, along the side's `stretch`, into `batch`.
##
## Laid along the side rather than assembled from wall segments: a field boundary is not masonry, and reads better as a run of
## boulders or shrubs of differing sizes than as four identical panels. With a door in it the run closes in on the door frame: the
## gap a plain opening leaves is five units wide, and a frame standing in the middle of that had nothing either side of it.
##
## Every stone in the run is its own: one of several rocks, never the same one as the stone beside it, turned, tipped a little, wider
## or narrower, deeper or shallower, and a shade lighter or darker. Now and then one stands up out of the line and now and then one is
## low, so the top of the run is broken rather than a row of equal humps, and a stone or two, a slab of scree or a tuft lies at its
## foot (dress_foot()). It was nine copies of one boulder at one height, which read as a pattern rather than as a bank. All of it is
## drawn from the edge, not from the room: both rooms sharing the side lay the same run, the same way along it.
static func inline_run(view: MapRoomView, batch: BarrierBatch, side: int, plane: Vector3, kind: String, stretch: Dictionary,
		side_lift: float) -> void:
	var opening: bool = stretch["opening"]
	var door: bool = stretch["door"]
	var centre: float = stretch["centre"]
	var half_span: float = stretch["half_span"]
	var surface: Node3D = batch.holder
	var accent: String = INLINE_ROCK if kind == "rock" else INLINE_HEDGE
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	# Where a way up or down stands against this side (MapElevation), the run leaves it room.
	var kept: Array[Vector2] = RoomTrees.way_spans(view, side)
	# Which way this room's tangent runs along the edge, so that a stone's slot is counted from
	# the same end in both rooms.
	var run: float = tangent.x + tangent.z
	var pool: Array[String] = NatureKit.present(NatureKit.BANK_ROCKS) if kind == "rock" else NatureKit.HEDGE_PLANTS
	var key: String = view.edge_key(side) + ":" + kind
	var last: String = ""
	for step: int in range(9):
		var slot: float = -8.0 + step * 2.0
		# Only the stretch `half_span` either side of `centre`, a free door's slot (build_boundary()), and the
		# gap for the way at that slot.
		if absf(slot - centre) > half_span:
			continue
		if opening and absf(slot - centre) < (1.2 if door else 4.2 if side < view.wide_sides.size() and view.wide_sides[side] else 2.2):
			continue
		if RoomTrees.spans_hold(kept, slot):
			continue
		var rng := RandomNumberGenerator.new()
		rng.seed = (key + ":" + str(step)).hash()
		var piece: String = MapRoomView.pick_varied(rng, pool, last)
		last = piece
		var mesh: Mesh = NatureKit.mesh(piece)
		if mesh == null:
			continue
		# How steep the ground is where the slot meets the edge, the same point for both rooms (FIX.20). A slope
		# steeper than STEEP_BANK is the boundary itself: a hedge is not grown on it, and only about a third of a
		# bank's stones lie on it, smaller and deeper in. A draw of its own, so the stones' draws stay as they were.
		var slope: Vector3 = RoomGroundFrame.ground_slope(view, plane + tangent * slot * run, tangent, view.normals[side])
		var steep: bool = slope.length() > RoomBands.STEEP_BANK
		var steep_rng := RandomNumberGenerator.new()
		steep_rng.seed = (key + ":" + str(step) + ":steep").hash()
		if steep and (kind != "rock" or steep_rng.randf() > 0.34):
			continue
		# Nudged along the side, except beside an opening, whose gap stays where it was.
		var nudge: float = 0.0 if opening and absf(slot - centre) < 4.5 else rng.randf_range(-0.35, 0.35)
		var offset: float = (slot + nudge) * run
		var node := Node3D.new()
		# A little wider than the two units between slots, so the stones lean into each other and
		# the bank stays a bank rather than a row of separate boulders.
		var width: float = rng.randf_range(2.2, 3.1)
		if opening and door and absf(slot + nudge - centre) < 2.2:
			# Beside the frame: no wider than reaches its post.
			width = maxf(2.0 * (absf(slot + nudge - centre) - view.DOOR_POST - view.DOOR_POST_WIDTH / 2.0), 0.2)
		var reach: float = NatureKit.radius_of(piece)
		var spread: float = (width * 0.5) / reach if reach > 0.0 else 1.0
		var roll: float = rng.randf()
		var tall: float = (1.9 if kind == "rock" else 1.5) * (rng.randf_range(1.3, 1.55) if roll < 0.18
			else rng.randf_range(0.68, 0.82) if roll < 0.36 else rng.randf_range(0.85, 1.15))
		# A flat stone is not pulled up into a column to reach the height asked of it: it stays a
		# low stone, which is part of what breaks the line.
		var lift: float = clampf(tall / NatureKit.height_of(piece), spread * 0.7, spread * 2.8)
		var size := Vector3(spread, lift, spread * rng.randf_range(0.8, 1.15))
		if steep:
			size *= steep_rng.randf_range(0.6, 0.8)
			width *= size.x / spread
		node.scale = size
		var tilt := Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1)) if kind == "rock" else Vector2.ZERO
		node.rotation = Vector3(tilt.x, rng.randf_range(0.0, TAU), tilt.y)
		# Just inside the room's edge, some a little further in than others.
		node.position = plane - view.normals[side] * rng.randf_range(0.15, 0.5) + tangent * offset
		# On shaped ground (hill country) the run follows the lie of the land: MapTerrain. A side lifted
		# to where the ground runs on to a raised room beside is lifted already by `side_lift`. At the lowest
		# ground under the stone, not at its middle: where the land falls away steeply along a side, a stone
		# set by its middle stood clear of the ground on its low side, with its shadow under it (TODO FIX.20).
		# On a slope the stone lies along it, leaning with the ground (lie_on_slope()) and bedded in: set level
		# on the lowest ground, it was buried by its whole width uphill and showed as a flat shelf jutting out of
		# the slope (FIX.20, the foot of the Redhorn Pass).
		if slope.length() > RoomBands.SLOPED_BANK:
			var height: float = NatureKit.height_of(piece) * size.y
			var bedding: float = height * (steep_rng.randf_range(0.35, 0.45) if steep else 0.2)
			# A tipped stone is sunk by as much as its low edge would otherwise stand off the ground.
			Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, RoomGroundFrame.ground_slope(view, node.position, tangent, view.normals[side]), width * 0.5,
				tangent, view.normals[side], RoomBands.MAX_BANK_LEAN if kind == "rock" else RoomBands.MAX_HEDGE_LEAN, true),
				-bedding - side_lift - (absf(tilt.x) + absf(tilt.y)) * width * 0.5, view, surface)
		else:
			Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, width * 0.5, tangent, view.normals[side], true),
				-side_lift - (absf(tilt.x) + absf(tilt.y)) * width * 0.5, view, surface)
		var colour: Color = view.SHADES[rng.randi() % view.SHADES.size()] * (bank_tone(view, side, key, step) if kind == "rock" else Color.WHITE)
		RoomHedges.lay(batch, node, mesh, view.shaded_material(mesh, WHITE_SHADE), colour, accent)
		dress_foot(view, batch, side, plane, offset, kind, rng, side_lift)

## The accents of a room's borders (FEAT.67 point 5, the user 2026-10-18: "Only now props, chosen by kind, varied per edge, irregular
## spacing"), on a side of a room the land holds; the land's own relief is the border first (tools/surface_bake.py border_relief(), a
## ridge, a step, a bank, a gully or a stream bed), the growth leans toward it (TerrainDressing.closed_lean()), and these stand on it:
##   mountains  boulders and outcrops, and a lip of crags along a drop's top;   hills  dry-stone walls and cairns;
##   fields     hedgerows and fences;   forest and brush  a barrier of growth (growth_side(), _plan_growth());   swamp  clumps of reeds;
##   water      rock masses on a side toward land (land_across()).
## Where the room's words name a wall, a hedge or a fence on its sides (the readings' side kind, MapPresentation.side_style(), or the
## description), that is what stands. A side a way leaves by keeps its middle open: a piece each side of the gap only (a pass between
## rocks, a gap in a hedge, a gateway in a wall). Every piece through Placement: SLOPE for the natural ones, LEVEL for walls and fences
## (a stretch too steep for one is left out, broken); none on the cell line (ACCENT_IN), the spacing irregular, seeded from the edge.
## How far in from the side a piece's middle stands, least and most; nothing within ACCENT_GAP of an open side's middle; the run's
## ends; how much lower the land across must lie for a drop's lip; the most a LEVEL piece may span between its lowest and highest ground.
const ACCENT_IN := Vector2(1.3, 3.0)
const ACCENT_GAP: float = 5.6
const ACCENT_END: float = 7.0
## A closed side's natural line (not built, no way out by it) is two rows, the second this much further in and half a pitch along, so
## it reads as one continuous line from the play camera (the user, 481 Twisted Pine: "There is no exit east, but i could never tell").
const ACCENT_ROW: float = 0.9
## The jump in the ground across a piece's spot (0.35 either way) over which the spot is on a cliff's face (on_a_face()).
const ACCENT_FACE: float = 1.2
## How much further in than its band a piece on a face may step to stand off it (_plan_natural()), in steps of ACCENT_FACE_STEP.
const ACCENT_FACE_IN: float = 2.4
const ACCENT_FACE_STEP: float = 0.4
const ACCENT_LEVEL_SPAN: float = 0.5
## How far a piece keeps off a footprint the room keeps clear (MapRoomView.kept_clear), past its own reach.
const ACCENT_CLEAR: float = 1.0
## What each accent is made of: its pieces, how tall (least, most), the pitch between pieces (least, most), whether it is built (LEVEL, straight and along the side) and how far it sinks (a share of its height).
const ACCENTS: Dictionary = {
	"rocks": {"pieces": ["boulder", "rock", "rock_c", "rock_tall", "outcrop", "outcrop_b", "grey_boulder", "boulder_round_a", "rocks_large"],
		"tall": Vector2(1.0, 2.3), "pitch": Vector2(1.6, 3.0), "built": false, "sink": 0.25},
	"lip": {"pieces": ["outcrop", "outcrop_b", "outcrop_c", "outcrop_d", "outcrop_f", "grey_crag", "rock_slice", "rock_ledge"],
		"tall": Vector2(0.9, 1.8), "pitch": Vector2(1.3, 2.2), "built": false, "sink": 0.25},
	"cairns": {"pieces": ["boulder", "rock", "rock_flat", "grey_boulder", "cobble_b", "boulder_round_b"],
		"tall": Vector2(0.7, 1.4), "pitch": Vector2(2.2, 3.6), "built": false, "sink": 0.25},
	"wall": {"pieces": ["mossy_wall_fragment_low", "mossy_wall_fragment_stepped", "mossy_wall_fragment_low"],
		"tall": Vector2(0.85, 1.1), "pitch": Vector2(2.3, 2.6), "built": true, "sink": 0.0, "stretch": 1.8},
	"hedge": {"pieces": ["hedge_leaf_a", "hedge_leaf_wide", "hedge_leaf_b", "hedge_leaf_double", "hedge_leaf_d"],
		"tall": Vector2(1.2, 1.9), "pitch": Vector2(0.9, 1.5), "built": false, "sink": 0.1},
	"fence": {"pieces": ["fence"], "tall": Vector2(1.0, 1.05), "pitch": Vector2(2.7, 2.75), "built": true, "sink": 0.0},
	# A city's wall the words put on the side (EdgeRules.side_words_accent(): Fornost's "the city wall stretches some thirty feet into the
	# air"): the ruined wall's fragments stood tall and close, a high broken line of masonry.
	# A palisade the words put on the side (EdgeRules.palisade_side(): Fornost's wooden wall round its living town): stakes close-set.
	"palisade": {"pieces": ["palisade"], "tall": Vector2(2.2, 2.5), "pitch": Vector2(1.0, 1.1), "built": true, "sink": 0.0},
	"city_wall": {"pieces": ["mossy_wall_fragment_stepped", "mossy_wall_fragment_low", "mossy_wall_fragment_stepped"],
		"tall": Vector2(3.4, 4.2), "pitch": Vector2(2.2, 2.4), "built": true, "sink": 0.0, "stretch": 1.8},
	"reeds": {"pieces": ["reed"], "tall": Vector2(0.6, 1.0), "pitch": Vector2(1.6, 2.6), "built": false, "sink": 0.05},
}
# Walls by the words, natural or built (review 2026-10-18 E14, 8077 On a River: "Huge stone walls border the river both north and
# south, imprisoning it" stood as masonry in the gorge): in a natural room (not CITY or INDOORS) whose words name the land
# (NATURAL_LAND) and nothing built (BUILT_WORDS), stone walls, walls of rock or stone, rock walls and a canyon's, a gorge's, a cliff's
# or a valley's walls (NATURAL_WALLS) are the land's cliff, never a built wall: no wall accent stands for them. A single "stone
# wall", a low, old, field, garden or dry-stone wall is built. The same lists as tools/readings_sides.py (natural_room_walls()),
# which writes such a side rock, not stone.
# (the list: data/vocab/room_words.json, "room_borders.NATURAL_WALLS")

# Ruins by the words (the Fornost ruins, the user 2026-10-25: "Is it all fences and brush really? Can you double check the
# descriptions? I thought this was already ruins of the old fornost"): a room of open country whose words, or the words of at
# least RUIN_NEIGHBOURS of the rooms beside it, say ruins, crumbled or fallen walls, rubble, piles of stones or a roofless house
# is bordered by broken masonry and scattered stones, not hedges and fences (border_place() "ruins"); where its words name a
# grove or trees growing in the ruins its sides are those trees.
# (the list: data/vocab/room_words.json, "room_borders.RUIN_WORDS")
const RUIN_NEIGHBOURS: int = 2
# A side the words put a city's wall on, or a sheer rock face (EdgeRules.side_words_accent()): a city's or a town's wall, its outer walls,
# "the wall of Fornost", a high wall; sheer rock faces, cliffs, a precipice. A corner of the city the words name ("the
# northwestern corner of the once mighty city") puts the wall on its two sides.
# (the list: data/vocab/room_words.json, "room_borders.CITY_WALL_WORDS")
## In Grid.SIDES' order: west, north, east, south.


## Whether a room's own words say ruins (RUIN_WORDS).
static func ruin_words(catalogue: MapCatalogue, id: String) -> bool:
	if not catalogue.rooms.has(id):
		return false
	return WordLists.rx("room_borders.RUIN_WORDS").search(RoomWords.joined(catalogue, id)) != null

## Whether a room of open country stands in ruins: its own words, or RUIN_NEIGHBOURS of the rooms beside it on its storey.
static func in_ruins(catalogue: MapCatalogue, id: String) -> bool:
	if ruin_words(catalogue, id):
		return true
	var near: int = 0
	for side: int in range(4):
		for other: Variant in catalogue.layout.beside(id, side):
			if ruin_words(catalogue, str(other)):
				near += 1
				break
	return near >= RUIN_NEIGHBOURS





## The kind of place a room is for its borders' accents, or "" (water, under rock: their own edges). A town ("town") has no growth of its own along a side: only what its edge states or its words name stands (a fence, a low wall, a hedge: accent_of()).
static func border_place(view: MapRoomView) -> String:
	# A town's room of natural ground (MAPEDIT.37, Rocky Crag 1619) is bordered as rock country: its lip, its rocks.
	if view.terrain == "CITY" and view._catalogue != null and MapPresentation.natural_city(view._catalogue, view.id):
		return "mountains"
	var place: String = EdgeRules.border_place_of(view.terrain)
	if place == "field" and view.room_build != null and in_ruins(view.room_build.catalogue, view.id):
		return "ruins"
	return place


## The accent of one side: the words' first (side_style(), then the description's wall, hedge or fence), else the place's, varied by the edge.
static func accent_of(view: MapRoomView, side: int, kind: String, place: String, drop: bool) -> String:
	if view.room_build == null:
		return EdgeRules.accent_at(null, null, view.id, side, kind, place, drop, view.edge_key(side), [])
	var beside: Array = view._piece["rooms"] if not view._piece.is_empty() else view.room_build.layout.beside(view.id, side)
	return EdgeRules.accent_at(view.room_build.catalogue, view.room_build.overlay, view.id, side, kind, place, drop, view.edge_key(side), beside)


# Words of a hill room's name or area that put it in the mountains (mountain_hills()).
# (the list: data/vocab/room_words.json, "room_borders.MOUNTAIN_WORDS")

## Whether a room of the hills stands in the mountains: its name or its area says so (MOUNTAIN_WORDS: 8739 Broad Ridge, of the Misty Mountains), or a room of the mountains stands beside it.
static func mountain_hills(view: MapRoomView) -> bool:
	return view.room_build != null and EdgeRules.mountain_hills_of(view.room_build.catalogue, view.id)


## The accents along one side of a room the land holds (see ACCENTS); on a side a way leaves by (`opening`) only the pieces either side
## of its gap. Every piece is laid in the room's own frame (border_holder(): a side cut into pieces, build_segments(), draws each piece
## in a frame stretched along the side, and a turned piece in it was sheared: 8739 Broad Ridge's dry-stone wall stood in slabs across
## its line, review 2026-10-18 E17), the run planned along the whole side from its edge's seed and each piece of the side keeping the
## stretch it covers, so the pieces of a side cut in two make one run.
static func build_land_border(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, kind: String, opening: bool = false,
		forced: String = "") -> void:
	var place: String = border_place(view)
	if place.is_empty():
		return
	# A water room borders only its sides toward land (land_across()): between two waters the water is the side.
	if place == "water" and not land_across(view, side):
		return
	# A way out by this side the side itself does not open (a way to a room not across it): its gap is kept all the same.
	if not opening and view.room_build != null:
		var ways: Array = TerrainDressing.open_sides_of(view.room_build.catalogue, view.id)
		opening = side < ways.size() and bool(ways[side])
	# A closed side that is a cliff is bordered by its face: no rock row, wall, hedge or fence along it (cliff_side()); a soft face
	# (clay, sandstone, a cut bank, chalk: the bake's faces) has its top and its foot dressed (FaceDressing, FEAT.91 package 8).
	if not opening and cliff_side(view, side):
		FaceDressing.dress(view, surface, side, plane)
		return
	var scree: bool = boulder_slope(view, side, kind)
	var holder: Node3D = border_holder(view, surface)
	var cover: Vector2 = side_cover(view, surface, side, plane)
	var normal: Vector3 = view.normals[side]
	var line: Vector3 = normal * Grid.SIZE * 0.5
	var ground: Callable = Placement.under_ground(view, holder)
	# A drop: the land just across the side stands well under the land just inside it, at the side's middle (this room the high side).
	var inside: float = float(ground.call(line - normal * 1.5))
	var across: float = float(ground.call(line + normal * 2.5))
	var drop: bool = inside - across > CliffSide.LAND_STEP and place in ["mountains", "hills"]
	var accent: String = forced if not forced.is_empty() else accent_of(view, side, kind, place, drop)
	var key: String = view.edge_key(side) + ":border:" + accent
	# The land closes the side itself (rim_rule()): its rim carries no line of rock, cairns or wall, at most a few stones off the line;
	# where it closes part of the side, the run stands only on the stretches it leaves open.
	var rim: Dictionary = {}
	if not opening and not scree and accent in RIM_ACCENTS and not named_wall(view, side, kind):
		rim = rim_rule(ground, line, normal, CliffSide.LAND_STEP, across_free(view, side))
		if bool(rim["closed"]):
			FaceDressing.dress(view, surface, side, plane)
			# each room its own few (seeded by the edge and the room): the two rooms' stones lie apart, not in pairs across the line
			var few: Array[Dictionary] = BarrierRocks.rim_stones((view.edge_key(side) + ":rim:" + view.id).hash(),
				GraphicsSettings.live_barrier_detail() == "light")
			if not few.is_empty():
				var stones := BarrierBatch.new(holder, side)
				if stones.own_edge(view):
					build_rock_run(view, stones, border_site(view, holder, side, line, RIM_STONE, view.edge_key(side) + ":rim", false, cover,
						ground), false, few)
					stones.commit()
			return
	# A side of a wood or of brush is a barrier of growth (growth_side(), GrowthBarrier, FEAT.91 package 4): no row of trees.
	var growth: bool = growth_side(view, side, kind, accent)
	if not growth and not ACCENTS.has(accent):
		return
	# One barrier per edge (EdgeLayer, FEAT.91 package 11): an edge the room across has built is that room's; this side claims it (it
	# shows and fades with this room too) and builds nothing. Else this side builds it into the layer's node for the edge.
	var edges: EdgeLayer = shared_edges(view, side)
	var edge: String = view.edge_key(side)
	if edges != null and edges.taken(edge, view, side):
		edges.claim(edge, view, side)
		return
	var site: BorderSite = border_site(view, holder, side, line, accent, key, opening, cover, ground)
	if not rim.is_empty():
		site.open.assign(rim["open"])
	if edges != null:
		site.edge_layer = edges
		site.edge_key = edge
	# Rock: clusters of overlapping rock, a boulder slope where the words say scree (BarrierRocks, FEAT.91 package 10); laid here, not
	# on RoomPlans' worker (round 1).
	if accent in ROCK_RUNS:
		var rocks := BarrierBatch.new(holder, side)
		if edges != null:
			rocks.into_edge(edges, edge, view)
		build_rock_run(view, rocks, site, scree)
		rocks.commit()
		return
	if growth:
		growth_site(view, site)
	else:
		var spec: Dictionary = ACCENTS[accent]
		var pool: Array[String] = []
		pool.assign(spec["pieces"])
		pool = NatureKit.present(pool)
		if pool.is_empty():
			return
		run_site(view, site, spec, pool)
		# The opening a way through the side makes (BarrierOpening, FEAT.91 package 18): the run closes in to its flanks, and its
		# pieces are planned with the run's (plan_border()).
		if opening:
			BarrierOpening.opening_site(view, site, opening_of(view, side, accent))
	# The pieces as data first (plan_border()), then drawn as a batch a mesh (lay_border(), BarrierBatch, FEAT.91 package 2). A room
	# built in steps leaves a growth or natural run's plan to RoomPlans' worker (package 13): laid when its plan comes (RoomPlans.finish()).
	site.holder = holder
	site.at = holder.get_child_count()
	if RoomPlans.plan(view, site):
		return
	lay_border(view, holder, site)
	# A wall or a fence on ground too steep for any of its pieces: the stones or the hedge the place grows instead.
	if site.kind == "built" and site.stood == 0 and forced.is_empty() and not opening:
		build_land_border(view, surface, side, plane, kind, opening, "cairns" if accent == "wall" else "hedge")

## The opening a way through side `side` makes in its barrier `accent` (BarrierOpening.opening_at(), FEAT.91 package 18).
static func opening_of(view: MapRoomView, side: int, accent: String) -> String:
	return BarrierOpening.opening_at(view._catalogue, view._overlay, view.id, side, accent, view.terrain)

## What a side's run reads of the room, taken here on the main thread (BorderSite): the side, its line, accent, key, gap and stretch, the
## ground (Placement.frozen_ground(), else `ground` and the site planned on the main thread), the ways' spans, what the room keeps clear
## and the holder's frame into the room's.
static func border_site(view: MapRoomView, holder: Node3D, side: int, line: Vector3, accent: String, key: String, opening: bool,
		cover: Vector2, ground: Callable) -> BorderSite:
	var site := BorderSite.new()
	site.side = side
	site.normal = view.normals[side]
	site.line = line
	site.accent = accent
	site.key = key
	site.opening = opening
	site.gap = ACCENT_GAP
	site.cover = cover
	var frozen: Callable = Placement.frozen_ground(view, holder)
	site.threaded = frozen.is_valid()
	site.ground = frozen if site.threaded else ground
	site.kept = RoomTrees.way_spans(view, side)
	site.kept_clear = view.kept_clear.duplicate()
	site.kept_clear.append_array(clean_tops_beside(view))
	var to_view := Transform3D.IDENTITY
	var node: Node = holder
	while node != null and node != view and node is Node3D:
		to_view = (node as Node3D).transform * to_view
		node = node.get_parent()
	site.linked = node == view
	site.to_view = to_view
	site.shades = view.SHADES.size()
	return site

## A natural or a built run's site (`spec` ACCENTS', `pool` its pieces present): whether a door stands in the side, whether the edge is
## wet (bank_wet()), the pieces a cairn line's extra may be, and each piece's mesh and size.
static func run_site(view: MapRoomView, site: BorderSite, spec: Dictionary, pool: Array[String]) -> void:
	site.kind = "built" if bool(spec["built"]) else "natural"
	site.spec = spec
	site.pool = pool
	site.door = site.side < view.door_entries.size() and not (view.door_entries[site.side] as Dictionary).is_empty()
	site.wet = bank_wet(view, site.side)
	if site.accent == "cairns":
		var extras: Array[String] = ["towers_rock_pile_cairn"]
		site.extras = NatureKit.present(extras)
	for piece: String in pool + site.extras:
		site.meshes[piece] = NatureKit.mesh(piece)
		site.sizes[piece] = [NatureKit.height_of(piece), NatureKit.radius_of(piece)]

## The pieces of `site` laid out (its `out`; how many stood in `stood`): a growth, a natural or a built run. Reads the site alone: on
## RoomPlans' worker with its lane held, or on the main thread (RoomPlans.plan(), now()).
static func plan_border(site: BorderSite) -> void:
	match site.kind:
		"growth":
			_plan_growth(site)
		"natural":
			_plan_natural(site)
		"built":
			_plan_built(site)
	if site.kind in ["natural", "built"]:
		BarrierOpening.plan_site(site)
	site.planned = true

## The pieces planned for `site` drawn under `holder` (BarrierBatch), each in its material, on the main thread; its batches from child
## `at` on where given (a room built in steps: where they would have stood). How many batches.
static func lay_border(view: MapRoomView, holder: Node3D, site: BorderSite, at: int = -1) -> int:
	var batch := BarrierBatch.new(holder, site.side)
	# An edge a room before this one laid while this side's plan was on the worker (EdgeLayer.taken()): claimed, nothing laid.
	if site.edge_layer != null and not batch.into_edge(site.edge_layer, site.edge_key, view):
		return 0
	batch.growth = site.kind == "growth"
	# Each piece at its own shape and the room's scale where the room is drawn stretched or small (a room of a miniature, a room
	# a hand sized: RectIndex.shape_back()), as its props are: the view's turn back taken into the holder's frame. A miniature's
	# hedges and fences stood squeezed east and north to its scale and full height up, tall thin spikes (the Fornost ruins, the
	# user 2026-10-25: "Something is off in the way miniatures draw some models").
	var carry: Basis = site.to_view.basis if site.linked else Basis.IDENTITY
	var back: Basis = carry.inverse() * view.shape_back * carry
	for piece: Array in site.out:
		var mesh: Mesh = piece[0]
		var shade: int = piece[2]
		var place: Transform3D = piece[1]
		place.basis = back * place.basis
		if shade >= 0:
			var colour: Color = view.SHADES[clampi(shade, 0, view.SHADES.size() - 1)] * (piece[3] as Color)
			batch.add(mesh, place, view.shaded_material(mesh, WHITE_SHADE), colour, piece[4], piece[5], piece[6], piece[7], piece[8])
		else:
			batch.add(mesh, place, RoomHedges.hedge_material(view, mesh, GROWTH_SHADE), piece[3], piece[4], piece[5], piece[6], piece[7],
				piece[8])
	return batch.commit(at)

## Runs the plans once on the main thread on made-up sites, a growth run of each look and the natural ones, open and closed (RoomPlans
## .warm(), godot#124010): their code is shared with what the main thread runs outside the lane (Placement, the ground, the tones).
static func warm_sites() -> float:
	var sum: float = 0.0
	var box := BoxMesh.new()
	var flat: Callable = func(at: Vector3) -> float: return 0.1 * at.x
	var kept_clear: Array[Rect2] = [Rect2(-1.0, -1.0, 2.0, 2.0)]
	for kind: String in ["forest", "thicket", "rocks", "cairns", "hedge"]:
		for opening: bool in [false, true]:
			var site := BorderSite.new()
			site.side = 1
			site.normal = Vector3(1.0, 0.0, 0.0)
			site.line = site.normal * Grid.SIZE * 0.5
			site.key = "warm:" + kind
			site.opening = opening
			site.cover = Vector2(-INF, INF)
			site.ground = flat
			site.threaded = true
			site.kept_clear = kept_clear
			site.linked = true
			site.shades = 3
			if kind in ["forest", "thicket"]:
				site.kind = "growth"
				site.accent = "trees" if kind == "forest" else "hedge"
				site.look = kind
				if opening:
					site.gaps.append(GrowthBarrier.exit_gap(site.key))
				site.mass = "m"
				site.scrub = "s"
				site.trees.assign(["t"])
				for name: String in ["t", "hedge:m", "hedge:s", "stem", "bramble", "trunk"]:
					site.meshes[name] = box
			else:
				site.kind = "natural"
				site.accent = kind
				site.spec = ACCENTS[kind]
				site.pool.assign(["a", "b"])
				site.extras.assign(["c"])
				for name: String in ["a", "b", "c"]:
					site.meshes[name] = box
				# an opening's plan (BarrierOpening.plan_site(), FEAT.91 package 18): a cleft of the kit's rocks
				if opening:
					site.opened = "cleft"
					site.run_tall = (site.spec["tall"] as Vector2).y
					for name: String in BarrierOpening.KIT_PIECES:
						site.meshes[name] = box
			plan_border(site)
			sum += float(site.out.size())
	return sum

## A piece planned (BorderSite.add()): `node` as Placement stood it, its lift as Placement's meta says.
static func _lay(site: BorderSite, node: Node3D, mesh: Mesh, shade: int, tone: Color, accent: String, door: bool = false,
		rock: Variant = null, shadow: int = BarrierBatch.SHADOW_DEFAULT) -> void:
	var placed: Dictionary = node.get_meta(Placement.META, {})
	site.add(mesh, node.transform, shade, tone, float(placed.get("lift", 0.0)), accent, door, rock, shadow)

## The land's step across a side is read this far inside and across the cell line (rim_steps()): a face wanders off the line (the user: "no straight lines in nature"), so the step at one place just either side of it misses most rims (cliff_side()'s reading).
const RIM_INSIDE: Array[float] = [1.5, 3.0, 5.0]
const RIM_ACROSS: Array[float] = [2.5, 5.0, 8.0]
## The reach across stops at the room across's middle (RIM_ACROSS), where its floor is: a fall past it is that room's far side. With
## no room across nobody stands there, and the land is read the whole cell across (the user at 8175 A Steep Slope, 2026-10-26: "There
## may be a natural fall, natural rock drop. I very often see that we underutilize this terrain trick"; the census
## docs/tasks/map-analysis/rim-reach-2026-10-26.md: rocks on 110 crests and feet of mountain walls whose land steps 8 to 16 out).
const RIM_ACROSS_FREE: float = Grid.SIZE
## ... and only a fall that begins within FREE_BEGIN of the line: one beyond a shelf is not seen from the room (8666 west's snow shelf with the fall 10 out read as open ground once its rocks went).
const FREE_BEGIN: float = 5.0
## A storey or more of land falling at TALL_SLOPE at least closes a side too: the bake lays its falls as long slopes, not faces (8175
## west falls 9.8 at 0.66 from the line). A shorter step keeps CliffSide.STEEP_SLOPE, so a walkable slope keeps its barrier (7649 east).
## Both of these readings close a side only by TALL_STEP at least (the user, 2026-10-26: "the drop must be obvious"): a step of
## CliffSide.LAND_STEP far off the line or spread down a slope does not read as closing the way.
const TALL_SLOPE: float = 0.5
const TALL_STEP: float = Grid.LEVEL_HEIGHT
## The accents the rim rule takes off a side the land closes: rock, a lip, cairns, a dry-stone wall nobody named (named_wall()).
const RIM_ACCENTS: Array[String] = ["rocks", "lip", "cairns", "wall"]
## The accent of the few stones left on a rim the land closes (BarrierRocks.rim_stones()).
const RIM_STONE: String = "rim_stone"

## Whether a room across side `side` of `view` is of land (none of terrain_kinds.json's water_and_under: the terrains of water a water room's side may face without a border).
static func land_across(view: MapRoomView, side: int) -> bool:
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else view._catalogue
	if catalogue == null:
		return false
	var water: Array[String] = Vocab.terrain("water_and_under")
	for other: Variant in rooms_across(view, side, catalogue):
		if not PlaceFloor.terrain_of(catalogue, str(other)) in water:
			return true
	return false

## Whether no room is across side `side` of `view`: the rim rule then reads the whole cell across (RIM_ACROSS_FREE).
static func across_free(view: MapRoomView, side: int) -> bool:
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else view._catalogue
	return catalogue != null and rooms_across(view, side, catalogue).is_empty()

## The rooms across side `side` of `view` (a side cut into pieces: its piece's).
static func rooms_across(view: MapRoomView, side: int, catalogue: MapCatalogue) -> Array:
	return view._piece["rooms"] if not view._piece.is_empty() else catalogue.layout.beside(view.id, side)

## The land's step across a side at each of CliffSide.CLIFF_ALONG's points (along it from its middle, as BorderSite.along()), `line` the side's
## middle on the cell line and `normal` its outward normal in the frame `ground` reads: the steep part (CliffSide.steep_part()) of the profile
## from RIM_INSIDE's deepest point in to RIM_ACROSS's furthest out; or, where it is TALL_STEP at least, the steep part to
## RIM_ACROSS_FREE where `free` (no room across; begun by FREE_BEGIN across) and the part TALL_SLOPE steep to RIM_ACROSS, whichever is more.
static func rim_steps(ground: Callable, line: Vector3, normal: Vector3, free: bool = false, reach: float = 1.0) -> PackedFloat32Array:
	# A room drawn at a smaller scale (a land room of a miniature, `reach` 1 / its scale) reads its frame's distances smaller
	# than the land's heights: it reads `reach` times as far across, and the land is as steep there per unit of the frame as a
	# slope divided by `reach`.
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var axis: Vector3 = tangent * (tangent.x + tangent.z)
	var steps := PackedFloat32Array()
	for along: float in CliffSide.CLIFF_ALONG:
		var from: Vector3 = line - normal * RIM_INSIDE.back() + axis * along
		var near: Vector3 = line + normal * RIM_ACROSS.back() * reach + axis * along
		var step: float = CliffSide.steep_part(ground, from, near, CliffSide.STEEP_SLOPE / reach)
		var tall: float = CliffSide.steep_part(ground, from, near, TALL_SLOPE / reach)
		if free:
			tall = maxf(tall, CliffSide.steep_part(ground, from, line + normal * RIM_ACROSS_FREE * reach + axis * along, CliffSide.STEEP_SLOPE / reach,
				RIM_INSIDE.back() + FREE_BEGIN * reach))
		steps.append(maxf(step, tall) if tall >= TALL_STEP else step)
	return steps

## The rim rule (the user, 2026-10-25: "I am still seeing a lot of rock-lines ... There are still lots of them on the edge of a cliff or high hill"; FEAT.91: a barrier closing a way is the land): where the land's face steps by more than `least` (CliffSide.LAND_STEP;
## a water room's closed side is the bake's) across a side (rim_steps()) at CliffSide.CLIFF_POINTS of CliffSide.CLIFF_ALONG's points, the land closes it ("closed": no line of rock, at most a few stones off it);
## where it steps at fewer, the stretches of the side round the points it leaves level are "open" (along it from its middle), and only
## those carry the run; where it steps nowhere, "open" is empty: the whole side carries it.
static func rim_rule(ground: Callable, line: Vector3, normal: Vector3, least: float = CliffSide.LAND_STEP, free: bool = false,
		reach: float = 1.0) -> Dictionary:
	var steps: PackedFloat32Array = rim_steps(ground, line, normal, free, reach)
	var closed: int = 0
	for step: float in steps:
		if step > least:
			closed += 1
	var open: Array[Vector2] = []
	if closed > 0 and closed < CliffSide.CLIFF_POINTS:
		var end: float = Grid.SIZE * 0.5 + 1.0
		for i: int in range(steps.size()):
			if steps[i] > least:
				continue
			var from: float = -end if i == 0 else (CliffSide.CLIFF_ALONG[i - 1] + CliffSide.CLIFF_ALONG[i]) * 0.5
			var to: float = end if i == steps.size() - 1 else (CliffSide.CLIFF_ALONG[i] + CliffSide.CLIFF_ALONG[i + 1]) * 0.5
			if not open.is_empty() and absf(open[open.size() - 1].y - from) < 0.001:
				open[open.size() - 1].y = to
			else:
				open.append(Vector2(from, to))
	return {"closed": closed >= CliffSide.CLIFF_POINTS, "open": open, "steps": steps}

## Whether the words name a wall on a side (MapPresentation.side_style()'s ruin or low wall, the description's wall): the rim rule
## leaves a built thing as the words say. Words of rock (a crag, a cliff, a sheer face) name the land itself: the rule takes those.
static func named_wall(view: MapRoomView, side: int, kind: String) -> bool:
	if view.room_build == null:
		return false
	var beside: Array = view._piece["rooms"] if not view._piece.is_empty() else view.room_build.layout.beside(view.id, side)
	return EdgeRules.accent_at(view.room_build.catalogue, view.room_build.overlay, view.id, side, kind, "", false, view.edge_key(side),
		beside) == "wall"

## Whether a side of `view` is a cliff whose face is its border (the user, 2026-10-20: "when a cliff already clarifies this - cliff means no exit in this direction"): the edge's one classification (CliffSide.of(), the same for both rooms of it, upper or lower),
## for a room the land holds. `catalogue` and `overlay` the view's own where not given (a test reading a view after its build).
static func cliff_side(view: MapRoomView, side: int, catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> bool:
	catalogue = catalogue if catalogue != null else view.room_build.catalogue if view.room_build != null else null
	overlay = overlay if overlay != null else view.room_build.overlay if view.room_build != null else null
	return catalogue != null and view.surfaced and CliffSide.of(catalogue, overlay, view.id, side).cliff()

## The node a side's accents stand under: `surface` where it is the room's own frame, else a child of it holding the room's frame
## (BorderAccents), so a piece stands, turns and keeps its proportions in the room's frame whatever the side's piece is drawn in.
static func border_holder(view: MapRoomView, surface: Node3D) -> Node3D:
	var to_view: Transform3D = frame_to_view(view, surface)
	if to_view.is_equal_approx(Transform3D.IDENTITY):
		return surface
	var made: Node3D = surface.get_node_or_null(^"BorderAccents") as Node3D
	if made == null:
		made = Node3D.new()
		made.name = "BorderAccents"
		surface.add_child(made)
	made.transform = to_view.affine_inverse()
	return made

## The transform from `node`'s frame into the room view's, IDENTITY where `node` is not under `view`.
static func frame_to_view(view: MapRoomView, node: Node) -> Transform3D:
	var to_view := Transform3D.IDENTITY
	var walk: Node = node
	while walk != null and walk != view:
		if not walk is Node3D:
			return Transform3D.IDENTITY
		to_view = (walk as Node3D).transform * to_view
		walk = walk.get_parent()
	return to_view if walk == view else Transform3D.IDENTITY

## The stretch of side `side` (along it in the room's frame, least and most) the side's piece drawn in `surface`, whose middle is
## `plane`, covers: the whole side for a side of one piece, its half for a side cut in two (build_segments()).
static func side_cover(view: MapRoomView, surface: Node3D, side: int, plane: Vector3) -> Vector2:
	var to_view: Transform3D = frame_to_view(view, surface)
	var normal: Vector3 = view.normals[side]
	var axis := Vector3(-normal.z, 0.0, normal.x)
	axis *= axis.x + axis.z
	var middle: float = (to_view * plane).dot(axis)
	var reach: float = (to_view.basis * axis).length() * Grid.SIZE * 0.5
	return Vector2(middle - reach - 0.01, middle + reach + 0.01)

## A natural run (rocks, a lip, cairns, a hedge, trees, reeds) along the side of `site`, in the room's frame (border_holder()):
## irregular slots from the side's seed over the whole side, two rows on a closed side, each piece wandering in and out; the slots of
## the stretch `cover` stand, each laid on a scratch node through Placement and planned (_lay()).
static func _plan_natural(site: BorderSite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = site.key.hash()
	var side: int = site.side
	var normal: Vector3 = site.normal
	var line: Vector3 = site.line
	var accent: String = site.accent
	var key: String = site.key
	var opening: bool = site.opening
	var ground: Callable = site.ground
	var spec: Dictionary = site.spec
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var run: float = tangent.x + tangent.z
	var pitch: Vector2 = spec["pitch"]
	# The slots along the side, from one end, irregular; on an open side only the stretches beyond the gap.
	var slots: Array[float] = []
	var rows: PackedInt32Array = PackedInt32Array()
	var row_count: int = 1 if opening else 2
	for row: int in range(row_count):
		var at: float = -ACCENT_END + rng.randf_range(0.0, pitch.x * 0.6) + (pitch.x * 0.5 if row == 1 else 0.0)
		while at <= ACCENT_END:
			if not opening or absf(at) >= site.gap:
				slots.append(at)
				rows.append(row)
			at += rng.randf_range(pitch.x, pitch.y)
	if opening and slots.is_empty():
		slots.assign([-rng.randf_range(site.gap, ACCENT_END), rng.randf_range(site.gap, ACCENT_END)])
		rows = PackedInt32Array([0, 0])
	var last: String = ""
	var step: int = 0
	var stood: int = 0
	var node := Node3D.new()
	for slot_index: int in range(slots.size()):
		var slot: float = slots[slot_index]
		var row_in: float = ACCENT_ROW * float(rows[slot_index])
		step += 1
		# every draw made for every slot, so the pieces of a side cut in two draw as the whole side would
		var piece: String = MapRoomView.pick_varied(rng, site.pool, last)
		last = piece
		var tall_range: Vector2 = spec["tall"]
		var tall: float = rng.randf_range(tall_range.x, tall_range.y) * (0.8 if row_in > 0.0 else 1.0)
		var squash := Vector3(rng.randf_range(0.85, 1.15), 1.0, rng.randf_range(0.85, 1.15))
		var turn: float = rng.randf_range(0.0, TAU)
		var wander: float = rng.randf()
		var shift: float = rng.randf_range(-0.4, 0.4)
		var shade: int = rng.randi() % site.shades
		var extra: float = rng.randf()
		var extra_along: float = rng.randf_range(-0.7, 0.7)
		if slot < site.cover.x or slot > site.cover.y or RoomTrees.spans_hold(site.kept, slot) or not site.open_at(slot):
			continue
		var mesh: Mesh = site.mesh(piece)
		if mesh == null:
			continue
		var s: float = site.scale_for(piece, tall)
		scratch(node)
		var reach: float = site.radius_of(piece) * s
		node.scale = Vector3(s, s, s) * squash
		node.rotation = Vector3(0.0, turn, 0.0)
		var wave: float = sin((slot * run + float(side) * 3.1) * 0.45 + float(absi(key.hash()) % 97)) * 0.5 + 0.5
		var depth: float = lerpf(ACCENT_IN.x, ACCENT_IN.y, clampf(wave * 0.6 + wander * 0.4, 0.0, 1.0))
		# never on the cell line: a piece's middle at least its own half reach in from it, past ACCENT_IN's least
		depth = maxf(depth, ACCENT_IN.x + minf(reach * 0.5, 1.2)) + row_in
		var along_at: Vector3 = tangent * clampf(slot + shift, -ACCENT_END, ACCENT_END) * run
		node.position = site.off_the_lines(line - normal * depth + along_at, reach, ACCENT_IN.x)
		# Never astride a cliff's face, a cut line through the spot: half of it would hang in the air. Where a face crosses part
		# of the side through the pieces' band the piece steps in off it, onto the face's top or its foot (ACCENT_FACE_IN); a
		# side the face runs along the whole of is a cliff and stands no pieces at all (cliff_side()).
		# A face rising through its footprint is one too (against_a_face(), FIX.299).
		var height: float = site.height_of(piece) * node.scale.y
		var further: float = 0.0
		while (on_a_face(ground, node.position) or against_a_face(ground, node.position, reach, height)) and further < ACCENT_FACE_IN:
			further += ACCENT_FACE_STEP
			node.position = site.off_the_lines(line - normal * (depth + further) + along_at, reach, ACCENT_IN.x)
		# Off what stands in the room (RoomExits.keep_clear_of_spaces(): a space's footprint, a grown model reaching into it; its ways
		# up and down, keep_clear_of_ways()), by its reach and ACCENT_CLEAR more.
		if site.in_kept_clear(node.position, reach + ACCENT_CLEAR) \
				or (opening and absf(site.along(node.position)) < site.gap) or on_a_face(ground, node.position) \
				or against_a_face(ground, node.position, reach, height) or not site.open_at(site.along(node.position)):
			continue
		var where: Placement.Spot = Placement.spot(ground, Vector2.INF, -height * float(spec["sink"]))
		where.lean = accent in ["rocks", "lip", "cairns", "hedge"]
		var r0: float = site.radius_of(piece)
		where.box = AABB(Vector3(-r0, 0.0, -r0), Vector3(r0 * 2.0, site.height_of(piece), r0 * 2.0))
		Placement.place(node, where, Placement.Footing.SLOPE)
		var rock: bool = accent in ["rocks", "lip", "cairns"]
		_lay(site, node, mesh, shade, bank_tone_of(site.wet, key, step) if rock else Color.WHITE, accent)
		stood += 1
		# A stone or two at a cairn line.
		if accent == "cairns" and extra < 0.35:
			_plan_extra(site, line, tangent, run, slot + extra_along, depth + 0.6, 0.8 + extra, false, rng)
	node.free()
	site.stood = stood

## Whether a side is a boulder slope (the words' scree: 15161 "a steep slope covered by fallen boulders blocks your way south",
## MAPEDIT.9): a slope of rock and stones (BarrierRocks.plan() `slope`), never a scattering nor a bare face (FEAT.91 package 10).
static func boulder_slope(view: MapRoomView, side: int, kind: String) -> bool:
	return kind == "rock" and str(RoomBands.side_style(view, side, kind).get("kind", "")) == "scree"

## Whether a room's sides go through the edge layer as the edges of its cell: a room of the world's grid drawn at full size, the only
## one at full size in its cell, whose edge keys (MapRoomView.edge_key(), by the cell) name its edges and no one else's. The rooms drawn
## smaller in its cell (a hut, a smial, a farmhouse drawn in the field: MapLayout.scale_of() under 1) do not take the cell's lines from
## it: Woodhall 2840 shares its cell with Josie's Smial 114940, and its fence along the Stockbrook stood in its own copy of the side,
## which the window did not show (FEAT.132). A miniature's room drawn smaller, a local space's and two full-size rooms of one cell keep
## a copy each as before: their cells' lines are not their edges.
static func edge_held(view: MapRoomView) -> bool:
	if view.room_build == null or not view.ground_facts.has_cell():
		return false
	return cell_held(view.room_build.layout, view.id, view.cell())

## edge_held() of room `id` standing in `cell`, from the layout alone.
static func cell_held(layout: MapLayout, id: String, cell: Vector3i) -> bool:
	if layout.frame_of(id) != MapLayout.WORLD or layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON:
		return false
	for other: Variant in layout.rooms_at(MapLayout.WORLD, cell):
		if str(other) != id and layout.scale_of(str(other)) >= 1.0 - MapLayout.RECT_EPSILON:
			return false
	return true

## The layer room `view` lays the pieces of its side `side`'s edge into as the edge's, else null: a room outside a window keeps them in
## its side's copy. A room whose cell's lines are its edges (edge_held()) where no room across is drawn smaller, and a full-size room of the
## world's frame whose side is such a room's edge (117903 Base of an Enormous Yew against 118087), else its copy and the edge both showed.
## A room drawn smaller than its cell (a hut, a glade, two rooms in halves of one cell: 110445 the orchard, 110450 the farm court) lays
## its own run along its part of the line and keeps it in its copy; so does the held room across it, and the window shows one copy (the
## held room's run stood in the edge layer, which owns_side() never hides: two hedges, a wall and a fence, the user 2026-11-06).
static func shared_edges(view: MapRoomView, side: int) -> EdgeLayer:
	if not edge_layer_on() or view.room_build == null:
		return null
	var layer: EdgeLayer = EdgeLayer.of(view)
	var layout: MapLayout = view.room_build.layout
	if layer == null or edge_held(view) and layout.beside(view.id, side).all(func(o: Variant) -> bool: return layout.scale_of(str(o)) >= 1.0 - MapLayout.RECT_EPSILON):
		return layer
	if layout.frame_of(view.id) != MapLayout.WORLD or layout.scale_of(view.id) < 1.0 - MapLayout.RECT_EPSILON:
		return null
	var across: Array = layout.beside(view.id, side)
	if across.is_empty():
		return null
	var key: String = view.edge_key(side)
	for other: Variant in across:
		var cell: Vector3i = layout.cell_of(str(other))
		if not cell_held(layout, str(other), cell) or MapRoomView.cell_edge_key(cell, (side + 2) % 4) != key:
			return null
	return layer

static func edge_layer_on() -> bool:
	return OS.get_environment("INDEMMA_EDGE_LAYER") != "off"

## The accents drawn as rock masses (BarrierRocks): a mountain side's rocks and a drop's lip. (A hill's cairns and dry-stone wall
## stay the hills' own, FEAT.91 package 7.)
const ROCK_RUNS: Array[String] = ["rocks", "lip"]
## How far a barrier rock sinks into the ground, a share of its height (half buried at the foot, the land's rock breaking out).
const ROCK_SINK: float = 0.22
## How far a rock may hang over the ground under its flank past its sink (redhorn_pass_smoke holds 0.3 over anything solid).
const ROCK_HANG: float = 0.15

## Whether the ground round a rock's footprint (`reach` its half width, round `at`) falls more than `most` under its middle: the rock would
## hang over a drop's edge or a steep flank, and is left out. Read as against_a_face() reads a rise (footprint()): 8 ways, at a half,
## four fifths and the whole of `reach` out; at 0.7 of it on the axes alone a rim stone on 15164's south rim, over the Redhorn ledge's
## drop (HS.42), hung 0.93 (the trial of 2026-10-26), and 0.47 still with the circle short of its box's corners.
static func over_an_edge(ground: Callable, at: Vector3, reach: float, most: float) -> bool:
	var middle: float = float(ground.call(at))
	for point: Vector3 in footprint(at, reach):
		if middle - float(ground.call(point)) > most:
			return true
	return false

## The points round a rock's footprint that over_an_edge() and against_a_face() read: 8 ways, at a half, four fifths and the whole of
## `reach` out from `at`, and its box's corners (1.4142 of it, whatever its yaw).
static func footprint(at: Vector3, reach: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for way: Vector3 in _FOOT_WAYS:
		for share: float in _FOOT_SHARES:
			out.append(at + way * reach * share)
	return out

const _FOOT_SHARES: Array[float] = [0.5, 0.8, 1.0, 1.4142]
const _FOOT_WAYS: Array[Vector3] = [
	Vector3(1.0, 0.0, 0.0),
	Vector3(0.7071067811865476, 0.0, 0.7071067811865475),
	Vector3(6.123233995736766e-17, 0.0, 1.0),
	Vector3(-0.7071067811865475, 0.0, 0.7071067811865476),
	Vector3(-1.0, 0.0, 1.2246467991473532e-16),
	Vector3(-0.7071067811865477, 0.0, -0.7071067811865475),
	Vector3(-1.8369701987210297e-16, 0.0, -1.0),
	Vector3(0.7071067811865474, 0.0, -0.7071067811865477)]

## How much of a rock's height the ground under its footprint may rise over the ground at its middle, as steep as FACE_STEEP (rise over
## run), before a face runs through the rock (against_a_face()).
const FACE_SHARE: float = 0.5
const FACE_STEEP: float = 1.2

## Whether a face runs through a rock `tall` high and `reach` in half width at `at`: the ground anywhere round its footprint (8 ways,
## at a half, four fifths and the whole of `reach` out) rises more than FACE_SHARE of its height over the ground at its middle, as steep as FACE_STEEP. Such a
## rock stood half in the face and half in the air before it, a stone stuck on the cliff (FIX.299, the user at 261 The Nan Duin: "there
## are floating stones"; on_a_face() reads the ground only 0.35 round the middle).
static func against_a_face(ground: Callable, at: Vector3, reach: float, tall: float) -> bool:
	var middle: float = float(ground.call(at))
	for point: Vector3 in footprint(at, reach):
		var rise: float = float(ground.call(point)) - middle
		if rise > tall * FACE_SHARE and rise > Vector2(point.x - at.x, point.z - at.z).length() * FACE_STEEP:
			return true
	return false

## The rocks of a rock side (BarrierRocks.plan()): clusters along a wandering line, each rock through Placement (SLOPE, leaning
## with the ground, sunk ROCK_SINK of its height), its middle off every cell line (the plan keeps it off its own side's,
## off_the_lines() off the other three), none astride a face nor against one (on_a_face(), against_a_face(): it steps in off it, else
## is left out) nor over an edge, off what the room keeps clear and
## a way's spans; drawn in BarrierRocks.material() at the piece's shade and tone (BarrierBatch's colour), the Light detail's meshes
## at Light. A foot stone casts no shadow. How many stood.
static func build_rock_run(view: MapRoomView, batch: BarrierBatch, site: BorderSite, scree: bool, given: Array[Dictionary] = []) -> int:
	var light: bool = GraphicsSettings.live_barrier_detail() == "light"
	var accent: String = site.accent
	var key: String = site.key
	var line: Vector3 = site.line
	var ground: Callable = site.ground
	var cover: Vector2 = site.cover
	# A hidden door (MapPresentation.secret_door()) is part of the rock barrier: the rocks run up to it on both sides (HIDDEN_HALF).
	var hidden: bool = site.opening and batch.side < view.door_entries.size() and MapPresentation.secret_door(view.door_entries[batch.side])
	var plan: Array[Dictionary] = given if not given.is_empty() else BarrierRocks.plan(key.hash(), site.opening,
		accent == "lip" and not hidden, scree, light, BarrierRocks.HIDDEN_HALF if hidden else BarrierRocks.EXIT_HALF)
	var side: int = batch.side
	var normal: Vector3 = site.normal
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var run: float = tangent.x + tangent.z
	var kept: Array[Vector2] = site.kept
	var material: ShaderMaterial = BarrierRocks.material()
	var node := Node3D.new()
	var stood: int = 0
	var step: int = 0
	for rock: Dictionary in plan:
		step += 1
		var along: float = float(rock["along"])
		if along < cover.x or along > cover.y or RoomTrees.spans_hold(kept, along) or not site.open_at(along):
			continue
		var variant: int = int(rock["variant"])
		var mesh: Mesh = BarrierRocks.mesh(variant, light)
		var tall: float = float(rock["tall"])
		var reach: float = float(rock["width"]) * 0.5
		scratch(node)
		node.scale = Vector3.ONE * tall
		node.rotation = Vector3(0.0, float(rock["yaw"]), 0.0)
		var at: Vector3 = line - normal * float(rock["in"]) + tangent * clampf(along, -ACCENT_END - 1.0, ACCENT_END + 1.0) * run
		node.position = site.off_the_lines(at, 0.2, ACCENT_IN.x)
		var further: float = 0.0
		while (on_a_face(ground, node.position) or against_a_face(ground, node.position, reach, tall)) and further < ACCENT_FACE_IN:
			further += ACCENT_FACE_STEP
			node.position = site.off_the_lines(at - normal * further, 0.2, ACCENT_IN.x)
		# a rim's few stones (`given`) lie loose by the lip of the land that closes the side: the ground under them falls at most ROCK_HANG
		# (15164's south rim over the Redhorn ledge's drop, HS.42: a stone 0.38 tall over a fall of 0.23 in its footprint hung 0.47)
		if on_a_face(ground, node.position) or against_a_face(ground, node.position, reach, tall) \
				or site.in_kept_clear(node.position, reach + ACCENT_CLEAR) \
				or over_an_edge(ground, node.position, reach, ROCK_HANG if not given.is_empty() else tall * ROCK_SINK + ROCK_HANG):
			continue
		var where: Placement.Spot = Placement.spot(ground, Vector2.INF, -tall * ROCK_SINK)
		where.lean = true
		where.box = mesh.get_aabb()
		Placement.place(node, where, Placement.Footing.SLOPE)
		var colour: Color = view.SHADES[absi((key + str(step)).hash()) % view.SHADES.size()] * bank_tone(view, side, key, step)
		var placed: Dictionary = node.get_meta(Placement.META, {})
		batch.add(mesh, node.transform, material, colour, float(placed.get("lift", 0.0)), accent, hidden, true,
			BarrierBatch.SHADOW_NONE if str(rock["role"]) == "foot" else BarrierBatch.SHADOW_DEFAULT)
		stood += 1
	node.free()
	return stood

## How much darker the darkest of a growth barrier stands (GrowthBarrier's `dark` 1): a share of its colour.
const GROWTH_DARK: float = 0.45
## The hedge shade a growth barrier's masses are drawn at; the piece's own shade goes in its colour (BarrierBatch).
const GROWTH_SHADE: int = 2
## How much thicker a deadwood snag stands than a living stem of its length.
const SNAG_GIRTH: float = 1.3

## Whether a side with `accent` is a barrier of growth (FEAT.91 package 4): a wood's edge ("trees": a forest room, a reading's
## wood_edge), or a hedge of brush (a brush room's, a reading's brush or thorns). A field's hedge stays a hedgerow.
static func growth_side(view: MapRoomView, side: int, kind: String, accent: String) -> bool:
	if accent == "trees":
		return true
	if accent != "hedge":
		return false
	return view.terrain == "BRUSH" or str(RoomBands.side_style(view, side, kind).get("kind", "")) in EdgeRules.GROWTH_STYLES

## A barrier of growth's site (build_land_border(), `site.accent` "trees" a wood's edge, its own trees, else brush): the room's words
## (GrowthBarrier.words_of(): the look, dense), an exit's gap, the barrier detail, the core's and the scrub's mass, at most two trees,
## the generated pieces' variant, and each mesh the plan may ask for.
static func growth_site(view: MapRoomView, site: BorderSite) -> void:
	site.kind = "growth"
	var text: String = ""
	if view.room_build != null and view.room_build.catalogue.rooms.has(view.id):
		text = view.room_build.catalogue.field(view.id, "description")
	var words: Dictionary = GrowthBarrier.words_of(text)
	site.look = GrowthBarrier.look_of(site.accent == "trees", words)
	site.dense = bool(words["dense"])
	if site.opening:
		site.gaps.append(GrowthBarrier.exit_gap(site.key))
	var hashed: int = absi(site.key.hash())
	var core_pool: Array = GrowthBarrier.CORE_POOL[site.look]
	site.mass = core_pool[hashed % core_pool.size()]
	var scrub_pool: Array = GrowthBarrier.SCRUB_POOL[site.look]
	site.scrub = scrub_pool[(hashed / 13) % scrub_pool.size()]
	var trees: Array[String] = []
	if site.look == "forest":
		trees.assign(NatureKit.TREES[NatureKit.FOREST_TREES[clampi(view.variant, 0, NatureKit.FOREST_TREES.size() - 1)]])
		# The kit's trees of the look while the kit-trees trial is on (NatureKit.trial_looks()); a conifer wood keeps its own.
		trees = NatureKit.trial_swap_pool(NatureKit.trial_looks(), trees)
	else:
		trees.assign(NatureKit.HEDGE_TREES)
		trees = NatureKit.trial_swap_pool(NatureKit.trial_looks(), trees)
	trees = NatureKit.present(trees)
	if trees.size() > 2:
		trees = [trees[hashed % trees.size()], trees[(hashed / 3 + 1) % trees.size()]]
	site.trees = trees
	site.variant = hashed / 17
	site.light = GraphicsSettings.live_barrier_detail() == "light"
	for name: String in trees:
		site.meshes[name] = NatureKit.mesh(name)
		site.sizes[name] = [NatureKit.height_of(name), NatureKit.radius_of(name)]
	for name: String in [site.mass, site.scrub]:
		site.meshes["hedge:" + name] = NatureKit.hedge_mesh(name)
	for kind: String in ["stem", "bramble", "trunk"]:
		site.meshes[kind] = GrowthStems.mesh(kind, site.variant)
	ModelSet.add_growth(site)   # the barrier walls, canes and fallen log of the model set (PERF.35)

## The barrier of growth along the side of `site` (GrowthBarrier.plan(): trees behind, a dark core, crossing stems, brambles, fallen
## trunks with their root plates, scrub in front), in the room's frame (border_holder()). Few meshes a side, so few batches (one a
## mesh): one mass for the core, one scrub, two trees at most, one variant of each generated piece (GrowthStems); only the trees and the
## core cast shadows (the tree-shadow setting), the thin wood and the scrub none. A side a way leaves by keeps GrowthBarrier.exit_gap()
## clear. The pieces of the stretch `cover` stand, none on what the room keeps clear or on a cliff's face; each kept off the cell lines
## (BorderSite.off_the_lines()). The leans are in each piece's transform.
static func _plan_growth(site: BorderSite) -> void:
	var normal: Vector3 = site.normal
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var ground: Callable = site.ground
	# along the side the same way in both rooms of the edge (as _plan_natural()'s slots), and in toward the room
	var along_dir: Vector3 = tangent * (tangent.x + tangent.z)
	var inward: Vector3 = -normal
	var line_turn: float = atan2(-along_dir.z, along_dir.x)
	var mid: Color = NatureKit.HEDGE_SHADES[GROWTH_SHADE]
	var trees: Array[String] = site.trees
	var node := Node3D.new()
	var stood: int = 0
	for piece: Dictionary in GrowthBarrier.plan(site.key, site.look, site.dense, site.gaps, site.light):
		var foot: Vector3 = piece["foot"]
		if foot.x < site.cover.x or foot.x > site.cover.y or RoomTrees.spans_hold(site.kept, foot.x):
			continue
		var layer: String = piece["layer"]
		var local_dir: Vector3 = piece["dir"]
		var dir: Vector3 = (along_dir * local_dir.x + Vector3.UP * local_dir.y + inward * local_dir.z).normalized()
		var size: float = piece["size"]
		var radius: float = piece["radius"]
		var pick: float = piece["pick"]
		var darker: float = lerpf(1.0, 1.0 - GROWTH_DARK, float(piece["dark"]))
		var shade_colour := Color(darker, darker, darker)
		var mesh: Mesh = null
		var basis := Basis.IDENTITY
		var lift: float = 0.0
		var kit_shade: int = -1
		var shadow: int = BarrierBatch.SHADOW_NONE
		var model: Mesh = ModelSet.growth_mesh(site, layer, pick)   # the model set's, drawn as a kit piece (PERF.35)
		if model != null:
			mesh = model
			basis = ModelSet.growth_basis(model, layer, size, pick, line_turn, dir)
			kit_shade = int(pick * 1000.0) % site.shades
			shadow = BarrierBatch.SHADOW_TREE if layer in ["stem", "snag"] else BarrierBatch.SHADOW_NONE
			layer = "model"
		match layer:
			"tree":
				if trees.is_empty():
					continue
				var name: String = trees[int(pick * trees.size()) % trees.size()]
				mesh = site.mesh(name)
				if mesh == null:
					continue
				basis = Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, float(piece["yaw"])).scaled(Vector3.ONE * site.scale_for(name, size))
				lift = -0.15
				kit_shade = int(pick * 1000.0) % site.shades
				shadow = BarrierBatch.SHADOW_TREE
			"core", "scrub":
				var name: String = site.mass if layer == "core" else site.scrub
				mesh = site.mesh("hedge:" + name)
				if mesh == null:
					continue
				var bounds: AABB = mesh.get_aabb()
				var stretch := Vector3(radius * 2.0 / maxf(bounds.size.x, 0.01), size / maxf(bounds.size.y, 0.01),
					radius * 1.7 / maxf(bounds.size.z, 0.01))
				basis = Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, line_turn + float(piece["yaw"])) * Basis.from_scale(stretch)
				lift = -size * 0.1
				var step: int = int(pick * 997.0) % NatureKit.HEDGE_SHADES.size()
				var tone: Color = NatureKit.HEDGE_SHADES[step]
				shade_colour = Color(tone.r / mid.r, tone.g / mid.g, tone.b / mid.b) * darker
				shadow = BarrierBatch.SHADOW_TREE if layer == "core" else BarrierBatch.SHADOW_NONE
			"stem", "snag":
				# a snag is the stem's mesh in deadwood's grey, thicker
				mesh = site.mesh("stem")
				var girth: float = SNAG_GIRTH if layer == "snag" else 1.0
				basis = Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, float(piece["yaw"])) * Basis.from_scale(Vector3(girth, 1.0, girth) * size)
				lift = -0.1
			"bramble":
				mesh = site.mesh("bramble")
				basis = Basis(Vector3.UP, line_turn + float(piece["yaw"])).scaled(Vector3.ONE * size)
				lift = -0.05
			"log":
				# a fallen trunk (GrowthStems "trunk", along x about its middle, its root plate at -x): propped, its middle as high as the
				# prop lifts it, its low end on the ground, a little sunk
				mesh = site.mesh("trunk")
				basis = Basis(Quaternion(Vector3.RIGHT, dir)) * Basis(Vector3.RIGHT, pick * TAU).scaled(Vector3.ONE * size)
				lift = size * (0.5 * dir.y + GrowthStems.TRUNK_RADIUS * 0.6)
		if layer in ["stem", "snag", "bramble", "log"]:
			# generated wood: drawn as a kit piece, its tone over the bark
			kit_shade = int(pick * 1000.0) % site.shades
			shade_colour = GrowthStems.tone_of("trunk" if layer == "log" else layer) * lerpf(1.0, darker, 0.6)
		scratch(node)
		node.basis = basis
		node.position = site.off_the_lines(site.line + along_dir * foot.x + inward * foot.z, radius, ACCENT_IN.x)
		if site.in_kept_clear(node.position, radius + ACCENT_CLEAR) or on_a_face(ground, node.position):
			continue
		Placement.place(node, Placement.spot(ground, Vector2.INF, lift), Placement.Footing.SLOPE)
		# a mass's shade is in its colour, a kit piece's is MapRoomView.SHADES' (lay_border())
		_lay(site, node, mesh, kit_shade, shade_colour, site.accent, false, false, shadow)
		stood += 1
	node.free()
	site.stood = stood

## How much shorter than its length a piece of a built run is laid along it, so the next one meets it with no light between.
const RUN_OVERLAP: float = 0.04
## How far a built run keeps from the side's middle where a door stands in it (a gate in a fence, a gateway in a wall): the door's
## posts, past its half width; on a side a way leaves by with no door, a piece's middle keeps ACCENT_GAP off it, as the natural ones.
const RUN_DOOR_GAP: float = 1.6

## A built run (a wall, a fence) along the side of `site`, in the room's frame (border_holder()): one depth from the side, its pieces laid end to
## end from the side's ends (the side's seed choosing each), each turned along the line by its own longest side (the kit's walls lie
## along x or z), pitched along the line to the ground and set into it by what the ground falls across it (Placement SLOPE with
## `lean_along`), so the wall runs continuous and follows the land (8739 Broad Ridge, review 2026-10-18 E17). The run opens only at a
## way: a door's posts (RUN_DOOR_GAP), a level exit's gap, a way up or down (way_spans(), kept_clear), a cliff's face; the pieces of the
## stretch `cover` stand.
static func _plan_built(site: BorderSite) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = site.key.hash()
	var normal: Vector3 = site.normal
	var line: Vector3 = site.line
	var accent: String = site.accent
	var opening: bool = site.opening
	var ground: Callable = site.ground
	var spec: Dictionary = site.spec
	var cover: Vector2 = site.cover
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var axis: Vector3 = tangent * (tangent.x + tangent.z)
	var kept: Array[Vector2] = site.kept
	var door: bool = site.door
	var depth: float = rng.randf_range(ACCENT_IN.x + 0.2, ACCENT_IN.x + 0.9)
	# A closed run ends short of the corners; the stubs either side of an exit's gap reach a little further, to the next side's line.
	var end: float = Grid.SIZE * 0.5 - (1.0 if opening or door else ACCENT_IN.x + 0.3)
	var last: String = ""
	var stood: int = 0
	var step: int = 0
	# The stretches laid, each from its start one way: the whole side, or from each end in toward a way's gap.
	var stretches: Array[Vector2] = [Vector2(-end, 1.0)]
	if opening or door:
		stretches.append(Vector2(end, -1.0))
	var node := Node3D.new()
	for stretch_of: Vector2 in stretches:
		var at: float = stretch_of.x
		var way: float = stretch_of.y
		var limit: float = end if not (opening or door) else (RUN_DOOR_GAP if door else 0.0)
		while (at < limit if way > 0.0 else at > -limit) if not (opening or door) else (absf(at) > limit):
			var piece: String = MapRoomView.pick_varied(rng, site.pool, last)
			last = piece
			var tall_range: Vector2 = spec["tall"]
			var tall: float = rng.randf_range(tall_range.x, tall_range.y)
			var shade: int = rng.randi() % site.shades
			step += 1
			var mesh: Mesh = site.mesh(piece)
			if mesh == null:
				break
			var box: AABB = mesh.get_aabb()
			var long_z: bool = box.size.z > box.size.x
			var s: float = site.scale_for(piece, tall)
			var stretch: float = float(spec.get("stretch", 1.0))
			var length: float = (box.size.z if long_z else box.size.x) * s * stretch
			if length < 0.05:
				break
			# Room left before the stretch's limit (the far end, or a door's post); the last piece drawn out or in to it, unless that
			# would leave less than a short stub.
			var room_left: float = (limit - at) if way > 0.0 else (at - (-limit))
			if opening or door:
				room_left = absf(at) - limit
			if length > room_left:
				if room_left < length * 0.4:
					break
				stretch *= room_left / length
				length = room_left
			var middle: float = at + way * length * 0.5
			at += way * (length - RUN_OVERLAP)
			if middle < cover.x or middle > cover.y or not site.open_at(middle):
				continue
			# A level exit with no door keeps the site's gap clear round the middle of each piece (ACCENT_GAP, or an opening's
			# run_gap()), as the natural accents (borders_smoke).
			if opening and not door and absf(middle) < site.gap:
				break
			if RoomTrees.spans_hold(kept, middle):
				continue
			scratch(node)
			node.scale = Vector3(s, s, s * stretch) if long_z else Vector3(s * stretch, s, s)
			# the model's long side along the line
			node.rotation = Vector3(0.0, atan2(-axis.z, axis.x) - (PI * 0.5 if long_z else 0.0), 0.0)
			node.position = line - normal * depth + axis * middle
			var thick: float = (box.size.x if long_z else box.size.z) * s
			if site.in_kept_clear(node.position, maxf(thick, 0.3) * 0.5 + ACCENT_CLEAR) or on_a_face(ground, node.position):
				continue
			# Pitched along the line to the ground at its ends; set into the ground by what it falls across the piece's thickness.
			var half: float = length * 0.5
			var rise: float = float(ground.call(node.position + axis * half)) - float(ground.call(node.position - axis * half))
			if absf(atan2(rise, length)) > Placement.MAX_PITCH:
				continue
			var fall: float = absf(float(ground.call(node.position + normal * thick)) - float(ground.call(node.position - normal * thick)))
			var where: Placement.Spot = Placement.spot(ground, Vector2.INF, -(0.06 + fall * 0.5) - box.position.y * s)
			where.lean = true
			where.lean_along = axis
			where.box = box
			Placement.place(node, where, Placement.Footing.SLOPE)
			_lay(site, node, mesh, shade, Color.WHITE, accent, door)
			stood += 1
	node.free()
	site.stood = stood

## The index of MapRoomView.SHADES that is white: a batch's material is its piece's at this shade, the shade going in the colour.
const WHITE_SHADE: int = 2

## `node` made ready to lay the next piece on: its transform and what Placement left on it cleared.
static func scratch(node: Node3D) -> void:
	node.transform = Transform3D.IDENTITY
	for meta: StringName in [Placement.META, Placement.WATER]:
		if node.has_meta(meta):
			node.remove_meta(meta)

## Whether the ground a little either way of `at` jumps by more than ACCENT_FACE (a cut's face runs through the spot).
static func on_a_face(ground: Callable, at: Vector3) -> bool:
	var low: float = INF
	var high: float = -INF
	for offset: Vector3 in [Vector3(0.35, 0.0, 0.0), Vector3(-0.35, 0.0, 0.0), Vector3(0.0, 0.0, 0.35), Vector3(0.0, 0.0, -0.35), Vector3.ZERO]:
		var h: float = float(ground.call(at + offset))
		low = minf(low, h)
		high = maxf(high, h)
	return high - low > ACCENT_FACE

## One more piece by a border's run (a log by a wood's line, a cairn among a hill's stones), SLOPE, or nothing where it is missing.
static func _plan_extra(site: BorderSite, plane: Vector3, tangent: Vector3, run: float, slot: float, depth: float, tall: float,
		lying: bool, rng: RandomNumberGenerator) -> void:
	var have: Array[String] = site.extras
	if have.is_empty() or absf(slot) > ACCENT_END:
		return
	var piece: String = have[rng.randi() % have.size()]
	var mesh: Mesh = site.mesh(piece)
	if mesh == null:
		return
	var s: float = site.scale_for(piece, tall)
	var node := Node3D.new()
	node.scale = Vector3.ONE * s
	# a log lies along the side, turned a little; anything else any way
	node.rotation = Vector3(0.0, (atan2(-tangent.z, tangent.x) + rng.randf_range(-0.5, 0.5)) if lying else rng.randf_range(0.0, TAU), 0.0)
	node.position = plane - site.normal * maxf(depth, ACCENT_IN.x + 0.4) + tangent * clampf(slot, -ACCENT_END, ACCENT_END) * run
	node.position = site.off_the_lines(node.position, site.radius_of(piece) * s, ACCENT_IN.x)
	# kept off an exit's gap, what the room keeps clear and a face, as the run's own pieces
	if (site.opening and absf(site.along(node.position)) < ACCENT_GAP) \
			or site.in_kept_clear(node.position, site.radius_of(piece) * s + ACCENT_CLEAR) or on_a_face(site.ground, node.position) \
			or against_a_face(site.ground, node.position, site.radius_of(piece) * s, site.height_of(piece) * s):
		node.free()
		return
	var r0: float = site.radius_of(piece)
	var where: Placement.Spot = Placement.spot(site.ground, Vector2.INF, -site.height_of(piece) * s * 0.15)
	where.lean = true
	where.box = AABB(Vector3(-r0, 0.0, -r0), Vector3(r0 * 2.0, site.height_of(piece), r0 * 2.0))
	Placement.place(node, where, Placement.Footing.SLOPE)
	# a cairn is rock standing as land, a log is not (SightLand)
	_lay(site, node, mesh, rng.randi() % site.shades, Color.WHITE, "extra", false, not lying)
	node.free()

## A post-and-rail fence of timber across a whole side (`plane` its middle), each post on the ground where it stands, as a
## country fence is built (fence_mesh()): a town's fence edge in a room that
## bands no side (SidePlan.FENCE). One mesh, one piece of `batch` (its accent "fence"), fading with the side.
static func fence_run(view: MapRoomView, batch: BarrierBatch, side: int, plane: Vector3) -> void:
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), plane)
	var timber: ShaderMaterial = Palette.shade(null, RoomDoors.GATE_TIMBER, 1.0, 0.0, Palette.DETAIL_NONE)
	var half_side: float = Grid.SIZE * 0.5
	var count: int = maxi(1, ceili(2.0 * half_side / RoomDoors.FENCE_BAY))
	var posts: Array[float] = []
	for i: int in range(count + 1):
		posts.append(-half_side + i * 2.0 * half_side / count)
	var rng := RandomNumberGenerator.new()
	rng.seed = (view.edge_key(side) + ":town-fence").hash()
	batch.add(fence_mesh(view, batch.holder, turn, posts, CourseHeights.of("fence"), false, rng), turn, timber, Color.WHITE, 0.0,
		"fence")

## What lies at the foot of a bank or a hedge: a stone or two broken off it, now and then a slab
## of scree, a tuft of grass or a fern. On the room's side, never across the walkable cross, and
## not in water or indoors, where a tuft would float. Into `batch` (inline_run()).
static func dress_foot(view: MapRoomView, batch: BarrierBatch, side: int, plane: Vector3, offset: float, kind: String,
		rng: RandomNumberGenerator, side_lift: float = 0.0) -> void:
	if view.indoor or view.terrain in Vocab.terrain("water_and_under"):
		return
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	var wanted: Array[String] = []
	for i: int in range(rng.randi_range(0, 2) if kind == "rock" else rng.randi_range(0, 1)):
		var feet: Array[String] = NatureKit.present(NatureKit.FOOT_STONES)
		wanted.append(feet[rng.randi() % feet.size()])
	if kind == "rock" and rng.randf() < 0.22:
		wanted.append("scree")
	for i: int in range(rng.randi_range(0, 1) if kind == "rock" else rng.randi_range(0, 2)):
		wanted.append(NatureKit.FOOT_TUFTS[rng.randi() % NatureKit.FOOT_TUFTS.size()])
	for piece: String in wanted:
		var mesh: Mesh = NatureKit.mesh(piece)
		var along: float = offset + rng.randf_range(-0.9, 0.9)
		var inward: float = rng.randf_range(1.3, 2.1)
		if mesh == null or absf(along) < ActiveArea.WAY_HALF + 0.5:
			continue
		var node := Node3D.new()
		var stone: bool = piece in NatureKit.FOOT_STONES
		var size: Vector3
		if piece == "scree":
			var across: float = rng.randf_range(1.1, 1.7) / NatureKit.width_of(piece)
			size = Vector3(across, rng.randf_range(0.18, 0.3) / NatureKit.height_of(piece), across * rng.randf_range(0.6, 0.9))
		elif stone:
			size = Vector3.ONE * rng.randf_range(0.2, 0.45) / NatureKit.height_of(piece)
		else:
			size = Vector3.ONE * rng.randf_range(0.7, 1.2) / NatureKit.width_of(piece)
		node.scale = size
		node.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)
		node.position = plane - view.normals[side] * inward + tangent * along
		var reach: float = NatureKit.width_of(piece) * size.x * 0.5
		var slope: Vector3 = RoomGroundFrame.ground_slope(view, node.position, tangent, view.normals[side])
		if slope.length() > RoomBands.STEEP_BANK and piece != "scree":
			# A steep slope keeps only its scree: a pebble or a tuft on it was buried whole, or stuck out of it.
			node.free()
			continue
		# A stone or scree bedded in the turf rather than set on it.
		var bedded: float = size.y * NatureKit.height_of(piece) * 0.3 if stone or piece == "scree" else 0.0
		if slope.length() > RoomBands.SLOPED_BANK:
			# Lying along the slope, as the bank's stones do (FIX.20).
			Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, slope, reach, tangent, view.normals[side],
				RoomBands.MAX_BANK_LEAN if stone or piece == "scree" else RoomBands.MAX_HEDGE_LEAN, true), -side_lift - bedded, view, batch.holder)
		else:
			# On the lowest ground under it: a slab of scree set by its middle stood off a falling slope (FIX.20).
			Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, reach, tangent, view.normals[side], true), -side_lift - bedded, view, batch.holder)
		if stone or piece == "scree":
			RoomHedges.lay(batch, node, mesh, view.shaded_material(mesh, WHITE_SHADE),
				view.SHADES[rng.randi() % view.SHADES.size()] * bank_tone(view, side, view.edge_key(side) + ":" + kind, -1), RoomHedges.FOOT)
		else:
			RoomHedges.lay(batch, node, mesh, view.kit_material(mesh), Color.WHITE, RoomHedges.FOOT)

## The tone a bank's stone is drawn in (NatureKit.ROCK_TONES): one for the whole edge, seeded by it so both rooms
## draw the same, and now and then another for a stone (`step`, its slot; -1 for what lies at the bank's foot, which
## takes the edge's own). Wet and dark along water, else warm, neutral, cool or dark: "I think I didn't like full
## all-white rocks everywhere." Both rooms see the water where there is some, as hedge_lean() reads it.
static func bank_tone(view: MapRoomView, side: int, key: String, step: int) -> Color:
	return bank_tone_of(bank_wet(view, side), key, step)

## Whether the edge of `side` is wet for its stones' tone: a wet terrain, or water along the side (the ground's water_edges).
static func bank_wet(view: MapRoomView, side: int) -> bool:
	var wet: bool = view.terrain in RoomHedges.HEDGE_WET
	var ground := view.get_node_or_null("Ground/TerrainSurface") as MeshInstance3D
	var shader: ShaderMaterial = (ground.material_override as ShaderMaterial) if ground != null else null
	var water: Variant = shader.get_shader_parameter("water_edges") if shader != null else null
	if water is Vector4 and (water as Vector4)[side] > 0.5:
		wet = true
	return wet

## bank_tone() of an edge whose wetness is known (`wet`): reads nothing of the room (BorderSite's plans on a worker).
static func bank_tone_of(wet: bool, key: String, step: int) -> Color:
	var weights: Dictionary = {"wet": 3, "dark": 2, "neutral": 2, "warm": 1} if wet else {"warm": 3, "neutral": 3, "cool": 2, "dark": 2}
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":tone").hash()
	var tone: String = NatureKit.draw_tone(weights, rng)
	if step >= 0:
		var own := RandomNumberGenerator.new()
		own.seed = (key + ":tone:" + str(step)).hash()
		if own.randf() < 0.25:
			tone = NatureKit.draw_tone(weights, own)
	return NatureKit.ROCK_TONES[tone]

## A run of fence in the side's frame (`turn` inside `holder`) as one mesh: a post at each of `posts` (along the side),
## stood on the ground there, a little out of plumb and of differing height, and two rails from each post's top to the
## next; for a palisade a pointed stake at each and one rail behind them. `ends` false leaves the first and the last
## post out, for a gate's bay between posts that stand already.
static func fence_mesh(view: MapRoomView, holder: Node3D, turn: Transform3D, posts: Array[float], height: float, palisade: bool,
		rng: RandomNumberGenerator, ends: bool = true) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := BoxMesh.new()
	var feet: Array[float] = []
	for x: float in posts:
		feet.append(RoomDoors.ground_at(view, holder, turn, Vector3(x, 0.0, 0.0)))
	for i: int in range(posts.size()):
		if not ends and (i == 0 or i == posts.size() - 1):
			continue
		var tall: float = height + rng.randf_range(-0.08, 0.1) + 0.25
		var thick: float = 0.2 if palisade else 0.14
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)) * Basis(Vector3.RIGHT, rng.randf_range(-0.04, 0.04))
		GpuReadback.append(tool, bar, 0, Transform3D(lean * Basis.from_scale(Vector3(thick, tall, thick)),
			Vector3(posts[i], feet[i] - 0.25 + tall * 0.5, 0.0)))
		if palisade:
			# The stake's point: a box turned on its edge over the top.
			GpuReadback.append(tool, bar, 0, Transform3D(lean * Basis(Vector3.BACK, PI / 4.0) * Basis.from_scale(Vector3(thick * 0.7, thick * 0.7, thick)),
				Vector3(posts[i], feet[i] - 0.25 + tall, 0.0)))
	var levels: Array[float] = [height * 0.45, height * 0.88]
	if palisade:
		levels.assign([height * 0.75])
	for i: int in range(posts.size() - 1):
		for level: float in levels:
			var a := Vector3(posts[i], feet[i] + level, 0.0 if not palisade else -0.16)
			var b := Vector3(posts[i + 1], feet[i + 1] + level, a.z)
			var span: Vector3 = b - a
			var turned := Basis(Vector3.BACK, atan2(span.y, span.x))
			GpuReadback.append(tool, bar, 0, Transform3D(turned * Basis.from_scale(Vector3(span.length() + 0.1, 0.1, 0.07)), (a + b) * 0.5))
	tool.generate_normals()
	return GpuReadback.made(tool)
