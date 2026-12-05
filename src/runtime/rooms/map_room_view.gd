class_name MapRoomView
extends Chamber

const SIZE: float = Grid.SIZE

const COLORS: Dictionary = {"FIELD": "6a7357", "FOREST": "485c45", "BRUSH": "646c55", "HILLS": "717466", "MOUNTAINS": "80827e", "ROAD": "656c5f", "CITY": "807d78", "INDOORS": "7b7368", "TUNNEL": "5e5e5d", "CAVERN": "696870", "WATER": "425154", "SHALLOW": "556361", "UNDERWATER": "303c40", "RAPIDS": "5f6d6b"}
var id: String = ""
var edge_layer: EdgeLayer = null
var drawn_view_of: Callable
var model_walled: Callable
var indoor: bool = false
var lidded: bool = false
var guides: Array[MeshInstance3D] = []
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
var masonry: String = CaveKit.DEFAULT_FAMILY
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
var aloft: bool = false
var frontage: int = 0
var sky: String = BakedRooms.OPEN
var ceiling: MeshInstance3D
var anchors: Dictionary = {}
var lamp_source: Variant = null
var stair_frames: Dictionary[String, Node3D] = {}
var miniature: bool = false
var side_steps: Array[Dictionary] = []
var ground_across := PackedColorArray()
var long_sides: Array = [[], [], [], []]
var sides_known: Array[Dictionary] = []
var segment := Transform3D.IDENTITY
var land_segment := Transform3D.IDENTITY
var ground: Node3D
var ground_sides: Array[Node3D] = [null, null, null, null]
var ground_twins: Dictionary = {}
var freed_sides: Dictionary[int, Dictionary] = {}
var _catalogue: MapCatalogue
var _overlay: MapOverlay
var _side_records: Dictionary[int, Dictionary] = {}
var room_build: RoomBuild
var bake_sides: Array[Dictionary] = []
var _piece: Dictionary = {}
var ground_facts := RoomGroundFacts.new()
var side_facts := SideFacts.new()
var tree_mood: String = ""
var tree_species: String = ""
var band_depths: Array[float] = [0.0, 0.0, 0.0, 0.0]
var band_ends: Array[Vector2] = [Vector2(-INF, INF), Vector2(-INF, INF), Vector2(-INF, INF), Vector2(-INF, INF)]
var phases: RoomPhases
var plans: RoomPlans
var soil_near: Variant = null
var plan_pending: bool = false

const MapElevation = preload("res://bake/ground/map_elevation.gd")
const CeilingScript = preload("res://src/runtime/rooms/room_ceiling.gd")
const FACE_ROCK := Color(0.64, 0.62, 0.57)
const FACE_LEAVES := Color(0.33, 0.39, 0.29)
const FACE_NOTCH: float = 1.3
const FACE_HORN: float = 0.6

func land_spans_of(catalogue: MapCatalogue, terrain_type: int) -> Array:
	return GroundEdges.land_spans(catalogue, id, terrain_type, not miniature and not has_meta("aloft") and not indoor and sky == BakedRooms.OPEN, _overlay)

