# tier: fast
extends "res://tests/test_support.gd"


const InventoryScript = preload("res://src/runtime/hud/inventory.gd")
const TradeWindowsScript = preload("res://src/runtime/hud/trade_windows.gd")
const CharItemsScript = preload("res://src/runtime/session/char_items.gd")

## A link that says it is attached and driving, and records what would be sent.
var failed: bool = false
var link: OfflineLink
var app: Node
var items: CharItemsScript
var trade: TradeWindows
var quiet: QuietRead
var inventory: InventoryScript
var catalogue := MapCatalogue.new()
var body_room: String = "street"
var serial: int = 0
var ran: Array[String] = []
var mume: Array[String] = []

func feed(package: String, payload: Variant) -> void:
	link.feed([[package, payload]])

func state(item_commands: int) -> void:
	feed("MMapper.Session.State", {"role": "driving", "upstream": "connected", "echo": true, "itemCommands": item_commands,
		"trade": 1})

static func thing(name: String, count: int = 1) -> Dictionary:
	return {"name": name, "count": count, "condition": null, "flags": [], "text": name}

static func worn(name: String, slot: String, label: String, two: bool = false) -> Dictionary:
	var item: Dictionary = {"slot": slot, "label": label, "name": name, "count": 1, "condition": null, "flags": [],
		"text": "<%s> %s" % [label, name]}
	if two:
		item["twoHanded"] = true
	return item

func carry(listed: Array) -> void:
	feed("MMapper.Char.Inventory", {"owner": "you", "peek": false, "items": listed})
	if quiet.out.get("text", "") == "inventory":
		answer_quiet("done", [])
	inventory.window.refresh()

func wear(listed: Array) -> void:
	feed("MMapper.Char.Equipment", {"owner": "you", "items": listed})
	inventory.window.refresh()

## What a drag out of the `role` cell at `index` carries, as ItemSlot gives it.
func drag_of(role: String, index: int, shift: bool = false) -> Dictionary:
	var cell: Control = inventory.window.cell_for(role, index)
	if cell == null:
		return {}
	var data: Dictionary = cell.source()
	data["kind"] = "mume_item"
	data["ask_amount"] = shift
	return data

## The commands sent since `from`.
func since(from: int) -> Array[String]:
	return link.sent.slice(from)

func menu_has(label: String) -> bool:
	var menu: PopupMenu = inventory.window.context_menu
	for i: int in range(menu.item_count):
		if menu.get_item_text(i) == label:
			return true
	return false

func menu_index(label: String) -> int:
	var menu: PopupMenu = inventory.window.context_menu
	for i: int in range(menu.item_count):
		if menu.get_item_text(i) == label:
			return menu.get_item_id(i)
	return -1

func open_menu(role: String, index: int) -> void:
	inventory.window.select_item(inventory.window.cell_for(role, index))
	inventory.window.show_actions_menu()

func quiet_packages() -> Array:
	return link.packages.filter(func(one: Array) -> bool: return one[0] == Protocol.MMAPPER_INPUT_QUIET)

func trade_requests() -> Array:
	return link.packages.filter(func(one: Array) -> bool: return one[0] == TradeState.REQUEST)

func answer_quiet(status: String, lines: Array, reason: String = "") -> void:
	quiet.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": str(quiet.out.get("id", "")), "status": status, "reason": reason,
		"lines": lines, "paged": false, "complete": status == "done"})

func run() -> void:
	build()
	await settle(2)
	check_hands()
	check_stacks()
	check_give()
	check_give_by_drop()
	check_containers_and_feedback()
	check_action_bar()
	await check_ground_click()
	check_oil()
	check_shop()
	check_shop_left()
	check_next_shop()
	check_more_actions()
	check_counted_anew()
	await check_put_on_unasked()
	await check_loot()
	await check_nothing_worn()
	await check_sync()
	await check_ground_stack_in_a_read()
	await check_get_unrecognised(true)
	await check_get_unrecognised(false)
	await check_get_unrecognised(true, true)
	app.queue_free()
	await settle(2)
	print("inventory_actions_smoke: %d checks, %s" % [checks_run, "FAILED" if failed else "all passed"])
	end_test(1 if failed else 0)

func build() -> void:
	app = Node.new()
	link = OfflineLink.new()
	app.add_child(link)
	var sheet := CharSheet.new()
	sheet.listen(link)
	app.add_child(sheet)
	var chars := RoomChars.new()
	app.add_child(chars)
	var group := GroupState.new()
	app.add_child(group)
	items = CharItemsScript.new()
	items.listen(link)
	app.add_child(items)
	items.set_process(false)
	quiet = QuietRead.new()
	settle_reads_at_once(quiet)
	quiet.send_package = func(package: String, payload: Dictionary) -> void: link.send_package(package, payload)
	quiet.may_send = func() -> bool: return true
	quiet.playing = true
	quiet.quiet = 1
	app.add_child(quiet)
	catalogue.room_table.add(room_record("smithy", {"fields": {"mobflag": ["SHOP", "WEAPON_SHOP"]}}))
	catalogue.room_table.add(room_record("street", {"fields": {"mobflag": []}}))
	catalogue.room_table.add(room_record("market", {"fields": {"mobflag": ["SHOP"]}}))
	catalogue.room_table.add(room_record("armoury", {"fields": {"mobflag": ["SHOP", "ARMOUR_SHOP"]}}))
	catalogue.room_table.add(room_record("inn", {"fields": {"mobflag": ["RENT"]}}))
	var features: Array[Node] = [items]
	var contexts := Contexts.new()
	contexts.session.readers.use_char_items(items)
	contexts.session.link = link
	contexts.session.char_sheet = sheet
	contexts.session.room_chars = chars
	contexts.session.group = group
	contexts.session.quiet = quiet
	contexts.session._remote_echo = func() -> bool: return true
	contexts.session._mume_upstream = func() -> String: return "connected"
	contexts.session._last_position = func() -> Dictionary: return {}
	contexts.session._profile = func() -> Dictionary: return {}
	contexts.body._room = func() -> String: return body_room
	contexts.body.host_view_mode = func() -> StringName: return &"high"
	contexts.map._catalogue = func() -> MapCatalogue: return catalogue
	contexts.ui.features = features
	contexts.commands._send_to_mume = func(text: String, _echo: bool) -> bool: return link.send_command(text)
	contexts.commands.run_through(func(line: String) -> void: ran.append(line))
	trade = TradeWindowsScript.new()
	trade.use_state(TradeState.new())
	trade.bind_contexts(contexts)
	features.append(trade)
	inventory = InventoryScript.new()
	inventory.keep_unread_file = false
	inventory.bind_contexts(contexts)
	features.append(inventory)
	root.add_child(app)
	app.add_child(trade)
	app.add_child(inventory)
	app.add_child(inventory.window)
	state(0)

# -- Decision 29: the Hands ------------------------------------------------------------------------

func check_hands() -> void:
	var window: Variant = inventory.window
	check(InventoryScript.Model.wear_command("claymore", "two_handed") == "wield claymore 2",
		"two-handed is the help's `wield claymore 2`: %s" % InventoryScript.Model.wear_command("claymore", "two_handed"))
	wear([worn("a long sword", "wielded", "wielded")])
	carry([thing("a steel claymore"), thing("a dagger")])
	var mark: int = link.sent.size()
	window.transfer(drag_of("inventory", 1), window.doll.hand("right").target())
	check(since(mark) == ["wield dagger"], "a drop on the full right Hand sends only `wield dagger`: %s" % [since(mark)])
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 0), window.doll.both_target.target())
	check(since(mark) == ["wield claymore 2"], "the target over both Hands: %s" % [since(mark)])
	mark = link.sent.size()
	check(inventory.grip(2) and inventory.grip(1) and since(mark) == ["wield 2", "wield 1"],
		"the wielded weapon's grip: `wield 2`, `wield 1`: %s" % [since(mark)])
	wear([worn("a steel claymore", "wielded", "wielded")])
	open_menu("equipment", 0)
	check(menu_has("Grip with both hands") and not menu_has("Grip with one hand"), "a claymore wielded one-handed offers both hands")
	window.context_menu.hide()
	wear([worn("a steel claymore", "wielded", "wielded two-handed", true)])
	open_menu("equipment", 0)
	check(menu_has("Grip with one hand"), "wielded two-handed, one hand")
	mark = link.sent.size()
	window.run_quick_action(menu_index("Grip with one hand") - 100)
	check(since(mark) == ["wield 1"], "and the entry sends `wield 1`: %s" % [since(mark)])
	window.context_menu.hide()
	wear([worn("a dagger", "wielded", "wielded")])
	open_menu("equipment", 0)
	check(not menu_has("Grip with both hands") and not menu_has("Grip with one hand"), "no grip for a weapon of one mode")
	window.context_menu.hide()
	wear([])

# -- Decision 30: a stack whole, Shift asks how many -----------------------------------------------

func check_stacks() -> void:
	var window: Variant = inventory.window
	# Rows 0 and 2 are one stack in the Stacked view: three loaves, MUME's grouped row of two and another one.
	carry([thing("a loaf of bread", 2), thing("a long sword"), thing("a loaf of bread")])
	var data: Dictionary = drag_of("inventory", 0)
	check(int(data.get("count", 0)) == 3, "the stacked row carries its total: %s" % data.get("count"))
	var mark: int = link.sent.size()
	window.transfer(data, {"role": "ground"})
	check(since(mark) == ["drop 3.bread", "drop bread", "drop bread"],
		"a plain drag drops the whole stack, each copy by its place, last first: %s" % [since(mark)])
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 1), {"role": "ground"})
	check(since(mark) == ["drop sword"], "one thing is one command: %s" % [since(mark)])
	# Shift+drag: the field asks; a wrong number sends nothing, Escape puts it away, Enter sends that many.
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 0, true), {"role": "ground"})
	check(window.amount_bar.visible and since(mark).is_empty() and window.amount_words.text.contains("1–3"),
		"Shift+drag asks how many first: %s" % window.amount_words.text)
	window.amount_field.text = "4"
	window.commit_amount()
	check(window.amount_bar.visible and since(mark).is_empty(), "more than the stack holds is refused in the field")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	window.amount_field.gui_input.emit(escape)
	check(not window.amount_bar.visible and not window.amount_asked() and since(mark).is_empty(), "Escape asks no more and sends nothing")
	window.transfer(drag_of("inventory", 0, true), {"role": "ground"})
	window.amount_field.text = "2"
	window.amount_field.text_submitted.emit("2")
	check(since(mark) == ["drop 3.bread", "drop bread"] and not window.amount_bar.visible, "Enter sends that many: %s" % [since(mark)])
	# Wearing or removing is of one thing, even from a stack.
	carry([thing("a ruby ring", 2)])
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 0), window.doll.cell("finger", 0).target())
	check(since(mark).size() == 1 and since(mark)[0].begins_with("wear ring"), "a stack is worn one at a time: %s" % [since(mark)])
	# With the bridge's confirmations each copy waits for MUME's answer to the one before.
	state(5)
	carry([thing("a loaf of bread", 2)])
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 0), {"role": "ground"})
	check(since(mark) == ["drop bread"] and inventory.operations.active, "confirmed: the first copy goes, the next waits: %s" % [since(mark)])
	inventory.on_command_observed({"id": "c1", "status": "pending", "command": "drop bread"})
	inventory.on_command_observed({"id": "c1", "status": "observed", "replies": [{"item": "a loaf of bread"}]})
	check(since(mark) == ["drop bread", "drop bread"], "and goes once MUME confirmed the first: %s" % [since(mark)])
	inventory.operations.cancel()
	state(0)

