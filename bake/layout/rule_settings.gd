class_name RuleSettings
extends RefCounted


const PATH: String = "res://data/world/rule_settings.json"
const SCHEMA: int = 1

var source: String = "built-in defaults"
var error: String = ""
var _regexes: Dictionary[String, RegEx] = {}

var space_cut: int = 10
var space_covers: float = 0.9
var space_text_sample: int = 60
var space_split_links: int = 2
var maze_beside: float = 0.1
var maze_inside: int = 6
var maze_astray: float = 0.15
var maze_odd: int = 3
var maze_odd_share: float = 0.03
var maze_names: int = 3
var tower_storeys: int = 3
var tower_per_storey: int = 2
var tower_grow_least: int = 12
var tower_grow_per: int = 3
var keep_least: int = 9
var keep_most: int = 40
var house_max_rooms: int = 8
var house_roofs: int = 3
var house_cellars: int = 4
var cave_openings: int = 3
var cave_city_share: float = 0.3
var cave_city_links: int = 2
var compact_least: int = 8
var compact_free: int = 4
var compact_terrain: Array[String] = ["CITY", "INDOORS", "TUNNEL", "CAVERN", "UNDERWATER"]
var enclosed_least: int = 2
var enclosed_open_least: int = 4
var enclosed_island: float = 0.5
var enclosed_hidden: float = 0.7
var place_rules: Array[String] = ["tower", "keep", "house", "cave", "compact", "enclosed"]
var place_pocket: int = 40
var place_cap: int = 320
var place_storey_cap: int = 320
var town_share: float = 0.15
var city_rooms: int = 60
var name_tagged: float = 0.3
var name_top: float = 0.6
var name_pair: float = 0.8
var name_second: float = 0.2
var name_own_area_rooms: int = 60
var front_home: float = 5.0
var front_both_ways: float = 8.0
var front_horizontal: float = 4.0
var front_odd: float = -10.0
var front_door: float = 1.0
var front_road: float = 1.0
var front_multi: float = -2.0
var front_open_built: float = 2.0
var front_word: float = 3.0
var front_ends: float = 0.5
var front_far: float = -0.2
var front_merged: float = 20.0
var kind_entrance: float = 3.0
var kind_own: float = 2.0
var kind_front: float = 2.0
var kind_door: float = 2.0
var kind_name_share: float = 3.0
var kind_text_share: float = 1.0
var kind_said: float = 0.5
var kind_rule_tower: float = 3.0
var kind_rule_cave: float = 2.0
var kind_rule_house: float = 1.5
var kind_rule_keep: float = 2.0
var fit_reach: int = 12
var miniature_floor: float = 0.25
var max_stretch: float = 2.0
var inside_spot: float = 7.0
var inside_rooms: int = 6
var inside_floor: float = 0.2
var tower_cells: int = 2
var model_cells: int = 2
var stairwell_spot: float = 5.0
var vertical_scales: Array[float] = [1.0, 0.9, 0.8, 0.75, 2.0 / 3.0, 0.6, 0.5, 0.4, 1.0 / 3.0, 0.3, 0.25]
var give_way: float = 0.8
var detached_rooms: int = 6
var raised_reach: int = 3
var storey_levels: int = 8
var tower_hint: String = "\\b(?:tower|towers|lighthouse|spire|turret|watchtower|belfry|minaret|steeple)\\b"
var tree_words: String = "\\b(?:trees?|branch(?:es)?|treetops?|canopy|boughs?|trunk|talan|flets?|mallorn|oak|beech|pine)\\b"
var cliff_words: String = "\\b(?:cliffs?|scarp|escarpment|crag|precipice|ledge|rock face|bluff|ravine|gorge)\\b"
var maze_name: String = "\\b(?:lost|maze|labyrinth|shifting|confusing|bewildering)\\b"
var front_words: String = "\\b(?:gates?|entrance|door|doorway|outside|before|base of|foot of|mouth|threshold|porch|front)\\b"
var proper_of: String = "\\b(?:gates?|walls?|entrance|doors?|doorway|outskirts|edge|streets?|centre|center|square) (?:of|to|into) (?:the )?([A-Z][\\w'-]+(?: [A-Z][\\w'-]+)*)"
var roadish: String = "\\b(?:road|trail|path|track|lane|way|street|bridge|ford|crossing|passage)\\b"
var camp_names: String = "\\b(?:camps?|encampment|outpost|fort|fortress|stockade|palisade|bivouac|garrison|keep|hold|halls?)\\b"
var stacked_words: String = "\\b(tree|trees|treetop|treehouse|branch|branches|bough|boughs|flet|talan|platform|canopy|trunk|limb|limbs|nest|web|webs|mallorn|crown|loft|attic|roof|rooftop|tower|turret|wall|walls|battlement|battlements|rampart|parapet|cellar|basement|crypt|well|pit|hole|burrow|underwater|beneath|under|bottom|lake|pool)\\b"
var bank_words: String = "\\b(north|south|east|west)(?:ern)?\\s+(?:bank|side|shore)\\b"
var way_words: String = "\\b(?:stairs?|stairway|staircase|steps|path|trail|track|slope|ramp|ladder|climb\\w*|scramble|cut into)\\b"
var roofed_words: String = "\\b(?:tunnels?|caverns?|caves?|underground|ceilings?|carved (?:out of|from|into)(?! (?:the |a |an |its )?(?:[a-z]+ )?(?:road|roads|wood|woodwork|wooden|bark|trees?|doors?|oak|city wall|figures?|statues?|lintel|beams?|posts?))|hewn(?![^.]{0,30}\\b(?:oak|wood|wooden|timber|logs?|pine|beech|ash|planks?)\\b)|(?<!michel |little )delvings?|rock walls?|walls? of (?:solid |living |bare )?(?:rock|stone)|stalactites?|vaulted)\\b"
var under_rock_words: String = "\\b(?:tunnels?|caverns?|caves?(?![- ]?bears?\\b)|underground|carved (?:out of|from|into)(?! (?:the |a |an |its )?(?:[a-z]+ )?(?:road|roads|wood|woodwork|wooden|bark|trees?|doors?|oak|city wall|figures?|statues?|lintel|beams?|posts?))|hewn(?![^.]{0,30}\\b(?:oak|wood|wooden|timber|logs?|pine|beech|ash|planks?)\\b)|(?<!michel |little )delvings?|rock walls?|walls? of (?:solid |living |bare )?(?:rock|stone)|stalactites?)\\b"
var sunless_words: String = "\\b(?:underground|subterranean|beneath the (?:earth|mountains?|ground)|under the (?:earth|mountains?|ground))\\b"
var open_way_names: String = "\\b(?:street|road|way|lane|alley|avenue|square|bridge|ship|deck|foredeck|aftdeck|arcade|colonnade|portico|cloister|walkway|causeway)\\b"
var building_names: String = "\\b(?:inn|tavern|stables?|house|hall|shop|station|room|chamber|hut|cabin|tower|temple|guild|office|store)\\b"
var building_look_names: String = "\\b(?:house|home|manor|lodge|dwelling|halls?|hallway|temple|chapel|condo|condominium|inn|tavern)\\b"
var open_way_words: String = "\\b(?:arcade|colonnade|portico|cloister|covered (?:way|walk|walkway|street|road|bridge|passage|market)|on (?:the|this) (?:deck|bridge)|the deck of)\\b"
var opening_words: String = "\\b(?:gates?|gateways?|doorways?|archways?|wicket)\\b"
var opening_away: String = "\\b(?:in front of|before|outside|beyond|past|from|near|leaves?|leaving|towards?|to|approach(?:es|ing)?|of) (?:the |a |an |its |this |that )?(?:[a-z'-]+ ){0,2}$"
var opening_far: String = "\\b(?:can (?:be )?(?:seen|spotted|see)|you (?:can )?see|see|seen|ahead|in the distance|distant|far|some way|nearby|lies?|looms?)\\b"
var gap_words: String = "\\b(?:gaps?|openings?|passages?|breach|breaks?|ways?|gates?|gateways?|archways?|doors?|doorways?) (?:in|through) (?!its\\b)(?:the |a |an |this |that )?(?:[a-z'-]+ ){0,2}(walls?|palisades?|hedges?|hedgerows?|fences?|stockades?|ramparts?)\\b"
var oneway_water: String = "\\b(?:current|currents|rapids?|torrent\\w*|swept|sweeps?|carr(?:y|ies|ied)\\b.{0,20}\\b(?:water|stream|river)|waterfall|cascad\\w*|whirlpool|undertow|flume|races?|rushing|swift(?:ly)?|downstream|weir|spillway)\\b"
var oneway_chute: String = "\\b(?:trap ?doors?|trap-doors?|chutes?|hatch(?:es|way)?|shafts?|pits?|holes?|wells?|funnel|gullet|flue|drain|sluice|crevices?|cracks?|fissures?)\\b"
var oneway_slide: String = "\\b(?:slid(?:e|es|ing)?|slipper\\w*|slick|slips?|slipping|slither\\w*|scree|loose (?:stones?|gravel|rocks?|earth|shale)|shale|toboggan|tumbl\\w*|chute|slopes?|sloping|steep(?:ly)?|incline)\\b"
var oneway_drop: String = "\\b(?:drops?|dropping|ledges?|jump\\w*|leap\\w*|fall(?:s|ing|en)?|fell (?:down|into|off|from)|plummet\\w*|plunge\\w*|cliffs?|precipice\\w*|sheer|brink|edge of (?:the|a) (?:cliff|drop|precipice|chasm|gorge|ledge)|lower yourself|far below|overhang\\w*|bluffs?|escarpment|climb(?:ing)? down|not climb back|none too easy to climb)\\b"
var oneway_magic: String = "\\b(?:portals?|magic\\w*|shimmer\\w*|vanish\\w*|teleport\\w*|enchant\\w*|spells?|glow\\w*|mirrors?|swirl\\w*|rift|vortex|illusion\\w*|dream\\w*|wraith\\w*|ghostly|sorcer\\w*|curse\\w*|stone circle|haze|mists?)\\b"
var oneway_guard: String = "\\b(?:guards?|guarded|sentr\\w+|gatekeeper|warden|turnstile|one[- ]way|no way back|cannot return|can't return|no return|only from|from the other side|locked behind)\\b"
var oneway_growth: String = "\\b(?:thickets?|(?:dense|thick) (?:undergrowth|bushes|brush|growth|thorns?|thicket|vegetation|shrubs?|foliage)|brambles?|briars?|thorn ?bush\\w*|thorns?|undergrowth|entangled|tangled|tangle|overgrown|impenetrable|close[sd]? (?:in )?behind)\\b"
var oneway_arrival: String = "\\b(?:you (?:land|fall|slide|slid|tumble|are (?:swept|carried|thrown))|landed|after your fall|you find yourself|bruised|splash)\\b"
var kinds: Array[Array] = [
	["dark tower", "\\b(?:dark|black|evil|shadowy|sinister) (?:tower|spire|keep|fortress)\\b"],
	["tower", "\\b(?:tower|lighthouse|spire|turret|watchtower|belfry|minaret|steeple)\\b"],
	["gate", "\\b(?:gates?|gateway|gatehouse|portcullis|palisade|town walls?|city walls?|drawbridge)\\b"],
	["keep", "\\b(?:keep|castle|fortress|fort|citadel|stronghold|bastion|battlements?|ramparts?|palace)\\b"],
	["temple", "\\b(?:temple|shrine|chapel|sanctuary|altar)\\b"],
	["barrow", "\\b(?:barrows?|tombs?|crypts?|cairns?|mausoleum|sepulchre|catacombs?|grave|burial)\\b"],
	["mine", "\\b(?:mines?|mine shaft|mining|miners?|ore|lode|quarry|excavation)\\b"],
	["cave", "\\b(?:caves?|caverns?|grotto|tunnels?|burrow|den|lair|warrens?|underground)\\b"],
	["inn", "\\b(?:inn|tavern|pub|alehouse|taproom|common room)\\b"],
	["hut", "\\b(?:hut|huts|cottage|hovel|shack|cabin|shed|lean-to|shanty|hermitage)\\b"],
	["house", "\\b(?:hobbit[ -]holes?|house|home|farmhouse|smial|hall|manor|lodge|dwelling|shop|store|barn|stable|mill|workshop|bakery|smithy|forge)\\b"],
	["stair", "\\b(?:stairs?|stairway|staircase|stairwell|steps|flight)\\b"],
	["shaft", "\\b(?:shaft|chimney|pit|well(?!-)|hole|chute|ladder|rope|trapdoor)\\b"],
]


