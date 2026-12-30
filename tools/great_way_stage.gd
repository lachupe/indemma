extends "res://tools/capture_console.gd"

const _Place = preload("res://tools/great_way_stage/place.gd")
const _Gate = preload("res://tools/great_way_stage/gate_place.gd")
const _First = preload("res://tools/great_way_stage/first_place.gd")
const PLACES: Array[String] = ["fork", "scary", "bridge", "gate", "first"]
const EYE_FOV := 75.0
const WIDE_FOV := 95.0


func serve(map_path: String, plan: Dictionary, out: String, fixed: bool, _booted: int, _script_path: String, _inbox: String, reload: bool) -> void:
	if reload:
		app.startup_watch.begin_load(map_path, str(plan["load"]))
		while app.loading:
			await process_frame
	console = CaptureConsole.new(app, self, out)
	console.watchdog_seconds = 180.0
	console.fixed_step = fixed
	await console.run("#hud hide")
	await console.run("#hour 12.5")
	await console.run("#weather clear")
	await console.run("#mobs off")
	var only := OS.get_environment("GREAT_WAY_PLACES")
	for name: String in PLACES:
		if only.is_empty() or name in only.split(","):
			await _place(name, out)
	print("Capture console: done, pictures in " + out + " from " + map_path)
	quit(0)


func _place(name: String, out: String) -> void:
	var data := _Place.read(name)
	var built: _Place.Built = null
	var seen_from := 0
	var carrier := Vector2.INF
	var by_day := false
	for entry: Variant in TypedRead.arr(data, "pictures"):
		var picture := TypedRead.dict_of(entry)
		var stand := TypedRead.arr(picture, "stand")
		var holds := Vector2(TypedRead.num_of(stand[0]), TypedRead.num_of(stand[1]))
		if built == null:
			await console.run("#goto %d" % TypedRead.int_of(data, "room"))
			seen_from = TypedRead.int_of(picture, "from")
			carrier = holds
			by_day = TypedRead.flag(picture, "day")
			built = _built(name, data, seen_from, carrier, by_day)
			built.root.position = app.actor.global_position - built.origin()
			root.add_child(built.root)
			app.window.visible = false
			print("%s: %d triangles" % [name, built.triangles()])
		elif name in ["gate", "first"] and (TypedRead.int_of(picture, "from") != seen_from or holds != carrier or TypedRead.flag(picture, "day") != by_day):
			carrier = holds
			by_day = TypedRead.flag(picture, "day")
			seen_from = TypedRead.int_of(picture, "from")
			var next := _built(name, data, seen_from, carrier, by_day)
			next.root.position = built.root.position
			built.root.free()
			built = next
			root.add_child(built.root)
		await _shot(built, picture, out.path_join("%s-%s.png" % [name, TypedRead.text(picture, "name")]))
	if built != null:
		built.root.queue_free()
		app.window.visible = true


func _built(name: String, data: Dictionary, seen_from: int, carrier: Vector2, by_day: bool) -> _Place.Built:
	match name:
		"gate":
			return _Gate.build(data, seen_from, carrier)
		"first":
			return _First.build(data, carrier, by_day)
	return _Place.build(data)


func _shot(built: _Place.Built, picture: Dictionary, path: String) -> void:
	var shift := built.root.position
	var stand := shift + built.point(TypedRead.arr(picture, "stand"))
	var look := shift + built.point(TypedRead.arr(picture, "look"))
	app.actor.global_position = stand
	var toward := look - stand
	app.actor.rotation.y = atan2(toward.x, toward.z)
	var kind := TypedRead.text(picture, "kind", "eye")
	var before := root.get_camera_3d()
	for label: Node in root.find_children("*", "Label3D", true, false):
		(label as Label3D).layers = 0
	var camera: Camera3D = null
	if kind == "game":
		await console.run("#cam high")
		app.camera_controller.put_view(CameraController.PRESETS[CameraController.HIGH_VIEW], true)
		app.rig.follow(app.actor, true)
		app.rig.align_yaw(atan2(-toward.x, -toward.z))
		app.rig.settle_keep()
	else:
		camera = Camera3D.new()
		camera.fov = WIDE_FOV if kind == "wide" else EYE_FOV
		camera.near = 0.05
		camera.far = 400.0
		root.add_child(camera)
		camera.position = shift + built.point(TypedRead.arr(picture, "eye"))
		camera.look_at(look, Vector3.UP)
		camera.make_current()
	var whole: Dictionary[MeshInstance3D, Material] = {}
	var lintel := built.root.get_node_or_null(^"lintel") as MeshInstance3D
	if lintel != null:
		lintel.visible = kind != "game" or _Gate.lintel_shown(built.data, app.rig.camera.global_position - shift, stand - shift)
	if TypedRead.text(built.data, "name") == "first":
		_First.show_sides(built, app.rig.camera.global_position - shift, kind != "game")
	var cut: _Place.Built = null
	if picture.has("stop"):
		cut = _Place.cutaway(built, _Place.stop_road(built.data, TypedRead.int_of(picture, "stop")), stand - shift, app.rig.camera.global_position - shift)
		cut.root.position = shift
		root.add_child(cut.root)
		built.root.visible = false
	elif kind == "game" and built.data.has("cut"):
		whole = _cut(built, stand.y + TypedRead.num(built.data, "cut", 0.0))
	for i: int in 24:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	if kind == "game":
		var rig := app.rig
		print("%s: feet %v, eye %v, bearing %.1f, pitch %.3f, size %.2f, fov %.1f, aside %.2f, land lift %.3f share %.3f" % [path.get_file(),
			app.actor.global_position - shift, rig.camera.get_camera_transform().origin - shift, rad_to_deg(-rig.yaw), rig.pitch, rig.camera.size,
			rig.camera.fov, rig.camera.h_offset, rig.keep_lift, rig.keep_share])
	if cut != null:
		cut.root.queue_free()
		built.root.visible = true
	if camera != null:
		before.make_current()
		camera.queue_free()
	for instance: MeshInstance3D in whole:
		instance.material_override = whole[instance]


func _cut(built: _Place.Built, height: float) -> Dictionary[MeshInstance3D, Material]:
	var whole: Dictionary[MeshInstance3D, Material] = {}
	for node: Node in built.root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		var material := instance.material_override
		if material == null:
			material = instance.mesh.surface_get_material(0)
		var shaded := material as ShaderMaterial
		if Palette.cuts(shaded):
			whole[instance] = instance.material_override
			instance.material_override = Palette.cut(shaded, height)
	return whole
