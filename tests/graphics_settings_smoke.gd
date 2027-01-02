# tier: fast
extends "res://tests/test_support.gd"

const SKULL_POLE: String = "res://assets/props/meshy-singles-c/Deathtrap_Skull_Pole.glb"
const RETIRED_CLOUDS_KEY: String = "sky_clouds"

var PATH: String = test_path("graphics-settings-smoke.cfg")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var fps_own: int = Engine.max_fps
	var scale_own: float = root.scaling_3d_scale
	var mode_own: Viewport.Scaling3DMode = root.scaling_3d_mode
	var edges_own: Viewport.ScreenSpaceAA = root.screen_space_aa
	var debanding_own: bool = root.use_debanding
	check_round_trips()
	check_presets()
	check_command_line()
	check_readers()
	check_cascades()
	check_anti_aliasing()
	check_dim()
	check_follow()
	check_sizes()
	check_warm_scope()
	await check_menu()
	Engine.max_fps = fps_own
	root.scaling_3d_scale = scale_own
	root.scaling_3d_mode = mode_own
	root.screen_space_aa = edges_own
	root.use_debanding = debanding_own
	for key: String in [GraphicsSettings.PROPS_KEY, GraphicsSettings.TREES_KEY, GraphicsSettings.TREE_SHADOWS_KEY,
			GraphicsSettings.CASCADES_KEY, GraphicsSettings.ANTI_ALIASING_KEY, GraphicsSettings.DIM_KEY]:
		ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, key], null)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	print("graphics_settings_smoke: %s (%d checks)" % ["FAIL" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

func check_round_trips() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	check(GraphicsSettings.warm_up_in(PATH) == "on" and GraphicsSettings.shadows_in(PATH)
		and GraphicsSettings.prop_detail_in(PATH) == "normal" and GraphicsSettings.tree_kit_in(PATH) == ""
		and GraphicsSettings.window_mode_in(PATH) == "windowed" and GraphicsSettings.window_size_in(PATH) == Vector2i.ZERO,
		"with nothing stored: warm-up on, shadows on, props normal, trees the trial's own, windowed, no size")
	var legacy := ConfigFile.new()
	legacy.set_value("indemma", "character_textures", "low")
	legacy.save(PATH)
	check(GraphicsSettings.model_textures_in(PATH) == "low", "previous character texture preference is retained")
	check(GraphicsSettings.write_model_textures("high", PATH) and GraphicsSettings.model_textures_in(PATH) == "high",
		"the new model texture preference overrides the legacy one")
	check(RendererChoice.write("mobile", PATH), "the renderer is written")
	check(RendererChoice.write_fps(60, PATH), "the frame cap is written")
	check(RendererChoice.write_scale(0.67, PATH), "the render scale is written")
	for word: String in GraphicsSettings.WARM_CHOICES:
		check(GraphicsSettings.write_warm_up(word, PATH) and GraphicsSettings.warm_up_in(PATH) == word, "warm-up %s round-trips" % word)
	check(not GraphicsSettings.write_warm_up("maybe", PATH), "a warm-up word not offered is refused")
	GraphicsSettings.forget(GraphicsSettings.WARM_KEY, PATH)
	GraphicsSettings.store("warm_up", "off", PATH)
	check(GraphicsSettings.warm_up_in(PATH) == "on", "an off an older version stored by itself no longer counts")
	GraphicsSettings.forget("warm_up", PATH)
	GraphicsSettings.write_warm_up("off", PATH)
	check(GraphicsSettings.model_textures_in(PATH) == "high", "model textures default to 1024 px")
	for word: String in GraphicsSettings.TEXTURE_CHOICES:
		check(GraphicsSettings.write_model_textures(word, PATH) and GraphicsSettings.model_textures_in(PATH) == word,
			"model textures %s round-trip" % word)
	check(not GraphicsSettings.write_model_textures("ultra", PATH), "unknown model texture quality is refused")
	check(GraphicsSettings.character_textures_in(PATH) == "medium", "character textures default to Medium (FEAT.102)")
	for word: String in GraphicsSettings.CHARACTER_TEXTURE_CHOICES:
		check(GraphicsSettings.write_character_textures(word, PATH) and GraphicsSettings.character_textures_in(PATH) == word,
			"character textures %s round-trip" % word)
	check(not GraphicsSettings.write_character_textures("ultra", PATH), "an unknown character texture tier is refused")
	check(not GraphicsSettings.full_textures_in(PATH), "full-quality textures default to off (FEAT.148)")
	check(GraphicsSettings.write_full_textures(true, PATH) and GraphicsSettings.full_textures_in(PATH), "and read back on")
	check(GraphicsSettings.write_full_textures(false, PATH) and not GraphicsSettings.full_textures_in(PATH), "and off again")
	for on: bool in [false, true]:
		check(GraphicsSettings.write_shadows(on, PATH) and GraphicsSettings.shadows_in(PATH) == on, "shadows %s round-trip" % on)
	for word: String in GraphicsSettings.PROP_CHOICES:
		check(GraphicsSettings.write_prop_detail(word, PATH) and GraphicsSettings.prop_detail_in(PATH) == word, "props %s round-trip" % word)
	for word: String in GraphicsSettings.TREE_CHOICES:
		check(GraphicsSettings.write_tree_kit(word, PATH) and GraphicsSettings.tree_kit_in(PATH) == word, "trees %s round-trip" % word)
	check(not GraphicsSettings.write_tree_kit("classic", PATH) and not GraphicsSettings.write_tree_kit("2k", PATH),
		"the words of before PERF.35 are no longer written")
	for word: String in GraphicsSettings.TREE_SHADOW_CHOICES:
		check(GraphicsSettings.write_tree_shadows(word, PATH) and GraphicsSettings.tree_shadows_in(PATH) == word,
			"tree shadows %s round-trip" % word)
	check(not GraphicsSettings.write_tree_shadows("some", PATH), "a tree shadows word not offered is refused")
	check(GraphicsSettings.cascades_in(PATH) == GraphicsSettings.CASCADES_DEFAULT, "nothing stored: the sun's shadow in 4 cascades")
	for count: int in GraphicsSettings.CASCADE_CHOICES:
		check(GraphicsSettings.write_cascades(count, PATH) and GraphicsSettings.cascades_in(PATH) == count, "%d cascades round-trip" % count)
	check(not GraphicsSettings.write_cascades(3, PATH), "a cascade count not offered is refused")
	check(GraphicsSettings.dim_fps_in(PATH) == UnseenWindow.DIM_FPS, "nothing stored: an unused window dimmed to 10 fps")
	for fps: int in GraphicsSettings.DIM_CHOICES:
		check(GraphicsSettings.write_dim_fps(fps, PATH) and GraphicsSettings.dim_fps_in(PATH) == fps, "dim %d round-trips" % fps)
	check(not GraphicsSettings.write_dim_fps(5, PATH), "a dim rate not offered is refused")
	check_tree_words_before()
	for word: String in GraphicsSettings.WINDOW_CHOICES:
		check(GraphicsSettings.write_window(word, Vector2i.ZERO, PATH) and GraphicsSettings.window_mode_in(PATH) == word,
			"window %s round-trips" % word)
	check(GraphicsSettings.write_window("windowed", Vector2i(1600, 900), PATH)
		and GraphicsSettings.window_size_in(PATH) == Vector2i(1600, 900), "the window size round-trips")
	var file := ConfigFile.new()
	file.load(PATH)
	check(int(file.get_value("display", "window/size/mode", -1)) == Window.MODE_WINDOWED
		and int(file.get_value("display", "window/size/window_width_override", 0)) == 1600,
		"the window is kept as the engine's own settings, read before the window opens")
	check(GraphicsSettings.write_window("borderless", Vector2i.ZERO, PATH)
		and GraphicsSettings.window_size_in(PATH) == Vector2i(1600, 900),
		"borderless kept, the windowed size beside it")
	file.load(PATH)
	check(int(file.get_value("display", "window/size/mode", -1)) == Window.MODE_FULLSCREEN, "borderless is the engine's MODE_FULLSCREEN")
	check(RendererChoice.configured_in(PATH) == "mobile" and RendererChoice.fps_in(PATH) == 60
		and is_equal_approx(RendererChoice.scale_in(PATH), 0.67) and GraphicsSettings.warm_up_in(PATH) == "off"
		and GraphicsSettings.shadows_in(PATH) and GraphicsSettings.prop_detail_in(PATH) == "far"
		and GraphicsSettings.tree_kit_in(PATH) == "full" and GraphicsSettings.tree_shadows_in(PATH) == "all",
		"every row kept beside the others in the one file")
	check(not GraphicsSettings.write_window("maximised", Vector2i.ZERO, PATH), "a window word not offered is refused")

func check_tree_words_before() -> void:
	var old: String = test_path("graphics-settings-before.cfg")
	for row: Array in [["2k", true, "full", "all", "full"], ["high", true, "full", "all", "full"],
			["classic", false, "light", "off", "laptop"]]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(old))
		var file := ConfigFile.new()
		var preset: Dictionary = GraphicsSettings.PRESETS[str(row[4])]
		file.set_value(GraphicsSettings.SECTION, GraphicsSettings.TREES_KEY, row[0])
		file.set_value(GraphicsSettings.SECTION, GraphicsSettings.SHADOWS_KEY, row[1])
		file.set_value(GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY, preset["props"])
		file.save(old)
		RendererChoice.write_fps(int(preset["fps"]), old)
		RendererChoice.write_scale(float(preset["scale"]), old)
		check(GraphicsSettings.tree_kit_in(old) == row[2] and GraphicsSettings.tree_shadows_in(old) == row[3],
			"a stored %s reads as trees %s, tree shadows %s" % [row[0], GraphicsSettings.tree_kit_in(old), GraphicsSettings.tree_shadows_in(old)])
		check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(old)) == row[4], "and its preset still reads %s" % row[4])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(old))
	check(GraphicsSettings.tree_word("2k") == "full" and GraphicsSettings.tree_word("high") == "full" and GraphicsSettings.tree_word("classic") == "light"
		and GraphicsSettings.tree_word("odd") == "", "2k and high read as full, classic as light, an unknown word as none")

