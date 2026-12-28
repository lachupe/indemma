class_name LinkChoice
extends RefCounted

# Which transport the game's link uses (ADR 0170; docs/current/session-and-protocol.md, "Two transports"), chosen once at
# start from the command line (after `--`), else the setting `link` in the user settings (Settings; which the start screen's
# MMapper picker sets, FEAT.415: picked() for the rest of that run), else the project setting indemma/link/default (a
# release's override.cfg sets "embedded", ADR 0178), else the WebSocket:
#
#   --link=websocket       a separate MMapper at --mmapper=ws://host:port (MumeLink.DEFAULT_URL by default); run.sh's
#   --link=embedded        MMapper's core in process (run_core.sh); MUME at --mume-host= (mume.org), --mume-port= (4242),
#                          TLS unless --mume-insecure (plain telnet; MMapper's own default is TLS required)
#
# The web export always takes the WebSocket. An embedded link asked for where the library does not load is NOT replaced
# by the WebSocket: the link is still the core's, and Log in says why it cannot connect. The start log gets one line,
# line(): which transport and why.

## The project setting naming the transport where neither the command line nor the setting does.
const DEFAULT_SETTING: String = "indemma/link/default"
const DEFAULT_MMAPPER_HOST: String = "127.0.0.1"
const DEFAULT_MMAPPER_PORT: int = 4243
const KIND_WORDS: Dictionary[String, String] = {"websocket": "Separate MMapper", "embedded": "Built-in core"}

var kind: String = "websocket"
var why: String = ""
var host: String = CoreTransport.DEFAULT_HOST
var port: int = CoreTransport.DEFAULT_PORT
var use_tls: bool = true
var unavailable: String = ""

static func _port(number: int, fallback: int) -> int:
	return number if number > 0 and number <= 65535 else fallback

static func mmapper_url_of(mmapper_host: String, mmapper_port: int) -> String:
	var address: Dictionary = parse_mmapper_url(mmapper_host)
	var where: String = address["host"]
	if where.contains(":"):
		where = "[" + where + "]"
	return "%s://%s:%d%s" % [address["scheme"], where, _port(mmapper_port, DEFAULT_MMAPPER_PORT), address["suffix"]]

static func parse_mmapper_url(url: String) -> Dictionary:
	var raw: String = url.strip_edges()
	var scheme: String = "wss" if raw.to_lower().begins_with("wss://") else "ws"
	var number: int = DEFAULT_MMAPPER_PORT
	if raw.to_lower().begins_with(scheme + "://"):
		raw = raw.substr(scheme.length() + 3)
		number = 443 if scheme == "wss" else 80
	var end: int = raw.length()
	for marker: String in ["/", "?", "#"]:
		var at: int = raw.find(marker)
		if at >= 0:
			end = mini(end, at)
	var suffix: String = raw.substr(end)
	raw = raw.left(end)
	var colon: int = raw.rfind(":")
	if colon >= 0 and (raw.count(":") == 1 or raw.substr(0, colon).ends_with("]")):
		var digits: String = raw.substr(colon + 1).strip_edges()
		number = _port(digits.to_int(), DEFAULT_MMAPPER_PORT) if digits.is_valid_int() else DEFAULT_MMAPPER_PORT
		raw = raw.left(colon)
	var where: String = raw.trim_prefix("[").trim_suffix("]").strip_edges()
	return {"host": where if not where.is_empty() else DEFAULT_MMAPPER_HOST, "port": number,
		"scheme": scheme, "suffix": suffix}

static func of(arguments: PackedStringArray, setting: String = "", web: bool = OS.has_feature("web"),
		fallback: String = str(ProjectSettings.get_setting(DEFAULT_SETTING, "websocket")),
		defaults: Dictionary = {}) -> LinkChoice:
	var choice := LinkChoice.new()
	var default_host: String = str(defaults.get("mume_host", CoreTransport.DEFAULT_HOST)).strip_edges()
	if not default_host.is_empty():
		choice.host = default_host
	var default_port: int = TypedRead.int_of(defaults, "mume_port", CoreTransport.DEFAULT_PORT)
	if default_port > 0:
		choice.port = _port(default_port, CoreTransport.DEFAULT_PORT)
	choice.use_tls = TypedRead.flag(defaults, "mume_tls", true)
	var flag: String = ""
	for argument: String in arguments:
		if argument.begins_with("--link="):
			flag = argument.trim_prefix("--link=").strip_edges()
		elif argument.begins_with("--mume-host="):
			choice.host = argument.trim_prefix("--mume-host=").strip_edges()
		elif argument.begins_with("--mume-port=") and argument.trim_prefix("--mume-port=").is_valid_int():
			choice.port = _port(int(argument.trim_prefix("--mume-port=")), choice.port)
		elif argument == "--mume-insecure":
			choice.use_tls = false
	if web:
		choice.kind = "websocket"
		choice.why = "the web export cannot load the core library"
	elif flag in ["embedded", "websocket"]:
		choice.kind = flag
		choice.why = "--link=" + flag
	elif setting in ["embedded", "websocket"]:
		choice.kind = setting
		choice.why = "the setting link=%s (the user settings)" % setting
	else:
		choice.kind = fallback if fallback in ["embedded", "websocket"] else "websocket"
		choice.why = "the default" if flag.is_empty() else "--link=%s is not a transport (embedded, websocket)" % flag
	return choice

static func picked(arguments: PackedStringArray, kind: String, defaults: Dictionary = {}) -> LinkChoice:
	var rest := PackedStringArray()
	for argument: String in arguments:
		if not argument.begins_with("--link="):
			rest.append(argument)
	var choice := of(rest, kind, OS.has_feature("web"), str(ProjectSettings.get_setting(DEFAULT_SETTING, "websocket")), defaults)
	if choice.kind == kind:
		choice.why = "chosen on the start screen"
	return choice

## The kind ("websocket" or "embedded") of the transport a link uses.
static func kind_of(transport: LinkTransport) -> String:
	return "embedded" if transport is CoreTransport else "websocket"

## Why the built-in core cannot run here ("" where it can), without making a link of it.
static func core_unavailable() -> String:
	return CoreTransport.new().unavailable()

## The transport chosen, configured.
func transport() -> LinkTransport:
	if kind != "embedded":
		return WebSocketTransport.new()
	var core := CoreTransport.new()
	core.host = host
	core.port = port
	core.use_tls = use_tls
	unavailable = core.unavailable()
	return core

## Gives `link` the chosen transport and returns the start log's line.
func apply(link: MumeLink) -> String:
	link.use_transport(transport())
	return line(link)

## The start log's line: which transport, to what, and why.
func line(link: MumeLink) -> String:
	var said: String = "link: %s, to %s (%s)" % [kind, link.target(), why]
	if not unavailable.is_empty():
		said += "; it cannot connect: " + unavailable
	return said
