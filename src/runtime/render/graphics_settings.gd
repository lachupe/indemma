class_name GraphicsSettings
extends RefCounted

const CFG: String = RendererChoice.CFG
const SECTION: String = RendererChoice.AUTO_SECTION
const WARM_KEY: String = "shader_warm_up"
const SHADOWS_KEY: String = "shadows"
const PROPS_KEY: String = GraphicsWords.DETAIL_KEY
const TREES_KEY: String = GraphicsWords.KIT_KEY
const TREE_SHADOWS_KEY: String = "tree_shadows"
const CASCADES_KEY: String = "shadow_cascades"
const CACHE_MAX_KEY: String = "memory/cache_max_mb"
const CASCADE_CHOICES: Array[int] = [2, 4]
const CASCADES_DEFAULT: int = 4
const ANTI_ALIASING_KEY: String = "anti_aliasing"
const ANTI_ALIASING_CHOICES: Array[String] = ["auto", "off", "fxaa", "smaa", "msaa"]
const ANTI_ALIASING_DEFAULT: String = "auto"
const DIM_KEY: String = "dim_unused"
const DIM_CHOICES: Array[int] = [0, 30, 10]
const DIM_DEFAULT: int = 10
const TEXTURES_KEY: String = "model_textures"
const CULTURE_FLOORS_KEY: String = "culture_floors"
const LAND_FEATURES_KEY: String = "land_features"
const LAND_DETAIL_KEY: String = "land_detail"
const LAND_DETAIL_CHOICES: Array[String] = ["off", "on"]
const LAND_DETAIL_DEFAULT: String = "on"
const LAND_MESH_KEY: String = "land_mesh"
const LAND_MESH_CHOICES: Array[String] = ["4", "adaptive", "2", "1"]
const LAND_MESH_DEFAULT: String = "adaptive"
const LAND_FEATURES_DEFAULT: bool = true
const LAND_FEATURES_ENV: String = "INDEMMA_FEATURE_DRESSING"
const WATER_KEY: String = "water"
const WATER_CHOICES: Array[String] = ["plain", "low", "high"]
const WATER_DEFAULT: String = "low"
const WATER_SSR_STEPS: Dictionary[String, int] = {"plain": 0, "low": 16, "high": 32}
const ATLAS_KEY: String = "atlas"
const GROUND_FINE_KEY: String = "ground_fine"
const GROUND_FINE_DEFAULT: bool = true
const HOUSE_DETAIL_KEY: String = "house_detail"
const HOUSE_DETAIL_CHOICES: Array[String] = ["low", "medium", "high"]
const HOUSE_DETAIL_DEFAULT: String = "medium"
const HOUSE_DETAIL_LEVELS: Dictionary[String, int] = {"low": 0, "medium": 1, "high": 2}
const DYNAMIC_SCALE_KEY: String = "dynamic_scale"
const DYNAMIC_SCALE_DEFAULT: bool = false
const BARRIER_DETAIL_KEY: String = "barrier_detail"
const BARRIER_DETAIL_CHOICES: Array[String] = ["auto", "full", "light"]
const BARRIER_DETAIL_DEFAULT: String = "auto"
const BARRIER_DETAIL_ENV: String = "INDEMMA_BARRIER_DETAIL"
const LIGHTING_ROWS: Array[String] = ["lantern_warmth", "ssao", "ssr", "ssil", "sdfgi", "sdfgi_occlusion", "sdfgi_sky", "sdfgi_energy", "ambient_fill"]
const LIGHTING_DEFAULTS: Dictionary[String, Variant] = {"ssao": false, "ssr": false, "ssil": false, "sdfgi": false, "sdfgi_occlusion": true,
	"sdfgi_sky": true, "sdfgi_energy": 0.8, "ambient_fill": 1.0, "lantern_warmth": 0.15}
const LANTERN_WARMTH_CHOICES: Array[float] = [0.0, 0.15, 0.5, 1.0]
const SDFGI_ENERGY_CHOICES: Array[float] = [0.6, 0.8, 1.0, 1.2]
const AMBIENT_FILL_CHOICES: Array[float] = [1.0, 0.85, 0.7, 0.5]
const SSAO_INTENSITY: float = 1.2
const SSAO_RADIUS: float = 1.0
const SSIL_INTENSITY: float = 0.8
const TRIAL_LANTERN_ENV: String = "INDEMMA_TRIAL_LANTERN"
const LAND_LIGHT_KEY: String = "land_light"
const LAND_LIGHT_CHOICES: Array[String] = ["map", "natural"]
const LAND_LIGHT_DEFAULT: String = "map"
const ATMOSPHERE_KEY: String = "atmosphere"
const ATMOSPHERE_CHOICES: Array[String] = ["classic", "enhanced"]
const ATMOSPHERE_DEFAULT: String = "enhanced"
const ENHANCED_TONEMAP_EXPOSURE: float = 0.96
const ENHANCED_TONEMAP_WHITE: float = 4.5
const ENHANCED_GLOW_INTENSITY: float = 0.34
const ENHANCED_GLOW_STRENGTH: float = 0.85
const ENHANCED_GLOW_BLOOM: float = 0.05
const ENHANCED_GLOW_THRESHOLD: float = 1.15
const ENHANCED_GLOW_SCALE: float = 2.0
const ENHANCED_GLOW_LEVELS: Dictionary[int, float] = {1: 0.2, 2: 0.65, 3: 0.55, 4: 0.25, 5: 0.08}
const GLOW_LEVELS: int = 7
const GLOW_LEVEL_SEEN: float = 0.01
const GLOW_MIPS_PAST_LEVEL: int = 3
const ENHANCED_CONTRAST: float = 1.0
const ENHANCED_SATURATION: float = 1.0
const ENHANCED_SSAO_RADIUS: float = 0.88
const ENHANCED_SSAO_INTENSITY: float = 3.2
const ENHANCED_SSAO_POWER: float = 2.15
const ENHANCED_SSAO_DETAIL: float = 0.84
const ENHANCED_SSAO_LIGHT_AFFECT: float = 0.62
const ENHANCED_SSAO_HORIZON: float = 0.06
const ENHANCED_SSR_STEPS: int = 48
const ENHANCED_SSR_FADE_IN: float = 0.15
const ENHANCED_SSR_FADE_OUT: float = 1.5
const ENHANCED_SSR_TOLERANCE: float = 0.25
const TEXTURE_CHOICES: Array[String] = ["high", "medium", "low", "minimum"]
const TEXTURES_DEFAULT: String = "high"
const FULL_TEXTURES_KEY: String = "full_textures"
const FULL_TEXTURES_DEFAULT: bool = false
const CHARACTER_TEXTURES_KEY: String = "character_texture_tier"
const CHARACTER_TEXTURE_CHOICES: Array[String] = ["low", "medium", "high"]
const CHARACTER_TEXTURES_DEFAULT: String = "medium"

