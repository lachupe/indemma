# tier: fast
extends "res://tests/test_support.gd"

# What the player wears and carries, as MMapper publishes it in the MMapper.Char package. The
# frames are fed through a MumeLink exactly as MMapper writes them -- the equipment, inventory,
# container and item frames are the ones MMapper's TestFrontend checks byte for byte -- because
# the payload shapes are the point: slot ids beside MUME's own labels, null for no condition,
# the player's own listings kept as state and someone else's passed on as events. Also checks the
# explorer's add_feature() path -- the typed contexts given before _ready(), their link listened
# to, forget() on disconnect -- with a stand-in app, so no map is needed.
#
#   ./run.sh --headless --script tests/char_items_smoke.gd

const CharItems = preload("res://src/runtime/session/char_items.gd")

const EQUIPMENT_FRAME: String = ('MMapper.Char.Equipment {"items":['
	+ '{"condition":"flawless","count":1,"flags":["it glows blue"],'
	+ '"label":"wielded","name":"an engraved broadsword","slot":"wielded",'
	+ '"text":"<wielded> an engraved broadsword (flawless); it glows blue"},'
	+ '{"condition":null,"count":1,'
	+ '"flags":["it glows blue","it has a soft glowing aura"],'
	+ '"label":"worn around neck","name":"a red ruby","slot":"neck",'
	+ '"text":"<worn around neck> a red ruby; it glows blue; it has a soft glowing aura"},'
	+ '{"condition":null,"count":1,"flags":[],"label":"worn on belt",'
	+ '"name":"a sable pouch","slot":"belt","text":"<worn on belt> a sable pouch"}],'
	+ '"owner":"you"}')

const INVENTORY_FRAME: String = ('MMapper.Char.Inventory {"items":['
	+ '{"condition":"flawless","count":1,"flags":[],'
	+ '"name":"a sturdy chain mail hauberk",'
	+ '"text":"a sturdy chain mail hauberk (flawless)"},'
	+ '{"condition":null,"count":1,"flags":[],"name":"a lembas wafer",'
	+ '"text":"a lembas wafer"}],"owner":"you","peek":false}')

const CONTAINER_FRAME: String = ('MMapper.Char.Container {"closed":false,"items":['
	+ '{"condition":null,"count":2,"flags":[],"name":"azure scrolls",'
	+ '"text":"two azure scrolls"},'
	+ '{"condition":"satisfactory","count":1,"flags":[],'
	+ '"name":"a black pair of padded boots",'
	+ '"text":"a black pair of padded boots (satisfactory)"}],'
	+ '"keyword":"backpack","where":"used"}')

const CLOSED_FRAME: String = 'MMapper.Char.Container {"closed":true,"items":[],"keyword":"cabinet","where":null}'

const ITEM_FRAME: String = ('MMapper.Char.Item {"action":"wear","item":"a sable pouch",'
	+ '"place":"belt","slot":"belt",'
	+ '"text":"You fasten a sable pouch on your belt."}')

const REFUSED_FRAME: String = ('MMapper.Char.Item {"action":"refused","place":"legs",'
	+ '"reason":"slot-taken","slot":"legs",'
	+ '"text":"You are already wearing something on your legs."}')

## A link that never opens a socket.
## The stand-in explorer, which holds the link the contexts hand over.
class FakeApp extends Node:
	var link: MumeLink = null

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	protocol_checks()
	cut_checks()
	others_checks()
	accessor_checks()
	doubt_checks()
	eaten_checks()
	word_checks()
	asking_checks()
	marker_checks()
	await feature_checks()
	if failed:
		print("char items smoke FAILED")
		end_test(1)
		return
	print("char items smoke OK")
	end_test(0)

