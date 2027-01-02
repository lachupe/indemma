# tier: fast
extends "res://tests/test_support.gd"

# The figure's carried light (FIX.844; the user, 2026-12-03: "So nit render the lantern on a figure in real game, may be
# unless char is holding a lantern for real. Other light sources are magic staff, red ruby (on belt for example)").
# Rules any equipment satisfies (CarriedLight.of(), EntityView.set_carried_light()):
# - nothing used as light, held as a light or worn on the belt as one: no light drawn (a dagger held, a pouch on the belt);
# - it glows only while MUME's words say it gives light (ItemClassifier.light_of(): lit, a ruby's aura; covered, snuffed, out
#   of oil: drawn dark where it is; the user: "And chars light may be on the belt, but covered, snuff, out of oil etc");
# - the room's light is the prompt's symbol alone (MapLighting.lantern_need(); the user: "The symbol in the promot is the truth");
# - MUME's light slot draws what the item is: a lantern, a torch, a staff whose head glows, a gem glowing in its colour;
# - a light on the belt hangs at the hips, one in the hand in the hand;
# - one carried light at a time: a new listing replaces it, an empty one takes it away, and a new body keeps it.
#
#   ./run.sh --headless --script tests/carried_light_smoke.gd

const CarriedLight = preload("res://src/runtime/bodies/carried_light.gd")
const BODY: String = "res://assets/creatures/meshy/Man_Ranger_Male_Meshy.glb"

func _initialize() -> void: call_deferred("run")

func carried(view: EntityView) -> Array[Node]:
	return view.find_children(EntityView.BodyProps.CARRIED_MOUNT, "", true, false)

func check_lantern_warmth(lighting: MapLighting, lantern: Dictionary, other_lights: Array[Dictionary]) -> void:
	var key: String = "%s/light_lantern_warmth" % GraphicsSettings.SECTION
	var saved: Variant = ProjectSettings.get_setting(key, null)
	var original: Color = CarriedLight.LANTERN_LIGHT.srgb_to_linear()
	var energy: float = lighting.lantern.light_energy
	var reach: float = lighting.lantern.omni_range
	CarriedLight.apply_to(lighting, CarriedLight.TRIAL)
	for warmth: float in [0.0, 0.15, 0.5, 1.0]:
		check(GraphicsSettings.set_live_lighting("lantern_warmth", warmth), "apply lantern warmth through live settings")
		lighting.refresh_lighting()
		var shown: Color = lighting.lantern.light_color
		var linear: Color = shown.srgb_to_linear()
		check(is_equal_approx(linear.get_luminance(), original.get_luminance())
			and is_equal_approx(linear.r - linear.b, warmth * (original.r - original.b)), "live lantern warmth preserves luminance and scales amber")
		check(lighting.lantern.light_energy == energy and lighting.lantern.omni_range == reach, "lantern warmth keeps energy and reach")
		for source: Dictionary in other_lights:
			CarriedLight.apply_to(lighting, source)
			check(lighting.lantern.light_color == CarriedLight.light_color(source), "other light keeps its own colour")
		CarriedLight.apply_to(lighting, lantern)
		check(lighting.lantern.light_color == shown, "equipment lantern matches trial after a source switch")
	check(lighting.lantern.light_color == CarriedLight.LANTERN_LIGHT, "Classic restores the exact original amber")
	CarriedLight.apply_to(lighting, {})
	var fallback: Color = lighting.lantern.light_color
	CarriedLight.apply_to(lighting, CarriedLight.look("lantern", {"kind": "lantern"}, "belt", false))
	check(GraphicsSettings.set_live_lighting("lantern_warmth", 0.0), "select Neutral with the lantern unlit")
	lighting.refresh_lighting()
	check(lighting.lantern.light_color == fallback, "an unlit lantern keeps the prompt fallback")
	ProjectSettings.set_setting(key, saved)
	lighting.refresh_lighting()

