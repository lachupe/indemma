class_name PropFates
extends RefCounted

const META: StringName = &"prop_fates"
const ASKED: StringName = &"prop_asked"
const MOVED: StringName = &"prop_moved"

static func lose(items: Array[Dictionary], fates: Dictionary, why: String, gone: Callable) -> Array[Dictionary]:
	var kept: Array[Dictionary] = []
	for item: Dictionary in items:
		if bool(gone.call(item)):
			fates[str(item["id"])] = why
		else:
			kept.append(item)
	return kept

static func asked_of(exact: Array[Dictionary], expanded: Array[Dictionary], dropped: Array[Dictionary] = []) -> Dictionary:
	var counts: Dictionary = {}
	for item: Dictionary in exact:
		var base: String = str(item["id"]).get_slice("~", 0)
		counts[base] = int(counts.get(base, 0)) + 1
	for item: Dictionary in expanded:
		if str(item.get("origin", "")) == "seeded":
			continue
		var base: String = str(item["id"]).get_slice("~", 0)
		counts[base] = int(counts.get(base, 0)) + 1
	for item: Dictionary in dropped:
		if str(item.get("origin", "")) == "seeded":
			continue
		var base: String = str(item["id"]).get_slice("~", 0)
		if not counts.has(base):
			counts[base] = maxi(int(item.get("n", 1)), 1)
	return counts
