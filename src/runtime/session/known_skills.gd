class_name KnownSkills
extends Node

# The skills and spells the character knows (TODO 8.13 step 6, docs/current/session-and-protocol.md, "Action rules" and "Place actions and doors"): the general `prac`
# table as MMapper publishes it, MMapper.Char.Skills {sessionsLeft, rows [{name, knowledge, trained, difficulty,
# class, mana, casting}], paged, complete}, kept by name in the table's order. The knowledge is MUME's word (Bad ...
# Superb), never a percentage. A place action's `requires` and the door row's skills read it through ActionFacts
# (take_skills()); the slot buttons beside the fight line show the character's own from it (ActionButtons), and the
# skills window (SkillsList, skills_window.gd) lists it in any room. A teacher's percentages (Guild.Teacher's column,
# Guild.Practised's "Your knowledge is now 64%.") are kept beside it in `pct`, the one exact figure MUME gives.
#
# Three answers, as everywhere in the action rules: a name in the table is known; a name not in a table that came
# whole is not known; anything else (no table yet, or one the pager cut) is unknown, and unknown hides nothing.
#
# The table arrives only after a `prac`, and MMapper never sends one by itself. So this node asks, quietly, through
# `reader` (QuietRead, the client's one way out for its own reads), and only while this client drives. It only ever
# reads: the one command it sends is `prac`, bare. It asks twice only (the user, 2026-10-02: "No need to send prac on level up",
# "just keep an action to send one after 'first room' after login"):
#
#   - once a session, after the character's first room has come once it is in the game (Room.Info, MUME's own
#     word for where the character stands; the session state alone says `playing` on the character's name already),
#     unless a table MMapper replayed is there already;
#   - when the player asks for it himself: "Refresh skills" in the slots' menu (request()).
#
# Nothing else is ever sent by itself: not on a level, not after practising, not on a timer. What is known is kept
# up without sending: a `prac` the player types himself is read as any other (beside a guildmaster it answers with
# the teacher's table, away from one with the general table), MMapper.Guild.Practised makes the practised skill
# known at once (its row, with no word yet: beside a teacher MUME gives a percentage, never its word), and a
# teacher's table (MMapper.Guild.Teacher) makes known whatever it shows sessions taken in.
#
# Never more than one request is outstanding: until its table comes, MMapper says the read is over, or
# ANSWER_SECONDS have passed, nothing else goes (`clock`, seconds, is there for that wait alone; the tests give
# their own).
#
# The request goes as MMapper.Input.Quiet (docs/current/session-and-protocol.md, "Transcript filter and quiet reads"); the reply is
# hidden: MMapper sends the `prac`, answers MUME's pager and keeps the table out of the transcript, the table comes
# as MMapper.Char.Skills as always, and MMapper.Input.Reply ends the wait (on_read()). A read it refused, or that
# failed, is not sent again: the table stays unknown until "Refresh skills". ask() is the one place that sends.

signal changed

const REQUEST: String = "prac"
## How long a request waits for its table before another may go.
const ANSWER_SECONDS: float = 10.0

## A skill improved by use since the last table (MMapper.Char.Improved): its knowledge word may have moved. Name,
## lower case -> true; emptied by the next table.
var improved: Dictionary = {}
## The skill the player last used from a slot and when, in seconds: MUME's "Yes! You're beginning to get the idea."
## names none, and it is that one's.
var last_used: String = ""
var last_used_at: float = -1.0
## How long after a use an unnamed improvement is still taken for it, in seconds.
const IMPROVED_WINDOW: float = 60.0

