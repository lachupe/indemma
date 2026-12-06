class_name DrawnGround
extends RefCounted

static func in_room(room: Node, local: Vector3) -> float:
	var field: CaveRoomField = CaveRoomField.of(room)
	if field != null:
		return field.floor_at(local.x, local.z)
	var drawn: float = drawn_in_room(room, local)
	var swum: float = swum_level(room, local)
	return maxf(drawn, swum) if not is_nan(swum) else drawn

static func drawn_in_room(room: Node, local: Vector3) -> float:
	if room == null:
		return 0.0
	if room.get("surfaced") == true and room.get("_catalogue") != null:
		var layout: MapLayout = (room.get("_catalogue") as MapCatalogue).layout
		var placed: Transform3D = RectIndex.room_transform(layout, str(room.get("id")))
		var world: Vector3 = placed * Vector3(local.x, 0.0, local.z)
		return layout.ground.at(world.x, world.z) - placed.origin.y
	if room.get("surfaced") == true and room.has_meta(KEPT_LAND):
		var kept: Dictionary = room.get_meta(KEPT_LAND)
		var land: GroundHeight = kept.get("ground") as GroundHeight
		var at_placed: Transform3D = kept.get("placed", Transform3D.IDENTITY)
		var point: Vector3 = at_placed * Vector3(local.x, 0.0, local.z)
		return land.at(point.x, point.z) - at_placed.origin.y
	if not RoomGroundFacts.of(room).has_relief():
		return 0.0
	var at := Vector2(local.x, local.z) * RoomGroundFacts.of(room).relief_scale
	var mesh: Variant = room.get_meta("floor_mesh") if room.has_meta("floor_mesh") else null
	if mesh is ArrayMesh and (mesh as ArrayMesh).has_meta("floor_grid"):
		return RoomRelief.grid_height((mesh as ArrayMesh).get_meta("floor_grid"), at)
	if mesh is ArrayMesh and (mesh as ArrayMesh).has_meta(RoomRelief.FLOOR_INPUTS):
		return RoomRelief.deferred_height((mesh as ArrayMesh).get_meta(RoomRelief.FLOOR_INPUTS), at)
	return ReliefHeight.drawn_height(RoomGroundFacts.of(room).relief, RoomGroundFacts.of(room).land_edge, at)

static func swum_level(room: Node, local: Vector3 = Vector3.ZERO) -> float:
	if room == null or room.get("surfaced") != true:
		return NAN
	var ground: GroundHeight = null
	var placed := Transform3D.IDENTITY
	var id: String = str(room.get("id"))
	if room.get("_catalogue") != null:
		var layout: MapLayout = (room.get("_catalogue") as MapCatalogue).layout
		ground = layout.ground
		placed = RectIndex.room_transform(layout, id)
	elif room.has_meta(KEPT_LAND):
		var kept: Dictionary = room.get_meta(KEPT_LAND)
		ground = kept.get("ground") as GroundHeight
		placed = kept.get("placed", Transform3D.IDENTITY)
	var map: MapLayout = ground.layout() if ground != null else null
	if map == null or not map.rooms.has(id) or not map.terrain_of(id) in SWUM_TERRAINS:
		return NAN
	if ground.waded(id):
		return NAN
	var level: float = ground.reach_level(id)
	if is_nan(level):
		return NAN
	var world: Vector3 = placed * Vector3(local.x, 0.0, local.z)
	var drawn: float = ground.water_sheet(world.x, world.z, id)
	return (drawn if not is_nan(drawn) else level) - placed.origin.y

const KEPT_LAND: StringName = &"placement_land"

const SWUM_TERRAINS: Array[String] = ["WATER", "RAPIDS"]

static func room_deferred_at(inputs: Array, at: Vector2) -> float: return RoomRelief.deferred_height(inputs, at)

const DECK_ARCH: StringName = &"deck_arch"

static func deck_profile(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	var s: float = sin(PI * t)
	return s * s

static func deck_lift(view: Node3D, point: Vector3) -> float:
	if view == null or not view.has_meta(DECK_ARCH):
		return 0.0
	var record: Dictionary = view.get_meta(DECK_ARCH)
	var length: float = float(record.get("length", 0.0))
	if length <= 0.0:
		return 0.0
	var from: Vector3 = view.global_transform.affine_inverse() * point - Vector3(record.get("origin", Vector3.ZERO))
	return float(record.get("rise", 0.0)) * deck_profile(from.dot(record.get("along", Vector3.RIGHT)) / length + 0.5)
