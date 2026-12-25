# tier: fast
extends "res://tests/test_support.gd"

const WEST: int = -1
const NORTH: int = 5
const ACROSS: int = 8
const DOWN: int = 8

var failed: bool = false


func way(to: String, secret: bool = false) -> Dictionary:
	return {"flags": ["EXIT", "DOOR"] if secret else ["EXIT"], "outgoing": [to], "door_flags": ["HIDDEN"] if secret else []}


func graph() -> RoomTable:
	var made := RoomTable.new()
	var given: Dictionary = {
		"w1": {"exits": {"east": way("w2"), "south": way("d")}},
		"w2": {"exits": {"west": way("w1"), "east": way("w3")}},
		"w3": {"exits": {"west": way("w2"), "east": way("h1", true)}},
		"h1": {"exits": {"west": way("w3", true), "east": way("h2")}},
		"h2": {"exits": {"west": way("h1"), "north": way("h3")}},
		"h3": {"exits": {"south": way("h2")}},
		"d": {"exits": {"north": way("w1", true), "east": way("w2")}},
		"z1": {"exits": {"east": way("z2")}},
		"z2": {"exits": {"west": way("z1")}},
	}
	for id: String in given:
		made.add(room_record(id, given[id]))
	return made


func cell_rect(x: int, y: int) -> Rect2:
	return Rect2(x - 0.5, y - 0.5, 1.0, 1.0)


func room(rank: int, x: int, y: int, roads: Color, extra: Dictionary = {}) -> Dictionary:
	var record: Dictionary = {RoomRowsFile.RANK: rank, RoomRowsFile.STOREY: 0, RoomRowsFile.RECT: cell_rect(x, y),
		RoomRowsFile.TINT: Color(0.4, 0.6, 0.2), RoomRowsFile.KIND: 1, RoomRowsFile.WIDTHS: roads}
	record.merge(extra, true)
	return record


func foot(x: int, y: int, hidden: bool) -> Dictionary:
	var record: Dictionary = {"cells": [Vector3i(x, y, 0)], "rects": [cell_rect(x, y)], "blend": false, "paint": true,
		"colour": Color(0.5, 0.5, 0.5), "kind": 1, "watch": PackedStringArray(), "beside": [[[], [], [], []]]}
	if hidden:
		record[RoomRowsFile.HIDDEN] = true
	return record


func path(from: String, to: String, doors: Array, x: int, y: int) -> Dictionary:
	return {"from": from, "to": to, "doors": doors, "cells": [Vector2i(x, y)], "roads": PackedColorArray([Color(0.3, 0, 0.3, 0)]),
		"offsets": [PackedByteArray([128, 128, 128, 128])]}


func rows() -> RoomRowsFile:
	var road := Color(0.5, 0.0, 0.5, 0.0)
	return RoomRowsFile.of({RoomRowsFile.RANK_COUNT: 3, RoomRowsFile.PATHS_DRAWN: true,
		RoomRowsFile.ROOMS: {"a": room(0, 0, 0, road), "b": room(1, 2, 0, road, {RoomRowsFile.BEHIND: true}),
			"c": room(2, 4, 0, road, {RoomRowsFile.SECRET_SIDES: 1, RoomRowsFile.KIND: GroundKinds.TYPES["SHALLOW"]})},
		RoomRowsFile.FEET: {"open_space": foot(0, 2, false), "hidden_space": foot(2, 2, true)},
		RoomRowsFile.PATHS: {"0": path("a", "c", [["a", "east"]], 0, 4), "1": path("a", "c", [], 4, 4)}})


func base_of(source: RoomRowsFile, sight: GroundSight) -> GroundRaster.Base:
	var table: GroundTable = GroundTable.of_rows(source, func(id: String) -> float: return 0.2 if id == "c" else 1.0)
	var input: GroundRaster.BaseInput = GroundRaster.input_of(table, GroundInput.of_rows(source, table), source, sight,
		Rect2i(WEST, NORTH, ACROSS, DOWN), source.paths_drawn)
	input.mipmaps = false
	return GroundRaster.build(input)["base"]


func at(x: int, y: int) -> int:
	return (NORTH - y) * ACROSS + (x - WEST)


func reaches(base: GroundRaster.Base, x: int, y: int) -> bool:
	var any: bool = false
	var index: int = at(x, y)
	for k: int in range(4):
		any = any or base.grounds[index * 4 + k] != 0 or base.roads[index * 4 + k] != 0
	var stride: int = ACROSS * GroundRaster.MASK_TEXELS
	for b: int in range(GroundRaster.MASK_TEXELS):
		for a: int in range(GroundRaster.MASK_TEXELS):
			var texel: int = ((NORTH - y) * GroundRaster.MASK_TEXELS + b) * stride + (x - WEST) * GroundRaster.MASK_TEXELS + a
			any = any or base.mask[texel] != 0
	return any


func run() -> void:
	var behind: Dictionary[String, bool] = GroundModel.behind_rooms(graph())
	check(behind.has("h1") and behind.has("h2") and behind.has("h3"),
		"a hidden area of several rooms behind one secret door is wholly behind, its rooms without a secret door too: %s" % [behind.keys()])
	check(not behind.has("d"), "a room with a secret door but an open way in is not behind")
	check(not behind.has("w1") and not behind.has("w3") and not behind.has("z1") and not behind.has("z2"),
		"the world's rooms and a zone with no secret link are open: %s" % [behind.keys()])
	check_eq(behind.size(), 3, "only the hidden area is behind")

	var source: RoomRowsFile = rows()
	var far: GroundRaster.Base = base_of(source, GroundSight.far(source))
	for id: String in source.rooms:
		if source.behind(id):
			var cell: Vector2 = source.rect(id).get_center()
			check(not far.drawn_rooms.has(id) and not reaches(far, roundi(cell.x), roundi(cell.y)),
				"no row of a room behind a secret way reaches a far tile: %s" % id)
	check(far.drawn_rooms.has("a") and reaches(far, 0, 0), "an open room is drawn on a far tile")
	var c: int = at(4, 0)
	check(far.roads[c * 4] == 0 and far.roads[c * 4 + 2] != 0, "a secret side's road is not drawn, the open side's is: %d %d"
		% [far.roads[c * 4], far.roads[c * 4 + 2]])
	var shallow: int = GroundKinds.TYPES["SHALLOW"]
	check_eq(far.grounds[c * 4 + 3], GroundRaster.ROOM_KIND_STEP * (shallow + 1) + 2,
		"a shallow's ground byte carries its marshiness in tenths over its kind")
	check_eq(far.grounds[at(0, 0) * 4 + 3], GroundRaster.ROOM_KIND_STEP * 2, "a room of another kind carries its kind alone")
	check(far.drawn_spaces.has(&"open_space") and not far.drawn_spaces.has(&"hidden_space") and not reaches(far, 2, 2),
		"a foot whose way in is secret is not drawn: %s" % [far.drawn_spaces.keys()])
	check(far.grounds[at(0, 4) * 4 + 3] != GroundRaster.PATH_MARK and far.grounds[at(4, 4) * 4 + 3] == GroundRaster.PATH_MARK,
		"a path through a secret door is not drawn, an open one is")

	var everything: GroundRaster.Base = base_of(source, GroundSight.live(false, {}, {}, Callable()))
	check(everything.drawn_rooms.has("b") and reaches(everything, 2, 0) and everything.roads[c * 4] != 0
		and everything.drawn_spaces.has(&"hidden_space"), "with Discovery off the same rows draw every room, side and foot")
	end_test(1 if failed else 0)
