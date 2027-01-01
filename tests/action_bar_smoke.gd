# tier: fast
extends "res://tests/test_support.gd"

# FEAT.60 (the user, 2026-10-17): one action bar for any command, in the explorer with no map (a link that records what
# would be sent), a profile that is kept:
#   - the bar is filled once: a character's first `prac` table fills the twelve cells from default_names() and the set is
#     kept in profile.json "slots"; a later table moves nothing, and a cell the player emptied stays empty;
#   - a cell holds a command: `#slot N =command` and `#slot N LABEL=command` put one (alias, client command or any line),
#     a click sends it as a Binding does (alias bodies run, `;` splits), it keeps its place in the profile, and it is
#     neither dimmed by the action model nor held by a cast under way;
#   - no cell has a key as shipped and each works by mouse; one the player bound shows its key;
#   - Settings › Client Settings › Slots & Quick (the retired SkillPicker's place) puts a skill, a command or an alias in a
#     cell: a click on an empty cell opens it on that cell's slot;
#   - buttons.txt moves into free cells once, label by label: first the free places of the twelve, then the commands row,
#     a section skipped, nothing before the first fill, nothing moved twice, a cell taken off stays off;
#   - the alias row no longer stands in the HUD;
#   - FIX.238: a choice made from a clicked cell stands in that very cell, the free cells before it stay free (and are
#     kept as empty cells in the profile), in each of the three rows; the F-key is that cell's;
#   - FEAT.60 decision 6: a cell marked as asking for input (`#slot N -ask tell: Tell=tell $0`, the slot editor's asks field)
#     opens the Prompted field under its label on a click, Enter runs the line with the text as $0, Escape sends nothing;
#     the line's variables ($foe, an alias's $mob) are filled at the click, and an unset one is asked for first;
#   - FIX.243: no lone empty commands row under the full twelve, never more than six cells a keyed row, the bar inside
#     a 1920 and a 1280 wide window.
#
#   ./run.sh --headless --script tests/action_bar_smoke.gd

const Store = preload("res://src/runtime/profile/profile_store.gd")

var ROOT: String = "user://action_bar_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

