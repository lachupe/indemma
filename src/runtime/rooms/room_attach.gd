class_name RoomAttach
extends RefCounted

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
	var mean: Array = CoverCodecs.LAYER_TABLE[layer]
	return Vector4(mean[0], mean[1], mean[2], layer)

static func bind_floor_maps(catalogue: MapCatalogue, maps: Dictionary[String, Texture]) -> void:
	if catalogue == null:
		return
	if maps.is_empty():
		catalogue.derived_drop(FLOOR_MAPS)
		return
	var params: Dictionary = {
		"floor_grain_on": true,
		"earth_sample": floor_sample(CoverCodecs.LAYER_PACKED_EARTH),
		"gravel_sample": floor_sample(CoverCodecs.LAYER_GRAVEL),
		"stone_sample": floor_sample(CoverCodecs.LAYER_GRANITE),
		"rock_sample": floor_sample(CoverCodecs.LAYER_CAVE_ROCK),
	}
	params.merge(maps)
	catalogue.derived_set(FLOOR_MAPS, GroundProducer.LAND, params)

const WALL_CARRY: float = 4.0
const WALL_JOIN: float = 0.5
const WALL_TAPER: float = 1.5
const GATE_HALF_WIDTH: float = 2.2
const DOOR_HALF_WIDTH: float = 0.9

static func frontage_span(rect: Rect2, neighbour: Rect2, side: int) -> Vector2:
	return local_span(rect, RectIndex.overlap_along(rect, neighbour, side), side)

static func local_span(rect: Rect2, along: Vector2, side: int) -> Vector2:
	var axis := 1 - side % 2
	var span := along - Vector2.ONE * rect.get_center()[axis]
	return (Vector2(-span.y, -span.x) if axis == 1 else span) * Grid.SIZE

static func at_end(span: Vector2, half: float, high: bool) -> bool:
	return span.y >= half - WALL_JOIN if high else span.x <= WALL_JOIN - half

static func face_opening(face: Dictionary, side: int, size: Vector2, scale: float) -> Vector2:
	if face.is_empty():
		return Vector2.ZERO
	var opening := WayObject.window_transform(face).origin
	var width := TypedRead.num(TypedRead.dict(face, "window"), "width")
	return Vector2((opening.z if side % 2 == 0 else opening.x) * size[1 - side % 2], width * 0.5 * scale)

static func clipped_opening(opening: Vector2, reach: float) -> Vector2:
	var low := maxf(opening.x - opening.y, -reach)
	var high := minf(opening.x + opening.y, reach)
	if high <= low:
		return Vector2.ZERO
	if low == opening.x - opening.y and high == opening.x + opening.y:
		return opening
	return Vector2((low + high) * 0.5, (high - low) * 0.5)

static func way_opening(catalogue: MapCatalogue, id: String, side: int, lane: Vector4) -> Vector2:
	var face := StreetDressing.way_on(catalogue, id, side) if lane.y > 0.0 else HouseDoor.known_face(catalogue, id, Grid.SIDES[side])
	var scale := MapLayout.room_scale(catalogue.layout, id)
	var opening := face_opening(face, side, catalogue.layout.rect_of(id).size, scale)
	if lane.y > 0.0 and side % 2 != int(lane.w) and opening.y > 0.0:
		var middle := Vector2(StreetDressing.lane_bend(catalogue, id)[side / 2] * scale, 0.0)
		var clipped := clipped_opening(opening - middle, StreetDressing.open_edge(lane, side, StreetDressing.breadth(catalogue, id)[1 - side % 2]) * scale)
		return clipped + middle if clipped.y > 0.0 else clipped
	return opening

static func unframed(catalogue: MapCatalogue, id: String, side: int) -> bool:
	return TypedRead.text(WayRecords.side_row(catalogue, id, Grid.SIDES[side]), "kind") == "open"

