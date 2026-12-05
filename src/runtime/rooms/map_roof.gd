class_name MapRoof
extends Node3D

# The lid over a building.
#
# Everything else in the map renderer is open-topped, because the camera looks down at it
# and a roof would be all it ever saw. A street is the exception worth making: a city drawn
# as open rooms side by side is a floor plan, and what makes it a town is that most of it is
# somebody's house and you only see inside when you go in.
#
# So the lid comes off rather than never going on. It is hidden outright for the building
# the character is standing in, and fades -- the same way a wall between the camera and the
# room fades -- for any other that stands in the way.
#
# One ridge per building, running the long way, with a gable wherever the ridge reaches the
# edge of the footprint. Two interiors side by side that are separate buildings therefore
# get a gable each and read as neighbours; the rooms of one building get a continuous roof
# over all of them.

## Where the lid sits when nothing under it stands taller: the top of a wall, which the kit
## pieces put at just over four units. What a lid actually sits at is `base`, which is this
## or higher; see eave_height() and fit().
const BASE: float = 4.15
## How far a lid's eaves stay clear of the tallest thing built under them.
##
## The lid used to sit exactly on the wall tops, so the underside of its eaves and the tops
## of the walls were one plane and fought over every pixel of it, and the kit's arch over a
## doorway, which stands a quarter of a unit taller than the walls, came up through the
## eaves. A lid a little clear of both reads as sitting on the house rather than in it: from
## the side the eaves hide the gap, and from above there is nothing to see.
const CLEARANCE: float = 0.15
## The highest a lid is ever raised by what it finds under it. Past this whatever is in the
## way is not a wall, and a lid floating over it would read worse than the collision.
const MAX_BASE: float = 6.5
## Ridge height above that. A real pitch over a room sixteen units across would stand taller
## than the room is wide and hide the street behind it; this reads as a roof from above and
## still lets the next row of houses be seen.
const RISE: float = 4.2
## How far the eaves reach past the boundary of the building. Suppressed where the next cell
## is part of the same building, or two parallel ridges meet in a valley of overlapping
## geometry, and where MapBuildings.eave_reaches() says there is no room for one.
##
## Past the outer face of the wall, which stands about a unit out from the boundary: two
## rooms build a wall back to back, half each side. The eaves used to stop inside that, over
## the top of the wall, so they never overhung anything.
const EAVE: float = 1.3
## Where the board closing the eaves stands, out from the boundary: just outside the wall's
## outer face, and so clear of the arch over a doorway, which is less than a unit deep either
## side of it. See build_fascia().
const FASCIA_OUT: float = 1.12
## The shortest a gap between wall and lid has to be before a board is worth putting in it.
const FASCIA_MIN: float = 0.05

## What a roof is made of, once the pack's own colour has been taken out of it: thatch and
## weathered timber rather than the kit's mint tiles.
const ROOF_TINT := Color(0.80, 0.62, 0.47)
## How much of the pack's colour map survives. Lower than the world's default, because a
## roof is the one thing in the kit whose own colour is furthest from anything in this world.
const ROOF_SATURATION: float = 0.16

## What a roof is covered with, and how it is shaped: the colour the pack's roof is drawn in, the
## grain the palette shader lays over it (Palette.DETAIL_THATCH, _SHINGLES, _SLATE), and the
## range its ridge rises over the eaves. Thatch is pitched steepest, slate flattest. Every lid
## was the same smooth thatch at the same pitch, so a town from above was one roof repeated.
const COVERINGS: Dictionary = {
	"thatch": {"tint": Color(0.80, 0.62, 0.47), "detail": 2, "rise": Vector2(4.2, 4.8)},
	"shingles": {"tint": Color(0.64, 0.49, 0.41), "detail": 3, "rise": Vector2(3.9, 4.5)},
	"slate": {"tint": Color(0.55, 0.5, 0.54), "detail": 4, "rise": Vector2(3.6, 4.2)},
}
## How often each covering is chosen, [thatch, shingles, slate], by the map's area. Hobbits and
## the Bree-folk thatch, the Elves and the Dunedain lay slate, Rohan and Dunland thatch or
## shingle; anywhere else takes a mixture. A building of three rooms or more is more often
## shingled or slated: a hall is not thatched like a cottage.
const COVERING_WEIGHTS: Dictionary = {
	"the Shire": [7, 2, 1], "Bree": [6, 3, 1], "the Old Forest": [7, 2, 1], "the Barrow-downs": [6, 3, 1],
	"Rivendell": [0, 3, 7], "Ost-in-Edhil": [0, 2, 8], "the Grey Havens": [0, 3, 7], "Lorien": [0, 6, 4],
	"Fornost": [1, 3, 6], "Tharbad": [3, 4, 3], "Isengard": [0, 2, 8], "Rohan": [6, 4, 0],
	"Dunland": [7, 3, 0], "Moria": [0, 0, 10], "the Blue Mountains": [0, 0, 10],
}
const DEFAULT_WEIGHTS: Array = [4, 4, 2]
## How often a small thatched or shingled house has a chimney.
const CHIMNEY_CHANCE: float = 0.45

## The regions whose houses are the Elves' (the region keys of data/overlays/regions.json, as
## MapOverlay.region_of() gives them). Every lid there is
## "elven" (ELVEN): the user asked for the roofs of the elven lands to look like the pictures they
## approved (storage/openai-elven 1, 2, 6, 7) -- grey slate, steep, the eaves curving up at their
## edges, pale weathered wood along the gables and a slender spire at each gable's peak.
## The elven roofs are the rooms the Elves built (PlacePeople: the people step's record, whose chain ends in the culture of the regions
## and areas, data/overlays/regions.json: the Grey Havens, Rivendell, Lorien and Valinor). The list of their names that stood here went with the wall kits
## (2026-10-06), which read the same field.
const ELVEN_CULTURE: String = "elven"
## The kit cultures of the Elves' peoples (PlacePeople.KIT_CULTURES): the Silvan elves build under the same roofs (O1).
const ELVEN_CULTURES: Array[String] = ["elven", "silvan"]
## The elven covering, kept out of COVERINGS so that nothing choosing among those (TownModel) picks it:
## a cool grey-blue slate, muted, with the slate grain, pitched steeper than the Men's slate.
const ELVEN: Dictionary = {"tint": Color(0.95, 1.0, 1.12), "detail": 4, "rise": Vector2(4.6, 5.2)}
## A place of the elven lands whose words name its roofs other than the grey slate states which (`elven_roof`, a room's or its
## region's: OverlaySchema.ELVEN_ROOFS, MapOverlay.stated()); the lid keeps the elven shape, curve, gables and spires and takes this
## colour and grain. Rivendell's words, and the user's choice of 2026-11-29 ("White tile, wood on pavilions"): "a white tile roof"
## (111186 On a Graceful Bridge), "a darker wood roof" (105219 White Platform with a Pavilion), "a wooden roof" (111190). In such a
## place a lid over a pavilion, a platform or a balcony (elven_lid_look(): its rooms' names, PAVILION_NAMES) is of dark wood.
## Where a look has a kit of models (LID_KITS: Rivendell's roof kit), the lid is built from those pieces and only its pitch is read
## here; this colour and grain draw the elven geometry where the kit is not installed.
const ELVEN_LOOKS: Dictionary = {
	"white_tile": {"tint": Color(1.6, 1.6, 1.6), "detail": 4, "rise": Vector2(4.6, 5.2)},
	"dark_wood": {"tint": Color(0.6, 0.47, 0.37), "detail": 3, "rise": Vector2(4.6, 5.2)},
}
## The look of an elven place's pavilion lids, wherever the place states a roof of its own (ELVEN_LOOKS).
const PAVILION_LOOK: String = "dark_wood"

## The kits a lid is built from, piece by piece (build_kit_roof()), by the lid's look (lid_kit()): the town kit's pieces for the
## Men's coverings, and Rivendell's roof models for the looks its place states (FEAT.407, the user, 2026-11-29: "we need an improved
## roof kit"; data/props/meshy_kits/rivendell-roofs-1129.json). A look with no kit here (the elven slate) is built as geometry.
## Per slot -- `span` over a cell its building carries on from at both ends of the ridge, `end` where the ridge stops at one end,
## `single` where it stops at both -- the piece (NatureKit's name) and how it was modelled: `ridge` the axis its ridge runs along
## in its own frame ("x", the default, or "z"), `out` which way along that ridge its closed end faces (+1, -1; 0 or none: either),
## `ridge_share` the share of its height its ridge stands at (the rest a spire of its own, stretched with it), `lean` how far its
## eaves rise per unit along its ridge as modelled (taken out where it is placed, its ends kept upright), `alternate` turned about
## on every other cell so the ends of two leaning ones meet at one height. A kit's `own_colour`: drawn in its models' own
## textures, shaded lightly (KIT_SHADE) with `saturation` of their colour kept; else in the covering's colour and grain
## (covering_material()).
## The pavilion kit has no end model: its span closes the ridge's ends too, open like a pavilion's; a single cell takes its square.
const LID_KITS: Dictionary = {
	"town": {
		"span": {"piece": "roof_gable"},
		"end": {"piece": "roof_hip", "out": -1},
		"single": {"piece": "roof_pyramid"},
	},
	"white_tile": {
		"own_colour": true, "saturation": 0.35,
		"span": {"piece": "rv1129_roof_span"},
		"end": {"piece": "rv1129_roof_gable_end", "ridge": "z", "out": 1, "ridge_share": 0.66},
		"single": {"piece": "rv1129_roof_square", "ridge_share": 0.71},
	},
	"dark_wood": {
		"own_colour": true, "saturation": 0.7,
		"span": {"piece": "rv1129_pavilion_roof_span", "lean": 0.165, "alternate": true},
		"end": {"piece": "rv1129_pavilion_roof_span", "lean": 0.165, "alternate": true},
		"single": {"piece": "rv1129_pavilion_roof_square", "ridge_share": 0.73},
	},
}
## How far a kit drawn in its own colours is shaded toward the place's palette: a light touch. How much of its colour map
## survives is the kit's `saturation`: the white tile models came out of Meshy a warm tan, muted toward the white the
## user asked for; the pavilions' dark wood keeps its brown.
const KIT_SHADE: float = 0.2
## The elven slope's curve (elven_height()): how much of its fall is taken off the straight line in the
## middle (the slope steep under the ridge and easing out towards the eaves), and how far its eave edge
## turns up over the eave line where the eave reaches out.
const ELVEN_SAG: float = 0.6
const ELVEN_KICK: float = 0.4
## How many strips each elven slope is drawn in, eave to ridge.
const ELVEN_STEPS: int = 8
## Pale weathered wood for the boards along an elven gable and its spire, and the pale stone of the
## gable itself, both muted (sRGB).
const ELVEN_TRIM := Color(0.72, 0.67, 0.58)
const ELVEN_GABLE := Color(0.76, 0.74, 0.69)
## The board along an elven gable's edge: how far it hangs under the slope, how wide it lies on it and
## how far over it it stands.
const BARGE_DEPTH: float = 0.34
const BARGE_WIDTH: float = 0.42
const BARGE_LIFT: float = 0.05
## The spire at an elven gable's peak: a six-sided drum, its collar, and the spire on it.
const FINIAL_HEIGHT: float = 1.7
const FINIAL_RADIUS: float = 0.12
const FINIAL_COLLAR: float = 0.3
const FINIAL_COLLAR_RADIUS: float = 0.24

