extends Node

# What the player wears and carries, as MMapper reads it off MUME's text.
#
# MUME sends no inventory or equipment over GMCP. It prints listings instead -- "You are using:",
# "You are carrying:", "backpack (used) :", "Miltar of the Golden Wood is using:" -- that name
# themselves in their first line and end at the prompt, and one-line replies to wear, remove,
# get, put, drop and give. MMapper reads all of it once and publishes the MMapper.Char package:
#
# - MMapper.Char.Equipment: every worn, wielded and held thing, each with the slot id its label
#   maps to ("worn on belt" gives "belt"), MUME's own label, the name, count, condition, flags
#   and the line. The player's own is state, replayed when this client subscribes; someone else's
#   (a look at them) is an event.
# - MMapper.Char.Inventory: what the player carries. State; a thief's peek at someone else's is an
#   event.
# - MMapper.Char.Container: what one container holds, per keyword and place (used, carried,
#   here). MMapper keeps the last few and replays them.
# - MMapper.Char.Item: one line that changed, or refused to change, what the player wears or
#   carries. An event.
# - MMapper.Char.Burden: how heavy the player's burden is. CharSheet keeps it (its "burden" section), one copy.
#
# This reads those packages and nothing else, so this client never matches MUME's prose itself.
# The listings are the truth: an Item event is passed on as it is, and the next listing corrects
# whatever a reader guessed from it.
#
# It can stand on its own -- listen(link) -- or join the explorer through add_feature(), which
# gives it the typed contexts (bind_contexts()); it then listens to the explorer's link itself, and
# forgets on disconnect.
#
# The inventory window is built on this elsewhere; the functions marked Stub below are the places
# that still have nothing behind them.

## MMapper.Char.Equipment for the player arrived: every item, in MUME's order, each a Dictionary
## with slot, label, name, count, condition (null when none), flags, text and, when wielded in
## both hands, twoHanded.
signal equipment_changed(items: Array)
## MMapper.Char.Inventory for the player arrived: every item, shaped as in equipment_changed
## without slot and label.
signal inventory_changed(items: Array)
signal inventory_cut
## MMapper.Char.Container arrived: `key` is "keyword|where" (see container_key()), and
## `listing` has keyword, where (empty when unknown), closed and items.
signal container_changed(key: String, listing: Dictionary)
## MMapper.Char.Item arrived: action, text, and item, container, place, slot, other and reason
## when the line said them.
signal item_event(event: Dictionary)
signal command_observed(event: Dictionary)
## Someone else's equipment, from a look at them: their name as MUME wrote it, group label off,
## and their items.
signal others_equipment(owner: String, items: Array)
## A thief's peek at `owner`'s inventory arrived (the owner may be empty).
signal peeked(owner: String, items: Array)

## How many containers are kept: as many as MMapper replays.
const CONTAINERS_KEPT: int = 8
## How many other people's equipment is kept.
const OTHERS_KEPT: int = 16

## The player's equipment, in MUME's order. Repeated slots (two fingers, several things on the
## belt) keep that order.
var equipment: Array[Dictionary] = []
## The player's inventory, one entry per line: MUME repeats a line rather than counting.
var inventory: Array[Dictionary] = []
## Whether a listing of each has arrived this session: an empty list before one did means
## unknown, not nothing.
var equipment_known: bool = false
var inventory_known: bool = false
## The containers last listed, by container_key(), oldest first.
var containers: Dictionary = {}
## Other people's equipment by their name, the latest look at each, oldest first.
var others: Dictionary = {}
## The last peeks, by owner (lower case).
var peeks: Dictionary = {}
## The last MMapper.Char.Item.
var last_event: Dictionary = {}
## How many of each package arrived, for the stubs and the tests.
var equipment_received: int = 0
var inventory_received: int = 0
var containers_received: int = 0
var events_received: int = 0

var classifier: ItemClassifier = null

var _link: MumeLink = null
var _doubted: Dictionary = {}

func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		PackageRouter.of(_link).off(receive)
	_link = link
	PackageRouter.of(link).on_each([Protocol.MMAPPER_CHAR_EQUIPMENT, Protocol.MMAPPER_CHAR_INVENTORY, Protocol.MMAPPER_CHAR_CONTAINER,
		Protocol.MMAPPER_CHAR_ITEM, Protocol.MMAPPER_CHAR_COMMAND], receive)

func receive(package: String, payload: Variant) -> void:
	if not payload is Dictionary:
		return
	match package:
		Protocol.MMAPPER_CHAR_EQUIPMENT:
			on_equipment(payload)
		Protocol.MMAPPER_CHAR_INVENTORY:
			on_inventory(payload)
		Protocol.MMAPPER_CHAR_CONTAINER:
			on_container(payload)
		Protocol.MMAPPER_CHAR_ITEM:
			on_item(payload)
		Protocol.MMAPPER_CHAR_COMMAND:
			command_observed.emit(payload)

func on_equipment(payload: Dictionary) -> void:
	var items: Array[Dictionary] = _items(payload.get("items"), true)
	var owner: String = _text(payload.get("owner"))
	if owner != "you":
		_keep(others, owner, items, OTHERS_KEPT)
		others_equipment.emit(owner, items)
		show_others_equipment(owner, items)
		return
	if Protocol.cut_short(payload):
		return
	equipment = items
	equipment_known = true
	equipment_received += 1
	equipment_changed.emit(equipment)

