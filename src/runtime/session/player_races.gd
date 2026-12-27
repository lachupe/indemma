class_name PlayerRaces
extends JsonStore

const DEFAULT_PATH: String = "user://play/players.json"
const SECTION: String = "players"
const ABOUT: String = "The race of each player this install has seen MUME give one for, by name. Stays on this machine, never sent."
const NOT_A_RACE: PackedStringArray = ["slayer", "bane", "friend", "killer", "foe", "hater", "lover"]
const VERBS: PackedStringArray = ["is", "sits", "lies", "stands"]
const LISTED: String = "^\\s+(?:(?:\\[[^\\]]*\\]|<[^>]*>)\\s*)?(\\S+ the .+)$"
const EXAMINED: String = "^(\\S+ the .+) is in .+ condition\\.$"
const LEVELLED: String = "^(\\S.*?) is an? level \\S+ (.+) \\S+\\.$"
const SEXED: String = "^(\\S.*?) is an? (?:\\S+ )?(?:fe)?male (.+)\\.$"
const PLAIN: String = "^(\\S.*?) is an? (.+)\\.$"

var catalogue: CreatureCatalogue = null
var _listed: RegEx = RegEx.create_from_string(LISTED)
var _examined: RegEx = RegEx.create_from_string(EXAMINED)
var _levelled: RegEx = RegEx.create_from_string(LEVELLED)
var _sexed: RegEx = RegEx.create_from_string(SEXED)
var _plain: RegEx = RegEx.create_from_string(PLAIN)

func _init() -> void:
	name = "PlayerRaces"
	path = ""
	local_path = DEFAULT_PATH
	section = SECTION
	about = ABOUT
	persist = false

static func key_of(player_name: String) -> String:
	return CreatureCatalogue.own_name(player_name).to_lower()

func race_of(mob: Dictionary) -> String:
	var given: String = str(mob.get("name", "")).strip_edges()
	var key: String = key_of(given)
	var race: String = shown_race(mob)
	if race.is_empty() and entries.has(key):
		race = str(entries[key].get("race", ""))
	if race.is_empty() and (given.begins_with("*") or not given.contains(" ")):
		race = catalogue.match_in(given, catalogue.player_races, false)
	return race

func shown_race(mob: Dictionary) -> String:
	var given: String = str(mob.get("name", ""))
	var key: String = key_of(given)
	if key.is_empty():
		return ""
	var race: String = titled(given, key)
	return race if not race.is_empty() else titled(str(mob.get("desc", "")), key)

func titled(text: String, key: String) -> String:
	var words: PackedStringArray = text.replace("*", "").get_slice(",", 0).get_slice("(", 0).split(" ", false)
	if words.size() < 3 or words[0].to_lower() != key or words[1] != "the":
		return ""
	var title := PackedStringArray()
	for word: String in words.slice(2):
		if word in VERBS:
			break
		title.append(word.trim_suffix("."))
	if title.size() > 1 and title[1].to_lower() in NOT_A_RACE:
		return ""
	for length: int in [2, 1]:
		if title.size() >= length:
			var race: String = catalogue.race_titled(" ".join(title.slice(0, length)))
			if not race.is_empty():
				return race
	return ""

func hear_mob(mob: Dictionary) -> void:
	if RoomChars.is_player(mob):
		learn(key_of(str(mob.get("name", ""))), shown_race(mob))

func hear_lines(text: String) -> void:
	for raw: String in AnsiText.strip(text).split("\n"):
		var line: String = raw.strip_edges(false, true)
		if line.contains("\"") or line.contains(" '"):
			continue
		var titled_line: RegExMatch = _listed.search(line)
		if titled_line == null:
			titled_line = _examined.search(line)
		if titled_line != null:
			var shown: String = titled_line.get_string(1)
			var key: String = key_of(shown.get_slice(" ", 0))
			learn(key, titled(shown, key))
		else:
			hear_whois(line)

func hear_whois(line: String) -> void:
	for form: RegEx in [_levelled, _sexed, _plain]:
		var found: RegExMatch = form.search(line)
		if found == null:
			continue
		var who: String = found.get_string(1)
		if form == _plain and not is_full_name(who):
			return
		var race: String = catalogue.race_titled(found.get_string(2))
		if not race.is_empty():
			learn(key_of(who), race)
			return

static func is_full_name(who: String) -> bool:
	for word: String in who.split(" ", false):
		if word != "of" and word != "the" and word.left(1) != word.left(1).to_upper():
			return false
	return true

func learn(key: String, race: String) -> void:
	if key.is_empty() or race.is_empty() or str(entries.get(key, {}).get("race", "")) == race:
		return
	entries[key] = {"race": race}
	touch(key)
