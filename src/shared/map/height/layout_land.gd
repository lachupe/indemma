class_name LayoutLand
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const SettledLandScript = preload("res://src/shared/map/settled_land.gd")

# The land under the rooms, the bridges and the raised rooms of the spaces, moved out of MapLayout
# (docs/current/architecture.md, "Split files"): the raised rooms applied, the land's sampler taken, the decks found,
# the rivers placed under their bridges and the ways between them, and where a ray or a point meets a raised floor.
# MapLayout holds the state, a LandState (land.sampler, land.decks, land.under, land.elevation ...), the small questions that read it (floor_of(),
# elevation_of(), is_deck() ...) and set_decks(), which LayoutPipeline owns; the heights themselves are GroundHeight's
# (the grid, SPEC section 2). What works something out is here, as static functions given the layout. Nothing here is kept
# between calls, so any thread that may ask its layout may ask these; the RegExes bank_side() compiles are the
# layout's own (LandState). Callers ask LayoutLand itself; MapLayout keeps only land_sampler() for the editor and WorldTerrain.

## Puts each river room that runs under a bridge in its bridge's cell. Where a bridge crosses a river
## the bridge takes the cell, so MMapper's mappers drew the water under it somewhere else -- a storey
## down and a few cells west, or a room or nine away: a stray piece of river in the country with a
## gap in the river at the bridge. Such a room is water joined to water on either side of a dry room
## two cells apart in a line, which join nothing else between them: it stands in that dry room's cell
## instead, at the river's level under the deck (the bake's, heights.json), on the bridge's storey. Its own
## MMapper cell is left to the minimap. A room of the bank under the bridge, not water itself but
## between the two waters on the river's course, goes there too where its own way up leads onto the
## bridge: Beneath the Wooden Bridge, a storey down and two cells west of the Old Sturdy Bridge, which
## the user wants "below the bridge, room 184. It must be below".
##
## Where found.json keeps the rule's answer (R.4 landing 5, MapLayout.found_moves["under"]), the rivers and their
## bridges are taken from it instead of searched for, each still standing in its bridge's cell as the layout has it
## now; a stored river that no longer stands where the rule found it has the whole rule worked out again.
static func place_under_bridges(layout: MapLayout) -> void:
	for id: String in layout.land.under:
		layout.places.local.erase(id)
	layout.land.under.clear()
	var moved: Dictionary[String, Array] = {}
	var stored: Variant = layout.found_moves.get("under")
	if stored is Dictionary and stored_under_holds(layout, stored) and not hand_bridge_missed(layout, stored):
		moved.assign(stored)
	else:
		if stored is Dictionary:
			layout.found_moves["refused"] = "under"
		moved = rivers_under(layout)
	if moved.is_empty():
		return
	# The world's cells are the catalogue's until a space takes a room: copied before they change, and
	# a cell's list replaced rather than changed, since the copy shares the lists.
	var cells: Dictionary = layout.own_world_cells()
	for id: String in moved:
		var bridge: String = moved[id][0]
		var to: Vector3i = layout.cell_of(bridge)
		RectIndex.leave(cells, id, layout.cells_under(id))
		layout.places.local[id] = to
		layout.rects.centres.erase(id)
		RectIndex.enter(cells, id, layout.cells_under(id))
		layout.land.under[id] = moved[id]
	layout.version += 1

## Whether a hand stood a dry room of the world in the cell of a room of water that found.json's rivers do not hold
## (`stored`): a bridge placed over its river since found.json was made (TODO FIX.63, the Narrow Stone Bridge over
## Beneath a Stone Bridge), which the search's last case puts the river under. The stored answer is then behind the
## hand's positions and the rule is worked out again, instead of the two rooms standing in one cell on one level until
## the next found run.
static func hand_bridge_missed(layout: MapLayout, stored: Dictionary) -> bool:
	for id: String in layout.places.moved:
		# A river a hand stood under a bridge (hand_river_under()), which the stored answer does not hold.
		if not stored.has(id) and not hand_river_under(layout, id, {}).is_empty():
			return true
		# A bridge a hand stood over a dry room (`over`), whose room under it the stored answer does not hold.
		if over_by_hand(layout, id) and layout.frame_of(id) == MapLayout.WORLD:
			for room: String in layout.rooms_at(MapLayout.WORLD, layout.cell_of(id)):
				if room != id and not stored.has(room) and not layout.places.moved.has(room) and not layout.water(room):
					return true
		if str((layout.places.moved[id] as Dictionary).get("by", "")) != "hand" or not layout.rooms.has(id) \
				or layout.frame_of(id) != MapLayout.WORLD or layout.water(id) or layout.deathtrap(id):
			continue
		for room: String in layout.rooms_at(MapLayout.WORLD, layout.cell_of(id)):
			if room != id and layout.water(room) and not stored.has(room) and not layout.places.moved.has(room) \
					and not across(layout, room, waters_of(layout, room)).is_empty():
				return true
	return false

## Whether a hand moved `id` with a position that says `over`: a bridge stood over the dry room of its cell.
static func over_by_hand(layout: MapLayout, id: String) -> bool:
	if str(layout.places.moved.get(id, {}).get("by", "")) != "hand" or layout.water(id) or layout.deathtrap(id):
		return false
	var entry: Variant = layout.places.hand.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("over", false))

## Whether a hand stood `id` afloat on the river of its cell (its position says `afloat`, TODO FIX.113: the Ferry in the
## Anduin, 111275, on Anduin River, 98125): a vessel, not a bridge. The river under it is found as under a hand's bridge
## (rivers_under()), but the bake's settle_surface() neither dips the river into a trough nor raises the deck to clear it nor
## the banks to the deck: the river keeps its level and the deck lies on its water (AFLOAT_DECK over it in the bake).
static func afloat_by_hand(layout: MapLayout, id: String) -> bool:
	if str(layout.places.moved.get(id, {}).get("by", "")) != "hand" or layout.water(id):
		return false
	var entry: Variant = layout.places.hand.get(id)
	return entry is Dictionary and bool((entry as Dictionary).get("afloat", false))

