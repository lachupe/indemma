class_name MapMeasures
extends RefCounted

# The measures of the map report (tools/map_report.gd; each is defined in docs/current/testing-and-tools.md, "The map report", which
# this follows): what the laid-out geometry of a map still gets wrong, per area and in total, so
# that reshaping the map can be measured and one run diffed against the next. It has no scene, no
# renderer and no file. It reads a catalogue, the layout LayoutSpaces.apply_spaces() left on it and the
# overlay that was laid, and changes none of them. It is the seed of a later `geo verify`
# (docs/current/editor-and-map-edits.md, "From the shell: tools/geo.gd").
#
#   var report: Dictionary = MapMeasures.measure(catalogue, catalogue.layout, overlay, PackedStringArray(["the Shire"]))
#
# What it returns is plain data ready for JSON: cells as [x, y, z] in the room's own frame, rooms by
# map id with their overlay keys beside them, every list sorted, so that two runs diff line by line.
# Every item of a list carries `areas`, the area tags it is counted under.

## The schema of what measure() returns: 3 adds partial-cell town strips (FIX.66b).
## Schema 2 changed jumps and far rooms for R3 (2026-09-29).
const SCHEMA: int = 3
## What a room without an area tag is counted under, and how --area names such rooms.
const NO_AREA: String = "(no area)"
## The most cells a group of empty cells may have and still be a hole. A larger group is open
## ground: the unmapped middle of Eriador is two enclosed regions of about 7,000 and 11,000 cells.
const HOLE_MOST: int = 100
## The directions an exit is measured in. MMapper writes a few exits in no known direction.
const DIRECTIONS: Array[String] = ["west", "north", "east", "south", "up", "down"]
## The flags of an exit the explorer never walks, whatever is drawn (MapExplorer.can_animate()).
const SPECIAL_FLAGS: Array[String] = ["RANDOM", "SPECIAL", "FALL"]
## How far apart in cells, |dx| + |dy| + |dz|, the ends of a near jump are drawn at most, and those of
## a long one at least.
const NEAR_MOST: int = 3
const LONG_LEAST: int = 10
## The counts every report has, in totals and per area, in the order the text prints them. `dead` is
## -1 where the overlay cannot say (MapOverlay.dead_positions() missing).
const COUNTS: Array[String] = ["rooms", "jumps", "jump_exits", "jumps_one_way", "jumps_special",
	"unstackable_storeys", "unstackable_spaces", "unstackable_rooms", "far_rooms", "split_places", "split_spaces",
	"holes", "hole_cells", "vacated", "vacated_in_holes", "vacated_masses",
	"claimed_twice", "claimed_twice_rooms", "claimed_twice_under_footprints", "claimed_twice_footprints",
	"stale", "base_moved", "dead", "spaces", "instance_candidates", "unclaimed_strips"]
## A miniature larger than this many rooms of its own is a candidate for an instance (instance_candidates()).
const INSTANCE_ROOMS: int = 12
## A miniature under the ground of more than this many rooms of its own is a candidate for an instance: a heavy
## underground zone, not a cave of two rooms drawn in place beside its mouth (322 of the 407 underground miniatures
## of adra.xml have at most this many).
const UNDERGROUND_ROOMS: int = 6
## The kinds of a space that are under the ground.
const UNDERGROUND_KINDS: Array[String] = ["cave", "mine", "warren", "delving", "dungeon", "tunnel"]
## Why a cell is claimed twice.
const TWO_ROOMS: String = "two rooms"
const UNDER_FOOTPRINT: String = "a room under a footprint"
const TWO_FOOTPRINTS: String = "two footprints"

