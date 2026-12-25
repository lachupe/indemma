class_name MmapperCommands
extends RefCounted

const DEFAULT_PREFIX: String = "_"
const PREFIXES: String = "!%&'()*+,-./:<=>?@[\\]^_`|~"
const DOORS: Dictionary[String, String] = {"open": "open", "close": "close", "lock": "lock", "unlock": "unlock", "pick": "pick",
	"rock": "throw rock", "bash": "bash", "break": "cast 'break door'", "block": "cast 'block door'", "knock": "knock"}
const LEAST: Dictionary[String, int] = {"open": 2, "close": 3, "lock": 3, "unlock": 3, "config": 4, "connect": 4, "dirs": 3, "disconnect": 4,
	"edits": 3, "group": 2, "help": 2, "hotkey": 3, "mark": 3, "room": 2, "search": 3, "set": 2, "tasks": 3, "time": 2, "timer": 5, "vote": 2}
const ORDER: PackedStringArray = ["help", "open", "close", "lock", "unlock", "pick", "rock", "bash", "break", "block", "knock", "timer", "map",
	"set", "tasks", "edits", "back", "config", "connect", "dirs", "disconnect", "remove-secret-door-names", "generate-base-map", "search", "time",
	"lookexits", "vote", "mark", "room", "group", "hotkey"]
const DIRECTIONS: PackedStringArray = ["north", "south", "east", "west", "up", "down"]
const INSTEAD: Dictionary[String, String] = {
	"back": "MMapper's queue of steps does not exist here",
	"connect": "click the link mark at the top",
	"disconnect": "click the link mark at the top and choose Disconnect",
	"dirs": "#travel ROOM walks to a room, and the large map finds one by its name",
	"search": "the large map finds a room by its name",
	"time": "the game shows MUME's time by itself",
	"hotkey": "#bind KEY=COMMAND binds a key",
	"config": "the settings hold it",
	"mark": "the map belongs to the game: #createticket TEXT reports what is wrong in this room",
	"room": "the map belongs to the game: #createticket TEXT reports what is wrong in this room",
}
const SECONDS_MOST: int = 86400

class Turned extends RefCounted:
	var command: String = ""
	var values: Dictionary = {}
	var to_mume: bool = false
	var answer: String = ""
	var bad: bool = false

	static func runs(line: String, data: Dictionary = {}) -> Turned:
		var turned := Turned.new()
		turned.command = line
		turned.values = data
		return turned

	static func sends(line: String) -> Turned:
		var turned: Turned = runs(line)
		turned.to_mume = true
		return turned

	static func says(text: String, wrong: bool = false) -> Turned:
		var turned := Turned.new()
		turned.answer = text
		turned.bad = wrong
		return turned

var on: bool = false
var prefix: String = DEFAULT_PREFIX
var remember: Callable
var names: Callable

func _init(valid_name: Callable) -> void:
	names = valid_name

func settings() -> Dictionary:
	return {"mmapper_commands": {"on": on, "prefix": prefix}}

func restore(kept: Dictionary) -> void:
	var held: Dictionary = TypedRead.dict(kept, "mmapper_commands")
	on = TypedRead.flag(held, "on", false)
	prefix = TypedRead.text(held, "prefix", DEFAULT_PREFIX)
	if not may_lead(prefix):
		prefix = DEFAULT_PREFIX

func use(wanted: bool, mark: String) -> void:
	on = wanted
	if may_lead(mark):
		prefix = mark
	if remember.is_valid():
		remember.call()

static func may_lead(mark: String) -> bool:
	return mark.length() == 1 and PREFIXES.contains(mark)

func takes(line: String) -> bool:
	return on and line.begins_with(prefix)

static func meant(word: String) -> String:
	for full: String in ORDER:
		if word == full or (LEAST.has(full) and word.length() >= LEAST[full] and full.begins_with(word)):
			return full
	return ""

