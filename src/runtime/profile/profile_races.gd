class_name ProfileRaces
extends RefCounted

const TABLE_PATH: String = "res://data/races.json"

var sides: Array[Dictionary] = []
var races: Array[Dictionary] = []
var classes: Array[Dictionary] = []
var error: String = ""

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
	for key: String in ["sides", "races", "classes"]:
		var into: Array[Dictionary] = sides if key == "sides" else races if key == "races" else classes
		into.clear()
		for entry: Variant in table.get(key, []):
			if entry is Dictionary:
				into.append(entry)
	return true

func race(id: String) -> Dictionary:
	return find(races, id)

static func standing(table: ProfileRaces, status: Dictionary, profile: Dictionary) -> Dictionary:
	var found: String = ""
	for word: String in [str(status.get("race", "")), str(status.get("subrace", ""))]:
		if found.is_empty() and not word.is_empty():
			found = table.race_for_mume(word) if table != null else word.strip_edges().to_lower()
	if found.is_empty():
		found = str(profile.get("race", ""))
	var side: String = str(table.race(found).get("side", "")) if table != null and not found.is_empty() else ""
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

func start_room(side_id: String) -> Dictionary:
	return side(side_id).get("start", {})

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
