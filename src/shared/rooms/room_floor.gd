class_name RoomFloor
extends RefCounted
const LapSpy_room_floor = preload("res://tools/lap_spy.gd")

const GROUND_TUCK: float = 0.05
const STAMP_LENGTH: int = 24
const LAVA: Color = Color(0.72, 0.24, 0.07)

var catalogue: MapCatalogue
var overlay: MapOverlay
var id: String = ""
var knowledge: WayKnowledge
var terrain: String = ""
var sky: String = ""
var tint := Color.WHITE
var indoor: bool = false
var bridge: bool = false
var miniature: bool = false
var surfaced: bool = false
var deck_front: Dictionary = {}
var road_data: Dictionary = {}
var ground_across := PackedColorArray()
var sides_known: Array[Dictionary] = []
var down_hole := Rect2()
var open_over_water: bool = false
var down_round: bool = false
var facts := RoomGroundFacts.new()
var metas: Dictionary = {}
var key: String = ""
var input: Dictionary = {}
var laid: bool = false
var dressed: bool = false
var deferring: bool = false
var shaped: bool = false

static func of(map: MapCatalogue, layers: MapOverlay, room: String, known: WayKnowledge) -> RoomFloor:
	LapSpy_room_floor.lap("room_floor:36")
	var made := RoomFloor.new()
	LapSpy_room_floor.lap("room_floor:37")
	made.catalogue = map
	LapSpy_room_floor.lap("room_floor:38")
	made.overlay = layers
	LapSpy_room_floor.lap("room_floor:39")
	made.id = room
	LapSpy_room_floor.lap("room_floor:40")
	made.knowledge = known
	LapSpy_room_floor.lap("room_floor:41")
	made.read()
	LapSpy_room_floor.lap("room_floor:42")
	made.ground()
	LapSpy_room_floor.lap("room_floor:43")
	return made

func read() -> void:
	LapSpy_room_floor.lap("room_floor:46")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:47")
	terrain = BakedRooms.word(catalogue, id, "floor_terrain")
	LapSpy_room_floor.lap("room_floor:48")
	indoor = BakedRooms.indoor(catalogue, id)
	LapSpy_room_floor.lap("room_floor:49")
	surfaced = layout.ground.surfaced(id)
	LapSpy_room_floor.lap("room_floor:50")
	sky = BakedRooms.look_sky(catalogue, id)
	LapSpy_room_floor.lap("room_floor:51")
	bridge = BakedRooms.flag(catalogue, id, "bridge")
	LapSpy_room_floor.lap("room_floor:52")
	deck_front = BakedRooms.record(catalogue, id, "waterfront_deck")
	LapSpy_room_floor.lap("room_floor:53")
	miniature = layout.realised(id)
	LapSpy_room_floor.lap("room_floor:54")
	var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	LapSpy_room_floor.lap("room_floor:55")
	tint = Color(str(patch.get("ground_color", Vocab.ground_colour(terrain))))
	LapSpy_room_floor.lap("room_floor:56")
	road_data = KnownWays.roads(catalogue, id, knowledge)
	LapSpy_room_floor.lap("room_floor:57")
	if not bridge:
		LapSpy_room_floor.lap("room_floor:58")
		ground_across = layout.ground.cell_grounds(id)
	LapSpy_room_floor.lap("room_floor:59")
	sides_known = KnownWays.side_facts(catalogue, id, knowledge)
	LapSpy_room_floor.lap("room_floor:60")
	open_over_water = TypedRead.flag(patch, "open_over_water")
	LapSpy_room_floor.lap("room_floor:61")
	var down_anchor: Dictionary = down_hole_anchor(patch)
	LapSpy_room_floor.lap("room_floor:62")
	down_hole = Rect2() if down_anchor.is_empty() else RoomSpots.hole_rect(down_anchor)
	LapSpy_room_floor.lap("room_floor:63")
	down_round = not down_anchor.is_empty() and WayShape.round_hole(down_anchor)

func down_hole_anchor(patch: Dictionary) -> Dictionary:
	LapSpy_room_floor.lap("room_floor:66")
	if not cuts_down(catalogue, id, patch) or knowledge.vertical_way_hidden(catalogue, id, "down"):
		LapSpy_room_floor.lap("room_floor:67")
		return {}
	LapSpy_room_floor.lap("room_floor:68")
	var downs: Array[String] = ["down"]
	LapSpy_room_floor.lap("room_floor:69")
	var anchor: Dictionary = (RoomAnchors.resolve(catalogue, overlay, id, downs) as Dictionary).get("exit:down", {})
	LapSpy_room_floor.lap("room_floor:70")
	if anchor.is_empty() or not WayShape.has_down_opening(anchor):
		LapSpy_room_floor.lap("room_floor:71")
		return {}
	LapSpy_room_floor.lap("room_floor:72")
	return anchor

static func cuts_down(map: MapCatalogue, room: String, patch: Dictionary) -> bool:
	LapSpy_room_floor.lap("room_floor:75")
	if not BakedRooms.visible(map, room, "down") or BakedRooms.flag(map, room, "bridge"):
		LapSpy_room_floor.lap("room_floor:76")
		return false
	LapSpy_room_floor.lap("room_floor:77")
	return not (ImportedPieces.way_head(str((patch.get("way_models", {}) as Dictionary).get("down", ""))) or space_head(map, room, "down"))

func stair_hole(patch: Dictionary) -> Rect2:
	LapSpy_room_floor.lap("room_floor:80")
	var anchor: Dictionary = down_hole_anchor(patch)
	LapSpy_room_floor.lap("room_floor:81")
	return Rect2() if anchor.is_empty() else RoomSpots.hole_rect(anchor)

static func space_head(map: MapCatalogue, room: String, direction: String) -> bool:
	LapSpy_room_floor.lap("room_floor:84")
	var layout: MapLayout = map.layout
	LapSpy_room_floor.lap("room_floor:85")
	for target: Variant in map.known_outgoing(room, direction):
		LapSpy_room_floor.lap("room_floor:86")
		var space: StringName = layout.space_of(str(target))
		LapSpy_room_floor.lap("room_floor:87")
		var front: Dictionary = layout.front_way(space)
		LapSpy_room_floor.lap("room_floor:88")
		if not str(layout.space(space).get("stairwell_model", "")).is_empty() and str(front.get("room", "")) == room \
				and str(front.get("dir", "")) == direction:
			LapSpy_room_floor.lap("room_floor:90")
			return true
	LapSpy_room_floor.lap("room_floor:91")
	return false

enum Bed { EXISTING, LAVA_FLOW, WATER, DRY }

static func bridge_bed(map: MapCatalogue, room: String) -> Bed:
	LapSpy_room_floor.lap("room_floor:96")
	if BakedRooms.flag(map, room, "over_lava"):
		LapSpy_room_floor.lap("room_floor:97")
		return Bed.LAVA_FLOW
	LapSpy_room_floor.lap("room_floor:98")
	if not BakedRooms.word(map, room, "water_under").is_empty() or FrameLandFile.land_under_deck(map.layout, room):
		LapSpy_room_floor.lap("room_floor:99")
		return Bed.EXISTING
	LapSpy_room_floor.lap("room_floor:100")
	if BakedRooms.flag(map, room, "over_water") or not BakedRooms.record(map, room, "waterfront_deck").is_empty() or not is_nan(map.layout.deck_water(room)):
		LapSpy_room_floor.lap("room_floor:101")
		return Bed.WATER
	LapSpy_room_floor.lap("room_floor:102")
	return Bed.DRY

func hollow_below() -> bool:
	LapSpy_room_floor.lap("room_floor:105")
	return indoor and sky == BakedRooms.UNDERGROUND and str(BridgeCatalogue.room(OverlayKeys.stable_key(catalogue, id)).get("below", "")).is_empty()

static func straight_span(sides: Array[int]) -> Vector2:
	LapSpy_room_floor.lap("room_floor:108")
	if sides.size() != 2 or absi(sides[0] - sides[1]) != 2:
		LapSpy_room_floor.lap("room_floor:109")
		return Vector2.ZERO
	LapSpy_room_floor.lap("room_floor:110")
	var step := Grid.OFFSETS[sides[0]]
	LapSpy_room_floor.lap("room_floor:111")
	return Vector2(absi(step.x), absi(step.y))

