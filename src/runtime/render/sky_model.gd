class_name SkyModel
extends RefCounted

# What the open sky's light is at a given hour, in given weather.
#
# MapLighting eases the world's light towards one of three skies, and the open one used to be
# a constant: the overcast north-western afternoon the explorer was built under. This is the
# open sky as MUME reports it instead -- the sun's hour, the moon, cloud, rain and snow, fog,
# the Necromancer's Darkness -- worked out as the same set of values MapLighting's skies are
# made of, so everything downstream (the doorway easing) handles it
# unchanged.
#
# The daytime values are the old constant ones: a clear day looks exactly as it always did,
# and everything else is measured from it. Starting points to tune by eye, all of them; the
# rule they keep is that night is dark around and blue beyond, never black, and that the
# ambient light never drops below what a room needs to be read.

## The sun as it has always shone here, and low in the sky.
const SUN_DAY: Color = Color(0.99, 0.95, 0.85)
const SUN_LOW: Color = Color(1.0, 0.62, 0.40)
## The moon is the same light as the sun at night: one directional light, one shadow pass.
const MOON_COLOR: Color = Color(0.62, 0.70, 0.95)
const MOON_ENERGY: float = 0.24
## Night: cold and blue, a little lighter with a full moon up. Seen off-screen, the first
## values left a moonless night black beyond the lantern's pool; these keep the next rooms
## in sight.
const NIGHT_AMBIENT: float = 0.38
const NIGHT_AMBIENT_MOON: float = 0.47
const NIGHT_COLOR: Color = Color(0.31, 0.36, 0.52)
const NIGHT_COLOR_MOON: Color = Color(0.37, 0.44, 0.62)
const NIGHT_BACKGROUND: Color = Color(0.05, 0.06, 0.10)
const NIGHT_BACKGROUND_MOON: Color = Color(0.07, 0.09, 0.15)
## Sunrise and sunset: golden, not the purple-brown the first values gave everything.
const WARM_AMBIENT: Color = Color(0.74, 0.60, 0.46)
const WARM_BACKGROUND: Color = Color(0.56, 0.40, 0.30)
const WARM_AMBIENT_SHARE: float = 0.35
const WARM_BACKGROUND_SHARE: float = 0.5
## Snow light is bright and cold, and a snowy sky pale.
const SNOW_AMBIENT: Color = Color(0.70, 0.75, 0.84)
const SNOW_BACKGROUND: Color = Color(0.52, 0.55, 0.60)
## The Necromancer's clouds: "even the brightest day into a moonless night" (help darkness),
## with the brown of smoke in it.
const DARKNESS_AMBIENT: Color = Color(0.46, 0.36, 0.34)
const DARKNESS_BACKGROUND: Color = Color(0.07, 0.05, 0.05)
## Lightning.
const FLASH_COLOR: Color = Color(0.86, 0.90, 1.0)
const FLASH_BACKGROUND: Color = Color(0.62, 0.66, 0.78)
## The sky itself, for the dome, straight up and at the horizon. A clear day is blue over a
## pale rim; night is ink over a faint blue rim, a little lighter with the moon; a sunrise or
## a sunset colours the rim most. Below the horizon the dome is `background`, as the whole
## backdrop always was, so a view looking down at the map sees no change at all.
const DAY_ZENITH: Color = Color(0.27, 0.46, 0.74)
const DAY_HORIZON: Color = Color(0.66, 0.75, 0.84)
## Seen off-screen, a first night of 0.012-0.045 was black: these are sRGB, as shown.
const NIGHT_ZENITH: Color = Color(0.025, 0.035, 0.075)
const NIGHT_HORIZON: Color = Color(0.07, 0.09, 0.15)
const NIGHT_ZENITH_MOON: Color = Color(0.05, 0.075, 0.15)
const NIGHT_HORIZON_MOON: Color = Color(0.12, 0.15, 0.24)
const WARM_ZENITH: Color = Color(0.30, 0.33, 0.52)
const WARM_HORIZON: Color = Color(0.93, 0.56, 0.33)
const OVERCAST_ZENITH: Color = Color(0.50, 0.53, 0.57)
const OVERCAST_HORIZON: Color = Color(0.62, 0.64, 0.66)
const SNOW_SKY: Color = Color(0.74, 0.76, 0.80)
## The Necromancer's clouds from below: smoke over an ember rim.
const DARKNESS_ZENITH: Color = Color(0.045, 0.032, 0.028)
const DARKNESS_HORIZON: Color = Color(0.17, 0.075, 0.045)
## How far a blizzard closes the view in, as fog: most of the way to dense fog. Seen off-screen,
## a little past light fog hardly showed.
const BLIZZARD_MIST: float = 0.85
## Never darker than this: a room must stay readable in any weather at any hour.
const AMBIENT_FLOOR: float = 0.34
## The light the character carries, outdoors at night. Under a roof and under rock
## MapLighting's own skies decide.
const LANTERN_OUTDOORS: float = 1.3
## How far the distant map may be dimmed at room framing. It is unshaded, so this is all the
## night it gets; the plan of the country stays faintly there.
const TINT_FLOOR: float = 0.3
## The sun's height, in degrees: never lower while it is up, because shadows across half the
## screen hide more than they show; and its noon height by season.
const MIN_ELEVATION: float = 14.0
const NOON_ELEVATION: Dictionary = {"winter": 30.0, "spring": 46.0, "summer": 60.0, "autumn": 44.0}
const NOON_ELEVATION_UNKNOWN: float = 50.0
## How far under the horizon the sun and the moon go at their lowest, in degrees. Only the
## moon's lit side sees this: it faces the sun wherever the sun is.
const NADIR_DEPTH: float = 40.0
## A full moon stands where the sun does not, so it rides high in winter and low in summer.
const OPPOSITE_SEASON: Dictionary = {"winter": "summer", "summer": "winter", "spring": "autumn", "autumn": "spring"}

