class_name QuietRead
extends Node

# The one way the client sends a command of its own that only reads (docs/current/session-and-protocol.md, "Transcript filter and quiet reads"; the spec's section
# 36): KnownSkills' `prac` and CharLevelRequest's `info MMXP ...`. Where the last MMapper.Session.State says
# `quiet` >= 1 the line goes as MMapper.Input.Quiet {id, text}: MMapper sends it when MUME is idle, answers MUME's
# pager, keeps the reply out of the terminal, and ends it with one MMapper.Input.Reply. Its readers still publish
# their packages of the reply (MMapper.Char.Skills, MMapper.Char.Level), before the reply, and those are what the
# client reads: the reply's `lines` are not read and not kept.
#
# docs/current/session-and-protocol.md, "Quiet reads", says when a waiting read goes and which refusals are tried again.
#
# FIX.714: a read the client asks for by itself (a `source`, not the player's own) also waits for the session's gate
# (SessionGate.read_wait(): no fight in the room, the character and the room known, quiet since the player's last
# command), here and again when its turn comes. The reads owed once (HELD_SOURCES: the login's stat and prac, the
# level check, the character sheet's info) wait in `held` until the gate opens; any other is dropped (Way.NONE).

## A request is over, however it ended: the reply as MMapper sent it {id, text, status, reason, lines, paged,
## complete}, or one made here for a request that never left or was never answered (`local` true).
signal ended(reply: Dictionary)
signal vital_request(id: String, verb: String, marked: bool, automatic: bool)

## How a request went: not at all, or as a quiet command (now, or waiting its turn).
enum Way { NONE, QUIET, HELD }

## How many requests may wait behind the one that is out.
const QUEUE_LIMIT: int = 4
## How long a reply is waited for before the request is given up here. MMapper answers every request, after at most
## eight seconds of waiting for MUME to be idle and four for each page; this is for an answer that never comes.
const ANSWER_SECONDS: float = 60.0
const CONTAINER_ANSWER_SECONDS: float = 7.0
const LEVEL_REQUEST: String = "info MMXP %l %x %X %t %T"
const BURST_SECONDS: float = 5.0
const BURST_LIMIT: int = 3
const ID_PREFIX: String = "indemma-"
## The sources whose reads wait for the gate rather than being dropped (FIX.714): each is owed once and not asked again.
const HELD_SOURCES: PackedStringArray = [AutoCommands.SOURCE_SKILLS, AutoCommands.SOURCE_LEVEL,
	AutoCommands.SOURCE_CHARACTER_SHEET, AutoCommands.SOURCE_TELEPORT]
const NOT_IDLE: String = "not idle"
const FIGHT: String = "fight"
const PASSING_REFUSALS: PackedStringArray = [NOT_IDLE, FIGHT]
const SETTLE_SECONDS: float = 0.5
## How many reads may wait for the gate.
const HELD_LIMIT: int = 4

## (package: String, payload: Dictionary): MumeLink.send_package.
var send_package: Callable
## () -> bool: whether this client may send now (it drives, and no trade operation runs).
var may_send: Callable
## (said: String, source: String): a read of the client's own went (AutoCommands.note()): one muted line in the Log,
## "· prac (auto: skills)". Called only for a request that names its `source`; the player's own ("Refresh skills")
## names none and writes nothing.
var note: Callable
## Seconds, from a clock that only goes forward; the tests give their own.
var clock: Callable
## The session's gate (FIX.714): what an automatic read waits for; null lets every read go as before (a bare test).
var _recent_reads: Array[float] = []
var gate: SessionGate
## MMapper.Session.State's `quiet`: the version of the quiet command, 0 where MMapper has none.
var quiet: int = 0
## True while the session state says a character is in the game.
var playing: bool = false
## The request that is out: {id, text, on_reply, at}; empty for none.
var out: Dictionary = {}
## Those waiting their turn: {text, on_reply, source, said, auto} each.
var queue: Array[Dictionary] = []
## Automatic reads waiting for the gate to open, the same shape.
var held: Array[Dictionary] = []
## How many requests went as a quiet command.
var sent_quiet: int = 0
var _settled_at: float = -INF