static func dry_span(map: MapCatalogue, room: String) -> Vector2:
	LapSpy_room_floor.lap("room_floor:114")
	if bridge_bed(map, room) != Bed.DRY or map.layout.realised(room) or not BakedRooms.word(map, room, "deck_over").is_empty():
		LapSpy_room_floor.lap("room_floor:115")
		return Vector2.ZERO
	LapSpy_room_floor.lap("room_floor:116")
	var sides: Array[int] = []
	LapSpy_room_floor.lap("room_floor:117")
	for direction: String in map.exits_of(room):
		LapSpy_room_floor.lap("room_floor:118")
		var side := Grid.SIDES.find(direction)
		LapSpy_room_floor.lap("room_floor:119")
		if side < 0:
			LapSpy_room_floor.lap("room_floor:120")
			return Vector2.ZERO
		LapSpy_room_floor.lap("room_floor:121")
		var targets := map.room_table.leads(room, direction)
		LapSpy_room_floor.lap("room_floor:122")
		if targets.size() != 1 or not targets[0] in map.layout.beside(room, side):
			LapSpy_room_floor.lap("room_floor:123")
			return Vector2.ZERO
		LapSpy_room_floor.lap("room_floor:124")
		sides.append(side)
	LapSpy_room_floor.lap("room_floor:125")
	return straight_span(sides)

static func own_ground(layout: MapLayout, room: String) -> bool:
	LapSpy_room_floor.lap("room_floor:128")
	return not layout.realised(room) or layout.ground.building_approaches.has(room) or layout.ground.on_slope(room)

static func land_edge(map: MapCatalogue, room: String) -> PackedFloat32Array:
	LapSpy_room_floor.lap("room_floor:131")
	var ground := map.layout.ground
	LapSpy_room_floor.lap("room_floor:132")
	return PackedFloat32Array() if BakedRooms.indoor(map, room) and not ground.on_slope(room) else ground.edge(room)

static func drawn_relief(map: MapCatalogue, room: String) -> Array[PackedFloat32Array]:
	LapSpy_room_floor.lap("room_floor:135")
	if BakedRooms.flag(map, room, "bridge") or not own_ground(map.layout, room):
		LapSpy_room_floor.lap("room_floor:136")
		return []
	LapSpy_room_floor.lap("room_floor:137")
	var relief: PackedFloat32Array = map.layout.ground.relief(room)
	LapSpy_room_floor.lap("room_floor:138")
	var edge: PackedFloat32Array = land_edge(map, room)
	LapSpy_room_floor.lap("room_floor:139")
	if relief.is_empty() or ReliefHeight.level(relief, edge):
		LapSpy_room_floor.lap("room_floor:140")
		return []
	LapSpy_room_floor.lap("room_floor:141")
	return [relief, edge]

func ground() -> void:
	LapSpy_room_floor.lap("room_floor:144")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:145")
	var relief_scale: float = layout.ground.relief_scale(id)
	LapSpy_room_floor.lap("room_floor:146")
	facts.relief_scale = relief_scale if relief_scale < 1.0 else 1.0
	LapSpy_room_floor.lap("room_floor:147")
	if bridge:
		LapSpy_room_floor.lap("room_floor:148")
		var bed := bridge_bed(catalogue, id)
		LapSpy_room_floor.lap("room_floor:149")
		if bed == Bed.LAVA_FLOW:
			LapSpy_room_floor.lap("room_floor:150")
			lay(LAVA, GroundKinds.TYPES["WATER"], -2.5, false)
			LapSpy_room_floor.lap("room_floor:151")
			return
		LapSpy_room_floor.lap("room_floor:152")
		if bed == Bed.EXISTING:
			LapSpy_room_floor.lap("room_floor:153")
			return
		LapSpy_room_floor.lap("room_floor:154")
		if bed == Bed.DRY and BridgeCatalogue.over_chasm(catalogue, id):
			LapSpy_room_floor.lap("room_floor:155")
			lay(Color.BLACK, GroundKinds.TYPES.get(terrain, 2), -CHASM_DROP, false)
			LapSpy_room_floor.lap("room_floor:156")
			return
		LapSpy_room_floor.lap("room_floor:157")
		if bed == Bed.DRY and hollow_below():
			LapSpy_room_floor.lap("room_floor:158")
			return
		LapSpy_room_floor.lap("room_floor:159")
		var water := bed == Bed.WATER
		LapSpy_room_floor.lap("room_floor:160")
		var level: float = layout.deck_water(id)
		LapSpy_room_floor.lap("room_floor:161")
		var deck_floor: float = layout.ground.room_floor(id)
		LapSpy_room_floor.lap("room_floor:162")
		var beside: float = water_beside(catalogue, id)
		LapSpy_room_floor.lap("room_floor:163")
		var drop: float = -DRY_BRIDGE_DROP
		LapSpy_room_floor.lap("room_floor:164")
		if not is_nan(level):
			LapSpy_room_floor.lap("room_floor:165")
			drop = level - deck_floor
		elif not deck_front.is_empty():
			LapSpy_room_floor.lap("room_floor:167")
			drop = waterfront_drop(catalogue, id)
		elif water:
			LapSpy_room_floor.lap("room_floor:169")
			drop = minf(beside - deck_floor, -BRIDGE_SHEET) if not is_nan(beside) else -BRIDGE_SHEET
		LapSpy_room_floor.lap("room_floor:170")
		var waters: Array = MapLayout.waters_under(layout, id) if water and overlay != null else []
		LapSpy_room_floor.lap("room_floor:171")
		if not waters.is_empty():
			LapSpy_room_floor.lap("room_floor:172")
			var grounds := PackedColorArray()
			LapSpy_room_floor.lap("room_floor:173")
			for south: int in range(-1, 2):
				LapSpy_room_floor.lap("room_floor:174")
				for east: int in range(-1, 2):
					LapSpy_room_floor.lap("room_floor:175")
					var blend: Array = layout.ground.blend_ground(str(waters[0]) if east == 0 and south == 0 else layout.ground.cell_room(id, east, south))
					LapSpy_room_floor.lap("room_floor:176")
					var colour: Color = blend[1] if not blend.is_empty() else Color(0.0, 0.0, 0.0, 0.0)
					LapSpy_room_floor.lap("room_floor:177")
					grounds.append(Color(0.0, 0.0, 0.0, 0.0) if blend.is_empty() \
						else Color(colour.r, colour.g, colour.b, float(int(blend[0]) + 1) + float(blend[2]) * 0.4))
			LapSpy_room_floor.lap("room_floor:179")
			var course := Vector4.ZERO
			LapSpy_room_floor.lap("room_floor:180")
			for side: int in range(4):
				LapSpy_room_floor.lap("room_floor:181")
				var other: String = layout.ground.cell_room(id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side])
				LapSpy_room_floor.lap("room_floor:182")
				if other in waters:
					LapSpy_room_floor.lap("room_floor:183")
					course[side] = 1.0 if not course_wet(catalogue, other).is_empty() else 2.0
			LapSpy_room_floor.lap("room_floor:184")
			ground_across = grounds
			LapSpy_room_floor.lap("room_floor:185")
			metas["course"] = course
			LapSpy_room_floor.lap("room_floor:186")
			var roads: Dictionary = road_data
			LapSpy_room_floor.lap("room_floor:187")
			road_data = {}
			LapSpy_room_floor.lap("room_floor:188")
			lay(layout.ground.ground_colour(str(waters[0])), GroundKinds.TYPES["WATER"], 0.0, true, drop)
			LapSpy_room_floor.lap("room_floor:189")
			road_data = roads
			LapSpy_room_floor.lap("room_floor:190")
			return
		LapSpy_room_floor.lap("room_floor:191")
		var under: Color = DECK_WATER if not deck_front.is_empty() else tint
		LapSpy_room_floor.lap("room_floor:192")
		lay(under if water else tint.darkened(0.45), GroundKinds.TYPES["WATER"] if water else GroundKinds.TYPES.get(terrain, 2), drop, false)
		LapSpy_room_floor.lap("room_floor:193")
		return
	LapSpy_room_floor.lap("room_floor:194")
	if own_ground(layout, id):
		LapSpy_room_floor.lap("room_floor:195")
		var relief: PackedFloat32Array = layout.ground.relief(id)
		LapSpy_room_floor.lap("room_floor:196")
		facts.land_edge = land_edge(catalogue, id)
		LapSpy_room_floor.lap("room_floor:197")
		if not relief.is_empty():
			LapSpy_room_floor.lap("room_floor:198")
			facts.relief = relief
			LapSpy_room_floor.lap("room_floor:199")
			shaped = true
		LapSpy_room_floor.lap("room_floor:200")
		var bridge_over: String = LandRead.under_bridge(layout, id)
		LapSpy_room_floor.lap("room_floor:201")
		metas["deck"] = null if bridge_over.is_empty() else layout.ground.room_floor(bridge_over) - layout.ground.room_floor(id)
	LapSpy_room_floor.lap("room_floor:202")
	var by_rect: Dictionary = layout.ground.ground_rects(id)
	LapSpy_room_floor.lap("room_floor:203")
	metas["ground_rects"] = null if by_rect.is_empty() else by_rect
	LapSpy_room_floor.lap("room_floor:204")
	metas["course"] = course_sides(catalogue, id) \
		if layout.ground.ground_type(id) in GroundKinds.WATER_TYPES and overlay != null and not ground_across.is_empty() else null
	LapSpy_room_floor.lap("room_floor:206")
	var pool: Vector4 = BakedRooms.vector(catalogue, id, "pool") if overlay != null and not ground_across.is_empty() else Vector4.ZERO
	LapSpy_room_floor.lap("room_floor:207")
	metas["pool"] = null if pool == Vector4.ZERO else pool
	LapSpy_room_floor.lap("room_floor:208")
	deferring = true
	LapSpy_room_floor.lap("room_floor:209")
	dressed = true
	LapSpy_room_floor.lap("room_floor:210")
	lay(tint, layout.ground.ground_type(id), 0.0, true)

