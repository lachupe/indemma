class_name RoomRows
extends RefCounted

const UNFOLD: StringName = &"unfold"
const YOU: String = "YOU"
const ARROW: String = " → "
const HOLDS_NAMED: int = 4
const UPRIGHT: PackedStringArray = ["", "standing", "fighting", "riding"]
const LYING_STATES: PackedStringArray = ["incapacitated", "stunned", "mortally", "dying", "dead"]
const POSTURES: PackedStringArray = ["resting", "sleeping", "sitting", "lying"]
const PLAIN_FLAGS: PackedStringArray = ["opponent"]

static var _fight := RegEx.create_from_string("(?i),?\\s+(?:trying to fight|fighting)\\s+((?-i:you\\b|YOU\\b|You\\b|an? |the |\\*|\\p{Lu})[^,.()!]*)")
static var _ending := RegEx.create_from_string("(?:\\s*\\([^()]*\\))*[.!]?\\s*$")
static var _article := RegEx.create_from_string("(?i)^(?:an?|the|some)\\s+")
static var _star := RegEx.create_from_string("(?i)\\*(?:an? |the )?[^*]*$")
static var _wields := RegEx.create_from_string(",\\s+wielding\\s+([^,]+?)(?:,|(?=\\s*\\()|(?=\\.?$))")
static var _rides := RegEx.create_from_string(",?\\s+riding\\s+([^,.()]+)")
static var _here := RegEx.create_from_string("(?<!who)(?<!that)(?<!which),?\\s+(?:(?:is|are)\\s+(?:(standing|lying|resting|sleeping|sitting)\\s+)?|stands?\\s+)here\\b,?")
static var _laid_here := RegEx.create_from_string("\\s+(?:(?:is|are)\\s+(?:lying\\s+|standing\\s+)?|stands?\\s+|lies?\\s+|(?:has|have) been (?:left|placed|set|dropped)\\s+|is mounted\\s+)here\\b,?")
static var _stands_at := RegEx.create_from_string("\\s+(?:stands?|lies?)(?=\\s+(?:in|on|at|against|by|near|beside)\\s)")
static var _marks := RegEx.create_from_string("(?i)\\s*\\((glowing|red aura|shrouded|shrouded and glowing|hidden|invisible|linkless)\\)")
static var _corpse := RegEx.create_from_string("(?i)^((?:corpse|remains|skeleton) of )(?:an? |the )?")

static func fight_clause(line: String) -> RegExMatch:
	return _fight.search(line)

static func foe_said(mob: Dictionary) -> String:
	if RoomChars.fights_you(mob):
		return YOU
	var foe: Variant = mob.get("fighting")
	if foe is String:
		return foe
	return TypedRead.text(mob, "fighting_said")

static func live_sentence(mob: Dictionary) -> String:
	var given: Variant = mob.get("desc")
	var line: String = AnsiText.strip(str(given)).strip_edges() if given is String else ""
	if line.is_empty() or not mob.has("fighting"):
		return line
	var clause: RegExMatch = fight_clause(line)
	if not RoomChars.in_combat(mob):
		return line if clause == null else line.left(clause.get_start()) + line.substr(clause.get_end())
	var foe: String = foe_said(mob)
	if foe.is_empty():
		return line
	if clause == null:
		var ending: RegExMatch = _ending.search(line)
		return line.left(ending.get_start()) + ", fighting " + foe + line.substr(ending.get_start())
	if same_name(clause.get_string(1), foe):
		return line
	return line.left(clause.get_start(1)) + foe + line.substr(clause.get_end(1))

static func same_name(said: String, known: String) -> bool:
	var one: String = RoomChars.plain_name(said)
	var other: String = RoomChars.plain_name(known)
	if one == "you" or other == "you":
		return one == other
	return one == other or one.contains(other) or other.contains(one)

static func bare(words: String) -> String:
	return _article.sub(words.strip_edges(), "")

static func subject_of(line: String, named: String) -> PackedStringArray:
	var whole: String = line.trim_suffix(".")
	var at: int = whole.findn(named) if not named.is_empty() else -1
	if at < 0:
		return ["", "", whole]
	var before: String = whole.left(at)
	var after: String = whole.substr(at + named.length())
	var subject: String = whole.substr(at, named.length())
	var star: RegExMatch = _star.search(before)
	var close: int = after.find("*")
	if star != null and close >= 0:
		subject = before.substr(star.get_start()) + subject + after.left(close + 1)
		before = before.left(star.get_start())
		after = after.substr(close + 1)
	return [_article.sub(before, ""), subject, after]