func protocol_checks() -> void:
	check(MumeLink.MODULES.has("MMapper.Char 1"), "the client subscribes to MMapper.Char")
	var link := detached_link()
	var items: Node = CharItems.new()
	items.listen(link)

	var worn: Array = []
	var carried: Array = []
	var listings: Array = []
	var events: Array[Dictionary] = []
	items.equipment_changed.connect(func(list: Array) -> void: worn.append(list.size()))
	items.inventory_changed.connect(func(list: Array) -> void: carried.append(list.size()))
	items.container_changed.connect(func(key: String, listing: Dictionary) -> void:
		listings.append([key, (listing["items"] as Array).size()]))
	items.item_event.connect(func(event: Dictionary) -> void: events.append(event))

	check(not items.equipment_known and not items.inventory_known, "nothing is known before a listing")

	link.receive(EQUIPMENT_FRAME)
	check(worn == [3], "the player's equipment arrives with every item")
	check(items.equipment_known, "and is known from then on")
	var sword: Dictionary = items.equipment[0]
	check(str(sword["slot"]) == "wielded" and str(sword["label"]) == "wielded", "slot id and MUME's label")
	check(str(sword["name"]) == "an engraved broadsword", "the name without condition or flags")
	check(str(sword["condition"]) == "flawless", "the condition")
	check(sword["flags"] == PackedStringArray(["it glows blue"]), "the flags in MUME's words")
	check(not bool(sword["twoHanded"]), "one hand")
	var ruby: Dictionary = items.equipment[1]
	check(ruby["condition"] == null, "no condition is null, not an empty string")
	check((ruby["flags"] as PackedStringArray).size() == 2, "two flags")
	check(str(items.equipment[2]["text"]) == "<worn on belt> a sable pouch", "the line as MUME wrote it")

	link.receive(INVENTORY_FRAME)
	check(carried == [2], "the inventory arrives with every item")
	check(not items.inventory[0].has("slot"), "carried things have no slot")
	check(str(items.inventory[1]["name"]) == "a lembas wafer", "in MUME's order")

	link.receive(CONTAINER_FRAME)
	link.receive(CLOSED_FRAME)
	check(listings == [["backpack|used", 2], ["cabinet|", 0]], "each container by keyword and place")
	var backpack: Dictionary = items.container("backpack", "used")
	check(int(backpack["items"][0]["count"]) == 2, "two azure scrolls are two")
	check(not bool(backpack["closed"]), "an open backpack")
	check(bool(items.container("cabinet")["closed"]), "a closed cabinet, place unknown")

	link.receive(ITEM_FRAME)
	link.receive(REFUSED_FRAME)
	check(events.size() == 2, "each item line is passed on")
	check(str(events[0]["action"]) == "wear" and str(events[0]["slot"]) == "belt", "a pouch onto the belt")
	check(str(events[1]["reason"]) == "slot-taken", "a refusal with its reason")
	check(items.last_event == events[1], "the last event is kept")
	check(items.equipment.size() == 3 and items.inventory.size() == 2, "a line about a thing no listing named takes nothing out of the listings")

	# Somebody else's packages, and nonsense, change nothing.
	link.receive('MMapper.Room.Container {"action":"open","result":"opened","target":"chest","text":"Ok."}')
	link.receive("MMapper.Char.Equipment")
	check(items.equipment_received == 1 and items.inventory_received == 1, "only well-formed listings are read")
	check(items.containers_received == 2 and items.events_received == 2, "and counted")
	items.free()
	link.free()

func cut_checks() -> void:
	var link := detached_link()
	var items: Node = CharItems.new()
	items.listen(link)
	var changes: Array[String] = []
	items.equipment_changed.connect(func(_list: Array) -> void: changes.append("equipment"))
	items.inventory_changed.connect(func(_list: Array) -> void: changes.append("inventory"))
	items.container_changed.connect(func(_key: String, _listing: Dictionary) -> void: changes.append("container"))
	var one: String = '"items":[{"count":1,"name":"a lembas wafer","text":"a lembas wafer"}]'
	var cut_worn: String = 'MMapper.Char.Equipment {"complete":false,"owner":"you",%s}' % one
	var cut_carried: String = 'MMapper.Char.Inventory {"complete":false,"owner":"you","peek":false,%s}' % one
	var cut_pack: String = 'MMapper.Char.Container {"complete":false,"closed":false,"keyword":"backpack","where":"used",%s}' % one
	link.receive(cut_worn)
	link.receive(cut_carried)
	check(changes.is_empty() and not items.equipment_known and not items.inventory_known,
		"a listing cut at the pager makes nothing known")
	link.receive(cut_pack)
	check(changes == ["container"] and (items.container("backpack", "used")["items"] as Array).size() == 1,
		"a cut look into a container never seen shows what came")
	link.receive(EQUIPMENT_FRAME)
	link.receive(INVENTORY_FRAME)
	link.receive(CONTAINER_FRAME)
	changes.clear()
	link.receive(cut_worn)
	link.receive(cut_carried)
	link.receive(cut_pack)
	check(changes == ["container"] and items.container("backpack", "used").get("complete") == false
		and items.equipment.size() == 3 and items.inventory.size() == 2
		and (items.container("backpack", "used")["items"] as Array).size() == 2,
		"and marks the retained contents partial")
	changes.clear()
	items.classifier = ItemClassifier.new()
	var put: String = 'MMapper.Char.Item {"action":"%s","item":"a lembas wafer","container":"%s","text":"Ok."}'
	link.receive(put % ["put", "a sable pouch"])
	link.receive(put % ["refused", "a leather backpack"])
	link.receive(cut_pack)
	check(changes.is_empty(), "nor after something went into another container or was refused")
	link.receive(put % ["put", "a leather backpack"])
	link.receive(cut_pack)
	check(changes == ["container"] and (items.container("backpack", "used")["items"] as Array).size() == 1,
		"once something went into it, a cut look tells more than the old one")
	items.free()
	link.free()

