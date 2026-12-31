class_name LandCellFacts
extends RefCounted
const LapSpy_land_cell_facts = preload("res://tools/lap_spy.gd")

const FILE: String = "land_cells.bin"
const SEA: int = 1
const LAND: int = 2

var west: int = 0
var north: int = 0
var width: int = 0
var height: int = 0
var bits: PackedByteArray = PackedByteArray()

static func read(folder: String, spec: Variant, box: Dictionary) -> Dictionary:
	LapSpy_land_cell_facts.lap("land_cell_facts:15")
	if not spec is Dictionary:
		LapSpy_land_cell_facts.lap("land_cell_facts:16")
		return {"facts": null, "reason": "%s: world.json names no land_cells (land_cells.bin, FEAT.586): rebake it" % folder}
	LapSpy_land_cell_facts.lap("land_cell_facts:17")
	var west_of: int = int(box.get("west", 0))
	LapSpy_land_cell_facts.lap("land_cell_facts:18")
	var north_of: int = int(box.get("north", -1))
	LapSpy_land_cell_facts.lap("land_cell_facts:19")
	var wide: int = int(box.get("east", -1)) - west_of + 1
	LapSpy_land_cell_facts.lap("land_cell_facts:20")
	var deep: int = north_of - int(box.get("south", 0)) + 1
	LapSpy_land_cell_facts.lap("land_cell_facts:21")
	if int((spec as Dictionary).get("width", 0)) != wide or int((spec as Dictionary).get("height", 0)) != deep:
		LapSpy_land_cell_facts.lap("land_cell_facts:22")
		return {"facts": null, "reason": "%s: land_cells is %d x %d, not the box's %d x %d" % [folder, int((spec as Dictionary).get("width", 0)),
			int((spec as Dictionary).get("height", 0)), wide, deep]}
	LapSpy_land_cell_facts.lap("land_cell_facts:24")
	var read_file: Dictionary = BakedFile.read(folder, spec as Dictionary, BakedFile.R8, FILE)
	LapSpy_land_cell_facts.lap("land_cell_facts:25")
	if read_file["image"] == null:
		LapSpy_land_cell_facts.lap("land_cell_facts:26")
		return {"facts": null, "reason": str(read_file["reason"])}
	LapSpy_land_cell_facts.lap("land_cell_facts:27")
	var made := LandCellFacts.new()
	LapSpy_land_cell_facts.lap("land_cell_facts:28")
	made.west = west_of
	LapSpy_land_cell_facts.lap("land_cell_facts:29")
	made.north = north_of
	LapSpy_land_cell_facts.lap("land_cell_facts:30")
	made.width = wide
	LapSpy_land_cell_facts.lap("land_cell_facts:31")
	made.height = deep
	LapSpy_land_cell_facts.lap("land_cell_facts:32")
	made.bits = (read_file["image"] as Image).get_data()
	LapSpy_land_cell_facts.lap("land_cell_facts:33")
	return {"facts": made, "reason": ""}

func at(x: int, y: int) -> int:
	LapSpy_land_cell_facts.lap("land_cell_facts:36")
	var i: int = x - west
	LapSpy_land_cell_facts.lap("land_cell_facts:37")
	var j: int = north - y
	LapSpy_land_cell_facts.lap("land_cell_facts:38")
	if i < 0 or j < 0 or i >= width or j >= height:
		LapSpy_land_cell_facts.lap("land_cell_facts:39")
		return 0
	LapSpy_land_cell_facts.lap("land_cell_facts:40")
	return bits[j * width + i]

func sea(x: int, y: int) -> bool:
	LapSpy_land_cell_facts.lap("land_cell_facts:43")
	return (at(x, y) & SEA) != 0

func land(x: int, y: int) -> bool:
	LapSpy_land_cell_facts.lap("land_cell_facts:46")
	return (at(x, y) & LAND) != 0