# -- Give mode: a stack whole ------------------------------------------------------------------------

func check_give() -> void:
	var window: Variant = inventory.window
	carry([thing("a loaf of bread", 2), thing("a long sword")])
	window.enter_give({"id": 7, "name": "Bob", "word": "bob"})
	window.give_item.connect(inventory.give_item)
	var mark: int = link.sent.size()
	window.select_item(window.cell_for("inventory", 0), true)
	check(window.amount_asked() and since(mark).is_empty(), "a Shift click asks for the gift amount without sending")
	window.cancel_amount()
	window.select_item(window.cell_for("inventory", 0))
	check(since(mark) == ["give bread bob", "give bread bob"], "a click in give mode gives the whole stack: %s" % [since(mark)])
	mark = link.sent.size()
	window.select_item(window.cell_for("inventory", 1))
	check(since(mark) == ["give sword bob"], "and one thing once: %s" % [since(mark)])
	check(window.give_receipt.state == ActionReceipt.SENT and window.give_receipt.get_parent() == window.give_bar,
		"without the bridge's confirmations the gift is only sent, said beside Give (FEAT.433): %s" % window.give_receipt.text)
	# FEAT.433: with them, the gift is pending until MUME answers; nothing more is given meanwhile; a stop after some copies
	# is a partial result, a refusal MUME's words.
	state(5)
	carry([thing("a loaf of bread", 2), thing("a long sword")])
	mark = link.sent.size()
	window.select_item(window.cell_for("inventory", 0))
	check(since(mark) == ["give bread bob"] and window.give_receipt.is_pending() and window.give_receipt.text.contains("Bob"),
		"confirmed: the first copy goes and the gift is pending: %s" % window.give_receipt.text)
	window.select_item(window.cell_for("inventory", 1))
	window.ask_coins("gold")
	window.give_amount.text = "5"
	window.commit_coins()
	check(since(mark) == ["give bread bob"], "while pending nothing more is given: %s" % [since(mark)])
	check(window.give_coins_button.disabled, "and the coins' Give waits")
	inventory.on_command_observed({"id": "g1", "status": "pending", "command": "give bread bob"})
	inventory.on_command_observed({"id": "g1", "status": "observed", "replies": [{"item": "a loaf of bread"}]})
	check(since(mark) == ["give bread bob", "give bread bob"], "the second copy goes once MUME confirmed the first: %s" % [since(mark)])
	inventory.on_command_observed({"id": "g2", "status": "pending", "command": "give bread bob"})
	inventory.on_command_observed({"id": "g2", "status": "refused", "text": ["Bob can't carry that much weight."]})
	check(window.give_receipt.state == ActionReceipt.PARTIAL
		and window.give_receipt.text == "Gave 1 of 2 a loaf of bread to Bob — Bob can't carry that much weight.",
		"a stop after one copy: a partial result with MUME's words, beside Give: %s" % window.give_receipt.text)
	check(not window.give_coins_button.disabled, "and Give is back")
	mark = link.sent.size()
	window.select_item(window.cell_for("inventory", 1))
	inventory.on_command_observed({"id": "g3", "status": "pending", "command": "give sword bob"})
	inventory.on_command_observed({"id": "g3", "status": "refused", "text": ["Bob refuses your gift."]})
	check(window.give_receipt.state == ActionReceipt.REFUSED and window.give_receipt.text == "Bob refuses your gift.",
		"a refusal: MUME's words beside Give: %s" % window.give_receipt.text)
	inventory.operations.cancel()
	state(0)
	window.give_item.disconnect(inventory.give_item)
	window.leave_give()

func check_give_by_drop() -> void:
	var window: Variant = inventory.window
	var chars: RoomChars = inventory.ctx.session.room_chars
	chars.apply_set([{"id": 10, "name": "a guard", "type": "npc"}])
	inventory.refresh_room_people()
	state(0)
	carry([thing("a wooden torch"), thing("a loaf of bread", 2)])
	inventory.open()
	var guard: Dictionary = {"role": "recipient", "tab": "10"}
	check(window.can_transfer(drag_of("inventory", 0), guard), "a carried torch may be dropped on a person of the room")
	check(not window.can_transfer(drag_of("inventory", 0), {"role": "recipient", "tab": "99"}), "not on a person who is not here")
	var mark: int = link.sent.size()
	window.transfer(drag_of("inventory", 0), guard)
	check(since(mark) == ["give torch guard"], "dropped on a person it is given: %s" % [since(mark)])
	check(window.give_mode() and str(window.give_to.get("name")).to_lower() == "a guard", "the window shows the gift's recipient")
	window.leave_give()
	mark = link.sent.size()
	window.give_dropped(drag_of("inventory", 1), guard, 1)
	check(since(mark) == ["give bread guard"], "a chosen amount of a stack is given, not the whole: %s" % [since(mark)])
	window.leave_give()
	open_menu("inventory", 1)
	check(menu_has("Give to…"), "a live inventory item offers Give to…")
	state(5)
	window.transfer(drag_of("inventory", 0), {"role": "ground"})
	check(inventory.operations.active and not window.can_transfer(drag_of("inventory", 1), guard), "no give is accepted while an operation runs")
	inventory.operations.cancel()
	state(0)
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 1), guard)
	check(since(mark) == ["give bread guard", "give bread guard"], "a stack is given whole: %s" % [since(mark)])
	window.leave_give()
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 1, true), guard)
	check(window.amount_bar.visible and since(mark).is_empty(), "Shift asks how many first")
	window.cancel_amount()
	window.leave_give()

func bar_labels() -> Array[String]:
	var labels: Array[String] = []
	for child: Node in inventory.window.action_bar.get_children():
		if child is Button and child.visible and child != inventory.window.more_button:
			labels.append((child as Button).text)
	return labels

func check_action_bar() -> void:
	var window: Variant = inventory.window
	state(5)
	wear([])
	carry([thing("a black parchment scroll of teleport"), thing("a leather waterskin of fresh water")])
	inventory.open()
	window.selected_source.clear()
	window.refresh_action_bar()
	check(not window.action_bar.visible and not window.custom_row.visible, "no item picked, no bar")
	window.select_item(window.cell_for("inventory", 0))
	check(window.action_bar.visible and window.custom_row.visible, "a picked item shows its bar and the custom command")
	var scroll: Array[String] = bar_labels()
	check("Read" in scroll or "Recite" in scroll, "a scroll offers Read or Recite: %s" % [scroll])
	check(window.more_button.is_inside_tree() and window.more_button.get_parent() == window.action_bar, "More is the bar's last button")
	window.select_item(window.cell_for("inventory", 1))
	var skin: Array[String] = bar_labels()
	check(("Drink" in skin or "Sip" in skin) and skin != scroll, "a waterskin offers its own verbs: %s vs %s" % [skin, scroll])
	state(0)
	window.select_item(window.cell_for("inventory", 0))
	var mark: int = link.sent.size()
	window.custom_field.text = "examine $item"
	window.run_custom()
	check(ran == ["examine 1.scroll"] or (ran.size() == 1 and ran[0].begins_with("examine ")), "$item is the picked item's name for the command: %s" % [ran])
	check(window.custom_field.text.is_empty(), "the field empties after Run")
	ran.clear()
	window.selected_source.clear()
	window.custom_field.text = "examine $item"
	window.run_custom()
	check(ran.is_empty() and since(mark).is_empty(), "no item picked: $item sends nothing")
	window.selected_source.clear()
	window.refresh_action_bar()
	check(not window.action_bar.visible, "clearing the pick hides the bar")
	inventory.operations.cancel()
	state(0)

func mouse(cell: Control, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT, double_click: bool = false) -> void:
	var click := InputEventMouseButton.new()
	click.double_click = double_click
	click.button_index = button
	click.pressed = pressed
	click.position = cell.get_global_rect().get_center()
	click.global_position = click.position
	root.push_input(click, true)

func check_ground_click() -> void:
	var window: Variant = inventory.window
	inventory.ctx.session.readers.room_contents.classifier = inventory.classifier
	inventory.ctx.session.readers.room_contents.listen(link)
	state(5)
	wear([])
	carry([])
	room()
	inventory.open()
	var pressed: Array[Array] = []
	var kept: Callable = inventory.world_press
	inventory.world_press = func(index: int, press: InputEventMouseButton) -> void:
		pressed.append([index, press.double_click])
	window.show_tab("")
	await settle()
	var mark: int = link.sent.size()
	var cell: Control = window.cell_for("ground", 3)
	await settle()
	mouse(cell, true)
	mouse(cell, false)
	check(pressed.is_empty(), "under another tab a click only selects a Ground row: %s" % [pressed])
	window.clear_selection()
	window.show_tab(window.GROUND_TAB)
	await settle()
	cell = window.cell_for("ground", 3)
	await settle()
	mouse(cell, true)
	cell.notification(Node.NOTIFICATION_DRAG_BEGIN)
	mouse(cell, false)
	check(pressed.is_empty(), "on the Ground tab a drag is not a click: %s" % [pressed])
	mouse(cell, true, MOUSE_BUTTON_RIGHT)
	mouse(cell, false, MOUSE_BUTTON_RIGHT)
	window.context_menu.hide()
	check(pressed.is_empty() and menu_has("Pick up"), "right-click keeps the actions menu: %s" % [pressed])
	cell = window.cell_for("ground", 3)
	mouse(cell, true)
	mouse(cell, false)
	check(pressed.is_empty() and since(mark) == ["get helmet"],
		"a click on a loose thing's Ground tab row picks it up: %s, %s" % [pressed, since(mark)])
	mouse(cell, true, MOUSE_BUTTON_LEFT, true)
	mouse(cell, false)
	check(pressed.is_empty() and since(mark) == ["get helmet"], "and a double click takes no second one: %s, %s" % [pressed, since(mark)])
	inventory.operations.cancel()
	mark = link.sent.size()
	cell = window.cell_for("ground", 0)
	mouse(cell, true)
	mouse(cell, false)
	check(pressed == [[0, false]] and since(mark).is_empty(), "a corpse's row opens its card, as in the world: %s, %s" % [pressed, since(mark)])
	inventory.world_press = kept
	window.show_tab("")
	window.clear_selection()
	feed("MMapper.Room.Contents", {"serverId": 1, "seen": true, "entered": true, "objects": []})
	state(0)

func check_ground_stack_in_a_read() -> void:
	var window: Variant = inventory.window
	inventory.close()
	inventory.forget()
	state(7)
	wear([])
	carry([thing("a dagger")])
	room()
	inventory.open()
	await drain()
	window.show_tab(window.GROUND_TAB)
	await settle()
	inventory.dispatch("equipment", false)
	check(inventory.operations.active and inventory.operations.command == "equipment", "ground stack: a read is out: %s" % inventory.operations.command)
	var mark: int = link.sent.size()
	var gets: Callable = func() -> Array: return since(mark).filter(func(line: String) -> bool: return line.begins_with("get "))
	var cell: Control = window.cell_for("ground", 1)
	check(int(cell.source().get("count", 0)) == 2, "ground stack: two swords are one row: %s" % [cell.source()])
	mouse(cell, true)
	mouse(cell, false)
	check(gets.call().is_empty() and window.status.text.begins_with("Move queued"), "ground stack: a click during a read says it is queued: %s, %s" % [gets.call(), window.status.text])
	await drain()
	check(gets.call() == ["get 2.sword"], "ground stack: the first copy goes once the read ends: %s" % [gets.call()])
	answer("get 2.sword", "observed", [{"action": "get", "item": "a long sword", "text": "You get a long sword."}])
	await settle()
	check(gets.call() == ["get 2.sword", "get sword"], "ground stack: and then the second: %s" % [gets.call()])
	inventory.operations.cancel("")
	await drain()
	carry([thing("an apple"), thing("an apple"), thing("a ring"), thing("a dagger"), thing("a ring")])
	await settle()
	inventory.dispatch("equipment", false)
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 0), {"role": "drop"})
	check(window.status.text.begins_with("Not moved"), "carried stack: dropped during a read it is told not to have moved: %s" % window.status.text)
	var kept: Array = inventory.model.inventory.map(func(item: Dictionary) -> String: return str(item.get("name", "")))
	check(kept == ["an apple", "an apple", "a ring", "a dagger", "a ring"], "carried stack: and stays in the list: %s" % [kept])
	await drain()
	check(since(mark).filter(func(line: String) -> bool: return line.begins_with("drop ")).is_empty(), "carried stack: nothing is dropped: %s" % [since(mark)])
	inventory.operations.cancel("")
	window.show_tab("")
	inventory.close()
	state(0)

