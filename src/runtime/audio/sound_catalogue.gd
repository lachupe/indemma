class_name SoundCatalogue
extends RefCounted

const PATH: String = "res://data/audio/sound_catalogue.json"
const FILES: String = "res://assets/sounds"
const NIGHT: String = ".night"
const ON: String = "on"
const PART: String = "."

var sounds: Dictionary = {}
var folder: String = FILES
var heard: Dictionary[String, String] = {}

func _init(made: Dictionary = {}, files_folder: String = FILES) -> void:
	sounds = made
	folder = files_folder
	for id: String in sounds:
		for event: String in TypedRead.strings(entry(id), ON):
			heard[event] = id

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

func paths_of(id: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for held: String in files(id):
		out.append(folder.path_join(held))
	return out

func heard_on(event: String) -> String:
	var at: String = event
	while not heard.has(at):
		var cut: int = at.rfind(PART)
		if cut < 0:
			return ""
		at = at.left(cut)
	return heard[at]

func number(id: String, field: String, otherwise: float) -> float:
	return TypedRead.num(entry(id), field) if entry(id).has(field) else otherwise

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
