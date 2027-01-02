class_name SkyRule
extends RefCounted


const OPEN: String = "open"
const ROOFED: String = "roofed"
const UNDERGROUND: String = "underground"
const SKIES: Array[String] = [OPEN, ROOFED, UNDERGROUND]
const CAVE_TERRAIN: Array[String] = ["TUNNEL", "CAVERN"]
const WATER_TERRAIN: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]

static func terrain_sky(terrain: String) -> String:
	if terrain in CAVE_TERRAIN:
		return UNDERGROUND
	if terrain == "INDOORS":
		return ROOFED
	return OPEN

static func open_words(said: String) -> bool:
	if WordLists.rx("sky_rule.OVERHEAD").search(said) != null:
		return false
	return WordLists.rx("sky_rule.OPEN_TOP").search(said) != null

const HOUSE_TYPES: String = "res://data/house_kit/house_types.json"
const WAYS: Array[String] = ["north", "east", "south", "west", "up", "down"]
const POCKET_ROOMS: int = 6
const WATER_ROOMS: int = 80

const KEPT: StringName = &"sky"

static func on(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout = null) -> OnLayout:
	var key := PackedInt64Array([overlay.get_instance_id() if overlay != null else 0, layout.get_instance_id() if layout != null else 0, Threads.id()])
	var kept: Variant = catalogue.derived_get(KEPT, key)
	if kept == null:
		kept = catalogue.derived_keep(KEPT, key, OnLayout.new(catalogue, overlay, layout))
	return kept

static func forget(catalogue: MapCatalogue) -> void:
	catalogue.derived_drop(KEPT)
	catalogue.derived_drop(OnLayout.LEADING_IN)

const OUTSIDE: int = 0
const POCKET: int = 1
const ROCK: int = 2

var reads_water: bool = true
var reads_sun: bool = true
var reads_tops: bool = true
var settings: RuleSettings = RuleSettings.new()
var _rock: Dictionary = {}
var _walled: Array[Dictionary] = [{}, {}, {}]
var _sealed: Dictionary = {}
var _water: Dictionary = {}
var _flanked: Dictionary = {}

func forget_pockets() -> void:
	_sealed.clear()
	_water.clear()


func stated_sky(_room: Variant) -> String:
	return ""

func environment(_room: Variant) -> String:
	return ""

func own_stated(_room: Variant, _field: String) -> String:
	return ""

func terrain(_room: Variant) -> String:
	return "FIELD"

func sundeath(_room: Variant) -> String:
	return ""

func deathtrap(_room: Variant) -> bool:
	return false

func words(_room: Variant) -> String:
	return ""

func beside(_room: Variant, _side: int) -> Array:
	return []

func ways(_room: Variant) -> Array:
	return []

func every_way(_room: Variant) -> Array:
	return []

func above(_room: Variant) -> Array:
	return []

func water_ways(_room: Variant) -> Array:
	return []


func sunlit(room: Variant) -> bool:
	return reads_sun and sundeath(room) == "SUNDEATH"

static func open_rooms() -> Dictionary:
	var doc: Variant = JsonFile.fixed(HOUSE_TYPES)
	return TypedRead.dict(TypedRead.dict_of(doc), "open") if doc is Dictionary else {}

static func open_keys() -> String:
	var keys: Array = open_rooms().keys()
	keys.sort()
	return ",".join(PackedStringArray(keys))

func open_by_hand(_room: Variant) -> bool:
	return false

func sky_said(room: Variant) -> String:
	return own_stated(room, "sky") if sunlit(room) else stated_sky(room)

func environment_said(room: Variant) -> String:
	return own_stated(room, "environment") if sunlit(room) else environment(room)

func open_top(room: Variant) -> bool:
	return reads_tops and above(room).is_empty() and open_words(words(room))

func look_sky(room: Variant) -> String:
	if open_by_hand(room):
		return OPEN
	var look: String = own_stated(room, "look_sky")
	if look in SKIES:
		if sunlit(room):
			return OPEN
		if not (look == OPEN and sundeath(room) == "NO_SUNDEATH"):
			return look
	return sky(room)