func check_get_unrecognised(arrived: bool, tracked: bool = false) -> void:
	var window: Variant = inventory.window
	inventory.close()
	inventory.forget()
	inventory.set_process(true)
	state(7)
	wear([])
	carry([thing("a dagger")])
	room()
	inventory.open()
	await drain()
	var asked: Array[String] = drag(ground_row(3), {"role": "inventory", "index": -1})
	check(asked == ["get helmet"], "unrecognised get: the helmet is asked for: %s" % [asked])
	if tracked:
		inventory.model.equipment_known = false
	var read_tracked: bool = false
	answer("get helmet", "unknown", [], ["You pick a metal helmet.", "MMapper: command observation timed out; refresh before retrying."])
	check(not window.status.text.contains("timed out"), "unrecognised get: the timeout is not told before the listing is read: %s" % window.status.text)
	var after: Array = [thing("a metal helmet"), thing("a dagger")] if arrived else [thing("a dagger")]
	for lap: int in range(40):
		if quiet.out.get("text", "") == "inventory":
			carry(after)
		elif quiet.out.get("text", "") in ["look", "examine"]:
			answer_quiet("done", [])
		elif inventory.operations.active and inventory.operations.command in ["equipment", "examine", "look"]:
			read_tracked = read_tracked or inventory.operations.command == "equipment"
			answer(inventory.operations.command, "observed", [])
		if window.status.text.begins_with("State refreshed."):
			break
		await create_timer(0.1).timeout
	check(window.status.text.begins_with("State refreshed.") and window.status.text.contains("timed out") != arrived,
		"unrecognised get, %s: %s" % ["the thing came" if arrived else "nothing came", window.status.text])
	check(not tracked or read_tracked, "unrecognised get: a tracked read finished before the listing")
	inventory.close()
	state(0)

func check_containers_and_feedback() -> void:
	var window: Variant = inventory.window
	state(0)
	wear([worn("a sable pouch", "belt", "worn on belt")])
	carry([thing("a loaf of bread"), thing("a wooden torch")])
	inventory.open()
	var titles: Array = []
	for at: int in range(window.tab_bar.tab_count):
		titles.append(window.tab_bar.get_tab_title(at))
	check(titles[0] == "Inventory (2)", "the Inventory tab counts what is carried: %s" % [titles])
	var tab_id: String = str(inventory.model.tabs[0].id)
	var belt: Control = window.slot_cell("belt", 0)
	var mark: int = link.sent.size()
	check(window.can_drop(belt, drag_of("inventory", 0)), "a carried thing may be dropped on a belt container")
	window.drop(belt, drag_of("inventory", 0))
	var by_belt: Array[String] = since(mark)
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 0), window.tab_target(window.tab_ids().find(tab_id)))
	check(by_belt.size() == 1 and by_belt[0].begins_with("put bread ") and by_belt == since(mark), "the belt container and its tab take the same drop: %s %s" % [by_belt, since(mark)])
	state(5)
	mark = link.sent.size()
	window.drop(belt, drag_of("inventory", 0))
	check(not inventory.model.equipment.any(func(one: Dictionary) -> bool: return str(one.get("name", "")).contains("bread")),
		"confirmed: a drop on a belt container predicts a put, never a wear")
	inventory.operations.cancel()
	state(0)
	carry([thing("a loaf of bread", 2), thing("a wooden torch")])
	mark = link.sent.size()
	window.drop(belt, drag_of("inventory", 0))
	check(since(mark).size() == 2, "a stack dropped on a belt container goes whole, as on its tab: %s" % [since(mark)])
	check(window.hints(belt, drag_of("inventory", 0)), "the belt container lights for a thing with no wear slot")
	window.feedback.clear()
	for each: int in range(12):
		feed("MMapper.Char.Item", {"action": "put", "item": "a loaf of bread", "container": "a sable pouch", "text": "Ok."})
	check(window.feedback.lines.size() == 1 and window.feedback.lines[0]["count"] == 12 and window.feedback.shown_text(window.feedback.lines[0]) == "Ok. (×12)",
		"twelve Ok. collapse to one line: %s" % [window.feedback.lines])
	feed("MMapper.Char.Item", {"action": "refused", "reason": "too-heavy", "text": "You can't carry that."})
	check(window.feedback.lines[-1]["kind"] == ItemFeedback.REFUSED and window.feedback.visible, "an item refusal is a line of its own")
	var before: int = window.feedback.lines.size()
	feed("MMapper.Char.Refused", {"action": "open", "dir": "e", "reason": "door-locked", "text": "It seems to be locked."})
	feed("MMapper.Char.Refused", {"reason": "afraid", "text": "You are too afraid."})
	check(window.feedback.lines.size() == before, "refusals of doors and other actions are not item replies")
	feed("MMapper.Char.Container", {"keyword": "pouch", "where": "used", "closed": true, "items": []})
	var open_button: Button = window.feedback.find_children("*", "Button", true, false).filter(func(b: Node) -> bool: return (b as Button).text == "Open")[0]
	check(open_button.disabled, "Open waits while the window cannot send it")
	var closed: Dictionary = window.feedback.lines[-1]
	check(closed["kind"] == ItemFeedback.CLOSED and closed["container"] == tab_id, "a closed listing offers Open: %s" % [closed])
	titles.clear()
	for at: int in range(window.tab_bar.tab_count):
		titles.append(window.tab_bar.get_tab_title(at))
	check(titles[1] == "Sable pouch", "a closed container's tab does not claim it is empty: %s" % [titles])
	feed("MMapper.Char.Container", {"keyword": "pouch", "where": "used", "closed": false, "items": [thing("a loaf of bread", 5)]})
	titles.clear()
	for at: int in range(window.tab_bar.tab_count):
		titles.append(window.tab_bar.get_tab_title(at))
	check(titles[1] == "Sable pouch (5)", "a tab counts items, not rows: %s" % [titles])
	feed("MMapper.Char.Item", {"action": "get", "item": "a loaf of bread", "container": "a sable pouch", "text": "Ok."})
	feed("MMapper.Char.Container", {"keyword": "pouch", "where": "used", "closed": false, "complete": false, "items": [thing("a loaf of bread", 3)]})
	check(window.tab_bar.get_tab_title(1) == "Sable pouch (partial)", "a cut look cannot claim an item count: %s" % window.tab_bar.get_tab_title(1))
	feed("MMapper.Char.Container", {"keyword": "pouch", "where": "used", "closed": false, "items": [thing("a loaf of bread", 5)]})
	state(7)
	mark = link.sent.size()
	window.feedback.open_requested.emit(tab_id)
	check(since(mark).size() == 1 and since(mark)[0].begins_with("open "), "Open sends open: %s" % [since(mark)])
	inventory.operations.cancel()
	state(0)
	feed("MMapper.Char.Item", {"action": "receive", "item": "a loaf of bread", "text": "A guard gives you a loaf of bread."})
	check(window.feedback.lines[-1]["text"] == "A guard gives you a loaf of bread.", "a hand-back is shown")
	window.feedback.clear()
	check(window.feedback.lines.is_empty() and not window.feedback.visible, "Clear empties and hides the box")

# -- FEAT.31: the oil flask fills the lantern ---------------------------------------------------------

func check_oil() -> void:
	var window: Variant = inventory.window
	var model: Variant = inventory.model
	state(5)
	var info: Dictionary = inventory.classifier.classify("a dark coloured flask")
	check(info.kind == "oil" and info.category != "potion", "the dark coloured flask is oil, not a potion: %s/%s" % [info.category, info.kind])
	check(inventory.classifier.classify("a small metal flask").category == "potion", "another flask stays a potion")
	wear([worn("a brass lantern", "belt", "worn on belt"), worn("a dark coloured flask", "belt", "worn on belt")])
	carry([thing("a long sword"), thing("a brass lantern")])
	var labels: Array = model.lanterns().map(func(one: Dictionary) -> String: return str(one.label))
	check(labels == ["1.lantern (worn on belt)", "2.lantern (carried)"], "the lanterns in MUME's order, worn first: %s" % [labels])
	open_menu("equipment", 1)
	check(not menu_has("Drink") and not menu_has("Sip") and not menu_has("Pour into…") and menu_has("Fill lantern…"),
		"the flask's menu: Fill lantern…, no Drink or Sip")
	window.run_quick_action(menu_index("Fill lantern…") - 100)
	window.context_menu.hide()
	check(window.fill_menu.item_count == 2 and window.fill_menu.get_item_text(1) == "2.lantern (carried)",
		"from its menu the chooser lists the lanterns")
	var mark: int = link.sent.size()
	window.fill_menu.id_pressed.emit(1)
	check(since(mark) == ["fill 2.lantern flask"], "the one chosen is filled: %s" % [since(mark)])
	inventory.operations.cancel()
	window.fill_menu.hide()
	mark = link.sent.size()
	var flask: Dictionary = drag_of("equipment", 1)
	check(window.can_transfer(flask, window.cell_for("inventory", 1).target()), "a carried lantern takes the flask")
	window.transfer(flask, window.cell_for("inventory", 1).target())
	check(since(mark) == ["fill 2.lantern flask"], "dropped on the carried lantern: %s" % [since(mark)])
	inventory.operations.cancel()
	mark = link.sent.size()
	window.transfer(drag_of("equipment", 1), window.slot_cell("belt", 0).target())
	check(since(mark) == ["fill 1.lantern flask"], "dropped on the lantern on the belt: %s" % [since(mark)])
	inventory.operations.cancel()
	check(not window.can_transfer(drag_of("equipment", 1), window.cell_for("inventory", 0).target()) \
		or not window.fills(drag_of("equipment", 1), window.cell_for("inventory", 0).target()), "a sword is no lantern")
	# Two lanterns alike in one row: which one is not known, so the chooser asks.
	carry([thing("a dark coloured flask"), thing("a brass lantern", 2)])
	wear([])
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 0), window.cell_for("inventory", 1).target())
	check(since(mark).is_empty() and window.fill_menu.item_count == 2 and window.fill_menu.get_item_text(1) == "2.lantern (carried)",
		"onto one of two alike the chooser asks: %d" % window.fill_menu.item_count)
	window.fill_menu.id_pressed.emit(0)
	check(since(mark) == ["fill 1.lantern flask"], "the carried flask fills the first: %s" % [since(mark)])
	inventory.operations.cancel()
	window.fill_menu.hide()
	state(0)

# -- FEAT.32: Offer and Sell in a shop ----------------------------------------------------------------

