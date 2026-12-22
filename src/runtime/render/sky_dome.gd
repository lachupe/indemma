class_name SkyDome
extends RefCounted

# The sky itself, over open ground: the dome a view looking out along the ground sees, from the
# character's own eyes most of all.
#
# The backdrop used to be one flat colour, which was all a camera looking down at the map ever
# showed. It still is below the horizon, so that view has not changed; above it is the sky of
# MUME's hour and weather where the body is. The sun stands where the hour puts it, rising in
# the east and highest in the south, at its true height -- the light it casts keeps its minimum
# height, for the shadows' sake. The moon stands where MMapper's model puts it, lit on the side
# that faces the sun, which is all its phase is. Stars come out as the light goes and turn about
# the pole through the night. Clouds cover as much of it as MUME's weather says; the
# Necromancer's Darkness rolls a shroud of its own over everything; lightning lights the clouds
# from inside, and a storm somewhere else lights the horizon on its side.
#
# The colours above stay MapLighting's hand-picked zenith and horizon; a scattering model (after Sky3D, MIT,
# credited in the shader) only shapes them around the sun -- brighter and whiter towards it, a warm band under a
# low sun, dimmer opposite -- and the clouds are lit at their edges and shaded in their bodies by the sun, or at
# night faintly by the moon.
#
# The clouds are drawn one of two ways, Game > Graphics > Sky clouds (FEAT.378): flat, the one noise layer, or
# volumetric, the same pattern ray-marched through a slab in the sky's half-resolution pass (sky_volumetric.gdshader),
# for a strong GPU. Both read the same values from here; the volume gives way to the flat layer under a roof and when
# the map is read, and is never drawn into the radiance cubemap.
#
# Under a roof or rock the dome gives way to the flat backdrop, eased as the light is, and so
# does a view pulled back to read the map: nothing here may cost the map its readability.
#
# Nothing in the shader runs on its own clock. The clouds' drift and every value are set from
# here, so what is drawn follows the game and a preview alike, and a captured frame shows what
# the game did.

const SHADER: Shader = preload("res://src/runtime/world/shaders/sky.gdshader")
## The same sky with volumetric clouds (Game > Graphics > Sky clouds: Volumetric, FEAT.378): ray-marched in the half-resolution
## pass, about 4-7 ms more a frame on a mid-range desktop GPU while the sky is in view (docs/references/volumetric-clouds-2026-11-27.md).
const VOLUME_SHADER: Shader = preload("res://src/runtime/world/shaders/sky_volumetric.gdshader")
## The volumetric clouds' 3D detail texture's size, in texels a side. It tiles.
const DETAIL_SIZE: int = 32
## How fast the volume gives way to the flat layer and back (a roof, the map read), per second.
const VOLUME_RESPONSE: float = 3.0
## The cloud texture's size, in pixels. It tiles, and is sampled at three scales.
const NOISE_SIZE: int = 256
## Angular radii, in radians: both larger than life, as a map's sun and moon should be.
const SUN_RADIUS: float = 0.026
const MOON_RADIUS: float = 0.05
## How fast the clouds drift, in the dome's texture units per second: a breeze, which a storm
## turns into a gale, and the Necromancer's slower churn.
const DRIFT: Vector2 = Vector2(0.0035, 0.0012)
const STORM_DRIFT: float = 3.5
const DARKNESS_DRIFT: Vector2 = Vector2(-0.0016, 0.0022)
## The moon's own colour, and the light it lends the clouds' edges.
const MOON_COLOR: Color = Color(0.86, 0.89, 0.96)
## How fast a distant flash dies, per second.
const DISTANT_DECAY: float = 4.0
## How fast the sun and the moon catch up after the clock jumps, per second.
const RESPONSE: float = 0.8
## The compass for a distant storm, as the dome's flat bearings: east is +X, south +Z.
const BEARINGS: Dictionary = {"north": Vector2(0, -1), "south": Vector2(0, 1), "east": Vector2(1, 0), "west": Vector2(-1, 0)}

static var _noise: Texture2D = null

