class_name RoomBorders
extends RefCounted
const LapSpy_room_borders = preload("res://tools/lap_spy.gd")
## The borders of a room's closed sides that are not a band: the run of a bank or a hedge along a
## side (build_natural_boundary()), the accents of a side the land holds (build_land_border(): rocks, a lip, cairns, a wall,
## a hedge, a fence, trees, reeds) and whether a side is a cliff whose face is its border (cliff_side()), a town's fence, and
## the tone of a bank's stones. Moved out of RoomBands as a group (R4 of docs/tasks/optimize/PLAN.md); each function takes
## the room it builds in as `view`, and reads what the room is built from through `view.room_build` (RoomBuild).

static func clean_tops_beside(view: MapRoomView) -> Array[Rect2]:
	LapSpy_room_borders.lap("room_borders:10")
	var rects: Array[Rect2] = []
	LapSpy_room_borders.lap("room_borders:11")
	if view.room_build == null:
		LapSpy_room_borders.lap("room_borders:12")
		return rects
	LapSpy_room_borders.lap("room_borders:13")
	var layout: MapLayout = view.room_build.layout
	LapSpy_room_borders.lap("room_borders:14")
	var catalogue: MapCatalogue = view.room_build.catalogue
	LapSpy_room_borders.lap("room_borders:15")
	var centre: Vector2 = layout.centre_of(view.id)
	LapSpy_room_borders.lap("room_borders:16")
	for side: int in range(4):
		LapSpy_room_borders.lap("room_borders:17")
		for other: Variant in layout.beside(view.id, side):
			LapSpy_room_borders.lap("room_borders:18")
			if not TerrainPlacing.clean_top(catalogue.room_table.name_of(str(other))):
				LapSpy_room_borders.lap("room_borders:19")
				continue
			LapSpy_room_borders.lap("room_borders:20")
			var rect: Rect2 = layout.rect_of(str(other))
			LapSpy_room_borders.lap("room_borders:21")
			var middle: Vector2 = rect.get_center() - centre
			LapSpy_room_borders.lap("room_borders:22")
			var size: Vector2 = rect.size * Grid.SIZE
			LapSpy_room_borders.lap("room_borders:23")
			rects.append(Rect2(Vector2(middle.x * Grid.SIZE, -middle.y * Grid.SIZE) - size * 0.5, size))
	LapSpy_room_borders.lap("room_borders:24")
	return rects

static func faces_clean_top(view: MapRoomView, side: int) -> bool:
	LapSpy_room_borders.lap("room_borders:27")
	if view.room_build == null:
		LapSpy_room_borders.lap("room_borders:28")
		return false
	LapSpy_room_borders.lap("room_borders:29")
	var catalogue: MapCatalogue = view.room_build.catalogue
	LapSpy_room_borders.lap("room_borders:30")
	for other: Variant in view.room_build.layout.beside(view.id, side):
		LapSpy_room_borders.lap("room_borders:31")
		if TerrainPlacing.clean_top(catalogue.room_table.name_of(str(other))):
			LapSpy_room_borders.lap("room_borders:32")
			return true
	LapSpy_room_borders.lap("room_borders:33")
	return false

## The group of a side's frame that holds a natural barrier (hedge, bank, rock, growth; a group, not a meta, so that room_fingerprint does not see it): tools/frame_cost_probe.gd and
## tools/long_frames_probe.gd find the barrier sides by it. Nothing reads it in the game.
const BARRIER: StringName = &"barrier_side"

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
	LapSpy_room_borders.lap("room_borders:56")
	var opening: bool = stretch["opening"]
	LapSpy_room_borders.lap("room_borders:57")
	var door: bool = stretch["door"]
	LapSpy_room_borders.lap("room_borders:58")
	var centre: float = stretch["centre"]
	LapSpy_room_borders.lap("room_borders:59")
	var half_span: float = stretch["half_span"]
	LapSpy_room_borders.lap("room_borders:60")
	var surface: Node3D = batch.holder
	LapSpy_room_borders.lap("room_borders:61")
	var accent: String = INLINE_ROCK if kind == "rock" else INLINE_HEDGE
	LapSpy_room_borders.lap("room_borders:62")
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	# Where a way up or down stands against this side (MapElevation), the run leaves it room.
	LapSpy_room_borders.lap("room_borders:64")
	var kept: Array[Vector2] = RoomTrees.way_spans(view, side)
	# Which way this room's tangent runs along the edge, so that a stone's slot is counted from
	# the same end in both rooms.
	LapSpy_room_borders.lap("room_borders:67")
	var run: float = tangent.x + tangent.z
	LapSpy_room_borders.lap("room_borders:68")
	var pool: Array[String] = NatureKit.present(NatureKit.BANK_ROCKS) if kind == "rock" else NatureKit.HEDGE_PLANTS
	LapSpy_room_borders.lap("room_borders:69")
	var key: String = view.edge_key(side) + ":" + kind
	LapSpy_room_borders.lap("room_borders:70")
	var last: String = ""
	LapSpy_room_borders.lap("room_borders:71")
	for step: int in range(9):
		LapSpy_room_borders.lap("room_borders:72")
		var slot: float = -8.0 + step * 2.0
		# Only the stretch `half_span` either side of `centre`, a free door's slot (build_boundary()), and the
		# gap for the way at that slot.
		LapSpy_room_borders.lap("room_borders:75")
		if absf(slot - centre) > half_span:
			LapSpy_room_borders.lap("room_borders:76")
			continue
		LapSpy_room_borders.lap("room_borders:77")
		if opening and absf(slot - centre) < (1.2 if door else 4.2 if side < view.wide_sides.size() and view.wide_sides[side] else 2.2):
			LapSpy_room_borders.lap("room_borders:78")
			continue
		LapSpy_room_borders.lap("room_borders:79")
		if RoomTrees.spans_hold(kept, slot):
			LapSpy_room_borders.lap("room_borders:80")
			continue
		LapSpy_room_borders.lap("room_borders:81")
		var rng := RandomNumberGenerator.new()
		LapSpy_room_borders.lap("room_borders:82")
		rng.seed = (key + ":" + str(step)).hash()
		LapSpy_room_borders.lap("room_borders:83")
		var piece: String = MapRoomView.pick_varied(rng, pool, last)
		LapSpy_room_borders.lap("room_borders:84")
		last = piece
		LapSpy_room_borders.lap("room_borders:85")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_room_borders.lap("room_borders:86")
		if mesh == null:
			LapSpy_room_borders.lap("room_borders:87")
			continue
		# How steep the ground is where the slot meets the edge, the same point for both rooms (FIX.20). A slope
		# steeper than STEEP_BANK is the boundary itself: a hedge is not grown on it, and only about a third of a
		# bank's stones lie on it, smaller and deeper in. A draw of its own, so the stones' draws stay as they were.
		LapSpy_room_borders.lap("room_borders:91")
		var slope: Vector3 = RoomGroundFrame.ground_slope(view, plane + tangent * slot * run, tangent, view.normals[side])
		LapSpy_room_borders.lap("room_borders:92")
		var steep: bool = slope.length() > RoomBands.STEEP_BANK
		LapSpy_room_borders.lap("room_borders:93")
		var steep_rng := RandomNumberGenerator.new()
		LapSpy_room_borders.lap("room_borders:94")
		steep_rng.seed = (key + ":" + str(step) + ":steep").hash()
		LapSpy_room_borders.lap("room_borders:95")
		if steep and (kind != "rock" or steep_rng.randf() > 0.34):
			LapSpy_room_borders.lap("room_borders:96")
			continue
		# Nudged along the side, except beside an opening, whose gap stays where it was.
		LapSpy_room_borders.lap("room_borders:98")
		var nudge: float = 0.0 if opening and absf(slot - centre) < 4.5 else rng.randf_range(-0.35, 0.35)
		LapSpy_room_borders.lap("room_borders:99")
		var offset: float = (slot + nudge) * run
		LapSpy_room_borders.lap("room_borders:100")
		var node := Node3D.new()
		# A little wider than the two units between slots, so the stones lean into each other and
		# the bank stays a bank rather than a row of separate boulders.
		LapSpy_room_borders.lap("room_borders:103")
		var width: float = rng.randf_range(2.2, 3.1)
		LapSpy_room_borders.lap("room_borders:104")
		if opening and door and absf(slot + nudge - centre) < 2.2:
			# Beside the frame: no wider than reaches its post.
			LapSpy_room_borders.lap("room_borders:106")
			width = maxf(2.0 * (absf(slot + nudge - centre) - view.DOOR_POST - view.DOOR_POST_WIDTH / 2.0), 0.2)
		LapSpy_room_borders.lap("room_borders:107")
		var reach: float = NatureMeshes.drawn_radius_of(piece)
		LapSpy_room_borders.lap("room_borders:108")
		var spread: float = (width * 0.5) / reach if reach > 0.0 else 1.0
		LapSpy_room_borders.lap("room_borders:109")
		var roll: float = rng.randf()
		LapSpy_room_borders.lap("room_borders:110")
		var tall: float = (1.9 if kind == "rock" else 1.5) * (rng.randf_range(1.3, 1.55) if roll < 0.18
			else rng.randf_range(0.68, 0.82) if roll < 0.36 else rng.randf_range(0.85, 1.15))
		# A flat stone is not pulled up into a column to reach the height asked of it: it stays a
		# low stone, which is part of what breaks the line.
		LapSpy_room_borders.lap("room_borders:114")
		var lift: float = clampf(tall / NatureKit.height_of(piece), spread * 0.7, spread * 2.8)
		LapSpy_room_borders.lap("room_borders:115")
		var size := Vector3(spread, lift, spread * rng.randf_range(0.8, 1.15))
		LapSpy_room_borders.lap("room_borders:116")
		if steep:
			LapSpy_room_borders.lap("room_borders:117")
			size *= steep_rng.randf_range(0.6, 0.8)
			LapSpy_room_borders.lap("room_borders:118")
			width *= size.x / spread
		LapSpy_room_borders.lap("room_borders:119")
		node.scale = size
		LapSpy_room_borders.lap("room_borders:120")
		var tilt := Vector2(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1)) if kind == "rock" else Vector2.ZERO
		LapSpy_room_borders.lap("room_borders:121")
		node.rotation = Vector3(tilt.x, rng.randf_range(0.0, TAU), tilt.y)
		# Just inside the room's edge, some a little further in than others.
		LapSpy_room_borders.lap("room_borders:123")
		node.position = plane - view.normals[side] * rng.randf_range(0.15, 0.5) + tangent * offset
		# On shaped ground (hill country) the run follows the lie of the land: MapTerrain. A side lifted
		# to where the ground runs on to a raised room beside is lifted already by `side_lift`. At the lowest
		# ground under the stone, not at its middle: where the land falls away steeply along a side, a stone
		# set by its middle stood clear of the ground on its low side, with its shadow under it (TODO FIX.20).
		# On a slope the stone lies along it, leaning with the ground (lie_on_slope()) and bedded in: set level
		# on the lowest ground, it was buried by its whole width uphill and showed as a flat shelf jutting out of
		# the slope (FIX.20, the foot of the Redhorn Pass).
		LapSpy_room_borders.lap("room_borders:131")
		if slope.length() > RoomBands.SLOPED_BANK:
			LapSpy_room_borders.lap("room_borders:132")
			var height: float = NatureKit.height_of(piece) * size.y
			LapSpy_room_borders.lap("room_borders:133")
			var bedding: float = height * (steep_rng.randf_range(0.35, 0.45) if steep else 0.2)
			# A tipped stone is sunk by as much as its low edge would otherwise stand off the ground.
			LapSpy_room_borders.lap("room_borders:135")
			Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, RoomGroundFrame.ground_slope(view, node.position, tangent, view.normals[side]), width * 0.5,
				tangent, view.normals[side], RoomBands.MAX_BANK_LEAN if kind == "rock" else RoomBands.MAX_HEDGE_LEAN, true),
				-bedding - side_lift - (absf(tilt.x) + absf(tilt.y)) * width * 0.5, view, surface)
		else:
			LapSpy_room_borders.lap("room_borders:139")
			Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, width * 0.5, tangent, view.normals[side], true),
				-side_lift - (absf(tilt.x) + absf(tilt.y)) * width * 0.5, view, surface)
		LapSpy_room_borders.lap("room_borders:141")
		var colour: Color = view.SHADES[rng.randi() % view.SHADES.size()] * (bank_tone(view, side, key, step) if kind == "rock" else Color.WHITE)
		LapSpy_room_borders.lap("room_borders:142")
		RoomHedges.lay(batch, node, mesh, view.shaded_material(mesh, WHITE_SHADE), colour, accent)
		LapSpy_room_borders.lap("room_borders:143")
		dress_foot(view, batch, side, plane, offset, kind, rng, side_lift)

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
	# A city's wall the words put on the side (accents.side_words_accent(): Fornost's "the city wall stretches some thirty feet into the
	# air"): the ruined wall's fragments stood tall and close, a high broken line of masonry.
	# A palisade the words put on the side (accents.palisade_side(): Fornost's wooden wall round its living town): stakes close-set.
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