## Every measure of the map, for the rooms of `areas` (every room when empty): the counts in
## `totals` and per area in `by_area`, and the lists they count, each described in docs/current/testing-and-tools.md, "The map report".
## `overlay` may be null; then the dead positions are not measured.
static func measure(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay = null,
		areas: PackedStringArray = PackedStringArray()) -> Dictionary:
	var chosen: Dictionary[String, bool] = {}
	for name: String in areas:
		chosen[normal_area(name)] = true
	var area_of: Dictionary[String, String] = {}
	var known: Dictionary[String, bool] = {}
	for id: String in catalogue.rooms:
		area_of[id] = room_area(catalogue, id)
		known[normal_area(area_of[id])] = true
	var unknown: PackedStringArray = []
	for name: String in areas:
		if not known.has(normal_area(name)):
			unknown.append(name)
	var space_area: Dictionary[StringName, String] = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		space_area[id] = area_of_space(layout, id, area_of)
	var sections: Dictionary = {}
	sections["jumps"] = jumps(catalogue, layout, area_of)
	sections["unstackable"] = unstackable(layout, space_area)
	sections["far_rooms"] = far_rooms(catalogue, layout, area_of)
	sections["split_places"] = split_places(catalogue, layout, space_area)
	var empty: Dictionary = holes_and_vacated(catalogue, layout, area_of)
	sections["holes"] = empty["holes"]
	sections["vacated"] = empty["vacated"]
	sections["claimed_twice"] = claimed_twice(catalogue, layout, area_of, space_area)
	sections["unclaimed_strips"] = unclaimed_strips(catalogue, layout, area_of)
	sections["stale"] = stale_positions(catalogue, layout, area_of)
	sections["base_moved"] = stale_positions(catalogue, layout, area_of, layout.places.base_moved)
	sections["instance_candidates"] = instance_candidates(layout, space_area)
	var dead: Variant = dead_positions(catalogue, layout, overlay, area_of)
	sections["dead"] = dead if dead != null else []
	# The hand's space entries asking for a rules' space found.json does not hold: reported, not computed (TODO 2.22).
	var unheld: Array[String] = []
	if overlay != null and str(FoundLayer.check(overlay.found)["state"]) != "missing":
		unheld = SpaceRulesLoad.unheld_entries(overlay, SpaceRulesLoad.from_found(overlay.found, catalogue))
	var census: Array[Dictionary] = spaces_census(layout, space_area)
	for key: Variant in sections.keys():
		var section: Array = TypedRead.arr_of(sections[key])
		sections[key] = kept(section, chosen)
	census = kept(census, chosen)
	# The counts, in total and per area. An item counts once in the totals and once in each area it
	# touches that is asked for, so the areas can add up to more than the total.
	var totals: Dictionary = blank_counts()
	var by_area: Dictionary = {}
	for id: String in catalogue.rooms:
		if chosen.is_empty() or chosen.has(normal_area(area_of[id])):
			totals["rooms"] += 1
			add(by_area, [area_of[id]], chosen, "rooms", 1)
	for item: Dictionary in sections["jumps"]:
		var exits: int = TypedRead.arr(item, "exits").size()
		for pair: Array in [["jumps", 1], ["jump_exits", exits], ["jumps_one_way", 1 if item["one_way"] else 0],
				["jumps_special", 1 if item["special"] else 0]]:
			var count_key: String = TypedRead.text_of(pair[0])
			var amount: int = TypedRead.int_val(pair[1])
			totals[count_key] += amount
			add(by_area, TypedRead.arr(item, "areas"), chosen, count_key, amount)
	var stacked: Dictionary[String, bool] = {}
	for item: Dictionary in sections["unstackable"]:
		totals["unstackable_storeys"] += 1
		var room_count: int = TypedRead.arr(item, "rooms").size()
		totals["unstackable_rooms"] += room_count
		add(by_area, TypedRead.arr(item, "areas"), chosen, "unstackable_storeys", 1)
		add(by_area, TypedRead.arr(item, "areas"), chosen, "unstackable_rooms", room_count)
		if not stacked.has(str(item["space"])):
			stacked[str(item["space"])] = true
			totals["unstackable_spaces"] += 1
			add(by_area, TypedRead.arr(item, "areas"), chosen, "unstackable_spaces", 1)
	for pair: Array in [["far_rooms", "far_rooms"], ["split_places", "split_places"], ["holes", "holes"], ["vacated", "vacated"],
			["claimed_twice", "claimed_twice"], ["stale", "stale"], ["base_moved", "base_moved"], ["instance_candidates", "instance_candidates"],
			["unclaimed_strips", "unclaimed_strips"]]:
		var count_key: String = TypedRead.text_of(pair[1])
		for item: Dictionary in sections[pair[0]]:
			totals[count_key] += 1
			add(by_area, TypedRead.arr(item, "areas"), chosen, count_key, 1)
	for item: Dictionary in sections["split_places"]:
		var space_count: int = TypedRead.arr(item, "spaces").size()
		totals["split_spaces"] += space_count
		add(by_area, TypedRead.arr(item, "areas"), chosen, "split_spaces", space_count)
	for item: Dictionary in sections["holes"]:
		var hole_size: int = TypedRead.int_of(item, "size")
		totals["hole_cells"] += hole_size
		add(by_area, TypedRead.arr(item, "areas"), chosen, "hole_cells", hole_size)
	for item: Dictionary in sections["vacated"]:
		for pair: Array in [["vacated_in_holes", "in_hole"], ["vacated_masses", "mass"]]:
			if TypedRead.flag_of(item[pair[1]]):
				var count_key: String = TypedRead.text_of(pair[0])
				totals[count_key] += 1
				add(by_area, TypedRead.arr(item, "areas"), chosen, count_key, 1)
	for item: Dictionary in sections["claimed_twice"]:
		for pair: Array in [["claimed_twice_rooms", TWO_ROOMS], ["claimed_twice_under_footprints", UNDER_FOOTPRINT],
				["claimed_twice_footprints", TWO_FOOTPRINTS]]:
			if pair[1] in item["reasons"]:
				var count_key: String = TypedRead.text_of(pair[0])
				totals[count_key] += 1
				add(by_area, TypedRead.arr(item, "areas"), chosen, count_key, 1)
	if dead == null:
		totals["dead"] = -1
	else:
		for item: Dictionary in sections["dead"]:
			totals["dead"] += 1
			add(by_area, TypedRead.arr(item, "areas"), chosen, "dead", 1)
	for item: Dictionary in census:
		totals["spaces"] += 1
		add(by_area, TypedRead.arr(item, "areas"), chosen, "spaces", 1)
		for pair: Array in [["spaces_by_display", "display"], ["spaces_by_rule", "rule"], ["spaces_by_kind", "kind"]]:
			var count_key: String = TypedRead.text_of(pair[0])
			var item_key: String = TypedRead.text_of(pair[1])
			tally(TypedRead.dict_of(totals[count_key]), str(item[item_key]))
			for area: String in item["areas"]:
				if chosen.is_empty() or chosen.has(normal_area(area)):
					tally(TypedRead.dict_of(area_counts(by_area, area)[count_key]), str(item[item_key]))
	if dead == null:
		for area: String in by_area:
			by_area[area]["dead"] = -1
	totals["layout_warnings"] = layout.warnings.size()
	var warned: Array[String] = []
	# By the words, not a part of one: a space's id is its name's slug since FEAT.83 (`space:the-cellar`).
	var about: RegEx = RegEx.create_from_string("(?i)\\b(cells?|claim\\w*)\\b")
	for warning: String in layout.warnings:
		if about.search(warning) != null:
			warned.append(warning)
	totals["claimed_twice_warned"] = warned.size()
	var result: Dictionary = {"schema": SCHEMA, "areas": Array(areas), "unknown_areas": Array(unknown),
		"totals": totals, "by_area": by_area, "dead_measured": dead != null, "warnings": Array(layout.warnings),
		"claimed_twice_warnings": warned, "unheld": Array(unheld)}
	totals["unheld"] = unheld.size()
	for key: String in sections:
		result[key] = sections[key]
	return result

