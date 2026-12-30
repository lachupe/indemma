class_name ProtocolFrames
extends RefCounted

# The one builder of fake frames (ARCH.29): what MMapper's FrontendMessages.cpp make* builders and MUME's own GMCP say,
# written once on this side, so that the demo studio, the capture and probe tools and the tests feed the readers the
# frames the wire carries and not a copy each. A frame is a [package, payload] pair, the shape OfflineLink.feed() and
# the demo studio take; the names are Protocol's.
#
# The rules are the producer's: a key MMapper always writes is always here (with a quiet default), a key it writes
# only when the line said something for it (makeCombatEvent's actor/target/verb..., makeCharStat's numbers, an
# account row's race and area) is here only when given and not empty. The golden frames of ARCH.4
# (tests/fixtures/protocol_frames/, one per MMapper builder with a golden) pin the key sets and value types:
# tests/protocol_frames_contract_smoke.gd builds each with the golden's own values and compares. A package MMapper
# does not implement (MMapper.Examine.Reply, spec "planned") has no builder here until it does.
#
# Fields a builder takes as `fields` are the optional ones, by their wire names; MUME's own packages (Char.Vitals,
# Room.Chars.*, Group.*) are MUME's words and pass `fields` as they are.

## A frame: the package and its payload.
static func frame(package: String, payload: Variant = null) -> Array:
	return [package, payload]

## `fields` without the keys whose value is empty: the "quiet on the wire" rule (`putText`, `putNumber`).
static func quiet(fields: Dictionary) -> Dictionary:
	var kept: Dictionary = {}
	for key: Variant in fields:
		var value: Variant = fields[key]
		if value == null or (value is String and (value as String).is_empty()):
			continue
		kept[key] = value
	return kept

# -- MUME's own packages, relayed ----------------------------------------------------------------------------

static func char_name(name: String) -> Array:
	return frame(Protocol.CHAR_NAME, {"name": name})

static func char_status_vars(fields: Dictionary) -> Array:
	return frame(Protocol.CHAR_STATUS_VARS, fields)

static func char_vitals(fields: Dictionary) -> Array:
	return frame(Protocol.CHAR_VITALS, fields)

static func group_set(members: Array) -> Array:
	return frame(Protocol.GROUP_SET, members)

static func group_update(fields: Dictionary) -> Array:
	return frame(Protocol.GROUP_UPDATE, fields)

## A creature of the room as Room.Chars.Add / Set lists it: id, name, type and position always, the rest (weapon,
## fighting, riding) when given.
static func room_char(id: int, name: String, type: String = "npc", position: String = "standing",
		fields: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"id": id, "name": name, "type": type, "position": position}
	entry.merge(fields, true)
	return entry

## A Room.Chars.Set entry of someone fighting: Room.Chars.Set's `fighting` is a name ("you") or an id.
static func room_char_fighting(id: int, name: String, fighting: Variant, type: String = "npc") -> Dictionary:
	var entry: Dictionary = {"id": id, "name": name, "type": type, "fighting": fighting}
	return entry

static func room_chars_set(entries: Array) -> Array:
	return frame(Protocol.ROOM_CHARS_SET, entries)

static func room_chars_add(entry: Dictionary) -> Array:
	return frame(Protocol.ROOM_CHARS_ADD, entry)

static func room_chars_remove(id: int) -> Array:
	return frame(Protocol.ROOM_CHARS_REMOVE, id)

static func room_chars_update(id: int, fields: Dictionary) -> Array:
	var payload: Dictionary = {"id": id}
	payload.merge(fields, true)
	return frame(Protocol.ROOM_CHARS_UPDATE, payload)

# -- MMapper's packages, one per make* builder -----------------------------------------------------------------

## makeTerminalOutput(): the text, always ansi, utf-8, with its source and whether a go-ahead ended it.
static func terminal_output(text: String, source: String = "mud", go_ahead: bool = false, places: Array = []) -> Array:
	var payload: Dictionary = {"text": text, "format": "ansi", "encoding": "utf-8", "source": source, "goAhead": go_ahead}
	if not places.is_empty():
		payload["xml"] = places
	return frame(Protocol.MMAPPER_TERMINAL_OUTPUT, payload)

## makeSessionState(): all of its always-present keys (`packages` among them; `{"packages": null}` erases it, as an old MMapper has none), from `fields` over the quiet defaults (a session of a
## driving frontend, upstream connected, in the game); `login` and `rememberUnavailable` only when given. The core
## backend's shape: no `mapLoaded`, `mapName`, `mapRooms` or `mapGeneration` (MMapper's map is not read, ADR 0169).
static func session_state(fields: Dictionary = {}) -> Array:
	var payload: Dictionary = {"itemCommands": 8, "trade": 1, "commandState": 1, "quiet": 1, "hidden": 1, "log": 1, "viewer": "external",
		"upstream": "connected",
		"echo": true, "role": "driving", "game": "playing", "rememberedAccount": null,
		"packages": Array(SessionState.sent_packages())}
	payload.merge(fields, true)
	if payload["packages"] == null:
		payload.erase("packages")
	return frame(Protocol.MMAPPER_SESSION_STATE, payload)

