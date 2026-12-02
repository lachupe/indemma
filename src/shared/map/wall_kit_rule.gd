class_name WallKitRule
extends RefCounted

# Wall kits: the look of a built wall, apart from its structure (TODO FEAT.3, the user 2026-10-04/05: elven walls,
# gates and archways for the elven towns; dwarven walls for Moria).
#
# A room's `masonry` (OverlaySchema.MASONRY, CaveRule.FAMILIES) says what its walls are structurally: natural rock, a
# cave, or worked stone, a hall or a house somebody built. A wall kit is a second, separate thing: a named set of pieces
# that stands in for the pieces of one family (its `base`) and falls back to them piece by piece. A room carries
# `wall_kit` ("" for the family's own pieces) beside `masonry`; nothing compares a kit's name, everything asks its
# properties here.
#
# Which kit a room wears is a rule (kit_for()): who built it -- the room's own `materials.culture`
# (data/overlays/readings_materials.json) over its region's `culture` (data/overlays/regions.json) --, how it has fared
# (`materials.state`), and whether a roof or rock is over it. A kit dresses only the masonry it stands in for (the
# dwarven and elven kits worked stone, the orcs' hacked tunnel natural rock), and never a room whose walls the readings
# draw in a look of their own (MaterialRule.wall_look(): timber, rough stone, earth).
#
# The pieces are Meshy models fitted onto the dungeon kit's boxes (docs/current/assets-and-models.md, "Semantic kits"),
# kept in assets/wallkits/<dir>/, one folder a kit holding only its own pieces and their textures.
#
# Threads: constants and pure functions only; any thread may ask.

const ROOT: String = "res://assets/wallkits/%s.glb"
## The desolation models' pack (FEAT.318, data/props/meshy_kits/desolation-models-1119.json), named from assets/wallkits: its wall modules were
## fitted to the mannish and Numenorean kits' boxes and stand as the ruined kits' files (the path resolves to assets/props/...).
const DESOLATION: String = "../props/meshy-desolation-models/"
## The tint a kit's piece that keeps its own colours is drawn in (`own_colour`): white, its texture as it is.
const OWN_COLOUR := Color.WHITE

## The kits. Each:
##   dir          its folder under assets/wallkits
##   base         the CaveRule family whose pieces it replaces, and falls back to for a piece it has not
##   files        CaveKit piece -> its file under assets/wallkits, without the extension. A piece may name another
##                kit's file (the defiled dwarven walls keep the dwarven doorway) or stand for two pieces (the elven
##                panel is its own variant)
##   own_colour   the pieces keep their texture's own colours: not muted and tinted with the region's rock
##                (Palette.shade() at full saturation in white; a wall's tone and shade still apply)
##   leaf         the door hung in its doorway: "base" the dungeon kit's leaf, sized to `gate_clear`; "stone" the same
##                leaf in the grey of stone (a dwarven door is stone, whatever its name); "none" where the doorway
##                piece carries its own doors. A kit with no leaf that has a `gate_open` piece, the doorway standing
##                open, shows that while the door is open and its `gate` while it is shut (RoomDoors.set_door_open())
##   gate_clear   the clear opening of its doorway piece, where it is not the base's: half its width, the top of a leaf
##                in it, half its depth through the wall (CaveKit.clear_of())
##   beside_roof  the kit a face takes instead where the room across the wall is roofed: the carved elven wall is for
##                walls under the open sky on both sides (the user, 2026-10-05), a house's wall is the plain one
##   own_leaf     the kit's own door leaf, modelled at its true size (TODO A.13; the user, 2026-10-06: every model is
##                made at the size it is drawn): {"file": its file under assets/wallkits without the extension, "size":
##                its native W x H x D in metres as modelled, of one leaf, "pair": two leaves meeting in the middle
##                rather than one}. Modelled as the right-hand leaf seen from the room: shut, its hinge edge at +X, its
##                free (meeting) edge at -X, its foot at y = 0; a pair's left leaf is the same model mirrored. Hung
##                stretched to fill the doorway's opening as measured (RoomDoors.hang_own_leaf(), shut_clear(), FIX.261),
##                as a pair where one leaf would be far out of shape. A kit that gives one hangs it (hangs_leaf()) in its own
##                colours, whatever `leaf` says. A kit without one hangs the base's shared leaf, stretched to the
##                opening (the fallback TODO A.13 removes). Made 2026-10-08: the dwarven slab of granite, flat-topped,
##                and the elven pair, 2.1 high at the hinge edge and pointed to 3.6 at the meeting edge; with the pair
##                the elven kits' `gate` is the open archway.
##   named_leaves leaves for doors by their names, in order (leaf_of()): [{"has": [words], and, for a leaf other than
##                `own_leaf`, "file", "size", "pair"}]. The dwarven door that says door, gate, iron or oak is the
##                iron-bound oak leaf; one that says stone, marble or granite, or nothing, the slab.
##   variants     piece -> the files it may be drawn with where it has several (variant()): a hall's walls with a
##                half-column, a niche, a band of knotwork; a ruin's two broken walls, its whole and its broken doorway
##   kept         files in its folder that nothing draws any more, kept for a way back
##   outside      the kit its outer face wears where no room stands across the side (outside_kit()); `bare_outside`:
##                that face is the kit's plain wall, never a variant (bare_outside()). A mark is for the room it looks into
##   pillar_parts its pillar as a foot, a shaft that repeats and a head (pillar_parts(); CaveKit.pillar_stack())
##   course       piece ("wall", "wall_half") -> the file of its plain upper course (course_of())
##   detail_share the share of all walls of a run that are a `wall_detail` variant (VARIED_SHARE where it says nothing)
## Two gate leaves made for Bree's gates (2026-10-08, Meshy), each ONE leaf of a pair, hinge edge at +X, as every own
## leaf (leaf_from()): the wide wooden gate of its West Gate, "set shallow in a tall timber wall", made for the timber
## doorway's opening (assets/wallkits/timber/gate, 2.92 wide and 3.52 high), which is no kit's and is hung by whoever
## draws that gate; and the iron-barred gate of its East Gate, made for the mannish arch (2.70 wide, 2.85 high at the
## jambs), which the mannish kit hangs for a door named for iron or bars (its `named_leaves`).
const TIMBER_GATE_LEAF: Dictionary = {"file": "timber/gate-leaf", "size": Vector3(1.43, 3.46, 0.2), "pair": true}
const IRON_GATE_LEAF: Dictionary = {"file": "mannish/gate-leaf-iron", "size": Vector3(1.32, 2.8, 0.12), "pair": true}
## The mannish kits' plank door, and a gate of iron bars by its name (Bree's East Gate: "a tall and thick stone wall ... framing a metal gate").
const MANNISH_LEAF: Dictionary = {"file": "mannish/door-leaf", "size": Vector3(2.62, 3.36, 0.25), "pair": false}
const MANNISH_LEAVES: Array = [{"has": ["irongate", "metalgate", "iron gate", "metal gate", "bars", "grate", "portcullis"],
	"file": IRON_GATE_LEAF["file"], "size": IRON_GATE_LEAF["size"], "pair": true}]
