# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false
const PLACES: Array[String] = ["", ShaderWarmup.OUTDOORS, ShaderWarmup.UNDERGROUND]
const OUTDOOR_SHADERS: Array[String] = ["world_terrain", "terrain_land", "horizon", "horizon_relief", "sea_surround"]


func run() -> void:
	var shipped: Dictionary = shipped_set()
	check_off_feature()
	check_needs_named(shipped["needs"])
	check_underground(shipped)
	check_heavy_unproven(shipped)
	check_everything_compiled(shipped)
	check_tail_order()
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


func shipped_set() -> Dictionary:
	var warmup := ShaderWarmup.new()
	warmup.record_path = ""
	warmup.read_kinds()
	var made: Array[Dictionary] = []
	for each: Dictionary in warmup.twins():
		if warmup._take(each):
			made.append(each)
	var drawable: Array[Dictionary] = []
	for each: Dictionary in warmup.kinds:
		if int(each["f"]) != ShaderWarmup.ANY_FORMAT or str(each["m"]).begins_with(ShaderWarmup.NODE):
			drawable.append(each)
	warmup.free()
	var none: Array[Dictionary] = []
	return {"drawable": drawable, "twins": made, "record": none, "needs": ShaderWarmup.read_needs(ShaderWarmup.SHIPPED)}


func pick(shipped: Dictionary, settings: Dictionary, place: String, proven: bool, table: Variant = null) -> Array:
	return ShaderWarmup.pick(shipped["drawable"], shipped["record"], shipped["twins"], true,
		shipped["needs"] if table == null else table, settings, place, proven)


func check_off_feature() -> void:
	var water: Dictionary = kind("res://test/water.gdshader")
	var palette: Dictionary = kind("res://test/palette.gdshader")
	var drawable: Array[Dictionary] = [palette, water]
	var none: Array[Dictionary] = []
	var table: Dictionary = {"res://test/water.gdshader": {"setting": {"key": "water", "off": ["plain"]}}}
	for place: String in PLACES:
		for proven: bool in [false, true]:
			var off: Array = ShaderWarmup.pick(drawable, none, none, true, table, {"water": "plain"}, place, proven)
			var picked: Array[String] = ids(off[0] + off[1])
			check(not ShaderWarmup.kind_id(water) in picked and ShaderWarmup.kind_id(palette) in picked and int(off[3]) == 1,
				"a kind whose feature is off is picked neither for the hold nor the tail (place '%s', proven %s)" % [place, proven])
			var on: Array = ShaderWarmup.pick(drawable, none, none, true, table, {"water": "low"}, place, proven)
			check(ShaderWarmup.kind_id(water) in ids(on[0] + on[1]), "and with the feature on it is picked (place '%s')" % place)


func check_needs_named(table: Dictionary) -> void:
	var keys: Array = (load("res://src/runtime/render/graphics_settings.gd") as GDScript).get_script_constant_map().values()
	for material: String in table:
		check(material.begins_with(ShaderWarmup.SHADER_FOLDER) and ResourceLoader.exists(material),
			"every need names a shader of the project's (%s)" % material)
		var need: Dictionary = table[material]
		var bound: String = str(need.get("place", ""))
		check(bound in PLACES, "a need's place is outdoors or underground (%s: '%s')" % [material, bound])
		if need.get("setting") is Dictionary:
			check(str(need["setting"].get("key", "")) in keys, "a need's setting is a Graphics row (%s)" % material)
	for shader: String in OUTDOOR_SHADERS:
		var path: String = "%s/%s.gdshader" % [ShaderWarmup.SHADER_FOLDER, shader]
		check(str((table.get(path, {}) as Dictionary).get("place", "")) == ShaderWarmup.OUTDOORS,
			"the land, the sea and the horizon are drawn outdoors only (%s)" % shader)


func check_underground(shipped: Dictionary) -> void:
	for proven: bool in [false, true]:
		var held: Array = pick(shipped, {}, ShaderWarmup.UNDERGROUND, proven)[0]
		var wrong: Array[String] = []
		for each: Dictionary in held:
			if str(ShaderWarmup.need_of(each, shipped["needs"]).get("place", "")) == ShaderWarmup.OUTDOORS:
				wrong.append(str(each["m"]).get_file())
		check(wrong.is_empty(), "an underground start holds no land, sea or horizon kind (proven %s: %s)" % [proven, wrong])