## The rule's search (place_under_bridges()): each river room it puts under a bridge, in the map's order, with [its
## bridge, the water on one side, the water on the other]. Reads the layout, changes nothing.
static func rivers_under(layout: MapLayout) -> Dictionary[String, Array]:
	var moved: Dictionary[String, Array] = {}
	var taken: Dictionary[String, bool] = {}
	for id: String in layout.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.places.moved.has(id) or layout.kept(id):
			continue
		var river: bool = layout.water(id)
		var waters: Array[String] = waters_of(layout, id)
		var found: Array = []
		for a: String in waters:
			for b: String in waters:
				if a >= b or not found.is_empty():
					continue
				var from: Vector3i = layout.cell_of(a)
				var to: Vector3i = layout.cell_of(b)
				var step: Vector3i = to - from
				if step.z != 0 or not ((absi(step.x) == 2 and step.y == 0) or (absi(step.y) == 2 and step.x == 0)):
					continue
				var middle: Vector3i = from + step / 2
				if layout.cell_of(id) == middle or RectIndex.joined(layout, a, b):
					continue
				for room: String in layout.rooms_at(MapLayout.WORLD, middle):
					if not layout.water(room) and not layout.deathtrap(room) and not taken.has(room) \
							and (river or room in ExitRule.of_room(layout.rooms, id, "up")):
						found = [room, a, b]
						break
		# Or a bridge a hand stood over the river's own cell, between the waters either side of it: the
		# river stays where it is, under the deck. The Bridge over the Water was drawn with Hobbiton, far
		# from the Water, and is stood over Under the Bridge -- "room 2466 is obviously below this bridge".
		# Or a dry room a hand stood a bridge over, its position saying `over` (MAPEDIT.26, the user, 2026-10-11:
		# "Room 17898 must be above room 13812. Its a bridge above a "tunnel", just move it, place the bridge, even
		# without the water"): the room stays in its cell under the deck, between its two neighbours across it.
		if found.is_empty() and not river:
			var cell: Vector3i = layout.cell_of(id)
			for room: String in layout.rooms_at(MapLayout.WORLD, cell):
				if room == id or taken.has(room) or not over_by_hand(layout, room) or layout.cell_of(room) != cell:
					continue
				var sides: Array[String] = []
				for direction: String in MapLayout.HORIZONTAL:
					for other: String in ExitRule.of_room(layout.rooms, id, direction):
						if other != room and other != id and layout.frame_of(other) == MapLayout.WORLD \
								and layout.cell_of(other).distance_squared_to(cell) == 1 and not sides.has(other):
							sides.append(other)
				for a: String in sides:
					for b: String in sides:
						if found.is_empty() and a < b and layout.cell_of(a) + layout.cell_of(b) == cell * 2:
							found = [room, a, b]
		var pair: Array = across(layout, id, waters) if found.is_empty() and river else []
		if not pair.is_empty():
			for room: String in layout.rooms_at(MapLayout.WORLD, layout.cell_of(id)):
				if room != id and not layout.water(room) and not layout.deathtrap(room) and not taken.has(room) \
						and str(layout.places.moved.get(room, {}).get("by", "")) == "hand":
					found = [room, pair[0], pair[1]]
					break
		if not found.is_empty():
			moved[id] = found
			taken[str(found[0])] = true
	# A river a hand stood in a bridge's cell (hand_river_under()).
	for id: String in layout.places.moved:
		if moved.has(id):
			continue
		var under: Array = hand_river_under(layout, id, taken)
		if not under.is_empty():
			moved[id] = under
			taken[str(under[0])] = true
	return moved

## The rooms of water of the world the ways of `id` lead to, in its ways' order.
static func waters_of(layout: MapLayout, id: String) -> Array[String]:
	var waters: Array[String] = []
	for direction: String in MapLayout.HORIZONTAL + MapLayout.VERTICAL:
		for other: String in ExitRule.of_room(layout.rooms, id, direction):
			if other != id and not waters.has(other) and layout.frame_of(other) == MapLayout.WORLD and layout.water(other):
				waters.append(other)
	return waters

## The first two of `waters` in the cells either side of `id`'s: the course a hand's deck over `id` stands across
## (rivers_under(), hand_bridge_missed()); [] where none, as Shallow Shoreline 110704 under Narrow Pier (MAPEDIT.568).
static func across(layout: MapLayout, id: String, waters: Array[String]) -> Array:
	var here: Vector3i = layout.cell_of(id)
	for a: String in waters:
		for b: String in waters:
			if a < b and layout.cell_of(a) + layout.cell_of(b) == here * 2 and layout.cell_of(a).distance_squared_to(here) == 1:
				return [a, b]
	return []

## A room with water (water()) a hand stood in the cell of a bridge (MAPEDIT.89, the user, 2026-10-24: Beneath a Small
## Bridge 17694 "just move that specific room in that specific place", under On a Small Bridge 5919802; "Any room placed
## under the bridge, with water in some form - is a room under the bridge"): it is the river under that bridge,
## [bridge, water, water] as the search gives, the waters its ways lead to one cell away in the world (the same room twice
## where it has one: 17694's other way leads into the Flooded Tunnel). Whatever the sizes of the two: the bridge is the
## condition, not the cell (a room of water squeezed beside a dry room that is no bridge, the River Glanduin 13448, A
## Mountain Lake 8489, is no river under a bridge). [] for any other room.
static func hand_river_under(layout: MapLayout, id: String, taken: Dictionary) -> Array:
	if str((layout.places.moved.get(id, {}) as Dictionary).get("by", "")) != "hand" or not layout.rooms.has(id) \
			or layout.frame_of(id) != MapLayout.WORLD or not layout.water(id) or layout.deathtrap(id):
		return []
	var cell: Vector3i = layout.cell_of(id)
	var bridge: String = ""
	for room: String in layout.rooms_at(MapLayout.WORLD, cell):
		if room != id and layout.is_bridge(room) and not layout.water(room) and not layout.deathtrap(room) \
				and not taken.has(room):
			bridge = room
			break
	if bridge.is_empty():
		return []
	var waters: Array[String] = []
	for direction: String in MapLayout.HORIZONTAL:
		for other: String in ExitRule.of_room(layout.rooms, id, direction):
			if other != id and not waters.has(other) and layout.frame_of(other) == MapLayout.WORLD and layout.water(other) \
					and layout.cell_of(other).distance_squared_to(cell) == 1:
				waters.append(other)
	if waters.is_empty():
		return []
	return [bridge, waters[0], waters[1] if waters.size() > 1 else waters[0]]

