extends SceneTree

const Screen = preload("res://src/runtime/hud/profile_screen.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")

const SETTLE_FRAMES: int = 40
const QUIET_FRAMES: int = 10

var out_path: String = ""
var msaa: int = -1
var prewarm: bool = false
var limit: int = 0
var lines: Array[String] = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_path = arg.trim_prefix("--out=")
		elif arg.begins_with("--msaa="):
			msaa = arg.trim_prefix("--msaa=").to_int()
		elif arg == "--prewarm":
			prewarm = true
		elif arg.begins_with("--limit="):
			limit = arg.trim_prefix("--limit=").to_int()
	call_deferred("run")


func run() -> void:
	root.size = Vector2i(1100, 800)
	var races := Races.new()
	var store := Store.new("user://figure-preview-probe", false)
	var screen := Screen.new()
	screen.bind(store, races)
	root.add_child(screen)
	screen.show_picker()
	screen.visible = true
	if msaa >= 0:
		screen.preview_viewport.msaa_3d = msaa as Viewport.MSAA
	var warm_view := SubViewport.new()
	warm_view.size = Vector2i(128, 128)
	warm_view.own_world_3d = true
	warm_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var warm_camera := Camera3D.new()
	warm_camera.position = Vector3(0.0, 1.0, 4.0)
	warm_view.add_child(warm_camera)
	root.add_child(warm_view)
	var warm := ShaderWarmup.new()
	warm.read_kinds()
	var bodies: Array[String] = []
	for entry: Dictionary in races.races:
		for body: String in races.bodies(str(entry.get("id", ""))):
			if not bodies.has(body):
				bodies.append(body)
	if limit > 0:
		bodies = bodies.slice(0, limit)
	say("figure_preview_probe: %d bodies, renderer %s, preview msaa %d, prewarm %s, held kinds %d" % [bodies.size(),
		RenderingServer.get_current_rendering_method(), screen.preview_viewport.msaa_3d, prewarm, warm.known.size()])
	await settle()
	var total_pipelines: int = 0
	var worst_ms: float = 0.0
	var outside: Dictionary[String, bool] = {}
	for body: String in bodies:
		if prewarm:
			var twin := EntityView.new()
			twin.high_quality_preview = true
			warm_view.add_child(twin)
			twin.configure_creature({"model": body, "height": 1.8, "tint": Color(0.5, 0.5, 0.5)}, "")
			await settle()
			twin.queue_free()
			await settle()
		var before: int = ShaderWarmup.pipelines_all()
		screen.bodies = PackedStringArray([body])
		screen.body_index = 0
		var started: int = Time.get_ticks_usec()
		screen.update_preview()
		var longest: float = (Time.get_ticks_usec() - started) / 1000.0
		var last: int = Time.get_ticks_usec()
		for frame: int in range(SETTLE_FRAMES):
			await process_frame
			var now: int = Time.get_ticks_usec()
			longest = maxf(longest, (now - last) / 1000.0)
			last = now
		var compiled: int = ShaderWarmup.pipelines_all() - before
		var missing: Array[String] = []
		if screen.preview_body != null:
			for piece: Node in screen.preview_body.find_children("*", "GeometryInstance3D", true, false):
				for kind: Dictionary in warm.kinds_of(piece as GeometryInstance3D):
					var id: String = ShaderWarmup.kind_id(kind)
					if not warm.known.has(id) and not missing.has(id):
						missing.append(id)
						outside[id] = true
		total_pipelines += compiled
		worst_ms = maxf(worst_ms, longest)
		say("BODY %s pipelines %d longest_ms %.1f kinds_outside_held %d" % [body.get_file(), compiled, longest, missing.size()])
	say("TOTAL bodies %d pipelines %d worst_ms %.1f distinct_kinds_outside_held %d" % [bodies.size(), total_pipelines, worst_ms, outside.size()])
	for id: String in outside:
		say("OUTSIDE %s" % id)
	warm.free()
	if not out_path.is_empty():
		var file := FileAccess.open(out_path, FileAccess.WRITE)
		if file != null:
			file.store_string("\n".join(lines) + "\n")
	quit(0)


func settle() -> void:
	var quiet: int = 0
	var seen: int = ShaderWarmup.pipelines_all()
	for frame: int in range(600):
		await process_frame
		var now: int = ShaderWarmup.pipelines_all()
		quiet = quiet + 1 if now == seen else 0
		seen = now
		if quiet >= QUIET_FRAMES:
			return


func say(line: String) -> void:
	print(line)
	lines.append(line)