static func border_place(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> String:
	LapSpy_room_borders.lap("room_borders:189")
	return str(RoomBands.side_facts(view, side, catalogue).get("place", ""))

## The accents along one side of a room the land holds (see ACCENTS); on a side a way leaves by (`opening`) only the pieces either side
## of its gap. Every piece is laid in the room's own frame (border_holder(): a side cut into pieces, build_segments(), draws each piece
## in a frame stretched along the side, and a turned piece in it was sheared: 8739 Broad Ridge's dry-stone wall stood in slabs across
## its line, review 2026-10-18 E17), the run planned along the whole side from its edge's seed and each piece of the side keeping the
## stretch it covers, so the pieces of a side cut in two make one run.
static func build_land_border(view: MapRoomView, surface: Node3D, side: int, plane: Vector3, kind: String, opening: bool = false,
		forced: String = "") -> void:
	LapSpy_room_borders.lap("room_borders:198")
	var place: String = border_place(view, side)
	LapSpy_room_borders.lap("room_borders:199")
	if place.is_empty():
		LapSpy_room_borders.lap("room_borders:200")
		return
	# A water room borders only its sides toward land (land_across()): between two waters the water is the side.
	LapSpy_room_borders.lap("room_borders:202")
	if place == "water" and not land_across(view, side):
		LapSpy_room_borders.lap("room_borders:203")
		return
	# A way out by this side the side itself does not open (a way to a room not across it): its gap is kept all the same.
	LapSpy_room_borders.lap("room_borders:205")
	if not opening and view.room_build != null:
		LapSpy_room_borders.lap("room_borders:206")
		var ways: Array = TerrainPlacing.open_sides_of(view.room_build.catalogue, view.id, DiscoveryPolicy.of(view.room_build.catalogue))
		LapSpy_room_borders.lap("room_borders:207")
		opening = side < ways.size() and bool(ways[side])
	# A closed side that is a cliff is bordered by its face: no rock row, wall, hedge or fence along it (cliff_side()); a soft face
	# (clay, sandstone, a cut bank, chalk: the bake's faces) has its top and its foot dressed (FaceDressing, FEAT.91 package 8).
	LapSpy_room_borders.lap("room_borders:210")
	if not opening and cliff_side(view, side):
		LapSpy_room_borders.lap("room_borders:211")
		FaceDressing.dress(view, surface, side, plane)
		LapSpy_room_borders.lap("room_borders:212")
		return
	LapSpy_room_borders.lap("room_borders:213")
	var scree: bool = boulder_slope(view, side, kind)
	LapSpy_room_borders.lap("room_borders:214")
	var holder: Node3D = border_holder(view, surface)
	LapSpy_room_borders.lap("room_borders:215")
	var cover: Vector2 = side_cover(view, surface, side, plane)
	LapSpy_room_borders.lap("room_borders:216")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_borders.lap("room_borders:217")
	var line: Vector3 = normal * Grid.SIZE * 0.5
	LapSpy_room_borders.lap("room_borders:218")
	var ground: Callable = Placement.under_ground(view, holder)
	# A drop: the land just across the side stands well under the land just inside it, at the side's middle (this room the high side).
	LapSpy_room_borders.lap("room_borders:220")
	var inside: float = float(ground.call(line - normal * 1.5))
	LapSpy_room_borders.lap("room_borders:221")
	var across: float = float(ground.call(line + normal * 2.5))
	LapSpy_room_borders.lap("room_borders:222")
	var drop: bool = inside - across > CliffSide.LAND_STEP and place in ["mountains", "hills"]
	LapSpy_room_borders.lap("room_borders:223")
	var accent: String = forced if not forced.is_empty() else BakedEdges.accent_of(RoomBands.side_facts(view, side), kind, drop)
	LapSpy_room_borders.lap("room_borders:224")
	var key: String = view.edge_key(side) + ":border:" + accent
	# The land closes the side itself (rim_rule()): its rim carries no line of rock, cairns or wall, at most a few stones off the line;
	# where it closes part of the side, the run stands only on the stretches it leaves open.
	LapSpy_room_borders.lap("room_borders:227")
	var rim: Dictionary = {}
	LapSpy_room_borders.lap("room_borders:228")
	if not opening and not scree and accent in RIM_ACCENTS and not named_wall(view, side, kind):
		LapSpy_room_borders.lap("room_borders:229")
		rim = rim_rule(ground, line, normal, CliffSide.LAND_STEP, across_free(view, side))
		LapSpy_room_borders.lap("room_borders:230")
		if bool(rim["closed"]):
			LapSpy_room_borders.lap("room_borders:231")
			FaceDressing.dress(view, surface, side, plane)
			# each room its own few (seeded by the edge and the room): the two rooms' stones lie apart, not in pairs across the line
			LapSpy_room_borders.lap("room_borders:233")
			var few: Array[Dictionary] = BarrierRocks.rim_stones((view.edge_key(side) + ":rim:" + view.id).hash(),
				GraphicsSettings.live_barrier_detail() == "light")
			LapSpy_room_borders.lap("room_borders:235")
			if not few.is_empty():
				LapSpy_room_borders.lap("room_borders:236")
				var stones := BarrierBatch.new(holder, side)
				LapSpy_room_borders.lap("room_borders:237")
				if stones.own_edge(view):
					LapSpy_room_borders.lap("room_borders:238")
					build_rock_run(view, stones, border_site(view, holder, side, line, RIM_STONE, view.edge_key(side) + ":rim", false, cover,
						ground), false, few)
					LapSpy_room_borders.lap("room_borders:240")
					stones.commit()
			LapSpy_room_borders.lap("room_borders:241")
			return
	# A side of a wood or of brush is a barrier of growth (growth_side(), GrowthBarrier, FEAT.91 package 4): no row of trees.
	LapSpy_room_borders.lap("room_borders:243")
	var growth: bool = growth_side(view, side, kind, accent)
	LapSpy_room_borders.lap("room_borders:244")
	if not growth and not ACCENTS.has(accent):
		LapSpy_room_borders.lap("room_borders:245")
		return
	# One barrier per edge (EdgeLayer, FEAT.91 package 11): an edge the room across has built is that room's; this side claims it (it
	# shows and fades with this room too) and builds nothing. Else this side builds it into the layer's node for the edge.
	LapSpy_room_borders.lap("room_borders:248")
	var edges: EdgeLayer = shared_edges(view, side)
	LapSpy_room_borders.lap("room_borders:249")
	var edge: String = view.edge_key(side)
	LapSpy_room_borders.lap("room_borders:250")
	if edges != null and edges.taken(edge, view, side):
		LapSpy_room_borders.lap("room_borders:251")
		edges.claim(edge, view, side)
		LapSpy_room_borders.lap("room_borders:252")
		return
	LapSpy_room_borders.lap("room_borders:253")
	var site: BorderSite = border_site(view, holder, side, line, accent, key, opening, cover, ground)
	LapSpy_room_borders.lap("room_borders:254")
	if not rim.is_empty():
		LapSpy_room_borders.lap("room_borders:255")
		site.open.assign(rim["open"])
	LapSpy_room_borders.lap("room_borders:256")
	if edges != null:
		LapSpy_room_borders.lap("room_borders:257")
		site.edge_layer = edges
		LapSpy_room_borders.lap("room_borders:258")
		site.edge_key = edge
	# Rock: clusters of overlapping rock, a boulder slope where the words say scree (BarrierRocks, FEAT.91 package 10); laid here, not
	# on RoomPlans' worker (round 1).
	LapSpy_room_borders.lap("room_borders:261")
	if accent in ROCK_RUNS:
		LapSpy_room_borders.lap("room_borders:262")
		var rocks := BarrierBatch.new(holder, side)
		LapSpy_room_borders.lap("room_borders:263")
		if edges != null:
			LapSpy_room_borders.lap("room_borders:264")
			rocks.into_edge(edges, edge, view)
		LapSpy_room_borders.lap("room_borders:265")
		build_rock_run(view, rocks, site, scree)
		LapSpy_room_borders.lap("room_borders:266")
		rocks.commit()
		LapSpy_room_borders.lap("room_borders:267")
		return
	LapSpy_room_borders.lap("room_borders:268")
	if growth:
		LapSpy_room_borders.lap("room_borders:269")
		growth_site(view, site)
	else:
		LapSpy_room_borders.lap("room_borders:271")
		var spec: Dictionary = ACCENTS[accent]
		LapSpy_room_borders.lap("room_borders:272")
		var pool: Array[String] = []
		LapSpy_room_borders.lap("room_borders:273")
		pool.assign(spec["pieces"])
		LapSpy_room_borders.lap("room_borders:274")
		pool = NatureKit.present(pool)
		LapSpy_room_borders.lap("room_borders:275")
		if pool.is_empty():
			LapSpy_room_borders.lap("room_borders:276")
			return
		LapSpy_room_borders.lap("room_borders:277")
		run_site(view, site, spec, pool)
		# The opening a way through the side makes (BarrierOpening, FEAT.91 package 18): the run closes in to its flanks, and its
		# pieces are planned with the run's (plan_border()).
		LapSpy_room_borders.lap("room_borders:280")
		if opening:
			LapSpy_room_borders.lap("room_borders:281")
			BarrierOpening.opening_site(view, site, opening_of(view, side, accent))
	# The pieces as data first (plan_border()), then drawn as a batch a mesh (lay_border(), BarrierBatch, FEAT.91 package 2). A room
	# built in steps leaves a growth or natural run's plan to RoomPlans' worker (package 13): laid when its plan comes (RoomPlans.finish()).
	LapSpy_room_borders.lap("room_borders:284")
	site.holder = holder
	LapSpy_room_borders.lap("room_borders:285")
	site.at = holder.get_child_count()
	LapSpy_room_borders.lap("room_borders:286")
	if RoomPlans.plan(view, site):
		LapSpy_room_borders.lap("room_borders:287")
		return
	LapSpy_room_borders.lap("room_borders:288")
	lay_border(view, holder, site)
	# A wall or a fence on ground too steep for any of its pieces: the stones or the hedge the place grows instead.
	LapSpy_room_borders.lap("room_borders:290")
	if site.kind == "built" and site.stood == 0 and forced.is_empty() and not opening:
		LapSpy_room_borders.lap("room_borders:291")
		build_land_border(view, surface, side, plane, kind, opening, "cairns" if accent == "wall" else "hedge")

static func opening_of(view: MapRoomView, side: int, accent: String) -> String:
	LapSpy_room_borders.lap("room_borders:294")
	return str((RoomBands.side_facts(view, side).get("openings", {}) as Dictionary).get(accent, ""))

## What a side's run reads of the room, taken here on the main thread (BorderSite): the side, its line, accent, key, gap and stretch, the
## ground (Placement.frozen_ground(), else `ground` and the site planned on the main thread), the ways' spans, what the room keeps clear
## and the holder's frame into the room's.
static func border_site(view: MapRoomView, holder: Node3D, side: int, line: Vector3, accent: String, key: String, opening: bool,
		cover: Vector2, ground: Callable) -> BorderSite:
	LapSpy_room_borders.lap("room_borders:301")
	var site := BorderSite.new()
	LapSpy_room_borders.lap("room_borders:302")
	site.side = side
	LapSpy_room_borders.lap("room_borders:303")
	site.normal = view.normals[side]
	LapSpy_room_borders.lap("room_borders:304")
	site.line = line
	LapSpy_room_borders.lap("room_borders:305")
	site.accent = accent
	LapSpy_room_borders.lap("room_borders:306")
	site.key = key
	LapSpy_room_borders.lap("room_borders:307")
	site.opening = opening
	LapSpy_room_borders.lap("room_borders:308")
	site.gap = ACCENT_GAP
	LapSpy_room_borders.lap("room_borders:309")
	site.cover = cover
	LapSpy_room_borders.lap("room_borders:310")
	var frozen: Callable = Placement.frozen_ground(view, holder)
	LapSpy_room_borders.lap("room_borders:311")
	site.threaded = frozen.is_valid()
	LapSpy_room_borders.lap("room_borders:312")
	site.ground = frozen if site.threaded else ground
	LapSpy_room_borders.lap("room_borders:313")
	site.kept = RoomTrees.way_spans(view, side)
	LapSpy_room_borders.lap("room_borders:314")
	site.kept_clear = view.kept_clear.duplicate()
	LapSpy_room_borders.lap("room_borders:315")
	site.kept_clear.append_array(clean_tops_beside(view))
	LapSpy_room_borders.lap("room_borders:316")
	var to_view := Transform3D.IDENTITY
	LapSpy_room_borders.lap("room_borders:317")
	var node: Node = holder
	LapSpy_room_borders.lap("room_borders:318")
	while node != null and node != view and node is Node3D:
		LapSpy_room_borders.lap("room_borders:319")
		to_view = (node as Node3D).transform * to_view
		LapSpy_room_borders.lap("room_borders:320")
		node = node.get_parent()
	LapSpy_room_borders.lap("room_borders:321")
	site.linked = node == view
	LapSpy_room_borders.lap("room_borders:322")
	site.to_view = to_view
	LapSpy_room_borders.lap("room_borders:323")
	site.shades = view.SHADES.size()
	LapSpy_room_borders.lap("room_borders:324")
	return site

## A natural or a built run's site (`spec` ACCENTS', `pool` its pieces present): whether a door stands in the side, whether the edge is
## wet (bank_wet()), the pieces a cairn line's extra may be, and each piece's mesh and size.
static func run_site(view: MapRoomView, site: BorderSite, spec: Dictionary, pool: Array[String]) -> void:
	LapSpy_room_borders.lap("room_borders:329")
	site.kind = "built" if bool(spec["built"]) else "natural"
	LapSpy_room_borders.lap("room_borders:330")
	site.spec = spec
	LapSpy_room_borders.lap("room_borders:331")
	site.pool = pool
	LapSpy_room_borders.lap("room_borders:332")
	site.door = site.side < view.door_entries.size() and not (view.door_entries[site.side] as Dictionary).is_empty()
	LapSpy_room_borders.lap("room_borders:333")
	site.wet = bank_wet(view, site.side)
	LapSpy_room_borders.lap("room_borders:334")
	if site.accent == "cairns":
		LapSpy_room_borders.lap("room_borders:335")
		var extras: Array[String] = ["towers_rock_pile_cairn"]
		LapSpy_room_borders.lap("room_borders:336")
		site.extras = NatureKit.present(extras)
	LapSpy_room_borders.lap("room_borders:337")
	for piece: String in pool + site.extras:
		LapSpy_room_borders.lap("room_borders:338")
		site.meshes[piece] = NatureMeshes.mesh(piece)
		LapSpy_room_borders.lap("room_borders:339")
		site.sizes[piece] = [NatureKit.height_of(piece), NatureMeshes.drawn_radius_of(piece)]

## The pieces of `site` laid out (its `out`; how many stood in `stood`): a growth, a natural or a built run. Reads the site alone: on
## RoomPlans' worker with its lane held, or on the main thread (RoomPlans.plan(), now()).
static func plan_border(site: BorderSite) -> void:
	LapSpy_room_borders.lap("room_borders:344")
	match site.kind:
		"growth":
			LapSpy_room_borders.lap("room_borders:346")
			_plan_growth(site)
		"natural":
			LapSpy_room_borders.lap("room_borders:348")
			_plan_natural(site)
		"built":
			LapSpy_room_borders.lap("room_borders:350")
			_plan_built(site)
	LapSpy_room_borders.lap("room_borders:351")
	if site.kind in ["natural", "built"]:
		LapSpy_room_borders.lap("room_borders:352")
		BarrierOpening.plan_site(site)
	LapSpy_room_borders.lap("room_borders:353")
	site.planned = true

## The pieces planned for `site` drawn under `holder` (BarrierBatch), each in its material, on the main thread; its batches from child
## `at` on where given (a room built in steps: where they would have stood). How many batches.
static func lay_border(view: MapRoomView, holder: Node3D, site: BorderSite, at: int = -1) -> int:
	LapSpy_room_borders.lap("room_borders:358")
	var batch := BarrierBatch.new(holder, site.side)
	# An edge a room before this one laid while this side's plan was on the worker (EdgeLayer.taken()): claimed, nothing laid.
	LapSpy_room_borders.lap("room_borders:360")
	if site.edge_layer != null and not batch.into_edge(site.edge_layer, site.edge_key, view):
		LapSpy_room_borders.lap("room_borders:361")
		return 0
	LapSpy_room_borders.lap("room_borders:362")
	batch.growth = site.kind == "growth"
	# Each piece at its own shape and the room's scale where the room is drawn stretched or small (a room of a miniature, a room
	# a hand sized: RectIndex.shape_back()), as its props are: the view's turn back taken into the holder's frame. A miniature's
	# hedges and fences stood squeezed east and north to its scale and full height up, tall thin spikes (the Fornost ruins, the
	# user 2026-10-25: "Something is off in the way miniatures draw some models").
	LapSpy_room_borders.lap("room_borders:367")
	var carry: Basis = site.to_view.basis if site.linked else Basis.IDENTITY
	LapSpy_room_borders.lap("room_borders:368")
	var back: Basis = carry.inverse() * view.shape_back * carry
	LapSpy_room_borders.lap("room_borders:369")
	var post: Mesh = site.mesh("opening:post")
	LapSpy_room_borders.lap("room_borders:370")
	var timber := post.surface_get_material(0) as ShaderMaterial if post != null and post.get_surface_count() > 0 else null
	LapSpy_room_borders.lap("room_borders:371")
	for piece: Array in site.out:
		LapSpy_room_borders.lap("room_borders:372")
		var mesh: Mesh = piece[0]
		LapSpy_room_borders.lap("room_borders:373")
		var shade: int = piece[2]
		LapSpy_room_borders.lap("room_borders:374")
		var place: Transform3D = piece[1]
		LapSpy_room_borders.lap("room_borders:375")
		place.basis = back * place.basis
		LapSpy_room_borders.lap("room_borders:376")
		if shade >= 0:
			LapSpy_room_borders.lap("room_borders:377")
			var colour: Color = view.SHADES[clampi(shade, 0, view.SHADES.size() - 1)] * (piece[3] as Color)
			LapSpy_room_borders.lap("room_borders:378")
			batch.add(mesh, place, timber if mesh == post and timber != null else view.shaded_material(mesh, WHITE_SHADE), colour, piece[4], piece[5], piece[6], piece[7], piece[8])
		else:
			LapSpy_room_borders.lap("room_borders:380")
			batch.add(mesh, place, RoomHedges.hedge_material(view, mesh, GROWTH_SHADE), piece[3], piece[4], piece[5], piece[6], piece[7],
				piece[8])
	LapSpy_room_borders.lap("room_borders:382")
	return batch.commit(at)

## Runs the plans once on the main thread on made-up sites, a growth run of each look and the natural ones, open and closed (RoomPlans
## .warm(), godot#124010): their code is shared with what the main thread runs outside the lane (Placement, the ground, the tones).
static func warm_sites() -> float:
	LapSpy_room_borders.lap("room_borders:387")
	var sum: float = 0.0
	LapSpy_room_borders.lap("room_borders:388")
	var box := BoxMesh.new()
	LapSpy_room_borders.lap("room_borders:389")
	var flat: Callable = func(at: Vector3) -> float: return 0.1 * at.x
	LapSpy_room_borders.lap("room_borders:390")
	var kept_clear: Array[Rect2] = [Rect2(-1.0, -1.0, 2.0, 2.0)]
	LapSpy_room_borders.lap("room_borders:391")
	for kind: String in ["forest", "thicket", "rocks", "cairns", "hedge"]:
		LapSpy_room_borders.lap("room_borders:392")
		for opening: bool in [false, true]:
			LapSpy_room_borders.lap("room_borders:393")
			var site := BorderSite.new()
			LapSpy_room_borders.lap("room_borders:394")
			site.side = 1
			LapSpy_room_borders.lap("room_borders:395")
			site.normal = Vector3(1.0, 0.0, 0.0)
			LapSpy_room_borders.lap("room_borders:396")
			site.line = site.normal * Grid.SIZE * 0.5
			LapSpy_room_borders.lap("room_borders:397")
			site.key = "warm:" + kind
			LapSpy_room_borders.lap("room_borders:398")
			site.opening = opening
			LapSpy_room_borders.lap("room_borders:399")
			site.cover = Vector2(-INF, INF)
			LapSpy_room_borders.lap("room_borders:400")
			site.ground = flat
			LapSpy_room_borders.lap("room_borders:401")
			site.threaded = true
			LapSpy_room_borders.lap("room_borders:402")
			site.kept_clear = kept_clear
			LapSpy_room_borders.lap("room_borders:403")
			site.linked = true
			LapSpy_room_borders.lap("room_borders:404")
			site.shades = 3
			LapSpy_room_borders.lap("room_borders:405")
			if kind in ["forest", "thicket"]:
				LapSpy_room_borders.lap("room_borders:406")
				site.kind = "growth"
				LapSpy_room_borders.lap("room_borders:407")
				site.accent = "trees" if kind == "forest" else "hedge"
				LapSpy_room_borders.lap("room_borders:408")
				site.look = kind
				LapSpy_room_borders.lap("room_borders:409")
				if opening:
					LapSpy_room_borders.lap("room_borders:410")
					site.gaps.append(GrowthBarrier.exit_gap(site.key))
				LapSpy_room_borders.lap("room_borders:411")
				site.mass = "m"
				LapSpy_room_borders.lap("room_borders:412")
				site.scrub = "s"
				LapSpy_room_borders.lap("room_borders:413")
				site.trees.assign(["t"])
				LapSpy_room_borders.lap("room_borders:414")
				for name: String in ["t", "hedge:m", "hedge:s", "stem", "bramble", "trunk"]:
					LapSpy_room_borders.lap("room_borders:415")
					site.meshes[name] = box
			else:
				LapSpy_room_borders.lap("room_borders:417")
				site.kind = "natural"
				LapSpy_room_borders.lap("room_borders:418")
				site.accent = kind
				LapSpy_room_borders.lap("room_borders:419")
				site.spec = ACCENTS[kind]
				LapSpy_room_borders.lap("room_borders:420")
				site.pool.assign(["a", "b"])
				LapSpy_room_borders.lap("room_borders:421")
				site.extras.assign(["c"])
				LapSpy_room_borders.lap("room_borders:422")
				for name: String in ["a", "b", "c"]:
					LapSpy_room_borders.lap("room_borders:423")
					site.meshes[name] = box
				# an opening's plan (BarrierOpening.plan_site(), FEAT.91 package 18): a cleft of the kit's rocks
				LapSpy_room_borders.lap("room_borders:425")
				if opening:
					LapSpy_room_borders.lap("room_borders:426")
					site.opened = "cleft"
					LapSpy_room_borders.lap("room_borders:427")
					site.run_tall = (site.spec["tall"] as Vector2).y
					LapSpy_room_borders.lap("room_borders:428")
					for name: String in BarrierOpening.KIT_PIECES:
						LapSpy_room_borders.lap("room_borders:429")
						site.meshes[name] = box
			LapSpy_room_borders.lap("room_borders:430")
			plan_border(site)
			LapSpy_room_borders.lap("room_borders:431")
			sum += float(site.out.size())
	LapSpy_room_borders.lap("room_borders:432")
	return sum

## A piece planned (BorderSite.add()): `node` as Placement stood it, its lift as Placement's meta says.
static func _lay(site: BorderSite, node: Node3D, mesh: Mesh, shade: int, tone: Color, accent: String, door: bool = false,
		rock: Variant = null, shadow: int = BarrierBatch.SHADOW_DEFAULT) -> void:
	LapSpy_room_borders.lap("room_borders:437")
	var placed: Dictionary = node.get_meta(Placement.META, {})
	LapSpy_room_borders.lap("room_borders:438")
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
	LapSpy_room_borders.lap("room_borders:463")
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else view._catalogue
	LapSpy_room_borders.lap("room_borders:464")
	if catalogue == null:
		LapSpy_room_borders.lap("room_borders:465")
		return false
	LapSpy_room_borders.lap("room_borders:466")
	var water: Array[String] = Vocab.terrain("water_and_under")
	LapSpy_room_borders.lap("room_borders:467")
	var facing: String = BakedRooms.opposite(Grid.SIDES[side])
	LapSpy_room_borders.lap("room_borders:468")
	for other: Variant in rooms_across(view, side, catalogue):
		LapSpy_room_borders.lap("room_borders:469")
		if BakedRooms.word(catalogue, str(other), "floor_terrain") in water:
			LapSpy_room_borders.lap("room_borders:470")
			continue
		LapSpy_room_borders.lap("room_borders:471")
		if facing in BakedRooms.record(catalogue, str(other), "waterfront").get("water_sides", []):
			LapSpy_room_borders.lap("room_borders:472")
			continue
		LapSpy_room_borders.lap("room_borders:473")
		return true
	LapSpy_room_borders.lap("room_borders:474")
	return false

## Whether no room is across side `side` of `view`: the rim rule then reads the whole cell across (RIM_ACROSS_FREE).
static func across_free(view: MapRoomView, side: int) -> bool:
	LapSpy_room_borders.lap("room_borders:478")
	var catalogue: MapCatalogue = view.room_build.catalogue if view.room_build != null else view._catalogue
	LapSpy_room_borders.lap("room_borders:479")
	return catalogue != null and rooms_across(view, side, catalogue).is_empty()

## The rooms across side `side` of `view` (a side cut into pieces: its piece's).
static func rooms_across(view: MapRoomView, side: int, catalogue: MapCatalogue) -> Array:
	LapSpy_room_borders.lap("room_borders:483")
	return view._piece["rooms"] if not view._piece.is_empty() else catalogue.layout.beside(view.id, side)

## The land's step across a side at each of CliffSide.CLIFF_ALONG's points (along it from its middle, as BorderSite.along()), `line` the side's
## middle on the cell line and `normal` its outward normal in the frame `ground` reads: the steep part (CliffSide.steep_part()) of the profile
## from RIM_INSIDE's deepest point in to RIM_ACROSS's furthest out; or, where it is TALL_STEP at least, the steep part to
## RIM_ACROSS_FREE where `free` (no room across; begun by FREE_BEGIN across) and the part TALL_SLOPE steep to RIM_ACROSS, whichever is more.
static func rim_steps(ground: Callable, line: Vector3, normal: Vector3, free: bool = false, reach: float = 1.0) -> PackedFloat32Array:
	# A room drawn at a smaller scale (a land room of a miniature, `reach` 1 / its scale) reads its frame's distances smaller
	# than the land's heights: it reads `reach` times as far across, and the land is as steep there per unit of the frame as a
	# slope divided by `reach`.
	LapSpy_room_borders.lap("room_borders:493")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_borders.lap("room_borders:494")
	var axis: Vector3 = tangent * (tangent.x + tangent.z)
	LapSpy_room_borders.lap("room_borders:495")
	var steps := PackedFloat32Array()
	LapSpy_room_borders.lap("room_borders:496")
	for along: float in CliffSide.CLIFF_ALONG:
		LapSpy_room_borders.lap("room_borders:497")
		var from: Vector3 = line - normal * RIM_INSIDE.back() + axis * along
		LapSpy_room_borders.lap("room_borders:498")
		var near: Vector3 = line + normal * RIM_ACROSS.back() * reach + axis * along
		LapSpy_room_borders.lap("room_borders:499")
		var step: float = CliffSide.steep_part(ground, from, near, CliffSide.STEEP_SLOPE / reach)
		LapSpy_room_borders.lap("room_borders:500")
		var tall: float = CliffSide.steep_part(ground, from, near, TALL_SLOPE / reach)
		LapSpy_room_borders.lap("room_borders:501")
		if free:
			LapSpy_room_borders.lap("room_borders:502")
			tall = maxf(tall, CliffSide.steep_part(ground, from, line + normal * RIM_ACROSS_FREE * reach + axis * along, CliffSide.STEEP_SLOPE / reach,
				RIM_INSIDE.back() + FREE_BEGIN * reach))
		LapSpy_room_borders.lap("room_borders:504")
		steps.append(maxf(step, tall) if tall >= TALL_STEP else step)
	LapSpy_room_borders.lap("room_borders:505")
	return steps

## The rim rule (the user, 2026-10-25: "I am still seeing a lot of rock-lines ... There are still lots of them on the edge of a cliff or high hill"; FEAT.91: a barrier closing a way is the land): where the land's face steps by more than `least` (CliffSide.LAND_STEP;
## a water room's closed side is the bake's) across a side (rim_steps()) at CliffSide.CLIFF_POINTS of CliffSide.CLIFF_ALONG's points, the land closes it ("closed": no line of rock, at most a few stones off it);
## where it steps at fewer, the stretches of the side round the points it leaves level are "open" (along it from its middle), and only
## those carry the run; where it steps nowhere, "open" is empty: the whole side carries it.
static func rim_rule(ground: Callable, line: Vector3, normal: Vector3, least: float = CliffSide.LAND_STEP, free: bool = false,
		reach: float = 1.0) -> Dictionary:
	LapSpy_room_borders.lap("room_borders:513")
	var steps: PackedFloat32Array = rim_steps(ground, line, normal, free, reach)
	LapSpy_room_borders.lap("room_borders:514")
	var closed: int = 0
	LapSpy_room_borders.lap("room_borders:515")
	for step: float in steps:
		LapSpy_room_borders.lap("room_borders:516")
		if step > least:
			LapSpy_room_borders.lap("room_borders:517")
			closed += 1
	LapSpy_room_borders.lap("room_borders:518")
	var open: Array[Vector2] = []
	LapSpy_room_borders.lap("room_borders:519")
	if closed > 0 and closed < CliffSide.CLIFF_POINTS:
		LapSpy_room_borders.lap("room_borders:520")
		var end: float = Grid.SIZE * 0.5 + 1.0
		LapSpy_room_borders.lap("room_borders:521")
		for i: int in range(steps.size()):
			LapSpy_room_borders.lap("room_borders:522")
			if steps[i] > least:
				LapSpy_room_borders.lap("room_borders:523")
				continue
			LapSpy_room_borders.lap("room_borders:524")
			var from: float = -end if i == 0 else (CliffSide.CLIFF_ALONG[i - 1] + CliffSide.CLIFF_ALONG[i]) * 0.5
			LapSpy_room_borders.lap("room_borders:525")
			var to: float = end if i == steps.size() - 1 else (CliffSide.CLIFF_ALONG[i] + CliffSide.CLIFF_ALONG[i + 1]) * 0.5
			LapSpy_room_borders.lap("room_borders:526")
			if not open.is_empty() and absf(open[open.size() - 1].y - from) < 0.001:
				LapSpy_room_borders.lap("room_borders:527")
				open[open.size() - 1].y = to
			else:
				LapSpy_room_borders.lap("room_borders:529")
				open.append(Vector2(from, to))
	LapSpy_room_borders.lap("room_borders:530")
	return {"closed": closed >= CliffSide.CLIFF_POINTS, "open": open, "steps": steps}

static func named_wall(view: MapRoomView, side: int, kind: String) -> bool:
	LapSpy_room_borders.lap("room_borders:533")
	return BakedEdges.class_in(RoomBands.side_facts(view, side), "named_wall", kind)

## Whether a side of `view` is a cliff whose face is its border (the user, 2026-10-20: "when a cliff already clarifies this - cliff means no exit in this direction"): the edge's one classification (CliffSide.of(), the same for both rooms of it, upper or lower),
## for a room the land holds. `catalogue` and `overlay` the view's own where not given (a test reading a view after its build).
static func cliff_side(view: MapRoomView, side: int, catalogue: MapCatalogue = null, overlay: MapOverlay = null) -> bool:
	LapSpy_room_borders.lap("room_borders:538")
	catalogue = catalogue if catalogue != null else view.room_build.catalogue if view.room_build != null else null
	LapSpy_room_borders.lap("room_borders:539")
	overlay = overlay if overlay != null else view.room_build.overlay if view.room_build != null else null
	LapSpy_room_borders.lap("room_borders:540")
	return catalogue != null and view.surfaced and CliffSide.of(catalogue, view.id, side).cliff()

## The node a side's accents stand under: `surface` where it is the room's own frame, else a child of it holding the room's frame
## (BorderAccents), so a piece stands, turns and keeps its proportions in the room's frame whatever the side's piece is drawn in.
static func border_holder(view: MapRoomView, surface: Node3D) -> Node3D:
	LapSpy_room_borders.lap("room_borders:545")
	var to_view: Transform3D = frame_to_view(view, surface)
	LapSpy_room_borders.lap("room_borders:546")
	if to_view.is_equal_approx(Transform3D.IDENTITY):
		LapSpy_room_borders.lap("room_borders:547")
		return surface
	LapSpy_room_borders.lap("room_borders:548")
	var made: Node3D = surface.get_node_or_null(^"BorderAccents") as Node3D
	LapSpy_room_borders.lap("room_borders:549")
	if made == null:
		LapSpy_room_borders.lap("room_borders:550")
		made = Node3D.new()
		LapSpy_room_borders.lap("room_borders:551")
		made.name = "BorderAccents"
		LapSpy_room_borders.lap("room_borders:552")
		surface.add_child(made)
	LapSpy_room_borders.lap("room_borders:553")
	made.transform = to_view.affine_inverse()
	LapSpy_room_borders.lap("room_borders:554")
	return made

## The transform from `node`'s frame into the room view's, IDENTITY where `node` is not under `view`.
static func frame_to_view(view: MapRoomView, node: Node) -> Transform3D:
	LapSpy_room_borders.lap("room_borders:558")
	var to_view := Transform3D.IDENTITY
	LapSpy_room_borders.lap("room_borders:559")
	var walk: Node = node
	LapSpy_room_borders.lap("room_borders:560")
	while walk != null and walk != view:
		LapSpy_room_borders.lap("room_borders:561")
		if not walk is Node3D:
			LapSpy_room_borders.lap("room_borders:562")
			return Transform3D.IDENTITY
		LapSpy_room_borders.lap("room_borders:563")
		to_view = (walk as Node3D).transform * to_view
		LapSpy_room_borders.lap("room_borders:564")
		walk = walk.get_parent()
	LapSpy_room_borders.lap("room_borders:565")
	return to_view if walk == view else Transform3D.IDENTITY

## The stretch of side `side` (along it in the room's frame, least and most) the side's piece drawn in `surface`, whose middle is
## `plane`, covers: the whole side for a side of one piece, its half for a side cut in two (build_segments()).
static func side_cover(view: MapRoomView, surface: Node3D, side: int, plane: Vector3) -> Vector2:
	LapSpy_room_borders.lap("room_borders:570")
	var to_view: Transform3D = frame_to_view(view, surface)
	LapSpy_room_borders.lap("room_borders:571")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_borders.lap("room_borders:572")
	var axis := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_borders.lap("room_borders:573")
	axis *= axis.x + axis.z
	LapSpy_room_borders.lap("room_borders:574")
	var middle: float = (to_view * plane).dot(axis)
	LapSpy_room_borders.lap("room_borders:575")
	var reach: float = (to_view.basis * axis).length() * Grid.SIZE * 0.5
	LapSpy_room_borders.lap("room_borders:576")
	return Vector2(middle - reach - 0.01, middle + reach + 0.01)

## A natural run (rocks, a lip, cairns, a hedge, trees, reeds) along the side of `site`, in the room's frame (border_holder()):
## irregular slots from the side's seed over the whole side, two rows on a closed side, each piece wandering in and out; the slots of
## the stretch `cover` stand, each laid on a scratch node through Placement and planned (_lay()).
static func _plan_natural(site: BorderSite) -> void:
	LapSpy_room_borders.lap("room_borders:582")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_borders.lap("room_borders:583")
	rng.seed = site.key.hash()
	LapSpy_room_borders.lap("room_borders:584")
	var side: int = site.side
	LapSpy_room_borders.lap("room_borders:585")
	var normal: Vector3 = site.normal
	LapSpy_room_borders.lap("room_borders:586")
	var line: Vector3 = site.line
	LapSpy_room_borders.lap("room_borders:587")
	var accent: String = site.accent
	LapSpy_room_borders.lap("room_borders:588")
	var key: String = site.key
	LapSpy_room_borders.lap("room_borders:589")
	var opening: bool = site.opening
	LapSpy_room_borders.lap("room_borders:590")
	var ground: Callable = site.ground
	LapSpy_room_borders.lap("room_borders:591")
	var spec: Dictionary = site.spec
	LapSpy_room_borders.lap("room_borders:592")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_borders.lap("room_borders:593")
	var run: float = tangent.x + tangent.z
	LapSpy_room_borders.lap("room_borders:594")
	var pitch: Vector2 = spec["pitch"]
	# The slots along the side, from one end, irregular; on an open side only the stretches beyond the gap.
	LapSpy_room_borders.lap("room_borders:596")
	var slots: Array[float] = []
	LapSpy_room_borders.lap("room_borders:597")
	var rows: PackedInt32Array = PackedInt32Array()
	LapSpy_room_borders.lap("room_borders:598")
	var row_count: int = 1 if opening else 2
	LapSpy_room_borders.lap("room_borders:599")
	for row: int in range(row_count):
		LapSpy_room_borders.lap("room_borders:600")
		var at: float = -ACCENT_END + rng.randf_range(0.0, pitch.x * 0.6) + (pitch.x * 0.5 if row == 1 else 0.0)
		LapSpy_room_borders.lap("room_borders:601")
		while at <= ACCENT_END:
			LapSpy_room_borders.lap("room_borders:602")
			if not opening or absf(at) >= site.gap:
				LapSpy_room_borders.lap("room_borders:603")
				slots.append(at)
				LapSpy_room_borders.lap("room_borders:604")
				rows.append(row)
			LapSpy_room_borders.lap("room_borders:605")
			at += rng.randf_range(pitch.x, pitch.y)
	LapSpy_room_borders.lap("room_borders:606")
	if opening and slots.is_empty():
		LapSpy_room_borders.lap("room_borders:607")
		slots.assign([-rng.randf_range(site.gap, ACCENT_END), rng.randf_range(site.gap, ACCENT_END)])
		LapSpy_room_borders.lap("room_borders:608")
		rows = PackedInt32Array([0, 0])
	LapSpy_room_borders.lap("room_borders:609")
	var last: String = ""
	LapSpy_room_borders.lap("room_borders:610")
	var step: int = 0
	LapSpy_room_borders.lap("room_borders:611")
	var stood: int = 0
	LapSpy_room_borders.lap("room_borders:612")
	var node := Node3D.new()
	LapSpy_room_borders.lap("room_borders:613")
	for slot_index: int in range(slots.size()):
		LapSpy_room_borders.lap("room_borders:614")
		var slot: float = slots[slot_index]
		LapSpy_room_borders.lap("room_borders:615")
		var row_in: float = ACCENT_ROW * float(rows[slot_index])
		LapSpy_room_borders.lap("room_borders:616")
		step += 1
		# every draw made for every slot, so the pieces of a side cut in two draw as the whole side would
		LapSpy_room_borders.lap("room_borders:618")
		var piece: String = MapRoomView.pick_varied(rng, site.pool, last)
		LapSpy_room_borders.lap("room_borders:619")
		last = piece
		LapSpy_room_borders.lap("room_borders:620")
		var tall_range: Vector2 = spec["tall"]
		LapSpy_room_borders.lap("room_borders:621")
		var tall: float = rng.randf_range(tall_range.x, tall_range.y) * (0.8 if row_in > 0.0 else 1.0)
		LapSpy_room_borders.lap("room_borders:622")
		var squash := Vector3(rng.randf_range(0.85, 1.15), 1.0, rng.randf_range(0.85, 1.15))
		LapSpy_room_borders.lap("room_borders:623")
		var turn: float = rng.randf_range(0.0, TAU)
		LapSpy_room_borders.lap("room_borders:624")
		var wander: float = rng.randf()
		LapSpy_room_borders.lap("room_borders:625")
		var shift: float = rng.randf_range(-0.4, 0.4)
		LapSpy_room_borders.lap("room_borders:626")
		var shade: int = rng.randi() % site.shades
		LapSpy_room_borders.lap("room_borders:627")
		var extra: float = rng.randf()
		LapSpy_room_borders.lap("room_borders:628")
		var extra_along: float = rng.randf_range(-0.7, 0.7)
		LapSpy_room_borders.lap("room_borders:629")
		if slot < site.cover.x or slot > site.cover.y or RoomTrees.spans_hold(site.kept, slot) or not site.open_at(slot):
			LapSpy_room_borders.lap("room_borders:630")
			continue
		LapSpy_room_borders.lap("room_borders:631")
		var mesh: Mesh = site.mesh(piece)
		LapSpy_room_borders.lap("room_borders:632")
		if mesh == null:
			LapSpy_room_borders.lap("room_borders:633")
			continue
		LapSpy_room_borders.lap("room_borders:634")
		var s: float = site.scale_for(piece, tall)
		LapSpy_room_borders.lap("room_borders:635")
		scratch(node)
		LapSpy_room_borders.lap("room_borders:636")
		var reach: float = site.radius_of(piece) * s
		LapSpy_room_borders.lap("room_borders:637")
		node.scale = Vector3(s, s, s) * squash
		LapSpy_room_borders.lap("room_borders:638")
		node.rotation = Vector3(0.0, turn, 0.0)
		LapSpy_room_borders.lap("room_borders:639")
		var wave: float = sin((slot * run + float(side) * 3.1) * 0.45 + float(absi(key.hash()) % 97)) * 0.5 + 0.5
		LapSpy_room_borders.lap("room_borders:640")
		var depth: float = lerpf(ACCENT_IN.x, ACCENT_IN.y, clampf(wave * 0.6 + wander * 0.4, 0.0, 1.0))
		# never on the cell line: a piece's middle at least its own half reach in from it, past ACCENT_IN's least
		LapSpy_room_borders.lap("room_borders:642")
		depth = maxf(depth, ACCENT_IN.x + minf(reach * 0.5, 1.2)) + row_in
		LapSpy_room_borders.lap("room_borders:643")
		var along_at: Vector3 = tangent * clampf(slot + shift, -ACCENT_END, ACCENT_END) * run
		LapSpy_room_borders.lap("room_borders:644")
		node.position = site.off_the_lines(line - normal * depth + along_at, reach, ACCENT_IN.x)
		# Never astride a cliff's face, a cut line through the spot: half of it would hang in the air. Where a face crosses part
		# of the side through the pieces' band the piece steps in off it, onto the face's top or its foot (ACCENT_FACE_IN); a
		# side the face runs along the whole of is a cliff and stands no pieces at all (cliff_side()).
		# A face rising through its footprint is one too (against_a_face(), FIX.299).
		LapSpy_room_borders.lap("room_borders:649")
		var height: float = site.height_of(piece) * node.scale.y
		LapSpy_room_borders.lap("room_borders:650")
		var further: float = 0.0
		LapSpy_room_borders.lap("room_borders:651")
		while (on_a_face(ground, node.position) or against_a_face(ground, node.position, reach, height)) and further < ACCENT_FACE_IN:
			LapSpy_room_borders.lap("room_borders:652")
			further += ACCENT_FACE_STEP
			LapSpy_room_borders.lap("room_borders:653")
			node.position = site.off_the_lines(line - normal * (depth + further) + along_at, reach, ACCENT_IN.x)
		# Off what stands in the room (RoomExits.keep_clear_of_spaces(): a space's footprint, a grown model reaching into it; its ways
		# up and down, keep_clear_of_ways()), by its reach and ACCENT_CLEAR more.
		LapSpy_room_borders.lap("room_borders:656")
		if site.in_kept_clear(node.position, reach + ACCENT_CLEAR) \
				or (opening and absf(site.along(node.position)) < site.gap) or on_a_face(ground, node.position) \
				or against_a_face(ground, node.position, reach, height) or not site.open_at(site.along(node.position)):
			LapSpy_room_borders.lap("room_borders:659")
			continue
		LapSpy_room_borders.lap("room_borders:660")
		var where: Placement.Spot = Placement.spot(ground, Vector2.INF, -height * float(spec["sink"]))
		LapSpy_room_borders.lap("room_borders:661")
		where.lean = accent in ["rocks", "lip", "cairns", "hedge"]
		LapSpy_room_borders.lap("room_borders:662")
		var r0: float = site.radius_of(piece)
		LapSpy_room_borders.lap("room_borders:663")
		where.box = AABB(Vector3(-r0, 0.0, -r0), Vector3(r0 * 2.0, site.height_of(piece), r0 * 2.0))
		LapSpy_room_borders.lap("room_borders:664")
		Placement.place(node, where, Placement.Footing.SLOPE)
		LapSpy_room_borders.lap("room_borders:665")
		var rock: bool = accent in ["rocks", "lip", "cairns"]
		LapSpy_room_borders.lap("room_borders:666")
		_lay(site, node, mesh, shade, bank_tone_of(site.wet, key, step) if rock else Color.WHITE, accent)
		LapSpy_room_borders.lap("room_borders:667")
		stood += 1
		# A stone or two at a cairn line.
		LapSpy_room_borders.lap("room_borders:669")
		if accent == "cairns" and extra < 0.35:
			LapSpy_room_borders.lap("room_borders:670")
			_plan_extra(site, line, tangent, run, slot + extra_along, depth + 0.6, 0.8 + extra, false, rng)
	LapSpy_room_borders.lap("room_borders:671")
	node.free()
	LapSpy_room_borders.lap("room_borders:672")
	site.stood = stood

## Whether a side is a boulder slope (the words' scree: 15161 "a steep slope covered by fallen boulders blocks your way south",
## MAPEDIT.9): a slope of rock and stones (BarrierRocks.plan() `slope`), never a scattering nor a bare face (FEAT.91 package 10).
static func boulder_slope(view: MapRoomView, side: int, kind: String) -> bool:
	LapSpy_room_borders.lap("room_borders:677")
	return kind == "rock" and str(RoomBands.side_style(view, side, kind).get("kind", "")) == "scree"

## Whether a room's sides go through the edge layer as the edges of its cell: a room of the world's grid drawn at full size, the only
## one at full size in its cell, whose edge keys (MapRoomView.edge_key(), by the cell) name its edges and no one else's. The rooms drawn
## smaller in its cell (a hut, a smial, a farmhouse drawn in the field: MapLayout.scale_of() under 1) do not take the cell's lines from
## it: Woodhall 2840 shares its cell with Josie's Smial 114940, and its fence along the Stockbrook stood in its own copy of the side,
## which the window did not show (FEAT.132). A miniature's room drawn smaller, a local space's and two full-size rooms of one cell keep
## a copy each as before: their cells' lines are not their edges.
static func edge_held(view: MapRoomView) -> bool:
	LapSpy_room_borders.lap("room_borders:686")
	if view.room_build == null or not view.ground_facts.has_cell():
		LapSpy_room_borders.lap("room_borders:687")
		return false
	LapSpy_room_borders.lap("room_borders:688")
	return cell_held(view.room_build.layout, view.id, view.cell())

## edge_held() of room `id` standing in `cell`, from the layout alone.
static func cell_held(layout: MapLayout, id: String, cell: Vector3i) -> bool:
	LapSpy_room_borders.lap("room_borders:692")
	if layout.frame_of(id) != MapLayout.WORLD or layout.scale_of(id) < 1.0 - MapLayout.RECT_EPSILON:
		LapSpy_room_borders.lap("room_borders:693")
		return false
	LapSpy_room_borders.lap("room_borders:694")
	for other: Variant in layout.rooms_at(MapLayout.WORLD, cell):
		LapSpy_room_borders.lap("room_borders:695")
		if str(other) != id and layout.scale_of(str(other)) >= 1.0 - MapLayout.RECT_EPSILON:
			LapSpy_room_borders.lap("room_borders:696")
			return false
	LapSpy_room_borders.lap("room_borders:697")
	return true

## The layer room `view` lays the pieces of its side `side`'s edge into as the edge's, else null: a room outside a window keeps them in
## its side's copy. A room whose cell's lines are its edges (edge_held()) where no room across is drawn smaller, and a full-size room of the
## world's frame whose side is such a room's edge (117903 Base of an Enormous Yew against 118087), else its copy and the edge both showed.
## A room drawn smaller than its cell (a hut, a glade, two rooms in halves of one cell: 110445 the orchard, 110450 the farm court) lays
## its own run along its part of the line and keeps it in its copy; so does the held room across it, and the window shows one copy (the
## held room's run stood in the edge layer, which owns_side() never hides: two hedges, a wall and a fence, the user 2026-11-06).
static func shared_edges(view: MapRoomView, side: int) -> EdgeLayer:
	LapSpy_room_borders.lap("room_borders:706")
	if not edge_layer_on() or view.room_build == null:
		LapSpy_room_borders.lap("room_borders:707")
		return null
	LapSpy_room_borders.lap("room_borders:708")
	var layer: EdgeLayer = EdgeLayer.of(view)
	LapSpy_room_borders.lap("room_borders:709")
	var layout: MapLayout = view.room_build.layout
	LapSpy_room_borders.lap("room_borders:710")
	if layer == null or edge_held(view) and layout.beside(view.id, side).all(func(o: Variant) -> bool: return layout.scale_of(str(o)) >= 1.0 - MapLayout.RECT_EPSILON):
		LapSpy_room_borders.lap("room_borders:711")
		return layer
	LapSpy_room_borders.lap("room_borders:712")
	if layout.frame_of(view.id) != MapLayout.WORLD or layout.scale_of(view.id) < 1.0 - MapLayout.RECT_EPSILON:
		LapSpy_room_borders.lap("room_borders:713")
		return null
	LapSpy_room_borders.lap("room_borders:714")
	var across: Array = layout.beside(view.id, side)
	LapSpy_room_borders.lap("room_borders:715")
	if across.is_empty():
		LapSpy_room_borders.lap("room_borders:716")
		return null
	LapSpy_room_borders.lap("room_borders:717")
	var key: String = view.edge_key(side)
	LapSpy_room_borders.lap("room_borders:718")
	for other: Variant in across:
		LapSpy_room_borders.lap("room_borders:719")
		var cell: Vector3i = layout.cell_of(str(other))
		LapSpy_room_borders.lap("room_borders:720")
		if not cell_held(layout, str(other), cell) or MapRoomView.cell_edge_key(cell, (side + 2) % 4) != key:
			LapSpy_room_borders.lap("room_borders:721")
			return null
	LapSpy_room_borders.lap("room_borders:722")
	return layer

static func edge_layer_on() -> bool:
	LapSpy_room_borders.lap("room_borders:725")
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
	LapSpy_room_borders.lap("room_borders:740")
	var middle: float = float(ground.call(at))
	LapSpy_room_borders.lap("room_borders:741")
	for point: Vector3 in DressingPlan.footprint(at, reach):
		LapSpy_room_borders.lap("room_borders:742")
		if middle - float(ground.call(point)) > most:
			LapSpy_room_borders.lap("room_borders:743")
			return true
	LapSpy_room_borders.lap("room_borders:744")
	return false

## How much of a rock's height the ground under its footprint may rise over the ground at its middle, as steep as FACE_STEEP (rise over
## run), before a face runs through the rock (against_a_face()).
const FACE_SHARE: float = 0.5
const FACE_STEEP: float = 1.2

## Whether a face runs through a rock `tall` high and `reach` in half width at `at`: the ground anywhere round its footprint (8 ways,
## at a half, four fifths and the whole of `reach` out) rises more than FACE_SHARE of its height over the ground at its middle, as steep as FACE_STEEP. Such a
## rock stood half in the face and half in the air before it, a stone stuck on the cliff (FIX.299, the user at 261 The Nan Duin: "there
## are floating stones"; on_a_face() reads the ground only 0.35 round the middle).
static func against_a_face(ground: Callable, at: Vector3, reach: float, tall: float) -> bool:
	LapSpy_room_borders.lap("room_borders:756")
	var middle: float = float(ground.call(at))
	LapSpy_room_borders.lap("room_borders:757")
	for point: Vector3 in DressingPlan.footprint(at, reach):
		LapSpy_room_borders.lap("room_borders:758")
		var rise: float = float(ground.call(point)) - middle
		LapSpy_room_borders.lap("room_borders:759")
		if rise > tall * FACE_SHARE and rise > Vector2(point.x - at.x, point.z - at.z).length() * FACE_STEEP:
			LapSpy_room_borders.lap("room_borders:760")
			return true
	LapSpy_room_borders.lap("room_borders:761")
	return false

## The rocks of a rock side (BarrierRocks.plan()): clusters along a wandering line, each rock through Placement (SLOPE, leaning
## with the ground, sunk ROCK_SINK of its height), its middle off every cell line (the plan keeps it off its own side's,
## off_the_lines() off the other three), none astride a face nor against one (on_a_face(), against_a_face(): it steps in off it, else
## is left out) nor over an edge, off what the room keeps clear and
## a way's spans; drawn in BarrierRocks.material() at the piece's shade and tone (BarrierBatch's colour), the Light detail's meshes
## at Light. A foot stone casts no shadow. How many stood.
static func build_rock_run(view: MapRoomView, batch: BarrierBatch, site: BorderSite, scree: bool, given: Array[Dictionary] = []) -> int:
	LapSpy_room_borders.lap("room_borders:770")
	var light: bool = GraphicsSettings.live_barrier_detail() == "light"
	LapSpy_room_borders.lap("room_borders:771")
	var accent: String = site.accent
	LapSpy_room_borders.lap("room_borders:772")
	var key: String = site.key
	LapSpy_room_borders.lap("room_borders:773")
	var line: Vector3 = site.line
	LapSpy_room_borders.lap("room_borders:774")
	var ground: Callable = site.ground
	LapSpy_room_borders.lap("room_borders:775")
	var cover: Vector2 = site.cover
	LapSpy_room_borders.lap("room_borders:776")
	var in_bank: bool = site.opening and BarrierRocks.door_in_bank(view, batch.side)
	LapSpy_room_borders.lap("room_borders:777")
	var plan: Array[Dictionary] = given if not given.is_empty() else BarrierRocks.plan(key.hash(), site.opening,
		accent == "lip" and not in_bank, scree, light, BarrierRocks.HIDDEN_HALF if in_bank else BarrierRocks.EXIT_HALF)
	LapSpy_room_borders.lap("room_borders:779")
	var side: int = batch.side
	LapSpy_room_borders.lap("room_borders:780")
	var normal: Vector3 = site.normal
	LapSpy_room_borders.lap("room_borders:781")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_borders.lap("room_borders:782")
	var run: float = tangent.x + tangent.z
	LapSpy_room_borders.lap("room_borders:783")
	var kept: Array[Vector2] = site.kept
	LapSpy_room_borders.lap("room_borders:784")
	var material: ShaderMaterial = BarrierRocks.material()
	LapSpy_room_borders.lap("room_borders:785")
	var node := Node3D.new()
	LapSpy_room_borders.lap("room_borders:786")
	var stood: int = 0
	LapSpy_room_borders.lap("room_borders:787")
	var step: int = 0
	LapSpy_room_borders.lap("room_borders:788")
	for rock: Dictionary in plan:
		LapSpy_room_borders.lap("room_borders:789")
		step += 1
		LapSpy_room_borders.lap("room_borders:790")
		var along: float = float(rock["along"])
		LapSpy_room_borders.lap("room_borders:791")
		if along < cover.x or along > cover.y or RoomTrees.spans_hold(kept, along) or not site.open_at(along):
			LapSpy_room_borders.lap("room_borders:792")
			continue
		LapSpy_room_borders.lap("room_borders:793")
		var variant: int = int(rock["variant"])
		LapSpy_room_borders.lap("room_borders:794")
		var mesh: Mesh = BarrierRocks.mesh(variant, light)
		LapSpy_room_borders.lap("room_borders:795")
		var tall: float = float(rock["tall"])
		LapSpy_room_borders.lap("room_borders:796")
		var reach: float = float(rock["width"]) * 0.5
		LapSpy_room_borders.lap("room_borders:797")
		scratch(node)
		LapSpy_room_borders.lap("room_borders:798")
		node.scale = Vector3.ONE * tall
		LapSpy_room_borders.lap("room_borders:799")
		node.rotation = Vector3(0.0, float(rock["yaw"]), 0.0)
		LapSpy_room_borders.lap("room_borders:800")
		var at: Vector3 = line - normal * float(rock["in"]) + tangent * clampf(along, -ACCENT_END - 1.0, ACCENT_END + 1.0) * run
		LapSpy_room_borders.lap("room_borders:801")
		node.position = site.off_the_lines(at, 0.2, ACCENT_IN.x)
		LapSpy_room_borders.lap("room_borders:802")
		var further: float = 0.0
		LapSpy_room_borders.lap("room_borders:803")
		while (on_a_face(ground, node.position) or against_a_face(ground, node.position, reach, tall)) and further < ACCENT_FACE_IN:
			LapSpy_room_borders.lap("room_borders:804")
			further += ACCENT_FACE_STEP
			LapSpy_room_borders.lap("room_borders:805")
			node.position = site.off_the_lines(at - normal * further, 0.2, ACCENT_IN.x)
		# a rim's few stones (`given`) lie loose by the lip of the land that closes the side: the ground under them falls at most ROCK_HANG
		# (15164's south rim over the Redhorn ledge's drop, HS.42: a stone 0.38 tall over a fall of 0.23 in its footprint hung 0.47)
		LapSpy_room_borders.lap("room_borders:808")
		if on_a_face(ground, node.position) or against_a_face(ground, node.position, reach, tall) \
				or site.in_kept_clear(node.position, reach + ACCENT_CLEAR) \
				or over_an_edge(ground, node.position, reach, ROCK_HANG if not given.is_empty() else tall * ROCK_SINK + ROCK_HANG):
			LapSpy_room_borders.lap("room_borders:811")
			continue
		LapSpy_room_borders.lap("room_borders:812")
		var where: Placement.Spot = Placement.spot(ground, Vector2.INF, -tall * ROCK_SINK)
		LapSpy_room_borders.lap("room_borders:813")
		where.lean = true
		LapSpy_room_borders.lap("room_borders:814")
		where.box = mesh.get_aabb()
		LapSpy_room_borders.lap("room_borders:815")
		Placement.place(node, where, Placement.Footing.SLOPE)
		LapSpy_room_borders.lap("room_borders:816")
		var colour: Color = view.SHADES[absi((key + str(step)).hash()) % view.SHADES.size()] * bank_tone(view, side, key, step)
		LapSpy_room_borders.lap("room_borders:817")
		var placed: Dictionary = node.get_meta(Placement.META, {})
		LapSpy_room_borders.lap("room_borders:818")
		batch.add(mesh, node.transform, material, colour, float(placed.get("lift", 0.0)), accent, in_bank, true,
			BarrierBatch.SHADOW_NONE if str(rock["role"]) == "foot" else BarrierBatch.SHADOW_DEFAULT)
		LapSpy_room_borders.lap("room_borders:820")
		stood += 1
	LapSpy_room_borders.lap("room_borders:821")
	node.free()
	LapSpy_room_borders.lap("room_borders:822")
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
	LapSpy_room_borders.lap("room_borders:834")
	if accent == "trees":
		LapSpy_room_borders.lap("room_borders:835")
		return true
	LapSpy_room_borders.lap("room_borders:836")
	if accent != "hedge":
		LapSpy_room_borders.lap("room_borders:837")
		return false
	LapSpy_room_borders.lap("room_borders:838")
	return BakedEdges.class_in(RoomBands.side_facts(view, side), "growth", kind)

static func growth_site(view: MapRoomView, site: BorderSite) -> void:
	LapSpy_room_borders.lap("room_borders:841")
	site.kind = "growth"
	LapSpy_room_borders.lap("room_borders:842")
	var text: String = ""
	LapSpy_room_borders.lap("room_borders:843")
	if view.room_build != null and view.room_build.catalogue.room_table.has(view.id):
		LapSpy_room_borders.lap("room_borders:844")
		text = view.room_build.catalogue.field(view.id, "description")
	LapSpy_room_borders.lap("room_borders:845")
	var words: Dictionary = GrowthBarrier.words_of(text)
	LapSpy_room_borders.lap("room_borders:846")
	site.look = GrowthBarrier.look_of(site.accent == "trees", words)
	LapSpy_room_borders.lap("room_borders:847")
	site.dense = bool(words["dense"])
	LapSpy_room_borders.lap("room_borders:848")
	if site.opening:
		LapSpy_room_borders.lap("room_borders:849")
		site.gaps.append(GrowthBarrier.exit_gap(site.key))
	LapSpy_room_borders.lap("room_borders:850")
	var hashed: int = absi(site.key.hash())
	LapSpy_room_borders.lap("room_borders:851")
	var core_pool: Array = GrowthBarrier.CORE_POOL[site.look]
	LapSpy_room_borders.lap("room_borders:852")
	site.mass = core_pool[hashed % core_pool.size()]
	LapSpy_room_borders.lap("room_borders:853")
	var scrub_pool: Array = GrowthBarrier.SCRUB_POOL[site.look]
	LapSpy_room_borders.lap("room_borders:854")
	site.scrub = scrub_pool[(hashed / 13) % scrub_pool.size()]
	LapSpy_room_borders.lap("room_borders:855")
	var trees: Array[String] = []
	LapSpy_room_borders.lap("room_borders:856")
	if site.look == "forest":
		LapSpy_room_borders.lap("room_borders:857")
		trees.assign(NatureKit.TREES[NatureKit.FOREST_TREES[clampi(view.variant, 0, NatureKit.FOREST_TREES.size() - 1)]])
		LapSpy_room_borders.lap("room_borders:858")
		trees = NatureKit.trial_swap_pool(NatureKit.trial_looks(), trees)
	else:
		LapSpy_room_borders.lap("room_borders:860")
		trees.assign(NatureKit.HEDGE_TREES)
		LapSpy_room_borders.lap("room_borders:861")
		trees = NatureKit.trial_swap_pool(NatureKit.trial_looks(), trees)
	LapSpy_room_borders.lap("room_borders:862")
	trees = NatureKit.present(trees)
	LapSpy_room_borders.lap("room_borders:863")
	if trees.size() > 2:
		LapSpy_room_borders.lap("room_borders:864")
		trees = [trees[hashed % trees.size()], trees[(hashed / 3 + 1) % trees.size()]]
	LapSpy_room_borders.lap("room_borders:865")
	site.trees = trees
	LapSpy_room_borders.lap("room_borders:866")
	site.variant = hashed / 17
	LapSpy_room_borders.lap("room_borders:867")
	site.light = GraphicsSettings.live_barrier_detail() == "light"
	LapSpy_room_borders.lap("room_borders:868")
	for name: String in trees:
		LapSpy_room_borders.lap("room_borders:869")
		site.meshes[name] = NatureMeshes.mesh(name)
		LapSpy_room_borders.lap("room_borders:870")
		site.sizes[name] = [NatureKit.height_of(name), NatureMeshes.drawn_radius_of(name)]
	LapSpy_room_borders.lap("room_borders:871")
	for name: String in [site.mass, site.scrub]:
		LapSpy_room_borders.lap("room_borders:872")
		site.meshes["hedge:" + name] = NatureMeshes.hedge_mesh(name)
	LapSpy_room_borders.lap("room_borders:873")
	for kind: String in ["stem", "bramble", "trunk"]:
		LapSpy_room_borders.lap("room_borders:874")
		site.meshes[kind] = GrowthStems.mesh(kind, site.variant)
	LapSpy_room_borders.lap("room_borders:875")
	ModelGrowth.add_growth(site)   # the barrier walls, canes and fallen log of the model set (PERF.35)

## The barrier of growth along the side of `site` (GrowthBarrier.plan(): trees behind, a dark core, crossing stems, brambles, fallen
## trunks with their root plates, scrub in front), in the room's frame (border_holder()). Few meshes a side, so few batches (one a
## mesh): one mass for the core, one scrub, two trees at most, one variant of each generated piece (GrowthStems); only the trees and the
## core cast shadows (the tree-shadow setting), the thin wood and the scrub none. A side a way leaves by keeps GrowthBarrier.exit_gap()
## clear. The pieces of the stretch `cover` stand, none on what the room keeps clear or on a cliff's face; each kept off the cell lines
## (BorderSite.off_the_lines()). The leans are in each piece's transform.
static func _plan_growth(site: BorderSite) -> void:
	LapSpy_room_borders.lap("room_borders:884")
	var normal: Vector3 = site.normal
	LapSpy_room_borders.lap("room_borders:885")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_borders.lap("room_borders:886")
	var ground: Callable = site.ground
	# along the side the same way in both rooms of the edge (as _plan_natural()'s slots), and in toward the room
	LapSpy_room_borders.lap("room_borders:888")
	var along_dir: Vector3 = tangent * (tangent.x + tangent.z)
	LapSpy_room_borders.lap("room_borders:889")
	var inward: Vector3 = -normal
	LapSpy_room_borders.lap("room_borders:890")
	var line_turn: float = atan2(-along_dir.z, along_dir.x)
	LapSpy_room_borders.lap("room_borders:891")
	var mid: Color = NatureKit.HEDGE_SHADES[GROWTH_SHADE]
	LapSpy_room_borders.lap("room_borders:892")
	var trees: Array[String] = site.trees
	LapSpy_room_borders.lap("room_borders:893")
	var node := Node3D.new()
	LapSpy_room_borders.lap("room_borders:894")
	var stood: int = 0
	LapSpy_room_borders.lap("room_borders:895")
	for piece: Dictionary in GrowthBarrier.plan(site.key, site.look, site.dense, site.gaps, site.light):
		LapSpy_room_borders.lap("room_borders:896")
		var foot: Vector3 = piece["foot"]
		LapSpy_room_borders.lap("room_borders:897")
		if foot.x < site.cover.x or foot.x > site.cover.y or RoomTrees.spans_hold(site.kept, foot.x):
			LapSpy_room_borders.lap("room_borders:898")
			continue
		LapSpy_room_borders.lap("room_borders:899")
		var layer: String = piece["layer"]
		LapSpy_room_borders.lap("room_borders:900")
		var local_dir: Vector3 = piece["dir"]
		LapSpy_room_borders.lap("room_borders:901")
		var dir: Vector3 = (along_dir * local_dir.x + Vector3.UP * local_dir.y + inward * local_dir.z).normalized()
		LapSpy_room_borders.lap("room_borders:902")
		var size: float = piece["size"]
		LapSpy_room_borders.lap("room_borders:903")
		var radius: float = piece["radius"]
		LapSpy_room_borders.lap("room_borders:904")
		var pick: float = piece["pick"]
		LapSpy_room_borders.lap("room_borders:905")
		var darker: float = lerpf(1.0, 1.0 - GROWTH_DARK, float(piece["dark"]))
		LapSpy_room_borders.lap("room_borders:906")
		var shade_colour := Color(darker, darker, darker)
		LapSpy_room_borders.lap("room_borders:907")
		var mesh: Mesh = null
		LapSpy_room_borders.lap("room_borders:908")
		var basis := Basis.IDENTITY
		LapSpy_room_borders.lap("room_borders:909")
		var lift: float = 0.0
		LapSpy_room_borders.lap("room_borders:910")
		var kit_shade: int = -1
		LapSpy_room_borders.lap("room_borders:911")
		var shadow: int = BarrierBatch.SHADOW_NONE
		LapSpy_room_borders.lap("room_borders:912")
		var model: Mesh = ModelGrowth.growth_mesh(site, layer, pick)   # the model set's, drawn as a kit piece (PERF.35)
		LapSpy_room_borders.lap("room_borders:913")
		if model != null:
			LapSpy_room_borders.lap("room_borders:914")
			mesh = model
			LapSpy_room_borders.lap("room_borders:915")
			basis = ModelGrowth.growth_basis(model, layer, size, pick, line_turn, dir)
			LapSpy_room_borders.lap("room_borders:916")
			kit_shade = int(pick * 1000.0) % site.shades
			LapSpy_room_borders.lap("room_borders:917")
			shadow = BarrierBatch.SHADOW_TREE if layer in ["stem", "snag"] else BarrierBatch.SHADOW_NONE
			LapSpy_room_borders.lap("room_borders:918")
			layer = "model"
		LapSpy_room_borders.lap("room_borders:919")
		match layer:
			"tree":
				LapSpy_room_borders.lap("room_borders:921")
				if trees.is_empty():
					LapSpy_room_borders.lap("room_borders:922")
					continue
				LapSpy_room_borders.lap("room_borders:923")
				var name: String = trees[int(pick * trees.size()) % trees.size()]
				LapSpy_room_borders.lap("room_borders:924")
				mesh = site.mesh(name)
				LapSpy_room_borders.lap("room_borders:925")
				if mesh == null:
					LapSpy_room_borders.lap("room_borders:926")
					continue
				LapSpy_room_borders.lap("room_borders:927")
				basis = Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, float(piece["yaw"])).scaled(Vector3.ONE * site.scale_for(name, size))
				LapSpy_room_borders.lap("room_borders:928")
				lift = -0.15
				LapSpy_room_borders.lap("room_borders:929")
				kit_shade = int(pick * 1000.0) % site.shades
				LapSpy_room_borders.lap("room_borders:930")
				shadow = BarrierBatch.SHADOW_TREE
			"core", "scrub":
				LapSpy_room_borders.lap("room_borders:932")
				var name: String = site.mass if layer == "core" else site.scrub
				LapSpy_room_borders.lap("room_borders:933")
				mesh = site.mesh("hedge:" + name)
				LapSpy_room_borders.lap("room_borders:934")
				if mesh == null:
					LapSpy_room_borders.lap("room_borders:935")
					continue
				LapSpy_room_borders.lap("room_borders:936")
				var bounds: AABB = mesh.get_aabb()
				LapSpy_room_borders.lap("room_borders:937")
				var stretch := Vector3(radius * 2.0 / maxf(bounds.size.x, 0.01), size / maxf(bounds.size.y, 0.01),
					radius * 1.7 / maxf(bounds.size.z, 0.01))
				LapSpy_room_borders.lap("room_borders:939")
				basis = Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, line_turn + float(piece["yaw"])) * Basis.from_scale(stretch)
				LapSpy_room_borders.lap("room_borders:940")
				lift = -size * 0.1
				LapSpy_room_borders.lap("room_borders:941")
				var step: int = int(pick * 997.0) % NatureKit.HEDGE_SHADES.size()
				LapSpy_room_borders.lap("room_borders:942")
				var tone: Color = NatureKit.HEDGE_SHADES[step]
				LapSpy_room_borders.lap("room_borders:943")
				shade_colour = Color(tone.r / mid.r, tone.g / mid.g, tone.b / mid.b) * darker
				LapSpy_room_borders.lap("room_borders:944")
				shadow = BarrierBatch.SHADOW_TREE if layer == "core" else BarrierBatch.SHADOW_NONE
			"stem", "snag":
				# a snag is the stem's mesh in deadwood's grey, thicker
				LapSpy_room_borders.lap("room_borders:947")
				mesh = site.mesh("stem")
				LapSpy_room_borders.lap("room_borders:948")
				var girth: float = SNAG_GIRTH if layer == "snag" else 1.0
				LapSpy_room_borders.lap("room_borders:949")
				basis = Basis(Quaternion(Vector3.UP, dir)) * Basis(Vector3.UP, float(piece["yaw"])) * Basis.from_scale(Vector3(girth, 1.0, girth) * size)
				LapSpy_room_borders.lap("room_borders:950")
				lift = -0.1
			"bramble":
				LapSpy_room_borders.lap("room_borders:952")
				mesh = site.mesh("bramble")
				LapSpy_room_borders.lap("room_borders:953")
				basis = Basis(Vector3.UP, line_turn + float(piece["yaw"])).scaled(Vector3.ONE * size)
				LapSpy_room_borders.lap("room_borders:954")
				lift = -0.05
			"log":
				# a fallen trunk (GrowthStems "trunk", along x about its middle, its root plate at -x): propped, its middle as high as the
				# prop lifts it, its low end on the ground, a little sunk
				LapSpy_room_borders.lap("room_borders:958")
				mesh = site.mesh("trunk")
				LapSpy_room_borders.lap("room_borders:959")
				basis = Basis(Quaternion(Vector3.RIGHT, dir)) * Basis(Vector3.RIGHT, pick * TAU).scaled(Vector3.ONE * size)
				LapSpy_room_borders.lap("room_borders:960")
				lift = size * (0.5 * dir.y + GrowthStems.TRUNK_RADIUS * 0.6)
		LapSpy_room_borders.lap("room_borders:961")
		if layer in ["stem", "snag", "bramble", "log"]:
			# generated wood: drawn as a kit piece, its tone over the bark
			LapSpy_room_borders.lap("room_borders:963")
			kit_shade = int(pick * 1000.0) % site.shades
			LapSpy_room_borders.lap("room_borders:964")
			shade_colour = GrowthStems.tone_of("trunk" if layer == "log" else layer) * lerpf(1.0, darker, 0.6)
		LapSpy_room_borders.lap("room_borders:965")
		scratch(node)
		LapSpy_room_borders.lap("room_borders:966")
		node.basis = basis
		LapSpy_room_borders.lap("room_borders:967")
		node.position = site.off_the_lines(site.line + along_dir * foot.x + inward * foot.z, radius, ACCENT_IN.x)
		LapSpy_room_borders.lap("room_borders:968")
		if site.in_kept_clear(node.position, radius + ACCENT_CLEAR) or on_a_face(ground, node.position):
			LapSpy_room_borders.lap("room_borders:969")
			continue
		LapSpy_room_borders.lap("room_borders:970")
		Placement.place(node, Placement.spot(ground, Vector2.INF, lift), Placement.Footing.SLOPE)
		# a mass's shade is in its colour, a kit piece's is MapRoomView.SHADES' (lay_border())
		LapSpy_room_borders.lap("room_borders:972")
		_lay(site, node, mesh, kit_shade, shade_colour, site.accent, false, false, shadow)
		LapSpy_room_borders.lap("room_borders:973")
		stood += 1
	LapSpy_room_borders.lap("room_borders:974")
	node.free()
	LapSpy_room_borders.lap("room_borders:975")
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
	LapSpy_room_borders.lap("room_borders:990")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_borders.lap("room_borders:991")
	rng.seed = site.key.hash()
	LapSpy_room_borders.lap("room_borders:992")
	var normal: Vector3 = site.normal
	LapSpy_room_borders.lap("room_borders:993")
	var line: Vector3 = site.line
	LapSpy_room_borders.lap("room_borders:994")
	var accent: String = site.accent
	LapSpy_room_borders.lap("room_borders:995")
	var opening: bool = site.opening
	LapSpy_room_borders.lap("room_borders:996")
	var ground: Callable = site.ground
	LapSpy_room_borders.lap("room_borders:997")
	var spec: Dictionary = site.spec
	LapSpy_room_borders.lap("room_borders:998")
	var cover: Vector2 = site.cover
	LapSpy_room_borders.lap("room_borders:999")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_borders.lap("room_borders:1000")
	var axis: Vector3 = tangent * (tangent.x + tangent.z)
	LapSpy_room_borders.lap("room_borders:1001")
	var kept: Array[Vector2] = site.kept
	LapSpy_room_borders.lap("room_borders:1002")
	var door: bool = site.door
	LapSpy_room_borders.lap("room_borders:1003")
	var depth: float = rng.randf_range(ACCENT_IN.x + 0.2, ACCENT_IN.x + 0.9)
	# A closed run ends short of the corners; the stubs either side of an exit's gap reach a little further, to the next side's line.
	LapSpy_room_borders.lap("room_borders:1005")
	var end: float = Grid.SIZE * 0.5 - (1.0 if opening or door else ACCENT_IN.x + 0.3)
	LapSpy_room_borders.lap("room_borders:1006")
	var last: String = ""
	LapSpy_room_borders.lap("room_borders:1007")
	var stood: int = 0
	LapSpy_room_borders.lap("room_borders:1008")
	var step: int = 0
	# The stretches laid, each from its start one way: the whole side, or from each end in toward a way's gap.
	LapSpy_room_borders.lap("room_borders:1010")
	var stretches: Array[Vector2] = [Vector2(-end, 1.0)]
	LapSpy_room_borders.lap("room_borders:1011")
	if opening or door:
		LapSpy_room_borders.lap("room_borders:1012")
		stretches.append(Vector2(end, -1.0))
	LapSpy_room_borders.lap("room_borders:1013")
	var node := Node3D.new()
	LapSpy_room_borders.lap("room_borders:1014")
	for stretch_of: Vector2 in stretches:
		LapSpy_room_borders.lap("room_borders:1015")
		var at: float = stretch_of.x
		LapSpy_room_borders.lap("room_borders:1016")
		var way: float = stretch_of.y
		LapSpy_room_borders.lap("room_borders:1017")
		var limit: float = end if not (opening or door) else (RUN_DOOR_GAP if door else 0.0)
		LapSpy_room_borders.lap("room_borders:1018")
		while (at < limit if way > 0.0 else at > -limit) if not (opening or door) else (absf(at) > limit):
			LapSpy_room_borders.lap("room_borders:1019")
			var piece: String = MapRoomView.pick_varied(rng, site.pool, last)
			LapSpy_room_borders.lap("room_borders:1020")
			last = piece
			LapSpy_room_borders.lap("room_borders:1021")
			var tall_range: Vector2 = spec["tall"]
			LapSpy_room_borders.lap("room_borders:1022")
			var tall: float = rng.randf_range(tall_range.x, tall_range.y)
			LapSpy_room_borders.lap("room_borders:1023")
			var shade: int = rng.randi() % site.shades
			LapSpy_room_borders.lap("room_borders:1024")
			step += 1
			LapSpy_room_borders.lap("room_borders:1025")
			var mesh: Mesh = site.mesh(piece)
			LapSpy_room_borders.lap("room_borders:1026")
			if mesh == null:
				LapSpy_room_borders.lap("room_borders:1027")
				break
			LapSpy_room_borders.lap("room_borders:1028")
			var box: AABB = mesh.get_aabb()
			LapSpy_room_borders.lap("room_borders:1029")
			var long_z: bool = box.size.z > box.size.x
			LapSpy_room_borders.lap("room_borders:1030")
			var s: float = site.scale_for(piece, tall)
			LapSpy_room_borders.lap("room_borders:1031")
			var stretch: float = float(spec.get("stretch", 1.0))
			LapSpy_room_borders.lap("room_borders:1032")
			var length: float = (box.size.z if long_z else box.size.x) * s * stretch
			LapSpy_room_borders.lap("room_borders:1033")
			if length < 0.05:
				LapSpy_room_borders.lap("room_borders:1034")
				break
			# Room left before the stretch's limit (the far end, or a door's post); the last piece drawn out or in to it, unless that
			# would leave less than a short stub.
			LapSpy_room_borders.lap("room_borders:1037")
			var room_left: float = (limit - at) if way > 0.0 else (at - (-limit))
			LapSpy_room_borders.lap("room_borders:1038")
			if opening or door:
				LapSpy_room_borders.lap("room_borders:1039")
				room_left = absf(at) - limit
			LapSpy_room_borders.lap("room_borders:1040")
			if length > room_left:
				LapSpy_room_borders.lap("room_borders:1041")
				if room_left < length * 0.4:
					LapSpy_room_borders.lap("room_borders:1042")
					break
				LapSpy_room_borders.lap("room_borders:1043")
				stretch *= room_left / length
				LapSpy_room_borders.lap("room_borders:1044")
				length = room_left
			LapSpy_room_borders.lap("room_borders:1045")
			var middle: float = at + way * length * 0.5
			LapSpy_room_borders.lap("room_borders:1046")
			at += way * (length - RUN_OVERLAP)
			LapSpy_room_borders.lap("room_borders:1047")
			if middle < cover.x or middle > cover.y or not site.open_at(middle):
				LapSpy_room_borders.lap("room_borders:1048")
				continue
			# A level exit with no door keeps the site's gap clear round the middle of each piece (ACCENT_GAP, or an opening's
			# run_gap()), as the natural accents (borders_smoke).
			LapSpy_room_borders.lap("room_borders:1051")
			if opening and not door and absf(middle) < site.gap:
				LapSpy_room_borders.lap("room_borders:1052")
				break
			LapSpy_room_borders.lap("room_borders:1053")
			if RoomTrees.spans_hold(kept, middle):
				LapSpy_room_borders.lap("room_borders:1054")
				continue
			LapSpy_room_borders.lap("room_borders:1055")
			scratch(node)
			LapSpy_room_borders.lap("room_borders:1056")
			node.scale = Vector3(s, s, s * stretch) if long_z else Vector3(s * stretch, s, s)
			# the model's long side along the line
			LapSpy_room_borders.lap("room_borders:1058")
			node.rotation = Vector3(0.0, atan2(-axis.z, axis.x) - (PI * 0.5 if long_z else 0.0), 0.0)
			LapSpy_room_borders.lap("room_borders:1059")
			node.position = line - normal * depth + axis * middle
			LapSpy_room_borders.lap("room_borders:1060")
			var thick: float = (box.size.x if long_z else box.size.z) * s
			LapSpy_room_borders.lap("room_borders:1061")
			if site.in_kept_clear(node.position, maxf(thick, 0.3) * 0.5 + ACCENT_CLEAR) or on_a_face(ground, node.position):
				LapSpy_room_borders.lap("room_borders:1062")
				continue
			# Pitched along the line to the ground at its ends; set into the ground by what it falls across the piece's thickness.
			LapSpy_room_borders.lap("room_borders:1064")
			var half: float = length * 0.5
			LapSpy_room_borders.lap("room_borders:1065")
			var rise: float = float(ground.call(node.position + axis * half)) - float(ground.call(node.position - axis * half))
			LapSpy_room_borders.lap("room_borders:1066")
			if absf(atan2(rise, length)) > Placement.MAX_PITCH:
				LapSpy_room_borders.lap("room_borders:1067")
				continue
			LapSpy_room_borders.lap("room_borders:1068")
			var fall: float = absf(float(ground.call(node.position + normal * thick)) - float(ground.call(node.position - normal * thick)))
			LapSpy_room_borders.lap("room_borders:1069")
			var where: Placement.Spot = Placement.spot(ground, Vector2.INF, -(0.06 + fall * 0.5) - box.position.y * s)
			LapSpy_room_borders.lap("room_borders:1070")
			where.lean = true
			LapSpy_room_borders.lap("room_borders:1071")
			where.lean_along = axis
			LapSpy_room_borders.lap("room_borders:1072")
			where.box = box
			LapSpy_room_borders.lap("room_borders:1073")
			Placement.place(node, where, Placement.Footing.SLOPE)
			LapSpy_room_borders.lap("room_borders:1074")
			_lay(site, node, mesh, shade, Color.WHITE, accent, door)
			LapSpy_room_borders.lap("room_borders:1075")
			stood += 1
	LapSpy_room_borders.lap("room_borders:1076")
	node.free()
	LapSpy_room_borders.lap("room_borders:1077")
	site.stood = stood

