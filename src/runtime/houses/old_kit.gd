class_name OldKit
extends RefCounted

const LIST := "res://data/house_kit/old_kit_exceptions.json"
const WALLS := "walls"
const ROOFS := "roofs"
const FRONTS := "fronts"
const BUILT_ICONS: Array[String] = ["house", "hut", "tower", "dark_tower", "town", "village", "chapel"]

const TOLD := &"old_kit"
const REFUSED := &"refused"
const WHOLE := &"whole"

static func refused(catalogue: MapCatalogue) -> Dictionary:
	return TypedRead.dict_of(catalogue.derived_get(TOLD, REFUSED))

static func whole(catalogue: MapCatalogue) -> Dictionary:
	var kept: Variant = catalogue.derived_get(TOLD, WHOLE)
	return TypedRead.dict_of(kept if kept != null else catalogue.derived_keep(TOLD, WHOLE, WholeHouse.all_rooms()))

static func held(section: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(LIST)), section)

static func listed(room: String, drawer: String) -> bool:
	var kinds := held("kinds")
	return TypedRead.arr(TypedRead.dict(held("rooms"), room), "draws").any(
		func(kind: String) -> bool: return TypedRead.text(TypedRead.dict(kinds, kind), "drawer") == drawer)

static func shipped(catalogue: MapCatalogue) -> bool:
	return catalogue != null and catalogue.loaded_from == MapCatalogue.PACKED

static func stands(catalogue: MapCatalogue, rooms: Array, drawer: String) -> bool:
	if not shipped(catalogue):
		return true
	var known := rooms.filter(func(room: String) -> bool: return catalogue.room_table.has(room))
	return known.is_empty() or known.any(func(room: String) -> bool: return listed(room, drawer)) or refuse(catalogue, known, drawer)

static func refuse(catalogue: MapCatalogue, rooms: Array, drawer: String) -> bool:
	for room: String in rooms:
		var key := room + ":" + drawer
		var told := refused(catalogue)
		if not told.has(key):
			catalogue.derived_set(TOLD, REFUSED, told.merged({key: true}))
			push_error("room %s asks for the old %s and is not on the list of old places: nothing is drawn, it needs a plan or a whole model" % [room, drawer])
	return false

static func wall_stands(catalogue: MapCatalogue, edge: String, groups: Dictionary, meshes: Dictionary, owner: String = "") -> bool:
	if groups.is_empty() or not shipped(catalogue):
		return true
	var houses := whole(catalogue)
	var planned := SidePieces.sides_of(edge).filter(func(face: Array) -> bool: return TypedRead.int_val(face[1]) >= 0 and houses.has(str(face[0])))
	if owner.is_empty() and not planned.is_empty():
		return refuse(catalogue, planned.map(func(face: Array) -> String: return str(face[0])), WALLS)
	var rooms := Array(SidePieces.rooms_of(edge)).filter(func(room: String) -> bool: return not room.is_empty()) if owner.is_empty() else [owner]
	if rooms.any(func(room: String) -> bool: return listed(room, WALLS)):
		return true
	if groups.values().all(func(row: Array) -> bool: return free_standing(row, meshes)):
		return true
	return stands(catalogue, rooms, WALLS)

static func free_standing(row: Array, meshes: Dictionary) -> bool:
	var file := TypedRead.text(SidePieces.row_facts(row, meshes), "path").trim_prefix("res://assets/")
	return TypedRead.arr(TypedRead.dict_of(JsonFile.fixed(LIST)), "left_out").any(func(start: String) -> bool: return file.begins_with(start))

static func front_stands(catalogue: MapCatalogue, space: StringName) -> bool:
	if not shipped(catalogue) or catalogue.layout == null:
		return true
	var record := catalogue.layout.space(space)
	var rooms: Array = [str(catalogue.layout.front_way(space).get("to", ""))]
	for key: String in ["claimed", "members"]:
		rooms.append_array(TypedRead.arr(record, key).map(func(room: Variant) -> String: return str(room)))
	return stands(catalogue, rooms, FRONTS)
