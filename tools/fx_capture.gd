extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const SHOTS: Array = [
	["gather", "cast/gather", 2.2, false],
	["release", "cast/release", 0.08, false],
	["fizzle", "cast/fizzle", 0.24, false],
	["backfire", "cast/backfire", 0.1, false],
	["magic-missile-flight", "spell/magic missile", -0.12, true],
	["magic-missile-impact", "spell/magic missile", 0.02, true],
	["fireball-flight", "spell/fireball", -0.15, true],
	["fireball-impact", "spell/fireball", 0.1, true],
	["fireball-burn", "spell/fireball", 0.35, true],
	["lightning-bolt", "spell/lightning bolt", -0.04, true],
	["lightning-bolt-impact", "spell/lightning bolt", 0.06, true],
	["burning-hands", "spell/burning hands", -0.06, true],
	["burning-hands-impact", "spell/burning hands", 0.25, true],
	["shocking-grasp", "spell/shocking grasp", 0.03, true],
	["heal", "affect/heal", 0.75, false],
]

var fake: Array = [0.0]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not HeadlessWorld.require_drawing("tools/fx_capture.gd"):
		quit(1)
		return
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	var out: String = HeadlessWorld.argument("out", "res://build/fx")
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 800)
	var stage := Node3D.new()
	root.add_child(stage)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.13, 0.14, 0.16)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.42, 0.42, 0.46)
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_energy = 0.8
	sun.rotation_degrees = Vector3(-50.0, 35.0, 0.0)
	stage.add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20.0, 20.0)
	floor_mesh.mesh = plane
	floor_mesh.material_override = MaterialLibrary.standard(Color(0.33, 0.3, 0.26), 0.95)
	stage.add_child(floor_mesh)
	var caster := EntityView.new()
	stage.add_child(caster)
	caster.configure(Color(0.8, 0.8, 0.85), "Idwar", "Idwar")
	var target := EntityView.new()
	stage.add_child(target)
	target.configure(Color(0.7, 0.5, 0.4), "an outlaw", "an outlaw")
	target.position = Vector3(0.0, 0.0, -3.2)
	caster.saddle.face_foe(target.global_position, target)
	target.saddle.face_foe(caster.global_position, caster)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.fov = 50.0
	camera.position = Vector3(3.6, 1.7, -0.9)
	camera.look_at(Vector3(0.0, 1.1, -1.6))
	camera.current = true
	var fx := FxPlayer.new()
	stage.add_child(fx)
	fx.set_mode(HeadlessWorld.argument("mode", "full"))
	fx.clock = func() -> float: return float(fake[0])
	fx.set_process(false)
	for index: int in range(30):
		await process_frame
	var only: PackedStringArray = HeadlessWorld.list("only")
	var taken: int = 0
	for shot: Array in SHOTS:
		var label: String = shot[0]
		if not only.is_empty() and not label in only:
			continue
		fx.clear()
		fake[0] = 100.0
		var cue: String = shot[1]
		var at: float = shot[2]
		var landed: bool = shot[3]
		var facts: Dictionary = {"caster": caster, "target": target, "lands_at": 100.3}
		if cue == "affect/heal":
			facts = {"target": caster}
		caster.set_casting(cue == "cast/gather")
		if cue in ["cast/release", "spell/fireball", "spell/magic missile", "spell/lightning bolt", "spell/burning hands",
				"spell/shocking grasp"]:
			caster.actions.act("cast_release")
		fx.play(cue, facts)
		var moment: float = (100.3 if landed else 100.0) + at
		var began: int = Time.get_ticks_msec()
		while float(fake[0]) < moment:
			fake[0] = minf(moment, 100.0 + float(Time.get_ticks_msec() - began) / 1000.0)
			fx.advance(float(fake[0]))
			await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		image.save_png("%s/fx-%s.png" % [out, label])
		taken += 1
		print("FX shot %s" % label)
	print("FX done %d pictures, %s, %s" % [taken, RenderingServer.get_current_rendering_method(), out])
	quit(0)
