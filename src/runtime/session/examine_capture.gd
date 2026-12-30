class_name ExamineCapture
extends RefCounted

# The one reply capture for looks: a command sent at something -- a creature, an exit, an object
# in the room, an item the character carries -- and MUME's text up to the prompt that answers it.
# The collector's own looks and the looks the player types go through it alike, so that a typed
# `examine chest` is filed exactly as the collector's would be.
#
# It knows nothing of creatures, exits or items. Resolvers, each a
# `func(command: String) -> Dictionary`, say what a command looks at: a target with at least
# `kind` and `key` (and `word`, the word it answered to), or an empty Dictionary for a command
# that is not theirs. The first that answers wins. A reply is handed out through `replied`, and a
# look that ended with no reply through `given_up`; the stores decide what to file.
#
# MUME answers commands in the order they were sent, each with its text and then a prompt. So a
# look's reply is not whatever comes next, but what comes after the prompts of every command sent
# before it: the capture counts the commands still waiting for their prompt, and a look sent while
# two are waiting starts recording only after two prompts have gone by. That keeps a walk's room
# display or a fight round, still on its way when the look went out, out of the description.
#
# A prompt is a chunk MMapper marks with go-ahead whose last line ends in ">", which is MUME's
# default prompt. A go-ahead chunk of another shape is a twiddler (a spinner MUME draws while
# something takes time) and neither ends a reply nor is part of it. A prompt MUME was asked to
# change so that it no longer ends in ">" would never close a look; each is then given up after
# TIMEOUT_MS, which counts as tried and not as known. MMapper's own lines ("_map ...") never reach
# MUME and are not counted. A count that has not drained for STALE_MS is taken to have lost track
# (a command MUME did not answer with a prompt) and starts again from zero.
#
# Parsing MUME's text here, in the client, goes against the rule that MUME is parsed in MMapper
# (TODO 6.4); the package MMapper would send instead is written down in docs/current/session-and-protocol.md, "The collector".

signal replied(target: Dictionary, command: String, text: String)
signal given_up(target: Dictionary, command: String, why: String)
## A command went to MUME, whatever it was: for who only listens (LiveCapture). Never a password, which
## this is not told.
signal command_noted(command: String)
## An answer to MUME's login went to MUME, or a line while MUME's echo is off: `shown` is the account's name, or
## empty for what is told to nobody, a pass phrase. For who writes down that something went (LiveCapture's
## `> [not recorded]`); emitted by the session controller, and never with a pass phrase's text.
signal login_noted(shown: String)

## How long a look waits for its reply before it is given up.
const TIMEOUT_MS: int = 6000
## How long a count of commands waiting for their prompt may stand still before it is taken to have
## lost track.
const STALE_MS: int = 3000
## The words MUME takes for look and examine, abbreviations included.
const LOOK_WORDS: PackedStringArray = ["l", "lo", "loo", "look", "exa", "exam", "exami", "examin", "examine"]
## The ones of those that look in a direction: `look north`. `examine north` is not a direction look.
const DIRECTION_LOOK_WORDS: PackedStringArray = ["l", "lo", "loo", "look"]
## MUME's directions, as a command may give them, to the map's word.
const DIRECTIONS: Dictionary[String, String] = {"n": "north", "e": "east", "s": "south", "w": "west", "u": "up",
	"d": "down", "north": "north", "east": "east", "south": "south", "west": "west", "up": "up", "down": "down"}
## Words after look that are not the name of anything to file: a direction, the room, the self.
const NOT_TARGETS: PackedStringArray = ["n", "s", "e", "w", "u", "d", "north", "south", "east", "west", "up", "down",
	"in", "at", "self", "me", "room", "all"]
const ASIDE_CATEGORIES: PackedStringArray = [XmlStream.CATEGORY_COMMUNICATION, XmlStream.CATEGORY_MOVEMENT,
	XmlStream.CATEGORY_MAGIC, XmlStream.CATEGORY_COMBAT, XmlStream.CATEGORY_PROGRESS]
