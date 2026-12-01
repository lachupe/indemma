@tool
extends EditorScenePostImport

# Runs when Godot imports a model whose .import file names it (import_script/path), to mend what
# a pack ships in a shape the rest of the project cannot use. Three things, each only where it
# applies:
#
# - A model that ships its texture beside it rather than inside it gets it on every surface
#   (TEXTURES), so the catalogue's tint and glow work on it as on any other model: they copy the
#   active material. The Tennessippi treants' FBX files name no texture.
# - Clips named after one animal get the plain names EntityView binds: Low World's
#   a_bear_walk_01 becomes walk (LOW_WORLD_CLIP), and a clip left under a working name is
#   renamed by hand (RENAMES).
# - A skinned mesh whose vertices are not in its skeleton's rest space is moved into it. Such a
#   mesh is drawn right, since skinning applies rest times inverse bind to every vertex, but
#   EntityView.measure() reads the mesh's own bounds under its nodes and so sizes it wrongly:
#   the treants measured 100 times their height, drawn at a hundredth of the size asked for,
#   and the Standout 7 Horror bodies, the blue Army captain and the skeleton archer were small.
#   Where rest times inverse bind is one and the same transform M for every bone the mesh is
#   bound to, the vertices are multiplied by M and each inverse bind by M's inverse: drawn
#   exactly as before, measured as drawn. Where they differ the mesh is left alone.

## A model's source file, or the folder holding it, to the texture its surfaces are drawn with,
## and whether it is a palette to be read texel by texel (no filtering).
const TEXTURES: Dictionary = {
	"res://assets/creatures/treant/Tree01_FBX.fbx": ["Tree01_Albedo_Dark.png", false],
	"res://assets/creatures/treant/Tree02_FBX.fbx": ["Tree02_Albedo_Dark.png", false],
}

## Low World names its clips a_bear_walk_01; EntityView looks for walk.
const LOW_WORLD_CLIP: String = "^a_[a-z]+_([a-z]+)_[0-9]+$"
## Clips a pack left under a working name. The bear's standing loop is "[Action Stash].001"
## (the importer writes "_Action Stash]_001"): two seconds, the length of every other Low World
## idle, standing at full height, where its sleep lies at 57% of it.
const RENAMES: Dictionary = {
}

func _post_import(scene: Node) -> Object:
	var source: String = get_source_file()
	texture_surfaces(scene, source)
	rename_clips(scene, source)
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		rest_bind(node as MeshInstance3D, source)
	return scene

func texture_surfaces(scene: Node, source: String) -> void:
	var entry: Variant = TEXTURES.get(source, TEXTURES.get(source.get_base_dir(), null))
	if not entry is Array:
		return
	var path: String = source.get_base_dir().path_join(str(entry[0]))
	# On the first import the texture beside it may not be imported yet: read the file itself
	# then, and the (small) texture is kept inside the imported scene.
	var texture: Texture2D = null
	if FileAccess.file_exists(path + ".import"):
		texture = load(path) as Texture2D
	if texture == null and FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null:
			texture = ImageTexture.create_from_image(image)
	if texture == null:
		push_warning("pack_import: no texture at %s for %s" % [path, source])
		return
	var material := StandardMaterial3D.new()
	material.resource_name = str(entry[0]).get_basename()
	material.albedo_texture = texture
	material.roughness = 0.9
	if bool(entry[1]):
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (node as MeshInstance3D).mesh
		if mesh != null:
			for surface: int in mesh.get_surface_count():
				mesh.surface_set_material(surface, material)

func rename_clips(scene: Node, source: String) -> void:
	var pattern := RegEx.create_from_string(LOW_WORLD_CLIP)
	var named: Dictionary = RENAMES.get(source, {})
	for node: Node in scene.find_children("*", "AnimationPlayer", true, false):
		var player := node as AnimationPlayer
		for library_name: StringName in player.get_animation_library_list():
			var library: AnimationLibrary = player.get_animation_library(library_name)
			for clip: String in named:
				if library.has_animation(clip) and not library.has_animation(str(named[clip])):
					library.rename_animation(clip, str(named[clip]))
			for clip: StringName in library.get_animation_list():
				var found: RegExMatch = pattern.search(str(clip))
				if found != null and not library.has_animation(found.get_string(1)):
					library.rename_animation(clip, found.get_string(1))

func rest_bind(mesh_instance: MeshInstance3D, source: String) -> void:
	var skin: Skin = mesh_instance.skin
	var skeleton := mesh_instance.get_node_or_null(mesh_instance.skeleton) as Skeleton3D
	var mesh := mesh_instance.mesh as ArrayMesh
	if skin == null or skeleton == null or mesh == null or skin.get_bind_count() == 0:
		return
	var common := Transform3D()
	for bind: int in skin.get_bind_count():
		var bone: int = skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(bind))
		if bone < 0:
			return
		var m: Transform3D = skeleton.get_bone_global_rest(bone) * skin.get_bind_pose(bind)
		if bind == 0:
			common = m
		elif not near(m, common):
			return
	if near(common, Transform3D.IDENTITY):
		return
	if mesh.get_blend_shape_count() > 0:
		push_warning("pack_import: %s keeps its bind (blend shapes)" % source)
		return
	var moved := ArrayMesh.new()
	moved.resource_name = mesh.resource_name
	var normals: Basis = common.basis.inverse().transposed()
	for surface: int in mesh.get_surface_count():
		var arrays: Array = mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in vertices.size():
			vertices[i] = common * vertices[i]
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			var n: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i: int in n.size():
				n[i] = (normals * n[i]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = n
		if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
			var t: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i: int in range(0, t.size(), 4):
				var v: Vector3 = (common.basis * Vector3(t[i], t[i + 1], t[i + 2])).normalized()
				t[i] = v.x
				t[i + 1] = v.y
				t[i + 2] = v.z
			arrays[Mesh.ARRAY_TANGENT] = t
		moved.add_surface_from_arrays(mesh.surface_get_primitive_type(surface), arrays)
		moved.surface_set_material(surface, mesh.surface_get_material(surface))
		moved.surface_set_name(surface, mesh.surface_get_name(surface))
	mesh_instance.mesh = moved
	var rebound: Skin = skin.duplicate() as Skin
	var undo: Transform3D = common.affine_inverse()
	for bind: int in rebound.get_bind_count():
		rebound.set_bind_pose(bind, rebound.get_bind_pose(bind) * undo)
	mesh_instance.skin = rebound

static func near(a: Transform3D, b: Transform3D) -> bool:
	var scale: float = maxf(a.basis.get_scale().length(), 1e-6)
	return (a.basis.x - b.basis.x).length() < 1e-3 * scale and (a.basis.y - b.basis.y).length() < 1e-3 * scale \
		and (a.basis.z - b.basis.z).length() < 1e-3 * scale \
		and (a.origin - b.origin).length() < 1e-3 * maxf(1.0, a.origin.length())
