# tier: fast
extends "res://tests/test_support.gd"

# The Equipment doll (FEAT.25 step 2), headless and without a map: the inventory window with a stand-in controller
# that records what it would send. Every worn thing must stand in its cell at its body part; the Hands must follow the
# rules (CONTEXT.md "Hand"): a weapon in the right Hand, both Hands for a two-handed wield, a shield on the left
# Hand, a buckler at the shoulder taking no Hand, a held thing or a light in a free Hand and never in a third; a drop
# must turn into the command it means (`wield X`, `wield X 2` on the target spanning both Hands, offered only for a
# weapon known to allow both modes; `wear X shield`, `hold X`); the doll's figure is drawn at one height for every
# race; the window is a tab of the one sheet, which never stands over the room info panel; and in the room info
# panel whoever fights the player stands at the top, red, and pulses at a hit.
#
#   ./run.sh --headless --script tests/equipment_doll_smoke.gd

const View = preload("res://src/runtime/hud/inventory_window.gd")
const InventoryScript = preload("res://src/runtime/hud/inventory.gd")
const AvatarCatalogueScript = preload("res://src/runtime/profile/avatar_catalogue.gd")

## Answers the window as the inventory feature would, drives, and records the commands.
class Recorder extends RefCounted:
	var sent: Array[String] = []
	var confirmed_mode: bool = false
	func driving() -> bool:
		return true
	func perform(command: String, _source: Dictionary = {}, _target: Dictionary = {}) -> bool:
		sent.append(command)
		return true
	func look_in(_tab: String, _source: String = "") -> bool:
		return false

var view: View
var recorder := Recorder.new()
var failures: int = 0

func check(ok: bool, message: String) -> void:
	checks_run += 1
	if not ok:
		failures += 1
		push_error(message)

static func worn(name: String, slot: String, label: String, condition: Variant = null, two: bool = false) -> Dictionary:
	var item := {"name": name, "count": 1, "condition": condition, "flags": PackedStringArray(), "text": name,
		"slot": slot, "label": label}
	if two:
		item["twoHanded"] = true
	return item

static func carried(name: String) -> Dictionary:
	return {"name": name, "count": 1, "condition": null, "flags": PackedStringArray(), "text": name}

func full_set() -> Array:
	return [
		worn("an engraved broadsword", "wielded", "wielded", "flawless"),
		worn("a defiled dwarven shield", "shield", "worn as shield", "worn out"),
		worn("a white chain mail coif", "head", "worn on head", "flawless"),
		worn("a shining breastplate", "body", "worn on body", "satisfactory"),
		worn("a fine grey cloak", "about", "worn about body"),
		worn("a shining pair of vambraces", "arms", "worn on arms", "flawless"),
		worn("a fine pair of metal gauntlets", "hands", "worn on hands"),
		worn("a shining pair of greaves", "legs", "worn on legs", "flawless"),
		worn("a fine pair of metal boots", "feet", "worn on feet"),
		worn("an old length of iron chain", "neck", "worn around neck"),
		worn("a dark stone", "neck", "worn around neck"),
		worn("a keyring", "wrist", "worn on wrist"),
		worn("a fine silver bracelet", "wrist", "worn on wrist"),
		worn("a ruby ring", "finger", "worn on finger"),
		worn("a diamond ring", "finger", "worn on finger"),
		worn("a leather backpack", "back", "worn on back"),
		worn("a quiver", "across_back", "worn across back"),
		worn("a gleaming belt", "belt", "worn as belt"),
		worn("a gem-inlaid knife", "belt", "worn on belt"),
		worn("a fragrant-smelling bag", "belt", "worn on belt"),
		worn("a sable pouch", "belt", "worn on belt"),
		worn("a water skin", "belt", "worn on belt"),
		worn("a small pouch", "belt", "worn on belt"),
	]

func named(cell: Control) -> String:
	return str(cell.item.get("name", "")) if cell != null else "<no cell>"

