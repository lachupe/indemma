class_name FixtureVerbs
extends RefCounted

# What can be done with a thing of the room that stays where it is (FIX.349), for the thing card: from its kind in data/items/fixtures.json
# (FixedObjects). A container (a sarcophagus, a rack, a chest MMapper did not flag) opens, closes, locks, unlocks, is picked and gives up what it
# holds (SubjectVerbs.container()); a notice board is read; a water source (a fountain, a well, a spring, a barrel) is drunk from and fills the
# drink containers carried (`fill <container> <source>`); anything else is only examined. Nothing is sent from here.

## Most "Fill" verbs offered: the first drink containers carried.
const MOST_FILLS: int = 3

## The verbs of a thing of the room at `target`: a fixture's by its kind, any other thing's Examine and Get, and Light and Snuff
## for a light source (SubjectVerbs.thing()).
static func of(object: Dictionary, target: String, readers: SessionReaders, driving: bool) -> Array[Dictionary]:
	var fixed: FixedObjects = readers.room_objects.fixed
	if not fixed.is_fixed(object):
		return SubjectVerbs.thing(target, driving, {}, str(readers.classifier().classify(GroundItems.shown_name(object)).get("category", "")))
	return verbs(object, target, fixed.kind_named(GroundItems.shown_name(object)), readers.char_items.inventory, readers.classifier(), driving)

## The verbs of `object`, which is fixed: `target` the word a command names it by, `inventory` the carried list (CharItems.inventory).
static func verbs(object: Dictionary, target: String, kind: Dictionary, inventory: Array, sorter: ItemClassifier, driving: bool) -> Array[Dictionary]:
	if kind.get("container") == true:
		var opens: Dictionary = object.duplicate()
		opens["container"] = true
		return SubjectVerbs.container(opens, {}, target, sorter, driving)
	var ids: Array = kind.get("verbs", [])
	var result: Array[Dictionary] = SubjectVerbs.thing(target, driving, {"fixture": true, "verbs": ids})
	if "fill" in ids and not target.is_empty():
		var offered: int = 0
		for item: Variant in inventory:
			var named: String = str((item as Dictionary).get("name", "")) if item is Dictionary else ""
			if named.is_empty() or str(sorter.classify(named).get("category", "")) != "drink" or offered >= MOST_FILLS:
				continue
			var word: String = sorter.keyword(named, 1)
			if word.is_empty():
				continue
			offered += 1
			result.append(SubjectVerbs.verb(&"fill", "Fill " + word, SubjectVerbs.SEND, "pour %s %s" % [target, word], driving, "", &"pour"))
	return result