static func clean(words: String) -> String:
	return words.strip_edges().trim_prefix(",").trim_suffix(",").strip_edges()

static func person(mob: Dictionary) -> Dictionary:
	var row: Dictionary = InfoBar.person_row(mob)
	var line: String = TypedRead.text(row, "sentence")
	var named: String = TypedRead.text(row, "name")
	var attacker: bool = RoomChars.fights_you(mob)
	var danger: Color = HudStyle.ink(null, &"danger")
	var plain: Color = danger if attacker else HudStyle.ink(null, &"text")
	var dim: Color = danger if attacker else HudStyle.ink(null, &"text_dim")
	var colour: Color = row["colour"]
	var split: PackedStringArray = subject_of(line, named) if not line.is_empty() else PackedStringArray(["", named, ""])
	var word: String = TypedRead.text(row, "word")
	row["word"] = "" if word in RoomChars.name_words(mob) else word
	if split[1].is_empty():
		row["runs"] = [[split[2], colour, false], [row["tail"], dim, false]]
		return row
	var rest: String = split[2]
	var states: PackedStringArray = []
	for found: RegExMatch in _marks.search_all(rest):
		states.append(found.get_string(1).to_lower())
	rest = _marks.sub(rest, "", true)
	for flag: Variant in TypedRead.arr(mob, "flags"):
		if str(flag) not in PLAIN_FLAGS and str(flag) not in states:
			states.append(str(flag))
	var weapon: String = RoomChars.weapon(mob)
	var held: RegExMatch = _wields.search(rest)
	if held != null:
		if weapon.is_empty() and not RoomChars.unarmed(mob):
			weapon = held.get_string(1)
		rest = rest.left(held.get_start()) + rest.substr(held.get_end())
	var foe: String = ""
	var clause: RegExMatch = fight_clause(rest)
	if clause != null:
		foe = YOU if clause.get_string(1).strip_edges().to_lower() == "you" else bare(clause.get_string(1))
		rest = rest.left(clause.get_start()) + rest.substr(clause.get_end())
	var mount: String = TypedRead.text(mob, "mount_name")
	var ride: RegExMatch = _rides.search(rest)
	if ride != null:
		mount = bare(ride.get_string(1))
		rest = rest.left(ride.get_start()) + rest.substr(ride.get_end())
	var posture: String = ""
	var head: String = ""
	var here: RegExMatch = _here.search(rest)
	if here != null:
		head = clean(rest.left(here.get_start()))
		posture = here.get_string(1)
		rest = rest.substr(here.get_end())
	var flavour: String = clean(rest)
	posture = posture_of(mob, posture, flavour)
	var runs: Array = [[split[0], plain, false], [split[1], colour, true]]
	add(runs, " ", head, plain)
	if not weapon.is_empty():
		add(runs, " ", "(%s)" % bare(weapon), dim)
	add(runs, " · ", " · ".join(states), HudStyle.ink(null, &"warning"))
	var role: String = TypedRead.text(mob, "role")
	if not role.is_empty() and not line.to_lower().contains(role.to_lower()):
		add(runs, " · ", role, HudStyle.ink(null, &"title"))
	add(runs, " on ", mount, plain)
	add(runs, " ", posture, plain)
	add(runs, ARROW, foe, danger if foe == YOU else HudStyle.ink(null, &"text"))
	add(runs, " ", flavour, dim)
	var rider: String = TypedRead.text(mob, "rider_name")
	if not rider.is_empty() and not flavour.contains("ridden by"):
		add(runs, " ", "ridden by " + rider, dim)
	runs.append([row["tail"], dim, false])
	row["runs"] = runs
	var foe_id: Variant = mob.get("fighting")
	if foe_id is int or foe_id is float:
		row["foe"] = TypedRead.int_val(foe_id)
	row["alone"] = attacker or RoomChars.is_player(mob) or RoomChars.in_combat(mob) or not foe.is_empty() or not mount.is_empty() \
		or not rider.is_empty() or not role.is_empty() or not RoomChars.labels_of(mob).is_empty()
	return row

