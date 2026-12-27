class_name WeatherView
extends Node3D

# Rain and snow where the character is, and the bolt of a lightning strike.
#
# MUME says what the weather is only where the body stands (docs/current/water-sky-weather.md, "Weather"), so falling
# weather is a box a few rooms wide that follows the body, not a filter over the whole map.
# It is seen at room framing and gone by the time the camera is reading the map: how much of
# it shows is MapLighting.weather_presence() -- the open sky, a body that can see it, the zoom
# -- times the weather's own share, which MapLighting eases as MUME's report changes.
#
# A blizzard -- snow in a storm -- is the same snow, more of it, driven sideways by the wind;
# MapLighting closes the view in around it as it would in fog.
#
# The sprites are Kenney's Particle Pack (CC0; data/asset-provenance.json), cut down to what
# is drawn: a streak for rain, a soft flake for snow, two forked bolts. Everything is unshaded
# and translucent, and fades close to the camera so nothing falls across the lens.

const RAIN_TEXTURE: Texture2D = preload("res://assets/weather/rain_streak.png")
const SNOW_TEXTURE: Texture2D = preload("res://assets/weather/snowflake.png")
const BOLT_TEXTURES: Array[Texture2D] = [
	preload("res://assets/weather/bolt_forked.png"),
	preload("res://assets/weather/bolt_straight.png"),
]

## Half the width of the box the weather falls in: two and a half rooms each way.
const REACH: float = 40.0
const RAIN_HEIGHT: float = 24.0
const SNOW_HEIGHT: float = 18.0
## Drops in the air at once in a storm; light rain has a little over half as many. Seen
## off-screen, 1,600 thin, faint streaks hardly showed at room framing.
const RAIN_AMOUNT: int = 2400
## Seen off-screen, 900 flakes left only a handful in a room-framed view.
const SNOW_AMOUNT: int = 1600
## A blizzard: twice the snow, falling fast and blown along by WIND, per second. The box it
## falls from is moved upwind by about half of how far a flake is blown on its way down, so
## the snow still falls where the character is.
const BLIZZARD_AMOUNT: int = 3400
const BLIZZARD_LIFETIME: float = 3.2
const WIND: Vector3 = Vector3(6.0, 0.0, 2.2)
const UPWIND: float = 1.6
## How opaque a drop and a flake are at full strength.
const RAIN_OPACITY: float = 0.55
const SNOW_OPACITY: float = 0.95
## How long a bolt stays, and how far from the character it may strike: never in the room, and
## never between the camera and the character (see on_lightning).
const BOLT_SECONDS: float = 0.22
const BOLT_DISTANCE: Vector2 = Vector2(26.0, 70.0)
const BOLT_SIZE: Vector2 = Vector2(6.0, 22.0)
## How far either side of straight ahead, as the camera looks, a bolt may come down: 70°.
const BOLT_SPREAD: float = 1.2217
## A bolt called down on somebody in the room (on_bolt_called()): this much of a weather bolt's size, so that it
## reads as a short stroke from above onto the figure, not as a strike on the horizon brought near.
const CALLED_BOLT: float = 0.45
## Where falling weather and its bolt fade out towards the camera, and where a called bolt does: the one called
## stands in the room, a few steps from the eyes in first person, where the weather's fade left nothing of it
## (seen off-screen, 2026-10-01: invisible at 4.6 units).
const NEAR_FADE: Vector2 = Vector2(3.0, 10.0)
const CALLED_NEAR_FADE: Vector2 = Vector2(0.3, 1.2)
## How far towards the camera, along the ground, a called bolt stands from the one struck: in front of the body,
## which otherwise hides the bolt's trunk from the player's eyes (seen off-screen, 2026-10-01).
const CALLED_BOLT_FRONT: float = 0.6

var rain := CPUParticles3D.new()
var snow := CPUParticles3D.new()
var bolt := MeshInstance3D.new()
var rain_material := StandardMaterial3D.new()
var snow_material := StandardMaterial3D.new()
var bolt_material := StandardMaterial3D.new()
var lighting: MapLighting = null
## How strongly each is shown this frame, 0 to 1.
var rain_shown: float = 0.0
var snow_shown: float = 0.0
var _heavy: bool = true
var _open_sides := PackedInt32Array()
var _beyond_basis := Basis.IDENTITY
var _covered: Array[AABB] = []
var _nowhere: bool = false
var driven: bool = false
var _bolt_left: float = 0.0
var _bolt_strength: float = 0.0