## The index of MapRoomView.SHADES that is white: a batch's material is its piece's at this shade, the shade going in the colour.
const WHITE_SHADE: int = 2

## `node` made ready to lay the next piece on: its transform and what Placement left on it cleared.
static func scratch(node: Node3D) -> void:
	LapSpy_room_borders.lap("room_borders:1084")
	node.transform = Transform3D.IDENTITY
	LapSpy_room_borders.lap("room_borders:1085")
	for meta: StringName in [Placement.META, Placement.WATER]:
		LapSpy_room_borders.lap("room_borders:1086")
		if node.has_meta(meta):
			LapSpy_room_borders.lap("room_borders:1087")
			node.remove_meta(meta)

## Whether the ground a little either way of `at` jumps by more than ACCENT_FACE (a cut's face runs through the spot).
static func on_a_face(ground: Callable, at: Vector3) -> bool:
	LapSpy_room_borders.lap("room_borders:1091")
	var low: float = INF
	LapSpy_room_borders.lap("room_borders:1092")
	var high: float = -INF
	LapSpy_room_borders.lap("room_borders:1093")
	for offset: Vector3 in [Vector3(0.35, 0.0, 0.0), Vector3(-0.35, 0.0, 0.0), Vector3(0.0, 0.0, 0.35), Vector3(0.0, 0.0, -0.35), Vector3.ZERO]:
		LapSpy_room_borders.lap("room_borders:1094")
		var h: float = float(ground.call(at + offset))
		LapSpy_room_borders.lap("room_borders:1095")
		low = minf(low, h)
		LapSpy_room_borders.lap("room_borders:1096")
		high = maxf(high, h)
	LapSpy_room_borders.lap("room_borders:1097")
	return high - low > ACCENT_FACE