static func posture_of(mob: Dictionary, said: String, flavour: String) -> String:
	var position: String = TypedRead.text(mob, "position").strip_edges().to_lower()
	if said == "standing":
		said = ""
	if said == "lying" and flavour.get_slice(" ", 0).to_lower() in LYING_STATES:
		said = ""
	if position not in UPRIGHT:
		return "" if flavour.to_lower().contains(position) else position
	return "" if position == "standing" and said in POSTURES else said

static func add(runs: Array, before: String, words: String, colour: Color) -> void:
	if words.is_empty():
		return
	runs.append([before, RoomList.DOT_COLOUR if before == ARROW else colour, false])
	runs.append([words, colour, words == YOU])

static func words_of(row: Dictionary) -> String:
	var said: String = ""
	for run: Array in TypedRead.arr(row, "runs"):
		said += str(run[0])
	return said

static func people(entries: Array[Dictionary], apart: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for mob: Dictionary in entries:
		if not InfoBar.person_name(mob).is_empty():
			rows.append(person(mob))
	return folded(rows, apart)

static func folded(rows: Array[Dictionary], apart: Dictionary) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for row: Dictionary in rows:
		row["members"] = [row["key"]]
		var last: Dictionary = kept[-1] if not kept.is_empty() else {}
		if not last.is_empty() and may_fold(last, apart) and may_fold(row, apart) and words_of(last) == words_of(row):
			var members: Array = last["members"]
			members.append(row["key"])
			last["times"] = TypedRead.int_of(last, "times", 1) + TypedRead.int_of(row, "times", 1)
			continue
		kept.append(row)
	for row: Dictionary in kept:
		var times: int = TypedRead.int_of(row, "times", 1)
		if times > 1:
			var runs: Array = row["runs"]
			runs.insert(mini(2, runs.size()), [" ×%d" % times, HudStyle.ink(null, &"title"), false, UNFOLD])
	return kept

static func may_fold(row: Dictionary, apart: Dictionary) -> bool:
	return not TypedRead.flag(row, "alone") and not apart.has(row["key"])

static func things(objects: Array[Dictionary], apart: Dictionary) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for place: int in range(objects.size()):
		var row: Dictionary = thing(objects[place], place)
		if not row.is_empty():
			rows.append(row)
	return folded(rows, apart)

static func thing(object: Dictionary, place: int) -> Dictionary:
	var made: Array[Dictionary] = InfoBar.thing_rows([object] as Array[Dictionary])
	if made.is_empty():
		return {}
	var row: Dictionary = made[0]
	row["key"] = TypedRead.int_of(object, "index", place)
	row["times"] = maxi(TypedRead.int_of(object, "count", 1), 1)
	row["tail"] = ""
	var target: String = TypedRead.text(object, "target")
	row["word"] = target if target.contains(".") else ""
	var plain: Color = HudStyle.ink(null, &"text")
	var dim: Color = HudStyle.ink(null, &"text_dim")
	var line: String = TypedRead.text(row, "sentence")
	var named: String = TypedRead.text(row, "name")
	var split: PackedStringArray = subject_of(line, named) if not line.is_empty() else PackedStringArray(["", named, ""])
	if split[1].is_empty():
		split = PackedStringArray(["", split[2], ""])
	var corpse: RegExMatch = _corpse.search(split[1])
	if corpse != null:
		split[0] += corpse.get_string(1)
		split[1] = split[1].substr(corpse.get_end())
	var rest: String = _stands_at.sub(_laid_here.sub(split[2], ""), "")
	var runs: Array = [[split[0], dim, false], [split[1], plain, true]]
	add(runs, " ", clean(rest), dim)
	add(runs, " · ", TypedRead.text(row, "state"), plain)
	var held: String = holds_words(TypedRead.arr(object, "holds"))
	add(runs, " · holds ", held, dim)
	row["runs"] = runs
	row["alone"] = not held.is_empty()
	return row

static func holds_words(items: Array) -> String:
	var names: PackedStringArray = []
	for item: Variant in items:
		if not item is Dictionary:
			continue
		var one: Dictionary = item
		var named: String = bare(TypedRead.text(one, "name"))
		if named.is_empty():
			continue
		var count: int = TypedRead.int_of(one, "count", 1)
		names.append("%s ×%d" % [named, count] if count > 1 else named)
	if names.size() <= HOLDS_NAMED:
		return ", ".join(names)
	return "%s +%d more" % [", ".join(names.slice(0, HOLDS_NAMED)), names.size() - HOLDS_NAMED]
