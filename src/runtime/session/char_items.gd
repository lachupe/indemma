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
# The listings are the truth. MUME counts namesakes by their place in its own list ("2.helm"), so
# between listings the carried list is in doubt: carried_word() is the one way to name a carried
# thing, and ask_carried() the one way the list is read again (docs/current/session-and-protocol.md).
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
signal item_used_up(item: String)
signal carried_doubt_changed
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
const DOUBT_WAIT_S: float = 3.0
const ASK_RETRY_S: float = 1.0
const REFUSED_WAIT_S: float = 3.0
const LISTING_WAIT_S: float = 10.0
const CUTS_ALLOWED: int = 2
const MISSES_ALLOWED: int = 3
const ANSWER_WAIT_S: float = 8.0
const UNSEEN_THING: String = "something"
const GAINS: PackedStringArray = ["get", "remove", "receive"]
const LOSSES: PackedStringArray = ["wear", "wield", "hold", "put", "drop", "give"]
const USES_UP: PackedStringArray = ["eat", "drink", "quaff", "recite"]
const BRINGS_UNNAMED: PackedStringArray = ["butcher", "scalp", "cook", "empty"]
const MAY_BRING: PackedStringArray = ["draw"]
enum Moves {NONE, LEAVING, COMING}
const EQUAL_KINDS: PackedStringArray = ["food", "herb"]
const EQUAL_NOUNS: PackedStringArray = ["potion", "scroll"]
const UNCLEAR: PackedStringArray = ["unknown", "ambiguous"]
const READING: String = "Reading your inventory again…"
const ASKING: String = "Asking what you carry…"
const PARTLY: String = "Only part of what you carry was listed. Type inventory."
const UNRECOGNISED: String = "Reply not recognised. Type inventory to refresh."
const UNANSWERED: String = "Inventory unanswered. Type inventory to try again."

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

var quiet: QuietRead = null
var sink: CommandSink = null
var carried_doubted: bool = false
var carried_unclear: bool = false
var carried_gains: int = 0
var _wanted: bool = false
var _asking: bool = false
var _ask_in: float = 0.0
var _cuts: int = 0
var _misses: int = 0
var _unrecognised: bool = false
var _doubts: int = 0
var _asked_at: int = -1
var _commands: Dictionary[String, Dictionary] = {}
var _told: Dictionary[String, int] = {}
var _late: Dictionary[String, int] = {}
var _late_left: float = 0.0
var _mixed: Array[String] = []
var asking_waits: Callable = Callable()

func ask_through(reader: QuietRead, commands: CommandSink) -> void:
	quiet = reader
	sink = commands

func listen(link: MumeLink) -> void:
	if _link == link:
		return
	if _link != null:
		PackageRouter.of(_link).off(receive)
	_link = link
	PackageRouter.of(link).on_each([Protocol.MMAPPER_CHAR_EQUIPMENT, Protocol.MMAPPER_CHAR_INVENTORY, Protocol.MMAPPER_CHAR_CONTAINER,
		Protocol.MMAPPER_CHAR_ITEM, Protocol.MMAPPER_CHAR_COMMAND, Protocol.MMAPPER_COMBAT_EVENT], receive)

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
			on_command(payload)
			command_observed.emit(payload)
		Protocol.MMAPPER_COMBAT_EVENT:
			on_recited(payload)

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
	forget_renumbered(equipment, items, "used", "equipment.")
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
		on_carried_cut()
		return
	var behind: bool = _asked_at >= 0 and _asked_at != _doubts
	_asking = false
	_asked_at = -1
	resume_carried()
	_ask_in = ASK_RETRY_S
	if behind and inventory_known:
		return
	forget_renumbered(inventory, items, "carried", "inventory.")
	inventory = items
	inventory_known = true
	inventory_received += 1
	carried_doubted = behind
	carried_unclear = behind
	_late.clear()
	_mixed.clear()
	_wanted = false
	inventory_changed.emit(inventory)

func on_carried_cut() -> void:
	if _asking or _wanted or carried_doubted:
		_cuts += 1
		_ask_in = ASK_RETRY_S
	_asking = false
	_asked_at = -1
	inventory_cut.emit()
	if carried_given_up():
		_wanted = false
		carried_doubt_changed.emit()

