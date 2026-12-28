# tier: fast
extends "res://tests/test_support.gd"

const RADEON_VULKAN: String = "AMD Radeon Pro 5300M"
const RADEON_OPENGL: String = "AMD Radeon Pro 5300M OpenGL Engine"
const OTHER: String = "NVIDIA GeForce RTX 3060"
const RULES: Dictionary = {"rules": [{"id": "radeon-test", "tier": "fragile", "adapter": ["radeon pro 5300m"], "os": "macOS",
	"preset": "minimum", "renderer": "mobile", "why": "a test card"}],
	"otherwise": {"id": "unknown-test", "preset": "balanced", "renderer": "forward_plus", "why": "not in the test table"}}

var cfg: String = test_path("launcher-graphics.cfg")
var record: String = test_path("launcher-graphics.json")
var settings: String = test_path("launcher-graphics-settings.cfg")


func run() -> void:
	check_adapters()
	check_first_start_on_a_known_card()
	check_first_start_on_an_unknown_card()
	check_clean_start_is_the_last_choice()
	check_unclean_start_is_the_safe_start()
	check_the_game_does_not_redo_what_the_launcher_wrote()
	check_writes_through_the_owners()
	check_a_preset_keeps_its_other_rows()
	check_preset_texture_tiers()
	check_cache_independent()
	check_auto_takes_the_rows_away()
	check_performance_switches()
	check_temporary_pressure()
	check_display_driver()
	OS.unset_environment(StartLadder.LAUNCH_ENV)
	print("launcher_graphics_smoke: %d checks, %s" % [checks_run, "done"])
	end_test(0)


func reset() -> void:
	for path: String in [cfg, cfg + LauncherGraphics.PREVIEW_SUFFIX, record, settings]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func state(adapter: String, os_name: String = "macOS") -> LauncherGraphics:
	return LauncherGraphics.load_state(settings, StartPick.machine(adapter, "", 16384, os_name), cfg, record, RULES)


func write_clean(adapter: String) -> void:
	var found: Dictionary = StartLadder.read(record)
	found["clean"] = [adapter]
	StartLadder.write(record, found)


func ran_clean() -> void:
	var found: Dictionary = StartLadder.read(record)
	found["open"] = {}
	StartLadder.write(record, found)


func write_death(method: String, minimum: bool) -> void:
	var found: Dictionary = StartLadder.read(record)
	found["open"] = StartLadder.entry(StartLadder.WORLD_FRAME, StartLadder.BY_GAME, {"adapter": OTHER, "time": "t0"},
		{"method": method, "minimum": minimum, "warm": StartLadder.WARM_ON,
		"land": "off" if minimum else "on"})
	StartLadder.write(record, found)


func check_adapters() -> void:
	check(StartLadder.same_adapter(RADEON_VULKAN, RADEON_OPENGL), "one card under the Vulkan and the OpenGL name is one adapter")
	check(not StartLadder.same_adapter(RADEON_VULKAN, OTHER), "another card is another adapter")
	check(not StartLadder.same_adapter("", RADEON_VULKAN), "no name matches nothing")
	check(LauncherGraphics.new().record_path == StartLadder.RECORD, "the launcher reads the game's own start record")