func build_map_room(catalogue: MapCatalogue, overlay: MapOverlay, room_id: String,
		index: MapBuildings = null, ways_cache: Dictionary = {}) -> void:
	id = room_id
	name = "MapRoom_" + id
	_catalogue = catalogue
	_side_records.clear()
	room_build = RoomBuild.begin(self, catalogue, overlay)
	open_over = catalogue != null and catalogue.rooms.has(id) and Storeys.open_above(catalogue.layout, id)
	_overlay = overlay
	RoomGroundFrame.make_ground(self, ReliefScale.of(catalogue.layout, id))
	shape_back = RectIndex.shape_back_of(catalogue.layout, id) if catalogue != null and catalogue.rooms.has(id) else Basis.IDENTITY
	var patch: Dictionary = overlay.resolve(catalogue, id)
	terrain = PlaceFloor.terrain_of(catalogue, id)
	indoor = BakedRooms.indoor(catalogue, id)
	surfaced = (not indoor or not PlaceFloor.natural_terrain(catalogue, id).is_empty() or catalogue.layout.house_floor(id)) \
		and catalogue.layout.ground.land_holds(id)
	if surfaced:
		Placement.keep_land(self, catalogue.layout)
	sky = BakedRooms.look_sky(catalogue, id)
	lidded = index != null and not index.key_of(id).is_empty()
	biome_density = float(BakedRooms.value(catalogue, id, "biome_density"))
	region = overlay.region_of(catalogue, id)
	vegetation = clampf(float(patch.get("vegetation", 1.0)), 0.0, 4.0)
	variant = TerrainDressing.variant_of(catalogue, id, terrain, patch)
	var tint := Color(str(patch.get("ground_color", COLORS.get(terrain, "73796c"))))
	var colours: Array = Palette.for_room(patch)
	lamp_source = RoomLamps.source(patch)
	kit_tint = colours[0]
	kit_saturation = float(colours[1])
	masonry = str(patch.get("masonry", CaveRule.default_family(terrain)))
	hewn = bool(patch.get("hewn", false))
	var wears: Dictionary = BakedRooms.kit(catalogue, id)
	walls_roofed = bool(wears["roofed"])
	wall_kit = str(wears["kit"])
	culture = PlacePeople.kit_culture(catalogue, id)
	read_culture = PlacePeople.read_culture(catalogue, id)
	var said_of_room: Variant = patch.get("materials")
	things_culture = "orcish" if said_of_room is Dictionary and str((said_of_room as Dictionary).get("state", "")) == "defiled" \
		and culture != "trollish" else culture
	stone.append(make_material(Color(0.39, 0.42, 0.43)))
	trim = make_material(Color(0.52, 0.51, 0.46))
	road_data = BakedRooms.roads(catalogue, id)
	paths.assign(road_data.keys())
	for direction: String in ["up", "down"]:
		if BakedRooms.shown(catalogue, id, direction): vertical_exits.append(direction)
	anchors = RoomLayout.resolve(catalogue, overlay, id, vertical_exits, ways_cache)
	for direction: String in vertical_exits.duplicate():
		if not anchors.has("exit:" + direction):
			vertical_exits.erase(direction)
	RoomExits.keep_clear_of_spaces(self, catalogue)
	for prop: String in overlay.room_props(catalogue, id):
		if str(RoomProps.kinds().get(RoomProps.kind_of(prop), {}).get("place", "")) == "span": bridge = true
	deck_front = BakedRooms.record(catalogue, id, "waterfront_deck")
	if not deck_front.is_empty(): bridge = true
	if terrain == "CITY" and not bridge and not indoor and not BakedRooms.flag(catalogue, id, "roofed_city") \
			and BakedRooms.flag(catalogue, id, "street_like"):
		frontage = 2 if BakedRooms.flag(catalogue, id, "many_buildings") else 1
	if not bridge:
		ground_across = GroundEdges.cell_grounds(catalogue, overlay, id)
	aloft = RoomFacts.stands_aloft(catalogue, overlay, id)
	if aloft:
		set_meta("canopy", true)
		set_meta("aloft", true)
	sides_known = RoomFacts.side_facts(catalogue, id)
	if phases != null: phases.lap(RoomPhases.FACTS)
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
	side_steps.assign(steps_across(catalogue, overlay))
	RoomTrees.mark_tree_steps(self, catalogue, overlay)
	if aloft:
		RoomTrees.build_tree(self, catalogue)
	var whole: bool = MapLayout.unit_room(catalogue.layout, id)
	for side: int in range(4):
		climb_sides.append(BakedRooms.on_side(catalogue, id, "climb", side))
	if phases != null: phases.lap(RoomPhases.STEPS)
	for side: int in range(4):
		var facts: Dictionary = sides_known[side]
		var targets: Array = facts["targets"]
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
		var boundary: Dictionary = BakedEdges.closure_on(catalogue, id, side)
		if listed_openings.has(id + ":" + str(side)):
			boundary["opening"] = true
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
		door_entries.append(BakedEdges.entry_on(catalogue, id, side))
		door_faces.append(int(BakedEdges.door_on(catalogue, id, side).get("faces", 3)))
		var across: bool = false
		for other: String in facts["beside"]:
			across = across or MapElevation.joined_across(catalogue, id, side, other)
		doors_away.append(bool(boundary["door"]) and not across)
		if (bridge or not spiral_share.is_empty()) and not boundary["door"]:
			boundary_styles[side] = "none"
		if phases != null: phases.lap(RoomPhases.SIDE_FACTS)
		FrameBudget.begin(&"room.sides", id)
		build_boundary(side, boundary["opening"], boundary["door"])
		FrameBudget.end(&"room.sides")
		if phases != null: phases.lap(RoomPhases.SIDES)
		var marker: Vector3 = normals[side] * 6.5 + (facts["toward"] as Vector3)
		RoomExits.build_exit_marker(self, catalogue, Grid.SIDES[side], marker + Vector3.UP * GroundHeight.in_room(self, marker))
		guides.append(RoomExits.build_guide(self, side))
		if phases != null: phases.lap(RoomPhases.MARKERS)
	FrameBudget.begin(&"room.tail")
	RoomCliffs.build_corner_masses(self)
	RoomPlinths.build_terrace(self, catalogue, overlay)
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
		if spiral_share.is_empty() and not RoomExits.in_piece(catalogue, overlay, id, direction):
			var entry: Dictionary = BakedRooms.named(catalogue, id, direction, exits.get(direction, {}))
			build_vertical_exit(direction, RoomExits.hidden_down(self, entry, direction))
			RoomExits.build_vertical_door(self, entry, direction)
		else:
			var arrow: Label3D = way_arrow(direction)
			arrow.position = WayShape.point(anchors["exit:" + direction]) + Vector3.UP * 0.35
			RoomGroundFrame.ground_node(self).add_child(arrow)
		RoomExits.build_exit_marker(self, catalogue, direction, WayShape.point(anchors["exit:" + direction]) + Vector3.UP)
	build_way_fills()
	PathClimbs.build(self, catalogue, overlay)
	if phases != null: phases.lap(RoomPhases.WAYS)
	WayObject.hang_all(self, id, catalogue, overlay)
	sides_known = []
	soil = {}
	_catalogue = null
	_overlay = null
	_side_records.clear()
	room_build = null