func check_shop() -> void:
	var window: Variant = inventory.window
	wear([worn("a long sword", "wielded", "wielded")])
	carry([thing("a great helm"), thing("a loaf of bread", 3)])
	body_room = "street"
	open_menu("inventory", 0)
	check(not menu_has("Offer") and not menu_has("Sell"), "no Offer or Sell outside a shop")
	window.context_menu.hide()
	body_room = "smithy"
	check(inventory.in_shop(), "the smithy is a shop by its flags")
	open_menu("inventory", 0)
	check(menu_has("Offer") and menu_has("Sell"), "a carried thing in a shop: Offer and Sell")
	window.context_menu.hide()
	open_menu("equipment", 0)
	check(not menu_has("Offer") and not menu_has("Sell"), "nothing worn is offered")
	window.context_menu.hide()
	# Offer: MMapper's shop.value; the keeper's words in the status line, the money MMapper read beside the row (FIX.363).
	open_menu("inventory", 0)
	window.run_quick_action(menu_index("Offer") - 100)
	window.context_menu.hide()
	var offers: Array = trade_requests()
	check(not offers.is_empty() and (offers.back()[1] as Dictionary).get("action") == "shop.value" and (offers.back()[1] as Dictionary).get("item") == "helm",
		"Offer asks for shop.value on the helm: %s" % [offers])
	var offer_id: String = trade.state.current
	feed("MMapper.Shop.Deal", {"kind": "value", "keeper": "Angdil", "item": "helm", "request": offer_id, "amountCopper": 2300,
		"said": "I'd give you 1 gold 3 silver for that."})
	feed("MMapper.Trade.Operation", {"id": offer_id, "action": "shop.value", "status": "done"})
	check(window.status.text == "Angdil: 'I'd give you 1 gold 3 silver for that.'", "the keeper's words, whole, in the status line: %s" % window.status.text)
	check(inventory.offer_line(0) == TradeState.money(2300), "beside the row only the money MMapper read: %s" % inventory.offer_line(0))
	var cell: Control = window.cell_for("inventory", 0)
	check(cell.row_detail == null or cell.row_detail.text == TradeState.money(2300) or window.storage.grid_mode, "and stands beside the row: %s"
		% (cell.row_detail.text if cell.row_detail != null else "<grid>"))
	# An Offer MMapper refuses says why, in the status line.
	inventory.ask_keeper("value", drag_of("inventory", 1))
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.value", "status": "refused", "reason": "closed"})
	check(window.status.text == "Offer: closed.", "a refused Offer says why: %s" % window.status.text)
	# Mend and Resize (FEAT.188): in the menu where the shop would take the item (ShopWindow.repair_verbs()).
	carry([thing("a great helm"), thing("a loaf of bread", 3), {"name": "a long sword", "count": 1, "condition": "dented", "flags": [], "text": "a long sword"}])
	open_menu("inventory", 2)
	check(menu_has("Mend") and not menu_has("Resize"), "a dented sword at a weaponsmith: Mend, no Resize")
	window.run_quick_action(menu_index("Mend") - 100)
	window.context_menu.hide()
	check((trade_requests().back()[1] as Dictionary).get("action") == "shop.mend" and (trade_requests().back()[1] as Dictionary).get("item") == "sword",
		"Mend from the menu asks for shop.mend: %s" % [trade_requests().back()])
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.mend", "status": "done"})
	open_menu("inventory", 1)
	check(not menu_has("Mend") and not menu_has("Resize"), "a loaf: neither")
	window.context_menu.hide()
	carry([thing("a great helm"), thing("a loaf of bread", 3)])
	# Sell from the menu: one; a drag on the Sell target: the whole stack, last first.
	var before: int = trade_requests().size()
	open_menu("inventory", 1)
	window.run_quick_action(menu_index("Sell") - 100)
	window.context_menu.hide()
	var sold: Array = trade_requests().slice(before)
	check(sold.size() == 1 and (sold[0][1] as Dictionary).get("action") == "shop.sell" and (sold[0][1] as Dictionary).get("items") == ["bread"],
		"Sell from the menu sells one: %s" % [sold])
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.sell", "status": "done", "text": []})
	check(window.status.text == "Sold.", "the sale is said: %s" % window.status.text)
	window.sell_cell.visible = true
	check(window.can_transfer(drag_of("inventory", 1), window.sell_cell.target()), "the Sell target takes what is carried")
	check(not window.can_transfer(drag_of("equipment", 0), window.sell_cell.target()), "not what is worn")
	before = trade_requests().size()
	window.transfer(drag_of("inventory", 1), window.sell_cell.target())
	sold = trade_requests().slice(before)
	check(sold.size() == 1 and (sold[0][1] as Dictionary).get("items") == ["bread", "bread", "bread"], "a stack on Sell is sold whole: %s" % [sold])
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.sell", "status": "refused", "reason": "busy"})
	check(window.status.text == "Sell: busy", "a refused sale says why: %s" % window.status.text)
	window.transfer(drag_of("inventory", 1), window.sell_cell.target())
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.sell", "status": "refused", "step": 1, "steps": 3, "reason": "refused",
		"text": ["Angdil tells you 'I don't buy such things.'"], "unanswered": false})
	check(window.status.text == "Sell: Angdil tells you 'I don't buy such things.'", "MUME's words for a refused sale: %s" % window.status.text)
	window.transfer(drag_of("inventory", 1), window.sell_cell.target())
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.sell", "status": "stopped", "step": 2, "steps": 3, "reason": "no clear answer",
		"text": ["A troll has arrived."], "unanswered": true})
	check(window.status.text == "1 of 3 sold. No clear answer for the next one. It may have been sold. Check your purse and inventory.",
		"an unclear sale says so: %s" % window.status.text)
	before = trade_requests().size()
	check(not inventory.ask_keeper("mend", drag_of("inventory", 0)) and trade_requests().size() == before and window.status.text == CharItemsScript.READING,
		"nothing carried is named to the keeper until the list came again, and the window says so: %s" % window.status.text)
	carry([thing("a great helm"), thing("a loaf of bread", 3)])
	inventory.ask_keeper("mend", drag_of("inventory", 0))
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.mend", "status": "cancelled", "step": 1, "steps": 1, "reason": "cancelled", "unanswered": true})
	check(window.status.text == "No clear answer. It may have been mended. Check your purse and inventory.", "an unclear mend too: %s" % window.status.text)
	# The shop window's Offer is the same request, its words in the status line, never in the row (a general shop buys a helm).
	body_room = "market"
	carry([thing("a great helm"), thing("a loaf of bread", 3)])
	trade.open_shop("Angdil")
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.list", "status": "done"})
	trade.shop.show_tab("yours")
	trade.shop.pick_yours("helm")
	check(trade.shop.yours_controls.has("helm") and trade.shop.offer_button.text == "Offer" and not trade.shop.offer_button.disabled,
		"Yours has Offer: %s" % [trade.shop.yours_controls.keys()])
	trade.shop.offer_button.pressed.emit()
	check((trade_requests().back()[1] as Dictionary).get("action") == "shop.value", "the shop's Offer asks for shop.value")
	feed("MMapper.Shop.Deal", {"kind": "value", "keeper": "Angdil", "item": "helm", "request": trade.state.current, "said": "Two silver, no more.", "amountCopper": 200})
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.value", "status": "done"})
	check((trade.shop.yours_controls["helm"]["value"] as MoneyView).copper == 200 and trade.shop.words.text.contains("Two silver, no more."),
		"its words stand whole in the status line, the money as coins in the row: %s" % trade.shop.words.text)
	trade.close_all()
	body_room = "street"

func press_bar(label: String) -> void:
	for child: Node in inventory.window.action_bar.get_children():
		var button := child as Button
		if button != null and button.text == label:
			button.pressed.emit()
			return
	check(false, "the bar has %s: %s" % [label, bar_labels()])

func walk_to(room: String) -> void:
	body_room = room
	inventory.process_frame_work(0.0)

func check_trading_buttons(here: bool, where: String) -> void:
	var labels: Array[String] = bar_labels()
	check(("Offer" in labels) == here and ("Sell" in labels) == here, "%s: Offer and Sell %s: %s" % [where, "shown" if here else "gone", labels])

func check_shop_left() -> void:
	var window: Variant = inventory.window
	inventory.open()
	carry([thing("a great helm"), thing("a loaf of bread", 3)])
	walk_to("smithy")
	window.select_item(window.cell_for("inventory", 0))
	check_trading_buttons(true, "in the shop")
	press_bar("Sell")
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.sell", "status": "done"})
	carry([thing("a loaf of bread", 3)])
	walk_to("street")
	check_trading_buttons(false, "after selling and leaving the shop")
	walk_to("smithy")
	check_trading_buttons(true, "back in the shop")
	window.select_item(window.cell_for("inventory", 0))
	var asked: int = trade_requests().size()
	press_bar("Offer")
	check(trade_requests().size() == asked + 1 and (trade_requests().back()[1] as Dictionary).get("action") == "shop.value",
		"Offer on the bar asks for shop.value: %s" % [trade_requests().slice(asked)])
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.value", "status": "done"})
	walk_to("inn")
	check_trading_buttons(false, "after an offer, in the inn")
	walk_to("smithy")
	window.select_item(window.cell_for("inventory", 0))
	window.transfer(drag_of("inventory", 0), window.sell_cell.target())
	check(not window.action_bar.visible, "a thing dropped on Sell leaves no bar for it")
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.sell", "status": "done"})
	inventory.operations.cancel()
	walk_to("street")

func check_next_shop() -> void:
	var window: Variant = inventory.window
	var sword: Dictionary = thing("a long sword")
	sword["condition"] = "dented"
	carry([sword, thing("a metal shield")])
	for round: Array in [[0, {"smithy": ["Mend"], "market": [], "armoury": []}], [1, {"smithy": [], "armoury": ["Resize"], "market": []}]]:
		walk_to("street")
		window.select_item(window.cell_for("inventory", round[0]))
		for shop: String in round[1]:
			walk_to(shop)
			check_trading_buttons(true, shop)
			var verbs: Array = bar_labels().filter(func(label: String) -> bool: return label in ["Mend", "Resize"])
			check(verbs == round[1][shop], "row %d in the %s: %s, wanted %s" % [round[0], shop, bar_labels(), round[1][shop]])
	walk_to("street")
	check_trading_buttons(false, "after the shops")

# -- The rest of 9.2's actions ---------------------------------------------------------------------

func menu_enabled(label: String) -> bool:
	var menu: PopupMenu = inventory.window.context_menu
	for i: int in range(menu.item_count):
		if menu.get_item_text(i) == label:
			return not menu.is_item_disabled(i)
	return false

## Chooses `label` in the menu of the `role` row at `index`; the commands it sent.
func choose(role: String, index: int, label: String) -> Array[String]:
	open_menu(role, index)
	var mark: int = link.sent.size()
	var id: int = menu_index(label)
	if id >= 100:
		inventory.window.run_quick_action(id - 100)
	inventory.window.context_menu.hide()
	var sent: Array[String] = since(mark)
	inventory.operations.cancel()
	return sent

func check_more_actions() -> void:
	state(7)
	wear([worn("a long sword", "wielded", "wielded"), worn("a grey whetstone", "belt", "worn on belt")])
	carry([thing("a small metal flask"), thing("an azure scroll"), thing("a leather sack")])
	check(choose("inventory", 0, "Pour out") == ["pour inventory.flask out"], "Pour out empties the vessel")
	check(choose("inventory", 1, "Recite") == ["recite inventory.scroll"], "Recite, on oneself")
	check(choose("inventory", 2, "Empty") == ["empty inventory.sack"], "Empty the sack")
	check(choose("equipment", 0, "Whet the wielded weapon") == ["whet"], "Whet on the wielded weapon")
	check(choose("equipment", 1, "Whet the wielded weapon") == ["whet"], "and on the whetstone")
	state(6)
	open_menu("inventory", 2)
	check(menu_has("Empty") and not menu_enabled("Empty") and menu_enabled("Open"), "an MMapper before version 7: Empty is off, Open on")
	inventory.window.context_menu.hide()
	state(0)

