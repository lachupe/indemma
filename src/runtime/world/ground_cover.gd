class_name GroundCover
extends Node

# What lies on the ground: snow, frost, ice on the water, and the wet of rain.
#
# MUME says what lies where the character stands, and only there: each room display says how
# much snow lies in it, how frosty the ground is, how thick the ice on its water, and MMapper
# publishes that as MMapper.Weather.Ground, naming the room. A room it said nothing about is
# not known, but weather belongs to a zone, and the rooms round one that was snowy are likely
# snowy too; so what was seen in a room is lent to the rooms near it, less the further they
# are, and less across a change of area. What MUME said about the room itself always wins,
# and an old report fades after a while rather than lying there for ever.
#
# Wet ground MUME does not report, but its rain does -- "forming puddles in the streets", "the
# flat ground is covered in puddles" -- so rain where the body is soaks the rooms round it over
# most of a minute, and they dry over some minutes once it stops.
#
# Only rooms under the open sky are covered. Each room's floor takes the result as its
# terrain shader's `cover`, eased, so snow settles and thaws rather than appearing. A room the land
# holds (GroundHeight.land_holds()) lays no floor of its own: the land draws its ground, and takes its
# cover, eased alike, from a second map of the rooms round the body (cover_land, below), laid as a
# floor lays its `cover` (ground_cover.gdshaderinc).
#
# What stands in a snowy room takes a little of its snow: the palette shader, which draws every
# tree, rock, wall and roof, dusts whatever faces the sky. Those materials are shared between
# rooms, so the rooms' snow goes to it as a small map of the rooms round the body, one texel a
# room, in global shader parameters (cover_map and the rest, declared in project.godot). The land's
# cover_land is laid out as that map is, one texel a room, and holds only the rooms the land holds.

signal changed

## How far above or below the body's floor the cover map can say a room's floor stands, in world
## units, at half a unit a step: storeys, raised rooms and the land under the rooms (the world
## surface). palette.gdshaderinc reads it back with the same reach.
const COVER_REACH: float = 64.0
## MUME's levels (WeatherLines) as how much of the ground each covers.
const SNOW_LEVELS: Dictionary = {"none": 0.0, "some": 0.4, "lot": 0.75, "deep": 1.0}
const FROST_LEVELS: Dictionary = {"none": 0.0, "slight": 0.3, "frosty": 0.55, "very": 0.8, "frozen": 1.0}
const ICE_LEVELS: Dictionary = {"none": 0.0, "film": 0.3, "some": 0.55, "thick": 0.85, "frozen": 1.0}
## How many rooms round an observed one share what it had: all of it next door, nothing past
## this many.
const SPREAD: int = 3
## A room in another area is only half as likely to share the weather.
const OTHER_AREA: float = 0.5
## Real seconds a report is trusted for, and over which it is then forgotten: a quarter of an
## hour each, most of a MUME day.
const TRUSTED_SECONDS: float = 900.0
const FORGET_SECONDS: float = 900.0
## Rain soaks the rooms within WET_REACH of the body over SOAK_SECONDS, and they dry over
## DRY_SECONDS.
const WET_REACH: int = 2
const SOAK_SECONDS: float = 45.0
const DRY_SECONDS: float = 300.0
## How fast a floor follows what is believed about it, per second.
const RESPONSE: float = 0.6
## How often the floors are brought up to date, in seconds, and how often what is believed is
## worked out again when nothing new was reported.
const TICK: float = 0.25
const REFRESH: float = 2.0
## How much of a room's snow lies on what stands in it: a dusting, not a coat. Deep snow on the
## ground covers about two fifths of what faces the sky; some snow leaves a few patches. Seen
## off-screen, half left the roofs looking painted.
const PROP_SHARE: float = 0.4
## The cover map's width, in rooms: wider than the window of rooms built in detail.
const MAP_SIZE: int = 40
## Where MUME has said nothing about a room, what is believed of its snow before any report (climate_snow()): its
## region's `snow` (data/overlays/regions.json -- the mountains, Angmar), as much of it as the season lays: all in winter,
## half in spring and autumn, a little on the heights in summer, and half while the season is not known. A report round
## it always wins, "none" included, so a clear day MUME describes is clear.
const SEASON_SNOW: Dictionary = {"winter": 1.0, "autumn": 0.5, "spring": 0.5, "summer": 0.15}
const SEASON_UNKNOWN: float = 0.5
## Snow falling where the body stands under the sky (MapLighting's mix, snow or blizzard) settles on the rooms within
## SPREAD of it that MUME has said nothing of, as much as this at its heaviest: "some", about.
const FALLING_SNOW: float = 0.5

