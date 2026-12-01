class_name CharStatRequest
extends Node

# Asks MUME for `stat` once a session, quietly, so the status line has the character's OB, DB and PB from the start
# (FIX.30: the user's live test of 2026-10-03 sent no `stat` at login; until the player typed one the figures were
# missing). MMapper reads the reply as MMapper.Char.Stat, which CharVitals takes as from a typed `stat`.
#
# The same moment as KnownSkills' `prac`: after the character's first room has come once it is in the game (Room.Info),
# never on a timer, a level or a move. It goes through QuietRead, MMapper's quiet command (the reply
# kept out of the terminal), and only while this client drives. A request that did not
# go stays owed until the next room lets it; one that went is not sent again this session, answered or not.

const REQUEST: String = "stat"

## The way out: MMapper's quiet command.
var reader: QuietRead
## True while the session state says a character is in the game.
var playing: bool = false
## The request owed for coming into the game has not gone yet.
var due: bool = false
## A room has come since the character came into the game.
var room_seen: bool = false
## How many requests have gone out, for the checks.
var sent: int = 0

func _init() -> void:
	name = "CharStatRequest"

func listen(link: MumeLink) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on(Protocol.ROOM_INFO, receive)
	router.on_session_state(on_session_state)

func receive(package: String, _payload: Variant) -> void:
	if package == Protocol.ROOM_INFO:
		room_seen = true
		ask_if_due()

## MMapper.Session.State: a character coming into the game owes one request, which goes with its first room.
func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	var now_playing: bool = state.playing
	if now_playing and not playing:
		playing = true
		due = true
	if now_playing:
		ask_if_due()
	elif state.gone() or (not now_playing and not state.game.is_empty()):
		playing = false
		due = false
		room_seen = false

func ask_if_due() -> void:
	if not due or not playing or not room_seen or reader == null:
		return
	if reader.ask(REQUEST, Callable(), AutoCommands.SOURCE_CHARACTER_SHEET) != QuietRead.Way.NONE:
		due = false
		sent += 1
