class_name RoomAttach
extends RefCounted
const LapSpy_room_attach = preload("res://tools/lap_spy.gd")

const GROUND_NODE: String = "TerrainSurface"
const LAND_FLOOR: Shader = preload("res://src/runtime/world/shaders/terrain_floor.gdshader")
const LAND_CUT_FLOOR: Shader = preload("res://src/runtime/world/shaders/terrain_floor_cut.gdshader")
const LAND_OVER_FLOOR: Shader = preload("res://src/runtime/world/shaders/terrain_floor_over.gdshader")
const WARM_FLOORS: Array[int] = [0]

const FLOOR_MAPS: StringName = &"room_floor_maps"

class WallSearch:
	extends RefCounted

	var catalogue: MapCatalogue
	var id: String
	var rect: Rect2
	var units: Vector2
	var scale: float
	var owners: Dictionary
	var beside: Array[Array] = []
	var houses: Array[Array] = []
	var closed: Dictionary[int, bool] = {}

	func _init(map: MapCatalogue, room: String) -> void:
		catalogue = map
		id = room
		rect = map.layout.rect_of(room)
		units = StreetDressing.breadth(map, room)
		scale = MapLayout.room_scale(map.layout, room)
		owners = BuildingIndex.resolved(map, "owners")
		for side: int in Grid.SIDES.size():
			var next: Array = map.layout.beside(room, side)
			var spans: Array[Vector2] = []
			for other: String in next:
				if is_house(other):
					var span := RoomAttach.frontage_span(rect, map.layout.rect_of(other), side)
					if span.y > span.x:
						spans.append(span)
			beside.append(next)
			houses.append(spans)

	func is_house(room: String) -> bool:
		return owners.has(room) \
			or (BakedRooms.sky(catalogue, room) == BakedRooms.ROOFED and catalogue.layout.terrain_of(room) in ["CITY", "INDOORS"])

	func meets_lane(side: int) -> bool:
		return beside[side].any(func(other: String) -> bool:
			return HouseKitCrown.street_widths(other).y > 0.0 and RoomAttach.open_sky(catalogue, other))

	func shut(room: String, side: int) -> bool:
		return KnownExits.closure_on(catalogue, room, side)[ShellFacts.KIND] != "none"

	func own_wall(side: int, high: bool) -> bool:
		var half := rect.size[1 - side % 2] * Grid.SIZE * 0.5
		for span: Vector2 in houses[side]:
			if RoomAttach.at_end(span, half, high):
				return true
		return closes(side)

	func closes(side: int) -> bool:
		if not closed.has(side):
			closed[side] = shut(id, side)
		return closed[side]

	func walled(room: String, side: int, high: bool) -> bool:
		if shut(room, side):
			return true
		var area := catalogue.layout.rect_of(room)
		var half := area.size[1 - side % 2] * Grid.SIZE * 0.5
		for other: String in catalogue.layout.beside(room, side):
			if RoomAttach.at_end(RoomAttach.frontage_span(area, catalogue.layout.rect_of(other), side), half, high) and is_house(other):
				return true
		return false

	func carries_on(side: int, high: bool) -> bool:
		var turn := (2 if high else 0) if side % 2 == 1 else (3 if high else 1)
		if own_wall(turn, side >= 2):
			return true
		var line := RoomAttach.side_line(rect, side)
		for other: String in beside[turn]:
			if is_equal_approx(RoomAttach.side_line(catalogue.layout.rect_of(other), side), line) and RoomAttach.open_sky(catalogue, other) \
					and walled(other, side, not high):
				return true
		return false

static func floor_sample(layer: int) -> Vector4:
	LapSpy_room_attach.lap("room_attach:88")
	var mean: Array = CoverCodecs.LAYER_TABLE[layer]
	LapSpy_room_attach.lap("room_attach:89")
	return Vector4(mean[0], mean[1], mean[2], layer)

