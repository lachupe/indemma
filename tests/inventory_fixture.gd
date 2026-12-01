extends RefCounted

## Local fixture controller. Deliberately has no MumeLink or command dispatch.
const InventoryView = preload("res://src/runtime/hud/inventory_window.gd")
var window: InventoryView
var received: Dictionary = {}
var container_cache: Dictionary = {}

func _init(view: InventoryView) -> void:
	window = view
	window.controller = self
	window.title.text = "Equipment & inventory  /  Preview"
	window.look_button.text = "Inspect"
	reset()

func entry(label: String, slot: String = "") -> Dictionary:
	var result := {"name": label, "count": 1, "condition": "well-maintained", "text": label}
	if not slot.is_empty():
		result["slot"] = slot
		result["label"] = "worn as belt" if slot == "waist" else "worn on " + slot
	return result

func reset() -> void:
	received.clear()
	container_cache.clear()
	window.model.forget()
	window.model.set_equipment([
		entry("a fine chain mail hauberk", "body"), entry("a forest green cloak", "about"),
		entry("a pair of leather boots", "feet"), entry("a leather backpack", "back"),
		entry("a longbow", "across_back"), entry("a plain leather belt", "waist"),
		entry("a sable pouch", "belt"), entry("a small pouch", "belt"),
		entry("a water skin", "belt"), entry("a ruby ring", "finger"),
		entry("a long sword", "wielded")])
	window.model.set_inventory([entry("a pair of metal gauntlets"), entry("a silver ring"),
		entry("a lantern"), entry("a pair of chain mail sleeves"), entry("a round shield"),
		entry("a leather satchel")])
	for tab: Dictionary in window.model.tabs:
		var items: Array = [entry("a lembas wafer"), entry("a flask of oil")]
		if tab.keyword == "backpack":
			items = [entry("a pair of shining greaves"), entry("a wool blanket"), entry("a hunting knife")]
		elif tab.keyword == "satchel":
			items = [entry("a map"), entry("a black scroll")]
		if tab.keyword == "backpack":
			for i: int in range(320):
				var names: Array[String] = ["a fine steel dagger", "a black scroll", "a copper ring", "a lembas wafer", "a flask of oil", "a sturdy pair of metal boots"]
				var sample: Dictionary = entry(names[i % names.size()])
				sample["name"] += " · sample %03d" % (i + 1)
				sample["count"] = 1 + (i % 4)
				items.append(sample)
		window.model.contents[tab.id] = {"items": items, "closed": false, "ms": 0}
	window.ground_items.assign([entry("a metal helmet"), entry("a quiver"), entry("a copper ring"), entry("a torch")])
	window.ground_note.text = "The Prancing Pony · sample room"
	window.people.assign([
		{"id": "linn", "name": "Linn", "group": true, "present": true, "kind": "player"},
		{"id": "borin", "name": "Borin", "group": true, "present": true, "kind": "player"},
		{"id": "mira", "name": "Mira", "group": true, "present": false, "kind": "player"},
		{"id": "traveller", "name": "Traveller", "group": false, "present": true, "kind": "player"}])
	for i: int in range(80):
		window.people.append({"id": "guard_%d" % i, "name": "Town guard %02d" % (i + 1), "group": false, "present": true, "kind": "mob"})
	window.shown_tab = "used|backpack|1"
	window.refresh()
	window.say("PREVIEW · Drag the helmet from Ground to Inventory, then onto Head. All moves use dummy items.")

func look_in(_tab: String, _source: String = "") -> bool:
	window.say("PREVIEW · These container contents are already visible.")
	return true

func items_at(location: Dictionary) -> Array:
	match str(location.get("role", "")):
		"equipment": return window.model.equipment
		"inventory": return window.model.inventory
		"ground": return window.ground_items
		"container": return window.model.contents_of(str(location.get("tab", ""))).get("items", [])
	return []

func demo_can_drop(source: Dictionary, target: Dictionary) -> bool:
	if source.get("kind") != "mume_item":
		return false
	var items := items_at(source)
	var index: int = int(source.get("index", -1))
	if index < 0 or index >= items.size() or items[index].name != source.get("name"):
		return false
	var role: String = str(target.get("role", ""))
	if source.role == "ground" and role != "inventory":
		return false
	if role in ["ground", "drop"] and source.role != "inventory":
		return false
	if source.role == role and source.get("tab", "") == target.get("tab", ""):
		if role != "equipment" or int(target.get("index", -1)) == index:
			return false
	# Nested container browsing belongs to the later state work.
	if window.classifier.classify(str(items[index].name)).container and role == "container":
		return false
	if role == "recipient":
		for person: Dictionary in window.people:
			if person.id == target.tab:
				return bool(person.present)
		return false
	if role == "equipment":
		var slot: String = str(target.get("slot", ""))
		var intended: String = str(window.classifier.classify(str(items[index].name)).slot)
		if slot in ["hand", "two_handed"]:
			return intended in ["wielded", "shield", "held", "light"] if slot == "hand" else intended == "wielded"
		if slot == "buckler":
			return intended == "shield"
		if slot == "across_back":
			return "bow" in str(items[index].name) or "quiver" in str(items[index].name)
		if slot == "belt":
			return intended in ["belt", "held", "light", "wielded"]
		if slot in ["held", "light"]:
			return intended in ["held", "light"]
		return slot == intended
	return role in ["inventory", "container", "ground", "drop"]

func demo_drop(source: Dictionary, target: Dictionary) -> void:
	if not demo_can_drop(source, target):
		return
	for tab: Dictionary in window.model.tabs:
		container_cache[str(tab.name)] = window.model.contents_of(str(tab.id))
	var items := items_at(source)
	var item: Dictionary = items[int(source.index)].duplicate(true)
	if int(item.get("count", 1)) > 1:
		items[int(source.index)]["count"] = int(item.count) - 1
		item["count"] = 1
	else:
		items.remove_at(int(source.index))
	item.erase("slot")
	item.erase("label")
	var destination: String = str(target.role)
	if destination == "equipment":
		# The doll's Hands and buckler stand for MUME's slots.
		target = target.duplicate()
		match str(target.slot):
			"hand":
				target["slot"] = window.model.hand_slot(str(item.name))
			"buckler":
				target["slot"] = "shield"
			"two_handed":
				target["slot"] = "wielded"
		var worn: Array[int] = window.model.worn_in(str(target.slot))
		if int(target.place) < worn.size():
			var old: Dictionary = window.model.equipment[worn[int(target.place)]]
			window.model.equipment.remove_at(worn[int(target.place)])
			old.erase("slot")
			old.erase("label")
			window.model.inventory.append(old)
		item["slot"] = target.slot
		item["label"] = "worn on " + str(target.slot)
		window.model.equipment.append(item)
		destination = str(InventoryView.CAPTIONS.get(target.slot, str(target.slot).capitalize()))
	elif destination == "recipient":
		if not received.has(target.tab):
			received[target.tab] = []
		received[target.tab].append(item)
		destination = str(target.tab).capitalize()
	elif destination == "drop":
		window.ground_items.append(item)
		destination = "ground"
	else:
		items_at(target).append(item)
	window.model.rebuild_tabs()
	for tab: Dictionary in window.model.tabs:
		window.model.contents[tab.id] = container_cache.get(str(tab.name), {"items": [], "closed": false, "ms": 0})
	window.refresh()
	window.say("PREVIEW · %s → %s. No game command sent." % [str(item.name).capitalize(), destination])
