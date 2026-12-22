class_name Reactions
extends RefCounted

signal rang(sound: String)

const SYSTEM_LAYER: String = "system"
const PART: String = "."
const LOG: String = "log"
const COMMS: String = "comms"
const INFO: String = "info"
const TOAST: String = "toast"
const CHANGE: String = "change"
const BANNER: String = "banner"
const LINE: String = "line"
const TRANSCRIPT: String = "transcript"
const COMBAT: String = "combat"
const GROUP: String = "group"
const FLOAT: String = "float"
const CARD: String = "card"
const NONE: String = "none"
const ZONES: Array[String] = [LOG, COMMS, INFO, TOAST, CHANGE, BANNER, LINE, FLOAT, CARD, TRANSCRIPT, COMBAT, GROUP, NONE]
const MARK_FIELDS: Array[String] = ["colour", "bold", "attention"]
const FIELDS: Array[String] = ["level", "zone", "sound", "colour", "bold", "attention"]
const TELL_FLOATING: String = "comm.tell.floating"
const SCREEN_LINE: String = "log.screen"
const ZONE_FOUND: String = "map.zone.found"
const MAP_UNPLACED: String = "map.unplaced"
const UNREAD_BOARDS: String = "news.unread"
const FIGHT_LINE: String = "fight.line"
const ACHIEVEMENT_RECORD: String = "moment.achievement.record"
const SECRET_RECORD: String = "moment.secret.record"
const LINK_CONNECTING: String = "link.connecting"
const LINK_CONNECTED: String = "link.connected"
const LINK_LOST: String = "link.lost"
const LINK_OLD: String = "link.old"
const LINK_AWAY: String = "link.away"
const SHOWN_ROOTS: Array[String] = ["call.", "creature.", "effect.", "fight.", "group.", "link.", "log.", "map.", "moment.",
	"news.", "scout."]
const GROUPS: Dictionary[String, String] = {
	"comm": "what people say", "log": "lines for the screen", "call": "your group's calls", "fight": "news of a fight",
	"moment": "your own moments", "effect": "spells, troubles and wounds on you", "map": "the map", "news": "the boards", "group": "who joins, leaves and changes in your group",
	"creature": "the creatures this client records", "scout": "scouting a zone", "link": "the link to MMapper and MUME",
	"blow": "sounds of blows", "you": "your own voice", "mob": "creatures' cries", "skill": "sounds of skills",
	"cast": "sounds of casting", "spell": "sounds of spells", "step": "steps", "ui": "buttons and windows",
}

class Answer:
	extends RefCounted

	var id: String = ""
	var zone: String = NONE
	var colour: String = ""
	var sound: String = ""
	var level: int = -1
	var off: bool = false

var waits: bool = false
var refresh: Callable = Callable()
var _rows: Array[Dictionary] = []
var _by_id: Dictionary[String, Array] = {}
var _answers: Dictionary[String, Answer] = {}

static func shipped() -> Reactions:
	var made := Reactions.new()
	made.waits = true
	return made

static func of_text(text: String) -> Reactions:
	var layer := InputProfile.new()
	layer.name = SYSTEM_LAYER
	for line: String in layer.read_text(text, "reactions"):
		push_warning(line)
	var layers: Array[InputProfile] = [layer]
	var made := Reactions.new()
	made.lay(rows_of(layers))
	return made

