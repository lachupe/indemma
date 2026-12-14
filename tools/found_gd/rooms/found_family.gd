class_name FoundFamily
extends RefCounted

const HOUSE: String = "house"
const DEN: String = "den"
const CAVE: String = "cave"
const PERCH: String = "perch"
const PATCH: String = "patch"
const NATURAL: Array[String] = [DEN, PERCH]

static func read(name: String, room_names: Array) -> Dictionary:
	var compiled: Array = _made()
	var names: Array[String] = [name.to_lower()]
	for room: Variant in room_names:
		names.append(str(room).to_lower())
	var found: Dictionary = _first(compiled, names[0], "the place's name")
	if found.is_empty():
		for index: int in range(1, names.size()):
			found = _first(compiled, names[index], "a room's name")
			if not found.is_empty():
				break
	if found.is_empty():
		return {}
	var perch: RegEx = compiled[0][1]
	var building: RegEx = WordLists.rx("found_family.BUILDING_WORDS")
	for text: String in names:
		var kept: RegExMatch = building.search(perch.sub(text, " ", true))
		if kept != null:
			return {}
	return found

static func refine(family: String, said: String) -> String:
	return said if family == HOUSE and not said.is_empty() else family

static func natural(family: String) -> bool:
	return family in NATURAL

static func _first(compiled: Array, text: String, where: String) -> Dictionary:
	for pair: Array in compiled:
		var hit: RegExMatch = (pair[1] as RegEx).search(text)
		if hit != null:
			return {"family": str(pair[0]), "by": "%s \"%s\"" % [where, hit.get_string()]}
	return {}

static func _made() -> Array:
	return [[PERCH, WordLists.rx("found_family.PERCH_WORDS")], [CAVE, WordLists.rx("found_family.CAVE_WORDS")],
		[DEN, WordLists.rx("found_family.DEN_WORDS")], [PATCH, WordLists.rx("found_family.PATCH_WORDS")]]
