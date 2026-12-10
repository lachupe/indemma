class_name DialRanks
extends RefCounted

const BASE: StringName = &"dial_base"
const STARTS: StringName = &"dial_starts"
const CUSTOM: StringName = &"dial_custom"
const FEET: StringName = &"dial_feet"
const BATCHES: StringName = &"dial_batches"
const FIXED: StringName = &"dial_fixed"
const COUNTED: StringName = &"dial_counted"

const LANDMARK: StringName = &"dial_landmark"
const OFF_AREA_DRAWS: int = 8

const THINNED: StringName = &"dial_thinned"

static func mark_landmark(room: Node3D, holder: Node3D) -> void:
	room.remove_meta(LANDMARK)
	if holder != null:
		room.set_meta(LANDMARK, [weakref(holder), holder.scale, MapProps.extent_of(holder).size.y * holder.scale.y,
			holder.find_children("*", "MeshInstance3D", true, false)])
		PropDetail.keep(holder)

static func thin(room: Node3D, holder: Node3D, end: float) -> void:
	var kept: Array = room.get_meta(THINNED, [])
	kept.append([weakref(holder), holder.scale, end])
	room.set_meta(THINNED, kept)

static func size_thinned(room: Node3D, dial: Dictionary, t_of: Callable) -> void:
	for mark: Array in room.get_meta(THINNED, []):
		var holder := (mark[0] as WeakRef).get_ref() as Node3D
		if holder == null or not holder.is_inside_tree():
			continue
		var factor: float = DistanceDial.faded_at(dial, float(t_of.call(holder.global_position)), float(mark[2]))
		var wanted: Vector3 = (mark[1] as Vector3) * maxf(factor, 0.001)
		if not holder.scale.is_equal_approx(wanted):
			holder.scale = wanted
		holder.visible = factor > 0.001

static func size_landmark(room: Node3D, factor: float) -> void:
	var mark: Array = room.get_meta(LANDMARK)
	var holder := (mark[0] as WeakRef).get_ref() as Node3D
	var wanted: Vector3 = (mark[1] as Vector3) * factor
	if holder == null or holder.scale.is_equal_approx(wanted):
		return
	holder.scale = wanted
	for piece: Variant in mark[3]:
		if is_instance_valid(piece):
			DrawReach.levels(piece as GeometryInstance3D, maxf(factor, 1.0))

static func count(room: Node3D, poses: Array) -> void:
	var kept: Array = room.get_meta(COUNTED, [])
	kept.append_array(poses)
	room.set_meta(COUNTED, kept)

static func counted_at(room: Node3D, point: Vector3) -> bool:
	for pose: Transform3D in room.get_meta(COUNTED, []):
		if Vector2(pose.origin.x - point.x, pose.origin.z - point.z).length() < 0.01:
			return true
	return false

static func floor_share(room: Node3D, kind: String, point: Vector3) -> float:
	return TerrainDressing.TRUNK_SHARE if NatureKit.is_tree(kind) and counted_at(room, point) else 1.0

