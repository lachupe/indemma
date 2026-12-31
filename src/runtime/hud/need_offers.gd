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
var _fill: Dictionary[String, String] = {}
var _filled: Dictionary[String, bool] = {}
var _room_id: int = -1

func bind(buttons: QuickButtons, needs: EffectBubbles, carried: CharItemsScript, here: RoomContentsScript, fixtures: FixedObjects) -> void:
	quick = buttons
	flags = needs
	items = carried
	room = here
	fixed = fixtures
	follow(room.contents_changed, on_contents)
	follow(items.inventory_changed, on_carried)
	follow(items.equipment_changed, on_carried)
	follow(items.carried_doubt_changed, rescan)
	rescan()

func follow(source: Signal, handler: Callable) -> void:
	if not source.is_connected(handler):
		source.connect(handler)

func on_contents(_server_id: int, _objects: Array) -> void:
	if room.server_id != _room_id or (room.server_id < 0 and room.entered and not room.from_event):
		_filled.clear()
	_room_id = room.server_id
	rescan()

func on_carried(_listed: Array) -> void:
	rescan()

func line_sent(text: String) -> void:
	var into: String = FixtureVerbs.filled_by(text)
	if into.is_empty() or _fill.is_empty():
		return
	_filled[into] = true
	rescan()

func rescan() -> void:
	_fill.clear()
	var water: String = FixtureVerbs.water_source(room.objects, fixed, items.classifier)
	if not water.is_empty():
		for held: Dictionary in items.carried_of("drink"):
			if not _filled.has(FixtureVerbs.vessel(held)):
				_fill["Fill · %s" % held["keyword"]] = FixtureVerbs.fill_command(water, held)
				break
	sync()

func sync() -> void:
	if items == null:
		return
	var told: Dictionary = flags.current()
	var wanted: Dictionary = {}
	for row: Dictionary in NEEDS:
		var found: Array[Dictionary] = items.carried_of(str(row["category"])) if told.has(row["need"]) else ([] as Array[Dictionary])
		if not found.is_empty():
			wanted[str(row["label"]) % found[0]["keyword"]] = str(row["command"]) % [found[0]["place"], found[0]["word"]]
	if room.objects.is_empty() or (items.inventory.is_empty() and items.equipment.is_empty()):
		_fill.clear()
	wanted.merge(_fill)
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
