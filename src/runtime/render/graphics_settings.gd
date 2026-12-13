class_name GraphicsSettings
extends RefCounted


const CFG: String = RendererChoice.CFG
const SECTION: String = RendererChoice.AUTO_SECTION
const WARM_KEY: String = "warm_up"
const SHADOWS_KEY: String = "shadows"
const PROPS_KEY: String = GraphicsWords.DETAIL_KEY
const TREES_KEY: String = GraphicsWords.KIT_KEY
const TREE_SHADOWS_KEY: String = "tree_shadows"
## Graphics > Shadow cascades (PERF.40): how many slices the sun's shadow map is split into along the view. Four keep the
## shadows near the figure sharpest; two draw every caster into half as many maps (on the tour's Mirkwood leg 20 % fewer
## primitives on Full). The user, 2026-12-05: "In game make it a setting? For tests - sure": Laptop and Balanced 2, Full 4
## (its look as before), and the perf tours run with 2. MapLighting.lay_cascades() is the one writer of the sun's split.
const CASCADES_KEY: String = "shadow_cascades"
const CACHE_MAX_KEY: String = "memory/cache_max_mb"
const CASCADE_CHOICES: Array[int] = [2, 4]
const CASCADES_DEFAULT: int = 4
const DIM_KEY: String = "dim_unused"
const DIM_CHOICES: Array[int] = [0, 30, 10]
const TEXTURES_KEY: String = "model_textures"
const CULTURE_FLOORS_KEY: String = "culture_floors"
const LAND_FEATURES_KEY: String = "land_features"
## Graphics > Land detail (the laptop's frame cost of 2026-10-23): the land round the camera baked into textures of
## LandBake.DETAIL_TEXELS (low, medium, high) and ring 0 drawn from them, or drawn live per pixel (off; always on
## Compatibility). The look is the same; the levels' size is how sharp it stays close to.
const LAND_DETAIL_KEY: String = "land_detail"
const LAND_DETAIL_CHOICES: Array[String] = ["off", "low", "medium", "high"]
const LAND_DETAIL_DEFAULT: String = "medium"
## How finely ring 0 cuts each 2-unit lattice quad (WorldTerrain.ring0_arrays()): "4" (a vertex every 0.5, the cliffs' faces
## along their cut lines), "adaptive" (ring 0 as world-fixed tiles, Ring0Tiles: 4x4 only in the quads a cut crosses, the
## lattice's own two triangles elsewhere), "2" or "1" (the lattice itself), fewer triangles and coarser cliffs. In no preset.
## Adaptive by default (the user, 2026-10-23): the 4x4 look at about 2x2's cost (at 7014 70 k vertices against 590 k, 18-24 ms
## less GPU on the ThinkPad).
const LAND_MESH_KEY: String = "land_mesh"
const LAND_MESH_CHOICES: Array[String] = ["4", "adaptive", "2", "1"]
const LAND_MESH_DEFAULT: String = "adaptive"
## On as shipped (the user, 2026-10-21: landed on by default): the feature catalogue's dressing (FeatureDressing); Graphics >
## Land features or INDEMMA_FEATURE_DRESSING=0 turns it off.
const LAND_FEATURES_DEFAULT: bool = true
## Water (one row for the water's extras, at once, handed each frame by hand_water()): "plain" the water alone; "low" the foam at
## the banks and round things in the water, the light on shallow beds and the coast's surf (FEAT.376, the global `water_detail`)
## and the reflections (FEAT.377, water_ssr.gdshaderinc: banks, trees, far shores and swimmers mirrored at a glancing look, the
## global `water_ssr`, a ray's steps) with short rays; "high" the same with long ones. Plain in the laptop preset, low in balanced,
## high in full. Compatibility draws no reflections (its water works in sRGB, its screen copy is no lit scene); the rest it does.
const WATER_KEY: String = "water"
const WATER_CHOICES: Array[String] = ["plain", "low", "high"]
const WATER_DEFAULT: String = "low"
## How many steps a reflection ray takes at each choice.
const WATER_SSR_STEPS: Dictionary[String, int] = {"plain": 0, "low": 16, "high": 32}
## Graphics > Fine ground: the ground pictures' detail the land bake's texels lose, drawn live over the baked land near the
## camera (ground_surface.gdshaderinc gs_near_detail(): the cover read again and up to 24 picture reads a pixel within about
## 85 units of the camera). On but in the laptop preset;
## WorldTerrain hands it to the land's shader (hand_ground_fine()).
const GROUND_FINE_KEY: String = "ground_fine"
const GROUND_FINE_DEFAULT: bool = true
const DYNAMIC_SCALE_KEY: String = "dynamic_scale"
const DYNAMIC_SCALE_DEFAULT: bool = false
## Graphics > Barrier detail (FEAT.91 package 4; the user, 2026-10-25: "may be worth another performance setting?"): how much a
## barrier of growth draws (GrowthBarrier.plan()): full (every layer) or light (no scrub, no brambles, fewer and larger masses
## in the core, fewer stems), or auto: full on Forward+, light on Mobile and Compatibility. Rooms built from then on.
## INDEMMA_BARRIER_DETAIL=full|light holds for a run (the probes' A/B).
const BARRIER_DETAIL_KEY: String = "barrier_detail"
const BARRIER_DETAIL_CHOICES: Array[String] = ["auto", "full", "light"]
const BARRIER_DETAIL_DEFAULT: String = "auto"
const BARRIER_DETAIL_ENV: String = "INDEMMA_BARRIER_DETAIL"
## Graphics > Lighting (FEAT.373; the user, 2026-11-27: "Shall we enable them anyway?", then "I'd like setting to be in the
## graphics setting, with an explanation what is what"): Godot's own indirect light as rows of their own, each with a note
## saying what it does. Off as shipped: the flat ambient and the hand fills of MapLighting alone, as before.
##   ssao             screen-space ambient occlusion: corners, gaps and contact with the ground darken
##   ssil             screen-space indirect light: lit surfaces tint and brighten their neighbours (only what is on screen)
##   sdfgi            SDFGI, light bounced through a coarse copy of the world round the camera ("World light")
##   sdfgi_occlusion  SDFGI darkens what its coarse cells hide (the hard dark wedge in the Pony's first pictures)
##   sdfgi_sky        the sky's light bounces too (the blue cast on flat rock in the first pictures)
##   sdfgi_energy     how strongly the bounced light shows
##   ambient_fill     the flat ambient's share while World light draws: lower lets SDFGI do the work
## Forward+ only: Mobile and Compatibility draw none of them whatever they say. Applies at once (apply_lighting()). In no
## preset while a trial. Stored as [indemma] light_<row>.
const LIGHTING_ROWS: Array[String] = ["ssao", "ssil", "sdfgi", "sdfgi_occlusion", "sdfgi_sky", "sdfgi_energy", "ambient_fill"]
const LIGHTING_DEFAULTS: Dictionary[String, Variant] = {"ssao": false, "ssil": false, "sdfgi": false, "sdfgi_occlusion": true,
	"sdfgi_sky": true, "sdfgi_energy": 0.8, "ambient_fill": 1.0}
