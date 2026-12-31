# tier: fast
extends "res://tests/test_support.gd"

# The inventory window, headless, in the explorer. MMapper.Char frames are fed through a fake
# link as MMapper writes them -- a full set of equipment from the logs (azazello.txt), an
# inventory, a backpack's listing -- and the window must put each worn thing in its slot by slot
# id, the carried things in the grid in MUME's order, and a container's contents under its tab;
# draw each with the icon or glyph its name calls for; and turn drags into exactly the commands
# MUME understands, items numbered as MUME counts them ("wear 2.boots feet", "remove 2.ring",
# "put wafer equipment.2.pouch", "get flask equipment.backpack"). Nothing is sent while this client only observes.
# MUME's one-line replies move items at once, and the next listing has the last word. F5 and
# Game > Inventory open it, Escape closes it, and while it is open letters do not walk.
#
# The doll's figure is the player's own body on a stage of its own (FEAT.25); its look is checked on the screen.
# The doll's own rules (the Hands, the slots, the sheet) are tests/equipment_doll_smoke.gd's.
#
#   ./run.sh --headless --script tests/inventory_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")
const InventoryScript = preload("res://src/runtime/hud/inventory.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

## A link that says it is attached, drives or observes as told, and records what would be sent.
## azazello.txt:474-496, as MMapper's ItemLines splits it.
const EQUIPMENT: Array = [
	["wielded", "wielded", "an ornate, steel-shafted warhammer", null, []],
	["shield", "worn as shield", "a defiled dwarven shield", "flawless", []],
	["head", "worn on head", "a white chain mail coif", "flawless", []],
	["body", "worn on body", "a shining breastplate", "flawless", []],
	["about", "worn about body", "a fine grey cloak", "flawless", []],
	["arms", "worn on arms", "a shining pair of vambraces", "flawless", []],
	["hands", "worn on hands", "a fine pair of metal gauntlets", "flawless", []],
	["legs", "worn on legs", "a shining pair of greaves", "flawless", []],
	["feet", "worn on feet", "a fine pair of metal boots", "flawless", []],
	["neck", "worn around neck", "an old length of iron chain", null, []],
	["neck", "worn around neck", "a dark stone", null, ["it glows blue"]],
	["wrist", "worn on wrist", "a keyring with several keys and a set of lock picks", null, []],
	["wrist", "worn on wrist", "a fine silver bracelet", null, []],
	["finger", "worn on finger", "a ruby ring", null, []],
	["finger", "worn on finger", "a diamond ring", null, ["it emits a faint humming sound"]],
	["back", "worn on back", "a leather backpack", null, []],
	["belt", "worn as belt", "a gleaming belt", null, []],
	["belt", "worn on belt", "a gem-inlaid knife", "flawless", []],
	["belt", "worn on belt", "a fragrant-smelling bag", null, []],
	["belt", "worn on belt", "a sable pouch", null, []],
	["belt", "worn on belt", "a water skin", null, []],
	["belt", "worn on belt", "a small pouch", null, []],
]

const INVENTORY: Array = [
	["a sturdy pair of chain mail sleeves", "used"],
	["a sturdy chain mail hauberk", "flawless"],
	["a lembas wafer", null],
	["a sturdy pair of metal boots", "flawless"],
	["a sturdy pair of metal boots", "worn"],
	["a copper ring", null],
	["a lantern", null],
	["a long sword", null],
	["a bright torch", null],
	["a large sack", null],
]

const BACKPACK: Array = [
	["azure scrolls", 2, "two azure scrolls"],
	["a black pair of padded boots", 1, "a black pair of padded boots (satisfactory)"],
	["flasks of orkish draught", 12, "a dozen flasks of orkish draught"],
	["a scroll which reads \"ysafg\"", 1, "a scroll which reads \"ysafg\""],
]

var app: Node3D
var link: OfflineLink
var inventory: InventoryScript
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func key(code: Key, unicode: int = 0, shift: bool = false) -> void:
	var down := InputEventKey.new()
	down.keycode = code
	down.physical_keycode = code
	down.unicode = unicode
	down.shift_pressed = shift
	down.pressed = true
	Input.parse_input_event(down)
	await settle(2)
	var up: InputEventKey = down.duplicate()
	up.pressed = false
	Input.parse_input_event(up)
	await settle(1)

func frame(package: String, payload: Dictionary) -> void:
	link.receive(package + " " + JSON.stringify(payload))

func equipment_payload() -> Dictionary:
	var items: Array = []
	for entry: Array in EQUIPMENT:
		items.append({"slot": entry[0], "label": entry[1], "name": entry[2], "count": 1, "condition": entry[3],
			"flags": entry[4], "text": "<%s> %s" % [entry[1], entry[2]]})
	return {"owner": "you", "items": items}

func inventory_payload(entries: Array) -> Dictionary:
	var items: Array = []
	for entry: Array in entries:
		items.append({"name": entry[0], "count": 1, "condition": entry[1], "flags": [], "text": entry[0]})
	return {"owner": "you", "peek": false, "items": items}

func backpack_payload() -> Dictionary:
	var items: Array = []
	for entry: Array in BACKPACK:
		items.append({"name": entry[0], "count": entry[1], "condition": null, "flags": [], "text": entry[2]})
	return {"keyword": "backpack", "where": "used", "closed": false, "items": items}

## Drags the item in `from` onto `onto` as Godot would: asks the target, then drops. Returns what
## was sent, or "" when nothing was.
func drag(from: Variant, onto: Control) -> String:
	var data: Dictionary = from.source() if from is Control else from.duplicate(true)
	data["kind"] = "mume_item"
	var before: int = link.sent.size()
	if not onto._can_drop_data(Vector2.ZERO, data):
		return ""
	onto._drop_data(Vector2.ZERO, data)
	if link.sent.size() != before + 1:
		return "(%d commands)" % (link.sent.size() - before)
	return link.sent.back()

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	app.navigator.confirm_room("1", true)
	await settle()

	# -- The feature and its window --
	for feature: Node in app.features:
		if feature is InventoryScript:
			inventory = feature
	check(inventory != null and inventory.ctx == app.contexts and inventory.ctx.session.link == app.link,
		"the inventory joins the explorer as a feature, given its contexts")
	if inventory == null:
		end_test(1)
		return
	# The actual game window, not only the demo, receives room observations.
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": [
		{"index": 0, "name": "a metal helmet", "line": "A metal helmet lies here.", "count": 1}]})
	check(inventory.window.ground_items.size() == 1 and inventory.window.ground_items[0].name == "a metal helmet", "normal inventory shows observed Ground")
	app.group.apply_set([{"id": 7, "name": "Linn"}, {"id": 8, "name": "Away"}])
	app.room_chars.apply_set([{"id": 10, "name": "a guard", "type": "npc"}, {"id": 11, "name": "Linn", "type": "ally"}])
	check(inventory.window.present_people().size() == 2, "room excludes absent group member")
	check(inventory.window.present_people()[0].name == "Linn" and inventory.window.present_people()[0].group, "present group is first")
	# A person's row has the person's card, beside the row, not an item card (FIX.222: a steward was shown
	# as a bundle, "Miscellany", and the card covered the row's Mob badge).
	var rows: Variant = inventory.window.room_browser
	var drawn: int = rows.revision
	app.group.apply_update({"id": 7, "hp": 40})
	app.room_chars.apply_set([{"id": 10, "name": "a guard", "type": "npc"}, {"id": 11, "name": "Linn", "type": "ally"},
		{"id": 12, "name": "a Dwarven steward", "type": "npc"}])
	await settle()
	check(not inventory.window.visible and rows.revision == drawn, "a closed inventory draws no rows for the room's people")
	inventory.window.refresh_people()
	inventory.window.room_button.button_pressed = true
	await settle()
	var steward_row: Control = null
	for cell: Control in inventory.window.room_browser.pool:
		if cell.visible and str(cell.item.get("name", "")) == "a Dwarven steward":
			steward_row = cell
	check(steward_row != null and steward_row.role == "recipient" and steward_row.row_detail.text == "Mob", "the steward has a Mob row")
	if steward_row != null:
		check(inventory.window.tooltip_for(steward_row) == null and steward_row.tooltip_text.is_empty(), "a person's row has no item card")
		steward_row.mouse_entered.emit()
		var card: PanelContainer = inventory.window.person_card
		var said: PackedStringArray = []
		for label: Node in card.get_child(0).get_children():
			if label is Label and not label.is_queued_for_deletion():
				said.append((label as Label).text)
		check(card.visible and not said.is_empty() and said[0] == "A Dwarven steward", "the steward's card names him: %s" % str(said))
		check(said.has("Alignment: Believer"), "and says what mobs.json knows: %s" % str(said))
		check(not "Miscellany" in "\n".join(said), "and is no item card")
		check(not card.get_global_rect().intersects(steward_row.get_global_rect()), "the card stands beside the row, its badge in view")
		steward_row.mouse_exited.emit()
		check(not card.visible, "the card goes when the pointer leaves the row")
		app.mob_panel.discovery_mode = true
		check(not inventory.person_lines("12").has({"text": "Alignment: Believer", "size": HudStyle.SMALL_SIZE, "colour": HudStyle.ink(null, &"text")}),
			"in Discovery mode what players wrote is left out")
		app.mob_panel.discovery_mode = false
		var linn_lines: Array[Dictionary] = inventory.person_lines("11")
		check(not linn_lines.is_empty() and linn_lines[0].text == "Linn" and linn_lines.size() >= 2, "a group member gets a figure card too")
	inventory.window.room_button.button_pressed = false
	app.room_chars.apply_set([{"id": 10, "name": "a guard", "type": "npc"}, {"id": 11, "name": "Linn", "type": "ally"}])
	app.room_chars.apply_remove(11)
	check(inventory.window.present_people().size() == 1, "room departure updates inventory drawer")
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": false, "objects": []})
	check(inventory.window.ground_items.is_empty() and inventory.window.ground_note.text == "Ground is not visible", "dark ground is unknown")
	app.room_chars.apply_set([])
	app.group.apply_set([])
	var items: CharItemsScript = inventory.char_items
	check(items != null and items in app.features and items == app.readers.char_items, "it registers the registry's char_items.gd as a feature too")
	var char_items_count: int = 0
	for feature: Node in app.features:
		if feature is CharItemsScript:
			char_items_count += 1
	check(char_items_count == 1, "and only once: %d" % char_items_count)
	items.set_process(false)
	var window: Control = inventory.window
	check(app.hud.popup_layer.is_ancestor_of(window) and app.hud.windows.taken.has(window),
		"the window stands standalone in the HUD's popup layer")
	check(window.is_in_group(HudStyle.WINDOW_GROUP) and window.head.is_ancestor_of(window.room_button),
		"standalone framed window: its ground and the Room toggle in its head")
	var doll: EquipmentDoll = window.doll
	check(doll.figure_stage.own_world_3d, "the doll's figure stands on a stage of its own")
	check(not app.hud.skills.visible and not inventory.bag.visible and not app.hud.skills.is_ancestor_of(inventory.bag), "no bag beside the log (round 4)")

	# -- I opens it, and it asks for what is stale --
	var sent_before: int = link.sent.size()
	app.console.auto_filter.set_transcript_shown(true)
	var lines_before: int = app.console.all_lines().size()
	await key(KEY_I, "i".unicode_at(0))
	check(window.visible, "I opens the window")
	check(link.sent.slice(sent_before) == ["equipment", "inventory"],
		"opening asks for the equipment and the inventory: %s" % str(link.sent.slice(sent_before)))
	var noted: PackedStringArray = app.console.all_lines().slice(lines_before)
	check(noted.size() == 2 and "· equipment (auto: inventory window)" in noted[0] and "· inventory (auto: inventory window)" in noted[1] and not "> " in "".join(noted),
		"the transcript notes each request once as automatic and echoes none as typed: %s" % [noted])
	lines_before = app.console.all_lines().size()
	check(doll.figure_model == inventory.body_model(inventory.ctx.session.profile()), "the doll's figure is the player's own body")
	check(window.carried_note.text == "Not known yet" and window.equipment_note.text == "Equipment not known yet",
		"before any listing, the window says it does not know yet")
	check(window.cell_for("inventory", 0) == null, "and the grid is empty")
	drawn = rows.revision
	app.room_chars.apply_add({"id": 10, "name": "a guard", "type": "npc"})
	app.room_chars.apply_add({"id": 13, "name": "a thief", "type": "npc"})
	await process_frame
	check(rows.revision == drawn + 1 and rows.entries.size() == 2, "an open one draws them once for a frame's changes: %d times, %d rows"
		% [rows.revision - drawn, rows.entries.size()])
	app.room_chars.apply_set([])
	await process_frame
	check(rows.entries.is_empty(), "and none once they have gone")

	# -- Listings fill it --
	frame("MMapper.Char.Equipment", equipment_payload())
	frame("MMapper.Char.Inventory", inventory_payload(INVENTORY))
	frame("MMapper.Char.Container", backpack_payload())
	await settle()
	check(window.slot_cell("wielded").item.get("name") == "an ornate, steel-shafted warhammer", "the weapon in the weapon hand")
	check(window.slot_cell("finger", 0).item.get("name") == "a ruby ring"
		and window.slot_cell("finger", 1).item.get("name") == "a diamond ring", "both rings, in MUME's order")
	check(window.slot_cell("neck", 1).item.get("name") == "a dark stone", "both things around the neck")
	check(window.slot_cell("waist").item.get("name") == "a gleaming belt", "the belt itself at the waist")
	check(window.slot_cell("back").item.get("name") == "a leather backpack", "the backpack on the back")
	check(window.slot_cell("about").item.get("name") == "a fine grey cloak", "the cloak about the body")
	var belt: PackedStringArray = []
	for place: int in range(5):
		belt.append(str(window.slot_cell("belt", place).item.get("name", "")))
	check(belt == PackedStringArray(["a gem-inlaid knife", "a fragrant-smelling bag", "a sable pouch", "a water skin", "a small pouch"]),
		"five things on the belt, in order: %s" % str(belt))
	check(doll.hand("right").item.get("name") == "an ornate, steel-shafted warhammer" and doll.hand("left").item.get("name") == "a defiled dwarven shield"
		and doll.arrangement.other.is_empty(), "the warhammer in the right Hand, the shield on the left, nothing held besides")
	check(window.equipment_note.text.is_empty() and window.carried_note.text.is_empty(), "the not-known notes go")
	for i: int in range(INVENTORY.size()):
		var cell: Control = window.cell_for("inventory", i)
		check(cell != null and cell.item.get("name") == INVENTORY[i][0], "carried %d in MUME's order: %s" % [i, INVENTORY[i][0]])
	check(window.cell_for("inventory", 1).texture != null and window.cell_for("inventory", 1).info.icon == "Armor_Metal",
		"a hauberk is drawn with the mail icon")
	# Since ab78d85e5 ("Add generic inventory art defaults for every item type") an item without art of its own is
	# drawn with its kind's default picture, no longer bare with its glyph; since 976a52cab the wafer has its own
	# image. So the wafer is still classed as bread (its glyph), and is drawn with its own picture where the index
	# has one, else with the food/bread default (FIX.170).
	var wafer: Control = window.cell_for("inventory", 2)
	var wafer_art: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/items/generated/index.json")).get("items", {})
	var bread_defaults: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/items/defaults/index.json"))
	var wafer_path: String = str(wafer_art.get("lembas wafer", bread_defaults.kinds["food/bread"]).path)
	check(wafer.info.glyph == "bread" and wafer.texture != null and wafer.texture.resource_path == wafer_path,
		"a lembas wafer classed as bread, drawn with %s (got %s)" % [wafer_path,
			wafer.texture.resource_path if wafer.texture != null else "no picture"])
	check(window.slot_cell("feet").info.glyph == "boots" and window.slot_cell("finger").info.icon == "Ring1",
		"boots with the boots glyph, a ring with the ring icon")
	var tab_ids: Array = []
	for tab: Dictionary in inventory.model.tabs:
		tab_ids.append(tab.id)
	check(tab_ids == ["used|keyring|1", "used|backpack|1", "used|bag|1", "used|pouch|1", "used|pouch|2", "carried|sack|1"],
		"a tab per container worn or carried: %s" % str(tab_ids))
	check(window.tab_bar.tab_count == 8 and window.tab_bar.get_tab_title(5) == "Pouch 2", "titled, the second pouch numbered")
	check(window.tab_bar.get_tab_title(4) == "Sable pouch" and window.tab_bar.get_tab_title(1) == "Keyring",
		"the sable pouch titled by its short name, not its first word (FIX.221): %s" % window.tab_bar.get_tab_title(4))
	# What MMapper publishes for the user's examines (FIX.220, FIX.221): the window's own selectors, now
	# answered by a listing with that target, fill the tabs.
	check(inventory.model.container_target("used|keyring|1") == "equipment.keyring" and inventory.model.container_target("used|pouch|1") == "equipment.pouch",
		"the window asks for equipment.keyring and equipment.pouch")
	frame("MMapper.Char.Container", {"keyword": "keyring", "where": "used", "target": "equipment.keyring", "snapshotId": "ring1",
		"listingMode": "separate", "items": [{"name": "a strange set of lock picks", "count": 1, "text": "a strange set of lock picks"}]})
	check(inventory.model.contents_of("used|keyring|1").get("items", []).size() == 1, "the keyring's listing fills its tab")
	var pouch_rows: Array = []
	for ring: String in ["a golden topaz ring", "an ancient ruby ring", "a tiger's eye", "an amethyst"]:
		pouch_rows.append({"name": ring, "count": 1, "text": ring})
	frame("MMapper.Char.Container", {"keyword": "pouch", "where": "used", "target": "equipment.pouch", "snapshotId": "sable1",
		"listingMode": "separate", "items": pouch_rows})
	check(inventory.model.contents_of("used|pouch|1").get("items", []).size() == 4 and inventory.model.contents_of("used|pouch|2").is_empty(),
		"the sable pouch's listing fills its own tab, not the small pouch's")
	var backpack: Dictionary = inventory.model.contents_of("used|backpack|1")
	check(backpack.get("items", []).size() == 4, "the backpack's listing goes to its tab")
	window.choose_tab(2, true)
	check(window.shown_tab == "used|backpack|1" and window.cell_for("container", 2, "used|backpack|1").item.get("count") == 12,
		"and shows in its grid, a grouped line with its count")
	await settle()
	check(not app.hud.skills.visible and not inventory.bag.visible, "and none once something is known: the system strip opens it (round 4)")

	# -- Tooltips: only items have them --
	var stone: Control = window.slot_cell("neck", 1)
	check(not stone.tooltip_text.is_empty() and window.doll.cell("buckler").tooltip_text.is_empty(),
		"an item has hover text, an empty slot none")
	var card: Control = stone._make_custom_tooltip(stone.tooltip_text)
	var said: PackedStringArray = []
	for label: Node in card.find_children("*", "Label", true, false):
		said.append((label as Label).text)
	check("a dark stone" in said and "It glows blue" in said and "Worn around neck" in said and "Gem · gem" not in said,
		"the card says the name, the flag and where it is worn: %s" % str(said))
	card.free()
	var sword_card: Control = window.cell_for("inventory", 7)._make_custom_tooltip("x")
	said.clear()
	for label: Node in sword_card.find_children("*", "Label", true, false):
		said.append((label as Label).text)
	check("Goes on the weapon hand" in said and "Weapon · sword" in said, "a carried sword says where it goes and what it is: %s" % str(said))
	sword_card.free()
	check(window.room_button.tooltip_text.is_empty() and inventory.bag.tooltip_text.is_empty(), "no hover text on the controls")

	# -- Drags become commands --
	var lifted: Variant = window.cell_for("inventory", 3)._get_drag_data(Vector2.ZERO)
	check(lifted is Dictionary and lifted.get("kind") == "mume_item" and lifted.get("role") == "inventory" and lifted.get("index") == 3,
		"a carried item lifts as a drag of its own: %s" % str(lifted))
	check(window.doll.cell("buckler")._get_drag_data(Vector2.ZERO) == null and window.drop_cell._get_drag_data(Vector2.ZERO) == null,
		"an empty cell and the drop area lift nothing")
	var sent_count: int = link.sent.size()
	check(await drag(window.cell_for("inventory", 3).source(), window.slot_cell("feet")) == "wear boots feet", "boots onto the feet: wear boots")
	check(await drag(window.cell_for("inventory", 4).source(), window.slot_cell("feet")) == "wear 2.boots feet", "the second pair: wear 2.boots")
	check(await drag(window.slot_cell("finger", 1), window.cell_for("inventory", 0)) == "remove 2.ring",
		"the second ring off: remove 2.ring")
	check(await drag(window.slot_cell("belt", 4), window.inventory_target) == "remove 2.pouch",
		"the small pouch off the belt: remove 2.pouch")
	window.choose_tab(5, false)
	check(await drag(window.cell_for("inventory", 2).source(), window.container_target) == "put wafer equipment.2.pouch",
		"the wafer into the small pouch: put wafer equipment.2.pouch")
	window.choose_tab(2, false)
	# A plain drag moves the whole stack (FEAT.25 decision 30): the dozen flasks are twelve gets of the same place.
	var flasks_before: int = link.sent.size()
	check(await drag(window.cell_for("container", 2, "used|backpack|1").source(), window.inventory_target) == "(12 commands)"
		and link.sent.slice(flasks_before).count("get flask equipment.backpack") == 12,
		"the dozen flasks out of the backpack: get flask equipment.backpack, twelve times: %s" % [link.sent.slice(flasks_before)])
	check(await drag(window.cell_for("container", 3, "used|backpack|1").source(), window.inventory_target) == "get 3.scroll equipment.backpack",
		"the third scroll, after a pair: get 3.scroll equipment.backpack")
	check(await drag(window.cell_for("inventory", 2).source(), window.drop_cell) == "drop wafer", "the wafer onto Drop: drop wafer")
	check(await drag(window.cell_for("inventory", 6).source(), window.slot_cell("belt", 0)) == "wear lantern belt",
		"a lantern onto the belt: wear lantern belt")
	check(await drag(window.cell_for("inventory", 5).source(), window.slot_cell("finger", 0)) == "wear ring finger",
		"a ring onto a finger: wear ring finger")
	check(await drag(window.cell_for("inventory", 5).source(), window.doll) == "wear ring finger",
		"a ring onto the figure, between the cells (FIX.820): wear ring finger")
	check(await drag(window.cell_for("inventory", 7).source(), window.slot_cell("wielded")) == "wield sword", "a sword: wield sword")
	check(await drag(window.cell_for("inventory", 8).source(), window.slot_cell("held")) == "hold torch", "a torch: hold torch")
	check(await drag(window.cell_for("inventory", 2).source(), window.cell_for("inventory", 9)) == "put wafer inventory.sack",
		"onto a sack carried: put wafer inventory.sack")
	check(await drag(window.slot_cell("head"), window.drop_cell) == "", "nothing worn is dropped straight off the body")
	check(await drag(window.cell_for("inventory", 2).source(), window.cell_for("inventory", 3)) == "", "nor carried onto carried")
	check(await drag(window.slot_cell("head"), window.slot_cell("feet")) == "", "nor slot onto slot")
	check(link.sent.size() == sent_count + 25, "one command per meaningful drop, one per copy of a stack: %d" % (link.sent.size() - sent_count))
	check(link.sent.slice(sent_count).all(func(text: String) -> bool: return not text in ["equipment", "inventory"]),
		"no listing requested in the middle of the drags")
	check(app.console.all_lines().size() > lines_before, "the drags' commands are echoed, as typed ones are")
	# A moment later the listings are asked for again: the ones held predate the commands.
	var deadline: int = Time.get_ticks_msec() + 6000
	while Time.get_ticks_msec() < deadline and not ("inventory" in link.sent.slice(sent_count + 13)):
		await process_frame
	var after: Array[String] = link.sent.slice(sent_count + 13)
	check("equipment" in after and "inventory" in after, "after the drags the listings are asked for again: %s" % str(after))
	check("look in equipment.2.pouch" in after and "look in equipment.backpack" in after, "and the containers moved into or out of: %s" % str(after))

	# -- Observing: nothing is sent --
	link.driving = false
	await settle()
	var quiet: int = link.sent.size()
	var boots: Control = window.cell_for("inventory", 3)
	var data: Dictionary = boots.source()
	data["kind"] = "mume_item"
	check(not window.slot_cell("feet")._can_drop_data(Vector2.ZERO, data), "while observing no drop is accepted")
	window.slot_cell("feet")._drop_data(Vector2.ZERO, data)
	check(not inventory.look_in("used|backpack|1"), "no look is sent")
	check(not inventory.request_fresh(), "no listing is asked for")
	check(link.sent.size() == quiet, "nothing at all is sent while observing: %s" % str(link.sent.slice(quiet)))
	check(window.status.text == InventoryScript.OBSERVING, "and the window says why, in one line")
	link.driving = true
	await settle()
	check(window.status.text.is_empty(), "the line goes once this client drives again")

	# -- In a fight nothing is asked for --
	app.vitals.vitals["opponent"] = "an orc"
	check(not inventory.request_fresh(), "no listing is asked for in a fight")
	var scheduled_ms: int = Time.get_ticks_msec()
	inventory._refresh_due_ms = scheduled_ms + InventoryScript.REFRESH_DELAY_MS
	inventory._relook.append("waiting")
	inventory.refresh_scheduled(scheduled_ms + 9999)
	check(inventory._refresh_due_ms > 0, "a scheduled listing can wait for the full ten seconds")
	inventory.refresh_scheduled(scheduled_ms + 10000)
	check(inventory._refresh_due_ms == 0 and inventory._relook.has("waiting"), "ten seconds drops the wait without losing invalidated containers")
	inventory._relook.erase("waiting")
	check(inventory.may_send() and not inventory.may_speak(), "a fight holds the window's own reads, not the moves the player asks for (FEAT.25)")
	app.vitals.vitals.erase("opponent")

	# -- MUME's replies move things at once --
	frame("MMapper.Char.Item", {"action": "remove", "item": "a diamond ring", "text": "You stop using a diamond ring."})
	await settle()
	check(window.slot_cell("finger", 1).is_empty(), "a ring taken off leaves its finger")
	var newest: Control = window.cell_for("inventory", 0)
	check(newest != null and newest.item.get("name") == "a diamond ring" and bool(newest.item.get("guessed", false)),
		"and stands first in what is carried, as MUME lists it, marked as not yet listed")
	window.choose_tab(0, false)
	check(window.container_note.text == CharItemsScript.READING, "the window says it reads the inventory again: %s" % window.container_note.text)
	frame("MMapper.Char.Item", {"action": "wear", "item": "a copper ring", "place": "right finger", "slot": "finger",
		"text": "You put a copper ring on your right finger."})
	await settle()
	check(window.slot_cell("finger", 1).item.get("name") == "a copper ring", "a ring put on takes the free finger")
	frame("MMapper.Char.Item", {"action": "get", "item": "a flask of orkish draught", "container": "a leather backpack",
		"text": "You get a flask of orkish draught from a leather backpack."})
	await settle()
	check(inventory.model.contents_of("used|backpack|1").items[2].count == 11, "a flask taken out counts the backpack's down")
	check(inventory.model.inventory.front().name == "a flask of orkish draught", "and is carried")
	frame("MMapper.Char.Item", {"action": "drop", "item": "the wafer", "text": "You drop the wafer."})
	await settle()
	check(inventory.model.find_in(inventory.model.inventory, "a lembas wafer") < 0, "a wafer dropped is gone")
	var carried_before: int = inventory.model.inventory.size()
	frame("MMapper.Char.Command", {"id": "eaten", "command": "eat flask", "action": "eat", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "eaten", "command": "eat flask", "action": "eat", "status": "observed", "successes": 1})
	await settle()
	check(inventory.model.inventory.size() == carried_before - 1 and inventory.model.find_in(inventory.model.inventory, "a flask of orkish draught") < 0,
		"what was eaten leaves the window at once")
	frame("MMapper.Char.Item", {"action": "refused", "reason": "slot-taken", "slot": "legs", "place": "legs",
		"text": "You are already wearing something on your legs."})
	await settle()
	check(window.status.text == "You are already wearing something on your legs.", "a refusal is said in the status line")
	check(items.carried_asked() and (items.quiet == null or items.quiet.quiet < 1), "the direct listing sent after dragging is outstanding")
	frame("MMapper.Char.Inventory", inventory_payload(INVENTORY))
	check(items.carried_doubted and inventory.model.inventory.front().name == "a diamond ring"
		and inventory.model.find_in(inventory.model.inventory, "a lembas wafer") < 0, "the older listing cannot undo the gain or restore the dropped wafer")
	var before_fresh: int = link.sent.size()
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	check(link.sent.slice(before_fresh) == ["inventory"], "a fresh direct request follows the outdated listing")
	frame("MMapper.Char.Inventory", inventory_payload(INVENTORY))
	await settle()
	check(not items.carried_doubted and inventory.model.inventory.size() == INVENTORY.size() and not bool(inventory.model.inventory[2].get("guessed", false)),
		"the next listing has the last word")
	check(window.container_note.text != CharItemsScript.READING, "and the note about reading goes: %s" % window.container_note.text)
	window.choose_tab(2, false)

	# -- Keys --
	var here: String = app.body_view.current
	var moves: int = link.sent.size()
	var caused: Callable = func() -> Array:
		return link.sent.slice(moves).filter(func(sent: String) -> bool:
			return sent not in ["equipment", "inventory", inventory.room_query()])
	await key(KEY_W, "w".unicode_at(0))
	await key(KEY_V, "v".unicode_at(0))
	check(caused.call().is_empty() and app.body_view.current == here and not app.first_person,
		"while it is open letters neither walk nor switch the view: %s" % str(caused.call()))
	await key(KEY_ESCAPE)
	check(not window.visible, "Escape closes it")
	await key(KEY_W, "w".unicode_at(0))
	check(caused.call() == ["north"], "closed, W walks again: %s" % str(caused.call()))
	await key(KEY_F5)
	check(not window.visible, "F5 no longer opens it: the F keys are for play")
	await key(KEY_I, "i".unicode_at(0))
	check(window.visible, "I opens it again")
	await key(KEY_I, "i".unicode_at(0))
	check(not window.visible, "and closes it")
	await key(KEY_I, "I".unicode_at(0), true)
	check(window.visible, "with Shift too")
	await key(KEY_ESCAPE)
	check(not window.visible, "which Escape closes")
	# Typed into the command line, i is only typed.
	var sent_typing: int = link.sent.size()
	app.console.focus_input()
	await settle(2)
	await key(KEY_I, "i".unicode_at(0))
	check(not window.visible and app.console.input.text == "i", "typed into the command line, i is typed: '%s'" % app.console.input.text)
	check(link.sent.size() == sent_typing, "and nothing is sent until Enter")
	app.console.input.text = ""
	await key(KEY_ESCAPE)
	check(root.gui_get_focus_owner() == null, "Escape leaves the command line")

	# -- The menu and the bag --
	var popup: PopupMenu = app.hud.menu.popup_of("Character")
	var at: int = -1
	for i: int in range(popup.item_count):
		if popup.get_item_text(i) == "Inventory":
			at = i
	check(at >= 0 and EdgeMenu.key_shown(popup, at) == "I", "Character > Inventory is in the menu, its key in the key column")
	if at >= 0:
		popup.id_pressed.emit(popup.get_item_id(at))
		await settle()
	check(window.visible, "and opens it")
	window.close_button.pressed.emit()
	check(not window.visible, "the window's × closes it")
	inventory.bag.pressed.emit()
	check(window.visible, "the bag opens it")
	inventory.bag.pressed.emit()
	check(not window.visible, "and closes it")

	# -- Ground pickup uses get; the row waits for MUME's answer (not a room listing) before another pickup (FIX.819). --
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": [
		{"index": 0, "name": "a metal helmet", "line": "A metal helmet lies here.", "count": 1}]})
	window.show()
	await settle()
	var pickup_source: Dictionary = window.cell_for("ground", 0).source()
	var router: PackageRouter = PackageRouter.of(link)
	var plain: SessionState = router.session
	router.session = SessionState.of({"role": "driving", "upstream": "connected", "game": "playing", "commandState": 1})
	check(drag(pickup_source, window.inventory_target) == "get helmet", "Ground to Inventory sends get helmet")
	check(window.ground_items.size() == 1, "pickup does not optimistically erase ground")
	check(drag(pickup_source, window.inventory_target).is_empty(), "no duplicate pickup while awaiting observation")
	check(inventory.pickup_hint(pickup_source).begins_with("Waiting for MUME's answer"), "and the window says what it waits for")
	check(not inventory.request_ground(), "refresh waits briefly for the operation response")
	link.feed([ProtocolFrames.command_state(str(link.frames.back()[1]["id"]), "refused", {"answer": ["You can't."]})])
	check(inventory.command_for(pickup_source, {"role": "inventory"}) == "get helmet", "the answer alone frees the row, without an item line or a clock")
	router.session = plain
	frame("MMapper.Char.Item", {"action": "get", "item": "a metal helmet", "text": "You get a metal helmet."})
	inventory._refresh_due_ms = Time.get_ticks_msec()
	inventory._asked_ground_ms = -1000000
	check(inventory.request_ground() and link.sent.back() == "look", "pickup response schedules a room look")
	check(not inventory.request_ground(), "room look is rate limited")
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": []})
	check(window.ground_items.is_empty(), "fresh room listing removes picked-up item")
	inventory._refresh_due_ms = 0
	inventory._ground_ms = -1000000
	inventory._asked_ground_ms = -1000000
	var before_poll: int = link.sent.size()
	inventory.process_frame_work(0)
	check(link.sent.size() == before_poll + 1 and link.sent.back() == "look", "open inventory polls stale room contents")
	var reader: QuietRead = inventory.ctx.session.quiet
	var had_quiet: int = reader.quiet
	var was_playing: bool = reader.playing
	reader.quiet = 1
	reader.playing = true
	settle_reads_at_once(reader)
	var before_quiet: int = link.sent.size()
	check(inventory.read(inventory.room_query()) and link.sent.size() == before_quiet and str(reader.out.get("text", "")) == inventory.room_query(),
		"the window's own room look is asked quietly, so the room is not printed into the transcript")
	reader.stop()
	reader.quiet = had_quiet
	reader.playing = was_playing
	inventory._asked_ground_ms = -1000000
	app.vitals.vitals["opponent"] = "an orc"
	check(not inventory.request_ground(), "ground polling pauses during combat")
	app.vitals.vitals.erase("opponent")
	app.remote_echo = false
	check(not inventory.request_ground(), "ground polling pauses during password entry")
	app.remote_echo = true
	link.driving = false
	check(not inventory.request_ground(), "ground polling sends nothing while observing")
	link.driving = true
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": [
		{"index": 0, "name": "a metal helmet", "line": "A metal helmet lies here."},
		{"index": 1, "name": "a leather helmet", "line": "A leather helmet lies here."}]})
	check(drag(window.cell_for("ground", 1).source(), window.inventory_target) == "get 2.helmet",
		"a namesake on the ground is numbered in MUME's order, as MUME counts (FIX.29)")
	window.hide()
	inventory._ground_ms = -1000000
	inventory._asked_ground_ms = -1000000
	before_poll = link.sent.size()
	inventory.process_frame_work(0)
	check(link.sent.size() == before_poll, "closed inventory stops periodic room polling")

	if items.carried_asked():
		frame("MMapper.Char.Inventory", inventory_payload(INVENTORY))
	check(not items.carried_asked(), "all direct reads settled before switching bridges")
	inventory.set_process(false)
	window.show()
	frame("MMapper.Session.State", {"role": "driving", "upstream": "connected", "echo": true, "itemCommands": 3})
	check(inventory.confirmed_mode, "bridge advertises confirmed commands")
	check(inventory.room_query() == "examine", "new bridge supports room examine outcomes")
	frame("MMapper.Session.State", {"role": "driving", "upstream": "connected", "echo": true, "itemCommands": 2})
	check(inventory.room_query() == "look", "older command bridge keeps compatible room queries")
	frame("MMapper.Session.State", {"role": "driving", "upstream": "connected", "echo": true, "itemCommands": 3})
	inventory.model.equipment_ms = -1
	inventory._equipment_dirty = true
	inventory._asked_equipment_ms = -1000000
	inventory._asked_inventory_ms = -1000000
	before_poll = link.sent.size()
	check(inventory.request_fresh(), "starts confirmed equipment query")
	check(link.sent.size() == before_poll + 1 and link.sent.back() == "equipment", "no query burst")
	check(not inventory.perform("drop helmet"), "cannot overlap pending query")
	frame("MMapper.Char.Command", {"id": "eq", "command": "equipment", "status": "pending"})
	frame("MMapper.Char.Equipment", equipment_payload())
	frame("MMapper.Char.Command", {"id": "eq", "status": "observed"})
	check(not inventory.operations.active, "query finishes after authoritative snapshot")
	var helmet: Dictionary = {"name": "a metal helmet", "count": 1, "text": "a metal helmet"}
	frame("MMapper.Char.Container", {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "snapshotId": "bag1", "items": [helmet]})
	var chain_source: Dictionary = {"role": "container", "tab": "used|backpack|1", "index": 0}
	var chain_target: Dictionary = {"role": "equipment", "slot": "head"}
	var first_command: String = inventory.command_for(chain_source, chain_target)
	check(first_command == "get helmet equipment.backpack", "container-to-head starts by getting")
	check(inventory.perform(first_command, chain_source, chain_target), "starts confirmed chain")
	frame("MMapper.Char.Command", {"id": "get", "command": first_command, "status": "pending"})
	frame("MMapper.Char.Item", {"action": "get", "item": "a metal helmet"})
	frame("MMapper.Char.Command", {"id": "get", "status": "observed", "replies": [{"action": "get", "item": "a metal helmet"}]})
	check(link.sent.back() == "equipment", "chain queries equipment before re-resolving")
	frame("MMapper.Char.Command", {"id": "eq2", "command": "equipment", "status": "pending"})
	frame("MMapper.Char.Equipment", equipment_payload())
	frame("MMapper.Char.Command", {"id": "eq2", "status": "observed"})
	check(link.sent.back() == "inventory", "chain asks for fresh carried list")
	frame("MMapper.Char.Command", {"id": "inv", "command": "inventory", "status": "pending"})
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [helmet]})
	frame("MMapper.Char.Command", {"id": "inv", "status": "observed"})
	check(link.sent.back() == "wear helmet head", "fresh unique carried item can be equipped")
	frame("MMapper.Char.Command", {"id": "wear", "command": "wear helmet head", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "wear", "status": "refused", "text": ["You are already wearing something on your head."]})
	check(not inventory.operations.active and "already wearing" in window.status.text, "refusal stops chain and is visible")
	check(not inventory._recovery_commands.is_empty(), "refusal schedules explicit recovery")
	# A waiting recovery does not hold the player's own Get all (FIX.819: tests/inventory_loot_smoke.gd).
	inventory._recovery_retry_ms = 0
	check(inventory.request_recovery() and link.sent.back() == "equipment", "recovery starts with equipment")
	frame("MMapper.Char.Command", {"id": "recovery", "command": "equipment", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "recovery", "status": "ambiguous"})
	check(inventory._recovery_commands.front() == "equipment" and not inventory._automatic_refresh_failed, "an interrupted read stays queued and nothing stops")
	check(not inventory.request_recovery(), "interrupted recovery backs off")
	before_poll = link.sent.size()
	inventory.process_frame_work(0)
	check(link.sent.size() == before_poll, "and is not resent at once")
	inventory._recovery_retry_ms = 0
	check(inventory.request_recovery() and link.sent.back() == "equipment", "it goes again at the next quiet moment, a read, never the mutation")
	frame("MMapper.Char.Command", {"id": "retry", "command": "equipment", "status": "pending"})
	frame("MMapper.Char.Equipment", {"owner": "you", "items": []})
	frame("MMapper.Char.Command", {"id": "retry", "status": "observed"})
	check(inventory.request_recovery() and link.sent.back() == "inventory", "recovery advances only on observation")
	frame("MMapper.Char.Command", {"id": "rinv", "command": "inventory", "status": "pending"})
	frame("MMapper.Char.Inventory", {"owner": "you", "items": []})
	frame("MMapper.Char.Command", {"id": "rinv", "status": "observed"})
	check(not inventory.request_recovery() and inventory._recovery_commands.is_empty(), "recovery stops without unrelated room or container scans")
	frame("MMapper.Char.Equipment", equipment_payload())
	frame("MMapper.Char.Container", {"keyword": "bag", "where": "used", "target": "equipment.bag", "items": [helmet]})
	frame("MMapper.Char.Container", {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "items": []})
	var from_bag := {"role": "container", "tab": "used|bag|1", "index": 0}
	var to_pack := {"role": "container", "tab": "used|backpack|1"}
	var move_command: String = inventory.command_for(from_bag, to_pack)
	check(inventory.perform(move_command, from_bag, to_pack), "start a bag to backpack move")
	frame("MMapper.Char.Command", {"id": "uncertain", "command": move_command, "status": "pending"})
	frame("MMapper.Char.Command", {"id": "uncertain", "status": "ambiguous"})
	check(inventory.model.contents_of(from_bag.tab).is_empty() and inventory.model.contents_of(to_pack.tab).is_empty(),
		"an ambiguous move invalidates both endpoints")
	inventory._recovery_retry_ms = 0
	check(inventory.request_recovery() and link.sent.back() == "inventory", "recover carried state before checking either endpoint")
	frame("MMapper.Char.Command", {"id": "checkinv", "command": "inventory", "status": "pending"})
	frame("MMapper.Char.Inventory", {"owner": "you", "items": []})
	frame("MMapper.Char.Command", {"id": "checkinv", "status": "observed"})
	window.show_tab(to_pack.tab)
	check(inventory.look_in(to_pack.tab, AutoCommands.SOURCE_INVENTORY), "opening a recovering tab preserves both endpoint checks")
	check(link.sent.back() == "examine equipment.backpack", "the selected endpoint is looked into at once")
	frame("MMapper.Char.Command", {"id": "first", "command": "examine equipment.backpack", "status": "pending"})
	frame("MMapper.Char.Container", {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "complete": false, "items": []})
	frame("MMapper.Char.Command", {"id": "first", "status": "observed"})
	check(not inventory.get_all("used|backpack|1"), "partial contents cannot authorize bulk moves")
	check(inventory.request_recovery() and link.sent.back() == "examine equipment.bag", "second endpoint checked even after a cut listing")
	frame("MMapper.Char.Command", {"id": "second", "command": "examine equipment.bag", "status": "pending"})
	frame("MMapper.Char.Container", {"keyword": "bag", "where": "used", "target": "equipment.bag", "complete": true, "items": []})
	frame("MMapper.Char.Command", {"id": "second", "status": "observed"})
	check(not inventory.request_recovery() and "unconfirmed" in window.status.text, "partial endpoint leaves an explicit warning")
	# Examine preserves server order while the browser stacks identical rows.
	check(inventory.look_in("used|backpack|1") and link.sent.back() == "examine equipment.backpack", "container refresh uses examine")
	frame("MMapper.Char.Command", {"id": "exa", "command": "examine equipment.backpack", "status": "pending"})
	var flask_rows: Array = [
		{"name": "a flask of miruvor", "count": 1, "handle": "flasks:0"},
		{"name": "a small metal flask", "count": 1, "handle": "flasks:1"},
		{"name": "a flask of miruvor", "count": 1, "handle": "flasks:2"}]
	frame("MMapper.Char.Container", {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "snapshotId": "flasks", "listingMode": "separate", "items": flask_rows})
	frame("MMapper.Char.Command", {"id": "exa", "status": "observed"})
	window.storage.stack_mode = true
	window.choose_tab(window._tab_ids.find("used|backpack|1"), false)
	check(window.storage.order.size() == 2 and window.storage.visible_quantity() == 3, "separate listing is visually stacked")
	var stacked_flask: Dictionary = window.storage.cell_for(0).source()
	check(stacked_flask.observed_item.count == 1, "stack drag keeps original observation")
	check(inventory.command_for(window.storage.cell_for(1).source(), {"role": "inventory"}) == "get 2.flask equipment.backpack", "ordinal follows raw examine order")
	window.select_item(window.storage.cell_for(0))
	window.open_bulk_dialog()
	check(window.bulk_keyword.text == "flask" and "get all.flask equipment.backpack" in window.bulk_preview.text, "bulk dialog previews full keyword command")
	var before_dialog_poll: int = link.sent.size()
	check(not inventory.request_ground() and not inventory.request_fresh() and link.sent.size() == before_dialog_poll, "background queries pause during bulk choice")
	window.bulk_keyword.text = "flask;drop all"
	window.update_bulk_preview()
	check(window.bulk_dialog.get_ok_button().disabled, "bulk dialog rejects command separators")
	window.bulk_dialog.hide()
	check(not inventory.get_all("used|backpack|1", "flask\ndrop all"), "bulk controller rejects multiple commands")
	check(inventory.get_all("used|backpack|1", "flask"), "keyword bulk retrieval starts")
	check(link.sent.back() == "get all.flask equipment.backpack", "keyword bulk command targets whole container")
	frame("MMapper.Char.Command", {"id": "bulkflask", "command": "get all.flask equipment.backpack", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "bulkflask", "status": "partial", "successes": 2, "refusals": 1})
	check(not inventory.operations.active and not inventory._recovery_commands.is_empty(), "partial bulk stops and reconciles")
	frame("MMapper.Char.Container", {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "snapshotId": "grouped", "listingMode": "grouped", "items": [
		{"name": "flasks of miruvor", "count": 2}, {"name": "a small metal flask", "count": 1}]})
	check(inventory.model.command_for({"role": "container", "tab": "used|backpack|1", "index": 1}, {"role": "inventory"}).is_empty(), "grouped look rows cannot establish individual flask ordinals")
	# Independent bulk-all fixture after reconciliation.
	inventory._recovery_commands.clear()
	inventory._refresh_due_ms = 0
	inventory._ground_ms = -1000000
	inventory._asked_ground_ms = -1000000
	check(inventory.request_ground() and link.sent.back() == "examine", "periodic room scan uses separate listing")
	frame("MMapper.Char.Command", {"id": "scan", "command": "examine", "status": "pending"})
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": [
		{"index": 0, "name": "a metal helmet", "line": "A metal helmet lies here."},
		{"index": 1, "name": "a metal helmet", "line": "A metal helmet lies here."}]})
	frame("MMapper.Char.Command", {"id": "scan", "status": "observed"})
	check(window.ground_browser.order.size() == 1 and window.ground_browser.visible_quantity() == 2, "new room items stack without our own item action")
	check(inventory.command_for({"role": "ground", "index": 0}, {"role": "inventory"}) == "get helmet", "identical ground stack can pick up one")
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": []})
	check(window.ground_items.is_empty(), "external pickup disappears on next room snapshot")
	# Ground operations must refresh immediately, without waiting behind containers.
	for action: String in ["get", "drop"]:
		frame("MMapper.Char.Inventory", {"owner": "you", "items": [helmet] if action == "drop" else []})
		frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": [{"index": 0, "name": "a metal helmet", "line": "A metal helmet lies here."}]})
		var ground_source: Dictionary = {"role": "ground" if action == "get" else "inventory", "index": 0}
		var ground_target: Dictionary = {"role": "inventory" if action == "get" else "drop"}
		check(inventory.perform(action + " helmet", ground_source, ground_target), "ground operation starts: " + action)
		frame("MMapper.Char.Command", {"id": action, "command": action + " helmet", "status": "pending"})
		frame("MMapper.Char.Item", {"action": action, "item": "a metal helmet"})
		check(not inventory.request_recovery(), "no refresh before operation outcome")
		frame("MMapper.Char.Command", {"id": action, "status": "observed", "replies": [{"action": action, "item": "a metal helmet"}]})
		check(inventory.request_recovery() and link.sent.back() == "examine", "ground refresh is immediate and first: " + action)
		frame("MMapper.Char.Command", {"id": "fastroom", "command": "examine", "status": "pending"})
		frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": []})
		frame("MMapper.Char.Command", {"id": "fastroom", "status": "observed"})
		check(inventory.request_recovery() and link.sent.back() == "inventory", "carried listing follows room")
		frame("MMapper.Char.Command", {"id": "fastinv", "command": "inventory", "status": "pending"})
		frame("MMapper.Char.Inventory", {"owner": "you", "items": [helmet] if action == "get" else []})
		frame("MMapper.Char.Command", {"id": "fastinv", "status": "observed"})
		check(inventory._recovery_commands.is_empty(), "ground moves unlock after two queries, no container tour")
		var before_idle: int = link.sent.size()
		inventory.process_frame_work(0)
		check(link.sent.size() == before_idle, "idle polling does not re-lock ground moves with unrelated equipment queries")
	frame("MMapper.Char.Command", {"id": "typed", "action": "get", "command": "get helmet", "status": "pending"})
	frame("MMapper.Char.Item", {"action": "get", "item": "a metal helmet"})
	check(not inventory.request_recovery(), "typed item reply waits for prompt outcome")
	frame("MMapper.Char.Command", {"id": "typed", "action": "get", "status": "observed"})
	check(inventory._recovery_commands == ["examine", "inventory"] and inventory._recovery_retry_ms <= Time.get_ticks_msec(), "typed ground command schedules immediate room-first refresh")
	inventory._recovery_commands.clear()
	check(inventory.get_all("used|backpack|1"), "explicit bulk action starts")
	check(link.sent.back() == "get all equipment.backpack", "bulk uses qualified target")
	inventory.cancel_operation()
	check(not inventory.operations.active, "user can cancel unsent work")



	# A weapon removal waits for an in-flight read, then preempts background work.
	inventory._recovery_commands.clear()
	frame("MMapper.Char.Equipment", equipment_payload())
	inventory.dispatch("inventory", false)
	frame("MMapper.Char.Command", {"id": "weaponread", "command": "inventory", "status": "pending"})
	var weapon_source: Dictionary = window.slot_cell("wielded").source()
	weapon_source["kind"] = "mume_item"
	var carried_target: Dictionary = {"role": "inventory", "index": -1}
	check(window.can_transfer(weapon_source, carried_target), "equipped weapon can drag back while refreshing")
	check(inventory.perform(inventory.command_for(weapon_source, carried_target), weapon_source, carried_target), "weapon removal queues")
	check(link.sent.back() == "inventory", "queued removal waits for query result")
	frame("MMapper.Char.Command", {"id": "weaponread", "status": "observed"})
	inventory.process_frame_work(0)
	check(link.sent.back() == "remove warhammer", "queued removal sends remove after observation")
	inventory.cancel_operation()


	inventory._recovery_commands.clear()
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [helmet]})
	window.choose_tab(0, false)
	window.context_for(window.cell_for("inventory", 0))
	check(window.quick_actions[0].label == "Wear", "helmet menu has direct Wear action")
	check(inventory.command_for(window._menu_source, window.quick_actions[0].target) == "wear helmet", "quick wear lets MUME choose position")
	window.context_menu.hide()
	inventory.dispatch("inventory", false)
	window.open_destinations("equip")
	check(not window.destinations.is_empty(), "wear slot chooser stays populated during refresh")
	window.destination_dialog.hide()
	inventory.cancel_operation()
	inventory._recovery_commands.clear()
	frame("MMapper.Session.State", {"role": "driving", "upstream": "connected", "echo": true, "itemCommands": 4})
	check(inventory.use_item(window.cell_for("inventory", 0).source()), "updated bridge enables Use")
	check(link.sent.back() == "use inventory.helmet", "Use qualifies the item location")
	frame("MMapper.Char.Command", {"id": "use", "command": "use inventory.helmet", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "use", "status": "unknown", "text": ["You must hold it first."]})
	check(not inventory.operations.active, "Use finishes on server prompt without invented success")

	inventory._recovery_commands.clear()
	frame("MMapper.Session.State", {"role": "driving", "upstream": "connected", "echo": true, "itemCommands": 5})
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [{"name": "a loaf of bread", "count": 1}]})
	window.choose_tab(0, false)
	var food_source: Dictionary = window.cell_for("inventory", 0).source()
	window.context_for(window.cell_for("inventory", 0))
	check(window.quick_actions.any(func(a: Dictionary) -> bool: return a.get("verb") == "eat"), "food menu offers Eat")
	check(not window.quick_actions.any(func(a: Dictionary) -> bool: return a.get("verb") == "butcher"), "food menu does not offer Butcher")
	window.context_menu.hide()
	check(inventory.item_action("consider", food_source), "Consider supports selected item")
	frame("MMapper.Char.Command", {"id": "consider", "command": "consider inventory.bread", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "consider", "status": "unknown", "text": ["It weighs one pound."]})
	check(not inventory._automatic_refresh_failed, "inspection prose does not disable background observations")
	check(inventory.item_action("eat", food_source) and link.sent.back() == "eat inventory.bread", "Eat targets selected food")
	frame("MMapper.Char.Command", {"id": "eat", "command": "eat inventory.bread", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "eat", "status": "observed"})
	check(not inventory._recovery_commands.is_empty(), "eating schedules fresh observations")
	inventory._recovery_commands.clear()
	# FIX.29: two carried corpses are two rows, and the second's Butcher names the second.
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [{"name": "the corpse of a rooster", "count": 1},
		{"name": "the corpse of a rooster", "count": 1}]})
	window.choose_tab(0, false)
	check(window.cell_for("inventory", 1) != null and window.cell_for("inventory", 1).index == 1, "two carried corpses alike are two rows")
	var carried_corpse: Dictionary = window.cell_for("inventory", 1).source()
	window.context_for(window.cell_for("inventory", 1))
	check(window.quick_actions.any(func(a: Dictionary) -> bool: return a.get("verb") == "butcher"), "a carried corpse's menu offers Butcher")
	window.context_menu.hide()
	check(inventory.item_action("butcher", carried_corpse) and link.sent.back() == "butcher inventory.2.corpse",
		"Butcher on the second carried corpse names the second: %s" % link.sent.back())
	frame("MMapper.Char.Command", {"id": "butcher-carried", "command": "butcher inventory.2.corpse", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "butcher-carried", "status": "observed"})
	inventory._recovery_commands.clear()
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": [
		{"index": 0, "name": "the corpse of a deer", "line": "The corpse of a deer is lying here.", "container": true, "keyword": "corpse", "target": "corpse"},
		{"index": 1, "name": "the corpse of a deer", "line": "The corpse of a deer is lying here.", "container": true, "keyword": "corpse", "target": "2.corpse"}]})
	check(window.ground_browser.order.size() == 2, "two corpses alike on the ground are two rows, not one stack (FIX.29)")
	check(inventory.command_for({"role": "ground", "index": 1}, {"role": "inventory"}, true) == "get 2.corpse", "picking up the second corpse names the second")
	var corpse_source: Dictionary = window.cell_for("ground", 1).source()
	corpse_source.kind = "mume_item"
	window.context_for(window.cell_for("ground", 1))
	check(window.quick_actions.any(func(a: Dictionary) -> bool: return a.get("verb") == "butcher"), "corpse menu offers Butcher")
	window.context_menu.hide()
	check(inventory.item_action("butcher", corpse_source) and link.sent.back() == "butcher room.2.corpse", "Butcher targets the selected ground corpse, the second: %s" % link.sent.back())
	frame("MMapper.Char.Command", {"id": "butcher", "command": "butcher room.2.corpse", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "butcher", "status": "unknown", "text": ["You start butchering the corpse."]})
	before_poll = link.sent.size()
	inventory.process_frame_work(0)
	check(link.sent.size() == before_poll and inventory._automatic_refresh_failed, "uncertain delayed action pauses automatic queries")
	check(not inventory.item_action("eat;drop all", food_source), "item action rejects arbitrary command text")
	inventory.schedule_recovery("Test close")

	# Closing cancels active reads and every remaining recovery command.
	inventory._recovery_retry_ms = 0
	check(inventory.request_recovery(), "recovery starts before close")
	frame("MMapper.Char.Command", {"id": "closing", "command": "equipment", "status": "pending"})
	inventory.close()
	before_poll = link.sent.size()
	frame("MMapper.Char.Command", {"id": "closing", "status": "ambiguous"})
	inventory.process_frame_work(0)
	check(not inventory.operations.active and inventory._recovery_commands.is_empty(), "close clears active and queued work")
	check(link.sent.size() == before_poll and not inventory.request_recovery(), "late replies cannot restart closed inventory")
	frame("MMapper.Char.Equipment", equipment_payload())
	inventory.model.inventory_ms = -1000000
	inventory._ground_ms = -1000000
	inventory.open()
	check(link.sent.back() == "inventory" and inventory._recovery_commands == ["inventory", "examine"], "reopen keeps known equipment and containers cached")
	inventory.close()
	window.show()
	frame("MMapper.Char.Equipment", equipment_payload())
	inventory.dispatch("inventory", false)
	frame("MMapper.Char.Command", {"id": "beforebag", "command": "inventory", "status": "pending"})
	check(inventory.look_in("used|backpack|1"), "container selection queues during background read")
	frame("MMapper.Char.Command", {"id": "beforebag", "status": "observed"})
	inventory.process_frame_work(0)
	check(link.sent.back() == "examine equipment.backpack", "queued container loads after read")
	frame("MMapper.Char.Command", {"id": "badbag", "command": "examine equipment.backpack", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "badbag", "status": "unknown"})
	before_poll = link.sent.size()
	inventory.process_frame_work(0)
	check(link.sent.size() == before_poll and inventory._recovery_commands.is_empty(), "unreadable container does not start equipment cycle")
	inventory.close()

	# Stable equipment and unrelated container contents do not trigger a sweep.
	window.show()
	inventory._automatic_refresh_failed = false
	frame("MMapper.Char.Equipment", equipment_payload())
	frame("MMapper.Char.Inventory", {"owner": "you", "items": []})
	frame("MMapper.Char.Container", {"keyword": "pouch", "where": "used", "target": "equipment.pouch", "items": [helmet]})
	frame("MMapper.Char.Container", {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "items": [helmet]})
	var pouch_cache: Dictionary = inventory.model.contents_of("used|pouch|1").duplicate(true)
	var bag_source: Dictionary = {"role": "container", "tab": "used|backpack|1", "index": 0}
	check(inventory.perform("get helmet equipment.backpack", bag_source, {"role": "inventory"}), "targeted container retrieval starts")
	frame("MMapper.Char.Command", {"id": "targetget", "command": "get helmet equipment.backpack", "status": "pending"})
	frame("MMapper.Char.Item", {"action": "get", "item": "a metal helmet", "container": "a leather backpack"})
	frame("MMapper.Char.Command", {"id": "targetget", "status": "observed", "replies": [{"action": "get", "item": "a metal helmet"}]})
	check(inventory._recovery_commands == ["inventory", "@containers"], "container get refreshes carried items and touched containers only")
	check(inventory.model.contents_of("used|pouch|1") == pouch_cache and not pouch_cache.is_empty(), "unrelated pouch stays cached")
	inventory._recovery_retry_ms = 0
	check(inventory.request_recovery() and link.sent.back() == "inventory", "targeted refresh asks inventory")
	frame("MMapper.Char.Command", {"id": "targetinv", "command": "inventory", "status": "pending"})
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [helmet]})
	frame("MMapper.Char.Command", {"id": "targetinv", "status": "observed"})
	check(inventory.request_recovery() and link.sent.back() == "examine equipment.backpack", "only touched backpack is queried")
	frame("MMapper.Char.Command", {"id": "targetbag", "command": "examine equipment.backpack", "status": "pending"})
	frame("MMapper.Char.Container", {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "items": []})
	frame("MMapper.Char.Command", {"id": "targetbag", "status": "observed"})
	check(inventory._recovery_commands.is_empty(), "targeted cycle ends without scanning other containers")
	var poll_ms: int = Time.get_ticks_msec()
	inventory.model.inventory_ms = poll_ms - 3000
	inventory._asked_inventory_ms = poll_ms - 6000
	check(not inventory.request_inventory_poll(), "a recent listing suppresses another inventory read")
	inventory.model.inventory_ms = poll_ms - 5000
	inventory._ground_ms = poll_ms - 5000
	inventory._asked_ground_ms = poll_ms - 5000
	before_poll = link.sent.size()
	inventory.poll_visible(300000)
	check(link.sent.size() == before_poll, "five idle minutes suspend ground and inventory polls")
	inventory.poll_visible(0)
	check(link.sent.size() == before_poll + 1 and link.sent.back() == "inventory", "after five seconds, the older carried check wins over stale ground")
	frame("MMapper.Char.Command", {"id": "idleinv", "command": "inventory", "status": "pending"})
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [helmet, {"name": "a loaf of bread", "count": 1}]})
	frame("MMapper.Char.Command", {"id": "idleinv", "status": "observed"})
	check(not inventory.request_inventory_poll() and inventory._recovery_commands.is_empty(), "inventory poll is rate limited and starts no container cycle")
	check(inventory.model.contents_of("used|pouch|1") == pouch_cache, "inventory polling preserves equipment container cache")
	inventory.poll_visible(0)
	check(link.sent.size() == before_poll + 2 and link.sent.back() == "examine", "ground gets the next available turn")
	frame("MMapper.Char.Command", {"id": "pollground", "command": "examine", "status": "pending"})
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": []})
	frame("MMapper.Char.Command", {"id": "pollground", "status": "observed"})
	inventory.close()
	before_poll = link.sent.size()
	inventory.open()
	check(link.sent.size() == before_poll and inventory._recovery_commands.is_empty(), "reopening with fresh confirmed listings does not repeat the read")
	inventory.close()
	inventory._ground_ms = -1000000
	inventory.open()
	check(link.sent.slice(before_poll) == ["examine"] and inventory._recovery_commands == ["examine"], "only stale ground is requested on reopen")
	for attempt: int in range(3):
		var interrupted_id: String = "interrupted%d" % attempt
		frame("MMapper.Char.Command", {"id": interrupted_id, "command": "examine", "status": "pending"})
		frame("MMapper.Char.Command", {"id": interrupted_id, "status": "ambiguous"})
		inventory._recovery_retry_ms = 0
		inventory.process_frame_work(0)
	check(link.sent.slice(before_poll) == ["examine", "examine", "examine"] and inventory._automatic_refresh_failed, "three interrupted reads pause ground recovery")
	inventory.close()
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": []})
	inventory.model.inventory_ms = -1000000
	before_poll = link.sent.size()
	inventory.open()
	check(link.sent.slice(before_poll) == ["inventory"] and inventory._recovery_commands == ["inventory"], "only stale carried items are requested on reopen")
	for attempt: int in range(3):
		items.process_frame_work(CharItemsScript.LISTING_WAIT_S)
		inventory._recovery_retry_ms = 0
		inventory.process_frame_work(0)
	check(link.sent.slice(before_poll) == ["inventory", "inventory", "inventory"] and items.carried_given_up(), "missing inventory replies stop after three writes")
	inventory.close()
	inventory.open()
	check(link.sent.size() == before_poll + 4 and link.sent.back() == "inventory" and not items.carried_given_up(), "reopen starts a new bounded read after dropped replies")
	inventory.close()
	items.process_frame_work(CharItemsScript.LISTING_WAIT_S)
	inventory.process_frame_work(0)
	check(link.sent.size() == before_poll + 4, "a dropped window read cannot retry after close")
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [helmet]})
	inventory._asked_inventory_ms = -1000000
	inventory.model.inventory_ms = -1000000
	check(not inventory.request_inventory_poll(), "closing stops inventory polling too")
	window.show()
	inventory.confirmed_mode = false
	check(inventory.request_inventory_poll(), "legacy bridge allows one inventory poll")
	before_poll = link.sent.size()
	check(not inventory.request_inventory_poll() and link.sent.size() == before_poll, "legacy poll cannot flood while waiting for listing")
	frame("MMapper.Char.Inventory", {"owner": "you", "items": []})
	inventory.close()


	# Gifts coalesce and wait for an active query instead of injecting overlapping commands.
	window.show()
	frame("MMapper.Session.State", {"role": "driving", "upstream": "connected", "echo": true, "itemCommands": 6})
	inventory._automatic_refresh_failed = false
	inventory.dispatch("equipment", false)
	frame("MMapper.Char.Command", {"id": "giftread", "command": "equipment", "status": "pending"})
	before_poll = link.sent.size()
	frame("MMapper.Char.Item", {"action": "receive", "item": "a loaf of bread", "other": "Zhuk"})
	frame("MMapper.Char.Item", {"action": "receive", "item": "a metal helmet", "other": "Stolb"})
	inventory.process_frame_work(0)
	items.process_frame_work(CharItemsScript.DOUBT_WAIT_S)
	check(link.sent.size() == before_poll, "gifts do not overlap the active command")
	frame("MMapper.Char.Command", {"id": "giftread", "status": "observed"})
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	check(link.sent.size() == before_poll + 1 and link.sent.back() == "inventory", "gift burst triggers one carried inventory refresh")
	frame("MMapper.Char.Command", {"id": "giftinv", "command": "inventory", "status": "pending"})
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [{"name": "a silvan satchel", "count": 1}, {"name": "a water skin", "count": 1}, {"name": "a glass vial", "count": 1}, {"name": "a metal flask", "count": 1}]})
	frame("MMapper.Char.Command", {"id": "giftinv", "status": "observed"})
	check(not items.carried_doubted and inventory._recovery_commands.is_empty(), "gift refresh does not trigger container scans")
	frame("MMapper.Char.Command", {"id": "typedlook", "command": "look", "status": "pending"})
	frame("MMapper.Char.Item", {"action": "receive", "item": "a loaf of bread"})
	before_poll = link.sent.size()
	inventory.process_frame_work(0)
	items.process_frame_work(CharItemsScript.DOUBT_WAIT_S)
	check(link.sent.size() == before_poll and not inventory.request_ground(), "gift refresh waits for tracked terminal command too")
	frame("MMapper.Char.Command", {"id": "typedlook", "status": "observed"})
	items.process_frame_work(CharItemsScript.ASK_RETRY_S)
	check(link.sent.size() == before_poll + 1 and link.sent.back() == "inventory", "gift refresh follows terminal command outcome")
	frame("MMapper.Char.Command", {"id": "typedgiftinv", "command": "inventory", "status": "pending"})
	frame("MMapper.Char.Inventory", {"owner": "you", "items": [{"name": "a loaf of bread", "count": 1}, {"name": "a silvan satchel", "count": 1}, {"name": "a water skin", "count": 1}, {"name": "a glass vial", "count": 1}, {"name": "a metal flask", "count": 1}]})
	frame("MMapper.Char.Command", {"id": "typedgiftinv", "status": "observed"})
	frame("MMapper.Char.Container", {"keyword": "satchel", "where": "carried", "target": "inventory.satchel", "snapshotId": "satchel1", "items": [helmet]})
	check(inventory.model.contents_of("carried|satchel|1").items.size() == 1, "satchel listing populates its tab")
	window.choose_tab(0, false)
	window.context_for(window.cell_for("inventory", 2))
	check(window.quick_actions.any(func(a: Dictionary) -> bool: return a.get("verb") == "drink"), "skin has Drink action")
	window.context_menu.hide()
	window.open_destinations("pour")
	check(window.destinations.any(func(d: Dictionary) -> bool: return d.label.begins_with("a glass vial")), "pour chooser includes vial")
	check(window.destinations.any(func(d: Dictionary) -> bool: return d.label.begins_with("a metal flask")), "pour chooser includes flask")
	window.destination_dialog.hide()
	var skin_source: Dictionary = window.cell_for("inventory", 2).source()
	var vial_source: Dictionary = window.cell_for("inventory", 3).source()
	check(inventory.pour_liquid({}, skin_source, true) and link.sent.back() == "pour water inventory.skin", "room-water refill uses MUME pour syntax")
	frame("MMapper.Char.Command", {"id": "water", "command": "pour water inventory.skin", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "water", "status": "unknown"})
	inventory._recovery_commands.clear()
	check(inventory.pour_liquid(skin_source, vial_source) and link.sent.back() == "pour inventory.skin inventory.vial", "pour uses two qualified observed vessels")
	inventory.cancel_operation()
	inventory._recovery_commands.clear()
	var stale_vial: Dictionary = vial_source.duplicate(true)
	stale_vial.observed_item.name = "a different vial"
	check(not inventory.pour_liquid(skin_source, stale_vial), "pour rejects a stale destination")
	inventory.close()
	before_poll = link.sent.size()
	frame("MMapper.Char.Item", {"action": "receive", "item": "a loaf of bread"})
	inventory.process_frame_work(0)
	check(link.sent.size() == before_poll, "a closed window asks nothing after a gift")
	items.process_frame_work(CharItemsScript.DOUBT_WAIT_S)
	check(link.sent.slice(before_poll) == ["inventory"], "what is carried is read again with the window closed too: %s" % [link.sent.slice(before_poll)])

	# -- Give mode (FEAT.58): the window titled "Give to <name>", a click on a carried item gives it, coins ask an amount --
	inventory.close()
	inventory._recovery_commands.clear()
	app.room_chars.apply_set([{"id": 10, "name": "a guard", "type": "npc"}, {"id": 11, "name": "Linn", "type": "ally"}])
	frame("MMapper.Char.Inventory", inventory_payload(INVENTORY))
	frame("MMapper.Char.Stat", {"gold": 12, "silver": 0, "copper": 340})
	await settle()
	check(not inventory.enter_give(99), "give mode needs a figure of the room")
	check(inventory.enter_give(11) and window.visible and window.give_mode() and inventory.give_active() == 11,
		"enter_give opens the window in give mode")
	check(window.title.text == "Give to Linn" and window.give_bar.visible, "titled \"Give to Linn\", with its strip: %s" % window.title.text)
	var offered: PackedStringArray = []
	for coin: Node in window.give_coin_buttons.get_children():
		offered.append((coin as Button).text)
	check(offered == PackedStringArray(["Gold (12)", "Copper (340)"]), "the coins carried are offered, none for a kind with none: %s" % [offered])
	# Opening read the equipment and the inventory; a click meanwhile would wait its turn.
	inventory.cancel_operation()
	inventory._recovery_commands.clear()
	window.selected_source.clear()
	var given_before: int = link.sent.size()
	window.select_item(window.cell_for("inventory", 2))
	var word: String = app.room_chars.exact_for(11)
	check(link.sent.size() == given_before + 1 and link.sent.back() == "give wafer %s" % word,
		"a click on a carried item sends give <item> <name>: %s" % [link.sent.slice(given_before)])
	check(window.give_mode() and window.selected_source.is_empty(), "give mode stays on, nothing is picked as an ordinary selection")
	given_before = link.sent.size()
	window.context_for(window.cell_for("inventory", 3))
	window.select_item(window.slot_cell("wielded"))
	check(link.sent.size() == given_before, "a worn item is not given, and a right click opens no menu")
	window.give_coin_buttons.get_node("gold").pressed.emit()
	check(window.give_ask.visible, "a coin kind asks for an amount")
	window.give_amount.text = "0"
	window.commit_coins()
	check(link.sent.size() == given_before and window.give_ask.visible, "no amount, nothing sent")
	inventory.cancel_operation()
	inventory._recovery_commands.clear()
	given_before = link.sent.size()
	window.give_amount.text = "5"
	window.commit_coins()
	check(link.sent.size() == given_before + 1 and link.sent.back() == "give 5 gold %s" % word,
		"coins: give 5 gold <name>: %s" % [link.sent.slice(given_before)])
	check(not window.give_ask.visible, "the amount strip goes after the gift")
	check(DialogStack.top(app.get_tree()) == window, "Escape's top-most dialog is the window in give mode")
	check(DialogStack.close_top(app.get_tree()) and not window.give_mode() and window.title.text == window.TITLE_WORDS and not window.give_bar.visible
		and window.visible, "Escape leaves give mode, the window stays")
	given_before = link.sent.size()
	window.select_item(window.cell_for("inventory", 2))
	check(link.sent.size() == given_before and window.selected_source.get("role") == "inventory", "outside give mode a click only picks")
	check(inventory.enter_give(11) and inventory.give_active() == 11, "give mode again")
	inventory.window.leave_give()
	check(inventory.give_active() == -1, "leaving it by the call (the Give button pressed again)")
	check(inventory.enter_give(11), "and again")
	inventory.close()
	check(not window.give_mode(), "closing the window ends give mode")
	inventory._recovery_commands.clear()

	# -- The link drops --
	app.session_controller.on_link_state("disconnected")
	await settle()
	check(not inventory.model.equipment_known and inventory.model.tabs.is_empty() and not items.equipment_known,
		"nothing observed outlives the link")
	inventory.open()
	await settle()
	check(window.carried_note.text == "Not known yet" and window.slot_cell("wielded").is_empty(), "and the window says so")
	inventory.close()

	await first_open_turns()
	await opening_after_activity()
	await login_reads_both()
	await press_ahead_of_queue()
	await one_inventory_with_the_doubt()
	await press_refused_in_a_fight()
	await press_during_item_work()
	await press_the_session_refuses()

	if failed:
		print("inventory smoke FAILED")
		end_test(1)
	else:
		print("inventory smoke OK")
		end_test(0)

