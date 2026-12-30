class_name TranscriptFilter
extends Node

## The setting changed (set_descriptions_shown()).
signal changed

const WARNING_COLOR: String = "#c4a000"
const STAT_FILTER: int = 2
const STAT_KEPT_LINE: String = "stat: stays in the transcript (this MMapper cannot leave it out)"
const LEVEL_WORDS: String = "level and experience"
## A refusal's or a failure's reason (the spec's 36.1) in plain words; a reason not here is written as it came.
const REASON_WORDS: Dictionary[String, String] = {
	"busy": "MMapper busy with another request",
	"not idle": "MUME busy",
	"pager open": "MUME's pager is open",
	"not allowed": "MMapper does not send that quietly",
	"invalid arguments": "MMapper could not read the request",
	"observing": "another client drives the session",
	"not connected": "MUME is not connected",
	"not in the game": "no character is in the game",
	"echo off": "MUME is asking for a pass phrase",
	"question open": "MUME waits for your answer to its question",
	"timeout": "no reply from MUME",
	"no reply": "MUME gave no reply",
	"overlapping command": "another command got in its way; MUME's answer is in Main",
	"player input": "you typed while it was being read",
	"too many pages": "the reply is too long",
	"no answer": "MMapper did not answer",
	"not sent": "this client could not send it",
}
## The reasons a read was stopped for that are worth a line: the read itself was cut short. The others (the link
## lost, the character gone) explain themselves.
const STOPPED_SAID: PackedStringArray = ["player input", "too many pages"]

## (package: String, payload: Dictionary): MumeLink.send_package.
var send_package: Callable
## (text: String, color: String): one line to the Info tab.
var write: Callable
## The command that is the level request (CharLevelRequest.REQUEST), named in plain words in its line.
var level_command: String = ""

## The setting: descriptions are shown in the transcript. False as shipped.
var shown: bool = false
var show_boards: bool = false
var show_stat: bool = true
## MMapper.Session.State's `hidden`: the version of the filter, 0 where MMapper has none.
var hidden: int = 0
## Attached to MMapper; and the filter has been asked for on this connection.
var attached: bool = false
var asked: bool = false
var stat_kept_said: bool = false
## How many filters were sent, for the checks.
var sent: int = 0

func _init() -> void:
	name = "TranscriptFilter"

func listen(link: MumeLink, reads: QuietRead = null) -> void:
	var router: PackageRouter = PackageRouter.of(link)
	router.on_session_state(on_session_state)
	router.on_link_state(on_link_state)
	if reads != null:
		reads.ended.connect(on_read_ended)

## The View menu's check. A change is sent to MMapper at once where it has the filter, and takes effect from the
## next room.
func set_descriptions_shown(on: bool) -> void:
	if shown == on:
		return
	shown = on
	if attached and hidden >= 1:
		send_filter()
	changed.emit()

func set_boards_shown(on: bool) -> void:
	if show_boards == on:
		return
	show_boards = on
	changed.emit()

func set_stat_shown(on: bool) -> void:
	if show_stat == on:
		return
	show_stat = on
	if attached and hidden >= STAT_FILTER:
		send_filter()
	elif attached and hidden >= 1:
		say_stat_kept()
	changed.emit()

func stat_cut() -> bool:
	return hidden >= STAT_FILTER

func filter_payload() -> Dictionary:
	var payload: Dictionary = {"roomDescriptions": not shown}
	if stat_cut():
		payload["stat"] = not show_stat
	return payload

func send_filter() -> void:
	if not send_package.is_valid():
		return
	asked = true
	var accepted: Variant = send_package.call(Protocol.MMAPPER_TERMINAL_FILTER, filter_payload())
	if accepted is bool and not accepted:
		asked = false
		return
	sent += 1

func on_link_state(state: String) -> void:
	attached = state == "connected"
	asked = false
	stat_kept_said = false
	hidden = 0

func on_session_state(payload: Dictionary) -> void:
	hidden = SessionState.of(payload).capability("hidden")
	attached = true
	if hidden < 1:
		return
	if not asked and (not shown or (stat_cut() and not show_stat)):
		send_filter()
	say_stat_kept()

func say_stat_kept() -> void:
	if show_stat or stat_cut() or stat_kept_said or not write.is_valid():
		return
	stat_kept_said = true
	write.call(STAT_KEPT_LINE, WARNING_COLOR)

## A quiet read is over (QuietRead.ended, once a request). One MMapper refused, or that failed, or that was cut
## short, is said in the Info tab in the warning colour; nothing is sent again. One that was done says nothing.
func on_read_ended(reply: Dictionary) -> void:
	var status: String = str(reply.get("status", ""))
	var reason: String = str(reply.get("reason", ""))
	if status == "done" or QuietRead.unsent_for(reply) == QuietRead.FIGHT or (status == "stopped" and not reason in STOPPED_SAID) or not write.is_valid():
		return
	var command: String = str(reply.get("text", ""))
	var what: String = LEVEL_WORDS if not level_command.is_empty() and command == level_command else command
	write.call("%s: %s (%s)" % [what, "cut short" if status == "stopped" else "not read",
		REASON_WORDS.get(reason, reason if not reason.is_empty() else status)], WARNING_COLOR)
