class_name ProtocolDecoder
extends RefCounted

# The one decoder of the link's packages (ADR 0223, FIX.825): MumeLink.receive_package() hands it every package, from
# either transport, before any reader sees it. A package reaches the readers only when
#   - its name is one the client knows: a Protocol constant, or a package of MMapper's own table
#     (data/protocol/protocol_vocab.json, the X-macros of its GmcpMessage.h, which protocol_smoke holds to the sibling
#     checkout); a package MMapper or MUME adds is let through once the table has it, and a reader is wired then
#     (AGENTS.md: never a package the client silently drops; this drop is counted and said, and names the package);
#   - its body is at most LinkLimits.MAX_MESSAGE_BYTES, parses as JSON, nests at most LinkLimits.MAX_DEPTH deep;
#   - its body has the package's shape (SHAPES): the type of the top value, of the fields the readers read, and of a
#     list's entries. A field the readers read that MMapper sends as null ("not known") is taken out, so a reader's
#     .get(field, default) gives its default instead of converting a null.
# Anything else is dropped and counted by kind (`drops`, DROP_*), the unknown names by name too (bounded), with one log
# line per kind, then at most one per LinkLimits.LOG_EVERY_MSEC with the count since. Nothing of a dropped package is
# kept anywhere.
#
# A body without JSON (the optional json left out) is null and goes through: every reader takes a missing body as
# empty. A field nobody reads, or one the table does not name, is not checked and goes through as it came.
#
# docs/contracts/facts.json, "link-package-valid"; tests/protocol_decoder_smoke.gd.

const DROP_UNKNOWN: String = "unknown-name"
const DROP_BAD_JSON: String = "bad-json"
const DROP_BAD_SHAPE: String = "bad-shape"
const DROP_TOO_BIG: String = "too-big"
const DROP_TOO_DEEP: String = "too-deep"
const DROP_BINARY: String = "binary"
const DROP_FLOOD: String = "flood"

## The types of a value, as bits.
const TEXT: int = 1
const NUMBER: int = 2
const BOOL: int = 4
const OBJECT: int = 8
const LIST: int = 16
const ANY: int = TEXT | NUMBER | BOOL | OBJECT | LIST

