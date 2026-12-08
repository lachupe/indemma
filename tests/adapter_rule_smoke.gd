# tier: fast
extends "res://tests/test_support.gd"

# The adapter rule (AdapterRule, FEAT.556 and FIX.996): before the first start on a listed adapter the game writes the
# Minimum preset and its renderer through the owners; a player's own choice is never overwritten.
#
#   ./run.sh --headless --script tests/adapter_rule_smoke.gd

const MAC: String = "AMD Radeon Pro 5300M"

var failed: bool = false
var path: String = test_path("adapter-rule.cfg")


func run() -> void:
	check_table()
	check_matching_adapter()
	check_other_adapters()
	check_players_choice()
	check_off_key()
	check_later_starts()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("adapter_rule_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func check(condition: bool, message: String) -> void:
	super(condition, message)
	if not condition:
		failed = true


func fresh() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func text() -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func check_table() -> void:
	var table: Array = AdapterRule.rules()
	check(not table.is_empty(), "the shipped table is read")
	for rule: Dictionary in table:
		check(GraphicsSettings.PRESETS.has(str(rule["preset"])) and str(rule["renderer"]) in RendererChoice.METHODS
			and not str(rule["adapter"]).is_empty() and not str(rule["os"]).is_empty() and not str(rule["id"]).is_empty(),
			"rule %s names an adapter, an OS, a preset and a renderer that exist" % str(rule["id"]))
	check(not AdapterRule.matching(MAC, "macOS", table).is_empty(), "the first entry: the Radeon Pro 5300M on macOS")
	check(not AdapterRule.matching("AMD Radeon Pro 5300M OpenGL Engine", "macOS", table).is_empty(), "under its OpenGL name too")


func check_matching_adapter() -> void:
	fresh()
	var table: Array = AdapterRule.rules()
	var method: String = AdapterRule.settle("auto", MAC, "macOS", "forward_plus", path, table)
	check(method == "mobile", "a matching adapter starts on Mobile")
	check(RendererChoice.configured_in(path) == "mobile" and is_equal_approx(RendererChoice.scale_in(path), 0.5)
		and RendererChoice.fps_in(path) == 30, "the renderer, the render scale and the frame cap are written")
	var minimum: Dictionary = GraphicsSettings.PRESETS["minimum"]
	check(GraphicsSettings.warm_up_in(path) == "off" and GraphicsSettings.land_detail_in(path) == "off"
		and not GraphicsSettings.shadows_in(path) and GraphicsSettings.cascades_in(path) == int(minimum["cascades"])
		and GraphicsSettings.prop_detail_in(path) == "near" and GraphicsSettings.tree_kit_in(path) == "light"
		and GraphicsSettings.tree_shadows_in(path) == "off" and GraphicsSettings.water_in(path) == "plain"
		and not GraphicsSettings.ground_fine_in(path) and GraphicsSettings.sky_clouds_in(path) == "flat"
		and GraphicsSettings.land_light_in(path) == "map" and GraphicsSettings.model_textures_in(path) == "low"
		and GraphicsSettings.character_textures_in(path) == "low" and GraphicsSettings.barrier_detail_in(path) == "light",
		"every row of the list is at its cheapest")
	check(GraphicsSettings.preset_of(GraphicsSettings.preset_rows(path)) == "minimum", "and the dialog names the preset Minimum")


func check_other_adapters() -> void:
	var table: Array = AdapterRule.rules()
	for facts: Array in [["Intel(R) UHD Graphics 630", "macOS"], [MAC, "Windows"], [MAC, "Linux"], ["", "macOS"]]:
		fresh()
		check(AdapterRule.settle("auto", str(facts[0]), str(facts[1]), "forward_plus", path, table) == "auto" and text().is_empty(),
			"%s on %s: unchanged, nothing written" % [str(facts[0]), str(facts[1])])


func check_players_choice() -> void:
	var table: Array = AdapterRule.rules()
	fresh()
	check(AdapterRule.settle("forward_plus", MAC, "macOS", "forward_plus", path, table) == "forward_plus" and text().is_empty(),
		"a renderer chosen under Game > Renderer is kept")
	fresh()
	RendererChoice.write("forward_plus", path)
	RendererChoice.write("mobile", path)
	RendererChoice.write("forward_plus", path)
	var before: String = text()
	check(AdapterRule.settle("auto", MAC, "macOS", "mobile", path, table) == "auto" and text() == before,
		"a Forward+ set by hand on the same GPU is kept and the file untouched")
	for write: Callable in [func() -> void: GraphicsSettings.write_warm_up("on", path),
			func() -> void: GraphicsSettings.write_land_detail("high", path), func() -> void: RendererChoice.write_fps(60, path),
			func() -> void: RendererChoice.write_scale(0.85, path), func() -> void: GraphicsSettings.write_shadows(true, path)]:
		fresh()
		write.call()
		before = text()
		check(AdapterRule.settle("auto", MAC, "macOS", "forward_plus", path, table) == "auto" and text() == before,
			"a row the player wrote is kept and the file untouched")
	fresh()
	RendererChoice.write("forward_plus", path)
	RendererChoice.write_fps(0, path, true)
	check(AdapterRule.settle("auto", MAC, "macOS", "forward_plus", path, table) == "mobile",
		"what the game wrote by itself (Auto's renderer and cap) is not a choice")


func check_off_key() -> void:
	fresh()
	GraphicsSettings.store(AdapterRule.KEY, AdapterRule.OFF, path)
	var before: String = text()
	check(AdapterRule.settle("auto", MAC, "macOS", "forward_plus", path, AdapterRule.rules()) == "auto" and text() == before,
		"adapter_rule = \"off\" under [indemma] turns the rule off")


func check_later_starts() -> void:
	fresh()
	var table: Array = AdapterRule.rules()
	AdapterRule.settle("auto", MAC, "macOS", "forward_plus", path, table)
	var after: String = text()
	check(AdapterRule.settle("auto", MAC, "macOS", "forward_plus", path, table) == "mobile" and text() == after,
		"the next start holds Mobile and writes nothing")
	GraphicsSettings.write_land_detail("high", path)
	check(AdapterRule.settle("auto", MAC, "macOS", "forward_plus", path, table) == "mobile" and GraphicsSettings.land_detail_in(path) == "high",
		"a row the player raised afterwards stays raised")
	RendererChoice.write("forward_plus", path)
	check(AdapterRule.settle("auto", MAC, "macOS", "forward_plus", path, table) == "auto" and RendererChoice.configured_in(path) == "forward_plus",
		"and a renderer the player set afterwards is not taken back")
