extends RefCounted

# What the inventory window shows, and the MUME commands its drags turn into.
#
# The listings MMapper publishes (src/runtime/session/char_items.gd) are the truth: each one replaces
# what is kept here. Between listings, the one-line replies MUME gives to wear, remove, get, put,
# drop and give (MMapper.Char.Item) are applied at once, so that an item dragged to a slot moves
# as soon as MUME has said it did; the next listing corrects whatever such a guess got wrong. An
# item moved that way is marked `guessed` until a listing confirms it.
#
# The containers are the character's own: whatever is worn or carried that holds things (a
# backpack on the back, a sable and pouches on the belt, a keyring on the wrist, a bag carried),
# one tab each, in MUME's order, plus any other container MMapper reports as used or carried.
# MUME heads a container's listing with its own keyword and where it is ("pouch (used) :"), which
# cannot tell two pouches apart, so a listing that answers a look this window sent goes to the
# container it asked about.
#
# Commands name items as MUME counts them: "wear 2.boots feet" for the second pair of boots carried,
# "remove 2.ring" for the second ring worn. A container is named by the list it stands in and its place
# among its namesakes there, which MMapper resolves: "put wafer equipment.2.pouch", "get flask
# equipment.backpack", "put wafer inventory.sack"; one only a listing named, by MUME's own keyword.
#
# While MMapper's list of what is carried is in doubt, a carried thing has no name here either: carried_word() asks
# CharItems, the owner of that doubt (docs/current/session-and-protocol.md).
#
# The model has no signals: the feature (inventory.gd) redraws the window when apply_event() says
# something moved. tests/inventory_model_smoke.gd drives every function here directly.


const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
## The slot ids of the paper doll, as MMapper maps MUME's labels to them.
const KNOWN_SLOTS: PackedStringArray = ["head", "neck", "about", "body", "arms", "hands", "wrist", "finger",
	"waist", "belt", "legs", "feet", "shield", "wielded", "held", "light", "back", "across_back"]
## What MUME prints for each slot, for an item moved into it before a listing says so.
const LABELS: Dictionary = {"head": "worn on head", "neck": "worn around neck", "about": "worn about body",
	"body": "worn on body", "arms": "worn on arms", "hands": "worn on hands", "wrist": "worn on wrist",
	"finger": "worn on finger", "waist": "worn about waist", "belt": "worn on belt", "legs": "worn on legs",
	"feet": "worn on feet", "shield": "worn as shield", "wielded": "wielded", "held": "held",
	"light": "used as light", "back": "worn on back", "across_back": "worn across back"}
## Slots where a wear command names the place, because MUME would otherwise choose: a lantern
## may be held or hung on the belt, a jewel worn on the neck, a wrist or a finger.
const PLACED: PackedStringArray = ["neck", "wrist", "finger", "belt"]
## How long a look this window sent waits for its listing, in milliseconds.
const LOOK_WAIT_MS: int = 15000
const READING_WORN: String = "Reading what you wear again…"
const LOOK_AGAIN: String = "Its place in the container is not known. Look into the container again."

var classifier: ItemClassifier
var char_items: CharItemsScript = null
var equipment: Array[Dictionary] = []
var inventory: Array[Dictionary] = []
var unplaced_worn: Array[String] = []
var equipment_known: bool = false
var inventory_known: bool = false
## When each listing last arrived, in engine ticks; -1 before one did.
var equipment_ms: int = -1
var inventory_ms: int = -1
## The containers, in the order the tabs stand: each with id, keyword (the word a command names
## it by), where ("used", "carried", or MUME's own for one only a listing named), source
## ("equipment", "inventory" or "listing"), index into that list, and name.
var tabs: Array[Dictionary] = []
## What each container was last seen to hold, by tab id: items, closed, and ms, when.
var contents: Dictionary = {}
## Looks this window sent and is waiting for: tab id, where, and ms.
var pending_looks: Array[Dictionary] = []
var pending: Array[Dictionary] = []
var _answered: Array[Dictionary] = []
var _before: Dictionary = {}
var room_tabs: Array[Dictionary] = []
## The room's containers opened here (a corpse, a chest on the floor; FIX.819), after the character's own tabs: each
## with id "room|<target>", keyword, where "here", source "room", index (its place in the room's objects), name and
## target, what a command names it by ("2.corpse"). Set by set_room_containers().