func others_checks() -> void:
	var items: Node = CharItems.new()
	var seen: Array = []
	items.others_equipment.connect(func(owner: String, list: Array) -> void: seen.append([owner, list.size()]))
	items.on_equipment({"owner": "you", "items": []})
	# A look at someone: an event, not the player's own.
	items.on_equipment({"owner": "Uldor the Damned", "items": [
		{"slot": "wielded", "label": "wielded two-handed", "twoHanded": true,
			"name": "a great warsword", "count": 1, "condition": "flawless",
			"flags": ["it glows blue"], "text": "<wielded two-handed> a great warsword (flawless); it glows blue"},
	]})
	check(seen == [["Uldor the Damned", 1]], "someone else's equipment is passed on")
	check(items.equipment.is_empty() and items.equipment_received == 1, "and leaves the player's alone")
	check(bool(items.others["Uldor the Damned"][0]["twoHanded"]), "two hands")
	# A peek is someone else's inventory.
	items.on_inventory({"owner": null, "peek": true, "items": [{"name": "a wooden pipe", "count": 1,
		"condition": null, "flags": [], "text": "a wooden pipe"}]})
	check(not items.inventory_known and items.inventory.is_empty(), "a peek is not the player's inventory")
	items.free()

func accessor_checks() -> void:
	var items: Node = CharItems.new()
	items.on_equipment({"owner": "you", "items": [
		{"slot": "finger", "label": "worn on finger", "name": "a ruby ring", "count": 1,
			"condition": null, "flags": [], "text": "<worn on finger> a ruby ring"},
		{"slot": "finger", "label": "worn on finger", "name": "a diamond ring", "count": 1,
			"condition": null, "flags": [], "text": "<worn on finger> a diamond ring"},
		{"slot": "belt", "label": "worn as belt", "name": "a gleaming belt", "count": 1,
			"condition": null, "flags": [], "text": "<worn as belt> a gleaming belt"},
		{"slot": "belt", "label": "worn on belt", "name": "a sable pouch", "count": 1,
			"condition": null, "flags": [], "text": "<worn on belt> a sable pouch"},
		{"slot": "belt", "label": "worn on belt", "name": "a water skin", "count": 1,
			"condition": null, "flags": [], "text": "<worn on belt> a water skin"},
	]})
	var fingers: Array[Dictionary] = items.worn_in("finger")
	check(fingers.size() == 2 and str(fingers[1]["name"]) == "a diamond ring", "repeated slots keep MUME's order")
	check(str(items.belt()["name"]) == "a gleaming belt", "the belt itself")
	check(items.on_belt().size() == 2, "and what is fastened to it")
	check(items.worn_in("head").is_empty(), "nothing on the head")

	# The oldest containers make way past the limit; a new listing of one moves it to the end.
	for i: int in range(CharItems.CONTAINERS_KEPT + 2):
		items.on_container({"keyword": "pouch%d" % i, "where": "carried", "closed": false, "items": []})
	check(items.containers.size() == CharItems.CONTAINERS_KEPT, "only the last few containers are kept")
	check(items.container("pouch0").is_empty() and not items.container("pouch9").is_empty(), "the oldest went first")
	items.on_container({"keyword": "pouch2", "where": "carried", "closed": false, "items": []})
	items.on_container({"keyword": "pouch10", "where": "carried", "closed": false, "items": []})
	check(not items.container("pouch2").is_empty(), "a container listed again is kept")
	check(items.container("pouch3").is_empty(), "the next oldest made way")
	items.on_container({"keyword": "backpack", "where": "carried", "closed": false, "items": []})
	items.on_container({"keyword": "backpack", "where": "used", "closed": true, "items": []})
	check(bool(items.container("backpack")["closed"]), "without a place, the latest listed")
	check(not bool(items.container("backpack", "carried")["closed"]), "a backpack worn and one carried are two")

	items.forget()
	check(items.equipment.is_empty() and items.containers.is_empty() and not items.equipment_known,
		"forget() leaves nothing behind")
	items.free()

