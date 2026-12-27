class_name EdgeFaces
extends RefCounted

const SIDES: Array[String] = ["west", "north", "east", "south"]
const BENT: String = "bent"
const LOOP: String = "loop"
const INTO: StringName = &"edge_faces_into"

static func of(catalogue: MapCatalogue, layout: MapLayout, id: String, direction: String, all_known: bool = false) -> PackedStringArray:
	if catalogue == null or not catalogue.room_table.has(id):
		return []
	var far: String = RoomWays.far_end(catalogue, id, direction, all_known)
	var back: String = MapPresentation.opposite(direction)
	if far.is_empty():
		var claimer: String = claimer_of(catalogue, layout, id, direction, back, all_known)
		if not claimer.is_empty() and pairs(catalogue, layout, claimer, back, id, all_known):
			return of(catalogue, layout, claimer, back, all_known)
		return []
	if far == id:
		return PackedStringArray([id, direction, id, back, LOOP])
	if not pairs(catalogue, layout, id, direction, far, all_known):
		return PackedStringArray([id, direction, far, back, BENT])
	if far.naturalnocasecmp_to(id) < 0:
		return PackedStringArray([far, back, id, direction])
	return PackedStringArray([id, direction, far, back])

static func pairs(catalogue: MapCatalogue, layout: MapLayout, id: String, direction: String, far: String, all_known: bool = false) -> bool:
	var back: String = MapPresentation.opposite(direction)
	var entry: Dictionary = RoomWays.exits_of(catalogue, far, all_known).get(back, {})
	if MapPresentation.visible_exit(entry) and not RoomWays.far_end(catalogue, far, back, all_known).is_empty():
		return RoomWays.far_end(catalogue, far, back, all_known) == id
	return claimer_of(catalogue, layout, far, back, direction, all_known) in ["", id]

static func claimer_of(catalogue: MapCatalogue, layout: MapLayout, far: String, back: String, direction: String, all_known: bool = false) -> String:
	var side: int = SIDES.find(back)
	if side >= 0 and layout != null:
		for neighbour: Variant in layout.beside(far, side):
			var other: String = str(neighbour)
			if other != far and catalogue.room_table.has(other) and leads(catalogue, other, direction, far, all_known):
				return other
	var found: PackedStringArray = leaders(catalogue, far, back, direction, all_known)
	return found[0] if not found.is_empty() else ""

static func leads(catalogue: MapCatalogue, id: String, direction: String, to: String, all_known: bool = false) -> bool:
	var entry: Dictionary = RoomWays.exits_of(catalogue, id, all_known).get(direction, {})
	return MapPresentation.visible_exit(entry) and to in RoomWays.outgoing(catalogue, id, direction, all_known)

static func leaders(catalogue: MapCatalogue, far: String, back: String, direction: String, all_known: bool = false) -> PackedStringArray:
	var into: Variant = catalogue.derived_get(INTO, "")
	if into == null:
		into = catalogue.derived_keep(INTO, "", _index(catalogue))
	var found: PackedStringArray = []
	for room: String in (into as Dictionary).get(far + ":" + back + ":" + direction, PackedStringArray()):
		if leads(catalogue, room, direction, far, all_known):
			found.append(room)
	return found

static func _index(catalogue: MapCatalogue) -> Dictionary:
	var index: Dictionary = {}
	for room: Variant in catalogue.room_table.ids():
		var exits: Dictionary = catalogue.room_table.exits(room)
		for d: Variant in exits.keys():
			var entry: Dictionary = exits[d]
			if not MapPresentation.visible_exit(entry):
				continue
			for target: String in catalogue.room_table.outgoing(str(room), str(d)):
				var at: String = target + ":" + MapPresentation.opposite(str(d)) + ":" + str(d)
				var list: Array = index.get(at, [])
				list.append(str(room))
				index[at] = list
	var sorted_index: Dictionary = {"": PackedStringArray()}
	for at: Variant in index.keys():
		var list: Array = index[at]
		list.sort_custom(func(x: Variant, y: Variant) -> bool: return str(x).naturalnocasecmp_to(str(y)) < 0)
		sorted_index[at] = PackedStringArray(list)
	return sorted_index