const KEYS: Dictionary[String, String] = {
	"space.cut": "space_cut",
	"space.covers": "space_covers",
	"space.text_sample": "space_text_sample",
	"space.split_links": "space_split_links",
	"space.maze.beside": "maze_beside",
	"space.maze.inside": "maze_inside",
	"space.maze.astray": "maze_astray",
	"space.maze.odd": "maze_odd",
	"space.maze.odd_share": "maze_odd_share",
	"space.maze.names": "maze_names",
	"space.tower.storeys": "tower_storeys",
	"space.tower.per_storey": "tower_per_storey",
	"space.tower.grow_least": "tower_grow_least",
	"space.tower.grow_per": "tower_grow_per",
	"space.keep.least": "keep_least",
	"space.keep.most": "keep_most",
	"space.house.max_rooms": "house_max_rooms",
	"space.house.roofs": "house_roofs",
	"space.house.cellars": "house_cellars",
	"space.cave.openings": "cave_openings",
	"space.cave.city_share": "cave_city_share",
	"space.cave.city_links": "cave_city_links",
	"space.compact.least": "compact_least",
	"space.compact.free": "compact_free",
	"space.compact.terrain": "compact_terrain",
	"space.enclosed.least": "enclosed_least",
	"space.enclosed.open_least": "enclosed_open_least",
	"space.enclosed.island": "enclosed_island",
	"space.enclosed.hidden": "enclosed_hidden",
	"space.place.rules": "place_rules",
	"space.place.pocket": "place_pocket",
	"space.place.cap": "place_cap",
	"space.place.storey_cap": "place_storey_cap",
	"space.settlement.town_share": "town_share",
	"space.settlement.city_rooms": "city_rooms",
	"space.name.tagged": "name_tagged",
	"space.name.top": "name_top",
	"space.name.pair": "name_pair",
	"space.name.second": "name_second",
	"space.name.own_area_rooms": "name_own_area_rooms",
	"space.front.home": "front_home",
	"space.front.both_ways": "front_both_ways",
	"space.front.horizontal": "front_horizontal",
	"space.front.odd": "front_odd",
	"space.front.door": "front_door",
	"space.front.road": "front_road",
	"space.front.multi": "front_multi",
	"space.front.open_built": "front_open_built",
	"space.front.word": "front_word",
	"space.front.ends": "front_ends",
	"space.front.far": "front_far",
	"space.front.merged": "front_merged",
	"space.kind.entrance": "kind_entrance",
	"space.kind.own": "kind_own",
	"space.kind.front": "kind_front",
	"space.kind.door": "kind_door",
	"space.kind.name_share": "kind_name_share",
	"space.kind.text_share": "kind_text_share",
	"space.kind.said": "kind_said",
	"space.kind.rule.tower": "kind_rule_tower",
	"space.kind.rule.cave": "kind_rule_cave",
	"space.kind.rule.house": "kind_rule_house",
	"space.kind.rule.keep": "kind_rule_keep",
	"layout.fit_reach": "fit_reach",
	"layout.miniature_floor": "miniature_floor",
	"layout.max_stretch": "max_stretch",
	"layout.inside_spot": "inside_spot",
	"layout.inside_rooms": "inside_rooms",
	"layout.inside_floor": "inside_floor",
	"layout.tower_cells": "tower_cells",
	"layout.model_cells": "model_cells",
	"layout.stairwell_spot": "stairwell_spot",
	"layout.vertical_scales": "vertical_scales",
	"layout.give_way": "give_way",
	"layout.detached_rooms": "detached_rooms",
	"layout.raised_reach": "raised_reach",
	"layout.storey_levels": "storey_levels",
	"words.tower_hint": "tower_hint",
	"words.tree": "tree_words",
	"words.cliff": "cliff_words",
	"words.maze_name": "maze_name",
	"words.front": "front_words",
	"words.proper_of": "proper_of",
	"words.roadish": "roadish",
	"words.camp": "camp_names",
	"words.stacked": "stacked_words",
	"words.bank": "bank_words",
	"words.way": "way_words",
	"words.roofed": "roofed_words",
	"words.under_rock": "under_rock_words",
	"words.sunless": "sunless_words",
	"words.open_way": "open_way_names",
	"words.building": "building_names",
	"words.open_way_words": "open_way_words",
	"words.building_look": "building_look_names"
}
const PATTERNS: Array[String] = ["tower_hint", "tree_words", "cliff_words", "maze_name", "front_words", "proper_of", "roadish", "camp_names", "stacked_words", "bank_words", "way_words", "roofed_words", "under_rock_words", "sunless_words", "open_way_names", "building_names", "open_way_words", "opening_words", "opening_away", "opening_far", "gap_words", "building_look_names", "oneway_water", "oneway_chute", "oneway_slide", "oneway_drop", "oneway_magic", "oneway_guard", "oneway_growth", "oneway_arrival"]

