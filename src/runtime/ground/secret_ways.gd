class_name SecretWays
extends RefCounted


const OFFSET_ZERO: int = GroundRaster.OFFSET_ZERO

var stats: Dictionary = {}

func count(key: String, by: int = 1) -> void:
	var so_far: int = stats.get(key, 0)
	stats[key] = so_far + by

var _offsets_known: Dictionary[String, PackedByteArray] = {}
var _offsets_key: String = ""
var _ground: GroundInput = null
var _ground_key: String = ""

func forget() -> void:
	_offsets_known = {}
	_offsets_key = ""

static func offsets_key_for(catalogue: MapCatalogue, layout: MapLayout) -> String:
	return "%d|%d|%d" % [catalogue.get_instance_id(), layout.get_instance_id(), layout.version]

func offsets_of(catalogue: MapCatalogue, id: String, cell: Vector2i, widths: Color) -> PackedByteArray:
	var layout: MapLayout = catalogue.layout
	var key: String = offsets_key_for(catalogue, layout)
	if key != _offsets_key:
		_offsets_key = key
		_offsets_known = {}
		if _ground == null or not is_same(_ground.layout, layout):
			_ground = GroundInput.of(catalogue, layout, null)
			_ground_key = key
	var known: String = "%s|%s" % [id, widths]
	if _ground.sensitive.has(id):
		var near: PackedStringArray = _ground.sensitive[id]["near"]
		known += "|" + secrets_known(catalogue, near)
	if _offsets_known.has(known):
		return _offsets_known[known]
	var values: PackedByteArray = RoadOffsets.zero()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var taken: PackedByteArray = _ground.offsets_at(id, cell, policy.enabled, policy.secrets)
	count("offsets_taken" if not taken.is_empty() else "offsets_none")
	if not taken.is_empty():
		for side: int in range(4):
			if widths[side] > 0.0:
				values[side] = taken[side]
	_offsets_known[known] = values
	return values

static func secret_rooms_near(catalogue: MapCatalogue, id: String) -> PackedStringArray:
	var rooms: Array[String] = [id]
	for side: int in range(4):
		for other: String in catalogue.layout.beside(id, side):
			rooms.append(other)
	var near: PackedStringArray = []
	for room: String in rooms:
		if not catalogue.room_table.has(room) or near.has(room):
			continue
		var exits: Dictionary = catalogue.room_table.exits(room)
		for direction: String in exits:
			if DiscoveryPolicy.secret_of(catalogue, room, direction):
				near.append(room)
				break
	return near

static func secrets_known(catalogue: MapCatalogue, rooms: PackedStringArray) -> String:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if not policy.enabled:
		return "all"
	var parts: PackedStringArray = []
	for room: String in rooms:
		var found_at: Dictionary = policy.secrets.get(room, {})
		var found: Array = found_at.keys()
		found.sort()
		parts.append(",".join(PackedStringArray(found)))
	return ";".join(parts)