const WARM_CHOICES: Array[String] = ["on", "off"]
const PROP_CHOICES: Array[String] = GraphicsWords.DETAILS
const LOD_PIXELS: Dictionary[String, float] = {"near": 6.0, "normal": 1.0, "far": 1.0}
const TREE_CHOICES: Array[String] = GraphicsWords.KIT_CHOICES
const TREE_SHADOW_CHOICES: Array[String] = ["off", "near", "all"]
const WARM_DEFAULT: String = "on"
const SHADOWS_DEFAULT: bool = true
const PROPS_DEFAULT: String = GraphicsWords.DETAIL_DEFAULT
const TREES_DEFAULT: String = GraphicsWords.KIT_DEFAULT
const TREE_SHADOWS_DEFAULT: String = "all"

const WINDOW_SECTION: String = "display"
const MODE_KEY: String = "window/size/mode"
const WIDTH_KEY: String = "window/size/window_width_override"
const HEIGHT_KEY: String = "window/size/window_height_override"
const WINDOW_CHOICES: Array[String] = ["windowed", "fullscreen", "borderless"]
const WINDOW_MODES: Dictionary[String, int] = {"windowed": Window.MODE_WINDOWED,
	"fullscreen": Window.MODE_EXCLUSIVE_FULLSCREEN, "borderless": Window.MODE_FULLSCREEN}
const SIZES: Array[Vector2i] = [Vector2i(3840, 2160), Vector2i(2560, 1600), Vector2i(2560, 1440), Vector2i(1920, 1200),
	Vector2i(1920, 1080), Vector2i(1680, 1050), Vector2i(1600, 900), Vector2i(1440, 900), Vector2i(1366, 768),
	Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1024, 768)]
const PROJECT_SIZE := Vector2i(1280, 800)

const PRESETS: Dictionary[String, Dictionary] = {
	"minimum": {"scale": 0.5, "fps": 30, "shadows": false, "props": "near", "trees": "light", "tree_shadows": "off",
		"land": "off", "fine": false, "water": "plain", "house_detail": "low", "atmosphere": "classic", "cascades": 2,
		"anti_aliasing": "off", "model_textures": "minimum", "character_textures": "medium", "full_textures": false, "land_light": "map",
		"barrier": "light"},
	"laptop": {"scale": 0.7, "fps": 30, "shadows": false, "props": "near", "trees": "light", "tree_shadows": "off",
		"land": "on", "land_mesh": "2", "fine": false, "water": "plain", "house_detail": "low", "atmosphere": "classic",
		"cascades": 2, "anti_aliasing": "auto", "model_textures": "low", "character_textures": "medium", "full_textures": false, "dynamic_scale": true},
	"balanced": {"scale": 0.75, "fps": 60, "shadows": true, "props": "normal", "trees": "full", "tree_shadows": "near",
		"land": "on", "fine": true, "water": "low", "house_detail": "medium", "atmosphere": "enhanced", "cascades": 2,
		"anti_aliasing": "auto", "model_textures": "medium", "character_textures": "medium", "full_textures": false},
	"full": {"scale": 1.0, "fps": 0, "shadows": true, "props": "far", "trees": "full", "tree_shadows": "all", "land": "on",
		"fine": true, "water": "high", "house_detail": "high", "atmosphere": "enhanced", "cascades": 4,
		"anti_aliasing": "auto", "model_textures": "high", "character_textures": "medium", "full_textures": false},
}
const PRESET_START_ROWS: Array[String] = ["warm_up", "model_textures", "character_textures", "full_textures", "land_light",
	"barrier"]
const PRESET_NAMES: Dictionary[String, String] = {"minimum": "Minimum", "laptop": "Laptop", "balanced": "Balanced", "full": "Full",
	"custom": "Custom"}

static func stored(key: String, otherwise: Variant, path: String = CFG) -> Variant:
	return RendererChoice._open(path).get_value(SECTION, key, otherwise)

static func store(key: String, value: Variant, path: String = CFG) -> bool:
	var file: ConfigFile = RendererChoice._open(path)
	file.set_value(SECTION, key, value)
	if file.save(path) != OK:
		return false
	if path == CFG:
		ProjectSettings.set_setting("%s/%s" % [SECTION, key], value)
	return stored(key, null, path) == value

const START_KEYS: Array[String] = [SHADOWS_KEY, PROPS_KEY, TREES_KEY, TREE_SHADOWS_KEY, CASCADES_KEY, LAND_DETAIL_KEY,
	ANTI_ALIASING_KEY, LAND_MESH_KEY, WATER_KEY, GROUND_FINE_KEY, HOUSE_DETAIL_KEY, ATMOSPHERE_KEY, LAND_LIGHT_KEY, TEXTURES_KEY,
	CHARACTER_TEXTURES_KEY, BARRIER_DETAIL_KEY, FULL_TEXTURES_KEY, DYNAMIC_SCALE_KEY]

static func forget(key: String, path: String = CFG) -> void:
	RendererChoice._forget_keys(path, [[SECTION, key]])

