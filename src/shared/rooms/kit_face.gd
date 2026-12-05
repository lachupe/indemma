class_name KitFace
extends RefCounted
## The kit facts of one face of a closed side, as the room's own builders read them (RoomSides.build_side()'s `kit`,
## MapRoomView.build_cave_boundary(), RoomMaterials.dress_walls()), from the map alone: the one reading the edge bake writes
## (bake/steps/bake_edges.gd: `kit_a`, `kit_b` on the edges of data/world/edges.json.gz, and the wall kits' files as the
## file's `kit_table`) and the bake lays kit modules from (bake/side_kits.py), FEAT.67 P2.2 S3.3. Shared by the bake and the
## game, so the two cannot read a face two ways.
##
## Sub-step B1 (the user, 2026-11-08: Q1 the world's land only, Q4 through the edge bake, not found.json): the cave kit's rock
## (MapPresentation.cave_masonry(): a tunnel's or a cavern's sides, a room whose masonry is natural or hewn, and the side of a
## room beside one). Sub-step B2: dressed stone (build_side(): a "stone" side, or a closed "rock" side of a room indoors, in the
## room's masonry), a building's walls where the room is built (Q2: the room-high wall only where one side is a building or a
## cave; a stone side between two rooms of the open land is the bake's low field wall). S3.4 C1: a room of a local frame (an instance,
## a hidden place, a legend's home, a space entered up or down) has its faces' facts too, read the same way: bake/side_frames.py lays them
## in the frame's own coordinates; a room drawn smaller than its cell too, in the world or a frame (FEAT.210: bake/side_small.py lays its walls at
## its scale). Not here, so the room's own builders keep them: a room up a tree, a side the ground eases across (a climb left as a slope:
## an opening of the map's, sub-step C), a side whose boundary is "none". A town's natural ground (MapPresentation.natural_city(): Rocky Crag
## 1619) has its facts since S4b B6 left every side of a city but its outer walls, gates and entrances to the bake: the rock kit's face
## (cave_masonry(), MAPEDIT.37), the wall FrameGeometry.wall_of() already names ("k"); its outer sides stay the city's (side_city.own_keys()).

const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")

## FIX.441 (the user's FIX.71 rule): the height of the one low course the bake lays instead of the kit's room-high wall, over the floor: a city
## wall top's waist-high parapet (MapPresentation.wall_top(), under 2.0) and the green earth wall's crest (earth_wall_top(), under 1.5).
const PARAPET_LOW: float = 1.6
const CREST_LOW: float = 1.2

