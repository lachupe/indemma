class_name DialRanks
extends RefCounted

const BASE: StringName = &"dial_base"
const STARTS: StringName = &"dial_starts"
const CUSTOM: StringName = &"dial_custom"
const FEET: StringName = &"dial_feet"
const FIXED: StringName = &"dial_fixed"
const COUNTED: StringName = &"dial_counted"

static func mark_landmark(room: MapRoomView, holder: Node3D) -> void:
	LabelKinds.held_changed()
	if room.dial != null:
		room.dial.landmark = null
	if holder == null:
		return
	var mark := DialRoom.Mark.new()
	mark.holder = holder
	mark.scale = holder.scale
	mark.tall = MapProps.extent_of(holder).size.y * holder.scale.y
	mark.pieces = holder.find_children("*", "MeshInstance3D", true, false)
	DialRoom.of(room).landmark = mark
	PropDetail.keep(holder)

static func thin(room: MapRoomView, holder: Node3D, end: float) -> void:
	var mark := DialRoom.Mark.new()
	mark.holder = holder
	mark.scale = holder.scale
	mark.end = end
	DialRoom.of(room).thinned.append(mark)
	LabelKinds.held_changed()

static func size_thinned(row: DialRoom, dial: Dictionary, focus: Vector3, zoom: float) -> void:
	for mark: DialRoom.Mark in row.thinned:
		var holder: Node3D = mark.holder
		if not is_instance_valid(holder) or not holder.is_inside_tree():
			continue
		var factor: float = DistanceDial.faded_at(dial, DistanceDial.t_at(dial, holder.global_position, focus, zoom), mark.end)
		var wanted: Vector3 = mark.scale * maxf(factor, 0.001)
		if not holder.scale.is_equal_approx(wanted):
			holder.scale = wanted
		holder.visible = factor > 0.001

static func size_landmark(row: DialRoom, factor: float) -> void:
	var mark: DialRoom.Mark = row.landmark
	var wanted: Vector3 = mark.scale * factor
	if not is_instance_valid(mark.holder) or mark.holder.scale.is_equal_approx(wanted):
		return
	mark.holder.scale = wanted
	for piece: Node in mark.pieces:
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
	return TerrainPlacing.TRUNK_SHARE if NatureKit.is_tree(kind) and counted_at(room, point) else 1.0

static func on_dial(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	return DressingSite.dialled(catalogue, room.id, DistanceDial.numbers(catalogue), room.miniature, room.terrain)

static func keep(room: MapRoomView, batch: MultiMeshInstance3D, custom: PackedColorArray, ranks: PackedFloat32Array, feet: AABB) -> void:
	batch.set_meta(CUSTOM, custom)
	var far: float = DialLevels.far_of(custom)
	if ranks.is_empty() and far >= 1.0:
		return
	DialRoom.of(room).keep(batch, far, feet, ranks, int(batch.get_meta(BASE, 0)))

static func feet_of(batch: MultiMeshInstance3D, poses: Array) -> AABB:
	var custom: PackedColorArray = batch.get_meta(CUSTOM, PackedColorArray())
	var feet := AABB()
	for i: int in range(poses.size()):
		var pose: Transform3D = poses[i]
		var foot: Vector3 = pose * DistanceDial.pivot_of(custom[i]) if i < custom.size() else pose.origin
		feet = AABB(foot, Vector3.ZERO) if i == 0 else feet.expand(foot)
	return feet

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

static func landmark_of(dial: Dictionary, stood: Array) -> Node3D:
	if not DistanceDial.on(dial):
		return null
	var kinds: Array = dial.get("landmark_kinds", [])
	var found: Node3D = null
	var tallest: float = -1.0
	for pair: Array in stood:
		var holder: Node3D = pair[0]
		var item: Dictionary = pair[1]
		if str(item.get("origin", "")) == "seeded" or not PropNames.kind_of(str(item.get("prop", ""))) in kinds \
				or str(item.get("amount", "one")) != "one" or int(item.get("n", 0)) > 1 or item.has("amount_copy"):
			continue
		var height: float = MapProps.extent_of(holder).size.y * holder.scale.y
		if height > tallest:
			found = holder
			tallest = height
	return found
