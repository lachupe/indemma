# tier: fast
extends "res://tests/test_support.gd"

# The inventory's model (src/runtime/hud/inventory_model.gd) on its own: what it keeps for given MMapper.Char listings
# (Equipment, Inventory, Container: src/runtime/session/char_items.gd has their shapes), the exact MUME command each drag
# turns into, and what one MMapper.Char.Item reply moves. Synthetic: the model is a RefCounted over the item
# classifier's table (data/items/categories.json); no window, no link, no map.
#
# tests/inventory_smoke.gd (map tier) drives the model through the window and the feature in the explorer, and
# checks thirteen drags and four replies on the way. Here every public function is called directly:
#   - the listings: copies, the known flags, the tabs (ids, keywords, places, namesakes numbered), an empty one;
#   - the paper doll's cells: worn_in(), cell_of(), the belt itself at the waist, an unknown slot;
#   - item_at() for every role, and for what is gone;
#   - wear_command() for every slot of the paper doll;
#   - command_for(): wear, wield, hold, remove, put, get and drop with MUME's ordinals for namesakes and for
#     grouped lines, into and out of worn, carried and listing-only containers, a container into a container, and
#     every drop that means nothing;
#   - container_target() and tab_for();
#   - set_container(): by MMapper's target, a snapshot nobody owns, a room's container, the older bridges' ways (the
#     one candidate, the look this window sent, in order, and one too old), a listing-only tab and its adoption;
#   - which contents a new listing keeps and which it drops;
#   - apply_event(): each action, what is marked guessed, grouped lines counting down, a refusal and an item not
#     found moving nothing, and the next listing having the last word;
#   - find_in() and forget().
# The model has no signals, no weights and no limits: the feature (inventory.gd) refreshes the window after
# apply_event() says something moved, and MUME refuses what does not fit.
#
#   ./run.sh --headless --script tests/inventory_model_smoke.gd

const Model = preload("res://src/runtime/hud/inventory_model.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")
const PLACED_ORDER: String = "res://tests/fixtures/placed_order.json"
const CARRIED_ORDER: String = "res://tests/fixtures/carried_order.json"

## azazello.txt:474-496, as MMapper's ItemLines splits it (tests/inventory_smoke.gd's): slot, label, name.
const EQUIPMENT: Array = [
	["wielded", "wielded", "an ornate, steel-shafted warhammer"],
	["shield", "worn as shield", "a defiled dwarven shield"],
	["head", "worn on head", "a white chain mail coif"],
	["body", "worn on body", "a shining breastplate"],
	["about", "worn about body", "a fine grey cloak"],
	["arms", "worn on arms", "a shining pair of vambraces"],
	["hands", "worn on hands", "a fine pair of metal gauntlets"],
	["legs", "worn on legs", "a shining pair of greaves"],
	["feet", "worn on feet", "a fine pair of metal boots"],
	["neck", "worn around neck", "an old length of iron chain"],
	["neck", "worn around neck", "a dark stone"],
	["wrist", "worn on wrist", "a keyring with several keys and a set of lock picks"],
	["wrist", "worn on wrist", "a fine silver bracelet"],
	["finger", "worn on finger", "a ruby ring"],
	["finger", "worn on finger", "a diamond ring"],
	["back", "worn on back", "a leather backpack"],
	["belt", "worn as belt", "a gleaming belt"],
	["belt", "worn on belt", "a gem-inlaid knife"],
	["belt", "worn on belt", "a fragrant-smelling bag"],
	["belt", "worn on belt", "a sable pouch"],
	["belt", "worn on belt", "a water skin"],
	["belt", "worn on belt", "a small pouch"],
]
const INVENTORY: Array = ["a sturdy pair of chain mail sleeves", "a sturdy chain mail hauberk", "a lembas wafer",
	"a sturdy pair of metal boots", "a sturdy pair of metal boots", "a copper ring", "a lantern", "a long sword",
	"a bright torch", "a large sack"]
## A backpack's listing with grouped lines: name, count.
const BACKPACK: Array = [["azure scrolls", 2], ["a black pair of padded boots", 1], ["flasks of orkish draught", 12],
	["a scroll which reads \"ysafg\"", 1]]
const BACKPACK_TAB: String = "used|backpack|1"

var failed: bool = false
var sorter := ItemClassifier.new()

func worn() -> Array:
	var items: Array = []
	for entry: Array in EQUIPMENT:
		items.append({"slot": entry[0], "label": entry[1], "name": entry[2], "count": 1, "condition": null,
			"flags": PackedStringArray(), "text": "<%s> %s" % [entry[1], entry[2]], "twoHanded": false})
	return items

func item(name: String, count: int = 1) -> Dictionary:
	return {"name": name, "count": count, "condition": null, "flags": PackedStringArray(), "text": name}

func carried(names: Array = INVENTORY) -> Array:
	var items: Array = []
	for name: Variant in names:
		items.append(item(name) if name is String else item(name[0], name[1]))
	return items

func backpack(extra: Dictionary = {}) -> Dictionary:
	var listing: Dictionary = {"keyword": "backpack", "where": "used", "closed": false, "items": carried(BACKPACK)}
	listing.merge(extra, true)
	return listing

## A model with the equipment and the inventory above, and the backpack's listing by MMapper's target.
func full() -> Model:
	var model := Model.new(sorter)
	model.set_equipment(worn())
	model.set_inventory(carried())
	model.set_container(backpack({"target": "equipment.backpack"}))
	return model

func names(items: Array) -> Array:
	return items.map(func(entry: Dictionary) -> String: return str(entry.get("name", "")))

func tab_ids(model: Model) -> Array:
	return model.tabs.map(func(tab: Dictionary) -> String: return str(tab.id))

func carried_at(index: int) -> Dictionary:
	return {"role": "inventory", "index": index}

func worn_at(index: int) -> Dictionary:
	return {"role": "equipment", "index": index}

func held_at(index: int, tab: String = BACKPACK_TAB) -> Dictionary:
	return {"role": "container", "tab": tab, "index": index}

func slot(id: String) -> Dictionary:
	return {"role": "equipment", "slot": id}

func into(tab: String) -> Dictionary:
	return {"role": "container", "tab": tab}

## Everything the model keeps, copied, to see that something left it as it was.
func snapshot(model: Model) -> Array:
	var held: Dictionary = model.contents.duplicate(true)
	for tab_id: String in held:
		var one: Dictionary = held[tab_id]
		one.erase("unplaced")
	return [model.equipment.duplicate(true), model.inventory.duplicate(true), model.tabs.duplicate(true), held]