func lay(colour: Color, terrain_type: int, height: float, roads: bool, lift: float = 0.0) -> void:
	LapSpy_room_floor.lap("room_floor:213")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:214")
	if height == 0.0 and roads and terrain_type < GroundKinds.TYPES["WATER"] and terrain_type != GroundKinds.TYPES["CAVERN"] \
			and sky == BakedRooms.UNDERGROUND and SpaceFloor.cave(layout, id):
		LapSpy_room_floor.lap("room_floor:216")
		terrain_type = GroundKinds.TYPES["CAVERN"]
		LapSpy_room_floor.lap("room_floor:217")
		if colour.is_equal_approx(Color(Vocab.ground_colour(terrain))):
			LapSpy_room_floor.lap("room_floor:218")
			colour = Color(Vocab.ground_colour("CAVERN"))
	LapSpy_room_floor.lap("room_floor:219")
	var params: Dictionary = {}
	LapSpy_room_floor.lap("room_floor:220")
	key = LAND if terrain_type < GroundKinds.TYPES["WATER"] else WATER
	LapSpy_room_floor.lap("room_floor:221")
	params["ground_color"] = colour
	LapSpy_room_floor.lap("room_floor:222")
	var coordinate: Vector3i = layout.cell_of(id)
	LapSpy_room_floor.lap("room_floor:223")
	params["map_origin"] = Vector2(coordinate.x, -coordinate.y) * Grid.SIZE
	LapSpy_room_floor.lap("room_floor:224")
	facts.set_cell(coordinate)
	LapSpy_room_floor.lap("room_floor:225")
	params["terrain_type"] = terrain_type
	LapSpy_room_floor.lap("room_floor:226")
	params["water_edges"] = BakedRooms.vector(catalogue, id, "water_edges")
	LapSpy_room_floor.lap("room_floor:227")
	if terrain_type >= GroundKinds.TYPES["WATER"]:
		LapSpy_room_floor.lap("room_floor:228")
		set_water(params)
		LapSpy_room_floor.lap("room_floor:229")
		if terrain_type in GroundKinds.WATER_TYPES and height == 0.0:
			LapSpy_room_floor.lap("room_floor:230")
			params["land_cells"] = land_cells(catalogue, id)
	elif shallows_round(ground_across):
		LapSpy_room_floor.lap("room_floor:232")
		set_corner_flows(params, catalogue, id)
	LapSpy_room_floor.lap("room_floor:233")
	var lit_shallows: bool = terrain_type == GroundKinds.TYPES["SHALLOW"] and height == 0.0 and not facts.has_relief()
	LapSpy_room_floor.lap("room_floor:234")
	if (terrain_type in GroundKinds.WATER_TYPES or lit_shallows) and height == 0.0:
		LapSpy_room_floor.lap("room_floor:235")
		params["bank_lit"] = lit_shallows
		LapSpy_room_floor.lap("room_floor:236")
		var bank: Dictionary = bank_profile(catalogue, id, ground_across)
		LapSpy_room_floor.lap("room_floor:237")
		var slopes: Array = bank["slopes"]
		LapSpy_room_floor.lap("room_floor:238")
		var shades: Array = bank["shades"]
		LapSpy_room_floor.lap("room_floor:239")
		params["bank_slopes"] = slopes[0]
		LapSpy_room_floor.lap("room_floor:240")
		params["bank_slope_ends"] = PackedVector4Array([slopes[1], slopes[2]])
		LapSpy_room_floor.lap("room_floor:241")
		params["bank_shades"] = shades[0]
		LapSpy_room_floor.lap("room_floor:242")
		params["bank_shade_ends"] = PackedVector4Array([shades[1], shades[2]])
	LapSpy_room_floor.lap("room_floor:243")
	var widths := Vector4.ZERO
	LapSpy_room_floor.lap("room_floor:244")
	var edges := Vector4.ZERO
	LapSpy_room_floor.lap("room_floor:245")
	var styles := Vector4.ZERO
	LapSpy_room_floor.lap("room_floor:246")
	var partner_styles := Vector4(-1.0, -1.0, -1.0, -1.0)
	LapSpy_room_floor.lap("room_floor:247")
	for side: int in range(4):
		LapSpy_room_floor.lap("room_floor:248")
		var road: Dictionary = road_data.get(BakedRooms.SIDES[side], {}) if roads else {}
		LapSpy_room_floor.lap("room_floor:249")
		if road.is_empty(): continue
		LapSpy_room_floor.lap("room_floor:250")
		widths[side] = float(road["width"])
		LapSpy_room_floor.lap("room_floor:251")
		edges[side] = float(road["edge_width"])
		LapSpy_room_floor.lap("room_floor:252")
		styles[side] = float(RoadLines.STYLE_IDS[road["style"]])
		LapSpy_room_floor.lap("room_floor:253")
		partner_styles[side] = float(RoadLines.STYLE_IDS[road.get("partner_style", road["style"])])
	LapSpy_room_floor.lap("room_floor:254")
	var dims: Vector2 = layout.dims_of(id)
	LapSpy_room_floor.lap("room_floor:255")
	var offsets := Vector4.ZERO
	LapSpy_room_floor.lap("room_floor:256")
	for side: int in range(4):
		LapSpy_room_floor.lap("room_floor:257")
		if widths[side] <= 0.0:
			LapSpy_room_floor.lap("room_floor:258")
			continue
		LapSpy_room_floor.lap("room_floor:259")
		var said: Dictionary = road_data.get(BakedRooms.SIDES[side], {})
		LapSpy_room_floor.lap("room_floor:260")
		if said.has("offset"):
			LapSpy_room_floor.lap("room_floor:261")
			offsets[side] = float(said["offset"])
			LapSpy_room_floor.lap("room_floor:262")
			continue
		LapSpy_room_floor.lap("room_floor:263")
		var leaves: Dictionary = RoadLines.road_leaves(catalogue, id, side, sides_known[side])
		LapSpy_room_floor.lap("room_floor:264")
		offsets[side] = leaves["offset"]
		LapSpy_room_floor.lap("room_floor:265")
		edges[side] = minf(edges[side], float(leaves["room"]) * Grid.SIZE)
	LapSpy_room_floor.lap("room_floor:266")
	params["road_widths"] = widths
	LapSpy_room_floor.lap("room_floor:267")
	params["edge_widths"] = edges
	LapSpy_room_floor.lap("room_floor:268")
	params["road_styles"] = styles
	LapSpy_room_floor.lap("room_floor:269")
	params["road_partner_styles"] = partner_styles
	LapSpy_room_floor.lap("room_floor:270")
	var lines: Dictionary = RoadLines.road_record(widths, edges, styles, offsets, dims)
	LapSpy_room_floor.lap("room_floor:271")
	if not lines.is_empty(): lines["scale"] = dims * facts.relief_scale
	LapSpy_room_floor.lap("room_floor:272")
	facts.road_lines = lines
	LapSpy_room_floor.lap("room_floor:273")
	var middle: Vector3 = RectIndex.size_offset(layout, id)
	LapSpy_room_floor.lap("room_floor:274")
	if dims != Vector2.ONE or middle != Vector3.ZERO or offsets != Vector4.ZERO:
		LapSpy_room_floor.lap("room_floor:275")
		params["room_scale"] = dims
		LapSpy_room_floor.lap("room_floor:276")
		params["map_origin"] = Vector2(coordinate.x, -coordinate.y) * Grid.SIZE + Vector2(middle.x, middle.z)
		LapSpy_room_floor.lap("room_floor:277")
		params["road_offsets"] = offsets
	LapSpy_room_floor.lap("room_floor:278")
	if height == 0.0 and roads:
		LapSpy_room_floor.lap("room_floor:279")
		var spans: Array = layout.ground.land_spans(id)
		LapSpy_room_floor.lap("room_floor:280")
		facts.set_land_spans(spans)
		LapSpy_room_floor.lap("room_floor:281")
		var sides := Vector4.ZERO
		LapSpy_room_floor.lap("room_floor:282")
		for side: int in range(4):
			LapSpy_room_floor.lap("room_floor:283")
			sides[side] = 0.0 if (spans[side] as Array).is_empty() else 1.0
		LapSpy_room_floor.lap("room_floor:284")
		params["land_sides"] = sides
		LapSpy_room_floor.lap("room_floor:285")
		if sides != Vector4.ZERO:
			LapSpy_room_floor.lap("room_floor:286")
			params["land_spanned"] = true
			LapSpy_room_floor.lap("room_floor:287")
			params["land_spans"] = RoadLines.span_vectors(spans)
	LapSpy_room_floor.lap("room_floor:288")
	if height == 0.0 and roads and not ground_across.is_empty():
		LapSpy_room_floor.lap("room_floor:289")
		params["cell_blend"] = true
		LapSpy_room_floor.lap("room_floor:290")
		params["cell_grounds"] = ground_across
		LapSpy_room_floor.lap("room_floor:291")
		params["water_near"] = water_round(ground_across)
		LapSpy_room_floor.lap("room_floor:292")
		params["course"] = meta("course", Vector4.ZERO)
		LapSpy_room_floor.lap("room_floor:293")
		params["pool"] = meta("pool", Vector4.ZERO)
		LapSpy_room_floor.lap("room_floor:294")
		if layout.ground.world_grid(id):
			LapSpy_room_floor.lap("room_floor:295")
			var shift: Vector3 = RectIndex.size_offset(layout, id)
			LapSpy_room_floor.lap("room_floor:296")
			params["world_grid"] = true
			LapSpy_room_floor.lap("room_floor:297")
			params["grid_shift"] = Vector2(shift.x, shift.z)
		LapSpy_room_floor.lap("room_floor:298")
		var by_rect: Dictionary = meta("ground_rects", {})
		LapSpy_room_floor.lap("room_floor:299")
		if not by_rect.is_empty():
			LapSpy_room_floor.lap("room_floor:300")
			var rects: Array[Vector4] = by_rect["rects"]
			LapSpy_room_floor.lap("room_floor:301")
			var grounds: PackedColorArray = by_rect["grounds"]
			LapSpy_room_floor.lap("room_floor:302")
			var padded_rects := PackedVector4Array()
			LapSpy_room_floor.lap("room_floor:303")
			var padded_grounds := PackedColorArray()
			LapSpy_room_floor.lap("room_floor:304")
			for k: int in range(GroundKinds.GROUND_RECTS):
				LapSpy_room_floor.lap("room_floor:305")
				padded_rects.append(rects[k] if k < rects.size() else Vector4.ZERO)
				LapSpy_room_floor.lap("room_floor:306")
				padded_grounds.append(grounds[k] if k < grounds.size() else Color(0.0, 0.0, 0.0, 0.0))
			LapSpy_room_floor.lap("room_floor:307")
			params["rect_count"] = rects.size()
			LapSpy_room_floor.lap("room_floor:308")
			params["ground_rects"] = padded_rects
			LapSpy_room_floor.lap("room_floor:309")
			params["rect_grounds"] = padded_grounds
	LapSpy_room_floor.lap("room_floor:310")
	var relief: PackedFloat32Array = facts.relief
	LapSpy_room_floor.lap("room_floor:311")
	if surfaced and terrain_type < GroundKinds.TYPES["WATER"]:
		LapSpy_room_floor.lap("room_floor:312")
		return
	LapSpy_room_floor.lap("room_floor:313")
	laid = true
	LapSpy_room_floor.lap("room_floor:314")
	input = {"params": params, "lift": lift,
		"hidden": surfaced or (terrain_type >= GroundKinds.TYPES["WATER"] and FrameLandFile.sheet_room(layout, id))}
	LapSpy_room_floor.lap("room_floor:316")
	var holes: Array[Rect2] = []
	LapSpy_room_floor.lap("room_floor:317")
	if height == 0.0:
		LapSpy_room_floor.lap("room_floor:318")
		holes = inner_floors(catalogue, id, knowledge)
		LapSpy_room_floor.lap("room_floor:319")
		if open_over_water:
			LapSpy_room_floor.lap("room_floor:320")
			var frame: StringName = layout.frame_of(id)
			LapSpy_room_floor.lap("room_floor:321")
			var street := layout.rect_in(id, frame)
			LapSpy_room_floor.lap("room_floor:322")
			for below: String in layout.taken_by(street, frame, layout.storey_of(id) - 1):
				LapSpy_room_floor.lap("room_floor:323")
				if BakedRooms.water_terrain(catalogue, below) in Vocab.terrain("water"):
					LapSpy_room_floor.lap("room_floor:324")
					holes.append(water_cut(street, layout.rect_in(below, frame)))
		LapSpy_room_floor.lap("room_floor:325")
		if down_hole.has_area():
			LapSpy_room_floor.lap("room_floor:326")
			holes.append(down_hole)
	LapSpy_room_floor.lap("room_floor:327")
	if height == 0.0 and not relief.is_empty():
		LapSpy_room_floor.lap("room_floor:328")
		input["relief"] = relief
		LapSpy_room_floor.lap("room_floor:329")
		input["holes"] = holes
		LapSpy_room_floor.lap("room_floor:330")
		input["edge"] = facts.land_edge
		LapSpy_room_floor.lap("room_floor:331")
		input["raises"] = raise_controls(catalogue, id) if relief.size() >= ReliefMaths.LIFT_AT + 9 else PackedFloat32Array()
		LapSpy_room_floor.lap("room_floor:332")
		if not ElevationRead.whole_cells(layout, id):
			LapSpy_room_floor.lap("room_floor:333")
			input["scale"] = Vector3(1.0 + FLOOR_SKIRT / (8.0 * maxf(dims.x, 0.01)), 1.0, 1.0 + FLOOR_SKIRT / (8.0 * maxf(dims.y, 0.01)))
		LapSpy_room_floor.lap("room_floor:334")
		params["relief_in_uv2"] = relief.size() >= ReliefMaths.LIFT_AT + 9 or not facts.land_edge.is_empty()
	else:
		LapSpy_room_floor.lap("room_floor:336")
		var rectangles: Array[Rect2] = floor_without(holes)
		LapSpy_room_floor.lap("room_floor:337")
		if not ElevationRead.whole_cells(layout, id):
			LapSpy_room_floor.lap("room_floor:338")
			rectangles = with_skirt(rectangles, dims)
		LapSpy_room_floor.lap("room_floor:339")
		input["rectangles"] = rectangles
		LapSpy_room_floor.lap("room_floor:340")
		input["height"] = height
		LapSpy_room_floor.lap("room_floor:341")
		if height == 0.0 and down_round and down_hole.has_area():
			LapSpy_room_floor.lap("room_floor:342")
			input["round_holes"] = [down_hole]

