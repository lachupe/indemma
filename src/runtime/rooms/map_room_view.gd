class_name MapRoomView
extends Chamber

## Grid.SIZE, kept for world_terrain.gd, which another session holds: the last name here that is Grid's.
const SIZE: float = Grid.SIZE

const COLORS: Dictionary = {"FIELD": "6a7357", "FOREST": "485c45", "BRUSH": "646c55", "HILLS": "717466", "MOUNTAINS": "80827e", "ROAD": "656c5f", "CITY": "807d78", "INDOORS": "7b7368", "TUNNEL": "5e5e5d", "CAVERN": "696870", "WATER": "425154", "SHALLOW": "556361", "UNDERWATER": "303c40", "RAPIDS": "5f6d6b"}
var id: String = ""
## The window's edge layer this room claimed edges of (EdgeLayer, FEAT.91 package 11): released when the room is freed.
var edge_layer: EdgeLayer = null
## How the room asks for another drawn room by id (MapWindow.view_of(), set by make_room()); invalid on a room made elsewhere (a
## miniature's, a probe's), which then sees none (ARCH.14).
var drawn_view_of: Callable
var model_walled: Callable   ## MapWindow.turf_walled(), set by make_room(): under a house model with the body outside, no ceiling (set_ceiling())
var indoor: bool = false
## Whether the room is one of a building's, under its lid (MapBuildings.key_of()); what stands in it stays under the
## eaves (MapProps.under_eaves(), TODO FIX.85). False for a view built without the buildings' index.
var lidded: bool = false
var guides: Array[MeshInstance3D] = []
var doors: Array[String] = []
var paths: Array[String] = []
var terrain: String = ""
var road_data: Dictionary = {}
var boundary_styles: Array[String] = []
## Per side: the family of rock the boundary is cut from, or "" when it is not rock.
## Set from both rooms sharing the edge, so the two faces agree.
var cave_sides: Array[String] = []
## Per side: whether the two rooms are actually joined there. A building cannot stand in
## front of a way out.
var open_sides: Array[bool] = []
## Per side: whether it is the mouth of a cave onto the open country (MapPresentation.cave_mouth()),
## built as a wall of rock with a hole in it rather than left open.
var mouth_sides: Array[bool] = []
## Per side: whether a way through it with no door, walled all the same, is open across half the side rather than a
## doorway's width: a way on between two places under the sky -- a square into a street, a road at the edge of a
## miniature -- where both rooms, or this one with nobody across, are open to it (open_wide()). "Not the biggest
## ever ... why are openings sometimes so small". A way under a roof or rock, into a building or a cave, stays narrow.
var wide_sides: Array[bool] = []
## Per side: whether the cell beyond it holds the inside of a real building. Such a side
## already has a house behind it and must not also get a decorative front standing in the
## room; see MapBuildings.
var building_sides: Array[bool] = []
var vertical_exits: Array[String] = []
var biome_density: float = 0.0
## Regional planting density, 1.0 being the terrain's own default.
var vegetation: float = 1.0
## Which of a terrain's several looks this room wears. Stable for a given room.
var variant: int = 0
## The named region the room's area belongs to, or "" when unassigned.
var region: String = ""
## The prop styles this room's place may not draw (PropLooks.banned_styles(), data/props/kit_styles.json; TODO FEAT.5).
var banned_styles: Array = []
## Which family of stone this room is cut from; see CaveKit.FAMILIES.
var masonry: String = CaveKit.DEFAULT_FAMILY
## The room's rock was cut by hand (`masonry: hewn` as MapOverlay.resolve() gives it): its walls of natural rock stand
## on a straight line with no spurs at their joins, nothing stands on its floor, and its roof is RoomCeiling.CUT.
var hewn: bool = false
## The wall kit its built walls are drawn in, the look apart from the structure (WallKitRule; MapOverlay.resolve()'s
## `wall_kit`), or "" for its masonry's own pieces. Asked of through WallKitRule's properties, never by name.
var wall_kit: String = ""
## Whether a roof or rock is over it as the wall kits read it (WallKitRule.roofed(), or its `sky` not open).
var walls_roofed: bool = false
## Who built it, as the kits know them (PlacePeople.kit_culture()), or "".
var culture: String = ""
## The same where a word of the room or its site named them (PlacePeople.read_culture()): its walls' tint (MaterialRule.wall_tint()).
var read_culture: String = ""
## Whose things stand in the room (PropLooks.culture_appearance(): a kind's look named for a people): its builders',
## but the orcs' in a room the readings call defiled, which orcs hold whoever cut it -- Moria's dwarven halls, where
## nearly all of Moria's orc things are (docs/current/assets-and-models.md, "Semantic kits"; orcs built 51 rooms there and use 382).
var things_culture: String = ""
## Per side: the wall kit of what stands in the side and belongs to both rooms, its doorway and its end posts
## (RoomMaterials.side_kit()), or "". The same from either room.
var side_kits: Array[String] = []
## What colour this room draws asset-pack meshes in; see Palette.
var kit_tint := Color.WHITE
var kit_saturation: float = Palette.SATURATION
var door_entries: Array[Dictionary] = []
## Per side, which faces of the wall the thing a door of furniture or cloth is named for stands on
## (the baked door record's `faces`): 1 this room's, 2 the room across's, 3 both.
var door_faces: Array[int] = []
## Per side, whether the way across it is climbed (MapPresentation.climb_side()): a scramble, build_scramble().
var climb_sides: Array[bool] = []
## Sides MUME lists a way out by where the map has walled them, as "room:side": DoorState's, for the body's room
## and the room across. Built as an open doorway in the wall, with no leaf (build_map_room()).
static var listed_openings: Dictionary[String, bool] = {}
var exit_labels: Array[Label3D] = []
## The room's ground is the solved surface's and the land draws it (GroundHeight.land_holds(), R2, design/render.md
## section 1): it builds no floor plate, no band body, no corner lip or mass, no soil skirt and no plinth; its props, doors
## and ways stand on GroundHeight.at().
var surfaced: bool = false
## The room is a bridge: its floor is the deck, with water or a drop beneath, and no walls.
var bridge: bool = false
## The turn back that keeps what stands in the room at its own shape where the room is drawn stretched or small
## (RectIndex.shape_back_of()): the border pieces take it as they are laid (RoomBorders.lay_border()), which may be after the
## build, when the view has let go of its catalogue.
var shape_back := Basis.IDENTITY
## The room is its share of a spiral stair's turn (SpiralStair.share_of(), MAPEDIT.17): its floor the steps round a core,
## the shaft's rock round them, no walls of its own and no pieces for its ways up and down. {} for any other room.
var spiral_share: Dictionary = {}
## The waterfront a room is drawn as the deck of (MapPresentation.waterfront_deck(), TODO FIX.73): a pier, jetty, dock or
## landing, built as a bridge (`bridge`) whose deck MapProps adds (MapProps.waterfront_item()); {} for any other room.
var deck_front: Dictionary = {}
## Whether the room stands up a tree (stands_aloft()): its sides are the tree's leaves and branches, its
## floor planks, and nothing grows on it.
var aloft: bool = false
## How many house fronts a city room shows: none inside a building or under a roof, one on a
## street, two where the text speaks of houses.
var frontage: int = 0
## What is over this room -- open sky, a roof, or rock. Decides the light in it; see
## MapLighting.
var sky: String = RoomSky.OPEN
## The ceiling over a roofed or underground room, for the first-person view; built the first time
## it is wanted. See set_ceiling().
var ceiling: MeshInstance3D
## The room's places by id -- its ways up and down, the spots people stand on, the slots the
## rules place props into -- in its own frame, as RoomLayout resolves them from the overlay.
var anchors: Dictionary = {}
## The light the room's words name (the overlay's `lamp`, RoomLamps), or null: kept from the build for build_lamp(),
## which a miniature's room calls again when the body comes in (LocalSpaceRoot.welcome()).
var lamp_source: Variant = null
## Per way up or down, the node its stairwell is built in: laid out at the default place and
## carried, with everything in it, to wherever the room's layout puts the stairwell.
var stair_frames: Dictionary[String, Node3D] = {}
## Built inside a local space drawn as a miniature (LocalSpaceRoot): nobody stands in it, so it
## has no lamp -- under the miniature's scale a lamp would still light the full-size world around
## it, and spend that world's budget of lights -- and its floor is level. Set before building.
var miniature: bool = false
## Per side, what stands across it when this room or the one there is raised off its level
## (MapElevation.across()): {"room", "rise", "joined", "face"}, with the ground of the room across
## ("relief") and the kind of the group the higher of the two belongs to ("kind"). {} for a side
## with nobody across it, and for every side where no room near is raised.
var side_steps: Array[Dictionary] = []
## The grounds of this room and the eight cells round it, where another kind of land meets this room's
## (GroundEdges.cell_grounds()); empty where none does.
var ground_across := PackedColorArray()
## A room that is not a room of one cell at full size -- a hand sized it over several cells (MapLayout.size_of()),
## or a side of it is cut into more than one segment -- has its sides built a piece at a time (build_segments()):
## per side, per piece along it, [the piece in the side's shell, the piece in its wall group, the cell across its
## middle, what the side is there (MapPresentation.boundary()), its stretch of the side in cells]. The window
## shows each piece or the room's across it as it shows any shared wall (MapWindow.update_owners()).
var long_sides: Array = [[], [], [], []]
## What build_map_room() works out once per side and hands down (side_facts()): read only while the room is
## built, and emptied at its end, since a neighbour may be moved and rebuilt without this room.
var sides_known: Array[Dictionary] = []
## Where the side being built stands in the room's frame: nothing for a room of one cell; for a piece of a
## side cut into segments, its place, drawn as long as it is and at the room's scale (build_segments()).
var segment := Transform3D.IDENTITY
## The same piece where the ground is drawn (R.3 P2): its place in `ground`'s frame, drawn as long as it is and at the
## land's scale (build_segments()). For any room but a mild miniature (ReliefScale) it is `segment`.
var land_segment := Transform3D.IDENTITY
## The room's ground (R.3 P2, docs/current/ground-and-ways.md, "Plates, edges and skirts"): one child, "Ground",
## holding everything that meets the ground -- the floor (TerrainSurface) and the water over it, the faces, lips, ribs
## and corner masses, plinths and terraces, the ways up and down (ledges, stairs, ladders) with their hatches, the
## climbs of the steep paths, a steep step's treads, the steep marks, a scramble, a sea cliff, a bridge's abutments, a
## tree's ground. It is drawn at the land's scale whatever the room's contents are drawn at: a room of steep country
## drawn as a mild miniature (ReliefScale) is drawn that much smaller east and north (RectIndex.size_basis()), and its
## Ground turns that back (ground_basis()), so that its ground fills its cell and meets the land and the rooms beside it
## as a room at full size does; only what stands in the room (props, people, walls, buildings) is drawn small. For every
## other room, a miniature's included, Ground is the view's own frame: what is drawn there is drawn as before.
## Made by build_map_room() (ground_node() makes one at the view's frame for a view built otherwise).
var ground: Node3D
## Per side, the holder in `ground` of what the side puts on the ground (faces, lips, a scramble, a sea cliff): it shows
## and hides with the side's wall shell (MapWindow.update_owners(), show_side()), since both rooms beside a face build
## it and the window shows one copy. A long side's pieces each have one inside it (ground_side()). Made when first asked.
var ground_sides: Array[Node3D] = [null, null, null, null]
## The holder in `ground` paired with each wall group (by its instance id; ground_side()).
var ground_twins: Dictionary = {}
## The sides whose copy this room built and the window does not show (EdgeLayer.owns_side()), freed once the room stood
## (RoomSides.free_side(), ARCH.15): side -> what the window's passes still read of it ({"top", "roof", "door"}:
## RoomSides.side_top(), WayObject.middle_of()). Their shell and wall group stand empty. A side freed that the window
## comes to show has the room built again (MapWindow.update_owners()).
var freed_sides: Dictionary[int, Dictionary] = {}
## The map and overlay the room is being built from, while build_map_room() runs (what build_band() reads of the room across); nothing after.
var _catalogue: MapCatalogue
var _overlay: MapOverlay
## The same for what builds the room's sides (RoomBands, RoomBorders), as a context of its own (RoomBuild); null after.
var room_build: RoomBuild
var bake_sides: Array[Dictionary] = []   # the bake's facts of the four sides, kept past the build (RoomBuild.begin(), side())
## While a piece of a long side a cell long at full size is built (build_segments()), the cell of this room it is the
## side of and the rooms across it: {"cell", "rooms"}, so that its band (build_band()) is the band of that cell's edge,
## seeded as the room of one cell there would seed it (edge_key()); empty otherwise.
var _piece: Dictionary = {}
## What the room's floor was built from and drawn as (MapTerrain.build() sets it): relief, land edge, roads, cell.
var ground_facts := RoomGroundFacts.new()
## What the room's side builders tell each other and what asks after the build: cliff sides, the floor's cut, the ways' sink.
var side_facts := SideFacts.new()
## What the room's words say of its trees (NatureKit.room_mood()), kept by its forest dressing (TerrainDressing.build_details()) for
## the kit-trees trial's default wood; "" for a room no forest dresses.
var tree_mood: String = ""
## The kit tree the room's words name (TreeSpecies.room_species(): "pine", "mallorn"... as the trial's model), kept beside
## tree_mood; "" where none is named, no forest dresses the room or the trial is off.
var tree_species: String = ""
## How far into this room each side's band reaches (build_band()), 0 where the side has none: MapProps keeps its things
## clear of it.
var band_depths: Array[float] = [0.0, 0.0, 0.0, 0.0]
## How far along each side's edge its band runs (build_band()): the whole side, but where it turns a corner into the next
## side, up to the middle of its curve (band_joins()).
var band_ends: Array[Vector2] = [Vector2(-INF, INF), Vector2(-INF, INF), Vector2(-INF, INF), Vector2(-INF, INF)]
## Where the build's time goes, for whoever asked (RoomPhases, MapWindow.room_phases); null otherwise.
var phases: RoomPhases
## The window's plans (RoomPlans), for a room that may be built in steps -- its bands' bodies and its floor's arrays
## made on a worker thread -- and for the kit's table its bands share; null for a room built with no window.
var plans: RoomPlans
## What the rooms built out of sight before this one read of the rooms round them (MapWindow.soil_shared(),
## SoilSkirt.context()), for the length of its build; null for a room built by itself, which reads them itself.
var soil_near: Variant = null
## Whether something of the room is still to be laid from its plan (RoomPlans.finish()): it is built hidden meanwhile.
var plan_pending: bool = false

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")
## A face between a raised room and its neighbour: the rock of the banks, or the leaves under a platform up a tree.
const FACE_ROCK := Color(0.64, 0.62, 0.57)
const FACE_LEAVES := Color(0.33, 0.39, 0.29)
## The notch a ledge's path comes over the rim by: the crest left out either side of its middle, and the horns of rock beside it.
const FACE_NOTCH: float = 1.3
const FACE_HORN: float = 0.6

