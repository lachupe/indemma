class_name MapMeasures
extends RefCounted


const SCHEMA: int = 3
const NO_AREA: String = "(no area)"
const HOLE_MOST: int = 100
const DIRECTIONS: Array[String] = ["west", "north", "east", "south", "up", "down"]
const SPECIAL_FLAGS: Array[String] = ["RANDOM", "SPECIAL", "FALL"]
const NEAR_MOST: int = 3
const LONG_LEAST: int = 10
const COUNTS: Array[String] = ["rooms", "jumps", "jump_exits", "jumps_one_way", "jumps_special",
	"unstackable_storeys", "unstackable_spaces", "unstackable_rooms", "far_rooms", "split_places", "split_spaces",
	"holes", "hole_cells", "vacated", "vacated_in_holes", "vacated_masses",
	"claimed_twice", "claimed_twice_rooms", "claimed_twice_under_footprints", "claimed_twice_footprints",
	"stale", "base_moved", "dead", "spaces", "instance_candidates", "unclaimed_strips"]
const INSTANCE_ROOMS: int = 12
const UNDERGROUND_ROOMS: int = 6
const UNDERGROUND_KINDS: Array[String] = ["cave", "mine", "warren", "delving", "dungeon", "tunnel"]
const TWO_ROOMS: String = "two rooms"
const UNDER_FOOTPRINT: String = "a room under a footprint"
const TWO_FOOTPRINTS: String = "two footprints"

static func measure(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay = null,
		areas: PackedStringArray = PackedStringArray()) -> Dictionary:
	var chosen: Dictionary[String, bool] = {}
	for name: String in areas:
		chosen[normal_area(name)] = true
	var area_of: Dictionary[String, String] = {}
	var known: Dictionary[String, bool] = {}
	for id: String in catalogue.room_table.ids():
		area_of[id] = room_area(catalogue, id)
		known[normal_area(area_of[id])] = true
	var unknown: PackedStringArray = []
	for name: String in areas:
		if not known.has(normal_area(name)):
			unknown.append(name)
	var space_area: Dictionary[StringName, String] = {}
	for id: StringName in SpaceRead.space_ids(layout):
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
	var unheld: Array[String] = []
	if overlay != null and str(FoundLayer.check(overlay.found)["state"]) != "missing":
		unheld = SpaceRulesLoad.unheld_entries(overlay, SpaceRulesLoad.from_found(overlay.found, catalogue))
	var census: Array[Dictionary] = spaces_census(layout, space_area)
	for key: Variant in sections.keys():
		var section: Array = TypedRead.arr_of(sections[key])
		sections[key] = kept(section, chosen)
	census = kept(census, chosen)
	var totals: Dictionary = blank_counts()
	var by_area: Dictionary = {}
	for id: String in catalogue.room_table.ids():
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


static func unclaimed_strips(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var ids: Array[String] = []
	ids.assign(catalogue.room_table.ids())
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

static func jumps(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String]) -> Array[Dictionary]:
	var pairs: Dictionary[String, Dictionary] = {}
	for id: String in catalogue.room_table.ids():
		if layout.deathtrap(id):
			continue
		var frame: StringName = layout.frame_of(id)
		var cell: Vector3i = layout.cell_of(id)
		var exits: Dictionary = catalogue.room_table.exits(id)
		for direction: String in exits:
			var side: int = Grid.SIDES.find(direction)
			if side < 0 and direction != "up" and direction != "down":
				continue
			var flags: Array = TypedRead.arr(TypedRead.dict_of(exits[direction]), "flags")
			for target: String in catalogue.room_table.leads(id, direction):
				if target == id or layout.deathtrap(target) or layout.frame_of(target) != frame:
					continue
				if side >= 0:
					if target in layout.beside(id, side) or RectIndex.stair_across(layout, id, target, side) \
							or (layout.space_of(id) != layout.space_of(target) and RectIndex.adjacent(layout, id, target, side)):
						continue
				elif layout.cell_of(target).z != cell.z or not layout.ground.same_band(id, target) or beside_any(layout, id, target) \
						or LandRead.under_bridge(layout, id) == target or LandRead.under_bridge(layout, target) == id:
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
		found.append({"rooms": [a, b], "keys": [SpaceRead.key_of(layout, a), SpaceRead.key_of(layout, b)], "names": [room_name(catalogue, a), room_name(catalogue, b)],
			"frame": str(layout.space_of(a) if one_space else layout.frame_of(a)), "cells": [cell_json(here), cell_json(there)], "distance": distance, "kind": kind,
			"exits": exits, "one_way": not leads(catalogue, a, b) or not leads(catalogue, b, a), "special": pair["special"],
			"areas": distinct([area_of[a], area_of[b]])})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return by_rooms(TypedRead.arr(x, "rooms"), TypedRead.arr(y, "rooms")))
	return found

static func walked(layout: MapLayout, id: String, other: String) -> bool:
	if layout.space_of(id) == layout.space_of(other):
		return false
	for side: int in range(4):
		if RectIndex.adjacent(layout, id, other, side) or RectIndex.adjacent(layout, other, id, side):
			return true
	return false