# --- Jumps -----------------------------------------------------------------------------------------

## CITY room sides facing the unused part of a cell with a shorter room in it
## (FIX.66b). Listed even where an authored wall is retained: the layout still has a gap.
static func unclaimed_strips(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var ids: Array[String] = []
	ids.assign(catalogue.rooms.keys())
	ids.sort()
	for id: String in ids:
		if layout.deathtrap(id) or catalogue.field(id, "terrain", "") != "CITY":
			continue
		for side: int in range(4):
			for gap: Vector2 in SideGaps.runs(layout, id, side):
				result.append({"room": id, "key": OverlayKeys.stable_key(catalogue, id), "frame": str(layout.frame_of(id)),
					"storey": layout.storey_of(id), "side": Grid.SIDES[side], "from": gap.x, "to": gap.y,
					"areas": [area_of[id]]})
	return result

## Every pair of rooms joined by an exit that jumps: an exit west, north, east or south whose target,
## in the same frame, does not stand across that side of the room (MapLayout.beside()) -- or, between
## rooms of two spaces drawn in one frame, a miniature and the frame round it (MapLayout.realise()), is
## not walked across it (MapLayout.adjacent(): a miniature's door, a way whose doors are drawn close) --
## or a way up or down whose target stands on the same level of the same frame, on the same band of it
## (GroundHeight.same_band(): not a miniature's loft over its hall, another storey of its own) and not across
## any side of it. Exits
## into and out of deathtraps, which are never drawn, and exits back into their own room are left out,
## and so are exits into another frame, which are the ways into and out of spaces, and the ways up and
## down between a river and the bridge the layout stood it under (MapLayout.under_bridge()). One item
## per pair, with the exits that jump.
static func jumps(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String]) -> Array[Dictionary]:
	var pairs: Dictionary[String, Dictionary] = {}
	for id: String in catalogue.rooms:
		if layout.deathtrap(id):
			continue
		var frame: StringName = layout.frame_of(id)
		var cell: Vector3i = layout.cell_of(id)
		var exits: Dictionary = catalogue.rooms[id]["exits"]
		for direction: String in exits:
			var side: int = Grid.SIDES.find(direction)
			if side < 0 and direction != "up" and direction != "down":
				continue
			var flags: Array = TypedRead.arr(TypedRead.dict_of(exits[direction]), "flags")
			for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
				if target == id or layout.deathtrap(target) or layout.frame_of(target) != frame:
					continue
				if side >= 0:
					if target in layout.beside(id, side) or RectIndex.stair_across(layout, id, target, side) \
							or (layout.space_of(id) != layout.space_of(target) and RectIndex.adjacent(layout, id, target, side)):
						continue
				elif layout.cell_of(target).z != cell.z or not layout.ground.same_band(id, target) or beside_any(layout, id, target) \
						or LayoutLand.under_bridge(layout, id) == target or LayoutLand.under_bridge(layout, target) == id:
					continue
				var low: String = id if int(id) < int(target) else target
				var high: String = target if low == id else id
				var key: String = low + ">" + high
				if not pairs.has(key):
					pairs[key] = {"rooms": [low, high], "exits": [], "special": false}
				TypedRead.arr(pairs[key], "exits").append("%s %s" % [id, direction])
				for flag: String in SPECIAL_FLAGS:
					if flag in flags:
						pairs[key]["special"] = true
	var found: Array[Dictionary] = []
	for key: String in pairs:
		var pair: Dictionary = pairs[key]
		var a: String = pair["rooms"][0]
		var b: String = pair["rooms"][1]
		# Two rooms of one space where its own layout has them (RectIndex.authored_cell()), in its frame, as before
		# R3: a miniature's rooms are drawn in the frame round it, and a jump between two of them is its own layout's.
		var one_space: bool = layout.space_of(a) == layout.space_of(b)
		var here: Vector3i = RectIndex.authored_cell(layout, a) if one_space else layout.cell_of(a)
		var there: Vector3i = RectIndex.authored_cell(layout, b) if one_space else layout.cell_of(b)
		var distance: int = manhattan(here, there)
		var kind: String = "long"
		if beside_any(layout, a, b):
			kind = "wrong side"
		elif there.z != here.z:
			kind = "other level"
		elif distance <= NEAR_MOST:
			kind = "near"
		elif distance < LONG_LEAST:
			kind = "far"
		var exits: Array = pair["exits"]
		exits.sort()
		found.append({"rooms": [a, b], "keys": [SpaceNesting.key_of(layout, a), SpaceNesting.key_of(layout, b)], "names": [room_name(catalogue, a), room_name(catalogue, b)],
			"frame": str(layout.space_of(a) if one_space else layout.frame_of(a)), "cells": [cell_json(here), cell_json(there)], "distance": distance, "kind": kind,
			"exits": exits, "one_way": not leads(catalogue, a, b) or not leads(catalogue, b, a), "special": pair["special"],
			"areas": distinct([area_of[a], area_of[b]])})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return by_rooms(TypedRead.arr(x, "rooms"), TypedRead.arr(y, "rooms")))
	return found