var catalogue: MapCatalogue = null
## The resolver of MUME's room ids in the loaded map (SessionReaders.map_match); MapExplorer hands it in.
var map_match: MapMatch = MapMatch.new()
var window: MapWindow = null
var weather: WeatherState = null
var lighting: MapLighting = null
## The room the body is in, which rain soaks.
var body_room: String = ""

## Room id to what MUME last said lay there -- `snow`, `frost`, `ice`, each 0 to 1 or absent
## when it could not say -- and `at`, when, on this node's clock.
var observed: Dictionary = {}
## Room id to how wet it is, 0 to 1.
var wet: Dictionary = {}
## Room id to what is believed to lie there, and to what its floor shows, as Vector4s of
## snow, frost, ice and wet.
var believed: Dictionary = {}
var shown: Dictionary = {}
## Room id to how much snow lies on the roof over a roofed room, lent from the reports round
## it as an open room's ground is, and what the roof shows, eased. Its floor stays bare.
var roof_believed: Dictionary = {}
var roof_shown: Dictionary = {}
## A ground shown everywhere instead, from the Sky menu; x below zero when none is.
var preview: Vector4 = Vector4(-1.0, 0.0, 0.0, 0.0)
## The game's wetness while a weather preview is shown: a previewed rain soaks the ground, so
## the preview looks as the rain would, but what it soaked is handed back with the game.
var _wet_before: Dictionary = {}
var _weather_previewed: bool = false
## The cover map, and what it was last made from, so an unchanged one is not sent again.
var _map_image: Image = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBA8)
var _map_texture: ImageTexture = null
var _map_made_from: int = 0
## The land's map (cover_land): for each room the land holds round the body, what its ground shows -- snow, frost, ice
## and wet, as a floor's `cover` -- laid out as the cover map is.
var _land_image: Image = Image.create(MAP_SIZE, MAP_SIZE, false, Image.FORMAT_RGBA8)
var _land_texture: ImageTexture = null
## Where the map's first texel's corner lies, in world units, and the room it is centred on.
var map_origin: Vector2 = Vector2.ZERO
var map_centre: Vector3i = Vector3i.ZERO
var _time: float = 0.0
var _pending: float = 0.0
var _refresh_left: float = 0.0
var _stale: bool = true
## The frame and storey the window drew when the rooms were last reckoned (advance()).
var _reckoned_frame: StringName = MapLayout.WORLD
var _reckoned_storey: int = 0

func _init(matcher: MapMatch = null) -> void:
	if matcher != null:
		map_match = matcher

func bind(map_window: MapWindow, weather_state: WeatherState, map_lighting: MapLighting) -> void:
	window = map_window
	weather = weather_state
	lighting = map_lighting
	if weather != null and not weather.ground_changed.is_connected(on_ground):
		weather.ground_changed.connect(on_ground)

## A map was loaded: nothing known about the old one's rooms applies.
func set_catalogue(map_catalogue: MapCatalogue) -> void:
	catalogue = map_catalogue
	observed.clear()
	wet.clear()
	believed.clear()
	shown.clear()
	_climate.clear()
	_stale = true

## The link is gone: nothing is observed any more, so nothing is claimed either.
func forget() -> void:
	observed.clear()
	wet.clear()
	_stale = true

## MMapper.Weather.Ground. The room is `room.serverId`, MUME's id, resolved in the loaded map; without
## one, the room the body is in.
func on_ground(fields: Dictionary) -> void:
	var id: String = ""
	if fields.get("room") is Dictionary:
		id = map_match.resolve_room(catalogue, fields["room"])
	if id.is_empty():
		id = body_room
	if id.is_empty() or catalogue == null or not catalogue.rooms.has(id):
		return
	var report: Dictionary = observed.get(id, {}).duplicate()
	var said: bool = false
	for part: Array in [["snow", SNOW_LEVELS], ["frost", FROST_LEVELS], ["ice", ICE_LEVELS]]:
		var level: String = str(fields.get(part[0], "unknown"))
		var levels: Dictionary = part[1]
		# "unknown": dense fog or the dark hid it, which says nothing either way.
		if levels.has(level):
			report[part[0]] = float(levels[level])
			said = true
	if not said:
		return
	report["at"] = _time
	# Where the room stands, in its own frame: what is seen there is lent to rooms of that frame.
	report["cell"] = catalogue.layout.cell_of(id)
	report["frame"] = catalogue.layout.frame_of(id)
	report["area"] = catalogue.field(id, "area", "")
	observed[id] = report
	_stale = true
	changed.emit()

