class_name MumeLink
extends Node

# Client for MMapper's frontend protocol.
#
# MMapper keeps the MUME connection, telnet and GMCP negotiation and text parsing. The map
# is Indemma's own: a position names its room by MUME's `serverId`, which the client resolves
# in its baked map (MapMatch, ADR 0169); MMapper's map ids, fingerprints and map sync are not
# read. This link receives the terminal stream plus structured GMCP, and sends player input
# back. It is deliberately not a MUD client: nothing here parses game text or tracks
# position on its own.
#
# The wire format is GMCP with telnet framing removed: each package is
#
#     Package.Name <optional json>
#
# so MUME's own packages arrive under their own names and payloads, and a frontend that
# later talks to a different backend keeps most of its state handling.
#
# One link, two transports (ADR 0170; LinkTransport): WebSocketTransport, a WebSocket to a separate MMapper (the web
# export's only one, and the default), or CoreTransport, MMapper's core library in process with its own TLS socket to
# MUME. LinkChoice picks one at start (`--link=embedded|websocket`, the setting `link`). The parse, the handshake, the
# dispatch and the signals below are this link's alone: nothing above it can tell which transport runs.

signal link_state_changed(state: String)
## One chunk of terminal output. Not necessarily a whole line: `go_ahead` marks a prompt.
signal terminal_output(text: String, source: String, go_ahead: bool)
var terminal_places: Array = []
var late := LateWork.new()
## The room MUME (through MMapper) says the body is in, named by its `serverId` where MUME gives one. Never inferred
## from typed movement commands.
signal position_changed(payload: Dictionary)
signal session_state_changed(payload: Dictionary)
signal protocol_error(code: String, message: String)
## Every relayed package, MUME's and MMapper's alike. Its one subscriber, as of every signal here, is the
## link's PackageRouter (PackageRouter.of(link)): the session's readers -- CharVitals, RoomChars, GroupState,
## WorldClock, WeatherState, XmlStream, CombatFeed and the rest -- register there for the packages they read.
signal package_received(package: String, payload: Variant)
signal delivery_began()
signal delivery_ended()
signal package_judged(package: String, body: String, why_dropped: String)
signal package_read(package: String)
signal package_sent(package: String, payload: Variant)
signal wire_read(at: int, size: int, on_the_socket: int, came: float)
signal wire_passed(way: String, at: int, bytes: PackedByteArray)
## Speech as MUME's GMCP gives it, Comm.Channel.Text: the channel, who spoke and what was said.
signal channel_text(payload: Dictionary)
## The rooms this character has seen for themselves: Room.Known.List, .Add or .Updated, by name.
signal rooms_known(package: String, payload: Variant)

const FROM_MUME: String = "mume"
const TO_MUME: String = "sent"
const DEFAULT_URL: String = "ws://127.0.0.1:4243"