# -- FIX.1512: MUME counts what is carried anew after every change ----------------------------------

const WAYS: PackedStringArray = ["drop", "give", "put", "wear", "sell from the menu", "sell by a drag", "offer", "sell in the shop"]
const LISTED: Array[String] = ["a great helm", "a long sword", "a pot helm"]

func meant(selector: String) -> String:
	var word: String = selector.trim_prefix("inventory.")
	var nth: int = 1
	if "." in word:
		nth = int(word.get_slice(".", 0))
		word = word.get_slice(".", 1)
	for named: String in mume:
		if inventory.classifier.answers(named, word):
			nth -= 1
			if nth == 0:
				return named
	return ""

func mume_lists() -> void:
	carry(mume.map(func(named: String) -> Dictionary: return thing(named)))

func mume_lists_again() -> void:
	mume_lists()
	if items.carried_doubted:
		mume_lists()

func mume_gives(action: String, named: String) -> void:
	mume.push_front(named)
	feed("MMapper.Char.Item", {"action": action, "item": named, "text": "Ok."})

func mume_takes(action: String, named: String) -> void:
	mume.erase(named)
	feed("MMapper.Char.Item", {"action": action, "item": named, "text": "Ok."})

func deal(kind: String, named: String) -> void:
	if kind == "buy":
		mume.push_front(named)
	else:
		mume.erase(named)
	feed("MMapper.Shop.Deal", {"kind": kind, "keeper": "Angdil", "amount_copper": 136, "items": [named], "said": "Thanks."})

func words_sent(way: String, index: int, named: String) -> Array[String]:
	var window: Variant = inventory.window
	var mark: int = link.sent.size()
	var asked: int = trade_requests().size()
	match way:
		"drop":
			window.transfer(drag_of("inventory", index), {"role": "ground"})
		"give":
			window.transfer(drag_of("inventory", index), {"role": "recipient", "tab": "10"})
			window.leave_give()
		"put":
			window.drop(window.slot_cell("belt", 0), drag_of("inventory", index))
		"wear":
			var cell: Control = window.doll.hand("right") if named.ends_with("sword") else window.doll.cell("head")
			window.transfer(drag_of("inventory", index), cell.target())
		"sell from the menu":
			choose("inventory", index, "Sell")
		"sell by a drag":
			window.transfer(drag_of("inventory", index), window.sell_cell.target())
		"offer":
			inventory.ask_keeper("value", drag_of("inventory", index))
		"sell in the shop":
			for target: String in trade.shop.yours_controls.keys():
				if str(trade.shop.yours_controls[target]["item"]["name"]) == named:
					trade.shop.pick_yours(target)
					trade.shop.sell_ticked.pressed.emit()
					break
	var words: Array[String] = []
	for line: String in since(mark):
		words.append(line.get_slice(" ", 1))
	for request: Array in trade_requests().slice(asked):
		var payload: Dictionary = request[1]
		for word: Variant in payload.get("items", [payload.get("item")]):
			words.append(str(word))
		feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": payload["action"], "status": "done", "text": []})
	return words

func press_all(after: String, sure: Array[String], sure_in_shop: Array[String]) -> void:
	for way: String in WAYS:
		var went: Array[String] = []
		for index: int in range(inventory.model.inventory.size()):
			var named: String = str(inventory.model.inventory[index]["name"])
			for word: String in words_sent(way, index, named):
				check(meant(word) == named, "%s, then %s: %s is meant and MUME takes %s (%s)" % [after, way, named, meant(word), word])
				went.append(named)
		went.sort()
		var expected: Array[String] = (sure_in_shop if way == "sell in the shop" else sure).duplicate()
		expected.sort()
		check(went == expected, "%s, then %s: what may be named is %s: %s" % [after, way, expected, went])

func check_put_on_unasked() -> void:
	var gate: SessionGate = inventory.ctx.session.gate
	var fight_before: Callable = gate.room_fight_source
	var fighting: Array[bool] = [true]
	gate.room_fight_source = func() -> bool: return fighting[0]
	state(0)
	wear([worn("a ruby ring", "finger", "worn on finger"), worn("a long sword", "wielded", "wielded")])
	carry([thing("a jade ring"), thing("a grey cloak")])
	inventory.open()
	fighting[0] = false
	var mark: int = link.sent.size()
	feed("MMapper.Char.Item", {"action": "wear", "item": "a grey cloak", "slot": "about", "text": "You wear a grey cloak about your body."})
	inventory.request_fresh()
	check(not since(mark).has("equipment"), "a cloak put on leaves every worn thing its word: the equipment is not asked for: %s" % [since(mark)])
	fighting[0] = true
	feed("MMapper.Char.Item", {"action": "wear", "item": "a jade ring", "slot": "finger", "text": "You put a jade ring on your left finger."})
	var ring: Dictionary = drag_of("equipment", 0)
	check(inventory.command_for(ring, {"role": "inventory", "index": -1}).is_empty() and inventory.held_words(ring) == "Reading what you wear again…",
		"a second ring put on: no ring is taken off until the next list, and the window says why: %s" % inventory.held_words(ring))
	await create_timer(1.5).timeout
	check(not since(mark).has("equipment"), "nothing is asked in the fight: %s" % [since(mark)])
	fighting[0] = false
	await create_timer(0.3).timeout
	check(since(mark).has("equipment"), "after it the equipment is: %s" % [since(mark)])
	wear([worn("a ruby ring", "finger", "worn on finger"), worn("a jade ring", "finger", "worn on finger")])
	check(inventory.command_for(drag_of("equipment", 1), {"role": "inventory", "index": -1}) == "remove 2.ring", "listed again, the second ring is 2.ring")

	var pack: Dictionary = {"keyword": "backpack", "where": "used", "target": "equipment.backpack", "listingMode": "separate",
		"items": [thing("a pot helm"), thing("a rope")]}
	fighting[0] = true
	wear([worn("a leather backpack", "back", "worn on back")])
	carry([thing("a great helm")])
	feed("MMapper.Char.Container", pack)
	feed("MMapper.Char.Item", {"action": "put", "item": "a great helm", "container": "a leather backpack", "text": "You put a great helm in a leather backpack."})
	check(inventory.model.contents_unsure("used|backpack|1"), "a helm put beside another has no word")
	inventory.close()
	fighting[0] = false
	mark = link.sent.size()
	inventory.open()
	check(since(mark).has("look in equipment.backpack"), "closed and opened again, the window looks into the backpack: %s" % [since(mark)])
	feed("MMapper.Char.Container", pack)
	check(not inventory.model.contents_unsure("used|backpack|1"), "its list settles it")
	wear([])
	gate.room_fight_source = fight_before

func check_counted_anew() -> void:
	state(0)
	body_room = "market"
	inventory.open()
	inventory.window.sell_cell.visible = true
	wear([worn("a sable pouch", "belt", "worn on belt")])
	mume.assign(LISTED)
	mume_lists_again()
	trade.open_shop("Angdil")
	feed("MMapper.Trade.Operation", {"id": trade.state.current, "action": "shop.list", "status": "done"})
	trade.shop.show_tab("yours")
	var sword: Array[String] = ["a long sword"]
	var sword_and_pot: Array[String] = ["a long sword", "a pot helm"]
	var sword_and_great: Array[String] = ["a great helm", "a long sword"]
	var none: Array[String] = []
	var cases: Array[Array] = []
	for action: String in ["get", "receive", "remove"]:
		cases.append(["%s a helm" % action, mume_gives.bind(action, "a steel helm"), sword, sword])
	for action: String in ["wear", "put", "drop", "give"]:
		cases.append(["%s a helm" % action, mume_takes.bind(action, "a great helm"), sword_and_pot, sword_and_pot])
	cases.append(["one helm for another", swap_helms, sword, sword])
	cases.append(["a helm typed for", type_get.bind("observed"), sword, sword])
	cases.append(["a get nobody saw answered", type_get.bind("unknown"), none, none])
	cases.append(["a helm bought", deal.bind("buy", "a steel helm"), sword, sword])
	cases.append(["a helm sold", deal.bind("sell", "a great helm"), sword, sword_and_pot])
	cases.append(["one of two sold", sell_two.bind("refused", false), sword, sword_and_great])
	cases.append(["a sale without a clear answer", sell_two.bind("stopped", true), none, none])
	press_all("the list", LISTED, LISTED)
	for one: Array in cases:
		wear([worn("a sable pouch", "belt", "worn on belt"), worn("a steel helm", "head", "worn on head")])
		mume.assign(LISTED)
		mume_lists_again()
		var change: Callable = one[1]
		var sure: Array[String] = one[2]
		var sure_in_shop: Array[String] = one[3]
		change.call()
		press_all(str(one[0]), sure, sure_in_shop)
		check(items.carried_doubted and inventory.window.container_note.text == CharItemsScript.READING,
			"%s: the window says that it reads the list again: %s" % [one[0], inventory.window.container_note.text])
	mume_lists_again()
	press_all("the list again", mume, mume)
	one_sale_at_a_time()
	trade.close_all()
	body_room = "street"
	a_gain_between_two_copies()
	inventory.close()

func swap_helms() -> void:
	mume_takes("drop", "a great helm")
	mume_gives("get", "a steel helm")

func type_get(status: String) -> void:
	mume.push_front("a steel helm")
	var replies: Array[Dictionary] = []
	if status == "observed":
		replies.append({"action": "get", "item": "a steel helm", "text": "You get a steel helm."})
	answer("get helm", status, replies)

func sell_two(status: String, unanswered: bool) -> void:
	trade.sell_carried(["2.helm", "helm"])
	var id: String = trade.state.current
	deal("sell", "a pot helm")
	feed("MMapper.Trade.Operation", {"id": id, "action": "shop.sell", "status": status, "step": 2, "steps": 2, "reason": status,
		"text": [], "unanswered": unanswered})

func one_sale_at_a_time() -> void:
	mume.assign(LISTED)
	mume_lists_again()
	var before: int = trade_requests().size()
	inventory.sell_item(drag_of("inventory", 0))
	inventory.sell_item(drag_of("inventory", 0))
	inventory.sell_item(drag_of("inventory", 2))
	check(trade_requests().size() == before + 1, "a second Sell before the first is answered asks nothing: %s" % [trade_requests().slice(before)])
	var id: String = trade.state.current
	deal("sell", "a great helm")
	feed("MMapper.Trade.Operation", {"id": id, "action": "shop.sell", "status": "done", "text": []})
	inventory.sell_item(drag_of("inventory", 0))
	check(trade_requests().size() == before + 1, "nor does one for the helm that is gone, though another helm answers to its word")
	mume_lists_again()

func a_gain_between_two_copies() -> void:
	state(5)
	carry([thing("a loaf of bread", 2), thing("a long sword")])
	var mark: int = link.sent.size()
	inventory.window.transfer(drag_of("inventory", 0), {"role": "ground"})
	answer("drop bread", "observed", [{"action": "drop", "item": "a loaf of bread", "text": "You drop a loaf of bread."},
		{"action": "receive", "item": "a slice of bread", "text": "A baker gives you a slice of bread."}])
	check(since(mark) == ["drop bread"] and not inventory.operations.active, "bread received between two drops: the second is not sent: %s" % [since(mark)])
	check(inventory.window.status.text.contains("Something new came into your inventory"), "and the window says why: %s" % inventory.window.status.text)
	inventory.operations.cancel()
	state(0)