const SDFGI_ENERGY_CHOICES: Array[float] = [0.6, 0.8, 1.0, 1.2]
const AMBIENT_FILL_CHOICES: Array[float] = [1.0, 0.85, 0.7, 0.5]
## Kept below Godot's defaults (SSAO 2.0): nothing may darken the view much (readability over atmosphere).
const SSAO_INTENSITY: float = 1.2
const SSAO_RADIUS: float = 1.0
const SSIL_INTENSITY: float = 0.8
## The trial's lantern (FEAT.373; the user, 2026-11-27: "give the char a default lighting item ... for the trial give the
## player a lantern"): the character carries a lit lantern (CarriedLight.TRIAL) until MUME lists its equipment (FIX.844:
## then the light it really carries). The room's light is MUME's prompt symbol's alone (MapLighting.lantern_need()). On;
## INDEMMA_TRIAL_LANTERN=0 takes the figure's lantern away for a run.
const TRIAL_LANTERN_ENV: String = "INDEMMA_TRIAL_LANTERN"
## Graphics > Sky clouds (FEAT.378; the user, 2026-11-27): the open sky's clouds drawn flat (the dome's one noise layer) or
## volumetric (the same clouds ray-marched in the sky's half-resolution pass, SkyDome: about 4-7 ms more a frame on a
## mid-range desktop GPU while the sky is in view). Flat as shipped and in the Laptop and Balanced presets; Compatibility
## always draws flat (sky_clouds_for()). Applies at once.
const SKY_CLOUDS_KEY: String = "sky_clouds"
const SKY_CLOUDS_CHOICES: Array[String] = ["flat", "volumetric"]
const SKY_CLOUDS_DEFAULT: String = "flat"
## Graphics > Land light (FEAT.382 C; the user, 2026-11-27: "Lets turn it on!" -- "For some modes?"): Map, the land unshaded and
## lit as a relief map by the rooms' light copied in (as it always was), or Natural, the land lit by the renderer as a room is:
## the sun with its shadows, the sky's share of the ambient, SSAO/SSIL/SDFGI (the Lighting rows) reaching it. Map as shipped and
## in every preset until the user has judged the pictures; Compatibility always draws Map (land_light_for()). Applies at once.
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
const ENHANCED_CONTRAST: float = 1.0
const ENHANCED_SATURATION: float = 1.06
const ENHANCED_SSAO_RADIUS: float = 1.25
const ENHANCED_SSAO_INTENSITY: float = 1.85
const ENHANCED_SSAO_POWER: float = 1.65
const ENHANCED_SSAO_DETAIL: float = 0.55
const ENHANCED_SSAO_HORIZON: float = 0.06
const ENHANCED_SSR_STEPS: int = 48
const ENHANCED_SSR_FADE_IN: float = 0.15
const ENHANCED_SSR_FADE_OUT: float = 1.5
const ENHANCED_SSR_TOLERANCE: float = 0.25
const TEXTURE_CHOICES: Array[String] = ["high", "low"]
const TEXTURES_DEFAULT: String = "high"
## Graphics > Full-quality textures (FEAT.148; the user, 2026-10-29): off (the default), model pictures are VRAM-compressed with
## mipmaps as the import makes them (about 4x less memory); on, they are built at the start uncompressed, with mipmaps, from
## the original pictures (FullTextures). Read at the start: a change takes effect after a restart.
const FULL_TEXTURES_KEY: String = "full_textures"
const FULL_TEXTURES_DEFAULT: bool = false
## Graphics > Character textures (FEAT.102; the user, 2026-10-23): the texture tier of player-race bodies (the player,
## other players, NPCs of playable races): low 1024 px, medium 2048, high 4096 (CharacterTextures). Ordinary mobs keep
## 1024 whatever it says, flagged big mobs 2048 at most; Compatibility (the web) always reads low. Not "character_textures",
## the key the Model textures row had before 2026-10-11 and still reads.
const CHARACTER_TEXTURES_KEY: String = "character_texture_tier"
const CHARACTER_TEXTURE_CHOICES: Array[String] = ["low", "medium", "high"]
const CHARACTER_TEXTURES_DEFAULT: String = "medium"