func run() -> void:
	check_listings()
	check_cells()
	check_item_at()
	check_wear_command()
	check_commands()
	check_container_commands()
	check_set_container()
	check_kept_contents()
	check_events()
	check_event_edges()
	check_carried_order()
	check_contained_order()
	check_worn_order()
	check_unsure_places()
	check_find_and_forget()
	print("inventory_model_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "all passed"])
	end_test(1 if failed else 0)

# -- The listings ---------------------------------------------------------------------------------

func check_listings() -> void:
	var model := Model.new()
	check(model.classifier != null and model.classifier.error.is_empty(), "a model without a classifier given makes its own, from the table")
	check(not model.equipment_known and not model.inventory_known and model.equipment_ms == -1 and model.inventory_ms == -1
		and model.tabs.is_empty() and model.contents.is_empty(), "nothing is known before a listing")
	check(model.command_for(carried_at(0), slot("feet")) == "" and model.item_at(carried_at(0)).is_empty()
		and model.worn_in("head").is_empty() and model.container_target("used|backpack|1") == "", "and nothing can be asked of it")
	# An empty inventory is known, and empty.
	model.set_inventory([])
	check(model.inventory_known and model.inventory.is_empty() and model.inventory_ms >= 0 and not model.equipment_known,
		"an empty inventory is known to be empty; the equipment still is not")
	check(model.tabs.is_empty() and model.command_for(carried_at(0), {"role": "drop"}) == "", "with no tab and nothing to drop")
	# The listings are copied, deep: what the sender does with its own afterwards does not reach the model.
	var sent: Array = worn()
	model.set_equipment(sent)
	sent[0]["name"] = "changed"
	(sent[0]["flags"] as PackedStringArray).append("x")
	sent.remove_at(1)
	check(model.equipment.size() == EQUIPMENT.size() and model.equipment[0].name == "an ornate, steel-shafted warhammer"
		and model.equipment_known and model.equipment_ms >= 0, "the equipment is kept as it came, in MUME's order")
	model.set_inventory(carried())
	check(names(model.inventory) == INVENTORY, "and the inventory")
	# What is not an item is passed over; what is not a list is an empty one.
	var second := Model.new(sorter)
	second.set_inventory([item("a lembas wafer"), "junk", null, 7, item("a lantern")])
	check(names(second.inventory) == ["a lembas wafer", "a lantern"], "an entry that is no item is passed over")
	# The tabs: worn first, then carried, each numbered among its namesakes in the same place.
	check(tab_ids(model) == ["used|keyring|1", "used|backpack|1", "used|bag|1", "used|pouch|1", "used|pouch|2", "carried|sack|1"],
		"a tab per container worn, then carried: %s" % str(tab_ids(model)))
	check(model.tab_of("used|pouch|2") == {"id": "used|pouch|2", "keyword": "pouch", "where": "used", "source": "equipment", "index": 21,
		"name": "a small pouch"}, "a tab says its keyword, place, list, index and name: %s" % str(model.tab_of("used|pouch|2")))
	check(model.tab_of("carried|sack|1") == {"id": "carried|sack|1", "keyword": "sack", "where": "carried", "source": "inventory", "index": 9,
		"name": "a large sack"}, "a carried one too: %s" % str(model.tab_of("carried|sack|1")))
	check(model.tab_of("used|pouch|3").is_empty() and model.tab_of("").is_empty(), "no tab for an id not there")
	check(model.tab_for("equipment", 15) == "used|backpack|1" and model.tab_for("inventory", 9) == "carried|sack|1"
		and model.tab_for("equipment", 0) == "" and model.tab_for("inventory", 99) == "" and model.tab_for("container", 0) == "",
		"tab_for() finds the tab of the container at an index, and none for what is no container")
	# The same listing again: the same tabs, once each.
	model.set_equipment(worn())
	model.set_inventory(carried())
	check(tab_ids(model).size() == 6, "the same listings again make the same six tabs: %s" % str(tab_ids(model)))
	# A pouch worn and a pouch carried are each the first of their place.
	var two := Model.new(sorter)
	two.set_equipment([{"slot": "belt", "label": "worn on belt", "name": "a sable pouch", "count": 1}])
	two.set_inventory(carried(["a small pouch", "a lembas wafer", "a leather pouch"]))
	check(tab_ids(two) == ["used|pouch|1", "carried|pouch|1", "carried|pouch|2"], "namesakes are numbered per place: %s" % str(tab_ids(two)))
	check(two.container_target("used|pouch|1") == "equipment.pouch" and two.container_target("carried|pouch|1") == "inventory.pouch"
		and two.container_target("carried|pouch|2") == "inventory.2.pouch", "and named so in a command: %s" % two.container_target("carried|pouch|2"))

# -- The paper doll -------------------------------------------------------------------------------

func check_cells() -> void:
	var model: Model = full()
	check(model.worn_in("finger") == [13, 14] and model.worn_in("neck") == [9, 10] and model.worn_in("wrist") == [11, 12],
		"two rings, two things around the neck and two on the wrist, in MUME's order")
	check(model.worn_in("waist") == [16], "the belt itself is at the waist: %s" % str(model.worn_in("waist")))
	check(model.worn_in("belt") == [17, 18, 19, 20, 21], "and what is fastened to it on the belt: %s" % str(model.worn_in("belt")))
	check(model.worn_in("wielded") == [0] and model.worn_in("back") == [15] and model.worn_in("light").is_empty()
		and model.worn_in("held").is_empty() and model.worn_in("other").is_empty(), "one weapon, one backpack, nothing held, nothing unplaced")
	var places: int = 0
	for id: String in Model.KNOWN_SLOTS:
		places += model.worn_in(id).size()
	check(places + model.worn_in("other").size() == EQUIPMENT.size(), "every worn thing stands in exactly one cell: %d" % places)
	check(Model.cell_of({"slot": "belt", "label": "worn as belt"}) == "waist" and Model.cell_of({"slot": "belt", "label": "worn on belt"}) == "belt"
		and Model.cell_of({"slot": "belt"}) == "belt", "only MUME's own `worn as belt` is the waist")
	check(Model.cell_of({"slot": "tail"}) == "other" and Model.cell_of({"slot": ""}) == "other" and Model.cell_of({}) == "other",
		"a slot the paper doll does not have, or none, is `other`")
	model.set_equipment([{"slot": "tail", "label": "worn on tail", "name": "a ribbon", "count": 1}, {"name": "a thing without a slot", "count": 1}])
	check(model.worn_in("other") == [0, 1], "and such things are still shown: %s" % str(model.worn_in("other")))
	for id: String in Model.KNOWN_SLOTS:
		check(Model.LABELS.has(id), "MUME's label for the slot %s is known" % id)

func check_item_at() -> void:
	var model: Model = full()
	check(model.item_at(worn_at(15)).name == "a leather backpack" and model.item_at(carried_at(2)).name == "a lembas wafer"
		and model.item_at(held_at(2)).name == "flasks of orkish draught", "item_at() reads what is worn, carried and held in a container")
	check(model.item_at(carried_at(10)).is_empty() and model.item_at(carried_at(-1)).is_empty() and model.item_at({"role": "inventory"}).is_empty()
		and model.item_at(held_at(0, "used|pouch|1")).is_empty() and model.item_at(held_at(0, "no|such|1")).is_empty()
		and model.item_at({"role": "ground", "index": 0}).is_empty() and model.item_at({}).is_empty(),
		"and nothing for what is past the end, without an index, in a container not seen, or of a role it does not keep")
	check(model.contents_of(BACKPACK_TAB).items.size() == 4 and model.contents_of("used|pouch|1").is_empty(),
		"contents_of() is what a container was seen to hold, or nothing while it was not")

# -- wear_command ---------------------------------------------------------------------------------

func check_wear_command() -> void:
	var wanted: Dictionary = {
		"auto": "wear ring", "wielded": "wield ring", "held": "hold ring", "light": "hold ring",
		"head": "wear ring head", "neck": "wear ring neck", "about": "wear ring about", "body": "wear ring body",
		"arms": "wear ring arms", "hands": "wear ring hands", "wrist": "wear ring wrists", "finger": "wear ring finger",
		"waist": "wear ring asbelt", "belt": "wear ring belt", "legs": "wear ring legs", "feet": "wear ring feet",
		"shield": "wear ring shield", "back": "wear ring back", "across_back": "wear ring across",
	}
	for id: String in wanted:
		check(Model.wear_command("ring", id) == wanted[id], "onto %s: %s" % [id, Model.wear_command("ring", id)])
	for id: String in Model.KNOWN_SLOTS:
		check(wanted.has(id), "every slot of the paper doll has its command: %s" % id)
	check(Model.wear_command("ring", "other") == "" and Model.wear_command("ring", "") == "" and Model.wear_command("ring", "tail") == "",
		"a cell that is no place to wear something asks for nothing")
	check(Model.wear_command("2.ring", "finger") == "wear 2.ring finger", "the item's ordinal is kept")

# -- The commands -----------------------------------------------------------------------------------

func check_commands() -> void:
	var model: Model = full()
	var before: Array = snapshot(model)
	# Carried onto the paper doll.
	check(model.command_for(carried_at(3), slot("feet")) == "wear boots feet", "the first pair of boots: %s" % model.command_for(carried_at(3), slot("feet")))
	check(model.command_for(carried_at(4), slot("feet")) == "wear 2.boots feet", "the second pair is 2.boots: %s" % model.command_for(carried_at(4), slot("feet")))
	check(model.command_for(carried_at(4), slot("auto")) == "wear 2.boots", "left to MUME: %s" % model.command_for(carried_at(4), slot("auto")))
	check(model.command_for(carried_at(7), slot("wielded")) == "wield sword" and model.command_for(carried_at(8), slot("held")) == "hold torch"
		and model.command_for(carried_at(6), slot("light")) == "hold lantern" and model.command_for(carried_at(6), slot("belt")) == "wear lantern belt",
		"wield, hold, a light, and a lantern hung on the belt")
	check(model.command_for(carried_at(5), slot("finger")) == "wear ring finger" and model.command_for(carried_at(5), slot("neck")) == "wear ring neck",
		"a carried ring is the first carried ring, whatever is worn: %s" % model.command_for(carried_at(5), slot("finger")))
	check(model.command_for(carried_at(0), slot("arms")) == "wear sleeves arms" and model.command_for(carried_at(1), slot("body")) == "wear hauberk body",
		"a pair of sleeves is `sleeves`, a hauberk `hauberk`: %s" % model.command_for(carried_at(0), slot("arms")))
	check(model.command_for(carried_at(2), slot("other")) == "" and model.command_for(carried_at(2), {"role": "equipment"}) == "",
		"onto no place, nothing")
	# Worn, taken off: numbered among what is worn.
	check(model.command_for(worn_at(13), carried_at(0)) == "remove ring" and model.command_for(worn_at(14), carried_at(0)) == "remove 2.ring",
		"the second ring worn is 2.ring: %s" % model.command_for(worn_at(14), carried_at(0)))
	check(model.command_for(worn_at(19), {"role": "inventory", "index": -1}) == "remove pouch"
		and model.command_for(worn_at(21), {"role": "inventory", "index": -1}) == "remove 2.pouch", "and the second pouch 2.pouch")
	check(model.command_for(worn_at(0), {"role": "inventory"}) == "remove warhammer" and model.command_for(worn_at(11), {"role": "inventory"}) == "remove keyring"
		and model.command_for(worn_at(9), {"role": "inventory"}) == "remove 2.chain" and model.command_for(worn_at(5), {"role": "inventory"}) == "remove vambraces",
		"each by its head noun, the chain the second thing worn that answers to `chain` (after the chain mail coif): %s, %s" % [model.command_for(worn_at(9), {"role": "inventory"}), model.command_for(worn_at(5), {"role": "inventory"})])
	# Dropped.
	check(model.command_for(carried_at(2), {"role": "drop"}) == "drop wafer" and model.command_for(carried_at(4), {"role": "drop"}) == "drop 2.boots",
		"dropped by the same names")
	# What means nothing.
	var nothing: Array = [
		[worn_at(2), {"role": "drop"}, "worn onto Drop"],
		[worn_at(2), slot("feet"), "slot onto slot"],
		[worn_at(2), into(BACKPACK_TAB), "worn straight into a container"],
		[held_at(1), slot("feet"), "out of a container straight onto the body"],
		[held_at(1), {"role": "drop"}, "out of a container onto Drop"],
		[held_at(1), into("used|pouch|1"), "container to container"],
		[carried_at(2), carried_at(3), "carried onto something that holds nothing"],
		[carried_at(2), carried_at(2), "onto itself"],
		[carried_at(9), carried_at(9), "a sack onto itself"],
		[carried_at(2), {"role": "inventory", "index": -1}, "carried onto an empty cell of the grid"],
		[carried_at(2), carried_at(99), "carried onto a cell past the end"],
		[carried_at(2), into("no|such|1"), "into a container not there"],
		[carried_at(2), {"role": "recipient", "tab": "linn"}, "onto a person (the feature's, not the model's)"],
		[carried_at(2), {}, "onto nothing"],
		[carried_at(99), slot("feet"), "an item that is gone"],
		[{"role": "ground", "index": 0}, {"role": "inventory"}, "from the ground (the feature's)"],
		[{}, slot("feet"), "from nowhere"],
	]
	for case: Array in nothing:
		check(model.command_for(case[0], case[1]) == "", "%s asks for nothing: '%s'" % [case[2], model.command_for(case[0], case[1])])
	check(snapshot(model) == before, "asking for a command changes nothing kept")
	# Grouped lines in the inventory take as many places as they count; a grouped line is named in the singular.
	var grouped := Model.new(sorter)
	grouped.set_inventory(carried([["lembas wafers", 3], "a lembas wafer", ["copper rings", 2], "a silver ring", "a zxqv of thrumbling"]))
	check(grouped.command_for(carried_at(0), {"role": "drop"}) == "drop wafer", "a stack is named in the singular: %s" % grouped.command_for(carried_at(0), {"role": "drop"}))
	check(grouped.command_for(carried_at(1), {"role": "drop"}) == "drop 4.wafer", "one after a stack of three is the fourth: %s" % grouped.command_for(carried_at(1), {"role": "drop"}))
	check(grouped.command_for(carried_at(3), slot("finger")) == "wear 3.ring finger", "a ring after two is the third: %s" % grouped.command_for(carried_at(3), slot("finger")))
	check(grouped.command_for(carried_at(4), {"role": "drop"}) == "drop zxqv", "a thing no table knows is named by its own noun: %s" % grouped.command_for(carried_at(4), {"role": "drop"}))

func check_container_commands() -> void:
	var model: Model = full()
	# Into a container: worn ones by `equipment.`, carried ones by `inventory.`, numbered among their namesakes.
	check(model.container_target(BACKPACK_TAB) == "equipment.backpack" and model.container_target("used|pouch|1") == "equipment.pouch"
		and model.container_target("used|pouch|2") == "equipment.2.pouch" and model.container_target("used|keyring|1") == "equipment.keyring"
		and model.container_target("used|bag|1") == "equipment.bag" and model.container_target("carried|sack|1") == "inventory.sack",
		"a container is named by the list it is in and its place among its namesakes there: %s" % model.container_target("used|pouch|2"))
	check(model.container_target("no|such|1") == "" and model.container_target("") == "", "one not there has no name")
	check(model.command_for(carried_at(2), into("used|pouch|2")) == "put wafer equipment.2.pouch", "into the second pouch: %s" % model.command_for(carried_at(2), into("used|pouch|2")))
	check(model.command_for(carried_at(4), into(BACKPACK_TAB)) == "put 2.boots equipment.backpack", "the second boots into the backpack: %s" % model.command_for(carried_at(4), into(BACKPACK_TAB)))
	check(model.command_for(carried_at(2), into("carried|sack|1")) == "put wafer inventory.sack", "into the sack's tab")
	check(model.command_for(carried_at(2), carried_at(9)) == "put wafer inventory.sack", "and onto the sack in the grid: the same")
	# A container into a container: MUME decides whether it fits.
	check(model.command_for(carried_at(9), into(BACKPACK_TAB)) == "put sack equipment.backpack", "a sack into the backpack: %s" % model.command_for(carried_at(9), into(BACKPACK_TAB)))
	# Out of a container: grouped lines take their count's places.
	check(model.command_for(held_at(0), {"role": "inventory"}) == "get scroll equipment.backpack", "one of the two azure scrolls: %s" % model.command_for(held_at(0), {"role": "inventory"}))
	check(model.command_for(held_at(3), {"role": "inventory"}) == "get 3.scroll equipment.backpack", "the scroll after that pair is the third: %s" % model.command_for(held_at(3), {"role": "inventory"}))
	check(model.command_for(held_at(2), {"role": "inventory", "index": 4}) == "get flask equipment.backpack", "one of a dozen flasks, wherever in the grid it lands")
	check(model.command_for(held_at(1), {"role": "inventory"}) == "get boots equipment.backpack", "boots in the backpack are the first there, whatever is carried")
	# A grouped `look in` cannot say which of several namesakes is which; a `separate` or unknown listing can.
	model.set_container(backpack({"target": "equipment.backpack", "snapshotId": "s1", "listingMode": "grouped"}))
	check(model.contents_of(BACKPACK_TAB).listingMode == "grouped", "(the listing says it is grouped)")
	check(model.command_for(held_at(0), {"role": "inventory"}) == "" and model.command_for(held_at(3), {"role": "inventory"}) == "",
		"from a grouped listing, a scroll among other scrolls is not asked for")
	check(model.command_for(held_at(1), {"role": "inventory"}) == "get boots equipment.backpack"
		and model.command_for(held_at(2), {"role": "inventory"}) == "get flask equipment.backpack", "the only boots and the only flasks are")
	model.set_container(backpack({"target": "equipment.backpack", "snapshotId": "s2", "listingMode": "separate"}))
	check(model.command_for(held_at(3), {"role": "inventory"}) == "get 3.scroll equipment.backpack", "a separate listing gives the ordinals back")
	# Two carried sacks, and a container only a listing named.
	var sacks := Model.new(sorter)
	sacks.set_inventory(carried(["a large sack", "a lembas wafer", "a small sack"]))
	check(sacks.command_for(carried_at(1), carried_at(2)) == "put wafer inventory.2.sack" and sacks.command_for(carried_at(1), carried_at(0)) == "put wafer inventory.sack",
		"onto the second sack: %s" % sacks.command_for(carried_at(1), carried_at(2)))
	check(sacks.command_for(carried_at(0), carried_at(2)) == "put sack inventory.2.sack" and sacks.command_for(carried_at(2), carried_at(0)) == "put 2.sack inventory.sack",
		"a sack into the other sack, each by its own number: %s" % sacks.command_for(carried_at(2), carried_at(0)))
	var listed: String = sacks.set_container({"keyword": "chest", "where": "", "items": [item("a gold coin"), item("a gold coin")]})
	check(listed == "listing|chest|" and sacks.container_target(listed) == "chest", "a container only a listing named goes by MUME's keyword: %s" % listed)
	check(sacks.command_for(held_at(1, listed), {"role": "inventory"}) == "get 2.coin chest" and sacks.command_for(carried_at(1), into(listed)) == "put wafer chest",
		"out of it and into it: %s" % sacks.command_for(held_at(1, listed), {"role": "inventory"}))
	# What a container holds that itself holds things has no tab of its own.
	model.set_container({"keyword": "backpack", "where": "used", "target": "equipment.backpack", "items": [item("a small pouch"), item("a lembas wafer")]})
	check(model.tab_for("container", 0) == "" and tab_ids(model).size() == 6, "a pouch inside the backpack is an item there, not a tab")
	check(model.command_for(held_at(0), {"role": "inventory"}) == "get pouch equipment.backpack", "and is taken out like any item")

# -- Container listings -----------------------------------------------------------------------------

func check_set_container() -> void:
	var model := Model.new(sorter)
	model.set_equipment(worn())
	model.set_inventory(carried())
	check(model.set_container(backpack({"target": "equipment.2.pouch", "snapshotId": "p2", "closed": true})) == "used|pouch|2",
		"a listing goes to the container its target names, whatever its keyword says")
	var kept: Dictionary = model.contents_of("used|pouch|2")
	check(kept.items.size() == 4 and kept.closed == true and kept.target == "equipment.2.pouch" and kept.snapshotId == "p2"
		and kept.listingMode == "unknown" and int(kept.ms) >= 0, "with its items, closed, target, snapshot and mode: %s" % str(kept.keys()))
	var listing: Dictionary = backpack({"target": "inventory.sack"})
	check(model.set_container(listing) == "carried|sack|1", "a carried one by its target")
	(listing["items"] as Array)[0]["name"] = "changed"
	check(model.contents_of("carried|sack|1").items[0].name == "azure scrolls" and model.contents_of("carried|sack|1").closed == false,
		"the items are copied")
	var tabs_before: Array = tab_ids(model)
	check(model.set_container(backpack({"target": "equipment.3.pouch", "snapshotId": "x"})) == "" and model.set_container(backpack({"snapshotId": "y"})) == ""
		and tab_ids(model) == tabs_before and not model.contents.has("used|backpack|1"), "a snapshot for no container known is not kept")
	check(model.set_container({"keyword": "corpse", "where": "here", "items": [item("a gold coin")]}) == "" and tab_ids(model) == tabs_before,
		"a corpse here is not the character's")
	check(model.set_container(backpack()) == BACKPACK_TAB, "without a target, the one worn backpack answers")
	check(model.set_container({"keyword": "sack", "where": "carried", "items": []}) == "carried|sack|1" and model.contents_of("carried|sack|1").items.is_empty(),
		"and the one carried sack; an empty listing empties it")
	check(model.set_container({"keyword": "sack", "where": "", "items": [item("a wafer")]}) == "carried|sack|1", "a place not said fits any")
	check(model.set_container({"keyword": "pouch", "where": "used", "items": [item("a gold coin")]}) == ""
		and tab_ids(model) == tabs_before, "an ambiguous reply cannot create an actionable pouch")
	model.expect_look("used|pouch|2")
	model.expect_look("used|pouch|1")
	model.expect_look("no|such|1")
	check(model.pending_looks.size() == 2, "a look into a tab not there is not waited for")
	check(model.set_container({"keyword": "pouch", "where": "used", "items": [item("a ruby")]}) == "used|pouch|2"
		and model.set_container({"keyword": "pouch", "where": "used", "items": [item("a pearl")]}) == "used|pouch|1" and model.pending_looks.is_empty(),
		"listings answer the looks sent, in the order sent")
	check(model.contents_of("used|pouch|2").items[0].name == "a ruby" and model.contents_of("used|pouch|1").items[0].name == "a pearl", "each in its own pouch")
	model.expect_look("carried|sack|1")
	check(model.set_container({"keyword": "pouch", "where": "used", "items": []}) == "" and model.pending_looks.size() == 1,
		"a look into the sack is not answered by a worn pouch's listing")
	check(model.set_container({"keyword": "sack", "where": "carried", "items": []}) == "carried|sack|1" and model.pending_looks.is_empty(), "but by the sack's")
	model.expect_look("used|pouch|1")
	model.pending_looks[0]["ms"] = Time.get_ticks_msec() - Model.LOOK_WAIT_MS - 1
	check(model.set_container({"keyword": "pouch", "where": "used", "items": [item("late")]}) == "" and model.pending_looks.is_empty()
		and model.contents_of("used|pouch|1").items[0].name == "a pearl", "a listing long after the look is not taken for its answer")
	var late := Model.new(sorter)
	check(late.set_container({"keyword": "satchel", "where": "carried", "items": [item("a map")]}) == "listing|satchel|carried",
		"a satchel listed before the inventory is known gets a tab of its own")
	late.set_inventory(carried(["a lembas wafer", "a leather satchel"]))
	check(tab_ids(late) == ["carried|satchel|1"] and late.contents_of("carried|satchel|1").items[0].name == "a map"
		and not late.contents.has("listing|satchel|carried"), "the inventory's satchel takes over the tab and what it held: %s" % str(tab_ids(late)))
	late.set_container({"keyword": "chest", "where": "", "items": []})
	late.set_inventory(carried(["a lembas wafer", "a leather satchel"]))
	check(tab_ids(late) == ["carried|satchel|1", "listing|chest|"], "a listing-only tab nobody answers for stays, after the others: %s" % str(tab_ids(late)))

	var twins: Model = Model.new(sorter)
	twins.set_container({"keyword": "pouch", "where": "carried", "items": [item("a ruby")]})
	var pair: Array = carried(["a sable pouch", "a sable pouch"])
	twins.set_inventory(pair)
	check(twins.contents.is_empty() and twins.tabs.size() == 2, "an early listing cannot select the first identical pouch")
	twins.set_container({"target": "inventory.pouch", "items": [item("a ruby")]})
	twins.set_container({"target": "inventory.2.pouch", "items": [item("a pearl")]})
	twins.expect_look("carried|pouch|2")
	twins.set_inventory(pair)
	check(twins.contents.is_empty() and twins.pending_looks.is_empty(), "a fresh pair of indistinguishable pouches needs fresh looks")
	twins.set_container({"target": "inventory.2.pouch", "complete": false, "items": [item("a pearl")]})
	var pearl: Dictionary = held_at(0, "carried|pouch|2")
	check(not twins.contents_complete("carried|pouch|2") and twins.selector_of(pearl).is_empty()
		and twins.command_for(pearl, {"role": "inventory"}, "pearl").is_empty(), "a partial listing cannot select an item")
	twins.set_room_containers([{"target": "corpse", "looked": {"items": [], "complete": false}}])
	check(twins.contents_unsure("room|corpse") and not twins.contents_complete("room|corpse"), "a cut corpse listing is not empty")
	twins.set_room_containers([{"target": "corpse", "looked": {"items": []}}])
	check(twins.contents_complete("room|corpse"), "a complete empty look resolves the doubt")
	twins.set_room_containers([{"target": "corpse"}])
	check(twins.contents_of("room|corpse").is_empty(), "a reused room target does not keep a previous corpse listing")

func check_kept_contents() -> void:
	var model: Model = full()
	model.set_container({"keyword": "sack", "where": "carried", "target": "inventory.sack", "items": [item("a map")]})
	# The same containers listed again keep what they held.
	model.set_equipment(worn())
	model.set_inventory(carried())
	check(model.contents.has(BACKPACK_TAB) and model.contents.has("carried|sack|1"), "the same listings again keep what the containers held")
	# What changes among the carried things that hold nothing changes nothing either.
	model.set_inventory(carried(["a large sack", "a lantern"]))
	check(model.contents.has("carried|sack|1") and model.tab_of("carried|sack|1").index == 0, "carrying less keeps the sack's contents; its index follows")
	# Another carried container: every carried container's contents are dropped, the worn ones' kept.
	model.set_inventory(carried(["a small sack", "a large sack"]))
	check(not model.contents.has("carried|sack|1") and model.contents.has(BACKPACK_TAB),
		"a new sack before it renumbers them: the carried ones' contents are dropped, the worn ones' kept")
	# And the other way.
	model.set_container({"keyword": "sack", "where": "carried", "target": "inventory.2.sack", "items": [item("a map")]})
	var fewer: Array = worn()
	fewer.remove_at(19)
	model.set_equipment(fewer)
	check(not model.contents.has(BACKPACK_TAB) and model.contents.has("carried|sack|2") and tab_ids(model).count("used|pouch|2") == 0,
		"a pouch gone from the belt drops the worn containers' contents, not the carried ones'")

# -- MUME's replies -----------------------------------------------------------------------------------

func check_events() -> void:
	var model: Model = full()
	# remove: off the body, carried, marked as not yet listed, its slot and label gone.
	check(model.apply_event({"action": "remove", "item": "a diamond ring", "text": "You stop using a diamond ring."}), "a ring taken off moves")
	check(model.worn_in("finger") == [13] and model.equipment.size() == EQUIPMENT.size() - 1, "it leaves its finger")
	var moved: Dictionary = model.inventory.front()
	check(moved.name == "a diamond ring" and moved.guessed == true and not moved.has("slot") and not moved.has("label") and not moved.has("twoHanded"),
		"and is carried, guessed, without the slot it had: %s" % str(moved.keys()))
	check(model.inventory.size() == INVENTORY.size() + 1, "once")
	# wear with the slot MMapper read.
	check(model.apply_event({"action": "wear", "item": "a copper ring", "place": "right finger", "slot": "finger"}), "a ring put on moves")
	moved = model.equipment.back()
	check(moved.name == "a copper ring" and moved.slot == "finger" and moved.label == "worn on finger" and moved.guessed == true
		and names(model.inventory).count("a copper ring") == 0, "it is worn on a finger, guessed, and no longer carried: %s" % str(moved))
	check(model.worn_in("finger").size() == 2, "beside the ruby ring")
	# wield and hold say their own slots; a wear without a slot takes the classifier's.
	check(model.apply_event({"action": "wield", "item": "a long sword"}) and model.equipment.back().slot == "wielded" and model.equipment.back().label == "wielded",
		"a sword wielded is in the weapon hand")
	check(model.apply_event({"action": "hold", "item": "a bright torch"}) and model.equipment.back().slot == "held" and model.equipment.back().label == "held",
		"a torch held is held")
	check(model.apply_event({"action": "wear", "item": "a sturdy pair of metal boots", "slot": null}) and model.equipment.back().slot == "feet"
		and model.equipment.back().label == "worn on feet", "boots worn with no slot said go where boots go: %s" % str(model.equipment.back().get("slot")))
	check(names(model.inventory).count("a sturdy pair of metal boots") == 1, "one pair of the two is still carried")
	# A lit lantern leaves the inventory for the body (which cell `light` means without a slot is not checked: the
	# model says "held", MMapper's slot id for a light is "light").
	check(model.apply_event({"action": "light", "item": "a lantern", "slot": "light"}) and model.equipment.back().slot == "light"
		and model.equipment.back().label == "used as light" and model.find_in(model.inventory, "a lantern") < 0, "a lantern lit is the light")
	# Something worn that was never listed as carried is still shown worn.
	check(model.apply_event({"action": "wear", "item": "a silver circlet", "slot": "head"}) and model.equipment.back().name == "a silver circlet"
		and model.equipment.back().guessed == true and model.equipment.back().count == 1, "an item nobody listed is worn by its name alone")
	# get: out of a container whose contents are known, a grouped line counting down.
	check(model.apply_event({"action": "get", "item": "a flask of orkish draught", "container": "a leather backpack"}), "a flask taken out moves")
	check(model.contents_of(BACKPACK_TAB).items[2].count == 11 and model.contents_of(BACKPACK_TAB).items.size() == 4, "the backpack's dozen is eleven")
	moved = model.inventory.front()
	check(moved.name == "a flask of orkish draught" and moved.text == "a flask of orkish draught" and moved.count == 1 and moved.guessed == true,
		"and one flask is carried, called as the reply called it: %s" % str(moved))
	check(model.apply_event({"action": "get", "item": "a black pair of padded boots", "container": "a leather backpack"})
		and names(model.contents_of(BACKPACK_TAB).items) == ["azure scrolls", "flasks of orkish draught", "a scroll which reads \"ysafg\""],
		"the last of a line takes the line with it: %s" % str(names(model.contents_of(BACKPACK_TAB).items)))
	# get: from the ground, and out of a container never looked into.
	var held_before: Dictionary = model.contents.duplicate(true)
	check(model.apply_event({"action": "get", "item": "a metal helmet"}) and model.inventory.front().name == "a metal helmet"
		and model.apply_event({"action": "get", "item": "a gold coin", "container": "a sable pouch"}) and model.inventory.front().name == "a gold coin"
		and model.contents == held_before, "from the ground or from a pouch not seen into, the item is carried and no container changes")
	# put: into a container seen, where a line of the same name counts up; into one not seen, it only leaves.
	check(model.apply_event({"action": "put", "item": "a lembas wafer", "container": "a leather backpack"}) and model.find_in(model.inventory, "a lembas wafer") < 0
		and model.contents_of(BACKPACK_TAB).items.back().name == "a lembas wafer" and model.contents_of(BACKPACK_TAB).items.back().guessed == true,
		"a wafer put in the backpack is there, guessed")
	var carried_count: int = model.inventory.size()
	check(model.apply_event({"action": "put", "item": "a metal helmet", "container": "a small pouch"}) and model.inventory.size() == carried_count - 1
		and not model.contents.has("used|pouch|2"), "put into a pouch not seen into, it only leaves the inventory")
	# drop, give, receive.
	check(model.apply_event({"action": "drop", "item": "the hauberk"}) and model.find_in(model.inventory, "a sturdy chain mail hauberk") < 0,
		"`You drop the hauberk.` finds it by its noun")
	check(model.apply_event({"action": "give", "item": "a gold coin", "other": "Linn"}) and model.find_in(model.inventory, "a gold coin") < 0, "a coin given away is gone")
	check(model.apply_event({"action": "receive", "item": "a loaf of bread", "other": "Linn"}) and model.inventory.front().name == "a loaf of bread"
		and model.inventory.front().guessed == true, "a loaf received is carried, guessed")
	# The next listings have the last word: nothing guessed is left.
	model.set_equipment(worn())
	model.set_inventory(carried())
	var guessed: int = 0
	for entry: Dictionary in model.equipment + model.inventory:
		guessed += 1 if entry.has("guessed") else 0
	check(guessed == 0 and model.equipment.size() == EQUIPMENT.size() and names(model.inventory) == INVENTORY, "the next listings replace every guess")

func check_event_edges() -> void:
	var model: Model = full()
	var before: Array = snapshot(model)
	# What moves nothing.
	var still: Array = [
		{"action": "refused", "reason": "slot-taken", "slot": "legs", "text": "You are already wearing something on your legs."},
		{"action": "remove", "item": "a golden crown"},
		{"action": "put", "item": "a golden crown", "container": "a leather backpack"},
		{"action": "drop", "item": "a golden crown"},
		{"action": "give", "item": "a golden crown", "other": "Linn"},
		{"action": "wear", "item": null},
		{"action": "wear"},
		{"action": "get", "item": "", "container": "a leather backpack"},
		{"action": "receive", "item": null},
		{"action": "drop", "item": null},
		{"action": "dance", "item": "a lembas wafer"},
		{"action": "", "item": "a lembas wafer"},
		{},
	]
	for event: Dictionary in still:
		check(not model.apply_event(event), "%s moves nothing" % str(event))
	check(snapshot(model) == before, "and leaves everything as it was")
	# Removing a worn container makes it a carried one: its tab moves, and the pouches are renumbered.
	check(model.apply_event({"action": "remove", "item": "a sable pouch"}), "a pouch taken off the belt")
	check(tab_ids(model) == ["used|keyring|1", "used|backpack|1", "used|bag|1", "used|pouch|1", "carried|pouch|1", "carried|sack|1"],
		"is a carried tab, the first as the newest thing, the small pouch now the first worn: %s" % str(tab_ids(model)))
	check(model.container_target("used|pouch|1") == "equipment.pouch" and model.tab_of("used|pouch|1").name == "a small pouch"
		and model.container_target("carried|pouch|1") == "inventory.pouch", "and they are named so")
	# Grouped lines in the inventory count down one reply at a time.
	var stacks := Model.new(sorter)
	stacks.set_equipment([{"slot": "back", "label": "worn on back", "name": "a leather backpack", "count": 1}])
	stacks.set_inventory(carried([["a lembas wafer", 3], ["copper rings", 2], "a lantern"]))
	stacks.set_container({"keyword": "backpack", "where": "used", "target": "equipment.backpack", "items": [item("a lembas wafer", 2)]})
	check(stacks.apply_event({"action": "drop", "item": "a lembas wafer"}) and stacks.inventory[0].name == "a lembas wafer" and stacks.inventory[0].count == 2,
		"one wafer of three dropped leaves two: %s" % str(stacks.inventory[0]))
	check(stacks.apply_event({"action": "give", "item": "a lembas wafer", "other": "Linn"}) and stacks.inventory[0].count == 1, "one given away leaves one")
	check(stacks.apply_event({"action": "put", "item": "a lembas wafer", "container": "a leather backpack"}) and names(stacks.inventory) == ["copper rings", "a lantern"]
		and stacks.contents_of("used|backpack|1").items.size() == 1 and stacks.contents_of("used|backpack|1").items[0].count == 3,
		"the last one put in the backpack joins the wafers there: %s" % str(stacks.contents_of("used|backpack|1").items))
	check(stacks.apply_event({"action": "wear", "item": "a copper ring", "slot": "finger"}) and stacks.inventory[0].count == 1
		and stacks.equipment.back().count == 1 and stacks.equipment.back().slot == "finger", "one ring of two put on leaves one carried: %s" % str(stacks.inventory[0]))
	check(stacks.apply_event({"action": "wear", "item": "a copper ring", "slot": "finger"}) and names(stacks.inventory) == ["a lantern"]
		and stacks.worn_in("finger").size() == 2, "and the second the line itself")
	# Out of a container the model knows nothing of by that name: by its keyword.
	check(stacks.apply_event({"action": "get", "item": "a lembas wafer", "container": "the backpack"}) and stacks.contents_of("used|backpack|1").items[0].count == 2,
		"`the backpack` in a reply is the worn backpack")

func meant(listed: Array, word: String, classifier: ItemClassifier) -> int:
	var nth: int = int(word.get_slice(".", 0)) if "." in word else 1
	for i: int in range(listed.size()):
		if classifier.answers(str(listed[i]), word.get_slice(".", 1) if "." in word else word):
			nth -= 1
			if nth == 0:
				return i
	return -1

func check_carried_order() -> void:
	var recorded: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CARRIED_ORDER))
	var said: int = 0
	for one: Dictionary in recorded["cases"]:
		var items: CharItemsScript = CharItemsScript.new()
		var classifier := ItemClassifier.new()
		items.classifier = classifier
		var model := Model.new(classifier)
		model.char_items = items
		items.on_inventory({"owner": "you", "peek": false, "items": carried(one["start"])})
		model.set_inventory(items.inventory)
		var events: Array = one["events"]
		var taken_off: Array = events.filter(func(event: Dictionary) -> bool: return event["action"] == "remove")
		model.set_equipment(taken_off.map(func(event: Dictionary) -> Dictionary:
			return {"slot": "belt", "label": "worn on belt", "name": event["item"], "count": 1, "condition": null, "flags": [], "text": event["item"]}))
		var heard: bool = true
		var bought: bool = false
		for event: Dictionary in events:
			if event.get("unheard", false):
				heard = false
			elif event["action"] == "buy":
				bought = true
				items.carried_gained(str(event["item"]))
			else:
				items.on_item(event)
				model.apply_event(event)
		var listed: Array = one["listed"]
		if heard:
			check(names(items.inventory) == listed, "%s: the client's list is the one MUME gave next: %s" % [one["name"], names(items.inventory)])
			check(bought or names(model.inventory) == listed, "%s: and the window's: %s" % [one["name"], names(model.inventory)])
		check(items.carried_doubted, "%s: the list is in doubt until then" % one["name"])
		for i: int in range(model.inventory.size()):
			var word: String = model.selector_of({"role": "inventory", "index": i})
			if word.is_empty():
				continue
			said += 1
			var at: int = meant(listed, word, classifier)
			check(at < 0 or str(listed[at]) == str(model.inventory[i]["name"]),
				"%s: %s names %s and MUME takes %s" % [one["name"], word, model.inventory[i]["name"], listed[at]])
		items.on_inventory({"owner": "you", "peek": false, "items": carried(listed)})
		model.set_inventory(items.inventory)
		for i: int in range(listed.size()):
			var word: String = model.selector_of({"role": "inventory", "index": i})
			check(meant(listed, word, classifier) == i, "%s: listed, %s names row %d" % [one["name"], word, i])
		items.free()
	check(said > 10, "what has a word of its own keeps it: %d" % said)