func _init(sorter: ItemClassifier = null) -> void:
	classifier = sorter if sorter != null else SessionReaders.bare_classifier()

# -- Listings -----------------------------------------------------------------------------------

func set_equipment(items: Array) -> void:
	drop_predictions()
	invalidate_changed_containers(equipment, items, "equipment")
	equipment = _copy(items)
	unplaced_worn.clear()
	equipment_known = true
	equipment_ms = Time.get_ticks_msec()
	rebuild_tabs()

func set_inventory(items: Array) -> void:
	drop_predictions()
	invalidate_changed_containers(inventory, items, "inventory")
	inventory = _copy(items)
	inventory_known = true
	inventory_ms = Time.get_ticks_msec()
	rebuild_tabs()

## Container ordinals can shift when a bag is given away or stolen. Keep stable caches,
## but never attach old contents to a different same-keyword bag after a listing changes.
func invalidate_changed_containers(before: Array, after: Array, role: String) -> void:
	var signatures: Array = []
	for listing: Array in [before, after]:
		var signature: Array = []
		for entry: Variant in listing:
			# What is no item is passed over, as _copy() passes it over.
			if entry is Dictionary and classifier.classify(str(entry.get("name", ""))).container:
				signature.append([entry.get("name"), entry.get("count", 1)])
		signatures.append(signature)
	if signatures[0] != signatures[1]:
		for tab: Dictionary in tabs:
			if tab.get("source") == role:
				contents.erase(tab.id)

## A container's listing. Returns the tab id it went to, or "" when it is not the character's
## (a corpse or a chest in the room, which the room's own view shows).
func set_container(listing: Dictionary) -> String:
	var keyword: String = str(listing.get("keyword", ""))
	var where: String = str(listing.get("where", ""))
	if where == "here":
		return ""
	var tab_id: String = ""
	var target: String = str(listing.get("target", ""))
	if not target.is_empty():
		for tab: Dictionary in tabs:
			if container_target(str(tab.id)) == target:
				tab_id = tab.id
				break
	elif not listing.has("snapshotId"):
		# Compatibility with older bridges; the current protocol never guesses an association.
		tab_id = _claim_pending(where)
		if tab_id.is_empty():
			var candidates: Array = tabs.filter(func(tab: Dictionary) -> bool:
				return tab.source not in ["listing", "room"] and (where.is_empty() or tab.where == where) and _tab_answers(tab, keyword))
			if candidates.size() == 1:
				tab_id = candidates[0].id
	if tab_id.is_empty() and listing.has("snapshotId"):
		return ""
	if tab_id.is_empty():
		tab_id = "listing|%s|%s" % [keyword, where]
		if tab_of(tab_id).is_empty():
			tabs.append({"id": tab_id, "keyword": keyword, "where": where, "source": "listing", "index": -1,
				"name": keyword})
	contents[tab_id] = {"items": _copy(listing.get("items", [])), "closed": bool(listing.get("closed", false)),
		"ms": Time.get_ticks_msec(), "target": target, "snapshotId": listing.get("snapshotId", ""), "listingMode": listing.get("listingMode", "unknown")}
	return tab_id

## The room's containers to show as tabs, from RoomContents (its `looked`, the one owner of what a container here
## holds; set_container() leaves "here" to it): each {target, keyword, name, index, looked}. A container's tab keeps
## what it was last seen to hold while `looked` is empty (a get clears RoomContents' listings) until it is looked into
## again; one no longer listed loses its tab.
func set_room_containers(found: Array) -> void:
	var kept: Dictionary = {}
	room_tabs.clear()
	for entry: Dictionary in found:
		var target: String = str(entry.get("target", ""))
		if target.is_empty():
			continue
		var tab_id: String = "room|" + target
		kept[tab_id] = true
		room_tabs.append({"id": tab_id, "keyword": str(entry.get("keyword", "")), "where": "here", "source": "room",
			"index": int(entry.get("index", -1)), "name": str(entry.get("name", "")), "target": target})
		var looked: Dictionary = entry.get("looked", {})
		if looked.has("items"):
			var unplaced: Array = looked.get("unplaced", [])
			contents[tab_id] = {"items": _copy(looked.get("items", [])), "closed": false, "ms": Time.get_ticks_msec(),
				"target": target, "snapshotId": "", "listingMode": str(looked.get("listingMode", "unknown")),
				"unplaced": unplaced.duplicate()}
	for tab_id: Variant in contents.keys():
		if str(tab_id).begins_with("room|") and not kept.has(tab_id):
			contents.erase(tab_id)
	rebuild_tabs()

