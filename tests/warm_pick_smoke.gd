# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false


func run() -> void:
	var shipped: Dictionary = shipped_set()
	check_off_feature()
	check_needs_named(shipped["needs"])
	check_heavy_last()
	for settings: Dictionary in [{}, minimum()]:
		check_every_drawn_kind(shipped, settings)
	report(shipped)
	print("warm_pick_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "passed"])
	end_test(1 if failed else 0)


func kind(material: String, format: int = 3) -> Dictionary:
	return {"m": material, "f": format, "p": Mesh.PRIMITIVE_TRIANGLES, "i": false}


func ids(kinds: Array) -> Array[String]:
	var found: Array[String] = []
	for each: Dictionary in kinds:
		found.append(ShaderWarmup.kind_id(each))
	return found


func minimum() -> Dictionary:
	var settings: Dictionary = {}
	for row: String in ["land_detail", "water", "sky_clouds", "land_light"]:
		settings[row] = GraphicsSettings.PRESETS.get("minimum", {}).get(row, "")
	return settings


func shipped_set() -> Dictionary:
	var warmup := ShaderWarmup.new()
	warmup.read_kinds()
	var drawable: Array[Dictionary] = warmup.drawn_kinds()
	warmup.free()
	return {"drawable": drawable, "needs": ShaderWarmup.read_needs(ShaderWarmup.SHIPPED)}


func check_off_feature() -> void:
	var water: Dictionary = kind("res://test/water.gdshader")
	var palette: Dictionary = kind("res://test/palette.gdshader")
	var drawable: Array[Dictionary] = [palette, water]
	var table: Dictionary = {"res://test/water.gdshader": {"setting": {"key": "water", "off": ["plain"]}}}
	var off: Array = ShaderWarmup.pick(drawable, table, {"water": "plain"})
	check(ids(off[0]) == ids([palette]) and int(off[1]) == 1, "a kind whose feature is off is left out of the load")
	var on: Array = ShaderWarmup.pick(drawable, table, {"water": "low"})
	check(ids(on[0]).size() == 2 and int(on[1]) == 0, "and with the feature on it is compiled before entry")


func check_needs_named(table: Dictionary) -> void:
	var keys: Array = (load("res://src/runtime/render/graphics_settings.gd") as GDScript).get_script_constant_map().values()
	for material: String in table:
		check(material.begins_with(ShaderWarmup.SHADER_FOLDER) and ResourceLoader.exists(material),
			"every need names a shader of the project's (%s)" % material)
		var need: Dictionary = table[material]
		for word: String in need:
			check(word in ["heavy", "setting"], "a need is heavy or a setting (%s: %s)" % [material, word])
		if need.get("setting") is Dictionary:
			check(str(need["setting"].get("key", "")) in keys, "a need's setting is a Graphics row (%s)" % material)


func check_heavy_last() -> void:
	var table: Dictionary = {"res://test/floor.gdshader": {"heavy": true}}
	var drawable: Array[Dictionary] = [kind("res://test/floor.gdshader"), kind("res://test/palette.gdshader")]
	var picked: Array = ShaderWarmup.pick(drawable, table, {})
	check(ids(picked[0]) == ids([drawable[1], drawable[0]]), "a heavy kind is compiled before entry, after the light ones")


func check_every_drawn_kind(shipped: Dictionary, settings: Dictionary) -> void:
	var parts: Array = ShaderWarmup.pick(shipped["drawable"], shipped["needs"], settings)
	var picked: Array[String] = ids(parts[0])
	var seen: Dictionary[String, int] = {}
	for id: String in picked:
		seen[id] = seen.get(id, 0) + 1
	var missing: Array[String] = []
	for each: Dictionary in shipped["drawable"]:
		if ShaderWarmup.feature_on(ShaderWarmup.need_of(each, shipped["needs"]), settings) and seen.get(ShaderWarmup.kind_id(each), 0) != 1:
			missing.append(ShaderWarmup.kind_id(each).left(60))
	check(missing.is_empty() and picked.size() == seen.size()
		and picked.size() + int(parts[1]) == (shipped["drawable"] as Array).size(),
		"every drawn kind with its feature on is compiled once before entry (settings %s; missing %s)" % [settings, missing])


func report(shipped: Dictionary) -> void:
	var parts: Array = ShaderWarmup.pick(shipped["drawable"], shipped["needs"], minimum())
	var held: Array[Dictionary] = parts[0]
	print("warm_pick_smoke: a cold start on Minimum compiles all at load %d (%d materials) / left out %d / total %d" % [
		held.size(), ShaderWarmup.materials_of(held, shipped["needs"]).size(), int(parts[1]),
		(shipped["drawable"] as Array).size()])