## What MMapper takes as its own commands; MUME never sees them, so no prompt answers them.
const MMAPPER_PREFIX: String = "_"
## The replies that say the word found nothing: the next word may, and nothing is filed.
const ABSENT: PackedStringArray = ["You do not see that here", "You don't see that here", "You do not see any",
	"You don't see any", "You can't find", "Nothing like that", "There's nothing like that"]
## The replies that say nothing could be seen: dark, blind or asleep. Not an answer about the thing.
const DARK: PackedStringArray = ["It is pitch black", "It's too dark", "It is too dark", "You can't see",
	"You cannot see", "You are blind", "You can't see a thing", "In your dreams", "You are asleep"]
## The reply to a look in a direction with no exit that way.
const NO_EXIT: PackedStringArray = ["Alas, you cannot go that way", "You cannot go that way"]

var resolvers: Array[Callable] = []
## Looks waiting for their reply, oldest first: {target, command, wait, text, started}, where
## `wait` is how many prompts still come before its reply begins. Only the first can be recording.
var _pending: Array[Dictionary] = []
## Commands sent that MUME has not yet answered with a prompt.
var _outstanding: int = 0
var _last_activity_ms: int = 0
## Whether MUME's pager waits ("*** Ret:cont, b:back, ... ***" or "*** Return: continue, ..."): the last go-ahead
## chunk was its line rather than a prompt. Whatever is sent now is the pager's to read, so no look may go.
var pager_open: bool = false
var _block_begun: bool = false
var _leading_blank: bool = false
var _block_has_text: bool = false
var _asides: Dictionary[String, bool] = {}

const NAMED_BY: Array[String] = [Protocol.MMAPPER_COMBAT_EVENT, Protocol.MMAPPER_XML_ELEMENT]

