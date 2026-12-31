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
const DROP_BAD_UTF8: String = "bad-utf8"

## The types of a value, as bits. SHORT is a text of at most LinkLimits.SHORT_TEXT characters: a field typed SHORT
## (and not TEXT) refuses a longer one.
const TEXT: int = 1
const NUMBER: int = 2
const BOOL: int = 4
const OBJECT: int = 8
const LIST: int = 16
const SHORT: int = 32
## A field MUME clears by sending null (Room.Chars' `"fighting": null` ends a fight): its null reaches the reader, whose
## merge clears the old value. Without this bit a null field is taken out, as the readers cast it (FIX.839); taken out
## of an update it kept the old value (keeper_card_smoke, 2026-12-03: a keeper fought the player forever).
const CLEARED: int = 64
const COLOURLESS: int = 128
const ANY: int = TEXT | SHORT | NUMBER | BOOL | OBJECT | LIST
## What int() and float() take without a script error (a text gives 0 where it is no number).
const WHOLE: int = NUMBER | TEXT | SHORT | BOOL
## What bool() takes without a script error.
const FLAG: int = BOOL | NUMBER
## A name, a label, a keyword.
const NAME: int = SHORT

const LABELS: Array = [SHORT | NUMBER | LIST, {}, SHORT | NUMBER, 32]
const ROOM_CHAR: Dictionary = {"id": WHOLE, "name": NAME, "labels": LABELS, "type": SHORT, "position": SHORT,
	"fighting": SHORT | NUMBER | CLEARED, "riding": SHORT | NUMBER | CLEARED, "driving": SHORT | NUMBER | CLEARED,
	"weapon": SHORT | BOOL | CLEARED}
const GROUP_MEMBER: Dictionary = {"id": WHOLE, "name": NAME, "label": SHORT | NUMBER, "labels": LABELS, "type": SHORT,
	"position": SHORT, "room": TEXT, "mapid": WHOLE, "hp": WHOLE, "maxhp": WHOLE, "mana": WHOLE, "maxmana": WHOLE,
	"mp": WHOLE, "maxmp": WHOLE, "ride": FLAG, "sanctuary": FLAG, "blind": FLAG, "bashed": FLAG, "slept": FLAG,
	"poison": FLAG, "wound": FLAG, "hungry": FLAG, "thirsty": FLAG, "snared": FLAG, "waiting": FLAG}
## An item the character carries or wears, or one in a container.
const ITEM: Dictionary = {"count": WHOLE, "index": WHOLE, "twoHanded": FLAG, "name": TEXT, "text": TEXT, "slot": TEXT,
	"label": TEXT, "flags": [LIST | TEXT, {}, 0, 0]}
const ITEMS: Array = [LIST, {}, ITEM, 0]
## A thing on the ground of a room (MMapper.Room.Contents).
const ROOM_OBJECT: Dictionary = {"index": WHOLE, "count": WHOLE, "container": FLAG, "name": TEXT, "line": TEXT,
	"keyword": TEXT, "target": TEXT, "items": ITEMS, "holds": ITEMS}
const TRACK_ENTRY: Dictionary = {"who": TEXT, "enemy": FLAG, "count": WHOLE, "quality": SHORT, "bloody": FLAG,
	"dir": SHORT, "from": FLAG, "age": TEXT}

