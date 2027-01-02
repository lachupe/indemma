class_name MapRoomView
extends Chamber

signal floor_changed

const SIZE: float = Grid.SIZE

var id: String = ""
var play_zone: Dictionary = {}
var people_floor: Dictionary = {}
var on_building: bool = false
var edge_layer: EdgeLayer = null
var drawn_view_of: Callable
var placed_in: StringName = MapLayout.WORLD
var queue_prop: Callable
var model_walled: Callable
var course_stones: Callable
var indoor: bool = false
var lidded: bool = false
var doors: Array[String] = []
var paths: Array[String] = []
var terrain: String = ""
var road_data: Dictionary = {}
var boundary_styles: Array[String] = []
var cave_sides: Array[String] = []
var open_sides: Array[bool] = []
var mouth_sides: Array[bool] = []
var wide_sides: Array[bool] = []
var building_sides: Array[bool] = []
var vertical_exits: Array[String] = []
var biome_density: float = 0.0
var vegetation: float = 1.0
var variant: int = 0
var region: String = ""
var banned_styles: Array = []
var water_runs: bool = false
var masonry: String = WallKits.DEFAULT_FAMILY
var cave: bool = false
var hewn: bool = false
var wall_kit: String = ""
var walls_roofed: bool = false
var culture: String = ""
var read_culture: String = ""
var things_culture: String = ""
var side_kits: Array[String] = []
var kit_tint := Color.WHITE
var kit_saturation: float = Palette.SATURATION
var door_entries: Array[Dictionary] = []
var door_faces: Array[int] = []
var climb_sides: Array[bool] = []
static var listed_openings: Dictionary[String, bool] = {}
var exit_labels: Array[Label3D] = []
var surfaced: bool = false
var bridge: bool = false
var shape_back := Basis.IDENTITY
var spiral_share: Dictionary = {}
var deck_front: Dictionary = {}
var roof_walk: RoofWalk = null:
	set(value):
		roof_walk = value
		remove_meta(DrawnGround.WET_FLOOR)
		if value == null:
			remove_meta(DrawnGround.WALKED_FLOOR)
		else:
			set_meta(DrawnGround.WALKED_FLOOR, value.height)
var aloft: bool = false
var tree_model: String = ""
var frontage: int = 0
var sky: String = BakedRooms.OPEN
var ceiled: bool = false
var ceiling: MeshInstance3D
var loose_hall_columns: Array[Vector3] = []
var anchors: Dictionary = {}
var lamp_source: Variant = null
var stair_frames: Dictionary[String, Node3D] = {}
var miniature: bool = false
var side_steps: Array[Dictionary] = []
var ground_across := PackedColorArray()
var long_sides: Array = [[], [], [], []]
var shell_facts: RoomWalls = null
var segment := Transform3D.IDENTITY
var land_segment := Transform3D.IDENTITY
var piece_span := Vector2.ZERO
var ground: Node3D
var ground_sides: Array[Node3D] = [null, null, null, null]
var ground_twins: Dictionary = {}
var freed_sides: Dictionary[int, Dictionary] = {}
const BUILT_CATALOGUE_READ: String = "MapRoomView: catalogue asked after end_build"

class BuiltFacts:
	extends RefCounted

	const VERTICAL_DIRS: Array[String] = ["up", "down"]

	var area_sides: Array[Dictionary] = []
	var area_swings: Array[Rect2] = []
	var wall_faces: Array[float] = []
	var wall_parts: Array[Array] = []
	var land_rock: Color = Color.TRANSPARENT
	var natural_ground: bool = false
	var open_air: Dictionary[String, bool] = {}
	var way_trees: Dictionary[String, Dictionary] = {}
	var way_models: Dictionary = {}
	var space_heads: Dictionary[String, bool] = {}
	var way_lids: Dictionary[String, Dictionary] = {}
	var has_overlay: bool = false
	var wall_look: String = ""
	var formation_kinds: Array = []
	var side_facts: Array[Dictionary] = []
	var shell_face: ShaderMaterial = null

	func record(view: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, patch: Dictionary) -> void:
		var room_id: String = view.id
		var layout: MapLayout = catalogue.layout if catalogue != null else null
		var in_table: bool = catalogue != null and catalogue.room_table.has(room_id)
		view.ground_facts.on_slope = layout != null and layout.ground != null and layout.ground.on_slope(room_id)
		if layout != null:
			area_sides = BakedRooms.all_side_facts(catalogue, room_id)
			area_swings = ActiveArea.swings_of_room(catalogue, room_id, area_sides)
			var bands: Array[Dictionary] = []
			for side: int in range(4):
				bands.append(BakedEdges.side_facts_on(catalogue, room_id, side, layout.beside(room_id, side)))
			side_facts = bands
		wall_faces = PropSlots.wall_faces(layout, room_id) if layout != null and in_table else PropSlots.UNIT_FACES
		if in_table and PropWallArt.pieces_of(catalogue) != null:
			var parts: Array[Array] = []
			for side: int in range(4):
				parts.append(PropWallArt.wall_parts_for(view, catalogue, side))
			wall_parts = parts
		land_rock = LandRock.at(catalogue, view)
		natural_ground = BakedRooms.flag(catalogue, room_id, "natural_ground")
		for direction: String in VERTICAL_DIRS:
			open_air[direction] = WayMouth.open_air(catalogue, room_id, direction)
			way_trees[direction] = WayMouth.tree_of(catalogue, room_id, direction)
			if catalogue != null and overlay != null:
				way_lids[direction] = BakedEdges.lid_on(catalogue, room_id, direction)
		if in_table and overlay != null:
			var hand_ways: Variant = patch.get("way_models", {})
			if hand_ways is Dictionary and not (hand_ways as Dictionary).is_empty():
				way_models = (hand_ways as Dictionary).duplicate()
		for direction: String in VERTICAL_DIRS:
			if RoomWaysBuilder.space_head_of(catalogue, room_id, direction):
				space_heads[direction] = true
		for direction: String in Grid.SIDES:
			if RoomWaysBuilder.space_head_of(catalogue, room_id, direction):
				space_heads[direction] = true
		has_overlay = overlay != null
		wall_look = BakedRooms.word(catalogue, room_id, "wall_look") if in_table else ""
		formation_kinds = TileStore.of(catalogue).formation_kinds if catalogue != null else []
		shell_face = RockMass.shell_face(catalogue, room_id)

var _built: bool = false
var built_facts := BuiltFacts.new()
var _catalogue: MapCatalogue
var _overlay: MapOverlay
var _side_records: Dictionary[int, Dictionary] = {}
var side_standing: Dictionary[String, PackedVector3Array] = {}
var room_build: RoomBuild
var room_sink: RoomSink
var prop_plan: Dictionary = {}
var bake_sides: Array[Dictionary] = []
var _piece: Dictionary = {}
var ground_facts := RoomGroundFacts.new()
var floor_inputs: Dictionary = {}
var floor_laid: bool = false
var floor_undrawn: bool = false
var floor_transform: Transform3D = Transform3D.IDENTITY
var floor_look: ShaderMaterial = null
var floor_picture: FloorPicture = null
var side_facts := SideFacts.new()
var phases: RoomPhases
var plans: RoomPlans
var laying: PropLaying
var soil_near: Variant = null
var plan_pending: bool = false
var rung: int = RoomRung.NONE
var _patch: Dictionary = {}
var _tint: Color = Color.WHITE

func floor_tint() -> Color:
	return _tint
var _build_step: int = 0

const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")
const FACE_ROCK := Color(0.64, 0.62, 0.57)
const FACE_LEAVES := Color(0.33, 0.39, 0.29)
const FACE_NOTCH: float = 1.3
const FACE_HORN: float = 0.6

const SHELL_MOUTH: float = 2.0
const SHELL_ROCK_TOP: float = 2.6

func land_spans_of(catalogue: MapCatalogue) -> Array:
	return catalogue.layout.ground.land_spans(id)

func _init() -> void:
	ground_facts.catalogue_read = catalogue_of