func run() -> void:
	var sorter := ItemClassifier.new()
	check(CarriedLight.of([], sorter).is_empty(), "no equipment: no light")
	check(CarriedLight.of([{"name": "a long dagger", "slot": "held"}, {"name": "a leather pouch", "slot": "belt"}], sorter).is_empty(),
			"a dagger held and a pouch on the belt: no light")
	var lantern: Dictionary = CarriedLight.of([{"name": "a brass lantern", "slot": "light"}], sorter)
	check(lantern.get("kind") == "light" and lantern["params"]["style"] == "lantern", "used as light, a lantern: a lantern (%s)" % lantern)
	var torch: Dictionary = CarriedLight.of([{"name": "a wooden torch", "slot": "held"}], sorter)
	check(torch.get("kind") == "light" and torch["params"]["style"] == "torch", "a torch held: a torch (%s)" % torch)
	var staff: Dictionary = CarriedLight.of([{"name": "a gnarled magic staff", "slot": "light"}], sorter)
	check(staff.get("kind") == "staff" and staff["params"].get("glow") is Color, "used as light, a staff: its head glows (%s)" % staff)
	var ruby: Dictionary = CarriedLight.of([{"name": "a red ruby", "slot": "light"}], sorter)
	var red: Color = ruby["params"].get("tint", Color.WHITE)
	check(ruby["params"]["style"] == "gem" and red.r > 0.8 and red.g < 0.4, "used as light, a red ruby: a red gem (%s)" % ruby)
	var belt: Dictionary = CarriedLight.of([{"name": "a brass lantern", "slot": "belt"}], sorter)
	check(belt["params"].get("at") == "belt", "a lantern on the belt hangs at the belt (%s)" % belt)
	var lit_torch: Dictionary = CarriedLight.of([{"name": "a wooden torch", "slot": "held", "flags": ["it is lit"]}], sorter)
	var torch_c: Color = CarriedLight.light_color(lit_torch)
	var ruby_c: Color = CarriedLight.light_color(ruby)
	var staff_c: Color = CarriedLight.light_color(staff)
	check(torch_c.r > 0.9 and torch_c.g > 0.5 and torch_c.b < 0.4, "carried lit torch tints lantern warm fiery orange: %s" % torch_c)
	check(CarriedLight.light_color(torch).r < 0.0, "unlit carried torch returns default sentinel color")
	check(ruby_c.r > 0.9 and ruby_c.g < 0.55 and ruby_c.b < 0.5, "carried red ruby tints lantern ruby red: %s" % ruby_c)
	check(staff_c.b > staff_c.r, "carried magic staff tints lantern cool arcane blue: %s" % staff_c)
	check(CarriedLight.light_color({}).r < 0.0, "no carried light returns default sentinel color")
	var glow_mat: StandardMaterial3D = EntityView.BodyProps.material(Color(1.0, 0.22, 0.18), true)
	check(glow_mat.shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED and glow_mat.emission_enabled and glow_mat.emission_energy_multiplier > 1.5,
		"glowing carried light material emits real HDR glow instead of unshaded clamping")
	# MUME's words on its light sources (the census of the kept logs, <storage>/cities-icons/fix844-light-study.md): lit, unlit
	# (snuffed, out of oil), covered; a red ruby on the belt lights by its glowing aura; a staff held and lit.
	var lines: Array = [
		[{"name": "a lantern", "slot": "belt", "flags": ["it is lit"]}, "light", true],
		[{"name": "a lit lantern", "slot": "belt", "flags": []}, "light", true],
		[{"name": "a lantern", "slot": "belt", "flags": []}, "light", false],
		[{"name": "a lit, covered lantern", "slot": "belt", "flags": []}, "light", false],
		[{"name": "a red ruby", "slot": "belt", "flags": ["it has a soft glowing aura"]}, "light", true],
		[{"name": "a red ruby", "slot": "belt", "flags": ["it glows blue", "it has a soft glowing aura, but is covered"]}, "light", false],
		[{"name": "a torch", "slot": "held", "flags": ["it is lit"]}, "light", true],
		[{"name": "a bejewelled oak staff", "slot": "held", "flags": ["it is lit"]}, "staff", true],
	]
	for line: Array in lines:
		var item: Dictionary = line[0]
		var got: Dictionary = CarriedLight.of([item], sorter)
		check(got.get("kind") == line[1] and TypedRead.flag(TypedRead.dict(got, "params"), "lit", true) == bool(line[2]),
				"%s %s: %s, %s (%s)" % [item["name"], item["flags"], line[1], "lit" if line[2] else "dark", got])
	check(CarriedLight.of([{"name": "a red ruby", "slot": "belt", "flags": ["it glows blue"]}], sorter).is_empty(),
			"a ruby with no light of its own (only the magic's blue): no light")
	var both: Dictionary = CarriedLight.of([{"name": "a lantern", "slot": "belt", "flags": []}, {"name": "a torch", "slot": "held", "flags": ["it is lit"]}], sorter)
	check(both["params"]["style"] == "torch", "a lit torch held before an unlit lantern on the belt (%s)" % both)
	# The room's light is the prompt's symbol alone, whoever carries the light, the trial's lantern on or not.
	var lighting := MapLighting.new()
	root.add_child(lighting)
	check_lantern_warmth(lighting, lantern, [lit_torch, ruby, staff, {"kind": "staff", "params": {"glow": CarriedLight.LANTERN_LIGHT}}])
	lighting.weather = WeatherState.new()
	root.add_child(lighting.weather)
	lighting.set_hour("daylight", 0.0)
	check(lighting.lantern_need() == 1.0, "no symbol yet (offline): lit")
	for pair: Array in [["artificial", 1.0], ["dark", 0.0], ["moon", 0.25], ["sun", 0.7]]:
		lighting.weather.light = str(pair[0])
		check(is_equal_approx(lighting.lantern_need(), float(pair[1])), "the symbol %s at night: %s (%s)" % [pair[0], pair[1], lighting.lantern_need()])
	lighting.set_hour("daylight", 1.0)
	lighting.weather.light = "sun"
	check(lighting.lantern_need() == 0.0, "the sun by day: no light needed")
	lighting.weather.free()
	lighting.free()
	var view := EntityView.new()
	root.add_child(view)
	view.configure_creature({"model": BODY, "height": 1.8}, "")
	view.set_carried_light(CarriedLight.TRIAL)
	check(carried(view).size() == 1, "the trial's lantern stands before any listing")
	view.set_carried_light(ruby)
	check(carried(view).size() == 1, "a listing replaces it: one carried light")
	view.rebody({"model": BODY, "height": 1.8}, "")
	check(carried(view).size() == 1, "a new body keeps the carried light")
	var torch_look: Dictionary = CarriedLight.of([{"name": "a wooden torch", "slot": "held", "flags": ["it is lit"]}], sorter)
	var lantern_look: Dictionary = CarriedLight.of([{"name": "a brass lantern", "slot": "light"}], sorter)
	var belt_torch: Dictionary = CarriedLight.of([{"name": "a wooden torch", "slot": "belt", "flags": ["it is lit"]}], sorter)
	view.set_carried_light({})
	check(view.animator.current_animation == str(view.clips.get("idle")), "standing with nothing in hand: the plain idle")
	view.set_carried_light(torch_look)
	check(view.clips.has("idle_torch") and view.animator.current_animation == str(view.clips["idle_torch"]),
			"a torch in the hand: the library's torch-holding idle, the arm raised (%s)" % view.animator.current_animation)
	check(view.animator.get_animation(str(view.clips["idle_torch"])).loop_mode == Animation.LOOP_LINEAR, "the torch idle loops")
	view.water = "swim"
	view.replay_pose()
	check(not view.clips.has("swim_idle") or view.animator.current_animation == str(view.clips["swim_idle"]), "a torch-bearer in deep water still treads water: %s" % view.animator.current_animation)
	view.water = ""
	view.replay_pose()
	view.set_carried_light(lantern_look)
	check(view.animator.current_animation == str(view.clips.get("idle")), "a lantern hangs from the hand: the plain idle")
	view.set_carried_light(belt_torch)
	check(view.animator.current_animation == str(view.clips.get("idle")), "a torch on the belt: the plain idle")
	view.set_carried_light(torch_look)
	for frame: int in range(40):
		await process_frame
	var hips: int = view.skeleton.find_bone("Hips")
	var hips_at: Vector3 = (view.skeleton.global_transform * view.skeleton.get_bone_global_pose(hips)).origin
	var prop: Node3D = carried(view)[0].get_child(0)
	var flame: Vector3 = prop.global_transform * Vector3(0.0, view.figure_height() * 0.17, 0.0)
	check(prop.visible and flame.y > hips_at.y + view.figure_height() * 0.2,
			"the torch's head is well above the hips, not at the thigh (flame %s, hips %s)" % [flame, hips_at])
	view.set_carried_light({})
	check(view.animator.current_animation == str(view.clips.get("idle")), "the torch put away: the plain idle again")
	view.set_carried_light(CarriedLight.of([{"name": "a long dagger", "slot": "held"}], sorter))
	check(carried(view).is_empty() or carried(view).all(func(n: Node) -> bool: return n.is_queued_for_deletion()),
			"a listing with no light: none drawn")
	view.free()
	end_test(0)
