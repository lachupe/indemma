class_name Storeys
extends RefCounted

# The storeys of the local spaces and the spaces entered by a way up or down, moved out of MapLayout
# (docs/current/architecture.md, "Split files"): which storeys of a miniature are drawn with the body, where a
# storey the local layout cannot stack stands, where a space over or under its front room stands and at what scale, and
# the ways seat_vertical() seats them by, worked out ahead by prepare_vertical() (packages 1.12, 1.12b, 1.12c).
# seat_vertical() itself stays in MapLayout with the other load stages LayoutPipeline owns. MapLayout holds the state
# (lifted.subs, lifted.lifts, _order ..., and the vertical claims in layout.claimed); everything here is a static function given the layout, keeping
# nothing between calls, so prepare_vertical() may run on the loader's or the relayout's thread as before, reading
# the layout it is given and never catalogue.layout in its place. MapLayout keeps a forwarder of the same signature
# for each, so no caller changes.

## A group's lofts and cellars (R4): a room of a group that a hand raised or sank off its storey -- `sdraw group`
## writes a miniature's upper storeys so, at the height its lift was -- stands on a band of its own, over or under
## the rooms on its rectangle (same_lift()), as it did in the miniature. Any other room of a group, raised by the
## solve on a scarp or not raised at all, stands on its storey's band as every room of the world does.
static func group_lifts(layout: MapLayout) -> void:
	for room: String in layout.frames.group_of:
		if layout.rects.realised.has(room):
			continue
		var record: Dictionary = layout.elevation_record(room)
		if str(record.get("origin", "")) != "hand":
			continue
		var height: float = float(layout.land.elevation.get(room, 0.0))
		if absf(height) > 0.0001:
			layout.lifted.lifts[room] = height

## A room of a building inside a town's frame (a miniature drawn in a frame that is not the world's) stands on the floor
## its own hand `elevation` gives, in the frame's room units: the same height a street's room of the frame has from the
## same line, whatever its id (a server id or an fp: key). A room with no line stands on the building's ground, the floor
## of the street its door opens onto (LayoutPlacement.stand()). Called by realise() once the lifts are written; a room of a
## miniature drawn in the world keeps its lift (its lines are the miniature's own units).
static func frame_hand_floors(layout: MapLayout) -> void:
	for room: String in layout.rects.realised:
		if layout.rects.realised[room] == MapLayout.WORLD:
			continue
		if str(layout.elevation_record(room).get("origin", "")) != "hand":
			continue
		var drawn: Variant = layout.space(layout.space_of(room)).get("drawn")
		if not drawn is Dictionary:
			continue
		layout.lifted.lifts[room] = float(layout.land.elevation.get(room, 0.0)) - float((drawn as Dictionary)["ground"])

## Which storeys of a miniature's own layout are drawn with the body in the room `body`, less the entrance's
## storey (lifted.subs), as (lowest, highest): its entrance's alone; with the body in it on a storey at or over the
## entrance's, from the entrance's up to the body's, as a building is cut open at the storey the body is on;
## on one under it -- a cellar -- the body's alone, with nothing over it.
## A miniature whose `below` says "seen" (seen_below()) draws its storeys under the entrance's with it too, from its lowest
## up, while the body is outside it or on a storey at or over the entrance's: the wreck under the Shallow Gulf.
static func shown_storeys(layout: MapLayout, space: StringName, body: String) -> Vector2i:
	var low: int = lowest_seen(layout, space)
	if not layout.lifted.subs.is_empty() and layout.lifted.subs.has(body) and layout.space_of(body) == space:
		var storey: int = layout.lifted.subs[body]
		return Vector2i(low, storey) if storey >= 0 else Vector2i(storey, storey)
	return Vector2i(low, 0)

## What a miniature's `below` says to draw its storeys under its entrance's from the entrance's (OverlaySchema.BELOW).
const BELOW_SEEN: String = "seen"

## Whether a miniature is seen into from over it (its space's own word `below`, "seen"; MAPEDIT.6, the user at the
## Shallow Gulf, 2026-10-16: the way down is there, "However the ship is still not there"): its storeys under the
## entrance's are drawn with the entrance's (shown_storeys()), and a room of the entrance's storey over one of them has
## a see-through floor, a sheet of water where it is water (see_through()). A hand flag on the one space, not a rule
## for every miniature: unsaid, a storey under the entrance's is a cellar, drawn alone with the body in it.
static func seen_below(layout: MapLayout, space: StringName) -> bool:
	if space == MapLayout.WORLD:
		return false
	var record: Dictionary = layout.space(space)
	return str(record.get("display", "")) == "miniature" \
		and str((record.get("entry", {}) as Dictionary).get("below", "")) == BELOW_SEEN

## The lowest storey of a miniature seen into from over it (seen_below()), under its entrance's; 0 for any other.
static func lowest_seen(layout: MapLayout, space: StringName) -> int:
	if layout.lifted.subs.is_empty() or not seen_below(layout, space):
		return 0
	var low: int = 0
	for room: Variant in layout.space(space).get("members", []):
		low = mini(low, int(layout.lifted.subs.get(str(room), 0)))
	return low

## Whether a room's floor is see-through (seen_below()): a room of the entrance's storey of a miniature seen into from
## over it, with a room of a storey under it beneath its rectangle -- one `drawn` says is drawn, where it is given (the
## catalogue's: in Discovery an unentered wreck leaves the sea over it as it was, no hole in it to tell of it).
static func see_through(layout: MapLayout, id: String, drawn: Callable = Callable()) -> bool:
	if layout.lifted.subs.is_empty() or int(layout.lifted.subs.get(id, 1)) != 0:
		return false
	var space: StringName = layout.space_of(id)
	if not seen_below(layout, space):
		return false
	var own: Rect2 = layout.rect_of(id)
	for room: Variant in layout.space(space).get("members", []):
		if int(layout.lifted.subs.get(str(room), 0)) < 0 and own.intersects(layout.rect_of(str(room))) \
				and (not drawn.is_valid() or bool(drawn.call(str(room)))):
			return true
	return false