const WARM_CHOICES: Array[String] = ["auto", "on", "off"]
const PROP_CHOICES: Array[String] = GraphicsWords.DETAILS
const TREE_CHOICES: Array[String] = GraphicsWords.KIT_CHOICES
## Tree shadows, every tree's, kit or classic, apart from the Shadows row (which, off, still turns every shadow off):
## none, only the trees near the body (DrawReach.TREE_SHADOW_NEAR), or all.
const TREE_SHADOW_CHOICES: Array[String] = ["off", "near", "all"]
## What a missing or unreadable value is.
const WARM_DEFAULT: String = "auto"
const SHADOWS_DEFAULT: bool = true
const PROPS_DEFAULT: String = GraphicsWords.DETAIL_DEFAULT
const TREES_DEFAULT: String = "full"
const TREE_SHADOWS_DEFAULT: String = "all"

# --- The window ------------------------------------------------------------------------------------------------------

const WINDOW_SECTION: String = "display"
const MODE_KEY: String = "window/size/mode"
const WIDTH_KEY: String = "window/size/window_width_override"
const HEIGHT_KEY: String = "window/size/window_height_override"
## The row's words, and the engine's mode for each: "fullscreen" is the exclusive one; "borderless" Godot's
## MODE_FULLSCREEN, a window without decorations over the whole screen.
const WINDOW_CHOICES: Array[String] = ["windowed", "fullscreen", "borderless"]
const WINDOW_MODES: Dictionary[String, int] = {"windowed": Window.MODE_WINDOWED,
	"fullscreen": Window.MODE_EXCLUSIVE_FULLSCREEN, "borderless": Window.MODE_FULLSCREEN}
## Window sizes offered, those that fit the screen (window_sizes()).
const SIZES: Array[Vector2i] = [Vector2i(3840, 2160), Vector2i(2560, 1600), Vector2i(2560, 1440), Vector2i(1920, 1200),
	Vector2i(1920, 1080), Vector2i(1680, 1050), Vector2i(1600, 900), Vector2i(1440, 900), Vector2i(1366, 768),
	Vector2i(1280, 800), Vector2i(1280, 720), Vector2i(1024, 768)]
## The project's own window (project.godot), where the screen is unknown (headless).
const PROJECT_SIZE := Vector2i(1280, 800)

const PRESETS: Dictionary[String, Dictionary] = {
	"minimum": {"scale": 0.5, "fps": 30, "shadows": false, "props": "near", "trees": "light", "tree_shadows": "off",
		"land": "off", "fine": false, "water": "plain", "clouds": "flat", "atmosphere": "classic", "cascades": 2, "warm_up": "off",
		"model_textures": "low", "character_textures": "low", "full_textures": false, "land_light": "map",
		"barrier": "light", "cache_max": 2048},
	"laptop": {"scale": 0.7, "fps": 30, "shadows": false, "props": "near", "trees": "light", "tree_shadows": "off",
		"land": "low", "fine": false, "water": "plain", "clouds": "flat", "atmosphere": "classic", "cascades": 2, "cache_max": 3072},
	"balanced": {"scale": 0.75, "fps": 60, "shadows": true, "props": "normal", "trees": "full", "tree_shadows": "near",
		"land": "medium", "fine": true, "water": "low", "clouds": "flat", "atmosphere": "enhanced", "cascades": 2, "cache_max": 0},
	"full": {"scale": 1.0, "fps": 0, "shadows": true, "props": "far", "trees": "full", "tree_shadows": "all", "land": "high",
		"fine": true, "water": "high", "clouds": "volumetric", "atmosphere": "enhanced", "cascades": 4, "cache_max": 0},
}
const PRESET_START_ROWS: Array[String] = ["warm_up", "model_textures", "character_textures", "full_textures", "land_light",
	"barrier"]
const PRESET_NAMES: Dictionary[String, String] = {"minimum": "Minimum", "laptop": "Laptop", "balanced": "Balanced", "full": "Full",
	"custom": "Custom"}

