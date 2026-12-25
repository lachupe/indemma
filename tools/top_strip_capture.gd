extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const SIZES: Array[Vector2i] = [Vector2i(1600, 900), Vector2i(1280, 720)]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var out: String = HeadlessWorld.argument("out", "user://top_strip_capture")
	DirAccess.make_dir_recursive_absolute(out)
	create_timer(300.0).timeout.connect(func() -> void: quit(2))
	var app: MapExplorer = HeadlessWorld.open_world(self, "top_strip_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	for frame: int in range(10):
		await process_frame
	var hud: Hud = app.hud
	var world: OfflineWorld = OfflineWorld.of(hud)
	world.set_on(true)
	hud.menu.registry.set_developer(true)
	hud.info.art_thumb.visible = true
	hud.link.show_state("connected", "connected", "driving")
	for child: Node in hud.top_strip.status.get_children():
		if child is FrameStats or child is CollectorPill:
			(child as Control).visible = true
	for size: Vector2i in SIZES:
		root.size = size
		for frame: int in range(12):
			await process_frame
		hud.layout(Vector2(size))
		for frame: int in range(8):
			await process_frame
		var path: String = "%s/top-strip-%dx%d.png" % [out, size.x, size.y]
		root.get_texture().get_image().save_png(path)
		print("top strip capture: ", path)
	quit(0)
