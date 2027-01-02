class_name GroundCover
extends Node


signal changed

const COVER_REACH: float = 64.0
const SNOW_LEVELS: Dictionary = {"none": 0.0, "some": 0.4, "lot": 0.75, "deep": 1.0}
const FROST_LEVELS: Dictionary = {"none": 0.0, "slight": 0.3, "frosty": 0.55, "very": 0.8, "frozen": 1.0}
const ICE_LEVELS: Dictionary = {"none": 0.0, "film": 0.3, "some": 0.55, "thick": 0.85, "frozen": 1.0}
const SPREAD: int = 3
const OTHER_AREA: float = 0.5
const TRUSTED_SECONDS: float = 900.0
const FORGET_SECONDS: float = 900.0
const WET_REACH: int = 2
const SOAK_SECONDS: float = 45.0
const DRY_SECONDS: float = 300.0
const RESPONSE: float = 0.6
const TICK: float = 0.25
const REFRESH: float = 2.0
const PROP_SHARE: float = 0.4
const MAP_SIZE: int = 40
const SEASON_SNOW: Dictionary = {"winter": 1.0, "autumn": 0.5, "spring": 0.5, "summer": 0.15}
const SEASON_UNKNOWN: float = 0.5
const FALLING_SNOW: float = 0.5
const HIGH_TOPS: Vector2 = Vector2(125.0, 150.0)
const SNOW_WORDS: String = "snow"
const WEATHER_TOP: float = 0.49
const CLIMATE_BASE: float = 0.51
const NO_ROOMS: Dictionary = {}

var catalogue: MapCatalogue = null
var map_match: MapMatch = MapMatch.new()
var window: MapWindow = null
var weather: WeatherState = null
var lighting: MapLighting = null
var body_room: String = ""

var observed: Dictionary = {}
var wet: Dictionary = {}
var believed: Dictionary = {}
var shown: Dictionary = {}
var roof_believed: Dictionary = {}
var roof_shown: Dictionary = {}
var climatic: Dictionary[String, bool] = {}
var preview: Vector4 = Vector4(-1.0, 0.0, 0.0, 0.0)
var preview_choice: StringName = &""
var _wet_before: Dictionary = {}
var _weather_previewed: bool = false
var _map_image: Image = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBA8)
var _map_texture: ImageTexture = null
var _map_stale: bool = true
var _map_known: bool = false
var _land_image: Image = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBA8)
var _land_texture: ImageTexture = null
var map_origin: Vector2 = Vector2.ZERO
var map_centre: Vector3i = Vector3i.ZERO
var _time: float = 0.0
var _pending: float = 0.0
var _refresh_left: float = 0.0
var _stale: bool = true
var _reckoned_frame: StringName = MapLayout.WORLD
var _reckoned_storey: int = 0
var _moving: Dictionary[String, bool] = {}
var _unlaid: Dictionary[String, bool] = {}
var _seen: Dictionary[String, int] = {}
var surveys: int = 0
var lendings: int = 0
var _told: bool = false
var _look: bool = false
var _views_reckoned: int = -1
var _layout_reckoned: int = -1
var _overlay_reckoned: MapOverlay = null
var _season_reckoned: String = ""
var _grounds_reckoned: Dictionary = {}
var _rows_reckoned: WorldRows = null
var _land_kept: bool = false
var _preview_reckoned: Vector4 = Vector4(-1.0, 0.0, 0.0, 0.0)
var _falling: float = 0.0
var _body_room: String = ""
var _body_known: bool = false
var _body_cell: Vector3i = Vector3i.ZERO
var _body_frame: StringName = MapLayout.WORLD
var _body_area: String = ""
var _open: Dictionary[String, Vector3i] = {}
var _roofed: Dictionary[String, Vector3i] = {}
var _cells: Dictionary[StringName, Dictionary] = {}
var _cold: Dictionary[StringName, Dictionary] = {}
var _low: Vector3i = Vector3i(1 << 30, 1 << 30, 1 << 30)
var _high: Vector3i = Vector3i(-(1 << 30), -(1 << 30), -(1 << 30))
var _lent: Dictionary[String, PackedFloat64Array] = {}
var _oldest_trusted: float = -1.0
var _lying: Dictionary[String, float] = {}
var _damp: Dictionary[String, bool] = {}