## The Numenorean kits' pair of leaves (5e6b701fe).
const NUMENOREAN_LEAF: Dictionary = {"file": "numenorean/door-leaf", "size": Vector3(1.1, 2.2, 0.31), "pair": true}
const DWARVEN_LEAVES: Array = [
	{"has": ["stone", "marble", "granite", "slab", "rock"]},
	{"has": ["door", "gate", "iron", "oak", "wood"], "file": "dwarven/door-leaf-iron", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
]
## The orcs' door (docs/current/assets-and-models.md, "Semantic kits"): thick black iron plates bolted crookedly, a drop bar, the Red Eye daubed
## on both faces. Made at the dwarven doorway's leaf size, since orcs hang it in dwarven doorways too.
const ORCISH_LEAF: Dictionary = {"file": "orcish/door-leaf", "size": Vector3(1.38, 2.69, 0.25), "pair": false}
## A defiled hall's doors: an iron one is the orcs', the rest as the dwarves left them.
const DEFILED_LEAVES: Array = [
	{"has": ["iron"], "file": "orcish/door-leaf", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
	{"has": ["stone", "marble", "granite", "slab", "rock"]},
	{"has": ["door", "gate", "oak", "wood"], "file": "dwarven/door-leaf-iron", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
]
## An orc hold's doors by name: a door said to be of wood or boards is planks under iron straps and one of rock a
## slab (the dwarven kit's two leaves, of the same size, until the orcs have their own); every other the iron leaf.
const ORCISH_LEAVES: Array = [
	{"has": ["wood", "board", "plank", "oak"], "file": "dwarven/door-leaf-iron", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
	{"has": ["rock", "stone", "slab"], "file": "dwarven/door-leaf", "size": Vector3(1.38, 2.69, 0.25), "pair": false},
]
## Dark rock: the orc walls at a little over half their texture's brightness, the daubed red and the skulls still clear.
const ORCISH_TINT := Color(0.64, 0.64, 0.66)
## A column in an orc hold: rock left standing, hacked, its foot a heap of broken rock, a timber cross-beam at its head.
const ORCISH_PILLAR: Dictionary = {"foot": "orcish/pillar-foot", "shaft": "orcish/pillar-shaft", "head": "orcish/pillar-head"}
const ORCISH_FILES: Dictionary = {"wall": "orcish/wall", "wall_half": "orcish/wall-half", "wall_detail": "orcish/wall-shored",
	"gate": "orcish/gate"}
const ORCISH_VARIANTS: Dictionary = {"wall_detail": ["orcish/wall-eye", "orcish/wall-shored"]}
const DWARVEN_LEAF: Dictionary = {"file": "dwarven/door-leaf", "size": Vector3(1.38, 2.69, 0.25), "pair": false}
const ELVEN_LEAF: Dictionary = {"file": "elven/door-leaf", "size": Vector3(0.82, 3.6, 0.12), "pair": true}
const KITS: Dictionary = {
	"dwarven": {
		"dir": "dwarven", "base": "worked", "own_colour": true, "leaf": "stone", "gate_clear": Vector3(0.72, 2.75, 0.7),
		"files": {"wall": "dwarven/wall", "wall_half": "dwarven/wall-half", "wall_detail": "dwarven/wall",
			"corner": "dwarven/corner", "gate": "dwarven/gate", "pillar": "dwarven/pillar"},
		# A kept hall: now and then a wall with a half-column, a niche or a band of knotwork (docs/current/assets-and-models.md, "Semantic kits").
		"variants": {"wall_detail": ["dwarven/wall-half-column", "dwarven/wall-niche", "dwarven/wall-band"]},
		"detail_share": 0.2, "pillar_parts": {"foot": "dwarven/pillar-foot", "shaft": "dwarven/pillar-shaft", "head": "dwarven/pillar-head"},
		"own_leaf": DWARVEN_LEAF, "named_leaves": DWARVEN_LEAVES, "course": {"wall": "dwarven/wall-course", "wall_half": "dwarven/wall-half-course"},
	},
	# The Numenorean ashlar wall (2026-11-12, FEAT: Weathertop, the Old East Road forts, Fornost, Tharbad): the Meshy p1 town
	# wall and wall-with-doorway fitted to the module (tools/blender/fit_box.py, per axis). Wall, its half-width piece (the same model squeezed to 2 m) and gate have models;
	# every other slot falls back to the base piece. The doorway's opening is the model's 1.6 x 2.6 scaled to the box.
	"numenorean": {
		"dir": "numenorean", "base": "worked", "own_colour": true, "leaf": "stone", "gate_clear": Vector3(0.78, 2.54, 0.7),
		"files": {"wall": "numenorean/wall", "wall_half": "numenorean/wall-half", "wall_detail": "numenorean/wall",
			"gate": "numenorean/gate", "corner": "numenorean/corner"},
		# Its column in three parts and its doorway hung with a pair of its own leaves (stretched to the opening, as every own leaf).
		# `kept`: two wall panels no module fits (the pilaster 4.18 wide and 0.76 deep, the blind arch 3.86 wide; a wall variant must be the
		# 4 x 4.15 x 1 module, tests/wall_kits_smoke.gd): not drawn until refitted (tools/blender/fit_box.py) or removed from the pack. The
		# weathered panel was refitted to 4 m (FIX.587) and is numenorean_ruined's.
		"kept": ["numenorean/wall-pilaster", "numenorean/wall-arch-blind"],
		"pillar_parts": {"foot": "numenorean/pillar-foot", "shaft": "numenorean/pillar-shaft", "head": "numenorean/pillar-head"},
		"own_leaf": NUMENOREAN_LEAF,
	},
	# A dwarven hall gone to ruin (STATE_KITS): the same pieces, its wall's variants the two broken walls with their
	# fallen blocks, which MapRoomView.vary_wall() takes for a third of a run; some of its doorways the cracked one and
	# some of its end piers the broken one. A hall that is kept has none.
	"dwarven_ruined": {
		"dir": "dwarven", "base": "worked", "own_colour": true, "leaf": "stone", "gate_clear": Vector3(0.72, 2.75, 0.7),
		"files": {"wall": "dwarven/wall", "wall_half": "dwarven/wall-half", "wall_detail": "dwarven/wall-ruined",
			"corner": "dwarven/corner", "gate": "dwarven/gate", "pillar": "dwarven/pillar"},
		"variants": {"wall_detail": ["dwarven/wall-ruined", "dwarven/wall-ruined-b"],
			"gate": ["dwarven/gate", "dwarven/gate-ruined"], "corner": ["dwarven/corner", "dwarven/corner", "dwarven/corner-broken"]},
		"pillar_parts": {"foot": "dwarven/pillar-foot", "shaft": "dwarven/pillar-shaft", "head": "dwarven/pillar-head"},
		"own_leaf": DWARVEN_LEAF, "named_leaves": DWARVEN_LEAVES, "course": {"wall": "dwarven/wall-course", "wall_half": "dwarven/wall-half-course"},
	},
	# A dwarven hall orcs hold (STATE_KITS; docs/current/assets-and-models.md, "Semantic kits" and the user, 2026-10-08: "More defiled ones"): the
	# wall daubed with the Red Eye, and for a third of a run one of three more spoiled walls (a frieze hacked away under
	# scrawls, a niche with its statue smashed and skulls spiked over it, soot with iron rings and chains); half its
	# doorways the daubed one with a skull on a spike at each jamb, and in half its halls the pillars wound with chain
	# and skulls (`pillar`'s variants, by the room: TerrainDressing.build_cave_details()). A door named for iron is the
	# orcs' own leaf of black plates ("Red Eye painted on the irondoor", The Trolls' Door).
	"dwarven_defiled": {
		"dir": "dwarven_defiled", "base": "worked", "own_colour": true, "leaf": "stone", "gate_clear": Vector3(0.72, 2.75, 0.7),
		"files": {"wall": "dwarven_defiled/wall", "wall_half": "dwarven_defiled/wall-half", "wall_detail": "dwarven_defiled/wall-frieze",
			"corner": "dwarven/corner", "gate": "dwarven/gate", "pillar": "dwarven/pillar"},
		"variants": {"wall_detail": ["dwarven_defiled/wall-frieze", "dwarven_defiled/wall-niche", "dwarven_defiled/wall-chains"],
			"gate": ["dwarven/gate", "dwarven_defiled/gate"], "pillar": ["dwarven/pillar", "dwarven_defiled/pillar"]},
		"own_leaf": DWARVEN_LEAF, "named_leaves": DEFILED_LEAVES, "outside": "dwarven", "course": {"wall": "dwarven/wall-course", "wall_half": "dwarven/wall-half-course"},
		# Half its halls' pillars the dwarven one, half the one wound with chain (`variants`), each in its own parts.
		"pillar_parts": {"foot": "dwarven/pillar-foot", "shaft": "dwarven/pillar-shaft", "head": "dwarven/pillar-head"},
		"pillar_parts_of": {"dwarven_defiled/pillar": {"foot": "dwarven_defiled/pillar-foot", "shaft": "dwarven_defiled/pillar-shaft", "head": "dwarven_defiled/pillar-head"}},
	},
	# What orcs hewed themselves (docs/current/assets-and-models.md, "Semantic kits"; made 2026-10-08): a tunnel wall hacked out of the
	# rock in big rough facets, now and then one daubed with the Red Eye under three skulls on spikes or one shored with
	# crooked timbers; a hole smashed through the rock and propped with two timbers under a slab as its doorway, the same
	# on both faces, its opening the dwarven doorway's so that the one orc leaf hangs in both. It stands in for the cave
	# kit's boulders (`base` natural) in the rooms the readings say orcs built, and keeps its own colours: the daubed
	# red would grey under a region's palette.
	"orcish": {
		"dir": "orcish", "base": "natural", "own_colour": true, "leaf": "base", "gate_clear": Vector3(0.72, 2.75, 0.7),
		"files": ORCISH_FILES, "variants": ORCISH_VARIANTS, "pillar_parts": ORCISH_PILLAR, "course": {"wall": "orcish/wall-course", "wall_half": "orcish/wall-half-course"}, "bare_outside": true, "tint": ORCISH_TINT, "detail_share": 0.25, "own_leaf": ORCISH_LEAF, "named_leaves": ORCISH_LEAVES,
	},
	# The same pieces where the room's own words make its walls hewn rock, which is worked stone (MaterialRule
	# FAMILY_OF_WALLS): the rooms said in so many words to be hacked out are the ones the natural kit would miss
	# (MASONRY_KITS).
	"orcish_hewn": {
		"dir": "orcish", "base": "worked", "own_colour": true, "leaf": "base", "gate_clear": Vector3(0.72, 2.75, 0.7),
		"files": ORCISH_FILES, "variants": ORCISH_VARIANTS, "pillar_parts": ORCISH_PILLAR, "course": {"wall": "orcish/wall-course", "wall_half": "orcish/wall-half-course"}, "bare_outside": true, "tint": ORCISH_TINT, "detail_share": 0.25, "own_leaf": ORCISH_LEAF, "named_leaves": ORCISH_LEAVES,
	},
	# The towns of Men (docs/current/assets-and-models.md, "Semantic kits"; made 2026-10-08): grey-brown fieldstone in uneven courses in place
	# of the dungeon kit's blank slab, a round arch, a round-topped plank door with iron straps. The kit of the culture
	# `mannish` (CULTURE_KITS; until 2026-11-12 worn only in Bree-land), through the region's
	# texture's own muted colours (`own_colour`: Bree-land's palette at 0.2 saturation would grey the stone).
	"mannish": {
		"dir": "mannish", "base": "worked", "own_colour": true, "leaf": "base", "gate_clear": Vector3(1.34, 3.42, 0.7),
		"files": {"wall": "mannish/wall", "wall_half": "mannish/wall-half", "wall_detail": "mannish/wall-buttress",
			"corner": "mannish/corner", "gate": "mannish/gate"},
		"course": {"wall": "mannish/wall-course", "wall_half": "mannish/wall-half-course"},
		"pillar_parts": {"foot": "mannish/pillar-foot", "shaft": "mannish/pillar-shaft", "head": "mannish/pillar-head"},
		"detail_share": 0.15, "variants": {"wall_detail": ["mannish/wall-buttress"]},
		"own_leaf": MANNISH_LEAF, "named_leaves": MANNISH_LEAVES,
	},
	# An open way through an elven side, with no door, is the same archway with nothing hung in it (`gate_open`,
	# MapRoomView.open_arch_kit(), TODO MAPEDIT.15): a DOOR hangs the pair, an open way none.
	# The elven doorway is the open archway with the kit's own pair of leaves hung in it (2026-10-08; until then the
	# doorway modelled with its doors shut, swapped for the open one when the door opened: that model is `kept`,
	# installed and drawn by nothing).
	"elven": {
		"dir": "elven", "base": "worked", "own_colour": true, "leaf": "none", "beside_roof": "elven_house",
		"gate_clear": Vector3(0.85, 3.6, 0.7),
		"files": {"wall": "elven/wall", "wall_half": "elven/wall-half", "wall_detail": "elven/wall", "corner": "elven/corner",
			"gate": "elven/gate-open", "gate_open": "elven/gate-open"},
		"kept": ["elven/gate"], "course": {"wall": "elven/wall-course", "wall_half": "elven/wall-half-course"},
		"pillar_parts": {"foot": "elven/pillar-foot", "shaft": "elven/pillar-shaft", "head": "elven/pillar-head"},
		"own_leaf": ELVEN_LEAF,
	},
	# A house's wall: the plain panel, and the panel with a window as its variant (a window every 4 m until 2026-10-08).
	"elven_house": {
		"dir": "elven_house", "base": "worked", "own_colour": true, "leaf": "none", "gate_clear": Vector3(0.85, 3.6, 0.7),
		"files": {"wall": "elven_house/wall-plain", "wall_half": "elven_house/wall-half", "wall_detail": "elven_house/wall",
			"gate": "elven/gate-open", "gate_open": "elven/gate-open"},
		"own_leaf": ELVEN_LEAF, "pillar_parts": {"foot": "elven/pillar-foot", "shaft": "elven/pillar-shaft", "head": "elven/pillar-head"},
	},
	# The elven town wall and house wall gone to ruin (FEAT.318 step 2, STATE_KITS; bake/side_kits.py RUINED_KITS for a room the desolation record
	# calls ruined): the whole run broken, its plain wall the broken panel and its variants the other broken ones (the plain wall is never listed
	# as a variant: a file under two names is told as whichever was asked first). Variant choice, no mesh cutting. The panels and the cracked
	# arch came from Meshy a few per cent off the module and were refitted to it across (tools/blender/fit_box.py, FIX.587); `wall-half-ruined`
	# is a whole panel broken down on one half, a variant, so the half-width piece is the elven one; the broken column stump is `kept`: a
	# shaft stood on itself must meet itself, and a stump tapers to its broken top.
	"elven_ruined": {
		"dir": "elven_ruined", "base": "worked", "own_colour": true, "leaf": "none", "beside_roof": "elven_house_ruined",
		"gate_clear": Vector3(0.85, 3.6, 0.7),
		"files": {"wall": "elven_ruined/wall", "wall_half": "elven/wall-half", "wall_detail": "elven_ruined/wall-b",
			"corner": "elven_ruined/corner", "gate": "elven_ruined/gate", "gate_open": "elven_ruined/gate"},
		"variants": {"wall_detail": ["elven_ruined/wall-b", "elven_ruined/wall-half-ruined"]},
		"kept": ["elven_ruined/pillar-stump"],
		"pillar_parts": {"foot": "elven/pillar-foot", "shaft": "elven/pillar-shaft", "head": "elven/pillar-head"},
		"own_leaf": ELVEN_LEAF,
	},
	"elven_house_ruined": {
		"dir": "elven_house_ruined", "base": "worked", "own_colour": true, "leaf": "none", "gate_clear": Vector3(0.85, 3.6, 0.7),
		"files": {"wall": "elven_house_ruined/wall-ruined", "wall_half": "elven_house/wall-half", "wall_detail": "elven_house_ruined/wall-window-empty",
			"gate": "elven/gate-open", "gate_open": "elven/gate-open"},
		"variants": {"wall_detail": ["elven_house_ruined/wall-window-empty"]},
		"own_leaf": ELVEN_LEAF, "pillar_parts": {"foot": "elven/pillar-foot", "shaft": "elven/pillar-shaft", "head": "elven/pillar-head"},
	},
	# The Numenorean ashlar wall gone to ruin: the desolation models' ruined run (FEAT.318; a file of the props pack, named from assets/wallkits
	# as DESOLATION's, moved back onto the boundary by FIX.587), the weathered panel among it (refitted to 4 m); the whole kit's doorway with its
	# pair of leaves, its corner and its column (5e6b701fe).
	"numenorean_ruined": {
		"dir": "numenorean", "base": "worked", "own_colour": true, "leaf": "stone", "gate_clear": Vector3(0.78, 2.54, 0.7),
		"files": {"wall": DESOLATION + "Ruin_Wall_Numenorean_Run", "wall_half": "numenorean/wall-half", "wall_detail": "numenorean/wall-weathered",
			"gate": "numenorean/gate", "corner": "numenorean/corner"},
		"variants": {"wall_detail": ["numenorean/wall-weathered"]},
		"pillar_parts": {"foot": "numenorean/pillar-foot", "shaft": "numenorean/pillar-shaft", "head": "numenorean/pillar-head"},
		"own_leaf": NUMENOREAN_LEAF,
	},
	# The towns of Men gone to ruin (FEAT.318): the desolation models fitted to the mannish kit's boxes (the run moved back onto the boundary,
	# FIX.587), the run with its broken top for every wall and the ruined doorway for the gate. A way through it with no door hangs nothing in
	# the empty opening; a door of the map (one that opens and shuts) hangs the mannish plank door, or the iron gate by its name, as every kit
	# hangs a leaf a way's door can swing (FIX.587). Their corner (two broken arms, 4.4 m each) is not the kit's corner pier: the mannish pier
	# stands; the breach (standing ends, rubble between) is no wall of a closed side.
	"mannish_ruined": {
		"dir": "mannish", "base": "worked", "own_colour": true, "leaf": "base", "gate_clear": Vector3(1.34, 3.42, 0.7),
		"files": {"wall": DESOLATION + "Ruin_Wall_Mannish_Run", "wall_half": "mannish/wall-half", "wall_detail": DESOLATION + "Ruin_Wall_Mannish_Run",
			"corner": "mannish/corner", "gate": DESOLATION + "Ruin_Doorway_Mannish"},
		"pillar_parts": {"foot": "mannish/pillar-foot", "shaft": "mannish/pillar-shaft", "head": "mannish/pillar-head"},
		"own_leaf": MANNISH_LEAF, "named_leaves": MANNISH_LEAVES,
	},
	# Rock cut by hand (`masonry: hewn`, the place readings; 2026-10-09): one flat face of rock with close slanting
	# rows of chisel marks, in neutral grey that takes the place's own rock colour (no `own_colour`), in place of the
	# cave kit's moulded boulders, which on a hewn room's straight wall read as "a row of bottle shapes". As deep as the
	# cave kit's wall, so a room's corners close without a post. Worn by a hewn room no culture's kit dresses
	# (hewn_kit(), MapOverlay.resolve()).
	"cut_rock": {
		"dir": "hewn", "base": "natural", "leaf": "base",
		"files": {"wall": "hewn/wall", "wall_half": "hewn/wall-half", "wall_detail": "hewn/wall"},
	},
	# The same where dwarves cut it: now and then a wall with one level band chiselled along it at chest height.
	"dwarven_cut": {
		"dir": "hewn", "base": "natural", "leaf": "base",
		"files": {"wall": "hewn/wall", "wall_half": "hewn/wall-half", "wall_detail": "hewn/wall-band"},
		"variants": {"wall_detail": ["hewn/wall-band"]}, "detail_share": 0.3,
	},
}

## The kit a culture builds in under the open sky, and the one it takes under a roof or rock where that is another.
## Men's stone walls (2026-11-12, the user: "if there is a strong indication of room or ruins or building origins, use the proper kit"):
## every people of Men whose walls have no kit of their own takes the mannish one (the Dunlendings; Bree-folk, hillmen, woodmen,
## Beorning and Rohirrim are `mannish` in the readings' culture). No kit yet for the hobbits, the trolls or the Silvan elves.
const CULTURE_KITS: Dictionary = {"dwarven": "dwarven", "elven": "elven", "numenorean": "numenorean", "orcish": "orcish",
	"mannish": "mannish", "dunlending": "mannish"}
## The kit a culture's kit is in the other masonry, kit -> masonry -> kit, worn only where the room's own words name
## walls of HEWN_WALLS: orcs' rock said to be hewn is worked stone, and takes the same hacked pieces.
const MASONRY_KITS: Dictionary = {"orcish": {"worked": "orcish_hewn"}}
const HEWN_WALLS: Array[String] = ["hewn_rock"]
## The walls a kit of natural rock never dresses: rock nobody cut, whoever built the room's floor or its door (the
## readings keep a culture for a cave with one built thing in it).
const UNCUT_WALLS: Array[String] = ["living_rock"]
## Numenorean houses under a roof are plain dressed stone (no kit): the town wall's ashlar is for the street.
## FIX.793 S2a (decided by Fable 2026-12-02): a roofed Numenorean room wears its own kit, plain ashlar under a roof (its wall_detail is its plain
## wall); the "" it had here was drawn as the dungeon kit's slabs (MAPEDIT.1317, 3926: "why are this walls used in thie internals of this city?").
const ROOFED_KITS: Dictionary = {"elven": "elven_house", "elven_ruined": "elven_house_ruined"}
## FIX.793 S2a (decided by Fable 2026-12-02, <storage>/decisions/fable-2026-12-02-indoor-walls.md): what a roofed worked room whose words state
## no walls wears where its builders have no kit (built_of()): hobbits and silvan elves the timber look, trolls the rough stone look (a
## stand-in: the troll kit is FEAT.242's), anyone else, or nobody, the mannish kit (the stone walls of Men). The dungeon kit only where a
## place states it: its space's `walls` "dungeon" (OverlaySchema.SPACE_WALLS; the Coordinator, 2026-12-02: the dungeons of Tharbad, the
## troll caves, Dol Guldur, a prison cell). FIX.793 S2b (the Coordinator's decision, 2026-12-02, <storage>/decisions/
## coordinator-2026-12-02-open-air-walls.md): the same table under the open sky (a house's outside, a stone wall of the open land), the
## mannish kit unroofed.
const INDOOR_LOOKS: Dictionary = {"hobbit": "timber", "silvan": "timber", "trollish": "rough"}
const INDOOR_KIT: String = "mannish"
## The kit a state turns a kit into: what orcs have spoiled, and what has gone to ruin (ruined, abandoned or neglected:
## broken walls among the whole ones; worn and forgotten places stand whole).
const STATE_KITS: Dictionary = {"defiled": {"dwarven": "dwarven_defiled"},
	"ruined": {"dwarven": "dwarven_ruined", "elven": "elven_ruined", "numenorean": "numenorean_ruined", "mannish": "mannish_ruined"},
	"abandoned": {"dwarven": "dwarven_ruined"}, "neglected": {"dwarven": "dwarven_ruined"}}

## The terrains with a roof or rock over them whatever else is said (MMapper's own): a first cut of "roofed".
const COVERED_TERRAINS: Array[String] = ["INDOORS", "TUNNEL", "CAVERN"]

static func has(kit: String) -> bool:
	return KITS.has(kit)

## The family whose pieces `kit` replaces, or "" for no kit.
static func base(kit: String) -> String:
	return str((KITS.get(kit, {}) as Dictionary).get("base", ""))

## FIX.793 S1: whether a kit's file is a WHOLE wall (a model carved all round, as deep as the wall: the desolation models' ruined runs), not a
## panel carved on one face that the bake lays back to back with the other face's. A whole file stands once in a slot, at its own depth.
static func whole_file(file: String) -> bool:
	return file.begins_with(DESOLATION)

## Whether `kit` has a piece of its own for `piece` (a CaveKit piece name).
static func has_piece(kit: String, piece: String) -> bool:
	return ((KITS.get(kit, {}) as Dictionary).get("files", {}) as Dictionary).has(piece)

## The file of `kit`'s piece, or "" where it has none and the base's stands.
static func path_of(kit: String, piece: String) -> String:
	var file: String = str(((KITS.get(kit, {}) as Dictionary).get("files", {}) as Dictionary).get(piece, ""))
	return "" if file.is_empty() else ROOT % file

## The tint a piece of `kit` that keeps its own colours is drawn in: white, its texture as it is, or the kit's `tint`
## (the orcs' rock: its models were brightened to be read in Blender and stood almost white in the game beside the
## dark props of a cave; the user, 2026-10-08: "hacked out of dark rock").
static func tint_of(kit: String) -> Color:
	var given: Variant = (KITS.get(kit, {}) as Dictionary).get("tint")
	return given if given is Color else OWN_COLOUR

## The kit of a wall's OUTER face, the one that looks out of a room wearing `kit` where no room stands across the
## side (RoomMaterials.dress_walls()): the kit's own (a town's wall is the town's from the land outside too), or the
## kit its `outside` names. What orcs daubed is daubed on the faces they look at (the user, 2026-10-08: "the walls have
## sauron eyes on both sides, even if the wall is facing outside (cave side)"): a defiled hall's outer face is the
## dwarven wall as it was cut.
static func outside_kit(kit: String) -> String:
	return str((KITS.get(kit, {}) as Dictionary).get("outside", kit))

## Whether `kit`'s outer face (outside_kit()) is its plain wall and never one of its variants (`bare_outside`): the
## orcs' Red Eye wall and the shored one stand only on a face that looks into an orcs' room.
static func bare_outside(kit: String) -> bool:
	return bool((KITS.get(kit, {}) as Dictionary).get("bare_outside", false))

## A pillar in three parts (2026-10-09; tools/blender/pillar_parts.py): its foot, a slice of its shaft that is stood on
## itself as often as the height wants, and its head, so that a column under a hall risen to 17 is not the 4.2 file
## stretched fourfold, its foot block a tall box. By kit (`pillar_parts`: {"foot", "shaft", "head"}, files under
## assets/wallkits), and by wall look for the looks that are no kit's (a timber hall's post).
const LOOK_PILLARS: Dictionary = {"timber": {"foot": "timber/post-foot", "shaft": "timber/post-shaft", "head": "timber/post-head"}}
const PILLAR_PARTS: Array[String] = ["foot", "shaft", "head"]

## The three files of `kit`'s pillar in parts (res:// paths, in PILLAR_PARTS' order), or none. `key` names the room
## where the kit's pillar is one of several (variant()): the parts of the one that stands there (`pillar_parts_of`).
static func pillar_parts(kit: String, key: String = "") -> PackedStringArray:
	var row: Dictionary = KITS.get(kit, {})
	var varied: String = variant(kit, "pillar", key)
	if not varied.is_empty() and (row.get("pillar_parts_of", {}) as Dictionary).has(varied):
		return parts_from(row["pillar_parts_of"][varied])
	return parts_from(row.get("pillar_parts"))

## The same for a wall look that is no kit's (LOOK_PILLARS).
static func look_pillar_parts(look: String) -> PackedStringArray:
	return parts_from(LOOK_PILLARS.get(look))

static func parts_from(entry: Variant) -> PackedStringArray:
	var found: PackedStringArray = []
	if entry is Dictionary:
		for part: String in PILLAR_PARTS:
			if str((entry as Dictionary).get(part, "")).is_empty():
				return PackedStringArray()
			found.append(ROOT % str(entry[part]))
	return found

## The file of `kit`'s plain upper course for `piece` ("wall" or "wall_half"), a res:// path, or "": what a wall raised
## with its ceiling is carried up in (RoomSides.raise_walls(), `course`), where the wall's own piece would repeat its
## footing, its cornice or its band up the wall and read as storeys. Made from the wall itself: a plain level slice
## of it laid on the wall's height (tools/blender/wall_course.py).
static func course_of(kit: String, piece: String) -> String:
	var file: String = str(((KITS.get(kit, {}) as Dictionary).get("course", {}) as Dictionary).get(piece, ""))
	return "" if file.is_empty() else ROOT % file

## Whether `kit`'s pieces keep their own colours.
static func own_colour(kit: String) -> bool:
	return bool((KITS.get(kit, {}) as Dictionary).get("own_colour", false))

## Whether a leaf hangs in `kit`'s doorway, its own or the base family's ("" is the family's own doorway: it does).
static func hangs_leaf(kit: String) -> bool:
	return leaf_of(kit) != null or str((KITS.get(kit, {}) as Dictionary).get("leaf", "base")) != "none"

## A kit's own door leaf (KITS `own_leaf`), typed.
class Leaf extends RefCounted:
	## Its file, a res:// path.
	var path: String = ""
	## Its native size as modelled, W x H x D in metres: one leaf's, of a pair too.
	var size: Vector3 = Vector3.ZERO
	## Two leaves meeting in the middle, the left one the model mirrored.
	var pair: bool = false

## The gates of the wall looks that are no kit's (MaterialRule.LOOK_OF_WALLS; WallPieces builds their walls): by look,
## the door names that hang it (`has`, as a kit's `named_leaves`) and the leaf. A timber wall's gate is the wooden pair.
## `plain`: a door whose name says no material of its own, or says wood (empty, "door", "oakdoor"; not a stonedoor or an
## irongate: MapPresentation.material_door()) hangs it too, so that a timber wall's doorway is a timber frame and a plank leaf, never
## the dungeon kit's stone arch (FEAT.144 T1b-1).
const LOOK_LEAVES: Dictionary = {"timber": {"has": ["gate"], "plain": true, "leaf": TIMBER_GATE_LEAF}}

## The gate a door called `name` hangs in a wall of `look` (LOOK_LEAVES), or null.
static func look_leaf(look: String, name: String) -> Leaf:
	var row: Dictionary = LOOK_LEAVES.get(look, {})
	var said: String = name.to_lower()
	for word: Variant in row.get("has", []):
		if said.contains(str(word)):
			return leaf_from(row.get("leaf"))
	if bool(row.get("plain", false)) and (said.is_empty() or not MapPresentation.material_door(said) or wooden_name(said)):
		return leaf_from(row.get("leaf"))
	return null

## Whether a door's (lowercase) name says wood: a woodendoor, an oakgate.
static func wooden_name(said: String) -> bool:
	return said.begins_with("wood") or said.begins_with("oak") or said.begins_with("pine")

## The leaf an `own_leaf` entry describes, or null for none or one that is not whole (a file and a size).
static func leaf_from(entry: Variant) -> Leaf:
	if not entry is Dictionary:
		return null
	var given: Dictionary = entry
	var file: String = str(given.get("file", ""))
	var native: Variant = given.get("size")
	if file.is_empty() or not native is Vector3:
		return null
	var size: Vector3 = native
	if size.x <= 0.0 or size.y <= 0.0 or size.z <= 0.0:
		return null
	var leaf := Leaf.new()
	leaf.path = ROOT % file
	leaf.size = size
	leaf.pair = bool(given.get("pair", false))
	return leaf

## `kit`'s own door leaf, or null where it has none and the base family's shared leaf is hung, stretched to the opening
## (RoomDoors.hang_kit_leaf(); the fallback TODO A.13 removes once every kit has its own). `name` is the door's name as
## MUME gives it: the first of the kit's `named_leaves` one of whose `has` words it holds is that door's leaf (an
## entry with no file of its own is the kit's `own_leaf`: a stonedoor stays stone though "door" is in its name), and a
## door with no name, or none of the words, is the kit's `own_leaf`.
static func leaf_of(kit: String, name: String = "") -> Leaf:
	var row: Dictionary = KITS.get(kit, {})
	var said: String = name.to_lower()
	if not said.is_empty():
		for entry: Variant in row.get("named_leaves", []):
			for word: Variant in (entry as Dictionary).get("has", []):
				if said.contains(str(word)):
					var named: Leaf = leaf_from(entry)
					return named if named != null else leaf_from(row.get("own_leaf"))
	return leaf_from(row.get("own_leaf"))

## What variant() answers for a wall's variant that stands as the kit's plain wall instead (its `detail_share`).
const PLAIN: String = "wall"
## The share of a run's walls MapRoomView.vary_wall() makes the variant (its own number, said here to divide by).
const VARIED_SHARE: float = 0.35

## The files `kit` may draw `piece` with where it has several (its `variants`), or none.
static func variants_of(kit: String, piece: String) -> Array:
	return ((KITS.get(kit, {}) as Dictionary).get("variants", {}) as Dictionary).get(piece, [])

## Which of `kit`'s variants of `piece` stands at `key`: a file under assets/wallkits (without the extension), "" where
## the kit has one file for the piece (its `files`), or PLAIN where a wall's variant stands as the plain wall.
## `key` says where: for a wall MapRoomView.vary_wall()'s seed, "<edge>:<the way the face looks>:<its place along the
## side>", which both rooms sharing the side build alike; for any other piece whatever names its place. The same key
## gives the same file in every run. A wall's variants follow one another along a side (the place along it, in wall
## lengths, steps through the list from a start the edge and the face give), so two walls side by side never show the
## same one; and of the walls vary_wall() varied only `detail_share` of all walls keep a variant (a kept hall has a
## half-column now and then, not on every third panel), the rest standing plain.
static func variant(kit: String, piece: String, key: String) -> String:
	var files: Array = variants_of(kit, piece)
	if files.is_empty() or key.is_empty():
		return ""
	if piece != "wall_detail":
		return str(files[mixed(key) % files.size()])
	var share: float = float((KITS.get(kit, {}) as Dictionary).get("detail_share", VARIED_SHARE))
	if float(mixed(key + ":share") % 1000) >= 1000.0 * share / VARIED_SHARE:
		return PLAIN
	var cut: int = key.rfind(":")
	var along: int = floori(float(key.substr(cut + 1)) / 4.0) if cut >= 0 else 0
	return str(files[posmod(mixed(key.left(maxi(cut, 0))) + along, files.size())])

## A string's hash, stirred: String.hash() is a sum of powers of 33, so by itself its remainder by 3 is its last
## letter's alone, and every key ending alike would take the same one of three files.
static func mixed(text: String) -> int:
	var stirred: int = (text.hash() * 2654435761) & 0xffffffff
	return (stirred ^ (stirred >> 15)) & 0x7fffffff

## Whether the leaf hung in `kit`'s doorway is drawn in the grey of stone whatever the door is called.
static func stone_leaf(kit: String) -> bool:
	return str((KITS.get(kit, {}) as Dictionary).get("leaf", "base")) == "stone"

## The clear opening of `kit`'s doorway piece for the leaf hung in it, or `otherwise` (the base's, CaveKit.clear_of()).
static func gate_clear(kit: String, otherwise: Vector3) -> Vector3:
	var found: Variant = (KITS.get(kit, {}) as Dictionary).get("gate_clear")
	return found if found is Vector3 and has_piece(kit, "gate") else otherwise

## Who built a room: its own `materials.culture` (the readings) over its region's `culture`, or "".
static func culture_of(materials: Variant, region_culture: String) -> String:
	var own: String = str((materials as Dictionary).get("culture", "")) if materials is Dictionary else ""
	return own if not own.is_empty() else region_culture

## Whether a roof or rock is over a room, as far as its terrain and its resolved patch say without the sky rule
## (RoomSky reads the layout and the rooms round it; MapOverlay.resolve() must not): a covered terrain, a stated `sky`
## other than open, or a stated `building`. What resolve() can know. Where a room is drawn its sky is known
## (MapRoomView.sky; RoomMaterials.wearing_of() for the rooms beside it), and a room this takes for open that stands
## under a roof all the same -- a shop of the Grey Havens, which the map calls CITY as it does the street -- takes
## its kit's roofed one there (under_roof()).
static func roofed(terrain: String, patch: Dictionary) -> bool:
	# A `look_sky` is the look's own (TODO B.6 P3b): the wall kit is the look, so it wins over a stated `sky`.
	if patch.has("look_sky"):
		return str(patch["look_sky"]) != "open"
	if patch.has("sky"):
		return str(patch["sky"]) != "open"
	return terrain in COVERED_TERRAINS or bool(patch.get("building", false))

## The kit a room wearing `kit` wears under a roof or rock: the roofed kit of its culture where it has one.
static func under_roof(kit: String) -> String:
	return str(ROOFED_KITS.get(kit, kit))

## FIX.793 S2a/S2b: the [kit, look] a worked room wears where neither its kit nor its look is said (KitFace.room_kit(): kit_for() gave ""
## and the room states no wall look), `roofed` or under the open sky: the dungeon kit's ["", ""] where its place states `walls` "dungeon"
## (`stated`), else its builders' look (INDOOR_LOOKS), else the mannish kit (its roofed one under a roof); "" only where stated (T2: no worked
## face falls to the dungeon kit unsaid).
static func built_of(culture: String, roofed: bool, stated: String = "") -> Array[String]:
	if stated == "dungeon":
		return ["", ""]
	if INDOOR_LOOKS.has(culture):
		return ["", str(INDOOR_LOOKS[culture])]
	return [under_roof(INDOOR_KIT) if roofed else INDOOR_KIT, ""]

## The kit a room wears, or "": by who built it (`culture`: culture_of()), how it has fared (`state`, the readings'
## `materials.state`), its `masonry`, whether it is `roofed`, and the look its walls are drawn in where that is not the
## kit's (`look`: MaterialRule.wall_look()), and what its own words say its walls are (`walls`: `materials.walls`).
##
##   masonry not the kit's base (a dwarven cave), or a wall look of its own  ""
##   orcish, natural rock (but walls of living rock, which nobody cut)    orcish
##   orcish, worked stone whose walls are said to be hewn rock            orcish_hewn
##   dwarven                                                              dwarven
##   dwarven, ruined, abandoned or neglected                              dwarven_ruined
##   dwarven, defiled                                                     dwarven_defiled
##   elven, under the open sky                                            elven
##   elven, roofed                                                        elven_house
##   numenorean, under the open sky                                       numenorean
##   numenorean, roofed                                                   "" (plain dressed stone)
##   mannish or dunlending                                                mannish (no state variant: a ruin is the whole kit)
##   anything else (silvan, hobbit, trollish ...)                         ""
##
## Silvan is left out: the pieces are the pale carved stone of the Havens and Rivendell, not the Wood-elves' halls.
static func kit_for(culture: String, state: String, masonry: String, is_roofed: bool, look: String = "", walls: String = "") -> String:
	var kit: String = str(CULTURE_KITS.get(culture, ""))
	if kit.is_empty() or not look.is_empty():
		return ""
	if base(kit) != masonry:
		kit = str((MASONRY_KITS.get(kit, {}) as Dictionary).get(masonry, "")) if walls in HEWN_WALLS else ""
		if kit.is_empty():
			return ""
	elif base(kit) == "natural" and walls in UNCUT_WALLS:
		return ""
	kit = str((STATE_KITS.get(state, {}) as Dictionary).get(kit, kit))
	return under_roof(kit) if is_roofed else kit

## The wall kit follows the PLACE KIND, not only the region (the user, 2026-10-17, of the Orchard 110445 and its farm: "This
## prominent elven walls in the countryside look silly"): a rural place -- a farm, an orchard, a pasture, a paddock, a
## meadow, a croft, a vineyard, a barnyard --, which is a country room (not a street or a building), wears the stone walls of
## Men (the mannish kit: fieldstone in uneven courses), never a town's or a hall's carved kit (elven, dwarven), which are
## for elven built places and dwarven halls.
const RURAL_WORDS: Array[String] = ["orchard", "farm", "farms", "farmyard", "farmstead", "pasture", "paddock", "meadow", "croft",
	"vineyard", "barnyard", "sheepfold"]
const COUNTRY_TERRAINS: Array[String] = ["FIELD", "BRUSH", "FOREST", "HILLS"]
const TOWN_CARVED_KITS: Array[String] = ["elven", "elven_house", "elven_ruined", "elven_house_ruined", "numenorean", "numenorean_ruined", "dwarven", "dwarven_ruined", "dwarven_defiled", "dwarven_cut"]

## Whether a room of this name and terrain is a rural place.
static func rural(name: String, terrain: String) -> bool:
	if not terrain in COUNTRY_TERRAINS:
		return false
	for word: String in name.to_lower().replace("-", " ").replace("'", " ").split(" ", false):
		if word in RURAL_WORDS:
			return true
	return false

## `kit` for a room of the place kind rural(): a town's or a hall's carved kit becomes the stone walls of Men.
static func rural_kit(kit: String, name: String, terrain: String) -> String:
	if kit in TOWN_CARVED_KITS and rural(name, terrain):
		return "mannish"
	return kit

## The kit a hewn room wears where no culture's kit dresses it (`masonry: hewn`, MapOverlay.resolve()): by its
## builders (HEWN_KITS), or the plain cut rock.
const HEWN_KITS: Dictionary = {"": "cut_rock", "dwarven": "dwarven_cut"}
static func hewn_kit(culture: String) -> String:
	return str(HEWN_KITS.get(culture, HEWN_KITS[""]))

## The kit a wall's face is drawn in: the face looks into a room wearing `own`, and the room on the other side of the
## wall is roofed or not. Both rooms sharing a side build the same pair of faces (RoomMaterials), so this is asked the
## same from either.
static func face_kit(own: String, across_roofed: bool) -> String:
	var instead: String = str((KITS.get(own, {}) as Dictionary).get("beside_roof", ""))
	return instead if across_roofed and not instead.is_empty() else own

## The kit of what stands in a side between two rooms and belongs to both, its doorway and its end posts: `a` and `b`
## are the two rooms' kits, `a_roofed` and `b_roofed` whether each is roofed. The same whichever room asks.
static func side_kit(a: String, a_roofed: bool, b: String, b_roofed: bool) -> String:
	var first: String = face_kit(a, b_roofed)
	var second: String = face_kit(b, a_roofed)
	if first.is_empty() or second.is_empty():
		return first + second
	return first if first < second else second