func check_presets() -> void:
	check(GraphicsSettings.PRESETS.keys() == ["minimum", "laptop", "balanced", "full"], "four presets: Minimum, Laptop, Balanced, Full")
	check_minimum_is_lowest()
	check(GraphicsSettings.PRESETS.values().all(func(each: Dictionary) -> bool: return float(each["scale"]) in RendererChoice.SCALE_CHOICES),
		"every preset's render scale is a row of the picker (FIX.591)")
	check(GraphicsSettings.PRESETS["laptop"] == {"scale": 0.7, "fps": 30, "shadows": false, "props": "near", "trees": "light",
		"tree_shadows": "off", "land": "on", "land_mesh": "2", "fine": false, "water": "plain", "house_detail": "low",
		"atmosphere": "classic", "cascades": 2, "anti_aliasing": "auto", "model_textures": "low", "character_textures": "medium",
		"full_textures": false, "dynamic_scale": true},
		"Laptop: 70 %, 30 fps, no shadows, props near, the light level, no tree shadows, land on, land mesh 2x2, no fine ground, plain water, low house detail, classic atmosphere, 2 cascades, low model textures, dynamic scale on, room memory follows the RAM budget")
	check(GraphicsSettings.store_preset("laptop", PATH), "laptop preset stored for dynamic scale check")
	check(GraphicsSettings.dynamic_scale_in(PATH) and GraphicsSettings.land_mesh_in(PATH) == "2" and GraphicsSettings.model_textures_in(PATH) == "low",
		"Laptop preset enables dynamic_scale, 2x2 land mesh and low model textures")
	GraphicsSettings.write_model_textures("high", PATH)
	check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(PATH)) == "custom", "raising model_textures after Laptop reads Custom")
	check(GraphicsSettings.store_preset("balanced", PATH), "balanced preset stored after laptop")
	check(not GraphicsSettings.dynamic_scale_in(PATH) and GraphicsSettings.land_mesh_in(PATH) == "adaptive"
		and GraphicsSettings.model_textures_in(PATH) == "medium",
		"switching from Laptop to Balanced resets dynamic_scale and land_mesh and selects Medium models")
	check(GraphicsSettings.PRESETS["balanced"] == {"scale": 0.75, "fps": 60, "shadows": true, "props": "normal", "trees": "full",
		"tree_shadows": "near", "land": "on", "fine": true, "water": "low", "house_detail": "medium", "atmosphere": "enhanced",
		"cascades": 2, "anti_aliasing": "auto", "model_textures": "medium", "character_textures": "medium", "full_textures": false},
		"Balanced: 75 %, 60 fps, shadows, props normal, the full level, tree shadows near, land on, fine ground, water low, medium house detail, enhanced atmosphere, 2 cascades")
	check(GraphicsSettings.PRESETS["full"] == {"scale": 1.0, "fps": 0, "shadows": true, "props": "far", "trees": "full",
		"tree_shadows": "all", "land": "on", "fine": true, "water": "high", "house_detail": "high", "atmosphere": "enhanced",
		"cascades": 4, "anti_aliasing": "auto", "model_textures": "high", "character_textures": "medium", "full_textures": false},
		"Full: 100 %, no cap, shadows, props far, trees 2k, every tree's shadow, land on, fine ground, water high, high house detail, enhanced atmosphere, 4 cascades")
	for name: String in GraphicsSettings.PRESETS:
		GraphicsSettings.write_full_textures(true, PATH)
		GraphicsSettings.write_character_textures("low", PATH)
		check(GraphicsSettings.store_preset(name, PATH), "%s is written" % name)
		var rows: Dictionary = GraphicsSettings.preset_rows(PATH)
		var tier: String = {"minimum": "minimum", "laptop": "low", "balanced": "medium", "full": "high"}[name]
		check(rows["model_textures"] == tier and rows["character_textures"] == "medium" and not rows["full_textures"], "%s resets every texture selection" % name)
		var preset: Dictionary = GraphicsSettings.PRESETS[name]
		check(is_equal_approx(float(rows["scale"]), float(preset["scale"])) and rows["fps"] == preset["fps"]
			and rows["shadows"] == preset["shadows"] and rows["props"] == preset["props"] and rows["trees"] == preset["trees"]
			and rows["tree_shadows"] == preset["tree_shadows"] and rows["land"] == preset["land"] and rows["fine"] == preset["fine"]
			and rows["water"] == preset["water"] and rows["house_detail"] == preset["house_detail"] and rows["atmosphere"] == preset["atmosphere"]
			and rows["cascades"] == preset["cascades"]
			and rows["anti_aliasing"] == preset["anti_aliasing"],
			"%s sets its rows: %s" % [name, str(rows)])
		check(GraphicsSettings.preset_of(rows) == name, "and the rows read as %s" % name)
		check(GraphicsSettings.store(RETIRED_CLOUDS_KEY, "volumetric", PATH) and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(PATH)) == name,
			"FEAT.723: a file still holding the retired sky clouds word reads as %s; nothing reads that word" % name)
	GraphicsSettings.write_prop_detail("near", PATH)
	check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(PATH)) == "custom", "a row changed after Full reads Custom")
	for row: Array in [["trees", "light"], ["tree_shadows", "all"], ["fine", false], ["water", "high"],
			["house_detail", "high"], ["cascades", 4], ["anti_aliasing", "fxaa"]]:
		GraphicsSettings.store_preset("balanced", PATH)
		if row[0] == "cascades":
			GraphicsSettings.write_cascades(int(row[1]), PATH)
		elif row[0] == "anti_aliasing":
			GraphicsSettings.write_anti_aliasing(str(row[1]), PATH)
		elif row[0] == "trees":
			GraphicsSettings.write_tree_kit(str(row[1]), PATH)
		elif row[0] == "fine":
			GraphicsSettings.write_ground_fine(bool(row[1]), PATH)
		elif row[0] == "water":
			GraphicsSettings.write_water(str(row[1]), PATH)
		elif row[0] == "house_detail":
			GraphicsSettings.write_house_detail(str(row[1]), PATH)
		else:
			GraphicsSettings.write_tree_shadows(str(row[1]), PATH)
		check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(PATH)) == "custom", "%s changed after Balanced reads Custom" % row[0])
	check(RendererChoice.configured_in(PATH) == "mobile" and GraphicsSettings.warm_up_in(PATH) == "off",
		"a preset leaves the renderer and the warm-up alone")

func check_minimum_is_lowest() -> void:
	var minimum: Dictionary = GraphicsSettings.PRESETS["minimum"]
	for name: String in GraphicsSettings.PRESETS:
		if name == "minimum":
			continue
		var other: Dictionary = GraphicsSettings.PRESETS[name]
		check(float(minimum["scale"]) <= float(other["scale"]) and RendererChoice.SCALE_CHOICES.min() >= float(minimum["scale"]),
			"Minimum's render scale is not above %s's, and is the lowest the picker offers" % name)
		check(int(minimum["fps"]) > 0 and (int(other["fps"]) == 0 or int(minimum["fps"]) <= int(other["fps"])), "Minimum's frame cap is not above %s's" % name)
		check(not bool(minimum["shadows"]) and not bool(minimum["fine"]), "Minimum draws no shadows and no fine ground")
		check(GraphicsSettings.PROP_CHOICES.find(minimum["props"]) <= GraphicsSettings.PROP_CHOICES.find(other["props"]),
			"Minimum's props are not above %s's" % name)
		check(GraphicsSettings.TREE_CHOICES.find(minimum["trees"]) <= GraphicsSettings.TREE_CHOICES.find(other["trees"]),
			"Minimum's trees are not above %s's" % name)
		check(GraphicsSettings.TREE_SHADOW_CHOICES.find(minimum["tree_shadows"]) <= GraphicsSettings.TREE_SHADOW_CHOICES.find(other["tree_shadows"]),
			"Minimum's tree shadows are not above %s's" % name)
		check(GraphicsSettings.LAND_DETAIL_CHOICES.find(minimum["land"]) <= GraphicsSettings.LAND_DETAIL_CHOICES.find(other["land"]),
			"Minimum's land detail is not above %s's" % name)
		check(GraphicsSettings.WATER_CHOICES.find(minimum["water"]) <= GraphicsSettings.WATER_CHOICES.find(other["water"]),
			"Minimum's water is not above %s's" % name)
		check(int(minimum["cascades"]) <= int(other["cascades"]), "Minimum's cascades are not above %s's" % name)
		check(minimum["anti_aliasing"] == "off", "Minimum smooths no edges")
	check(minimum["land"] == GraphicsSettings.LAND_DETAIL_CHOICES[0] and not minimum.has("warm_up")
		and minimum["model_textures"] == GraphicsSettings.TEXTURE_CHOICES.back() and minimum["character_textures"] == "medium"
		and minimum["full_textures"] == false, "Minimum has land detail off, Minimum models and Medium characters, and leaves the warm-up alone (PERF.132)")
	check(GraphicsSettings.PRESET_NAMES.has("minimum") and GraphicsSettings.PRESETS.keys().all(func(each: String) -> bool: return GraphicsSettings.PRESET_NAMES.has(each)),
		"every preset has its name for the dialog")
	GraphicsSettings.store_preset("minimum", PATH)
	GraphicsSettings.write_model_textures("high", PATH)
	check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(PATH)) == "custom", "a start row raised after Minimum reads Custom")