const TABLE_A: Array = [
	{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"},
	{"name": "Rescue", "knowledge": "Average", "class": "Warrior"},
	{"name": "Magic missile", "knowledge": "Superb", "class": "Magic User", "mana": 10, "casting": "Very short"},
	{"name": "Armour", "knowledge": "Good", "class": "Magic User", "mana": 30, "casting": "Very short"}]
const TABLE_B: Array = [
	{"name": "Bash", "knowledge": "Fair", "class": "Warrior"}, {"name": "Kick", "knowledge": "Good", "class": "Warrior"},
	{"name": "Rescue", "knowledge": "Average", "class": "Warrior"}, {"name": "Escape", "knowledge": "Poor", "class": "Thief"},
	{"name": "Magic missile", "knowledge": "Superb", "class": "Magic User", "mana": 10, "casting": "Very short"},
	{"name": "Armour", "knowledge": "Good", "class": "Magic User", "mana": 30, "casting": "Very short"},
	{"name": "Chill touch", "knowledge": "Good", "class": "Magic User", "mana": 15, "casting": "Very short"},
	{"name": "Cure light", "knowledge": "Average", "class": "Cleric", "mana": 12, "casting": "Very short"}]

func _initialize() -> void:
	call_deferred("run")

func typed(line: String) -> Array[String]:
	link.sent.clear()
	app.console.submit(line)
	return link.sent.duplicate()

func names(row: ActionButtons) -> Array:
	return row.entries.map(func(entry: Dictionary) -> String: return str(entry["name"]))

func clicked(row: ActionButtons, entry_name: String) -> Array[String]:
	link.sent.clear()
	(row.buttons[row.place_named(entry_name)] as Button).pressed.emit()
	return link.sent.duplicate()

## What the profile keeps for the character under "slots".
func kept(row: ActionButtons) -> Dictionary:
	var all: Variant = row.profile.get("slots")
	var mine: Variant = (all as Dictionary).get(row.character()) if all is Dictionary else null
	return mine if mine is Dictionary else {}

## The empty cell of `row` standing at `place`, or null.
func empty_at(row: ActionButtons, place: int) -> Button:
	for empty: Button in row.empties:
		if int(empty.get_meta(&"place", -1)) == place:
			return empty
	return null

func slots() -> SlotsPage:
	return app.commands.keys_page().slots_page

func hold(what: String) -> void:
	var page: SlotsPage = slots()
	page.holds.select(page.hold_names.find(what) if not what.is_empty() else SlotsPage.HOLD_COMMAND)
	page.show_fields()

## FIX.238 (the user, 2026-10-17: "I click on F6, drop an action, but it places it into at the time free slot F5"): a
## choice made from a clicked cell stands in that very cell, the free ones before it stay free -- a skill in the skills'
## row, an alias in the spells' row, a free command in the commands row; F6's key is then that cell's.
func clicked_cell_case(skills: ActionButtons, spells: ActionButtons, extras: ActionButtons) -> void:
	skills.put(4, "")
	skills.put(5, "")
	await settle()
	check(not skills.occupied(4) and not skills.occupied(5) and empty_at(skills, 5) != null, "F5 and F6 empty")
	empty_at(skills, 5).pressed.emit()
	await settle()
	check(app.commands.slot_popover != null and app.commands.slot_popover.visible and app.commands.slot_popover.slot == skills.first_slot + 5,
		"a click on F6's empty cell opens SlotPopover on F6: %d" % (app.commands.slot_popover.slot if app.commands.slot_popover != null else -1))
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	check(app.main_menu.settings.visible and app.main_menu.settings.current() == SettingsWindow.CLIENT
		and app.commands.dialog.tab == "slots" and slots().slot == skills.first_slot + 5,
		"Manage all opens Slots & Quick on F6: %d" % slots().slot)
	hold("kick")
	slots().set_slot()
	await settle()
	check(str(skills.entry_at(5).get("name", "")) == "kick" and not skills.occupied(4) and empty_at(skills, 4) != null,
		"the skill stands in F6, F5 stays empty: %s" % [skills.saved_items()])
	check((kept(skills)["skills"] as Array).size() == 6 and str((kept(skills)["skills"] as Array)[4]) == "",
		"the empty F5 is kept in the profile as an empty cell: %s" % [kept(skills)["skills"]])
	var cells: Array[Node] = skills.get_children().filter(func(child: Node) -> bool: return child is Button and child != skills.add)
	check(cells.size() >= 6 and cells[4] == empty_at(skills, 4) and cells[5] == skills.buttons[skills.place_named("kick")], "the cells stand in their places' order")
	var keys: FightKeys = app.hud.fight_keys()
	check(keys != null, "the bar's keys are found")
	if keys != null:
		keys.plan()
		var in_six: Array = keys.slot_entry(6)
		check(not in_six.is_empty() and str((in_six[1] as Dictionary)["name"]) == "kick" and keys.slot_entry(5).is_empty(),
			"F6's key is the cell's: %s / F5 %s" % [in_six, keys.slot_entry(5)])
	spells.put(2, "")
	spells.put(3, "")
	await settle()
	empty_at(spells, 3).pressed.emit()
	await settle()
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	hold(SlotsPage.ALIAS_PREFIX + "f")
	slots().set_slot()
	await settle()
	check(str(spells.entry_at(3).get("name", "")) == "f" and not spells.occupied(2), "an alias stands in the clicked cell of the spells' row: %s" % [spells.saved_items()])
	extras.put(0, "")
	await settle()
	var after: Button = empty_at(extras, extras.end_place())
	check(after != null and empty_at(extras, 0) != null, "the commands row shows its empty first cell and the one after its last")
	var wanted: int = extras.end_place()
	after.pressed.emit()
	await settle()
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	hold("")
	slots().label_field.text = "Wave"
	slots().command_field.text = "wave"
	slots().set_slot()
	await settle()
	check(str(extras.entry_at(wanted).get("name", "")) == "Wave" and not extras.occupied(0), "a free command stands in the clicked cell of the commands row: %s" % [extras.saved_items()])

## The visible cells of `row`, occupied and empty.
func shown_cells(row: ActionButtons) -> int:
	return row.get_children().filter(func(child: Node) -> bool: return child is Button and (child as Button).visible).size()

## FIX.243 (the user, 2026-10-17: "There is somehow 13 action slots now, one does not fit in 1920px wide screen"): with
## the twelve full, the empty commands row no longer stands as a lone thirteenth cell; the keyed rows never show more
## than their six, a saved list longer than that included; and the bar stands inside a 1920 and a 1280 wide window.
func full_bar_case(skills: ActionButtons, spells: ActionButtons, extras: ActionButtons) -> void:
	var kept_extras: Array = extras.saved_items()
	for place: int in range(extras.end_place()):
		extras.put(place, "")
	await settle()
	check(extras.entries.is_empty() and not extras.visible and shown_cells(skills) + shown_cells(spells) == 12,
		"the twelve full and the commands row empty: twelve cells, no thirteenth (%d + %d, commands row shown %s)"
		% [shown_cells(skills), shown_cells(spells), extras.visible])
	var saved: Array = skills.saved_items()
	var long: Array = saved.duplicate()
	long.append({"label": "S6", "command": "look"})
	skills.record(true)["skills"] = long
	skills.rebuild()
	await settle()
	check(skills.entries.size() == 6 and shown_cells(skills) == 6 and not extras.visible,
		"a saved list of seven shows six cells: %d" % shown_cells(skills))
	skills.set_choice(saved)
	var hud: Hud = app.hud
	for screen: Vector2 in [Vector2(1920, 1080), Vector2(1280, 720)]:
		hud.layout(screen)
		var bar: Rect2 = hud.fight_row.get_global_rect()
		var cells: Rect2 = hud.cell_row.get_global_rect()
		check(bar.position.x >= 0.0 and bar.end.x <= screen.x and cells.position.x >= bar.position.x - 0.5 and cells.end.x <= bar.end.x + 0.5,
			"the bar stands inside a %d wide window: %s, cells %s" % [screen.x, bar, cells])
	hud.layout()
	extras.set_choice(kept_extras)
	await settle()
	check(extras.visible == not extras.entries.is_empty(), "the commands row stands again with its cells")

## FEAT.60 decision 6 (the user, 2026-10-17: "it should be possible to set that alias or commands needs input or
## variable"): cells that ask for input, cells whose variables are unset, in the commands row (slots 19-24).
func prompted_cell_case(extras: ActionButtons) -> void:
	var runner: CommandRunner = app.commands
	var prompt: PromptField = runner.prompt
	for place: int in range(6, 12):
		extras.put(place, "")
	await settle()
	typed("#slot 19 -ask tell: Tell=tell Kili $0")
	await settle()
	var tell: Dictionary = extras.entry_at(extras.place_named("Tell"))
	check(str(tell.get("ask", "")) == "tell:" and str(tell.get("command", "")) == "tell Kili $0",
		"#slot N -ask tell: LABEL=COMMAND marks the cell as asking: %s" % [tell])
	var kept_cell: Variant = (kept(extras)["extras"] as Array)[6]
	check(kept_cell is Dictionary and str((kept_cell as Dictionary).get("ask", "")) == "tell:", "the mark is kept in the profile's slots: %s" % [kept_cell])
	check("asks tell:" in extras.describe(tell) and (extras.buttons[extras.place_named("Tell")] as Button).text.ends_with("…"),
		"the cell says it asks: '%s' / '%s'" % [extras.describe(tell), (extras.buttons[extras.place_named("Tell")] as Button).text])
	check(clicked(extras, "Tell").is_empty() and prompt.visible and prompt.caption.text == "tell:",
		"a click sends nothing and opens the Prompted field under its label: '%s'" % prompt.caption.text)
	link.sent.clear()
	prompt.submit("hello there")
	check(link.sent == ["tell Kili hello there"] and not prompt.visible, "Enter runs the line with the text as $0: %s" % [link.sent])
	check(clicked(extras, "Tell").is_empty() and prompt.visible, "a second click asks again")
	prompt.cancel()
	link.sent.clear()
	prompt.submit("lost")
	check(link.sent.is_empty() and not prompt.visible and not prompt.handler.is_valid(), "Escape cancels: nothing sent")
	typed("#slot 20 -ask Greet=say hi $1")
	await settle()
	check(str(extras.entry_at(extras.place_named("Greet")).get("ask", "")) == "greet:", "-ask with no label asks under the cell's name: %s" % [extras.entry_at(extras.place_named("Greet"))])
	clicked(extras, "Greet")
	link.sent.clear()
	prompt.submit("Kili Fili")
	check(link.sent == ["say hi Kili"], "the typed words are $1, $2 ...: %s" % [link.sent])

	# Variables, filled at the click; one unset is asked for instead of a broken line.
	typed("#unvar foe")
	typed("#slot 21 Hit=kill $foe")
	await settle()
	check(clicked(extras, "Hit").is_empty() and prompt.visible and prompt.caption.text == "foe:",
		"an unset variable opens the Prompted field for it: '%s', sent %s" % [prompt.caption.text, link.sent])
	link.sent.clear()
	prompt.submit("orc")
	check(link.sent == ["kill orc"], "the text typed stands for it: %s" % [link.sent])
	check(not runner.engine.vars.has("foe"), "for that click only: $foe stays unset")
	clicked(extras, "Hit")
	link.sent.clear()
	prompt.submit("  ")
	check(link.sent.is_empty(), "an empty answer sends nothing")
	typed("#var foe=troll")
	check(clicked(extras, "Hit") == ["kill troll"] and not prompt.visible, "a set variable is filled and sent at once: %s" % [link.sent])
	typed("#slot 22 -ask msg: Shout=tell $foe $0")
	await settle()
	clicked(extras, "Shout")
	runner.engine.vars["foe"] = "elf"
	link.sent.clear()
	prompt.submit("go")
	check(link.sent == ["tell troll go"], "a variable is filled at the click, not at Enter: %s" % [link.sent])
	typed("#alias aim=kill $mob")
	typed("#slot 23 =aim")
	await settle()
	check(clicked(extras, "Aim").is_empty() and prompt.visible and prompt.caption.text == "mob:",
		"a variable of the alias a cell calls is asked for too: '%s'" % prompt.caption.text)
	link.sent.clear()
	prompt.submit("2.orc")
	check(link.sent == ["kill 2.orc"], "and the alias runs with it: %s" % [link.sent])
	check(runner.engine.variables_of("#var t=$1;kill $t;#alias x=$y") == PackedStringArray([]),
		"a variable the line sets itself, $1 and a definition's are not asked: %s" % [runner.engine.variables_of("#var t=$1;kill $t;#alias x=$y")])

	extras.open_slot(11)
	await settle()
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	hold("")
	slots().label_field.text = "Kill"
	slots().command_field.text = "kill $0"
	slots().ask_field.text = "target:"
	slots().set_slot()
	await settle()
	check(str(extras.entry_at(11).get("ask", "")) == "target:" and slots().ask_field.text == "target:",
		"the slot editor's asks field marks the cell, and shows it: %s" % [extras.entry_at(11)])
	typed("#slot 24 -ask bash")
	check(str(extras.entry_at(11).get("name", "")) == "Kill", "-ask on a skill is refused, the cell stays")

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(4)
	app.profiles = Store.new(ROOT.path_join("profiles"), true)
	app.main_menu.load_key_layers()
	var hud: Hud = app.hud
	var skills: ActionButtons = hud.skill_buttons
	var spells: ActionButtons = hud.spell_buttons
	var extras: ActionButtons = hud.extra_buttons
	var bar: ActionBar = hud.action_bar
	bar.set_process(false)
	check(hud.get("aliases") == null, "the alias row no longer stands in the HUD")
	var tester: Dictionary = app.profiles.create({"name": "Tester", "side": "free", "race": "man", "class": "warrior"})
	app.profiles_controller.apply_profile(tester)
	await settle()

	# Nothing moves before the first fill: no character yet, no table.
	typed("#button Early=say early")
	check(bar.migrate() == 0 and extras.entries.is_empty(), "buttons wait for the first fill from prac")

	link.feed([["Char.StatusVars", {"name": "Tester", "level": 10}]])
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 3, "complete": true, "paged": false, "rows": TABLE_A}]])
	await settle(4)
	var first_skills: Array = names(skills)
	var first_spells: Array = names(spells)
	var first_saved_skills: Array = skills.saved_items()
	var first_saved_spells: Array = spells.saved_items()
	check(first_skills.size() >= 2 and first_spells.size() >= 1, "the first table fills the cells: %s | %s" % [first_skills, first_spells])
	check(str(skills.entry_at(0).get("command", "")) == "kill $target" and skills.faces[0].hint == "F1",
		"slot 1 defaults to Kill with F1 hint: %s / '%s'" % [skills.entry_at(0), skills.faces[0].hint])
	check(str(skills.entry_at(4).get("command", "")) == "open $door" and skills.faces[4].hint == "F5"
		and str(skills.entry_at(5).get("command", "")) == "close $door" and skills.faces[5].hint == "F6"
		and str(spells.entry_at(0).get("command", "")) == "unlock $door" and spells.faces[0].hint == "F7"
		and str(spells.entry_at(1).get("command", "")) == "lock $door" and spells.faces[1].hint == "F8",
		"slots 5-8 default to Open/Close/Unlock/Lock with F5-F8 hints")
	check(clicked(skills, "Open") == ["open exit"], "clicking default Open slot sends open $door: %s" % [link.sent])
	check(kept(skills).get("skills") is Array and (kept(skills)["skills"] as Array) == first_saved_skills and (kept(skills)["spells"] as Array) == first_saved_spells,
		"and the filled set is kept in the profile's slots: %s" % [kept(skills)])
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 3, "complete": true, "paged": false, "rows": TABLE_B}]])
	await settle(4)
	check(names(skills) == first_skills and names(spells) == first_spells, "a later prac table moves nothing: %s | %s" % [names(skills), names(spells)])
	skills.put(0, "")
	await settle()
	link.feed([[Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 3, "complete": true, "paged": false, "rows": TABLE_B}]])
	await settle(4)
	check(names(skills) == first_skills.slice(1), "a cell the player emptied stays empty: %s" % [names(skills)])
	skills.set_choice(first_saved_skills)
	await settle()

	typed("#slot 2 =rest")
	await settle()
	var second: Dictionary = skills.entry_at(1)
	check(ActionButtons.is_command(second) and str(second["name"]) == "Rest" and str(second["command"]) == "rest",
		"#slot 2 =rest puts a command cell, its label made from the line: %s" % [second])
	check(clicked(skills, "Rest") == ["rest"], "a click sends it")
	typed("#alias f={wimpy 999;flee}")
	typed("#slot 3 Run=f")
	await settle()
	check(clicked(skills, "Run") == ["wimpy 999", "flee"], "an alias cell runs the alias as typing it does: %s" % [link.sent])
	var saved: Array = kept(skills)["skills"]
	check(saved[1] is Dictionary and saved[1]["command"] == "rest" and saved[2] is Dictionary and saved[2]["label"] == "Run",
		"command cells are kept in the profile beside the names: %s" % [saved])
	check(skills.faces[skills.place_named("Rest")].hint == "F2", "slot 2 ships with F2: '%s'" % skills.faces[skills.place_named("Rest")].hint)
	typed("#unbind F2")
	await settle()
	check(skills.faces[skills.place_named("Rest")].hint.is_empty(), "an unbound cell shows no key: '%s'" % skills.faces[skills.place_named("Rest")].hint)
	typed("#bind F2=#slot 2")
	await settle()
	check(skills.faces[skills.place_named("Rest")].hint == "F2", "and a bound one shows its key: '%s'" % skills.faces[skills.place_named("Rest")].hint)
	skills.casting_slot = true
	skills.refresh()
	var skill_place: int = skills.place_named("rescue")
	check(not (skills.buttons[skills.place_named("Rest")] as Button).disabled and (skills.buttons[skills.place_named("Rest")] as Button).modulate.a == 1.0
		and (skills.buttons[skill_place] as Button).disabled, "a cast under way holds the skills, not a command cell")
	skills.casting_slot = false
	skills.refresh()
	typed("#slot 2 =")
	check(skills.entries.size() >= 3 and ActionButtons.is_command(skills.entry_at(1)), "#slot N = with no command changes nothing")
	typed("#unslot 2")
	await settle()
	check(skills.entries.size() == saved.size() - 1 and not skills.cell_names().has("Rest"), "#unslot 2 empties the cell")

	typed("#slot 13 Look=look")
	await settle()
	check(extras.entries.size() == 1 and extras.visible and names(extras) == ["Look"], "slot 13 is the commands row's first cell, which then stands")
	check(extras.faces[extras.place_named("Look")].hint == hud.bindings.hint("look") and clicked(extras, "Look") == ["look"], "a cell of the commands row shows its command's own key and sends by mouse: '%s'" % extras.faces[extras.place_named("Look")].hint)
	check(extras.slots.get(extras.place_named("Look")) == 13, "its cell is slot 13: %s" % [extras.slots])
	typed("#slot 13 Look=look")
	check(extras.entries.size() == 1, "a cell put again takes its own place")
	var before_invalid: Dictionary = kept(extras).duplicate(true)
	var refusals: Array[String] = []
	var listen := func(line: String, bad: bool) -> void:
		if bad:
			refusals.append(line)
	app.commands.engine.said.connect(listen)
	var sent: Array[String] = typed("#slot 25 =x")
	app.commands.engine.said.disconnect(listen)
	check(refusals == ["#slot wants a slot number, 1 to 24, while the skill cells stand."] and sent.is_empty()
		and kept(extras) == before_invalid and names(extras) == ["Look"],
		"a slot past the bar is refused and changes no binding: %s" % [refusals])

	skills.open_slot(skills.first_free())
	await settle()
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	var page: SlotsPage = slots()
	check(page.hold_names.has(SlotsPage.ALIAS_PREFIX + "f") and page.hold_names.has("kick"),
		"Slots & Quick offers the player's aliases and the skills and spells: %d choices" % page.hold_names.size())
	check(page.detail_title.text.begins_with("Slot %d" % (skills.first_slot + skills.first_free())), "it is titled for its slot: %s" % page.detail_title.text)
	hold("")
	page.label_field.text = "Hail"
	page.command_field.text = "say hail"
	page.set_slot()
	await settle()
	check("Hail" in names(skills) and clicked(skills, "Hail") == ["say hail"], "its Command line puts a command in the cell: %s" % [names(skills)])
	skills.put(3, "")
	await settle()
	skills.open_slot(skills.first_free())
	await settle()
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	hold(SlotsPage.ALIAS_PREFIX + "f")
	slots().set_slot()
	await settle()
	check("f" in names(skills) and clicked(skills, "f") == ["wimpy 999", "flee"], "an alias chosen there puts that alias in the cell")
	var full: int = skills.first_slot + skills.place_named("f")
	skills.open_slot(full - skills.first_slot)
	await settle()
	app.commands.slot_popover.manage_button.pressed.emit()
	await settle()
	slots().clear_slot()
	await settle()
	check(not "f" in names(skills), "Clear slot empties the cell")
	app.main_menu.settings.close()

	var free_in_skills: int = skills.places - skills.entries.size()
	var free_in_spells: int = spells.places - spells.entries.size()
	typed("#button -slot 4 Pinned=say pinned")
	typed("#button Section=look")
	typed("#button |rings")
	typed("#button -icon flee Flee=f")
	check(bar.migrate() >= 3, "buttons (including -slot and the one typed early) move into the bar")
	await settle()
	check(str(skills.entry_at(3).get("name", "")) == "Pinned" and str(skills.entry_at(3).get("command", "")) == "say pinned",
		"#button -slot 4 lands in slot 4: %s" % [skills.entry_at(3)])
	var free_after: int = skills.places - skills.entries.size() + spells.places - spells.entries.size()
	check(free_after == maxi(free_in_skills + free_in_spells - 3, 0) or free_in_skills + free_in_spells < 3 and free_after == 0,
		"they take the free cells of the twelve first: skills %s spells %s extras %s" % [names(skills), names(spells), names(extras)])
	var all_labels: Array = names(skills) + names(spells) + names(extras)
	check("Flee" in all_labels and "Early" in all_labels and not "|rings" in all_labels, "the labels are cells, a section is not: %s" % [all_labels])
	var flee_entry: Dictionary = {}
	for row: ActionButtons in [skills, spells, extras]:
		for entry: Dictionary in row.entries:
			if str(entry["name"]) == "Flee":
				flee_entry = entry
	check(str(flee_entry.get("icon", "")) == "flee", "a button's icon stays: %s" % [flee_entry])
	check(bar.migrate() == 0, "nothing is moved twice")
	for row: ActionButtons in [skills, spells, extras]:
		if row.cell_names().has("Early"):
			row.put(row.place_named("Early"), "")
	await settle()
	bar.migrate()
	check(not "Early" in names(skills) + names(spells) + names(extras), "a cell taken off stays off")

	# The third row where the twelve are full.
	for index: int in range(6):
		skills.put_command(index, "S%d" % index, "look")
		spells.put_command(index, "P%d" % index, "look")
	await settle()
	check(skills.entries.size() == 6 and spells.entries.size() == 6, "the twelve are full")
	await full_bar_case(skills, spells, extras)
	typed("#button Over=say over")
	check(bar.migrate() == 1 and "Over" in names(extras), "past the twelve, a button goes to the commands row: %s" % [names(extras)])
	check(kept(skills).get("migrated") is Array and "Over" in (kept(skills)["migrated"] as Array) and not "|rings" in (kept(skills)["migrated"] as Array),
		"the labels done are kept in the profile")

	await clicked_cell_case(skills, spells, extras)
	await prompted_cell_case(extras)

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: the action bar holds skills, spells and commands, filled once, buttons.txt moved in")
	end_test(1 if failed else 0)