## Whether a room is drawn with the body in `body`: any room of the world or an instance; a room of a
## miniature on a storey of it shown_storeys() gives, whose miniature's front room is drawn too where that is a
## room of a miniature.
static func drawn_with(layout: MapLayout, id: String, body: String) -> bool:
	if layout.lifted.subs.is_empty():
		return true
	var room: String = id
	var steps: int = 0
	while layout.lifted.subs.has(room) and steps < 16:
		var space: StringName = layout.space_of(room)
		var shown: Vector2i = shown_storeys(layout, space, body)
		var storey: int = layout.lifted.subs[room]
		if storey < shown.x or storey > shown.y:
			return false
		room = str(layout.front_way(space).get("room", ""))
		steps += 1
	return true

## The terrains of a town's open ground, its streets and roads: what a storey over a town stands over (over_town()).
const TOWN_GROUND: Array[String] = ["CITY", "ROAD"]
## How near a room of an upper storey a street of the storey under it must lie for the storey to stand over its town,
## in cells: Atop the City Wall (1710) is up from Rampart Road (1611), a cell west of it.
const OVER_TOWN_CELLS: float = 2.0

## Whether a storey of an instance stands over its town (FIX.71): one of its rooms not under rock -- a wall walk, a
## roof, a tower top, an observation post, an upper floor -- has a street of the storey under it (TOWN_GROUND, under
## the open sky) within OVER_TOWN_CELLS. Never in the world, whose storeys over the ground are drawn from the ground
## up by a rule of their own (MapWindow.key_storey(), FIX.211); a miniature's rooms count for nothing either way (shown_storeys() draws
## their storeys). Rooms under rock neither stand over a town nor make a town: a dungeon's levels never do.
static func over_town(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, frame: StringName, storey: int, depth: int = 0) -> bool:
	if frame == MapLayout.WORLD:
		return false
	var index: Dictionary = layout.index_of(frame)
	var asked: Dictionary[String, bool] = {}
	var over_below: int = -1
	for cell: Vector3i in index:
		if cell.z != storey:
			continue
		for room: String in index[cell]:
			if asked.has(room):
				continue
			asked[room] = true
			if layout.realised(room) or layout.deathtrap(room) \
					or RoomSky.sky_of(catalogue, overlay, room, layout) == RoomSky.UNDERGROUND:
				continue
			if not town_under(catalogue, overlay, layout, room).is_empty():
				return true
			# Or a wall walk or a roof on a building of the storey under that stands over its town in its turn: the
			# Last Bridge Fortress's battlements over the tower's second floor and the gatehouse's, over the courtyard
			# (MAPEDIT.16); drawn alone, they stood as hedged lawns in the void.
			for under: Variant in RectIndex.below(layout, room):
				var lower: String = str(under)
				if layout.realised(lower) or RoomSky.sky_of(catalogue, overlay, lower, layout) == RoomSky.UNDERGROUND:
					continue
				if not town_under(catalogue, overlay, layout, lower).is_empty():
					return true
				# Or a room over a room of a storey that stands over its town itself: a roof over a roof (Tharbad's tower top
				# over its rooftops over the inn's workshop), so that the body on it is drawn with the town under it.
				if depth < 8:
					if over_below < 0:
						over_below = 1 if over_town(catalogue, overlay, layout, frame, storey - 1, depth + 1) else 0
					if over_below == 1:
						return true
	return false

