class_name CaveWallArt
extends RefCounted

const KEEP: float = 0.15
const REACH: float = 1.1
const MIX: float = 0.85
const TONE := Color(0.86, 0.82, 0.76)
const NORMAL_FADE: float = 0.35

static func onto_rock(holder: Node3D, rough: bool = false) -> void:
	for found: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var panel := found as MeshInstance3D
		var quad := panel.mesh as QuadMesh
		var picture: StandardMaterial3D = (quad.material if quad != null else null) as StandardMaterial3D
		if quad == null or picture == null or picture.albedo_texture == null:
			continue
		if project(holder, panel.transform * quad.center_offset, quad.size * Vector2(holder.scale.x * panel.scale.x, holder.scale.y * panel.scale.y), picture.albedo_texture, rough, picture.albedo_color.a):
			panel.visible = false

static func project(holder: Node3D, middle_local: Vector3, size: Vector2, texture: Texture2D, rough: bool = false, strength: float = 1.0) -> bool:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility" or texture == null:
		return false
	var flat: Variant = null
	if rough:
		flat = Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), middle_local)
	var shell: Variant = shell_pose(holder, middle_local, size, flat)
	if shell == null and flat == null:
		return false
	var decal := Decal.new()
	decal.name = "ArtOnRock"
	decal.modulate = TONE
	decal.albedo_mix = MIX * strength
	decal.normal_fade = NORMAL_FADE
	decal.size = Vector3(size.x, REACH * 2.0, size.y)
	decal.transform = shell if shell != null else flat
	if shell != null:
		decal.cull_mask = RenderLayers.PAINTED_ROCK_LAYER
	holder.add_child(decal)
	var prepared: String = prepared_for(texture)
	if prepared.is_empty():
		decal.texture_albedo = texture
		return true
	KitLoad.late_for(decal, prepared, func(held: Decal, rock: Resource) -> void:
		held.texture_albedo = rock as Texture2D if rock is Texture2D else texture)
	return true

static func pictures() -> PackedStringArray:
	return PackedStringArray(ImportedPieces.column("on_rock").values())

static func prepared_for(texture: Texture2D) -> String:
	return str(NatureKit.entry_of("mural_" + texture.resource_path.get_file().get_basename()).get("on_rock", ""))

static func shell_pose(holder: Node3D, middle_local: Vector3, size: Vector2, rough_fallback: Variant = null) -> Variant:
	var room: Node3D = holder
	var to_room := Transform3D.IDENTITY
	while room != null and CaveRoomField.of(room) == null:
		to_room = room.transform * to_room
		room = room.get_parent() as Node3D
	if room == null:
		return null
	var field: CaveRoomField = CaveRoomField.of(room)
	var normal: Vector3 = -(to_room.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	if normal == Vector3.ZERO:
		return rough_fallback
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var middle: Vector3 = to_room * middle_local
	var seat: Vector3 = field.against_wall(tangent * middle.dot(tangent), normal, KEEP)
	if seat == Vector3.INF:
		return rough_fallback
	var hung := Vector3(seat.x, middle.y, seat.z)
	hung -= normal * field.stand_off(hung, -normal, size.x, size.y, CaveRoomField.LOOK_BEHIND)
	var at: Vector3 = hung + normal * (REACH * 0.5)
	var side: Vector3 = -normal
	return to_room.affine_inverse() * Transform3D(Basis(tangent, side, tangent.cross(side)), at)
