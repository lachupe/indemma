class_name BedChoice
extends RefCounted

const TABLE: String = "res://data/audio/room_sounds.json.gz"
const INDOORS: String = "bed.indoors"
const UNDER_ROCK: String = "bed.cave"
const SPACE_SHARE: float = 2.0 / 3.0

var rooms: Dictionary = {}
var terrain: Dictionary = {}
var fallback: String = ""
var catalogue: SoundCatalogue
var _spaces: Dictionary[StringName, String] = {}
var _spaces_of: MapCatalogue = null

func _init(table: Dictionary, sounds: SoundCatalogue) -> void:
	rooms = TypedRead.dict(table, "rooms")
	terrain = TypedRead.dict(table, "terrain")
	fallback = TypedRead.text(table, "default")
	catalogue = sounds

static func shipped(sounds: SoundCatalogue) -> BedChoice:
	return BedChoice.new(TypedRead.dict_of(JsonFile.fixed(TABLE)), sounds)

func bed_of(map: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	if map == null or not map.rooms.has(id):
		return ""
	var bed: String = said_bed(map, id)
	if not catalogue.open_air(bed) or not MapPresentation.is_indoor(map, overlay, id):
		return bed
	return UNDER_ROCK if RoomSky.under_rock(map, id) or CaveRule.applies_to(map.field(id, "terrain", "")) else INDOORS

func said_bed(map: MapCatalogue, id: String) -> String:
	var key: String = RoomKey.of(map, id, RoomKey.Purpose.PORTABLE)
	if rooms.has(key):
		return str(rooms[key])
	var space: String = space_bed(map, id)
	if not space.is_empty():
		return space
	var ground: String = map.field(id, "terrain", "")
	return str(terrain[ground]) if terrain.has(ground) else fallback

func space_bed(map: MapCatalogue, id: String) -> String:
	if map.layout == null:
		return ""
	var space: StringName = map.layout.space_of(id)
	if space == MapLayout.WORLD or not map.layout.frames.spaces.has(space):
		return ""
	if _spaces_of != map:
		_spaces.clear()
		_spaces_of = map
	if not _spaces.has(space):
		_spaces[space] = shared_bed(map, TypedRead.arr(map.layout.frames.spaces[space], "members"))
	return _spaces[space]

func shared_bed(map: MapCatalogue, members: Array) -> String:
	var counts: Dictionary[String, int] = {}
	var read: int = 0
	for member: Variant in members:
		var key: String = RoomKey.of(map, str(member), RoomKey.Purpose.PORTABLE) if map.rooms.has(str(member)) else ""
		if not rooms.has(key):
			continue
		read += 1
		var bed: String = str(rooms[key])
		counts[bed] = counts.get(bed, 0) + 1
	for bed: String in counts:
		if float(counts[bed]) >= SPACE_SHARE * float(read):
			return bed
	return ""