func stamp() -> String:
	LapSpy_room_floor.lap("room_floor:345")
	var context := HashingContext.new()
	LapSpy_room_floor.lap("room_floor:346")
	context.start(HashingContext.HASH_SHA256)
	LapSpy_room_floor.lap("room_floor:347")
	context.update(var_to_bytes([key, input]))
	LapSpy_room_floor.lap("room_floor:348")
	return context.finish().hex_encode().substr(0, STAMP_LENGTH)

func produce() -> RoomSink:
	LapSpy_room_floor.lap("room_floor:351")
	var sink := RoomSink.new(id)
	LapSpy_room_floor.lap("room_floor:352")
	sink.frame = String(catalogue.layout.frame_of(id))
	LapSpy_room_floor.lap("room_floor:353")
	sink.storey = catalogue.layout.storey_of(id)
	LapSpy_room_floor.lap("room_floor:354")
	var cell: Vector3i = catalogue.layout.cell_of(id)
	LapSpy_room_floor.lap("room_floor:355")
	sink.cell = Vector2i(cell.x, cell.y)
	LapSpy_room_floor.lap("room_floor:356")
	if laid:
		LapSpy_room_floor.lap("room_floor:357")
		GroundProducer.produce(sink, key, input)
	LapSpy_room_floor.lap("room_floor:358")
	return sink

func set_water(params: Dictionary) -> void:
	LapSpy_room_floor.lap("room_floor:361")
	params["flow_direction"] = WaterRead.flow(catalogue, id)
	LapSpy_room_floor.lap("room_floor:362")
	set_corner_flows(params, catalogue, id)
	LapSpy_room_floor.lap("room_floor:363")
	params["edge_kinds"] = BakedRooms.vector(catalogue, id, "water_kinds")
	LapSpy_room_floor.lap("room_floor:364")
	params["marsh"] = catalogue.layout.ground.marshiness(id)
	LapSpy_room_floor.lap("room_floor:365")
	if GroundKinds.TYPES.get(terrain, 0) in GroundKinds.WATER_TYPES:
		LapSpy_room_floor.lap("room_floor:366")
		params["quay_corners"] = quay_corners()
		LapSpy_room_floor.lap("room_floor:367")
		set_sea(params)
	LapSpy_room_floor.lap("room_floor:368")
	params["caustics"] = 1.0 if sky == BakedRooms.OPEN else 0.25