func sky(room: Variant) -> String:
	if open_by_hand(room):
		return OPEN
	var stated: String = sky_said(room)
	if stated in SKIES:
		return stated
	if sunlit(room) and environment_said(room) != "interior":
		return OPEN
	var ground: String = terrain(room)
	if ground == "INDOORS" and deathtrap(room):
		return deathtrap_sky(room)
	if ground in CAVE_TERRAIN:
		return UNDERGROUND
	if Vocab.has_terrain("town", ground):
		if under_rock(room) or enclosed_by_rock(room):
			return UNDERGROUND
		if roofed_words(room):
			return ROOFED
	if built_indoor(room):
		return ROOFED
	if Vocab.has_terrain("town", ground) and sealed_by_rock(room):
		return UNDERGROUND
	if reads_water and ground in WATER_TERRAIN and sunless_water(room):
		return UNDERGROUND
	return OPEN

func deathtrap_sky(room: Variant) -> String:
	if sunlit(room):
		return OPEN
	if under_rock(room):
		return UNDERGROUND
	var counts: Dictionary[String, int] = {}
	for other: Variant in every_way(room):
		if other != room and not deathtrap(other):
			var over: String = sky(other)
			counts[over] = counts.get(over, 0) + 1
	var best: String = OPEN
	for kind: String in [UNDERGROUND, ROOFED]:
		if counts.get(kind, 0) > counts.get(best, 0):
			best = kind
	return best

func indoor(room: Variant) -> bool:
	return inside_of(room, true)

func built_indoor(room: Variant) -> bool:
	return inside_of(room, false)

func inside_of(room: Variant, with_rock: bool) -> bool:
	if open_by_hand(room):
		return false
	var ground: String = terrain(room)
	var inside: bool = Vocab.has_terrain("indoor", ground) or (ground == "CITY" and sundeath(room) == "NO_SUNDEATH")
	if inside and not sky_said(room) in SKIES and environment_said(room).is_empty() and open_top(room):
		inside = false
	if ground == "INDOORS" and deathtrap(room):
		inside = deathtrap_sky(room) != OPEN
	elif with_rock and not inside and not sunlit(room) and rock_over(room):
		inside = true
	if sunlit(room):
		inside = false
	var said: String = environment_said(room)
	return inside if said.is_empty() else said == "interior"

func rock_over(room: Variant) -> bool:
	var stated: String = sky_said(room)
	if stated in SKIES:
		return stated == UNDERGROUND
	var ground: String = terrain(room)
	if Vocab.has_terrain("town", ground):
		return under_rock(room) or enclosed_by_rock(room) or sealed_by_rock(room)
	return reads_water and ground in WATER_TERRAIN and sunless_water(room)

func under_rock(room: Variant) -> bool:
	return settings.regex("under_rock_words").search(words(room)) != null or flanked_by_rock(room)

func roofed_words(room: Variant) -> bool:
	return settings.regex("roofed_words").search(words(room)) != null or flanked_by_rock(room)

func flanked_by_rock(room: Variant) -> bool:
	if beside_moved():
		_flanked.clear()
	if _flanked.has(room):
		return _flanked[room]
	var rock: int = 0
	for side: int in range(4):
		for other: Variant in beside(room, side):
			if terrain(other) in CAVE_TERRAIN:
				rock += 1
				break
	_flanked[room] = rock >= 2
	return rock >= 2

func beside_moved() -> bool:
	return false

func rock_of(room: Variant) -> bool:
	if _rock.has(room):
		return _rock[room]
	var ground: String = terrain(room)
	var found: bool = not sunlit(room) and (ground in CAVE_TERRAIN or (Vocab.has_terrain("town", ground) and under_rock(room)))
	_rock[room] = found
	return found