static func passage(search: WallSearch, side: int, lane: Vector4, opening: Vector2) -> Vector2:
	var far := TypedRead.text(HouseDoor.known_face(search.catalogue, search.id, Grid.SIDES[side]), "far")
	if opening.y == 0.0 or not search.beside[side].has(far) or not open_sky(search.catalogue, far):
		return opening
	var beyond := HouseKitCrown.street_widths(far)
	if (lane.y > 0.0) == (beyond.y > 0.0) and not unframed(search.catalogue, search.id, side):
		return opening
	if (lane.y > 0.0 and beyond.y > 0.0) or (lane.y == 0.0 and beyond.y == 0.0 and not search.closes(side)):
		return Vector2(opening.x, -opening.y)
	var back := (side + 2) % 4
	if DiscoveryPolicy.secret_either(search.catalogue, far, back, search.catalogue.layout.beside(far, back)):
		return Vector2.ZERO
	var across := way_opening(search.catalogue, far, back, beyond)
	if across.y == 0.0:
		return opening
	var axis := 1 - side % 2
	var offset := (search.catalogue.layout.rect_of(far).get_center() - search.rect.get_center())[axis] * Grid.SIZE
	var middle := across.x + (-offset if axis == 1 else offset)
	var low := maxf(opening.x - opening.y, middle - across.y)
	var high := minf(opening.x + opening.y, middle + across.y)
	return Vector2((low + high) * 0.5, (high - low) * 0.5) if high > low else Vector2(opening.x, -opening.y)

static func doorway(search: WallSearch, side: int, walls: Array[Dictionary], lane: Vector4) -> Vector2:
	var way := way_opening(search.catalogue, search.id, side, lane)
	var opening := passage(search, side, lane, way)
	if way.y != 0.0 and opening.y == 0.0:
		return Vector2.ZERO
	for wall: Dictionary in walls:
		if opening.y == 0.0 and wall["half"] != 0.0:
			var span: Vector2 = wall["span"]
			opening = Vector2((span.x + span.y) * 0.5, wall["half"] * search.scale)
	if opening.y == 0.0 or DiscoveryPolicy.secret_either(search.catalogue, search.id, side, search.beside[side]):
		return Vector2.ZERO
	return opening

static func open_ground(view: MapRoomView, catalogue: MapCatalogue) -> bool:
	return FloorLook.weathered(catalogue, view.id)

static func open_sky(catalogue: MapCatalogue, id: String) -> bool:
	return FloorLook.weathered(catalogue, id)

static func wall_pieces(facts: Dictionary, rect: Rect2, side: int) -> Array[Dictionary]:
	var walls: Array[Dictionary] = []
	var pieces: Array = facts[ShellFacts.PIECES] if facts[ShellFacts.SEGMENTED] else [facts]
	for piece: Dictionary in pieces:
		if piece[ShellFacts.KIND] == "none":
			continue
		var along := Vector2(piece["from"], piece["to"]) if piece.has("from") else RoomSpots.side_span(rect, side)
		var half := DOOR_HALF_WIDTH if piece[ShellFacts.DOOR] else -GATE_HALF_WIDTH if piece[ShellFacts.OPENING] else 0.0
		walls.append({"span": local_span(rect, along, side), "half": half})
	return walls

static func joined_runs(spans: Array) -> Array[Vector2]:
	var sorted := spans.duplicate()
	sorted.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var runs: Array[Vector2] = []
	for span: Vector2 in sorted:
		if not runs.is_empty() and span.x <= runs[-1].y + WALL_JOIN:
			runs[-1].y = maxf(runs[-1].y, span.y)
		else:
			runs.append(span)
	runs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y - a.x > b.y - b.x)
	return runs.slice(0, 2)

static func side_line(rect: Rect2, side: int) -> float:
	return [rect.position.x, rect.end.y, rect.end.x, rect.position.y][side]

static func ended_run(run: Vector2, half: float, low_carries: bool, high_carries: bool) -> Vector2:
	var low := -half - WALL_CARRY if low_carries and run.x <= WALL_JOIN - half else maxf(run.x, WALL_TAPER - half)
	var high := half + WALL_CARRY if high_carries and run.y >= half - WALL_JOIN else minf(run.y, half - WALL_TAPER)
	return Vector2(low, high)

static func wall_foot(side: int, runs: Array, lane: Vector4, across: float = 1.0, kept: bool = false) -> float:
	if runs.is_empty():
		return 0.0
	if lane.y > 0.0 and side % 2 == int(lane.w):
		var edge := StreetDressing.lane_edge(lane, 0.0, across)
		return StreetDressing.HALF * across - (maxf(edge, StreetDressing.ordinary_edge(across)) if kept else edge)
	return StreetDressing.SIDEWALK_WIDTH + StreetDressing.CURB_WIDTH * 0.5

static func paved(catalogue: MapCatalogue, id: String) -> Array:
	return StreetDressing.pavement_runs(id, catalogue) if StreetDressing.is_street(catalogue, id) else [[], [], [], []]