func line_named(package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	var named: Dictionary = payload
	var aside: bool = tells_a_fight(named) if package == Protocol.MMAPPER_COMBAT_EVENT else tells_an_event(named)
	if not aside:
		return
	for line: String in clean(TypedRead.text(named, "text")).split("\n", false):
		_asides[line.strip_edges()] = true

static func tells_a_fight(event: Dictionary) -> bool:
	match TypedRead.text(event, "kind"):
		"refused":
			return false
		"condition", "affect":
			return TypedRead.text(event, "actor") == "you"
	return true

static func tells_an_event(element: Dictionary) -> bool:
	return XmlStream.category(element) in ASIDE_CATEGORIES or XmlStream.tag(element) == "weather"

func add_resolver(resolver: Callable) -> void:
	if not resolver in resolvers:
		resolvers.append(resolver)

func remove_resolver(resolver: Callable) -> void:
	resolvers.erase(resolver)

## What `command` looks at, by the first resolver that knows; empty for anything else.
func resolve(command: String) -> Dictionary:
	for resolver: Callable in resolvers:
		if not resolver.is_valid():
			continue
		var target: Variant = resolver.call(command)
		if target is Dictionary and not (target as Dictionary).is_empty():
			return target
	return {}

## Called with every command sent to MUME. A look at something a resolver knows starts waiting for
## its reply; every command, look or not, is one more prompt to come.
func command_sent(command: String) -> void:
	var line: String = command.strip_edges()
	if line.begins_with(MMAPPER_PREFIX):
		return
	command_noted.emit(line)
	expire()
	var now: int = Time.get_ticks_msec()
	if _outstanding > 0 and now - _last_activity_ms > STALE_MS:
		_outstanding = 0
	_last_activity_ms = now
	_outstanding += 1
	var target: Dictionary = resolve(line)
	if target.is_empty():
		return
	_pending.append({"target": target, "command": line, "wait": _outstanding - 1, "text": "", "started": now})

func external_command(command: String) -> void:
	var line: String = command.strip_edges()
	if line.is_empty():
		return
	command_sent(line)

func output_received(text: String, source: String, go_ahead: bool) -> void:
	if source != "mud":
		return
	expire()
	_last_activity_ms = Time.get_ticks_msec()
	var chunk: String = clean(text)
	var prompt: bool = go_ahead and is_prompt(chunk)
	if go_ahead:
		pager_open = not prompt and is_pager(chunk)
	if go_ahead and not prompt:
		return
	_note_block(chunk.left(chunk.rfind("\n") + 1) if prompt else chunk)
	if not _pending.is_empty() and int(_pending[0]["wait"]) == 0:
		_pending[0]["text"] = str(_pending[0]["text"]) + chunk
	if not prompt:
		return
	var unasked: bool = _leading_blank and _block_has_text
	var asides: Dictionary[String, bool] = _asides
	_start_block()
	if unasked:
		if not _pending.is_empty():
			_pending[0]["text"] = ""
		return
	_outstanding = maxi(0, _outstanding - 1)
	if _pending.is_empty():
		return
	var head: Dictionary = _pending[0]
	if int(head["wait"]) > 0:
		for pending: Dictionary in _pending:
			pending["wait"] = maxi(0, int(pending["wait"]) - 1)
		return
	_pending.pop_front()
	for pending: Dictionary in _pending:
		pending["wait"] = maxi(0, int(pending["wait"]) - 1)
	var reply: String = str(head["text"])
	var said: String = reply.left(maxi(0, reply.rfind("\n"))).strip_edges()
	var body: String = tidy(said, asides)
	if body.is_empty():
		given_up.emit(head["target"], head["command"], "empty" if said.is_empty() else "only other lines")
		return
	replied.emit(head["target"], head["command"], body)

func _note_block(text: String) -> void:
	if text.is_empty():
		return
	if not _block_begun:
		_block_begun = true
		_leading_blank = text.begins_with("\n")
	_block_has_text = _block_has_text or not text.strip_edges().is_empty()

func _start_block() -> void:
	_block_begun = false
	_leading_blank = false
	_block_has_text = false
	_asides = {}

func answer(target: Dictionary, command: String, text: String) -> void:
	var body: String = tidy(clean(text), {})
	if body.is_empty():
		given_up.emit(target, command, "empty")
	else:
		replied.emit(target, command, body)

## Whether a look is waiting for its reply.
func examining() -> bool:
	expire()
	return not _pending.is_empty()

## Whether MUME has answered everything sent to it and no look is waiting: the moment another look
## may go out without its reply being confused with anything.
func idle() -> bool:
	expire()
	if _outstanding > 0 and Time.get_ticks_msec() - _last_activity_ms > STALE_MS:
		_outstanding = 0
	return _pending.is_empty() and _outstanding == 0

## The look whose reply is being recorded now, as {command, text} (the text so far, colour off, nothing tidied), or
## an empty Dictionary while none is (no look waits, or the first still waits for the prompts before it).
func recording() -> Dictionary:
	if _pending.is_empty() or int(_pending[0]["wait"]) > 0:
		return {}
	return {"command": _pending[0]["command"], "text": _pending[0]["text"]}

## How many commands sent MUME has not yet answered with a prompt.
func prompts_awaited() -> int:
	return _outstanding

## The targets of the looks waiting, oldest first.
func waiting() -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	for pending: Dictionary in _pending:
		targets.append(pending["target"])
	return targets

## Gives up a look that has waited too long. The count of prompts has lost track with it, so every
## other look waiting is given up too, and counting starts again.
func expire() -> void:
	if _pending.is_empty() or Time.get_ticks_msec() - int(_pending[0]["started"]) <= TIMEOUT_MS:
		return
	abort("timeout")

## The room was displayed again while a reply was being recorded: what follows is not the reply,
## so the look being recorded is given up. Looks still waiting their turn are kept.
func interrupt() -> void:
	if _pending.is_empty() or int(_pending[0]["wait"]) > 0:
		return
	var head: Dictionary = _pending.pop_front()
	given_up.emit(head["target"], head["command"], "interrupted")

## Drops the looks whose target `keep` does not accept: the body left the room they were about.
## The prompts they wait for still come, and the other looks' counts already allow for them.
func drop_unless(keep: Callable) -> void:
	var kept: Array[Dictionary] = []
	var dropped: Array[Dictionary] = []
	for pending: Dictionary in _pending:
		if bool(keep.call(pending["target"])):
			kept.append(pending)
		else:
			dropped.append(pending)
	_pending = kept
	for pending: Dictionary in dropped:
		given_up.emit(pending["target"], pending["command"], "moved")

## Forgets every look waiting and the count of prompts, as when the link drops.
func abort(why: String = "interrupted") -> void:
	var dropped: Array[Dictionary] = _pending
	_pending = []
	_outstanding = 0
	pager_open = false
	_start_block()
	for pending: Dictionary in dropped:
		given_up.emit(pending["target"], pending["command"], why)

# -- Reading commands and replies ---------------------------------------------------------

## What a typed command looks at by name, as {"word", "index"}: "look uruk", "exa 2.orc",
## "l at uruk". Empty for anything else, a look at the room or in a direction included.
static func examine_target(command: String) -> Dictionary:
	var words: PackedStringArray = command.strip_edges().to_lower().split(" ", false)
	if words.size() < 2 or not words[0] in LOOK_WORDS:
		return {}
	var target: String = words[1]
	if target == "at" and words.size() > 2:
		target = words[2]
	var index: int = 1
	var dot: int = target.find(".")
	if dot > 0 and target.left(dot).is_valid_int():
		index = maxi(1, int(target.left(dot)))
		target = target.substr(dot + 1)
	if target.is_empty() or target in NOT_TARGETS:
		return {}
	return {"word": target, "index": index}

## The direction a `look north` or `l n` looks in, as the map names it; "" for anything else.
static func direction_looked(command: String) -> String:
	var words: PackedStringArray = command.strip_edges().to_lower().split(" ", false)
	if words.size() != 2 or not words[0] in DIRECTION_LOOK_WORDS:
		return ""
	return str(DIRECTIONS.get(words[1], ""))

## Colour and carriage returns off.
static func clean(text: String) -> String:
	return AnsiText.strip(text).replace("\r", "")

## Whether a go-ahead chunk is a prompt: its last line ends in ">", as MUME's prompt does.
static func is_prompt(chunk: String) -> bool:
	var lines: PackedStringArray = chunk.split("\n")
	var last: String = lines[lines.size() - 1].strip_edges() if not lines.is_empty() else ""
	return last.ends_with(">")

## Whether a go-ahead chunk is MUME's pager waiting: its last line starts and ends with "***" and
## offers the Return that continues it.
static func is_pager(chunk: String) -> bool:
	var lines: PackedStringArray = chunk.split("\n")
	var last: String = lines[lines.size() - 1].strip_edges() if not lines.is_empty() else ""
	return last.begins_with("***") and last.ends_with("***") and last.containsn("ret")

static func tidy(body: String, asides: Dictionary[String, bool]) -> String:
	var kept: PackedStringArray = []
	for line: String in body.split("\n"):
		if not asides.has(line.strip_edges()):
			kept.append(line.strip_edges(false, true))
	return "\n".join(kept).strip_edges()

## What kind of reply this is: "" for a description, "absent" when MUME saw nothing by that word,
## "dark" when nothing could be seen at all, "closed" for a door's "The door is closed.", and
## "no-exit" for a look where there is no way.
static func reply_kind(text: String) -> String:
	var first: String = text.strip_edges().split("\n")[0].strip_edges()
	for start: String in ABSENT:
		if first.begins_with(start):
			return "absent"
	for start: String in DARK:
		if first.begins_with(start):
			return "dark"
	for start: String in NO_EXIT:
		if first.begins_with(start):
			return "no-exit"
	if not text.strip_edges().contains("\n") and first.begins_with("The ") and first.ends_with(" is closed."):
		return "closed"
	return ""
