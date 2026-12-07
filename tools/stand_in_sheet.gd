extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const CELL: float = 2.6
const FIT: float = 1.6
const FIGURE_TINTS: Dictionary[String, String] = {
	"man": "man", "elf": "elf", "dwarf": "dwarf", "hobbit": "hobbit", "orc": "orc", "troll": "troll", "mount": "horse",
	"quadruped": "cattle", "hound": "wolf", "bird": "bird", "fowl": "fowl", "bat": "bat", "serpent": "snake",
	"fish": "fish", "swarm": "insect", "crawler": "crawler", "lowbeast": "lizard", "dragon": "dragon", "demon": "demon",
	"golem": "construct", "tree": "plant", "bush": "undergrowth", "mound": "beast", "cloud": "vapour",
}

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var out: String = HeadlessWorld.argument("out")
	if not HeadlessWorld.require_drawing("stand_in_sheet"):
		quit(1)
		return
	var catalogue := CreatureCatalogue.load_default()
	var stage := Node3D.new()
	root.add_child(stage)
	var columns: int = 8
	var at: int = 0
	for shape: String in Silhouettes.SHAPES:
		var entry: Dictionary = catalogue.archetypes.get(FIGURE_TINTS[shape], {})
		var tint := Color(str(entry.get("tint", "#8a8377")))
		_place(stage, Silhouettes.mesh(shape), tint, shape, Vector3(float(at % columns), 0.0, -float(at / columns)), 1.0)
		at += 1
	at = 0
	for shape: String in StandIns.SHAPES:
		var kind: String = StandIns.SHAPES[shape]
		_place(stage, StandIns.shape_mesh(shape), StandIns.TINT[kind], shape,
			Vector3(float(at % columns), 0.0, -float(at / columns) - 3.6), 1.15)
		at += 1
	_light(stage)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 17.5
	stage.add_child(camera)
	var middle := Vector3((columns - 1) * CELL * 0.5, 0.6, -2.9 * CELL)
	camera.look_at_from_position(middle + Vector3(0.0, 14.0, 13.0), middle)
	camera.current = true
	for frame: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var saved: Error = root.get_texture().get_image().save_png(out)
	print("CHECK stand-in sheet %s: %s" % [out, error_string(saved)])
	quit(0 if saved == OK else 1)

func _place(stage: Node3D, mesh: Mesh, tint: Color, label: String, cell: Vector3, fit: float) -> void:
	var drawn := MeshInstance3D.new()
	drawn.mesh = mesh
	var box: AABB = mesh.get_aabb()
	var longest: float = maxf(box.size.x, maxf(box.size.y, box.size.z))
	drawn.scale = Vector3.ONE * (FIT * fit / longest)
	drawn.position = cell * CELL - Vector3((box.position.x + box.size.x * 0.5), 0.0, 0.0) * drawn.scale.x
	drawn.rotation.y = deg_to_rad(-25.0)
	stage.add_child(drawn)
	drawn.set_instance_shader_parameter(Silhouettes.TINT, tint)
	var name := Label3D.new()
	name.text = label
	name.pixel_size = 0.006
	name.font_size = 48
	name.outline_size = 10
	name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name.no_depth_test = true
	name.modulate = Color(0.1, 0.1, 0.12)
	name.outline_modulate = Color(0.95, 0.95, 0.95)
	name.position = cell * CELL + Vector3(0.0, 0.05, 1.05)
	stage.add_child(name)

func _light(stage: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.78, 0.8, 0.82)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	environment.ambient_light_energy = 0.6
	world.environment = environment
	stage.add_child(world)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40.0, 30.0)
	ground.mesh = plane
	ground.position = Vector3(9.0, 0.0, -8.0)
	ground.material_override = MaterialLibrary.standard(Color(0.62, 0.62, 0.6))
	stage.add_child(ground)
