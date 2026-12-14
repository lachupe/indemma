class_name RoomRowsFile
extends RefCounted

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
	var made := RoomRowsFile.new()
	made.rooms = held.get(ROOMS, {})
	made.feet = held.get(FEET, {})
	var keys: Array = (held.get(PATHS, {}) as Dictionary).keys()
	keys.sort()
	for key: Variant in keys:
		made.paths.append(held[PATHS][key])
	made.rank_count = int(held.get(RANK_COUNT, 0))
	made.paths_drawn = bool(held.get(PATHS_DRAWN, false))
	return made


static func open(folder: String) -> RoomRowsFile:
	var path: String = folder.path_join(FILE)
	if not FileAccess.file_exists(path):
		push_error("RoomRowsFile: no %s: %s" % [path, WRITER])
		return null
	var rows: WorldRows = WorldRows.open(path, WRITER)
	if rows == null:
		return null
	var held: Dictionary = {RANK_COUNT: rows.head(RANK_COUNT), PATHS_DRAWN: rows.head(PATHS_DRAWN)}
	for table: String in [ROOMS, FEET, PATHS]:
		var records: Dictionary = {}
		for key: Variant in rows.keys(table):
			records[str(key)] = rows.row(table, str(key))
		rows.forget(table)
		held[table] = records
	return of(held)


func state() -> Dictionary:
	var keyed: Dictionary = {}
	for at: int in range(paths.size()):
		keyed["%06d" % at] = paths[at]
	return {RANK_COUNT: rank_count, PATHS_DRAWN: paths_drawn, ROOMS: rooms, FEET: feet, PATHS: keyed}


func _room(id: String) -> Dictionary:
	return rooms.get(id, {})


func tile_ground(id: String) -> Array:
	var record: Dictionary = _room(id)
	return [record.get(TINT, Color(Vocab.ground_colour_none())), int(record.get(KIND, 0)), record.get(WIDTHS, Color(0, 0, 0, 0)),
		record.has(SECRET_SIDES)]


func secret_sides(id: String) -> int:
	return int(_room(id).get(SECRET_SIDES, 0))


func road_offsets(id: String) -> PackedByteArray:
	var found: Variant = _room(id).get(OFFSETS)
	return found if found is PackedByteArray else PackedByteArray()


func road_cell(id: String) -> Variant:
	return _room(id).get(ROAD_CELL)


func road_snapshot(id: String) -> Dictionary:
	var found: Variant = _room(id).get(SNAPSHOT)
	return found if found is Dictionary else {}


func behind(id: String) -> bool:
	return bool(_room(id).get(BEHIND, false))


func foot_hidden(space: StringName) -> bool:
	return bool((feet.get(str(space), {}) as Dictionary).get(HIDDEN, false))


func foot(space: StringName, drawn: bool) -> Dictionary:
	var record: Dictionary = feet.get(str(space), {})
	var cells: Array = record.get("cells", [])
	return {"space": space, "cells": cells.duplicate(), "rects": record.get("rects", []), "blend": record.get("blend", false),
		"drawn": drawn, "paint": record.get("paint", false), "colour": record.get("colour", Color(Vocab.ground_colour_none())),
		"kind": int(record.get("kind", 0)), "beside": record.get("beside", [])}


func rank(id: String) -> int:
	return int(_room(id).get(RANK, -1))


func listed_storey(id: String) -> int:
	return int(_room(id).get(STOREY, GroundKinds.NOT_LISTED))


func rect(id: String) -> Rect2:
	var found: Variant = _room(id).get(RECT)
	return found if found is Rect2 else Rect2()


func level_rooms() -> Dictionary[int, PackedStringArray]:
	var by_storey: Dictionary[int, Array] = {}
	for id: String in rooms:
		var storey: int = listed_storey(id)
		if storey == GroundKinds.NOT_LISTED:
			continue
		if not by_storey.has(storey):
			by_storey[storey] = []
		by_storey[storey].append([rank(id), id])
	var found: Dictionary[int, PackedStringArray] = {}
	for storey: int in by_storey:
		var ranked: Array = by_storey[storey]
		ranked.sort()
		var ids := PackedStringArray()
		for entry: Array in ranked:
			ids.append(entry[1])
		found[storey] = ids
	return found
