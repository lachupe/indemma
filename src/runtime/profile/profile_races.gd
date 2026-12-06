class_name ProfileRaces
extends RefCounted

# MUME's playable races and creation classes, as data/races.json lists them, and the bodies a
# player profile can be drawn with. The file is the reference; this only answers questions about
# it: which races a side has, which subraces a race has, how tall it stands, and which of its
# bodies suit a class best.

const TABLE_PATH: String = "res://data/races.json"

var body_root: String = "res://assets/creatures/meshy/players/"
var sides: Array[Dictionary] = []
var races: Array[Dictionary] = []
var classes: Array[Dictionary] = []
var error: String = ""

## Reads the table at `path`, the project's own unless another is named; an empty path reads
## nothing.
func _init(path: String = TABLE_PATH) -> void:
	if not path.is_empty():
		load_table(path)

func load_table(path: String) -> bool:
	if not FileAccess.file_exists(path):
		error = "No race table at " + path
		return false
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		error = path + " is not a JSON object"
		return false
	var table: Dictionary = parsed
	body_root = str(table.get("body_root", body_root))
	for key: String in ["sides", "races", "classes"]:
		var into: Array[Dictionary] = sides if key == "sides" else races if key == "races" else classes
		into.clear()
		for entry: Variant in table.get(key, []):
			if entry is Dictionary:
				into.append(entry)
	return true

## The body that stands in where no profile names one (the inventory's figure, the user 2026-12-03: "Can we restore the
## silhouette behind?"): the first installed body of the table's first race, "" where none is installed.
func stand_in_body() -> String:
	for entry: Dictionary in races:
		var found: PackedStringArray = bodies(str(entry.get("id", "")))
		if not found.is_empty():
			return found[0]
	return ""

## The race's entry, or an empty one.
static var _shared: ProfileRaces = null

static func shared() -> ProfileRaces:
	if _shared == null:
		_shared = ProfileRaces.new()
	return _shared

func race(id: String) -> Dictionary:
	return find(races, id)

func standing(status: Dictionary, profile: Dictionary) -> Dictionary:
	var found: String = ""
	for word: String in [str(status.get("race", "")), str(status.get("subrace", ""))]:
		if found.is_empty() and not word.is_empty():
			found = race_for_mume(word)
	if found.is_empty():
		found = str(profile.get("race", ""))
	var side: String = str(race(found).get("side", "")) if not found.is_empty() else ""
	if side.is_empty():
		side = str(profile.get("side", ""))
	return {"race": found, "side": side}

func side(id: String) -> Dictionary:
	return find(sides, id)

func klass(id: String) -> Dictionary:
	return find(classes, id)

static func find(entries: Array[Dictionary], id: String) -> Dictionary:
	for entry: Dictionary in entries:
		if str(entry.get("id", "")) == id:
			return entry
	return {}

## The races of one side, in the table's order.
func races_of(side_id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in races:
		if str(entry.get("side", "")) == side_id:
			found.append(entry)
	return found

func subraces(race_id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Variant in race(race_id).get("subraces", []):
		if entry is Dictionary:
			found.append(entry)
	return found

func height(race_id: String) -> float:
	return TypedRead.num(race(race_id), "height", EntityView.HEIGHT)

## Where a new character of the side first stands, as the table records it.
func start_room(side_id: String) -> Dictionary:
	return side(side_id).get("start", {})

## The race's bodies that are actually installed, as full resource paths. A male character is
## offered the men's bodies (`bodies`) first and a female one the women's (`female_bodies`), each
## followed by the rest, so that every body stays within reach; with no sex named they come in one
## list, as before sex was looked at. Within each part the ones the class prefers come first, in
## the class's order of preference, and then the rest in the race's own order.
func bodies(race_id: String, class_id: String = "", sex: String = "") -> PackedStringArray:
	var men: PackedStringArray = installed(race(race_id).get("bodies", []))
	var women: PackedStringArray = installed(race(race_id).get("female_bodies", []))
	match sex:
		"male":
			return preferred(men, class_id) + preferred(women, class_id)
		"female":
			return preferred(women, class_id) + preferred(men, class_id)
	return preferred(men + women, class_id)

## Whether the race has bodies of its own for a woman, installed or not.
func has_female_bodies(race_id: String) -> bool:
	return not TypedRead.arr(race(race_id), "female_bodies").is_empty()

## The installed ones of `listed`, as full resource paths.
func installed(listed: Variant) -> PackedStringArray:
	var found := PackedStringArray()
	if not listed is Array:
		return found
	for relative: Variant in listed:
		var path: String = body_path(str(relative))
		if ResourceLoader.exists(path) and not path in found:
			found.append(path)
	return found

## A body's full resource path: one written from res:// is used as it is, anything else is under
## `body_root`.
func body_path(relative: String) -> String:
	return relative if relative.begins_with("res://") else body_root + relative

## `paths` with the ones the class prefers first, in its order of preference.
func preferred(paths: PackedStringArray, class_id: String) -> PackedStringArray:
	var prefer: Array = klass(class_id).get("prefer", [])
	if prefer.is_empty():
		return paths
	var ordered := PackedStringArray()
	for wanted: Variant in prefer:
		for path: String in paths:
			# A name with a "*" is a pattern: "*_Caster_*" is every race's caster body (2026-10-09, TODO A.14).
			var name: String = path.get_file().get_basename()
			var hit: bool = name.match(str(wanted)) if "*" in str(wanted) else name == str(wanted)
			if hit and not path in ordered:
				ordered.append(path)
	for path: String in paths:
		if not path in ordered:
			ordered.append(path)
	return ordered

## The race MUME's own word names -- GMCP Char.StatusVars' `race`, or its `subrace` -- or "".
## Case and accents aside: MUME writes "Numenorean" where the table writes "Númenórean".
func race_for_mume(word: String) -> String:
	var wanted: String = plain(word)
	if wanted.is_empty():
		return ""
	for entry: Dictionary in races:
		for said: Variant in entry.get("mume", []):
			if plain(str(said)) == wanted:
				return str(entry.get("id", ""))
		for sub: Variant in entry.get("subraces", []):
			if plain(str(TypedRead.dict_of(sub).get("mume", ""))) == wanted:
				return str(entry.get("id", ""))
	return ""

## Whether MUME's word for the race fits the profile's race: either the race's own word or the
## word of one of its subraces.
func mume_fits(race_id: String, word: String) -> bool:
	var wanted: String = plain(word)
	if wanted.is_empty():
		return true
	var entry: Dictionary = race(race_id)
	for said: Variant in entry.get("mume", []):
		if plain(str(said)) == wanted:
			return true
	for sub: Variant in entry.get("subraces", []):
		if plain(str(TypedRead.dict_of(sub).get("mume", ""))) == wanted:
			return true
	return false

static func plain(word: String) -> String:
	return word.strip_edges().to_lower().replace("ú", "u").replace("ó", "o").replace("é", "e")