static func on_dial(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	return DistanceDial.on(DistanceDial.numbers(catalogue)) and not room.miniature and catalogue.layout != null \
		and catalogue.layout.frame_of(room.id) == MapLayout.WORLD and room.terrain != "INDOORS"

static func extras(groups: Dictionary[String, Array], room: MapRoomView, catalogue: MapCatalogue) -> Array:
	var dial: Dictionary = DistanceDial.numbers(catalogue)
	var placed: Dictionary[String, Array] = {}
	var starts: Dictionary = {}
	var models: Dictionary[int, Array] = {}
	var taken: Dictionary[int, PiecePlacer.Crowd] = {}
	var counted: Array = room.get_meta(COUNTED, [])
	for kind: String in groups:
		for pose: Transform3D in groups[kind]:
			var kind_class: int = PiecePlacer.class_of(dial, kind, pose, false, counted)
			if not PiecePlacer.multiplies(dial, kind_class):
				continue
			if not models.has(kind_class):
				models[kind_class] = []
				taken[kind_class] = PiecePlacer.Crowd.new()
			if not SideDressing.spilled(kind):
				models[kind_class].append([kind, pose])
			taken[kind_class].add(pose.origin, PiecePlacer.footprint(kind, pose.basis.get_scale().x))
	var rng := RandomNumberGenerator.new()
	var key: String = OverlayKeys.stable_key(catalogue, room.id)
	var jitter: Vector2 = PiecePlacer.size_jitter(dial)
	var area: ActiveArea = RoomArea.dressing_of(room)
	var span: Vector2 = DistanceDial.starts(dial)
	var ranks: Dictionary = {}
	var shown: Dictionary[int, int] = {}
	for kind_class: int in models:
		var own: Array = models[kind_class]
		shown[kind_class] = PiecePlacer.wanted(dial, kind_class, own.size())
		if shown[kind_class] <= 0:
			continue
		rng.seed = (key + ":dial-ranks-v3:%d" % kind_class).hash()
		var reach: float = float(DistanceDial.class_numbers(dial, kind_class).get("reach", 7.0))
		var dart: Callable = func(slot: int, _attempt: int, _start: float) -> Array:
			var point := Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
			for _draw: int in range(OFF_AREA_DRAWS):
				if not area.on_area(point) and not area.on_way(point):
					break
				point = Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
			var model: Array = own[rng.randi() % own.size()]
			var kind: String = model[0]
			var size: Vector3 = (model[1] as Transform3D).basis.get_scale() * rng.randf_range(jitter.x, jitter.y)
			var yaw: float = rng.randf_range(0.0, TAU)
			return [kind, point, PiecePlacer.footprint(kind, size.x), size, yaw, slot]
		var take: Callable = func(d: Array, _start: float, foot: float) -> int:
			var kind: String = d[0]
			var point: Vector3 = d[1]
			if RoomExits.in_stairwell(room, point, 0.3):
				return PiecePlacer.AGAIN
			if not SideDressing.keeps(kind, point):
				return PiecePlacer.DROP
			if TerrainDressing.add(placed, kind, point, d[3], float(d[4]), foot, area):
				ranks[placed[kind][-1]] = Vector2i(kind_class, int(d[5]))
				return PiecePlacer.TAKEN
			return PiecePlacer.AGAIN
		PiecePlacer.extra_ranks(dial, kind_class, own.size(), DistanceDial.RICHEST, taken[kind_class], dart, take)
	for kind: String in placed:
		placed[kind] = (placed[kind] as Array).filter(func(pose: Transform3D) -> bool:
			var rank: Vector2i = ranks[pose]
			return rank.y < shown[rank.x])
		for pose: Transform3D in placed[kind]:
			var rank: Vector2i = ranks[pose]
			starts[pose] = lerpf(span.x, span.y, (float(rank.y) + 0.5) / float(shown[rank.x]))
	return [placed, starts]

static func keep(room: Node3D, batch: MultiMeshInstance3D, custom: Array[Color], ranks: PackedFloat32Array) -> void:
	batch.set_meta(CUSTOM, PackedColorArray(custom))
	if ranks.is_empty():
		return
	batch.set_meta(STARTS, ranks)
	var feet := AABB()
	var poses: Array = BatchPoses.of(batch)
	for i: int in range(poses.size()):
		var at: Vector3 = (poses[i] as Transform3D).origin
		feet = AABB(at, Vector3.ZERO) if i == 0 else feet.expand(at)
	batch.set_meta(FEET, feet)
	var kept: Array = room.get_meta(BATCHES, [])
	kept.append(weakref(batch))
	room.set_meta(BATCHES, kept)

static func custom_at(batch: MultiMeshInstance3D, i: int) -> Color:
	var held: PackedColorArray = batch.get_meta(CUSTOM, PackedColorArray())
	return held[i] if i < held.size() else Color(0, 0, 0, 0)

static func palette_drawn(mesh: Mesh, material: Material) -> bool:
	if material != null:
		return material is ShaderMaterial and Palette.is_palette((material as ShaderMaterial).shader)
	for surface: int in range(mesh.get_surface_count()):
		var own := mesh.surface_get_material(surface) as ShaderMaterial
		if own == null or not Palette.is_palette(own.shader):
			return false
	return mesh.get_surface_count() > 0
