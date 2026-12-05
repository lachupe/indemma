class_name Chamber
extends Node3D

# What every room on the map is built on: its wall groups, the box and material helpers the
# builders share, and the rule that fades a wall standing between the camera and the character.
# Named for the stone chamber of the first study, which this class used to build as well; that
# study is gone and MapRoomView is the only thing built on it now.

var wall_groups: Array[Node3D] = []
var wall_shells: Array[Node3D] = []
var normals: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
var stone: Array[StandardMaterial3D] = []
var trim: StandardMaterial3D
var transparent_walls: bool = true
var faded_materials: Dictionary[int, Material] = {}
## How tall a wall is measured, from its foot, and the share of the screen's height it must fill
## before it fades. A wall further away than that is not in the way of anything, however it
## stands. MapWindow reads both to tell which rooms need looking at.
const FADE_HEIGHT: float = 3.2
const FADE_SHARE: float = 0.055
## Which of MapWindow's fading passes last looked at this room's walls, so that a pass looks at
## each room once and a room built during one is still looked at.
var fade_pass: int = -1
## What stands outside a side's wall group but fades with that side's wall (fade_with_side()), side -> pieces: what backs
## onto the side between the camera and the character as the wall faded (FIX.110; EdgeLayer's batches).
var side_followers: Dictionary[int, Array] = {}

## The material a piece shows when its wall is solid (the fade swaps it for a see-through one and back), or null.
static func opaque_of(node: Node) -> Material:
	return node.get_meta("opaque_material", null) as Material

