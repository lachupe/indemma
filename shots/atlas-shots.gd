extends "res://tools/capture_console.gd"

var folder: String
var failed: bool = false

func view(tag: String, size: float, angle: float, on: bool, expect: String) -> void:
	var dialog: GraphicsDialog = app.main_menu.graphics
	dialog.picked("atlas", dialog.values["atlas"].find(on))
	var rig: OrbitRig = app.rig
	rig.follow_enabled = false
	rig.pitch = angle
	rig.yaw = 0.0
	rig.camera.size = size
	rig.camera.h_offset = 0.0
	rig.camera.v_offset = 0.0
	rig.focus = app.actor.global_position + Vector3.UP
	rig.settle_keep()
	for i: int in range(112):
		await process_frame
	var amount: float = app.world_terrain.atlas_amount
	var valid: bool = is_zero_approx(amount) if expect == "zero" else is_equal_approx(amount, 1.0) if expect == "full" else amount > 0.0 and amount < 1.0
	var all_bound: bool = true
	for material: ShaderMaterial in app.world_terrain.materials:
		var sent: Variant = material.get_shader_parameter("atlas_amount")
		if not sent is float or not is_equal_approx(TypedRead.num({"sent": sent}, "sent", -1.0), amount):
			all_bound = false
	failed = failed or not valid or not all_bound
	print("ATLAS ", tag, " room=", app.window.current, " frame=", app.window.active_frame, " seen=", rig.seen_size(), " auto=", GraphicsSettings.live_atlas(), " amount=", amount, " expect=", expect, " verified=", valid and all_bound, " terrain=", app.world_terrain.absolute, " visible=", app.world_terrain.visible, " drawn=", app.world_terrain.materials.size(), " scale=", root.scaling_3d_scale)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(folder + "/" + tag + ".png")

func serve(_map_path: String, _plan: Dictionary, out: String, fixed: bool, booted: int, _script_path: String, _inbox: String, _reload: bool) -> void:
	folder = out
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = float(HeadlessWorld.argument("watchdog", "120"))
	console.fixed_step = false
	var build: String = HeadlessWorld.argument("build", "shots")
	for line: String in ["#hud hide", "#hour 13.5", "#weather clear", "#graphics atmosphere enhanced", "#view ref:117097:orbit:28:0.60:34"]:
		var reply: Dictionary = await console.run(line)
		if not reply.get("ok", false):
			print("ATLAS ALERT ", reply)
			failed = true
	for i: int in range(3):
		app.lighting.advance(30.0)
	app.lighting.snap(app.lighting.sky)
	app.main_menu.ensure_settings()
	app.main_menu.graphics.refresh()
	print("ATLAS ready ", Time.get_ticks_msec() - booted, " build=", build)
	if build == "main":
		await view("road-1000-auto-main", 1000.0, 1.08, true, "part")
	else:
		await view("road-600-off", 600.0, 1.00, false, "zero")
		await view("road-600-auto", 600.0, 1.00, true, "part")
		await view("road-1000-off", 1000.0, 1.08, false, "zero")
		await view("road-1000-auto", 1000.0, 1.08, true, "full")
		var reply: Dictionary = await console.run("#view spur:7058:orbit:28:0.60:34")
		if not reply.get("ok", false):
			print("ATLAS ALERT ", reply)
			failed = true
		await view("spur-1000-off", 1000.0, 0.63, false, "zero")
		await view("spur-1000-auto", 1000.0, 0.63, true, "full")
	for extra: String in ["ref", "spur"]:
		if FileAccess.file_exists(folder + "/" + extra + ".png"):
			DirAccess.remove_absolute(folder + "/" + extra + ".png")
	print("ATLAS complete failed=", failed)
	app.queue_free()
	for i: int in range(3):
		await process_frame
	quit(1 if failed else 0)