static func of_map(map: MapCatalogue) -> RuleSettings:
	if map == null:
		return RuleSettings.new()
	if map.rule_settings == null:
		map.rule_settings = load_file()
	return map.rule_settings as RuleSettings

static func of(layout: MapLayout) -> RuleSettings:
	if layout.settings == null:
		var map: MapCatalogue = layout.catalogue()
		layout.settings = of_map(map) if map != null else load_file()
	return layout.settings as RuleSettings

static func stacks(layout: MapLayout, target: String) -> bool:
	if layout.built_or_dug(target) or layout.terrain_of(target) in Vocab.terrain("water_and_under"):
		return true
	return of(layout).regex("stacked_words").search(str(layout.rooms[target].get("name", "")).to_lower()) != null

static func load_file(path: String = PATH) -> RuleSettings:
	var settings := RuleSettings.new()
	var problem: String = ""
	if not FileAccess.file_exists(path):
		problem = "the file is missing"
	else:
		var parsed: Variant = JsonFile.read(path)
		if not parsed is Dictionary:
			problem = "it is not a JSON object"
		else:
			problem = settings.apply(parsed)
	if not problem.is_empty():
		push_error("RuleSettings: %s: %s; the space rules and the layout use the built-in defaults (the same values as the shipped file, if it is unchanged)" % [path, problem])
		settings = RuleSettings.new()
		settings.error = problem
	else:
		settings.source = path
	settings.warm()
	return settings