## Whether a step from `id` to `other`, rooms of two spaces drawn in one frame (a miniature and the frame
## round it, MapLayout.realise()), is walked across one of the sides of `id` (MapLayout.adjacent()): a
## miniature's door, or a way whose doors are drawn close together.
static func walked(layout: MapLayout, id: String, other: String) -> bool:
	if layout.space_of(id) == layout.space_of(other):
		return false
	for side: int in range(4):
		if RectIndex.adjacent(layout, id, other, side) or RectIndex.adjacent(layout, other, id, side):
			return true
	return false

## Whether `other` stands across any of the four sides of `id`, in its frame.
static func beside_any(layout: MapLayout, id: String, other: String) -> bool:
	for side: int in range(4):
		if other in layout.beside(id, side):
			return true
	return false

## Whether an exit of `from`, in any of the six directions, leads to `to`.
static func leads(catalogue: MapCatalogue, from: String, to: String) -> bool:
	for direction: String in DIRECTIONS:
		if to in ExitRule.of_room(catalogue.rooms, from, direction):
			return true
	return false

# --- Storeys a space could not stack -----------------------------------------------------------------

## Every storey the local layout of a space kept where MMapper drew it instead of stacking it
## (MapLayout.lay_out(), the space record's `fallbacks`), with its rooms and why.
static func unstackable(layout: MapLayout, space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		for fallback: Dictionary in record.get("fallbacks", []):
			found.append({"space": str(id), "name": str(record.get("name", "")), "rooms": sorted_ids(TypedRead.arr(fallback, "rooms")),
				"reason": str(fallback.get("reason", "")), "areas": [space_area[id]]})
	return found

# --- Rooms far from all their neighbours ------------------------------------------------------------

## Every room joined by an exit, either way, to at least one room of its own frame, none of which
## stands next to it: across one of its sides (MapLayout.beside()) or straight over or under it
## (above(), below()). Deathtraps are left out, as rooms and as neighbours.
static func far_rooms(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String]) -> Array[Dictionary]:
	var incoming: Dictionary[String, Array] = {}
	for id: String in catalogue.rooms:
		for direction: String in DIRECTIONS:
			for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
				if not incoming.has(target):
					incoming[target] = []
				(incoming[target] as Array).append(id)
	var found: Array[Dictionary] = []
	for id: String in catalogue.rooms:
		if layout.deathtrap(id):
			continue
		var frame: StringName = layout.frame_of(id)
		var joined: Array[String] = []
		var candidates: Array = []
		for direction: String in DIRECTIONS:
			candidates.append_array(ExitRule.of_room(catalogue.rooms, id, direction))
		candidates.append_array(TypedRead.arr_of(incoming.get(id, [])))
		for other: Variant in candidates:
			var room: String = str(other)
			if room != id and not room in joined and not layout.deathtrap(room) and layout.frame_of(room) == frame:
				joined.append(room)
		if joined.is_empty():
			continue
		var next_to: bool = false
		for room: String in joined:
			if beside_any(layout, id, room) or room in RectIndex.above(layout, id) or room in RectIndex.below(layout, id) \
					or RectIndex.stands_over(layout, id, room) or walked(layout, id, room):
				next_to = true
				break
		if next_to:
			continue
		var cell: Vector3i = layout.cell_of(id)
		var nearest: int = 1 << 30
		for room: String in joined:
			nearest = mini(nearest, manhattan(cell, layout.cell_of(room)))
		found.append({"room": id, "key": SpaceNesting.key_of(layout, id), "name": room_name(catalogue, id), "frame": str(frame),
			"cell": cell_json(cell), "joined": sorted_ids(joined), "nearest": nearest, "areas": [area_of[id]]})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return by_rooms([x["room"]], [y["room"]]))
	return found

# --- Split places ------------------------------------------------------------------------------------