## Whether the rivers found.json puts under their bridges (`stored`, river -> [bridge, water, water], bound to map ids)
## may stand there in this layout as the search would put them: every river (or room of its bank) a room of the world
## that no hand or rule moved or kept, its bridge (no water, no deathtrap) and its two waters rooms of the world, each
## bridge taken once. Under LayoutPipeline's condition (the map, the spaces and the hand's positions as found.json was made with) it
## always holds; it is the guard against stored rivers that do not belong to the layout, which then has the rule worked
## out again.
static func stored_under_holds(layout: MapLayout, stored: Dictionary) -> bool:
	var taken: Dictionary[String, bool] = {}
	for id: Variant in stored:
		var entry: Array = stored[id]
		var river: String = str(id)
		if entry.size() < 3 or not layout.rooms.has(river):
			return false
		var bridge: String = str(entry[0])
		# A river a hand stood under its bridge (hand_river_under()) is stored as the search gives it: it holds while the
		# hand's case still gives the same bridge and waters.
		var by_hand: bool = layout.places.moved.has(river) and str(hand_river_under(layout, river, {})) == str(entry.slice(0, 3))
		if taken.has(bridge) or layout.frame_of(river) != MapLayout.WORLD or (layout.places.moved.has(river) and not by_hand) or layout.kept(river):
			return false
		taken[bridge] = true
		for other: Variant in entry.slice(0, 3):
			if not layout.rooms.has(str(other)) or layout.frame_of(str(other)) != MapLayout.WORLD:
				return false
		if layout.water(bridge) or layout.deathtrap(bridge):
			return false
	return true

## The room of `there` -- the rooms of one cell of the world (rooms_at()), or those holding a point of it --
## whose floor the ground of `asker` meets across the side between them. Where a river runs under a bridge
## there (place_under_bridges()) the cell has two floors, the deck and the water under it: the water on the
## river's course either side of it (the second and third of `land.under`) runs on into the river, and the rooms
## the deck leads onto, its banks, come up to the deck. `asker` "" asks for the cell's own ground -- what its
## corners stand at, what ground it is (GroundEdges.cell_grounds()) -- which is the river's: a bridge over it
## lays no ground of its own, and at the corners the banks come down to the water. Taking the deck, the first
## of the cell, for the neighbour of everything round it, the ford south of the Nen-i-Sul bridge climbed two
## units to meet the deck, and the river north of it drew a bank across its water under the deck ("water
## flowing up is still present"). Elsewhere the first room; "" where there is none.
static func facing_in(layout: MapLayout, asker: String, there: Array) -> String:
	for room: Variant in there:
		var id: String = str(room)
		if not layout.land.under.has(id) or not str(layout.land.under[id][0]) in there:
			continue
		var entry: Array = layout.land.under[id]
		if asker.is_empty() or asker == str(entry[1]) or asker == str(entry[2]):
			return id
		return str(entry[0])
	# A bridge an UNDER path runs under (waters_under()): the same two floors, the river's water on to the water either
	# side of the deck, the deck to its banks.
	if layout.paths_drawn and not layout.land.under_paths.is_empty():
		for room: Variant in there:
			var waters: Array = layout.land.under_paths.get(str(room), [])
			if waters.is_empty():
				continue
			if asker.is_empty() or asker == str(waters[1]):
				return str(waters[0])
			if asker == str(waters[0]):
				return str(waters[1])
			return str(room)
	return str(there[0]) if not there.is_empty() else ""

## Registers the rivers the layout's paths run on (MapLayout.paths' setter, package P6, docs/current/ground-and-ways.md, "Trodden paths"):
## an UNDER record's bridge with no river room under it (river_under()) -> [from, to], the water either side; a W-river
## record's free cells -> its first room. Eager, as facing_in() reads them on worker threads.
static func register_paths(layout: MapLayout) -> void:
	layout.land.under_paths.clear()
	layout.land.river_cells.clear()
	for record: PathRecord in layout.paths.values():
		if not record.river:
			continue
		if record.kind == PathRecord.UNDER:
			if not record.pivot.is_empty() and river_under(layout, record.pivot).is_empty():
				layout.land.under_paths[record.pivot] = [record.from, record.to]
		elif record.kind == PathRecord.W and layout.rooms.has(record.from):
			var storey: int = layout.cell_of(record.from).z
			for cell: Vector2i in record.cells:
				layout.land.river_cells[Vector3i(cell.x, cell.y, storey)] = record.from

## The water either side of a bridge an UNDER path runs under, [a, b], while the layout draws its paths; [] otherwise.
static func waters_under(layout: MapLayout, bridge: String) -> Array:
	return layout.land.under_paths.get(bridge, []) if layout.paths_drawn else []

## The water room whose river a W-river path's free cell is the channel of, while the layout draws its paths; "" otherwise.
static func river_cell(layout: MapLayout, cell: Vector3i) -> String:
	return layout.land.river_cells.get(cell, "") if layout.paths_drawn else ""

## The land's sampler this layout stands its rooms on (set_land()), for a layout laid out again.
static func land_sampler(layout: MapLayout) -> Callable:
	return layout.land.sampler

## The SettledLand over the surface the layout's sampler reads (settled_sampler()); null for a test's made-up land or none.
static func settled_land(layout: MapLayout) -> SettledLandScript:
	return layout.get_meta(&"settled_land", null) as SettledLandScript

## Takes the land's sampler without reading the land under every room: apply_spaces() reads it once
## the spaces have settled which rooms stand in the world.
static func use_land(layout: MapLayout, sampler: Callable) -> void:
	layout.land.sampler = settled_sampler(layout, sampler)
	sync_ground(layout)

## Points the layout's GroundHeight at the land its sampler reads: a WorldSurface (through a SettledLand), else the
## sampler itself (a test's made-up land), else none.
static func sync_ground(layout: MapLayout) -> void:
	var land: Object = layout.land.sampler.get_object() if layout.land.sampler.is_valid() else null
	if land != null and land.get_script() == WorldSurfaceScript:
		layout.ground.attach(land)
	else:
		layout.ground.attach_sampler(layout.land.sampler)

## The bridge a river room runs under, where place_under_bridges() put it there; "" otherwise.
static func under_bridge(layout: MapLayout, id: String) -> String:
	return str(layout.land.under[id][0]) if layout.land.under.has(id) else ""

## The deck over a room: the bridge it runs under (under_bridge()), else a deck standing in the room's own cell well over its
## floor -- a ledge under the bridge's deck (MAPEDIT.49: 8207 under 8088). Only for what is drawn of the deck while the body is
## under it (WallFade.update_bridge(): "bridge is still rendered when I am on the ledge", the user, 2026-10-17); the layout's
## other rules ask under_bridge().
static func deck_over(layout: MapLayout, id: String) -> String:
	var river: String = under_bridge(layout, id)
	if not river.is_empty():
		return river
	if not layout.rooms.has(id):
		return ""
	var frame: StringName = layout.frame_of(id)
	for other: String in layout.rooms_at(frame, layout.cell_of(id)):
		if other != id and (layout.land.decks.has(other) or layout.room_name(other).containsn("bridge")) \
				and layout.ground.room_floor(other) > layout.ground.room_floor(id) + UNDER_DECK_LEAST \
				and RectIndex.rects_overlap(layout.rect_of(id), layout.rect_of(other)):
			return other
	return ""