func on_inventory(payload: Dictionary) -> void:
	var items: Array[Dictionary] = _items(payload.get("items"), false)
	if bool(payload.get("peek", false)):
		show_peek(_text(payload.get("owner")), items)
		return
	if Protocol.cut_short(payload):
		inventory_cut.emit()
		return
	inventory = items
	inventory_known = true
	inventory_received += 1
	inventory_changed.emit(inventory)

func on_container(payload: Dictionary) -> void:
	var keyword: String = _text(payload.get("keyword"))
	var where: String = _text(payload.get("where"))
	var listing := {
		"keyword": keyword,
		"where": where,
		"closed": bool(payload.get("closed", false)),
		"items": _items(payload.get("items"), false),
	}
	for field: String in ["target", "snapshotId", "contentsKnown", "text", "listingMode"]:
		if payload.has(field):
			listing[field] = payload[field]
	var key: String = str(payload.target) if payload.has("target") else container_key(keyword, where)
	if Protocol.cut_short(payload) and containers.has(key) and not _doubted.has(key):
		return
	_doubted.erase(key)
	_keep(containers, key, listing, CONTAINERS_KEPT)
	containers_received += 1
	container_changed.emit(key, listing)

func on_item(event: Dictionary) -> void:
	last_event = event
	events_received += 1
	if str(event.get("action", "")) != "refused":
		doubt_containers(_text(event.get("item")), _text(event.get("container")))
	item_event.emit(event)

func doubt_containers(item: String, container_name: String) -> void:
	var moved: bool = classifier == null or bool(classifier.classify(item).container)
	for key: String in containers:
		if moved or classifier.answers(container_name, str(containers[key]["keyword"])):
			_doubted[key] = true

## The link went away: nothing observed outlives it.
func forget() -> void:
	equipment.clear()
	inventory.clear()
	equipment_known = false
	inventory_known = false
	containers.clear()
	_doubted.clear()
	others.clear()
	last_event = {}

## How containers are keyed: MUME's keyword and where it is, since a backpack worn and a backpack
## carried are two.
static func container_key(keyword: String, where: String) -> String:
	return keyword + "|" + where

## The container last listed under this keyword and place, or an empty Dictionary. With `where`
## empty, the latest listed under the keyword anywhere.
func container(keyword: String, where: String = "") -> Dictionary:
	if not where.is_empty():
		return containers.get(container_key(keyword, where), {})
	var keys: Array = containers.keys()
	for i: int in range(keys.size() - 1, -1, -1):
		var entry: Dictionary = containers[keys[i]]
		if str(entry.get("keyword", "")) == keyword:
			return entry
	return {}

## The things worn in one slot ("finger", "belt", "wielded"), in MUME's order.
func worn_in(slot: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in equipment:
		if str(item.get("slot", "")) == slot:
			result.append(item)
	return result

## The belt itself, "worn as belt", or an empty Dictionary. It shares the slot "belt" with the
## things fastened to it; the label tells them apart.
func belt() -> Dictionary:
	for item: Dictionary in worn_in("belt"):
		if str(item.get("label", "")) == "worn as belt":
			return item
	return {}

## The things fastened to the belt, "worn on belt", in MUME's order.
func on_belt() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in worn_in("belt"):
		if str(item.get("label", "")) != "worn as belt":
			result.append(item)
	return result

## Stub. Someone else's equipment, from a look at them: this is where a named mob's real gear
## goes to MobDatabase, and later onto its figure. Nothing reads it yet beyond `others`.
func show_others_equipment(_owner: String, _items: Array[Dictionary]) -> void:
	pass

## A thief's peek at someone's inventory; `owner` is empty when the reply did not name them. Kept by owner (lower
## case) and announced; the details dialog (ExaminePopup) shows it under the figure's equipment.
func show_peek(owner: String, items: Array[Dictionary]) -> void:
	_keep(peeks, owner.to_lower(), items, OTHERS_KEPT)
	peeked.emit(owner, items)

func _items(listed: Variant, worn: bool) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not listed is Array:
		return result
	for entry: Variant in listed:
		if not entry is Dictionary:
			continue
		var flags := PackedStringArray()
		var given: Variant = entry.get("flags", [])
		if given is Array:
			for flag: Variant in given:
				flags.append(str(flag))
		var item := {
			"name": _text(entry.get("name")),
			"count": int(entry.get("count", 1)),
			"condition": entry.get("condition"),
			"flags": flags,
			"text": _text(entry.get("text")),
		}
		for field: String in ["handle", "selector", "index"]:
			if entry.has(field):
				item[field] = entry[field]
		if worn:
			item["slot"] = _text(entry.get("slot"))
			item["label"] = _text(entry.get("label"))
			item["twoHanded"] = bool(entry.get("twoHanded", false))
		result.append(item)
	return result

## Puts `value` under `key` as the newest entry, dropping the oldest past `limit`.
static func _keep(store: Dictionary, key: String, value: Variant, limit: int) -> void:
	store.erase(key)
	store[key] = value
	while store.size() > limit:
		store.erase(store.keys()[0])

static func _text(value: Variant) -> String:
	return "" if value == null else str(value)
