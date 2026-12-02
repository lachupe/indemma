class_name MaterialRule
extends RefCounted

# What a room's `materials` (TODO Y.21, OverlaySchema.READINGS_MATERIALS_LAYER) asks of the drawing, as rules the
# model and the rooms read alike: the masonry its walls or its builders give it, the look its walls are drawn in, the
# tint a stone of its colour takes, its floor's kind for the terrain shader, and the rug its words name.
#
# The user's answers (2026-10-04, TODO Y.21): timber walls as wooden wall pieces; the building fill kept (a room with no
# words of its walls takes its building's); rough stone and earth looks of their own, not tinted cave rock; carpets as
# rug props where the words name them, rushes as a floor tint; the culture overrides the region's masonry. Never darker
# than today (readability over atmosphere): every tint here is as bright as white or brighter.
#
# Threads: constants and pure functions only; any thread may ask.

## A stone kind's CaveKit family, where `materials` gives no `family` of its own (the tool writes it for each stone kind).
const FAMILY_OF_WALLS: Dictionary = {"dressed_stone": "worked", "rough_stone": "worked", "hewn_rock": "worked",
	"living_rock": "natural", "marble": "worked", "brick": "worked"}
## The walls the room's own words say nobody cut (FIX.476, RC2; the user, 2026-11-13: "words decide the look"): rock as it
## was found, earth or clay, stone laid rough. Where the room's words state them (OWN_WORDS) and say nothing of cutting
## (room_words.json material_rule.CUT_WORDS), they win over every masonry laid over the room -- a place reading's `hewn` for a mine, a region's or a
## culture's --: no cut kit and no built kit, the walls in their own look (lay_uncut(), MapOverlay.resolve()). By the
## masonry they are: earth and rock as found natural (a cave of clay is nobody's masonry, whoever dug it), rough stone worked.
const UNCUT_SAID_WALLS: Dictionary = {"earth": "natural", "living_rock": "natural", "rough_stone": "worked"}
## The bases of a `materials.how.walls` that are the room's own words (quoted from it), not a building's or a region's.
const OWN_WORDS: Array[String] = ["stated", "desc"]
## The masonry a culture builds in where the walls' own words give no family: dwarves, the Númenóreans and the Elves cut
## and lay their stone, orcs and trolls leave it as they found it. The others say nothing of masonry.
const CULTURE_MASONRY: Dictionary = {"dwarven": "worked", "numenorean": "worked", "elven": "worked", "orcish": "natural",
	"trollish": "natural"}

## The wall looks drawn in pieces of their own (WallPieces), by wall kind: wooden walls (the user: "timber walls as new
## wooden wall pieces"; a living tree's walls are wood too), rough stone laid dry and packed earth. Every other kind is
## drawn in the kit's pieces of its masonry, tinted (wall_tint()).
const TIMBER: String = "timber"
const ROUGH: String = "rough"
const EARTH: String = "earth"
const LOOK_OF_WALLS: Dictionary = {"timber": TIMBER, "living_wood": TIMBER, "rough_stone": ROUGH, "earth": EARTH}
## A tent's walls of cloth (TODO Y.21, decided 2026-10-05: "tents with hide walls get cloth walls"; wire what's read
## package 5): the readings' `hide` walls hung as canvas or as leather and skins between poles, by the words their
## evidence quotes (tent_look()). Walls upholstered in padded leather (a training room's) are a building's lining, not a
## tent: they keep the kit's walls.
const CANVAS: String = "canvas"
const LEATHER: String = "leather"
## The looks WallPieces builds.
const PIECE_LOOKS: Array[String] = [TIMBER, ROUGH, EARTH, CANVAS, LEATHER]

## A stone's colour as a tint over the kit's, by `tone`; and the kinds that have a colour of their own. Each is at least
## as bright as white (luminance 1.0 or a little over): "dark" is a cooler grey, not a darker one.
const TONE_TINTS: Dictionary = {
	"pale": Color(1.12, 1.10, 1.06),
	"dark": Color(0.98, 1.0, 1.05),
	"grey": Color(0.98, 1.0, 1.03),
	"green": Color(0.95, 1.04, 0.97),
	"red": Color(1.10, 0.99, 0.94),
	"warm": Color(1.06, 1.01, 0.94),
}
const KIND_TINTS: Dictionary = {
	"marble": Color(1.16, 1.15, 1.12),
	"brick": Color(1.12, 0.98, 0.90),
	# Wattle and daub: pale plaster.
	"wattle": Color(1.14, 1.11, 1.02),
}
## Elven stone where the words give no colour: pale and smooth (archive: readings-proposals/materials.md (git tag docs-archive-2026-10-21), Y.17).
const CULTURE_TINTS: Dictionary = {"elven": Color(1.06, 1.06, 1.04)}

