class_name MapLighting
extends Node3D

# What sky a room stands under, and the light that follows from it.
#
# The map was lit by one overcast sun wherever the character was: a Moria hall and a
# hillside meadow came out at the same brightness, and the only thing saying which was
# which was the colour of the rock. What actually tells you that you are underground in
# MUME is that it is dark.
#
# A room names one of three skies -- open ground, something built over it, or rock -- and
# the world's light moves towards that sky rather than snapping to it, because a doorway is
# one step and an eye takes longer than that.
#
# The sun keeps its direction and loses its strength: underground there is no sun at all, a
# soft grey fill that keeps the whole room readable, and a faint warmth from what the
# character carries. Roofed rooms light themselves as well -- see MapRoomView.build_lamp --
# with lamps that fade in and out around the character; rooms under rock have none, since a
# hot spot in every room of a cave only showed where the lamps were.
#
# The distant map is darkened separately. MapHorizon draws every cell of the level in one
# unshaded batch, so no light reaches it and no light can take it away; `darkness` is what
# it is told instead.
#
# The open sky is the hour and the weather. With a WorldClock and a WeatherState bound, the
# open sky is no longer the constant below but SkyModel's light for MUME's hour, moon, cloud,
# snow, fog and Darkness where the body is; a roof lets a quarter of that daylight in and
# rock none. Every part of it moves gradually: the hour at the clock's own pace, the Darkness
# over most of a minute, and a lightning flash in a blink. The weather waits a moment and then
# comes over some seconds when the character walks into it -- MUME changes it as a zone border
# is crossed, and a room's step should not look like a switch -- and more slowly still when it
# changes where they stand. With nothing bound, or nothing known yet, the open sky is the old
# constant, so a map explored without a session looks as it always has.
#
# The sky itself is SkyDome's: the backdrop above the horizon, which the same light colours.
#
# The zoom has no say in the light (2026-10-02). Pulling back used to hand the view to a "survey
# light" -- the open noon with a fifth of the present light in it, no fog, no carried light, no
# lamps, the sun turned to the old north-western slant -- from zoom 28 to 110, so a night walk
# brightened as the travel zoom took the camera out (Bree at night: a mean luminance of 20 at
# zoom 21, 67 at 61, 90 at 90). "The lighting shouldn't change when you zoom out ... We went for
# immersiveness" (the user). Now the light, the fog at what the camera looks at, the lamps, the
# flash and the dome are the same at every zoom; closeness() is left only to what legibility
# needs far out, past the play zooms (NEAR_ZOOM): the falling weather, the horizon's relief and
# how far the distant map stays readable round the character (darkness_reach()).

## A flash of lightning has been shown, with its strength after the flashes setting. The
## weather view draws the bolt from this.
signal lightning(strength: float)
## A flash was called down on a point of the world (strike_at(): the spell call lightning), with its
## strength after the flashes setting. Sent after `lightning`, so the weather view stands its bolt there.
signal bolt_called(point: Vector3, strength: float)
## A setting the player chose here has changed and should be remembered between runs:
## `flashes`, which someone who asked for no flashes must not get back next time, and `ground_mist`.
signal settings_changed

## What each sky is made of. `sun` and `ambient` are energies, `lantern` the light the
## character carries for want of a real torch, and `darkness` how much of the distant map
## is swallowed. `mist` is weather fog, `tint` what the distant map is multiplied by, and
## `exposure` how much of the sky -- flashes included -- reaches in.
##
## The open values are the ones the explorer used everywhere before there were three: an
## overcast north-western light, deliberately short of white because the asset packs are
## already brighter than this world.
##
## `zenith` and `horizon` are the dome's own colours. Under a roof or rock there is no dome,
## and they are the backdrop's. Their dark parts read from CaveLight (FIX.796): under a roof and under rock the backdrop, the dome's colours and the haze are
## CaveLight.BACKDROP, derived from the darkest rock under the fill, never a number of their own.
const SKIES: Dictionary = {
	BakedRooms.OPEN: {
		"sun": 0.74, "sun_color": Color(0.99, 0.95, 0.85),
		"ambient": 0.62, "ambient_color": Color(0.60, 0.64, 0.70),
		"background": Color(0.19, 0.23, 0.25), "fog": 0.0, "fog_color": Color(0.22, 0.26, 0.28),
		"lantern": 0.0, "darkness": 0.0, "mist": 0.0, "murk": 0.0, "tint": Color(1.0, 1.0, 1.0), "exposure": 1.0,
		"zenith": SkyModel.DAY_ZENITH, "horizon": SkyModel.DAY_HORIZON,
	},
	# A shop or a hall: daylight through a door and a window, and a hearth for the rest.
	# Dimmer than outside and warmer, not dark -- somebody lives here. Behind it the same dark as under rock: a roof is
	# no lighter behind than rock (in an instance the open sky's colours past its doors, target()).
	BakedRooms.ROOFED: {
		"sun": 0.18, "sun_color": Color(0.99, 0.95, 0.85),
		"ambient": 0.38, "ambient_color": Color(0.54, 0.51, 0.46),
		"background": CaveLight.BACKDROP, "fog": 0.005, "fog_color": CaveLight.BACKDROP,
		"lantern": 1.6, "darkness": 0.55, "mist": 0.0, "murk": 0.0, "tint": Color(1.0, 1.0, 1.0), "exposure": 0.25,
		"zenith": CaveLight.BACKDROP, "horizon": CaveLight.BACKDROP,
	},
	# Rock overhead. No sun, and no light that can be pointed at: the room is lit by a soft
	# grey fill (CaveLight.FILL), enough to read the whole of it, and what the character carries
	# (CaveLight.LANTERN) warms the middle. Whatever is behind the rooms -- the backdrop, and the haze
	# the far walls fade into -- is CaveLight.BACKDROP, under the darkest lit rock, so the far
	# end of a hall only ever goes darker (MAPEDIT.1251, REQ-64).
	BakedRooms.UNDERGROUND: {
		"sun": 0.0, "sun_color": Color(0.99, 0.95, 0.85),
		"ambient": CaveLight.FILL, "ambient_color": CaveLight.FILL_COLOR,
		"background": CaveLight.BACKDROP, "fog": 0.006, "fog_color": CaveLight.BACKDROP,
		"lantern": CaveLight.LANTERN, "darkness": 1.0, "mist": 0.0, "murk": 0.0, "tint": Color(1.0, 1.0, 1.0), "exposure": 0.0,
		"zenith": CaveLight.BACKDROP, "horizon": CaveLight.BACKDROP,
	},
}

## How much of the open sky a room under rock takes at a cave's mouth (mouth_share()), and one room
## further in; and how much of the sun's strength outside comes in as fill through the mouth, since the
## sun itself does not (through_mouth()). A third of the way from the rock's fill to the day's at the
## mouth, which keeps the cave a cave and still reads as a place the day looks into.
const MOUTH_SHARE: float = 0.35
const NEAR_MOUTH_SHARE: float = 0.12
const MOUTH_SUN_FILL: float = 0.6

## The daylight standing in a cave's mouth (MapRoomView.build_mouth_lights()) at the open sky's full
## day, and how much of it is left when the character is out under that sky, where the sun already
## falls into the open-topped cave.
const MOUTH_LIGHT_ENERGY: float = 8.0
const MOUTH_LIGHT_OUTSIDE: float = 0.3

## How fast the light follows the character through a door, per second. Slow enough to read
## as an eye adjusting, fast enough that a doorway is not a corridor of its own.
const RESPONSE: float = 3.4

## How the weather's look follows MUME's report. MUME changes the weather mostly as the
## character walks into different weather, at a zone border: the change waits WEATHER_DELAY,
## as if noticed a step later, and then comes over eight or nine seconds. Weather that turns
## where the character stands -- clouds gathering, rain setting in -- takes half a minute.
## A preview answers at once, at the old pace, since someone is waiting to see it.
const WEATHER_DELAY: float = 0.6
const WALKED_RESPONSE: float = 0.35
const SETTLING_RESPONSE: float = 0.1
const PREVIEW_RESPONSE: float = 1.2
## A change of weather this close to a step, before or after it, was walked into.
const WALK_WINDOW: float = 1.5
## Fog thickens and thins a little faster than the sky changes.
const FOG_SHARE: float = 1.3
## The Necromancer's clouds "roll in": slower, a quarter of a minute to cover the sky.
const DARKNESS_RESPONSE: float = 0.3
## How fast the hour's light catches up when the clock is set again, or first learned. The
## hour itself moves at the clock's pace; this only smooths a jump.
const TIME_RESPONSE: float = 0.8
## Where the camera starts to be reading the map rather than playing, and where it is wholly: the
## zooms closeness() eases over. Only legibility goes with it -- the falling weather, the horizon's
## relief, the distant map's readable reach -- and never the light (the header). NEAR_ZOOM is past
## every zoom of play: the base 21, the travel zoom's MAX_SIZE (68.6) and a wheel's usual reach.
## It was 28 to 110, and the light went with it.
const NEAR_ZOOM: float = 110.0
const FAR_ZOOM: float = 220.0
## How far round what the camera looks at the distant map keeps half its colour under a roof or
## rock before it goes into the backdrop (horizon.gdshader's `reach`), at every play zoom; reading
## the map it widens to DARK_REACH_PER_ZOOM times the zoom. It was that from zoom 24 on, so the
## travel zoom under rock lit the far cells up.
const DARK_REACH: float = 120.0
const DARK_REACH_PER_ZOOM: float = 5.0
## How much past the last room drawn in detail the distant map may still keep half its colour at a
## play framing (darkness_reach()): a half again of what is drawn, so the tiles go out into the rock
## within about a room of where the rooms stop. Seven rooms of lit plan past the end of what is
## drawn is a hall's far end reading as a wide, bright floor opening onto a big space (FIX.150).
const DARK_REACH_PAST: float = 1.5
## The camera's distance from what it looks at at the play zoom (21 times EYE_PER_ZOOM): the haze
## of a roof, rock or a dark wood (exponential fog, from the camera) is as thick at what the camera
## looks at, from any farther, as it is from here (apply_fog()).
const FOG_EYE: float = 21.0 * 1.37

## How far the carried light reaches. Wider than a room, so a doorway is lit from both
## sides and the next room is not a black wall.
const LANTERN_RANGE: float = 26.0
## How the carried light falls off: the old steep curve under the open sky, where it is a
## lantern in the night, and a flat one where the dark is the place itself, so that under
## rock it is a gentle warmth over the room rather than a hot spot on the floor. The curve
## follows the distant map's darkness, which is 1 under rock, about half under a roof and 0
## outside.
const LANTERN_FALLOFF_OPEN: float = 1.4
const LANTERN_FALLOFF_ROCK: float = CaveLight.LANTERN_FALLOFF

## Room lamps (MapRoomView.build_lamp) are lit only near the character, full within
## LAMP_NEAR of them and gone by LAMP_FAR, at every zoom.
##
## This is the flicker fix. The GL Compatibility renderer draws at most
## `max_renderable_lights` (32) omni lights in a frame and at most `max_lights_per_object`
## (8) on one mesh, and over either limit it drops lights in the order its culling and light
## pairing happen to list them, which changes whenever a room is streamed in or out and
## whenever the carried light moves across a mesh. With a lamp in every roofed and
## underground room of the 17 by 17 window -- 40 to 65 of them in Moria or the goblin
## warrens -- and a lamp range reaching the floors of all eight neighbours, every floor had
## nine or ten lights for eight places. Underground rooms no longer have lamps at all; a
## roofed room's lamp is short enough to reach only its own floor and its four side
## neighbours', and fading lamps by distance keeps the whole count near twenty. Nothing is
## switched: a lamp's energy goes smoothly to nothing before it is hidden.
const LAMP_NEAR: float = 24.0
const LAMP_FAR: float = 40.0
## How fast a lamp follows its share, per second: quick enough to keep up with a step or a
## wheel click, slow enough that a room built beside the character fades up.
const LAMP_RESPONSE: float = 8.0

