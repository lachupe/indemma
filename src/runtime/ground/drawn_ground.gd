class_name DrawnGround
extends RefCounted

const WALKED_FLOOR: StringName = &"walked_floor"
const WET_FLOOR: StringName = &"wet_floor"

static func in_room(room: Node, local: Vector3) -> float:
	if room.has_meta(WALKED_FLOOR):
		var height: Callable = room.get_meta(WALKED_FLOOR)
		var walked: float = height.call(local)
		return walked
	var field: CaveRoomField = CaveRoomField.of(room)
	if field != null:
		return field.stand_at(local.x, local.z)
	var drawn: float = drawn_in_room(room, local)
	var swum: float = swum_level(room, local)
	return maxf(drawn, swum) if not is_nan(swum) else drawn

static func water_decked(layout: MapLayout, id: String) -> bool:
	var land: GroundLand = layout.ground.land
	return land.surface != null and land.surface.water_decks.has(id)

static func deck_height(_local: Vector3) -> float:
	return 0.0

static func beach_height(local: Vector3, layout: MapLayout, id: String) -> float:
	var frame: StringName = layout.frame_of(id)
	var placed: Transform3D = RectIndex.room_transform(layout, id, frame)
	var y: float = FrameLandFile.of(layout.catalogue()).slope_at(frame, beach_middle(local, layout, id))
	return 0.0 if is_nan(y) else (y - placed.origin.y) / placed.basis.get_scale().y

static func beach_wet(local: Vector3, layout: MapLayout, id: String) -> bool:
	return TypedRead.flag(FrameLandFile.of(layout.catalogue()).spot_at(layout.frame_of(id), beach_middle(local, layout, id)), "wet")

static func beach_middle(local: Vector3, layout: MapLayout, id: String) -> Vector2:
	var across: Vector3 = RectIndex.room_transform(layout, id, layout.frame_of(id)).basis * local
	return layout.rect_of(id).get_center() + Vector2(across.x, -across.z) / Grid.SIZE

static func wet_in_room(room: Node, local: Vector3) -> bool:
	if room == null or not room.has_meta(WET_FLOOR):
		return false
	var wet: Callable = room.get_meta(WET_FLOOR)
	var covered: bool = wet.call(local)
	return covered

static func ashore(room: Node, local: Vector3, stand: Vector3) -> Vector3:
	var spot: Vector3 = local
	for step: int in range(8):
		if not wet_in_room(room, spot):
			return spot
		spot = spot.lerp(Vector3(stand.x, spot.y, stand.z), 0.3)
	return Vector3(stand.x, local.y, stand.z)

static func drawn_in_room(room: Node, local: Vector3) -> float:
	if room == null:
		return 0.0
	if room.get("surfaced") == true and room.has_meta(KEPT_LAND):
		var kept: Dictionary = room.get_meta(KEPT_LAND)
		var held: Object = kept.get("ground")
		var land: GroundHeight = held as GroundHeight
		var at_placed: Transform3D = kept.get("placed", Transform3D.IDENTITY)
		var point: Vector3 = at_placed * Vector3(local.x, 0.0, local.z)
		return land.at(point.x, point.z) - at_placed.origin.y
	if room.get("surfaced") == true:
		var catalogue: MapCatalogue = catalogue_of(room)
		if catalogue != null:
			return catalogue.layout.ground.surfaced_floor(str(room.get("id")), local)
	return relief_floor(RoomGroundFacts.of(room), floor_mesh_of(room), local)

static func floor_mesh_of(room: Node) -> ArrayMesh:
	var held_mesh: Object = room.get_meta("floor_mesh") if room.has_meta("floor_mesh") else null
	return held_mesh as ArrayMesh

static func relief_floor(facts: RoomGroundFacts, mesh: ArrayMesh, local: Vector3) -> float:
	if not facts.has_relief():
		return 0.0
	var at := Vector2(local.x, local.z) * facts.relief_scale
	if mesh != null and mesh.has_meta("floor_grid"):
		return RoomRelief.grid_height(TypedRead.dict_of(mesh.get_meta("floor_grid")), at)
	if mesh != null and mesh.has_meta(RoomRelief.FLOOR_INPUTS):
		var deferred: RoomRelief.Deferred = mesh.get_meta(RoomRelief.FLOOR_INPUTS)
		return deferred.height(at)
	return ReliefHeight.drawn_height(facts.relief, facts.land_edge, at)

static func swum_level(room: Node, local: Vector3 = Vector3.ZERO) -> float:
	if room == null or room.get("surfaced") != true:
		return NAN
	var ground: GroundHeight = null
	var placed := Transform3D.IDENTITY
	var id: String = str(room.get("id"))
	if room.has_meta(KEPT_LAND):
		var kept: Dictionary = room.get_meta(KEPT_LAND)
		if kept.get("swims") == false:
			return NAN
		var held: Object = kept.get("ground")
		ground = held as GroundHeight
		placed = kept.get("placed", Transform3D.IDENTITY)
	else:
		var catalogue: MapCatalogue = catalogue_of(room)
		if catalogue != null:
			var layout: MapLayout = catalogue.layout
			ground = layout.ground
			placed = RectIndex.room_transform(layout, id)
	return swum_over(ground, id, placed, local)

