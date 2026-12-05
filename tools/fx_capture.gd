extends SceneTree

# Close pictures of the spell and fight effects (FxPlayer, FEAT.520) for a first look: two figures facing each other on
# a plain floor under an evening light, each effect frozen at a telling moment on the fx layer's own clock (the bodies
# and the dots run on the real one). No map. Off screen only, through tools/headless_gpu_run.sh:
#
#   tools/godot_slot.sh tools/headless_gpu_run.sh --gpu=auto --out=DIR --method=mobile --timeout=600 \
#       -- --script res://tools/fx_capture.gd -- --out=DIR [--only=fireball,heal] [--mode=full|reduced]
#
# Files: DIR/fx-<shot>.png, one a shot of SHOTS.

## Each shot: its name, the cue, the moment on the fx clock after the start (or after the blow lands where `landed`),
## and how long the real clock runs on before the picture (for the dots).
const SHOTS: Array = [
	["gather", "cast/gather", 2.2, false, 0.05],
	["release", "cast/release", 0.08, false, 0.08],
	["fizzle", "cast/fizzle", 0.24, false, 0.25],
	["backfire", "cast/backfire", 0.1, false, 0.1],
	["magic-missile-flight", "spell/magic missile", -0.15, true, 0.02],
	["magic-missile-impact", "spell/magic missile", 0.06, true, 0.1],
	["fireball-flight", "spell/fireball", -0.15, true, 0.02],
	["fireball-impact", "spell/fireball", 0.06, true, 0.1],
	["lightning-bolt", "spell/lightning bolt", -0.04, true, 0.02],
	["burning-hands", "spell/burning hands", -0.05, true, 0.14],
	["shocking-grasp", "spell/shocking grasp", 0.04, true, 0.06],
	["heal", "affect/heal", 0.75, false, 0.35],
]

var fake: Array = [0.0]

func _initialize() -> void:
	call_deferred("run")

func argument(name: String, fallback: String) -> String:
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("--%s=" % name):
			return word.substr(name.length() + 3)
	return fallback

func run() -> void:
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	var out: String = argument("out", "res://build/fx")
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
	var ground := StandardMaterial3D.new()
	ground.albedo_color = Color(0.33, 0.3, 0.26)
	ground.roughness = 0.95
	floor_mesh.material_override = ground
	stage.add_child(floor_mesh)
	var caster := EntityView.new()
	stage.add_child(caster)
	caster.configure(Color(0.8, 0.8, 0.85), "Idwar")
	var target := EntityView.new()
	stage.add_child(target)
	target.configure(Color(0.7, 0.5, 0.4), "an orc")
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
	fx.set_mode(argument("mode", "full"))
	fx.clock = func() -> float: return float(fake[0])
	fx.set_process(false)
	for index: int in range(30):
		await process_frame
	var only: PackedStringArray = argument("only", "").split(",", false)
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
		# The fx clock steps there over a few frames, so that the bursts on the way are thrown.
		for step: int in range(6):
			fake[0] = lerpf(100.0, moment, (step + 1) / 6.0)
			fx.advance(float(fake[0]))
			await process_frame
		var until: int = Time.get_ticks_msec() + int(float(shot[4]) * 1000.0)
		while Time.get_ticks_msec() < until:
			fx.advance(float(fake[0]))
			await process_frame
		await RenderingServer.frame_post_draw
		var image: Image = root.get_texture().get_image()
		image.save_png("%s/fx-%s.png" % [out, label])
		taken += 1
		print("FX shot %s" % label)
	print("FX done %d pictures, %s, %s" % [taken, RenderingServer.get_current_rendering_method(), out])
	quit(0)