## What dropping the carried item at `index` on `cell` sends.
func drop_on(index: int, cell: Control) -> String:
	var before: int = recorder.sent.size()
	var data: Dictionary = view.cell_for("inventory", index).source()
	data["kind"] = "mume_item"
	if not cell._can_drop_data(Vector2.ZERO, data):
		return ""
	cell._drop_data(Vector2.ZERO, data)
	return recorder.sent[before] if recorder.sent.size() > before else ""

func show(items: Array) -> void:
	view.model.set_equipment(items)
	view.refresh_equipment()

func run() -> void:
	# First, on a fresh tree: the state the game was in (FIX.818).
	await layout_loop()
	view = View.new()
	view.controller = recorder
	view.size = Vector2(1100, 640)
	root.add_child(view)
	view.visible = true
	var doll: EquipmentDoll = view.doll
	await process_frame
	await process_frame

	# -- The slots stand at their body parts --
	show(full_set())
	for pair: Array in [["head", 0, "a white chain mail coif"], ["body", 0, "a shining breastplate"],
			["about", 0, "a fine grey cloak"], ["arms", 0, "a shining pair of vambraces"],
			["hands", 0, "a fine pair of metal gauntlets"], ["legs", 0, "a shining pair of greaves"],
			["feet", 0, "a fine pair of metal boots"], ["neck", 1, "a dark stone"], ["wrist", 0, "a keyring"],
			["finger", 1, "a diamond ring"], ["back", 0, "a leather backpack"], ["across_back", 0, "a quiver"],
			["waist", 0, "a gleaming belt"], ["belt", 4, "a small pouch"]]:
		check(named(doll.cell(str(pair[0]), int(pair[1]))) == pair[2], "%s %d holds %s, not %s" % [pair[0], pair[1], pair[2], named(doll.cell(str(pair[0]), int(pair[1])))])
	check(named(doll.hand("right")) == "an engraved broadsword" and named(doll.hand("left")) == "a defiled dwarven shield",
		"a one-handed weapon in the right Hand, the shield on the left")
	check(doll.cell("buckler", 0).is_empty() and not bool(doll.arrangement.two_handed), "no buckler, no two-handed wield")
	check(doll.hand("right").mark == "R" and doll.hand("left").mark == "L", "the Hands are marked by the character's right and left")
	check(not view.other_row.visible, "everything worn has a cell")
	# The largest: the Hands; then the shield's Hand, the helmet, body armour, vambraces and greaves; the rest smaller.
	for slot: String in ["head", "body", "arms", "legs"]:
		check(doll.cell(slot).size.x < doll.hand("right").size.y and doll.cell(slot).size.x > doll.cell("feet").size.x, "%s is large, smaller than a Hand" % slot)
	for slot: String in ["neck", "finger", "wrist"]:
		check(doll.cell(slot).size.x < doll.cell("feet").size.x, "%s is small" % slot)
	check(no_overlaps(doll), "no two cells overlap")
	# A sheet taller than the doll is wide gives the doll more of the width (the user: "space below the doll").
	var short_width: float = doll.size.x
	view.size = Vector2(1100, 980)
	for i: int in range(6):
		await process_frame
	check(doll.size.x > short_width + 40.0, "a taller window gives the doll more width: %.0f to %.0f" % [short_width, doll.size.x])
	check(absf(doll.size.x / doll.size.y - EquipmentDoll.DESIGN.x / EquipmentDoll.DESIGN.y) < 0.08 or view._info_side.size.x <= view._info_side.get_combined_minimum_size().x + 2.0,
		"as wide as its height can use, or the list at its least: doll %s, list %.0f" % [doll.size, view._info_side.size.x])
	check(no_overlaps(doll), "and still no two cells overlap")
	view.size = Vector2(1100, 640)
	for i: int in range(6):
		await process_frame
	# The user's look (2026-10-16): one column down the middle, the helm the highest and larger than the breastplate;
	# cloak and buckler level; quiver left, backpack right at one height; the Hands twice as tall as wide.
	var middle: float = doll.cell("head").get_rect().get_center().x
	for slot: String in ["body", "waist", "legs", "feet"]:
		check(is_equal_approx(doll.cell(slot).get_rect().get_center().x, middle), "%s stands in the middle column under the helm" % slot)
	var order: Array = ["head", "body", "waist", "legs", "feet"].map(func(slot: String) -> float: return doll.cell(slot).position.y)
	check(order[0] < order[1] and order[1] < order[2] and order[2] < order[3] and order[3] < order[4],
		"helm, breastplate, belt, greaves, boots from the top down")
	for cell: Control in doll.cells:
		check(cell == doll.cell("head") or cell.position.y > doll.cell("head").position.y, "the helm is the highest: %s" % cell.name)
	check(doll.cell("body").size.x > doll.cell("head").size.x and doll.cell("head").size.x > doll.cell("legs").size.x,
		"the breastplate the largest of the column, then the helm")
	check(is_equal_approx(doll.cell("about").get_rect().get_center().y, doll.cell("buckler").get_rect().get_center().y), "cloak and buckler level")
	var quiver: Rect2 = doll.cell("across_back").get_rect()
	var pack: Rect2 = doll.cell("back").get_rect()
	check(quiver.get_center().x < middle and pack.get_center().x > middle and is_equal_approx(quiver.get_center().y, pack.get_center().y),
		"the quiver on the left, the backpack on the right, at one height")
	check(is_equal_approx(doll.hand("right").size.y, doll.hand("right").size.x * EquipmentDoll.HAND_TALL), "a Hand twice as tall as wide")
	check(doll.cell("head").condition_dot and doll.cell("head").item.condition == "flawless" and doll.cell("feet").item.condition == null,
		"conditions as MUME gave them")
	var hero: float = minf(minf(doll.cell("head").size.x, doll.cell("body").size.x), minf(doll.cell("legs").size.x, doll.hand("right").size.x))
	var accessory: float = maxf(maxf(doll.cell("wrist").size.x, doll.cell("finger").size.x), maxf(doll.cell("neck").size.x, doll.cell("hands").size.x))
	check(hero >= accessory * 1.3, "the hero slots are visibly larger than the accessories")
	show([])
	var outlined: int = 0
	for cell: Control in doll.cells:
		if cell.is_empty() and (cell.outline_texture != null or not cell.outline_glyph.is_empty()):
			outlined += 1
	check(outlined == doll.cells.size(), "every empty slot has a faint outline of what goes there (%d of %d)" % [outlined, doll.cells.size()])

	# -- The Hands --
	show([worn("a steel claymore", "wielded", "wielded two-handed", "flawless", true),
		worn("a small metal buckler", "shield", "worn on forearm")])
	check(named(doll.hand("right")) == "a steel claymore" and named(doll.hand("left")) == "a steel claymore"
		and doll.hand("left").shared and bool(doll.arrangement.two_handed), "a two-handed wield fills both Hands, as one weapon")
	check(named(doll.cell("buckler")) == "a small metal buckler", "a buckler is at the shoulder and takes no Hand")
	check(doll.hand("right").upright == doll.hand("left").upright, "both Hands draw the weapon the same way up")
	check(is_equal_approx(doll.upright_angle(diagonal(true)), PI / 4.0) and is_equal_approx(doll.upright_angle(diagonal(false)), -PI / 4.0)
		and doll.upright_angle(null) == 0.0, "a long weapon's picture is turned upright in its tall Hand, either diagonal")
	show([worn("an engraved broadsword", "wielded", "wielded"), worn("a round targe", "shield", "worn as shield")])
	check(named(doll.cell("buckler")) == "a round targe" and doll.hand("left").is_empty(), "a buckler told by its name")
	show([worn("an engraved broadsword", "wielded", "wielded"), worn("a bright torch", "held", "held")])
	check(named(doll.hand("left")) == "a bright torch", "a held light takes the free Hand")
	show([worn("an engraved broadsword", "wielded", "wielded"), worn("a defiled dwarven shield", "shield", "worn as shield"),
		worn("a bright torch", "held", "held"), worn("a wooden pipe", "held", "held")])
	check(doll.arrangement.other.size() == 2 and view.other_row.visible, "a held thing with both Hands full is beside the doll, never a third hand")
	show([worn("a lantern", "light", "used as light")])
	check(named(doll.hand("right")) == "a lantern" and view.slot_cell("light") == doll.hand("right"), "a light in a Hand")
	check(EquipmentDoll.buckler_named({"name": "a black shield", "label": "worn on forearm"}, null)
		and not EquipmentDoll.buckler_named({"name": "a black shield", "label": "worn as shield"}, null), "the forearm label is a buckler")

	# -- The commands --
	show([])
	view.model.set_inventory([carried("a long sword"), carried("a bright torch"), carried("a round shield"),
		carried("a small buckler"), carried("a steel claymore"), carried("a dagger")])
	view.refresh()
	check(drop_on(0, doll.hand("right")) == "wield sword", "a weapon on one Hand: wield sword")
	check(drop_on(0, doll.hand("left")) == "wield sword", "on the other Hand too (MUME decides)")
	check(drop_on(1, doll.hand("left")) == "hold torch", "a light on a Hand: hold torch")
	check(drop_on(2, doll.hand("left")) == "wear shield shield", "a shield on the left Hand: wear shield shield")
	check(drop_on(3, doll.cell("buckler")) == "wear buckler shield", "a buckler at the shoulder: wear buckler shield")
	check(drop_on(4, doll.both_target) == "wield claymore 2", "the target over both Hands: wield claymore 2")
	# FIX.820: a drop on the figure itself, between the cells, goes to the cell the item is made for; a thing no
	# slot is known for is not taken there (the player drops it on a cell); the doll's own item onto it is no move.
	check(drop_on(0, doll) == "wield sword", "a sword onto the figure: wield sword")
	check(drop_on(1, doll) == "hold torch", "a torch onto the figure: hold torch")
	view.model.set_inventory(view.model.inventory + [carried("a fine grey cloak"), carried("a strange lump")])
	view.refresh()
	check(drop_on(6, doll) == "wear cloak about", "a cloak onto the figure: wear cloak about")
	check(drop_on(7, doll).is_empty(), "a thing no slot is known for: the figure takes no drop")
	view.model.set_inventory(view.model.inventory.slice(0, 6))
	view.refresh()
	# A drag lights only the slots the item is made for; every slot still takes the drop (the user, 2026-10-16).
	var before_cloak: Array = view.model.inventory.duplicate(true)
	view.model.set_inventory(before_cloak + [carried("a fine grey cloak")])
	view.refresh()
	var cloak: Dictionary = view.cell_for("inventory", view.model.inventory.size() - 1).source()
	cloak["kind"] = "mume_item"
	var lit: Array[String] = []
	for cell: Control in doll.cells:
		if view.can_drop(cell, cloak) and view.hints(cell, cloak):
			lit.append(str(cell.name))
	check(lit == ["Slot_about_0"], "a cloak lights the cloak's slot alone: %s" % str(lit))
	check(view.can_drop(doll.cell("head"), cloak), "but the helm's slot still takes it, for MUME to answer")
	var sword: Dictionary = view.cell_for("inventory", 0).source()
	sword["kind"] = "mume_item"
	check(view.hints(doll.hand("right"), sword) and view.hints(doll.hand("left"), sword) and not view.hints(doll.cell("head"), sword),
		"a sword lights the Hands")
	var buckler: Dictionary = view.cell_for("inventory", 3).source()
	buckler["kind"] = "mume_item"
	check(view.hints(doll.cell("buckler"), buckler) and not view.hints(doll.hand("left"), buckler), "a buckler lights the shoulder")
	view.model.set_inventory(before_cloak)
	view.refresh()
	var claymore: Dictionary = view.cell_for("inventory", 4).source()
	claymore["kind"] = "mume_item"
	var dagger: Dictionary = view.cell_for("inventory", 5).source()
	dagger["kind"] = "mume_item"
	doll.offer_both_hands(dagger)
	check(not doll.both_target.visible, "no both-Hands target for a weapon of one mode")
	doll.offer_both_hands(claymore)
	check(doll.both_target.visible, "the both-Hands target for a weapon known to allow both modes")
	doll.offer_both_hands(null)
	check(EquipmentDoll.allows_both_modes("a steel claymore", view.stats()) and not EquipmentDoll.allows_both_modes("a dagger", view.stats())
		and not EquipmentDoll.allows_both_modes("a long sword", view.stats()), "both modes only where it is known")
	view.select_item(view.cell_for("inventory", 4))
	view.show_actions_menu()
	check(menu_has("Wield two-handed"), "the menu offers Wield two-handed for the claymore")
	view.context_menu.hide()
	view.select_item(view.cell_for("inventory", 5))
	view.show_actions_menu()
	check(not menu_has("Wield two-handed") and menu_has("Wield"), "and not for the dagger")
	view.context_menu.hide()
	var model: View.Model = view.model
	model.set_equipment([])
	model.apply_event({"action": "wield", "item": "a steel claymore", "place": "two-handed", "slot": "wielded",
		"text": "You wield a steel claymore as two-handed weapon."})
	view.refresh()
	check(bool(model.equipment.back().get("twoHanded", false)) and doll.hand("left").shared, "MUME's two-handed wield fills both Hands at once")

	# -- View only (FEAT.33) --
	var other := EquipmentDoll.new()
	other.attach(null, true)
	root.add_child(other)
	other.show_items(full_set())
	check(other.hand("right").role == "view" and other.hand("right")._get_drag_data(Vector2.ZERO) == null
		and not other.hand("left")._can_drop_data(Vector2.ZERO, claymore), "a view-only doll takes no drag and no drop")
	other.queue_free()

	var avatars := AvatarCatalogueScript.new()
	var tall: PackedStringArray = avatars.bodies({"race": "troll", "sex": "male"})
	var short: PackedStringArray = avatars.bodies({"race": "hobbit", "sex": "male"})
	if tall.is_empty() or short.is_empty():
		print("equipment_doll_smoke: no troll or hobbit body installed; the figure's height is not checked")
	else:
		doll.set_body(tall[0])
		check(doll.figure != null and is_equal_approx(doll.figure.figure_height(), EquipmentDoll.FIGURE_HEIGHT)
			and is_equal_approx(doll.figure.rotation.y, EquipmentDoll.FIGURE_TURN), "a troll's figure, turned, at the doll's height")
		doll.set_body(short[0])
		check(doll.figure != null and is_equal_approx(doll.figure.figure_height(), EquipmentDoll.FIGURE_HEIGHT), "a hobbit's at the same height")
		check(doll.figure_frame.modulate.v < 0.6, "the figure is darkened behind the slots")
		doll.set_body("")
		check(doll.figure == null, "no body, no figure")

	# -- The one sheet --
	var sheet := SheetHost.new()
	root.add_child(sheet)
	var first := PanelContainer.new()
	var second := PanelContainer.new()
	first.visible = false
	second.visible = false
	var opened: Array[String] = []
	# The inventory's feature may come first; the tabs still stand by their order.
	sheet.add_page("Inventory", second, func() -> void:
		opened.append("Inventory")
		first.visible = false
		second.visible = true, 20)
	sheet.add_page("Character", first, func() -> void:
		opened.append("Character")
		second.visible = false
		first.visible = true, 10)
	check(not sheet.visible, "the sheet is away while no page is open")
	second.visible = true
	check(sheet.visible and sheet.tabs.current_tab == 1 and sheet.tabs.get_tab_title(1) == "Inventory", "the inventory opens as a tab of the sheet")
	sheet.choose(0)
	check(opened == ["Character"] and first.visible and not second.visible and sheet.tabs.current_tab == 0, "a tab opens its page")
	first.visible = false
	check(not sheet.visible, "closing the page puts the sheet away")
	var screen := Vector2(1280, 800)
	var room := Rect2(0, 120, 380, 420)
	var log := Rect2(8, 560, 400, 232)
	for wanted: Vector2 in [Vector2(600, 380), Vector2(820, 600), Vector2(1000, 700)]:
		var placed: Rect2 = SheetHost.place_in(Hud.sheet_region(screen, room, 0.0, 30.0, log, wanted), wanted)
		check(not placed.intersects(room), "the sheet %s never covers the room info panel: %s" % [wanted, placed])
		check(placed.size.x >= wanted.x and placed.size.y >= wanted.y, "it is never smaller than it needs")
		check(not placed.intersects(log) or wanted.y <= 0.0, "nor the log: %s" % placed)
	var region := Hud.sheet_region(screen, room, 0.0, 30.0, log, Vector2(600, 380))
	check(SheetHost.place_in(region, Vector2(600, 380)) == region, "a sheet smaller than its room fills it, for the doll")
	sheet.queue_free()

	# -- The room info panel: whoever fights the player --
	var info := InfoBar.new()
	info.size = Vector2(380, 300)
	root.add_child(info)
	await process_frame
	var people: Array[Dictionary] = [
		{"id": 1, "name": "Elda the ranger", "desc": "Elda the ranger is standing here."},
		{"id": 2, "name": "a big orc", "desc": "A big orc is here, fighting YOU!", "fighting": "you"},
		{"id": 3, "name": "a cave troll", "desc": "A cave troll is here, fighting YOU!", "fighting": "You"}]
	info.show_present_entries(people, [])
	var rows: Array[Dictionary] = info.people_list.rows
	check(rows.size() == 3 and int(rows[0].key) == 2 and int(rows[1].key) == 3 and int(rows[2].key) == 1,
		"the attackers stand at the top, in MUME's order: %s" % str(rows.map(func(row: Dictionary) -> int: return int(row.key))))
	check(bool(rows[0].attacker) and rows[0].colour == HudStyle.ink(null, &"danger") and RoomList.plain_colour(rows[0]) == HudStyle.ink(null, &"danger")
		and not bool(rows[2].attacker), "an attacker's whole line is red")
	check(info.note_hit("The cave troll") and info.people_list.pulses.has(3) and not info.people_list.pulses.has(2), "a hit pulses its attacker's row")
	check(info.note_hit("someone unseen") and info.people_list.pulses.has(2), "a hit by a name the room does not show pulses the first attacker")
	await create_timer(RoomList.PULSE_SECONDS + 0.3).timeout
	await process_frame
	check(info.people_list.pulses.is_empty(), "the pulse fades")
	info.show_present_entries([people[0]], [])
	check(not info.note_hit("a big orc"), "nobody fights the player: nothing pulses")
	info.queue_free()

	# -- A reply MMapper cannot read is kept --
	var operations: InventoryScript.Operations = InventoryScript.Operations.new()
	operations.start([func() -> Dictionary: return {"command": "wield claymore 2"}], 0)
	operations.observe({"id": "b1", "status": "pending", "command": "wield claymore 2"}, 0)
	operations.observe({"id": "b1", "status": "unknown", "text": ["Your arms are too weak for that."]}, 0)
	check(operations.last_command == "wield claymore 2" and operations.last_lines == ["Your arms are too weak for that."],
		"the game's line after the command is kept with it")
	var feature := InventoryScript.new()
	feature.keep_unread_file = false
	feature.note_unread("wield claymore 2", "Your arms are too weak for that.")
	check(feature.unread_lines.size() == 1 and feature.unread_lines[0].text == "Your arms are too weak for that.", "and listed for teaching MMapper")
	feature.free()

	view.queue_free()
	await process_frame
	print("Equipment doll smoke: %d checks, %d failures" % [checks_run, failures])
	end_test(1 if failures else 0)