func _tab_answers(tab: Dictionary, keyword: String) -> bool:
	if keyword.is_empty():
		return false
	return tab.keyword == keyword or classifier.answers(str(tab.name), keyword)

## The oldest look still waiting whose place fits, taken off the list; MUME answers in order.
func _claim_pending(where: String) -> String:
	var now: int = Time.get_ticks_msec()
	for i: int in range(pending_looks.size() - 1, -1, -1):
		if now - int(pending_looks[i].ms) > LOOK_WAIT_MS:
			pending_looks.remove_at(i)
	for i: int in range(pending_looks.size()):
		var look: Dictionary = pending_looks[i]
		if where.is_empty() or look.where == where:
			pending_looks.remove_at(i)
			return str(look.tab)
	return ""

## Notes that a look was sent into the container of this tab, so that its listing comes here.
func expect_look(tab_id: String) -> void:
	var tab: Dictionary = tab_of(tab_id)
	if tab.is_empty():
		return
	pending_looks.append({"tab": tab_id, "where": tab.where, "ms": Time.get_ticks_msec()})

## The containers from what is worn, then what is carried, then what only a listing named. Each
## worn or carried container is numbered among its namesakes in the same place, so that a tab
## keeps its id -- and what it was seen to hold -- when the listings are replaced.
func rebuild_tabs() -> void:
	var listed: Array[Dictionary] = []
	for tab: Dictionary in tabs:
		if tab.source == "listing":
			listed.append(tab)
	var built: Array[Dictionary] = []
	var seen: Dictionary = {}
	for pair: Array in [["equipment", "used", equipment], ["inventory", "carried", inventory]]:
		var list: Array[Dictionary] = pair[2]
		for i: int in range(list.size()):
			var name: String = str(list[i].get("name", ""))
			if not bool(classifier.classify(name).container):
				continue
			var word: String = classifier.keyword(name)
			var key: String = "%s|%s" % [pair[1], word]
			seen[key] = int(seen.get(key, 0)) + 1
			built.append({"id": "%s|%d" % [key, seen[key]], "keyword": word, "where": pair[1], "source": pair[0],
				"index": i, "name": name})
	# A listing-only container that a worn or carried one now answers for gives it what it held.
	for tab: Dictionary in listed:
		var owner: Dictionary = {}
		for candidate: Dictionary in built:
			if (str(tab.where).is_empty() or candidate.where == tab.where) and _tab_answers(candidate, str(tab.keyword)):
				owner = candidate
				break
		if owner.is_empty():
			built.append(tab)
		elif contents.has(tab.id):
			if not contents.has(owner.id) or int(contents[owner.id].ms) < int(contents[tab.id].ms):
				contents[owner.id] = contents[tab.id]
			contents.erase(tab.id)
	built.append_array(room_tabs)
	tabs = built

func tab_of(tab_id: String) -> Dictionary:
	for tab: Dictionary in tabs:
		if tab.id == tab_id:
			return tab
	return {}

## What a tab's container holds, as last seen, or an empty Dictionary while it is not known.
func contents_of(tab_id: String) -> Dictionary:
	return contents.get(tab_id, {})

## Nothing observed outlives the link.
func forget() -> void:
	equipment.clear()
	unplaced_worn.clear()
	inventory.clear()
	equipment_known = false
	inventory_known = false
	equipment_ms = -1
	inventory_ms = -1
	tabs.clear()
	room_tabs.clear()
	contents.clear()
	pending_looks.clear()
	drop_predictions()

# -- The paper doll -----------------------------------------------------------------------------

## The indices into `equipment` of what is worn in one cell group of the paper doll, in MUME's
## order. "waist" holds the belt itself, which MMapper files under "belt" with the label "worn
## as belt"; "belt" holds what is fastened to it; "other" what no known slot takes.
func worn_in(slot: String) -> Array[int]:
	var found: Array[int] = []
	for i: int in range(equipment.size()):
		if cell_of(equipment[i]) == slot:
			found.append(i)
	return found

