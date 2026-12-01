class_name RuleSettings
extends RefCounted

# The thresholds and word lists the space rules (S-*), the layout (L-*) and the sky rule read, fitted to adra.xml: one
# instance, read from data/world/rule_settings.json (docs/current/map-knowledge.md, "The found layer"), held by the catalogue and
# reached from it by SpaceRules, MapLayout and MapBuildings, and by the SkyRule made over a catalogue. Before this they
# were constants spread over those files. The values below are the built-in defaults, the same as the shipped file:
# a missing or broken file is an error (push_error, naming the file and what is wrong) and the defaults stand in for
# the whole of it, so that a map still loads. tests/rule_settings_smoke.gd checks the file against them.
#
# Map layer: it reads one file and nothing else. Read only after load(), so any thread may read an instance; its RegExes
# are all made in load() (warm()), on the thread that loads, before anything shares it. No static variable: a caller
# holds the instance (the lint forbids one).
#
# digest() is the md5 of every value. It is a part of the space rules' cache key (RulesHash.stamp()), so
# that a changed value runs the rules again instead of reading a result the old values made.
#
# Left in code, and why: the terrain lists (MMapper's vocabulary, not fitted), Grid and the drawing's constants, and
# the sky rule's POCKET_ROOMS and WATER_ROOMS and the bridge and river numbers of the bake (bake/settle.py: BRIDGE_CLEARANCE,
# RIVER_DIP, DIP_REACH, BANK_SHARE), which tests another session has claimed read as constants.

## Where the shipped file is.
const PATH: String = "res://data/world/rule_settings.json"
## The schema the file declares.
const SCHEMA: int = 1

## Where the values came from: the file's path, or "built-in defaults" where the file was missing or broken.
var source: String = "built-in defaults"
## What is wrong with the file, "" where nothing.
var error: String = ""
var _regexes: Dictionary[String, RegEx] = {}

