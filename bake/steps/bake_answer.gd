class_name BakeAnswer
extends RefCounted

# The bake section of the found layer (BAKE.19): the one serializer of what tools/world_bake.py reads of the client's
# layout -- every space standing in the world with its rooms, footprint and Portals, the rooms off MMapper's cell, the
# rectangles, the realised miniature rooms, the land rooms and the trodden paths -- written into found.json's `bake` by
# `tools/found.gd bake-input` and read by bake/spaces.py. SCHEMA_PATH is the shape, key by key; tests/found_fresh_smoke.gd
# holds of() to it (schema_problems()) and tests/test_bake_spaces.py holds spaces.py's reads to it.

## The shape of(), a space, a Portal and a path record hold, key by key (data/schemas/bake_answer.json, shared with
## bake/spaces.py's contract test).
const SCHEMA_PATH: String = "res://data/schemas/bake_answer.json"

## Where `answer` (of()'s, or found.json's `bake`) is not SCHEMA_PATH's shape: one line a record whose keys differ, the
## first few of each kind. [] where every record holds exactly its keys (the optional ones where they apply).
static func schema_problems(answer: Dictionary) -> Array[String]:
	var schema: Variant = JsonFile.cached(SCHEMA_PATH)
	if not schema is Dictionary:
		return ["cannot read " + SCHEMA_PATH]
	var problems: Array[String] = []
	_keys_problem(problems, "answer", answer, schema["answer"])
	for id: Variant in answer.get("spaces", {}):
		var space: Dictionary = answer["spaces"][id]
		_keys_problem(problems, "space " + str(id), space, schema["space"])
		for portal: Dictionary in space.get("portals", []):
			_keys_problem(problems, "a portal of " + str(id), portal, schema["portal"])
	for key: Variant in answer.get("paths", {}):
		_keys_problem(problems, "path " + str(key), answer["paths"][key], schema["path"])
	for room: Variant in answer.get("land_rooms", {}):
		_keys_problem(problems, "land room " + str(room), answer["land_rooms"][room], schema["land_room"])
	for room: Variant in answer.get("levels", {}):
		_keys_problem(problems, "level " + str(room), answer["levels"][room], schema["level"])
	return problems

static func _keys_problem(problems: Array[String], what: String, record: Dictionary, shape: Dictionary) -> void:
	if problems.size() >= 12:
		return
	var allowed: Array = (shape["keys"] as Array) + (shape.get("optional", []) as Array) + (shape.get("added", []) as Array)
	var missing: Array = (shape["keys"] as Array).filter(func(key: Variant) -> bool: return not record.has(key))
	var extra: Array = record.keys().filter(func(key: Variant) -> bool: return not allowed.has(key))
	if not missing.is_empty() or not extra.is_empty():
		problems.append("%s: missing %s, not in the schema %s" % [what, missing, extra])

