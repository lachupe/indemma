class_name GroundChoice
extends GroundHeight

const MapElevation = preload("res://tools/found_gd/ground/map_elevation.gd")


static func of(map: MapLayout) -> GroundChoice:
	if not map.ground is GroundChoice:
		map.ground = GroundChoice.new(map).hold(map.ground.land if map.ground != null else null)
	return map.ground as GroundChoice

var overlay: MapOverlay = null

func records(with_overlay: MapOverlay) -> Dictionary:
	overlay = with_overlay
	var map: MapLayout = layout()
	var result: Dictionary = {}
	var blends: Dictionary = {}
	for key: Variant in map.room_table.ids():
		var id: String = str(key)
		var record: Dictionary = {"f": room_floor(id)}
		var under: float = ground_under(id)
		if under != record["f"]:
			record["g"] = under
		var lift: float = entrance_lift(id)
		if lift != 0.0:
			record["e"] = lift
		var shape: Array = ground_shape(id)
		if not (shape[0] as PackedFloat32Array).is_empty():
			record["rl"] = shape[0]
		if not (shape[1] as PackedFloat32Array).is_empty():
			record["ed"] = shape[1]
		var plain: PackedFloat32Array = TerrainFacts.relief_of(map.catalogue(), id, false)
		if plain != shape[0]:
			record["rf"] = plain
		var sides: Array = [land_side(id, 0), land_side(id, 1), land_side(id, 2), land_side(id, 3)]
		if sides.any(func(kind: int) -> bool: return kind != ReliefMaths.NONE):
			record["ls"] = sides
		var scale: float = relief_scale(id)
		if scale != 1.0:
			record["s"] = scale
		for flag: Array in [["h", land_holds(id)], ["x", off_land(id)], ["w", built(id)], ["q", on_grid(id)], ["H", house(id)], ["O", own_ground(id)], ["S", surfaced(id)]]:
			if flag[1]:
				record[flag[0]] = true
		if map.frame_of(id) == MapLayout.WORLD and Settlement.settled(map, map.cell_of(id)):
			record["st"] = true
		var rings: Array = [0, 1, 2, 3].map(func(side: int) -> bool: return Settlements.faces_ring(map.catalogue(), with_overlay, id, side, map))
		if rings.has(true):
			record["rg"] = rings
		var steps: Array = [0, 1, 2, 3].map(func(side: int) -> Dictionary: return MapElevation.across(map.catalogue(), id, side))
		if steps.any(func(step: Dictionary) -> bool: return not step.is_empty()):
			record["ac"] = steps
		var knots: PackedFloat32Array = MapElevation.controls(map.catalogue(), id)
		if not knots.is_empty():
			record["ct"] = knots
		if not MapLayout.river_under(map, id).is_empty() or map.is_deck(id) or map.is_bridge(id):
			var banks: Array = []
			for side: int in range(4):
				var abutting: Array = []
				for other: Variant in map.beside(id, side):
					if MapElevation.abutment(map.catalogue(), str(other), (side + 2) % 4, id, ElevationRead.water_level(map, str(other))):
						abutting.append(str(other))
				banks.append(abutting)
			if banks.any(func(side: Array) -> bool: return not side.is_empty()):
				record["ab"] = banks
		var way_sides: Dictionary = {}
		for direction: String in MapLayout.VERTICAL:
			var far: String = RoomWays.far_end(map.catalogue(), id, direction)
			if GroundWays.applies(map, id, far, false, WayRules.deck_of(map.catalogue(), with_overlay, map, id, far, direction)):
				way_sides[direction] = GroundWays.side_toward(map, id, far)
		if not way_sides.is_empty():
			record["gw"] = way_sides
		var climbs: Array = []
		for piece: Dictionary in PathClimbPieces.pieces(map.catalogue(), with_overlay, id):
			var path: PathRecord = piece["record"]
			climbs.append({"side": piece["side"], "direction": piece["direction"], "way": piece["way"], "from": path.from, "to": path.to, "dir": path.dir})
		if not climbs.is_empty():
			record["pc"] = climbs
		var deck: String = LayoutLand.deck_over(map, id)
		if not deck.is_empty():
			record["dk"] = deck
		var floor_baked: float = baked_floor(id)
		if not is_nan(floor_baked):
			record["bf"] = floor_baked
		var faces: Array = [0, 1, 2, 3].map(func(side: int) -> float: return FaceDepth.face_depth(map.catalogue(), id, side, map))
		if faces.any(func(depth: float) -> bool: return depth != 0.0):
			record["fd"] = faces
		record.merge(ground_facts(id, blends))
		result[id] = record
	holes_in(MapLayout.WORLD)
	for space: StringName in map.frames.spaces:
		holes_in(space)
	return result