func _init(matcher: MapMatch = null) -> void:
	if matcher != null:
		map_match = matcher

func bind(map_window: MapWindow, weather_state: WeatherState, map_lighting: MapLighting) -> void:
	window = map_window
	weather = weather_state
	lighting = map_lighting
	if weather != null and not weather.ground_changed.is_connected(on_ground):
		weather.ground_changed.connect(on_ground)

func set_catalogue(map_catalogue: MapCatalogue) -> void:
	catalogue = map_catalogue
	observed.clear()
	wet.clear()
	believed.clear()
	shown.clear()
	_seen.clear()
	_climate.clear()
	_lying.clear()
	_land_kept = false
	_stale = true
	_map_stale = true

func forget() -> void:
	observed.clear()
	wet.clear()
	_stale = true

func on_ground(fields: Dictionary) -> void:
	var id: String = ""
	if fields.get("room") is Dictionary:
		id = map_match.resolve_room(catalogue, fields["room"])
	if id.is_empty():
		id = body_room
	if id.is_empty() or catalogue == null or not catalogue.room_table.has(id):
		return
	var report: Dictionary = observed.get(id, {}).duplicate()
	var said: bool = false
	for part: Array in [["snow", SNOW_LEVELS], ["frost", FROST_LEVELS], ["ice", ICE_LEVELS]]:
		var level: String = str(fields.get(part[0], "unknown"))
		var levels: Dictionary = part[1]
		if levels.has(level):
			report[part[0]] = float(levels[level])
			said = true
	if not said:
		return
	report["at"] = _time
	report["cell"] = catalogue.layout.cell_of(id)
	report["frame"] = catalogue.layout.frame_of(id)
	report["area"] = catalogue.field(id, "area", "")
	observed[id] = report
	_told = true
	changed.emit()

func set_preview(cover: Vector4, choice: StringName = &"") -> void:
	preview_choice = choice
	preview = Vector4(maxf(cover.x, 0.0), cover.y, cover.z, cover.w)
	_look = true
	changed.emit()

func stop_preview() -> void:
	preview_choice = &""
	preview = Vector4(-1.0, 0.0, 0.0, 0.0)
	_look = true
	changed.emit()

func previewing() -> bool:
	return preview.x >= 0.0

func _process(delta: float) -> void:
	FrameBudget.begin(&"cover")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	delta = maxf(delta, 0.0)
	_time += delta
	_pending += delta
	if window != null and (window.active_frame != _reckoned_frame or window.drawn_storey != _reckoned_storey):
		_reckoned_frame = window.active_frame
		_reckoned_storey = window.drawn_storey
		_refresh_left = 0.0
	if _pending < TICK and not _stale and not _told and not _look:
		return
	var step: float = _pending
	_pending = 0.0
	soak(step)
	_refresh_left -= step
	if _stale or _told or _look or _refresh_left <= 0.0:
		follow_inputs()
	ease_floors(step)