## Package -> the shape of its body (FIX.839: every field a reader casts or walks is named here, so a wrong type is
## dropped, or a null taken out, at the edge and never meets int(), float(), bool() or a loop in a reader). A shape is
##   - an int: the value's types (the bits above), its inside unchecked;
##   - a Dictionary: an object, {field: the field's shape}; a field it does not name is not checked;
##   - an Array [types, {field: shape} (where the value is an object), the entries' shape (where it is a list; 0
##     unchecked), the most entries (0: LinkLimits.LIST_MOST)].
## A field that is null is taken out (MMapper writes null for "not known"), so the reader's .get(field, default) gives
## its default; an entry of a list that is null is a wrong type. The types are those of the golden frames
## (tests/fixtures/protocol_frames/, pinned to MMapper's builders by protocol_frames_contract_smoke) and of MUME's GMCP
## as the readers take it; a numeric field a reader takes through int()/float() is WHOLE, a flag through bool() FLAG.
## A known package without a row is not shape-checked (its readers check its top value themselves). The ratchet of
## tests/architecture_smoke.gd ("net_casts") counts the raw casts left in the readers and never rises.
const SHAPES: Dictionary = {
	# MUME's own, relayed.
	Protocol.CHAR_NAME: {"name": TEXT},
	Protocol.CHAR_STATUS_VARS: OBJECT,
	Protocol.CHAR_VITALS: OBJECT,
	Protocol.COMM_CHANNEL_TEXT: {"talker": ANY | COLOURLESS, "text": ANY, "destination": ANY | COLOURLESS},
	Protocol.EVENT_DARKNESS: OBJECT,
	Protocol.EVENT_MOON: {"what": TEXT},
	Protocol.EVENT_SUN: {"what": TEXT},
	Protocol.GROUP_ADD: GROUP_MEMBER,
	Protocol.GROUP_REMOVE: NUMBER,
	Protocol.GROUP_SET: [LIST, {}, GROUP_MEMBER, LinkLimits.PEOPLE_MOST],
	Protocol.GROUP_UPDATE: GROUP_MEMBER,
	Protocol.ROOM_KNOWN_LIST: [LIST | OBJECT, {}, 0, LinkLimits.MAX_MESSAGE_BYTES],
	Protocol.ROOM_KNOWN_ADD: OBJECT | NUMBER,
	Protocol.ROOM_KNOWN_UPDATED: OBJECT | NUMBER,
	Protocol.ROOM_INFO: OBJECT,
	Protocol.ROOM_UPDATE_EXITS: OBJECT,
	Protocol.ROOM_CHARS_ADD: ROOM_CHAR,
	Protocol.ROOM_CHARS_REMOVE: NUMBER,
	Protocol.ROOM_CHARS_SET: [LIST, {}, ROOM_CHAR, LinkLimits.PEOPLE_MOST],
	Protocol.ROOM_CHARS_UPDATE: ROOM_CHAR,
	# MMapper's.
	Protocol.MMAPPER_ACCOUNT_CHARS: {"account": TEXT, "more": FLAG, "chars": [LIST, {}, {"playing": FLAG}, 0]},
	Protocol.MMAPPER_ACCOUNT_MENU: {"sorts": LIST},
	Protocol.MMAPPER_ACCOUNT_REPLY: {"kind": TEXT, "text": TEXT},
	Protocol.MMAPPER_CHAR_ABILITIES: OBJECT,
	Protocol.MMAPPER_CHAR_BURDEN: {"pounds": NUMBER, "word": TEXT, "text": TEXT},
	Protocol.MMAPPER_CHAR_COMMAND: OBJECT,
	Protocol.MMAPPER_CHAR_IMPROVED: {"skill": TEXT, "text": TEXT},
	Protocol.MMAPPER_INN_OFFER: OBJECT,
	Protocol.MMAPPER_LOG_LINE: {"plain": TEXT, "text": TEXT, "tags": LIST},
	Protocol.MMAPPER_LOG_EXPLAINED: OBJECT,
	Protocol.MMAPPER_SHOP_DEAL: OBJECT,
	Protocol.MMAPPER_TERMINAL_FILTER: OBJECT,
	Protocol.MMAPPER_TERMINAL_HIDDEN: OBJECT,
	Protocol.MMAPPER_TRADE_OPERATION: OBJECT,
	Protocol.MMAPPER_CHAR_AFFECTS: {"affects": [LIST, {}, OBJECT, 0]},
	Protocol.MMAPPER_CHAR_CONSIDER: {"grade": NUMBER, "target": TEXT, "text": TEXT, "verdict": TEXT},
	Protocol.MMAPPER_CHAR_CONTAINER: {"closed": FLAG, "complete": BOOL, "contentsKnown": BOOL, "items": ITEMS},
	Protocol.MMAPPER_CHAR_EQUIPMENT: {"complete": BOOL, "items": ITEMS},
	Protocol.MMAPPER_CHAR_FOLLOWERS: {"followers": [LIST, {}, OBJECT, LinkLimits.PEOPLE_MOST]},
	Protocol.MMAPPER_CHAR_ITEM: {"replies": [LIST, {}, OBJECT, 0], "items": ITEMS},
	Protocol.MMAPPER_CHAR_INVENTORY: {"complete": BOOL, "items": ITEMS, "peek": FLAG},
	Protocol.MMAPPER_CHAR_LANGUAGES: {"complete": BOOL, "languages": [LIST, {}, {"speaking": FLAG}, 0]},
	Protocol.MMAPPER_CHAR_LEVEL: {"level": NUMBER, "neededTp": NUMBER, "neededXp": NUMBER, "text": TEXT,
		"tp": NUMBER, "xp": NUMBER},
	Protocol.MMAPPER_CHAR_NEEDS: {"hungry": BOOL, "thirsty": BOOL},
	Protocol.MMAPPER_CHAR_REFUSED: {"action": TEXT, "reason": TEXT, "text": TEXT, "target": TEXT, "dir": TEXT},
	Protocol.MMAPPER_CHAR_SCORE: {"reply": SHORT, "complete": BOOL, "gold": WHOLE, "silver": WHOLE, "copper": WHOLE},
	Protocol.MMAPPER_CHAR_SKILLS: {"complete": FLAG, "rows": [LIST, {}, {"trained": FLAG}, 0]},
	Protocol.MMAPPER_CHAR_STAT: {"complete": BOOL, "gold": WHOLE, "silver": WHOLE, "copper": WHOLE},
	Protocol.MMAPPER_CHAR_TRACK: {"kind": SHORT, "tracks": [LIST, {}, TRACK_ENTRY, 0], "who": TEXT, "enemy": FLAG,
		"quality": SHORT, "bloody": FLAG, "dir": SHORT, "from": FLAG, "age": TEXT, "pursued": FLAG, "why": SHORT},
	Protocol.MMAPPER_CHAR_TROPHIES: {"complete": FLAG, "paged": FLAG, "rows": [LIST, {}, {"player": FLAG}, 0]},
	Protocol.MMAPPER_CHAR_WHOIS: {"name": TEXT, "fullname": TEXT, "asked": TEXT, "title": TEXT, "sex": SHORT, "about": TEXT,
		"level": WHOLE, "retired": FLAG, "seen": TEXT, "age": {"years": WHOLE, "months": WHOLE, "days": WHOLE},
		"height": TEXT, "weight": TEXT, "fellowship": TEXT, "resets": [LIST, {}, {"what": TEXT, "when": TEXT}, 0],
		"text": [LIST, {}, TEXT, 0], "complete": FLAG},
	Protocol.MMAPPER_CHAR_WIMPY: {"wimpy": NUMBER},
	Protocol.MMAPPER_COMBAT_EVENT: {"actor": TEXT, "detail": TEXT, "effect": TEXT, "kind": TEXT, "outcome": TEXT, "part": TEXT,
		"severity": TEXT, "target": TEXT, "text": TEXT, "verb": TEXT},
	Protocol.MMAPPER_COMMAND_STATE: {"id": TEXT, "text": TEXT, "sender": TEXT, "source": TEXT, "costs": BOOL, "state": TEXT,
		"reason": TEXT, "mayHaveHappened": BOOL, "ground": TEXT, "answer": [LIST, {}, TEXT, 0], "answerCut": BOOL,
		"value": NUMBER, "offer": NUMBER, "ageMs": NUMBER, "sentMs": NUMBER, "answeredMs": NUMBER, "wireSequence": NUMBER,
		"operation": {"id": TEXT, "action": TEXT, "step": WHOLE, "steps": WHOLE, "done": WHOLE, "refused": WHOLE, "unclear": WHOLE}},
	Protocol.MMAPPER_COMM_GROUP: {"line": TEXT | COLOURLESS, "speaker": TEXT | COLOURLESS, "text": TEXT | COLOURLESS},
	Protocol.MMAPPER_GUILD_PRACTISED: {"rows": [LIST, {}, OBJECT, 0]},
	Protocol.MMAPPER_GUILD_TEACHER: {"rows": [LIST, {}, OBJECT, 0]},
	Protocol.MMAPPER_INPUT_ECHO: {"source": TEXT, "text": TEXT},
	Protocol.MMAPPER_INPUT_REPLY: {"complete": BOOL, "processed": BOOL, "text": TEXT, "status": TEXT, "lines": LIST, "ids": [LIST, {}, WHOLE, 0],
		"sheet": {"citizen": TEXT, "warFame": TEXT, "playedHours": NUMBER, "ob": NUMBER, "db": NUMBER, "pb": NUMBER, "armour": NUMBER,
			"wimpy": NUMBER, "hp": NUMBER, "maxhp": NUMBER, "mana": NUMBER, "maxmana": NUMBER, "mp": NUMBER, "maxmp": NUMBER}},
	Protocol.MMAPPER_LOG_RULE_SAVED: {"ok": FLAG},
	Protocol.MMAPPER_LOG_RULES: {"user": LIST, "disabled": LIST},
	Protocol.MMAPPER_MAP_POSITION: {"area": TEXT, "exits": OBJECT, "name": TEXT, "terrain": TEXT,
		"serverId": NUMBER | TEXT},
	Protocol.MMAPPER_QUESTION_STATE: {"open": FLAG, "id": WHOLE, "text": TEXT, "choices": [LIST, {}, TEXT, 0]},
	Protocol.MMAPPER_ROOM_CONTAINER: {"closed": FLAG, "complete": BOOL, "contentsKnown": BOOL, "items": ITEMS},
	Protocol.MMAPPER_ROOM_CONTENTS: {"complete": BOOL, "entered": BOOL, "objects": [LIST, {}, ROOM_OBJECT, 0], "seen": BOOL,
		"serverId": NUMBER | TEXT},
	Protocol.MMAPPER_ROOM_DOOR: {"doors": [LIST, {}, OBJECT, 0]},
	Protocol.MMAPPER_ROOM_EVENT: {"actor": TEXT, "detail": TEXT, "kind": TEXT, "phase": TEXT, "target": TEXT,
		"text": TEXT},
	Protocol.MMAPPER_ROOM_HAND_RAISED: {"keyword": TEXT, "name": TEXT, "text": TEXT},
	Protocol.MMAPPER_ROOM_LOOK: {"command": TEXT, "dir": TEXT, "door": OBJECT, "dropped": LIST, "kind": TEXT,
		"lines": LIST, "raw": LIST, "reasons": LIST, "room": NUMBER | TEXT, "text": TEXT, "uncertain": BOOL},
	Protocol.MMAPPER_ROOM_SOCIAL: {"actor": TEXT, "form": TEXT, "social": TEXT, "target": TEXT, "text": TEXT},
	Protocol.MMAPPER_SESSION_ERROR: {"code": TEXT, "message": TEXT},
	Protocol.MMAPPER_SESSION_STATE: {"commandState": NUMBER, "echo": BOOL, "game": TEXT, "hidden": NUMBER, "itemCommands": NUMBER,
		"log": NUMBER, "packages": LIST, "quiet": NUMBER, "role": TEXT, "trade": NUMBER, "upstream": TEXT, "viewer": TEXT},
	Protocol.MMAPPER_SHOP_LIST: {"complete": FLAG, "paged": FLAG, "rows": [LIST, {}, {"price_exact": FLAG}, 0]},
	Protocol.MMAPPER_TERMINAL_OUTPUT: {"text": TEXT, "source": TEXT, "goAhead": BOOL, "format": TEXT,
		"encoding": TEXT, "xml": LIST},
	Protocol.MMAPPER_TIME_STATE: {"dawnHour": NUMBER, "day": NUMBER, "duskHour": NUMBER, "hour": NUMBER,
		"minute": NUMBER, "month": NUMBER, "monthName": TEXT, "moon": {"level": WHOLE, "waxing": FLAG, "zenithMinute": WHOLE},
		"phase": TEXT, "precision": TEXT, "season": TEXT, "secondsPerHour": NUMBER, "weekday": TEXT, "year": NUMBER},
	Protocol.MMAPPER_VIEW_TEXT: {"title": TEXT, "text": TEXT},
	Protocol.MMAPPER_WEATHER_EVENT: {"changing": BOOL, "direction": TEXT, "kind": TEXT, "level": TEXT, "text": TEXT},
	Protocol.MMAPPER_WEATHER_GROUND: {"entered": BOOL, "frost": TEXT, "ice": TEXT, "room": OBJECT, "snow": TEXT},
	Protocol.MMAPPER_XML_ELEMENT: {"attributes": OBJECT, "category": TEXT, "children": LIST, "tag": TEXT,
		"text": TEXT, "direction": TEXT, "truncated": BOOL},
}

