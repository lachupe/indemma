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
var wall_scale: float = 1.0
var faded_materials: Dictionary[int, Material] = {}
var fade_pass: int = -1
## What stands outside a side's wall group but fades with that side's wall (fade_with_side()), side -> pieces: what backs
## onto the side between the camera and the character as the wall faded (FIX.110; EdgeLayer's batches).
var side_followers: Dictionary[int, Array] = {}

## The material a piece shows when its wall is solid (the fade swaps it for a see-through one and back), or null.
static func opaque_of(node: Node) -> Material:
	return TypedRead.meta(node, &"opaque_material") as Material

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
	var turn: Basis = global_transform.basis.orthonormalized()
	for side: int in range(wall_groups.size()):
		var group: Node3D = wall_groups[side]
		var middle: Vector3 = group.get_meta("plane_center", Vector3.ZERO)
		var half: Vector3 = normals[side].cross(Vector3.UP) * (Grid.SIZE * 0.5)
		var faded: bool = SightCone.Wall.fades(camera, to_global(middle - half), to_global(middle + half), turn * normals[side], subject, transparent_walls, wall_scale)
		faded = faded and not SightCone.under_feet(group_top(group), subject, wall_scale)
		group.visible = true
		if group.has_meta("faded") and bool(group.get_meta("faded")) == faded:
			continue
		group.set_meta("faded", faded)
		var pieces: Array = []
		pieces.append_array(wall_meshes(group))
		pieces.append_array(side_followers.get(side, []) as Array)
		for child: Variant in pieces:
			if not is_instance_valid(child):
				continue
			var mesh := child as GeometryInstance3D
			if mesh == null:
				continue
			if mesh.has_meta("fade_hides"):
				var single := mesh as MeshInstance3D
				if single == null:
					mesh.visible = not faded
					continue
				WallFade.clear_storey_cut(single)
				if single.has_meta("side_faded"):
					var record: Array[Array] = single.get_meta("side_faded")
					restore_surfaces(single, record)
					single.remove_meta("side_faded")
				if faded:
					single.set_meta("side_faded", fade_surfaces(single))
				continue
			if not mesh.has_meta("opaque_material"):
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

static func fade_surfaces(piece: MeshInstance3D) -> Array:
	var record: Array[Array] = []
	if piece.material_override != null:
		fade_surface(piece, -1, piece.material_override, record)
	elif piece.mesh != null:
		for surface: int in range(piece.mesh.get_surface_count()):
			var material: Material = piece.get_active_material(surface)
			if material != null:
				fade_surface(piece, surface, material, record)
	return record

static func fade_surface(piece: MeshInstance3D, slot: int, material: Material, record: Array) -> void:
	var shaded := material as ShaderMaterial
	if shaded != null and shaded.shader == HouseScans.RELIEF_SHADER:
		var set_already: Variant = piece.get_instance_shader_parameter("house_cutaway")
		if not (set_already is bool and bool(set_already)):
			piece.set_instance_shader_parameter("house_cutaway", true)
			record.append([-2, null, null])
		return
	var faint: Material = translucent_copy(material)
	var kept: Material = piece.material_override if slot < 0 else piece.get_surface_override_material(slot)
	wear(piece, slot, faint)
	record.append([slot, kept, faint])

static func wear(piece: MeshInstance3D, slot: int, material: Material) -> void:
	if slot < 0:
		piece.material_override = material
	else:
		piece.set_surface_override_material(slot, material)

static func worn(piece: MeshInstance3D, slot: int) -> Material:
	if slot < 0:
		return piece.material_override
	return piece.get_surface_override_material(slot) if slot < piece.get_surface_override_material_count() else null

static func surfaces_faded(piece: MeshInstance3D, record: Array) -> bool:
	return record.all(func(entry: Array) -> bool: return int(entry[0]) == -2 or worn(piece, int(entry[0])) == entry[2])

static func restore_surfaces(piece: MeshInstance3D, record: Array) -> void:
	for entry: Array in record:
		var slot: int = entry[0]
		if slot == -2:
			piece.set_instance_shader_parameter("house_cutaway", false)
		elif worn(piece, slot) == entry[2]:
			var kept: Material = entry[1]
			wear(piece, slot, kept)

static func group_top(group: Node3D) -> float:
	var held: Vector2 = group.get_meta("wall_top", Vector2(-1.0, 0.0))
	if int(held.x) != group.get_child_count():
		held = Vector2(group.get_child_count(), SightCone.Wall.top_of(wall_meshes(group)))
		group.set_meta("wall_top", held)
	return held.y

static func wall_meshes(group: Node3D) -> Array[Node]:
	var found: Array[Node] = []
	for child: Node in group.get_children():
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			found.append(child)
		elif child.has_meta("piece"):
			found.append_array(child.get_children())
	return found

## Makes `piece`, which stands outside side `side`'s wall group, fade with that side's wall (update_wall_visibility()):
## see-through, surface by surface where it has no `material_override`; only a batch of plants without one is hidden
## while the wall is faded, as a side's band of trees is. Its state now is the side's.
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
