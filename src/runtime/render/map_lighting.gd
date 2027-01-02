class_name MapLighting
extends Node3D

signal lightning(strength: float)
signal thundered(far: bool)
signal bolt_called(point: Vector3, strength: float)
signal settings_changed
signal said(text: String)

const SKIES: Dictionary = {
	BakedRooms.OPEN: {
		"sun": 0.74, "sun_color": Color(0.99, 0.95, 0.85),
		"ambient": 0.62, "ambient_color": Color(0.60, 0.64, 0.70),
		"background": Color(0.19, 0.23, 0.25), "fog": 0.0, "fog_color": Color(0.22, 0.26, 0.28),
		"lantern": 0.0, "rock": 0.0, "darkness": 0.0, "mist": 0.0, "murk": 0.0, "tint": Color(1.0, 1.0, 1.0), "exposure": 1.0,
		"zenith": SkyModel.DAY_ZENITH, "horizon": SkyModel.DAY_HORIZON,
	},
	BakedRooms.ROOFED: {
		"sun": 0.18, "sun_color": Color(0.99, 0.95, 0.85),
		"ambient": 0.38, "ambient_color": Color(0.54, 0.51, 0.46),
		"background": CaveLight.BACKDROP, "fog": 0.005, "fog_color": CaveLight.BACKDROP,
		"lantern": 1.6, "rock": 0.0, "darkness": 0.55, "mist": 0.0, "murk": 0.0, "tint": Color(1.0, 1.0, 1.0), "exposure": 0.25,
		"zenith": CaveLight.BACKDROP, "horizon": CaveLight.BACKDROP,
	},
	BakedRooms.UNDERGROUND: {
		"sun": 0.0, "sun_color": Color(0.99, 0.95, 0.85),
		"ambient": CaveLight.FILL, "ambient_color": CaveLight.FILL_COLOR,
		"background": CaveLight.BACKDROP, "fog": 0.006, "fog_color": CaveLight.BACKDROP,
		"lantern": CaveLight.LANTERN, "rock": 1.0, "darkness": 1.0, "mist": 0.0, "murk": 0.0, "tint": Color(1.0, 1.0, 1.0), "exposure": 0.0,
		"zenith": CaveLight.BACKDROP, "horizon": CaveLight.BACKDROP,
	},
}

const MOUTH_SHARE: float = 0.35
const WINDOW_SHARE: float = 0.6
const NEAR_MOUTH_SHARE: float = 0.12
const MOUTH_SUN_FILL: float = 0.6

const MOUTH_LIGHT_ENERGY: float = 8.0
const MOUTH_LIGHT_OUTSIDE: float = 0.3

const RESPONSE: float = 3.4

const WEATHER_DELAY: float = 0.6
const WALKED_RESPONSE: float = 0.35
const SETTLING_RESPONSE: float = 0.1
const PREVIEW_RESPONSE: float = 1.2
const WALK_WINDOW: float = 1.5
const FOG_SHARE: float = 1.3
const DARKNESS_RESPONSE: float = 0.3
const TIME_RESPONSE: float = 0.8
const NEAR_ZOOM: float = 110.0
const FAR_ZOOM: float = 220.0
const DARK_REACH: float = 120.0
const DARK_REACH_PER_ZOOM: float = 5.0
const DARK_REACH_PAST: float = 1.5
const FOG_EYE: float = 21.0 * 1.37

const LANTERN_RANGE: float = 26.0
const LANTERN_FALLOFF_OPEN: float = 1.4
const LANTERN_FALLOFF_DARK: float = 0.55
const LANTERN_FALLOFF_ROCK: float = CaveLight.LANTERN_FALLOFF

const LAMP_NEAR: float = 24.0
const LAMP_FAR: float = 40.0
const LAMP_RESPONSE: float = 8.0

const DARK_SIGHT_RACES: Dictionary = {"orc": 1.0, "troll": 1.0}
const DARK_SIGHT_AMBIENT: float = 0.0

const FLASH_DECAY: float = 8.0
const FLASH_AMBIENT: float = 0.8
const FLASH_SUN: float = 0.5
const STRIKE_GAP_MSEC: int = 4000
const STRIKE_INTERVAL: Vector2 = Vector2(6.0, 25.0)
const EYE_PER_ZOOM: float = 1.37
const SHADOW_PER_EYE: float = 1.8
const SHADOW_NEAREST: float = 60.0
const SHADOW_FARTHEST: float = 180.0

var environment := Environment.new()
var feature_warm := FeatureWarm.new()
var house_detail_hand: Callable
var _shown_words: Dictionary = {}
var _told_later: Dictionary[String, bool] = {}
var sun := DirectionalLight3D.new()
var rock_sun := DirectionalLight3D.new()
var open_sun_light := DirectionalLight3D.new()
var open_fill_light := DirectionalLight3D.new()
var lantern := OmniLight3D.new()
var lantern_spot := SpotLight3D.new()
const IDLE_ENERGY: float = 0.0001
var sky: String = BakedRooms.OPEN
var mouth: float = 0.0
var in_instance: bool = false
const INSTANCE_HAZE: float = 0.0025
var looking_out: bool = false
var over_country: bool = false
var outside_seen: bool = true
enum Daylight { NONE, WINDOW, FULL }
var window_seen: Callable
var day_lit: bool = false
var door_open: Callable = Callable()
var closed_behind: Callable = Callable()
var way_out: bool = false
const AROUND_CELLS: float = 3.0
const BEYOND_GROUND: float = 0.7
var covered: Array[AABB] = []
var level_out: bool = false
var _ways_out: Array[Dictionary] = []
var _ways_beyond: Array[Dictionary] = []
var room: String = ""
var _outside_share: float = 1.0
var _outside_seen_shut: bool = true
const LOOKOUT_FOG_BEGIN: float = 30.0
const LOOKOUT_FOG_DEPTH: float = 170.0
const INSTANCE_FOG_BEGIN: float = 2.5
const INSTANCE_FOG_DEPTH: float = 12.0
var over_void: bool = false
const VOID_FOG_BEGIN: float = 2.5
const VOID_FOG_DEPTH: float = 12.0
var void_floor: float = 0.0
const VOID_FOG_UNDER: float = 12.0
const VOID_FOG_HEIGHT: float = 0.012
const OUTSIDE_FILL: float = 0.8
const SKY_KEYS: Array[String] = ["background", "zenith", "horizon", "fog_color", "exposure", "mist"]
var current: Dictionary = {}:
	set(value):
		current = value
		_light_inputs += 1
		_current_settled = false
var shown: Dictionary = {}
var sky_view: Dictionary = {}
var _sky_current: Dictionary = {}
var _sky_goal: Dictionary = {}
var _sky_beyond: bool = false
var zoom: float = 20.0
var eye_distance: float = 30.0

var clock: WorldClock = null
var weather: WeatherState = null
var hours: Dictionary = {"daylight": 1.0, "twilight": 0.0, "warmth": 0.0, "moon": 0.0}:
	set(value):
		hours = value
		_sky_inputs += 1
var mix: Dictionary = {"cloud": 0.0, "rain": 0.0, "snow": 0.0, "storm": 0.0, "blizzard": 0.0, "fog": 0.0, "darkness": 0.0}:
	set(value):
		mix = value
		_sky_inputs += 1
		_mix_settled = false
var _sky_inputs: int = 0
var _light_inputs: int = 0
var _mix_settled: bool = false
var _current_settled: bool = false
var _sky_settled: bool = false
var _sky_goal_beyond: bool = false
const RAIN_OF: Dictionary[String, float] = {"rain": 0.6, "storm": 1.0}

func set_hour(part: String, value: float) -> void:
	hours[part] = value
	_sky_inputs += 1

func set_weather(part: String, value: float) -> void:
	mix[part] = value
	_sky_inputs += 1
	_mix_settled = false

func set_shown(part: String, value: Variant) -> void:
	current[part] = value
	_light_inputs += 1
	_current_settled = false

var _weather_asked: Dictionary = {}
var _weather_goal: Dictionary = {}
var _weather_rate: float = WALKED_RESPONSE
var _asked_at: float = -1.0
var _stepped_at: float = -100.0
var _standing: Array = []
var _time: float = 0.0
var _last_delta: float = 0.0
var dome := SkyDome.new()
var flash: float = 0.0
var flashes: String = "on"
var ground_mist: String = "on"
const GROUND_MIST: Dictionary = {"on": 1.0, "faint": 0.5, "off": 0.0}
var _second_flash: float = -1.0
var _next_strike: float = 8.0
var _last_strike_msec: int = -STRIKE_GAP_MSEC
var default_vector: Vector3 = Vector3.UP
var light_vector: Vector3 = Vector3.UP
var dark_sight: float = 0.0
var _bearer: Vector3 = Vector3.ZERO
var _lamp_weight: float = 1.0
var _daylight: float = 1.0
var _mume_daylight: float = 1.0
var _daylight_color := Color(0.95, 0.93, 0.86)
var _under: float = 0.0
var _outside_sun: float = 0.74
var _outside_open: float = 1.0

func _init() -> void:
	HeldNodes.own(self)
	_skies_probe.resize(12)
	_state_probe.resize(19)

func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_fit_glow)

func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_fit_glow)

func _fit_glow() -> void:
	GraphicsSettings.fit_glow(environment, drawn_size(get_viewport()))

