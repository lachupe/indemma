class_name GroundChoice
extends GroundHeight

const MapElevation = preload("res://bake/ground/map_elevation.gd")


static func take(map: MapLayout) -> void:
	map.ground = GroundChoice.new(map)

var overlay: MapOverlay = null

func records(with_overlay: MapOverlay) -> Dictionary:
	overlay = with_overlay
	var map: MapLayout = layout()
	var result: Dictionary = {}
	for key: Variant in map.rooms:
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
		result[id] = record
	holes_in(MapLayout.WORLD)
	for space: StringName in map.frames.spaces:
		holes_in(space)
	return result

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
	if not terrain in PLATE_TERRAINS:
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
	if map == null or not owns_any() or not map.rooms.has(id) or map.frame_of(id) != MapLayout.WORLD or map.storey_of(id) != 0:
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
	return relative_elevation(map, id, in_town) - relative_elevation(map, SpaceEntries.front_into(map.frames.spaces[space]), in_town)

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
	return catalogue != null and catalogue.house_floors.has(id) and map.rooms.has(id) and own_ground(id)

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
