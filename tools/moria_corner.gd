extends "res://tools/capture_console.gd"

const _Place = preload("res://tools/great_way_stage/place.gd")
const _Carving = preload("res://tools/great_way_stage/moria_carving.gd")
const _Corner = preload("res://tools/great_way_stage/corner_place.gd")
const _Stones = preload("res://tools/great_way_stage/moria_stones.gd")
const AWAY := Vector3(-9.0, 0.0, 0.0)
const EYE_FOV := 70.0


func serve(map_path: String, plan: Dictionary, out: String, fixed: bool, _booted: int, _script_path: String, _inbox: String, reload: bool) -> void:
	if reload:
		app.startup_watch.begin_load(map_path, str(plan["load"]))
		while app.loading:
			await process_frame
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = 180.0
	console.fixed_step = fixed
	for order: String in ["#hud hide", "#hour 12.5", "#weather clear", "#mobs off"]:
		await console.run(order)
	var data := _Place.read("corner")
	var statue := TypedRead.dict(data, "statue")
	var figure := _Carving.Figure.new(statue)
	var carving := _Corner.carved(TypedRead.text(statue, "model"))
	var stones: Dictionary[String, StandardMaterial3D] = {}
	var rough := TypedRead.dict(data, "roughness")
	for name: String in rough:
		stones[name] = _Stones.stone(OS.get_environment("MORIA_STONES"), name, TypedRead.num(rough, name))
	await console.run("#goto %d" % TypedRead.int_of(data, "room"))
	var home := app.actor.global_position
	app.window.visible = false
	var only := OS.get_environment("MORIA_PICTURES").split(",", false)
	for entry: Variant in TypedRead.arr(data, "pictures"):
		var picture := TypedRead.dict_of(entry)
		var label := "%s-%s" % [TypedRead.text(picture, "set"), TypedRead.text(picture, "name")]
		if not only.is_empty() and label not in only:
			continue
		var roles := TypedRead.dict(TypedRead.dict(data, "sets"), TypedRead.text(picture, "set"))
		var kind := TypedRead.text(picture, "kind")
		var work := _Corner.build(data, _Corner.looks(stones, roles, carving), figure, not _plain(picture), TypedRead.flag(picture, "slabs"), kind == "eye")
		if TypedRead.flag(picture, "in_game"):
			print("%s: %d pieces in the game's own shader" % [label, _Stones.in_game(work.root, stones, TypedRead.dict(data, "asked"))])
		work.root.position = home
		root.add_child(work.root)
		await _take(home, picture, kind, out.path_join(label + ".png"))
		print("%s: %d triangles" % [label, work.triangles])
		work.root.free()
	print("Capture console: done, pictures in " + out + " from " + map_path)
	quit(0)


func _take(home: Vector3, picture: Dictionary, kind: String, path: String) -> void:
	for label: Node in root.find_children("*", "Label3D", true, false):
		(label as Label3D).layers = 0
	app.actor.global_position = home
	app.actor.rotation.y = PI / 2.0
	await console.run("#cam high")
	app.camera_controller.put_view(CameraController.PRESETS[CameraController.HIGH_VIEW], true)
	app.rig.follow(app.actor, true)
	app.rig.align_yaw(-PI / 2.0)
	app.rig.settle_keep()
	for i: int in 24:
		await process_frame
	var before := root.get_camera_3d()
	var camera: Camera3D = null
	if kind != "game":
		camera = Camera3D.new()
		camera.fov = before.fov
		camera.near = before.near
		camera.far = before.far
		camera.h_offset = before.h_offset
		camera.v_offset = before.v_offset
		root.add_child(camera)
		camera.global_transform = before.global_transform
		if kind == "eye":
			camera.fov = EYE_FOV
			camera.near = 0.05
			camera.position = home + _spot(TypedRead.arr(picture, "eye"))
			camera.look_at(home + _spot(TypedRead.arr(picture, "look")), Vector3.UP)
		camera.make_current()
	var lamp := app.lighting.lantern
	var mask := lamp.light_cull_mask
	var sun: DirectionalLight3D = null
	if _plain(picture):
		lamp.light_cull_mask = 0
		sun = DirectionalLight3D.new()
		sun.light_color = Color.WHITE
		sun.light_energy = 1.0
		sun.shadow_enabled = true
		root.add_child(sun)
		sun.look_at_from_position(Vector3.ZERO, Vector3(0.4, -1.0, 0.25), Vector3.UP)
	elif kind == "away":
		app.actor.global_position = home + AWAY
	for i: int in 24:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	print("%s: lamp %v energy %.2f range %.1f, eye %v" % [path.get_file(), lamp.global_position - home, lamp.light_energy, lamp.omni_range,
		root.get_camera_3d().global_position - home])
	lamp.light_cull_mask = mask
	if sun != null:
		sun.free()
	if camera != null:
		before.make_current()
		camera.free()


func _plain(picture: Dictionary) -> bool:
	return TypedRead.text(picture, "kind") == "neutral" or TypedRead.flag(picture, "neutral")


func _spot(plan: Array) -> Vector3:
	return Vector3(TypedRead.num_of(plan[0]), TypedRead.num_of(plan[2]), -TypedRead.num_of(plan[1]))