## Package -> [the top value's types, {field: its types} (for an object), the entries' types (for a list; 0 unchecked)].
## The field types are those of the golden frames (tests/fixtures/protocol_frames/, pinned to MMapper's builders by
## protocol_frames_contract_smoke) and of MUME's GMCP as the readers take it. A known package without a row is not
## shape-checked (its readers check its top value themselves).
const SHAPES: Dictionary = {
	# MUME's own, relayed.
	Protocol.CHAR_NAME: [OBJECT, {"name": TEXT}, 0],
	Protocol.CHAR_STATUS_VARS: [OBJECT, {}, 0],
	Protocol.CHAR_VITALS: [OBJECT, {}, 0],
	Protocol.COMM_CHANNEL_TEXT: [OBJECT, {}, 0],
	Protocol.EVENT_DARKNESS: [OBJECT, {}, 0],
	Protocol.EVENT_MOON: [OBJECT, {"what": TEXT}, 0],
	Protocol.EVENT_SUN: [OBJECT, {"what": TEXT}, 0],
	Protocol.GROUP_ADD: [OBJECT, {}, 0],
	Protocol.GROUP_REMOVE: [NUMBER, {}, 0],
	Protocol.GROUP_SET: [LIST, {}, OBJECT],
	Protocol.GROUP_UPDATE: [OBJECT, {}, 0],
	Protocol.ROOM_INFO: [OBJECT, {}, 0],
	Protocol.ROOM_UPDATE_EXITS: [OBJECT, {}, 0],
	Protocol.ROOM_CHARS_ADD: [OBJECT, {}, 0],
	Protocol.ROOM_CHARS_REMOVE: [NUMBER, {}, 0],
	Protocol.ROOM_CHARS_SET: [LIST, {}, OBJECT],
	Protocol.ROOM_CHARS_UPDATE: [OBJECT, {}, 0],
	# MMapper's.
	Protocol.MMAPPER_ACCOUNT_CHARS: [OBJECT, {"account": TEXT, "chars": LIST}, 0],
	Protocol.MMAPPER_ACCOUNT_REPLY: [OBJECT, {"kind": TEXT, "text": TEXT}, 0],
	Protocol.MMAPPER_CHAR_CONSIDER: [OBJECT, {"grade": NUMBER, "target": TEXT, "text": TEXT, "verdict": TEXT}, 0],
	Protocol.MMAPPER_CHAR_LEVEL: [OBJECT, {"level": NUMBER, "neededTp": NUMBER, "neededXp": NUMBER, "text": TEXT,
		"tp": NUMBER, "xp": NUMBER}, 0],
	Protocol.MMAPPER_CHAR_NEEDS: [OBJECT, {"hungry": BOOL, "thirsty": BOOL}, 0],
	Protocol.MMAPPER_CHAR_REFUSED: [OBJECT, {"action": TEXT, "reason": TEXT, "text": TEXT, "target": TEXT, "dir": TEXT}, 0],
	Protocol.MMAPPER_CHAR_WIMPY: [OBJECT, {"wimpy": NUMBER}, 0],
	Protocol.MMAPPER_COMBAT_EVENT: [OBJECT, {"actor": TEXT, "effect": TEXT, "kind": TEXT, "outcome": TEXT, "part": TEXT,
		"severity": TEXT, "target": TEXT, "text": TEXT, "verb": TEXT}, 0],
	Protocol.MMAPPER_COMM_GROUP: [OBJECT, {"line": TEXT, "speaker": TEXT, "text": TEXT}, 0],
	Protocol.MMAPPER_MAP_POSITION: [OBJECT, {"area": TEXT, "exits": OBJECT, "name": TEXT, "terrain": TEXT,
		"serverId": NUMBER | TEXT, "id": NUMBER, "externalId": NUMBER, "fingerprint": TEXT, "layout": OBJECT}, 0],
	Protocol.MMAPPER_ROOM_CONTENTS: [OBJECT, {"entered": BOOL, "objects": LIST, "seen": BOOL, "serverId": NUMBER | TEXT,
		"externalId": NUMBER}, 0],
	Protocol.MMAPPER_ROOM_HAND_RAISED: [OBJECT, {"keyword": TEXT, "name": TEXT, "text": TEXT}, 0],
	Protocol.MMAPPER_ROOM_LOOK: [OBJECT, {"command": TEXT, "dir": TEXT, "door": OBJECT, "dropped": LIST, "kind": TEXT,
		"lines": LIST, "raw": LIST, "reasons": LIST, "room": NUMBER | TEXT, "text": TEXT, "uncertain": BOOL}, 0],
	Protocol.MMAPPER_ROOM_SOCIAL: [OBJECT, {"actor": TEXT, "form": TEXT, "social": TEXT, "target": TEXT, "text": TEXT}, 0],
	Protocol.MMAPPER_SESSION_ERROR: [OBJECT, {"code": TEXT, "message": TEXT}, 0],
	Protocol.MMAPPER_SESSION_STATE: [OBJECT, {"echo": BOOL, "game": TEXT, "hidden": NUMBER, "itemCommands": NUMBER,
		"log": NUMBER, "packages": LIST, "quiet": NUMBER, "role": TEXT, "trade": NUMBER, "upstream": TEXT, "viewer": TEXT,
		"mapGeneration": NUMBER, "mapLoaded": BOOL, "mapName": TEXT, "mapRooms": NUMBER}, 0],
	Protocol.MMAPPER_TERMINAL_OUTPUT: [OBJECT, {"text": TEXT, "source": TEXT, "goAhead": BOOL, "format": TEXT,
		"encoding": TEXT}, 0],
	Protocol.MMAPPER_TIME_STATE: [OBJECT, {"dawnHour": NUMBER, "day": NUMBER, "duskHour": NUMBER, "hour": NUMBER,
		"minute": NUMBER, "month": NUMBER, "monthName": TEXT, "moon": OBJECT, "phase": TEXT, "precision": TEXT,
		"season": TEXT, "secondsPerHour": NUMBER, "weekday": TEXT, "year": NUMBER}, 0],
	Protocol.MMAPPER_WEATHER_EVENT: [OBJECT, {"changing": BOOL, "direction": TEXT, "kind": TEXT, "level": TEXT,
		"text": TEXT}, 0],
	Protocol.MMAPPER_WEATHER_GROUND: [OBJECT, {"entered": BOOL, "frost": TEXT, "ice": TEXT, "room": OBJECT,
		"snow": TEXT}, 0],
	Protocol.MMAPPER_XML_ELEMENT: [OBJECT, {"attributes": OBJECT, "category": TEXT, "children": LIST, "tag": TEXT,
		"text": TEXT, "direction": TEXT, "truncated": BOOL}, 0],
}