## What `tools/spaces.gd rooms` wrote before landing 8 removed it, for a laid-out map (docs/current/map-knowledge.md, "The found layer"): every space standing in the
## world keyed by its id, with its rule, whether a hand made it, its anchor (a map id, "" where it has none), its display,
## all the rooms it holds by map id (nested spaces' included) and the cells of the world its footprint takes; where the
## rooms of the world stand off MMapper's cell, `positions`; the rectangles of those that are not a cell, `rects`
## ([west, south, width, height, storey] in cells, the cell c spanning [c - 0.5, c + 0.5)). The same shape and order, so
## that the bytes are the same: the bake reads it as it read that file.
static func of(laid: LayoutPipeline.LayoutResult, map_path: String) -> Dictionary:
	var map: MapCatalogue = laid.catalogue
	var layout: MapLayout = laid.layout
	var spaces: Dictionary = {}
	var top_of: Dictionary[StringName, StringName] = {}
	for id: StringName in SpaceNesting.space_ids(layout):
		var top: StringName = id
		var steps: int = 0
		while layout.space(top)["parent"] != MapLayout.WORLD and steps < 64:
			top = layout.space(top)["parent"]
			steps += 1
		top_of[id] = top
		if top == id:
			var record: Dictionary = layout.space(id)
			spaces[str(id)] = {"rule": str(record["rule"]), "family": str(record.get("family", "")), "origin": str(record["origin"]),
				"display": str(record.get("display", "")), "rooms": [], "footprint": []}
	var claimed: Dictionary = SpaceNesting.footprints(layout, MapLayout.WORLD)
	for cell: Vector3i in claimed:
		if spaces.has(str(claimed[cell])):
			(spaces[str(claimed[cell])]["footprint"] as Array).append([cell.x, cell.y, cell.z])
	# Every way in from the world: the space's Portals (MapLayout.portals_of(), docs/tasks/archive/space-model/DESIGN.md 2.6), the
	# front first: the land is cut back to a face at each drawn one and kept open at each plain way, not at the front's
	# alone. A side door's model takes the cell across its side (`cells`); the front's cells are the space's footprint.
	# `front`, the main way's key ("<outside room> <direction>", MapLayout.front_way()), "" only for a space entered from
	# nowhere on the map: also where that way is a way out only, which has no Portal (decision C: none at a way out), so
	# that the bake has the room the space stands by (the user, 2026-10-24, of the 18 such spaces: "Ok, give the rooms a
	# front room"). And `portals`, one a way in from the world: its `key`, `room`, `dir`, `to`, `front`, `look` (window,
	# door, none, stairwell, model), `display` (portal_display(); bake/spaces.py reads it, it has no rule of its own), `icon`, `by`, `at` and `size` (cells of the world, the rectangle's centre and size),
	# `facing` (degrees), `storey`, `stands` ("room" where it stands on its outside room's floor) and `cells`.
	for id: Variant in spaces:
		var portals: Array = []
		var front_way: Dictionary = layout.front_way(StringName(str(id)))
		var front: String = "" if str(front_way.get("room", "")).is_empty() else "%s %s" % [front_way["room"], front_way["dir"]]
		for portal: Dictionary in layout.portals_of(StringName(str(id))):
			if layout.frame_of(str(portal["room"])) != MapLayout.WORLD:
				continue
			var display: String = portal_display(portal, str(spaces[id]["display"]))
			var cells: Array = []
			if bool(portal["front"]) and display == "portal":
				cells = (spaces[id]["footprint"] as Array).duplicate()
			elif portal["cell"] != null:
				var cell: Vector3i = portal["cell"]
				cells = [[cell.x, cell.y, cell.z]]
			# A legend home that took a model (`house_apart`, FEAT.271) is to the land what it was: no door threshold or cell of a portal, so no floor round it moves.
			if bool((layout.space(StringName(str(id))).get("entry", {}) as Dictionary).get("house_apart", false)):
				display = LayoutPlacement.LEGEND_HOME
				cells = []
			var at: Vector2 = portal["at"]
			# FIX.914: the front Portal of a space entered up or down that the rules seated at its front room's stairwell (Storeys.place_vertical(),
			# footprint_by "stairwell") stands where RoomLayout puts the way in that room, which reads the baked land: the bake section names that
			# room's middle instead (the bake reads the spot only as a warp anchor, spaces.py front_at), so it is a function of the map alone.
			if bool(portal["front"]) and str(layout.space(StringName(str(id))).get("footprint_by", "")) == "stairwell":
				at = layout.centre_of(str(portal["room"]))
			var size: Vector2 = portal["size"]
			var said: Dictionary = {"key": str(portal["key"]), "room": str(portal["room"]), "dir": str(portal["dir"]), "to": str(portal["to"]),
				"front": bool(portal["front"]), "look": str(portal["look"]), "display": display, "icon": str(portal["icon"]), "by": str(portal["by"]),
				"at": [snappedf(at.x, 0.001), snappedf(at.y, 0.001)], "size": [snappedf(size.x, 0.001), snappedf(size.y, 0.001)],
				"facing": snappedf(float(portal["facing"]), 0.001), "storey": int(portal["storey"]), "cells": cells.duplicate(true)}
			# A hand that stands the space on its front Portal's outside room's floor (LayoutPlacement): the bake lays its
			# footprint there.
			if bool(portal["front"]) and str(layout.space(StringName(str(id))).get("stands", "")) == "room":
				said["stands"] = "room"
			portals.append(said)
		spaces[id]["front"] = front
		spaces[id]["portals"] = portals
	# FIX.366: how each space stands on the ground (the level kind LayoutPlacement.place() gave it: "room" on its front room's floor, "cells"
	# on the land under its rooms, "none" nested in a miniature) and its front room; the bake gives the space its level.
	for id: Variant in spaces:
		var record: Dictionary = layout.space(StringName(str(id)))
		spaces[id]["floor_by"] = str((record.get("level", {}) as Dictionary).get("floor", ""))
		spaces[id]["front_room"] = str(layout.front_way(StringName(str(id))).get("room", ""))
		# FIX.914: where a space stands on its front room's ground at a spot (LayoutPlacement.stand(): the level `on_ground`), that spot, east and
		# north of the front room's middle in room units (the front fit's `toward` turned back, from place(), of the map alone). The bake adds
		# the relief there from its own land (bake/miniature_levels.py relief_of()); never the relief the layout read off the last baked world.
		if bool((record.get("level", {}) as Dictionary).get("on_ground", false)) and record.get("front_fit") is Dictionary \
				and not str(spaces[id]["front_room"]).is_empty():
			var spot: Vector2 = -((record["front_fit"] as Dictionary).get("toward", Vector2.ZERO) as Vector2)
			spaces[id]["relief_at"] = [snappedf(spot.x, 0.001), snappedf(spot.y, 0.001)]
		# FIX.662: a miniature's ground is owned per cell. `room_cells`, the cells of its footprint its rooms take on any storey
		# (LayoutLand.ground_cells(), the client's one rule): the bake owns every other cell of the box as the land's
		# (bake/surface_outputs.py owned_cells()); `own_ground`, whether it lays a ground of its own there (a cellar:
		# GroundEdges.stands_on_land() false), which bake/tools/place_walls_census.py reads for its plate cells.
		if str(record.get("display", "")) == "miniature" and not (spaces[id]["footprint"] as Array).is_empty():
			var foot: Array = []
			for cell: Array in spaces[id]["footprint"]:
				foot.append(Vector3i(int(cell[0]), int(cell[1]), int(cell[2])))
			var taken: Array = []
			for cell: Vector3i in LayoutLand.ground_cells(layout, StringName(str(id)), foot):
				taken.append([cell.x, cell.y, cell.z])
			spaces[id]["room_cells"] = taken
			spaces[id]["own_ground"] = not GroundEdges.stands_on_land(layout, StringName(str(id)))
	var held: int = 0
	for room: String in map.rooms:
		var frame: StringName = layout.space_of(room)
		if frame == MapLayout.WORLD or not top_of.has(frame):
			continue
		(spaces[str(top_of[frame])]["rooms"] as Array).append(room)
		held += 1
	var positions: Dictionary = {}
	var rects: Dictionary = {}
	for room: String in map.rooms:
		if layout.space_of(room) != MapLayout.WORLD:
			continue
		var cell: Vector3i = layout.cell_of(room)
		if cell != layout.mmapper_cell(room):
			positions[room] = [cell.x, cell.y, cell.z]
		var rect: Rect2 = layout.rect_of(room)
		if rect != RectIndex.cell_rect(cell):
			rects[room] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y, layout.storey_of(room)]
	# Realised miniature rooms: held by a space (the bake leaves them out of the land) but drawn in the world frame, each a
	# rectangle of it (map-model.md section 4). The bake stamps their floors at the drawn size (height-field SPEC section 3),
	# so it needs their rects: {room: [west, south, width, height, storey]}.
	var realised: Dictionary = {}
	# FEAT.118: the realised rooms of a miniature whose rooms are land rooms of the bake (LayoutLand.land_rooms()), each with
	# its space and its lift off the miniature's seat in units (MapLayout.lifted.lifts: its level, a storey at the miniature's
	# scale apart): the bake solves them as rooms of the land, the lifts' differences held between them.
	var land_rooms: Dictionary = {}
	# FIX.366: every realised room's lift off the ground of the outermost space it is drawn in (the lift the spaces' solve gave it, a hand's
	# raising), by the space it belongs to. The bake adds the level and the relief inside the front room (the space's `relief_at`, FIX.914).
	var levels: Dictionary = {}
	for room: String in map.rooms:
		if layout.space_of(room) == MapLayout.WORLD or layout.frame_of(room) != MapLayout.WORLD:
			continue
		var drawn: Rect2 = layout.rect_of(room)
		realised[room] = [drawn.position.x, drawn.position.y, drawn.size.x, drawn.size.y, layout.storey_of(room)]
		var top: StringName = top_of.get(layout.space_of(room), &"")
		if top != &"" and not (layout.space(top).get("level", {}) as Dictionary).is_empty():
			# `storey`: its storey in its miniature less the entrance's (MapLayout.storey_in_space(): -1 a cellar), so the bake stands a
			# room dug under the land under it (bake/miniature_levels.py dug(); FIX.716). `lift`: its lift alone (GroundHeight.band_lift(), what
			# GroundHeight.lifted_off_land() reads). No offset with the space's `relief`: that is the last baked world's ground at the front
			# room, an echo of the previous bake that never settled (FIX.914); the bake reads the relief off its own land.
			levels[room] = {"space": str(top), "lift": snappedf(layout.ground.band_lift(room), 0.001), "storey": layout.storey_in_space(room)}
		if layout.storey_of(room) == 0 and LayoutLand.land_rooms(layout, layout.space_of(room)):
			land_rooms[room] = {"space": str(layout.space_of(room)), "lift": snappedf(layout.ground.band_lift(room), 0.001)}
	# FIX.800 step 7: what each CITY room's street is laid in, as the game lays it (MaterialRule.street_floor(), the one rule, read with
	# the overlay's own patches as MapOverlay.resolve() reads them; "" the paving): bake/road_surfaces.py reads this, never a copy of the rule.
	var streets: Dictionary = {}
	var patches: Dictionary = laid.overlay.data if laid.overlay != null else {}
	for room: String in map.rooms:
		var terrain: String = PlaceFloor.terrain_of(map, room)
		if terrain != "CITY":
			continue
		streets[room] = MaterialRule.street_floor(terrain, TypedRead.dict(patches, "areas").get(map.field(room, "area", "")),
			TypedRead.dict(patches, "rooms").get(room), PlacePeople.read_culture(map, room))
	# FEAT.67 P2.2 S3.1: the rooms drawn up a tree in the world's frame (RoomFacts.canopy_of(), the one rule, FIX.411), sorted: the bake lays
	# their sides as a canopy at the platform (bake/side_canopy.py), the client draws nothing of its own there.
	var aloft: Array[String] = []
	for room: String in map.rooms:
		if RoomFacts.canopy_of(map, laid.overlay, room, layout) == RoomFacts.CANOPY_BAKE:
			aloft.append(room)
	aloft.sort()
	return {"schema": 1, "map": map_path.get_file(), "rooms": map.rooms.size(), "held": held,
		"spaces": spaces, "positions": positions, "rects": rects, "realised": realised, "land_rooms": land_rooms,
		"levels": levels, "paths": paths_of(layout), "aloft": aloft, "streets": streets}