func check_words(model: Model, role: Dictionary, shown: Array, listed: Array, title: String) -> int:
	var said: int = 0
	for i: int in range(shown.size()):
		var word: String = model.selector_of(role.merged({"index": i}))
		if word.is_empty():
			continue
		said += 1
		var at: int = meant(listed, word, sorter)
		check(at >= 0 and str(listed[at]) == str(shown[i]), "%s: %s names %s and MUME takes %s" % [title, word, shown[i], listed[at] if at >= 0 else "nothing"])
	return said

func separate(held: Array) -> Dictionary:
	return {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "listingMode": "separate",
		"items": held.map(func(name: String) -> Dictionary: return item(name))}

func packed(held: Array, inventory: Array) -> Model:
	var model := Model.new(sorter)
	model.set_equipment([{"slot": "back", "label": "worn on back", "name": "a leather backpack", "count": 1}])
	model.set_inventory(carried(inventory))
	model.set_container(separate(held))
	return model

func check_contained_order() -> void:
	var recorded: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACED_ORDER))
	var said: int = 0
	for one: Dictionary in recorded["contained"]:
		var put_in: Array = one["events"].filter(func(event: Dictionary) -> bool: return event["action"] == "put")
		var model: Model = packed(one["start"], put_in.map(func(event: Dictionary) -> String: return event["item"]))
		for event: Dictionary in one["events"]:
			check(model.apply_event(event.merged({"container": "a leather backpack"})), "%s: %s moves" % [one["name"], event])
		var listed: Array = one["listed"]
		var shown: Array = names(model.contents_of(BACKPACK_TAB).items)
		check(shown == listed, "%s: the window's list is the one MUME gave next: %s" % [one["name"], shown])
		said += check_words(model, {"role": "container", "tab": BACKPACK_TAB}, shown, listed, one["name"])
		model.set_container(separate(listed))
		for i: int in range(listed.size()):
			check(meant(listed, model.selector_of(held_at(i)), sorter) == i, "%s: looked into again, row %d has its word" % [one["name"], i])
	check(said > 10, "what no thing put in shares a word with keeps its own: %d" % said)

