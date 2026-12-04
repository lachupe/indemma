class_name Settlements
extends RefCounted

## Settlements' own boundaries (FEAT.200): a palisaded settlement's ring and the gates in a palisade, split out of
## MapPresentation, which asks them for a side's kind and style.

# A town's palisade gate (the user, 2026-10-25, at 3933 West of the Wooden Gate: "This entrance is actually entrance to the old
# fornost. Place a tower wall and gates"): a door between a town's room (CITY or INDOORS) and the open country across, where a
# room of the two names a palisade, a stockade or a wooden wall (PALISADE_WORDS: 3902 Gate in the Palisade, 3934 "the wooden
# palisade rises"). 0 none; 1 the palisade's door; 2 its gate, flanked by towers, where the town's room is named a gate (GATE_NAME);
# PALISADE_RING_GATE a palisaded settlement's gate in its ring (FEAT.200).
# A wooden or timber wall is named one (a town's: "a wooden wall", "the wooden wall"): a cabin's "wooden walls" are its own
# (126 Inside a Hunter's Cabin's door stood as a palisade gate, ceilings_smoke, 2026-10-25).
# (the list: data/vocab/room_words.json, "map_presentation.PALISADE_WORDS")

## A palisaded settlement (FEAT.200, the user 2026-11-06 of the Dunlending village at 12998: "why is palisade only in two
## place? Why not one style across the whole village?"): a local space that is a settlement -- a patch or an enclosed place
## (PALISADE_RING_FAMILIES) of at most PALISADE_RING_MAX_ROOMS rooms, two or more of them under the sky, not read as orcs'
## (their stake palisade is another model) -- whose own palisade the words name (PALISADE_WORDS): its front room's (12998 "In
## Front of a Palisade"), a room of a space nested in it (9196, the watchtower "above the gates in the palisade"), or two of
## its own rooms. A hillside that sees a camp below names the camp's, not its own: one room of its own is not enough.
const PALISADE_RING_FAMILIES: Array[String] = ["patch", "enclosed"]
const PALISADE_RING_MAX_ROOMS: int = 40
## palisade_gate()'s answer for a palisaded settlement's gate in its ring: a gate between towers, in the ring's own palisade.
const PALISADE_RING_GATE: int = 3

static func palisaded_space(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, space: StringName) -> bool:
	var record: Dictionary = laid.space(space)
	if not str(record.get("family", "")) in PALISADE_RING_FAMILIES:
		return false
	var members: Array = record.get("members", [])
	if members.is_empty() or members.size() > PALISADE_RING_MAX_ROOMS:
		return false
	var open_rooms: int = 0
	var orcish: int = 0
	var named: int = 0
	var palisade := WordLists.rx("map_presentation.PALISADE_WORDS")
	for member: Variant in members:
		var room: String = str(member)
		if not catalogue.rooms.has(room):
			continue
		if not catalogue.field(room, "terrain", "") in ["INDOORS", "TUNNEL", "CAVERN"]:
			open_rooms += 1
		var materials: Variant = overlay.resolve(catalogue, room).get("materials", {})
		if materials is Dictionary and str((materials as Dictionary).get("culture", "")) == "orcish":
			orcish += 1
		if palisade.search(MapPresentation.room_text(catalogue, room)) != null:
			named += 1
	if open_rooms < 2 or orcish * 2 > members.size():
		return false
	if named >= 2:
		return true
	var front: String = str((record.get("front", {}) as Dictionary).get("room", ""))
	if catalogue.rooms.has(front) and palisade.search(MapPresentation.room_text(catalogue, front)) != null:
		return true
	for nested: Variant in record.get("claimed", []):
		if not nested in members and catalogue.rooms.has(str(nested)) and palisade.search(MapPresentation.room_text(catalogue, str(nested))) != null:
			return true
	return false

## The ring round the rooms of palisaded settlement `space` entered as an instance, on its storey `storey` (the ring the client once stood,
## shape, laid by the bake in the frame: FrameGeometry.of() `rings`, bake/city_ring.py lay(), FEAT.67 S3.4 D2b): {} where it has
## none (not such a settlement, a miniature's ring on its footprint, no rooms there), else {"rect": the ring's line in the frame's layout
## cells (its rooms' rectangles and the footprints of the places in it, half a cell out), "gate": the ring's side the front way comes in on
## (Grid.SIDES' name, "" for none), "at": the middle of the room it comes into (layout cells) and "room": that room, else the storey's first
## (ring_key()'s)}.
static func ring_inside(catalogue: MapCatalogue, overlay: MapOverlay, laid: MapLayout, space: StringName, storey: int) -> Dictionary:
	if laid == null or palisade_footprint(laid, space) or not ring_on_footprint(laid, space) or not palisaded_space(catalogue, overlay, laid, space):
		return {}
	var bounds := Rect2()
	var anchor: String = ""
	for id: String in SpaceNesting.members_at(laid, space, storey):
		anchor = id if anchor.is_empty() else anchor
		var rect: Rect2 = laid.rect_of(id)
		bounds = rect if bounds.size == Vector2.ZERO else bounds.merge(rect)
	# And the footprints of the places in it (a chieftain's hall entered as an instance), inside the ring as well.
	for cell: Vector3i in SpaceNesting.footprints(laid, space):
		if cell.z == storey and bounds.size != Vector2.ZERO:
			bounds = bounds.merge(Rect2(Vector2(cell.x - 0.5, cell.y - 0.5), Vector2.ONE))
	if bounds.size == Vector2.ZERO:
		return {}
	# The front way leaves its outside room by `dir`, so it comes in on the ring's side opposite.
	var front: Dictionary = laid.front_way(space)
	var side: int = Grid.SIDES.find(str(front.get("dir", "")))
	var into: String = str(front.get("to", ""))
	var gate: String = Grid.SIDES[(side + 2) % 4] if side >= 0 and laid.rooms.has(into) else ""
	return {"rect": bounds.grow(0.5), "gate": gate, "at": laid.rect_of(into).get_center() if not gate.is_empty() else Vector2.ZERO,
		"room": into if not gate.is_empty() else anchor}