static func drawn_size(viewport: Viewport) -> Vector2i:
	var window := viewport as Window
	var pixels: Vector2 = Vector2(window.size) if window != null else viewport.get_texture().get_size()
	return Vector2i(pixels * viewport.scaling_3d_scale)

func _ready() -> void:
	RenderingServer.global_shader_parameter_set("linear_output", 0.0 if RenderPath.srgb_output() else 1.0)
	set_house_detail(GraphicsSettings.live_house_detail())
	var world := WorldEnvironment.new()
	world.name = "WorldEnvironment"
	dome.attach(environment)
	world.environment = environment
	feature_warm.name = "FeatureWarm"
	feature_warm.through.connect(func(_groups: PackedStringArray) -> void: refresh_lighting())
	add_child(feature_warm)
	_shown_words = FeatureGroups.live_words(false)
	_apply_lighting(GraphicsSettings.live_lighting())
	add_child(world)
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-58, -28, 0)
	sun.light_color = Color(0.99, 0.95, 0.85)
	sun.shadow_enabled = GraphicsSettings.live_shadows()
	sun.directional_shadow_max_distance = SHADOW_FARTHEST
	lay_cascades(sun, GraphicsSettings.live_cascades())
	add_child(sun)
	rock_sun.name = "RockSun"
	rock_sun.light_cull_mask = RenderLayers.ROCK_LAYER
	rock_sun.shadow_enabled = false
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
	lantern.light_color = _effective_lantern_color()
	lantern.omni_range = LANTERN_RANGE
	lantern.omni_attenuation = 1.4
	lantern.shadow_enabled = false
	lantern.light_energy = IDLE_ENERGY
	add_child(lantern)
	lantern_spot.name = "LanternSpot"
	lantern_spot.light_energy = IDLE_ENERGY
	lantern_spot.shadow_enabled = false
	lantern_spot.spot_range = LANTERN_RANGE
	lantern_spot.spot_angle = 70.0
	lantern_spot.rotation_degrees = Vector3(-90, 0, 0)
	lantern_spot.visible = RenderPath.method() == "gl_compatibility"
	add_child(lantern_spot)
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_density = 0.0
	snap(sky)
	warm_up.call_deferred()

const _WAYS: Array[String] = ["north", "east", "south", "west", "up", "down"]

var shadows_compile_in_frame: bool = RenderPath.method() == "gl_compatibility"
var _sun_shadows_wanted: bool = false
var sun_shadows_drawn: Dictionary[bool, bool] = {}

func set_sun_shadows(on: bool) -> void:
	_sun_shadows_wanted = on
	sun_shadows_drawn[sun.shadow_enabled] = true
	if shadows_compile_in_frame and is_inside_tree() and not sun_shadows_drawn.has(on):
		await get_tree().process_frame
		said.emit("Compiling shaders for the sun's shadows; the picture stands still until they are ready.")
		await get_tree().process_frame
		await get_tree().process_frame
	sun.shadow_enabled = _sun_shadows_wanted
	if KitLoad.playing():
		KitLoad.shadow_meshes().set_enabled(_sun_shadows_wanted)

func set_sun_cascades(count: int) -> void:
	lay_cascades(sun, count)

static func lay_cascades(light: DirectionalLight3D, count: int) -> void:
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS \
		if GraphicsSettings.cascades_count(count) == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS

func set_house_detail(word: String) -> void:
	var level: int = GraphicsSettings.HOUSE_DETAIL_LEVELS[word]
	RenderingServer.global_shader_parameter_set(&"house_detail", level)
	if house_detail_hand.is_valid():
		house_detail_hand.call(&"house_detail", level)

func refresh_lighting() -> void:
	var waiting: PackedStringArray = hold_choices()
	var lighting: Dictionary = GraphicsSettings.live_lighting()
	var missing: PackedStringArray = feature_warm.unseen(FeatureGroups.groups_of(lighting))
	if (missing.is_empty() and waiting.is_empty()) or not is_inside_tree():
		_apply_lighting(lighting)
		return
	_apply_lighting(FeatureGroups.without(lighting, missing))
	var later: PackedStringArray = []
	for group: String in missing:
		if not group in FeatureGroups.live(missing) and not _told_later.has(group):
			later.append(group)
			_told_later[group] = true
	if not later.is_empty():
		var named: String = FeatureGroups.words(later)
		said.emit("%s%s takes effect after a restart: its shaders compile while the game loads." % [named.left(1).to_upper(), named.substr(1)])
	missing = FeatureGroups.live(missing)
	missing.append_array(waiting)
	if missing.is_empty():
		return
	if not feature_warm.running():
		feature_warm.begin(missing, environment)
		said.emit("Compiling shaders for %s; it switches on when they are ready." % FeatureGroups.words(missing))

func hold_choices() -> PackedStringArray:
	var wanted: Dictionary = FeatureGroups.live_words(false)
	var method: String = RenderPath.method()
	var waiting: PackedStringArray = []
	for key: String in wanted:
		var feature: String = FeatureGroups.feature_of(key, str(wanted[key]), method)
		var shown: String = FeatureGroups.feature_of(key, str(_shown_words.get(key, wanted[key])), method)
		if feature != shown and is_inside_tree() and not feature_warm.unseen(PackedStringArray([feature])).is_empty():
			GraphicsSettings.hold(key, str(_shown_words[key]))
			waiting.append(feature)
		else:
			GraphicsSettings.release_hold(key)
			_shown_words[key] = str(wanted[key])
	return waiting

func feature_notes() -> Dictionary:
	var said: Dictionary = {}
	var compiling: PackedStringArray = []
	if feature_warm.running():
		for group: String in feature_warm.groups():
			compiling.append_array(FeatureGroups.rows_of(group))
	for key: String in FeatureGroups.CHOICES:
		if GraphicsSettings.is_held(key):
			compiling.append(FeatureGroups.CHOICE_ROWS[key])
	for row: String in compiling:
		said[row] = "Compiling shaders · %d s; switches on when ready" % (feature_warm.elapsed_ms() / 1000)
	var lighting: Dictionary = GraphicsSettings.live_lighting()
	for group: String in feature_warm.unseen(FeatureGroups.groups_of(lighting)):
		if group in FeatureGroups.AT_START_ONLY:
			for row: String in FeatureGroups.rows_of(group):
				said[row] = "Switches on after a restart: its shaders compile while the game loads"
	return said

func _apply_lighting(lighting: Dictionary) -> void:
	feature_warm.see(FeatureGroups.groups_of(lighting))
	feature_warm.see(FeatureGroups.live_chosen())
	_ambient_scale = GraphicsSettings.apply_lighting(environment, lighting)
	atmosphere_enhanced = lighting["atmosphere"] == "enhanced"
	_lantern_warmth = lighting["lantern_warmth"]
	land_natural = lighting["land_light"] == "natural"
	sun.shadow_blur = 1.0
	sun.light_angular_distance = 0.0
	lantern.light_color = _effective_lantern_color()
	_applied_at = -INF
	_flat_stale = true

func _effective_lantern_color() -> Color:
	if _carried_color.r < 0.0:
		return ENHANCED_LANTERN_COLOR if atmosphere_enhanced else CLASSIC_LANTERN_COLOR
	if not _carried_lantern or _lantern_warmth == 1.0:
		return _carried_color
	var linear := _carried_color.srgb_to_linear()
	var grey: float = linear.get_luminance()
	return linear.lerp(Color(grey, grey, grey), 1.0 - _lantern_warmth).linear_to_srgb()

func set_carried_light_color(color: Color, is_lantern: bool) -> void:
	_carried_color = color
	_carried_lantern = is_lantern
	lantern.light_color = _effective_lantern_color()

var _lantern_warmth: float = GraphicsSettings.LIGHTING_DEFAULTS["lantern_warmth"]
var _carried_lantern: bool = false
var _carried_color := Color(-1.0, -1.0, -1.0)
var _night_glow: float = -1.0

static func night_glow_of(daylight: float) -> float:
	return 1.0 - smoothstep(0.15, 0.72, daylight)

func apply_land_light() -> void:
	var source: int = Environment.AMBIENT_SOURCE_BG if land_natural else Environment.AMBIENT_SOURCE_COLOR
	if environment.ambient_light_source != source:
		environment.ambient_light_source = source
	if land_natural:
		var share: float = lerpf(ENHANCED_SKY_SHARE_NIGHT, ENHANCED_SKY_SHARE_DAY, _daylight) if atmosphere_enhanced else NATURAL_SKY_SHARE
		environment.ambient_light_sky_contribution = share * (1.0 - clampf(_under, 0.0, 1.0))
	else:
		environment.ambient_light_sky_contribution = 0.0
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG if land_natural else Environment.REFLECTION_SOURCE_DISABLED

