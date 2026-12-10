class_name LandCellFacts
extends RefCounted

const FILE: String = "land_cells.bin"
const SEA: int = 1
const LAND: int = 2

var west: int = 0
var north: int = 0
var width: int = 0
var height: int = 0
var bits: PackedByteArray = PackedByteArray()

static func read(folder: String, spec: Variant, box: Dictionary) -> Dictionary:
	if not spec is Dictionary:
		return {"facts": null, "reason": "%s: world.json names no land_cells (land_cells.bin, FEAT.586): rebake it" % folder}
	var west_of: int = int(box.get("west", 0))
	var north_of: int = int(box.get("north", -1))
	var wide: int = int(box.get("east", -1)) - west_of + 1
	var deep: int = north_of - int(box.get("south", 0)) + 1
	if int((spec as Dictionary).get("width", 0)) != wide or int((spec as Dictionary).get("height", 0)) != deep:
		return {"facts": null, "reason": "%s: land_cells is %d x %d, not the box's %d x %d" % [folder, int((spec as Dictionary).get("width", 0)),
			int((spec as Dictionary).get("height", 0)), wide, deep]}
	var read_file: Dictionary = BakedFile.read(folder, spec as Dictionary, BakedFile.R8, FILE)
	if read_file["image"] == null:
		return {"facts": null, "reason": str(read_file["reason"])}
	var made := LandCellFacts.new()
	made.west = west_of
	made.north = north_of
	made.width = wide
	made.height = deep
	made.bits = (read_file["image"] as Image).get_data()
	return {"facts": made, "reason": ""}

func at(x: int, y: int) -> int:
	var i: int = x - west
	var j: int = north - y
	if i < 0 or j < 0 or i >= width or j >= height:
		return 0
	return bits[j * width + i]

func sea(x: int, y: int) -> bool:
	return (at(x, y) & SEA) != 0

func land(x: int, y: int) -> bool:
	return (at(x, y) & LAND) != 0
