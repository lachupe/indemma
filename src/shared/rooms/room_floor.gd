class_name RoomFloor
extends RefCounted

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
	var made := RoomFloor.new()
	made.catalogue = map
	made.overlay = layers
	made.id = room
	made.knowledge = known
	made.read()
	made.ground()
	return made

func read() -> void:
	var layout: MapLayout = catalogue.layout
	terrain = BakedRooms.word(catalogue, id, "floor_terrain")
	indoor = BakedRooms.indoor(catalogue, id)
	surfaced = layout.ground.surfaced(id)
	sky = BakedRooms.look_sky(catalogue, id)
	bridge = BakedRooms.flag(catalogue, id, "bridge")
	deck_front = BakedRooms.record(catalogue, id, "waterfront_deck")
	miniature = layout.realised(id)
	var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	tint = Color(str(patch.get("ground_color", Vocab.ground_colour(terrain))))
	road_data = KnownWays.roads(catalogue, id, knowledge)
	if not bridge:
		ground_across = layout.ground.cell_grounds(id)
	sides_known = KnownWays.side_facts(catalogue, id, knowledge)
	open_over_water = TypedRead.flag(patch, "open_over_water")
	var down_anchor: Dictionary = down_hole_anchor(patch)
	down_hole = Rect2() if down_anchor.is_empty() else RoomSpots.hole_rect(down_anchor)
	down_round = not down_anchor.is_empty() and WayShape.round_hole(down_anchor)
	if down_anchor.is_empty():
		down_hole = run_hole(patch)

func run_hole(patch: Dictionary) -> Rect2:
	if not cuts_down(catalogue, id, patch) or knowledge.vertical_way_hidden(catalogue, id, "down"):
		return Rect2()
	var downs: Array[String] = ["down"]
	var way: Dictionary = TypedRead.dict(TypedRead.dict(RoomAnchors.placed_ways(catalogue, id, downs), "down"), "ground_way")
	return Rect2() if way.is_empty() else StairRun.floor_hole(catalogue, id, way, knowledge)

func down_hole_anchor(patch: Dictionary) -> Dictionary:
	if not cuts_down(catalogue, id, patch) or knowledge.vertical_way_hidden(catalogue, id, "down"):
		return {}
	var downs: Array[String] = ["down"]
	var anchor: Dictionary = (RoomAnchors.resolve(catalogue, overlay, id, downs) as Dictionary).get("exit:down", {})
	if anchor.is_empty() or not WayShape.has_down_opening(anchor):
		return {}
	return anchor

static func cuts_down(map: MapCatalogue, room: String, patch: Dictionary) -> bool:
	if not BakedRooms.visible(map, room, "down") or BakedRooms.flag(map, room, "bridge"):
		return false
	return not (ImportedPieces.way_head(str((patch.get("way_models", {}) as Dictionary).get("down", ""))) or space_head(map, room, "down"))

func open_run() -> Variant:
	var patch: Dictionary = overlay.resolve(catalogue, id) if overlay != null else {}
	if not down_hole_anchor(patch).is_empty():
		return null
	var downs: Array[String] = ["down"]
	var way: Dictionary = TypedRead.dict(TypedRead.dict(RoomAnchors.placed_ways(catalogue, id, downs), "down"), "ground_way")
	var lower: String = TypedRead.text(way, "lo") if TypedRead.text(way, "hi") == id else TypedRead.text(way, "hi")
	return WayShape.local_points(catalogue.layout, id, StairRun.run_of(catalogue.layout, lower, way))

func stair_hole(patch: Dictionary) -> Rect2:
	var anchor: Dictionary = down_hole_anchor(patch)
	return run_hole(patch) if anchor.is_empty() else RoomSpots.hole_rect(anchor)

static func space_head(map: MapCatalogue, room: String, direction: String) -> bool:
	var layout: MapLayout = map.layout
	for target: Variant in map.known_outgoing(room, direction):
		var space: StringName = layout.space_of(str(target))
		var front: Dictionary = layout.front_way(space)
		if not str(layout.space(space).get("stairwell_model", "")).is_empty() and str(front.get("room", "")) == room \
				and str(front.get("dir", "")) == direction:
			return true
	return false

enum Bed { EXISTING, LAVA_FLOW, WATER, DRY }

static func bridge_bed(map: MapCatalogue, room: String) -> Bed:
	if BakedRooms.flag(map, room, "over_lava"):
		return Bed.LAVA_FLOW
	if not BakedRooms.word(map, room, "water_under").is_empty() or FrameLandFile.land_under_deck(map.layout, room):
		return Bed.EXISTING
	if BakedRooms.flag(map, room, "over_water") or not BakedRooms.record(map, room, "waterfront_deck").is_empty() or not is_nan(map.layout.deck_water(room)):
		return Bed.WATER
	return Bed.DRY