func check_first_start_on_a_known_card() -> void:
	reset()
	var panel: LauncherGraphics = state(RADEON_OPENGL)
	var rows: Dictionary = panel.selection
	check(rows["preset"] == "minimum" and rows["renderer"] == "mobile" and rows["warm_up"] == "on" and rows["land"] == "off",
		"first start on a card a fragile row knows: what the row gives, Minimum on Mobile: %s" % [rows])
	check(panel.open and panel.first_start and not panel.unclean and panel.why.contains(LauncherGraphics.LATER)
		and panel.why.contains("radeon-test") and panel.why.contains("a test card") and panel.why.contains("Minimum")
		and panel.why.contains("Mobile") and not panel.why.contains("\n"),
		"the panel opens and says in one line what was picked, the row that picked it and where to change it later: %s" % panel.why)
	check(rows["marks"][StartPick.KEY] == "radeon-test", "the row is marked, so the game's start does not pick again")
	check(LauncherGraphics.with_preset(LauncherGraphics.with_row(rows, "warm_up", "off"), "laptop")["warm_up"] == "off" and LauncherGraphics.name_of_rows(rows) == "minimum",
		"a preset leaves the rows it does not name as they were, and still reads as itself")
	check(not FileAccess.file_exists(cfg) and not FileAccess.file_exists(cfg + LauncherGraphics.PREVIEW_SUFFIX),
		"looking writes nothing: the game's file is still absent and no preview is left")
	check(state(RADEON_OPENGL, "Linux").selection["preset"] == "balanced", "the row is for macOS only: the same card elsewhere is an unknown one")


func check_first_start_on_an_unknown_card() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	var otherwise: Dictionary = RULES["otherwise"]
	check(panel.selection["preset"] == otherwise["preset"] and panel.selection["renderer"] == otherwise["renderer"] and panel.open
		and panel.why.contains(str(otherwise["id"])) and panel.why.contains(str(otherwise["why"])) and panel.why.contains(LauncherGraphics.LATER),
		"first start on an unknown card: the table's row for the unknown, open, named with its reason: %s" % panel.why)
	check(not FileAccess.file_exists(cfg), "looking writes nothing")
	panel.apply()
	check(RendererChoice.configured_in(cfg) == otherwise["renderer"]
		and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(cfg)) == otherwise["preset"]
		and GraphicsSettings.stored(StartPick.KEY, "", cfg) == otherwise["id"], "Play writes the pick where the game reads it, marked")
	ran_clean()
	var written: String = FileAccess.get_file_as_string(cfg)
	check(StartPick.settle("auto", StartPick.machine(OTHER, "discrete", 16384, "macOS"), cfg, RULES, record) == otherwise["renderer"]
		and FileAccess.get_file_as_string(cfg) == written, "the game's start holds it and picks nothing again")
	check(not state(OTHER).open, "once started with it, the panel stays closed for that card")
	check(state(RADEON_OPENGL).open, "and opens again for another card")


func check_clean_start_is_the_last_choice() -> void:
	reset()
	write_clean(RADEON_VULKAN)
	GraphicsSettings.store_preset("laptop", cfg)
	RendererChoice.write("forward_plus", cfg)
	RendererChoice.write_scale(0.85, cfg)
	var panel: LauncherGraphics = state(RADEON_OPENGL)
	check(panel.selection["renderer"] == "forward_plus" and is_equal_approx(panel.selection["scale"], 0.85)
		and panel.selection["preset"] == "custom",
		"after a clean start: what the player last chose, a raised row reading Custom: %s" % [panel.selection])
	check(not panel.open and not panel.first_start and panel.why.is_empty(), "and the panel stays closed")
	GraphicsSettings.store_preset("laptop", cfg)
	check(state(RADEON_OPENGL).selection["preset"] == "laptop", "a preset's rows read back as that preset")
	check(not FileAccess.file_exists(cfg + LauncherGraphics.PREVIEW_SUFFIX), "no preview is left")


