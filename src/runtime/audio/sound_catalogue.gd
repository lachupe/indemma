class_name SoundCatalogue
extends RefCounted

const PATH: String = "res://data/audio/sound_catalogue.json"
const FILES: String = "res://assets/sounds"
const NIGHT: String = ".night"
const ON: String = "on"
const PART: String = "."
const YOURS: String = "yours"

class Recording:
	enum Kind { ZONE, SILENT, MISSING, FILE }

	var kind: Kind = Kind.SILENT
	var id: String = ""
	var path: String = ""
	var own: bool = false

var sounds: Dictionary = {}
var folder: String = FILES
var heard: Dictionary[String, String] = {}
var own: PlayerSounds = PlayerSounds.new()

func _init(made: Dictionary = {}, files_folder: String = FILES) -> void:
	sounds = made
	folder = files_folder
	for id: String in sounds:
		for event: String in TypedRead.strings(entry(id), ON):
			heard[event] = id

static func shipped() -> SoundCatalogue:
	var data: Variant = JsonFile.fixed(PATH)
	return SoundCatalogue.new(TypedRead.dict(TypedRead.dict_of(data), "sounds"))

func take_own(found: PlayerSounds, bus: String) -> void:
	for id: String in sounds.keys():
		if yours(id):
			sounds.erase(id)
	own = found
	for id: String in found.new_ids(self):
		sounds[id] = {"status": YOURS, "files": [], "bus": bus, YOURS: true}

func yours(id: String) -> bool:
	return TypedRead.flag(entry(id), YOURS)

func own_file(id: String) -> bool:
	return own.has(id)

func has(id: String) -> bool:
	return sounds.has(id)

func entry(id: String) -> Dictionary:
	return TypedRead.dict(sounds, id)

func files(id: String) -> PackedStringArray:
	return TypedRead.strings(entry(id), "files")

func dynamic_zone(id: String) -> bool:
	return TypedRead.text(entry(id), "dynamic") == "zone"

func resolve(id: String, available: Callable = Callable(), rng: RandomNumberGenerator = null) -> Recording:
	var result := Recording.new()
	var at: String = id
	var seen: Dictionary[String, bool] = {}
	while not at.is_empty() and has(at) and not seen.has(at):
		if dynamic_zone(at):
			if at == id:
				result.kind = Recording.Kind.ZONE
			break
		if at != id and not same_kind(id, at):
			break
		var mine: String = own.path_of(at)
		if not mine.is_empty() and (not available.is_valid() or available.call(mine)):
			result.kind = Recording.Kind.FILE
			result.path = mine
			result.id = at
			result.own = true
			return result
		var takes: PackedStringArray = files(at)
		var first: int = rng.randi_range(0, takes.size() - 1) if rng != null and takes.size() > 1 else 0
		for offset: int in takes.size():
			var path: String = folder.path_join(takes[(first + offset) % takes.size()])
			if not available.is_valid() or available.call(path):
				result.kind = Recording.Kind.FILE
				result.path = path
				result.id = at
				return result
			if result.path.is_empty():
				result.kind = Recording.Kind.MISSING
				result.path = path
		seen[at] = true
		at = TypedRead.text(entry(at), "fallback")
	return result

func playable(id: String) -> String:
	return resolve(id).id

func looped(id: String) -> bool:
	return TypedRead.flag(entry(id), "loop")

func emitter_of(id: String) -> String:
	return TypedRead.text(entry(id), "emitter")

func same_kind(id: String, other: String) -> bool:
	return looped(id) == looped(other) and emitter_of(id) == emitter_of(other)

func path_of(id: String) -> String:
	if not own.path_of(id).is_empty():
		return own.path_of(id)
	var held: PackedStringArray = files(id)
	return folder.path_join(held[0]) if not held.is_empty() else ""

func paths_of(id: String) -> PackedStringArray:
	var out: PackedStringArray = []
	if not own.path_of(id).is_empty():
		out.append(own.path_of(id))
	for held: String in files(id):
		out.append(folder.path_join(held))
	return out

func every_file(zones: ZoneBook = null) -> PackedStringArray:
	var ids: Array = sounds.keys()
	ids.sort()
	var out := PackedStringArray()
	for id: Variant in ids:
		var named: PackedStringArray = paths_of(str(id))
		if dynamic_zone(str(id)) and zones != null:
			var keys: Array = zones.zones.keys()
			keys.sort()
			for key: Variant in keys:
				named.append(zones.music_path(str(key)))
		for path: String in named:
			if not path.is_empty() and not path in out:
				out.append(path)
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