## Shows `cover` -- snow, frost, ice and wet -- on every open room, until stop_preview().
func set_preview(cover: Vector4) -> void:
	preview = Vector4(maxf(cover.x, 0.0), cover.y, cover.z, cover.w)
	_stale = true
	changed.emit()

func stop_preview() -> void:
	preview = Vector4(-1.0, 0.0, 0.0, 0.0)
	_stale = true
	changed.emit()

func previewing() -> bool:
	return preview.x >= 0.0

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"cover")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	advance(delta)

## Moves time on. The floors, the rain and what is believed are only brought up to date every
## TICK, which is often enough for things that take seconds to change.
func advance(delta: float) -> void:
	delta = maxf(delta, 0.0)
	_time += delta
	_pending += delta
	# The window draws another frame or storey since: a frame it kept, shown again as it was (MapWindow.cache), whose
	# rooms have not been reckoned. Nothing is believed of them until they are, and the floors would ease their snow
	# to nothing and back: they are reckoned at the next tick, before the floors are eased again -- not at once, which
	# would be in the step's own frame.
	if window != null and (window.active_frame != _reckoned_frame or window.drawn_storey != _reckoned_storey):
		_reckoned_frame = window.active_frame
		_reckoned_storey = window.drawn_storey
		_refresh_left = 0.0
	if _pending < TICK and not _stale:
		return
	var step: float = _pending
	_pending = 0.0
	soak(step)
	_refresh_left -= step
	if _stale or _refresh_left <= 0.0:
		reckon()
	ease_floors(step)

## Rain where the body is soaks the rooms round it; everything else dries.
func soak(delta: float) -> void:
	var previewed: bool = weather != null and weather.previewing()
	if previewed and not _weather_previewed:
		_wet_before = wet.duplicate()
	elif not previewed and _weather_previewed:
		wet = _wet_before
		_wet_before = {}
		_stale = true
	_weather_previewed = previewed
	var raining: float = 0.0
	if lighting != null and weather != null and weather.known and weather.exposed and lighting.sky == BakedRooms.OPEN:
		raining = float(lighting.mix.get("rain", 0.0)) * (1.0 - float(lighting.mix.get("blizzard", 0.0)))
	var soaked: Dictionary = {}
	if raining > 0.05 and catalogue != null and catalogue.rooms.has(body_room) and window != null:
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