## Every name that two or more spaces of one area share, the area being the one most of each space's
## own rooms carry: the same place drawn in pieces, or places a hand should tell apart. With the exits
## between the pieces' rooms, and whether one piece is nested in another.
static func split_places(catalogue: MapCatalogue, layout: MapLayout, space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var groups: Dictionary[String, Array] = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var name: String = str(layout.space(id).get("name", "")).strip_edges()
		if name.is_empty():
			continue
		var key: String = space_area[id] + "\n" + name.to_lower()
		if not groups.has(key):
			groups[key] = []
		(groups[key] as Array).append(id)
	var keys: Array = groups.keys()
	keys.sort()
	var found: Array[Dictionary] = []
	for key: Variant in keys:
		var ids: Array = groups[key]
		if ids.size() < 2:
			continue
		var owner: Dictionary[String, StringName] = {}
		var rooms: int = 0
		for id: StringName in ids:
			for room: String in SpaceNesting.members_of(layout, id):
				owner[room] = id
				rooms += 1
		var joined: int = 0
		for room: String in owner:
			for direction: String in DIRECTIONS:
				for target: String in ExitRule.of_room(catalogue.rooms, room, direction):
					if owner.has(target) and owner[target] != owner[room]:
						joined += 1
		var nested: bool = false
		for id: StringName in ids:
			nested = nested or layout.parent_of(id) in ids
		var names: PackedStringArray = []
		for id: StringName in ids:
			names.append(str(id))
		var first: StringName = ids[0]
		found.append({"name": str(layout.space(first).get("name", "")), "area": space_area[ids[0]], "spaces": Array(names),
			"rooms": rooms, "joined": joined, "nested": nested, "areas": [space_area[ids[0]]]})
	return found

# --- Holes and vacated cells -------------------------------------------------------------------------

## The empty cells of the world frame. A cell is filled where a room of the world stands in it (a
## sized room in every cell it covers), a footprint of a space claims it, or the model at a portal's
## other way in stands in it; every other cell is empty.
##
##   holes    every group of at most HOLE_MOST empty cells of one level, joined through their sides,
##            that is closed on all four sides of every cell by filled cells or by the group itself
##   vacated  every empty cell that is the MMapper cell of a room now standing elsewhere: in a space,
##            or moved in the world by a hand or a rule; whether it lies in a hole, and whether the
##            layout draws it as a closed building mass (MapLayout.holes())
static func holes_and_vacated(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String]) -> Dictionary:
	var filled: Dictionary[Vector3i, bool] = {}
	var world: Array[String] = []
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD:
			continue
		world.append(id)
		for cell: Vector3i in RoomPositions.covered_cells(layout, id):
			filled[cell] = true
	for cell: Vector3i in SpaceNesting.footprints(layout, MapLayout.WORLD):
		filled[cell] = true
	for id: String in world:
		var doors: Dictionary = layout.side_doors_of(id)
		for side: Variant in doors:
			var door: Dictionary = doors[side]
			if not TypedRead.flag(door, "inside", true) and layout.parent_of(StringName(str(door.get("space", "")))) == MapLayout.WORLD:
				var door_cell: Vector3i = door["cell"]
				filled[door_cell] = true
	# Every empty cell beside a filled one starts a search through the empty cells joined to it. A search
	# that grows past HOLE_MOST cells, or reaches a cell an earlier one found open, is open ground, and
	# so is every cell it went through.
	var open: Dictionary[Vector3i, bool] = {}
	var in_hole: Dictionary[Vector3i, bool] = {}
	var holes: Array[Dictionary] = []
	for start: Vector3i in filled:
		for side: int in range(4):
			var seed: Vector3i = start + Grid.OFFSETS[side]
			if filled.has(seed) or open.has(seed) or in_hole.has(seed):
				continue
			var group: Array[Vector3i] = [seed]
			var seen: Dictionary[Vector3i, bool] = {seed: true}
			var escaped: bool = false
			var head: int = 0
			while head < group.size() and not escaped:
				var cell: Vector3i = group[head]
				head += 1
				for step: int in range(4):
					var next: Vector3i = cell + Grid.OFFSETS[step]
					if filled.has(next) or seen.has(next):
						continue
					if open.has(next) or group.size() >= HOLE_MOST:
						escaped = true
						break
					seen[next] = true
					group.append(next)
			if escaped:
				for cell: Vector3i in group:
					open[cell] = true
				continue
			group.sort()
			var around: Dictionary[String, int] = {}
			for cell: Vector3i in group:
				in_hole[cell] = true
				for step: int in range(4):
					for room: Variant in layout.rooms_at(MapLayout.WORLD, cell + Grid.OFFSETS[step]):
						around[area_of[str(room)]] = around.get(area_of[str(room)], 0) + 1
			var low: Vector3i = group[0]
			var high: Vector3i = group[0]
			var cells: Array = []
			for cell: Vector3i in group:
				low = low.min(cell)
				high = high.max(cell)
				cells.append(cell_json(cell))
			holes.append({"level": low.z, "size": group.size(), "box": [cell_json(low), cell_json(high)], "cells": cells,
				"areas": [LayoutPlacement.most_common(around) if not around.is_empty() else NO_AREA]})
	holes.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var x_cells: Array = x["cells"]
		var y_cells: Array = y["cells"]
		return cell_before(TypedRead.arr_of(x_cells[0]), TypedRead.arr_of(y_cells[0])))
	var masses: Dictionary[Vector3i, bool] = {}
	for cell: Vector3i in SpaceNesting.holes(layout, MapLayout.WORLD):
		masses[cell] = true
	var left: Dictionary[Vector3i, Dictionary] = {}
	for id: String in catalogue.rooms:
		# The space that holds it: a miniature's rooms are drawn in the frame round it (MapLayout.realise()).
		var frame: StringName = layout.space_of(id)
		var by: String = "space"
		if frame == MapLayout.WORLD:
			if layout.cell_of(id) == layout.mmapper_cell(id):
				continue
			by = "moved"
		var cell: Vector3i = layout.mmapper_cell(id)
		if filled.has(cell):
			continue
		if not left.has(cell):
			left[cell] = {"rooms": [], "by": [], "spaces": []}
		var entry: Dictionary = left[cell]
		TypedRead.arr(entry, "rooms").append(id)
		if not by in entry["by"]:
			TypedRead.arr(entry, "by").append(by)
		if by == "space" and not str(frame) in entry["spaces"]:
			TypedRead.arr(entry, "spaces").append(str(frame))
	var cells_left: Array = left.keys()
	cells_left.sort()
	var vacated: Array[Dictionary] = []
	for cell: Vector3i in cells_left:
		var entry: Dictionary = left[cell]
		var areas: Array[String] = []
		for room: String in entry["rooms"]:
			areas.append(area_of[room])
		TypedRead.arr(entry, "by").sort()
		TypedRead.arr(entry, "spaces").sort()
		vacated.append({"cell": cell_json(cell), "rooms": sorted_ids(TypedRead.arr(entry, "rooms")), "by": entry["by"], "spaces": entry["spaces"],
			"in_hole": in_hole.has(cell), "mass": masses.has(cell), "areas": distinct(areas)})
	return {"holes": holes, "vacated": vacated}

# --- Cells claimed twice -----------------------------------------------------------------------------