## How far under a deck's floor a room standing in its cell is under it: a person's height and a little over.
const UNDER_DECK_LEAST: float = 1.2

## The river room placed under a bridge (place_under_bridges()), or "" where none is: the bridge then
## lays no water of its own under its deck, the river being there.
static func river_under(layout: MapLayout, bridge: String) -> String:
	for id: String in layout.land.under:
		if str(layout.land.under[id][0]) == bridge:
			return id
	return ""

## The side of a river's cell under its bridge that faces a bank: across the way the river runs, a side the bridge
## leads off by, the bank the words name in the sentence about the way between the river and the bridge ("On the east
## bank of the river, the poplars grow about a steep set of stairs cut into the stone, leading up to a side of the
## bridge", Under the Nen-i-Sul Bridge: without the words the flight stood on the west bank, the first side the bridge
## leads off by), else the first such side. West, north, east, south as HORIZONTAL. Only a sentence that names a way
## (WAY_WORDS) counts: over the whole description, "On the eastern side of the river, the decaying remains of a small
## cluster of buildings can be seen" (The Last Bridge, 5549) named the bank of scenery (a review, 2026-09-30).
static func bank_side(layout: MapLayout, id: String) -> int:
	var entry: Array = layout.land.under[id]
	var run: Vector3i = layout.cell_of(str(entry[2])) - layout.cell_of(str(entry[1]))
	var candidates: Array[int] = [1, 3]
	if run.x == 0:
		candidates = [0, 2]
	var sides: Array[int] = []
	for side: int in candidates:
		if not ExitRule.of_room(layout.rooms, str(entry[0]), MapLayout.HORIZONTAL[side]).is_empty():
			sides.append(side)
	if sides.is_empty():
		return candidates[0]
	# Compiled here, on whichever thread asks (apply_elevation() runs on the loader's): a RegEx is read-only once
	# made, and a race makes two of them, not a broken one.
	if layout.land.bank_words == null:
		layout.land.bank_words = layout.settings.regex("bank_words")
	if layout.land.way_words == null:
		layout.land.way_words = layout.settings.regex("way_words")
	for room: String in [id, str(entry[0])]:
		var said: Array = ((layout.rooms[room] as Dictionary).get("fields", {}) as Dictionary).get("description", []) if layout.rooms.has(room) else []
		var words: String = str(said[0]) if not said.is_empty() else ""
		for sentence: String in RoomWays.sentences(words):
			var lowered: String = RoomWords.normalize(sentence)
			if layout.land.way_words.search(lowered) == null:
				continue
			for found: RegExMatch in layout.land.bank_words.search_all(lowered):
				var named: int = MapLayout.HORIZONTAL.find(found.get_string(1).to_lower())
				if named in sides:
					return named
	return sides[0]

## The ways between each river under a bridge and the bridge, as border_way() gives them: the way up out
## of the river stands against its bank side, as a way up to a raised room beside it does, and reaches
## just the deck; the way down from the bridge is its top, at the end of the deck beside the road, and
## goes through no floor. Otherwise the way up reached a whole storey, up through the deck, and the way
## down dug a lined well into the river. `up` says whether the river has its way up to the bridge: a way
## may stand beside the deck only then (RoomLayout.placed_ways()), since a way down alone -- a jump, a
## drop the words say there is no climbing back up (On the Mighty Tree Bridge to the Washed-Out River
## Crossing, 116166 to 12034) -- would draw a landing beside the deck over nothing it leads down to.
static func bridge_ways(layout: MapLayout) -> Dictionary[String, Dictionary]:
	var result: Dictionary[String, Dictionary] = {}
	for id: String in layout.land.under:
		var bridge: String = str(layout.land.under[id][0])
		if not layout.rooms.has(bridge):
			continue
		var side: int = bank_side(layout, id)
		var rise: float = snappedf(layout.ground.room_floor(bridge) - layout.ground.room_floor(id), 0.01)
		var up: bool = bridge in ExitRule.of_room(layout.rooms, id, "up")
		if up:
			result[id + ":up"] = {"side": side, "to": bridge, "rise": rise, "joined": true, "up": true}
		if id in ExitRule.of_room(layout.rooms, bridge, "down"):
			result[bridge + ":down"] = {"side": side, "to": id, "rise": -rise, "joined": true, "up": up}
	return result

## Takes what SpaceElevation.solve() worked out for the frames of the spaces (the world's own heights are the grid's, SPEC
## section 2): every room's height, why it has it, the ways up and down that stand on a side of their room, and the groups. Whatever was applied before is replaced;
## an empty result puts every room back on its level.
##
## The spaces were placed before the heights were known (apply_spaces() comes first, since the solve
## reads the spaces' frames), so each is stood again here on the floor it now has (stand_spaces()): a
## space inside a raised room, or over or under one, on that room's raised floor, and one standing
## inside its anchor room on that room's ground at its spot, `ground` in `solved` saying how high that
## is (MapElevation's Ground). Where the solve gives no `ground` the spot is taken as level.
static func apply_elevation(layout: MapLayout, solved: Dictionary) -> void:
	layout.land.elevation.assign(solved.get("heights", {}))
	layout.land.elevation_records.assign(solved.get("records", {}))
	layout.land.border_ways.assign(solved.get("ways", {}))
	layout.land.border_ways.merge(bridge_ways(layout))
	layout.land.ledge_rooms.clear()
	for key: String in layout.land.border_ways:
		if bool(layout.land.border_ways[key].get("ledge", false)) or bool(layout.land.border_ways[key].get("eased", false)):
			layout.land.ledge_rooms[key.get_slice(":", 0)] = true
	layout.elevation_groups.assign(solved.get("groups", []))
	layout.elevation_counts = (solved.get("counts", {}) as Dictionary).duplicate(true)
	layout.elevation_version += 1
	if layout.frames.spaces.is_empty():
		return
	var started: int = Time.get_ticks_usec()
	var ground: Variant = solved.get("ground")
	LayoutPlacement.stand_spaces(layout, ground if ground is Callable else Callable())
	# The miniatures' rooms again, on the floors their miniatures stand on now, a perch over its foot.
	layout.realise()
	# Where the spaces stand has changed: whatever is kept from a layout (the distant map's batches, the
	# land) is out of date.
	layout.version += 1
	layout.apply_ms["stand"] = snappedf((Time.get_ticks_usec() - started) / 1000.0, 0.1)

