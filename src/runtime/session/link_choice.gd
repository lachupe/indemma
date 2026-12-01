class_name LinkChoice
extends RefCounted

# Which transport the game's link uses (ADR 0170; docs/current/session-and-protocol.md, "Two transports"), chosen once at
# start from the command line (after `--`), else the setting `link` in user://map-loader.json (which the start screen's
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

## The transport's kind ("websocket" or "embedded"), the reason, and the MUME address for the core.
var kind: String = "websocket"
var why: String = ""
var host: String = CoreTransport.DEFAULT_HOST
var port: int = CoreTransport.DEFAULT_PORT
var use_tls: bool = true
## Why the chosen transport cannot run here ("" where it can).
var unavailable: String = ""

## The choice for these user arguments and this setting ("" for none).
static func of(arguments: PackedStringArray, setting: String = "", web: bool = OS.has_feature("web"),
		fallback: String = str(ProjectSettings.get_setting(DEFAULT_SETTING, "websocket"))) -> LinkChoice:
	var choice := LinkChoice.new()
	var flag: String = ""
	for argument: String in arguments:
		if argument.begins_with("--link="):
			flag = argument.trim_prefix("--link=").strip_edges()
		elif argument.begins_with("--mume-host="):
			choice.host = argument.trim_prefix("--mume-host=").strip_edges()
		elif argument.begins_with("--mume-port=") and argument.trim_prefix("--mume-port=").is_valid_int():
			choice.port = int(argument.trim_prefix("--mume-port="))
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
		choice.why = "the setting link=%s (user://map-loader.json)" % setting
	else:
		choice.kind = fallback if fallback in ["embedded", "websocket"] else "websocket"
		choice.why = "the default" if flag.is_empty() else "--link=%s is not a transport (embedded, websocket)" % flag
	return choice

## The choice made on the start screen (FEAT.415): `kind` for the rest of this run, whatever --link= said at the start;
## the MUME address flags still hold.
static func picked(arguments: PackedStringArray, kind: String) -> LinkChoice:
	var rest := PackedStringArray()
	for argument: String in arguments:
		if not argument.begins_with("--link="):
			rest.append(argument)
	var choice := of(rest, kind)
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
