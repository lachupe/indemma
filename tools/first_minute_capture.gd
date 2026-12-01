extends SceneTree

# FEAT.237 and FEAT.195: pictures of the first minute and of a character leaving the world, as the game shows them, with
# no MUME: the world scene with a link that only pretends to be attached (OfflineLink), fed MMapper.Session.State and
# the MMapper.Account packages by hand. Synthetic data only (no account or character of anyone's); nothing is written to
# the player's settings, nothing is sent anywhere, and the run quits by itself. Run inside a virtual display, so nothing
# opens on the desktop:
#
#   xvfb-run -a -s "-screen 0 1280x800x24" env -u WAYLAND_DISPLAY ./run.sh --display-driver x11 \
#       --script tools/first_minute_capture.gd -- --out=/path/out [--size=1280x800] [--limit=180]
#
# Saves in --out: start-probing, start-ready, start-absent, start-connecting (the start window's states);
# login-gated (MUME's login prompt after Log in: the world veiled, no HUD) and login-idle (the same prompt in a run
# started with no start window, as the live driver's --no-profile is); account-1, account-5, account-12 (the character
# select with that many rows); playing, void (idle, pulled into the void) and after-disconnect (MUME closed the
# connection: the start window again).

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

var app: Node3D
var link: OfflineLink
var out: String = "user://first_minute"

func _initialize() -> void:
	call_deferred("run")

func session(game: String, upstream: String = "connected", login: Dictionary = {}) -> void:
	var payload: Dictionary = {"role": "driving", "upstream": upstream, "game": game, "echo": true, "quiet": 1, "hidden": 1}
	if not login.is_empty():
		payload["login"] = login
	link.feed([[Protocol.MMAPPER_SESSION_STATE, payload]])

## `count` synthetic characters, as MMapper's Account.Chars lists them.
func chars(count: int) -> Dictionary:
	var races: Array[String] = ["man", "elf", "dwf", "hob", "orc", "tro", "bn", "h-e"]
	var listed: Array = []
	for index: int in range(count):
		listed.append({"name": "Sample%s" % char(65 + index), "race": races[index % races.size()], "lvl": str(10 + index * 3),
			"level": 10 + index * 3, "logon": "%d days" % (index + 1), "playing": false, "area": "Bree" if index % 2 == 0 else "Fornost",
			"rent": "free", "delete": "never"})
	return {"account": "sample", "chars": listed}

func run() -> void:
	var limit: float = float(HeadlessWorld.argument("limit", "180"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("First minute capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	var size: PackedStringArray = HeadlessWorld.argument("size", "1280x800").split("x")
	root.size = Vector2i(int(size[0]), int(size[1])) if size.size() == 2 else Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	link = OfflineLink.new()
	link.attached = false
	link.open_state = "connected"
	link.role = "driving"
	app.link = link
	root.add_child(app)
	current_scene = app
	for i: int in range(30):
		await process_frame
	app.profiles = ProfileStoreScript.new("user://first_minute_nowhere", false)
	var start: StartController = app.start_controller
	start.setup()
	start.open_start()
	start.screen.show_mmapper("probing")
	await shot("start-probing")
	start.screen.show_mmapper("ready")
	await shot("start-ready")
	start.screen.show_mmapper("absent")
	await shot("start-absent")
	start.screen.show_mmapper("ready")
	# Log in, as the button does with MMapper there: the link opens (here it only says so) and MUME is reached.
	start.connect_now()
	link.attached = true
	await shot("start-connecting")
	session("menu", "connected", {"kind": "name", "serial": 1, "text": "By what name do you wish to be known?"})
	await shot("login-gated")
	# The account menu after the login: rows of 1, 5 and 12 characters.
	session("menu")
	link.feed([[Protocol.MMAPPER_ACCOUNT_MENU, {"commands": [{"name": "play", "usage": "Play <name>", "help": "Log the character in"},
		{"name": "list", "usage": "List [<sort>]", "help": "Lists all your characters"}],
		"sorts": ["side", "race", "level", "alphabetic", "custom"]}]])
	for count: int in [1, 5, 12]:
		link.feed([[Protocol.MMAPPER_ACCOUNT_CHARS, chars(count)]])
		await shot("account-%d" % count)
	# In the game, then idle into the void, then the connection dropped by MUME.
	session("playing")
	link.feed([[Protocol.ROOM_INFO, {"id": 1, "name": "A quiet room", "exits": {}}]])
	app.hud.messages.add("The innkeeper tells you 'It will cost you 21 copper pennies per day.'")
	await shot("playing")
	session("void")
	await shot("void")
	session("unknown", "disconnected")
	await shot("after-disconnect")
	# The review's shot: the same login prompt in a run with no start window (the live driver's --no-profile).
	start.phase = "idle"
	start.screen.close()
	start.set_in_game(true)
	link.attached = true
	# A real run (one that keeps its settings) is gated once MMapper speaks (FEAT.237); only the start controller reads it now.
	app.contexts.host_persist = func() -> bool: return true
	session("menu", "connected", {"kind": "name", "serial": 2, "text": "By what name do you wish to be known?"})
	await shot("login-idle")
	quit(0)

func shot(name: String) -> void:
	for i: int in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var path: String = out.path_join(name + ".png")
	root.get_texture().get_image().save_png(path)
	print("First minute capture: %s" % path)