func _init() -> void:
	HeldNodes.own(self)

func _ready() -> void:
	name = "WeatherView"
	build_rain()
	build_snow()
	build_bolt()
	show_weather()

## Reads what to show from `map_lighting`, and draws the bolt of each of its flashes.
func bind(map_lighting: MapLighting) -> void:
	lighting = map_lighting
	lighting.lightning.connect(on_lightning)
	lighting.bolt_called.connect(on_bolt_called)

## Where the character is. The box moves with them; what is already falling does not.
func follow(point: Vector3) -> void:
	position = point

const BEYOND_NEAR: float = 3.0
const BEYOND_DEPTH: float = 30.0
const BEYOND_POINTS: int = 300
const BEYOND_SPREAD: float = 6.0
const RAIN_SLANT: Vector3 = Vector3(0.10, -1.0, 0.05)

func fall_beyond(place: Transform3D, sides: PackedInt32Array, covered: Array[AABB] = []) -> void:
	if not sides.is_empty():
		position = place.origin
	if sides == _open_sides and (sides.is_empty() or (place.basis == _beyond_basis and covered == _covered)):
		return
	_covered = covered.duplicate()
	_open_sides = sides.duplicate()
	_beyond_basis = place.basis
	drive_snow(driven)
	fall_straight_at_an_opening()
	var points: PackedVector3Array = beyond_points(place.basis, sides, covered)
	_nowhere = not sides.is_empty() and points.is_empty()
	for falling: CPUParticles3D in [rain, snow]:
		falling.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX if sides.is_empty() else CPUParticles3D.EMISSION_SHAPE_POINTS
		falling.emission_points = points
		falling.restart()

func fall_straight_at_an_opening() -> void:
	var opening: bool = not _open_sides.is_empty()
	rain.direction = Vector3.DOWN if opening else RAIN_SLANT
	if not opening:
		return
	snow.position = Vector3.UP * SNOW_HEIGHT
	snow.direction = Vector3.DOWN
	snow.gravity = Vector3(0.0, snow.gravity.y, 0.0)
	snow.spread = BEYOND_SPREAD

static func beyond_points(basis: Basis, sides: PackedInt32Array, covered: Array[AABB] = []) -> PackedVector3Array:
	var points := PackedVector3Array()
	var draw := RandomNumberGenerator.new()
	draw.seed = 1
	for side: int in sides:
		var out := Vector3(Grid.OFFSETS[side].x, 0.0, -Grid.OFFSETS[side].y)
		var along: Vector3 = out.cross(Vector3.UP)
		for at: int in range(BEYOND_POINTS):
			var point: Vector3 = basis * (out * (Grid.SIZE * 0.5 + draw.randf_range(BEYOND_NEAR, BEYOND_DEPTH)) \
				+ along * draw.randf_range(-Grid.SIZE, Grid.SIZE))
			if not covered.any(over.bind(point)):
				points.append(point)
	return points

static func over(box: AABB, point: Vector3) -> bool:
	var wide: AABB = box.grow(BEYOND_NEAR)
	return point.x > wide.position.x and point.x < wide.end.x and point.z > wide.position.z and point.z < wide.end.z

func build_rain() -> void:
	rain.name = "Rain"
	rain.position = Vector3.UP * RAIN_HEIGHT
	rain.amount = RAIN_AMOUNT
	rain.lifetime = 0.95
	# Started as though it had been raining a while, so a restart never leaves the air empty.
	rain.preprocess = 0.95
	rain.local_coords = false
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(REACH, 0.5, REACH)
	rain.direction = RAIN_SLANT
	rain.spread = 2.0
	rain.initial_velocity_min = 26.0
	rain.initial_velocity_max = 32.0
	rain.gravity = Vector3(0.0, -9.8, 0.0)
	var drop := ShapeLibrary.make_quad(Vector2(0.12, 2.0))
	rain.mesh = drop
	rain_material.albedo_texture = RAIN_TEXTURE
	rain_material.albedo_color = Color(0.86, 0.90, 1.0, RAIN_OPACITY)
	falling_look(rain_material, BaseMaterial3D.BILLBOARD_FIXED_Y)
	drop.material = rain_material
	DrawReach.none(rain)
	add_child(rain)

