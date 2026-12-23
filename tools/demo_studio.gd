extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# The demo studio (TODO 7.14): the game's explorer with no map, no MMapper and no profile, on the studio's
# made-up map (DemoStage), with the Studio feature (DemoStudio). ./demo.sh starts it.
#
#   ./demo.sh [--stage=indoor|street|forest|cave|field|tunnel]
#
# Off-screen pictures of every stage, under xvfb (named as such; nothing opens on the screen):
#
#   tools/xvfb.sh -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#     --script tools/demo_studio.gd -- --capture=/tmp/demo [--hour=12.5]     (Forward+, the project's renderer)

const DemoStudioScript = preload("res://src/runtime/demo/demo_studio.gd")

var app: Node3D
var studio: DemoStudio

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	var capture: String = HeadlessWorld.argument("capture")
	if not capture.is_empty():
		root.size = Vector2i(1280, 800)
	app = HeadlessWorld.open_world(self, "demo_studio")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	# The Developer page's Demo studio… button is not offered inside the studio (src/runtime/features/demo_entry.gd).
	app.set_meta("demo_studio", true)
	root.add_child(app)
	current_scene = app
	studio = DemoStudioScript.new()
	studio.app = app
	app.add_feature(studio)
	await process_frame
	app.startup_watch.finish_load(BakedFixture.loaded(DemoStudioScript.load_result()))
	if app.catalogue == null:
		push_error("The studio's map did not load: " + str(app.contexts.ui.notice()))
		quit(1)
		return
	var first: String = HeadlessWorld.argument("stage", "indoor")
	if not studio.go_to(first):
		push_error("No stage called " + first)
		studio.go_to("indoor")
	if not capture.is_empty():
		await take_pictures(capture)

## One picture of every stage, from the game's camera, the HUD shown: what the user would see on opening it.
func take_pictures(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	app.world_clock.set_preview(float(HeadlessWorld.argument("hour", "12.5")), 0)
	app.weather.set_preview("clear", "none", "none")
	for id: String in DemoStage.kind_ids():
		studio.go_to(id)
		for frame: int in range(90):
			if app.window.drawn_whole() and frame > 20:
				break
			await process_frame
		for step: int in range(3):
			app.lighting.advance(30.0)
		for frame: int in range(10):
			await process_frame
		await RenderingServer.frame_post_draw
		var path: String = folder.path_join("demo-studio-%s.png" % id)
		root.get_texture().get_image().save_png(path)
		print("Demo studio: off-screen capture ", path)
	await crowd_picture(folder)
	quit(0)

## The panel open on the road, a handful of smobs in their proposed looks, two of them fighting and one casting.
func crowd_picture(folder: String) -> void:
	studio.go_to("field")
	var ids: Array[int] = []
	for name: String in ["Broghha", "The wight-lord", "The Spirit Knight", "Nagash the Dark", "Mormaeg", "The Dead Knight"]:
		ids.append(studio.spawn([name, name, ""], false, "west"))
	for frame: int in range(60):
		await process_frame
	# Weapons as Room.Chars says them: the first crushing one for Broghha, the first slashing one for the wight-lord.
	for pair: Array in [[ids[0], "crush"], [ids[1], "slash"]]:
		for weapon: String in DemoActions.weapon_names():
			if DemoActions.WeaponKindsScript.class_of_kind(DemoActions.WeaponKindsScript.kind_of(weapon)) == str(pair[1]):
				studio.send(DemoActions.wield(int(pair[0]), weapon))
				break
	for frame: int in range(10):
		await process_frame
	studio.act_on("engage", ids[0], ids[1])
	studio.act_on("cast_started", ids[3])
	studio.act_on("cast_step", ids[3])
	for frame: int in range(20):
		await process_frame
	studio.act_on("hit", ids[0], ids[1])
	for frame: int in range(8):
		await process_frame
	studio.panel.figures.select(0)
	studio.panel.refresh_readout()
	for frame: int in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = folder.path_join("demo-studio-crowd.png")
	root.get_texture().get_image().save_png(path)
	print("Demo studio: off-screen capture ", path)
