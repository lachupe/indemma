class_name SpaceKind
extends RefCounted
## One kind for a place (FIX.797 step 4): what a space's way in is drawn as (its `icon`), decided here and nowhere else. The rungs, first
## that speaks wins:
##   1 legend   a legend's home (its display `legendhome`): the hatch or door of LEGEND_DOOR, whatever else is said;
##   2 path     an open-air instance a hand calls a path (its `path` family, or its kind `path`) and gave no model: the path marker;
##   3 hand     the hand's `icon`;
##   4 family   the hand's `family` where it names a settlement (data/vocab/space_kinds.json: `family: "village"` draws the village; MAPEDIT.1116,
##              REQ-23: of 23 hand villages 5 had no icon and were drawn as a cottage by their room counts);
##   5 rule     the rules' icon (found.json, SpaceRules.kind_of(), which asks named_over() and settlement_icon() below: the name's settlement
##              noun is in the stored icon already);
##   6 rooms    the guess from its rooms' levels and terrain (LayoutPlacement.describe()), with the same name rule (named_over());
##   7 forest   over a rule's or the rooms' house, hut, cave, door or gate (FOREST_OVER), not a barrow's, a mine's or a path's kind
##              (FOREST_KEEPS): a way in among the wood (the layout's `forest`, LayoutPlacement.forest_entrance()) drawn as a portal is a
##              thicket; one drawn as a miniature or hidden keeps the icon below.
## The hand's other families (house, cave, tower, keep, legend, stack ...) say how its rooms are laid out, not what its way in looks like,
## and do not draw (a `house` family entered up a chimney is a shaft). A hand line whose family and icon disagree is the hand's to settle:
## its icon still wins (ADR 0216, "never drop hand crafted models, unless hand-dropped"; the user, 2026-12-05); tools/place_by_hand.py
## check_kinds() lists it. One writer: LayoutPlacement.take_kind() stores of()'s answer on the space record; facts row space.kind
## (docs/contracts/facts.json) forbids any other write of a space record's icon. tests/space_kind_smoke.gd.
## Rule code (RulesHash.SOURCES): SpaceRules asks named_over() and settlement_icon(), so a change here is a change of the rules.

## The hand families that name what the place is drawn as and their icon (`settlement_families`), and the icons a line of such a family
## agrees with (`agrees`): read here and by tools/place_by_hand.py check_kinds(), one vocabulary file.
const KINDS: String = "space_kinds"
## The icons a name's settlement noun may replace: a building's. A cave, a stair, a shaft, a tower, a gate, a path keep their own.
const NAMED_OVER: Array[String] = ["house", "hut"]
## A legend's home's way in (PortalIcon.build_hatch(); LayoutPlacement.LEGEND_DOOR): the space's internal icon, not a hand's.
const LEGEND_DOOR: String = "legend_home"
## The icons a forest's way in takes the place of where the rooms or the rules guessed them: a house's door, a cave's stone mouth, a
## door, a gate, a hut. A tower stays a tower, a town a town.
const FOREST_OVER: Array[String] = ["house", "hut", "cave", "door", "gate"]
## The kinds that keep their own shape whatever wood they are entered from: a barrow's mound, a mine's adit, a path.
const FOREST_KEEPS: Array[String] = ["barrow", "mine", "path"]

## What the space is drawn as: {"icon", "by", "rung", "kind", "under"}: `rung` the rung that spoke (legend, path, hand, family, rule, rooms,
## forest), `by` MapLayout's `icon_by` (hand, rule, rooms: the family's word is the hand's), `kind` the space's kind (the one `said`, else
## the icon below the legend's, the path's and the forest's rungs; a path's is "path"), `under` the icon the forest rung replaced ("" for
## none). `hand`: the hand's own line; `found`: the rules' stored space; `name`: the space's name; `guess`: the rooms' icon; `place`: what
## the layout knows of the place: `legend` (a legend's home), `path` (a hand's path with no model), `forest` (its way in is among the
## wood), `display` (how it is drawn, "" before the layout has placed it), `said` (the kind a hand or the rules said, "" for none). Pure.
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

## Whether a way in among the wood takes the place of the icon `kind_of` (of()'s answer below the forest's rung) gives: not a hand's,
## one of FOREST_OVER, not of a kind of FOREST_KEEPS.
static func wood_takes(kind_of: Dictionary) -> bool:
	return str(kind_of["by"]) != "hand" and str(kind_of["icon"]) in FOREST_OVER and not str(kind_of["kind"]) in FOREST_KEEPS

## The hand's, the family's, the rules' or the rooms' icon, first that speaks.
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

## The icon a space's `name` gives it outright: "village" or "town" for a settlement noun, "" for none. One list for every question
## "does the name say village or town" (data/vocab/room_words.json space_kind.VILLAGE_NAMES, TOWN_NAMES; the plain nouns only: farm,
## row and homestead name a house as often as a village, "Farm House").
static func named_icon(name: String) -> String:
	var said: String = name.to_lower()
	if WordLists.rx("space_kind.VILLAGE_NAMES").search(said) != null:
		return "village"
	if WordLists.rx("space_kind.TOWN_NAMES").search(said) != null:
		return "town"
	return ""

## `icon` as the space's `name` corrects it: a house or a hut (NAMED_OVER) whose name says village or town is that; any other as it is.
## Asked by the rules for their icon (SpaceRules.kind_of()) and by of() for the rooms' guess: one name rule.
static func named_over(name: String, icon: String) -> String:
	var named: String = named_icon(name) if icon in NAMED_OVER else ""
	return icon if named.is_empty() else named

## Whether a hand line's `family` and `icon` agree: true where either is missing or the family names no settlement.
static func agrees(family: String, icon: String) -> bool:
	var agree: Dictionary = _table("agrees")
	if family.is_empty() or icon.is_empty() or not agree.has(family):
		return true
	return icon in (agree[family] as Array)

static func _table(key: String) -> Dictionary:
	var value: Variant = Vocab.table(KINDS).get(key, {})
	return value if value is Dictionary else {}

## What a place the rules call a gate, named `name`, of `size` rooms, is drawn as (SpaceRules' gate rung): "gate" for a camp or a fort
## (RuleSettings' camp words); "town" or "village" where its name says so (named_icon()); otherwise, where it is a large open place of
## streets and houses (`settled`), a town from `city_rooms` rooms up and a village below; else still "gate".
static func settlement_icon(name: String, size: int, settled: bool, settings: RuleSettings) -> String:
	if settings.regex("camp_names").search(name.to_lower()) != null:
		return "gate"
	var named: String = named_icon(name)
	if not named.is_empty():
		return named
	if not settled:
		return "gate"
	return "town" if size >= settings.city_rooms else "village"
