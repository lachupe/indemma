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
		check(hud.view_mode != "world", "round %d: a player's global Ctrl+T=#cycle view leaves the world: %s" % [round, hud.view_mode])
		await ctrl_tap(KEY_T)
		check(hud.view_mode == "world", "round %d: and Ctrl+T again comes back to the world: %s" % [round, hud.view_mode])
	hud.set_view_mode("transcript")
	await settle()
	await ctrl_tap(KEY_T)
	check(hud.view_mode != "transcript", "from Transcript mode set by the menu, Ctrl+T leaves it: %s" % hud.view_mode)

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
	var moved: String = ROOT.path_join("moved")
	var config: String = ConfigTree.folder(moved)
	DirAccess.make_dir_recursive_absolute(config)
	var core := FileAccess.open(config.path_join("core.txt"), FileAccess.WRITE)
	core.store_string("#alias gt=tell group $0\n# Added in the editor\n#bind global:Ctrl+T=#cycle view\n#bind Ctrl+T=kick\n#bind F2=#cycle view\n")
	core.close()
	var said: PackedStringArray = RulesMigration.migrate_view_key(moved)
	var after: String = FileAccess.get_file_as_string(config.path_join("core.txt"))
	check(not after.contains("Ctrl+T=#cycle view") and after.contains("#bind Ctrl+T=kick") and after.contains("#bind F2=#cycle view")
		and after.contains("#alias gt="), "the player's own Ctrl+T on #cycle view goes, other lines stay: %s" % after)
	check(FileAccess.file_exists(config.path_join("core.txt.bak")) and said.size() == 1, "the file before is kept and the change said: %s" % [said])
	check(RulesMigration.migrate_view_key(moved).is_empty(), "it runs once")
	hud.set_view_mode("world")
	await settle()
	var own: String = ConfigTree.folder(ROOT)
	DirAccess.make_dir_recursive_absolute(own)
	var player := FileAccess.open(own.path_join("core.txt"), FileAccess.WRITE)
	player.store_string("# Added in the editor\n#bind global:Ctrl+T=#cycle view\n")
	player.close()
	DirAccess.remove_absolute(ROOT.path_join(RulesMigration.MARK_VIEW_KEY))
	RulesMigration.migrate_view_key(ROOT)
	typed("#reload")
	await settle()
	var prompt: PromptField = app.commands.prompt
	await ctrl_tap(KEY_T)
	check(hud.view_mode == "world" and prompt.visible, "after the migration and a reload, Ctrl+T asks for the target and leaves the view: %s, prompt %s" % [hud.view_mode, prompt.visible])
	Input.parse_input_event(key_event(KEY_ESCAPE, true, false))
	await settle(2)
	Input.parse_input_event(key_event(KEY_ESCAPE, false, false))
	await settle(2)
	await ctrl_tap(KEY_L)
	check(hud.view_mode != "world", "and Ctrl+L steps the view: %s" % hud.view_mode)
	await ctrl_tap(KEY_L)
	check(hud.view_mode == "world", "and back: %s" % hud.view_mode)
	if failed:
		print("transcript key smoke FAILED")
		end_test(1)
		return
	print("transcript key smoke OK")
	end_test(0)