## GroundEdges.land_spans() with the view's own flags for whether the room stands open on the land.
func land_spans_of(catalogue: MapCatalogue, terrain_type: int) -> Array:
	return GroundEdges.land_spans(catalogue, id, terrain_type, not miniature and not has_meta("aloft") and not indoor and sky == RoomSky.OPEN, _overlay)

## `ways_cache` is RoomLayout.placed_ways()'s, shared by the rooms a window builds in one go.
func build_map_room(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String,
		index: MapBuildings = null, ways_cache: Dictionary = {}) -> void:
	id = room_id
	name = "MapRoom_" + id
	_catalogue = catalogue
	room_build = RoomBuild.begin(self, catalogue, overlay)
	open_over = catalogue != null and catalogue.rooms.has(id) and Storeys.open_above(catalogue.layout, id)
	_overlay = overlay
	# The room's ground, at the land's scale (`ground`), before anything is laid in it.
	RoomGroundFrame.make_ground(self, ReliefScale.of(catalogue.layout, id))
	shape_back = RectIndex.shape_back_of(catalogue.layout, id) if catalogue != null and catalogue.rooms.has(id) else Basis.IDENTITY
	var patch: Dictionary = overlay.resolve(catalogue, id)
	# A natural place (PlaceFloor: sunlit, named for no built thing, the land round it) is its land's terrain, laid and
	# dressed as the rooms round it are, not the paving and furniture of the INDOORS the map calls it.
	terrain = PlaceFloor.terrain_of(catalogue, id)
	indoor = MapPresentation.is_indoor(catalogue, overlay, id)
	# A natural place (PlaceFloor: INDOORS under rock or sheltered, out of any settlement) is the surface's even under its shelter.
	# So is a room a building model stands over (MapLayout.house_floor(), FIX.668): the land, levelled under the model, is its floor.
	surfaced = (not indoor or not PlaceFloor.natural_terrain(catalogue, id).is_empty() or catalogue.layout.house_floor(id)) \
		and catalogue.layout.ground.land_holds(id)
	if surfaced:
		Placement.keep_land(self, catalogue.layout)
	sky = RoomSky.look_sky_of(catalogue, overlay, id)
	lidded = index != null and not index.key_of(id).is_empty()
	biome_density = MapPresentation.biome_density(catalogue, id, terrain)
	region = overlay.region_of(catalogue, id)
	vegetation = clampf(float(patch.get("vegetation", 1.0)), 0.0, 4.0)
	variant = TerrainDressing.variant_of(catalogue, id, terrain, patch)
	var tint := Color(str(patch.get("ground_color", COLORS.get(terrain, "73796c"))))
	var colours: Array = Palette.for_room(patch)
	# The words' light, else the hand torches' and lamps' (RoomLamps.source()).
	lamp_source = RoomLamps.source(patch)
	kit_tint = colours[0]
	kit_saturation = float(colours[1])
	masonry = str(patch.get("masonry", CaveRule.default_family(terrain)))
	hewn = bool(patch.get("hewn", false))
	# Under a roof or rock by the sky rule too (a shop the map calls CITY): the roofed kit of its builders, else their indoor wall, as the
	# bake's faces wear it (KitFace.room_kit(), the one owner: its wall rock and its doorways the same kit as its walls).
	var wears: Dictionary = KitFace.room_kit(catalogue, overlay, id, patch, masonry)
	walls_roofed = bool(wears["roofed"])
	wall_kit = str(wears["kit"])
	culture = PlacePeople.kit_culture(catalogue, id)
	read_culture = PlacePeople.read_culture(catalogue, id)
	var said_of_room: Variant = patch.get("materials")
	things_culture = "orcish" if said_of_room is Dictionary and str((said_of_room as Dictionary).get("state", "")) == "defiled" \
		and culture != "trollish" else culture
	stone.append(make_material(Color(0.39, 0.42, 0.43)))
	trim = make_material(Color(0.52, 0.51, 0.46))
	var exits: Dictionary = catalogue.exits_of(id)
	road_data = MapPresentation.roads(catalogue, overlay, id)
	paths.assign(road_data.keys())
	for direction: String in ["up", "down"]:
		if MapPresentation.visible_exit(exits.get(direction, {})): vertical_exits.append(direction)
	anchors = RoomLayout.resolve(catalogue, overlay, id, vertical_exits, ways_cache)
	# A way the bake has no record of (an exit a hand's overlay added after the bake: it shows after the next, FIX.795) is not built.
	for direction: String in vertical_exits.duplicate():
		if not anchors.has("exit:" + direction):
			vertical_exits.erase(direction)
	RoomExits.keep_clear_of_spaces(self, catalogue)
	for prop: String in overlay.room_props(catalogue, id):
		if str(RoomProps.kinds().get(RoomProps.kind_of(prop), {}).get("place", "")) == "span": bridge = true
	deck_front = MapPresentation.waterfront_deck(catalogue, overlay, id)
	if not deck_front.is_empty(): bridge = true
	if terrain == "CITY" and not bridge and not indoor and not MapPresentation.roofed_city(catalogue, id) \
			and MapPresentation.street_like(catalogue, id):
		frontage = 2 if MapPresentation.many_buildings(catalogue, id) else 1
	if not bridge:
		ground_across = GroundEdges.cell_grounds(catalogue, overlay, id)
	aloft = RoomFacts.stands_aloft(catalogue, overlay, id)
	if aloft:
		set_meta("canopy", true)
		set_meta("aloft", true)
	sides_known = RoomFacts.side_facts(catalogue, id)
	if phases != null: phases.lap(RoomPhases.FACTS)
	# The parts of a room's build named in the long-frame log (fill-stalls, 2026-10-11): room.ground (the floor and,
	# inside it, room.dressing: what grows and lies on it), room.sides (the walls, hedges, bands and faces), room.tail.
	FrameBudget.begin(&"room.ground", id)
	spiral_share = SpiralStair.share_of(catalogue, id)
	if not spiral_share.is_empty():
		SpiralStairSteps.build(RoomGroundFrame.ground_node(self), spiral_share)
	else:
		MapTerrain.build(self, catalogue, patch, tint, overlay)
	if spiral_share.is_empty() and Storeys.see_through(catalogue.layout, id, catalogue.drawn):
		MapTerrain.see_through_floor(self, catalogue)
	FrameBudget.end(&"room.ground")
	if phases != null: phases.lap(RoomPhases.GROUND)
	if aloft:
		RoomTrees.build_deck(self)
	# How far the floors across each side stand from this one, where a room near is raised: the sides
	# are lifted to the ground they run on across, or stand as a face from one floor to the other.
	side_steps.assign(steps_across(catalogue, overlay))
	RoomTrees.mark_tree_steps(self, catalogue, overlay)
	if aloft:
		RoomTrees.build_tree(self, catalogue)
	var whole: bool = RoomFacts.unit_room(catalogue.layout, id)
	for side: int in range(4):
		climb_sides.append(MapPresentation.climb_side(catalogue, id, side))
	if phases != null: phases.lap(RoomPhases.STEPS)
	for side: int in range(4):
		var facts: Dictionary = sides_known[side]
		var targets: Array = facts["targets"]
		# The side cut into segments by the rooms beside it (plan_side()). A room of one cell at full size with one
		# segment the whole side long builds that side whole, as it always has; anything else is built a piece at
		# a time (build_segments()).
		var pieces: Array[Dictionary] = side_pieces(catalogue, id, side, targets, exits.has(Grid.SIDES[side]), facts)
		if not whole or pieces.size() != 1:
			if phases != null: phases.lap(RoomPhases.SIDE_FACTS)
			FrameBudget.begin(&"room.sides", id)
			RoomSides.build_segments(self, catalogue, overlay, index, side, pieces)
			FrameBudget.end(&"room.sides")
			if phases != null: phases.lap(RoomPhases.SIDES)
			var along_marker: Vector3 = normals[side] * 6.5 + (facts["toward"] as Vector3)
			RoomExits.build_exit_marker(self, catalogue, Grid.SIDES[side], along_marker + Vector3.UP * GroundHeight.in_room(self, along_marker))
			guides.append(RoomExits.build_guide(self, side))
			if phases != null: phases.lap(RoomPhases.MARKERS)
			continue
		var boundary: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
		# A way out MUME lists and the map walls (DoorState): a doorway in the wall as it stands, with no leaf.
		if listed_openings.has(id + ":" + str(side)):
			boundary["opening"] = true
		# A climb left as a slope crosses its side on the ground (MapElevation.eased_between()): what bounds the side
		# opens for its path as for an exit along the ground.
		for other: String in facts["beside"]:
			if MapElevation.eased_between(catalogue.layout, id, other):
				boundary["opening"] = true
		RoomDoors.close_to_frame(self, catalogue, overlay, side, facts["beside"], boundary)
		RoomSides.open_to_unclaimed(self, catalogue, overlay, side, pieces[0], boundary)
		if (facts["beside"] as Array).is_empty():
			RoomDoors.open_to_footprint(self, catalogue, overlay, side, catalogue.layout.cell_of(id) + Grid.OFFSETS[side], boundary)
		open_to_envelope(catalogue, overlay, facts["beside"], boundary)
		boundary_styles.append(boundary["kind"])
		cave_sides.append(MapPresentation.cave_masonry(catalogue, overlay, id, side))
		side_kits.append(RoomMaterials.side_kit(self, catalogue, overlay, facts["beside"]))
		open_sides.append(bool(boundary["opening"]))
		mouth_sides.append(bool(boundary.get("mouth", false)))
		building_sides.append(neighbouring_building(catalogue, index, side))
		wide_sides.append(open_wide(catalogue, overlay, boundary, facts["beside"]))
		if boundary["door"]: doors.append(Grid.SIDES[side])
		door_entries.append(MapPresentation.door_entry(catalogue, id, side, overlay))
		door_faces.append(int(EdgeWays.door_on(catalogue, overlay, id, side).get("faces", 3)))
		# Whether the door leads to the room across the side, or elsewhere -- a storey down, a few cells
		# off, behind the falls -- where it stands in a short piece of wall of its own (build_boundary()).
		var across: bool = false
		for other: String in facts["beside"]:
			across = across or MapElevation.joined_across(catalogue, id, side, other)
		doors_away.append(bool(boundary["door"]) and not across)
		# A bridge has open air at its sides, not a wall; only an actual gate is built. The
		# side is still built, as nothing, so that every side has its shell and group for
		# the window and the fading to address.
		# A share of a spiral stair is closed by the shaft's own rock (SpiralStairSteps), not by walls.
		if (bridge or not spiral_share.is_empty()) and not boundary["door"]:
			boundary_styles[side] = "none"
		if phases != null: phases.lap(RoomPhases.SIDE_FACTS)
		FrameBudget.begin(&"room.sides", id)
		build_boundary(side, boundary["opening"], boundary["door"])
		FrameBudget.end(&"room.sides")
		if phases != null: phases.lap(RoomPhases.SIDES)
		# On the ground, which slopes towards a side where a room beside is raised; along the side, where the
		# way leaves it (toward_way()).
		var marker: Vector3 = normals[side] * 6.5 + (facts["toward"] as Vector3)
		RoomExits.build_exit_marker(self, catalogue, Grid.SIDES[side], marker + Vector3.UP * GroundHeight.in_room(self, marker))
		guides.append(RoomExits.build_guide(self, side))
		if phases != null: phases.lap(RoomPhases.MARKERS)
	# Where two of its cliffs turn a corner: one rounded mass of rock (round 10), once both faces stand.
	FrameBudget.begin(&"room.tail")
	RoomCliffs.build_corner_masses(self)
	RoomPlinths.build_terrace(self, catalogue, overlay)
	# Soil under the floor's edge wherever it stands over the ground across (R.3 P3), once the faces that close their
	# sides are known.
	FrameBudget.begin(&"room.soil")
	SoilSkirt.build(self, catalogue, overlay)
	FrameBudget.end(&"room.soil")
	RoomTown.build_town(self)
	build_quay_edges(catalogue, overlay)
	WatchPlatform.build(self, catalogue, overlay)
	build_vessel_rails(catalogue)
	build_lamp()
	if not miniature:
		build_mouth_lights()
	FrameBudget.end(&"room.tail")
	if phases != null: phases.lap(RoomPhases.TAIL)
	for direction: String in vertical_exits:
		# On a spiral stair the steps are the way (SpiralStair.lay_ways()), and an outside piece's door (RoomExits.in_piece(): the cairn's
		# slab) has the piece: no piece, no door; only the usual arrow (the user, 2026-10-25: "add usual up down arrows").
		if spiral_share.is_empty() and not RoomExits.in_piece(catalogue, overlay, id, direction):
			var entry: Dictionary = MapPresentation.named_door(catalogue, id, direction, exits.get(direction, {}))
			build_vertical_exit(direction, RoomExits.hidden_down(self, entry, direction))
			RoomExits.build_vertical_door(self, entry, direction)
		else:
			var arrow: Label3D = way_arrow(direction)
			arrow.position = RoomLayout.point(anchors["exit:" + direction]) + Vector3.UP * 0.35
			RoomGroundFrame.ground_node(self).add_child(arrow)
		RoomExits.build_exit_marker(self, catalogue, direction, RoomLayout.point(anchors["exit:" + direction]) + Vector3.UP)
	build_way_fills()
	# The climbs of the steep trodden paths that stand in this room (package P8; nothing while paths are not drawn).
	PathClimbs.build(self, catalogue, overlay)
	# An exit along the ground (north, east, south, west) gets no stairs, ladder or piece of its own: the land itself is the way
	# (the user, 2026-10-18: "stairs everywhere are a bit confusing"); only a hand's way stays. Pieces belong to up and down.
	if phases != null: phases.lap(RoomPhases.WAYS)
	# The ways through its sides: one WayObject per face of each "sides" row it has (FIX.794), the one drawer of their leaf and cover.
	if not miniature:
		WayObject.hang_all(self, id, catalogue, overlay)
	sides_known = []
	soil = {}
	_catalogue = null
	_overlay = null
	room_build = null