static func cell_of(item: Dictionary) -> String:
	var slot: String = str(item.get("slot", ""))
	if slot == "belt" and str(item.get("label", "")) == "worn as belt":
		return "waist"
	return slot if slot in KNOWN_SLOTS else "other"

# -- Commands -----------------------------------------------------------------------------------

## The item a drag started from: {role, index, tab}. Empty when it is gone.
func item_at(source: Dictionary) -> Dictionary:
	var list: Array = _list_of(source)
	var index: int = int(source.get("index", -1))
	return list[index] if index >= 0 and index < list.size() else {}

func is_still(source: Dictionary) -> bool:
	return not source.has("observed_item") or source.observed_item == item_at(source)

func _list_of(where: Dictionary) -> Array:
	match str(where.get("role", "")):
		"equipment":
			return equipment
		"inventory":
			return inventory
		"container":
			return contents_of(str(where.get("tab", ""))).get("items", [])
	return []

func selector_of(source: Dictionary) -> String:
	if item_at(source).is_empty():
		return ""
	if str(source.get("role", "")) == "container":
		return SubjectVerbs.item_target(contents_of(str(source.get("tab", ""))), int(source.index), classifier)
	if str(source.get("role", "")) == "inventory":
		return carried_word(int(source.index))
	return worn_word(int(source.index))

func worn_word(index: int) -> String:
	var item: Dictionary = equipment[index] if index >= 0 and index < equipment.size() else {}
	var word: String = classifier.keyword(str(item.get("name", "")), TypedRead.int_of(item, "count", 1))
	return classifier.target_in(equipment, index) if classifier.sure_in(equipment, word, unplaced_worn) else ""

func worn_unsure() -> bool:
	return not unplaced_worn.is_empty() and range(equipment.size()).any(func(i: int) -> bool: return worn_word(i).is_empty())

func contents_unsure(tab_id: String) -> bool:
	var held: Dictionary = contents_of(tab_id)
	var items: Array = held.get("items", [])
	return range(items.size()).any(func(i: int) -> bool: return _place_unsure(held, i))

func _place_unsure(held: Dictionary, index: int) -> bool:
	var items: Array = held.get("items", [])
	var unplaced: Array = held.get("unplaced", [])
	if unplaced.is_empty() or index < 0 or index >= items.size():
		return false
	var item: Dictionary = items[index]
	return not classifier.sure_in(items, classifier.keyword(str(item.get("name", "")), TypedRead.int_of(item, "count", 1)), unplaced)

func held_note(source: Dictionary, target: Dictionary = {}) -> String:
	for end: Dictionary in [source, target]:
		var role: String = str(end.get("role", ""))
		var index: int = int(end.get("index", -1))
		if role == "container":
			if _place_unsure(contents_of(str(end.get("tab", ""))), index):
				return LOOK_AGAIN
			var tab: Dictionary = tab_of(str(end.get("tab", "")))
			role = str(tab.get("source", ""))
			index = int(tab.get("index", -1))
		if role == "inventory" and index >= 0 and char_items != null and carried_word(index).is_empty():
			return char_items.carried_note()
		if role == "equipment" and index >= 0 and not unplaced_worn.is_empty() and worn_word(index).is_empty():
			return READING_WORN
	return ""

func carried_word(index: int) -> String:
	if char_items == null:
		return classifier.target_in(inventory, index)
	return char_items.carried_word(inventory, index, not _before.is_empty())

## The command a drag from `source` to `target` asks MUME for, or "" when that drop means
## nothing. Sources are {role: inventory|equipment|container, index, tab}; targets are
## {role: equipment, slot} for a paper-doll cell, {role: inventory, index} for the carried grid
## (index -1 for an empty cell), {role: container, tab} for a container's grid, and
## {role: drop} for the drop area.
##
## `what` names the item in place of its own place in the listing (a copy of a stack, Inventory.commands_for()).
func command_for(source: Dictionary, target: Dictionary, what: String = "") -> String:
	var item: Dictionary = item_at(source)
	if item.is_empty():
		return ""
	var from: String = str(source.get("role", ""))
	var to: String = str(target.get("role", ""))
	if what.is_empty():
		what = selector_of(source)
	if what.is_empty():
		return ""
	match [from, to]:
		["inventory", "equipment"]:
			var slot: String = str(target.get("slot", ""))
			if slot == "hand":
				slot = hand_slot(str(item.get("name", "")))
			return wear_command(what, slot)
		["equipment", "inventory"]:
			return "remove " + what
		["inventory", "container"]:
			var into: String = container_target(str(target.get("tab", "")))
			return "" if into.is_empty() else "put %s %s" % [what, into]
		["inventory", "inventory"]:
			# Onto a container carried in the grid: into it.
			var index: int = int(target.get("index", -1))
			if index < 0 or index == int(source.index) or index >= inventory.size():
				return ""
			var tab_id: String = tab_for("inventory", index)
			var into: String = container_target(tab_id)
			return "" if into.is_empty() else "put %s %s" % [what, into]
		["container", "inventory"]:
			var from_tab: String = str(source.get("tab", ""))
			return SubjectVerbs.take_from(what, container_target(from_tab))
		["inventory", "drop"]:
			return "drop " + what
	return ""