## S-2, L-8: how long an exit must be, |dx|+|dy|+|dz| in cells, before the displaced rule cuts it; at 10 the named places of adra.xml separate cleanly. The layout reads it too (the displaced patch of a seed)
var space_cut: int = 10
## S-5..S-8: the share of its frame a tower, keep, house or cave must cover to become the frame's kind
var space_covers: float = 0.9
## S-15: how many of a place's rooms have their words read for its kind
var space_text_sample: int = 60
## S-3: fewer ways than this between two pieces of a split place and they are left apart
var space_split_links: int = 2
## S-4: a maze drawn with at most this share of its rooms beside its parent is kept as a space
var maze_beside: float = 0.1
## S-4: the fewest ways inside a displaced part for it to be tested as a maze
var maze_inside: int = 6
## S-4: the share of inside ways that skip their grid neighbour
var maze_astray: float = 0.15
## S-4: the fewest RANDOM or SPECIAL ways
var maze_odd: int = 3
## S-4: and their share of the part's rooms
var maze_odd_share: float = 0.03
## S-4: the fewest rooms with maze words in their names
var maze_names: int = 3
## S-5: the fewest storeys a stack of enclosed rooms needs to be a tower
var tower_storeys: int = 3
## S-5: the most rooms on any one storey
var tower_per_storey: int = 2
## S-5: the cap on rooms a tower grows along the ground is the larger of this ...
var tower_grow_least: int = 12
## S-5: ... and this many times the rooms of its stack
var tower_grow_per: int = 3
## S-6: the fewest rooms of a building too large for a house that is a keep
var keep_least: int = 9
## S-6: the most rooms of a keep
var keep_most: int = 40
## S-7: past this a group of rooms is not a building (the Prancing Pony has five); MapBuildings lids every size since 2026-10-15
var house_max_rooms: int = 8
## S-7: how far a dead end up to open sky is followed for a roof
var house_roofs: int = 3
## S-7: how far a dead end down into rock is followed for a cellar
var house_cellars: int = 4
## S-8: a delving with more openings to open sky than this is not a cave of its own
var cave_openings: int = 3
## S-8: the share of CITY rooms that makes the halls of a city, left with the city
var cave_city_share: float = 0.3
## S-8: or this many ways into city rooms
var cave_city_links: int = 2
## S-10: the fewest rooms of a compact place
var compact_least: int = 8
## S-10: the fewest of them with a free way (half of least)
var compact_free: int = 4
## S-10: the terrains a compact place is made of
var compact_terrain: Array[String] = ["CITY", "INDOORS", "TUNNEL", "CAVERN", "UNDERWATER"]
## S-11: the fewest rooms of a place behind doors
var enclosed_least: int = 2
## S-11: the fewest rooms of one that is open across
var enclosed_open_least: int = 4
## S-11: the share of its ways that lead out below which an open place is an island
var enclosed_island: float = 0.5
## S-11: the same where a hidden door is among them
var enclosed_hidden: float = 0.7
## S-18: the rules whose spaces are pieces of one place when they join each other in one frame
var place_rules: Array[String] = ["tower", "keep", "house", "cave", "compact", "enclosed"]
## S-18: a part of the world's own rooms (no patch's, no maze room) no larger than this, reached only through such pieces, is the place's inside (a courtyard, battlements) and joins it
var place_pocket: int = 40
## S-18: a place of more rooms than this is left in its pieces and flagged
var place_cap: int = 320
## S-18: or one with more rooms than this on one storey (a storey is built whole)
var place_storey_cap: int = 320
## S-15: the share of streets or roofed rooms for a large open place drawn elsewhere to count as a town (a gate), not open country (a waymark)
var town_share: float = 0.15
## S-15: the rooms from which a place of streets and houses is a walled town, not a village (Bree 141, Tharbad 183, Bagshot Row 49)
var city_rooms: int = 60
## S-14: the share of rooms that must carry an area tag for the space to take the area's name
var name_tagged: float = 0.3
## S-14: the share of the tagged rooms the commonest area needs
var name_top: float = 0.6
## S-14: the share two areas together need to name a space "A and B"
var name_pair: float = 0.8
## S-14: and the share the second needs
var name_second: float = 0.2
## S-14: a space as large as this takes the name of the area it stands in
var name_own_area_rooms: int = 60
## S-13: score for an front room in the parent frame
var front_home: float = 5.0
## S-13: for a way in and a way out
var front_both_ways: float = 8.0
## S-13: for a horizontal way
var front_horizontal: float = 4.0
## S-13: for a RANDOM or SPECIAL way
var front_odd: float = -10.0
## S-13: for a door
var front_door: float = 1.0
## S-13: for a road
var front_road: float = 1.0
## S-13: for several ways between the same two rooms
var front_multi: float = -2.0
## S-13: a built place entered from open sky
var front_open_built: float = 2.0
## S-13: an entrance word (gate, door, mouth ...) in either room's name
var front_word: float = 3.0
## S-13: per way the front room has to the space
var front_ends: float = 0.5
## S-13: per cell a built place's member stands from its front room, past the first
var front_far: float = -0.2
## S-13: a place drawn in pieces and merged keeps the way in of its largest piece
var front_merged: float = 20.0
## S-15: score for a kind named by the entrance room
var kind_entrance: float = 3.0
## S-15: by the space's own name
var kind_own: float = 2.0
## S-15: by the front room
var kind_front: float = 2.0
## S-15: by the door's name
var kind_door: float = 2.0
## S-15: times the share of rooms whose names say it
var kind_name_share: float = 3.0
## S-15: times the share of sampled rooms whose words say it
var kind_text_share: float = 1.0
## S-15: the front room's words say it
var kind_said: float = 0.5
## S-15: a space the tower rule found
var kind_rule_tower: float = 3.0
## S-15: a cave, or mostly under rock
var kind_rule_cave: float = 2.0
## S-15: a house
var kind_rule_house: float = 1.5
## S-15: a keep
var kind_rule_keep: float = 2.0
## L-12: how far from the front room the fit check looks for empty cells, each way
var fit_reach: int = 12
## L-13: the smallest scale a space is drawn at as a miniature; below it, a portal. A guess to tune
var miniature_floor: float = 0.25
## L-12: how much longer one way than the other a miniature's rooms may be drawn to fill their footprint
var max_stretch: float = 2.0
## L-12: the square, in room units, a space stands in inside its front room when the cell across is taken
var inside_spot: float = 7.0
## L-12: the most rooms of a building drawn as a miniature inside its front room
var inside_rooms: int = 6
## L-12: and the smallest scale it may be drawn at there
var inside_floor: float = 0.2
## L-13: the most cells a tower's storeys may span and still be drawn as the model of a tower
var tower_cells: int = 2
## L-13: the most cells a model standing for a space takes across and out from its front room's side
var model_cells: int = 2
## L-14: the marker a space entered by a way up or down stands as at its front room's stairwell, in room units
var stairwell_spot: float = 5.0
## L-14: the scales a space entered by a way up or down is tried at, largest first
var vertical_scales: Array[float] = [1.0, 0.9, 0.8, 0.75, 2.0 / 3.0, 0.6, 0.5, 0.4, 1.0 / 3.0, 0.3, 0.25]
## L-6: the share of a rules' space's rooms a hand's space must hold, and of its own, for the rules' space to give way
var give_way: float = 0.8
## L-4: the most rooms of a group drawn away from its exits that a rule moves back
var detached_rooms: int = 6
## L-4: how far apart, in cells, the ends of a way up or down on one level may stand and be left to the raised rooms
var raised_reach: int = 3
## L-10: how many levels up or down a storey that cannot be stacked is looked for a free place
var storey_levels: int = 8
## S-5: words of a room that hint at a tower
var tower_hint: String = "\\b(?:tower|towers|lighthouse|spire|turret|watchtower|belfry|minaret|steeple)\\b"
## S-5: tree words, for a climb that is not a building
var tree_words: String = "\\b(?:trees?|branch(?:es)?|treetops?|canopy|boughs?|trunk|talan|flets?|mallorn|oak|beech|pine)\\b"
## S-5: cliff words
var cliff_words: String = "\\b(?:cliffs?|scarp|escarpment|crag|precipice|ledge|rock face|bluff|ravine|gorge)\\b"
## S-4: maze words in a room's name
var maze_name: String = "\\b(?:lost|maze|labyrinth|shifting|confusing|bewildering)\\b"
## S-13: entrance words
var front_words: String = "\\b(?:gates?|entrance|door|doorway|outside|before|base of|foot of|mouth|threshold|porch|front)\\b"
## S-14: "Gates of Tharbad": the proper name after the gate word (one pattern, not alternatives)
var proper_of: String = "\\b(?:gates?|walls?|entrance|doors?|doorway|outskirts|edge|streets?|centre|center|square) (?:of|to|into) (?:the )?([A-Z][\\w'-]+(?: [A-Z][\\w'-]+)*)"
## S-*: words of a road
var roadish: String = "\\b(?:road|trail|path|track|lane|way|street|bridge|ford|crossing|passage)\\b"
## S-15: names that keep a place's gate
var camp_names: String = "\\b(?:camps?|encampment|outpost|fort|fortress|stockade|palisade|bivouac|garrison|keep|hold|halls?)\\b"
## S-15: names that say town
var town_names: String = "\\b(?:city|town|market)\\b"
## S-15: names that say village
var village_names: String = "\\b(?:village|hamlet|row|homestead|farms?)\\b"
## L-4: names of a room that stands over or under the way it is reached by (one pattern with a group)
var stacked_words: String = "\\b(tree|trees|treetop|treehouse|branch|branches|bough|boughs|flet|talan|platform|canopy|trunk|limb|limbs|nest|web|webs|mallorn|crown|loft|attic|roof|rooftop|tower|turret|wall|walls|battlement|battlements|rampart|parapet|cellar|basement|crypt|well|pit|hole|burrow|underwater|beneath|under|bottom|lake|pool)\\b"
## L-2: a bank or side named by the compass (one pattern)
var bank_words: String = "\\b(north|south|east|west)(?:ern)?\\s+(?:bank|side|shore)\\b"
## L-2: a sentence about a way between a river and its bridge (one pattern)
var way_words: String = "\\b(?:stairs?|stairway|staircase|steps|path|trail|track|slope|ramp|ladder|climb\\w*|scramble|cut into)\\b"
## S-*, E-*: the sky rule's words that say a room is roofed
var roofed_words: String = "\\b(?:tunnels?|caverns?|caves?|underground|ceilings?|carved (?:out of|from|into)(?! (?:the |a |an |its )?(?:[a-z]+ )?(?:road|roads|wood|woodwork|wooden|bark|trees?|doors?|oak|city wall|figures?|statues?|lintel|beams?|posts?))|hewn(?![^.]{0,30}\\b(?:oak|wood|wooden|timber|logs?|pine|beech|ash|planks?)\\b)|(?<!michel |little )delvings?|rock walls?|walls? of (?:solid |living |bare )?(?:rock|stone)|stalactites?|vaulted)\\b"
## S-*, E-*: the sky rule's words that put a room under rock
## FIX.131: `caves?` stops short of the cave bear -- the animal named in a room's words ("a great
## cave-bear fur", the Palatial Bedchamber of Bree's Westhill block), which is not a cave and read a
## bedroom under rock. Measured over adra.xml (docs/tasks/backlog/fixes/FIX.131.md, "3"): of the 22
## rooms that name the animal in their words, exactly one room's sky moves -- 119464,
## underground -> roofed.
var under_rock_words: String = "\\b(?:tunnels?|caverns?|caves?(?![- ]?bears?\\b)|underground|carved (?:out of|from|into)(?! (?:the |a |an |its )?(?:[a-z]+ )?(?:road|roads|wood|woodwork|wooden|bark|trees?|doors?|oak|city wall|figures?|statues?|lintel|beams?|posts?))|hewn(?![^.]{0,30}\\b(?:oak|wood|wooden|timber|logs?|pine|beech|ash|planks?)\\b)|(?<!michel |little )delvings?|rock walls?|walls? of (?:solid |living |bare )?(?:rock|stone)|stalactites?)\\b"
## S-*, E-*: the sky rule's words for a room the sun does not reach
var sunless_words: String = "\\b(?:underground|subterranean|beneath the (?:earth|mountains?|ground)|under the (?:earth|mountains?|ground))\\b"
## S-7: names of a way rather than a room (a street, a bridge, a deck)
var open_way_names: String = "\\b(?:street|road|way|lane|alley|avenue|square|bridge|ship|deck|foredeck|aftdeck|arcade|colonnade|portico|cloister|walkway|causeway)\\b"
## S-7: names that are a building's however they go on
var building_names: String = "\\b(?:inn|tavern|stables?|house|hall|shop|station|room|chamber|hut|cabin|tower|temple|guild|office|store)\\b"
## S-15 (FIX.64b): names that make a space drawn as its door (a temple's, a barrow's, the door it is entered by) a
## building when its rooms are roofed: a house, or a tower with three storeys or more
var building_look_names: String = "\\b(?:house|home|manor|lodge|dwelling|halls?|hallway|temple|chapel|condo|condominium|inn|tavern)\\b"
## S-7: words of a room that say it is an open way under a roof
var open_way_words: String = "\\b(?:arcade|colonnade|portico|cloister|covered (?:way|walk|walkway|street|road|bridge|passage|market)|on (?:the|this) (?:deck|bridge)|the deck of)\\b"
## FIX.65: words that name a built opening on a side (a gate, a door, an archway): with a side named near them, that side's
## way is a wall with the opening in it, not open floor, where one of the two rooms is a town's or a building's
## (MapPresentation.named_opening()). Not in KEYS: a drawing rule, not one of the space rules the digest keys.
var opening_words: String = "\\b(?:gates?|gateways?|doorways?|archways?|wicket)\\b"
## FIX.65: words just before an opening's that put it somewhere else, not on this room's side ("in front of the gates",
## "beyond the gate"): such an opening names no side.
var opening_away: String = "\\b(?:in front of|before|outside|beyond|past|from|near|leaves?|leaving|towards?|to|approach(?:es|ing)?|of) (?:the |a |an |its |this |that )?(?:[a-z'-]+ ){0,2}$"
## FIX.65: words in an opening's clause that say it is only seen from here, further off ("the bree gate can be spotted",
## "the town's gates lie to the west"): such an opening names no side of this room.
var opening_far: String = "\\b(?:can (?:be )?(?:seen|spotted|see)|you (?:can )?see|see|seen|ahead|in the distance|distant|far|some way|nearby|lies?|looms?)\\b"
## FIX.65: words that name an opening through what bounds a side (a gap in the hedge, a passage through the wall): the
## side is that wall, palisade or hedge with the opening in it, in a town or in the open country. Its one group is what
## the opening is through (MapPresentation.named_opening()). "its" is left out: "a gap in its western wall" is a wall of
## something else standing in the room.
var gap_words: String = "\\b(?:gaps?|openings?|passages?|breach|breaks?|ways?|gates?|gateways?|archways?|doors?|doorways?) (?:in|through) (?!its\\b)(?:the |a |an |this |that )?(?:[a-z'-]+ ){0,2}(walls?|palisades?|hedges?|hedgerows?|fences?|stockades?|ramparts?)\\b"
## FEAT.158: the words of the one-ways' kinds (OneWayKind, the one-ways study of 2026-10-29's tools/oneways_census.py), read in
## the sentences of a room's text that name the way and in the room beyond's. Not in KEYS: a reading for the drawing, not
## one of the space rules the digest keys.
var oneway_water: String = "\\b(?:current|currents|rapids?|torrent\\w*|swept|sweeps?|carr(?:y|ies|ied)\\b.{0,20}\\b(?:water|stream|river)|waterfall|cascad\\w*|whirlpool|undertow|flume|races?|rushing|swift(?:ly)?|downstream|weir|spillway)\\b"
var oneway_chute: String = "\\b(?:trap ?doors?|trap-doors?|chutes?|hatch(?:es|way)?|shafts?|pits?|holes?|wells?|funnel|gullet|flue|drain|sluice|crevices?|cracks?|fissures?)\\b"
var oneway_slide: String = "\\b(?:slid(?:e|es|ing)?|slipper\\w*|slick|slips?|slipping|slither\\w*|scree|loose (?:stones?|gravel|rocks?|earth|shale)|shale|toboggan|tumbl\\w*|chute|slopes?|sloping|steep(?:ly)?|incline)\\b"
var oneway_drop: String = "\\b(?:drops?|dropping|ledges?|jump\\w*|leap\\w*|fall(?:s|ing|en)?|fell (?:down|into|off|from)|plummet\\w*|plunge\\w*|cliffs?|precipice\\w*|sheer|brink|edge of (?:the|a) (?:cliff|drop|precipice|chasm|gorge|ledge)|lower yourself|far below|overhang\\w*|bluffs?|escarpment|climb(?:ing)? down|not climb back|none too easy to climb)\\b"
var oneway_magic: String = "\\b(?:portals?|magic\\w*|shimmer\\w*|vanish\\w*|teleport\\w*|enchant\\w*|spells?|glow\\w*|mirrors?|swirl\\w*|rift|vortex|illusion\\w*|dream\\w*|wraith\\w*|ghostly|sorcer\\w*|curse\\w*|stone circle|haze|mists?)\\b"
var oneway_guard: String = "\\b(?:guards?|guarded|sentr\\w+|gatekeeper|warden|turnstile|one[- ]way|no way back|cannot return|can't return|no return|only from|from the other side|locked behind)\\b"
## FEAT.158, the user's growth kind (2026-10-29: "dense bushes that close behind you")
var oneway_growth: String = "\\b(?:thickets?|(?:dense|thick) (?:undergrowth|bushes|brush|growth|thorns?|thicket|vegetation|shrubs?|foliage)|brambles?|briars?|thorn ?bush\\w*|thorns?|undergrowth|entangled|tangled|tangle|overgrown|impenetrable|close[sd]? (?:in )?behind)\\b"
## FEAT.158: arrival words in the room beyond ("you land", "after your fall")
var oneway_arrival: String = "\\b(?:you (?:land|fall|slide|slid|tumble|are (?:swept|carried|thrown))|landed|after your fall|you find yourself|bruised|splash)\\b"
## S-15: the kinds of place a portal can be, each with the words that say it, in the order ties are broken. A stair or a shaft
## is the kind only of a space entered by a way up or down.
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