func hollow_below() -> bool:
	return indoor and sky == BakedRooms.UNDERGROUND and str(BridgeCatalogue.room(OverlayKeys.stable_key(catalogue, id)).get("below", "")).is_empty()

static func straight_span(sides: Array[int]) -> Vector2:
	if sides.size() != 2 or absi(sides[0] - sides[1]) != 2:
		return Vector2.ZERO
	var step := Grid.OFFSETS[sides[0]]
	return Vector2(absi(step.x), absi(step.y))

static func dry_span(map: MapCatalogue, room: String) -> Vector2:
	if bridge_bed(map, room) != Bed.DRY or map.layout.realised(room) or not BakedRooms.word(map, room, "deck_over").is_empty():
		return Vector2.ZERO
	var sides: Array[int] = []
	for direction: String in map.exits_of(room):
		var side := Grid.SIDES.find(direction)
		if side < 0:
			return Vector2.ZERO
		var targets := map.room_table.leads(room, direction)
		if targets.size() != 1 or not targets[0] in map.layout.beside(room, side):
			return Vector2.ZERO
		sides.append(side)
	return straight_span(sides)

static func own_ground(layout: MapLayout, room: String) -> bool:
	return not layout.realised(room) or layout.ground.building_approaches.has(room) or layout.ground.on_slope(room)

static func land_edge(map: MapCatalogue, room: String) -> PackedFloat32Array:
	var ground := map.layout.ground
	return PackedFloat32Array() if BakedRooms.indoor(map, room) and not ground.on_slope(room) else ground.edge(room)

static func drawn_relief(map: MapCatalogue, room: String) -> Array[PackedFloat32Array]:
	if BakedRooms.flag(map, room, "bridge") or not own_ground(map.layout, room):
		return []
	var relief: PackedFloat32Array = map.layout.ground.relief(room)
	var edge: PackedFloat32Array = land_edge(map, room)
	if relief.is_empty() or ReliefHeight.level(relief, edge):
		return []
	return [relief, edge]

func ground() -> void:
	var layout: MapLayout = catalogue.layout
	var relief_scale: float = layout.ground.relief_scale(id)
	facts.relief_scale = relief_scale if relief_scale < 1.0 else 1.0
	if bridge:
		var bed := bridge_bed(catalogue, id)
		if bed == Bed.LAVA_FLOW:
			lay(LAVA, GroundKinds.TYPES["WATER"], -2.5, false)
			return
		if bed == Bed.EXISTING:
			return
		if bed == Bed.DRY and BridgeCatalogue.over_chasm(catalogue, id):
			lay(Color.BLACK, GroundKinds.TYPES.get(terrain, 2), -CHASM_DROP, false)
			return
		if bed == Bed.DRY and hollow_below():
			return
		var water := bed == Bed.WATER
		var level: float = layout.deck_water(id)
		var deck_floor: float = layout.ground.room_floor(id)
		var beside: float = water_beside(catalogue, id)
		var drop: float = -DRY_BRIDGE_DROP
		if not is_nan(level):
			drop = level - deck_floor
		elif not deck_front.is_empty():
			drop = waterfront_drop(catalogue, id)
		elif water:
			drop = minf(beside - deck_floor, -BRIDGE_SHEET) if not is_nan(beside) else -BRIDGE_SHEET
		var waters: Array = MapLayout.waters_under(layout, id) if water and overlay != null else []
		if not waters.is_empty():
			var grounds := PackedColorArray()
			for south: int in range(-1, 2):
				for east: int in range(-1, 2):
					var blend: Array = layout.ground.blend_ground(str(waters[0]) if east == 0 and south == 0 else layout.ground.cell_room(id, east, south))
					var colour: Color = blend[1] if not blend.is_empty() else Color(0.0, 0.0, 0.0, 0.0)
					grounds.append(Color(0.0, 0.0, 0.0, 0.0) if blend.is_empty() \
						else Color(colour.r, colour.g, colour.b, float(int(blend[0]) + 1) + float(blend[2]) * 0.4))
			var course := Vector4.ZERO
			for side: int in range(4):
				var other: String = layout.ground.cell_room(id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side])
				if other in waters:
					course[side] = 1.0 if not course_wet(catalogue, other).is_empty() else 2.0
			ground_across = grounds
			metas["course"] = course
			var roads: Dictionary = road_data
			road_data = {}
			lay(layout.ground.ground_colour(str(waters[0])), GroundKinds.TYPES["WATER"], 0.0, true, drop)
			road_data = roads
			return
		var under: Color = DECK_WATER if not deck_front.is_empty() else tint
		lay(under if water else tint.darkened(0.45), GroundKinds.TYPES["WATER"] if water else GroundKinds.TYPES.get(terrain, 2), drop, false)
		return
	if own_ground(layout, id):
		var relief: PackedFloat32Array = layout.ground.relief(id)
		facts.land_edge = land_edge(catalogue, id)
		if not relief.is_empty():
			facts.relief = relief
			shaped = true
		var bridge_over: String = LandRead.under_bridge(layout, id)
		metas["deck"] = null if bridge_over.is_empty() else layout.ground.room_floor(bridge_over) - layout.ground.room_floor(id)
	var by_rect: Dictionary = layout.ground.ground_rects(id)
	metas["ground_rects"] = null if by_rect.is_empty() else by_rect
	metas["course"] = course_sides(catalogue, id) \
		if layout.ground.ground_type(id) in GroundKinds.WATER_TYPES and overlay != null and not ground_across.is_empty() else null
	var pool: Vector4 = BakedRooms.vector(catalogue, id, "pool") if overlay != null and not ground_across.is_empty() else Vector4.ZERO
	metas["pool"] = null if pool == Vector4.ZERO else pool
	if model_floor(catalogue, id):
		return
	deferring = true
	dressed = true
	lay(tint, layout.ground.ground_type(id), 0.0, true)