func enclosed_by_rock(room: Variant, depth: int = 2) -> bool:
	var kept: Dictionary = _walled[clampi(depth, 0, 2)]
	if kept.has(room):
		return kept[room]
	var found: bool = false
	if Vocab.has_terrain("town", terrain(room)) and sundeath(room) != "SUNDEATH":
		var rock: int = 0
		var ground: int = 0
		var seen: Dictionary = {}
		for other: Variant in ways(room):
			if seen.has(other) or other == room:
				continue
			seen[other] = true
			if rock_of(other) or (depth > 1 and enclosed_by_rock(other, depth - 1)):
				rock += 1
			elif not Vocab.has_terrain("town", terrain(other)):
				ground += 1
		found = rock >= 2 and rock > ground
	kept[room] = found
	return found

func pocket_side(room: Variant) -> int:
	var said: String = sky_said(room)
	if said == UNDERGROUND:
		return ROCK
	if said == OPEN:
		return OUTSIDE
	if said.is_empty() and (rock_of(room) or enclosed_by_rock(room)):
		return ROCK
	if Vocab.has_terrain("town", terrain(room)) and sundeath(room) != "SUNDEATH":
		return POCKET
	return OUTSIDE

func sealed_by_rock(room: Variant) -> bool:
	if not _sealed.has(room):
		_sealed[room] = search_pocket(room)
	return _sealed[room]

func search_pocket(room: Variant) -> bool:
	if pocket_side(room) != POCKET:
		return false
	var group: int = 1
	var queue: Array = [room]
	var seen: Dictionary = {room: true}
	var rock: int = 0
	var head: int = 0
	while head < queue.size():
		var at: Variant = queue[head]
		head += 1
		for other: Variant in ways(at):
			if seen.has(other):
				continue
			seen[other] = true
			match pocket_side(other):
				ROCK:
					rock += 1
				POCKET:
					group += 1
					if group > POCKET_ROOMS:
						return false
					queue.append(other)
				_:
					return false
	return rock > 0

func sunless_water(room: Variant) -> bool:
	if _water.has(room):
		return _water[room]
	_water[room] = false
	var body: Array = [room]
	var queue: Array = [room]
	var seen: Dictionary = {room: true}
	var rock: int = 0
	var ground: int = 0
	var sunlit: bool = water_says(room) < 0
	var head: int = 0
	while head < queue.size():
		var at: Variant = queue[head]
		head += 1
		for other: Variant in water_ways(at):
			if seen.has(other):
				continue
			seen[other] = true
			var said: String = sky_said(other)
			if terrain(other) in WATER_TERRAIN and said.is_empty():
				body.append(other)
				queue.append(other)
				sunlit = sunlit or water_says(other) < 0
			elif said == UNDERGROUND or (said.is_empty() and (rock_of(other) or enclosed_by_rock(other))):
				rock += 1
			elif said == OPEN or open_ground(other):
				ground += 1
	var whole: bool = not sunlit and body.size() <= WATER_ROOMS and rock > 0 and ground == 0
	for member: Variant in body:
		var says: int = water_says(member)
		_water[member] = says >= 0 and (whole or (says > 0 and rock > 0 and not near_open(member)))
	return _water[room]

func open_ground(room: Variant) -> bool:
	var ground: String = terrain(room)
	var sun: String = sundeath(room)
	if ground in WATER_TERRAIN:
		return sun == "SUNDEATH"
	if ground == "INDOORS" or ground in CAVE_TERRAIN:
		return false
	return not (ground == "CITY" and sun == "NO_SUNDEATH")

func near_open(room: Variant) -> bool:
	for other: Variant in ways(room):
		if not terrain(other) in WATER_TERRAIN:
			if open_ground(other) and not rock_of(other):
				return true
			continue
		for far: Variant in ways(other):
			if not terrain(far) in WATER_TERRAIN and open_ground(far) and not rock_of(far):
				return true
	return false

func water_says(room: Variant) -> int:
	if sundeath(room) == "SUNDEATH":
		return -1
	return 1 if says_sunless(room) else 0

func says_sunless(room: Variant) -> bool:
	return settings.regex("sunless_words").search(words(room)) != null


