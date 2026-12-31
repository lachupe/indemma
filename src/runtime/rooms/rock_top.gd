class_name RockTop
extends RefCounted

const LEAST_DROP: float = 1.0

static func foot_of(catalogue: MapCatalogue, id: String) -> String:
	if catalogue == null or catalogue.layout == null or not catalogue.room_table.has(id):
		return ""
	var pattern: String = TypedRead.text(TypedRead.dict_of(JsonFile.fixed(WayGround.TABLE)), "rock_top")
	if WordLists.compiled(pattern).search(RoomWords.normalize(catalogue.room_table.name_of(id))) == null \
			or BakedRooms.look_sky(catalogue, id) != BakedRooms.OPEN:
		return ""
	var layout: MapLayout = catalogue.layout
	var top: Rect2 = layout.rect_of(id)
	for target: Variant in catalogue.known_outgoing(id, "down"):
		var under: String = str(target)
		if not layout.room_table.has(under):
			continue
		var base: Rect2 = layout.rect_of(under)
		if base.has_point(top.get_center()) and top.get_area() < base.get_area() \
				and layout.ground.stand_height(id) - layout.ground.stand_height(under) >= LEAST_DROP:
			return under
	return ""

static func holds_one(catalogue: MapCatalogue, id: String) -> bool:
	if catalogue == null or not catalogue.room_table.has(id):
		return false
	return catalogue.known_outgoing(id, "up").any(func(target: Variant) -> bool: return foot_of(catalogue, str(target)) == id)
