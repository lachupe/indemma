extends "res://tools/capture_console.gd"

const _Place = preload("res://tools/crossroads_stage/place.gd")
const SETTLE_FRAMES := 150
const SHOT_FRAMES := 24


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
	var data := _Place.read()
	await console.run("#goto %d" % TypedRead.int_of(data, "room"))
	var stage := Node3D.new()
	stage.position = app.actor.global_position
	root.add_child(stage)
	var built := _Place.build(data)
	stage.add_child(built.root)
	app.window.visible = false
	for label: Node in app.actor.find_children("*", "Label3D", true, false):
		(label as Label3D).layers = 0
	var figures := _Place.crowd(stage, data)
	for i: int in SETTLE_FRAMES:
		await process_frame
	print("crossroads: %d triangles, %d figures, observer scale %v" % [built.triangles(), figures.size(), app.actor.scale])
	for entry: Variant in TypedRead.arr(data, "views"):
		await _view(stage, TypedRead.dict_of(entry), data, figures, out)
	print("Capture console: done, pictures in " + out + " from " + map_path)
	quit(0)


func _view(stage: Node3D, view: Dictionary, data: Dictionary, figures: Array[EntityView], out: String) -> void:
	var stand := _Place.spot(TypedRead.arr(view, "stand"))
	var look := _Place.spot(TypedRead.arr(view, "look"))
	var walls := _Place.walls(stand, _Place.eye_of(stand, look), data)
	stage.add_child(walls.root)
	app.actor.global_position = stage.position + stand
	var toward := look - stand
	app.actor.rotation.y = atan2(toward.x, toward.z)
	await console.run("#cam high")
	app.camera_controller.put_view(CameraController.PRESETS[CameraController.HIGH_VIEW], true)
	app.rig.follow(app.actor, true)
	app.rig.align_yaw(atan2(-toward.x, -toward.z))
	app.rig.settle_keep()
	for population: Variant in TypedRead.arr(data, "populations"):
		var players := int(TypedRead.num_of(population))
		for i: int in figures.size():
			figures[i].visible = i < players - 1
		for i: int in SHOT_FRAMES:
			await process_frame
		await RenderingServer.frame_post_draw
		var file := "%s-%d.png" % [TypedRead.text(view, "name"), players]
		if root.get_texture().get_image().save_png(out.path_join(file)) != OK:
			push_error("could not save " + file)
		_tell(stage, file, figures.slice(0, players - 1))
	walls.root.queue_free()


func _tell(stage: Node3D, file: String, present: Array[EntityView]) -> void:
	var rig := app.rig
	var framed := 0
	var resting := 0
	var resting_framed := 0
	var names := 0
	var bare := PackedStringArray()
	var poses: Dictionary[String, int] = {}
	for figure: EntityView in present:
		var inside := rig.camera.is_position_in_frustum(figure.global_position + Vector3.UP * figure.figure_height() * 0.5)
		var down := figure.target() in EntityView.FLOOR_POSES
		framed += int(inside)
		resting += int(down)
		resting_framed += int(down and inside)
		names += int(inside and figure.plate.drawn > 0.5)
		poses[figure.shown] = poses.get(figure.shown, 0) + 1
		if not figure.has_body():
			bare.append(figure.plate.title)
	print("%s: %d players with the observer, %d of %d others in frame, %d resting (%d in frame), %d names drawn, poses %s, without a body %s" % [
		file, present.size() + 1, framed, present.size(), resting, resting_framed, names, poses, bare])
	print("%s: feet %v, eye %v, bearing %.1f, pitch %.3f, size %.2f, fov %.1f, aside %.2f, land lift %.3f share %.3f" % [file,
		app.actor.global_position - stage.position, rig.camera.global_position - stage.position, rad_to_deg(-rig.yaw), rig.pitch,
		rig.camera.size, rig.camera.fov, rig.camera.h_offset, rig.keep_lift, rig.keep_share])
