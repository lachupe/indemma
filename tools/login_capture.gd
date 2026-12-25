extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

# Pictures of MUME's login as a window (LoginDialog, docs/current/hud-and-input.md, "Start screen, login and characters"): the name asked for with a dummy name
# typed, the pass phrase asked for with dummy dots in the masked field, MUME's refusal over the empty field, and the
# console with its way back once "Use the terminal" put the window away.
# No map and no MUME: the world scene with a link that only pretends to be attached, fed MMapper.Session.State by
# hand. Each is saved whole and as a crop of the window, enlarged twice. Run inside a virtual display, so nothing
# opens on the desktop:
#
#   tools/xvfb.sh -s "-screen 0 1920x1080x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/login_capture.gd -- --out=/tmp/login [--size=1920x1080] [--limit=120]
#
# --size is the window's; give one that fits the virtual screen (xvfb-run's own default screen is 1280x1024).
#
# Nothing is written to the player's settings, nothing is sent anywhere, and the run quits by itself.

var app: Node3D
var out: String = "user://login_capture"

func _initialize() -> void: call_deferred("run")

func state(kind: String, serial: int, echo: bool, refused: String = "") -> void:
	var login: Dictionary = {"kind": kind, "serial": serial,
		"text": "By what name do you wish to be known?" if kind == "name" else "Account pass phrase:"}
	if not refused.is_empty():
		login["refused"] = {"reason": "wrong-password", "text": refused}
	app.link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "menu", "echo": echo, "login": login}]])

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "120"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("Login capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	var size: PackedStringArray = HeadlessWorld.argument("size", "1920x1080").split("x")
	root.size = Vector2i(int(size[0]), int(size[1])) if size.size() == 2 else Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "login_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = OfflineLink.new()
	root.add_child(app)
	current_scene = app
	for i: int in range(30): await process_frame
	app.start_controller.phase = "in"
	app.start_controller.set_in_game(false)
	var dialog: LoginDialog = app.login_dialog
	state("name", 1, true)
	dialog.name_field.text = "dummyaccount"
	dialog.name_field.caret_column = dialog.name_field.text.length()
	await take("login-name", dialog)
	state("password", 2, false)
	dialog.password_field.text = "0000000000"
	dialog.password_field.caret_column = dialog.password_field.text.length()
	await take("login-password", dialog)
	dialog.password_field.text = ""
	state("password", 3, false, "Wrong password.")
	await take("login-refused", dialog)
	dialog.terminal_button.pressed.emit()
	await take("login-terminal", app.hud.console)
	quit(0)

func take(name: String, window: Control) -> void:
	for i: int in range(6): await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(name + ".png"))
	var scale: Vector2 = root.get_final_transform().get_scale()
	var box := Rect2i(Vector2i(window.get_global_rect().position * scale), Vector2i(window.get_global_rect().size * scale))
	box = box.grow(8).intersection(Rect2i(Vector2i.ZERO, image.get_size()))
	var crop: Image = image.get_region(box)
	crop.resize(box.size.x * 2, box.size.y * 2, Image.INTERPOLATE_NEAREST)
	crop.save_png(out.path_join(name + "-crop.png"))
	print("Login capture: %s (%s)" % [out.path_join(name + ".png"), window.get_global_rect()])
