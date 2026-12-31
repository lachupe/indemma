class_name RoomRowsFile
extends RefCounted
const LapSpy_room_rows_file = preload("res://tools/lap_spy.gd")

const FILE: String = "room_rows.bin"
const ROOMS: String = "rooms"
const FEET: String = "feet"
const PATHS: String = "paths"
const RANK_COUNT: String = "rank_count"
const PATHS_DRAWN: String = "paths_drawn"
const WRITER: String = "run the bake; on a checkout whose store holds the layout's pieces: python3 -m bake.layout.transform_layout export --out=DIR"
const TINT: String = "tt"
const KIND: String = "tk"
const WIDTHS: String = "tw"
const SECRET_SIDES: String = "ts"
const OFFSETS: String = "ro"
const ROAD_CELL: String = "rc"
const SNAPSHOT: String = "rs"
const RANK: String = "k"
const STOREY: String = "z"
const RECT: String = "r"
const BEHIND: String = "b"
const HIDDEN: String = "hidden"

var rooms: Dictionary = {}
var feet: Dictionary = {}
var paths: Array[Dictionary] = []
var rank_count: int = 0
var paths_drawn: bool = false


static func of(held: Dictionary) -> RoomRowsFile:
	LapSpy_room_rows_file.lap("room_rows_file:32")
	var made := RoomRowsFile.new()
	LapSpy_room_rows_file.lap("room_rows_file:33")
	made.rooms = held.get(ROOMS, {})
	LapSpy_room_rows_file.lap("room_rows_file:34")
	made.feet = held.get(FEET, {})
	LapSpy_room_rows_file.lap("room_rows_file:35")
	var keys: Array = (held.get(PATHS, {}) as Dictionary).keys()
	LapSpy_room_rows_file.lap("room_rows_file:36")
	keys.sort()
	LapSpy_room_rows_file.lap("room_rows_file:37")
	for key: Variant in keys:
		LapSpy_room_rows_file.lap("room_rows_file:38")
		made.paths.append(held[PATHS][key])
	LapSpy_room_rows_file.lap("room_rows_file:39")
	made.rank_count = int(held.get(RANK_COUNT, 0))
	LapSpy_room_rows_file.lap("room_rows_file:40")
	made.paths_drawn = bool(held.get(PATHS_DRAWN, false))
	LapSpy_room_rows_file.lap("room_rows_file:41")
	return made


static func open(folder: String) -> RoomRowsFile:
	LapSpy_room_rows_file.lap("room_rows_file:45")
	var path: String = folder.path_join(FILE)
	LapSpy_room_rows_file.lap("room_rows_file:46")
	if not FileAccess.file_exists(path):
		LapSpy_room_rows_file.lap("room_rows_file:47")
		push_error("RoomRowsFile: no %s: %s" % [path, WRITER])
		LapSpy_room_rows_file.lap("room_rows_file:48")
		return null
	LapSpy_room_rows_file.lap("room_rows_file:49")
	var rows: WorldRows = WorldRows.open(path, WRITER)
	LapSpy_room_rows_file.lap("room_rows_file:50")
	if rows == null:
		LapSpy_room_rows_file.lap("room_rows_file:51")
		return null
	LapSpy_room_rows_file.lap("room_rows_file:52")
	var held: Dictionary = {RANK_COUNT: rows.head(RANK_COUNT), PATHS_DRAWN: rows.head(PATHS_DRAWN)}
	LapSpy_room_rows_file.lap("room_rows_file:53")
	for table: String in [ROOMS, FEET, PATHS]:
		LapSpy_room_rows_file.lap("room_rows_file:54")
		var records: Dictionary = {}
		LapSpy_room_rows_file.lap("room_rows_file:55")
		for key: Variant in rows.keys(table):
			LapSpy_room_rows_file.lap("room_rows_file:56")
			records[str(key)] = rows.row(table, str(key))
		LapSpy_room_rows_file.lap("room_rows_file:57")
		rows.forget(table)
		LapSpy_room_rows_file.lap("room_rows_file:58")
		held[table] = records
	LapSpy_room_rows_file.lap("room_rows_file:59")
	return of(held)


func state() -> Dictionary:
	LapSpy_room_rows_file.lap("room_rows_file:63")
	var keyed: Dictionary = {}
	LapSpy_room_rows_file.lap("room_rows_file:64")
	for at: int in range(paths.size()):
		LapSpy_room_rows_file.lap("room_rows_file:65")
		keyed["%06d" % at] = paths[at]
	LapSpy_room_rows_file.lap("room_rows_file:66")
	return {RANK_COUNT: rank_count, PATHS_DRAWN: paths_drawn, ROOMS: rooms, FEET: feet, PATHS: keyed}


func _room(id: String) -> Dictionary:
	LapSpy_room_rows_file.lap("room_rows_file:70")
	return rooms.get(id, {})