## What is lit in a room under a roof.
##
## A carried light alone gives one moving circle and a black map around it, which is how far
## you can see and not how a place reads. A room under a roof therefore lights itself, so a
## lane of shops has windows in it. It is short of filling the room: the light falls off
## before the corners.
##
## A room under rock has no lamp. Its light is MapLighting's soft underground fill: a lamp
## in every room of a cave made a hot spot in each, showing where the lamps were rather than
## what the place is, and it was a cause of the flicker (see MapLighting.LAMP_NEAR).
##
## The range reaches this room's floor and its four side neighbours' but not the diagonal
## ones', so no floor has more than five lamps and the carried light on it, under the
## renderer's eight per mesh. MapLighting.apply_lamps() fades each lamp by its distance from
## the character and by the zoom, from the `energy` kept on it as metadata.
const LAMP_HEIGHT: float = 2.9
const LAMP_RANGE: float = 11.0
## Warm, because somebody lit it. Only the roofed entry is used; the underground one is kept
## for anything still looking it up, with no energy.
const LAMPS: Dictionary = {
	RoomSky.ROOFED: {"energy": 1.45, "color": Color(1.0, 0.80, 0.52)},
	RoomSky.UNDERGROUND: {"energy": 0.0, "color": Color(0.86, 0.84, 0.78)},
}