static func rows_of(layers: Array[InputProfile]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for rank: int in range(layers.size()):
		for key: String in layers[rank].actions:
			if InputProfile.rule_of(layers[rank].actions[key]) != "reaction":
				continue
			var row: Dictionary = layers[rank].actions[key].duplicate()
			row["layer"] = layers[rank].name
			row["key"] = key
			row["rank"] = rank
			stack(rows, row)
	return rows

static func stack(rows: Array[Dictionary], row: Dictionary) -> void:
	for index: int in range(rows.size() - 1, -1, -1):
		var under: Dictionary = rows[index]
		if under["key"] != row["key"]:
			continue
		if not is_system(under) and (not TypedRead.flag(row, "on", true) or under["pattern"] != row["pattern"]):
			rows.remove_at(index)
		elif TypedRead.flag(row, "on", true) and not TypedRead.flag(row, "off"):
			under["off"] = false
	rows.append(row)

static func is_system(row: Dictionary) -> bool:
	return TypedRead.text(row, "layer") == SYSTEM_LAYER

static func merged(under: Dictionary, over: Dictionary) -> Dictionary:
	var out: Dictionary = over.duplicate()
	for field: String in FIELDS:
		if under.has(field) and not over.has(field):
			out[field] = under[field]
	return out

static func names_field(row: Dictionary) -> bool:
	return FIELDS.any(func(field: String) -> bool: return row.has(field))

static func bare(kind: String, off: bool) -> Dictionary:
	return {"label": "", "pattern": kind, "commands": "", "on": true, "gag": false, "rule": "reaction", "off": off}

static func part(text: String) -> String:
	var out: String = ""
	for c: String in text.to_lower():
		if (c >= "a" and c <= "z") or (c >= "0" and c <= "9"):
			out += c
		elif not out.is_empty() and not out.ends_with("_"):
			out += "_"
	return out.trim_suffix("_")

static func hex(colour: String) -> String:
	return LineFates.PALETTE.get(colour, colour)

func lay(rows: Array[Dictionary]) -> void:
	waits = false
	_rows = rows
	_by_id.clear()
	_answers.clear()
	for row: Dictionary in rows:
		if not TypedRead.flag(row, "on", true):
			continue
		var id: String = TypedRead.text(row, "pattern")
		if not _by_id.has(id):
			_by_id[id] = []
		_by_id[id].append(row)

func _renew() -> void:
	if waits:
		lay(rows_of(ConfigTree.read_system()))
	elif refresh.is_valid():
		refresh.call()

func answer(id: String) -> Answer:
	_renew()
	if not _answers.has(id):
		_answers[id] = _answer_of(id)
	return _answers[id]

func given(id: String) -> Dictionary:
	_renew()
	var ranks: Dictionary[int, Array] = {}
	var at: String = id
	while not at.is_empty():
		var found: Array = _by_id.get(at, [])
		for index: int in range(found.size() - 1, -1, -1):
			var row: Dictionary = found[index]
			var rank: int = TypedRead.int_of(row, "rank")
			if not ranks.has(rank):
				ranks[rank] = []
			ranks[rank].push_front(row)
		var cut: int = at.rfind(PART)
		at = at.left(cut) if cut > 0 else ""
	var order: Array[int] = ranks.keys()
	order.sort()
	var out: Dictionary = {}
	for rank: int in order:
		for row: Dictionary in ranks[rank]:
			out = merged(out, row)
	return out

func _answer_of(id: String) -> Answer:
	var fields: Dictionary = given(id)
	var out := Answer.new()
	out.id = id
	out.off = TypedRead.flag(fields, "off")
	out.colour = hex(TypedRead.text(fields, "colour"))
	if out.off:
		out.level = 0
	else:
		out.zone = TypedRead.text(fields, "zone", NONE)
		out.sound = TypedRead.text(fields, "sound")
		out.level = TypedRead.int_of(fields, "level", -1)
	if id == LINK_LOST and out.zone == NONE:
		out.zone = TRANSCRIPT
	return out

func sound_of(id: String) -> String:
	return answer(id).sound

func names(id: String) -> bool:
	_renew()
	return _by_id.has(id)

func ships(id: String) -> bool:
	_renew()
	return _by_id.has(id) and _by_id[id].any(is_system)

func home_of(kind: String) -> String:
	_renew()
	for row: Dictionary in _by_id.get(kind, []):
		if is_system(row):
			return TypedRead.text(row, "zone", LOG)
	return LOG

func ring(on: Answer) -> void:
	if not on.sound.is_empty():
		rang.emit(on.sound)

func shipped_ids() -> Array[String]:
	_renew()
	var out: Array[String] = []
	for row: Dictionary in _rows:
		if is_system(row):
			out.append(TypedRead.text(row, "pattern"))
	return out

func sounds_under(roots: Array[String]) -> Array[String]:
	_renew()
	var out: Array[String] = []
	for id: String in _by_id.keys():
		if not roots.any(func(root: String) -> bool: return id.begins_with(root)):
			continue
		var sound: String = answer(id).sound
		if not sound.is_empty() and sound not in out:
			out.append(sound)
	return out

func overview() -> String:
	var parts: Dictionary[String, Array] = {}
	for id: String in shipped_ids():
		var pieces: PackedStringArray = id.split(PART)
		if not parts.has(pieces[0]):
			parts[pieces[0]] = []
		if pieces[1] not in parts[pieces[0]]:
			parts[pieces[0]].append(pieces[1])
	var lines: PackedStringArray = ["What the client does by itself (#reaction GROUP or #reaction ID shows the lines):"]
	for group: String in parts:
		lines.append("  %s — %s: %s" % [group, GROUPS.get(group, group), ", ".join(PackedStringArray(parts[group]))])
	return "\n".join(lines)

func page(word: String) -> String:
	_renew()
	var ids: Array[String] = []
	for id: String in _by_id.keys():
		if id == word or id.begins_with(word + PART):
			ids.append(id)
	var lines: PackedStringArray = []
	for id: String in ids:
		var shown: Dictionary = {}
		for row: Dictionary in _by_id[id]:
			shown = merged(shown, row)
		var rows: Array = _by_id[id]
		var last: Dictionary = rows.back()
		lines.append("%s (%s)" % [InputProfile.action_line(shown).trim_prefix("#reaction "), last["layer"]])
	return "" if lines.is_empty() else "Reactions, %s:\n%s" % [GROUPS.get(word, word), "\n".join(lines)]