## Puts every room back on its level and forgets the ways up and down that stood on a side of their
## room, as before any apply_elevation(): what apply_spaces() starts from, so that the spaces it places
## never stand on the floors of a layout that is gone.
static func clear_elevation(layout: MapLayout) -> void:
	layout.land.elevation.clear()
	layout.land.elevation_records.clear()
	layout.land.border_ways.clear()
	layout.land.ledge_rooms.clear()
	layout.elevation_groups.clear()
	layout.elevation_counts = {}
	layout.elevation_version += 1

## The land's height at a cell of the world (WorldSurface.height_at()), set on the loader thread
## before the spaces are laid out: every room of the world's frame stands on it, and so does every
## space standing in the world (docs/current/ground-and-ways.md, "The land on screen"). Without it every room stands on its level, as
## before the world surface.
static func set_land(layout: MapLayout, sampler: Callable) -> void:
	layout.land.sampler = settled_sampler(layout, sampler)
	sync_ground(layout)
	layout.surface_version += 1

## A world surface's sampler (WorldSurface.height_at, or another layout's SettledLand.height_at) as this layout's own:
## the height_at of a SettledLand of the surface for `layout`, which draws the land with this layout's settled floors
## (R.3 P1b). Any other sampler -- a test's made-up land -- as it is.
static func settled_sampler(layout: MapLayout, sampler: Callable) -> Callable:
	var source: Object = sampler.get_object() if sampler.is_valid() else null
	layout.remove_meta(&"settled_land")
	if source == null or sampler.get_method() != &"height_at":
		return sampler
	if source.get_script() != WorldSurfaceScript:
		return sampler
	# A Callable holds no reference to its object: the layout keeps the SettledLand, which holds the surface.
	layout.set_meta(&"settled_land", SettledLandScript.new(source, layout))
	return sampler

## The terrains dug under the land: a cave, a tunnel and the bottom of the water leave the land over them as it is.
const UNDER_LAND: Array[String] = ["TUNNEL", "CAVERN", "UNDERWATER"]
## The texels of a height image over the box whose middles a rectangle of the world (in cells, round their middles)
## holds, as WorldTerrain.texels_of() finds them.
static func texels_in(rect: Rect2, per: int, west: int, north: int, w: int, h: int) -> Rect2i:
	var first_i: int = maxi(0, ceili((rect.position.x - west + 0.5) * per - 0.5))
	var end_i: int = mini(w, ceili((rect.end.x - west + 0.5) * per - 0.5))
	var first_j: int = maxi(0, floori((north + 0.5 - rect.end.y) * per - 0.5) + 1)
	var end_j: int = mini(h, floori((north + 0.5 - rect.position.y) * per - 0.5) + 1)
	return Rect2i(first_i, first_j, maxi(end_i - first_i, 0), maxi(end_j - first_j, 0))

# --- The land under a miniature standing on it ----------------------------------------------------------------------
#
# A miniature standing on the world's land (miniature_on_land()) has no ground of its own: the land runs on over the
# part of its footprint its rooms, a third of a cell each way, leave open. The heights there are the grid's (the bake
# levels the footprint, tools/world_bake.py); the classes over it are its own ground's (SettledLand.drawn_classes()),
# eased into the land's own over MINIATURE_CLASS_RING along a line that wanders (nothing natural on a straight line).

## How far under a bridge's deck its own water lies at the least, and where no water beside it says (MapTerrain's
## BRIDGE_SHEET and its drop of 4.5), in room units.
const BRIDGE_SHEET: float = 0.6
const BRIDGE_DROP: float = 4.5
## How far round a footprint, in cells, the classes ease from its ground's to the land's own.
const MINIATURE_CLASS_RING: float = 0.5
## How far the ring's lines wander in and out, in cells.
const MINIATURE_WANDER: float = 0.3

## Whether a miniature stands on the world's land with no ground of its own (GroundEdges.stands_on_land(), whose body
## this is): drawn in the world, the land running on over the part of its footprint no room of it covers. Not a
## miniature with a storey under its entrance's, nor one with a space nested in it that has one: a cellar is seen from
## over it through the footprint with the body in it, and the land does not open.
static func miniature_on_land(layout: MapLayout, space: StringName) -> bool:
	if not layout.miniature_space(space):
		return false
	var record: Dictionary = layout.space(space)
	if layout.frame_of(SpaceEntries.front_room(record)) != MapLayout.WORLD:
		return false
	var nested: Array[StringName] = [space]
	var k: int = 0
	while k < nested.size():
		var here: StringName = nested[k]
		k += 1
		if not SpaceNesting.members_at(layout, here, int(layout.space(here).get("front_level", 0)) - 1).is_empty():
			return false
		for other: StringName in SpaceNesting.nested_in(layout, here):
			if not other in nested:
				nested.append(other)
	return true

## FIX.662 (FEAT.216 point 2; batch D decision 4, decided by Fable, 2026-11-26): a miniature's ground is owned per cell, not per
## bounding box. The cells of `cells` (its footprint's, on level 0) its rooms take, on any storey (room_rects(): a cellar under a
## room takes that room's cell): where a miniature with a ground of its own (miniature_on_land() false: a cellar) lays it
## (LocalSpaceRoot.build_ground()) and cuts the land for it (GroundDiscovery.spaces_index()). Every other cell of its box is the
## world's land: the bake owns it (bake/steps/bake_answer.gd `room_cells`, bake/surface_outputs.py owned_cells()), and nothing of the
## miniature is drawn there. Before, the plate covered the whole box, and a box cell no room took (A Musty Old Room's south-west
## corner (344, -85), FIX.653) was a flat slab with no walls. A space not drawn as a miniature keeps every cell of `cells`.
static func ground_cells(layout: MapLayout, space: StringName, cells: Array) -> Array[Vector3i]:
	if str(layout.space(space).get("display", "")) != "miniature":
		var every: Array[Vector3i] = []
		every.assign(cells)
		return every
	return cells_taken(cells, room_rects(layout, space))

## The cells of `cells` (Vector3i, level 0) one of `rects` (cells of the world, any storey) overlaps with some area
## (RectIndex.rect_cells()), in `cells`' order: ground_cells()'s rule, apart from a layout.
static func cells_taken(cells: Array, rects: Array[Rect2]) -> Array[Vector3i]:
	var taken: Dictionary[Vector2i, bool] = {}
	for rect: Rect2 in rects:
		for cell: Vector3i in RectIndex.rect_cells(rect, 0):
			taken[Vector2i(cell.x, cell.y)] = true
	var found: Array[Vector3i] = []
	for cell: Vector3i in cells:
		if taken.has(Vector2i(cell.x, cell.y)):
			found.append(cell)
	return found

