# tier: fast
extends "res://tests/test_support.gd"

const SECRET: String = "Qv7-remember-AMBER-12"

var failed: bool = false
var app: Node3D
var link: OfflineLink
var dialog: LoginDialog
var serial: int = 0

func _initialize() -> void:
	call_deferred("run")

func prompt(kind: String, extra: Dictionary) -> void:
	serial += 1
	var state: Dictionary = {"role": "driving", "upstream": "connected", "game": "menu", "echo": kind != "password",
		"login": {"kind": kind, "text": "By what name do you wish to be known?" if kind == "name" else "Account pass phrase:", "serial": serial}}
	state.merge(extra, true)
	link.feed([["MMapper.Session.State", state]])
	await settle()

func remember_requests() -> Array:
	var found: Array = []
	for entry: Array in link.packages:
		if str(entry[0]) == Protocol.MMAPPER_SESSION_REMEMBER_LOGIN:
			found.append(entry[1])
	return found

func end_login() -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	await settle()

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	dialog = app.login_dialog

	link.sent.clear()
	link.packages.clear()
	await prompt("name", {"rememberedAccount": "dmitry"})
	check(dialog.visible and dialog.find_children("*", "CheckBox", true, false).is_empty(), "the login window has no Remember me box")
	for label: Label in dialog.find_children("*", "Label", true, false):
		check(not "Remember me" in label.text and not "keychain" in label.text, "and no line about remembering: '%s'" % label.text)
	dialog.name_field.text = "dmitry"
	dialog.login_button.pressed.emit()
	await settle()
	check(remember_requests().is_empty() and link.sent == ["dmitry"], "the name goes alone, with no request to remember: %s" % [link.packages])
	await prompt("password", {"rememberedAccount": "dmitry"})
	check(dialog.hint.visible and dialog.hint.text == LoginDialog.HINT_NOT_KEPT, "the pass phrase step says it is not kept: %s" % dialog.hint.text)
	dialog.password_field.text = SECRET
	dialog.login_button.pressed.emit()
	await settle()
	check(link.sent == ["dmitry", SECRET], "the pass phrase goes as a line")
	for entry: Array in link.packages:
		check(not SECRET in JSON.stringify(entry), "no package carries the pass phrase")
	check(remember_requests().is_empty(), "and nothing is asked of MMapper")
	await end_login()

	var start: StartController = app.start_controller
	start.phase = "connecting"
	start.screen.visible = true
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "disconnected", "game": "unknown", "echo": true,
		"rememberedAccount": "dmitry"}]])
	await settle()
	check("logs in as dmitry" in start.screen.status.text, "connecting, the start window says whom MMapper logs in as: '%s'" % start.screen.status.text)
	end_test(0)
