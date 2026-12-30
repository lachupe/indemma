class_name ActionModel
extends RefCounted

# What the character can do now (TODO 8.13, docs/current/session-and-protocol.md, "Action rules"): one place that says of an action
# whether it is available, useless or blocked, in which words, and by which rule. Since step 2 (2026-10-01) the
# fight line, the slots, the order row and the fight's keys ask it before they send (press()); it builds no command,
# and it keeps nobody's wait.
#
# The rules are data: data/ui/action_rules.json, the rows of section 1 with MUME's lines and their sources. A row
# holds when every fact of its `when` holds; a yes-or-no fact holds only when it was said (ActionFacts.UNSAID
# never matches), so the model never blocks on a guess. The rows are read in the file's order and the first that
# holds decides. An action no row speaks of is available, and marked unverified.
#
# The facts come in as an ActionFacts, plain values the app layer hands down; the session layer names nothing
# above it. The facts of one action's target go beside them as a dictionary (state_of()'s `target`):
#   kind (none, creature, player, ally, follower, mount, self), fighting, opponent, engaged, bashed, attacked,
#   known, item, fight_spell as yes or no; mana_cost as a figure; dir or ahead for the way of a move;
#   action, to say what a slot holds ("bash" for a slot with the bash skill; a slot is a cast otherwise).
#
# Beside the rules:
#   - timed states (the file's `states`): heard() takes MUME's text; a begin line sets the state's fact to yes
#     until its end line ("Your head stops stinging.") or, failing that, its `expire` seconds;
#   - learnt refusals: refused(action, line) marks the action blocked (useless for an "already" line) in MUME's
#     own words until any fact changes or `refusal_seconds` pass, and keeps the line for the report;
#   - MMapper's own word of a refusal (step 3): refused_event() takes MMapper.Char.Refused {action, reason, text,
#     target, dir} and learns it by its ACTION and its REASON code, with no matching of text; a door's refusal is
#     about the door its `dir` names, a sentence that names no command is the answer to the press just sent. Refusals
#     are never learnt from the terminal's text; where a reply package and the event tell one sentence it is counted
#     once (count_once()). `refusal_heard` tells whoever waits for MUME;
#   - no riding there (the user, 2026-10-01: "only entering a noride room is a problem"): the exits whose room
#     takes no mounts are the facts' (MMapper.Map.Position) and what MUME's own refusal taught for this room and
#     side this session (noride_ways()); line_sent() is told every line that goes to MUME, and for a step that way
#     while riding says "No riding there: dismount first" on the reason line. The step is sent all the same;
#   - the override (the user, 2026-10-01): may_send() refuses a verified block the first time and lets a second
#     press of the same action within `override_seconds` through. An unverified block is only a warning and is
#     sent; walking and flee are sent always (the file's `always_send`). A held block (bashed, a delayed command)
#     is sent: MUME keeps the command and runs it when the state ends, and the player may want to press ahead. A
#     useless answer is sent too, with its quiet reason: only a verified block that is not held stops a press;
#   - the deliberate pause (step 2b; a row's `"override": "pause"`: an attack on a friend, or on one not to be
#     angered): a press sooner than pause_min after the last press of that action at that target only begins the
#     wait again, a press between pause_min and pause_max after it is sent. Mashing the key never gets through;
#   - press(): the one question a button or a key asks before it sends. It answers may_send(), remembers the press
#     (a refusal MUME words within `answer_seconds` is then learnt as that action's, heard()), and emits `noticed`
#     with the words to show when the press was stopped, overridden, held by MUME, useless, or sent against an
#     unverified rule;
#   - the report of a wrong block: report_wrong_block() makes one line the user can copy, keeps it in `reports`,
#     prints it, emits `reported` and appends it to `report_path` (user://action_reports.log).
#
#   - the ranking (step 4, data/ui/smart_panel.json): ranked() says which actions are the right thing now, in
#     the file's order, and which could be armed; choose() picks the large button and its two alternatives;
#   - armed actions (step 5; the user, 2026-10-01, option A): arm() only remembers that the player wants an action
#     lit when its moment comes; settle_armed() marks it lit once its row holds and the action is available, and
#     ends it when its target is gone; tick() ends it after its seconds, update() when the room changes. An armed
#     action is plain data and a highlight. **Nothing in this file sends a command, armed or not.**
#
#   var model := ActionModel.new()
#   model.load_rules()
#   model.watch(&"assist", {"kind": "ally", "fighting": true})
#   model.changed.connect(...)
#   model.update(ActionFacts.from({...}))          # whenever a source changes
#   model.state_of(&"assist")                       # {status, reason, mume, source, verified, held, rule, ...}

## The watched actions whose answer changed, once per change.
signal changed(actions: PackedStringArray)
## The facts were taken again, whether or not an answer changed.
signal updated
## A report of a wrong block was made (report_wrong_block()).
signal reported(line: String)
## A press (press()) met a block or a useless answer: `answer` is state_of()'s with `action`, `target`, `sent`
## (whether the command goes all the same) and `line` (the words to show). Not emitted for a plain send, nor for
## an action that is always sent.
signal noticed(action: StringName, answer: Dictionary)

## An armed action was armed, lit, or ended: `why` is armed, lit, time, room, gone, cancel or sent.
signal armed_changed(key: String, why: String)
## MUME refused a command, as MMapper reports it (refused_event()): {action (the rules' id, "" where MUME's
## sentence names none and nothing was just pressed), reason (MMapper's code), text (MUME's line), target, dir (the
## full word, "" for none), answered (it answers a press or a step of this client's), learnt, counted}.
signal refusal_heard(event: Dictionary)

const DOOR_FREEING_VERBS: PackedStringArray = ["unlock", "pick", "bash"]
const BREAK_DOOR_SPELL: String = "'break door'"
const RULES_PATH: String = "res://data/ui/action_rules.json"
const RANKING_PATH: String = "res://data/ui/smart_panel.json"
## Why arm() refused.
const NEVER_PLAYERS: String = "never against players"
const NEVER_FRIENDS: String = "never against a friend"
const ARMED_FULL: String = "three are armed already"
const ARMED_ALREADY: String = "armed already"
const POSSIBLE_NOW: String = "possible now: press it"
const NOT_ARMABLE: String = "cannot be armed"
const AVAILABLE: String = "available"
const USELESS: String = "useless"
const BLOCKED: String = "blocked"
const STATUSES: PackedStringArray = [AVAILABLE, USELESS, BLOCKED]
const EVERY_ACTION: String = "*"
const TARGET_PREFIX: String = "target_"
## What of an answer makes it another answer (the `changed` signal compares these).
const ANSWER_KEYS: PackedStringArray = ["status", "reason", "held", "verified", "rule", "mume"]
## What follows the words of a press that was stopped, overridden, or sent against an unverified block.
const AGAIN_WORDS: String = " · press again to send anyway"
const ANYWAY_WORDS: String = " · sent anyway"
const UNVERIFIED_WORDS: String = " · not verified, sent"
## What follows the short words of a held block, where its row says nothing of its own (`held_words`).
const HELD_WORDS: String = "MUME runs it when that ends"
## A row's `override` that asks for the deliberate pause, and what follows the words of a press it stopped.
const PAUSE: String = "pause"
const PAUSE_WORDS: String = " · pause, then press again"
## MMapper.Char.Refused's `action` for a door's refusal is the door command; the rules know it as the door row's.
const EVENT_ACTIONS: Dictionary[String, String] = {"open": "door.open", "close": "door.close", "lock": "door.lock",
	"unlock": "door.unlock", "pick": "door.pick"}