## The facts of room `id`'s face of side `side` (the face that looks into `id`), {} where no kit walls the side:
##   cause      "cave" (rock a cave kit builds), "building" (dressed stone of a built room: `built`) or
##              "stone" (dressed stone of a room of the open land)
##   family     the kit's family (CaveRule.FAMILIES: "natural" rock, "worked" stone): the cave's, else the room's masonry
##   hewn       the room's rock was cut by hand (MapRoomView.hewn: every piece the plain one, upright, a little flatter)
##   plain      the face is the family's own pieces in the room's palette: no wall kit, no wall look and no tint
##   built      a roofed room faces the side, this one or one across (roofed_side(), Fable E2): a building's wall, room-high (a wall over a drop stands on its floor)
##   town       (only where true) the built side is a town's own side with no way out and no roofed room at it (FIX.530's town wall): its look is the bake's (FEAT.271 1b)
##   kit        the wall kit the room wears (MapRoomView.wall_kit: its `wall_kit`, the roofed one under a roof), "" for none
##   roofed     a roof or rock is over the room (MapRoomView.walls_roofed)
##   look       its walls' look where it is not the kit's (MaterialRule.wall_look(): timber, rough, earth, canvas, leather)
##   tint       the tint its walls take over the kit's pieces (MaterialRule.wall_tint()), [r, g, b]
##   palette    the room's palette colour, "" for the country's (Palette.for_room()); saturation, -1 for the default
## `narrowed`: the side is a tunnel's way into a cavern (narrows()), walled though its boundary is "none".
static func of(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, narrowed: bool = false) -> Dictionary:
	if id.is_empty() or side < 0 or side >= Grid.SIDES.size() or not catalogue.rooms.has(id):
		return {}
	var layout: MapLayout = catalogue.layout
	# A fall's bottom room (a deathtrap whose words say fall, MapLayout.fall_cell()) is undrawn, wholly: no wall of it on any side (the user,
	# 2026-11-25: "I would make all DT bottom rooms undrawn"); the way into it is the land's drop, the skull post at its lip.
	if RoomFacts.stands_aloft(catalogue, overlay, id) or (layout != null and layout.rooms.has(id) and layout.fall_cell(id)):
		return {}
	# FIX.664 (decided by Fable, 2026-11-26; ADR 0144): a den's or a perch's room (FoundFamily.natural(): a stump, a hollow trunk, a lair,
	# under the wagon; a flet, a tree house) is the land's own ground, no house: no kit wall on any side. Its closed side is the land's, as a
	# world room's rock side is.
	if layout != null and layout.rooms.has(id) and FoundFamily.natural(layout.family_of(layout.space_of(id))):
		return {}
	var beside: Array = layout.beside(id, side)
	for other: Variant in beside:
		if MapElevation.eased_between(layout, id, str(other)) and way_between(catalogue, id, str(other), side):
			return {}
	var said: Dictionary = MapPresentation.boundary(catalogue, overlay, id, side)
	var kind: String = str(said.get("kind", "none"))
	if kind == "none" and not narrowed:
		return {}
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var terrain: String = str(catalogue.field(id, "terrain", "FIELD"))
	# Fable E2 (2026-11-12): a side is a building's wall only where a roofed room faces it, this one or one across (is_indoor(): the sky
	# rule, so a room MMapper calls INDOORS that the game draws under the open sky, outdoors(), is none). A street, a bridge, a green or a
	# gate square is no building by its CITY terrain: it took a room-high town wall on every side without an exit (110559, 1122, Tharbad).
	# A "stone" side between two open rooms is the low field wall, not the room-high one (S4 B5).
	# FIX.530 (decided by Fable, 2026-11-15; the user at Tharbad's streets, 11507, 11535, 11547: "where is northern wall???", "wall east
	# missing"): a town's own side with no way out (boundary()'s `town_side`: nothing else closes it) is the town's wall, its houses' backs,
	# room-high as the walls beside it; an open place of the town (Settlements.open_place(): a balcony, a terrace, a garden) keeps a low one (`low`).
	# FEAT.271 1b (decided by Fable, 2026-11-25): such a side with no roofed room at it is `town` in the facts; the bake decides its look (bake/side_houses.py:
	# a row of house models, the words' course, or nothing), never a kit wall on the open land. The game keeps reading it as built.
	var town_wall: bool = kind == "stone" and bool(said.get("town_side", false))
	var roofed_here: bool = roofed_side(catalogue, overlay, id, beside)
	var built: bool = roofed_here or town_wall
	var cause: String = "cave"
	var family: String = MapPresentation.cave_masonry(catalogue, overlay, id, side, beside)
	if family.is_empty() or not CaveRule.available(family):
		# Above ground a "stone" side is something built, dressed stone in the room's masonry; so is a closed "rock" side under a roof
		# no cave kit claims (build_side(), FIX.333).
		family = str(patch.get("masonry", CaveRule.default_family(terrain)))
		if not (kind == "stone" or kind == "rock" and MapPresentation.is_indoor(catalogue, overlay, id)) or not CaveRule.available(family):
			return {}
		cause = "building" if built else "stone"
	var wears: Dictionary = room_kit(catalogue, overlay, id, patch, family)
	var roofed: bool = bool(wears["roofed"])
	# No kit wall in the open world (the user, 2026-11-25; 15279 Mountain Trail by the Redhorn: "walls of kit all twisted on the western
	# side"): no room of the world grid has a cave kit face, whatever its roof. Its closed side is the land's own (its boundary's rock lip or
	# face where its words or terrain say rock, its course elsewhere, a fall's chasm: 15252 at the Redhorn's foot); a cave is an instance the
	# shell draws (tools/world_caves_spec.py), a cellar or a hollow trunk its building's or model's.
	if cause == "cave" and layout.frame_of(id) == MapLayout.WORLD:
		return {}
	var kit: String = str(wears["kit"])
	var look: String = str(wears["look"])
	var stated: String = str(wears["walls"])
	var materials: Variant = patch.get("materials")
	var tint: Color = MaterialRule.wall_tint(materials, PlacePeople.read_culture(catalogue, id))
	var face: Dictionary = {"cause": cause, "family": family, "hewn": bool(patch.get("hewn", false)),
		"plain": kit.is_empty() and look.is_empty() and tint == Color.WHITE, "built": built, "kit": kit, "roofed": roofed, "look": look,
		"tint": rgb(tint), "palette": str(patch.get("palette", "")), "saturation": float(patch.get("saturation", -1.0))}
	if town_wall and not roofed_here and cause == "building":
		face["town"] = true
	if not stated.is_empty():
		face["walls"] = stated
	if not str(wears["culture"]).is_empty():
		face["culture"] = str(wears["culture"])        # whose doors these are (WaySides.folk_of(): a hobbit's or a troll's door size)
	# A closed "stone" side of a wall top is a low parapet, of the green earth wall's top a low crest, never a room-high wall (FIX.441).
	if kind == "stone":
		if MapPresentation.earth_wall_top(catalogue, overlay, id, layout):
			face["low"] = CREST_LOW
		elif MapPresentation.wall_top(catalogue, overlay, id, layout) or (town_wall and not roofed_here and open_place_side(catalogue, overlay, id, beside)):
			face["low"] = PARAPET_LOW
	return face

## FIX.530: whether a town's side is an open place's (Settlements.open_place()), of room `id` or of a room across it: both faces of
## the side get the same low wall.
static func open_place_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, beside: Array) -> bool:
	if Settlements.open_place(catalogue, overlay, id):
		return true
	for other: Variant in beside:
		if Settlements.open_place(catalogue, overlay, str(other)):
			return true
	return false