## Room ids under this lid, so the window can tell whether the character is inside.
var rooms: Array[String] = []
## The map cells of those rooms, in the same order.
var cells: Array[Vector3i] = []
## Those of them the lid is built over: not the ones a room standing right over them covers (build(), `capped`).
var covered_cells: Array[Vector3i] = []
## The rooms not the building's that stand over it where its named model stands anyway (build(), FIX.851): inside the model too (holds()).
var capped_by: Array[String] = []
## The meta of a lid whose named model stands under rooms not its own (capped_by), and of one whose model found no way out to face
## (FRONT_GUESSED, entrance()): what the drawn check reports (tests/entrance_models_smoke.gd drawn_checks()).
const CAPPED_BY: StringName = &"model_capped_by"
const FRONT_GUESSED: StringName = &"model_front_guessed"

## Whether the character in `room` is inside this lid: one of the building's rooms, or a room over it its named model stands under
## (capped_by). The one answer for taking the lid off (take_off()) and following its walls; the callers ask here, never `rooms`.
func holds(room: String) -> bool:
	return room in rooms or room in capped_by
## What this lid is covered with, one of COVERINGS, and how far its ridge rises over the eaves.
## Both follow from the building's anchor room, so a house keeps its roof in every build.
var covering: String = "thatch"
## An elven lid's look of its place (ELVEN_LOOKS), "" for the elven slate.
var elven_look: String = ""
## The kit (LID_KITS) this lid was built from, "" where it is built as geometry (the elven slate, the plain lid, turf).
var kit: String = ""
var rise: float = RISE
## The anchor room's id, which everything chosen per building is seeded from.
var anchor_id: String = ""
## Where this lid's eaves are, above the floor of the rooms under it.
var base: float = BASE
## Whether this is a miniature's lid, standing in the miniature's own frame (LocalSpaceRoot.add_lid_for() sets it
## before build()): its eaves then go by the rooms drawn in the frame round it (build()).
var framed: bool = false
## The map and the readings the lid is chosen and built from, set by what makes it before build() (the window's lids, a
## miniature's own); null on a lid that stands alone (a mass in a hole, a legend house), which then reads neither (ARCH.14).
var map_catalogue: MapCatalogue
var map_overlay: MapOverlay
## The room views fit() has already measured, by instance, so a rebuilt room is measured
## again and one already seen is not.
var measured: Dictionary[String, bool] = {}
## The top of each of its rooms' own walls (and its way up), in the lid's units, by room id, as fit() measured them: once every room
## is measured the lid settles on the tallest (FIX.765).
var tops: Dictionary[String, float] = {}
static var _eave_height: float = -1.0
static var _wall_height: float = -1.0
## The board closing the gap between the tops of the walls and the eaves, or null.
var fascia: MeshInstance3D
## Where that board starts, just under the tops of the walls, which do not move when the
## lid does.
var fascia_bottom: float = 0.0
## How far over the eave line that board reaches: up to an elven lid's turned-up eave edge
## (ELVEN_KICK), nothing for any other.
var fascia_extra: float = 0.0
## Where the spires of an elven lid stand, in the lid's own frame, one per gable peak.
var finials: Array[Vector3] = []
## What the lid occupies in its own space, for deciding whether it is in the way.
var extent := AABB()
var pieces: Array[MeshInstance3D] = []
var labels: Array[String] = []     ## each piece's part as add_mesh() was given it (label_of()): never its node name, which the engine renames on a repeat
var faded: bool = false

## Builds the lid for one building, positioned relative to its anchor room's cell.
##
## `look` is what colour it comes out: `tint` and `saturation` for the pack's own pieces,
## `roof` and `gable` for the plain geometry built when the pack is not installed.
func build(cluster: Dictionary, look: Dictionary) -> void:
	rooms.assign(cluster["rooms"])
	cells.assign(cluster["cells"])
	name = "Roof_" + str(cluster["anchor"])
	var ridge_x: bool = bool(cluster["ridge_x"])
	base = eave_height()
	anchor_id = str(cluster["anchor"])
	var catalogue: MapCatalogue = map_catalogue
	var overlay: MapOverlay = map_overlay
	choose_covering(cluster, catalogue, overlay)
	# A hobbit's house is the hill it is dug into (Settlements.is_smial()): turf instead of a roof.
	dug_in = catalogue != null and Settlements.is_smial(catalogue, overlay, rooms)
	if dug_in:
		covering = "turf"
	# A room's `house_model` stands over its rooms as a smial's does (build_turf_model()), off inside unless `house_inside` (ADR 0093).
	named_model = named_house_model(catalogue, overlay)
	if not named_model.is_empty():
		covering = "turf"
		house_inside = Settlements.house_inside(catalogue, overlay, rooms)
	# Everything is placed relative to the anchor room's cell, because that is the cell the
	# window puts this node at.
	var index: int = (cluster["rooms"] as Array).find(str(cluster["anchor"]))
	var anchor: Vector3i = cells[maxi(index, 0)]
	# Where a room stands directly over one of the building's rooms, that room is what covers
	# it, and a lid there would stand up through its floor: the lid goes over the top storey
	# only. `present` is still every cell, so the roof over the storey above knows where the
	# building carries on.
	var capped: Array = cluster.get("capped", [])
	var covered: Array[Vector3i] = []
	var present: Dictionary[Vector3i, bool] = {}
	var eaves: Dictionary[Vector3i, Array] = {}
	var all_eaves: Array = cluster.get("eaves", [])
	for i: int in range(cells.size()):
		present[cells[i]] = true
		eaves[cells[i]] = all_eaves[i] if i < all_eaves.size() else [true, true, true, true]
		if i >= capped.size() or not bool(capped[i]):
			covered.append(cells[i])
	# A named house model stands over the building's own top storey whatever stands over it: `capped` withholds only the built lid
	# (Fable, 2026-12-04, FIX.851: the tree hollow 14160215 under its crown, the Fortress 1999421 and the cottage 591037 under their
	# lofts drew nothing). The rooms over it are the model's inside too (holds()), and the case is reported (meta CAPPED_BY).
	capped_by.clear()
	if covered.is_empty() and not named_model.is_empty() and not cells.is_empty():
		var top: int = cells[0].z
		for cell: Vector3i in cells:
			top = maxi(top, cell.z)
		for cell: Vector3i in cells:
			if cell.z == top:
				covered.append(cell)
		if catalogue != null:
			for room: String in rooms:
				for over: String in ExitRule.of_room(catalogue.rooms, room, "up") if catalogue.rooms.has(room) else []:
					if not over in rooms and not over in capped_by:
						capped_by.append(over)
		set_meta(CAPPED_BY, capped_by)
	covered_cells = covered
	if covered.is_empty():
		return
	# A miniature's lid stands in its own frame (LocalSpaceRoot), over rooms drawn as rectangles of the frame round it
	# (MapLayout.realise()): its eaves go by what is beside those rooms there, not by the cells of the miniature's own
	# layout, where the farmhouse's loft stood in the cell south of its hall and took the eave off that side, so the
	# hall's wall and a strip of its floor showed beside the lid (TODO FIX.18). Its lofts stand over the same rectangle.
	if framed and catalogue != null and overlay != null:
		for i: int in range(mini(cells.size(), rooms.size())):
			if catalogue.rooms.has(rooms[i]) and catalogue.layout.realised(rooms[i]):
				eaves[cells[i]] = drawn_eaves(catalogue, overlay, rooms[i], cells[i], present)
	# A lid whose look has a kit (lid_kit()) is built from its pieces; without them installed, or with no kit, as geometry.
	if covering == "turf":
		build_turf(covered, present, eaves, anchor, look, catalogue)
	elif lid_kit().is_empty() or not build_kit_roof(covered, present, eaves, anchor, ridge_x, look, lid_kit()):
		if covering == "elven":
			build_elven_roof(covered, present, eaves, anchor, ridge_x, look)
		else:
			build_plain_roof(covered, present, eaves, anchor, ridge_x, look)
	refresh_extent()

## The kit (LID_KITS) this lid's look is built from: the elven look its place states where it has one, the town kit for the Men's
## coverings, "" for the elven slate and turf (built as geometry).
func lid_kit() -> String:
	if covering == "elven":
		return elven_look if LID_KITS.has(elven_look) else ""
	return "town" if COVERINGS.has(covering) else ""

## Per side of a miniature's room drawn in the frame round it (build()), whether the eave reaches out there: over a
## cell of the same building at its storey, always; else unless a room that stops an eave stands beside the room
## there (MapLayout.beside(), MapBuildings.stops_eave(): the house next door, a room up a tree), as
## MapBuildings.eave_reaches() says of cells.
func drawn_eaves(catalogue: MapCatalogue, overlay: MapOverlay, room: String, cell: Vector3i,
		present: Dictionary[Vector3i, bool]) -> Array:
	var reach: Array = []
	for side: int in range(4):
		var free: bool = true
		if not present.has(cell + Grid.OFFSETS[side]):
			for other: String in catalogue.layout.beside(room, side):
				if not other in rooms and MapBuildings.stops_eave(catalogue, overlay, other):
					free = false
		reach.append(free)
	return reach

## How far a smial's banks run out from the outer faces of its walls where there is room for an eave,
## and where there is not: then the turf runs steeply down the wall itself.
const BANK: float = 3.2
const BANK_TIGHT: float = 0.8

