class_name SpaceKind
extends RefCounted

const KINDS: String = "space_kinds"
const NAMED_OVER: Array[String] = ["house", "hut"]
const LEGEND_DOOR: String = "legend_home"
const FOREST_OVER: Array[String] = ["house", "hut", "cave", "door", "gate"]
const FOREST_KEEPS: Array[String] = ["barrow", "mine", "path"]

static func of(hand: Dictionary, found: Dictionary, name: String, guess: String, place: Dictionary = {}) -> Dictionary:
	var base: Dictionary = _below(hand, found, name, guess)
	var said: String = str(place.get("said", ""))
	var kind: String = said if not said.is_empty() else str(base["icon"])
	var out: Dictionary = base.merged({"kind": kind, "under": ""}, true)
	if bool(place.get("path", false)):
		out.merge({"icon": "path", "by": "rule", "rung": "path", "kind": "path"}, true)
	elif bool(place.get("forest", false)) and wood_takes(out) and str(place.get("display", "")) in ["", "portal"]:
		out.merge({"icon": "thicket", "rung": "forest", "under": str(base["icon"])}, true)
	if bool(place.get("legend", false)):
		out.merge({"icon": LEGEND_DOOR, "by": "rule", "rung": "legend", "under": ""}, true)
	return out

static func wood_takes(kind_of: Dictionary) -> bool:
	return str(kind_of["by"]) != "hand" and str(kind_of["icon"]) in FOREST_OVER and not str(kind_of["kind"]) in FOREST_KEEPS

static func _below(hand: Dictionary, found: Dictionary, name: String, guess: String) -> Dictionary:
	if hand.has("icon"):
		return {"icon": str(hand["icon"]), "by": "hand", "rung": "hand"}
	var family: String = str(hand.get("family", ""))
	var settlements: Dictionary = _table("settlement_families")
	if settlements.has(family):
		return {"icon": str(settlements[family]), "by": "hand", "rung": "family"}
	if found.has("icon"):
		return {"icon": str(found["icon"]), "by": "rule", "rung": "rule"}
	return {"icon": named_over(name, guess), "by": "rooms", "rung": "rooms"}

static func named_icon(name: String) -> String:
	var said: String = name.to_lower()
	if WordLists.rx("space_kind.VILLAGE_NAMES").search(said) != null:
		return "village"
	if WordLists.rx("space_kind.TOWN_NAMES").search(said) != null:
		return "town"
	return ""

static func named_over(name: String, icon: String) -> String:
	var named: String = named_icon(name) if icon in NAMED_OVER else ""
	return icon if named.is_empty() else named

static func agrees(family: String, icon: String) -> bool:
	var agree: Dictionary = _table("agrees")
	if family.is_empty() or icon.is_empty() or not agree.has(family):
		return true
	return icon in (agree[family] as Array)

static func _table(key: String) -> Dictionary:
	var value: Variant = Vocab.table(KINDS).get(key, {})
	return value if value is Dictionary else {}

static func settlement_icon(name: String, size: int, settled: bool, settings: RuleSettings) -> String:
	if settings.regex("camp_names").search(name.to_lower()) != null:
		return "gate"
	var named: String = named_icon(name)
	if not named.is_empty():
		return named
	if not settled:
		return "gate"
	return "town" if size >= settings.city_rooms else "village"