func first_open_turns() -> void:
	app.session_controller.on_link_state("connected")
	frame("MMapper.Session.State", {"game": "playing", "upstream": "connected", "role": "driving", "echo": true, "itemCommands": 8, "quiet": 6})
	await settle()
	var reader: QuietRead = inventory.ctx.session.quiet
	var clock: Array[float] = [1000.0]
	reader.clock = func() -> float: return clock[0]
	reader.set_process(false)
	inventory.set_process(false)
	var collector: Collector = app.get("collector")
	collector.set_process(false)
	collector.settle_ms = 0
	collector.interval_ms = 0
	collector.player_quiet_ms = 0
	reader.gate.clock = reader.clock
	collector.capture.abort()
	frame("MMapper.Char.Inventory", inventory_payload(INVENTORY))
	inventory.model.inventory_ms = -1000000
	check(not inventory.char_items.carried_asked(), "no listing from before is still awaited as the window first opens")
	link.receive("Room.Chars.Set []")
	frame("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "standing", "opponent": null})
	clock[0] += reader.gate.quiet_seconds
	check(reader.gate.read_wait().is_empty(), "the session's gate is open for an automatic read: %s" % reader.gate.read_wait())
	frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": [
		{"index": 0, "name": "a metal helmet", "line": "A metal helmet lies here.", "count": 1}]})
	check(collector.ready_to_speak(), "the background reader may speak while nothing is wanted")

	var from: int = link.packages.size()
	check(reader.ask("examine eldinor", Callable(), AutoCommands.SOURCE_COLLECTOR) == QuietRead.Way.QUIET, "a background examine is out")
	inventory.open()
	check(inventory.window.ground_items.size() == 1, "the Ground tab shows what is already known as the window opens")
	turn(reader, collector, clock)
	frame("MMapper.Char.Equipment", {"owner": "Eldinor the bartender", "items": []})
	check(not inventory.model.equipment_known, "a person's equipment is not taken for your own while yours is asked")
	turn(reader, collector, clock)
	check(quiet_texts(from) == ["examine eldinor", "equipment", "inventory"],
		"the window's reads take the next two turns: %s" % [quiet_texts(from)])
	turn(reader, collector, clock)
	turn(reader, collector, clock)
	check(quiet_texts(from).slice(0, 3) == ["examine eldinor", "equipment", "inventory"] and "examine bulletin" in quiet_texts(from),
		"the background examine goes once the window has what it asked for: %s" % [quiet_texts(from)])
	inventory.close()

	frame("MMapper.Map.Position", {"serverId": 2, "name": "A Narrow Street"})
	clock[0] += reader.gate.quiet_seconds
	inventory.model.equipment_known = false
	inventory.model.inventory_ms = -1000000
	from = link.packages.size()
	reader.ask("examine eldinor", Callable(), AutoCommands.SOURCE_COLLECTOR)
	inventory.open()
	for step: int in 4:
		turn(reader, collector, clock)
	check(quiet_texts(from) == ["equipment", "inventory", inventory.room_query(), "examine eldinor"],
		"a stale Ground follows in the same run of turns, each read once: %s" % [quiet_texts(from)])
	inventory.close()

	inventory.model.equipment_known = false
	inventory.open()
	reader.stop()
	frame("MMapper.Session.State", {"game": "playing", "upstream": "connected", "role": "driving", "echo": true, "itemCommands": 8, "quiet": 6})
	for attempt: int in 3:
		inventory.equipment_reply({"id": "", "text": "equipment", "status": "refused", "reason": "held back",
			"complete": false, "local": true}, 0, inventory.refresh_round)
	check(not inventory.window.status.text.begins_with("Refresh paused"),
		"a read that never left is not counted as a failed one: %s" % inventory.window.status.text)
	await create_timer(inventory.ASK_GAP_MS / 1000.0 + 0.2).timeout
	from = link.packages.size()
	inventory.process_frame_work(0)
	check(quiet_texts(from) == ["equipment"], "and it is asked again after the gap: %s" % [quiet_texts(from)])
	inventory.close()
	reader.stop()

