class_name CharSheet
extends Node

# The character's figures that GMCP does not carry, as MMapper reads them off MUME's replies to
# `stat`, `score` and `info` (docs/specs/mmapper_frontend_protocol_spec.md, MMapper.Char):
#
#     MMapper.Char.Stat    ob, db, pb, armour, wimpy, mood, alert, neededXp, neededTp, gold,
#                          affects, wounds (and condition, wp where MUME said them)
#     MMapper.Char.Score   `reply` "score" (the pools only) or "info" (the whole sheet): abilities,
#                          ob, db, pb, armour, pools, mood, wimpy, xp, tp, renown, wp, neededXp,
#                          neededTp, gold, silver, copper, language, swim, climb, effects, wounds
#                          and, from an MMapper of 2026-10-02 on, the head of the sheet: sex, race,
#                          age {years, months, days}, played, session, name, title, level, height,
#                          weight, perception {vision, hearing, smell}, alertness, alignment,
#                          welcome [], war (who(), progress(), senses(), alignment(), welcome())
#     MMapper.Char.Burden  pounds, word
#     MMapper.Char.Languages  languages [{name, knowledge, speaking}], speaking: the reply to a bare
#                          `change language` (languages())
#     MMapper.Char.Abilities  {unmodified|unaffected|reference: {str, int, wis, dex, con, wil, per}}: the
#                          replies to the quiet `info MMAB <set> %b|%G|%B` (FEAT.30), one set each,
#                          merged into the section "ability_sets" (ability_set())
#     MMapper.Char.Level   level, xp, neededXp, tp, neededTp: the reply to the quiet request
#                          `info MMXP ...` (CharLevelRequest); CharVitals reads it for the XP line,
#                          and it is kept here too, for the time it came
#
# Each package is kept as a section ("stat", "score", "burden", "level") with the time it arrived.
# A Stat, Burden or Level replaces its section; a Score is merged into it, as MMapper merges it for
# replay, so that a one-line `score` refreshes the pools without dropping what the last `info` said.
# A figure MUME did not state is absent, never zero.
#
# Each figure also keeps the time a reply last stated it, section by section, because a merged
# Score is only as fresh as the reply that stated each of its figures: a one-line `score` restates
# the pools, not the abilities an `info` gave an hour ago. value() takes the newest statement of a
# figure, and age_of() says how old the figures a part of the character sheet shows are, which is
# that part's freshness dot (TODO 10.4, src/runtime/hud/character_sheet.gd). mark_stale() casts doubt on
# figures something has likely changed since -- a piece of gear worn or removed, a new mood --
# until a reply states them again.
#
# The effects on the character are kept beside it, in `affects` (CharAffects, for the affects row under the
# player's frame): MMapper's own list where it sends one, else stat's list and the affect events together.
#
# The character sheet reads it; CharVitals.wimpy() reads the sheet's `wimpy`, the one copy.

signal changed(section: String)
signal stated(part: String, keys: Array, full: bool)

## A new wimpy figure (not a section: `changed` stays the sections').
signal wimpy_changed

const PACKAGES: Dictionary = {
	Protocol.MMAPPER_CHAR_STAT: "stat",
	Protocol.MMAPPER_CHAR_SCORE: "score",
	Protocol.MMAPPER_CHAR_BURDEN: "burden",
	Protocol.MMAPPER_CHAR_LEVEL: "level",
	Protocol.MMAPPER_CHAR_LANGUAGES: "languages",
	Protocol.MMAPPER_CHAR_ABILITIES: "ability_sets",
}
## The sections a package adds to rather than replaces: a one-line `score` keeps what `info` said, and
## each ability set comes alone.
const MERGED: PackedStringArray = ["score", "ability_sets"]
## MUME's three other sets of abilities (https://mume.org/help/abilities), as MMapper names them.
const ABILITY_SETS: PackedStringArray = ["unmodified", "unaffected", "reference"]

## How long a figure is fresh (the sheet's green dot), and after how long it is stale (red); yellow
## between. The user's choice for TODO 10.4 (2026-09-30).
const FRESH_S: float = 120.0
const STALE_S: float = 600.0