## A quay's stone edge along each of its open water sides (MapPresentation.quay_sides(), TODO FIX.73: "quays as a stone
## edge with the water along one side"), standing on the cell's edge (ObjectBridges.build_quay_edge()). The quay's
## floor stays the street's; the water beyond is the room across, the land's sea, or an instance's (InstanceSurround).
## A timber wharf (MapPresentation.wharf(), FIX.73's second step: a quay whose words give planks) is planks over its
## whole floor ("WharfFloor", the boards along its first water side) and timber on pilings along its water sides
## ("WharfEdge_<side>"), no stone face. A waterfront indoors or under rock has its landing inside, at its water
## ("InsideLanding_<side>", MapPresentation.inside_landing()), its walls kept; in a miniature too (Tharbad's A Landing
## 11653), since nothing of it reaches down past the floor.
func build_quay_edges(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not RoomFacts.unit_room(catalogue.layout, id):
		return
	build_inside_landing(catalogue, overlay)
	if miniature:
		return
	var timber: bool = MapPresentation.wharf(catalogue, overlay, id)
	var sides: Array[int] = MapPresentation.quay_sides(catalogue, overlay, id)
	if timber:
		var planks := RoomObjectView.new()
		planks.name = "WharfFloor"
		ObjectBridges.build_wharf_floor(planks, Grid.SIZE)
		planks.position = Vector3.UP * GroundHeight.in_room(self, Vector3.ZERO)
		var first: int = sides[0] if not sides.is_empty() else -1
		if first < 0:
			var water: Array = MapPresentation.waterfront(catalogue, overlay, id).get("water_sides", [])
			first = Grid.SIDES.find(str(water[0])) if not water.is_empty() else 1
		if first == 0 or first == 2:
			planks.rotation.y = PI / 2
		add_child(planks)
	for side: int in sides:
		var edge := RoomObjectView.new()
		edge.name = ("WharfEdge_" if timber else "QuayEdge_") + Grid.SIDES[side]
		# The Elves' waterfront takes the elven quay and jetty pieces (TODO FEAT.3).
		edge.elven_waterfront = culture == MapRoof.ELVEN_CULTURE
		if timber:
			ObjectBridges.build_wharf_edge(edge, Grid.SIZE)
		else:
			ObjectBridges.build_quay_edge(edge, Grid.SIZE)
		edge.position = normals[side] * (Grid.SIZE / 2) + Vector3.UP * GroundHeight.in_room(self, normals[side] * (Grid.SIZE / 2 - 0.5))
		edge.rotation.y = atan2(normals[side].x, normals[side].z)
		add_child(edge)

## A vessel's bulwarks (TODO FIX.77, the user: rooms aboard boats and ferries "cannot be like this, without water outside
## too"): along each outboard side of a room the hand lists as a vessel's deck (`waterfront` kind "vessel", its
## water_sides) that no way leaves by, a waist-high bulwark on the deck's edge ("Bulwark_<side>",
## ObjectBridges.build_bulwark()). The deck itself is the room's bridge prop (PropLooks.deck_look(), "ship_deck"), the
## water round it the sea its water sides open on (SeaLevel, InstanceSurround).
func build_vessel_rails(catalogue: MapCatalogue) -> void:
	if str(deck_front.get("kind", "")) != MapPresentation.VESSEL or miniature or not RoomFacts.unit_room(catalogue.layout, id):
		return
	for side: int in range(4):
		if not Grid.SIDES[side] in deck_front.get("water_sides", []) or not catalogue.targets(id, Grid.SIDES[side]).is_empty():
			continue
		var rail := RoomObjectView.new()
		rail.name = "Bulwark_" + Grid.SIDES[side]
		# A ferry's hull (TODO FIX.113) is smaller than its cell: its bulwarks close the hull's ends, across its beam.
		if PropLooks.deck_look(deck_front) == "ferry_hull":
			ObjectBridges.build_bulwark(rail, ObjectBridges.FERRY_BEAM)
			rail.position = normals[side] * (ObjectBridges.FERRY_LENGTH / 2)
		else:
			ObjectBridges.build_bulwark(rail, Grid.SIZE)
			rail.position = normals[side] * (Grid.SIZE / 2)
		rail.rotation.y = atan2(normals[side].x, normals[side].z)
		add_child(rail)

## The kit whose doorway standing open an open way through `side` takes (TODO MAPEDIT.15): the kit KitFace.way_piece() names for the
## side's `gate_open` where it is a wall kit's own piece that is installed, "" otherwise.
func open_arch_kit(side: int, family: String) -> String:
	if side >= side_kits.size() or str(side_kits[side]).is_empty():
		return ""
	var answer: Dictionary = way_answer(side, family, "gate_open")
	if not bool(answer.get("own", false)) or CaveKit.mesh("gate_open", family, str(answer["kit"])) == null:
		return ""
	return str(answer["kit"])

## The piece `piece` ("gate", "gate_rock", "gate_open") in the way through `side` built in `family`, as KitFace.way_piece() answers it on the
## side's edge record (KitFace.side_record()): the one chooser of a way piece's file, the edge bake's too (w7a). {} with no catalogue.
func way_answer(side: int, family: String, piece: String) -> Dictionary:
	if _catalogue == null:
		return {}
	return KitFace.way_piece(KitFace.side_record(_catalogue, _overlay, id, side), family, piece)

## A waterfront's landing inside, at its water (build_quay_edges()).
func build_inside_landing(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var landing: Dictionary = MapPresentation.inside_landing(catalogue, overlay, id)
	if not landing.is_empty():
		var side: int = int(landing["side"])
		var inside := RoomObjectView.new()
		inside.name = "InsideLanding_" + Grid.SIDES[side]
		ObjectBridges.build_inside_landing(inside, Grid.SIZE, str(landing["deck"]) == "stone")
		inside.position = normals[side] * (Grid.SIZE / 2) + Vector3.UP * GroundHeight.in_room(self, normals[side] * (Grid.SIZE / 2 - 2.0))
		inside.rotation.y = atan2(normals[side].x, normals[side].z)
		add_child(inside)

## A room whose words name a light of its own -- a torch, a fire, a lamp, glowing fungus, lava (the overlay's `lamp`,
## TODO Y.5's second step) -- hangs that as its lamp instead, under a roof taking the roofed lamp over and elsewhere
## where the words put it: RoomLamps says how. A DARK room's is hung too (Y.5 step 3): its own named fire lights it, while
## the room keeps no daylight (its sky is the flag's and the map's, untouched by the lamp).
func build_lamp() -> void:
	if miniature:
		return
	var settings: Dictionary = RoomLamps.settings(sky, lamp_source, LAMPS.get(sky, {}), LAMP_HEIGHT, LAMP_RANGE)
	if settings.is_empty() or float(settings["energy"]) <= 0.0:
		return
	var lamp := OmniLight3D.new()
	lamp.name = "RoomLamp"
	var at: Vector3 = settings["position"]
	if lamp_source != null and sky != RoomSky.ROOFED:
		at.y += GroundHeight.in_room(self, at)
	lamp.position = at
	lamp.light_color = settings["color"]
	# Out, until MapLighting gives it its share on the next frame: a room is streamed in at the
	# edge of the window, and a lamp lit there for even one frame is a flash.
	lamp.light_energy = 0.0
	lamp.visible = false
	RoomLamps.mark(lamp, settings)
	lamp.add_to_group(RenderLayers.LAMP_GROUP)
	MapLighting.lamp_built()
	lamp.omni_range = float(settings["range"])
	lamp.omni_attenuation = float(settings["attenuation"])
	# No shadows. Around a hundred rooms are built at once, the walls between them are
	# already being faded for the camera, and a shadow map each would cost more than the
	# whole terrain.
	lamp.shadow_enabled = false
	add_child(lamp)

## Daylight in a cave's mouth: a soft light just inside the hole in the rock, turned into the cave and
## down onto its floor, at the day's strength and in its colour outside (MapLighting.apply_lamps(),
## meta `daylight`). It is what says the day looks in at the mouth, which the light over the whole view
## (MapLighting.through_mouth()) cannot say by itself. Not in a mouth with a door, which MUME keeps
## shut. No shadow, and faded by distance and zoom, as the lamps are, whose count it is part of.
## `scale_by` is the scale a miniature's room is drawn at in the world: a light's reach is in the
## world's units, whatever its room is scaled by.
const MOUTH_LIGHT_RANGE: float = 16.0
const MOUTH_LIGHT_ANGLE: float = 66.0
const MOUTH_LIGHT_HEIGHT: float = 3.1
const MOUTH_LIGHT_INSET: float = 1.2

func build_mouth_lights(scale_by: float = 1.0) -> void:
	if sky != RoomSky.UNDERGROUND:
		return
	for side: int in range(mouth_sides.size()):
		if not mouth_sides[side] or Grid.SIDES[side] in doors or has_node("MouthLight%d" % side):
			continue
		var light := SpotLight3D.new()
		light.name = "MouthLight%d" % side
		var at: Vector3 = normals[side] * (Grid.SIZE * 0.5 - MOUTH_LIGHT_INSET) + Vector3.UP * MOUTH_LIGHT_HEIGHT
		var toward: Vector3 = (-normals[side] * 6.0 + Vector3.DOWN * 3.4).normalized()
		light.transform = Transform3D(Basis.looking_at(toward, Vector3.UP), at)
		light.scale = Vector3.ONE / maxf(scale_by, 0.01)
		light.spot_range = MOUTH_LIGHT_RANGE * scale_by
		light.spot_angle = MOUTH_LIGHT_ANGLE
		light.spot_attenuation = 1.2
		light.shadow_enabled = false
		# Out until MapLighting gives it its share, as a lamp is (build_lamp()).
		light.light_energy = 0.0
		light.visible = false
		light.set_meta("energy", MapLighting.MOUTH_LIGHT_ENERGY)
		light.set_meta("daylight", true)
		light.add_to_group(RenderLayers.LAMP_GROUP)
		MapLighting.lamp_built()
		add_child(light)

## A soft light from above over each way up or down built in a room with no light of its own (FIX.47, the user,
## 2026-10-08: "Do as you suggest"): a room under rock, or any whose lamp has no strength (build_lamp()), is lit by what
## the character carries alone, two units over the head, and a flight of steps is looked at from above by the map's
## camera: its treads look up, the lantern reaches them at a grazing angle or from below, and the flight was one black
## slab while the walls round it were lit. A spot straight down from over the way's top, as wide as the way, warm and
## weak. It is the carried light's (meta `carried`, MapLighting.apply_lamps()): it has its strength only near the
## bearer and only as the carried light has its own, so a room nobody stands in or by keeps its dark, and so would a
## room a bearer with no light stood in. No shadow. None in a miniature, none in a room with a lamp, none without a
## built way.
const WAY_FILL_ENERGY: float = 0.8
## A way down's share of it: its light hangs nearer the floor round the opening than a way up's over its treads.
const WAY_FILL_DOWN: float = 0.6
const WAY_FILL_OVER: float = 3.0
const WAY_FILL_ANGLE: float = 34.0
const WAY_FILL_COLOR := Color(1.0, 0.93, 0.82)
const WAY_FILL: String = "WayFill_"

func build_way_fills() -> void:
	if miniature:
		return
	var own: Dictionary = RoomLamps.settings(sky, lamp_source, LAMPS.get(sky, {}), LAMP_HEIGHT, LAMP_RANGE)
	if not own.is_empty() and float(own["energy"]) > 0.0:
		return
	for direction: String in vertical_exits:
		var frame: Node3D = stair_frames.get(direction)
		if frame == null or not is_instance_valid(frame) or has_node(WAY_FILL + direction):
			continue
		# Over what the way is built of, in the room's own frame (the label and the frame's holders have no mesh).
		var box := AABB()
		var any: bool = false
		for child: Node in frame.find_children("*", "MeshInstance3D", true, false):
			var piece := child as MeshInstance3D
			if piece.mesh == null:
				continue
			var one: AABB = CeilingScript.box_in(piece, self)
			box = one if not any else box.merge(one)
			any = true
		if not any:
			continue
		var light := SpotLight3D.new()
		light.name = WAY_FILL + direction
		var height: float = maxf(box.end.y, 0.0) + WAY_FILL_OVER
		light.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(box.get_center().x, height, box.get_center().z))
		light.spot_range = height - minf(box.position.y, 0.0) + 1.0
		light.spot_angle = WAY_FILL_ANGLE
		light.spot_attenuation = 0.6
		light.spot_angle_attenuation = 1.6
		light.light_color = WAY_FILL_COLOR
		light.light_specular = 0.0
		light.shadow_enabled = false
		# Out until MapLighting gives it its share, as a lamp is (build_lamp()).
		light.light_energy = 0.0
		light.visible = false
		light.set_meta("energy", WAY_FILL_ENERGY * (WAY_FILL_DOWN if direction == "down" else 1.0))
		light.set_meta("carried", true)
		light.add_to_group(RenderLayers.LAMP_GROUP)
		MapLighting.lamp_built()
		add_child(light)

## A soft light up into a risen ceiling (TODO FEAT.18, step 2: "the light did not reach the vault"): the carried light
## hangs two units over the head and a room's lamp little higher, so a vault eight to fourteen up and the courses that
## carry the walls to it were near black. A wide spot from breast height in the room's middle, straight up, reaching
## the crown: it finds the walls only above the height they used to end at, and the floor not at all -- it lights the
## vault, not the room. In a room with a lamp of its own it is a lamp like that one (MapLighting.apply_lamps()), else
## the carried light's (meta `carried`, as a way's fill is: near the bearer only, and as the carried light has its
## strength). No shadow. None in a miniature, none where the ceiling is out of sight (`unseen`: the dark stays dark),
## none under a ceiling that is not risen.
const VAULT_FILL: String = "VaultFill"
const VAULT_FILL_ENERGY: float = 5.0
const VAULT_FILL_FROM: float = 1.5
const VAULT_FILL_ANGLE: float = 70.0

func build_vault_fill(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if miniature or aloft or sky == RoomSky.OPEN or catalogue == null or overlay == null or not catalogue.rooms.has(id) \
			or has_node(VAULT_FILL):
		return
	var outline: Dictionary = CeilingScript.outline_of(catalogue, overlay, id)
	if str(outline["kind"]).is_empty() or bool(outline.get("unseen", false)) or float(outline.get("lift", 0.0)) <= 0.0:
		return
	var crown: float = (float(outline["edge"]) + float(outline["rise"])) * RoomFacts.room_scale(catalogue.layout, id)
	var light := SpotLight3D.new()
	light.name = VAULT_FILL
	light.transform = Transform3D(Basis.looking_at(Vector3.UP, Vector3.FORWARD), Vector3(0.0, VAULT_FILL_FROM, 0.0))
	light.spot_range = crown - VAULT_FILL_FROM + 2.0
	light.spot_angle = VAULT_FILL_ANGLE
	light.spot_attenuation = 0.5
	light.spot_angle_attenuation = 0.8
	light.light_color = WAY_FILL_COLOR
	light.light_specular = 0.0
	light.shadow_enabled = false
	# Out until MapLighting gives it its share, as a lamp is (build_lamp()).
	light.light_energy = 0.0
	light.visible = false
	light.set_meta("energy", VAULT_FILL_ENERGY)
	var own: Dictionary = RoomLamps.settings(sky, lamp_source, LAMPS.get(sky, {}), LAMP_HEIGHT, LAMP_RANGE)
	if own.is_empty() or float(own["energy"]) <= 0.0:
		light.set_meta("carried", true)
	light.add_to_group(RenderLayers.LAMP_GROUP)
	MapLighting.lamp_built()
	add_child(light)

## Puts the room on the rock's layer if it is under rock (MapLighting.ROCK_LAYER): at a cave's mouth the
## sun keeps its strength for the world outside and leaves the cave to the rock's own light. Called
## once the room is built with its props; its ceiling, built later, is put there as it is built.
func mark_rock() -> void:
	if sky == RoomSky.UNDERGROUND:
		RenderLayers.set_rock(self, true)

## Whether the cell beyond a side holds the inside of a building.
##
## A street's closed side used to take a cottage mesh standing against the wall, because
## nothing in the project was a building. Where the map already puts a shop behind that
## wall, the shop is the building and gets its own roof; a second one leaning on the inside
## of the street would be the same house counted twice.
func neighbouring_building(catalogue: MapCatalogue, index: MapBuildings, side: int, across: Variant = null) -> bool:
	if index == null:
		return false
	for neighbor: String in (across if across is Array else catalogue.layout.beside(id, side)):
		if not index.key_of(neighbor).is_empty():
			return true
	# A local space drawn across the side, or the closed mass standing in a cell a space's room left,
	# is the building there (docs/current/map-layout.md, "Drawing a space"). With Discovery mode on, only once
	# that building is drawn: until then the side is this room's own closed side, a city street's wall rather than a
	# gap onto the land past it (FIX.38, DiscoveryPolicy.building_drawn()).
	if not SpaceNesting.building_beside(catalogue.layout, id, side):
		return false
	return catalogue.discovery.building_drawn(catalogue, catalogue.layout.frame_of(id), catalogue.layout.cell_of(id) + Grid.OFFSETS[side])

## Whether a way through a side, walled all the same, is open across half of it (wide_sides): a way with no door and
## no cave mouth, between this room and `across` all under the open sky and none of them inside -- or this one alone,
## at the edge of a miniature with nobody across. Under rock or a roof too between two drawn rooms of one vast place
## (envelope_joined(), TODO FEAT.29): the group reads as one space, at draw time only.
func open_wide(catalogue: MapCatalogue, overlay: MapOverlay, boundary: Dictionary, across: Array) -> bool:
	# A way the words give a gate or an archway (MapPresentation.named_wall()) is only that wide (FIX.65).
	if not bool(boundary.get("opening", false)) or bool(boundary.get("door", false)) or bool(boundary.get("mouth", false)) \
			or bool(boundary.get("named", false)):
		return false
	if envelope_joined(catalogue, overlay, across):
		return true
	if indoor or sky != RoomSky.OPEN:
		return false
	for other: Variant in across:
		if str(other) == id or not catalogue.drawn(str(other)):
			continue
		if MapPresentation.is_indoor(catalogue, overlay, str(other)) or RoomSky.look_sky_of(catalogue, overlay, str(other)) != RoomSky.OPEN:
			return false
	return true

## Whether a room across a side is drawn and one vast place with this room: both carry the same `envelope.place`
## (OverlaySchema "envelope", TODO FEAT.29). A room across not drawn (Discovery: not entered) keeps the side as it was;
## the grid, the exits, the layout and the editor never see it.
func envelope_joined(catalogue: MapCatalogue, overlay: MapOverlay, across: Array) -> bool:
	if overlay == null:
		return false
	var place: String = envelope_place(catalogue, overlay, id)
	if place.is_empty():
		return false
	for other: Variant in across:
		if str(other) != id and catalogue.drawn(str(other)) and envelope_place(catalogue, overlay, str(other)) == place:
			return true
	return false

## A side of a room of a vast place (its `envelope`, TODO FEAT.29) drawn as open floor, nothing built on it, at draw
## time only (the grid, the exits, the editor and Discovery never see it): toward a drawn room of the same place, the
## group is one floor ("joined"); with nobody across and no way out by it, the room's floor runs on into the place's
## apron and the dark, its rock face standing at the reach (PlaceEnvelope, InstanceSurround), not a wall at the
## rectangle ("outer"). A door, a way out to a room not of the place (a tunnel's mouth), a room across not drawn or not
## of the place keep the side as it was. Sets `boundary`'s "envelope" to what it did.
func open_to_envelope(catalogue: MapCatalogue, overlay: MapOverlay, across: Array, boundary: Dictionary) -> void:
	if overlay == null or bool(boundary.get("door", false)):
		return
	var place: String = envelope_place(catalogue, overlay, id)
	if place.is_empty():
		return
	var others: Array[String] = []
	for other: Variant in across:
		if str(other) != id:
			others.append(str(other))
	if others.is_empty():
		if bool(boundary.get("opening", false)):
			return
		boundary["envelope"] = "outer"
	else:
		for other: String in others:
			if not catalogue.drawn(other) or envelope_place(catalogue, overlay, other) != place:
				return
		boundary["envelope"] = "joined"
		boundary["opening"] = true
	boundary["kind"] = "none"
	boundary["mouth"] = false
	boundary["named"] = false

## The vast place a room is one with (its `envelope`'s "place"), "" for none.
static func envelope_place(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> String:
	var envelope: Variant = overlay.resolve(catalogue, room).get("envelope")
	return str((envelope as Dictionary).get("place", "")) if envelope is Dictionary else ""

## What stands across each side where this room or the one there stands off its level
## (MapElevation): see side_steps. Nothing in a miniature, whose floors are level, but for the rooms
## of an open space -- a perch and its foot -- which it draws one off the other.
func steps_across(catalogue: MapCatalogue, overlay: MapOverlay) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for side: int in range(4):
		result.append({})
	var layout: MapLayout = catalogue.layout
	# A perch and its foot: every other miniature walked in place keeps its floors level.
	var open: bool = layout.in_open_space(id)
	if not (layout.has_elevation() or layout.has_land()) or (miniature and not open):
		return result
	# A room of an open space stands off its foot as the miniature draws it (GroundHeight.open_lift()):
	# a hilltop on a face over its foot, a pit under a face up to the plain it opens from.
	var own: float = layout.ground.open_lift(id) if open else layout.ground.raise_of(id)
	# The world's storey 0 stands on the grid (SPEC sections 2 and 3): no face, plinth or lip stands on a cell's line there,
	# the land is its own slope or cliff. A perch and its foot, which a miniature draws one off the other, keep their faces.
	if MapElevation.on_grid(layout, id) and not open:
		return result
	# Faces stand where rooms are raised, and where the land sets two rooms, or a room and the land
	# beside it, too far apart for a slope (MapElevation.CLIFF).
	for side: int in range(4):
		var step: Dictionary = MapElevation.across(catalogue, id, side)
		if step.is_empty():
			# Nobody across: a raised room stands on a face down to the land beside it, a sunk one under a face up to it.
			if absf(own) > MapElevation.SAME:
				result[side] = {"room": "", "rise": -own, "ground": -own, "joined": false, "face": true, "climb": false,
					"kind": str(layout.elevation_record(id).get("kind", "")), "relief": PackedFloat32Array()}
			continue
		if not bool(step["face"]) and absf(float(step["rise"])) <= MapElevation.SAME:
			continue
		var other: String = step["room"]
		var higher: String = other if float(step.get("ground", step["rise"])) > 0.0 else id
		step["kind"] = str(catalogue.layout.elevation_record(higher).get("kind", ""))
		if bool(step["face"]):
			step["relief"] = TerrainFacts.relief_of(catalogue, other, not MapPresentation.is_indoor(catalogue, overlay, other))
		result[side] = step
	# A great gate standing against a side (a hand-sized outside of the room or the footprint across,
	# LocalSpaceRoot.side_door_stand()) is the face there: its own rock and façade (gate_hold(), FaceDressing.held_back()).
	for side: int in range(4):
		if not result[side].is_empty():
			var gate: Dictionary = gate_against(layout, side)
			if not gate.is_empty():
				result[side]["gate_hold"] = gate_hold(layout, side, gate)
	# What the faces read of the two grounds they stand between (round 5; face_facts(), with the face's functions).
	RoomFaces.face_facts(self, catalogue, overlay, result, open)
	return result


## A hand-sized outside (a Portal of MapLayout.sized_portals(): a great gate) standing against this room's side `side`: at
## the facing side of a room whose rectangle meets this one's on that side's line, in either's frame as drawn in place --
## The Great Gates (17903), of the gate's miniature, west of On the Slopes of a Rising Ridge (16435), which meets its
## footprint's ground and not the room. The Portal, or {}.
func gate_against(layout: MapLayout, side: int) -> Dictionary:
	var mine: Rect2 = layout.rect_of(id)
	for gate: Dictionary in layout.sized_portals():
		if MapLayout.HORIZONTAL.find(str(gate["dir"])) != (side + 2) % 4 or str(gate["room"]) == id:
			continue
		var theirs: Rect2 = layout.rect_of(str(gate["room"]))
		var on_line: bool
		match side:
			0: on_line = absf(mine.position.x - theirs.end.x) < 0.01
			2: on_line = absf(mine.end.x - theirs.position.x) < 0.01
			1: on_line = absf(mine.end.y - theirs.position.y) < 0.01
			_: on_line = absf(mine.position.y - theirs.end.y) < 0.01
		var overlaps: bool = (mine.position.y < theirs.end.y and theirs.position.y < mine.end.y) if side % 2 == 0 \
			else (mine.position.x < theirs.end.x and theirs.position.x < mine.end.x)
		if on_line and overlaps and absf(layout.ground.floor_gap(str(gate["room"]), id)) < Grid.LEVEL_HEIGHT * 6.0:
			return gate
	return {}

## Where a hand-sized outside (`gate`, a Portal of MapLayout.sized_portals(): a great gate) of the room it is taken from
## stands against this room's side `side`, in this room's own frame: Vector3(its middle along the side -- z for a west or
## east side, x for a north or south one --, half its width, its top over this room's floor). The gate's model stands
## centred on its room's middle along the side, `sized` across and about as tall, sunk by its `sink`.
func gate_hold(layout: MapLayout, side: int, gate: Dictionary) -> Vector3:
	var across: String = gate["room"]
	var mine: Vector2 = layout.rect_of(id).get_center()
	var theirs: Vector2 = layout.rect_of(across).get_center()
	var along: float = -(theirs.y - mine.y) * Grid.SIZE if side % 2 == 0 else (theirs.x - mine.x) * Grid.SIZE
	var size: float = float(gate["sized"])
	return Vector3(along, size * 0.5, layout.ground.floor_gap(across, id) + size - float(gate.get("sink", 0.0)))

## Where a stairwell stands in the room, with everything built in it, as the room's layout says:
## the pieces are laid out at the default place, inside a frame that carries them there.
## `hidden`: a hidden way down not found yet (RoomExits.hidden_down()): built whole but not shown, no piece, throat, ring or arrow, only the
## cover the lid lays over its opening (FIX.795 step 5b, the ways trial 2026-12-03: 12926's hidden stair showed whole, its cover nowhere).
## Found, RoomExits.cover_until_found() shows it (the room's build is let go once drawn: nothing is built again).
func build_vertical_exit(direction: String, hidden: bool = false) -> void:
	var well := Node3D.new()
	well.name = "Ascent" if direction == "up" else "Descent"
	var ground: Node3D = RoomGroundFrame.ground_node(self)
	# The floor it stands on, once, on its anchor (a cave shell's floor, FEAT.212; FIX.795 round 4): every reader of its height
	# (RoomWays.reach_of(), its pieces, its lid, the ceiling) reads it there.
	var anchor: Dictionary = CaveShellWays.on_floor(self, ground, anchors["exit:" + direction], direction)
	anchors["exit:" + direction] = anchor
	well.position = RoomLayout.point(anchor)
	well.rotation.y = RoomLayout.exit_turn(direction, anchor)
	# On the ground, at the land's scale (`ground`): the way meets the floor, the face it climbs and the room it leads
	# to where they are drawn, and its anchor is a place of the ground's frame (MapWindow.in_ground()).
	ground.add_child(well)
	var stairs := Node3D.new()
	stairs.name = "Pieces"
	stairs.position = -RoomLayout.exit_pivot(direction)
	well.add_child(stairs)
	stair_frames[direction] = stairs
	well.visible = not hidden
	# The way itself -- a way over the ground, a ladder, rope, winding stair, slope, hole and the rest -- whichever planner made it:
	# the one builder (WayBuilder), which says where its arrow stands.
	var arrow: Label3D = way_arrow(direction)
	arrow.position = WayBuilder.build(self, well, stairs, direction, anchor)
	stairs.add_child(arrow); CaveShellWays.seat(well, anchor)   # FEAT.212: on the shell's own floor

## Whether room `other` is laid out on the map this room is built from (WayBuilder: a way down to a room far below).
func laid_out(other: String) -> bool:
	return _catalogue != null and _catalogue.layout.rooms.has(other)

## The arrow every way up or down carries, the same in every room: "↑" or "↓" over the way.
func way_arrow(direction: String) -> Label3D:
	var arrow := SteadyLabel.make("↑" if direction == "up" else "↓", Vector3.ZERO, Color(0.8, 0.78, 0.62), 18.0, 42, 0.01)
	# Named, so that a miniature's quieting of its labels keeps it (LocalSpaceRoot.quiet_labels()): a way drawn as
	# nothing but its arrow (open water, the upper room of a facing pair) showed nothing at all there (FIX.217, the
	# Shallow Gulf 110683's way down to the wreck).
	arrow.name = RoomExits.WAY_ARROW + direction
	arrow.set_meta(&"way_arrow", true)
	return arrow

## Whether the room is natural ground, not a city's or a building's (its terrain, the space it stands in): its ways over the ground
## are cut in the face's rock (GroundWayBuilder.build()'s `rock`), not laid in dressed stone.
func natural_rock() -> bool:
	return RoomWays.natural_ground(_catalogue, id, terrain)

## Whether the land hides a way (under `frame`): its middle lies below the land (not wholly: a top tread is at the floor, FIX.430).
func buried_way(frame: Node3D) -> bool:
	var box := AABB()
	var any: bool = false
	for piece: Node in frame.find_children("*", "MeshInstance3D", true, false):
		if (piece as MeshInstance3D).mesh == null:
			continue
		var one: AABB = CeilingScript.box_in(piece as MeshInstance3D, self)
		box = one if not any else box.merge(one)
		any = true
	if not any:
		return false
	return box.get_center().y < GroundHeight.in_room(self, box.get_center()) - 0.15

## How high over the deck the tree's crown hangs, at its lowest: over the head, above the leaves at its sides.
const TREE_CROWN: float = 4.4

## What a face is drawn in (build_face()): the rock of the bank's own stones, so that the face and the stones at its
## foot are one rock, and a ledge up it too (RoomWaysBuilder); `leaves` under a platform up a tree. `cliff`: the same
## rock in the tone "cliff", the land's own, for a cliff's mesh whose vertex colours are cliff_colour()'s (round 8).
func face_material(leaves: bool = false, cliff: bool = false) -> ShaderMaterial:
	var stone: Mesh = NatureKit.mesh(NatureKit.BANK_ROCKS[0]) if not leaves and NatureKit.available() else null
	if stone != null:
		return shaded_material(stone, 2, NatureKit.ROCK_TONES["cliff" if cliff else "neutral"], cliff)
	return Palette.shade(null, kit_tint * (FACE_LEAVES if leaves else FACE_ROCK), kit_saturation, 0.0,
		Palette.DETAIL_NONE if leaves else Palette.DETAIL_ROCK)

## One of `pool`, never the one chosen last, so that no two neighbours are the same piece.
static func pick_varied(rng: RandomNumberGenerator, pool: Array[String], last: String) -> String:
	var index: int = rng.randi() % pool.size()
	if pool[index] == last and pool.size() > 1:
		index = (index + 1 + rng.randi() % (pool.size() - 1)) % pool.size()
	return pool[index]

## A name for one side of this room that the room on the other side of it gives the same side:
## the line between the two cells, by where it lies on the map. What is drawn along a boundary
## is seeded from it, so the two copies of a shared wall or bank are alike, and alike in every
## build. Without the cell, which the terrain records, it falls back to the room and the side.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and edge_layer != null and is_instance_valid(edge_layer):
		edge_layer.release(self)

## The room's cell in its own frame's grid (MapLayout.cell_of()): what MapTerrain kept as it laid the floor (ground_facts), else
## the layout's, ZERO for a room the catalogue does not hold. The one cell of a room its builders read (ARCH.15).
func cell() -> Vector3i:
	if ground_facts.has_cell():
		return ground_facts.cell()
	if _catalogue != null and _catalogue.layout != null and _catalogue.rooms.has(id):
		return _catalogue.layout.cell_of(id)
	return Vector3i.ZERO

## The cell of the side being built: the piece's (_piece, a piece of a long side a cell long), else the room's (cell()).
func piece_cell() -> Vector3i:
	return _piece.get("cell", cell())

## Whether the side being built is keyed by its cell's line (edge_key()): a piece's, or a room whose floor was laid on its cell.
## Any other room keys its sides by its id.
func keyed_by_cell() -> bool:
	return not _piece.is_empty() or ground_facts.has_cell()

func edge_key(side: int) -> String:
	# A piece of a long side a cell long: the edge of its own cell (_piece).
	if not keyed_by_cell():
		return id + ":" + str(side)
	return cell_edge_key(piece_cell(), side)

## The key of side `side` of grid cell `cell`: the line between it and the cell across, the same from either.
static func cell_edge_key(cell: Vector3i, side: int) -> String:
	match side:
		0:
			return "v:%d:%d:%d" % [cell.x, cell.y, cell.z]
		2:
			return "v:%d:%d:%d" % [cell.x + 1, cell.y, cell.z]
		1:
			return "h:%d:%d:%d" % [cell.x, cell.y + 1, cell.z]
	return "h:%d:%d:%d" % [cell.x, cell.y, cell.z]

## How much lighter or darker, and warmer or cooler, a piece of a wall or a bank is drawn than
## the room's own colour. Five steps, so that the materials stay few and shared across rooms
## and a region still batches.
const SHADES: Array[Color] = Palette.WALL_SHADES

## A pack mesh in this room's colours, at one of the SHADES and in `tone` (bank_tone()). Remembered by mesh, colour,
## shade and tone, since a room asks for the same few dozens of times and Palette works its key out as text.
##
## A piece of a wall kit that keeps its own colours (WallKitRule.own_colour()) is drawn in them, in white at full
## saturation, its shade and tone still applied: the region's rock tint greyed the pale carved stone.
##
## `country` (round 10, a cliff's rock: face_material()): in the country's palette (Palette.COUNTRY, Palette.SATURATION)
## whatever the room's region -- the land's rock, which a cliff is one rock with, takes no region's palette, and in a
## region with a dark one (Mirkwood's) a cliff stood darker than the land's scarp it runs into.
func shaded_material(mesh: Mesh, shade: int, tone: Color = Color.WHITE, country: bool = false) -> ShaderMaterial:
	var step: int = clampi(shade, 0, SHADES.size() - 1)
	if not _shaded.has(mesh):
		_shaded[mesh] = {}
	var known: Dictionary = _shaded[mesh]
	var own: bool = WallKitRule.own_colour(CaveKit.kit_of(mesh))
	var room_tint: Color = WallKitRule.tint_of(CaveKit.kit_of(mesh)) if own else (Palette.COUNTRY if country else kit_tint)
	var room_saturation: float = 1.0 if own else (Palette.SATURATION if country else kit_saturation)
	# The tone by its hash: to_rgba32() takes every tone over 1 (the cliff's) for white.
	var key := Vector4i(room_tint.to_rgba32(), roundi(room_saturation * 1000.0), step, hash(tone) & 0x7fffffff)
	if not known.has(key):
		# A rock is drawn in its rock, not in whatever its first surface is: some of the kit's
		# small stones list their mossy top first, and came out as green lumps.
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		for surface: int in range(mesh.get_surface_count()):
			var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
			if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
				source = candidate
				break
		known[key] = Palette.shade(source, room_tint * SHADES[step] * tone, room_saturation)
	return known[key]

## The tint a wall kit's piece that keeps its own colours is drawn in (WallKitRule.own_colour()): white, its texture
## as it is.
const OWN_COLOUR := WallKitRule.OWN_COLOUR

static var _shaded: Dictionary[Mesh, Dictionary] = {}

## Rock walls from the cave kit, in place of the boxes and blobs used above ground.
##
## Four segments a side, which is exactly the room's width at the kit's own grid pitch, so
## the pieces meet without gaps or overlap. Corners are filled separately: the wall pieces
## stop at the room edge and would otherwise leave the corner open.
##
## `side_lift` is what build_side() lifted the side's shell by (half the rise to a raised room the ground runs on to),
## which the pieces stand on already.
## `gap`: where a way climbs through the wall (WayOpenings.plan()), the one gap it stands in, its middle along the
## side's tangent and its width (y over 0); the walls fill the rest of the side (CaveKit.segments_about()).
func build_cave_boundary(surface: Node3D, side: int, plane: Vector3, opening: bool, door: bool, family: String,
		mouth: bool = false, wide: bool = false, side_lift: float = 0.0, gap: Vector2 = Vector2.ZERO) -> void:
	var yaw: float = CaveKit.facing(normals[side])
	var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
	# Two pieces per segment, back to back on the boundary: one carved towards this room, one
	# towards the next. A single piece is blank on its far side, which is what anyone
	# standing on that side saw. Their bodies grow in opposite directions from the same
	# plane, so they meet without overlapping.
	#
	# No corner posts. The four segments already span the full width of a side, so a post at
	# the end adds nothing except at map corners, where the four rooms meeting there each
	# placed one and they crossed.
	#
	# Each face varies along the run (vary_wall), seeded from the edge and from which way the
	# face looks, so the room that builds it does not matter. A side with a door is left as the
	# doorway laid it out: its arch and half walls are measured against each other.
	var run: float = tangent.x + tangent.z
	var towards_positive: bool = normals[side].x + normals[side].z < 0.0
	var key: String = edge_key(side)
	var segments: Array[Dictionary] = CaveKit.segments_about(gap.x, gap.y) if gap.y > 0.0 \
		else CaveKit.segments(opening, door, mouth, family, wide)
	# An open way through a side that wears a kit with a doorway standing open (`gate_open`: the elven kits) has that
	# archway in its gap, a doorway wide (TODO MAPEDIT.15, the user: "Why is elven archway only used in some buildings in
	# the city, but not most?": only a way with a door had an arch, 47 of the Grey Havens' ways; an open way was a bare
	# gap in the wall). Not a way half the side wide (a street carrying on), a cave's mouth, or a gap a way climbs
	# through; a kit with no such piece (the dwarven kits) keeps the bare gap.
	if opening and not door and not mouth and not wide and gap.y <= 0.0 and not open_arch_kit(side, family).is_empty() and RoomArches.elven_open(self, side):
		segments.insert(2, {"piece": "gate_open", "offset": 0.0, "scale": 1.0, "single": true})
	for segment: Dictionary in segments:
		var at: Vector3 = plane + tangent * float(segment["offset"])
		var stretch: float = float(segment.get("scale", 1.0))
		# On the lowest of the ground drawn under the piece, a grid pitch wide (lowest_ground()), less the shell's lift:
		# at the floor's height the rock stood in the air where the ground falls away along the side, and sank where it
		# rises (FIX.20). The ground as drawn, not the hills alone: where a room's floor is eased to meet a neighbour's
		# at the side they share (the relief's lift, GroundHeight.room_lift_at(), with no step that lifts the shell, as
		# beside a miniature's level floor or across a step of the land), a piece on the hills alone stood on the
		# room's own floor, over the ground at its foot by the whole difference, and the room across saw the land
		# through the gap under it when the window showed this copy: the Orkish Camp (111413) under the wall that
		# Mountain Clearing (111412) built 1.42 over its floor (FIX.44). Not a doorway's arch, whose leaf hangs at the
		# floor (RoomDoors.build_doorway()); a cave's mouth stands on the ground as the walls beside it do.
		var reach: float = CaveKit.SEGMENT * 0.5 * stretch
		if not bool(segment.get("single", false)) or not door:
			at.y += RoomGroundFrame.lowest_ground(self, at, reach, tangent, normals[side]) - side_lift
		# R.3 P3, the lower-ground rule: the piece straddles the line, and where the ground across -- the room's there or
		# the land -- lies lower than its foot, it reaches down to that, its top where it was (reach_to_ground()): a town's
		# wall stood on its plate with its foot in the air over the land beside it (the ground audit's "stone wall (over
		# the land across)", 105 of 145 in its default rounds), a miniature's cave wall over the land round it (FIX.44's
		# class). Not on a side a face or a plinth closes: the face stretches the walls (RoomSides.build_side()), the plinth
		# is the built room's dressed foot down to the land.
		var step: Dictionary = side_steps[side] if side < side_steps.size() else {}
		var reaches: bool = not (bool(step.get("face", false)) or bool(step.get("plinth", false)))
		if bool(segment.get("single", false)):
			# A doorway's arch, or a cave's mouth, straddles the boundary at its full depth, carved on
			# both faces. What it leaves clear is kept on it for the leaf hung in it (build_doorway()).
			# Its file is KitFace.way_piece()'s on the side's edge record (w7a: the one chooser, the bake's too): a kit's own doorway,
			# its own opening, and its own doors or none; an open way's archway, which only a kit has (open_arch_kit(), TODO
			# MAPEDIT.15); a rock's mouth; none, a bare gap (never the family's pack where no face's answer is one).
			var source: Dictionary = CaveKit.way_source(way_answer(side, family, str(segment["piece"])), family)
			if source.is_empty():
				continue
			var gate_kit: String = str(source["kit"])
			var arch: MeshInstance3D = cave_piece(surface, str(source["piece"]), at, yaw, stretch, str(source["family"]), 1.0, gate_kit, key)
			if arch != null:
				arch.name = "DoorArch" if door else "Mouth"
				# The side's kit where the piece is a kit's at all (kit_of() names any kit that shares the file), none
				# where the kit had no doorway and the family's stands.
				if CaveKit.kit_of(arch.mesh).is_empty():
					gate_kit = ""
				# The kit whose own leaf, at its true size, hangs here where it has one (WayLid.hang_own_leaf()).
				DoorArch.attach(arch, gate_kit, str(source["piece"]))
				if reaches:
					RoomGroundFrame.reach_to_ground(self, arch)
			continue
		var own: MeshInstance3D = cave_piece(surface, str(segment["piece"]), at, yaw, stretch, family)
		var other: MeshInstance3D = cave_piece(surface, str(segment["piece"]), at, yaw + PI, stretch, family)
		if door:
			if reaches:
				RoomGroundFrame.reach_to_ground(self, own)
				RoomGroundFrame.reach_to_ground(self, other)
			continue
		var slot: float = float(segment["offset"]) * run
		vary_wall(own, "%s:%s:%.1f" % [key, "+" if towards_positive else "-", slot], str(segment["piece"]), family)
		vary_wall(other, "%s:%s:%.1f" % [key, "-" if towards_positive else "+", slot], str(segment["piece"]), family)
		if reaches:
			RoomGroundFrame.reach_to_ground(self, own)
			RoomGroundFrame.reach_to_ground(self, other)
	if not door and family == "natural":
		if not hewn:
			soften_seams(surface, side, plane, key, towards_positive, side_lift, gap)
	build_end_posts(surface, side, plane, family, side_lift)

## How tall a side's end post stands at most: the arch over a doorway.
const END_POST_TOP: float = 4.4

## A post at each end of a side walled in a wall kit that has one (its `corner` piece: the elven pillar, the dwarven
## pier), where the walls of two sides meet (TODO FEAT.3: the wall panels carry no pillars of their own, which doubled
## at every joint; the pillar stands at the corners). The side's kit (side_kits) decides, so both rooms' copies of the
## side agree; the sides meeting at a corner each stand the same post in the same place.
func build_end_posts(surface: Node3D, side: int, plane: Vector3, family: String, side_lift: float) -> void:
	var kit: String = side_kits[side] if side < side_kits.size() else ""
	if kit.is_empty() or not WallKitRule.has_piece(kit, "corner"):
		return
	if CaveKit.mesh("corner", family, kit) == null or CaveKit.kit_of(CaveKit.mesh("corner", family, kit)).is_empty():
		return
	var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
	# Where the room stands in its frame, for a kit that draws some of its posts with another file (a ruin's broken
	# pier, WallKitRule.variant()): the corner's own place there, so every copy of a corner's post is the same one.
	var known: bool = _catalogue != null and _catalogue.rooms.has(id)
	var centre: Vector2 = _catalogue.layout.centre_of(id) if known else Vector2.ZERO
	for end: float in [-1.0, 1.0]:
		var at: Vector3 = plane + tangent * end * Grid.SIZE * 0.5
		# The layout's middle is in cells, north up; the room's own frame in units, north at -z.
		var corner: Vector2 = (Vector2(centre.x, -centre.y) * Grid.SIZE + Vector2(at.x, at.z)).snapped(Vector2.ONE * 0.5)
		# The frame by its stored number (SpaceSchema.seed_of(), FEAT.106).
		var mesh: Mesh = CaveKit.mesh("corner", family, kit, "corner:%s:%s" % [SpaceSchema.seed_of(_catalogue.layout, str(_catalogue.layout.frame_of(id))) if known else "", corner])
		var box: AABB = mesh.get_aabb()
		# Stood where the kit's own post stands, by that post's middle: a variant with a heap at its foot (the broken
		# pier and its fallen capstone) is modelled round the same place, and its heap lies beside it.
		var middle: Vector3 = CaveKit.mesh("corner", family, kit).get_aabb().get_center()
		var material: ShaderMaterial = shaded_material(mesh, 2)
		# Never taller than the arch over a doorway, which the lids and the ceilings are measured against (vary_wall()).
		var squat: float = minf(1.0, END_POST_TOP / maxf(box.size.y, 0.01))
		at.y += RoomGroundFrame.lowest_ground(self, at, maxf(box.size.x, box.size.z) * 0.5, tangent, normals[side]) - side_lift
		var post := MeshInstance3D.new()
		post.name = "EndPostA" if end < 0.0 else "EndPostB"
		post.mesh = mesh
		# The piece is modelled off its origin (the dungeon kit's corner fills a cell's corner); stood by its middle.
		post.position = at - Vector3(middle.x, box.position.y * squat, middle.z)
		post.scale = Vector3(1.0, squat, 1.0)
		post.material_override = material
		post.set_meta("opaque_material", material)
		surface.add_child(post)

## One wall piece made a little unlike the pieces beside it.
##
## The kit has two full-width walls, the plain one and a more broken one, and either can be
## turned over end to end. Every face along a run was the same plain piece the same way round,
## so a passage was one slab repeated. Now a piece is one of the two, either way round, a shade
## lighter or darker, and each overlaps its neighbours a little, which hides the hard line
## where two ends met. Natural rock also stands a little taller or shorter, reaches a little
## further in or less far, and leans a degree or two; worked stone keeps its courses level and
## its face flat, because somebody laid it.
##
## Never taller than the arch over a doorway: that is what the lids and ceilings are measured
## against.
func vary_wall(node: MeshInstance3D, seed_key: String, piece: String, family: String) -> void:
	if node == null:
		return
	# Kept for a wall kit that draws its variant with one of several files (RoomMaterials.dress_in_kit()).
	WallPieceFacts.set_vary_key(node, seed_key)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_key.hash()
	# Rock cut by hand keeps its face: every piece the plain one, upright, on the line, a little flatter than a cave's.
	var natural: bool = family == "natural" and not hewn
	if hewn and family == "natural":
		node.scale.z *= 0.8
	if piece == "wall" and not (hewn and family == "natural") and rng.randf() < 0.35:
		var broken: Mesh = CaveKit.mesh("wall_detail", family)
		if broken != null:
			node.mesh = broken
			piece = "wall_detail"
	var scale: Vector3 = node.scale
	scale.x *= rng.randf_range(1.03, 1.07) if natural else 1.02
	if rng.randf() < 0.5:
		scale.x = -scale.x
	if natural:
		if piece != "wall_detail":
			scale.y *= rng.randf_range(1.0, 1.08)
		scale.z *= rng.randf_range(0.9, 1.14)
		node.rotation.y += rng.randf_range(-0.025, 0.025)
	node.scale = scale
	var shade: int = rng.randi() % SHADES.size() if natural else 1 + rng.randi() % 3
	var material: ShaderMaterial = shaded_material(node.mesh, shade)
	node.material_override = material
	node.set_meta("opaque_material", material)

## A spur of rock against a cave wall where two of its pieces meet, now and then, on each face,
## so that the join does not run straight from the floor to the top. The kit's own pillar,
## small and leaning into the wall; kept off the walkable cross like every other thing.
## Each on the ground at its foot, as the wall pieces are (build_cave_boundary(), FIX.44).
## None in or beside `gap`, the gap a way climbs through (build_cave_boundary()): a spur stood in the opening.
func soften_seams(surface: Node3D, side: int, plane: Vector3, key: String, towards_positive: bool, side_lift: float = 0.0,
		gap: Vector2 = Vector2.ZERO) -> void:
	var mesh: Mesh = CaveKit.mesh("pillar", "natural")
	if mesh == null:
		return
	var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
	var run: float = tangent.x + tangent.z
	for face: int in range(2):
		# 0 is the face towards this room, 1 the one towards the next; `inward` points into the
		# room the face looks at.
		var inward: Vector3 = -normals[side] if face == 0 else normals[side]
		var looking: String = ("+" if towards_positive else "-") if face == 0 else ("-" if towards_positive else "+")
		for seam: float in [-4.0, 4.0]:
			var rng := RandomNumberGenerator.new()
			rng.seed = ("%s:%s:seam:%.1f" % [key, looking, seam * run]).hash()
			if rng.randf() > 0.55 or (gap.y > 0.0 and absf(seam - gap.x) < gap.y * 0.5 + RoomWays.SEAM_HALF):
				continue
			var size: float = rng.randf_range(0.28, 0.42)
			var node := MeshInstance3D.new()
			node.name = "Seam"
			node.mesh = mesh
			node.scale = Vector3(size, rng.randf_range(0.35, 0.8), size)
			node.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)
			node.position = plane + inward * rng.randf_range(0.9, 1.15) + tangent * seam
			# Down to the lowest ground across the line where the land under it stands higher (Placement.settle()'s reach_down): it stood on
			# the land a unit in, over the floor of a miniature beside the room (the Orkish Camp, 111413; cave_wall_foot_smoke).
			# Its foot as low as the lowest ground at the wall's foot beside it, both sides of the line: the floor across may lie lower.
			var foot: float = minf(RoomGroundFrame.lowest_ground(self, node.position, size * 2.0, tangent, normals[side], true),
				RoomGroundFrame.lowest_ground(self, plane + tangent * seam, size * 2.0, tangent, normals[side], true))
			Placement.settle(node, node.position.y + foot, -side_lift, self, surface, true)
			var material: ShaderMaterial = shaded_material(mesh, rng.randi() % SHADES.size())
			node.material_override = material
			node.set_meta("opaque_material", material)
			surface.add_child(node)

## Adds one kit piece to a wall group.
##
## Every mesh in a wall group must carry the material the transparency toggle restores when
## the wall becomes solid again, so it is taken from the surface and recorded here rather
## than read back from the instance, which has none until it enters the tree.
##
## `kit`: the wall kit the piece is taken from where it has it (CaveKit.mesh()). The walls' faces are built in the
## family's own pieces and dressed after (RoomMaterials.dress_walls(): each face in the kit of the room it looks into);
## what belongs to both rooms, the doorway, is built in the side's kit here, for the leaf hung in it.
func cave_piece(surface: Node3D, piece: String, where: Vector3, yaw: float, stretch: float = 1.0,
		family: String = "", depth: float = CaveKit.FACE_DEPTH, kit: String = "", variant_at: String = "") -> MeshInstance3D:
	var mesh: Mesh = CaveKit.mesh(piece, family if not family.is_empty() else masonry, kit, variant_at)
	if mesh == null:
		return null
	var material: ShaderMaterial = kit_material(mesh)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = where
	node.rotation = Vector3(0.0, yaw, 0.0)
	# Stretched along the wall, and shallowed across it. Both rooms sharing an edge build
	# their own face, each with the rock body on its own side; at full depth the two bodies
	# would pass through each other.
	node.scale = Vector3(stretch, 1.0, depth)
	node.material_override = material
	node.set_meta("opaque_material", material)
	surface.add_child(node)
	return node

## A pack mesh drawn in this room's colours.
##
## Through the palette rather than by tinting the pack's albedo: the kits ship a sandstone
## colormap, and multiplying that can only make it darker sandstone. Desaturating first is
## what makes a Moria hall grey and a goblin warren dun instead of every cave in
## Middle-earth being the same desert orange. Palette shares the material between rooms
## asking for the same treatment, so a region still batches.
##
## A piece of a wall kit that keeps its own colours (WallKitRule.own_colour(), asked of the mesh: CaveKit.kit_of())
## is drawn in them, not in the region's rock.
func kit_material(mesh: Mesh) -> ShaderMaterial:
	return kit_surface_material(mesh, 0)

## The same, for one surface of a piece that has several: each keeps its own colour.
func kit_surface_material(mesh: Mesh, surface: int) -> ShaderMaterial:
	if WallKitRule.own_colour(CaveKit.kit_of(mesh)):
		return Palette.with_relief(Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, WallKitRule.tint_of(CaveKit.kit_of(mesh)), 1.0))
	return Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, kit_tint, kit_saturation)