class OnLayout extends SkyRule:
	const LEADING_IN: StringName = &"sky_rule_leading_in"
	var _map: WeakRef = null
	var catalogue: MapCatalogue:
		get:
			return _map.get_ref() if _map != null else null
		set(value):
			_map = weakref(value) if value != null else null
	var overlay: MapOverlay
	var layout: MapLayout
	var known_exits: bool = false
	var _sun: Dictionary[String, String] = {}
	var _sun_of: int = 0
	var _beside_stamp := PackedInt64Array()

	func _init(map: MapCatalogue = null, visuals: MapOverlay = null, on: MapLayout = null, known: bool = false) -> void:
		if map != null:
			settings = RuleSettings.of_map(map)
		catalogue = map
		overlay = visuals
		layout = on
		known_exits = known

	func stated_sky(room: Variant) -> String:
		return OPEN if vessel_deck(str(room)) else stated(str(room), "sky")

	func environment(room: Variant) -> String:
		return "outdoor" if vessel_deck(str(room)) else stated(str(room), "environment")

	func vessel_deck(id: String) -> bool:
		if overlay == null:
			return false
		var own: Variant = overlay.rooms().get(id)
		var front: Variant = (own as Dictionary).get("waterfront") if own is Dictionary else null
		return front is Dictionary and str((front as Dictionary).get("kind", "")) == "vessel"

	func own_stated(room: Variant, field: String) -> String:
		if overlay == null:
			return ""
		var own: Variant = overlay.rooms().get(str(room))
		return str(own[field]) if own is Dictionary and (own as Dictionary).has(field) else ""

	func stated(id: String, field: String) -> String:
		return "" if overlay == null else overlay.stated(catalogue, id, field)

	func terrain(room: Variant) -> String:
		return catalogue.field(str(room), "terrain", "FIELD")

	func sundeath(room: Variant) -> String:
		var id: String = str(room)
		if _sun_of != catalogue.get_instance_id():
			_sun.clear()
			_sun_of = catalogue.get_instance_id()
		if not _sun.has(id):
			_sun[id] = catalogue.field(id, "sundeath", "")
		return _sun[id]

	func open_by_hand(room: Variant) -> bool:
		if catalogue == null or not catalogue.room_table.has(str(room)):
			return false
		return open_rooms().has(catalogue.stable_key(str(room)))

	func beside_moved() -> bool:
		var on: MapLayout = layout if layout != null else catalogue.layout if catalogue != null else null
		var now := PackedInt64Array([on.get_instance_id(), on.version, on.places.version, on.surface_version, on.elevation_version]) \
			if on != null else PackedInt64Array()
		if now == _beside_stamp:
			return false
		_beside_stamp = now
		return true

	func deathtrap(room: Variant) -> bool:
		return "DEATHTRAP" in catalogue.room_table.values(str(room), "loadflag")

	func words(room: Variant) -> String:
		var id: String = str(room)
		return RoomWords.joined(catalogue, id)

	func beside(room: Variant, side: int) -> Array:
		return (layout if layout != null else catalogue.layout).beside(str(room), side)

	func ways(room: Variant) -> Array:
		var found: Array = []
		for direction: String in WAYS:
			found.append_array(catalogue.room_table.leads(str(room), direction))
		return found

	func above(room: Variant) -> Array:
		return catalogue.room_table.leads(str(room), "up")

	func water_ways(room: Variant) -> Array:
		var into: Variant = catalogue.derived_get(LEADING_IN, "")
		if into == null:
			into = catalogue.derived_keep(LEADING_IN, "", leading_in())
		var found: Array = ways(room)
		found.append_array((into as Dictionary).get(str(room), []))
		return found

	func leading_in() -> Dictionary:
		var into: Dictionary = {}
		for id: String in catalogue.room_table.ids():
			for to: Variant in ways(id):
				if not into.has(to):
					into[to] = []
				if not id in into[to]:
					(into[to] as Array).append(id)
		return into

	func every_way(room: Variant) -> Array:
		var id: String = str(room)
		var exits: Dictionary = catalogue.exits_of(id) if known_exits else catalogue.room_table.exits(id)
		var found: Array = []
		for direction: String in exits:
			found.append_array(catalogue.room_table.leads(id, direction))
		return found