func tile_ground(id: String) -> Array:
	LapSpy_room_rows_file.lap("room_rows_file:74")
	var record: Dictionary = _room(id)
	LapSpy_room_rows_file.lap("room_rows_file:75")
	return [record.get(TINT, Color(Vocab.ground_colour_none())), int(record.get(KIND, 0)), record.get(WIDTHS, Color(0, 0, 0, 0)),
		record.has(SECRET_SIDES)]


func secret_sides(id: String) -> int:
	LapSpy_room_rows_file.lap("room_rows_file:80")
	return int(_room(id).get(SECRET_SIDES, 0))


func road_offsets(id: String) -> PackedByteArray:
	LapSpy_room_rows_file.lap("room_rows_file:84")
	var found: Variant = _room(id).get(OFFSETS)
	LapSpy_room_rows_file.lap("room_rows_file:85")
	return found if found is PackedByteArray else PackedByteArray()


func road_cell(id: String) -> Variant:
	LapSpy_room_rows_file.lap("room_rows_file:89")
	return _room(id).get(ROAD_CELL)


func road_snapshot(id: String) -> Dictionary:
	LapSpy_room_rows_file.lap("room_rows_file:93")
	var found: Variant = _room(id).get(SNAPSHOT)
	LapSpy_room_rows_file.lap("room_rows_file:94")
	return found if found is Dictionary else {}


func behind(id: String) -> bool:
	LapSpy_room_rows_file.lap("room_rows_file:98")
	return bool(_room(id).get(BEHIND, false))


func foot_hidden(space: StringName) -> bool:
	LapSpy_room_rows_file.lap("room_rows_file:102")
	return bool((feet.get(str(space), {}) as Dictionary).get(HIDDEN, false))


func foot(space: StringName, drawn: bool) -> Dictionary:
	LapSpy_room_rows_file.lap("room_rows_file:106")
	var record: Dictionary = feet.get(str(space), {})
	LapSpy_room_rows_file.lap("room_rows_file:107")
	var cells: Array = record.get("cells", [])
	LapSpy_room_rows_file.lap("room_rows_file:108")
	return {"space": space, "cells": cells.duplicate(), "rects": record.get("rects", []), "blend": record.get("blend", false),
		"drawn": drawn, "paint": record.get("paint", false), "colour": record.get("colour", Color(Vocab.ground_colour_none())),
		"kind": int(record.get("kind", 0)), "beside": record.get("beside", [])}


func rank(id: String) -> int:
	LapSpy_room_rows_file.lap("room_rows_file:114")
	return int(_room(id).get(RANK, -1))


func listed_storey(id: String) -> int:
	LapSpy_room_rows_file.lap("room_rows_file:118")
	return int(_room(id).get(STOREY, GroundKinds.NOT_LISTED))


func rect(id: String) -> Rect2:
	LapSpy_room_rows_file.lap("room_rows_file:122")
	var found: Variant = _room(id).get(RECT)
	LapSpy_room_rows_file.lap("room_rows_file:123")
	return found if found is Rect2 else Rect2()


func level_rooms() -> Dictionary[int, PackedStringArray]:
	LapSpy_room_rows_file.lap("room_rows_file:127")
	var by_storey: Dictionary[int, Array] = {}
	LapSpy_room_rows_file.lap("room_rows_file:128")
	for id: String in rooms:
		LapSpy_room_rows_file.lap("room_rows_file:129")
		var storey: int = listed_storey(id)
		LapSpy_room_rows_file.lap("room_rows_file:130")
		if storey == GroundKinds.NOT_LISTED:
			LapSpy_room_rows_file.lap("room_rows_file:131")
			continue
		LapSpy_room_rows_file.lap("room_rows_file:132")
		if not by_storey.has(storey):
			LapSpy_room_rows_file.lap("room_rows_file:133")
			by_storey[storey] = []
		LapSpy_room_rows_file.lap("room_rows_file:134")
		by_storey[storey].append([rank(id), id])
	LapSpy_room_rows_file.lap("room_rows_file:135")
	var found: Dictionary[int, PackedStringArray] = {}
	LapSpy_room_rows_file.lap("room_rows_file:136")
	for storey: int in by_storey:
		LapSpy_room_rows_file.lap("room_rows_file:137")
		var ranked: Array = by_storey[storey]
		LapSpy_room_rows_file.lap("room_rows_file:138")
		ranked.sort()
		LapSpy_room_rows_file.lap("room_rows_file:139")
		var ids := PackedStringArray()
		LapSpy_room_rows_file.lap("room_rows_file:140")
		for entry: Array in ranked:
			LapSpy_room_rows_file.lap("room_rows_file:141")
			ids.append(entry[1])
		LapSpy_room_rows_file.lap("room_rows_file:142")
		found[storey] = ids
	LapSpy_room_rows_file.lap("room_rows_file:143")
	return found