## The open sky's light for `input`, which may carry, each from 0 to 1:
##
##   daylight      how much of the sun is up (WorldClock.daylight())
##   warmth        how much a sunrise or sunset colours it (WorldClock.warmth())
##   moon          how much light the moon gives, when it is up
##   cloud         how much cloud covers the sky (WeatherState.cloud_cover())
##   snow, storm   whether it is snowing, or storming
##   fog           how thick the fog is (WeatherState.fog_weight())
##   blizzard      whether the snow is driven by a storm
##   darkness      how far the Necromancer's clouds cover it
##   lantern_need  how much the character's own light matters (from MUME's light symbol)
##
## Missing inputs are a clear midday. `day` is MapLighting's open sky, which a clear midday
## reproduces exactly.
static func outdoor(day: Dictionary, input: Dictionary) -> Dictionary:
	var d: float = clampf(float(input.get("daylight", 1.0)), 0.0, 1.0)
	var w: float = clampf(float(input.get("warmth", 0.0)), 0.0, 1.0)
	var m: float = clampf(float(input.get("moon", 0.0)), 0.0, 1.0)
	var c: float = clampf(float(input.get("cloud", 0.0)), 0.0, 1.0)
	var s: float = clampf(float(input.get("snow", 0.0)), 0.0, 1.0)
	var st: float = clampf(float(input.get("storm", 0.0)), 0.0, 1.0)
	var k: float = clampf(float(input.get("darkness", 0.0)), 0.0, 1.0)
	var need: float = clampf(float(input.get("lantern_need", 1.0)), 0.0, 1.0)
	var bz: float = clampf(float(input.get("blizzard", 0.0)), 0.0, 1.0)

	# Night, with or without a moon; the day as it has always been lit; and between them the
	# hour MUME calls dawn or dusk.
	var ambient: float = lerpf(lerpf(NIGHT_AMBIENT, NIGHT_AMBIENT_MOON, m), float(day["ambient"]), d)
	var ambient_color: Color = NIGHT_COLOR.lerp(NIGHT_COLOR_MOON, m).lerp(day["ambient_color"], d)
	var background: Color = NIGHT_BACKGROUND.lerp(NIGHT_BACKGROUND_MOON, m).lerp(day["background"], d)
	ambient_color = ambient_color.lerp(WARM_AMBIENT, WARM_AMBIENT_SHARE * w)
	background = background.lerp(WARM_BACKGROUND, WARM_BACKGROUND_SHARE * w)

	# The key light: the sun by day, the moon by night.
	var sun_part: float = float(day["sun"]) * d
	var moon_part: float = MOON_ENERGY * m * (1.0 - d)
	var key: float = sun_part + moon_part
	var sun_color: Color = SUN_DAY.lerp(SUN_LOW, w)
	var key_color: Color = sun_color
	if key > 0.0001:
		key_color = MOON_COLOR.lerp(sun_color, sun_part / key)

	# The dome: the same hour, the same moon and the same sunrise or sunset.
	var zenith: Color = NIGHT_ZENITH.lerp(NIGHT_ZENITH_MOON, m).lerp(DAY_ZENITH, d)
	var horizon: Color = NIGHT_HORIZON.lerp(NIGHT_HORIZON_MOON, m).lerp(DAY_HORIZON, d)
	var dim: float = lerpf(0.25, 1.0, d)
	zenith = zenith.lerp(WARM_ZENITH * lerpf(0.5, 1.0, d), 0.45 * w)
	horizon = horizon.lerp(WARM_HORIZON * dim, 0.75 * w)

	# Cloud takes the sun away and greys the sky; a storm darkens it besides. Snow keeps a
	# snowy day bright and cold.
	key *= 1.0 - 0.72 * c
	ambient *= 1.0 - 0.10 * c
	ambient_color = ambient_color.lerp(grey(ambient_color), 0.55 * c)
	background = background.lerp(grey(background) * (1.0 - 0.35 * st), 0.65 * c)
	ambient += 0.06 * s * d
	ambient_color = ambient_color.lerp(SNOW_AMBIENT, 0.30 * s)
	background = background.lerp(SNOW_BACKGROUND * lerpf(0.35, 1.0, d), 0.35 * s)
	# An overcast dome keeps the hour's brightness and loses its colour; the clouds drawn
	# over it do the rest.
	var gloom: float = 1.0 - 0.45 * st
	zenith = zenith.lerp(OVERCAST_ZENITH * dim * gloom, 0.7 * c)
	horizon = horizon.lerp(OVERCAST_HORIZON * dim * gloom, 0.6 * c)
	zenith = zenith.lerp(SNOW_SKY * dim, 0.45 * s)
	horizon = horizon.lerp(SNOW_SKY * dim, 0.5 * s)

	# The Necromancer's clouds take the sun and the moon whatever the hour.
	key *= 1.0 - k
	ambient *= 1.0 - 0.30 * k
	ambient_color = ambient_color.lerp(DARKNESS_AMBIENT, 0.6 * k)
	background = background.lerp(DARKNESS_BACKGROUND, 0.85 * k)
	zenith = zenith.lerp(DARKNESS_ZENITH, 0.92 * k)
	horizon = horizon.lerp(DARKNESS_HORIZON, 0.85 * k)

	ambient = maxf(ambient, AMBIENT_FLOOR)

	# Fog takes the colour of the light it hangs in; a blizzard's is the snow's own.
	var brightness: float = clampf(ambient / maxf(float(day["ambient"]), 0.01), 0.25, 1.1)
	var fog_color: Color = (ambient_color * brightness).lerp(background, 0.35)
	fog_color = fog_color.lerp(SNOW_AMBIENT * brightness, 0.6 * bz)
	fog_color.a = 1.0

	# The character's own light matters where the sky gives little: at night, and under the
	# Darkness, as far as MUME says they carry one.
	var lantern: float = LANTERN_OUTDOORS * need * clampf((1.0 - d) * 1.2 + 0.8 * k, 0.0, 1.0)

	return {
		"sun": key, "sun_color": key_color,
		"ambient": ambient, "ambient_color": ambient_color,
		"background": background,
		"fog": 0.0, "fog_color": fog_color,
		# Driven snow closes the view in as light fog does.
		"mist": clampf(maxf(float(input.get("fog", 0.0)), BLIZZARD_MIST * bz), 0.0, 1.0),
		"lantern": lantern, "rock": 0.0, "darkness": 0.0,
		"tint": tint(day, ambient, ambient_color, key, key_color),
		"exposure": 1.0,
		"zenith": zenith, "horizon": horizon,
	}

