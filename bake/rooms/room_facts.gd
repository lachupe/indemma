class_name RoomFacts
extends RefCounted

# What a room is, as the model's rules ask it: whether it stands up a tree, whether it is a room of one
# cell at full size, and where along each of its sides its ways leave it. These were static functions of
# MapRoomView, the room's view, and MapLayout, MapElevation and RoomWays called them there, which tied the
# model into the views' dependency cycle (docs/current/architecture.md, "Layers"). They moved here as
# they were; MapRoomView keeps one-line forwarders with the same signatures for one round.
#
# Threads:
# - The up-a-tree rules (stands_aloft() and those under it) run on the main thread and on the loader's thread, each
#   with its own map (MapLayout.prepare_vertical()): climbed_into_tree() keeps its per-map cache (the catalogue's
#   derived memo, CLIMBED, with its room count; MapCatalogue holds the lock), and the names' RegExes are WordLists',
#   made at class load. They need no reset:
#   the cache keys itself on the catalogue and the RegExes are constant. It goes stale only if one catalogue's rooms
#   changed in place at the same count, which nothing does today.
# - side_facts() reads MapLayout's caches: main thread only (src/runtime/core/job_queue.gd).
# - room_scale(), unit_room(), side_span(), way_along(), toward_at() and way_partner() keep no state;
#   side_span() and unit_room() are already called from the loader thread (SpaceElevation.solve(),
#   MapLayout.crossing_shift()).

# --- Up a tree ---------------------------------------------------------------------------------------
#
# One source (ARCH.26): the room readings say per room whether it stands up a tree (`verdicts.up_a_tree`), and
# tools/readings_skies.py writes that as the overlay's `up_a_tree` for every room with a current reading
# (data/overlays/readings_skies.json, under readings.json, so a hand still wins). The client reads it
# (said_up_a_tree()); one rule (climbed_into_tree()) answers only for a room nobody has said anything of, a room
# the readings have not read yet. The name and word lists that guessed it before (MapPresentation's
# UP_A_TREE_NAME/UP_A_TREE_WORDS, TREE_TOP_NAME, TREE_NAMES) and the raised-tree branch are gone.

## Whether a room stands up a tree as build_map_room() builds it (aloft): up a tree (up_a_tree()), outdoors and not
## a bridge.
## RoomWays.wall_depths() asks it too, so that a way up or down stands clear of the leaves round the room; `layout`
## is then the layout the ways are worked out for, the catalogue's where null (package 1.12c).
static func stands_aloft(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, layout: MapLayout = null) -> bool:
	if not BuildClock.on:
		return _stands_aloft_body(catalogue, overlay, room_id, layout)
	var clock_at: int = BuildClock.enter()
	var result: bool = _stands_aloft_body(catalogue, overlay, room_id, layout)
	BuildClock.leave(&"RoomFacts.stands_aloft", clock_at)
	return result

static func _stands_aloft_body(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, layout: MapLayout = null) -> bool:
	if MapPresentation.is_indoor(catalogue, overlay, room_id, layout):
		return false
	for prop: String in overlay.room_props(catalogue, room_id):
		if MapOverlay.is_span(RoomProps.kind_of(prop)):
			return false
	return up_a_tree(catalogue, overlay, room_id)

## What RoomFacts.canopy_of() answers.
const CANOPY_NONE: StringName = &""
const CANOPY_BAKE: StringName = &"bake"
const CANOPY_FRAME: StringName = &"frame"

