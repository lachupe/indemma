# tier: fast
extends "res://tests/test_support.gd"

const View = preload("res://src/runtime/hud/inventory_window.gd")
const Demo = preload("res://tests/inventory_fixture.gd")
var view: View
var demo: Demo
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks_run += 1
	if not ok:
		failures += 1
		push_error(message)

func move(from: Control, to: Control) -> void:
	var data: Dictionary = from.source()
	data.kind = "mume_item"
	check(to._can_drop_data(Vector2.ZERO, data), "drop should be accepted: %s -> %s" % [data, to.target()])
	to._drop_data(Vector2.ZERO, data)

func run() -> void:
	view = View.new()
	root.add_child(view)
	view.storage.grid_mode = false
	demo = Demo.new(view)
	view.visible = true
	await process_frame
	check(view.doll is EquipmentDoll and view.slot_cell("wielded") == view.doll.hand("right")
		and view.slot_cell("wielded").item.name == "a long sword", "the fixture's sword in the right Hand")
	var pickup: Dictionary = view.cell_for("ground", 0).source()
	pickup.kind = "mume_item"
	check(not view.can_transfer(pickup, view.slot_cell("head").target()), "ground requires pickup before equip")
	check(not view.can_transfer(pickup, {"role": "container", "tab": "used|pouch|1"}), "ground cannot go directly into pouch")
	move(view.cell_for("ground", 0), view.inventory_target)
	move(view.cell_for("inventory", view.model.inventory.size() - 1), view.slot_cell("head"))
	check(view.slot_cell("head").item.name == "a metal helmet", "ground helmet equipped")
	move(view.slot_cell("head"), view.inventory_target)
	check(view.model.inventory.back().name == "a metal helmet", "helmet removed to inventory")
	move(view.cell_for("inventory", 6), view.ground_target)
	check(view.ground_items.back().name == "a metal helmet", "helmet dropped")
	move(view.cell_for("ground", 0), view.inventory_target)
	move(view.cell_for("inventory", view.model.inventory.size() - 1), view.slot_cell("across_back"))
	check(view.slot_cell("across_back").item.name == "a quiver", "quiver occupies across back")
	check(view.model.inventory.back().name == "a longbow", "replaced bow is carried")
	view.choose_tab(view._tab_ids.find("used|pouch|1"), false)
	move(view.storage.cell_for(0), view.inventory_target)
	check(view.model.inventory.back().name == "a lembas wafer", "pouch to inventory")
	var from: Control = view.cell_for("inventory", view.model.inventory.size() - 1)
	var data: Dictionary = from.source()
	data.kind = "mume_item"
	check(not demo.demo_can_drop(data, {"role": "recipient", "tab": "mira"}), "absent group member refuses drops")
	demo.demo_drop(data, {"role": "recipient", "tab": "linn"})
	check(demo.received.linn[0].name == "a lembas wafer", "give recorded locally")
	check(view.present_people().size() == 83, "only present recipients are listed")
	check(view.present_people()[0].group and view.present_people()[1].group, "group members first")
	check(view.present_people()[2].kind == "player" and view.present_people()[3].kind == "mob", "players before mobs")
	view.hide_mobs.button_pressed = true
	check(view.room_browser.entries.size() == 3, "hide mobs keeps present group and players")
	view.hide_mobs.button_pressed = false
	view.choose_tab(view._tab_ids.find("used|backpack|1"), false)
	await process_frame
	check(view.storage.entries.size() == 323, "large backpack fixture loaded")
	check(view.storage.pool.size() < 40, "list virtualizes hundreds of entries")
	view.search.text = "sample 317"
	view.filter_storage()
	check(view.storage.order.size() == 1, "search isolates a late entry")
	var original: int = view.storage.order[0]
	var original_name: String = view.storage.entries[original].name
	var row: Control = view.storage.cell_for(original)
	check(row.source().index == original and original > 300, "filter preserves original index")
	view.select_item(row)
	view.open_destinations("move")
	view.destination_search.text = "Inventory"
	view.filter_destinations()
	check(view.shown_destinations.size() == 1, "searchable move destination")
	view.destination_list.select(0)
	view.commit_destination()
	check(view.model.inventory.back().name == original_name, "menu moves the original item, not visible row zero")
	view.search.text = ""
	view.sorting.select(1)
	view.filter_storage()
	check(view.storage.order[0] != 0, "alphabetic sort changes display order")
	view.storage.grid_mode = true
	view.storage.rebuild()
	view.storage.cell_for(view.storage.order.back())
	check(view.storage.pool.size() < 140, "grid also virtualizes")
	view.storage.grid_mode = false
	view.storage.rebuild()
	# Ground focus uses the full browser, its toolbar, and original source identities.
	view.search.text = "sample 010"
	view.filter_storage()
	var previous_tab: String = view.shown_tab
	var previous_split: int = view.split.split_offset
	view.ground_maximize.pressed.emit()
	await process_frame
	await process_frame
	check(view.ground_maximized and not view.ground_panel.visible, "maximize hides the split ground panel")
	check(view.storage.role == "ground" and view.storage.size.y >= view.split.size.y - 2, "Ground fills the storage area")
	check(view.ground_restore.visible and view._tab_ids[0] == "", "restore and Inventory drop tab remain available")
	view.search.text = "helmet"
	view.filter_storage()
	check(view.storage.order.size() == 1, "maximized Ground search filters its own items")
	var ground_index: int = view.storage.order[0]
	var ground_data: Dictionary = view.storage.cell_for(ground_index).source()
	ground_data.kind = "mume_item"
	check(ground_data.role == "ground" and ground_data.index == ground_index, "focused row retains ground location")
	view.ground_restore.pressed.emit()
	await process_frame
	await process_frame
	check(not view.ground_maximized and view.shown_tab == previous_tab, "restore returns to previous container")
	check(view.search.text == "sample 010" and view.split.split_offset == previous_split, "restore preserves filter and divider")
	view.maximize_ground()
	check(view.search.text == "helmet", "Ground keeps its own search")
	await process_frame
	# With Ground's tab chosen the clipped bar scrolls the first tabs out of sight; a player scrolls it back to drop.
	view.tab_bar.ensure_tab_visible(0)
	var inventory_tab_point: Vector2 = view.tab_bar.get_tab_rect(0).get_center()
	check(view._can_drop_tab(inventory_tab_point, ground_data), "Inventory tab accepts a filtered Ground item")
	view._drop_tab(inventory_tab_point, ground_data)
	check(view.model.inventory.back().name == "a metal helmet", "tab drop moves the right Ground item")
	check(not view.ground_maximized, "hovering destination tab restores storage")
	# A source captured before a listing changed must not target its replacement.
	var stale: Dictionary = view.cell_for("inventory", 0).source()
	stale.kind = "mume_item"
	view.model.inventory[0] = demo.entry("a different item")
	check(not view.can_transfer(stale, {"role": "ground"}), "stale source rejected")
	await process_frame
	await process_frame
	var storage_height: float = view.storage.size.y
	view.ground_toggle.button_pressed = false
	view.ground_toggle.pressed.emit()
	check(not view.ground_content.visible, "ground collapses")
	await process_frame
	await process_frame
	check(view.storage.size.y > storage_height, "collapsed ground returns space to storage")
	# Presentation stacking must never reorder the underlying observations or merge containers.
	view.search.text = ""
	view.model.set_inventory([
		{"name": "a flask of miruvor", "count": 1, "condition": null, "flags": [], "handle": "s:0"},
		{"name": "a flask of miruvor", "count": 3, "condition": null, "flags": [], "handle": "s:1"},
		{"name": "a flask of miruvor", "count": 1, "condition": "cracked", "flags": []},
		{"name": "a flask of miruvor", "count": 1, "condition": null, "flags": ["it glows blue"]},
		{"name": "a leather backpack", "count": 1},
		{"name": "a leather backpack", "count": 1}])
	view.storage.stack_mode = true
	view.choose_tab(0, false)
	check(view.storage.entries.size() == 6 and view.storage.order.size() == 5, "identical objects stack but conditions, flags and containers stay distinct")
	check(view.storage.visible_quantity() == 8, "counts sum across server groups and repeated rows")
	var stack_cell: Control = view.storage.cell_for(0)
	check(stack_cell.item.count == 4 and stack_cell.source().observed_item.count == 1, "display count differs from original drag observation")
	check(view.model.inventory[0].count == 1 and view.model.inventory[1].handle == "s:1", "stacking preserves raw observations")
	var stack_drag: Dictionary = stack_cell.source()
	stack_drag.kind = "mume_item"
	check(view.can_transfer(stack_drag, {"role": "ground"}), "stack drag passes stale-source validation")
	view.storage.stack_mode = false
	view.storage.rebuild()
	check(view.storage.order.size() == 6 and view.storage.cell_for(1).source().index == 1, "separate view restores each original row")
	view.destination_dialog.hide()
	view.queue_free()
	demo = null
	await process_frame
	await process_frame
	print("Inventory visual smoke: %d failures" % failures)
	end_test(1 if failures else 0)