## What a drop on one of the doll's Hands asks for, by what the item is: a weapon is wielded (one-handed where
## the weapon allows: MUME's plain wield), a shield worn as one, anything else held -- a light too, as MUME holds
## one. MUME decides whether the Hand is free (decision 5: no pre-validation).
func hand_slot(item_name: String) -> String:
	match str(classifier.classify(item_name).get("category", "")):
		"weapon":
			return "wielded"
		"shield":
			return "shield"
	return "held"

## "wield sword", "wield claymore 2", "hold lantern", "wear ring finger", "wear boots": what dragging a carried
## item onto a slot asks for. "two_handed" is the doll's target over both Hands, MUME's two-handed wield
## (`wield <item> 2`, CONTEXT.md "Two-handed wield"): MUME's help (wield.txt) gives `wield claymore 2`, and no saved
## log shows the older `wield <item> t` accepted (FEAT.25 decision 29). "buckler" its cell at the shoulder, worn as a
## shield.
static func wear_command(what: String, slot: String) -> String:
	match slot:
		"auto":
			return "wear " + what
		"wielded":
			return "wield " + what
		"two_handed":
			return "wield %s 2" % what
		"buckler":
			return "wear %s shield" % what
		"held", "light":
			return "hold " + what
	var position: String = str({"waist": "asbelt", "wrist": "wrists", "across_back": "across"}.get(slot, slot))
	return "wear %s %s" % [what, position] if position in ["about", "asbelt", "belt", "feet", "hands", "neck", "across", "arms", "back", "body", "finger", "head", "legs", "shield", "wrists"] else ""

## The tab of the container at `index` of the equipment or the inventory, or "".
func tab_for(source: String, index: int) -> String:
	for tab: Dictionary in tabs:
		if tab.source == source and int(tab.index) == index:
			return tab.id
	return ""

## How a command names a tab's container: its keyword numbered among the namesakes worn and then
## carried, "2.pouch"; for one only a listing named, MUME's own keyword.
func container_target(tab_id: String) -> String:
	var tab: Dictionary = tab_of(tab_id)
	if tab.is_empty():
		return ""
	if tab.source == "listing":
		return str(tab.keyword)
	if tab.source == "room":
		return str(tab.target)
	if tab.source == "inventory":
		var carried: String = carried_word(int(tab.index))
		return "" if carried.is_empty() else "inventory." + carried
	var word: String = str(tab.keyword)
	if not classifier.sure_in(equipment, word, unplaced_worn):
		return ""
	return "equipment." + ItemClassifier.target(word, classifier.nth_in(equipment, int(tab.index), word))

## How a command that looks in the equipment and then the inventory names the item at `index` of `role`: its keyword
## numbered among its namesakes worn and then carried, always with the number ("1.lantern", "2.lantern"), as MUME
## searches those places in that order (help specifying_objects.txt). "" where no word is sure. FEAT.31: `fill`.
func worn_then_carried(role: String, index: int, copy: int = 0) -> String:
	var list: Array = equipment if role == "equipment" else inventory if role == "inventory" else []
	if index < 0 or index >= list.size() or "" in unplaced_worn or selector_of({"role": role, "index": index}).is_empty():
		return ""
	var item: Dictionary = list[index]
	var word: String = classifier.keyword(str(item.get("name", "")), int(item.get("count", 1)))
	if word.is_empty():
		return ""
	var nth: int = classifier.nth_in(list, index, word) + copy
	if role == "inventory":
		nth += classifier.nth_in(equipment, equipment.size(), word) - 1
	return "%d.%s" % [nth, word]