## Who draws the leaves round a room up a tree (FIX.411, the one rule; tests/test_one_canopy_rule.py forbids a second):
## CANOPY_NONE where it is not up a tree (stands_aloft()); CANOPY_BAKE where it is drawn in the world's frame, a realised
## miniature room (held by a space, drawn on the land: Top of the Tree 17190, In a Tree-top 762) and a small room too: the bake
## lays its sides as the tree's canopy at the platform (found.json `bake.aloft`, bake/steps/bake_answer.gd; bake/side_canopy.py);
## CANOPY_FRAME where it is drawn in a local frame or an instance: the bake lays its leaves in the frame too, at the platform
## (FrameGeometry.wall_of()'s letter "a", bake/side_frames.py, FEAT.67 S3.4 D2b); the client draws them only where the bake has no
## canopy for the side (a room smaller than its cell in a frame, a bake behind the map: SidePieces.drawer_of() `aloft`). The export read the space (`space_of()`) where the sides are laid by the frame (`frame_of()`), and so left
## the realised tree rooms (17 on the land, 5 small) to the client.
static func canopy_of(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, layout: MapLayout = null) -> StringName:
	var laid: MapLayout = layout if layout != null else catalogue.layout
	if not stands_aloft(catalogue, overlay, room_id, layout):
		return CANOPY_NONE
	return CANOPY_BAKE if laid.frame_of(room_id) == MapLayout.WORLD else CANOPY_FRAME

## Whether a room is up a tree, before how it is drawn: what the overlay says (said_up_a_tree(): a hand, else the
## readings' layer), else, for a room nobody has said anything of, climbed_into_tree(). stands_aloft() adds the
## drawing's vetoes (indoors, a bridge); MapElevation's Solver.up_the_tree() and the found tool's `aloft` list ask
## this, without them: a tree house is indoors and still a storey up its tree.
static func up_a_tree(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String) -> bool:
	var said: Variant = said_up_a_tree(overlay, room_id)
	if said != null:
		return bool(said)
	return climbed_into_tree(catalogue, room_id)

## What the overlay says of whether a room stands up a tree (MapOverlay `up_a_tree`, from the room's own entry
## only): true or false, or null where nobody has said. The readings' layer (data/overlays/readings_skies.json)
## says it for every room with a current reading; a hand in data/overlays/readings.json wins over it: Camouflaged
## Hideout (112362), an orcs' lookout on a hill, kept on the ground; Heavy Vegetation (106098), a tangled platform
## over the floor, put up (TODO 2.15).
static func said_up_a_tree(overlay: MapOverlay, room_id: String) -> Variant:
	if overlay == null:
		return null
	var said: Variant = (overlay.rooms().get(room_id, {}) as Dictionary).get("up_a_tree", null)
	return said if said is bool else null

# What names a forest room reached by a way up as the land rising, not a tree: a hill, a slope, a ridge, a
# cliff, a crest, highlands or badlands, a height, a trail or a staircase up, a valley, a gorge, a boulder,
# a fallen trunk.
# On adra.xml these were most of the rooms the way-up rule would have put up a tree that are not (the Low
# Hills of Mirkwood, On Top of a Cliff, the ridges and badlands of the Pennath Tar on the Old East Road).
# (the list: data/vocab/room_words.json, "room_facts.LAND_RISE_NAME")
# What names such a room as the forest's own ground rather than a tree in it: a forest, woods, trees, a
# road, undergrowth, tangles, brambles, vegetation (Tangled Brambles, Dead Forest, Old Forest Road, Pale
# Ash Trees), unless the name says it is up in them as well (ALOFT_NAME: Atop the Trees, Lookout in the
# Trees, Within the Forest Canopy).
# (the list: data/vocab/room_words.json, "room_facts.FOREST_GROUND_NAME")
# Beneath, below or beside the tree, not up it.
# (the list: data/vocab/room_words.json, "room_facts.NOT_UP_A_TREE")
## The table of the catalogue's memo (MapCatalogue.derived_get()) holding the rooms climbed_into_tree() may say yes to, worked
## out once per map: under one key, {"rooms": how many rooms the map had then, "found": {room id: true}}.
const CLIMBED: StringName = &"climbed"