static func forget_start_rows(path: String = CFG) -> void:
	RendererChoice.forget_scale(path)
	RendererChoice.forget_fps(path)
	for key: String in START_KEYS:
		forget(key, path)
	for row: String in LIGHTING_ROWS:
		forget("light_" + row, path)

static func performance_switches() -> Array[Dictionary]:
	return PerformanceSwitches.SWITCHES

const AUTO_SKIP: String = PerformanceSwitches.AUTO_SKIP

static func recommend_performance(available_mb: int, current: Dictionary[String, bool], file: ConfigFile, shared: bool = false) -> Dictionary[String, bool]:
	return PerformanceSwitches.recommend(available_mb, current, file, shared)

static func performance_default(key: String) -> bool:
	return PerformanceSwitches.default_of(key)

static func performance_stored(key: String, path: String = CFG) -> bool:
	return PerformanceSwitches.stored(key, path)

static func performance_write(key: String, on: bool, path: String = CFG) -> bool:
	return PerformanceSwitches.write(key, on, path)

static func performance_forget(key: String, path: String = CFG) -> void:
	PerformanceSwitches.forget(key, path)

static func live(key: String, otherwise: Variant) -> Variant:
	return held_word(key) if is_held(key) else chosen(key, otherwise)


static func hold(key: String, word: String) -> void:
	ProjectSettings.set_setting(_held_setting(key), word)


static func release_hold(key: String) -> void:
	ProjectSettings.set_setting(_held_setting(key), null)


static func is_held(key: String) -> bool:
	return ProjectSettings.has_setting(_held_setting(key))


static func held_word(key: String) -> String:
	return str(ProjectSettings.get_setting(_held_setting(key), ""))


static func _held_setting(key: String) -> String:
	return "%s/held_%s" % [SECTION, key]


static func chosen(key: String, otherwise: Variant) -> Variant:
	return ProjectSettings.get_setting("%s/%s" % [SECTION, key], otherwise)

static func warm_up_in(path: String = CFG) -> String:
	return _word(stored(WARM_KEY, WARM_DEFAULT, path), WARM_CHOICES, WARM_DEFAULT)

static func live_warm_up() -> String:
	return _word(live(WARM_KEY, WARM_DEFAULT), WARM_CHOICES, WARM_DEFAULT)

static func write_warm_up(word: String, path: String = CFG) -> bool:
	return word in WARM_CHOICES and store(WARM_KEY, word, path)

static func shadows_in(path: String = CFG) -> bool:
	var value: Variant = stored(SHADOWS_KEY, SHADOWS_DEFAULT, path)
	return value if value is bool else SHADOWS_DEFAULT

static func live_shadows() -> bool:
	var value: Variant = live(SHADOWS_KEY, SHADOWS_DEFAULT)
	return value if value is bool else SHADOWS_DEFAULT

static func write_shadows(on: bool, path: String = CFG) -> bool:
	return store(SHADOWS_KEY, on, path)

static func cascades_in(path: String = CFG) -> int:
	return cascades_count(stored(CASCADES_KEY, CASCADES_DEFAULT, path))

static func live_cascades() -> int:
	return cascades_count(live(CASCADES_KEY, CASCADES_DEFAULT))

static func write_cascades(count: int, path: String = CFG) -> bool:
	return count in CASCADE_CHOICES and store(CASCADES_KEY, count, path)

static func cascades_count(value: Variant) -> int:
	return int(value) if (value is int or value is float) and int(value) in CASCADE_CHOICES else CASCADES_DEFAULT

static func anti_aliasing_in(path: String = CFG) -> String:
	return _word(stored(ANTI_ALIASING_KEY, ANTI_ALIASING_DEFAULT, path), ANTI_ALIASING_CHOICES, ANTI_ALIASING_DEFAULT)

static func live_anti_aliasing() -> String:
	return _word(live(ANTI_ALIASING_KEY, ANTI_ALIASING_DEFAULT), ANTI_ALIASING_CHOICES, ANTI_ALIASING_DEFAULT)

static func write_anti_aliasing(word: String, path: String = CFG) -> bool:
	return word in ANTI_ALIASING_CHOICES and store(ANTI_ALIASING_KEY, word, path)

static func dim_fps_in(path: String = CFG) -> int:
	return dim_fps(stored(DIM_KEY, DIM_DEFAULT, path))

static func live_dim_fps() -> int:
	return dim_fps(live(DIM_KEY, DIM_DEFAULT))

static func write_dim_fps(fps: int, path: String = CFG) -> bool:
	return fps in DIM_CHOICES and store(DIM_KEY, fps, path)

static func dim_fps(value: Variant) -> int:
	return int(value) if (value is int or value is float) and int(value) in DIM_CHOICES else DIM_DEFAULT

static func prop_detail_in(path: String = CFG) -> String:
	return _word(stored(PROPS_KEY, PROPS_DEFAULT, path), PROP_CHOICES, PROPS_DEFAULT)

static func live_prop_detail() -> String:
	return GraphicsWords.live_detail()

static func write_prop_detail(word: String, path: String = CFG) -> bool:
	return word in PROP_CHOICES and store(PROPS_KEY, word, path)

static func tree_kit_in(path: String = CFG) -> String:
	return tree_word(stored(TREES_KEY, "", path))

static func room_build() -> Dictionary:
	var asked: String = OS.get_environment(LAND_FEATURES_ENV)
	var features: bool = asked == "1" if asked == "1" or asked == "0" else live_land_features()
	return {"trees": GraphicsWords.live_kit(), "features": features, "level_pixels": LOD_PIXELS[live_prop_detail()]}

static func write_tree_kit(word: String, path: String = CFG) -> bool:
	return word in TREE_CHOICES and store(TREES_KEY, word, path)

static func tree_word(value: Variant) -> String:
	return GraphicsWords.kit_word(value)

static func tree_shadows_in(path: String = CFG) -> String:
	return tree_shadows_word(stored(TREE_SHADOWS_KEY, "", path), stored(TREES_KEY, "", path), shadows_in(path))