## How the light compares with a clear day, channel by channel, for the distant map: it is
## drawn unshaded, so it takes the night and the cloud as a colour to multiply by.
static func tint(day: Dictionary, ambient: float, ambient_color: Color, key: float, key_color: Color) -> Color:
	var lit: Color = ambient_color * ambient + key_color * (key * 0.6)
	var day_lit: Color = (day["ambient_color"] as Color) * float(day["ambient"]) + SUN_DAY * (float(day["sun"]) * 0.6)
	return Color(
		clampf(lit.r / maxf(day_lit.r, 0.01), TINT_FLOOR, 1.2),
		clampf(lit.g / maxf(day_lit.g, 0.01), TINT_FLOOR, 1.2),
		clampf(lit.b / maxf(day_lit.b, 0.01), TINT_FLOOR, 1.2))

## Where the sun is, as a unit vector from the ground towards it: rising in the east (+X),
## south (+Z) at noon, setting in the west (-X), over `arc` from 0 to 1 (WorldClock.sun_arc()).
static func sun_vector(arc: float, season: String = "") -> Vector3:
	var peak: float = float(NOON_ELEVATION.get(season, NOON_ELEVATION_UNKNOWN))
	var elevation: float = deg_to_rad(lerpf(MIN_ELEVATION, peak, sin(PI * clampf(arc, 0.0, 1.0))))
	var bearing: float = PI * clampf(arc, 0.0, 1.0)
	return Vector3(cos(elevation) * cos(bearing), sin(elevation), cos(elevation) * sin(bearing)).normalized()