static func bind_floor_maps(catalogue: MapCatalogue, maps: Dictionary[String, Texture]) -> void:
	LapSpy_room_attach.lap("room_attach:92")
	if catalogue == null:
		LapSpy_room_attach.lap("room_attach:93")
		return
	LapSpy_room_attach.lap("room_attach:94")
	if maps.is_empty():
		LapSpy_room_attach.lap("room_attach:95")
		catalogue.derived_drop(FLOOR_MAPS)
		LapSpy_room_attach.lap("room_attach:96")
		return
	LapSpy_room_attach.lap("room_attach:97")
	var params: Dictionary = {
		"floor_grain_on": true,
		"earth_sample": floor_sample(CoverCodecs.LAYER_PACKED_EARTH),
		"gravel_sample": floor_sample(CoverCodecs.LAYER_GRAVEL),
		"stone_sample": floor_sample(CoverCodecs.LAYER_GRANITE),
		"rock_sample": floor_sample(CoverCodecs.LAYER_CAVE_ROCK),
	}
	LapSpy_room_attach.lap("room_attach:104")
	params.merge(maps)
	LapSpy_room_attach.lap("room_attach:105")
	catalogue.derived_set(FLOOR_MAPS, GroundProducer.LAND, params)

const WALL_CARRY: float = 4.0
const WALL_JOIN: float = 0.5
const WALL_TAPER: float = 1.5
const GATE_HALF_WIDTH: float = 2.2
const DOOR_HALF_WIDTH: float = 0.9

static func frontage_span(rect: Rect2, neighbour: Rect2, side: int) -> Vector2:
	LapSpy_room_attach.lap("room_attach:114")
	return local_span(rect, RectIndex.overlap_along(rect, neighbour, side), side)

static func local_span(rect: Rect2, along: Vector2, side: int) -> Vector2:
	LapSpy_room_attach.lap("room_attach:117")
	var axis := 1 - side % 2
	LapSpy_room_attach.lap("room_attach:118")
	var span := along - Vector2.ONE * rect.get_center()[axis]
	LapSpy_room_attach.lap("room_attach:119")
	return (Vector2(-span.y, -span.x) if axis == 1 else span) * Grid.SIZE

static func at_end(span: Vector2, half: float, high: bool) -> bool:
	LapSpy_room_attach.lap("room_attach:122")
	return span.y >= half - WALL_JOIN if high else span.x <= WALL_JOIN - half

static func face_opening(face: Dictionary, side: int, size: Vector2, scale: float) -> Vector2:
	LapSpy_room_attach.lap("room_attach:125")
	if face.is_empty():
		LapSpy_room_attach.lap("room_attach:126")
		return Vector2.ZERO
	LapSpy_room_attach.lap("room_attach:127")
	var opening := WayObject.window_transform(face).origin
	LapSpy_room_attach.lap("room_attach:128")
	var width := TypedRead.num(TypedRead.dict(face, "window"), "width")
	LapSpy_room_attach.lap("room_attach:129")
	return Vector2((opening.z if side % 2 == 0 else opening.x) * size[1 - side % 2], width * 0.5 * scale)

static func clipped_opening(opening: Vector2, reach: float) -> Vector2:
	LapSpy_room_attach.lap("room_attach:132")
	var low := maxf(opening.x - opening.y, -reach)
	LapSpy_room_attach.lap("room_attach:133")
	var high := minf(opening.x + opening.y, reach)
	LapSpy_room_attach.lap("room_attach:134")
	if high <= low:
		LapSpy_room_attach.lap("room_attach:135")
		return Vector2.ZERO
	LapSpy_room_attach.lap("room_attach:136")
	if low == opening.x - opening.y and high == opening.x + opening.y:
		LapSpy_room_attach.lap("room_attach:137")
		return opening
	LapSpy_room_attach.lap("room_attach:138")
	return Vector2((low + high) * 0.5, (high - low) * 0.5)

static func way_opening(catalogue: MapCatalogue, id: String, side: int, lane: Vector4) -> Vector2:
	LapSpy_room_attach.lap("room_attach:141")
	var face := StreetDressing.way_on(catalogue, id, side) if lane.y > 0.0 else HouseDoor.known_face(catalogue, id, Grid.SIDES[side])
	LapSpy_room_attach.lap("room_attach:142")
	var scale := MapLayout.room_scale(catalogue.layout, id)
	LapSpy_room_attach.lap("room_attach:143")
	var opening := face_opening(face, side, catalogue.layout.rect_of(id).size, scale)
	LapSpy_room_attach.lap("room_attach:144")
	if lane.y > 0.0 and side % 2 != int(lane.w) and opening.y > 0.0:
		LapSpy_room_attach.lap("room_attach:145")
		var middle := Vector2(StreetDressing.lane_bend(catalogue, id)[side / 2] * scale, 0.0)
		LapSpy_room_attach.lap("room_attach:146")
		var clipped := clipped_opening(opening - middle, StreetDressing.open_edge(lane, side, StreetDressing.breadth(catalogue, id)[1 - side % 2]) * scale)
		LapSpy_room_attach.lap("room_attach:147")
		return clipped + middle if clipped.y > 0.0 else clipped
	LapSpy_room_attach.lap("room_attach:148")
	return opening