## One more piece by a border's run (a log by a wood's line, a cairn among a hill's stones), SLOPE, or nothing where it is missing.
static func _plan_extra(site: BorderSite, plane: Vector3, tangent: Vector3, run: float, slot: float, depth: float, tall: float,
		lying: bool, rng: RandomNumberGenerator) -> void:
	LapSpy_room_borders.lap("room_borders:1102")
	var have: Array[String] = site.extras
	LapSpy_room_borders.lap("room_borders:1103")
	if have.is_empty() or absf(slot) > ACCENT_END:
		LapSpy_room_borders.lap("room_borders:1104")
		return
	LapSpy_room_borders.lap("room_borders:1105")
	var piece: String = have[rng.randi() % have.size()]
	LapSpy_room_borders.lap("room_borders:1106")
	var mesh: Mesh = site.mesh(piece)
	LapSpy_room_borders.lap("room_borders:1107")
	if mesh == null:
		LapSpy_room_borders.lap("room_borders:1108")
		return
	LapSpy_room_borders.lap("room_borders:1109")
	var s: float = site.scale_for(piece, tall)
	LapSpy_room_borders.lap("room_borders:1110")
	var node := Node3D.new()
	LapSpy_room_borders.lap("room_borders:1111")
	node.scale = Vector3.ONE * s
	# a log lies along the side, turned a little; anything else any way
	LapSpy_room_borders.lap("room_borders:1113")
	node.rotation = Vector3(0.0, (atan2(-tangent.z, tangent.x) + rng.randf_range(-0.5, 0.5)) if lying else rng.randf_range(0.0, TAU), 0.0)
	LapSpy_room_borders.lap("room_borders:1114")
	node.position = plane - site.normal * maxf(depth, ACCENT_IN.x + 0.4) + tangent * clampf(slot, -ACCENT_END, ACCENT_END) * run
	LapSpy_room_borders.lap("room_borders:1115")
	node.position = site.off_the_lines(node.position, site.radius_of(piece) * s, ACCENT_IN.x)
	# kept off an exit's gap, what the room keeps clear and a face, as the run's own pieces
	LapSpy_room_borders.lap("room_borders:1117")
	if (site.opening and absf(site.along(node.position)) < ACCENT_GAP) \
			or site.in_kept_clear(node.position, site.radius_of(piece) * s + ACCENT_CLEAR) or on_a_face(site.ground, node.position) \
			or against_a_face(site.ground, node.position, site.radius_of(piece) * s, site.height_of(piece) * s):
		LapSpy_room_borders.lap("room_borders:1120")
		node.free()
		LapSpy_room_borders.lap("room_borders:1121")
		return
	LapSpy_room_borders.lap("room_borders:1122")
	var r0: float = site.radius_of(piece)
	LapSpy_room_borders.lap("room_borders:1123")
	var where: Placement.Spot = Placement.spot(site.ground, Vector2.INF, -site.height_of(piece) * s * 0.15)
	LapSpy_room_borders.lap("room_borders:1124")
	where.lean = true
	LapSpy_room_borders.lap("room_borders:1125")
	where.box = AABB(Vector3(-r0, 0.0, -r0), Vector3(r0 * 2.0, site.height_of(piece), r0 * 2.0))
	LapSpy_room_borders.lap("room_borders:1126")
	Placement.place(node, where, Placement.Footing.SLOPE)
	# a cairn is rock standing as land, a log is not (SightLand)
	LapSpy_room_borders.lap("room_borders:1128")
	_lay(site, node, mesh, rng.randi() % site.shades, Color.WHITE, "extra", false, not lying)
	LapSpy_room_borders.lap("room_borders:1129")
	node.free()