func space_records(with_overlay: MapOverlay) -> Dictionary:
	overlay = with_overlay
	var map: MapLayout = layout()
	var catalogue: MapCatalogue = map.catalogue()
	var claimed: Dictionary = SpaceRead.footprints(map, MapLayout.WORLD)
	var feet: Dictionary[StringName, Array] = {}
	for cell: Variant in claimed:
		var owner := StringName(str(claimed[cell]))
		if not feet.has(owner):
			feet[owner] = []
		feet[owner].append(cell)
	var memo: Dictionary = {}
	var result: Dictionary = {}
	var standing: Dictionary = {}
	for miniature: Dictionary in LayoutLand.standing_miniatures(map):
		standing[miniature["space"]] = miniature["terrain"]
	for space: StringName in SpaceRead.space_ids(map):
		var record: Dictionary = {}
		if GroundEdges.stands_on_land(map, space):
			record["on"] = true
		if not map.miniature_space(space) and map.space(space).get("parent", MapLayout.WORLD) == MapLayout.WORLD \
				and not FootRead.cuts_land(map, space):
			record["may_own"] = true
		if SpaceNesting.house_apart(map, space):
			record["apart"] = true
		if str(map.space(space).get("display", "")) == "miniature":
			var taken: Array = []
			for rect: Rect2 in LayoutLand.room_rects(map, space):
				for cell: Vector3i in RectIndex.rect_cells(rect, 0):
					if not taken.has(Vector2i(cell.x, cell.y)):
						taken.append(Vector2i(cell.x, cell.y))
			record["taken"] = taken
		if standing.has(space):
			record["mg"] = standing[space]
		if FootRead.blends_with_land(map, space):
			var rims: Dictionary = {}
			for cell: Vector3i in feet.get(space, []):
				rims[cell] = rim_of(catalogue, space, cell, claimed, memo)
			record["rim"] = rims
		if not record.is_empty():
			result[str(space)] = record
	return result

func rim_of(catalogue: MapCatalogue, space: StringName, cell: Vector3i, claimed: Dictionary, memo: Dictionary) -> Dictionary:
	var map: MapLayout = layout()
	var sides: Vector4 = GroundEdges.land_sides_of(map, cell, claimed)
	var owners: Array = []
	var joins: Array = []
	var levels: Array = []
	var rooms: Array = []
	for side: int in range(4):
		var across: Array = GroundEdges.owner(catalogue, cell + Grid.OFFSETS[side], memo)
		var join: int = GroundEdges.join(catalogue, overlay, cell, side, memo)
		var level := PackedFloat32Array()
		var room := PackedFloat32Array()
		if sides[side] <= 0.5:
			for k: int in range(FootRead.RIM_STEPS + 1):
				var along: float = -8.0 + 16.0 * k / FootRead.RIM_STEPS
				if join == GroundKinds.GROUND:
					level.append(GroundEdges.join_level(catalogue, overlay, cell, side, along, memo))
				elif int(across[0]) == GroundKinds.ROOM:
					room.append(GroundEdges.room_side_level(catalogue, str(across[1]), cell, side, along, memo))
		owners.append(across)
		joins.append(join)
		levels.append(level)
		rooms.append(room)
	return {"s": sides, "o": owners, "j": joins, "l": levels, "r": rooms,
		"g": GroundEdges.foot_cell_grounds(catalogue, overlay, space, cell, memo)}

func ground_facts(id: String, blends: Dictionary = {}) -> Dictionary:
	var catalogue: MapCatalogue = layout().catalogue()
	var kind: int = GroundEdges.ground_type(catalogue, id)
	var open: bool = GroundEdges.lies_open(catalogue, overlay, id)
	var record: Dictionary = {"gc": GroundEdges.ground_colour(catalogue, overlay, id), "gt": kind}
	var marsh: float = GroundEdges.marshiness(catalogue, id)
	if marsh != 0.0:
		record["mh"] = marsh
	if open:
		record["lo"] = true
	if GroundEdges.world_grid(layout(), id):
		record["wg"] = true
	var grounds: PackedColorArray = GroundEdges.cell_grounds(catalogue, overlay, id, blends)
	if not grounds.is_empty():
		record["cg"] = grounds
	var spans: Array = GroundEdges.land_spans(catalogue, id, kind, open, overlay)
	if spans.any(func(side: Array) -> bool: return not side.is_empty()):
		record["sp"] = spans
	var rects: Dictionary = GroundEdges.ground_rects(catalogue, overlay, id, blends)
	if not rects.is_empty():
		record["gr"] = rects
	var blend: Array = GroundEdges.blend_ground(catalogue, overlay, id, blends)
	if not blend.is_empty():
		record["bg"] = blend
	var around := PackedStringArray()
	for south: int in range(-1, 2):
		for east: int in range(-1, 2):
			around.append(GroundEdges.cell_room(layout(), id, east, south))
	if Array(around).any(func(room: String) -> bool: return not room.is_empty()):
		record["cr"] = around
	return record

func relief_scale(id: String) -> float:
	return ReliefScale.of(layout(), id)

func holes_in(frame: StringName) -> Array[Vector3i]:
	return SpaceNesting.holes(layout(), frame)

func built(id: String) -> bool:
	var map: MapLayout = layout()
	return map != null and built_by_rule(map, id)

static func built_by_rule(map: MapLayout, id: String) -> bool:
	if map.hand_built_floor(id):
		return true
	if map.house_floor(id):
		return false
	var terrain: String = map.terrain_of(id)
	if not Vocab.has_terrain("enclosed", terrain):
		return false
	if not PlaceFloor.natural_terrain(map.catalogue(), id).is_empty():
		return false
	return true

