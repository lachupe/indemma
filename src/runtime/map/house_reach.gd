class_name HouseReach
extends RefCounted

const PLACES := &"house_places"
const HOUSES := &"house_sights"
const ACROSS: float = 2.0
const HOUSE_ICONS: Array[String] = ["house", "hut", "tower", "dark_tower", "chapel", SpaceSchema.LEGEND_DOOR]

var catalogue: MapCatalogue
var layout: MapLayout
var _touching: Dictionary[String, Array] = {}


func _init(map: MapCatalogue) -> void:
	catalogue = map
	layout = map.layout


static func read_ahead(map: MapCatalogue, plans: Dictionary) -> void:
	var index := BuildingIndex.new()
	index.resolve(index.planned(map, plans))
	places(map)


static func table(index: BuildingIndex, crowns: Dictionary, owners: Dictionary) -> Dictionary:
	var map := index.catalogue
	var made_for := [map.layout.version, owners.hash(), TypedRead.dict(map.layout.buildings, "keys").hash()]
	var kept: Variant = map.derived_get(HOUSES, made_for)
	if kept is Dictionary:
		return kept
	var reach := HouseReach.new(map)
	var found := reach.houses(index, crowns, owners)
	var seen_from := reach.sights(found)
	return TypedRead.dict_of(map.derived_keep(HOUSES, made_for, {"houses": found, "homes": BuildingIndex.homes(found), "sights": seen_from,
			"heard": index.heard(found, seen_from), "indoor_ways": reach.indoor_ways(found)}))


func touching(room: String) -> Array:
	if not _touching.has(room):
		_touching[room] = rooms_beside(layout.rect_of(room), room, [room])
	return _touching[room]


func rooms_beside(rect: Rect2, room: String, except: Array) -> Array[String]:
	return layout.taken_by(rect.grow(MapLayout.BESIDE_GAP), layout.frame_of(room), layout.storey_of(room), except) \
			.filter(func(other: String) -> bool: return layout.ground.same_band(room, other) or layout.ground.band_lift(other) < layout.ground.band_lift(room))


func open(room: String) -> bool:
	return BakedRooms.sky(catalogue, room) == BakedRooms.OPEN


func seen_from(rect: Rect2, near: Array) -> Array[String]:
	var found: Array[String] = []
	found.assign(near)
	for street: String in near:
		if not open(street):
			continue
		for beyond: String in touching(street):
			if not found.has(beyond) and layout.rect_of(beyond).intersects(rect.grow(ACROSS)):
				found.append(beyond)
	return found


func sights(houses: Dictionary) -> Dictionary:
	var found := {}
	for house: String in houses:
		var near: Dictionary[String, bool] = {}
		for room: String in TypedRead.arr(houses, house):
			near[room] = true
			for other: String in seen_from(layout.rect_of(room), touching(room)):
				near[other] = true
		found[house] = near.keys()
	return found


func outdoors(rooms: Array) -> bool:
	return rooms.any(func(room: String) -> bool:
		return touching(room).any(func(other: String) -> bool: return open(other) and not rooms.has(other)))


func houses(index: BuildingIndex, crowns: Dictionary, owners: Dictionary) -> Dictionary:
	var found := {}
	for anchor: String in crowns:
		found[anchor] = TypedRead.arr(TypedRead.dict(crowns, anchor), "rooms")
	for key: String in TypedRead.dict(layout.buildings, "clusters").keys() + index.planned_clusters.keys():
		if found.has(key):
			continue
		var rooms := TypedRead.arr(index.building(key), "rooms").filter(func(room: String) -> bool: return index.key_held(room) == key)
		var other := func(room: String) -> bool: return owners.has(room) or BuildingIndex.unwalled(catalogue, room) or BuildingIndex.keeps_inside(catalogue, room)
		if not rooms.any(other) and outdoors(rooms):
			found[key] = rooms
	return found


func indoor_ways(houses: Dictionary) -> Dictionary:
	var found := {}
	for house: String in houses:
		var ways := _ways_from_indoors(TypedRead.arr(houses, house))
		if not ways.is_empty():
			found[house] = ways
	return found


func _ways_from_indoors(rooms: Array) -> Array[String]:
	var none: Array[String] = []
	var found: Array[String] = []
	for room: String in rooms:
		for direction: String in ["up", "down"]:
			if catalogue.room_table.leads(room, direction).any(func(target: String) -> bool: return not rooms.has(target)):
				return none
		for pair: Array in WayRecords.sides_of(catalogue, room):
			var key := str(pair[0])
			var faces := TypedRead.dict(TypedRead.dict(WayRecords.sides(catalogue), key), "faces").values()
			var beyond := faces.map(func(face: Dictionary) -> String: return TypedRead.text(face, "room")) + faces.map(func(face: Dictionary) -> String: return TypedRead.text(face, "far"))
			beyond = beyond.filter(func(other: String) -> bool: return not other.is_empty() and not rooms.has(other))
			if beyond.is_empty() or not faces.any(func(face: Dictionary) -> bool: return TypedRead.flag(face, "exit")):
				continue
			var told := faces.any(func(face: Dictionary) -> bool: return beyond.has(TypedRead.text(face, "room")) and not WayRecords.conceals(face))
			if told or beyond.any(open):
				return none
			found.append(key)
	return found


