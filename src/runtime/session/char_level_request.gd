extends Node

const REQUEST: String = "info MMXP %l %x %X %t %T"
## The request as its Log line says it (FIX.213): "· info MMXP (auto: level check)".
const SAID: String = "info MMXP"
const THROTTLE_MS: int = 45000

var vitals: CharVitals = null
var reader: QuietRead
## True while the session state says a character is in the game.
var playing: bool = false
## How many requests have gone out, for the checks.
var sent: int = 0
## When the last request went, in Time.get_ticks_msec(), or -1 for never.
var last_sent_ms: int = -1
## An experience change is waiting for the throttle or the fight's end.
var xp_due: bool = false
## The request owed for coming into the game has not gone yet (this client was not driving then):
## it goes with the next session state that lets it.
var entry_due: bool = false
var _xp_seen: float = -1.0
var _level_seen: int = -1

## Watches `with` for level-ups and experience, and sends through `through`.
func bind(with: CharVitals, through: QuietRead) -> void:
	vitals = with
	reader = through
	vitals.vitals_changed.connect(on_vitals)
	vitals.status_changed.connect(on_vitals)

## MMapper.Session.State: asks once as the character comes into the game, and stops asking when it
## leaves it or MUME goes.
func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	var now_playing: bool = state.playing
	if now_playing and not playing:
		playing = true
		entry_due = true
	if now_playing and entry_due:
		entry_due = not ask()
	elif state.gone() or (not now_playing and not state.game.is_empty()):
		stop()

## The link to MMapper went: nothing to ask until the game is there again.
func stop() -> void:
	playing = false
	xp_due = false
	entry_due = false
	_xp_seen = -1.0
	_level_seen = -1

func on_vitals() -> void:
	if vitals == null:
		return
	var at: int = vitals.level()
	var xp: float = CharVitals.number(vitals.vitals.get("xp"), -1.0)
	if at >= 0 and _level_seen >= 0 and at > _level_seen:
		ask()
	elif xp >= 0.0 and _xp_seen >= 0.0 and xp < _xp_seen:
		xp_due = not ask()
	elif xp >= 0.0 and _xp_seen >= 0.0 and not is_equal_approx(xp, _xp_seen):
		xp_due = true
	_level_seen = at
	_xp_seen = xp

## Sends the request now, if a character is in the game; false where it did not go.
func ask() -> bool:
	if not playing or reader == null:
		return false
	if reader.ask(REQUEST, Callable(), AutoCommands.SOURCE_LEVEL, SAID) == QuietRead.Way.NONE:
		return false
	sent += 1
	last_sent_ms = Time.get_ticks_msec()
	xp_due = false
	return true

## Whether an experience change may be asked about now: in the game and the last request at least THROTTLE_MS ago.
func may_ask_for_xp(now_ms: int) -> bool:
	if not xp_due or not playing or vitals == null:
		return false
	return last_sent_ms < 0 or now_ms - last_sent_ms >= THROTTLE_MS

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.char_level_request")
	process_frame_work(_delta)
	FrameBudget.end(&"session.char_level_request")

func process_frame_work(_delta: float) -> void:
	if may_ask_for_xp(Time.get_ticks_msec()):
		ask()