## Whether this item is lamp oil (the `oil` kind: "a dark coloured flask"), which fills a lantern (FEAT.31).
func is_oil(item: Dictionary) -> bool:
	return str(classifier.classify(str(item.get("name", ""))).get("kind", "")) == "oil"

func is_lantern(item: Dictionary) -> bool:
	return str(classifier.classify(str(item.get("name", ""))).get("kind", "")) == "lantern"

## Every lantern worn or carried, in MUME's order (worn, then carried; a grouped row one entry per copy):
## {role, index, target ("2.lantern"), label ("2.lantern (worn on belt)", "3.lantern (carried)")}. The chooser of
## FEAT.31 lists these.
func lanterns() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for role: String in ["equipment", "inventory"]:
		var list: Array = equipment if role == "equipment" else inventory
		for index: int in range(list.size()):
			var item: Dictionary = list[index]
			if not is_lantern(item):
				continue
			for copy: int in range(maxi(1, int(item.get("count", 1)))):
				var target: String = worn_then_carried(role, index, copy)
				if target.is_empty():
					continue
				var where: String = str(item.get("label", "worn")) if role == "equipment" else "carried"
				found.append({"role": role, "index": index, "target": target, "label": "%s (%s)" % [target, where],
					"name": str(item.get("name", "")), "copy": copy, "observed_item": item.duplicate(true)})
	return found

# -- MUME's replies, applied at once ------------------------------------------------------------

func apply_event(event: Dictionary, mark: String = "guessed") -> bool:
	var action: String = str(event.get("action", ""))
	var name: String = str(event.get("item", "")) if event.get("item") != null else ""
	match action:
		"wear", "wield", "hold", "light":
			var moved: Dictionary = _take(inventory, name)
			if moved.is_empty():
				moved = _guess(name)
			if moved.is_empty():
				return false
			var slot: String = str(event.get("slot", "")) if event.get("slot") != null else ""
			if slot.is_empty():
				slot = {"wield": "wielded", "hold": "held", "light": "held"}.get(action, "")
			if slot.is_empty():
				slot = str(classifier.classify(str(moved.name)).slot)
			moved["slot"] = slot
			moved["label"] = str(LABELS.get(slot, slot.replace("_", " ")))
			if action == "wield" and str(event.get("place", "") if event.get("place") != null else "") == "two-handed":
				moved["twoHanded"] = true
				moved["label"] = "wielded two-handed"
			moved[mark] = true
			equipment.append(moved)
			unplaced_worn.append(_seen_name(str(moved.name)))
		"remove":
			var index: int = find_in(equipment, name)
			_place_after_loss(equipment, name, unplaced_worn)
			if index < 0:
				return false
			var moved: Dictionary = equipment[index].duplicate()
			equipment.remove_at(index)
			moved.erase("slot")
			moved.erase("label")
			moved.erase("twoHanded")
			moved[mark] = true
			inventory.push_front(moved)
		"get":
			var from_tabs: Array[String] = _tabs_named(str(event.get("container", "")) if event.get("container") != null else "")
			var taken: Dictionary = {}
			if not name.is_empty():
				for tab_id: String in from_tabs:
					if contents.has(tab_id):
						_place_after_loss(contents[tab_id].items, name, _unplaced_in(tab_id), from_tabs.size() == 1)
			if not from_tabs.is_empty() and contents.has(from_tabs[0]):
				taken = _take(contents[from_tabs[0]].items, name)
			if taken.is_empty():
				taken = _guess(name)
			if taken.is_empty():
				return false
			taken["name"] = name
			taken["text"] = name
			taken[mark] = true
			inventory.push_front(taken)
		"put":
			var moved: Dictionary = _take(inventory, name)
			var into_tabs: Array[String] = _tabs_named(str(event.get("container", "")) if event.get("container") != null else "")
			for tab_id: String in into_tabs:
				if contents.has(tab_id):
					_unplaced_in(tab_id).append(_seen_name(str(moved.get("name", name))))
			if moved.is_empty():
				return false
			if not into_tabs.is_empty() and contents.has(into_tabs[0]):
				moved[mark] = true
				_add(contents[into_tabs[0]], moved)
		"drop", "give":
			if _take(inventory, name).is_empty():
				return false
		"receive":
			var given: Dictionary = _guess(name)
			if given.is_empty():
				return false
			given[mark] = true
			inventory.push_front(given)
		_:
			return false
	_forget_renumbered(name, ["equipment", "inventory"] if action in ["wear", "wield", "hold", "light", "remove"] else ["inventory"])
	rebuild_tabs()
	return true