## A hobbit's house as the hill it is dug into (Smial): the turf over the cells of its top storey and
## down its banks over the outer faces of its walls, and its front -- fieldstone, the round door in its
## ring, round windows, a doorstep and a garden -- on the side it is entered by (entrance()). Its other
## ways out stay open: the turf stops over their walls, a course of fieldstone under its edge, and the
## wall with its doorway shows. Part of the lid like any roof: it fades when it is in the way and comes
## off over the house the character is in, so the rooms inside are what is seen from within.
func build_turf(covered: Array[Vector3i], present: Dictionary[Vector3i, bool], eaves: Dictionary[Vector3i, Array],
		anchor: Vector3i, look: Dictionary, catalogue: MapCatalogue) -> void:
	var door_side: Array = entrance(catalogue, covered, present)
	turf_front = door_side
	var level: float = offset(covered[0] - anchor).y
	var fronted: bool = not door_side.is_empty()
	# Every other way out stays open: the turf stops over its wall, and the wall with its doorway shows
	# under it. A bank ran down over each of them, and a Shire farm whose farmyards are the hole's rooms
	# lost its ways to the road and the fields under the hill: "the exits should be accessible and
	# rendered" (Small Hobbit Farm, #2811).
	var opened: Dictionary[String, bool] = {}
	turf_open.clear()
	for way: Array in ways_out(catalogue, covered, present):
		if fronted and way[0] == door_side[0] and int(way[1]) == int(door_side[1]):
			continue
		opened["%s:%d" % [way[0], way[1]]] = true
		turf_open.append([way[0], way[1], way[2]])
	var specs: Array[Dictionary] = []
	for cell: Vector3i in covered:
		var origin: Vector3 = offset(cell - anchor)
		var half: float = Grid.SIZE / 2.0
		var sides: Array[String] = []
		var banks: Array[float] = []
		for side: int in range(4):
			if present.has(cell + Grid.OFFSETS[side]):
				sides.append("join")
				banks.append(0.0)
			elif fronted and door_side[0] == cell and int(door_side[1]) == side:
				sides.append("front")
				banks.append(0.0)
			elif opened.has("%s:%d" % [cell, side]):
				sides.append("open")
				banks.append(0.0)
			else:
				sides.append("bank")
				banks.append(BANK if bool((eaves.get(cell, [true, true, true, true]) as Array)[side]) else BANK_TIGHT)
		specs.append({"rect": SmialModel.named_area(named_model, catalogue, rooms, cells, cell, anchor, Rect2(origin.x - half, origin.z - half, Grid.SIZE, Grid.SIZE)), "sides": sides, "banks": banks})
	if not fronted:
		# A hole entered only from above or below -- a cellar, a secret room under the ground -- is the hill
		# over it and nothing more: no face, no round door where no way leads out. "Underground secrets for
		# some reason have this door in front of them" (Home of the Metal Halfling, #116250).
		add_mesh(Smial.hill_mesh(specs, Smial.exterior_edges(specs), level),
			Palette.shade(null, look.get("turf", Smial.TURF), 1.0, 0.0, Palette.DETAIL_NONE), "Turf")
		turf_extent = AABB()
		for spec: Dictionary in specs:
			var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
			var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
			turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
		return
	var normal: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][int(door_side[1])]
	var door_at: Vector3 = offset((door_side[0] as Vector3i) - anchor) + normal * (Grid.SIZE / 2.0 + Smial.FACE_OUT)
	door_at.y = 0.0
	_front_at = door_at
	_front_out = normal
	# The hill is the grass of the room the hole opens onto, where that is open ground.
	var shown: Dictionary = look.duplicate()
	var overlay: MapOverlay = map_overlay
	var outside: String = door_side[2] if door_side.size() > 2 else ""
	var ground: Array = GroundEdges.blend_ground(catalogue, overlay, outside) if catalogue != null and overlay != null and not outside.is_empty() else []
	if not ground.is_empty() and int(ground[0]) in GroundEdges.LAND_TYPES:
		shown["turf"] = GroundEdges.ground_colour(catalogue, overlay, outside)
	turf_extent = AABB()
	for spec: Dictionary in specs:
		var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
		var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
		turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
	# One of the Shire's hobbit-house models over the rooms where one suits them (the user, 2026-10-10: "Models
	# everywhere"), off while the character is inside as the Prancing Pony's is; the built hill where none does.
	turf_colour = shown.get("turf", Smial.TURF)
	# A hand's house model stands in the floor of the room its door opens onto, whatever that floor is (a street's sand, its paving, a
	# yard's earth, a stated ground_color): its apron takes that floor, never the hill's grass. The fixed green stood as a green-grey tile
	# under every house of a village miniature (the user, 2026-11-30, at 110560 Cobblestone Street, the Grey Havens).
	if not named_model.is_empty() and not outside.is_empty() and catalogue != null and overlay != null and catalogue.rooms.has(outside):
		turf_colour = GroundEdges.ground_colour(catalogue, overlay, outside)
	if (turf_open.is_empty() or not named_model.is_empty()) and build_turf_model(specs, normal, level):
		adopt_door(catalogue, door_side)
		return
	for part: Array in Smial.build(specs, door_at, normal, shown, anchor_id, level):
		# The front is seen from inside too, where it is the way out (take_off()): drawn from both faces.
		var material: Material = part[1]
		if str(part[2]) in FRONT_PARTS and material is ShaderMaterial:
			material = Palette.both(material as ShaderMaterial)
		add_mesh(part[0], material, str(part[2]))
	turf_extent = AABB()
	for spec: Dictionary in specs:
		var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
		var box := AABB(Vector3(rect.position.x, level, rect.position.y), Vector3(rect.size.x, Smial.TOP_HEIGHT, rect.size.y))
		turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)

## How far a house model's footprint may be from the rooms' in shape (the longer over the shorter of the two
## stretches it would need across and deep) and still stand over them: past it, the hill.
const TURF_MODEL_ASPECT: float = 1.5

## One of the Shire's hobbit-house models (SmialModel) over the rooms `specs` of a smial with one way out, its front
## (+Z in the file) to `normal`, scaled alike every way to cover the rooms and a wall's thickness round them, its foot
## on `level`: by a hash of the house among those whose shape suits the rooms' (TURF_MODEL_ASPECT). Named
## TURF_MODEL, no front part: take_off() puts it all away while the character is inside, and the rooms are seen.
## False, adding nothing, where none suits or none is installed.
func build_turf_model(specs: Array[Dictionary], normal: Vector3, level: float) -> bool:
	var area := Rect2()
	for spec: Dictionary in specs:
		var rect: Rect2 = (spec["rect"] as Rect2).grow(Smial.WALL_OUT)
		area = rect if area.size == Vector2.ZERO else area.merge(rect)
	var sideways: bool = absf(normal.x) > 0.5
	var across: float = area.size.y if sideways else area.size.x
	var deep: float = area.size.x if sideways else area.size.y
	var pool: Array[String] = SmialModel.names()
	if not named_model.is_empty():
		pool = [named_model]
	if pool.is_empty():
		return false
	var start: int = absi(anchor_id.hash()) % pool.size()
	for i: int in range(pool.size()):
		var name: String = pool[(start + i) % pool.size()]
		var parts: Array[Array] = SmialModel.parts(name) if named_model.is_empty() else file_parts(name)
		var low: Vector3
		var high: Vector3
		if named_model.is_empty():
			var entry: Dictionary = SmialModel.models().get(name, {})
			low = SmialModel.as_vector(entry.get("low", []))
			high = SmialModel.as_vector(entry.get("high", []))
		else:
			var bounds := AABB()
			for part: Array in parts:
				var box: AABB = (part[1] as Transform3D) * (part[0] as Mesh).get_aabb()
				bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
			low = bounds.position
			high = bounds.end
		var size: Vector3 = high - low
		if size.x <= 0.0 or size.z <= 0.0:
			continue
		var wide: float = across / size.x
		var long: float = deep / size.z
		# A hand's model stands whatever its shape; the pool's only where it suits the rooms.
		if named_model.is_empty() and maxf(wide, long) / minf(wide, long) > TURF_MODEL_ASPECT:
			continue
		if parts.is_empty():
			continue
		# Covering the rooms, but no taller than a kit house of one storey (SmialModel.house_scale(), E8): a hand's model smaller than
		# its rooms stands in their middle.
		var scale: float = SmialModel.house_scale(maxf(wide, long), size.y)
		# The pool's only where, so held, it still covers the rooms (a tall model held to a kit house's height left their floor round it).
		if named_model.is_empty() and scale < maxf(wide, long) * SmialModel.HOUSE_COVER:
			continue
		var turn := Basis(Vector3.UP, atan2(normal.x, normal.z))
		var middle := Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)
		var seat := Transform3D(turn.scaled(Vector3.ONE * scale), Vector3(area.get_center().x, level, area.get_center().y)
			- turn * (middle * scale))
		turf_extent = AABB()
		for part: Array in parts:
			add_mesh(part[0], part[2], TURF_MODEL)
			var view: MeshInstance3D = pieces.back()
			view.transform = seat * (part[1] as Transform3D)
			# A leaf of the model's door (PortalIcon.model_meshes(): its node's name) hangs as the way's door (adopt_door())
			if part.size() > 3 and not str(part[3]).is_empty():
				view.set_meta(HouseDoor.LEAF, str(part[3]))
			var box: AABB = view.transform * (part[0] as Mesh).get_aabb()
			turf_extent = box if turf_extent.size.is_zero_approx() else turf_extent.merge(box)
		# Set into the land: a turf apron round the model's foot, banked against its sides, worn bare at its door (Smial.apron_mesh()); the rooms' floor
		# is put away while it stands. None round a model that is its room's inside (ADR 0093): it stood as a dark box on a grey slab round Durin's Tower.
		# The apron is a hole's only (`dug_in`: Settlements.is_smial()), the hill it is dug into. A building model stands on its own ground,
		# world land or a miniature's: the ground is levelled under it and keeps the land's own surface (MapLayout.house_floor(),
		# bake/house_pads.py, FIX.668; a miniature's house too, FIX.703/FIX.689). The apron was a flat green square of the rooms' size at the
		# floor, which hung in the air over a small hill and tore the land at its edge (the user, 2026-11-26, west of 692), and stood as pale
		# square pads under Bree's miniature houses (FIX.703).
		var turf: Color = turf_colour if turf_colour != Color.TRANSPARENT else Smial.TURF
		var apron: bool = not house_inside and dug_in and not on_house_floor()
		if apron: add_mesh(Smial.apron_mesh(area, turf_extent, normal, level, anchor_id),
			Palette.shade(null, turf, 1.0, 0.0, Palette.DETAIL_NONE), "TurfApron")
		if apron: add_mesh(Smial.worn_mesh(turf_extent, normal, level, anchor_id), Palette.shade(null, Smial.WORN, 1.0, 0.0,
			Palette.DETAIL_NONE), "TurfWorn")
		set_meta("turf_model", name)
		return true
	return false

## Whether this lid's hand model stands on the land's own levelled floor (MapLayout.house_floor() of any of its rooms, FIX.668): no apron.
func on_house_floor() -> bool:
	var catalogue: MapCatalogue = map_catalogue
	if named_model.is_empty() or catalogue == null or catalogue.layout == null:
		return false
	return rooms.any(func(id: String) -> bool: return catalogue.layout.house_floor(id))

## The door of a hand's house model stood over its rooms (build_turf_model(); MAPEDIT.1239, the user, 2026-11-26, at 11214: "this houses door
## does not reach on open command"): its leaf pieces hang as the door of the way it fronts, from the room outside (`door_side` [cell, side,
## that room], entrance()) into the house, as a house on its own pad does (HouseDoor.adopt(), BuildingFront.stand_front()); the door state
## opens, shuts and swings them (WayLid.door_leaves()), and a secret way hands none until it is found (HouseDoor.leaves_of()).
func adopt_door(catalogue: MapCatalogue, door_side: Array) -> void:
	if named_model.is_empty() or catalogue == null or door_side.size() < 3 or str(door_side[2]).is_empty():
		return
	var into: String = MapPresentation.SIDES[(int(door_side[1]) + 2) % 4]
	HouseDoor.adopt(catalogue, self, str(door_side[2]), into)

