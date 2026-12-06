extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const SLIDES_TAKEN: int = 3


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not HeadlessWorld.require_drawing("guide_pictures"):
		quit(2)
		return
	var out: String = HeadlessWorld.argument("out")
	if out.is_empty():
		printerr("guide_pictures: --out=FOLDER [--pages=ID,ID] [--slides]")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	for i: int in range(5):
		await process_frame
	app.start_controller.setup()
	app.start_controller.phase = "choose"
	app.start_controller.set_in_game(false)
	var guide: Guide = app.guide
	guide.opens_by_itself = true
	guide.save = func() -> void: pass
	guide.beside = app.start_controller.screen
	guide.at_start(app.hud.gate.veil)
	var wanted: PackedStringArray = guide.order
	if not HeadlessWorld.argument("pages").is_empty():
		wanted = HeadlessWorld.argument("pages").split(",", false)
	for id: String in wanted:
		var at: int = guide.order.find(id)
		if at < 0:
			printerr("guide_pictures: no page %s in the walk" % id)
			continue
		guide.at = at
		guide.show_at_page()
		await _save(out.path_join("%02d-%s.png" % [at + 1, id]))
	if "--slides" in OS.get_cmdline_user_args():
		guide.finish_walk()
		app.start_controller.screen.open()
		for taken: int in range(SLIDES_TAKEN):
			guide.at = taken
			guide.show_at_page()
			await _save(out.path_join("slides-%d-%s.png" % [taken + 1, guide.current()]))
	quit(0)


func _save(path: String) -> void:
	for i: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var err: Error = root.get_texture().get_image().save_png(path)
	print("guide_pictures: %s (%s)" % [path, error_string(err)])