func soak(delta: float) -> void:
	var previewed: bool = weather != null and weather.previewing()
	if previewed and not _weather_previewed:
		_wet_before = wet.duplicate()
	elif not previewed and _weather_previewed:
		wet = _wet_before
		_wet_before = {}
		_look = true
	_weather_previewed = previewed
	var raining: float = 0.0
	if lighting != null and weather != null and weather.known and weather.exposed and lighting.sky == BakedRooms.OPEN:
		raining = float(lighting.mix.get("rain", 0.0)) * (1.0 - float(lighting.mix.get("blizzard", 0.0)))
	var soaked: Dictionary = {}
	if raining > 0.05 and catalogue != null and catalogue.room_table.has(body_room) and window != null:
		var centre: Vector3i = catalogue.layout.cell_of(body_room)
		for id: String in window.views:
			var at: Vector3i = catalogue.layout.cell_of(id)
			if at.z != centre.z or maxi(absi(at.x - centre.x), absi(at.y - centre.y)) > WET_REACH:
				continue
			soaked[id] = true
			wet[id] = minf(float(wet.get(id, 0.0)) + delta * raining / SOAK_SECONDS, 1.0)
	for id: String in wet.keys():
		if soaked.has(id): continue
		var left: float = float(wet[id]) - delta / DRY_SECONDS
		if left <= 0.0:
			wet.erase(id)
		else:
			wet[id] = left

func follow_inputs() -> void:
	_refresh_left = REFRESH
	_look = false
	for id: String in _unlaid:
		_moving[id] = true
	_unlaid.clear()
	if _stale or window == null or catalogue == null or land_changed():
		reckon()
		return
	var falling: float = falling_snow()
	var relend: bool = _told or (_oldest_trusted >= 0.0 and trust(_oldest_trusted) < 1.0)
	_told = false
	if preview != _preview_reckoned or falling != _falling or (falling > 0.0 and body_room != _body_room):
		if relend:
			lend()
		believe_all()
		return
	if not relend and wet.is_empty() and _damp.is_empty():
		return
	var touched: Dictionary[String, bool] = {}
	if relend:
		for id: String in _lent:
			touched[id] = true
		lend()
		for id: String in _lent:
			touched[id] = true
	for id: String in _damp:
		touched[id] = true
	for id: String in wet:
		touched[id] = true
	take_body()
	for id: String in touched:
		believe_again(id)

func reckon() -> void:
	_stale = false
	_told = false
	_look = false
	_refresh_left = REFRESH
	if window == null:
		climatic = {}
		believed.clear()
		roof_believed.clear()
		return
	if catalogue != null:
		survey()
		lend()
	believe_all()

func land_changed() -> bool:
	return window.views_serial != _views_reckoned or rules_changed()

func rules_changed() -> bool:
	var layout: MapLayout = catalogue.layout
	return layout.version != _layout_reckoned or window.overlay != _overlay_reckoned or season_now() != _season_reckoned \
		or not is_same(layout.grounds, _grounds_reckoned) or layout.ground_rows != _rows_reckoned

func season_now() -> String:
	return lighting.clock.season if lighting != null and lighting.clock != null else ""

func believe_all() -> void:
	var climatic_before: Dictionary[String, bool] = climatic
	climatic = {}
	believed.clear()
	roof_believed.clear()
	_damp.clear()
	if catalogue != null:
		take_body()
		for id: String in _open:
			believe_open(id, _open[id])
		for id: String in _roofed:
			believe_roofed(id, _roofed[id])
	if climatic != climatic_before:
		_map_stale = true
	unsettle(shown, believed)
	unsettle(roof_shown, roof_believed)

func believe_again(id: String) -> void:
	var was_climatic: bool = climatic.has(id)
	believed.erase(id)
	roof_believed.erase(id)
	climatic.erase(id)
	_damp.erase(id)
	if _open.has(id):
		believe_open(id, _open[id])
	elif _roofed.has(id):
		believe_roofed(id, _roofed[id])
	if climatic.has(id) != was_climatic:
		_map_stale = true
	var floor_wanted: Vector4 = believed.get(id, Vector4.ZERO)
	var floor_held: Vector4 = shown.get(id, Vector4.ZERO)
	var roof_wanted: float = roof_believed.get(id, 0.0)
	var roof_held: float = roof_shown.get(id, 0.0)
	if floor_wanted != floor_held or roof_wanted != roof_held:
		_moving[id] = true