const VOCAB_FILE: String = "res://data/protocol/protocol_vocab.json"
const NOT_NAMES: PackedStringArray = ["SUBSCRIBE_", "COMBAT_KIND_", "XML_TAG_", "ROOM_EVENT_"]

## A multi-byte UTF-8 sequence as RFC 3629 allows it (no overlong form, no surrogate, nothing past U+10FFFF), over a
## frame's bytes read as one character each (frame_text()).
const UTF8_SEQUENCE: String = "[\\x{C2}-\\x{DF}][\\x{80}-\\x{BF}]|\\x{E0}[\\x{A0}-\\x{BF}][\\x{80}-\\x{BF}]" \
	+ "|[\\x{E1}-\\x{EC}\\x{EE}\\x{EF}][\\x{80}-\\x{BF}]{2}|\\x{ED}[\\x{80}-\\x{9F}][\\x{80}-\\x{BF}]" \
	+ "|\\x{F0}[\\x{90}-\\x{BF}][\\x{80}-\\x{BF}]{2}|[\\x{F1}-\\x{F3}][\\x{80}-\\x{BF}]{3}|\\x{F4}[\\x{80}-\\x{8F}][\\x{80}-\\x{BF}]{2}"

## The known names (known_names()), made on first use.
var _known: Dictionary[String, bool] = {}
## The clock of the log's rate limit (the session's one clock; a test freezes and moves it).
var clock := SessionClock.new()