var sky := Sky.new()
var material := ShaderMaterial.new()
var cloud_offset := Vector2.ZERO
var darkness_offset := Vector2.ZERO
var distant_flash: float = 0.0
var distant_bearing := Vector2(0, -1)
## Where the sun and the moon are drawn, eased towards where the clock says they are.
var sun_direction := Vector3.UP
var moon_direction := Vector3.DOWN
var _placed: bool = false
var _placed_volume: bool = false
## The clouds' look now drawn, "flat" or "volumetric" (GraphicsSettings.live_sky_clouds(); `clouds_wanted` wins when set),
## and how much of the volume shows, eased.
var clouds: String = ""
var clouds_wanted: String = ""
var volume: float = 0.0
## The volume's 3D detail, made the first time the volumetric look is drawn (detail()).
var _detail: Texture3D = null
## The uniforms the material's shader has: only those are sent.
var _uniforms: Dictionary = {}
## Every value last handed to the shader, for tests and captures: the renderer keeps its own.
var values: Dictionary = {}
## What update() last sent the material, by parameter: only a change is sent again.
var _sent: Dictionary = {}

func _init() -> void:
	_draw_clouds("flat")
	sky.sky_material = material
	# Nothing is lit or reflected by the sky -- the ambient light is MapLighting's own colour --
	# so the smallest radiance map will do, and it is only redrawn when something changes.
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

## Puts the dome behind everything `environment` draws. The ambient light stays the colour
## MapLighting sets, and nothing reflects the sky: both were tuned without one.
func attach(environment: Environment) -> void:
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED

static func warm_drawn() -> Array[Dictionary]:
	var how: String = "the chosen clouds' sky is the world's sky from the load's first frame; another choice compiles in FeatureWarm (MapLighting.hold_choices) before it shows"
	return [{"shader": SHADER.resource_path, "warmed": how}, {"shader": VOLUME_SHADER.resource_path, "warmed": how}]

## The clouds' texture: tiling simplex noise, made once and shared.
static func noise() -> Texture2D:
	if _noise != null:
		return _noise
	var source := FastNoiseLite.new()
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.seed = 3019
	source.frequency = 0.012
	source.fractal_type = FastNoiseLite.FRACTAL_FBM
	source.fractal_octaves = 5
	var image: Image = source.get_seamless_image(NOISE_SIZE, NOISE_SIZE)
	image.convert(Image.FORMAT_L8)
	image.generate_mipmaps()
	_noise = ImageTexture.create_from_image(image)
	return _noise

## The clouds' 3D detail for the volumetric look: tiling simplex noise, made once a dome, when that look is first chosen.
func detail() -> Texture3D:
	if _detail != null:
		return _detail
	var source := FastNoiseLite.new()
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.seed = 3020
	source.frequency = 0.09
	source.fractal_type = FastNoiseLite.FRACTAL_FBM
	source.fractal_octaves = 3
	var images: Array[Image] = source.get_seamless_image_3d(DETAIL_SIZE, DETAIL_SIZE, DETAIL_SIZE)
	for image: Image in images:
		image.convert(Image.FORMAT_L8)
	var texture := ImageTexture3D.new()
	texture.create(Image.FORMAT_L8, DETAIL_SIZE, DETAIL_SIZE, DETAIL_SIZE, false, images)
	_detail = texture
	return _detail

## Draws the clouds `look` ("flat" or "volumetric"): the shader swapped and every value sent again.
func _draw_clouds(look: String) -> void:
	clouds = look
	material.shader = VOLUME_SHADER if look == "volumetric" else SHADER
	_uniforms.clear()
	for uniform: Dictionary in material.shader.get_shader_uniform_list():
		_uniforms[str(uniform["name"])] = true
	_sent.clear()
	material.set_shader_parameter("cloud_noise", noise())
	if look == "volumetric":
		material.set_shader_parameter("cloud_detail", detail())

## A storm seen from `side` -- "Lightning lights the sky, followed by a rolling thunder from
## the north." -- lights the horizon that way.
func distant_strike(side: String, strength: float = 1.0) -> void:
	if not BEARINGS.has(side):
		return
	distant_bearing = BEARINGS[side]
	distant_flash = maxf(distant_flash, clampf(strength, 0.0, 1.0))