## Works out what lies in every open room built in detail: its own report where MUME gave
## one, else the strongest of what the reports round it lend it, faded with the distance to
## each, across an area's edge, and with the report's age.
func reckon() -> void:
	_stale = false
	_refresh_left = REFRESH
	believed.clear()
	roof_believed.clear()
	if window == null or catalogue == null:
		return
	var open: Dictionary = {}
	var roofed: Dictionary = {}
	# The rooms built, by frame and then by the cell of it they stand in: a report is lent only to
	# rooms of its own frame (MapLayout).
	var cells: Dictionary[StringName, Dictionary] = {}
	var low := Vector3i(1 << 30, 1 << 30, 1 << 30)
	var high := -low
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view == null or not view.sky in [BakedRooms.OPEN, BakedRooms.ROOFED]:
			continue
		var cell: Vector3i = catalogue.layout.cell_of(id)
		if view.sky == BakedRooms.OPEN:
			open[id] = cell
		else:
			roofed[id] = cell
		var frame: StringName = catalogue.layout.frame_of(id)
		if not cells.has(frame):
			cells[frame] = {}
		cells[frame][cell] = id
		low = Vector3i(mini(low.x, cell.x), mini(low.y, cell.y), mini(low.z, cell.z))
		high = Vector3i(maxi(high.x, cell.x), maxi(high.y, cell.y), maxi(high.z, cell.z))
	if previewing():
		for id: String in open:
			believed[id] = preview
		for id: String in roofed:
			roof_believed[id] = preview.x
		return
	# Lent: room id to [snow, frost, ice] values and the weights they came with.
	var lent: Dictionary = {}
	var parts: Array[String] = ["snow", "frost", "ice"]
	var reach := Vector3i(SPREAD, SPREAD, 1)
	for from: String in observed:
		var report: Dictionary = observed[from]
		var cell: Vector3i = report["cell"]
		if cell.x < low.x - reach.x or cell.y < low.y - reach.y or cell.x > high.x + reach.x or cell.y > high.y + reach.y:
			continue
		var trusted: float = trust(float(report["at"]))
		if trusted <= 0.0:
			continue
		var built: Dictionary = cells.get(StringName(report.get("frame", MapLayout.WORLD)), {})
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
					var entry: Array = lent.get(to, [0.0, 0.0, 0.0, 0.0, 0.0, 0.0])
					for index: int in range(parts.size()):
						if not report.has(parts[index]): continue
						# A room's own report outweighs anything lent it.
						var own: bool = distance == 0
						var held: float = entry[3 + index]
						if own: weight = maxf(weight, 2.0)
						if weight > held:
							entry[index] = float(report[parts[index]]) * minf(weight, 1.0) if not own else float(report[parts[index]]) * trusted
							entry[3 + index] = weight
					lent[to] = entry
	# Where no report reaches, the snow the climate and the season lay, and what is falling round the body.
	var falling: float = falling_snow()
	var body: Vector3i = catalogue.layout.cell_of(body_room) if catalogue.rooms.has(body_room) else Vector3i(1 << 30, 0, 0)
	var body_frame: StringName = catalogue.layout.frame_of(body_room) if catalogue.rooms.has(body_room) else MapLayout.WORLD
	for id: String in open:
		var cover := Vector4.ZERO
		if lent.has(id):
			var entry: Array = lent[id]
			cover = Vector4(entry[0], entry[1], entry[2], 0.0)
		if not lent.has(id) or float(lent[id][3]) <= 0.0:
			cover.x = maxf(cover.x, unreported_snow(id, open[id], body, body_frame, falling, cells))
		cover.w = float(wet.get(id, 0.0))
		if cover.length_squared() > 0.0:
			believed[id] = cover
	for id: String in roofed:
		var snow: float = float(lent[id][0]) if lent.has(id) else 0.0
		if not lent.has(id) or float(lent[id][3]) <= 0.0:
			snow = maxf(snow, unreported_snow(id, roofed[id], body, body_frame, falling, cells))
		if snow > 0.0:
			roof_believed[id] = snow

## The snow believed in room `id`, at `cell`, where no report reaches it: its climate's (climate_snow()), lent to the
## rooms round a cold one as a report is -- less the further, and less across an area's edge -- so a cold region's snow
## thins out over a few rooms rather than stopping at a line of cells; or what is falling round the body at `body` if
## that is more and the room is in the body's area or within SPREAD of it, in its frame -- weather belongs to a zone,
## and snow stopping SPREAD rooms out left a ring of white roofs in a brown town. `built` is the rooms built, by frame
## and cell.
func unreported_snow(id: String, cell: Vector3i, body: Vector3i, body_frame: StringName, falling: float,
		built: Dictionary[StringName, Dictionary] = {}) -> float:
	var snow: float = climate_snow(id)
	var frame: StringName = catalogue.layout.frame_of(id)
	var around: Dictionary = built.get(frame, {})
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
	if falling > 0.0 and catalogue.rooms.has(body_room) and frame == body_frame and absi(cell.z - body.z) <= 1 \
			and (maxi(absi(cell.x - body.x), absi(cell.y - body.y)) <= SPREAD or area == catalogue.field(body_room, "area", "")):
		snow = maxf(snow, falling * FALLING_SNOW)
	return snow

## How much snow the climate lays in room `id` this season: its region's `snow` (MapOverlay.FIELDS) times SEASON_SNOW
## for the world clock's season. Nothing without the window's overlay, and nothing in a region without `snow`.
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

## Room id to its region's `snow`, as climate_snow() read it; forgotten with the map.
var _climate: Dictionary = {}