static func uncertain_containers(before: Array, after: Array, sorter: ItemClassifier) -> Dictionary[String, bool]:
	var uncertain: Dictionary[String, bool] = {}
	var signatures: Array[Array] = []
	for listing: Array in [before, after]:
		var signature: Array[Array] = []
		var seen: Dictionary[String, bool] = {}
		for entry: Variant in listing:
			if not entry is Dictionary:
				continue
			var item_name: String = str(entry.get("name", ""))
			if not sorter.classify(item_name).container:
				continue
			var count: int = int(entry.get("count", 1))
			if seen.has(item_name) or count > 1:
				uncertain[sorter.keyword(item_name)] = true
			seen[item_name] = true
			signature.append([item_name, count, entry.get("slot")])
		signatures.append(signature)
	if signatures[0] != signatures[1]:
		uncertain["*"] = true
	return uncertain

func forget_renumbered(before: Array, after: Array, where: String, prefix: String) -> void:
	if classifier == null or containers.is_empty():
		return
	var uncertain: Dictionary[String, bool] = uncertain_containers(before, after, classifier)
	for key: String in containers.keys():
		var listing: Dictionary = containers[key]
		if listing.get("where") != where and not key.begins_with(prefix):
			continue
		if uncertain.has("*") or uncertain.has(str(listing.keyword)) or uncertain.has(key.rsplit(".", true, 1)[-1]):
			containers.erase(key)
			_doubted.erase(key)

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
	var key: String = _text(payload.get("target"))
	if key.is_empty():
		key = container_key(keyword, where)
	listing["complete"] = not Protocol.cut_short(payload) and payload.get("contentsKnown") != false
	if not listing.complete and not listing.closed and containers.has(key) and not _doubted.has(key):
		var previous: Dictionary = containers[key]
		if previous.get("complete") == true and not previous.closed:
			listing["items"] = previous.items
			listing["listingMode"] = previous.get("listingMode", "unknown")
		elif previous.get("complete") == false and not previous.closed:
			return
	_doubted.erase(key)
	_keep(containers, key, listing, CONTAINERS_KEPT)
	containers_received += 1
	container_changed.emit(key, listing)

func on_item(event: Dictionary) -> void:
	last_event = event
	events_received += 1
	var action: String = _text(event.get("action"))
	var item: String = _text(event.get("item"))
	if action != "refused":
		doubt_containers(item, _text(event.get("container")))
	if _late.has(action):
		_late[action] -= 1
		if _late[action] <= 0:
			_late.erase(action)
	else:
		_told[action] = _told.get(action, 0) + 1
	if action in GAINS:
		carried_gained(item)
	elif action in LOSSES:
		carried_lost(item)
	elif action == "light":
		doubt_carried()
	item_event.emit(event)

func on_command(event: Dictionary) -> void:
	var before: Moves = moves_under_way()
	follow_command(event)
	if moves_under_way() != before:
		carried_doubt_changed.emit()

func follow_command(event: Dictionary) -> void:
	var id: String = _text(event.get("id"))
	var status: String = _text(event.get("status"))
	var command: String = _text(event.get("command")).strip_edges().to_lower()
	var asked: Dictionary = _commands.get(id, {})
	var action: String = _text(event.get("action"))
	if action.is_empty():
		action = _text(asked.get("action")) if command.is_empty() else command.get_slice(" ", 0)
	if status == "pending":
		if _commands.is_empty():
			_told.clear()
		if not id.is_empty():
			_commands[id] = {"action": action, "all": command.contains(" all"), "command": command}
		return
	_commands.erase(id)
	if status == "refused":
		return
	var told: int = _told.get(action, 0)
	var took_all: bool = TypedRead.flag(asked, "all")
	_told[action] = 0 if took_all else maxi(0, told - 1)
	var unseen: bool = status in UNCLEAR
	if action == "eat" and (status == "observed" or TypedRead.int_of(event, "successes", 0) > 0):
		carried_eaten(TypedRead.text(asked, "command") if command.is_empty() else command)
	elif action in BRINGS_UNNAMED:
		carried_unknown()
	elif unseen and action in GAINS and told == 0:
		_late[action] = _late.get(action, 0) + 1
		_late_left = ANSWER_WAIT_S
		doubt_carried()
	elif action in USES_UP or (unseen and action in LOSSES + MAY_BRING):
		doubt_carried()