## Race-dependent sight in the dark: STUB, no effect yet.
##
## MUME's help says orcs and trolls "see in the dark without a light source" (help orcs,
## help trolls); no other race's page says so, dwarves and elves included, and the spell
## 'night vision' gives anyone the same for a while. `dark_sight` is set from the profile's
## race (1 for those two, 0 for the rest) when a profile is applied, and nothing reads it
## yet. When the user asks for it, the plan is to lift the underground and night fill by
## DARK_SIGHT_AMBIENT * dark_sight in target() -- a grey, colourless lift, since sight in the
## dark sees shapes rather than colours -- and to lower the carried light's share by as
## much, since such a character needs none. DARK_SIGHT_AMBIENT stays 0 until then, so
## setting the value changes nothing on screen.
const DARK_SIGHT_RACES: Dictionary = {"orc": 1.0, "troll": 1.0}
const DARK_SIGHT_AMBIENT: float = 0.0

## A flash: how fast it dies, per second, and how much it adds at full strength.
const FLASH_DECAY: float = 8.0
const FLASH_AMBIENT: float = 0.8
const FLASH_SUN: float = 0.5
## Lightning in a storm, for anyone flashes trouble as much as for looks: at most one every
## few seconds, whatever MUME or chance says.
const STRIKE_GAP_MSEC: int = 4000
const STRIKE_INTERVAL: Vector2 = Vector2(6.0, 25.0)
## The camera's distance for a given zoom when nobody says: OrbitRig's framing at fov 40.
const EYE_PER_ZOOM: float = 1.37
## How far the sun's shadow reaches: SHADOW_PER_EYE times the distance from the camera to what
## it looks at, never nearer than SHADOW_NEAREST nor farther than SHADOW_FARTHEST.
##
## It reached 180 whatever the view. At room framing the camera stands about 29 from the
## character and the ground at the top of the screen lies only about 41 deep in its view, yet
## every mesh within 180 was drawn again into up to four shadow splits: in Bree that was 2,124
## of the frame's 2,264 draw calls, and 85 to 95 per cent of them in every open-air view.
## Reaching 60 there leaves 468. The ground at the top of the screen lies 1.41 times the eye's
## distance deep at the rig's usual pitch, and a shadow fades out over the last fifth of its
## reach, so SHADOW_PER_EYE (1.8) keeps every shadow on screen as it was at any zoom: the
## plain eye plus 30 first tried here lost the tree shadows along the top of the screen at
## zoom 60. From about zoom 75 on it is the old 180 again; in first person, where the eye is
## four from what it looks at, it is the nearest reach, which leaves the distant walls seen
## through a doorway without their shadows.
const SHADOW_PER_EYE: float = 1.8
const SHADOW_NEAREST: float = 60.0
const SHADOW_FARTHEST: float = 180.0

var environment := Environment.new()
var sun := DirectionalLight3D.new()
## The sun on what stands under rock, while the character is at a cave's mouth (ROCK_LAYER); hidden
## everywhere else, where the sun is the same light on every layer.
var rock_sun := DirectionalLight3D.new()
## The open sky's light on the ground outside in an instance (OUTSIDE_LAYER), over the sky the character
## stands under: the sun's strength it lacks, and a fill from straight above for the ambient it lacks.
var open_sun_light := DirectionalLight3D.new()
var open_fill_light := DirectionalLight3D.new()
var lantern := OmniLight3D.new()
## A spot at no strength hung with the carried light, pointing down: the materials near the character are drawn
## with a spot light from the first frame, so the programs for it are made then, and not on the first step into a
## cave's mouth, whose daylight is a spot (MapRoomView.build_mouth_lights()). See apply() for why.
var lantern_spot := SpotLight3D.new()
## The strength an omni or spot light is left at where it gives nothing: the renderer passes over one at no strength
## at all, and the first spot shown then made its programs (a new spot near the character: 228 ms off screen with no
## shader cache, 27 with the spot at this strength). A ten-thousandth of the carried light's is nothing to the eye.
## Measured on Compatibility (now the OpenGL fallback's and the web's); harmless on Forward+.
const IDLE_ENERGY: float = 0.0001
## The sky the character is under now. The light is on its way to this, not necessarily at it.
var sky: String = BakedRooms.OPEN
## How much of the open sky reaches the room under rock the character is in through a cave's mouth
## (mouth_share()): MOUTH_SHARE at the mouth, NEAR_MOUTH_SHARE one room further in, and 0 deeper.
var mouth: float = 0.0
## Whether the character is in an instance (a space drawn in its own frame, MapLayout.frame_of()),
## where the world is not drawn round the rooms and InstanceSurround stands in for it (TODO 1.16). Set by
## enter(). A roofed room there keeps the open sky's colours behind its doors and windows -- the world's
## hour and weather, not the roof's near-black backdrop -- and an open one a light haze, so that what is
## seen past the rooms fades into fog or sky and never into a void.
var in_instance: bool = false
## The haze an open room of an instance keeps at room framing, over the open sky's own fog (none):
## enough for the surround to fade into by its edge.
const INSTANCE_HAZE: float = 0.0025
## In an instance, how many rooms past what the camera looks at the fog begins, and over how many more it
## closes in (apply_fog()).
## In a room of an instance that looks out (the room field `looks_out`), where the world beyond the
## opening is seen from the anchor (InstanceSurround): the sky is the open sky's, a share of the day comes
## in, and the fog stands as far off as the land seen is.
var looking_out: bool = false
## Whether the world outside is seen from the character's room (sees_outside(), set by enter()), and how much of the outside lights it
## gets now, eased as the rest of the light is: 0 deep under rock, where the surround and the frame's land in view are lit as the cave.
var outside_seen: bool = true
var _outside_share: float = 1.0
const LOOKOUT_FOG_BEGIN: float = 30.0
const LOOKOUT_FOG_DEPTH: float = 170.0
const INSTANCE_FOG_BEGIN: float = 2.5
const INSTANCE_FOG_DEPTH: float = 12.0
## Whether the character is in a space that shows what lies below (Storeys.below_shown(): a shaft seen down its void).
## Set by enter(). There what stands behind the rooms is no rock but the void (the picture of 2026-10-08: "the shaft is
## a flat dark area, no depth"). The backdrop and the fog are CaveLight.VOID, under the rock's backdrop, and the fog by depth begins nearer and closes sooner (VOID_FOG_BEGIN,
## VOID_FOG_DEPTH against INSTANCE_FOG_BEGIN, INSTANCE_FOG_DEPTH), so that each level down the shaft is darker than
## the one over it and the bottom is nearly lost.
var over_void: bool = false
const VOID_FOG_BEGIN: float = 2.5
const VOID_FOG_DEPTH: float = 12.0
## The dark of the void lies BELOW the body: a fog by height, from VOID_FOG_UNDER under the floor the body stands on
## (`void_floor`, enter()) and thicker the deeper (VOID_FOG_HEIGHT, the environment's fog_height_density). A fog by
## depth alone, on a camera looking down at 45 degrees, darkens a room three cells north on the body's own level as
## much as one three cells under it.
var void_floor: float = 0.0
const VOID_FOG_UNDER: float = 12.0
const VOID_FOG_HEIGHT: float = 0.012
## How much of the ambient light the open sky has over the character's that the fill from above gives
## the ground outside (apply_outside()): a light from above lights level ground more than the ambient does.
const OUTSIDE_FILL: float = 0.8
## The light as it currently stands: the same keys as a sky, each on its way to that sky's.
var current: Dictionary = {}
## The light as last applied (apply()): `current` as it stood then. The zoom has no say in it.
var shown: Dictionary = {}
## How far the camera has pulled back, as the rig's own zoom measure.
var zoom: float = 20.0
## How far the camera is from what it looks at, for the fog band.
var eye_distance: float = 30.0

## The hour and the weather, when bound. Either may be missing.
var clock: WorldClock = null
var weather: WeatherState = null
## The hour's light as the eye has it, and the weather's parts, each easing towards what
## the clock and MUME say.
var hours: Dictionary = {"daylight": 1.0, "warmth": 0.0, "moon": 0.0}
var mix: Dictionary = {"cloud": 0.0, "rain": 0.0, "snow": 0.0, "storm": 0.0, "blizzard": 0.0, "fog": 0.0, "darkness": 0.0}
## What MUME's report asks the weather to be, as last seen; what the eye is moving to, once
## the delay is over; and how fast.
var _weather_asked: Dictionary = {}
var _weather_goal: Dictionary = {}
var _weather_rate: float = WALKED_RESPONSE
## When the report last changed, and when the character last stepped somewhere, on this
## node's own clock, which only advance() moves.
var _asked_at: float = -1.0
var _stepped_at: float = -100.0
var _time: float = 0.0
var _last_delta: float = 0.0
## The sky itself.
var dome := SkyDome.new()
## A lightning flash, dying away; and "on", "soft" or "off" for how strong one may be.
var flash: float = 0.0
var flashes: String = "on"
## How strong the misty places' ground sheets are drawn (MazeMist's place mist, TODO Y.11): "on", "faint" or "off", a
## player's choice in Game > Ground mist, kept in the user settings (settings()). Only the places' mist: the maze's stays as it is.
var ground_mist: String = "on"
const GROUND_MIST: Dictionary = {"on": 1.0, "faint": 0.5, "off": 0.0}
var _second_flash: float = -1.0
var _next_strike: float = 8.0
var _last_strike_msec: int = -STRIKE_GAP_MSEC
## Which way the key light comes from: the old slant, and where the sun or moon is now.
var default_vector: Vector3 = Vector3.UP
var light_vector: Vector3 = Vector3.UP
## How well the character sees without light, 0 to 1, from the profile's race. STUB: see
## DARK_SIGHT_RACES; nothing reads it yet.
var dark_sight: float = 0.0
## Where the carried light's bearer stands, for the room lamps' distance fade, and how far
## the lamps move towards their share in this apply().
var _bearer: Vector3 = Vector3.ZERO
var _lamp_weight: float = 1.0
## The day outside as the daylight in a cave's mouth takes it: its strength against a clear noon, and
## its colour, the sun's warmed by the sky's fill. Set every frame by advance().
var _daylight: float = 1.0
var _daylight_color := Color(0.95, 0.93, 0.86)
## How far the character has gone in from the open sky, eased as the rest of the light is: 0 out
## under it, 1 under a roof or rock.
var _under: float = 0.0
## The sun's strength on the world outside the rock, eased as the rest of the light is: at a cave's mouth
## the open sky's own, and elsewhere what the sky the character is under gives it (`sun`).
var _outside_sun: float = 0.74

