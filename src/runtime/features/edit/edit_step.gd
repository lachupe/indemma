class_name EditStep
extends RefCounted

# One edit step and its undo (ARCH.24): the diff an operation answers (GeometryOps.OpResult.diff, or a plan's merged
# diff) and the only walk over its groups. The explorer's undo stack (OverlayEditor) and the shell
# tool's journal (tools/geo_tool.gd) all take a step back through this type, so a group added to the diff (heights
# were the last) reaches every one of them, not three of four. GeometryOps.DIFF_GROUPS lists the groups; walk() has a
# case for each and fails loudly on one it does not know, and tests/edit_step_smoke.gd round-trips every group.
#
# The diff: {"rooms": {map id: {"before": entry, "after": entry}}, "spaces": {id: {"before", "after"}},
# "heights": {"before": statements, "after": statements}}; the heights group only where the step writes the file.
#
# The journal form (to_json() / from_json()) is the shape journal entries had before: {"rooms": {key: entry},
# "spaces": {id: entry}} for each side, with "heights": [statements] added to a side where the step has them. An entry
# written before heights existed has none, and undoes the rooms and spaces it names as it did.

## The diff, as above.
var diff: Dictionary = {}

static func of(diff_: Dictionary) -> EditStep:
	var step := EditStep.new()
	step.diff = diff_
	return step

## Whether the step writes nothing.
func is_empty() -> bool:
	for group: String in GeometryOps.DIFF_GROUPS:
		if group == "heights":
			if diff.has(group):
				return false
		elif not (diff.get(group, {}) as Dictionary).is_empty():
			return false
	return true

## Whether the step writes the height statements.
func has_heights() -> bool:
	return diff.has("heights")

## Writes the step into `ops`, each entry's `after`, or its `before` with `back`: the doing and the undoing.
## Spaces first, then rooms, then the height statements, as the explorer's undo stack does.
func apply(ops: GeometryOps, back: bool = false) -> void:
	walk(back, {"spaces": func(id: StringName, entry: Dictionary) -> void: ops.write_space(id, entry),
		"rooms": func(room: String, entry: Dictionary) -> void: ops.write_room(room, entry),
		"heights": func(list: Array) -> void: OpsHeights.store(ops, list)})

## The one walk over the groups: calls `writers` ("spaces": (id, entry), "rooms": (room, entry), "heights": (list))
## with each group's side, in the order above. A caller that writes a room with more than the ops do (the overlay
## editor's view) gives its own writer; a group without a writer is skipped.
func walk(back: bool, writers: Dictionary) -> void:
	var side: String = "before" if back else "after"
	for group: String in GeometryOps.DIFF_GROUPS:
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

## The files besides the overlay that applying the step writes into `ops` (globalized paths).
func files(ops: GeometryOps) -> PackedStringArray:
	var found: PackedStringArray = []
	if diff.has("heights") and not ops.heights_path.is_empty():
		found.append(ProjectSettings.globalize_path(ops.heights_path))
	return found

## Adds `other` to `merged`, which keeps each entry's first `before` and its last `after`; an entry back where it
## began is left out.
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

## One side ("before" or "after") as the journal keeps it; `key_of` turns a room's map id into its overlay key.
func side_json(side: String, key_of: Callable) -> Dictionary:
	var result: Dictionary = {"rooms": {}, "spaces": {}}
	for key: Variant in diff.get("rooms", {}):
		result["rooms"][key_of.call(str(key))] = diff["rooms"][key][side]
	for key: Variant in diff.get("spaces", {}):
		result["spaces"][str(key)] = diff["spaces"][key][side]
	if diff.has("heights"):
		result["heights"] = diff["heights"][side]
	return result

## {"before", "after"}: the journal's two sides.
func to_json(key_of: Callable) -> Dictionary:
	return {"before": side_json("before", key_of), "after": side_json("after", key_of)}

## The step a journal entry's "before" and "after" say; `id_of` turns an overlay key into a room's map id ("" for none,
## the key then kept as it is). An entry with no heights on a side has none in the step.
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

## `diff` with the height statements `before` and `after` added to it, its other groups made empty where it had none
## (the heights steps' answer).
static func with_heights(diff_: Dictionary, before: Array, after: Array) -> Dictionary:
	for group: String in ["rooms", "spaces"]:
		if not diff_.has(group):
			diff_[group] = {}
	diff_["heights"] = {"before": before, "after": after}
	return diff_