func carried_gained(item: String) -> void:
	carried_gains += 1
	if item.is_empty() or item.to_lower() == UNSEEN_THING:
		carried_unknown()
		return
	if inventory_known:
		inventory.push_front({"name": item, "count": 1, "condition": null, "flags": PackedStringArray(), "text": item})
	doubt_carried()

func carried_lost(item: String) -> void:
	var name_lost: String = item.strip_edges().to_lower()
	var rows: Array[int] = []
	for i: int in range(inventory.size()):
		if str(inventory[i]["name"]).to_lower() == name_lost:
			rows.append(i)
	if rows.size() > 1 and not equal_kind(item):
		_mixed.append(name_lost)
	if not rows.is_empty():
		var left: int = int(inventory[rows[0]]["count"]) - 1
		if left > 0:
			inventory[rows[0]]["count"] = left
		else:
			inventory.remove_at(rows[0])
	doubt_carried()

func carried_eaten(command: String) -> void:
	var parts: PackedStringArray = command.get_slice(" ", 1).split(".")
	var word: String = parts[-1]
	var nth: int = 1
	if parts.size() > 1 and parts[-2].is_valid_int():
		nth = int(parts[-2])
	var place: int = 1
	for item: Dictionary in inventory:
		if classifier == null or not classifier.answers(_text(item.get("name")), word):
			continue
		place += TypedRead.int_of(item, "count", 1)
		if nth < place:
			var named: String = _text(item.get("name"))
			carried_lost(named)
			item_used_up.emit(named)
			return
	doubt_carried()

func on_recited(event: Dictionary) -> void:
	var read_out: String = _text(event.get("effect"))
	if classifier == null or _text(event.get("kind")) != "cast" or _text(event.get("phase")) != "done" \
			or _text(event.get("actor")) != "you" or classifier.noun(read_out) != "scroll":
		return
	for item: Dictionary in inventory:
		if classifier.normalise(_text(item.get("name"))) == classifier.normalise(read_out):
			carried_lost(_text(item.get("name")))
			return
	doubt_carried()

func carried_unknown() -> void:
	carried_unclear = inventory_known
	doubt_carried()

func doubt_carried() -> void:
	_doubts += 1
	if not inventory_known:
		return
	resume_carried()
	if not carried_doubted:
		carried_doubted = true
		if not _asking:
			_ask_in = DOUBT_WAIT_S
	carried_doubt_changed.emit()

func carried_word(items: Array, index: int, moving: bool = false) -> String:
	if classifier == null or not inventory_known or index < 0 or index >= items.size():
		return ""
	if not carried_doubted and not moving and moves_under_way() == Moves.NONE:
		return classifier.target_in(items, index)
	if carried_unclear or moves_under_way() == Moves.COMING:
		return ""
	var item: Dictionary = items[index]
	var named: String = _text(item.get("name"))
	if named.to_lower() in _mixed:
		return ""
	var word: String = classifier.keyword(named, TypedRead.int_of(item, "count", 1))
	return word if only_one(items, word, named) and only_one(inventory, word, named) else ""

