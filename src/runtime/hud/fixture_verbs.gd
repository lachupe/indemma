class_name FixtureVerbs
extends RefCounted

const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
const MOST_FILLS: int = 3

static func of(object: Dictionary, target: String, readers: SessionReaders, driving: bool) -> Array[Dictionary]:
	var fixed: FixedObjects = readers.room_objects.fixed
	if not fixed.is_fixed(object):
		return SubjectVerbs.thing(target, driving, {}, str(readers.classifier().classify(GroundItems.shown_name(object)).get("category", "")))
	return verbs(object, target, fixed.kind_named(GroundItems.shown_name(object)), readers.char_items, readers.classifier(), driving)

static func verbs(object: Dictionary, target: String, kind: Dictionary, carried: CharItemsScript, sorter: ItemClassifier, driving: bool) -> Array[Dictionary]:
	if kind.get("container") == true:
		var opens: Dictionary = object.duplicate()
		opens["container"] = true
		return SubjectVerbs.container(opens, {}, target, sorter, driving)
	var ids: Array = kind.get("verbs", [])
	var result: Array[Dictionary] = SubjectVerbs.thing(target, driving, {"fixture": true, "verbs": ids})
	if holds_water(kind) and not target.is_empty():
		for held: Dictionary in carried.carried_of("drink").slice(0, MOST_FILLS):
			result.append(SubjectVerbs.verb(&"fill", "Fill " + str(held["word"]), SubjectVerbs.SEND, fill_command(target, held), driving, "", &"pour"))
	return result

static func holds_water(kind: Dictionary) -> bool:
	return "fill" in TypedRead.arr(kind, "verbs")

static func fill_command(source: String, held: Dictionary) -> String:
	return "pour %s %s" % [source, vessel(held)]

static func vessel(held: Dictionary) -> String:
	var word: String = str(held["word"])
	return "equipment." + word if held["place"] == "equipment" else word

static func filled_by(command: String) -> String:
	var words: PackedStringArray = command.to_lower().split(" ", false)
	if words.size() != 3 or words[0].length() < 2 or not "pour".begins_with(words[0]) or words[2] == "out":
		return ""
	return words[2].trim_prefix("inventory.")

static func water_source(objects: Array[Dictionary], fixed: FixedObjects, sorter: ItemClassifier) -> String:
	for index: int in range(objects.size()):
		var object: Dictionary = objects[index]
		if fixed.is_fixed(object) and holds_water(fixed.kind_named(GroundItems.shown_name(object))):
			var target: String = LootRows.plain_target(objects, index, sorter)
			if not target.is_empty():
				return target
	return ""