func check_command_line() -> void:
	check(not ShaderWarmup.decided("off", "on") and ShaderWarmup.decided("on", "off"),
		"--warm-up= on the command line wins over the stored setting")
	check(ShaderWarmup.decided("", "on") and not ShaderWarmup.decided("", "off"), "the stored on or off otherwise")
	RendererChoice.write_scale(0.75, PATH)
	check(is_equal_approx(RendererChoice.scale_for_run(PackedStringArray(["--render-scale=0.5"]), PATH), 0.5),
		"--render-scale= on the command line wins over the stored scale")
	check(is_equal_approx(RendererChoice.scale_for_run(PackedStringArray(), PATH), 0.75), "the stored scale otherwise")

func check_readers() -> void:
	var props: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY]
	var trees: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.TREES_KEY]
	ProjectSettings.set_setting(props, "near")
	var near: float = DrawReach.reach_of(PropDetail.PIECE)
	ProjectSettings.set_setting(props, null)
	var normal: float = DrawReach.reach_of(PropDetail.PIECE)
	ProjectSettings.set_setting(props, "far")
	var far: float = DrawReach.reach_of(PropDetail.PIECE)
	ProjectSettings.set_setting(props, null)
	check(0.0 < near and near < normal and normal < far, "props: a small piece is drawn farther from near to far (%.0f, %.0f, %.0f)" % [near, normal, far])
	var env: String = OS.get_environment(NatureKit.TREE_TRIAL_ENV)
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, "")
	var json: JSON = load(NatureKit.TREE_TRIAL_PATH) as JSON
	check(json != null and bool((json.data as Dictionary).get("on", false)), "the tree trial ships on (PERF.35: the classic trees retired)")
	var own: Array = NatureKit.TREES["tree_broadleaf"]
	for word: String in ["", "full", "light"]:
		ProjectSettings.set_setting(trees, null if word.is_empty() else word)
		var wood: Dictionary = NatureKit.trial_wood("1")
		check(not NatureKit.tree_trial().is_empty() and NatureKit.is_default_wood(wood) and NatureKit.trial_trees("1", 0, own) != own
			and NatureKit.is_kit_tree(str(NatureKit.trial_trees("1", 0, own)[0])),
			"trees %s: a wood outside the hand woods draws the kit's trees (the trial's `default`)" % word)
	var light_models: Dictionary = PropNames.model_set()["light_of"]
	for full: String in ["trees_1119_ancient_giant", "m1121_thicket_dense", "m1121_boulder"]:
		if not NatureKit.has(str(light_models[full])):
			continue
		ProjectSettings.set_setting(trees, "full")
		var full_path: String = NatureKit.path_of(full)
		ProjectSettings.set_setting(trees, "light")
		check(NatureKit.path_of(full) == NatureKit.path_of(str(light_models[full])) and NatureKit.path_of(full) != full_path,
			"trees light: %s is drawn as %s" % [full, light_models[full]])
		check(NatureMeshes.mesh(full) != null and NatureMeshes.mesh(full).resource_path != full_path, "and its mesh is the light one's once the level moved")
	ProjectSettings.set_setting(trees, "full")
	var tussock_path: String = NatureKit.path_of("m1121_tussock")
	ProjectSettings.set_setting(trees, "light")
	check(not tussock_path.is_empty() and NatureKit.path_of("m1121_tussock") == tussock_path and not light_models.has("m1121_tussock"),
		"the tussock keeps its full model on both levels")
	ProjectSettings.set_setting(trees, null)
	ProjectSettings.set_setting(trees, "full")
	var looks: Dictionary = NatureKit.trial_looks()
	check(looks.has("0") and looks.has("1") and looks.has("3") and looks.has("dead"), "the kit's trees by look: %s" % str(looks.keys()))
	var swapped: String = NatureKit.trial_swap(looks, "tree_broadleaf_c", 3)
	check(NatureKit.is_kit_tree(swapped) and swapped == NatureKit.trial_swap(looks, "tree_broadleaf_c", 3),
		"a classic broadleaf is a kit tree, the same for the same pick: %s" % swapped)
	check(NatureKit.is_kit_tree(NatureKit.trial_swap(looks, "tree_conifer_b", 3)) and NatureKit.is_kit_tree(NatureKit.trial_swap(looks, "fir_small", 1))
		and NatureKit.trial_swap(looks, "rock", 1) == "rock", "conifers and firs are kit trees with the kit on (its conifers, FEAT.321), anything else stays")
	check(NatureKit.trial_swap({}, "tree_conifer_b", 3) == "tree_conifer_b" and NatureKit.trial_swap({}, "fir_small", 1) == "fir_small",
		"on the low-poly setting (no looks) conifers and firs stay low poly")
	check(NatureKit.is_kit_tree(NatureKit.trial_swap(looks, "tree_dead", 0)) and NatureKit.is_kit_tree(NatureKit.trial_swap(looks, "tree_mirk_b", 0)),
		"the bare tree and the dark wood's trees too")
	var pool: Array[String] = NatureKit.trial_swap_pool(looks, NatureKit.HEDGE_TREES)
	check(not pool.is_empty() and pool.all(func(piece: String) -> bool: return NatureKit.is_kit_tree(piece)),
		"the hedgerow trees are the kit's: %s" % str(pool))
	var kept: Array[String] = ["fir_small", "tree_broadleaf"]
	var mixed: Array[String] = NatureKit.trial_swap_pool(looks, kept)
	check(mixed.size() > 2 and mixed.all(func(piece: String) -> bool: return NatureKit.is_kit_tree(piece)), "a mixed pool's firs are kit trees too: %s" % str(mixed))
	check(NatureKit.trial_swap_pool({}, kept) == kept, "the trial off: a pool as it is")
	check_tree_shadows()
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, "0")
	check(NatureKit.tree_trial().is_empty() and NatureKit.trial_looks().is_empty()
		and NatureKit.trial_swap(NatureKit.trial_looks(), "tree_broadleaf", 0) == "tree_broadleaf", "INDEMMA_TREE_TRIAL=0: every tree as it was")
	OS.set_environment(NatureKit.TREE_TRIAL_ENV, env)
	ProjectSettings.set_setting(trees, null)
	check(NatureKit.trial_wood_names().size() >= 3 and "Mirkwood" in NatureKit.trial_wood_names() and "Fangorn" in NatureKit.trial_wood_names(),
		"the note's woods: %s" % str(NatureKit.trial_wood_names()))

func check_warm_scope() -> void:
	for preset: String in GraphicsSettings.PRESETS:
		var scope: String = GraphicsSettings.warm_scope_of(preset, {})
		check(scope in FeatureGroups.SCOPES and (scope == preset or (scope == "full" and preset in ["balanced", "full"])),
			"PERF.132: the %s preset warms the %s scope" % [preset, scope])
	check(GraphicsSettings.warm_scope_of("custom", {"ssao": true}) == "laptop"
		and GraphicsSettings.warm_scope_of("custom", {"sdfgi": true}) == "full"
		and GraphicsSettings.warm_scope_of("custom", {}) == "minimum", "a custom start's scope follows its lighting rows")
	for row: String in ["ssao", "ssr", "ssil"]:
		check(FeatureGroups.groups_of({row: true}) == PackedStringArray([FeatureGroups.NORMAL_ROUGHNESS]),
			"%s is the normal-roughness group" % row)
	var laptop: PackedStringArray = FeatureGroups.scope_groups("laptop")
	var full: PackedStringArray = FeatureGroups.scope_groups("full")
	var minimum: PackedStringArray = FeatureGroups.scope_groups("minimum")
	check(not FeatureGroups.SDFGI in laptop and FeatureGroups.SDFGI in full and minimum.is_empty(), "the laptop scope has no SDFGI, the minimum none of the features")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))
	GraphicsSettings.store_preset("minimum", PATH)
	var first: String = GraphicsSettings.warm_scope(PATH)
	GraphicsSettings.store_preset("full", PATH)
	check(first == "minimum" and GraphicsSettings.warm_scope(PATH) == "minimum",
		"the scope is decided once, at the first start, and kept after the preset changes")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PATH))