## A Portal's look in the bake's old words for an entrance's `display` (until FEAT.83 step 4): the front's as its space
## was drawn when the Portals were listed -- "miniature" for a window, "legendhome" for a legend's home's door, "hidden"
## for a hidden space's (`display`, the space's now, says which), "portal" otherwise -- and for any other way "portal"
## where it has a model, else "plain". From the look, not the space's display now: MapLayout.seat_vertical() seats the
## spaces entered up or down again after their Portals are listed, and may draw one other than it said then.
## The only owner of this rule: bake/spaces.py reads the answer's `display` (tests/test_bake_spaces.py guards a second copy).
static func portal_display(portal: Dictionary, display: String) -> String:
	var look: String = str(portal["look"])
	if not bool(portal["front"]):
		return "portal" if look == "model" else "plain"
	match look:
		"window":
			return "miniature"
		"door":
			return LayoutPlacement.LEGEND_HOME
		"none":
			return "hidden" if display == "hidden" else "portal"
	return "portal"

## The exits the layout draws as trodden paths (MapLayout.paths, PathRules, docs/current/ground-and-ways.md, "Trodden paths" P5), for the bake to ramp
## the land along and paint the rivers on: one entry a course, keyed "from|dir" (a pair with a way back shares one
## record, written once), with its kind, both rooms by map id, its free cells in order from `from` to `to` ([x, y] in
## the world's cells, where the rooms of `positions` stand), river and steep. Sorted by key, so the bytes are stable.
static func paths_of(layout: MapLayout) -> Dictionary:
	var paths: Dictionary = {}
	for record: PathRecord in layout.paths.values():
		var key: String = record.from + "|" + record.dir
		if paths.has(key):
			continue
		var cells: Array = []
		for cell: Vector2i in record.cells:
			cells.append([cell.x, cell.y])
		paths[key] = {"kind": record.kind, "from": record.from, "to": record.to, "cells": cells, "river": record.river,
			"steep": record.steep}
	var keys: Array = paths.keys()
	keys.sort()
	var sorted: Dictionary = {}
	for key: Variant in keys:
		sorted[key] = paths[key]
	return sorted