## The name a house model's pieces go by under the lid (build_turf_model()).
const TURF_MODEL: String = "TurfModel"

## The model a hand gave this house (a room's overlay `house_model`, a res:// .glb), "" for none: the user, 2026-10-10, of the
## fairy-tale cottage: "I wanted it to use in full size, for real places like alchemic shop or house" (the garden cottages).
var named_model: String = ""
var house_inside: bool = false
## Whether the lid is a hole dug into its hill (Settlements.is_smial()): only then does a model stand in a turf apron (build_turf_model()).
var dug_in: bool = false

func named_house_model(catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	if catalogue == null or overlay == null:
		return ""
	for room: String in rooms:
		var path: String = DoorLook.building_model(catalogue, overlay, room)   # a hand's model, a Dunlending hut's round house (FEAT.202)
		if not path.is_empty():
			return path
	return ""

## The meshes of the model file at `path`, each [mesh, its transform in the file, its material]; [] where it is missing.
static func file_parts(path: String) -> Array[Array]:
	var found: Array[Array] = []
	var scene: PackedScene = KitLoad.scene(path) if ResourceLoader.exists(path) else null
	if scene == null:
		return found
	var root: Node = scene.instantiate()
	PortalIcon.model_meshes(root, Transform3D.IDENTITY, found)
	root.free()
	return SmialModel.muted(found)

## The side of the top storey a smial is entered by: [cell, side, the room it opens onto], the way out
## through a door first, then any way out to a room that is not the house's; failing both, [] for a hole
## entered by a way up or down, which shows no door at all, and otherwise [cell, side] alone for the
## first side of the anchor's storey with nothing of the house across it, south first -- a hole with no
## way out anywhere must show its door somewhere.
func entrance(catalogue: MapCatalogue, covered: Array[Vector3i], present: Dictionary[Vector3i, bool]) -> Array:
	var best: Array = []
	var rank: int = -1
	# A named model is the whole building's outside: its door is where a way leaves any storey (the farmhouse 13532070's on its ground
	# floor, under its loft), and with none it faces its first open side, reported (FRONT_GUESSED), never a hill with no model (FIX.851).
	var named: bool = not named_model.is_empty()
	var storeys: Array[Vector3i] = cells.duplicate() if named else covered
	for way: Array in ways_out(catalogue, storeys, present):
		var this_rank: int = 2 if bool(way[3]) else 1
		if this_rank > rank:
			rank = this_rank
			best = [way[0], way[1], way[2]]
	if not best.is_empty():
		return best
	if named:
		set_meta(FRONT_GUESSED, true)
	if catalogue != null and not named:
		for room: String in rooms:
			if not catalogue.rooms.has(room):
				continue
			for way: String in ["up", "down"]:
				for target: String in ExitRule.of_room(catalogue.rooms, room, way):
					if not target in rooms:
						return []
	for cell: Vector3i in covered:
		for side: int in [3, 2, 0, 1]:
			if not present.has(cell + Grid.OFFSETS[side]):
				return [cell, side]
	return [covered[0], 3]

## Every side of the top storey a way leads out of the house by, to a room that is not the house's:
## [cell, side, the room it opens onto, whether the way has a door], in the order of the house's rooms.
func ways_out(catalogue: MapCatalogue, covered: Array[Vector3i], present: Dictionary[Vector3i, bool]) -> Array[Array]:
	var found: Array[Array] = []
	if catalogue == null:
		return found
	for i: int in range(rooms.size()):
		if i >= cells.size() or not covered.has(cells[i]) or not catalogue.rooms.has(rooms[i]):
			continue
		var exits: Dictionary = catalogue.exits_of(rooms[i])
		for side: int in range(4):
			var entry: Dictionary = exits.get(MapPresentation.SIDES[side], {})
			if not MapPresentation.visible_exit(entry) or present.has(cells[i] + Grid.OFFSETS[side]):
				continue
			var outward: String = ""
			for target: String in ExitRule.of_room(catalogue.rooms, rooms[i], MapPresentation.SIDES[side]):
				if not target in rooms:
					outward = target
			if not outward.is_empty():
				found.append([cells[i], side, outward, "DOOR" in entry.get("flags", [])])
	return found

func refresh_extent() -> void:
	# A smial's banks run out over the rooms round it, where a pitched roof's eaves stop at EAVE, and a
	# box round all of it stood in the way of whoever was in the room beside it or before its door: what
	# decides whether it is in the way is the house, as for any lid.
	if covering == "turf" and not turf_extent.size.is_zero_approx():
		extent = turf_extent
		return
	extent = AABB()
	for piece: MeshInstance3D in pieces:
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		extent = box if extent.size == Vector3.ZERO else extent.merge(box)

## A smial's house: the cells of its top storey and a wall's thickness round them, to the crown of its
## hill (refresh_extent()).
var turf_extent := AABB()
## The grass of a smial's hill, the ground of the room it opens onto (build_turf()), for a model's apron.
var turf_colour := Color.TRANSPARENT
## The side a smial's front stands on, as entrance() chose it.
var turf_front: Array = []
## The house's other ways out, each [cell, side, the room it opens onto], which the turf leaves open.
var turf_open: Array[Array] = []
## Where that front stands, in the lid's own frame, and which way it looks out.
var _front_at := Vector3.ZERO
var _front_out := Vector3.BACK
## A smial's parts that are its front -- the stone face, the ring round the door, the door and its
## knob, the windows, the garden at its foot -- which stay while the character is inside (take_off()).
const FRONT_PARTS: Array[String] = ["Front", "Stonework", "Door", "Knob", "Windows", "Garden"]

## Where a lid's eaves go before anything under it has been measured: clear of the tallest
## piece the kits build around a room -- a wall, a half wall beside an opening, or the arch
## over a doorway -- which are the same for every building, so they are read off the meshes
## once. Without the kits the walls are boxes well under BASE and the lid stays there.
static func eave_height() -> float:
	if _eave_height >= 0.0:
		return _eave_height
	var tallest: float = 0.0
	for family: String in CaveKit.FAMILIES:
		for piece: String in ["wall", "wall_half", "gate"]:
			var mesh: Mesh = CaveKit.mesh(piece, family)
			if mesh != null:
				tallest = maxf(tallest, mesh.get_aabb().end.y)
	_eave_height = clampf(tallest + CLEARANCE, BASE, MAX_BASE)
	return _eave_height

## The top of the kits' walls, without the arch over a doorway: where the board under the
## eaves starts. Zero when neither kit is installed.
static func wall_height() -> float:
	if _wall_height >= 0.0:
		return _wall_height
	_wall_height = 0.0
	for family: String in CaveKit.FAMILIES:
		for piece: String in ["wall", "wall_half"]:
			var mesh: Mesh = CaveKit.mesh(piece, family)
			if mesh != null:
				_wall_height = maxf(_wall_height, mesh.get_aabb().end.y)
	return _wall_height

## Raises the lid clear of what its own rooms were actually built with.
##
## eave_height() knows the kits; this knows the rooms. Everything built on a boundary of the
## building's own rooms -- the walls, a door's frame and leaf, an arch -- is measured from the
## floor of the room it stands in, once that room is built (its four wall shells). Only the
## house's own walls (the user, 2026-10-21: "own walls only"): a taller room's wall beside it
## does not lift it (The Inn's Stables 17238 and the General Store 17233 floated 1.33 over their
## own walls by a neighbour's), and the lid stands against that wall. While some of its rooms are not built a lid only
## goes up (it is built before its rooms are); once every one is measured it stands on the tallest of their walls (FIX.765).
## `views` is the window's room id to MapRoomView; a room not built yet is measured when it is,
## the next time this is asked (WindowRoofs.sync_roofs_near(), for a miniature's lids too: Gware's
## Retreat 17531's lid was measured once before its rooms were built, 0.23 into its walls).
## `catalogue` is kept for the callers; the lid reads nothing of the rooms beside it.
func fit(views: Dictionary, _catalogue: MapCatalogue) -> void:
	if pieces.is_empty():
		return
	for room: String in rooms:
		var view: MapRoomView = views.get(room, null) as MapRoomView
		# Not built yet (its walls come over the next frames): measured when it is.
		if view == null or view.wall_shells.size() < 4:
			continue
		var key: String = str(view.get_instance_id())
		if measured.has(key):
			continue
		measured[key] = true
		var top: float = 0.0
		for side: int in range(view.wall_shells.size()):
			# What the room built on the side, as high as MAX_BASE lets a lid go; and a wall the bake lays, which is the room's wall whatever
			# its height (FIX.765: the Mannish kit's walls of the Heavy Wool Marquee 117693 stand 6.59, over MAX_BASE, and the lid sat 0.09
			# into them), at its own height over the floor, not with the land's rise under the side (a wall on a bank rises through the eaves
			# as a gable end: A Small House 117690's north wall stands 2.6 up its slope, and the lid floated 1.71 over its other walls).
			var built: float = float(view.freed_sides[side]["roof"]) if view.freed_sides.has(side) else tallest_in(view.wall_shells[side], view, true, 0.0)
			var own: float = minf(built, MAX_BASE - CLEARANCE)
			top = maxf(top, lid_height(view, maxf(own, float(RoomBuild.side(view, side).get("top", 0.0)))))
		var ascent: Node3D = view.get_node_or_null("Ground/Ascent") as Node3D   # and its way up (FIX.642: 106593's stair up the trunk, 0.48 through)
		if ascent != null and is_inside_tree() and view.is_inside_tree():
			top = maxf(top, (global_transform.affine_inverse() * view.global_transform * Vector3(0.0, tallest_in(ascent, view), 0.0)).y)
		tops[room] = top
	var needed: float = base
	for top: float in tops.values():
		needed = maxf(needed, top + CLEARANCE)
	# FIX.765: once every room under it is measured the lid stands on its own walls, down as well as up (A Small House 117690's earth
	# walls stand 4.79: the kits' tallest eaves left its lid floating 1.71 over them). Until then it only goes up.
	if tops.size() >= rooms.size() and not tops.is_empty():
		needed = BASE
		for top: float in tops.values():
			needed = maxf(needed, top + CLEARANCE)
	if absf(needed - base) > 0.01 and (needed > base or tops.size() >= rooms.size()):
		lift(needed - base)

## The top of the walls under `shell` of the room `view`, in the lid's own units over its eaves' floor: read in the lid's frame
## where both stand in the tree, so that a room whose floor stands off the lid's base (the land under a house's rooms) is
## measured where its walls really end; else over the room's own floor (tallest_in(), in_lid_units()).
## The side's height is the room's (RoomSides.side_top(), in its own space), carried into the lid's: a room turns and stretches about
## the upright only, so a height in it is one in the lid's.
func wall_top(view: MapRoomView, side: int) -> float:
	var top: float = RoomSides.side_top(view, side, true)
	if top == -INF:
		return 0.0
	if not is_inside_tree() or not view.is_inside_tree():
		return maxf(top, 0.0) * in_lid_units(view)
	return maxf((global_transform.affine_inverse() * view.global_transform * Vector3(0.0, top, 0.0)).y, 0.0)

## Height `height` over room `view`'s floor, in the lid's units over its eaves' floor (wall_top()'s frame).
func lid_height(view: MapRoomView, height: float) -> float:
	if not is_inside_tree() or not view.is_inside_tree():
		return maxf(height, 0.0) * in_lid_units(view)
	return maxf((global_transform.affine_inverse() * view.global_transform * Vector3(0.0, height, 0.0)).y, 0.0)

## How many of the lid's units up one of a room's is (MAPEDIT.14): a room drawn smaller than its cell is lower too, and
## the lid over it is laid at its tallest room's scale (LidPlacement.lid_transform()), so a height read in a lower room's
## own units is that much less of the lid's.
func in_lid_units(view: Node3D) -> float:
	if not is_inside_tree() or not view.is_inside_tree():
		return 1.0
	return view.global_transform.basis.get_scale().y / maxf(global_transform.basis.get_scale().y, 0.001)

## The top of the highest mesh under `node`, above the floor of `room`, or `least` where none stands higher.
## Without the courses of a risen wall where `risen` is false.
static func tallest_in(node: Node3D, room: Node3D, risen: bool = true, least: float = 0.0) -> float:
	var top: float = least
	var into_room: Transform3D = room.global_transform.affine_inverse()
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_view := child as MeshInstance3D
		if mesh_view.mesh == null or over_face(mesh_view, node) or (not risen and mesh_view.has_meta(RoomSides.RISEN)):
			continue
		var box: AABB = (into_room * mesh_view.global_transform) * mesh_view.mesh.get_aabb()
		top = maxf(top, box.end.y)
	return top

## Whether a mesh under `node` is of the wall on the higher floor over a face (RoomSides.stand_in_tiers()): the room's
## above, which this room's lid does not rise to.
static func over_face(piece: Node, node: Node) -> bool:
	var walk: Node = piece
	while walk != null and walk != node:
		if walk.has_meta(RoomSides.OVER_FACE):
			return true
		walk = walk.get_parent()
	return false

## Moves the whole lid up by `amount`, which is cheaper than building it again and gives the
## same thing: every piece of it is the same shape at any height. Not a smial's: its hill stands over
## the walls already, and lifted its banks would stand off the ground.
func lift(amount: float) -> void:
	if covering == "turf":
		return
	base += amount
	for i: int in range(finials.size()):
		finials[i].y += amount
	for piece: MeshInstance3D in pieces:
		if piece == fascia:
			piece.scale.y = base + fascia_extra - fascia_bottom
		else:
			piece.position.y += amount
	refresh_extent()

## The lid built from a kit's pieces (LID_KITS, `kit_name`): the town kit's for the Men's coverings, Rivendell's roof models for
## the looks its place states.
##
## A span over a cell the building carries on from at both ends of the ridge, an end where it stops -- turned so its closed end
## (a hip, a gable) faces out -- and a single piece over a building that is one room, which is most of them. The pieces are not
## tiled across a room but scaled to it, each in its own axes and turned afterwards: what a room gains from them is the form, and
## stretching one over sixteen units costs nothing that would have been visible. Its eaves stand at `base`, nothing of it below,
## its ridge at base + rise (a piece's own spire over that), over the cell and an eave past each side where there is room for one
## (cell_footprint(), MapBuildings.eave_reaches()).
##
## Merged into one mesh per piece rather than left as an instance each. A lid is one thing to the camera that fades it, and a
## town of thirty buildings is then thirty draw calls (one per piece a kit of models uses, each its own texture).
##
## Returns false when a piece of the kit is absent, leaving the geometry (build()).
func build_kit_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary, kit_name: String) -> bool:
	var slots: Dictionary = LID_KITS.get(kit_name, {})
	var meshes: Dictionary[String, Mesh] = {}
	for slot: String in ["span", "end", "single"]:
		var piece: String = str((slots.get(slot, {}) as Dictionary).get("piece", ""))
		var found: Mesh = NatureKit.mesh(piece) if not piece.is_empty() else null
		if found == null:
			return false
		meshes[piece] = found
	var own_colour: bool = bool(slots.get("own_colour", false))
	var surfaces: Dictionary[String, SurfaceTool] = {}
	var frames: Dictionary[String, Dictionary] = {}
	var along_step := Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	# The pieces stand with their ridge along their own X (kit_frame()). A quarter turn puts that ridge along map north, which is
	# the same turn that sends their +X there.
	var base_yaw: float = 0.0 if ridge_x else PI / 2.0
	for cell: Vector3i in cells:
		var ahead: bool = present.has(cell + along_step)
		var behind: bool = present.has(cell - along_step)
		var slot: String = "span" if ahead and behind else "single" if not ahead and not behind else "end"
		var entry: Dictionary = slots[slot]
		var piece: String = str(entry["piece"])
		if not frames.has(slot):
			frames[slot] = kit_frame(entry, meshes[piece])
		var frame: Dictionary = frames[slot]
		var yaw: float = base_yaw
		# An end's closed side faces `out` along its ridge as modelled; turned about where the building stops the other way.
		var out: int = int(entry.get("out", 0))
		if slot == "end" and out != 0 and out != (1 if not ahead else -1):
			yaw += PI
		# A leaning piece turned about on every other cell, so two of them meet end to end at one height.
		if bool(entry.get("alternate", false)) and posmod(cell.x + cell.y, 2) == 1:
			yaw += PI
		var footprint: Rect2 = cell_footprint(eaves.get(cell, [true, true, true, true]))
		# The piece's own X is the ridge, so it takes the footprint's length along the ridge; its ridge (not its spire) at `rise`.
		var along_span: float = footprint.size.x if ridge_x else footprint.size.y
		var across_span: float = footprint.size.y if ridge_x else footprint.size.x
		var size: Vector3 = frame["size"]
		var stretch := Vector3(along_span / size.x, rise / (size.y * float(entry.get("ridge_share", 1.0))), across_span / size.z)
		var centre: Vector2 = footprint.get_center()
		# Scaled in the piece's own axes and turned afterwards, or a ridge running north would be stretched across itself.
		var placement := Transform3D(Basis.from_euler(Vector3(0.0, yaw, 0.0)) * Basis.from_scale(stretch),
			offset(cell - anchor) + Vector3(centre.x, base, centre.y)) * (frame["fix"] as Transform3D)
		# One mesh per model where each has its own texture; the town kit's pieces share one, drawn in the span's material.
		var drawn_as: String = piece if own_colour else str((slots["span"] as Dictionary)["piece"])
		if not surfaces.has(drawn_as):
			surfaces[drawn_as] = SurfaceTool.new()
			surfaces[drawn_as].begin(Mesh.PRIMITIVE_TRIANGLES)
		surfaces[drawn_as].append_from(meshes[piece], 0, placement)
	for piece: String in surfaces:
		var built: ArrayMesh = surfaces[piece].commit()
		if built == null or built.get_surface_count() == 0:
			continue
		add_mesh(built, kit_material(look, meshes[piece].surface_get_material(0) as StandardMaterial3D,
			float(slots.get("saturation", -1.0)) if own_colour else -1.0), "Roof")
	if pieces.is_empty():
		return false
	kit = kit_name
	add_chimney(cells, anchor, ridge_x, eaves)
	build_fascia(cells, present, eaves, anchor, look)
	return true