func check_cascades() -> void:
	var key: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.CASCADES_KEY]
	var sun := DirectionalLight3D.new()
	for row: Array in [[2, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS], [4, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS],
			[3, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS]]:
		ProjectSettings.set_setting(key, row[0])
		MapLighting.lay_cascades(sun, GraphicsSettings.live_cascades())
		check(sun.directional_shadow_mode == row[1], "%d cascades stored: the sun's shadow in mode %d" % [row[0], row[1]])
	ProjectSettings.set_setting(key, null)
	check(GraphicsSettings.live_cascades() == GraphicsSettings.CASCADES_DEFAULT, "nothing stored: 4")
	sun.free()

func check_dim() -> void:
	var key: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.DIM_KEY]
	var low_before: bool = OS.low_processor_usage_mode
	var window := UnseenWindow.new()
	window.ever_focused = true
	window.focused = false
	window.pointer_inside = false
	for row: Array in [[0, 60], [30, 30], [10, 10], [5, 10], [null, 10]]:
		ProjectSettings.set_setting(key, row[0])
		window.seen("check_dim")
		var start: int = Time.get_ticks_usec()
		var drawn: int = 0
		for index: int in range(60):
			window.pace(start + index * 16_667)
			if RenderingServer.render_loop_enabled:
				drawn += 1
		check(absi(drawn - int(row[1])) <= 1 and window.dimmed() == (int(row[1]) < 60),
			"dim %s stored: %d of a second's 60 frames drawn (about %d)" % [row[0], drawn, row[1]])
	ProjectSettings.set_setting(key, 0)
	window.pace(Time.get_ticks_usec())
	ProjectSettings.set_setting(key, null)
	check(RenderingServer.render_loop_enabled and OS.low_processor_usage_mode == low_before, "every frame drawn again after the dim checks")
	window.free()

func check_tree_shadows() -> void:
	var key: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.TREE_SHADOWS_KEY]
	var shadows: String = "%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.SHADOWS_KEY]
	var shadows_own: Variant = ProjectSettings.get_setting(shadows, null)
	ProjectSettings.set_setting(key, null)
	ProjectSettings.set_setting(shadows, true)
	check(GraphicsSettings.live_tree_shadows() == "all", "nothing stored: every tree's shadow")
	ProjectSettings.set_setting(shadows, false)
	check(GraphicsSettings.live_tree_shadows() == "off", "nothing stored, Shadows off: none")
	ProjectSettings.set_setting(shadows, shadows_own)
	var material := StandardMaterial3D.new()
	var near: float = DrawReach.camera_range(DrawReach.TREE_SHADOW_NEAR)
	for word: String in GraphicsSettings.TREE_SHADOW_CHOICES:
		ProjectSettings.set_setting(key, word)
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = MultiMesh.new()
		batch.material_override = material
		DrawReach.tree(batch)
		var twin := batch.get_node_or_null(DrawReach.TREE_SHADOW_TWIN) as MultiMeshInstance3D
		var shadow_twin: bool = twin != null and twin.multimesh == batch.multimesh and twin.material_override == material \
			and twin.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		match word:
			"off":
				check(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and twin == null, "tree shadows off: none")
			"all":
				check(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON and twin == null, "tree shadows all: its own")
			"near":
				check(batch.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and shadow_twin
					and is_equal_approx(twin.visibility_range_end, near),
					"tree shadows near: a shadow-only twin to %d m from the camera" % roundi(near))
		batch.free()
	ProjectSettings.set_setting(key, "near")
	var lone := MeshInstance3D.new()
	lone.mesh = BoxMesh.new()
	DrawReach.within(lone, 5.0)
	DrawReach.tree(lone)
	var lone_twin := lone.get_node_or_null(DrawReach.TREE_SHADOW_TWIN) as MeshInstance3D
	check(lone_twin != null and lone_twin.mesh == lone.mesh and is_equal_approx(lone_twin.visibility_range_end, DrawReach.camera_range(5.0)),
		"a lone tree's twin, ending where the tree does when that is nearer")
	lone.free()
	check(NatureKit.is_tree("tree_broadleaf") and NatureKit.is_tree("fir_small") and NatureKit.is_tree("trees_1119_broad_oak")
		and not NatureKit.is_tree("rock") and not NatureKit.is_tree("bush"), "which pieces are trees")
	ProjectSettings.set_setting(key, null)

func check_follow() -> void:
	var eye_own: float = DrawReach.eye()
	var lod_own: float = root.mesh_lod_threshold
	var piece := MeshInstance3D.new()
	var kept := MeshInstance3D.new()
	root.add_child(piece)
	root.add_child(kept)
	DrawReach.small(piece, 0.3)
	DrawReach.no_end(kept)
	var reach: float = DrawReach.reach_of(0.3)
	for distance: float in [DrawReach.eye() + 60.0, 4.0]:
		DrawReach.follow(self, distance)
		check(is_equal_approx(piece.visibility_range_end, reach + DrawReach.hold() * distance) and kept.visibility_range_end == 0.0,
			"zoom to %.0f: a small piece ends %.0f from the camera (%.0f from the body), the kept one nowhere"
			% [distance, piece.visibility_range_end, reach])
	check(is_equal_approx(root.mesh_lod_threshold, DrawReach.lod_pixels()), "the level-of-detail threshold follows the preset")
	var band := MeshInstance3D.new()
	root.add_child(band)
	var laptop: String = GraphicsSettings.PRESETS["laptop"]["props"]
	var full: String = GraphicsSettings.PRESETS["full"]["props"]
	DrawReach.ring(band, 10.0, laptop)
	for distance: float in [DrawReach.eye() + 60.0, 30.0]:
		DrawReach.follow(self, distance)
		check(is_equal_approx(band.visibility_range_end, DrawReach.far_reach(laptop) + 10.0 + distance),
			"zoom to %.0f: a band layer ends %.0f from the camera, its reach from the body kept" % [distance, band.visibility_range_end])
	DrawReach.follow(self, 0.0, true)
	check(is_equal_approx(band.visibility_range_end, DrawReach.far_reach(laptop, true) + 10.0) and DrawReach.in_eyes(),
		"through the eyes a band layer ends at the eyes' reach: %.0f" % band.visibility_range_end)
	DrawReach.follow(self, 0.0, false)
	check(is_equal_approx(band.visibility_range_end, DrawReach.far_reach(laptop) + 10.0), "and back at the body's reach out of them")
	check(DrawReach.far_reach(laptop) < DrawReach.far_reach(full) and DrawReach.far_reach(laptop, true) < DrawReach.far_reach(full, true),
		"the laptop preset draws the forest band less far than Full")
	for word: String in GraphicsSettings.PROP_CHOICES:
		check(DrawReach.far_reach(word, true) <= DrawReach.far_reach(word) and DrawReach.far_reach(word, true) > 0.0,
			"%s: the band's reach through the eyes is no farther than from above" % word)
		check(DrawReach.far_cells(word, true) >= mini(DrawReach.window_cells(word), MapWindow.EYES_REACH) and DrawReach.far_cells(word) >= DrawReach.window_cells(word),
			"%s: the far ring reaches no less far than the window's detail" % word)
		check(DrawReach.far_bias(word) > 0.0 and DrawReach.far_bias(word) <= 1.0, "%s: the far ring's meshes are never drawn finer than their own level" % word)
	check(DrawReach.far_bias(laptop) <= DrawReach.far_bias(full), "the laptop preset draws the far ring no finer than Full")
	var square := Rect2(-40.0, -40.0, 80.0, 80.0)
	var inside := MeshInstance3D.new()
	var outside := MeshInstance3D.new()
	root.add_child(inside)
	root.add_child(outside)
	outside.position = Vector3(200.0, 0.0, 0.0)
	DrawReach.far(inside, 2.0, Rect2(-4.0, -4.0, 8.0, 8.0))
	DrawReach.far(outside, 2.0, Rect2(-4.0, -4.0, 8.0, 8.0))
	for word: String in GraphicsSettings.PROP_CHOICES:
		DrawReach.follow_window(self, square, word)
		check(is_equal_approx(inside.lod_bias, 2.0), "%s: a far ring layer inside the window's square keeps its own level bias" % word)
		check(is_equal_approx(outside.lod_bias, 2.0 * DrawReach.far_bias(word)), "%s: one outside it carries the row's bias: %.2f" % [word, outside.lod_bias])
	var over := Rect2(160.0, -40.0, 80.0, 80.0)
	DrawReach.follow_window(self, over, laptop)
	check(is_equal_approx(outside.lod_bias, 2.0) and is_equal_approx(inside.lod_bias, 2.0 * DrawReach.far_bias(laptop)),
		"the window's square moved over a layer: it is back at its own level bias, the one the square left carries the row's")
	root.remove_child(inside)
	check(is_equal_approx(inside.lod_bias, 2.0), "a layer taken out of the tree is back at its own level bias")
	root.add_child(inside)
	DrawReach.follow_window(self, over, laptop)
	check(is_equal_approx(inside.lod_bias, 2.0 * DrawReach.far_bias(laptop)), "and carries the row's again when it comes back")
	var late := MeshInstance3D.new()
	late.position = Vector3(-200.0, 0.0, 0.0)
	DrawReach.far(late, 1.0, Rect2())
	root.add_child(late)
	DrawReach.follow_window(self, over, laptop)
	check(is_equal_approx(late.lod_bias, DrawReach.far_bias(laptop)), "a far ring layer laid after the square was sent takes the row's bias in the next frame")
	DrawReach.follow_window(self, over, full)
	check(is_equal_approx(inside.lod_bias, 2.0) and is_equal_approx(late.lod_bias, 1.0), "on Full every far ring layer is at its own level bias")
	var full_late := MeshInstance3D.new()
	full_late.position = Vector3(-200.0, 0.0, 0.0)
	DrawReach.far(full_late, 1.5, Rect2())
	root.add_child(full_late)
	DrawReach.follow_window(self, square, full)
	check(full_late.is_in_group(DrawReach.GROUP_FAR_NEW) and is_equal_approx(full_late.lod_bias, 1.5),
		"on Full a step lays nothing: a new layer waits at its own level bias")
	DrawReach.follow_window(self, square, laptop)
	check(not full_late.is_in_group(DrawReach.GROUP_FAR_NEW) and is_equal_approx(full_late.lod_bias, 1.5 * DrawReach.far_bias(laptop)),
		"and takes the row's bias once the preset coarsens it")
	full_late.free()
	inside.free()
	outside.free()
	late.free()
	DrawReach.follow_window(self, Rect2())
	band.free()
	DrawReach.follow(self, eye_own)
	root.mesh_lod_threshold = lod_own
	piece.free()
	kept.free()