## MMapper.Char.Refused's reason codes that are no block: the state asked for is the state (useless), MUME keeps
## the command (nothing to learn), and the ride refused.
const REASON_ALREADY: String = "already"
const REASON_QUEUED: String = "queued"
const REASON_NORIDE: String = "noride"
## The rule of a step into a room that takes no mounts.
const NORIDE_RULE: String = "move.noride"
## A noride line that may be the terrain's chance and no flag of the room (MMapper's notes, unverified): not learnt.
const NORIDE_CHANCE: String = "It's too difficult to ride here."
## What the reason line says of a step into a room that takes no mounts, while riding. The step is still sent.
const WALK_WARNING: String = "No riding there: dismount first"

## Seconds from anywhere; a test sets it.
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
## Where report_wrong_block() appends its line; "" for nowhere.
var report_path: String = ""
## The reports made, newest last.
var reports: PackedStringArray = []
## How often MUME refused what the rules called available: {action, rule, line}, for correcting the file.
var contradictions: Array[Dictionary] = []

var override_seconds: float = 1.0
## The deliberate pause: the second press is sent when it comes no sooner than pause_min and no later than
## pause_max after the press before it.
var pause_min: float = 0.4
var pause_max: float = 1.2
var refusal_seconds: float = 30.0
## How long after a press a line of MUME's that a row of the pressed action has is taken as its answer.
var answer_seconds: float = 3.0
## A reply package's word of a refusal and MMapper.Char.Refused for it within this long are one refusal.
var same_seconds: float = 1.5
## How many refusals of MUME's were heard, a sentence that came both ways counted once.
var refusals_heard: int = 0
## Counts up whenever an answer may have changed (the facts, a timed state, a refusal learnt or grown old): what a
## control that keeps the answers it drew compares.
var revision: int = 0
## The last answer `noticed` carried, for the report of a wrong block; empty for none.
var last_notice: Dictionary = {}
var report_prefix: String = "[action-rules]"

## The ranking's rows, in the file's order, and what the flat button says (load_ranking()).
var ranking: Array[Dictionary] = []
var flat_words: String = "{state} · nothing to do"
var flat_states: Dictionary = {}
var armed_seconds: float = 60.0
var armed_most: int = 3
var lit_seconds: float = 2.0
## The armed actions, oldest first: {key, row, do, words, name, figure, room, at, lit_at (-1 while not lit)}.
var _armed: Array[Dictionary] = []

var _rules: Array[Dictionary] = []
var _states: Array[Dictionary] = []
var _fact_types: Dictionary = {}
var _aliases: Dictionary = {}
var _always: Dictionary = {}
var _always_send: PackedStringArray = []
var _named: Dictionary = {}

var _facts: ActionFacts = ActionFacts.new()
## State id -> when it began (the clock's seconds).
var _active: Dictionary = {}
## Action (resolved) -> {line, status, words, rule, signature, at}.
var _refusals: Dictionary = {}
## Action -> the target it is watched with; and its last answer.
var _watched: Dictionary = {}
var _answers: Dictionary = {}
## Action -> when it was last pressed against a block.
var _pressed: Dictionary = {}
## Action -> {at, whom}: its last press against a block that asks for the deliberate pause.
var _paused: Dictionary = {}
## The last press that was sent: {action, target, at}; empty for none.
var _last_press: Dictionary = {}
## The refusal counted last: {key, at, via ("reply" or "event")}.
var _counted: Dictionary = {}
## The last step sent to MUME: {dir, room, at}.
var _last_walk: Dictionary = {}
## "room|direction" -> MUME's line: the ways MUME refused to be ridden, learnt for this session.
var _noride: Dictionary = {}
## The rules' id of an action -> the state rows that name it or every action, in the file's order.
var _rows_of: Dictionary = {}

# -- Loading ---------------------------------------------------------------------------------------------------

func forget() -> void:
	for entry: Dictionary in _armed.duplicate():
		disarm(str(entry["key"]), "session")
	_active.clear()
	_refusals.clear()
	_pressed.clear()
	_paused.clear()
	_last_press = {}
	_counted = {}
	_last_walk = {}
	_noride.clear()
	last_notice = {}
	_answers.clear()
	update(ActionFacts.new())


## Reads the rules file; false, with nothing loaded, when it cannot be read.
func load_rules(path: String = RULES_PATH) -> bool:
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		push_error("ActionModel: %s cannot be read" % path)
		return false
	load_data(parsed as Dictionary)
	return true

func load_data(data: Dictionary) -> void:
	_rules.clear()
	_states.clear()
	_named.clear()
	_rows_of.clear()
	revision += 1
	for one: Variant in data.get("rules", []):
		if one is Dictionary:
			var row: Dictionary = (one as Dictionary).duplicate(true)
			row["actions"] = actions_of(row)
			_rules.append(row)
			for action: String in row["actions"]:
				_named[action] = true
	for one: Variant in data.get("states", []):
		if one is Dictionary:
			_states.append(one as Dictionary)
	_fact_types = data.get("facts", {}) as Dictionary
	_aliases = data.get("aliases", {}) as Dictionary
	_always = data.get("always", {}) as Dictionary
	var model: Dictionary = data.get("model", {}) as Dictionary
	override_seconds = float(model.get("override_seconds", override_seconds))
	refusal_seconds = float(model.get("refusal_seconds", refusal_seconds))
	answer_seconds = float(model.get("answer_seconds", answer_seconds))
	var pause: Variant = model.get("pause_seconds")
	if pause is Array and (pause as Array).size() == 2:
		pause_min = float(pause[0])
		pause_max = float(pause[1])
	_always_send = PackedStringArray(model.get("always_send", []) as Array)
	var report: Dictionary = model.get("report", {}) as Dictionary
	report_prefix = str(report.get("prefix", report_prefix))
	if report_path.is_empty():
		report_path = str(report.get("file", ""))

## A row's actions: its `action` is one id or a list.
static func actions_of(row: Dictionary) -> PackedStringArray:
	var said: Variant = row.get("action")
	if said is Array:
		return PackedStringArray(said as Array)
	return PackedStringArray([str(said)]) if said is String else PackedStringArray()

func rules() -> Array[Dictionary]:
	return _rules

func states() -> Array[Dictionary]:
	return _states

# -- Which rules an action has ---------------------------------------------------------------------------------

## The action the rules know `action` as: `attack` is `kill`, `move.north` is `move`, `slot.2` is `cast`.
func resolve(action: StringName) -> String:
	var id: String = String(action)
	if _aliases.has(id):
		return str(_aliases[id])
	for pattern: Variant in _aliases:
		if matches(id, [pattern]):
			return str(_aliases[pattern])
	return id