## How hard snow is falling where the body is, 0 to 1: MapLighting's mix, under the open sky and while the weather is
## known.
func falling_snow() -> float:
	if lighting == null or weather == null or not weather.known or not weather.exposed or lighting.sky != BakedRooms.OPEN:
		return 0.0
	return clampf(maxf(float(lighting.mix.get("snow", 0.0)), float(lighting.mix.get("blizzard", 0.0))), 0.0, 1.0)

## What is believed to lie in room `id`, as reckon() last worked it out.
func estimate(id: String) -> Vector4:
	return believed.get(id, Vector4.ZERO)

## How far a report made at `at` is still believed, 1 to 0.
func trust(at: float) -> float:
	var age: float = _time - at
	return 1.0 - clampf((age - TRUSTED_SECONDS) / FORGET_SECONDS, 0.0, 1.0)

## Moves every floor towards what is believed about it, a step at a time. The floor's own
## material says where it stands, so one built or rebuilt since starts from nothing. A room with no floor of its own
## (one the land holds, whose ground the land draws) eases from what it showed the last time, kept in `shown`.
func ease_floors(delta: float) -> void:
	if window == null:
		return
	var rate: float = RESPONSE * (4.0 if previewing() else 1.0)
	var weight: float = clampf(1.0 - exp(-rate * delta), 0.0, 1.0)
	var roofs: Dictionary = {}
	for id: String in window.views:
		var now_roof: float = float(roof_shown.get(id, 0.0))
		var next_roof: float = lerpf(now_roof, float(roof_believed.get(id, 0.0)), weight)
		if absf(next_roof - float(roof_believed.get(id, 0.0))) < 0.004:
			next_roof = float(roof_believed.get(id, 0.0))
		if next_roof > 0.0:
			roofs[id] = next_roof
	roof_shown = roofs
	var before: Dictionary = shown
	shown = {}
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		var material: ShaderMaterial = floor_material(view)
		var now: Vector4 = before.get(id, Vector4.ZERO)
		if material != null:
			var applied: Variant = material.get_shader_parameter("cover")
			now = applied if applied is Vector4 else Vector4.ZERO
		elif view == null or not land_holds(id):
			continue
		var target: Vector4 = believed.get(id, Vector4.ZERO)
		var next: Vector4 = now.lerp(target, weight)
		if (next - target).length() < 0.004:
			next = target
		if material != null and next != now:
			material.set_shader_parameter("cover", next)
		if next.length_squared() > 0.0:
			shown[id] = next
	publish_map()

## Hands the palette shader what the floors now show, as the cover map: for each room round the
## body, a share of its snow and how high its floor stands against the body's (its storey, its
## raising and the land under it, within COVER_REACH) -- and, for a roofed room, the
## snow on its roof, marked for the roof only (blue), so what stands inside stays bare -- and in
## alpha the snow itself, which a roof takes as a coat (roof_snow()). Where
## two rooms share a place on the map, one above the other, the one nearer the body's storey is
## the one mapped.
func publish_map() -> void:
	var centre := Vector3i.ZERO
	var known: bool = catalogue != null and catalogue.rooms.has(body_room)
	if known:
		centre = catalogue.layout.cell_of(body_room)
	var made_from: int = hash([centre, shown, roof_shown, known])
	if made_from == _map_made_from and _map_texture != null:
		return
	_map_made_from = made_from
	_map_image.fill(Color(0.0, 0.5, 0.0, 0.0))
	_land_image.fill(Color(0.0, 0.0, 0.0, 0.0))
	var nearest: Dictionary = {}
	if known:
		# The land's map: the rooms whose ground the land draws, one a column of the world's storey 0 (land_holds()).
		for id: String in shown:
			if not land_holds(id):
				continue
			var cell: Vector3i = catalogue.layout.cell_of(id)
			var at := Vector2i(cell.x - centre.x + MAP_SIZE / 2, centre.y - cell.y + MAP_SIZE / 2)
			if at.x < 0 or at.y < 0 or at.x >= MAP_SIZE or at.y >= MAP_SIZE:
				continue
			var cover: Vector4 = (shown[id] as Vector4).clamp(Vector4.ZERO, Vector4.ONE)
			_land_image.set_pixel(at.x, at.y, Color(cover.x, cover.y, cover.z, cover.w))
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
			# Alpha: the snow itself, not a share of it, for a roof (palette.gdshaderinc, dusting()): a roof takes a coat of
			# what lies round it, where a tree top or a rock takes a dusting.
			_map_image.set_pixel(at.x, at.y, Color(snow, clampf((rise + COVER_REACH) / (2.0 * COVER_REACH), 0.0, 1.0),
				float(snowy[id][1]), clampf(float(snowy[id][0]), 0.0, 1.0)))
	map_centre = centre
	# The texel for the body's room is centred on it, where MapWindow.center() puts the room:
	# the world is laid out from the window's origin, rooms are Grid.SIZE across, and the
	# world's z runs south, against the map's y.
	var placed: Vector3i = centre - (window.origin if window != null else Vector3i.ZERO)
	map_origin = Vector2((placed.x - MAP_SIZE / 2) * Grid.SIZE - Grid.SIZE / 2.0,
		(-placed.y - MAP_SIZE / 2) * Grid.SIZE - Grid.SIZE / 2.0)
	# The texture is handed to the shaders once and then updated in place: setting a texture as a global parameter
	# again, even the same one, makes the renderer set up every material that reads it anew -- every material of
	# every room built, the hidden ones too. At every step, with a thousand rooms kept built beside those drawn
	# (the reach preload, TODO P.13), that was two frames of 60-70 ms of the renderer's own time after each step
	# (tools/reach_probe.gd --ab --trace, off screen: frame setup 7-13 ms, the scene's render 27-30 ms).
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

