# ticket: FEAT.712
extends "res://tools/capture_console.gd"

const TRIALS: Dictionary[String, Array] = {"now": [1.0, 0.80, 1.0, 1.0], "half": [1.6, 0.90, 1.0, 1.0],
	"full": [2.5, 1.0, 1.0, 1.0], "exposed": [1.0, 0.80, 1.5, 1.0], "nowclear": [1.0, 0.80, 1.0, 0.0], "halfclear": [1.6, 0.90, 1.0, 0.0]}

func serve(_map_path: String, _plan: Dictionary, out: String, fixed: bool, booted: int, script_path: String, _inbox: String,
		_reload: bool) -> void:
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = float(HeadlessWorld.argument("watchdog", "120"))
	console.fixed_step = fixed
	print("LIGHT method=%s boot_ms=%d settings=%s" % [RenderingServer.get_current_rendering_method(),
		Time.get_ticks_msec() - booted, JSON.stringify(GraphicsSettings.live_lighting())])
	await console.run("#hud hide")
	for line: String in FileAccess.get_file_as_string(script_path).split("\n", false):
		if not line.begins_with("#view "):
			if CaptureConsole.is_command(line):
				await console.run(line)
			continue
		lay("now")
		var reply: Dictionary = await console.run(line)
		if not bool(reply["ok"]):
			print("LIGHT view %s SKIPPED: %s" % [line, reply["error"]])
			continue
		for trial: String in TRIALS:
			lay(trial)
			await console.run("#shot %s-%s" % [line.trim_prefix("#view ").get_slice(":", 0), trial])
	print("Capture console: done, pictures in %s" % ProjectSettings.globalize_path(out))
	quit(0)

func lay(trial: String) -> void:
	var values: Array = TRIALS[trial]
	app.lighting.day_sun = values[0]
	app.lighting.day_fill = values[1]
	app.lighting.haze_share = values[3]
	app.lighting.environment.tonemap_exposure = GraphicsSettings.ENHANCED_TONEMAP_EXPOSURE * float(values[2])
	app.lighting.snap(app.lighting.sky)
