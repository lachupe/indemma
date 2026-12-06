class_name MasonryRule
extends RefCounted

# A room's masonry: the one owner (FIX.803, ADR 0218; registry row `room.masonry`). MapOverlay.resolve() asks of() once and
# writes what it answers; no other code writes a resolved room's `masonry`, `hewn` or cut kit (docs/contracts/facts.json forbids
# it). Before FIX.803 resolve() set the masonry four times in a row (the readings, the uncut words, the complex's verdict, the cut
# rock) and a test recomputed it a fifth time.
#
# In order, each over the one before:
#   1. what the layers merged give (terrain, region, the room's own entry: a hand's or a place reading's `masonry`);
#   2. where the room's entry states no masonry, what its readings say its walls are or who built it (MaterialRule.masonry_of()); in a
#      tunnel or a cavern rock its readings call worked is cut by hand where they say hewn rock or only who dug it (cut_in_rock(), FIX.816),
#      where its place states its walls only in a passage or a mine, a hall keeping its people's kit (in_rock(), ADR 0229);
#   3. walls its own words say nobody cut (MaterialRule.uncut_masonry(), FIX.476): over every masonry laid over the room;
#   4. in a complex (ComplexRule.verdict()): the complex's masonry, or its cut rock where the words say unfinished work, the
#      room's entry states `hewn` or step 2 cut a passage or a mine, or the
#      natural rock where the words or the type prove a cave. A cave in a complex whose people cut their stone (the dwarves of the
#      Blue Mountains) is their cut rock: the user, 2026-12-02: "If the rooms are read and peoven to be caves - dress them as caves,
#      though in BM likely hewn, very straight lines, rough but flat floor and rough ceiling. Manual overrides may correct that" --
#      a hand's `masonry: natural` keeps it the mountain's own rock;
#   5. rock cut by hand (`hewn`) is drawn in a kit made for cut rock where its builders have one (WallKitRule.MASONRY_KITS: the
#      orcs' hacked pieces, family worked), else as the place's natural rock cut (family natural): `hewn` true either way (the cut
#      ceiling, straight walls, nothing growing on the floor).
#
# The answer: {"masonry": the CaveKit family the drawers read ("natural" or "worked") or "" for none, "hewn": bool,
# "cut_kit": the kit for cut rock or "", "stated": the masonry before step 5 ("hewn" where it was)}.
#
# Threads: pure functions only; any thread may ask.

## The answer for one room. `merged` the masonry the layers merged give ("" for none); `room_stated` the room's own entry's masonry
## ("" for none); `room_materials` the room's own `materials` (null for none); `materials` the merged materials before a complex's
## verdict is laid; `rock_or_region` whether the room is under rock or its region states a masonry;
## `verdict` ComplexRule.verdict() ({} outside a complex) and `complex` the complex's culture; `builders` who built the room as the kits
## know them (PlacePeople.kit_culture(), the one reader of facts.json place.people) and `read_builders` the same where a word of the
## room or its site named them (PlacePeople.read_culture(): its builders' masonry, MaterialRule.masonry_of());
## `in_rock` whether cut_in_rock() asks the room (in_rock(): a tunnel or a cavern, and a way through the rock where its place states its walls).
static func of(merged: String, room_stated: String, room_materials: Variant, materials: Variant,
		description: String, rock_or_region: bool, verdict: Dictionary, complex: String, builders: String, read_builders: String,
		in_rock: bool = false) -> Dictionary:
	var masonry: String = merged
	var cut_rock: bool = false
	if room_materials != null and room_stated.is_empty():
		var family: String = MaterialRule.masonry_of(room_materials, read_builders, rock_or_region)
		if not family.is_empty():
			masonry = cut_in_rock(family, room_materials, description) if in_rock else family
			cut_rock = in_rock and masonry == "hewn"
	masonry = of_words(masonry, materials, description)
	cut_rock = cut_rock and masonry == "hewn"      # walls its own words say nobody cut are not cut rock
	match str(verdict.get("wears", ComplexRule.OWN)):
		ComplexRule.COMPLEX:
			# Its people's rock left as the picks cut it: the words' unfinished work, or a hand's or a place reading's `hewn`, or a way
			# through the rock its readings say was cut (in_rock(), FIX.816 step 3).
			masonry = "hewn" if bool(verdict.get("cut", false)) or room_stated == "hewn" or cut_rock else ComplexRule.masonry_of(complex)
		ComplexRule.NATURAL:
			masonry = "hewn" if cuts_caves(complex, room_stated) else "natural"
	var answer: Dictionary = {"masonry": masonry, "hewn": false, "cut_kit": "", "stated": masonry}
	if masonry != "hewn":
		return answer
	# Only a kit made for cut rock (MASONRY_KITS): a culture's dressed kit is `built`, not `hewn`.
	var cut_kit: String = str((WallKitRule.MASONRY_KITS.get(str(WallKitRule.CULTURE_KITS.get(builders, "")), {}) as Dictionary).get("worked", ""))
	answer["masonry"] = "worked" if not cut_kit.is_empty() else "natural"
	answer["hewn"] = true
	answer["cut_kit"] = cut_kit
	return answer