func unsettle(held: Dictionary, wanted: Dictionary) -> void:
	for id: String in held.keys():
		if window.views.get(id) == null:
			held.erase(id)
			_map_stale = true
		elif not wanted.has(id) or held[id] != wanted[id]:
			_moving[id] = true
	for id: String in wanted:
		if not held.has(id):
			_moving[id] = true

func survey() -> void:
	surveys += 1
	var layout: MapLayout = catalogue.layout
	var kept: bool = _land_kept and not rules_changed()
	_views_reckoned = window.views_serial
	_layout_reckoned = layout.version
	_overlay_reckoned = window.overlay
	_grounds_reckoned = layout.grounds
	_rows_reckoned = layout.ground_rows
	_season_reckoned = season_now()
	_land_kept = true
	var cold_before: Dictionary[StringName, Dictionary] = _cold
	var lying: Dictionary[String, float] = {}
	var seen: Dictionary[String, int] = {}
	_open = {}
	_roofed = {}
	_cells = {}
	_cold = {}
	_low = Vector3i(1 << 30, 1 << 30, 1 << 30)
	_high = -_low
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view == null:
			continue
		seen[id] = view.get_instance_id()
		var same_view: bool = _seen.get(id, 0) == seen[id]
		if not same_view:
			take_up(id, view)
		if view.sky != BakedRooms.OPEN and view.sky != BakedRooms.ROOFED:
			continue
		var cell: Vector3i = layout.cell_of(id)
		if view.sky == BakedRooms.OPEN:
			_open[id] = cell
		else:
			_roofed[id] = cell
		var frame: StringName = layout.frame_of(id)
		if not _cells.has(frame):
			_cells[frame] = {}
			_cold[frame] = {}
		_cells[frame][cell] = id
		if climate_snow(id) > 0.0:
			_cold[frame][cell] = id
		if kept and same_view and _lying.has(id):
			lying[id] = _lying[id]
		_low = Vector3i(mini(_low.x, cell.x), mini(_low.y, cell.y), mini(_low.z, cell.z))
		_high = Vector3i(maxi(_high.x, cell.x), maxi(_high.y, cell.y), maxi(_high.z, cell.z))
	_seen = seen
	_lying = lying
	if kept:
		forget_round(cold_before, _cold)
		forget_round(_cold, cold_before)

func forget_round(rooms: Dictionary[StringName, Dictionary], others: Dictionary[StringName, Dictionary]) -> void:
	for frame: StringName in rooms:
		var here: Dictionary = rooms[frame]
		var there: Dictionary = others.get(frame, NO_ROOMS)
		var built: Dictionary = _cells.get(frame, NO_ROOMS)
		for cell: Vector3i in here:
			if there.get(cell, "") == here[cell]:
				continue
			for dx: int in range(-SPREAD, SPREAD + 1):
				for dy: int in range(-SPREAD, SPREAD + 1):
					var near: String = built.get(cell + Vector3i(dx, dy, 0), "")
					if not near.is_empty():
						_lying.erase(near)