func _ready() -> void:
	# Which colour space the sky shader writes in (colour_space.gdshaderinc): its own on Compatibility, linear on
	# Forward+ and Mobile. The spatial shaders ask the renderer themselves (OUTPUT_IS_SRGB).
	RenderingServer.global_shader_parameter_set("linear_output", 0.0 if RenderPath.srgb_output() else 1.0)
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	dome.attach(environment)
	world.environment = environment
	refresh_lighting()
	add_child(world)
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-58, -28, 0)
	sun.light_color = Color(0.99, 0.95, 0.85)
	# Game > Graphics…, Shadows (GraphicsSettings; on unless the player turned it off): the sun's only.
	sun.shadow_enabled = GraphicsSettings.live_shadows()
	sun.directional_shadow_max_distance = SHADOW_FARTHEST
	lay_cascades(sun, GraphicsSettings.live_cascades())
	add_child(sun)
	rock_sun.name = "RockSun"
	rock_sun.light_cull_mask = RenderLayers.ROCK_LAYER
	# No shadow: it lights only the rock round a cave's mouth, and only while the character is there.
	rock_sun.shadow_enabled = false
	# Shown at no strength where it is not wanted, as every light here is (apply()).
	rock_sun.light_energy = 0.0
	add_child(rock_sun)
	for light: DirectionalLight3D in [open_sun_light, open_fill_light]:
		light.light_cull_mask = RenderLayers.OUTSIDE_LAYER
		light.shadow_enabled = false
		light.light_energy = 0.0
		add_child(light)
	open_sun_light.name = "OutsideSun"
	open_fill_light.name = "OutsideFill"
	open_fill_light.basis = Basis.looking_at(Vector3.DOWN, Vector3.FORWARD)
	default_vector = sun.basis.z.normalized()
	light_vector = default_vector
	_sun_aim = default_vector
	_sun_normal_bias = sun.shadow_normal_bias
	lantern.name = "Lantern"
	lantern.light_color = Color(1.0, 0.83, 0.60)
	lantern.omni_range = LANTERN_RANGE
	lantern.omni_attenuation = 1.4
	# No shadow: it follows the character through walls the camera is already seeing
	# through, and a shadow from it would flicker across every fading wall in the window.
	lantern.shadow_enabled = false
	lantern.light_energy = IDLE_ENERGY
	add_child(lantern)
	lantern_spot.name = "LanternSpot"
	lantern_spot.light_energy = IDLE_ENERGY
	lantern_spot.shadow_enabled = false
	lantern_spot.spot_range = LANTERN_RANGE
	lantern_spot.spot_angle = 70.0
	lantern_spot.rotation_degrees = Vector3(-90, 0, 0)
	add_child(lantern_spot)
	# The fog is on from the first frame, at no density where there is none (apply_fog()).
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_density = 0.0
	snap(sky)
	# While the map loads (see "The warm-up").
	warm_up.call_deferred()

## The ways out a mouth's daylight is looked along (mouth_share()).
const _WAYS: Array[String] = ["north", "east", "south", "west", "up", "down"]

## The hour and the weather to light the open sky by. Either may be null.
## Game > Graphics…, Shadows: the sun casts shadows, or none, from now on (the cave's rock light and the lantern
## cast none either way).
func set_sun_shadows(on: bool) -> void:
	sun.shadow_enabled = on

## Game > Graphics…, Shadow cascades (GraphicsSettings.CASCADES_KEY): the sun's shadow split into `count`, from now on.
func set_sun_cascades(count: int) -> void:
	lay_cascades(sun, count)

## The one writer of how many cascades a sun's shadow is split into (facts.json row `sun.cascades`): 2 or 4 (any other
## count reads as GraphicsSettings.CASCADES_DEFAULT).
static func lay_cascades(light: DirectionalLight3D, count: int) -> void:
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS \
		if GraphicsSettings.cascades_count(count) == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS

## Game > Graphics…, the Lighting rows (FEAT.373), as they stand for this run: at once; none but on Forward+.
func refresh_lighting() -> void:
	_ambient_scale = GraphicsSettings.apply_lighting(environment, GraphicsSettings.live_lighting(),
		RenderingServer.get_current_rendering_method())
	land_natural = GraphicsSettings.live_land_light() == "natural"
	# The flat ambient's new share shows on the next frame, not at the next REFRESH.
	_applied_at = -INF

## The ambient's source for the Land light row (FEAT.382 C), the one place it is set after SkyDome.attach(): Map the hour's
## colour alone (COLOR, as always); Natural the sky's light mixed in (BG, ambient_light_sky_contribution NATURAL_SKY_SHARE by how
## open the sky is over the room: none under a roof or rock, eased as the character goes in, MapLighting's own _under).
func apply_land_light() -> void:
	var source: int = Environment.AMBIENT_SOURCE_BG if land_natural else Environment.AMBIENT_SOURCE_COLOR
	if environment.ambient_light_source != source:
		environment.ambient_light_source = source
	if land_natural:
		environment.ambient_light_sky_contribution = NATURAL_SKY_SHARE * (1.0 - clampf(_under, 0.0, 1.0))

## The flat ambient's share (GraphicsSettings.apply_lighting(): Flat fill while World light draws, else 1).
var _ambient_scale: float = 1.0
## Graphics > Land light is Natural (FEAT.382 C; GraphicsSettings.live_land_light(), read at refresh_lighting()): the land is lit
## by the renderer (WorldTerrain.set_light(), flat_light()'s "natural"), and the ambient takes the sky's share (apply_land_light()).
var land_natural: bool = false
## How much of the ambient comes from the sky in Natural, under the open sky (ambient_light_sky_contribution): the rest is the
## hour's colour as in Map, so the night, the Darkness and the weather keep their say; none under a roof or rock.
const NATURAL_SKY_SHARE: float = 0.25

func bind(world_clock: WorldClock, weather_state: WeatherState) -> void:
	clock = world_clock
	weather = weather_state
	if weather != null and not weather.weather_event.is_connected(on_weather_event):
		weather.weather_event.connect(on_weather_event)

## MUME's own lightning, as MMapper read it: a flash here, or on the horizon when the line says
## which side it was seen from. "The lightning has stopped." is not a flash.
func on_weather_event(event: Dictionary) -> void:
	if str(event.get("kind", "")) != "lightning" or str(event.get("level", "")) == "none":
		return
	var side: String = str(event.get("direction", ""))
	if side.is_empty():
		strike()
	else:
		distant_strike(side)

## The character has arrived somewhere. The light starts moving towards that room's sky.
##
## A step through a door blends; a relocation jumps, because nothing walked anywhere and a
## fade would only be the map admitting it had been somewhere else.
func enter(catalogue: MapCatalogue, overlay: MapOverlay, id: String, jump: bool = false) -> void:
	stepped()
	var wanted: String = BakedRooms.OPEN if BakedRooms.house_inside(catalogue, [id]) else BakedRooms.look_sky(catalogue, id)   # in its own house model (ADR 0093): the day through its openings
	in_instance = catalogue.layout != null and catalogue.rooms.has(id) and catalogue.layout.frame_of(id) != MapLayout.WORLD
	mouth = mouth_share(catalogue, overlay, id) if wanted == BakedRooms.UNDERGROUND else 0.0
	looking_out = in_instance and overlay != null and overlay.resolve(catalogue, id).get("looks_out", null) is Dictionary
	outside_seen = sees_outside(wanted, mouth, looking_out, catalogue, overlay, id)
	# Over a void too on a storey of Durin's Chimney (ChimneyLevels, MAPEDIT.22): its shaft is open under the level.
	over_void = in_instance and (Storeys.below_shown(catalogue.layout, catalogue.layout.frame_of(id))
		or not ChimneyLevels.on_storey(catalogue, catalogue.layout.frame_of(id), catalogue.layout.storey_of(id)).is_empty())
	void_floor = catalogue.layout.ground.stand_height(id) if over_void else 0.0
	gloom = gloom_of(catalogue, overlay, id) if wanted == BakedRooms.OPEN else 0.0
	if jump:
		snap(wanted)
		return
	sky = wanted

