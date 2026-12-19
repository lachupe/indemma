class_name InfoCommands
extends RefCounted

const PATH: String = "res://data/ui/info_commands.json"

class Hit:
	var mode: String = ""
	var tab: String = ""
	var words: PackedStringArray = []
	var rest: String = ""

var cast_command: String = ""
var cast_shortest: String = ""
var commands: Array[Dictionary] = []
var spells: Array[Dictionary] = []

static var _shipped: InfoCommands = null

static func shipped() -> InfoCommands:
	if _shipped == null:
		_shipped = InfoCommands.new()
		_shipped.load_file(PATH)
	return _shipped

func load_file(path: String) -> bool:
	var parsed: Dictionary = TypedRead.dict_of(JsonFile.read(path))
	commands.clear()
	spells.clear()
	if parsed.is_empty():
		push_warning("InfoCommands: %s is missing or is not a JSON object; no reply goes to the information window" % path)
		return false
	var cast: Dictionary = TypedRead.dict(parsed, "cast")
	cast_command = TypedRead.text(cast, "command").to_lower()
	cast_shortest = TypedRead.text(cast, "shortest", cast_command).to_lower()
	for row: Variant in TypedRead.arr(parsed, "commands"):
		commands.append(TypedRead.dict_of(row))
	for row: Variant in TypedRead.arr(parsed, "spells"):
		spells.append(TypedRead.dict_of(row))
	spells.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return TypedRead.text(a, "spell").length() > TypedRead.text(b, "spell").length())
	return true

static func abbreviates(word: String, command: String, shortest: String) -> bool:
	return not word.is_empty() and word.length() >= shortest.length() and command.begins_with(word)

func match_line(raw_command: String) -> Hit:
	var trimmed: String = raw_command.strip_edges()
	var words: PackedStringArray = trimmed.to_lower().split(" ", false)
	if words.is_empty():
		return null
	var head: String = words[0]
	var rest: String = trimmed.substr(trimmed.find(" ") + 1).strip_edges() if trimmed.find(" ") >= 0 else ""
	if not cast_command.is_empty() and abbreviates(head, cast_command, cast_shortest):
		var spoken: String = rest.to_lower().replace("'", "").replace("\"", "").strip_edges()
		for row: Dictionary in spells:
			var spell: String = TypedRead.text(row, "spell").to_lower()
			if not spell.is_empty() and (spoken == spell or spoken.begins_with(spell + " ")):
				return _hit(row, words, spoken.substr(spell.length()).strip_edges())
		return null
	for row: Dictionary in commands:
		var command: String = TypedRead.text(row, "command").to_lower()
		if abbreviates(head, command, TypedRead.text(row, "shortest", command).to_lower()):
			return _hit(row, words, rest)
	return null

static func _hit(row: Dictionary, words: PackedStringArray, rest: String) -> Hit:
	var made := Hit.new()
	made.mode = TypedRead.text(row, "mode")
	made.tab = TypedRead.text(row, "tab")
	made.words = words
	made.rest = rest
	return made