func box(parent: Node3D, center: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var shape := ShapeLibrary.make_box(size)
	mesh.mesh = shape
	mesh.material_override = material
	mesh.set_meta("opaque_material", material)
	mesh.position = center
	parent.add_child(mesh)
	return mesh

## The plain stone, trim, timber and paint of the built shapes: one shared material per colour (MaterialLibrary), not
## one per call -- a town's rooms made hundreds of identical ones. Nothing changes what this returns: a switch the
## piece wants (unshaded, blended) is a configuration of its own, asked of MaterialLibrary.standard() with the colour
## and PLAIN_ROUGHNESS; a wall fades through a twin of it (translucent_copy()).
func make_material(color: Color) -> StandardMaterial3D:
	return MaterialLibrary.standard(color, PLAIN_ROUGHNESS)

const PLAIN_ROUGHNESS: float = 0.95

## The names of the wall pieces the fade met without their opaque material (FIX.318), which no builder should leave.
var unrecorded_pieces: Array[String] = []

func update_wall_visibility(camera: Camera3D, focus_point: Vector3 = Vector3.INF) -> void:
	var subject: Vector3 = global_position if focus_point == Vector3.INF else focus_point
	# The room's own turn: a miniature's rooms are turned with it where it faces another way.
	var turn: Basis = global_transform.basis.orthonormalized()
	for side: int in range(wall_groups.size()):
		var group: Node3D = wall_groups[side]
		var faded: bool = fades(camera, to_global(group.get_meta("plane_center", Vector3.ZERO)), turn * normals[side], subject, transparent_walls)
		group.visible = true
		if group.has_meta("faded") and bool(group.get_meta("faded")) == faded:
			continue
		group.set_meta("faded", faded)
		var pieces: Array = []
		pieces.append_array(wall_meshes(group))
		pieces.append_array(side_followers.get(side, []) as Array)
		for child: Variant in pieces:
			# A follower may have been freed with its own group (a street's frontage built again).
			if not is_instance_valid(child):
				continue
			var mesh := child as GeometryInstance3D
			if mesh == null:
				continue
			# What keeps its own colours (a tree of a side's band, MapRoomView.build_band()) is hidden instead.
			if mesh.has_meta("fade_hides"):
				mesh.visible = not faded
				continue
			# A piece some builder put in a wall group without recording its opaque material (FIX.318): record the
			# material it shows now, which is the opaque one because only this function ever swaps a piece's
			# material and it records first; a piece with no material of its own cannot fade and is skipped.
			if not mesh.has_meta("opaque_material"):
				# Kept so that a test finds the builder (tests/town_sides_smoke.gd): the fade copes, the rule is still that
				# every builder records it.
				unrecorded_pieces.append(str(mesh.name))
				if mesh.material_override == null:
					continue
				mesh.set_meta("opaque_material", mesh.material_override)
			var material: Material = mesh.get_meta("opaque_material") as Material
			if material == null:
				continue
			if not faded:
				mesh.material_override = material
				continue
			var key: int = material.get_instance_id()
			if not faded_materials.has(key):
				faded_materials[key] = translucent_copy(material)
			mesh.material_override = faded_materials[key]

## Whether a wall whose plane passes through `plane` (global) with `normal` fades for `camera` and `subject` (the one rule: a room's walls here,
## the bake's kit walls in SideKitDraw.fade()). Shared walls have no intrinsic "front room": a wall fades when its plane separates the subject
## from the camera, from either direction, and it stands tall enough on the screen (FADE_HEIGHT, FADE_SHARE) to be in the way.
static func fades(camera: Camera3D, plane: Vector3, normal: Vector3, subject: Vector3, transparent: bool) -> bool:
	if not transparent:
		return false
	var eye: Vector3 = camera.get_camera_transform().origin
	var screen: float = maxf(1.0, camera.get_viewport().get_visible_rect().size.y)
	var screen_height: float = 0.0
	if not camera.is_position_behind(plane + Vector3.UP * (FADE_HEIGHT * 0.5)):
		screen_height = camera.unproject_position(plane).distance_to(camera.unproject_position(plane + Vector3.UP * FADE_HEIGHT)) / screen
	return screen_height > FADE_SHARE and normal.dot(eye - plane) * normal.dot(subject - plane) < -0.03

## What fades of a side's wall group: its own pieces, the batches of a closed side's band of growth or rock
## (MapRoomView.build_band()), and those of each cell's piece of a long side of a room drawn over several cells
## (MapRoomView.build_long_side()).
static func wall_meshes(group: Node3D) -> Array[Node]:
	var found: Array[Node] = []
	for child: Node in group.get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			found.append(child)
		elif child.has_meta("piece"):
			found.append_array(child.get_children())
	return found

## Makes `piece`, which stands outside side `side`'s wall group, fade with that side's wall (update_wall_visibility()):
## see-through through its own `material_override` where it has one, else hidden while the wall is faded, as a side's
## band of trees is. Its state now is the side's.
func fade_with_side(side: int, piece: GeometryInstance3D) -> void:
	if piece.material_override != null:
		piece.set_meta("opaque_material", piece.material_override)
	else:
		piece.set_meta("fade_hides", true)
	# A way's window swaps what fills it as the game's state changes (WayObject.draw_state()): the pieces it let go of leave the list.
	var kept: Array = (side_followers.get(side, []) as Array).filter(func(old: Variant) -> bool:
		return is_instance_valid(old) and not (old as Node).is_queued_for_deletion())
	kept.append(piece)
	side_followers[side] = kept
	# A side already faded when the piece is added takes it along at the next change only: drop the side's state so
	# that the next pass applies it to all of them.
	if side < wall_groups.size():
		wall_groups[side].remove_meta("faded")

## How much of a faded plain piece shows.
const PLAIN_FADE_OPACITY: float = 0.24

## A see-through copy of a wall material.
##
## Asset-pack pieces are drawn through the palette shader and the built-in boxes through a
## plain material, and the two go transparent in quite different ways.
static func translucent_copy(material: Material) -> Material:
	var shaded := material as ShaderMaterial
	if shaded != null:
		return Palette.faded(shaded)
	# The library's twin, one per material and kept: a copy made here for each piece and dropped as it turned solid
	# again made and destroyed the see-through shader as the camera moved, and the game waited on its compiling
	# (MaterialLibrary's header).
	return MaterialLibrary.see_through(material, PLAIN_FADE_OPACITY)

func is_wall_faded(side: int) -> bool:
	return bool(wall_groups[side].get_meta("faded", false))

## Whether any of the room's walls is see-through just now.
func any_wall_faded() -> bool:
	for group: Node3D in wall_groups:
		if bool(group.get_meta("faded", false)):
			return true
	return false
