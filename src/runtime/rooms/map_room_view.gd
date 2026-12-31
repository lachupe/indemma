class_name MapRoomView
extends Chamber
const LapSpy_map_room_view = preload("res://tools/lap_spy.gd")

signal floor_changed

const SIZE: float = Grid.SIZE

var id: String = ""
var play_zone: Dictionary = {}
var people_floor: Dictionary = {}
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
	LapSpy_map_room_view.lap("map_room_view:179")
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
	LapSpy_map_room_view.lap("map_room_view:192")
	return catalogue.layout.ground.land_spans(id)

func _init() -> void:
	LapSpy_map_room_view.lap("map_room_view:195")
	ground_facts.catalogue_read = catalogue_of

func catalogue_of() -> MapCatalogue:
	LapSpy_map_room_view.lap("map_room_view:198")
	if _built:
		LapSpy_map_room_view.lap("map_room_view:199")
		push_error(BUILT_CATALOGUE_READ + " for room " + id)
	LapSpy_map_room_view.lap("map_room_view:200")
	return _catalogue

func stair_kit() -> String:
	LapSpy_map_room_view.lap("map_room_view:203")
	return KitStair.kit_for(wall_kit, culture)

func build_map_room(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String,
		index: BuildingIndex = null) -> void:
	LapSpy_map_room_view.lap("map_room_view:207")
	begin_build(catalogue, overlay, room_id, index)
	LapSpy_map_room_view.lap("map_room_view:208")
	while build_next_piece():
		LapSpy_map_room_view.lap("map_room_view:209")
		pass

func build_front(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, index: BuildingIndex, ways: PackedStringArray) -> void:
	LapSpy_map_room_view.lap("map_room_view:212")
	begin_build(catalogue, overlay, room_id, index)
	LapSpy_map_room_view.lap("map_room_view:213")
	take_sides()
	LapSpy_map_room_view.lap("map_room_view:214")
	WayObject.hang_listed(self, id, catalogue, ways)
	LapSpy_map_room_view.lap("map_room_view:215")
	end_build()

const PIECE_GROUND: int = 0
const PIECE_SIDES: int = 1
const PIECE_TAIL: int = 5
const PIECE_WAYS: int = 6