static func unframed(catalogue: MapCatalogue, id: String, side: int) -> bool:
	LapSpy_room_attach.lap("room_attach:151")
	return TypedRead.text(WayRecords.side_row(catalogue, id, Grid.SIDES[side]), "kind") == "open"

static func passage(search: WallSearch, side: int, lane: Vector4, opening: Vector2) -> Vector2:
	LapSpy_room_attach.lap("room_attach:154")
	var far := TypedRead.text(HouseDoor.known_face(search.catalogue, search.id, Grid.SIDES[side]), "far")
	LapSpy_room_attach.lap("room_attach:155")
	if opening.y == 0.0 or not search.beside[side].has(far) or not open_sky(search.catalogue, far):
		LapSpy_room_attach.lap("room_attach:156")
		return opening
	LapSpy_room_attach.lap("room_attach:157")
	var beyond := HouseKitCrown.street_widths(far)
	LapSpy_room_attach.lap("room_attach:158")
	if (lane.y > 0.0) == (beyond.y > 0.0) and not unframed(search.catalogue, search.id, side):
		LapSpy_room_attach.lap("room_attach:159")
		return opening
	LapSpy_room_attach.lap("room_attach:160")
	if (lane.y > 0.0 and beyond.y > 0.0) or (lane.y == 0.0 and beyond.y == 0.0 and not search.closes(side)):
		LapSpy_room_attach.lap("room_attach:161")
		return Vector2(opening.x, -opening.y)
	LapSpy_room_attach.lap("room_attach:162")
	var back := (side + 2) % 4
	LapSpy_room_attach.lap("room_attach:163")
	if DiscoveryPolicy.secret_either(search.catalogue, far, back, search.catalogue.layout.beside(far, back)):
		LapSpy_room_attach.lap("room_attach:164")
		return Vector2.ZERO
	LapSpy_room_attach.lap("room_attach:165")
	var across := way_opening(search.catalogue, far, back, beyond)
	LapSpy_room_attach.lap("room_attach:166")
	if across.y == 0.0:
		LapSpy_room_attach.lap("room_attach:167")
		return opening
	LapSpy_room_attach.lap("room_attach:168")
	var axis := 1 - side % 2
	LapSpy_room_attach.lap("room_attach:169")
	var offset := (search.catalogue.layout.rect_of(far).get_center() - search.rect.get_center())[axis] * Grid.SIZE
	LapSpy_room_attach.lap("room_attach:170")
	var middle := across.x + (-offset if axis == 1 else offset)
	LapSpy_room_attach.lap("room_attach:171")
	var low := maxf(opening.x - opening.y, middle - across.y)
	LapSpy_room_attach.lap("room_attach:172")
	var high := minf(opening.x + opening.y, middle + across.y)
	LapSpy_room_attach.lap("room_attach:173")
	return Vector2((low + high) * 0.5, (high - low) * 0.5) if high > low else Vector2(opening.x, -opening.y)

static func doorway(search: WallSearch, side: int, walls: Array[Dictionary], lane: Vector4) -> Vector2:
	LapSpy_room_attach.lap("room_attach:176")
	var way := way_opening(search.catalogue, search.id, side, lane)
	LapSpy_room_attach.lap("room_attach:177")
	var opening := passage(search, side, lane, way)
	LapSpy_room_attach.lap("room_attach:178")
	if way.y != 0.0 and opening.y == 0.0:
		LapSpy_room_attach.lap("room_attach:179")
		return Vector2.ZERO
	LapSpy_room_attach.lap("room_attach:180")
	for wall: Dictionary in walls:
		LapSpy_room_attach.lap("room_attach:181")
		if opening.y == 0.0 and wall["half"] != 0.0:
			LapSpy_room_attach.lap("room_attach:182")
			var span: Vector2 = wall["span"]
			LapSpy_room_attach.lap("room_attach:183")
			opening = Vector2((span.x + span.y) * 0.5, wall["half"] * search.scale)
	LapSpy_room_attach.lap("room_attach:184")
	if opening.y == 0.0 or DiscoveryPolicy.secret_either(search.catalogue, search.id, side, search.beside[side]):
		LapSpy_room_attach.lap("room_attach:185")
		return Vector2.ZERO
	LapSpy_room_attach.lap("room_attach:186")
	return opening