# --- Reading and writing ---------------------------------------------------------------------------------------------

## The value under [indemma] `key` in the file at `path`, `otherwise` where none.
static func stored(key: String, otherwise: Variant, path: String = CFG) -> Variant:
	return RendererChoice._open(path).get_value(SECTION, key, otherwise)

## Writes [indemma] `key` = `value` to the file at `path`, everything else in it kept; for the game's own file the
## running setting too. Whether it holds there now.
static func store(key: String, value: Variant, path: String = CFG) -> bool:
	var file: ConfigFile = RendererChoice._open(path)
	file.set_value(SECTION, key, value)
	if file.save(path) != OK:
		return false
	if path == CFG:
		ProjectSettings.set_setting("%s/%s" % [SECTION, key], value)
	return stored(key, null, path) == value

const START_KEYS: Array[String] = [WARM_KEY, SHADOWS_KEY, PROPS_KEY, TREES_KEY, TREE_SHADOWS_KEY, CASCADES_KEY, LAND_DETAIL_KEY,
	WATER_KEY, GROUND_FINE_KEY, SKY_CLOUDS_KEY, ATMOSPHERE_KEY, LAND_LIGHT_KEY, TEXTURES_KEY, CHARACTER_TEXTURES_KEY, BARRIER_DETAIL_KEY,
	FULL_TEXTURES_KEY, CACHE_MAX_KEY]

static func forget(key: String, path: String = CFG) -> void:
	RendererChoice._forget_keys(path, [[SECTION, key]])

static func forget_start_rows(path: String = CFG) -> void:
	RendererChoice.forget_scale(path)
	RendererChoice.forget_fps(path)
	for key: String in START_KEYS:
		forget(key, path)

## The running game's value of `key`: what the start read from CFG, or what a write since set.
static func live(key: String, otherwise: Variant) -> Variant:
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

## The sun's shadow cascades stored (CASCADE_CHOICES), CASCADES_DEFAULT where none or another number is.
static func cascades_in(path: String = CFG) -> int:
	return cascades_count(stored(CASCADES_KEY, CASCADES_DEFAULT, path))

static func live_cascades() -> int:
	return cascades_count(live(CASCADES_KEY, CASCADES_DEFAULT))

static func write_cascades(count: int, path: String = CFG) -> bool:
	return count in CASCADE_CHOICES and store(CASCADES_KEY, count, path)

static func cascades_count(value: Variant) -> int:
	return int(value) if (value is int or value is float) and int(value) in CASCADE_CHOICES else CASCADES_DEFAULT

static func dim_fps_in(path: String = CFG) -> int:
	return dim_fps(stored(DIM_KEY, UnseenWindow.DIM_FPS, path))

static func live_dim_fps() -> int:
	return dim_fps(live(DIM_KEY, UnseenWindow.DIM_FPS))

static func write_dim_fps(fps: int, path: String = CFG) -> bool:
	return fps in DIM_CHOICES and store(DIM_KEY, fps, path)

static func dim_fps(value: Variant) -> int:
	return int(value) if (value is int or value is float) and int(value) in DIM_CHOICES else UnseenWindow.DIM_FPS

static func prop_detail_in(path: String = CFG) -> String:
	return _word(stored(PROPS_KEY, PROPS_DEFAULT, path), PROP_CHOICES, PROPS_DEFAULT)

static func live_prop_detail() -> String:
	return GraphicsWords.live_detail()

static func write_prop_detail(word: String, path: String = CFG) -> bool:
	return word in PROP_CHOICES and store(PROPS_KEY, word, path)

static func tree_kit_in(path: String = CFG) -> String:
	return tree_word(stored(TREES_KEY, "", path))

static func live_tree_kit() -> String:
	return tree_word(live(TREES_KEY, ""))

static func write_tree_kit(word: String, path: String = CFG) -> bool:
	return word in TREE_CHOICES and store(TREES_KEY, word, path)

static func tree_word(value: Variant) -> String:
	return GraphicsWords.kit_word(value)

## The tree shadows stored ("off", "near", "all"). Where none is (a file of before 2026-10-21), what the rows then
## stood for: off with the Shadows row off, near for Kit (light) (its kit trees cast none), else all -- so a stored
## preset still reads as itself.
static func tree_shadows_in(path: String = CFG) -> String:
	return tree_shadows_word(stored(TREE_SHADOWS_KEY, "", path), stored(TREES_KEY, "", path), shadows_in(path))

static func live_tree_shadows() -> String:
	return tree_shadows_word(live(TREE_SHADOWS_KEY, ""), live(TREES_KEY, ""), live_shadows())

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
	# Existing scenes and rig pools retain their textures until the next start. Keep new
	# bodies on that same quality for this run too; the override file selects the next run.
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

## As write_model_textures(): the textures read keep their quality, so this run keeps the one it started with.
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

## As write_model_textures(): the bodies built and pooled keep their textures, so this run keeps the tier it started
## with and the next start reads the new one.
static func write_character_textures(word: String, path: String = CFG) -> bool:
	if not word in CHARACTER_TEXTURE_CHOICES:
		return false
	var current: String = live_character_textures()
	var written: bool = store(CHARACTER_TEXTURES_KEY, word, path)
	if path == CFG:
		ProjectSettings.set_setting("%s/%s" % [SECTION, CHARACTER_TEXTURES_KEY], current)
	return written

