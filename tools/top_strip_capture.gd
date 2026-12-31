extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const SIZES: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 720)]
const NIGHT: StringName = &"night"
const SHOTS: Array[StringName] = [&"day", NIGHT]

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
	hud.minimap.visible = true
	var stats: FrameStats = null
	for child: Node in hud.top_strip.status.get_children():
		if child is FrameStats:
			stats = child as FrameStats
	var clock: WorldClock = app.world_clock
	var ping: PingField = hud.ping_field
	hud.link.quality.set_process(false)
	for sample: float in [41.0, 44.0, 52.0]:
		hud.link.quality.take(sample)
	for size: Vector2i in SIZES:
		for shot: StringName in SHOTS:
			var night: bool = shot == NIGHT
			if night:
				clock.set_moon_preview(0.3, true)
			else:
				clock.set_preview(13.0, 0.8)
			root.size = size
			for frame: int in range(12):
				await process_frame
			hud.layout(Vector2(size))
			for frame: int in range(8):
				await process_frame
			var explained: bool = night and size == SIZES[0]
			if explained:
				ping.card_layer.toggle()
			var figures: bool = not night
			if figures:
				var delays: DelayMeter = DelayMeter.of_frame()
				var now: int = Time.get_ticks_usec()
				for sample: int in range(1, 61):
					delays.add(DelayMeter.SEND, 400 * sample, now)
					delays.add(DelayMeter.TEXT, 25000 + 550 * sample, now)
				stats.delay_field.show_delays(delays, now)
				stats.explain()
				stats.card_layer.toggle()
			for frame: int in range(4):
				await process_frame
			var path: String = "%s/top-strip-%dx%d-%s.png" % [out, size.x, size.y, shot]
			root.get_texture().get_image().save_png(path)
			print("top strip capture: ", path)
			if explained:
				ping.card_layer.toggle()
			if figures:
				stats.card_layer.toggle()
	quit(0)