## The key of the bake's pieces of the ring ring_inside() answers (bake/side_frames.py ring_key(), SidePieces.rooms_of(): shown with `room`).
static func ring_key(space: StringName, room: String, storey: int) -> String:
	return "ring:%s/%s#%d" % [str(space), room, storey]

## The gate a palisaded settlement's way out through its ring stands in: the openings render's village palisade gate, a timber
## platform on four posts over the way (Palisade_Gate_Tower), across the ring's way (PalisadeRing, the bake's city_ring.lay()).
const RING_GATE: Dictionary = {"path": "res://assets/props/meshy-openings/Palisade_Gate_Tower.glb", "width": 5.6, "depth": 2.8,
	"height": 4.2, "name": "PalisadeGate"}
## A Dunlending settlement's gate (the user, 2026-11-07: Dunland gets its own buildings, never Bree's): the next batch's
## Dunlending stockade gate, a lintel on two posts over a 3 m way with a short run of logs each side. Its way is wide enough
## for a door's own leaf (RoomDoors.GATE_HALF), which then hangs in it: no gate towers (FenceDoors.build_fence_doorway()).
## `opening`: the posts' span, outer edge to outer edge, measured on the model (FIX.603, 2026-11-22: its post tops stand at x -1.38..-0.94
## and 0.82..1.27; its log wings, 2.27 at most, reach out to 2.96): a ring cuts its run only there, so its full-height run stands up to
## the posts over the model's short, lower log wings (the user, 2026-11-21 at 12998: "sides of the gate are lower than the rest"; 3.8
## left 0.5 of bare wing beside each post).
const RING_GATE_DUNLAND: Dictionary = {"path": "res://assets/props/meshy-next/Dunland_Palisade_Gate.glb", "width": 5.9, "depth": 1.36,
	"height": 3.2, "name": "PalisadeGateDunland", "opening": 2.8}
## A settlement's gate its words name bronze (ring_gate(), the Dobac hold): the p1 batch's hammered bronze leaves on
## timber in a log frame, a stake run each side, drawn at the Dunlending gate's width (its posts' outer edges at +-1.72 of its 5.48,
## so +-1.85 drawn: `opening` 3.8 stands).
const RING_GATE_BRONZE: Dictionary = {"path": "res://assets/props/meshy-p1/Dunland_Bronze_Gate.glb", "width": 5.9, "depth": 1.24,
	"height": 3.2, "name": "PalisadeGateBronze", "opening": 3.8}

## The gate of a palisaded settlement of `culture` (WallKitRule.culture_of()): the one its words name (`named`, ring_gate():
## RING_GATE_BRONZE), else the Dunlendings' own stockade gate (also an orc camp's until its own gate is made: the user,
## 2026-11-21 at 1089, "stockade gate, order orc"; docs/model-requests.md `module:orc-palisade-gate`), else RING_GATE.
static func ring_gate_model(culture: String, named: String = "") -> Dictionary:
	if named == "bronze" and ResourceLoader.exists(str(RING_GATE_BRONZE["path"])):
		return RING_GATE_BRONZE
	return RING_GATE_DUNLAND if culture in [DUNLAND_CULTURE, ORC_CULTURE] else RING_GATE