func build_snow() -> void:
	snow.name = "Snow"
	snow.local_coords = false
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.scale_amount_min = 0.55
	snow.scale_amount_max = 1.25
	drive_snow(false)
	var flake := ShapeLibrary.make_quad(Vector2(0.42, 0.42))
	snow.mesh = flake
	snow_material.albedo_texture = SNOW_TEXTURE
	snow_material.albedo_color = Color(0.95, 0.97, 1.0, SNOW_OPACITY)
	falling_look(snow_material, BaseMaterial3D.BILLBOARD_PARTICLES)
	flake.material = snow_material
	DrawReach.none(snow)
	add_child(snow)

## Snow falling as it does, or driven by a storm's wind. Changing the amount restarts the
## flakes, which the preprocessing hides.
func drive_snow(on: bool) -> void:
	driven = on
	if on:
		snow.amount = BLIZZARD_AMOUNT
		snow.lifetime = BLIZZARD_LIFETIME
		snow.preprocess = BLIZZARD_LIFETIME
		snow.position = Vector3.UP * SNOW_HEIGHT - WIND * UPWIND
		snow.emission_box_extents = Vector3(REACH * 1.15, 0.5, REACH * 1.15)
		snow.direction = Vector3(0.45, -1.0, 0.16)
		snow.spread = 12.0
		snow.initial_velocity_min = 4.5
		snow.initial_velocity_max = 7.0
		snow.gravity = Vector3(WIND.x, -1.4, WIND.z)
		fall_straight_at_an_opening()
		return
	snow.amount = SNOW_AMOUNT
	snow.lifetime = 7.5
	snow.preprocess = 7.5
	snow.position = Vector3.UP * SNOW_HEIGHT
	snow.emission_box_extents = Vector3(REACH, 0.5, REACH)
	snow.direction = Vector3(0.0, -1.0, 0.0)
	snow.spread = 20.0
	snow.initial_velocity_min = 1.6
	snow.initial_velocity_max = 2.6
	# A little drift, so the flakes do not fall like rain in slow motion.
	snow.gravity = Vector3(0.25, -0.35, 0.1)
	fall_straight_at_an_opening()

func build_bolt() -> void:
	bolt.name = "Bolt"
	var quad := ShapeLibrary.make_quad(BOLT_SIZE)
	bolt.mesh = quad
	bolt_material.albedo_texture = BOLT_TEXTURES[0]
	bolt_material.albedo_color = Color(0.86, 0.90, 1.0, 0.0)
	falling_look(bolt_material, BaseMaterial3D.BILLBOARD_FIXED_Y)
	quad.material = bolt_material
	DrawReach.none(bolt)
	bolt.visible = false
	add_child(bolt)

static func warm_drawn() -> Array[Dictionary]:
	return [{"piece": WeatherView.new()}]

## Unshaded, translucent, facing the camera, and fading out close to it.
static func falling_look(material: StandardMaterial3D, billboard: BaseMaterial3D.BillboardMode) -> void:
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.billboard_mode = billboard
	material.billboard_keep_scale = true
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = NEAR_FADE.x
	material.distance_fade_max_distance = NEAR_FADE.y

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"weather")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	show_weather()
	if _bolt_left > 0.0:
		_bolt_left -= delta
		var alpha: float = _bolt_strength * clampf(_bolt_left / BOLT_SECONDS, 0.0, 1.0)
		bolt_material.albedo_color.a = alpha
		bolt.visible = _bolt_left > 0.0 and alpha > 0.01