## Whether the action is always available on purpose (the file's `always`), and why.
func always_reason(action: StringName) -> String:
	var id: String = String(action)
	for pattern: Variant in _always:
		if matches(id, [pattern]):
			return str(_always[pattern])
	return ""

## Whether any row names the action (by its own id or the one it resolves to).
func has_rules(action: StringName) -> bool:
	return _named.has(resolve(action))

## The way of an action that has one: `move.north`, `escape.west`, or the target's `dir`.
static func direction_of(action: StringName, target: Dictionary) -> String:
	if target.has("dir"):
		return str(target["dir"]).to_lower()
	var id: String = String(action)
	var dot: int = id.rfind(".")
	if dot >= 0 and id.substr(dot + 1) in ActionFacts.DIRECTIONS:
		return id.substr(dot + 1)
	return ""

# -- The answer -----------------------------------------------------------------------------------------------

## Whether `action` can be done now: {status, reason (the short words), mume (MUME's own line, "" when none),
## source, verified, held (blocked, but MUME keeps the command), rule (the row's id, "" for none), until (the
## line that ends a timed state), seconds_left (of a timed state, -1 when not known), needs, offer, learnt}.
## `facts` null means the ones last given to update().
func state_of(action: StringName, facts: ActionFacts = null, target: Dictionary = {}) -> Dictionary:
	var given: ActionFacts = facts if facts != null else _facts
	var about: Dictionary = target if not target.is_empty() or not _watched.has(action) else _watched[action] as Dictionary
	var why: String = always_reason(action)
	if not why.is_empty():
		return answer(AVAILABLE, "", {"source": why, "verified": true, "rule": "always"})
	var id: String = str(about.get("action", resolve(action)))
	var learnt: Dictionary = refusal_of(id, given, about)
	if not learnt.is_empty():
		return answer(str(learnt["status"]), str(learnt["words"]), {"source": "MUME's answer", "verified": true,
			"rule": str(learnt["rule"]), "mume": [learnt["line"]], "learnt": true, "refused": str(learnt.get("reason", ""))})
	var ahead: PackedStringArray = ahead_of(action, given, about)
	for row: Dictionary in state_rows(id):
		if holds(row.get("when", {}) as Dictionary, given, about, ahead):
			var found: Dictionary = answer(str(row["status"]), words_about(row, about), row)
			found["seconds_left"] = seconds_left(row.get("when", {}) as Dictionary)
			return found
	# Nothing said blocks nothing; and the model has verified nothing either.
	return answer(AVAILABLE, "", {"source": "unverified: no rule" if not _named.has(id) else "unverified: no rule holds",
		"verified": false, "rule": ""})

## A row's short words; with `names_target`, the target's name after them: "Friend: Gandalf".
static func words_about(row: Dictionary, target: Dictionary) -> String:
	var words: String = str(row.get("words", ""))
	var title: String = str(target.get("title", ""))
	return "%s: %s" % [words, title] if bool(row.get("names_target", false)) and not title.is_empty() else words

func answer(status: String, reason: String, row: Dictionary) -> Dictionary:
	var lines: Array = row.get("mume", []) as Array
	return {
		"status": status,
		"reason": reason,
		"mume": str(lines[0]) if not lines.is_empty() else "",
		"source": str(row.get("source", "")),
		"verified": bool(row.get("verified", false)),
		"held": bool(row.get("held", false)),
		"held_words": str(row.get("held_words", "")),
		"override": str(row.get("override", "")),
		"rule": str(row.get("id", row.get("rule", ""))),
		"until": str(row.get("until", "")),
		"seconds_left": -1.0,
		"needs": str(row.get("needs", "")),
		"offer": str(row.get("offer", "")),
		"learnt": bool(row.get("learnt", false)),
		# MMapper's reason code of a refusal learnt from its event ("door-locked", "fighting"); "" otherwise.
		"refused": str(row.get("refused", "")),
	}

## The state rows that speak of the rules' action `id`, in the file's order (kept once asked for).
func state_rows(id: String) -> Array:
	if not _rows_of.has(id):
		var found: Array = []
		for row: Dictionary in _rules:
			if str(row.get("kind", "state")) == "state" and names(row, id):
				found.append(row)
		_rows_of[id] = found
	return _rows_of[id]

func names(row: Dictionary, id: String) -> bool:
	var actions: PackedStringArray = row["actions"]
	return id in actions or EVERY_ACTION in actions

func ahead_of(action: StringName, facts: ActionFacts, target: Dictionary) -> PackedStringArray:
	if target.has("ahead"):
		return ActionFacts.words(target["ahead"])
	var direction: String = direction_of(action, target)
	if direction.is_empty():
		return PackedStringArray()
	var found: PackedStringArray = facts.ahead(direction)
	# A way MUME refused to be ridden this session, where the map's flag did not say so.
	if _noride.has(noride_key(facts.room, direction)) and not ActionFacts.NORIDE in found:
		found = found.duplicate()
		found.append(ActionFacts.NORIDE)
	return found

## Whether every entry of a row's `when` holds.
func holds(when: Dictionary, facts: ActionFacts, target: Dictionary, ahead: PackedStringArray) -> bool:
	for name: Variant in when:
		if not fact_holds(str(name), when[name], facts, target, ahead):
			return false
	return true

func fact_holds(name: String, wanted: Variant, facts: ActionFacts, target: Dictionary, ahead: PackedStringArray) -> bool:
	var kind: Dictionary = _fact_types.get(name, {}) as Dictionary
	var of_target: bool = str(kind.get("of", "")) == "target"
	match str(kind.get("type", "")):
		"flag":
			var said: int = target_flag(name, facts, target) if of_target else flag(name, facts)
			return said != ActionFacts.UNSAID and (said == ActionFacts.YES) == bool(wanted)
		"word":
			var word: String = ActionFacts.word(target.get(name.trim_prefix(TARGET_PREFIX))) if of_target \
				else ActionFacts.word(facts.get(name))
			return not word.is_empty() and word in one_or_many(wanted)
		"set":
			var have: PackedStringArray = ahead if name == "ahead" else facts.get(name) as PackedStringArray
			for one: String in one_or_many(wanted):
				if one in have:
					return true
			return false
	return false

static func one_or_many(wanted: Variant) -> PackedStringArray:
	return PackedStringArray(wanted as Array) if wanted is Array else PackedStringArray([str(wanted)])

## A yes-or-no fact, a running timed state counting as a yes.
func flag(name: String, facts: ActionFacts) -> int:
	for state: Dictionary in _states:
		if str(state.get("fact", "")) == name and state_active(str(state["id"])):
			return ActionFacts.YES
	return ActionFacts.tri(facts.get(name))

func target_flag(name: String, facts: ActionFacts, target: Dictionary) -> int:
	if name == "mana_short":
		if target.has("mana_short"):
			return ActionFacts.tri(target["mana_short"])
		var cost: float = ActionFacts.figure(target.get("mana_cost"))
		return ActionFacts.UNSAID if cost < 0.0 or facts.mana < 0.0 else (ActionFacts.YES if facts.mana < cost else ActionFacts.NO)
	return ActionFacts.tri(target.get(name.trim_prefix(TARGET_PREFIX)))

# -- Timed states ---------------------------------------------------------------------------------------------