## Whether a side of room `id` is its palisaded settlement's outer ring (palisaded_space()): no room of the settlement's stands
## across it. Its closed sides are the palisade (MapPresentation.local_boundary(), MapPresentation.side_style(), LowWallRun's "palisade").
## A miniature's rooms never are (palisade_inner()): its ring stands on its footprint.
static func palisade_ring(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> bool:
	var laid: MapLayout = MapPresentation.on(catalogue, layout)
	var space: StringName = ring_space(catalogue, overlay, id, side, laid)
	return space != &"" and not ring_on_footprint(laid, space)

## Whether a side of room `id` looks out of a palisaded settlement whose palisade is one ring (ring_on_footprint()): on its
## footprint in the parent's frame for a miniature (PalisadeRing.stand(), FEAT.201: the user, 2026-11-06 at 12998, "one palisade
## round the whole village"), round its rooms inside an instance (the bake's city_ring.lay()), not a run along each room's side.
static func palisade_inner(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> bool:
	var laid: MapLayout = MapPresentation.on(catalogue, layout)
	var space: StringName = ring_space(catalogue, overlay, id, side, laid)
	return space != &"" and ring_on_footprint(laid, space)

## Whether palisaded space `space` is drawn as a miniature: its rooms drawn small and apart on its footprint, so its ring
## stands on the footprint (FEAT.201).
static func palisade_footprint(laid: MapLayout, space: StringName) -> bool:
	return laid != null and str(laid.space(space).get("display", "")) == "miniature"

## Whether palisaded space `space` has its one ring on its footprint in the parent's frame (PalisadeRing): drawn as a miniature,
## or entered as an instance whose footprint the ring stands round (the 12998 village, the user 2026-11-07).
static func ring_on_footprint(laid: MapLayout, space: StringName) -> bool:
	return laid != null and str(laid.space(space).get("display", "")) in ["miniature", "instance", "portal"]

## Whether side `side` of room `id` of the land looks onto the footprint of a palisaded settlement whose ring stands there
## (ring_on_footprint()): the side stands open to the ring, no fence of its own and no course of the land's (SidePieces) beside
## it: two palisades stood there, the old one dark and partial (the user, 2026-11-07, at 12998).
static func faces_ring(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout = null) -> bool:
	laid = MapPresentation.on(catalogue, laid)
	if side < 0 or laid == null or not catalogue.rooms.has(id) or laid.frame_of(id) != MapLayout.WORLD:
		return false
	var space: Variant = SpaceNesting.footprints(laid, MapLayout.WORLD).get(laid.cell_of(id) + Grid.OFFSETS[side])
	return space != null and ring_on_footprint(laid, StringName(str(space))) \
		and palisaded_space(catalogue, overlay, laid, StringName(str(space)))

## Whether prop `prop` of room `id` is a palisade the words see on a side of it that faces a palisaded settlement's ring
## (faces_ring(): 13000 "To the east, a sturdy palisade of logs"): the ring is that palisade, and the prop stands down (MapProps.build()).
static func ring_prop(catalogue: MapCatalogue, overlay: MapOverlay, id: String, prop: String) -> bool:
	return prop.get_slice("@", 0) == "palisade" and faces_ring(catalogue, overlay, id, Grid.SIDES.find(prop.get_slice("@", 1)))

## The palisaded settlement (palisaded_space()) whose outer ring a side of room `id` is, &"" for none: no room of the
## settlement's stands across it.
static func ring_space(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> StringName:
	if laid == null or catalogue == null or overlay == null:
		return &""
	# The settlement that holds the room: its own space, or for a hall or a hut nested in it (9195, the Main Hall of the small
	# village 9191) the space round that one, so a building on the ring has the palisade outside it too.
	var space: StringName = settlement_of(laid, id)
	if space == MapLayout.WORLD:
		return &""
	# Only a ring in the room's own space: a room nested in its own frame inside the settlement (9196 In a Watchtower, its own instance in the
	# small village) stands in no ring there, and its sides are its own building's walls (the study of 2026-11-11). A miniature's rooms are
	# drawn on the land, where its ring stands on the footprint.
	var frame: StringName = laid.frame_of(id)
	if frame != MapLayout.WORLD and frame != space:
		return &""
	# The cheap questions first (a side of any room of any space asks): how big the space is, and whether the side looks out.
	var record: Dictionary = laid.space(space)
	if (record.get("members", []) as Array).size() > PALISADE_RING_MAX_ROOMS:
		return &""
	var claimed: Array = record.get("claimed", record.get("members", []))
	for other: String in laid.beside(id, side):
		if other in claimed:
			return &""
	return space if palisaded_space(catalogue, overlay, laid, space) else &""

static func palisade_gate(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> int:
	var across: String = MapPresentation.outdoor_edge(catalogue, overlay, id, side, layout)
	if across.is_empty() or not catalogue.rooms.has(across):
		var targets: Array = (catalogue.exits_of(id).get(MapPresentation.SIDES[side], {}) as Dictionary).get("outgoing", [])
		across = str(targets[0]) if not targets.is_empty() else ""
	if across.is_empty() or not catalogue.rooms.has(across):
		return 0
	# A palisaded settlement's door out through its ring (palisade_ring(), FEAT.200), from either room, whatever its room's land:
	# its gate, between two towers (the user, 2026-11-06: "if they have palisades and use them, should have gates").
	if palisade_ring(catalogue, overlay, id, side, layout) or palisade_ring(catalogue, overlay, across, (side + 2) % 4, layout):
		return PALISADE_RING_GATE
	var town: String = id if MapPresentation.built_room(catalogue, overlay, id, layout) else across if MapPresentation.built_room(catalogue, overlay, across, layout) else ""
	if town.is_empty() or (MapPresentation.built_room(catalogue, overlay, id, layout) and MapPresentation.built_room(catalogue, overlay, across, layout)):
		return 0
	# A town's: a street of it (CITY), never a building's door (INDOORS: a cabin, a hall).
	if catalogue.field(town, "terrain", "") != "CITY":
		return 0
	var palisade := WordLists.rx("map_presentation.PALISADE_WORDS")
	if palisade.search(MapPresentation.room_text(catalogue, id)) == null and palisade.search(MapPresentation.room_text(catalogue, across)) == null:
		return 0
	return 2 if WordLists.rx("map_presentation.GATE_NAME").search(str(catalogue.rooms[town].get("name", ""))) != null else 1

## A Dunlending settlement's people (WallKitRule.culture_of()): their own gate (RING_GATE_DUNLAND) and huts (dunland_hut()).
const DUNLAND_CULTURE: String = "dunlending"
const ORC_CULTURE: String = "orcish"
## A Dunlending building's house (dunland_hut(), hut_model()): the next batch's Dunlending round house, longhouse and
## chieftain's hall, by the building's name.
const DUNLAND_HUT_MODEL: String = "res://assets/props/meshy-next/Dunland_Round_House.glb"
const DUNLAND_LODGE_MODEL: String = "res://assets/props/meshy-next/Dunland_Longhouse.glb"
const DUNLAND_HALL_MODEL: String = "res://assets/props/meshy-next/Dunland_Chiefs_Hall.glb"
## A Dunlending building the name makes one outside a palisaded settlement: a hut, a lodge, a hall or a home (WordLists
## "settlements.DUNLAND_BUILDING": the lodges of the Dunlending Settlement 14141, 14140, the Chieftain's Lodge 13763); a tent
## ("settlements.TENT") stays a tent (dunland_hut()).
##
## A Dunlending hut (FEAT.202, the user 2026-11-06 of the village at 12998: "its houses are all different and look like
## Bree's"): a building's room (INDOORS) whose people are the Dunlendings, in a palisaded settlement (palisaded_space()) or
## named a hut, a lodge, a hall or a home ("settlements.DUNLAND_BUILDING"), never a tent. It stands as a Dunlending house over its rooms
## (hut_model(); MapRoof.named_house_model(), as a hand's `house_model` does, off while the body is inside), never as a
## walled box under the area's hip roof.
static func dunland_hut(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> bool:
	if catalogue.field(room, "terrain", "") != "INDOORS" or catalogue.layout == null:
		return false
	var name: String = str(catalogue.rooms[room].get("name", ""))
	if WordLists.rx("settlements.TENT").search(name) != null:
		return false
	var patch: Dictionary = overlay.resolve(catalogue, room)
	var own: bool = WallKitRule.culture_of(patch.get("materials"), str(patch.get("culture", ""))) == DUNLAND_CULTURE
	if own and WordLists.rx("settlements.DUNLAND_BUILDING").search(name) != null:
		return true
	var space: StringName = settlement_of(catalogue.layout, room)
	return space != MapLayout.WORLD and palisaded_space(catalogue, overlay, catalogue.layout, space) \
		and (own or settlement_culture(catalogue, overlay, space) == DUNLAND_CULTURE)

## The settlement a room is of: its own local space or the one round a hall or hut nested in it (PALISADE_RING_FAMILIES),
## MapLayout.WORLD for none.
static func settlement_of(laid: MapLayout, room: String) -> StringName:
	var space: StringName = laid.space_of(room)
	while space != MapLayout.WORLD and not str(laid.family_of(space)) in PALISADE_RING_FAMILIES:
		space = laid.parent_of(space)
	return space

## Whether room `id` (resolved `patch`) stands in a village of a timber culture (MaterialRule.TIMBER_CULTURES, FIX.440): its own readings'
## culture over its region's, else the people of the settlement's space it is in (Settlements.settlement_culture(): a hut whose words name
## nobody is still the village's). A built place of such a people closes with fences and earth, not the terrain's dressed stone.
## A stopgap owed to the bake: deleted when city floors and inner boundaries move to the bake (FIX.450).
static func timber_village(catalogue: MapCatalogue, overlay: MapOverlay, id: String, patch: Dictionary, laid: MapLayout) -> bool:
	var own: String = WallKitRule.culture_of(patch.get("materials"), "")
	if own.is_empty() and laid != null:
		var space: StringName = laid.space_of(id)
		if space != MapLayout.WORLD:
			own = Settlements.settlement_culture(catalogue, overlay, space)
	return own in MaterialRule.TIMBER_CULTURES

## A settlement's people: the culture most of its rooms' readings name (`materials.culture`), else the one their regions give
## (WallKitRule.culture_of()), "" for none. A room of the Dunlending village under the Misty Mountains (13966) names none of
## its own while its houses (13963, 13970) are the Dunlendings'.
static func settlement_culture(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> String:
	var read: Dictionary = {}
	var given: Dictionary = {}
	for member: Variant in catalogue.layout.space(space).get("members", []):
		if not catalogue.rooms.has(str(member)):
			continue
		var patch: Dictionary = overlay.resolve(catalogue, str(member))
		var materials: Variant = patch.get("materials")
		var own: String = str((materials as Dictionary).get("culture", "")) if materials is Dictionary else ""
		var tally: Dictionary = read if not own.is_empty() else given
		var culture: String = WallKitRule.culture_of(materials, str(patch.get("culture", "")))
		if not culture.is_empty():
			tally[culture] = int(tally.get(culture, 0)) + 1
	var most: String = ""
	for culture: String in (read if not read.is_empty() else given):
		var tally: Dictionary = read if not read.is_empty() else given
		if most.is_empty() or int(tally[culture]) > int(tally[most]):
			most = culture
	return most

## The gate a palisaded settlement's words name for its ring ("" for none, its people's gate): "bronze" where its rooms' or
## the room before it's words do ("settlements.BRONZE_GATE": Before the Palisade 18170 of the Dobac hold, "A great, bronze
## gate is there to deny entrance to intruders"), ring_gate_model()'s `named`.
static func ring_gate(catalogue: MapCatalogue, space: StringName) -> String:
	var record: Dictionary = catalogue.layout.space(space)
	var rooms: Array = (record.get("members", []) as Array).duplicate()
	rooms.append(str(catalogue.layout.front_way(space).get("room", "")))
	for room: Variant in rooms:
		if catalogue.rooms.has(str(room)) and WordLists.rx("settlements.BRONZE_GATE").search(str(catalogue.field(str(room), "description", ""))) != null:
			return "bronze"
	return ""

## The house model a building of `rooms` stands as by its people (dunland_hut()), "" for none: a chieftain's lodge or hall
## the chieftain's hall, a lodge the longhouse, else the round house (the user: one house type for a village's huts).
static func hut_model(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array[String]) -> String:
	for room: String in rooms:
		if not catalogue.rooms.has(room) or not dunland_hut(catalogue, overlay, room):
			continue
		var name: String = str(catalogue.rooms[room].get("name", ""))
		var path: String = DUNLAND_HALL_MODEL if WordLists.rx("settlements.DUNLAND_HALL").search(name) != null \
			else DUNLAND_LODGE_MODEL if WordLists.rx("settlements.DUNLAND_LODGE").search(name) != null else DUNLAND_HUT_MODEL
		return path if ResourceLoader.exists(path) else ""
	return ""

## Whether one of `rooms` says its house_model is its own interior (`house_inside`, ADR 0093: Durin's Tower 38004, drawn inside the
## tower seen from the summit): the model stays up while the body is inside, as the room's walls, faded only where it covers the body.
static func house_inside(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> bool:
	return overlay != null and rooms.any(func(id: Variant) -> bool: return bool(overlay.resolve(catalogue, str(id)).get("house_inside", false)))

## The rooms of the building drawn in place that `room` is part of: it and every room a way joins to it whose `house_in_place` names the
## same building (`with`), sorted. Two buildings side by side stay two.
static func in_place_rooms(catalogue: MapCatalogue, overlay: MapOverlay, room: String, building: String) -> Array[String]:
	var found: Dictionary = {room: true}
	var queue: Array[String] = [room]
	while not queue.is_empty():
		var at: String = queue.pop_back()
		for direction: Variant in TypedRead.dict(catalogue.rooms[at], "exits"):
			for next: String in catalogue.targets(at, str(direction)):
				if found.has(next):
					continue
				if str(TypedRead.dict(overlay.resolve(catalogue, next), "house_in_place").get("with", "")) == building:
					found[next] = true
					queue.append(next)
	var out: Array[String] = []
	for id: Variant in found:
		out.append(str(id))
	out.sort()
	return out

## The regions where a house is ever a hole in a hill: the Shire's. Hobbits belong to the Shire, and a
## hut in the Blue Mountains or Dunland whose words mention a hole, a burrow or an earthen floor is a hut.
const SMIAL_REGIONS: Array[String] = ["shire"]
## The most rooms a house the words say nothing of may have and still be taken for a hole.
const SMALL_HOUSE: int = 3

## Whether the building of `rooms` is a hobbit's home outside the Shire: one of its rooms is named a hobbit hole or a
## smial (smial.HOME_WORDS: Tidy Hobbit Hole in Bree, Cosy Smial in Archet) and it does not stand in the Shire, where
## is_smial() decides. Such a home is no hill over its rooms: it is entered through a small hobbit-hole model
## (SmialModel.cosy(), PortalIcon) where its space is drawn as its model. The user, 2026-10-07, on the two above drawn
## as rock: "I guess we can lift my rule, but may be pick some very small very cozy model for such a home and make it
## an instance or so?" (Moved here from the rooms layer's Smial, FIX.872: the edge bake asks it too, hobbit_house().)
static func is_home(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> bool:
	if catalogue == null or overlay == null or rooms.is_empty():
		return false
	# Compiled at each call: asked once a house's model, and no static to keep (tests/architecture_smoke.gd).
	var home_words: RegEx = WordLists.rx("smial.HOME_WORDS")
	var named: bool = false
	for id: Variant in rooms:
		if catalogue.rooms.has(str(id)) and home_words.search(str(catalogue.rooms[str(id)].get("name", ""))) != null:
			named = true
	return named and not region_around(catalogue, overlay, rooms) in SMIAL_REGIONS

## Whether a place of icon `icon` whose rooms are `rooms` is a hobbit's house drawn as its own shape: a house or a hut that is a smial
## of the Shire (is_smial()) or a hobbit's home outside it (is_home()). The one answer (FIX.872): PortalIcon keeps their hill or small
## model, and the edge bake gives them no Meshy entrance (DoorLook.entrance_model_of(), the portal's `hobbit_house` fact).
static func hobbit_house(catalogue: MapCatalogue, overlay: MapOverlay, icon: String, rooms: Array) -> bool:
	return icon in ["house", "hut"] and (is_smial(catalogue, overlay, rooms) or is_home(catalogue, overlay, rooms))

## Whether the building of `rooms` is a hole in a hill (Smial, MapRoof's turf): it stands in the Shire (region_around()), and
## its rooms' words say it is a hole, or they do not make it a built house and it is small. Nowhere else:
## "Hobbits belong to shire only!"
static func is_smial(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> bool:
	if catalogue == null or overlay == null or rooms.is_empty():
		return false
	if not region_around(catalogue, overlay, rooms) in SMIAL_REGIONS:
		return false
	var text: String = ""
	for id: Variant in rooms:
		if catalogue.rooms.has(str(id)):
			text += " " + MapPresentation.room_text(catalogue, str(id))
	if WordLists.rx("smial.HOLE_WORDS").search(text) != null:
		return true
	if WordLists.rx("smial.HOUSE_WORDS").search(text) != null:
		return false
	return rooms.size() <= SMALL_HOUSE

## Whether the house a legend's home stands as (LayoutPlacement.legend_house(), LegendHouse) is a hobbit's hill or a model, not the
## town's kit walls: MapRoof gives the home's room turf, the hill or one of its house models (is_smial()), or a building model
## (has_building_model(): a hand's house_model, a building drawn in place, a Dunlending's hut). Such a house is its own front with its own door, so the street room's face before it lays
## no wall and no doorway (the edge bake's `home.house` "model", bake/side_small.py under_model(); MAPEDIT.907, decided by Fable
## 2026-11-26). The user, 2026-11-17, at the Courtyard of the Waterside Inn 17235: "south still has city wall blocking model entrance".
static func turf_house(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> bool:
	if is_smial(catalogue, overlay, rooms):
		return true
	return rooms.any(func(id: Variant) -> bool: return has_building_model(catalogue, overlay, str(id)))

## Whether a room is drawn as a building model (DoorLook.building_model() gives one): a hand's `house_model` that exists, a building drawn in
## place (`house_in_place`, whose model the rooms layer's one chooser picks), or its people's hut (hut_model()). The map layer asks only
## whether, never which: it may not name the chooser (FIX.797 step 3b).
static func has_building_model(catalogue: MapCatalogue, overlay: MapOverlay, room: String) -> bool:
	if catalogue == null or overlay == null or not catalogue.rooms.has(room):
		return false
	var said: Dictionary = overlay.resolve(catalogue, room)
	var path: String = str(said.get("house_model", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		return true
	if not TypedRead.dict(said, "house_in_place").is_empty():
		return true
	var one: Array[String] = [room]
	return not hut_model(catalogue, overlay, one).is_empty()

## A town's edge its area states a wall of stone (`town_edge`, FIX.57; MapPresentation.local_boundary()'s `town_edge`): the
## town's stone as the coarse kind, drawn as that side kind (LowWallRun) in place of the room-high wall --
##   low_wall    the elven towns that name no wall of their own (the user, 2026-10-15): a waist-high garden wall of pale stone
##               (assets/wallkits/low_walls/low-wall-elven.glb)
##   town_wall   a walled town of Men whose words name its city wall (Tharbad, FEAT.200 slice 2, 2026-11-07: "the city wall",
##               19 of its rooms): the urgent batch's tall stone town wall, a 4 m module 6 m high, a corner tower at its corners.
const TOWN_WALLS: Array[String] = ["low_wall", "town_wall"]
const TOWN_WALL_EVIDENCE: String = "town_edge %s of its area (FIX.57)"

## The side kind a room's side is as its town's outer edge stated a wall (TOWN_WALLS), "" for none: asked only where the area
## states one, so a room of any other area costs one lookup.
static func town_wall_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	if overlay == null or not catalogue.rooms.has(id):
		return ""
	var edge: String = overlay.town_edge(catalogue, id)
	if not edge in TOWN_WALLS:
		return ""
	return edge if bool(MapPresentation.local_boundary(catalogue, overlay, id, side).get("town_edge", false)) else ""

## How far out through its exits a house's region is looked for where its own rooms name none: a house's rooms often carry no area in
## the map, while the lane outside does (Bag End's is two steps away).
const REGION_STEPS: int = 6

## The region a building stands in: the one its own rooms name, or else the one named by the nearest rooms out through its exits,
## the most of them where several are as near, up to REGION_STEPS away. "" where none is found. (Moved from Smial, which asks it:
## the edge bake reads a place's region for its entrance model, DoorLook.entrance_model().)
static func region_around(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> String:
	return nearest_named(catalogue, rooms, func(room: String) -> String: return overlay.region_of(catalogue, room))

## Who built the place a building stands in: the culture its own rooms' places name (MapOverlay.place_culture()), or else the one named by
## the nearest rooms out through its exits (region_around()'s walk). A room the map gives no area (an instance's inner rooms, Naril's
## Chambers in Rivendell) is in the place of the rooms about it. "" where none is found.
static func culture_around(catalogue: MapCatalogue, overlay: MapOverlay, rooms: Array) -> String:
	return nearest_named(catalogue, rooms, func(room: String) -> String: return overlay.place_culture(catalogue, room))

## What `reading` (a room id -> a word, "" for none) names for the rooms, or else for the nearest rooms out through their exits, the most
## of them where several are as near, up to REGION_STEPS away. "" where none is found.
static func nearest_named(catalogue: MapCatalogue, rooms: Array, reading: Callable) -> String:
	var seen: Dictionary[String, bool] = {}
	var ring: Array[String] = []
	for id: Variant in rooms:
		if catalogue.rooms.has(str(id)) and not seen.has(str(id)):
			seen[str(id)] = true
			ring.append(str(id))
	for step: int in range(REGION_STEPS + 1):
		var named: Dictionary[String, int] = {}
		for room: String in ring:
			var word: String = str(reading.call(room))
			if not word.is_empty():
				named[word] = named.get(word, 0) + 1
		if not named.is_empty():
			var best: String = ""
			for word: String in named:
				if best.is_empty() or named[word] > named[best]:
					best = word
			return best
		var next: Array[String] = []
		for room: String in ring:
			for direction: String in catalogue.exits_of(room):
				for target: String in catalogue.targets(room, direction):
					if not seen.has(target):
						seen[target] = true
						next.append(target)
		ring = next
		if ring.is_empty():
			break
	return ""

# FIX.530 (decided by Fable, 2026-11-15; the user on Tharbad's streets: "where is northern wall???", "why is there no wall???"): a built
# place closes its own sides. Fable E1 ("nothing closes a side under the sky unless something states it") is the open country's rule,
# where the land's course closes a side with no way out; it had reached into towns, whose streets stood open onto their neighbours.

## What closes a side with no way out of a room of a built place under the sky that nothing else states, by the room's terrain: a
## town's room its wall of dressed stone, a tunnel or cavern the game draws under the sky (a cutting, a roofless cave) its rock.
const TOWN_SIDE: Dictionary = {"CITY": "stone", "TUNNEL": "rock", "CAVERN": "rock"}

## The words in a town room's NAME that make it an open place people look out of, not a street between houses: its side with no way
## out is a waist-high parapet or low wall (KitFace.of() `low`, as a wall top's, FIX.71), never the room-high town wall. The explicit
## list (whole words, MapPresentation.names_word()); a street, a lane, a square, a yard or a gate room is none of them.
const OPEN_PLACE_NAMES: Array[String] = ["balcony", "terrace", "terrasse", "patio", "battlements", "battlement", "rampart", "ramparts",
	"rooftop", "rooftops", "roof", "roofs", "tower-roof", "top of", "atop", "platform", "veranda", "porch", "portico", "ledge", "garden",
	"gardens", "park", "lawn", "orchard", "grove", "beach", "overlook", "lookout", "look-out", "gazebo", "deck", "promenade", "pavilion"]

## FIX.616 (the user, 2026-11-22: "Main ticket for miniatures missing walls complained because buildings lacked walls, btw. Not rocks or
## something"): the names of a building whose room MMapper calls INDOORS and the sky rule draws under the open sky (a ruin, a roofless
## house, a hut or a stable the map flags SUNDEATH) -- it is still a building and keeps its walls -- and the names of an open place on or by
## a building that keep it open (OPEN_PLACE_NAMES and what lies under, over or before one: a tower's top, battlements, a yard).
const ROOFLESS_BUILDING_NAMES: Array[String] = ["hut", "huts", "house", "houses", "home", "cottage", "cabin", "shack", "shed", "hovel", "barn",
	"stable", "stables", "storeroom", "store room", "storage", "building", "farmhouse", "watchtower", "watchroom", "watch room", "guardroom",
	"guard room", "tower", "shelter", "cellar", "quarters", "inn", "tavern", "shop", "chapel", "temple", "mill", "smithy", "workshop"]
const ROOFLESS_OPEN_NAMES: Array[String] = ["top", "under", "beneath", "below", "above", "before", "outside", "in front of", "yard", "courtyard"]
## MAPEDIT.1143 (the user, 2026-11-27, at the Dunlending village's Animal Pen 13236: "the room still misses buildings wall, north is still
## open, same for the room 1e"): the names of an enclosure for animals, a built place whose own sides are its walls or fence. MMapper's
## INDOORS one under the open sky is a building (roofless_building(): the Private Corral 13235); any other keeps its fence where a palisade
## ring stands beyond it (ring_own_side()). "by", "before" and the like name a place beside one (ROOFLESS_OPEN_NAMES): none.
const ENCLOSURE_NAMES: Array[String] = ["pen", "pens", "corral", "corrals", "stall", "stalls", "sty", "pigsty", "kennel", "kennels"]
const BESIDE_NAMES: Array[String] = ["by", "beside", "near", "behind", "path", "trail"]

## Whether room `id` is a building under the open sky (FIX.616): MMapper calls it INDOORS, the sky rule does not put it indoors (is_indoor():
## its SUNDEATH flag, its stated environment), it is no deathtrap's fall and stands on the ground (not up a tree), and its name names a building and no open place
## (ROOFLESS_BUILDING_NAMES; OPEN_PLACE_NAMES, ROOFLESS_OPEN_NAMES). Its sky stays open (no roof, the sun's light); only its sides are a building's: a room-high
## wall of its kit on every side with no exit (MapPresentation.boundary(), KitFace.of() and KitFace.outdoors()), the ruined kit's where it is a ruin.
static func roofless_building(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if catalogue == null or not catalogue.rooms.has(id) or str(catalogue.field(id, "terrain", "")) != "INDOORS":
		return false
	var laid: MapLayout = MapPresentation.on(catalogue, layout)
	if (laid != null and laid.deathtrap(id)) or MapPresentation.is_indoor(catalogue, overlay, id, layout) or RoomFacts.stands_aloft(catalogue, overlay, id, layout):
		return false        # a deathtrap's fall; a roofed room; a hut up a tree, which the tree's builders draw (KitFace.of() lays no kit there)
	var name: String = RoomWords.name_of(catalogue, id).to_lower()
	return (MapPresentation.names_word(name, ROOFLESS_BUILDING_NAMES) or enclosure_name(name)) and not MapPresentation.names_word(name, OPEN_PLACE_NAMES) \
		and not MapPresentation.names_word(name, ROOFLESS_OPEN_NAMES)

## Whether a room's name `name` (lower case) names an enclosure for animals (ENCLOSURE_NAMES), not a place beside one (BESIDE_NAMES,
## ROOFLESS_OPEN_NAMES: "By an Old Sheep Pen", "Path before a Stable").
static func enclosure_name(name: String) -> bool:
	return MapPresentation.names_word(name, ENCLOSURE_NAMES) and not MapPresentation.names_word(name, BESIDE_NAMES) \
		and not MapPresentation.names_word(name, ROOFLESS_OPEN_NAMES)

## MAPEDIT.1143: what a side of room `id` that a palisaded settlement's ring stands beyond keeps of its own (city_ring.py: "a building keeps
## its kit wall, the ring stands behind it"), "" where the ring is its closure (open ground: a path, a circle, a field of the village):
## a building's wall (walled_building(): "stone", its kit) or an enclosure's fence (enclosure_name(): the Animal Pen 13236's north, which the
## ring left open while its other sides stood fenced).
static func ring_own_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	if walled_building(catalogue, overlay, id, layout):
		return "stone"
	if catalogue != null and catalogue.rooms.has(id) and enclosure_name(RoomWords.name_of(catalogue, id).to_lower()):
		return "fence"
	return ""

## Whether room `id`'s sides with no way out are a building's walls: a room under a roof (MapPresentation.is_indoor()) or a building under the open sky
## (roofless_building(), FIX.616).
static func walled_building(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	return MapPresentation.is_indoor(catalogue, overlay, id, layout) or roofless_building(catalogue, overlay, id, layout)

## Whether town room `id` is such an open place (OPEN_PLACE_NAMES in its name): a CITY room under the sky.
static func open_place(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if catalogue == null or not catalogue.rooms.has(id) or catalogue.field(id, "terrain", "") != "CITY" \
			or MapPresentation.is_indoor(catalogue, overlay, id, layout):
		return false
	return MapPresentation.names_word(RoomWords.name_of(catalogue, id).to_lower(), OPEN_PLACE_NAMES)

## Why a side with no way out of a built place's room under the sky stays open, "" where nothing says so: "waterfront" a pier's,
## dock's, quay's or vessel's room (its water sides are the waterfront's: its deck's edge, MapPresentation.quay_sides()), "bridge" a
## bridge's deck (its parapet is the bridge's own, BridgeArch). The explicit list; nothing is inferred.
static func town_open(catalogue: MapCatalogue, overlay: MapOverlay, id: String, laid: MapLayout) -> String:
	if not MapPresentation.waterfront(catalogue, overlay, id).is_empty():
		return "waterfront"
	if laid != null and laid.is_deck(id):
		return "bridge"
	for prop: String in overlay.room_props(catalogue, id):
		if MapOverlay.is_span(RoomProps.kind_of(prop)):
			return "bridge"
	return ""

## MapPresentation.local_boundary()'s question for a side with no way out under the sky that nothing closed (`kind` "none") of a room
## of terrain `terrain`: {} where the rule has no say (another terrain, a side already closed), {"kind": "none", "open_by": why} where
## town_open() names why it stays open, else {"kind": TOWN_SIDE's, "town_side": true for a town's wall}.
static func own_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, terrain: String, kind: String, laid: MapLayout) -> Dictionary:
	if kind != "none" or not terrain in TOWN_SIDE:
		return {}
	var why: String = town_open(catalogue, overlay, id, laid)
	if not why.is_empty():
		return {"kind": "none", "open_by": why}
	return {"kind": str(TOWN_SIDE[terrain]), "town_side": terrain == "CITY"}

## local_boundary()'s answer `said` with what own_side() gave it (`own`): `open_by` on a side nothing closes; `town_side`, the town's own
## wall as a default nothing states, where the side is still that stone and no row of the room's (`patch`, a hand's or a reading's
## `boundaries`) states it.
static func side_said(said: Dictionary, own: Dictionary, patch: Dictionary, side: int) -> Dictionary:
	if said["kind"] == "none" and own.has("open_by"):
		said["open_by"] = own["open_by"]
	elif said["kind"] == "stone" and bool(own.get("town_side", false)) \
			and not (patch.get("boundaries", {}) as Dictionary).has(MapPresentation.SIDES[side]):
		said["town_side"] = true
	return said

## MapPresentation.boundary()'s merge of the room across (`other`, its local_boundary()) into the side's answer `result`: the higher
## kind (BOUNDARY_RANK), but a town's own wall (`town_side`) is the default of a side nothing states, so what the room across states
## (a park's hedge, a river's bank, a hand's fence) is the side, from either room; and why a side stays open (`open_by`) from either.
static func merge_side(result: Dictionary, other: Dictionary) -> void:
	var weak_ours: bool = bool(result.get("town_side", false))
	var weak_theirs: bool = bool(other.get("town_side", false))
	if weak_ours and not weak_theirs and other["kind"] != "none":
		result["kind"] = other["kind"]
		result.erase("town_side")
	elif weak_theirs and not weak_ours and result["kind"] != "none":
		pass
	elif int(MapPresentation.BOUNDARY_RANK[other["kind"]]) > int(MapPresentation.BOUNDARY_RANK[result["kind"]]):
		result["kind"] = other["kind"]
		if weak_theirs:
			result["town_side"] = true
	if other.has("open_by") and not result.has("open_by"):
		result["open_by"] = other["open_by"]

## boundary()'s answer as it leaves: only a side with no way out that nothing closes says why (`open_by`, EdgeTable.problems()).
static func closed_or_why(result: Dictionary) -> Dictionary:
	if result["kind"] != "none" or bool(result["opening"]):
		result.erase("open_by")
	return result