static func swum_over(ground: GroundHeight, id: String, placed: Transform3D, local: Vector3) -> float:
	var map: MapLayout = ground.layout() if ground != null else null
	if map == null or not swims(map, id):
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

static func swims(map: MapLayout, id: String) -> bool:
	return map.room_table.has(id) and map.terrain_of(id) in SWUM_TERRAINS

static func room_deferred_at(inputs: Array, at: Vector2) -> float: return RoomRelief.deferred_height(inputs, at)

const DECK_ARCH: StringName = &"deck_arch"

static func deck_profile(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	var s: float = sin(PI * t)
	return s * s

static func road_lift(profile: PackedFloat32Array, t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	var index := t * (profile.size() - 1)
	var lower := mini(floori(index), profile.size() - 2)
	return lerpf(profile[lower], profile[lower + 1], index - lower)

static func arm_share(arm: Rect2, z: float) -> float:
	return deck_profile(0.5 + 0.5 * clampf(arm_out(arm, z), 0.0, 1.0))

const CROWN_WITHIN: float = 0.05

static func arm_at_crown(profile: PackedFloat32Array, arm: Rect2, span: float) -> bool:
	var crown: float = -INF
	for level: float in profile:
		crown = maxf(crown, level)
	return crown - road_lift(profile, arm.get_center().x / span + 0.5) <= CROWN_WITHIN

static func arm_out(arm: Rect2, z: float) -> float:
	return (z * signf(arm.get_center().y) - minf(absf(arm.position.y), absf(arm.end.y))) / arm.size.y

static func half_lift(profile: PackedFloat32Array, arm: Rect2, z: float) -> float:
	return road_lift(profile, 0.5 + 0.5 * clampf(arm_out(arm, z), 0.0, 1.0))

static func arm_lift(profile: PackedFloat32Array, arm: Rect2, at: Vector2, span: float) -> float:
	if arm_out(arm, at.y) > 0.0 and not arm_at_crown(profile, arm, span):
		return road_lift(profile, at.x / span + 0.5) * arm_share(arm, at.y)
	return crown_lift(profile, arm, at, span)

static func crown_lift(profile: PackedFloat32Array, arm: Rect2, at: Vector2, span: float) -> float:
	var road: float = road_lift(profile, at.x / span + 0.5)
	if arm_out(arm, at.y) <= 0.0:
		return road
	return half_lift(profile, arm, at.y) + (road - road_lift(profile, 0.5)) * arm_share(arm, at.y)

static func elbow_lift(profile: PackedFloat32Array, elbow: Vector2i, at: Vector2, span: float) -> float:
	return road_lift(profile, 0.5 + elbow.x * maxf(0.0, maxf(at.x * elbow.x, at.y * elbow.y)) / span)

static func deck_lift(view: Node3D, point: Vector3) -> float:
	if view == null or not view.has_meta(DECK_ARCH):
		return 0.0
	var record: Dictionary = view.get_meta(DECK_ARCH)
	var length: float = TypedRead.num(record, "length")
	if length <= 0.0:
		return 0.0
	var origin: Vector3 = record.get("origin", Vector3.ZERO)
	var along: Vector3 = record.get("along", Vector3.RIGHT)
	var local: Vector3 = view.global_transform.affine_inverse() * point
	var from: Vector3 = local - origin
	var t := from.dot(along) / length + 0.5
	if record.has("profile"):
		var profile: PackedFloat32Array = record["profile"]
		var lift: float = road_lift(profile, t)
		if record.has("arms"):
			var to_deck: Transform3D = record["to_deck"]
			var on_deck: Vector3 = to_deck * local
			var elbow: Vector2i = record.get("elbow", Vector2i.ZERO)
			if elbow != Vector2i.ZERO:
				return elbow_lift(profile, elbow, Vector2(on_deck.x, on_deck.z), TypedRead.num(record, "span"))
			for arm: Rect2 in record["arms"]:
				if on_deck.x >= arm.position.x and on_deck.x <= arm.end.x and arm_out(arm, on_deck.z) > 0.0:
					lift = arm_lift(profile, arm, Vector2(on_deck.x, on_deck.z), TypedRead.num(record, "span"))
		return lift
	return TypedRead.num(record, "rise") * deck_profile(t)

static func catalogue_of(room: Node) -> MapCatalogue:
	if room == null:
		return null
	var reader: Callable = RoomGroundFacts.of(room).catalogue_read
	if reader.is_valid():
		var got: Object = reader.call()
		return got as MapCatalogue
	var held: Object = room.get("_catalogue")
	return held as MapCatalogue
