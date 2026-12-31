# tier: fast
extends "res://tests/test_support.gd"

# FEAT.434 (the dialogs review page 4): the inventory and the character sheet laid out by task, on the fixture's
# inventory and a bare character sheet, with no game.
#
# The inventory: the doll beside the carried list in every size, tab and state (FIX.820); the Ground drawer names its count;
# Get all names its count and container first, the keyword dialog its keyword and container; the chooser names its
# source in the title, "source → destination" once one is chosen, and its action by what it does (Wear here, Move
# here, Pour here, Give N); Cancel remaining names the steps left. The loot dialog's Grab all names how many it takes,
# fixtures not counted, under the list that scrolls. The character sheet: the lead block names the character, level,
# class and race beside the pools' meters; the columns stand under it and fold when narrow; figures are meters,
# tiles and key/value rows; only a part not fresh shows its dot and the line beside Refresh names the parts out of
# date; a press that asks waits for the reply.
#
#   ./run.sh --headless --script tests/inventory_layout_smoke.gd

const View = preload("res://src/runtime/hud/inventory_window.gd")
const Demo = preload("res://tests/inventory_fixture.gd")
const Sheet = preload("res://src/runtime/hud/character_sheet_window.gd")

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await inventory_by_width()
	await ground_share()
	chooser_words()
	loot_count()
	await sheet_by_task()
	end_test(1 if failed else 0)

func inventory_by_width() -> void:
	var view := View.new()
	root.add_child(view)
	Demo.new(view)
	view.visible = true
	await settle()
	# FIX.820 (the user, 2026-12-03: "I wanted character silhoute to always be there"): the doll beside the carried
	# list in every size, tab and state; no Equipment / Carried switch. The smallest window and the largest, each tab,
	# give mode and the open Room drawer.
	for extent: Vector2 in [view.get_combined_minimum_size(), Vector2(1500, 1000)]:
		view.size = extent
		await settle()
		check(view.shows_equipment() and view.shows_carried(), "%s: the doll beside the carried list" % extent)
		check(view.doll.size.x >= EquipmentDoll.DESIGN.x * View.DOLL_LEAST - 1.0, "%s: the doll at its least or more: %s" % [extent, view.doll.size])
		for at: int in range(view.tab_bar.tab_count):
			view.choose_tab(at, false)
			await settle()
			check(view.shows_equipment(), "%s, tab %s: the doll stays" % [extent, view.tab_bar.get_tab_title(at)])
		view.show_tab("")
	check(view.get_combined_minimum_size().x <= EquipmentDoll.DESIGN.x * View.DOLL_LEAST + View.BODY_GAP + View.CARRIED_LEAST + 40.0,
		"the window is as narrow as the doll and the list at their least: %s" % view.get_combined_minimum_size())
	view.enter_give({"id": "linn", "name": "Linn", "word": "linn"})
	await settle()
	check(view.shows_equipment() and view.shows_carried(), "give mode keeps the doll")
	view.leave_give()
	view.room_button.button_pressed = true
	await settle()
	check(view.shows_equipment() and view.shows_carried() and view.room_panel.visible, "the Room drawer open: the doll stays")
	view.room_button.button_pressed = false

	# The Ground drawer: labelled, its count named; its frame only while something lies there.
	view.refresh_ground()
	check_eq(view.ground_toggle.text, "Ground (%d) ▾" % View.count_of(view.ground_items), "the drawer names what lies there")
	view.ground_toggle.button_pressed = false
	view.ground_toggle.pressed.emit()
	check(view.ground_toggle.text.ends_with("▸") and not view.ground_content.visible, "closed, the drawer says so")
	view.ground_items.clear()
	view.refresh_ground()
	check(not view.ground_browser.visible and view.ground_toggle.text.begins_with("Ground (0)"), "an empty ground: no frame")

	# Get all: the count and the container first; the keyword dialog the keyword and the container.
	check_eq(View.get_all_words("Pouch", 5), "Get all 5 from Pouch", "Get all names the count and the container")
	check_eq(View.get_all_words("Pouch", -1), "Get all from Pouch", "an unknown listing: the container only")
	view.show_tab("used|pouch|1")
	check(view.bulk_button.get_popup().get_item_text(0).begins_with("Get all 2 from "), "the menu says it: %s"
		% view.bulk_button.get_popup().get_item_text(0))
	view.open_bulk_dialog()
	view.bulk_keyword.text = "flask"
	view.update_bulk_preview()
	check(view.bulk_dialog.title.begins_with("Get all flask from ") and view.bulk_dialog.ok_button_text == "Get all.flask",
		"the keyword dialog names keyword and container: %s / %s" % [view.bulk_dialog.title, view.bulk_dialog.ok_button_text])
	view.bulk_dialog.hide()

	# Cancel remaining names what is left, apart from closing.
	view.show_operation(true, 3)
	check(view.cancel_button.visible and view.cancel_button.text == "Cancel remaining 3", "Cancel names the steps left")
	view.show_operation(true, 0)
	check_eq(view.cancel_button.text, "Stop waiting", "none left: it only stops waiting")
	view.show_operation(false, 0)
	check(not view.cancel_button.visible, "no operation, no Cancel")

	# The chooser on a carried thing: the title names it, the line names where it goes, the action what it does.
	view.show_tab("")
	view.select_item(view.cell_for("inventory", 1))
	view.open_destinations("equip")
	check(view.destination_dialog.title == "Wear a silver ring" and view.destination_dialog.ok_button_text == "Wear here",
		"Choose wear slot: %s / %s" % [view.destination_dialog.title, view.destination_dialog.ok_button_text])
	check(view.destination_line.text.begins_with("Choose where a silver ring goes"), "nothing chosen yet: %s" % view.destination_line.text)
	view.destination_list.select(0)
	view.destination_list.item_selected.emit(0)
	check(view.destination_line.text.begins_with("a silver ring → "), "chosen: %s" % view.destination_line.text)
	view.destination_dialog.hide()
	view.open_destinations("move")
	check_eq(view.destination_dialog.ok_button_text, "Move here", "Move to… moves here")
	view.destination_dialog.hide()
	view.queue_free()