const LAMP_HEIGHT: float = 2.9
const LAMP_RANGE: float = 11.0
const LAMPS: Dictionary = {
	BakedRooms.ROOFED: {"energy": 1.45, "color": Color(1.0, 0.80, 0.52)},
	BakedRooms.UNDERGROUND: {"energy": 0.0, "color": Color(0.86, 0.84, 0.78)},
}

func build_quay_edges(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	if not MapLayout.unit_room(catalogue.layout, id):
		return
	build_inside_landing(catalogue, overlay)
	if miniature:
		return
	var timber: bool = BakedRooms.flag(catalogue, id, "wharf")
	var sides: Array[int] = BakedRooms.sides(catalogue, id, "quay_sides")
	if timber:
		var planks := RoomObjectView.new()
		planks.name = "WharfFloor"
		ObjectBridges.build_wharf_floor(planks, Grid.SIZE)
		planks.position = Vector3.UP * GroundHeight.in_room(self, Vector3.ZERO)
		var first: int = sides[0] if not sides.is_empty() else -1
		if first < 0:
			var water: Array = BakedRooms.record(catalogue, id, "waterfront").get("water_sides", [])
			first = Grid.SIDES.find(str(water[0])) if not water.is_empty() else 1
		if first == 0 or first == 2:
			planks.rotation.y = PI / 2
		add_child(planks)
	for side: int in sides:
		var edge := RoomObjectView.new()
		edge.name = ("WharfEdge_" if timber else "QuayEdge_") + Grid.SIDES[side]
		edge.elven_waterfront = culture == MapRoof.ELVEN_CULTURE
		if timber:
			ObjectBridges.build_wharf_edge(edge, Grid.SIZE)
		else:
			ObjectBridges.build_quay_edge(edge, Grid.SIZE)
		edge.position = normals[side] * (Grid.SIZE / 2) + Vector3.UP * GroundHeight.in_room(self, normals[side] * (Grid.SIZE / 2 - 0.5))
		edge.rotation.y = atan2(normals[side].x, normals[side].z)
		add_child(edge)

func build_vessel_rails(catalogue: MapCatalogue) -> void:
	if str(deck_front.get("kind", "")) != BakedRooms.VESSEL or miniature or not MapLayout.unit_room(catalogue.layout, id):
		return
	for side: int in range(4):
		if not Grid.SIDES[side] in deck_front.get("water_sides", []) or not ExitRule.of_room(catalogue.rooms, id, Grid.SIDES[side]).is_empty():
			continue
		var rail := RoomObjectView.new()
		rail.name = "Bulwark_" + Grid.SIDES[side]
		if PropLooks.deck_look(deck_front) == "ferry_hull":
			ObjectBridges.build_bulwark(rail, ObjectBridges.FERRY_BEAM)
			rail.position = normals[side] * (ObjectBridges.FERRY_LENGTH / 2)
		else:
			ObjectBridges.build_bulwark(rail, Grid.SIZE)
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

func side_doorway(side: int) -> Dictionary:
	return side_record(side).get("doorway", {})

func build_inside_landing(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var landing: Dictionary = BakedRooms.record(catalogue, id, "inside_landing")
	if not landing.is_empty():
		var side: int = int(landing["side"])
		var inside := RoomObjectView.new()
		inside.name = "InsideLanding_" + Grid.SIDES[side]
		ObjectBridges.build_inside_landing(inside, Grid.SIZE, str(landing["deck"]) == "stone")
		inside.position = normals[side] * (Grid.SIZE / 2) + Vector3.UP * GroundHeight.in_room(self, normals[side] * (Grid.SIZE / 2 - 2.0))
		inside.rotation.y = atan2(normals[side].x, normals[side].z)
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
		at.y += GroundHeight.in_room(self, at)
	lamp.position = at
	lamp.light_color = settings["color"]
	lamp.light_energy = 0.0
	lamp.visible = false
	RoomLamps.mark(lamp, settings)
	lamp.add_to_group(RenderLayers.LAMP_GROUP)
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
	if miniature or aloft or sky == BakedRooms.OPEN or catalogue == null or overlay == null or not catalogue.rooms.has(id) \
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

func neighbouring_building(catalogue: MapCatalogue, index: MapBuildings, side: int, across: Variant = null) -> bool:
	if index == null:
		return false
	for neighbor: String in (across if across is Array else catalogue.layout.beside(id, side)):
		if not index.key_of(neighbor).is_empty():
			return true
	if not SpaceNesting.building_beside(catalogue.layout, id, side):
		return false
	return catalogue.discovery.building_drawn(catalogue, catalogue.layout.frame_of(id), catalogue.layout.cell_of(id) + Grid.OFFSETS[side])

func open_wide(catalogue: MapCatalogue, overlay: MapOverlay, boundary: Dictionary, across: Array) -> bool:
	if not bool(boundary.get("opening", false)) or bool(boundary.get("door", false)) or bool(boundary.get("mouth", false)) \
			or bool(boundary.get("named", false)):
		return false
	if envelope_joined(catalogue, overlay, across):
		return true
	if indoor or sky != BakedRooms.OPEN:
		return false
	for other: Variant in across:
		if str(other) == id or not catalogue.drawn(str(other)):
			continue
		if BakedRooms.indoor(catalogue, str(other)) or BakedRooms.look_sky(catalogue, str(other)) != BakedRooms.OPEN:
			return false
	return true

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

static func envelope_place(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> String:
	var envelope: Variant = overlay.resolve(catalogue, room).get("envelope")
	return str((envelope as Dictionary).get("place", "")) if envelope is Dictionary else ""

func steps_across(catalogue: MapCatalogue, overlay: MapOverlay) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for side: int in range(4):
		result.append({})
	var layout: MapLayout = catalogue.layout
	var open: bool = layout.in_open_space(id)
	if not (layout.has_elevation() or layout.has_land()) or (miniature and not open):
		return result
	var own: float = layout.ground.open_lift(id) if open else layout.ground.raise_of(id)
	if MapElevation.on_grid(layout, id) and not open:
		return result
	for side: int in range(4):
		var step: Dictionary = MapElevation.across(catalogue, id, side)
		if step.is_empty():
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
			step["relief"] = TerrainFacts.relief_of(catalogue, other, not BakedRooms.indoor(catalogue, other))
		result[side] = step
	for side: int in range(4):
		if not result[side].is_empty():
			var gate: Dictionary = gate_against(layout, side)
			if not gate.is_empty():
				result[side]["gate_hold"] = gate_hold(layout, side, gate)
	RoomFaces.face_facts(self, catalogue, overlay, result, open)
	return result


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

func gate_hold(layout: MapLayout, side: int, gate: Dictionary) -> Vector3:
	var across: String = gate["room"]
	var mine: Vector2 = layout.rect_of(id).get_center()
	var theirs: Vector2 = layout.rect_of(across).get_center()
	var along: float = -(theirs.y - mine.y) * Grid.SIZE if side % 2 == 0 else (theirs.x - mine.x) * Grid.SIZE
	var size: float = float(gate["sized"])
	return Vector3(along, size * 0.5, layout.ground.floor_gap(across, id) + size - float(gate.get("sink", 0.0)))

func build_vertical_exit(direction: String, hidden: bool = false) -> void:
	var well := Node3D.new()
	well.name = "Ascent" if direction == "up" else "Descent"
	var ground: Node3D = RoomGroundFrame.ground_node(self)
	var anchor: Dictionary = CaveShellWays.on_floor(self, ground, anchors["exit:" + direction], direction)
	anchors["exit:" + direction] = anchor
	well.position = WayShape.point(anchor)
	well.rotation.y = WayShape.exit_turn(direction, anchor)
	ground.add_child(well)
	var stairs := Node3D.new()
	stairs.name = "Pieces"
	stairs.position = -WayShape.exit_pivot(direction)
	well.add_child(stairs)
	stair_frames[direction] = stairs
	well.visible = not hidden
	var arrow: Label3D = way_arrow(direction)
	arrow.position = WayBuilder.build(self, well, stairs, direction, anchor)
	stairs.add_child(arrow); CaveShellWays.seat(well, anchor)

func laid_out(other: String) -> bool:
	return _catalogue != null and _catalogue.layout.rooms.has(other)

func way_arrow(direction: String) -> Label3D:
	var arrow := SteadyLabel.make("↑" if direction == "up" else "↓", Vector3.ZERO, Color(0.8, 0.78, 0.62), 18.0, 42, 0.01)
	arrow.name = RoomExits.WAY_ARROW + direction
	arrow.set_meta(&"way_arrow", true)
	return arrow

func natural_rock() -> bool:
	return BakedRooms.flag(_catalogue, id, "natural_ground")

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

const TREE_CROWN: float = 4.4

func face_material(leaves: bool = false, cliff: bool = false) -> ShaderMaterial:
	var stone: Mesh = NatureKit.mesh(NatureKit.BANK_ROCKS[0]) if not leaves and NatureKit.available() else null
	if stone != null:
		return shaded_material(stone, 2, NatureKit.ROCK_TONES["cliff" if cliff else "neutral"], cliff)
	return Palette.shade(null, kit_tint * (FACE_LEAVES if leaves else FACE_ROCK), kit_saturation, 0.0,
		Palette.DETAIL_NONE if leaves else Palette.DETAIL_ROCK)

static func pick_varied(rng: RandomNumberGenerator, pool: Array[String], last: String) -> String:
	var index: int = rng.randi() % pool.size()
	if pool[index] == last and pool.size() > 1:
		index = (index + 1 + rng.randi() % (pool.size() - 1)) % pool.size()
	return pool[index]

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and edge_layer != null and is_instance_valid(edge_layer):
		edge_layer.release(self)

func cell() -> Vector3i:
	if ground_facts.has_cell():
		return ground_facts.cell()
	if _catalogue != null and _catalogue.layout != null and _catalogue.rooms.has(id):
		return _catalogue.layout.cell_of(id)
	return Vector3i.ZERO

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
	var step: int = clampi(shade, 0, SHADES.size() - 1)
	if not _shaded.has(mesh):
		_shaded[mesh] = {}
	var known: Dictionary = _shaded[mesh]
	var own: bool = WallKitRule.own_colour(CaveKit.kit_of(mesh))
	var room_tint: Color = WallKitRule.tint_of(CaveKit.kit_of(mesh)) if own else (Palette.COUNTRY if country else kit_tint)
	var room_saturation: float = 1.0 if own else (Palette.SATURATION if country else kit_saturation)
	var key := Vector4i(room_tint.to_rgba32(), roundi(room_saturation * 1000.0), step, hash(tone) & 0x7fffffff)
	if not known.has(key):
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		for surface: int in range(mesh.get_surface_count()):
			var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
			if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
				source = candidate
				break
		known[key] = Palette.shade(source, room_tint * SHADES[step] * tone, room_saturation)
	return known[key]

const OWN_COLOUR := WallKitRule.OWN_COLOUR

static var _shaded: Dictionary[Mesh, Dictionary] = {}

func build_cave_boundary(surface: Node3D, side: int, plane: Vector3, opening: bool, door: bool, family: String,
		wide: bool = false, side_lift: float = 0.0, gap: Vector2 = Vector2.ZERO) -> void:
	var yaw: float = CaveKit.facing(normals[side])
	var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
	var run: float = tangent.x + tangent.z
	var towards_positive: bool = normals[side].x + normals[side].z < 0.0
	var key: String = edge_key(side)
	var doorway: Dictionary = side_doorway(side) if opening and gap.y <= 0.0 else {}
	var segments: Array[Dictionary] = CaveKit.segments_about(gap.x, gap.y) if gap.y > 0.0 \
		else CaveKit.segments(opening, str(doorway.get("piece", "")), wide)
	for segment: Dictionary in segments:
		var at: Vector3 = plane + tangent * float(segment["offset"])
		var stretch: float = float(segment.get("scale", 1.0))
		var reach: float = CaveKit.SEGMENT * 0.5 * stretch
		if not bool(segment.get("single", false)) or not door:
			at.y += RoomGroundFrame.lowest_ground(self, at, reach, tangent, normals[side]) - side_lift
		var step: Dictionary = side_steps[side] if side < side_steps.size() else {}
		var reaches: bool = not (bool(step.get("face", false)) or bool(step.get("plinth", false)))
		if bool(segment.get("single", false)):
			var source: Dictionary = CaveKit.way_source(doorway)
			if source.is_empty():
				continue
			var gate_kit: String = str(source["kit"])
			var arch: MeshInstance3D = cave_piece(surface, str(source["piece"]), at, yaw, stretch, str(source["family"]), 1.0, gate_kit,
					CaveKit.doorway_mesh(source))
			if arch != null:
				arch.name = "DoorArch" if door else "Mouth"
				if CaveKit.kit_of(arch.mesh).is_empty():
					gate_kit = ""
				DoorArch.attach(arch, gate_kit, str(doorway.get("file", "")))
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

const END_POST_TOP: float = 4.4

func build_end_posts(surface: Node3D, side: int, plane: Vector3, family: String, side_lift: float) -> void:
	var kit: String = side_kits[side] if side < side_kits.size() else ""
	if kit.is_empty() or not WallKitRule.has_piece(kit, "corner"):
		return
	if CaveKit.mesh("corner", family, kit) == null or CaveKit.kit_of(CaveKit.mesh("corner", family, kit)).is_empty():
		return
	var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
	var known: bool = _catalogue != null and _catalogue.rooms.has(id)
	var centre: Vector2 = _catalogue.layout.centre_of(id) if known else Vector2.ZERO
	for end: float in [-1.0, 1.0]:
		var at: Vector3 = plane + tangent * end * Grid.SIZE * 0.5
		var corner: Vector2 = (Vector2(centre.x, -centre.y) * Grid.SIZE + Vector2(at.x, at.z)).snapped(Vector2.ONE * 0.5)
		var mesh: Mesh = CaveKit.mesh("corner", family, kit, "corner:%s:%s" % [SpaceSchema.seed_of(_catalogue.layout, str(_catalogue.layout.frame_of(id))) if known else "", corner])
		var box: AABB = mesh.get_aabb()
		var middle: Vector3 = CaveKit.mesh("corner", family, kit).get_aabb().get_center()
		var material: ShaderMaterial = shaded_material(mesh, 2)
		var squat: float = minf(1.0, END_POST_TOP / maxf(box.size.y, 0.01))
		at.y += RoomGroundFrame.lowest_ground(self, at, maxf(box.size.x, box.size.z) * 0.5, tangent, normals[side]) - side_lift
		var post := MeshInstance3D.new()
		post.name = "EndPostA" if end < 0.0 else "EndPostB"
		post.mesh = mesh
		post.position = at - Vector3(middle.x, box.position.y * squat, middle.z)
		post.scale = Vector3(1.0, squat, 1.0)
		post.material_override = material
		post.set_meta("opaque_material", material)
		surface.add_child(post)

func vary_wall(node: MeshInstance3D, seed_key: String, piece: String, family: String) -> void:
	if node == null:
		return
	WallPieceFacts.set_vary_key(node, seed_key)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_key.hash()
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

func soften_seams(surface: Node3D, side: int, plane: Vector3, key: String, towards_positive: bool, side_lift: float = 0.0,
		gap: Vector2 = Vector2.ZERO) -> void:
	var mesh: Mesh = CaveKit.mesh("pillar", "natural")
	if mesh == null:
		return
	var tangent := Vector3(-normals[side].z, 0.0, normals[side].x)
	var run: float = tangent.x + tangent.z
	for face: int in range(2):
		var inward: Vector3 = -normals[side] if face == 0 else normals[side]
		var looking: String = ("+" if towards_positive else "-") if face == 0 else ("-" if towards_positive else "+")
		for seam: float in [-4.0, 4.0]:
			var rng := RandomNumberGenerator.new()
			rng.seed = ("%s:%s:seam:%.1f" % [key, looking, seam * run]).hash()
			if rng.randf() > 0.55 or (gap.y > 0.0 and absf(seam - gap.x) < gap.y * 0.5 + WayShape.SEAM_HALF):
				continue
			var size: float = rng.randf_range(0.28, 0.42)
			var node := MeshInstance3D.new()
			node.name = "Seam"
			node.mesh = mesh
			node.scale = Vector3(size, rng.randf_range(0.35, 0.8), size)
			node.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)
			node.position = plane + inward * rng.randf_range(0.9, 1.15) + tangent * seam
			var foot: float = minf(RoomGroundFrame.lowest_ground(self, node.position, size * 2.0, tangent, normals[side], true),
				RoomGroundFrame.lowest_ground(self, plane + tangent * seam, size * 2.0, tangent, normals[side], true))
			Placement.settle(node, node.position.y + foot, -side_lift, self, surface, true)
			var material: ShaderMaterial = shaded_material(mesh, rng.randi() % SHADES.size())
			node.material_override = material
			node.set_meta("opaque_material", material)
			surface.add_child(node)

func cave_piece(surface: Node3D, piece: String, where: Vector3, yaw: float, stretch: float = 1.0,
		family: String = "", depth: float = CaveKit.FACE_DEPTH, kit: String = "", given: Mesh = null) -> MeshInstance3D:
	var mesh: Mesh = given if given != null else CaveKit.mesh(piece, family if not family.is_empty() else masonry, kit)
	if mesh == null:
		return null
	var material: ShaderMaterial = kit_material(mesh)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = where
	node.rotation = Vector3(0.0, yaw, 0.0)
	node.scale = Vector3(stretch, 1.0, depth)
	node.material_override = material
	node.set_meta("opaque_material", material)
	surface.add_child(node)
	return node

func kit_material(mesh: Mesh) -> ShaderMaterial:
	return kit_surface_material(mesh, 0)

func kit_surface_material(mesh: Mesh, surface: int) -> ShaderMaterial:
	if WallKitRule.own_colour(CaveKit.kit_of(mesh)):
		return Palette.with_relief(Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, WallKitRule.tint_of(CaveKit.kit_of(mesh)), 1.0))
	return Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, kit_tint, kit_saturation)