## FIX.818: a loot while the inventory opens laid the doll's columns out without end within one frame (fit_doll()
## read the columns' rounded widths it had just set: 657 and 658 pixels in turn), until the message queue was full
## and the game crashed. The sheet placed as the HUD places it (Hud.place_sheet(), on its minimum's change), through
## the sizes that looped (from 1060 x 720 to 1060 x 860 among them); at each, the loot (Char.Items' lists) and the
## inventory opened in the same frame: each frame ends with a few resizes of the doll (the old code crashed here; with
## LayoutOnce's cap alone it took 8 laps a frame), no freed cell.
func layout_loop() -> void:
	var sheet := SheetHost.new()
	root.add_child(sheet)
	var window := View.new()
	sheet.add_page("Inventory", window, func() -> void: window.visible = true, 20)
	# Held in an array: a lambda captures a local Rect2 by value.
	var region: Array[Rect2] = [Rect2()]
	var place_sheet := func() -> void:
		var placed: Rect2 = SheetHost.place_in(region[0], sheet.get_combined_minimum_size())
		sheet.position = placed.position
		sheet.size = placed.size
	var placing := LayoutOnce.new(place_sheet, "smoke sheet")
	sheet.minimum_size_changed.connect(func() -> void:
		if sheet.visible:
			placing.request())
	sheet.visibility_changed.connect(func() -> void:
		if sheet.visible:
			place_sheet.call())
	var resizes: Array[int] = [0]
	window.doll.resized.connect(func() -> void: resizes[0] += 1)
	var loot: Array = full_set()
	loot.append(worn("a third ring", "finger", "worn on finger"))
	var most: int = 0
	var worst: String = ""
	for width: int in [420, 500, 640, 700, 760, 820, 900, 980, 1060, 1150, 1300, 1500]:
		for height: int in [380, 460, 540, 620, 720, 860, 1000]:
			region[0] = Rect2(400, 40, width, height)
			window.visible = false
			await process_frame
			var carried_list: Array = []
			for i: int in range(3 + (width + height) % 17):
				carried_list.append(carried("a looted thing number %d with a long name" % i))
			window.model.set_inventory(carried_list)
			if width == 1500 and height == 1000:
				window.model.set_equipment(loot)
			window.visible = true
			window.refresh()
			for frame: int in range(12):
				resizes[0] = 0
				await process_frame
				if resizes[0] > most:
					most = resizes[0]
					worst = "%dx%d frame %d: %d resizes" % [width, height, frame, resizes[0]]
			var freed: int = window.doll.cells.filter(func(found: Control) -> bool: return not is_instance_valid(found)).size()
			check(freed == 0, "%dx%d: no freed cell in the doll's cells" % [width, height])
			# FIX.820: the figure stands in every size, never dropped for the list; the sheet never left of its region.
			check(window.shows_equipment() and window.shows_carried() and window.doll.size.x >= EquipmentDoll.DESIGN.x * View.DOLL_LEAST - 1.0,
				"%dx%d: the doll stands beside the carried list (doll %s)" % [width, height, window.doll.size])
			check(sheet.position.x >= region[0].position.x - 0.5, "%dx%d: the sheet starts in its region" % [width, height])
	check(most <= 6, "a frame resizes the doll a few times at most, not without end: %s" % worst)
	# One size change places the cells once; the same size again places nothing.
	var head: Control = window.doll.cell("head")
	var moves: Array[int] = [0]
	head.item_rect_changed.connect(func() -> void: moves[0] += 1)
	window.doll.place_cells()
	check(moves[0] == 0, "the same size again places nothing (%d moves)" % moves[0])
	window.doll.size += Vector2(0, 40)
	var after_one: int = moves[0]
	window.doll.place_cells()
	check(after_one > 0 and moves[0] == after_one, "one size change places the cells once (%d, then %d)" % [after_one, moves[0]])
	sheet.queue_free()
	await process_frame

## A picture with one opaque diagonal: from the upper left to the lower right (`falling`), or the other way.
static func diagonal(falling: bool) -> Texture2D:
	var image := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for i: int in range(32):
		for w: int in range(-1, 2):
			var x: int = clampi(i + w, 0, 31)
			image.set_pixel(x, i if falling else 31 - i, Color.WHITE)
	return ImageTexture.create_from_image(image)

func menu_has(label: String) -> bool:
	for i: int in range(view.context_menu.item_count):
		if view.context_menu.get_item_text(i) == label:
			return true
	return false

func no_overlaps(doll: EquipmentDoll) -> bool:
	for a: int in range(doll.cells.size()):
		for b: int in range(a + 1, doll.cells.size()):
			if doll.cells[a].get_rect().grow(-1.0).intersects(doll.cells[b].get_rect().grow(-1.0)):
				push_error("%s %s overlaps %s %s (doll %s)" % [doll.cells[a].name, doll.cells[a].get_rect(), doll.cells[b].name, doll.cells[b].get_rect(), doll.size])
				return false
	return true
