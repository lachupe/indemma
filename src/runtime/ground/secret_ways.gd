class_name SecretWays
extends RefCounted

# Where the roads of the rooms of level 0 leave their sides, as the land's base paints them (GroundRaster.Base
# .paint_offsets(), the room_offsets texture), kept for one layout: the offsets worked out so far, the rooms whose
# offsets follow what is found of a secret door, and the offsets the load worked out off the main thread
# (GroundModel.GroundInput). Moved out of WorldTerrain as it was (docs/current/architecture.md, "Split files"), which keeps a
# forwarder of offsets_of() and makes one of these (WorldTerrain.ways).
#
# Data only: the catalogue, the layout, the DiscoveryPolicy and the ground's input; no Node, no view. The last resort
# of offsets_of(), for a room the load's input does not know, read a room's sides as the room view builds them
# (RoomFacts.side_facts(), MapTerrain.road_leaves()); it takes them as data now (RoadFacts.snapshot() and
# RoadFacts.offsets(), the same bytes: tests/road_facts_smoke.gd).
#
# Main thread only: the DiscoveryPolicy's knowledge and the caches here are its own.

const OFFSET_ZERO: int = GroundRaster.OFFSET_ZERO

## The land's counters (WorldTerrain.stats, the owner's own Dictionary, which count() adds to): offsets_taken,
## offsets_worked_out, offsets_left.
var stats: Dictionary = {}

## Adds to one of the land's counters (WorldTerrain.count()).
func count(key: String, by: int = 1) -> void:
	var so_far: int = stats.get(key, 0)
	stats[key] = so_far + by

## The offsets of the rooms' roads worked out so far (offsets_of()), by room and widths -- and for a room near a
## secret door, what is found there -- and what for: the map, its layout and the layout's version.
var _offsets_known: Dictionary[String, PackedByteArray] = {}
var _offsets_key: String = ""
## The rooms whose offsets follow what is found, with the rooms whose secret doors they follow (secret_rooms_near()),
## painted again when the profile's knowledge is read again (reconcile()).
var _sensitive: Dictionary[String, PackedStringArray] = {}
## The roads' offsets the load worked out off the main thread (LayoutResult.ground, GroundModel.prepare()), and what for
## (offsets_key_for() when taken): offsets_of() looks them up while the catalogue's layout is that one.
var _ground: GroundModel.GroundInput = null
var _ground_key: String = ""

## What offsets_of() keys its cache on: the map, the layout and the layout's version.
static func offsets_key_for(catalogue: MapCatalogue, layout: MapLayout) -> String:
	return "%d|%d|%d" % [catalogue.get_instance_id(), layout.get_instance_id(), layout.version]

