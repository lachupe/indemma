class_name BakeFacts
extends RefCounted

# The two files of the bake's Godot input pass (BAKE.7): what tools/world_bake.py reads of the layout that is not arithmetic on the baked land
# (`--settle`, settle_input.json) and the rooms' rects its parity check compares the bake's with (`--census`, census_storyoff.json).
# `tools/found.gd bake-input --facts=FILE --census=FILE` writes them, from the layout the found pass lays out for the bake (found.json and
# the shipped layers, the story off with INDEMMA_HEIGHTS=off); tools/settle_input.gd (once its own start) and the bake's use of tools/arrow_census.gd are gone
# (one Godot start where there were two; the arrow census stays a tool of its own, tools/arrow_census.gd).
#
# settle(): which rooms stand on the world's land, the rivers run under bridges and the banks of their bridges (_under), the bridges drawn
# in their river's own cell (_decks), the bridges and the vessels afloat, the bridges a hand stood over a dry room, the deathtraps, the
# water rooms whose words say the sea's, and the spaces that hold a bank of a bridge (their footprint's cells, their anchor and floor).
# census(): {"map", "rooms": {id: {"frame", "cell", "rect"}}}, what bake/settle.py rect_parity() reads.

## The settle file's text of a laid-out map, written to `out` (compact JSON, as it always was). False where it cannot be written.
static func write(answer: Dictionary, out: String) -> bool:
	if AtomicFile.write_text(out, JSON.stringify(answer)) != OK:
		push_error("bake facts: cannot write " + out)
		return false
	return true

## One line of what settle() found, for the log.
static func summary(answer: Dictionary) -> String:
	return "%d rooms on the land, %d rivers under bridges, %d decks, %d bridges, %d waded, %d deathtraps (%d falls); deathtraps by their words %s" % [
		(answer["surface_ids"] as Array).size(), (answer["under"] as Array).size(), (answer["decks"] as Dictionary).size(),
		(answer["bridges"] as Array).size(), (answer["waded"] as Array).size(), (answer["deathtraps"] as Array).size(),
		(answer["fall_cells"] as Array).size(), JSON.stringify(answer["death_kinds"])]