func predict(source: Dictionary, target: Dictionary, copies: int) -> bool:
	var item: Dictionary = item_at(source)
	if item.is_empty():
		return false
	var events: Array[Dictionary] = move_events(source, target, str(item.get("name", "")))
	if events.is_empty():
		return false
	if _before.is_empty():
		_before = {"equipment": _copy(equipment), "inventory": _copy(inventory), "contents": contents.duplicate(true),
			"unplaced": unplaced_worn.duplicate()}
	var moved: bool = false
	for i: int in range(maxi(1, copies)):
		for event: Dictionary in events:
			if apply_event(event, "pending"):
				pending.append(event)
				moved = true
	return moved

func move_events(source: Dictionary, target: Dictionary, name: String) -> Array[Dictionary]:
	var from: String = str(source.get("role", ""))
	var to: String = str(target.get("role", ""))
	var into: String = ""
	if to == "container":
		into = str(tab_of(str(target.get("tab", ""))).get("name", ""))
	elif to == "inventory" and from == "inventory":
		into = str(tab_of(tab_for("inventory", int(target.get("index", -1)))).get("name", ""))
	var events: Array[Dictionary] = []
	match from:
		"equipment":
			events.append({"action": "remove", "item": name})
		"container":
			events.append({"action": "get", "item": name, "container": str(tab_of(str(source.get("tab", ""))).get("name", ""))})
		"inventory":
			pass
		_:
			return []
	match to:
		"equipment":
			events.append(worn_event(name, str(target.get("slot", ""))))
		"container":
			events.append({"action": "put", "item": name, "container": into})
		"inventory":
			if not into.is_empty():
				events.append({"action": "put", "item": name, "container": into})
			elif from == "inventory":
				return []
		"drop":
			events.append({"action": "drop", "item": name})
		"give":
			events.append({"action": "give", "item": name})
		_:
			return []
	return events

func worn_event(name: String, slot: String) -> Dictionary:
	var resolved: String = hand_slot(name) if slot == "hand" else slot
	match resolved:
		"wielded":
			return {"action": "wield", "item": name, "slot": "wielded"}
		"two_handed":
			return {"action": "wield", "item": name, "slot": "wielded", "place": "two-handed"}
		"held", "light":
			return {"action": "hold", "item": name, "slot": resolved}
		"buckler":
			return {"action": "wear", "item": name, "slot": "shield"}
		"auto":
			return {"action": "wear", "item": name}
	return {"action": "wear", "item": name, "slot": resolved}

func confirm(event: Dictionary) -> bool:
	var family: String = reply_family(str(event.get("action", "")))
	var name: String = str(event.get("item", "")) if event.get("item") != null else ""
	var at: int = -1
	for i: int in range(pending.size()):
		if reply_family(str(pending[i].action)) == family and (at < 0 or _names_match(str(pending[i].item), name)):
			at = i
			if _names_match(str(pending[i].item), name):
				break
	if family.is_empty() or at < 0:
		return apply_event(event)
	var answered: Dictionary = pending[at]
	pending.remove_at(at)
	_answered.append(answered)
	_mark_one(str(answered.item))
	return true

static func reply_family(action: String) -> String:
	match action:
		"wear", "wield", "hold", "light":
			return "on"
		"remove", "get", "put", "drop", "give":
			return action
	return ""

func _names_match(predicted: String, replied: String) -> bool:
	return not replied.is_empty() and (predicted.to_lower() == replied.strip_edges().to_lower() or classifier.answers(predicted, classifier.keyword(replied)))

func _mark_one(name: String) -> void:
	for list: Array in _shown_lists():
		for item: Dictionary in list:
			if bool(item.get("pending", false)) and str(item.get("name", "")) == name:
				item.erase("pending")
				item["guessed"] = true
				return

func _shown_lists() -> Array:
	var lists: Array = [equipment, inventory]
	for key: Variant in contents:
		lists.append(contents[key].get("items", []))
	return lists

func settle() -> void:
	for list: Array in _shown_lists():
		for item: Dictionary in list:
			if item.erase("pending"):
				item["guessed"] = true
	drop_predictions()