## A line of MUME's text: a state's begin line starts it, its end line ends it. True when one did. Refusals are not
## learnt from text; they arrive as MMapper.Char.Refused (refused_event()).
func heard(line: String) -> bool:
	return hear_states(AnsiText.plain(line).strip_edges())

## The timed states' part of a line: a begin line starts its state, an end line ends it. True when one did.
func hear_states(text: String) -> bool:
	var took: bool = false
	for state: Dictionary in _states:
		var id: String = str(state["id"])
		if matches(text, state.get("ends", []) as Array) and _active.has(id):
			_active.erase(id)
			took = true
		elif matches(text, state.get("begins", []) as Array):
			_active[id] = now()
			took = true
	if took:
		revision += 1
		recount()
	return took

func rule_named(id: String) -> Dictionary:
	for row: Dictionary in _rules:
		if str(row.get("id", "")) == id:
			return row
	return {}

static func matches(text: String, patterns: Array) -> bool:
	for pattern: Variant in patterns:
		if text == str(pattern) or (str(pattern).contains("*") and text.match(str(pattern))):
			return true
	return false

## Whether the state runs: begun, not ended, and not past its `expire` seconds (0: it never runs out by itself).
func state_active(id: String) -> bool:
	if not _active.has(id):
		return false
	var expire: float = float(state_named(id).get("expire", 0.0))
	return expire <= 0.0 or now() - float(_active[id]) < expire

func state_named(id: String) -> Dictionary:
	for state: Dictionary in _states:
		if str(state["id"]) == id:
			return state
	return {}

## The seconds a running timed state among a row's facts still has by its usual length, or -1.
func seconds_left(when: Dictionary) -> float:
	for state: Dictionary in _states:
		var id: String = str(state["id"])
		if when.has(str(state.get("fact", ""))) and state_active(id) and float(state.get("seconds", -1.0)) > 0.0:
			return maxf(0.0, float(state["seconds"]) - (now() - float(_active[id])))
	return -1.0

func active_states() -> PackedStringArray:
	var found: PackedStringArray = []
	for id: Variant in _active:
		if state_active(str(id)):
			found.append(str(id))
	found.sort()
	return found

# -- Learning from a refusal ----------------------------------------------------------------------------------

## MUME refused `action` with `line`. The action is blocked in MUME's own words (useless for a line a row calls
## useless; left alone for one a row calls an outcome that may be tried again) until any fact changes or
## refusal_seconds pass. Returns {rule, status, words, line, reason, counted}: the row the line belongs to, when
## one does.
##
## `reason` is MMapper's code where the refusal came as its event (`via` "event"), and is kept with the refusal:
## with no row for the line, `already` is useless, `queued` nothing to learn (MUME keeps the command), and any
## other a block in MUME's own words. The same sentence heard both ways (`via` "reply", then "event", or the other
## way round, within same_seconds) is one refusal: `counted` is false for the second, which only adds its reason.
func refused(action: StringName, line: String, facts: ActionFacts = null, target: Dictionary = {}, reason: String = "",
		via: String = "reply") -> Dictionary:
	var given: ActionFacts = facts if facts != null else _facts
	var about: Dictionary = target if not target.is_empty() else _watched.get(action, {}) as Dictionary
	var id: String = str(about.get("action", resolve(action)))
	var text: String = line.strip_edges()
	var by_reason: String = USELESS if reason == REASON_ALREADY else (AVAILABLE if reason == REASON_QUEUED else BLOCKED)
	var found: Dictionary = {"rule": "", "status": by_reason, "words": text, "line": text}
	for row: Dictionary in _rules:
		if names(row, id) and matches(text, row.get("mume", []) as Array):
			found = {"rule": str(row["id"]), "status": str(row["status"]), "words": str(row.get("words", text)), "line": text}
			break
	found["reason"] = reason
	found["counted"] = count_once(id + "|" + text, via)
	if not bool(found["counted"]):
		# The second word of one sentence: what was learnt stands, and takes the reason code it lacked.
		if _refusals.has(id) and not reason.is_empty() and str((_refusals[id] as Dictionary).get("reason", "")).is_empty():
			(_refusals[id] as Dictionary)["reason"] = reason
			revision += 1
		return found
	var before: Dictionary = state_of(action, given, about)
	if str(before["status"]) == AVAILABLE and str(found["status"]) != AVAILABLE:
		contradictions.append({"action": id, "rule": str(before["rule"]), "line": text})
	if str(found["status"]) != AVAILABLE:
		var kept: Dictionary = found.duplicate()
		kept["signature"] = signature(given)
		kept["whom"] = whom(about)
		kept["at"] = now()
		_refusals[id] = kept
		revision += 1
		recount()
	return found

## Whether a refusal heard `via` "reply" or "event" is a new one: false where the same one (`key`) was counted
## within same_seconds from the other source, which is the same sentence of MUME's coming both ways.
func count_once(key: String, via: String) -> bool:
	if not _counted.is_empty() and str(_counted["key"]) == key and str(_counted["via"]) != via \
			and now() - float(_counted["at"]) <= same_seconds:
		_counted = {}
		return false
	_counted = {"key": key, "at": now(), "via": via}
	refusals_heard += 1
	return true

## MMapper.Char.Refused {action, reason, text, target, dir}: MUME refused a command, or answered "already". Learnt
## by the ACTION and the REASON MMapper names, with no matching of text (the line is looked up among the rules
## only for the short words of its row):
##   - `action` is the rules' id (a door command is the door row's action, EVENT_ACTIONS). A sentence that names
##     none ("You are too afraid.") is the answer to the press sent within answer_seconds, and to nothing otherwise;
##   - a door's refusal is about the door its `dir` names, in the room the body stands in, as the door row asks;
##   - a ride refused (`move`, `noride`) teaches that way of this room for the session (its `dir`, else the step
##     just sent). A step is never blocked by what was learnt: walking always sends;
##   - `text` is run through the timed states too (a flee MUME holds), for where the terminal's line was gagged.
## Returns what `refusal_heard` carries. Where it answers a press or a step of this client's, `noticed` carries
## MUME's own words for the reason line. Nothing is sent.
func refused_event(event: Dictionary) -> Dictionary:
	var text: String = AnsiText.plain(str(event.get("text", ""))).strip_edges()
	var reason: String = str(event.get("reason", "unknown")).to_lower()
	var said: String = str(event.get("action", "")).to_lower() if event.get("action") is String else ""
	var found: Dictionary = {"action": str(EVENT_ACTIONS.get(said, said)), "reason": reason, "text": text,
		"target": str(event.get("target", "")) if event.get("target") is String else "",
		"dir": ActionFacts.direction_word(event.get("dir")), "answered": false, "learnt": false, "counted": false}
	if text.is_empty():
		return found
	hear_states(text)
	var action: String = found["action"]
	var direction: String = found["dir"]
	# The press this answers: the one sent last.
	var press: Dictionary = {}
	if not _last_press.is_empty() and now() - float(_last_press["at"]) <= answer_seconds:
		var target: Dictionary = _last_press["target"]
		press = {"id": str(target.get("action", resolve(_last_press["action"] as StringName))), "target": target}
	var about: Dictionary = {}
	if not press.is_empty() and (action.is_empty() or resolve(StringName(action)) == str(press["id"])):
		action = str(press["id"])
		about = press["target"]
		found["answered"] = true
	if action.is_empty():
		refusal_heard.emit(found)
		return found
	found["action"] = action
	if action.begins_with("door.") and not direction.is_empty():
		about = {"action": action, "dir": direction, "id": "%s:%s" % [_facts.room, direction]}
	if resolve(StringName(action)) in _always_send:
		# Walking and flee are never blocked by a refusal; a way that cannot be ridden is remembered.
		if reason == REASON_NORIDE:
			var walk: Dictionary = _last_walk if not _last_walk.is_empty() and now() - float(_last_walk["at"]) <= answer_seconds else {}
			found["answered"] = not walk.is_empty()
			if direction.is_empty():
				direction = str(walk.get("dir", ""))
				found["dir"] = direction
			found["counted"] = count_once("move|" + text, "event")
			found["learnt"] = text != NORIDE_CHANCE and learn_noride(str(walk.get("room", _facts.room)), direction, text)
	else:
		var taken: Dictionary = refused(StringName(action), text, null, about, reason, "event")
		found["counted"] = taken["counted"]
		found["learnt"] = str(taken["status"]) != AVAILABLE
		if bool(found["answered"]):
			_last_press = {}
	if bool(found["answered"]):
		# MUME's own words on the reason line, for the press or the step they answer.
		var shown: Dictionary = state_of(StringName(action), null, about)
		shown["action"] = action
		shown["target"] = about
		shown["sent"] = true
		shown["line"] = text
		shown["facts"] = _facts.said()
		shown["states"] = ",".join(active_states())
		last_notice = shown
		noticed.emit(StringName(action), shown)
	refusal_heard.emit(found)
	return found