## Name, lower case -> {name (as MUME wrote it), knowledge, mana (-1 where MUME gave none), class, casting,
## difficulty, trained (false for the table's `*`), kind ("spell" or "skill" where a teacher's table said, else "")},
## in the table's order.
var rows: Dictionary = {}
## The percentage a teacher last gave, name (lower case) -> whole number: the knowledge column of his table
## (MMapper.Guild.Teacher) or "Your knowledge is now 64%." after a practice (MMapper.Guild.Practised). The general
## table gives only a word, so this is the one exact figure; it outlives a new table (take_table()) and is trusted
## only while it lies in the band of the word that table gives (exact_pct()).
var pct: Dictionary = {}

## MUME's knowledge words and the percentages each stands for, lowest first (docs/references/mume-misc-info.md,
## "How good you know skill", updated 27.10.2025): word -> [lowest, highest]; Superb is 101% and up.
const BANDS: Dictionary = {"awful": [1, 15], "bad": [16, 30], "poor": [31, 45], "average": [46, 60],
	"fair": [61, 70], "good": [71, 80], "very good": [81, 90], "excellent": [91, 100], "superb": [101, 101]}
## A table has arrived; and it came whole (the pager did not cut it).
var known: bool = false
var whole: bool = false
## The practice sessions left, as the last table or teacher said; -1 while none did.
var sessions_left: int = -1
## How many tables have arrived, and how many requests have gone out.
var received: int = 0
var sent: int = 0

## The way out: MMapper's quiet command.
var reader: QuietRead
## Seconds, from a clock that only goes forward; the tests give their own.
var clock: Callable
var playing: bool = false
## The request owed for coming into the game has not gone yet: no room has come, or this client was not driving.
var due: bool = false
## A room has come since the character came into the game.
var room_seen: bool = false
## When the request still unanswered went; -1 for none.
var asked_at: float = -1.0

func _init() -> void:
	name = "KnownSkills"

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each([Protocol.MMAPPER_CHAR_SKILLS, Protocol.MMAPPER_GUILD_PRACTISED, Protocol.MMAPPER_GUILD_TEACHER,
		Protocol.MMAPPER_CHAR_IMPROVED, Protocol.ROOM_INFO], receive)
	router.on_session_state(on_session_state)