# -- FIX.819: looting from the window --------------------------------------------------------------
# A corpse lying here has Look in and Get all in the Ground drawer's menu; Look in opens its tab and asks for it; its
# listing (MMapper.Char.Container where "here", kept by RoomContents) fills the tab; a row dragged to the carried list
# sends `get <item> <corpse>` (the room menu's builder, SubjectVerbs.take_from()), onto the figure the get and then the
# wear the cell asks for; Get all on the tab and in the Ground menu `get all <corpse>`; a thing on the ground onto the
# figure: get, then wield. In a fight, with the ground's listing stale, a pickup goes at once by the Ground list's own
# word, and MUME's reply keeps the list right for the next one.

const CORPSE_TAB: String = "room|corpse"
var fighting: bool = false
var said: int = 0

func check_loot() -> void:
	inventory.ctx.session.gate.room_fight_source = func() -> bool: return fighting
	state(7)
	wear([])
	carry([])
	inventory.window.show()
	inventory.set_process(false)
	room()
	inventory.window.refresh()
	await settle()
	check_corpse()
	check_figure()
	check_get_all()
	check_ground_in_fight()
	check_bounded_containers()
	await check_waiting_look()
	state(0)

func note_reads_whole(when: String) -> void:
	for lap: int in 4:
		await process_frame
	var note: Label = inventory.window.container_note
	check(note.is_visible_in_tree() and note.size.x >= width_of(note.text),
		"%s: the note is read whole: '%s' needs %.0f, has %.0f" % [when, note.text, width_of(note.text), note.size.x])

func width_of(words: String) -> float:
	var note: Label = inventory.window.container_note
	return note.get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, note.get_theme_font_size("font_size")).x

func check_waiting_look() -> void:
	inventory.operations.cancel("")
	carry([thing("a small sack")])
	inventory.window.refresh()
	fighting = true
	var before: int = link.sent.size()
	inventory.window.choose_tab(inventory.window.tab_ids().find("carried|sack|1"), true)
	check(link.sent.size() > before and str(link.sent.back()).begins_with("examine "),
		"a tab the player opens in a fight is looked into at once: %s" % str(link.sent.slice(before)))
	inventory.process_frame_work(0.1)
	check(inventory.operations.active, "and the fight does not cancel the player's look")
	inventory.operations.cancel("")
	fighting = false
	inventory.window.choose_tab(0, false)
	inventory.model.invalidate_contents("carried|sack|1")
	inventory.dispatch("inventory", false)
	check(inventory.operations.active, "a read of the window's own is out")
	feed("MMapper.Char.Command", {"id": "beforesack", "command": "inventory", "status": "pending"})
	before = link.sent.size()
	inventory.window.choose_tab(inventory.window.tab_ids().find("carried|sack|1"), true)
	check(link.sent.size() == before and inventory.window.container_note.text == "Contents not loaded · waiting to look inside",
		"a tab opened while a read is out says it waits: %s" % inventory.window.container_note.text)
	await note_reads_whole("waiting")
	await snap("MAPEDIT.1777-waiting")
	for words: String in [CharItemsScript.READING, CharItemsScript.ASKING, CharItemsScript.PARTLY, CharItemsScript.UNRECOGNISED, CharItemsScript.UNANSWERED]:
		check(width_of(words) <= inventory.window.CARRIED_LEAST, "a note about what you carry fits the narrowest list: '%s' %.0f" % [words, width_of(words)])
	feed("MMapper.Char.Command", {"id": "beforesack", "status": "observed"})
	inventory.process_frame_work(0.1)
	check(link.sent.size() > before and str(link.sent.back()).begins_with("examine "), "and looks by itself once it may: %s" % str(link.sent.slice(before)))
	check(inventory.window.container_note.text == "Contents not loaded · looking inside…",
		"a look on its way says so: %s" % inventory.window.container_note.text)
	await note_reads_whole("looking")
<<<<<<< ours
	answer(str(link.sent.back()), "unknown", [], ["MMapper: command observation timed out; refresh before retrying."])
=======
	await snap("MAPEDIT.1777-looking")
	inventory.operations.tick(inventory.operations.deadline + 1)
>>>>>>> theirs
	check(not inventory.operations.active and inventory.window.container_note.text == "Not looked inside yet",
		"a look that is never answered no longer says it looks: %s" % inventory.window.container_note.text)
	await note_reads_whole("unanswered")
	await snap("MAPEDIT.1777-unanswered")
	inventory.window.choose_tab(0, false)
	inventory.model.set_container({"keyword": "sack", "where": "carried", "items": [], "closed": false, "listingMode": "grouped"})
	before = link.sent.size()
	inventory.window.choose_tab(inventory.window.tab_ids().find("carried|sack|1"), true)
	check(link.sent.size() == before and inventory.window.container_note.text == "Empty",
		"a container looked into and empty says Empty at once: %s" % inventory.window.container_note.text)
	await snap("MAPEDIT.1777-empty")
	inventory.model.set_container({"keyword": "sack", "where": "carried", "items": [thing("a ruby"), thing("a small key"), thing("a white mushroom")], "closed": false, "listingMode": "grouped"})
	inventory.window.refresh()
	await snap("MAPEDIT.1777-content")
	inventory.model.set_container({"keyword": "sack", "where": "carried", "items": [], "closed": true})
	inventory.window.update_storage_note()
	check(inventory.window.container_note.text == "Contents not loaded · container is closed",
		"a closed one says that is why: %s" % inventory.window.container_note.text)
	await note_reads_whole("closed")
	await snap("MAPEDIT.1777-closed")
	inventory.model.invalidate_contents("carried|sack|1")
	inventory.window.update_storage_note()
	check(inventory.window.container_note.text == "Not looked inside yet", "with no look out it claims none: %s" % inventory.window.container_note.text)
	inventory.load_shown_tab()
	check(link.sent.size() > before and str(link.sent.back()).begins_with("examine "), "and opening the window on that tab looks")
	inventory.operations.cancel("")
	inventory.window.choose_tab(0, false)

func check_bounded_containers() -> void:
	var clock := SessionClock.frozen_at(100000.0)
	var original: Callable = quiet.clock
	quiet.clock = clock.seconds
	quiet.stop()
	quiet.quiet = 5
	quiet.playing = true
	quiet.set_process(false)
	var before: int = link.sent.size()
	var results: Array[String] = []
	inventory.operations.completed.connect(func(status: String, _message: String) -> void: results.append(status))
	check(inventory.look_in(CORPSE_TAB) and quiet.out.get("text") == "examine corpse", "corpse is a bounded examination")
	var payload: Dictionary = link.frames.back()[1]
	check(payload.get("container") == true and payload.get("bracket") == true and not payload.has("auto"),
		"an explicit examination matches a container without becoming a background poll")
	corpse_listing()
	check(inventory.operations.active, "the middle listing alone does not release the command")
	quiet.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": quiet.out.get("id"), "text": "examine corpse",
		"processed": true, "complete": true, "status": "done"})
	check(results == ["observed"] and inventory.model.contents_complete(CORPSE_TAB), "confirmed corpse and final marker end the read")
	clock.advance(6.0)
	check(inventory.look_in(CORPSE_TAB, AutoCommands.SOURCE_INVENTORY), "automatic check starts")
	quiet.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": quiet.out.get("id"), "text": "examine corpse",
		"processed": true, "complete": false, "status": "failed"})
	check(results == ["observed", "unknown"] and not inventory.operations.active and not inventory.model.contents_complete(CORPSE_TAB),
		"processed without another listing leaves the old rows unconfirmed")
	check(link.sent.size() == before, "neither read also sent a plain command")
	clock.advance(6.0)
	carry([thing("a small pouch"), thing("a small pouch")])
	check(inventory.look_in("carried|pouch|2") and quiet.out.get("text") == "examine inventory.2.pouch", "second carried pouch")
	feed("MMapper.Char.Container", {"keyword": "pouch", "where": "carried", "target": "inventory.2.pouch",
		"listingMode": "separate", "items": [thing("a rope")]})
	quiet.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": quiet.out.get("id"), "text": "examine inventory.2.pouch",
		"processed": true, "complete": true, "status": "done"})
	check(inventory.model.contents_complete("carried|pouch|2") and results.back() == "observed", "second pouch confirmed")
	var saved: Dictionary = inventory.model.contents_of("carried|pouch|2").duplicate(true)
	for outcome: String in ["cancelled", "wrong", "timeout"]:
		clock.advance(6.0)
		check(inventory.look_in("carried|pouch|2"), "repeat pouch check")
		var target: String = "inventory.pouch" if outcome == "wrong" else "inventory.2.pouch"
		feed("MMapper.Char.Container", {"keyword": "pouch", "where": "carried", "target": target,
			"listingMode": "separate", "items": [thing("a dagger")]})
		if outcome == "cancelled":
			inventory.cancel_operation()
		quiet.receive(Protocol.MMAPPER_INPUT_REPLY, {"id": quiet.out.get("id"), "text": "examine inventory.2.pouch",
			"processed": true, "complete": true, "status": "failed" if outcome == "timeout" else "done"})
		check(inventory.model.contents_of("carried|pouch|2").get("items") == saved.get("items")
			and not inventory.model.contents_complete("carried|pouch|1"), "failed listing cannot replace either pouch: " + outcome)
	quiet.stop()
	quiet.playing = true
	quiet.quiet = 1
	quiet.clock = original
	quiet.set_process(true)

## FIX.921: with nothing worn (MUME's "You are using: Nothing.", an empty Char.Equipment) the window works as with
## anything worn: opened where MMapper confirms commands, its refresh asks the equipment, then the inventory, and ends;
## the carried things are listed, a drag onto the doll and the menu work. Where MMapper does not confirm, the same drag
## goes at once.
func check_nothing_worn() -> void:
	var window: Variant = inventory.window
	inventory.close()
	inventory.forget()
	inventory.set_process(true)
	state(7)
	inventory.open()
	var asked: Array[String] = []
	for lap: int in range(8):
		await settle(2)
		if quiet.out.get("text", "") == "inventory":
			asked.append("inventory")
			carry([thing("a pair of leather boots"), thing("a long sword"), thing("a loaf of bread")])
			continue
		if quiet.out.get("text", "") in ["look", "examine"]:
			answer_quiet("done", [])
			continue
		if not inventory.operations.active:
			break
		var command: String = inventory.operations.command
		asked.append(command)
		var id: String = "naked%d" % lap
		feed("MMapper.Char.Command", {"id": id, "command": command, "status": "pending"})
		if command == "equipment":
			feed("MMapper.Char.Equipment", {"owner": "you", "items": []})
		feed("MMapper.Char.Command", {"id": id, "status": "observed"})
	check(not inventory.operations.active and inventory._recovery_commands.is_empty() and asked.size() >= 2
		and asked[0] == "equipment" and asked[1] == "inventory", "nothing worn: the refresh on opening ends: %s" % [asked])
	check(inventory.model.equipment_known and inventory.model.equipment.is_empty() and window.equipment_note.text.is_empty()
		and inventory.model.inventory.size() == 3 and window.cell_for("inventory", 2) != null,
		"nothing worn: equipment known and empty, the three carried things listed")
	var mark: int = link.sent.size()
	window.transfer(drag_of("inventory", 0), window.doll.cell("feet").target())
	await settle()
	check(since(mark) == ["wear boots feet"], "nothing worn: a drag onto Feet wears the boots: %s" % [since(mark)])
	inventory.operations.cancel()
	open_menu("inventory", 1)
	check(menu_has("Wield") or menu_has("Wear"), "nothing worn: a carried thing has its menu")
	window.context_menu.hide()
	inventory.close()
	state(0)
	wear([])
	inventory.open()
	mark = link.sent.size()
	window.transfer(drag_of("inventory", 1), window.doll.hand("right").target())
	check(since(mark) == ["wield sword"], "nothing worn, unconfirmed: a drag onto the right Hand wields: %s" % [since(mark)])
	inventory.close()