## How much of the open sky a room under rock has through a cave's mouth: MOUTH_SHARE where one of
## its own sides is the mouth with no door (MapPresentation.cave_mouth()), a little more with two,
## NEAR_MOUTH_SHARE where a way leads from it into such a room, and none deeper in. A door is taken to
## be shut, as MUME keeps doors until somebody opens them.
##
## Inside a cave the whole view took the underground light, the bright day beyond its mouth
## included, and nothing said daylight came in at the mouth: "It is bright day outside, but the light
## in the cave does not let this light to flow in through the big opening."
static func mouth_share(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	var own: int = open_mouths(catalogue, overlay, id)
	if own > 0:
		return minf(MOUTH_SHARE + (own - 1) * 0.1, 0.6)
	for direction: String in _WAYS:
		for other: String in ExitRule.of_room(catalogue.rooms, id, direction):
			if catalogue.rooms.has(other) and other != id and open_mouths(catalogue, overlay, other) > 0:
				return NEAR_MOUTH_SHARE
	return 0.0

## Whether the world outside an instance is seen from where the character stands, lit as the open sky lights it (apply_outside()):
## under the open sky; at or one room in from a cave's mouth (`share` > 0); in a look-out; or under a roof with a way out to a room
## under the open sky (a house's door). Deep under rock, nothing (FIX.796: the hall's far end was sunlit, "as if there would be sun
## coming in", MAPEDIT.1251 at 97368, REQ-64 at 61).
static func sees_outside(wanted: String, share: float, looks_out: bool, catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if wanted == BakedRooms.OPEN or share > 0.0 or looks_out:
		return true
	if wanted != BakedRooms.ROOFED or catalogue == null or not catalogue.rooms.has(id):
		return false
	for direction: String in _WAYS:
		for other: String in ExitRule.of_room(catalogue.rooms, id, direction):
			if other != id and catalogue.rooms.has(other) and BakedRooms.look_sky(catalogue, other) == BakedRooms.OPEN:
				return true
	return false

## How many of a room's sides are a cave's mouth with no door.
static func open_mouths(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> int:
	if not CaveRule.applies_to(catalogue.field(id, "terrain", "")):
		return 0
	var count: int = 0
	for side: int in range(4):
		var edge: Dictionary = BakedEdges.closure_on(catalogue, id, side)
		if bool(edge.get("mouth", false)) and not bool(edge["door"]):
			count += 1
	return count

## The character has just moved: a change of weather reported about now was walked into.
func stepped() -> void:
	_stepped_at = _time

## Puts the light where it is meant to be at once, for a relocation or the first room.
func snap(wanted: String) -> void:
	sky = wanted
	_under = 0.0 if sky == BakedRooms.OPEN else 1.0
	current = target(sky, outdoor()).duplicate()
	_outside_sun = outside_sun(outdoor(), current)
	_outside_share = 1.0 if outside_seen else 0.0
	_lamp_weight = 1.0
	apply()

## Whether anything is known about the hour or the weather. Until it is, the open sky is the
## constant it always was.
func informed() -> bool:
	return (clock != null and clock.known()) or (weather != null and weather.known)

## The open sky's light now.
func outdoor() -> Dictionary:
	if not informed():
		return SKIES[BakedRooms.OPEN]
	return SkyModel.outdoor(SKIES[BakedRooms.OPEN], {
		"daylight": hours["daylight"], "warmth": hours["warmth"], "moon": hours["moon"],
		"cloud": mix["cloud"], "snow": mix["snow"], "storm": mix["storm"], "fog": mix["fog"],
		"blizzard": mix["blizzard"], "darkness": mix["darkness"], "lantern_need": lantern_need(),
	})

## What a sky comes to under the open sky `open_now`: all of it outside, a quarter of the
## daylight through a door, nothing under rock.
func target(name: String, open_now: Dictionary) -> Dictionary:
	match name:
		BakedRooms.OPEN:
			var open: Dictionary = DarkWood.under_trees(open_now, gloom, first_person)
			if in_instance:
				open = open.duplicate()
				open["fog"] = maxf(float(open["fog"]), INSTANCE_HAZE)
				# The surround's ground fades into the sky's own horizon, so no band stands between them.
				open["fog_color"] = open["horizon"]
			return open
		BakedRooms.UNDERGROUND:
			var lit: Dictionary = through_mouth(open_now, MOUTH_SHARE if looking_out else mouth)
			if looking_out:
				# A look-out: the sky beyond its opening is the open sky's, whole.
				for key: String in ["background", "zenith", "horizon"]:
					lit[key] = open_now[key]
				lit["fog_color"] = open_now["horizon"]
				lit["exposure"] = open_now["exposure"]
				lit["fog"] = INSTANCE_HAZE
			elif in_instance and mouth > 0.0:
				# In an instance the land past the mouth is the surround's, lit as outside and fading into the
				# sky's horizon: the sky seen through the mouth is the dome's, not the flat backdrop -- a dark
				# band over the land outside, seen in first person.
				var seen: float = clampf(mouth * 2.0, 0.0, 1.0)
				lit["fog_color"] = CaveLight.BACKDROP.lerp(open_now["horizon"] as Color, seen)
				lit["exposure"] = maxf(float(lit["exposure"]), float(open_now["exposure"]) * seen)
			elif over_void:
				# A shaft seen down its void (over_void): behind the rooms the void, not rock.
				lit = lit.duplicate()
				for key: String in ["background", "zenith", "horizon", "fog_color"]:
					lit[key] = CaveLight.VOID
			return lit
		BakedRooms.ROOFED:
			var roof: Dictionary = (SKIES[BakedRooms.ROOFED] as Dictionary).duplicate()
			var outside: float = clampf(float(open_now["sun"]) / float(SKIES[BakedRooms.OPEN]["sun"]), 0.0, 1.0)
			roof["sun"] = float(roof["sun"]) * outside
			roof["ambient"] = float(roof["ambient"]) * lerpf(0.8, 1.0, outside)
			roof["sun_color"] = open_now["sun_color"]
			# The world beyond the door is the open sky's.
			roof["tint"] = open_now["tint"]
			# In an instance nothing of the world stands round the rooms to be seen through a door but
			# the surround (InstanceSurround), which fades into the fog: the open sky's colours, at the
			# hour and in the weather outside, not the roof's near-black backdrop. Only where a way leads out to the open sky
			# (outside_seen, sees_outside()): a shop or an inner hall of an instance with no door out keeps the dark's own
			# backdrop (CaveLight), as the outside lights give it nothing (apply_outside(), FIX.796).
			if in_instance and outside_seen:
				for key: String in ["background", "zenith", "horizon"]:
					roof[key] = open_now[key]
				roof["fog_color"] = open_now["horizon"]
				# And the dome over it (SkyDome's presence goes with the exposure): seen past a door, the sky
				# stood as the flat backdrop over a light line where the ground went into the fog.
				roof["exposure"] = open_now["exposure"]
				# The roof's haze, in the sky's lighter colour, washed the room out: a lighter one.
				roof["fog"] = minf(float(roof["fog"]), INSTANCE_HAZE)
			return roof
	return SKIES[BakedRooms.UNDERGROUND]

## How dark it is under the trees where the character stands, 0 to 1: a dark wood's `gloom`
## (Mirkwood 0.85, Dol Guldur 0.95; data/overlays/regions.json). Only under the open sky; a house or a
## cave in the wood is lit as its own sky says. Set by enter(); the light eases to it as it eases to a
## new sky. The light under it: DarkWood. Whether the camera is the character's eyes (frame()): the gloom is darker there.
var gloom: float = 0.0
var first_person: bool = false

## A room's gloom: its overlay's `gloom` or its crowns' (GroundCanopy.gloom()), the more, under the open sky only.
static func gloom_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	if BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
		return 0.0
	return clampf(maxf(float(overlay.resolve(catalogue, id).get("gloom", 0.0)), GroundCanopy.gloom(catalogue, overlay, id)), 0.0, 1.0)

## The light under rock with `share` of the open sky `open_now` coming in at a cave's mouth: more of
## the fill -- as much as the sun and the sky's own fill would give, by that share, and never less than
## the rock's -- in the sky's colour, and the world beyond the mouth seen as it is: its sky behind the
## opening rather than the rock's backdrop, and the distant map not swallowed. The sun itself stays
## out; what comes in at the mouth is the daylight MapRoomView.build_mouth_lights() stands there. It
## follows the hour and the weather as the open sky does, so a mouth at night lets in the night.
static func through_mouth(open_now: Dictionary, share: float) -> Dictionary:
	var rock: Dictionary = SKIES[BakedRooms.UNDERGROUND]
	if share <= 0.0:
		return rock
	var lit: Dictionary = rock.duplicate()
	var seen: float = clampf(share * 2.0, 0.0, 1.0)
	var fill: float = float(open_now["ambient"]) + float(open_now["sun"]) * MOUTH_SUN_FILL
	lit["ambient"] = maxf(float(rock["ambient"]), lerpf(float(rock["ambient"]), fill, share))
	lit["ambient_color"] = (rock["ambient_color"] as Color).lerp(open_now["ambient_color"] as Color, share)
	lit["darkness"] = lerpf(float(rock["darkness"]), float(open_now["darkness"]), seen)
	lit["exposure"] = lerpf(float(rock["exposure"]), float(open_now["exposure"]), share)
	lit["tint"] = (rock["tint"] as Color).lerp(open_now["tint"] as Color, seen)
	for key: String in ["background", "zenith", "horizon", "fog_color"]:
		lit[key] = (rock[key] as Color).lerp(open_now[key] as Color, seen)
	lit["fog"] = lerpf(float(rock["fog"]), float(open_now["fog"]), share)
	lit["mist"] = lerpf(float(rock["mist"]), float(open_now["mist"]), share)
	return lit

## What the sun should be on the world outside the rock: at a cave's mouth (`mouth`), the open sky's
## sun `open_now`; anywhere else the sky's own, `wanted`. Deep in a cave nothing outside is in sight,
## and the sun stays out as it always has, with no shadow pass over the whole window for it.
func outside_sun(open_now: Dictionary, wanted: Dictionary) -> float:
	if sky == BakedRooms.UNDERGROUND and mouth > 0.0:
		return float(open_now["sun"])
	return float(wanted["sun"])

## How lit the character's room is by a light, from MUME's prompt light symbol alone (the user, 2026-12-03: "The symbol in
## the promot is the truth. If someone in the room has light - it shows this ... a sneaking enemy eith lught source will
## light your room"; MUME help PROMPT, https://mume.org/help/prompt: `*` sunlight, `!` artificial light, `)` moonlight,
## `o` darkness). Whose light it is (ours, a friend's, an enemy's) and what our figure carries (CarriedLight) play no
## part. Before MUME has given a symbol (offline, the demo), lit, as the trial's lantern (FEAT.373) always was.
##
## `*` is sunlight in today's help, but the old logs show it at night too, in places that are
## lit of themselves; after dark it is taken as a lit place, with a light of its own nearby.
func lantern_need() -> float:
	var symbol: String = weather.light if weather != null else ""
	if symbol.is_empty():
		return 1.0      # no symbol yet: lit, as the trial's lantern always was (FEAT.373)
	match symbol:
		"artificial": return 1.0
		"dark": return 0.0
		"moon": return 0.25
		"sun": return 0.0 if float(hours["daylight"]) > 0.5 else 0.7
	return 1.0

## Moves the light towards the current sky by one frame.
func advance(delta: float) -> void:
	delta = maxf(delta, 0.0)
	_time += delta
	_last_delta = delta
	follow_hours(delta)
	follow_weather(delta)
	follow_flash(delta)
	var skies: Array = _skies()
	var open_now: Dictionary = skies[0]
	var wanted: Dictionary = skies[1]
	var weight: float = clampf(1.0 - exp(-RESPONSE * delta), 0.0, 1.0)
	_daylight = clampf((float(open_now["sun"]) + float(open_now["ambient"]) * 0.5)
		/ (float(SKIES[BakedRooms.OPEN]["sun"]) + float(SKIES[BakedRooms.OPEN]["ambient"]) * 0.5), 0.0, 1.0)
	_daylight_color = (open_now["sun_color"] as Color).lerp(open_now["ambient_color"] as Color, 0.35)
	_under = lerpf(_under, 0.0 if sky == BakedRooms.OPEN else 1.0, weight)
	_outside_sun = lerpf(_outside_sun, outside_sun(open_now, wanted), weight)
	_outside_share = lerpf(_outside_share, 1.0 if outside_seen else 0.0, weight)
	for key: String in wanted:
		if not current.has(key):
			current[key] = wanted[key]
		elif current[key] is Color:
			current[key] = (current[key] as Color).lerp(wanted[key] as Color, weight)
		else:
			current[key] = lerpf(float(current[key]), float(wanted[key]), weight)
	follow_light_direction(delta)
	_lamp_weight = clampf(1.0 - exp(-LAMP_RESPONSE * delta), 0.0, 1.0)
	if _warm_view != null or _time - _applied_at >= REFRESH or _moved():
		apply()
	else:
		keep_steady()

# --- Applying only what changed --------------------------------------------------------------------------------------
#
# apply() set every light, the fog, the environment and the dome each frame, the same values frame after frame once
# the eases had arrived: measured on an Intel iGPU laptop, about 0.4 ms of the main thread's frame for nothing
# (CHANGELOG, 2026-09-30). Now a frame applies only when something apply() reads has moved since it last ran, by
# more than STEADY of itself (_state(): the eased light, the eye's distance for the fog, the flash, the
# sun's way, the hour's and the weather's eased parts; and the sky and its kind of fog), while the
# warm-up draws, and every REFRESH seconds whatever happens, so that nothing the comparison misses stays wrong for
# long. Between, the dome still drifts its clouds and turns its stars (it sends only the parameters that changed,
# SkyDome.update()), and the room lamps go on easing while any is still on its way, the carried light moved or a
# room with a lamp was built (lamp_built()).
# The open sky and the sky's target are worked out again only when their inputs changed (_skies()).

## How far a number apply() reads may move, as a share of itself, before the frame applies again: a thousandth, a
## quarter of a step of an 8-bit colour; and REFRESH puts the rest right.
const STEADY: float = 0.001
## And by more than this at all: a ten-thousandth of a light's strength, which a value easing towards nothing would
## otherwise go on moving by, as a share of itself, for seconds.
const STEADY_FLOOR: float = 0.0001
## The longest the lights go without apply(), in seconds, whatever the comparison says.
const REFRESH: float = 0.5
## How many times apply() has run: a steady light does not run it every frame (lighting_smoke).
var applied: int = 0
## When apply() last ran (_time), and what it read then (_remember_applied()).
var _applied_at: float = -INF
var _applied_state := PackedFloat64Array()
var _applied_sky: String = ""
var _applied_instance: bool = false
var _applied_looking_out: bool = false
var _applied_over_void: bool = false
var _applied_burst: float = 0.0
## Where the carried light was at the last apply_lamps(): a lamp's share goes with it.
var _lamps_bearer := Vector3(INF, INF, INF)
## And how far under rock, and the day at a cave's mouth, in strength and colour.
var _lamps_under: float = -1.0
var _lamps_daylight: float = -1.0
var _lamps_daylight_color := Color(-1.0, -1.0, -1.0)
## Whether a room lamp was still easing to its share at the last apply_lamps(), and the lamp count and built-lamp
## serial it saw.
var _lamps_moving: bool = true
var _lamps_seen: int = -1
var _lamp_serial_seen: int = -1
## Bumped by lamp_built(): a room lamp (MapRoomView) is born out, and wants its share even from a steady light.
static var lamp_serial: int = 0
## The inputs of the open sky and the sky's target last worked out, and what came of them (_skies()).
var _skies_key: Array = []
var _skies_made: Array = []

## A room lamp was just put in LAMP_GROUP.
static func lamp_built() -> void:
	lamp_serial += 1

## [the open sky now (outdoor()), what the sky aims at (target())], worked out again only when what
## they are made of changed.
func _skies() -> Array:
	var key: Array = [informed(), hours["daylight"], hours["warmth"], hours["moon"], mix["cloud"], mix["rain"],
		mix["snow"], mix["storm"], mix["blizzard"], mix["fog"], mix["darkness"], lantern_need(), sky, gloom, first_person,
		in_instance, looking_out, mouth, over_void]
	if key != _skies_key or _skies_made.is_empty():
		var open_now: Dictionary = outdoor()
		_skies_key = key
		_skies_made = [open_now, target(sky, open_now)]
	return _skies_made

## What apply() reads that eases, as numbers: the eased light, the eye's distance (for the fog alone), the
## flash, the sun outside the rock, the sun's way, the hour's and the weather's parts. The carried light's place,
## the day at a cave's mouth and how far under rock the character is are the room lamps' alone (keep_steady()).
func _state() -> PackedFloat64Array:
	# The eye's distance places the fog by depth and thins the haze past FOG_EYE (apply_fog()): the camera's lag while
	# walking moves it every frame, so the haze takes it to the nearest unit, which no eye tells apart.
	var eye: float = 0.0
	if in_instance or float(current.get("mist", 0.0)) > 0.01 or float(current.get("murk", 0.0)) > 0.002:
		eye = eye_distance
	elif float(current.get("fog", 0.0)) > 0.0005:
		eye = snappedf(maxf(eye_distance, FOG_EYE), 1.0)
	# The sun's way as its shadows are cast (_sun_aim), which moves in steps: the light's own turning between them
	# applies nothing.
	var out := PackedFloat64Array([eye, flash, _outside_sun, _outside_share, _sun_aim.x, _sun_aim.y, _sun_aim.z,
		default_vector.x, default_vector.y, default_vector.z, RenderPath.sun_gain(), hours["daylight"], hours["warmth"],
		hours["moon"], mix["cloud"], mix["rain"], mix["snow"], mix["storm"], mix["blizzard"], mix["fog"], mix["darkness"]])
	for key: String in current:
		var value: Variant = current[key]
		if value is Color:
			var colour: Color = value
			out.append_array([colour.r, colour.g, colour.b, colour.a])
		else:
			out.append(float(value))
	return out

## Whether anything apply() reads moved since it last ran: a number by more than STEADY of itself and STEADY_FLOOR,
## or the sky or its kind of fog.
func _moved() -> bool:
	if sky != _applied_sky or in_instance != _applied_instance or looking_out != _applied_looking_out or over_void != _applied_over_void:
		return true
	var now: PackedFloat64Array = _state()
	if now.size() != _applied_state.size():
		return true
	for index: int in range(now.size()):
		var a: float = now[index]
		var b: float = _applied_state[index]
		if absf(a - b) > STEADY * maxf(absf(a), absf(b)) + STEADY_FLOOR:
			return true
	return false

## Notes what apply() read (the end of apply()).
func _remember_applied() -> void:
	_applied_at = _time
	_applied_state = _state()
	_applied_sky = sky
	_applied_instance = in_instance
	_applied_looking_out = looking_out
	_applied_over_void = over_void

## A frame with nothing to apply: the dome drifts on, and the room lamps ease while any is on its way or new.
func keep_steady() -> void:
	apply_sky(_applied_burst)
	var count: int = get_tree().get_node_count_in_group(RenderLayers.LAMP_GROUP) if is_inside_tree() else 0
	if _lamps_moving or count != _lamps_seen or lamp_serial != _lamp_serial_seen \
			or _bearer.distance_squared_to(_lamps_bearer) > 0.0001 or absf(_under - _lamps_under) > STEADY_FLOOR \
			or absf(_daylight - _lamps_daylight) > STEADY_FLOOR \
			or not _daylight_color.is_equal_approx(_lamps_daylight_color):
		apply_lamps(_lamp_weight)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"light")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	advance(delta)
	warm_step(delta)

# --- The warm-up ---------------------------------------------------------------------------------------------------
#
# The lights and the fog kept steady (apply()) leave the renderer one change to make programs for after the first
# frames: the sun off the rock's layer at a cave's mouth, which drew the rooms under rock without it -- 1.3 s off
# screen on the NVIDIA card with no shader cache, twenty of Bree's rooms -- and a kind of material not in the first
# view. So while a map loads, which leaves the frames free for as long as the loader thread works, a small view off
# the screen draws pieces of the project's shaders and a plain StandardMaterial3D, alone and in a batch (MultiMesh),
# on the rock's layer with the sun off it and on the ordinary one, within reach of an omni and a spot light and out
# of it, casting shadows: the renderer makes their programs then (and keeps them in user://shader_cache), not in the
# first frame after the load or at the first step into a cave. A row of pieces a frame, the most wanted first (the
# rock's, of the shaders rooms are drawn with), and none once the map is loaded: made all at once with no cache at
# all it was one frame of 24 s, against a load of 15. Once per run; never headless, where nothing is drawn.
# All of this was measured on the Compatibility renderer, which is now the OpenGL fallback's and the web's, and runs
# there only (warm_wanted()). On Forward+ it was measured against a run without it (2026-09-30, CHANGELOG, cold
# caches, xvfb on the NVIDIA card): it saved no time to the first view or to settled, and it held the loading frames
# at 1.3-2 s each, 4 frames in the whole load against about 240 of 19 ms without it, so that the progress panel
# stood still ("Shaders compilation got stuck at 3/65 for about 2 minutes", the user); the cave step hitched in
# neither. A run on Compatibility stops it after WARM_CAP_MS, the rest compiling when first seen.

## Where the warm-up's pieces stand: far under everything a window draws, where no camera of the game looks.
const WARM_AT := Vector3(0.0, -3000.0, 0.0)
## The shaders rooms are drawn with, whose pieces are drawn first, by file.
const WARM_FIRST: Array[String] = ["terrain.gdshader", "palette.gdshader", "palette_fade.gdshader",
	"palette_both.gdshader", "palette_canopy.gdshader", "water_surface.gdshader"]
static var _warmed: bool = false
var _warm_view: SubViewport = null
## What the warm-up has still to draw, a piece a frame: [material, row], row 0 near the lights on the rock's layer,
## 1 far from them on it, 2 near on the ordinary layer, 3 far on it.
var _warm_queue: Array[Array] = []
var _warm_box: BoxMesh = null
## When the warm-up began and when its last piece went in (Time.get_ticks_msec()), the shader of that piece, and
## whether its time cap ended it (warm_progress()).
var _warm_started_ms: int = 0
var _warm_piece_ms: int = 0
var _warm_piece: String = ""
var _warm_capped: bool = false

## Whether this run warms the shaders up with this pass (warm_up()): on the Compatibility renderer only (see above),
## where `--warm-up=off` on the command line (after `--`) turns it off and `--warm-up=on` says what is already so.
## Never on Forward+ or Mobile, whatever the command line says: the pass there is ShaderWarmup's (ShaderWarmup.wanted()
## reads the same switch), so this one queues nothing and StartupWatch has nothing to keep from running.
static func warm_wanted() -> bool:
	if not RenderPath.srgb_output():
		return false
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--warm-up=on":
			return true
		if argument == "--warm-up=off":
			return false
	return RenderPath.srgb_output()

## How long the warm-up may go on, from its first piece: after it the rest is left to first sight, so that a driver
## compiling slowly cannot hold the load's frames for minutes.
const WARM_CAP_MS: int = 20000

## What the warm-up draws: a Callable returning the Array[Material] (WarmMaterials.all()), set by the scene that owns the light before
## it enters the tree. Given, not named here, so that the bake's Godot reach does not take in the instance surround's shaders (ARCH.22).
var warm_materials: Callable = Callable()

## Starts the warm-up (see above), once per run and never headless.
func warm_up() -> void:
	if _warmed or DisplayServer.get_name() == "headless" or not is_inside_tree() or not warm_wanted():
		return
	_warmed = true
	var view := SubViewport.new()
	view.name = "WarmUp"
	view.size = Vector2i(128, 128)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var camera := Camera3D.new()
	camera.far = 120.0
	view.add_child(camera)
	camera.look_at_from_position(WARM_AT + Vector3(0.0, 14.0, 24.0), WARM_AT + Vector3(0.0, 0.0, -12.0), Vector3.UP)
	camera.current = true
	# An omni and a spot over the near rows, at the strength the carried light is left at (IDLE_ENERGY): counted.
	var omni := OmniLight3D.new()
	omni.light_energy = IDLE_ENERGY
	omni.omni_range = 14.0
	omni.position = WARM_AT + Vector3(0.0, 3.0, 1.0)
	view.add_child(omni)
	var spot := SpotLight3D.new()
	spot.light_energy = IDLE_ENERGY
	spot.spot_range = 16.0
	spot.spot_angle = 80.0
	spot.position = WARM_AT + Vector3(0.0, 8.0, 1.0)
	spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	view.add_child(spot)
	_warm_box = ShapeLibrary.make_box(Vector3.ONE * 0.5)
	# The rooms' shaders first, the rock's rows first; then the rest.
	var materials: Array[Material] = []
	if warm_materials.is_valid():
		materials.assign(warm_materials.call())
	for wanted: bool in [true, false]:
		for row: int in range(4):
			for material: Material in materials:
				if warm_first(material) == wanted:
					_warm_queue.append([material, row])
	_warm_view = view
	_warm_started_ms = Time.get_ticks_msec()

## How the warm-up stands, for the start-up monitor (StartupMonitor.follow_graphics()), read only: whether its view is
## up, the pieces still queued, whether this run has started it at all and whether it is wanted on this renderer,
## the shader of the piece in hand and since when (ms), and whether its time cap ended it.
## Where a RenderingDevice renderer draws (Forward+, Mobile; never headless), `pipelines` is how many pipelines it
## has compiled by itself since the program started (pipelines_compiled()), -1 elsewhere; and where the warm-up is
## never wanted there (warm_wanted()), the monitor follows those instead: `counted` says so. Where ShaderWarmup runs
## there (Mobile, or `--warm-up=on`), StartupWatch gives the monitor its progress() in place of this.
func warm_progress() -> Dictionary:
	var wanted: bool = warm_wanted()
	var device: bool = not RenderPath.srgb_output() and DisplayServer.get_name() != "headless"
	return {"active": _warm_view != null, "left": _warm_queue.size(), "warmed": _warmed, "wanted": wanted,
		"piece": _warm_piece, "piece_ms": Time.get_ticks_msec() - _warm_piece_ms if _warm_view != null else 0,
		"capped": _warm_capped, "counted": device and not wanted and _warm_view == null,
		"pipelines": pipelines_compiled() if device else -1}

## The engine's monitors of the pipelines a RenderingDevice renderer has compiled, by what asked for them: the 2D
## canvas, a mesh loaded, a surface first drawn, a draw that found none ready, and the specialised ones made in the
## background.
const PIPELINE_MONITORS: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_CANVAS,
	Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

## How many pipelines the renderer has compiled since the program started: the sum of PIPELINE_MONITORS, which only
## grow and have no total. 0 on Compatibility and headless, which compile none.
static func pipelines_compiled() -> int:
	var sum: int = 0
	for monitor: Performance.Monitor in PIPELINE_MONITORS:
		sum += int(Performance.get_monitor(monitor))
	return sum

## Whether a material's shader is one rooms are drawn with (WARM_FIRST), or the plain one.
static func warm_first(material: Material) -> bool:
	return material is StandardMaterial3D or (material is ShaderMaterial and (material as ShaderMaterial).shader != null
		and (material as ShaderMaterial).shader.resource_path.get_file() in WARM_FIRST)

## A frame of the warm-up, while the map loads: the next pieces of the queue, alone and in a batch -- one where the
## last frame was long (its programs were built from nothing), twice as many as the last time where it was short
## (they came from the cache); once it is loaded or the queue is done, the view goes.
func warm_step(delta: float) -> void:
	if _warm_view == null:
		return
	var host: Node = get_parent()
	if not _warm_queue.is_empty() and Time.get_ticks_msec() - _warm_started_ms > WARM_CAP_MS:
		_warm_capped = true
	if _warm_queue.is_empty() or host == null or host.get("loading") != true or _warm_capped:
		_warm_queue.clear()
		_warm_view.queue_free()
		_warm_view = null
		return
	_warm_batch = mini(_warm_batch * 2, 16) if delta < 0.1 else 1
	for piece: int in range(mini(_warm_batch, _warm_queue.size())):
		warm_piece(_warm_queue.pop_front())

## How many pieces the warm-up draws next (warm_step()).
var _warm_batch: int = 1

## Puts one piece of the warm-up in its view: [material, row] as _warm_queue holds them.
func warm_piece(next: Array) -> void:
	var row: int = next[1]
	var rock: bool = row < 2
	var shader: Shader = (next[0] as ShaderMaterial).shader if next[0] is ShaderMaterial else null
	_warm_piece = "standard material" if shader == null else ("shader made in code" if shader.resource_path.is_empty()
		else shader.resource_path.get_file().get_basename())
	_warm_piece_ms = Time.get_ticks_msec()
	var x: float = (_warm_queue.size() % 16 - 8) * 0.6
	var z: float = (0.0 if row % 2 == 0 else -40.0) + (1.0 if rock else 0.0)
	var single := MeshInstance3D.new()
	single.mesh = _warm_box
	single.material_override = next[0]
	single.position = WARM_AT + Vector3(x, 0.0, z)
	if rock:
		single.layers = RenderLayers.ROCK_LAYER
	_warm_view.add_child(single)
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.use_custom_data = true
	batch.mesh = _warm_box
	batch.instance_count = 2
	batch.set_instance_transform(0, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.5)))
	batch.set_instance_transform(1, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, 0.5)))
	var many := MultiMeshInstance3D.new()
	many.multimesh = batch
	many.material_override = next[0]
	many.position = WARM_AT + Vector3(x, 0.0, z)
	if rock:
		many.layers = RenderLayers.ROCK_LAYER
	_warm_view.add_child(many)

