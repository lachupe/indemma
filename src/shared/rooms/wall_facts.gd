class_name WallFacts
extends RefCounted

const FILE: String = BakeFolder.WALL_FACTS
const HELD: StringName = &"wall_facts"
const FORMAT: String = "wall_facts"
const VERSION: int = 1
const WAYS_OF_ROOM: int = 8
const CELL: int = 3
const DIRECTIONS: Array[String] = ["north", "south", "east", "west", "up", "down"]

class Asked:
	extends RefCounted
	var from := PackedInt32Array([0])
	var held := PackedInt32Array()

	func end_row() -> void:
		from.append(held.size())

	func none(row: int) -> bool:
		return from[row] == from[row + 1]

	func of_row(row: int) -> PackedInt32Array:
		return held.slice(from[row], from[row + 1])

	func to_value() -> Dictionary:
		return {"from": from, "held": held}

	func take(said: Dictionary, count: int) -> bool:
		if not said.get("from") is PackedInt32Array or not said.get("held") is PackedInt32Array:
			return false
		from = said["from"]
		held = said["held"]
		if from.size() != count + 1 or from[0] != 0 or from[count] != held.size():
			return false
		for row: int in count:
			if from[row + 1] < from[row]:
				return false
		return true

var columns := WallColumns.new()
var arrivals := PackedStringArray()
var error: String = ""
var left_out: Dictionary[String, String] = {}
var _rooms := Asked.new()
var _ways := Asked.new()
var _cells := Asked.new()
var _layout_version: int = -1
var _map_revision: int = -1

static func held_on(catalogue: MapCatalogue) -> WallFacts:
	return catalogue.get_meta(HELD) as WallFacts if catalogue.has_meta(HELD) else null

func make(catalogue: MapCatalogue, overlay: MapOverlay, solid: PackedStringArray) -> void:
	var asked: UnfoundWays = catalogue.knowledge() as UnfoundWays
	assert(asked != null, "the walls' facts are made of a map that begins with UnfoundWays")
	arrivals = solid
	arrivals.sort()
	ArrivalWalls.hold(catalogue, arrivals)
	columns.lay_out(catalogue.room_table.ids())
	for id: String in columns.ids():
		if catalogue.placed(id):
			asked.ask_for(catalogue, id)
			var made: RoomWalls = ShellFacts.of(catalogue, overlay, id)
			if not _note(asked):
				left_out[id] = asked.beyond
			else:
				columns.keep(id, made)
		_rooms.end_row()
		_ways.end_row()
		_cells.end_row()

func _note(asked: UnfoundWays) -> bool:
	var rooms := PackedInt32Array()
	for id: String in asked.rooms:
		var row: int = columns.row_of(id)
		if row < 0:
			asked.beyond = "whether %s is drawn, which the map does not hold" % id
		rooms.append(row)
	var ways := PackedInt32Array()
	for way: Array in asked.ways:
		ways.append(columns.row_of(str(way[0])) * WAYS_OF_ROOM + DIRECTIONS.find(str(way[1])))
	if not asked.beyond.is_empty():
		return false
	rooms.sort()
	ways.sort()
	_rooms.held.append_array(rooms)
	_ways.held.append_array(ways)
	var cells: Array[Vector3i] = asked.cells.keys()
	cells.sort()
	for cell: Vector3i in cells:
		_cells.held.append_array([cell.x, cell.y, cell.z])
	return true

func to_value() -> Dictionary:
	return {"format": FORMAT, "version": VERSION, "arrivals": arrivals, "columns": columns.to_value(),
		"rooms": _rooms.to_value(), "ways": _ways.to_value(), "cells": _cells.to_value()}

func bytes() -> PackedByteArray:
	var payload: PackedByteArray = var_to_bytes(to_value())
	var out := PackedByteArray()
	out.resize(CompressedFile.WORD)
	out.encode_u32(0, payload.size())
	out.append_array(payload)
	return CompressedFile.packed(out)

static func read(path: String) -> WallFacts:
	var facts := WallFacts.new()
	var file: CompressedFile = CompressedFile.read(path)
	facts.error = file.error if not file.error.is_empty() else facts.take(file.value)
	if not facts.error.is_empty():
		facts.error = "the rooms' wall facts, %s: %s; run the bake" % [path, facts.error]
	return facts