func apply(data: Dictionary) -> String:
	if int(data.get("schema", 0)) != SCHEMA:
		return "its schema is %s, not %d" % [str(data.get("schema", "missing")), SCHEMA]
	for path: String in KEYS:
		var node: Variant = data
		for part: String in path.split("."):
			if not node is Dictionary or not (node as Dictionary).has(part):
				return "%s is missing" % path
			node = (node as Dictionary)[part]
		var member: String = KEYS[path]
		var current: Variant = get(member)
		match typeof(current):
			TYPE_INT:
				if not (node is float or node is int) or float(node) != floorf(float(node)):
					return "%s is not a whole number" % path
				set(member, int(node))
			TYPE_FLOAT:
				if not (node is float or node is int):
					return "%s is not a number" % path
				set(member, float(node))
			TYPE_STRING:
				var pattern: String = pattern_of(node)
				if pattern.is_empty():
					return "%s is not a pattern (a string, or an array of alternatives)" % path
				set(member, pattern)
			TYPE_ARRAY:
				if not node is Array:
					return "%s is not an array" % path
				(current as Array).assign(node)
	var made: Array[Array] = []
	if not data["words"].has("kinds") or not data["words"]["kinds"] is Array:
		return "words.kinds is missing"
	for kind: Variant in data["words"]["kinds"]:
		if not kind is Array or (kind as Array).size() != 2 or pattern_of(kind[1]).is_empty():
			return "words.kinds holds an entry that is not [name, pattern]"
		made.append([str(kind[0]), pattern_of(kind[1])])
	kinds.assign(made)
	return ""

static func pattern_of(value: Variant) -> String:
	if value is String:
		return value
	if value is Array and not (value as Array).is_empty():
		var alternatives := PackedStringArray()
		for alternative: Variant in value:
			alternatives.append(str(alternative))
		return "\\b(?:%s)\\b" % "|".join(alternatives)
	return ""

func warm() -> void:
	for member: String in PATTERNS:
		regex(member)

func regex(member: String) -> RegEx:
	var made: RegEx = _regexes.get(member, null)
	if made == null:
		made = RegEx.create_from_string(str(get(member)))
		_regexes[member] = made
	return made

func values() -> Dictionary:
	var all: Dictionary = {}
	for path: String in KEYS:
		all[path] = get(KEYS[path])
	all["words.kinds"] = kinds
	return all

func digest() -> String:
	var all: Dictionary = values()
	var keys: Array = all.keys()
	keys.sort()
	var parts := PackedStringArray()
	for path: Variant in keys:
		parts.append("%s=%s" % [path, var_to_str(all[path])])
	return "|".join(parts).md5_text()