static func open_ground(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	LapSpy_room_attach.lap("room_attach:189")
	return FloorLook.weathered(catalogue, view.id)

static func open_sky(catalogue: MapCatalogue, id: String) -> bool:
	LapSpy_room_attach.lap("room_attach:192")
	return FloorLook.weathered(catalogue, id)

static func wall_pieces(facts: Dictionary, rect: Rect2, side: int) -> Array[Dictionary]:
	LapSpy_room_attach.lap("room_attach:195")
	var walls: Array[Dictionary] = []
	LapSpy_room_attach.lap("room_attach:196")
	var pieces: Array = facts[ShellFacts.PIECES] if facts[ShellFacts.SEGMENTED] else [facts]
	LapSpy_room_attach.lap("room_attach:197")
	for piece: Dictionary in pieces:
		LapSpy_room_attach.lap("room_attach:198")
		if piece[ShellFacts.KIND] == "none":
			LapSpy_room_attach.lap("room_attach:199")
			continue
		LapSpy_room_attach.lap("room_attach:200")
		var along := Vector2(piece["from"], piece["to"]) if piece.has("from") else RoomSpots.side_span(rect, side)
		LapSpy_room_attach.lap("room_attach:201")
		var half := DOOR_HALF_WIDTH if piece[ShellFacts.DOOR] else -GATE_HALF_WIDTH if piece[ShellFacts.OPENING] else 0.0
		LapSpy_room_attach.lap("room_attach:202")
		walls.append({"span": local_span(rect, along, side), "half": half})
	LapSpy_room_attach.lap("room_attach:203")
	return walls

static func joined_runs(spans: Array) -> Array[Vector2]:
	LapSpy_room_attach.lap("room_attach:206")
	var sorted := spans.duplicate()
	LapSpy_room_attach.lap("room_attach:207")
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	LapSpy_room_attach.lap("room_attach:208")
	var runs: Array[Vector2] = []
	LapSpy_room_attach.lap("room_attach:209")
	for span: Vector2 in sorted:
		LapSpy_room_attach.lap("room_attach:210")
		if not runs.is_empty() and span.x <= runs[-1].y + WALL_JOIN:
			LapSpy_room_attach.lap("room_attach:211")
			runs[-1].y = maxf(runs[-1].y, span.y)
		else:
			LapSpy_room_attach.lap("room_attach:213")
			runs.append(span)
	LapSpy_room_attach.lap("room_attach:214")
	runs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y - a.x > b.y - b.x)
	LapSpy_room_attach.lap("room_attach:215")
	return runs.slice(0, 2)

static func side_line(rect: Rect2, side: int) -> float:
	LapSpy_room_attach.lap("room_attach:218")
	return [rect.position.x, rect.end.y, rect.end.x, rect.position.y][side]

static func ended_run(run: Vector2, half: float, low_carries: bool, high_carries: bool) -> Vector2:
	LapSpy_room_attach.lap("room_attach:221")
	var low := -half - WALL_CARRY if low_carries and run.x <= WALL_JOIN - half else maxf(run.x, WALL_TAPER - half)
	LapSpy_room_attach.lap("room_attach:222")
	var high := half + WALL_CARRY if high_carries and run.y >= half - WALL_JOIN else minf(run.y, half - WALL_TAPER)
	LapSpy_room_attach.lap("room_attach:223")
	return Vector2(low, high)

static func wall_foot(side: int, runs: Array, lane: Vector4, across: float = 1.0, kept: bool = false) -> float:
	LapSpy_room_attach.lap("room_attach:226")
	if runs.is_empty():
		LapSpy_room_attach.lap("room_attach:227")
		return 0.0
	LapSpy_room_attach.lap("room_attach:228")
	if lane.y > 0.0 and side % 2 == int(lane.w):
		LapSpy_room_attach.lap("room_attach:229")
		var edge := StreetDressing.lane_edge(lane, 0.0, across)
		LapSpy_room_attach.lap("room_attach:230")
		return StreetDressing.HALF * across - (maxf(edge, StreetDressing.ordinary_edge(across)) if kept else edge)
	LapSpy_room_attach.lap("room_attach:231")
	return StreetDressing.SIDEWALK_WIDTH + StreetDressing.CURB_WIDTH * 0.5