func carried_of(category: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if classifier == null:
		return found
	var places: Dictionary[String, Array] = {"inventory": inventory, "equipment": equipment}
	for place: String in places:
		var listing: Array = places[place]
		for index: int in range(listing.size()):
			var named: String = _text((listing[index] as Dictionary).get("name"))
			if named.is_empty() or str(classifier.classify(named).get("category", "")) != category:
				continue
			var word: String = carried_word(listing, index)
			if not word.is_empty():
				found.append({"place": place, "word": word, "keyword": classifier.keyword(named)})
	return found

func only_one(items: Array, word: String, named: String) -> bool:
	var rows: Array = items.filter(func(other: Dictionary) -> bool: return classifier.answers(_text(other.get("name")), word))
	return rows.size() <= 1 or (equal_kind(named) and rows.all(func(other: Dictionary) -> bool: return other.get("name") == named))

func equal_kind(named: String) -> bool:
	if classifier == null:
		return false
	var sorted: Dictionary = classifier.classify(named)
	return str(sorted["category"]) in EQUAL_KINDS or classifier.singular(str(sorted["noun"])) in EQUAL_NOUNS

func moves_under_way() -> Moves:
	if not _late.is_empty() or under_way(GAINS + BRINGS_UNNAMED + MAY_BRING):
		return Moves.COMING
	return Moves.LEAVING if under_way(LOSSES + USES_UP) else Moves.NONE

func under_way(actions: PackedStringArray) -> bool:
	return _commands.values().any(func(asked: Dictionary) -> bool: return _text(asked.get("action")) in actions)

func carried_note() -> String:
	if _unrecognised:
		return UNRECOGNISED
	if _misses >= MISSES_ALLOWED:
		return UNANSWERED
	if carried_given_up():
		return PARTLY
	if not inventory_known:
		return ASKING
	return READING if carried_doubted or moves_under_way() != Moves.NONE else ""

func carried_wanted() -> bool:
	return (_wanted or carried_doubted) and not carried_given_up()

func want_carried(after: float = 0.0) -> void:
	_wanted = true
	resume_carried()
	if _asking:
		return
	_ask_in = after
	if after <= 0.0 and not ask_carried():
		_ask_in = ASK_RETRY_S

func carried_asked() -> bool:
	return _asking

func resume_carried() -> void:
	_unrecognised = false
	_cuts = 0
	_misses = 0

func carried_given_up() -> bool:
	return _unrecognised or _cuts >= CUTS_ALLOWED or _misses >= MISSES_ALLOWED

func ask_carried(window: Node = null, bracket: bool = true, pressed: bool = false) -> bool:
	if (_asking and not (pressed and quiet != null and quiet.holds("inventory"))) or carried_given_up():
		return false
	if quiet != null and quiet.quiet >= 1:
		_asking = quiet.ask("inventory", on_carried_reply, AutoCommands.SOURCE_INVENTORY, "", false, window, Callable(), bracket, pressed) != QuietRead.Way.NONE
	elif sink != null and _commands.is_empty():
		if pressed:
			_asking = sink.send_pressed_by("inventory", AutoCommands.SOURCE_INVENTORY, func() -> bool: return sink.send("inventory", false))
		else:
			_asking = sink.send_auto("inventory", AutoCommands.SOURCE_INVENTORY)
	if _asking:
		_asked_at = _doubts
		_ask_in = LISTING_WAIT_S
	return _asking

func on_carried_reply(reply: Dictionary) -> void:
	if not _asking:
		return
	if reply.get("processed") == true and reply.get("text") == "inventory":
		_unrecognised = true
		carried_unclear = inventory_known
		carried_doubted = inventory_known
		_wanted = false
		end_missing_read(false)
		carried_doubt_changed.emit()
		return
	if _text(reply.get("status")) == "done":
		return
	var sent: bool = not _text(reply.get("id")).is_empty()
	end_missing_read(sent and _text(reply.get("status")) != "stopped")
	_ask_in = REFUSED_WAIT_S

func end_missing_read(count_failure: bool) -> void:
	_asking = false
	_asked_at = -1
	if count_failure:
		_misses += 1
		if carried_given_up():
			_wanted = false
			carried_doubt_changed.emit()

func _process(delta: float) -> void:
	FrameBudget.begin(&"session.char_items")
	process_frame_work(delta)
	FrameBudget.end(&"session.char_items")

func process_frame_work(delta: float) -> void:
	if not _late.is_empty():
		_late_left -= delta
		if _late_left <= 0.0:
			_late.clear()
			carried_doubt_changed.emit()
	if not _asking and not carried_wanted():
		return
	_ask_in -= delta
	if _ask_in > 0.0:
		return
	if (_asking and quiet != null and quiet.waiting_for("inventory")) or (asking_waits.is_valid() and bool(asking_waits.call())):
		_ask_in = ASK_RETRY_S
		return
	if _asking:
		end_missing_read(true)
	if carried_wanted() and not ask_carried():
		_ask_in = ASK_RETRY_S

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
	carried_doubted = false
	carried_unclear = false
	_wanted = false
	_asking = false
	_asked_at = -1
	resume_carried()
	_commands.clear()
	_told.clear()
	_late.clear()
	_mixed.clear()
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