func listed(names: Array[String]) -> Dictionary:
	return {"owner": "you", "peek": false, "items": names.map(
		func(given: String) -> Dictionary: return {"name": given, "count": 1, "condition": null, "flags": []})}

func carrying(names: Array[String]) -> CharItems:
	var items: CharItems = CharItems.new()
	items.classifier = ItemClassifier.new()
	items.on_inventory(listed(names))
	return items

func names_of(items: CharItems) -> Array[String]:
	var names: Array[String] = []
	for item: Dictionary in items.inventory:
		names.append(str(item["name"]))
	return names

func words_of(items: CharItems) -> Array[String]:
	var words: Array[String] = []
	for i: int in range(items.inventory.size()):
		words.append(items.carried_word(items.inventory, i))
	return words

func eaten_checks() -> void:
	var items: CharItems = carrying(["an onion", "a long sword", "a red onion"])
	var used: Array[String] = []
	items.item_used_up.connect(func(named: String) -> void: used.append(named))
	items.on_command({"id": "e1", "command": "eat 2.onion", "action": "eat", "status": "pending"})
	items.on_command({"id": "e1", "status": "observed"})
	check(names_of(items) == ["an onion", "a long sword"] and used == ["a red onion"] and items.carried_doubted,
		"what MUME says was eaten leaves the list at once: %s" % [names_of(items)])
	items.on_command({"id": "e2", "command": "eat onion", "action": "eat", "status": "refused"})
	items.on_command({"id": "e3", "command": "eat onion", "action": "eat", "status": "unknown"})
	check(names_of(items) == ["an onion", "a long sword"], "without MUME's line nothing leaves: %s" % [names_of(items)])
	items.on_command({"id": "e4", "command": "eat onion", "action": "eat", "status": "ambiguous", "successes": 1})
	check(names_of(items) == ["a long sword"], "the line counts though another command crossed it: %s" % [names_of(items)])
	items.free()

func doubt_checks() -> void:
	var names: Array[String] = ["a great helm", "a long sword"]
	for action: String in ["get", "remove", "receive", "wear", "wield", "hold", "put", "drop", "give", "light"]:
		var each: CharItems = carrying(names)
		each.on_item({"action": action, "item": "a great helm", "text": "Ok."})
		check(each.carried_doubted and not each.carried_unclear, "%s puts the carried list in doubt" % action)
		each.free()
	for action: String in ["refused", "examine"]:
		var each: CharItems = carrying(names)
		each.on_item({"action": action, "item": "a great helm", "text": "No."})
		check(not each.carried_doubted, "%s does not" % action)
		each.free()
	for case: Array in [["eat", "done", true, false], ["quaff", "observed", true, false], ["quaff", "refused", false, false],
			["draw", "observed", false, false], ["draw", "ambiguous", true, false], ["butcher", "done", true, true], ["scalp", "done", true, true], ["cook", "done", true, true],
			["empty", "done", true, true], ["get", "unknown", true, false], ["put", "ambiguous", true, false], ["get", "refused", false, false],
			["butcher", "refused", false, false], ["examine", "unknown", false, false], ["look", "done", false, false]]:
		var each: CharItems = carrying(names)
		each.on_command({"id": "c1", "command": "%s it" % case[0], "action": case[0], "status": "pending"})
		check(not each.carried_doubted, "%s sent changes nothing yet" % case[0])
		each.on_command({"id": "c1", "status": case[1]})
		check(each.carried_doubted == case[2] and each.carried_unclear == case[3], "%s, %s: in doubt %s, nothing sure %s" % case)
		each.free()

	var items: CharItems = carrying(names)
	items.on_item({"action": "get", "item": "a pot helm", "text": "You get a pot helm."})
	check(names_of(items) == ["a pot helm", "a great helm", "a long sword"], "a thing gained goes first, as MUME lists it: %s" % [names_of(items)])
	items.on_item({"action": "drop", "item": "A Great Helm", "text": "You drop a great helm."})
	check(names_of(items) == ["a pot helm", "a long sword"], "a thing lost goes: %s" % [names_of(items)])
	items.on_inventory(listed(names).merged({"complete": false}, true))
	check(items.carried_doubted and names_of(items).size() == 2, "a list cut at the pager settles nothing")
	items.on_inventory(listed(names).merged({"owner": "Bill", "peek": true}, true))
	check(items.carried_doubted, "nor a peek at another's")
	items.on_container({"keyword": "pack", "where": "carried", "closed": false, "items": []})
	items.on_equipment({"owner": "you", "items": []})
	check(items.carried_doubted, "nor a container's list or the worn one")
	items.on_inventory(listed(names))
	check(not items.carried_doubted and items.carried_note().is_empty() and names_of(items) == names, "the whole carried list does")
	items.carried_unknown()
	items.forget()
	check(not items.carried_doubted and not items.carried_unclear and not items.carried_wanted(), "forget() leaves no doubt behind")
	items.free()