const VOCAB_FILE: String = "res://data/protocol/protocol_vocab.json"
## Protocol constants that are not package names.
const NOT_NAMES: PackedStringArray = ["SUBSCRIBE_", "COMBAT_KIND_", "XML_TAG_"]

static var _known: Dictionary[String, bool] = {}

## The body of the last package decode() let through.
var payload: Variant = null
## Kind (DROP_*) -> how many were dropped this session.
var drops: Dictionary[String, int] = {}
## Unknown name -> how many came; at most LinkLimits.UNKNOWN_NAMES_KEPT names, the rest under "(other)".
var unknown_names: Dictionary[String, int] = {}
## Kind -> when its last line was written (msec), and how many came since.
var _said_at: Dictionary[String, int] = {}
var _since: Dictionary[String, int] = {}

## Whether `package` is a name the client knows (Protocol's, or MMapper's table).
static func knows(package: String) -> bool:
	if _known.is_empty():
		_known = known_names()
	return _known.has(package)

## Every known package name: Protocol's constants (not the subscriptions and wire words) and MMapper's table.
static func known_names() -> Dictionary[String, bool]:
	var names: Dictionary[String, bool] = {}
	var constants: Dictionary = (Protocol as Script).get_script_constant_map()
	for constant: String in constants:
		var value: Variant = constants[constant]
		if not value is String or NOT_NAMES.any(func(prefix: String) -> bool: return constant.begins_with(prefix)):
			continue
		names[value] = true
	var vocab: Variant = JSON.parse_string(FileAccess.get_file_as_string(VOCAB_FILE)) \
		if FileAccess.file_exists(VOCAB_FILE) else null
	if vocab is Dictionary and (vocab as Dictionary).get("packages") is Array:
		for entry: Variant in (vocab as Dictionary)["packages"]:
			if entry is Dictionary and (entry as Dictionary).get("name") is String:
				names[(entry as Dictionary)["name"]] = true
	return names

## Whether the package `package` with the JSON text `body` may go to the readers; its body is then `payload`.
func decode(package: String, body: String) -> bool:
	payload = null
	if package.length() > LinkLimits.MAX_NAME_LENGTH or not knows(package):
		drop(DROP_UNKNOWN, package.left(LinkLimits.MAX_NAME_LENGTH))
		return false
	if body.length() > LinkLimits.MAX_MESSAGE_BYTES:
		drop(DROP_TOO_BIG, "%s, %d characters" % [package, body.length()])
		return false
	body = body.strip_edges()
	if body.is_empty():
		return true
	# JSON.parse rather than JSON.parse_string: a malformed body is counted here, not printed through the engine's
	# error channel on every package.
	var reader := JSON.new()
	if reader.parse(body) != OK:
		drop(DROP_BAD_JSON, "%s: %s" % [package, reader.get_error_message()])
		return false
	var value: Variant = reader.data
	if body.count("[") + body.count("{") > LinkLimits.MAX_DEPTH and depth(value, 0) > LinkLimits.MAX_DEPTH:
		drop(DROP_TOO_DEEP, package)
		return false
	var wrong: String = shape_problem(package, value)
	if not wrong.is_empty():
		drop(DROP_BAD_SHAPE, "%s: %s" % [package, wrong])
		return false
	payload = value
	return true