## Whether the rooms built from now on draw the feature catalogue's dressing (FeatureDressing: the boulders, scree, crags,
## ruined walls and thickets the rooms' words name). On unless turned off (LAND_FEATURES_DEFAULT).
static func land_features_in(path: String = CFG) -> bool:
	var value: Variant = stored(LAND_FEATURES_KEY, LAND_FEATURES_DEFAULT, path)
	return value if value is bool else LAND_FEATURES_DEFAULT

static func live_land_features() -> bool:
	var value: Variant = live(LAND_FEATURES_KEY, LAND_FEATURES_DEFAULT)
	return value if value is bool else LAND_FEATURES_DEFAULT

static func write_land_features(on: bool, path: String = CFG) -> bool:
	return store(LAND_FEATURES_KEY, on, path)

static func ground_fine_in(path: String = CFG) -> bool:
	var value: Variant = stored(GROUND_FINE_KEY, GROUND_FINE_DEFAULT, path)
	return value if value is bool else GROUND_FINE_DEFAULT

static func live_ground_fine() -> bool:
	var value: Variant = live(GROUND_FINE_KEY, GROUND_FINE_DEFAULT)
	return value if value is bool else GROUND_FINE_DEFAULT

static func write_ground_fine(on: bool, path: String = CFG) -> bool:
	return store(GROUND_FINE_KEY, on, path)

static func dynamic_scale_in(path: String = CFG) -> bool:
	var value: Variant = stored(DYNAMIC_SCALE_KEY, DYNAMIC_SCALE_DEFAULT, path)
	return value if value is bool else DYNAMIC_SCALE_DEFAULT

static func live_dynamic_scale() -> bool:
	var value: Variant = live(DYNAMIC_SCALE_KEY, DYNAMIC_SCALE_DEFAULT)
	return value if value is bool else DYNAMIC_SCALE_DEFAULT

static func write_dynamic_scale(on: bool, path: String = CFG) -> bool:
	return store(DYNAMIC_SCALE_KEY, on, path)

## Hands Graphics > Fine ground to the land's ring materials (`ground_fine_on`) where it is not what they hold: every frame
## (WorldTerrain), so a change in the dialog shows at once. On a change the rooms' floors get it too, as the global `ground_fine` (a
## town street's parallax, terrain_body.gdshaderinc); both start on (the uniform's and the global's defaults), so they stay one.
static func hand_ground_fine(materials: Array[ShaderMaterial]) -> void:
	var on: bool = live_ground_fine()
	var changed: bool = false
	for each: ShaderMaterial in materials:
		if each.get_shader_parameter("ground_fine_on") != on:
			each.set_shader_parameter("ground_fine_on", on)
			changed = true
	if changed:
		RenderingServer.global_shader_parameter_set("ground_fine", on)

static func water_in(path: String = CFG) -> String:
	return _word(stored(WATER_KEY, WATER_DEFAULT, path), WATER_CHOICES, WATER_DEFAULT)

static func live_water() -> String:
	return _word(live(WATER_KEY, WATER_DEFAULT), WATER_CHOICES, WATER_DEFAULT)

static func write_water(word: String, path: String = CFG) -> bool:
	return word in WATER_CHOICES and store(WATER_KEY, word, path)

## The steps a water reflection ray takes on the renderer `method` for the choice `word`: none on Compatibility.
static func water_ssr_steps(word: String, method: String) -> int:
	return 0 if method == "gl_compatibility" else int(WATER_SSR_STEPS.get(word, 0))

## Whether the choice `word` draws the water's foam, bed light and surf (the global `water_detail`): all but Plain.
static func water_detail(word: String) -> bool:
	return word != "plain"

## Hands Graphics > Water to the water shaders (the globals `water_ssr` and `water_detail`) where it differs from `held` (what the
## caller handed last, as water_ssr_steps() * 2 + detail; -1 at first): each frame (WorldTerrain), so a change in the dialog shows
## at once. What it holds now.
static func hand_water(held: int) -> int:
	var word: String = live_water()
	var steps: int = water_ssr_steps(word, RenderPath.method())
	var detail: bool = water_detail(word)
	var now: int = steps * 2 + (1 if detail else 0)
	if now != held:
		RenderingServer.global_shader_parameter_set("water_ssr", float(steps))
		RenderingServer.global_shader_parameter_set("water_detail", 1.0 if detail else 0.0)
	return now

static func land_detail_in(path: String = CFG) -> String:
	return _word(stored(LAND_DETAIL_KEY, LAND_DETAIL_DEFAULT, path), LAND_DETAIL_CHOICES, LAND_DETAIL_DEFAULT)

static func live_land_detail() -> String:
	return _word(live(LAND_DETAIL_KEY, LAND_DETAIL_DEFAULT), LAND_DETAIL_CHOICES, LAND_DETAIL_DEFAULT)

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

