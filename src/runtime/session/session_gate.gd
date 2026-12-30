class_name SessionGate
extends RefCounted

# The session's gate (ARCH.20): the few questions every window asks before it speaks to MUME, answered once and named by
# what they ask. Before, each widget wrote its own `fighting()` and its own driving line, and the three bodies answered
# different questions under one name. Now:
#   driving()        this client owns the session and the link is open (CommandSink.driving()).
#   playing()        a character is in the game: attached, not away, vitals in (what the bars' `in_game` Callables were).
#   echo()           MUME has echo on: no password is being typed.
#   trade_running()  MMapper runs a trade this client asked for; a command between its steps would stop it.
#   in_fight_self()  Char.Vitals names an opponent: the character is in a fight.
#   fight_in_room()  anyone in the room is in a fight, the character included (the collector's `fighting()`); where there
#                    is no collector, the character's own fight.
#   why_not(kind)    "" when a request of that kind may go now, else the first reason why not (the words below).
#   auto_wait()      "" when a command the client sends by itself may go now (FIX.714), else why not: why_not(ASK), and
#                    in the game also the character and the room known, the last command answered, and `quiet_seconds`
#                    of quiet. The two automatic ways out ask it, CommandSink.send_auto() (and send_auto_by()) and
#                    QuietRead (read_wait()); nothing else decides it (tests/test_auto_gate_contract.py).
# `Contexts.session.gate` is the one the explorer's features share; the sources are wired there, read at each question, so
# a reassigned collector or vitals (a test's) is the one asked.

## The kinds of request: a move or a command the player asked for (SEND), a request a window makes by itself (ASK: SEND and no
## fight in the room), and a trade window's (TRADE: no password being typed and no fight in the room, driving aside).
const SEND: StringName = &"send"
const ASK: StringName = &"ask"
const TRADE: StringName = &"trade"

const NOT_DRIVING: String = "not driving"
const ECHO_OFF: String = "echo off"
const TRADE_RUNNING: String = "trade running"
const FIGHTING: String = "fighting"
## auto_wait()'s own reasons: in the game, the character's vitals or the room's people not told yet (the first Room.Info
## can come before them); the player's last command not yet answered by its prompt; too little quiet since the last stir.
const UNKNOWN: String = "not known yet"
const UNANSWERED: String = "command unanswered"
const TOO_SOON: String = "too soon"
const QUESTION: String = "question open"

signal question_asked

const QUIET_SECONDS: float = 5.0
const MIN_QUIET_SECONDS: float = 4.0

## () -> CommandSink: the sender now.
var sink_source: Callable
## () -> bool: whether MUME has echo on.
var echo_source: Callable
## () -> bool: whether MMapper runs a trade.
var trade_source: Callable
## () -> Variant: whether anyone in the room is fighting, as the collector says it, or null where there is no collector
## (the collector is a feature, above this layer).
var room_fight_source: Callable
## () -> CharVitals: the character's vitals now, or null.
var vitals_source: Callable
## () -> bool: whether a character is in the game: the link open, not away, MUME's vitals in.
var playing_source: Callable
## () -> bool: whether MUME has answered with a prompt every command sent to it (ExamineCapture.idle()); true where
## nothing counts them.
var answered_source: Callable
var reading_source: Callable
## The seconds auto_wait() waits for (QUIET_SECONDS; set_quiet_seconds() keeps it at MIN_QUIET_SECONDS or more).
var quiet_seconds: float = QUIET_SECONDS
## Seconds, from a clock that only goes forward; the tests give their own.
var default_clock := SessionClock.new()
var clock: Callable = default_clock.seconds
## MMapper.Session.State says a character is in the game; and, since it came in, a Room.Chars.Set has come.
var in_game: bool = false
var chars_known: bool = false
var question: int = -1
## When the quiet began: the latest stir seen (stir(), sample()); -1 for none yet.
var quiet_from: float = -1.0
var _input_from: float = -1.0

## A gate that knows only the character's vitals, for a bar a test or tool binds without the explorer's contexts.
static func over_vitals(source: Callable) -> SessionGate:
	var gate := SessionGate.new()
	gate.vitals_source = source
	return gate

## A gate that knows only whether a character is in the game, for a window a test or tool binds without the explorer.
static func playing_when(source: Callable) -> SessionGate:
	var gate := SessionGate.new()
	gate.playing_source = source
	return gate

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on_each([Protocol.ROOM_INFO, Protocol.ROOM_CHARS_SET, Protocol.MMAPPER_INPUT_ECHO], receive)
	router.on_session_state(on_session_state)
	router.on(Protocol.MMAPPER_QUESTION_STATE, on_question)
	router.on_link_state(func(state: String) -> void:
		if state == "disconnected":
			question = -1
			in_game = false
			chars_known = false)