func check_sizes() -> void:
	var sizes: Array[Vector2i] = GraphicsSettings.window_sizes(Vector2i(1920, 1080))
	check(sizes[0] == Vector2i(1920, 1080), "the screen's own size first")
	var fit: bool = true
	for size: Vector2i in sizes:
		fit = fit and size.x <= 1920 and size.y <= 1080
	check(fit and sizes.size() > 3 and not Vector2i(2560, 1440) in sizes, "only sizes that fit the screen: %s" % str(sizes))
	var unknown: Array[Vector2i] = GraphicsSettings.window_sizes(Vector2i.ZERO)
	check(unknown.size() == 1 and unknown[0] == GraphicsSettings.PROJECT_SIZE, "the project's own on an unknown screen")

func check_lighting_profiles(dialog: GraphicsDialog) -> void:
	var cfg: String = PATH + ".lighting"
	var saved: String = dialog.path
	dialog.path = cfg
	var env := Environment.new()
	var overrides: Dictionary = {"light_ssao": false, "light_ssr": false, "land_light": "map", "light_sdfgi": true,
		"light_lantern_warmth": 1.0, "light_sdfgi_sky": false, "light_sdfgi_occlusion": false, "light_sdfgi_energy": 1.0, "light_ambient_fill": 0.7}
	var enhanced: Dictionary = GraphicsSettings.lighting_for("enhanced", "forward_plus")
	check(enhanced["lantern_warmth"] == 0.15, "missing lantern warmth defaults to Natural")
	for bad: Variant in ["0.5", true, 0.7, -1.0]:
		check(not GraphicsSettings.write_lighting("lantern_warmth", bad, cfg)
			and GraphicsSettings.store("light_lantern_warmth", bad, cfg)
			and GraphicsSettings.lighting_in(cfg)["lantern_warmth"] == 0.15, "invalid lantern warmth defaults to Natural")
	dialog.refresh()
	for warmth: float in [0.0, 0.15, 0.5, 1.0]:
		dialog.picked("lantern_warmth", dialog.values["lantern_warmth"].find(warmth))
		check(GraphicsSettings.lighting_in(cfg)["lantern_warmth"] == warmth and dialog.selected("lantern_warmth") == warmth, "lantern warmth survives a refresh")
	GraphicsSettings.forget_start_rows(cfg)
	check(GraphicsSettings.lighting_in(cfg)["lantern_warmth"] == 0.15, "reset restores Natural lantern warmth")
	GraphicsSettings.apply_lighting(env, enhanced)
	check(is_equal_approx(env.adjustment_saturation, 1.0), "Enhanced uses neutral world saturation")
	check(env.glow_enabled and env.tonemap_mode == Environment.TONE_MAPPER_AGX and env.ssao_enabled and env.ssr_enabled
		and not env.ssil_enabled and not env.sdfgi_enabled and enhanced["land_light"] == "natural", "Enhanced defaults match the rendered effects")
	var custom: Dictionary = GraphicsSettings.lighting_for("enhanced", "forward_plus", overrides)
	var fill: float = GraphicsSettings.apply_lighting(env, custom)
	check(not env.ssao_enabled and not env.ssr_enabled and env.glow_enabled and env.sdfgi_enabled and not env.sdfgi_use_occlusion
		and not env.sdfgi_read_sky_light and is_equal_approx(env.sdfgi_energy, 1.0) and is_equal_approx(fill, 0.7)
		and custom["land_light"] == "map", "explicit choices override Enhanced independently")
	var classic: Dictionary = GraphicsSettings.lighting_for("classic", "forward_plus", {"light_ssao": true, "light_ssil": true})
	fill = GraphicsSettings.apply_lighting(env, classic)
	var fresh := Environment.new()
	GraphicsSettings.apply_lighting(fresh, classic)
	check(not env.adjustment_enabled and not fresh.adjustment_enabled, "Classic leaves world saturation neutral after switching presets")
	check(env.ssao_enabled and env.ssil_enabled and not env.ssr_enabled and not env.sdfgi_enabled and not env.glow_enabled
		and env.tonemap_mode == Environment.TONE_MAPPER_LINEAR and is_equal_approx(fill, 1.0)
		and is_equal_approx(env.ssao_power, fresh.ssao_power) and is_equal_approx(env.ssao_detail, fresh.ssao_detail),
		"returning to Classic clears Enhanced tuning and restores ambient fill")
	for name: String in GraphicsSettings.PRESETS:
		for key: String in overrides:
			GraphicsSettings.store(key, overrides[key], cfg)
		GraphicsSettings.write_lighting("ssil", true, cfg)
		check(GraphicsSettings.store_preset(name, cfg), "write lighting preset " + name)
		var settings: Dictionary = GraphicsSettings.lighting_in(cfg)
		var high: bool = name in ["balanced", "full"]
		check(settings["ssao"] == high and settings["ssr"] == high and not settings["ssil"] and not settings["sdfgi"]
			and settings["lantern_warmth"] == 0.15 and settings["land_light"] == ("natural" if high else "map") and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(cfg)) == name,
			"preset restores its lighting budget " + name)
		dialog.refresh()
		check(dialog.pickers["cascades"].disabled == (not high) and dialog.pickers["tree_shadows"].disabled == (not high),
			"sun shadows control their dependent rows")
		GraphicsSettings.write_lighting("sdfgi", true, cfg)
		check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(cfg)) == "custom", "world bounce leaves a preset")
	GraphicsSettings.write_lighting("ssil", true, cfg)
	for method: String in ["mobile", "gl_compatibility", "forward_plus"]:
		var settings: Dictionary = GraphicsSettings.lighting_in(cfg, method)
		fill = GraphicsSettings.apply_lighting(env, settings)
		dialog.fill_lighting(method)
		var forward: bool = method == "forward_plus"
		check(not dialog.pickers["lantern_warmth"].disabled and dialog.setting_rows["lantern_warmth"].visible, "lantern warmth available on " + method)
		check(dialog.selected("ssao") == env.ssao_enabled and dialog.selected("ssr") == env.ssr_enabled
			and dialog.selected("sdfgi") == env.sdfgi_enabled and dialog.selected("ssil") == env.ssil_enabled
			and env.ssao_enabled == forward and env.ssil_enabled == forward and env.sdfgi_enabled == forward and env.ssr_enabled == forward
			and dialog.pickers["ssil"].disabled == (not forward) and dialog.setting_rows["ambient_fill"].visible == forward
			and env.glow_enabled == (method != "gl_compatibility") and is_equal_approx(fill, 1.0), "controls match " + method)
	dialog.picked("ssao", dialog.values["ssao"].find(false))
	dialog.picked("land_light", dialog.values["land_light"].find("map"))
	dialog.picked("ssr", dialog.values["ssr"].find(false))
	dialog.refresh()
	check(not dialog.selected("ssao") and not dialog.selected("ssr") and dialog.selected("land_light") == "map"
		and dialog.selected("atmosphere") == "enhanced", "Enhanced preserves individual choices across a refresh")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg))
	dialog.path = saved
	dialog.refresh()