## Whether a way crosses side `side` of room `id` to or from room `other` (either room's exit that way): where the ground eases across a
## side, only such a way is left as the land's slope with no kit wall (S4 B4). FIX.616: a closed side of a building over eased ground (Inside an
## Old Windmill 113703 north, In a Tree House 1983 south) kept no wall at all, only the land's rocks and thickets, under its own roof.
static func way_between(catalogue: MapCatalogue, id: String, other: String, side: int) -> bool:
	return catalogue.exits_of(id).has(Grid.SIDES[side]) or catalogue.exits_of(other).has(Grid.SIDES[(side + 2) % 4])

## Whether a roofed room faces a side of room `id`: the room itself or one of `beside`, the rooms across it (of(), E2); a building under
## the open sky counts (Settlements.roofless_building(), FIX.616: a ruin's or a roofless hut's side is its wall, not the land's).
static func roofed_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, beside: Array) -> bool:
	if Settlements.walled_building(catalogue, overlay, id):
		return true
	for other: Variant in beside:
		if catalogue.rooms.has(str(other)) and Settlements.walled_building(catalogue, overlay, str(other)):
			return true
	return false

## FIX.793 S2a, the one owner of what a room's walls wear (the user, 2026-12-02: "we do the same things at multiple places"): its
## `kit` (its patch's `wall_kit`, the roofed one under a roof or rock), its `look` (MaterialRule.wall_look()), whether it is `roofed`
## (WallKitRule.roofed() or the sky rule) and, where a room of masonry `family` "worked" says neither kit nor look, its builders'
## wall, under a roof or the open sky (WallKitRule.built_of(), FIX.793 S2b), the dungeon kit only where its space states `walls` "dungeon" (`walls`: what was stated).
## KitFace.of() (the bake's faces), MapRoomView (its wall rock), RoomMaterials (the kit across a side), KitWarmer and LegendHouse read it here.
static func room_kit(catalogue: MapCatalogue, overlay: MapOverlay, id: String, patch: Dictionary, family: String) -> Dictionary:
	var terrain: String = str(catalogue.field(id, "terrain", "FIELD"))
	var roofed: bool = WallKitRule.roofed(terrain, patch) or RoomSky.look_sky_of(catalogue, overlay, id) != RoomSky.OPEN
	var kit: String = str(patch.get("wall_kit", ""))
	if roofed:
		kit = WallKitRule.under_roof(kit)
	var materials: Variant = patch.get("materials")
	var look: String = MaterialRule.wall_look(materials)
	# FIX.793 S2a (Fable, 2026-12-02): never the family's fallback pack (the dungeon kit's slabs inside Fornost's inn 3926).
	var stated: String = ""
	if family == "worked" and kit.is_empty() and look.is_empty():
		var layout: MapLayout = catalogue.layout
		if layout != null and layout.rooms.has(id):
			stated = str((layout.space(layout.space_of(id)).get("entry", {}) as Dictionary).get("walls", ""))
		var indoor: Array[String] = WallKitRule.built_of(PlacePeople.kit_culture(catalogue, id), roofed, stated)
		kit = indoor[0]
		look = indoor[1]
	# `culture`: who built the room (PlacePeople's kit culture, the people step's record: place.people, O1), the folk its doors are sized for
	# (WaySides.folk_of() reads it back through FolkSize).
	return {"kit": kit, "look": look, "roofed": roofed, "walls": stated, "culture": PlacePeople.kit_culture(catalogue, id)}