func on_question(_package: String, payload: Variant) -> void:
	var fields: Dictionary = TypedRead.dict_of(payload)
	if not TypedRead.flag(fields, "open"):
		question = -1
		return
	var id: int = TypedRead.int_of(fields, "id")
	if id == question:
		return
	question = id
	question_asked.emit()

func question_open() -> bool:
	return question >= 0

func receive(package: String, payload: Variant) -> void:
	if package == Protocol.MMAPPER_INPUT_ECHO:
		var fields: Dictionary = payload if payload is Dictionary else {}
		if str(fields.get("source", "")) == "telnet":
			player_sent(str(fields.get("text", "")))
		return
	if package == Protocol.ROOM_CHARS_SET and in_game:
		chars_known = true
	stir()

func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	if state.upstream == "disconnected":
		question = -1
	if state.playing and not in_game:
		in_game = true
		chars_known = false
		stir()
	elif not state.playing and (state.gone() or not state.game.is_empty()):
		in_game = false
		chars_known = false

func set_quiet_seconds(seconds: float) -> void:
	quiet_seconds = maxf(seconds, MIN_QUIET_SECONDS)

func now() -> float:
	var at: float = clock.call()
	return at

## The quiet starts again now: the player sent a command (CommandSink.send(), send_login(), a read of the player's own),
## or the room changed.
func stir() -> void:
	quiet_from = now()
	_input_from = quiet_from

## The player sent a command: the quiet starts again.
func player_sent(_text: String = "") -> void:
	stir()

## Looks at what holds the quiet back while it lasts and starts the quiet again for each: a fight in the room, a command
## not yet answered, a delayed action or a bash. Asked by every auto_wait(), and each frame by QuietRead, so that the
## seconds count from when it ended.
func sample() -> void:
	if not answered() or held_by_flags():
		stir()
	elif fight_in_room():
		quiet_from = now()

func answered() -> bool:
	return not answered_source.is_valid() or bool(answered_source.call())

func held_by_flags() -> bool:
	var said: Variant = vitals_source.call() if vitals_source.is_valid() else null
	if not is_instance_valid(said) or not (said is CharVitals):
		return false
	var vitals: CharVitals = said
	return vitals.waiting() == 1 or vitals.bashed() == 1

## Whether the character's vitals have come (CharVitals holds what MUME said).
func vitals_known() -> bool:
	var said: Variant = vitals_source.call() if vitals_source.is_valid() else null
	if not is_instance_valid(said) or not (said is CharVitals):
		return false
	var vitals: CharVitals = said
	return not (vitals.vitals.is_empty() and vitals.status.is_empty())

func auto_wait() -> String:
	var why: String = read_wait()
	if why.is_empty() and reading():
		return UNANSWERED
	return why

func reading() -> bool:
	return reading_source.is_valid() and bool(reading_source.call())

func read_wait(instant: bool = false, pressed: bool = false) -> String:
	if in_game:
		sample()
	if question_open():
		return QUESTION
	var combat_read: bool = instant and in_game and fight_in_room()
	var why: String = why_not(SEND if combat_read else ASK)
	if not why.is_empty():
		return why
	if not in_game:
		return ""
	if not chars_known or not vitals_known():
		return UNKNOWN
	if not answered():
		return UNANSWERED
	var since: float = _input_from if combat_read else quiet_from
	if pressed and held_by_flags():
		return TOO_SOON
	if not pressed and since >= 0.0 and now() - since < quiet_seconds:
		return TOO_SOON
	return ""

## A character is in the game (the bottom bars are shown, the windows ask nothing of a session that is not): attached, not
## away, and MUME has sent its vitals.
func playing() -> bool:
	return playing_source.is_valid() and bool(playing_source.call())

func driving() -> bool:
	var sink: CommandSink = sink_source.call() if sink_source.is_valid() else null
	return sink != null and sink.driving()

func echo() -> bool:
	return not echo_source.is_valid() or bool(echo_source.call())

func trade_running() -> bool:
	return trade_source.is_valid() and bool(trade_source.call())

func in_fight_self() -> bool:
	var said: Variant = vitals_source.call() if vitals_source.is_valid() else null
	# A source may hand back vitals already freed (a test's, a closed window's): no fight then, not an error.
	if not is_instance_valid(said) or not (said is CharVitals):
		return false
	return (said as CharVitals).engaged()

func fight_in_room() -> bool:
	var said: Variant = room_fight_source.call() if room_fight_source.is_valid() else null
	return bool(said) if said is bool else in_fight_self()

## "" when a request of `kind` may go now, else why not: the first of NOT_DRIVING, ECHO_OFF, TRADE_RUNNING, FIGHTING.
func why_not(kind: StringName) -> String:
	if kind != TRADE and not driving():
		return NOT_DRIVING
	if not echo():
		return ECHO_OFF
	if kind != TRADE and trade_running():
		return TRADE_RUNNING
	if kind != SEND and fight_in_room():
		return FIGHTING
	return ""