## The rule for a room nobody has said anything of (up_a_tree()): climbed into a tree from the forest floor, a
## forest room reached by a way up from a forest room, whatever its name says ("also any forest room reached by an
## up exit from a forest room counts", the user, 2026-09-30), except where its name says the land rising
## (LAND_RISE_NAME) or the forest's own ground (FOREST_GROUND_NAME), or that it lies beneath or beside the tree
## (NOT_UP_A_TREE). The ways up are gathered once per map (CLIMBED).
static func climbed_into_tree(catalogue: MapCatalogue, room_id: String) -> bool:
	var rooms: int = catalogue.rooms.size()
	var held: Variant = catalogue.derived_get(CLIMBED, 0)
	var kept: Dictionary = held if held != null else {}
	var found: Dictionary = kept.get("found", {}) if int(kept.get("rooms", -1)) == rooms else {}
	if int(kept.get("rooms", -1)) != rooms:
		# Gathered outside the lock.
		for id: String in catalogue.rooms:
			if catalogue.field(id, "terrain", "") != "FOREST":
				continue
			for target: String in ExitRule.of_room(catalogue.rooms, id, "up"):
				if catalogue.field(target, "terrain", "") == "FOREST":
					found[target] = true
		catalogue.derived_set(CLIMBED, 0, {"rooms": rooms, "found": found})
	if not found.has(room_id):
		return false
	var name: String = RoomWords.name_of(catalogue, room_id)
	if WordLists.rx("room_facts.LAND_RISE_NAME").search(name) != null or WordLists.rx("room_facts.NOT_UP_A_TREE").search(name) != null:
		return false
	return WordLists.rx("room_facts.FOREST_GROUND_NAME").search(name) == null or WordLists.rx("room_facts.ALOFT_NAME").search(name) != null

# --- Sides (docs/current/room-rendering.md, "What bounds a side") ---------------------------------------------

## How close two points along a side are to be the same, in cells.
const ALONG_EPSILON: float = 0.0001

## The points a stretch from `from` to `to` is cut at, in order: `from`, those of `cuts` inside it, and `to`, a cut
## nearer than `epsilon` to the one before it (or to `to`) left out, so that the pieces between them run end to end
## over the whole stretch. A cut a sliver from another (two rooms' sides a few ten-thousandths of a cell apart) is
## snapped onto it rather than leaving a sliver of a piece that is then dropped, and with it a gap in the side
## (FIX.252: SideGaps.mark() and plan_side() both cut this way).
static func cut_points(cuts: Array[float], from: float, to: float, epsilon: float) -> Array[float]:
	var inside: Array[float] = []
	for at: float in cuts:
		if at > from + epsilon and at < to - epsilon:
			inside.append(at)
	inside.sort()
	var points: Array[float] = [from]
	for at: float in inside:
		if at - points.back() > epsilon:
			points.append(at)
	points.append(to)
	return points

## How large a room's contents are drawn -- its walls' height, its door, what stands in it -- as a share of
## a room of one cell (docs/current/map-layout.md, "Rooms as rectangles", `scale`): the layout's `scale_of()`, the hand's
## `scale` or else min(w, h, 1), which is 1 for every room of whole cells.
static func room_scale(layout: MapLayout, room_id: String) -> float:
	return clampf(layout.scale_of(room_id), 0.01, 1.0)

## Whether a room's ground is one whole cell at the land's scale (R.3 P2): a room of one cell at full size (unit_room()),
## or one drawn as a mild miniature (ReliefScale), whose contents are drawn smaller but whose ground stands in its view's
## Ground at the land's scale (MapRoomView.ground) over its whole cell. What the ground's own rules ask -- the cliff
## look, a face's ends, the corners' masses, the shoulders -- where unit_room() asked it before.
static func land_cell(layout: MapLayout, room_id: String) -> bool:
	if not layout.rect_of(room_id).size.is_equal_approx(Vector2.ONE):
		return false
	var relief: float = ReliefScale.of(layout, room_id)
	return is_equal_approx(room_scale(layout, room_id), 1.0 if relief >= ReliefScale.HIGHEST - ReliefScale.NONE_EPSILON else relief)

## Whether room `neighbor`'s way out by side `back` leads to another of the rooms across that side and not to room `id`: a long side shared with
## several rooms has its way in the piece across the room it leads to (RoomSides.build_segments(), `own_way`), so toward `id` the piece is a side with
## no way out from either room (MapPresentation.boundary()). Before (FIX.597) the room across read the neighbour's whole side as open by its way and
## built its copy open while the neighbour's own piece was its town wall: Bear Trap 9573, a cage squeezed into Chieftain's Home's cell (MAPEDIT.1041),
## stood open onto Bear's Way 9572, whose way north leads to the Home 9568.
static func elsewhere_way(catalogue: MapCatalogue, neighbor: String, back: int, id: String, laid: MapLayout) -> bool:
	var way: Dictionary = catalogue.exits_of(neighbor).get(Grid.SIDES[back], {})
	if not MapPresentation.visible_exit(way) or id in way.get("outgoing", []):
		return false
	var across: Array = laid.beside(neighbor, back)
	return across.size() > 1 and (way.get("outgoing", []) as Array).any(func(target: Variant) -> bool: return str(target) in across)

