class_name StartPlace
extends RefCounted

const RENT: String = "RENT"

static func in_area(catalogue: MapCatalogue, area: String, last_live: String) -> String:
	var wanted: String = ZoneBook.key_of(area)
	if catalogue == null or wanted.is_empty():
		return ""
	if catalogue.rooms.has(last_live) and ZoneBook.key_of(catalogue.field(last_live, "area")) == wanted:
		return last_live
	var rent: String = ""
	var any: String = ""
	for id: String in catalogue.rooms:
		if not catalogue.mapped(id) or ZoneBook.key_of(catalogue.field(id, "area")) != wanted:
			continue
		if any.is_empty() or before(id, any):
			any = id
		if RENT in (catalogue.rooms[id].get("fields", {}) as Dictionary).get("mobflag", []) and (rent.is_empty() or before(id, rent)):
			rent = id
	return rent if not rent.is_empty() else any

static func before(id: String, other: String) -> bool:
	if id.is_valid_int() and other.is_valid_int():
		return id.to_int() < other.to_int()
	return id < other
