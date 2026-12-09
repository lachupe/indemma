class_name CommandSink
extends RefCounted

# The one way a line or a package goes from this client to MMapper (ARCH.1, FEAT.147). It owns the open/driving guard
# and its notices, the one echo, the taps every sent line feeds, the auto rule (send_auto(), note_auto()) and the package
# path (send_package()).
# Nothing else calls MumeLink.send_command() or send_package(): the architecture ratchet counts `command_sink`.

const NOT_CONNECTED: String = "Not connected to MMapper."
const OBSERVING: String = "Another client owns the session; this view only observes it."
const RED: String = "#ef2929"
const AMBER: String = "#c4a000"

## () -> MumeLink: the link now (the explorer reassigns it; tests swap app.link). Never kept.
var link_source: Callable
## (text: String) -> void: the transcript's echo ("> " + text).
var echo: Callable
## (text: String, color: String) -> void: a notice.
var notice: Callable
## () -> bool: whether MUME has echo on (false while a pass phrase is typed).
var remote_echo: Callable
## Called with each line that went with echo on, in this order: the capture, the action model, the navigator.
var taps: Array[Callable] = []
## (said: String) -> void: a line went with echo off or as a login answer (the capture's login_noted; "" for a secret).
var on_unechoed: Callable
## The auto rule's Log writer (AutoCommands); set once the session has made it.
var auto_commands: AutoCommands
## () -> String: "" when a command the client sends by itself may go now, else why not (SessionGate.auto_wait(),
## FIX.714); where unset, it may.
var auto_wait: Callable
## (text: String) -> void: the player sent a line (send(), send_login()), not the client by itself: the quiet clock
## starts again (SessionGate.player_sent()).
var player_sent: Callable
var world_wait: Callable
## True while send_auto_by() sends: a line its sender sends through send() is the client's, not the player's.
var _sending_auto: bool = false

## A sink over a fixed link, for tests and tools; echo on, no taps.
static func over(link: MumeLink) -> CommandSink:
	var sink := CommandSink.new()
	sink.link_source = func() -> MumeLink: return link
	return sink

func link() -> MumeLink:
	return link_source.call() if link_source.is_valid() else null

## "" when a line may go, else the words of why not.
func refusal() -> String:
	var current: MumeLink = link()
	if current == null or not current.is_open():
		return NOT_CONNECTED
	if not current.is_driving():
		return OBSERVING
	return ""

## Whether the link is open and this client drives it: the one predicate.
func driving() -> bool:
	return refusal().is_empty()

## Refused, with a notice, unless this client is connected and driving; `echo_line` false keeps it out of the transcript.
func send(text: String, echo_line: bool = true) -> bool:
	var went: bool = _send(text, echo_line)
	if went and player_sent.is_valid() and not _sending_auto:
		player_sent.call(text)
	return went

func _send(text: String, echo_line: bool) -> bool:
	if not guard():
		return false
	# MUME does not echo player input, so a local echo is what makes the transcript read as a conversation. Suppressed
	# while MMapper reports echo off, which is how it signals password entry.
	var echoing: bool = remote_echo.is_valid() and bool(remote_echo.call())
	if echoing and echo_line and echo.is_valid():
		echo.call("> " + text)
	# Every command is one more prompt to come, and a look at something here is answered with its description, which
	# the collector's capture files; a step is told to the action model and the navigator. Not while a password is typed.
	if echoing:
		for tap: Callable in taps:
			tap.call(text)
	elif on_unechoed.is_valid():
		on_unechoed.call("")
	return link().send_command(text)

func entry_refusal() -> String:
	return str(world_wait.call()) if world_wait.is_valid() else ""

func send_entry(text: String) -> bool:
	if not entry_refusal().is_empty():
		return false
	return send(text)

## An answer to MUME's login from a window: straight to the link, so a pass phrase (`secret`) reaches none of what a
## sent line reaches (echo, capture, action model, navigator). A pass phrase can put a character in the game at once,
## so it is refused while entry_refusal() says why. A refusal here names no text.
func send_login(text: String, secret: bool) -> bool:
	if secret and not entry_refusal().is_empty():
		return false
	return _send_login(text, secret)

func send_typed_login(text: String) -> bool:
	return _send_login(text, true)

func _send_login(text: String, secret: bool) -> bool:
	if not guard():
		return false
	if not secret and echo.is_valid():
		echo.call("> " + text)
	# That an answer went, with the name; of a pass phrase only that one went, never its text (the all-log).
	if on_unechoed.is_valid():
		on_unechoed.call("" if secret else text)
	var went: bool = link().send_command(text)
	if went and player_sent.is_valid():
		player_sent.call("")
	return went

## `send()` of a line the client sends by itself, only when the gate lets it (auto_refusal(): no fight, quiet since the
## player's last command, FIX.714), and when it went the one Log line that says so (note_auto()); `said` is the words
## for the command ("" says the command itself). Whether it went; a command held back is dropped, not kept.
func send_auto(text: String, source: String, said: String = "", echo_line: bool = false) -> bool:
	return send_auto_by(said if not said.is_empty() else text, source, func() -> bool: return _send(text, echo_line))

## An automatic command that goes another way than a line (an inventory window's confirmed operation, a trade request):
## `sender` () -> bool sends it, called only when the gate lets it; when it went, the one Log line. Whether it went.
func send_auto_by(said: String, source: String, sender: Callable) -> bool:
	if not auto_refusal().is_empty():
		return false
	_sending_auto = true
	var went: bool = bool(sender.call())
	_sending_auto = false
	if went:
		note_auto(said, source)
	return went

## "" when a command the client sends by itself may go now, else why not (SessionGate.auto_wait()).
func auto_refusal() -> String:
	return str(auto_wait.call()) if auto_wait.is_valid() else ""

## An automatic send of `source`'s went (by send_auto_by(), or QuietRead's, which asks the same gate): one muted line in
## the Log, or a repeat counted (AutoCommands.note()). Whether a line was written. Nothing else calls it
## (tests/test_auto_gate_contract.py).
func note_auto(said: String, source: String) -> bool:
	return auto_commands != null and auto_commands.note(said, source)

## A package to MMapper. Refused (false) unless the link is open; no notice, as the callers have none today.
func send_package(package: String, payload: Variant = null) -> bool:
	var current: MumeLink = link()
	if current == null or not current.is_open():
		return false
	current.send_package(package, payload)
	return true

## The guard of a send: true when it may go, else the notice is written.
func guard() -> bool:
	var why: String = refusal()
	if why.is_empty():
		return true
	if notice.is_valid():
		notice.call(why, RED if why == NOT_CONNECTED else AMBER)
	return false