## What `word` (BARRIER_DETAIL_CHOICES) draws under the renderer `method`: "full" or "light"; auto is full on Forward+ only.
static func barrier_detail_for(word: String, method: String) -> String:
	if word == "auto":
		return "full" if method == "forward_plus" else "light"
	return word

## What the rooms built now draw: the environment's word for the run, else the row's, under the running renderer.
static func sky_clouds_in(path: String = CFG) -> String:
	return _word(stored(SKY_CLOUDS_KEY, SKY_CLOUDS_DEFAULT, path), SKY_CLOUDS_CHOICES, SKY_CLOUDS_DEFAULT)

## The clouds the running game draws: the stored choice, flat on Compatibility (no half-resolution sky pass there).
static func live_sky_clouds() -> String:
	var word: String = _word(live(SKY_CLOUDS_KEY, SKY_CLOUDS_DEFAULT), SKY_CLOUDS_CHOICES, SKY_CLOUDS_DEFAULT)
	return sky_clouds_for(word, RenderingServer.get_current_rendering_method())

## The clouds drawn for the choice `word` on the rendering method `method`.
static func sky_clouds_for(word: String, method: String) -> String:
	return "flat" if method == "gl_compatibility" else word

static func write_sky_clouds(word: String, path: String = CFG) -> bool:
	return word in SKY_CLOUDS_CHOICES and store(SKY_CLOUDS_KEY, word, path)

static func land_light_in(path: String = CFG) -> String:
	return _word(stored(LAND_LIGHT_KEY, LAND_LIGHT_DEFAULT, path), LAND_LIGHT_CHOICES, LAND_LIGHT_DEFAULT)

## The land light the running game draws: the stored choice (or this run's, set_live_land_light()), Map on Compatibility.
static func live_land_light() -> String:
	var word: String = _word(live(LAND_LIGHT_KEY, LAND_LIGHT_DEFAULT), LAND_LIGHT_CHOICES, LAND_LIGHT_DEFAULT)
	return land_light_for(word, RenderingServer.get_current_rendering_method())

## The land light drawn for the choice `word` on the rendering method `method`: Natural only where the land's lit variant is
## built and its pieces have their room (Forward+, Mobile); Compatibility's land is at its sampler limit already.
static func land_light_for(word: String, method: String) -> String:
	return "map" if method == "gl_compatibility" else word

static func write_land_light(word: String, path: String = CFG) -> bool:
	return word in LAND_LIGHT_CHOICES and store(LAND_LIGHT_KEY, word, path)

## Sets the land light for this run only, nothing written (captures); false for a word not offered.
static func set_live_land_light(word: String) -> bool:
	if not word in LAND_LIGHT_CHOICES:
		return false
	ProjectSettings.set_setting("%s/%s" % [SECTION, LAND_LIGHT_KEY], word)
	return true

static func atmosphere_in(path: String = CFG) -> String:
	return _word(stored(ATMOSPHERE_KEY, ATMOSPHERE_DEFAULT, path), ATMOSPHERE_CHOICES, ATMOSPHERE_DEFAULT)

static func live_atmosphere() -> String:
	var word: String = _word(live(ATMOSPHERE_KEY, ATMOSPHERE_DEFAULT), ATMOSPHERE_CHOICES, ATMOSPHERE_DEFAULT)
	return atmosphere_for(word, RenderingServer.get_current_rendering_method())

static func atmosphere_for(word: String, method: String) -> String:
	return "classic" if method == "gl_compatibility" else _word(word, ATMOSPHERE_CHOICES, ATMOSPHERE_DEFAULT)

static func write_atmosphere(word: String, path: String = CFG) -> bool:
	return word in ATMOSPHERE_CHOICES and store(ATMOSPHERE_KEY, word, path)

static func set_live_atmosphere(word: String) -> bool:
	if not word in ATMOSPHERE_CHOICES:
		return false
	ProjectSettings.set_setting("%s/%s" % [SECTION, ATMOSPHERE_KEY], word)
	return true

static func effective_land_light() -> String:
	var method: String = RenderingServer.get_current_rendering_method()
	if atmosphere_for(live_atmosphere(), method) == "enhanced":
		return land_light_for("natural", method)
	return live_land_light()