func lend() -> void:
	lendings += 1
	_lent = {}
	_oldest_trusted = -1.0
	var parts: Array[String] = ["snow", "frost", "ice"]
	var reach := Vector3i(SPREAD, SPREAD, 1)
	for from: String in observed:
		var report: Dictionary = observed[from]
		var cell: Vector3i = report["cell"]
		if cell.x < _low.x - reach.x or cell.y < _low.y - reach.y or cell.x > _high.x + reach.x or cell.y > _high.y + reach.y:
			continue
		var at: float = report["at"]
		var trusted: float = trust(at)
		if trusted <= 0.0:
			continue
		if _oldest_trusted < 0.0 or at < _oldest_trusted:
			_oldest_trusted = at
		var built: Dictionary = _cells.get(StringName(report.get("frame", MapLayout.WORLD)), NO_ROOMS)
		for dx: int in range(-SPREAD, SPREAD + 1):
			for dy: int in range(-SPREAD, SPREAD + 1):
				for dz: int in range(-1, 2):
					var to: String = built.get(cell + Vector3i(dx, dy, dz), "")
					if to.is_empty():
						continue
					var distance: int = maxi(maxi(absi(dx), absi(dy)), absi(dz))
					var weight: float = trusted
					if distance > 0:
						weight *= clampf(1.0 - float(distance - 1) / float(SPREAD), 0.0, 1.0)
						if catalogue.field(to, "area", "") != str(report["area"]): weight *= OTHER_AREA
					if weight <= 0.0:
						continue
					var entry: PackedFloat64Array = []
					if _lent.has(to):
						entry = _lent[to]
					else:
						entry.resize(6)
						entry.fill(0.0)
					for index: int in range(parts.size()):
						if not report.has(parts[index]): continue
						var own: bool = distance == 0
						var held: float = entry[3 + index]
						if own: weight = maxf(weight, 2.0)
						if weight > held:
							var said: float = report[parts[index]]
							entry[index] = said * minf(weight, 1.0) if not own else said * trusted
							entry[3 + index] = weight
					_lent[to] = entry

func take_body() -> void:
	_falling = falling_snow()
	_preview_reckoned = preview
	_body_room = body_room
	_body_known = catalogue.room_table.has(body_room)
	_body_cell = catalogue.layout.cell_of(body_room) if _body_known else Vector3i(1 << 30, 0, 0)
	_body_frame = catalogue.layout.frame_of(body_room) if _body_known else MapLayout.WORLD
	_body_area = catalogue.field(body_room, "area", "") if _body_known else ""

func believe_open(id: String, cell: Vector3i) -> void:
	if previewing():
		believed[id] = preview
		return
	var cover := Vector4.ZERO
	var reported: float = 0.0
	if _lent.has(id):
		var entry: PackedFloat64Array = _lent[id]
		cover = Vector4(entry[0], entry[1], entry[2], 0.0)
		reported = entry[3]
	if reported <= 0.0:
		var unreported: float = unreported_snow(id, cell)
		if unreported > cover.x and unreported > _falling * FALLING_SNOW:
			climatic[id] = true
		cover.x = maxf(cover.x, unreported)
	cover.w = float(wet.get(id, 0.0))
	if cover.w > 0.0:
		_damp[id] = true
	if cover.length_squared() > 0.0:
		believed[id] = cover

func believe_roofed(id: String, cell: Vector3i) -> void:
	if previewing():
		roof_believed[id] = preview.x
		return
	var snow: float = 0.0
	var reported: float = 0.0
	if _lent.has(id):
		var entry: PackedFloat64Array = _lent[id]
		snow = entry[0]
		reported = entry[3]
	if reported <= 0.0:
		snow = maxf(snow, unreported_snow(id, cell))
	if snow > 0.0:
		roof_believed[id] = snow

func unreported_snow(id: String, cell: Vector3i) -> float:
	var frame: StringName = catalogue.layout.frame_of(id)
	var snow: float = lying_snow(id, cell, frame)
	if _falling > 0.0 and _body_known and frame == _body_frame and absi(cell.z - _body_cell.z) <= 1 \
			and (maxi(absi(cell.x - _body_cell.x), absi(cell.y - _body_cell.y)) <= SPREAD or catalogue.field(id, "area", "") == _body_area):
		snow = maxf(snow, _falling * FALLING_SNOW)
	return snow