## The streets of the storey under a room (TOWN_GROUND, or any room with a ROAD-flagged exit; under the open sky, not a
## miniature's) within OVER_TOWN_CELLS of it, nearest first: the town it stands over, if any (over_town()).
static func town_under(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	var frame: StringName = layout.frame_of(id)
	for other: String in RectIndex.near_point(layout, layout.centre_of(id), OVER_TOWN_CELLS, frame, layout.storey_of(id) - 1):
		if not layout.realised(other) and street(catalogue, layout, other) \
				and RoomSky.sky_of(catalogue, overlay, other, layout) == RoomSky.OPEN:
			found.append(other)
	return found

## Whether a room is a street of its town (town_under()): its terrain is TOWN_GROUND, or one of its exits carries
## MMapper's ROAD flag. A ruined town's streets are FIELD in MMapper (Ost-in-Edhil, FIX.436), known by their roads only.
static func street(catalogue: MapCatalogue, layout: MapLayout, id: String) -> bool:
	if layout.terrain_of(id) in TOWN_GROUND:
		return true
	if not catalogue.rooms.has(id):
		return false
	var exits: Dictionary = catalogue.rooms[id].get("exits", {})
	for direction: Variant in exits:
		var entry: Variant = exits[direction]
		if entry is Dictionary and "ROAD" in ((entry as Dictionary).get("flags", []) as Array):
			return true
	return false

## The storey a storey of a frame is drawn with (FIX.71): the town's storey under it where it stands over its town
## (over_town()), and on down while that one stands over a town in its turn -- Rivendell's terraces, Fornost's castle
## over its streets -- else its own. The window keeps every room of a storey under this one key (MapWindow.key_storey()).
static func town_base(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, frame: StringName, storey: int) -> int:
	# A space that shows what lies below (below_shown()): every storey of it down to its lowest, as one.
	if below_shown(layout, frame):
		return mini(storey, lowest_storey(layout, frame))
	var base: int = storey
	var steps: int = 0
	while steps < 16 and over_town(catalogue, overlay, layout, frame, base):
		base -= 1
		steps += 1
	return base

## How near in plan a room of the storey over a room of open water must lie to be its bank (bank_rooms()), in cells:
## half a cell, so a room beside it (and one diagonally beside it) touches it, and a bridge over it stands in it.
const BANK_TOUCH: float = 0.5

## The rooms of open water of a frame's storey that are drawn with their banks' storey, the next one up (FIX.908 R6,
## the fact `window.storeys`; the instance study's 2b item 1): a room of water (Vocab "water") under the open sky with a
## room of the next storey up under the open sky beside it or over it in plan (banks_of()). The river is a cut in the
## town's ground, as a wall walk is drawn with its town (town_base()): from the Greyflood under Tharbad's bridges
## (11595, storey -1) the window drew the river's storey alone, the town, bridges, quays and banks undrawn and the
## frame's land cut at the river's floor. Never the world (its ground is WorldTerrain's, its storeys key_storey()'s),
## nor a space that shows what lies below (its storeys are drawn from the body's down, below_shown()). Asked once per
## frame and storey for a layout (MapWindow.bank_rooms()): the window decides it as it is built, not per frame.
static func bank_rooms(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, frame: StringName, storey: int) -> Dictionary[String, bool]:
	var found: Dictionary[String, bool] = {}
	if frame == MapLayout.WORLD or below_shown(layout, frame):
		return found
	var water: Array[String] = Vocab.terrain("water")
	var index: Dictionary = layout.index_of(frame)
	var asked: Dictionary[String, bool] = {}
	for cell: Vector3i in index:
		if cell.z != storey:
			continue
		for room: String in index[cell]:
			if asked.has(room):
				continue
			asked[room] = true
			if layout.realised(room) or layout.deathtrap(room) or not layout.terrain_of(room) in water \
					or RoomSky.sky_of(catalogue, overlay, room, layout) != RoomSky.OPEN:
				continue
			if not banks_of(catalogue, overlay, layout, room).is_empty():
				found[room] = true
	return found

## The banks of a room (bank_rooms()): the rooms of the next storey up of its frame under the open sky, not a miniature's
## nor a deathtrap, whose rectangle lies within BANK_TOUCH of its rectangle in plan.
static func banks_of(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout, id: String) -> Array[String]:
	var found: Array[String] = []
	var own: Rect2 = layout.rect_of(id).grow(BANK_TOUCH)
	var reach: float = maxf(own.size.x, own.size.y) * 0.5
	for other: String in RectIndex.near_point(layout, own.get_center(), reach, layout.frame_of(id), layout.storey_of(id) + 1):
		if layout.realised(other) or layout.deathtrap(other) or not own.intersects(layout.rect_of(other)):
			continue
		if RoomSky.sky_of(catalogue, overlay, other, layout) == RoomSky.OPEN:
			found.append(other)
	return found

## What a space's `below` says to draw the storeys under the body's with it (OverlaySchema.BELOW).
const BELOW_SHOWN: String = "shown"

## Whether a space drawn as a frame draws, with the storey the body is on, its storeys under that one down to its lowest
## (the space's own word `below`, "shown"; the user on the chasm of Unqalome, 2026-10-07: "the lower rooms are not
## rendered at all, when you stand high above. Could we try to lift the limitation? May be as a flag for this
## instance?"). Unsaid, a storey is drawn alone or with its town under it, as before (town_base()). The space's own
## entry only: a space nested in it says its own. Never the world. The storeys over the body's stay undrawn either way
## (MapWindow.window_rooms()), or the turns overhead would cover the view down a shaft.
static func below_shown(layout: MapLayout, frame: StringName) -> bool:
	if frame == MapLayout.WORLD:
		return false
	return str((layout.space(frame).get("entry", {}) as Dictionary).get("below", "")) == BELOW_SHOWN

## Whether a room of a space that shows what lies below (below_shown()) stands under the open shaft: over every cell of
## its rectangle, on the storeys of its frame above its own, stands a fall (a deathtrap's rectangle, which nobody draws:
## the void) and no room that is drawn. The floor of a shaft and the turns of a trail the void stands over: such a room
## has no ceiling (RoomCeiling.ceiling_kind()), so that from below one looks UP the shaft (the user on the chasm of
## Unqalome, 2026-10-08: looking up from the floor "there is a ceiling, not the shaft"). A room under rock, or under a
## turn of the trail, keeps its ceiling. Never the world, never a space without the word.
static func open_above(layout: MapLayout, id: String) -> bool:
	var frame: StringName = layout.frame_of(id)
	if not below_shown(layout, frame):
		return false
	var top: int = highest_storey(layout, frame)
	for cell: Vector3i in layout.cells_under(id):
		var falls: int = 0
		for storey: int in range(cell.z + 1, top + 1):
			for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
				if not layout.deathtrap(str(other)):
					return false
				falls += 1
		if falls == 0:
			return false
	return true

## The highest storey a frame has a room on; 0 for a frame with none.
static func highest_storey(layout: MapLayout, frame: StringName) -> int:
	var highest: int = 0
	var first: bool = true
	for cell: Vector3i in layout.index_of(frame):
		if first or cell.z > highest:
			highest = cell.z
			first = false
	return highest

## The curtain of rock under a face over a fall (shaft_span()): how much of a room's height is left open over the floor
## of the room under it, how far over the fall's floor it begins (behind the face's foot), and the least worth hanging.
const SHAFT_HEADROOM: float = 5.0
const SHAFT_OVERLAP: float = 1.5
const SHAFT_LEAST: float = 0.75

## The rock of a shaft between its levels (ShaftLiner hangs it): the heights in the frame a room's curtain on `side`
## hangs between, x its top and y its foot; Vector2.ZERO where it has none: not a space that shows what lies below, not a room of one whole cell, no fall across the side, or
## nothing to cover.
static func shaft_span(layout: MapLayout, id: String, side: int) -> Vector2:
	var frame: StringName = layout.frame_of(id)
	if not Storeys.below_shown(layout, frame) or layout.deathtrap(id) or not RoomFacts.unit_room(layout, id):
		return Vector2.ZERO
	var across: Array = layout.beside(id, side)
	if across.is_empty():
		return Vector2.ZERO
	var top: float = -INF
	for other: Variant in across:
		if not layout.deathtrap(str(other)):
			return Vector2.ZERO
		top = maxf(top, layout.ground.stand_height(str(other)))
	# No higher than the room's own floor: a fall standing over the room has no face to hang under.
	top = minf(top + SHAFT_OVERLAP, layout.ground.stand_height(id))
	var foot: float = shaft_floor(layout, str(across[0]))
	var cell: Vector3i = layout.cell_of(id)
	for storey: int in range(cell.z - 1, lowest_storey(layout, frame) - 1, -1):
		var under: String = ""
		for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
			if not layout.deathtrap(str(other)):
				under = str(other)
				break
		if not under.is_empty():
			foot = maxf(foot, layout.ground.stand_height(under) + SHAFT_HEADROOM)
			break
	return Vector2(top, foot) if top - foot >= SHAFT_LEAST else Vector2.ZERO

## Whether the room `other` across a face of room `id` is a fall: a deathtrap's rectangle, the void, in a space that
## shows what lies below (below_shown(); the chasm of Unqalome). Such a face is steeper (MapRoomView.build_cliff():
## no talus, less reach; FEAT.16, the user, 2026-10-15: "steeper faces where the lower side is a fall").
static func fall_across(layout: MapLayout, id: String, other: String) -> bool:
	if other.is_empty() or not layout.deathtrap(other) or layout.deathtrap(id):
		return false
	return below_shown(layout, layout.frame_of(id))

## The floor of the shaft under a fall: the floor of the first room that is no fall under any of the fall's own cells,
## the lowest of them; with none, the lowest floor of the frame's rooms.
static func shaft_floor(layout: MapLayout, fall: String) -> float:
	var frame: StringName = layout.frame_of(fall)
	var lowest: int = lowest_storey(layout, frame)
	var found: float = INF
	for cell: Vector3i in layout.cells_under(fall):
		for storey: int in range(cell.z - 1, lowest - 1, -1):
			var floor_here: float = INF
			for other: Variant in layout.rooms_at(frame, Vector3i(cell.x, cell.y, storey)):
				if not layout.deathtrap(str(other)):
					floor_here = minf(floor_here, layout.ground.stand_height(str(other)))
			if floor_here < INF:
				found = minf(found, floor_here)
				break
	if found < INF:
		return found
	var index: Dictionary = layout.index_of(frame)
	for cell: Vector3i in index:
		for other: Variant in index[cell]:
			if not layout.deathtrap(str(other)):
				found = minf(found, layout.ground.stand_height(str(other)))
	return found if found < INF else 0.0

## The lowest storey a frame has a room on; 0 for a frame with none.
static func lowest_storey(layout: MapLayout, frame: StringName) -> int:
	var lowest: int = 0
	var first: bool = true
	for cell: Vector3i in layout.index_of(frame):
		if first or cell.z < lowest:
			lowest = cell.z
			first = false
	return lowest

## Why a storey cannot stand at `offset`: a room of it would share a cell with one already placed,
## or one of its ways up or down would not come out over or under the room it leads to. "" when it
## can.
static func storey_misfit(layout: MapLayout, storey: Array, offset: Vector3i, taken: Dictionary[Vector3i, String],
		cells: Dictionary[String, Vector3i], joins: Array) -> String:
	var own: Dictionary[String, bool] = {}
	for room: String in storey:
		own[room] = true
		var cell: Vector3i = layout.mmapper_cell(room) + offset
		if taken.has(cell):
			return "%s would stand in the cell of %s" % [layout.room_name(room), layout.room_name(taken[cell])]
	for way: Array in joins:
		var from: String = way[0]
		var to: String = way[1]
		var rise: int = way[2]
		var from_cell: Vector3i
		var to_cell: Vector3i
		if own.has(from) and cells.has(to):
			from_cell = layout.mmapper_cell(from) + offset
			to_cell = cells[to]
		elif own.has(to) and cells.has(from):
			from_cell = cells[from]
			to_cell = layout.mmapper_cell(to) + offset
		else:
			continue
		if to_cell != from_cell + Vector3i(0, 0, rise):
			return "the way %s from %s does not come out %s it" % ["up" if rise > 0 else "down", layout.room_name(from),
				"over" if rise > 0 else "under"]
	return ""

## The level a storey that cannot be stacked is given, as levels over its MMapper cells: the one most of
## its ways up and down to the rooms already placed give it, `first`, the first way's, where no other
## has more. Moria's ramp down from Lore Stairs (37461) reaches a storey a way up reached first; two
## ways down against one up put it below. FIX.125 package 1: held within storey_bounds(), so the room a way up
## leads to never stands on a storey under the room it leaves (111540 Slippery Ledge stood two storeys under 111539
## Bottom of a Chasm, its way up, when two ways of the storey voted for a level the third forbade).
static func storey_level(layout: MapLayout, storey: Array, cells: Dictionary[String, Vector3i], joins: Array, first: int) -> int:
	var own: Dictionary[String, bool] = {}
	for room: String in storey:
		own[room] = true
	var votes: Dictionary[int, int] = {first: 0}
	for way: Array in joins:
		var from: String = way[0]
		var to: String = way[1]
		var rise: int = way[2]
		if own.has(from) and not own.has(to) and cells.has(to):
			var level: int = cells[to].z - rise - layout.mmapper_cell(from).z
			votes[level] = votes.get(level, 0) + 1
		elif own.has(to) and not own.has(from) and cells.has(from):
			var level: int = cells[from].z + rise - layout.mmapper_cell(to).z
			votes[level] = votes.get(level, 0) + 1
	var best: int = first
	for level: int in votes:
		if votes[level] > votes[best]:
			best = level
	var bounds: Vector2i = storey_bounds(layout, storey, cells, joins)
	if bounds.x <= bounds.y:
		return clampi(best, bounds.x, bounds.y)
	# The ways disagree: a way up says under one placed room, a way down over another that stands no higher (13751
	# Half-way Up a Natural Fissure, between the bottom of its shaft and the tunnel at its top, both on one storey).
	# The level between them that turns the fewest ways round: one that leaves a way on one level costs less than one
	# turned the wrong way, for MapElevation raises two rooms of one level near each other (NEAR) as a step, the
	# halfway room over the bottom and the top over it; the voted level where two cost the same.
	var chosen: int = best
	var least: float = INF
	for level: int in range(bounds.y, bounds.x + 1):
		var cost: float = misdirected(layout, own, cells, joins, level)
		if cost < least - 0.001 or (absf(cost - least) <= 0.001 and absi(level - best) < absi(chosen - best)):
			least = cost
			chosen = level
	return chosen

## What standing a storey (`own`, its rooms) `level` levels over its MMapper cells costs its ways up and down to the
## placed rooms (storey_level()): 2 for a way turned the wrong way round, 0.75 for one left on one level within
## MapElevation.NEAR cells (the solve may raise it, where its ways close), 2 for one left on one level further off, 0 for
## one the right way. A way both rooms have counts twice, a one-way way once: 752 Platform over the Fiery Pit, up one-way
## from 749 Forgotten Tunnel and up both ways to 748 beside it, keeps its level over 749 with the way to 748 going up,
## where one level for all three (3 x 0.75 against 2) is a loop the solve cannot close.
static func misdirected(layout: MapLayout, own: Dictionary[String, bool], cells: Dictionary[String, Vector3i], joins: Array, level: int) -> float:
	var cost: float = 0.0
	for way: Array in joins:
		var from: String = way[0]
		var to: String = way[1]
		var rise: int = way[2]
		var from_cell: Vector3i
		var to_cell: Vector3i
		if own.has(from) and not own.has(to) and cells.has(to):
			from_cell = layout.mmapper_cell(from) + Vector3i(0, 0, level)
			to_cell = cells[to]
		elif own.has(to) and not own.has(from) and cells.has(from):
			from_cell = cells[from]
			to_cell = layout.mmapper_cell(to) + Vector3i(0, 0, level)
		else:
			continue
		var climb: int = (to_cell.z - from_cell.z) * rise
		if climb > 0:
			continue
		if climb < 0:
			cost += 2.0
		elif maxi(absi(to_cell.x - from_cell.x), absi(to_cell.y - from_cell.y)) <= ONE_LEVEL_NEAR:
			cost += 0.75
		else:
			cost += 2.0
	return cost

## How near two rooms of one level a way up or down joins stand for MapElevation to raise them as a step (its NEAR).
const ONE_LEVEL_NEAR: int = 3

## No bound on a storey's level (storey_bounds()).
const UNBOUNDED: int = 1 << 20

## The levels, over its MMapper cells, a storey that cannot be stacked may stand at and keep every way up or down to the
## rooms already placed going the way it says (FIX.125 package 1): the room a way up leads to on a storey over the room
## it leaves, a way down's under it, (lowest, highest), UNBOUNDED either way where no way bounds it. Lowest over highest
## where the ways disagree among themselves: then no level keeps them all, and the votes alone decide.
static func storey_bounds(layout: MapLayout, storey: Array, cells: Dictionary[String, Vector3i], joins: Array) -> Vector2i:
	var own: Dictionary[String, bool] = {}
	for room: String in storey:
		own[room] = true
	var low: int = -UNBOUNDED
	var high: int = UNBOUNDED
	for way: Array in joins:
		var from: String = way[0]
		var to: String = way[1]
		var rise: int = way[2]
		if own.has(from) and not own.has(to) and cells.has(to):
			# This storey's room leaves by the way: under the placed room for a way up, over it for a way down.
			var level: int = cells[to].z - layout.mmapper_cell(from).z
			if rise > 0:
				high = mini(high, level - 1)
			else:
				low = maxi(low, level + 1)
		elif own.has(to) and not own.has(from) and cells.has(from):
			var level: int = cells[from].z - layout.mmapper_cell(to).z
			if rise > 0:
				low = maxi(low, level + 1)
			else:
				high = mini(high, level - 1)
	return Vector2i(low, high)

## The offset a storey that cannot be stacked stands at: its MMapper cells across, `level` levels up
## (the level a way gives it; 0, MMapper's own, for a storey no way reaches) where they are free,
## otherwise the nearest level up or down from there where they are. Within `bounds` (storey_bounds()) where they
## hold together, the nearest free level inside them however far: a storey is never stood the wrong way of its ways
## for want of a free cell (FIX.125 package 1).
static func free_offset(layout: MapLayout, storey: Array, taken: Dictionary[Vector3i, String], level: int = 0,
		bounds: Vector2i = Vector2i(-UNBOUNDED, UNBOUNDED)) -> Vector3i:
	var levels: int = layout.settings.storey_levels
	# Ways that disagree (storey_bounds() lowest over highest): the levels between them, where storey_level() chose.
	if bounds.x > bounds.y:
		bounds = Vector2i(bounds.y, bounds.x)
	var bounded: bool = bounds.x > -UNBOUNDED or bounds.y < UNBOUNDED
	var start: int = clampi(level, bounds.x, bounds.y) if bounded else level
	# Unbounded, as before: levels either way. Bounded, on until a free one: the taken cells are finite.
	var reach: int = levels * 2 + 1 if not bounded else levels * 2 + 1 + taken.size() * 2
	for k: int in range(reach):
		var step: int = 0 if k == 0 else (k + 1) / 2 * (1 if k % 2 == 1 else -1)
		var at: int = start + step
		if bounded and (at < bounds.x or at > bounds.y):
			continue
		var offset := Vector3i(0, 0, at)
		var free: bool = true
		for room: String in storey:
			if taken.has(layout.mmapper_cell(room) + offset):
				free = false
				break
		if free:
			return offset
	return Vector3i(0, 0, level + levels + 1)

## Where a space entered by a way up or down stands, and how it is drawn (docs/current/map-layout.md, "Frames and local spaces",
## "Display modes", as decided on 2026-09-25): over or under its front room, where real space puts it,
## with the way back out of its entrance right over or under the front room's way into it -- one stair or
## ladder for the two rooms it joins, as a stacked pair of one frame shares one (RoomLayout.placed_ways())
## -- at the largest scale up to 1 at which its entrance storey, standing so, covers only free cells of
## the level above or below -- a miniature there -- and otherwise a portal. Either way what the front room's
## own level shows is the marker standing at the front room's stairwell, the head of a stair or the rim of a
## shaft: the window draws one level, and a space over or under the front room is on another.
##
## `ways` is where the two ends stand in their rooms as the rooms are built (vertical_ways()): "outside",
## the place for the way in the room it is taken from, and "inside", the place for the way back in the room it leads to. Without it --
## apply_spaces(), on a thread RoomWays may not be used on -- the front room's way is taken to stand at its
## default spot (RoomLayout.EXITS) and the entrance's middle stands over that, until seat_vertical() stands
## the space where the two ways meet. So does a space whose storey fits over or under its front room only with
## its entrance's middle there, which is kept a miniature on its free cells rather than made a portal, and
## a space whose footprint a hand stood (`footprint.at`), which stands where the hand put it.
static func place_vertical(layout: MapLayout, record: Dictionary, ways: Dictionary = {}) -> void:
	var entry: Dictionary = record["entry"]
	var hand: Dictionary = record.get("hand", entry)
	# The front Portal's way (MapLayout.front_way()): the room outside, up or down, and the room it comes to.
	var front: Dictionary = layout.front_way(record["id"])
	var front_room: String = str(front["room"])
	var way: String = str(front["dir"])
	var parent: StringName = record["parent"]
	var entrance: String = str(front["to"])
	var fit: Dictionary = LayoutPlacement.stated_fit(layout, entry, front_room)
	var front_cell: Vector3i = layout.cell_of(front_room)
	var level: int = front_cell.z + (1 if way == "up" else -1)
	LayoutPlacement.set_door(layout, record, -1)
	record["inside"] = true
	# The front room's stairwell: where its way stands in the room as drawn (way_spot()), or, until the way is
	# placed, its default spot (RoomLayout.EXITS), a far corner, north-east for a way up and north-west for
	# a way down.
	var seated: bool = ways.has("outside") and not (ways["outside"] as Dictionary).is_empty() and not fit.has("at")
	var spot: Array = RoomLayout.EXITS[way]["at"]
	var found: Vector2 = way_spot(layout, front_room, ways["outside"]) if seated else Vector2(float(spot[0]), float(spot[1]))
	var stated: Dictionary = LayoutPlacement.hand_footprint(fit, {"at": found, "size": Vector2.ONE * layout.settings.stairwell_spot, "facing": 0.0})
	var at: Vector2 = stated["at"]
	var size: Vector2 = stated["size"]
	var facing: float = stated["facing"]
	record["footprint_by"] = "hand" if bool(stated["by_hand"]) else "stairwell"
	# Over or under an front room in the world, from that room's floor (the world surface and its raising),
	# which stand() lifts it onto: here it stands on the front room's level.
	var front_units: Vector3 = RectIndex.units(front_cell)
	# The stairwell is in the room, measured from the middle of its rectangle (LayoutPlacement.put_fit()).
	var origin: Vector2 = layout.centre_of(front_room)
	LayoutPlacement.put_fit(record, origin, at, size, facing)
	var centre: Vector3 = Vector3(origin.x * Grid.SIZE, front_units.y, -origin.y * Grid.SIZE) + Vector3(at.x, 0.0, -at.y)
	# A mouth a hand stood beside its front room (the Wide Cavern's, one cell east of the brake) is over a cell no room of
	# its front room stands in: it stays "inside" (it claims no cell, the cell stays free) but is noted as touching the
	# cells it covers, which is where the click looks (SpaceNesting.spaces_over()); else a click on it picked nothing
	# (local_spaces_smoke, 117063 at zoom 400).
	if absf(at.x) >= Grid.SIZE * 0.5 or absf(at.y) >= Grid.SIZE * 0.5:
		var middle: Vector2 = origin + at / Grid.SIZE
		var half: Vector2 = size / Grid.SIZE * 0.5
		for y: int in range(floori(middle.y - half.y + 0.5), ceili(middle.y + half.y - 0.5) + 1):
			for x: int in range(floori(middle.x - half.x + 0.5), ceili(middle.x + half.x - 0.5) + 1):
				SpaceNesting.touch(layout, parent, Vector3i(x, y, front_cell.z), record["id"])
	# The fit over or under: the entrance storey's cells, scaled about the entrance room, whose way back
	# stands over or under the stairwell -- this far from the middle of the entrance's cell, in units of the
	# space's own frame (entrance_reach()) -- so that only the cells the storey then covers count.
	var storey: Array[String] = SpaceNesting.members_at(layout, record["id"], int(record["front_level"]))
	var entrance_cell: Vector3i = layout.places.local[entrance]
	var low := Vector2i(1 << 30, 1 << 30)
	var high := -low
	for room: String in storey:
		var cell: Vector3i = layout.places.local[room]
		low = low.min(Vector2i(cell.x, cell.y))
		high = high.max(Vector2i(cell.x, cell.y))
	var stairwell := Vector2(origin.x + at.x / Grid.SIZE, origin.y + at.y / Grid.SIZE)
	var reach: Vector2 = entrance_reach(layout, entrance, ways.get("inside", {})) if seated else Vector2.ZERO
	var meet: bool = seated and not (ways.get("inside", {}) as Dictionary).is_empty()
	var best: float = storey_fit(layout, parent, stairwell, reach, low, high, entrance_cell, level)
	if meet and best <= 0.0 and not reach.is_zero_approx():
		# Where the storey fits only with its entrance's middle over the stairwell, it stands so.
		var middle: float = storey_fit(layout, parent, stairwell, Vector2.ZERO, low, high, entrance_cell, level)
		if middle > 0.0:
			best = middle
			reach = Vector2.ZERO
			meet = false
	# Whether seat_vertical() stood it at its front room's way as placed, and its entrance's way back there too.
	record["seated"] = seated
	record["ways_meet"] = meet
	record["reach"] = reach
	record["fit"] = best
	var scale: float = best if best > 0.0 else 1.0
	if entry.has("scale"):
		scale = clampf(float(entry["scale"]), 0.01, 1.0)
	record["scale"] = scale
	if SpaceSchema.says_display(hand):
		record["display"] = SpaceSchema.said_display(entry)
		record["display_by"] = "hand"
	else:
		record["display"] = "miniature" if best >= layout.settings.miniature_floor else "portal"
		record["display_by"] = "fit over its front room" if way == "up" else "fit under its front room"
	# The middle of the entrance's cell, in cells of the parent frame.
	var over: Vector2 = stairwell - reach * scale / Grid.SIZE
	if record["display"] == "miniature":
		if not layout.claimed.vertical.has(parent):
			layout.claimed.vertical[parent] = {}
		for y: int in range(floori(over.y + (low.y - entrance_cell.y - 0.5) * scale + 0.501), ceili(over.y + (high.y - entrance_cell.y + 0.5) * scale - 0.501) + 1):
			for x: int in range(floori(over.x + (low.x - entrance_cell.x - 0.5) * scale + 0.501), ceili(over.x + (high.x - entrance_cell.x + 0.5) * scale - 0.501) + 1):
				(layout.claimed.vertical[parent] as Dictionary)[Vector3i(x, y, level)] = record["id"]
	# The frame into its parent: the entrance room's floor a level up or down, its way back over or under
	# the stairwell, the storeys scaled about it.
	var target := Vector3(centre.x - reach.x * scale, level * Grid.LEVEL_HEIGHT, centre.z + reach.y * scale)
	var basis := Basis.from_scale(Vector3.ONE * scale)
	record["level"] = {"floor": "room" if parent == MapLayout.WORLD else "none", "land": 0.0, "on_ground": false,
		"transform": Transform3D(basis, target - basis * RectIndex.units(entrance_cell)),
		"placement": Transform3D(Basis(Vector3.UP, -deg_to_rad(facing)), centre), "centre": centre}
	# A legend's home keeps no footprint, here as across a side (MapLayout.seat_vertical() places it again).
	LayoutPlacement.legend_placed(record)

## The largest of VERTICAL_SCALES at which a space's entrance storey -- its rooms' cells from `low` to `high`
## round the entrance's, `entrance` -- covers only free cells of `level` of the frame `parent`, with the way
## back out of its entrance over `stairwell` (in cells of `parent`), that way standing `reach` from the middle
## of the entrance's cell (in units of the space's frame, entrance_reach()): no room of the frame there, no
## footprint on it and no other space over or under its front room. 0 where it fits at none (place_vertical()).
static func storey_fit(layout: MapLayout, parent: StringName, stairwell: Vector2, reach: Vector2, low: Vector2i, high: Vector2i,
		entrance: Vector3i, level: int) -> float:
	for scale: float in layout.settings.vertical_scales:
		# The middle of the entrance's cell, in cells of the parent frame.
		var over: Vector2 = stairwell - reach * scale / Grid.SIZE
		var west: float = over.x + (low.x - entrance.x - 0.5) * scale
		var east: float = over.x + (high.x - entrance.x + 0.5) * scale
		var south: float = over.y + (low.y - entrance.y - 0.5) * scale
		var north: float = over.y + (high.y - entrance.y + 0.5) * scale
		var free: bool = true
		for y: int in range(floori(south + 0.5 + 0.001), ceili(north - 0.5 - 0.001) + 1):
			for x: int in range(floori(west + 0.5 + 0.001), ceili(east - 0.5 - 0.001) + 1):
				var cell := Vector3i(x, y, level)
				if not layout.cell_free(parent, cell) or (layout.claimed.vertical.has(parent) and (layout.claimed.vertical[parent] as Dictionary).has(cell)):
					free = false
					break
			if not free:
				break
		if free:
			return scale
	return 0.0

## Where a way a room's layout places (RoomLayout) stands in the room as it is drawn, in units east and north
## of the middle of its rectangle: its place's `at`, stretched as a room a hand sized is drawn (size_basis()),
## as the marker at a stairwell is (LocalSpaceRoot.configure()).
static func way_spot(layout: MapLayout, id: String, place: Dictionary) -> Vector2:
	var at: Array = place.get("at", [0.0, 0.0])
	var dims: Vector2 = layout.dims_of(id)
	return Vector2(float(at[0]) * dims.x, float(at[1]) * dims.y)

## How far the way back out of a space's entrance stands from the middle of the entrance's cell, in units of
## the space's own frame, east and north (way_spot()): what place_vertical() stands over or under the front room's
## way. The way is kept inside the entrance's rectangle, where a way stands, so that nothing carries the storey
## off the cells its fit found for it; with no way back, the rectangle's middle.
static func entrance_reach(layout: MapLayout, entrance: String, place: Dictionary) -> Vector2:
	var cell: Vector3i = layout.cell_of(entrance)
	var middle: Vector2 = (layout.centre_of(entrance) - Vector2(cell.x, cell.y)) * Grid.SIZE
	if place.is_empty():
		return middle
	var half: float = Grid.SIZE * 0.5
	var at: Array = place.get("at", [0.0, 0.0])
	return middle + way_spot(layout, entrance, {"at": [clampf(float(at[0]), -half, half), clampf(float(at[1]), -half, half)]})

## Where the two ends of the way into a space entered by a way up or down stand in their rooms, as the rooms
## are built and the marker at the stairwell stands (RoomLayout.resolve()): {"outside": the place for
## the way in the room it is taken from, "inside": the place for the way back in the room it leads to, where that leads back}; {} for any other
## space. RoomLayout reads `layout`, the catalogue's where null; on the main thread, or on the loader's or the relayout's
## thread as prepare_vertical() says. `cache` is RoomLayout.placed_ways()' for one pass over many spaces (seat_vertical()): a
## room asked twice in the pass -- the room below a linked pair, placed for the front room's way down and asked again as
## an entrance -- is placed once. The caller drops it after the pass, before anything it read can change.
static func vertical_ways(catalogue: MapCatalogue, overlay: MapOverlay, record: Dictionary, cache: Dictionary = {},
		layout: MapLayout = null) -> Dictionary:
	var front: Dictionary = (layout if layout != null else catalogue.layout).front_way(record["id"])
	var way: String = str(front.get("dir", ""))
	var front_room: String = str(front.get("room", ""))
	var entrance: String = str(front.get("to", ""))
	if not way in MapLayout.VERTICAL or not catalogue.rooms.has(front_room):
		return {}
	var asked: Array[String] = [way]
	var result: Dictionary = {"outside": RoomLayout.resolve(catalogue, overlay, front_room, asked, cache, layout).get("exit:" + way, {})}
	var back: String = "down" if way == "up" else "up"
	if catalogue.rooms.has(entrance) and front_room in ExitRule.of_room(catalogue.rooms, entrance, back):
		var returning: Array[String] = [back]
		result["inside"] = RoomLayout.resolve(catalogue, overlay, entrance, returning, cache, layout).get("exit:" + back, {})
	return result

## The spaces seat_vertical() stands, in the order they were first placed: every one entered by a way up or down
## from a room of the map.
static func vertical_seating(layout: MapLayout) -> Array[StringName]:
	var seating: Array[StringName] = []
	for id: StringName in layout.frames.order:
		var front: Dictionary = layout.front_way(id)
		if str(front.get("dir", "")) in MapLayout.VERTICAL and layout.rooms.has(str(front.get("room", ""))):
			seating.append(id)
	return seating

## Where the two ways of each space of `seating` stand (vertical_ways()), by space. Every one is asked before any
## space is placed, so nothing they read changes in this loop and one cache of RoomLayout.placed_ways() serves all
## of it: a room shared by two ways is placed once. The cache goes with the loop, so nothing kept outlives it. The
## rooms are read of this layout, whether or not it is the catalogue's yet (prepare_vertical()).
##
## The one way a seat's two spots are had, for a load, a relayout and a seat alike: RoomLayout, which reads the way records
## (fact way.vertical) on the map laid out. No stored copy of them is read (found_land.json kept one until 2026-12-03: a
## load took it, a relayout the records, and the two layouts differed).
static func resolve_vertical(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay,
		seating: Array[StringName]) -> Dictionary[StringName, Dictionary]:
	var ways: Dictionary[StringName, Dictionary] = {}
	var placed: Dictionary = {}
	for id: StringName in seating:
		ways[id] = vertical_ways(catalogue, overlay, layout.frames.spaces[id], placed, layout)
	return ways

## The way spots of prepare_vertical()'s `vertical` as one text, each space's ends to the bit, in id order: two such texts
## are equal where the spots are (the seat reads nothing else of a way: place_vertical()).
static func spots_text(vertical: Dictionary) -> String:
	var ways: Dictionary = vertical.get("ways", {})
	var ids: Array = ways.keys()
	ids.sort()
	var lines: PackedStringArray = []
	for id: Variant in ids:
		var exact := PackedFloat64Array()
		var ends: PackedStringArray = []
		for end: String in ["outside", "inside"]:
			var at: Array = ((ways[id] as Dictionary).get(end, {}) as Dictionary).get("at", [])
			if not at.is_empty():
				ends.append(end)
				exact.append(float(at[0]))
				exact.append(float(at[1]))
		lines.append("%s|%s|%s" % [id, ",".join(ends), exact.to_byte_array().hex_encode()])
	return "\n".join(lines)

## The ways seat_vertical() asks for, worked out ahead of it for `on` as it stands (the catalogue's layout where null),
## so that the frame which seats the spaces need not: {"key": what they were worked out for (prepared_key()), "seating":
## the spaces, "ways": vertical_ways() by space}. {} where there is no layout or Discovery mode is on, whose
## hidden exits the main thread configures for a map loaded only after its layout (MapExplorer.finish_load()).
##
## `on` may be a layout of this catalogue that is not its own yet: LayoutPipeline.relayout()'s, laid out on a worker
## while the main thread still draws the catalogue's own, and made the catalogue's by commit(), which seats with these
## ways (package 1.12c). Every question below is asked of it, never of catalogue.layout.
##
## Any thread, for a catalogue, an overlay and a layout that thread alone has (LayoutPipeline.load() calls it at its
## end, on the loader's thread, and commit() hands the result to seat_vertical()), once LayoutPipeline.warm() has run
## on the main thread: what vertical_ways() asks fills caches the main thread uses too, and those are kept by map
## behind locks (RoomWays' derived ways, RoomFacts' rooms climbed into, RoomSky's skies), while the RegExes and rule
## files are made by warm() beforehand and only read after (package 1.12b). With Discovery mode configured on, the
## catalogue's exits are the character's, which only the main thread may ask: {} then, as said.
static func prepare_vertical(catalogue: MapCatalogue, overlay: MapOverlay, on: MapLayout = null) -> Dictionary:
	var layout: MapLayout = on if on != null else catalogue.layout
	if layout == null or catalogue.discovery.enabled:
		return {}
	var seating: Array[StringName] = Storeys.vertical_seating(layout)
	return {"key": Storeys.prepared_key(layout, catalogue, overlay), "seating": seating,
		"ways": Storeys.resolve_vertical(layout, catalogue, overlay, seating)}

## What prepared ways were worked out for: the map, the overlay and this layout by instance, what the overlay says
## (a hash of its data, since an overlay edited in place keeps its instance and counts no change), the layout's
## counts of changes (the spaces applied or seated, the raised rooms, the land under the rooms), whether the
## miniatures' rooms are drawn in the frames round them.
static func prepared_key(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	return {"catalogue": catalogue.get_instance_id(), "overlay": overlay.get_instance_id() if overlay != null else 0,
		"said": overlay.data.hash() if overlay != null else 0,
		"layout": layout.get_instance_id(), "version": layout.version, "elevation_version": layout.elevation_version,
		"surface_version": layout.surface_version, "realised": layout.realised_any()}

## Whether prepare_vertical()'s `prepared` still stands for this layout, `catalogue` and `overlay`, seating
## `seating`: nothing it was worked out for has changed since, and Discovery mode is still off.
static func prepared_holds(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay, prepared: Dictionary, seating: Array[StringName]) -> bool:
	if catalogue.discovery.enabled or not prepared.has("key") or not prepared.has("ways"):
		return false
	return prepared["key"] == prepared_key(layout, catalogue, overlay) and prepared.get("seating", []) == seating

## Rebinds worker-prepared ways from a snapshot to the unchanged live overlay. The snapshot must be a
## copy of the live overlay (snapshot_of) that still says what the ways were worked out for: every
## group and every entry the same object, or the same thing where a write replaced it
## (OverlayCopies.said_same()). Ways worked out on the very overlay now drawn -- no copy between -- stand
## while its data still hashes to what the key holds (prepared_key()), which any write to it changes.
## All other key checks still apply at commit(), including Discovery. A changed snapshot cannot supply
## the live overlay's ways.
static func rebind_prepared(prepared: Dictionary, before: MapOverlay, after: MapOverlay) -> bool:
	if prepared.is_empty() or before == null or after == null or not prepared.get("key") is Dictionary:
		return false
	var key: Dictionary = prepared["key"]
	if int(key.get("overlay", 0)) != before.get_instance_id():
		return false
	if is_same(before, after):
		if int(key.get("said", 0)) != before.data.hash():
			return false
	elif not OverlayCopies.said_same(before, after) or not is_same(before.found, after.found) or before.seeding != after.seeding:
		return false
	key["overlay"] = after.get_instance_id()
	return true

## How many cells of a frame are free in a row out from the front room's side, `column` cells along it,
## up to `most`.
static func column_reach(layout: MapLayout, frame: StringName, front_cell: Vector3i, normal: Vector3i, tangent: Vector3i, column: int, most: int) -> int:
	var free: int = 0
	while free < most and layout.cell_free(frame, front_cell + normal * (free + 1) + tangent * column) \
			and layout.in_miniature(frame, front_cell + normal * (free + 1) + tangent * column):
		free += 1
	return free