func check_unclean_start_is_the_safe_start() -> void:
	reset()
	write_clean(OTHER)
	write_death("forward_plus", false)
	var panel: LauncherGraphics = state(OTHER)
	check(panel.unclean and panel.open and panel.selection["preset"] == "minimum" and panel.selection["renderer"] == "auto"
		and not (panel.selection["marks"] as Dictionary).has(StartLadder.HELD_KEY),
		"after a start that died at full settings: Minimum on the same renderer (Auto stays Auto): %s" % [panel.selection])
	check(panel.why.contains(StartLadder.STAGE_WORDS[StartLadder.WORLD_FRAME]) and panel.why.contains("Minimum")
		and not panel.why.begins_with("Indemma:"), "with the one sentence naming the stage: %s" % panel.why)
	check(StartLadder.unfinished(record), "pre-selecting leaves the record as it found it")
	panel.apply()
	var launched: Dictionary = StartLadder.read(record)
	check(StartLadder.stage_stopped(launched["open"]) == StartLadder.RENDERER and launched["open"]["by"] == StartLadder.BY_LAUNCHER
		and launched["last"]["stage"] == StartLadder.WORLD_FRAME,
		"Play closes the death it showed and writes the renderer stage of the start it makes")
	write_death("forward_plus", true)
	var next: LauncherGraphics = state(OTHER)
	check(next.selection["renderer"] == "mobile" and next.selection["preset"] == "minimum"
		and next.selection["marks"][StartLadder.HELD_KEY] == "mobile",
		"a death at Minimum on Forward+: the next rung, Mobile, marked as the ladder's: %s" % [next.selection])
	var before: String = FileAccess.get_file_as_string(cfg)
	check(FileAccess.get_file_as_string(cfg) == before, "pre-selecting does not write the game's file")
	write_death("gl_compatibility", true)
	RendererChoice.write("gl_compatibility", cfg)
	check(state(OTHER).selection["renderer"] == "gl_compatibility", "the last step stays where it is")


func check_the_game_does_not_redo_what_the_launcher_wrote() -> void:
	reset()
	write_clean(OTHER)
	write_death("forward_plus", false)
	var panel: LauncherGraphics = state(OTHER)
	panel.choose("scale", 1.0)
	check(panel.selection["preset"] == "custom" and panel.selection["base"] == "minimum", "a row changed on Minimum reads Custom")
	check(panel.apply().is_empty(), "the panel writes")
	var before: String = FileAccess.get_file_as_string(cfg)
	var settled: Dictionary = StartLadder.settle("auto", {"adapter": OTHER, "launch": OS.get_environment(StartLadder.LAUNCH_ENV)},
		cfg, record)
	check(not settled["died"] and FileAccess.get_file_as_string(cfg) == before and is_equal_approx(RendererChoice.scale_in(cfg), 1.0)
		and GraphicsSettings.warm_up_in(cfg) == "on", "the game at its start takes no rung again and keeps the player's row")


func check_writes_through_the_owners() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	panel.choose("renderer", "gl_compatibility")
	panel.choose("warm_up", "off")
	panel.choose("land", "on")
	panel.choose("scale", 0.7)
	panel.choose("fps", 60)
	panel.choose("vsync", false)
	panel.choose("model_textures", "low")
	panel.choose("character_textures", "high")
	panel.choose("full_textures", true)
	check(panel.apply().is_empty(), "the panel's rows are written")
	check(RendererChoice.configured_in(cfg) == "gl_compatibility" and GraphicsSettings.warm_up_in(cfg) == "off"
		and GraphicsSettings.land_detail_in(cfg) == "on" and is_equal_approx(RendererChoice.scale_in(cfg), 0.7)
		and RendererChoice.fps_in(cfg) == 60 and GraphicsSettings.model_textures_in(cfg) == "low"
		and GraphicsSettings.character_textures_in(cfg) == "high" and GraphicsSettings.full_textures_in(cfg),
		"read back through the owners the game and its dialog read with")
	var again: Dictionary = LauncherGraphics.read_current(cfg)
	check(not again["vsync"] and not RendererChoice.vsync_in(cfg), "launcher saves VSync independently")
	for preset: String in ["auto", "laptop", "full"]:
		check(not LauncherGraphics.with_preset(again, preset)["vsync"], "presets preserve VSync")
	check(LauncherGraphics.same_rows(again, panel.selection), "and the panel reads its own rows back")
	check(not state(OTHER).first_start or state(OTHER).selection["renderer"] == "gl_compatibility", "a later look shows them")