static func live_tree_shadows() -> String:
	return tree_shadows_word(live(TREE_SHADOWS_KEY, ""), GraphicsWords.live_kit(), live_shadows())

static func write_tree_shadows(word: String, path: String = CFG) -> bool:
	return word in TREE_SHADOW_CHOICES and store(TREE_SHADOWS_KEY, word, path)

static func tree_shadows_word(value: Variant, trees: Variant, shadows: bool) -> String:
	if str(value) in TREE_SHADOW_CHOICES:
		return str(value)
	if not shadows:
		return "off"
	return "near" if str(trees) == "light" else TREE_SHADOWS_DEFAULT

static func model_textures_in(path: String = CFG) -> String:
	return _word(stored(TEXTURES_KEY, stored("character_textures", TEXTURES_DEFAULT, path), path), TEXTURE_CHOICES, TEXTURES_DEFAULT)

static func live_model_textures() -> String:
	return _word(live(TEXTURES_KEY, live("character_textures", TEXTURES_DEFAULT)), TEXTURE_CHOICES, TEXTURES_DEFAULT)

static func write_model_textures(word: String, path: String = CFG) -> bool:
	if not word in TEXTURE_CHOICES:
		return false
	var current: String = live_model_textures()
	var written: bool = store(TEXTURES_KEY, word, path)
	if path == CFG:
		ProjectSettings.set_setting("%s/%s" % [SECTION, TEXTURES_KEY], current)
	return written

static func full_textures_in(path: String = CFG) -> bool:
	var value: Variant = stored(FULL_TEXTURES_KEY, FULL_TEXTURES_DEFAULT, path)
	return value if value is bool else FULL_TEXTURES_DEFAULT

static func live_full_textures() -> bool:
	var value: Variant = live(FULL_TEXTURES_KEY, FULL_TEXTURES_DEFAULT)
	return value if value is bool else FULL_TEXTURES_DEFAULT

static func write_full_textures(on: bool, path: String = CFG) -> bool:
	var current: bool = live_full_textures()
	var written: bool = store(FULL_TEXTURES_KEY, on, path)
	if path == CFG:
		ProjectSettings.set_setting("%s/%s" % [SECTION, FULL_TEXTURES_KEY], current)
	return written

static func character_textures_in(path: String = CFG) -> String:
	return _word(stored(CHARACTER_TEXTURES_KEY, CHARACTER_TEXTURES_DEFAULT, path), CHARACTER_TEXTURE_CHOICES,
		CHARACTER_TEXTURES_DEFAULT)

static func live_character_textures() -> String:
	return _word(live(CHARACTER_TEXTURES_KEY, CHARACTER_TEXTURES_DEFAULT), CHARACTER_TEXTURE_CHOICES,
		CHARACTER_TEXTURES_DEFAULT)

static func write_character_textures(word: String, path: String = CFG) -> bool:
	if not word in CHARACTER_TEXTURE_CHOICES:
		return false
	var current: String = live_character_textures()
	var written: bool = store(CHARACTER_TEXTURES_KEY, word, path)
	if path == CFG:
		ProjectSettings.set_setting("%s/%s" % [SECTION, CHARACTER_TEXTURES_KEY], current)
	return written

static func land_features_in(path: String = CFG) -> bool:
	var value: Variant = stored(LAND_FEATURES_KEY, LAND_FEATURES_DEFAULT, path)
	return value if value is bool else LAND_FEATURES_DEFAULT

static func live_land_features() -> bool:
	var value: Variant = live(LAND_FEATURES_KEY, LAND_FEATURES_DEFAULT)
	return value if value is bool else LAND_FEATURES_DEFAULT

static func write_land_features(on: bool, path: String = CFG) -> bool:
	return store(LAND_FEATURES_KEY, on, path)

static func atlas_in(path: String = CFG) -> bool:
	var value: Variant = stored(ATLAS_KEY, false, path)
	return value is bool and value

static func live_atlas() -> bool:
	var value: Variant = live(ATLAS_KEY, false)
	return value is bool and value

static func write_atlas(on: bool, path: String = CFG) -> bool:
	return store(ATLAS_KEY, on, path)

static func ground_fine_in(path: String = CFG) -> bool:
	var value: Variant = stored(GROUND_FINE_KEY, GROUND_FINE_DEFAULT, path)
	return value if value is bool else GROUND_FINE_DEFAULT

static func live_ground_fine() -> bool:
	var value: Variant = live(GROUND_FINE_KEY, GROUND_FINE_DEFAULT)
	return value if value is bool else GROUND_FINE_DEFAULT

static func write_ground_fine(on: bool, path: String = CFG) -> bool:
	return store(GROUND_FINE_KEY, on, path)

static func house_detail_in(path: String = CFG) -> String:
	return _word(stored(HOUSE_DETAIL_KEY, HOUSE_DETAIL_DEFAULT, path), HOUSE_DETAIL_CHOICES, HOUSE_DETAIL_DEFAULT)

static func live_house_detail() -> String:
	return _word(live(HOUSE_DETAIL_KEY, HOUSE_DETAIL_DEFAULT), HOUSE_DETAIL_CHOICES, HOUSE_DETAIL_DEFAULT)

static func write_house_detail(word: String, path: String = CFG) -> bool:
	return word in HOUSE_DETAIL_CHOICES and store(HOUSE_DETAIL_KEY, word, path)

static func dynamic_scale_in(path: String = CFG) -> bool:
	var value: Variant = stored(DYNAMIC_SCALE_KEY, DYNAMIC_SCALE_DEFAULT, path)
	return value if value is bool else DYNAMIC_SCALE_DEFAULT

static func live_dynamic_scale() -> bool:
	var value: Variant = live(DYNAMIC_SCALE_KEY, DYNAMIC_SCALE_DEFAULT)
	return value if value is bool else DYNAMIC_SCALE_DEFAULT

