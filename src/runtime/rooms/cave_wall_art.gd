class_name CaveWallArt
extends RefCounted
## Wall art in a cave shell room (FEAT.212; the user, 2026-11-24, on 7411's carvings: "supposed to be on the walls, not as a mural on a plate"): the
## picture is projected onto the shell's own rock as a decal, so that it follows the uneven wall, instead of a flat panel stood by the room's old square
## wall and half sunk in the rock. Outside a shell, and in the Compatibility renderer (no decals), the panel stays as it is.

## How far from the rock the wall is looked for, and how deep the projection reaches either side of it.
const KEEP: float = 0.15
const REACH: float = 1.1
## How much of the picture's colour lies over the rock, and how faint it is: carved and painted on stone, not a print.
const MIX: float = 0.85
const TONE := Color(0.86, 0.82, 0.76)
## Where the rock turns away from the projection (a floor, a ledge's top), the picture fades out.
const NORMAL_FADE: float = 0.35

## Moves `holder`'s picture panels (PropWallArt.lay_fresco(), lay_art()) onto the rock of its shell room. Nothing where the room has no shell.
static func onto_rock(holder: Node3D) -> void:
	for found: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var panel := found as MeshInstance3D
		var quad := panel.mesh as QuadMesh
		var picture: StandardMaterial3D = (quad.material if quad != null else null) as StandardMaterial3D
		if quad == null or picture == null or picture.albedo_texture == null:
			continue
		if project(holder, panel.transform * quad.center_offset, quad.size, picture.albedo_texture, maxi(1, roundi(picture.uv1_scale.x))):
			panel.visible = false

## A carved or modelled piece of wall art (a relief, PropWallArt.place_wall_art()) in a shell room: its picture of assets/murals (`picture`) projected
## onto the rock over the piece's own width and height, and the piece hidden; it would stand as a plate half in the rock.
static func carve(holder: Node3D, picture: String) -> void:
	var path: String = "res://assets/murals/%s.jpg" % picture
	if picture.is_empty() or not ResourceLoader.exists(path):
		return
	var box := AABB()
	var meshes: Array[MeshInstance3D] = []
	for found: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		if piece.mesh == null:
			continue
		var own: AABB = piece.transform * piece.mesh.get_aabb()
		box = own if meshes.is_empty() else box.merge(own)
		meshes.append(piece)
	if meshes.is_empty():
		return
	var size := Vector2(maxf(box.size.x, box.size.z), box.size.y)
	if project(holder, box.get_center(), size, load(path) as Texture2D, maxi(1, roundi(size.x / maxf(size.y, 0.5)))):
		for piece: MeshInstance3D in meshes:
			piece.visible = false

## The picture prepared for the rock (tools/murals_on_rock.py: its frame cropped, its edges fading into the stone), where there is one.
static func on_rock(texture: Texture2D) -> Texture2D:
	var path: String = texture.resource_path.get_basename() + "_rock.png"
	return load(path) as Texture2D if texture.resource_path.begins_with("res://assets/murals/") and ResourceLoader.exists(path) else texture

## Projects `texture`, `pieces` side by side, `size` wide and tall round `middle` (in `holder`'s frame), onto the rock behind it. False where the room has
## no shell or no wall is found behind it.
static func project(holder: Node3D, middle_local: Vector3, size: Vector2, texture: Texture2D, pieces: int) -> bool:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility" or texture == null:
		return false
	var room: Node3D = holder
	var to_room := Transform3D.IDENTITY
	while room != null and CaveRoomField.of(room) == null:
		to_room = room.transform * to_room
		room = room.get_parent() as Node3D
	if room == null:
		return false
	var field: CaveRoomField = CaveRoomField.of(room)
	var normal: Vector3 = -(to_room.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()   # the art faces the room: the wall lies behind it
	if normal == Vector3.ZERO:
		return false
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var middle: Vector3 = to_room * middle_local
	var seat: Vector3 = field.against_wall(tangent * middle.dot(tangent), normal, KEEP)
	if seat == Vector3.INF:
		return false
	texture = on_rock(texture)
	var along: float = size.x / pieces
	for index: int in range(pieces):
		var decal := Decal.new()
		decal.name = "ArtOnRock"
		decal.texture_albedo = texture
		decal.modulate = TONE
		decal.albedo_mix = MIX
		decal.normal_fade = NORMAL_FADE
		decal.size = Vector3(along, REACH * 2.0, size.y)
		var at: Vector3 = Vector3(seat.x, middle.y, seat.z) + tangent * (along * (index + 0.5) - size.x * 0.5) - normal * (REACH * 0.5)
		var side: Vector3 = -normal
		decal.transform = to_room.affine_inverse() * Transform3D(Basis(tangent, side, tangent.cross(side)), at)
		holder.add_child(decal)
	return true