func in_hands() -> Array[String]:
	var found: Array[String] = []
	for side: String in ["right", "left"]:
		var cell: Control = inventory.window.doll.hand(side)
		if not cell.item.is_empty() and not bool(cell.get("shared")):
			found.append(str(cell.item.get("name", "")) + ("?" if bool(cell.item.get("pending", false)) else ""))
	return found

func carried() -> Array[String]:
	var found: Array[String] = []
	for i: int in range(inventory.model.inventory.size()):
		var cell: Control = inventory.window.cell_for("inventory", i)
		if cell != null and not cell.item.is_empty():
			found.append(str(cell.item.get("name", "")) + ("?" if bool(cell.item.get("pending", false)) else ""))
	return found

func answer(command: String, status: String, replies: Array[Dictionary], lines: Array = []) -> void:
	serial += 1
	var id: String = "sync%d" % serial
	feed("MMapper.Char.Command", {"id": id, "command": command, "status": "pending"})
	for reply: Dictionary in replies:
		feed("MMapper.Char.Item", reply)
	feed("MMapper.Char.Command", {"id": id, "status": status, "replies": replies, "text": lines})

func drain() -> void:
	for lap: int in range(10):
		if inventory.operations.active and inventory.operations.command in ["equipment", "examine", "look"]:
			answer(inventory.operations.command, "observed", [])
		elif quiet.out.get("text", "") == "inventory":
			carry(items.inventory.duplicate(true))
		elif quiet.out.get("text", "") in ["look", "examine"]:
			answer_quiet("done", [])
		await settle(2)
		if not inventory.operations.active and lap > 1:
			return

func last_sent() -> String:
	return str(link.sent.back()) if not link.sent.is_empty() else ""

func check_sync() -> void:
	var window: Variant = inventory.window
	inventory.forget()
	state(7)
	wear([])
	carry([thing("a torch"), thing("a dagger")])
	inventory.open()
	await drain()
	check(carried() == ["a torch", "a dagger"] and in_hands().is_empty(), "sync: a torch and a dagger carried: %s %s" % [carried(), in_hands()])

	window.transfer(drag_of("inventory", 0), window.doll.hand("left").target())
	check(last_sent() == "hold torch", "sync: the torch onto a Hand holds it: %s" % last_sent())
	check(in_hands() == ["a torch?"] and carried() == ["a dagger"], "sync: the torch shows in the Hand at once, pending: %s %s" % [in_hands(), carried()])
	answer("hold torch", "observed", [{"action": "hold", "item": "a torch", "text": "You hold a torch."}])
	check(in_hands() == ["a torch"] and carried() == ["a dagger"], "sync: MUME's answer settles it without a listing: %s %s" % [in_hands(), carried()])
	check(not inventory.operations.active, "sync: nothing waits after the answer")

	window.transfer(drag_of("inventory", 0), window.doll.hand("right").target())
	check(last_sent() == "wield dagger", "sync: the dagger onto the other Hand wields it: %s" % last_sent())
	check(in_hands().has("a dagger?") and carried().is_empty(), "sync: the dagger shows at once, pending: %s %s" % [in_hands(), carried()])
	answer("wield dagger", "refused", [{"action": "refused", "item": "a dagger", "text": "You can't wield a dagger."}], ["You can't wield a dagger."])
	check(in_hands() == ["a torch"] and carried() == ["a dagger"], "sync: a refusal puts it back: %s %s" % [in_hands(), carried()])

	window.transfer(drag_of("equipment", 0), {"role": "inventory", "index": -1})
	check(last_sent() == "remove torch", "sync: the torch back to the carried list removes it: %s" % last_sent())
	check(in_hands().is_empty() and carried() == ["a torch?", "a dagger"], "sync: it shows carried at once, pending: %s %s" % [in_hands(), carried()])
	answer("remove torch", "observed", [{"action": "remove", "item": "a torch", "text": "You stop using a torch."}])
	check(in_hands().is_empty() and carried() == ["a torch", "a dagger"], "sync: and settles on MUME's answer: %s %s" % [in_hands(), carried()])

	window.transfer(drag_of("inventory", 0), window.doll.hand("left").target())
	answer("hold torch", "observed", [{"action": "light", "item": "a torch", "text": "You light a torch."}])
	check(in_hands() == ["a torch"] and carried() == ["a dagger"], "sync: another wording of the reply settles the move once: %s %s" % [in_hands(), carried()])
	carry([thing("a dagger")])

	window.transfer(drag_of("equipment", 0), {"role": "inventory", "index": -1})
	inventory.close()
	check(inventory.model.equipment.size() == 1 and inventory.model.inventory.size() == 1, "sync: closing before the answer puts the shown move back: %s" % [inventory.model.equipment])
	feed("MMapper.Char.Item", {"action": "remove", "item": "a torch", "text": "You stop using a torch."})
	inventory.open()
	check(in_hands().is_empty() and carried() == ["a torch", "a dagger"], "sync: a reply arriving while closed shows on reopening, once: %s %s" % [in_hands(), carried()])
	check(inventory.operations.active and inventory.operations.command == "equipment", "sync: reopening asks for the equipment: %s" % inventory.operations.command)
	window.transfer(drag_of("inventory", 0), window.doll.hand("left").target())
	check(in_hands() == ["a torch?"] and carried() == ["a dagger"], "sync: a move queued behind that read shows at once: %s %s" % [in_hands(), carried()])
	await drain()
	check(last_sent() == "hold torch" and in_hands() == ["a torch?"] and carried() == ["a dagger"], "sync: it goes once the read ends, shown once: %s %s %s" % [last_sent(), in_hands(), carried()])
	answer("hold torch", "observed", [{"action": "hold", "item": "a torch", "text": "You hold a torch."}])
	check(in_hands() == ["a torch"] and carried() == ["a dagger"], "sync: and settles: %s %s" % [in_hands(), carried()])
	await drain()
	inventory.dispatch("equipment", false)
	window.transfer(drag_of("equipment", 0), {"role": "inventory", "index": -1})
	check(in_hands().is_empty() and carried() == ["a torch?", "a dagger"], "sync: a removal queued behind a read shows at once: %s %s" % [in_hands(), carried()])
	inventory.ctx.session.gate.question_asked.emit()
	check(in_hands() == ["a torch"] and carried() == ["a dagger"], "sync: MUME asks a question: the unsent move is put back: %s %s" % [in_hands(), carried()])
	check(window.status.text.begins_with("Not sent: MUME asks a question"), "sync: and the window says so: %s" % window.status.text)
	await drain()
	check(last_sent() != "remove torch" and in_hands() == ["a torch"], "sync: nor does it go after the read: %s %s" % [last_sent(), in_hands()])

	window.enter_give({"id": 7, "name": "the cityguard", "word": "cityguard"}, {})
	if not window.give_item.is_connected(inventory.give_item):
		window.give_item.connect(inventory.give_item)
	inventory.dispatch("equipment", false)
	window.select_item(window.cell_for("inventory", 0))
	inventory.ctx.session.gate.question_asked.emit()
	check(window.give_receipt.text.begins_with("Not sent") and carried() == ["a dagger"], "sync: MUME asks a question: the queued gift is not called sent: %s %s" % [window.give_receipt.text, carried()])
	await drain()
	window.select_item(window.cell_for("inventory", 0))
	check(last_sent() == "give dagger cityguard", "sync: give mode gives the dagger: %s" % last_sent())
	check(carried().is_empty(), "sync: the given dagger leaves the list at once: %s" % [carried()])
	answer("give dagger cityguard", "observed", [{"action": "give", "item": "a dagger", "other": "the cityguard", "text": "You give a dagger to the cityguard."}])
	check(carried().is_empty(), "sync: and stays gone on MUME's answer: %s" % [carried()])
	feed("MMapper.Char.Item", {"action": "receive", "item": "a dagger", "other": "The cityguard", "text": "The cityguard gives you a dagger."})
	check(carried() == ["a dagger"], "sync: a mob handing it back shows it back at once: %s" % [carried()])
	check(window.status.text.contains("gives you a dagger") and window.give_receipt.text.contains("gives you a dagger"),
		"sync: and its line is in the window and on the receipt: %s / %s" % [window.status.text, window.give_receipt.text])
	await check_gift_during_read()
	window.leave_give()
	inventory.close()

	inventory.open()
	var first: String = inventory.operations.command
	check(inventory.operations.active and not first.is_empty(), "sync: opening reads: %s" % first)
	answer(first, "ambiguous", [])
	check(not inventory.operations.active, "sync: a read overlapped by another command ends")
	await create_timer(InventoryScript.ASK_GAP_MS / 1000.0 + 0.3).timeout
	await settle(2)
	check(inventory.operations.active and inventory.operations.command == first, "sync: the overlapped read goes again without a reopen: %s" % inventory.operations.command)
	inventory.operations.cancel()
	check(not inventory.operations.active, "sync: a cancelled read ends")
	await create_timer(InventoryScript.ASK_GAP_MS / 1000.0 + 0.3).timeout
	await settle(2)
	check(inventory.operations.active and inventory.operations.command == first, "sync: the cancelled read goes again without a reopen: %s" % inventory.operations.command)
	serial += 1
	feed("MMapper.Char.Command", {"id": "sync%d" % serial, "command": first, "status": "pending"})
	wear([])
	carry([thing("a dagger"), thing("a torch"), thing("a loaf of bread")])
	feed("MMapper.Char.Command", {"id": "sync%d" % serial, "status": "observed"})
	check(in_hands().is_empty() and carried() == ["a dagger", "a torch", "a loaf of bread"], "sync: the changed listing shows without a reopen: %s %s" % [in_hands(), carried()])
	inventory.close()

func gifts_since(from: int) -> Array[String]:
	return since(from).filter(func(line: String) -> bool: return line.begins_with("give "))

func queue_gift() -> int:
	await drain()
	inventory.dispatch("equipment", false)
	var mark: int = link.sent.size()
	inventory.window.select_item(inventory.window.cell_for("inventory", 0))
	check(inventory.window.give_receipt.is_pending() and gifts_since(mark).is_empty(),
		"queued gift: during a read it waits, not called sent: %s %s" % [inventory.window.give_receipt.text, gifts_since(mark)])
	return mark

