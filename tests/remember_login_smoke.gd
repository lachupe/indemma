# tier: fast
extends "res://tests/test_support.gd"

# "Remember me" in the login window (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"), synthetic: the world scene
# with no map and a link that says it is attached and driving and records the lines and packages it would have sent.
#
#   - MMapper can remember: the box at the name prompt, unticked where MMapper remembers no login; Log in sends
#     MMapper.Session.RememberLogin {"remember": false} and then the name; ticked, {"remember": true} first;
#   - a login MMapper already remembers (a name in `rememberedAccount`): the box comes ticked;
#   - the request carries the flag alone, and the pass phrase goes as before, as a line, and in no package;
#   - an MMapper that cannot (`rememberUnavailable`): no box, a dim line saying why, and no request;
#   - the start window, while connecting, says whom MMapper logs in as.
#
#   ./run.sh --headless --script tests/remember_login_smoke.gd

const SECRET: String = "Qv7-remember-AMBER-12"

var failed: bool = false
var app: Node3D
var link: OfflineLink
var dialog: LoginDialog
var serial: int = 0

func _initialize() -> void:
	call_deferred("run")

## MMapper.Session.State at a login prompt, with `extra` (the remembering fields) merged in.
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

	# -- One that can, remembering nothing yet --
	link.sent.clear()
	link.packages.clear()
	await prompt("name", {"rememberedAccount": null})
	check(dialog.remember_box.visible and not dialog.remember_box.button_pressed, "the box, unticked while MMapper remembers no login")
	check(dialog.remember_box.text == "Remember me" and dialog.remember_words.visible and dialog.remember_words.text.contains("its own auto-login"),
		"beside the box, how long it lasts (FEAT.436): %s" % dialog.remember_words.text)
	dialog.built_in = func() -> bool: return true
	dialog.refresh_remember()
	check(dialog.remember_words.text.contains("nothing is written to disk"), "the built-in MMapper keeps it only while the game runs: %s" % dialog.remember_words.text)
	dialog.built_in = Callable()
	dialog.refresh_remember()
	dialog.name_field.text = "dmitry"
	dialog.login_button.pressed.emit()
	await settle()
	check(remember_requests() == [{"remember": false}] and link.sent == ["dmitry"], "unticked: remember false, then the name: %s" % [link.packages])
	await prompt("password", {"rememberedAccount": null})
	check(not dialog.remember_box.visible, "the box is the name prompt's only")
	check(dialog.hint.visible and dialog.hint.text == LoginDialog.HINT_NOT_KEPT, "unticked: the pass phrase is not kept (FIX.772 L1)")
	await end_login()

	# -- Ticked --
	link.sent.clear()
	link.packages.clear()
	await prompt("name", {"rememberedAccount": null})
	dialog.remember_box.button_pressed = true
	dialog.name_field.text = "dmitry"
	dialog.login_button.pressed.emit()
	await settle()
	check(remember_requests() == [{"remember": true}], "ticked: remember true goes ahead of the name: %s" % [link.packages])
	check(link.packages.size() == 1 and (link.packages[0][1] as Dictionary).size() == 1, "the request carries the flag alone")
	await prompt("password", {"rememberedAccount": null})
	check(dialog.hint.text == LoginDialog.HINT_KEPT_SEPARATE, "ticked, with a separate MMapper: the line says MMapper keeps the login: %s" % dialog.hint.text)
	dialog.password_field.text = SECRET
	dialog.login_button.pressed.emit()
	await settle()
	check(link.sent == ["dmitry", SECRET], "the pass phrase goes as a line, as before")
	for entry: Array in link.packages:
		check(not SECRET in JSON.stringify(entry), "no package carries the pass phrase")
	await end_login()

	# -- A login MMapper remembers already --
	await prompt("name", {"rememberedAccount": "dmitry"})
	check(dialog.remember_box.visible and dialog.remember_box.button_pressed, "MMapper remembers a login: the box comes ticked")
	await end_login()

	# -- One that cannot --
	link.packages.clear()
	await prompt("name", {"rememberedAccount": null, "rememberUnavailable": "no keychain"})
	check(not dialog.remember_box.visible and dialog.remember_note.visible and "no keychain" in dialog.remember_note.text,
		"no keychain: no box, and a line says why: '%s'" % dialog.remember_note.text)
	dialog.name_field.text = "dmitry"
	dialog.login_button.pressed.emit()
	await settle()
	check(remember_requests().is_empty(), "and nothing is asked of MMapper")
	await end_login()

	# -- The start window while connecting --
	var start: StartController = app.start_controller
	start.phase = "connecting"
	start.screen.visible = true
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "disconnected", "game": "unknown", "echo": true,
		"rememberedAccount": "dmitry"}]])
	await settle()
	check("logs in as dmitry" in start.screen.status.text, "connecting, the start window says whom MMapper logs in as: '%s'" % start.screen.status.text)
	end_test(0)