func catalogue_of() -> MapCatalogue:
	if _built:
		push_error(BUILT_CATALOGUE_READ + " for room " + id)
	return _catalogue

func stair_kit() -> String:
	return KitStair.kit_for(wall_kit, culture)

func build_map_room(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String,
		index: BuildingIndex = null) -> void:
	begin_build(catalogue, overlay, room_id, index)
	while build_next_piece():
		pass

func build_front(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, index: BuildingIndex, ways: PackedStringArray) -> void:
	begin_build(catalogue, overlay, room_id, index)
	take_sides()
	WayObject.hang_listed(self, id, catalogue, ways)
	end_build()

const PIECE_GROUND: int = 0
const PIECE_SIDES: int = 1
const PIECE_TAIL: int = 5
const PIECE_WAYS: int = 6

func begin_build(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, index: BuildingIndex = null) -> void:
	id = room_id
	_built = false
	built_facts = BuiltFacts.new()
	ground_facts.catalogue_read = catalogue_of
	_build_step = PIECE_GROUND
	_ways_done = 0
	way_started = null
	_climbs = []
	_climbs_planned = false
	name = "MapRoom_" + id
	_catalogue = catalogue
	play_zone = PlayZone.of(catalogue, id)
	people_floor = PeopleFloor.of(catalogue, id)
	on_building = TypedRead.text(TypedRead.dict(BakedRooms.record(catalogue, id, "look"), "stands_on"), "on") == "building"
	roof_walk = RoofWalk.of(catalogue, id)
	_side_records.clear()
	side_standing = SidePieces.standing_in(catalogue, id)
	room_build = RoomBuild.begin(self, catalogue, overlay)
	open_over = catalogue != null and catalogue.room_table.has(id) and StoreyRead.open_overhead(catalogue, id)
	wall_scale = MapLayout.room_scale(catalogue.layout, id) if catalogue != null and catalogue.room_table.has(id) else 1.0
	_overlay = overlay
	RoomGroundFrame.make_ground(self, catalogue.layout.ground.relief_scale(id))
	shape_back = RectIndex.shape_back_of(catalogue.layout, id) if catalogue != null and catalogue.room_table.has(id) else Basis.IDENTITY
	_patch = overlay.resolve(catalogue, id)
	var patch: Dictionary = _patch
	terrain = BakedRooms.word(catalogue, id, "floor_terrain")
	indoor = BakedRooms.indoor(catalogue, id)
	surfaced = catalogue.layout.ground.surfaced(id)
	if roof_walk == null and FrameLandFile.beach_floor(catalogue.layout, id):
		set_meta(DrawnGround.WALKED_FLOOR, DrawnGround.beach_height.bind(catalogue.layout, id))
		set_meta(DrawnGround.WET_FLOOR, DrawnGround.beach_wet.bind(catalogue.layout, id))
	if surfaced:
		Placement.keep_land(self, catalogue.layout)
	sky = BakedRooms.look_sky(catalogue, id)
	ceiled = BuildingIndex.sky_over(catalogue, id) != BakedRooms.OPEN
	lidded = index != null and not index.key_of(id).is_empty()
	biome_density = BakedRooms.number(catalogue, id, "biome_density")
	region = overlay.region_of(catalogue, id)
	vegetation = clampf(float(patch.get("vegetation", 1.0)), 0.0, 4.0)
	variant = TerrainPlacing.variant_of(catalogue, id, terrain, patch)
	_tint = Color(str(patch.get("ground_color", Vocab.ground_colour(terrain))))
	var colours: Array = Palette.for_room(patch)
	lamp_source = RoomLamps.source(patch)
	kit_tint = colours[0]
	kit_saturation = float(colours[1])
	masonry = BakedRooms.word(catalogue, id, "masonry")
	cave = BakedRooms.flag(catalogue, id, "cave")
	hewn = bool(patch.get("hewn", false))
	var wears: Dictionary = BakedRooms.kit(catalogue, id)
	walls_roofed = bool(wears["roofed"])
	wall_kit = str(wears["kit"])
	culture = BakedRooms.word(catalogue, id, "culture")
	read_culture = BakedRooms.word(catalogue, id, "read_culture")
	var said_of_room: Variant = patch.get("materials")
	things_culture = "orcish" if said_of_room is Dictionary and str((said_of_room as Dictionary).get("state", "")) == "defiled" \
		and culture != "trollish" else culture
	stone.append(make_material(Color(0.39, 0.42, 0.43)))
	trim = make_material(Color(0.52, 0.51, 0.46))
	road_data = KnownWays.roads(catalogue, id, DiscoveryPolicy.of(catalogue))
	paths.assign(road_data.keys())
	for direction: String in ["up", "down"]:
		if KnownExits.drawn(catalogue, id, direction): vertical_exits.append(direction)
	anchors = RoomAnchors.resolve(catalogue, overlay, id, vertical_exits)
	for direction: String in vertical_exits.duplicate():
		if not anchors.has("exit:" + direction):
			vertical_exits.erase(direction)
	RoomExits.keep_clear_of_spaces(self, catalogue)
	bridge = BakedRooms.flag(catalogue, id, "bridge")
	deck_front = BakedRooms.record(catalogue, id, "waterfront_deck")
	if terrain == "CITY" and not bridge and not indoor and not BakedRooms.flag(catalogue, id, "roofed_city") \
			and BakedRooms.flag(catalogue, id, "street_like"):
		frontage = 2 if BakedRooms.flag(catalogue, id, "many_buildings") else 1
	if not bridge:
		ground_across = catalogue.layout.ground.cell_grounds(id)
	aloft = BakedRooms.flag(catalogue, id, "aloft")
	tree_model = BakedRooms.word(catalogue, id, "tree_model") if aloft else ""
	if aloft:
		set_meta("canopy", true)
		set_meta("aloft", true)
	shell_facts = RoomFill.of(catalogue).shell_facts(catalogue, overlay, id, index)
	if has_meta(CaveRoomField.SHELL):
		CaveWebSeats.start(self, CaveRoomField.of(self), catalogue, id, overlay.room_props(catalogue, id), HungOnRock.wanted(catalogue, overlay, id))
	built_facts.record(self, catalogue, overlay, patch)
	if phases != null: phases.lap(RoomPhases.FACTS)

func tail_next() -> bool:
	return _build_step == PIECE_TAIL

func build_next_piece() -> bool:
	var catalogue: MapCatalogue = _catalogue
	var overlay: MapOverlay = _overlay
	var piece: int = _build_step
	_build_step += 1
	if piece == PIECE_GROUND:
		build_ground_piece(catalogue, overlay)
	elif piece < PIECE_TAIL:
		build_side_piece(catalogue, piece - PIECE_SIDES)
	elif piece == PIECE_TAIL:
		build_tail_piece(catalogue, overlay)
	else:
		return build_ways_piece(catalogue, overlay)
	return true