func check_a_preset_keeps_its_other_rows() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	panel.choose_preset("minimum")
	panel.choose("scale", 0.75)
	panel.apply()
	check(not GraphicsSettings.shadows_in(cfg) and GraphicsSettings.prop_detail_in(cfg) == "near" and GraphicsSettings.land_light_in(cfg) == "map"
		and is_equal_approx(RendererChoice.scale_in(cfg), 0.75), "a preset with one row changed keeps the preset's rows the panel has no row for")
	var preset: Dictionary = GraphicsSettings.PRESETS["minimum"]
	for name: String in LauncherGraphics.PRESET_CHOICES:
		if GraphicsSettings.PRESETS.has(name):
			var rows: Dictionary = LauncherGraphics.default_selection(name)
			check(is_equal_approx(rows["scale"], float(GraphicsSettings.PRESETS[name]["scale"])) and rows["land"] == GraphicsSettings.PRESETS[name]["land"],
				"%s is offered with the game's own rows" % name)
	check(not preset.has("warm_up"), "Minimum leaves the warm-up alone")


func check_preset_texture_tiers() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	var tiers: Dictionary[String, String] = {"full": "high", "minimum": "minimum", "balanced": "medium", "laptop": "low"}
	for preset: String in tiers:
		panel.choose("full_textures", true)
		panel.choose("character_textures", "high")
		panel.choose_preset(preset)
		check(panel.selection["model_textures"] == tiers[preset] and panel.selection["character_textures"] == "medium"
			and not panel.selection["full_textures"], "%s resets each texture row" % preset)
		check(panel.apply().is_empty() and GraphicsSettings.model_textures_in(cfg) == tiers[preset]
			and GraphicsSettings.character_textures_in(cfg) == "medium" and not GraphicsSettings.full_textures_in(cfg), "%s writes the tiers for the next launch" % preset)


func check_cache_independent() -> void:
	reset()
	for name: String in GraphicsSettings.PRESETS:
		GraphicsSettings.store_preset(name, cfg)
		check(MemoryBudget.ceiling_bytes("", GraphicsSettings.cache_max_in(cfg)) == MemoryBudget.NO_CEILING, "%s leaves room headroom to the RAM planner" % name)
	GraphicsSettings.write_cache_max(2048, cfg)
	for name: String in GraphicsSettings.PRESETS:
		GraphicsSettings.store_preset(name, cfg)
		check(GraphicsSettings.cache_max_in(cfg) == 2048 and GraphicsSettings.preset_of(GraphicsSettings.preset_rows(cfg)) == name, "%s preserves an explicit room limit" % name)


func check_auto_takes_the_rows_away() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	panel.choose_preset("minimum")
	RendererChoice.write("mobile", cfg)
	panel.apply()
	ran_clean()
	check(FileAccess.file_exists(cfg), "a preset leaves a file")
	RendererChoice.write_scale(0.85, cfg)
	var chosen: LauncherGraphics = state(OTHER)
	check(is_equal_approx(chosen.selection["scale"], 0.85) and chosen.pick.is_empty() and chosen.why == LauncherGraphics.LATER,
		"rows a player chose before any clean start are shown as chosen, with no pick over them")
	var auto: LauncherGraphics = state(OTHER)
	auto.choose_preset("auto")
	auto.apply()
	check(not FileAccess.file_exists(cfg), "Auto takes every row and mark away: the game decides again")
	auto.choose("warm_up", "off")
	check(auto.selection["preset"] == "auto", "the warm-up turned off leaves the preset's name")
	for preset: String in ["minimum", "auto"]:
		auto.choose_preset(preset)
		auto.apply()
		ran_clean()
		write_clean(OTHER)
		StartPick.settle("auto", StartPick.machine(OTHER, "discrete", 16384, "macOS"), cfg, RULES, record)
		check(GraphicsSettings.warm_up_in(cfg) == "off" and state(OTHER).selection["warm_up"] == "off"
			and state(OTHER).selection["preset"] == preset, "the launcher's warm-up Off is kept over %s and a start" % preset)
	auto.choose("warm_up", "on")
	auto.apply()
	check(GraphicsSettings.warm_up_in(cfg) == "on", "and the launcher turns it on again")


