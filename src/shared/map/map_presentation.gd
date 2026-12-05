class_name MapPresentation
extends RefCounted

const SIDES: Array[String] = ["west", "north", "east", "south"]
const OFFSETS: Array[Vector3i] = [Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(1, 0, 0), Vector3i(0, -1, 0)]
## "fence" is posts and rails with a gate in them, a door built in the country (door_look()): above open floor, below
## anything grown, laid or walled, which it gives way to.
const BOUNDARY_RANK: Dictionary = {"none": 0, "fence": 1, "hedge": 2, "rock": 3, "stone": 4}
const ROAD_WIDTH: Dictionary = {"trail": 1.6, "dirt": 3.6, "gravel": 2.8, "paved": 3.8}
const MapElevationScript = preload("res://src/shared/map/height/map_elevation.gd")

## Whether a catalogue exit entry is an exit (ExitRule.exit_of(), FIX.925).
static func visible_exit(entry: Dictionary) -> bool:
	return ExitRule.exit_of(entry)

## The layout a question about the rooms' sides is asked of: `layout` where the caller names one, else the
## catalogue's. A layout laid out again on a worker thread is not the catalogue's until LayoutPipeline.commit(), and
## the vertical ways are worked out for it there (MapLayout.prepare_vertical(), package 1.12c) while the main thread
## still draws the catalogue's own.
static func on(catalogue: MapCatalogue, layout: MapLayout) -> MapLayout:
	return layout if layout != null else catalogue.layout