func build_ground_piece(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var patch: Dictionary = _patch
	var tint: Color = _tint
	FrameBudget.begin(&"room.ground", id)
	spiral_share = RoomAnchors.spiral(catalogue, id)
	if roof_walk != null:
		roof_walk.build(self)
	elif not spiral_share.is_empty():
		SpiralStairSteps.build(RoomGroundFrame.ground_node(self), spiral_share)
	else:
		MapTerrain.build(self, catalogue, patch, overlay)
		BedStair.build(self)
	TreeWordsJob.plan(self, catalogue, patch)
	if roof_walk == null and spiral_share.is_empty() and StoreyRead.see_through(catalogue.layout, id, catalogue.drawn):
		MapTerrain.see_through_floor(self, catalogue)
	FrameBudget.end(&"room.ground")
	if phases != null: phases.lap(RoomPhases.GROUND)
	var flet := MallornFrames.flet_of(id) if aloft else {}
	if not flet.is_empty():
		MallornFlet.build(self, flet, TreeDeck.stair_holes(self))
		FletOpenings.keep(catalogue, self, TreeDeck.stair_holes(self))
	if not aloft:
		MallornFlet.build_ground(self, catalogue)
	var across: Array = steps_of(catalogue, overlay, id, miniature, aloft)
	side_steps.assign(across[0])
	side_facts.face_spans = across[1]
	if aloft and flet.is_empty():
		RoomTrees.build_deck(self, catalogue)
		RoomTrees.build_tree(self, catalogue)
		if not tree_model.is_empty():
			RoomTrees.build_tree_model(self, catalogue, tree_model, BakedRooms.number(catalogue, id, "tree_platform"))
	TrunkOutside.build(self, catalogue)
	for side: int in range(4):
		climb_sides.append(BakedRooms.on_side(catalogue, id, "climb", side))
	if phases != null: phases.lap(RoomPhases.STEPS)

const MARKER_REACH: float = 6.5

func build_side_piece(catalogue: MapCatalogue, side: int) -> void:
	var closed: Dictionary = shell_facts.sides[side]
	if roof_walk == null and bool(closed[ShellFacts.SEGMENTED]):
		if phases != null: phases.lap(RoomPhases.SIDE_FACTS)
		FrameBudget.begin(&"room.sides", id)
		RoomSides.build_segments(self, catalogue, side, closed)
		FrameBudget.end(&"room.sides")
		if phases != null: phases.lap(RoomPhases.SIDES)
		var along_marker: Vector3 = normals[side] * RoomExits.way_reach(catalogue, id, side, MARKER_REACH) + shell_facts.toward[side]
		RoomExits.build_exit_marker(self, catalogue, Grid.SIDES[side], along_marker + Vector3.UP * DrawnGround.in_room(self, along_marker))
		if phases != null: phases.lap(RoomPhases.MARKERS)
		return
	closed = ShellFacts.whole_side(closed)
	take_side(side, closed)
	if phases != null: phases.lap(RoomPhases.SIDE_FACTS)
	FrameBudget.begin(&"room.sides", id)
	build_boundary(side, bool(closed[ShellFacts.OPENING]), bool(closed[ShellFacts.DOOR]), closed[ShellFacts.ACROSS] as Dictionary,
		bool(closed[ShellFacts.NOBODY]))
	FrameBudget.end(&"room.sides")
	if phases != null: phases.lap(RoomPhases.SIDES)
	var marker: Vector3 = normals[side] * RoomExits.way_reach(catalogue, id, side, MARKER_REACH) + shell_facts.toward[side]
	RoomExits.build_exit_marker(self, catalogue, Grid.SIDES[side], marker + Vector3.UP * DrawnGround.in_room(self, marker))
	if phases != null: phases.lap(RoomPhases.MARKERS)

func take_sides() -> void:
	for side: int in shell_facts.sides.size():
		take_side(side, ShellFacts.whole_side(shell_facts.sides[side]))

func take_side(side: int, closed: Dictionary) -> void:
	boundary_styles.append(str(closed[ShellFacts.KIND]))
	cave_sides.append(str(closed[ShellFacts.CAVE]))
	side_kits.append(str(closed[ShellFacts.KIT]))
	open_sides.append(bool(closed[ShellFacts.OPENING]))
	mouth_sides.append(bool(closed[ShellFacts.MOUTH]))
	building_sides.append(bool(closed[ShellFacts.BUILDING]))
	wide_sides.append(bool(closed[ShellFacts.WIDE]))
	if bool(closed[ShellFacts.DOOR]): doors.append(Grid.SIDES[side])
	door_entries.append(closed[ShellFacts.ENTRY] as Dictionary)
	door_faces.append(int(closed[ShellFacts.FACES]))
	doors_away.append(bool(closed[ShellFacts.AWAY]))

func build_tail_piece(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if roof_walk != null:
		return
	FrameBudget.begin(&"room.tail")
	var in_city: bool = MallornFrames.laid(id)
	if not in_city and not TypedRead.flag(_patch, "open_over_water"):
		RoomCliffs.build_corner_masses(self)
		ChasmWell.build(self, catalogue)
		RoomPlinths.build_terrace(self, catalogue, overlay)
		FrameBudget.begin(&"room.soil")
		SoilSkirt.build(self, catalogue, overlay)
		FrameBudget.end(&"room.soil")
		RoomTown.build_town(self)
	build_quay_edges(catalogue)
	WatchPlatform.build(self, catalogue)
	RockTop.build(self, catalogue)
	build_vessel_rails(catalogue)
	build_lamp()
	if not miniature:
		build_mouth_lights()
	if not in_city:
		DeckJob.plan(self, catalogue, overlay)
	FrameBudget.end(&"room.tail")
	if phases != null: phases.lap(RoomPhases.TAIL)

var houses_laid: Dictionary[String, HouseDraft] = {}
var _ways_done: int = 0
var way_started: WayBuilder.Started
var _climbs: Array[PathClimbs.Climb] = []
var _climbs_planned: bool = false

func way_drafts() -> Array[WayDraft]:
	var drafts: Array[WayDraft] = []
	if way_started != null and way_started.draft != null:
		drafts.append(way_started.draft)
	for climb: PathClimbs.Climb in _climbs:
		if climb.draft != null:
			drafts.append(climb.draft)
	return drafts

func ways_wait() -> bool:
	return way_drafts().any(func(draft: WayDraft) -> bool: return draft.waits())

func ways_out_msec() -> int:
	var longest: int = 0
	for draft: WayDraft in way_drafts():
		longest = maxi(longest, draft.out_msec())
	return longest

func build_ways_piece(catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if _ways_done < vertical_exits.size():
		var direction: String = vertical_exits[_ways_done]
		var climb := ModelTop.way_in_room(catalogue, id, direction)
		var stepped := stepped_way(catalogue, direction, climb)
		if way_started == null and stepped:
			way_started = begin_vertical_exit(direction)
			if way_started != null and way_started.draft != null:
				return true
		build_way(catalogue, direction, climb, stepped)
		way_started = null
		_ways_done += 1
		return true
	if not _climbs_planned:
		_climbs_planned = true
		if roof_walk == null or roof_walk.walked():
			build_way_fills()
			RoomWindows.build(self, catalogue)
			_climbs = PathClimbs.plan(self, catalogue)
		if not way_drafts().is_empty():
			return true
	PathClimbs.hang(self, _climbs)
	_climbs.clear()
	if phases != null: phases.lap(RoomPhases.WAYS)
	WayObject.hang_all(self, id, catalogue, overlay)
	if RoomArea.built_interior(self):
		RoomArea.of(self)
	end_build()
	return false

func stepped_way(catalogue: MapCatalogue, direction: String, climb: Vector3) -> bool:
	return not climb.is_finite() and (roof_walk == null or (roof_walk.walked() and not roof_walk.way_at(direction).is_finite())) \
		and spiral_share.is_empty() and not RoomExits.in_piece(catalogue, id, direction)

func build_way(catalogue: MapCatalogue, direction: String, climb: Vector3, stepped: bool) -> void:
	if stepped:
		if way_started != null:
			finish_vertical_exit(way_started)
		RoomExits.build_vertical_door(self, catalogue, KnownExits.entry(catalogue, id, direction), direction)
	else:
		var beside := roof_walk.way_at(direction) if roof_walk != null else Vector3.INF
		if climb.is_finite():
			beside = RoomGroundFrame.ground_node(self).transform.affine_inverse() * climb
		var arrow: Label3D = way_arrow(direction)
		arrow.position = (beside if beside.is_finite() else WayShape.point(anchors["exit:" + direction])) + Vector3.UP * 0.35
		RoomGroundFrame.ground_node(self).add_child(arrow)
	if KnownWays.shown(catalogue, id, direction, DiscoveryPolicy.of(catalogue)):
		RoomExits.build_exit_marker(self, catalogue, direction, (climb if climb.is_finite() else WayShape.point(anchors["exit:" + direction])) + Vector3.UP)
	elif anchors.has("exit:" + direction):
		RoomExits.build_way_out_label(self, catalogue, direction, (climb if climb.is_finite() else WayShape.point(anchors["exit:" + direction])) + Vector3.UP)

func reserve_piers(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not built_facts.wall_parts.is_empty() and CeilingScript.DwarvenHall.fitted(self, catalogue):
		var vault := CeilingScript.plan_for(self, catalogue, overlay)
		for side: int in built_facts.wall_parts.size():
			var piers := CeilingScript.DwarvenHall.piers(vault, side)
			if not piers.is_empty():
				built_facts.wall_parts[side] = built_facts.wall_parts[side] + piers


func end_build() -> void:
	reserve_piers(_catalogue, _overlay)
	build_shade()
	soil = {}
	room_sink = null
	_catalogue = null
	_overlay = null
	_side_records.clear()
	room_build = null
	_patch = {}
	_built = true

const LAMP_HEIGHT: float = 2.9
const LAMP_RANGE: float = 11.0
const LAMPS: Dictionary = {
	BakedRooms.ROOFED: {"energy": 1.45, "color": Color(1.0, 0.80, 0.52)},
	BakedRooms.UNDERGROUND: {"energy": 0.0, "color": Color(0.86, 0.84, 0.78)},
}

func build_quay_edges(catalogue: MapCatalogue) -> void:
	var stretch: Vector2 = catalogue.layout.dims_of(id) * catalogue.layout.ground.relief_scale(id)
	var unstretched: Basis = RectIndex.shape_back(stretch)
	var size: Vector2 = stretch * Grid.SIZE
	build_inside_landing(catalogue, unstretched, size)
	if miniature:
		return
	var timber: bool = BakedRooms.flag(catalogue, id, "wharf")
	var sides: Array[int] = BakedRooms.sides(catalogue, id, "quay_sides")
	if timber:
		var planks := RoomObjectView.new()
		planks.name = "WharfFloor"
		var first: int = sides[0] if not sides.is_empty() else -1
		if first < 0:
			var water: Array = BakedRooms.record(catalogue, id, "waterfront").get("water_sides", [])
			first = Grid.SIDES.find(str(water[0])) if not water.is_empty() else 1
		var turned: bool = first == 0 or first == 2
		ObjectBridges.build_wharf_floor(planks, Vector2(size.y, size.x) if turned else size)
		planks.basis = unstretched * Basis(Vector3.UP, PI / 2 if turned else 0.0)
		planks.position = Vector3.UP * DrawnGround.in_room(self, Vector3.ZERO)
		add_child(planks)
	for side: int in sides:
		var edge := RoomObjectView.new()
		edge.name = ("WharfEdge_" if timber else "QuayEdge_") + Grid.SIDES[side]
		edge.elven_waterfront = culture == MapRoof.ELVEN_CULTURE
		var length: float = size.y if side == 0 or side == 2 else size.x
		if timber:
			ObjectBridges.build_wharf_edge(edge, length)
		else:
			ObjectBridges.build_quay_edge(edge, length)
		edge.position = normals[side] * (Grid.SIZE / 2) + Vector3.UP * DrawnGround.in_room(self, normals[side] * (Grid.SIZE / 2 - 0.5))
		edge.basis = unstretched * Basis(Vector3.UP, atan2(normals[side].x, normals[side].z))
		add_child(edge)

func build_vessel_rails(catalogue: MapCatalogue) -> void:
	if str(deck_front.get("kind", "")) != BakedRooms.VESSEL or miniature or not MapLayout.unit_room(catalogue.layout, id):
		return
	for side: int in range(4):
		var gangway: bool = str(BakedEdges.portal_on(catalogue, id, Grid.SIDES[side]).get("icon", "")) == "ship"
		if not gangway and (not Grid.SIDES[side] in deck_front.get("water_sides", []) or not catalogue.room_table.leads(id, Grid.SIDES[side]).is_empty()):
			continue
		var rail := RoomObjectView.new()
		rail.name = "Bulwark_" + Grid.SIDES[side]
		if PropLooks.deck_look(deck_front) == "ferry_hull":
			ObjectBridges.build_bulwark(rail, ObjectBridges.FERRY_BEAM)
			rail.position = normals[side] * (ObjectBridges.FERRY_LENGTH / 2)
		else:
			ObjectBridges.build_bulwark(rail, Grid.SIZE, ObjectBridges.GANGWAY_GAP if gangway else 0.0)
			rail.position = normals[side] * (Grid.SIZE / 2)
		rail.rotation.y = atan2(normals[side].x, normals[side].z)
		add_child(rail)

func side_record(side: int) -> Dictionary:
	if _catalogue == null:
		return {}
	if not _side_records.has(side):
		var ways: BakedEdges = BakedEdges.of(_catalogue)
		var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
		_side_records[side] = edge.to_dict().merged(edge.kit_facts, true) if edge != null else {}
	return _side_records[side]

func build_inside_landing(catalogue: MapCatalogue, unstretched: Basis, size: Vector2) -> void:
	var landing: Dictionary = BakedRooms.record(catalogue, id, "inside_landing")
	if not landing.is_empty():
		var side: int = int(landing["side"])
		var inside := RoomObjectView.new()
		inside.name = "InsideLanding_" + Grid.SIDES[side]
		ObjectBridges.build_inside_landing(inside, size.y if side == 0 or side == 2 else size.x, str(landing["deck"]) == "stone")
		inside.position = normals[side] * (Grid.SIZE / 2) + Vector3.UP * DrawnGround.in_room(self, normals[side] * (Grid.SIZE / 2 - 2.0))
		inside.basis = unstretched * Basis(Vector3.UP, atan2(normals[side].x, normals[side].z))
		add_child(inside)

func build_lamp() -> void:
	if miniature:
		return
	var settings: Dictionary = RoomLamps.settings(sky, lamp_source, LAMPS.get(sky, {}), LAMP_HEIGHT, LAMP_RANGE)
	if settings.is_empty() or float(settings["energy"]) <= 0.0:
		return
	var lamp := OmniLight3D.new()
	lamp.name = "RoomLamp"
	var at: Vector3 = settings["position"]
	if lamp_source != null and sky != BakedRooms.ROOFED:
		at.y += DrawnGround.in_room(self, at)
	lamp.position = at
	lamp.light_color = settings["color"]
	lamp.light_energy = 0.0
	lamp.visible = false
	RoomLamps.mark(lamp, settings)
	lamp.add_to_group(RenderLayers.LAMP_GROUP)
	var named: String = TypedRead.text(lamp_source as Dictionary, "kind") if lamp_source is Dictionary else ""
	if SoundMarks.LAMPS.has(named):
		SoundMarks.mark(lamp, SoundMarks.LAMPS[named], id)
	MapLighting.lamp_built()
	lamp.omni_range = float(settings["range"])
	lamp.omni_attenuation = float(settings["attenuation"])
	lamp.shadow_enabled = false
	add_child(lamp)

const MOUTH_LIGHT_RANGE: float = 16.0
const MOUTH_LIGHT_ANGLE: float = 66.0
const MOUTH_LIGHT_HEIGHT: float = 3.1
const MOUTH_LIGHT_INSET: float = 1.2

func build_mouth_lights(scale_by: float = 1.0) -> void:
	if sky != BakedRooms.UNDERGROUND:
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
		light.light_energy = 0.0
		light.visible = false
		light.set_meta("energy", MapLighting.MOUTH_LIGHT_ENERGY)
		light.set_meta("daylight", true)
		light.add_to_group(RenderLayers.LAMP_GROUP)
		MapLighting.lamp_built()
		add_child(light)

static func gallery_daylight(holder: Node3D, centre: Vector2, span: Vector2, rise: float, gap: float, gallery: Dictionary) -> void:
	var side := Grid.SIDES.find(TypedRead.text(gallery, "stair_daylight"))
	if side < 0:
		return
	var edge := Grid.OFFSETS[side]
	var outward := Vector3(edge.x, 0.0, -edge.y)
	var depth := absf(outward.x) * span.x + absf(outward.z) * span.y
	var opening := rise - gap
	var middle := Vector3(centre.x, -rise + opening * 0.5, -centre.y)
	var light := SpotLight3D.new()
	light.name = "GalleryDaylight"
	light.transform = Transform3D(Basis.looking_at(-outward, Vector3.UP), middle + outward * (depth * 0.5 + opening * 0.65))
	light.spot_range = opening * 2.45
	light.spot_angle = 61.0
	light.spot_attenuation = 0.75
	light.spot_angle_attenuation = 0.85
	light.light_specular = 0.0
	light.shadow_enabled = false
	light.light_energy = 0.0
	light.visible = false
	light.set_meta("energy", MapLighting.MOUTH_LIGHT_ENERGY)
	light.set_meta("daylight", true)
	light.add_to_group(RenderLayers.LAMP_GROUP)
	MapLighting.lamp_built()
	holder.add_child(light)

const WAY_FILL_ENERGY: float = 0.8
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
		light.light_energy = 0.0
		light.visible = false
		light.set_meta("energy", WAY_FILL_ENERGY * (WAY_FILL_DOWN if direction == "down" else 1.0))
		light.set_meta("carried", true)
		light.add_to_group(RenderLayers.LAMP_GROUP)
		MapLighting.lamp_built()
		add_child(light)

const VAULT_FILL: String = "VaultFill"
const VAULT_FILL_ENERGY: float = 5.0
const VAULT_FILL_FROM: float = 1.5
const VAULT_FILL_ANGLE: float = 70.0

func build_vault_fill(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if miniature or aloft or sky == BakedRooms.OPEN or catalogue == null or overlay == null or not catalogue.room_table.has(id) \
			or has_node(VAULT_FILL):
		return
	var outline: Dictionary = CeilingScript.outline_of(catalogue, overlay, id)
	if str(outline["kind"]).is_empty() or bool(outline.get("unseen", false)) or float(outline.get("lift", 0.0)) <= 0.0:
		return
	var crown: float = (float(outline["edge"]) + float(outline["rise"])) * MapLayout.room_scale(catalogue.layout, id)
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
	light.light_energy = 0.0
	light.visible = false
	light.set_meta("energy", VAULT_FILL_ENERGY)
	var own: Dictionary = RoomLamps.settings(sky, lamp_source, LAMPS.get(sky, {}), LAMP_HEIGHT, LAMP_RANGE)
	if own.is_empty() or float(own["energy"]) <= 0.0:
		light.set_meta("carried", true)
	light.add_to_group(RenderLayers.LAMP_GROUP)
	MapLighting.lamp_built()
	add_child(light)

func mark_rock() -> void:
	if sky == BakedRooms.UNDERGROUND:
		RenderLayers.set_rock(self, true)

static func envelope_place(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> String:
	var envelope: Variant = overlay.resolve(catalogue, room).get("envelope")
	return str((envelope as Dictionary).get("place", "")) if envelope is Dictionary else ""

static func steps_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, miniature: bool, aloft: bool) -> Array:
	var layout: MapLayout = catalogue.layout
	var result: Array[Dictionary] = steps_across(catalogue, id, miniature)
	if result.is_empty():
		return [[{}, {}, {}, {}] as Array[Dictionary], []]
	for side: int in range(4):
		if not result[side].is_empty():
			var gate: Dictionary = gate_against(layout, id, side)
			if not gate.is_empty():
				result[side]["gate_hold"] = gate_hold(layout, id, side, gate)
			var blind: Array[Vector3] = []
			var openings: Array[Vector3] = step_openings(catalogue, id, side, result[side], blind)
			if not openings.is_empty():
				result[side]["openings"] = openings
			if not blind.is_empty():
				result[side]["blind"] = blind
			if bool(result[side].get("ledge", false)):
				result[side]["stairs"] = FaceDressing.stairs_at(catalogue, id, side)
	var spans: Array = RoomFaces.face_facts(catalogue, overlay, id, result, layout.in_open_space(id))
	RoomTrees.mark_tree_steps(result, catalogue, aloft)
	RoomFaces.stand_on_walls(result, catalogue, id)
	return [result, spans]

static func steps_across(catalogue: MapCatalogue, id: String, miniature: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = [{}, {}, {}, {}]
	var layout: MapLayout = catalogue.layout
	var open: bool = layout.in_open_space(id)
	if not (layout.has_elevation() or layout.has_land()) or (miniature and not open):
		return [] as Array[Dictionary]
	var own: float = layout.ground.open_lift(id) if open else layout.ground.raise_of(id)
	if (ElevationRead.on_grid(layout, id) or layout.ground.on_slope(id)) and not open:
		return [] as Array[Dictionary]
	for side: int in range(4):
		var step: Dictionary = catalogue.layout.ground.across(id, side).duplicate()
		if step.is_empty():
			if absf(own) > ElevationRead.SAME:
				result[side] = {"room": "", "rise": -own, "ground": -own, "joined": false, "face": true, "climb": false,
					"kind": str(layout.elevation_record(id).get("kind", "")), "relief": PackedFloat32Array()}
			continue
		if not bool(step["face"]) and absf(float(step["rise"])) <= ElevationRead.SAME:
			continue
		var other: String = step["room"]
		var higher: String = other if float(step.get("ground", step["rise"])) > 0.0 else id
		step["kind"] = str(catalogue.layout.elevation_record(higher).get("kind", ""))
		if bool(step["face"]):
			step["relief"] = catalogue.layout.ground.relief(other)
		result[side] = step
	return result

static func step_neighbours(catalogue: MapCatalogue, id: String, side: int, step: Dictionary) -> Array:
	var neighbours: Array = catalogue.layout.beside(id, side).duplicate()
	if not neighbours.has(step.get("room", "")):
		neighbours.append(step.get("room", ""))
	return neighbours

static func step_openings(catalogue: MapCatalogue, id: String, side: int, step: Dictionary, blind: Array[Vector3] = []) -> Array[Vector3]:
	var openings: Array[Vector3] = []
	for neighbour: Variant in step_neighbours(catalogue, id, side, step):
		openings.append_array(openings_of(catalogue, id, side, str(neighbour), blind))
	openings.append_array(own_openings(catalogue, id, side, step, blind))
	return openings

static func leads_elsewhere(layout: MapLayout, room: String, side: int, far: String) -> bool:
	return far.is_empty() or not (layout.room_table.has(far) and abuts(layout, room, side, far) and layout.beside(room, side).has(far))

static func passes_under(layout: MapLayout, room: String, side: int, far: String) -> bool:
	if not layout.room_table.has(far) or layout.frame_of(far) != layout.frame_of(room):
		return false
	var frame: StringName = layout.frame_of(room)
	for cell: Vector3i in layout.edge_cells(room, side):
		for up: int in range(MapLayout.ABOVE_STOREYS + 1):
			if layout.rooms_at(frame, cell + Vector3i(0, 0, up)).any(func(over: String) -> bool:
					return over != far and stands_above(layout, over, room) and stands_above(layout, over, far) and RectIndex.rects_overlap(layout.rect_of(over), layout.rect_of(far))):
				return true
	return false

static func stands_above(layout: MapLayout, upper: String, lower: String) -> bool:
	return layout.ground.floor_gap(upper, lower) + float(layout.storey_of(upper) - layout.storey_of(lower)) * Grid.LEVEL_HEIGHT > ElevationRead.SAME

static func gap_at_line(layout: MapLayout, room: String, side: int, far: String) -> float:
	var step: Dictionary = layout.ground.across(room, side)
	return 0.0 if bool(step.get("joined", false)) and str(step.get("room", "")) == far else layout.ground.floor_gap(far, room)

static func other_space(catalogue: MapCatalogue, room: String, far: String) -> bool:
	return catalogue.room_table.has(far) and catalogue.layout.frame_of(far) != catalogue.layout.frame_of(room) and not OutdoorWays.open_land(catalogue, far)

static func built_passage(catalogue: MapCatalogue, room: String, far: String) -> bool:
	return other_space(catalogue, room, far) and not BakedRooms.flag(catalogue, room, "cave") and not BakedRooms.flag(catalogue, far, "cave")

static func dark_behind(catalogue: MapCatalogue, room: String, side: int, far: String, high: float, flight: bool = false) -> bool:
	return other_space(catalogue, room, far) or dark_underground(catalogue, room, side, far, high, flight)

static func dark_underground(catalogue: MapCatalogue, room: String, side: int, far: String, high: float, flight: bool = false) -> bool:
	return BakedRooms.sky(catalogue, room) == BakedRooms.UNDERGROUND and not looks_out(catalogue, room, side) \
		and (flight or leads_elsewhere(catalogue.layout, room, side, far) or not catalogue.drawn(far) \
		or absf(gap_at_line(catalogue.layout, room, side, far)) >= high)

static func looks_out(catalogue: MapCatalogue, room: String, side: int) -> bool:
	return BakedRooms.sky(catalogue, room) == BakedRooms.UNDERGROUND and OutdoorWays.shows_outside(catalogue, room, Grid.SIDES[side], closed_behind)

static func closed_behind(catalogue: MapCatalogue, id: String, direction: String, far: String) -> bool:
	var side: int = Grid.SIDES.find(direction)
	if side < 0:
		return false
	if SidePieces.shell_drawn(catalogue, id, side) and not shell_ends_open(catalogue, id, side, far):
		return true
	if catalogue.drawn(far) and catalogue.layout.beside(id, side).has(far) and catalogue.layout.ground.floor_gap(far, id) >= Grid.LEVEL_HEIGHT:
		return true
	var steps: Array[Dictionary] = steps_across(catalogue, id, false)
	if not steps.is_empty() and bool(steps[side].get("face", false)):
		return false
	return not (level_step(catalogue, id, side).get("blind", []) as Array).is_empty()

static func gate_against(layout: MapLayout, id: String, side: int) -> Dictionary:
	for gate: Dictionary in layout.sized_portals():
		if MapLayout.HORIZONTAL.find(str(gate["dir"])) != (side + 2) % 4 or str(gate["room"]) == id:
			continue
		if abuts(layout, id, side, str(gate["room"])) and absf(layout.ground.floor_gap(str(gate["room"]), id)) < Grid.LEVEL_HEIGHT * 6.0:
			return gate
	return {}

static func abuts(layout: MapLayout, id: String, side: int, across: String) -> bool:
	if layout.frame_of(id) != layout.frame_of(across):
		return false
	var mine: Rect2 = layout.rect_of(id)
	var theirs: Rect2 = layout.rect_of(across)
	var on_line: bool
	match side:
		0: on_line = absf(mine.position.x - theirs.end.x) < 0.01
		2: on_line = absf(mine.end.x - theirs.position.x) < 0.01
		1: on_line = absf(mine.end.y - theirs.position.y) < 0.01
		_: on_line = absf(mine.position.y - theirs.end.y) < 0.01
	var overlaps: bool = (mine.position.y < theirs.end.y and theirs.position.y < mine.end.y) if side % 2 == 0 \
		else (mine.position.x < theirs.end.x and theirs.position.x < mine.end.x)
	return on_line and overlaps

const OPENING_SLACK: float = 0.1

static func dug_stair(catalogue: MapCatalogue, lower: String, upper: String) -> bool:
	var up: Array[String] = ["up"]
	var end: Dictionary = TypedRead.dict(WayRecords.ends(catalogue, lower, up), "up")
	var shell: TileStore = TileStore.of(catalogue)
	var passage: bool = TypedRead.text(end, "branch") == StairRun.PASSAGE
	return passage and shell != null and shell.owns(lower) and shell.owns(upper)

static func openings_of(catalogue: MapCatalogue, id: String, side: int, owner: String, blind: Array[Vector3] = [], passage: Array[Vector3] = []) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var layout: MapLayout = catalogue.layout
	var facing: int = side
	var drop: float = 0.0
	if owner != id:
		if owner.is_empty() or not abuts(layout, id, side, owner) or absf(layout.ground.floor_gap(owner, id)) >= Grid.LEVEL_HEIGHT * 6.0:
			return found
		drop = layout.ground.floor_gap(owner, id)
		if drop > OPENING_SLACK:
			return found
		facing = (side + 2) % 4
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	for pair: Variant in WayRecords.sides_of(catalogue, owner):
		var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != facing or not window.has("at") or not window.has("width"):
			continue
		var far: String = str(face.get("far", ""))
		var stair: String = TypedRead.text(face, "stands")
		var parted: bool = WayRecords.shuts(row) or leads_elsewhere(layout, owner, facing, far) or passes_under(layout, owner, facing, far)
		if not TypedRead.flag(face, "exit") or WayRecords.unseen(face) or not (parted or stair == "up") or HouseDoor.kept_from(catalogue, row, owner):
			continue
		var centre: float = opening_centre(layout, pieces, ways, id, owner, side, window)
		var high: float = float(window.get("height", 0.0))
		var opening := Vector3(centre, float(window["width"]) * 0.5, drop + high)
		found.append(opening)
		var barred: bool = WayRecords.shuts(row) or TypedRead.flag(face, "secret")
		if stair == "up" and (StairRun.seen(catalogue, owner, far) or not barred and dug_stair(catalogue, owner, far)):
			continue
		if (owner == id or drop < -ElevationRead.SAME) and dark_behind(catalogue, owner, facing, far, high, not stair.is_empty()):
			blind.append(opening)
			if built_passage(catalogue, owner, far):
				passage.append(opening)
	return found

static func own_openings(catalogue: MapCatalogue, id: String, side: int, step: Dictionary, blind: Array[Vector3] = [], passage: Array[Vector3] = []) -> Array[Vector3]:
	if float(step["rise"]) < -OPENING_SLACK:
		return [] as Array[Vector3]
	return openings_of(catalogue, id, side, id, blind, passage)

static func level_step(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	var step: Dictionary = {"rise": 0.0}
	var drawer: String = SidePieces.drawer_of(catalogue, id, side)
	if drawer == "shell":
		step["blind"] = shell_blind(catalogue, id, side)
		step["blind_back"] = shell_depth(catalogue, id, side)
		step["blind_low"] = Vector2(SHELL_MOUTH, SHELL_ROCK_TOP)
	if drawer != "bake":
		return step
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	var wall: Array = pieces.wall_layout(pieces.key_of(ways, id, side))
	if wall.is_empty():
		return step
	var blind: Array[Vector3] = []
	var passage: Array[Vector3] = []
	var openings: Array[Vector3] = own_openings(catalogue, id, side, step, blind, passage)
	var bare := func(opening: Vector3) -> bool: return not room_beside(catalogue, id, side, opening.z)
	step["openings"] = openings.filter(bare)
	step["blind"] = blind.filter(bare)
	step["passage"] = passage.filter(bare)
	step["blind_over"] = true
	step["blind_top"] = pieces.wall_top(wall, SpaceRead.floor_in_frame(catalogue.layout, id, catalogue.layout.frame_of(id)))
	return step

static func shell_ends_open(catalogue: MapCatalogue, id: String, side: int, far: String) -> bool:
	var layout: MapLayout = catalogue.layout
	return layout.frame_of(far) != layout.frame_of(id) and layout.beside(id, side).is_empty()

static func shell_depth(catalogue: MapCatalogue, id: String, side: int) -> float:
	var deepest: float = 0.0
	var rows: Dictionary = WayRecords.sides(catalogue)
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str((pair as Array)[0])), "faces"), str((pair as Array)[1]))
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) == side and not WayRecords.unseen(face):
			deepest = maxf(deepest, TypedRead.num(TypedRead.dict(face, "window"), "depth"))
	return deepest

static func shell_blind(catalogue: MapCatalogue, id: String, side: int) -> Array[Vector3]:
	var blind: Array[Vector3] = []
	if HouseDoor.kept_from(catalogue, WayRecords.side_row(catalogue, id, Grid.SIDES[side]), id):
		return blind
	var layout: MapLayout = catalogue.layout
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways)
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str((pair as Array)[0])), "faces"), str((pair as Array)[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		var far: String = str(face.get("far", ""))
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not TypedRead.flag(face, "exit") or WayRecords.unseen(face) \
				or not window.has("at") or not window.has("width") or not layout.room_table.has(far) or not shell_ends_open(catalogue, id, side, far):
			continue
		var opening := Vector3(opening_centre(layout, pieces, ways, id, id, side, window), float(window["width"]) * 0.5 + SHELL_MOUTH, float(window.get("height", 0.0)) + SHELL_MOUTH)
		if dark_underground(catalogue, id, side, far, opening.z):
			blind.append(opening)
	return blind

static func room_beside(catalogue: MapCatalogue, id: String, side: int, high: float) -> bool:
	return catalogue.layout.beside(id, side).any(func(other: String) -> bool:
		return catalogue.drawn(other) and absf(gap_at_line(catalogue.layout, id, side, other)) < high)

static func opening_centre(layout: MapLayout, pieces: SidePieces, ways: BakedEdges, id: String, across: String, side: int, window: Dictionary) -> float:
	var mine: Vector2 = layout.rect_of(id).get_center()
	var back: int = side if across == id else (side + 2) % 4
	var key: String = pieces.key_of(ways, across, back) if pieces != null else ""
	if not key.is_empty() and pieces.draws(key):
		var middle: Vector3 = pieces.way_middle(layout, key, across, back)
		return middle.x - mine.x * Grid.SIZE if side % 2 == 1 else middle.z + mine.y * Grid.SIZE
	var theirs: Vector2 = layout.rect_of(across).get_center()
	var at: Array = window["at"]
	if side % 2 == 1:
		return (theirs.x - mine.x) * Grid.SIZE + float(at[0]) * layout.rect_of(across).size.x
	return -(theirs.y - mine.y) * Grid.SIZE - float(at[1]) * layout.rect_of(across).size.y

static func gate_hold(layout: MapLayout, id: String, side: int, gate: Dictionary) -> Vector3:
	var across: String = gate["room"]
	var mine: Vector2 = layout.rect_of(id).get_center()
	var theirs: Vector2 = layout.rect_of(across).get_center()
	var along: float = -(theirs.y - mine.y) * Grid.SIZE if side % 2 == 0 else (theirs.x - mine.x) * Grid.SIZE
	var size: float = float(gate["sized"])
	return Vector3(along, size * 0.5, layout.ground.floor_gap(across, id) + size - float(gate.get("sink", 0.0)))

static func way_well_name(direction: String) -> String:
	return "Ascent" if direction == "up" else "Descent"

func begin_vertical_exit(direction: String) -> WayBuilder.Started:
	var well := Node3D.new()
	well.name = way_well_name(direction)
	var ground: Node3D = RoomGroundFrame.ground_node(self)
	var anchor: Dictionary = anchors["exit:" + direction]
	well.transform = WayShape.frame(direction, anchor)
	if roof_walk != null:
		Placement.settle(well, roof_walk.height(well.position), well.position.y)
	ground.add_child(well)
	var stairs := Node3D.new()
	stairs.name = "Pieces"
	stairs.position = -WayShape.exit_pivot(direction)
	well.add_child(stairs)
	if WayShape.drawn_room_end(anchor) or (anchor.has("ground_way") and not WayShape.arrow_only(anchor)):
		stair_frames[direction] = stairs
	if direction == "up" and BankMouth.from_room(room_build.catalogue, id):
		return null
	return WayBuilder.begin(self, well, stairs, direction, anchor)

func finish_vertical_exit(started: WayBuilder.Started) -> void:
	var direction: String = started.direction
	var stairs: Node3D = started.stairs
	var arrow: Label3D = way_arrow(direction)
	arrow.position = WayBuilder.finish(self, started)
	var head: MeshInstance3D = WayModel.head_of(self, direction)
	var mouth: Dictionary = WayModel.mouth(self, head) if head != null else {}
	if not mouth.is_empty():
		var into: Transform3D = RoomGroundFrame.ground_node(self).transform * started.well.transform * stairs.transform
		arrow.position = into.affine_inverse() * ((mouth["frame"] as Transform3D).origin + Vector3.UP * WayModel.ARROW_OVER_MOUTH)
	stairs.add_child(arrow)

func laid_out(other: String) -> bool:
	return _catalogue != null and _catalogue.layout.room_table.has(other)

static func way_arrow(direction: String) -> Label3D:
	var arrow := SteadyLabel.make("↑" if direction == "up" else "↓", Vector3.ZERO, Color(0.8, 0.78, 0.62), 18.0, 42, 0.01)
	arrow.name = RoomExits.WAY_ARROW + direction
	arrow.set_meta(&"way_arrow", true)
	return arrow

func natural_rock() -> bool:
	return built_facts.natural_ground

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
	return box.get_center().y < DrawnGround.in_room(self, box.get_center()) - 0.15

const TREE_CROWN: float = 4.4

func face_material(leaves: bool = false, cliff: bool = false) -> ShaderMaterial:
	if leaves:
		return Palette.shade(null, kit_tint * PlantColours.calmed(FACE_LEAVES), kit_saturation, 0.0, Palette.DETAIL_NONE)
	if built_facts.shell_face != null:
		return built_facts.shell_face
	return LandRock.material(self, NatureKit.ROCK_TONES["cliff" if cliff else "neutral"], cliff)

static func pick_varied(rng: RandomNumberGenerator, pool: Array[String], last: String) -> String:
	var index: int = rng.randi() % pool.size()
	if pool[index] == last and pool.size() > 1:
		index = (index + 1 + rng.randi() % (pool.size() - 1)) % pool.size()
	return pool[index]

func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	let_followers_go()
	if edge_layer != null and is_instance_valid(edge_layer):
		edge_layer.release(self)

func floor_drawn() -> bool:
	if roof_walk != null:
		return roof_walk.walked() and is_visible_in_tree()
	if ground == null or not is_instance_valid(ground):
		return false
	var surface := ground.get_node_or_null(RoomAttach.GROUND_NODE) as Node3D
	return surface != null and surface.is_visible_in_tree()

func cell() -> Vector3i:
	if ground_facts.has_cell():
		return ground_facts.cell()
	if _catalogue != null and _catalogue.layout != null and _catalogue.room_table.has(id):
		return _catalogue.layout.cell_of(id)
	return Vector3i.ZERO

func face_input(frame: Transform3D) -> FaceInput:
	var made := FaceInput.new()
	made.id = id
	made.catalogue = _catalogue
	made.normals = normals
	made.side_steps = side_steps
	made.ground_facts = ground_facts
	made.field = CaveRoomField.of(self)
	made.floor_mesh = DrawnGround.floor_mesh_of(self)
	made.segment = frame
	made.piece = _piece
	return made

func piece_cell() -> Vector3i:
	return _piece.get("cell", cell())

func keyed_by_cell() -> bool:
	return not _piece.is_empty() or ground_facts.has_cell()

func edge_key(side: int) -> String:
	if not keyed_by_cell():
		return id + ":" + str(side)
	return cell_edge_key(piece_cell(), side)

static func cell_edge_key(cell: Vector3i, side: int) -> String:
	match side:
		0:
			return "v:%d:%d:%d" % [cell.x, cell.y, cell.z]
		2:
			return "v:%d:%d:%d" % [cell.x + 1, cell.y, cell.z]
		1:
			return "h:%d:%d:%d" % [cell.x, cell.y + 1, cell.z]
	return "h:%d:%d:%d" % [cell.x, cell.y, cell.z]

const SHADES: Array[Color] = Palette.WALL_SHADES

func shaded_material(mesh: Mesh, shade: int, tone: Color = Color.WHITE, country: bool = false) -> ShaderMaterial:
	var scanned: ShaderMaterial = HouseScans.piece_material(mesh)
	if scanned != null:
		return scanned
	var step: int = SHADES.find(Color.WHITE) if WallKits.even(CaveKit.kit_of(mesh)) else clampi(shade, 0, SHADES.size() - 1)
	if not _shaded.has(mesh):
		_shaded[mesh] = {}
	var known: Dictionary = _shaded[mesh]
	var own: bool = WallKits.own_colour(CaveKit.kit_of(mesh))
	var room_tint: Color = WallKits.tint_of(CaveKit.kit_of(mesh)) if own else (Palette.COUNTRY if country else kit_tint)
	var room_saturation: float = 1.0 if own else (Palette.SATURATION if country else kit_saturation)
	var key := Vector4i(room_tint.to_rgba32(), roundi(room_saturation * 1000.0), step, hash(tone) & 0x7fffffff)
	if not known.has(key):
		if not WallKits.stone_of(CaveKit.kit_of(mesh)).is_empty():
			known[key] = in_stone(mesh, 0, room_tint * SHADES[step] * tone, room_saturation)
			return known[key]
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		for surface: int in range(mesh.get_surface_count()):
			var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
			if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
				source = candidate
				break
		known[key] = Palette.shade(source, room_tint * SHADES[step] * tone, room_saturation)
	return known[key]

const OWN_COLOUR := WallKits.OWN_COLOUR

static var _shaded: Dictionary[Mesh, Dictionary] = {}

func kit_material(mesh: Mesh) -> ShaderMaterial:
	return kit_surface_material(mesh, 0)

func kit_surface_material(mesh: Mesh, surface: int) -> ShaderMaterial:
	return RoomTone.kit_surface(mesh, surface, kit_tint, kit_saturation, region)

func wall_rock(family: String) -> Color:
	var wall: Mesh = CaveKit.mesh("wall", family, wall_kit)
	if wall == null:
		return Color(kit_tint.r * FACE_ROCK.r, kit_tint.g * FACE_ROCK.g, kit_tint.b * FACE_ROCK.b)
	var own: bool = WallKits.own_colour(CaveKit.kit_of(wall))
	return Palette.drawn(Palette.mean_colour(wall), WallKits.tint_of(CaveKit.kit_of(wall)) if own else kit_tint, 1.0 if own else kit_saturation)

func wall_rock_material(mesh: Mesh, surface: int, family: String) -> ShaderMaterial:
	var stone: String = WallKits.stone_of(CaveKit.kit_of(CaveKit.mesh("wall", family, wall_kit)))
	if not stone.is_empty():
		return RockSkin.shared(wall_rock(family), stone)
	return Palette.as_colour(mesh, surface, wall_rock(family))

static func in_stone(mesh: Mesh, surface: int, tint: Color, saturation: float) -> ShaderMaterial:
	return RockSkin.shared(Palette.drawn(Palette.mean_colour(mesh, surface), tint, saturation), WallKits.stone_of(CaveKit.kit_of(mesh)))

func in_rock() -> bool:
	return terrain in ["TUNNEL", "CAVERN"] or sky == BakedRooms.UNDERGROUND

func build_boundary(side: int, opening: bool, door: bool, across: Dictionary, nobody: bool) -> void:
	var shell := Node3D.new()
	add_child(shell)
	wall_shells.append(shell)
	var surface := Node3D.new()
	shell.add_child(surface)
	wall_groups.append(surface)
	surface.set_meta("plane_center", normals[side] * Grid.SIZE / 2)
	if roof_walk == null and not MallornFrames.laid(id):
		RoomSides.build_side(self, side, opening, door, shell, surface, across, nobody)

var soil: Dictionary = {}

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
		elif room_id in catalogue.known_outgoing(key, back):
			opens.append(key)
	var way: float = NAN
	if present:
		way = float((facts if not facts.is_empty() else KnownWays.side_facts(catalogue, room_id, DiscoveryPolicy.of(catalogue))[side])["along"])
	var pieces: Array[Dictionary] = plan_side(RoomSpots.side_span(layout.rect_of(room_id), side), others, opens, way, MapLayout.room_scale(layout, room_id))
	if catalogue.field(room_id, "terrain", "") == "CITY":
		return SideGaps.mark(pieces, SideGaps.runs(layout, room_id, side, catalogue.drawn))
	return pieces

static func plan_side(span: Vector2, others: Array, opens: Array[String], way: float, scale: float) -> Array[Dictionary]:
	var segments: Array[Dictionary] = RoomSpots.side_runs(span, others)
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
			if middle >= from - RoomSpots.ALONG_EPSILON and middle <= to + RoomSpots.ALONG_EPSILON:
				centre = middle
				break
		var holds_way: bool = not way_taken and way >= from - RoomSpots.ALONG_EPSILON and way <= to + RoomSpots.ALONG_EPSILON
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

static func split_run(pieces: Array[Dictionary], from: float, to: float, rooms: Array[String], scale: float,
		closed: bool) -> void:
	if to - from <= RoomSpots.ALONG_EPSILON:
		return
	var count: int = maxi(1, ceili((to - from) / maxf(scale, 0.01) - RoomSpots.ALONG_EPSILON))
	var step: float = (to - from) / count
	for k: int in range(count):
		pieces.append({"from": from + step * k, "to": from + step * (k + 1) if k < count - 1 else to, "rooms": rooms,
			"way": false, "open": false, "closed": closed})

const DOOR_POST: float = 1.25
const DOOR_POST_WIDTH: float = 0.32

const SLAB_GAP: float = 1.2
const SLAB_LINTEL: float = 2.4
const SLAB_WALL_HEIGHT: float = 3.2
const SLAB_THICKNESS: float = 0.2
const CLOTH_KIT_TOP: float = 3.3
const CLOTH_SWING: float = 1.1
const CLOTH_OFF: float = 0.03

const SCRAMBLE_REACH: float = 3.3

const MARKER_PIXELS: float = 15.0

var open_over: bool = false

var overhead: bool = false

var doors_away: Array[bool] = []

var kept_clear: Array[Rect2] = []

const CEILING_HEIGHT: float = 3.3
const SHADE: String = "Shade"
const SUNLESS: String = "NO_SUNDEATH"

static func takes_shade(sundeath: String, roof: String) -> bool:
	return sundeath == SUNLESS or roof == BakedRooms.WHOLE

func build_shade() -> void:
	if not ceiled or sky != BakedRooms.ROOFED or open_over or has_node(SHADE):
		return
	if not takes_shade(str(_catalogue.field(id, "sundeath", "")), "" if BuildingIndex.roofless(_catalogue, id) else BakedRooms.roof_state(_catalogue, id)):
		return
	var sheet := MeshInstance3D.new()
	sheet.name = SHADE
	sheet.mesh = MaterialLibrary.shapes().plane(Vector2(Grid.SIZE, Grid.SIZE))
	sheet.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.CULL_OFF)
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	DrawReach.shadow_only(sheet)
	sheet.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, CeilingScript.standard_edge() * wall_scale, 0.0))
	var walls := WholeHouse.shade_over(_catalogue, id)
	if walls.size != Vector3.ZERO:
		sheet.scale = Vector3(walls.size.x / Grid.SIZE, 1.0, walls.size.z / Grid.SIZE)
		sheet.position = walls.get_center()
	add_child(sheet)

func show_shade(on: bool) -> void:
	var sheet := get_node_or_null(SHADE) as MeshInstance3D
	if sheet != null:
		sheet.visible = on

func set_ceiling(on: bool) -> void:
	if not ceiled or CaveRoomField.takes_ceiling(self):
		return
	if on and model_walled.is_valid() and bool(model_walled.call(id)): on = false
	if on and overhead:
		if ceiling != null:
			ceiling.visible = false
		return
	if ceiling == null:
		if not on: return
		var holder: Node = get_parent()
		var map: MapCatalogue = holder.get("catalogue") as MapCatalogue if holder != null else null
		if open_over or map != null and BuildingIndex.roofless(map, id): return
		const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
		var visuals: MapOverlay = holder.get("overlay") as MapOverlay if holder != null else null
		ceiling = RoomCeiling.build(self, map, visuals)
		if sky == BakedRooms.UNDERGROUND:
			RenderLayers.set_rock(ceiling, true)
		add_child(ceiling)
	ceiling.visible = on
