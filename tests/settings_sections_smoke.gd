# tier: fast
extends "res://tests/test_support.gd"

# The settings store (Settings, facts row settings.store; Fable's UI plan, owner 4), on the world scene, for every
# section registered (ExplorerRoot.register_settings()), user and character alike:
# - defaults round-trip: what a section gives after taking back nothing, taken back, gives the same;
# - a missing section gives the defaults: a kept dictionary without its keys restores what ships;
# - no key is written by two sections of one scope (one file);
# - unknown keys survive a save, and each section's old keys are left out of it;
# - a user file written before sections (tests/fixtures/settings/, a copy of a real one with its map path made neutral)
#   loads unchanged: every key it has is saved back with the same value, its old keys read once and dropped.
#
#   ./run.sh --headless --script tests/settings_sections_smoke.gd

const OLD_FILE: String = "res://tests/fixtures/settings/user_settings_before_sections.json"

var ROOT: String = "user://settings_sections_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var offline := OfflineLink.new()
	app.link.free()
	app.link = offline
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	var store: Settings = app.settings
	check(not store.persist, "a test run's store writes no file")
	var everyone: Array[StringName] = store.names(Settings.USER) + store.names(Settings.CHARACTER)
	check(store.names(Settings.USER).size() >= 15 and store.names(Settings.CHARACTER).size() >= 3,
		"the sections are registered: %s" % [everyone])
	var written_by: Dictionary = {}
	for name: StringName in everyone:
		var section: Settings.Section = store.find(name)
		store.restore_one(name, {})
		var defaults: Dictionary = section.to.call()
		check(not defaults.is_empty(), "%s keeps something" % name)
		store.restore_one(name, JSON.parse_string(JSON.stringify(defaults)))
		check(same(section.to.call(), defaults), "%s: its defaults round-trip through the file: %s" % [name, defaults])
		store.restore_one(name, {"some_other_sections_key": 1})
		check(same(section.to.call(), defaults), "%s: missing from the file, it gives the defaults" % name)
		for key: String in defaults:
			check(not written_by.has(str(section.scope) + ":" + key), "%s: key %s is written by %s as well" % [name, key, written_by.get(str(section.scope) + ":" + key, "")])
			written_by[str(section.scope) + ":" + key] = name

	var kept: Dictionary = store.saved(Settings.USER, {"a_newer_builds_key": [1, 2], "first_person": true, "quick_actions": true})
	check(same(kept.get("a_newer_builds_key"), [1, 2]), "a key no section names survives a save")
	check(not kept.has("first_person") and not kept.has("quick_actions"), "the old keys a section read once are dropped")

	var old: Dictionary = JsonFile.read(OLD_FILE)
	check(old.size() > 25, "the old file reads")
	app.persist_settings = true
	store.restore(Settings.USER, old)
	app.persist_settings = false
	var again: Dictionary = store.saved(Settings.USER, old)
	for key: String in old:
		if key in ["first_person", "quick_actions", "collect", "third_mouse_look"]:
			continue
		var was: Variant = old[key]
		if key == "log_view" and was is Dictionary and (was as Dictionary).has("timestamps"):
			was = (was as Dictionary).duplicate()
			was["always_times"] = was["timestamps"]
			was.erase("timestamps")
		if key == "log_auto":
			was = {"in_log": false, "in_transcript": false, "hidden": (was as Dictionary)["hidden"]}
		if key == "palette" and was is Dictionary and UiTheme.FORMER_NAMES.has(StringName(str((was as Dictionary).get("preset", "")))):
			was = (was as Dictionary).duplicate()
			was["preset"] = str(UiTheme.FORMER_NAMES[StringName(str(was["preset"]))])
		check(again.has(key) and same(again[key], was), "the old file's %s comes back unchanged: %s, was %s" % [key, again.get(key), was])
	check(not again.has("first_person") and not again.has("quick_actions") and not again.has("third_mouse_look"), "its old keys are dropped")
	check(str((again["collect"] as Dictionary).get("mode", "")) == Collector.DISABLED, "its collect: true was on as shipped, not chosen: off (ADR 0592)")
	check(app.start_view_mode == CameraController.FIRST_PERSON, "the view it names is the one the start shows")

	store.restore(Settings.USER, {})
	app.start_view_mode = &""
	app.camera_controller.set_mouse_sensitivity(1.65)
	app.camera_controller.set_mouse_invert_x(true)
	app.camera_controller.set_mouse_invert_y(true)
	app.camera_controller.set_wheel_zoom_speed(1.4)
	var saved_cam: Dictionary = store.find(&"camera").to.call()
	store.find(&"camera").to.call()
	app.camera_controller.set_mouse_sensitivity(1.0)
	app.camera_controller.set_mouse_invert_x(false)
	app.camera_controller.set_mouse_invert_y(false)
	app.camera_controller.set_wheel_zoom_speed(1.0)
	store.restore_one(&"camera", saved_cam)
	check(is_equal_approx(app.camera_controller.mouse_sensitivity, 1.65)
		and app.camera_controller.mouse_invert_x and app.camera_controller.mouse_invert_y
		and is_equal_approx(app.camera_controller.wheel_zoom_speed, 1.4),
		"camera mouse settings round-trip cleanly through Settings")
	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: every section round-trips its defaults, gives them when missing, writes keys of its own; unknown keys survive; an old file loads unchanged")
	end_test(1 if failed else 0)

## Equal as JSON keeps them: numbers by value (a file's 11 is read back as 11.0), dictionaries and arrays member by member.
func same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	if a is Dictionary and b is Dictionary:
		var x: Dictionary = a
		var y: Dictionary = b
		if x.size() != y.size():
			return false
		for key: Variant in x:
			if not y.has(key) or not same(x[key], y[key]):
				return false
		return true
	if a is Array and b is Array:
		var x: Array = a
		var y: Array = b
		if x.size() != y.size():
			return false
		for i: int in x.size():
			if not same(x[i], y[i]):
				return false
		return true
	if (a is String or a is StringName) and (b is String or b is StringName):
		return str(a) == str(b)
	return a == b
