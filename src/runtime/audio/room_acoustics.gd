class_name RoomAcoustics
extends Node

const TABLE: JSON = preload("res://data/audio/acoustics.json")
const OPEN: String = "open"
const FOREST: String = "forest"
const GORGE: String = "gorge"
const STREET: String = "street"
const ROOM: String = "room"
const HALL: String = "hall"
const CAVE: String = "cave"
const FIELDS: PackedStringArray = ["size", "damping", "spread", "wet", "predelay_ms", "feedback", "hipass"]
const HALL_ROOMS: int = 4
const GLIDE: float = 0.5
const CAVE_TERRAINS: PackedStringArray = ["TUNNEL", "CAVERN"]
const WOOD_TERRAINS: PackedStringArray = ["FOREST", "BRUSH"]

var ports: Contexts
var classes: Dictionary = {}
var heard: Dictionary[String, float] = {}
var room: String = ""
var catalogue: MapCatalogue
var baked: WorldRows
var sounding: String = OPEN

func _init(contexts: Contexts) -> void:
	name = "Acoustics"
	ports = contexts
	classes = TypedRead.dict(TypedRead.dict_of(TABLE.data), "classes")
	heard = wanted(OPEN)

static func class_of(terrain: String, sky: String, family: String, members: int) -> String:
	if sky == BakedRooms.UNDERGROUND or CAVE_TERRAINS.has(terrain) or family == "cave":
		return CAVE
	if sky == BakedRooms.ROOFED or terrain == "INDOORS":
		return HALL if members >= HALL_ROOMS else ROOM
	if terrain == "CITY":
		return STREET
	if WOOD_TERRAINS.has(terrain):
		return FOREST
	if terrain == "MOUNTAINS":
		return GORGE
	return OPEN

func wanted(kind: String) -> Dictionary[String, float]:
	var row: Dictionary = TypedRead.dict(classes, kind if classes.has(kind) else OPEN)
	var out: Dictionary[String, float] = {}
	for field: String in FIELDS:
		out[field] = TypedRead.num(row, field)
	return out

static func glided(from: Dictionary[String, float], to: Dictionary[String, float], share: float) -> Dictionary[String, float]:
	var out: Dictionary[String, float] = {}
	for field: String in to:
		out[field] = lerpf(from[field] if from.has(field) else to[field], to[field], clampf(share, 0.0, 1.0))
	return out

func class_here(map: MapCatalogue, id: String) -> String:
	if map == null or not map.room_table.has(id):
		return OPEN
	var sky: String = BakedRooms.sky(map, id) if BakedRooms.of(map).rows != null else BakedRooms.OPEN
	var family: String = ""
	var members: int = 1
	if map.layout != null:
		var space: StringName = map.layout.space_of(id)
		if space != MapLayout.WORLD:
			family = map.layout.family_of(space)
			members = maxi(1, TypedRead.arr(map.layout.space(space), "members").size())
	return class_of(map.field(id, "terrain", ""), sky, family, members)

static func effect() -> AudioEffectReverb:
	var bus: int = AudioServer.get_bus_index(SoundMix.WORLD)
	if bus < 0:
		return null
	for at: int in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, at) is AudioEffectReverb:
			return AudioServer.get_bus_effect(bus, at)
	return null

static func set_on(reverb: AudioEffectReverb, values: Dictionary[String, float]) -> void:
	reverb.room_size = values["size"]
	reverb.damping = values["damping"]
	reverb.spread = values["spread"]
	reverb.wet = values["wet"]
	reverb.predelay_msec = values["predelay_ms"]
	reverb.predelay_feedback = values["feedback"]
	reverb.hipass = values["hipass"]

func _process(delta: float) -> void:
	FrameBudget.begin(&"audio.acoustics")
	var here: String = RoomHearing.listener_room(ports.body_view)
	var map: MapCatalogue = ports.map.catalogue() if not here.is_empty() else null
	var facts: WorldRows = BakedRooms.of(map).rows if map != null else null
	if here != room or map != catalogue or facts != baked:
		room = here
		catalogue = map
		baked = facts
		sounding = class_here(map, here)
	heard = glided(heard, wanted(sounding), delta / GLIDE)
	var reverb: AudioEffectReverb = effect()
	if reverb != null:
		set_on(reverb, heard)
	FrameBudget.end(&"audio.acoustics")

func forget() -> void:
	room = ""
	catalogue = null
	baked = null
	sounding = OPEN