func lying_snow(id: String, cell: Vector3i, frame: StringName) -> float:
	if _lying.has(id):
		return _lying[id]
	var snow: float = climate_snow(id)
	var around: Dictionary = _cold.get(frame, NO_ROOMS)
	if not around.is_empty():
		var area: String = catalogue.field(id, "area", "")
		for dx: int in range(-SPREAD, SPREAD + 1):
			for dy: int in range(-SPREAD, SPREAD + 1):
				var other: String = around.get(cell + Vector3i(dx, dy, 0), "")
				if other.is_empty() or other == id:
					continue
				var cold: float = climate_snow(other)
				if cold <= snow:
					continue
				var weight: float = clampf(1.0 - float(maxi(absi(dx), absi(dy)) - 1) / float(SPREAD), 0.0, 1.0)
				if catalogue.field(other, "area", "") != area:
					weight *= OTHER_AREA
				snow = maxf(snow, cold * weight)
	if snow > 0.0:
		snow *= lying_share(id)
	_lying[id] = snow
	return snow

func climate_snow(id: String) -> float:
	if window == null or window.overlay == null or catalogue == null:
		return 0.0
	var cold: float = float(_climate.get(id, -1.0))
	if cold < 0.0:
		cold = clampf(float(window.overlay.resolve(catalogue, id).get("snow", 0.0)), 0.0, 1.0)
		_climate[id] = cold
	if cold <= 0.0:
		return 0.0
	var season: String = lighting.clock.season if lighting != null and lighting.clock != null else ""
	return cold * float(SEASON_SNOW.get(season, SEASON_UNKNOWN))

var _climate: Dictionary = {}

func lying_share(id: String) -> float:
	var words: Variant = window.overlay.resolve(catalogue, id).get("ground_cover") if window != null and window.overlay != null else null
	if words is Dictionary and str((words as Dictionary).get("family", "")) == SNOW_WORDS:
		return 1.0
	if catalogue.layout.ground == null:
		return 0.0
	return smoothstep(HIGH_TOPS.x, HIGH_TOPS.y,
		catalogue.layout.cell_of(id).z * Grid.LEVEL_HEIGHT + catalogue.layout.ground.room_floor(id))

static func land_snow(snow: float, climate: bool) -> float:
	return CLIMATE_BASE + snow * WEATHER_TOP if climate else snow * WEATHER_TOP

static func snow_of_land(stored: float) -> float:
	return clampf((stored - CLIMATE_BASE if stored >= 0.5 else stored) / WEATHER_TOP, 0.0, 1.0)

func falling_snow() -> float:
	if lighting == null or weather == null or not weather.known or not weather.exposed or lighting.sky != BakedRooms.OPEN:
		return 0.0
	return clampf(maxf(float(lighting.mix.get("snow", 0.0)), float(lighting.mix.get("blizzard", 0.0))), 0.0, 1.0)

func estimate(id: String) -> Vector4:
	return believed.get(id, Vector4.ZERO)

func trust(at: float) -> float:
	var age: float = _time - at
	return 1.0 - clampf((age - TRUSTED_SECONDS) / FORGET_SECONDS, 0.0, 1.0)

func take_up(id: String, view: MapRoomView) -> void:
	_moving[id] = true
	var material: ShaderMaterial = floor_material(view)
	if material != null:
		var applied: Variant = material.get_shader_parameter("cover")
		var lying: Vector4 = applied if applied is Vector4 else Vector4.ZERO
		if lying != shown.get(id, Vector4.ZERO):
			_map_stale = true
		if lying != Vector4.ZERO:
			shown[id] = lying
		else:
			shown.erase(id)
	var sheet: ShaderMaterial = sheet_material(view)
	if sheet != null and sheet.get_shader_parameter("cover") != shown.get(id, Vector4.ZERO):
		sheet.set_shader_parameter("cover", shown.get(id, Vector4.ZERO))

