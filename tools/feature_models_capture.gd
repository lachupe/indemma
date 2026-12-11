extends SceneTree

# Close-ups of the models the land features drawer (FeatureDressing) uses, one picture a piece, each alone on a plain
# ground under a noon light, the camera framing its bounds from a three-quarter view. Off screen only, in a virtual display:
#
#   xvfb-run -a -s "-screen 0 1024x1024x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/feature_models_capture.gd -- --out=/tmp/models [--size=512]
#
# Each picture is OUT/<group>--<piece>.png; the groups are the drawer's: its rock pools (boulders, scree, crags), the
# stone-towers spires, the mossy wall fragments, the menhir, the cave kit's overhang and arch, the bushes and the lone
# trees. A piece whose mesh is not here (an uninstalled pack) is left out and named in the output.

const GROUPS: Dictionary = {
	"boulders": [], "scree": [], "crags": [],
	"spires": ["towers_rock_spire_narrow", "towers_rock_spire_slender", "towers_rock_spire_tall_single", "towers_rock_spire_needle"],
	"ruined_walls": ["mossy_wall_fragment_low", "mossy_wall_fragment_stepped", "mossy_wall_fragment_high"],
	"standing_stones": ["menhir"],
	"faces": ["cave_overhang", "arch"],
	"thickets": ["bush", "bush_small", "fern", "plant"],
	"lone_trees": ["tree_broadleaf", "tree_broadleaf_d", "tree_conifer", "tree_conifer_b"],
}

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var out: String = HeadlessWorld.argument("out", "")
	var size: int = int(HeadlessWorld.argument("size", "512"))
	if out.is_empty():
		push_error("Give --out=")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(size, size)
	var stage := Node3D.new()
	root.add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("9aa3a6")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("c9ccc4")
	environment.environment.ambient_light_energy = 0.6
	stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-50.0), deg_to_rad(-35.0), 0.0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200.0, 200.0)
	ground.mesh = plane
	stage.add_child(ground)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.current = true
	var missing: Array[String] = []
	var taken: int = 0
	for group: String in GROUPS:
		var pieces: Array[String] = []
		pieces.assign(GROUPS[group])
		if pieces.is_empty():
			pieces = NatureKit.pool(group)
		for piece: String in pieces:
			var mesh: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
			if mesh == null:
				missing.append(piece)
				continue
			var model := MeshInstance3D.new()
			model.mesh = mesh
			stage.add_child(model)
			var box: AABB = mesh.get_aabb()
			model.position = Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
			var reach: float = maxf(box.size.length(), 0.01)
			var middle := Vector3(0.0, box.size.y * 0.45, 0.0)
			camera.position = middle + Vector3(0.75, 0.5, 1.0).normalized() * reach * 1.25
			camera.look_at(middle)
			camera.near = reach * 0.01
			camera.far = reach * 20.0
			for frame: int in range(4):
				await process_frame
			await RenderingServer.frame_post_draw
			var image: Image = root.get_texture().get_image()
			image.save_png("%s/%s--%s.png" % [out, group, piece])
			taken += 1
			model.queue_free()
			await process_frame
	print("feature_models_capture: %d pictures in %s; missing: %s" % [taken, out, str(missing)])
	quit(0)