## The type bit of a JSON value (0 for null).
static func type_of(value: Variant) -> int:
	match typeof(value):
		TYPE_STRING, TYPE_STRING_NAME:
			return TEXT
		TYPE_INT, TYPE_FLOAT:
			return NUMBER
		TYPE_BOOL:
			return BOOL
		TYPE_DICTIONARY:
			return OBJECT
		TYPE_ARRAY:
			return LIST
	return 0

## How deep `value` nests, counted until it passes LinkLimits.MAX_DEPTH.
static func depth(value: Variant, above: int) -> int:
	if above > LinkLimits.MAX_DEPTH:
		return above
	var deepest: int = above
	var children: Array = []
	if value is Dictionary:
		children = (value as Dictionary).values()
	elif value is Array:
		children = value
	else:
		return above
	deepest = above + 1
	for child: Variant in children:
		if child is Dictionary or child is Array:
			deepest = maxi(deepest, depth(child, above + 1))
			if deepest > LinkLimits.MAX_DEPTH:
				return deepest
	return deepest

## "" where `value` has `package`'s shape (SHAPES), else what is wrong. A declared field that is null is taken out.
static func shape_problem(package: String, value: Variant) -> String:
	if not SHAPES.has(package):
		return ""
	if value == null:
		return ""
	var row: Array = SHAPES[package]
	if (type_of(value) & int(row[0])) == 0:
		return "the body is %s" % type_string(typeof(value))
	if value is Dictionary:
		var fields: Dictionary = row[1]
		var nulls: Array = []
		for field: Variant in fields:
			if not (value as Dictionary).has(field):
				continue
			var found: Variant = (value as Dictionary)[field]
			if found == null:
				nulls.append(field)
			elif (type_of(found) & int(fields[field])) == 0:
				return "%s is %s" % [field, type_string(typeof(found))]
		for field: Variant in nulls:
			(value as Dictionary).erase(field)
	elif value is Array and int(row[2]) != 0:
		for entry: Variant in value:
			if (type_of(entry) & int(row[2])) == 0:
				return "an entry is %s" % type_string(typeof(entry))
	return ""

## Counts `count` dropped of `kind` (`detail` names the latest) and says so: the first of a kind at once, then at most
## once a LinkLimits.LOG_EVERY_MSEC with the count since.
func drop(kind: String, detail: String, count: int = 1) -> void:
	drops[kind] = drops.get(kind, 0) + count
	if kind == DROP_UNKNOWN:
		var name: String = detail if unknown_names.has(detail) or unknown_names.size() < LinkLimits.UNKNOWN_NAMES_KEPT \
			else "(other)"
		unknown_names[name] = unknown_names.get(name, 0) + count
	_since[kind] = _since.get(kind, 0) + count
	var now: int = Time.get_ticks_msec()
	if _said_at.has(kind) and now - _said_at[kind] < LinkLimits.LOG_EVERY_MSEC:
		return
	push_warning("MumeLink: dropped %d package(s), %s (latest: %s); %d of this kind this session"
		% [_since[kind], kind, detail.left(120), drops[kind]])
	_said_at[kind] = now
	_since[kind] = 0

## How many packages were dropped this session, of every kind.
func dropped() -> int:
	var total: int = 0
	for kind: String in drops:
		total += drops[kind]
	return total