## The colour this room's walls of `family` come out in, on the mean: the wall piece they are built of (its wall
## kit's where it has one), its texture's mean as the walls' own material draws it (kit_surface_material()). The one
## source for whatever is to be the same rock as the walls and is not cut from their kit: the way kit's openings
## (WayOpenings.stand()), a stair's model and a ledge's rock in a cave (RoomWaysBuilder). They took the room's tint
## over their own textures, lifted by a number, and stood blue-grey in brown caves (the off-screen pictures of
## 2026-10-08): the tint is the same, the colour under it was not.
func wall_rock(family: String) -> Color:
	var wall: Mesh = CaveKit.mesh("wall", family, wall_kit)
	if wall == null:
		return Color(kit_tint.r * FACE_ROCK.r, kit_tint.g * FACE_ROCK.g, kit_tint.b * FACE_ROCK.b)
	var own: bool = WallKitRule.own_colour(CaveKit.kit_of(wall))
	return Palette.drawn(Palette.mean_colour(wall), WallKitRule.tint_of(CaveKit.kit_of(wall)) if own else kit_tint, 1.0 if own else kit_saturation)

## `surface` of a mesh of another pack drawn as that rock: its own light and dark, the walls' colour (Palette.as_colour()).
func wall_rock_material(mesh: Mesh, surface: int, family: String) -> ShaderMaterial:
	return Palette.as_colour(mesh, surface, wall_rock(family))