static func beside_any(layout: MapLayout, id: String, other: String) -> bool:
	for side: int in range(4):
		if other in layout.beside(id, side):
			return true
	return false

static func leads(catalogue: MapCatalogue, from: String, to: String) -> bool:
	for direction: String in DIRECTIONS:
		if to in catalogue.room_table.leads(from, direction):
			return true
	return false


static func unstackable(layout: MapLayout, space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		for fallback: Dictionary in record.get("fallbacks", []):
			found.append({"space": str(id), "name": str(record.get("name", "")), "rooms": sorted_ids(TypedRead.arr(fallback, "rooms")),
				"reason": str(fallback.get("reason", "")), "areas": [space_area[id]]})
	return found


static func far_rooms(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String]) -> Array[Dictionary]:
	var incoming: Dictionary[String, Array] = {}
	for id: String in catalogue.room_table.ids():
		for direction: String in DIRECTIONS:
			for target: String in catalogue.room_table.leads(id, direction):
				if not incoming.has(target):
					incoming[target] = []
				(incoming[target] as Array).append(id)
	var found: Array[Dictionary] = []
	for id: String in catalogue.room_table.ids():
		if layout.deathtrap(id):
			continue
		var frame: StringName = layout.frame_of(id)
		var joined: Array[String] = []
		var candidates: Array = []
		for direction: String in DIRECTIONS:
			candidates.append_array(catalogue.room_table.leads(id, direction))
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
		found.append({"room": id, "key": SpaceRead.key_of(layout, id), "name": room_name(catalogue, id), "frame": str(frame),
			"cell": cell_json(cell), "joined": sorted_ids(joined), "nearest": nearest, "areas": [area_of[id]]})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return by_rooms([x["room"]], [y["room"]]))
	return found


static func split_places(catalogue: MapCatalogue, layout: MapLayout, space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var groups: Dictionary[String, Array] = {}
	for id: StringName in SpaceRead.space_ids(layout):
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
			for room: String in SpaceRead.members_of(layout, id):
				owner[room] = id
				rooms += 1
		var joined: int = 0
		for room: String in owner:
			for direction: String in DIRECTIONS:
				for target: String in catalogue.room_table.leads(room, direction):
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


static func holes_and_vacated(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String]) -> Dictionary:
	var filled: Dictionary[Vector3i, bool] = {}
	var world: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if layout.frame_of(id) != MapLayout.WORLD:
			continue
		world.append(id)
		for cell: Vector3i in RoomPositions.covered_cells(layout, id):
			filled[cell] = true
	for cell: Vector3i in SpaceRead.footprints(layout, MapLayout.WORLD):
		filled[cell] = true
	for id: String in world:
		var doors: Dictionary = layout.side_doors_of(id)
		for side: Variant in doors:
			var door: Dictionary = doors[side]
			if not TypedRead.flag(door, "inside", true) and layout.parent_of(StringName(str(door.get("space", "")))) == MapLayout.WORLD:
				var door_cell: Vector3i = door["cell"]
				filled[door_cell] = true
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
	for id: String in catalogue.room_table.ids():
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


static func claimed_twice(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String],
		space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var found: Dictionary[String, Dictionary] = {}
	for id: String in catalogue.room_table.ids():
		var frame: StringName = layout.frame_of(id)
		for cell: Vector3i in RoomPositions.covered_cells(layout, id):
			var there: Array = claimants(layout, frame, cell)
			if there.size() >= 2:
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
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		for cell: Vector3i in claimed_cells(layout, record):
			var entry: Dictionary = claim_entry(over, StringName(str(record.get("parent", MapLayout.WORLD))), cell)
			entry["spaces"][str(id)] = true
	var frames: Array[StringName] = [MapLayout.WORLD]
	frames.append_array(SpaceRead.space_ids(layout))
	for frame: StringName in frames:
		var claims: Dictionary = SpaceRead.footprints(layout, frame)
		for cell: Vector3i in claims:
			var claimed: Dictionary = claim_entry(over, frame, cell)
			claimed["spaces"][str(claims[cell])] = true
	for key: String in over:
		var claim: Dictionary = over[key]
		var frame: StringName = claim["frame"]
		var cell: Vector3i = claim["cell"]
		var there: Array = layout.rooms_at(frame, cell).filter(func(room: Variant) -> bool:
			for space: Variant in claim["spaces"]:
				if SpaceRead.within(layout, layout.space_of(str(room)), StringName(str(space))):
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
		var claimed_by: Variant = SpaceRead.footprints(layout, frame).get(cell)
		result.append({"frame": str(frame), "cell": cell_json(cell), "reasons": reasons, "rooms": rooms, "spaces": spaces,
			"claimed_by": str(claimed_by) if claimed_by != null else "", "areas": distinct(areas)})
	result.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return cell_before(TypedRead.arr(x, "cell"), TypedRead.arr(y, "cell")) if x["frame"] == y["frame"] else str(x["frame"]) < str(y["frame"]))
	return result