static func write_dynamic_scale(on: bool, path: String = CFG) -> bool:
	return store(DYNAMIC_SCALE_KEY, on, path)

static func hand_ground_fine(materials: Array[ShaderMaterial]) -> bool:
	var on: bool = live_ground_fine()
	var changed: bool = false
	for each: ShaderMaterial in materials:
		if each.get_shader_parameter("ground_fine_on") != on:
			each.set_shader_parameter("ground_fine_on", on)
			changed = true
	if changed:
		RenderingServer.global_shader_parameter_set("ground_fine", on)
	return changed

static func water_in(path: String = CFG) -> String:
	return _word(stored(WATER_KEY, WATER_DEFAULT, path), WATER_CHOICES, WATER_DEFAULT)

static func live_water() -> String:
	return _word(live(WATER_KEY, WATER_DEFAULT), WATER_CHOICES, WATER_DEFAULT)

static func write_water(word: String, path: String = CFG) -> bool:
	return word in WATER_CHOICES and store(WATER_KEY, word, path)

static func water_ssr_steps(word: String, method: String) -> int:
	return 0 if method == "gl_compatibility" else int(WATER_SSR_STEPS.get(word, 0))

static func water_detail(word: String) -> bool:
	return word != "plain"

static func hand_water(held: int) -> int:
	var word: String = live_water()
	var steps: int = water_ssr_steps(word, RenderPath.method())
	var detail: bool = water_detail(word)
	var now: int = steps * 2 + (1 if detail else 0)
	if now != held:
		RenderingServer.global_shader_parameter_set("water_ssr", float(steps))
		RenderingServer.global_shader_parameter_set("water_detail", 1.0 if detail else 0.0)
	return now

static func land_word(stored_word: Variant) -> String:
	if not stored_word is String or str(stored_word).is_empty():
		return LAND_DETAIL_DEFAULT
	return "off" if stored_word == "off" else "on"

static func _stored_land(path: String) -> String:
	var raw: Variant = stored(LAND_DETAIL_KEY, "", path)
	return land_word(raw) if raw is String and not str(raw).is_empty() else ""

static func land_detail_in(path: String = CFG) -> String:
	return land_word(stored(LAND_DETAIL_KEY, LAND_DETAIL_DEFAULT, path))

static func live_land_detail() -> String:
	return land_word(live(LAND_DETAIL_KEY, LAND_DETAIL_DEFAULT))

static func write_land_detail(word: String, path: String = CFG) -> bool:
	return word in LAND_DETAIL_CHOICES and store(LAND_DETAIL_KEY, word, path)

static func land_mesh_in(path: String = CFG) -> String:
	return _word(str(stored(LAND_MESH_KEY, LAND_MESH_DEFAULT, path)), LAND_MESH_CHOICES, LAND_MESH_DEFAULT)

static func live_land_mesh() -> String:
	return _word(str(live(LAND_MESH_KEY, LAND_MESH_DEFAULT)), LAND_MESH_CHOICES, LAND_MESH_DEFAULT)

static func write_land_mesh(word: String, path: String = CFG) -> bool:
	return word in LAND_MESH_CHOICES and store(LAND_MESH_KEY, word, path)

static func barrier_detail_in(path: String = CFG) -> String:
	return _word(stored(BARRIER_DETAIL_KEY, BARRIER_DETAIL_DEFAULT, path), BARRIER_DETAIL_CHOICES, BARRIER_DETAIL_DEFAULT)

static func write_barrier_detail(word: String, path: String = CFG) -> bool:
	return word in BARRIER_DETAIL_CHOICES and store(BARRIER_DETAIL_KEY, word, path)

static func barrier_detail_for(word: String, method: String) -> String:
	if word == "auto":
		return "full" if method == "forward_plus" else "light"
	return word

static func land_light_in(path: String = CFG) -> String:
	return str(lighting_in(path)[LAND_LIGHT_KEY])

static func live_land_light() -> String:
	return str(live_lighting()[LAND_LIGHT_KEY])

static func land_light_for(word: String, method: String) -> String:
	return "map" if method == "gl_compatibility" else word

static func write_land_light(word: String, path: String = CFG) -> bool:
	return word in LAND_LIGHT_CHOICES and store(LAND_LIGHT_KEY, word, path)

static func set_live_land_light(word: String) -> bool:
	if not word in LAND_LIGHT_CHOICES:
		return false
	ProjectSettings.set_setting("%s/%s" % [SECTION, LAND_LIGHT_KEY], word)
	return true

static func atmosphere_in(path: String = CFG) -> String:
	return _word(stored(ATMOSPHERE_KEY, ATMOSPHERE_DEFAULT, path), ATMOSPHERE_CHOICES, ATMOSPHERE_DEFAULT)

static func atmosphere_for(word: String, method: String) -> String:
	return "classic" if method == "gl_compatibility" else _word(word, ATMOSPHERE_CHOICES, ATMOSPHERE_DEFAULT)

static func write_atmosphere(word: String, path: String = CFG) -> bool:
	return word in ATMOSPHERE_CHOICES and store(ATMOSPHERE_KEY, word, path)

static func set_live_atmosphere(word: String) -> bool:
	if not word in ATMOSPHERE_CHOICES:
		return false
	ProjectSettings.set_setting("%s/%s" % [SECTION, ATMOSPHERE_KEY], word)
	return true

static func set_live_tree_kit(word: String) -> bool:
	if not word in TREE_CHOICES:
		return false
	ProjectSettings.set_setting("%s/%s" % [SECTION, TREES_KEY], word)
	return true

static func effective_land_light() -> String:
	return live_land_light()

