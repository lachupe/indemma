# tier: fast
extends "res://tests/test_support.gd"

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const LandBakeScript = preload("res://src/runtime/world/land_bake.gd")

var failed: bool = false


func run() -> void:
	var shipped: Dictionary = shipped_set()
	check_off_feature()
	check_water_drawn_as_shown()
	check_one_land_per_word()
	check_needs_named(shipped["needs"])
	check_heavy_last()
	check_device_only()
	check_compile_only()
	for features: PackedStringArray in [PackedStringArray(), minimum()]:
		check_every_drawn_kind(shipped, features)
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


func minimum() -> PackedStringArray:
	var words: Dictionary = {}
	for key: String in FeatureGroups.CHOICES:
		words[key] = GraphicsSettings.PRESETS.get("minimum", {}).get(key, FeatureGroups.DEFAULTS[key])
	return FeatureGroups.chosen(words, RenderPath.method())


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
	var table: Dictionary = {"res://test/water.gdshader": {"feature": FeatureGroups.WATER_SSR}}
	var off: Array = ShaderWarmup.pick(drawable, table, PackedStringArray([FeatureGroups.WATER_PLAIN]), true)
	check(ids(off[0]) == ids([palette]) and int(off[1]) == 1, "a kind whose choice is off is left out of the load")
	var on: Array = ShaderWarmup.pick(drawable, table, PackedStringArray([FeatureGroups.WATER_SSR]), true)
	check(ids(on[0]).size() == 2 and int(on[1]) == 0, "and with the choice on it is compiled before entry")


func check_water_drawn_as_shown() -> void:
	for method: String in ["forward_plus", "mobile", "gl_compatibility"]:
		for word: String in ["plain", "low", "high"]:
			var shows_ssr: bool = GraphicsSettings.water_ssr_steps(word, method) > 0
			var feature: String = FeatureGroups.feature_of(GraphicsSettings.WATER_KEY, word, method)
			check(feature == (FeatureGroups.WATER_SSR if shows_ssr else FeatureGroups.WATER_PLAIN),
				"water %s on %s compiles the shaders it draws (%s)" % [word, method, feature])


func check_one_land_per_word() -> void:
	var lands: Dictionary[String, Dictionary] = {}
	for entry: Dictionary in WorldTerrainScript.warm_drawn():
		var piece: MeshInstance3D = entry["piece"]
		lands[(piece.material_override as ShaderMaterial).shader.resource_path] = entry["needs"]
		piece.free()
	var kinds: Array[Dictionary] = []
	for path: String in lands:
		kinds.append(kind(path))
	var keys: Array[String] = [GraphicsSettings.ATMOSPHERE_KEY, GraphicsSettings.LAND_LIGHT_KEY]
	for device: bool in [true, false]:
		for atmosphere: String in GraphicsSettings.ATMOSPHERE_CHOICES:
			for land: Variant in [null, "map", "natural"]:
				ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, keys[0]], atmosphere)
				ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, keys[1]], land)
				var drawn: String = LandBakeScript.variant("LAND_SAMPLED", GraphicsSettings.effective_land_light() == "natural").resource_path
				var expected: Array[String] = []
				if device or not bool(lands[drawn].get("device", false)):
					expected.append(ids([kind(drawn)])[0])
				var picked: Array = ShaderWarmup.pick(kinds, lands, FeatureGroups.live_chosen(), device)
				check(ids(picked[0]) == expected, "a start with atmosphere %s, land light %s and %s holds the one outdoor land it draws (%s, held %s)" % [
					atmosphere, land, "a device" if device else "no device", drawn.get_file(), ids(picked[0])])
	for key: String in keys:
		ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, key], null)