func check_anti_aliasing() -> void:
	var view := SubViewport.new()
	for method: String in ["forward_plus", "mobile"]:
		for word: String in AntiAliasing.MODES:
			AntiAliasing.lay(view, word, method)
			check(int(view.screen_space_aa) == AntiAliasing.MODES[word] and view.msaa_3d == Viewport.MSAA_DISABLED
				and view.use_debanding and AntiAliasing.shown(view) == word,
				"%s on %s is drawn as chosen, with debanding" % [word, method])
		AntiAliasing.lay(view, "msaa", method)
		check(view.msaa_3d == Viewport.MSAA_4X and view.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED
			and view.use_debanding and AntiAliasing.shown(view) == "msaa", "MSAA 4x on %s is drawn as chosen, alone" % method)
		AntiAliasing.lay(view, "auto", method)
		check(AntiAliasing.shown(view) == AntiAliasing.AUTO[method] and view.msaa_3d == Viewport.MSAA_DISABLED, "auto on %s draws that renderer's own choice" % method)
	check(not AntiAliasing.AUTO.values().has("msaa") and GraphicsSettings.PRESETS.values().all(func(preset: Dictionary) -> bool:
		return str(preset["anti_aliasing"]) != "msaa"), "MSAA is only ever the player's own choice (FIX.1964)")
	AntiAliasing.lay(view, "msaa", "gl_compatibility")
	check(AntiAliasing.shown(view) == "off" and view.msaa_3d == Viewport.MSAA_DISABLED, "OpenGL draws no MSAA either")
	AntiAliasing.lay(view, "smaa", "gl_compatibility")
	check(AntiAliasing.shown(view) == "off" and not view.use_debanding, "OpenGL draws neither, whatever is stored")
	check(not view.use_taa, "the row never sets TAA (PERF.132)")
	view.free()
	GraphicsSettings.forget(GraphicsSettings.ANTI_ALIASING_KEY, PATH)
	check(GraphicsSettings.anti_aliasing_in(PATH) == "auto", "nothing stored: auto")
	check(GraphicsSettings.write_anti_aliasing("fxaa", PATH) and GraphicsSettings.anti_aliasing_in(PATH) == "fxaa",
		"a choice is kept")
	check(not GraphicsSettings.write_anti_aliasing("taa", PATH) and GraphicsSettings.anti_aliasing_in(PATH) == "fxaa",
		"a choice not offered is refused")
	check(AntiAliasing.for_run(PackedStringArray(["--anti-aliasing=off"])) == "off"
		and AntiAliasing.for_run(PackedStringArray(["--anti-aliasing=taa"])) == GraphicsSettings.live_anti_aliasing(),
		"--anti-aliasing= wins for the run, an unknown word does not")

