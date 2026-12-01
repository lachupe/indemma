class_name SocialMatcher
extends RefCounted

# The socials' table (data/socials/socials.json): each social by name, its category and the categories' colours.
# MUME's text is MMapper's to read (AGENTS.md "Boundaries"); the MMapper.Room.Social package (docs/current/session-and-protocol.md,
# "Socials") names the actor and the social outright, so this reads no lines. It only answers what a social is.

const TABLE_PATH: String = "res://data/socials/socials.json"

## The socials by name, as the table has them.
var socials: Dictionary[String, Dictionary] = {}
## The categories' colours.
var categories: Dictionary[String, Color] = {}
var error: String = ""

static var _shared: SocialMatcher

## The table the project ships, loaded once and shared.
static func shared() -> SocialMatcher:
	if _shared == null:
		_shared = SocialMatcher.new()
	return _shared

func _init(path: String = TABLE_PATH) -> void:
	if not path.is_empty():
		load_table(path)

func load_table(path: String) -> bool:
	if not FileAccess.file_exists(path):
		error = "No socials table at " + path
		return false
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		error = path + " is not a JSON object"
		return false
	var table: Dictionary = parsed
	socials.clear()
	categories.clear()
	var colours: Variant = table.get("categories", {})
	if colours is Dictionary:
		for key: Variant in colours:
			categories[str(key)] = Color.from_string(str(colours[key]), Color(0.46, 0.44, 0.37))
	for entry: Variant in table.get("socials", []):
		if not entry is Dictionary:
			continue
		var social: Dictionary = entry
		var name: String = str(social.get("name", ""))
		if name.is_empty() or socials.has(name):
			continue
		socials[name] = social
	return true

## The social's entry in the table, or an empty one.
func social(name: String) -> Dictionary:
	return socials.get(name, {})

func category_of(name: String) -> String:
	return str(social(name).get("category", ""))

func colour_of(category: String) -> Color:
	return categories.get(category, Color(0.46, 0.44, 0.37))
