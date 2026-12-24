class_name BakeAnswer
extends RefCounted


const SCHEMA_PATH: String = "res://data/schemas/bake_answer.json"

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

static func of(laid: LayoutPipeline.LayoutResult, map_path: String) -> Dictionary:
	var map: MapCatalogue = laid.catalogue
	var layout: MapLayout = laid.layout
	var spaces: Dictionary = {}
	var top_of: Dictionary[StringName, StringName] = {}
	for id: StringName in SpaceRead.space_ids(layout):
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
	var claimed: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
	for cell: Vector3i in claimed:
		if spaces.has(str(claimed[cell])):
			(spaces[str(claimed[cell])]["footprint"] as Array).append([cell.x, cell.y, cell.z])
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
			if bool((layout.space(StringName(str(id))).get("entry", {}) as Dictionary).get("house_apart", false)):
				display = SpaceSchema.LEGEND_HOME
				cells = []
			var at: Vector2 = portal["at"]
			if bool(portal["front"]) and str(layout.space(StringName(str(id))).get("footprint_by", "")) == "stairwell":
				at = layout.centre_of(str(portal["room"]))
			var size: Vector2 = portal["size"]
			var said: Dictionary = {"key": str(portal["key"]), "room": str(portal["room"]), "dir": str(portal["dir"]), "to": str(portal["to"]),
				"front": bool(portal["front"]), "look": str(portal["look"]), "display": display, "icon": str(portal["icon"]), "by": str(portal["by"]),
				"at": [snappedf(at.x, 0.001), snappedf(at.y, 0.001)], "size": [snappedf(size.x, 0.001), snappedf(size.y, 0.001)],
				"facing": snappedf(float(portal["facing"]), 0.001), "storey": int(portal["storey"]), "cells": cells.duplicate(true)}
			if (bool(portal["front"]) and str(layout.space(StringName(str(id))).get("stands", "")) == "room") \
					or str(portal.get("stands", "")) == "room":
				said["stands"] = "room"
			portals.append(said)
		spaces[id]["front"] = front
		spaces[id]["portals"] = portals
	for id: Variant in spaces:
		var record: Dictionary = layout.space(StringName(str(id)))
		spaces[id]["floor_by"] = str((record.get("level", {}) as Dictionary).get("floor", ""))
		spaces[id]["front_room"] = str(layout.front_way(StringName(str(id))).get("room", ""))
		if bool((record.get("level", {}) as Dictionary).get("on_ground", false)) and record.get("front_fit") is Dictionary \
				and not str(spaces[id]["front_room"]).is_empty():
			var spot: Vector2 = -((record["front_fit"] as Dictionary).get("toward", Vector2.ZERO) as Vector2)
			spaces[id]["relief_at"] = [snappedf(spot.x, 0.001), snappedf(spot.y, 0.001)]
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
	for room: String in map.room_table.ids():
		var frame: StringName = layout.space_of(room)
		if frame == MapLayout.WORLD or not top_of.has(frame):
			continue
		(spaces[str(top_of[frame])]["rooms"] as Array).append(room)
		held += 1
	var positions: Dictionary = {}
	var rects: Dictionary = {}
	for room: String in map.room_table.ids():
		if layout.space_of(room) != MapLayout.WORLD:
			continue
		var cell: Vector3i = layout.cell_of(room)
		if cell != layout.mmapper_cell(room):
			positions[room] = [cell.x, cell.y, cell.z]
		var rect: Rect2 = layout.rect_of(room)
		if rect != RectIndex.cell_rect(cell):
			rects[room] = [rect.position.x, rect.position.y, rect.size.x, rect.size.y, layout.storey_of(room)]
	var realised: Dictionary = {}
	var land_rooms: Dictionary = {}
	var levels: Dictionary = {}
	for room: String in map.room_table.ids():
		if layout.space_of(room) == MapLayout.WORLD or layout.frame_of(room) != MapLayout.WORLD:
			continue
		var drawn: Rect2 = layout.rect_of(room)
		realised[room] = [drawn.position.x, drawn.position.y, drawn.size.x, drawn.size.y, layout.storey_of(room)]
		var top: StringName = top_of.get(layout.space_of(room), &"")
		if top != &"" and not (layout.space(top).get("level", {}) as Dictionary).is_empty():
			levels[room] = {"space": str(top), "lift": snappedf(layout.ground.band_lift(room), 0.001), "storey": layout.storey_in_space(room)}
		if layout.storey_of(room) == 0 and LayoutLand.land_rooms(layout, layout.space_of(room)):
			land_rooms[room] = {"space": str(layout.space_of(room)), "lift": snappedf(layout.ground.band_lift(room), 0.001)}
	var streets: Dictionary = {}
	var patches: Dictionary = laid.overlay.data if laid.overlay != null else {}
	for room: String in map.room_table.ids():
		var terrain: String = PlaceFloor.terrain_of(map, room)
		if terrain != "CITY":
			continue
		streets[room] = MaterialRule.street_floor(terrain, TypedRead.dict(patches, "areas").get(map.field(room, "area", "")),
			TypedRead.dict(patches, "rooms").get(room), PlacePeople.read_culture(map, room))
	var aloft: Array[String] = []
	for room: String in map.room_table.ids():
		if RoomFacts.canopy_of(map, laid.overlay, room, layout) == RoomFacts.CANOPY_BAKE:
			aloft.append(room)
	aloft.sort()
	return {"schema": 1, "map": map_path.get_file(), "rooms": map.room_table.size(), "held": held,
		"spaces": spaces, "positions": positions, "rects": rects, "realised": realised, "land_rooms": land_rooms,
		"levels": levels, "paths": paths_of(layout), "aloft": aloft, "streets": streets}

static func portal_display(portal: Dictionary, display: String) -> String:
	var look: String = str(portal["look"])
	if not bool(portal["front"]):
		return "portal" if look == "model" else "plain"
	match look:
		"window":
			return "miniature"
		"door":
			return SpaceSchema.LEGEND_HOME
		"none":
			return "hidden" if display == "hidden" else "portal"
	return "portal"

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
