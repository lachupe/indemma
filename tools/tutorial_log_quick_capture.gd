extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

var app: Node3D
var out: String = "user://tutorial_log_quick_capture"

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not HeadlessWorld.require_drawing("tutorial_log_quick_capture"):
		quit(1)
		return
	var limit: float = float(HeadlessWorld.argument("limit", "120"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("Tutorial log quick capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1280, 720)
	app = HeadlessWorld.open_world(self, "tutorial_log_quick_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = OfflineLink.new()
	root.add_child(app)
	current_scene = app
	for i: int in range(30):
		await process_frame
	var link: OfflineLink = app.link
	var esc: String = char(27)
	link.feed([
		[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true, "log": 1}],
		[Protocol.CHAR_VITALS, {"hp": 100, "maxhp": 100, "mana": 50, "maxmana": 50, "mp": 60, "maxmp": 60}],
	])
	for i: int in range(10):
		await process_frame
	app.hud.console.set_expanded(false)
	app.hud.console.use_log(true)
	app.profile = {"race": "dwarf", "subrace": "longbeard", "name": "Grombald"}
	var hint_header: String = "# Hint:"
	var open_line: String = "#   Type %s[33mopen exit%s[0m to open the door to the outside." % [esc, esc]
	var pray_line: String = "#   Type %s[33mpray%s[0m at any time to skip the tutorial." % [esc, esc]
	link.feed([
		[Protocol.MMAPPER_LOG_LINE, {"plain": hint_header, "text": hint_header, "route": "log", "tags": []}],
		[Protocol.MMAPPER_LOG_LINE, {"plain": "#   Type open exit to open the door to the outside.", "text": open_line, "route": "log", "tags": []}],
		[Protocol.MMAPPER_LOG_LINE, {"plain": "#   Type pray at any time to skip the tutorial.", "text": pray_line, "route": "log", "tags": []}],
	])
	await take("01-tutorial-log-quick.png")
	app.session_controller.forget_features()
	var welcome_line: String = "#   Welcome to MUME! Type %s[33mlook sign%s[0m to read the sign." % [esc, esc]
	link.feed([
		[Protocol.ROOM_INFO, {"id": 10578781, "name": "Halls of Mandos"}],
		[Protocol.MMAPPER_LOG_LINE, {"plain": hint_header, "text": hint_header, "route": "log", "tags": []}],
		[Protocol.MMAPPER_LOG_LINE, {"plain": "#   Welcome to MUME! Type look sign to read the sign.", "text": welcome_line, "route": "log", "tags": []}],
	])
	await take("02-mandos-quick.png")
	app.free()
	await process_frame
	quit(0)

func take(filename: String) -> void:
	for i: int in range(12):
		await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	image.save_png(out.path_join(filename))
	print("Tutorial log quick capture: %s (%s)" % [out.path_join(filename), app.hud.quick.labels()])
