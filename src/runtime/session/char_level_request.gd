extends Node

# Asks MUME, quietly, for the character's level, experience and travel points (FIX.14): the command
# `info MMXP %l %x %X %t %T`, which MUME answers with one line MMapper hides from the terminal and
# publishes as MMapper.Char.Level (CharVitals.level_heard()). Where the next level begins, which
# that reply gives, is the exact floor of the experience line once the character gets there; its
# travel points turn the line reddish when they are all that is lacking.
#
# The request goes through QuietRead (docs/current/session-and-protocol.md, "Transcript filter and quiet reads"): as MMapper.Input.Quiet,
# which hides the prompt after the line too. Only while this client drives the session, and at the same
# moments:
#
# - once each time the session state says a character is in the game (`game` "playing"), after
#   login or a return from the menu;
# - at once on a level-up (Char.StatusVars' level going up), for the new level's figures;
# - after the experience changes, at most once every THROTTLE_MS and never while fighting
#   (CharVitals.engaged()): a kill gives experience, and the request waits for the fight to end.
#
# `reader` is the one way out; the tests give it a recorder. The reply of a quiet request is not
# read here: MMapper.Char.Level comes all the same. A request MMapper refuses is not sent again by
# itself; the next occasion above asks afresh.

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

## Whether an experience change may be asked about now: in the game, not fighting, and the last
## request at least THROTTLE_MS ago.
func may_ask_for_xp(now_ms: int) -> bool:
	# A fight holds the request in QuietRead (the session's gate, FIX.714), not here.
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
