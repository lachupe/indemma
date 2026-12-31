class_name Chamber
extends Node3D
const LapSpy_chamber = preload("res://tools/lap_spy.gd")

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
var fade_pass: int = -1
signal piece_came_late
## What stands outside a side's wall group but fades with that side's wall (fade_with_side()), side -> pieces: what backs
## onto the side between the camera and the character as the wall faded (FIX.110; EdgeLayer's batches).
var side_followers: Dictionary[int, Array] = {}

## The material a piece shows when its wall is solid (the fade swaps it for a see-through one and back), or null.
static func opaque_of(node: Node) -> Material:
	LapSpy_chamber.lap("chamber:24")
	return TypedRead.meta(node, &"opaque_material") as Material

func box(parent: Node3D, center: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	LapSpy_chamber.lap("chamber:27")
	var mesh := MeshInstance3D.new()
	LapSpy_chamber.lap("chamber:28")
	var shape := ShapeLibrary.make_box(size)
	LapSpy_chamber.lap("chamber:29")
	mesh.mesh = shape
	LapSpy_chamber.lap("chamber:30")
	mesh.material_override = material
	LapSpy_chamber.lap("chamber:31")
	mesh.set_meta("opaque_material", material)
	LapSpy_chamber.lap("chamber:32")
	mesh.position = center
	LapSpy_chamber.lap("chamber:33")
	parent.add_child(mesh)
	LapSpy_chamber.lap("chamber:34")
	return mesh

## The plain stone, trim, timber and paint of the built shapes: one shared material per colour (MaterialLibrary), not
## one per call -- a town's rooms made hundreds of identical ones. Nothing changes what this returns: a switch the
## piece wants (unshaded, blended) is a configuration of its own, asked of MaterialLibrary.standard() with the colour
## and PLAIN_ROUGHNESS; a wall fades through a twin of it (translucent_copy()).
func make_material(color: Color) -> StandardMaterial3D:
	LapSpy_chamber.lap("chamber:41")
	return MaterialLibrary.standard(color, PLAIN_ROUGHNESS)

const PLAIN_ROUGHNESS: float = 0.95

## The names of the wall pieces the fade met without their opaque material (FIX.318), which no builder should leave.
var unrecorded_pieces: Array[String] = []

func update_wall_visibility(camera: Camera3D, focus_point: Vector3 = Vector3.INF) -> void:
	LapSpy_chamber.lap("chamber:49")
	var subject: Vector3 = global_position if focus_point == Vector3.INF else focus_point
	LapSpy_chamber.lap("chamber:50")
	var turn: Basis = global_transform.basis.orthonormalized()
	LapSpy_chamber.lap("chamber:51")
	for side: int in range(wall_groups.size()):
		LapSpy_chamber.lap("chamber:52")
		var group: Node3D = wall_groups[side]
		LapSpy_chamber.lap("chamber:53")
		var middle: Vector3 = group.get_meta("plane_center", Vector3.ZERO)
		LapSpy_chamber.lap("chamber:54")
		var half: Vector3 = normals[side].cross(Vector3.UP) * (Grid.SIZE * 0.5)
		LapSpy_chamber.lap("chamber:55")
		var faded: bool = SightCone.Wall.fades(camera, to_global(middle - half), to_global(middle + half), turn * normals[side], subject, transparent_walls, wall_scale)
		LapSpy_chamber.lap("chamber:56")
		faded = faded and not SightCone.under_feet(SightCone.Wall.top_held(group, wall_meshes), subject, wall_scale)
		LapSpy_chamber.lap("chamber:57")
		group.visible = true
		LapSpy_chamber.lap("chamber:58")
		if group.has_meta("faded") and bool(group.get_meta("faded")) == faded:
			LapSpy_chamber.lap("chamber:59")
			continue
		LapSpy_chamber.lap("chamber:60")
		group.set_meta("faded", faded)
		LapSpy_chamber.lap("chamber:61")
		var pieces: Array = []
		LapSpy_chamber.lap("chamber:62")
		pieces.append_array(wall_meshes(group))
		LapSpy_chamber.lap("chamber:63")
		pieces.append_array(side_followers.get(side, []) as Array)
		LapSpy_chamber.lap("chamber:64")
		for child: Variant in pieces:
			LapSpy_chamber.lap("chamber:65")
			if not is_instance_valid(child):
				LapSpy_chamber.lap("chamber:66")
				continue
			LapSpy_chamber.lap("chamber:67")
			var mesh := child as GeometryInstance3D
			LapSpy_chamber.lap("chamber:68")
			if mesh == null:
				LapSpy_chamber.lap("chamber:69")
				continue
			LapSpy_chamber.lap("chamber:70")
			if not mesh.has_meta(PieceSurfaces.FADE_HIDES) and not mesh.has_meta("opaque_material"):
				LapSpy_chamber.lap("chamber:71")
				unrecorded_pieces.append(str(mesh.name))
				LapSpy_chamber.lap("chamber:72")
				var own: Material = PieceSurfaces.own_override(mesh)
				LapSpy_chamber.lap("chamber:73")
				if own == null:
					LapSpy_chamber.lap("chamber:74")
					continue
				LapSpy_chamber.lap("chamber:75")
				mesh.set_meta("opaque_material", own)
			LapSpy_chamber.lap("chamber:76")
			if mesh.has_meta(PieceSurfaces.FADE_HIDES) or opaque_of(mesh) != null:
				LapSpy_chamber.lap("chamber:77")
				PieceSurfaces.ask_side(mesh, get_instance_id(), side, faded)

func let_followers_go() -> void:
	LapSpy_chamber.lap("chamber:80")
	for side: int in side_followers:
		LapSpy_chamber.lap("chamber:81")
		_ask(side_followers[side], side, false)

func stand_solid() -> void:
	LapSpy_chamber.lap("chamber:84")
	for side: int in range(wall_groups.size()):
		LapSpy_chamber.lap("chamber:85")
		wall_groups[side].set_meta("faded", false)
		LapSpy_chamber.lap("chamber:86")
		_ask(wall_meshes(wall_groups[side]), side, false)
	LapSpy_chamber.lap("chamber:87")
	let_followers_go()

func _ask(pieces: Array, side: int, on: bool) -> void:
	LapSpy_chamber.lap("chamber:90")
	for piece: Variant in pieces:
		LapSpy_chamber.lap("chamber:91")
		if is_instance_valid(piece) and piece is GeometryInstance3D:
			LapSpy_chamber.lap("chamber:92")
			PieceSurfaces.ask_side(piece as GeometryInstance3D, get_instance_id(), side, on)

static func wall_meshes(group: Node3D) -> Array[Node]:
	LapSpy_chamber.lap("chamber:95")
	var found: Array[Node] = []
	LapSpy_chamber.lap("chamber:96")
	for child: Node in group.get_children():
		LapSpy_chamber.lap("chamber:97")
		if child is MeshInstance3D or child is MultiMeshInstance3D:
			LapSpy_chamber.lap("chamber:98")
			found.append(child)
		elif child.has_meta("piece"):
			LapSpy_chamber.lap("chamber:100")
			found.append_array(child.get_children())
	LapSpy_chamber.lap("chamber:101")
	return found

## Makes `piece`, which stands outside side `side`'s wall group, fade with that side's wall (update_wall_visibility()):
## see-through, surface by surface where it has no `material_override`; only a batch of plants without one is hidden
## while the wall is faded, as a side's band of trees is. Its state now is the side's.
func fade_with_side(side: int, piece: GeometryInstance3D) -> void:
	LapSpy_chamber.lap("chamber:107")
	var own: Material = PieceSurfaces.own_override(piece)
	LapSpy_chamber.lap("chamber:108")
	if own != null:
		LapSpy_chamber.lap("chamber:109")
		piece.set_meta("opaque_material", own)
	else:
		LapSpy_chamber.lap("chamber:111")
		piece.set_meta(PieceSurfaces.FADE_HIDES, true)
	# A way's window swaps what fills it as the game's state changes (WayObject.draw_state()): the pieces it let go of leave the list.
	LapSpy_chamber.lap("chamber:113")
	var kept: Array = (side_followers.get(side, []) as Array).filter(func(old: Variant) -> bool:
		return is_instance_valid(old) and not (old as Node).is_queued_for_deletion())
	LapSpy_chamber.lap("chamber:115")
	kept.append(piece)
	LapSpy_chamber.lap("chamber:116")
	side_followers[side] = kept
	# A side already faded when the piece is added takes it along at the next change only: drop the side's state so
	# that the next pass applies it to all of them.
	LapSpy_chamber.lap("chamber:119")
	if side < wall_groups.size():
		LapSpy_chamber.lap("chamber:120")
		wall_groups[side].remove_meta("faded")
		LapSpy_chamber.lap("chamber:121")
		note_late_piece()

func note_late_piece() -> void:
	LapSpy_chamber.lap("chamber:124")
	if fade_pass >= 0:
		LapSpy_chamber.lap("chamber:125")
		fade_pass = -1
		LapSpy_chamber.lap("chamber:126")
		piece_came_late.emit()

func is_wall_faded(side: int) -> bool:
	LapSpy_chamber.lap("chamber:129")
	return bool(wall_groups[side].get_meta("faded", false))

## Whether any of the room's walls is see-through just now.
func any_wall_faded() -> bool:
	LapSpy_chamber.lap("chamber:133")
	for group: Node3D in wall_groups:
		LapSpy_chamber.lap("chamber:134")
		if bool(group.get_meta("faded", false)):
			LapSpy_chamber.lap("chamber:135")
			return true
	LapSpy_chamber.lap("chamber:136")
	return false