static func model_floor(map: MapCatalogue, room: String) -> bool:
	var land: GroundLand = map.layout.ground.land if map.layout.ground != null else null
	return land != null and land.surface != null and land.surface.floor_is_model(room)

func lay(colour: Color, terrain_type: int, height: float, roads: bool, lift: float = 0.0) -> void:
	var layout: MapLayout = catalogue.layout
	if height == 0.0 and roads and terrain_type < GroundKinds.TYPES["WATER"] and terrain_type != GroundKinds.TYPES["CAVERN"] \
			and sky == BakedRooms.UNDERGROUND and SpaceFloor.cave(layout, id):
		terrain_type = GroundKinds.TYPES["CAVERN"]
		if colour.is_equal_approx(Color(Vocab.ground_colour(terrain))):
			colour = Color(Vocab.ground_colour("CAVERN"))
	var params: Dictionary = {}
	key = LAND if terrain_type < GroundKinds.TYPES["WATER"] else WATER
	params["ground_color"] = colour
	var coordinate: Vector3i = layout.cell_of(id)
	params["map_origin"] = Vector2(coordinate.x, -coordinate.y) * Grid.SIZE
	facts.set_cell(coordinate)
	params["terrain_type"] = terrain_type
	params["water_edges"] = BakedRooms.vector(catalogue, id, "water_edges")
	if terrain_type >= GroundKinds.TYPES["WATER"]:
		set_water(params)
		if terrain_type in GroundKinds.WATER_TYPES and height == 0.0:
			params["land_cells"] = land_cells(catalogue, id)
	elif shallows_round(ground_across):
		set_corner_flows(params, catalogue, id)
	var lit_shallows: bool = terrain_type == GroundKinds.TYPES["SHALLOW"] and height == 0.0 and not facts.has_relief()
	if (terrain_type in GroundKinds.WATER_TYPES or lit_shallows) and height == 0.0:
		params["bank_lit"] = lit_shallows
		var bank: Dictionary = bank_profile(catalogue, id, ground_across)
		var slopes: Array = bank["slopes"]
		var shades: Array = bank["shades"]
		params["bank_slopes"] = slopes[0]
		params["bank_slope_ends"] = PackedVector4Array([slopes[1], slopes[2]])
		params["bank_shades"] = shades[0]
		params["bank_shade_ends"] = PackedVector4Array([shades[1], shades[2]])
	var widths := Vector4.ZERO
	var edges := Vector4.ZERO
	var styles := Vector4.ZERO
	var partner_styles := Vector4(-1.0, -1.0, -1.0, -1.0)
	for side: int in range(4):
		var road: Dictionary = road_data.get(BakedRooms.SIDES[side], {}) if roads else {}
		if road.is_empty(): continue
		widths[side] = float(road["width"])
		edges[side] = float(road["edge_width"])
		styles[side] = float(RoadLines.STYLE_IDS[road["style"]])
		partner_styles[side] = float(RoadLines.STYLE_IDS[road.get("partner_style", road["style"])])
	var dims: Vector2 = layout.dims_of(id)
	var offsets := Vector4.ZERO
	for side: int in range(4):
		if widths[side] <= 0.0:
			continue
		var said: Dictionary = road_data.get(BakedRooms.SIDES[side], {})
		if said.has("offset"):
			offsets[side] = float(said["offset"])
			continue
		var leaves: Dictionary = RoadLines.road_leaves(catalogue, id, side, sides_known[side])
		offsets[side] = leaves["offset"]
		edges[side] = minf(edges[side], float(leaves["room"]) * Grid.SIZE)
	params["road_widths"] = widths
	params["edge_widths"] = edges
	params["road_styles"] = styles
	params["road_partner_styles"] = partner_styles
	var lines: Dictionary = RoadLines.road_record(widths, edges, styles, offsets, dims)
	if not lines.is_empty(): lines["scale"] = dims * facts.relief_scale
	facts.road_lines = lines
	var middle: Vector3 = RectIndex.size_offset(layout, id)
	if dims != Vector2.ONE or middle != Vector3.ZERO or offsets != Vector4.ZERO:
		params["room_scale"] = dims
		params["map_origin"] = Vector2(coordinate.x, -coordinate.y) * Grid.SIZE + Vector2(middle.x, middle.z)
		params["road_offsets"] = offsets
	if height == 0.0 and roads:
		var spans: Array = layout.ground.land_spans(id)
		facts.set_land_spans(spans)
		var sides := Vector4.ZERO
		for side: int in range(4):
			sides[side] = 0.0 if (spans[side] as Array).is_empty() else 1.0
		params["land_sides"] = sides
		if sides != Vector4.ZERO:
			params["land_spanned"] = true
			params["land_spans"] = RoadLines.span_vectors(spans)
	if height == 0.0 and roads and not ground_across.is_empty():
		params["cell_blend"] = true
		params["cell_grounds"] = ground_across
		params["water_near"] = water_round(ground_across)
		params["course"] = meta("course", Vector4.ZERO)
		params["pool"] = meta("pool", Vector4.ZERO)
		if layout.ground.world_grid(id):
			var shift: Vector3 = RectIndex.size_offset(layout, id)
			params["world_grid"] = true
			params["grid_shift"] = Vector2(shift.x, shift.z)
		var by_rect: Dictionary = meta("ground_rects", {})
		if not by_rect.is_empty():
			var rects: Array[Vector4] = by_rect["rects"]
			var grounds: PackedColorArray = by_rect["grounds"]
			var padded_rects := PackedVector4Array()
			var padded_grounds := PackedColorArray()
			for k: int in range(GroundKinds.GROUND_RECTS):
				padded_rects.append(rects[k] if k < rects.size() else Vector4.ZERO)
				padded_grounds.append(grounds[k] if k < grounds.size() else Color(0.0, 0.0, 0.0, 0.0))
			params["rect_count"] = rects.size()
			params["ground_rects"] = padded_rects
			params["rect_grounds"] = padded_grounds
	var relief: PackedFloat32Array = facts.relief
	if surfaced and terrain_type < GroundKinds.TYPES["WATER"]:
		return
	laid = true
	input = {"params": params, "lift": lift,
		"hidden": surfaced or (terrain_type >= GroundKinds.TYPES["WATER"] and FrameLandFile.sheet_room(layout, id))}
	var holes: Array[Rect2] = []
	if height == 0.0:
		holes = inner_floors(catalogue, id, knowledge)
		if open_over_water:
			var frame: StringName = layout.frame_of(id)
			var street := layout.rect_in(id, frame)
			for below: String in layout.taken_by(street, frame, layout.storey_of(id) - 1):
				if BakedRooms.water_terrain(catalogue, below) in Vocab.terrain("water"):
					holes.append(water_cut(street, layout.rect_in(below, frame)))
		if down_hole.has_area():
			holes.append(down_hole)
	metas[StairRun.IN_FLOOR] = null if height != 0.0 or not down_hole.has_area() else open_run()
	if height == 0.0 and not relief.is_empty():
		input["relief"] = relief
		input["holes"] = holes
		input["edge"] = facts.land_edge
		input["raises"] = raise_controls(catalogue, id) if relief.size() >= ReliefMaths.LIFT_AT + 9 else PackedFloat32Array()
		if not ElevationRead.whole_cells(layout, id):
			input["scale"] = Vector3(1.0 + FLOOR_SKIRT / (8.0 * maxf(dims.x, 0.01)), 1.0, 1.0 + FLOOR_SKIRT / (8.0 * maxf(dims.y, 0.01)))
		params["relief_in_uv2"] = relief.size() >= ReliefMaths.LIFT_AT + 9 or not facts.land_edge.is_empty()
	else:
		var rectangles: Array[Rect2] = floor_without(holes)
		if not ElevationRead.whole_cells(layout, id):
			rectangles = with_skirt(rectangles, dims)
		input["rectangles"] = rectangles
		input["height"] = height
		if height == 0.0 and down_round and down_hole.has_area():
			input["round_holes"] = [down_hole]