var _ambient_scale: float = 1.0
var land_natural: bool = false
var atmosphere_enhanced: bool = false
const NATURAL_SKY_SHARE: float = 0.25
const ENHANCED_SKY_SHARE_DAY: float = 0.45
const ENHANCED_SKY_SHARE_NIGHT: float = 0.22
const CLASSIC_LANTERN_COLOR := Color(1.0, 0.83, 0.60)
const ENHANCED_LANTERN_COLOR := Color(1.0, 0.74, 0.42)
const ENHANCED_SUN_CLEAR: float = 1.60
const ENHANCED_AMBIENT_DAY: float = 0.80
const ENHANCED_AMBIENT_CLEAR: float = 0.90
const CLEAR_DAY_FROM: float = 0.65
const ENHANCED_AMBIENT_DUSK: float = 1.00
const ENHANCED_LANTERN_BOOST: float = 1.55
const ENHANCED_HAZE_AERIAL: float = 0.72
const ENHANCED_INSTANCE_HAZE_BEGIN: float = 24.0
const ENHANCED_INSTANCE_HAZE_END: float = 210.0
const ENHANCED_WORLD_HAZE_BEGIN: float = 32.0
const ENHANCED_WORLD_HAZE_END: float = 280.0

func bind(world_clock: WorldClock, weather_state: WeatherState) -> void:
	clock = world_clock
	weather = weather_state
	if weather != null and not weather.weather_event.is_connected(on_weather_event):
		weather.weather_event.connect(on_weather_event)

func on_weather_event(event: Dictionary) -> void:
	if str(event.get("kind", "")) != "lightning" or str(event.get("level", "")) == "none":
		return
	var side: String = str(event.get("direction", ""))
	if side.is_empty():
		sky_strike()
	else:
		distant_strike(side)
		thundered.emit(true)

func enter(catalogue: MapCatalogue, overlay: MapOverlay, id: String, jump: bool = false) -> void:
	stepped()
	_stand(catalogue, overlay, id, jump)

func _stand(catalogue: MapCatalogue, overlay: MapOverlay, id: String, jump: bool) -> void:
	_standing = [catalogue, overlay, id]
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if policy != null and not policy.secrets_changed.is_connected(_on_secrets):
		policy.secrets_changed.connect(_on_secrets)
	var wanted: String = BuildingIndex.sky_over(catalogue, id)
	var was_inside: bool = in_instance
	in_instance = catalogue.layout != null and catalogue.room_table.has(id) and catalogue.layout.frame_of(id) != MapLayout.WORLD
	if was_inside and not in_instance:
		keep_outside_light()
	mouth = mouth_share(catalogue, id) if wanted == BakedRooms.UNDERGROUND else 0.0
	looking_out = in_instance and overlay != null and overlay.resolve(catalogue, id).get("looks_out", null) is Dictionary
	over_country = in_instance and not MallornFrames.row_of(catalogue.layout.frame_of(id)).is_empty()
	var daylight: Daylight = own_daylight(wanted, catalogue, overlay, id, window_seen)
	day_lit = daylight != Daylight.NONE
	room = id
	over_void = in_instance and ChimneyLevels.drop_shown(catalogue, id)
	void_floor = catalogue.layout.ground.stand_height(id) if over_void else 0.0
	_ways_out.clear()
	if wanted == BakedRooms.UNDERGROUND:
		_ways_out.append_array(ways_outdoors(catalogue, id, closed_behind))
	_ways_beyond.clear()
	if mouth > 0.0:
		_ways_beyond.append_array(ways_beyond(catalogue, id, closed_behind))
	covered.clear()
	if not _ways_out.is_empty():
		covered.append_array(rooms_around(catalogue, id))
	way_out = way_out_open()
	level_out = not open_sides_of(_ways_out).is_empty()
	_sky_beyond = sky_beyond()
	_outside_seen_shut = sees_outside(wanted, mouth, looking_out, catalogue, id) or daylight == Daylight.FULL
	outside_seen = level_out or _outside_seen_shut
	gloom = gloom_of(catalogue, overlay, id) if wanted == BakedRooms.OPEN else 0.0
	outside_gloom = gloom if wanted == BakedRooms.OPEN else gloom_beyond(wanted, catalogue, overlay, id)
	if jump:
		snap(wanted)
		return
	sky = wanted

func _on_secrets(_id: String, _direction: String) -> void:
	_stand(_standing[0], _standing[1], str(_standing[2]), false)

func light_outside() -> Dictionary:
	return DarkWood.under_trees(outdoor(), outside_gloom, first_person)

func keep_outside_light() -> void:
	_outside_sun = lerpf(_outside_sun, float(light_outside()["sun"]), _outside_share)
	_outside_open = lerpf(_outside_open, 1.0, _outside_share)

static func ways_on(catalogue: MapCatalogue, id: String) -> Array[String]:
	var out: Array[String] = []
	for direction: String in _WAYS:
		for other: String in catalogue.known_targets(id, direction):
			if other != id and catalogue.room_table.has(other):
				out.append(other)
	return out

static func mouth_share(catalogue: MapCatalogue, id: String) -> float:
	var own: int = open_mouths(catalogue, id)
	if own > 0:
		return minf(MOUTH_SHARE + (own - 1) * 0.1, 0.6)
	for other: String in ways_on(catalogue, id):
		if open_mouths(catalogue, other) > 0:
			return NEAR_MOUTH_SHARE
	return 0.0

static func rooms_around(catalogue: MapCatalogue, id: String) -> Array[AABB]:
	var found: Array[AABB] = []
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var index: Dictionary = layout.index_of(frame)
	var here: Vector3 = RectIndex.room_transform(layout, id, frame).origin
	var seen: Dictionary[String, bool] = {id: true}
	for storey: int in range(layout.storey_of(id) - 1, layout.storey_of(id) + 2):
		for cell: Vector3i in RectIndex.rect_cells(layout.rect_of(id).grow(AROUND_CELLS), storey):
			for other: String in index.get(cell, []):
				if seen.has(other) or not catalogue.drawn(other) or BakedRooms.look_sky(catalogue, other) == BakedRooms.OPEN:
					continue
				seen[other] = true
				var place: Transform3D = RectIndex.room_transform(layout, other, frame)
				place.origin -= here
				found.append(place * AABB(Vector3(-0.5, 0.0, -0.5) * Grid.SIZE, Vector3(1.0, 0.0, 1.0) * Grid.SIZE))
	return found