## The rooms' frame, cell and rect as the layout lays them out, for the bake's rect parity (what arrow_census.gd's census held of them).
static func census(layout: MapLayout, catalogue: MapCatalogue, map_path: String) -> Dictionary:
	var rooms: Dictionary = {}
	for key: Variant in catalogue.rooms:
		var id: String = str(key)
		var cell: Vector3i = layout.cell_of(id)
		var rect: Rect2 = layout.rect_of(id)
		rooms[id] = {"frame": str(layout.frame_of(id)), "cell": [cell.x, cell.y, cell.z], "rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y]}
	return {"map": map_path.get_file(), "rooms": rooms}

static func settle(layout: MapLayout, catalogue: MapCatalogue, overlay: MapOverlay, map_path: String) -> Dictionary:
	var surface_ids: Array = []
	var land: Dictionary = {}
	# The rooms of the world's land: those of the world's frame that are not a miniature's (they stand on its ground).
	for id: String in catalogue.rooms:
		if layout.frame_of(id) != MapLayout.WORLD or layout.realised(id):
			continue
		surface_ids.append(id)
		var cell: Vector3i = layout.cell_of(id)
		land[id] = layout.ground.at_cell(cell)
	var under: Array = []
	var under_bridges: Dictionary[String, Array] = layout.under_bridges()
	for id: String in under_bridges:
		var entry: Array = under_bridges[id]
		under.append([id, str(entry[0]), str(entry[1]), str(entry[2])])
	var decks: Dictionary = {}
	var deck_pairs: Dictionary[String, Array] = layout.deck_pairs()
	for id: String in deck_pairs:
		var pairs: Array = []
		for pair: Variant in deck_pairs[id]:
			var banks: Array = pair
			pairs.append([str(banks[0]), str(banks[1]), int(banks[2])])
		decks[id] = pairs
	var bridges: Array = []
	for id: String in layout.bridge_ids():
		bridges.append(id)
	var afloat: Array = []
	var over: Array = []
	var asked: Dictionary = {}
	for id: String in bridges:
		asked[id] = true
	for id: String in decks:
		asked[id] = true
	for id: String in under_bridges:
		asked[str(under_bridges[id][0])] = true
	for id: String in asked:
		if LayoutLand.afloat_by_hand(layout, id):
			afloat.append(id)
		if LayoutLand.over_by_hand(layout, id):
			over.append(id)
	var deathtraps: Array = []
	# The falls among them (MapLayout.fall_cell(), the one rule of SpaceRulesMap.death_kind()): the bake makes their lips and beds
	# (a drop at the edge of the room stepping in: bake/side_facts.py death_facts(), FIX.493) and stands the rooms that step into them over the floor below (story_fall_edges()). FEAT.91 packages 5, 20.
	var falls: Array = []
	var sea_rooms: Array = []
	# The rooms of open water the game wades rather than swims (WaterRooms.waded(), the one rule): the bake carves their bed at
	# wading depth and ships the list in water.json `waded` (the user, 2026-10-21: "bake waded rooms shallow").
	var waded: Array = []
	for id: String in surface_ids:
		if layout.deathtrap(id):
			deathtraps.append(id)
			if layout.fall_cell(id):
				falls.append(id)
		if WaterRooms.waded(catalogue, overlay, id):
			waded.append(id)
		if layout.water(id):
			var said: Array = ((catalogue.rooms[id] as Dictionary).get("fields", {}) as Dictionary).get("description", [])
			if SeaLevel.sea_words(str(catalogue.rooms[id].get("name", "")), str(said[0]) if not said.is_empty() else "") > 0:
				sea_rooms.append(id)
	# The banks of a bridge that stand in a space (bake/settle.py held_bank()): the space each is in, and what the layout knows of it.
	var frames: Dictionary = {}
	var spaces: Dictionary = {}
	for bridge: String in asked:
		if not catalogue.rooms.has(bridge):
			continue
		for direction: String in MapLayout.HORIZONTAL:
			for bank: String in ExitRule.of_room(layout.rooms, bridge, direction):
				if layout.frame_of(bank) == MapLayout.WORLD and not layout.realised(bank):
					continue
				var space: StringName = layout.space_of(bank)
				frames[bank] = str(space)
				if spaces.has(str(space)):
					continue
				var record: Dictionary = layout.space(space)
				var level: Dictionary = record.get("level", {})
				var cells: Array = []
				var claims: Dictionary = SpaceNesting.footprints(layout, record.get("parent", MapLayout.WORLD))
				for cell: Variant in claims:
					if claims[cell] == space:
						cells.append([(cell as Vector3i).x, (cell as Vector3i).y, (cell as Vector3i).z])
				spaces[str(space)] = {"floor": str(level.get("floor", "")), "land": float(level.get("land", 0.0)), "cells": cells,
					"front_room": SpaceEntries.front_room(record), "miniature": layout.miniature_space(space)}
	# The rooms of the land a hand stands a building model over (MapLayout.house_floor(), the one rule; FIX.668): {map id: the model's path}.
	# The bake levels a pad under the model's drawn footprint there, the land's own surface (bake/house_pads.py).
	var house_floors: Dictionary = {}
	for id: String in surface_ids:
		if layout.house_floor(id):
			var path: String = str(catalogue.house_floors[id])
			if path == MapOverlay.IN_PLACE:   # a building drawn in place: the one chooser's file (FIX.797 step 3b)
				path = DoorLook.building_model(catalogue, overlay, id)
			if not path.is_empty():
				house_floors[id] = path
	var cells_of: Dictionary = {}
	for id: String in catalogue.rooms:
		var cell: Vector3i = layout.cell_of(id)
		cells_of[id] = [cell.x, cell.y, cell.z]
	# The rooms the bake stands over water as a deck (MapPresentation.deck_over_water(), the one owner of room.deck, FIX.807): {map id:
	# the waterfront's kind, or "wharf"}. The bake reads this (bake/fine.py attach_deck_fronts(), water_verdict.is_deck_room()), never a
	# name's words.
	var deck_fronts: Dictionary = {}
	for id: String in catalogue.rooms:
		var kind: String = MapPresentation.deck_over_water(catalogue, overlay, id, layout)
		if not kind.is_empty():
			deck_fronts[id] = kind
	return {"schema": 1, "map": map_path.get_file(), "surface_ids": surface_ids, "land": land, "under": under,
		"decks": decks, "bridges": bridges, "afloat": afloat, "over_by_hand": over, "deathtraps": deathtraps, "fall_cells": falls,
		"death_kinds": death_kinds(layout, catalogue), "sea_rooms": sea_rooms, "waded": waded, "natural": natural_places(catalogue),
		"frames": frames, "spaces": spaces, "cells": cells_of, "house_floors": house_floors,
		"deck_fronts": deck_fronts,
		# FIX.731: how far a way down's plate must reach to hold the small kind's opening (WayRules.small_plate_reach(), the one owner
		# of the sizes): the planes stage grows a flat core to it (bake/planes_region.py core_holding_opening())
		"way_down_reach": WayRules.small_plate_reach(), "way_hole_margin": RoomGround.HOLE_MARGIN}


## The natural places of the map as the client finds them (PlaceFloor, the one owner of the rule, BAKE.5): {map id: the terrain
## its floor is laid as}, its open skies those of the shipped layers the load read (MapCatalogue.open_skies). The bake reads it
## (fine.natural_places()) instead of a copy of the rule; the frame is not asked (the bake's world rooms are the world frame's).
static func natural_places(catalogue: MapCatalogue) -> Dictionary:
	var tables: Dictionary = PlaceFloor.table(catalogue)
	var found: Dictionary = {}
	# PlaceFloor.natural_terrain() for each, the one reading: the open skies and a building's space (FIX.653) as the game reads them.
	for id: Variant in (tables["plain"] as Dictionary).keys() + (tables["open"] as Dictionary).keys():
		var terrain: String = PlaceFloor.natural_terrain(catalogue, str(id))
		if not terrain.is_empty():
			found[id] = terrain
	return found


## The map's deathtraps counted by what their words say kills there (SpaceRulesMap.death_kind()): {kind: count}. Only the falls are
## drawn as falls; the rest stay what every deathtrap is (not drawn, the entrance marked).
static func death_kinds(layout: MapLayout, catalogue: MapCatalogue) -> Dictionary:
	var counts: Dictionary = {}
	for kind: String in SpaceRulesMap.DEATH_KINDS:
		counts[kind] = 0
	for id: String in catalogue.rooms:
		if layout.deathtrap(id):
			var kind: String = SpaceRulesMap.death_kind(layout.death_words(id))
			counts[kind] = int(counts[kind]) + 1
	return counts