static func command_state(id: String, state: String, fields: Dictionary = {}) -> Array:
	var payload: Dictionary = {"id": id, "text": "", "sender": "button", "source": "", "costs": false, "state": state, "reason": "",
		"mayHaveHappened": state in [CommandLine.SENT, CommandLine.DONE, CommandLine.UNCLEAR], "ground": "", "answer": [], "ageMs": 0}
	payload.merge(fields, true)
	return frame(Protocol.MMAPPER_COMMAND_STATE, payload)

## makeCombatEvent(): kind and text always; `outcome` for a blow only; actor, target, phase, verb, part, quality,
## severity, effect and detail only where not empty (`fields` by those names).
static func combat_event(kind: String, text: String, fields: Dictionary = {}) -> Array:
	var payload: Dictionary = {"kind": kind, "text": text}
	var optional: Dictionary = {}
	for key: String in ["actor", "target", "phase", "verb", "part", "quality", "severity", "effect", "detail"]:
		optional[key] = fields.get(key, "")
	payload.merge(quiet(optional), true)
	if kind == Protocol.COMBAT_KIND_BLOW:
		payload["outcome"] = str(fields.get("outcome", "hit"))
	return frame(Protocol.MMAPPER_COMBAT_EVENT, payload)

## makeXmlElement(): tag, category and text always; `direction` only when there is one, `attributes` and `children`
## (each an element's payload) only when not empty, `truncated` only when true.
static func xml_element(tag: String, category: String, text: String, fields: Dictionary = {}) -> Array:
	return frame(Protocol.MMAPPER_XML_ELEMENT, xml_payload(tag, category, text, fields))

static func xml_payload(tag: String, category: String, text: String, fields: Dictionary = {}) -> Dictionary:
	var payload: Dictionary = {"tag": tag, "category": category, "text": text}
	var direction: String = str(fields.get("direction", ""))
	if not direction.is_empty():
		payload["direction"] = direction
	for key: String in ["attributes", "children"]:
		var value: Variant = fields.get(key)
		if (value is Array and not (value as Array).is_empty()) or (value is Dictionary and not (value as Dictionary).is_empty()):
			payload[key] = value
	if bool(fields.get("truncated", false)):
		payload["truncated"] = true
	return payload

## One object of a room's contents, as makeRoomContents() writes it: every key always (null for what is not known).
static func room_object(index: int, line: String, fields: Dictionary = {}) -> Dictionary:
	var keyword: Variant = fields.get("keyword")
	var state: Dictionary = {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}
	state.merge(fields.get("state", {}), true)
	return {"index": index, "line": line, "name": fields.get("name"), "count": int(fields.get("count", 1)),
		"container": bool(fields.get("container", false)), "keyword": keyword, "target": fields.get("target", keyword),
		"state": state}

## makeRoomContents(): the room's ref at the top level (roomRef(): `serverId` where MUME gave one, as the core backend
## sends it; `ref` holds the keys wanted), `seen`, `entered` and `objects` always.
static func room_contents(ref: Dictionary, objects: Array, seen: bool = true, entered: bool = true) -> Array:
	var payload: Dictionary = {}
	payload.merge(ref, true)
	payload["seen"] = seen
	payload["entered"] = entered
	payload["objects"] = objects
	return frame(Protocol.MMAPPER_ROOM_CONTENTS, payload)

## makeCharStat(): affects, wounds and text always (empty by default); ob, db, pb, armour, wimpy, mood, alert,
## neededXp, neededTp, gold, wp and condition only when given in `fields` (condition when not empty).
static func char_stat(fields: Dictionary = {}) -> Array:
	var payload: Dictionary = {"affects": [], "wounds": [], "text": ""}
	var given: Dictionary = fields.duplicate()
	if given.has("condition") and (given["condition"] as Array).is_empty():
		given.erase("condition")
	payload.merge(quiet(given), true)
	return frame(Protocol.MMAPPER_CHAR_STAT, payload)

## makeCharAffects(): the whole list of the effects on the character, each row's name and source ("line" or "stat") always;
## `since` and `refreshed` (unix seconds) only where known (putNumber), a wound's severity, location, state, dirty and bandaged
## only for a wound. `rows` hold those keys as they are.
static func char_affects(rows: Array) -> Array:
	return frame(Protocol.MMAPPER_CHAR_AFFECTS, {"affects": rows})