func take(value: Variant) -> String:
	var said: Dictionary = TypedRead.dict_of(value)
	if TypedRead.text(said, "format") != FORMAT:
		return "is no file of wall facts"
	if TypedRead.int_of(said, "version") != VERSION:
		return "is of version %d, the game reads %d" % [TypedRead.int_of(said, "version"), VERSION]
	var why: String = columns.take(TypedRead.dict(said, "columns"))
	if not why.is_empty():
		return why
	if not said.get("arrivals") is PackedStringArray:
		return "holds no list of arrival walls"
	arrivals = said["arrivals"]
	var count: int = columns.size()
	if not _rooms.take(TypedRead.dict(said, "rooms"), count) or not _ways.take(TypedRead.dict(said, "ways"), count) \
			or not _cells.take(TypedRead.dict(said, "cells"), count):
		return "is damaged: the questions of its rooms do not add up"
	for row: int in _rooms.held:
		if row < 0 or row >= count:
			return "is damaged: a question names a room it does not hold"
	for way: int in _ways.held:
		if way < 0 or way >= count * WAYS_OF_ROOM or way % WAYS_OF_ROOM >= DIRECTIONS.size():
			return "is damaged: a question names a way it does not hold"
	for at: int in _cells.from:
		if at % CELL != 0:
			return "is damaged: its cells are not whole"
	return ""

static func open(catalogue: MapCatalogue) -> String:
	var facts: WallFacts = read(MapBake.in_map(catalogue, FILE))
	if not facts.error.is_empty():
		return facts.error
	return facts.hold_on(catalogue)

func hold_on(catalogue: MapCatalogue) -> String:
	if not columns.lists(catalogue.room_table.ids()):
		return "the rooms' wall facts were made for another map: run the bake"
	_layout_version = catalogue.layout.version
	_map_revision = catalogue.room_table.revision
	ArrivalWalls.hold(catalogue, arrivals)
	catalogue.set_meta(HELD, self)
	return ""

func stands(catalogue: MapCatalogue, overlay: MapOverlay) -> bool:
	return _layout_version == catalogue.layout.version and _map_revision == catalogue.room_table.revision \
		and not overlay.look_rule.is_valid() and overlay.looks == BakedRooms.looks(catalogue)

func fits(catalogue: MapCatalogue, id: String) -> bool:
	var row: int = columns.row_of(id)
	if row < 0 or not columns.made(row):
		return false
	var knowledge: WayKnowledge = catalogue.knowledge()
	if not knowledge.discovering():
		return _ways.none(row)
	for way: int in _ways.of_row(row):
		if not knowledge.way_unknown(catalogue, columns.id_at(way / WAYS_OF_ROOM), DIRECTIONS[way % WAYS_OF_ROOM]):
			return false
	for other: int in _rooms.of_row(row):
		if not knowledge.drawn(columns.id_at(other)):
			return false
	var cells: PackedInt32Array = _cells.of_row(row)
	var frame: StringName = catalogue.layout.frame_of(id)
	for at: int in range(0, cells.size(), CELL):
		if not knowledge.building_drawn(catalogue, frame, Vector3i(cells[at], cells[at + 1], cells[at + 2])):
			return false
	return true

func walls(catalogue: MapCatalogue, id: String) -> RoomWalls:
	return columns.walls(id) if fits(catalogue, id) else null

func asked_ways(id: String) -> Array[Array]:
	var found: Array[Array] = []
	var row: int = columns.row_of(id)
	if row >= 0:
		for way: int in _ways.of_row(row):
			found.append([columns.id_at(way / WAYS_OF_ROOM), DIRECTIONS[way % WAYS_OF_ROOM]])
	return found

func doubtful(catalogue: MapCatalogue) -> Array[String]:
	var found: Array[String] = []
	var knowledge: WayKnowledge = catalogue.knowledge()
	var discovering: bool = knowledge.discovering()
	for row: int in columns.size():
		if columns.made(row) and _ways.none(row) and (not discovering or _rooms.none(row) and _cells.none(row)):
			continue
		var id: String = columns.id_at(row)
		if catalogue.drawn(id):
			found.append(id)
	return found