func wall_rock(family: String) -> Color:
	var wall: Mesh = CaveKit.mesh("wall", family, wall_kit)
	if wall == null:
		return Color(kit_tint.r * FACE_ROCK.r, kit_tint.g * FACE_ROCK.g, kit_tint.b * FACE_ROCK.b)
	var own: bool = WallKitRule.own_colour(CaveKit.kit_of(wall))
	return Palette.drawn(Palette.mean_colour(wall), WallKitRule.tint_of(CaveKit.kit_of(wall)) if own else kit_tint, 1.0 if own else kit_saturation)

func wall_rock_material(mesh: Mesh, surface: int, family: String) -> ShaderMaterial:
	return Palette.as_colour(mesh, surface, wall_rock(family))

func in_rock() -> bool:
	return terrain in ["TUNNEL", "CAVERN"] or sky == BakedRooms.UNDERGROUND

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


static func toward_way(layout: MapLayout, room_id: String, side: int, targets: Array, partner: String = "") -> Vector3:
	return RoomFacts.toward_at(layout, room_id, side, RoomFacts.way_along(layout, room_id, side, targets, partner))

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
	var pieces: Array[Dictionary] = plan_side(RoomFacts.side_span(layout.rect_of(room_id), side), others, opens, way, MapLayout.room_scale(layout, room_id))
	if catalogue.field(room_id, "terrain", "") == "CITY":
		return SideGaps.mark(pieces, SideGaps.runs(layout, room_id, side, catalogue.drawn))
	return pieces

