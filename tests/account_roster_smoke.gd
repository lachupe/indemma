# tier: fast
extends "res://tests/test_support.gd"

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")

const RACE_CODES: Array[String] = ["man", "elf", "dwa", "hob", "orc", "tro", "zau", "bn"]
const CLASS_LETTERS: Array[String] = ["W", "M", "C", "T", "R"]
const AGES: Array[String] = ["3 days", "2 mths", "1 yrs", "5 hours", "9 mths"]

var app: Node3D
var link: OfflineLink
var screen: Control

func _initialize() -> void:
	call_deferred("run")

func hundred() -> Dictionary:
	var listed: Array = []
	for at: int in 100:
		listed.append({"name": "Char%03d" % at, "race": RACE_CODES[at % RACE_CODES.size()], "lvl": "%d" % (at + 1),
			"class": CLASS_LETTERS[at % CLASS_LETTERS.size()], "level": at + 1, "logon": AGES[at % AGES.size()],
			"playing": false, "area": "Valinor", "rent": "free", "delete": "never"})
	return {"account": "veteran", "chars": listed}

func names() -> Array[String]:
	var out: Array[String] = []
	for row: Node in (screen.get("rows") as VBoxContainer).get_children():
		out.append(str(row.name).trim_prefix("Row_"))
	return out