static func claimed_cells(layout: MapLayout, record: Dictionary) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	var anchor: String = SpaceSchema.front_room(record)
	if anchor.is_empty() or not SpaceSchema.front_stair(record).is_empty() or TypedRead.flag(record, "inside"):
		return cells
	if record.get("cells") is Array:
		cells.assign(TypedRead.arr(record, "cells"))
		return cells
	var fit: Dictionary = record.get("front_fit", {})
	var anchor_cell: Vector3i = RectIndex.authored_cell(layout, anchor)
	var centre: Vector2 = fit.get("at", Vector2.ZERO)
	var fit_size: Vector2 = fit.get("size", Vector2.ZERO)
	var half: Vector2 = fit_size * 0.5
	for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
		for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
			cells.append(Vector3i(x, y, anchor_cell.z))
	return cells

static func claimants(layout: MapLayout, frame: StringName, cell: Vector3i) -> Array:
	var there: Array = layout.rooms_at(frame, cell)
	if there.size() < 2:
		return there
	var claiming: Array = []
	for room: Variant in there:
		var bridge: String = LandRead.under_bridge(layout, str(room))
		if bridge.is_empty() or not bridge in there:
			claiming.append(room)
	return claiming

static func claim_entry(found: Dictionary[String, Dictionary], frame: StringName, cell: Vector3i) -> Dictionary:
	var key: String = "%s|%s" % [frame, cell]
	if not found.has(key):
		found[key] = {"frame": frame, "cell": cell, "rooms": {}, "spaces": {}, "reasons": {}}
	return found[key]


static func stale_positions(catalogue: MapCatalogue, layout: MapLayout, area_of: Dictionary[String, String], entries: Variant = null) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in (entries if entries is Array else layout.places.stale):
		var id: String = str(entry.get("room", ""))
		found.append({"room": id, "key": SpaceRead.key_of(layout, id) if catalogue.room_table.has(id) else id,
			"name": room_name(catalogue, id), "reason": str(entry.get("reason", "")), "frame": str(entry.get("frame", "")),
			"text": str(entry.get("text", "")), "areas": [area_of.get(id, NO_AREA)]})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return str(x["reason"]) < str(y["reason"]) if x["room"] == y["room"] else by_rooms([x["room"]], [y["room"]]))
	return found

static func dead_positions(catalogue: MapCatalogue, layout: MapLayout, overlay: MapOverlay, area_of: Dictionary[String, String]) -> Variant:
	if overlay == null or not overlay.has_method("dead_positions"):
		return null
	var given: Variant = overlay.call("dead_positions", layout)
	return dead_items(catalogue, layout, given, area_of) if given != null else null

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
		if not catalogue.room_table.has(id):
			id = MapLayout.resolve_key(layout, named)
		found.append({"room": id, "key": SpaceRead.key_of(layout, id) if catalogue.room_table.has(id) else named,
			"name": room_name(catalogue, id), "reason": str(entry.get("reason", "")),
			"detail": JSON.stringify(entry, "", true), "areas": [area_of.get(id, NO_AREA)]})
	found.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		return str(x["detail"]) < str(y["detail"]) if x["key"] == y["key"] else str(x["key"]) < str(y["key"]))
	return found


static func spaces_census(layout: MapLayout, space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		found.append({"space": str(id), "display": str(record.get("display", "")), "rule": SpaceNesting.record_rule(record),
			"kind": str(record.get("kind", record.get("icon", ""))), "areas": [space_area[id]]})
	return found

static func instance_candidates(layout: MapLayout, space_area: Dictionary[StringName, String]) -> Array[Dictionary]:
	var nested: Dictionary[StringName, int] = {}
	for id: StringName in SpaceRead.space_ids(layout):
		var parent: StringName = layout.parent_of(id)
		if parent != MapLayout.WORLD:
			nested[parent] = nested.get(parent, 0) + 1
	var found: Array[Dictionary] = []
	for id: StringName in SpaceRead.space_ids(layout):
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


static func room_area(catalogue: MapCatalogue, id: String) -> String:
	var area: String = catalogue.field(id, "area", "").strip_edges()
	return area if not area.is_empty() else NO_AREA

static func normal_area(name: String) -> String:
	var normal: String = name.strip_edges().to_lower()
	return normal.substr(4) if normal.begins_with("the ") else normal

static func area_of_space(layout: MapLayout, id: StringName, area_of: Dictionary[String, String]) -> String:
	var counts: Dictionary[String, int] = {}
	for room: String in SpaceRead.members_of(layout, id):
		var area: String = area_of.get(room, NO_AREA)
		if area != NO_AREA:
			counts[area] = counts.get(area, 0) + 1
	return LayoutPlacement.most_common(counts) if not counts.is_empty() else NO_AREA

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

static func sorted_ids(ids: Array) -> Array[String]:
	var result: Array[String] = []
	for id: Variant in ids:
		result.append(str(id))
	result.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b) if a.is_valid_int() and b.is_valid_int() else a < b)
	return result

static func by_rooms(a: Array, b: Array) -> bool:
	for index: int in range(mini(a.size(), b.size())):
		if str(a[index]) != str(b[index]):
			return int(str(a[index])) < int(str(b[index]))
	return a.size() < b.size()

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
	return catalogue.room_table.name_of(id) if catalogue.room_table.has(id) else ""