func check_heavy_unproven(shipped: Dictionary) -> void:
	for place: String in PLACES:
		var held: Array = pick(shipped, {}, place, false)[0]
		var heavy: Array[String] = []
		for each: Dictionary in held:
			if ShaderWarmup.is_heavy(ShaderWarmup.need_of(each, shipped["needs"])):
				heavy.append(str(each["m"]).get_file())
		check(heavy.is_empty(), "no heavy kind is held on an adapter with no clean start (place '%s': %s)" % [place, heavy])
	var table: Dictionary = {"res://test/floor.gdshader": {"heavy": true}}
	var drawable: Array[Dictionary] = [kind("res://test/floor.gdshader"), kind("res://test/palette.gdshader")]
	var none: Array[Dictionary] = []
	var proven: Array = ShaderWarmup.pick(drawable, none, none, true, table, {}, "", true)
	check(ids(proven[0]) == ids([drawable[1], drawable[0]]),
		"on a proven adapter a heavy kind may be held, after the light ones")


func check_everything_compiled(shipped: Dictionary) -> void:
	for place: String in PLACES:
		for proven: bool in [false, true]:
			var parts: Array = pick(shipped, {}, place, proven)
			var picked: Array[String] = ids(parts[0] + parts[1])
			var seen: Dictionary[String, int] = {}
			for id: String in picked:
				seen[id] = seen.get(id, 0) + 1
			var missing: Array[String] = []
			for each: Dictionary in shipped["drawable"]:
				if ShaderWarmup.feature_on(ShaderWarmup.need_of(each, shipped["needs"]), {}) and seen.get(ShaderWarmup.kind_id(each), 0) != 1:
					missing.append(ShaderWarmup.kind_id(each).left(60))
			check(missing.is_empty() and picked.size() == seen.size(),
				"every shipped kind with its feature on is compiled once, in the hold or the tail (place '%s', proven %s; missing %s)" % [
				place, proven, missing])


func check_tail_order() -> void:
	var table: Dictionary = {"res://test/sea.gdshader": {"place": ShaderWarmup.OUTDOORS},
		"res://test/cave.gdshader": {"place": ShaderWarmup.UNDERGROUND}, "res://test/floor.gdshader": {"heavy": true}}
	var sea: Dictionary = kind("res://test/sea.gdshader")
	var cave: Dictionary = kind("res://test/cave.gdshader")
	var ground: Dictionary = kind("res://test/floor.gdshader")
	var twin: Dictionary = kind("res://test/twin.gdshader")
	var queue: Array[Dictionary] = [sea, ground, cave, twin]
	check(ids(ShaderWarmup.tail_order(queue, table, ShaderWarmup.UNDERGROUND)) == ids([cave, twin, ground, sea]),
		"the tail goes the start's place first, light before heavy, the other place last")
	check(ids(ShaderWarmup.tail_order(queue, table, ShaderWarmup.OUTDOORS)) == ids([sea, twin, ground, cave]),
		"and outdoors the sea comes first and the cave last")


func report(shipped: Dictionary) -> void:
	var none: Array[Dictionary] = []
	var before: Array = ShaderWarmup.held_and_later(shipped["drawable"], none, shipped["twins"], true)
	var settings: Dictionary = {}
	for row: String in ["land_detail", "water", "sky_clouds", "land_light"]:
		settings[row] = GraphicsSettings.PRESETS.get("minimum", {}).get(row, "")
	var held: Array = pick(shipped, settings, "", false)[0]
	var heavy: int = 0
	for each: Dictionary in before[0]:
		heavy += int(ShaderWarmup.is_heavy(ShaderWarmup.need_of(each, shipped["needs"])))
	print("warm_pick_smoke: a cold start on Minimum, unproven adapter: the load's hold compiles %d kinds (%d materials), before %d kinds (%d materials, %d heavy); the tail %d" % [
		held.size(), ShaderWarmup.materials_of(held).size(), (before[0] as Array).size(), ShaderWarmup.materials_of(before[0]).size(),
		heavy, (shipped["drawable"] as Array).size() - held.size()])