static func apply_atmosphere(environment: Environment, mode: String, method: String) -> bool:
	var on: bool = atmosphere_for(mode, method) == "enhanced"
	var forward: bool = method == "forward_plus"
	if not on:
		environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		environment.tonemap_exposure = 1.0
		environment.tonemap_white = 1.0
		environment.glow_enabled = false
		environment.adjustment_enabled = false
		environment.ssr_enabled = false
		return false
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.tonemap_exposure = ENHANCED_TONEMAP_EXPOSURE
	environment.tonemap_white = ENHANCED_TONEMAP_WHITE
	environment.glow_enabled = true
	environment.glow_normalized = true
	environment.glow_intensity = ENHANCED_GLOW_INTENSITY
	environment.glow_strength = ENHANCED_GLOW_STRENGTH
	environment.glow_bloom = ENHANCED_GLOW_BLOOM
	environment.glow_hdr_threshold = ENHANCED_GLOW_THRESHOLD
	environment.glow_hdr_scale = ENHANCED_GLOW_SCALE
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.set_glow_level(1, 0.2)
	environment.set_glow_level(2, 0.65)
	environment.set_glow_level(3, 0.55)
	environment.set_glow_level(4, 0.25)
	environment.set_glow_level(5, 0.08)
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = ENHANCED_CONTRAST
	environment.adjustment_saturation = ENHANCED_SATURATION
	environment.ssr_enabled = forward
	environment.ssr_max_steps = ENHANCED_SSR_STEPS
	environment.ssr_fade_in = ENHANCED_SSR_FADE_IN
	environment.ssr_fade_out = ENHANCED_SSR_FADE_OUT
	environment.ssr_depth_tolerance = ENHANCED_SSR_TOLERANCE
	if forward:
		environment.ssao_enabled = true
		environment.ssao_radius = ENHANCED_SSAO_RADIUS
		environment.ssao_intensity = ENHANCED_SSAO_INTENSITY
		environment.ssao_power = ENHANCED_SSAO_POWER
		environment.ssao_detail = ENHANCED_SSAO_DETAIL
		environment.ssao_horizon = ENHANCED_SSAO_HORIZON
	return true

static func live_barrier_detail() -> String:
	var forced: String = OS.get_environment(BARRIER_DETAIL_ENV)
	if forced in ["full", "light"]:
		return forced
	var word: String = _word(live(BARRIER_DETAIL_KEY, BARRIER_DETAIL_DEFAULT), BARRIER_DETAIL_CHOICES, BARRIER_DETAIL_DEFAULT)
	return barrier_detail_for(word, RenderingServer.get_current_rendering_method())

## `value` as row `row` of LIGHTING_ROWS takes it: a bool for the switches, one of the choices for the strength and the fill;
## the row's default where it is none of these.
static func lighting_value(row: String, value: Variant) -> Variant:
	var otherwise: Variant = LIGHTING_DEFAULTS.get(row)
	if otherwise is bool:
		return value if value is bool else otherwise
	var choices: Array[float] = SDFGI_ENERGY_CHOICES if row == "sdfgi_energy" else AMBIENT_FILL_CHOICES
	if value is float or value is int:
		for each: float in choices:
			if is_equal_approx(each, float(value)):
				return each
	return otherwise

static func lighting_in(path: String = CFG) -> Dictionary:
	var out: Dictionary = {}
	for row: String in LIGHTING_ROWS:
		out[row] = lighting_value(row, stored("light_" + row, LIGHTING_DEFAULTS[row], path))
	return out

static func live_lighting() -> Dictionary:
	var out: Dictionary = {}
	for row: String in LIGHTING_ROWS:
		out[row] = lighting_value(row, live("light_" + row, LIGHTING_DEFAULTS[row]))
	return out

## Writes row `row` = `value`; false for a row or value not offered.
static func write_lighting(row: String, value: Variant, path: String = CFG) -> bool:
	if not row in LIGHTING_ROWS or typeof(lighting_value(row, value)) != typeof(value) or lighting_value(row, value) != value:
		return false
	return store("light_" + row, value, path)

## Sets row `row` for this run only, nothing written (the capture console's #graphics); false for a row or value not offered.
static func set_live_lighting(row: String, value: Variant) -> bool:
	if not row in LIGHTING_ROWS or typeof(lighting_value(row, value)) != typeof(value) or lighting_value(row, value) != value:
		return false
	ProjectSettings.set_setting("%s/light_%s" % [SECTION, row], value)
	return true

## Sets `environment`'s SSAO, SSIL and SDFGI from the rows `values` (lighting_in()) under the renderer `method`: none but on
## Forward+. Returns the flat ambient's share to draw (ambient_fill while SDFGI draws, else 1).
static func apply_lighting(environment: Environment, values: Dictionary, method: String) -> float:
	var forward: bool = method == "forward_plus"
	environment.ssao_enabled = forward and bool(values.get("ssao", false))
	environment.ssao_intensity = SSAO_INTENSITY
	environment.ssao_radius = SSAO_RADIUS
	environment.ssil_enabled = forward and bool(values.get("ssil", false))
	environment.ssil_intensity = SSIL_INTENSITY
	environment.sdfgi_enabled = forward and bool(values.get("sdfgi", false))
	environment.sdfgi_use_occlusion = bool(values.get("sdfgi_occlusion", true))
	environment.sdfgi_read_sky_light = bool(values.get("sdfgi_sky", true))
	environment.sdfgi_energy = float(values.get("sdfgi_energy", LIGHTING_DEFAULTS["sdfgi_energy"]))
	return float(values.get("ambient_fill", 1.0)) if environment.sdfgi_enabled else 1.0

## Whether the character carries the trial's lantern (TRIAL_LANTERN_ENV).
static func trial_lantern() -> bool:
	return OS.get_environment(TRIAL_LANTERN_ENV) != "0"