## Whether the walls round this room are the cave kit's rock or stone with rock over it: where a stair and a ledge are
## cut from the same rock as the walls (wall_rock()).
func in_rock() -> bool:
	return terrain in ["TUNNEL", "CAVERN"] or sky == RoomSky.UNDERGROUND

func build_boundary(side: int, opening: bool, door: bool) -> void:
	var shell := Node3D.new()
	add_child(shell)
	wall_shells.append(shell)
	var surface := Node3D.new()
	shell.add_child(surface)
	wall_groups.append(surface)
	surface.set_meta("plane_center", normals[side] * Grid.SIZE / 2)
	RoomSides.build_side(self, side, opening, door, shell, surface)

var soil: Dictionary = {}

# --- Sides by segments (docs/current/room-rendering.md, "What bounds a side") ----------------------------------
# A side of a room's rectangle is cut into segments by the stretches of it the rooms beside it share
# (MapLayout.beside(), overlap()). A segment is a wall against the rooms there, an opening where a way
# joins it to one of them, or a boundary where nobody stands, the edge the map draws for a side with no
# way out (a hedge, rock, a bank, a fence). Each is built of pieces no longer than the room's scale, every
# piece the side of a room of one cell drawn that long and at that scale, so that no hedge, wall or door
# is drawn stretched; an opening is one piece at the middle of the stretch it shares with the room it
# leads to, as wide as the room's scale and never wider than that stretch.