func receive(package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	match package:
		Protocol.MMAPPER_CHAR_SKILLS:
			take_table(payload)
		Protocol.MMAPPER_GUILD_PRACTISED:
			take_practised(payload)
		Protocol.MMAPPER_GUILD_TEACHER:
			take_teacher(payload)
		Protocol.MMAPPER_CHAR_IMPROVED:
			take_improved(payload)
		Protocol.ROOM_INFO:
			room_seen = true
			ask_if_due()

## The general table: what is known is replaced by it. One cut short changes the lines it has and takes none away.
func take_table(fields: Dictionary) -> void:
	if not own_table(fields):
		return
	var previous: Dictionary = rows
	rows = rows.duplicate() if Protocol.cut_short(fields) else {}
	for one: Variant in fields.get("rows", []):
		if not one is Dictionary:
			continue
		var row: Dictionary = one
		var key: String = str(row.get("name", "")).strip_edges().to_lower()
		if key.is_empty():
			continue
		var mana: Variant = row.get("mana")
		var kept: Dictionary = previous.get(key, {})
		rows[key] = {"name": str(row.get("name", "")).strip_edges(), "knowledge": str(row.get("knowledge", "")).strip_edges(),
			"mana": float(mana) if mana is int or mana is float else -1.0,
			"class": str(row.get("class", "")), "casting": str(row.get("casting", "")),
			"difficulty": str(row.get("difficulty", "")), "trained": bool(row.get("trained", true)),
			"kind": str(kept.get("kind", ""))}
	known = true
	improved = {}
	var complete: bool = bool(fields.get("complete", true))
	if not complete and whole:
		rows = previous.merged(rows, true)
	whole = whole or complete
	take_sessions(fields)
	received += 1
	due = false
	asked_at = -1.0
	changed.emit()

static func own_table(fields: Dictionary) -> bool:
	var left: Variant = fields.get("sessionsLeft")
	return left is int or left is float

## A skill improved by use: the one MUME named, else the one last used from a slot within IMPROVED_WINDOW.
func take_improved(fields: Dictionary) -> void:
	var named: Variant = fields.get("skill")
	var key: String = str(named).strip_edges().to_lower() if named is String else ""
	if key.is_empty() and not last_used.is_empty() and now() - last_used_at <= IMPROVED_WINDOW:
		key = last_used
	if key.is_empty() or improved.has(key):
		return
	improved[key] = true
	changed.emit()

## The player used a skill from a slot (ActionButtons.used).
func note_used(skill: String) -> void:
	last_used = skill.strip_edges().to_lower()
	last_used_at = now()

## Whether the skill improved by use since the last table: its word may be out of date.
func improved_since(skill: String) -> bool:
	return improved.has(skill.strip_edges().to_lower())

## A practice (MMapper.Guild.Practised): the skill is known from now on. Nothing is sent; a refusal changes nothing.
func take_practised(fields: Dictionary) -> void:
	if fields.has("refused"):
		return
	var added: bool = add_row(str(fields.get("name", "")), "")
	if take_pct(str(fields.get("name", "")), fields.get("knowledgePct")) or added:
		changed.emit()

## A teacher's table (MMapper.Guild.Teacher): what it shows sessions taken in, or any knowledge of, is known. It
## also answers a request that was made beside the teacher: nothing is outstanding any more.
func take_teacher(fields: Dictionary) -> void:
	var waited: bool = asked_at >= 0.0
	asked_at = -1.0
	take_sessions(fields)
	var kind: String = {"spells": "spell", "skills": "skill"}.get(str(fields.get("kind", "")), "")
	var added: bool = false
	for one: Variant in fields.get("rows", []):
		if not one is Dictionary:
			continue
		var row: Dictionary = one
		var key: String = str(row.get("name", "")).strip_edges().to_lower()
		if CharVitals.number(row.get("used"), 0.0) > 0.0 or CharVitals.number(row.get("knowledgePct"), 0.0) > 0.0:
			added = add_row(str(row.get("name", "")), kind) or added
			added = take_pct(key, row.get("knowledgePct")) or added
		if rows.has(key) and not kind.is_empty() and str(rows[key].get("kind", "")) != kind:
			rows[key]["kind"] = kind
			added = true
	if added or waited:
		changed.emit()

func take_sessions(fields: Dictionary) -> void:
	var left: Variant = fields.get("sessionsLeft")
	if left is int or left is float:
		sessions_left = int(left)

## A name heard of beside a teacher, not in the table yet: known, with no word for how well. False where it was
## there already, or is no name.
func add_row(skill: String, kind: String) -> bool:
	var key: String = skill.strip_edges().to_lower()
	if key.is_empty() or rows.has(key):
		return false
	rows[key] = {"name": skill.strip_edges(), "knowledge": "", "mana": -1.0, "class": "", "casting": "", "difficulty": "",
		"trained": true, "kind": kind}
	return true

## A teacher's percentage for the skill; false where it is none or the same as kept.
func take_pct(skill: String, value: Variant) -> bool:
	var key: String = skill.strip_edges().to_lower()
	if key.is_empty() or not (value is int or value is float):
		return false
	var whole: int = int(value)
	if int(pct.get(key, -1)) == whole:
		return false
	pct[key] = whole
	return true

## The percentages MUME's word stands for, [lowest, highest]; [] for a word not in BANDS.
static func band(word: String) -> Array:
	return BANDS.get(word.strip_edges().to_lower(), [])

## The teacher's percentage for the skill where it still fits the word the last table gives (or where the table
## gives no word), else -1: a skill improved by use since moves past it, and the band is all that is known.
func exact_pct(skill: String) -> int:
	var key: String = skill.strip_edges().to_lower()
	if not pct.has(key):
		return -1
	var value: int = int(pct[key])
	var range_of: Array = band(knowledge(key))
	if range_of.is_empty() or (value >= int(range_of[0]) and (value <= int(range_of[1]) or int(range_of[0]) > 100)):
		return value
	return -1

## Whether the skill is a spell: a teacher's table said so, or the general table gives it a mana cost or a casting
## time, which MUME gives spells alone.
func is_spell(skill: String) -> bool:
	var row: Dictionary = rows.get(skill.strip_edges().to_lower(), {})
	var kind: String = str(row.get("kind", ""))
	if not kind.is_empty():
		return kind == "spell"
	return float(row.get("mana", -1.0)) >= 0.0 or not str(row.get("casting", "")).is_empty()

## What is known, to be kept between sessions (SkillsList): the rows, the teacher's percentages and the sessions.
func snapshot() -> Dictionary:
	return {"rows": rows.duplicate(true), "pct": pct.duplicate(), "sessionsLeft": sessions_left, "whole": whole}

## Whether the character knows the skill or spell: ActionFacts.YES, NO or UNSAID.
func knows(skill: String) -> int:
	if rows.has(skill.strip_edges().to_lower()):
		return ActionFacts.YES
	return ActionFacts.NO if known and whole else ActionFacts.UNSAID

## MUME's word for how well ("Fair"), "" where it is not in the table.
func knowledge(skill: String) -> String:
	return str((rows.get(skill.strip_edges().to_lower(), {}) as Dictionary).get("knowledge", ""))

## The mana MUME's table gives for a spell, -1 where it gives none or the name is not in it.
func mana(skill: String) -> float:
	return float((rows.get(skill.strip_edges().to_lower(), {}) as Dictionary).get("mana", -1.0))

## MMapper.Session.State: a character coming into the game owes one request, which goes with its first room.
func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	var now_playing: bool = state.playing
	if now_playing and not playing:
		playing = true
		due = not known
	if now_playing:
		ask_if_due()
	elif state.gone() or (not now_playing and not state.game.is_empty()):
		playing = false
		due = false
		room_seen = false
		asked_at = -1.0

## The request owed for coming into the game goes once the character's first room has come.
func ask_if_due() -> void:
	if due and playing and room_seen and not known and ask(AutoCommands.SOURCE_SKILLS):
		due = false

## The player asks for the table himself ("Refresh skills"); false where it did not go.
func request() -> bool:
	var went: bool = ask()
	if went:
		changed.emit()
	return went

## Whether a request is unanswered and still waited for.
func outstanding() -> bool:
	return asked_at >= 0.0 and now() - asked_at < ANSWER_SECONDS

## Sends the quiet `prac` now, if a character is in the game and none is outstanding; false where it did not go.
## The one place a request leaves from: through QuietRead, as MMapper.Input.Quiet (the spec's
## section 36). `source`: the automation that asks, said in the Log (FIX.213);
## "" for the player's own "Refresh skills", which writes no line.
func ask(source: String = "") -> bool:
	if not playing or reader == null or (outstanding() and not (source.is_empty() and reader.holds(REQUEST))):
		return false
	if reader.ask_dialog(REQUEST, on_read, source) == QuietRead.Way.NONE:
		return false
	sent += 1
	asked_at = now()
	return true

## MMapper.Input.Reply for the quiet `prac`: the read is over. The table itself came before it, as
## MMapper.Char.Skills or a teacher's (take_table(), take_teacher()); the reply's lines are not read here. Whatever
## the status, nothing is outstanding any more, and nothing is sent again by itself.
func on_read(_reply: Dictionary) -> void:
	if asked_at < 0.0:
		return
	asked_at = -1.0
	changed.emit()

func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0

## The link went away, or the character left the game: nothing observed outlives it.
func forget(_reason: String = "") -> void:
	var had: bool = known or not rows.is_empty()
	rows = {}
	pct = {}
	known = false
	whole = false
	sessions_left = -1
	if had:
		changed.emit()