## The hour's parts, eased: the clock moves them smoothly already, and this only takes the
## jump out of a clock that has just been set.
func follow_hours(delta: float) -> void:
	var wanted: Dictionary = {"daylight": 1.0, "warmth": 0.0, "moon": 0.0}
	if clock != null and clock.known():
		wanted["daylight"] = clock.daylight()
		wanted["warmth"] = clock.warmth()
		wanted["moon"] = clock.moon_glow()
	var weight: float = clampf(1.0 - exp(-TIME_RESPONSE * delta), 0.0, 1.0)
	for key: String in wanted:
		hours[key] = lerpf(float(hours[key]), float(wanted[key]), weight)

## What MUME's report asks the weather's parts to be. Out of sight of the sky the outdoor
## light keeps the last weather seen, which is what the world beyond the door still has.
func weather_wanted() -> Dictionary:
	var wanted: Dictionary = {"cloud": 0.0, "rain": 0.0, "snow": 0.0, "storm": 0.0, "blizzard": 0.0, "fog": 0.0, "darkness": 0.0}
	if weather != null and weather.known:
		var blizzard: bool = weather.blizzard()
		wanted["cloud"] = weather.cloud_cover()
		wanted["rain"] = 0.0 if blizzard else {"rain": 0.6, "storm": 1.0}.get(weather.sky, 0.0)
		wanted["snow"] = 1.0 if weather.sky == "snow" or blizzard else 0.0
		wanted["storm"] = 1.0 if weather.sky == "storm" or blizzard else 0.0
		wanted["blizzard"] = 1.0 if blizzard else 0.0
		wanted["fog"] = weather.fog_weight()
		wanted["darkness"] = weather.darkness_weight()
	return wanted