## What a kit's piece is drawn in. The town pack roofs its houses in mint, and letting half of that through gave Bree a seafront of
## green tiles: its own colour is taken almost all the way out and the roof drawn in its covering's (covering_material()). A kit of
## models made for a place (`own_colour`: Rivendell's white tile and dark wood) keeps its own texture, shaded only lightly toward the
## place's palette and the building's own shade (weathering()), `saturation` of its colour kept (the kit's), from both faces: from
## under the eaves a slope is seen from below. `saturation` below zero: the town kit's way.
func kit_material(look: Dictionary, source: StandardMaterial3D, saturation: float) -> ShaderMaterial:
	if saturation < 0.0:
		return covering_material(look, source)
	var tint: Color = Color.WHITE.lerp(look.get("tint", Palette.COUNTRY) as Color, KIT_SHADE) * weathering()
	return Palette.both(Palette.shade(source, tint, saturation, 0.0, Palette.DETAIL_NONE))

## How a kit's piece `entry` (LID_KITS) stands in the lid's frame before it is stretched to a cell: `fix`, the turn that puts its
## ridge along X and the shear that levels its eaves (`lean`), and the shift that puts the middle of its foot at the origin; `size`,
## its extent so. A piece modelled as the town kit's (ridge along X, nothing to level) is its registered size as it stands (NatureKit,
## whose imported models stand on their foot's middle); any other is measured from its vertices (once a lid: build_kit_roof()).
static func kit_frame(entry: Dictionary, mesh: Mesh) -> Dictionary:
	var piece: String = str(entry["piece"])
	var frame: Dictionary = {"fix": Transform3D.IDENTITY,
		"size": Vector3(NatureKit.width_of(piece), NatureKit.height_of(piece), NatureKit.depth_of(piece))}
	var lean: float = float(entry.get("lean", 0.0))
	if str(entry.get("ridge", "x")) != "x" or lean != 0.0:
		# A quarter turn sends the piece's +Z to +X; the shear takes `lean` of each unit along the ridge off its height.
		var turn := Basis(Vector3.UP, PI / 2.0) if str(entry.get("ridge", "x")) == "z" else Basis.IDENTITY
		var shape := Basis(Vector3(1.0, -lean, 0.0), Vector3.UP, Vector3.BACK) * turn
		var low := Vector3(INF, INF, INF)
		var high := -low
		for surface: int in range(mesh.get_surface_count()):
			for vertex: Vector3 in (GpuReadback.arrays(mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var at: Vector3 = shape * vertex
				low = low.min(at)
				high = high.max(at)
		frame = {"fix": Transform3D(shape, -Vector3((low.x + high.x) * 0.5, low.y, (low.z + high.z) * 0.5)), "size": high - low}
	return frame

## Picks the covering and the pitch for this building, from its anchor room, its size and, where
## the window's map is to hand, the area it stands in (COVERING_WEIGHTS). The same building gets
## the same roof every time. In the elven regions (ELVEN_CULTURE, read through the window's overlay)
## every lid is elven, and so is a lid whose cluster states its builders' `culture` elven (a legend's home's house,
## LegendHouse: its street's people, else its town's).
func choose_covering(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay = null) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("roof:" + anchor_id).hash()
	if cluster_is_elven(cluster, catalogue, overlay):
		covering = "elven"
		elven_look = elven_lid_look(cluster, catalogue, overlay)
		var steep: Vector2 = covering_kind()["rise"]
		rise = snappedf(rng.randf_range(steep.x, steep.y), 0.05)
		return
	var place: String = place_of(cluster, catalogue)
	var area: String = catalogue.field(place, "area", "") if not place.is_empty() else ""
	var weights: Array = (COVERING_WEIGHTS.get(area, DEFAULT_WEIGHTS) as Array).duplicate()
	if (cluster["rooms"] as Array).size() >= 3:
		weights = [float(weights[0]) * 0.4, float(weights[1]) * 1.2, float(weights[2]) * 1.6]
	var total: float = 0.0
	for weight: Variant in weights:
		total += float(weight)
	var pick: float = rng.randf() * total
	var names: Array = ["thatch", "shingles", "slate"]
	covering = names[names.size() - 1]
	for i: int in range(names.size()):
		pick -= float(weights[i])
		if pick < 0.0:
			covering = names[i]
			break
	var span: Vector2 = COVERINGS[covering]["rise"]
	rise = snappedf(rng.randf_range(span.x, span.y), 0.05)

## What this building's lid is drawn in: its covering's colour (COVERINGS) in the region's palette, a
## shade of its own (weathering()) and its covering's grain, which the palette shader also coats with
## the snow lying round it (palette.gdshaderinc, dusting()). `source` is the kit's roof material, whose
## colour map is taken almost all the way out; without it, the plain lid's flat colour stands for that
## colour map at PLAIN_SHADE of its brightness, so the two read alike.
func covering_material(look: Dictionary, source: StandardMaterial3D) -> ShaderMaterial:
	var kind: Dictionary = covering_kind()
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * (kind["tint"] as Color) * weathering()
	if source == null:
		# Darker, not thinner: the colour alone is scaled, or a faded lid (palette_fade, ALPHA from the tint) went
		# fainter than the others.
		var plain: Color = tint * PLAIN_SHADE
		plain.a = tint.a
		return Palette.shade(null, plain, 1.0, 0.02, int(kind["detail"]))
	return Palette.shade(source, tint, ROOF_SATURATION, 0.02, int(kind["detail"]))

## This lid's covering as COVERINGS (or ELVEN) describes it: its colour, grain and pitch.
func covering_kind() -> Dictionary:
	if covering == "elven":
		return ELVEN_LOOKS.get(elven_look, ELVEN)
	return COVERINGS.get(covering, COVERINGS["thatch"])

## The look of an elven lid (ELVEN_LOOKS) where its place states one (`elven_roof` of the anchor room, through its region): a pavilion's
## lid (a room under it named by PAVILION_NAMES) is PAVILION_LOOK, any other the stated look. "" (the elven slate) where none is stated,
## or without the window's map.
static func elven_lid_look(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> String:
	if catalogue == null or overlay == null:
		return ""
	# The look its place states: the nearest room that states one (a room with no area states none, and the rooms about it do).
	var around: Array = cluster.get("rooms", []).duplicate()
	var place: String = place_of(cluster, catalogue)
	if not place.is_empty():
		around.append(place)
	var stated: String = Settlements.nearest_named(catalogue, around, func(room: String) -> String: return overlay.stated(catalogue, room, "elven_roof"))
	if not ELVEN_LOOKS.has(stated):
		return ""
	var pavilion: RegEx = WordLists.rx("map_roof.PAVILION_NAMES")
	for id: Variant in cluster.get("rooms", []):
		if catalogue.rooms.has(str(id)) and pavilion.search(str((catalogue.rooms[str(id)] as Dictionary).get("name", ""))) != null:
			return PAVILION_LOOK
	return stated

## The room whose place a lid stands in: the cluster's `place` where it states one (a mass in a hole, which no room's cell is: the
## room flanking it, flank_place()), else its anchor; "" where that is no room of `catalogue` (a hole's anchor "hole:x:y:z" never is, and
## its `place` is "" where no room beside it is one: FIX.744, Fornost's local space, a SCRIPT ERROR in MapCatalogue.field()). Every lid's
## culture, area and elven look are read through here, never from cluster["anchor"] itself, so no lid over rooms in an elven place comes
## out the kit's (the user, 2026-11-29: Rivendell's buildings in the usual default roofs).
static func place_of(cluster: Dictionary, catalogue: MapCatalogue) -> String:
	var place: String = str(cluster.get("place", ""))
	if place.is_empty():
		place = str(cluster.get("anchor", ""))
	return place if catalogue != null and catalogue.rooms.has(place) else ""

## Whether the building `cluster` stands in an elven place: the room place_of() names lies in one (is_elven()), or any room of it does, or
## -- its rooms having no area, as an instance's inner rooms often have none -- the rooms about it do (Settlements.culture_around()). So no
## lid over rooms in an elven place comes out the kit's: Naril's Chambers in Rivendell, no area, drew the usual slate (the user, 2026-11-29).
static func cluster_is_elven(cluster: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	if str(cluster.get("culture", "")) in ELVEN_CULTURES:
		return true
	if catalogue == null or overlay == null:
		return false
	var place: String = place_of(cluster, catalogue)
	if is_elven(catalogue, overlay, place):
		return true
	for room: Variant in cluster.get("rooms", []):
		if is_elven(catalogue, overlay, str(room)):
			return true
	var around: Array = cluster.get("rooms", [])
	if around.is_empty() and not place.is_empty():
		around = [place]
	return not around.is_empty() and Settlements.culture_around(catalogue, overlay, around) in ELVEN_CULTURES

## Of the rooms `flank` standing beside a mass in a hole, the one whose place the mass stands in: an elven one if any is, else the
## first, "" where there is none. The mass's cluster states it as `place` (place_of()), and its lid is built with the window's
## map and overlay (`map_catalogue`, `map_overlay`) like every lid.
static func flank_place(catalogue: MapCatalogue, overlay: MapOverlay, flank: Array) -> String:
	var first: String = ""
	for room: Variant in flank:
		if catalogue == null or not catalogue.rooms.has(str(room)):
			continue
		if is_elven(catalogue, overlay, str(room)):
			return str(room)
		if first.is_empty():
			first = str(room)
	return first

## Whether the room `id` was built by the Elves (PlacePeople, ELVEN_CULTURE). Needs the window's map and
## overlay; a lid built without them, or over something that is not a room, is not elven.
static func is_elven(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if catalogue == null or overlay == null or not catalogue.rooms.has(id):
		return false
	return PlacePeople.kit_culture(catalogue, id) in ELVEN_CULTURES

## How bright the kit's roof colour map is under its roof pieces, once muted (0.56, measured over their UVs): what the plain lid's flat colour is
## scaled by to match it.
const PLAIN_SHADE: float = 0.56

## How much lighter or darker, warmer or cooler this building's roof is than others of its
## covering: one of five steps, from the anchor room, so the materials stay few.
func weathering() -> Color:
	var steps: Array[Color] = [Color(0.9, 0.9, 0.9), Color(0.95, 0.94, 0.92), Color.WHITE,
		Color(1.05, 1.04, 1.02), Color(1.0, 1.02, 1.06)]
	return steps[absi(("weather:" + anchor_id).hash()) % steps.size()]

## Now and then a chimney on a house: a stack of stone rising through one slope near the ridge,
## on a small building thatched or shingled -- a slate roof here is a hall or an elven house.
## It stands on the roof, well above the eaves, so it never comes near a wall or an arch, and it
## is carried by the roof's own mesh node, so it lifts and fades with the lid.
func add_chimney(covered: Array, anchor: Vector3i, ridge_x: bool, eaves: Dictionary[Vector3i, Array]) -> void:
	if covering == "slate" or covering == "elven" or rooms.size() > 3 or pieces.is_empty() or covered.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = ("chimney:" + anchor_id).hash()
	if rng.randf() > CHIMNEY_CHANCE:
		return
	var cell: Vector3i = covered[rng.randi() % covered.size()]
	var footprint: Rect2 = cell_footprint(eaves.get(cell, [true, true, true, true]))
	var half_across: float = (footprint.size.y if ridge_x else footprint.size.x) * 0.5
	var half_along: float = (footprint.size.x if ridge_x else footprint.size.y) * 0.5
	var along: float = rng.randf_range(-0.45, 0.45) * half_along
	var across: float = rng.randf_range(0.25, 0.4) * half_across * (1.0 if rng.randf() < 0.5 else -1.0)
	# Where the slope is under the stack, by the roof's straight-sided shape: lowest at its
	# outer face, taken as if the roof hipped both ways so that it is never overestimated, and
	# the top a unit over the highest point it covers.
	const WIDTH: float = 0.9
	var low: float = base + rise * (1.0 - maxf((absf(across) + WIDTH * 0.5) / half_across,
		(absf(along) + WIDTH * 0.5) / half_along))
	var high: float = base + rise * (1.0 - maxf(absf(across) - WIDTH * 0.5, 0.0) / half_across)
	var bottom: float = maxf(base + 0.3, low - 0.6)
	var top: float = high + rng.randf_range(0.9, 1.3)
	var stack := ShapeLibrary.make_box(Vector3(WIDTH, top - bottom, WIDTH))
	var cap := ShapeLibrary.make_box(Vector3(WIDTH + 0.2, 0.14, WIDTH + 0.2))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.append_from(stack, 0, Transform3D(Basis(), Vector3(0.0, (top - bottom) * 0.5, 0.0)))
	surface.append_from(cap, 0, Transform3D(Basis(), Vector3(0.0, top - bottom, 0.0)))
	var mesh: ArrayMesh = surface.commit()
	var centre: Vector2 = footprint.get_center()
	var place := Vector3(centre.x, 0.0, centre.y) + (Vector3(along, 0.0, across) if ridge_x else Vector3(across, 0.0, along))
	var view := MeshInstance3D.new()
	view.name = "Chimney"
	view.mesh = mesh
	var material: ShaderMaterial = Palette.shade(null, Color(0.42, 0.40, 0.37) * weathering(), 1.0, 0.0, Palette.DETAIL_ROCK)
	view.material_override = material
	view.set_meta("opaque_material", material)
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# In the roof node's frame: the roof mesh sits at the building's origin, with its eaves at
	# `base`, and lift() moves that node, so the stack goes with it.
	var roof: MeshInstance3D = pieces[0]
	view.position = offset(cell - anchor) + place + Vector3(0.0, bottom, 0.0) - roof.position
	roof.add_child(view)

## A board round the outside of the eaves, from just under the tops of the walls up to the
## lid.
##
## A lid clear of its walls leaves a slot between the two, and from a low camera the slot
## was a strip of lit room showing under every roof. Real eaves have a board there. It
## stands outside the wall's outer face rather than on the wall, where the arch over a
## doorway would come up through it, and only where the eaves reach out: over the house next
## door or rising ground there are no eaves and nothing to close.
##
## Built a unit tall and stretched to the gap, so that when fit() lifts the lid the board
## grows down to the walls again instead of rising with it.
func build_fascia(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, look: Dictionary) -> void:
	var walls: float = wall_height()
	if walls <= 0.0 or base - walls < FASCIA_MIN:
		return
	var sides: Array[Vector3] = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	var half: float = Grid.SIZE / 2.0
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any: bool = false
	for cell: Vector3i in cells:
		var reach: Array = eaves.get(cell, [true, true, true, true])
		var open: Array[bool] = []
		for side: int in range(4):
			open.append(bool(reach[side]) and not present.has(cell + Grid.OFFSETS[side]))
		var origin: Vector3 = offset(cell - anchor)
		for side: int in range(4):
			if not open[side]:
				continue
			var normal: Vector3 = sides[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			# Carried round a corner to meet the board on the next side, where there is one.
			var before: float = FASCIA_OUT if open[sides.find(-tangent)] else 0.0
			var after: float = FASCIA_OUT if open[sides.find(tangent)] else 0.0
			var plane: Vector3 = origin + normal * (half + FASCIA_OUT)
			var a: Vector3 = plane - tangent * (half + before)
			var b: Vector3 = plane + tangent * (half + after)
			quad(surface, a, b, b + Vector3.UP, a + Vector3.UP)
			any = true
	if not any:
		return
	var board: ArrayMesh = surface.commit()
	# Weathered timber, darker than the thatch it is under; shared by every board of that colour (MaterialLibrary),
	# and faded through a copy of it (set_faded()).
	var material: StandardMaterial3D = MaterialLibrary.standard((look.get("gable", Color(0.5, 0.45, 0.38)) as Color) * 0.5,
		0.95, MaterialLibrary.CULL_OFF)
	add_mesh(board, material, "Fascia")
	fascia = pieces.back()
	fascia_bottom = walls - FASCIA_MIN
	fascia.position.y = fascia_bottom
	# An elven lid's eave edge turns up over the eave line (elven_height()), and the board reaches up under it, just
	# short of the slope where it stands, so no slot of lit room shows between the two.
	fascia_extra = ELVEN_KICK * 0.9 if covering == "elven" and kit.is_empty() else 0.0
	fascia.scale.y = base + fascia_extra - fascia_bottom

## The ground one cell's lid covers, around the middle of the cell in world X and Z: the
## cell itself, and an eave past each side that has room for one. `reach` is per side, in
## Grid.SIDES order.
static func cell_footprint(reach: Array) -> Rect2:
	var half: float = Grid.SIZE / 2.0
	var west: float = half + (EAVE if bool(reach[0]) else 0.0)
	var north: float = half + (EAVE if bool(reach[1]) else 0.0)
	var east: float = half + (EAVE if bool(reach[2]) else 0.0)
	var south: float = half + (EAVE if bool(reach[3]) else 0.0)
	# Map north is the world's -Z.
	return Rect2(-west, -north, west + east, north + south)

## An elven lid (ELVEN_CULTURE): one ridge the long way, as the plain lid has, with a gable of pale stone
## wherever the ridge reaches the end of the building -- the Elves' houses in the pictures are gabled, where
## the kit's pieces hip their ends -- in grey slate, its slopes curving: steep under the ridge, easing out
## towards the eaves and turning up at their edge where the eave reaches out (elven_height()). Past a gable
## the slopes reach out over it by an eave, as they do over the walls, a board of pale wood along their
## edge and a slender spire at its peak.
##
## Its eaves stay clear of the walls: nothing of it comes below `base`, the curve keeping to the eave line
## and the ridge and the boards stopping there. Towards a cell of the same building, or where there is no
## room for an eave (MapBuildings.eave_reaches()), a slope ends on the boundary at the eave line without the
## upturn, so two slopes meeting in a valley meet at one height, and the house next door is not reached
## over. Like any lid it is the window's to fade and take off (set_faded(), take_off()).
func build_elven_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary) -> void:
	var half: float = Grid.SIZE / 2.0
	# Map north is the world's -Z: a ridge along map north runs along FORWARD, and the slopes of a ridge
	# along X face north and south.
	var along: Vector3 = Vector3.RIGHT if ridge_x else Vector3.FORWARD
	var across: Vector3 = Vector3.FORWARD if ridge_x else Vector3.RIGHT
	var along_step: Vector3i = Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	var across_step: Vector3i = Vector3i(0, 1, 0) if ridge_x else Vector3i(1, 0, 0)
	var slopes := SurfaceTool.new()
	slopes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gables := SurfaceTool.new()
	gables.begin(Mesh.PRIMITIVE_TRIANGLES)
	var trim := SurfaceTool.new()
	trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_gable: bool = false
	finials.clear()
	for cell: Vector3i in cells:
		var origin: Vector3 = offset(cell - anchor)
		var reach: Array = eaves.get(cell, [true, true, true, true])
		# Per side across the ridge (-1, +1): how far the slope reaches out from the ridge, and whether its eave
		# reaches out past the wall and turns up.
		var span: Dictionary[int, float] = {}
		var kicked: Dictionary[int, bool] = {}
		for way: int in [-1, 1]:
			var step: Vector3i = across_step * way
			var out: bool = not present.has(cell + step) and bool(reach[Grid.OFFSETS.find(step)])
			kicked[way] = out
			span[way] = half + (EAVE if out else 0.0)
		# Per end along it: whether the building stops there (a gable), and how far the slopes reach past it.
		var gabled: Dictionary[int, bool] = {}
		var past: Dictionary[int, float] = {}
		for end: int in [-1, 1]:
			var step: Vector3i = along_step * end
			gabled[end] = not present.has(cell + step)
			past[end] = EAVE if gabled[end] and bool(reach[Grid.OFFSETS.find(step)]) else 0.0
		var low: float = -(half + past[-1])
		var high: float = half + past[1]
		for way: int in [-1, 1]:
			var facing: Vector3 = Vector3.UP + across * float(way)
			for i: int in range(ELVEN_STEPS):
				var p0: Vector3 = slope_point(origin, across, way, span[way], kicked[way], float(i) / ELVEN_STEPS)
				var p1: Vector3 = slope_point(origin, across, way, span[way], kicked[way], float(i + 1) / ELVEN_STEPS)
				facing_quad(slopes, p0 + along * low, p0 + along * high, p1 + along * high, p1 + along * low, facing)
		for end: int in [-1, 1]:
			if not gabled[end]:
				continue
			any_gable = true
			var out_dir: Vector3 = along * float(end)
			# The gable stands just inside the board closing the eaves (build_fascia()), over the wall's outer face,
			# where the slopes reach out past it; on the boundary where they do not.
			var plane: Vector3 = origin + out_dir * (half + (FASCIA_OUT - 0.03 if past[end] > 0.0 else 0.0))
			add_gable(gables, plane, across, span, kicked, out_dir)
			# The board along the slopes' edge, and the spire at the peak.
			var edge: Vector3 = origin + out_dir * ((high if end > 0 else -low) + 0.02)
			for way: int in [-1, 1]:
				for i: int in range(ELVEN_STEPS):
					var p0: Vector3 = slope_point(edge, across, way, span[way], kicked[way], float(i) / ELVEN_STEPS)
					var p1: Vector3 = slope_point(edge, across, way, span[way], kicked[way], float(i + 1) / ELVEN_STEPS)
					var lift0: Vector3 = Vector3.UP * BARGE_LIFT
					# Hanging under the slope's edge, but never below the eave line.
					var drop0: Vector3 = Vector3(p0.x, maxf(p0.y - BARGE_DEPTH, base), p0.z)
					var drop1: Vector3 = Vector3(p1.x, maxf(p1.y - BARGE_DEPTH, base), p1.z)
					facing_quad(trim, p0 + lift0, p1 + lift0, drop1, drop0, out_dir)
					var inward: Vector3 = -out_dir * BARGE_WIDTH
					facing_quad(trim, p0 + lift0, p1 + lift0, p1 + lift0 + inward, p0 + lift0 + inward, Vector3.UP + across * float(way))
			var peak: Vector3 = edge - out_dir * (BARGE_WIDTH * 0.5) + Vector3.UP * (base + rise + BARGE_LIFT - 0.1)
			add_finial(trim, peak)
			finials.append(peak)
	add_surface(slopes, Palette.both(covering_material(look, null)), "Slopes")
	if any_gable:
		add_surface(gables, Palette.both(Palette.shade(null, ELVEN_GABLE, 1.0, 0.0, Palette.DETAIL_NONE)), "Gables")
		add_surface(trim, Palette.both(Palette.shade(null, ELVEN_TRIM * weathering(), 1.0, 0.0, Palette.DETAIL_NONE)), "Trim")
	build_fascia(cells, present, eaves, anchor, look)

## The height over the eave line of an elven slope `s` of the way up it, 0 at its eave and 1 at the ridge:
## the straight pitch with ELVEN_SAG of it taken out of the middle, so it is steep under the ridge and eases out
## towards the eaves, and, where its eave reaches out (`kicked`), ELVEN_KICK more at the edge, fading out a
## little way up, so that the edge turns up as the pictures' eaves do. Never below the eave line, and `rise` at
## the ridge either way.
func elven_height(s: float, kicked: bool) -> float:
	var height: float = rise * ((1.0 - ELVEN_SAG) * s + ELVEN_SAG * s * s)
	if kicked:
		height += ELVEN_KICK * pow(1.0 - s, 4.0)
	return height

## A point of an elven slope `s` of the way from its eave to its ridge, on the side `way` (-1 or +1) of the ridge,
## over the line through `origin` the ridge runs along.
func slope_point(origin: Vector3, across: Vector3, way: int, span: float, kicked: bool, s: float) -> Vector3:
	return origin + across * float(way) * span * (1.0 - s) + Vector3.UP * (base + elven_height(s, kicked))

## An elven gable in the plane through `plane` facing `out_dir`: from the eave line up to the slopes' underside,
## across as far as the wall's outer face where an eave reaches out over it and to the boundary where none does.
## A fan from the middle of its foot, which sees the whole of the curve over it.
func add_gable(surface: SurfaceTool, plane: Vector3, across: Vector3, span: Dictionary[int, float],
		kicked: Dictionary[int, bool], out_dir: Vector3) -> void:
	var half: float = Grid.SIZE / 2.0
	var outline: Array[Vector3] = []
	for way: int in [-1, 1]:
		var reach: float = minf(half + (FASCIA_OUT - 0.03 if kicked[way] else 0.0), span[way])
		var from: float = 1.0 - reach / span[way]
		var points: Array[Vector3] = [plane + across * float(way) * reach + Vector3.UP * base]
		points.append(slope_point(plane, across, way, span[way], kicked[way], from))
		for i: int in range(1, ELVEN_STEPS + 1):
			var s: float = float(i) / ELVEN_STEPS
			if s > from + 0.001:
				points.append(slope_point(plane, across, way, span[way], kicked[way], s))
		if way > 0:
			points.reverse()
			points.remove_at(0)
		outline.append_array(points)
	var foot: Vector3 = plane + Vector3.UP * base
	for j: int in range(outline.size() - 1):
		facing_triangle(surface, foot, outline[j], outline[j + 1], out_dir)

## A slender spire standing on `foot`: a six-sided collar and the spire tapering to a point over it.
static func add_finial(surface: SurfaceTool, foot: Vector3) -> void:
	const SIDES: int = 6
	var collar: Vector3 = foot + Vector3.UP * FINIAL_COLLAR
	var apex: Vector3 = foot + Vector3.UP * FINIAL_HEIGHT
	for i: int in range(SIDES):
		var d0 := Vector3(cos(TAU * i / SIDES), 0.0, sin(TAU * i / SIDES))
		var d1 := Vector3(cos(TAU * (i + 1) / SIDES), 0.0, sin(TAU * (i + 1) / SIDES))
		var out: Vector3 = d0 + d1
		facing_quad(surface, foot + d0 * FINIAL_COLLAR_RADIUS, foot + d1 * FINIAL_COLLAR_RADIUS,
			collar + d1 * FINIAL_COLLAR_RADIUS, collar + d0 * FINIAL_COLLAR_RADIUS, out)
		facing_quad(surface, collar + d0 * FINIAL_COLLAR_RADIUS, collar + d1 * FINIAL_COLLAR_RADIUS,
			collar + d1 * FINIAL_RADIUS, collar + d0 * FINIAL_RADIUS, Vector3.UP)
		facing_triangle(surface, collar + d0 * FINIAL_RADIUS, collar + d1 * FINIAL_RADIUS, apex, out)

## A triangle whose normal looks towards `toward`, whichever way round its corners come; nothing for one with
## no area.
static func facing_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, toward: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a)
	if normal.length_squared() < 1e-10:
		return
	if normal.dot(toward) < 0.0:
		triangle(surface, a, c, b)
	else:
		triangle(surface, a, b, c)

static func facing_quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	facing_triangle(surface, a, b, c, toward)
	facing_triangle(surface, a, c, d, toward)

## The lid as plain geometry, for a checkout without the town kit's roof pieces: one ridge the long way,
## with a gable wherever it reaches the edge of the footprint. Covered as the kit's lid is (TODO 4.4: "a lid
## varies only in pitch, not in its covering, and it takes no snow"): in its covering's colour and grain,
## a shade of its own (covering_material()), through the palette shader, so that it takes the snow as the
## kit's does, and drawn from both faces, since from under the eaves the slope is seen from below.
func build_plain_roof(cells: Array, present: Dictionary[Vector3i, bool],
		eaves: Dictionary[Vector3i, Array], anchor: Vector3i, ridge_x: bool, look: Dictionary) -> void:
	var slopes := SurfaceTool.new()
	slopes.begin(Mesh.PRIMITIVE_TRIANGLES)
	var gables := SurfaceTool.new()
	gables.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any_gable: bool = false
	for cell: Vector3i in cells:
		var origin: Vector3 = offset(cell - anchor)
		any_gable = add_cell(slopes, gables, origin, cell, present, ridge_x,
			eaves.get(cell, [true, true, true, true])) or any_gable
	add_surface(slopes, Palette.both(covering_material(look, null)), "Slopes")
	if any_gable:
		add_surface(gables, Palette.both(Palette.shade(null, look.get("gable", Color(0.58, 0.53, 0.45)) as Color, 1.0, 0.0,
			Palette.DETAIL_NONE)), "Gables")
	add_chimney(cells, anchor, ridge_x, eaves)

## A cell's position relative to the building's anchor, in the window's own space.
static func offset(step: Vector3i) -> Vector3:
	return Vector3(step.x * Grid.SIZE, step.z * Grid.LEVEL_HEIGHT, -step.y * Grid.SIZE)

## One cell's worth of roof. Returns whether it needed a gable.
func add_cell(slopes: SurfaceTool, gables: SurfaceTool, origin: Vector3, cell: Vector3i,
		present: Dictionary[Vector3i, bool], ridge_x: bool, reach: Array = [true, true, true, true]) -> bool:
	var half: float = Grid.SIZE / 2.0
	# `along` runs with the ridge, `across` up the slope, each the world way of its map step: map north (+y) is the
	# world's -Z, so a ridge along map north runs along FORWARD and the slopes of a ridge along X face north and south.
	# Both were BACK, which put a north ridge's gables on the wrong end of each cell -- over a house of two rooms, both
	# in the middle -- and looked for a joined neighbour on the far side from the eave it took off.
	var along := Vector3.RIGHT if ridge_x else Vector3.FORWARD
	var across := Vector3.FORWARD if ridge_x else Vector3.RIGHT
	var along_step := Vector3i(1, 0, 0) if ridge_x else Vector3i(0, 1, 0)
	var across_step := Vector3i(0, 1, 0) if ridge_x else Vector3i(1, 0, 0)
	var ridge: Vector3 = origin + Vector3.UP * (base + rise)
	var gabled: bool = false
	for side: float in [-1.0, 1.0]:
		# No overhang towards a neighbour of the same building: their eaves would cross. Nor
		# where MapBuildings says there is no room for one. `across` is north with the ridge
		# along X and east with it along map north, so the side's index (Grid.SIDES:
		# west, north, east, south) follows.
		var joined: bool = present.has(cell + across_step * int(side))
		var index: int = (3 if side < 0.0 else 1) if ridge_x else (0 if side < 0.0 else 2)
		var overhang: bool = not joined and bool(reach[index])
		var eave: Vector3 = origin + across * side * (half + (EAVE if overhang else 0.0)) + Vector3.UP * base
		var a: Vector3 = eave - along * half
		var b: Vector3 = eave + along * half
		var c: Vector3 = ridge + along * half
		var d: Vector3 = ridge - along * half
		# Wound so the face looks up and outwards, whichever side of the ridge it is. The
		# other way round the slopes are lit from underneath and a town is a row of black
		# rectangles, which is what they were the first time. Which way that is depends on
		# the ridge's direction as well as the side, so it is found from the face itself.
		if (b - a).cross(c - a).dot(Vector3.UP + across * side) > 0.0:
			quad(slopes, a, b, c, d)
		else:
			quad(slopes, b, a, d, c)
	for end: float in [-1.0, 1.0]:
		if present.has(cell + along_step * int(end)):
			continue
		gabled = true
		var face: Vector3 = origin + along * end * half
		var left: Vector3 = face - across * half + Vector3.UP * base
		var right: Vector3 = face + across * half + Vector3.UP * base
		var peak: Vector3 = face + Vector3.UP * (base + rise)
		if (right - left).cross(peak - left).dot(along * end) > 0.0:
			triangle(gables, left, right, peak)
		else:
			triangle(gables, right, left, peak)
	return gabled

static func quad(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	triangle(surface, a, b, c)
	triangle(surface, a, c, d)

static func triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	for point: Vector3 in [a, b, c]:
		surface.set_normal(normal)
		surface.add_vertex(point)

## Adds the plain lid's `surface`, drawn in `material` -- from both faces (Palette.both()): from under the
## eaves the slope is seen from below, and a one-sided roof is a hole in the ceiling from in there.
func add_surface(surface: SurfaceTool, material: Material, label: String) -> void:
	var mesh: ArrayMesh = surface.commit()
	if mesh == null or mesh.get_surface_count() == 0:
		return
	add_mesh(mesh, material, label)

func label_of(piece: Node) -> String: return labels[pieces.find(piece)] if pieces.has(piece) else str(piece.name)

func add_mesh(mesh: Mesh, material: Material, label: String) -> void:
	var view := MeshInstance3D.new()
	view.name = label
	view.mesh = mesh
	view.material_override = material
	view.set_meta("opaque_material", material)
	# No shadow: the plain lid is one surface drawn from both sides and shadowed itself (every roof in Bree came out black); the
	# pack's pieces could cast one, but a town where half the roofs do and half do not is worse than one where none do.
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	pieces.append(view)
	labels.append(label)

## Takes the lid off for the character standing under it, or puts it back. A smial keeps its front, its way out (the user: "the way
## out is not rendered. Only when i start walking out, the door and only door appears for a moment.").
func take_off(inside: bool) -> void:
	if house_inside or turf_front.is_empty():
		visible = house_inside or not inside
		return
	visible = true
	for piece: MeshInstance3D in pieces:
		piece.visible = not inside or label_of(piece) in FRONT_PARTS

## Whether a smial's front stands between the camera at `eye` and the character inside at `focus`: the
## camera out in front of it and the character behind it, which is when a wall fades too.
func front_blocks(eye: Vector3, focus: Vector3) -> bool:
	if house_inside or turf_front.is_empty():
		return house_inside and ModelSight.covers(pieces, eye, focus)
	var at: Vector3 = global_transform * _front_at
	var out: Vector3 = (global_transform.basis * _front_out).normalized()
	return (eye - at).dot(out) > 0.0 and (focus - at).dot(out) < 0.0

## See-through, for a lid between the camera and whoever it is following.
func set_faded(value: bool) -> void:
	if value == faded:
		return
	faded = value
	for piece: MeshInstance3D in pieces:
		var material: Material = piece.get_meta("opaque_material") as Material
		piece.material_override = Chamber.translucent_copy(material) if value else material
		# A chimney rides on its roof and fades with it.
		for part: Node in piece.get_children():
			var stack := part as MeshInstance3D
			if stack != null and stack.has_meta("opaque_material"):
				var own: Material = stack.get_meta("opaque_material") as Material
				stack.material_override = Chamber.translucent_copy(own) if value else own

## Whether this lid is in the way of a look from `from` at `to`: it stands in the cone from the camera to the figure
## (SightCone.covers_box(), the leaves' rule) -- between them and within the cone's radius of the line, never behind the
## figure or beside the cone. A roof's plane is horizontal and separates the camera from the ground everywhere, so a wall's
## plane test does not serve; the cone is the question. A lid the camera is under or inside always counts. The cone's
## radius is a room's, at the lid's drawn scale: a miniature's lid reached over all of Archet at full size (FIX.614).
## It was a box widened by 6 round the segment, and a second rule (`looms`: every lid within 26 units of the figure at
## close zoom, any side) faded lids behind and beside the figure (FIX.672).
func blocks(from: Vector3, to: Vector3) -> bool:
	if pieces.is_empty():
		return false
	var scale: float = clampf(global_transform.basis.x.length(), 0.001, 1.0)
	return SightCone.covers_box(from, to, SightCone.radius(scale, false), global_transform * extent)