## Where along its side a room's way out to `targets` leaves it (way_along()), as an offset from the side's
## middle in the room's own frame, which is drawn stretched over its cells (MapLayout.size_basis()): what
## the exit's marker and the road leaving that side are moved by. Zero where the way leaves at the middle.
static func toward_way(layout: MapLayout, room_id: String, side: int, targets: Array, partner: String = "") -> Vector3:
	return RoomFacts.toward_at(layout, room_id, side, RoomFacts.way_along(layout, room_id, side, targets, partner))

## The pieces one side of a room is built of: side_span() cut by the rooms beside it (plan_side()), those
## an exit joins to it -- the way's own target, or a room whose way back leads here -- opened. `present`: whether
## the room has a way out that way at all, mapped or not (an entry among its exits).
## `facts`, where given, is the side's side_facts(), for the same `targets`.
static func side_pieces(catalogue: MapCatalogue, room_id: String, side: int, targets: Array, present: bool,
		facts: Dictionary = {}) -> Array[Dictionary]:
	var layout: MapLayout = catalogue.layout
	var others: Array = []
	var opens: Array[String] = []
	var back: String = Grid.SIDES[(side + 2) % 4]
	for other: Variant in (facts["beside"] as Array if not facts.is_empty() else layout.beside(room_id, side)):
		var key: String = str(other)
		others.append([key, RectIndex.overlap(layout, room_id, key, side)])
		if targets.has(key):
			opens.append(key)
		elif room_id in ((catalogue.exits_of(key).get(back, {}) as Dictionary).get("outgoing", []) as Array):
			opens.append(key)
	var way: float = NAN
	if present:
		way = float(facts["along"]) if not facts.is_empty() else RoomFacts.way_along(layout, room_id, side, targets,
			RoomFacts.way_partner(catalogue, room_id, side, targets))
	var pieces: Array[Dictionary] = plan_side(RoomFacts.side_span(layout.rect_of(room_id), side), others, opens, way, RoomFacts.room_scale(layout, room_id))
	if catalogue.field(room_id, "terrain", "") == "CITY":
		return SideGaps.mark(pieces, SideGaps.runs(layout, room_id, side, catalogue.drawn))
	return pieces