## Whether cut_in_rock() asks a room (FIX.816; ADR 0229): a tunnel or a cavern (CaveRule.applies_to(): its walls are the rock round it), where
## its place states nothing of its walls; where the place states them (`place_states`: a complex, ComplexRule, or a region's or the hand's
## `masonry`, Moria's worked dwarven halls) only a way through the rock, a passage or a mine (way_through(): the user, 2026-12-03, of
## "(a) halls keep the dwarven kit, passages and mines become cut rock": "yes, agree"). A hall of such a place keeps its people's kit.
static func in_rock(terrain: String, place_states: bool, name: String) -> bool:
	return CaveRule.applies_to(terrain) and (not place_states or way_through(name))

## Whether a room is a way through the rock, a passage or a mine, not a hall (FIX.816 step 3): its name names a passage and no chamber
## (passage_named(), the cave shell's passage of before), is a corridor's (MapBuildings.corridor_name(): a hallway, a passageway, a
## gallery) or names a mine (masonry_rule.DUG_WORDS, the words cut_in_rock() reads as dug). A road or an avenue is not one: Moria's are
## its people's built ways, and a named one is drawn finished (drawer(), ROAD_NAME).
static func way_through(name: String) -> bool:
	return passage_named(name) or MapBuildings.corridor_name(name) or WordLists.rx("masonry_rule.DUG_WORDS").search(name) != null

## Whether a room's name names a passage (masonry_rule.PASSAGE_NAME: a tunnel, a corridor, a shaft, a stair, a bend) and no chamber
## (masonry_rule.CHAMBER_NAME: a hall, a cavern, a chamber, a room, a cave): "Passage to the Hall" is a passage, "Hall of the Stair" a hall.
static func passage_named(name: String) -> bool:
	return WordLists.rx("masonry_rule.PASSAGE_NAME").search(name) != null and WordLists.rx("masonry_rule.CHAMBER_NAME").search(name) == null

## Whether the cave shell hollows a room as a chamber (its height and its share of the cell, bake/cave_shell/mesh.py HEIGHT) or a passage:
## a cavern or a room its name calls a chamber, unless its name names a passage only. The found tool records it (found.json `facts.chamber`);
## until FIX.816 step 3 the shell read the same words itself (bake/cave_shell/rooms.py is_chamber(), WORD_CHAMBER, WORD_PASSAGE).
static func chamber(name: String, terrain: String) -> bool:
	return not passage_named(name) and (terrain == "CAVERN" or WordLists.rx("masonry_rule.CHAMBER_NAME").search(name) != null)

## FIX.816 (the user, 2026-12-02: "If the rooms are read and peoven to be caves - dress them as caves, though in BM likely hewn, very straight
## lines, rough but flat floor and rough ceiling"): in a tunnel or a cavern the readings' `worked` is rock cut by hand, not walls laid, where
## they say so -- walls of hewn rock (Dol Guldur's "Converging Tunnels", the Troll Caves' tunnels: "hard and grey in colour") -- or name only
## who dug it and nothing of its walls while its words say it was dug (the dwarves' Old Mine 120070: "dwarves extracted the iron ore",
## "the mine is abandoned"; masonry_rule.DUG_WORDS): `hewn`, whose kit step 5 finds. Walls said dressed, of marble or brick, stay `worked`:
## someone laid them; so do a people's halls whose words say only that they were carved (Moria's "carved pillars").
static func cut_in_rock(family: String, materials: Variant, description: String) -> String:
	if family != "worked" or not materials is Dictionary:
		return family
	var walls: String = str((materials as Dictionary).get("walls", ""))
	if walls in WallKitRule.HEWN_WALLS:
		return "hewn"
	return "hewn" if walls.is_empty() and WordLists.rx("masonry_rule.DUG_WORDS").search(description) != null else family

## The masonry `masonry` ends in once the room's own words are heard (step 3): walls they say nobody cut win over it.
## A stated masonry (a hand's, a place reading's) is drawn as this answers (tests/readings_places_smoke.gd asks it).
static func of_words(masonry: String, materials: Variant, description: String) -> String:
	return MaterialRule.uncut_masonry(materials, description, masonry)

## Whether a cave in the complex of `complex` is its people's cut rock: they cut and lay their stone (the complex's masonry is
## worked), and no hand states the room the mountain's natural rock (the user's override).
static func cuts_caves(complex: String, room_stated: String) -> bool:
	return room_stated != "natural" and ComplexRule.masonry_of(complex) == "worked"