static func frontage(view: MapRoomView, search: WallSearch) -> Dictionary:
	var rect := search.rect
	var street := HouseKitCrown.street_widths(view.id) if view.terrain == "CITY" else Vector4.ZERO
	var profile := HouseKitCrown.street_profile(view.id) if street.y > 0.0 else {}
	var paths: Array = []
	var spans: Array = [[], [], [], []]
	var centres := Vector4.ZERO
	var widths := Vector4.ZERO
	var feet := Vector4.ZERO
	var kept_sides := Vector4.ZERO
	var found := false
	for side: int in Grid.SIDES.size():
		var walls := wall_pieces(view.shell_facts.sides[side], rect, side)
		var here: Array = search.houses[side].duplicate()
		for wall: Dictionary in walls:
			here.append(wall["span"])
		if here.is_empty() and street.y == 0.0 and not search.meets_lane(side):
			continue
		if paths.is_empty():
			paths = paved(search.catalogue, search.id)
		var access := doorway(search, side, walls, street)
		centres[side] = access.x
		widths[side] = access.y
		var half := rect.size[1 - side % 2] * Grid.SIZE * 0.5
		var runs: Array[Vector2] = []
		for run: Vector2 in joined_runs(here):
			var ended := ended_run(run, half, at_end(run, half, false) and search.carries_on(side, false),
				at_end(run, half, true) and search.carries_on(side, true))
			if ended.y > ended.x:
				runs.append(ended)
		spans[side] = runs
		found = found or not runs.is_empty() or access.y > 0.0
		var flank: int = 2 if street.w > 0.5 else 0
		var kept := street.y > 0.0 and side % 2 == int(street.w) and StreetDressing.keeps_width(profile, street, flank, signf(RectIndex.side_normal(side)[flank]), search.units[side % 2])
		kept_sides[side] = 1.0 if kept else 0.0
		feet[side] = wall_foot(side, paths[side], street, search.units[side % 2], kept) * search.scale
	if not found and street.y == 0.0:
		return {}
	var params := {"wall_runs": RoadLines.span_vectors(spans), "wall_feet": feet, "entry_centres": centres, "entry_half_widths": widths, "has_frontage": found}
	if street.y > 0.0:
		street_surface(params, profile, street, StreetDressing.lane_bend(search.catalogue, view.id), kept_sides)
	return params

static func street_surface(params: Dictionary, profile: Dictionary, street: Vector4, bend: Vector2, kept_sides: Vector4) -> void:
	params["kept_sides"] = kept_sides
	var worn := TypedRead.flag(profile, "worn_lane")
	if worn or kept_sides.dot(Vector4.ONE) < 2.0 or bend != Vector2.ZERO:
		params["street_widths"] = street
		params["street_bend"] = bend
		params["worn_lane"] = worn

static func floor_shader(cut: bool = false) -> Shader:
	return LAND_CUT_FLOOR if cut else LAND_FLOOR

static func ground_material(catalogue: MapCatalogue, params: Dictionary, yard: bool = false, picture: FloorPicture = null) -> ShaderMaterial:
	var shader := floor_shader(params.get("land_sides", Vector4.ZERO) != Vector4.ZERO)
	if catalogue != null:
		var maps: Variant = catalogue.derived_get(FLOOR_MAPS, GroundProducer.LAND)
		if maps is Dictionary:
			params = params.merged(maps)
			if yard and RenderPath.method() != "gl_compatibility":
				params["yard_sample"] = floor_sample(CoverCodecs.LAYER_WORN_GROUND)
	var land := MaterialLibrary.of_shader(shader, FloorSlots.inputs_for(params, picture)) as ShaderMaterial
	land.set_meta(FloorSlots.FACTS_META, FloorSlots.facts_of(params))
	land.set_meta(Palette.OVER_SHADER, LAND_CUT_FLOOR if shader == LAND_CUT_FLOOR else LAND_OVER_FLOOR)
	if picture != null:
		picture.attach(land)
	return land

static func set_land_fact(material: ShaderMaterial, inputs: Dictionary, name: String) -> void:
	if StringName(name) in FloorSlots.FITTED:
		FloorSlots.set_fact(material, StringName(name), inputs[name])
	elif StringName(name) in FloorSlots.PASSED:
		material.set_shader_parameter(name, inputs[name])
		Palette.follow(material)

