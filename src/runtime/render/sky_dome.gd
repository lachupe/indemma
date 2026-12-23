class_name SkyDome
extends RefCounted

const SHADER: Shader = preload("res://src/runtime/world/shaders/sky.gdshader")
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
## Every value last handed to the shader, for tests and captures: the renderer keeps its own.
var values: Dictionary = {}
## What update() last sent the material, by parameter: only a change is sent again.
var _sent: Dictionary = {}

func _init() -> void:
	material.shader = SHADER
	material.set_shader_parameter("cloud_noise", noise())
	sky.sky_material = material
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
	return [{"shader": SHADER.resource_path, "warmed": "the one sky: MapLighting attaches it to the world's environment when it enters the tree, so it compiles with the load's first frame"}]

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

## A storm seen from `side` -- "Lightning lights the sky, followed by a rolling thunder from
## the north." -- lights the horizon that way.
func distant_strike(side: String, strength: float = 1.0) -> void:
	if not BEARINGS.has(side):
		return
	distant_bearing = BEARINGS[side]
	distant_flash = maxf(distant_flash, clampf(strength, 0.0, 1.0))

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

	var exposure: float = clampf(float(shown.get("exposure", 1.0)), 0.0, 1.0)
	var presence: float = smoothstep(0.25, 1.0, exposure) * closeness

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
		"darkness": darkness, "darkness_offset": darkness_offset,
		"flash": flash, "distant_flash": distant_flash * closeness, "distant_bearing": distant_bearing,
	}
	for key: String in values:
		var value: Variant = values[key]
		if not _sent.has(key) or _sent[key] != value:
			material.set_shader_parameter(key, value)
			_sent[key] = value