func _init() -> void:
	name = "QuietRead"

var _dialog_link: MumeLink

func listen(link: MumeLink) -> void:
	_dialog_link = link
	var router: PackageRouter = PackageRouter.of(link)
	router.on(Protocol.MMAPPER_INPUT_REPLY, receive)
	router.on_session_state(on_session_state)
	router.on_link_state(func(state: String) -> void:
		if state == "disconnected":
			stop())

## Sends `text`, one read-only command, quietly; `on_reply` (optional) is called once with the reply when a quiet
## request is over. Way.NONE where nothing went: no character in the game, `may_send` says no, the same line is out
## or waiting already, or too many wait. `source` names the automation that asks (an
## AutoCommands.SOURCE_* word; "" for the player's own request), and `said` the words its Log line gives the command
## (the command itself where empty): a read writes that line once, when it goes. `by_player`: the player pressed a button
## for this very read, so it is the player's command (the gate does not hold it) though its source is named.
## Way.HELD: an automatic read of HELD_SOURCES that waits for the gate and goes when it opens.
func ask(text: String, on_reply: Callable = Callable(), source: String = "", said: String = "", by_player: bool = false,
		window: Node = null, mark_sheet: Callable = Callable(), bracket: bool = false) -> Way:
	if text != CommandSink.one_line(text) or not playing or not allowed():
		return Way.NONE
	if quiet < 1 or not send_package.is_valid():
		return Way.NONE
	if mark_sheet.is_valid() and (quiet < 2 or text != "info" or by_player or source != AutoCommands.SOURCE_CHARACTER_SHEET):
		return Way.NONE
	var request: Dictionary = {"want_bracket": bracket, "mark_sheet": mark_sheet, "window": window, "text": text, "on_reply": on_reply, "source": source,
		"said": said if not said.is_empty() else text, "auto": not source.is_empty() and not by_player}
	var taken: bool = not bool(request["auto"]) and take_over(request)
	if waiting_for(text, not mark_sheet.is_valid() and not bool(request["auto"])):
		return Way.NONE
	if bool(request["auto"]) and not gate_open(text):
		if source in HELD_SOURCES and held.size() < HELD_LIMIT:
			held.append(request)
			return Way.HELD
		return Way.NONE
	if out.is_empty() and queue.is_empty() and settled():
		if not dispatch(request, false):
			return Way.NONE
	elif taken or queue.size() < QUEUE_LIMIT:
		request["again"] = true
		queue.append(request)
	else:
		return Way.NONE
	if not bool(request["auto"]) and gate != null:
		gate.player_sent(text)
	return Way.QUIET

func cancel_pending(window: Node) -> void:
	if window == null:
		return
	var cancelled: Array[Dictionary] = []
	var sent: Dictionary = out.get("request", {})
	if sent.get("window") == window and not sent.get("container", false):
		cancelled.append(sent.duplicate())
		sent["window"] = null
		sent["auto"] = false
		sent["again"] = false
		sent["on_reply"] = Callable()
		out["on_reply"] = Callable()
	for pending: Array[Dictionary] in [held, queue]:
		for index: int in range(pending.size() - 1, -1, -1):
			var request: Dictionary = pending[index]
			if request.get("window") == window:
				cancelled.append(request)
				pending.remove_at(index)
	for request: Dictionary in cancelled:
		end_unsent(request, "stopped", "window closed", false)

func withdraw(source: String) -> void:
	var sent: Dictionary = out.get("request", {})
	if sent.get("source") == source:
		sent["auto"] = false
		sent["again"] = false
	var withdrawn: Array[Dictionary] = []
	for pending: Array[Dictionary] in [held, queue]:
		for index: int in range(pending.size() - 1, -1, -1):
			if pending[index].get("source") == source:
				withdrawn.append(pending[index])
				pending.remove_at(index)
	for request: Dictionary in withdrawn:
		end_unsent(request, "stopped", "no longer needed", false)