static func paved(catalogue: MapCatalogue, id: String) -> Array:
	LapSpy_room_attach.lap("room_attach:234")
	return StreetDressing.pavement_runs(id, catalogue) if StreetDressing.is_street(catalogue, id) else [[], [], [], []]

static func frontage(view: MapRoomView, search: WallSearch) -> Dictionary:
	LapSpy_room_attach.lap("room_attach:237")
	var rect := search.rect
	LapSpy_room_attach.lap("room_attach:238")
	var street := HouseKitCrown.street_widths(view.id) if view.terrain == "CITY" else Vector4.ZERO
	LapSpy_room_attach.lap("room_attach:239")
	var profile := HouseKitCrown.street_profile(view.id) if street.y > 0.0 else {}
	LapSpy_room_attach.lap("room_attach:240")
	var paths: Array = []
	LapSpy_room_attach.lap("room_attach:241")
	var spans: Array = [[], [], [], []]
	LapSpy_room_attach.lap("room_attach:242")
	var centres := Vector4.ZERO
	LapSpy_room_attach.lap("room_attach:243")
	var widths := Vector4.ZERO
	LapSpy_room_attach.lap("room_attach:244")
	var feet := Vector4.ZERO
	LapSpy_room_attach.lap("room_attach:245")
	var kept_sides := Vector4.ZERO
	LapSpy_room_attach.lap("room_attach:246")
	var found := false
	LapSpy_room_attach.lap("room_attach:247")
	for side: int in Grid.SIDES.size():
		LapSpy_room_attach.lap("room_attach:248")
		var walls := wall_pieces(view.shell_facts.sides[side], rect, side)
		LapSpy_room_attach.lap("room_attach:249")
		var here: Array = search.houses[side].duplicate()
		LapSpy_room_attach.lap("room_attach:250")
		for wall: Dictionary in walls:
			LapSpy_room_attach.lap("room_attach:251")
			here.append(wall["span"])
		LapSpy_room_attach.lap("room_attach:252")
		if here.is_empty() and street.y == 0.0 and not search.meets_lane(side):
			LapSpy_room_attach.lap("room_attach:253")
			continue
		LapSpy_room_attach.lap("room_attach:254")
		if paths.is_empty():
			LapSpy_room_attach.lap("room_attach:255")
			paths = paved(search.catalogue, search.id)
		LapSpy_room_attach.lap("room_attach:256")
		var access := doorway(search, side, walls, street)
		LapSpy_room_attach.lap("room_attach:257")
		centres[side] = access.x
		LapSpy_room_attach.lap("room_attach:258")
		widths[side] = access.y
		LapSpy_room_attach.lap("room_attach:259")
		var half := rect.size[1 - side % 2] * Grid.SIZE * 0.5
		LapSpy_room_attach.lap("room_attach:260")
		var runs: Array[Vector2] = []
		LapSpy_room_attach.lap("room_attach:261")
		for run: Vector2 in joined_runs(here):
			LapSpy_room_attach.lap("room_attach:262")
			var ended := ended_run(run, half, at_end(run, half, false) and search.carries_on(side, false),
				at_end(run, half, true) and search.carries_on(side, true))
			LapSpy_room_attach.lap("room_attach:264")
			if ended.y > ended.x:
				LapSpy_room_attach.lap("room_attach:265")
				runs.append(ended)
		LapSpy_room_attach.lap("room_attach:266")
		spans[side] = runs
		LapSpy_room_attach.lap("room_attach:267")
		found = found or not runs.is_empty() or access.y > 0.0
		LapSpy_room_attach.lap("room_attach:268")
		var flank: int = 2 if street.w > 0.5 else 0
		LapSpy_room_attach.lap("room_attach:269")
		var kept := street.y > 0.0 and side % 2 == int(street.w) and StreetDressing.keeps_width(profile, street, flank, signf(RectIndex.side_normal(side)[flank]), search.units[side % 2])
		LapSpy_room_attach.lap("room_attach:270")
		kept_sides[side] = 1.0 if kept else 0.0
		LapSpy_room_attach.lap("room_attach:271")
		feet[side] = wall_foot(side, paths[side], street, search.units[side % 2], kept) * search.scale
	LapSpy_room_attach.lap("room_attach:272")
	if not found and street.y == 0.0:
		LapSpy_room_attach.lap("room_attach:273")
		return {}
	LapSpy_room_attach.lap("room_attach:274")
	var params := {"wall_runs": RoadLines.span_vectors(spans), "wall_feet": feet, "entry_centres": centres, "entry_half_widths": widths, "has_frontage": found}
	LapSpy_room_attach.lap("room_attach:275")
	if street.y > 0.0:
		LapSpy_room_attach.lap("room_attach:276")
		street_surface(params, profile, street, StreetDressing.lane_bend(search.catalogue, view.id), kept_sides)
	LapSpy_room_attach.lap("room_attach:277")
	return params