## A side cut into segments and the segments into pieces, along the side from `span.x` to `span.y` (cells):
## `others` the rooms beside it, each [key, the interval of the side it shares]; `opens` those of them a way
## joins to it; `way` where the room's own way out leaves it (NAN for none); `scale` the room's.
##
## A segment is a run of the side with the same rooms across it (none: a boundary). Where one of them is
## joined to it, the segment that holds the middle of the stretch that room shares has one opening piece
## there, min(the segment's length, scale) wide ("open"); the rest of that room's stretch is wall against
## it ("closed": the way is not there). Where the room's own way leaves elsewhere -- into another frame, or
## where nobody is drawn across -- the piece round the point it leaves at is the way's. The rest is cut into
## equal pieces no longer than `scale`. Each piece: {"from", "to" (cells along the side), "rooms" (the keys
## across it), "way" (the room's own way is built in it), "open", "closed"}.
static func plan_side(span: Vector2, others: Array, opens: Array[String], way: float, scale: float) -> Array[Dictionary]:
	# Cut where a room's stretch begins or ends, two such a sliver apart taken as one (RoomFacts.cut_points()), so the
	# segments run end to end over the whole side.
	var at_rooms: Array[float] = []
	for entry: Array in others:
		var shared: Vector2 = entry[1]
		at_rooms.append(shared.x)
		at_rooms.append(shared.y)
	var cuts: Array[float] = RoomFacts.cut_points(at_rooms, span.x, span.y, RoomFacts.ALONG_EPSILON)
	var segments: Array[Dictionary] = []
	for k: int in range(cuts.size() - 1):
		var middle: float = (cuts[k] + cuts[k + 1]) * 0.5
		var rooms: Array[String] = []
		for entry: Array in others:
			var shared: Vector2 = entry[1]
			if shared.x <= middle and middle <= shared.y:
				rooms.append(str(entry[0]))
		if not segments.is_empty() and segments.back()["rooms"] == rooms:
			segments.back()["to"] = cuts[k + 1]
		else:
			segments.append({"from": cuts[k], "to": cuts[k + 1], "rooms": rooms})
	var pieces: Array[Dictionary] = []
	var way_taken: bool = is_nan(way)
	for run: Dictionary in segments:
		var from: float = run["from"]
		var to: float = run["to"]
		var rooms: Array[String] = run["rooms"]
		var joined: bool = false
		var centre: float = NAN
		for entry: Array in others:
			if not opens.has(str(entry[0])) or not rooms.has(str(entry[0])):
				continue
			joined = true
			var shared: Vector2 = entry[1]
			var middle: float = (shared.x + shared.y) * 0.5
			# One opening to a room, in the segment that holds the middle of the stretch it shares.
			if middle >= from - RoomFacts.ALONG_EPSILON and middle <= to + RoomFacts.ALONG_EPSILON:
				centre = middle
				break
		var holds_way: bool = not way_taken and way >= from - RoomFacts.ALONG_EPSILON and way <= to + RoomFacts.ALONG_EPSILON
		if is_nan(centre) and holds_way and not joined:
			centre = way
		if is_nan(centre):
			split_run(pieces, from, to, rooms, scale, joined)
			continue
		var wide: float = minf(to - from, scale)
		centre = clampf(centre, from + wide * 0.5, to - wide * 0.5)
		split_run(pieces, from, centre - wide * 0.5, rooms, scale, joined)
		pieces.append({"from": centre - wide * 0.5, "to": centre + wide * 0.5, "rooms": rooms, "way": holds_way,
			"open": joined, "closed": false})
		split_run(pieces, centre + wide * 0.5, to, rooms, scale, joined)
		way_taken = way_taken or holds_way
	return pieces

## A run of a side cut into equal pieces no longer than `scale`, none of them the way's (plan_side()).
static func split_run(pieces: Array[Dictionary], from: float, to: float, rooms: Array[String], scale: float,
		closed: bool) -> void:
	if to - from <= RoomFacts.ALONG_EPSILON:
		return
	var count: int = maxi(1, ceili((to - from) / maxf(scale, 0.01) - RoomFacts.ALONG_EPSILON))
	var step: float = (to - from) / count
	for k: int in range(count):
		pieces.append({"from": from + step * k, "to": from + step * (k + 1) if k < count - 1 else to, "rooms": rooms,
			"way": false, "open": false, "closed": closed})

## The box frame built where the wall is not kit stone: posts this far either side of the middle, this wide (RoomBorders
## leaves room for them; FIX.794 slice 2 takes the doorway's size from the side record instead).
const DOOR_POST: float = 1.25
const DOOR_POST_WIDTH: float = 0.32

## The gap a wall of boxes leaves for a doorway (build_side()): this far either side of its middle, under a lintel
## at this height, in a wall this tall and this thick.
const SLAB_GAP: float = 1.2
const SLAB_LINTEL: float = 2.4
const SLAB_WALL_HEIGHT: float = 3.2
const SLAB_THICKNESS: float = 0.2
## A hanging over a gap in rock or dressed stone hangs from this high; the wall is closed over it by a lintel.
const CLOTH_KIT_TOP: float = 3.3
## How far a hanging is lifted about its top edge when the way opens.
const CLOTH_SWING: float = 1.1
## How far a hanging stands off the face of the wall.
const CLOTH_OFF: float = 0.03

## How far either way along a side from where the way crosses it a climb's scramble reaches (build_scramble()).
const SCRAMBLE_REACH: float = 3.3

## How tall the marks' and doors' words stand on the screen, in pixels: what they came to at room
## framing before they were held steady.
const MARKER_PIXELS: float = 15.0

## Whether this room stands under the open shaft of a space that shows what lies below (Storeys.open_above(), read
## while the room is built with its map): it has no ceiling (set_ceiling()).
var open_over: bool = false

## Whether this room stands over the body's head in a space that shows what lies below (MapWindow.over_head(), which
## sets it at every step there): its ceiling is not shown (set_ceiling()).
var overhead: bool = false

## For each side, whether its door leads elsewhere than into the room across it.
var doors_away: Array[bool] = []

## The footprints of the spaces standing inside this room, in its own units (x east, z south), which
## nothing of the room's own is put on.
var kept_clear: Array[Rect2] = []

## How high a ceiling hangs over walls that were not built from a kit, which stand 3.2; a
## ceiling over kit walls hangs just under their tops instead. See RoomCeiling.edge_of().
const CEILING_HEIGHT: float = 3.3

## Shows or hides a ceiling over the room, for seeing it from inside in the first-person view,
## where an open top would put the sky over a cellar. The map's camera looks down from above, and
## there the rooms stay open-topped. Only a room somebody built over or one cut into rock has a
## ceiling to show; under the open sky there is nothing to hang one from.
func set_ceiling(on: bool) -> void:
	if sky == RoomSky.OPEN or CaveRoomField.takes_ceiling(self):
		return
	if on and model_walled.is_valid() and bool(model_walled.call(id)): on = false   # whoever asks: boards on beams stood out of the Mayor's model as a dark bar (FEAT.271)
	# Over the body's head in a space that shows what lies below (`overhead`): no ceiling, which from under the room
	# is a slab hung in the shaft.
	if on and overhead:
		if ceiling != null:
			ceiling.visible = false
		return
	if ceiling == null:
		if not on: return
		# Under the open shaft (`open_over`): the void stands over the room, and one looks up it.
		if open_over: return
		# What hangs overhead is what the room is made of -- rock over a cave, a vault over a
		# hall cut into stone, boards on beams under a roof -- and the room's own words have
		# a say, which the window that built the room can still read. See RoomCeiling.
		const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
		# The window's own rooms, or a miniature's, whose root holds the same map.
		var holder: Node = get_parent()
		var map: MapCatalogue = holder.get("catalogue") as MapCatalogue if holder != null else null
		var visuals: MapOverlay = holder.get("overlay") as MapOverlay if holder != null else null
		ceiling = RoomCeiling.build(self, map, visuals)
		# Its layer before it is in the tree (RenderLayers.UNDRAWN_LAYER says why).
		if sky == RoomSky.UNDERGROUND:
			RenderLayers.set_rock(ceiling, true)
		add_child(ceiling)
	ceiling.visible = on