## The words of who(), the parts of an age and of the perception, and the words of progress(): the
## names MMapper's JSON has.
const WHO_WORDS: PackedStringArray = ["name", "title", "sex", "race", "height", "weight", "language"]
const AGE_PARTS: PackedStringArray = ["years", "months", "days"]
const AGE_TABLE_SOURCE: String = "https://mume.org/help/age"
const AGE_STARTS: PackedInt32Array = [18, 24, 32, 40, 50, 65, 90]
const AGE_ANCIENT: int = 100
const SENSES: PackedStringArray = ["vision", "hearing", "smell"]
const PROGRESS_WORDS: PackedStringArray = ["played", "session", "war"]

## Section name -> the payload as merged so far.
var sections: Dictionary = {}
## Section name -> when it last arrived, in seconds since the engine started.
var received_at: Dictionary = {}
## How many of each package arrived, for the stubs and the tests.
var received: Dictionary = {"stat": 0, "score": 0, "burden": 0, "level": 0, "languages": 0, "ability_sets": 0}
## Section name -> {figure: when a reply last stated it there}, in the same seconds.
var stated_at: Dictionary = {}
var _order: Dictionary[String, Dictionary] = {}
var _arrival: int = 0
var stat_answers: int = 0
## Section name -> {figure: true} for the figures mark_stale() cast doubt on there, until a reply
## states them again.
var doubted: Dictionary = {}
## The effects on the character (TODO 8.2): MMapper's own list, or until it comes the one kept here from the
## player's affect events and each stat's list. It listens on the same link and is cleared with the sheet.
var affects := CharAffects.new()
var timers := SpellTimers.new()
## Hunger and thirst as MUME's lines tell them (FIX.188): up on the need lines, down on eating and drinking.
var needs := CharNeeds.new()

var last_info: float = -INF
var last_bonuses: float = -INF
var last_marked: float = -INF
var _link: MumeLink = null

func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		PackageRouter.of(_link).off(receive)
	_link = link
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each(PACKAGES.keys() + [Protocol.MMAPPER_CHAR_WIMPY, Protocol.MMAPPER_CHAR_NEEDS], receive)
	affects.listen(link)

func _init() -> void:
	needs.clock = now