func turned(line: String) -> Turned:
	var words: PackedStringArray = line.substr(1).split(" ", false)
	if words.is_empty():
		return Turned.says(help())
	var word: String = meant(words[0].to_lower())
	var rest: PackedStringArray = words.slice(1)
	if word.is_empty():
		return Turned.says("%s%s is no command of MMapper's; %shelp lists what works here. Nothing was sent." % [prefix, words[0], prefix], true)
	if DOORS.has(word):
		return _door(word, rest)
	match word:
		"timer":
			return _timer(rest)
		"map":
			if rest.size() == 2 and shortens(rest[0], "goto"):
				return Turned.runs("#goto $0", {"0": rest[1]})
		"set":
			return _lead(rest)
		"help":
			return Turned.says(help())
	var why: String = INSTEAD.get(word, "")
	return Turned.says("%s%s is MMapper's own and does nothing here%s. Nothing was sent." % [prefix, " ".join(PackedStringArray([word]) + rest),
		"" if why.is_empty() else ": " + why], true)

func _door(action: String, rest: PackedStringArray) -> Turned:
	if rest.is_empty():
		return Turned.sends("%s $door" % DOORS[action])
	var side: String = rest[0].to_lower()
	if rest.size() > 1 or not Array(DIRECTIONS).any(func(way: String) -> bool: return way.begins_with(side)):
		return Turned.says("%s%s [north|south|east|west|up|down]. Nothing was sent." % [prefix, action], true)
	return Turned.sends("%s ${map.door.%s} %s" % [DOORS[action], side.left(1), side])

func _timer(rest: PackedStringArray) -> Turned:
	var usage: String = "%stimer countdown NAME SECONDS [TEXT] · %stimer list · %stimer remove NAME" % [prefix, prefix, prefix]
	var words: PackedStringArray = rest.slice(1) if rest.size() > 1 and shortens(rest[0], "add") else rest
	if words.is_empty():
		return Turned.says(usage, true)
	if words.size() > 1 and not names.call(words[1]):
		return Turned.says("A timer's name is letters, digits, _ . and -, a letter first. " + usage, true)
	if shortens(words[0], "countdown"):
		if words.size() < 3 or not words[2].is_valid_int() or int(words[2]) < 1 or int(words[2]) > SECONDS_MOST:
			return Turned.says(usage, true)
		var text: String = " ".join(words.slice(3))
		var told: String = "%s is over%s" % [words[1], "" if text.is_empty() else ": $0"]
		return Turned.runs("#in %s (%d) {#show notice %s;#print %s}" % [words[1], int(words[2]) * 1000, told, told], {"0": text})
	if shortens(words[0], "list"):
		return Turned.runs("#in")
	if shortens(words[0], "remove") and words.size() == 2:
		return Turned.runs("#in %s=" % words[1])
	if shortens(words[0], "clear"):
		return Turned.says("Timers are taken away one by one here. " + usage, true)
	if shortens(words[0], "simple"):
		return Turned.says("A timer that counts up does not exist here. " + usage, true)
	return Turned.says(usage, true)

static func shortens(word: String, full: String) -> bool:
	return not word.is_empty() and full.begins_with(word.to_lower())

func _lead(rest: PackedStringArray) -> Turned:
	if rest.is_empty() or not "prefix".begins_with(rest[0].to_lower()):
		return Turned.says("%sset prefix [CHARACTER]" % prefix, true)
	if rest.size() == 1:
		return Turned.says("MMapper commands start with %s" % prefix)
	var mark: String = rest[1]
	if mark.length() == 3 and mark[0] == mark[2] and mark[0] in ["'", "\""]:
		mark = mark[1]
	if rest.size() > 2 or not may_lead(mark):
		return Turned.says("The prefix is one of %s" % " ".join(PREFIXES.split("")), true)
	use(on, mark)
	return Turned.says("MMapper commands start with %s now" % prefix)

func help() -> String:
	return "\n".join(PackedStringArray([
		"MMapper commands that work here:",
		"  %s [DIRECTION]: the door that way, by its name where it is known; without a direction the current door" % " ".join(DOORS.keys().map(func(word: String) -> String: return prefix + word)),
		"  %stimer countdown NAME SECONDS [TEXT] · %stimer list · %stimer remove NAME" % [prefix, prefix, prefix],
		"  %smap goto ID · %sset prefix CHARACTER · %shelp" % [prefix, prefix, prefix],
		"The client's own commands: #help"]))