func begin_build(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String, index: BuildingIndex = null) -> void:
	LapSpy_map_room_view.lap("map_room_view:223")
	id = room_id
	LapSpy_map_room_view.lap("map_room_view:224")
	_built = false
	LapSpy_map_room_view.lap("map_room_view:225")
	built_facts = BuiltFacts.new()
	LapSpy_map_room_view.lap("map_room_view:226")
	ground_facts.catalogue_read = catalogue_of
	LapSpy_map_room_view.lap("map_room_view:227")
	_build_step = PIECE_GROUND
	LapSpy_map_room_view.lap("map_room_view:228")
	name = "MapRoom_" + id
	LapSpy_map_room_view.lap("map_room_view:229")
	_catalogue = catalogue
	LapSpy_map_room_view.lap("map_room_view:230")
	play_zone = PlayZone.of(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:231")
	people_floor = PeopleFloor.of(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:232")
	roof_walk = RoofWalk.of(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:233")
	_side_records.clear()
	LapSpy_map_room_view.lap("map_room_view:234")
	side_standing = SidePieces.standing_in(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:235")
	room_build = RoomBuild.begin(self, catalogue, overlay)
	LapSpy_map_room_view.lap("map_room_view:236")
	open_over = catalogue != null and catalogue.room_table.has(id) and StoreyRead.open_above(catalogue.layout, id)
	LapSpy_map_room_view.lap("map_room_view:237")
	wall_scale = MapLayout.room_scale(catalogue.layout, id) if catalogue != null and catalogue.room_table.has(id) else 1.0
	LapSpy_map_room_view.lap("map_room_view:238")
	_overlay = overlay
	LapSpy_map_room_view.lap("map_room_view:239")
	RoomGroundFrame.make_ground(self, catalogue.layout.ground.relief_scale(id))
	LapSpy_map_room_view.lap("map_room_view:240")
	shape_back = RectIndex.shape_back_of(catalogue.layout, id) if catalogue != null and catalogue.room_table.has(id) else Basis.IDENTITY
	LapSpy_map_room_view.lap("map_room_view:241")
	_patch = overlay.resolve(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:242")
	var patch: Dictionary = _patch
	LapSpy_map_room_view.lap("map_room_view:243")
	terrain = BakedRooms.word(catalogue, id, "floor_terrain")
	LapSpy_map_room_view.lap("map_room_view:244")
	indoor = BakedRooms.indoor(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:245")
	surfaced = catalogue.layout.ground.surfaced(id)
	LapSpy_map_room_view.lap("map_room_view:246")
	if surfaced:
		LapSpy_map_room_view.lap("map_room_view:247")
		Placement.keep_land(self, catalogue.layout)
	LapSpy_map_room_view.lap("map_room_view:248")
	sky = BakedRooms.look_sky(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:249")
	ceiled = BuildingIndex.sky_over(catalogue, id) != BakedRooms.OPEN
	LapSpy_map_room_view.lap("map_room_view:250")
	lidded = index != null and not index.key_of(id).is_empty()
	LapSpy_map_room_view.lap("map_room_view:251")
	biome_density = BakedRooms.number(catalogue, id, "biome_density")
	LapSpy_map_room_view.lap("map_room_view:252")
	region = overlay.region_of(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:253")
	vegetation = clampf(float(patch.get("vegetation", 1.0)), 0.0, 4.0)
	LapSpy_map_room_view.lap("map_room_view:254")
	variant = TerrainPlacing.variant_of(catalogue, id, terrain, patch)
	LapSpy_map_room_view.lap("map_room_view:255")
	_tint = Color(str(patch.get("ground_color", Vocab.ground_colour(terrain))))
	LapSpy_map_room_view.lap("map_room_view:256")
	var colours: Array = Palette.for_room(patch)
	LapSpy_map_room_view.lap("map_room_view:257")
	lamp_source = RoomLamps.source(patch)
	LapSpy_map_room_view.lap("map_room_view:258")
	kit_tint = colours[0]
	LapSpy_map_room_view.lap("map_room_view:259")
	kit_saturation = float(colours[1])
	LapSpy_map_room_view.lap("map_room_view:260")
	masonry = BakedRooms.word(catalogue, id, "masonry")
	LapSpy_map_room_view.lap("map_room_view:261")
	cave = BakedRooms.flag(catalogue, id, "cave")
	LapSpy_map_room_view.lap("map_room_view:262")
	hewn = bool(patch.get("hewn", false))
	LapSpy_map_room_view.lap("map_room_view:263")
	var wears: Dictionary = BakedRooms.kit(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:264")
	walls_roofed = bool(wears["roofed"])
	LapSpy_map_room_view.lap("map_room_view:265")
	wall_kit = str(wears["kit"])
	LapSpy_map_room_view.lap("map_room_view:266")
	culture = BakedRooms.word(catalogue, id, "culture")
	LapSpy_map_room_view.lap("map_room_view:267")
	read_culture = BakedRooms.word(catalogue, id, "read_culture")
	LapSpy_map_room_view.lap("map_room_view:268")
	var said_of_room: Variant = patch.get("materials")
	LapSpy_map_room_view.lap("map_room_view:269")
	things_culture = "orcish" if said_of_room is Dictionary and str((said_of_room as Dictionary).get("state", "")) == "defiled" \
		and culture != "trollish" else culture
	LapSpy_map_room_view.lap("map_room_view:271")
	stone.append(make_material(Color(0.39, 0.42, 0.43)))
	LapSpy_map_room_view.lap("map_room_view:272")
	trim = make_material(Color(0.52, 0.51, 0.46))
	LapSpy_map_room_view.lap("map_room_view:273")
	road_data = KnownWays.roads(catalogue, id, DiscoveryPolicy.of(catalogue))
	LapSpy_map_room_view.lap("map_room_view:274")
	paths.assign(road_data.keys())
	LapSpy_map_room_view.lap("map_room_view:275")
	for direction: String in ["up", "down"]:
		LapSpy_map_room_view.lap("map_room_view:276")
		if KnownExits.drawn(catalogue, id, direction): vertical_exits.append(direction)
	LapSpy_map_room_view.lap("map_room_view:277")
	anchors = RoomAnchors.resolve(catalogue, overlay, id, vertical_exits)
	LapSpy_map_room_view.lap("map_room_view:278")
	for direction: String in vertical_exits.duplicate():
		LapSpy_map_room_view.lap("map_room_view:279")
		if not anchors.has("exit:" + direction):
			LapSpy_map_room_view.lap("map_room_view:280")
			vertical_exits.erase(direction)
	LapSpy_map_room_view.lap("map_room_view:281")
	RoomExits.keep_clear_of_spaces(self, catalogue)
	LapSpy_map_room_view.lap("map_room_view:282")
	bridge = BakedRooms.flag(catalogue, id, "bridge")
	LapSpy_map_room_view.lap("map_room_view:283")
	deck_front = BakedRooms.record(catalogue, id, "waterfront_deck")
	LapSpy_map_room_view.lap("map_room_view:284")
	if terrain == "CITY" and not bridge and not indoor and not BakedRooms.flag(catalogue, id, "roofed_city") \
			and BakedRooms.flag(catalogue, id, "street_like"):
		LapSpy_map_room_view.lap("map_room_view:286")
		frontage = 2 if BakedRooms.flag(catalogue, id, "many_buildings") else 1
	LapSpy_map_room_view.lap("map_room_view:287")
	if not bridge:
		LapSpy_map_room_view.lap("map_room_view:288")
		ground_across = catalogue.layout.ground.cell_grounds(id)
	LapSpy_map_room_view.lap("map_room_view:289")
	aloft = BakedRooms.flag(catalogue, id, "aloft")
	LapSpy_map_room_view.lap("map_room_view:290")
	tree_model = BakedRooms.word(catalogue, id, "tree_model") if aloft else ""
	LapSpy_map_room_view.lap("map_room_view:291")
	if aloft:
		LapSpy_map_room_view.lap("map_room_view:292")
		set_meta("canopy", true)
		LapSpy_map_room_view.lap("map_room_view:293")
		set_meta("aloft", true)
	LapSpy_map_room_view.lap("map_room_view:294")
	shell_facts = RoomFill.of(catalogue).shell_facts(catalogue, overlay, id, index)
	LapSpy_map_room_view.lap("map_room_view:295")
	if has_meta(CaveRoomField.SHELL):
		LapSpy_map_room_view.lap("map_room_view:296")
		CaveWebSeats.start(self, CaveRoomField.of(self), catalogue, id, overlay.room_props(catalogue, id), HungOnRock.wanted(catalogue, overlay, id))
	LapSpy_map_room_view.lap("map_room_view:297")
	built_facts.record(self, catalogue, overlay, patch)
	LapSpy_map_room_view.lap("map_room_view:298")
	if phases != null: phases.lap(RoomPhases.FACTS)

func build_next_piece() -> bool:
	LapSpy_map_room_view.lap("map_room_view:301")
	var catalogue: MapCatalogue = _catalogue
	LapSpy_map_room_view.lap("map_room_view:302")
	var overlay: MapOverlay = _overlay
	LapSpy_map_room_view.lap("map_room_view:303")
	var piece: int = _build_step
	LapSpy_map_room_view.lap("map_room_view:304")
	_build_step += 1
	LapSpy_map_room_view.lap("map_room_view:305")
	if piece == PIECE_GROUND:
		LapSpy_map_room_view.lap("map_room_view:306")
		build_ground_piece(catalogue, overlay)
	elif piece < PIECE_TAIL:
		LapSpy_map_room_view.lap("map_room_view:308")
		build_side_piece(catalogue, piece - PIECE_SIDES)
	elif piece == PIECE_TAIL:
		LapSpy_map_room_view.lap("map_room_view:310")
		build_tail_piece(catalogue, overlay)
	else:
		LapSpy_map_room_view.lap("map_room_view:312")
		build_ways_piece(catalogue, overlay)
		LapSpy_map_room_view.lap("map_room_view:313")
		return false
	LapSpy_map_room_view.lap("map_room_view:314")
	return true

func build_ground_piece(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_map_room_view.lap("map_room_view:317")
	var patch: Dictionary = _patch
	LapSpy_map_room_view.lap("map_room_view:318")
	var tint: Color = _tint
	LapSpy_map_room_view.lap("map_room_view:319")
	FrameBudget.begin(&"room.ground", id)
	LapSpy_map_room_view.lap("map_room_view:320")
	spiral_share = RoomAnchors.spiral(catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:321")
	if roof_walk != null:
		LapSpy_map_room_view.lap("map_room_view:322")
		roof_walk.build(self)
	elif not spiral_share.is_empty():
		LapSpy_map_room_view.lap("map_room_view:324")
		SpiralStairSteps.build(RoomGroundFrame.ground_node(self), spiral_share)
	else:
		LapSpy_map_room_view.lap("map_room_view:326")
		MapTerrain.build(self, catalogue, patch, overlay)
		LapSpy_map_room_view.lap("map_room_view:327")
		BedStair.build(self)
	LapSpy_map_room_view.lap("map_room_view:328")
	TreeWordsJob.plan(self, catalogue, patch)
	LapSpy_map_room_view.lap("map_room_view:329")
	if roof_walk == null and spiral_share.is_empty() and StoreyRead.see_through(catalogue.layout, id, catalogue.drawn):
		LapSpy_map_room_view.lap("map_room_view:330")
		MapTerrain.see_through_floor(self, catalogue)
	LapSpy_map_room_view.lap("map_room_view:331")
	FrameBudget.end(&"room.ground")
	LapSpy_map_room_view.lap("map_room_view:332")
	if phases != null: phases.lap(RoomPhases.GROUND)
	LapSpy_map_room_view.lap("map_room_view:333")
	var flet := MallornFrames.flet_of(id) if aloft else {}
	LapSpy_map_room_view.lap("map_room_view:334")
	if not flet.is_empty():
		LapSpy_map_room_view.lap("map_room_view:335")
		MallornFlet.build(self, flet, TreeDeck.stair_holes(self))
	LapSpy_map_room_view.lap("map_room_view:336")
	if not aloft:
		LapSpy_map_room_view.lap("map_room_view:337")
		MallornFlet.build_ground(self, catalogue)
	LapSpy_map_room_view.lap("map_room_view:338")
	var across: Array = steps_of(catalogue, overlay, id, miniature, aloft)
	LapSpy_map_room_view.lap("map_room_view:339")
	side_steps.assign(across[0])
	LapSpy_map_room_view.lap("map_room_view:340")
	side_facts.face_spans = across[1]
	LapSpy_map_room_view.lap("map_room_view:341")
	if aloft and flet.is_empty():
		LapSpy_map_room_view.lap("map_room_view:342")
		RoomTrees.build_deck(self, catalogue)
		LapSpy_map_room_view.lap("map_room_view:343")
		RoomTrees.build_tree(self, catalogue)
		LapSpy_map_room_view.lap("map_room_view:344")
		if not tree_model.is_empty():
			LapSpy_map_room_view.lap("map_room_view:345")
			RoomTrees.build_tree_model(self, catalogue, tree_model, BakedRooms.number(catalogue, id, "tree_platform"))
	LapSpy_map_room_view.lap("map_room_view:346")
	TrunkOutside.build(self, catalogue)
	LapSpy_map_room_view.lap("map_room_view:347")
	for side: int in range(4):
		LapSpy_map_room_view.lap("map_room_view:348")
		climb_sides.append(BakedRooms.on_side(catalogue, id, "climb", side))
	LapSpy_map_room_view.lap("map_room_view:349")
	if phases != null: phases.lap(RoomPhases.STEPS)

const MARKER_REACH: float = 6.5

func build_side_piece(catalogue: MapCatalogue, side: int) -> void:
	LapSpy_map_room_view.lap("map_room_view:354")
	var closed: Dictionary = shell_facts.sides[side]
	LapSpy_map_room_view.lap("map_room_view:355")
	if roof_walk == null and bool(closed[ShellFacts.SEGMENTED]):
		LapSpy_map_room_view.lap("map_room_view:356")
		if phases != null: phases.lap(RoomPhases.SIDE_FACTS)
		LapSpy_map_room_view.lap("map_room_view:357")
		FrameBudget.begin(&"room.sides", id)
		LapSpy_map_room_view.lap("map_room_view:358")
		RoomSides.build_segments(self, catalogue, side, closed)
		LapSpy_map_room_view.lap("map_room_view:359")
		FrameBudget.end(&"room.sides")
		LapSpy_map_room_view.lap("map_room_view:360")
		if phases != null: phases.lap(RoomPhases.SIDES)
		LapSpy_map_room_view.lap("map_room_view:361")
		var along_marker: Vector3 = normals[side] * RoomExits.way_reach(catalogue, id, side, MARKER_REACH) + shell_facts.toward[side]
		LapSpy_map_room_view.lap("map_room_view:362")
		RoomExits.build_exit_marker(self, catalogue, Grid.SIDES[side], along_marker + Vector3.UP * DrawnGround.in_room(self, along_marker))
		LapSpy_map_room_view.lap("map_room_view:363")
		if phases != null: phases.lap(RoomPhases.MARKERS)
		LapSpy_map_room_view.lap("map_room_view:364")
		return
	LapSpy_map_room_view.lap("map_room_view:365")
	take_side(side, closed)
	LapSpy_map_room_view.lap("map_room_view:366")
	if phases != null: phases.lap(RoomPhases.SIDE_FACTS)
	LapSpy_map_room_view.lap("map_room_view:367")
	FrameBudget.begin(&"room.sides", id)
	LapSpy_map_room_view.lap("map_room_view:368")
	build_boundary(side, bool(closed[ShellFacts.OPENING]), bool(closed[ShellFacts.DOOR]), closed[ShellFacts.ACROSS] as Dictionary,
		bool(closed[ShellFacts.NOBODY]))
	LapSpy_map_room_view.lap("map_room_view:370")
	FrameBudget.end(&"room.sides")
	LapSpy_map_room_view.lap("map_room_view:371")
	if phases != null: phases.lap(RoomPhases.SIDES)
	LapSpy_map_room_view.lap("map_room_view:372")
	var marker: Vector3 = normals[side] * RoomExits.way_reach(catalogue, id, side, MARKER_REACH) + shell_facts.toward[side]
	LapSpy_map_room_view.lap("map_room_view:373")
	RoomExits.build_exit_marker(self, catalogue, Grid.SIDES[side], marker + Vector3.UP * DrawnGround.in_room(self, marker))
	LapSpy_map_room_view.lap("map_room_view:374")
	if phases != null: phases.lap(RoomPhases.MARKERS)

func take_sides() -> void:
	LapSpy_map_room_view.lap("map_room_view:377")
	for side: int in shell_facts.sides.size():
		LapSpy_map_room_view.lap("map_room_view:378")
		take_side(side, ShellFacts.whole_side(shell_facts.sides[side]))

func take_side(side: int, closed: Dictionary) -> void:
	LapSpy_map_room_view.lap("map_room_view:381")
	boundary_styles.append(str(closed[ShellFacts.KIND]))
	LapSpy_map_room_view.lap("map_room_view:382")
	cave_sides.append(str(closed[ShellFacts.CAVE]))
	LapSpy_map_room_view.lap("map_room_view:383")
	side_kits.append(str(closed[ShellFacts.KIT]))
	LapSpy_map_room_view.lap("map_room_view:384")
	open_sides.append(bool(closed[ShellFacts.OPENING]))
	LapSpy_map_room_view.lap("map_room_view:385")
	mouth_sides.append(bool(closed[ShellFacts.MOUTH]))
	LapSpy_map_room_view.lap("map_room_view:386")
	building_sides.append(bool(closed[ShellFacts.BUILDING]))
	LapSpy_map_room_view.lap("map_room_view:387")
	wide_sides.append(bool(closed[ShellFacts.WIDE]))
	LapSpy_map_room_view.lap("map_room_view:388")
	if bool(closed[ShellFacts.DOOR]): doors.append(Grid.SIDES[side])
	LapSpy_map_room_view.lap("map_room_view:389")
	door_entries.append(closed[ShellFacts.ENTRY] as Dictionary)
	LapSpy_map_room_view.lap("map_room_view:390")
	door_faces.append(int(closed[ShellFacts.FACES]))
	LapSpy_map_room_view.lap("map_room_view:391")
	doors_away.append(bool(closed[ShellFacts.AWAY]))

func build_tail_piece(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_map_room_view.lap("map_room_view:394")
	if roof_walk != null:
		LapSpy_map_room_view.lap("map_room_view:395")
		return
	LapSpy_map_room_view.lap("map_room_view:396")
	FrameBudget.begin(&"room.tail")
	LapSpy_map_room_view.lap("map_room_view:397")
	var in_city: bool = MallornFrames.laid(id)
	LapSpy_map_room_view.lap("map_room_view:398")
	if not in_city and not TypedRead.flag(_patch, "open_over_water"):
		LapSpy_map_room_view.lap("map_room_view:399")
		RoomCliffs.build_corner_masses(self)
		LapSpy_map_room_view.lap("map_room_view:400")
		ChasmWell.build(self, catalogue)
		LapSpy_map_room_view.lap("map_room_view:401")
		RoomPlinths.build_terrace(self, catalogue, overlay)
		LapSpy_map_room_view.lap("map_room_view:402")
		FrameBudget.begin(&"room.soil")
		LapSpy_map_room_view.lap("map_room_view:403")
		SoilSkirt.build(self, catalogue, overlay)
		LapSpy_map_room_view.lap("map_room_view:404")
		FrameBudget.end(&"room.soil")
		LapSpy_map_room_view.lap("map_room_view:405")
		RoomTown.build_town(self)
	LapSpy_map_room_view.lap("map_room_view:406")
	build_quay_edges(catalogue)
	LapSpy_map_room_view.lap("map_room_view:407")
	WatchPlatform.build(self, catalogue)
	LapSpy_map_room_view.lap("map_room_view:408")
	build_vessel_rails(catalogue)
	LapSpy_map_room_view.lap("map_room_view:409")
	build_lamp()
	LapSpy_map_room_view.lap("map_room_view:410")
	if not miniature:
		LapSpy_map_room_view.lap("map_room_view:411")
		build_mouth_lights()
	LapSpy_map_room_view.lap("map_room_view:412")
	if not in_city:
		LapSpy_map_room_view.lap("map_room_view:413")
		DeckJob.plan(self, catalogue, overlay)
	LapSpy_map_room_view.lap("map_room_view:414")
	FrameBudget.end(&"room.tail")
	LapSpy_map_room_view.lap("map_room_view:415")
	if phases != null: phases.lap(RoomPhases.TAIL)

func build_ways_piece(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_map_room_view.lap("map_room_view:418")
	for direction: String in vertical_exits:
		LapSpy_map_room_view.lap("map_room_view:419")
		var beside := roof_walk.way_at(direction) if roof_walk != null else Vector3.INF
		LapSpy_map_room_view.lap("map_room_view:420")
		var climb := ModelTop.way_in_room(catalogue, id, direction)
		LapSpy_map_room_view.lap("map_room_view:421")
		if climb.is_finite():
			LapSpy_map_room_view.lap("map_room_view:422")
			beside = RoomGroundFrame.ground_node(self).transform.affine_inverse() * climb
		LapSpy_map_room_view.lap("map_room_view:423")
		var stepped := not climb.is_finite() and (roof_walk == null or (roof_walk.walked() and not beside.is_finite()))
		LapSpy_map_room_view.lap("map_room_view:424")
		if stepped and spiral_share.is_empty() and not RoomExits.in_piece(catalogue, id, direction):
			LapSpy_map_room_view.lap("map_room_view:425")
			var entry: Dictionary = KnownExits.entry(catalogue, id, direction)
			LapSpy_map_room_view.lap("map_room_view:426")
			build_vertical_exit(direction)
			LapSpy_map_room_view.lap("map_room_view:427")
			RoomExits.build_vertical_door(self, catalogue, entry, direction)
		else:
			LapSpy_map_room_view.lap("map_room_view:429")
			var arrow: Label3D = way_arrow(direction)
			LapSpy_map_room_view.lap("map_room_view:430")
			arrow.position = (beside if beside.is_finite() else WayShape.point(anchors["exit:" + direction])) + Vector3.UP * 0.35
			LapSpy_map_room_view.lap("map_room_view:431")
			RoomGroundFrame.ground_node(self).add_child(arrow)
		LapSpy_map_room_view.lap("map_room_view:432")
		if KnownWays.shown(catalogue, id, direction, DiscoveryPolicy.of(catalogue)):
			LapSpy_map_room_view.lap("map_room_view:433")
			RoomExits.build_exit_marker(self, catalogue, direction, (climb if climb.is_finite() else WayShape.point(anchors["exit:" + direction])) + Vector3.UP)
		elif anchors.has("exit:" + direction):
			LapSpy_map_room_view.lap("map_room_view:435")
			RoomExits.build_way_out_label(self, catalogue, direction, (climb if climb.is_finite() else WayShape.point(anchors["exit:" + direction])) + Vector3.UP)
	LapSpy_map_room_view.lap("map_room_view:436")
	if roof_walk == null or roof_walk.walked():
		LapSpy_map_room_view.lap("map_room_view:437")
		build_way_fills()
		LapSpy_map_room_view.lap("map_room_view:438")
		RoomWindows.build(self, catalogue)
		LapSpy_map_room_view.lap("map_room_view:439")
		PathClimbs.build(self, catalogue)
	LapSpy_map_room_view.lap("map_room_view:440")
	if phases != null: phases.lap(RoomPhases.WAYS)
	LapSpy_map_room_view.lap("map_room_view:441")
	WayObject.hang_all(self, id, catalogue, overlay)
	LapSpy_map_room_view.lap("map_room_view:442")
	if RoomArea.built_interior(self):
		LapSpy_map_room_view.lap("map_room_view:443")
		RoomArea.of(self)
	LapSpy_map_room_view.lap("map_room_view:444")
	end_build()

func reserve_piers(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_map_room_view.lap("map_room_view:447")
	if not built_facts.wall_parts.is_empty() and CeilingScript.DwarvenHall.fitted(self, catalogue):
		LapSpy_map_room_view.lap("map_room_view:448")
		var vault := CeilingScript.plan_for(self, catalogue, overlay)
		LapSpy_map_room_view.lap("map_room_view:449")
		for side: int in built_facts.wall_parts.size():
			LapSpy_map_room_view.lap("map_room_view:450")
			var piers := CeilingScript.DwarvenHall.piers(vault, side)
			LapSpy_map_room_view.lap("map_room_view:451")
			if not piers.is_empty():
				LapSpy_map_room_view.lap("map_room_view:452")
				built_facts.wall_parts[side] = built_facts.wall_parts[side] + piers


func end_build() -> void:
	LapSpy_map_room_view.lap("map_room_view:456")
	reserve_piers(_catalogue, _overlay)
	LapSpy_map_room_view.lap("map_room_view:457")
	build_shade()
	LapSpy_map_room_view.lap("map_room_view:458")
	soil = {}
	LapSpy_map_room_view.lap("map_room_view:459")
	room_sink = null
	LapSpy_map_room_view.lap("map_room_view:460")
	_catalogue = null
	LapSpy_map_room_view.lap("map_room_view:461")
	_overlay = null
	LapSpy_map_room_view.lap("map_room_view:462")
	_side_records.clear()
	LapSpy_map_room_view.lap("map_room_view:463")
	room_build = null
	LapSpy_map_room_view.lap("map_room_view:464")
	_patch = {}
	LapSpy_map_room_view.lap("map_room_view:465")
	_built = true

const LAMP_HEIGHT: float = 2.9
const LAMP_RANGE: float = 11.0
const LAMPS: Dictionary = {
	BakedRooms.ROOFED: {"energy": 1.45, "color": Color(1.0, 0.80, 0.52)},
	BakedRooms.UNDERGROUND: {"energy": 0.0, "color": Color(0.86, 0.84, 0.78)},
}

func build_quay_edges(catalogue: MapCatalogue) -> void:
	LapSpy_map_room_view.lap("map_room_view:475")
	var stretch: Vector2 = catalogue.layout.dims_of(id) * catalogue.layout.ground.relief_scale(id)
	LapSpy_map_room_view.lap("map_room_view:476")
	var unstretched: Basis = RectIndex.shape_back(stretch)
	LapSpy_map_room_view.lap("map_room_view:477")
	var size: Vector2 = stretch * Grid.SIZE
	LapSpy_map_room_view.lap("map_room_view:478")
	build_inside_landing(catalogue, unstretched, size)
	LapSpy_map_room_view.lap("map_room_view:479")
	if miniature:
		LapSpy_map_room_view.lap("map_room_view:480")
		return
	LapSpy_map_room_view.lap("map_room_view:481")
	var timber: bool = BakedRooms.flag(catalogue, id, "wharf")
	LapSpy_map_room_view.lap("map_room_view:482")
	var sides: Array[int] = BakedRooms.sides(catalogue, id, "quay_sides")
	LapSpy_map_room_view.lap("map_room_view:483")
	if timber:
		LapSpy_map_room_view.lap("map_room_view:484")
		var planks := RoomObjectView.new()
		LapSpy_map_room_view.lap("map_room_view:485")
		planks.name = "WharfFloor"
		LapSpy_map_room_view.lap("map_room_view:486")
		var first: int = sides[0] if not sides.is_empty() else -1
		LapSpy_map_room_view.lap("map_room_view:487")
		if first < 0:
			LapSpy_map_room_view.lap("map_room_view:488")
			var water: Array = BakedRooms.record(catalogue, id, "waterfront").get("water_sides", [])
			LapSpy_map_room_view.lap("map_room_view:489")
			first = Grid.SIDES.find(str(water[0])) if not water.is_empty() else 1
		LapSpy_map_room_view.lap("map_room_view:490")
		var turned: bool = first == 0 or first == 2
		LapSpy_map_room_view.lap("map_room_view:491")
		ObjectBridges.build_wharf_floor(planks, Vector2(size.y, size.x) if turned else size)
		LapSpy_map_room_view.lap("map_room_view:492")
		planks.basis = unstretched * Basis(Vector3.UP, PI / 2 if turned else 0.0)
		LapSpy_map_room_view.lap("map_room_view:493")
		planks.position = Vector3.UP * DrawnGround.in_room(self, Vector3.ZERO)
		LapSpy_map_room_view.lap("map_room_view:494")
		add_child(planks)
	LapSpy_map_room_view.lap("map_room_view:495")
	for side: int in sides:
		LapSpy_map_room_view.lap("map_room_view:496")
		var edge := RoomObjectView.new()
		LapSpy_map_room_view.lap("map_room_view:497")
		edge.name = ("WharfEdge_" if timber else "QuayEdge_") + Grid.SIDES[side]
		LapSpy_map_room_view.lap("map_room_view:498")
		edge.elven_waterfront = culture == MapRoof.ELVEN_CULTURE
		LapSpy_map_room_view.lap("map_room_view:499")
		var length: float = size.y if side == 0 or side == 2 else size.x
		LapSpy_map_room_view.lap("map_room_view:500")
		if timber:
			LapSpy_map_room_view.lap("map_room_view:501")
			ObjectBridges.build_wharf_edge(edge, length)
		else:
			LapSpy_map_room_view.lap("map_room_view:503")
			ObjectBridges.build_quay_edge(edge, length)
		LapSpy_map_room_view.lap("map_room_view:504")
		edge.position = normals[side] * (Grid.SIZE / 2) + Vector3.UP * DrawnGround.in_room(self, normals[side] * (Grid.SIZE / 2 - 0.5))
		LapSpy_map_room_view.lap("map_room_view:505")
		edge.basis = unstretched * Basis(Vector3.UP, atan2(normals[side].x, normals[side].z))
		LapSpy_map_room_view.lap("map_room_view:506")
		add_child(edge)

func build_vessel_rails(catalogue: MapCatalogue) -> void:
	LapSpy_map_room_view.lap("map_room_view:509")
	if str(deck_front.get("kind", "")) != BakedRooms.VESSEL or miniature or not MapLayout.unit_room(catalogue.layout, id):
		LapSpy_map_room_view.lap("map_room_view:510")
		return
	LapSpy_map_room_view.lap("map_room_view:511")
	for side: int in range(4):
		LapSpy_map_room_view.lap("map_room_view:512")
		if not Grid.SIDES[side] in deck_front.get("water_sides", []) or not catalogue.room_table.leads(id, Grid.SIDES[side]).is_empty():
			LapSpy_map_room_view.lap("map_room_view:513")
			continue
		LapSpy_map_room_view.lap("map_room_view:514")
		var rail := RoomObjectView.new()
		LapSpy_map_room_view.lap("map_room_view:515")
		rail.name = "Bulwark_" + Grid.SIDES[side]
		LapSpy_map_room_view.lap("map_room_view:516")
		if PropLooks.deck_look(deck_front) == "ferry_hull":
			LapSpy_map_room_view.lap("map_room_view:517")
			ObjectBridges.build_bulwark(rail, ObjectBridges.FERRY_BEAM)
			LapSpy_map_room_view.lap("map_room_view:518")
			rail.position = normals[side] * (ObjectBridges.FERRY_LENGTH / 2)
		else:
			LapSpy_map_room_view.lap("map_room_view:520")
			ObjectBridges.build_bulwark(rail, Grid.SIZE)
			LapSpy_map_room_view.lap("map_room_view:521")
			rail.position = normals[side] * (Grid.SIZE / 2)
		LapSpy_map_room_view.lap("map_room_view:522")
		rail.rotation.y = atan2(normals[side].x, normals[side].z)
		LapSpy_map_room_view.lap("map_room_view:523")
		add_child(rail)

func side_record(side: int) -> Dictionary:
	LapSpy_map_room_view.lap("map_room_view:526")
	if _catalogue == null:
		LapSpy_map_room_view.lap("map_room_view:527")
		return {}
	LapSpy_map_room_view.lap("map_room_view:528")
	if not _side_records.has(side):
		LapSpy_map_room_view.lap("map_room_view:529")
		var ways: BakedEdges = BakedEdges.of(_catalogue)
		LapSpy_map_room_view.lap("map_room_view:530")
		var edge: EdgeWay = ways.record_at(id, side) if ways != null else null
		LapSpy_map_room_view.lap("map_room_view:531")
		_side_records[side] = edge.to_dict().merged(edge.kit_facts, true) if edge != null else {}
	LapSpy_map_room_view.lap("map_room_view:532")
	return _side_records[side]

func build_inside_landing(catalogue: MapCatalogue, unstretched: Basis, size: Vector2) -> void:
	LapSpy_map_room_view.lap("map_room_view:535")
	var landing: Dictionary = BakedRooms.record(catalogue, id, "inside_landing")
	LapSpy_map_room_view.lap("map_room_view:536")
	if not landing.is_empty():
		LapSpy_map_room_view.lap("map_room_view:537")
		var side: int = int(landing["side"])
		LapSpy_map_room_view.lap("map_room_view:538")
		var inside := RoomObjectView.new()
		LapSpy_map_room_view.lap("map_room_view:539")
		inside.name = "InsideLanding_" + Grid.SIDES[side]
		LapSpy_map_room_view.lap("map_room_view:540")
		ObjectBridges.build_inside_landing(inside, size.y if side == 0 or side == 2 else size.x, str(landing["deck"]) == "stone")
		LapSpy_map_room_view.lap("map_room_view:541")
		inside.position = normals[side] * (Grid.SIZE / 2) + Vector3.UP * DrawnGround.in_room(self, normals[side] * (Grid.SIZE / 2 - 2.0))
		LapSpy_map_room_view.lap("map_room_view:542")
		inside.basis = unstretched * Basis(Vector3.UP, atan2(normals[side].x, normals[side].z))
		LapSpy_map_room_view.lap("map_room_view:543")
		add_child(inside)

func build_lamp() -> void:
	LapSpy_map_room_view.lap("map_room_view:546")
	if miniature:
		LapSpy_map_room_view.lap("map_room_view:547")
		return
	LapSpy_map_room_view.lap("map_room_view:548")
	var settings: Dictionary = RoomLamps.settings(sky, lamp_source, LAMPS.get(sky, {}), LAMP_HEIGHT, LAMP_RANGE)
	LapSpy_map_room_view.lap("map_room_view:549")
	if settings.is_empty() or float(settings["energy"]) <= 0.0:
		LapSpy_map_room_view.lap("map_room_view:550")
		return
	LapSpy_map_room_view.lap("map_room_view:551")
	var lamp := OmniLight3D.new()
	LapSpy_map_room_view.lap("map_room_view:552")
	lamp.name = "RoomLamp"
	LapSpy_map_room_view.lap("map_room_view:553")
	var at: Vector3 = settings["position"]
	LapSpy_map_room_view.lap("map_room_view:554")
	if lamp_source != null and sky != BakedRooms.ROOFED:
		LapSpy_map_room_view.lap("map_room_view:555")
		at.y += DrawnGround.in_room(self, at)
	LapSpy_map_room_view.lap("map_room_view:556")
	lamp.position = at
	LapSpy_map_room_view.lap("map_room_view:557")
	lamp.light_color = settings["color"]
	LapSpy_map_room_view.lap("map_room_view:558")
	lamp.light_energy = 0.0
	LapSpy_map_room_view.lap("map_room_view:559")
	lamp.visible = false
	LapSpy_map_room_view.lap("map_room_view:560")
	RoomLamps.mark(lamp, settings)
	LapSpy_map_room_view.lap("map_room_view:561")
	lamp.add_to_group(RenderLayers.LAMP_GROUP)
	LapSpy_map_room_view.lap("map_room_view:562")
	var named: String = TypedRead.text(lamp_source as Dictionary, "kind") if lamp_source is Dictionary else ""
	LapSpy_map_room_view.lap("map_room_view:563")
	if SoundMarks.LAMPS.has(named):
		LapSpy_map_room_view.lap("map_room_view:564")
		SoundMarks.mark(lamp, SoundMarks.LAMPS[named], id)
	LapSpy_map_room_view.lap("map_room_view:565")
	MapLighting.lamp_built()
	LapSpy_map_room_view.lap("map_room_view:566")
	lamp.omni_range = float(settings["range"])
	LapSpy_map_room_view.lap("map_room_view:567")
	lamp.omni_attenuation = float(settings["attenuation"])
	LapSpy_map_room_view.lap("map_room_view:568")
	lamp.shadow_enabled = false
	LapSpy_map_room_view.lap("map_room_view:569")
	add_child(lamp)

const MOUTH_LIGHT_RANGE: float = 16.0
const MOUTH_LIGHT_ANGLE: float = 66.0
const MOUTH_LIGHT_HEIGHT: float = 3.1
const MOUTH_LIGHT_INSET: float = 1.2

func build_mouth_lights(scale_by: float = 1.0) -> void:
	LapSpy_map_room_view.lap("map_room_view:577")
	if sky != BakedRooms.UNDERGROUND:
		LapSpy_map_room_view.lap("map_room_view:578")
		return
	LapSpy_map_room_view.lap("map_room_view:579")
	for side: int in range(mouth_sides.size()):
		LapSpy_map_room_view.lap("map_room_view:580")
		if not mouth_sides[side] or Grid.SIDES[side] in doors or has_node("MouthLight%d" % side):
			LapSpy_map_room_view.lap("map_room_view:581")
			continue
		LapSpy_map_room_view.lap("map_room_view:582")
		var light := SpotLight3D.new()
		LapSpy_map_room_view.lap("map_room_view:583")
		light.name = "MouthLight%d" % side
		LapSpy_map_room_view.lap("map_room_view:584")
		var at: Vector3 = normals[side] * (Grid.SIZE * 0.5 - MOUTH_LIGHT_INSET) + Vector3.UP * MOUTH_LIGHT_HEIGHT
		LapSpy_map_room_view.lap("map_room_view:585")
		var toward: Vector3 = (-normals[side] * 6.0 + Vector3.DOWN * 3.4).normalized()
		LapSpy_map_room_view.lap("map_room_view:586")
		light.transform = Transform3D(Basis.looking_at(toward, Vector3.UP), at)
		LapSpy_map_room_view.lap("map_room_view:587")
		light.scale = Vector3.ONE / maxf(scale_by, 0.01)
		LapSpy_map_room_view.lap("map_room_view:588")
		light.spot_range = MOUTH_LIGHT_RANGE * scale_by
		LapSpy_map_room_view.lap("map_room_view:589")
		light.spot_angle = MOUTH_LIGHT_ANGLE
		LapSpy_map_room_view.lap("map_room_view:590")
		light.spot_attenuation = 1.2
		LapSpy_map_room_view.lap("map_room_view:591")
		light.shadow_enabled = false
		LapSpy_map_room_view.lap("map_room_view:592")
		light.light_energy = 0.0
		LapSpy_map_room_view.lap("map_room_view:593")
		light.visible = false
		LapSpy_map_room_view.lap("map_room_view:594")
		light.set_meta("energy", MapLighting.MOUTH_LIGHT_ENERGY)
		LapSpy_map_room_view.lap("map_room_view:595")
		light.set_meta("daylight", true)
		LapSpy_map_room_view.lap("map_room_view:596")
		light.add_to_group(RenderLayers.LAMP_GROUP)
		LapSpy_map_room_view.lap("map_room_view:597")
		MapLighting.lamp_built()
		LapSpy_map_room_view.lap("map_room_view:598")
		add_child(light)

static func gallery_daylight(holder: Node3D, centre: Vector2, span: Vector2, rise: float, gap: float, gallery: Dictionary) -> void:
	LapSpy_map_room_view.lap("map_room_view:601")
	var side := Grid.SIDES.find(TypedRead.text(gallery, "stair_daylight"))
	LapSpy_map_room_view.lap("map_room_view:602")
	if side < 0:
		LapSpy_map_room_view.lap("map_room_view:603")
		return
	LapSpy_map_room_view.lap("map_room_view:604")
	var edge := Grid.OFFSETS[side]
	LapSpy_map_room_view.lap("map_room_view:605")
	var outward := Vector3(edge.x, 0.0, -edge.y)
	LapSpy_map_room_view.lap("map_room_view:606")
	var depth := absf(outward.x) * span.x + absf(outward.z) * span.y
	LapSpy_map_room_view.lap("map_room_view:607")
	var opening := rise - gap
	LapSpy_map_room_view.lap("map_room_view:608")
	var middle := Vector3(centre.x, -rise + opening * 0.5, -centre.y)
	LapSpy_map_room_view.lap("map_room_view:609")
	var light := SpotLight3D.new()
	LapSpy_map_room_view.lap("map_room_view:610")
	light.name = "GalleryDaylight"
	LapSpy_map_room_view.lap("map_room_view:611")
	light.transform = Transform3D(Basis.looking_at(-outward, Vector3.UP), middle + outward * (depth * 0.5 + opening * 0.65))
	LapSpy_map_room_view.lap("map_room_view:612")
	light.spot_range = opening * 2.45
	LapSpy_map_room_view.lap("map_room_view:613")
	light.spot_angle = 61.0
	LapSpy_map_room_view.lap("map_room_view:614")
	light.spot_attenuation = 0.75
	LapSpy_map_room_view.lap("map_room_view:615")
	light.spot_angle_attenuation = 0.85
	LapSpy_map_room_view.lap("map_room_view:616")
	light.light_specular = 0.0
	LapSpy_map_room_view.lap("map_room_view:617")
	light.shadow_enabled = false
	LapSpy_map_room_view.lap("map_room_view:618")
	light.light_energy = 0.0
	LapSpy_map_room_view.lap("map_room_view:619")
	light.visible = false
	LapSpy_map_room_view.lap("map_room_view:620")
	light.set_meta("energy", MapLighting.MOUTH_LIGHT_ENERGY)
	LapSpy_map_room_view.lap("map_room_view:621")
	light.set_meta("daylight", true)
	LapSpy_map_room_view.lap("map_room_view:622")
	light.add_to_group(RenderLayers.LAMP_GROUP)
	LapSpy_map_room_view.lap("map_room_view:623")
	MapLighting.lamp_built()
	LapSpy_map_room_view.lap("map_room_view:624")
	holder.add_child(light)

const WAY_FILL_ENERGY: float = 0.8
const WAY_FILL_DOWN: float = 0.6
const WAY_FILL_OVER: float = 3.0
const WAY_FILL_ANGLE: float = 34.0
const WAY_FILL_COLOR := Color(1.0, 0.93, 0.82)
const WAY_FILL: String = "WayFill_"

func build_way_fills() -> void:
	LapSpy_map_room_view.lap("map_room_view:634")
	if miniature:
		LapSpy_map_room_view.lap("map_room_view:635")
		return
	LapSpy_map_room_view.lap("map_room_view:636")
	var own: Dictionary = RoomLamps.settings(sky, lamp_source, LAMPS.get(sky, {}), LAMP_HEIGHT, LAMP_RANGE)
	LapSpy_map_room_view.lap("map_room_view:637")
	if not own.is_empty() and float(own["energy"]) > 0.0:
		LapSpy_map_room_view.lap("map_room_view:638")
		return
	LapSpy_map_room_view.lap("map_room_view:639")
	for direction: String in vertical_exits:
		LapSpy_map_room_view.lap("map_room_view:640")
		var frame: Node3D = stair_frames.get(direction)
		LapSpy_map_room_view.lap("map_room_view:641")
		if frame == null or not is_instance_valid(frame) or has_node(WAY_FILL + direction):
			LapSpy_map_room_view.lap("map_room_view:642")
			continue
		LapSpy_map_room_view.lap("map_room_view:643")
		var box := AABB()
		LapSpy_map_room_view.lap("map_room_view:644")
		var any: bool = false
		LapSpy_map_room_view.lap("map_room_view:645")
		for child: Node in frame.find_children("*", "MeshInstance3D", true, false):
			LapSpy_map_room_view.lap("map_room_view:646")
			var piece := child as MeshInstance3D
			LapSpy_map_room_view.lap("map_room_view:647")
			if piece.mesh == null:
				LapSpy_map_room_view.lap("map_room_view:648")
				continue
			LapSpy_map_room_view.lap("map_room_view:649")
			var one: AABB = CeilingScript.box_in(piece, self)
			LapSpy_map_room_view.lap("map_room_view:650")
			box = one if not any else box.merge(one)
			LapSpy_map_room_view.lap("map_room_view:651")
			any = true
		LapSpy_map_room_view.lap("map_room_view:652")
		if not any:
			LapSpy_map_room_view.lap("map_room_view:653")
			continue
		LapSpy_map_room_view.lap("map_room_view:654")
		var light := SpotLight3D.new()
		LapSpy_map_room_view.lap("map_room_view:655")
		light.name = WAY_FILL + direction
		LapSpy_map_room_view.lap("map_room_view:656")
		var height: float = maxf(box.end.y, 0.0) + WAY_FILL_OVER
		LapSpy_map_room_view.lap("map_room_view:657")
		light.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(box.get_center().x, height, box.get_center().z))
		LapSpy_map_room_view.lap("map_room_view:658")
		light.spot_range = height - minf(box.position.y, 0.0) + 1.0
		LapSpy_map_room_view.lap("map_room_view:659")
		light.spot_angle = WAY_FILL_ANGLE
		LapSpy_map_room_view.lap("map_room_view:660")
		light.spot_attenuation = 0.6
		LapSpy_map_room_view.lap("map_room_view:661")
		light.spot_angle_attenuation = 1.6
		LapSpy_map_room_view.lap("map_room_view:662")
		light.light_color = WAY_FILL_COLOR
		LapSpy_map_room_view.lap("map_room_view:663")
		light.light_specular = 0.0
		LapSpy_map_room_view.lap("map_room_view:664")
		light.shadow_enabled = false
		LapSpy_map_room_view.lap("map_room_view:665")
		light.light_energy = 0.0
		LapSpy_map_room_view.lap("map_room_view:666")
		light.visible = false
		LapSpy_map_room_view.lap("map_room_view:667")
		light.set_meta("energy", WAY_FILL_ENERGY * (WAY_FILL_DOWN if direction == "down" else 1.0))
		LapSpy_map_room_view.lap("map_room_view:668")
		light.set_meta("carried", true)
		LapSpy_map_room_view.lap("map_room_view:669")
		light.add_to_group(RenderLayers.LAMP_GROUP)
		LapSpy_map_room_view.lap("map_room_view:670")
		MapLighting.lamp_built()
		LapSpy_map_room_view.lap("map_room_view:671")
		add_child(light)

const VAULT_FILL: String = "VaultFill"
const VAULT_FILL_ENERGY: float = 5.0
const VAULT_FILL_FROM: float = 1.5
const VAULT_FILL_ANGLE: float = 70.0

func build_vault_fill(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	LapSpy_map_room_view.lap("map_room_view:679")
	if miniature or aloft or sky == BakedRooms.OPEN or catalogue == null or overlay == null or not catalogue.room_table.has(id) \
			or has_node(VAULT_FILL):
		LapSpy_map_room_view.lap("map_room_view:681")
		return
	LapSpy_map_room_view.lap("map_room_view:682")
	var outline: Dictionary = CeilingScript.outline_of(catalogue, overlay, id)
	LapSpy_map_room_view.lap("map_room_view:683")
	if str(outline["kind"]).is_empty() or bool(outline.get("unseen", false)) or float(outline.get("lift", 0.0)) <= 0.0:
		LapSpy_map_room_view.lap("map_room_view:684")
		return
	LapSpy_map_room_view.lap("map_room_view:685")
	var crown: float = (float(outline["edge"]) + float(outline["rise"])) * MapLayout.room_scale(catalogue.layout, id)
	LapSpy_map_room_view.lap("map_room_view:686")
	var light := SpotLight3D.new()
	LapSpy_map_room_view.lap("map_room_view:687")
	light.name = VAULT_FILL
	LapSpy_map_room_view.lap("map_room_view:688")
	light.transform = Transform3D(Basis.looking_at(Vector3.UP, Vector3.FORWARD), Vector3(0.0, VAULT_FILL_FROM, 0.0))
	LapSpy_map_room_view.lap("map_room_view:689")
	light.spot_range = crown - VAULT_FILL_FROM + 2.0
	LapSpy_map_room_view.lap("map_room_view:690")
	light.spot_angle = VAULT_FILL_ANGLE
	LapSpy_map_room_view.lap("map_room_view:691")
	light.spot_attenuation = 0.5
	LapSpy_map_room_view.lap("map_room_view:692")
	light.spot_angle_attenuation = 0.8
	LapSpy_map_room_view.lap("map_room_view:693")
	light.light_color = WAY_FILL_COLOR
	LapSpy_map_room_view.lap("map_room_view:694")
	light.light_specular = 0.0
	LapSpy_map_room_view.lap("map_room_view:695")
	light.shadow_enabled = false
	LapSpy_map_room_view.lap("map_room_view:696")
	light.light_energy = 0.0
	LapSpy_map_room_view.lap("map_room_view:697")
	light.visible = false
	LapSpy_map_room_view.lap("map_room_view:698")
	light.set_meta("energy", VAULT_FILL_ENERGY)
	LapSpy_map_room_view.lap("map_room_view:699")
	var own: Dictionary = RoomLamps.settings(sky, lamp_source, LAMPS.get(sky, {}), LAMP_HEIGHT, LAMP_RANGE)
	LapSpy_map_room_view.lap("map_room_view:700")
	if own.is_empty() or float(own["energy"]) <= 0.0:
		LapSpy_map_room_view.lap("map_room_view:701")
		light.set_meta("carried", true)
	LapSpy_map_room_view.lap("map_room_view:702")
	light.add_to_group(RenderLayers.LAMP_GROUP)
	LapSpy_map_room_view.lap("map_room_view:703")
	MapLighting.lamp_built()
	LapSpy_map_room_view.lap("map_room_view:704")
	add_child(light)

func mark_rock() -> void:
	LapSpy_map_room_view.lap("map_room_view:707")
	if sky == BakedRooms.UNDERGROUND:
		LapSpy_map_room_view.lap("map_room_view:708")
		RenderLayers.set_rock(self, true)

static func envelope_place(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> String:
	LapSpy_map_room_view.lap("map_room_view:711")
	var envelope: Variant = overlay.resolve(catalogue, room).get("envelope")
	LapSpy_map_room_view.lap("map_room_view:712")
	return str((envelope as Dictionary).get("place", "")) if envelope is Dictionary else ""

static func steps_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, miniature: bool, aloft: bool) -> Array:
	LapSpy_map_room_view.lap("map_room_view:715")
	var layout: MapLayout = catalogue.layout
	LapSpy_map_room_view.lap("map_room_view:716")
	var result: Array[Dictionary] = steps_across(catalogue, id, miniature)
	LapSpy_map_room_view.lap("map_room_view:717")
	if result.is_empty():
		LapSpy_map_room_view.lap("map_room_view:718")
		return [[{}, {}, {}, {}] as Array[Dictionary], []]
	LapSpy_map_room_view.lap("map_room_view:719")
	for side: int in range(4):
		LapSpy_map_room_view.lap("map_room_view:720")
		if not result[side].is_empty():
			LapSpy_map_room_view.lap("map_room_view:721")
			var gate: Dictionary = gate_against(layout, id, side)
			LapSpy_map_room_view.lap("map_room_view:722")
			if not gate.is_empty():
				LapSpy_map_room_view.lap("map_room_view:723")
				result[side]["gate_hold"] = gate_hold(layout, id, side, gate)
			LapSpy_map_room_view.lap("map_room_view:724")
			var blind: Array[Vector3] = []
			LapSpy_map_room_view.lap("map_room_view:725")
			var openings: Array[Vector3] = step_openings(catalogue, id, side, result[side], blind)
			LapSpy_map_room_view.lap("map_room_view:726")
			if not openings.is_empty():
				LapSpy_map_room_view.lap("map_room_view:727")
				result[side]["openings"] = openings
			LapSpy_map_room_view.lap("map_room_view:728")
			if not blind.is_empty():
				LapSpy_map_room_view.lap("map_room_view:729")
				result[side]["blind"] = blind
			LapSpy_map_room_view.lap("map_room_view:730")
			if bool(result[side].get("ledge", false)):
				LapSpy_map_room_view.lap("map_room_view:731")
				result[side]["stairs"] = FaceDressing.stairs_at(catalogue, id, side)
	LapSpy_map_room_view.lap("map_room_view:732")
	var spans: Array = RoomFaces.face_facts(catalogue, overlay, id, result, layout.in_open_space(id))
	LapSpy_map_room_view.lap("map_room_view:733")
	RoomTrees.mark_tree_steps(result, catalogue, aloft)
	LapSpy_map_room_view.lap("map_room_view:734")
	RoomFaces.stand_on_walls(result, catalogue, id)
	LapSpy_map_room_view.lap("map_room_view:735")
	return [result, spans]

static func steps_across(catalogue: MapCatalogue, id: String, miniature: bool) -> Array[Dictionary]:
	LapSpy_map_room_view.lap("map_room_view:738")
	var result: Array[Dictionary] = [{}, {}, {}, {}]
	LapSpy_map_room_view.lap("map_room_view:739")
	var layout: MapLayout = catalogue.layout
	LapSpy_map_room_view.lap("map_room_view:740")
	var open: bool = layout.in_open_space(id)
	LapSpy_map_room_view.lap("map_room_view:741")
	if not (layout.has_elevation() or layout.has_land()) or (miniature and not open):
		LapSpy_map_room_view.lap("map_room_view:742")
		return [] as Array[Dictionary]
	LapSpy_map_room_view.lap("map_room_view:743")
	var own: float = layout.ground.open_lift(id) if open else layout.ground.raise_of(id)
	LapSpy_map_room_view.lap("map_room_view:744")
	if (ElevationRead.on_grid(layout, id) or layout.ground.on_slope(id)) and not open:
		LapSpy_map_room_view.lap("map_room_view:745")
		return [] as Array[Dictionary]
	LapSpy_map_room_view.lap("map_room_view:746")
	for side: int in range(4):
		LapSpy_map_room_view.lap("map_room_view:747")
		var step: Dictionary = catalogue.layout.ground.across(id, side).duplicate()
		LapSpy_map_room_view.lap("map_room_view:748")
		if step.is_empty():
			LapSpy_map_room_view.lap("map_room_view:749")
			if absf(own) > ElevationRead.SAME:
				LapSpy_map_room_view.lap("map_room_view:750")
				result[side] = {"room": "", "rise": -own, "ground": -own, "joined": false, "face": true, "climb": false,
					"kind": str(layout.elevation_record(id).get("kind", "")), "relief": PackedFloat32Array()}
			LapSpy_map_room_view.lap("map_room_view:752")
			continue
		LapSpy_map_room_view.lap("map_room_view:753")
		if not bool(step["face"]) and absf(float(step["rise"])) <= ElevationRead.SAME:
			LapSpy_map_room_view.lap("map_room_view:754")
			continue
		LapSpy_map_room_view.lap("map_room_view:755")
		var other: String = step["room"]
		LapSpy_map_room_view.lap("map_room_view:756")
		var higher: String = other if float(step.get("ground", step["rise"])) > 0.0 else id
		LapSpy_map_room_view.lap("map_room_view:757")
		step["kind"] = str(catalogue.layout.elevation_record(higher).get("kind", ""))
		LapSpy_map_room_view.lap("map_room_view:758")
		if bool(step["face"]):
			LapSpy_map_room_view.lap("map_room_view:759")
			step["relief"] = catalogue.layout.ground.relief(other)
		LapSpy_map_room_view.lap("map_room_view:760")
		result[side] = step
	LapSpy_map_room_view.lap("map_room_view:761")
	return result

static func step_neighbours(catalogue: MapCatalogue, id: String, side: int, step: Dictionary) -> Array:
	LapSpy_map_room_view.lap("map_room_view:764")
	var neighbours: Array = catalogue.layout.beside(id, side).duplicate()
	LapSpy_map_room_view.lap("map_room_view:765")
	if not neighbours.has(step.get("room", "")):
		LapSpy_map_room_view.lap("map_room_view:766")
		neighbours.append(step.get("room", ""))
	LapSpy_map_room_view.lap("map_room_view:767")
	return neighbours

static func step_openings(catalogue: MapCatalogue, id: String, side: int, step: Dictionary, blind: Array[Vector3] = []) -> Array[Vector3]:
	LapSpy_map_room_view.lap("map_room_view:770")
	var openings: Array[Vector3] = []
	LapSpy_map_room_view.lap("map_room_view:771")
	for neighbour: Variant in step_neighbours(catalogue, id, side, step):
		LapSpy_map_room_view.lap("map_room_view:772")
		openings.append_array(openings_of(catalogue, id, side, str(neighbour), blind))
	LapSpy_map_room_view.lap("map_room_view:773")
	openings.append_array(own_openings(catalogue, id, side, step, blind))
	LapSpy_map_room_view.lap("map_room_view:774")
	return openings

static func leads_elsewhere(layout: MapLayout, room: String, side: int, far: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:777")
	return far.is_empty() or not (layout.room_table.has(far) and abuts(layout, room, side, far) and layout.beside(room, side).has(far))

static func passes_under(layout: MapLayout, room: String, side: int, far: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:780")
	if not layout.room_table.has(far) or layout.frame_of(far) != layout.frame_of(room):
		LapSpy_map_room_view.lap("map_room_view:781")
		return false
	LapSpy_map_room_view.lap("map_room_view:782")
	var frame: StringName = layout.frame_of(room)
	LapSpy_map_room_view.lap("map_room_view:783")
	for cell: Vector3i in layout.edge_cells(room, side):
		LapSpy_map_room_view.lap("map_room_view:784")
		for up: int in range(MapLayout.ABOVE_STOREYS + 1):
			LapSpy_map_room_view.lap("map_room_view:785")
			if layout.rooms_at(frame, cell + Vector3i(0, 0, up)).any(func(over: String) -> bool:
					return over != far and stands_above(layout, over, room) and stands_above(layout, over, far) and RectIndex.rects_overlap(layout.rect_of(over), layout.rect_of(far))):
				LapSpy_map_room_view.lap("map_room_view:787")
				return true
	LapSpy_map_room_view.lap("map_room_view:788")
	return false

static func stands_above(layout: MapLayout, upper: String, lower: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:791")
	return layout.ground.floor_gap(upper, lower) + float(layout.storey_of(upper) - layout.storey_of(lower)) * Grid.LEVEL_HEIGHT > ElevationRead.SAME

static func gap_at_line(layout: MapLayout, room: String, side: int, far: String) -> float:
	LapSpy_map_room_view.lap("map_room_view:794")
	var step: Dictionary = layout.ground.across(room, side)
	LapSpy_map_room_view.lap("map_room_view:795")
	return 0.0 if bool(step.get("joined", false)) and str(step.get("room", "")) == far else layout.ground.floor_gap(far, room)

static func other_space(catalogue: MapCatalogue, room: String, far: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:798")
	return catalogue.room_table.has(far) and catalogue.layout.frame_of(far) != catalogue.layout.frame_of(room) and not OutdoorWays.open_land(catalogue, far)

static func built_passage(catalogue: MapCatalogue, room: String, far: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:801")
	return other_space(catalogue, room, far) and not BakedRooms.flag(catalogue, room, "cave") and not BakedRooms.flag(catalogue, far, "cave")

static func dark_behind(catalogue: MapCatalogue, room: String, side: int, far: String, high: float, flight: bool = false) -> bool:
	LapSpy_map_room_view.lap("map_room_view:804")
	return other_space(catalogue, room, far) or dark_underground(catalogue, room, side, far, high, flight)

static func dark_underground(catalogue: MapCatalogue, room: String, side: int, far: String, high: float, flight: bool = false) -> bool:
	LapSpy_map_room_view.lap("map_room_view:807")
	return BakedRooms.sky(catalogue, room) == BakedRooms.UNDERGROUND and not looks_out(catalogue, room, side) \
		and (flight or leads_elsewhere(catalogue.layout, room, side, far) or not catalogue.drawn(far) \
		or absf(gap_at_line(catalogue.layout, room, side, far)) >= high)

static func looks_out(catalogue: MapCatalogue, room: String, side: int) -> bool:
	LapSpy_map_room_view.lap("map_room_view:812")
	return BakedRooms.sky(catalogue, room) == BakedRooms.UNDERGROUND and OutdoorWays.shows_outside(catalogue, room, Grid.SIDES[side], closed_behind)

static func closed_behind(catalogue: MapCatalogue, id: String, direction: String, far: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:815")
	var side: int = Grid.SIDES.find(direction)
	LapSpy_map_room_view.lap("map_room_view:816")
	if side < 0:
		LapSpy_map_room_view.lap("map_room_view:817")
		return false
	LapSpy_map_room_view.lap("map_room_view:818")
	if SidePieces.shell_drawn(catalogue, id, side) and not shell_ends_open(catalogue, id, side, far):
		LapSpy_map_room_view.lap("map_room_view:819")
		return true
	LapSpy_map_room_view.lap("map_room_view:820")
	if catalogue.drawn(far) and catalogue.layout.beside(id, side).has(far) and catalogue.layout.ground.floor_gap(far, id) >= Grid.LEVEL_HEIGHT:
		LapSpy_map_room_view.lap("map_room_view:821")
		return true
	LapSpy_map_room_view.lap("map_room_view:822")
	var steps: Array[Dictionary] = steps_across(catalogue, id, false)
	LapSpy_map_room_view.lap("map_room_view:823")
	if not steps.is_empty() and bool(steps[side].get("face", false)):
		LapSpy_map_room_view.lap("map_room_view:824")
		return false
	LapSpy_map_room_view.lap("map_room_view:825")
	return not (level_step(catalogue, id, side).get("blind", []) as Array).is_empty()

static func gate_against(layout: MapLayout, id: String, side: int) -> Dictionary:
	LapSpy_map_room_view.lap("map_room_view:828")
	for gate: Dictionary in layout.sized_portals():
		LapSpy_map_room_view.lap("map_room_view:829")
		if MapLayout.HORIZONTAL.find(str(gate["dir"])) != (side + 2) % 4 or str(gate["room"]) == id:
			LapSpy_map_room_view.lap("map_room_view:830")
			continue
		LapSpy_map_room_view.lap("map_room_view:831")
		if abuts(layout, id, side, str(gate["room"])) and absf(layout.ground.floor_gap(str(gate["room"]), id)) < Grid.LEVEL_HEIGHT * 6.0:
			LapSpy_map_room_view.lap("map_room_view:832")
			return gate
	LapSpy_map_room_view.lap("map_room_view:833")
	return {}

static func abuts(layout: MapLayout, id: String, side: int, across: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:836")
	if layout.frame_of(id) != layout.frame_of(across):
		LapSpy_map_room_view.lap("map_room_view:837")
		return false
	LapSpy_map_room_view.lap("map_room_view:838")
	var mine: Rect2 = layout.rect_of(id)
	LapSpy_map_room_view.lap("map_room_view:839")
	var theirs: Rect2 = layout.rect_of(across)
	LapSpy_map_room_view.lap("map_room_view:840")
	var on_line: bool
	LapSpy_map_room_view.lap("map_room_view:841")
	match side:
		0: on_line = absf(mine.position.x - theirs.end.x) < 0.01
		2: on_line = absf(mine.end.x - theirs.position.x) < 0.01
		1: on_line = absf(mine.end.y - theirs.position.y) < 0.01
		_: on_line = absf(mine.position.y - theirs.end.y) < 0.01
	LapSpy_map_room_view.lap("map_room_view:846")
	var overlaps: bool = (mine.position.y < theirs.end.y and theirs.position.y < mine.end.y) if side % 2 == 0 \
		else (mine.position.x < theirs.end.x and theirs.position.x < mine.end.x)
	LapSpy_map_room_view.lap("map_room_view:848")
	return on_line and overlaps

const OPENING_SLACK: float = 0.1

static func openings_of(catalogue: MapCatalogue, id: String, side: int, owner: String, blind: Array[Vector3] = [], passage: Array[Vector3] = []) -> Array[Vector3]:
	LapSpy_map_room_view.lap("map_room_view:853")
	var found: Array[Vector3] = []
	LapSpy_map_room_view.lap("map_room_view:854")
	var layout: MapLayout = catalogue.layout
	LapSpy_map_room_view.lap("map_room_view:855")
	var facing: int = side
	LapSpy_map_room_view.lap("map_room_view:856")
	var drop: float = 0.0
	LapSpy_map_room_view.lap("map_room_view:857")
	if owner != id:
		LapSpy_map_room_view.lap("map_room_view:858")
		if owner.is_empty() or not abuts(layout, id, side, owner) or absf(layout.ground.floor_gap(owner, id)) >= Grid.LEVEL_HEIGHT * 6.0:
			LapSpy_map_room_view.lap("map_room_view:859")
			return found
		LapSpy_map_room_view.lap("map_room_view:860")
		drop = layout.ground.floor_gap(owner, id)
		LapSpy_map_room_view.lap("map_room_view:861")
		if drop > OPENING_SLACK:
			LapSpy_map_room_view.lap("map_room_view:862")
			return found
		LapSpy_map_room_view.lap("map_room_view:863")
		facing = (side + 2) % 4
	LapSpy_map_room_view.lap("map_room_view:864")
	var rows: Dictionary = WayRecords.sides(catalogue)
	LapSpy_map_room_view.lap("map_room_view:865")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_map_room_view.lap("map_room_view:866")
	var pieces: SidePieces = SidePieces.of(ways)
	LapSpy_map_room_view.lap("map_room_view:867")
	for pair: Variant in WayRecords.sides_of(catalogue, owner):
		LapSpy_map_room_view.lap("map_room_view:868")
		var row: Dictionary = TypedRead.dict(rows, str((pair as Array)[0]))
		LapSpy_map_room_view.lap("map_room_view:869")
		var face: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), str((pair as Array)[1]))
		LapSpy_map_room_view.lap("map_room_view:870")
		var window: Dictionary = TypedRead.dict(face, "window")
		LapSpy_map_room_view.lap("map_room_view:871")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != facing or not window.has("at") or not window.has("width"):
			LapSpy_map_room_view.lap("map_room_view:872")
			continue
		LapSpy_map_room_view.lap("map_room_view:873")
		var far: String = str(face.get("far", ""))
		LapSpy_map_room_view.lap("map_room_view:874")
		if not TypedRead.flag(face, "exit") or WayRecords.unseen(face) \
				or not (WayRecords.shuts(row) or leads_elsewhere(layout, owner, facing, far) or passes_under(layout, owner, facing, far)) or HouseDoor.kept_from(catalogue, row, owner):
			LapSpy_map_room_view.lap("map_room_view:876")
			continue
		LapSpy_map_room_view.lap("map_room_view:877")
		var centre: float = opening_centre(layout, pieces, ways, id, owner, side, window)
		LapSpy_map_room_view.lap("map_room_view:878")
		var high: float = float(window.get("height", 0.0))
		LapSpy_map_room_view.lap("map_room_view:879")
		var opening := Vector3(centre, float(window["width"]) * 0.5, drop + high)
		LapSpy_map_room_view.lap("map_room_view:880")
		found.append(opening)
		LapSpy_map_room_view.lap("map_room_view:881")
		if (owner == id or drop < -ElevationRead.SAME) and dark_behind(catalogue, owner, facing, far, high, not TypedRead.text(face, "stands").is_empty()):
			LapSpy_map_room_view.lap("map_room_view:882")
			blind.append(opening)
			LapSpy_map_room_view.lap("map_room_view:883")
			if built_passage(catalogue, owner, far):
				LapSpy_map_room_view.lap("map_room_view:884")
				passage.append(opening)
	LapSpy_map_room_view.lap("map_room_view:885")
	return found

static func own_openings(catalogue: MapCatalogue, id: String, side: int, step: Dictionary, blind: Array[Vector3] = [], passage: Array[Vector3] = []) -> Array[Vector3]:
	LapSpy_map_room_view.lap("map_room_view:888")
	if float(step["rise"]) < -OPENING_SLACK:
		LapSpy_map_room_view.lap("map_room_view:889")
		return [] as Array[Vector3]
	LapSpy_map_room_view.lap("map_room_view:890")
	return openings_of(catalogue, id, side, id, blind, passage)

static func level_step(catalogue: MapCatalogue, id: String, side: int) -> Dictionary:
	LapSpy_map_room_view.lap("map_room_view:893")
	var step: Dictionary = {"rise": 0.0}
	LapSpy_map_room_view.lap("map_room_view:894")
	var drawer: String = SidePieces.drawer_of(catalogue, id, side)
	LapSpy_map_room_view.lap("map_room_view:895")
	if drawer == "shell":
		LapSpy_map_room_view.lap("map_room_view:896")
		step["blind"] = shell_blind(catalogue, id, side)
		LapSpy_map_room_view.lap("map_room_view:897")
		step["blind_back"] = shell_depth(catalogue, id, side)
		LapSpy_map_room_view.lap("map_room_view:898")
		step["blind_low"] = Vector2(SHELL_MOUTH, SHELL_ROCK_TOP)
	LapSpy_map_room_view.lap("map_room_view:899")
	if drawer != "bake":
		LapSpy_map_room_view.lap("map_room_view:900")
		return step
	LapSpy_map_room_view.lap("map_room_view:901")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_map_room_view.lap("map_room_view:902")
	var pieces: SidePieces = SidePieces.of(ways)
	LapSpy_map_room_view.lap("map_room_view:903")
	var wall: Array = pieces.wall_layout(pieces.key_of(ways, id, side))
	LapSpy_map_room_view.lap("map_room_view:904")
	if wall.is_empty():
		LapSpy_map_room_view.lap("map_room_view:905")
		return step
	LapSpy_map_room_view.lap("map_room_view:906")
	var blind: Array[Vector3] = []
	LapSpy_map_room_view.lap("map_room_view:907")
	var passage: Array[Vector3] = []
	LapSpy_map_room_view.lap("map_room_view:908")
	var openings: Array[Vector3] = own_openings(catalogue, id, side, step, blind, passage)
	LapSpy_map_room_view.lap("map_room_view:909")
	var bare := func(opening: Vector3) -> bool: return not room_beside(catalogue, id, side, opening.z)
	LapSpy_map_room_view.lap("map_room_view:910")
	step["openings"] = openings.filter(bare)
	LapSpy_map_room_view.lap("map_room_view:911")
	step["blind"] = blind.filter(bare)
	LapSpy_map_room_view.lap("map_room_view:912")
	step["passage"] = passage.filter(bare)
	LapSpy_map_room_view.lap("map_room_view:913")
	step["blind_over"] = true
	LapSpy_map_room_view.lap("map_room_view:914")
	step["blind_top"] = pieces.wall_top(wall, SpaceRead.floor_in_frame(catalogue.layout, id, catalogue.layout.frame_of(id)))
	LapSpy_map_room_view.lap("map_room_view:915")
	return step

static func shell_ends_open(catalogue: MapCatalogue, id: String, side: int, far: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:918")
	var layout: MapLayout = catalogue.layout
	LapSpy_map_room_view.lap("map_room_view:919")
	return layout.frame_of(far) != layout.frame_of(id) and layout.beside(id, side).is_empty()

static func shell_depth(catalogue: MapCatalogue, id: String, side: int) -> float:
	LapSpy_map_room_view.lap("map_room_view:922")
	var deepest: float = 0.0
	LapSpy_map_room_view.lap("map_room_view:923")
	var rows: Dictionary = WayRecords.sides(catalogue)
	LapSpy_map_room_view.lap("map_room_view:924")
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		LapSpy_map_room_view.lap("map_room_view:925")
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str((pair as Array)[0])), "faces"), str((pair as Array)[1]))
		LapSpy_map_room_view.lap("map_room_view:926")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) == side and not WayRecords.unseen(face):
			LapSpy_map_room_view.lap("map_room_view:927")
			deepest = maxf(deepest, TypedRead.num(TypedRead.dict(face, "window"), "depth"))
	LapSpy_map_room_view.lap("map_room_view:928")
	return deepest

static func shell_blind(catalogue: MapCatalogue, id: String, side: int) -> Array[Vector3]:
	LapSpy_map_room_view.lap("map_room_view:931")
	var blind: Array[Vector3] = []
	LapSpy_map_room_view.lap("map_room_view:932")
	if HouseDoor.kept_from(catalogue, WayRecords.side_row(catalogue, id, Grid.SIDES[side]), id):
		LapSpy_map_room_view.lap("map_room_view:933")
		return blind
	LapSpy_map_room_view.lap("map_room_view:934")
	var layout: MapLayout = catalogue.layout
	LapSpy_map_room_view.lap("map_room_view:935")
	var rows: Dictionary = WayRecords.sides(catalogue)
	LapSpy_map_room_view.lap("map_room_view:936")
	var ways: BakedEdges = BakedEdges.of(catalogue)
	LapSpy_map_room_view.lap("map_room_view:937")
	var pieces: SidePieces = SidePieces.of(ways)
	LapSpy_map_room_view.lap("map_room_view:938")
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		LapSpy_map_room_view.lap("map_room_view:939")
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str((pair as Array)[0])), "faces"), str((pair as Array)[1]))
		LapSpy_map_room_view.lap("map_room_view:940")
		var window: Dictionary = TypedRead.dict(face, "window")
		LapSpy_map_room_view.lap("map_room_view:941")
		var far: String = str(face.get("far", ""))
		LapSpy_map_room_view.lap("map_room_view:942")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or not TypedRead.flag(face, "exit") or WayRecords.unseen(face) \
				or not window.has("at") or not window.has("width") or not layout.room_table.has(far) or not shell_ends_open(catalogue, id, side, far):
			LapSpy_map_room_view.lap("map_room_view:944")
			continue
		LapSpy_map_room_view.lap("map_room_view:945")
		var opening := Vector3(opening_centre(layout, pieces, ways, id, id, side, window), float(window["width"]) * 0.5 + SHELL_MOUTH, float(window.get("height", 0.0)) + SHELL_MOUTH)
		LapSpy_map_room_view.lap("map_room_view:946")
		if dark_underground(catalogue, id, side, far, opening.z):
			LapSpy_map_room_view.lap("map_room_view:947")
			blind.append(opening)
	LapSpy_map_room_view.lap("map_room_view:948")
	return blind

static func room_beside(catalogue: MapCatalogue, id: String, side: int, high: float) -> bool:
	LapSpy_map_room_view.lap("map_room_view:951")
	return catalogue.layout.beside(id, side).any(func(other: String) -> bool:
		return catalogue.drawn(other) and absf(gap_at_line(catalogue.layout, id, side, other)) < high)

static func opening_centre(layout: MapLayout, pieces: SidePieces, ways: BakedEdges, id: String, across: String, side: int, window: Dictionary) -> float:
	LapSpy_map_room_view.lap("map_room_view:955")
	var mine: Vector2 = layout.rect_of(id).get_center()
	LapSpy_map_room_view.lap("map_room_view:956")
	var back: int = side if across == id else (side + 2) % 4
	LapSpy_map_room_view.lap("map_room_view:957")
	var key: String = pieces.key_of(ways, across, back) if pieces != null else ""
	LapSpy_map_room_view.lap("map_room_view:958")
	if not key.is_empty() and pieces.draws(key):
		LapSpy_map_room_view.lap("map_room_view:959")
		var middle: Vector3 = pieces.way_middle(layout, key, across, back)
		LapSpy_map_room_view.lap("map_room_view:960")
		return middle.x - mine.x * Grid.SIZE if side % 2 == 1 else middle.z + mine.y * Grid.SIZE
	LapSpy_map_room_view.lap("map_room_view:961")
	var theirs: Vector2 = layout.rect_of(across).get_center()
	LapSpy_map_room_view.lap("map_room_view:962")
	var at: Array = window["at"]
	LapSpy_map_room_view.lap("map_room_view:963")
	if side % 2 == 1:
		LapSpy_map_room_view.lap("map_room_view:964")
		return (theirs.x - mine.x) * Grid.SIZE + float(at[0]) * layout.rect_of(across).size.x
	LapSpy_map_room_view.lap("map_room_view:965")
	return -(theirs.y - mine.y) * Grid.SIZE - float(at[1]) * layout.rect_of(across).size.y

static func gate_hold(layout: MapLayout, id: String, side: int, gate: Dictionary) -> Vector3:
	LapSpy_map_room_view.lap("map_room_view:968")
	var across: String = gate["room"]
	LapSpy_map_room_view.lap("map_room_view:969")
	var mine: Vector2 = layout.rect_of(id).get_center()
	LapSpy_map_room_view.lap("map_room_view:970")
	var theirs: Vector2 = layout.rect_of(across).get_center()
	LapSpy_map_room_view.lap("map_room_view:971")
	var along: float = -(theirs.y - mine.y) * Grid.SIZE if side % 2 == 0 else (theirs.x - mine.x) * Grid.SIZE
	LapSpy_map_room_view.lap("map_room_view:972")
	var size: float = float(gate["sized"])
	LapSpy_map_room_view.lap("map_room_view:973")
	return Vector3(along, size * 0.5, layout.ground.floor_gap(across, id) + size - float(gate.get("sink", 0.0)))

static func way_well_name(direction: String) -> String:
	LapSpy_map_room_view.lap("map_room_view:976")
	return "Ascent" if direction == "up" else "Descent"

func build_vertical_exit(direction: String) -> void:
	LapSpy_map_room_view.lap("map_room_view:979")
	var well := Node3D.new()
	LapSpy_map_room_view.lap("map_room_view:980")
	well.name = way_well_name(direction)
	LapSpy_map_room_view.lap("map_room_view:981")
	var ground: Node3D = RoomGroundFrame.ground_node(self)
	LapSpy_map_room_view.lap("map_room_view:982")
	var anchor: Dictionary = anchors["exit:" + direction]
	LapSpy_map_room_view.lap("map_room_view:983")
	well.transform = WayShape.frame(direction, anchor)
	LapSpy_map_room_view.lap("map_room_view:984")
	if roof_walk != null:
		LapSpy_map_room_view.lap("map_room_view:985")
		Placement.settle(well, roof_walk.height(well.position), well.position.y)
	LapSpy_map_room_view.lap("map_room_view:986")
	ground.add_child(well)
	LapSpy_map_room_view.lap("map_room_view:987")
	var stairs := Node3D.new()
	LapSpy_map_room_view.lap("map_room_view:988")
	stairs.name = "Pieces"
	LapSpy_map_room_view.lap("map_room_view:989")
	stairs.position = -WayShape.exit_pivot(direction)
	LapSpy_map_room_view.lap("map_room_view:990")
	well.add_child(stairs)
	LapSpy_map_room_view.lap("map_room_view:991")
	if WayShape.drawn_room_end(anchor) or (anchor.has("ground_way") and not WayShape.arrow_only(anchor)):
		LapSpy_map_room_view.lap("map_room_view:992")
		stair_frames[direction] = stairs
	LapSpy_map_room_view.lap("map_room_view:993")
	if direction == "up" and BankMouth.from_room(room_build.catalogue, id):
		LapSpy_map_room_view.lap("map_room_view:994")
		return
	LapSpy_map_room_view.lap("map_room_view:995")
	var arrow: Label3D = way_arrow(direction)
	LapSpy_map_room_view.lap("map_room_view:996")
	arrow.position = WayBuilder.build(self, well, stairs, direction, anchor)
	LapSpy_map_room_view.lap("map_room_view:997")
	var head: MeshInstance3D = WayModel.head_of(self, direction)
	LapSpy_map_room_view.lap("map_room_view:998")
	var mouth: Dictionary = WayModel.mouth(self, head) if head != null else {}
	LapSpy_map_room_view.lap("map_room_view:999")
	if not mouth.is_empty():
		LapSpy_map_room_view.lap("map_room_view:1000")
		var into: Transform3D = ground.transform * well.transform * stairs.transform
		LapSpy_map_room_view.lap("map_room_view:1001")
		arrow.position = into.affine_inverse() * ((mouth["frame"] as Transform3D).origin + Vector3.UP * WayModel.ARROW_OVER_MOUTH)
	LapSpy_map_room_view.lap("map_room_view:1002")
	stairs.add_child(arrow)

func laid_out(other: String) -> bool:
	LapSpy_map_room_view.lap("map_room_view:1005")
	return _catalogue != null and _catalogue.layout.room_table.has(other)

static func way_arrow(direction: String) -> Label3D:
	LapSpy_map_room_view.lap("map_room_view:1008")
	var arrow := SteadyLabel.make("↑" if direction == "up" else "↓", Vector3.ZERO, Color(0.8, 0.78, 0.62), 18.0, 42, 0.01)
	LapSpy_map_room_view.lap("map_room_view:1009")
	arrow.name = RoomExits.WAY_ARROW + direction
	LapSpy_map_room_view.lap("map_room_view:1010")
	arrow.set_meta(&"way_arrow", true)
	LapSpy_map_room_view.lap("map_room_view:1011")
	return arrow

func natural_rock() -> bool:
	LapSpy_map_room_view.lap("map_room_view:1014")
	return built_facts.natural_ground

func buried_way(frame: Node3D) -> bool:
	LapSpy_map_room_view.lap("map_room_view:1017")
	var box := AABB()
	LapSpy_map_room_view.lap("map_room_view:1018")
	var any: bool = false
	LapSpy_map_room_view.lap("map_room_view:1019")
	for piece: Node in frame.find_children("*", "MeshInstance3D", true, false):
		LapSpy_map_room_view.lap("map_room_view:1020")
		if (piece as MeshInstance3D).mesh == null:
			LapSpy_map_room_view.lap("map_room_view:1021")
			continue
		LapSpy_map_room_view.lap("map_room_view:1022")
		var one: AABB = CeilingScript.box_in(piece as MeshInstance3D, self)
		LapSpy_map_room_view.lap("map_room_view:1023")
		box = one if not any else box.merge(one)
		LapSpy_map_room_view.lap("map_room_view:1024")
		any = true
	LapSpy_map_room_view.lap("map_room_view:1025")
	if not any:
		LapSpy_map_room_view.lap("map_room_view:1026")
		return false
	LapSpy_map_room_view.lap("map_room_view:1027")
	return box.get_center().y < DrawnGround.in_room(self, box.get_center()) - 0.15

const TREE_CROWN: float = 4.4

func face_material(leaves: bool = false, cliff: bool = false) -> ShaderMaterial:
	LapSpy_map_room_view.lap("map_room_view:1032")
	if leaves:
		LapSpy_map_room_view.lap("map_room_view:1033")
		return Palette.shade(null, kit_tint * PlantColours.calmed(FACE_LEAVES), kit_saturation, 0.0, Palette.DETAIL_NONE)
	LapSpy_map_room_view.lap("map_room_view:1034")
	if built_facts.shell_face != null:
		LapSpy_map_room_view.lap("map_room_view:1035")
		return built_facts.shell_face
	LapSpy_map_room_view.lap("map_room_view:1036")
	return LandRock.material(self, NatureKit.ROCK_TONES["cliff" if cliff else "neutral"], cliff)

static func pick_varied(rng: RandomNumberGenerator, pool: Array[String], last: String) -> String:
	LapSpy_map_room_view.lap("map_room_view:1039")
	var index: int = rng.randi() % pool.size()
	LapSpy_map_room_view.lap("map_room_view:1040")
	if pool[index] == last and pool.size() > 1:
		LapSpy_map_room_view.lap("map_room_view:1041")
		index = (index + 1 + rng.randi() % (pool.size() - 1)) % pool.size()
	LapSpy_map_room_view.lap("map_room_view:1042")
	return pool[index]

func _notification(what: int) -> void:
	LapSpy_map_room_view.lap("map_room_view:1045")
	if what != NOTIFICATION_PREDELETE:
		LapSpy_map_room_view.lap("map_room_view:1046")
		return
	LapSpy_map_room_view.lap("map_room_view:1047")
	let_followers_go()
	LapSpy_map_room_view.lap("map_room_view:1048")
	if edge_layer != null and is_instance_valid(edge_layer):
		LapSpy_map_room_view.lap("map_room_view:1049")
		edge_layer.release(self)

func floor_drawn() -> bool:
	LapSpy_map_room_view.lap("map_room_view:1052")
	if roof_walk != null:
		LapSpy_map_room_view.lap("map_room_view:1053")
		return roof_walk.walked() and is_visible_in_tree()
	LapSpy_map_room_view.lap("map_room_view:1054")
	if ground == null or not is_instance_valid(ground):
		LapSpy_map_room_view.lap("map_room_view:1055")
		return false
	LapSpy_map_room_view.lap("map_room_view:1056")
	var surface := ground.get_node_or_null(RoomAttach.GROUND_NODE) as Node3D
	LapSpy_map_room_view.lap("map_room_view:1057")
	return surface != null and surface.is_visible_in_tree()

func cell() -> Vector3i:
	LapSpy_map_room_view.lap("map_room_view:1060")
	if ground_facts.has_cell():
		LapSpy_map_room_view.lap("map_room_view:1061")
		return ground_facts.cell()
	LapSpy_map_room_view.lap("map_room_view:1062")
	if _catalogue != null and _catalogue.layout != null and _catalogue.room_table.has(id):
		LapSpy_map_room_view.lap("map_room_view:1063")
		return _catalogue.layout.cell_of(id)
	LapSpy_map_room_view.lap("map_room_view:1064")
	return Vector3i.ZERO

func face_input(frame: Transform3D) -> FaceInput:
	LapSpy_map_room_view.lap("map_room_view:1067")
	var made := FaceInput.new()
	LapSpy_map_room_view.lap("map_room_view:1068")
	made.id = id
	LapSpy_map_room_view.lap("map_room_view:1069")
	made.catalogue = _catalogue
	LapSpy_map_room_view.lap("map_room_view:1070")
	made.normals = normals
	LapSpy_map_room_view.lap("map_room_view:1071")
	made.side_steps = side_steps
	LapSpy_map_room_view.lap("map_room_view:1072")
	made.ground_facts = ground_facts
	LapSpy_map_room_view.lap("map_room_view:1073")
	made.field = CaveRoomField.of(self)
	LapSpy_map_room_view.lap("map_room_view:1074")
	made.floor_mesh = DrawnGround.floor_mesh_of(self)
	LapSpy_map_room_view.lap("map_room_view:1075")
	made.segment = frame
	LapSpy_map_room_view.lap("map_room_view:1076")
	made.piece = _piece
	LapSpy_map_room_view.lap("map_room_view:1077")
	return made

func piece_cell() -> Vector3i:
	LapSpy_map_room_view.lap("map_room_view:1080")
	return _piece.get("cell", cell())

func keyed_by_cell() -> bool:
	LapSpy_map_room_view.lap("map_room_view:1083")
	return not _piece.is_empty() or ground_facts.has_cell()

func edge_key(side: int) -> String:
	LapSpy_map_room_view.lap("map_room_view:1086")
	if not keyed_by_cell():
		LapSpy_map_room_view.lap("map_room_view:1087")
		return id + ":" + str(side)
	LapSpy_map_room_view.lap("map_room_view:1088")
	return cell_edge_key(piece_cell(), side)

static func cell_edge_key(cell: Vector3i, side: int) -> String:
	LapSpy_map_room_view.lap("map_room_view:1091")
	match side:
		0:
			LapSpy_map_room_view.lap("map_room_view:1093")
			return "v:%d:%d:%d" % [cell.x, cell.y, cell.z]
		2:
			LapSpy_map_room_view.lap("map_room_view:1095")
			return "v:%d:%d:%d" % [cell.x + 1, cell.y, cell.z]
		1:
			LapSpy_map_room_view.lap("map_room_view:1097")
			return "h:%d:%d:%d" % [cell.x, cell.y + 1, cell.z]
	LapSpy_map_room_view.lap("map_room_view:1098")
	return "h:%d:%d:%d" % [cell.x, cell.y, cell.z]

const SHADES: Array[Color] = Palette.WALL_SHADES

func shaded_material(mesh: Mesh, shade: int, tone: Color = Color.WHITE, country: bool = false) -> ShaderMaterial:
	LapSpy_map_room_view.lap("map_room_view:1103")
	var scanned: ShaderMaterial = HouseScans.piece_material(mesh)
	LapSpy_map_room_view.lap("map_room_view:1104")
	if scanned != null:
		LapSpy_map_room_view.lap("map_room_view:1105")
		return scanned
	LapSpy_map_room_view.lap("map_room_view:1106")
	var step: int = SHADES.find(Color.WHITE) if WallKits.even(CaveKit.kit_of(mesh)) else clampi(shade, 0, SHADES.size() - 1)
	LapSpy_map_room_view.lap("map_room_view:1107")
	if not _shaded.has(mesh):
		LapSpy_map_room_view.lap("map_room_view:1108")
		_shaded[mesh] = {}
	LapSpy_map_room_view.lap("map_room_view:1109")
	var known: Dictionary = _shaded[mesh]
	LapSpy_map_room_view.lap("map_room_view:1110")
	var own: bool = WallKits.own_colour(CaveKit.kit_of(mesh))
	LapSpy_map_room_view.lap("map_room_view:1111")
	var room_tint: Color = WallKits.tint_of(CaveKit.kit_of(mesh)) if own else (Palette.COUNTRY if country else kit_tint)
	LapSpy_map_room_view.lap("map_room_view:1112")
	var room_saturation: float = 1.0 if own else (Palette.SATURATION if country else kit_saturation)
	LapSpy_map_room_view.lap("map_room_view:1113")
	var key := Vector4i(room_tint.to_rgba32(), roundi(room_saturation * 1000.0), step, hash(tone) & 0x7fffffff)
	LapSpy_map_room_view.lap("map_room_view:1114")
	if not known.has(key):
		LapSpy_map_room_view.lap("map_room_view:1115")
		if not WallKits.stone_of(CaveKit.kit_of(mesh)).is_empty():
			LapSpy_map_room_view.lap("map_room_view:1116")
			known[key] = in_stone(mesh, 0, room_tint * SHADES[step] * tone, room_saturation)
			LapSpy_map_room_view.lap("map_room_view:1117")
			return known[key]
		LapSpy_map_room_view.lap("map_room_view:1118")
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		LapSpy_map_room_view.lap("map_room_view:1119")
		for surface: int in range(mesh.get_surface_count()):
			LapSpy_map_room_view.lap("map_room_view:1120")
			var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
			LapSpy_map_room_view.lap("map_room_view:1121")
			if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
				LapSpy_map_room_view.lap("map_room_view:1122")
				source = candidate
				LapSpy_map_room_view.lap("map_room_view:1123")
				break
		LapSpy_map_room_view.lap("map_room_view:1124")
		known[key] = Palette.shade(source, room_tint * SHADES[step] * tone, room_saturation)
	LapSpy_map_room_view.lap("map_room_view:1125")
	return known[key]

const OWN_COLOUR := WallKits.OWN_COLOUR

static var _shaded: Dictionary[Mesh, Dictionary] = {}

func kit_material(mesh: Mesh) -> ShaderMaterial:
	LapSpy_map_room_view.lap("map_room_view:1132")
	return kit_surface_material(mesh, 0)

func kit_surface_material(mesh: Mesh, surface: int) -> ShaderMaterial:
	LapSpy_map_room_view.lap("map_room_view:1135")
	return RoomTone.kit_surface(mesh, surface, kit_tint, kit_saturation, region)

func wall_rock(family: String) -> Color:
	LapSpy_map_room_view.lap("map_room_view:1138")
	var wall: Mesh = CaveKit.mesh("wall", family, wall_kit)
	LapSpy_map_room_view.lap("map_room_view:1139")
	if wall == null:
		LapSpy_map_room_view.lap("map_room_view:1140")
		return Color(kit_tint.r * FACE_ROCK.r, kit_tint.g * FACE_ROCK.g, kit_tint.b * FACE_ROCK.b)
	LapSpy_map_room_view.lap("map_room_view:1141")
	var own: bool = WallKits.own_colour(CaveKit.kit_of(wall))
	LapSpy_map_room_view.lap("map_room_view:1142")
	return Palette.drawn(Palette.mean_colour(wall), WallKits.tint_of(CaveKit.kit_of(wall)) if own else kit_tint, 1.0 if own else kit_saturation)

func wall_rock_material(mesh: Mesh, surface: int, family: String) -> ShaderMaterial:
	LapSpy_map_room_view.lap("map_room_view:1145")
	var stone: String = WallKits.stone_of(CaveKit.kit_of(CaveKit.mesh("wall", family, wall_kit)))
	LapSpy_map_room_view.lap("map_room_view:1146")
	if not stone.is_empty():
		LapSpy_map_room_view.lap("map_room_view:1147")
		return RockSkin.shared(wall_rock(family), stone)
	LapSpy_map_room_view.lap("map_room_view:1148")
	return Palette.as_colour(mesh, surface, wall_rock(family))

static func in_stone(mesh: Mesh, surface: int, tint: Color, saturation: float) -> ShaderMaterial:
	LapSpy_map_room_view.lap("map_room_view:1151")
	return RockSkin.shared(Palette.drawn(Palette.mean_colour(mesh, surface), tint, saturation), WallKits.stone_of(CaveKit.kit_of(mesh)))

func in_rock() -> bool:
	LapSpy_map_room_view.lap("map_room_view:1154")
	return terrain in ["TUNNEL", "CAVERN"] or sky == BakedRooms.UNDERGROUND

func build_boundary(side: int, opening: bool, door: bool, across: Dictionary, nobody: bool) -> void:
	LapSpy_map_room_view.lap("map_room_view:1157")
	var shell := Node3D.new()
	LapSpy_map_room_view.lap("map_room_view:1158")
	add_child(shell)
	LapSpy_map_room_view.lap("map_room_view:1159")
	wall_shells.append(shell)
	LapSpy_map_room_view.lap("map_room_view:1160")
	var surface := Node3D.new()
	LapSpy_map_room_view.lap("map_room_view:1161")
	shell.add_child(surface)
	LapSpy_map_room_view.lap("map_room_view:1162")
	wall_groups.append(surface)
	LapSpy_map_room_view.lap("map_room_view:1163")
	surface.set_meta("plane_center", normals[side] * Grid.SIZE / 2)
	LapSpy_map_room_view.lap("map_room_view:1164")
	if roof_walk == null and not MallornFrames.laid(id):
		LapSpy_map_room_view.lap("map_room_view:1165")
		RoomSides.build_side(self, side, opening, door, shell, surface, across, nobody)

var soil: Dictionary = {}

static func side_pieces(catalogue: MapCatalogue, room_id: String, side: int, targets: Array, present: bool,
		facts: Dictionary = {}) -> Array[Dictionary]:
	LapSpy_map_room_view.lap("map_room_view:1171")
	var layout: MapLayout = catalogue.layout
	LapSpy_map_room_view.lap("map_room_view:1172")
	var others: Array = []
	LapSpy_map_room_view.lap("map_room_view:1173")
	var opens: Array[String] = []
	LapSpy_map_room_view.lap("map_room_view:1174")
	var back: String = Grid.SIDES[(side + 2) % 4]
	LapSpy_map_room_view.lap("map_room_view:1175")
	for other: Variant in (facts["beside"] as Array if not facts.is_empty() else layout.beside(room_id, side)):
		LapSpy_map_room_view.lap("map_room_view:1176")
		var key: String = str(other)
		LapSpy_map_room_view.lap("map_room_view:1177")
		others.append([key, RectIndex.overlap(layout, room_id, key, side)])
		LapSpy_map_room_view.lap("map_room_view:1178")
		if targets.has(key):
			LapSpy_map_room_view.lap("map_room_view:1179")
			opens.append(key)
		elif room_id in catalogue.known_outgoing(key, back):
			LapSpy_map_room_view.lap("map_room_view:1181")
			opens.append(key)
	LapSpy_map_room_view.lap("map_room_view:1182")
	var way: float = NAN
	LapSpy_map_room_view.lap("map_room_view:1183")
	if present:
		LapSpy_map_room_view.lap("map_room_view:1184")
		way = float((facts if not facts.is_empty() else KnownWays.side_facts(catalogue, room_id, DiscoveryPolicy.of(catalogue))[side])["along"])
	LapSpy_map_room_view.lap("map_room_view:1185")
	var pieces: Array[Dictionary] = plan_side(RoomSpots.side_span(layout.rect_of(room_id), side), others, opens, way, MapLayout.room_scale(layout, room_id))
	LapSpy_map_room_view.lap("map_room_view:1186")
	if catalogue.field(room_id, "terrain", "") == "CITY":
		LapSpy_map_room_view.lap("map_room_view:1187")
		return SideGaps.mark(pieces, SideGaps.runs(layout, room_id, side, catalogue.drawn))
	LapSpy_map_room_view.lap("map_room_view:1188")
	return pieces

static func plan_side(span: Vector2, others: Array, opens: Array[String], way: float, scale: float) -> Array[Dictionary]:
	LapSpy_map_room_view.lap("map_room_view:1191")
	var segments: Array[Dictionary] = RoomSpots.side_runs(span, others)
	LapSpy_map_room_view.lap("map_room_view:1192")
	var pieces: Array[Dictionary] = []
	LapSpy_map_room_view.lap("map_room_view:1193")
	var way_taken: bool = is_nan(way)
	LapSpy_map_room_view.lap("map_room_view:1194")
	for run: Dictionary in segments:
		LapSpy_map_room_view.lap("map_room_view:1195")
		var from: float = run["from"]
		LapSpy_map_room_view.lap("map_room_view:1196")
		var to: float = run["to"]
		LapSpy_map_room_view.lap("map_room_view:1197")
		var rooms: Array[String] = run["rooms"]
		LapSpy_map_room_view.lap("map_room_view:1198")
		var joined: bool = false
		LapSpy_map_room_view.lap("map_room_view:1199")
		var centre: float = NAN
		LapSpy_map_room_view.lap("map_room_view:1200")
		for entry: Array in others:
			LapSpy_map_room_view.lap("map_room_view:1201")
			if not opens.has(str(entry[0])) or not rooms.has(str(entry[0])):
				LapSpy_map_room_view.lap("map_room_view:1202")
				continue
			LapSpy_map_room_view.lap("map_room_view:1203")
			joined = true
			LapSpy_map_room_view.lap("map_room_view:1204")
			var shared: Vector2 = entry[1]
			LapSpy_map_room_view.lap("map_room_view:1205")
			var middle: float = (shared.x + shared.y) * 0.5
			LapSpy_map_room_view.lap("map_room_view:1206")
			if middle >= from - RoomSpots.ALONG_EPSILON and middle <= to + RoomSpots.ALONG_EPSILON:
				LapSpy_map_room_view.lap("map_room_view:1207")
				centre = middle
				LapSpy_map_room_view.lap("map_room_view:1208")
				break
		LapSpy_map_room_view.lap("map_room_view:1209")
		var holds_way: bool = not way_taken and way >= from - RoomSpots.ALONG_EPSILON and way <= to + RoomSpots.ALONG_EPSILON
		LapSpy_map_room_view.lap("map_room_view:1210")
		if is_nan(centre) and holds_way and not joined:
			LapSpy_map_room_view.lap("map_room_view:1211")
			centre = way
		LapSpy_map_room_view.lap("map_room_view:1212")
		if is_nan(centre):
			LapSpy_map_room_view.lap("map_room_view:1213")
			split_run(pieces, from, to, rooms, scale, joined)
			LapSpy_map_room_view.lap("map_room_view:1214")
			continue
		LapSpy_map_room_view.lap("map_room_view:1215")
		var wide: float = minf(to - from, scale)
		LapSpy_map_room_view.lap("map_room_view:1216")
		centre = clampf(centre, from + wide * 0.5, to - wide * 0.5)
		LapSpy_map_room_view.lap("map_room_view:1217")
		split_run(pieces, from, centre - wide * 0.5, rooms, scale, joined)
		LapSpy_map_room_view.lap("map_room_view:1218")
		pieces.append({"from": centre - wide * 0.5, "to": centre + wide * 0.5, "rooms": rooms, "way": holds_way,
			"open": joined, "closed": false})
		LapSpy_map_room_view.lap("map_room_view:1220")
		split_run(pieces, centre + wide * 0.5, to, rooms, scale, joined)
		LapSpy_map_room_view.lap("map_room_view:1221")
		way_taken = way_taken or holds_way
	LapSpy_map_room_view.lap("map_room_view:1222")
	return pieces

static func split_run(pieces: Array[Dictionary], from: float, to: float, rooms: Array[String], scale: float,
		closed: bool) -> void:
	LapSpy_map_room_view.lap("map_room_view:1226")
	if to - from <= RoomSpots.ALONG_EPSILON:
		LapSpy_map_room_view.lap("map_room_view:1227")
		return
	LapSpy_map_room_view.lap("map_room_view:1228")
	var count: int = maxi(1, ceili((to - from) / maxf(scale, 0.01) - RoomSpots.ALONG_EPSILON))
	LapSpy_map_room_view.lap("map_room_view:1229")
	var step: float = (to - from) / count
	LapSpy_map_room_view.lap("map_room_view:1230")
	for k: int in range(count):
		LapSpy_map_room_view.lap("map_room_view:1231")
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
	LapSpy_map_room_view.lap("map_room_view:1262")
	return sundeath == SUNLESS or roof == BakedRooms.WHOLE

func build_shade() -> void:
	LapSpy_map_room_view.lap("map_room_view:1265")
	if not ceiled or sky != BakedRooms.ROOFED or open_over or has_node(SHADE):
		LapSpy_map_room_view.lap("map_room_view:1266")
		return
	LapSpy_map_room_view.lap("map_room_view:1267")
	if not takes_shade(str(_catalogue.field(id, "sundeath", "")), "" if BuildingIndex.roofless(_catalogue, id) else BakedRooms.roof_state(_catalogue, id)):
		LapSpy_map_room_view.lap("map_room_view:1268")
		return
	LapSpy_map_room_view.lap("map_room_view:1269")
	var sheet := MeshInstance3D.new()
	LapSpy_map_room_view.lap("map_room_view:1270")
	sheet.name = SHADE
	LapSpy_map_room_view.lap("map_room_view:1271")
	sheet.mesh = MaterialLibrary.shapes().plane(Vector2(Grid.SIZE, Grid.SIZE))
	LapSpy_map_room_view.lap("map_room_view:1272")
	sheet.material_override = MaterialLibrary.standard(Color.WHITE, 1.0, MaterialLibrary.CULL_OFF)
	LapSpy_map_room_view.lap("map_room_view:1273")
	sheet.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	LapSpy_map_room_view.lap("map_room_view:1274")
	DrawReach.shadow_only(sheet)
	LapSpy_map_room_view.lap("map_room_view:1275")
	sheet.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, CeilingScript.standard_edge() * wall_scale, 0.0))
	LapSpy_map_room_view.lap("map_room_view:1276")
	add_child(sheet)

func show_shade(on: bool) -> void:
	LapSpy_map_room_view.lap("map_room_view:1279")
	var sheet := get_node_or_null(SHADE) as MeshInstance3D
	LapSpy_map_room_view.lap("map_room_view:1280")
	if sheet != null:
		LapSpy_map_room_view.lap("map_room_view:1281")
		sheet.visible = on

func set_ceiling(on: bool) -> void:
	LapSpy_map_room_view.lap("map_room_view:1284")
	if not ceiled or CaveRoomField.takes_ceiling(self):
		LapSpy_map_room_view.lap("map_room_view:1285")
		return
	LapSpy_map_room_view.lap("map_room_view:1286")
	if on and model_walled.is_valid() and bool(model_walled.call(id)): on = false
	LapSpy_map_room_view.lap("map_room_view:1287")
	if on and overhead:
		LapSpy_map_room_view.lap("map_room_view:1288")
		if ceiling != null:
			LapSpy_map_room_view.lap("map_room_view:1289")
			ceiling.visible = false
		LapSpy_map_room_view.lap("map_room_view:1290")
		return
	LapSpy_map_room_view.lap("map_room_view:1291")
	if ceiling == null:
		LapSpy_map_room_view.lap("map_room_view:1292")
		if not on: return
		LapSpy_map_room_view.lap("map_room_view:1293")
		var holder: Node = get_parent()
		LapSpy_map_room_view.lap("map_room_view:1294")
		var map: MapCatalogue = holder.get("catalogue") as MapCatalogue if holder != null else null
		LapSpy_map_room_view.lap("map_room_view:1295")
		if open_over or map != null and BuildingIndex.roofless(map, id): return
		LapSpy_map_room_view.lap("map_room_view:1296")
		const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
		LapSpy_map_room_view.lap("map_room_view:1297")
		var visuals: MapOverlay = holder.get("overlay") as MapOverlay if holder != null else null
		LapSpy_map_room_view.lap("map_room_view:1298")
		ceiling = RoomCeiling.build(self, map, visuals)
		LapSpy_map_room_view.lap("map_room_view:1299")
		if sky == BakedRooms.UNDERGROUND:
			LapSpy_map_room_view.lap("map_room_view:1300")
			RenderLayers.set_rock(ceiling, true)
		LapSpy_map_room_view.lap("map_room_view:1301")
		add_child(ceiling)
	LapSpy_map_room_view.lap("map_room_view:1302")
	ceiling.visible = on
