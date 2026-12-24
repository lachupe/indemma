class_name FootNumbers
extends RefCounted

static func plain() -> Dictionary:
	return {"widths": Vector4.ZERO, "styles": Vector4.ZERO, "sides": Vector4.ZERO, "grounds": PackedColorArray()}

static func lays_footprint_ground(record: Dictionary, shown_as: String = "portal") -> bool:
	return shown_as == "miniature" or str(record.get("icon", "")) != "cave"

static func display_of(layout: MapLayout, space: StringName) -> String:
	var way: Dictionary = layout.front_way(space)
	if str(way.get("dir", "")) in MapLayout.VERTICAL:
		return "portal"
	return str(layout.space(space).get("display", "portal"))

static func lays(catalogue: MapCatalogue, space: StringName, display: String) -> bool:
	var layout: MapLayout = catalogue.layout
	var record: Dictionary = layout.space(space)
	if not lays_footprint_ground(record, display) or bool(record.get("inside", true)) or str(layout.front_way(space).get("room", "")).is_empty() \
			or (StringName(record["parent"]) != MapLayout.WORLD and FrameLandFile.has(catalogue, StringName(record["parent"]))):
		return false
	if display == "miniature" and FootRead.stands_on_land(layout, space):
		return false
	return not (FootRead.cuts_land(layout, space) or str(record.get("footing", "")) == "draped")

static func laid(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName, display: String) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var record: Dictionary = layout.space(space)
	var outside: String = str(layout.front_way(space).get("room", ""))
	var parent: StringName = record["parent"]
	var outside_cell: Vector3i = RectIndex.authored_cell(layout, outside)
	var fit: Dictionary = record["front_fit"]
	var centre: Vector2 = fit["at"]
	var half: Vector2 = (fit["size"] as Vector2) * 0.5
	var terrain: String = FootRead.ground_terrain(catalogue, record, outside)
	var tint := Color(Vocab.ground_colour(terrain)) if FootRead.stated_ground(record) \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", Vocab.ground_colour(terrain))))
	var blend: bool = display != "miniature" and FootRead.blends_with_land(layout, space)
	var cells: Array[Vector3i] = []
	if record.has("cells"):
		cells.assign(record["cells"])
	else:
		for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
			for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
				cells.append(Vector3i(x, y, outside_cell.z))
	cells = FootRead.ground_cells(layout, space, cells)
	var roads: Dictionary = {} if display == "miniature" \
		else GroundTable.foot_roads(cells, FootRead.beside_rooms(layout, cells, parent), GroundTable.data_roads(catalogue))
	var land_owned: bool = parent == MapLayout.WORLD and FootRead.land_owns_foot(layout, space, cells)
	return {"space": space, "display": display, "parent": parent, "terrain": terrain, "tint": tint, "blend": blend, "cells": cells,
		"roads": roads, "land_owned": land_owned}

static func cell_numbers(catalogue: MapCatalogue, shown: Dictionary, cell: Vector3i) -> Dictionary:
	var layout: MapLayout = catalogue.layout
	var parent: StringName = shown["parent"]
	var display: String = shown["display"]
	if parent == MapLayout.WORLD and display != "miniature" and (bool(shown["land_owned"]) or layout.ground.owns(Vector2i(cell.x, cell.y))):
		return {}
	var widths := Vector4.ZERO
	var styles := Vector4.ZERO
	var painted: Color = (shown["roads"] as Dictionary).get(cell, Color(0, 0, 0, 0))
	for side: int in range(4):
		if painted[side] <= 0.0:
			continue
		widths[side] = painted[side]
		for room: String in layout.rooms_at(parent, cell + Grid.OFFSETS[side]):
			var road: Dictionary = BakedRooms.exit_record(catalogue, room, Grid.SIDES[(side + 2) % 4], "road")
			if not road.is_empty():
				styles[side] = float(RoadLines.STYLE_IDS[road["style"]])
	var baked: Dictionary = {}
	var sides := Vector4.ZERO
	var grounds := PackedColorArray()
	if bool(shown["blend"]):
		baked = FootRead.rim(layout, StringName(shown["space"]), cell)
		sides = baked.get("s", Vector4.ZERO)
		grounds = baked.get("g", PackedColorArray())
	return {"widths": widths, "styles": styles, "sides": sides, "grounds": grounds, "baked": baked}

static func held_of(shown: Dictionary, cell: Vector3i, numbers: Dictionary) -> Dictionary:
	var held: Dictionary = held_with(GroundKinds.TYPES.get(str(shown["terrain"]), 0), shown["tint"], cell, numbers)
	if bool(shown.get("blend", false)):
		held[FloorLook.WEATHERED] = true
	return held

static func held_with(terrain_type: int, tint: Color, cell: Vector3i, numbers: Dictionary) -> Dictionary:
	var held: Dictionary = {"key": GroundProducer.LAND if terrain_type < GroundKinds.TYPES["WATER"] else GroundProducer.WATER,
		"hidden": false, "lift": 0.0, "ground_color": tint, "terrain_type": terrain_type,
		"map_origin": Vector2(cell.x, -cell.y) * Grid.SIZE, "road_widths": numbers["widths"], "edge_widths": numbers["widths"],
		"road_styles": numbers["styles"]}
	if numbers["sides"] != Vector4.ZERO:
		held["land_sides"] = numbers["sides"]
		held["land_round"] = GroundKinds.LAND_ROUND
	if not (numbers["grounds"] as PackedColorArray).is_empty():
		held["cell_blend"] = true
		held["cell_grounds"] = numbers["grounds"]
	return held

static func key_of(space: StringName, cell: Vector3i) -> String:
	return "space:%s#%d,%d,%d" % [space, cell.x, cell.y, cell.z]

static func rows(catalogue: MapCatalogue, overlay: MapOverlay) -> Array:
	var found: Array = []
	var layout: MapLayout = catalogue.layout
	for space: StringName in SpaceRead.space_ids(layout):
		var display: String = display_of(layout, space)
		if not lays(catalogue, space, display):
			continue
		var shown: Dictionary = laid(catalogue, overlay, space, display)
		for cell: Vector3i in shown["cells"]:
			var numbers: Dictionary = cell_numbers(catalogue, shown, cell)
			if numbers.is_empty():
				continue
			var made: Dictionary = FloorNumbers.entry_of(held_of(shown, cell, numbers))
			if made.is_empty():
				continue
			made["asks"] = []
			made["others"] = []
			found.append({"id": key_of(space, cell), "frame": str(shown["parent"]), "storey": cell.z, "cell": [cell.x, cell.y], "numbers": made})
	return found
