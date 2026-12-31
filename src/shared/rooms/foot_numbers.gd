class_name FootNumbers
extends RefCounted
const LapSpy_foot_numbers = preload("res://tools/lap_spy.gd")

static func plain() -> Dictionary:
	LapSpy_foot_numbers.lap("foot_numbers:5")
	return {"widths": Vector4.ZERO, "styles": Vector4.ZERO, "sides": Vector4.ZERO, "grounds": PackedColorArray()}

static func lays_footprint_ground(record: Dictionary, shown_as: String = "portal") -> bool:
	LapSpy_foot_numbers.lap("foot_numbers:8")
	return shown_as == "miniature" or str(record.get("icon", "")) != "cave"

static func display_of(layout: MapLayout, space: StringName) -> String:
	LapSpy_foot_numbers.lap("foot_numbers:11")
	var way: Dictionary = layout.front_way(space)
	LapSpy_foot_numbers.lap("foot_numbers:12")
	if str(way.get("dir", "")) in MapLayout.VERTICAL:
		LapSpy_foot_numbers.lap("foot_numbers:13")
		return "portal"
	LapSpy_foot_numbers.lap("foot_numbers:14")
	return str(layout.space(space).get("display", "portal"))

static func lays(catalogue: MapCatalogue, space: StringName, display: String) -> bool:
	LapSpy_foot_numbers.lap("foot_numbers:17")
	var layout: MapLayout = catalogue.layout
	LapSpy_foot_numbers.lap("foot_numbers:18")
	var record: Dictionary = layout.space(space)
	LapSpy_foot_numbers.lap("foot_numbers:19")
	if not lays_footprint_ground(record, display) or bool(record.get("inside", true)) or str(layout.front_way(space).get("room", "")).is_empty() \
			or (StringName(record["parent"]) != MapLayout.WORLD and FrameLandFile.has(catalogue, StringName(record["parent"]))):
		LapSpy_foot_numbers.lap("foot_numbers:21")
		return false
	LapSpy_foot_numbers.lap("foot_numbers:22")
	if display == "miniature" and FootRead.stands_on_land(layout, space):
		LapSpy_foot_numbers.lap("foot_numbers:23")
		return false
	LapSpy_foot_numbers.lap("foot_numbers:24")
	return not (FootRead.cuts_land(layout, space) or str(record.get("footing", "")) == "draped")

static func laid(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName, display: String) -> Dictionary:
	LapSpy_foot_numbers.lap("foot_numbers:27")
	var layout: MapLayout = catalogue.layout
	LapSpy_foot_numbers.lap("foot_numbers:28")
	var record: Dictionary = layout.space(space)
	LapSpy_foot_numbers.lap("foot_numbers:29")
	var outside: String = str(layout.front_way(space).get("room", ""))
	LapSpy_foot_numbers.lap("foot_numbers:30")
	var parent: StringName = record["parent"]
	LapSpy_foot_numbers.lap("foot_numbers:31")
	var outside_cell: Vector3i = RectIndex.authored_cell(layout, outside)
	LapSpy_foot_numbers.lap("foot_numbers:32")
	var fit: Dictionary = record["front_fit"]
	LapSpy_foot_numbers.lap("foot_numbers:33")
	var centre: Vector2 = fit["at"]
	LapSpy_foot_numbers.lap("foot_numbers:34")
	var half: Vector2 = (fit["size"] as Vector2) * 0.5
	LapSpy_foot_numbers.lap("foot_numbers:35")
	var terrain: String = FootRead.ground_terrain(catalogue, record, outside)
	LapSpy_foot_numbers.lap("foot_numbers:36")
	var tint := Color(Vocab.ground_colour(terrain)) if FootRead.stated_ground(record) \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", Vocab.ground_colour(terrain))))
	LapSpy_foot_numbers.lap("foot_numbers:38")
	var blend: bool = display != "miniature" and FootRead.blends_with_land(layout, space)
	LapSpy_foot_numbers.lap("foot_numbers:39")
	var cells: Array[Vector3i] = []
	LapSpy_foot_numbers.lap("foot_numbers:40")
	if record.has("cells"):
		LapSpy_foot_numbers.lap("foot_numbers:41")
		cells.assign(record["cells"])
	else:
		LapSpy_foot_numbers.lap("foot_numbers:43")
		for y: int in range(floori(centre.y - half.y + 0.5), ceili(centre.y + half.y - 0.5) + 1):
			LapSpy_foot_numbers.lap("foot_numbers:44")
			for x: int in range(floori(centre.x - half.x + 0.5), ceili(centre.x + half.x - 0.5) + 1):
				LapSpy_foot_numbers.lap("foot_numbers:45")
				cells.append(Vector3i(x, y, outside_cell.z))
	LapSpy_foot_numbers.lap("foot_numbers:46")
	cells = FootRead.ground_cells(layout, space, cells)
	LapSpy_foot_numbers.lap("foot_numbers:47")
	var roads: Dictionary = {} if display == "miniature" \
		else GroundTable.foot_roads(cells, FootRead.beside_rooms(layout, cells, parent), GroundTable.data_roads(catalogue))
	LapSpy_foot_numbers.lap("foot_numbers:49")
	var land_owned: bool = parent == MapLayout.WORLD and FootRead.land_owns_foot(layout, space, cells)
	LapSpy_foot_numbers.lap("foot_numbers:50")
	return {"space": space, "display": display, "parent": parent, "terrain": terrain, "tint": tint, "blend": blend, "cells": cells,
		"roads": roads, "land_owned": land_owned}