## The weather's parts, eased. A change of report waits WEATHER_DELAY and then eases in, at
## the walked pace if the character stepped within WALK_WINDOW of it -- either side, since
## MUME's new weather and MMapper's new room arrive in either order -- or the settling pace
## if not. A new change on the way restarts the wait.
func follow_weather(delta: float) -> void:
	var wanted: Dictionary = weather_wanted()
	var previewing: bool = weather != null and weather.previewing()
	if _weather_goal.is_empty():
		_weather_goal = wanted.duplicate()
		_weather_asked = wanted.duplicate()
	if differs(wanted, _weather_asked):
		_weather_asked = wanted.duplicate()
		_asked_at = _time
	if _asked_at >= 0.0 and (previewing or _time - _asked_at >= WEATHER_DELAY):
		_weather_goal = _weather_asked.duplicate()
		if previewing:
			_weather_rate = PREVIEW_RESPONSE
		elif absf(_asked_at - _stepped_at) <= WALK_WINDOW:
			_weather_rate = WALKED_RESPONSE
		else:
			_weather_rate = SETTLING_RESPONSE
		_asked_at = -1.0
	var weight: float = clampf(1.0 - exp(-_weather_rate * delta), 0.0, 1.0)
	var foggy: float = clampf(1.0 - exp(-_weather_rate * FOG_SHARE * delta), 0.0, 1.0)
	var slow: float = clampf(1.0 - exp(-DARKNESS_RESPONSE * delta), 0.0, 1.0)
	for key: String in _weather_goal:
		var rate: float = weight
		if key == "darkness": rate = slow
		elif key == "fog": rate = foggy
		mix[key] = lerpf(float(mix[key]), float(_weather_goal[key]), rate)

static func differs(a: Dictionary, b: Dictionary) -> bool:
	for key: String in a:
		if absf(float(a[key]) - float(b.get(key, -1.0))) > 0.001:
			return true
	return false

## A flash dies in a fraction of a second. In a storm under the open sky the next one comes
## at random, as MUME prints no line for most of them; MUME's own lightning lines can call
## strike() directly once MMapper reports them.
func follow_flash(delta: float) -> void:
	flash *= exp(-FLASH_DECAY * delta)
	if _second_flash >= 0.0:
		_second_flash -= delta
		if _second_flash < 0.0:
			flash = maxf(flash, 0.55 * flash_scale())
	var stormy: bool = float(mix["storm"]) > 0.5 and sky == BakedRooms.OPEN and (weather == null or weather.exposed)
	if not stormy:
		_next_strike = maxf(_next_strike, STRIKE_INTERVAL.x)
		return
	_next_strike -= delta
	if _next_strike <= 0.0:
		_next_strike = randf_range(STRIKE_INTERVAL.x, STRIKE_INTERVAL.y)
		strike()

## Lightning MUME says was seen somewhere else, from `side`: the dome lights the horizon that
## way, and a little of it reaches the ground. No bolt: the storm is not here.
func distant_strike(side: String, strength: float = 0.8) -> void:
	var shown_strength: float = clampf(strength, 0.0, 1.0) * flash_scale()
	if shown_strength <= 0.0:
		return
	dome.distant_strike(side, shown_strength)
	flash = maxf(flash, 0.2 * shown_strength)

## A lightning flash now, if the last one was long enough ago. Returns whether it was shown.
func strike(strength: float = 1.0) -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _last_strike_msec < STRIKE_GAP_MSEC:
		return false
	_last_strike_msec = now
	var shown_strength: float = clampf(strength, 0.0, 1.0) * flash_scale()
	flash = maxf(flash, shown_strength)
	# Lightning often flickers twice.
	_second_flash = 0.14 if randf() < 0.4 else -1.0
	lightning.emit(shown_strength)
	return true

## The flash of a bolt called down on `point` (the spell call lightning, CombatBlows.call_lightning()): strike()
## itself, so under the same gap between flashes and the same setting, with the bolt on `point` instead of a few
## rooms away. Returns whether it was shown.
func strike_at(point: Vector3, strength: float = 1.0) -> bool:
	if not strike(strength):
		return false
	bolt_called.emit(point, clampf(strength, 0.0, 1.0) * flash_scale())
	return true

## The sky's section of the user settings (Settings, section "sky"): how lightning flashes, how strong the ground mist is.
func settings() -> Dictionary:
	return {"flashes": flashes, "ground_mist": ground_mist}

## Takes the section back, without saying so (settings_changed would save what was just read). Anything but the modes
## known is taken as the default, so a hand-edited file cannot leave the Sky menu with nothing ticked.
func restore_settings(kept: Dictionary) -> void:
	var mode := str(kept.get("flashes", "on"))
	flashes = mode if mode in ["on", "soft", "off"] else "on"
	# Game > Ground mist (TODO Y.11): on unless the file says faint or off.
	var mist := str(kept.get("ground_mist", "on"))
	ground_mist = mist if GROUND_MIST.has(mist) else "on"

func flash_scale() -> float:
	return {"on": 1.0, "soft": 0.45, "off": 0.0}.get(flashes, 1.0)

## How lightning is shown: "on", "soft" or "off". Anything else is refused, so a hand-edited
## settings file cannot turn flashes back on by accident.
func set_flashes(mode: String) -> void:
	if not mode in ["on", "soft", "off"] or mode == flashes:
		return
	flashes = mode
	settings_changed.emit()

## How strong the places' ground mist is drawn, 0 to 1, by `ground_mist`.
func ground_mist_scale() -> float:
	return float(GROUND_MIST.get(ground_mist, 1.0))

## The places' ground mist: "on", "faint" or "off"; anything else is refused, as for the flashes.
func set_ground_mist(mode: String) -> void:
	if not GROUND_MIST.has(mode) or mode == ground_mist:
		return
	ground_mist = mode
	settings_changed.emit()

## Which way the key light comes from: where the sun is by day and the moon by night, eased;
## the old slant while the hour is unknown.
func follow_light_direction(delta: float) -> void:
	var wanted: Vector3 = default_vector
	if clock != null and clock.known():
		if float(hours["daylight"]) > 0.02:
			wanted = SkyModel.sun_vector(clock.sun_arc(), clock.season)
		elif clock.moon_up:
			wanted = SkyModel.moon_light_vector(clock.moon_arc(), clock.season, clock.moon_fullness())
		else:
			wanted = light_vector
	var weight: float = clampf(1.0 - exp(-TIME_RESPONSE * delta), 0.0, 1.0)
	light_vector = SkyModel.turn(light_vector, wanted, weight)
	aim_sun()

# --- The sun's shadows at a low sun (TODO FIX.31) ----------------------------------------------------------------------
#
# The user, live test 2026-10-03 (release build, NVIDIA, Forward+): "at sunrise and dusk the sky light and shadows
# flicker". Not seen here; reasoned from the code. The sun's way (light_vector) turns all day, and every apply() --
# every frame or two at dawn and dusk, when the hour's eases and the sun's height all move -- turned the sun and so the
# shadow map's grid with it: every shadow edge re-sampled on a grid a little turned, frame after frame, with no
# antialiasing to hide it. At a low sun that is at its worst: the sun's height changes fastest at its rising and
# setting (SkyModel.sun_vector()), a shadow's length goes as 1/tan of it (four times a figure's height at
# MIN_ELEVATION), a shadow texel lies stretched over four times the ground, and slopes facing away from the sun lie
# almost along its light, where self-shadowing bands come and go with the smallest turn. So the shadows are cast from
# `_sun_aim`, which follows light_vector in steps of SUN_STEP_DEGREES and stands still between them (a long shadow's
# end moves a few hundredths of a unit at a step, once a second or so), and the bias against self-shadowing grows,
# and the shadow lightens a little, as the sun goes down (shadow_for_height()). A turn faster than a step a frame
# (a relocation, the sun handing over to the moon) is followed every frame, as it always was.

## How far the light may turn before the sun's shadows follow it, in degrees.
const SUN_STEP_DEGREES: float = 0.25
## The sun's height (the sine of it) below which its shadows are those of a low sun, wholly at MIN_ELEVATION and not at
## all from LOW_SUN_HIGH up; and what a low sun's shadow takes: its normal bias times LOW_SUN_BIAS, and its opacity.
const LOW_SUN_HIGH: float = 0.57
const LOW_SUN_BIAS: float = 2.0
const LOW_SUN_OPACITY: float = 0.8
## The way the sun's shadows are cast from (aim_sun()), and the sun's own normal bias as built.
var _sun_aim: Vector3 = Vector3.UP
var _sun_normal_bias: float = 1.0
## How many times the sun's shadows have been turned (aim_sun()): for the tests.
var sun_steps: int = 0

## Lets the sun's shadows follow light_vector, a step at a time (see above).
func aim_sun() -> void:
	if light_vector.is_zero_approx():
		return
	if _sun_aim.angle_to(light_vector) >= deg_to_rad(SUN_STEP_DEGREES):
		_sun_aim = light_vector.normalized()
		sun_steps += 1