## The floor kinds terrain.gdshader draws over a floor laid as paving: res://data/floor_kinds.json, the one table (facts.json
## floor.textures; bake/room_floors.py reads the same file for the floors it may lay).
const FLOOR_KINDS_PATH: String = "res://data/floor_kinds.json"

## The `floor_kind` (the shader parameter) of `floor` (0, the paving, for any other), from FLOOR_KINDS_PATH.
static func texture_kind(floor: String) -> int:
	return TypedRead.int_of(TypedRead.dict(TypedRead.dict_of(JsonFile.cached(FLOOR_KINDS_PATH)), "kinds"), floor)

## The masonry `materials` gives a room, or "" where it gives none: its walls' family first (the stone they are said to
## be), then its builders' (CULTURE_MASONRY). MapOverlay.resolve() lays it over the region's and the terrain's, under a
## hand's `masonry` (the user: "the culture overrides the region's masonry"). A crude culture's natural rock only where
## `rock_or_region`: in a cave, or over a region that names a masonry; above ground elsewhere a wall of orcs' or trolls'
## stands as today (an orc camp in a field was not to be walled in boulders).
static func masonry_of(materials: Variant, rock_or_region: bool = true) -> String:
	if not materials is Dictionary:
		return ""
	var family: String = str(materials.get("family", FAMILY_OF_WALLS.get(str(materials.get("walls", "")), "")))
	if family in OverlaySchema.MASONRY:
		return family
	var by_culture: String = str(CULTURE_MASONRY.get(str(materials.get("culture", "")), ""))
	return "" if by_culture == "natural" and not rock_or_region else by_culture

## Whether `materials` states the room's walls uncut in its own words (UNCUT_SAID_WALLS, OWN_WORDS) and its `description`
## says nothing of cutting: then those walls' family is its masonry, over any other (FIX.476).
static func walls_said_uncut(materials: Variant, description: String) -> bool:
	if not materials is Dictionary:
		return false
	var how: Variant = (materials as Dictionary).get("how", {})
	if not str((materials as Dictionary).get("walls", "")) in UNCUT_SAID_WALLS or not how is Dictionary \
			or not str((how as Dictionary).get("walls", "")) in OWN_WORDS:
		return false
	# The words that say its rock was worked by hand (data/vocab/room_words.json): they keep its cut kit.
	return WordLists.rx("material_rule.CUT_WORDS").search(description) == null

## The masonry a room whose resolved masonry is `masonry` ends in once its walls_said_uncut() walls are laid: their own
## (UNCUT_SAID_WALLS), or `masonry` where their words say nothing uncut. Natural rock is uncut already and stays: rough
## stone never lays worked stone over a cave a reading calls natural (Rocky Hole 9477, "the walls are naturally shaped",
## FIX.598). One rule for resolve() and the tests that check what a reading's masonry is drawn as.
static func uncut_masonry(materials: Variant, description: String, masonry: String) -> String:
	if masonry == "natural" or not walls_said_uncut(materials, description):
		return masonry
	return str(UNCUT_SAID_WALLS[str((materials as Dictionary)["walls"])])

## Lays the masonry of walls_said_uncut() walls over `resolved` (MapOverlay.resolve(): after every other masonry, before the
## cut kit is chosen), so no `hewn` and no kit of another masonry dresses them (uncut_masonry()).
static func lay_uncut(resolved: Dictionary, description: String) -> void:
	var was: String = str(resolved.get("masonry", ""))
	var now: String = uncut_masonry(resolved.get("materials"), description, was)
	if now != was:
		resolved["masonry"] = now

## The look a room's walls are drawn in where it is not the kit's (TIMBER, ROUGH, EARTH), or "".
static func wall_look(materials: Variant) -> String:
	if not materials is Dictionary:
		return ""
	if str(materials.get("walls", "")) == "hide":
		return tent_look(str(materials.get("evidence", "")))
	return str(LOOK_OF_WALLS.get(str(materials.get("walls", "")), ""))

## The cloth a room's `hide` walls are hung in, by the words its evidence quotes: canvas, cloth or linen first (a tent of
## "coarse canvas and hard leather" is canvas), then leather, skins, hides or furs, then a tent or a tent-top as canvas;
## "" for a padded or upholstered lining (a building's, not a tent: the kit's walls stay).
static func tent_look(evidence: String) -> String:
	var said: String = evidence.to_lower()
	# Only the walls' part of the evidence (walls hide (stated) canvas: "..."; floor ...), without its own label.
	var at: int = said.find("walls hide")
	if at >= 0:
		said = said.substr(at + "walls hide".length())
	if said.find(";") >= 0:
		said = said.substr(0, said.find(";"))
	if said.contains("padded") or said.contains("upholster"):
		return ""
	for word: String in ["canvas", "cloth", "linen", "sailcloth"]:
		if said.contains(word):
			return CANVAS
	for word: String in ["leather", "skin", "hide", "fur", "pelt"]:
		if said.contains(word):
			return LEATHER
	return CANVAS

