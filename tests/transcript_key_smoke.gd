# tier: fast
extends "res://tests/test_support.gd"

const Store = preload("res://src/runtime/profile/profile_store.gd")

var failed: bool = false
var ROOT: String = "user://transcript_key_smoke-%d" % OS.get_process_id()
var app: Node3D
var link: OfflineLink

func key_event(keycode: Key, down: bool, ctrl: bool) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = down
	event.ctrl_pressed = ctrl
	return event

func ctrl_tap(keycode: Key) -> void:
	Input.parse_input_event(key_event(KEY_CTRL, true, true))
	await settle(2)
	Input.parse_input_event(key_event(keycode, true, true))
	await settle(2)
	Input.parse_input_event(key_event(keycode, false, true))
	await settle(2)
	Input.parse_input_event(key_event(KEY_CTRL, false, false))
	await settle(3)

func typed(line: String) -> void:
	app.console.submit(line)

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	var hud: Hud = app.hud
	await settle()

	check(hud.view_mode == "world", "the world to begin with: %s" % hud.view_mode)
	await ctrl_tap(KEY_L)
	check(hud.view_mode != "world", "the shipped Ctrl+L leaves the world: %s" % hud.view_mode)
	var first: String = hud.view_mode
	await ctrl_tap(KEY_L)
	check(hud.view_mode == "world", "Ctrl+L again comes back from %s: %s" % [first, hud.view_mode])

	typed("#bind global:Ctrl+T=#cycle view")
	await settle()
	hud.set_view_mode("transcript")
	await settle()
	hud.set_view_mode("world")
	await settle()
	for round: int in range(3):
		await ctrl_tap(KEY_T)
		check(hud.view_mode == "transcript", "round %d: a player's global Ctrl+T=#cycle view opens Transcript mode: %s" % [round, hud.view_mode])
		await ctrl_tap(KEY_T)
		check(hud.view_mode == "world", "round %d: and Ctrl+T again comes back to the world: %s" % [round, hud.view_mode])

	await ctrl_tap(KEY_T)
	app.console.input.grab_focus()
	await settle()
	await ctrl_tap(KEY_T)
	check(hud.view_mode == "world", "with the command line focused in Transcript mode, Ctrl+T still comes back: %s" % hud.view_mode)

	hud.set_view_mode("transcript")
	await settle()
	hud.transcript_chip.pressed.emit()
	await settle()
	check(hud.view_mode == "world", "the Transcript chip leaves Transcript mode: %s" % hud.view_mode)
	if failed:
		print("transcript key smoke FAILED")
		end_test(1)
		return
	print("transcript key smoke OK")
	end_test(0)