func set_sea(params: Dictionary) -> void:
	LapSpy_room_floor.lap("room_floor:371")
	var own: bool = sea_look(catalogue, id, overlay, sky)
	LapSpy_room_floor.lap("room_floor:372")
	var codes: Array[float] = []
	LapSpy_room_floor.lap("room_floor:373")
	var any: bool = own
	LapSpy_room_floor.lap("room_floor:374")
	for south: int in [-1, 0, 1]:
		LapSpy_room_floor.lap("room_floor:375")
		for east: int in [-1, 0, 1]:
			LapSpy_room_floor.lap("room_floor:376")
			if east == 0 and south == 0:
				LapSpy_room_floor.lap("room_floor:377")
				continue
			LapSpy_room_floor.lap("room_floor:378")
			var code: float = sea_code(catalogue, overlay, catalogue.layout.ground.cell_room(id, east, south))
			LapSpy_room_floor.lap("room_floor:379")
			codes.append(code)
			LapSpy_room_floor.lap("room_floor:380")
			any = any or code == 1.0
	LapSpy_room_floor.lap("room_floor:381")
	params["open_sea"] = 1.0 if own else 0.0
	LapSpy_room_floor.lap("room_floor:382")
	params["sea_ring_a"] = Vector4(codes[0], codes[1], codes[2], codes[3])
	LapSpy_room_floor.lap("room_floor:383")
	params["sea_ring_b"] = Vector4(codes[4], codes[5], codes[6], codes[7])
	LapSpy_room_floor.lap("room_floor:384")
	if any:
		LapSpy_room_floor.lap("room_floor:385")
		params["sea_color"] = SEA_COLOUR

static func set_corner_flows(params: Dictionary, map: MapCatalogue, room: String) -> void:
	LapSpy_room_floor.lap("room_floor:388")
	var corners: Array[Vector2] = WaterRead.corners(map, room) if WaterRead.field(map).has(room) else water_corners(map, room)
	LapSpy_room_floor.lap("room_floor:389")
	params["flow_north"] = Vector4(corners[0].x, corners[0].y, corners[1].x, corners[1].y)
	LapSpy_room_floor.lap("room_floor:390")
	params["flow_south"] = Vector4(corners[2].x, corners[2].y, corners[3].x, corners[3].y)