static func apply_atmosphere(environment: Environment, enhanced: bool) -> void:
	environment.glow_enabled = enhanced
	environment.adjustment_enabled = enhanced
	if not enhanced:
		environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		environment.tonemap_exposure = 1.0
		environment.tonemap_white = 1.0
		return
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = ENHANCED_TONEMAP_EXPOSURE
	environment.tonemap_white = ENHANCED_TONEMAP_WHITE
	environment.glow_normalized = true
	environment.glow_intensity = ENHANCED_GLOW_INTENSITY
	environment.glow_strength = ENHANCED_GLOW_STRENGTH
	environment.glow_bloom = ENHANCED_GLOW_BLOOM
	environment.glow_hdr_threshold = ENHANCED_GLOW_THRESHOLD
	environment.glow_hdr_scale = ENHANCED_GLOW_SCALE
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	for level: int in ENHANCED_GLOW_LEVELS:
		environment.set_glow_level(level, ENHANCED_GLOW_LEVELS[level])
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = ENHANCED_CONTRAST
	environment.adjustment_saturation = ENHANCED_SATURATION

static func fit_glow(environment: Environment, drawn: Vector2i) -> void:
	if not environment.glow_enabled:
		return
	var side: int = maxi(drawn.x, drawn.y)
	for level: int in ENHANCED_GLOW_LEVELS:
		var held: float = ENHANCED_GLOW_LEVELS[level] if side >= 1 << (level + GLOW_MIPS_PAST_LEVEL) else 0.0
		if not is_equal_approx(environment.get_glow_level(level), held):
			environment.set_glow_level(level, held)

static func glow_least_side(environment: Environment) -> int:
	if environment == null or not environment.glow_enabled:
		return 1
	var highest: int = 0
	for level: int in range(GLOW_LEVELS):
		if environment.get_glow_level(level) > GLOW_LEVEL_SEEN:
			highest = level
	return 1 << (highest + GLOW_MIPS_PAST_LEVEL)

static func glow_fit(wanted: Vector2i, scale: float) -> Vector2i:
	var least: int = 1
	for enhanced: bool in [false, true]:
		var environment := Environment.new()
		apply_atmosphere(environment, enhanced)
		least = maxi(least, glow_least_side(environment))
	var drawn_side: float = maxf(float(maxi(wanted.x, wanted.y)) * scale, 1.0)
	return wanted * ceili(float(least) / drawn_side)

static func live_barrier_detail() -> String:
	var forced: String = OS.get_environment(BARRIER_DETAIL_ENV)
	if forced in ["full", "light"]:
		return forced
	var word: String = _word(live(BARRIER_DETAIL_KEY, BARRIER_DETAIL_DEFAULT), BARRIER_DETAIL_CHOICES, BARRIER_DETAIL_DEFAULT)
	return barrier_detail_for(word, RenderingServer.get_current_rendering_method())

static func lighting_value(row: String, value: Variant) -> Variant:
	var otherwise: Variant = LIGHTING_DEFAULTS.get(row)
	if otherwise is bool:
		return value if value is bool else otherwise
	var choices: Array[float]
	match row:
		"lantern_warmth":
			choices = LANTERN_WARMTH_CHOICES
		"sdfgi_energy":
			choices = SDFGI_ENERGY_CHOICES
		"ambient_fill":
			choices = AMBIENT_FILL_CHOICES
		_:
			return otherwise
	if value is float or value is int:
		for each: float in choices:
			if is_equal_approx(each, float(value)):
				return each
	return otherwise

static func lighting_for(mode: String, method: String, overrides: Dictionary = {}) -> Dictionary:
	var atmosphere: String = atmosphere_for(mode, method)
	var enhanced: bool = atmosphere == "enhanced"
	var land: String = "natural" if enhanced else LAND_LIGHT_DEFAULT
	var out: Dictionary = {ATMOSPHERE_KEY: atmosphere}
	out[LAND_LIGHT_KEY] = land_light_for(_word(overrides.get(LAND_LIGHT_KEY), LAND_LIGHT_CHOICES, land), method)
	for row: String in LIGHTING_ROWS:
		var fallback: Variant = enhanced if row in ["ssao", "ssr"] else LIGHTING_DEFAULTS[row]
		var value: Variant = overrides.get("light_" + row, fallback)
		if fallback is bool and value is not bool:
			value = fallback
		out[row] = lighting_value(row, value)
	if method != "forward_plus":
		for row: String in ["ssao", "ssr", "ssil", "sdfgi"]:
			out[row] = false
	return out

static func _lighting_keys() -> Array[String]:
	var keys: Array[String] = [LAND_LIGHT_KEY]
	for row: String in LIGHTING_ROWS:
		keys.append("light_" + row)
	return keys

static func _lighting_overrides(file: ConfigFile) -> Dictionary:
	var overrides: Dictionary = {}
	for key: String in _lighting_keys():
		if file.has_section_key(SECTION, key):
			overrides[key] = file.get_value(SECTION, key)
	return overrides

static func lighting_in(path: String = CFG, method: String = "forward_plus") -> Dictionary:
	var file: ConfigFile = RendererChoice._open(path)
	return lighting_for(str(file.get_value(SECTION, ATMOSPHERE_KEY, ATMOSPHERE_DEFAULT)), method, _lighting_overrides(file))

static func live_lighting(through_hold: bool = true) -> Dictionary:
	var overrides: Dictionary = {}
	for key: String in _lighting_keys():
		var value: Variant = live(key, null) if through_hold else chosen(key, null)
		if value != null:
			overrides[key] = value
	var method: String = RenderingServer.get_current_rendering_method()
	if through_hold and not overrides.has(LAND_LIGHT_KEY):
		overrides[LAND_LIGHT_KEY] = lighting_for(str(chosen(ATMOSPHERE_KEY, ATMOSPHERE_DEFAULT)), method)[LAND_LIGHT_KEY]
	var atmosphere: Variant = live(ATMOSPHERE_KEY, ATMOSPHERE_DEFAULT) if through_hold else chosen(ATMOSPHERE_KEY, ATMOSPHERE_DEFAULT)
	return lighting_for(str(atmosphere), method, overrides)