static func street_surface(params: Dictionary, profile: Dictionary, street: Vector4, bend: Vector2, kept_sides: Vector4) -> void:
	LapSpy_room_attach.lap("room_attach:280")
	params["kept_sides"] = kept_sides
	LapSpy_room_attach.lap("room_attach:281")
	var worn := TypedRead.flag(profile, "worn_lane")
	LapSpy_room_attach.lap("room_attach:282")
	if worn or kept_sides.dot(Vector4.ONE) < 2.0 or bend != Vector2.ZERO:
		LapSpy_room_attach.lap("room_attach:283")
		params["street_widths"] = street
		LapSpy_room_attach.lap("room_attach:284")
		params["street_bend"] = bend
		LapSpy_room_attach.lap("room_attach:285")
		params["worn_lane"] = worn

static func floor_shader(cut: bool = false) -> Shader:
	LapSpy_room_attach.lap("room_attach:288")
	return LAND_CUT_FLOOR if cut else LAND_FLOOR

static func ground_material(catalogue: MapCatalogue, params: Dictionary, yard: bool = false, picture: FloorPicture = null) -> ShaderMaterial:
	LapSpy_room_attach.lap("room_attach:291")
	var shader := floor_shader(params.get("land_sides", Vector4.ZERO) != Vector4.ZERO)
	LapSpy_room_attach.lap("room_attach:292")
	if catalogue != null:
		LapSpy_room_attach.lap("room_attach:293")
		var maps: Variant = catalogue.derived_get(FLOOR_MAPS, GroundProducer.LAND)
		LapSpy_room_attach.lap("room_attach:294")
		if maps is Dictionary:
			LapSpy_room_attach.lap("room_attach:295")
			params = params.merged(maps)
			LapSpy_room_attach.lap("room_attach:296")
			if yard and RenderPath.method() != "gl_compatibility":
				LapSpy_room_attach.lap("room_attach:297")
				params["yard_sample"] = floor_sample(CoverCodecs.LAYER_WORN_GROUND)
	LapSpy_room_attach.lap("room_attach:298")
	var land := MaterialLibrary.of_shader(shader, FloorSlots.inputs_for(params, picture)) as ShaderMaterial
	LapSpy_room_attach.lap("room_attach:299")
	land.set_meta(FloorSlots.FACTS_META, FloorSlots.facts_of(params))
	LapSpy_room_attach.lap("room_attach:300")
	land.set_meta(Palette.OVER_SHADER, LAND_CUT_FLOOR if shader == LAND_CUT_FLOOR else LAND_OVER_FLOOR)
	LapSpy_room_attach.lap("room_attach:301")
	if picture != null:
		LapSpy_room_attach.lap("room_attach:302")
		picture.attach(land)
	LapSpy_room_attach.lap("room_attach:303")
	return land

static func set_land_fact(material: ShaderMaterial, inputs: Dictionary, name: String) -> void:
	LapSpy_room_attach.lap("room_attach:306")
	if StringName(name) in FloorSlots.FITTED:
		LapSpy_room_attach.lap("room_attach:307")
		FloorSlots.set_fact(material, StringName(name), inputs[name])
	elif StringName(name) in FloorSlots.PASSED:
		LapSpy_room_attach.lap("room_attach:309")
		material.set_shader_parameter(name, inputs[name])
		LapSpy_room_attach.lap("room_attach:310")
		Palette.follow(material)

