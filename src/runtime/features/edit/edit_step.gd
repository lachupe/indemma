class_name EditStep
extends RefCounted

const DIFF_GROUPS: Array[String] = ["spaces", "rooms", "heights"]


var diff: Dictionary = {}

static func of(diff_: Dictionary) -> EditStep:
	var step := EditStep.new()
	step.diff = diff_
	return step

func is_empty() -> bool:
	for group: String in DIFF_GROUPS:
		if group == "heights":
			if diff.has(group):
				return false
		elif not (diff.get(group, {}) as Dictionary).is_empty():
			return false
	return true

func has_heights() -> bool:
	return diff.has("heights")

func walk(back: bool, writers: Dictionary) -> void:
	var side: String = "before" if back else "after"
	for group: String in DIFF_GROUPS:
		if not diff.has(group) or not writers.has(group):
			continue
		var writer: Callable = writers[group]
		match group:
			"spaces":
				for id: Variant in diff[group]:
					writer.call(StringName(str(id)), diff[group][id][side])
			"rooms":
				for room: Variant in diff[group]:
					writer.call(str(room), diff[group][room][side])
			"heights":
				writer.call(diff[group][side])
			_:
				push_error("EditStep: no case for the diff group %s" % group)

static func merge(merged: Dictionary, other: Dictionary) -> void:
	for group: String in ["rooms", "spaces"]:
		if not merged.has(group):
			merged[group] = {}
		var into: Dictionary = merged[group]
		for key: Variant in other.get(group, {}):
			var pair: Dictionary = other[group][key]
			if into.has(key):
				into[key]["after"] = (pair["after"] as Dictionary).duplicate(true)
			else:
				into[key] = {"before": (pair["before"] as Dictionary).duplicate(true), "after": (pair["after"] as Dictionary).duplicate(true)}
			if OverlayIO.same(into[key]["before"], into[key]["after"]):
				into.erase(key)
	if other.has("heights"):
		merged["heights"] = {"before": (merged["heights"]["before"] if merged.has("heights") else other["heights"]["before"]).duplicate(true),
			"after": (other["heights"]["after"] as Array).duplicate(true)}

func side_json(side: String, key_of: Callable) -> Dictionary:
	var result: Dictionary = {"rooms": {}, "spaces": {}}
	for key: Variant in diff.get("rooms", {}):
		result["rooms"][key_of.call(str(key))] = diff["rooms"][key][side]
	for key: Variant in diff.get("spaces", {}):
		result["spaces"][str(key)] = diff["spaces"][key][side]
	if diff.has("heights"):
		result["heights"] = diff["heights"][side]
	return result

func to_json(key_of: Callable) -> Dictionary:
	return {"before": side_json("before", key_of), "after": side_json("after", key_of)}

static func from_json(data: Dictionary, id_of: Callable) -> EditStep:
	var step_diff: Dictionary = {"rooms": {}, "spaces": {}}
	var before: Dictionary = data.get("before", {})
	var after: Dictionary = data.get("after", {})
	for key: Variant in after.get("rooms", {}):
		var id: String = str(id_of.call(str(key)))
		step_diff["rooms"][id if not id.is_empty() else str(key)] = {"before": (before.get("rooms", {}) as Dictionary).get(key, {}), "after": after["rooms"][key]}
	for key: Variant in after.get("spaces", {}):
		step_diff["spaces"][str(key)] = {"before": (before.get("spaces", {}) as Dictionary).get(key, {}), "after": after["spaces"][key]}
	if after.has("heights") and before.has("heights"):
		step_diff["heights"] = {"before": before["heights"], "after": after["heights"]}
	return of(step_diff)

static func with_heights(diff_: Dictionary, before: Array, after: Array) -> Dictionary:
	for group: String in ["rooms", "spaces"]:
		if not diff_.has(group):
			diff_[group] = {}
	diff_["heights"] = {"before": before, "after": after}
	return diff_