static func write_lighting(row: String, value: Variant, path: String = CFG) -> bool:
	if not row in LIGHTING_ROWS or typeof(lighting_value(row, value)) != typeof(value) or lighting_value(row, value) != value:
		return false
	return store("light_" + row, value, path)

static func set_live_lighting(row: String, value: Variant) -> bool:
	if not row in LIGHTING_ROWS or typeof(lighting_value(row, value)) != typeof(value) or lighting_value(row, value) != value:
		return false
	ProjectSettings.set_setting("%s/light_%s" % [SECTION, row], value)
	return true

static func apply_lighting(environment: Environment, values: Dictionary) -> float:
	var enhanced: bool = values[ATMOSPHERE_KEY] == "enhanced"
	apply_atmosphere(environment, enhanced)
	environment.ssr_enabled = values["ssr"]
	environment.ssr_max_steps = ENHANCED_SSR_STEPS
	environment.ssr_fade_in = ENHANCED_SSR_FADE_IN
	environment.ssr_fade_out = ENHANCED_SSR_FADE_OUT
	environment.ssr_depth_tolerance = ENHANCED_SSR_TOLERANCE
	environment.ssao_enabled = values["ssao"]
	environment.ssao_light_affect = ENHANCED_SSAO_LIGHT_AFFECT if enhanced and environment.ssao_enabled else 0.0
	environment.ssao_intensity = ENHANCED_SSAO_INTENSITY if enhanced else SSAO_INTENSITY
	environment.ssao_radius = ENHANCED_SSAO_RADIUS if enhanced else SSAO_RADIUS
	environment.ssao_power = ENHANCED_SSAO_POWER if enhanced else 1.5
	environment.ssao_detail = ENHANCED_SSAO_DETAIL if enhanced else 0.5
	environment.ssao_horizon = ENHANCED_SSAO_HORIZON
	environment.ssil_enabled = values["ssil"]
	environment.ssil_intensity = SSIL_INTENSITY
	environment.sdfgi_enabled = values["sdfgi"]
	environment.sdfgi_use_occlusion = values["sdfgi_occlusion"]
	environment.sdfgi_read_sky_light = values["sdfgi_sky"]
	environment.sdfgi_energy = values["sdfgi_energy"]
	return float(values["ambient_fill"]) if environment.sdfgi_enabled else 1.0

static func trial_lantern() -> bool:
	return OS.get_environment(TRIAL_LANTERN_ENV) != "0"

static func culture_floors() -> bool:
	var setting: String = "%s/%s" % [SECTION, CULTURE_FLOORS_KEY]
	if not ProjectSettings.has_setting(setting):
		ProjectSettings.set_setting(setting, stored(CULTURE_FLOORS_KEY, true))
	var value: Variant = live(CULTURE_FLOORS_KEY, true)
	return value if value is bool else true

static func _word(value: Variant, choices: Array[String], otherwise: String) -> String:
	var word: String = str(value)
	return word if word in choices else otherwise

static func window_mode_in(path: String = CFG) -> String:
	return mode_word(int(RendererChoice._open(path).get_value(WINDOW_SECTION, MODE_KEY, Window.MODE_WINDOWED)))

static func window_size_in(path: String = CFG) -> Vector2i:
	var file: ConfigFile = RendererChoice._open(path)
	var size := Vector2i(int(file.get_value(WINDOW_SECTION, WIDTH_KEY, 0)), int(file.get_value(WINDOW_SECTION, HEIGHT_KEY, 0)))
	return size if size.x > 0 and size.y > 0 else Vector2i.ZERO

static func write_window(word: String, size: Vector2i = Vector2i.ZERO, path: String = CFG) -> bool:
	if not word in WINDOW_CHOICES:
		return false
	var file: ConfigFile = RendererChoice._open(path)
	file.set_value(WINDOW_SECTION, MODE_KEY, WINDOW_MODES[word])
	if size.x > 0 and size.y > 0:
		file.set_value(WINDOW_SECTION, WIDTH_KEY, size.x)
		file.set_value(WINDOW_SECTION, HEIGHT_KEY, size.y)
	if file.save(path) != OK:
		return false
	return window_mode_in(path) == word and (size == Vector2i.ZERO or window_size_in(path) == size)

static func mode_word(mode: int) -> String:
	for word: String in WINDOW_MODES:
		if WINDOW_MODES[word] == mode:
			return word
	return "windowed"

static func window_sizes(screen: Vector2i) -> Array[Vector2i]:
	var sizes: Array[Vector2i] = []
	if screen.x <= 0 or screen.y <= 0:
		sizes.append(PROJECT_SIZE)
		return sizes
	sizes.append(screen)
	for size: Vector2i in SIZES:
		if size.x <= screen.x and size.y <= screen.y and size != screen:
			sizes.append(size)
	return sizes

static func size_name(size: Vector2i) -> String:
	return "%d × %d" % [size.x, size.y]

static func apply_window(window: Window, word: String, size: Vector2i = Vector2i.ZERO) -> void:
	if window == null or not word in WINDOW_CHOICES:
		return
	window.mode = WINDOW_MODES[word] as Window.Mode
	if word == "windowed" and size.x > 0 and size.y > 0:
		window.size = size
		window.move_to_center()

static func cache_max_in(path: String = CFG) -> Variant:
	return stored(CACHE_MAX_KEY, "", path)

static func write_cache_max(megabytes: int, path: String = CFG) -> bool:
	return megabytes >= 0 and store(CACHE_MAX_KEY, megabytes, path)

