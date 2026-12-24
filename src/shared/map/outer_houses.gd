class_name OuterHouses
extends RefCounted

const PATH: String = "res://data/house_kit/outer_crowns.json"

static func spaces() -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), "spaces")

static func plan_of(space: String) -> Dictionary:
	return TypedRead.dict(spaces(), space)

static func doors_of(plan: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for door: Variant in TypedRead.arr(plan, "doors"):
		found.append(TypedRead.dict_of(door))
	return found

static func house_at(way: String) -> String:
	for space: String in spaces():
		for door: Dictionary in doors_of(plan_of(space)):
			if door.get("way") == way:
				return space
	return ""

static func kept_in(room: String) -> Array[Rect2]:
	var kept: Array[Rect2] = []
	for space: String in spaces():
		var plan := plan_of(space)
		if TypedRead.text(plan, "stands_in") != room:
			continue
		for box: Variant in TypedRead.arr(plan, "kept"):
			var edges := TypedRead.arr_of(box)
			var low := Vector2(TypedRead.num_of(edges[0]), TypedRead.num_of(edges[1]))
			kept.append(Rect2(low, Vector2(TypedRead.num_of(edges[2]), TypedRead.num_of(edges[3])) - low))
	return kept

static func door_front(room: String, direction: String) -> Vector3:
	for space: String in spaces():
		var plan := plan_of(space)
		if TypedRead.text(plan, "stands_in") != room:
			continue
		for door: Dictionary in doors_of(plan):
			if TypedRead.text(door, "dir") == direction:
				var front := TypedRead.arr(door, "front")
				return Vector3(TypedRead.num_of(front[0]), 0.0, TypedRead.num_of(front[1]))
	return Vector3.INF
