class_name CaveWallArt
extends RefCounted
const LapSpy_cave_wall_art = preload("res://tools/lap_spy.gd")

const KEEP: float = 0.15
const REACH: float = 1.1
const MIX: float = 0.85
const TONE := Color(0.86, 0.82, 0.76)
const NORMAL_FADE: float = 0.35

static func onto_rock(holder: Node3D, rough: bool = false) -> void:
	LapSpy_cave_wall_art.lap("cave_wall_art:11")
	for found: Node in holder.find_children("*", "MeshInstance3D", true, false):
		LapSpy_cave_wall_art.lap("cave_wall_art:12")
		var panel := found as MeshInstance3D
		LapSpy_cave_wall_art.lap("cave_wall_art:13")
		var quad := panel.mesh as QuadMesh
		LapSpy_cave_wall_art.lap("cave_wall_art:14")
		var picture: StandardMaterial3D = (quad.material if quad != null else null) as StandardMaterial3D
		LapSpy_cave_wall_art.lap("cave_wall_art:15")
		if quad == null or picture == null or picture.albedo_texture == null:
			LapSpy_cave_wall_art.lap("cave_wall_art:16")
			continue
		LapSpy_cave_wall_art.lap("cave_wall_art:17")
		if project(holder, panel.transform * quad.center_offset, quad.size * Vector2(holder.scale.x * panel.scale.x, holder.scale.y * panel.scale.y), picture.albedo_texture, rough, picture.albedo_color.a):
			LapSpy_cave_wall_art.lap("cave_wall_art:18")
			panel.visible = false

static func project(holder: Node3D, middle_local: Vector3, size: Vector2, texture: Texture2D, rough: bool = false, strength: float = 1.0) -> bool:
	LapSpy_cave_wall_art.lap("cave_wall_art:21")
	if RenderingServer.get_current_rendering_method() == "gl_compatibility" or texture == null:
		LapSpy_cave_wall_art.lap("cave_wall_art:22")
		return false
	LapSpy_cave_wall_art.lap("cave_wall_art:23")
	var flat: Variant = null
	LapSpy_cave_wall_art.lap("cave_wall_art:24")
	if rough:
		LapSpy_cave_wall_art.lap("cave_wall_art:25")
		flat = Transform3D(Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN), middle_local)
	LapSpy_cave_wall_art.lap("cave_wall_art:26")
	var shell: Variant = shell_pose(holder, middle_local, size, flat)
	LapSpy_cave_wall_art.lap("cave_wall_art:27")
	if shell == null and flat == null:
		LapSpy_cave_wall_art.lap("cave_wall_art:28")
		return false
	LapSpy_cave_wall_art.lap("cave_wall_art:29")
	var decal := Decal.new()
	LapSpy_cave_wall_art.lap("cave_wall_art:30")
	decal.name = "ArtOnRock"
	LapSpy_cave_wall_art.lap("cave_wall_art:31")
	decal.modulate = TONE
	LapSpy_cave_wall_art.lap("cave_wall_art:32")
	decal.albedo_mix = MIX * strength
	LapSpy_cave_wall_art.lap("cave_wall_art:33")
	decal.normal_fade = NORMAL_FADE
	LapSpy_cave_wall_art.lap("cave_wall_art:34")
	decal.size = Vector3(size.x, REACH * 2.0, size.y)
	LapSpy_cave_wall_art.lap("cave_wall_art:35")
	decal.transform = shell if shell != null else flat
	LapSpy_cave_wall_art.lap("cave_wall_art:36")
	if shell != null:
		LapSpy_cave_wall_art.lap("cave_wall_art:37")
		decal.cull_mask = RenderLayers.PAINTED_ROCK_LAYER
	LapSpy_cave_wall_art.lap("cave_wall_art:38")
	holder.add_child(decal)
	LapSpy_cave_wall_art.lap("cave_wall_art:39")
	var prepared: String = prepared_for(texture)
	LapSpy_cave_wall_art.lap("cave_wall_art:40")
	if prepared.is_empty():
		LapSpy_cave_wall_art.lap("cave_wall_art:41")
		decal.texture_albedo = texture
		LapSpy_cave_wall_art.lap("cave_wall_art:42")
		return true
	LapSpy_cave_wall_art.lap("cave_wall_art:43")
	KitLoad.late_for(decal, prepared, func(held: Decal, rock: Resource) -> void:
		held.texture_albedo = rock as Texture2D if rock is Texture2D else texture)
	LapSpy_cave_wall_art.lap("cave_wall_art:45")
	return true

static func pictures() -> PackedStringArray:
	LapSpy_cave_wall_art.lap("cave_wall_art:48")
	return PackedStringArray(ImportedPieces.column("on_rock").values())

static func prepared_for(texture: Texture2D) -> String:
	LapSpy_cave_wall_art.lap("cave_wall_art:51")
	return str(NatureKit.entry_of("mural_" + texture.resource_path.get_file().get_basename()).get("on_rock", ""))

static func shell_pose(holder: Node3D, middle_local: Vector3, size: Vector2, rough_fallback: Variant = null) -> Variant:
	LapSpy_cave_wall_art.lap("cave_wall_art:54")
	var room: Node3D = holder
	LapSpy_cave_wall_art.lap("cave_wall_art:55")
	var to_room := Transform3D.IDENTITY
	LapSpy_cave_wall_art.lap("cave_wall_art:56")
	while room != null and CaveRoomField.of(room) == null:
		LapSpy_cave_wall_art.lap("cave_wall_art:57")
		to_room = room.transform * to_room
		LapSpy_cave_wall_art.lap("cave_wall_art:58")
		room = room.get_parent() as Node3D
	LapSpy_cave_wall_art.lap("cave_wall_art:59")
	if room == null:
		LapSpy_cave_wall_art.lap("cave_wall_art:60")
		return null
	LapSpy_cave_wall_art.lap("cave_wall_art:61")
	var field: CaveRoomField = CaveRoomField.of(room)
	LapSpy_cave_wall_art.lap("cave_wall_art:62")
	var normal: Vector3 = -(to_room.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
	LapSpy_cave_wall_art.lap("cave_wall_art:63")
	if normal == Vector3.ZERO:
		LapSpy_cave_wall_art.lap("cave_wall_art:64")
		return rough_fallback
	LapSpy_cave_wall_art.lap("cave_wall_art:65")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_cave_wall_art.lap("cave_wall_art:66")
	var middle: Vector3 = to_room * middle_local
	LapSpy_cave_wall_art.lap("cave_wall_art:67")
	var seat: Vector3 = field.against_wall(tangent * middle.dot(tangent), normal, KEEP)
	LapSpy_cave_wall_art.lap("cave_wall_art:68")
	if seat == Vector3.INF:
		LapSpy_cave_wall_art.lap("cave_wall_art:69")
		return rough_fallback
	LapSpy_cave_wall_art.lap("cave_wall_art:70")
	var hung := Vector3(seat.x, middle.y, seat.z)
	LapSpy_cave_wall_art.lap("cave_wall_art:71")
	hung -= normal * field.stand_off(hung, -normal, size.x, size.y)
	LapSpy_cave_wall_art.lap("cave_wall_art:72")
	var at: Vector3 = hung + normal * (REACH * 0.5)
	LapSpy_cave_wall_art.lap("cave_wall_art:73")
	var side: Vector3 = -normal
	LapSpy_cave_wall_art.lap("cave_wall_art:74")
	return to_room.affine_inverse() * Transform3D(Basis(tangent, side, tangent.cross(side)), at)
