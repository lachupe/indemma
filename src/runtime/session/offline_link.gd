class_name OfflineLink
extends MumeLink

# The one stand-in for the link to MMapper (ARCH.28): a MumeLink that has no socket. It says it is attached and driving
# (or not, `attached` and `driving`), records what would have been sent (`sent`, `packages`), and takes frames the way the
# wire brings them: feed() writes each one as the text frame MMapper would send and hands it to MumeLink.receive(), so the
# JSON round trip is the wire's (whole numbers arrive as floats) and the PackageRouter fans the package out to every
# reader that registered for it, exactly once. Tools, probes, captures and tests use it instead of a class of their own;
# the lint (tests/architecture_smoke.gd, "fake_link") counts an `extends MumeLink` anywhere else.
#
# The seam for a test of the connection itself: open() and close() never touch a socket; they count (`opened`,
# `closed_count`), open() says `open_state` (what the real link says while it connects; "" for a test that wants the state
# left alone) and close() detaches and says "disconnected". `frames` is everything sent in the order it went, commands as
# the wire carries them ("MMapper.Input.Command", {"text": ...}) and packages as given, for a test that reads one list.
#
# `clock` is the session's time (SessionClock): it runs with the real one until a test sets it (clock.set_to()) and then
# stands still, moved by clock.advance(). The readers take it with SessionReaders.use_clock(link.clock) (HeadlessWorld.boot()
# does), which is how a picture shows a figure stated a while ago without writing into a reader's own timestamps.

## What is_open() answers: false plays a link that is not attached.
var attached: bool = true
## What is_driving() answers, attached or not (the fakes it replaces said so too).
var driving: bool = true
## The input lines send_command() was given.
var sent: Array[String] = []
## The packages send_package() was given, each [package, payload].
var packages: Array[Array] = []
## Everything sent, in order: [package, payload], a command as MMapper.Input.Command {"text": text}.
var frames: Array[Array] = []
## How many times open() was called, and close().
var opened: int = 0
var closed_count: int = 0
## The state open() sets, "" to leave it.
var open_state: String = "connecting"
## What send_command() answers while not attached (a link that is down refuses input); an attached one takes it.
var accepts_while_detached: bool = true
## The session's time, handed to the readers by SessionReaders.use_clock().
var clock := SessionClock.new()

## Counted, never connected: the url is kept and the state is `open_state`.
func open(target_url: String = "") -> void:
	if not target_url.is_empty():
		url = target_url
	opened += 1
	if not open_state.is_empty():
		set_state(open_state)

## Counted; the link is no longer attached.
func close() -> void:
	closed_count += 1
	attached = false
	set_state("disconnected")

func is_open() -> bool:
	return attached

func is_driving() -> bool:
	return driving

func send_command(text: String) -> bool:
	sent.append(text)
	frames.append([Protocol.MMAPPER_INPUT_COMMAND, {"text": text}])
	return attached or accepts_while_detached

func send_package(package: String, payload: Variant = null) -> void:
	packages.append([package, payload])
	frames.append([package, payload])

## No socket to poll.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.offline_link")
	process_frame_work(_delta)
	FrameBudget.end(&"session.offline_link")

func process_frame_work(_delta: float) -> void:
	pass

## Takes `incoming` as the wire brings them, in order. A frame is the text itself ("Char.Vitals {\"hp\":5}") or a
## [package, payload] pair, written as the text frame (the payload through JSON, as MMapper writes it) and received by
## MumeLink.receive(): the same parse, the same dispatch, the same readers.
func feed(incoming: Array) -> void:
	for frame: Variant in incoming:
		if frame is String:
			receive(frame)
		else:
			var pair: Array = frame
			var package: String = str(pair[0])
			var payload: Variant = pair[1] if pair.size() > 1 else null
			receive(package if payload == null else "%s %s" % [package, JSON.stringify(payload)])