## Where each value stands in the file (a path of keys joined by dots) and which member holds it.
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
	"words.town": "town_names",
	"words.village": "village_names",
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
## The ones that are a pattern: an array of alternatives (made `\b(?:a|b|...)\b`), or one whole pattern as a string.
const PATTERNS: Array[String] = ["tower_hint", "tree_words", "cliff_words", "maze_name", "front_words", "proper_of", "roadish", "camp_names", "town_names", "village_names", "stacked_words", "bank_words", "way_words", "roofed_words", "under_rock_words", "sunless_words", "open_way_names", "building_names", "open_way_words", "opening_words", "opening_away", "opening_far", "gap_words", "building_look_names", "oneway_water", "oneway_chute", "oneway_slide", "oneway_drop", "oneway_magic", "oneway_guard", "oneway_growth", "oneway_arrival"]

## The file's settings, or the built-in defaults where it is missing or broken (an error then, loud and naming which).
## `path` is the shipped file but in a test. The RegExes are made here.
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

## Reads the values of a parsed file into the members. Returns what is wrong, or "" where nothing is: a missing key is
## wrong, and so is a value of the wrong kind. The members are in no state to use after a problem.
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

## A pattern from the file: an array of alternatives is `\b(?:a|b|...)\b`, a string is the whole pattern. "" for neither.
static func pattern_of(value: Variant) -> String:
	if value is String:
		return value
	if value is Array and not (value as Array).is_empty():
		var alternatives := PackedStringArray()
		for alternative: Variant in value:
			alternatives.append(str(alternative))
		return "\\b(?:%s)\\b" % "|".join(alternatives)
	return ""

## Makes every RegEx an instance hands out, so that it is only read after. load_file() does it.
func warm() -> void:
	for member: String in PATTERNS:
		regex(member)

## The compiled pattern of a member of PATTERNS (made once).
func regex(member: String) -> RegEx:
	var made: RegEx = _regexes.get(member, null)
	if made == null:
		made = RegEx.create_from_string(str(get(member)))
		_regexes[member] = made
	return made

## Every value, by its path in the file, as the file would hold it (the digest's input).
func values() -> Dictionary:
	var all: Dictionary = {}
	for path: String in KEYS:
		all[path] = get(KEYS[path])
	all["words.kinds"] = kinds
	return all

## The md5 of every value: what the space rules' cache key holds of these settings.
func digest() -> String:
	var all: Dictionary = values()
	var keys: Array = all.keys()
	keys.sort()
	var parts := PackedStringArray()
	for path: Variant in keys:
		parts.append("%s=%s" % [path, var_to_str(all[path])])
	return "|".join(parts).md5_text()
