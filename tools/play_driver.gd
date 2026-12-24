extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const TOKEN_ENV: String = "INDEMMA_PLAY_TOKEN"
const READY: String = "Indemma.Ready"
const OWNER_S: float = 30.0
const PROMPT_S: float = 25.0
const WORLD_S: float = 600.0

var app: MapExplorer
var hands: GameHands
var login_file: String = ""
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	login_file = HeadlessWorld.argument("login-file")
	app = HeadlessWorld.open_world(self, "play_driver")
	if app == null:
		quit(2)
		return
	root.add_child(app)
	await process_frame
	hands = app.game_hands
	hands.own_token = OS.get_environment(TOKEN_ENV)
	hands.words["login"] = log_in
	app.client_port.use(true, int(HeadlessWorld.argument("play-port")))
	if not await hands.until(func() -> bool: return hands.own_client, OWNER_S):
		printerr("play_driver: no play server came to port %s" % HeadlessWorld.argument("play-port"))
		quit(2)
		return
	hands.tell_flow("all")
	var problem: String = ""
	if await hands.until(func() -> bool: return not hands.own_client or (app.catalogue != null and app.session_controller.sink.entry_refusal().is_empty()), WORLD_S):
		if not hands.own_client:
			quit(0)
			return
		app.session_controller.open_link()
		await hands.until(func() -> bool: return not hands.own_client or app.link.state == "connected", PROMPT_S)
	else:
		problem = "the world was not ready after %d s, still at: %s" % [int(WORLD_S), unfinished()]
	app.client_port.tell(READY, {"problem": problem, "link": app.link.state, "seconds": Time.get_ticks_msec() / 1000})
	while hands.own_client:
		await process_frame
	print("play_driver: stopped")
	quit(0)

func unfinished() -> String:
	var stages: PackedStringArray = []
	for stage: Dictionary in app.startup.snapshot()["stages"]:
		if str(stage["state"]) in ["waiting", "running"]:
			stages.append("%s %d/%d" % [stage["id"], int(stage.get("done", 0)), int(stage.get("total", 0))])
	return ", ".join(stages)

func login_fields() -> Dictionary[String, String]:
	var fields: Dictionary[String, String] = {}
	for line: String in FileAccess.get_file_as_string(login_file).split("\n"):
		if "=" in line:
			fields[line.get_slice("=", 0).strip_edges()] = line.substr(line.find("=") + 1)
	return fields

func log_in(_rest: String) -> Dictionary:
	if not hands.own_client:
		return hands.failed("only the play server that started this game logs in")
	var fields: Dictionary[String, String] = login_fields()
	if not fields.has("account") or not fields.has("password"):
		return hands.failed("the login file holds no account= and password= lines")
	var dialog: LoginDialog = app.login_dialog
	if not await hands.until(func() -> bool: return dialog.kind == LoginDialog.KIND_NAME, PROMPT_S):
		return hands.failed("MUME did not ask for a name")
	app.session_controller.sink.send_login(fields["account"], false)
	if not await hands.until(func() -> bool: return dialog.kind == LoginDialog.KIND_PASSWORD, PROMPT_S):
		return hands.failed("MUME did not ask for the pass phrase: %s" % dialog.notice.text)
	var asked: int = dialog.serial
	app.session_controller.sink.send_login(fields["password"], true)
	if not await hands.until(func() -> bool: return dialog.kind.is_empty() or dialog.serial != asked, PROMPT_S):
		return hands.failed("MUME did not answer the pass phrase; it was sent once and is not sent again")
	if not dialog.kind.is_empty():
		return hands.failed("MUME refused the login: %s" % dialog.notice.text)
	return {}