## Whether a room is indoors: a building, a tunnel or a cavern, or a city room the sun does not reach,
## where the overlay states no environment; a deathtrap as its sky says. The sky rule's (SkyRule.indoor()),
## as the window reads the map. On the main thread.
static func is_indoor(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if layout == null and catalogue.layout != null and catalogue.layout.data_cache != null:
		return catalogue.layout.data_cache.is_indoor(catalogue, overlay, id)
	if not BuildClock.on:
		return _is_indoor_body(catalogue, overlay, id, layout)
	var clock_at: int = BuildClock.enter()
	var result: bool = _is_indoor_body(catalogue, overlay, id, layout)
	BuildClock.leave(&"MapPresentation.is_indoor", clock_at)
	return result

static func _is_indoor_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	return RoomSky.indoor(catalogue, overlay, id, layout)

## Which family of stone a boundary is cut from, or "" when it is not rock at all.
##
## A boundary belongs to both rooms that share it. If either is underground the whole thing
## is rock, or the wall would be curved on the cave's face and flat on the other -- the same
## wall looking like two different walls depending on which room you stand in.
##
## A room is a cave here by its terrain, or by its own entry's `masonry: natural` or `hewn` (in_rock()): an underground lake
## MMapper calls WATER that a reading says is a natural cave (data/overlays/readings_places.json, batch M1). Without
## it the room built its side in rock and the open room across built the same side in dressed stone, and the
## window showed that copy: Black Lake (111249) kept a dressed north wall with pilasters under its rock roof.
static func cave_masonry(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant = null,
		layout: MapLayout = null) -> String:
	if in_rock(catalogue, overlay, id):
		return str(overlay.resolve(catalogue, id).get("masonry", CaveRule.DEFAULT_FAMILY))
	# A town's room of natural ground (natural_city(), MAPEDIT.37: Rocky Crag 1619, "a small cliff ... not high but it is steep enough
	# that you have no chance of climbing it ... The rock face is covered with bright green moss"): its closed sides are the rock kit's
	# face, a low steep wall of rock, not a bank of boulders on the sand.
	if natural_city(catalogue, id):
		return CaveRule.DEFAULT_FAMILY
	for neighbor: String in (across if across is Array else on(catalogue, layout).beside(id, side)):
		if in_rock(catalogue, overlay, neighbor):
			return str(overlay.resolve(catalogue, neighbor).get("masonry", CaveRule.DEFAULT_FAMILY))
		if natural_city(catalogue, neighbor):
			return CaveRule.DEFAULT_FAMILY
	return ""

## Whether a room's sides are rock whatever stands across them: a tunnel or a cavern by its terrain, or a room of another terrain whose own
## entry says its walls are natural rock (`masonry`; or an INDOORS room the readings make a natural cave, `materials.family`, FIX.482).
static func in_rock(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if CaveRule.applies_to(catalogue.field(id, "terrain", "")):
		return true
	var entry: Variant = overlay.rooms().get(id)
	return entry is Dictionary and (str((entry as Dictionary).get("masonry", "")) in ["natural", "hewn"] or catalogue.field(id, "terrain", "") == "INDOORS" and (entry as Dictionary).get("materials") is Dictionary and str(((entry as Dictionary)["materials"] as Dictionary).get("family", "")) == "natural")

## `ignore_exit` leaves the room's own way out by the side out of it: a cell of a long side of a room a hand
## sized over several cells that the way does not lead across (MapRoomView.build_long_side()).
static func local_boundary(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, ignore_exit: bool = false,
		layout: MapLayout = null) -> Dictionary:
	var laid: MapLayout = on(catalogue, layout)
	var patch: Dictionary = overlay.resolve(catalogue, id)
	var entry: Dictionary = {} if ignore_exit else catalogue.exits_of(id).get(SIDES[side], {})
	# A secret door described openly (EdgeWays.described_on(), ADR 0145: the room's words state the gate or door standing there, or a hand
	# says it is in plain sight, MAPEDIT.24) is built as the door it is whatever Discovery mode has found; only its side is: the way, its
	# name and its commands stay secret. A hidden door a hand inlaid a picture in (`door_looks` "inlay", InlayDoor: the West-gate of Moria,
	# MAPEDIT.77 c) is built as that face whatever Discovery mode has found: the picture is on the rock for anyone to see, faint.
	if not ignore_exit and not entry.is_empty():
		entry = LegendHomeWay.back_door(catalogue, id, side, entry, laid)
	var inlaid: bool = not ignore_exit and inlaid_door(patch, side)
	if not ignore_exit and not visible_exit(entry) and catalogue.rooms.has(id) and (inlaid \
			or secret_door(catalogue.rooms[id]["exits"].get(SIDES[side], {})) and EdgeWays.described_on(catalogue, overlay, id, side, layout)):
		entry = catalogue.rooms[id]["exits"].get(SIDES[side], {})
	# A local space whose model stands inside this room against this side is entered by the model's
	# own door: the side keeps its ordinary boundary towards whatever lies beyond it
	# (docs/current/map-layout.md, "Drawing a space").
	# So is the model at one of a portal's other ways in standing inside the room (MapLayout.side_door()).
	var side_door: Dictionary = laid.side_door(id, side)
	# A way into a legend's home is nothing but a door in this side (LayoutPlacement.door_only()), with or without the map's
	# DOOR on it: the room's own wall and door where it has a wall, a doorway standing free on the land where it has none
	# (RoomSides.lone_door()), a garden's gate in a short hedge for a garden.
	var home: StringName = laid.door_only(id, side) if visible_exit(entry) else &""
	# An inlaid door is the room's own door in its own face, whatever model of the space beyond stands there (the space's
	# front Portal looks "none" there).
	if inlaid:
		pass
	elif home.is_empty() and visible_exit(entry) and (not SpaceNesting.inner_footprint(laid, id, side).is_empty() or bool(side_door.get("inside", false))):
		entry = {}
	# One whose model stands in the cell across it: the side is open to the model's own way in. A door
	# wall stood in front of a cave's mouth (the Cliffs by the rocks).
	# Not a gate of the land's course (EdgeWays.in_course(), FIX.569): the side is the room's hedge or fence with that gate, the hut behind.
	elif home.is_empty() and visible_exit(entry) and (not SpaceNesting.outer_portal(laid, id, side).is_empty() or not side_door.is_empty()) \
			and not EdgeWays.in_course(catalogue, overlay, id, SIDES[side], layout):
		return {"kind": str(patch.get("boundaries", {}).get(SIDES[side], "none")), "opening": true, "door": false}
	# So is a way into a building drawn smaller than this room across it (small_building_across(): a farmhouse at a fifth of a cell
	# in the field's cell beside 104714): the building's own walls and door stand there, at its size; this room's side copied them
	# room-high along the whole side, a grey slab over the house's eaves (review 2026-10-18 E21, round 2).
	elif home.is_empty() and visible_exit(entry) and not (entry.get("outgoing", []) as Array).is_empty() and (entry.get("outgoing", []) as Array).all(
			func(target: Variant) -> bool: return small_building_across(catalogue, overlay, id, str(target), laid)):
		return {"kind": str(patch.get("boundaries", {}).get(SIDES[side], "none")), "opening": true, "door": false}
	# The home's own words may make its way in an open doorway (FEAT.144 legend-home front): see legend_doorway().
	var doorway_home: bool = not home.is_empty() and not "DOOR" in entry.get("flags", []) and LegendHomeWay.is_doorway(catalogue, id, side, home, laid)
	var opening: bool = visible_exit(entry)
	var door: bool = opening and ("DOOR" in entry.get("flags", []) or LegendHomeWay.is_door(catalogue, id, side))   # one rule with door_entry() (FIX.632)
	var terrain: String = catalogue.field(id, "terrain", "FIELD")
	var kind: String = "none"
	var town_edge: bool = false
	var unstated: bool = false
	var own: Dictionary = {}
	if door:
		# A door is what its name says it is made of (door_family()): under the sky or under rock, a way
		# through a hedge or a tangle of branches stands in growth, one behind a boulder or a slab in rock;
		# anything built, and every door indoors, in dressed stone. "the secret name is hedge, so it's
		# vegetational", where a wall stood in the middle of a field.
		# Between two rooms under the open sky it is what the name, the rooms' words or their land say it is
		# (door_look()): a nameless door in a thicket is growth, not a wall of dressed stone with an arch.
		# The edge's look, asked once for both rooms (EdgeWays.look_on(), FEAT.141 package 2).
		var made: String = EdgeWays.look_on(catalogue, overlay, id, side, laid)
		if made == "ground":
			made = "rock" if terrain in ["HILLS", "MOUNTAINS"] else "growth"
		var roofed: bool = is_indoor(catalogue, overlay, id, laid) and not terrain in ["TUNNEL", "CAVERN"]
		kind = "hedge" if made in ["growth", "log"] and not is_indoor(catalogue, overlay, id, laid) \
			else "rock" if made == "rock" and not roofed else "fence" if made == "fence" else "stone"
	elif not opening and Settlements.walled_building(catalogue, overlay, id, laid):
		kind = "rock" if terrain in ["TUNNEL", "CAVERN"] else "stone"
	elif not opening:
		# Fable E1 (2026-11-12; the user: "there should be nothing blocking roads, trails etc. unless explicitly stated so"): a side with no
		# way out under the sky is closed by nothing the land alone gives it. Only what states a closure closes it: a hand's `boundaries`
		# row, a town's stated edge (below), a town's natural rock its name and words give (natural_city()), a river's bank onto land
		# (below), a drop the land makes (boundary()'s raised face), or a roofed room across (its own face, is_indoor() above, which
		# boundary() takes from either room), or the sea's shore off the hand list (SideWater.shore_kind(), FIX.69(a)). The 2D map's
		# "illustrative blocked edge" (a hedge in every field, stone in every street, rock in every hill) stood as walls nobody named.
		kind = "rock" if terrain == "CITY" and natural_city(catalogue, id) else SideWater.shore_kind(catalogue, laid, id, side, terrain)
		unstated = kind == "none"
		# A town's outer edge is what its area says closes it (`town_edge`, MapOverlay.town_edge(); FIX.57, "by the
		# town's words": Bree's hedge): a street's side with no way out that faces nobody, or rooms none of which is a
		# town's or a building's.
		if terrain == "CITY":
			var edge: String = overlay.town_edge(catalogue, id)
			if not edge.is_empty() and outer_side(catalogue, overlay, id, side, laid):
				# A fence is a hedge's place, drawn as the fence side kind (side_style(), town_fence()); a low wall is the
				# town's stone, drawn as the low_wall or town_wall side kind (Settlements.town_wall_kind()).
				kind = TOWN_FENCE_KIND if edge == TOWN_FENCE else "stone" if edge in Settlements.TOWN_WALLS else edge
				town_edge = true
		own = Settlements.own_side(catalogue, overlay, id, terrain, kind, laid)   # FIX.530: a built place closes its own sides; E1 is the open country's
		kind = str(own.get("kind", kind))
		unstated = unstated and kind == "none"
		# A river's or a marsh's bank with land across it is the one closure the land states by itself (Fable E1's exception): the
		# water's side is the land's bank, laid by the land and water passes (side_land, side_water), not a hedge. A run of
		# boulders along both banks of every river, whatever the country, made each a canal.
		# With nobody across, the land of the world beside it is a bank too, where it stands out of the
		# sea (MapLayout.land_at()): most rivers run between cells no room of MUME's takes. The bank
		# stays rock where the words of the water or of the land beside it speak of a drop or of rock
		# at it: Hollin Road looks down "a deep precipice in which a slow river flows".
		if terrain in Vocab.terrain("water") and not rocky_bank(catalogue, id):
			var across: Array = laid.beside(id, side)
			for neighbor: String in across:
				if not catalogue.field(neighbor, "terrain", "") in WATERY and not rocky_bank(catalogue, neighbor):
					kind = "hedge"
			if across.is_empty() and laid.has_land() and laid.frame_of(id) == MapLayout.WORLD \
					and laid.ground.at_cell(laid.cell_of(id) + OFFSETS[side]) > 0.5:
				kind = "hedge"
	# A palisaded settlement's one ring on its footprint (FEAT.201): an open room of it drawn as a miniature looks out up to that
	# ring (a hut keeps its walls), and a room of the land looks onto it (Settlements.palisade_inner(), faces_ring()): open.
	# A building's or an enclosure's own side keeps its wall or fence, the ring behind it (Settlements.ring_own_side(), MAPEDIT.1143).
	if not opening and not is_indoor(catalogue, overlay, id, laid) and Settlements.palisade_inner(catalogue, overlay, id, side, laid):
		var kept: String = Settlements.ring_own_side(catalogue, overlay, id, laid)
		if kept.is_empty():
			return {"kind": "none", "opening": false, "door": false, "open_by": "palisade"}
		if kind == "none":
			kind = kept
			unstated = false
	elif not opening and Settlements.faces_ring(catalogue, overlay, id, side, laid):
		return {"kind": "none", "opening": false, "door": false, "open_by": "palisade"}
	if not home.is_empty() and (doorway_home or not is_indoor(catalogue, overlay, id, laid)) and not terrain in ["TUNNEL", "CAVERN"]:
		kind = "hedge" if str(laid.space(home).get("door_look", "")) == "garden" else "stone"
	kind = str(patch.get("boundaries", {}).get(SIDES[side], "fence" if kind == "stone" and not town_edge and not is_indoor(catalogue, overlay, id, laid) and Settlements.timber_village(catalogue, overlay, id, patch, laid) else kind))   # a timber village fences its yards, its huts keep their walls (FIX.440)
	# A side onto open water (FIX.69(a)) says so, for boundary() to keep it open from either room.
	if side_kind(patch, side) == SEA_EDGE:
		return {"kind": kind, "opening": opening, "door": door, "sea": true}
	# A room of water's side onto inland water no room holds (OPEN_WATER): open, no hedge or rock, and no sea.
	if side_kind(patch, side) == OPEN_WATER and not door:
		return {"kind": "none", "opening": opening, "door": door}
	if town_edge and not (patch.get("boundaries", {}) as Dictionary).has(SIDES[side]):
		return {"kind": kind, "opening": opening, "door": door, "town_edge": true}
	if doorway_home:
		return {"kind": kind, "opening": opening, "door": door, "named": true}
	# `unstated`: closed by nothing that states a closure (E1); boundary() may still find a drop the land makes there.
	if unstated and kind == "none":
		return Settlements.side_said({"kind": kind, "opening": opening, "door": door, "unstated": true}, own, patch, side)
	return Settlements.side_said({"kind": kind, "opening": opening, "door": door}, own, patch, side)

## The name a hand gives the door on a side for its leaf (`door_leaves`, OverlaySchema), from this room or the room the
## door leads to, or "". Bree's gates have no name on the map; their rooms state "woodengate" and "irongate".
static func stated_leaf(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, entry: Dictionary) -> String:
	if overlay == null or catalogue == null:
		return ""
	var own: String = str((overlay.resolve(catalogue, id).get("door_leaves", {}) as Dictionary).get(SIDES[side], ""))
	if not own.is_empty():
		return own
	for other: Variant in entry.get("outgoing", []):
		if catalogue.rooms.has(str(other)):
			var theirs: String = str((overlay.resolve(catalogue, str(other)).get("door_leaves", {}) as Dictionary).get(SIDES[(side + 2) % 4], ""))
			if not theirs.is_empty():
				return theirs
	return ""

## The name a side's door is hung by (door_family(), a wall kit's named leaves): a hand's (stated_leaf()), else the
## door's own name on the map.
static func leaf_name(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, entry: Dictionary) -> String:
	var stated: String = stated_leaf(catalogue, overlay, id, side, entry)
	return stated if not stated.is_empty() else str(entry.get("door_name", ""))

## Whether a side of a town's street looks out of the town (local_boundary(), `town_edge`): nobody stands across it,
## or only rooms of another area that are no town's and no building's (built_room()). A green of the town's own area
## beside the street -- a pond, a creek, a garden inside the hedge -- is not outside it.
static func outer_side(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, laid: MapLayout) -> bool:
	var area: String = catalogue.field(id, "area", "")
	for other: String in laid.beside(id, side):
		if Settlement.town_room(catalogue, overlay, other, area, laid):
			return false
	return not Settlement.town_stacked(catalogue, overlay, id, side, area, laid)

## Whether a room's way out by a side is a stray way in a town: an exit with no door that leads only to rooms that
## do not stand across the side, while a room that is drawn does stand there, and neither room has a way into the
## other. One of the two rooms must be a town's or a building's (CITY or INDOORS, or indoors by the sky rule). Such a
## side is built as a side with no way out (boundary()): a wall between the two rooms.
##
## Before this, the stray way opened the side from its own room only. The room across, with no way out there,
## closed it, and the window shows one of the two copies (MapWindow.update_owners(): the lower id's). So the
## open copy often won, and the town stood open onto the next room. Starlight Square (1679) leads east to
## 1636, two cells off, and stood open onto the Small Library (1697), whose only exit is east (FIX.54); 39
## such sides in towns on adra.xml. A door leading elsewhere keeps its doorway, and so does a side towards a
## space's model or a side door (local_boundary()). An exit to rooms nobody mapped keeps its opening.
## Between two rooms of the open country the side is left as it was.
static func stray_way(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array,
		layout: MapLayout = null) -> bool:
	var entry: Dictionary = catalogue.exits_of(id).get(SIDES[side], {})
	if not visible_exit(entry) or "DOOR" in entry.get("flags", []):
		return false
	var targets: Array = entry.get("outgoing", [])
	if targets.is_empty():
		return false
	var drawn: Array[String] = []
	for neighbor: Variant in neighbours:
		var other: String = str(neighbor)
		if other in targets:
			return false
		if catalogue.drawn(other):
			drawn.append(other)
	if drawn.is_empty():
		return false
	var laid: MapLayout = on(catalogue, layout)
	if not SpaceNesting.outer_portal(laid, id, side).is_empty() or not SpaceNesting.inner_footprint(laid, id, side).is_empty() \
			or not laid.side_door(id, side).is_empty() or not laid.door_only(id, side).is_empty() or laid.side_models_of(id).has(side):
		return false
	var town: bool = built_room(catalogue, overlay, id, laid)
	for other: String in drawn:
		var reverse: Dictionary = catalogue.exits_of(other).get(SIDES[(side + 2) % 4], {})
		if visible_exit(reverse) and id in reverse.get("outgoing", []):
			return false
		town = town or built_room(catalogue, overlay, other, laid)
	return town

# Whether a room is a town's or a building's: CITY or INDOORS, or indoors by the sky rule (stray_way()).
# A room of a town that is natural ground (MAPEDIT.37; the user, 2026-10-25, in Rocky Crag 1619: "This exact room 1619 is not walled
# in. Its some crag in the city, an exception to the walls rule, i guess"): a CITY room whose name names the land (NATURAL_CITY_NAME: a
# crag, a cliff, a shore, a cove, a beach) and whose words name natural ground (NATURAL_CITY_WORDS) and nothing built
# (BUILT_CITY_WORDS). Its closed sides are the land's rock (the cliff it names, the rocks the waves crash on), not the town's wall;
# a town's street, a quay or a beach with homes keeps its walls. On the shipped map: Rocky Crag 1619 and Small Cove 1714 (the Grey
# Havens), Small Pond under the Cliff 3852 (Fornost).
# (the list: data/vocab/room_words.json, "map_presentation.NATURAL_CITY_NAME")
static func natural_city(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.field(id, "terrain", "") != "CITY":
		return false
	var name: String = str((catalogue.rooms.get(id, {}) as Dictionary).get("name", ""))
	if WordLists.rx("map_presentation.NATURAL_CITY_NAME").search(name) == null:
		return false
	var words: String = str(catalogue.field(id, "description", ""))
	return WordLists.rx("map_presentation.NATURAL_CITY_WORDS").search(words) != null \
		and WordLists.rx("map_presentation.BUILT_CITY_WORDS").search(name + ". " + words) == null

## The bank the river's bend made of a side (FEAT.91 package 12, WorldSurface.banks: surface.json borders `banks` {land room: {side
## letter: "cut" | "bar"}}), from the room's own record or the record of a room across it on the side back; "" where none says.
static func river_bank(laid: MapLayout, id: String, side: int, neighbours: Array) -> String:
	if laid == null or laid.ground == null or laid.ground.surface == null:
		return ""
	var banks: Dictionary = laid.ground.surface.banks
	if banks.is_empty():
		return ""
	var letter: String = SIDES[side].substr(0, 1)
	var own: Variant = (banks.get(id, {}) as Dictionary).get(letter)
	if own != null:
		return str(own)
	var back: String = SIDES[(side + 2) % 4].substr(0, 1)
	for neighbor: Variant in neighbours:
		var theirs: Variant = (banks.get(str(neighbor), {}) as Dictionary).get(back)
		if theirs != null:
			return str(theirs)
	return ""

## Whether room `id` is walled in: a cave or a tunnel, or a room under a roof (is_indoor()).
static func walled_in(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	return catalogue.field(id, "terrain", "") in ["TUNNEL", "CAVERN"] or is_indoor(catalogue, overlay, id, layout)

static func built_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	return catalogue.field(id, "terrain", "") in ["CITY", "INDOORS"] or is_indoor(catalogue, overlay, id, layout)

# Words that say water runs between rock or under a drop: a precipice, cliffs, a gorge, steep or
# rocky banks. Stones in a stream's bed do not count.
# (the list: data/vocab/room_words.json, "map_presentation.ROCKY_BANK")

## Whether a room's words put rock or a drop at the water's edge (ROCKY_BANK).
static func rocky_bank(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("map_presentation.ROCKY_BANK").search(room_text(catalogue, id)) != null

## `across`, where given, is who stands across one cell of a long side of a room a hand sized over several
## cells, and `own_way` whether the room's own way out by the side leads across that cell: each cell of such a
## side is built as the side of a room of one cell (MapRoomView.build_long_side()).
static func boundary(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant = null,
		own_way: bool = true, layout: MapLayout = null) -> Dictionary:
	if layout == null and (across == null or across is Array) and catalogue.layout != null and catalogue.layout.data_cache != null:
		return catalogue.layout.data_cache.boundary(catalogue, overlay, id, side, across, own_way)
	if not BuildClock.on:
		return _boundary_body(catalogue, overlay, id, side, across, own_way, layout)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _boundary_body(catalogue, overlay, id, side, across, own_way, layout)
	BuildClock.leave(&"MapPresentation.boundary", clock_at)
	return result

static func _boundary_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, across: Variant = null,
		own_way: bool = true, layout: MapLayout = null) -> Dictionary:
	var laid: MapLayout = on(catalogue, layout)
	# With Discovery mode on, a secret door not found is not in either room's exits (exits_of()), so its
	# side is what a side with no way out is in that room -- a hedge in a field, rock in a cave -- and
	# nothing about it says a door is there. A room not drawn has no say in the side at all.
	var neighbours: Array = across if across is Array else laid.beside(id, side)
	# A way out by this side that leads to none of the rooms across it (stray_way()) does not open the side onto
	# them: the side is built as the two rooms' sides with no way out are, from either room, so both copies agree.
	var result: Dictionary = local_boundary(catalogue, overlay, id, side,
		not own_way or stray_way(catalogue, overlay, id, side, neighbours, laid), laid)
	var doorless: String = ""
	var sea_across: bool = false
	for neighbor: String in neighbours:
		# Nor has a fall (a deathtrap), which nobody draws whatever Discovery mode says: the map calls every one
		# INDOORS, and as a hall's side it stood a wall of dressed stone along the rooms round it (Bottom of a Crevice,
		# 15252, in the Redhorn Pass: masonry on a mountainside). The room's own side says what stands there.
		# (Between two falls, neither of them drawn, the side stays as it was read.)
		if not catalogue.drawn(neighbor) or (laid.deathtrap(neighbor) and not laid.deathtrap(id)):
			continue
		# A building drawn smaller than this room has its walls of its own, at its size (small_building_across()).
		if small_building_across(catalogue, overlay, id, neighbor, laid):
			continue
		var back: int = (side + 2) % 4
		var other: Dictionary = local_boundary(catalogue, overlay, neighbor, back,   # its way to another room of its long side opens no piece toward this one (RoomFacts.elsewhere_way(), FIX.597)
			RoomFacts.elsewhere_way(catalogue, neighbor, back, id, laid) or stray_way(catalogue, overlay, neighbor, back, laid.beside(neighbor, back), laid), laid)
		# A one-way physical opening is still shared; topology remains directed.
		# But not a way off the land into water with no way back (water_one_way(): a jump off 6819 Cliff over the Bruinen into 6982,
		# a slide from 7063 into 6983; MAPEDIT.112-113, "exits seem passable"): the water's side stays its closed side toward land.
		var reverse: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
		var connects: bool = id in reverse.get("outgoing", []) and visible_exit(reverse) \
			and not (not bool(result["opening"]) and water_one_way(catalogue, id, neighbor))
		result["opening"] = result["opening"] or connects
		result["door"] = result["door"] or (connects and other["door"])
		# A neighbor with an outgoing link here opens both faces of the same boundary.
		if result["opening"] and not result["door"]:
			var ours_explicit: Dictionary = overlay.resolve(catalogue, id).get("boundaries", {})
			var theirs_explicit: Dictionary = overlay.resolve(catalogue, neighbor).get("boundaries", {})
			result["kind"] = str(ours_explicit.get(SIDES[side], "none"))
			other["kind"] = str(theirs_explicit.get(SIDES[(side + 2) % 4], "none"))
			if doorless.is_empty():
				doorless = MapBuildings.doorless_wall(catalogue, overlay, id, neighbor, side, laid)
		# A town's room of natural ground against a waterfront's deck (MAPEDIT.37: Rocky Crag 1619 beside Fishing Pier 1618, no way
		# between them): the closed side is the crag's rock face, from either room, not the pier's town wall.
		if not bool(result["opening"]) and (natural_city(catalogue, id) or natural_city(catalogue, neighbor)):
			if not waterfront_deck(catalogue, overlay, neighbor, laid).is_empty() and other["kind"] == "stone":
				other["kind"] = "rock"
			if not waterfront_deck(catalogue, overlay, id, laid).is_empty() and result["kind"] == "stone":
				result["kind"] = "rock"
		Settlements.merge_side(result, other)   # the higher kind; a town's own wall (FIX.530) gives way to what the room across states
		# Unstated from both rooms or from neither: a palisade's ring, a hand's none or open water across is no side the land may close.
		result["unstated"] = bool(result.get("unstated", false)) and (other["kind"] != "none" or bool(other.get("unstated", false)))
		# A town's edge its area states is that from either room (`town_edge`).
		if bool(other.get("town_edge", false)):
			result["town_edge"] = true
		sea_across = sea_across or bool(other.get("sea", false))
	# A hand's "none" on a side with no way through it switches its border off (hand_none()): the kind the room across
	# would draw unstated (a mountain's rock, a field's hedge) does not put it back.
	if not bool(result["opening"]) and not bool(result["door"]) and hand_none(catalogue, overlay, id, side, neighbours):
		result.merge({"kind": "none", "unstated": false, "open_by": "hand"}, true)
	# A side the river's bend made a bank of (FEAT.91 package 12: the bake's surface.json borders `banks`, a cut bank outside a bend, a
	# gravel bar inside) is that bank, the land's face or shore, not a bank of boulders: from either room (the land room's record, the room
	# of water across it), only where the record exists.
	# Never a cave's or a building's wall (the bake recorded the cut bank of 108333 Snake Lair, 20680 Cave and 7437 Cave beside their water:
	# town_sides_smoke saw the three walls shown open), nor a gravel bar where the words say cliff or crag (words_over_bar()).
	if not bool(result["opening"]) and not bool(result["door"]) and result["kind"] == "rock" \
			and not river_bank(laid, id, side, neighbours).is_empty() and not walled_in(catalogue, overlay, id, laid) \
			and not neighbours.any(func(n: Variant) -> bool: return walled_in(catalogue, overlay, str(n), laid)) \
			and not SideWater.words_over_bar(catalogue, overlay, laid, id, side, neighbours):
		result.merge({"kind": "none", "bank": river_bank(laid, id, side, neighbours), "open_by": "bank"}, true)
	# A town's palisade gate (Settlements.palisade_gate()) is the palisade and its gate from either room, whatever the rooms beside the
	# side in this room's frame would make it (3933's east lies on the hill's rock in the world, the town's 3902 in its space).
	if bool(result["door"]) and not stated_boundary(catalogue, overlay, id, side, laid) and Settlements.palisade_gate(catalogue, overlay, id, side, laid) > 0:
		result["kind"] = "fence"
	# A way without a door within a building, or from the open into one, is a wall with the way as its
	# opening (MapBuildings.doorless_wall()). A side a hand set, open or not, stays as it was set.
	if not doorless.is_empty() and result["kind"] == "none" and bool(result["opening"]) and not bool(result["door"]) \
			and not stated_boundary(catalogue, overlay, id, side, laid):
		result["kind"] = doorless
	# The way between a cave and the open country is the cave's mouth: a wall of its rock across the
	# side with a hole in it, and the door, where the way has one, hung in the hole (cave_mouth()).
	# A side a hand set open stays open.
	result["mouth"] = bool(result["opening"]) and cave_mouth(catalogue, overlay, id, side, laid)
	# A boulder closing a mouth in the rock (a vast place's envelope side with "door": "boulder", TODO FEAT.29: Mithnaur's
	# Vast Cavern, "A huge boulder to the east seems to be blocking some kind of entrance"): the door hung in the rock's
	# own hole, from either room, so both copies of the side agree. The door is the boulder (`door_leaves`).
	if bool(result["door"]) and boulder_door(catalogue, overlay, id, side, neighbours) \
			and not stated_boundary(catalogue, overlay, id, side, laid):
		result["mouth"] = true
		result["kind"] = "rock"
	if result["mouth"] and result["kind"] == "none" and not stated_boundary(catalogue, overlay, id, side, laid):
		result["kind"] = "rock"
	# A way without a door whose words name an opening on this side -- a gate, an archway, a gap in the hedge -- is a wall
	# with that opening in it, not open floor, and never open across half the side (MapRoomView.open_wide(), `named`):
	# Back Yard's (1686) "low archway leads out to the street to the south" stood open from corner to corner (FIX.65).
	if result["kind"] == "none" and bool(result["opening"]) and not bool(result["door"]) and not bool(result["mouth"]) \
			and not stated_boundary(catalogue, overlay, id, side, laid):
		var walled: String = named_wall(catalogue, overlay, id, side, neighbours, laid)
		if not walled.is_empty():
			result["kind"] = walled
			result["named"] = true
	# A room of a miniature or an instance with nobody across a side it has a way out by -- the way on
	# into the world, drawn elsewhere and at another size -- closes that side as a side with no way out,
	# open in the middle where the way goes: its floor ended there against the land round the
	# miniature. "At least the rooms in the miniature itself should render a clean wall".
	# Not an instance's room of open natural ground (open_space_edge(), FEAT.141 package 3, rule R1: no border where none is
	# named): its way out stays open floor, as a room of the world's is.
	if result["kind"] == "none" and bool(result["opening"]) and edge_of_space(catalogue, id, side, laid) \
			and not stated_boundary(catalogue, overlay, id, side, laid) and not open_space_edge(catalogue, overlay, id, laid):
		result["kind"] = stated_kind(catalogue, overlay, id, laid)
	# Where a raised room and the room beside it meet with no way between them (MapElevation), the
	# side is the face of rock the one stands on over the other, not a hedge: the drop the land makes closes a side nothing else
	# states (E1, `unstated`); under a platform up a tree it stays leaves. Nothing a hand set is changed.
	# Nor a town's edge its area states (local_boundary(), `town_edge`): Bree's hedge runs over its hill.
	var unstated: bool = result["kind"] == "none" and bool(result.get("unstated", false))
	result.erase("unstated")
	if (result["kind"] == "hedge" or unstated) and not result["opening"] and laid.has_elevation() and not bool(result.get("town_edge", false)) \
			and not overlay.resolve(catalogue, id).get("boundaries", {}).has(SIDES[side]):
		var step: Dictionary = MapElevationScript.across(catalogue, id, side, laid)
		var higher: String = ""
		if bool(step.get("face", false)):
			higher = str(step["room"]) if float(step["rise"]) > 0.0 else id
		elif step.is_empty() and absf(laid.ground.raise_of(id)) > MapElevationScript.SAME:
			# Nobody across a raised or sunk room: the face down or up to the level's height.
			higher = id
		if not higher.is_empty() and str(laid.elevation_record(higher).get("kind", "")) != "tree":
			result["kind"] = "rock"
	# A side onto open water (`side_kinds` sea_edge, TODO FIX.69(a), tools/readings_sides.py) is open whichever of the two
	# rooms says so: no hedge, rock or wall, and the water drawn out from it (`sea`). The room of water across closed it
	# with a hedge or rock of its own (local_boundary()), the higher kind won, and the Gulf of Lhun's shore stood walled.
	# A door keeps its wall.
	if bool(result.get("sea", false)) or sea_across:
		result.erase("sea")
		if not bool(result["door"]):
			result.merge({"kind": "none", "sea": true, "open_by": "sea"}, true)
	return Settlements.closed_or_why(result)

## The `side_kinds` kind of a side onto open water (OverlaySchema.SIDE_KINDS, TODO FIX.69(a)).
const SEA_EDGE: String = "sea_edge"
## The `side_kinds` kind of a room of water's side onto inland water no room holds (the river's carved channel at the Lhun
## mouth, MAPEDIT.46/59): open and bankless like a sea edge, but the river's water, never the sea's (SeaLevel reads only sea_edge).
const OPEN_WATER: String = "open_water"
## The waterfronts drawn as a deck over water (TODO FIX.73); a quay is a stone edge along its water sides.
## "vessel" (TODO FIX.77): a room aboard a ship, a boat or a ferry, by the hand's list (data/overlays/readings.json):
## its deck of planks with the water all round, a bulwark along its outboard sides (MapRoomView.build_vessel_rails()).
const DECK_FRONTS: Array[String] = ["pier", "jetty", "dock", "landing", "vessel"]
const VESSEL: String = "vessel"

## Whether room `id` is a room of water (WATERY) and `land` across it is none: a way from `land` into it with no way back is a way off the
## land into the water, which does not open the water's side (boundary()): from the water it is the bank, closed.
static func water_one_way(catalogue: MapCatalogue, id: String, land: String) -> bool:
	return catalogue.field(id, "terrain", "") in WATERY and not catalogue.field(land, "terrain", "") in WATERY

## Whether room `water`'s copy of a side, open `water_open`, is the one drawn over room `land`'s across it, open `land_open`
## (MapWindow.update_owners(), EdgeLayer.prefers()): water closed there against land open there by a way of its own into it
## (water_one_way()).
static func water_bank_shown(catalogue: MapCatalogue, water: String, water_open: bool, land: String, land_open: bool) -> bool:
	return not water_open and land_open and water_one_way(catalogue, water, land)

## Whether `other` is a building (built_room()) drawn smaller than room `id`, which is none: a hut, a farmhouse laid at a part of a cell
## in or beside a field (MapLayout.realise()). Its walls, door and roof are its own; the room beside it builds no wall for it. Not a room under a lid by its look (MapBuildings.encloses(): its copy is the wall shown, FIX.103; the Animal Market 117614 beside the Lodging Foyer 117080 stood open, FIX.597).
static func small_building_across(catalogue: MapCatalogue, overlay: MapOverlay, id: String, other: String, laid: MapLayout) -> bool:
	if not catalogue.rooms.has(other) or built_room(catalogue, overlay, id, laid) or not built_room(catalogue, overlay, other, laid) or MapBuildings.encloses(catalogue, overlay, id, laid):
		return false
	return laid.scale_of(other) < laid.scale_of(id) - 0.001

## Whether a room's side is onto open water: its resolved `side_kinds` says sea_edge there.
static func sea_edge(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	return side_kind(overlay.resolve(catalogue, id), side) == SEA_EDGE

## Whether a room's side onto open water is a cliff top's (its `side_kinds` sea_edge entry has `cliff` true; the user,
## 2026-10-04, FIX.69(a)): open all the same, with a face of rock from its floor down to the sea (SeaCliffs).
static func sea_cliff(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	var kinds: Variant = overlay.resolve(catalogue, id).get("side_kinds", {})
	if not kinds is Dictionary or not (kinds as Dictionary).get(SIDES[side]) is Dictionary:
		return false
	var entry: Dictionary = (kinds as Dictionary)[SIDES[side]]
	return str(entry.get("kind", "")) == SEA_EDGE and bool(entry.get("cliff", false))

## Whether a resolved patch's `side_kinds` entry for a side is a gate a hand says is in plain sight (`gate` and `seen`
## true; TODO MAPEDIT.24, the user, 2026-10-10, at Buckland's North-Gate: "The fence has no visible door or opening"):
## a town's gate on a road that the map flags HIDDEN, which is no secret to anyone standing at it. local_boundary() then
## builds its side as the door's whether or not Discovery mode has found it; every other hidden door stays unbuilt until
## found. It never names the door nor lets the client use it (DiscoveryPolicy is unchanged).
static func seen_gate(patch: Dictionary, side: int) -> bool:
	var kinds: Variant = patch.get("side_kinds", {})
	if not kinds is Dictionary or not (kinds as Dictionary).get(SIDES[side]) is Dictionary:
		return false
	var entry: Dictionary = (kinds as Dictionary)[SIDES[side]]
	return bool(entry.get("gate", false)) and bool(entry.get("seen", false))

## Whether a resolved patch's `door_looks` gives a side the inlaid face (OverlaySchema.DOOR_LOOK_INLAY, InlayDoor, MAPEDIT.77 c).
static func inlaid_door(patch: Dictionary, side: int) -> bool:
	var looks: Variant = patch.get("door_looks", {})
	return looks is Dictionary and str((looks as Dictionary).get(SIDES[side], "")) in OverlaySchema.INLAID_LOOKS

## The `side_kinds` kind a resolved patch gives a side, "" for none.
static func side_kind(patch: Dictionary, side: int) -> String:
	var kinds: Variant = patch.get("side_kinds", {})
	if not kinds is Dictionary or not (kinds as Dictionary).get(SIDES[side]) is Dictionary:
		return ""
	return str(((kinds as Dictionary)[SIDES[side]] as Dictionary).get("kind", ""))

## A town's edge stated a fence (`town_edge` "fence", FIX.57): the coarse kind it stands in, and the side kind it is drawn
## as where no reading names the side's kind.
const TOWN_FENCE: String = "fence"
const TOWN_FENCE_KIND: String = "hedge"
## The evidence side_style() gives a town's fence edge, by which a room drawn small, which bands no side, still builds a
## fence there (RoomBorders.build_natural_boundary()).
const TOWN_FENCE_EVIDENCE: String = "town_edge fence of its area (FIX.57)"

## Whether a room's side is its town's outer edge stated a fence (local_boundary()'s `town_edge`, the area's `town_edge`
## "fence"): asked only where the area states one, so a room of any other area costs one lookup.
static func town_fence(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> bool:
	if overlay == null or not catalogue.rooms.has(id) or overlay.town_edge(catalogue, id) != TOWN_FENCE:
		return false
	return bool(local_boundary(catalogue, overlay, id, side).get("town_edge", false))

## Words that put a room on top of a town's wall (wall_top()): its battlements, its rampart, the city wall it stands on.
## Whole words: "the broad city walls rise high" (Caras Galadhon's Northern Wall, 22025) is not one of them; Lórien's
## wall rooms are the top of a green earth wall instead (earth_wall_top()).
const WALL_TOP_WORDS: Array[String] = ["city wall", "town wall", "battlement", "battlements", "rampart", "ramparts",
	"parapet", "parapets", "wall walk", "wall-walk"]
const WALL_TOP_EVIDENCE: String = "a wall top: open town room over its town, its words name the wall (FIX.71)"

## Whether room `id` is the top of a town's wall or a tower on it (FIX.71: Atop the City Wall 1710, the Watchtower
## 1703, On the Battlements 3779, On Top of the City Wall 1750): an open CITY room, not walled in by the sky rule or a
## building of its own, whose words name the wall (WALL_TOP_WORDS), standing over another room of its frame -- a
## storey under it, or another in its own cell's stack (wall_top_under()). Its closed sides are a parapet
## (side_style()), and its floor stands on the wall's masonry down to the room under it (RoomPlinths.terrace_gap()).
static func wall_top(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if catalogue == null or overlay == null or not catalogue.rooms.has(id) or catalogue.field(id, "terrain", "") != "CITY":
		return false
	var text: String = room_text(catalogue, id).to_lower()
	if not names_word(text, WALL_TOP_WORDS):
		return false
	var laid: MapLayout = on(catalogue, layout)
	if laid == null or is_indoor(catalogue, overlay, id, laid) or MapBuildings.encloses(catalogue, overlay, id, laid):
		return false
	return not wall_top_under(catalogue, id, laid).is_empty()

## Who built a wall top's parapet (FIX.71, the user 2026-10-15: "use elven in both Harlond and Forlond"): "elven" where
## its builders are the Elves -- the room's people (PlacePeople.kit_culture()), or for a room nobody is named to have built, those of the
## place its ways lead to (place_room()) --, else "" (the battlement of Men). The Grey Havens' 1703, 1710 and 1750 are elven; Fornost's 3779 and 17856 are not.
static func parapet_make(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	var culture: String = PlacePeople.kit_culture(catalogue, id)
	if culture.is_empty():
		var place: String = place_room(catalogue, overlay, id)
		culture = PlacePeople.kit_culture(catalogue, place) if not place.is_empty() else ""
	return "elven" if culture == "elven" else ""

## How many rooms away place_room() looks for a room with a region.
const PLACE_STEPS: int = 6

## The room that tells which place room `id` lies in: itself where it has a region (MapOverlay.region_of(): its area's
## or its own), else the nearest room its ways lead to that has one, at most PLACE_STEPS rooms away, or "". The walk and
## the platforms of Caras Galadhon's wall (22024-22027, 22040-22047) and the Watchtower of the Grey Havens (1703) have
## no area of their own: their place is the town they lead down into.
static func place_room(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> String:
	if overlay == null or not catalogue.rooms.has(id):
		return ""
	var seen: Dictionary = {id: true}
	var ring: Array[String] = [id]
	for step: int in range(PLACE_STEPS + 1):
		var next: Array[String] = []
		for room: String in ring:
			if not overlay.region_of(catalogue, room).is_empty():
				return room
			for direction: Variant in (catalogue.rooms[room]["exits"] as Dictionary).keys():
				for target: String in ExitRule.of_room(catalogue.rooms, room, str(direction)):
					if not seen.has(target):
						seen[target] = true
						next.append(target)
		ring = next
	return ""

## The top of a green earth wall (the user, 2026-10-15: "The city is encircled by a high wall made of green earth"):
## Caras Galadhon's wall walk, the Northern, Eastern, Western and Southern Wall, On the Wall and the Wall above the
## Gates (22024-22027, 22036-22039, 22522-22525, 22040-22042, 22047). An open CITY room of a place of
## EARTH_WALL_REGIONS (place_room()), not indoor nor walled in by a building of its own, whose words name the wall
## (EARTH_WALL_WORDS) and that stands a storey over its frame's ground (its floor above 0, at most a storey up): the
## platforms over the gate (9.2) and the gate's tower are not. Its closed sides are the earth_wall side kind, a turf crest
## with grassy merlons (side_style(), LowWallRun); where nothing is drawn under it, it stands on the wall's mass, a slab
## of green earth down to the ground (RoomPlinths.terrace_gap()). The Gates (21955) stand on the ground and stay a way.
const EARTH_WALL_REGIONS: Array[String] = ["lorien"]
const EARTH_WALL_WORDS: Array[String] = ["wall", "walls", "bulwark", "bulwarks"]
const EARTH_WALL_EVIDENCE: String = "the top of a green earth wall: open town room of Lorien a storey up, its words name the wall"
static func earth_wall_top(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	if catalogue == null or overlay == null or not catalogue.rooms.has(id) or catalogue.field(id, "terrain", "") != "CITY":
		return false
	var laid: MapLayout = on(catalogue, layout)
	if laid == null:
		return false
	var height: float = laid.cell_of(id).z * Grid.LEVEL_HEIGHT + laid.ground.room_floor(id)
	if height <= 0.01 or height > Grid.LEVEL_HEIGHT + 0.01:
		return false
	if not names_word(room_text(catalogue, id).to_lower(), EARTH_WALL_WORDS):
		return false
	var place: String = place_room(catalogue, overlay, id)
	if place.is_empty() or not overlay.region_of(catalogue, place) in EARTH_WALL_REGIONS:
		return false
	return not is_indoor(catalogue, overlay, id, laid) and not MapBuildings.encloses(catalogue, overlay, id, laid)

## An open timber watch platform (the user at Up in the Outlook Post, 98356, 2026-10-25: "98356 is an outlook, there must
## be some windows at least. Rather it should be open with roof and some half walls"): a room MMapper calls INDOORS, so
## something built, under the open sky by the sky rule (MUME's sun reaches it: its look sky is OPEN), whose words name a
## lookout (WATCH_WORDS) built of timber (WATCH_TIMBER), and nothing that closes it in (WATCH_CLOSED: windows, a stone
## tower's crenellations or battlements, stone walls, a tree's branches). Its closed sides are a waist-to-chest-high timber
## rail of boards (the parapet side kind, make "timber": side_style(), LowWallRun), its floor wide planks and a roof on
## four corner posts over it (WatchPlatform), open between the rail and the roof so the land shows round it. The user
## wins over 98356's "There is no ceiling" on the roof. The rule finds Up in the Outlook Post (98356), In a Watchtower over
## the palisade's gates (9196: "a thatched roof ... its walls are made of thick planks") and the Makeshift Tower (120688:
## "a wooden rampart roughly built from lashed timbers ... a simple roof made of poles and animal hides").
const WATCH_WORDS: Array[String] = ["outlook", "lookout", "look-out", "watchtower", "watch-tower", "watch post", "watchpost"]
const WATCH_TIMBER: Array[String] = ["timber", "timbers", "log", "logs", "plank", "planks", "wooden", "boards", "thatch",
	"thatched", "poles", "hides"]
const WATCH_CLOSED: Array[String] = ["window", "windows", "crenellations", "crenellated", "battlement", "battlements",
	"stone walls", "walls of stone", "enclosed", "tree", "branches", "leaves"]
const WATCH_EVIDENCE: String = "an open timber watch platform: built room under the open sky, its words a timber lookout (the user, 98356, 2026-10-25)"
static func watch_platform(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> bool:
	if catalogue == null or overlay == null or not catalogue.rooms.has(id) or catalogue.field(id, "terrain", "") != "INDOORS":
		return false
	var text: String = room_text(catalogue, id).to_lower()
	if not names_word(text, WATCH_WORDS) or not names_word(text, WATCH_TIMBER) or names_word(text, WATCH_CLOSED):
		return false
	return RoomSky.look_sky_of(catalogue, overlay, id) == RoomSky.OPEN and not is_deathtrap(catalogue, id)

## Whether lower-case `text` holds one of `words` as a whole word (no letter either side).
static func names_word(text: String, words: Array[String]) -> bool:
	for word: String in words:
		var at: int = text.find(word)
		while at >= 0:
			var end: int = at + word.length()
			var before: bool = at == 0 or not is_letter(text.unicode_at(at - 1))
			var after: bool = end >= text.length() or not is_letter(text.unicode_at(end))
			if before and after:
				return true
			at = text.find(word, at + 1)
	return false

static func is_letter(code: int) -> bool:
	return (code >= 97 and code <= 122) or (code >= 65 and code <= 90)

## The rooms a wall top stands over (wall_top()): the drawn rooms of its frame a storey under it, then those of its own
## storey in its cell whose floor is lower (a stack: the Post Office under 1750). Not a street with a room stacked over
## it (Wall Street, 3879, "rangers patrolling the battlements above you").
static func wall_top_under(catalogue: MapCatalogue, id: String, laid: MapLayout) -> Array[String]:
	var frame: StringName = laid.space_of(id)
	var cell: Vector3i = laid.cell_of(id)
	var rect: Rect2 = laid.rect_in(id, frame)
	var found: Array[String] = []
	for other: String in laid.taken_by(rect, frame, cell.z - 1):
		if catalogue.drawn(other):
			found.append(other)
	for other: String in laid.taken_by(rect, frame, cell.z, [id]):
		if catalogue.drawn(other) and laid.ground.room_floor(other) < laid.ground.room_floor(id) - 0.01:
			found.append(other)
	return found

## The finer kinds of a closed side (TODO Y.10, `side_kinds` of data/overlays/readings_sides.json, OverlaySchema.SIDE_KINDS)
## and the coarse kind (`boundaries`, boundary()) each is drawn over, lowest first: where both rooms of a side name one
## of the drawn kind, the higher here wins, then the room with the lower id, so that both rooms find the same.
const SIDE_STYLES: Array[String] = ["hedge", "bank", "brush", "thorns", "wood_edge", "fence", "scree", "crag", "ruin_wall",
	"cliff", "low_wall", "parapet", "earth_wall", "palisade", "town_wall"]
const SIDE_STYLE_KIND: Dictionary = {"hedge": "hedge", "bank": "hedge", "brush": "hedge", "thorns": "hedge",
	"wood_edge": "hedge", "fence": "hedge", "scree": "rock", "crag": "rock", "ruin_wall": "stone", "cliff": "rock",
	"low_wall": "stone", "parapet": "stone", "earth_wall": "stone", "palisade": "stone", "town_wall": "stone"}

## What a closed side is, finer than its coarse kind `kind` (rock, hedge or stone, as boundary() resolved it): the
## `side_kinds` entry ({kind, height?, along?, gate?, evidence}) of this room's side or of a room across's side facing it
## (`neighbours`) whose kind is drawn over `kind` (SIDE_STYLE_KIND; a ruined wall over rock as well, where it is drawn
## as a band: RoomSides.build_side()), read first; {} where none is, and the side is drawn by its coarse kind. A sea
## edge is never one.
static func side_style(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array,
		kind: String) -> Dictionary:
	if not BuildClock.on:
		return _side_style_body(catalogue, overlay, id, side, neighbours, kind)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _side_style_body(catalogue, overlay, id, side, neighbours, kind)
	BuildClock.leave(&"MapPresentation.side_style", clock_at)
	return result

static func _side_style_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array,
		kind: String) -> Dictionary:
	var best: Dictionary = {}
	var best_rank: int = -1
	var best_room: String = ""
	var pairs: Array = [[id, side]]
	# Every room across on the map, discovered or not: the side's look comes from the map, never from which neighbours happen to be
	# drawn (a side built before its neighbour was seen and one built after were different barriers; FEAT.91 package 11's one barrier
	# per edge keeps the first). It is this room's own side: nothing of the room across is shown.
	for other: Variant in neighbours:
		if catalogue.rooms.has(str(other)):
			pairs.append([str(other), (side + 2) % 4])
	for pair: Array in pairs:
		var kinds: Variant = overlay.resolve(catalogue, str(pair[0])).get("side_kinds", {})
		if not kinds is Dictionary:
			continue
		var entry: Variant = (kinds as Dictionary).get(SIDES[int(pair[1])])
		if not entry is Dictionary:
			continue
		var style: String = str((entry as Dictionary).get("kind", ""))
		var drawn: String = str(SIDE_STYLE_KIND.get(style, ""))
		if drawn != kind and not (style == "ruin_wall" and kind == "rock"):
			continue
		# A gate's entry over a plain one of the same kind.
		var rank: int = SIDE_STYLES.find(style) * 2 + (1 if bool((entry as Dictionary).get("gate", false)) else 0)
		if rank > best_rank or (rank == best_rank and str(pair[0]) < best_room):
			best = entry
			best_rank = rank
			best_room = str(pair[0])
	# A town's edge its area states a fence (FIX.57) is the fence side kind where no reading names the side, from
	# either room, so both copies draw it alike.
	if best.is_empty() and kind == TOWN_FENCE_KIND:
		for pair: Array in pairs:
			if town_fence(catalogue, overlay, str(pair[0]), int(pair[1])):
				return {"kind": "fence", "evidence": TOWN_FENCE_EVIDENCE}
	if best.is_empty() and kind == "stone":
		# A wall top's closed sides are its parapet (FIX.71), asked of the room itself: the room across, a house under
		# the walk or a street beside it, keeps its own wall on its copy.
		if wall_top(catalogue, overlay, id):
			return {"kind": "parapet", "make": parapet_make(catalogue, overlay, id), "evidence": WALL_TOP_EVIDENCE}
		# The top of Caras Galadhon's green earth wall: its closed sides the turf crest, asked of the room itself.
		if earth_wall_top(catalogue, overlay, id):
			return {"kind": "earth_wall", "evidence": EARTH_WALL_EVIDENCE}
		# An open timber watch platform: its closed sides a rail of timber boards, waist to chest high, asked of the room
		# itself.
		if watch_platform(catalogue, overlay, id):
			return {"kind": "parapet", "make": "timber", "evidence": WATCH_EVIDENCE}
		# A town's edge its area states a low wall (FIX.57's rest), from either room, as the fence.
		for pair: Array in pairs:
			var walled: String = Settlements.town_wall_kind(catalogue, overlay, str(pair[0]), int(pair[1]))
			if not walled.is_empty():
				return {"kind": walled, "evidence": Settlements.TOWN_WALL_EVIDENCE % walled}
	return best

## The pier, jetty, dock, landing or quay a room's words name (`waterfront`, tools/readings_place.py, TODO FIX.73):
## {kind, deck (planks or stone), water_sides, evidence}, or {}.
static func waterfront(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var front: Variant = overlay.resolve(catalogue, id).get("waterfront", {})
	return front if front is Dictionary else {}

## The waterfront of a room drawn as a deck over water (FIX.73: "piers, jetties, docks and landings as plank decks over
## water"), or {}: a pier, jetty, dock or landing under the sky. A room of water under the sky gets its deck too, over
## its water (FIX.73's second step, the user: "Yes, a deck over the water": The Natural Pier on Celebrant 17143, A Small
## Pier 113467, A Ruined Log Dock in the River 105885, Small Landing 118302): its terrain stays the game's, and the deck
## is walked as a bridge's deck over a river is (Walker.room_water(): no wading or swimming on it), its water laid
## under it as under any waterfront's deck (MapTerrain.waterfront_drop()). They kept their water and had no deck. Under
## the water (UNDERWATER), indoors and under rock the room keeps its walls and gets a landing inside instead
## (inside_landing()).
static func waterfront_deck(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> Dictionary:
	var front: Dictionary = waterfront(catalogue, overlay, id)
	if not str(front.get("kind", "")) in DECK_FRONTS or catalogue.field(id, "terrain", "") == "UNDERWATER" \
			or is_indoor(catalogue, overlay, id, layout):
		return {}
	return front

## What the bake stands over water as a deck (room.deck's one owner, FIX.807): the waterfront's kind of a room drawn as a deck over
## water (waterfront_deck(): pier, jetty, dock, landing, vessel), "wharf" for a timber wharf on pilings along its water (wharf(): Tharbad's
## On the Docks 119659, Broad Pier 110637, Small Ship Dock 1721), else "". bake/steps/bake_facts.gd ships it as `deck_fronts`.
static func deck_over_water(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	var front: Dictionary = waterfront_deck(catalogue, overlay, id, layout)
	if not front.is_empty():
		return str(front.get("kind", ""))
	return "wharf" if wharf(catalogue, overlay, id, layout) else ""

## Whether a quay is a timber wharf (FIX.73's second step, the user: "Timber wharf where it says planks"): a quay under
## the sky whose words give planks as its ground (`waterfront`.deck planks: twelve, the Grey Havens' Fish, Ferry, Herb,
## Textile and Grand Quays, Small Ship Dock and Broad Pier, Upon the Lamplit Quay, Tharbad's On the Docks). Its floor is
## planks to the water's edge and its edge timber on pilings (ObjectBridges.build_wharf_floor(), build_wharf_edge()),
## with no stone face; a quay whose words say stone or name nothing keeps its stone edge (quay_sides()).
static func wharf(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var front: Dictionary = waterfront(catalogue, overlay, id)
	return str(front.get("kind", "")) == "quay" and str(front.get("deck", "")) == "planks" \
		and not catalogue.field(id, "terrain", "") in WATERY and not is_indoor(catalogue, overlay, id, layout)

## The landing a waterfront indoors or under rock has at its water (FIX.73's second step, the user: "Give them a small
## landing": By the Stinking Pool 4015, Tharbad's A Landing 11653, the cave's Landing 110036), or {}: {side, deck}, the
## side its water is on and the deck (planks, logs or stone) of its words. The side is the first of its water sides its
## own way leads through into a room of water (the pool, the catacombs' water, the stream), else its first water side.
## The room keeps its walls, and no sea is drawn outside it (InstanceSurround, SeaLevel: the sea is a waterfront's under
## the open sky only). They had no deck or edge at all.
static func inside_landing(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> Dictionary:
	var front: Dictionary = waterfront(catalogue, overlay, id)
	if front.is_empty() or catalogue.field(id, "terrain", "") in WATERY or not is_indoor(catalogue, overlay, id, layout):
		return {}
	var water: Array = front.get("water_sides", [])
	var side: int = -1
	for at: int in range(4):
		if not SIDES[at] in water:
			continue
		if side < 0:
			side = at
		for target: String in ExitRule.of_room(catalogue.rooms, id, SIDES[at]):
			if catalogue.field(target, "terrain", "") in WATERY:
				return {"side": at, "deck": str(front.get("deck", "planks"))}
	return {} if side < 0 else {"side": side, "deck": str(front.get("deck", "planks"))}

## The sides of a quay drawn as its edge (FIX.73: "quays as a stone edge with the water along one side"; a timber
## wharf's of timber, wharf()): its water sides that are open (no way through, no door: boundary()'s `sea` or kind
## none), [] for any other room.
static func quay_sides(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> Array[int]:
	var result: Array[int] = []
	var front: Dictionary = waterfront(catalogue, overlay, id)
	if str(front.get("kind", "")) != "quay" or catalogue.field(id, "terrain", "") in WATERY or is_indoor(catalogue, overlay, id, layout):
		return result
	for side: int in range(4):
		if not SIDES[side] in front.get("water_sides", []):
			continue
		var edge: Dictionary = boundary(catalogue, overlay, id, side, null, true, layout)
		if str(edge["kind"]) == "none" and not bool(edge["opening"]):
			result.append(side)
	return result

## Whether a side's door is a boulder closing a mouth in the rock: the envelope of this room says so of the side, or
## that of a room across of the side facing it (OverlaySchema "envelope", its `sides`).
static func boulder_door(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array) -> bool:
	if overlay == null:
		return false
	if envelope_door(catalogue, overlay, id, side) == "boulder":
		return true
	for other: Variant in neighbours:
		if catalogue.drawn(str(other)) and envelope_door(catalogue, overlay, str(other), (side + 2) % 4) == "boulder":
			return true
	return false

## The door an envelope says a side of a room has ("boulder"), "" for none.
static func envelope_door(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> String:
	var envelope: Variant = overlay.resolve(catalogue, id).get("envelope")
	if not envelope is Dictionary or not (envelope as Dictionary).get("sides") is Dictionary:
		return ""
	var entry: Variant = (envelope["sides"] as Dictionary).get(SIDES[side])
	return str((entry as Dictionary).get("door", "")) if entry is Dictionary else ""

## What the side a way without a door crosses is built as where the words of either room name an opening on it
## (named_opening()): what the words put the opening in (a wall or a palisade is stone, a hedge a hedge), else the
## kind a statement with no material is built of (stated_kind()) in the room that names it; the higher of the two where both do, "" where neither does.
## Both rooms ask it alike, so both copies of the side agree (TODO FIX.65).
##
## Indoors and under rock too (FEAT.144 T3): a doorway, gateway, archway or wicket the clause names on this side is the wall's
## opening there. Under the open sky it also keeps the way from standing open across half the side (MapRoomView.open_wide()), and
## a built opening (a gate too) counts only where a room is a town's or a building's (built_room()). Words of a gap through what bounds
## the side (an archway in the hedge, a passage through the palisade) count in the open country too, where the side
## is the hedge round its gap, which keeps its natural line.
static func named_wall(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array,
		layout: MapLayout = null) -> String:
	var laid: MapLayout = on(catalogue, layout)
	var rooms: Array[String] = [id]
	var faces: Array[int] = [side]
	for neighbor: Variant in neighbours:
		var other: String = str(neighbor)
		if other == id or not catalogue.drawn(other):
			continue
		rooms.append(other)
		faces.append((side + 2) % 4)
	if SideWater.wet(catalogue, rooms):
		return ""   # no doorway, arch or kit frame stands over a ford or in water (FEAT.144 T3/T8: one rule)
	var built: bool = false
	var inside: bool = false
	for room: String in rooms:
		inside = inside or is_indoor(catalogue, overlay, room, laid) or RoomSky.look_sky_of(catalogue, overlay, room, laid) != RoomSky.OPEN
		built = built or built_room(catalogue, overlay, room, laid)
	var kind: String = ""
	for i: int in range(rooms.size()):
		var named: String = named_opening(catalogue, rooms[i], faces[i], built or inside, inside)
		if named == CLOSED:
			named = stated_kind(catalogue, overlay, rooms[i], laid)
		if not named.is_empty() and (kind.is_empty() or int(BOUNDARY_RANK[named]) > int(BOUNDARY_RANK[kind])):
			kind = named
	return kind

## What named_opening() answers for an opening whose words say nothing of what it stands in: the room's closed kind.
const CLOSED: String = "closed"

## What a room's words name an opening on one of its sides in: "" for none, "stone" or "hedge" for a gap or a way
## through a wall, a palisade or a hedge (RuleSettings.gap_words), CLOSED for one through a fence
## or, with `built`, for a gate, a gateway, a doorway or an archway (RuleSettings.opening_words) neither put somewhere
## else by the words before it (RuleSettings.opening_away: "in front of the gates") nor only seen from here (RuleSettings.opening_far: "the bree gate can be spotted"); with this side the one side its clause names
## (clause_sides()). "a low archway leads out to the street to the south"; "a passage through the wooden wall which
## lies just west now".
static func named_opening(catalogue: MapCatalogue, id: String, side: int, built: bool = true, inside: bool = false) -> String:
	if not catalogue.rooms.has(id):
		return ""
	var text: String = room_text(catalogue, id)
	var settings: RuleSettings = catalogue.rule_settings
	for found: RegExMatch in settings.regex("gap_words").search_all(text):
		if only_side(clause_sides(text, found), side):
			var through: String = found.get_string(1)
			return "hedge" if through.begins_with("hedge") else CLOSED if through.begins_with("fence") else "stone"
	if not built:
		return ""
	var away: RegEx = settings.regex("opening_away")
	var far: RegEx = settings.regex("opening_far")
	for found: RegExMatch in settings.regex("opening_words").search_all(text):
		if away.search(text.substr(0, found.get_start())) != null:
			continue
		if inside and found.get_string() in ["gate", "gates"]:
			continue   # inside, a bare "gate" is a thing in the room (a rusty iron gate), not a way (FEAT.144 T3)
		var bounds: Vector2i = clause_of(text, found)
		if far.search(text.substr(bounds.x, bounds.y - bounds.x)) != null:
			continue
		if only_side(clause_sides(text, found), side):
			return CLOSED
	return ""

## The sides the clause round some words names (RoomProps.directions_in()): within the sentence, between the commas,
## semicolons and "while", "whereas", "but" either side of them. Only the clause, not the sentence round it
## (RoomProps.directions_near() falls back to that): "a hinged gate is set" names no side, though its sentence does.
static func clause_sides(text: String, found: RegExMatch) -> Array[String]:
	var bounds: Vector2i = clause_of(text, found)
	return RoomProps.directions_in(text.substr(bounds.x, bounds.y - bounds.x))

## Where the clause round some words starts and ends in the text (clause_sides()).
static func clause_of(text: String, found: RegExMatch) -> Vector2i:
	var from: int = text.rfind(".", found.get_start()) + 1
	var to: int = text.find(".", found.get_end())
	if to < 0:
		to = text.length()
	for boundary: String in [", ", "; ", " while ", " whereas ", " but "]:
		var before: int = text.rfind(boundary, found.get_start())
		if before >= from and before + boundary.length() <= found.get_start():
			from = before + boundary.length()
		var after: int = text.find(boundary, found.get_end())
		if after >= 0 and after < to:
			to = after
	return Vector2i(from, to)

## Whether the sides named are this side alone.
static func only_side(named: Array[String], side: int) -> bool:
	return named.size() == 1 and named[0] == SIDES[side]

## Whether a side is the mouth of a cave onto the open country: a way between a room of cave terrain
## under rock and a room under the open sky, asked of either of them. It is drawn as a wall of the
## cave's rock with a hole in it (CaveKit.segments(), MapRoomView.build_cave_boundary()), not as a
## side standing open from corner to corner, which read as a wall left out: "not a square wall fully
## open". A way on into more of the cave, or from the country on into more of it, stays open.
##
## The room across is the room beside it on the layout or, for the entrance of a cave drawn in place
## (MapLayout, "in place"), the room its way leads to in the frame the cave stands in (across()). The
## room a space is entered from builds nothing on that side: the cave's own entrance builds the mouth,
## or its model stands there.
static func cave_mouth(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, on_layout: MapLayout = null) -> bool:
	var layout: MapLayout = on(catalogue, on_layout)
	if not SpaceNesting.outer_portal(layout, id, side).is_empty() or not SpaceNesting.inner_footprint(layout, id, side).is_empty() \
			or not layout.side_door(id, side).is_empty():
		return false
	var others: Array = across(catalogue, id, side, layout)
	var mine: bool = CaveRule.applies_to(catalogue.field(id, "terrain", ""))
	var caves: bool = mine
	for other: String in others:
		caves = caves or CaveRule.applies_to(catalogue.field(other, "terrain", ""))
	if not caves:
		return false
	var sky: String = RoomSky.look_sky_of(catalogue, overlay, id, layout)
	for other: String in others:
		var theirs: String = RoomSky.look_sky_of(catalogue, overlay, other, layout)
		if mine and sky == RoomSky.UNDERGROUND and theirs == RoomSky.OPEN:
			return true
		if sky == RoomSky.OPEN and theirs == RoomSky.UNDERGROUND \
				and CaveRule.applies_to(catalogue.field(other, "terrain", "")):
			return true
	return false

## The rooms across a side of a room: those beside it on the layout and, where its way out on that side
## leads out of its space into a frame the space stands in -- from the entrance of a cave drawn in place
## to the room it is entered from -- the rooms that way leads to. Not the other way: the room a space
## is entered from finds nobody across that side, and leaves the space's own rooms to build it.
static func across(catalogue: MapCatalogue, id: String, side: int, on_layout: MapLayout = null) -> Array:
	var layout: MapLayout = on(catalogue, on_layout)
	var found: Array = layout.beside(id, side).duplicate()
	var entry: Dictionary = catalogue.exits_of(id).get(SIDES[side], {})
	var frame: StringName = layout.frame_of(id)
	if visible_exit(entry) and frame != MapLayout.WORLD:
		for target: String in entry.get("outgoing", []):
			if catalogue.rooms.has(target) and not target in found and encloses(layout, layout.frame_of(target), frame):
				found.append(target)
	return found

## Whether `outer` is a frame `frame` stands in, through the spaces between.
static func encloses(layout: MapLayout, outer: StringName, frame: StringName) -> bool:
	var up: StringName = frame
	for step: int in range(64):
		if up == MapLayout.WORLD:
			return false
		up = layout.parent_of(up)
		if up == outer:
			return true
	return false

## Whether a hand set what a side is built of, from either room sharing it.
## Whether a side of a room is the edge of the local space it is a room of: nobody of its frame across it,
## and no model of a space nested in it standing there, nor one of a way in. False for a room of the world.
static func edge_of_space(catalogue: MapCatalogue, id: String, side: int, on_layout: MapLayout = null) -> bool:
	var layout: MapLayout = on(catalogue, on_layout)
	# A room of a miniature is a room of the frame round it (MapLayout.realise()); it is still its space's edge.
	if layout.space_of(id) == MapLayout.WORLD or not layout.beside(id, side).is_empty():
		return false
	return SpaceNesting.outer_portal(layout, id, side).is_empty() and SpaceNesting.inner_footprint(layout, id, side).is_empty() \
		and layout.side_door(id, side).is_empty()

## What a side of a room with no way out across it is closed by, by the room alone (local_boundary()): rock under rock, dressed stone
## indoors (a roofed room's walls, a roofless building's: FIX.616); nothing under the sky, where only what states a closure closes a side (Fable E1, 2026-11-12).
static func closed_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	return stated_kind(catalogue, overlay, id, layout) if Settlements.walled_building(catalogue, overlay, id, layout) else "none"

## What a closure something states on a room's side is built of where the statement names no material (a gate the words name with no
## wall, named_wall(); a miniature's clean wall round its way out, boundary()): rock under rock, dressed stone indoors and in a town, rock
## in the hills and the mountains and by water, a hedge in the open country. Never a closure by itself: closed_kind() is.
static func stated_kind(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> String:
	var terrain: String = catalogue.field(id, "terrain", "FIELD")
	if is_indoor(catalogue, overlay, id, layout):
		return "rock" if terrain in ["TUNNEL", "CAVERN"] else "stone"
	return "stone" if terrain in ["CITY", "INDOORS"] else "rock" if terrain in Vocab.terrain("rock_look") else "hedge"

## FEAT.141 package 3 (rules R1 and R2 of the exits study, CONCEPT.md §1.3: no border where none is named; a way through open
## ground is never closed): whether a way out of room `id` at the edge of its space (edge_of_space()) stays open floor, with no
## wall, hedge or rock round its gap. So for a room of open natural ground -- a field, a forest, a road, hills, water, not
## walled in (walled_in()) and not a town's or a building's (built_room()) -- of a space drawn at the world's size: the Old
## Forest's, the Barrow-downs', the Black Forest's ways on, each a gap in a hedge nobody named ("gap in hedge" over a forest
## path, the exits census's walk-forest and random-or-maze readers). A miniature's room (MapLayout.realised()) keeps its clean
## wall with the way in its middle: its floor ends against the land round the miniature (the user, 2026-09-26). A side a hand
## set, or whose words name a border (named_wall()), keeps it.
static func open_space_edge(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout = null) -> bool:
	var laid: MapLayout = on(catalogue, layout)
	if laid.realised(id):
		return false
	return not walled_in(catalogue, overlay, id, laid) and not built_room(catalogue, overlay, id, laid) \
		and catalogue.field(id, "terrain", "") != "UNDERWATER"

## Whether a hand switched a side's border off: `boundaries` {side: "none"} on this room's copy of the side or on a room's
## across it, and no other kind stated on either (the user, 2026-10-20: "a way to NOT draw the "wall" for some exit ...
## manually"). Undone by taking the entry out. A side with a way through it keeps its own rules (boundary()).
static func hand_none(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, neighbours: Array) -> bool:
	var stated: Array[String] = []
	var ours: Dictionary = overlay.resolve(catalogue, id).get("boundaries", {})
	if ours.has(SIDES[side]):
		stated.append(str(ours[SIDES[side]]))
	for neighbor: Variant in neighbours:
		var theirs: Dictionary = overlay.resolve(catalogue, str(neighbor)).get("boundaries", {})
		if theirs.has(SIDES[(side + 2) % 4]):
			stated.append(str(theirs[SIDES[(side + 2) % 4]]))
	return not stated.is_empty() and stated.all(func(kind: String) -> bool: return kind == "none")

static func stated_boundary(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> bool:
	if (overlay.resolve(catalogue, id).get("boundaries", {}) as Dictionary).has(SIDES[side]):
		return true
	for neighbor: String in on(catalogue, layout).beside(id, side):
		if (overlay.resolve(catalogue, neighbor).get("boundaries", {}) as Dictionary).has(SIDES[(side + 2) % 4]):
			return true
	return false

## The road or trail a way out of a room carries, or {} for none. As the character knows the way,
## unless `whole` asks for the map's own, which the distant map builds from and fogs itself.
static func road(catalogue: MapCatalogue, overlay: MapOverlay, id: String, direction: String, whole: bool = false) -> Dictionary:
	var entry: Dictionary = (catalogue.rooms[id]["exits"] if whole else catalogue.exits_of(id)).get(direction, {})
	if not visible_exit(entry): return {}
	var terrain: String = PlaceFloor.terrain_of(catalogue, id)   # a natural place's road is its land's, as its floor (room_ground(), FIX.596)
	var road_to_road: bool = false
	for target: String in entry["outgoing"]:
		if catalogue.rooms.has(target) and terrain == "ROAD" and catalogue.field(target, "terrain") == "ROAD":
			road_to_road = true
	if not road_to_road and not "ROAD" in entry["flags"] and not (overlay.resolve(catalogue, id).get("trodden", {}) as Dictionary).has(direction): return {}   # a hand's track (`trodden`, FEAT.120)
	var classification: String = "road" if terrain == "ROAD" else "trail"
	var style: String = "dirt" if classification == "road" else "trail"
	if terrain in ["CITY", "INDOORS"]: style = "paved"
	elif terrain in ["HILLS", "MOUNTAINS", "TUNNEL", "CAVERN"]: style = "gravel"
	var patch: Dictionary = overlay.resolve(catalogue, id)
	style = str((patch.get("trodden", {}) as Dictionary).get(direction, patch.get("road_style", style)))
	return {"classification": classification, "style": style, "width": float(ROAD_WIDTH[style])}

static func roads(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	if not BuildClock.on:
		return _roads_body(catalogue, overlay, id)
	var clock_at: int = BuildClock.enter()
	var result: Dictionary = _roads_body(catalogue, overlay, id)
	BuildClock.leave(&"MapPresentation.roads", clock_at)
	return result

static func _roads_body(catalogue: MapCatalogue, overlay: MapOverlay, id: String) -> Dictionary:
	var result: Dictionary = {}
	for side: int in range(4):
		var direction: String = SIDES[side]
		if catalogue.discovery.secret_unknown(catalogue, id, direction): continue
		var own: Dictionary = road(catalogue, overlay, id, direction)
		var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
		for neighbor: String in catalogue.layout.beside(id, side):
			var reverse: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
			if not ((neighbor in entry.get("outgoing", []) and visible_exit(entry)) or (id in reverse.get("outgoing", []) and visible_exit(reverse))): continue
			var other: Dictionary = road(catalogue, overlay, neighbor, SIDES[(side + 2) % 4])
			if own.is_empty() and not other.is_empty(): own = other.duplicate()
			if not own.is_empty() and not other.is_empty():
				own["edge_width"] = (float(own["width"]) + float(other["width"])) / 2
				# The style the room across draws its end of the road in, which the floor's road blends towards at the
				# side (terrain.gdshader's road_partner_styles): each room drew its own style up to the side, and ruts,
				# stones and colour changed there, a dirt road into the hills turning to gravel on the line between.
				own["partner_style"] = other["style"]
		if not own.is_empty():
			if not own.has("edge_width"): own["edge_width"] = own["width"]
			if not own.has("partner_style"): own["partner_style"] = own["style"]
			result[direction] = own
	# The arms of the trodden paths (path_arms()). A road already on the side wins; where it is the course's own way out,
	# it leaves by the course's crossing, where the path over the land comes to the side.
	var arms: Dictionary = path_arms(catalogue, id)
	for direction: String in arms:
		var arm: Dictionary = arms[direction]
		if not result.has(direction):
			result[direction] = arm
		elif bool(arm["own"]):
			(result[direction] as Dictionary)["offset"] = arm["offset"]
	return result

# --- The trodden paths' arms on the floors (docs/current/ground-and-ways.md, "Trodden paths"; package P2) ---------------------------

## How far a path's arm keeps from the corners of its side, beyond its half-width, in units.
const PATH_CORNER_CLEAR: float = 0.5

## The arms the floor of a room draws of the trodden paths that touch it (MapLayout.paths_touching(), PathRecord), by
## the side's direction, each a road as road() gives one in the trail style a climb left as a slope has
## (RoomWays.TRAIL), with `offset` where it leaves its side (path_offset(): the course's crossing there, so that
## the path over the land meets it), `path` the course's kind and `own` whether the side is the room's own way out
## along the course (the from room's named side, the to room's way back by the side it is entered by):
##   - the from room: on its named side;
##   - the to room: on the side the course enters it by (`enter_side`);
##   - the pivot (K's open room, X's open room beyond the free cell): one arm on the side the course comes in by and one
##     on the side it leaves by, which meet in the room as a quarter turn round its corner.
## The floor's road (MapTerrain.lay_floor(), terrain.gdshader) bends and meanders them as it does every road.
## None while the layout does not draw paths (MapLayout.paths_drawn), and none for a river's channel or a way under a
## bridge. A steep record (package P8) has its arms as any other, its climb's piece besides (PathClimbs); the from room's
## arm of a sideways climb is on the side its course leaves by, the exit being up or down. With Discovery mode on, the
## from room's arm shows as its exit does (none through a secret door not found); the to room's and the pivot's only
## when path_shown().
static func path_arms(catalogue: MapCatalogue, id: String) -> Dictionary:
	var arms: Dictionary = {}
	var layout: MapLayout = catalogue.layout
	if layout == null or not layout.paths_drawn:
		return arms
	for record: PathRecord in layout.paths_touching(id):
		if record.river or record.kind == PathRecord.UNDER or record.crossings.is_empty():
			continue
		var crossings: Array[PathRecord.Crossing] = record.crossings
		if id == record.from and not catalogue.discovery.secret_unknown(catalogue, id, record.dir):
			add_path_arm(arms, layout, id, crossings[0].side, crossings[0], record, true)
		if not path_shown(catalogue, record):
			continue
		if id == record.to:
			var back: PathRecord = layout.path_of(id, Grid.SIDES[record.enter_side])
			add_path_arm(arms, layout, id, record.enter_side, crossings[crossings.size() - 1], record, back == record)
		if id == record.pivot:
			var at: Vector3i = layout.cell_of(id)
			for index: int in range(1, crossings.size()):
				var crossing: PathRecord.Crossing = crossings[index]
				if crossing.cell != Vector2i(at.x, at.y):
					continue
				var before: PathRecord.Crossing = crossings[index - 1]
				add_path_arm(arms, layout, id, (before.side + 2) % 4, before, record, false)
				add_path_arm(arms, layout, id, crossing.side, crossing, record, false)
	return arms

## One arm of a path on a room's side (path_arms()); the first course to a side keeps it.
static func add_path_arm(arms: Dictionary, layout: MapLayout, id: String, side: int, crossing: PathRecord.Crossing,
		record: PathRecord, own: bool) -> void:
	if side < 0 or arms.has(SIDES[side]):
		return
	var arm: Dictionary = RoomWays.TRAIL.duplicate()
	arm["edge_width"] = arm["width"]
	arm["partner_style"] = arm["style"]
	arm["offset"] = path_offset(layout, id, side, crossing, float(arm["width"]))
	arm["path"] = record.kind
	arm["own"] = own
	arms[SIDES[side]] = arm

## Where a course crosses a side of a room, as the floor's roads read their offsets (terrain.gdshader's road_offsets,
## MapTerrain.road_leaves()): in units from the middle of the room's side, east along a north or south side, south
## along a west or east one. The crossing's own offset (PathRecord.Crossing: -0.5 to 0.5 of its cell's side, east or
## north) is taken along the side from the crossing cell's middle, so that both rooms of a line, and the land's path
## over a free cell, put it at one point; it is kept `width` / 2 + PATH_CORNER_CLEAR clear of the room's corners.
static func path_offset(layout: MapLayout, id: String, side: int, crossing: PathRecord.Crossing, width: float) -> float:
	var centre: Vector2 = layout.centre_of(id)
	var dims: Vector2 = layout.dims_of(id)
	var across_ns: bool = side % 2 == 1
	var along: float = (float(crossing.cell.x) + crossing.offset - centre.x) if across_ns \
		else -(float(crossing.cell.y) + crossing.offset - centre.y)
	var half: float = (dims.x if across_ns else dims.y) * Grid.SIZE * 0.5
	var reach: float = maxf(half - width * 0.5 - PATH_CORNER_CLEAR, 0.0)
	return clampf(along * Grid.SIZE, -reach, reach)

## Whether the whole of a course shows, beyond its from room's own arm (docs/current/ground-and-ways.md, "Trodden paths"): with
## Discovery mode on, only when both its rooms were entered and no secret door not found lies on the way (as ExitLines'
## shown_jumps() draws a line).
static func path_shown(catalogue: MapCatalogue, record: PathRecord) -> bool:
	if not catalogue.discovery.enabled:
		return true
	return catalogue.discovery.visited.has(record.from) and catalogue.discovery.visited.has(record.to) \
		and not catalogue.discovery.secret_unknown(catalogue, record.from, record.dir)

## The rooms whose floors draw arms of the paths that touch a room (path_arms(): each course's from, to and pivot),
## the room itself among them: what Discovery mode builds again when the room is entered or a secret door of it found.
static func path_rooms(layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	if layout == null or not layout.paths_drawn:
		return found
	for record: PathRecord in layout.paths_touching(id):
		for room: String in [record.from, record.to, record.pivot]:
			if not room.is_empty() and not room in found:
				found.append(room)
	return found

static func is_deathtrap(catalogue: MapCatalogue, id: String) -> bool:
	return "DEATHTRAP" in ((catalogue.rooms.get(id, {}) as Dictionary).get("fields", {}) as Dictionary).get("loadflag", [])   # a record with no fields (a test's, a room not read yet) is no deathtrap (FIX.633)

static func secret_door(entry: Dictionary) -> bool:
	if not BuildClock.on:
		return _secret_door_body(entry)
	var clock_at: int = BuildClock.enter()
	var result: bool = _secret_door_body(entry)
	BuildClock.leave(&"MapPresentation.secret_door", clock_at)
	return result

static func _secret_door_body(entry: Dictionary) -> bool:
	return "DOOR" in entry.get("flags", []) and "HIDDEN" in entry.get("door_flags", [])

static func opposite(direction: String) -> String:
	return {"west": "east", "east": "west", "north": "south", "south": "north", "up": "down", "down": "up"}.get(direction, "")

static func one_way(catalogue: MapCatalogue, id: String, direction: String, target: String) -> bool:
	return not id in ExitRule.of_room(catalogue.rooms, target, opposite(direction))

## one_way() as the character may know it: with Discovery mode on only for a room it has entered, and
## by the ways back it knows, so that a room not yet entered says nothing of itself.
## Not where the room beyond has a way back in the opposite direction that nobody mapped (FIX.321): the way back is
## "not known", not "none" (back_unmapped()).
static func shown_one_way(catalogue: MapCatalogue, id: String, direction: String, target: String) -> bool:
	if back_unmapped(catalogue, direction, target):
		return false
	if not catalogue.discovery.enabled:
		return one_way(catalogue, id, direction, target)
	return catalogue.mapped(target) and not id in catalogue.known_targets(target, opposite(direction))

## Whether room `target`, reached by `direction`, has an exit back the opposite way that leads to no room of the map
## (UNMAPPED, or a room nobody has): in MUME the way back exists (FIX.321, the one-ways study's reverse-unmapped, 152
## exits, 1707 At the End of the Pier east> 1653).
static func back_unmapped(catalogue: MapCatalogue, direction: String, target: String) -> bool:
	var back: String = opposite(direction)
	if back.is_empty() or not catalogue.rooms.has(target):
		return false
	return visible_exit(catalogue.rooms[target]["exits"].get(back, {})) and ExitRule.of_room(catalogue.rooms, target, back).is_empty()

## Whether the way `direction` out of `id` to `target` is SAID to be one way -- the warning on the floor
## (exit_warning()), the room panel's "oneway" (exit_flag_words()), the menu's "one way" and the minimap's stroke
## (Minimap.one_ways()) all ask here: shown_one_way(), but never of a way that leads at random or by a rule of MUME's
## own (shifting_exit()), nor out of a maze's room (maze_room()), whose exits out of order are the maze.
## `as_known` false asks it of the whole map, Discovery aside (the road signs, RoomExits.sign_kinds(), which Discovery
## then shows or not by its own rule).
static func says_one_way(catalogue: MapCatalogue, id: String, direction: String, target: String, as_known: bool = true) -> bool:
	var said: bool = shown_one_way(catalogue, id, direction, target) if as_known \
		else (one_way(catalogue, id, direction, target) and not back_unmapped(catalogue, direction, target))
	return said and not shifting_exit(catalogue.exits_of(id).get(direction, {})) and not maze_room(catalogue, id)

## The rooms an exit leads to, the one a step takes first. MMapper keeps every room it has seen an
## exit lead to, and a stray one is as much the exit as the true one: the Old East Road's way east
## into Bree names both the room under the hedge beside it, with a way back, and the West Gate far
## off, with none, and a step that refused to choose between them did nothing at all. So the room
## with a way back comes first, then the one standing beside the room on the layout, then the map's
## order; a deathtrap comes last, behind every room that is not one. 62 exits of adra.xml lead to
## more than one room; this settles 45 of them, and the other 17 -- mazes of rooms alike -- keep the
## map's order.
static func ranked_targets(catalogue: MapCatalogue, id: String, direction: String) -> Array[String]:
	var ranked: Array[String] = ExitRule.of_room(catalogue.rooms, id, direction)
	if ranked.size() < 2:
		return ranked
	var ranks: Dictionary[String, int] = {}
	for target: String in ranked:
		ranks[target] = target_rank(catalogue, id, direction, target)
	var order: Dictionary[String, int] = {}
	for index: int in range(ranked.size()):
		order[ranked[index]] = index
	ranked.sort_custom(func(a: String, b: String) -> bool:
		return ranks[a] > ranks[b] or (ranks[a] == ranks[b] and order[a] < order[b]))
	return ranked

## How good a destination of an exit is for a step to take: see ranked_targets().
static func target_rank(catalogue: MapCatalogue, id: String, direction: String, target: String) -> int:
	var rank: int = 0 if is_deathtrap(catalogue, target) else 4
	if not one_way(catalogue, id, direction, target):
		rank += 2
	var side: int = SIDES.find(direction)
	var layout: MapLayout = catalogue.layout
	if side >= 0:
		if RectIndex.adjacent(layout, id, target, side):
			rank += 1
	elif direction in ["up", "down"] and layout.frame_of(id) == layout.frame_of(target) \
			and layout.cell_of(target) - layout.cell_of(id) == Vector3i(0, 0, 1 if direction == "up" else -1):
		rank += 1
	return rank

## The room a step `direction` from `id` goes to (ranked_targets()), or "" where it leads nowhere.
static func step_target(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if catalogue.discovery.secret_unknown(catalogue, id, direction):
		return ""
	var ranked: Array[String] = ranked_targets(catalogue, id, direction)
	return ranked[0] if not ranked.is_empty() else ""

## Whether the exit's first room is no better than the next (ranked_targets()): nothing on the map
## tells them apart, and the step only takes the map's first.
static func step_tied(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	var ranked: Array[String] = ranked_targets(catalogue, id, direction)
	return ranked.size() > 1 and target_rank(catalogue, id, direction, ranked[0]) \
		== target_rank(catalogue, id, direction, ranked[1])

## How a way is gone, from its flags, in the room panel's words: "climb" where MUME wants a climb
## (CLIMB, 1,906 exits of adra.xml), "fall" where the way drops the one taking it (FALL, 49), "hurts"
## where going that way does harm (DAMAGE alone, 17 -- into a brush fire), and "climb, may fall" or
## "climb, hurts" where a climb is both. "" for a way walked. MMapper colours these sides' walls
## on its map for the same reason: the exit is there, but it is not an ordinary step.
static func exit_manner(entry: Dictionary) -> String:
	var flags: Array = entry.get("flags", [])
	if not "EXIT" in flags:
		return ""
	var climb: bool = "CLIMB" in flags
	if "FALL" in flags:
		return "climb, may fall" if climb else "fall"
	if "DAMAGE" in flags:
		return "climb, hurts" if climb else "hurts"
	return "climb" if climb else ""

## Whether the road signs of the way `direction` out of room `id` (RoomExits.exit_signs(): one-way, climb, no-ride)
## may stand (FEAT.11, decision 1): always outside Discovery mode; with it on, once that way was learned, or at once
## while the Discovery option "Exit signs before learning" is on.
static func exit_signs_known(catalogue: MapCatalogue, id: String, direction: String) -> bool:
	return catalogue.discovery.signs_shown(id, direction)

## The warning over a way out: "DEATH" into a deathtrap, "ONE WAY" where the room it takes to has no
## way back, "NOT MAPPED" where nobody mapped its end, "NO RETURN" on a side the room beside comes in by
## with no way back; "" for none. With Discovery mode on, what a warning says of the room beyond counts
## only for a room the character has entered, a deathtrap too (docs/current/hud-and-input.md, "Discovery mode") -- but for death at a way out
## of a room entered while Discovery's "Show deathtraps anyway" is on (FEAT.9, FEAT.11:
## DiscoveryPolicy.deathtrap_warned()) --, and a secret not found warns of nothing. A way that leads at random or by MUME's own rule (shifting_exit()) is neither one
## way nor the far side of one, and no room of a maze (maze_room()) says either of its ways, nor is it said
## of a maze's room beside; death is said everywhere, in a maze too.
static func exit_warning(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if catalogue.discovery.secret_unknown(catalogue, id, direction): return ""
	for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
		if is_deathtrap(catalogue, target) and (catalogue.mapped(target) or catalogue.discovery.deathtrap_warned(id)): return "DEATH"
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	# One way where the room a step goes to has no way back: a stray destination beside the true one
	# (ranked_targets()) does not make the exit one.
	var taken: String = step_target(catalogue, id, direction)
	if not taken.is_empty() and says_one_way(catalogue, id, direction, taken):
		return "ONE WAY"
	# An exit MUME has and nobody has mapped (UNMAPPED): it is drawn, but no room is known at its end
	# -- 348 exits of adra.xml, among them the way down beside the Brandywine Bridge.
	if taken.is_empty() and visible_exit(entry): return "NOT MAPPED"
	var side: int = SIDES.find(direction)
	if side >= 0 and ExitRule.of_room(catalogue.rooms, id, direction).is_empty():
		var back: String = opposite(direction)
		for neighbor: String in catalogue.layout.beside(id, side):
			if catalogue.mapped(neighbor) and id in catalogue.known_targets(neighbor, back) \
					and says_one_way(catalogue, neighbor, back, id, false) and not maze_room(catalogue, id):
				return "NO RETURN"
	return ""

## Whether a way leads at random or by a rule of MUME's own (RANDOM, SPECIAL): where it takes is not the map's to
## say, so it is neither one way nor the far side of one (says_one_way(), exit_warning()), as it is no line
## (ExitLines.jumps_of()).
static func shifting_exit(entry: Dictionary) -> bool:
	var flags: Array = entry.get("flags", [])
	return "RANDOM" in flags or "SPECIAL" in flags

## Whether a room is a maze's, by the map's one rule (MazeRule, MapCatalogue.maze), which the exit lines and the far
## ways read too: a way along the ground that loops back to it or leads at random, a name that says so (the rules'
## `maze_name`), or a wilderness of rooms of one name joined out of order -- the Old Forest, the Barrow-downs, the
## Midgewater Marshes, Woody End, the Broken Forest. In a maze the exits out of order are the point, and a warning on
## each would only scribble over it. False for a room the map does not hold.
static func maze_room(catalogue: MapCatalogue, id: String) -> bool:
	return catalogue.maze.is_maze(id)

## The rooms whose exits' marks on the floor are shown while the character stands in `id` (RoomExits): the room
## itself and the rooms round it -- those its ways lead to, up and down too, those beside it on the layout, and those
## with a way into it, wherever they stand. Further off a mark says nothing a step could use, and from above the
## marks of every room built were stray strokes all over the land.
static func mark_rooms(catalogue: MapCatalogue, id: String) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	if not catalogue.rooms.has(id):
		return found
	found[id] = true
	var layout: MapLayout = catalogue.layout
	for direction: String in catalogue.rooms[id]["exits"]:
		for to: String in ExitRule.of_room(catalogue.rooms, id, direction):
			found[to] = true
	for side: int in range(4):
		for other: String in layout.beside(id, side):
			found[other] = true
	layout.build_incoming()
	for from: String in layout.frames.incoming.get(id, []):
		found[from] = true
	return found

## MMapper's exit and door flags as the room panel's flags line writes them (InfoBar.flag_line()):
## short, lower case, no underscores, as a player says them. EXIT, DOOR and ROAD are left out -- the
## exits line and the doors line say the first two, the road is drawn -- and so is NO_MATCH, which is
## about how MMapper matches MUME's exits line and says nothing to a player.
const EXIT_FLAG_WORDS: Dictionary = {"CLIMB": "climb", "RANDOM": "random", "SPECIAL": "special", "FLOW": "flow",
	"NO_FLEE": "noflee", "DAMAGE": "damage", "FALL": "fall", "GUARDED": "guarded", "UNMAPPED": "unmapped"}
const DOOR_FLAG_WORDS: Dictionary = {"HIDDEN": "hidden", "NEED_KEY": "needkey", "NO_BLOCK": "noblock",
	"NO_BREAK": "nobreak", "NO_PICK": "nopick", "NO_BASH": "nobash", "DELAYED": "delayed", "ACTION": "action",
	"CALLABLE": "callable", "KNOCKABLE": "knockable", "MAGIC": "magic"}

## What is out of the ordinary about a way out, as the short words the room panel's flags line
## groups by: the exit's flags and its door's (EXIT_FLAG_WORDS, DOOR_FLAG_WORDS), and what the map
## says of the rooms it leads to -- "deathtrap" where one of them is one, "oneway" where the room a
## step takes has no way back (says_one_way(): not of a way at random nor in a maze), "noride" from a room a horse can be ridden in to one it cannot, and
## "2 rooms" and the like where the map gives it several. Empty for an ordinary opening. With
## Discovery mode on, the words about the rooms beyond count only the rooms the character has entered.
static func exit_flag_words(catalogue: MapCatalogue, id: String, direction: String) -> PackedStringArray:
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	var words: PackedStringArray = []
	var flags: Array = entry.get("flags", [])
	for flag: String in EXIT_FLAG_WORDS:
		if flag in flags:
			words.append(EXIT_FLAG_WORDS[flag])
	if "DOOR" in flags:
		for flag: String in DOOR_FLAG_WORDS:
			if flag in entry.get("door_flags", []):
				words.append(DOOR_FLAG_WORDS[flag])
	var targets: Array[String] = ExitRule.of_room(catalogue.rooms, id, direction)
	if targets.is_empty():
		# A way MUME lists that nobody has walked, flagged or not.
		if visible_exit(entry) and not "unmapped" in words:
			words.append("unmapped")
		return words
	var known: Array[String] = targets.filter(func(target: String) -> bool: return catalogue.mapped(target))
	for target: String in known:
		if is_deathtrap(catalogue, target):
			words.append("deathtrap")
			break
	var taken: String = step_target(catalogue, id, direction)
	if not taken.is_empty() and catalogue.mapped(taken) and not is_deathtrap(catalogue, taken):
		if says_one_way(catalogue, id, direction, taken):
			words.append("oneway")
		if rides_into_noride(catalogue, id, taken):
			words.append("noride")
	if known.size() > 1:
		words.append("%d rooms" % known.size())
	return words

## Whether a step from room `id` into room `taken` goes from where a horse can be ridden to where it cannot, by
## MMapper's `ridable` field of the two rooms (the map's flag, never words read here): the "noride" of the room panel's
## flags line (exit_flag_words()) and the no-ride road sign at the exit (RoomExits.sign_kinds()).
static func rides_into_noride(catalogue: MapCatalogue, id: String, taken: String) -> bool:
	return catalogue.field(id, "ridable") == "RIDABLE" and catalogue.field(taken, "ridable") == "NOT_RIDABLE"

## How much higher the room a step `direction` from `id` takes stands than `id`, in world units, as
## the layout stands the two -- the land under each, its own raising, and the storeys between -- or
## 0 where the step leads nowhere. What says whether a climb goes up or down (climb_way()).
static func step_rise(catalogue: MapCatalogue, id: String, direction: String) -> float:
	var taken: String = step_target(catalogue, id, direction)
	if taken.is_empty() or not catalogue.rooms.has(taken):
		return 0.0
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var origin: Vector3i = layout.cell_of(id)
	return RectIndex.room_transform(layout, taken, frame, origin).origin.y - RectIndex.room_transform(layout, id, frame, origin).origin.y
## A climb this much higher or lower than the room is said to go up or down; less is a climb along.
const CLIMB_RISE: float = 0.75

## Which way a climb or a fall across a side goes, as the exit's label and its mark on the floor show
## it: "up" where the room it takes stands at least CLIMB_RISE higher, "down" where it stands as much
## lower, "" where the two are about level or the step leads nowhere. MUME says a way is climbed but
## not which way; the heights the rooms stand at (the land, the raising, the storeys) do.
static func climb_way(catalogue: MapCatalogue, id: String, direction: String) -> String:
	if direction == "up" or direction == "down":
		return direction
	var rise: float = step_rise(catalogue, id, direction)
	return "up" if rise >= CLIMB_RISE else "down" if rise <= -CLIMB_RISE else ""

## The door on one side of a room, from whichever of the two rooms maps it, with its name.
##
## Which faces are doors is ExitRule.door_face()'s (FIX.928), applied as the map is read: a DOOR on one face of a two-way side is taken
## off there, so the look across below finds only a one-way's door (a room across whose way leads here, with no way back).
##
## MMapper keeps a door's name on each side's exit separately, and a map often names it on one
## side only: in adra.xml 36 hidden doors are named from the far side and not from the near one.
## The entry is therefore a copy with the name filled in from the far side when the near one has
## none, so both rooms label the same door alike.
##
## The copy also carries what the door's flags say from both rooms (doors by flag, TODO 3.2): "flags_both", the
## door flags of both rooms' exits through the side (side_door_flags()), and "shown_face", the face it is a door
## on where it is a secret from one side only (one_sided_face(); with `overlay`, a hand's `one_sided_doors` too).
static func door_entry(catalogue: MapCatalogue, id: String, side: int, overlay: MapOverlay = null) -> Dictionary:
	if catalogue.discovery.secret_unknown(catalogue, id, SIDES[side]):
		return {}
	var found: Dictionary = {}
	var entry: Dictionary = catalogue.exits_of(id).get(SIDES[side], {})
	if visible_exit(entry) and ("DOOR" in entry.get("flags", []) or LegendHomeWay.is_door(catalogue, id, side)):
		found = named_door(catalogue, id, SIDES[side], entry)
	else:
		for neighbor: String in catalogue.layout.beside(id, side):
			var other: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
			if visible_exit(other) and id in other.get("outgoing", []) and "DOOR" in other.get("flags", []):
				found = named_door(catalogue, neighbor, SIDES[(side + 2) % 4], other)
				break
	if found.is_empty():
		return found
	var copy: Dictionary = found.duplicate()
	copy["flags_both"] = side_door_flags(catalogue, id, side)
	copy["shown_face"] = one_sided_face(catalogue, id, side, overlay)
	return copy

## The door flags of the door through one side, from this room's exit and from the way back of the room across it
## that leads here: MMapper keeps them on each exit apart, and the two rooms building the one door should agree.
static func side_door_flags(catalogue: MapCatalogue, id: String, side: int) -> Array[String]:
	var flags: Array[String] = []
	var entries: Array[Dictionary] = [catalogue.exits_of(id).get(SIDES[side], {})]
	for neighbor: String in catalogue.layout.beside(id, side):
		var other: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
		if id in other.get("outgoing", []):
			entries.append(other)
	for entry: Dictionary in entries:
		if visible_exit(entry) and "DOOR" in entry.get("flags", []):
			for flag: Variant in entry.get("door_flags", []):
				if not str(flag) in flags:
					flags.append(str(flag))
	return flags

## The door flags that together make a door nobody can block, break or pick: in the fiction a wall that is not a
## door at all (docs/current/props-and-figures.md, "Doors and climbs read from names and flags"), 15 exits of adra.xml. Drawn seamless, as a piece
## of the wall that turns flush, with no frame (MapRoomView.leaf_family()).
const SEAMLESS_DOOR: Array[String] = ["NO_BLOCK", "NO_BREAK", "NO_PICK"]

## Whether a door's flags (door_entry()'s "flags_both", else its own) make it seamless (SEAMLESS_DOOR).
static func seamless_door(entry: Dictionary) -> bool:
	var flags: Array = entry.get("flags_both", entry.get("door_flags", []))
	for flag: String in SEAMLESS_DOOR:
		if not flag in flags:
			return false
	return true

## Whether a door is DELAYED: a slow, heavy mechanism, a rolling boulder or a grinding slab (101 exits of
## adra.xml), whose leaf swings slower (Door.DELAYED_SWING_SECONDS).
static func delayed_door(entry: Dictionary) -> bool:
	return "DELAYED" in entry.get("flags_both", entry.get("door_flags", []))

## Whether a room's exit is a secret the map hides from that room only: a door flagged HIDDEN on an exit flagged
## NO_MATCH, which MUME's exits line leaves out.
static func concealed_exit(entry: Dictionary) -> bool:
	return visible_exit(entry) and "DOOR" in entry.get("flags", []) and "HIDDEN" in entry.get("door_flags", []) \
		and ExitRule.unlisted(entry.get("flags", []))

## Where a door through a side is a secret from one side only -- concealed from one room (concealed_exit()) and an
## ordinary way from the room across, whose way back is no hidden door -- the face of the wall it is a door on: 1
## the face towards `id`, 2 the face towards the room across; 0 for any other door. Of the 130 hidden doors on a
## NO_MATCH exit in adra.xml, 60 are an ordinary door from the far side. Read from the map as it is, whatever
## Discovery mode has found. A hand's `one_sided_doors` (OverlaySchema; MAPEDIT.132) says the same of a door the map
## flags HIDDEN without NO_MATCH: on the room it is hidden from, the side it is hidden on.
static func one_sided_face(catalogue: MapCatalogue, id: String, side: int, overlay: MapOverlay = null) -> int:
	var mine: Dictionary = catalogue.rooms[id]["exits"].get(SIDES[side], {}) if catalogue.rooms.has(id) else {}
	for neighbor: String in catalogue.layout.beside(id, side):
		if not catalogue.rooms.has(neighbor):
			continue
		var theirs: Dictionary = catalogue.rooms[neighbor]["exits"].get(SIDES[(side + 2) % 4], {})
		var hidden_theirs: bool = "DOOR" in theirs.get("flags", []) and "HIDDEN" in theirs.get("door_flags", [])
		var hidden_mine: bool = "DOOR" in mine.get("flags", []) and "HIDDEN" in mine.get("door_flags", [])
		if concealed_exit(mine) and neighbor in mine.get("outgoing", []) and visible_exit(theirs) \
				and id in theirs.get("outgoing", []) and not hidden_theirs:
			return 2
		if concealed_exit(theirs) and id in theirs.get("outgoing", []) and visible_exit(mine) \
				and neighbor in mine.get("outgoing", []) and not hidden_mine:
			return 1
	match hand_face_secret(catalogue, overlay, id, side):
		1:
			return 2
		-1:
			return 1
	return 0

## What a hand's `one_sided_doors` (OverlaySchema; MAPEDIT.132, MAPEDIT.600) says of the door through room `id`'s side `side`: 1 it is
## hidden from this face (this room's entry names the side), -1 it is an ordinary door from this face (the room across names its side
## back), 0 the hand says nothing. The one reader of the hand's word, for one_sided_face() and EdgeWays.face_secret() (the edge bake's
## `secret_a`/`secret_b`, so the bake lays the door on the face that sees it: FIX.775).
static func hand_face_secret(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int) -> int:
	if overlay == null or not catalogue.rooms.has(id) or side < 0 or side > 3:
		return 0
	if hand_one_sided(overlay.resolve(catalogue, id), side):
		return 1
	for neighbor: String in catalogue.layout.beside(id, side):
		if catalogue.rooms.has(neighbor) and hand_one_sided(overlay.resolve(catalogue, neighbor), (side + 2) % 4):
			return -1
	return 0

## Whether a resolved patch's `one_sided_doors` names a side (one_sided_face()).
static func hand_one_sided(patch: Dictionary, side: int) -> bool:
	var doors: Variant = patch.get("one_sided_doors", {})
	return doors is Dictionary and (doors as Dictionary).has(SIDES[side])

## Whether the way across a side of a room is one MUME wants climbed: the room's own exit that way, or the way back
## of a room across it that leads here, flagged CLIMB (1,069 exits across a side of adra.xml, none of them a door).
## Drawn as a scramble of bare rock or roots on the side (MapRoomView.build_scramble()).
static func climb_side(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var entry: Dictionary = catalogue.exits_of(id).get(SIDES[side], {})
	if visible_exit(entry) and "CLIMB" in entry.get("flags", []):
		return true
	for neighbor: String in catalogue.layout.beside(id, side):
		var other: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
		if visible_exit(other) and id in other.get("outgoing", []) and "CLIMB" in other.get("flags", []):
			return true
	return false

## The name the map gives the door on a way out: the exit's own `doorname`, or, when that is
## empty, the name the room beyond gives the same door on its way back. "" when neither names
## it, which for a secret door is 956 of the 2,646 in adra.xml.
static func door_name(catalogue: MapCatalogue, id: String, direction: String) -> String:
	var entry: Dictionary = catalogue.exits_of(id).get(direction, {})
	var own: String = str(entry.get("door_name", ""))
	if not own.is_empty():
		return own
	var back: String = opposite(direction)
	for target: String in entry.get("outgoing", []):
		if not catalogue.rooms.has(target):
			continue
		var reverse: Dictionary = catalogue.exits_of(target).get(back, {})
		if id in reverse.get("outgoing", []) and not str(reverse.get("door_name", "")).is_empty():
			return str(reverse["door_name"])
	return ""

# What a door is made of, by its name, which says what the way is hidden behind far more often than what it is
# built of (docs/current/props-and-figures.md, "Doors and climbs read from names and flags"):
#
#   "growth"     the hedges, bushes, roots and branches that close a way in the country or a wood;
#   "rock"       a boulder, a slab, a crack or rubble;
#   "wall"       a wall, a panel, a board or bricks: a piece of the wall that turns (MapRoomView.hang_slab_leaf());
#   "furniture"  a bookcase, a barrel, a coffin, an altar, a statue, a pillar or a hearth: the thing itself, on a piece of wall that turns
#                with it, or the lid of a way down (MapRoomView.hang_furniture_leaf(), build_vertical_door());
#   "cloth"      a tapestry, a curtain, a carpet or a web hung over the way (MapRoomView.hang_cloth_leaf());
#   ""           what is built: a door, a gate, a trapdoor or a hatch, and a door of a material (MATERIAL_DOOR).
#
# Of the 1,186 named secret doors of adra.xml, 332 are growth (branches, roots, bushes, a trunk, a tangle...) and
# 354 rock (a boulder, a crack, rock, a slab, rubble...), as the names were counted on 2026-09-26; of the doors
# either way across a side, on 2026-09-30, 28 are called wall, 10 panel, 5 board, 5 plank, 6 curtain, 6 tapestry,
# 5 shelf, 2 sarcophagus and 2 coffin, and a way up or down 6 carpet.
#
# A name of rock and of a wall both ("stonewall", "stoneblock", "cavewall") is rock, so that it stands in a bank of
# boulders out in the hills; in a wall of rock or dressed stone it is a piece of that wall all the same
# (door_wall(), MapRoomView.leaf_family()). One of growth and of a wall ("bushwall", "mossywall") is growth.
# (the list: data/vocab/room_words.json, "map_presentation.GROWTH_DOOR")
# (the list: data/vocab/room_words.json, "map_presentation.ROCK_DOOR")
# (the list: data/vocab/room_words.json, "map_presentation.WALL_DOOR")
# (the list: data/vocab/room_words.json, "map_presentation.FURNITURE_DOOR")
# (the list: data/vocab/room_words.json, "map_presentation.CLOTH_DOOR")
# A door named for what it is made of, a stone door or an iron gate, is built, with a frame and a leaf, whatever the
# word before "door" would say on its own.
# (the list: data/vocab/room_words.json, "map_presentation.MATERIAL_DOOR")
static func door_family(name: String) -> String:
	if not BuildClock.on:
		return _door_family_body(name)
	var clock_at: int = BuildClock.enter()
	var result: String = _door_family_body(name)
	BuildClock.leave(&"MapPresentation.door_family", clock_at)
	return result

static func _door_family_body(name: String) -> String:
	if name.is_empty():
		return ""
	var lowered: String = name.to_lower()
	if WordLists.rx("map_presentation.MATERIAL_DOOR").search(lowered) != null:
		return ""
	if WordLists.rx("map_presentation.GROWTH_DOOR").search(lowered) != null:
		return "growth"
	if WordLists.rx("map_presentation.CLOTH_DOOR").search(lowered) != null:
		return "cloth"
	if WordLists.rx("map_presentation.FURNITURE_DOOR").search(lowered) != null:
		return "furniture"
	if WordLists.rx("map_presentation.ROCK_DOOR").search(lowered) != null:
		return "rock"
	if WordLists.rx("map_presentation.WALL_DOOR").search(lowered) != null:
		return "wall"
	return ""

## Whether a door's name is one of a door made of a material (MATERIAL_DOOR: a stonedoor, an irongate), which door_family()
## leaves "" (built, with a frame and a leaf).
static func material_door(name: String) -> bool:
	return not name.is_empty() and WordLists.rx("map_presentation.MATERIAL_DOOR").search(name.to_lower()) != null

## Whether a door's name is one of a door or a gate of stone (MATERIAL_DOOR's stones: a stonedoor, a marblegate, a
## granitegate): built in dressed stone, never a timber gate (built_look()).
static func stone_door(name: String) -> bool:
	return material_door(name) and WordLists.rx("map_presentation.STONE_DOOR").search(name.to_lower()) != null

# The stones of MATERIAL_DOOR (stone_door()).
# (the list: data/vocab/room_words.json, "map_presentation.STONE_DOOR")

## Whether a door's name is one of a wall (WALL_DOOR): what a door of rock is, in a wall of rock or dressed
## stone, where it is a piece of that wall rather than a boulder in an arch (MapRoomView.leaf_family()).
static func door_wall(name: String) -> bool:
	return not name.is_empty() and WordLists.rx("map_presentation.WALL_DOOR").search(name.to_lower()) != null

## Doors out of doors (docs/current/room-rendering.md, "Doors"): what a door between two rooms under the open sky, neither of them
## inside, is drawn as. MUME closes such ways with what grows or lies there -- twigs, a thicket, a boulder, the mouth
## of a burrow -- far more often than with a gate, and a name that says nothing of what the door is made of, or no
## name at all, stood as a wall of dressed stone with an arch across the whole side: the burrow north of Deep within
## the Wild Forest (7386) was "a standalone stone wall with an arched door standing in open hills".
##
##   "growth"  a barrier of growth: a band of the land's plants across the side, a clump of them for its leaf;
##   "log"     a fallen tree across the way (LOG_WAY_WORDS), in the growth's band: its trunk and crown the leaf;
##   "rock"    a boulder or rocks in a bank of them;
##   "ground"  a hole in the ground, a burrow or a den: drawn as rock on hills and mountains, else as growth (by the room's terrain);
##   "fence"   something built in the country: posts and rails with a timber gate (built_look());
##   ""        something built in a wall or a castle, or where a room wears a wall kit: dressed stone with a frame.
##   "inlay"   by hand only: a hidden door in a smooth rock face with a picture in faint lines (InlayDoor, MAPEDIT.77 c).
##
## Only in the open country: with a town's room (CITY or INDOORS) on either side the door is what its name says
## (door_family()), as before, and keeps its town's wall.
##
## The first of these that answers: the door's name (door_family(), then GROUND_DOOR_WORDS, then the built words);
## a sentence of either room's words that speaks of the way (the side's direction, or a way-word) and names a gate
## or a fence, growth or rock; a wall kit either room wears, which builds; the land of the two rooms: hills and
## mountains are rock, the rest grows.
## It reads both rooms the same way, so the two rooms that build the side back to back agree. It decides the look
## only, never words: the label over a door is the map's name for it (door_label()), never this.
##
## Any other door -- indoors, under rock, from the open into a house -- is what its name says (door_family()).
## A secret door the character has not found is never asked about: with Discovery mode on it is not in exits_of().
##
## Asked by EdgeWays alone (FEAT.141 package 2, T5: once per edge; tests/edge_ways_smoke.gd counts the owner's asks over
## the builders and scans the sources): every builder reads the edge's door (EdgeWays.door_on(), look_on()). `named` is
## the name to read (DoorLook.door_named()); null, this face's own (door_name()).
static func door_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null,
		named: Variant = null) -> String:
	var name: String = str(named) if named is String else door_name(catalogue, id, SIDES[side])
	var made: String = door_family(name)
	var across: String = outdoor_edge(catalogue, overlay, id, side, layout)
	# A hand's word first (`door_looks`, docs/current/room-rendering.md, "Doors"; D2, the user, 2026-10-17), read from either room of the edge, and
	# from this room alone where the way leads out of the frame (8107's back door into Goblin-town's miniature).
	var stated: String = str(stated_side(catalogue, overlay, "door_looks", id, side, across, ""))
	if not stated.is_empty():
		return "" if stated == "stone" else stated
	# A town's palisade gate onto the country (Settlements.palisade_gate()): the palisade's stakes across the side and its gate.
	if Settlements.palisade_gate(catalogue, overlay, id, side, layout) > 0:
		return "fence"
	var built: bool = not across.is_empty() and (built_room(catalogue, overlay, id, layout) or built_room(catalogue, overlay, across, layout))
	# No name, under a roof, under rock or in a town: the way's words, then a hidden door's rock (RoomFacts.words_look(), T1b-2).
	if name.is_empty() and (across.is_empty() or built or RoomFacts.words_look(catalogue, id, side, overlay) == "barred"):   # a portcullis prop bars any nameless door (T2)
		var said_look: String = RoomFacts.words_look(catalogue, id, side, overlay)
		return said_look if not said_look.is_empty() else RoomFacts.hidden_look(catalogue, id, side)
	if across.is_empty() or built:
		return made
	# Where either room wears a wall kit (a culture's garden or court under the sky), what is built is built in the
	# kit, with its own doorway and leaves (WallKitRule), not a timber fence.
	var kitted: bool = not str(overlay.resolve(catalogue, id).get("wall_kit", "")).is_empty() \
		or not str(overlay.resolve(catalogue, across).get("wall_kit", "")).is_empty()
	var lowered: String = name.to_lower()
	if ground_door(lowered):
		return "ground"
	if made in ["growth", "rock"]:
		return made
	# What the rooms say about the way: a gate first (a fence line with its gate where they name one, whatever kit: FIX.475), then growth, then rock.
	var sentences: PackedStringArray = way_sentences(catalogue, id, SIDES[side])
	sentences.append_array(way_sentences(catalogue, across, opposite(SIDES[side])))
	var said: String = " ".join(sentences).to_lower()
	var lands: Array[String] = [catalogue.field(id, "terrain", ""), catalogue.field(across, "terrain", "")]
	var built_in_kit: bool = kitted and WordLists.rx("map_presentation.FENCE_WORDS").search(lowered + " " + said) == null
	for word: String in BUILT_DOOR_WORDS:
		if lowered.contains(word):
			return built_look(lowered, said, lands, built_in_kit)
	if made in ["wall", "furniture", "cloth"]:
		return made
	# A way with no name where a room wears a wall kit is built in the kit whatever grows by it: an elven garden's words are of plants, and its
	# way stood as a hedge (the user, 2026-10-07: "This is wrong and should be stone-built"). Names of growth or rock, and gates said, above.
	if WordLists.rx("map_presentation.BUILT_WAY_WORDS").search(said) != null:
		return built_look(lowered, said, lands, built_in_kit)
	if kitted and lowered.is_empty():
		return ""
	if WordLists.rx("map_presentation.LOG_WAY_WORDS").search(said) != null:
		return "log"
	if WordLists.rx("map_presentation.GROWTH_DOOR").search(said) != null:
		return "growth"
	if WordLists.rx("map_presentation.ROCK_WAY_WORDS").search(said) != null:
		return "rock"
	# A name that says nothing and nothing said of the way, and a room wears a wall kit: a place its culture built, and
	# the way is built in the kit, its own doorway (the elven one standing open as its archway while the door is open:
	# WallKitRule `gate_open`), not a hedge and not the dungeon kit's doorway.
	if kitted:
		return ""
	if lands[0] in ["HILLS", "MOUNTAINS"] and lands[1] in ["HILLS", "MOUNTAINS"]:
		return "rock"
	return "growth"

## What a hand's per-side `field` says of a side (`door_looks`: the outdoor door's look; `door_sizes`: its face's scale,
## OverlaySchema.DOOR_SIZE_RANGE) from either room of the edge, this room's side first, then `across`'s opposite; else `unsaid`.
static func stated_side(catalogue: MapCatalogue, overlay: MapOverlay, field: String, id: String, side: int, across: String,
		unsaid: Variant) -> Variant:
	for pair: Array in ([[id, side], [across, (side + 2) % 4]] if overlay != null else []):
		var said: Variant = {} if str(pair[0]).is_empty() else overlay.resolve(catalogue, pair[0]).get(field, {})
		if said is Dictionary and (said as Dictionary).has(SIDES[pair[1]]):
			return (said as Dictionary)[SIDES[pair[1]]]
	return unsaid

# A door of growth's name that says what closes the gap is cut branches laid across it, not the hedge's own living
# growth (growth_look()): 1552's "branches" into the Dark Grove, 7394's "twigs".
# (the list: data/vocab/room_words.json, "map_presentation.BRANCH_DOOR")
# What the rooms' words say of the growth a door of growth stands in (growth_look()): a growth word and, within a few
# words either way, how tall or how thin it stands ("The dense brush growing in a straight line is twice as tall as a
# grown man", 105399; "The hedge is not quite as dense here", 104185; "the Hedge -- somewhat thinner here", 3413).
# Near the growth word only, so the "tall trees" of a grove beyond are not the hedge.
# (the list: data/vocab/room_words.json, "map_presentation.GROWTH_STAND")
# (the list: data/vocab/room_words.json, "map_presentation.GROWTH_TALL")
# (the list: data/vocab/room_words.json, "map_presentation.GROWTH_THIN")
# (the list: data/vocab/room_words.json, "map_presentation.GROWTH_THORN")

## How a door of growth (door_look() "growth") on a side is drawn, for both rooms alike (RoomDoors.build_doorway(),
## GrowthDoorway): {"style": "branches" (cut branches laid across the gap) or "thicket" (the hedge's own growth closing
## it), "tall": how tall the growth either side stands against its usual (1, 1.3 tall, 0.8 thin), "thorny", "origin"
## and "evidence": what said so, shown to the developer (RoomDossier). By the door's name (leaf_name() of either room:
## the lower-numbered room's where both name it, as the leaf is hung), then the words of both rooms; where neither says
## anything, the land (a thicket of the usual height).
static func growth_look(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, name: String) -> Dictionary:
	var look: Dictionary = {"style": "thicket", "tall": 1.0, "thorny": false, "origin": "land", "evidence": ""}
	var lowered: String = name.to_lower()
	var said: Array[String] = []
	if not lowered.is_empty():
		look["origin"] = "name"
		said.append("the door's name \"%s\"" % name)
	if WordLists.rx("map_presentation.BRANCH_DOOR").search(lowered) != null:
		look["style"] = "branches"
	if WordLists.rx("map_presentation.GROWTH_THORN").search(lowered) != null:
		look["thorny"] = true
	var rooms: Array[String] = [id]
	if catalogue != null and catalogue.layout != null:
		for other: Variant in catalogue.layout.beside(id, side):
			rooms.append(str(other))
	# In one order from either room, so both build the side alike.
	rooms.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	var tall: RegEx = WordLists.rx("map_presentation.GROWTH_TALL_SAID")
	var thin: RegEx = WordLists.rx("map_presentation.GROWTH_THIN_SAID")
	var thorny: RegEx = WordLists.rx("map_presentation.GROWTH_THORN")
	for room: String in rooms:
		if catalogue == null or not catalogue.rooms.has(room):
			continue
		for sentence: String in str(catalogue.field(room, "description", "")).replace("\n", " ").split(".", false):
			var words: String = sentence.to_lower()
			if float(look["tall"]) == 1.0 and tall.search(words) != null:
				look["tall"] = 1.3
				said.append("%s's words \"%s\"" % [room, sentence.strip_edges()])
			elif float(look["tall"]) == 1.0 and thin.search(words) != null:
				look["tall"] = 0.8
				said.append("%s's words \"%s\"" % [room, sentence.strip_edges()])
			if not bool(look["thorny"]) and thorny.search(words) != null and WordLists.rx("map_presentation.GROWTH_STAND").search(words) != null:
				look["thorny"] = true
	if lowered.is_empty() and not said.is_empty():
		look["origin"] = "words"
	look["evidence"] = "; ".join(said)
	return look

## What a door built out of doors is (door_look()): in the country posts and rails with a timber gate in them,
## "fence"; dressed stone, "", only in a town (CITY or INDOORS land either side) or where the name or the words about
## the way speak of a wall or a castle. A gate between two fields stood as a stone wall with an arch across the whole
## side (566 south, "A high fence"; 2712 south into the pig pen). `kitted`: one of the rooms wears a wall kit, whose
## own doorway a built door stands in.
##
## A gate or a door its name makes of stone (stone_door(): a marblegate, a granitedoor) is dressed stone wherever it stands: a
## gate of marble is never a timber gate in a fence (FEAT.144 T9).
static func built_look(name: String, said: String, lands: Array[String], kitted: bool = false) -> String:
	if "CITY" in lands or "INDOORS" in lands or kitted or stone_door(name):
		return ""
	if WordLists.rx("map_presentation.STONE_WAY_WORDS").search(name + " " + said) != null:
		return ""
	return "fence"

# Words that keep a door built out of doors in dressed stone (built_look()).
# (the list: data/vocab/room_words.json, "map_presentation.STONE_WAY_WORDS")

## Names of a door that is a hole in the ground (door_look()): a burrow, a den. Whole names for the short ones.
const GROUND_DOOR_WORDS: Array[String] = ["burrow", "hole", "den", "lair", "warren", "tunnel", "underhill", "hollow", "dirtclump"]

## Whether a door's name is one of a hole in the ground (GROUND_DOOR_WORDS, door_look() "ground").
static func ground_door(name: String) -> bool:
	var lowered: String = name.to_lower()
	for word: String in GROUND_DOOR_WORDS:
		if lowered == word or (word.length() > 3 and lowered.contains(word)):
			return true
	return false
## Names of a door that is built (door_look()): a gate, a door, a fence, planks.
const BUILT_DOOR_WORDS: Array[String] = ["gate", "door", "portcullis", "fence", "palisade", "stockade", "plank", "board", "wicket", "stile", "grate", "bars", "lattice", "shutter"]
# A sentence about the way that names something built across it (door_look()); a wall alone does not: "a wall of
# trees", "the walls of the valley".
# (the list: data/vocab/room_words.json, "map_presentation.BUILT_WAY_WORDS")
# A sentence about the way that names a fallen tree across it (door_look() "log"; review 2026-10-18 E20, 105930 The Entrance to
# Mirkwood: "an old tree has fallen recently and blocks the path with its entangled crown" stood as a low clump of bushes).
# (the list: data/vocab/room_words.json, "map_presentation.LOG_WAY_WORDS")
# A sentence about the way that names rock across it (door_look()).
# (the list: data/vocab/room_words.json, "map_presentation.ROCK_WAY_WORDS")
# Words of a sentence that speaks of a way, besides the side's direction (way_sentences()).
# (the list: data/vocab/room_words.json, "map_presentation.WAY_WORDS")

## The room across a side where both it and `id` stand under the open sky and neither is inside, and the side's
## door leads there: the edge door_look() reads. "" for any other side.
static func outdoor_edge(catalogue: MapCatalogue, overlay: MapOverlay, id: String, side: int, layout: MapLayout = null) -> String:
	var laid: MapLayout = on(catalogue, layout)
	if RoomSky.look_sky_of(catalogue, overlay, id, laid) != RoomSky.OPEN or is_indoor(catalogue, overlay, id, laid):
		return ""
	for neighbor: String in laid.beside(id, side):
		if not catalogue.rooms.has(neighbor):
			continue
		var ours: Dictionary = catalogue.exits_of(id).get(SIDES[side], {})
		var theirs: Dictionary = catalogue.exits_of(neighbor).get(SIDES[(side + 2) % 4], {})
		if not (neighbor in ours.get("outgoing", []) or id in theirs.get("outgoing", [])):
			continue
		if RoomSky.look_sky_of(catalogue, overlay, neighbor, laid) == RoomSky.OPEN and not is_indoor(catalogue, overlay, neighbor, laid):
			return neighbor
	return ""

## The sentences of a room's description that speak of the way `direction` (its name, "southwards", "to the south")
## or of a way at all (WAY_WORDS): what door_look() reads of the room's words, so that a hut or a wall somewhere else
## in a field's words does not build a wall across the way.
static func way_sentences(catalogue: MapCatalogue, id: String, direction: String) -> PackedStringArray:
	var found: PackedStringArray = []
	var text: String = catalogue.field(id, "description").replace("\n", " ")
	var way := WordLists.compiled("\\b" + direction + "(?:wards?|ern)?\\b|" + WordLists.pattern("map_presentation.WAY_WORDS"))
	for sentence: String in text.split(".", false):
		if way.search(sentence.to_lower()) != null:
			found.append(sentence)
	return found

## Which faces of the wall the thing a door of furniture or of cloth is named for stands on: 1 the face towards
## `id`, 2 the face towards the room across, 3 both. By the rooms' words: the room whose description or contents
## speak of the bookcase or the tapestry has it; both, where both do or neither does.
static func door_faces(catalogue: MapCatalogue, id: String, side: int, name: String) -> int:
	var family: String = door_family(name)
	if not family in ["furniture", "cloth"]:
		return 3
	var found: RegExMatch = (WordLists.rx("map_presentation.FURNITURE_DOOR") if family == "furniture" else WordLists.rx("map_presentation.CLOTH_DOOR")).search(name.to_lower())
	var word: String = found.get_string().left(5) if found != null else ""
	if word.length() < 3:
		return 3
	var near: bool = room_text(catalogue, id).to_lower().contains(word)
	var far: bool = false
	# A room not drawn says nothing, not even that a tapestry hangs in it.
	for neighbor: String in catalogue.layout.beside(id, side):
		far = far or (catalogue.drawn(neighbor) and room_text(catalogue, neighbor).to_lower().contains(word))
	if near == far:
		return 3
	return 1 if near else 2

## A copy of a door's exit entry with its name filled in by door_name(). The catalogue's own
## entry is left alone.
static func named_door(catalogue: MapCatalogue, id: String, direction: String, entry: Dictionary) -> Dictionary:
	if entry.is_empty() or not str(entry.get("door_name", "")).is_empty():
		return entry
	var name: String = door_name(catalogue, id, direction)
	if name.is_empty():
		return entry
	var copy: Dictionary = entry.duplicate()
	copy["door_name"] = name
	return copy

## What a door's label in the world says: its name, with a small ◇ before it when the map marks it
## secret, and nothing for a door without a name. A secret door the map names on neither side has no
## words over it ("Why do we write 'secret exit' over some exits at all?", the user, 2026-09-30): its
## grey stone leaf and its silver-blue frame show it. A named one shows its name, which MUME needs to
## open it (the user, 2026-09-30).
static func door_label(entry: Dictionary) -> String:
	var name: String = str(entry.get("door_name", ""))
	if name.is_empty() or not secret_door(entry):
		return name
	return "◇ " + name

# Context depends on the layout's cells, never on which visual tiles are resident.
static func biome_density(catalogue: MapCatalogue, id: String, terrain: String) -> float:
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var cell: Vector3i = layout.cell_of(id)
	var count: int = 0
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if x == 0 and y == 0: continue
			for neighbor: String in layout.rooms_at(frame, cell + Vector3i(x, y, 0)):
				if catalogue.field(neighbor, "terrain") == terrain:
					count += 1
					break
	return count / 8.0

## The sides of a room -- west, north, east, south -- water lies across, as 1: a room of water beside it, and, given
## the `overlay`, for a room of water or a waterfront's deck a side onto the open sea (sea_edge(): the sea's hand list, TODO MAPEDIT.5), where
## the sea runs on with no room. "The whole west edge should already be open sea" (the user, 2026-10-04): with nothing
## across, the room drew its bank along such a side, a straight rim of mud on the cell's line between its water and
## the sea.
static func water_edges(catalogue: MapCatalogue, id: String, overlay: MapOverlay = null) -> Vector4:
	var result := Vector4.ZERO
	# A waterfront's deck too (waterfront_deck(), TODO FIX.73): the floor under it is its water, and that drew its bank
	# along the pier's water sides, straight green strips under the Fishing Pier's edges.
	var wet: bool = overlay != null and (catalogue.field(id, "terrain") in Vocab.terrain("water_still") or not waterfront_deck(catalogue, overlay, id).is_empty())
	for side: int in range(4):
		for neighbor: String in catalogue.layout.beside(id, side):
			if catalogue.field(neighbor, "terrain") in Vocab.terrain("water_and_under"):
				result[side] = 1.0
		if wet and result[side] == 0.0 and catalogue.layout.beside(id, side).is_empty() and (sea_edge(catalogue, overlay, id, side)
				or side_kind(overlay.resolve(catalogue, id), side) == OPEN_WATER):
			result[side] = 1.0
	return result

## What lies across each side of a room, west, north, east and south, as the ground's shader tells
## water apart: 0 land or nothing, 1 shallows, 2 open water (a river, a lake, rapids), 3 the bottom
## of the water. The most open water across a side counts, where two rooms share its cell.
static func water_kinds(catalogue: MapCatalogue, id: String) -> Vector4:
	var result := Vector4.ZERO
	for side: int in range(4):
		for neighbor: String in catalogue.layout.beside(id, side):
			var kind: float = {"SHALLOW": 1.0, "WATER": 2.0, "RAPIDS": 2.0, "UNDERWATER": 3.0}.get(catalogue.field(neighbor, "terrain"), 0.0)
			if kind == 2.0 or (kind > 0.0 and result[side] == 0.0):
				result[side] = kind
	return result

## How a body is in a room's water (EntityView.set_water()): "swim" in a river, a lake or rapids,
## too deep to stand in; "dive" at the bottom of the water; "" anywhere else, the shallows included,
## where it wades as it walks.
static func water_kind(catalogue: MapCatalogue, id: String) -> String:
	if not catalogue.rooms.has(id):
		return ""
	match catalogue.field(id, "terrain", ""):
		"WATER", "RAPIDS":
			return "swim"
		"UNDERWATER":
			return "dive"
	return ""

## Which way the water in a room runs, and how fast, in world space: see WaterFlow.
static func water_flow(catalogue: MapCatalogue, id: String) -> Vector2:
	return WaterFlow.flow(catalogue, id)

# Words in a city room's name that put it in the open: a street, a square, a gate, or a
# name that stands outside something. Only such a room gets house fronts; the map does not
# say which of a city's rooms are streets and which are the insides of its buildings.
# (the list: data/vocab/room_words.json, "map_presentation.STREET_NAME")
# A description that speaks of buildings in the plural is a street with fronts on both sides.
# (the list: data/vocab/room_words.json, "map_presentation.BUILDINGS")
const WATERY: Array[String] = SkyRule.WATER_TERRAIN


static func room_text(catalogue: MapCatalogue, id: String) -> String:
	return RoomWords.joined(catalogue, id)

## Whether a CITY room is under a roof or the ground, by its own words or by being flanked by
## the rock it was cut from. is_indoor() answers from the map's sun flag; this adds the text. The sky
## rule's (SkyRule.roofed_words()), on the main thread.
static func roofed_city(catalogue: MapCatalogue, id: String) -> bool:
	return RoomSky.roofed_words(catalogue, id)

## Whether a city room reads as a street rather than the inside of a building.
static func street_like(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("map_presentation.STREET_NAME").search(RoomWords.name_of(catalogue, id)) != null or many_buildings(catalogue, id)

static func many_buildings(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("map_presentation.BUILDINGS").search(RoomWords.description_of(catalogue, id)) != null

# Whether a room, or any room beside it, is water: what a bridge in it crosses.
# Words that put molten rock under a room: a bridge over it is lit from below.
# (the list: data/vocab/room_words.json, "map_presentation.LAVA")

static func over_lava(catalogue: MapCatalogue, id: String) -> bool:
	return WordLists.rx("map_presentation.LAVA").search(room_text(catalogue, id)) != null

static func over_water(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue.field(id, "terrain", "") in WATERY:
		return true
	for side: int in range(4):
		for neighbor: String in catalogue.layout.beside(id, side):
			if catalogue.field(neighbor, "terrain", "") in WATERY:
				return true
	return false

# -- Services: what a room offers a visitor, from the mapper's flags ---------------------------

## The shop flags by trade, in the words the room panel uses. A plain SHOP is only a "shop" where
## no trade is flagged beside it.
const SHOP_TRADES: Dictionary = {"WEAPON_SHOP": "weapon shop", "ARMOUR_SHOP": "armour shop",
	"FOOD_SHOP": "food shop", "PET_SHOP": "pet shop"}
const SHOP_FLAGS: Array[String] = ["SHOP", "WEAPON_SHOP", "ARMOUR_SHOP", "FOOD_SHOP", "PET_SHOP"]
## The guild flags by kind. GUILD alone says only that someone teaches here.
const GUILD_KINDS: Dictionary = {"MAGE_GUILD": "mage", "CLERIC_GUILD": "cleric", "WARRIOR_GUILD": "warrior",
	"RANGER_GUILD": "ranger", "SCOUT_GUILD": "scout"}
## What a room flagged only GUILD teaches, read from its name and its saved contents -- a board
## entitled "Thieves' Guild", the Illusionist's Laboratory, a ranger teaching woodcraft -- in this
## order. A room none of them fits is just a guild.
# (the lists: data/vocab/room_words.json, "map_presentation.GUILD_SCOUT" ... "GUILD_WARRIOR", tried in this order)
static func guild_hints() -> Array:
	return [["scout", WordLists.rx("map_presentation.GUILD_SCOUT")], ["mage", WordLists.rx("map_presentation.GUILD_MAGE")],
		["ranger", WordLists.rx("map_presentation.GUILD_RANGER")], ["cleric", WordLists.rx("map_presentation.GUILD_CLERIC")],
		["warrior", WordLists.rx("map_presentation.GUILD_WARRIOR")]]

## What the room offers, in the room panel's words: its shops by trade, its guild by kind, an inn
## (RENT), a stable (the STABLE load flag) and the post (MAIL). Nothing where the map says nothing.
static func services(catalogue: MapCatalogue, id: String) -> PackedStringArray:
	var words: PackedStringArray = []
	if not catalogue.rooms.has(id):
		return words
	var mobflags: Array = catalogue.rooms[id]["fields"].get("mobflag", [])
	var loadflags: Array = catalogue.rooms[id]["fields"].get("loadflag", [])
	for flag: String in SHOP_TRADES:
		if flag in mobflags:
			words.append(SHOP_TRADES[flag])
	if "SHOP" in mobflags and words.is_empty():
		words.append("shop")
	var guild: String = guild_kind(catalogue, id)
	if not guild.is_empty():
		words.append("guild" if guild == "guild" else guild + " guild")
	if "RENT" in mobflags:
		words.append("inn")
	if "STABLE" in loadflags:
		words.append("stable")
	if "MAIL" in loadflags:
		words.append("post")
	return words

## The kind of guild a room is: "mage", "cleric", "warrior", "ranger" or "scout", "guild" for a
## room flagged GUILD whose kind nothing tells, or "" for a room that is no guild.
static func guild_kind(catalogue: MapCatalogue, id: String) -> String:
	var mobflags: Array = catalogue.rooms[id]["fields"].get("mobflag", [])
	for flag: String in GUILD_KINDS:
		if flag in mobflags:
			return GUILD_KINDS[flag]
	if not "GUILD" in mobflags:
		return ""
	var texts: PackedStringArray = [RoomWords.name_of(catalogue, id)]
	for line: String in catalogue.field(id, "contents").split("\n"):
		texts.append(RoomWords.normalize(line))
	for hint: Array in guild_hints():
		for text: String in texts:
			if (hint[1] as RegEx).search(text) != null:
				return str(hint[0])
	return "guild"

## The keepers a room's flags say it has, as RoomLayout.ROLES: a shopkeeper for any shop flag, a
## guildmaster for any guild flag, an innkeeper for RENT.
static func keeper_roles(catalogue: MapCatalogue, id: String) -> Array[String]:
	var roles: Array[String] = []
	if not catalogue.rooms.has(id):
		return roles
	var mobflags: Array = catalogue.rooms[id]["fields"].get("mobflag", [])
	for flag: String in SHOP_FLAGS:
		if flag in mobflags:
			roles.append("shopkeeper")
			break
	if not guild_kind(catalogue, id).is_empty():
		roles.append("guildmaster")
	if "RENT" in mobflags:
		roles.append("innkeeper")
	return roles