# -- No riding there ------------------------------------------------------------------------------------------

static func noride_key(room: String, direction: String) -> String:
	return "%s|%s" % [room, direction]

## MUME refused to be ridden that way out of that room: remembered for the session. True when it was news.
func learn_noride(room: String, direction: String, line: String) -> bool:
	if room.is_empty() or direction.is_empty() or _noride.has(noride_key(room, direction)):
		return false
	_noride[noride_key(room, direction)] = line
	revision += 1
	recount()
	return true

## Whether MUME refused to be ridden that way out of that room this session.
func noride_learnt(room: String, direction: String) -> bool:
	return _noride.has(noride_key(room, direction))

## The ways out of the body's room that cannot be ridden, while the character rides: by Indemma's map (the facts'
## exits) or by MUME's refusal this session. Empty on foot, and while nobody said the character rides.
func noride_ways(facts: ActionFacts = null) -> PackedStringArray:
	var given: ActionFacts = facts if facts != null else _facts
	var found: PackedStringArray = []
	if flag("riding", given) != ActionFacts.YES:
		return found
	for direction: String in ActionFacts.DIRECTIONS:
		if ActionFacts.NORIDE in ahead_of(&"move", given, {"dir": direction}):
			found.append(direction)
	return found

## A line went to MUME, from a key, a button or the command line: a step is remembered (MUME's refusal of it names
## no direction in the terminal), and while riding a step into a room that takes no mounts is warned of on the
## reason line: "No riding there: dismount first". The step is sent all the same; this sends nothing and stops
## nothing. Returns the warning, "" for none.
func line_sent(line: String) -> String:
	note_door_dealt_with(line)
	var direction: String = ActionFacts.direction_word(line)
	if direction.is_empty():
		return ""
	_last_walk = {"dir": direction, "room": _facts.room, "at": now()}
	if not direction in noride_ways():
		return ""
	var row: Dictionary = rule_named(NORIDE_RULE)
	var found: Dictionary = answer(BLOCKED, str(row.get("words", WALK_WARNING)), row)
	found["action"] = "move." + direction
	found["target"] = {"dir": direction}
	found["sent"] = true
	found["line"] = WALK_WARNING
	found["facts"] = _facts.said()
	found["states"] = ",".join(active_states())
	last_notice = found
	noticed.emit(StringName("move." + direction), found)
	return WALK_WARNING

func external_command(line: String) -> void:
	_last_press = {}
	var trimmed: String = line.strip_edges()
	if not trimmed.is_empty():
		line_sent(trimmed)

## The refusal still standing for the action under these facts, or {}.
func refusal_of(id: String, facts: ActionFacts, target: Dictionary = {}) -> Dictionary:
	if not _refusals.has(id):
		return {}
	var kept: Dictionary = _refusals[id]
	if str(kept["signature"]) != signature(facts) or now() - float(kept["at"]) >= refusal_seconds \
			or str(kept.get("whom", "")) != whom(target):
		return {}
	return kept

func note_door_dealt_with(line: String) -> void:
	var said: String = line.strip_edges().to_lower()
	if said.get_slice(" ", 0) in DOOR_FREEING_VERBS or BREAK_DOOR_SPELL in said:
		forget_refusal("door.open")

## Drops the refusal learnt for an action (by the rules' id): what it was about has been dealt with by another
## press (Unlock sent after "It seems to be locked."), so the next press of it is asked afresh. True when one stood.
func forget_refusal(id: String) -> bool:
	if not _refusals.has(id):
		return false
	_refusals.erase(id)
	revision += 1
	recount()
	return true

## Whom a refusal was about: the target's `id` where it has one (a figure of the room), else nobody in particular.
## MUME's "They aren't here." of one figure says nothing of the next one picked.
static func whom(target: Dictionary) -> String:
	return str(target.get("id", ""))

## The facts and the running states as one text: a refusal stands while it stays the same.
func signature(facts: ActionFacts) -> String:
	return facts.signature() + "|" + ",".join(active_states())

# -- Watching -------------------------------------------------------------------------------------------------

## Watches an action, with the target it is asked about: `changed` names it whenever its answer changes.
func watch(action: StringName, target: Dictionary = {}) -> void:
	_watched[action] = target
	_answers[action] = brief(state_of(action, _facts, target))

func unwatch(action: StringName) -> void:
	_watched.erase(action)
	_answers.erase(action)

## The facts changed: the watched answers are taken again and `changed` says which differ.
func update(facts: ActionFacts) -> void:
	_facts = facts
	revision += 1
	for id: Variant in _refusals.keys():
		if str((_refusals[id] as Dictionary)["signature"]) != signature(facts):
			_refusals.erase(id)
	# An armed action was armed for the room it was armed in.
	for entry: Dictionary in _armed.duplicate():
		if str(entry["room"]) != facts.room:
			disarm(str(entry["key"]), "room")
	recount()
	updated.emit()

## Time passed: a timed state run out or a refusal grown old changes the answers too.
func tick() -> void:
	var gone: bool = false
	for id: Variant in _active.keys():
		if not state_active(str(id)):
			_active.erase(id)
			gone = true
	for id: Variant in _refusals.keys():
		if now() - float((_refusals[id] as Dictionary)["at"]) >= refusal_seconds:
			_refusals.erase(id)
			gone = true
	for entry: Dictionary in _armed.duplicate():
		if now() - float(entry["at"]) >= armed_seconds:
			disarm(str(entry["key"]), "time")
	if gone:
		revision += 1
	recount()