## The edge bake's fields of edge record `record` (EdgeTable's dict of an EdgeWay): `outdoors_a`/`outdoors_b` where that face's room is
## outdoors() (S4 B4), `eased` where the ground eases across the side; `kit_a` and `kit_b`, each face's of() where it has facts, on a closed or void edge and on a way through the side (WALLED_KINDS: an opening's doorway in a kit wall, sub-step C,
## with its `doorway()`). With them, what the room's builders work
## out of both faces (RoomMaterials.dress_walls(), MapRoomView.build_end_posts()): each face's `face_kit`, the kit it is built of
## (WallKitRule.face_kit(): a carved elven wall is the plain house wall where the room behind it is roofed); with no room across,
## `outside_kit` and `outside_bare`, the kit of the wall's outer face (WallKitRule.outside_kit(), bare_outside()); and the edge's
## `side_kit`, the kit of what belongs to both rooms, its end posts (WallKitRule.side_kit()).
static func annotate(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary) -> void:
	if not str(record.get("kind", "")) in WALLED_KINDS:
		return
	var narrowing: bool = narrows(catalogue, record)
	for face: String in ["a", "b"]:
		if outdoors(catalogue, overlay, str(record.get(face, ""))):
			record["outdoors_" + face] = true
	var ids: Array = [str(record.get("a", "")), str(record.get("b", ""))]
	if catalogue.rooms.has(ids[0]) and catalogue.rooms.has(ids[1]) and MapElevation.eased_between(catalogue.layout, ids[0], ids[1]) \
			and str(record.get("kind", "")) != EdgeWay.CLOSED and str(record.get("kind", "")) != EdgeWay.VOID:
		record["eased"] = true      # S4 B4: the ground eases across the side (a climb left as a slope, of()): the map's opening, no kit wall
	for face: String in ["a", "b"]:
		var facts: Dictionary = of(catalogue, overlay, str(record.get(face, "")), Grid.SIDES.find(str(record.get("dir_" + face, ""))), narrowing)
		if not facts.is_empty():
			record["kit_" + face] = facts
	var a: Dictionary = record.get("kit_a", {})
	var b: Dictionary = record.get("kit_b", {})
	if a.is_empty() and b.is_empty():
		return
	# FIX.793 S2a: one face of a wall with no kit and no look of its own wears the kit of the face across (the same masonry, under its own roof),
	# never the family's fallback pack: Fornost's 3921:east|3926:west stood numenorean on 3921's face and the dungeon kit's slabs on 3926's.
	if not a.is_empty() and not b.is_empty():
		var a_kit: String = across_kit(a, b)
		var b_kit: String = across_kit(b, a)
		if not a_kit.is_empty():
			a["kit"] = a_kit
			a["plain"] = false
			a["kit_by"] = "across"
		if not b_kit.is_empty():
			b["kit"] = b_kit
			b["plain"] = false
			b["kit_by"] = "across"
	if not a.is_empty():
		a["face_kit"] = WallKitRule.face_kit(str(a["kit"]), bool(b.get("roofed", false)))
		a["pack"] = face_pack(a)
	if not b.is_empty():
		b["face_kit"] = WallKitRule.face_kit(str(b["kit"]), bool(a.get("roofed", false)))
		b["pack"] = face_pack(b)
	if str(record.get("b", "")).is_empty() and not a.is_empty() and (not str(a["kit"]).is_empty() or bool(a["roofed"])):
		record["outside_kit"] = WallKitRule.outside_kit(str(a["kit"]))
		record["outside_bare"] = WallKitRule.bare_outside(str(a["kit"]))
	record["side_kit"] = WallKitRule.side_kit(str(a.get("kit", "")), bool(a.get("roofed", false)), str(b.get("kit", "")), bool(b.get("roofed", false)))
	if str(record.get("kind", "")) != EdgeWay.CLOSED and str(record.get("kind", "")) != EdgeWay.VOID:
		record["narrows"] = narrowing
		record["doorway"] = doorway(record)
	elif void_way(record):
		# w7a: a void face with an exit (an exit to no room of the map) is a way of its one face (bake/side_compose.py void_way()): its doorway
		# decided here as an opening's, its arch way_piece()'s, never one the side stage makes up with none (it stayed a gap).
		record["narrows"] = narrowing
		record["doorway"] = doorway(record.merged({"kind": EdgeWay.OPENING}, true))

## Whether edge `record` is a void face with an exit there and no room across (EdgeTable: an exit to no room of the map, `unmapped`): a way
## of its one face (bake/side_compose.py void_way() reads its `doorway`).
static func void_way(record: Dictionary) -> bool:
	return str(record.get("kind", "")) == EdgeWay.VOID and str(record.get("b", "")).is_empty() and bool(record.get("exit_a", false))

## The keys annotate() writes on an edge record: what EdgeWay.from_dict() keeps of the baked file's edge (`kit_facts`), so the game reads the
## bake's answer (its `doorway` above all) and never works it out again (r8a, the Fable review of FIX.793: the game re-ran annotate()).
const ANNOTATED: PackedStringArray = ["outdoors_a", "outdoors_b", "eased", "kit_a", "kit_b", "outside_kit", "outside_bare", "side_kit",
	"narrows", "doorway"]

static var _memo_lock := Mutex.new()