func word_checks() -> void:
	var names: Array[String] = ["a great helm", "a long sword", "a pot helm"]
	var items: CharItems = carrying(names)
	check(words_of(items) == ["helm", "sword", "2.helm"], "right after a listing each is named by its place: %s" % [words_of(items)])
	items.on_item({"action": "get", "item": "a steel helm", "text": "You get a steel helm."})
	check(words_of(items) == ["", "", "sword", ""], "a third helm gained: no helm has a sure name, the sword does: %s" % [words_of(items)])
	items.on_item({"action": "drop", "item": "a steel helm", "text": "You drop a steel helm."})
	items.on_item({"action": "drop", "item": "a pot helm", "text": "You drop a pot helm."})
	check(words_of(items) == ["helm", "sword"], "the last helm has the word for itself: %s" % [words_of(items)])
	check(items.carried_note() == CharItems.READING, "and the list is still being read again")
	items.carried_unknown()
	check(words_of(items) == ["", ""], "where nobody knows what changed, nothing has a sure name: %s" % [words_of(items)])
	items.on_inventory(listed(names))
	check(words_of(items) == ["helm", "sword", "2.helm"], "until the listing: %s" % [words_of(items)])
	items.free()
	equal_things()
	unseen_answers()

func equal_things() -> void:
	var items: CharItems = carrying(["a red potion", "a red potion", "a long sword"])
	items.on_item({"action": "get", "item": "a pot helm", "text": "You get a pot helm."})
	check(words_of(items) == ["helm", "potion", "potion", "sword"], "of potions all alike any is the one meant: %s" % [words_of(items)])
	items.on_item({"action": "get", "item": "a blue potion", "text": "You get a blue potion."})
	check(words_of(items) == ["", "helm", "", "", "sword"], "until another kind shares the word: %s" % [words_of(items)])
	items.free()
	items = carrying(["a small metal flask", "a small metal flask", "a letter", "a letter"])
	items.on_item({"action": "get", "item": "a pot helm", "text": "You get a pot helm."})
	check(words_of(items) == ["helm", "", "", "", ""], "of two flasks one may be empty, and two letters say different things: %s" % [words_of(items)])
	items.free()
	var scrolls: Array[String] = ["a blue scroll", "a black scroll", "a purple scroll", "a long sword"]
	items = carrying(scrolls)
	check(words_of(items) == ["scroll", "2.scroll", "3.scroll", "sword"], "three scrolls are counted: %s" % [words_of(items)])
	items.on_command({"id": "r1", "command": "recite scroll", "action": "recite", "status": "pending"})
	items.on_command({"id": "r1", "status": "unknown"})
	check(words_of(items) == ["", "", "", "sword"], "one is being recited: %s" % [words_of(items)])
	items.on_inventory(listed(scrolls))
	var others: Array[Dictionary] = [{"actor": "Bill", "phase": "done", "effect": "blue scroll"},
		{"actor": "you", "phase": "started", "effect": "blue scroll"}, {"actor": "you", "phase": "done", "detail": "armour"}]
	for event: Dictionary in others:
		items.receive(Protocol.MMAPPER_COMBAT_EVENT, event.merged({"kind": "cast"}))
	check(not items.carried_doubted, "nobody else's scroll, no start and no spell of the player's own takes one")
	items.receive(Protocol.MMAPPER_COMBAT_EVENT, {"kind": "cast", "phase": "done", "actor": "you", "effect": "blue scroll",
		"text": "You recite a blue scroll which dissolves."})
	check(names_of(items) == ["a black scroll", "a purple scroll", "a long sword"] and words_of(items) == ["", "", "sword"],
		"dissolved after the list came, it is gone and the scrolls wait: %s %s" % [names_of(items), words_of(items)])
	items.free()
	items = carrying(["a flask of orkish draught", "a flask of miruvor", "a small metal flask", "a long sword"])
	items.on_command({"id": "d1", "command": "drink flask", "action": "drink", "status": "pending"})
	items.on_command({"id": "d1", "status": "unknown"})
	check(words_of(items) == ["", "", "", "sword"], "a flask drunk may be gone, so no flask is counted: %s" % [words_of(items)])
	items.free()
	items = carrying(["a red potion", "a blue potion", "a long sword"])
	items.on_command({"id": "q1", "command": "quaff potion", "action": "quaff", "status": "pending"})
	items.on_command({"id": "q1", "status": "observed"})
	check(items.carried_wanted() and words_of(items) == ["", "", "sword"], "a potion quaffed, MUME does not say which: the list is read again: %s" % [words_of(items)])
	items.on_inventory(listed(["a blue potion", "a long sword"]))
	check(names_of(items) == ["a blue potion", "a long sword"] and not items.carried_doubted, "and the potion is gone from it: %s" % [names_of(items)])
	items.free()
	items = carrying(["a great helm"])
	items.on_command({"id": "w1", "command": "draw bow", "action": "draw", "status": "pending"})
	check(words_of(items) == [""], "while a weapon is drawn the one in hand may come into the list: %s" % [words_of(items)])
	items.on_item({"action": "remove", "item": "a plain blade", "text": "You remove a plain blade."})
	items.on_command({"id": "w1", "status": "observed"})
	check(names_of(items) == ["a plain blade", "a great helm"] and items.carried_doubted, "the weapon put away is carried: %s" % [names_of(items)])
	items.free()
	items = carrying(["a sable pouch", "a sable pouch", "a great helm"])
	items.on_item({"action": "receive", "item": "a great helm", "text": "Bill gives you a great helm."})
	check(words_of(items) == ["", "", "", ""], "two pouches may hold different things, two helms be of different condition: %s" % [words_of(items)])
	items.free()
	items = carrying(["a great helm", "a great helm", "a long sword"])
	items.inventory[1]["condition"] = "worn"
	items.on_item({"action": "drop", "item": "a great helm", "text": "You drop a great helm."})
	check(words_of(items) == ["", "sword"], "one of two dropped: which one is left is not known: %s" % [words_of(items)])
	items.free()
	items = carrying(["a long sword"])
	items.on_item({"action": "remove", "item": "a dwarven shield", "text": "You remove a dwarven shield."})
	var shown: Array[Dictionary] = [{"name": "a dwarven shield", "count": 1, "condition": "flawless", "flags": []}]
	check(items.carried_word(shown, 0) == "shield", "a shield taken off has its word, whatever its condition")
	items.free()