func ease_floors(delta: float) -> void:
	if window == null:
		return
	var rate: float = RESPONSE * (4.0 if previewing() else 1.0)
	var weight: float = clampf(1.0 - exp(-rate * delta), 0.0, 1.0)
	for id: String in _moving.keys():
		var view: MapRoomView = window.views.get(id)
		if view == null:
			_moving.erase(id)
			continue
		var roof_target: float = roof_believed.get(id, 0.0)
		var roof_now: float = roof_shown.get(id, 0.0)
		var roof: float = lerpf(roof_now, roof_target, weight)
		if absf(roof - roof_target) < 0.004:
			roof = roof_target
		if roof != roof_now:
			_map_stale = true
			if roof > 0.0:
				roof_shown[id] = roof
			else:
				roof_shown.erase(id)
		var material: ShaderMaterial = floor_material(view)
		var now: Vector4 = shown.get(id, Vector4.ZERO)
		var target := Vector4.ZERO
		var next := Vector4.ZERO
		if material != null or view.floor_laid or land_holds(id):
			target = believed.get(id, Vector4.ZERO)
			next = now.lerp(target, weight)
			if (next - target).length() < 0.004:
				next = target
		if next != now:
			_map_stale = true
			if material != null:
				material.set_shader_parameter("cover", next)
			var sheet: ShaderMaterial = sheet_material(view)
			if sheet != null:
				sheet.set_shader_parameter("cover", next)
			if next != Vector4.ZERO:
				shown[id] = next
			else:
				shown.erase(id)
		if roof == roof_target and next == target:
			_moving.erase(id)
			var wanted: Vector4 = believed.get(id, Vector4.ZERO)
			if wanted != target:
				_unlaid[id] = true
	publish_map()

func publish_map() -> void:
	var centre := Vector3i.ZERO
	var known: bool = catalogue != null and catalogue.room_table.has(body_room)
	if known:
		centre = catalogue.layout.cell_of(body_room)
	if not _map_stale and centre == map_centre and known == _map_known and _map_texture != null:
		return
	_map_stale = false
	_map_known = known
	_map_image.fill(Color(0.0, 0.5, 0.0, 0.0))
	_land_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var nearest: Dictionary = {}
	if known:
		for id: String in shown:
			if not land_holds(id):
				continue
			var cell: Vector3i = catalogue.layout.cell_of(id)
			var at := Vector2i(cell.x - centre.x + MAP_SIZE / 2, centre.y - cell.y + MAP_SIZE / 2)
			if at.x < 0 or at.y < 0 or at.x >= MAP_SIZE or at.y >= MAP_SIZE:
				continue
			var cover: Vector4 = (shown[id] as Vector4).clamp(Vector4.ZERO, Vector4.ONE)
			_land_image.set_pixel(at.x, at.y, Color(land_snow(cover.x, climatic.has(id)), cover.y, cover.z, cover.w))
		var body_floor: float = catalogue.layout.ground.room_floor(body_room)
		var snowy: Dictionary = {}
		for id: String in shown:
			snowy[id] = [(shown[id] as Vector4).x, 0.0]
		for id: String in roof_shown:
			if not snowy.has(id): snowy[id] = [float(roof_shown[id]), 1.0]
		for id: String in snowy:
			var cell: Vector3i = catalogue.layout.cell_of(id)
			var at := Vector2i(cell.x - centre.x + MAP_SIZE / 2, centre.y - cell.y + MAP_SIZE / 2)
			if at.x < 0 or at.y < 0 or at.x >= MAP_SIZE or at.y >= MAP_SIZE:
				continue
			var storey: int = clampi(cell.z - centre.z, -4, 4)
			if nearest.has(at) and absi(int(nearest[at])) <= absi(storey):
				continue
			nearest[at] = storey
			var snow: float = clampf(float(snowy[id][0]) * PROP_SHARE, 0.0, 1.0)
			var rise: float = (cell.z - centre.z) * Grid.LEVEL_HEIGHT + catalogue.layout.ground.room_floor(id) - body_floor
			_map_image.set_pixel(at.x, at.y, Color(snow, clampf((rise + COVER_REACH) / (2.0 * COVER_REACH), 0.0, 1.0),
				float(snowy[id][1]), clampf(float(snowy[id][0]), 0.0, 1.0)))
	map_centre = centre
	var placed: Vector3i = centre - (window.origin if window != null else Vector3i.ZERO)
	map_origin = Vector2((placed.x - MAP_SIZE / 2) * Grid.SIZE - Grid.SIZE / 2.0,
		(-placed.y - MAP_SIZE / 2) * Grid.SIZE - Grid.SIZE / 2.0)
	if _map_texture == null:
		_map_texture = ImageTexture.create_from_image(_map_image)
		RenderingServer.global_shader_parameter_set("cover_map", _map_texture)
	else:
		_map_texture.update(_map_image)
	if _land_texture == null:
		_land_texture = ImageTexture.create_from_image(_land_image)
		RenderingServer.global_shader_parameter_set("cover_land", _land_texture)
	else:
		_land_texture.update(_land_image)
	RenderingServer.global_shader_parameter_set("cover_origin", map_origin)
	RenderingServer.global_shader_parameter_set("cover_cell", Grid.SIZE)
	RenderingServer.global_shader_parameter_set("cover_level", placed.z * Grid.LEVEL_HEIGHT
		+ (catalogue.layout.ground.room_floor(body_room) if known else 0.0))
	RenderingServer.global_shader_parameter_set("cover_strength", 1.0 if known else 0.0)