static func warm_drawn() -> Array[Dictionary]:
	LapSpy_room_attach.lap("room_attach:313")
	var warm: Array[Dictionary] = []
	LapSpy_room_attach.lap("room_attach:314")
	for terrain_type: int in WARM_FLOORS:
		LapSpy_room_attach.lap("room_attach:315")
		warm.append({"terrain_type": terrain_type})
	LapSpy_room_attach.lap("room_attach:316")
	warm.append({"terrain_type": 0, "land_sides": Vector4(1.0, 0.0, 0.0, 0.0)})
	LapSpy_room_attach.lap("room_attach:317")
	var drawn: Array[Dictionary] = []
	LapSpy_room_attach.lap("room_attach:318")
	for params: Dictionary in warm:
		LapSpy_room_attach.lap("room_attach:319")
		for mesh: ArrayMesh in warm_floor_meshes():
			LapSpy_room_attach.lap("room_attach:320")
			var piece := MeshInstance3D.new()
			LapSpy_room_attach.lap("room_attach:321")
			piece.mesh = mesh
			LapSpy_room_attach.lap("room_attach:322")
			piece.material_override = ground_material(null, params)
			LapSpy_room_attach.lap("room_attach:323")
			drawn.append({"piece": piece})
	LapSpy_room_attach.lap("room_attach:324")
	for mesh: ArrayMesh in warm_floor_meshes():
		LapSpy_room_attach.lap("room_attach:325")
		var under := MeshInstance3D.new()
		LapSpy_room_attach.lap("room_attach:326")
		under.mesh = mesh
		LapSpy_room_attach.lap("room_attach:327")
		under.material_override = Palette.faded(ground_material(null, {"terrain_type": WARM_FLOORS[0]}))
		LapSpy_room_attach.lap("room_attach:328")
		drawn.append({"piece": under})
	LapSpy_room_attach.lap("room_attach:329")
	return drawn

static func warm_floor_meshes() -> Array[ArrayMesh]:
	LapSpy_room_attach.lap("room_attach:332")
	var lifted := PackedFloat32Array()
	LapSpy_room_attach.lap("room_attach:333")
	lifted.resize(ReliefMaths.LIFT_AT + 10)
	LapSpy_room_attach.lap("room_attach:334")
	var meshes: Array[ArrayMesh] = []
	LapSpy_room_attach.lap("room_attach:335")
	for arrays: Array in [GroundProducer.flat_arrays([Rect2(0.0, 0.0, 1.0, 1.0)], 0.0),
			GroundProducer.relief_arrays(lifted, [], 0.0, PackedFloat32Array(), PackedFloat32Array())]:
		LapSpy_room_attach.lap("room_attach:337")
		var mesh := ArrayMesh.new()
		LapSpy_room_attach.lap("room_attach:338")
		GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
		LapSpy_room_attach.lap("room_attach:339")
		meshes.append(mesh)
	LapSpy_room_attach.lap("room_attach:340")
	return meshes

