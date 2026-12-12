extends SceneTree

const Screen = preload("res://src/runtime/hud/profile_screen.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")
const Avatars = preload("res://src/runtime/profile/avatar_catalogue.gd")
const World = preload("res://tools/lib/headless_world.gd")

const SETTLE_FRAMES: int = 40
const QUIET_FRAMES: int = 10

var out_path: String = ""
var msaa: int = -1
var prewarm: bool = false
var limit: int = 0
var lines: Array[String] = []


func _initialize() -> void:
	out_path = World.argument("out")
	msaa = World.argument("msaa", "-1").to_int()
	prewarm = World.flag("prewarm")
	limit = World.argument("limit", "0").to_int()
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
	if warm.record_all:
		root.add_child(warm)
	var avatars := Avatars.new()
	var shown: Array[Dictionary] = []
	for item: Dictionary in avatars.entries:
		if not str(item.get("body", "")).is_empty() and not shown.any(func(seen: Dictionary) -> bool: return seen["body"] == item["body"]):
			shown.append(item)
	var bodies: Array[String] = []
	for item: Dictionary in shown:
		bodies.append(str(item["body"]))
	if limit > 0:
		bodies = bodies.slice(0, limit)
	say("figure_preview_probe: %d bodies, renderer %s, preview msaa %d, prewarm %s, held kinds %d" % [bodies.size(),
		RenderingServer.get_current_rendering_method(), screen.preview_viewport.msaa_3d, prewarm, warm.known.size()])
	await settle()
	var total_pipelines: int = 0
	var worst_ms: float = 0.0
	var worst_call_ms: float = 0.0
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
		var item: Dictionary = shown[bodies.find(body)]
		screen.avatar_picker.configure({"race": str(item.get("race", "")), "sex": str(item.get("sex", ""))}, str(item["id"]))
		var started: int = Time.get_ticks_usec()
		screen.update_preview()
		var call_ms: float = (Time.get_ticks_usec() - started) / 1000.0
		var longest: float = 0.0
		var last: int = Time.get_ticks_usec()
		var frames: int = 0
		var waited: int = 0
		while frames < SETTLE_FRAMES:
			await process_frame
			var now: int = Time.get_ticks_usec()
			longest = maxf(longest, (now - last) / 1000.0)
			last = now
			if screen.preview_viewport.waiting():
				waited += 1
			else:
				frames += 1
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
		worst_call_ms = maxf(worst_call_ms, call_ms)
		say("BODY %s pipelines %d call_ms %.1f longest_frame_ms %.1f kinds_outside_held %d waited_frames %d" % [body.get_file(), compiled,
			call_ms, longest, missing.size(), waited])
	say("TOTAL bodies %d pipelines %d worst_call_ms %.1f worst_frame_ms %.1f distinct_kinds_outside_held %d" % [bodies.size(),
		total_pipelines, worst_call_ms, worst_ms, outside.size()])
	for id: String in outside:
		say("OUTSIDE %s" % id)
	if warm.record_all:
		await settle()
		warm.save_record()
		say("RECORD %s kinds %d" % [ProjectSettings.globalize_path(warm.record_path), warm.recorded.size()])
		warm.queue_free()
	else:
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