## The text of the last frame frame_text() let through.
var text: String = ""
## The body of the last package decode() let through.
var payload: Variant = null
## Kind (DROP_*) -> how many were dropped this session.
var drops: Dictionary[String, int] = {}
var last_drop: String = ""
## Unknown name -> how many came; at most LinkLimits.UNKNOWN_NAMES_KEPT names, the rest under "(other)".
var unknown_names: Dictionary[String, int] = {}
## Kind -> when its last line was written (msec), and how many came since.
var _said_at: Dictionary[String, int] = {}
var _since: Dictionary[String, int] = {}

## Whether `package` is a name the client knows (Protocol's, or MMapper's table).
func knows(package: String) -> bool:
	if _known.is_empty():
		_known = known_names()
	return _known.has(package)

## Every known package name: Protocol's constants (not the subscriptions and wire words) and MMapper's table.
static func known_names() -> Dictionary[String, bool]:
	var names: Dictionary[String, bool] = {}
	var constants: Dictionary = (Protocol as Script).get_script_constant_map()
	for constant: String in constants:
		var value: Variant = constants[constant]
		if value is String and not _is_wire_word(constant):
			names[value] = true
	var vocab: Variant = JsonFile.read_if_exists(VOCAB_FILE)
	if vocab is Dictionary and (vocab as Dictionary).get("packages") is Array:
		for entry: Variant in (vocab as Dictionary)["packages"]:
			if entry is Dictionary and (entry as Dictionary).get("name") is String:
				names[(entry as Dictionary)["name"]] = true
	return names