func quay_corners() -> Vector4:
	LapSpy_room_floor.lap("room_floor:393")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:394")
	var result := Vector4.ZERO
	LapSpy_room_floor.lap("room_floor:395")
	var edges: Vector4 = BakedRooms.vector(catalogue, id, "water_beside")
	LapSpy_room_floor.lap("room_floor:396")
	var rect: Rect2 = layout.rect_of(id)
	LapSpy_room_floor.lap("room_floor:397")
	var frame: StringName = layout.frame_of(id)
	LapSpy_room_floor.lap("room_floor:398")
	var storey: int = layout.storey_of(id)
	LapSpy_room_floor.lap("room_floor:399")
	var corners: Array[Vector2i] = [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	LapSpy_room_floor.lap("room_floor:400")
	for k: int in range(4):
		LapSpy_room_floor.lap("room_floor:401")
		var corner: Vector2i = corners[k]
		LapSpy_room_floor.lap("room_floor:402")
		if edges[0 if corner.x < 0 else 2] < 0.5 or edges[1 if corner.y > 0 else 3] < 0.5:
			LapSpy_room_floor.lap("room_floor:403")
			continue
		LapSpy_room_floor.lap("room_floor:404")
		var point := Vector2(rect.end.x if corner.x > 0 else rect.position.x, rect.end.y if corner.y > 0 else rect.position.y) \
			+ Vector2(corner) * ElevationRead.PROBE
		LapSpy_room_floor.lap("room_floor:406")
		var holders: Array = ElevationRead.rooms_holding(layout, frame, storey, point)
		LapSpy_room_floor.lap("room_floor:407")
		if holders.is_empty() and frame == MapLayout.WORLD and layout.covered(frame, RectIndex.cell_at(point, storey)):
			LapSpy_room_floor.lap("room_floor:408")
			result[k] = 1.0
			LapSpy_room_floor.lap("room_floor:409")
			continue
		LapSpy_room_floor.lap("room_floor:410")
		for other: Variant in holders:
			LapSpy_room_floor.lap("room_floor:411")
			if BakedRooms.water_terrain(catalogue, str(other)) in Vocab.terrain("water_and_under"):
				LapSpy_room_floor.lap("room_floor:412")
				continue
			LapSpy_room_floor.lap("room_floor:413")
			var blends: bool = int(GroundKinds.TYPES.get(BakedRooms.water_terrain(catalogue, str(other), "FIELD"), 0)) in GroundKinds.BLENDED_TYPES
			LapSpy_room_floor.lap("room_floor:414")
			if ground_across.size() == 9:
				LapSpy_room_floor.lap("room_floor:415")
				blends = ground_across[[0, 2, 8, 6][k]].a >= 0.5
			LapSpy_room_floor.lap("room_floor:416")
			if not blends:
				LapSpy_room_floor.lap("room_floor:417")
				result[k] = 1.0
	LapSpy_room_floor.lap("room_floor:418")
	return result

func meta(name: String, missing: Variant) -> Variant:
	LapSpy_room_floor.lap("room_floor:421")
	var held: Variant = metas.get(name)
	LapSpy_room_floor.lap("room_floor:422")
	return missing if held == null else held

const LAND: String = GroundProducer.LAND
const WATER: String = GroundProducer.WATER
const WATERFRONT_DROP: float = GroundKinds.SEA_DROP
const DECK_WATER: Color = Color("425154")
const DRY_BRIDGE_DROP: float = 4.5
const CHASM_DROP: float = 14.0
const BRIDGE_SHEET: float = 0.6
const NATURAL_LAND: Array[String] = ["FIELD", "FOREST", "BRUSH", "HILLS", "MOUNTAINS", "ROAD"]
const MARSH_STREAM: float = 0.6
const SEA_COLOUR: Color = GroundKinds.SEA_COLOUR
const FLOOR_SKIRT: float = 0.06
const INNER_LEVEL: float = 0.5

static func waterfront_drop(catalogue: MapCatalogue, id: String) -> float:
	LapSpy_room_floor.lap("room_floor:438")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:439")
	var frame: StringName = layout.frame_of(id)
	LapSpy_room_floor.lap("room_floor:440")
	if frame == MapLayout.WORLD:
		LapSpy_room_floor.lap("room_floor:441")
		var beside: float = water_beside(catalogue, id)
		LapSpy_room_floor.lap("room_floor:442")
		if not is_nan(beside):
			LapSpy_room_floor.lap("room_floor:443")
			return minf(beside - layout.ground.room_floor(id), -BRIDGE_SHEET)
		LapSpy_room_floor.lap("room_floor:444")
		return -WATERFRONT_DROP
	LapSpy_room_floor.lap("room_floor:445")
	var level: float = SeaRead.of_room(catalogue.layout, id)
	LapSpy_room_floor.lap("room_floor:446")
	if not is_nan(level):
		LapSpy_room_floor.lap("room_floor:447")
		return minf(level - SpaceRead.floor_in_frame(layout, id, frame), -BRIDGE_SHEET)
	LapSpy_room_floor.lap("room_floor:448")
	return -WATERFRONT_DROP

static func water_beside(catalogue: MapCatalogue, id: String) -> float:
	LapSpy_room_floor.lap("room_floor:451")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:452")
	var total: float = 0.0
	LapSpy_room_floor.lap("room_floor:453")
	var count: int = 0
	LapSpy_room_floor.lap("room_floor:454")
	for side: int in range(4):
		LapSpy_room_floor.lap("room_floor:455")
		for other: String in layout.beside(id, side):
			LapSpy_room_floor.lap("room_floor:456")
			if BakedRooms.water_terrain(catalogue, other) in Vocab.terrain("water"):
				LapSpy_room_floor.lap("room_floor:457")
				total += layout.ground.room_floor(other)
				LapSpy_room_floor.lap("room_floor:458")
				count += 1
				LapSpy_room_floor.lap("room_floor:459")
				break
	LapSpy_room_floor.lap("room_floor:460")
	return total / count if count > 0 else NAN

static func land_cells(catalogue: MapCatalogue, id: String) -> int:
	LapSpy_room_floor.lap("room_floor:463")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:464")
	if not ElevationRead.by_cell(layout, id):
		LapSpy_room_floor.lap("room_floor:465")
		return 0
	LapSpy_room_floor.lap("room_floor:466")
	var in_rock: bool = layout.frame_of(id) != MapLayout.WORLD and BakedRooms.look_sky(catalogue, id) == BakedRooms.UNDERGROUND
	LapSpy_room_floor.lap("room_floor:467")
	var bits: int = 0
	LapSpy_room_floor.lap("room_floor:468")
	for south: int in range(-1, 2):
		LapSpy_room_floor.lap("room_floor:469")
		for east: int in range(-1, 2):
			LapSpy_room_floor.lap("room_floor:470")
			if east == 0 and south == 0:
				LapSpy_room_floor.lap("room_floor:471")
				continue
			LapSpy_room_floor.lap("room_floor:472")
			var other: String = layout.ground.cell_room(id, east, south)
			LapSpy_room_floor.lap("room_floor:473")
			var natural: bool = not other.is_empty() and BakedRooms.water_terrain(catalogue, other, "FIELD") in NATURAL_LAND \
				and not layout.built_or_dug(other)
			LapSpy_room_floor.lap("room_floor:475")
			if other.is_empty() and not in_rock:
				LapSpy_room_floor.lap("room_floor:476")
				natural = layout.frame_of(id) != MapLayout.WORLD or LandClasses.is_land(LandRead.land_kind(layout, layout.around_cell(id, east, -south)))
			LapSpy_room_floor.lap("room_floor:477")
			if natural:
				LapSpy_room_floor.lap("room_floor:478")
				bits |= 1 << ((south + 1) * 3 + east + 1)
	LapSpy_room_floor.lap("room_floor:479")
	return bits

static func bank_profile(catalogue: MapCatalogue, id: String, cells: PackedColorArray) -> Dictionary:
	LapSpy_room_floor.lap("room_floor:482")
	var slopes: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	LapSpy_room_floor.lap("room_floor:483")
	var shades: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	LapSpy_room_floor.lap("room_floor:484")
	var result: Dictionary = {"slopes": slopes, "shades": shades}
	LapSpy_room_floor.lap("room_floor:485")
	if cells.size() != 9:
		LapSpy_room_floor.lap("room_floor:486")
		return result
	LapSpy_room_floor.lap("room_floor:487")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:488")
	for side: int in range(4):
		LapSpy_room_floor.lap("room_floor:489")
		var across: Color = cells[[3, 1, 5, 7][side]]
		LapSpy_room_floor.lap("room_floor:490")
		if across.a < 0.5 or int(across.a + 0.5) - 1 in GroundKinds.WATER_TYPES:
			LapSpy_room_floor.lap("room_floor:491")
			continue
		LapSpy_room_floor.lap("room_floor:492")
		var other: String = LandRead.facing_in(layout, id, layout.beside(id, side))
		LapSpy_room_floor.lap("room_floor:493")
		if other.is_empty():
			LapSpy_room_floor.lap("room_floor:494")
			continue
		LapSpy_room_floor.lap("room_floor:495")
		if not ElevationRead.whole_cells(layout, other) or layout.dims_of(other) != Vector2.ONE:
			LapSpy_room_floor.lap("room_floor:496")
			var controls: PackedFloat32Array = catalogue.layout.ground.controls(other)
			LapSpy_room_floor.lap("room_floor:497")
			if controls.size() >= 5:
				LapSpy_room_floor.lap("room_floor:498")
				var rise: float = -controls[1 + (side + 2) % 4] / (Grid.SIZE * 0.5)
				LapSpy_room_floor.lap("room_floor:499")
				for k: int in range(3):
					LapSpy_room_floor.lap("room_floor:500")
					slopes[k][side] = rise
			LapSpy_room_floor.lap("room_floor:501")
			continue
		LapSpy_room_floor.lap("room_floor:502")
		var relief: PackedFloat32Array = catalogue.layout.ground.relief(other)
		LapSpy_room_floor.lap("room_floor:503")
		var outward: Vector2 = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)][(side + 2) % 4]
		LapSpy_room_floor.lap("room_floor:504")
		var along: Vector2 = Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
		LapSpy_room_floor.lap("room_floor:505")
		if GroundHeight.room_on_grid(layout, other):
			LapSpy_room_floor.lap("room_floor:506")
			var grid: PackedFloat32Array = catalogue.layout.ground.edge(other)
			LapSpy_room_floor.lap("room_floor:507")
			if grid.size() == ReliefMaths.GRID_SIZE:
				LapSpy_room_floor.lap("room_floor:508")
				for k: int in range(3):
					LapSpy_room_floor.lap("room_floor:509")
					var at: Vector2 = outward * Grid.SIZE * 0.5 + along * [0.0, -8.0, 8.0][k]
					LapSpy_room_floor.lap("room_floor:510")
					slopes[k][side] = (GroundHeight.grid_edge_at(grid, at - outward * ReliefMaths.RELIEF_STEP)
						- GroundHeight.grid_edge_at(grid, at + outward * ReliefMaths.RELIEF_STEP)) / (2.0 * ReliefMaths.RELIEF_STEP)
					LapSpy_room_floor.lap("room_floor:512")
					shades[k][side] = GroundHeight.grid_edge_at(grid, at)
			LapSpy_room_floor.lap("room_floor:513")
			continue
		LapSpy_room_floor.lap("room_floor:514")
		if relief.is_empty():
			LapSpy_room_floor.lap("room_floor:515")
			continue
		LapSpy_room_floor.lap("room_floor:516")
		var lifted: bool = relief.size() >= ReliefMaths.LIFT_AT + 9
		LapSpy_room_floor.lap("room_floor:517")
		var standing: float = relief[ReliefMaths.LIFT_AT + 9] if relief.size() > ReliefMaths.LIFT_AT + 9 else 0.0
		LapSpy_room_floor.lap("room_floor:518")
		var raises: PackedFloat32Array = raise_controls(catalogue, other) if lifted else PackedFloat32Array()
		LapSpy_room_floor.lap("room_floor:519")
		for k: int in range(3):
			LapSpy_room_floor.lap("room_floor:520")
			var at: Vector2 = outward * Grid.SIZE * 0.5 + along * [0.0, -8.0, 8.0][k]
			LapSpy_room_floor.lap("room_floor:521")
			var inside: float = GroundHeight.room_relief_at(relief, at - outward * ReliefMaths.RELIEF_STEP)
			LapSpy_room_floor.lap("room_floor:522")
			var beyond: float = GroundHeight.room_relief_at(relief, at + outward * ReliefMaths.RELIEF_STEP)
			LapSpy_room_floor.lap("room_floor:523")
			slopes[k][side] = (inside - beyond) / (2.0 * ReliefMaths.RELIEF_STEP)
			LapSpy_room_floor.lap("room_floor:524")
			var height: float = GroundHeight.room_relief_at(relief, at)
			LapSpy_room_floor.lap("room_floor:525")
			if lifted:
				LapSpy_room_floor.lap("room_floor:526")
				height = height - GroundHeight.room_lift_at(relief, at) + GroundProducer.raise_shade(standing, raises, at)
			LapSpy_room_floor.lap("room_floor:527")
			shades[k][side] = height
	LapSpy_room_floor.lap("room_floor:528")
	return result

static func water_round(cells: PackedColorArray) -> bool:
	LapSpy_room_floor.lap("room_floor:531")
	for cell: Color in cells:
		LapSpy_room_floor.lap("room_floor:532")
		if cell.a >= 0.5 and int(cell.a + 0.5) - 1 in GroundKinds.WATER_TYPES:
			LapSpy_room_floor.lap("room_floor:533")
			return true
	LapSpy_room_floor.lap("room_floor:534")
	return false

static func shallows_round(cells: PackedColorArray) -> bool:
	LapSpy_room_floor.lap("room_floor:537")
	for cell: Color in cells:
		LapSpy_room_floor.lap("room_floor:538")
		if cell.a >= 0.5 and int(cell.a + 0.5) - 1 == GroundKinds.TYPES["SHALLOW"]:
			LapSpy_room_floor.lap("room_floor:539")
			return true
	LapSpy_room_floor.lap("room_floor:540")
	return false

static func course_through(kinds: PackedInt32Array) -> Array[int]:
	LapSpy_room_floor.lap("room_floor:543")
	var wet: Array[int] = []
	LapSpy_room_floor.lap("room_floor:544")
	if kinds.size() != 9 or not kinds[4] in GroundKinds.WATER_TYPES:
		LapSpy_room_floor.lap("room_floor:545")
		return wet
	LapSpy_room_floor.lap("room_floor:546")
	var land: bool = false
	LapSpy_room_floor.lap("room_floor:547")
	for side: int in range(4):
		LapSpy_room_floor.lap("room_floor:548")
		var across: int = kinds[[3, 1, 5, 7][side]]
		LapSpy_room_floor.lap("room_floor:549")
		if across in BakedRooms.COURSE_WET:
			LapSpy_room_floor.lap("room_floor:550")
			wet.append(side)
		elif across in GroundKinds.LAND_TYPES:
			LapSpy_room_floor.lap("room_floor:552")
			land = true
	LapSpy_room_floor.lap("room_floor:553")
	if not land or wet.size() < 2 or wet.size() > 3:
		LapSpy_room_floor.lap("room_floor:554")
		wet.clear()
		LapSpy_room_floor.lap("room_floor:555")
		return wet
	LapSpy_room_floor.lap("room_floor:556")
	for side: int in wet:
		LapSpy_room_floor.lap("room_floor:557")
		var next: int = (side + 1) % 4
		LapSpy_room_floor.lap("room_floor:558")
		if next in wet and kinds[[0, 2, 8, 6][side]] in BakedRooms.COURSE_WET:
			LapSpy_room_floor.lap("room_floor:559")
			wet.clear()
			LapSpy_room_floor.lap("room_floor:560")
			return wet
	LapSpy_room_floor.lap("room_floor:561")
	return wet