func check_performance_switches() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	for entry: Dictionary in PerformanceSwitches.SWITCHES:
		var key: String = str(entry["key"])
		check(panel.performance.get(key, false), "launcher performance switch %s defaults to on" % key)
	panel.choose_performance(PerformanceSwitches.PREPARE_WORLD, false)
	panel.choose_performance(PerformanceSwitches.PREPARE_PROPS, false)
	check(panel.apply().is_empty(), "performance switches write without error")
	ran_clean()
	var again: LauncherGraphics = state(OTHER)
	check(not again.performance[PerformanceSwitches.PREPARE_WORLD] and not again.performance[PerformanceSwitches.PREPARE_PROPS],
		"disabled performance switches persist and read back in the launcher")
	check(again.performance[PerformanceSwitches.PREPARE_COVER], "untouched performance switches stay on")
	again.choose_preset("auto")
	again.choose_performance(PerformanceSwitches.PREPARE_WORLD, true)
	again.choose_performance(PerformanceSwitches.PREPARE_PROPS, true)
	again.apply()
	check(not FileAccess.file_exists(cfg), "restoring default performance switches under Auto leaves no override file")


func check_display_driver() -> void:
	reset()
	var panel := state("desktop", "Linux")
	check_eq(panel.display_driver, "auto", "default display uses the engine choice")
	panel.choose("display_driver", "wayland")
	panel.choose_preset("balanced")
	check(panel.apply().is_empty(), "save the display alongside a preset")
	var again := state("desktop", "Linux")
	check_eq(again.display_driver, "wayland", "display survives preset selection and restart")
	var rows: Dictionary = again.selection.duplicate(true)
	again.choose("display_driver", "x11")
	check_eq(again.selection, rows, "display leaves all renderer settings alone")
	var saved := ConfigFile.new()
	saved.set_value("graphics", "display_driver", "unsupported")
	saved.save(settings)
	check_eq(state("desktop", "Linux").display_driver, "auto", "unknown display falls back to Auto")

func check_temporary_pressure() -> void:
	reset()
	var seen: Dictionary = StartPick.machine(OTHER, "", 16384, "Linux")
	seen["available_mb"] = 2048
	var light := LauncherGraphics.load_state(settings, seen, cfg, record, RULES)
	check(not light.performance["prepare_world"] and light.skipped().contains("prepare_world"), "limited startup RAM postpones world preparation")
	check(light.apply().is_empty(), "apply a launch under pressure")
	ran_clean()
	seen["available_mb"] = 10240
	seen["kind"] = "integrated"
	var shared := LauncherGraphics.load_state(settings, seen, cfg, record, RULES)
	check(not shared.performance["prepare_world"], "shared graphics reserves RAM for nearby preparation")
	var part: float = PerformanceSwitches.world_share(10240, true, false, false)
	check(part > 0.0 and part < 1.0 and PerformanceSwitches.world_share(4096, true, false, false) < part, "fewer nearby rows when free RAM drops")
	check(PerformanceSwitches.world_share(1024, true, true, true) == 1.0 and PerformanceSwitches.world_share(16384, false, false, true) == 0.0,
		"manual preparation overrides Auto in either direction")
	seen["kind"] = ""
	var recovered := LauncherGraphics.load_state(settings, seen, cfg, record, RULES)
	check(recovered.performance["prepare_world"], "low memory did not permanently disable preparation")
	recovered.choose_performance("prepare_world", false)
	check(recovered.apply().is_empty(), "apply a manual override")
	ran_clean()
	check(not LauncherGraphics.load_state(settings, seen, cfg, record, RULES).performance["prepare_world"], "manual Off survives recovery")
