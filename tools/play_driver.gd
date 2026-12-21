extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const TOKEN_ENV: String = "INDEMMA_PLAY_TOKEN"
const PROMPT_S: float = 25.0
const WORLD_S: float = 600.0

var app: MapExplorer
var attach: InspectorAttach
var login_file: String = ""
func _initialize() -> void:
	call_deferred("run")

func argument(name: String) -> String:
	return HeadlessWorld.argument(name)

func run() -> void:
	login_file = argument("login-file")
	app = HeadlessWorld.open_world(self, "play_driver")
	if app == null:
		quit(2)
		return
	root.add_child(app)
	await process_frame
	attach = app.inspector_attach
	attach.own_client = true
	attach.may_act = true
	attach.words["login"] = log_in
	attach.developer_set(app.hud.menu.registry.developer)
	if not await attach.dial(int(argument("play-port")), OS.get_environment(TOKEN_ENV)):
		printerr("play_driver: no play server on port %s" % argument("play-port"))
		quit(2)
		return
	var problem: String = ""
	if await attach.until(func() -> bool: return app.catalogue != null and app.session_controller.sink.entry_refusal().is_empty(), WORLD_S):
		app.session_controller.open_link()
		await attach.until(func() -> bool: return app.link.state == "connected", PROMPT_S)
	else:
		problem = "the world was not ready after %d s, still at: %s" % [int(WORLD_S), unfinished()]
	attach.say({"ready": true, "problem": problem, "link": app.link.state, "seconds": Time.get_ticks_msec() / 1000})
	while attach.server != null:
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
	var fields: Dictionary[String, String] = login_fields()
	if not fields.has("account") or not fields.has("password"):
		return attach.failed("the login file holds no account= and password= lines")
	var dialog: LoginDialog = app.login_dialog
	if not await attach.until(func() -> bool: return dialog.kind == LoginDialog.KIND_NAME, PROMPT_S):
		return attach.failed("MUME did not ask for a name")
	app.session_controller.sink.send_login(fields["account"], false)
	if not await attach.until(func() -> bool: return dialog.kind == LoginDialog.KIND_PASSWORD, PROMPT_S):
		return attach.failed("MUME did not ask for the pass phrase: %s" % dialog.notice.text)
	var asked: int = dialog.serial
	app.session_controller.sink.send_login(fields["password"], true)
	if not await attach.until(func() -> bool: return dialog.kind.is_empty() or dialog.serial != asked, PROMPT_S):
		return attach.failed("MUME did not answer the pass phrase; it was sent once and is not sent again")
	if not dialog.kind.is_empty():
		return attach.failed("MUME refused the login: %s" % dialog.notice.text)
	return {}