func check_worn_order() -> void:
	var recorded: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PLACED_ORDER))
	var said: int = 0
	for one: Dictionary in recorded["worn"]:
		var rows := func(pairs: Array) -> Array:
			return pairs.map(func(pair: Array) -> Dictionary: return {"slot": "", "label": pair[0], "name": pair[1], "count": 1})
		var model := Model.new(sorter)
		model.set_equipment(rows.call(one["start"]))
		var put_on: Array = one["events"].filter(func(event: Dictionary) -> bool: return event["action"] == "wear")
		model.set_inventory(carried(put_on.map(func(event: Dictionary) -> String: return event["item"])))
		for event: Dictionary in one["events"]:
			check(model.apply_event(event), "%s: %s moves" % [one["name"], event])
		var listed: Array = one["listed"].map(func(pair: Array) -> String: return pair[1])
		said += check_words(model, {"role": "equipment"}, names(model.equipment), listed, one["name"])
		model.set_equipment(rows.call(one["listed"]))
		check(not model.worn_unsure(), "%s: the next list leaves nothing unsure" % one["name"])
		for i: int in range(listed.size()):
			check(meant(listed, model.selector_of(worn_at(i)), sorter) == i, "%s: listed, row %d has its word" % [one["name"], i])
	check(said > 30, "what no thing put on shares a word with keeps its own: %d" % said)

