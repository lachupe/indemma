class_name RuleRows
extends RefCounted

const ALL: String = "all"
const CHARACTER: String = "char"
const BY_NAME: String = "name"
const BY_FILE: String = "file"
const IN_ORDER: String = "order"
const SORTS: Array[String] = [BY_NAME, BY_FILE, IN_ORDER]
const LINE_RULES: Array[String] = ["gag", "level", "mark", "reaction"]
const EDITED: Dictionary[String, Array] = {
	"bindings": ["bind"],
	"aliases": ["alias"],
	"vars": ["var", "list"],
	"actions": ["action"],
	"gags": ["gag", "level", "mark", "reaction"],
}
const ELSEWHERE: Array[String] = ["button", "include", "quick"]
const OTHER: String = "other"
const SESSION: String = "this session"
const INFO: int = 5

static func id_of(key: String) -> String:
	return key.substr(key.find("|") + 1)

static func verb_of(layer: InputProfile, key: String) -> String:
	var verb: String = key.get_slice("|", 0)
	return InputProfile.rule_of(layer.actions[id_of(key)]) if verb == "action" else verb

static func tab_of(layer: InputProfile, key: String, tabs: Array[String]) -> String:
	var verb: String = verb_of(layer, key)
	if verb in ELSEWHERE:
		return ""
	if verb in LINE_RULES:
		return "gags"
	if verb == "list":
		return "vars"
	var kind: String = InputProfile.kind_of_key(key)
	return kind if kind in tabs else "actions"

static func in_file(origin: String, file: String) -> bool:
	return file == ALL or origin == file or (file == CHARACTER and origin.begins_with("character"))

static func files(engine: CommandEngine) -> Array[InputProfile]:
	var out: Array[InputProfile] = []
	var seen: Dictionary[String, bool] = {}
	for layer: InputProfile in engine.layers():
		if not seen.has(layer.name) or not layer.lines.is_empty():
			out.append(layer)
		seen[layer.name] = true
	return out

static func winners(engine: CommandEngine) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	for layer: InputProfile in engine.layers():
		for key: String in layer.keys():
			out[key] = layer.name
	return out

static func every(engine: CommandEngine, tab: String, tabs: Array[String]) -> Array[Array]:
	var rows: Array[Array] = []
	var wins: Dictionary[String, String] = winners(engine)
	var laid: Array[InputProfile] = files(engine)
	for rank: int in range(laid.size()):
		var at: int = 0
		for key: String in laid[rank].keys():
			at += 1
			if tab_of(laid[rank], key, tabs) == tab:
				rows.append(row_of(engine, laid[rank], key, tab, wins[key], [rank, at]))
	if tab == "vars":
		for variable: String in engine.vars:
			if not wins.has("var|" + variable):
				rows.append([variable, "", engine.vars[variable], SESSION, {}, {"key": "", "over": "", "raw": false, "rank": laid.size(), "at": 0}])
	return rows

static func row_of(engine: CommandEngine, layer: InputProfile, key: String, tab: String, winner: String, place: Array[int]) -> Array:
	var id: String = id_of(key)
	var verb: String = verb_of(layer, key)
	var over: String = winner if winner != layer.name else ""
	var info: Dictionary = {"key": key, "over": over, "raw": verb not in EDITED[tab], "rank": place[0], "at": place[1]}
	var action: Dictionary = {}
	if key.begins_with("action|"):
		action = layer.actions[id].duplicate()
		action["layer"] = layer.name
		action["key"] = id
	if bool(info["raw"]):
		return ["#%s %s" % [verb, written_action(action) if not action.is_empty() else id], OTHER, layer.line_of(key), layer.name, action, info]
	match verb:
		"bind":
			return [id.substr(id.find("|") + 1), id.get_slice("|", 0), layer.bindings[id], layer.name, action, info]
		"var":
			return [id, "", str(engine.vars.get(id, layer.vars[id])) if over.is_empty() else layer.vars[id], layer.name, action, info]
		"list":
			return [id, "list", layer.lists[id], layer.name, action, info]
		"alias":
			return [id, InputBindings.PLAY, layer.aliases[id], layer.name, action, info]
		"gag":
			return [written_action(action), "gag", hits_of(engine, action) if over.is_empty() else "", layer.name, action, info]
		"level":
			return [written_action(action), "level", "Level %d" % int(action.get("level", 0)), layer.name, action, info]
		"mark":
			return [written_action(action), "mark", InputProfile.mark_words(action), layer.name, action, info]
		"reaction":
			return [written_action(action), "reaction", InputProfile.reaction_words(action), layer.name, action, info]
	return [written_action(action), "", str(action.get("commands", "")), layer.name, action, info]

static func written_action(action: Dictionary) -> String:
	var label: String = str(action.get("label", ""))
	var on: bool = bool(action.get("on", true))
	var pattern: String = str(action.get("pattern", ""))
	return pattern if label.is_empty() and on else ">%s%s %s" % ["" if on else "-", label, pattern]

static func hits_of(engine: CommandEngine, action: Dictionary) -> String:
	var hits: int = engine.fates.hits(str(action["key"]))
	return "%d this session" % hits if hits > 0 else ""

static func shown(rows: Array[Array], search: String, file: String, overridden: bool) -> Array[Array]:
	var wanted: PackedStringArray = search_words(search)
	return rows.filter(func(row: Array) -> bool:
		if not in_file(str(row[3]), file) or (file == ALL and not overridden and not str(row[INFO]["over"]).is_empty()):
			return false
		var text: String = searchable(" ".join(PackedStringArray([str(row[0]), str(row[1]), str(row[2]), KeysDialog.source_words(str(row[3]))])))
		return Array(wanted).all(func(word: String) -> bool: return word in text))

static func searchable(text: String) -> String:
	return text.to_lower().replace("'", "").replace("\"", "")

static func search_words(search: String) -> PackedStringArray:
	return searchable(search).split(" ", false)

static func sort(rows: Array[Array], by: String, contexts: Array, places: Dictionary) -> void:
	rows.sort_custom(func(a: Array, b: Array) -> bool:
		if by != BY_NAME and int(a[INFO]["rank"]) != int(b[INFO]["rank"]):
			return int(a[INFO]["rank"]) < int(b[INFO]["rank"])
		if by == IN_ORDER:
			return place_of(a, places) < place_of(b, places)
		var context: int = contexts.find(str(a[1])) - contexts.find(str(b[1]))
		if context != 0:
			return context < 0
		var named: int = str(a[0]).naturalnocasecmp_to(str(b[0]))
		return named < 0 if named != 0 else int(a[INFO]["rank"]) > int(b[INFO]["rank"]))

static func place_of(row: Array, places: Dictionary) -> int:
	var found: Dictionary = TypedRead.dict_of(TypedRead.dict(places, str(row[3])).get(str(row[INFO]["key"]), {}))
	return int(found.get("order", int(row[INFO]["at"]) + 100000))

static func heading_of(row: Array, places: Dictionary) -> String:
	var found: Dictionary = TypedRead.dict_of(TypedRead.dict(places, str(row[3])).get(str(row[INFO]["key"]), {}))
	return str(found.get("heading", ""))
