class_name SoundCatalogue
extends RefCounted

const PATH: String = "res://data/audio/sound_catalogue.json"
const FILES: String = "res://assets/sounds"
const NIGHT: String = ".night"

var sounds: Dictionary = {}
var folder: String = FILES

func _init(made: Dictionary = {}, files_folder: String = FILES) -> void:
	sounds = made
	folder = files_folder

static func shipped() -> SoundCatalogue:
	var data: Variant = JsonFile.fixed(PATH)
	return SoundCatalogue.new(TypedRead.dict(TypedRead.dict_of(data), "sounds"))

func has(id: String) -> bool:
	return sounds.has(id)

func entry(id: String) -> Dictionary:
	return TypedRead.dict(sounds, id)

func files(id: String) -> PackedStringArray:
	return TypedRead.strings(entry(id), "files")

func playable(id: String) -> String:
	var at: String = id
	var seen: Dictionary[String, bool] = {}
	while not at.is_empty() and has(at) and not seen.has(at):
		if not same_kind(id, at):
			return ""
		if not files(at).is_empty():
			return at
		seen[at] = true
		at = TypedRead.text(entry(at), "fallback")
	return ""

func looped(id: String) -> bool:
	return TypedRead.flag(entry(id), "loop")

func emitter_of(id: String) -> String:
	return TypedRead.text(entry(id), "emitter")

func same_kind(id: String, other: String) -> bool:
	return looped(id) == looped(other) and emitter_of(id) == emitter_of(other)

func path_of(id: String) -> String:
	var held: PackedStringArray = files(id)
	return folder.path_join(held[0]) if not held.is_empty() else ""

func bus_of(id: String) -> StringName:
	return SoundMix.BUS_OF.get(TypedRead.text(entry(id), "bus"), SoundMix.WORLD)

func fade_of(id: String) -> float:
	return TypedRead.num(entry(id), "fade_s")

func gain_of(id: String) -> float:
	return db_to_linear(TypedRead.num(entry(id), "gain_db"))

func open_air(id: String) -> bool:
	return TypedRead.flag(entry(id), "open_air")

func roofed(id: String) -> bool:
	return TypedRead.flag(entry(id), "roofed")

func night_of(id: String) -> String:
	return id + NIGHT if not id.is_empty() and has(id + NIGHT) else ""