## makeCharConsider(): verdict, grade and text always; `level` and `target` only when given (an event, never replayed).
static func char_consider(verdict: String, grade: int, text: String, fields: Dictionary = {}) -> Array:
	var payload: Dictionary = {"verdict": verdict, "grade": float(grade), "text": text}
	for key: String in ["level", "target"]:
		if fields.has(key):
			payload[key] = fields[key]
	return frame(Protocol.MMAPPER_CHAR_CONSIDER, payload)

## makeCommGroup(): `speaker` ("you" for the player's own), `text` and `line` (the whole line), always.
static func comm_group(speaker: String, text: String) -> Array:
	var line: String = "You tell the group '%s'" % text if speaker == "you" else "%s tells the group '%s'" % [speaker, text]
	return frame(Protocol.MMAPPER_COMM_GROUP, {"speaker": speaker, "text": text, "line": line})

## makeCharNeeds(): `hungry` and `thirsty` (booleans), each only when given; a need no line spoke of is left out.
static func char_needs(fields: Dictionary = {}) -> Array:
	return frame(Protocol.MMAPPER_CHAR_NEEDS, fields.duplicate())

## makeRoomSocial(): `actor`, `social`, `form` and `text` always; `target` only when given ("you" for the player).
static func room_social(actor: String, social: String, target: String = "", form: String = "alone") -> Array:
	var payload: Dictionary = {"actor": actor, "social": social, "form": form, "text": ""}
	if not target.is_empty():
		payload["target"] = target
	return frame(Protocol.MMAPPER_ROOM_SOCIAL, payload)

## makeCharScore(): `text` always; every other key only when given (abilities as one object of the seven).
static func char_score(fields: Dictionary = {}) -> Array:
	var payload: Dictionary = {"text": ""}
	payload.merge(quiet(fields), true)
	return frame(Protocol.MMAPPER_CHAR_SCORE, payload)

## makeCharBurden(): pounds and text always, the word when not empty.
static func char_burden(pounds: int, word: String = "", text: String = "") -> Array:
	var payload: Dictionary = {"pounds": pounds, "text": text}
	payload.merge(quiet({"word": word}), true)
	return frame(Protocol.MMAPPER_CHAR_BURDEN, payload)

## makeCharLevel(): level and text always; xp, neededXp, tp, neededTp only when given in `fields`.
static func char_level(level: int, fields: Dictionary = {}, text: String = "") -> Array:
	var payload: Dictionary = {"level": level, "text": text}
	payload.merge(quiet(fields), true)
	return frame(Protocol.MMAPPER_CHAR_LEVEL, payload)

## makeAccountMenu(): the commands, each name and usage always, help when not empty; `sorts` only when not empty.
static func account_menu(commands: Array, sorts: Array = []) -> Array:
	var rows: Array = []
	for command: Dictionary in commands:
		var row: Dictionary = {"name": command.get("name", ""), "usage": command.get("usage", "")}
		row.merge(quiet({"help": command.get("help", "")}), true)
		rows.append(row)
	var payload: Dictionary = {"commands": rows}
	if not sorts.is_empty():
		payload["sorts"] = sorts
	return frame(Protocol.MMAPPER_ACCOUNT_MENU, payload)

## One row of makeAccountChars(): name, lvl and playing always; race, sub, class, level, logon, area, rent and
## delete only when given and not empty.
static func account_char(name: String, lvl: String, playing: bool = false, fields: Dictionary = {}) -> Dictionary:
	var row: Dictionary = {"name": name, "lvl": lvl, "playing": playing}
	row.merge(quiet(fields), true)
	return row

## makeAccountChars(): `chars` always, `account` when not empty; `more` (true) and `percent` only for a cut list.
static func account_chars(account: String, chars: Array, more: bool = false, percent: int = -1) -> Array:
	var payload: Dictionary = quiet({"account": account})
	payload["chars"] = chars
	if more:
		payload["more"] = true
		if percent >= 0:
			payload["percent"] = percent
	return frame(Protocol.MMAPPER_ACCOUNT_CHARS, payload)

static func question_state(id: int, text: String = "", choices: Array = []) -> Array:
	var payload: Dictionary = {"open": not choices.is_empty(), "id": id}
	if not choices.is_empty():
		payload.merge({"text": text, "choices": choices})
	return frame(Protocol.MMAPPER_QUESTION_STATE, payload)

## makeAccountReply(): kind and text always; seconds and command only when given.
static func account_reply(kind: String, text: String, seconds: int = -1, command: String = "") -> Array:
	var payload: Dictionary = {"kind": kind, "text": text}
	if seconds >= 0:
		payload["seconds"] = seconds
	payload.merge(quiet({"command": command}), true)
	return frame(Protocol.MMAPPER_ACCOUNT_REPLY, payload)