func settled() -> bool:
	return now() >= _settled_at

func holds(text: String) -> bool:
	return (held + queue).any(func(one: Dictionary) -> bool: return one["text"] == text and bool(one["auto"]))

func take_over(request: Dictionary) -> bool:
	var taken: bool = false
	for waiting: Array[Dictionary] in [held, queue]:
		for index: int in range(waiting.size() - 1, -1, -1):
			var owed: Dictionary = waiting[index]
			if owed["text"] == request["text"] and bool(owed["auto"]):
				waiting.remove_at(index)
				taken = true
				if owed["on_reply"] != request["on_reply"]:
					end_unsent(owed, "stopped", "asked by the player", false)
	return taken

func instant_read(text: String) -> bool:
	return quiet >= 3 and text in ["info", "stat", LEVEL_REQUEST]

func gate_open(text: String = "") -> bool:
	if gate == null:
		return true
	var instant: bool = instant_read(text)
	if not gate.read_wait(instant).is_empty():
		return false
	if not instant or _recent_reads.size() < BURST_LIMIT:
		return true
	return now() - _recent_reads[0] >= BURST_SECONDS

func can_poll_info() -> bool:
	if not queue.is_empty() or not gate_open("info"):
		return false
	for request: Dictionary in held:
		if gate_open(request["text"]):
			return false
	return true

func reading() -> bool:
	return not out.is_empty()

func allowed() -> bool:
	return not may_send.is_valid() or bool(may_send.call())

## Whether `text` is out or waiting its turn.
func waiting_for(text: String, plain_only: bool = false) -> bool:
	if str(out.get("text", "")) == text and not out.is_empty() and not (plain_only and bool(out.get("sheet", false))):
		return true
	for one: Dictionary in queue + held:
		if str(one["text"]) == text:
			return true
	return false

func can_bracket() -> bool:
	return quiet >= 4 and (_recent_reads.size() < 2 or now() - _recent_reads[-2] >= BURST_SECONDS)

func note_slots(count: int) -> void:
	for _slot: int in count:
		_recent_reads.append(now())
		if _recent_reads.size() > BURST_LIMIT:
			_recent_reads.pop_front()

func ask_dialog(text: String, on_reply: Callable, source: String = "", by_player: bool = false, window: Node = null) -> Way:
	return ask(text, on_reply, source, "", by_player, window, Callable(), true)

func ask_container(text: String, on_reply: Callable, window: Node, by_player: bool) -> bool:
	if quiet < 5 or not can_bracket() or not playing or not allowed() or not send_package.is_valid():
		return false
	if not text.begins_with("examine ") or text != CommandSink.one_line(text) or not gate_open(text):
		return false
	if reading() or not queue.is_empty() or not settled() or waiting_for(text):
		return false
	var request: Dictionary = {"text": text, "window": window, "on_reply": on_reply,
		"source": "" if by_player else AutoCommands.SOURCE_INVENTORY, "said": text,
		"auto": not by_player, "want_bracket": true, "container": true}
	if not dispatch(request, false):
		return false
	if by_player and gate != null:
		gate.player_sent(text)
	return true

func marker_slots(request: Dictionary) -> int:
	if not request.get("want_bracket", false) or not can_bracket():
		return 0
	var text: String = request["text"]
	if text in ["inventory", "equipment"]:
		return 2 if request["auto"] and request["source"] == AutoCommands.SOURCE_INVENTORY else 0
	if quiet < 5 or not gate_open():
		return 0
	if text == "stat":
		return 3 if _recent_reads.is_empty() or now() - _recent_reads.back() >= BURST_SECONDS else 0
	if text in ["score", "prac"] or text.begins_with("show ") or text.begins_with("examine "):
		return 2
	return 0