static func ways_outdoors(catalogue: MapCatalogue, id: String, behind: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if catalogue == null or not catalogue.room_table.has(id) or OutdoorWays.sky_would_show_behind(catalogue, id, behind):
		return found
	for direction: String in _WAYS:
		if not OutdoorWays.leads_outdoors(catalogue, id, direction):
			continue
		found.append({"direction": direction, "door": doored(catalogue, id, direction), "beside": OutdoorWays.shows_land_beside(catalogue, id, direction)})
	return found

static func ways_beyond(catalogue: MapCatalogue, id: String, behind: Callable) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if catalogue == null or not catalogue.room_table.has(id) or OutdoorWays.sky_would_show_behind(catalogue, id, behind):
		return found
	for through: String in Grid.SIDES:
		if WayRecords.side_concealed(catalogue, id, through):
			continue
		for far: String in catalogue.known_targets(id, through):
			if far == id or not catalogue.room_table.has(far) or not OutdoorWays.stands_beside(catalogue, id, through, far):
				continue
			for way: Dictionary in ways_outdoors(catalogue, far, behind):
				if str(way["direction"]) in Grid.SIDES:
					way.merge({"from": far, "through": through, "through_door": doored(catalogue, id, through)})
					found.append(way)
	return found

static func doored(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var back: String = BakedRooms.opposite(direction)
	var door: bool = ExitRule.map_door(TypedRead.dict(catalogue.exits_of(id), direction))
	for far: String in catalogue.known_targets(id, direction):
		door = door or (id in catalogue.known_targets(far, back) and ExitRule.map_door(TypedRead.dict(catalogue.exits_of(far), back)))
	return door

func way_out_open() -> bool:
	return _ways_out.any(way_shows)

func sky_beyond() -> bool:
	return first_person and not looking_out and not way_out and _ways_beyond.any(way_shows)

func sky_goal(open_now: Dictionary, wanted: Dictionary) -> Dictionary:
	for key: String in SKY_KEYS:
		_sky_goal[key] = wanted[key]
	if _sky_beyond:
		for key: String in ["zenith", "horizon", "exposure", "mist"]:
			_sky_goal[key] = open_now[key]
		_sky_goal["background"] = (open_now["background"] as Color).lerp(open_now["horizon"], BEYOND_GROUND)
		_sky_goal["fog_color"] = open_now["horizon"]
	return _sky_goal

func open_sides() -> PackedInt32Array:
	return open_sides_of(_ways_out) if sky == BakedRooms.UNDERGROUND else PackedInt32Array()

func open_sides_of(ways: Array[Dictionary]) -> PackedInt32Array:
	var sides := PackedInt32Array()
	for way: Dictionary in ways:
		var side: int = Grid.SIDES.find(str(way["direction"]))
		if side >= 0 and way_shows(way):
			sides.append(side)
	return sides

func way_shows(way: Dictionary) -> bool:
	return door_shows(str(way.get("from", room)), str(way["direction"]), bool(way["door"])) \
			and door_shows(room, str(way.get("through", "")), bool(way.get("through_door", false)))

func door_shows(id: String, direction: String, door: bool) -> bool:
	return not door or (door_open.is_valid() and bool(door_open.call(id, direction)))

func follow_ways_out() -> void:
	if _ways_out.is_empty() and _ways_beyond.is_empty():
		return
	way_out = way_out_open()
	level_out = not open_sides_of(_ways_out).is_empty()
	_sky_beyond = sky_beyond()
	outside_seen = level_out or _outside_seen_shut

static func sees_outside(wanted: String, share: float, looks_out: bool, catalogue: MapCatalogue, id: String) -> bool:
	if wanted == BakedRooms.OPEN or share > 0.0 or looks_out:
		return true
	if wanted != BakedRooms.ROOFED or catalogue == null or not catalogue.room_table.has(id):
		return false
	for other: String in ways_on(catalogue, id):
		if BakedRooms.look_sky(catalogue, other) == BakedRooms.OPEN:
			return true
	return false

static func own_daylight(wanted: String, catalogue: MapCatalogue, overlay: MapOverlay, id: String, windows: Callable) -> Daylight:
	if wanted != BakedRooms.ROOFED or catalogue == null or overlay == null or not catalogue.room_table.has(id):
		return Daylight.NONE
	if catalogue.field(id, "light", "") == "DARK":
		return Daylight.NONE
	var told: Variant = overlay.resolve(catalogue, id).get("daylight", null)
	if told is bool:
		return Daylight.FULL if told else Daylight.NONE
	var roof: String = BakedRooms.roof_state(catalogue, id)
	if BuildingIndex.roofless(catalogue, id) or not roof.is_empty() and roof != BakedRooms.WHOLE:
		return Daylight.FULL
	return Daylight.WINDOW if windows.is_valid() and bool(windows.call(catalogue, overlay, id)) else Daylight.NONE

static func open_mouths(catalogue: MapCatalogue, id: String) -> int:
	if not BakedRooms.flag(catalogue, id, "cave"):
		return 0
	var count: int = 0
	for side: int in range(4):
		var edge: Dictionary = KnownExits.closure_on(catalogue, id, side)
		if bool(edge.get("mouth", false)) and not bool(edge["door"]):
			count += 1
	return count

func stepped() -> void:
	_stepped_at = _time

func snap(wanted: String) -> void:
	sky = wanted
	follow_ways_out()
	_under = 0.0 if sky == BakedRooms.OPEN else 1.0
	var open_now: Dictionary = outdoor()
	_mume_daylight = day_share(outdoor(0.0))
	follow_daylight(open_now)
	current = target(sky, open_now).duplicate()
	_sky_current = sky_goal(open_now, current).duplicate()
	_sky_settled = false
	_light_inputs += 1
	_outside_sun = outside_sun(open_now, current)
	_outside_open = 1.0 if open_sun_outside() else 0.0
	_outside_share = 1.0 if outside_seen else 0.0
	_lamp_weight = 1.0
	apply()

static func day_share(light: Dictionary) -> float:
	return clampf((float(light["sun"]) + float(light["ambient"]) * 0.5)
		/ (float(SKIES[BakedRooms.OPEN]["sun"]) + float(SKIES[BakedRooms.OPEN]["ambient"]) * 0.5), 0.0, 1.0)

func night_glow() -> float:
	return night_glow_of(_mume_daylight)

func follow_daylight(open_now: Dictionary) -> void:
	_daylight = day_share(open_now)
	_daylight_color = (open_now["sun_color"] as Color).lerp(open_now["ambient_color"] as Color, 0.35)

func informed() -> bool:
	return (clock != null and clock.known()) or (weather != null and weather.known)

func outdoor(twilight: float = float(hours["twilight"])) -> Dictionary:
	if not informed():
		return SKIES[BakedRooms.OPEN]
	return SkyModel.outdoor(SKIES[BakedRooms.OPEN], {
		"daylight": hours["daylight"], "twilight": twilight, "warmth": hours["warmth"], "moon": hours["moon"],
		"cloud": mix["cloud"], "snow": mix["snow"], "storm": mix["storm"], "fog": mix["fog"],
		"blizzard": mix["blizzard"], "darkness": mix["darkness"], "lantern_need": lantern_need(),
	})

func target(name: String, open_now: Dictionary) -> Dictionary:
	match name:
		BakedRooms.OPEN:
			var open: Dictionary = DarkWood.under_trees(open_now, gloom, first_person)
			if in_instance:
				open = open.duplicate()
				open["fog"] = maxf(float(open["fog"]), INSTANCE_HAZE)
				open["fog_color"] = open["horizon"]
			return open
		BakedRooms.UNDERGROUND:
			var lit: Dictionary = through_mouth(open_now, MOUTH_SHARE if looking_out else mouth)
			if looking_out:
				for key: String in ["background", "zenith", "horizon"]:
					lit[key] = open_now[key]
				lit["fog_color"] = open_now["horizon"]
				lit["exposure"] = open_now["exposure"]
				lit["fog"] = INSTANCE_HAZE
			elif in_instance and mouth > 0.0:
				var seen: float = clampf(mouth * 2.0, 0.0, 1.0)
				lit["fog_color"] = CaveLight.BACKDROP.lerp(open_now["horizon"] as Color, seen)
				lit["exposure"] = maxf(float(lit["exposure"]), float(open_now["exposure"]) * seen)
			elif over_void:
				lit = lit.duplicate()
				for key: String in ["background", "zenith", "horizon", "fog_color"]:
					lit[key] = CaveLight.VOID
			if way_out and not looking_out:
				lit = lit.duplicate()
				for key: String in ["background", "zenith", "horizon"]:
					lit[key] = open_now[key]
				lit["exposure"] = open_now["exposure"]
				if level_out:
					lit["background"] = (open_now["background"] as Color).lerp(open_now["horizon"], BEYOND_GROUND)
					lit["fog_color"] = open_now["horizon"]
					lit["tint"] = open_now["tint"]
					lit["mist"] = open_now["mist"]
			if in_instance and raised_view() and (way_out or mouth > 0.0):
				lit = lit.duplicate()
				for key: String in ["background", "zenith", "horizon", "fog_color"]:
					lit[key] = CaveLight.VOID if over_void else CaveLight.BACKDROP
				lit["mist"] = SKIES[BakedRooms.UNDERGROUND]["mist"]
			return lit
		BakedRooms.ROOFED:
			var roof: Dictionary = (SKIES[BakedRooms.ROOFED] as Dictionary).duplicate()
			var outside: float = clampf(float(open_now["sun"]) / float(SKIES[BakedRooms.OPEN]["sun"]), 0.0, 1.0)
			roof["sun"] = float(roof["sun"]) * outside
			roof["ambient"] = float(roof["ambient"]) * lerpf(0.8, 1.0, outside)
			roof["sun_color"] = open_now["sun_color"]
			roof["tint"] = open_now["tint"]
			if day_lit and in_instance:
				var through: float = WINDOW_SHARE * float(hours["daylight"])
				roof["ambient"] = lerpf(float(roof["ambient"]), maxf(float(open_now["ambient"]), float(roof["ambient"])), through)
				roof["ambient_color"] = (roof["ambient_color"] as Color).lerp(open_now["ambient_color"] as Color, through)
			if outside_seen:
				for key: String in ["background", "zenith", "horizon"]:
					roof[key] = open_now[key]
				roof["fog_color"] = open_now["horizon"]
				roof["exposure"] = open_now["exposure"]
				roof["fog"] = minf(float(roof["fog"]), INSTANCE_HAZE)
			return roof
	return SKIES[BakedRooms.UNDERGROUND]

var gloom: float = 0.0
var outside_gloom: float = 0.0
var first_person: bool = false

func raised_view() -> bool:
	return not first_person and not looking_out

static func gloom_of(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	if BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
		return 0.0
	return clampf(maxf(float(overlay.resolve(catalogue, id).get("gloom", 0.0)), Canopy.gloom_of(BakedRooms.canopy(catalogue, id), catalogue.field(id, "light", "") == "DARK")), 0.0, 1.0)

static func gloom_beyond(wanted: String, catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> float:
	if wanted != BakedRooms.ROOFED or catalogue == null or overlay == null or not catalogue.room_table.has(id):
		return 0.0
	var beyond: float = 0.0
	for other: String in ways_on(catalogue, id):
		if BakedRooms.look_sky(catalogue, other) == BakedRooms.OPEN:
			beyond = maxf(beyond, gloom_of(catalogue, overlay, other))
	return beyond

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

func land_beside_shows() -> bool:
	return _ways_out.any(func(way: Dictionary) -> bool: return bool(way["beside"]) and way_shows(way))

func sunlit_beside() -> bool:
	return sky == BakedRooms.UNDERGROUND and (mouth > 0.0 or land_beside_shows())

func open_sun_outside() -> bool:
	return sky == BakedRooms.OPEN or sunlit_beside()

func outside_sun(open_now: Dictionary, wanted: Dictionary) -> float:
	if sunlit_beside():
		return float(open_now["sun"])
	return float(wanted["sun"])

func lantern_need() -> float:
	var symbol: String = weather.light if weather != null else ""
	if symbol.is_empty():
		return 1.0
	match symbol:
		"artificial": return 1.0
		"dark": return 0.0
		"moon": return 0.25
		"sun": return 0.0 if float(hours["daylight"]) > 0.5 else 0.7
	return 1.0

func advance(delta: float) -> void:
	delta = maxf(delta, 0.0)
	_time += delta
	_last_delta = delta
	follow_hours(delta)
	follow_weather(delta)
	follow_flash(delta)
	follow_ways_out()
	var made: int = skies_made
	var skies: Array = _skies()
	var open_now: Dictionary = skies[0]
	var wanted: Dictionary = skies[1]
	if skies_made != made or _sky_beyond != _sky_goal_beyond:
		_sky_goal_beyond = _sky_beyond
		_current_settled = false
		_sky_settled = false
	var weight: float = clampf(1.0 - exp(-RESPONSE * delta), 0.0, 1.0)
	follow_daylight(open_now)
	_under = eased(_under, 0.0 if sky == BakedRooms.OPEN else 1.0, weight)
	_outside_sun = eased(_outside_sun, outside_sun(open_now, wanted), weight)
	_outside_open = eased(_outside_open, 1.0 if open_sun_outside() else 0.0, weight)
	_outside_share = eased(_outside_share, 1.0 if outside_seen else 0.0, weight)
	if not _current_settled:
		ease_current(wanted, weight)
	if not _sky_settled:
		var eased_sky: int = ease_toward(_sky_current, sky_goal(open_now, wanted), weight)
		_sky_settled = (eased_sky & EASE_MOVING) == 0
		if (eased_sky & EASE_CHANGED) != 0:
			_light_inputs += 1
	follow_light_direction(delta)
	_lamp_weight = clampf(1.0 - exp(-LAMP_RESPONSE * delta), 0.0, 1.0)
	if _warm_view != null or _time - _applied_at >= REFRESH or (unlike_applied() and _moved()):
		apply()
	else:
		keep_steady()

static func eased(from: float, to: float, weight: float) -> float:
	var next: float = lerpf(from, to, weight)
	return to if absf(next - to) <= SETTLED else next

const EASE_CHANGED: int = 1
const EASE_MOVING: int = 2

func ease_current(wanted: Dictionary, weight: float) -> void:
	var state: int = ease_toward(current, wanted, weight)
	_current_settled = (state & EASE_MOVING) == 0
	if (state & EASE_CHANGED) != 0:
		_light_inputs += 1

static func ease_toward(held: Dictionary, wanted: Dictionary, weight: float) -> int:
	var state: int = 0 if held.size() == wanted.size() else EASE_MOVING
	for key: String in wanted:
		if not held.has(key):
			held[key] = wanted[key]
			state |= EASE_CHANGED
		elif held[key] is Color:
			var before: Color = held[key]
			var goal: Color = wanted[key]
			var next: Color = before.lerp(goal, weight)
			if next.is_equal_approx(goal):
				next = goal
			else:
				state |= EASE_MOVING
			if next != before:
				held[key] = next
				state |= EASE_CHANGED
		else:
			var before: float = float(held[key])
			var to: float = float(wanted[key])
			var next: float = eased(before, to, weight)
			if next != to:
				state |= EASE_MOVING
			if next != before:
				held[key] = next
				state |= EASE_CHANGED
	return state

const STEADY: float = 0.001
const STEADY_FLOOR: float = 0.0001
const REFRESH: float = 0.5
var applied: int = 0
var _applied_at: float = -INF
var _applied_state := PackedFloat64Array()
var _applied_sky: String = ""
var _applied_instance: bool = false
var _applied_looking_out: bool = false
var _applied_over_country: bool = false
var _applied_over_void: bool = false
var _applied_way_out: bool = false
var _applied_level_out: bool = false
var _applied_sky_beyond: bool = false
var _applied_burst: float = 0.0
var _lamps_bearer := Vector3(INF, INF, INF)
var _lamps_under: float = -1.0
var _lamps_daylight: float = -1.0
var _lamps_daylight_color := Color(-1.0, -1.0, -1.0)
var _lamps_moving: bool = true
var _lamps_seen: int = -1
var _lamp_serial_seen: int = -1
static var lamp_serial: int = 0
const SETTLED: float = 0.00001
const SPENT: float = 0.0001
var skies_made: int = 0
var states_made: int = 0
var _skies_made: Array = []
var _skies_sky: String = ""
var _skies_probe := PackedFloat64Array()
var _skies_seen := PackedFloat64Array()
var _skies_inputs: int = -1
var _state_probe := PackedFloat64Array()
var _applied_inputs := PackedFloat64Array()
var _applied_sky_inputs: int = -1
var _applied_light_inputs: int = -1
var _wanted_weather: Dictionary = {}
var _sky_state: Dictionary = {}

static func lamp_built() -> void:
	lamp_serial += 1

func _skies() -> Array:
	_skies_probe[0] = 1.0 if informed() else 0.0
	_skies_probe[1] = lantern_need()
	_skies_probe[2] = gloom
	_skies_probe[3] = 1.0 if first_person else 0.0
	_skies_probe[4] = 1.0 if in_instance else 0.0
	_skies_probe[5] = 1.0 if looking_out else 0.0
	_skies_probe[6] = 1.0 if outside_seen else 0.0
	_skies_probe[7] = mouth
	_skies_probe[8] = 1.0 if over_void else 0.0
	_skies_probe[9] = 1.0 if way_out else 0.0
	_skies_probe[10] = 1.0 if level_out else 0.0
	_skies_probe[11] = 1.0 if day_lit else 0.0
	if _skies_made.is_empty() or sky != _skies_sky or _skies_probe != _skies_seen or _sky_inputs != _skies_inputs:
		_skies_sky = sky
		_skies_seen = _skies_probe.duplicate()
		_skies_inputs = _sky_inputs
		skies_made += 1
		var open_now: Dictionary = outdoor()
		_skies_made = [open_now, target(sky, open_now)]
		_mume_daylight = day_share(outdoor(0.0))
	return _skies_made

func state_eye() -> float:
	if in_instance or float(current.get("mist", 0.0)) > 0.01 or float(current.get("murk", 0.0)) > 0.002:
		return eye_distance
	if float(current.get("fog", 0.0)) > 0.0005:
		return snappedf(maxf(eye_distance, FOG_EYE), 1.0)
	return 0.0

func probe_state() -> void:
	_state_probe[0] = state_eye()
	_state_probe[1] = flash
	_state_probe[2] = _outside_sun
	_state_probe[3] = _outside_share
	_state_probe[4] = _sun_aim.x
	_state_probe[5] = _sun_aim.y
	_state_probe[6] = _sun_aim.z
	_state_probe[7] = default_vector.x
	_state_probe[8] = default_vector.y
	_state_probe[9] = default_vector.z
	_state_probe[10] = RenderPath.sun_gain()
	_state_probe[11] = 1.0 if atmosphere_enhanced else 0.0
	_state_probe[12] = 1.0 if land_natural else 0.0
	_state_probe[13] = 1.0 if in_instance else 0.0
	_state_probe[14] = 1.0 if looking_out else 0.0
	_state_probe[15] = 1.0 if over_void else 0.0
	_state_probe[16] = 1.0 if way_out else 0.0
	_state_probe[17] = 1.0 if level_out else 0.0
	_state_probe[18] = 1.0 if _sky_beyond else 0.0

func unlike_applied() -> bool:
	probe_state()
	return sky != _applied_sky or _state_probe != _applied_inputs or _sky_inputs != _applied_sky_inputs or _light_inputs != _applied_light_inputs

func _state() -> PackedFloat64Array:
	states_made += 1
	var eye: float = state_eye()
	var out := PackedFloat64Array([eye, flash, _outside_sun, _outside_share, _sun_aim.x, _sun_aim.y, _sun_aim.z,
		default_vector.x, default_vector.y, default_vector.z, RenderPath.sun_gain(), hours["daylight"], hours["twilight"], hours["warmth"],
		hours["moon"], mix["cloud"], mix["rain"], mix["snow"], mix["storm"], mix["blizzard"], mix["fog"], mix["darkness"],
		1.0 if atmosphere_enhanced else 0.0, 1.0 if land_natural else 0.0])
	for held: Dictionary in [current, _sky_current]:
		for key: String in held:
			var value: Variant = held[key]
			if value is Color:
				var colour: Color = value
				out.append_array([colour.r, colour.g, colour.b, colour.a])
			else:
				out.append(float(value))
	return out

func _moved() -> bool:
	if sky != _applied_sky or in_instance != _applied_instance or looking_out != _applied_looking_out or over_country != _applied_over_country or over_void != _applied_over_void \
			or way_out != _applied_way_out or level_out != _applied_level_out \
			or _sky_beyond != _applied_sky_beyond:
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

func _remember_applied() -> void:
	_applied_at = _time
	_applied_state = _state()
	_applied_sky = sky
	_applied_instance = in_instance
	_applied_looking_out = looking_out
	_applied_over_country = over_country
	_applied_over_void = over_void
	_applied_way_out = way_out
	_applied_level_out = level_out
	_applied_sky_beyond = _sky_beyond
	probe_state()
	_applied_inputs = _state_probe.duplicate()
	_applied_sky_inputs = _sky_inputs
	_applied_light_inputs = _light_inputs

func keep_steady() -> void:
	apply_sky(_applied_burst)
	var count: int = get_tree().get_node_count_in_group(RenderLayers.LAMP_GROUP) if is_inside_tree() else 0
	if _lamps_moving or count != _lamps_seen or lamp_serial != _lamp_serial_seen \
			or _bearer.distance_squared_to(_lamps_bearer) > 0.0001 or absf(_under - _lamps_under) > STEADY_FLOOR \
			or absf(_daylight - _lamps_daylight) > STEADY_FLOOR \
			or not _daylight_color.is_equal_approx(_lamps_daylight_color):
		apply_lamps(_lamp_weight)

func _process(delta: float) -> void:
	FrameBudget.begin(&"light")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	advance(delta)
	warm_step(delta)

const WARM_AT := Vector3(0.0, -3000.0, 0.0)
const WARM_FIRST: Array[String] = ["terrain_floor.gdshader", "terrain_floor_cut.gdshader", "terrain_floor_over.gdshader",
	"palette.gdshader", "palette_fade.gdshader", "palette_both.gdshader", "palette_canopy.gdshader", "water_surface.gdshader", "water_surface_ssr.gdshader",
	"water_reach.gdshader", "water_reach_ssr.gdshader"]
static var _warmed: bool = false
var _warm_view: SubViewport = null
var _warm_queue: Array[Array] = []
var _warm_box: BoxMesh = null
var _warm_started_ms: int = 0
var _warm_piece_ms: int = 0
var _warm_piece: String = ""
var _warm_capped: bool = false

static func warm_wanted() -> bool:
	if not RenderPath.srgb_output():
		return false
	for argument: String in OS.get_cmdline_user_args():
		if argument == "--warm-up=on":
			return true
		if argument == "--warm-up=off":
			return false
	return RenderPath.srgb_output()

const WARM_CAP_MS: int = 20000

var warm_materials: Callable = Callable()

func warm_up() -> void:
	if _warmed or DisplayServer.get_name() == "headless" or not is_inside_tree() or not warm_wanted():
		return
	FrameBudget.begin(&"world.lighting_warm")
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
	var materials: Array[Material] = []
	ShaderWarmup.report_shader("compat_start", ShaderWarmup.graphics_context())
	if warm_materials.is_valid():
		materials.assign(warm_materials.call())
	for wanted: bool in [true, false]:
		for row: int in range(4):
			for material: Material in materials:
				if warm_first(material) == wanted:
					_warm_queue.append([material, row])
	_warm_view = view
	_warm_started_ms = Time.get_ticks_msec()
	ShaderWarmup.report_shader("compat_warm", "start materials=%d pieces=%d" % [materials.size(), _warm_queue.size()])
	FrameBudget.end(&"world.lighting_warm")

func warm_progress() -> Dictionary:
	var wanted: bool = warm_wanted()
	var device: bool = not RenderPath.srgb_output() and DisplayServer.get_name() != "headless"
	return {"active": _warm_view != null, "left": _warm_queue.size(), "warmed": _warmed, "wanted": wanted,
		"piece": _warm_piece, "piece_ms": Time.get_ticks_msec() - _warm_piece_ms if _warm_view != null else 0,
		"capped": _warm_capped, "counted": device and not wanted and _warm_view == null,
		"pipelines": pipelines_compiled() if device else -1}

const PIPELINE_MONITORS: Array[Performance.Monitor] = [Performance.PIPELINE_COMPILATIONS_CANVAS,
	Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE,
	Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]

static func pipelines_compiled() -> int:
	var sum: int = 0
	for monitor: Performance.Monitor in PIPELINE_MONITORS:
		sum += int(Performance.get_monitor(monitor))
	return sum

static func warm_first(material: Material) -> bool:
	return material is StandardMaterial3D or (material is ShaderMaterial and (material as ShaderMaterial).shader != null
		and (material as ShaderMaterial).shader.resource_path.get_file() in WARM_FIRST)

func warm_step(delta: float) -> void:
	if _warm_view == null:
		return
	var host: Node = get_parent()
	if not _warm_queue.is_empty() and Time.get_ticks_msec() - _warm_started_ms > WARM_CAP_MS:
		_warm_capped = true
	if _warm_queue.is_empty() or host == null or host.get("loading") != true or _warm_capped:
		var reason: String = "capped" if _warm_capped else ("done" if _warm_queue.is_empty() else "stopped")
		var left: int = _warm_queue.size()
		_warm_queue.clear()
		_warm_view.queue_free()
		_warm_view = null
		ShaderWarmup.report_shader("compat_warm", "end %s left=%d ms=%d" % [reason, left, Time.get_ticks_msec() - _warm_started_ms])
		return
	_warm_batch = mini(_warm_batch * 2, 16) if delta < 0.1 else 1
	for piece: int in range(mini(_warm_batch, _warm_queue.size())):
		warm_piece(_warm_queue.pop_front())

var _warm_batch: int = 1

func warm_piece(next: Array) -> void:
	var row: int = next[1]
	var rock: bool = row < 2
	var material: Material = next[0]
	var shader: Shader = (material as ShaderMaterial).shader if material is ShaderMaterial else null
	_warm_piece = "standard material" if shader == null else ("shader made in code" if shader.resource_path.is_empty()
		else shader.resource_path.get_file().get_basename())
	_warm_piece_ms = Time.get_ticks_msec()
	var id: String = ShaderWarmup.id_of(material)
	ShaderWarmup.report_shader("compat_warm", "%s variant=row%d%s pieces=single+multimesh" % [id if not id.is_empty() else "unknown material", row, " rock" if rock else ""], id)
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
	var many: MultiMeshInstance3D = DrawReach.batch(batch, 1.0)
	many.material_override = next[0]
	many.position = WARM_AT + Vector3(x, 0.0, z)
	if rock:
		many.layers = RenderLayers.ROCK_LAYER
	_warm_view.add_child(many)

func follow_hours(delta: float) -> void:
	var known: bool = clock != null and clock.known()
	var weight: float = clampf(1.0 - exp(-TIME_RESPONSE * delta), 0.0, 1.0)
	ease_hour("daylight", clock.daylight() if known else 1.0, weight)
	ease_hour("twilight", clock.twilight() if known else 0.0, weight)
	ease_hour("warmth", clock.warmth() if known else 0.0, weight)
	ease_hour("moon", clock.moon_glow() if known else 0.0, weight)

func ease_hour(part: String, wanted: float, weight: float) -> void:
	var before: float = float(hours[part])
	var next: float = eased(before, wanted, weight)
	if next != before:
		hours[part] = next
		_sky_inputs += 1

func weather_wanted() -> Dictionary:
	var wanted: Dictionary = _wanted_weather
	for key: String in mix:
		wanted[key] = 0.0
	if weather != null and weather.known:
		var blizzard: bool = weather.blizzard()
		wanted["cloud"] = weather.cloud_cover()
		wanted["rain"] = 0.0 if blizzard else RAIN_OF.get(weather.sky, 0.0)
		wanted["snow"] = 1.0 if weather.sky == "snow" or blizzard else 0.0
		wanted["storm"] = 1.0 if weather.sky == "storm" or blizzard else 0.0
		wanted["blizzard"] = 1.0 if blizzard else 0.0
		wanted["fog"] = weather.fog_weight()
		wanted["darkness"] = weather.darkness_weight()
	return wanted

func follow_weather(delta: float) -> void:
	var wanted: Dictionary = weather_wanted()
	var previewing: bool = weather != null and weather.previewing()
	if _weather_goal.is_empty():
		_weather_goal = wanted.duplicate()
		_weather_asked = wanted.duplicate()
		_mix_settled = false
	if differs(wanted, _weather_asked):
		_weather_asked = wanted.duplicate()
		_asked_at = _time
	if _asked_at >= 0.0 and (previewing or _time - _asked_at >= WEATHER_DELAY):
		_weather_goal = _weather_asked.duplicate()
		_mix_settled = false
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
	if _mix_settled:
		return
	var settled: bool = mix.size() == _weather_goal.size()
	for key: String in _weather_goal:
		var rate: float = weight
		if key == "darkness": rate = slow
		elif key == "fog": rate = foggy
		var before: float = float(mix[key])
		var goal: float = float(_weather_goal[key])
		var next: float = eased(before, goal, rate)
		if next != before:
			mix[key] = next
			_sky_inputs += 1
		settled = settled and next == goal
	_mix_settled = settled

static func differs(a: Dictionary, b: Dictionary) -> bool:
	for key: String in a:
		if absf(float(a[key]) - float(b.get(key, -1.0))) > 0.001:
			return true
	return false

func follow_flash(delta: float) -> void:
	flash *= exp(-FLASH_DECAY * delta)
	if flash < SPENT:
		flash = 0.0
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
		sky_strike()

func sky_strike() -> void:
	if strike():
		thundered.emit(false)

func distant_strike(side: String, strength: float = 0.8) -> void:
	var shown_strength: float = clampf(strength, 0.0, 1.0) * flash_scale()
	if shown_strength <= 0.0:
		return
	dome.distant_strike(side, shown_strength)
	flash = maxf(flash, 0.2 * shown_strength)

func strike(strength: float = 1.0) -> bool:
	var now: int = Time.get_ticks_msec()
	if now - _last_strike_msec < STRIKE_GAP_MSEC:
		return false
	_last_strike_msec = now
	var shown_strength: float = clampf(strength, 0.0, 1.0) * flash_scale()
	flash = maxf(flash, shown_strength)
	_second_flash = 0.14 if randf() < 0.4 else -1.0
	lightning.emit(shown_strength)
	return true

func strike_at(point: Vector3, strength: float = 1.0) -> bool:
	if not strike(strength):
		return false
	bolt_called.emit(point, clampf(strength, 0.0, 1.0) * flash_scale())
	return true

func settings() -> Dictionary:
	return {"flashes": flashes, "ground_mist": ground_mist}

func restore_settings(kept: Dictionary) -> void:
	var mode := str(kept.get("flashes", "on"))
	flashes = mode if mode in ["on", "soft", "off"] else "on"
	var mist := str(kept.get("ground_mist", "on"))
	ground_mist = mist if GROUND_MIST.has(mist) else "on"

func flash_scale() -> float:
	return {"on": 1.0, "soft": 0.45, "off": 0.0}.get(flashes, 1.0)

func set_flashes(mode: String) -> void:
	if not mode in ["on", "soft", "off"] or mode == flashes:
		return
	flashes = mode
	settings_changed.emit()

func ground_mist_scale() -> float:
	return float(GROUND_MIST.get(ground_mist, 1.0))

func set_ground_mist(mode: String) -> void:
	if not GROUND_MIST.has(mode) or mode == ground_mist:
		return
	ground_mist = mode
	settings_changed.emit()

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

const SUN_STEP_DEGREES: float = 0.25
const LOW_SUN_HIGH: float = 0.57
const LOW_SUN_BIAS: float = 2.0
const LOW_SUN_OPACITY: float = 0.8
var _sun_aim: Vector3 = Vector3.UP
var _sun_normal_bias: float = 1.0
var sun_steps: int = 0

func aim_sun() -> void:
	if light_vector.is_zero_approx():
		return
	if _sun_aim.angle_to(light_vector) >= deg_to_rad(SUN_STEP_DEGREES):
		_sun_aim = light_vector.normalized()
		sun_steps += 1

func lowness() -> float:
	var lowest: float = sin(deg_to_rad(SkyModel.MIN_ELEVATION))
	return 1.0 - smoothstep(lowest, LOW_SUN_HIGH, _sun_aim.y)

func shadow_for_height() -> void:
	var low: float = lowness()
	var bias: float = _sun_normal_bias * lerpf(1.0, LOW_SUN_BIAS, low)
	if not is_equal_approx(sun.shadow_normal_bias, bias):
		sun.shadow_normal_bias = bias
	var opacity: float = lerpf(1.0, LOW_SUN_OPACITY, low)
	if not is_equal_approx(sun.shadow_opacity, opacity):
		sun.shadow_opacity = opacity

func carry(point: Vector3) -> void:
	lantern.position = point + Vector3.UP * CaveLight.LANTERN_HANG
	lantern_spot.position = lantern.position
	_bearer = point

func set_dark_sight(race_id: String) -> void:
	dark_sight = float(DARK_SIGHT_RACES.get(race_id, 0.0))

func lamp_share(point: Vector3) -> float:
	var offset := Vector2(point.x - _bearer.x, point.z - _bearer.z)
	return 1.0 - smoothstep(LAMP_NEAR, LAMP_FAR, offset.length())

func stays_dark(lamp: Light3D) -> bool:
	if lamp.visible or lamp.light_energy != 0.0 or lamp.has_meta("whole_place"):
		return false
	var at: Vector3 = lamp.global_position
	return Vector2(at.x - _bearer.x, at.z - _bearer.z).length_squared() >= LAMP_FAR * LAMP_FAR

const CARRIED_FILL_REACH: Vector2 = Vector2(12.0, 21.0)
const CARRIED_FILL_FULL: float = 0.6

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
	var night: float = night_glow()
	var prop_lights_on: bool = atmosphere_enhanced and RenderingServer.get_current_rendering_method() == "forward_plus"
	var lamps: Array[Node] = get_tree().get_nodes_in_group(RenderLayers.LAMP_GROUP)
	_lamps_seen = lamps.size()
	for node: Node in lamps:
		var lamp := node as Light3D
		if lamp == null or not lamp.is_inside_tree() or stays_dark(lamp):
			continue
		var wanted: float = float(lamp.get_meta("energy", 0.0)) * (1.0 if bool(lamp.get_meta("whole_place", false)) else lamp_share(lamp.global_position))
		if bool(lamp.get_meta("prop_lamp", false)) and not prop_lights_on:
			wanted = 0.0
		elif bool(lamp.get_meta("night_only", false)):
			wanted *= night
		if bool(lamp.get_meta("daylight", false)):
			wanted *= _daylight * outside
			lamp.light_color = _daylight_color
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

func frame(camera_size: float, eye: float = -1.0, in_eye: bool = false, flat: bool = false) -> void:
	first_person = in_eye
	zoom = maxf(camera_size, 0.0)
	eye_distance = eye if eye >= 0.0 else zoom * EYE_PER_ZOOM
	var reach: float = shadow_reach(eye_distance)
	if absf(sun.directional_shadow_max_distance - reach) > 0.5:
		sun.directional_shadow_max_distance = reach
	if is_inside_tree():
		DrawReach.follow(get_tree(), eye_distance, first_person, DrawReach.flat_depth_of(zoom) if flat else 0.0)

static func shadow_reach(eye: float) -> float:
	return clampf(eye * SHADOW_PER_EYE, SHADOW_NEAREST, SHADOW_FARTHEST)

static func darkness_reach(framing: float, drawn: float = 0.0) -> float:
	var reading: float = clampf((framing - NEAR_ZOOM) / (FAR_ZOOM - NEAR_ZOOM), 0.0, 1.0)
	var wanted: float = maxf(DARK_REACH, lerpf(DARK_REACH, framing * DARK_REACH_PER_ZOOM, reading))
	if drawn > 0.0 and reading <= 0.0:
		return minf(wanted, drawn * DARK_REACH_PAST)
	return wanted

func closeness() -> float:
	return 1.0 - clampf((zoom - NEAR_ZOOM) / (FAR_ZOOM - NEAR_ZOOM), 0.0, 1.0)

func darkness() -> float:
	return float(shown.get("darkness", 0.0))

func tint() -> Color:
	return shown.get("tint", Color(1.0, 1.0, 1.0))

var _flat: Dictionary = {}
var _flat_stale: bool = true
var _flat_applied: int = -1
var _flat_zoom: float = -1.0
var _flat_shadows: bool = false
var _flat_visible: bool = false
var _flat_natural: bool = false

func flat_light() -> Dictionary:
	if not _flat_stale and applied == _flat_applied and zoom == _flat_zoom and sun.shadow_enabled == _flat_shadows \
			and sun.visible == _flat_visible and land_natural == _flat_natural:
		return _flat
	_flat_stale = false
	_flat_applied = applied
	_flat_zoom = zoom
	_flat_shadows = sun.shadow_enabled
	_flat_visible = sun.visible
	_flat_natural = land_natural
	var ambient: Color = environment.ambient_light_color.srgb_to_linear() * environment.ambient_light_energy
	var lit: bool = sun.visible and sun.light_energy > 0.0
	var key := Color(0.0, 0.0, 0.0)
	if lit:
		key = sun.light_color.srgb_to_linear() * sun.light_energy
	_flat = {
		"ambient": Vector3(ambient.r, ambient.g, ambient.b),
		"sun": Vector3(key.r, key.g, key.b),
		"way": sun.global_transform.basis.z.normalized(),
		"split": 1.0 if RenderPath.srgb_output() and sun.shadow_enabled and lit else 0.0,
		"natural": land_natural,
		"relief": 1.0 - closeness(),
	}
	return _flat

func weather_presence() -> float:
	if weather == null or not weather.known:
		return 0.0
	if open_sides().is_empty() and (not weather.exposed or (way_out and not looking_out)):
		return 0.0
	return closeness() * float(current.get("exposure", 0.0))

func apply() -> void:
	shown = current.duplicate()
	sky_view = shown.duplicate()
	sky_view.merge(_sky_current, true)
	var burst: float = flash * float(shown.get("exposure", 0.0))
	var outside: float = _outside_sun
	var rock: float = float(shown["sun"])
	var split: bool = absf(outside - rock) > 0.02
	var clear_day: float = smoothstep(CLEAR_DAY_FROM, 1.0, _daylight)
	var open_gain: float = lerpf(1.0, ENHANCED_SUN_CLEAR, clear_day) if atmosphere_enhanced else 1.0
	outside *= lerpf(1.0, open_gain, _outside_open)
	rock *= lerpf(open_gain, 1.0, _under)
	split = split or absf(outside - rock) > 0.02
	sun.light_energy = ((outside if split else rock) + FLASH_SUN * burst) * RenderPath.sun_gain()
	sun.light_color = (shown.get("sun_color", SKIES[BakedRooms.OPEN]["sun_color"]) as Color).lerp(SkyModel.FLASH_COLOR, clampf(burst, 0.0, 1.0))
	var apart: bool = split or _warm_view != null
	if sun.light_cull_mask != (RenderLayers.EVERY_LAYER & ~RenderLayers.ROCK_LAYER if apart else RenderLayers.EVERY_LAYER):
		sun.light_cull_mask = RenderLayers.EVERY_LAYER & ~RenderLayers.ROCK_LAYER if apart else RenderLayers.EVERY_LAYER
	if sun.light_energy <= 0.01:
		sun.light_energy = 0.0
	var casting: int = 0 if sun.light_energy <= 0.0 else RenderLayers.EVERY_CASTER
	if sun.shadow_caster_mask != casting:
		sun.shadow_caster_mask = casting
	var direction: Vector3 = _sun_aim
	var up: Vector3 = Vector3.UP if absf(direction.y) < 0.98 else Vector3.FORWARD
	sun.basis = Basis.looking_at(-direction, up)
	shadow_for_height()
	rock_sun.light_energy = rock * RenderPath.sun_gain() if split and rock > 0.01 else 0.0
	rock_sun.light_color = sun.light_color
	rock_sun.basis = sun.basis
	apply_outside(outside if split else rock, open_gain)
	environment.ambient_light_color = shown["ambient_color"]
	var open_fill: float = lerpf(lerpf(ENHANCED_AMBIENT_DUSK, ENHANCED_AMBIENT_DAY, _daylight), ENHANCED_AMBIENT_CLEAR, clear_day)
	var ambient_factor: float = lerpf(open_fill, 1.0, _under) if atmosphere_enhanced else 1.0
	environment.ambient_light_energy = float(shown["ambient"]) * _ambient_scale * ambient_factor + FLASH_AMBIENT * burst
	environment.background_color = (shown["background"] as Color).lerp(SkyModel.FLASH_BACKGROUND, 0.5 * burst)
	apply_land_light()
	apply_fog()
	var carried: float = float(shown["lantern"]) * (lerpf(ENHANCED_LANTERN_BOOST, 1.0, _under) if atmosphere_enhanced else 1.0)
	lantern.light_energy = carried if carried > 0.01 else IDLE_ENERGY
	var dark_falloff: float = lerpf(LANTERN_FALLOFF_DARK, LANTERN_FALLOFF_ROCK, float(shown["rock"]))
	lantern.omni_attenuation = lerpf(LANTERN_FALLOFF_OPEN, dark_falloff, clampf(darkness(), 0.0, 1.0))
	apply_lamps(_lamp_weight)
	var night_now: float = snappedf(night_glow(), 0.01)
	if not is_equal_approx(night_now, _night_glow):
		_night_glow = night_now
		RenderingServer.global_shader_parameter_set("night_glow", night_now)
	apply_sky(burst)
	apply_water_sky()
	applied += 1
	_applied_burst = burst
	_remember_applied()

var _water_sky := Color(-1.0, -1.0, -1.0)
var _water_sun: float = -1.0
var _water_light: float = -1.0
func apply_water_sky() -> void:
	var horizon: Color = shown.get("horizon", SkyModel.DAY_HORIZON)
	var zenith: Color = shown.get("zenith", SkyModel.DAY_ZENITH)
	var sky: Color = horizon.lerp(zenith, 0.3).srgb_to_linear()
	var noon: float = float(SKIES[BakedRooms.OPEN]["sun"])
	var sun_now: float = sun.light_energy / maxf(RenderPath.sun_gain(), 0.001)
	var sun_share: float = snappedf(clampf(sun_now / noon, 0.0, 1.0), 0.01)
	if not is_equal_approx(sun_share, _water_sun):
		_water_sun = sun_share
		RenderingServer.global_shader_parameter_set("water_sun", sun_share)
	var light_share: float = snappedf(CaveLight.light_share(sun_now, sun.light_color, environment.ambient_light_energy,
		environment.ambient_light_color, SKIES[BakedRooms.OPEN]), 0.01)
	if not is_equal_approx(light_share, _water_light):
		_water_light = light_share
		RenderingServer.global_shader_parameter_set("water_light", light_share)
	if sky.is_equal_approx(_water_sky):
		return
	_water_sky = sky
	RenderingServer.global_shader_parameter_set("water_sky", Vector3(sky.r, sky.g, sky.b))

func apply_sky(burst: float) -> void:
	var state: Dictionary = _sky_state
	var known: bool = clock != null and clock.known()
	var fullness: float = clock.moon_fullness() if known else 0.0
	state["shown"] = sky_view
	state["flash"] = burst
	state["daylight"] = hours["daylight"]
	state["warmth"] = hours["warmth"]
	state["moon_light"] = hours["moon"]
	state["cloud"] = mix["cloud"]
	state["storm"] = mix["storm"]
	state["snow"] = mix["snow"]
	state["darkness"] = mix["darkness"]
	state["sun"] = SkyModel.true_sun_vector(clock.sun_arc_full(), clock.season) if known else default_vector
	state["moon"] = SkyModel.moon_sky_vector(clock.moon_arc(), clock.season, fullness) if known else Vector3.DOWN
	state["moon_fullness"] = fullness
	state["star_turn"] = clock.hour / 24.0 * TAU if known else 0.0
	dome.update(_last_delta, state)

func apply_outside(shining: float, open_gain: float) -> void:
	var extra_sun: float = 0.0
	var extra_fill: float = 0.0
	var open_now: Dictionary = {}
	if in_instance:
		open_now = light_outside()
		extra_sun = maxf(float(open_now["sun"]) * open_gain - shining, 0.0) * RenderPath.sun_gain()
		extra_fill = (float(open_now["ambient"]) - float(shown["ambient"])) * OUTSIDE_FILL
		extra_sun *= _outside_share
		extra_fill *= _outside_share
	open_sun_light.light_energy = extra_sun if extra_sun > 0.01 else 0.0
	open_fill_light.light_energy = absf(extra_fill) if absf(extra_fill) > 0.01 else 0.0
	if open_sun_light.light_energy > 0.0:
		open_sun_light.light_color = open_now["sun_color"]
		open_sun_light.basis = sun.basis
	if open_fill_light.light_energy > 0.0:
		open_fill_light.light_negative = extra_fill < 0.0
		open_fill_light.light_color = open_now["ambient_color"]

func apply_fog() -> void:
	_lay_fog()
	if _warm_view != null or environment.fog_density > 0.0 or environment.fog_height_density > 0.0:
		return
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_density = 0.0
	environment.fog_aerial_perspective = ENHANCED_HAZE_AERIAL if atmosphere_enhanced else 0.0

func _lay_fog() -> void:
	var mist: float = float(shown.get("mist", 0.0))
	environment.fog_light_color = shown["fog_color"]
	environment.fog_sky_affect = 1.0
	environment.fog_aerial_perspective = 0.0
	environment.fog_enabled = true
	environment.fog_height = -1024.0
	environment.fog_height_density = 0.0
	if _warm_view != null:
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
	if over_country and sky == BakedRooms.OPEN:
		environment.fog_density = 0.0
		environment.fog_sky_affect = 0.0
		return
	if in_instance:
		environment.fog_mode = Environment.FOG_MODE_DEPTH
		var sky_shown: bool = looking_out or ((way_out or _sky_beyond) and first_person)
		var deep: bool = over_void and sky == BakedRooms.UNDERGROUND and not looking_out and not level_out
		if atmosphere_enhanced and sky == BakedRooms.OPEN and not deep:
			environment.fog_light_color = shown["horizon"]
			environment.fog_aerial_perspective = ENHANCED_HAZE_AERIAL
			environment.fog_depth_begin = eye_distance + ENHANCED_INSTANCE_HAZE_BEGIN
			environment.fog_depth_end = eye_distance + ENHANCED_INSTANCE_HAZE_END
			environment.fog_depth_curve = 1.35
			environment.fog_density = clampf(lerpf(0.45, 0.65, 1.0 - _daylight) * closeness(), 0.0, 1.0)
			environment.fog_sky_affect = 0.0
			return
		environment.fog_depth_begin = eye_distance + Grid.SIZE * (LOOKOUT_FOG_BEGIN if looking_out else (VOID_FOG_BEGIN if deep else INSTANCE_FOG_BEGIN))
		environment.fog_depth_end = environment.fog_depth_begin + Grid.SIZE * (LOOKOUT_FOG_DEPTH if looking_out else (VOID_FOG_DEPTH if deep else INSTANCE_FOG_DEPTH))
		environment.fog_depth_curve = 1.4
		environment.fog_density = clampf(density / INSTANCE_HAZE, 0.0, 1.0) if density > 0.0005 else 0.0
		environment.fog_height = void_floor - VOID_FOG_UNDER if deep else -1024.0
		environment.fog_height_density = VOID_FOG_HEIGHT if deep else 0.0
		environment.fog_sky_affect = 1.0 if sky == BakedRooms.UNDERGROUND and not sky_shown else 0.0
		return
	var murk: Vector3 = Vector3.ZERO if sky != BakedRooms.OPEN else DarkWood.murk(float(shown.get("murk", 0.0)), first_person, eye_distance)
	if murk.z > 0.002:
		environment.fog_mode = Environment.FOG_MODE_DEPTH
		environment.fog_depth_begin = murk.x
		environment.fog_depth_end = murk.y
		environment.fog_depth_curve = 1.0
		environment.fog_density = murk.z
		return
	if atmosphere_enhanced and sky == BakedRooms.OPEN and density <= 0.0005:
		var haze: float = lerpf(0.32, 0.55, 1.0 - _daylight) * closeness()
		if haze > 0.001:
			environment.fog_mode = Environment.FOG_MODE_DEPTH
			environment.fog_light_color = shown["horizon"]
			environment.fog_aerial_perspective = ENHANCED_HAZE_AERIAL
			environment.fog_depth_begin = eye_distance + ENHANCED_WORLD_HAZE_BEGIN
			environment.fog_depth_end = eye_distance + ENHANCED_WORLD_HAZE_END
			environment.fog_depth_curve = 1.4
			environment.fog_density = haze
			environment.fog_sky_affect = 0.0
			return
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_density = density * FOG_EYE / maxf(eye_distance, FOG_EYE) if density > 0.0005 else 0.0
