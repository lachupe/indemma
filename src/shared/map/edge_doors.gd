class_name EdgeDoors
extends RefCounted
const LapSpy_edge_doors = preload("res://tools/lap_spy.gd")

const SECTION: String = "doors"
const HELD: StringName = &"edge_doors"
const LOOK: String = "look"

var faces: Dictionary = {}
var rows: WorldRows = null

static func of_table(table: Dictionary) -> EdgeDoors:
	LapSpy_edge_doors.lap("edge_doors:12")
	var made := EdgeDoors.new()
	LapSpy_edge_doors.lap("edge_doors:13")
	var section: Variant = table.get(SECTION, {})
	LapSpy_edge_doors.lap("edge_doors:14")
	made.faces = section if section is Dictionary else {}
	LapSpy_edge_doors.lap("edge_doors:15")
	return made

static func of_rows(table: WorldRows) -> EdgeDoors:
	LapSpy_edge_doors.lap("edge_doors:18")
	var made := EdgeDoors.new()
	LapSpy_edge_doors.lap("edge_doors:19")
	made.rows = table
	LapSpy_edge_doors.lap("edge_doors:20")
	return made

static func install(catalogue: MapCatalogue, table: Dictionary) -> EdgeDoors:
	LapSpy_edge_doors.lap("edge_doors:23")
	var made: EdgeDoors = of_table(table)
	LapSpy_edge_doors.lap("edge_doors:24")
	catalogue.set_meta(HELD, made)
	LapSpy_edge_doors.lap("edge_doors:25")
	return made

static func of(catalogue: MapCatalogue) -> EdgeDoors:
	LapSpy_edge_doors.lap("edge_doors:28")
	if catalogue == null or not catalogue.has_meta(HELD):
		LapSpy_edge_doors.lap("edge_doors:29")
		return null
	LapSpy_edge_doors.lap("edge_doors:30")
	return catalogue.get_meta(HELD) as EdgeDoors

func has(id: String, direction: String) -> bool:
	LapSpy_edge_doors.lap("edge_doors:33")
	return rows.has(SECTION, id + ":" + direction) if rows != null else faces.has(id + ":" + direction)

func door(id: String, direction: String) -> Dictionary:
	LapSpy_edge_doors.lap("edge_doors:36")
	return rows.row(SECTION, id + ":" + direction) if rows != null else faces.get(id + ":" + direction, {})

func look_at(id: String, side: int) -> String:
	LapSpy_edge_doors.lap("edge_doors:39")
	if side < 0 or side >= Grid.SIDES.size():
		LapSpy_edge_doors.lap("edge_doors:40")
		return ""
	LapSpy_edge_doors.lap("edge_doors:41")
	return str(door(id, Grid.SIDES[side]).get(LOOK, ""))