## Every cell of a frame claimed by more than one thing: two rooms standing in it (a sized room in every
## cell it covers; a river under its bridge does not claim the bridge's cell, claimants()), a room
## standing under a footprint, or two footprints over it. The footprints are
## worked out again from each space's record as MapLayout.place() claims them, since the layout keeps
## only the last space to claim a cell; `claimed_by` is that one.
static func claimed_twice(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String],
		space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	for id: String in catalogue.rooms:
		var frame: StringName = layout.frame_of(id)
		for cell: Vector3i in RoomPositions.covered_cells(layout, id):
			var there: Array = claimants(layout, frame, cell)
			# Rooms whose rectangles share the cell side by side, or a loft over its hall, do not stand in one
			# another: the rooms of a miniature are rectangles of the frame round it (MapLayout.realise()).
			# Nor do two rooms of one cell each that a layer placed off the grid (Pandora's leaning columns: a room half
			# a cell along is entered in both cells its rectangle touches): they count only where their rectangles
			# overlap, as every other pair. Until 2026-10-08 the last branch had no such test, and Moria's 148 cells
			# were pairs standing side by side or corner to corner.
			if there.size() >= 2:
				# A room of a miniature over a room of the frame is that room under the miniature's footprint, said
				# once, below.
				there = there.filter(func(room: Variant) -> bool: return str(room) == id \
					or (RectIndex.overlaps(layout, id, str(room)) and not RectIndex.stands_inside(layout, id, str(room))
						and layout.realised(id) == layout.realised(str(room))) \
					or (not layout.realised(id) and not layout.realised(str(room)) and layout.dims_of(id).is_equal_approx(Vector2.ONE)
						and layout.dims_of(str(room)).is_equal_approx(Vector2.ONE) and RectIndex.overlaps(layout, id, str(room))))
			if there.size() >= 2:
				var entry: Dictionary = claim_entry(found, frame, cell)
				entry["reasons"][TWO_ROOMS] = true
				for room: Variant in there:
					entry["rooms"][str(room)] = true
	var over: Dictionary[String, Dictionary] = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		for cell: Vector3i in claimed_cells(layout, record):
			var entry: Dictionary = claim_entry(over, StringName(str(record.get("parent", MapLayout.WORLD))), cell)
			entry["spaces"][str(id)] = true
	var frames: Array[StringName] = [MapLayout.WORLD]
	frames.append_array(SpaceNesting.space_ids(layout))
	for frame: StringName in frames:
		var claims: Dictionary = SpaceNesting.footprints(layout, frame)
		for cell: Vector3i in claims:
			var claimed: Dictionary = claim_entry(over, frame, cell)
			claimed["spaces"][str(claims[cell])] = true
	for key: String in over:
		var claim: Dictionary = over[key]
		var frame: StringName = claim["frame"]
		var cell: Vector3i = claim["cell"]
		# Not the rooms of the spaces whose footprint it is, nor of those nested in them: a miniature's rooms
		# stand on its footprint (MapLayout.realise()).
		var there: Array = layout.rooms_at(frame, cell).filter(func(room: Variant) -> bool:
			for space: Variant in claim["spaces"]:
				if SpaceNesting.within(layout, layout.space_of(str(room)), StringName(str(space))):
					return false
			return true)
		var claim_spaces: Dictionary = claim["spaces"]
		if there.is_empty() and claim_spaces.size() < 2:
			continue
		var entry: Dictionary = claim_entry(found, frame, cell)
		var entry_spaces: Dictionary = entry["spaces"]
		entry_spaces.merge(claim_spaces)
		if claim_spaces.size() >= 2:
			entry["reasons"][TWO_FOOTPRINTS] = true
		if not there.is_empty():
			entry["reasons"][UNDER_FOOTPRINT] = true
			for room: Variant in there:
				entry["rooms"][str(room)] = true
	var result: Array[Dictionary] = []
	for key: String in found:
		var entry: Dictionary = found[key]
		var frame: StringName = entry["frame"]
		var cell: Vector3i = entry["cell"]
		var rooms: Array = sorted_ids(TypedRead.dict(entry, "rooms").keys())
		var spaces: Array = TypedRead.dict(entry, "spaces").keys()
		spaces.sort()
		var reasons: Array = TypedRead.dict(entry, "reasons").keys()
		reasons.sort()
		var areas: Array[String] = []
		for room: String in rooms:
			areas.append(area_of[room])
		if areas.is_empty():
			for space: Variant in spaces:
				areas.append(space_area.get(StringName(str(space)), NO_AREA))
		var claimed_by: Variant = SpaceNesting.footprints(layout, frame).get(cell)
		result.append({"frame": str(frame), "cell": cell_json(cell), "reasons": reasons, "rooms": rooms, "spaces": spaces,
			"claimed_by": str(claimed_by) if claimed_by != null else "", "areas": distinct(areas)})
	result.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return cell_before(TypedRead.arr(x, "cell"), TypedRead.arr(y, "cell")) if x["frame"] == y["frame"] else str(x["frame"]) < str(y["frame"]))
	return result