func unseen_answers() -> void:
	var fight: Dictionary = {"id": "c1", "command": "get broad corpse", "action": "get", "status": "pending"}
	var items: CharItems = carrying(["a great helm", "a long sword"])
	items.on_command(fight)
	check(words_of(items) == ["", ""], "while a get is under way nothing has a sure name: %s" % [words_of(items)])
	items.on_command({"id": "c1", "status": "ambiguous"})
	check(words_of(items) == ["", ""], "a prompt of the fight ended it before its answer came: it may still bring a broad sword: %s" % [words_of(items)])
	items.on_item({"action": "get", "item": "a broad sword", "text": "You get a broad sword."})
	check(words_of(items) == ["", "helm", ""], "the late line settles it at once, and only the swords wait: %s" % [words_of(items)])
	items.free()
	items = carrying(["a great helm", "a long sword"])
	items.on_command(fight)
	items.on_command({"id": "c1", "status": "unknown"})
	items.process_frame_work(CharItems.ANSWER_WAIT_S - 0.5)
	check(words_of(items) == ["", ""], "no line yet: it may be on its way: %s" % [words_of(items)])
	var freed: Array[int] = [0]
	items.carried_doubt_changed.connect(func() -> void: freed[0] += 1)
	items.process_frame_work(0.5)
	check(words_of(items) == ["helm", "sword"] and freed[0] == 1 and items.carried_doubted,
		"MUME says what a get brings, so no line means nothing came: the words are back in the same fight, the list is still to be read: %s" % [words_of(items)])
	items.free()
	items = carrying(["a great helm", "a long sword"])
	items.on_command(fight)
	items.on_command({"id": "c4", "command": "get iron corpse", "action": "get", "status": "pending"})
	items.on_command({"id": "c1", "status": "ambiguous"})
	items.on_command({"id": "c4", "status": "ambiguous"})
	items.on_item({"action": "get", "item": "a broad sword", "text": "You get a broad sword."})
	check(words_of(items) == ["", "", ""], "of two late gets one is still to answer: %s" % [words_of(items)])
	items.on_item({"action": "get", "item": "an iron ring", "text": "You get an iron ring."})
	check(words_of(items) == ["ring", "", "helm", ""], "both have: %s" % [words_of(items)])
	items.on_item({"action": "remove", "item": "something", "text": "You stop using something."})
	check(words_of(items).all(func(word: String) -> bool: return word.is_empty()), "in the dark nobody knows what was taken off: %s" % [words_of(items)])
	items.process_frame_work(CharItems.ANSWER_WAIT_S)
	check(words_of(items).all(func(word: String) -> bool: return word.is_empty()), "and waiting does not tell: %s" % [words_of(items)])
	items.free()
	items = carrying(["a great helm", "a long sword"])
	items.on_command(fight)
	items.on_item({"action": "get", "item": "a broad sword", "text": "You get a broad sword."})
	items.on_command({"id": "c1", "status": "ambiguous"})
	check(words_of(items) == ["", "helm", ""], "its line seen, only the swords wait, however many commands went at once: %s" % [words_of(items)])
	items.on_command({"id": "c2", "command": "get all corpse", "action": "get", "status": "pending"})
	items.on_item({"action": "get", "item": "a loaf of bread", "text": "You get a loaf of bread."})
	items.on_command({"id": "c2", "status": "ambiguous"})
	check(words_of(items) == ["bread", "", "helm", ""], "a get all says each thing it brings: %s" % [words_of(items)])
	items.free()
	items = carrying(["a great helm", "a long sword"])
	items.on_command({"id": "a1", "command": "get all corpse", "action": "get", "status": "pending"})
	items.on_command({"id": "a2", "command": "get broad corpse", "action": "get", "status": "pending"})
	for got: String in ["a loaf of bread", "a red potion", "a torch"]:
		items.on_item({"action": "get", "item": got, "text": "You get %s." % got})
	items.on_command({"id": "a1", "status": "observed"})
	items.on_command({"id": "a2", "status": "unknown"})
	check(words_of(items).all(func(word: String) -> bool: return word.is_empty()), "the lines of a get all do not answer for the get after it: %s" % [words_of(items)])
	items.free()
	items = carrying(["a great helm", "a pot helm", "a long sword"])
	var told: Array[int] = [0]
	items.carried_doubt_changed.connect(func() -> void: told[0] += 1)
	items.on_command({"id": "c0", "command": "look", "action": "look", "status": "pending"})
	items.on_command({"id": "c0", "status": "observed"})
	check(told[0] == 0, "a look moves nothing and tells the windows nothing: %d" % told[0])
	items.on_command({"id": "c3", "command": "drop helm", "action": "drop", "status": "pending"})
	check(told[0] == 1, "the windows hear that a drop is under way: %d" % told[0])
	check(words_of(items) == ["", "", "sword"], "while a typed drop is under way no helm is counted: %s" % [words_of(items)])
	items.on_command({"id": "c3", "status": "refused"})
	check(told[0] == 2, "and that it is over: %d" % told[0])
	check(words_of(items) == ["helm", "2.helm", "sword"], "refused, they are again: %s" % [words_of(items)])
	items.free()