func roof_only(id: String) -> bool:
	return map_texel(id).b > 0.5

func prop_snow(id: String) -> float:
	return map_texel(id).r

func roof_snow(id: String) -> float:
	return map_texel(id).a

func map_texel(id: String) -> Color:
	var at: Vector2i = texel_of(id)
	return _map_image.get_pixel(at.x, at.y) if at.x >= 0 else Color(0.0, 0.5, 0.0, 0.0)

func land_cover(id: String) -> Vector4:
	var at: Vector2i = texel_of(id)
	if at.x < 0:
		return Vector4.ZERO
	var texel: Color = _land_image.get_pixel(at.x, at.y)
	return Vector4(snow_of_land(texel.r), texel.g, texel.b, texel.a)

func texel_of(id: String) -> Vector2i:
	if catalogue == null or not catalogue.room_table.has(id):
		return Vector2i(-1, -1)
	var cell: Vector3i = catalogue.layout.cell_of(id)
	var at := Vector2i(cell.x - map_centre.x + MAP_SIZE / 2, map_centre.y - cell.y + MAP_SIZE / 2)
	if at.x < 0 or at.y < 0 or at.x >= MAP_SIZE or at.y >= MAP_SIZE:
		return Vector2i(-1, -1)
	return at

func land_holds(id: String) -> bool:
	return catalogue != null and catalogue.layout != null and catalogue.layout.ground != null \
		and catalogue.layout.ground.land_holds(id)

static func floor_material(view: MapRoomView) -> ShaderMaterial:
	if view == null or int(view.floor_inputs.get("terrain_type", 0)) == FloorSlots.UNDERWATER:
		return null
	return RoomAttach.floor_material(view)

static func sheet_material(view: MapRoomView) -> ShaderMaterial:
	if view == null or not int(view.floor_inputs.get("terrain_type", 0)) in FloorSlots.WATER_TYPES:
		return null
	var sheet: MeshInstance3D = MapTerrain.sheet_of(view)
	return PieceSurfaces.own_override(sheet) as ShaderMaterial if sheet != null else null

func describe(id: String) -> String:
	var cover: Vector4 = believed.get(id, Vector4.ZERO)
	var parts: PackedStringArray = []
	if cover.x > 0.6: parts.append("deep snow" if cover.x > 0.9 else "snow")
	elif cover.x > 0.05: parts.append("some snow")
	if cover.y > 0.05: parts.append("frost")
	if cover.z > 0.05: parts.append("ice")
	if cover.w > 0.2: parts.append("wet")
	return ", ".join(parts)
