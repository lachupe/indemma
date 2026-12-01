class_name LinkTransport
extends RefCounted

# How MumeLink reaches MMapper's frontend protocol (ADR 0170; docs/current/session-and-protocol.md, "Two transports").
# The link owns one and keeps everything above it the same: the frames' parse, the dispatch to its PackageRouter, the
# handshake (Core.Hello, Core.Supports.Set), `state`, `role` and `last_error`. A transport only moves packages:
#
#   WebSocketTransport  a WebSocket to a separate MMapper (or mmapper-core) program; the web export's only one.
#   CoreTransport       MMapper's core library in process (the MumeCoreGodot GDExtension) and its own TLS socket to MUME.
#
# A transport tells its link what happened through the link's three calls: transport_opened() (the packages can flow:
# the link says "connected" and sends its handshake), receive_package(package, body) (one package, its JSON as text) and
# transport_closed(why) (the link says "disconnected", `why` as its last_error). It sets "connecting" itself where it
# has to wait. Nothing here parses a package.

## "websocket" or "embedded": the link's transport as the start-log line and the flag `--link=` name it.
var kind: String = ""
## The link this transport serves; set by MumeLink.use_transport().
var link: MumeLink = null

## Starts the connection; `url` is MumeLink.url (the WebSocket's address; the core ignores it).
func open(_url: String) -> void:
	pass

## Ends the connection; says nothing to the link (MumeLink.close() does).
func close() -> void:
	pass

## Whether packages flow now.
func is_open() -> bool:
	return false

## One package to MMapper, its payload as JSON (null for none).
func send(_package: String, _payload: Variant) -> void:
	pass

## The game's map was loaded (MumeLink.use_map()); only the built-in core reads it (its position sync, FEAT.414).
func use_map(_map: MapCatalogue) -> void:
	pass

## One frame's work on the main thread: read, write, report.
func poll() -> void:
	pass

## What the link is connected to, for the transcript's "Connecting to ..." line.
func target(_url: String) -> String:
	return ""

## Who the start window waits on ("MMapper", "MUME").
func peer_name() -> String:
	return "MMapper"

## Whether the start window probes a port before Log in (MmapperProbe): only a separate program's.
func probes_port() -> bool:
	return false

## "" where this transport can run here, else why not.
func unavailable() -> String:
	return ""