## A post-and-rail fence of timber across a whole side (`plane` its middle), each post on the ground where it stands, as a
## country fence is built (fence_mesh()): a town's fence edge in a room that
## bands no side (SidePlan.FENCE). One mesh, one piece of `batch` (its accent "fence"), fading with the side.
static func fence_run(view: MapRoomView, batch: BarrierBatch, side: int, plane: Vector3) -> void:
	LapSpy_room_borders.lap("room_borders:1135")
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[side])), plane)
	LapSpy_room_borders.lap("room_borders:1136")
	var timber: ShaderMaterial = Palette.shade(null, RoomDoors.GATE_TIMBER, 1.0, 0.0, Palette.DETAIL_NONE)
	LapSpy_room_borders.lap("room_borders:1137")
	var half_side: float = Grid.SIZE * 0.5
	LapSpy_room_borders.lap("room_borders:1138")
	var count: int = maxi(1, ceili(2.0 * half_side / RoomDoors.FENCE_BAY))
	LapSpy_room_borders.lap("room_borders:1139")
	var posts: Array[float] = []
	LapSpy_room_borders.lap("room_borders:1140")
	for i: int in range(count + 1):
		LapSpy_room_borders.lap("room_borders:1141")
		posts.append(-half_side + i * 2.0 * half_side / count)
	LapSpy_room_borders.lap("room_borders:1142")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_borders.lap("room_borders:1143")
	rng.seed = (view.edge_key(side) + ":town-fence").hash()
	LapSpy_room_borders.lap("room_borders:1144")
	batch.add(fence_mesh(view, batch.holder, turn, posts, CourseHeights.of("fence"), false, rng), turn, timber, Color.WHITE, 0.0,
		"fence")