## Modules we subscribe to. MMapper.* are MMapper's own; the rest are MUME's, relayed
## verbatim. Splitting MMapper.* means a client that only wants position updates need not
## receive the whole terminal stream.
##
## MUME's "Client" module is deliberately absent: it carries Mudlet package and base-map
## download URLs, which mean nothing to a renderer. "Core" is not subscribable at all --
## MMapper answers it on a frontend's behalf and reports the connection through
## MMapper.Session.State instead.
##
## Comm.Channel and Room.Known are wired only as far as a stub: Comm.Channel.Text and Room.Known.*
## have signals of their own, channel_text and rooms_known, and the map explorer counts what
## arrives on them. Some of what the other modules carry is read by nobody here, on purpose.
## Room.Info and Event.Moved say where the player went; MMapper reports the same room as
## MMapper.Map.Position, whose `serverId` is MUME's id (Room.Info's `id`), and that is what places
## the body. Room.UpdateExits -- MUME's spelling, which MMapper now uses too -- is read by
## DoorState and Collector. Event.Achieved should be the same news as MUME's
## <achievement> markup, which already reaches the Info tab -- not yet checked against a live
## session -- and Comm.Channel.List only names the channels MUME offers.
const MODULES: PackedStringArray = [
	Protocol.SUBSCRIBE_CHAR,
	Protocol.SUBSCRIBE_COMM_CHANNEL,
	Protocol.SUBSCRIBE_EVENT,
	Protocol.SUBSCRIBE_GROUP,
	Protocol.SUBSCRIBE_ROOM,
	Protocol.SUBSCRIBE_ROOM_CHARS,
	Protocol.SUBSCRIBE_ROOM_KNOWN,
	Protocol.SUBSCRIBE_MMAPPER_MAP,
	Protocol.SUBSCRIBE_MMAPPER_SESSION,
	Protocol.SUBSCRIBE_MMAPPER_TERMINAL,
	Protocol.SUBSCRIBE_MMAPPER_TIME,
	Protocol.SUBSCRIBE_MMAPPER_WEATHER,
	Protocol.SUBSCRIBE_MMAPPER_COMBAT,
	Protocol.SUBSCRIBE_MMAPPER_ROOM,
	Protocol.SUBSCRIBE_MMAPPER_CHAR,
	Protocol.SUBSCRIBE_MMAPPER_XML,
	# Trading with keepers (docs/current/session-and-protocol.md, "Shops and guilds"): the replies MMapper reads and its operations,
	# which src/runtime/session/trade_state.gd reads; and MUME's viewer, which src/runtime/session/viewed_texts.gd reads.
	Protocol.SUBSCRIBE_MMAPPER_SHOP,
	Protocol.SUBSCRIBE_MMAPPER_GUILD,
	Protocol.SUBSCRIBE_MMAPPER_INN,
	Protocol.SUBSCRIBE_MMAPPER_TRADE,
	Protocol.SUBSCRIBE_MMAPPER_VIEW,
	# MUME's account menu (TODO 11.9): its commands, the account's characters and its refusals;
	# src/runtime/hud/account_screen.gd reads them.
	Protocol.SUBSCRIBE_MMAPPER_ACCOUNT,
	# The answer to a quiet command, MMapper.Input.Reply (the spec's section 36); src/runtime/session/quiet_read.gd reads it.
	Protocol.SUBSCRIBE_MMAPPER_INPUT,
	Protocol.SUBSCRIBE_MMAPPER_LOG,
	Protocol.SUBSCRIBE_MMAPPER_COMMAND,
	Protocol.SUBSCRIBE_MMAPPER_COMM,
	Protocol.SUBSCRIBE_MMAPPER_QUESTION,
]

var url: String = DEFAULT_URL
var state: String = "disconnected"
var last_error: String = ""
## "driving" when this client owns MMapper's downstream session and may send input,
## "observing" when another client owns it. MMapper decides, and can change it mid-session:
## an observer is promoted when the client that was driving goes away.
var role: String = "observing"
## How the packages travel (LinkTransport); a WebSocketTransport unless use_transport() gave another.
var transport: LinkTransport = null
## The map loaded in the game (use_map()), which a transport may give its MMapper (the built-in core's position sync).
var map: MapCatalogue = null
## The one gate every package passes before a reader sees it (receive_package()); its counts are the session's drops.
var decoder := ProtocolDecoder.new()
var origin: Dictionary = {}
var read_at: int = -1
var placed: bool = false
var held: bool = false
var _keeps_wire: bool = false

var _dialog_reads: Dictionary = {}

func hold_dialog(id: String, action: String, target: String = "") -> void:
	var packages: Array
	match action:
		"container": packages = [Protocol.MMAPPER_CHAR_CONTAINER, Protocol.MMAPPER_ROOM_CONTAINER]
		"shop.list", "shop.pieces": packages = [Protocol.MMAPPER_SHOP_LIST]
		"shop.value": packages = [Protocol.MMAPPER_SHOP_DEAL]
		"guild.list", "prac": packages = [Protocol.MMAPPER_GUILD_TEACHER, Protocol.MMAPPER_CHAR_SKILLS]
		"inn.offer": packages = [Protocol.MMAPPER_INN_OFFER]
		"char.trophies": packages = [Protocol.MMAPPER_CHAR_TROPHIES]
		_: return
	_dialog_reads[id] = {"packages": packages, "action": action, "target": target, "answers": {}, "valid": true}