func opening_case(reader: QuietRead, clock: Array[float], room: int) -> void:
	inventory.close()
	reader.stop()
	app.session_controller.on_link_state("disconnected")
	app.session_controller.on_link_state("connected")
	var collector: Collector = app.get("collector")
	collector.capture.abort()
	frame("MMapper.Session.State", {"game": "playing", "upstream": "connected", "role": "driving", "echo": true, "itemCommands": 8, "quiet": 6})
	await settle()
	link.receive("Room.Chars.Set []")
	frame("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "standing", "opponent": null})
	frame("Room.Info", {"id": room, "name": "A Narrow Street"})
	clock[0] += reader.gate.quiet_seconds
	check(reader.gate.read_wait().is_empty(), "the gate is open before the case starts")

func opens_at_once(reader: QuietRead, collector: Collector, clock: Array[float], after: String) -> void:
	check(not reader.gate.read_wait().is_empty(), "an automatic read is held after " + after)
	var from: int = link.packages.size()
	inventory.open()
	check(quiet_texts(from) == ["equipment"], "equipment goes at once after %s: %s" % [after, quiet_texts(from)])
	turn(reader, collector, clock)
	turn(reader, collector, clock)
	check(quiet_texts(from) == ["equipment", "inventory", inventory.room_query()],
		"the opening's reads follow after %s: %s" % [after, quiet_texts(from)])
	turn(reader, collector, clock)

func opens_held(why: String) -> void:
	var from: int = link.packages.size()
	inventory.open()
	inventory.process_frame_work(0)
	check(quiet_texts(from).is_empty(), "nothing goes %s: %s" % [why, quiet_texts(from)])

func opening_after_activity() -> void:
	var reader: QuietRead = inventory.ctx.session.quiet
	var clock: Array[float] = [5000.0]
	reader.clock = func() -> float: return clock[0]
	reader.gate.clock = reader.clock
	reader.set_process(false)
	inventory.set_process(false)
	var collector: Collector = app.get("collector")
	collector.set_process(false)

	await opening_case(reader, clock, 11)
	frame("MMapper.Input.Echo", {"source": "telnet", "text": "score"})
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	opens_at_once(reader, collector, clock, "a typed command")
	var later: int = link.packages.size()
	frame("MMapper.Input.Echo", {"source": "telnet", "text": "score"})
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	inventory.read_again(inventory.room_query(), "No answer came.")
	await create_timer(inventory.ASK_GAP_MS / 1000.0 + 0.2).timeout
	inventory.process_frame_work(0)
	check(quiet_texts(later).is_empty(), "a later refresh keeps the quiet seconds: %s" % [quiet_texts(later)])

	await opening_case(reader, clock, 12)
	frame("Room.Info", {"id": 13, "name": "A Wide Street"})
	opens_at_once(reader, collector, clock, "a room change")

	await opening_case(reader, clock, 14)
	frame("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "fighting", "opponent": "an orc"})
	opens_at_once(reader, collector, clock, "a blow in a fight")

	await opening_case(reader, clock, 18)
	frame("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "fighting", "opponent": "an orc"})
	inventory.window.visible = true
	inventory.model.inventory_ms = -1000000
	var polled: int = link.packages.size()
	inventory.poll_visible(0)
	inventory.request_fresh()
	inventory.process_frame_work(0)
	check(quiet_texts(polled).is_empty(), "in a fight a poll sends nothing: %s" % [quiet_texts(polled)])
	frame("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "standing", "opponent": null})
	clock[0] += reader.gate.quiet_seconds
	inventory.poll_visible(0)
	check(not quiet_texts(polled).is_empty(), "the same poll goes once the fight is over")

	await opening_case(reader, clock, 15)
	frame("MMapper.Input.Echo", {"source": "telnet", "text": "score"})
	clock[0] += reader.gate.quiet_seconds
	opens_at_once(reader, collector, clock, "a command with no answer yet")
	collector.capture.output_received("* HP:Fine> ", "mud", true)

	await opening_case(reader, clock, 16)
	frame("MMapper.Question.State", {"open": true, "id": 1, "text": "Are you sure?", "choices": ["yes", "no"]})
	opens_held("while a question is open")
	frame("MMapper.Question.State", {"open": false, "id": 1})

	await opening_case(reader, clock, 17)
	frame("Char.Vitals", {"waiting": true})
	opens_at_once(reader, collector, clock, "the start of a delayed action")
	frame("Char.Vitals", {"waiting": false})

	await selected_tab_at_once(reader, clock)
	await presses_within_the_quiet_seconds(reader, collector, clock)

	await opening_case(reader, clock, 18)
	frame("MMapper.Char.Equipment", equipment_payload())
	var bag: Dictionary = backpack_payload()
	bag["complete"] = false
	frame("MMapper.Char.Container", bag)
	var held: int = inventory.model.contents_of("used|backpack|1").get("items", []).size()
	check(held > 0 and inventory.model.contents_unsure("used|backpack|1"), "the backpack is known and unsure")
	frame("Room.Info", {"id": 19, "name": "A Wide Street"})
	var from: int = link.packages.size()
	inventory.open()
	inventory.process_frame_work(0)
	check(inventory.model.contents_of("used|backpack|1").get("items", []).size() == held,
		"the unsure backpack keeps showing what is known while the opening waits")
	turn(reader, collector, clock)
	turn(reader, collector, clock)
	check(quiet_texts(from) == ["inventory", inventory.room_query()],
		"the Ground is asked at once, ahead of the look into the backpack: %s" % [quiet_texts(from)])
	check(inventory.model.contents_of("used|backpack|1").get("items", []).size() == held,
		"and the backpack is still shown")
	clock[0] += reader.gate.quiet_seconds
	for step: int in 4:
		if str(reader.out.get("text", "")).begins_with("examine "):
			break
		await create_timer(inventory.ASK_GAP_MS / 1000.0 + 0.2).timeout
		turn(reader, collector, clock)
	check(str(reader.out.get("text", "")).begins_with("examine "), "the backpack is looked into: %s" % [reader.out.get("text", "")])
	check(inventory.model.contents_of("used|backpack|1").get("items", []).size() == held,
		"and what is known stays while that look is out")
	inventory.close()
	reader.stop()

func selected_tab_at_once(reader: QuietRead, clock: Array[float]) -> void:
	await opening_case(reader, clock, 20)
	inventory.open()
	for step: int in 3:
		answer_out(reader, clock)
	frame("MMapper.Char.Inventory", inventory_payload([["a small sack", null]]))
	frame("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "fighting", "opponent": "an orc"})
	frame("MMapper.Input.Echo", {"source": "telnet", "text": "score"})
	var from: int = link.packages.size()
	inventory.window.choose_tab(inventory.window.tab_ids().find("carried|sack|1"), true)
	var asked: Array = quiet_texts(from)
	check(asked.size() == 1 and str(asked[0]).begins_with("examine "),
		"a selected container with unknown contents is looked into at once, in a fight: %s" % [asked])
	check(link.packages.slice(from).all(func(one: Array) -> bool:
		return one[0] != Protocol.MMAPPER_INPUT_QUIET or not one[1].has("auto")), "and as the player's own read")
	inventory.process_frame_work(0)
	check(inventory.operations.active, "and the fight does not cancel it")
	inventory.cancel_operation()

func presses_within_the_quiet_seconds(reader: QuietRead, collector: Collector, clock: Array[float]) -> void:
	await opening_case(reader, clock, 21)
	inventory.open()
	for step: int in 3:
		answer_out(reader, clock)
	frame("MMapper.Char.Inventory", inventory_payload([["a metal helmet", null], ["a loaf of bread", null],
		["a water skin", null], ["a glass vial", null]]))
	inventory.window.choose_tab(0, false)
	frame("MMapper.Input.Echo", {"source": "telnet", "text": "score"})
	collector.capture.output_received("* HP:Fine> ", "mud", true)
	check(not reader.gate.read_wait().is_empty(), "within the quiet seconds of a typed command")
	var helmet_source: Dictionary = inventory.window.cell_for("inventory", 0).source()
	var bread_source: Dictionary = inventory.window.cell_for("inventory", 1).source()
	check(inventory.use_item(helmet_source) and link.sent.back() == "use inventory.helmet", "Use goes at once")
	frame("MMapper.Char.Command", {"id": "quickuse", "command": "use inventory.helmet", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "quickuse", "status": "observed"})
	check(inventory.item_action("eat", bread_source) and link.sent.back() == "eat inventory.bread", "an item action goes at once")
	frame("MMapper.Char.Command", {"id": "quickeat", "command": "eat inventory.bread", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "quickeat", "status": "observed"})
	var carried: Array = inventory.model.inventory.map(func(one: Dictionary) -> String: return str(one.name))
	var skin_source: Dictionary = inventory.window.cell_for("inventory", carried.find("a water skin")).source()
	var vial_source: Dictionary = inventory.window.cell_for("inventory", carried.find("a glass vial")).source()
	check(inventory.pour_liquid(skin_source, vial_source) and link.sent.back() == "pour inventory.skin inventory.vial",
		"pouring goes at once")
	inventory.cancel_operation()

func quiet_texts(from: int) -> Array:
	return link.packages.slice(from).filter(func(one: Array) -> bool: return one[0] == Protocol.MMAPPER_INPUT_QUIET).map(
		func(one: Array) -> String: return str(one[1].text))

func turn(reader: QuietRead, collector: Collector, clock: Array[float]) -> void:
	answer_out(reader, clock)
	if collector.ready_to_speak():
		reader.ask("examine bulletin", Callable(), AutoCommands.SOURCE_COLLECTOR)
	reader.tick()
	inventory.process_frame_work(0)

func answer_out(reader: QuietRead, clock: Array[float]) -> void:
	var id: String = str(reader.out.get("id", ""))
	var text: String = str(reader.out.get("text", ""))
	if text == "equipment":
		frame("MMapper.Char.Equipment", equipment_payload())
	elif text == "inventory":
		frame("MMapper.Char.Inventory", inventory_payload(INVENTORY))
	elif text == inventory.room_query():
		frame("MMapper.Room.Contents", {"serverId": 1, "seen": true, "objects": []})
	if not id.is_empty():
		frame("MMapper.Input.Reply", {"id": id, "text": text, "status": "done", "reason": "", "lines": [], "paged": false, "complete": true})
	inventory.process_frame_work(0)
	clock[0] += QuietRead.SETTLE_SECONDS
	reader.tick()
	inventory.process_frame_work(0)

func held_clock() -> Array[float]:
	var items: CharItemsScript = inventory.char_items
	var reader: QuietRead = inventory.ctx.session.quiet
	var clock: Array[float] = [9000.0]
	reader.clock = func() -> float: return clock[0]
	reader.gate.clock = reader.clock
	reader.set_process(false)
	inventory.set_process(false)
	items.set_process(false)
	return clock

func answer_all(reader: QuietRead, clock: Array[float]) -> void:
	clock[0] += QuietRead.SETTLE_SECONDS
	reader.tick()
	for step: int in 8:
		answer_out(reader, clock)

func reply_out(reader: QuietRead) -> void:
	var text: String = str(reader.out.get("text", ""))
	if text == "equipment":
		frame("MMapper.Char.Equipment", equipment_payload())
	elif text == "inventory":
		frame("MMapper.Char.Inventory", inventory_payload(INVENTORY))
	frame("MMapper.Input.Reply", {"id": str(reader.out.get("id", "")), "text": text, "status": "done", "reason": "", "lines": [], "paged": false, "complete": true})

func login_reads_both() -> void:
	var items: CharItemsScript = inventory.char_items
	var reader: QuietRead = inventory.ctx.session.quiet
	var clock: Array[float] = held_clock()
	inventory.close()
	frame("MMapper.Session.State", {"game": "menu", "upstream": "connected", "role": "driving", "echo": true, "itemCommands": 8, "quiet": 6})
	items.forget()
	var from: int = link.packages.size()
	await opening_case(reader, clock, 30)
	for step: int in 8:
		clock[0] += reader.gate.quiet_seconds
		reader.tick()
		answer_out(reader, clock)
	var asked: Array = quiet_texts(from)
	check(asked.count("equipment") == 1 and asked.count("inventory") == 1, "after login both are asked once: %s" % [asked])
	check(items.equipment_known and items.inventory_known, "and both are known")
	inventory.open()
	check(not inventory.window.slot_cell("wielded").is_empty(), "an opening shows the equipment in the same frame")
	answer_all(reader, clock)

func press_ahead_of_queue() -> void:
	var reader: QuietRead = inventory.ctx.session.quiet
	var clock: Array[float] = held_clock()
	await opening_case(reader, clock, 31)
	for named: String in ["a", "b", "c", "d"]:
		reader.ask("examine " + named, Callable(), AutoCommands.SOURCE_COLLECTOR)
	check(str(reader.out.get("text", "")) == "examine a" and reader.queue.size() == 3, "a collector read is out and three wait")
	inventory.open()
	var waiting: Array = reader.queue.map(func(one: Dictionary) -> String: return str(one.text))
	check(waiting == ["equipment", "inventory", inventory.room_query(), "examine b", "examine c", "examine d"],
		"the press asks all three at once, ahead of the automatic reads: %s" % [waiting])
	reply_out(reader)
	reader.tick()
	check(str(reader.out.get("text", "")) == "equipment", "the pressed read follows with no settle: %s" % [reader.out.get("text", "")])
	reply_out(reader)
	reader.tick()
	check(str(reader.out.get("text", "")) == "inventory", "and the next one too: %s" % [reader.out.get("text", "")])
	answer_all(reader, clock)

func one_inventory_with_the_doubt() -> void:
	var reader: QuietRead = inventory.ctx.session.quiet
	var items: CharItemsScript = inventory.char_items
	var clock: Array[float] = held_clock()
	await opening_case(reader, clock, 32)
	answer_all(reader, clock)
	reader.ask("examine a", Callable(), AutoCommands.SOURCE_COLLECTOR)
	var from: int = link.packages.size()
	items.doubt_carried()
	items.process_frame_work(100.0)
	inventory.open()
	answer_all(reader, clock)
	var asked: Array = quiet_texts(from)
	check(asked.count("inventory") == 1, "the doubt and the press send one inventory: %s" % [asked])

func press_refused_in_a_fight() -> void:
	var reader: QuietRead = inventory.ctx.session.quiet
	var clock: Array[float] = held_clock()
	await opening_case(reader, clock, 33)
	frame("Char.Vitals", {"hp": 90, "maxhp": 100, "position": "fighting", "opponent": "an orc"})
	var from: int = link.packages.size()
	inventory.open()
	check(quiet_texts(from) == ["equipment"], "a press in a fight asks: %s" % [quiet_texts(from)])
	for attempt: int in 6:
		refuse_out(reader, "fight")
		reader.tick()
		check(quiet_texts(from).size() == attempt + 1, "no send before the settle: %s" % [quiet_texts(from)])
		clock[0] += QuietRead.SETTLE_SECONDS
		reader.tick()
		inventory.process_frame_work(0)
		check(quiet_texts(from).size() == attempt + 2 and quiet_texts(from).count("equipment") == attempt + 2,
			"and the pressed read alone goes again: %s" % [quiet_texts(from)])
	answer_all(reader, clock)
	var asked: Array = quiet_texts(from)
	check("inventory" in asked and inventory.room_query() in asked, "once answered the other reads follow: %s" % [asked])
	check(not inventory.window.slot_cell("wielded").is_empty(), "and the window shows the equipment")

	await opening_case(reader, clock, 34)
	inventory.open()
	refuse_out(reader, "busy")
	inventory.close()
	var closed: int = link.packages.size()
	clock[0] += QuietRead.SETTLE_SECONDS
	reader.tick()
	check("equipment" not in quiet_texts(closed), "a closed window ends the press: %s" % [quiet_texts(closed)])

func press_during_item_work() -> void:
	var reader: QuietRead = inventory.ctx.session.quiet
	var clock: Array[float] = held_clock()
	await opening_case(reader, clock, 35)
	check(inventory.perform("eat inventory.bread") and inventory.operations.active, "an item operation is active")
	var from: int = link.packages.size()
	inventory.open()
	inventory.process_frame_work(0)
	check(quiet_texts(from).is_empty(), "the press waits for the operation: %s" % [quiet_texts(from)])
	frame("MMapper.Char.Command", {"id": "pressed-eat", "command": "eat inventory.bread", "status": "pending"})
	frame("MMapper.Char.Command", {"id": "pressed-eat", "status": "observed"})
	check("equipment" in quiet_texts(from), "and goes in the frame it ends: %s" % [quiet_texts(from)])
	answer_all(reader, clock)
	var asked: Array = quiet_texts(from)
	check("inventory" in asked and inventory.room_query() in asked, "with the other two behind it: %s" % [asked])

	await opening_case(reader, clock, 36)
	frame("MMapper.Char.Command", {"id": "typed-eat", "command": "eat bread", "action": "eat", "status": "pending"})
	from = link.packages.size()
	inventory.open()
	inventory.process_frame_work(0)
	check(quiet_texts(from).is_empty(), "the press waits for a typed item command: %s" % [quiet_texts(from)])
	frame("MMapper.Char.Command", {"id": "typed-eat", "action": "eat", "status": "observed"})
	check("equipment" in quiet_texts(from), "and goes in the frame it ends: %s" % [quiet_texts(from)])
	answer_all(reader, clock)

func press_the_session_refuses() -> void:
	var reader: QuietRead = inventory.ctx.session.quiet
	var clock: Array[float] = held_clock()
	await opening_case(reader, clock, 37)
	frame("MMapper.Question.State", {"open": true, "id": 2, "text": "Do you want to buy it for 10 silver coins?",
		"choices": ["yes", "no"]})
	opens_held("while a trade question is open")
	frame("MMapper.Question.State", {"open": false, "id": 2})

	await opening_case(reader, clock, 38)
	link.driving = false
	opens_held("while another client drives")
	link.driving = true

func refuse_out(reader: QuietRead, reason: String) -> void:
	frame("MMapper.Input.Reply", {"id": str(reader.out.get("id", "")), "text": str(reader.out.get("text", "")),
		"status": "refused", "reason": reason, "lines": [], "paged": false, "complete": false})