## Whether the cover map lays room `id`'s snow on its roof only.
func roof_only(id: String) -> bool:
	return map_texel(id).b > 0.5

## How much snow the cover map lays on the props of room `id`, 0 to 1, as the shader reads it.
func prop_snow(id: String) -> float:
	return map_texel(id).r

## How much snow the cover map lays on a roof over room `id`, 0 to 1: all of the room's, not PROP_SHARE of it.
func roof_snow(id: String) -> float:
	return map_texel(id).a

## Room `id`'s texel of the cover map, or nothing where the map does not reach.
func map_texel(id: String) -> Color:
	var at: Vector2i = texel_of(id)
	return _map_image.get_pixel(at.x, at.y) if at.x >= 0 else Color(0.0, 0.5, 0.0, 0.0)

## What the land lays on room `id`'s ground, as the land's map (cover_land) holds it -- snow, frost, ice and wet, 0 to 1
## -- or nothing where the room is not the land's or the map does not reach.
func land_cover(id: String) -> Vector4:
	var at: Vector2i = texel_of(id)
	if at.x < 0:
		return Vector4.ZERO
	var texel: Color = _land_image.get_pixel(at.x, at.y)
	return Vector4(texel.r, texel.g, texel.b, texel.a)

## Room `id`'s texel on the maps, or (-1, -1) where they do not reach.
func texel_of(id: String) -> Vector2i:
	if catalogue == null or not catalogue.rooms.has(id):
		return Vector2i(-1, -1)
	var cell: Vector3i = catalogue.layout.cell_of(id)
	var at := Vector2i(cell.x - map_centre.x + MAP_SIZE / 2, map_centre.y - cell.y + MAP_SIZE / 2)
	if at.x < 0 or at.y < 0 or at.x >= MAP_SIZE or at.y >= MAP_SIZE:
		return Vector2i(-1, -1)
	return at

## Whether the land draws room `id`'s ground and lays its cover (GroundHeight.land_holds()): it lays no floor of its own.
func land_holds(id: String) -> bool:
	return catalogue != null and catalogue.layout != null and catalogue.layout.ground != null \
		and catalogue.layout.ground.land_holds(id)

## The ground's material in a room view, or null.
static func floor_material(view: MapRoomView) -> ShaderMaterial:
	if view == null:
		return null
	var surface: MeshInstance3D = view.get_node_or_null("Ground/TerrainSurface") as MeshInstance3D
	if surface == null:
		return null
	return surface.material_override as ShaderMaterial

## A short account of what lies in room `id`, "some snow, frost", or "". For the editor: play
## has no tooltips for it.
func describe(id: String) -> String:
	var cover: Vector4 = believed.get(id, Vector4.ZERO)
	var parts: PackedStringArray = []
	if cover.x > 0.6: parts.append("deep snow" if cover.x > 0.9 else "snow")
	elif cover.x > 0.05: parts.append("some snow")
	if cover.y > 0.05: parts.append("frost")
	if cover.z > 0.05: parts.append("ice")
	if cover.w > 0.2: parts.append("wet")
	return ", ".join(parts)
