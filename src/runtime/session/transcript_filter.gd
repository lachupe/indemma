class_name TranscriptFilter
extends Node

# What the transcript leaves out (docs/current/session-and-protocol.md, "Transcript filter and quiet reads"; the spec's section 9.3). The user, 2026-10-02: "Can we
# hide room descriptions from the main telnet window?", and on what to say of it: "Nothing needed, just hide".
#
# The room's description paragraph is left out of Main unless View > "Room descriptions in the transcript" is
# ticked (`shown`; unticked as shipped). Nothing is written about it anywhere: the room card's "Description" has
# the text. The cut is MMapper's, which knows what each piece of text is: at every attach, once
# MMapper.Session.State says `hidden` >= 1, this sends MMapper.Terminal.Filter {"roomDescriptions": true}, and
# again with the new value when the setting changes; MMapper answers with the filter as it stands. The filter is
# per connection, so it is sent again after every reconnect. MMapper's notices of what it left out
# (MMapper.Terminal.Hidden: a room's description, a quiet read's reply, the level line) are not read: nothing is
# kept of them and nothing shown.
#
# An MMapper without `hidden` is below the client's minimum (SessionState.MINIMUM, ARCH.8): the client no longer cuts the
# description itself (its own cut compared the Room.Info lines with MUME's, ARCH.8 removed it), so the description shows.
#
# The one thing said, in the Info tab through `write`: a quiet read of the client's own (QuietRead) that MMapper
# refused or that failed, one line in the warning colour (`prac: not read (MUME busy)`), once a request. Without
# it, skill slots left empty would have no explanation. A read that was done says nothing.
#
# It sends nothing to MUME, and nothing by itself but the filter.

## The setting changed (set_descriptions_shown()).
signal changed

const WARNING_COLOR: String = "#c4a000"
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
## MMapper.Session.State's `hidden`: the version of the filter, 0 where MMapper has none.
var hidden: int = 0
## Attached to MMapper; and the filter has been asked for on this connection.
var attached: bool = false
var asked: bool = false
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

func send_filter() -> void:
	if not send_package.is_valid():
		return
	asked = true
	sent += 1
	send_package.call(Protocol.MMAPPER_TERMINAL_FILTER, {"roomDescriptions": not shown})

## A new connection has no filter: MMapper keeps none between connections.
func on_link_state(state: String) -> void:
	attached = state == "connected"
	asked = false
	hidden = 0

## MMapper.Session.State: the first one of a connection that says `hidden` is when the filter is asked for, if the
## descriptions are to be left out. A filter never asked for is off, which is what a ticked setting wants.
func on_session_state(payload: Dictionary) -> void:
	hidden = SessionState.of(payload).capability("hidden")
	attached = true
	if hidden >= 1 and not asked and not shown:
		send_filter()

## A quiet read is over (QuietRead.ended, once a request). One MMapper refused, or that failed, or that was cut
## short, is said in the Info tab in the warning colour; nothing is sent again. One that was done says nothing.
func on_read_ended(reply: Dictionary) -> void:
	var status: String = str(reply.get("status", ""))
	var reason: String = str(reply.get("reason", ""))
	if status == "done" or (status == "stopped" and not reason in STOPPED_SAID) or not write.is_valid():
		return
	var command: String = str(reply.get("text", ""))
	var what: String = LEVEL_WORDS if not level_command.is_empty() and command == level_command else command
	write.call("%s: %s (%s)" % [what, "cut short" if status == "stopped" else "not read",
		REASON_WORDS.get(reason, reason if not reason.is_empty() else status)], WARNING_COLOR)
