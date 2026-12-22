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
	# The listings are the truth: an event does not change them.
	check(items.equipment.size() == 3 and items.inventory.size() == 2, "events leave the listings alone")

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
	check(changes.is_empty() and items.equipment.size() == 3 and items.inventory.size() == 2
		and (items.container("backpack", "used")["items"] as Array).size() == 2,
		"and takes nothing away from a whole one")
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