## Whether a room is a room of one cell at full size, whose sides are built whole (build_boundary()).
static func unit_room(layout: MapLayout, room_id: String) -> bool:
	var rect: Rect2 = layout.rect_of(room_id)
	return rect.size.is_equal_approx(Vector2.ONE) and is_equal_approx(room_scale(layout, room_id), 1.0)

## The side of a room -- 0 west, 1 north, 2 east, 3 south -- where an outdoor way up or down is drawn as a ledge (TODO
## R.3, the Pandora ledges: overlay data the perf session's layer fills in), or -1 for none. On that side the ground
## keeps its edge (GroundEdges.join() STRAIGHT: the ledge's face is the edge) and its plate is not eased down to the land
## (TerrainFacts.land_edge()).
##
## R.3 (docs/current/ground-and-ways.md, "Ways up and down"): the side of climb_of(). A room in the middle of a chain has two such sides, the ledge
## up from it and the ledge up to it; this says the first, and the second is the first of the room below, so a caller
## that must know both ends of a side asks the room across too, as GroundEdges.room_join() does. climbs_of() has both.
static func climb_side(layout: MapLayout, id: String) -> int:
	if layout == null or not LayoutLand.has_ledge(layout, id):
		return -1
	return int(climb_of(layout, id).get("side", -1))

## The ledge a room's way up or down is drawn as (docs/current/ground-and-ways.md, "Ways up and down"), from the layout's ways on a side
## (MapElevation's Solver.border_ways(), which marks the overlay's `climb` entries): {"side": the side of this room
## it crosses (0 west, 1 north, 2 east, 3 south), "to": the room at its other end, "rise": how much higher that
## room's floor stands, in units, below 0 for the upper room of the pair, "run": the ramp's length in units, "along":
## where its middle line crosses the side, in units from the side's middle, east or north positive, "flank": the side
## of the lower room it runs along, "lay": "flank", or "face" for a ledge laid along the face in `lanes` lanes, whose
## `run` is its top lane's length, whose `along` is where it comes over the rim and whose `flank` is -1}. The ledge up from the room where it has one, else the ledge up to it; {} for a
## room with neither. Any thread, once the heights are applied (LayoutLand.apply_elevation()): it reads the layout.
static func climb_of(layout: MapLayout, id: String) -> Dictionary:
	var found: Array[Dictionary] = climbs_of(layout, id)
	return found[0] if not found.is_empty() else {}