## The rectangles a miniature's rooms take in the frame it is drawn in, in cells, on every storey, its nested spaces' too: a
## room drawn in that frame (MapLayout.realised()) by its rectangle there, any other by its authored rectangle carried by the
## miniature's transform (MapLayout.frame_transform()).
static func room_rects(layout: MapLayout, space: StringName) -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var nested: Array[StringName] = [space]
	var k: int = 0
	while k < nested.size():
		var here: StringName = nested[k]
		k += 1
		var placed: Transform3D = layout.frame_transform(here)
		for id: String in SpaceNesting.members_of(layout, here):
			if not layout.rooms.has(id):
				continue
			if layout.realised(id):
				rects.append(layout.rect_of(id))
				continue
			if here != space:
				continue        # a nested space's room not drawn in the frame stands inside one that is
			var authored: Rect2 = RectIndex.authored_rect(layout, id)
			var low := Vector2(INF, INF)
			var high := Vector2(-INF, -INF)
			for corner: Vector2 in [authored.position, authored.end, Vector2(authored.position.x, authored.end.y), Vector2(authored.end.x, authored.position.y)]:
				var at: Vector3 = placed * Vector3(corner.x * Grid.SIZE, 0.0, -corner.y * Grid.SIZE)
				low = low.min(Vector2(at.x, -at.z) / Grid.SIZE)
				high = high.max(Vector2(at.x, -at.z) / Grid.SIZE)
			rects.append(Rect2(low, high - low))
		for other: StringName in SpaceNesting.nested_in(layout, here):
			if not other in nested:
				nested.append(other)
	return rects

## Whether a miniature's rooms are land rooms of the bake, each at its own floor (FEAT.118): its entry's `land` says
## "rooms", or, unless it says "seat", it stands on the land as P2 takes it (land_rooms_by_rule()). The bake solves their
## floors with the land's own rules; GroundHeight.baked_land_room() reads its word per room.
static func land_rooms(layout: MapLayout, space: StringName) -> bool:
	var record: Dictionary = layout.space(space)
	var said: String = str((record.get("entry", {}) as Dictionary).get("land", ""))
	if said == "rooms":
		return true
	if said == "seat" or record.is_empty():
		return false
	if not record.has("land_rooms_by_rule"):
		record["land_rooms_by_rule"] = land_rooms_by_rule(layout, space)
	return bool(record["land_rooms_by_rule"])

## FEAT.118 P2 (the user, 2026-10-26: "every outdoor miniature room that is not stacked, built or open"): a miniature drawn in
## the world on the land of its own footprint (miniature_on_land(), its level by "cells"), not a small building inside its front
## room, with no room dug under the land (UNDER_LAND), every room of it on the world's storey 0 and none standing over another
## room in plan, of its own or of the world. Not one a hand gave a `model` (its outside is the model), nor one drawn under
## LAND_ROOM_SCALE. A hand's `land` "seat" keeps the seat.
## The least scale a miniature's rooms are land rooms of the bake at by rule: the bake's fine grid has 8 points a cell, and a
## room under 2.4 of them leaves the land no point to shape a level on (A Steep Slope, at 0.375, has 3).
const LAND_ROOM_SCALE: float = 0.3

static func land_rooms_by_rule(layout: MapLayout, space: StringName) -> bool:
	var record: Dictionary = layout.space(space)
	if float(record.get("scale", 1.0)) < LAND_ROOM_SCALE or (record.get("entry", {}) as Dictionary).has("model"):
		return false
	if record.get("parent", MapLayout.WORLD) != MapLayout.WORLD or bool(record.get("inside", false)) \
			or str((record.get("level", {}) as Dictionary).get("floor", "")) != "cells" or not miniature_on_land(layout, space):
		return false
	var members: Array = record.get("members", [])
	var rects: Array[Rect2] = []
	for member: Variant in members:
		var room: String = str(member)
		if layout.terrain_of(room) in UNDER_LAND or layout.frame_of(room) != MapLayout.WORLD or layout.storey_of(room) != 0:
			return false
		var rect: Rect2 = layout.rect_of(room).grow(-0.01)
		for other: Rect2 in rects:
			if other.intersects(rect):
				return false
		if not layout.is_free(rect, MapLayout.WORLD, 0, members):
			return false
		rects.append(rect)
	return not rects.is_empty()

## The floors the bake gave the miniatures' rooms (FIX.366): heights.json's entry for a realised room says `level`, the ground its space
## stands on -- the baked floor of its front room (level kind "room"), the land under its rooms ("cells"), its outermost space's ("none")
## -- and `floor`, that level and the room's offset from it, the same for built and held rooms alike (bake/miniature_levels.py is the one
## rule; the layout works out none of it). The level the bake gave the space a realised room belongs to; NAN for any other room.
static func baked_level(ground: GroundHeight, id: String) -> float:
	if ground.surface == null or ground.source != GroundHeight.Source.FINE:
		return NAN
	var entry: Variant = ground.surface.room_heights.get(id)
	return float((entry as Dictionary)["level"]) if entry is Dictionary and (entry as Dictionary).has("level") else NAN

static func space_level(ground: GroundHeight, space: StringName) -> float:
	if ground.surface == null or ground.source != GroundHeight.Source.FINE:
		return NAN
	var entry: Variant = ground.surface.space_heights.get(str(space))
	return float((entry as Dictionary)["level"]) if entry is Dictionary and (entry as Dictionary).has("level") else NAN

static func space_meets(ground: GroundHeight, space: StringName) -> Array:
	if ground.surface == null or ground.source != GroundHeight.Source.FINE:
		return []
	var entry: Variant = ground.surface.space_heights.get(str(space))
	return (entry as Dictionary).get("meets", []) if entry is Dictionary and (entry as Dictionary).get("meets") is Array else []

## The floor the bake gave a realised room of a miniature, off its storey's level (GroundHeight.room_floor()); NAN where it says none (a
## land room has its own, GroundHeight.fine_floor()).
static func baked_floor(ground: GroundHeight, id: String) -> float:
	var map: MapLayout = ground.layout()
	if map == null or not map.realised(id) or is_nan(baked_level(ground, id)):
		return NAN
	var entry: Dictionary = ground.surface.room_heights[id]
	return float(entry.get("stand", entry["floor"]))

## A space's footprint as a rectangle of the frame it stands in, in cells, y north (GroundEdges.footprint_rect()).
static func footprint_of(layout: MapLayout, space: StringName) -> Rect2:
	var fit: Dictionary = layout.space(space).get("front_fit", {})
	var half: Vector2 = (fit.get("size", Vector2.ZERO) as Vector2) * 0.5
	return Rect2((fit.get("at", Vector2.ZERO) as Vector2) - half, half * 2.0)