func check_gift_during_read() -> void:
	var window: Variant = inventory.window
	var chars: RoomChars = inventory.ctx.session.room_chars
	var guard: Dictionary = {"id": 7, "name": "the cityguard", "type": "npc"}
	chars.apply_set([guard])
	var mark: int = await queue_gift()
	await drain()
	check(gifts_since(mark) == ["give dagger cityguard"], "queued gift: it goes once when the read ends: %s" % [gifts_since(mark)])
	answer("give dagger cityguard", "observed", [{"action": "give", "item": "a dagger", "other": "the cityguard", "text": "You give a dagger to the cityguard."}])
	check(window.give_receipt.state == ActionReceipt.DONE, "queued gift: and MUME's answer settles it: %s" % window.give_receipt.text)
	await drain()
	check(gifts_since(mark) == ["give dagger cityguard"], "queued gift: and not a second time: %s" % [gifts_since(mark)])

	carry([thing("a dagger")])
	mark = await queue_gift()
	chars.apply_set([])
	await drain()
	check(gifts_since(mark).is_empty() and window.give_receipt.text.begins_with("Not sent"),
		"queued gift: the person left, nothing goes and the receipt says so: %s %s" % [window.give_receipt.text, gifts_since(mark)])

	chars.apply_set([guard])
	carry([thing("a dagger")])
	mark = await queue_gift()
	carry([thing("a torch")])
	await drain()
	check(gifts_since(mark).is_empty() and window.give_receipt.text.begins_with("Not sent"),
		"queued gift: the item changed, nothing goes and the receipt says so: %s %s" % [window.give_receipt.text, gifts_since(mark)])

	carry([thing("a dagger")])
	mark = await queue_gift()
	answer("equipment", "ambiguous", [])
	check(gifts_since(mark).is_empty() and window.give_receipt.text.begins_with("Not sent"),
		"queued gift: the read fails, nothing goes and the receipt says so: %s %s" % [window.give_receipt.text, gifts_since(mark)])
	await drain()
	check(gifts_since(mark).is_empty(), "queued gift: nor later: %s" % [gifts_since(mark)])
	chars.apply_set([])
	carry([thing("a dagger")])

## The commands sent since the last call.
func fresh() -> Array[String]:
	var new: Array[String] = link.sent.slice(said)
	said = link.sent.size()
	return new

## MMapper's confirmation of the command in flight, with MUME's replies.
func confirm(id: String, replies: Array = []) -> void:
	feed("MMapper.Char.Command", {"id": id, "command": inventory.operations.command, "status": "pending"})
	for reply: Dictionary in replies:
		feed("MMapper.Char.Item", reply)
	feed("MMapper.Char.Command", {"id": id, "status": "observed", "replies": replies})

func room() -> void:
	feed("MMapper.Room.Contents", {"serverId": 1, "seen": true, "entered": true, "objects": [
		{"index": 0, "name": "the corpse of an orc", "line": "The corpse of an orc is lying here.", "count": 1,
			"container": true, "keyword": "corpse", "target": "corpse"},
		{"index": 1, "name": "a long sword", "line": "A long sword lies here.", "count": 1},
		{"index": 2, "name": "a long sword", "line": "A long sword lies here.", "count": 1},
		{"index": 3, "name": "a metal helmet", "line": "A metal helmet lies here.", "count": 1}]})

func corpse_listing() -> void:
	feed("MMapper.Char.Container", {"keyword": "corpse", "where": "here", "closed": false, "target": "corpse",
		"listingMode": "separate", "contentsKnown": true, "items": [
			{"name": "a gold ring", "count": 1, "text": "a gold ring"},
			{"name": "a silver ring", "count": 1, "text": "a silver ring"}]})

func drag(source: Dictionary, target: Dictionary) -> Array[String]:
	var data: Dictionary = source.duplicate(true)
	data["kind"] = "mume_item"
	fresh()
	if inventory.window.can_transfer(data, target):
		inventory.window.transfer(data, target)
	return fresh()

func ground_row(index: int) -> Dictionary:
	return {"role": "ground", "index": index, "name": str(inventory.window.ground_items[index].get("name", ""))}

func corpse_row(index: int) -> Dictionary:
	var listed: Array = inventory.model.contents_of(CORPSE_TAB).get("items", [])
	return {"role": "container", "tab": CORPSE_TAB, "index": index, "name": str(listed[index].get("name", "")) if index < listed.size() else ""}

func usable_id(label: String) -> int:
	var menu: PopupMenu = inventory.window.context_menu
	for i: int in range(menu.item_count):
		if menu.get_item_text(i) == label and not menu.is_item_disabled(i):
			return menu.get_item_id(i)
	return -1

## Chooses `label` in the Ground row's menu; the commands it sent.
func choose_on_ground(index: int, label: String) -> Array[String]:
	inventory.window.select_item(inventory.window.cell_for("ground", index))
	inventory.window.show_actions_menu()
	var id: int = usable_id(label)
	inventory.window.context_menu.hide()
	fresh()
	if id >= 100:
		inventory.window.run_quick_action(id - 100)
	return fresh()

## The corpse in the Ground drawer: Look in opens its tab, its listing fills it, a row to the carried list is a get.
func check_corpse() -> void:
	var window: Variant = inventory.window
	check(window.ground_items.size() == 4 and bool(window.ground_items[0].get("container", false)), "the corpse lies in the Ground drawer")
	check(choose_on_ground(0, "Look in") == ["examine corpse"], "Look in on the corpse asks for it by its target")
	check(window.shown_tab == CORPSE_TAB and window.tab_title(inventory.model.tab_of(CORPSE_TAB)) == "Corpse",
		"and its tab, Corpse, stands open: %s" % window.shown_tab)
	confirm("look")
	corpse_listing()
	await_deferred()
	var listed: Array = inventory.model.contents_of(CORPSE_TAB).get("items", [])
	check(listed.size() == 2 and str(listed[1].get("name")) == "a silver ring", "the corpse's listing (where here) fills its tab: %s" % [listed])
	check(drag(corpse_row(1), {"role": "inventory", "index": -1}) == ["get 2.ring corpse"],
		"a row dragged to the carried list is taken from the corpse, numbered as MUME counts")
	inventory.operations.cancel()
	feed("MMapper.Char.Item", {"action": "get", "item": "a silver ring", "container": "the corpse of an orc"})
	check(not inventory.model.tab_of(CORPSE_TAB).is_empty(), "the corpse's tab stays after a get from it")
	check_corpse_renumbered()

func check_corpse_renumbered() -> void:
	corpse_listing()
	await_deferred()
	var held: Array = inventory.model.contents_of(CORPSE_TAB).get("items", [])
	var sent_before: Array[String] = fresh()
	inventory.room_contents.leave_corpse("The corpse of a wolf is lying here.", inventory.room_contents.server_id)
	await_deferred()
	check(inventory.window.shown_tab == "room|2.corpse", "the open tab stays with its corpse as another falls first: %s" % inventory.window.shown_tab)
	check(held.size() == 2 and inventory.model.contents_of("room|2.corpse").get("items", []).size() == 2, "and still shows what lies in it")
	check(inventory.model.tab_of(CORPSE_TAB).is_empty(), "the new corpse has no tab of its own unasked")
	check(fresh().is_empty() and sent_before.is_empty(), "and nothing is asked of MUME for it")
	room()
	await_deferred()
	inventory.window.shown_tab = CORPSE_TAB

func window_status() -> String:
	return inventory.window.status.text

func await_deferred() -> void:
	# The tab follows RoomContents a frame later (it may hear the listing after CharItems).
	inventory.refresh_room_tabs()

## A corpse's row and a ground thing dropped on the figure: get first, then the wear or wield the cell asks for.
func check_figure() -> void:
	corpse_listing()
	await_deferred()
	var first: Array[String] = drag(corpse_row(0), {"role": "equipment", "slot": "finger"})
	check(first == ["get ring corpse"], "a corpse's ring onto the figure's finger is first got: %s" % [first])
	confirm("get-ring", [{"action": "get", "item": "a gold ring", "container": "the corpse of an orc"}])
	check(fresh() == ["equipment"], "then the equipment is read")
	confirm("eq")
	feed("MMapper.Char.Equipment", {"owner": "you", "items": []})
	check(fresh() == ["inventory"], "and the carried list")
	feed("MMapper.Char.Inventory", {"owner": "you", "peek": false, "items": [{"name": "a gold ring", "count": 1, "text": "a gold ring"}]})
	confirm("inv")
	check(fresh() == ["wear ring finger"], "then it is worn where it was dropped")
	confirm("wear", [{"action": "wear", "item": "a gold ring", "slot": "finger"}])
	check(not inventory.operations.active, "the move is done")
	carry([thing("a gold ring")])
	corpse_listing()
	await_deferred()
	drag(corpse_row(0), {"role": "equipment", "slot": "finger"})
	confirm("get-cut", [{"action": "get", "item": "a gold ring", "container": "the corpse of an orc"}])
	confirm("eq-cut")
	fresh()
	feed("MMapper.Char.Inventory", {"owner": "you", "peek": false, "complete": false, "items": [thing("a loaf of bread")]})
	confirm("inv-cut")
	check(fresh().is_empty() and not inventory.operations.active,
		"with the carried list cut, the ring carried before is not worn in its place: %s" % window_status())
	carry([thing("a gold ring")])
	# The doll's own drop path, as a drag onto the figure arrives (EquipmentDoll.figure_cell()).
	var doll: Variant = inventory.window.doll
	var data: Dictionary = ground_row(1)
	data["kind"] = "mume_item"
	fresh()
	var cell: Control = doll.figure_cell(data)
	check(cell != null and inventory.window.can_drop(cell, data), "the figure takes a sword from the ground")
	if cell != null:
		inventory.window.drop(cell, data)
	check(fresh() == ["get sword"], "a sword on the ground dropped on the figure is first picked up")
	confirm("get-sword", [{"action": "get", "item": "a long sword"}])
	check(fresh() == ["equipment"], "then the equipment is read")
	confirm("eq2")
	check(fresh() == ["inventory"], "and the carried list")
	feed("MMapper.Char.Inventory", {"owner": "you", "peek": false, "items": [{"name": "a long sword", "count": 1, "text": "a long sword"}]})
	confirm("inv2")
	var last: Array[String] = fresh()
	check(last.size() == 1 and last[0].begins_with("wield sword"), "then wielded: %s" % [last])
	inventory.operations.cancel()

## Get all: on the corpse's tab, and in the Ground drawer's menu on it.
func check_get_all() -> void:
	corpse_listing()
	await_deferred()
	inventory.operations.cancel()
	fresh()
	check(inventory.get_all(CORPSE_TAB) and fresh() == ["get all corpse"], "Get all on the corpse's tab")
	inventory.operations.cancel()
	# A recovery still waiting (the fight holds the window's own reads) does not hold the player's Get all.
	inventory.schedule_recovery("after a move")
	check(inventory.get_all(CORPSE_TAB) and fresh() == ["get all corpse"],
		"nor does a refresh still waiting")
	inventory.operations.cancel()
	check(choose_on_ground(0, "Get all") == ["get all corpse"], "and Get all in the Ground drawer's menu on the corpse")
	inventory.operations.cancel()

## In a fight, with the ground's listing stale: pickups go at once, and MUME's replies keep the Ground list right.
func check_ground_in_fight() -> void:
	room()
	fighting = true
	check(inventory.ctx.session.gate.fight_in_room() and not inventory.may_speak(), "(a fight: the window's own reads wait)")
	# A refusal leaves the ground's listing stale (the window would look again once it may).
	feed("MMapper.Char.Item", {"action": "refused", "text": "You can't carry that much weight."})
	var first: Array[String] = drag(ground_row(2), {"role": "inventory", "index": -1})
	check(first == ["get 2.sword"], "the second sword is picked up at once, in a fight: %s" % [first])
	confirm("get-2", [{"action": "get", "item": "a long sword"}])
	check(inventory.window.ground_items.size() == 3, "MUME's reply takes it off the Ground list")
	check(not inventory.request_ground(), "(no room listing is asked for in the fight)")
	var next: Array[String] = drag(ground_row(1), {"role": "inventory", "index": -1})
	check(next == ["get sword"], "the next pickup goes at once too, named as the list is now: %s" % [next])
	confirm("get-1", [{"action": "get", "item": "a long sword"}])
	check(drag(ground_row(1), {"role": "inventory", "index": -1}) == ["get helmet"], "and the helmet after it")
	inventory.operations.cancel()
	check(choose_on_ground(0, "Look in") == ["examine corpse"], "the player's Look in goes in a fight")
	inventory.operations.cancel()
	fighting = false
