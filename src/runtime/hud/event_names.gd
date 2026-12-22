class_name EventNames
extends RefCounted

const ROOT: String = "event"
const PAGE: String = "events"
const CONNECTED: String = "connected"
const DISCONNECTED: String = "disconnected"
const PLAYING: String = "playing"
const LEFT: String = "left"
const ROOM: String = "room"
const TARGET: String = "target"
const OWN: Dictionary[String, String] = {
	CONNECTED: "the link to MMapper is up; no fields; runs client commands only",
	DISCONNECTED: "the link to MMapper is down; no fields; runs client commands only",
	PLAYING: "your character is in the game; no fields",
	LEFT: "your character left the game (rented, quit, the menu, MUME gone); no fields; runs client commands only",
	ROOM: "you came to another room; $event.id (MUME's number, empty where it gives none), $event.name",
	TARGET: "your target changed; $event.word (what fight commands use, empty when cleared), $event.name",
}
const KIND_FIELDS: String = "$event.line, $event.kind, $event.level, $event.who and $event.said where someone speaks"
const NO_SENDS: String = "An #event rule for connected, disconnected or left runs client commands only: nothing is sent to MUME."
const _PACKAGES: Dictionary = {}

static func packages() -> Dictionary:
	if _PACKAGES.is_empty():
		_PACKAGES.merge(ProtocolDecoder.known_names())
	return _PACKAGES

static func is_known(name: String) -> bool:
	return OWN.has(name) or packages().has(name) or LineFates.is_kind_id(name)

static func outside_play(name: String) -> bool:
	return name in [CONNECTED, DISCONNECTED, LEFT]

static func help_text() -> String:
	var lines: PackedStringArray = ["Events, for #event [>label] NAME={COMMANDS}:", "— The client's own —"]
	for name: String in OWN:
		lines.append("%s: %s" % [name, OWN[name]])
	lines.append("— Kinds of line —")
	lines.append("the id of a kind, as in #level and #reaction (comm.tell): %s" % KIND_FIELDS)
	lines.append("— Packages, their fields named as in $gmcp ($event.hp, $event.0.name) —")
	var names := PackedStringArray(packages().keys())
	names.sort()
	lines.append(", ".join(names))
	return "\n".join(lines)