func stage_dialog(package: String, fields: Dictionary) -> bool:
	for pending: Dictionary in _dialog_reads.values():
		if package not in pending.packages:
			continue
		if package == Protocol.MMAPPER_SHOP_DEAL and fields.get("kind") != "value":
			continue
		if package == Protocol.MMAPPER_ROOM_CONTAINER and fields.get("action") != "look":
			continue
		if pending.action == "container" and fields.get("target") != pending.target:
			pending.valid = false
		if package == Protocol.MMAPPER_SHOP_LIST:
			if pending.action == "shop.pieces":
				if id_number(fields.get("number")) != int(pending.target):
					pending.valid = false
			elif fields.has("pieces"):
				pending.valid = false
		var key: Array = [package]
		if package == Protocol.MMAPPER_GUILD_TEACHER:
			key.append(fields.get("teacher"))
			key.append(fields.get("kind"))
		if Protocol.cut_short(fields) or pending.answers.has(key):
			pending.valid = false
		pending.answers[key] = fields
		return true
	return false

func finish_dialog(id: String, success: bool) -> bool:
	var pending: Dictionary = _dialog_reads.get(id, {})
	_dialog_reads.erase(id)
	if pending.is_empty():
		return success
	if not success or not pending.valid:
		return false
	for key: Array in pending.answers:
		package_received.emit(key[0], pending.answers[key])
	return true

func _enter_tree() -> void:
	get_tree().process_frame.connect(_on_process_frame)

func _exit_tree() -> void:
	get_tree().process_frame.disconnect(_on_process_frame)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and transport != null:
		transport.release()

func use_transport(next: LinkTransport) -> void:
	if transport != null and transport != next:
		transport.release()
		transport.link = null
	transport = next
	transport.link = self
	transport.keep_wire(_keeps_wire)
	if map != null:
		transport.use_map(map)

## The game loaded `loaded`: the transport is told (CoreTransport gives it to the core's position sync, FEAT.414; a
## separate MMapper has its own map and is told nothing).
func use_map(loaded: MapCatalogue) -> void:
	map = loaded
	if transport != null:
		transport.use_map(loaded)

## The transport, a WebSocketTransport where none was given.
func current_transport() -> LinkTransport:
	if transport == null:
		use_transport(WebSocketTransport.new())
	return transport

func open(target_url: String = "") -> void:
	if not target_url.is_empty():
		url = target_url
	close()
	last_error = ""
	role = "observing"
	current_transport().open(url)

func close() -> void:
	if transport != null:
		transport.close()
	set_state("disconnected")

func is_open() -> bool:
	return transport != null and transport.is_open()

## True when MMapper will accept input from this client.
func is_driving() -> bool:
	return is_open() and (role == "driving" or role == "shared")

func is_shared() -> bool:
	return is_open() and role == "shared"

## What open() connects to, for the transcript ("MMapper at ws://...", "MUME at mume.org:4242 ...").
func target() -> String:
	return current_transport().target(url)

## Sends one line of player input. MMapper routes it through the same path the built-in
## client uses, so mapper commands and movement tracking still apply.
func send_command(text: String, fields: Dictionary = {}) -> bool:
	return send_package(Protocol.MMAPPER_INPUT_COMMAND, {"text": text}.merged(fields))

func keep_wire(on: bool) -> void:
	_keeps_wire = on
	if transport != null:
		transport.keep_wire(on)

func no_wire() -> String:
	return current_transport().no_wire()

func send_package(package: String, payload: Variant = null) -> bool:
	if not is_open() or not transport.send(package, payload):
		return false
	package_sent.emit(package, payload)
	return true

func _on_process_frame() -> void:
	DelayMeter.note_looked()
	if held:
		return
	FrameBudget.begin(&"session")
	DelayMeter.note_drain()
	process_frame_work(0.0)
	FrameBudget.end()

func process_frame_work(_delta: float) -> void:
	late.catch_up()
	if transport != null:
		late.hold()
		delivery_began.emit()
		transport.poll()
		late.let_go()
		delivery_ended.emit()

## The transport's packages can flow: the link is connected and subscribes.
func transport_opened() -> void:
	set_state("connected")
	handshake()

## The transport ended (`why`, the reason to show): the link is disconnected.
func transport_closed(why: String) -> void:
	last_error = why
	set_state("disconnected")