## Rain and snow as strong as MapLighting says the weather is here and now.
func show_weather() -> void:
	var presence: float = lighting.weather_presence() if lighting != null and not _nowhere else 0.0
	var mix: Dictionary = lighting.mix if lighting != null else {}
	rain_shown = clampf(float(mix.get("rain", 0.0)) * presence, 0.0, 1.0)
	snow_shown = clampf(float(mix.get("snow", 0.0)) * presence, 0.0, 1.0)
	# A storm is more rain, not only darker rain. Changing the amount restarts the drops,
	# which the preprocessing hides.
	var heavy: bool = float(mix.get("storm", 0.0)) > 0.5
	if heavy != _heavy:
		_heavy = heavy
		rain.amount = RAIN_AMOUNT if heavy else int(RAIN_AMOUNT * 0.55)
	var blizzard: bool = float(mix.get("blizzard", 0.0)) > 0.5
	if blizzard != driven:
		drive_snow(blizzard)
	rain_material.albedo_color.a = RAIN_OPACITY * rain_shown
	snow_material.albedo_color.a = SNOW_OPACITY * snow_shown
	rain.emitting = rain_shown > 0.02
	snow.emitting = snow_shown > 0.02
	rain.visible = rain_shown > 0.005
	snow.visible = snow_shown > 0.005

## A flash has been shown: its bolt comes down somewhere in the next few rooms, if falling
## weather is being shown at all.
func on_lightning(strength: float) -> void:
	var presence: float = lighting.weather_presence() if lighting != null else 0.0
	if strength <= 0.0 or presence <= 0.05 or not _open_sides.is_empty():
		return
	# Beyond the character as the camera sees them, so a bolt never stands in front of them.
	var ahead: float = randf() * TAU
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		var away: Vector3 = global_position - camera.global_position
		if Vector2(away.x, away.z).length() > 0.5:
			ahead = atan2(away.z, away.x)
		ahead += randf_range(-BOLT_SPREAD, BOLT_SPREAD)
	var distance: float = randf_range(BOLT_DISTANCE.x, BOLT_DISTANCE.y)
	bolt.position = Vector3(cos(ahead) * distance, BOLT_SIZE.y * 0.5, sin(ahead) * distance)
	bolt.scale = Vector3.ONE
	bolt_material.distance_fade_min_distance = NEAR_FADE.x
	bolt_material.distance_fade_max_distance = NEAR_FADE.y
	bolt_material.albedo_texture = BOLT_TEXTURES[randi() % BOLT_TEXTURES.size()]
	# Mirrored at random, so two bolts in a row do not look like one.
	bolt_material.uv1_scale = Vector3(-1.0 if randf() < 0.5 else 1.0, 1.0, 1.0)
	_bolt_strength = clampf(strength * presence, 0.0, 1.0)
	_bolt_left = BOLT_SECONDS
	bolt_material.albedo_color.a = _bolt_strength
	bolt.visible = true

## A flash was called down on `point` (MapLighting.strike_at(): the spell call lightning): the straight bolt,
## CALLED_BOLT of its size, standing on that point, in place of the weather's own bolt of the same flash. Whether
## anything falls does not matter, the spell brings its own; only that the sky reaches in and the view is near
## enough to show a room, as for the flash itself. Nothing with flashes off.
func on_bolt_called(point: Vector3, strength: float) -> void:
	var reach: float = float(lighting.current.get("exposure", 0.0)) * lighting.closeness() if lighting != null else 0.0
	if strength <= 0.0 or reach <= 0.05:
		return
	var foot: Vector3 = point - (global_position if is_inside_tree() else position)
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera != null:
		var towards: Vector3 = camera.global_position - point
		towards.y = 0.0
		if towards.length() > CALLED_BOLT_FRONT * 2.0:
			foot += towards.normalized() * CALLED_BOLT_FRONT
	bolt.scale = Vector3.ONE * CALLED_BOLT
	# The same fade, only nearer: its two distances are uniforms, so nothing is compiled for it.
	bolt_material.distance_fade_min_distance = CALLED_NEAR_FADE.x
	bolt_material.distance_fade_max_distance = CALLED_NEAR_FADE.y
	bolt.position = foot + Vector3.UP * BOLT_SIZE.y * CALLED_BOLT * 0.5
	bolt_material.albedo_texture = BOLT_TEXTURES[1]
	bolt_material.uv1_scale = Vector3(-1.0 if randf() < 0.5 else 1.0, 1.0, 1.0)
	_bolt_strength = clampf(strength * reach, 0.0, 1.0)
	_bolt_left = BOLT_SECONDS
	bolt_material.albedo_color.a = _bolt_strength
	bolt.visible = true