## What lies at the foot of a bank or a hedge: a stone or two broken off it, now and then a slab
## of scree, a tuft of grass or a fern. On the room's side, never across the walkable cross, and
## not in water or indoors, where a tuft would float. Into `batch` (inline_run()).
static func dress_foot(view: MapRoomView, batch: BarrierBatch, side: int, plane: Vector3, offset: float, kind: String,
		rng: RandomNumberGenerator, side_lift: float = 0.0) -> void:
	LapSpy_room_borders.lap("room_borders:1152")
	if view.indoor or view.terrain in Vocab.terrain("water_and_under"):
		LapSpy_room_borders.lap("room_borders:1153")
		return
	LapSpy_room_borders.lap("room_borders:1154")
	var tangent := Vector3(-view.normals[side].z, 0.0, view.normals[side].x)
	LapSpy_room_borders.lap("room_borders:1155")
	var wanted: Array[String] = []
	LapSpy_room_borders.lap("room_borders:1156")
	for i: int in range(rng.randi_range(0, 2) if kind == "rock" else rng.randi_range(0, 1)):
		LapSpy_room_borders.lap("room_borders:1157")
		var feet: Array[String] = NatureKit.present(NatureKit.FOOT_STONES)
		LapSpy_room_borders.lap("room_borders:1158")
		wanted.append(feet[rng.randi() % feet.size()])
	LapSpy_room_borders.lap("room_borders:1159")
	if kind == "rock" and rng.randf() < 0.22:
		LapSpy_room_borders.lap("room_borders:1160")
		wanted.append("scree")
	LapSpy_room_borders.lap("room_borders:1161")
	for i: int in range(rng.randi_range(0, 1) if kind == "rock" else rng.randi_range(0, 2)):
		LapSpy_room_borders.lap("room_borders:1162")
		wanted.append(NatureKit.FOOT_TUFTS[rng.randi() % NatureKit.FOOT_TUFTS.size()])
	LapSpy_room_borders.lap("room_borders:1163")
	for piece: String in wanted:
		LapSpy_room_borders.lap("room_borders:1164")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_room_borders.lap("room_borders:1165")
		var along: float = offset + rng.randf_range(-0.9, 0.9)
		LapSpy_room_borders.lap("room_borders:1166")
		var inward: float = rng.randf_range(1.3, 2.1)
		LapSpy_room_borders.lap("room_borders:1167")
		if mesh == null or absf(along) < ActiveArea.WAY_HALF + 0.5:
			LapSpy_room_borders.lap("room_borders:1168")
			continue
		LapSpy_room_borders.lap("room_borders:1169")
		var node := Node3D.new()
		LapSpy_room_borders.lap("room_borders:1170")
		var stone: bool = piece in NatureKit.FOOT_STONES
		LapSpy_room_borders.lap("room_borders:1171")
		var size: Vector3
		LapSpy_room_borders.lap("room_borders:1172")
		if piece == "scree":
			LapSpy_room_borders.lap("room_borders:1173")
			var across: float = rng.randf_range(1.1, 1.7) / NatureKit.width_of(piece)
			LapSpy_room_borders.lap("room_borders:1174")
			size = Vector3(across, rng.randf_range(0.18, 0.3) / NatureKit.height_of(piece), across * rng.randf_range(0.6, 0.9))
		elif stone:
			LapSpy_room_borders.lap("room_borders:1176")
			size = Vector3.ONE * rng.randf_range(0.2, 0.45) / NatureKit.height_of(piece)
		else:
			LapSpy_room_borders.lap("room_borders:1178")
			size = Vector3.ONE * rng.randf_range(0.7, 1.2) / NatureKit.width_of(piece)
		LapSpy_room_borders.lap("room_borders:1179")
		node.scale = size
		LapSpy_room_borders.lap("room_borders:1180")
		node.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)
		LapSpy_room_borders.lap("room_borders:1181")
		node.position = plane - view.normals[side] * inward + tangent * along
		LapSpy_room_borders.lap("room_borders:1182")
		var reach: float = NatureKit.width_of(piece) * size.x * 0.5
		LapSpy_room_borders.lap("room_borders:1183")
		var slope: Vector3 = RoomGroundFrame.ground_slope(view, node.position, tangent, view.normals[side])
		LapSpy_room_borders.lap("room_borders:1184")
		if slope.length() > RoomBands.STEEP_BANK and piece != "scree":
			# A steep slope keeps only its scree: a pebble or a tuft on it was buried whole, or stuck out of it.
			LapSpy_room_borders.lap("room_borders:1186")
			node.free()
			LapSpy_room_borders.lap("room_borders:1187")
			continue
		# A stone or scree bedded in the turf rather than set on it.
		LapSpy_room_borders.lap("room_borders:1189")
		var bedded: float = size.y * NatureKit.height_of(piece) * 0.3 if stone or piece == "scree" else 0.0
		LapSpy_room_borders.lap("room_borders:1190")
		if slope.length() > RoomBands.SLOPED_BANK:
			# Lying along the slope, as the bank's stones do (FIX.20).
			LapSpy_room_borders.lap("room_borders:1192")
			Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, slope, reach, tangent, view.normals[side],
				RoomBands.MAX_BANK_LEAN if stone or piece == "scree" else RoomBands.MAX_HEDGE_LEAN, true), -side_lift - bedded, view, batch.holder)
		else:
			# On the lowest ground under it: a slab of scree set by its middle stood off a falling slope (FIX.20).
			LapSpy_room_borders.lap("room_borders:1196")
			Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, reach, tangent, view.normals[side], true), -side_lift - bedded, view, batch.holder)
		LapSpy_room_borders.lap("room_borders:1197")
		if stone or piece == "scree":
			LapSpy_room_borders.lap("room_borders:1198")
			RoomHedges.lay(batch, node, mesh, view.shaded_material(mesh, WHITE_SHADE),
				view.SHADES[rng.randi() % view.SHADES.size()] * bank_tone(view, side, view.edge_key(side) + ":" + kind, -1), RoomHedges.FOOT)
		else:
			LapSpy_room_borders.lap("room_borders:1201")
			RoomHedges.lay(batch, node, mesh, view.kit_material(mesh), Color.WHITE, RoomHedges.FOOT)

