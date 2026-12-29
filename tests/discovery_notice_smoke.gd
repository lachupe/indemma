# tier: fast
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/discovery_notice_smoke.gd

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const ON: String = "Discovery mode on"
const OFF: String = "Discovery mode off"
const CLICK: String = "your click"
const OWN: String = "this character's own setting"
const NEW: String = "a new character"

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func boot(store_name: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.profiles = ProfileStoreScript.new(test_path(store_name), false)

func connect_as(character: String) -> void:
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true, "game": "playing"})
	link.package_received.emit("Char.Name", {"name": character, "fullname": character + " the Brave"})
	link.package_received.emit("Char.StatusVars", {"name": character, "race": "Man", "subrace": "Eriadorian", "level": 2})
	await settle(4)

func notice() -> Control:
	var found: Node = app.hud.find_child("DiscoveryNotice", true, false)
	return found as Control

func up() -> bool:
	return notice() != null and notice().visible

func words() -> String:
	return str(notice().get("message_label").text) if up() else ""

func expect(state: String, reason: String, cause: String) -> void:
	await settle(2)
	check(up() and words().begins_with(state) and words().contains(reason),
		"%s: one notice says %s and why (%s): '%s'" % [cause, state, reason, words()])

func quiet(cause: String) -> void:
	await settle(2)
	check(not up(), "%s: no notice: '%s'" % [cause, words()])

func dismiss() -> void:
	if up():
		notice().call("dismiss")

func press_escape() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = KEY_ESCAPE
		event.physical_keycode = KEY_ESCAPE
		event.pressed = pressed
		Input.parse_input_event(event)
		await settle(2)

func stored_mode(name: String) -> String:
	var row: Dictionary = app.profiles.find_character(name)
	return str(app.profiles.load_profile(str(row.get("slug", ""))).get("mode", ""))

func click_back(mode: String, name: String, cause: String) -> void:
	if not up():
		check(false, "%s: there is a way back to click" % cause)
		return
	var button: Button = notice().get("open_button")
	button.pressed.emit()
	await settle(4)
	check(str(app.profile.get("mode", "")) == mode and stored_mode(name) == mode,
		"%s: one click restores '%s' and saves it for %s: '%s', stored '%s'" % [cause, mode, name,
			str(app.profile.get("mode", "")), stored_mode(name)])
	await quiet(cause + ", clicked back")

func make(name: String, mode: String) -> Dictionary:
	return app.profiles.create({"name": name, "race": "man", "subrace": "eriadorian", "side": "free", "sex": "male",
		"class": "warrior", "mode": mode})

func take_up(profile: Dictionary) -> void:
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(profile["slug"])))
	await settle(4)

func run() -> void:
	root.size = Vector2i(1600, 900)
	await boot("discovery-notice")
	var aran: Dictionary = make("Aran", "explorer")
	var bruin: Dictionary = make("Bruin", "cartographer")
	var cara: Dictionary = make("Cara", "cartographer")
	for profile: Dictionary in [aran, bruin, cara]:
		profile["created"] = 1
		app.profiles.save_profile(profile)

	await take_up(aran)
	await quiet("the start's first profile")
	await take_up(aran)
	await quiet("the same profile taken up again")

	await take_up(bruin)
	await expect(OFF, OWN, "another profile picked")
	await click_back("explorer", "Bruin", "another profile picked")

	app.discovery.toggle_discovery()
	await expect(OFF, CLICK, "the menu's switch")
	await click_back("explorer", "Bruin", "the menu's switch")
	app.discovery.toggle_discovery()
	dismiss()
	app.discovery.toggle_discovery()
	await expect(ON, CLICK, "the menu's switch back on")
	await press_escape()
	await quiet("Escape on the notice")
	check(app.discovery.discovery_enabled(), "Escape closes the notice and leaves the mode")

	app.profiles_controller.on_profile_edited(app.profiles.update_identity(str(bruin["slug"]), {"mode": "cartographer"}))
	await expect(OFF, CLICK, "the profile dialog's save")
	await click_back("explorer", "Bruin", "the profile dialog's save")
	app.profiles_controller.on_profile_edited(app.profiles.update_identity(str(bruin["slug"]), {"mode": "explorer"}))
	await quiet("a save that leaves the mode")

	await connect_as("Aran")
	await quiet("a character change that leaves the mode")
	await connect_as("Cara")
	await expect(OFF, OWN, "the character MUME names")
	await take_up(cara)
	await expect(OFF, OWN, "the notice while the same profile stays")
	await connect_as("Aran")
	await expect(ON, OWN, "the character before again")
	await connect_as("Newcomer")
	await expect(OFF, NEW, "a character with no profile")
	await click_back("explorer", "Newcomer", "a character with no profile")

	app.free()
	await settle(2)
	await boot("discovery-notice-login")
	make("Aran", "explorer")
	await connect_as("Aran")
	await expect(ON, "Reason:", "a login with no profile taken up before")
	end_test(1 if failed else 0)