## Where the moon is, from MMapper's five bearings; south when nobody knows.
static func moon_vector(position: String) -> Vector3:
	var arcs: Dictionary = {"east": 0.0, "southeast": 0.25, "south": 0.5, "southwest": 0.75, "west": 1.0}
	var arc: float = float(arcs.get(position, 0.5))
	var elevation: float = deg_to_rad(lerpf(20.0, 45.0, sin(PI * arc)))
	var bearing: float = PI * arc
	return Vector3(cos(elevation) * cos(bearing), sin(elevation), cos(elevation) * sin(bearing)).normalized()

## Where a body on a day's path is, as a unit vector from the ground: `arc` from 0 to 2 as
## WorldClock.sun_arc_full() and moon_arc() give it -- rising in the east at 0, highest in the
## south at 0.5, setting in the west at 1, and under the northern horizon until 2. True
## heights, for drawing: the horizon at 0 and 1, `peak` degrees at noon.
static func body_vector(arc: float, peak: float) -> Vector3:
	var a: float = fposmod(arc, 2.0)
	var bearing: float = PI * a
	var elevation: float = 0.0
	if a <= 1.0:
		elevation = deg_to_rad(peak * sin(PI * a))
	else:
		elevation = -deg_to_rad(NADIR_DEPTH * sin(PI * (a - 1.0)))
	return Vector3(cos(elevation) * cos(bearing), sin(elevation), cos(elevation) * sin(bearing)).normalized()

## Where the sun truly is, for the dome, at any hour: sun_vector() is where its light comes
## from, which never goes lower than MIN_ELEVATION.
static func true_sun_vector(arc: float, season: String = "") -> Vector3:
	return body_vector(arc, float(NOON_ELEVATION.get(season, NOON_ELEVATION_UNKNOWN)))

## How high the moon rides, in degrees: a full moon where the sun of the opposite season would
## be, a new one where this season's sun is.
static func moon_peak(season: String, fullness: float) -> float:
	var own: float = float(NOON_ELEVATION.get(season, NOON_ELEVATION_UNKNOWN))
	var opposite: float = float(NOON_ELEVATION.get(OPPOSITE_SEASON.get(season, ""), NOON_ELEVATION_UNKNOWN))
	return lerpf(own, opposite, clampf(fullness, 0.0, 1.0))

## Where the moon truly is, for the dome.
static func moon_sky_vector(arc: float, season: String = "", fullness: float = 1.0) -> Vector3:
	return body_vector(arc, moon_peak(season, fullness))

## Where the moonlight comes from: the moon, but never lower than the sun's light may come.
static func moon_light_vector(arc: float, season: String = "", fullness: float = 1.0) -> Vector3:
	var a: float = clampf(arc, 0.0, 1.0)
	var elevation: float = deg_to_rad(lerpf(MIN_ELEVATION, moon_peak(season, fullness), sin(PI * a)))
	var bearing: float = PI * a
	return Vector3(cos(elevation) * cos(bearing), sin(elevation), cos(elevation) * sin(bearing)).normalized()

## `from` turned `weight` of the way towards `to`, both directions, along the great circle
## between them. Vector3.slerp was handed an axis it had not normalised during an off-screen
## capture, so the axis is made and checked here; nearly the same and nearly opposite
## directions have no useful axis and blend straight instead.
static func turn(from: Vector3, to: Vector3, weight: float) -> Vector3:
	var a: Vector3 = from.normalized()
	var b: Vector3 = to.normalized()
	if a == Vector3.ZERO or b == Vector3.ZERO:
		return b if b != Vector3.ZERO else a
	var w: float = clampf(weight, 0.0, 1.0)
	var axis: Vector3 = a.cross(b)
	if axis.length() < 0.0001:
		var blended: Vector3 = a.lerp(b, w)
		return blended.normalized() if blended.length() > 0.0001 else (b if w >= 0.5 else a)
	axis = axis.normalized()
	if not axis.is_normalized():
		return a.lerp(b, w).normalized()
	return a.rotated(axis, a.angle_to(b) * w).normalized()

static func grey(color: Color) -> Color:
	var luminance: float = color.r * 0.3 + color.g * 0.59 + color.b * 0.11
	return Color(luminance * 0.96, luminance * 0.98, luminance * 1.02, color.a)