func ground_share() -> void:
	var view: View = View.new()
	root.add_child(view)
	Demo.new(view)
	view.visible = true
	view.split.split_offset = 0
	for extent: Vector2 in [Vector2(1240, 640), Vector2(1280, 800), Vector2(1880, 900), Vector2(1920, 1080)]:
		view.size = extent
		await settle()
		var share: float = view.ground_panel.size.y / view.split.size.y
		check(share >= 0.30 and share <= 0.36, "%s: the ground opens on a third of the space: %.2f" % [extent, share])
	view.split.split_offset = -120
	view.split.drag_ended.emit()
	await settle()
	var moved: float = view.ground_panel.size.y
	check(moved > view.split.size.y * 0.4, "a split moved up gives the ground more: %.0f of %.0f" % [moved, view.split.size.y])
	view.ground_toggle.button_pressed = false
	view.ground_toggle.pressed.emit()
	await settle()
	check(view.ground_panel.size.y < 60.0, "a folded ground takes its head only: %.0f" % view.ground_panel.size.y)
	view.ground_toggle.button_pressed = true
	view.ground_toggle.pressed.emit()
	view.maximize_ground()
	await settle()
	view.restore_ground()
	await settle()
	check(is_equal_approx(view.ground_panel.size.y, moved), "folding and maximizing keep the split: %.0f, was %.0f" % [view.ground_panel.size.y, moved])
	var again: View = View.new()
	root.add_child(again)
	check_eq(again.split.split_offset, -120, "the next window opens with the split the player set")
	again.queue_free()
	view.split.split_offset = 0
	view.split.drag_ended.emit()
	view.queue_free()

func chooser_words() -> void:
	check_eq(View.destination_title("pour", "a flask"), "Pour from a flask", "Pour names its source")
	check_eq(View.destination_action("pour", 1, ""), "Pour here", "and pours here")
	check_eq(View.destination_action("give", 3, "Give · Linn"), "Give 3 to Linn", "Give names the amount and the person")
	check_eq(View.destination_action("give", 1, ""), "Give", "a single gift, no one chosen yet")

func loot_count() -> void:
	var dialog := LootDialog.new()
	root.add_child(dialog)
	var shown: Array[Dictionary] = [{"name": "a sword", "count": 2}, {"name": "a torch", "count": 1},
		{"name": "a fountain", "count": 1, "fixture": true}]
	dialog.show_rows("On the ground", shown)
	check_eq(dialog.grab_all.text, "Grab all 3", "Grab all names how many it takes, no fixture")
	check(dialog.grab_all.get_parent() != dialog.list and not dialog.scroll.is_ancestor_of(dialog.grab_all),
		"Grab all stands under the list, not in its scroll")
	dialog.show_rows("On the ground", [] as Array[Dictionary])
	check_eq(dialog.grab_all.text, "Grab all", "nothing to take: no count")
	dialog.queue_free()

