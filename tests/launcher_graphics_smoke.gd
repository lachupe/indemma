# tier: fast
extends "res://tests/test_support.gd"

const RADEON_VULKAN: String = "AMD Radeon Pro 5300M"
const RADEON_OPENGL: String = "AMD Radeon Pro 5300M OpenGL Engine"
const OTHER: String = "NVIDIA GeForce RTX 3060"
const RULES: Array = [{"id": "radeon-test", "adapter": "AMD Radeon Pro 5300M", "os": "macOS", "preset": "minimum",
	"renderer": "mobile"}]

var failed: bool = false
var cfg: String = test_path("launcher-graphics.cfg")
var pending: String = test_path("launcher-graphics.pending")
var verdicts: String = test_path("launcher-graphics.json")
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
	check_auto_takes_the_rows_away()
	print("launcher_graphics_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func check(condition: bool, message: String) -> void:
	super(condition, message)
	if not condition:
		failed = true


func reset() -> void:
	for path: String in [cfg, cfg + LauncherGraphics.PREVIEW_SUFFIX, pending, verdicts, settings]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func state(adapter: String, os_name: String = "macOS") -> LauncherGraphics:
	return LauncherGraphics.load_state(settings, adapter, os_name, cfg, pending, verdicts, RULES)


func write_clean(adapter: String) -> void:
	ShaderWarmup.write_verdicts(verdicts, {"ok": ["forward_plus|AMD|%s|Vulkan 1.2 abc" % adapter], "failed": {}})


func write_death(method: String, step: int) -> void:
	var facts: Dictionary = {"method": method, "vendor": "AMD", "adapter": RADEON_VULKAN, "driver": "1.2 abc", "pass": false,
		"safe_step": step}
	ShaderWarmup.write_pending(pending, ShaderWarmup.device_key(method, "AMD", RADEON_VULKAN, "1.2 abc"), facts, "", "t0")


func check_adapters() -> void:
	check(LauncherGraphics.same_adapter(RADEON_VULKAN, RADEON_OPENGL), "one card under the Vulkan and the OpenGL name is one adapter")
	check(not LauncherGraphics.same_adapter(RADEON_VULKAN, OTHER), "another card is another adapter")
	check(not LauncherGraphics.same_adapter("", RADEON_VULKAN), "no name matches nothing")
	check(SafeStart.PENDING == ShaderWarmup.PENDING and SafeStart.VERDICTS == ShaderWarmup.VERDICTS,
		"the launcher reads the warm-up's own sentinel files")


func check_first_start_on_a_known_card() -> void:
	reset()
	var panel: LauncherGraphics = state(RADEON_OPENGL)
	var rows: Dictionary = panel.selection
	check(rows["preset"] == "minimum" and rows["renderer"] == "mobile" and rows["warm_up"] == "off" and rows["land"] == "off",
		"first start on a card the adapter rule knows: what the rule writes, Minimum on Mobile: %s" % [rows])
	check(panel.open and panel.first_start and not panel.unclean and panel.why.contains(LauncherGraphics.LATER)
		and panel.why.contains(LauncherGraphics.KNOWN_CARD), "the panel opens, says why and where to change it later")
	check(not FileAccess.file_exists(cfg) and not FileAccess.file_exists(cfg + LauncherGraphics.PREVIEW_SUFFIX),
		"looking writes nothing: the game's file is still absent and no preview is left")
	check(state(RADEON_OPENGL, "Linux").selection["preset"] == "auto", "the rule is for macOS only: the same card elsewhere is Auto")


func check_first_start_on_an_unknown_card() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	check(panel.selection["preset"] == "auto" and panel.selection["renderer"] == "auto" and panel.open
		and panel.why == LauncherGraphics.LATER, "first start on an unknown card: Auto, open, and where to change it later")
	panel.apply()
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
	write_death("forward_plus", SafeStart.NONE)
	var panel: LauncherGraphics = state(OTHER)
	check(panel.unclean and panel.open and panel.selection["preset"] == "minimum" and panel.selection["renderer"] == "auto"
		and int(panel.selection["marks"][SafeStart.STEP_KEY]) == SafeStart.MINIMUM,
		"after a start that died at full settings: Minimum on the same renderer (Auto stays Auto), the step marked: %s" % [panel.selection])
	check(panel.why.contains("did not finish") and panel.why.contains("Minimum") and not panel.why.begins_with("Indemma:"),
		"with the one-line reason: %s" % panel.why)
	panel.apply()
	write_death("forward_plus", SafeStart.MINIMUM)
	var next: LauncherGraphics = state(OTHER)
	check(next.selection["renderer"] == "mobile" and next.selection["preset"] == "minimum",
		"a death at Minimum on Forward+: the next step, Mobile: %s" % [next.selection])
	var before: String = FileAccess.get_file_as_string(cfg)
	check(FileAccess.get_file_as_string(cfg) == before, "pre-selecting does not write the game's file")
	write_death("gl_compatibility", SafeStart.COMPATIBILITY)
	RendererChoice.write("gl_compatibility", cfg)
	check(state(OTHER).selection["renderer"] == "gl_compatibility", "the last step stays where it is")


func check_the_game_does_not_redo_what_the_launcher_wrote() -> void:
	reset()
	write_clean(OTHER)
	write_death("forward_plus", SafeStart.NONE)
	var panel: LauncherGraphics = state(OTHER)
	panel.choose("scale", 1.0)
	check(panel.selection["preset"] == "custom" and panel.selection["base"] == "minimum", "a row changed on Minimum reads Custom")
	check(panel.apply().is_empty(), "the panel writes")
	var settled: Dictionary = SafeStart.settle("auto", SafeStart.record(pending), cfg)
	check(settled["step"] == SafeStart.MINIMUM and is_equal_approx(RendererChoice.scale_in(cfg), 1.0)
		and GraphicsSettings.warm_up_in(cfg) == "off", "the game at its start takes no step again and keeps the player's row")


func check_writes_through_the_owners() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	panel.choose("renderer", "gl_compatibility")
	panel.choose("warm_up", "off")
	panel.choose("land", "low")
	panel.choose("scale", 0.7)
	panel.choose("fps", 60)
	panel.choose("model_textures", "low")
	panel.choose("character_textures", "high")
	panel.choose("full_textures", true)
	check(panel.apply().is_empty(), "the panel's rows are written")
	check(RendererChoice.configured_in(cfg) == "gl_compatibility" and GraphicsSettings.warm_up_in(cfg) == "off"
		and GraphicsSettings.land_detail_in(cfg) == "low" and is_equal_approx(RendererChoice.scale_in(cfg), 0.7)
		and RendererChoice.fps_in(cfg) == 60 and GraphicsSettings.model_textures_in(cfg) == "low"
		and GraphicsSettings.character_textures_in(cfg) == "high" and GraphicsSettings.full_textures_in(cfg),
		"read back through the owners the game and its dialog read with")
	var again: Dictionary = LauncherGraphics.read_current(cfg)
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
	check(preset["warm_up"] == "off", "Minimum switches the warm-up off")


func check_auto_takes_the_rows_away() -> void:
	reset()
	var panel: LauncherGraphics = state(OTHER)
	panel.choose_preset("minimum")
	RendererChoice.write("mobile", cfg)
	panel.apply()
	check(FileAccess.file_exists(cfg), "a preset leaves a file")
	var auto: LauncherGraphics = state(OTHER)
	auto.choose_preset("auto")
	auto.apply()
	check(not FileAccess.file_exists(cfg), "Auto takes every row and mark away: the game decides again")