static func cell_numbers(catalogue: MapCatalogue, shown: Dictionary, cell: Vector3i) -> Dictionary:
	LapSpy_foot_numbers.lap("foot_numbers:54")
	var layout: MapLayout = catalogue.layout
	LapSpy_foot_numbers.lap("foot_numbers:55")
	var parent: StringName = shown["parent"]
	LapSpy_foot_numbers.lap("foot_numbers:56")
	var display: String = shown["display"]
	LapSpy_foot_numbers.lap("foot_numbers:57")
	if parent == MapLayout.WORLD and display != "miniature" and (bool(shown["land_owned"]) or layout.ground.owns(Vector2i(cell.x, cell.y))):
		LapSpy_foot_numbers.lap("foot_numbers:58")
		return {}
	LapSpy_foot_numbers.lap("foot_numbers:59")
	var widths := Vector4.ZERO
	LapSpy_foot_numbers.lap("foot_numbers:60")
	var styles := Vector4.ZERO
	LapSpy_foot_numbers.lap("foot_numbers:61")
	var painted: Color = (shown["roads"] as Dictionary).get(cell, Color(0, 0, 0, 0))
	LapSpy_foot_numbers.lap("foot_numbers:62")
	for side: int in range(4):
		LapSpy_foot_numbers.lap("foot_numbers:63")
		if painted[side] <= 0.0:
			LapSpy_foot_numbers.lap("foot_numbers:64")
			continue
		LapSpy_foot_numbers.lap("foot_numbers:65")
		widths[side] = painted[side]
		LapSpy_foot_numbers.lap("foot_numbers:66")
		for room: String in layout.rooms_at(parent, cell + Grid.OFFSETS[side]):
			LapSpy_foot_numbers.lap("foot_numbers:67")
			var road: Dictionary = BakedRooms.exit_record(catalogue, room, Grid.SIDES[(side + 2) % 4], "road")
			LapSpy_foot_numbers.lap("foot_numbers:68")
			if not road.is_empty():
				LapSpy_foot_numbers.lap("foot_numbers:69")
				styles[side] = float(RoadLines.STYLE_IDS[road["style"]])
	LapSpy_foot_numbers.lap("foot_numbers:70")
	var baked: Dictionary = {}
	LapSpy_foot_numbers.lap("foot_numbers:71")
	var sides := Vector4.ZERO
	LapSpy_foot_numbers.lap("foot_numbers:72")
	var grounds := PackedColorArray()
	LapSpy_foot_numbers.lap("foot_numbers:73")
	if bool(shown["blend"]):
		LapSpy_foot_numbers.lap("foot_numbers:74")
		baked = FootRead.rim(layout, StringName(shown["space"]), cell)
		LapSpy_foot_numbers.lap("foot_numbers:75")
		sides = baked.get("s", Vector4.ZERO)
		LapSpy_foot_numbers.lap("foot_numbers:76")
		grounds = baked.get("g", PackedColorArray())
	LapSpy_foot_numbers.lap("foot_numbers:77")
	return {"widths": widths, "styles": styles, "sides": sides, "grounds": grounds, "baked": baked}

