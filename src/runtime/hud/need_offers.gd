class_name NeedOffers
extends RefCounted

const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")
const NEEDS: Array[Dictionary] = [
	{"need": "thirsty", "category": "drink", "label": "Drink · %s", "command": "drink %s.%s"},
	{"need": "hungry", "category": "food", "label": "Eat · %s", "command": "eat %s.%s"},
]

var quick: QuickButtons
var flags: EffectBubbles
var items: CharItemsScript
var room: RoomContentsScript
var fixed: FixedObjects
var _offered: Dictionary = {}

func bind(buttons: QuickButtons, needs: EffectBubbles, carried: CharItemsScript, here: RoomContentsScript, fixtures: FixedObjects) -> void:
	quick = buttons
	flags = needs
	items = carried
	room = here
	fixed = fixtures

func sync() -> void:
	if items == null:
		return
	var told: Dictionary = flags.current()
	var wanted: Dictionary = {}
	for row: Dictionary in NEEDS:
		var found: Array[Dictionary] = items.carried_of(str(row["category"])) if told.has(row["need"]) else ([] as Array[Dictionary])
		if not found.is_empty():
			wanted[str(row["label"]) % found[0]["keyword"]] = str(row["command"]) % [found[0]["place"], found[0]["word"]]
	var water: String = FixtureVerbs.water_source(room.objects, fixed, items.classifier)
	if not water.is_empty():
		var vessels: Array[Dictionary] = items.carried_of("drink")
		if not vessels.is_empty():
			wanted["Fill · %s" % vessels[0]["keyword"]] = FixtureVerbs.fill_command(water, vessels[0])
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