func off_land(id: String) -> bool:
	var map: MapLayout = layout()
	return map != null and map.realised(id) and absf(float(map.lifted.lifts.get(id, 0.0))) > LIFT_OFF_LAND \
		and LayoutLand.miniature_on_land(map, map.space_of(id)) and not baked_land_room(id)

func on_grid(id: String) -> bool:
	return TerrainFacts.grid_floor(layout(), id)

func land_holds(id: String) -> bool:
	var map: MapLayout = layout()
	if map == null or not owns_any() or not map.room_table.has(id) or map.frame_of(id) != MapLayout.WORLD or map.storey_of(id) != 0:
		return false
	return surface_answer(map.version, "r" + id, func() -> bool:
		var cell: Vector3i = map.cell_of(id)
		if baked_land_room(id):
			return owns(Vector2i(cell.x, cell.y)) and not built(id)
		if map.realised(id) and not LayoutLand.miniature_on_land(map, map.space_of(id)):
			return false
		if off_land(id):
			return false
		return owns(Vector2i(cell.x, cell.y)) and not is_fixed(id) and not built(id))

func ground_under(id: String) -> float:
	var drawn: float = fine_floor(id)
	if not is_nan(drawn):
		return drawn
	var stood: float = SpaceGround.seated_floor(self, LayoutLand.baked_floor(self, id), id)
	return land_under(id) if is_nan(stood) else stood - raise_of(id)

func room_floor(id: String) -> float:
	var drawn: float = fine_floor(id)
	if not is_nan(drawn):
		return drawn
	var map: MapLayout = layout()
	if map == null:
		return 0.0
	var stood: float = SpaceGround.seated_floor(self, LayoutLand.baked_floor(self, id), id)
	return land_under(id) + raise_of(id) if is_nan(stood) else stood

func entrance_lift(id: String) -> float:
	var map: MapLayout = layout()
	if map == null:
		return 0.0
	var space: StringName = map.space_of(id)
	if space == MapLayout.WORLD or not map.frames.spaces.has(space) \
			or not (bool(map.frames.spaces[space].get("open", false)) or map.miniature_space(space)):
		return 0.0
	var in_town: bool = map.drawn_frame(map.frames.spaces[space]["parent"]) != MapLayout.WORLD
	return relative_elevation(map, id, in_town) - relative_elevation(map, SpaceSchema.front_into(map.frames.spaces[space]), in_town)

static func write_elevation(layout: MapLayout, solved: Dictionary) -> void: LayoutLand.apply_elevation(layout, solved)

static func drop_elevation(layout: MapLayout) -> void: LayoutLand.clear_elevation(layout)

func ground_shape(id: String) -> Array:
	var map: MapLayout = layout()
	var catalogue: MapCatalogue = map.catalogue() if map != null else null
	if catalogue == null or overlay == null:
		return [PackedFloat32Array(), PackedFloat32Array()]
	var indoor: bool = MapPresentation.is_indoor(catalogue, overlay, id)
	var relief: PackedFloat32Array = TerrainFacts.relief_of(catalogue, id, not indoor)
	var edge: PackedFloat32Array = PackedFloat32Array() if indoor else TerrainFacts.land_edge(catalogue, id)
	if relief.is_empty() and not edge.is_empty():
		relief = TerrainFacts.flat_relief(catalogue, id)
	return [relief, edge]

func relief(id: String) -> PackedFloat32Array:
	return ground_shape(id)[0]

func edge(id: String) -> PackedFloat32Array:
	return ground_shape(id)[1]

func plain_relief(id: String) -> PackedFloat32Array:
	var map: MapLayout = layout()
	return TerrainFacts.relief_of(map.catalogue(), id, false) if map != null else PackedFloat32Array()

func land_side(id: String, side: int) -> int:
	var map: MapLayout = layout()
	return TerrainFacts.land_side(map.catalogue(), id, side) if map != null and map.catalogue() != null else ReliefMaths.NONE

func house(id: String) -> bool:
	var map: MapLayout = layout()
	var catalogue: MapCatalogue = map.catalogue() if map != null else null
	return catalogue != null and catalogue.house_floors.has(id) and map.room_table.has(id) and own_ground(id) \
		and not map.hand_built_floor(id)

func own_ground(id: String) -> bool:
	var map: MapLayout = layout()
	if map == null or map.frame_of(id) != MapLayout.WORLD or map.storey_of(id) != 0:
		return false
	if not map.realised(id):
		return true
	return LayoutLand.miniature_on_land(map, map.space_of(id)) and not off_land(id)

func surfaced(id: String) -> bool:
	var map: MapLayout = layout()
	var catalogue: MapCatalogue = map.catalogue() if map != null else null
	if catalogue == null or overlay == null:
		return false
	var indoor: bool = MapPresentation.is_indoor(catalogue, overlay, id)
	return (not indoor or not PlaceFloor.natural_terrain(catalogue, id).is_empty() or house(id)) and land_holds(id)