## The cells of its parent frame a space's footprint claims, as MapLayout.place() claims them: those
## whose middles the footprint holds, on its anchor's level, or the cells of its own rooms where it
## stands in them (place_in_own_cells()). None for a space standing inside its anchor room, over or
## under it, or with no anchor.
static func claimed_cells(layout: MapLayout, record: Dictionary) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	var anchor: String = SpaceEntries.front_room(record)
	if anchor.is_empty() or not SpaceEntries.front_stair(record).is_empty() or TypedRead.flag(record, "inside"):
		return cells
	if record.get("cells") is Array:
		cells.assign(TypedRead.arr(record, "cells"))
		return cells
	# The front Portal's rectangle as MapLayout.place() fitted it (LayoutPlacement.put_fit()), in the frame it stands in.
	var fit: Dictionary = record.get("front_fit", {})
	var anchor_cell: Vector3i = RectIndex.authored_cell(layout, anchor)
	var centre: Vector2 = fit.get("at", Vector2.ZERO)
	var fit_size: Vector2 = fit.get("size", Vector2.ZERO)
	var half: Vector2 = fit_size * 0.5
	for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
		for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
			cells.append(Vector3i(x, y, anchor_cell.z))
	return cells

## The rooms standing in a cell of a frame that claim it: all of them but a river or a bank the
## layout put under its bridge (MapLayout.place_under_bridges()), which stands in its bridge's cell
## under the deck by design.
static func claimants(layout: MapLayout, frame: StringName, cell: Vector3i) -> Array:
	var there: Array = layout.rooms_at(frame, cell)
	if there.size() < 2:
		return there
	var claiming: Array = []
	for room: Variant in there:
		var bridge: String = LayoutLand.under_bridge(layout, str(room))
		if bridge.is_empty() or not bridge in there:
			claiming.append(room)
	return claiming

static func claim_entry(found: Dictionary[String, Dictionary], frame: StringName, cell: Vector3i) -> Dictionary:
	var key: String = "%s|%s" % [frame, cell]
	if not found.has(key):
		found[key] = {"frame": frame, "cell": cell, "rooms": {}, "spaces": {}, "reasons": {}}
	return found[key]

# --- Stale and dead positions ------------------------------------------------------------------------

## The hand's positions the layout did not apply (MapLayout.places.stale), with its reasons; or, given
## MapLayout.base_moved as `entries`, those it applied over a base that moved since the hand was made (TODO 2.22).
static func stale_positions(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String], entries: Variant = null) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in (entries if entries is Array else layout.places.stale):
		var id: String = str(entry.get("room", ""))
		# Since the stable keys, `reason` is a code (frame_rejected, frame_undefined, room_not_in_frame,
		# moved_by_map) and the layout's prose, with the frame and the cells, is in `text`.
		found.append({"room": id, "key": SpaceNesting.key_of(layout, id) if catalogue.rooms.has(id) else id,
			"name": room_name(catalogue, id), "reason": str(entry.get("reason", "")), "frame": str(entry.get("frame", "")),
			"text": str(entry.get("text", "")), "areas": [area_of.get(id, NO_AREA)]})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return str(x["reason"]) < str(y["reason"]) if x["room"] == y["room"] else by_rooms([x["room"]], [y["room"]]))
	return found

## The hand's positions that name what no longer exists, as MapOverlay.dead_positions(layout) gives
## them (an array of entries, or a dictionary of them by room), each with its room where one can be
## told and its reason; null where the overlay has no such method, there is no overlay or the method
## answers nothing, so that "not measured" is never read as none.
static func dead_positions(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay, area_of: Dictionary[String, String]) -> Variant:
	if overlay == null or not overlay.has_method("dead_positions"):
		return null
	var given: Variant = overlay.call("dead_positions", layout)
	return dead_items(catalogue, layout, given, area_of) if given != null else null

## What MapOverlay.dead_positions() answered, as the report lists it: each entry, a dictionary or a
## line of text, with its room by map id where one can be told from its `room`, `key` or `id` (a
## dictionary's key otherwise), its overlay key, its reason and the whole entry as `detail`.
static func dead_items(catalogue: MapCatalogue, layout: MapLayout, given: Variant, area_of: Dictionary[String, String]) -> Array[Dictionary]:
	var entries: Array = []
	if given is Dictionary:
		var given_map: Dictionary = given
		for key: Variant in given_map:
			var value: Variant = given_map[key]
			var entry: Dictionary = {"reason": str(value)}
			if value is Dictionary:
				var value_map: Dictionary = value
				entry = value_map.duplicate()
			if not entry.has("room") and not entry.has("key"):
				entry["room"] = str(key)
			entries.append(entry)
	elif given is Array:
		entries = given
	var found: Array[Dictionary] = []
	for value: Variant in entries:
		var entry: Dictionary = value if value is Dictionary else {"reason": str(value)}
		var named: String = str(entry.get("room", entry.get("key", entry.get("id", ""))))
		var id: String = named
		if not catalogue.rooms.has(id):
			id = SpaceNesting.resolve_key(layout, named)
		found.append({"room": id, "key": SpaceNesting.key_of(layout, id) if catalogue.rooms.has(id) else named,
			"name": room_name(catalogue, id), "reason": str(entry.get("reason", "")),
			"detail": JSON.stringify(entry, "", true), "areas": [area_of.get(id, NO_AREA)]})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return str(x["detail"]) < str(y["detail"]) if x["key"] == y["key"] else str(x["key"]) < str(y["key"]))
	return found

# --- The spaces --------------------------------------------------------------------------------------