func revert() -> bool:
	if _before.is_empty():
		drop_predictions()
		return false
	equipment = _copy(_before.equipment)
	inventory = _copy(_before.inventory)
	contents = _before.contents
	unplaced_worn.assign(_before.unplaced)
	var answered: Array[Dictionary] = _answered.duplicate()
	drop_predictions()
	for event: Dictionary in answered:
		apply_event(event)
	rebuild_tabs()
	return true

func drop_predictions() -> void:
	pending.clear()
	_answered.clear()
	_before = {}

## The index in `list` of the item MUME named: the same name first, then the first that answers
## to its keyword ("You drop the key." names it by the word it matched). -1 when none.
func find_in(list: Array, name: String) -> int:
	if name.is_empty():
		return -1
	var wanted: String = name.strip_edges().to_lower()
	for i: int in range(list.size()):
		if str(list[i].get("name", "")).to_lower() == wanted:
			return i
	var word: String = classifier.keyword(name)
	for i: int in range(list.size()):
		if classifier.answers(str(list[i].get("name", "")), word):
			return i
	return -1

func _tabs_named(name: String) -> Array[String]:
	var found: Array[String] = []
	if name.is_empty():
		return found
	var wanted: String = name.strip_edges().to_lower()
	var word: String = classifier.keyword(name)
	var named: Array = tabs.filter(func(tab: Dictionary) -> bool: return str(tab.name).to_lower() == wanted)
	if named.is_empty():
		named = tabs.filter(func(tab: Dictionary) -> bool: return tab.keyword == word)
	found.assign(named.map(func(tab: Dictionary) -> String: return str(tab.id)))
	return found

static func _seen_name(name: String) -> String:
	var seen: String = name.strip_edges().to_lower()
	return "" if seen == CharItemsScript.UNSEEN_THING else seen

func _unplaced_in(tab_id: String) -> Array:
	var held: Dictionary = contents[tab_id]
	return held.get_or_add("unplaced", [])

func _place_after_loss(items: Array, name: String, unplaced: Array, only_here: bool = true) -> void:
	var lost: String = _seen_name(name)
	var rows: Array = items.filter(func(item: Dictionary) -> bool: return str(item.get("name", "")).to_lower() == lost)
	if rows.is_empty():
		var word: String = classifier.keyword(name)
		rows = items.filter(func(item: Dictionary) -> bool: return classifier.answers(str(item.get("name", "")), word))
	var row: Dictionary = rows[0] if not rows.is_empty() else {}
	var row_name: String = str(row.get("name", "")).to_lower()
	if not only_here or lost.is_empty() or row_name.is_empty() or (row_name != lost and rows.size() > 1) or ItemClassifier.loss_unsure(items, lost):
		unplaced.append(lost)
	elif rows.size() == 1:
		unplaced.erase(row_name)

func _forget_renumbered(name: String, places: Array) -> void:
	if not bool(classifier.classify(name).container):
		return
	var word: String = classifier.keyword(name)
	for tab: Dictionary in tabs:
		if tab.source in places and tab.keyword == word:
			contents.erase(tab.id)

## Takes one of the named item out of a container's items, a grouped line counting down.
func _take(items: Array, name: String) -> Dictionary:
	var index: int = find_in(items, name)
	if index < 0:
		return {}
	var line: Dictionary = items[index]
	var one: Dictionary = line.duplicate()
	one["count"] = 1
	if int(line.get("count", 1)) > 1:
		line["count"] = int(line.count) - 1
	else:
		items.remove_at(index)
	return one

static func _add(held: Dictionary, item: Dictionary) -> void:
	var items: Array = held["items"]
	if str(held.get("listingMode", "unknown")) == "separate":
		items.push_front(item)
		return
	for line: Dictionary in items:
		if str(line.get("name", "")) == str(item.get("name", "")):
			line["count"] = int(line.get("count", 1)) + int(item.get("count", 1))
			return
	items.append(item)

## An item known by nothing but its name, as a reply gave it.
static func _guess(name: String) -> Dictionary:
	if name.is_empty():
		return {}
	return {"name": name, "count": 1, "condition": null, "flags": PackedStringArray(), "text": name}

static func _copy(items: Variant) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if items is Array:
		for entry: Variant in items:
			if entry is Dictionary:
				result.append((entry as Dictionary).duplicate(true))
	return result