static func ground(view: MapRoomView, sink: RoomSink, plans: RoomPlans, picture: FloorPicture = null) -> void:
	LapSpy_room_attach.lap("room_attach:343")
	var ground_batches: Array[Dictionary] = sink.of_part(RoomSink.GROUND)
	LapSpy_room_attach.lap("room_attach:344")
	if ground_batches.is_empty():
		LapSpy_room_attach.lap("room_attach:345")
		return
	LapSpy_room_attach.lap("room_attach:346")
	var batch: Dictionary = ground_batches[0]
	LapSpy_room_attach.lap("room_attach:347")
	var record: Dictionary = batch["record"]
	LapSpy_room_attach.lap("room_attach:348")
	var catalogue := view.catalogue_of()
	LapSpy_room_attach.lap("room_attach:349")
	var params := TypedRead.dict(record, "params")
	LapSpy_room_attach.lap("room_attach:350")
	var yard := false
	LapSpy_room_attach.lap("room_attach:351")
	if open_ground(view, catalogue):
		LapSpy_room_attach.lap("room_attach:352")
		params = params.merged({"weathered": true})
		LapSpy_room_attach.lap("room_attach:353")
		if batch["key"] == GroundProducer.LAND:
			LapSpy_room_attach.lap("room_attach:354")
			var search := WallSearch.new(catalogue, view.id)
			LapSpy_room_attach.lap("room_attach:355")
			params = params.merged(frontage(view, search))
			LapSpy_room_attach.lap("room_attach:356")
			yard = view.terrain == "FIELD" and search.houses.any(func(spans: Array) -> bool: return not spans.is_empty())
			LapSpy_room_attach.lap("room_attach:357")
			if yard:
				LapSpy_room_attach.lap("room_attach:358")
				params = params.merged({"has_frontage": true})
	LapSpy_room_attach.lap("room_attach:359")
	var transform: Transform3D = record.get("transform", Transform3D.IDENTITY)
	LapSpy_room_attach.lap("room_attach:360")
	var undrawn: bool = bool(record.get("hidden", false)) or view.has_meta(CaveRoomField.META)
	LapSpy_room_attach.lap("room_attach:361")
	view.floor_inputs = params.duplicate()
	LapSpy_room_attach.lap("room_attach:362")
	view.floor_laid = true
	LapSpy_room_attach.lap("room_attach:363")
	view.floor_undrawn = undrawn
	LapSpy_room_attach.lap("room_attach:364")
	view.floor_transform = transform
	LapSpy_room_attach.lap("room_attach:365")
	view.floor_picture = picture
	LapSpy_room_attach.lap("room_attach:366")
	var relief: bool = bool(record.get("relief", false))
	LapSpy_room_attach.lap("room_attach:367")
	if undrawn and not relief:
		LapSpy_room_attach.lap("room_attach:368")
		return
	LapSpy_room_attach.lap("room_attach:369")
	var mesh: ArrayMesh = sink.floors[0] if not sink.floors.is_empty() else ground_mesh(batch, plans)
	LapSpy_room_attach.lap("room_attach:370")
	if relief:
		LapSpy_room_attach.lap("room_attach:371")
		view.set_meta("floor_mesh", mesh)
	LapSpy_room_attach.lap("room_attach:372")
	if undrawn:
		LapSpy_room_attach.lap("room_attach:373")
		return
	LapSpy_room_attach.lap("room_attach:374")
	var node := MeshInstance3D.new()
	LapSpy_room_attach.lap("room_attach:375")
	node.name = GROUND_NODE
	LapSpy_room_attach.lap("room_attach:376")
	node.transform = transform
	LapSpy_room_attach.lap("room_attach:377")
	node.mesh = mesh
	LapSpy_room_attach.lap("room_attach:378")
	view.floor_look = ground_material(catalogue, params, yard, picture)
	LapSpy_room_attach.lap("room_attach:379")
	node.material_override = view.floor_look
	LapSpy_room_attach.lap("room_attach:380")
	DrawReach.none(node)
	LapSpy_room_attach.lap("room_attach:381")
	for told: Signal in [node.visibility_changed, node.tree_entered, node.tree_exited]:
		LapSpy_room_attach.lap("room_attach:382")
		told.connect(view.floor_changed.emit)
	LapSpy_room_attach.lap("room_attach:383")
	RoomGroundFrame.ground_node(view).add_child(node)

static func floor_material(view: MapRoomView) -> ShaderMaterial:
	LapSpy_room_attach.lap("room_attach:386")
	var surface: MeshInstance3D = view.get_node_or_null("Ground/" + GROUND_NODE) as MeshInstance3D
	LapSpy_room_attach.lap("room_attach:387")
	return PieceSurfaces.own_override(surface) as ShaderMaterial if surface != null else null

static func floor_look(view: MapRoomView) -> ShaderMaterial:
	LapSpy_room_attach.lap("room_attach:390")
	if view.floor_look == null and view.floor_laid:
		LapSpy_room_attach.lap("room_attach:391")
		view.floor_look = ground_material(view.catalogue_of(), view.floor_inputs, false, view.floor_picture)
	LapSpy_room_attach.lap("room_attach:392")
	return view.floor_look

static func set_floor_fact(view: MapRoomView, name: String, value: Variant) -> void:
	LapSpy_room_attach.lap("room_attach:395")
	view.floor_inputs[name] = value
	LapSpy_room_attach.lap("room_attach:396")
	if name in ["terrain_type", "floor_kind"]:
		LapSpy_room_attach.lap("room_attach:397")
		MapTerrain.refresh_sheet(view)
	LapSpy_room_attach.lap("room_attach:398")
	if view.floor_look != null:
		LapSpy_room_attach.lap("room_attach:399")
		set_land_fact(view.floor_look, view.floor_inputs, name)

static func ground_mesh(batch: Dictionary, plans: RoomPlans) -> ArrayMesh:
	LapSpy_room_attach.lap("room_attach:402")
	if not RoomSink.whole(batch) and plans != null:
		LapSpy_room_attach.lap("room_attach:403")
		return plans.defer_floor(batch[GroundProducer.INPUTS])
	LapSpy_room_attach.lap("room_attach:404")
	return RoomFill.make_floor(batch)