static func warm_drawn() -> Array[Dictionary]:
	var warm: Array[Dictionary] = []
	for terrain_type: int in WARM_FLOORS:
		warm.append({"terrain_type": terrain_type})
	warm.append({"terrain_type": 0, "land_sides": Vector4(1.0, 0.0, 0.0, 0.0)})
	var drawn: Array[Dictionary] = []
	for params: Dictionary in warm:
		for mesh: ArrayMesh in warm_floor_meshes():
			var piece := MeshInstance3D.new()
			piece.mesh = mesh
			piece.material_override = ground_material(null, params)
			drawn.append({"piece": piece})
	for mesh: ArrayMesh in warm_floor_meshes():
		var under := MeshInstance3D.new()
		under.mesh = mesh
		under.material_override = Palette.faded(ground_material(null, {"terrain_type": WARM_FLOORS[0]}))
		drawn.append({"piece": under})
	return drawn

static func warm_floor_meshes() -> Array[ArrayMesh]:
	var lifted := PackedFloat32Array()
	lifted.resize(ReliefMaths.LIFT_AT + 10)
	var meshes: Array[ArrayMesh] = []
	for arrays: Array in [GroundProducer.flat_arrays([Rect2(0.0, 0.0, 1.0, 1.0)], 0.0),
			GroundProducer.relief_arrays(lifted, [], 0.0, PackedFloat32Array(), PackedFloat32Array())]:
		var mesh := ArrayMesh.new()
		GpuReadback.add_shown(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
		meshes.append(mesh)
	return meshes

static func ground(view: MapRoomView, sink: RoomSink, plans: RoomPlans, picture: FloorPicture = null) -> void:
	var ground_batches: Array[Dictionary] = sink.of_part(RoomSink.GROUND)
	if ground_batches.is_empty():
		return
	var batch: Dictionary = ground_batches[0]
	var record: Dictionary = batch["record"]
	var catalogue := view.catalogue_of()
	var params := TypedRead.dict(record, "params")
	var yard := false
	if open_ground(view, catalogue):
		params = params.merged({"weathered": true})
		if batch["key"] == GroundProducer.LAND:
			var search := WallSearch.new(catalogue, view.id)
			params = params.merged(frontage(view, search))
			yard = view.terrain == "FIELD" and search.houses.any(func(spans: Array) -> bool: return not spans.is_empty())
			if yard:
				params = params.merged({"has_frontage": true})
	var transform: Transform3D = record.get("transform", Transform3D.IDENTITY)
	var undrawn: bool = bool(record.get("hidden", false)) or view.has_meta(CaveRoomField.META) or RockTop.stands_on_one(catalogue, view.id)
	view.floor_inputs = params.duplicate()
	view.floor_laid = true
	view.floor_undrawn = undrawn
	view.floor_transform = transform
	view.floor_picture = picture
	var relief: bool = bool(record.get("relief", false))
	if undrawn and not relief:
		return
	var mesh: ArrayMesh = null if relief else HouseInside.floor_within(catalogue, view.id)
	if mesh == null:
		mesh = sink.floors[0] if not sink.floors.is_empty() else ground_mesh(batch, plans)
	if relief:
		view.set_meta("floor_mesh", mesh)
	if undrawn:
		return
	var node := MeshInstance3D.new()
	node.name = GROUND_NODE
	node.transform = transform
	node.mesh = mesh
	view.floor_look = ground_material(catalogue, params, yard, picture)
	node.material_override = view.floor_look
	DrawReach.none(node)
	for told: Signal in [node.visibility_changed, node.tree_entered, node.tree_exited]:
		told.connect(view.floor_changed.emit)
	RoomGroundFrame.ground_node(view).add_child(node)

static func floor_material(view: MapRoomView) -> ShaderMaterial:
	var surface: MeshInstance3D = view.get_node_or_null("Ground/" + GROUND_NODE) as MeshInstance3D
	return PieceSurfaces.own_override(surface) as ShaderMaterial if surface != null else null

static func floor_look(view: MapRoomView) -> ShaderMaterial:
	if view.floor_look == null and view.floor_laid:
		view.floor_look = ground_material(view.catalogue_of(), view.floor_inputs, false, view.floor_picture)
	return view.floor_look

static func set_floor_fact(view: MapRoomView, name: String, value: Variant) -> void:
	view.floor_inputs[name] = value
	if name in ["terrain_type", "floor_kind"]:
		MapTerrain.refresh_sheet(view)
	if view.floor_look != null:
		set_land_fact(view.floor_look, view.floor_inputs, name)

static func ground_mesh(batch: Dictionary, plans: RoomPlans) -> ArrayMesh:
	if not RoomSink.whole(batch) and plans != null:
		return plans.defer_floor(batch[GroundProducer.INPUTS])
	return RoomFill.make_floor(batch)