func check_menu() -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var handed: Array[Array] = []
	app.lighting.house_detail_hand = func(parameter: StringName, level: int) -> void: handed.append([parameter, level])
	GraphicsSettings.hold(GraphicsSettings.HOUSE_DETAIL_KEY, "high")
	root.add_child(app)
	await settle(4)
	GraphicsSettings.release_hold(GraphicsSettings.HOUSE_DETAIL_KEY)
	check(not handed.is_empty() and handed.back() == [&"house_detail", 2], "startup hands the High house detail level to the renderer: %s" % str(handed))
	var registry: MenuRegistry = app.hud.menu.registry
	var tree: PackedStringArray = registry.tree()
	check("Settings › Graphics" in tree and registry.id_at("Settings › Graphics") == &"game.graphics", "Settings › Graphics opens the tab (FEAT.59)")
	for gone: String in ["Game › Renderer", "Game › Frame rate cap", "Game › Render scale", "Settings › Graphics › Renderer"]:
		var found: bool = false
		for line: String in tree:
			found = found or line.begins_with(gone)
		check(not found, "%s is gone" % gone)
	registry.find(&"game.graphics").action.call()
	await settle(2)
	var dialog: GraphicsDialog = app.main_menu.graphics
	var settings: SettingsWindow = app.main_menu.settings
	check(dialog != null and settings.visible and settings.current() == SettingsWindow.GRAPHICS and dialog.is_visible_in_tree(),
		"the entry opens the Settings window on its Graphics tab, which is the dialog")
	check(dialog != null and not dialog.title.visible and not dialog.close_button.is_visible_in_tree(), "without a title or Close of its own")
	if dialog == null:
		app.queue_free()
		return
	for key: String in dialog.pickers:
		check(RenderSnapshot.Costs.basis(key).size() == 2, "graphics control with a resource and cost basis: " + key)
	check(dialog.pickers.keys() == ["preset", "renderer", "window", "size", "fps", "vsync", "dim", "scale", "dynamic_scale", "anti_aliasing",
		"textures", "characters", "full_textures", "atmosphere", "land_light", "shadows", "cascades", "tree_shadows",
		"lantern_warmth", "ssao", "ssr", "ssil", "sdfgi", "sdfgi_occlusion", "sdfgi_sky", "sdfgi_energy", "ambient_fill",
		"props", "trees", "house_detail", "water", "features", "barrier", "land", "land_mesh", "fine", "atlas"],
		"its rows: %s" % str(dialog.pickers.keys()))
	dialog.path = PATH
	dialog.running.clear()
	dialog.refresh()
	check(not dialog.restart_line.visible, "nothing changed: no restart line")
	var previous_cap: int = Engine.max_fps
	check(dialog.selected("vsync") == true, "VSync defaults to on")
	dialog.picked("vsync", 0)
	dialog.refresh()
	check(dialog.selected("vsync") == false and Engine.max_fps == previous_cap, "VSync is independent of the frame cap")
	dialog.picked("vsync", 1)
	check(RendererChoice.vsync_in(PATH), "VSync can be restored")
	dialog.picked("anti_aliasing", GraphicsSettings.ANTI_ALIASING_CHOICES.find("smaa"))
	check(GraphicsSettings.anti_aliasing_in(PATH) == "smaa" and AntiAliasing.shown(root) == AntiAliasing.drawn("smaa", RenderPath.method()),
		"the Anti-aliasing row is kept and applied at once")
	dialog.fill_anti_aliasing("gl_compatibility")
	check(dialog.pickers["anti_aliasing"].disabled and dialog.selected("anti_aliasing") == "smaa"
		and dialog.notes["anti_aliasing"].text == GraphicsDialog.NOTE_ANTI_ALIASING_COMPATIBILITY,
		"on OpenGL the row is off limits and says so, the stored choice kept")
	dialog.fill_anti_aliasing("mobile")
	check(not dialog.pickers["anti_aliasing"].disabled and dialog.pickers["anti_aliasing"].get_item_text(0)
		== "Auto (%s)" % AntiAliasing.NAMES[AntiAliasing.AUTO["mobile"]], "Auto names what the renderer draws")
	check(dialog.selected("atlas") == false and not GraphicsSettings.atlas_in(PATH), "atlas starts off")
	dialog.picked("atlas", 1)
	dialog.refresh()
	check(dialog.selected("atlas") == true and GraphicsSettings.atlas_in(PATH) and not dialog.restart_line.visible,
		"atlas auto persists and needs no restart")
	dialog.picked("atlas", 0)
	check(not GraphicsSettings.atlas_in(PATH), "atlas switches off again")
	var full: OptionButton = dialog.pickers["full_textures"]
	var was: int = full.selected
	var other: int = 1 - was if full.item_count == 2 else was
	full.select(other)
	dialog.picked("full_textures", other)
	dialog.mark_restart()
	check(dialog.restart_line.visible and dialog.restart_line.text == "1 change waiting for a restart: Full-quality textures."
		and dialog.notes["full_textures"].text.begins_with(GraphicsDialog.CHANGED),
		"a restart row changed: marked on its row and summed over the rows: '%s' / '%s'" % [dialog.restart_line.text,
		dialog.notes["full_textures"].text])
	full.select(was)
	dialog.picked("full_textures", was)
	dialog.mark_restart()
	check(not dialog.restart_line.visible and not dialog.notes["full_textures"].text.begins_with(GraphicsDialog.CHANGED),
		"set back: the marks go")
	check_lighting_profiles(dialog)
	var previous_contact: bool = GraphicsSettings.lighting_in(PATH)["ssao"]
	check(not GraphicsSettings.write_lighting("sdfgi_energy", 3.0, PATH) and not GraphicsSettings.write_lighting("ssao", 1.0, PATH)
		and not GraphicsSettings.write_lighting("glow", true, PATH), "a lighting value or row not offered is refused")
	check(GraphicsSettings.write_lighting("sdfgi", true, PATH) and GraphicsSettings.write_lighting("ambient_fill", 0.7, PATH)
		and GraphicsSettings.lighting_in(PATH)["sdfgi"] == true and is_equal_approx(GraphicsSettings.lighting_in(PATH)["ambient_fill"], 0.7)
		and GraphicsSettings.lighting_in(PATH)["ssao"] == previous_contact, "lighting rows round-trip, each on its own")
	var asked: Array[bool] = []
	dialog.lighting_chosen.connect(func() -> void: asked.append(true))
	dialog.refresh()
	dialog.picked("ssil", (dialog.values["ssil"] as Array).find(true))
	check(GraphicsSettings.lighting_in(PATH)["ssil"] == true and asked.size() == 1, "the Screen bounce light row is stored and handed on")
	dialog.picked("sdfgi", (dialog.values["sdfgi"] as Array).find(false))
	check(GraphicsSettings.lighting_in(PATH)["sdfgi"] == false and (RenderPath.method() != "forward_plus" or dialog.pickers["sdfgi_energy"].disabled),
		"World light off greys its own rows")
	check(GraphicsSettings.barrier_detail_in(PATH + ".none") == "auto", "barrier detail is auto where nothing was chosen")
	check(GraphicsSettings.barrier_detail_for("auto", "forward_plus") == "full" and GraphicsSettings.barrier_detail_for("auto", "mobile") == "light"
		and GraphicsSettings.barrier_detail_for("auto", "gl_compatibility") == "light" and GraphicsSettings.barrier_detail_for("full", "mobile") == "full",
		"barrier detail auto: full on Forward+, light on Mobile and Compatibility; a choice holds")
	dialog.picked("barrier", (dialog.values["barrier"] as Array).find("light"))
	check(GraphicsSettings.barrier_detail_in(PATH) == "light", "barrier detail Light is stored")
	dialog.picked("barrier", (dialog.values["barrier"] as Array).find("auto"))
	check(GraphicsSettings.land_light_in(PATH + ".none") == "natural", "the default Enhanced profile lights terrain naturally")
	dialog.picked("land_light", (dialog.values["land_light"] as Array).find("natural"))
	check(GraphicsSettings.land_light_in(PATH) == "natural", "land light Natural is stored")
	check(GraphicsSettings.land_light_for("natural", "gl_compatibility") == "map"
		and GraphicsSettings.land_light_for("natural", "forward_plus") == "natural"
		and GraphicsSettings.land_light_for("natural", "mobile") == "natural", "Natural land light draws Map on Compatibility; a choice holds elsewhere")
	check(not GraphicsSettings.write_land_light("shiny", PATH), "an unoffered land light is refused")
	dialog.picked("land_light", (dialog.values["land_light"] as Array).find("map"))
	check(GraphicsSettings.land_light_in(PATH) == "map", "land light Map is stored")
	check(GraphicsSettings.atmosphere_in(PATH + ".none") == "enhanced", "atmosphere defaults to enhanced in the POC")
	check(GraphicsSettings.atmosphere_for("enhanced", "gl_compatibility") == "classic"
		and GraphicsSettings.atmosphere_for("enhanced", "forward_plus") == "enhanced"
		and GraphicsSettings.atmosphere_for("enhanced", "mobile") == "enhanced", "enhanced atmosphere falls back to classic on Compatibility")
	check(not GraphicsSettings.write_atmosphere("bloomy", PATH), "an unoffered atmosphere choice is refused")
	dialog.picked("atmosphere", (dialog.values["atmosphere"] as Array).find("classic"))
	check(GraphicsSettings.atmosphere_in(PATH) == "classic", "atmosphere Classic is stored")
	dialog.picked("atmosphere", (dialog.values["atmosphere"] as Array).find("enhanced"))
	check(GraphicsSettings.atmosphere_in(PATH) == "enhanced", "atmosphere Enhanced is stored")
	check(GraphicsSettings.PRESETS["minimum"]["atmosphere"] == "classic"
		and GraphicsSettings.PRESETS["laptop"]["atmosphere"] == "classic"
		and GraphicsSettings.PRESETS["balanced"]["atmosphere"] == "enhanced"
		and GraphicsSettings.PRESETS["full"]["atmosphere"] == "enhanced",
		"minimum and laptop presets keep Classic atmosphere while balanced and full enable Enhanced")
	var lighting := MapLighting.new()
	var sky := Environment.new()
	lighting.environment = sky
	lighting.atmosphere_enhanced = false
	lighting.land_natural = true
	lighting.apply_land_light()
	check(sky.ambient_light_source == Environment.AMBIENT_SOURCE_BG and sky.ambient_light_sky_contribution > 0.0,
		"Natural takes the sky's share of the ambient under the open sky")
	lighting.land_natural = false
	lighting.apply_land_light()
	check(sky.ambient_light_source == Environment.AMBIENT_SOURCE_COLOR and is_zero_approx(sky.ambient_light_sky_contribution), "Map keeps the hour's colour as the only ambient")
	lighting.free()
	check(GraphicsSettings.water_in(PATH + ".none") == "low", "water is low where nothing was chosen")
	dialog.picked("water", (dialog.values["water"] as Array).find("plain"))
	check(GraphicsSettings.water_in(PATH) == "plain", "water Plain is stored")
	check(GraphicsSettings.water_ssr_steps("plain", "forward_plus") == 0 and not GraphicsSettings.water_detail("plain")
		and GraphicsSettings.water_ssr_steps("low", "forward_plus") > 0 and GraphicsSettings.water_detail("low")
		and GraphicsSettings.water_ssr_steps("high", "mobile") > GraphicsSettings.water_ssr_steps("low", "mobile")
		and GraphicsSettings.water_ssr_steps("high", "gl_compatibility") == 0 and GraphicsSettings.water_detail("high"),
		"water: Plain neither, Low and High detail and reflections (more steps on High), no reflections on Compatibility")
	check(GraphicsSettings.barrier_detail_in(PATH) == "auto", "barrier detail Auto is stored")
	check(GraphicsSettings.LAND_FEATURES_DEFAULT and GraphicsSettings.land_features_in(PATH + ".none"), "land features are on where nothing was chosen")
	check(dialog.selected("features") == GraphicsSettings.land_features_in(PATH), "the land features row shows what is stored")
	dialog.picked("features", (dialog.values["features"] as Array).find(true))
	check(GraphicsSettings.land_features_in(PATH), "land features On is stored")
	dialog.picked("features", (dialog.values["features"] as Array).find(false))
	check(not GraphicsSettings.land_features_in(PATH), "land features Off is stored")
	for row: Dictionary in PerformanceSwitches.SWITCHES:
		var key: String = row["key"]
		check(not str(row["name"]).is_empty() and not str(row["words"]).is_empty() and row["default"] is bool,
			"performance switch %s carries its name, words and default" % key)
		check(PerformanceSwitches.stored(key, PATH + ".none") == row["default"], "performance switch %s is its default where nothing was chosen" % key)
		check(PerformanceSwitches.write(key, true, PATH) and PerformanceSwitches.stored(key, PATH), "performance switch %s On is stored" % key)
		check(PerformanceSwitches.write(key, false, PATH) and not PerformanceSwitches.stored(key, PATH), "performance switch %s Off is stored" % key)
		check(RendererChoice._open(PATH).has_section_key(PerformanceSwitches.SECTION, key), "performance switch %s lives in the performance section" % key)
		OS.set_environment(str(row["env"]), "1")
		check(PerformanceSwitches.live(key), "performance switch %s is turned on by its environment word" % key)
		OS.set_environment(str(row["env"]), "0")
		check(not PerformanceSwitches.live(key), "performance switch %s is turned off by its environment word" % key)
		OS.set_environment(str(row["env"]), "")
	check(not PerformanceSwitches.write("no_such_switch", true, PATH), "only listed performance switches are written")
	for row: Dictionary in PerformanceSwitches.SWITCHES:
		check(PerformanceSwitches.default_of(str(row["key"])), "performance switch %s is enabled by default" % row["key"])
	check(GraphicsSettings.land_detail_in(PATH + ".none") == GraphicsSettings.LAND_DETAIL_DEFAULT
		and GraphicsSettings.LAND_DETAIL_DEFAULT == "on", "land detail is On where nothing was chosen")
	for word: String in ["low", "medium", "high"]:
		check(GraphicsSettings.land_word(word) == "on", "a stored land detail %s is read as On" % word)
	check(dialog.selected("land") == GraphicsSettings.land_detail_in(PATH), "the land detail row shows what is stored")
	dialog.picked("land", (dialog.values["land"] as Array).find("off"))
	check(GraphicsSettings.land_detail_in(PATH) == "off", "land detail Off is stored")
	dialog.picked("land", (dialog.values["land"] as Array).find("on"))
	check(GraphicsSettings.land_detail_in(PATH) == "on", "land detail On is stored")
	check(GraphicsSettings.land_mesh_in(PATH + ".none") == "adaptive" and GraphicsSettings.LAND_MESH_DEFAULT == "adaptive",
		"land mesh is Adaptive where nothing was chosen")
	dialog.picked("land_mesh", (dialog.values["land_mesh"] as Array).find("2"))
	check(GraphicsSettings.land_mesh_in(PATH) == "2", "land mesh 2x2 is stored")
	dialog.picked("land_mesh", (dialog.values["land_mesh"] as Array).find("adaptive"))
	check(GraphicsSettings.land_mesh_in(PATH) == "adaptive", "land mesh Adaptive is stored")
	dialog.picked("land_mesh", (dialog.values["land_mesh"] as Array).find("4"))
	check(GraphicsSettings.land_mesh_in(PATH) == "4", "land mesh 4x4 is stored")
	var woods: String = ", ".join(NatureKit.trial_wood_names())
	if OS.get_environment(NatureKit.TREE_TRIAL_ENV).is_empty():
		dialog.picked("trees", (dialog.values["trees"] as Array).find("light"))
		check(dialog.selected("trees") == "light" and dialog.notes["trees"].text == GraphicsDialog.NOTE_TREES_LIGHT,
			"the tree row: Light, its note in plain words")
		dialog.picked("trees", (dialog.values["trees"] as Array).find("full"))
		check(GraphicsSettings.tree_kit_in(PATH) == "full" and dialog.notes["trees"].text == GraphicsDialog.NOTE_TREES
			and dialog.pickers["trees"].get_item_text(dialog.pickers["trees"].selected) == "Full", "Full stored, note in plain words")
		var developer_words: PackedStringArray = ["FSR", "tuned", "INDEMMA_", "--", GraphicsDialog.DEV_TEXTURES, "Ring 0", "triangles", "Forward+", "px"]
		for key: String in dialog.notes:
			for word: String in developer_words:
				check(not dialog.notes[key].text.contains(word), "Developer off: the %s note has no '%s': %s" % [key, word, dialog.notes[key].text])
		dialog.set_developer(true)
		dialog.refresh()
		check(dialog.notes["trees"].text.contains(woods) and dialog.notes["textures"].text.contains(GraphicsDialog.DEV_TEXTURES),
			"Developer on: the tails are back: %s / %s" % [dialog.notes["trees"].text, dialog.notes["textures"].text])
		dialog.set_developer(false)
		dialog.refresh()
		dialog.picked("trees", (dialog.values["trees"] as Array).find("light"))
		check(GraphicsSettings.tree_kit_in(PATH) == "light" and dialog.pickers["trees"].get_item_text(dialog.pickers["trees"].selected) == "Light (low poly)",
			"Light stored")
	dialog.picked("textures", (dialog.values["textures"] as Array).find("low"))
	check(dialog.selected("textures") == "low" and GraphicsSettings.model_textures_in(PATH) == "low",
		"the model texture row stores Low")
	var original_quality: Variant = ProjectSettings.get_setting("indemma/model_textures", null)
	ProjectSettings.set_setting("indemma/model_textures", "low")
	var player: String = "res://assets/creatures/meshy/players/Black_Numenorean_Warrior_Male_Meshy.glb"
	var original_tier: Variant = ProjectSettings.get_setting("indemma/character_texture_tier", null)
	ProjectSettings.set_setting("indemma/character_texture_tier", "low")
	check(BodyModel.texture_variant(player) == player, "a player-race body keeps its 1024 px under Model textures Low (FEAT.102)")
	var best: String = str(((ModelTextures.TIERS.data as Dictionary).get("bodies", {}) as Dictionary).get(player, {}).get("medium", player))
	check(BodyModel.texture_variant(player, true) == best, "the profile preview resolves the best tier installed: %s"
		% BodyModel.texture_variant(player, true))
	ProjectSettings.set_setting("indemma/character_texture_tier", original_tier)
	check(BodyModel.texture_variant("res://assets/creatures/meshy/players/missing.glb") \
		== "res://assets/creatures/meshy/players/missing.glb", "a missing low variant falls back to its canonical body")
	check(BodyModel.texture_variant("res://assets/creatures/quaternius/animals/Husky.glb") \
		== "res://assets/creatures/quaternius/animals/Husky.glb", "non-Meshy creature paths stay unchanged")
	for model: String in ["res://assets/creatures/meshy/Bat_Meshy.glb", SKULL_POLE]:
		check(ModelTextures.resolve(model).begins_with("res://assets/texture_variants/meshy/low/"),
			"Low resolves non-player Meshy model: %s" % model)
		check(ModelTextures.resolve(model, true) == model, "preview keeps High: %s" % model)
	var low_post := ModelTextures.resolve(SKULL_POLE)
	var held_scene := KitLoad.scene(SKULL_POLE)
	check(held_scene != null and held_scene.resource_path == low_post, "world scene loader reads Low")
	var pool := RigPool.new()
	pool.holder = app
	pool.spread = true
	pool.warm([SKULL_POLE])
	for frame in 30:
		pool.step(true)
		await process_frame
	var warmed_body := pool.take(low_post)
	check(warmed_body != null, "zone rig warm-up builds the same Low resource the body loader takes")
	if warmed_body != null:
		warmed_body.free()
	pool.clear()
	ProjectSettings.set_setting("indemma/model_textures", original_quality)
	character_tiers(dialog)
	dialog.picked("preset", (dialog.values["preset"] as Array).find("laptop"))
	check(dialog.selected("preset") == "laptop" and is_equal_approx(float(dialog.selected("scale")), 0.7)
		and dialog.selected("fps") == 30 and dialog.selected("shadows") == false and dialog.selected("props") == "near"
		and dialog.selected("trees") == "light" and dialog.selected("tree_shadows") == "off", "Laptop picked: its rows selected")
	check(Engine.max_fps == 30 and is_equal_approx(root.scaling_3d_scale, 0.7) and not app.lighting.sun.shadow_enabled,
		"and applied at once: the cap, the scale, the sun's shadow")
	dialog.picked("shadows", (dialog.values["shadows"] as Array).find(true))
	check(dialog.selected("preset") == "custom" and dialog.pickers["preset"].get_item_text(dialog.pickers["preset"].selected) == "Custom",
		"a row changed after the preset: Custom")
	check(app.lighting.sun.shadow_enabled and GraphicsSettings.shadows_in(PATH), "shadows on again, stored and on the sun")
	await shadows_announced(app.lighting)
	dialog.picked("preset", (dialog.values["preset"] as Array).find("balanced"))
	check(dialog.selected("house_detail") == "medium" and GraphicsSettings.house_detail_in(PATH) == "medium",
		"Balanced preset selects Medium house detail")
	check(handed.back() == [&"house_detail", 1], "Balanced preset hands level 1 to the renderer: %s" % str(handed))
	dialog.picked("house_detail", (dialog.values["house_detail"] as Array).find("high"))
	check(dialog.selected("house_detail") == "high" and GraphicsSettings.house_detail_in(PATH) == "high"
		and dialog.selected("preset") == "custom", "House detail High stored and marks preset Custom")
	check(handed.back() == [&"house_detail", 2], "the House detail row hands level 2 to the renderer: %s" % str(handed))
	dialog.picked("preset", (dialog.values["preset"] as Array).find("laptop"))
	check(dialog.selected("house_detail") == "low" and handed.back() == [&"house_detail", 0],
		"Laptop preset selects Low house detail and hands level 0 to the renderer: %s" % str(handed))
	dialog.picked("preset", (dialog.values["preset"] as Array).find("balanced"))
	dialog.picked("tree_shadows", (dialog.values["tree_shadows"] as Array).find("all"))
	check(GraphicsSettings.tree_shadows_in(PATH) == "all" and dialog.selected("preset") == "custom"
		and dialog.notes["tree_shadows"].text == GraphicsDialog.NOTE_TREE_SHADOWS, "Tree shadows All stored after Balanced: Custom")
	dialog.close()
	check(not settings.visible, "Close (Escape) closes the window")
	app.queue_free()
	await settle(2)

