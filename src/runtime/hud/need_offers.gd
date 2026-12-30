class_name NeedOffers
extends RefCounted

const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
const NEEDS: Array[Dictionary] = [
	{"need": "thirsty", "category": "drink", "label": "Drink · %s", "command": "drink %s"},
	{"need": "hungry", "category": "food", "label": "Eat · %s", "command": "eat %s"},
]

var quick: QuickButtons
var flags: EffectBubbles
var items: CharItemsScript
var _offered: Dictionary = {}

func bind(buttons: QuickButtons, needs: EffectBubbles, carried: CharItemsScript) -> void:
	quick = buttons
	flags = needs
	items = carried

func sync() -> void:
	if items == null:
		return
	var told: Dictionary = flags.current()
	var wanted: Dictionary = {}
	for row: Dictionary in NEEDS:
		var word: String = word_for(str(row["category"])) if told.has(row["need"]) else ""
		if not word.is_empty():
			wanted[str(row["label"]) % word] = str(row["command"]) % word
	for label: String in _offered.keys():
		if not wanted.has(label):
			if quick.entry_of(label) == _offered[label]:
				quick.take(label)
			_offered.erase(label)
	for label: String in wanted:
		var old: QuickButtons.Entry = quick.entry_of(label)
		var mine: bool = old != null and old == _offered.get(label)
		if mine and old.command == wanted[label]:
			continue
		if not mine and (old != null or quick.entries.size() >= QuickButtons.MOST):
			continue
		quick.put(label, str(wanted[label]), QuickButtons.PRIORITY_SPARE)
		_offered[label] = quick.entry_of(label)

func word_for(category: String) -> String:
	if items.classifier == null:
		return ""
	for listing: Array in [items.inventory, items.equipment]:
		for index: int in range(listing.size()):
			if str(items.classifier.classify(str(listing[index].get("name", ""))).get("category", "")) != category:
				continue
			var word: String = items.carried_word(listing, index)
			if not word.is_empty():
				return word
	return ""