func stamp() -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(var_to_bytes([key, input]))
	return context.finish().hex_encode().substr(0, STAMP_LENGTH)

func produce() -> RoomSink:
	var sink := RoomSink.new(id)
	sink.frame = String(catalogue.layout.frame_of(id))
	sink.storey = catalogue.layout.storey_of(id)
	var cell: Vector3i = catalogue.layout.cell_of(id)
	sink.cell = Vector2i(cell.x, cell.y)
	if laid:
		GroundProducer.produce(sink, key, input)
	return sink

func set_water(params: Dictionary) -> void:
	params["flow_direction"] = WaterRead.flow(catalogue, id)
	set_corner_flows(params, catalogue, id)
	params["edge_kinds"] = BakedRooms.vector(catalogue, id, "water_kinds")
	params["marsh"] = catalogue.layout.ground.marshiness(id)
	if GroundKinds.TYPES.get(terrain, 0) in GroundKinds.WATER_TYPES:
		params["quay_corners"] = quay_corners()
		set_sea(params)
	params["caustics"] = 1.0 if sky == BakedRooms.OPEN else 0.25

func set_sea(params: Dictionary) -> void:
	var own: bool = sea_look(catalogue, id, overlay, sky)
	var codes: Array[float] = []
	var any: bool = own
	for south: int in [-1, 0, 1]:
		for east: int in [-1, 0, 1]:
			if east == 0 and south == 0:
				continue
			var code: float = sea_code(catalogue, overlay, catalogue.layout.ground.cell_room(id, east, south))
			codes.append(code)
			any = any or code == 1.0
	params["open_sea"] = 1.0 if own else 0.0
	params["sea_ring_a"] = Vector4(codes[0], codes[1], codes[2], codes[3])
	params["sea_ring_b"] = Vector4(codes[4], codes[5], codes[6], codes[7])
	if any:
		params["sea_color"] = SEA_COLOUR