static func is_name(package: String) -> bool:
	var constants: Dictionary = (Protocol as Script).get_script_constant_map()
	for constant: String in constants:
		if constants[constant] is String and constants[constant] == package and not _is_wire_word(constant):
			return true
	return known_names().has(package)

static func _is_wire_word(constant: String) -> bool:
	for prefix: String in NOT_NAMES:
		if constant.begins_with(prefix):
			return true
	return false

## Whether a text frame's bytes are UTF-8 (FIX.838, audit A3); its text is then `text`. The bytes are checked here
## without the engine's decoder, which prints an error for every frame it has to repair and passes a lossy string on:
## a frame that is not UTF-8, or holds a NUL (no JSON text does), is dropped and counted (DROP_BAD_UTF8) instead. The
## check is native work: the bytes as one character each (Latin-1, silent), the valid multi-byte sequences taken
## out by one expression, and what is left must be ASCII; an ASCII frame, nearly every one, needs only the first step.
static func valid_utf8(packet: PackedByteArray) -> bool:
	var bytes: String = packet.get_string_from_ascii()
	if bytes.length() != packet.size():
		return false
	if bytes.to_utf8_buffer().size() == packet.size():
		return true
	var rest: String = WordLists.compiled(UTF8_SEQUENCE).sub(bytes, "", true)
	return rest.to_utf8_buffer().size() == rest.length()