## The offsets the base paints for room `id` at `cell`, `widths` wide (GroundRaster.Base.paint_offsets(), answer_offsets()):
## where its roads cross into the rooms beside it, along each side from the side's middle as the room's floor draws
## them (MapTerrain.road_leaves(), the floor's road_offsets), for a room of one whole cell standing at that cell's
## middle; OFFSET_ZERO for any other room, and for a side with no road. Worked out once for the layout: the level's
## three thousand rooms with roads took a third of a second, and a level drawn again -- up a storey and back -- finds
## them here. The load works them out off the main thread (LayoutResult.ground, take_ground()): only a room it did not
## know is worked out here, from its sides taken as data (RoadFacts.snapshot()). A room with a secret door, or beside one
## with a secret door (secret_rooms_near()), has offsets that follow what is found -- the ways it knows (RoadFacts.partner(),
## DiscoveryPolicy.secrets) -- and is kept by what is found there too (secrets_known()). They were kept only until
## Discovery mode was set again, and a mode switched worked all three thousand out again (425 ms of a 547 ms frame).
func offsets_of(catalogue: MapCatalogue, id: String, cell: Vector2i, widths: Color) -> PackedByteArray:
	var layout: MapLayout = catalogue.layout
	var key: String = offsets_key_for(catalogue, layout)
	if key != _offsets_key:
		_offsets_key = key
		_offsets_known = {}
		_sensitive = {}
	var known: String = "%s|%s" % [id, widths]
	if _offsets_known.has(known):
		return _offsets_known[known]
	if _sensitive.has(id):
		known += "|" + secrets_known(catalogue, _sensitive[id])
		if _offsets_known.has(known):
			return _offsets_known[known]
	var values := PackedByteArray([OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO, OFFSET_ZERO])
	# Worked out with the load, off the main thread (take_ground()): looked up, the sides without a road left at zero.
	var taken: PackedByteArray = ground_offsets(catalogue, id, cell)
	if not taken.is_empty():
		count("offsets_taken")
		for side: int in range(4):
			if widths[side] > 0.0:
				values[side] = taken[side]
		if _ground.sensitive.has(id) and not _sensitive.has(id):
			var near: PackedStringArray = _ground.sensitive[id]["near"]
			_sensitive[id] = near
			known += "|" + secrets_known(catalogue, near)
		_offsets_known[known] = values
		return values
	count("offsets_worked_out")
	# A room of one whole cell standing at the cell's middle (RoadFacts.centred_cell()): its sides taken as data on
	# this thread, which owns the layout (RoadFacts.snapshot()), and the four offsets worked out from them with what is
	# found of the secret doors (RoadFacts.offsets()): the bytes RoomFacts.side_facts() and MapTerrain.road_leaves()
	# gave here (tests/road_facts_smoke.gd holds the two equal for every road room). A room whose sides cannot be
	# taken as data -- more than one cell across a side, which a room of one cell on a cell never has -- keeps its
	# middles and is counted (offsets_left).
	var centred: Variant = RoadFacts.centred_cell(layout, id)
	if centred is Vector2i and centred == cell:
		var shot: Dictionary = RoadFacts.snapshot(catalogue, layout, id)
		if shot.is_empty():
			count("offsets_left")
		else:
			var policy: DiscoveryPolicy = catalogue.discovery
			var worked: PackedByteArray = RoadFacts.offsets(shot, policy.enabled, policy.secrets)
			for side: int in range(4):
				if widths[side] > 0.0:
					values[side] = worked[side]
		if not _sensitive.has(id):
			var near: PackedStringArray = secret_rooms_near(catalogue, id)
			if not near.is_empty():
				_sensitive[id] = near
				known += "|" + secrets_known(catalogue, near)
	_offsets_known[known] = values
	return values

## Room `id` and the rooms beside it that have a secret door: what the offsets ask of them -- their ways as
## the character knows them -- depends on what is found there.
static func secret_rooms_near(catalogue: MapCatalogue, id: String) -> PackedStringArray:
	var rooms: Array[String] = [id]
	for side: int in range(4):
		for other: String in catalogue.layout.beside(id, side):
			rooms.append(other)
	var near: PackedStringArray = []
	for room: String in rooms:
		if not catalogue.rooms.has(room) or near.has(room):
			continue
		var exits: Dictionary = catalogue.rooms[room]["exits"]
		for direction: String in exits:
			var way: Dictionary = exits[direction]
			if MapPresentation.secret_door(way):
				near.append(room)
				break
	return near

## What is found of the secret doors of `rooms` (DiscoveryPolicy.secrets), as a key: everything with Discovery mode off.
static func secrets_known(catalogue: MapCatalogue, rooms: PackedStringArray) -> String:
	var policy: DiscoveryPolicy = catalogue.discovery
	if not policy.enabled:
		return "all"
	var parts: PackedStringArray = []
	for room: String in rooms:
		var found_at: Dictionary = policy.secrets.get(room, {})
		var found: Array = found_at.keys()
		found.sort()
		parts.append(",".join(PackedStringArray(found)))
	return ";".join(parts)

## The offsets of room `id` at `cell` from the ground's input (take_ground()), with what is found of the secret doors
## now; empty where it does not know the room or stands for another layout.
func ground_offsets(catalogue: MapCatalogue, id: String, cell: Vector2i) -> PackedByteArray:
	if _ground == null or not is_same(_ground.catalogue, catalogue) or not is_same(_ground.layout, catalogue.layout) \
			or _ground_key != _offsets_key:
		return PackedByteArray()
	var policy: DiscoveryPolicy = catalogue.discovery
	return _ground.offsets_at(id, cell, policy.enabled, policy.secrets)