static func preset_rows(path: String = CFG) -> Dictionary:
	var scale: float = RendererChoice.scale_in(path)
	var trees: String = tree_kit_in(path)
	var overrides: Dictionary = _lighting_overrides(RendererChoice._open(path))
	return {"scale": scale if scale > 0.0 else 1.0, "fps": maxi(RendererChoice.fps_in(path), 0),
		"shadows": shadows_in(path), "props": prop_detail_in(path), "trees": trees if not trees.is_empty() else TREES_DEFAULT,
		"tree_shadows": tree_shadows_in(path), "land": _stored_land(path),
		"fine": stored(GROUND_FINE_KEY, "", path), "water": str(stored(WATER_KEY, "", path)),
		"house_detail": str(stored(HOUSE_DETAIL_KEY, "", path)),
		"atmosphere": str(stored(ATMOSPHERE_KEY, "", path)),
		"cascades": cascades_in(path) if not str(stored(CASCADES_KEY, "", path)).is_empty() else "",
		"anti_aliasing": str(stored(ANTI_ALIASING_KEY, "", path)),
		"warm_up": warm_up_in(path),
		"model_textures": model_textures_in(path) if not str(stored(TEXTURES_KEY, "", path)).is_empty() else "",
		"character_textures": character_textures_in(path), "full_textures": full_textures_in(path),
		"light_overrides": overrides, "land_light": land_light_in(path),
		"barrier": barrier_detail_in(path), "cache_max": cache_max_in(path)}

const WARM_SCOPE_KEY: String = "warm_scope"

static func warm_scope(path: String = CFG) -> String:
	var kept: String = str(stored(WARM_SCOPE_KEY, "", path))
	if kept in FeatureGroups.SCOPES:
		return kept
	var scope: String = warm_scope_of(preset_of(preset_rows(path)), lighting_in(path))
	store(WARM_SCOPE_KEY, scope, path)
	return scope

static func warm_scope_of(preset: String, lighting: Dictionary) -> String:
	match preset:
		"minimum", "laptop":
			return preset
		"balanced", "full":
			return "full"
	var groups: PackedStringArray = FeatureGroups.groups_of(lighting)
	if FeatureGroups.SDFGI in groups:
		return "full"
	return "laptop" if FeatureGroups.NORMAL_ROUGHNESS in groups else "minimum"

static func preset_of(rows: Dictionary) -> String:
	for name: String in PRESETS:
		var preset: Dictionary = PRESETS[name]
		var mode: String = preset["atmosphere"]
		var overrides: Dictionary = rows.get("light_overrides", {})
		if lighting_for(mode, "forward_plus", overrides) != lighting_for(mode, "forward_plus"):
			continue
		if is_equal_approx(float(rows.get("scale", -1.0)), float(preset["scale"])) and int(rows.get("fps", -1)) == int(preset["fps"]) \
				and rows.get("shadows") == preset["shadows"] and rows.get("props") == preset["props"] \
				and rows.get("trees") == preset["trees"] and rows.get("tree_shadows") == preset["tree_shadows"] \
				and str(rows.get("land", "")) in ["", preset["land"]] \
				and (rows.get("fine", "") is String or rows.get("fine") == preset["fine"]) \
				and str(rows.get("water", "")) in ["", preset["water"]] \
				and str(rows.get("house_detail", "")) in ["", preset["house_detail"]] \
				and str(rows.get("atmosphere", "")) in ["", preset["atmosphere"]] \
				and (rows.get("cascades", "") is String or rows.get("cascades") == preset["cascades"]) \
				and str(rows.get("anti_aliasing", "")) in ["", preset["anti_aliasing"]] \
				and PRESET_START_ROWS.all(func(row: String) -> bool:
					return not preset.has(row) or rows.get(row) == preset[row] or (row == "model_textures" and str(rows.get(row, "")).is_empty())):
			return name
	return "custom"

static func _reset_lighting(path: String) -> bool:
	var file: ConfigFile = RendererChoice._open(path)
	var keys: Array[String] = _lighting_keys()
	for key: String in keys:
		if file.has_section_key(SECTION, key):
			file.erase_section_key(SECTION, key)
	if file.save(path) != OK:
		return false
	if path == CFG:
		for key: String in keys:
			ProjectSettings.set_setting("%s/%s" % [SECTION, key], null)
	return true

static func initial_preset(name: String, path: String) -> bool:
	if not store_preset(name, path):
		return false
	if path == CFG:
		for key: String in [TEXTURES_KEY, CHARACTER_TEXTURES_KEY, FULL_TEXTURES_KEY]:
			ProjectSettings.set_setting("%s/%s" % [SECTION, key], stored(key, null, path))
	return true

static func store_preset(name: String, path: String = CFG) -> bool:
	if not PRESETS.has(name):
		return false
	var preset: Dictionary = PRESETS[name]
	var held: bool = RendererChoice.write_scale(float(preset["scale"]), path)
	held = RendererChoice.write_fps(int(preset["fps"]), path) and held
	held = write_shadows(bool(preset["shadows"]), path) and held
	held = write_prop_detail(str(preset["props"]), path) and held
	held = write_tree_shadows(str(preset["tree_shadows"]), path) and held
	held = write_land_detail(str(preset["land"]), path) and held
	held = write_ground_fine(bool(preset["fine"]), path) and held
	held = write_atmosphere(str(preset["atmosphere"]), path) and held
	held = _reset_lighting(path) and held
	held = write_water(str(preset["water"]), path) and held
	held = write_house_detail(str(preset["house_detail"]), path) and held
	held = write_cascades(int(preset["cascades"]), path) and held
	held = write_anti_aliasing(str(preset["anti_aliasing"]), path) and held
	held = write_model_textures(str(preset.get("model_textures", TEXTURES_DEFAULT)), path) and held
	if preset.has("character_textures"):
		held = write_character_textures(str(preset["character_textures"]), path) and held
	if preset.has("full_textures"):
		held = write_full_textures(bool(preset["full_textures"]), path) and held
	if preset.has("land_light"):
		held = write_land_light(str(preset["land_light"]), path) and held
	if preset.has("barrier"):
		held = write_barrier_detail(str(preset["barrier"]), path) and held
	held = write_land_mesh(str(preset.get("land_mesh", LAND_MESH_DEFAULT)), path) and held
	held = write_dynamic_scale(bool(preset.get("dynamic_scale", DYNAMIC_SCALE_DEFAULT)), path) and held
	return write_tree_kit(str(preset["trees"]), path) and held