## The tone a bank's stone is drawn in (NatureKit.ROCK_TONES): one for the whole edge, seeded by it so both rooms
## draw the same, and now and then another for a stone (`step`, its slot; -1 for what lies at the bank's foot, which
## takes the edge's own). Wet and dark along water, else warm, neutral, cool or dark: "I think I didn't like full
## all-white rocks everywhere." Both rooms see the water where there is some, as hedge_lean() reads it.
static func bank_tone(view: MapRoomView, side: int, key: String, step: int) -> Color:
	LapSpy_room_borders.lap("room_borders:1208")
	return bank_tone_of(bank_wet(view, side), key, step)

static func bank_wet(view: MapRoomView, side: int) -> bool:
	LapSpy_room_borders.lap("room_borders:1211")
	var wet: bool = view.terrain in RoomHedges.HEDGE_WET
	LapSpy_room_borders.lap("room_borders:1212")
	var water: Variant = view.floor_inputs.get("water_edges")
	LapSpy_room_borders.lap("room_borders:1213")
	if water is Vector4 and (water as Vector4)[side] > 0.5:
		LapSpy_room_borders.lap("room_borders:1214")
		wet = true
	LapSpy_room_borders.lap("room_borders:1215")
	return wet

## bank_tone() of an edge whose wetness is known (`wet`): reads nothing of the room (BorderSite's plans on a worker).
static func bank_tone_of(wet: bool, key: String, step: int) -> Color:
	LapSpy_room_borders.lap("room_borders:1219")
	var weights: Dictionary = {"wet": 3, "dark": 2, "neutral": 2, "warm": 1} if wet else {"warm": 3, "neutral": 3, "cool": 2, "dark": 2}
	LapSpy_room_borders.lap("room_borders:1220")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_borders.lap("room_borders:1221")
	rng.seed = (key + ":tone").hash()
	LapSpy_room_borders.lap("room_borders:1222")
	var tone: String = NatureKit.draw_tone(weights, rng)
	LapSpy_room_borders.lap("room_borders:1223")
	if step >= 0:
		LapSpy_room_borders.lap("room_borders:1224")
		var own := RandomNumberGenerator.new()
		LapSpy_room_borders.lap("room_borders:1225")
		own.seed = (key + ":tone:" + str(step)).hash()
		LapSpy_room_borders.lap("room_borders:1226")
		if own.randf() < 0.25:
			LapSpy_room_borders.lap("room_borders:1227")
			tone = NatureKit.draw_tone(weights, own)
	LapSpy_room_borders.lap("room_borders:1228")
	return NatureKit.ROCK_TONES[tone]