## The tint the kit's pieces of a room's walls take over the room's own colours: its kind's colour, times its tone's,
## or its culture's where the words give neither. White where nothing is said.
static func wall_tint(materials: Variant) -> Color:
	if not materials is Dictionary:
		return Color.WHITE
	var tint: Color = KIND_TINTS.get(str(materials.get("walls", "")), Color.WHITE)
	var tone: String = str(materials.get("tone", ""))
	if TONE_TINTS.has(tone):
		tint *= TONE_TINTS[tone]
	elif tint == Color.WHITE:
		tint = CULTURE_TINTS.get(str(materials.get("culture", "")), Color.WHITE)
	return tint

## The floors of stone a street's own words may name (its `materials.floor`, the readings'): such a street is paved
## whatever its town's streets are said to be.
const STONE_FLOORS: Array[String] = ["flagstones", "cobbles", "tiles", "marble"]
## What a street's own words may lay it in wherever it stands (FIX.116: the readings' `materials.floor` of a street,
## tools/readings_materials.py): earth and sand (gravel), cobbles, and broken paving -- stones cracked, missing or under
## mud (Snake Alley, 11549: "The paved street is quite broken and covered with mud").
const STREET_WORDS: Array[String] = ["earth", "sand", "cobbles", "broken"]
## The colour a street of earth or of sand lays its ground in (its `ground_color` where nothing states one), and the
## style of the roads through it (`road_style`): a dirt road's ruts on a lane of earth. Cobbles keep the paving's.
const STREET_COLOURS: Dictionary = {"earth": "7d705b", "sand": "9c957e"}
const STREET_ROADS: Dictionary = {"earth": "dirt", "sand": "gravel"}

## What a street is laid in where it is not the paving every street has: "earth", "sand", "cobbles" or "broken", else
## "". `terrain` the room's, `area` its area's entry of the overlay and `room` its own (either may be null). In order:
## - only a room of terrain CITY is a street;
## - the room's own `streets` wins ("paved" keeps its paving, cobbles where its words name cobbles);
## - its own words (the readings' `materials.floor`), in any town (FIX.116 (b), (d)): earth, sand, cobbles or broken
##   paving as they say (STREET_WORDS); a floor of other stone (STONE_FLOORS) keeps the paving ("paved only where the
##   text says so");
## - else its area's `streets`: the towns a hand has said are not paved (the user, 2026-10-08, of Bree: "the city
##   doesn't really have that many paved roads ... make an exception in this case");
## - else the paving.
## Pure; resolve() and GroundModel.room_ground() ask it alike, so the room, the land round it and the distant map agree.
static func street_floor(terrain: String, area: Variant, room: Variant) -> String:
	if terrain != "CITY":
		return ""
	var own: Dictionary = room if room is Dictionary else {}
	var floor_said: String = str((own["materials"] as Dictionary).get("floor", "")) if own.get("materials") is Dictionary else ""
	if own.has("streets"):
		# A hand's "paved" says stone, not which stone: cobbles where the road's words name them (FEAT.248: Mason Road 117624,
		# "paved" by hand, was flags between its cobbled rooms).
		if str(own["streets"]) == "paved":
			return "cobbles" if floor_said == "cobbles" else ""
		return str(own["streets"])
	if floor_said in STREET_WORDS:
		return floor_said
	if floor_said in STONE_FLOORS:
		return ""
	var stated: String = str((area as Dictionary).get("streets", "")) if area is Dictionary else ""
	if stated.is_empty() and own.get("materials") is Dictionary and str((own["materials"] as Dictionary).get("culture", "")) in TIMBER_CULTURES:
		return "earth"   # a village of timber and earth: its builders' paths are earth (FIX.440)
	return "" if stated == "paved" else stated

## The cultures whose villages are timber, wattle and earth, never dressed stone or paving (FIX.440: the Dunlending village 13228,
## "huts surrounded by stone walls on a cobblestone road"): their streets are earth where nothing else is said (street_floor()), and
## the yards' sides fences (MapPresentation.local_boundary()). A STOPGAP owed to the bake (Fable, 2026-11-11): deleted with
## timber_village() when city floors and inner boundaries move to the bake (FIX.450); no other culture is added here, they wait for the bake.
const TIMBER_CULTURES: Array[String] = ["dunlending"]

## What a street laid in `floor` (street_floor()) adds to its room's resolved values: its `street_floor`, and for earth
## and sand the ground's colour and the roads' style, each only where `stated` (the terrain's, the region's and the
## room's own word, merged) has none.
static func street_patch(floor: String, stated: Dictionary) -> Dictionary:
	if floor.is_empty():
		return {}
	var result: Dictionary = {"street_floor": floor}
	if STREET_COLOURS.has(floor) and not stated.has("ground_color_own"):
		result["ground_color"] = STREET_COLOURS[floor]
	if STREET_ROADS.has(floor) and not stated.has("road_style_own"):
		result["road_style"] = STREET_ROADS[floor]
	return result