static func held_of(shown: Dictionary, cell: Vector3i, numbers: Dictionary) -> Dictionary:
	LapSpy_foot_numbers.lap("foot_numbers:80")
	var held: Dictionary = held_with(GroundKinds.TYPES.get(str(shown["terrain"]), 0), shown["tint"], cell, numbers)
	LapSpy_foot_numbers.lap("foot_numbers:81")
	if bool(shown.get("blend", false)):
		LapSpy_foot_numbers.lap("foot_numbers:82")
		held[FloorLook.WEATHERED] = true
	LapSpy_foot_numbers.lap("foot_numbers:83")
	return held

static func held_with(terrain_type: int, tint: Color, cell: Vector3i, numbers: Dictionary) -> Dictionary:
	LapSpy_foot_numbers.lap("foot_numbers:86")
	var held: Dictionary = {"key": GroundProducer.LAND if terrain_type < GroundKinds.TYPES["WATER"] else GroundProducer.WATER,
		"hidden": false, "lift": 0.0, "ground_color": tint, "terrain_type": terrain_type,
		"map_origin": Vector2(cell.x, -cell.y) * Grid.SIZE, "road_widths": numbers["widths"], "edge_widths": numbers["widths"],
		"road_styles": numbers["styles"]}
	LapSpy_foot_numbers.lap("foot_numbers:90")
	if numbers["sides"] != Vector4.ZERO:
		LapSpy_foot_numbers.lap("foot_numbers:91")
		held["land_sides"] = numbers["sides"]
		LapSpy_foot_numbers.lap("foot_numbers:92")
		held["land_round"] = GroundKinds.LAND_ROUND
	LapSpy_foot_numbers.lap("foot_numbers:93")
	if not (numbers["grounds"] as PackedColorArray).is_empty():
		LapSpy_foot_numbers.lap("foot_numbers:94")
		held["cell_blend"] = true
		LapSpy_foot_numbers.lap("foot_numbers:95")
		held["cell_grounds"] = numbers["grounds"]
	LapSpy_foot_numbers.lap("foot_numbers:96")
	return held

static func key_of(space: StringName, cell: Vector3i) -> String:
	LapSpy_foot_numbers.lap("foot_numbers:99")
	return "space:%s#%d,%d,%d" % [space, cell.x, cell.y, cell.z]

static func rows(catalogue: MapCatalogue, overlay: MapOverlay) -> Array:
	LapSpy_foot_numbers.lap("foot_numbers:102")
	var found: Array = []
	LapSpy_foot_numbers.lap("foot_numbers:103")
	var layout: MapLayout = catalogue.layout
	LapSpy_foot_numbers.lap("foot_numbers:104")
	for space: StringName in SpaceRead.space_ids(layout):
		LapSpy_foot_numbers.lap("foot_numbers:105")
		var display: String = display_of(layout, space)
		LapSpy_foot_numbers.lap("foot_numbers:106")
		if not lays(catalogue, space, display):
			LapSpy_foot_numbers.lap("foot_numbers:107")
			continue
		LapSpy_foot_numbers.lap("foot_numbers:108")
		var shown: Dictionary = laid(catalogue, overlay, space, display)
		LapSpy_foot_numbers.lap("foot_numbers:109")
		for cell: Vector3i in shown["cells"]:
			LapSpy_foot_numbers.lap("foot_numbers:110")
			var numbers: Dictionary = cell_numbers(catalogue, shown, cell)
			LapSpy_foot_numbers.lap("foot_numbers:111")
			if numbers.is_empty():
				LapSpy_foot_numbers.lap("foot_numbers:112")
				continue
			LapSpy_foot_numbers.lap("foot_numbers:113")
			var made: Dictionary = FloorNumbers.entry_of(held_of(shown, cell, numbers))
			LapSpy_foot_numbers.lap("foot_numbers:114")
			if made.is_empty():
				LapSpy_foot_numbers.lap("foot_numbers:115")
				continue
			LapSpy_foot_numbers.lap("foot_numbers:116")
			made["asks"] = []
			LapSpy_foot_numbers.lap("foot_numbers:117")
			made["others"] = []
			LapSpy_foot_numbers.lap("foot_numbers:118")
			found.append({"id": key_of(space, cell), "frame": str(shown["parent"]), "storey": cell.z, "cell": [cell.x, cell.y], "numbers": made})
	LapSpy_foot_numbers.lap("foot_numbers:119")
	return found
