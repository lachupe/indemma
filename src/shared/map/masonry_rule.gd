class_name MasonryRule
extends RefCounted

# A room's masonry: the one owner (FIX.803, ADR 0218; registry row `room.masonry`). MapOverlay.resolve() asks of() once and
# writes what it answers; no other code writes a resolved room's `masonry`, `hewn` or cut kit (docs/contracts/facts.json forbids
# it). Before FIX.803 resolve() set the masonry four times in a row (the readings, the uncut words, the complex's verdict, the cut
# rock) and a test recomputed it a fifth time.
#
# In order, each over the one before:
#   1. what the layers merged give (terrain, region, the room's own entry: a hand's or a place reading's `masonry`);
#   2. where the room's entry states no masonry, what its readings say its walls are or who built it (MaterialRule.masonry_of());
#   3. walls its own words say nobody cut (MaterialRule.uncut_masonry(), FIX.476): over every masonry laid over the room;
#   4. in a complex (ComplexRule.verdict()): the complex's masonry, or its cut rock where the words say unfinished work or the
#      room's entry states `hewn`, or the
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
## verdict is laid, `laid_materials` after it; `rock_or_region` whether the room is under rock or its region states a masonry;
## `verdict` ComplexRule.verdict() ({} outside a complex) and `complex` the complex's culture; `area_culture` the room's area's people.
static func of(merged: String, room_stated: String, room_materials: Variant, materials: Variant, laid_materials: Variant,
		description: String, rock_or_region: bool, verdict: Dictionary, complex: String, area_culture: String,
		result_culture: String) -> Dictionary:
	var masonry: String = merged
	if room_materials != null and room_stated.is_empty():
		var family: String = MaterialRule.masonry_of(room_materials, rock_or_region)
		if not family.is_empty():
			masonry = family
	masonry = of_words(masonry, materials, description)
	match str(verdict.get("wears", ComplexRule.OWN)):
		ComplexRule.COMPLEX:
			# Its people's rock left as the picks cut it: the words' unfinished work, or a hand's or a place reading's `hewn`.
			masonry = "hewn" if bool(verdict.get("cut", false)) or room_stated == "hewn" else ComplexRule.masonry_of(complex)
		ComplexRule.NATURAL:
			masonry = "hewn" if cuts_caves(complex, room_stated) else "natural"
	var answer: Dictionary = {"masonry": masonry, "hewn": false, "cut_kit": "", "stated": masonry}
	if masonry != "hewn":
		return answer
	var builders: String = WallKitRule.culture_of(laid_materials, area_culture if not area_culture.is_empty() else result_culture)
	# Only a kit made for cut rock (MASONRY_KITS): a culture's dressed kit is `built`, not `hewn`.
	var cut_kit: String = str((WallKitRule.MASONRY_KITS.get(str(WallKitRule.CULTURE_KITS.get(builders, "")), {}) as Dictionary).get("worked", ""))
	answer["masonry"] = "worked" if not cut_kit.is_empty() else "natural"
	answer["hewn"] = true
	answer["cut_kit"] = cut_kit
	return answer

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
const CAVE_TERRAINS: Array[String] = ["TUNNEL", "CAVERN", "INDOORS"]
## A room of water of any depth or speed: the shell lays a bed under its face where it is the cave's.
const WET_TERRAINS: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]
const INDOOR_CAVE: String = "\\b(caves?|caverns?|grotto|grot|tunnels?|burrows?|den|lair|hole|pits?|mines?|hollow|chasm|crevice|fissure|cleft|warrens?|delvings?|passages?|excavations?|shafts?|crawlway)\\b"
## A name that says cave: the name wins over a people's kit (the user, 2026-11-26, at 116341 A Secret Cave in Men's walls: "Name wins: rock").
const CAVE_NAME: String = "\\b(caves?|caverns?|grottos?|grottoes)\\b"
const DUG_WORDS: String = "\\b(hewn|carved|chiselled|chiseled|dug|delved|excavat\\w*|mines?|mining|quarr(y|ies)|worked|cut)\\b"
## Standing water of the cave's own in a room's words (FIX.655, 110036 Landing: "a small underground lake").
const CAVE_WATER: String = "\\bunderground (?:lake|pool|pond|mere)s?\\b"
## A people's named road through the rock (Durin's Way): hewn clean and square.
const ROAD_WORDS: String = "(\\w's Way|^The \\w+ Way)$"
const SHELL: String = "shell"
const BUILDER: String = "builder"
static var _words: Dictionary = {}

static func _has(pattern: String, text: String) -> bool:
	if not _words.has(pattern):
		_words[pattern] = RegEx.create_from_string("(?i)" + pattern)
	return (_words[pattern] as RegEx).search(text) != null

## Who draws the room of `answer` (of()'s) and in what form: {"drawer": SHELL or BUILDER, "finish": "natural" | "rough" | "finished" | ""}.
## `terrain` MMapper's, `name` and `description` its words, `under_rock` whether its sky is the rock's (RoomSky "underground"), `kit` its
## walls' kit ("" for none) and `family` their family (natural or worked), as its sides wear them (KitFace.room_kit(), KitFace.of()).
static func drawer(answer: Dictionary, terrain: String, name: String, description: String, under_rock: bool, kit: String,
		family: String) -> Dictionary:
	var built: Dictionary = {"drawer": BUILDER, "finish": ""}
	# A room of water is the cave's where it lies under the rock or its name says cave: an underground lake, stream or rapids (12546, 9447,
	# FIX.626) is a bed in the hollow; a swamp, a harbour or a channel between a dungeon's built walls under the sky keeps its look.
	if terrain in WET_TERRAINS:
		if not under_rock and not _has(INDOOR_CAVE, name):
			return built
	# Only rooms under the rock; an indoor room with no kit is a cave only where its name says so (the Prancing Pony, a hobbit's kitchen
	# are not rock).
	elif not terrain in CAVE_TERRAINS or (terrain == "INDOORS" and kit.is_empty() and not _has(INDOOR_CAVE, name)):
		return built
	var finish: String = ""
	if kit.is_empty():
		finish = "natural"                   # the cave's own rock, nobody's kit
	elif bool(answer.get("hewn", false)) or kit.begins_with("orcish") or family == "natural":
		# Rock cut by hand, or a people's kit on rock nobody built: the dwarves' cut rock runs clean and square, the rest rough (the orcs':
		# "signs of crude toolwork", the Troll Caves 118903; the user, 2026-11-25: "orc wall kit - that's also caves, isn't it?").
		finish = "finished" if kit.begins_with("dwarven") else "rough"
	if finish.is_empty() and terrain in ["CAVERN", "TUNNEL"] and _has(CAVE_NAME, name):
		finish = "natural"                   # "Name wins: rock"
	if finish.is_empty() and terrain in ["CAVERN", "TUNNEL"] and _has(CAVE_WATER, description):
		return {"drawer": SHELL, "finish": "rough" if _has(DUG_WORDS, description) else "natural"}   # the cave's own lake: its builders' work a finish
	if finish.is_empty():
		return built                          # masonry, timber, houses: their kit
	if finish == "natural" and _has(ROAD_WORDS, name):
		finish = "finished"
	elif finish == "natural" and _has(DUG_WORDS, name):
		finish = "rough"                      # dug by hands: runs nearly straight
	return {"drawer": SHELL, "finish": finish}