## What the land under a standing miniature's footprint is laid with: its entry's `ground` where it states one, else
## the terrain most of its open rooms have (not built, dug or water: the ground between a village's houses is its
## fields', not its anchor's -- A015's anchor 13774 is the ford, which laid water under the village), FIELD where it has
## none (a village of houses alone stands on grass).
static func miniature_ground(layout: MapLayout, record: Dictionary) -> String:
	var stated: String = str((record.get("entry", {}) as Dictionary).get("ground", ""))
	if not stated.is_empty():
		return stated
	var counts: Dictionary[String, int] = {}
	var best: String = "FIELD"
	for member: Variant in record.get("members", []):
		var id: String = str(member)
		if not layout.rooms.has(id):
			continue
		var terrain: String = layout.terrain_of(id)
		if terrain in MapLayout.BUILT_OR_DUG or terrain in Vocab.terrain("water"):
			continue
		counts[terrain] = counts.get(terrain, 0) + 1
		if counts[terrain] > counts.get(best, 0):
			best = terrain
	return best

## The miniatures standing on the land, each {"space", "rect" (in cells), "terrain" (its ground)}: the footprints whose
## classes are laid with their own ground (SettledLand.class_feet()). A miniature all of caves and tunnels, of water, or
## whose rooms are all lifted is left out: the land over a cave is the hill it is dug in.
static func standing_miniatures(layout: MapLayout) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if layout.frames.spaces.is_empty():
		return found
	var rivers: Dictionary[String, bool] = {}
	for river: String in layout.land.under:
		rivers[str(layout.land.under[river][0])] = true
	for space: StringName in SpaceNesting.space_ids(layout):
		if not miniature_on_land(layout, space):
			continue
		var record: Dictionary = layout.space(space)
		var dry: bool = false
		for member: Variant in record.get("members", []):
			var id: String = str(member)
			if not layout.rooms.has(id) or layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0:
				continue
			if absf(layout.ground.band_lift(id)) > 0.01 or layout.terrain_of(id) in UNDER_LAND:
				continue
			if layout.is_deck(id) or rivers.has(id) or layout.water(id):
				continue
			dry = true
			break
		if dry:
			found.append({"space": space, "rect": footprint_of(layout, space), "terrain": miniature_ground(layout, record)})
	return found