func character_tiers(dialog: GraphicsDialog) -> void:
	dialog.picked("characters", (dialog.values["characters"] as Array).find("high"))
	check(dialog.selected("characters") == "high" and GraphicsSettings.character_textures_in(PATH) == "high",
		"the character texture row stores High")
	var bodies: Dictionary = (ModelTextures.TIERS.data as Dictionary).get("bodies", {})
	var body: String = "res://assets/creatures/meshy/players/Tier_Test_Body.glb"
	var medium: String = "res://assets/texture_variants/meshy/low/creatures/meshy/Bat_Meshy.glb"
	var high: String = str((ModelTextures.INDEX.data as Dictionary).get(SKULL_POLE, ""))
	bodies[body] = {"class": "player", "medium": medium, "high": high}
	bodies[body + ".big"] = {"class": "big", "medium": medium, "high": high}
	bodies[body + ".gap"] = {"class": "player", "medium": medium}
	var original: Variant = ProjectSettings.get_setting("indemma/character_texture_tier", null)
	var expect: Dictionary = {"low": body, "medium": medium, "high": high}
	for tier: String in GraphicsSettings.CHARACTER_TEXTURE_CHOICES:
		ProjectSettings.set_setting("indemma/character_texture_tier", tier)
		check(ModelTextures.resolve(body) == expect[tier], "a player body at %s: %s" % [tier, ModelTextures.resolve(body)])
		check(ModelTextures.resolve(body + ".big") == (body + ".big" if tier == "low" else medium),
			"a big mob at %s stays at Medium at most" % tier)
	check(ModelTextures.resolve(body + ".gap") == medium, "High with no 4K copy installed falls to Medium")
	ProjectSettings.set_setting("indemma/character_texture_tier", "low")
	check(ModelTextures.resolve(body, true) == high, "a preview draws High")
	ProjectSettings.set_setting("indemma/character_texture_tier", original)
	for key: String in [body, body + ".big", body + ".gap"]:
		bodies.erase(key)

func shadows_announced(lighting: MapLighting) -> void:
	var kept: bool = lighting.shadows_compile_in_frame
	var heard: Array[String] = []
	var listen := func(words: String) -> void: heard.append(words)
	lighting.said.connect(listen)
	lighting.shadows_compile_in_frame = true
	lighting.sun_shadows_drawn.clear()
	lighting.set_sun_shadows(false)
	check(heard.is_empty() and lighting.sun.shadow_enabled, "OpenGL: the dialog speaks first, the shadows wait")
	await process_frame
	await process_frame
	check(heard.size() == 1 and "stands still" in heard[0] and lighting.sun.shadow_enabled,
		"then the notice stands alone before the shadows switch: %s" % [heard])
	for _frame: int in range(4):
		await process_frame
	check(not lighting.sun.shadow_enabled, "then they switch")
	lighting.set_sun_shadows(true)
	check(lighting.sun.shadow_enabled and heard.size() == 1, "back to what was drawn before: at once, without a word")
	lighting.sun_shadows_drawn.clear()
	lighting.set_sun_shadows(false)
	lighting.set_sun_shadows(true)
	for _frame: int in range(6):
		await process_frame
	check(lighting.sun.shadow_enabled, "two quick clicks: the last one holds")
	lighting.said.disconnect(listen)
	lighting.shadows_compile_in_frame = kept