## One frame of the dome. `state` carries, each optional:
##
##   shown        MapLighting's light as applied: zenith, horizon, background, fog_color,
##                mist, exposure, sun_color
##   closeness    1 unless given: how much of the dome a view keeps. MapLighting gives none since
##                2026-10-02, the zoom having no say in the sky's colour
##   sun, moon    true directions, from SkyModel.true_sun_vector() and moon_sky_vector()
##   daylight, warmth, moon_light, moon_fullness, star_turn
##   cloud, storm, snow, darkness   MapLighting.mix
##   flash        the flash as shown
##   reading      0 unless given: how far the camera is pulled back to read the map (MapLighting.closeness()'s other
##                side); the volumetric clouds give way to the flat layer there, which costs less and reads the same
func update(delta: float, state: Dictionary) -> void:
	delta = maxf(delta, 0.0)
	var shown: Dictionary = state.get("shown", {})
	var closeness: float = clampf(float(state.get("closeness", 1.0)), 0.0, 1.0)
	var daylight: float = clampf(float(state.get("daylight", 1.0)), 0.0, 1.0)
	var warmth: float = clampf(float(state.get("warmth", 0.0)), 0.0, 1.0)
	var cloud: float = clampf(float(state.get("cloud", 0.0)), 0.0, 1.0)
	var storm: float = clampf(float(state.get("storm", 0.0)), 0.0, 1.0)
	var snow: float = clampf(float(state.get("snow", 0.0)), 0.0, 1.0)
	var darkness: float = clampf(float(state.get("darkness", 0.0)), 0.0, 1.0)
	var flash: float = clampf(float(state.get("flash", 0.0)), 0.0, 1.0)
	var mist: float = clampf(float(shown.get("mist", 0.0)), 0.0, 1.0)
	var reading: float = clampf(float(state.get("reading", 0.0)), 0.0, 1.0)
	var look: String = clouds_wanted if not clouds_wanted.is_empty() else GraphicsSettings.live_sky_clouds()
	if look != clouds:
		_draw_clouds(look)

	var sun_wanted: Vector3 = (state.get("sun", Vector3(0.35, 0.8, 0.5)) as Vector3).normalized()
	var moon_wanted: Vector3 = (state.get("moon", Vector3.DOWN) as Vector3).normalized()
	if not _placed:
		sun_direction = sun_wanted
		moon_direction = moon_wanted
		_placed = true
	var weight: float = clampf(1.0 - exp(-RESPONSE * delta), 0.0, 1.0)
	sun_direction = SkyModel.turn(sun_direction, sun_wanted, weight)
	moon_direction = SkyModel.turn(moon_direction, moon_wanted, weight)

	# The drift: a breeze, and a gale in a storm.
	cloud_offset = (cloud_offset + DRIFT * lerpf(1.0, STORM_DRIFT, storm) * delta).posmod(1.0)
	darkness_offset = (darkness_offset + DARKNESS_DRIFT * delta).posmod(1.0)
	distant_flash *= exp(-DISTANT_DECAY * delta)

	# What is open sky at all: a roof or rock takes it (and `closeness`, when a caller gives one).
	var exposure: float = clampf(float(shown.get("exposure", 1.0)), 0.0, 1.0)
	var presence: float = smoothstep(0.25, 1.0, exposure) * closeness
	# The volume where there is open sky to see and the map is not being read; the flat layer elsewhere.
	var volume_wanted: float = (1.0 if clouds == "volumetric" else 0.0) * smoothstep(0.0, 0.1, presence) * (1.0 - reading)
	volume = move_toward(volume, volume_wanted, VOLUME_RESPONSE * delta) if _placed_volume else volume_wanted
	_placed_volume = true

	# The sun's disc is there while it is up, and cloud and the Darkness hide it.
	var sun_up: float = smoothstep(-0.03, 0.02, sun_direction.y)
	var sun_disc: float = sun_up * (1.0 - 0.9 * cloud) * (1.0 - darkness)
	# The moon shows once the sun's glare is off the sky, and a dim moon is still a moon.
	var fullness: float = clampf(float(state.get("moon_fullness", 0.0)), 0.0, 1.0)
	var moon_up: float = smoothstep(-0.03, 0.03, moon_direction.y)
	var moon_disc: float = moon_up * smoothstep(0.02, 0.12, fullness) * lerpf(1.0, 0.35, daylight) \
		* (1.0 - 0.85 * cloud) * (1.0 - darkness)
	var night: float = 1.0 - daylight
	var stars: float = smoothstep(0.35, 0.95, night) * (1.0 - cloud) * (1.0 - darkness) \
		* lerpf(1.0, 0.55, clampf(float(state.get("moon_light", 0.0)), 0.0, 1.0))

	var sun_color: Color = shown.get("sun_color", SkyModel.SUN_DAY)
	var zenith: Color = shown.get("zenith", SkyModel.DAY_ZENITH)
	var horizon: Color = shown.get("horizon", SkyModel.DAY_HORIZON)
	var ground: Color = shown.get("background", Color(0.19, 0.23, 0.25))
	# Clouds are lit by the sky around them: white by day, the rim's colour at sunrise and
	# sunset, and hardly at all at night; a storm's underside is dark.
	var light: Color = SkyModel.grey(horizon).lerp(Color(0.93, 0.94, 0.96), 0.55 * daylight * (1.0 - 0.6 * storm))
	light = light.lerp(horizon, 0.35 * warmth)
	# Seen off-screen, a storm's clouds were as pale as fair-weather ones: heavy cloud is dark.
	light *= lerpf(1.0, 0.8, smoothstep(0.6, 1.0, cloud)) * lerpf(1.0, 0.7, storm)
	light = light * lerpf(0.55, 1.0, daylight) + Color(0.05, 0.06, 0.09) * night
	var shade: Color = light * lerpf(0.62, 0.34, storm)
	shade = shade.lerp(SkyModel.SNOW_SKY * lerpf(0.25, 0.85, daylight), 0.4 * snow)
	# What lights the clouds' edges and casts their bodies' shade: the sun while it is up, else a bright moon,
	# faintly; a heavy or stormy cover takes most of it, and the Darkness all.
	var moon_lamp: float = moon_up * fullness * 0.45 * night
	var lamp_is_sun: bool = sun_up >= moon_lamp
	var lamp_light: float = maxf(sun_up, moon_lamp) * (1.0 - 0.6 * cloud) * (1.0 - 0.7 * storm) * (1.0 - darkness)
	# How much the scattering model shapes the sky: while the sun lights the air, less as cover hides it.
	var atmosphere: float = smoothstep(-0.12, 0.04, sun_direction.y) * (1.0 - 0.85 * cloud) * (1.0 - darkness)

	values = {
		"zenith_color": zenith, "horizon_color": horizon, "ground_color": ground,
		"presence": presence,
		"haze": clampf(mist * lerpf(0.55, 0.97, clampf((mist - 0.55) / 0.45, 0.0, 1.0)), 0.0, 1.0),
		"haze_color": shown.get("fog_color", ground),
		"sun_direction": sun_direction, "sun_color": sun_color, "sun_disc": sun_disc,
		"sun_cos": cos(SUN_RADIUS),
		"glow_color": SkyModel.WARM_HORIZON, "glow": warmth * (1.0 - 0.8 * cloud) * (1.0 - darkness),
		"moon_direction": moon_direction, "moon_radius": MOON_RADIUS, "moon_disc": moon_disc,
		"moon_color": MOON_COLOR, "night": night,
		"stars": stars, "star_turn": float(state.get("star_turn", 0.0)),
		"cloud_cover": cloud, "cloud_offset": cloud_offset, "cloud_light": light, "cloud_shade": shade,
		"cloud_lamp": sun_direction if lamp_is_sun else moon_direction,
		"cloud_lamp_color": sun_color if lamp_is_sun else MOON_COLOR, "cloud_lamp_light": lamp_light,
		"atmosphere": atmosphere,
		"volume": volume,
		"darkness": darkness, "darkness_offset": darkness_offset,
		"flash": flash, "distant_flash": distant_flash * closeness, "distant_bearing": distant_bearing,
	}
	# Only what changed: once the light has arrived, the drift and the stars' turn are all that move, and the thirty
	# parameters sent every frame were part of the lighting's cost (MapLighting, "Applying only what changed").
	for key: String in values:
		if not _uniforms.has(key):
			continue
		var value: Variant = values[key]
		if not _sent.has(key) or _sent[key] != value:
			material.set_shader_parameter(key, value)
			_sent[key] = value
