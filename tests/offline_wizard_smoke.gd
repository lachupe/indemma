# tier: fast
extends "res://tests/test_support.gd"

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func pick_in(dropdown: OptionButton, words: String) -> void:
	for index: int in dropdown.item_count:
		if dropdown.get_item_text(index) == words:
			dropdown.select(index)
			dropdown.item_selected.emit(index)
			return
	check(false, "no item '%s'" % words)

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	link.attached = false
	link.driving = false
	link.open_state = ""
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.profiles = ProfileStoreScript.new(test_path("offline_wizard_profiles"), true)
	app.profiles.create({"name": "Idwar", "side": "free", "race": "elf", "class": "warrior"})
	var start: StartController = app.start_controller
	var list: OfflineScreen = start.offline_screen

	start.open_start()
	await settle()
	start.screen.offline_button.pressed.emit()
	await settle()
	var creation: ProfileScreen = app.profile_screen
	check(creation != null and creation.visible and creation.creation.visible and creation.offline and not list.visible, "with no offline character, Play offline opens the wizard")
	check(creation.title.text == "New Offline Sandbox character" and creation.start_choice() == ProfileStoreScript.START_TEMPLATES, "the wizard starts from templates")
	creation.back_button.pressed.emit()
	await settle()
	check(not creation.visible and start.screen.visible and start.phase == "choose", "Cancel with none: the start window again")

	start.screen.offline_button.pressed.emit()
	await settle()
	creation.name_field.text = ""
	check(creation.validate() and not creation.create_button.disabled, "nameless is allowed offline: %s" % creation.problem.text)
	pick_in(creation.template_class, "Warrior")
	creation.create_button.pressed.emit()
	await settle()
	check(creation.setup_page.visible and not creation.creation.visible and creation.setup_page.class_chosen() == "warrior",
		"with no core.txt yet, Create explains the proposed setup first, on the template picked")
	creation.setup_page.use_button.pressed.emit()
	await settle()
	var made: Dictionary = app.profile
	check(ProfileStoreScript.offline_only(made) and ProfileStoreScript.label_of(made) == "Nameless", "the nameless offline character is played: %s" % [made.get("slug", "")])
	check(start.phase == "offline" and not creation.visible and link.opened == 0, "it lands in the offline UI, no link opened")
	var file: String = ConfigTree.text_at(ConfigTree.character_path(creation.rules_root, ProfileStoreScript.plays_of(made)))
	check(file.begins_with("#include core\n") and not file.contains("#include keys-"), "the shipped keys need no include in its config file: %s" % file.left(80))
	check(file.length() > 40, "with the warrior class file's lines")

	start.phase = "choose"
	start.screen.visible = true
	start.screen.offline_button.pressed.emit()
	await settle()
	check(list.visible and list.row_panels.keys() == [str(made.get("slug", ""))], "the offline list holds only the offline character: %s" % [list.row_panels.keys()])
	check((list.row_panels.values()[0].cells()[0] as Label).text == "Nameless", "shown as Nameless")
	list.kind_button.pressed.emit()
	await settle()
	check(list.showing_mume and list.row_panels.keys() == ["idwar"], "MUME characters are a list of their own: %s" % [list.row_panels.keys()])
	list.kind_button.pressed.emit()
	await settle()

	list.new_button.pressed.emit()
	await settle()
	check(creation.visible and creation.offline, "New offline character… opens the wizard")
	creation.name_field.text = "Tuor"
	pick_in(creation.start_from, "Copy from another character…")
	pick_in(creation.other_profile, "Idwar")
	check(creation.record_source() == "idwar", "import from the MUME profile")
	creation.create_button.pressed.emit()
	await settle()
	check(str(app.profile.get("name", "")) == "Tuor" and ProfileStoreScript.offline_only(app.profile), "the named offline character, imported, is played")
	check(app.profiles.list().size() == 1, "the MUME list is unchanged")
	end_test(0)