func item_of(dropdown: OptionButton, words: String) -> int:
	for at: int in dropdown.item_count:
		if dropdown.get_item_text(at) == words:
			return at
	return -1

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	app.profiles = ProfileStoreScript.new("user://account_roster_smoke_nowhere", false)
	screen = app.account_screen
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "menu", "echo": true}]])
	link.feed([["MMapper.Account.Chars", hundred()]])
	await settle()
	var roster: RosterView = screen.roster
	check(names().size() == 100 and (screen.tab_mume as Button).text == "MUME Account (100)", "a hundred rows, the tab counts them: %d '%s'" % [names().size(), screen.tab_mume.text])
	check(names()[0] == "Char000" and names()[99] == "Char099", "MUME's order is the first sort")
	check((screen.rows_scroll as ScrollContainer).custom_minimum_size.y >= 10 * HudStyle.LIST_ROW, "the list shows ten rows or more at a time")
	check(screen.tab_offline.text == "Offline Sandbox" and screen.offline_button.text == "Play Offline" and screen.log_out_button.text == "Log out"
		and screen.settings_button.text == "Settings", "the tabs and the head's three buttons are there")

	var search: LineEdit = screen.search
	search.text = "char05"
	search.text_changed.emit(search.text)
	await settle()
	check(names().size() == 10 and names()[0] == "Char050", "search narrows by name: %s" % [names()])
	check(str((screen.count_label as Label).text) == "10 of 100 characters", "and the count says so: %s" % screen.count_label.text)
	search.text = ""
	search.text_changed.emit("")
	await settle()

	(screen.side_chips[RosterView.SHADOW] as Button).pressed.emit()
	await settle()
	var dark: int = names().size()
	check(dark == 48 and names().all(func(name: String) -> bool: return RosterView.SIDE_OF_RACE[RACE_CODES[int(name.substr(4)) % 8]] == RosterView.SHADOW),
		"the Dark Side chip keeps the dark races: %d" % dark)
	(screen.side_chips[&""] as Button).pressed.emit()
	await settle()
	check(names().size() == 100, "All brings them back")

	var races: OptionButton = screen.race_filter
	var orc_at: int = item_of(races, "Orc")
	races.select(orc_at)
	races.item_selected.emit(orc_at)
	await settle()
	check(names().size() == 12 and names().all(func(name: String) -> bool: return int(name.substr(4)) % 8 == 4), "the Race choice: orcs only: %d" % names().size())
	var classes: OptionButton = screen.class_filter
	var mage_at: int = item_of(classes, "Mage")
	classes.select(mage_at)
	classes.item_selected.emit(mage_at)
	await settle()
	check(names().all(func(name: String) -> bool: return int(name.substr(4)) % 5 == 1 and int(name.substr(4)) % 8 == 4),
		"and the Class choice together: %s" % [names()])
	races.select(0)
	races.item_selected.emit(0)
	classes.select(0)
	classes.item_selected.emit(0)
	await settle()
	check(names().size() == 100, "both back to all")

	var sorts: OptionButton = screen.sort_filter
	sorts.select(RosterView.SORTS.find(RosterView.SORT_LEVEL))
	sorts.item_selected.emit(sorts.selected)
	await settle()
	check(names()[0] == "Char099" and names()[99] == "Char000", "Level ↓ puts the highest first")
	sorts.select(RosterView.SORTS.find(RosterView.SORT_NAME))
	sorts.item_selected.emit(sorts.selected)
	await settle()
	check(names()[0] == "Char000", "Name A–Z")
	sorts.select(RosterView.SORTS.find(RosterView.SORT_RECENT))
	sorts.item_selected.emit(sorts.selected)
	await settle()
	var first: Dictionary = screen.row_entry(names()[0])
	check(RosterView.age_seconds(first) == 5 * 3600, "Last played puts the most recent first: '%s'" % first.get("logon", ""))

	screen.select("Char042")
	var pins_before: Array[int] = [0]
	screen.pins_changed.connect(func() -> void: pins_before[0] += 1)
	screen.pin_button.pressed.emit()
	await settle()
	check(names()[0] == "Char042" and roster.is_pinned("char042") and pins_before[0] == 1, "a pinned character floats to the top: %s" % [names().slice(0, 3)])
	check((screen.row_panels["Char042"].cells()[0] as Label).text.begins_with("★"), "and its row carries a star")
	var kept: Dictionary = screen.pin_settings()
	roster.restore_pinned([])
	check(not roster.is_pinned("Char042"), "an empty list unpins")
	screen.restore_pins(kept)
	await settle()
	check(names()[0] == "Char042", "the saved pins come back: %s" % [kept])
	check(not (screen.search as LineEdit).has_focus(), "the search box takes no focus unasked")
	check(screen.typing() == false, "and no typing is claimed")

	link.feed([["MMapper.Account.Chars", {"account": "veteran", "chars": [
		{"name": "Gorbag", "race": "orc", "sub": "tar", "lvl": "W10", "class": "W", "level": 10, "playing": false}]}]])
	await settle()
	screen.select("Gorbag")
	screen.play_selection()
	await settle()
	var profile_screen: ProfileScreen = app.profile_screen
	check(profile_screen.visible and profile_screen.first_login and profile_screen.facts_box.visible and not profile_screen.identity.visible,
		"first login: MUME's facts stand read only, the name, race and side pickers are not offered")
	check(profile_screen.fact_name.text == "Gorbag" and profile_screen.fact_race.text == "Orc" and not profile_screen.fact_side.text.is_empty(),
		"the facts: '%s' '%s' '%s'" % [profile_screen.fact_name.text, profile_screen.fact_race.text, profile_screen.fact_side.text])
	check(profile_screen.create_button.text == "Save & Enter World", "the one button says Save & Enter World")
	check(profile_screen.discovery.is_visible_in_tree() and profile_screen.discovery.minimap.is_visible_in_tree()
		and profile_screen.discovery.secrets_early.is_visible_in_tree() and profile_screen.discovery.door_names.is_visible_in_tree(),
		"every Discovery choice is shown on the one view, none behind a tab")
	check(profile_screen.start_from.item_count == 3 and profile_screen.start_from.get_item_text(0) == "Use Core defaults"
		and profile_screen.start_from.get_item_text(1) == "Copy from another character…" and profile_screen.start_from.get_item_text(2) == "Import config…",
		"Binds, Rules & Aliases offers its three ways")
	check(profile_screen.camera_choice.is_visible_in_tree() and profile_screen.palette_choice.is_visible_in_tree(), "Camera & Palette are on the same view")
	profile_screen.back_button.pressed.emit()
	await settle()
	end_test(0)
