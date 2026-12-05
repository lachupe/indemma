class_name SpaceKind
extends RefCounted
## One kind for a place (FIX.797 step 4): what a space's way in is drawn as (its `icon`), decided here and nowhere else. The rungs, first
## that speaks wins:
##   1 hand     the hand's `icon`;
##   2 family   the hand's `family` where it names a settlement (data/vocab/space_kinds.json: `family: "village"` draws the village; MAPEDIT.1116,
##              REQ-23: of 23 hand villages 5 had no icon and were drawn as a cottage by their room counts);
##   3 words    the space's name says it is a village or a town outright (NAMED_SETTLEMENTS), over a house or a hut only;
##   4 rule     the rules' icon (found.json, SpaceRules: their kind, settlement_icon() for a gate);
##   5 rooms    the guess from its rooms' levels and terrain (LayoutPlacement.describe()).
## The hand's other families (house, cave, tower, keep, legend, stack ...) say how its rooms are laid out, not what its way in looks like,
## and do not draw (a `house` family entered up a chimney is a shaft). A hand line whose family and icon disagree is the hand's to settle:
## its icon still wins (ADR 0216, "never drop hand crafted models, unless hand-dropped"); tools/place_by_hand.py check_kinds() lists it.
## Facts row space.kind (docs/contracts/facts.json); tests/space_kind_smoke.gd.

## The hand families that name what the place is drawn as and their icon (`settlement_families`), and the icons a line of such a family
## agrees with (`agrees`): read here and by tools/place_by_hand.py check_kinds(), one file.
const KINDS_FILE: String = "res://data/vocab/space_kinds.json"
## The icons a name's settlement noun may replace: a building's. A cave, a stair, a shaft, a tower, a gate, a path keep their own.
const NAMED_OVER: Array[String] = ["house", "hut"]
## The settlement nouns of a name, and the icon each gives (the plain nouns only: RuleSettings' village words also take farm, row and
## homestead, which name a house as often as a village: "Farm House", "Fish Farm").
const NAMED_SETTLEMENTS: Array[Array] = [["\\b(?:village|hamlet)s?\\b", "village"], ["\\b(?:town|city)\\b", "town"]]

## What the space is drawn as: {"icon", "by", "rung"}: `rung` the rung that spoke (hand, family, words, rule, rooms), `by` MapLayout's
## `icon_by` (hand, rule, rooms: the family's word is the hand's, the name's the rule's). `hand`: the hand's own line; `found`: the rules' stored space; `name`: the space's name;
## `guess`: the rooms' icon. Pure.
static func of(hand: Dictionary, found: Dictionary, name: String, guess: String) -> Dictionary:
	if hand.has("icon"):
		return {"icon": str(hand["icon"]), "by": "hand", "rung": "hand"}
	var family: String = str(hand.get("family", ""))
	var settlements: Dictionary = _table("settlement_families")
	if settlements.has(family):
		return {"icon": str(settlements[family]), "by": "hand", "rung": "family"}
	var below: String = str(found["icon"]) if found.has("icon") else guess
	var named: String = named_icon(name)
	if not named.is_empty() and below in NAMED_OVER:
		return {"icon": named, "by": "rule", "rung": "words"}
	var by: String = "rule" if found.has("icon") else "rooms"
	return {"icon": below, "by": by, "rung": by}

## The icon a space's `name` gives it outright: "village" or "town" for a settlement noun, "" for none.
static func named_icon(name: String) -> String:
	var said: String = name.to_lower()
	for pair: Array in NAMED_SETTLEMENTS:
		if WordLists.compiled(str(pair[0])).search(said) != null:
			return str(pair[1])
	return ""

## Whether a hand line's `family` and `icon` agree: true where either is missing or the family names no settlement.
static func agrees(family: String, icon: String) -> bool:
	var agree: Dictionary = _table("agrees")
	if family.is_empty() or icon.is_empty() or not agree.has(family):
		return true
	return icon in (agree[family] as Array)

static func _table(key: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(KINDS_FILE)), key)

## What a place the rules call a gate, named `name`, of `size` rooms, is drawn as (SpaceRules' gate rung): "gate" for a camp or a fort;
## "town" or "village" where its name says so; otherwise, where it is a large open place of streets and houses (`settled`), a town from
## `city_rooms` rooms up and a village below; else still "gate". The words and shares are RuleSettings' (settlement).
static func settlement_icon(name: String, size: int, settled: bool, settings: RuleSettings) -> String:
	var said: String = name.to_lower()
	if settings.regex("camp_names").search(said) != null:
		return "gate"
	if settings.regex("village_names").search(said) != null:
		return "village"
	if settings.regex("town_names").search(said) != null:
		return "town"
	if not settled:
		return "gate"
	return "town" if size >= settings.city_rooms else "village"
