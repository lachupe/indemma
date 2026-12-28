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
const SETTLED: float = 0.00001
const SPENT: float = 0.0001
const NOTHING: Dictionary = {}
var values: Dictionary = {}
var worked: int = 0
var _inputs := PackedFloat64Array()
var _worked_inputs := PackedFloat64Array()
var _worked_shown: Dictionary = {}
var _lit_sun := Vector3.ZERO
var _lit_moon := Vector3.ZERO
var _lit_fullness: float = -1.0

func _init() -> void:
	_inputs.resize(9)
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
	turn_sun_and_moon(delta, state)
	var storm: float = clampf(float(state.get("storm", 0.0)), 0.0, 1.0)
	cloud_offset = (cloud_offset + DRIFT * lerpf(1.0, STORM_DRIFT, storm) * delta).posmod(1.0)
	darkness_offset = (darkness_offset + DARKNESS_DRIFT * delta).posmod(1.0)
	distant_flash *= exp(-DISTANT_DECAY * delta)
	if distant_flash < SPENT:
		distant_flash = 0.0

	var fullness: float = clampf(float(state.get("moon_fullness", 0.0)), 0.0, 1.0)
	var stale: bool = inputs_changed(state)
	if stale:
		work_out_sky(state)
	if sun_direction != _lit_sun:
		var sun: Vector3 = sun_direction.normalized()
		var across := Vector3(-sun.z + 0.00001, 0.0, sun.x).normalized()
		put("air_horizon", air_sample(0.0, across.dot(sun), sun.y))
		put("air_zenith", air_sample(1.0, sun.y, sun.y))
	if stale or sun_direction != _lit_sun or moon_direction != _lit_moon or fullness != _lit_fullness:
		_lit_sun = sun_direction
		_lit_moon = moon_direction
		_lit_fullness = fullness
		work_out_lamps(state, fullness)
	put("star_turn", float(state.get("star_turn", 0.0)))
	put("cloud_offset", cloud_offset)
	put("darkness_offset", darkness_offset)
	put("distant_flash", distant_flash * clampf(float(state.get("closeness", 1.0)), 0.0, 1.0))
	put("distant_bearing", distant_bearing)

static func air_sample(height: float, mu: float, sun_height: float) -> Vector3:
	var ray: float = 3.0 / (8.0 * PI) * (1.0 + mu * mu)
	var mie: float = 4.0 * PI * 0.36 * pow(maxf(1.64 - 1.6 * mu, 0.0001), -1.5)
	var depth: float = 1.0 / (height + 0.03)
	var low: float = lerpf(0.35, 1.0, clampf(1.0 - sun_height, 0.0, 1.0))
	var rg: float = air_channel(0.000007, ray, mie, depth, low)
	return Vector3(rg, rg, air_channel(0.000021, ray, mie, depth, low))

static func air_channel(beta: float, ray: float, mie: float, depth: float, low: float) -> float:
	const MIE: float = 0.00000003038
	var extinction: float = exp(-(beta * 8400.0 + MIE * 1250.0) * depth)
	var through: float = (1.0 - extinction) * lerpf(1.0, extinction, low)
	var phase: float = (beta * ray + MIE * mie) / (beta + MIE)
	return phase * through * (1.0 - 0.5 * extinction) + 0.00001

func turn_sun_and_moon(delta: float, state: Dictionary) -> void:
	var sun_wanted: Vector3 = (state.get("sun", Vector3(0.35, 0.8, 0.5)) as Vector3).normalized()
	var moon_wanted: Vector3 = (state.get("moon", Vector3.DOWN) as Vector3).normalized()
	if not _placed:
		sun_direction = sun_wanted
		moon_direction = moon_wanted
		_placed = true
	var weight: float = clampf(1.0 - exp(-RESPONSE * delta), 0.0, 1.0)
	if sun_direction != sun_wanted:
		sun_direction = SkyModel.turn(sun_direction, sun_wanted, weight)
		if sun_direction.angle_to(sun_wanted) <= SETTLED:
			sun_direction = sun_wanted
	if moon_direction != moon_wanted:
		moon_direction = SkyModel.turn(moon_direction, moon_wanted, weight)
		if moon_direction.angle_to(moon_wanted) <= SETTLED:
			moon_direction = moon_wanted

func inputs_changed(state: Dictionary) -> bool:
	var shown: Dictionary = state.get("shown", NOTHING)
	_inputs[0] = float(state.get("closeness", 1.0))
	_inputs[1] = float(state.get("daylight", 1.0))
	_inputs[2] = float(state.get("warmth", 0.0))
	_inputs[3] = float(state.get("moon_light", 0.0))
	_inputs[4] = float(state.get("cloud", 0.0))
	_inputs[5] = float(state.get("storm", 0.0))
	_inputs[6] = float(state.get("snow", 0.0))
	_inputs[7] = float(state.get("darkness", 0.0))
	_inputs[8] = float(state.get("flash", 0.0))
	if _inputs == _worked_inputs and shown == _worked_shown:
		return false
	_worked_inputs = _inputs.duplicate()
	_worked_shown = shown.duplicate()
	return true

