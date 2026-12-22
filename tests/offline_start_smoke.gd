# tier: fast
extends "res://tests/test_support.gd"

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func send(code: Key) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func click(list: OfflineScreen, slug: String, twice: bool = false) -> void:
	list.row_panels[slug].click(twice)
	await settle()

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
	app.profiles = ProfileStoreScript.new(test_path("offline_start_profiles"), false)
	app.profiles.create({"name": "Idwar", "side": "free", "race": "elf", "class": "warrior", "mode": "explorer"})
	check(app.profiles_controller.before_account_play("Idwar", {"race": "elf", "class": "W", "level": 31}),
		"an account row can play its existing profile")
	app.profiles_controller.record_observed(app.profile, {"name": "idwar", "level": 32})
	var wayfarer: Dictionary = app.profiles.create({"name": "Wayfarer", "class": "mage"})
	app.profiles.set_field_now(wayfarer, "observed", {"name": "Lindir", "race": "Elf", "level": 12})
	app.profiles.create({"name": "Woland", "side": "shadow", "race": "orc", "class": "warrior"})
	app.profiles.create_offline({"race": "elf", "class": "mage"})
	var start: StartController = app.start_controller

	start.open_start()
	await settle()
	start.screen.offline_button.pressed.emit()
	await settle()
	var list: OfflineScreen = start.offline_screen
	check(list.visible and not start.screen.visible and start.phase == "offline_list", "Play offline lists the offline characters")
	check(not list.showing_mume, "a fresh open shows the Offline list")
	check(list.row_panels.keys() == ["offline-1"], "the offline character alone: %s" % [list.row_panels.keys()])
	list.kind_button.pressed.emit()
	await settle()
	check(list.row_panels.size() == 3 and list.row_panels.has("idwar") and list.row_panels.has("woland") and list.row_panels.has("wayfarer"),
		"one row per stored profile: %s" % [list.row_panels.keys()])
	check(list.header_margin.visible and not list.empty_label.visible, "with profiles, the columns' header shows (FIX.776 O1)")
	check(list.selected == "woland", "the one made (played) last is selected: '%s'" % list.selected)
	var head := list.header_margin.get_child(0) as ListRow.Head
	check((head.cells[0] as Label).text == "Name" and (head.cells[1] as Label).text == "Character", "the profile name and character facts have separate columns")
	var cells: Array[Control] = list.row_panels["idwar"].cells()
	check(cells.size() == 3 and (cells[0] as Label).text == "Idwar" and (cells[1] as Label).text == "Elf warrior, level 32" and (cells[2] as Label).text == "On",
		"the Character cell shows the observed race, class and level without repeating the profile name")
	check((list.row_panels["woland"].cells()[1] as Label).text.is_empty(), "a profile with only offline settings has an empty Character cell")
	check((list.row_panels["wayfarer"].cells()[1] as Label).text == "Lindir · Elf, level 12", "an older observation can show a different name and partial facts")
	list.select("idwar")
	check(list.details.text.contains("level 32") and list.details.text.contains("last played"), "the selection's line has the level seen: %s" % list.details.text)
	check(list.play_button.get_parent() == list.back_button.get_parent() and list.new_button.get_parent() != list.play_button.get_parent(),
		"Back and Play together in the foot; New offline character… at the list's head")
	list.select("woland")
	check(app.profiles_controller.profile_open(), "the list takes the world's keys")

	list.back_button.pressed.emit()
	await settle()
	check(not list.visible and start.screen.visible and start.phase == "choose", "Back: the start window again")
	start.screen.offline_button.pressed.emit()
	await settle()
	check(list.showing_mume and list.selected == "woland", "Back preserves the selected MUME profile")

	list.new_button.pressed.emit()
	await settle()
	var creation: ProfileScreen = app.profile_screen
	check(creation.visible and creation.creation.visible and not list.visible, "New profile… opens the creation view")
	check(creation.back_button.visible and creation.back_button.text == "Cancel", "with Cancel")
	creation.back_button.pressed.emit()
	await settle()
	check(not creation.visible and list.visible and list.showing_mume and list.selected == "woland", "Cancel restores the same list and character")

	await click(list, "idwar")
	check(list.selected == "idwar" and list.play_button.text == "Play Idwar", "a click selects")
	list.play_button.pressed.emit()
	await settle()
	check(not list.visible and start.phase == "offline" and str(app.profile.get("name", "")) == "Idwar", "Play plays the profile offline")
	check(link.opened == 0, "and no link was opened")
	check(not app.profiles_controller.profile_open(), "the world's keys are free again")

	start.phase = "choose"
	start.screen.visible = true
	start.screen.offline_button.pressed.emit()
	await settle()
	check(not list.showing_mume and list.row_panels.keys() == ["offline-1"], "a fresh open after playing shows the Offline list again")
	list.kind_button.pressed.emit()
	await settle()
	await click(list, "woland", true)
	check(str(app.profile.get("name", "")) == "Woland" and not list.visible, "a double click plays at once")
	start.phase = "choose"
	start.screen.visible = true
	start.screen.offline_button.pressed.emit()
	await settle()
	list.kind_button.pressed.emit()
	await settle()
	check(list.showing_mume and not list.selected.is_empty(), "Start a new offline character from the MUME list")
	list.new_button.pressed.emit()
	await settle()
	creation.name_field.text = "Celeborn"
	creation.validate()
	creation.create_button.pressed.emit()
	await settle()
	check(str(app.profile.get("name", "")) == "Celeborn" and ProfileStoreScript.offline_only(app.profile) and start.phase == "offline" and not list.visible,
		"an offline character made from the list is played")
	check(link.opened == 0, "offline never opened the link")

	start.phase = "choose"
	start.screen.visible = true
	start.screen.offline_button.pressed.emit()
	await settle()
	check(list.visible and not list.showing_mume and list.selected == "offline-2",
		"a fresh open selects the last offline character")
	list.select("offline-1")
	list.new_button.pressed.emit()
	await settle()
	check(creation.visible and creation.offline, "New offline character opens the offline wizard")
	await send(KEY_ESCAPE)
	check(not creation.visible and list.visible and not list.showing_mume and list.selected == "offline-1",
		"Escape from the offline wizard returns to the selected offline character")
	await send(KEY_ESCAPE)
	check(not list.visible and start.screen.visible and start.phase == "choose",
		"Escape returns from the offline list to the start window")
	start.screen.offline_button.pressed.emit()
	await settle()
	check(list.visible and not list.showing_mume and list.selected == "offline-1",
		"reentering after Escape keeps the selected offline character while the list is unchanged")
	await send(KEY_ESCAPE)
	app.profiles.create_offline({"race": "elf", "class": "mage"})
	start.screen.offline_button.pressed.emit()
	await settle()
	check(list.visible and not list.showing_mume and list.selected == "offline-3",
		"a changed offline list opens on its last character")
	end_test(0)