## A run of fence in the side's frame (`turn` inside `holder`) as one mesh: a post at each of `posts` (along the side),
## stood on the ground there, a little out of plumb and of differing height, and two rails from each post's top to the
## next; for a palisade a pointed stake at each and one rail behind them. `ends` false leaves the first and the last
## post out, for a gate's bay between posts that stand already.
static func fence_mesh(view: MapRoomView, holder: Node3D, turn: Transform3D, posts: Array[float], height: float, palisade: bool,
		rng: RandomNumberGenerator, ends: bool = true) -> Mesh:
	LapSpy_room_borders.lap("room_borders:1236")
	var tool := SurfaceTool.new()
	LapSpy_room_borders.lap("room_borders:1237")
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	LapSpy_room_borders.lap("room_borders:1238")
	var bar := BoxMesh.new()
	LapSpy_room_borders.lap("room_borders:1239")
	var feet: Array[float] = []
	LapSpy_room_borders.lap("room_borders:1240")
	for x: float in posts:
		LapSpy_room_borders.lap("room_borders:1241")
		feet.append(RoomDoors.ground_at(view, holder, turn, Vector3(x, 0.0, 0.0)))
	LapSpy_room_borders.lap("room_borders:1242")
	for i: int in range(posts.size()):
		LapSpy_room_borders.lap("room_borders:1243")
		if not ends and (i == 0 or i == posts.size() - 1):
			LapSpy_room_borders.lap("room_borders:1244")
			continue
		LapSpy_room_borders.lap("room_borders:1245")
		var tall: float = height + rng.randf_range(-0.08, 0.1) + 0.25
		LapSpy_room_borders.lap("room_borders:1246")
		var thick: float = 0.2 if palisade else 0.14
		LapSpy_room_borders.lap("room_borders:1247")
		var lean := Basis(Vector3.BACK, rng.randf_range(-0.04, 0.04)) * Basis(Vector3.RIGHT, rng.randf_range(-0.04, 0.04))
		LapSpy_room_borders.lap("room_borders:1248")
		GpuReadback.append(tool, bar, 0, Transform3D(lean * Basis.from_scale(Vector3(thick, tall, thick)),
			Vector3(posts[i], feet[i] - 0.25 + tall * 0.5, 0.0)))
		LapSpy_room_borders.lap("room_borders:1250")
		if palisade:
			# The stake's point: a box turned on its edge over the top.
			LapSpy_room_borders.lap("room_borders:1252")
			GpuReadback.append(tool, bar, 0, Transform3D(lean * Basis(Vector3.BACK, PI / 4.0) * Basis.from_scale(Vector3(thick * 0.7, thick * 0.7, thick)),
				Vector3(posts[i], feet[i] - 0.25 + tall, 0.0)))
	LapSpy_room_borders.lap("room_borders:1254")
	var levels: Array[float] = [height * 0.45, height * 0.88]
	LapSpy_room_borders.lap("room_borders:1255")
	if palisade:
		LapSpy_room_borders.lap("room_borders:1256")
		levels.assign([height * 0.75])
	LapSpy_room_borders.lap("room_borders:1257")
	for i: int in range(posts.size() - 1):
		LapSpy_room_borders.lap("room_borders:1258")
		for level: float in levels:
			LapSpy_room_borders.lap("room_borders:1259")
			var a := Vector3(posts[i], feet[i] + level, 0.0 if not palisade else -0.16)
			LapSpy_room_borders.lap("room_borders:1260")
			var b := Vector3(posts[i + 1], feet[i + 1] + level, a.z)
			LapSpy_room_borders.lap("room_borders:1261")
			var span: Vector3 = b - a
			LapSpy_room_borders.lap("room_borders:1262")
			var turned := Basis(Vector3.BACK, atan2(span.y, span.x))
			LapSpy_room_borders.lap("room_borders:1263")
			GpuReadback.append(tool, bar, 0, Transform3D(turned * Basis.from_scale(Vector3(span.length() + 0.1, 0.1, 0.07)), (a + b) * 0.5))
	LapSpy_room_borders.lap("room_borders:1264")
	tool.generate_normals()
	LapSpy_room_borders.lap("room_borders:1265")
	return GpuReadback.made(tool)