# WHO DRAWS A ROOM (FIX.816 step 2: the answer's other half, asked by the found tool for every room, bake/steps/found_tool.gd masonries()):
# the cave shell (the rock round the hollow, its form one of natural, rough, finished: bake/cave_shell/field.FINISHES) or its builder (its wall
# kit, its look). Until FIX.816 the shell decided this itself from word rules of its own (bake/cave_shell/rooms.py owner_of()) and a share of
# its place's rooms (CAVE_PLACE_SHARE, gone: the user, 2026-12-02, "There should be no such strange limits"); the rules live here now,
# each with its reason, and the shell reads the answer (bake/masonry.py).
## The terrains under the rock (data/vocab/terrain_kinds.json `enclosed` less the water: a tunnel, a cavern, an indoor room) and a room of
## water of any depth or speed (`water_and_under`: the shell lays a bed under its face where it is the cave's).
static func wet(terrain: String) -> bool:
	return terrain in Vocab.terrain("water_and_under")

static func cave_terrain(terrain: String) -> bool:
	return terrain in Vocab.terrain("enclosed") and not wet(terrain)
## The words each rule reads are data/vocab/room_words.json `masonry_rule.*` (WordLists): INDOOR_CAVE (a kitless indoor room is a cave by its
## name), CAVE_NAME (the user, 2026-11-26, at 116341 A Secret Cave in Men's walls: "Name wins: rock"), HAND_WORKED (dug by hands), CAVE_WATER
## (the cave's own standing water, FIX.655, 110036 Landing: "a small underground lake"), ROAD_NAME (a people's named road through the rock,
## Durin's Way: hewn clean and square).
const SHELL: String = "shell"
const BUILDER: String = "builder"

static func _has(key: String, text: String) -> bool:
	return WordLists.rx(key).search(text) != null

static func indoor_cave(name: String, description: String) -> bool:
	return _has("masonry_rule.INDOOR_CAVE", name) and not _has("smial.HOME_WORDS", name + " " + description)

## Who draws the room of `answer` (of()'s) and in what form: {"drawer": SHELL or BUILDER, "finish": "natural" | "rough" | "finished" | ""}.
## `terrain` MMapper's, `name` and `description` its words, `under_rock` whether its sky is the rock's (RoomSky "underground"), `kit` its
## walls' kit ("" for none) and `family` their family (natural or worked), as its sides wear them (KitFace.room_kit(), KitFace.of()).
static func drawer(answer: Dictionary, terrain: String, name: String, description: String, under_rock: bool, kit: String,
		family: String) -> Dictionary:
	var built: Dictionary = {"drawer": BUILDER, "finish": ""}
	# A room of water is the cave's where it lies under the rock or its name says cave: an underground lake, stream or rapids (12546, 9447,
	# FIX.626) is a bed in the hollow; a swamp, a harbour or a channel between a dungeon's built walls under the sky keeps its look.
	if wet(terrain):
		if not under_rock and not _has("masonry_rule.INDOOR_CAVE", name):
			return built
	elif not cave_terrain(terrain) or (terrain == "INDOORS" and kit.is_empty() and not indoor_cave(name, description)):
		return built
	var finish: String = ""
	if kit.is_empty():
		finish = "natural"                   # the cave's own rock, nobody's kit
	elif bool(answer.get("hewn", false)) or kit.begins_with("orcish") or family == "natural":
		# Rock cut by hand, or a people's kit on rock nobody built: the dwarves' cut rock runs clean and square, the rest rough (the orcs':
		# "signs of crude toolwork", the Troll Caves 118903; the user, 2026-11-25: "orc wall kit - that's also caves, isn't it?").
		finish = "finished" if kit.begins_with("dwarven") else "rough"
	if finish.is_empty() and terrain in ["CAVERN", "TUNNEL"] and _has("masonry_rule.CAVE_NAME", name):
		finish = "natural"                   # "Name wins: rock"
	if finish.is_empty() and terrain in ["CAVERN", "TUNNEL"] and _has("masonry_rule.CAVE_WATER", description):
		return {"drawer": SHELL, "finish": "rough" if _has("masonry_rule.HAND_WORKED", description) else "natural"}   # the cave's own lake: its builders' work a finish
	if finish.is_empty():
		return built                          # masonry, timber, houses: their kit
	if finish == "natural" and _has("masonry_rule.ROAD_NAME", name):
		finish = "finished"
	elif finish == "natural" and _has("masonry_rule.HAND_WORKED", name):
		finish = "rough"                      # dug by hands: runs nearly straight
	return {"drawer": SHELL, "finish": finish}
