extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# Pictures of the logo screen (ADR 0209, FEAT.441) for a look: the launcher's window as a player sees it once a release
# is installed (READY: Play, "Update automatically", the reset in the corner; nothing fetched, no network), and the
# logo screen alone at 1920x1080 (what the boot splash, tools/make_boot_splash.py, draws). Needs a display: off screen,
#
#   tools/headless_gpu_run.sh --out=<storage>/logo-screen --method=gl_compatibility --gpu=auto -- \
#       --script res://tools/logo_screen_picture.gd -- --out=<storage>/logo-screen

const LAUNCHER_WINDOW: String = "res://src/runtime/launcher/launcher.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if not HeadlessWorld.require_drawing("logo_screen_picture"):
		quit(2)
		return
	var out: String = HeadlessWorld.argument("out")
	if out.is_empty():
		printerr("logo_screen_picture: --out=FOLDER")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = LauncherWindow.WINDOW_SIZE
	var scene: PackedScene = load(LAUNCHER_WINDOW)
	var shown: LauncherWindow = scene.instantiate()
	shown.auto_start = false
	shown.run = LauncherRun.new(OS.get_user_data_dir().path_join("logo-picture-install"), "linux.x86_64", false)
	root.add_child(shown)
	shown.run.release = "v0.0.2"
	shown.run.step = LauncherRun.Step.READY
	shown.show_step()
	await _save(out.path_join("launcher-window.png"))
	shown.queue_free()
	root.size = Vector2i(1920, 1080)
	var logo := LogoScreen.new()
	root.add_child(logo)
	await _save(out.path_join("logo-screen-1920.png"))
	quit(0)


func _save(path: String) -> void:
	for i: int in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var err: Error = root.get_texture().get_image().save_png(path)
	print("logo_screen_picture: %s (%s)" % [path, error_string(err)])