## How far out of a standing miniature's footprint a point (in cells) lies, as a share of `reach`: 0 inside it and along
## a line that wanders out of it by up to MINIATURE_WANDER, 1 at `reach` past that line and beyond, eased between.
static func miniature_share(rect: Rect2, point: Vector2, reach: float) -> float:
	var outside: Vector2 = Vector2(maxf(maxf(rect.position.x - point.x, point.x - rect.end.x), 0.0),
		maxf(maxf(rect.position.y - point.y, point.y - rect.end.y), 0.0))
	var away: float = outside.length()
	if away <= 0.0:
		return 0.0
	var t: float = clampf((away - MINIATURE_WANDER * wander(point)) / reach, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## A smooth noise of the land's position, 0 to 1, over about two thirds of a cell, with a finer one on it: the line a
## footprint's land wanders along.
static func wander(point: Vector2) -> float:
	return 0.7 * ValueHash.noise(point * 1.6) + 0.3 * ValueHash.noise(point * 4.1 + Vector2(17.3, 5.9))


## What the land is at a cell of the world, as the surface the land's sampler reads says
## (WorldSurface.class_at()): forest in r, marsh in g, water in b, roads in a. Transparent without it.
static func land_kind(layout: MapLayout, cell: Vector3i) -> Color:
	var surface: Object = layout.land.sampler.get_object() if layout.land.sampler.is_valid() else null
	if surface == null or not surface.has_method("class_at"):
		return Color(0, 0, 0, 0)
	return surface.call("class_at", cell.x, cell.y)

## The two banks a deck stands between (set_decks()), or [] for any other room.
static func deck_banks(layout: MapLayout, id: String) -> Array[String]:
	if not layout.is_deck(id):
		return []
	var banks: Array = layout.land.decks[id][0]
	return [str(banks[0]), str(banks[1])]

## The bridges MMapper drew in their river's own cell: rooms of water (water()) joined by exits to rooms
## that are not water on two opposite sides, west and east or north and south, and drawn as a bridge, a
## prop that spans the room (MapOverlay.is_span(), as MapRoomView decides). Each with its pairs of banks,
## [one, the other, how many of the two exits carry a road]. Whether a river is placed under it
## (place_under_bridges()) is the bake's to check, since that comes after (is_deck()). Only the rooms of water
## with land on opposite sides have their props read.
static func find_decks(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	return decks_among(catalogue, overlay, bank_pairs(layout))

## The rooms of water with land across two opposite sides, in the map's order, each with its pairs of banks as
## find_decks() gives them: the rooms a bridge drawn in its river's own cell may stand in. MMapper's map alone decides
## them, so found.json keeps them (R.4 landing 5, `found.banks`) and a load reads them (stored_banks()) instead of
## looking at every room of the map.
static func bank_pairs(layout: MapLayout) -> Dictionary:
	var result: Dictionary = {}
	for id: String in layout.rooms:
		if not layout.water(id) or layout.deathtrap(id):
			continue
		var pairs: Array = []
		for side: int in [0, 1]:
			var one: String = land_across(layout, id, MapLayout.HORIZONTAL[side])
			var other: String = land_across(layout, id, MapLayout.HORIZONTAL[side + 2])
			if one.is_empty() or other.is_empty():
				continue
			var roads: int = 0
			for direction: String in [MapLayout.HORIZONTAL[side], MapLayout.HORIZONTAL[side + 2]]:
				if "ROAD" in (layout.rooms[id]["exits"].get(direction, {}) as Dictionary).get("flags", []):
					roads += 1
			pairs.append([one, other, roads])
		if not pairs.is_empty():
			result[id] = pairs
	return result

## Of the rooms bank_pairs() gives, the decks: those drawn as a bridge, a prop that spans the room
## (MapOverlay.is_span()), as the overlay has them now, whoever stated them.
static func decks_among(catalogue: MapCatalogue, overlay: MapOverlay, banks: Dictionary) -> Dictionary:
	var decks: Dictionary = {}
	for id: Variant in banks:
		for prop: String in overlay.room_props(catalogue, str(id)):
			if MapOverlay.is_span(RoomProps.kind_of(prop)):
				decks[str(id)] = banks[id]
				break
	return decks

## Every room of the map drawn as a bridge, in the map's order: a prop that spans it (MapOverlay.is_span()), as the
## overlay has them now, whoever stated them -- a rule from the room's words, a reading, a hand. What
## MapLayout.set_bridges() takes (TODO FIX.84). Working out a room's props runs every rule over its words, too much
## for the whole map at a load, so only the rooms that can have one are asked: those whose name or description says
## "bridge" (every rule that gives a span reads that word), and those whose overlay entry lists one.
static func bridges_among(catalogue: MapCatalogue, overlay: MapOverlay) -> Array[String]:
	var found: Array[String] = []
	if overlay == null:
		return found
	var entries: Dictionary = overlay.rooms()
	for id: String in catalogue.rooms:
		var room: Dictionary = catalogue.rooms[id]
		var may: bool = str(room.get("name", "")).containsn("bridge") or catalogue.field(id, "description").containsn("bridge")
		var stated: Variant = entries.get(id)
		if not may and stated is Dictionary:
			for list: String in ["add", "props", "hand"]:
				var values: Variant = (stated as Dictionary).get(list)
				if not values is Array:
					continue
				for value: Variant in values:
					var named: String = str((value as Dictionary).get("prop", "")) if value is Dictionary else str(value)
					if MapOverlay.is_span(RoomProps.kind_of(named)):
						may = true
		if not may:
			continue
		for prop: String in overlay.room_props(catalogue, id):
			if MapOverlay.is_span(RoomProps.kind_of(prop)):
				found.append(id)
				break
	return found

## The rooms bank_pairs() would give, as found.json keeps them (`rooms.<key>.found.banks`, R.4 landing 5), bound to
## `catalogue`'s map ids and in its order; null where found.json does not hold them (RoomPositions.found_holds()), and
## the search runs. Keyed by stable room keys, they apply to any map those keys bind in (no map hash, ADR 0255).
static func stored_banks(catalogue: MapCatalogue, overlay: MapOverlay) -> Variant:
	var found: Dictionary = overlay.found if overlay != null else {}
	if not str(RoomPositions.found_holds(found).get("state", "")).is_empty():
		return null
	var bound: Dictionary = {}
	var rooms: Dictionary = found.get("rooms", {})
	for id: Variant in rooms:
		var said: Variant = (rooms[id] as Dictionary).get("found", {}).get("banks") if rooms[id] is Dictionary else null
		if not said is Array:
			continue
		var pairs: Array = []
		for pair: Variant in said:
			if not pair is Array or (pair as Array).size() != 3:
				return null
			pairs.append([OverlayKeys.found_room(str(pair[0]), catalogue), OverlayKeys.found_room(str(pair[1]), catalogue), int(pair[2])])
		bound[str(id)] = pairs
	var ordered: Dictionary = {}
	for id: String in catalogue.rooms:
		if bound.has(id):
			ordered[id] = bound[id]
	if ordered.size() != bound.size():
		return null
	return ordered

## The first room an exit leads to that is not water, nor a deathtrap: a bank a deck stands on (find_decks()).
static func land_across(layout: MapLayout, id: String, direction: String) -> String:
	for other: String in ExitRule.of_room(layout.rooms, id, direction):
		if other != id and not layout.water(other) and not layout.deathtrap(other):
			return other
	return ""

## Where a ray from a camera meets the floors of the level drawn: first the plane of the floor of
## `room`, the one the eye is on, then its storey over the land under each point the ray meets, a
## few times over, which settles on the land's slopes. `start` and `direction` in the window's units
## from its origin cell. Vector3.INF where the ray never comes down to it.
static func ray_floor(layout: MapLayout, active: StringName, start: Vector3, direction: Vector3, origin: Vector3i, room: String) -> Vector3:
	if absf(direction.y) < 0.00001 or not layout.rooms.has(room):
		return Vector3.INF
	var on_land: bool = layout.has_land() and active == MapLayout.WORLD
	var ground: String = room
	var level: float = RectIndex.room_transform(layout, ground, active, origin).origin.y
	# The storey of the eye's room alone, over the land: its own raising is its own.
	var raised: float = layout.ground.raise_of(ground)
	var offset: float = level - (layout.ground.at_cell(layout.cell_of(ground)) + raised if on_land else 0.0)
	var hit := Vector3.INF
	for attempt: int in range(6 if on_land else 1):
		var distance: float = (level - start.y) / direction.y
		if distance < 0.0:
			return hit
		hit = start + direction * distance
		if not on_land:
			break
		# The ground under the point itself, as it is drawn (GroundHeight.at()), not the cell's middle.
		var next: float = offset + layout.ground.at_local(Vector2(hit.x, hit.z), origin)
		if absf(next - level) < 0.05:
			break
		level = next
	return hit

## Whether a room has a way on a side that the overlay's `climb` made, its way up or the way up to it: a ledge, or
## a climb left as a slope of the ground (docs/current/ground-and-ways.md, "Ways up and down").
static func has_ledge(layout: MapLayout, id: String) -> bool:
	return layout.land.ledge_rooms.has(id)

## The way up or down out of a room that stands on one of its sides, facing the room beside it it
## leads to: {"side", "to", "rise", "joined"}, the rise being how much higher the other floor stands
## and `joined` whether an exit along the ground crosses the same side. {} for a way of the ordinary
## kind, to a storey over or under the room.
static func border_way(layout: MapLayout, id: String, direction: String) -> Dictionary:
	if layout.land.border_ways.is_empty():
		return {}
	return layout.land.border_ways.get(id + ":" + direction, {})

## The cell of a frame whose floor a point at `height` (in the frame's units) lies on. The explorer
## meets the floor of the room the body is in, `prefer`, with its ray, so that room's own height off
## its level says which level the point is on. Without it: of the column of cells `cell` stands in,
## on its own level and the levels round it, the one whose room's floor, raised or sunk, is nearest
## the point, within half a level; the cell itself where none is.
static func raised_cell(layout: MapLayout, frame: StringName, cell: Vector3i, height: float, prefer: String = "") -> Vector3i:
	if not prefer.is_empty() and layout.rooms.has(prefer):
		return Vector3i(cell.x, cell.y, roundi((height - layout.ground.room_floor(prefer)) / Grid.LEVEL_HEIGHT))
	var best: Vector3i = cell
	var nearest: float = INF
	for level: int in [cell.z, cell.z - 1, cell.z + 1]:
		var at := Vector3i(cell.x, cell.y, level)
		for room: String in layout.rooms_at(frame, at):
			var off: float = absf(height - (level * Grid.LEVEL_HEIGHT + layout.ground.room_floor(room)))
			if off < nearest and off < Grid.LEVEL_HEIGHT * 0.5:
				nearest = off
				best = at
	return best