## Every ledge of a room, as climb_of() describes one: the ledge up from it, then the ledge up to it.
static func climbs_of(layout: MapLayout, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if layout == null or not LayoutLand.has_ledge(layout, id):
		return found
	for direction: String in ["up", "down"]:
		var way: Dictionary = LayoutLand.border_way(layout, id, direction)
		if bool(way.get("ledge", false)):
			found.append({"side": int(way["side"]), "to": str(way["to"]), "rise": float(way["rise"]),
				"run": float(way.get("run", 0.0)), "along": float(way.get("along", 0.0)), "flank": int(way.get("flank", -1)),
				"kind": str(way.get("kind", "path")), "by": str(way.get("by", "")), "why": str(way.get("why", "")),
				"lay": str(way.get("lay", "flank")), "lanes": int(way.get("lanes", 1))})
	return found

## One side of a rectangle as an interval along it, in cells of its frame: y for west and east, x for
## north and south (MapLayout.overlap_along()).
static func side_span(rect: Rect2, side: int) -> Vector2:
	return Vector2(rect.position.y, rect.end.y) if side % 2 == 0 else Vector2(rect.position.x, rect.end.x)

## Where along its side `side` a room's own way out to `targets` leaves it, in cells along the side
## (side_span()): the middle of the stretch it shares with the room the way leads to where that room is
## beside it; else, for a room drawn over several cells, the middle of the cell MapLayout.way_cell() picks
## (nearest where the room it leads to is drawn, or the first with nobody across, as for a way that leads
## nowhere mapped); else the side's middle.
##
## `partner` (way_partner()), where given, is the room beside that side the way crosses into: the way leaves at the
## pair's crossing (RectIndex.way_crossing()), the same point the room across draws its end of the road at.
##
## `lists`, where given, are the room's four beside() lists (side_facts()).
static func way_along(layout: MapLayout, room_id: String, side: int, targets: Array, partner: String = "",
		lists: Array = []) -> float:
	var span: Vector2 = side_span(layout.rect_of(room_id), side)
	var next: Array = lists[side] if lists.size() == 4 else layout.beside(room_id, side)
	var through: String = partner if partner in next else ""
	for target: Variant in targets:
		if through.is_empty() and str(target) in next:
			through = str(target)
	if not through.is_empty():
		var at: Vector2 = RectIndex.way_crossing(layout, room_id, through, lists)
		if not is_nan(at.x):
			return clampf(at.y if side % 2 == 0 else at.x, span.x, span.y)
	# A stair along the side to a room a storey up or down across it (RectIndex.stair_across(), SideStairs): the middle
	# of the stretch the two share, where the flight stands, in both rooms.
	for target: Variant in targets:
		if RectIndex.stair_across(layout, room_id, str(target), side):
			var shared: Vector2 = RectIndex.overlap(layout, room_id, str(target), side)
			return clampf((shared.x + shared.y) * 0.5, span.x, span.y)
	var cells: Array[Vector3i] = layout.edge_cells(room_id, side)
	if cells.size() > 1:
		var cell: Vector3i = cells[clampi(RectIndex.way_cell(layout, room_id, side, targets), 0, cells.size() - 1)]
		return clampf(float(cell.y if side % 2 == 0 else cell.x), span.x, span.y)
	return (span.x + span.y) * 0.5

## MapRoomView.toward_way() for a way that leaves its side at `at`, in cells along the side (way_along()).
static func toward_at(layout: MapLayout, room_id: String, side: int, at: float) -> Vector3:
	var span: Vector2 = side_span(layout.rect_of(room_id), side)
	var along: float = ((at - span.x) / maxf(span.y - span.x, ALONG_EPSILON) - 0.5) * Grid.SIZE
	if is_zero_approx(along):
		return Vector3.ZERO
	return Vector3(0.0, 0.0, -along) if side % 2 == 0 else Vector3(along, 0.0, 0.0)

## The room beside one side of a room that a way that way crosses into: the first of the way's own `targets`
## beside it there; else a room beside it whose way back leads here (a one-way exit from the room across, or
## this room's own way that way leading elsewhere); "" for none. The road ends, the opening and the marker of
## both rooms stand at the pair's crossing (RectIndex.way_crossing()), so that a road leaving a room of a whole
## cell east into a room half a cell deep on the northern half of its east side meets that room's road.
## "Make sure the roads always connect".
static func way_partner(catalogue: MapCatalogue, room_id: String, side: int, targets: Array, lists: Array = []) -> String:
	var next: Array = lists[side] if lists.size() == 4 else catalogue.layout.beside(room_id, side)
	for target: Variant in targets:
		if str(target) in next:
			return str(target)
	var back: String = Grid.SIDES[(side + 2) % 4]
	for other: Variant in next:
		if room_id in ((catalogue.exits_of(str(other)).get(back, {}) as Dictionary).get("outgoing", []) as Array):
			return str(other)
	return ""

## What building a room asks of each of its sides, worked out once (TODO FIX.2: side_pieces(), the marker and
## MapTerrain.road_leaves() each asked MapLayout.beside() three to five times a side for the same answer): per
## side, in SIDES order, {"beside": the rooms across it (MapLayout.beside()), "lists": the four sides' lists,
## "targets": its way's own targets, "partner": way_partner(), "along": way_along() through the partner,
## "toward": MapRoomView.toward_way()}. The same answers as asking each, for the layout as it stands now.
static func side_facts(catalogue: MapCatalogue, room_id: String) -> Array[Dictionary]:
	if not BuildClock.on:
		return _side_facts_body(catalogue, room_id)
	var clock_at: int = BuildClock.enter()
	var result: Array[Dictionary] = _side_facts_body(catalogue, room_id)
	BuildClock.leave(&"RoomFacts.side_facts", clock_at)
	return result

static func _side_facts_body(catalogue: MapCatalogue, room_id: String) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var exits: Dictionary = catalogue.exits_of(room_id)
	var lists: Array = []
	for side: int in range(4):
		lists.append(layout.beside(room_id, side))
	var facts: Array[Dictionary] = []
	for side: int in range(4):
		var targets: Array = (exits.get(Grid.SIDES[side], {}) as Dictionary).get("outgoing", [])
		var partner: String = way_partner(catalogue, room_id, side, targets, lists)
		var along: float = way_along(layout, room_id, side, targets, partner, lists)
		facts.append({"beside": lists[side], "lists": lists, "targets": targets, "partner": partner, "along": along,
			"toward": toward_at(layout, room_id, side, along)})
	return facts

# What the rooms' words say a door with no name is (FEAT.144 T1b-2; the fixtures study's T1 steps 4 and 5), asked by
# MapPresentation.door_look() for a door under a roof or under rock and for a town's, where the name's family says nothing because
# there is no name. A hand's `door_looks` and a door's name still win; the land and the kit come after. The words are the clause of
# either room that names this side and no other ("a heavy curtain hangs in the doorway to the north", "a great slab of rock blocks
# the way east", "iron bars close the passage south"), read from both rooms alike so that the two rooms that build the edge agree.
#   "cloth" a curtain, a tapestry, cobwebs: hung over the gap, flush, no arched frame; "rock" a slab, a boulder, rubble: in the rock of
#   the side, no masonry arch; "barred" iron bars, a grate: a barred leaf in the doorway (RoomDoors.hang_arch_leaf()).
# D4 (the user, 2026-11-08: "a found secret opens as a natural door with a leaf of the surround's material"): a hidden door nothing
# names, between rooms under rock (a tunnel, a cavern), is a door of rock, never the dungeon's arch (hidden_look()).

## The families the words give, in the order they are looked for, with their word lists.
const WORD_FAMILIES: Array[Array] = [
	["barred", "map_presentation.BARS_WAY_WORDS"],
	["cloth", "map_presentation.CLOTH_WAY_WORDS"],
	["rock", "map_presentation.SLAB_WAY_WORDS"],
]

## The look the words give the nameless door on side `side` of `id` (one of WORD_FAMILIES' names), or "".
static func words_look(catalogue: MapCatalogue, id: String, side: int, overlay: MapOverlay = null) -> String:
	# A portcullis the props layer names on the side is the nameless door's leaf of bars (FEAT.144 T2).
	if portcullis_on(catalogue, overlay, id, side):
		return "barred"
	var direction: String = MapPresentation.SIDES[side]
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var heard: Array[Array] = [[id, direction]]
	if not far.is_empty():
		heard.append([far, MapPresentation.opposite(direction)])
	for family: Array in WORD_FAMILIES:
		var words: RegEx = WordLists.rx(str(family[1]))
		for room: Array in heard:
			var text: String = str(catalogue.field(str(room[0]), "description", "")).replace("\n", " ").to_lower()
			for found: RegExMatch in words.search_all(text):
				var named: Array[String] = MapPresentation.clause_sides(text, found)
				if named.size() == 1 and named[0] == str(room[1]):
					return str(family[0])
	return ""

## Whether the door on side `side` of `id` is hidden from either room of its edge (a DOOR exit with the HIDDEN door flag).
static func door_hidden(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var direction: String = MapPresentation.SIDES[side]
	if MapPresentation.secret_door(catalogue.exits_of(id).get(direction, {})):
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction)
	return not far.is_empty() and MapPresentation.secret_door(catalogue.exits_of(far).get(MapPresentation.opposite(direction), {}))

## The look of a hidden door nothing names and the words do not speak of, between rooms under rock: "rock" if either room is
## a tunnel or a cavern (the way is a door in the rock), else "".
static func hidden_look(catalogue: MapCatalogue, id: String, side: int) -> String:
	if not door_hidden(catalogue, id, side):
		return ""
	var far: String = RoomWays.far_end(catalogue, id, MapPresentation.SIDES[side])
	for room: String in [id, far]:
		if not room.is_empty() and catalogue.field(room, "terrain", "") in ["TUNNEL", "CAVERN"]:
			return "rock"
	return ""

# An arch the words name on a side (FEAT.144 T10; the user, 2026-11-08: "Archway whenever named, wall ADDED if freestanding"). The
# clause of either room that names this side and no other, as words_look() reads one: "an archway leads north". Word lists stay in
# the code (no vocab key, so no props bake).

## The words that put an arch in a way: an archway, an arched opening or doorway, a gateway, "the great arch" (not the "arches" of a
## ceiling, nor trees that "arch" over a path), and the words that make that arch a ruin.
const ARCH_WORDS: Array[String] = ["archways?", "arched (?:[a-z-]+ ){0,2}(?:opening|doorway|entrance|entry|passage|portal|gate|exit|way)s?", "gateways?",
	"(?:an?|the) (?:[a-z-]+,? ){0,2}arch"]
const RUIN_ARCH_WORDS: Array[String] = ["ruined", "ruins?", "broken", "crumbl\\w+", "collapsed", "fallen", "shattered", "tumbled"]
## The words that make an arch one of wood (563 Grazing Fields: "a carved, wooden arch").
const WOOD_ARCH_WORDS: Array[String] = ["wooden", "wood", "timber", "timbered", "oaken", "log"]

## A list of words as one pattern.
static func any_of(words: Array[String]) -> RegEx:
	return WordLists.compiled("\\b(?:" + "|".join(words) + ")\\b")

## "gateway" when the words of either room name a gateway on side `side` of `id`, "arch" when they name another arch there,
## "" for none. Not an arch put somewhere else by the words before it ("in front of the arch": opening_away) nor only seen from
## here (opening_far).
static func arch_word(catalogue: MapCatalogue, id: String, side: int) -> String:
	return str(arch_reading(catalogue, id, side).get("word", ""))

## The doorway prop (an archway or portcullis named "kind@side", MapOverlay.opening_on()) either room of the edge stands on side
## `side` of `id`, or {}. Asked of both rooms, as BarrierOpening.doorway_on() does.
static func way_prop(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Dictionary:
	if catalogue == null or overlay == null or side < 0 or side > 3 or not catalogue.rooms.has(id):
		return {}
	var direction: String = MapPresentation.SIDES[side]
	var found: Dictionary = overlay.opening_on(catalogue, id, direction)
	if not found.is_empty():
		return found
	var far: String = RoomWays.far_end(catalogue, id, direction)
	if far.is_empty() or far == id or not catalogue.rooms.has(far):
		return {}
	return overlay.opening_on(catalogue, far, MapPresentation.opposite(direction))

## The reading of what a side owns as its arch (FEAT.144 T2): arch_reading() of the words, and where the props layer stands an
## archway or a portcullis on the side ("bars": the barred leaf), that prop's own word where the clause has none: a ruined or broken
## state is a ruin, a timber make is wood (the layer's closed fields, read from the same words). {} for none. One reading for the
## words' arch and the prop's, so an archway named "a carved, wooden arch" is wood whichever way it was found.
static func way_reading(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Dictionary:
	var said: Dictionary = arch_reading(catalogue, id, side)
	var prop: Dictionary = way_prop(catalogue, overlay, id, side)
	if prop.is_empty():
		return said
	if said.is_empty():
		said = {"word": "arch", "ruin": str(prop.get("state", "")) in ["ruined", "broken"],
			"wood": str(prop.get("material", "")) in ["timber", "living_wood"]}
	else:
		said = said.duplicate()
	if portcullis_on(catalogue, overlay, id, side):
		said["bars"] = true
	return said

## Whether a portcullis the props layer names hangs on the way through side `side` of `id`, on either room's face of it: the guard
## chamber's barred door (102840 "portcullis@south") under the archway the room across names on the same way (102838 "archway@north").
## way_prop() gives the first face's doorway; the bars are the way's whichever face names them.
static func portcullis_on(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	if catalogue == null or overlay == null or side < 0 or side > 3 or not catalogue.rooms.has(id):
		return false
	var direction: String = MapPresentation.SIDES[side]
	if RoomProps.kind_of(str(overlay.opening_on(catalogue, id, direction).get("prop", ""))) == "portcullis":
		return true
	var far: String = RoomWays.far_end(catalogue, id, direction)
	return not far.is_empty() and far != id and catalogue.rooms.has(far) \
		and RoomProps.kind_of(str(overlay.opening_on(catalogue, far, MapPresentation.opposite(direction)).get("prop", ""))) == "portcullis"

## {"word": arch_word(), "ruin": bool, "wood": bool} for the clause that names the arch (an empty record for none).
static func arch_reading(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	if catalogue == null or side < 0 or side > 3 or not catalogue.rooms.has(id):
		return {}
	var arch_rx: RegEx = any_of(ARCH_WORDS)
	var ruin_rx: RegEx = any_of(RUIN_ARCH_WORDS)
	var wood_rx: RegEx = any_of(WOOD_ARCH_WORDS)
	var direction: String = MapPresentation.SIDES[side]
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var heard: Array[Array] = [[id, direction]]
	if not far.is_empty():
		heard.append([far, MapPresentation.opposite(direction)])
	var away: RegEx = catalogue.rule_settings.regex("opening_away")
	var distant: RegEx = catalogue.rule_settings.regex("opening_far")
	for room: Array in heard:
		var text: String = str(catalogue.field(str(room[0]), "description", "")).replace("\n", " ").to_lower()
		for found: RegExMatch in arch_rx.search_all(text):
			if away.search(text.substr(0, found.get_start())) != null:
				continue
			var bounds: Vector2i = MapPresentation.clause_of(text, found)
			var clause: String = text.substr(bounds.x, bounds.y - bounds.x)
			if distant.search(clause) != null:
				continue
			var named: Array[String] = MapPresentation.clause_sides(text, found)
			if named.size() == 1 and named[0] == str(room[1]):
				return {"word": "gateway" if found.get_string().contains("gateway") else "arch", "ruin": ruin_rx.search(clause) != null,
					"wood": wood_rx.search(clause) != null}
	return {}

## A side from `span.x` to `span.y` (cells) cut into runs with the same rooms across, `others` the rooms beside it, each [key, the interval
## of the side it shares]: [{"from", "to", "rooms"}], end to end over the whole side, two cuts a sliver apart taken as one (cut_points()).
static func side_runs(span: Vector2, others: Array) -> Array[Dictionary]:
	var at_rooms: Array[float] = []
	for entry: Array in others:
		var shared: Vector2 = entry[1]
		at_rooms.append(shared.x)
		at_rooms.append(shared.y)
	var cuts: Array[float] = cut_points(at_rooms, span.x, span.y, ALONG_EPSILON)
	var runs: Array[Dictionary] = []
	for k: int in range(cuts.size() - 1):
		var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
		var rooms: Array[String] = []
		for entry: Array in others:
			var shared: Vector2 = entry[1]
			if shared.x <= middle and middle <= shared.y:
				rooms.append(str(entry[0]))
		if not runs.is_empty() and runs.back()["rooms"] == rooms:
			runs.back()["to"] = cuts[k + 1]
		else:
			runs.append({"from": cuts[k], "to": cuts[k + 1], "rooms": rooms})
	return runs

## The runs of room `id`'s side `side` on `layout` (side_runs()), by the rooms beside it.
static func side_runs_of(layout: MapLayout, id: String, side: int, beside: Array) -> Array[Dictionary]:
	var others: Array = []
	for other: Variant in beside:
		others.append([str(other), RectIndex.overlap(layout, id, str(other), side)])
	return side_runs(side_span(layout.rect_of(id), side), others)