func dispatch(request: Dictionary, already_accepted: bool) -> bool:
	var text: String = request["text"]
	var mark_sheet: Callable = request.get("mark_sheet", Callable())
	var marked: bool = mark_sheet.is_valid()
	var id: String = ("sheet-" if marked else ID_PREFIX) + Crypto.new().generate_random_bytes(12).hex_encode()
	var payload: Dictionary = {"id": id, "text": text}
	var limited: bool = bool(request["auto"]) and instant_read(text)
	if quiet >= 3 and bool(request["auto"]):
		payload["auto"] = true
	request.erase("bracket")
	var slots: int = marker_slots(request)
	if slots > 0:
		payload["bracket"] = true
		request["bracket"] = true
	if request.get("container", false):
		if slots == 0:
			return false
		payload["container"] = true
	out = {"id": id, "text": text, "on_reply": request["on_reply"], "at": now(), "request": request, "sending": true}
	if marked:
		payload["sheet"] = true
		out["sheet"] = true
		mark_sheet.call()
		if out.get("id") != id:
			return false
	var result: Variant = send_package.call(Protocol.MMAPPER_INPUT_QUIET, payload)
	if out.get("id") != id:
		return false
	if result is bool and not bool(result) and not out.has("early_reply"):
		out = {}
		if already_accepted:
			_settled_at = now() + SETTLE_SECONDS
			end_unsent(request, "refused", "not sent", true)
		return false
	note_slots(slots if slots > 0 else (1 if limited else 0))
	if _dialog_link != null and slots > 0 and text == "prac":
		_dialog_link.hold_dialog(id, text)
	sent_quiet += 1
	if text in ["info", "stat", "score"]:
		vital_request.emit(id, text, marked, bool(request["auto"]))
	var source: String = request.get("source", "")
	if not source.is_empty() and note.is_valid():
		note.call(str(request["said"]), source)
	if out.get("id") != id:
		return false
	out.erase("sending")
	return true

func receive(package: String, payload: Variant) -> void:
	if package != Protocol.MMAPPER_INPUT_REPLY or not payload is Dictionary:
		return
	var reply: Dictionary = payload
	if out.is_empty() or str(reply.get("id", "")) != str(out["id"]) or out.has("early_reply"):
		return
	if out.has("sending"):
		out["early_reply"] = reply
	else:
		finish(reply)

static func unsent_for(reply: Dictionary) -> String:
	var reason: String = str(reply.get("reason", ""))
	var status: String = str(reply.get("status", ""))
	return reason if status == "refused" or (status == "stopped" and reason == FIGHT) else ""

func finish(reply: Dictionary) -> void:
	var on_reply: Callable = out.get("on_reply", Callable())
	var request: Dictionary = out.get("request", {})
	var processed: bool = request.get("bracket", false) and reply.get("processed") == true and reply.get("text") == request.get("text")
	var mismatched: bool = reply.get("text") != request.get("text")
	var incomplete: bool = reply.get("status") == "done" and reply.get("complete", not processed) != true
	if request.get("bracket", false) and (mismatched or incomplete):
		reply = {"id": out["id"], "status": "failed", "reason": "unconfirmed reply", "lines": [],
			"text": request["text"], "processed": processed, "complete": false}
	if request.get("bracket", false) and reply.get("status") != "done":
		reply = reply.duplicate()
		reply["lines"] = []
	if _dialog_link != null and request.get("text") == "prac":
		_dialog_link.finish_dialog(out.id, reply.get("status") == "done")
	out = {}
	_settled_at = now() if processed else now() + SETTLE_SECONDS
	var sheet_poll: bool = request.get("source") == AutoCommands.SOURCE_CHARACTER_SHEET and request.get("window") != null
	var passing: bool = not processed and unsent_for(reply) in PASSING_REFUSALS
	if not sheet_poll and passing and bool(request.get("auto", false)) \
			and str(request.get("source", "")) in HELD_SOURCES and held.size() < HELD_LIMIT:
		held.append(request)
		if gate != null:
			gate.stir()
		return
	if not sheet_poll and passing and bool(request.get("again", false)):
		request["again"] = false
		queue.push_front(request)
		return
	if on_reply.is_valid():
		on_reply.call(reply)
	ended.emit(reply)