func asking_checks() -> void:
	var items: CharItems = CharItems.new()
	items.classifier = ItemClassifier.new()
	var reader := QuietRead.new()
	settle_reads_at_once(reader)
	reader.playing = true
	reader.quiet = 1
	var asked: Array[Dictionary] = []
	reader.send_package = func(_package: String, payload: Dictionary) -> bool:
		asked.append(payload)
		return true
	items.ask_through(reader, null)
	items.process_frame_work(60.0)
	check(asked.is_empty(), "nothing is asked while nobody wants the list")
	var names: Array[String] = ["a great helm", "a long sword"]
	items.on_inventory(listed(names))
	items.on_item({"action": "drop", "item": "a great helm", "text": "You drop a great helm."})
	items.process_frame_work(CharItems.DOUBT_WAIT_S / 2.0)
	items.on_item({"action": "get", "item": "a great helm", "text": "You get a great helm."})
	check(asked.is_empty(), "a change waits a moment for the next one")
	items.process_frame_work(CharItems.DOUBT_WAIT_S / 2.0)
	check(asked.size() == 1 and asked[0]["text"] == "inventory", "then the list is asked for, once for both: %s" % [asked])
	items.want_carried()
	items.process_frame_work(1.0)
	check(asked.size() == 1, "and not again while it is out")
	reader.receive("MMapper.Input.Reply", {"id": asked[0]["id"], "text": "inventory", "status": "refused", "reason": QuietRead.NOT_IDLE})
	items.process_frame_work(CharItems.REFUSED_WAIT_S)
	check(asked.size() == 2, "refused, it is asked for again: %d" % asked.size())
	items.on_item({"action": "get", "item": "a pot helm", "text": "You get a pot helm."})
	items.on_inventory(listed(names))
	check(items.carried_doubted and names_of(items)[0] == "a pot helm" and words_of(items).back() == "sword",
		"a list asked for before the last change may be older than it: it is passed over, and what was sure stays so: %s" % [words_of(items)])
	reader.receive("MMapper.Input.Reply", {"id": asked[1]["id"], "text": "inventory", "status": "done"})
	var choosing: Array[bool] = [true]
	items.asking_waits = func() -> bool: return choosing[0]
	items.process_frame_work(CharItems.ASK_RETRY_S)
	check(asked.size() == 2, "not while the player chooses from a menu")
	choosing[0] = false
	items.process_frame_work(CharItems.ASK_RETRY_S)
	check(asked.size() == 3, "and another is asked for: %d" % asked.size())
	for _cut: int in range(CharItems.CUTS_ALLOWED):
		items.on_inventory(listed(names).merged({"complete": false}, true))
		reader.receive("MMapper.Input.Reply", {"id": asked[-1]["id"], "text": "inventory", "status": "done"})
		items.process_frame_work(CharItems.ASK_RETRY_S)
	check(asked.size() == 4 and items.carried_note() == CharItems.PARTLY and items.carried_doubted,
		"cut twice, the asking stops, the window says so and the doubt stays: %d" % asked.size())
	items.process_frame_work(60.0)
	check(asked.size() == 4, "and stays stopped")
	items.on_item({"action": "drop", "item": "a long sword", "text": "You drop a long sword."})
	items.process_frame_work(CharItems.DOUBT_WAIT_S)
	check(asked.size() == 5, "until something changes again: %d" % asked.size())
	var clock_s: Array[float] = [float(reader.out["at"])]
	reader.clock = func() -> float: return clock_s[0]
	for attempt: int in range(3):
		clock_s[0] += QuietRead.ANSWER_SECONDS + 1.0
		reader.tick()
		items.process_frame_work(CharItems.REFUSED_WAIT_S)
		check(asked.size() == mini(6 + attempt, 7), "missing replies stop after three writes: %d" % asked.size())
	items.process_frame_work(120.0)
	check(asked.size() == 7 and items.carried_given_up() and items.carried_doubted, "lost replies leave the list in doubt without retrying forever")
	items.want_carried()
	check(asked.size() == 8 and not items.carried_given_up(), "a fresh request can try again after the missing replies")
	items.free()
	reader.free()

