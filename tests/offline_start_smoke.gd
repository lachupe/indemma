# tier: fast
extends "res://tests/test_support.gd"

# Play offline (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"), synthetic: the world scene with no map, a link
# that records being opened, and a profile store in memory with two profiles.
#
#   - Play offline lists the stored profiles as the account's characters are listed, the one played last selected;
#   - a click selects, Play plays the selected profile, a double click plays at once; no link is opened, ever;
#   - Back returns to the start window; New profile… opens the creation view, whose Cancel brings the list back and
#     whose Create plays the new profile;
#   - the list takes the world's keys while it stands.
#
#   ./run.sh --headless --script tests/offline_start_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func click(list: OfflineScreen, slug: String, twice: bool = false) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.double_click = twice
	list.row_panels[slug].gui_input.emit(press)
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
	app.profiles = ProfileStoreScript.new("user://offline_start_smoke_nowhere", false)
	var idwar: Dictionary = app.profiles.create({"name": "Idwar", "side": "free", "race": "man", "class": "warrior", "mode": "explorer"})
	idwar["observed"] = {"name": "Idwar", "race": "Man", "subrace": "", "level": 7}
	app.profiles.save_profile(idwar)
	app.profiles.create({"name": "Woland", "side": "shadow", "race": "orc", "class": "warrior"})
	var start: StartController = app.start_controller

	start.open_start()
	await settle()
	start.screen.offline_button.pressed.emit()
	await settle()
	var list: OfflineScreen = start.offline_screen
	check(list.visible and not start.screen.visible and start.phase == "offline_list", "Play offline lists the stored profiles")
	check(list.row_panels.size() == 2 and list.row_panels.has("idwar") and list.row_panels.has("woland"), "one row each: %s" % [list.row_panels.keys()])
	check(list.header_margin.visible and not list.empty_label.visible, "with profiles, the columns' header shows (FIX.776 O1)")
	check(list.selected == "woland", "the one made (played) last is selected: '%s'" % list.selected)
	var cells: Node = list.row_panels["idwar"].get_child(0)
	# FEAT.436: name, role and Discovery in the row; race, class, level and last played on the selection's line.
	check((cells.get_child(1) as Label).text.begins_with("plays ") and (cells.get_child(2) as Label).text == "On",
		"a row has the role and Discovery: %s, %s" % [(cells.get_child(1) as Label).text, (cells.get_child(2) as Label).text])
	list.select("idwar")
	check(list.details.text.contains("level 7") and list.details.text.contains("last played"), "the selection's line has the level seen: %s" % list.details.text)
	check(list.play_button.get_parent() == list.back_button.get_parent() and list.new_button.get_parent() != list.play_button.get_parent(),
		"Back and Play together in the foot; Create profile… at the list's head")
	list.select("woland")
	check(app.profiles_controller.profile_open(), "the list takes the world's keys")

	# -- Back --
	list.back_button.pressed.emit()
	await settle()
	check(not list.visible and start.screen.visible and start.phase == "choose", "Back: the start window again")
	start.screen.offline_button.pressed.emit()
	await settle()

	# -- New profile…, cancelled, then made --
	list.new_button.pressed.emit()
	await settle()
	var creation: ProfileScreen = app.profile_screen
	check(creation.visible and creation.creation.visible and not list.visible, "New profile… opens the creation view")
	check(creation.back_button.visible and creation.back_button.text == "Cancel", "with Cancel")
	creation.back_button.pressed.emit()
	await settle()
	check(not creation.visible and list.visible, "Cancel: the list again")

	# -- Play --
	await click(list, "idwar")
	check(list.selected == "idwar" and list.play_button.text == "Play Idwar", "a click selects")
	list.play_button.pressed.emit()
	await settle()
	check(not list.visible and start.phase == "offline" and str(app.profile.get("name", "")) == "Idwar", "Play plays the profile offline")
	check(link.opened == 0, "and no link was opened")
	check(not app.profiles_controller.profile_open(), "the world's keys are free again")

	# -- A double click, and a profile made from the list --
	start.phase = "choose"
	start.screen.visible = true
	start.screen.offline_button.pressed.emit()
	await settle()
	await click(list, "woland", true)
	check(str(app.profile.get("name", "")) == "Woland" and not list.visible, "a double click plays at once")
	start.phase = "choose"
	start.screen.visible = true
	start.screen.offline_button.pressed.emit()
	await settle()
	list.new_button.pressed.emit()
	await settle()
	creation.name_field.text = "Celeborn"
	creation.validate()
	creation.create_button.pressed.emit()
	await settle()
	check(str(app.profile.get("name", "")) == "Celeborn" and start.phase == "offline" and not list.visible, "a profile made from the list is played")
	check(link.opened == 0, "offline never opened the link")
	end_test(0)