func contained_words(model: Model, tab: String = BACKPACK_TAB) -> Array:
	return range(model.contents_of(tab).items.size()).map(func(i: int) -> String: return model.selector_of(held_at(i, tab)))

func worn_words(model: Model) -> Array:
	return range(model.equipment.size()).map(func(i: int) -> String: return model.selector_of(worn_at(i)))

func check_unsure_places() -> void:
	var into_pack: Dictionary = {"container": "a leather backpack"}
	var model: Model = packed(["a great helm", "a pot helm", "a lantern", "a rope"], ["an iron helm"])
	check(contained_words(model) == ["helm", "2.helm", "lantern", "rope"], "listed, two helms are numbered: %s" % [contained_words(model)])
	model.apply_event({"action": "put", "item": "an iron helm"}.merged(into_pack))
	check(names(model.contents_of(BACKPACK_TAB).items)[0] == "an iron helm" and contained_words(model) == ["", "", "", "lantern", "rope"],
		"a third put in leaves no helm a word, all else keeps its own: %s" % [contained_words(model)])
	check(model.command_for(held_at(1), {"role": "inventory", "index": -1}).is_empty() and model.contents_unsure(BACKPACK_TAB)
		and model.held_note(held_at(1)) == Model.LOOK_AGAIN and model.held_note(held_at(3)).is_empty(), "no get is sent for one, and the window can say why")
	model.apply_event({"action": "get", "item": "an iron helm"}.merged(into_pack))
	check(contained_words(model) == ["helm", "2.helm", "lantern", "rope"], "taken out again, the two are as they were: %s" % [contained_words(model)])
	model = packed(["a pot helm", "a great helm", "a pot helm", "a rope"], [])
	model.apply_event({"action": "get", "item": "a pot helm"}.merged(into_pack))
	check(contained_words(model) == ["", "", "rope"], "one of two pot helms taken, nobody knows which is left where: %s" % [contained_words(model)])
	model = packed(["a pot helm", "a rope"], ["a lantern"])
	model.apply_event({"action": "put", "item": "something"}.merged(into_pack))
	check(contained_words(model) == ["", ""], "something put in unseen may answer to any word")
	model = packed(["a pot helm", "a rope"], ["a lantern"])
	model.apply_event({"action": "put", "item": "a great helm"}.merged(into_pack))
	check(contained_words(model) == ["", "rope"], "a helm put in that the inventory did not know of counts too")

	model = packed(["a red potion", "a red potion", "a red potion", "a blue potion"], [])
	model.apply_event({"action": "get", "item": "a red potion"}.merged(into_pack))
	check(contained_words(model) == ["potion", "2.potion", "3.potion"], "one of three alike side by side: the order is known: %s" % [contained_words(model)])

	var bags := Model.new(sorter)
	bags.set_equipment([{"slot": "belt", "label": "worn on belt", "name": "a sable pouch", "count": 1},
		{"slot": "belt", "label": "worn on belt", "name": "a small pouch", "count": 1}])
	bags.set_inventory([])
	bags.set_container({"keyword": "pouch", "where": "used", "target": "equipment.pouch", "listingMode": "separate", "items": [item("a ruby ring")]})
	bags.set_container({"keyword": "pouch", "where": "used", "target": "equipment.2.pouch", "listingMode": "separate", "items": [item("an iron ring")]})
	bags.apply_event({"action": "remove", "item": "a sable pouch"})
	check(bags.contents_of("used|pouch|1").is_empty() and bags.contents_of("carried|pouch|1").is_empty(),
		"a pouch taken off: the other, now the first, does not take over what it held")

	var pouches := Model.new(sorter)
	pouches.set_equipment([{"slot": "belt", "label": "worn on belt", "name": "a sable pouch", "count": 1},
		{"slot": "belt", "label": "worn on belt", "name": "a sable pouch", "count": 1}])
	pouches.set_inventory(carried(["a ruby ring"]))
	for target: String in ["equipment.pouch", "equipment.2.pouch"]:
		pouches.set_container({"keyword": "pouch", "where": "used", "target": target, "listingMode": "separate", "items": [item("an iron ring")]})
	pouches.apply_event({"action": "put", "item": "a ruby ring", "container": "a sable pouch"})
	check(pouches.contents.is_empty(), "a put into one of two identical pouches invalidates both counts")

	var body := Model.new(sorter)
	var fingers: Array = [{"slot": "finger", "label": "worn on finger", "name": "a ruby ring", "count": 1},
		{"slot": "finger", "label": "worn on finger", "name": "an iron ring", "count": 1},
		{"slot": "belt", "label": "worn on belt", "name": "a sable pouch", "count": 1}]
	body.set_equipment(fingers)
	body.set_inventory(carried(["a jade ring", "a small pouch"]))
	body.apply_event({"action": "remove", "item": "a ruby ring"})
	check(worn_words(body) == ["ring", "pouch"], "a ring taken off leaves the other its word: %s" % [worn_words(body)])
	body.apply_event({"action": "wear", "item": "a jade ring", "slot": "finger"})
	check(worn_words(body) == ["", "pouch", ""] and body.command_for(worn_at(0), {"role": "inventory", "index": -1}).is_empty()
		and body.held_note(worn_at(0)) == Model.READING_WORN and body.container_target("used|pouch|1") == "equipment.pouch",
		"another put on, neither is taken off until the next list, and the pouch still opens: %s" % [worn_words(body)])
	body.apply_event({"action": "wear", "item": "a small pouch", "slot": "belt"})
	check(body.container_target("used|pouch|1").is_empty() and body.worn_then_carried("equipment", 1).is_empty(), "nor is either pouch named after a second is worn")
	body.set_equipment(fingers)
	check(worn_words(body) == ["ring", "2.ring", "pouch"] and not body.worn_unsure(), "the next list gives the numbers back")
	body.predict(worn_at(0), {"role": "inventory", "index": -1}, 1)
	body.predict(carried_at(0), slot("finger"), 1)
	body.revert()
	check(worn_words(body) == ["ring", "2.ring", "pouch"], "and so does a move taken back: %s" % [worn_words(body)])