## How low the sun's shadows are cast from, 0 (from LOW_SUN_HIGH up) to 1 (at MIN_ELEVATION and below).
func lowness() -> float:
	var lowest: float = sin(deg_to_rad(SkyModel.MIN_ELEVATION))
	return 1.0 - smoothstep(lowest, LOW_SUN_HIGH, _sun_aim.y)

## The sun's shadow for how low it is cast from: more normal bias, so that the slopes it grazes do not shadow
## themselves in bands, and a little lighter, as a low sun's long shadows are.
func shadow_for_height() -> void:
	var low: float = lowness()
	var bias: float = _sun_normal_bias * lerpf(1.0, LOW_SUN_BIAS, low)
	if not is_equal_approx(sun.shadow_normal_bias, bias):
		sun.shadow_normal_bias = bias
	var opacity: float = lerpf(1.0, LOW_SUN_OPACITY, low)
	if not is_equal_approx(sun.shadow_opacity, opacity):
		sun.shadow_opacity = opacity

## Where the carried light hangs: a little above whoever is carrying it.
func carry(point: Vector3) -> void:
	lantern.position = point + Vector3.UP * 2.0
	lantern_spot.position = lantern.position
	_bearer = point

## Sets dark_sight from a profile's race id (races.json). STUB: see DARK_SIGHT_RACES.
func set_dark_sight(race_id: String) -> void:
	dark_sight = float(DARK_SIGHT_RACES.get(race_id, 0.0))

## How much a room lamp at `point` gives of its own strength now: a smooth fall from LAMP_NEAR to LAMP_FAR across
## the floor from the character, at every zoom.
func lamp_share(point: Vector3) -> float:
	var offset := Vector2(point.x - _bearer.x, point.z - _bearer.z)
	return 1.0 - smoothstep(LAMP_NEAR, LAMP_FAR, offset.length())

## How far from its bearer a light that is the carried light's own (meta `carried`: the fill over a way in a dark room)
## keeps its strength, and where it is gone: the bearer's room and the next, inside the lantern's reach. And the
## carried light's strength at which it is whole (the lantern's under rock).
const CARRIED_FILL_REACH: Vector2 = Vector2(12.0, 21.0)
const CARRIED_FILL_FULL: float = 0.6

## Moves every room lamp towards its share, by `weight` of the way (1 for at once). A lamp
## at no strength is hidden, which is what keeps it out of the renderer's light count; it
## only ever gets there by fading, and a room just built starts out and fades up.
##
## The daylight in a cave's mouth (meta `daylight`) is a lamp like the others, but for its strength
## and colour, which are the day's outside (_daylight), and for keeping only MOUTH_LIGHT_OUTSIDE of
## itself while the character is under the open sky.
func apply_lamps(weight: float) -> void:
	_lamps_moving = false
	_lamp_serial_seen = lamp_serial
	_lamps_bearer = _bearer
	_lamps_under = _under
	_lamps_daylight = _daylight
	_lamps_daylight_color = _daylight_color
	if not is_inside_tree():
		_lamps_seen = 0
		return
	var outside: float = lerpf(MOUTH_LIGHT_OUTSIDE, 1.0, _under)
	var lamps: Array[Node] = get_tree().get_nodes_in_group(RenderLayers.LAMP_GROUP)
	_lamps_seen = lamps.size()
	for node: Node in lamps:
		var lamp := node as Light3D
		if lamp == null or not lamp.is_inside_tree():
			continue
		var wanted: float = float(lamp.get_meta("energy", 0.0)) * (1.0 if bool(lamp.get_meta("whole_place", false)) else lamp_share(lamp.global_position))
		if bool(lamp.get_meta("daylight", false)):
			wanted *= _daylight * outside
			lamp.light_color = _daylight_color
		# The fill over a way in a dark room (MapRoomView.build_way_fills()) is the carried light's: near its bearer
		# only, and as strong as the carried light is of its strength under rock, nothing where nothing is carried.
		if bool(lamp.get_meta("carried", false)):
			var off := Vector2(lamp.global_position.x - _bearer.x, lamp.global_position.z - _bearer.z)
			var carried_now: float = lantern.light_energy if lantern.light_energy > 0.01 else 0.0
			wanted = float(lamp.get_meta("energy", 0.0)) * (1.0 - smoothstep(CARRIED_FILL_REACH.x, CARRIED_FILL_REACH.y, off.length())) \
				* clampf(carried_now / CARRIED_FILL_FULL, 0.0, 1.0)
		var energy: float = lerpf(lamp.light_energy, wanted, weight)
		if absf(energy - wanted) < 0.005:
			energy = wanted
		else:
			_lamps_moving = true
		lamp.light_energy = energy
		lamp.visible = energy > 0.01

## How far out the camera is looking, from the rig, and how far the camera is from what it
## looks at. Applied at once rather than eased: a wheel click should be answered by the frame
## it happened in, and only walking somewhere else is a change the eye needs time for.
func frame(camera_size: float, eye: float = -1.0, in_eye: bool = false) -> void:
	first_person = in_eye
	zoom = maxf(camera_size, 0.0)
	eye_distance = eye if eye >= 0.0 else zoom * EYE_PER_ZOOM
	var reach: float = shadow_reach(eye_distance)
	if absf(sun.directional_shadow_max_distance - reach) > 0.5:
		sun.directional_shadow_max_distance = reach
	# The decorative ranges are reaches from the body: they follow the camera's distance to it (PERF.41).
	if is_inside_tree():
		DrawReach.follow(get_tree(), eye_distance)

## How far the sun's shadow should reach with the camera this far from what it looks at.
static func shadow_reach(eye: float) -> float:
	return clampf(eye * SHADOW_PER_EYE, SHADOW_NEAREST, SHADOW_FARTHEST)

## How far round what the camera looks at the distant map stays readable under a roof or rock (MapHorizon,
## WorldTerrain set_darkness()): DARK_REACH at every play zoom, widening as the camera reads the map.
## `drawn` is how far round the body the rooms are built in detail (MapWindow.reach_for(), in world
## units), where given: at a play framing the tiles go out within DARK_REACH_PAST of it, since past
## the last room drawn there is no floor to be a plan of -- only the rock, or a lit flat expanse
## where a tunnel ran on (the user, 2026-10-13, Felak Barazinkheled: FIX.150). The rooms drawn in
## detail stop after EYES_REACH_INSIDE cells through the eyes, so there the tiles go out within
## three. Reading the map keeps the whole plan: nothing is drawn in detail there, and the zoom
## already widens the reach.
static func darkness_reach(framing: float, drawn: float = 0.0) -> float:
	var reading: float = clampf((framing - NEAR_ZOOM) / (FAR_ZOOM - NEAR_ZOOM), 0.0, 1.0)
	var wanted: float = maxf(DARK_REACH, lerpf(DARK_REACH, framing * DARK_REACH_PER_ZOOM, reading))
	if drawn > 0.0 and reading <= 0.0:
		return minf(wanted, drawn * DARK_REACH_PAST)
	return wanted

## One at every play zoom, nothing once the camera is far enough out to be reading the map (NEAR_ZOOM, FAR_ZOOM).
## For what legibility needs alone -- the falling weather, the horizon's relief, darkness_reach() -- never the light.
func closeness() -> float:
	return 1.0 - clampf((zoom - NEAR_ZOOM) / (FAR_ZOOM - NEAR_ZOOM), 0.0, 1.0)

## How much of the distant map the sky swallows, for MapHorizon.
func darkness() -> float:
	return float(shown.get("darkness", 0.0))

## What the distant map is multiplied by: night and cloud, for a batch no light reaches.
func tint() -> Color:
	return shown.get("tint", Color(1.0, 1.0, 1.0))

## The light the rooms' ground is lit by now, for what is drawn unshaded beside it -- the land between
## the rooms and the distant map, whose shaders light a colour as the renderer lights a room's ground
## (world_surface.gdshaderinc, lit_as_rooms()): the ambient light and the sun's, each its colour turned
## linear times its strength, the way to the sun, and whether the sun is drawn in a pass of its own,
## which it is while it casts shadows.
##
## Measured off-screen, a floor of one colour lit by the open sky's noon came out a quarter brighter than
## that colour drawn unshaded: the Compatibility renderer adds the sun's pass to the ambient's after each is
## encoded, not before. The land between the rooms, drawn unshaded in the rooms' own colours and dimmed
## only by `tint`, stood that much darker than every room on it. Forward+ and Mobile light a floor in one
## pass and encode once, so there the sun is never apart ("split" 0), and its strength is the sun's own, gain
## and all (RenderPath.sun_gain(), apply()). The carried light and the room lamps are left out: they light the
## rooms near the character, not the country.
func flat_light() -> Dictionary:
	var ambient: Color = environment.ambient_light_color.srgb_to_linear() * environment.ambient_light_energy
	# The sun is always shown, at no strength where there is none (apply()), and then drawn in no pass of its own.
	var lit: bool = sun.visible and sun.light_energy > 0.0
	var key := Color(0.0, 0.0, 0.0)
	if lit:
		key = sun.light_color.srgb_to_linear() * sun.light_energy
	return {
		"ambient": Vector3(ambient.r, ambient.g, ambient.b),
		"sun": Vector3(key.r, key.g, key.b),
		"way": sun.global_transform.basis.z.normalized(),
		"split": 1.0 if RenderPath.srgb_output() and sun.shadow_enabled and lit else 0.0,
		# Graphics > Land light (FEAT.382 C): the land lit by the renderer, and how much of the relief map's light it keeps
		# (none at the play zooms, all once the camera reads the map: closeness()).
		"natural": land_natural,
		"relief": 1.0 - closeness(),
	}

## How much falling weather should be seen now, 0 to 1: under the open sky, where the body
## can see it, at room framing.
func weather_presence() -> float:
	if weather == null or not weather.known or not weather.exposed:
		return 0.0
	return closeness() * float(current.get("exposure", 0.0))