static func set_corner_flows(params: Dictionary, map: MapCatalogue, room: String) -> void:
	var corners: Array[Vector2] = WaterRead.corners(map, room) if WaterRead.field(map).has(room) else water_corners(map, room)
	params["flow_north"] = Vector4(corners[0].x, corners[0].y, corners[1].x, corners[1].y)
	params["flow_south"] = Vector4(corners[2].x, corners[2].y, corners[3].x, corners[3].y)

func quay_corners() -> Vector4:
	var layout: MapLayout = catalogue.layout
	var result := Vector4.ZERO
	var edges: Vector4 = BakedRooms.vector(catalogue, id, "water_beside")
	var rect: Rect2 = layout.rect_of(id)
	var frame: StringName = layout.frame_of(id)
	var storey: int = layout.storey_of(id)
	var corners: Array[Vector2i] = [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	for k: int in range(4):
		var corner: Vector2i = corners[k]
		if edges[0 if corner.x < 0 else 2] < 0.5 or edges[1 if corner.y > 0 else 3] < 0.5:
			continue
		var point := Vector2(rect.end.x if corner.x > 0 else rect.position.x, rect.end.y if corner.y > 0 else rect.position.y) \
			+ Vector2(corner) * ElevationRead.PROBE
		var holders: Array = ElevationRead.rooms_holding(layout, frame, storey, point)
		if holders.is_empty() and frame == MapLayout.WORLD and layout.covered(frame, RectIndex.cell_at(point, storey)):
			result[k] = 1.0
			continue
		for other: Variant in holders:
			if BakedRooms.water_terrain(catalogue, str(other)) in Vocab.terrain("water_and_under"):
				continue
			var blends: bool = int(GroundKinds.TYPES.get(BakedRooms.water_terrain(catalogue, str(other), "FIELD"), 0)) in GroundKinds.BLENDED_TYPES
			if ground_across.size() == 9:
				blends = ground_across[[0, 2, 8, 6][k]].a >= 0.5
			if not blends:
				result[k] = 1.0
	return result

func meta(name: String, missing: Variant) -> Variant:
	var held: Variant = metas.get(name)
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
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	if frame == MapLayout.WORLD:
		var beside: float = water_beside(catalogue, id)
		if not is_nan(beside):
			return minf(beside - layout.ground.room_floor(id), -BRIDGE_SHEET)
		return -WATERFRONT_DROP
	var level: float = SeaRead.of_room(catalogue.layout, id)
	if not is_nan(level):
		return minf(level - SpaceRead.floor_in_frame(layout, id, frame), -BRIDGE_SHEET)
	return -WATERFRONT_DROP

static func water_beside(catalogue: MapCatalogue, id: String) -> float:
	var layout: MapLayout = catalogue.layout
	var total: float = 0.0
	var count: int = 0
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			if BakedRooms.water_terrain(catalogue, other) in Vocab.terrain("water"):
				total += layout.ground.room_floor(other)
				count += 1
				break
	return total / count if count > 0 else NAN

static func land_cells(catalogue: MapCatalogue, id: String) -> int:
	var layout: MapLayout = catalogue.layout
	if not ElevationRead.by_cell(layout, id):
		return 0
	var in_rock: bool = layout.frame_of(id) != MapLayout.WORLD and BakedRooms.look_sky(catalogue, id) == BakedRooms.UNDERGROUND
	var bits: int = 0
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			if east == 0 and south == 0:
				continue
			var other: String = layout.ground.cell_room(id, east, south)
			var natural: bool = not other.is_empty() and BakedRooms.water_terrain(catalogue, other, "FIELD") in NATURAL_LAND \
				and not layout.built_or_dug(other)
			if other.is_empty() and not in_rock:
				natural = layout.frame_of(id) != MapLayout.WORLD or LandClasses.is_land(LandRead.land_kind(layout, layout.around_cell(id, east, -south)))
			if natural:
				bits |= 1 << ((south + 1) * 3 + east + 1)
	return bits

static func bank_profile(catalogue: MapCatalogue, id: String, cells: PackedColorArray) -> Dictionary:
	var slopes: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var shades: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
	var result: Dictionary = {"slopes": slopes, "shades": shades}
	if cells.size() != 9:
		return result
	var layout: MapLayout = catalogue.layout
	for side: int in range(4):
		var across: Color = cells[[3, 1, 5, 7][side]]
		if across.a < 0.5 or int(across.a + 0.5) - 1 in GroundKinds.WATER_TYPES:
			continue
		var other: String = LandRead.facing_in(layout, id, layout.beside(id, side))
		if other.is_empty():
			continue
		if not ElevationRead.whole_cells(layout, other) or layout.dims_of(other) != Vector2.ONE:
			var controls: PackedFloat32Array = catalogue.layout.ground.controls(other)
			if controls.size() >= 5:
				var rise: float = -controls[1 + (side + 2) % 4] / (Grid.SIZE * 0.5)
				for k: int in range(3):
					slopes[k][side] = rise
			continue
		var relief: PackedFloat32Array = catalogue.layout.ground.relief(other)
		var outward: Vector2 = [Vector2(-1.0, 0.0), Vector2(0.0, -1.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0)][(side + 2) % 4]
		var along: Vector2 = Vector2(0.0, 1.0) if side % 2 == 0 else Vector2(1.0, 0.0)
		if GroundHeight.room_on_grid(layout, other):
			var grid: PackedFloat32Array = catalogue.layout.ground.edge(other)
			if grid.size() == ReliefMaths.GRID_SIZE:
				for k: int in range(3):
					var at: Vector2 = outward * Grid.SIZE * 0.5 + along * [0.0, -8.0, 8.0][k]
					slopes[k][side] = (GroundHeight.grid_edge_at(grid, at - outward * ReliefMaths.RELIEF_STEP)
						- GroundHeight.grid_edge_at(grid, at + outward * ReliefMaths.RELIEF_STEP)) / (2.0 * ReliefMaths.RELIEF_STEP)
					shades[k][side] = GroundHeight.grid_edge_at(grid, at)
			continue
		if relief.is_empty():
			continue
		var lifted: bool = relief.size() >= ReliefMaths.LIFT_AT + 9
		var standing: float = relief[ReliefMaths.LIFT_AT + 9] if relief.size() > ReliefMaths.LIFT_AT + 9 else 0.0
		var raises: PackedFloat32Array = raise_controls(catalogue, other) if lifted else PackedFloat32Array()
		for k: int in range(3):
			var at: Vector2 = outward * Grid.SIZE * 0.5 + along * [0.0, -8.0, 8.0][k]
			var inside: float = GroundHeight.room_relief_at(relief, at - outward * ReliefMaths.RELIEF_STEP)
			var beyond: float = GroundHeight.room_relief_at(relief, at + outward * ReliefMaths.RELIEF_STEP)
			slopes[k][side] = (inside - beyond) / (2.0 * ReliefMaths.RELIEF_STEP)
			var height: float = GroundHeight.room_relief_at(relief, at)
			if lifted:
				height = height - GroundHeight.room_lift_at(relief, at) + GroundProducer.raise_shade(standing, raises, at)
			shades[k][side] = height
	return result

static func water_round(cells: PackedColorArray) -> bool:
	for cell: Color in cells:
		if cell.a >= 0.5 and int(cell.a + 0.5) - 1 in GroundKinds.WATER_TYPES:
			return true
	return false

static func shallows_round(cells: PackedColorArray) -> bool:
	for cell: Color in cells:
		if cell.a >= 0.5 and int(cell.a + 0.5) - 1 == GroundKinds.TYPES["SHALLOW"]:
			return true
	return false

static func course_through(kinds: PackedInt32Array) -> Array[int]:
	var wet: Array[int] = []
	if kinds.size() != 9 or not kinds[4] in GroundKinds.WATER_TYPES:
		return wet
	var land: bool = false
	for side: int in range(4):
		var across: int = kinds[[3, 1, 5, 7][side]]
		if across in BakedRooms.COURSE_WET:
			wet.append(side)
		elif across in GroundKinds.LAND_TYPES:
			land = true
	if not land or wet.size() < 2 or wet.size() > 3:
		wet.clear()
		return wet
	for side: int in wet:
		var next: int = (side + 1) % 4
		if next in wet and kinds[[0, 2, 8, 6][side]] in BakedRooms.COURSE_WET:
			wet.clear()
			return wet
	return wet

static func course_wet(catalogue: MapCatalogue, id: String, kinds: PackedInt32Array = PackedInt32Array()) -> Array[int]:
	if kinds.is_empty():
		kinds = BakedRooms.kinds(catalogue, id, "course_kinds")
	var wet: Array[int] = course_through(kinds)
	if not wet.is_empty() or kinds.size() != 9 or not kinds[4] in GroundKinds.WATER_TYPES:
		return wet
	var sides: Array[int] = []
	var land: bool = false
	for side: int in range(4):
		var across: int = kinds[[3, 1, 5, 7][side]]
		if across in BakedRooms.COURSE_WET:
			sides.append(side)
		elif across in GroundKinds.LAND_TYPES:
			land = true
	if sides.size() != 1 or not land:
		return wet
	var other: String = catalogue.layout.ground.cell_room(id, [-1, 0, 1, 0][sides[0]], [0, -1, 0, 1][sides[0]])
	if kinds[[3, 1, 5, 7][sides[0]]] == GroundKinds.TYPES["SHALLOW"]:
		if catalogue.layout.ground.marshiness(other) <= MARSH_STREAM:
			wet.append(sides[0])
	elif not course_through(BakedRooms.kinds(catalogue, other, "course_kinds")).is_empty():
		wet.append(sides[0])
	return wet

static func course_sides(catalogue: MapCatalogue, id: String) -> Vector4:
	var result := Vector4.ZERO
	var kinds: PackedInt32Array = BakedRooms.kinds(catalogue, id, "course_kinds")
	for side: int in course_wet(catalogue, id, kinds):
		result[side] = 2.0
		if kinds[[3, 1, 5, 7][side]] in GroundKinds.WATER_TYPES:
			var other: String = catalogue.layout.ground.cell_room(id, [-1, 0, 1, 0][side], [0, -1, 0, 1][side])
			if not course_wet(catalogue, other).is_empty():
				result[side] = 1.0
	return result

static func sea_code(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	if id.is_empty():
		return -1.0
	var kind: int = GroundKinds.TYPES.get(BakedRooms.water_terrain(catalogue, id), 0)
	if kind == GroundKinds.TYPES["SHALLOW"]:
		return 2.0
	if not kind in GroundKinds.WATER_TYPES:
		return -1.0
	return 1.0 if sea_look(catalogue, id, overlay) else 0.0

static func sea_look(catalogue: MapCatalogue, id: String, overlay: MapOverlay, sky: String = "") -> bool:
	if BakedRooms.water_terrain(catalogue, id) != "WATER" or not catalogue.room_table.has(id):
		return false
	var layout: MapLayout = catalogue.layout
	if layout.frame_of(id) != MapLayout.WORLD:
		return FrameLandFile.sea_room(layout, id) if FrameLandFile.has(catalogue, layout.frame_of(id)) else BakedRooms.flag(catalogue, id, "open_water")
	if (sky if not sky.is_empty() else BakedRooms.sky(catalogue, id)) != BakedRooms.OPEN:
		return false
	if LandRead.cell_sea(layout, layout.cell_of(id)) \
			and BakedRooms.whole(catalogue, id, "sea_words") >= 0:
		return true
	if overlay == null:
		return false
	var resolved: Dictionary = overlay.resolve(catalogue, id)
	return GroundKinds.sea_sides(resolved).size() > GroundKinds.front_sides(resolved).size()

static func water_corners(catalogue: MapCatalogue, id: String) -> Array[Vector2]:
	var layout: MapLayout = catalogue.layout
	var flows: Dictionary = WaterRead.field(catalogue)
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var result: Array[Vector2] = []
	for corner: Vector2i in [Vector2i(-1, 1), Vector2i(1, 1), Vector2i(-1, -1), Vector2i(1, -1)]:
		var total := Vector2.ZERO
		var count: int = 0
		for offset: Vector2i in [Vector2i.ZERO, Vector2i(corner.x, 0), Vector2i(0, corner.y), corner]:
			for other: Variant in layout.rooms_at(frame, cell + Vector3i(offset.x, offset.y, 0)):
				if flows.has(str(other)):
					total += WaterRead.flow(catalogue, str(other))
					count += 1
					break
		result.append(total / float(maxi(count, 1)))
	return result

static func floor_around(hole: Rect2) -> Array[Rect2]:
	var whole := Rect2(-8, -8, 16, 16)
	var cut: Rect2 = hole.intersection(whole)
	if cut.size.x <= 0.0 or cut.size.y <= 0.0:
		return [whole]
	var result: Array[Rect2] = []
	for piece: Rect2 in [Rect2(-8, -8, cut.position.x + 8, 16), Rect2(cut.end.x, -8, 8 - cut.end.x, 16),
			Rect2(cut.position.x, -8, cut.size.x, cut.position.y + 8), Rect2(cut.position.x, cut.end.y, cut.size.x, 8 - cut.end.y)]:
		if piece.size.x > 0.0001 and piece.size.y > 0.0001:
			result.append(piece)
	return result

static func water_cut(street: Rect2, water: Rect2) -> Rect2:
	var span := street.intersection(water)
	var offset := span.get_center() - street.get_center()
	var centre := Vector2(offset.x, -offset.y) / street.size * Grid.SIZE
	var size := span.size / street.size * Grid.SIZE
	return Rect2(centre - size * 0.5, size)

static func floor_without(holes: Array[Rect2]) -> Array[Rect2]:
	var parts: Array[Rect2] = [Rect2(-8, -8, 16, 16)]
	for hole: Rect2 in holes:
		var left: Array[Rect2] = []
		for part: Rect2 in parts:
			left.append_array(RectCut.less(part, hole))
		parts = left
	var kept: Array[Rect2] = []
	for part: Rect2 in parts:
		if part.size.x > 0.0001 and part.size.y > 0.0001:
			kept.append(part)
	return kept

static func with_skirt(parts: Array[Rect2], dims: Vector2) -> Array[Rect2]:
	var reach := Vector2(FLOOR_SKIRT / maxf(dims.x, 0.01), FLOOR_SKIRT / maxf(dims.y, 0.01))
	var grown: Array[Rect2] = []
	for part: Rect2 in parts:
		var from: Vector2 = part.position
		var to: Vector2 = part.end
		from.x -= reach.x if from.x <= -8.0 + 0.0001 else 0.0
		from.y -= reach.y if from.y <= -8.0 + 0.0001 else 0.0
		to.x += reach.x if to.x >= 8.0 - 0.0001 else 0.0
		to.y += reach.y if to.y >= 8.0 - 0.0001 else 0.0
		grown.append(Rect2(from, to - from))
	return grown

static func inner_floors(catalogue: MapCatalogue, id: String, knowledge: WayKnowledge) -> Array[Rect2]:
	var layout: MapLayout = catalogue.layout
	var result: Array[Rect2] = []
	var middle_units: Vector3 = RectIndex.units(layout.cell_of(id))
	var floor_height: float = middle_units.y + layout.ground.room_floor(id)
	for space: StringName in SpaceRead.fronts_from(layout, id):
		var record: Dictionary = layout.space(space)
		if not bool(record.get("inside", false)) or str(record.get("display", "")) != "miniature":
			continue
		var placed: Transform3D = layout.frame_transform(space)
		for member: String in SpaceRead.members_at(layout, space, int(record.get("front_level", 0))):
			if layout.ground.entrance_lift(member) > ElevationRead.SAME:
				continue
			if not knowledge.sees_room(catalogue, member):
				continue
			var middle: Vector3 = RectIndex.units(RectIndex.authored_cell(layout, member))
			if absf((placed * middle).y - floor_height) > INNER_LEVEL:
				continue
			var low := Vector2(INF, INF)
			var high := Vector2(-INF, -INF)
			for corner: Vector3 in [Vector3(-1, 0, -1), Vector3(1, 0, -1), Vector3(1, 0, 1), Vector3(-1, 0, 1)]:
				var at: Vector3 = placed * (middle + corner * (Grid.SIZE * 0.5 - GROUND_TUCK)) - middle_units
				low = low.min(Vector2(at.x, at.z))
				high = high.max(Vector2(at.x, at.z))
			result.append(Rect2(low, high - low))
	return result

static func raise_controls(catalogue: MapCatalogue, id: String) -> PackedFloat32Array:
	var layout: MapLayout = catalogue.layout
	var result := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
	if not ElevationRead.by_cell(layout, id):
		return result
	var frame: StringName = layout.frame_of(id)
	var own: float = layout.ground.raise_of(id)
	var raised: Array[float] = []
	for dy: int in [-1, 0, 1]:
		for dx: int in [-1, 0, 1]:
			var room: String = id if dx == 0 and dy == 0 \
				else ElevationRead.standing_in(layout, layout.rooms_at(frame, layout.around_cell(id, dx, dy)), id)
			raised.append(layout.ground.raise_of(room) if not room.is_empty() else 0.0)
	var sides: Array[int] = [3, 7, 5, 1]
	for side: int in range(4):
		result[1 + side] = (raised[sides[side]] - own) * 0.5
	var corners: Array = [[3, 7, 6], [5, 7, 8], [5, 1, 2], [3, 1, 0]]
	for k: int in range(4):
		var total: float = own
		for index: int in corners[k]:
			total += raised[index]
		result[5 + k] = total / 4.0 - own
	return result