func current_facts() -> ActionFacts:
	return _facts

func recount() -> void:
	var differ: PackedStringArray = []
	for action: Variant in _watched:
		var fresh: String = brief(state_of(action as StringName, _facts, _watched[action] as Dictionary))
		if fresh != str(_answers.get(action, "")):
			_answers[action] = fresh
			differ.append(String(action as StringName))
	if not differ.is_empty():
		changed.emit(differ)

static func brief(found: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in ANSWER_KEYS:
		parts.append(str(found.get(key, "")))
	return "|".join(parts)

# -- Sending --------------------------------------------------------------------------------------------------

## Whether a press of `action` at `at` (the clock's now when negative) should send. Available: yes. Walking and
## flee (the file's `always_send`): always. A useless answer: yes, it only says why. A held block: yes, MUME keeps
## the command. An unverified block: yes, it is only a warning. A verified block that is not held: no, unless the
## same action was pressed less than override_seconds ago.
func may_send(action: StringName, at: float = -1.0, target: Dictionary = {}, facts: ActionFacts = null) -> bool:
	var when: float = at if at >= 0.0 else now()
	var found: Dictionary = state_of(action, facts, target)
	if str(found["status"]) != BLOCKED or bool(found["held"]) or not bool(found["verified"]) or always_sent(action, target):
		_pressed.erase(action)
		_paused.erase(action)
		return true
	if str(found.get("override", "")) == PAUSE:
		# The deliberate pause: too soon only begins the wait again, and so does another target.
		var last: Dictionary = _paused.get(action, {}) as Dictionary
		var gap: float = when - float(last.get("at", -INF)) if str(last.get("whom", "")) == whom(target) else INF
		if gap >= pause_min and gap <= pause_max:
			_paused.erase(action)
			return true
		_paused[action] = {"at": when, "whom": whom(target)}
		return false
	var before: float = float(_pressed.get(action, -INF))
	_pressed[action] = when
	return when - before <= override_seconds

## Whether the action is sent whatever the rules say (the file's `always_send`: walking, flee).
func always_sent(action: StringName, target: Dictionary = {}) -> bool:
	return str(target.get("action", resolve(action))) in _always_send

## A button or a key was pressed: whether its command goes now. The one question every control asks before it
## sends (docs/current/session-and-protocol.md, "Action rules"). A verified block stops the first press, and `noticed` carries the
## words to show; the same action pressed again within override_seconds goes anyway. A held block goes at once
## (MUME keeps it; the words say so), a useless answer goes with its quiet reason, an unverified rule with a
## warning. Nothing is ever sent from here: the caller sends, and keeps its own wait.
func press(action: StringName, target: Dictionary = {}, at: float = -1.0) -> bool:
	var when: float = at if at >= 0.0 else now()
	var found: Dictionary = state_of(action, null, target)
	var sent: bool = may_send(action, when, target)
	if sent:
		_last_press = {"action": action, "target": target, "at": when}
	if str(found["status"]) != AVAILABLE and not always_sent(action, target):
		found["action"] = String(action)
		found["target"] = target
		found["sent"] = sent
		found["line"] = line_of(found, sent)
		# What the answer was decided from, kept for the report: the facts may have moved on by the time it is made.
		found["facts"] = _facts.said()
		found["states"] = ",".join(active_states())
		last_notice = found
		noticed.emit(action, found)
	return sent

## What the line over the band says of a press that met `found`: stopped ("... · press again to send anyway"),
## held by MUME ("Bashed: MUME runs it when the bash ends"), sent against an unverified rule, useless (the reason
## alone), or sent by the second press.
static func line_of(found: Dictionary, sent: bool) -> String:
	if not sent:
		return words_of(found) + (PAUSE_WORDS if str(found.get("override", "")) == PAUSE else AGAIN_WORDS)
	if not bool(found["verified"]):
		return words_of(found) + UNVERIFIED_WORDS
	if str(found["status"]) != BLOCKED:
		return words_of(found)
	if bool(found["held"]):
		var will: String = str(found.get("held_words", ""))
		return "%s: %s" % [found["reason"], will if not will.is_empty() else HELD_WORDS]
	return words_of(found) + ANYWAY_WORDS

## The words of an answer for the player: MUME's own line where the rule has one that names nobody (no `*`), else
## the rule's short words.
static func words_of(found: Dictionary) -> String:
	var line: String = str(found.get("mume", ""))
	return line if not line.is_empty() and not line.contains("*") else str(found.get("reason", ""))

## The report of the block the last notice showed, as it was answered then (not as the facts are now), or "" when
## there was none.
func report_last() -> String:
	if last_notice.is_empty():
		return ""
	return file_report(report_line(str(last_notice["action"]), last_notice, str(last_notice.get("facts", "")), str(last_notice.get("states", ""))))

# -- The report of a wrong block ------------------------------------------------------------------------------

## One line saying what the model answered for `action` and from which facts, for the user to copy when the
## block was wrong: kept in `reports`, printed, emitted, and appended to `report_path`.
func report_wrong_block(action: StringName, target: Dictionary = {}, facts: ActionFacts = null) -> String:
	var given: ActionFacts = facts if facts != null else _facts
	return file_report(report_line(String(action), state_of(action, given, target), given.said(), ",".join(active_states())))

## The report's line for an answer and what it was decided from.
func report_line(action: String, found: Dictionary, said: String, states: String) -> String:
	return "%s wrong block? action=%s rule=%s status=%s%s words=\"%s\" mume=\"%s\" verified=%s facts: %s%s" % [
		report_prefix, action, str(found["rule"]) if not str(found["rule"]).is_empty() else "-",
		str(found["status"]), " (held)" if bool(found["held"]) else "", str(found["reason"]), str(found["mume"]),
		"yes" if bool(found["verified"]) else "no", said, " states: " + states if not states.is_empty() else ""]

## Keeps a report's line in `reports`, prints it, appends it to `report_path` and emits `reported`.
func file_report(line: String) -> String:
	reports.append(line)
	print(line)
	if not report_path.is_empty():
		# Appended by the writer (IoQueue), off the main thread.
		IoQueue.append(report_path, line + "\n")
	reported.emit(line)
	return line

# -- The ranking (step 4) -------------------------------------------------------------------------------------

## Reads the ranking file; false, with nothing loaded, when it cannot be read.
func load_ranking(path: String = RANKING_PATH) -> bool:
	var parsed: Variant = JsonFile.read(path)
	if not parsed is Dictionary:
		push_error("ActionModel: %s cannot be read" % path)
		return false
	load_ranking_data(parsed as Dictionary)
	return true

func load_ranking_data(data: Dictionary) -> void:
	ranking.clear()
	for one: Variant in data.get("rows", []):
		if one is Dictionary and not str((one as Dictionary).get("id", "")).is_empty():
			ranking.append(one as Dictionary)
	var flat: Dictionary = data.get("flat", {}) as Dictionary
	flat_words = str(flat.get("words", flat_words))
	flat_states = flat.get("states", {}) as Dictionary
	var limits: Dictionary = data.get("armed", {}) as Dictionary
	armed_seconds = float(limits.get("seconds", armed_seconds))
	armed_most = int(limits.get("most", armed_most))
	lit_seconds = float(limits.get("lit_seconds", lit_seconds))
	revision += 1

## Whether a set of the ranking's conditions holds: every entry, `any` (a list of sets, one of which holds) and
## `not` (a set none of which holds) among them. A name is the context's where it has it, else a fact.
func rank_holds(when: Dictionary, facts: ActionFacts, context: Dictionary) -> bool:
	for name: Variant in when:
		var wanted: Variant = when[name]
		match str(name):
			"any":
				var one_holds: bool = false
				for one: Variant in wanted as Array:
					one_holds = one_holds or rank_holds(one as Dictionary, facts, context)
				if not one_holds:
					return false
			"not":
				for key: Variant in wanted as Dictionary:
					if rank_holds({key: (wanted as Dictionary)[key]}, facts, context):
						return false
			_:
				if not rank_fact(str(name), wanted, facts, context):
					return false
	return true

func rank_fact(name: String, wanted: Variant, facts: ActionFacts, context: Dictionary) -> bool:
	if wanted is bool:
		var said: int = ActionFacts.tri(context[name]) if context.has(name) else flag(name, facts)
		return said != ActionFacts.UNSAID and (said == ActionFacts.YES) == bool(wanted)
	# A set of the rules' facts (`place`): it holds when the room has one of the words asked.
	if not context.has(name) and str((_fact_types.get(name, {}) as Dictionary).get("type", "")) == "set" and name != "ahead":
		var have: PackedStringArray = facts.get(name) as PackedStringArray
		for one: String in one_or_many(wanted):
			if one in have:
				return true
		return false
	var word: String = ActionFacts.word(context[name]) if context.has(name) else ActionFacts.word(facts.get(name))
	return not word.is_empty() and word in one_or_many(wanted)

## The word for how the character is, for the flat button and the helpless rows: "Standing", "Riding", "Stunned".
func state_word(facts: ActionFacts) -> String:
	var position: String = facts.position
	if facts.riding == ActionFacts.YES and position in ["standing", ""]:
		position = "riding"
	return str(flat_states.get(position, position.capitalize()))

## What the panel shows with nothing to offer: "Standing · nothing to do".
func flat_offer(facts: ActionFacts = null) -> Dictionary:
	var given: ActionFacts = facts if facts != null else _facts
	return {"row": "flat", "do": "", "action": "", "words": flat_words.format({"state": state_word(given)}), "short": "", "why": "",
		"state": true, "flat": true, "inert": true, "now": true, "open": false, "must": false, "alt": false,
		"aggressive": false, "victim": false, "held_back": false, "name": "", "figure": -1, "key": "flat|", "arm_key": "", "about": {}, "answer": {}}

## The offers of the ranking under these facts (null: the ones last given to update()), in the file's order: first
## the rows that are the right thing now (`now`), then the armable ones that are not yet possible and could be
## watched for (`now` false; where the action is listed already, that offer takes the armable row's key as its
## `arm_key` instead of the action standing twice).
##
## `context` is what the panel knows beyond the facts, as plain data: flags the rows ask (rescue_ready,
## assist_here, ...), the words they are filled with (rescue_title, fight_words, ...), and for a row's `about`
## name N: `about` -> N -> the action's target (ActionFacts.about()), `N_name` and `N_figure` (whom an armed action
## is for: a name, or a Room.Chars id), `N_versus_player` (the violence would be against a player).
##
## An offer: {row, do, action, words, short (the verb alone, for a cell too narrow for whom it is at: the row's
## `short`, else its words), why, state, must, alt, now, open (now, and the model calls the action
## available), inert (a click sends nothing), aggressive, held_back (a friend, one not to be angered, or a player:
## never lit), about, answer (state_of()), name, figure, key, arm_key ("" where it cannot be armed now)}.
## A row whose action a checked rule blocks now is left out. A row whose own target is the one attacked (`victim`)
## is left out altogether, watched or not, while that target is a friend or one not to be angered; the friends'
## block of a row that is no attack at its target is shown with its reason.
func ranked(facts: ActionFacts = null, context: Dictionary = {}) -> Array[Dictionary]:
	var given: ActionFacts = facts if facts != null else _facts
	var words: Dictionary = context.duplicate()
	words["state"] = state_word(given)
	var found: Array[Dictionary] = []
	var later: Array[Dictionary] = []
	for row: Dictionary in ranking:
		var offer: Dictionary = offer_of(row, given, context, words)
		if offer.is_empty():
			continue
		# Armed, a row is also the right thing at its `moment` (an armed Stand as soon as the character sits).
		var holds: bool = rank_holds(row.get("when", {}) as Dictionary, given, context) or (row.has("moment")
			and is_armed(str(offer["key"])) and rank_holds(row["moment"] as Dictionary, given, context))
		var watched: bool = not holds and bool(row.get("arm", false)) and row.has("watch") \
			and rank_holds(row["watch"] as Dictionary, given, context)
		if not holds and not watched:
			continue
		offer["now"] = holds
		var answer: Dictionary = offer["answer"]
		var action := StringName(str(offer["action"]))
		var about: Dictionary = offer["about"]
		var blocked: bool = str(answer.get("status", AVAILABLE)) == BLOCKED
		var friends: bool = str(answer.get("override", "")) == PAUSE
		var always: bool = not str(offer["action"]).is_empty() and always_sent(action, about)
		# An attack on a friend or on one not to be angered is never offered, large or small, dim or lit, and so
		# never armed either (the user, 2026-10-02: "Bash Innkeeper..." beside "Do not anger: Innkeeper"). It
		# exists only as the deliberate second press on the fight row, its slots and their keys.
		if bool(offer["victim"]) and (friends or spared(about)):
			continue
		if holds and blocked and bool(answer["verified"]) and not bool(answer["held"]) and not friends and not always:
			continue
		offer["open"] = holds and not bool(offer["state"]) and not bool(offer["inert"]) \
			and (str(answer.get("status", AVAILABLE)) == AVAILABLE or always)
		offer["held_back"] = bool(offer["aggressive"]) and (bool(context.get(str(row.get("about", "")) + "_versus_player", false))
			or (bool(offer["victim"]) and (friends or str(about.get("kind", "")) == "player" or spared(about))))
		if holds and friends:
			offer["why"] = str(answer["reason"])
		offer["arm_key"] = str(offer["key"]) if bool(row.get("arm", false)) and not bool(offer["open"]) else ""
		if holds:
			found.append(offer)
		else:
			offer["inert"] = true
			later.append(offer)
	# An armable action that is not yet possible and is listed already by another row: that offer arms it.
	for offer: Dictionary in later:
		var twin: Dictionary = {}
		for other: Dictionary in found:
			if same_as(other) == same_as(offer):
				twin = other
				break
		if twin.is_empty():
			found.append(offer)
		elif str(twin["arm_key"]).is_empty():
			twin["arm_key"] = str(offer["key"])
			twin["arm_offer"] = offer
	return found

## One row as an offer, or {} where its words cannot be filled (the panel named nobody for it).
func offer_of(row: Dictionary, facts: ActionFacts, context: Dictionary, words: Dictionary) -> Dictionary:
	var about_name: String = str(row.get("about", ""))
	var about: Dictionary = (context.get("about", {}) as Dictionary).get(about_name, {}) as Dictionary
	var action: String = str(row.get("action", "")).format(words)
	var said: String = str(row.get("words", "")).format(words)
	var why: String = str(row.get("why", "")).format(words)
	if said.contains("{") or action.contains("{") or why.contains("{"):
		return {}
	var short: String = str(row.get("short", "")).format(words)
	if short.is_empty() or short.contains("{"):
		short = said
	var state: bool = bool(row.get("state", false))
	var inert: bool = state
	if row.has("click_when"):
		inert = not rank_holds(row["click_when"] as Dictionary, facts, context)
		if not inert:
			why = str(row.get("why_click", why))
	if row.has("timer"):
		var left: float = seconds_left({str(state_named(str(row["timer"])).get("fact", "")): true})
		if left >= 0.0:
			said = "%s · %d s" % [said, ceili(left)]
			short = "%s %d" % [short, ceili(left)]
	var name: String = str(context.get(about_name + "_name", "")).to_lower() if not about_name.is_empty() else ""
	var figure: int = int(context.get(about_name + "_figure", -1)) if not about_name.is_empty() else -1
	return {"row": str(row["id"]), "do": str(row.get("do", "")), "action": action, "words": said, "short": short, "why": why,
		"state": state, "flat": false, "inert": inert, "must": bool(row.get("must", false)), "alt": bool(row.get("alt", false)),
		"aggressive": bool(row.get("aggressive", false)), "victim": bool(row.get("victim", false)), "about": about, "name": name, "figure": figure,
		"key": arm_key(str(row["id"]), name, figure),
		"answer": state_of(StringName(action), facts, about) if not action.is_empty() else {}}

## Whether an action's target is a friend or one not to be angered (ActionFacts.about()).
static func spared(about: Dictionary) -> bool:
	return bool(about.get("friend", false)) or bool(about.get("anger", false))

static func arm_key(row: String, name: String, figure: int) -> String:
	return "%s|%s" % [row, str(figure) if figure >= 0 else name]

## The large button and its alternatives out of ranked()'s offers (after settle_armed()): {large, alts}. The large
## one is the first row that is the right thing now and no mere alternative; a lit armed action goes before it
## unless that row is a `must` (the helpless states, Wake, Bashed, Stand, Flee). With none, the flat state. The
## alternatives are the next `most` offers, the possible ones first, no action twice.
func choose(offers: Array[Dictionary], most: int = 2) -> Dictionary:
	var large: Dictionary = {}
	for wanted: String in ["must", "lit", "rest"]:
		for offer: Dictionary in offers:
			if not large.is_empty() or not bool(offer["now"]):
				continue
			if (wanted == "must" and bool(offer["must"]) and not bool(offer["alt"])) or (wanted == "lit" and bool(offer.get("lit", false))) \
					or (wanted == "rest" and not bool(offer["alt"])):
				large = offer
	if large.is_empty():
		large = flat_offer()
	var alts: Array[Dictionary] = []
	var taken: PackedStringArray = [same_as(large)]
	for offer: Dictionary in offers:
		if alts.size() >= most or bool(offer["state"]) or same_as(offer) in taken:
			continue
		taken.append(same_as(offer))
		alts.append(offer)
	return {"large": large, "alts": alts}

## What makes two offers the same action for the same one.
static func same_as(offer: Dictionary) -> String:
	return "%s|%s|%d" % [offer.get("do", ""), offer.get("name", ""), int(offer.get("figure", -1))]

# -- Armed actions (step 5): a highlight, never a send ---------------------------------------------------------

## Arms an offer of ranked(): the panel lights it when its moment comes. "" when it is armed, else why not: it is
## possible now, it cannot be armed, it is armed already, three are, or it is violence against a player, a friend
## or one not to be angered. Nothing is sent, now or later.
func arm(offer: Dictionary) -> String:
	var wanted: Dictionary = offer.get("arm_offer", offer) as Dictionary
	var key: String = str(offer.get("arm_key", ""))
	if key.is_empty():
		return POSSIBLE_NOW if bool(offer.get("open", false)) else NOT_ARMABLE
	if is_armed(key):
		return ARMED_ALREADY
	if bool(wanted.get("aggressive", false)):
		var about: Dictionary = wanted.get("about", {}) as Dictionary
		if bool(wanted.get("victim", false)) and spared(about):
			return NEVER_FRIENDS
		if bool(wanted.get("held_back", false)) or (bool(wanted.get("victim", false)) and str(about.get("kind", "")) == "player"):
			return NEVER_PLAYERS
	if _armed.size() >= armed_most:
		return ARMED_FULL
	_armed.append({"key": key, "row": str(wanted["row"]), "do": str(wanted["do"]), "words": str(wanted["words"]),
		"name": str(wanted["name"]), "figure": int(wanted["figure"]), "room": _facts.room, "at": now(), "lit_at": -1.0})
	revision += 1
	armed_changed.emit(key, "armed")
	return ""

## Ends an armed action; true when it was armed.
func disarm(key: String, why: String = "cancel") -> bool:
	for index: int in range(_armed.size()):
		if str(_armed[index]["key"]) == key:
			_armed.remove_at(index)
			revision += 1
			armed_changed.emit(key, why)
			return true
	return false

func is_armed(key: String) -> bool:
	return not armed_entry(key).is_empty()

func armed_entry(key: String) -> Dictionary:
	for entry: Dictionary in _armed:
		if str(entry["key"]) == key:
			return entry
	return {}

## The armed actions, oldest first.
func armed() -> Array[Dictionary]:
	return _armed

## The armed actions against the offers of ranked(): one whose target is gone ends (`present`: {"ids": the room's
## figures, "names": the names there, lower case}; a key left out is not checked); one whose offer is open now, and
## not held back, is lit, and the offer says so (`armed`, `lit`, `lit_at`). A lit one whose moment passed is armed
## again, unlit. Nothing is sent.
func settle_armed(offers: Array[Dictionary], present: Dictionary = {}) -> void:
	for entry: Dictionary in _armed.duplicate():
		var figure: int = int(entry["figure"])
		var name: String = str(entry["name"])
		if (figure >= 0 and present.has("ids") and not figure in (present["ids"] as Array)) \
				or (figure < 0 and not name.is_empty() and present.has("names") and not name in (present["names"] as Array)):
			disarm(str(entry["key"]), "gone")
			continue
		var lit: bool = false
		for offer: Dictionary in offers:
			if str(offer["key"]) != str(entry["key"]):
				continue
			offer["armed"] = true
			lit = bool(offer["open"]) and not bool(offer["held_back"])
			offer["lit"] = lit
			if lit and float(entry["lit_at"]) < 0.0:
				entry["lit_at"] = now()
				armed_changed.emit(str(entry["key"]), "lit")
			offer["lit_at"] = float(entry["lit_at"]) if lit else -1.0
		if not lit:
			entry["lit_at"] = -1.0

func now() -> float:
	return float(clock.call())
