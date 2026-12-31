class_name PropFates
extends RefCounted
const LapSpy_prop_fates = preload("res://tools/lap_spy.gd")

const META: StringName = &"prop_fates"
const ASKED: StringName = &"prop_asked"
const MOVED: StringName = &"prop_moved"

static func lose(items: Array[Dictionary], fates: Dictionary, why: String, gone: Callable) -> Array[Dictionary]:
	LapSpy_prop_fates.lap("prop_fates:9")
	var kept: Array[Dictionary] = []
	LapSpy_prop_fates.lap("prop_fates:10")
	for item: Dictionary in items:
		LapSpy_prop_fates.lap("prop_fates:11")
		if bool(gone.call(item)):
			LapSpy_prop_fates.lap("prop_fates:12")
			fates[str(item["id"])] = why
		else:
			LapSpy_prop_fates.lap("prop_fates:14")
			kept.append(item)
	LapSpy_prop_fates.lap("prop_fates:15")
	return kept

static func asked_of(exact: Array[Dictionary], expanded: Array[Dictionary], dropped: Array[Dictionary] = []) -> Dictionary:
	LapSpy_prop_fates.lap("prop_fates:18")
	var counts: Dictionary = {}
	LapSpy_prop_fates.lap("prop_fates:19")
	for item: Dictionary in exact:
		LapSpy_prop_fates.lap("prop_fates:20")
		var base: String = str(item["id"]).get_slice("~", 0)
		LapSpy_prop_fates.lap("prop_fates:21")
		counts[base] = int(counts.get(base, 0)) + 1
	LapSpy_prop_fates.lap("prop_fates:22")
	for item: Dictionary in expanded:
		LapSpy_prop_fates.lap("prop_fates:23")
		if str(item.get("origin", "")) == "seeded":
			LapSpy_prop_fates.lap("prop_fates:24")
			continue
		LapSpy_prop_fates.lap("prop_fates:25")
		var base: String = str(item["id"]).get_slice("~", 0)
		LapSpy_prop_fates.lap("prop_fates:26")
		counts[base] = int(counts.get(base, 0)) + 1
	LapSpy_prop_fates.lap("prop_fates:27")
	for item: Dictionary in dropped:
		LapSpy_prop_fates.lap("prop_fates:28")
		if str(item.get("origin", "")) == "seeded":
			LapSpy_prop_fates.lap("prop_fates:29")
			continue
		LapSpy_prop_fates.lap("prop_fates:30")
		var base: String = str(item["id"]).get_slice("~", 0)
		LapSpy_prop_fates.lap("prop_fates:31")
		if not counts.has(base):
			LapSpy_prop_fates.lap("prop_fates:32")
			counts[base] = maxi(int(item.get("n", 1)), 1)
	LapSpy_prop_fates.lap("prop_fates:33")
	return counts