func check_needs_named(table: Dictionary) -> void:
	var features: PackedStringArray = FeatureGroups.choice_features()
	var spatial: Array[String] = ShaderCatalogue.spatial()
	for material: String in table:
		check(material in spatial,
			"every need names a shader of the project's (%s)" % material)
		var need: Dictionary = table[material]
		for word: String in need:
			check(word in ["heavy", "feature", "device"], "a need is heavy, a feature or a RenderingDevice (%s: %s)" % [material, word])
		if need.has("feature"):
			check(str(need["feature"]) in features, "a need's feature is a Graphics row's choice (%s)" % material)


func check_heavy_last() -> void:
	var table: Dictionary = {"res://test/floor.gdshader": {"heavy": true}}
	var drawable: Array[Dictionary] = [kind("res://test/floor.gdshader"), kind("res://test/palette.gdshader")]
	var picked: Array = ShaderWarmup.pick(drawable, table, PackedStringArray(), true)
	check(ids(picked[0]) == ids([drawable[1], drawable[0]]), "a heavy kind is compiled before entry, after the light ones")


func check_device_only() -> void:
	var table: Dictionary = {"res://test/bake.gdshader": {"heavy": true, "device": true}}
	var drawable: Array[Dictionary] = [kind("res://test/bake.gdshader"), kind("res://test/palette.gdshader")]
	var without: Array = ShaderWarmup.pick(drawable, table, PackedStringArray(), false)
	check(ids(without[0]) == ids([drawable[1]]) and int(without[1]) == 1, "a kind drawn only through a RenderingDevice is left out without one")
	var with: Array = ShaderWarmup.pick(drawable, table, PackedStringArray(), true)
	check(ids(with[0]) == ids([drawable[1], drawable[0]]) and int(with[1]) == 0, "and compiled with one")


func check_compile_only() -> void:
	var faded: float = WarmMaterials.FADED if RenderPath.method() == "forward_plus" else 0.0
	var own := MeshInstance3D.new()
	WarmMaterials.compile_only(own)
	var feature: MeshInstance3D = FeatureWarm.piece_of(kind(ShaderWarmup.PALETTE, ShaderWarmup.PRIMITIVE_FORMAT))
	check(feature != null and is_equal_approx(own.transparency, faded) and is_equal_approx(feature.transparency, faded),
		"a piece made only to compile is faded on Forward+ alone, the warm-up's and FeatureWarm's alike (%s)" % RenderPath.method())
	var unfaded: bool = WarmMaterials.compile_only(own, true)
	check(unfaded == (faded > 0.0) and is_equal_approx(own.transparency, 0.0) and not WarmMaterials.compile_only(own, true),
		"after its first shown frame it is opaque, and says whether it was faded until then")
	own.free()
	if feature != null:
		feature.free()


func check_every_drawn_kind(shipped: Dictionary, features: PackedStringArray) -> void:
	var parts: Array = ShaderWarmup.pick(shipped["drawable"], shipped["needs"], features, true)
	var picked: Array[String] = ids(parts[0])
	var seen: Dictionary[String, int] = {}
	for id: String in picked:
		seen[id] = seen.get(id, 0) + 1
	var missing: Array[String] = []
	for each: Dictionary in shipped["drawable"]:
		if ShaderWarmup.feature_on(ShaderWarmup.need_of(each, shipped["needs"]), features) and seen.get(ShaderWarmup.kind_id(each), 0) != 1:
			missing.append(ShaderWarmup.kind_id(each).left(60))
	check(missing.is_empty() and picked.size() == seen.size()
		and picked.size() + int(parts[1]) == (shipped["drawable"] as Array).size(),
		"every drawn kind with its feature on is compiled once before entry (features %s; missing %s)" % [features, missing])


func report(shipped: Dictionary) -> void:
	var parts: Array = ShaderWarmup.pick(shipped["drawable"], shipped["needs"], minimum(), true)
	var held: Array[Dictionary] = parts[0]
	print("warm_pick_smoke: a cold start on Minimum compiles all at load %d (%d materials) / left out %d / total %d" % [
		held.size(), ShaderWarmup.materials_of(held, shipped["needs"]).size(), int(parts[1]),
		(shipped["drawable"] as Array).size()])
