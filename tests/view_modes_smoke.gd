# tier: map
extends "res://tests/test_support.gd"

# The view modes (FEAT.291): high view, third person, first person; V goes round them in that order and Shift+V the
# other way, each has its own action, the mode is the one value the settings file and the profile keep, and third
# person stands at the high view's tilt under a roof or in an instance and is itself again outside. The rooms are found
# by rule on the map (an outdoor room with a way into an indoor one; a room of an instance), never named.
#   - A settings file written before the mode (first_person: true) starts in first person.
#   - Three presses of V outdoors go high -> third -> first -> high; Shift+V goes the other way; the direct actions go
#     to their mode. Third person is low (its preset), keeps the way the camera faces; the high view faces north.
#   - Escape puts the orbit mode shown back as made (the mouse turning the camera unticked; FEAT.307 ticks it as shipped).
#   - Third person into an indoor room or an instance: the high view's tilt; back outdoors: third person's again.
#   - The mode and the orbit modes' tilts and zooms are the profile's: kept in its preferences and given back when it is
#     played; a profile saved with first_person: true plays in first person, and the old key goes once the mode is saved.
#
#   ./run.sh --headless --script tests/view_modes_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")

var failed: bool = false
var app: Node3D

func key(code: Key, unicode: int, shift: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.unicode = unicode
	down.shift_pressed = shift
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func mode() -> StringName:
	return app.camera_controller.mode()

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	check(CameraController.mode_in({"first_person": true}) == CameraController.FIRST_PERSON, "an old file's first_person: true is first person")
	check(CameraController.mode_in({"first_person": false}) == CameraController.HIGH_VIEW and CameraController.mode_in({}) == CameraController.HIGH_VIEW
		and CameraController.mode_in(null) == CameraController.HIGH_VIEW, "and nothing, or false, the high view")
	check(CameraController.mode_in({"view_mode": "third", "first_person": true}) == CameraController.THIRD_PERSON, "the mode, where kept, is what counts")
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	await settle()
	# As the explorer reads the user settings at its start (MapExplorer: start_view_mode = CameraController.mode_in(settings)).
	app.start_view_mode = CameraController.mode_in({"first_person": true})
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	await settle(5)
	check(app.first_person and mode() == CameraController.FIRST_PERSON, "a settings file with first_person: true starts in first person")
	check(str(app.settings.saved().get("view_mode", "")) == "first" and not app.settings.saved().has("first_person"),
		"and the file is written with the mode alone: %s" % [app.settings.saved().get("view_mode")])

	var places: Dictionary = find_places()
	var outdoors: String = places.get("outdoors", "")
	var indoors: String = places.get("indoors", "")
	var instance: String = places.get("instance", "")
	check(not outdoors.is_empty() and not indoors.is_empty(), "the map has an outdoor room with a way into an indoor one: %s, %s" % [outdoors, indoors])
	if outdoors.is_empty():
		end_test(1)
		return
	app.navigator.confirm_room(outdoors, true)
	await settle(5)
	app.camera_controller.focus_room()
	await settle(2)
	check(mode() == CameraController.HIGH_VIEW and not app.first_person, "High view: the map camera")
	var high: Vector2 = CameraController.PRESETS[CameraController.HIGH_VIEW]
	var third: Vector2 = CameraController.PRESETS[CameraController.THIRD_PERSON]
	check(is_equal_approx(app.rig.pitch, high.x) and is_equal_approx(app.zoom_base, high.y) and is_zero_approx(app.rig.yaw),
		"as made: tilt %.2f, zoom %.1f, north" % [app.rig.pitch, app.zoom_base])

	# The round: V three times outdoors, and back where it started.
	app.rig.yaw = 1.1
	await key(KEY_V, 118)
	check(mode() == CameraController.THIRD_PERSON and not app.first_person, "V: third person")
	check(is_equal_approx(app.rig.pitch, third.x) and is_equal_approx(app.zoom_base, third.y),
		"low and wider: tilt %.2f, zoom %.1f" % [app.rig.pitch, app.zoom_base])
	check(is_equal_approx(app.rig.yaw, 1.1), "facing as the camera faced, not snapped north: %.2f" % app.rig.yaw)
	check(app.rig.camera.current and app.rig.follow_enabled, "following the character")
	await key(KEY_V, 118)
	check(mode() == CameraController.FIRST_PERSON and app.first_person and app.fps.camera.current, "V again: first person")
	await key(KEY_V, 118)
	check(mode() == CameraController.HIGH_VIEW and not app.first_person and app.rig.camera.current, "V a third time: the high view again")
	check(is_equal_approx(app.rig.pitch, high.x), "at its own tilt: %.2f" % app.rig.pitch)
	# The other way round.
	await key(KEY_V, 86, true)
	check(mode() == CameraController.FIRST_PERSON, "Shift+V from the high view: first person")
	await key(KEY_V, 86, true)
	check(mode() == CameraController.THIRD_PERSON and is_equal_approx(app.rig.pitch, third.x), "Shift+V again: third person, low")
	await key(KEY_V, 86, true)
	check(mode() == CameraController.HIGH_VIEW, "and again: the high view")
	# The direct actions.
	var commands_of: Dictionary = {&"third_person": "#view third", &"first_person": "#view first", &"high_view": "#view high"}
	for action: StringName in [&"third_person", &"first_person", &"high_view", &"first_person", &"third_person", &"high_view"]:
		app.commands.run_bound(commands_of[action])
		await settle(2)
		var wanted: StringName = {&"third_person": CameraController.THIRD_PERSON, &"first_person": CameraController.FIRST_PERSON,
			&"high_view": CameraController.HIGH_VIEW}[action]
		check(mode() == wanted and app.first_person == (wanted == CameraController.FIRST_PERSON), "the command %s goes to %s: %s" % [action, wanted, mode()])

	# Each orbit mode keeps the tilt it was left at; Escape puts the one shown back as made. That is Escape with the mouse
	# turning the camera unticked: as shipped it is ticked (FEAT.307, the user 2026-12-05: "TPS default should be follow
	# the mouse") and Escape then frees the pointer instead (first_person_smoke's third_person_mouse()).
	app.camera_controller.set_third_mouse_look(false)
	app.commands.run_bound("#view third")
	await settle(2)
	app.rig.pitch = 0.2
	await key(KEY_V, 118)
	await key(KEY_V, 118)
	check(mode() == CameraController.HIGH_VIEW, "on round to the high view")
	await key(KEY_V, 118)
	check(mode() == CameraController.THIRD_PERSON and is_equal_approx(app.rig.pitch, 0.2), "third person comes back at the tilt it was left at: %.2f" % app.rig.pitch)
	await key(KEY_ESCAPE, 0)
	check(mode() == CameraController.THIRD_PERSON and is_equal_approx(app.rig.pitch, third.x) and is_equal_approx(app.zoom_base, third.y),
		"Escape puts third person back as made: %.2f, %.1f" % [app.rig.pitch, app.zoom_base])

	var trial_before: bool = app.camera_controller._indoor_trial
	app.camera_controller._indoor_trial = false
	# Under a roof and in an instance: the high view's tilt; out again: third person's.
	app.navigator.confirm_room(indoors, true)
	await settle(5)
	check(mode() == CameraController.THIRD_PERSON and is_equal_approx(app.rig.pitch, high.x),
		"in third person, indoors (%s) the camera stands at the high view's tilt: %.2f" % [indoors, app.rig.pitch])
	check(app.rig.least_pitch >= OrbitRig.PITCH_LEAST_COVERED and not app.rig.third,
		"and the player's tilt keeps the old floor there, the high view's rules")
	app.navigator.confirm_room(outdoors, true)
	await settle(5)
	check(is_equal_approx(app.rig.pitch, third.x) and app.rig.third and app.rig.least_pitch < 0.0,
		"back outdoors it is third person again, its tilt free to under the figure's level: %.2f (least %.2f)" % [app.rig.pitch,
			app.rig.least_pitch])
	if not instance.is_empty():
		app.navigator.confirm_room(instance, true)
		await settle(8)
		check(is_equal_approx(app.rig.pitch, high.x), "in an instance (%s) too: %.2f" % [instance, app.rig.pitch])
		app.navigator.confirm_room(outdoors, true)
		await settle(8)
		check(is_equal_approx(app.rig.pitch, third.x), "and out of it third person again: %.2f" % app.rig.pitch)
	else:
		print("view modes: no instance room found on this map; the instance case is not checked")
	app.camera_controller._indoor_trial = true
	for covered_room: String in [indoors, instance]:
		if covered_room.is_empty():
			continue
		app.navigator.confirm_room(covered_room, true)
		await settle(8)
		check(app.rig.third and is_equal_approx(app.rig.pitch, third.x) and app.window.view_regime() == ViewRegime.THIRD,
			"The indoor orbit stays low and cuts the sightline in %s" % covered_room)
		app.camera_controller.focus_room()
		await settle(2)
		check(not app.rig.third and app.rig.least_pitch >= OrbitRig.PITCH_LEAST_COVERED,
			"Switching to high view keeps the indoor tilt limit")
		app.camera_controller.third_person()
		await settle(2)
		check(app.rig.third and is_equal_approx(app.rig.pitch, third.x), "Third person can start under cover")
		app.navigator.confirm_room(outdoors, true)
		await settle(5)
		check(app.rig.third and is_equal_approx(app.rig.pitch, third.x), "Leaving cover preserves the low orbit")
	app.camera_controller._indoor_trial = trial_before
	# First person and back from third person, indoors and out.
	app.commands.run_bound("#view first")
	await settle(2)
	app.commands.run_bound("#view third")
	await settle(2)
	check(mode() == CameraController.THIRD_PERSON and is_equal_approx(app.rig.pitch, third.x), "the eyes and back to third person: low again")

	# The profile keeps the mode and the tilts and zooms.
	app.profiles = Store.new(test_path("view_modes_profiles"), true)
	var made: Dictionary = app.profiles.create({"name": "Viewa", "side": "free", "race": "man", "class": "warrior", "mode": "explorer"})
	made["prefs"] = {"first_person": true}
	app.profiles.save_profile(made)
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(made["slug"])))
	await settle(3)
	check(mode() == CameraController.FIRST_PERSON, "a profile saved with first_person: true plays in first person")
	app.commands.run_bound("#view third")
	await settle(2)
	app.rig.pitch = 0.18
	app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
	app.camera_controller.set_view_mode(CameraController.THIRD_PERSON)
	app.remember_settings()
	var prefs: Dictionary = app.profiles.load_profile(str(made["slug"])).get("prefs", {})
	check(str(prefs.get("view_mode", "")) == "third" and not prefs.has("first_person"),
		"the profile keeps the mode, and the old key is gone: %s" % [prefs])
	# As kept; then the camera elsewhere (which this profile, still played, saves too), and the kept one played again.
	var kept: Dictionary = app.profiles.load_profile(str(made["slug"]))
	app.camera_controller.set_view_mode(CameraController.HIGH_VIEW)
	app.camera_controller.restore_view({})
	app.profiles_controller.apply_profile(kept)
	await settle(3)
	check(mode() == CameraController.THIRD_PERSON and is_equal_approx(app.rig.pitch, 0.18),
		"played again, it is in third person at the tilt it was left at: %s %.2f" % [mode(), app.rig.pitch])
	app.profiles_controller.new_character_view = CameraController.FIRST_PERSON
	var fresh: Dictionary = app.profiles.create({"name": "Viewb", "side": "free", "race": "man", "class": "warrior", "mode": "explorer"})
	check(not (fresh.get("prefs", {}) as Dictionary).has("view_mode"), "a new profile keeps no view of its own")
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(fresh["slug"])))
	await settle(3)
	check(mode() == CameraController.FIRST_PERSON and app.first_person,
		"a new character starts in the view New characters start in names: %s" % mode())
	app.profiles_controller.apply_profile(app.profiles.load_profile(str(made["slug"])))
	await settle(3)
	check(mode() == CameraController.THIRD_PERSON, "a profile with a view of its own keeps it: %s" % mode())
	print("View modes smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

## An outdoor room of the world with a way into an indoor room of the world, and a room of an instance, by rule.
func find_places() -> Dictionary:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var found: Dictionary = {}
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		if found.has("instance") and found.has("outdoors"):
			break
		if not found.has("instance") and layout.realised(id) and layout.frame_of(id) != MapLayout.WORLD:
			found["instance"] = id
		if found.has("outdoors") or not layout.realised(id) or layout.frame_of(id) != MapLayout.WORLD \
				or MapPresentation.is_indoor(catalogue, app.overlay, id):
			continue
		var exits: Dictionary = catalogue.exits_of(id)
		for direction: String in exits:
			for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
				if catalogue.rooms.has(target) and layout.realised(target) and layout.frame_of(target) == MapLayout.WORLD \
						and MapPresentation.is_indoor(catalogue, app.overlay, target):
					found["outdoors"] = id
					found["indoors"] = target
					break
			if found.has("outdoors"):
				break
	return found