func work_out_sky(state: Dictionary) -> void:
	worked += 1
	var shown: Dictionary = state.get("shown", NOTHING)
	var closeness: float = clampf(float(state.get("closeness", 1.0)), 0.0, 1.0)
	var daylight: float = clampf(float(state.get("daylight", 1.0)), 0.0, 1.0)
	var warmth: float = clampf(float(state.get("warmth", 0.0)), 0.0, 1.0)
	var cloud: float = clampf(float(state.get("cloud", 0.0)), 0.0, 1.0)
	var storm: float = clampf(float(state.get("storm", 0.0)), 0.0, 1.0)
	var snow: float = clampf(float(state.get("snow", 0.0)), 0.0, 1.0)
	var darkness: float = clampf(float(state.get("darkness", 0.0)), 0.0, 1.0)
	var mist: float = clampf(float(shown.get("mist", 0.0)), 0.0, 1.0)
	var exposure: float = clampf(float(shown.get("exposure", 1.0)), 0.0, 1.0)
	var night: float = 1.0 - daylight
	var stars: float = smoothstep(0.35, 0.95, night) * (1.0 - cloud) * (1.0 - darkness) \
		* lerpf(1.0, 0.55, clampf(float(state.get("moon_light", 0.0)), 0.0, 1.0))

	var sun_color: Color = shown.get("sun_color", SkyModel.SUN_DAY)
	var horizon: Color = shown.get("horizon", SkyModel.DAY_HORIZON)
	var ground: Color = shown.get("background", Color(0.19, 0.23, 0.25))
	var light: Color = SkyModel.grey(horizon).lerp(Color(0.93, 0.94, 0.96), 0.55 * daylight * (1.0 - 0.6 * storm))
	light = light.lerp(horizon, 0.35 * warmth)
	light *= lerpf(1.0, 0.8, smoothstep(0.6, 1.0, cloud)) * lerpf(1.0, 0.7, storm)
	light = light * lerpf(0.55, 1.0, daylight) + Color(0.05, 0.06, 0.09) * night
	var shade: Color = light * lerpf(0.62, 0.34, storm)
	shade = shade.lerp(SkyModel.SNOW_SKY * lerpf(0.25, 0.85, daylight), 0.4 * snow)

	put("zenith_color", shown.get("zenith", SkyModel.DAY_ZENITH))
	put("horizon_color", horizon)
	put("ground_color", ground)
	put("presence", smoothstep(0.25, 1.0, exposure) * closeness)
	put("haze", clampf(mist * lerpf(0.55, 0.97, clampf((mist - 0.55) / 0.45, 0.0, 1.0)), 0.0, 1.0))
	put("haze_color", shown.get("fog_color", ground))
	put("sun_color", sun_color)
	put("sun_cos", cos(SUN_RADIUS))
	put("glow_color", SkyModel.WARM_HORIZON)
	put("glow", warmth * (1.0 - 0.8 * cloud) * (1.0 - darkness))
	put("moon_radius", MOON_RADIUS)
	put("moon_color", MOON_COLOR)
	put("night", night)
	put("stars", stars)
	put("cloud_cover", cloud)
	put("cloud_light", light)
	put("cloud_shade", shade)
	put("darkness", darkness)
	put("flash", clampf(float(state.get("flash", 0.0)), 0.0, 1.0))

func work_out_lamps(state: Dictionary, fullness: float) -> void:
	var daylight: float = clampf(float(state.get("daylight", 1.0)), 0.0, 1.0)
	var cloud: float = clampf(float(state.get("cloud", 0.0)), 0.0, 1.0)
	var storm: float = clampf(float(state.get("storm", 0.0)), 0.0, 1.0)
	var darkness: float = clampf(float(state.get("darkness", 0.0)), 0.0, 1.0)
	var sun_up: float = smoothstep(-0.03, 0.02, sun_direction.y)
	var moon_up: float = smoothstep(-0.03, 0.03, moon_direction.y)
	var moon_lamp: float = moon_up * fullness * 0.45 * (1.0 - daylight)
	var lamp_is_sun: bool = sun_up >= moon_lamp

	put("sun_direction", sun_direction)
	put("sun_disc", sun_up * (1.0 - 0.9 * cloud) * (1.0 - darkness))
	put("moon_direction", moon_direction)
	put("moon_disc", moon_up * smoothstep(0.02, 0.12, fullness) * lerpf(1.0, 0.35, daylight) * (1.0 - 0.85 * cloud) * (1.0 - darkness))
	put("cloud_lamp", sun_direction if lamp_is_sun else moon_direction)
	put("cloud_lamp_color", values["sun_color"] if lamp_is_sun else MOON_COLOR)
	put("cloud_lamp_light", maxf(sun_up, moon_lamp) * (1.0 - 0.6 * cloud) * (1.0 - 0.7 * storm) * (1.0 - darkness))
	put("atmosphere", smoothstep(-0.12, 0.04, sun_direction.y) * (1.0 - 0.85 * cloud) * (1.0 - darkness))

func put(key: String, value: Variant) -> void:
	if values.has(key) and values[key] == value:
		return
	values[key] = value
	material.set_shader_parameter(key, value)