static func stands(map: MapCatalogue, plans: Dictionary, house: String) -> bool:
	if TypedRead.arr(TypedRead.dict(plans, "houses"), house).any(map.drawn):
		return true
	return TypedRead.arr(TypedRead.dict(plans, "sights"), house).any(map.drawn) and not kept_secret(map, plans, house)


static func kept_secret(map: MapCatalogue, plans: Dictionary, house: String) -> bool:
	var ways := TypedRead.arr(TypedRead.dict(plans, "indoor_ways"), house)
	return not ways.is_empty() and ways.all(func(key: String) -> bool: return map.side_concealed(TypedRead.dict(WayRecords.sides(map), key)))


static func rooms_away(map: MapCatalogue) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	if map == null or not map.discovering():
		return found
	var plans := BuildingIndex.in_use(map)
	for house: String in TypedRead.dict(plans, "indoor_ways"):
		if house_away(map, plans, house):
			for room: String in TypedRead.arr(TypedRead.dict(plans, "houses"), house):
				found[room] = true
	return found


static func house_away(map: MapCatalogue, plans: Dictionary, house: String) -> bool:
	return not TypedRead.arr(TypedRead.dict(plans, "houses"), house).any(map.drawn) and kept_secret(map, plans, house)


static func indoor_houses(plans: Dictionary) -> Dictionary[String, PackedStringArray]:
	var found: Dictionary[String, PackedStringArray] = {}
	var houses := TypedRead.dict(plans, "houses")
	for house: String in TypedRead.dict(plans, "indoor_ways"):
		for room: String in TypedRead.arr(houses, house):
			var held: PackedStringArray = found.get(room, PackedStringArray())
			held.append(house)
			found[room] = held
	return found


static func house_place(map: MapCatalogue, space: StringName) -> bool:
	var record := map.layout.space(space)
	if SpaceSchema.door_only(record):
		return SpaceSchema.legend_house(record)
	if TypedRead.text(record, "display") == "hidden":
		return false
	if SpaceRead.house_model(map.layout, space):
		return true
	var front := map.layout.front_way(space)
	return Grid.SIDES.has(TypedRead.text(front, "dir")) and TypedRead.dict(map.layout.buildings, "keys").has(TypedRead.text(front, "to")) \
			and not SpaceRead.members_of(map.layout, space).any(func(room: String) -> bool: return BakedRooms.sky(map, room) == BakedRooms.OPEN)


static func in_house(map: MapCatalogue, room: String) -> bool:
	return not TypedRead.text(TypedRead.dict(map.layout.buildings, "keys"), room).is_empty() \
			or TypedRead.text(map.layout.space(map.layout.space_of(room)), "icon") in HOUSE_ICONS


static func places(map: MapCatalogue) -> Dictionary:
	var version := map.layout.version
	var kept: Variant = map.derived_get(PLACES, version)
	if kept is Dictionary:
		return kept
	var reach := HouseReach.new(map)
	var rooms := {}
	for space: StringName in SpaceRead.space_ids(map.layout):
		var from := TypedRead.text(map.layout.front_way(space), "room")
		var rect := FootRead.footprint_rect(map.layout, space)
		if not map.room_table.has(from) or not rect.has_area() or not house_place(map, space):
			continue
		var members := SpaceRead.members_of(map.layout, space)
		rooms[String(space)] = members + reach.seen_from(rect, reach.rooms_beside(rect, from, members))
	return TypedRead.dict_of(map.derived_keep(PLACES, version, {"rooms": rooms, "by_room": BuildingIndex.houses_by_room(rooms)}))


static func place_seen(map: MapCatalogue, space: StringName) -> bool:
	return TypedRead.arr(TypedRead.dict(places(map), "rooms"), String(space)).any(func(room: String) -> bool: return map.mapped(room))


static func places_beside(map: MapCatalogue, room: String) -> Array[StringName]:
	var found: Array[StringName] = []
	for space: String in TypedRead.arr(TypedRead.dict(places(map), "by_room"), room):
		found.append(StringName(space))
	return found


static func places_told_by(map: MapCatalogue, room: String) -> Array[StringName]:
	var found := SpaceRead.fronts_from(map.layout, room)
	for space: StringName in places_beside(map, room):
		if not found.has(space):
			found.append(space)
	return found
