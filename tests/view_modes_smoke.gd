# tier: fast
extends "res://tests/test_support.gd"

# The view modes (FEAT.291): high view, third person, first person; V goes round them in that order and Shift+V the
# other way, each has its own action, the mode is the one value the settings file and the profile keep, and third
# person stands at the high view's tilt under a roof or in an instance and is itself again outside. The rooms are
# the small world's: a lane with a way into the hall, the hall, and the instance.
#   - A settings file written before the mode (first_person: true) starts in first person.
#   - Three presses of V outdoors go high -> third -> first -> high; Shift+V goes the other way; the direct actions go
#     to their mode. Third person is low (its preset), keeps the way the camera faces; the high view faces north.
#   - Escape puts the orbit mode shown back as made (the mouse turning the camera unticked; FEAT.307 ticks it as shipped).
#   - Third person into an indoor room or an instance: the high view's tilt; back outdoors: third person's again.
#   - The mode and the orbit modes' tilts and zooms are the profile's: kept in its preferences and given back when it is
#     played; a profile saved with first_person: true plays in first person, and the old key goes once the mode is saved.
#
#   ./run.sh --headless --script tests/view_modes_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")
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
	if not await SmallWorld.load_into(self, app):
		return
	await settle(5)
	check(app.first_person and mode() == CameraController.FIRST_PERSON, "a settings file with first_person: true starts in first person")
	check(str(app.settings.saved().get("view_mode", "")) == "first" and not app.settings.saved().has("first_person"),
		"and the file is written with the mode alone: %s" % [app.settings.saved().get("view_mode")])

	var outdoors: String = "1"
	var indoors: String = SmallWorld.HALL
	var instance: String = SmallWorld.INSTANCE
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
	app.navigator.confirm_room(instance, true)
	await settle(8)
	check(is_equal_approx(app.rig.pitch, high.x), "in an instance (%s) too: %.2f" % [instance, app.rig.pitch])
	app.navigator.confirm_room(outdoors, true)
	await settle(8)
	check(is_equal_approx(app.rig.pitch, third.x), "and out of it third person again: %.2f" % app.rig.pitch)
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
	var far_out: Dictionary = app.profiles.load_profile(str(made["slug"]))
	var far_prefs: Dictionary = far_out["prefs"]
	far_prefs["view_mode"] = String(CameraController.HIGH_VIEW)
	far_prefs["camera"] = {String(CameraController.HIGH_VIEW): [1.0, 5000.0]}
	app.profiles_controller.apply_profile(far_out)
	await settle(3)
	check(mode() == CameraController.HIGH_VIEW and is_equal_approx(app.zoom_base, 5000.0),
		"a high view left far out comes back as far out: %s %.1f" % [mode(), app.zoom_base])
	check(app.rig.camera.size > 400.0 and app.rig.camera.size <= app.rig.max_zoom,
		"and the camera stands far out, inside play's own limit: %.1f of %.1f" % [app.rig.camera.size, app.rig.max_zoom])
	app.camera_controller.restore_view({String(CameraController.HIGH_VIEW): [1.0, INF]})
	var sane: Array = app.camera_controller.saved_view()[String(CameraController.HIGH_VIEW)]
	check(is_equal_approx(float(sane[1]), CameraController.PRESETS[CameraController.HIGH_VIEW].y),
		"a kept zoom that is no number leaves the view as made: %s" % [sane])
	check(CameraController.high_moving_camera_in("heights") == TravelZoom.HIGH_HEIGHTS
		and CameraController.high_moving_camera_in("one") == TravelZoom.HIGH_ONE
		and CameraController.high_moving_camera_in("little") == TravelZoom.HIGH_LITTLE
		and CameraController.high_moving_camera_in("route") == TravelZoom.HIGH_ROUTE
		and CameraController.high_moving_camera_in("") == CameraController.HIGH_MOVING_DEFAULT
		and CameraController.high_moving_camera_in(42) == CameraController.HIGH_MOVING_DEFAULT,
		"high_moving_camera_in resolves valid modes and falls back to default")
	app.camera_controller.set_high_moving_camera(TravelZoom.HIGH_HEIGHTS)
	app.travel_zoom.choose(31.5, INF)
	var saved_heights: Dictionary = app.camera_controller.saved_view()
	check(str(saved_heights.get("high_moving_camera", "")) == "heights"
		and is_equal_approx(TypedRead.num(saved_heights, "high_moving"), 31.5),
		"saved_view keeps high_moving_camera and high_moving in Two heights: %s" % [saved_heights])
	app.camera_controller.set_high_moving_camera(TravelZoom.HIGH_ROUTE)
	check(is_inf(app.travel_zoom.chosen) and not app.camera_controller.saved_view().has("high_moving"),
		"switching from Two heights to Frame the route forgets chosen and omits high_moving from saved_view")
	app.camera_controller.set_high_moving_camera(TravelZoom.HIGH_ONE)
	app.travel_zoom.forget_choice()
	app.camera_controller.restore_view(saved_heights)
	check(app.camera_controller.high_moving_camera == TravelZoom.HIGH_HEIGHTS
		and app.travel_zoom.high_mode == TravelZoom.HIGH_HEIGHTS
		and is_equal_approx(app.travel_zoom.chosen, 31.5),
		"restore_view round-trips high_moving_camera and moving height: %s %f" % [app.camera_controller.high_moving_camera, app.travel_zoom.chosen])
	app.camera_controller.restore_view({String(CameraController.HIGH_VIEW): [0.8, 25.0], "high_moving_camera": "heights", "high_moving": INF})
	check(app.camera_controller.high_moving_camera == TravelZoom.HIGH_HEIGHTS and is_inf(app.travel_zoom.chosen),
		"non-finite high_moving clears chosen on restore")
	app.camera_controller.load_settings({"high_moving_camera": "one"})
	app.camera_controller.set_high_moving_camera(TravelZoom.HIGH_LITTLE)
	app.camera_controller.restore_view({String(CameraController.HIGH_VIEW): [0.8, 21.0]})
	check(app.camera_controller.high_moving_camera == TravelZoom.HIGH_ONE
		and app.travel_zoom.high_mode == TravelZoom.HIGH_ONE,
		"legacy profile without high_moving_camera falls back to global setting instead of leaking prior profile")
	app.camera_controller.load_settings({})
	check(app.input_controller.view("moving one") == "" and app.camera_controller.high_moving_camera == TravelZoom.HIGH_ONE,
		"#view moving one selects One height")
	check(app.input_controller.view("moving little") == "" and app.camera_controller.high_moving_camera == TravelZoom.HIGH_LITTLE,
		"#view moving little selects Out a little")
	check(app.input_controller.view("moving route") == "" and app.camera_controller.high_moving_camera == TravelZoom.HIGH_ROUTE,
		"#view moving route selects Frame the route")
	check(app.input_controller.view("moving heights") == "" and app.camera_controller.high_moving_camera == TravelZoom.HIGH_HEIGHTS,
		"#view moving heights selects Two heights")
	check(app.input_controller.view("moving nope") == "heights, one, little, route, or reset"
		and app.camera_controller.high_moving_camera == TravelZoom.HIGH_HEIGHTS,
		"#view moving rejects invalid choice with usage hint")
	app.camera_controller.set_view_mode(CameraController.HIGH_VIEW, true)
	app.zoom_base = 28.0
	app.travel_zoom.choose(38.0, INF)
	app.camera_controller.reset_view()
	check(is_equal_approx(app.zoom_base, 28.0) and is_equal_approx(app.travel_zoom.chosen, 38.0),
		"reset_view keeps high view resting and moving heights: %f %f" % [app.zoom_base, app.travel_zoom.chosen])
	check(app.input_controller.view("moving reset") == ""
		and is_equal_approx(app.zoom_base, app.camera_controller.high_preset().y)
		and is_inf(app.travel_zoom.chosen),
		"#view moving reset restores preset resting height and clears moving height")
	app.camera_controller.set_high_moving_camera(TravelZoom.HIGH_LITTLE)
	app.camera_controller.walk_camera = &"normal"
	check(not app.camera_controller.reduce_camera_motion, "reduce_camera_motion defaults to false")
	check(app.input_controller.view("reduce on") == "" and app.camera_controller.reduce_camera_motion,
		"#view reduce on enables Reduce camera movement")
	check(app.camera_controller.effective_high_moving() == TravelZoom.HIGH_ONE
		and app.camera_controller.effective_walk_camera() == &"off"
		and app.travel_zoom.high_mode == TravelZoom.HIGH_ONE
		and not app.combat_camera.framing_enabled
		and not app.combat_camera.shake_enabled
		and not app.rig.pace_smooth_enabled,
		"Reduce camera movement overrides moving camera, walk camera, combat framing/shake and pace smoothing")
	app.combat_camera.shake(1.0)
	check(not app.combat_camera.shaking(), "shake is ignored while Reduce camera movement is on")
	check(bool(app.camera_controller.saved_settings().get("reduce_camera_motion", false)),
		"reduce_camera_motion is saved in settings")
	check(app.camera_controller.high_moving_camera == TravelZoom.HIGH_LITTLE
		and app.camera_controller.walk_camera == &"normal",
		"Reduce camera movement preserves underlying preferences")
	check(app.input_controller.view("reduce off") == "" and not app.camera_controller.reduce_camera_motion,
		"#view reduce off disables Reduce camera movement")
	check(app.camera_controller.effective_high_moving() == TravelZoom.HIGH_LITTLE
		and app.camera_controller.effective_walk_camera() == &"normal"
		and app.travel_zoom.high_mode == TravelZoom.HIGH_LITTLE
		and app.combat_camera.framing_enabled
		and app.combat_camera.shake_enabled
		and app.rig.pace_smooth_enabled,
		"turning Reduce camera movement off restores saved preferences and motion features")
	check(app.input_controller.view("reduce maybe") == "on or off", "#view reduce rejects invalid argument")
	app.camera_controller.load_settings({"reduce_camera_motion": true})
	check(app.camera_controller.reduce_camera_motion and not app.combat_camera.framing_enabled and not app.combat_camera.shake_enabled,
		"load_settings restores reduce_camera_motion and applies it")
	app.camera_controller.load_settings({})
	print("View modes smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