func receive(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_CHAR_STAT or package == Protocol.MMAPPER_CHAR_SCORE or package == Protocol.MMAPPER_CHAR_WIMPY:
		if payload is Dictionary:
			note_wimpy(payload)
		if package == Protocol.MMAPPER_CHAR_WIMPY:
			return
	if package == Protocol.MMAPPER_CHAR_NEEDS:
		needs.receive(package, payload)
		return
	if not PACKAGES.has(package) or not payload is Dictionary:
		return
	var part: String = PACKAGES[package]
	var fields: Dictionary = (payload as Dictionary).duplicate(true)
	var full: bool = fields.get("reply") == "info" and fields.has("abilities") and not Protocol.cut_short(fields)
	if full:
		last_info = now()
	if fields.has_all(["ob", "db", "pb"]):
		last_bonuses = now()
	if part == "stat" and fields.get("affects") is Array and not Protocol.cut_short(fields):
		timers.reconcile(fields.affects)
	var stated_keys: Array = fields.keys()
	var adds: bool = sections.has(part) and (part in MERGED or Protocol.cut_short(fields))
	if adds and Protocol.cut_short(fields):
		for key: Variant in fields.keys():
			if fields[key] is Array:
				fields.erase(key)
	fields.erase("complete")
	_arrival += 1
	if part == "stat" and fields.has_all(["ob", "db", "pb"]):
		stat_answers += 1
	var order: Dictionary[String, int] = {}
	if adds and _order.has(part):
		order = _order[part]
	_order[part] = order
	var at: float = now()
	var times: Dictionary = {}
	var doubts: Dictionary = {}
	if adds:
		var merged: Dictionary = sections[part]
		merged.merge(fields, true)
		times = stated_at.get(part, {})
		doubts = doubted.get(part, {})
	for key: Variant in fields:
		order[key] = _arrival
		times[key] = at
		doubts.erase(key)
	if adds:
		fields = sections[part]
	sections[part] = fields
	stated_at[part] = times
	doubted[part] = doubts
	received_at[part] = at
	received[part] = int(received[part]) + 1
	stated.emit(part, stated_keys, full)
	changed.emit(part)

## The hit points below which the character flees, as the last `stat`, `info` or MMapper.Char.Wimpy said (0: fights to
## the death), or -1 while none has. Only as fresh as that reply: `change wimpy` changes it without MMapper publishing
## anything until the next one.
var wimpy: float = -1.0
## How many packages have stated the wimpy, changed or not: the wimpy badge that sent `change wimpy` waits for this
## to go up (ModeBadges). Kept through clear().
var wimpy_serial: int = 0

func note_wimpy(fields: Dictionary) -> void:
	var said: Variant = fields.get("wimpy")
	if not (said is float or said is int) or float(said) < 0.0:
		return
	wimpy_serial += 1
	if float(said) != wimpy:
		wimpy = float(said)
		wimpy_changed.emit()

## The newest value of `key` in any section, or null while no reply has stated it. Where two
## sections state it (`ob` in both stat and score), the one that stated it last wins, by the
## figure's own time: a one-line `score` after a `stat` leaves stat's OB the newest.
func value(key: String) -> Variant:
	var part: String = newest_part(key)
	return (sections[part] as Dictionary)[key] if not part.is_empty() else null

## The section that stated `key` last, or "" while none has.
func newest_part(key: String) -> String:
	var best: String = ""
	var best_order: int = -1
	var best_time: float = -INF
	for part: String in sections:
		if not (sections[part] as Dictionary).has(key):
			continue
		var rank: int = int((_order.get(part, {}) as Dictionary).get(key, 0))
		var at: float = float((stated_at.get(part, {}) as Dictionary).get(key, -INF))
		if at > best_time or (at == best_time and rank > best_order):
			best_time = at
			best = part
			best_order = rank
	return best

## One section's payload as merged so far, or an empty Dictionary.
func section(which: String) -> Dictionary:
	return sections.get(which, {})

## Seconds since the section `which` last arrived, or -1 while it never has.
func age(which: String) -> float:
	if not received_at.has(which):
		return -1.0
	return maxf(0.0, now() - float(received_at[which]))

## Seconds since a reply last stated `key`, or -1 while none has.
func key_age(key: String) -> float:
	var part: String = newest_part(key)
	if part.is_empty():
		return -1.0
	return maxf(0.0, now() - float((stated_at.get(part, {}) as Dictionary).get(key, now())))

## Whether the newest statement of `key` is in doubt (mark_stale()).
func doubtful(key: String) -> bool:
	var part: String = newest_part(key)
	return not part.is_empty() and (doubted.get(part, {}) as Dictionary).has(key)

## How old the known figures among `keys` are: the oldest one's age; INF while any of them is in
## doubt (mark_stale()); -1 while no reply has stated any of them. A part of the character sheet
## takes its dot from this, through dot().
func age_of(keys: PackedStringArray) -> float:
	var oldest: float = -1.0
	for key: String in keys:
		var said: float = key_age(key)
		if said < 0.0:
			continue
		if doubtful(key):
			return INF
		oldest = maxf(oldest, said)
	return oldest

## An age from age() or age_of() as the sheet's dot: "never" (hollow), "fresh" (green, up to
## FRESH_S), "aging" (yellow, up to STALE_S) or "stale" (red: older, or in doubt).
static func dot(age_s: float) -> String:
	if age_s < 0.0:
		return "never"
	if age_s <= FRESH_S:
		return "fresh"
	if age_s <= STALE_S:
		return "aging"
	return "stale"

## Something has likely changed what section `which` says since MUME said it -- a piece of gear
## worn or removed, a new mood -- so its figures are in doubt until a reply states them again. Only
## those of `keys` where given; in every section with `which` "".
func mark_stale(which: String, keys: PackedStringArray = []) -> void:
	var marked: bool = false
	for part: String in sections:
		if not which.is_empty() and part != which:
			continue
		if not doubted.has(part):
			doubted[part] = {}
		var doubts: Dictionary = doubted[part]
		for key: Variant in sections[part]:
			if (keys.is_empty() or str(key) in keys) and not doubts.has(key):
				doubts[key] = true
				marked = true
	if marked:
		changed.emit(which)

# -- The head of the sheet (TODO 10.4) -----------------------------------------------------------------
#
# What `info` says of who the character is, by the names MMapper's JSON has (camelCase where two
# words meet, as neededXp; none of these has two). Every field is optional: a `score` carries
# none of them, an `info` may lack some, and what MUME did not state is left out of what these
# return -- never a zero, an empty word or something the client worked out. Each is the newest
# statement, as value() gives it, and ages with key_age() and age_of() like every other figure.

## A word MUME stated under `key`, or "" while no reply has (or it was not a word).
func stated_word(key: String) -> String:
	var said: Variant = value(key)
	return said as String if said is String else ""

## The whole numbers of `names` in the object stated under `key` (age, perception): only those the
## reply gave. JSON's numbers arrive as floats; they are whole here.
func stated_numbers(key: String, names: PackedStringArray) -> Dictionary:
	var out: Dictionary = {}
	var said: Variant = value(key)
	if not said is Dictionary:
		return out
	for part: String in names:
		var figure: Variant = (said as Dictionary).get(part)
		if figure is float or figure is int:
			out[part] = int(figure)
	return out

## Who the character is: `name`, `title`, `sex`, `race`, `height`, `weight`, `language` (MUME's
## words), `level` (a number; the newest of the sheet's and MMapper.Char.Level's) and `age`
## ({years, months, days}, each only if stated). Only what a reply stated is in it.
func who() -> Dictionary:
	var out: Dictionary = {}
	for key: String in WHO_WORDS:
		var word: String = stated_word(key)
		if not word.is_empty():
			out[key] = word
	var level: Variant = value("level")
	if level is float or level is int:
		out["level"] = int(level)
	var years: Dictionary = stated_numbers("age", AGE_PARTS)
	if not years.is_empty():
		out["age"] = years
	return out

## An age from who() in words, "19 years, 6 months", or "" for none.
static func age_words(years: Variant) -> String:
	var parts: PackedStringArray = []
	if years is Dictionary:
		for part: String in AGE_PARTS:
			if (years as Dictionary).has(part):
				var count: int = int((years as Dictionary)[part])
				parts.append("%d %s" % [count, part.trim_suffix("s") if count == 1 else part])
	return ", ".join(parts)

static func age_factor(race: String, subrace: String) -> float:
	var kind: String = race.to_lower()
	var sort: String = subrace.to_lower()
	if kind in ["dwarf", "orc", "troll", "half-elf"]:
		return 2.0
	if kind == "hobbit" or kind.contains("menor") or kind.contains("menór"):
		return 1.5
	if kind == "bear":
		return 1.0
	if kind == "man" and not sort.is_empty():
		return 1.5 if sort.contains("nadan") or sort.contains("menor") or sort.contains("menór") else 1.0
	if kind == "elf":
		if sort.contains("silvan"):
			return 2.5
		if sort.contains("sinda"):
			return 3.0
		if sort.contains("noldo"):
			return 3.5
	return 0.0

static func age_stage(age: Variant, race: String, subrace: String) -> Dictionary:
	var factor: float = age_factor(race, subrace)
	if factor <= 0.0 or not age is Dictionary or not (age as Dictionary).has("years"):
		return {}
	var years: float = float((age as Dictionary)["years"]) + float((age as Dictionary).get("months", 0)) / 12.0
	var bounds: PackedInt32Array = []
	for start: int in AGE_STARTS:
		bounds.append(floori(start * factor))
	bounds.append(floori(AGE_ANCIENT * factor))
	var stage: int = 1
	while stage < bounds.size() and years >= bounds[stage]:
		stage += 1
	if stage == bounds.size():
		return {"stage": stage, "share": 0.0, "from": bounds[stage - 1], "to": -1}
	var from: int = bounds[stage - 1]
	var to: int = bounds[stage]
	return {"stage": stage, "share": clampf((years - from) / float(to - from), 0.0, 1.0), "from": from, "to": to}

## Time played and the acts of war: `played` and `session` in MUME's words ("4 hours", "10 mins"),
## and `war`, the sentence "You are not known for any acts of war." (absent for a character with war
## points, whose sentence is `renown`). Only what a reply stated is in it.
func progress() -> Dictionary:
	var out: Dictionary = {}
	for key: String in PROGRESS_WORDS:
		var word: String = stated_word(key)
		if not word.is_empty():
			out[key] = word
	return out

## The senses: `perception` ({vision, hearing, smell}, signed) and `alertness` in lower case, with
## `alertness_from` naming who said it. Three say the alertness -- `info` (Score's `alertness`),
## `stat` (Stat's `alert`) and MUME's own GMCP Char.Vitals (`modes`, where given) -- and the one
## that said it last wins; said at the same moment, GMCP before stat before info, since GMCP is the
## one that follows a change by itself. Only what was stated is in it.
func senses(modes: CharModes = null) -> Dictionary:
	var out: Dictionary = {}
	var perception: Dictionary = stated_numbers("perception", SENSES)
	if not perception.is_empty():
		out["perception"] = perception
	var best_age: float = INF
	if modes != null and not modes.word("alertness").is_empty():
		out["alertness"] = modes.word("alertness")
		out["alertness_from"] = "vitals"
		best_age = modes.age("alertness")
	for source: Array in [["alert", "stat"], ["alertness", "info"]]:
		var word: String = stated_word(source[0])
		var said: float = key_age(source[0])
		if word.is_empty() or said >= best_age:
			continue
		out["alertness"] = word.to_lower()
		out["alertness_from"] = source[1]
		best_age = said
	return out

## One of ABILITY_SETS as MUME last gave it, {str, int, ...}; empty while it was never asked for.
func ability_set(which: String) -> Dictionary:
	var said: Variant = section("ability_sets").get(which)
	return said if said is Dictionary else {}

## Seconds since MUME last gave the set `which`, or -1 while it never has.
func ability_set_age(which: String) -> float:
	var at: Variant = (stated_at.get("ability_sets", {}) as Dictionary).get(which)
	return maxf(0.0, now() - float(at)) if at != null else -1.0

## The alignment's sentence, as MUME words it, or "" while no reply has stated it.
## The languages and how well each is known (0-100), in MUME's order, as {name, knowledge, speaking}; empty while
## no `change language` has listed them.
func languages() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var listed: Variant = section("languages").get("languages")
	if listed is Array:
		for row: Variant in listed:
			if row is Dictionary and str((row as Dictionary).get("name", "")) != "":
				out.append({"name": str(row["name"]), "knowledge": int(CharVitals.number(row.get("knowledge"), 0.0)),
					"speaking": bool(row.get("speaking", false))})
	return out

func alignment() -> String:
	return stated_word("alignment")

## The places the character is welcome in, in MUME's order and words; empty while no reply has
## stated any (value("welcome") is then null: MUME says nothing of a character welcome nowhere).
func welcome() -> PackedStringArray:
	var out: PackedStringArray = []
	var said: Variant = value("welcome")
	if said is Array:
		for place: Variant in said:
			if place is String:
				out.append(place)
	return out

## Whether a section is older than STALE_S or any of its figures is in doubt. False while it never
## came: nothing is known of it to be stale.
func stale(which: String) -> bool:
	if not sections.has(which):
		return false
	return age(which) > STALE_S or not (doubted.get(which, {}) as Dictionary).is_empty()

## The link went away: nothing observed outlives it.
func clear() -> void:
	last_info = -INF
	last_bonuses = -INF
	last_marked = -INF
	sections.clear()
	received_at.clear()
	stated_at.clear()
	_order.clear()
	doubted.clear()
	affects.clear()
	timers.clear()
	needs.clear()
	wimpy = -1.0
	changed.emit("")

## Seconds from anywhere: the session's clock where SessionReaders.use_clock() gave one.
var clock: Callable = Callable()

func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0