## Whether a paved room of a people with a floor of its own lays it (CultureFloors; the ground shader's culture_floor). On
## unless [indemma] `culture_floors = false` in the renderer file: a texture in the ground shader once came before an iGPU
## hang (2026-10-05), so it can be turned off without a build. Read from the file once a run and kept as the running
## setting (live()), as the other rows are.
static func culture_floors() -> bool:
	var setting: String = "%s/%s" % [SECTION, CULTURE_FLOORS_KEY]
	if not ProjectSettings.has_setting(setting):
		ProjectSettings.set_setting(setting, stored(CULTURE_FLOORS_KEY, true))
	var value: Variant = live(CULTURE_FLOORS_KEY, true)
	return value if value is bool else true

static func _word(value: Variant, choices: Array[String], otherwise: String) -> String:
	var word: String = str(value)
	return word if word in choices else otherwise

# --- The window ------------------------------------------------------------------------------------------------------

## The window mode stored, as a word of WINDOW_CHOICES ("windowed" where none is).
static func window_mode_in(path: String = CFG) -> String:
	return mode_word(int(RendererChoice._open(path).get_value(WINDOW_SECTION, MODE_KEY, Window.MODE_WINDOWED)))

## The stored window size, Vector2i.ZERO where none is.
static func window_size_in(path: String = CFG) -> Vector2i:
	var file: ConfigFile = RendererChoice._open(path)
	var size := Vector2i(int(file.get_value(WINDOW_SECTION, WIDTH_KEY, 0)), int(file.get_value(WINDOW_SECTION, HEIGHT_KEY, 0)))
	return size if size.x > 0 and size.y > 0 else Vector2i.ZERO

## Writes the window's mode (a word of WINDOW_CHOICES) and, where given, its size (for windowed), as the engine's
## own settings, read before the next start opens its window. Whether both hold there now.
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
	return "windowed" # maximized and minimized count as windowed

## The sizes a window may take on a screen of `screen`: those of SIZES that fit it, the screen's own first; the
## project's own where the screen is unknown.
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

## Puts `window` in the mode `word`, at `size` where windowed (centred on its screen).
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
	return {"scale": scale if scale > 0.0 else 1.0, "fps": maxi(RendererChoice.fps_in(path), 0),
		"shadows": shadows_in(path), "props": prop_detail_in(path), "trees": trees if not trees.is_empty() else TREES_DEFAULT,
		"tree_shadows": tree_shadows_in(path), "land": str(stored(LAND_DETAIL_KEY, "", path)),
		"fine": stored(GROUND_FINE_KEY, "", path), "water": str(stored(WATER_KEY, "", path)),
		"clouds": str(stored(SKY_CLOUDS_KEY, "", path)),
		"atmosphere": str(stored(ATMOSPHERE_KEY, "", path)),
		"cascades": cascades_in(path) if not str(stored(CASCADES_KEY, "", path)).is_empty() else "",
		"warm_up": warm_up_in(path), "model_textures": model_textures_in(path),
		"character_textures": character_textures_in(path), "full_textures": full_textures_in(path),
		"land_light": land_light_in(path), "barrier": barrier_detail_in(path), "cache_max": cache_max_in(path)}

static func preset_of(rows: Dictionary) -> String:
	for name: String in PRESETS:
		var preset: Dictionary = PRESETS[name]
		if is_equal_approx(float(rows.get("scale", -1.0)), float(preset["scale"])) and int(rows.get("fps", -1)) == int(preset["fps"]) \
				and rows.get("shadows") == preset["shadows"] and rows.get("props") == preset["props"] \
				and rows.get("trees") == preset["trees"] and rows.get("tree_shadows") == preset["tree_shadows"] \
				and str(rows.get("land", "")) in ["", preset["land"]] \
				and (rows.get("fine", "") is String or rows.get("fine") == preset["fine"]) \
				and str(rows.get("water", "")) in ["", preset["water"]] \
				and str(rows.get("clouds", "")) in ["", preset["clouds"]] \
				and str(rows.get("atmosphere", "")) in ["", preset["atmosphere"]] \
				and (rows.get("cascades", "") is String or rows.get("cascades") == preset["cascades"]) \
				and (rows.get("cache_max", "") is String or TypedRead.int_val(rows.get("cache_max")) == int(preset["cache_max"])) \
				and PRESET_START_ROWS.all(func(row: String) -> bool: return not preset.has(row) or rows.get(row) == preset[row]):
			return name
	return "custom"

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
	held = write_sky_clouds(str(preset["clouds"]), path) and held
	held = write_atmosphere(str(preset["atmosphere"]), path) and held
	held = write_water(str(preset["water"]), path) and held
	held = write_cascades(int(preset["cascades"]), path) and held
	held = write_cache_max(int(preset["cache_max"]), path) and held
	if preset.has("warm_up"):
		held = write_warm_up(str(preset["warm_up"]), path) and held
		held = write_model_textures(str(preset["model_textures"]), path) and held
		held = write_character_textures(str(preset["character_textures"]), path) and held
		held = write_full_textures(bool(preset["full_textures"]), path) and held
		held = write_land_light(str(preset["land_light"]), path) and held
		held = write_barrier_detail(str(preset["barrier"]), path) and held
	return write_tree_kit(str(preset["trees"]), path) and held