func handshake() -> void:
	send_package(Protocol.CORE_HELLO, {
		"client": "Indemma",
		"version": ProjectSettings.get_setting("application/config/version", "0.1"),
		"platform": "Godot " + Engine.get_version_info()["string"],
	})
	# Subscribing is what makes the link usable: MMapper replays current state in response,
	# so a client connecting to a session already in progress does not have to wait for the
	# next thing to happen in the game.
	send_package(Protocol.CORE_SUPPORTS_SET, Array(MODULES))

## One WebSocket text frame, `Package.Name <optional json>`.
func receive(frame: String) -> void:
	var split: int = frame.find(" ")
	if split > 0:
		receive_package(frame.substr(0, split), frame.substr(split + 1))
	else:
		receive_package(frame, "")

func receive_package(package: String, body: String) -> void:
	DelayMeter.note_package_begins(read_at, package == Protocol.MMAPPER_MAP_POSITION)
	FrameBudget.begin(&"session.decode")
	var kept: bool = decoder.decode(package, body)
	FrameBudget.end(&"session.decode")
	package_judged.emit(package, body, "" if kept else decoder.last_drop)
	if kept:
		placed = placed or package == Protocol.MMAPPER_MAP_POSITION
		dispatch(package, decoder.payload)
	package_read.emit(package)
	DelayMeter.note_package_ends()

func dispatch(package: String, payload: Variant) -> void:
	var fields: Dictionary = payload if payload is Dictionary else {}
	if package == Protocol.MMAPPER_SESSION_STATE:
		role = str(fields.get("role", "observing"))
	if package == Protocol.MMAPPER_CHAR_SKILLS and fields.get("sessionsLeft") == null:
		return
	if not _dialog_reads.is_empty() and stage_dialog(package, fields):
		return
	package_received.emit(package, payload)
	match package:
		Protocol.MMAPPER_TERMINAL_OUTPUT:
			terminal_places = TypedRead.arr(fields, "xml")
			terminal_output.emit(
				str(fields.get("text", "")),
				str(fields.get("source", "mud")),
				bool(fields.get("goAhead", false)),
			)
			terminal_places = []
		Protocol.MMAPPER_MAP_POSITION:
			position_changed.emit(fields)
		Protocol.MMAPPER_SESSION_STATE:
			session_state_changed.emit(fields)
		Protocol.MMAPPER_SESSION_ERROR:
			protocol_error.emit(str(fields.get("code", "error")), str(fields.get("message", "")))
		Protocol.COMM_CHANNEL_TEXT:
			channel_text.emit(fields)
		Protocol.ROOM_KNOWN_LIST, Protocol.ROOM_KNOWN_ADD, Protocol.ROOM_KNOWN_UPDATED:
			rooms_known.emit(package, payload)

func set_state(next: String) -> void:
	if state == next:
		return
	if next == "disconnected":
		_dialog_reads.clear()
	state = next
	link_state_changed.emit(state)

## A package's number as an id: a JSON number or its digits; -1 for none.
static func id_number(raw: Variant) -> int:
	if raw is float or raw is int:
		return int(raw)
	if raw is String and (raw as String).is_valid_int():
		return int(raw)
	return -1

## MUME's id of the room a package names, -1 where it names none.
static func server_id(payload: Dictionary) -> int:
	return id_number(payload.get("serverId"))

## The room a position is, as one string to tell two positions apart as it stands on the wire: MUME's id where there
## is one (ADR 0169: the client keys rooms by MUME's id alone), else "place:" and a hash of what the position shows
## (name, area, terrain, exits), which tells a room MUME gave no id from the one before but names no room of any map.
## The id goes through id_number(): the wire's JSON numbers arrive as floats, and str() of one is "705.0" (FIX.329).
## "" for an empty payload.
static func room_token(payload: Dictionary) -> String:
	var id: int = server_id(payload)
	if id >= 0:
		return str(id)
	if payload.is_empty():
		return ""
	return "place:%d" % hash([payload.get("name"), payload.get("area"), payload.get("terrain"), payload.get("exits")])

## MUME's id as digits ("705", never "705.0"): "" where the payload has none.
static func server_token(payload: Dictionary) -> String:
	var id: int = server_id(payload)
	return str(id) if id >= 0 else ""