## Every space laid out, with how it is drawn, the rule that found it ("hand" for a hand's own) and its
## kind, counted under its area.
static func spaces_census(layout: MapLayout, space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		found.append({"space": str(id), "display": str(record.get("display", "")), "rule": SpaceNesting.record_rule(record),
			"kind": str(record.get("kind", record.get("icon", ""))), "areas": [space_area[id]]})
	return found

## The miniatures the user's rule would make instances (docs/current/map-layout.md, "Frames and local spaces": "bigger cities, bigger
## zones, or heavy underground zones. All should be instances"): each miniature with more than INSTANCE_ROOMS rooms of
## its own, more than one space nested in it, or under the ground with more than UNDERGROUND_ROOMS rooms
## (MapLayout.delving(), UNDERGROUND_KINDS, or most of its rooms tunnels and caverns), with its name, its rooms and why. A report, not a change: `sdraw instance`
## makes one an instance, and nothing is changed by the report itself.
static func instance_candidates(layout: MapLayout, space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var nested: Dictionary[StringName, int] = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var parent: StringName = layout.parent_of(id)
		if parent != MapLayout.WORLD:
			nested[parent] = nested.get(parent, 0) + 1
	var found: Array[Dictionary] = []
	for id: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "miniature":
			continue
		var rooms: int = TypedRead.arr(record, "members").size()
		var why: Array[String] = []
		if rooms > INSTANCE_ROOMS:
			why.append("%d rooms" % rooms)
		if nested.get(id, 0) > 1:
			why.append("%d spaces inside" % nested[id])
		if rooms > UNDERGROUND_ROOMS and (RectIndex.delving(record) or str(record.get("kind", "")) in UNDERGROUND_KINDS
				or str(record.get("terrain", "")) in ["TUNNEL", "CAVERN"]):
			why.append("underground (%s, %d rooms)" % [str(record.get("kind", record.get("terrain", ""))), rooms])
		if why.is_empty():
			continue
		found.append({"space": str(id), "name": str(record.get("name", id)), "rooms": rooms, "nested": nested.get(id, 0), "why": why,
			"origin": str(record.get("origin", "")), "areas": [space_area[id]]})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return TypedRead.int_of(a, "rooms") > TypedRead.int_of(b, "rooms") or (a["rooms"] == b["rooms"] and str(a["space"]) < str(b["space"])))
	return found

# --- Areas and small helpers -------------------------------------------------------------------------

## A room's area tag as MMapper wrote it, or NO_AREA.
static func room_area(catalogue: MapCatalogue, id: String) -> String:
	var area: String = catalogue.field(id, "area", "").strip_edges()
	return area if not area.is_empty() else NO_AREA

## An area's name as --area compares it: without case, spaces round it or a leading "the".
static func normal_area(name: String) -> String:
	var normal: String = name.strip_edges().to_lower()
	return normal.substr(4) if normal.begins_with("the ") else normal

## The area most of a space's own rooms carry, NO_AREA where none carries one.
static func area_of_space(layout: MapLayout, id: StringName, area_of: Dictionary[String, String]) -> String:
	var counts: Dictionary[String, int] = {}
	for room: String in SpaceNesting.members_of(layout, id):
		var area: String = area_of.get(room, NO_AREA)
		if area != NO_AREA:
			counts[area] = counts.get(area, 0) + 1
	return LayoutPlacement.most_common(counts) if not counts.is_empty() else NO_AREA

## The items touching an area asked for, all of them where none is.
static func kept(items: Array, chosen: Dictionary[String, bool]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in items:
		var wanted: bool = chosen.is_empty()
		for area: String in item["areas"]:
			wanted = wanted or chosen.has(normal_area(area))
		if wanted:
			result.append(item)
	return result

static func blank_counts() -> Dictionary:
	var counts: Dictionary = {}
	for key: String in COUNTS:
		counts[key] = 0
	counts["spaces_by_display"] = {}
	counts["spaces_by_rule"] = {}
	counts["spaces_by_kind"] = {}
	return counts

static func area_counts(by_area: Dictionary, area: String) -> Dictionary:
	if not by_area.has(area):
		by_area[area] = blank_counts()
	return by_area[area]

## Adds `amount` to the count `key` of every area of `areas` that is asked for.
static func add(by_area: Dictionary, areas: Array, chosen: Dictionary[String, bool], key: String, amount: int) -> void:
	for area: Variant in areas:
		if chosen.is_empty() or chosen.has(normal_area(str(area))):
			area_counts(by_area, str(area))[key] += amount

static func tally(counts: Dictionary, key: String) -> void:
	counts[key] = TypedRead.int_of(counts, key) + 1

static func distinct(values: Array) -> Array[String]:
	var result: Array[String] = []
	for value: Variant in values:
		if not str(value) in result:
			result.append(str(value))
	result.sort()
	return result

## Map ids sorted as numbers, as strings.
static func sorted_ids(ids: Array) -> Array[String]:
	var result: Array[String] = []
	for id: Variant in ids:
		result.append(str(id))
	result.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b) if a.is_valid_int() and b.is_valid_int() else a < b)
	return result

## Whether one list of map ids comes before another, room by room as numbers.
static func by_rooms(a: Array, b: Array) -> bool:
	for index: int in range(mini(a.size(), b.size())):
		if str(a[index]) != str(b[index]):
			return int(str(a[index])) < int(str(b[index]))
	return a.size() < b.size()

## Whether one cell, as [x, y, z], comes before another: by level, then west to east, then south to north.
static func cell_before(a: Array, b: Array) -> bool:
	for axis: int in [2, 0, 1]:
		if TypedRead.int_val(a[axis]) != TypedRead.int_val(b[axis]):
			return TypedRead.int_val(a[axis]) < TypedRead.int_val(b[axis])
	return false

static func manhattan(a: Vector3i, b: Vector3i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y) + absi(a.z - b.z)

static func cell_json(cell: Vector3i) -> Array:
	return [cell.x, cell.y, cell.z]

static func room_name(catalogue: MapCatalogue, id: String) -> String:
	return str(catalogue.rooms[id].get("name", "")) if catalogue.rooms.has(id) else ""