func check_find_and_forget() -> void:
	var model: Model = full()
	check(model.find_in(model.inventory, "a lembas wafer") == 2 and model.find_in(model.inventory, "  A Lembas Wafer ") == 2,
		"find_in() by the name, whatever the case and the blanks around it")
	check(model.find_in(model.inventory, "the boots") == 3 and model.find_in(model.inventory, "the wafer") == 2, "else the first that answers to its noun")
	check(model.find_in(model.equipment, "a diamond ring") == 14 and model.find_in(model.equipment, "the ring") == 13,
		"the name itself wins over an earlier item of the same noun")
	check(model.find_in(model.inventory, "") == -1 and model.find_in(model.inventory, "a golden crown") == -1 and model.find_in([], "a lembas wafer") == -1,
		"and -1 for no name, no such item, or an empty list")
	model.expect_look(BACKPACK_TAB)
	model.forget()
	check(model.equipment.is_empty() and model.inventory.is_empty() and not model.equipment_known and not model.inventory_known
		and model.equipment_ms == -1 and model.inventory_ms == -1 and model.tabs.is_empty() and model.contents.is_empty()
		and model.pending_looks.is_empty(), "forget() leaves nothing observed behind")
	check(model.command_for(carried_at(2), {"role": "drop"}) == "" and not model.apply_event({"action": "drop", "item": "a lembas wafer"}),
		"and nothing to ask for or move")
	model.set_inventory(carried())
	check(model.inventory_known and tab_ids(model) == ["carried|sack|1"], "until the next listing")
