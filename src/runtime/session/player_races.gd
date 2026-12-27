class_name PlayerRaces
extends JsonStore

const DEFAULT_PATH: String = "user://play/players.json"
const SECTION: String = "players"
const ABOUT: String = "The race of each player this install has seen MUME give one for, by name. Stays on this machine, never sent."
const VERBS: PackedStringArray = ["is", "sits", "lies", "stands", "rests", "sleeps"]
const TITLE: String = "title"
const EXAMINE: String = "examine"
const WHOIS: String = "whois"
const RANKS: PackedStringArray = [TITLE, EXAMINE, WHOIS]
const EXAMINED: String = "^(\\S+ the .+) is in .+ condition\\.$"
const LEVELLED: String = "^(\\S+)(?: .*)? is an? level \\S+ (.+)$"

var catalogue: CreatureCatalogue = null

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
	var known: Dictionary = entries.get(key_of(given), {})
	var race: String = str(known.get("race", "")) if rank_of(known) > RANKS.find(TITLE) else shown_race(mob)
	if race.is_empty():
		race = str(known.get("race", ""))
	if race.is_empty() and (given.begins_with("*") or not given.contains(" ")):
		race = catalogue.match_in(given, catalogue.player_races, false)
	return race

static func rank_of(known: Dictionary) -> int:
	return RANKS.find(str(known.get("from", "")))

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
	return catalogue.race_titled(" ".join(title))

func listen(intel: SkillIntelState, capture: ExamineCapture, quiet: QuietRead) -> void:
	intel.people_read.connect(hear_people)
	intel.whois_read.connect(hear_whois)
	capture.replied.connect(hear_look)
	quiet.ended.connect(hear_quiet)

func hear_mob(mob: Dictionary) -> void:
	if RoomChars.is_player(mob):
		learn(key_of(str(mob.get("name", ""))), shown_race(mob), TITLE)

func hear_people(list: PlayerList, source: String) -> void:
	if source != PlayerList.WHO:
		return
	for person: PlayerList.Person in list.people:
		var key: String = key_of(person.name)
		learn(key, titled("%s %s" % [person.name, person.about], key), TITLE)

func hear_whois(lines: PackedStringArray) -> void:
	for line: String in lines:
		var found: RegExMatch = WordLists.compiled(LEVELLED).search(line.strip_edges())
		if found == null:
			continue
		var words: PackedStringArray = found.get_string(2).trim_suffix(".").split(" ", false)
		for length: int in [2, 1]:
			var race: String = catalogue.race_titled(" ".join(words.slice(0, length)))
			if not race.is_empty():
				learn(key_of(found.get_string(1)), race, WHOIS)
				return
		return

func hear_look(_target: Dictionary, _command: String, text: String) -> void:
	for line: String in text.split("\n"):
		var found: RegExMatch = WordLists.compiled(EXAMINED).search(line.strip_edges())
		if found != null:
			var shown: String = found.get_string(1)
			var key: String = key_of(shown.get_slice(" ", 0))
			learn(key, titled(shown, key), EXAMINE)

func hear_quiet(reply: Dictionary) -> void:
	var command: String = str(reply.get("text", ""))
	if str(reply.get("status", "")) == "done" and not ExamineCapture.examine_target(command).is_empty():
		hear_look({}, command, "\n".join(PackedStringArray(TypedRead.arr_of(reply.get("lines", [])))))

func learn(key: String, race: String, from: String) -> void:
	if key.is_empty() or race.is_empty():
		return
	var known: Dictionary = entries.get(key, {})
	if rank_of(known) > RANKS.find(from) or (known.get("race", "") == race and known.get("from", "") == from):
		return
	entries[key] = {"race": race, "from": from}
	touch(key)