## Every light here stays shown, at no strength where it is not wanted, and the fog stays on, at no density where
## there is none (apply_fog()). This is for the Compatibility renderer, the OpenGL fallback and the web export's
## (Forward+ builds its pipelines ahead and does not stall on these changes; kept, since it costs nothing there).
## The Compatibility renderer builds a shader program for every material in view
## whenever the kind of light or fog it is drawn in changes: a second directional light shown, the sun hidden, the
## light_cull_mask of the sun emptied, the fog switched on or off or between its modes, the first omni light. Off
## screen on the NVIDIA card with no shader cache, in Bree, each such change was one frame of 270-3,160 ms
## (CHANGELOG, 2026-09-30); a step into a cave -- the sun going, the carried light and the rock's sun coming, the fog
## coming on -- was several of them. Kept steady, those programs are made in the first frames and a step changes
## only strengths; what is left (the fog's two modes, the sun off the rock's layer at a cave's mouth) the warm-up
## makes while the map loads. A sun at no strength casts from no layer (shadow_caster_mask), so that its shadow
## pass draws nothing, as it drew nothing hidden (918 draws against 535 in Bree, the same as hidden).
##
## The sun's strength is the sky's times RenderPath.sun_gain(): 1 on Compatibility, more on Forward+ and Mobile,
## which light a floor in one pass where Compatibility adds the shadowed sun's pass to the ambient's after each is
## encoded, which made a sunlit floor brighter. Only the sun: the rock's sun and the lights outside an instance
## cast no shadow, so Compatibility draws them in the one pass too.
func apply() -> void:
	shown = current.duplicate()
	# A flash reaches as far in as the sky does, at every zoom.
	var burst: float = flash * float(shown.get("exposure", 0.0))
	# At a cave's mouth the world outside keeps the open sky's sun and the rock keeps its own, which
	# fades as the character goes in; where the two are one light, the sun lights every layer.
	var outside: float = _outside_sun
	var rock: float = float(shown["sun"])
	var split: bool = absf(outside - rock) > 0.02
	sun.light_energy = ((outside if split else rock) + FLASH_SUN * burst) * RenderPath.sun_gain()
	sun.light_color = (shown.get("sun_color", SKIES[BakedRooms.OPEN]["sun_color"]) as Color).lerp(SkyModel.FLASH_COLOR, clampf(burst, 0.0, 1.0))
	# While the warm-up draws (warm_up()), as at a cave's mouth: its pieces on the rock's layer are drawn without the sun.
	var apart: bool = split or _warm_view != null
	if sun.light_cull_mask != (RenderLayers.EVERY_LAYER & ~RenderLayers.ROCK_LAYER if apart else RenderLayers.EVERY_LAYER):
		sun.light_cull_mask = RenderLayers.EVERY_LAYER & ~RenderLayers.ROCK_LAYER if apart else RenderLayers.EVERY_LAYER
	# A sun at no strength would still cost a shadow pass over every mesh in the window: it casts from no layer.
	if sun.light_energy <= 0.01:
		sun.light_energy = 0.0
	var casting: int = 0 if sun.light_energy <= 0.0 else RenderLayers.EVERY_CASTER
	if sun.shadow_caster_mask != casting:
		sun.shadow_caster_mask = casting
	# The way the shadows are cast from, which follows the light in steps (aim_sun()).
	var direction: Vector3 = _sun_aim
	var up: Vector3 = Vector3.UP if absf(direction.y) < 0.98 else Vector3.FORWARD
	sun.basis = Basis.looking_at(-direction, up)
	shadow_for_height()
	rock_sun.light_energy = rock if split and rock > 0.01 else 0.0
	rock_sun.light_color = sun.light_color
	rock_sun.basis = sun.basis
	apply_outside(split, outside, rock)
	environment.ambient_light_color = shown["ambient_color"]
	environment.ambient_light_energy = float(shown["ambient"]) * _ambient_scale + FLASH_AMBIENT * burst
	environment.background_color = (shown["background"] as Color).lerp(SkyModel.FLASH_BACKGROUND, 0.5 * burst)
	apply_land_light()
	apply_fog()
	var carried: float = float(shown["lantern"])
	lantern.light_energy = carried if carried > 0.01 else IDLE_ENERGY
	lantern.omni_attenuation = lerpf(LANTERN_FALLOFF_OPEN, LANTERN_FALLOFF_ROCK, clampf(darkness(), 0.0, 1.0))
	apply_lamps(_lamp_weight)
	apply_sky(burst)
	apply_water_sky()
	applied += 1
	_applied_burst = burst
	_remember_applied()

## The sky the water shows at a glancing angle (terrain.gdshader's `water_sky`): mostly the horizon,
## which is what a surface seen from its bank reflects, with a little of the zenith, in linear colour.
## Under rock both are the rock's own dark, so an underground river shows no sky. Only sent when it
## changes, which is while the light moves.
var _water_sky := Color(-1.0, -1.0, -1.0)
var _water_sun: float = -1.0
var _water_light: float = -1.0
func apply_water_sky() -> void:
	var horizon: Color = shown.get("horizon", SkyModel.DAY_HORIZON)
	var zenith: Color = shown.get("zenith", SkyModel.DAY_ZENITH)
	var sky: Color = horizon.lerp(zenith, 0.3).srgb_to_linear()
	# How much of a clear noon's sun shines on the water (water_reach.gdshader's `water_sun`, FEAT.376): the shallow beds'
	# caustics go with the night and under rock. The sun's own strength without the renderer's gain and a flash's share.
	var noon: float = float(SKIES[BakedRooms.OPEN]["sun"])
	var sun_now: float = sun.light_energy / maxf(RenderPath.sun_gain(), 0.001)
	var sun_share: float = snappedf(clampf(sun_now / noon, 0.0, 1.0), 0.01)
	if not is_equal_approx(sun_share, _water_sun):
		_water_sun = sun_share
		RenderingServer.global_shader_parameter_set("water_sun", sun_share)
	# And the light's whole share, the fill with the sun (CaveLight.light_share(), FIX.796): what the water's own bright terms
	# (water_surface.gdshader's caps and the light coming down through it) are multiplied by, so under rock they are no lighter
	# than the dark round them. Sent only when it changes by a hundredth.
	var light_share: float = snappedf(CaveLight.light_share(sun_now, sun.light_color, environment.ambient_light_energy,
		environment.ambient_light_color, SKIES[BakedRooms.OPEN]), 0.01)
	if not is_equal_approx(light_share, _water_light):
		_water_light = light_share
		RenderingServer.global_shader_parameter_set("water_light", light_share)
	if sky.is_equal_approx(_water_sky):
		return
	_water_sky = sky
	RenderingServer.global_shader_parameter_set("water_sky", Vector3(sky.r, sky.g, sky.b))

## The dome, from the same light and the same clock.
func apply_sky(burst: float) -> void:
	var state: Dictionary = {
		"shown": shown, "flash": burst,
		"daylight": hours["daylight"], "warmth": hours["warmth"], "moon_light": hours["moon"],
		"cloud": mix["cloud"], "storm": mix["storm"], "snow": mix["snow"], "darkness": mix["darkness"],
		# Only which clouds are drawn goes with the zoom, never the sky's light: the volume gives way to the flat layer
		# once the map is being read (SkyDome, FEAT.378).
		"reading": 1.0 - closeness(),
	}
	if clock != null and clock.known():
		var fullness: float = clock.moon_fullness()
		state["sun"] = SkyModel.true_sun_vector(clock.sun_arc_full(), clock.season)
		state["moon"] = SkyModel.moon_sky_vector(clock.moon_arc(), clock.season, fullness)
		state["moon_fullness"] = fullness
		state["star_turn"] = clock.hour / 24.0 * TAU
	else:
		# The old afternoon: the sun where its light has always come from, and no moon.
		state["sun"] = default_vector
	dome.update(_last_delta, state)

## In an instance, the ground outside lit as the open sky lights it (OUTSIDE_LAYER): the sun's strength
## and the fill it lacks under the character's own sky. Nothing outside an instance, nothing where the
## character stands under the open sky, whose light is already that, and nothing where the outside is not
## seen (outside_seen, eased as _outside_share): deep under rock the surround's ground, the frame's land and
## water stood sunlit past a hall's end (FIX.796).
func apply_outside(split: bool, outside: float, rock: float) -> void:
	var extra_sun: float = 0.0
	var extra_fill: float = 0.0
	var open_now: Dictionary = {}
	if in_instance:
		open_now = outdoor()
		extra_sun = maxf(float(open_now["sun"]) - (outside if split else rock), 0.0)
		# Less, too: at night the open sky gives less than a house's hearth does, and the ground outside its door
		# was lit as the room was; a light taking away (light_negative) darkens it to the night's.
		extra_fill = (float(open_now["ambient"]) - float(shown["ambient"])) * OUTSIDE_FILL
		extra_sun *= _outside_share
		extra_fill *= _outside_share
	# Shown at no strength where they give nothing (apply()).
	open_sun_light.light_energy = extra_sun if extra_sun > 0.01 else 0.0
	open_fill_light.light_energy = absf(extra_fill) if absf(extra_fill) > 0.01 else 0.0
	if open_sun_light.light_energy > 0.0:
		open_sun_light.light_color = open_now["sun_color"]
		open_sun_light.basis = sun.basis
	if open_fill_light.light_energy > 0.0:
		open_fill_light.light_negative = extra_fill < 0.0
		open_fill_light.light_color = open_now["ambient_color"]

## Two kinds of fog. A roof or rock hangs a haze over everything, thicker with distance from
## the eye; weather fog hangs around the character instead -- clear in their own room and
## closing in over the next few -- which with a camera looking down from above only a band
## of depth starting just beyond the character can do.
##
## The fog is never switched off, only thinned to nothing (switching it on or off made the renderer build a
## program for every material in view, apply()); with none it is the haze's kind, exponential. Its two modes stay,
## the haze exponential and the band by depth: while a map loads the warm-up draws in both (warm_up()).
func apply_fog() -> void:
	var mist: float = float(shown.get("mist", 0.0))
	environment.fog_light_color = shown["fog_color"]
	environment.fog_sky_affect = 1.0
	environment.fog_enabled = true
	# The fog by height is the void's alone (over_void, below).
	environment.fog_height = -1024.0
	environment.fog_height_density = 0.0
	if _warm_view != null:
		# The warm-up's frames draw its pieces in each mode by turns, at no density: nothing else is in view.
		environment.fog_mode = Environment.FOG_MODE_DEPTH if Engine.get_process_frames() % 2 == 0 else Environment.FOG_MODE_EXPONENTIAL
		environment.fog_density = 0.0
		return
	if mist > 0.01:
		var dense: float = clampf((mist - 0.55) / 0.45, 0.0, 1.0)
		environment.fog_mode = Environment.FOG_MODE_DEPTH
		environment.fog_depth_begin = eye_distance + Grid.SIZE * lerpf(1.0, 0.45, dense)
		environment.fog_depth_end = environment.fog_depth_begin + Grid.SIZE * lerpf(4.0, 1.5, dense)
		environment.fog_depth_curve = 1.0
		environment.fog_density = clampf(mist * lerpf(0.75, 0.97, dense), 0.0, 1.0)
		return
	var density: float = float(shown["fog"])
	if in_instance:
		# In an instance the fog is by depth past what the camera looks at (TODO 1.16): the rooms and the
		# surround near them clear -- a haze from the camera on stood over them all, and the rock read as a
		# brownish haze -- and the far rock or ground going wholly into the fog's colour, which is the
		# backdrop's under rock and the sky's horizon outside, so that nothing past a doorway or at the end
		# of a hall stands as a band against it. The dome shows through it outside. It begins past what the camera
		# looks at, so it stands where it stood at every zoom.
		environment.fog_mode = Environment.FOG_MODE_DEPTH
		var deep: bool = over_void and sky == BakedRooms.UNDERGROUND and not looking_out
		environment.fog_depth_begin = eye_distance + Grid.SIZE * (LOOKOUT_FOG_BEGIN if looking_out else (VOID_FOG_BEGIN if deep else INSTANCE_FOG_BEGIN))
		environment.fog_depth_end = environment.fog_depth_begin + Grid.SIZE * (LOOKOUT_FOG_DEPTH if looking_out else (VOID_FOG_DEPTH if deep else INSTANCE_FOG_DEPTH))
		environment.fog_depth_curve = 1.4
		environment.fog_density = clampf(density / INSTANCE_HAZE, 0.0, 1.0) if density > 0.0005 else 0.0
		environment.fog_height = void_floor - VOID_FOG_UNDER if deep else -1024.0
		environment.fog_height_density = VOID_FOG_HEIGHT if deep else 0.0
		environment.fog_sky_affect = 1.0 if sky == BakedRooms.UNDERGROUND and not looking_out else 0.0
		return
	var murk: Vector3 = Vector3.ZERO if sky != BakedRooms.OPEN else DarkWood.murk(float(shown.get("murk", 0.0)), first_person, eye_distance)
	if murk.z > 0.002:
		# A dark wood's murk begins past the body (FIX.300): the character and their room stand clear of it.
		environment.fog_mode = Environment.FOG_MODE_DEPTH
		environment.fog_depth_begin = murk.x
		environment.fog_depth_end = murk.y
		environment.fog_depth_curve = 1.0
		environment.fog_density = murk.z
		return
	# The haze of a roof or rock thickens from the camera on: thinned as the camera pulls back past FOG_EYE,
	# it is as thick at what the camera looks at as at the play zoom, and the view does not grey as the zoom goes out.
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_density = density * FOG_EYE / maxf(eye_distance, FOG_EYE) if density > 0.0005 else 0.0