func sheet_by_task() -> void:
	var sheet := Sheet.new()
	root.add_child(sheet)
	sheet.visible = true
	sheet.show_sheet(null, null, {})
	await settle()
	check_eq(sheet.lead.text, Sheet.NONE, "nothing known: the lead is a dash")
	sheet.show_sheet(null, null, {"name": "Tester", "class": "warrior"})
	check_eq(sheet.lead.text, "Tester", "MUME has not named the character: the profile's name, not a dash (FIX.857)")
	sheet.show_sheet(null, null, {})
	check(not sheet.freshness_line.visible, "nothing out of date: no freshness line (a part never said shows dashes)")
	check_eq(Sheet.lead_words(30, "ranger", "Man", "Eriadoran"), "Level 30 Ranger · Man (Eriadoran)",
		"the lead's line names level, class and race")
	check_eq(Sheet.lead_words(-1, "", "", ""), "", "nothing known: no line")
	# The order: the lead block (who, the pools' meters) across the top, then the columns: the fight and the ability
	# grid left, progress, skills and the person right; wounds, effects and burden are rows of the fight.
	var who_y: float = (sheet.bodies["who"] as Control).global_position.y
	check((sheet.bodies["abilities"] as Control).global_position.y > who_y, "abilities stand under who the character is")
	for part: String in ["abilities", "progress", "burden", "skills", "fight", "pools", "person"]:
		check((sheet.bodies[part] as Control).global_position.y > who_y,
			"%s stands under the lead block" % part)
	check((sheet.bodies["abilities"] as Control).global_position.y < (sheet.bodies["progress"] as Control).global_position.y,
		"abilities first, then progress")
	check((sheet.bodies["progress"] as Control).global_position.y < (sheet.bodies["fight"] as Control).global_position.y,
		"progress above combat and vitals")
	for part: String in ["wounds", "effects"]:
		check((sheet.effects_card as Control).is_ancestor_of(sheet.bodies[part]), "%s stands in effects and details" % part)
	check(sheet.burden_comfort is Label, "burden keeps its comfort line")
	# Data, not prose (S1-S3, S5): pools and progress are Meters, OB to Armour tiles, the rest key/value rows.
	for pool: String in ["hp", "mana", "mp", "xp", "tp"]:
		check(sheet.meters[pool] is Meter, "%s is a Meter" % pool)
	check_eq(sheet.tile_figures.size(), 4, "OB, DB, PB and Armour are tiles")
	for part: String in ["fight", "skills", "person"]:
		check((sheet.bodies[part] as GridContainer).columns == 2, "%s is key/value rows" % part)
	# Folded: under two columns' width the columns stand one over the other, and the page asks no more than it has.
	sheet.fit_width(560.0)
	await settle()
	check(sheet.columns.vertical and sheet.get_combined_minimum_size().x <= 560.0 + 0.5,
		"a narrow sheet folds its columns: %s" % sheet.get_combined_minimum_size())
	sheet.fit_width(1400.0)
	await settle()
	check(not sheet.columns.vertical and sheet.custom_minimum_size.x <= WindowPlace.CLASSES[&"workspace"]["most"],
		"a wide one keeps two, within the Workspace class")
	# Only what is not fresh shows its dot.
	sheet.set_part("fight", ["OB 100%"], "fresh")
	sheet.set_part("purse", ["Gold 1"], "stale")
	sheet.say_freshness()
	check(not (sheet.dots["fight"] as Control).visible and (sheet.dots["purse"] as Control).visible,
		"a fresh part hides its dot, a stale one shows it")
	check(sheet.freshness_line.visible and sheet.freshness_line.text.begins_with("Out of date: Purse"),
		"the line names what is out of date: %s" % sheet.freshness_line.text)
	check(sheet.foot.is_ancestor_of(sheet.freshness_line) and sheet.foot.visible, "in the foot of the window, which shows for it")
	var press: CommandPress = CommandPress.of_read("stat")
	sheet.follow(Sheet.REFRESH, press)
	check(CommandButton.awaits(sheet.refresh_button) and sheet.refresh_button.disabled, "Refresh waits for MUME")
	press.reply({"status": "done", "lines": []})
	check(not sheet.refresh_button.disabled, "and is pressable again once MUME answered")
	sheet.queue_free()
