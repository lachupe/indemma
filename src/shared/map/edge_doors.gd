class_name EdgeDoors
extends RefCounted

const SECTION: String = "doors"
const HELD: StringName = &"edge_doors"
const LOOK: String = "look"

var faces: Dictionary = {}

static func of_table(table: Dictionary) -> EdgeDoors:
	var made := EdgeDoors.new()
	var section: Variant = table.get(SECTION, {})
	made.faces = section if section is Dictionary else {}
	return made

static func install(catalogue: MapCatalogue, table: Dictionary) -> EdgeDoors:
	var made: EdgeDoors = of_table(table)
	catalogue.set_meta(HELD, made)
	return made

static func of(catalogue: MapCatalogue) -> EdgeDoors:
	if catalogue == null or not catalogue.has_meta(HELD):
		return null
	return catalogue.get_meta(HELD) as EdgeDoors

func has(id: String, direction: String) -> bool:
	return faces.has(id + ":" + direction)

func door(id: String, direction: String) -> Dictionary:
	return faces.get(id + ":" + direction, {})

func look_at(id: String, side: int) -> String:
	if side < 0 or side >= Grid.SIDES.size():
		return ""
	return str(door(id, Grid.SIDES[side]).get(LOOK, ""))