static func course_wet(catalogue: MapCatalogue, id: String, kinds: PackedInt32Array = PackedInt32Array()) -> Array[int]:
	LapSpy_room_floor.lap("room_floor:564")
	if kinds.is_empty():
		LapSpy_room_floor.lap("room_floor:565")
		kinds = BakedRooms.kinds(catalogue, id, "course_kinds")
	LapSpy_room_floor.lap("room_floor:566")
	var wet: Array[int] = course_through(kinds)
	LapSpy_room_floor.lap("room_floor:567")
	if not wet.is_empty() or kinds.size() != 9 or not kinds[4] in GroundKinds.WATER_TYPES:
		LapSpy_room_floor.lap("room_floor:568")
		return wet
	LapSpy_room_floor.lap("room_floor:569")
	var sides: Array[int] = []
	LapSpy_room_floor.lap("room_floor:570")
	var land: bool = false
	LapSpy_room_floor.lap("room_floor:571")
	for side: int in range(4):
		LapSpy_room_floor.lap("room_floor:572")
		var across: int = kinds[[3, 1, 5, 7][side]]
		LapSpy_room_floor.lap("room_floor:573")
		if across in BakedRooms.COURSE_WET:
			LapSpy_room_floor.lap("room_floor:574")
			sides.append(side)
		elif across in GroundKinds.LAND_TYPES:
			LapSpy_room_floor.lap("room_floor:576")
			land = true
	LapSpy_room_floor.lap("room_floor:577")
	if sides.size() != 1 or not land:
		LapSpy_room_floor.lap("room_floor:578")
		return wet
	LapSpy_room_floor.lap("room_floor:579")
	var other: String = catalogue.layout.ground.cell_room(id, [-1, 0, 1, 0][sides[0]], [0, -1, 0, 1][sides[0]])
	LapSpy_room_floor.lap("room_floor:580")
	if kinds[[3, 1, 5, 7][sides[0]]] == GroundKinds.TYPES["SHALLOW"]:
		LapSpy_room_floor.lap("room_floor:581")
		if catalogue.layout.ground.marshiness(other) <= MARSH_STREAM:
			LapSpy_room_floor.lap("room_floor:582")
			wet.append(sides[0])
	elif not course_through(BakedRooms.kinds(catalogue, other, "course_kinds")).is_empty():
		LapSpy_room_floor.lap("room_floor:584")
		wet.append(sides[0])
	LapSpy_room_floor.lap("room_floor:585")
	return wet

static func course_sides(catalogue: MapCatalogue, id: String) -> Vector4:
	LapSpy_room_floor.lap("room_floor:588")
	var result := Vector4.ZERO
	LapSpy_room_floor.lap("room_floor:589")
	var kinds: PackedInt32Array = BakedRooms.kinds(catalogue, id, "course_kinds")
	LapSpy_room_floor.lap("room_floor:590")
	for side: int in course_wet(catalogue, id, kinds):
		LapSpy_room_floor.lap("room_floor:591")
		result[side] = 2.0
		LapSpy_room_floor.lap("room_floor:592")
		if kinds[[3, 1, 5, 7][side]] in GroundKinds.WATER_TYPES:
			LapSpy_room_floor.lap("room_floor:593")
			var other: String = catalogue.layout.ground.cell_room(id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side])
			LapSpy_room_floor.lap("room_floor:594")
			if not course_wet(catalogue, other).is_empty():
				LapSpy_room_floor.lap("room_floor:595")
				result[side] = 1.0
	LapSpy_room_floor.lap("room_floor:596")
	return result

static func sea_code(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	LapSpy_room_floor.lap("room_floor:599")
	if id.is_empty():
		LapSpy_room_floor.lap("room_floor:600")
		return -1.0
	LapSpy_room_floor.lap("room_floor:601")
	var kind: int = GroundKinds.TYPES.get(BakedRooms.water_terrain(catalogue, id), 0)
	LapSpy_room_floor.lap("room_floor:602")
	if kind == GroundKinds.TYPES["SHALLOW"]:
		LapSpy_room_floor.lap("room_floor:603")
		return 2.0
	LapSpy_room_floor.lap("room_floor:604")
	if not kind in GroundKinds.WATER_TYPES:
		LapSpy_room_floor.lap("room_floor:605")
		return -1.0
	LapSpy_room_floor.lap("room_floor:606")
	return 1.0 if sea_look(catalogue, id, overlay) else 0.0

static func sea_look(catalogue: MapCatalogue, id: String, overlay: MapOverlay, sky: String = "") -> bool:
	LapSpy_room_floor.lap("room_floor:609")
	if BakedRooms.water_terrain(catalogue, id) != "WATER" or not catalogue.room_table.has(id):
		LapSpy_room_floor.lap("room_floor:610")
		return false
	LapSpy_room_floor.lap("room_floor:611")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:612")
	if layout.frame_of(id) != MapLayout.WORLD:
		LapSpy_room_floor.lap("room_floor:613")
		return FrameLandFile.sea_room(layout, id) if FrameLandFile.has(catalogue, layout.frame_of(id)) else BakedRooms.flag(catalogue, id, "open_water")
	LapSpy_room_floor.lap("room_floor:614")
	if (sky if not sky.is_empty() else BakedRooms.sky(catalogue, id)) != BakedRooms.OPEN:
		LapSpy_room_floor.lap("room_floor:615")
		return false
	LapSpy_room_floor.lap("room_floor:616")
	if LandRead.cell_sea(layout, layout.cell_of(id)) \
			and BakedRooms.whole(catalogue, id, "sea_words") >= 0:
		LapSpy_room_floor.lap("room_floor:618")
		return true
	LapSpy_room_floor.lap("room_floor:619")
	if overlay == null:
		LapSpy_room_floor.lap("room_floor:620")
		return false
	LapSpy_room_floor.lap("room_floor:621")
	var resolved: Dictionary = overlay.resolve(catalogue, id)
	LapSpy_room_floor.lap("room_floor:622")
	return GroundKinds.sea_sides(resolved).size() > GroundKinds.front_sides(resolved).size()

static func water_corners(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	LapSpy_room_floor.lap("room_floor:625")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:626")
	var flows: Dictionary = WaterRead.field(catalogue)
	LapSpy_room_floor.lap("room_floor:627")
	var frame: StringName = layout.frame_of(id)
	LapSpy_room_floor.lap("room_floor:628")
	var cell: Vector3i = layout.cell_of(id)
	LapSpy_room_floor.lap("room_floor:629")
	var result: Array[Vector2] = []
	LapSpy_room_floor.lap("room_floor:630")
	for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		LapSpy_room_floor.lap("room_floor:631")
		var total := Vector2.ZERO
		LapSpy_room_floor.lap("room_floor:632")
		var count: int = 0
		LapSpy_room_floor.lap("room_floor:633")
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(corner.x, 0), Vector2i(0, corner.y), corner]:
			LapSpy_room_floor.lap("room_floor:634")
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(offset.x, offset.y, 0)):
				LapSpy_room_floor.lap("room_floor:635")
				if flows.has(str(other)):
					LapSpy_room_floor.lap("room_floor:636")
					total += WaterRead.flow(catalogue, str(other))
					LapSpy_room_floor.lap("room_floor:637")
					count += 1
					LapSpy_room_floor.lap("room_floor:638")
					break
		LapSpy_room_floor.lap("room_floor:639")
		result.append(total / float(maxi(count, 1)))
	LapSpy_room_floor.lap("room_floor:640")
	return result

