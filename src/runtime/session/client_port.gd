class_name ClientPort
extends Node

signal said(text: String, bad: bool)
signal changed
signal asked(package: String, body: String)

const HOST: String = "127.0.0.1"
const DEFAULT_PORT: int = 4242
const LINE_MOST: int = TelnetLines.LINE_MOST
const WAITING_MOST: int = 1 << 24
const HELLO: String = "Connected to the running game. Lines go where the game's own command line sends them; #help lists the client's commands.\n"
const BUSY: String = "Another client is connected to this game already.\n"
const WEB_MARK: String = " HTTP/"
const TLS_HELLO: int = 22

var submit: Callable
var echoes: Callable
var waits: Callable
var on: bool = false
var port: int = DEFAULT_PORT
var problem: String = ""
var speaking: bool = false
var server := TCPServer.new()
var client: StreamPeerTCP = null
var telnet := TelnetLines.new()
var outgoing: PackedByteArray = []
var _hidden: bool = false
var _first: bool = true
var _line_open: bool = false
var _own_echo: String = ""

func _init() -> void:
	add_to_group(QuitExit.LEAVERS)
	name = "ClientPort"

func _ready() -> void:
	set_process(on)

func leave_at_quit() -> void:
	close()

func _exit_tree() -> void:
	close()

static func possible() -> bool:
	return not OS.has_feature("web")

func settings() -> Dictionary:
	return {"client_port": {"on": on, "port": port}}

func restore(kept: Dictionary) -> void:
	var held: Dictionary = TypedRead.dict(kept, "client_port")
	use(TypedRead.flag(held, "on", false), TypedRead.int_of(held, "port", DEFAULT_PORT))

func use(wanted: bool, number: int) -> void:
	var at: int = clampi(number, 1, 65535)
	if wanted == on and at == port and (server.is_listening() or not on):
		return
	close()
	on = wanted and possible()
	port = at
	problem = ""
	if on:
		var fault: Error = server.listen(port, HOST)
		if fault != OK:
			problem = "port %d is taken by another program (is MMapper running?)" % port if fault == ERR_ALREADY_IN_USE else "port %d cannot be opened: %s" % [port, error_string(fault)]
			said.emit("No other client can connect: %s." % problem, true)
	set_process(on)
	changed.emit()

func close() -> void:
	leave()
	server.stop()

func leave() -> void:
	if client == null:
		return
	flush()
	client.disconnect_from_host()
	client = null
	outgoing.clear()
	said.emit("The other client has left.", false)
	changed.emit()

func connected() -> bool:
	return client != null

func state_words() -> String:
	if not possible():
		return "Not in the web version"
	if not problem.is_empty():
		return problem.left(1).to_upper() + problem.substr(1)
	if not on:
		return "Off: nothing can connect"
	return "A client is connected" if connected() else "Waiting for a client on %s, port %d" % [HOST, port]

func _process(_delta: float) -> void:
	FrameBudget.begin(&"session.client_port")
	attend()
	FrameBudget.end(&"session.client_port")

func attend() -> void:
	while server.is_connection_available():
		welcome(server.take_connection())
	if client == null:
		return
	tell_echo()
	if not listen() or not flush():
		leave()

func welcome(caller: StreamPeerTCP) -> void:
	if client != null:
		caller.put_partial_data(BUSY.replace("\n", "\r\n").to_ascii_buffer())
		caller.disconnect_from_host()
		return
	said.emit("Another client has connected.", false)
	client = caller
	client.set_no_delay(true)
	telnet = TelnetLines.new()
	outgoing.clear()
	_hidden = false
	_first = true
	_line_open = false
	outgoing.append_array(TelnetLines.offer())
	outgoing.append_array(telnet.written(HELLO))
	var wait: String = str(waits.call()) if waits.is_valid() else ""
	if not wait.is_empty():
		outgoing.append_array(telnet.written(wait + "\n"))
	changed.emit()

func tell_echo() -> void:
	var hidden: bool = echoes.is_valid() and not echoes.call()
	if hidden != _hidden:
		_hidden = hidden
		outgoing.append_array(TelnetLines.hides(hidden))

func listen() -> bool:
	client.poll()
	if client.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	var waiting: int = client.get_available_bytes()
	if waiting <= 0:
		return true
	return accept_read(client.get_data(mini(waiting, LINE_MOST)))

func accept_read(got: Array) -> bool:
	if got.size() != 2 or got[0] != OK or not got[1] is PackedByteArray:
		return false
	var bytes: PackedByteArray = got[1]
	if bytes.is_empty() or (_first and bytes[0] == TLS_HELLO):
		return false
	var lines: PackedStringArray = telnet.feed(bytes)
	if telnet.invalid:
		return false
	outgoing.append_array(telnet.replies)
	telnet.replies.clear()
	var messages: Array[PackedStringArray] = telnet.messages.duplicate()
	telnet.messages.clear()
	for line: String in lines:
		if _first and line.contains(WEB_MARK):
			return false
		_first = false
		take(line)
		if client == null:
			return true
	for message: PackedStringArray in messages:
		asked.emit(message[0], message[1])
		if client == null:
			return true
	return true

func take(line: String) -> void:
	tell_echo()
	_line_open = false
	_own_echo = "> " + line
	speaking = true
	if submit.is_valid():
		submit.call(line)
	speaking = false
	_own_echo = ""

func tell(package: String, payload: Dictionary) -> bool:
	return client == null or not telnet.gmcp or tell_packed(TelnetLines.message(package, payload))

func tell_packed(bytes: PackedByteArray) -> bool:
	if client == null or not telnet.gmcp:
		return true
	if outgoing.size() + bytes.size() > WAITING_MOST:
		return false
	outgoing.append_array(bytes)
	return true

func hear(text: String, go_ahead: bool) -> void:
	if client == null:
		return
	if not text.is_empty():
		put(text)
	if go_ahead:
		outgoing.append_array([TelnetLines.IAC, TelnetLines.GA])

func hear_own(text: String) -> void:
	if client == null or (speaking and text == _own_echo):
		return
	put(("\n" if _line_open else "") + text + "\n")

func put(text: String) -> void:
	outgoing.append_array(telnet.written(text))
	_line_open = not text.ends_with("\n")

func flush() -> bool:
	if not outgoing.is_empty():
		var told: Array = client.put_partial_data(outgoing)
		if told[0] != OK:
			return false
		var went: int = told[1]
		if went > 0:
			outgoing = outgoing.slice(went)
	return outgoing.size() <= WAITING_MOST
