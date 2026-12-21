# ticket: FEAT.706
extends "res://tools/capture_console.gd"

const TRIALS: Array[String] = ["fxaa", "smaa", "msaa2"]
const SWEEP_FRAMES: int = 10
const SWEEP_STEP_PX: float = 0.3
const ORBIT_STEPS: float = 4.0
const SWEEP_CROP := Vector2i(640, 400)

func serve(_map_path: String, _plan: Dictionary, out: String, fixed: bool, booted: int, script_path: String, _inbox: String,
		_reload: bool) -> void:
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = float(HeadlessWorld.argument("watchdog", "120"))
	console.fixed_step = fixed
	print("EDGES method=%s adapter=%s boot_ms=%d size=%s settings=%s" % [RenderingServer.get_current_rendering_method(),
		RenderingServer.get_video_adapter_name().replace(" ", "_"), Time.get_ticks_msec() - booted, str(root.size),
		JSON.stringify(GraphicsSettings.live_lighting())])
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	await console.run("#hud hide")
	var choices: PackedStringArray = HeadlessWorld.list("choices", PackedStringArray(TRIALS))
	for line: String in FileAccess.get_file_as_string(script_path).split("\n", false):
		if line.begins_with("## "):
			continue
		if not line.begins_with("#view "):
			await console.run(line)
			continue
		var name: String = line.trim_prefix("#view ").get_slice(":", 0)
		lay("off")
		RenderScale.choose(root, 1.0)
		var reply: Dictionary = await console.run(line)
		if not bool(reply["ok"]):
			print("EDGES view=%s SKIPPED: %s" % [name, reply["error"]])
			continue
		for scale: String in HeadlessWorld.list("scales", ["1.0", "0.75"]):
			RenderScale.choose(root, float(scale))
			var before: float = await timed("off")
			await console.run("#shot %s-%s-off" % [name, scale.replace(".", "")])
			await sweep(out, "%s-%s-off" % [name, scale.replace(".", "")])
			for choice: String in choices:
				var compiled: int = pipelines()
				var own: float = await timed(choice)
				compiled = pipelines() - compiled
				var label: String = "%s-%s-%s" % [name, scale.replace(".", ""), choice]
				await console.run("#shot %s" % label)
				await sweep(out, label)
				var after: float = await timed("off")
				print("EDGES view=%s scale=%s choice=%s gpu=%.3f base=%.3f/%.3f extra=%.3f compiles=%d" % [name, scale, choice, own, before,
					after, own - (before + after) / 2.0, compiled])
				before = after
	print("Capture console: done, pictures in %s" % ProjectSettings.globalize_path(out))
	quit(0)

func lay(choice: String) -> void:
	root.msaa_3d = Viewport.MSAA_2X if choice.begins_with("msaa2") else Viewport.MSAA_DISABLED
	AntiAliasing.lay(root, choice.trim_prefix("msaa2_") if choice != "msaa2" and choice != "bands" else "off")
	root.use_debanding = choice != "off"

func timed(choice: String) -> float:
	lay(choice)
	var rs := RenderingServer
	var still: int = 0
	var last: int = -1
	while still < 20:
		await process_frame
		var now: int = pipelines()
		still = still + 1 if now == last else 0
		last = now
	var taken: Array[float] = []
	while taken.size() < 120:
		await process_frame
		taken.append(rs.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
	taken.sort()
	return taken[60]

func pipelines() -> int:
	var total: int = 0
	for source: int in [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH,
			Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW,
			Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]:
		total += int(Performance.get_monitor(source))
	return total

func sweep(out: String, label: String) -> void:
	var own: float = app.fps.yaw if app.first_person else app.rig.yaw
	var step: float = SWEEP_STEP_PX * deg_to_rad(root.get_camera_3d().fov) / root.size.y \
		* (1.0 if app.first_person else ORBIT_STEPS)
	for frame: int in SWEEP_FRAMES:
		turn(own + step * frame)
		for wait: int in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var picture: Image = root.get_texture().get_image()
		picture = picture.get_region(Rect2i((picture.get_size() - SWEEP_CROP) / 2, SWEEP_CROP))
		picture.convert(Image.FORMAT_L8)
		DirAccess.make_dir_recursive_absolute("%s/sweep" % out)
		picture.save_png("%s/sweep/%s-%02d.png" % [out, label, frame])
	turn(own)

func turn(yaw: float) -> void:
	if app.first_person:
		app.fps.yaw = yaw
		app.fps.orient()
	else:
		app.rig.yaw = yaw
		app.rig.update_camera()