static func floor_around(hole: Rect2) -> Array[Rect2]:
	LapSpy_room_floor.lap("room_floor:643")
	var whole := Rect2(-8, -8, 16, 16)
	LapSpy_room_floor.lap("room_floor:644")
	var cut: Rect2 = hole.intersection(whole)
	LapSpy_room_floor.lap("room_floor:645")
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		LapSpy_room_floor.lap("room_floor:646")
		return [whole]
	LapSpy_room_floor.lap("room_floor:647")
	var result: Array[Rect2] = []
	LapSpy_room_floor.lap("room_floor:648")
	for piece: Rect2 in [Rect2(-8, -8, cut.position.x + 8, 16), Rect2(cut.end.x, -8, 8 - cut.end.x, 16),
			Rect2(cut.position.x, -8, cut.size.x, cut.position.y + 8), Rect2(cut.position.x, cut.end.y, cut.size.x, 8 - cut.end.y)]:
		LapSpy_room_floor.lap("room_floor:650")
		if piece.size.x > 0.0001 and piece.size.y > 0.0001:
			LapSpy_room_floor.lap("room_floor:651")
			result.append(piece)
	LapSpy_room_floor.lap("room_floor:652")
	return result

static func water_cut(street: Rect2, water: Rect2) -> Rect2:
	LapSpy_room_floor.lap("room_floor:655")
	var span := street.intersection(water)
	LapSpy_room_floor.lap("room_floor:656")
	var offset := span.get_center() - street.get_center()
	LapSpy_room_floor.lap("room_floor:657")
	var centre := Vector2(offset.x, -offset.y) / street.size * Grid.SIZE
	LapSpy_room_floor.lap("room_floor:658")
	var size := span.size / street.size * Grid.SIZE
	LapSpy_room_floor.lap("room_floor:659")
	return Rect2(centre - size * 0.5, size)

static func floor_without(holes: Array[Rect2]) -> Array[Rect2]:
	LapSpy_room_floor.lap("room_floor:662")
	var parts: Array[Rect2] = [Rect2(-8, -8, 16, 16)]
	LapSpy_room_floor.lap("room_floor:663")
	for hole: Rect2 in holes:
		LapSpy_room_floor.lap("room_floor:664")
		var left: Array[Rect2] = []
		LapSpy_room_floor.lap("room_floor:665")
		for part: Rect2 in parts:
			LapSpy_room_floor.lap("room_floor:666")
			left.append_array(RectCut.less(part, hole))
		LapSpy_room_floor.lap("room_floor:667")
		parts = left
	LapSpy_room_floor.lap("room_floor:668")
	var kept: Array[Rect2] = []
	LapSpy_room_floor.lap("room_floor:669")
	for part: Rect2 in parts:
		LapSpy_room_floor.lap("room_floor:670")
		if part.size.x > 0.0001 and part.size.y > 0.0001:
			LapSpy_room_floor.lap("room_floor:671")
			kept.append(part)
	LapSpy_room_floor.lap("room_floor:672")
	return kept

static func with_skirt(parts: Array[Rect2], dims: Vector2) -> Array[Rect2]:
	LapSpy_room_floor.lap("room_floor:675")
	var reach := Vector2(FLOOR_SKIRT / maxf(dims.x, 0.01), FLOOR_SKIRT / maxf(dims.y, 0.01))
	LapSpy_room_floor.lap("room_floor:676")
	var grown: Array[Rect2] = []
	LapSpy_room_floor.lap("room_floor:677")
	for part: Rect2 in parts:
		LapSpy_room_floor.lap("room_floor:678")
		var from: Vector2 = part.position
		LapSpy_room_floor.lap("room_floor:679")
		var to: Vector2 = part.end
		LapSpy_room_floor.lap("room_floor:680")
		from.x -= reach.x if from.x <= -8.0 + 0.0001 else 0.0
		LapSpy_room_floor.lap("room_floor:681")
		from.y -= reach.y if from.y <= -8.0 + 0.0001 else 0.0
		LapSpy_room_floor.lap("room_floor:682")
		to.x += reach.x if to.x >= 8.0 - 0.0001 else 0.0
		LapSpy_room_floor.lap("room_floor:683")
		to.y += reach.y if to.y >= 8.0 - 0.0001 else 0.0
		LapSpy_room_floor.lap("room_floor:684")
		grown.append(Rect2(from, to - from))
	LapSpy_room_floor.lap("room_floor:685")
	return grown

static func inner_floors(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Array[Rect2]:
	LapSpy_room_floor.lap("room_floor:688")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:689")
	var result: Array[Rect2] = []
	LapSpy_room_floor.lap("room_floor:690")
	var middle_units: Vector3 = RectIndex.units(layout.cell_of(id))
	LapSpy_room_floor.lap("room_floor:691")
	var floor_height: float = middle_units.y + layout.ground.room_floor(id)
	LapSpy_room_floor.lap("room_floor:692")
	for space: StringName in SpaceRead.fronts_from(layout, id):
		LapSpy_room_floor.lap("room_floor:693")
		var record: Dictionary = layout.space(space)
		LapSpy_room_floor.lap("room_floor:694")
		if not bool(record.get("inside", false)) or str(record.get("display", "")) != "miniature":
			LapSpy_room_floor.lap("room_floor:695")
			continue
		LapSpy_room_floor.lap("room_floor:696")
		var placed: Transform3D = layout.frame_transform(space)
		LapSpy_room_floor.lap("room_floor:697")
		for member: String in SpaceRead.members_at(layout, space, int(record.get("front_level", 0))):
			LapSpy_room_floor.lap("room_floor:698")
			if layout.ground.entrance_lift(member) > ElevationRead.SAME:
				LapSpy_room_floor.lap("room_floor:699")
				continue
			LapSpy_room_floor.lap("room_floor:700")
			if not knowledge.sees_room(catalogue, member):
				LapSpy_room_floor.lap("room_floor:701")
				continue
			LapSpy_room_floor.lap("room_floor:702")
			var middle: Vector3 = RectIndex.units(RectIndex.authored_cell(layout, member))
			LapSpy_room_floor.lap("room_floor:703")
			if absf((placed * middle).y - floor_height) > INNER_LEVEL:
				LapSpy_room_floor.lap("room_floor:704")
				continue
			LapSpy_room_floor.lap("room_floor:705")
			var low := Vector2(INF, INF)
			LapSpy_room_floor.lap("room_floor:706")
			var high := Vector2(-INF, -INF)
			LapSpy_room_floor.lap("room_floor:707")
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				LapSpy_room_floor.lap("room_floor:708")
				var at: Vector3 = placed * (middle + corner * (Grid.SIZE * 0.5 - GROUND_TUCK)) - middle_units
				LapSpy_room_floor.lap("room_floor:709")
				low = low.min(Vector2(at.x, at.z))
				LapSpy_room_floor.lap("room_floor:710")
				high = high.max(Vector2(at.x, at.z))
			LapSpy_room_floor.lap("room_floor:711")
			result.append(Rect2(low, high - low))
	LapSpy_room_floor.lap("room_floor:712")
	return result

static func raise_controls(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	LapSpy_room_floor.lap("room_floor:715")
	var layout: MapLayout = catalogue.layout
	LapSpy_room_floor.lap("room_floor:716")
	var result := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	LapSpy_room_floor.lap("room_floor:717")
	if not ElevationRead.by_cell(layout, id):
		LapSpy_room_floor.lap("room_floor:718")
		return result
	LapSpy_room_floor.lap("room_floor:719")
	var frame: StringName = layout.frame_of(id)
	LapSpy_room_floor.lap("room_floor:720")
	var own: float = layout.ground.raise_of(id)
	LapSpy_room_floor.lap("room_floor:721")
	var raised: Array[float] = []
	LapSpy_room_floor.lap("room_floor:722")
	for dy: int in [-1, 0, 1]:
		LapSpy_room_floor.lap("room_floor:723")
		for dx: int in [-1, 0, 1]:
			LapSpy_room_floor.lap("room_floor:724")
			var room: String = id if dx == 0 and dy == 0 \
				else ElevationRead.standing_in(layout, layout.rooms_at(frame, layout.around_cell(id, dx, dy)), id)
			LapSpy_room_floor.lap("room_floor:726")
			raised.append(layout.ground.raise_of(room) if not room.is_empty() else 0.0)
	LapSpy_room_floor.lap("room_floor:727")
	var sides: Array[int] = [3, 7, 5, 1]
	LapSpy_room_floor.lap("room_floor:728")
	for side: int in range(4):
		LapSpy_room_floor.lap("room_floor:729")
		result[1 + side] = (raised[sides[side]] - own) * 0.5
	LapSpy_room_floor.lap("room_floor:730")
	var corners: Array = [[3, 7, 6], [5, 7, 8], [5, 1, 2], [3, 1, 0]]
	LapSpy_room_floor.lap("room_floor:731")
	for k: int in range(4):
		LapSpy_room_floor.lap("room_floor:732")
		var total: float = own
		LapSpy_room_floor.lap("room_floor:733")
		for index: int in corners[k]:
			LapSpy_room_floor.lap("room_floor:734")
			total += raised[index]
		LapSpy_room_floor.lap("room_floor:735")
		result[5 + k] = total / 4.0 - own
	LapSpy_room_floor.lap("room_floor:736")
	return result
