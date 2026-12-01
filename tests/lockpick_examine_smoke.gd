# tier: fast
extends "res://tests/test_support.gd"

# Examining a set of lock picks on pointing (FEAT.56), headless, without the explorer: the inventory feature's
# window and model, a fake quiet reader in place of QuietRead. Pointing at a set sends one quiet examine by its place
# as MUME counts it, never a second while one is out, nothing while no read may go (observing, a password, a fight)
# and nothing for a set in a container; the reply is kept for that row until its listing changes, and the card shows
# that very set's words and upgrades, two sets of one name each their own. A grouped row is examined set by set.
#
# The examine lines below are a labelled stub: the upgrade sentences are Faine's (data/items/lockpick_upgrades.json),
# the rest of each description is made up; no live examine of an upgraded set is captured yet.
#
#   ./run.sh --headless --script tests/lockpick_examine_smoke.gd

const InventoryScript = preload("res://src/runtime/hud/inventory.gd")
const ItemSlot = preload("res://src/runtime/hud/item_slot.gd")
const ItemExamine = preload("res://src/runtime/hud/item_examine.gd")

const PICKS: String = "a set of lock picks"
## Stub: a set upgraded by Angdil and Saruman, MUME's wrap falling inside a sentence.
const UPGRADED: Array = ["This is a small set of thin, metal lockpicks. The edges of most picks have been",
	"carefully sharpened. A finely shaped lockpick has been engraved with a white hand."]
## Stub: a plain set.
const PLAIN: Array = ["This is a small set of thin, metal lockpicks."]

var inventory: InventoryScript
var asked: Array[String] = []
var replies: Array[Callable] = []
var speak: bool = true
var failed: bool = false
var made: Array[Control] = []

func entry(item_name: String, count: int = 1) -> Dictionary:
	return {"name": item_name, "count": count, "condition": null, "text": item_name}

func cell_at(role: String, index: int, tab: String = "") -> Control:
	var cell := ItemSlot.new()
	cell.role = role
	cell.tab = tab
	cell.window = inventory.window
	made.append(cell)
	var items: Array = inventory.model._list_of({"role": role, "tab": tab})
	inventory.window.put(cell, items[index], index)
	return cell

## Points at the cell: builds its card as the pointer's rest does.
func point(cell: Control) -> Control:
	return inventory.window.tooltip_for(cell)

func answer(lines: Array, status: String = "done", reason: String = "") -> void:
	var on_reply: Callable = replies.pop_front()
	on_reply.call({"id": "x", "text": asked.back(), "status": status, "reason": reason, "lines": lines,
		"paged": false, "complete": status == "done"})

func words(card: Control) -> String:
	var said: PackedStringArray = []
	for label: Node in card.find_children("*", "Label", true, false):
		said.append((label as Label).text)
	return "\n".join(said)

func upgrades_line(card: Control, which: String = "LockpickUpgrades") -> String:
	var label := card.find_child(which, true, false) as Label
	return label.text if label != null else ""