func feature_checks() -> void:
	var app := FakeApp.new()
	app.link = detached_link()
	app.add_child(app.link)
	root.add_child(app)
	var items: Node = CharItems.new()
	# What the composition root does: the registry's reader listens to the explorer's link.
	items.listen(app.link)
	app.add_child(items)
	await process_frame
	app.link.receive(INVENTORY_FRAME)
	check(items.inventory.size() == 2, "a feature listens to the app's link by itself")
	items.forget()
	check(items.inventory.is_empty(), "and forgets on disconnect")
	app.queue_free()
	await process_frame


func marker_checks() -> void:
	var items: CharItems = carrying(["a long sword"])
	var reader := QuietRead.new()
	var writes: Array[Dictionary] = []
	reader.quiet = 4
	reader.playing = true
	var seconds := [100.0]
	reader.clock = func() -> float: return seconds[0]
	reader.send_package = func(_package: String, payload: Dictionary) -> bool:
		writes.append(payload)
		return true
	items.ask_through(reader, null)
	check(items.ask_carried() and writes[0].get("bracket") == true, "an important inventory read requests boundaries")
	reader.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": writes[0].id, "text": "inventory", "processed": true,
		"status": "failed", "complete": false, "reason": "unrecognised listing"})
	items.process_frame_work(70.0)
	check(not items.carried_asked() and items.carried_given_up() and items.carried_unclear and names_of(items) == ["a long sword"],
		"a closed interval ends the wait, keeps the old list and leaves its selectors in doubt")
	check(writes.size() == 1 and reader.settled(), "no retry or settle delay after a verified closing marker")
	check(reader.ask("equipment", Callable(), AutoCommands.SOURCE_INVENTORY, "", false, null, Callable(), true) == QuietRead.Way.QUIET
		and not writes.back().has("bracket"), "the next listing can go at once without spending two more instant slots")
	seconds[0] += QuietRead.ANSWER_SECONDS + 1
	reader.tick()
	check(not reader.reading(), "a lost reply still expires")
	reader.ask("equipment", Callable(), AutoCommands.SOURCE_INVENTORY, "", false, null, Callable(), true)
	check(writes.back().get("bracket") == true, "marker budget recovers")
	seconds[0] += QuietRead.ANSWER_SECONDS + 1
	reader.tick()
	check(not reader.reading(), "a missing closing marker cannot hold the next read")
	items.free()
	reader.free()