## w7a/r8a: room `id`'s side `side` as the edge bake records it, annotated: the record the room's own kit builders read the piece in its way
## through from (its `doorway`: MapRoomView.side_doorway(), WayOpenings), so the game and the bake answer from one record. A baked edge
## carries annotate()'s facts from the file (EdgeWay.kit_facts) and is read as it is. An edge made live (EdgeWays.record() under a stamp the
## baked table was not taken under: a hand edit of the overlay, a find; a made-up map with no table) has no baked facts that hold for it, so
## annotate() runs on it here, once for the edge object (both faces share it; a new stamp makes new objects). {} where no edge record is known.
static func side_record(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> Dictionary:
	var ways: EdgeWays = EdgeWays.of(catalogue, overlay)
	var edge: EdgeWay = ways.record(id, Grid.SIDES[side]) if ways != null and side >= 0 and side < Grid.SIDES.size() else null
	if edge == null:
		return {}
	_memo_lock.lock()
	var annotated: bool = edge.annotated
	var facts: Dictionary = edge.kit_facts
	_memo_lock.unlock()
	if not annotated:
		var record: Dictionary = edge.to_dict()
		annotate(catalogue, overlay, record)
		facts = {}
		for key: String in ANNOTATED:
			if record.has(key):
				facts[key] = record[key]
		_memo_lock.lock()
		edge.kit_facts = facts
		edge.annotated = true
		_memo_lock.unlock()
	return edge.to_dict().merged(facts, true)

## The doorway of a way that climbs through kit-walled edge `record` to a raised room beside (WayOpenings.plan(): the side itself may be closed):
## doorway()'s answer for it as the rock's mouth (the kit's own doorway where it has one, else the family's rock with a hole in it, the arch in
## worked stone), with no door or prop of the side's own; the way's own door hangs in it (WayOpenings.hang_way_door()). One chooser: doorway().
static func climb_doorway(record: Dictionary) -> Dictionary:
	if record.get("kit_a", {}).is_empty() and record.get("kit_b", {}).is_empty():
		return {}
	return doorway(record.merged({"kind": EdgeWay.OPENING, "narrows": true, "door": {}, "doorway_prop": {}}, true))

## The piece in the middle of a cave's mouth in `family`: the rock with a hole in it where the family's pack has one, the arch where it has
## not (worked stone). Asked by doorway() alone; the room's builders read doorway()'s `piece`.
static func mouth_piece(family: String) -> String:
	return "gate_rock" if ResourceLoader.exists(CaveRule.ROOT % [str(CaveRule.FAMILIES.get(family, CaveRule.FAMILIES[CaveRule.DEFAULT_FAMILY])), WAY_FILES["gate_rock"]]) else "gate"

## FIX.793 S2a: the kit face `face` takes from the face `other` across its wall, "" where it keeps its own: only a face with neither kit nor look
## of its own, of the masonry the other's kit is built in, under its own roof (WallKitRule.under_roof()).
static func across_kit(face: Dictionary, other: Dictionary) -> String:
	var theirs: String = str(other.get("kit", ""))
	if not str(face.get("kit", "")).is_empty() or not str(face.get("look", "")).is_empty() or theirs.is_empty():
		return ""
	if WallKitRule.base(theirs) != str(face.get("family", "")):
		return ""
	return WallKitRule.under_roof(theirs) if bool(face.get("roofed", false)) else theirs

## Whether room `id` is one MMapper calls INDOORS that the game draws under the open sky (MapPresentation.is_indoor() false: a deathtrap's
## fall, its sky as its words say; a room the overlay gives the sky), FEAT.67 S4 B4; never a building under the open sky
## (Settlements.roofless_building(), FIX.616: a ruin keeps its walls). No kit walls it (of(): a "rock" side not under a roof is
## no building's), so its sides are the land's course, not a plate's: the edge bake writes it as `outdoors_a`/`outdoors_b` and
## bake/side_compose.py plate_pair() reads it, so the bake and the game cannot read the room's sky two ways.
static func outdoors(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	return not id.is_empty() and catalogue.rooms.has(id) and str(catalogue.field(id, "terrain", "")) == "INDOORS" \
		and not Settlements.walled_building(catalogue, overlay, id)

## Whether edge `record` is a way from a tunnel into a cavern (the user, 2026-11-08, R4b: "a tunnel into a cavern: the rock narrows to a mouth
## on the cavern's side"; tunnel to tunnel stays open): its side is walled as the cave's and the way through it is the rock's mouth.
static func narrows(catalogue: MapCatalogue, record: Dictionary) -> bool:
	if not str(record.get("kind", "")) in [EdgeWay.OPEN, EdgeWay.OPENING] or not catalogue.rooms.has(str(record.get("a", ""))) \
			or not catalogue.rooms.has(str(record.get("b", ""))):
		return false
	var terrains: Array = [str(catalogue.field(str(record["a"]), "terrain", "")), str(catalogue.field(str(record["b"]), "terrain", ""))]
	terrains.sort()
	return terrains == ["CAVERN", "TUNNEL"]

## The kinds of edge whose faces a kit may wall: a closed side, and a way through one (the doorway, the gap or the mouth in it, sub-step C).
const WALLED_KINDS: PackedStringArray = [EdgeWay.CLOSED, EdgeWay.VOID, EdgeWay.OPENING, EdgeWay.OPEN, EdgeWay.DRAWN]

## The files of the pieces that stand in a kit wall's way through (CaveKit.PIECES): the doorway, the doorway standing open, the rock's mouth.
const WAY_FILES: Dictionary = {"gate": "gate", "gate_open": "gate-open", "gate_rock": "gate-rock"}

## What stands in the way through kit-walled edge `record` (annotate()), the one chooser of the piece (r8a): the edge bake writes it as the
## edge's `doorway`; bake/side_kits.py and the room's own builders (MapRoomView.build_cave_boundary(), WayOpenings via climb_doorway()) read it:
##   piece   "gate" a door's arch (the side kit's doorway where it has one), "gate_rock" a cave's mouth onto the open (mouth_piece(): the
##           family's arch where it has no rock mouth), "gate_open" an open way in a kit whose doorway stands open (the elven archway,
##           where the edge's `arch` is "elven_open": DoorLook.elven_open(), the user's rule; else a bare gap), "" a bare gap: a door that is a piece of the wall (RoomDoors.leaf_family(): wall, furniture or cloth),
##           an open way in any other kit, a way the words stand an archway prop in; "client" a door's arch the room builds itself (it
##           swaps its own shut and open meshes: WallKitRule.hangs_leaf() false, a MultiMesh piece cannot swap), its file still given here
##   file    the piece's file under assets/ without the extension ("wallkits/elven/gate", "cavekit/gate-rock"), "" for none: way_piece()'s
##   family  the family the side is built in (a cave face's, else a building's, else face a's: bake/side_kits.py family_of())
##   of      the piece whose file `file` is (way_piece()'s: a mouth in a kit with a doorway of its own is that kit's "gate"): what the room's
##           builders make the mesh of (CaveKit.way_source())
##   kit     the kit whose piece stands (way_piece(): its variants of it, a ruin's cracked one, and its clear opening), "" for a pack's
##   opening {width, height, shape} the piece cuts (WayOpening.of(), FIX.922): what the leaf and window are sized from; absent for a gap
##   arch    the file of the side's arch, way_piece()'s "gate" (FIX.793 T2): a way with no leaf that is the kit's arch is decided here
##           (piece "gate"); bake/side_kits.py doorless() and the room's builders read this answer and decide nothing (r8a)
## A secret's doorway is not framed (the user, 2026-11-08, D4: never a built frame on a natural face): the bake runs its wall whole.
static func doorway(record: Dictionary) -> Dictionary:
	var faces: Array = [record.get("kit_a", {}), record.get("kit_b", {})]
	var family: String = ""
	for cause: String in ["cave", "building", "stone"]:
		for face: Variant in faces:
			if family.is_empty() and not (face as Dictionary).is_empty() and str((face as Dictionary).get("cause", "")) == cause:
				family = str((face as Dictionary)["family"])
	var door: Dictionary = record.get("door", {}) if record.get("door", {}) is Dictionary else {}
	var mouth: bool = bool(record.get("narrows", false))
	for closure: String in ["closure_a", "closure_b"]:
		mouth = mouth or bool((record.get(closure, {}) as Dictionary).get("mouth", false))
	var made: String = str(door.get("family", ""))
	if made.is_empty() and str(door.get("look", "")) in ["cloth", "barred"]:
		made = str(door["look"])   # a nameless door's words: a hanging hangs flush, bars hang in the arch (RoomDoors.made_on(), FEAT.144 T1b)
	var wall: bool = made in ["wall", "furniture", "cloth"] or made == "rock" and MapPresentation.door_wall(str(door.get("named", ""))) \
		or MapPresentation.seamless_door({"door_flags": door.get("flags", [])})
	var arch: Dictionary = way_piece(record, family, "gate")
	var open_arch: Dictionary = way_piece(record, family, "gate_open")
	var piece: String = ""
	if door.is_empty() and doorway_prop_stands(record):
		pass        # r8a: an archway the way's words stand in the gap (its prop, FEAT.144) is the doorway: no arch of the kit round it, no mouth
	elif mouth:
		piece = mouth_piece(family)
	elif not door.is_empty() and not wall:
		piece = "gate"
	elif bool(open_arch["own"]):
		# A kit whose doorway stands open (the elven kits): its archway only where the edge's arch is the elven open one (EdgeWays.lay_looks():
		# DoorLook.elven_open(), the user's rule with its exceptions: none over water, none where the words say the side is open, none on a
		# wide street, outside a city only an exit's way); elsewhere a bare gap, never the kit's arch by B11b (r8b: every open way through an
		# elven wall stood it). The edge's `arch` and its doorway agree by construction.
		if str((record.get("arch", {}) as Dictionary).get("kind", "")) == "elven_open":
			piece = "gate_open"
	elif door.is_empty() and not str(arch["file"]).is_empty():
		# FIX.793 T2, decided here alone (bake/side_kits.py doorless() only reads it, r8a): a way with no leaf through a kit's wall, a road,
		# water or plain, is the kit's own arch (S4b B11b); an open way whose closure is "stone" (a wall with the way as its opening:
		# FEAT.144 T11/T12) is the side's arch.
		var kind: String = str(record.get("kind", ""))
		var stone: bool = false
		for closure: String in ["closure_a", "closure_b"]:
			stone = stone or str((record.get(closure, {}) as Dictionary).get("kind", "")) == "stone"
		if bool(arch["own"]) and kind in [EdgeWay.OPENING, EdgeWay.DRAWN, EdgeWay.OPEN] or kind == EdgeWay.OPEN and stone:
			piece = "gate"
	if piece.is_empty():       # a gap: whose doorway it would be (the arch's kit, else the side's)
		var whose: String = str(arch["kit"]) if not str(arch["kit"]).is_empty() else str(record.get("side_kit", ""))
		return {"piece": "", "file": "", "family": family, "kit": whose, "arch": str(arch["file"])}
	var stands: Dictionary = way_piece(record, family, piece)
	if str(stands["file"]).is_empty():
		return {"piece": "", "file": "", "family": family, "kit": "", "arch": ""}      # no piece is the side's answer: a bare gap, never a pack's
	# "client": the room builds the doorway itself (it swaps its own shut and open meshes); its file is still this answer's.
	var named: String = "client" if piece == "gate" and not mouth and bool(open_arch["own"]) and not WallKitRule.hangs_leaf(str(open_arch["kit"])) else piece
	# FIX.922 F4 (slice 5): a kit that draws its doorway with one of several files (a ruin's cracked one, the defiled one: WallKitRule.variant(),
	# by the edge) has it chosen HERE, before the opening is written, so the opening is of the file that stands; bake/side_kits.py door_mesh()
	# draws the file as given (its own pick by seed, after the opening, left a slit: dwarven_defiled/gate 1.6 x 3.2 against dwarven/gate 1.5 x 3.05).
	var file: String = str(stands["file"])
	if bool(stands["own"]):
		var varied: String = WallKitRule.variant(str(stands["kit"]), str(stands["piece"]), str(record.get("key", "")))
		if not varied.is_empty() and varied != WallKitRule.PLAIN:
			file = (WallKitRule.ROOT % varied).trim_prefix("res://assets/").trim_suffix(".glb")
	# FIX.922: the opening the piece cuts (WayOpening.of(), measured on its model), written once here beside it: the way's window, its
	# leaf's size and shape are read from it (WaySides.row()), never chosen again.
	return {"piece": named, "file": file, "family": family, "kit": str(stands["kit"]), "arch": str(arch["file"]),
		"of": str(stands["piece"]), "opening": WayOpening.of(file), "drawn": WayOpening.drawn_file(file)}

## FIX.922 review F3: the edge records whose doorway names a piece's file and no measured opening (WayOpening.of() knows none): one line
## each, naming the file. The edge bake stops on them (bake/steps/bake_edges.gd), so a piece the table lacks is a red, never a leaf sized
## from the folk's door in its place (WaySides.row() falls back to door_window() only where no piece stands). [] when every piece is known.
static func doorway_problems(records: Array) -> PackedStringArray:
	var found := PackedStringArray()
	for record: Variant in records:
		var doorway: Variant = (record as Dictionary).get("doorway") if record is Dictionary else null
		if not doorway is Dictionary or str((doorway as Dictionary).get("file", "")).is_empty():
			continue
		var opening: Variant = (doorway as Dictionary).get("opening")
		if not opening is Dictionary or (opening as Dictionary).is_empty():
			found.append("%s: doorway piece %s has no measured opening (data/doorway_openings.json: run tools/doorway_openings.py; FIX.922)"
				% [str((record as Dictionary).get("key", "")), str((doorway as Dictionary)["file"])])
	return found

## Whether the way's words stand a doorway prop in its gap (`doorway_prop`, an archway: FEAT.144) that is not dropped: it is the doorway, no
## arch of the kit round it, no mouth (doorway()).
static func doorway_prop_stands(record: Dictionary) -> bool:
	var prop: Dictionary = record.get("doorway_prop", {}) if record.get("doorway_prop") is Dictionary else {}
	return not prop.is_empty() and not bool(prop.get("dropped", false))

## FIX.793 T2, the one answer to which file stands for way piece `piece` ("gate", "gate_rock", "gate_open") in kit-walled edge `record` built in
## `family` (the user, 2026-12-02: "we do the same things at multiple places"): {"file" under assets/ without the extension, "kit" whose piece it
## is ("" for a pack's), "own" (a wall kit's own piece), "piece" the piece whose file it is (a mouth's may be the kit's "gate")}. The one chooser:
## the edge bake (doorway()) and the room's own kit builders (MapRoomView.build_cave_boundary(), WayOpenings: CaveKit.way_source()) read it. The side's kits in turn (its `side_kit`, then each face's own, room_kit()'s): the first
## of the side's family with the piece; a rock's mouth in a kit with a doorway of its own and no rock mouth is that doorway (the orcs' hacked
## opening, D3b). Else a face's walls' look's doorway ("look/<look>/gate": WallPieces builds it, no file). Else a pack's, only where it is the face's answer, as bake/side_kits.py own_module() for walls: the cave kit's where the side or
## a face is natural rock or wears a rock kit (cut_rock, dwarven_cut, orcish: base natural); the dungeon kit's where a face's place states
## `walls` "dungeon" (OverlaySchema.SPACE_WALLS); else none, a bare gap (never the family's fallback pack: 1020|1021's dwarven_ruined way and the
## mannish halls cut into Moria's rock stood the dungeon kit's gate).
static func way_piece(record: Dictionary, family: String, piece: String) -> Dictionary:
	var faces: Array = [record.get("kit_a", {}), record.get("kit_b", {})]
	var kits: Array[String] = [str(record.get("side_kit", ""))]
	for face: Variant in faces:
		kits.append(str((face as Dictionary).get("kit", "")))
	for wanted: String in ([piece, "gate"] if piece == "gate_rock" else [piece]):
		for kit: String in kits:
			if not kit.is_empty() and WallKitRule.base(kit) == family and WallKitRule.has_piece(kit, wanted):
				return {"file": WallKitRule.path_of(kit, wanted).trim_prefix("res://assets/").trim_suffix(".glb"), "kit": kit, "own": true, "piece": wanted}
	if piece == "gate_open":
		return {"file": "", "kit": "", "own": false, "piece": piece}
	if piece == "gate":
		for face: Dictionary in by_cause(faces):
			if not str(face.get("look", "")).is_empty():
				# its walls' look's doorway (RoomMaterials.dress_walls(), WallPieces), the face the way is built for first (a cave's, a building's,
				# else a's: bake/side_kits.py door_mesh() draws this file and chooses no face of its own, r8a)
				return {"file": "look/%s/gate" % str(face["look"]), "kit": "", "own": false, "piece": piece}
	var packs: Array[String] = [CaveRule.FAMILIES["natural"] if family == "natural" else ""]
	for face: Variant in faces:
		packs.append(face_pack(face as Dictionary))
	var pack: String = CaveRule.FAMILIES["natural"] if CaveRule.FAMILIES["natural"] in packs \
		else CaveRule.FAMILIES["worked"] if CaveRule.FAMILIES["worked"] in packs else ""
	if pack.is_empty() or not ResourceLoader.exists(CaveRule.ROOT % [pack, WAY_FILES[piece]]):
		return {"file": "", "kit": "", "own": false, "piece": piece}
	return {"file": "%s/%s" % [pack, WAY_FILES[piece]], "kit": "", "own": false, "piece": piece}

## Kit faces `faces` ([kit_a, kit_b]) in the order a way through them is built for: a cave's face, a building's, then the rest, a before b
## (doorway()'s family, bake/side_kits.py chosen_face()); the empty ones left out.
static func by_cause(faces: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cause: String in ["cave", "building", ""]:
		for face: Variant in faces:
			var facts: Dictionary = face
			if not facts.is_empty() and not out.has(facts) and (cause.is_empty() or str(facts.get("cause", "")) == cause):
				out.append(facts)
	return out

## r8a (FIX.793 finding 8), the one answer to which pack is a kit face's own where no kit piece is (a way's piece here, a wall's module in
## bake/side_kits.py own_module(), which reads it as the face's `pack` annotate() writes): the cave kit where the face is natural rock or wears
## a rock kit (cut_rock, dwarven_cut, orcish: base natural); the dungeon kit where its place states `walls` "dungeon"
## (OverlaySchema.SPACE_WALLS); "" else (never the family's fallback pack).
static func face_pack(face: Dictionary) -> String:
	if face.is_empty():
		return ""
	if str(face.get("family", "")) == "natural" or WallKitRule.base(str(face.get("kit", ""))) == "natural":
		return str(CaveRule.FAMILIES["natural"])
	if str(face.get("walls", "")) == "dungeon":
		return str(CaveRule.FAMILIES["worked"])
	return ""

## The wall kits' files the bake lays a face of (the edge file's `kit_table`, bake/side_kits.py), from WallKitRule.KITS: per kit its
## `base` family, the `files` of its wall, its half wall, its broken wall, its end post and its doorways (beside and in a way through, sub-step C;
## files under assets/wallkits, without the extension),
## the `variants` its broken wall and its post may be drawn with, the `share` of its varied walls that keep a variant (its
## detail_share over WallKitRule.VARIED_SHARE), `own`, the tint its pieces keep their own colours in ([r, g, b]; none: the
## room's palette). A doorway's opening is the edge's `doorway.opening` (WayOpening, FIX.922), never the table's.
static func table() -> Dictionary:
	var out: Dictionary = {}
	for kit: String in WallKitRule.KITS:
		var row: Dictionary = WallKitRule.KITS[kit]
		var files: Dictionary = {}
		var variants: Dictionary = {}
		for piece: String in ["wall", "wall_half", "wall_detail", "corner", "gate", "gate_open"]:
			if WallKitRule.has_piece(kit, piece):
				files[piece] = str((row["files"] as Dictionary)[piece])
			if not WallKitRule.variants_of(kit, piece).is_empty():
				variants[piece] = WallKitRule.variants_of(kit, piece)
		var whole: Array[String] = []          # FIX.793 S1: the pieces whose file is a whole wall (WallKitRule.whole_file()): laid once a slot
		for piece: String in files:
			if WallKitRule.whole_file(str(files[piece])):
				whole.append(piece)
		out[kit] = {"base": WallKitRule.base(kit), "files": files, "variants": variants, "whole": whole,
			"share": float(row.get("detail_share", WallKitRule.VARIED_SHARE)) / WallKitRule.VARIED_SHARE,
			"own": rgb(WallKitRule.tint_of(kit)) if WallKitRule.own_colour(kit) else null}
	return out

static func rgb(colour: Color) -> Array:
	return [snappedf(colour.r, 0.001), snappedf(colour.g, 0.001), snappedf(colour.b, 0.001)]