func _initialize() -> void:
	inventory = InventoryScript.new()
	inventory.examine.ask = func(text: String, on_reply: Callable) -> bool:
		asked.append(text)
		replies.append(on_reply)
		return true
	inventory.examine.may_speak = func() -> bool: return speak
	var model: Variant = inventory.model
	model.set_equipment([{"name": "a keyring", "count": 1, "slot": "wrist", "label": "worn on wrist"}])
	model.set_inventory([entry(PICKS), entry("a long sword"), entry(PICKS)])
	var word: String = inventory.classifier.keyword(PICKS)
	check(ItemExamine.wanted(inventory.classifier.classify(PICKS)), "a set of lock picks is examined on pointing")
	check(not ItemExamine.wanted(inventory.classifier.classify("a keyring with several keys and a set of lock picks")),
		"a keyring holding lock picks is not")

	# Two sets of one name: each examined by its own place, one at a time.
	var first := cell_at("inventory", 0)
	var second := cell_at("inventory", 2)
	var card := point(first)
	check(asked == ["examine inventory." + word], "pointing at the first set examines it by its place: %s" % [asked])
	check(words(card).contains("Examining…"), "its card says it is being examined")
	card.free()
	point(second).free()
	point(first).free()
	check(asked.size() == 1, "nothing else is sent while its examine is out")
	answer(UPGRADED)
	card = point(first)
	check(asked.size() == 1, "an examined set is not asked again")
	check(words(card).contains("engraved with a white hand"), "the card shows the set's own examine words")
	check(upgrades_line(card) == "Upgraded by Angdil, Saruman · pick +31%",
		"its upgrades and pick bonus are read across MUME's wrap: " + upgrades_line(card))
	card.free()
	card = point(second)
	check(asked.size() == 2 and asked[1] == "examine inventory.2." + word, "the second set is examined by its own place")
	card.free()
	answer(PLAIN)
	card = point(second)
	check(upgrades_line(card) == "No known upgrade · pick +25%", "the second set shows its own words, not the first's")
	card.free()

	# A fresh listing of the same things keeps the words; a changed one asks again.
	model.set_inventory([entry(PICKS), entry("a long sword"), entry(PICKS)])
	first = cell_at("inventory", 0)
	point(first).free()
	check(asked.size() == 2, "the same listing again keeps what was examined")
	model.set_inventory([entry("a lembas wafer"), entry(PICKS), entry("a long sword"), entry(PICKS)])
	first = cell_at("inventory", 1)
	point(first).free()
	check(asked.size() == 3 and asked[2] == "examine inventory." + word, "a changed listing examines again")

	# A refused request (busy, not idle) keeps nothing; the next pointing may ask again.
	answer([], "refused", "busy")
	point(first).free()
	check(asked.size() == 4, "a refused examine is asked again on the next pointing")
	answer(["You do not see that here."])
	card = point(first)
	check(asked.size() == 4 and words(card).contains("MUME did not find it"), "an answer of nothing found is kept, not asked again")
	card.free()

	# No read may go: observing, a password, a fight (Inventory.may_speak()); nothing is sent.
	speak = false
	var third := cell_at("inventory", 3)
	card = point(third)
	check(asked.size() == 4 and not words(card).contains("Examining"), "nothing is sent while no read may go")
	card.free()
	speak = true

	# Not a set of lock picks: no examine, the usual card.
	var sword := cell_at("inventory", 2)
	point(sword).free()
	check(asked.size() == 4, "a sword is not examined on pointing")

	# A set on a keyring cannot be examined where it lies.
	var keyring_tab: String = str(model.tabs[0].id) if not model.tabs.is_empty() else "keyring"
	model.contents[keyring_tab] = {"items": [entry(PICKS), entry("an iron key")], "closed": false, "ms": 0}
	var on_ring := cell_at("container", 0, keyring_tab)
	card = point(on_ring)
	check(asked.size() == 4 and words(card).contains("Examined only when carried or worn"),
		"a set on a keyring sends nothing and says when it can be examined")
	card.free()

	# A grouped row of two sets: each examined in turn, one per pointing.
	model.set_inventory([entry("sets of lock picks", 2)])
	var grouped := cell_at("inventory", 0)
	var group_word: String = inventory.classifier.keyword("sets of lock picks", 2)
	point(grouped).free()
	check(asked.back() == "examine inventory." + group_word, "a grouped row's first set first: " + asked.back())
	answer(PLAIN)
	card = point(grouped)
	check(asked.back() == "examine inventory.2." + group_word, "then its second: " + asked.back())
	card.free()
	answer(UPGRADED)
	card = point(grouped)
	check(upgrades_line(card, "LockpickUpgrades1") == "Set 1: No known upgrade · pick +25%"
		and upgrades_line(card, "LockpickUpgrades2") == "Set 2: Upgraded by Angdil, Saruman · pick +31%",
		"the grouped row's card shows each set: %s / %s" % [upgrades_line(card, "LockpickUpgrades1"), upgrades_line(card, "LockpickUpgrades2")])
	card.free()
	check(asked.size() == 6, "a pointing sends at most one examine")

	# The card the pointer rests on is built again in place when the words come, sending nothing.
	model.set_inventory([entry(PICKS)])
	var shown := cell_at("inventory", 0)
	card = point(shown)
	root.add_child.call_deferred(card)
	await process_frame
	answer(UPGRADED)
	check(inventory.window._own_card_refreshed == 1 and upgrades_line(card).begins_with("Upgraded by Angdil"),
		"the showing card fills in when the reply comes")
	check(asked.size() == 7, "and rebuilding it sends nothing")
	card.free()

	inventory.examine.forget()
	check(inventory.examine.rows.is_empty() and inventory.examine.out.is_empty(), "forgetting drops every set's words")
	for cell: Control in made:
		cell.free()
	if inventory.window.get_parent() == null:
		inventory.window.free()
	inventory.free()
	end_test(1 if failed else 0)