static func plan_side(span: Vector2, others: Array, opens: Array[String], way: float, scale: float) -> Array[Dictionary]:
	var segments: Array[Dictionary] = RoomFacts.side_runs(span, others)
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

static func split_run(pieces: Array[Dictionary], from: float, to: float, rooms: Array[String], scale: float,
		closed: bool) -> void:
	if to - from <= RoomFacts.ALONG_EPSILON:
		return
	var count: int = maxi(1, ceili((to - from) / maxf(scale, 0.01) - RoomFacts.ALONG_EPSILON))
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

func set_ceiling(on: bool) -> void:
	if sky == BakedRooms.OPEN or CaveRoomField.takes_ceiling(self):
		return
	if on and model_walled.is_valid() and bool(model_walled.call(id)): on = false
	if on and overhead:
		if ceiling != null:
			ceiling.visible = false
		return
	if ceiling == null:
		if not on: return
		if open_over: return
		const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
		var holder: Node = get_parent()
		var map: MapCatalogue = holder.get("catalogue") as MapCatalogue if holder != null else null
		var visuals: MapOverlay = holder.get("overlay") as MapOverlay if holder != null else null
		ceiling = RoomCeiling.build(self, map, visuals)
		if sky == BakedRooms.UNDERGROUND:
			RenderLayers.set_rock(ceiling, true)
		add_child(ceiling)
	ceiling.visible = on