func frame_text(packet: PackedByteArray) -> bool:
	text = ""
	if not valid_utf8(packet):
		drop(DROP_BAD_UTF8, "%d bytes" % packet.size())
		return false
	text = packet.get_string_from_utf8()
	return true

## Whether the package `package` with the JSON text `body` may go to the readers; its body is then `payload`.
func decode(package: String, body: String) -> bool:
	payload = null
	if package.length() > LinkLimits.MAX_NAME_LENGTH or not knows(package):
		drop(DROP_UNKNOWN, package.left(LinkLimits.MAX_NAME_LENGTH))
		return false
	var byte_count: int = body.to_utf8_buffer().size()
	if byte_count > LinkLimits.MAX_MESSAGE_BYTES:
		drop(DROP_TOO_BIG, "%s, %d bytes" % [package, byte_count])
		return false
	body = body.strip_edges()
	if body.is_empty():
		if SHAPES.has(package):
			drop(DROP_BAD_SHAPE, "%s, missing body" % package)
			return false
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
			return TEXT | SHORT if (value as String).length() <= LinkLimits.SHORT_TEXT else TEXT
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

## "" where `value` has `package`'s shape (SHAPES), else what is wrong. A named field that is null is taken out, unless
## its type has CLEARED (MUME's way to clear it): that null reaches the reader.
static func shape_problem(package: String, value: Variant) -> String:
	if not SHAPES.has(package):
		return ""
	return problem(SHAPES[package], value, "the body")

static func problem(shape: Variant, value: Variant, at: String) -> String:
	var types: int = OBJECT
	var fields: Dictionary = {}
	var entries: Variant = 0
	var most: int = LinkLimits.LIST_MOST
	if shape is int:
		types = shape
	elif shape is Dictionary:
		fields = shape
	else:
		var row: Array = shape
		types = row[0]
		fields = row[1]
		entries = row[2]
		most = row[3] if int(row[3]) > 0 else most
	if (type_of(value) & types) == 0:
		return "%s is %s" % [at, described(value)]
	if value is Dictionary and not fields.is_empty():
		var nulls: Array = []
		for field: Variant in fields:
			if not (value as Dictionary).has(field):
				continue
			var found: Variant = (value as Dictionary)[field]
			if found == null:
				if not (fields[field] is int and (int(fields[field]) & CLEARED) != 0):
					nulls.append(field)
				continue
			var wrong: String = problem(fields[field], found, "%s.%s" % [at, field])
			if not wrong.is_empty():
				return wrong
			if found is String and fields[field] is int and (int(fields[field]) & COLOURLESS) != 0:
				(value as Dictionary)[field] = AnsiText.plain(str(found))
		for field: Variant in nulls:
			(value as Dictionary).erase(field)
	elif value is Array:
		if (value as Array).size() > most:
			return "%s has %d entries (at most %d)" % [at, (value as Array).size(), most]
		if not (entries is int and int(entries) == 0):
			for entry: Variant in value:
				var wrong: String = problem(entries, entry, at + "[]")
				if not wrong.is_empty():
					return wrong
	return ""

## A value's type in a drop's line: "a text of N characters" for a long text.
static func described(value: Variant) -> String:
	if value is String and (value as String).length() > LinkLimits.SHORT_TEXT:
		return "a text of %d characters" % (value as String).length()
	return type_string(typeof(value))

## Counts `count` dropped of `kind` (`detail` names the latest) and says so: the first of a kind at once, then at most
## once a LinkLimits.LOG_EVERY_MSEC with the count since.
func drop(kind: String, detail: String, count: int = 1) -> void:
	drops[kind] = drops.get(kind, 0) + count
	last_drop = "%s: %s" % [kind, detail.left(300)]
	if kind == DROP_UNKNOWN:
		var name: String = detail if unknown_names.has(detail) or unknown_names.size() < LinkLimits.UNKNOWN_NAMES_KEPT \
			else "(other)"
		unknown_names[name] = unknown_names.get(name, 0) + count
	_since[kind] = _since.get(kind, 0) + count
	var now: int = clock.msec()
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