func send_next() -> void:
	while out.is_empty() and settled() and not queue.is_empty():
		var next: Dictionary = queue.pop_front()
		if bool(next.get("auto", false)) and not gate_open(next["text"]):
			if str(next.get("source", "")) in HELD_SOURCES and held.size() < HELD_LIMIT:
				held.append(next)
			else:
				end_unsent(next, "refused", "held back", true)
		elif playing and quiet >= 1 and allowed() and send_package.is_valid():
			dispatch(next, true)
		else:
			end_unsent(next, "refused", "not sent", true)

## Ends a request here, with a reply of the client's own making.
func end_unsent(request: Dictionary, status: String, reason: String, tell: bool) -> void:
	if _dialog_link != null and request.has("id"):
		_dialog_link.finish_dialog(request.id, false)
	var reply: Dictionary = {"id": str(request.get("id", "")), "text": str(request["text"]), "status": status, "reason": reason,
		"lines": [], "paged": false, "complete": false, "local": true}
	var on_reply: Callable = request.get("on_reply", Callable())
	if on_reply.is_valid():
		on_reply.call(reply)
	if tell:
		ended.emit(reply)

## MMapper.Session.State: whether MMapper has the quiet command, and whether a character is in the game. Out of the
## game nothing waits any longer; MMapper ends the request that was running itself (`stopped`).
func on_session_state(payload: Dictionary) -> void:
	quiet = SessionState.of(payload).capability("quiet")
	var state: SessionState = SessionState.of(payload)
	if state.playing:
		playing = true
	elif state.gone() or not state.game.is_empty():
		playing = false
		drop("left the game")

## The link to MMapper went: no reply can come any more.
func stop() -> void:
	playing = false
	quiet = 0
	_settled_at = -INF
	drop("disconnected")

## Whoever waits is told the wait is over; nothing is written about it, and nothing is sent.
func drop(reason: String) -> void:
	var waiting: Array[Dictionary] = queue.duplicate()
	waiting.append_array(held)
	queue.clear()
	held.clear()
	if not out.is_empty():
		waiting.push_front(out)
		out = {}
	for request: Dictionary in waiting:
		end_unsent(request, "stopped", reason, false)

func now() -> float:
	return float(clock.call()) if clock.is_valid() else Time.get_ticks_msec() / 1000.0

## A reply that never came: the request is given up, so that the next can go. Nothing is sent again.
## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.quiet_read")
	process_frame_work(_delta)
	FrameBudget.end(&"session.quiet_read")

func process_frame_work(_delta: float) -> void:
	tick()

## One frame's look: the gate's clock sampled, a held read sent once the gate opens, a lost reply given up.
func tick() -> void:
	if out.has("sending"):
		return
	if out.has("early_reply"):
		finish(out["early_reply"])
	# The gate's clock counts from when a fight, an unanswered command or a delayed action ended: looked at every frame.
	if gate != null and gate.in_game:
		gate.sample()
	send_next()
	if out.is_empty() and queue.is_empty() and settled() and not held.is_empty() and playing and quiet >= 1 and allowed() \
			and send_package.is_valid():
		for index: int in held.size():
			if gate_open(held[index]["text"]):
				dispatch(held.pop_at(index), true)
				break
	var pending: Dictionary = out.get("request", {})
	var timeout: float = CONTAINER_ANSWER_SECONDS if pending.get("container", false) else ANSWER_SECONDS
	if not out.is_empty() and now() - float(out["at"]) >= timeout:
		var lost: Dictionary = out
		out = {}
		end_unsent(lost, "failed", "no answer", true)
		send_next()
