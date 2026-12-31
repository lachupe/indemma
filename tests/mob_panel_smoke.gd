# tier: fast
extends "res://tests/test_support.gd"

# The Mobs panel (MobPanel, src/runtime/hud/mob_panel.gd; F7), synthetic: the panel alone under the root with a
# MobDatabase read from a small file of its own (never the project's data/mobs/mobs.json, and never saved), a
# RoomChars fed Room.Chars by hand, and the creature catalogue's table with two model paths given by hand.
# tests/hud_smoke.gd only opens the panel to see the large map stop short of it; here:
#   - the list: the creatures standing in the room, one row per kind, no players, each row's marks ("here",
#     "by hand", "examined", "not met"); what the filter adds from everything met or written about;
#   - the facts of the one selected: its name, tags, keywords, MUME's labels and flags, where and since when it
#     was met, the description a look gave, what players wrote down (left out in Discovery mode), all with
#     BBCode escaped; and where its body comes from (the name's archetype, a hand, a stand-in);
#   - switching the selection, by a click on a row and by the room changing: one that leaves or dies takes its
#     row and its facts with it, the next one is shown, an empty room says so and disables the controls;
#   - what the buttons do: Examine asks for `look <keyword>` (a signal: the explorer puts it on the command
#     line, nothing is sent), Use this body files the choice and says so, Automatic takes it back;
#   - the edges: nothing bound, a long name, a name with brackets, a creature without a name, a rename, repeated
#     refreshes, a hidden panel, nothing left behind at the end.
#
#   ./run.sh --headless --script tests/mob_panel_smoke.gd

const NO_ONE: String = "No creature here"
const LONG_NAME: String = "an exceedingly long-winded wandering storyteller of the far eastern marches who never stops talking about the weather in Rhun"

var failed: bool = false
var chars: RoomChars
var db: MobDatabase
var panel: MobPanel
var examined: Array[String] = []
var assigned: Array[String] = []

func orphans() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

## A file as tools/import_mobs.py writes it.
func imported_file() -> Dictionary:
	return {
		"about": "written by the importer",
		"schema": 2,
		"mobs": {
			"renegade uruk": {"names": ["A renegade uruk"], "room": ["A renegade uruk stands here, sneering."],
				"sources": {"mobs.yml": [{"keywords": ["uruk"], "level": "20", "name_from": "trophy"}]}},
			"dark wraith": {"names": ["A dark wraith"], "room": [],
				"sources": {"wiki": [{"family": "Undead", "ob": "GO", "lives": ["Barrow-downs", "Old Forest"]}, "not a record"]}},
			"line:a willow sways gently here": {"names": [], "room": ["A willow sways gently here."],
				"sources": {"mobs.yml": [{"level": "5"}]}},
			"line:a black alder looms here": {"names": [], "room": ["A black alder looms here."],
				"sources": {"mobs.yml": [{"keywords": ["Alder", "tree"]}]}},
			"line:an empty record sits here": {"names": [], "room": ["An empty record sits here."], "sources": {"mobs.yml": [{}]}},
		},
	}

func rows() -> Array:
	var texts: Array = []
	for i: int in range(panel.list.item_count):
		texts.append(panel.list.get_item_text(i))
	return texts

func type_filter(text: String) -> void:
	panel.filter.text = text
	panel.filter.text_changed.emit(text)

## A click on the list's row.
func click_row(index: int) -> void:
	panel.list.select(index)
	panel.list.item_selected.emit(index)

func controls_disabled() -> Array:
	return [panel.archetypes.disabled, panel.models.disabled, panel.assign_button.disabled, panel.examine_button.disabled]

func room(list: Array) -> void:
	chars.receive("Room.Chars.Set", list)

func usual_room() -> Array:
	return [
		{"id": 1, "name": "a renegade uruk", "type": "npc", "desc": "A renegade uruk stands here, sneering.",
			"labels": ["uruk"], "flags": ["aggressive"]},
		{"id": 2, "name": "*Gandalf*", "type": "ally"},
		{"id": 3, "name": "a big orc", "type": "npc"},
		{"id": 4, "name": "a big orc", "type": "npc", "fighting": "you"},
		{"id": 5, "name": "a large, hairy spider", "type": "npc"},
	]

func run() -> void:
	await settle(2)
	var orphans_before: int = orphans()
	var path: String = "user://mob_panel_smoke_%d.json" % OS.get_process_id()
	var handle := FileAccess.open(path, FileAccess.WRITE)
	handle.store_string(JSON.stringify(imported_file(), " ", true) + "\n")
	handle.close()

	# -- Nothing bound --
	panel = MobPanel.new()
	root.add_child(panel)
	check(not panel.visible and panel.name == "MobPanel" and is_equal_approx(panel.custom_minimum_size.x, MobPanel.WIDTH),
		"the panel starts hidden, at its own width")
	panel.refresh()
	panel.examine_requested.connect(func(command: String) -> void: examined.append(command))
	panel.assignment_changed.connect(func(key: String) -> void: assigned.append(key))
	panel.examine_button.pressed.emit()
	panel.assign_button.pressed.emit()
	check(panel.list.item_count == 0 and examined.is_empty() and assigned.is_empty() and not panel.typing(),
		"bound to nothing: a refresh and the buttons do nothing, without an error")
	check(panel.assign_button.text == "Use this body" and panel.examine_button.text == "Examine", "the two buttons' words")

	# -- Bound --
	chars = RoomChars.new()
	root.add_child(chars)
	db = MobDatabase.new()
	db.persist = false
	db.made_for = MadeFor.new()
	root.add_child(db)
	check(db.load_file(path), "the test's own database is read")
	db.listen(chars)
	db.room = "mume:123"
	var catalogue := CreatureCatalogue.new()
	catalogue.load_table(CreatureCatalogue.TABLE_PATH)
	catalogue.model_paths = PackedStringArray(["res://assets/creatures/pack/orc_big.glb", "res://assets/creatures/pack/wolf_grey.glb"])
	panel.bind(db, catalogue, chars)
	var archetype_names: Array = catalogue.archetypes.keys()
	archetype_names.sort()
	check(panel.archetypes.item_count == archetype_names.size() + 1 and panel.archetypes.get_item_text(0) == "Automatic, from the name"
		and panel.archetypes.get_item_text(1) == str(archetype_names[0]),
		"the archetypes: Automatic first, then the catalogue's by name: %d" % panel.archetypes.item_count)
	check(panel.models.item_count == 3 and panel.models.get_item_text(0) == "The archetype's own model"
		and panel.models.get_item_text(1) == "creatures/pack/orc_big.glb", "the models: the archetype's own first, then every body by its path")

	# -- An empty room --
	panel.toggle()
	check(panel.visible and panel.list.item_count == 0 and panel.selected.is_empty(), "opened in an empty room: no row")
	check(panel.facts.text.contains(NO_ONE) and panel.provenance.text.is_empty(), "it says nobody is here: %s" % panel.facts.text)
	check(controls_disabled() == [true, true, true, true], "and the dropdowns and both buttons are disabled")
	# Escape is Close dialog's (ARCH.20): the panel joins DialogStack with close(), it reads no key of its own.
	DialogStack.join(panel, panel.close)
	check(DialogStack.top(panel.get_tree()) == panel and DialogStack.close_top(panel.get_tree()) and not panel.visible,
		"joined to DialogStack: Close dialog closes the open panel")
	panel.toggle()
	panel.examine_selected()
	panel.assign_selected()
	check(examined.is_empty() and assigned.is_empty(), "Examine and Use this body ask for nothing with nobody selected")

	# -- The room's creatures --
	room(usual_room())
	check(rows() == ["renegade uruk   · here", "big orc   · here", "large, hairy spider   · here"],
		"the creatures standing here, one row per kind, no player: %s" % [rows()])
	check(panel.selected == "renegade uruk" and panel.list.is_selected(0), "the first is selected")
	check(controls_disabled() == [false, false, false, false], "and the controls are enabled")
	var facts: String = panel.facts.text
	check(facts.begins_with("[b]renegade uruk[/b]\n"), "the facts start with its name: %s" % facts.get_slice("\n", 0))
	check(facts.contains("Tags:[/color] A renegade uruk, a renegade uruk, A renegade uruk stands here, sneering."),
		"its tags: every name and room line it shows up with: %s" % facts.get_slice("\n", 1))
	check(facts.contains("Keywords:[/color] uruk\n") and facts.contains("MUME labels:[/color] uruk\n")
		and not facts.contains("MUME flags:"), "its keywords and MUME's labels, no passing flags")
	check(facts.contains("Met in 1 rooms; first on %s" % JsonStore.today()) and facts.contains("Not examined yet."),
		"where and since when it was met, and that no look has been taken")
	check(facts.contains("Written down by players:") and facts.contains("mobs.yml:[/color] keywords uruk · level 20")
		and not facts.contains("name_from"), "what players wrote, under its source, without the importer's own note")
	var matched: String = catalogue.match_archetype("renegade uruk")
	check(not matched.is_empty() and panel.provenance.text == "Body from the name: \"renegade uruk\" matched the %s archetype." % matched,
		"where its body comes from: %s" % panel.provenance.text)
	check(panel.archetypes.selected == 0 and panel.models.selected == 0, "nothing chosen by hand: both dropdowns on their first line")

	# -- Switching the selection --
	click_row(1)
	check(panel.selected == "big orc" and panel.facts.text.begins_with("[b]big orc[/b]\n") and not panel.facts.text.contains("uruk"),
		"a click on another row shows that creature, and nothing of the one before")
	check(panel.facts.text.contains("Tags:[/color] a big orc\n") and not panel.facts.text.contains("Keywords:")
		and not panel.facts.text.contains("MUME flags:") and not panel.facts.text.contains("Written down"),
		"what is not known of it is left out, not shown empty: %s" % panel.facts.text)
	click_row(2)
	check(panel.selected == "large, hairy spider" and panel.facts.text.begins_with("[b]large, hairy spider[/b]\n"), "and the third")

	# -- Examine --
	panel.examine_button.pressed.emit()
	click_row(0)
	panel.examine_button.pressed.emit()
	click_row(1)
	panel.examine_button.pressed.emit()
	check(examined == ["look spider", "look uruk", "look orc"],
		"Examine asks for a look by the last word of the name, once per press: %s" % [examined])
	click_row(0)
	db.record_examined("renegade uruk", "look uruk", "uruk", "A tall uruk in [b]black[/b] mail, with a scar across its snout.\nA renegade uruk is in an excellent condition.")
	check(panel.facts.text.contains("Examined with \"look uruk\":") and panel.facts.text.contains("A tall uruk in [lb]b]black[lb]/b] mail")
		and not panel.facts.text.contains("Not examined yet."), "the look's reply shows at once, its brackets as text: %s" % panel.facts.text)
	check(rows()[0] == "renegade uruk   · here, examined", "and the row is marked examined at once: %s" % rows()[0])
	check(rows().size() == 3 and panel.list.is_selected(0), "the list is as it was")

	# -- A body chosen by hand --
	var wolf: int = archetype_names.find("wolf") + 1
	check(wolf > 0, "(the catalogue has a wolf archetype)")
	panel.archetypes.select(wolf)
	panel.models.select(2)
	panel.assign_button.pressed.emit()
	check(db.assignment("renegade uruk").get("archetype") == "wolf"
		and db.assignment("renegade uruk").get("model") == "res://assets/creatures/pack/wolf_grey.glb" and assigned == ["renegade uruk"],
		"Use this body files the archetype and the model, and says which creature changed: %s" % [db.assignment("renegade uruk")])
	check(panel.provenance.text == "Body chosen by hand: wolf, wolf_grey.glb", "the panel says it was a hand: %s" % panel.provenance.text)
	check(rows()[0] == "renegade uruk   · here, by hand, examined", "and so does the row: %s" % rows()[0])
	click_row(1)
	check(panel.archetypes.selected == 0 and panel.models.selected == 0, "another creature has its own choice: none")
	panel.models.select(1)
	panel.assign_button.pressed.emit()
	check(panel.provenance.text == "Body chosen by hand: orc_big.glb" and not db.assignment("big orc").has("archetype"),
		"a model alone can be chosen: %s" % panel.provenance.text)
	click_row(0)
	check(panel.archetypes.selected == wolf and panel.models.selected == 2, "back on the first, the dropdowns show its choice")
	panel.archetypes.select(0)
	panel.models.select(0)
	panel.assign_button.pressed.emit()
	check(db.assignment("renegade uruk").is_empty() and panel.provenance.text.begins_with("Body from the name:")
		and rows()[0] == "renegade uruk   · here, examined" and assigned == ["renegade uruk", "big orc", "renegade uruk"],
		"Automatic gives the body back to the name: %s" % rows()[0])

	var made: String = "res://assets/creatures/tripo/Grimed_Renegade_Tripo.glb"
	db.made_for.by_mob["large, hairy spider"] = made
	click_row(2)
	check(panel.provenance.text == "Body made for it: Grimed_Renegade_Tripo.glb", "the panel names the model made for it: %s" % panel.provenance.text)
	db.assign("large, hairy spider", "wolf")
	click_row(0)
	click_row(2)
	check(panel.provenance.text == "Body made for it: Grimed_Renegade_Tripo.glb, the hand's archetype: wolf",
		"and the hand's archetype beside it: %s" % panel.provenance.text)
	db.unassign("large, hairy spider")
	db.made_for.by_mob.erase("large, hairy spider")
	click_row(0)

	# -- Leaving, dying, arriving --
	chars.receive("Room.Chars.Remove", 3)
	check(rows().size() == 3 and rows()[1].begins_with("big orc"), "one of two orcs gone: the orc's row stays for the other")
	chars.receive("Room.Chars.Remove", 1)
	check(rows() == ["big orc   · here, by hand", "large, hairy spider   · here"], "the selected one leaves or dies: its row goes: %s" % [rows()])
	check(panel.selected == "big orc" and panel.list.is_selected(0) and panel.facts.text.begins_with("[b]big orc[/b]")
		and not panel.facts.text.contains("uruk") and panel.provenance.text == "Body chosen by hand: orc_big.glb",
		"and the next one is shown, nothing stale of the one gone")
	chars.receive("Room.Chars.Add", {"id": 9, "name": "a xyzzy blob", "type": "npc"})
	check(rows().size() == 3 and rows()[2] == "xyzzy blob   · here" and panel.selected == "big orc", "an arrival gets a row; the selection stays")
	click_row(2)
	check(panel.provenance.text == "No archetype matches this name, so it is drawn with a stand-in body.",
		"a name no archetype matches: a stand-in, and the panel says so")
	chars.receive("Room.Chars.Update", {"id": 9, "name": "an angry xyzzy blob"})
	panel.refresh()
	check(rows()[2] == "xyzzy blob   · here" and rows().size() == 3, "a creature renamed in the room stays one row, under its first name: %s" % [rows()])
	room([{"id": 20, "name": "a grey wolf", "type": "npc"}, {"id": 21, "type": "npc"}, {"id": 22, "name": "*Legolas*"},
		{"id": 23, "name": "", "type": "npc"}])
	check(rows() == ["grey wolf   · here"] and panel.selected == "grey wolf" and panel.facts.text.begins_with("[b]grey wolf[/b]"),
		"a move: the list is the new room's, without the nameless and the players: %s" % [rows()])
	for id: int in [20, 21, 22, 23]:
		chars.receive("Room.Chars.Remove", id)
	check(rows().is_empty() and panel.selected.is_empty() and panel.facts.text.contains(NO_ONE) and panel.provenance.text.is_empty()
		and controls_disabled() == [true, true, true, true], "the last one gone: nobody here, the controls disabled, no facts left")
	examined.clear()
	panel.examine_button.pressed.emit()
	check(examined.is_empty(), "and Examine asks for nothing")

	# -- The filter --
	room(usual_room())
	type_filter("  WRAITH ")
	check(rows() == ["dark wraith   · not met"], "the filter searches everything known, met or only written about: %s" % [rows()])
	check(panel.count_label.text == "1 found", "the count line says how many the search found: %s" % panel.count_label.text)
	check(panel.selected == "dark wraith" and panel.facts.text.contains("Not met yet.") and not panel.facts.text.contains("Met in"),
		"one never met says so")
	check(panel.facts.text.contains("wiki:[/color] family Undead · lives Barrow-downs, Old Forest · ob GO"),
		"with what was written of it, a list as its items: %s" % panel.facts.text)
	panel.discovery_mode = true
	panel.show_selected()
	check(not panel.facts.text.contains("Written down") and not panel.facts.text.contains("Barrow-downs") and panel.facts.text.contains("Not met yet."),
		"Discovery mode leaves out what players wrote: it names places")
	panel.discovery_mode = false
	panel.show_selected()
	check(panel.facts.text.contains("Barrow-downs"), "and out of it they are back")
	panel.examine_button.pressed.emit()
	check(examined == ["look wraith"], "Examine works for one not here too: the command is only proposed")
	type_filter("willow")
	check(rows() == ["line:a willow sways gently here   · not met"], "a room line the importer could not name is found too: %s" % [rows()])
	# A "line:" entry is an entry of its own (MobDatabase.entry() used to find none: primary() was ""), with no
	# name to look at it by: the line's last word ("here") is no keyword, so Examine is disabled without one.
	var willow: String = "line:a willow sways gently here"
	check(MobDatabase.is_line(willow) and not MobDatabase.is_line("dark wraith") and not MobDatabase.is_line(""),
		"is_line() tells a line's key from a name")
	var line_entry: Dictionary = db.entry(willow)
	check(db.primary(willow) == willow and line_entry.get("room_lines", []) == ["A willow sways gently here."]
		and line_entry.get("tags", []) == ["A willow sways gently here."] and (line_entry.get("names", ["x"]) as Array).is_empty()
		and not bool(line_entry.get("met", true)) and (line_entry.get("sources", {}) as Dictionary).has("mobs.yml"),
		"entry() finds a line: key: %s" % [line_entry])
	check((db.entry("renegade uruk").get("names", []) as Array).has("A renegade uruk") and db.entry("dark wraith").has("sources")
		and db.primary("dark wraith") == "dark wraith" and db.primary("renegade uruk") == "renegade uruk", "a name's key is found as before")
	check(db.entry("line:nothing of the kind").is_empty() and db.entry("a willow sways gently here").is_empty()
		and db.entry("nobody at all").is_empty() and db.entry("").is_empty() and db.assignment(willow).is_empty(),
		"a key nobody filed gives nothing, a line without its prefix included")
	check(panel.selected == willow and panel.facts.text.begins_with("[b]%s[/b]" % willow)
		and panel.facts.text.contains("Tags:[/color] A willow sways gently here.") and panel.facts.text.contains("mobs.yml:[/color] level 5")
		and panel.facts.text.contains("Not met yet."), "its facts: the line and what was written under it: %s" % panel.facts.text)
	check(panel.examine_word(willow).is_empty() and panel.examine_button.disabled and not panel.assign_button.disabled,
		"with no keyword written down, Examine is disabled; a body can still be chosen")
	examined.clear()
	panel.examine_button.pressed.emit()
	check(examined.is_empty(), "no look is proposed for a line nobody could name")
	type_filter("alder")
	check(rows() == ["line:a black alder looms here   · not met"] and not panel.examine_button.disabled
		and panel.examine_word(panel.selected) == "alder", "a line with a keyword written down: Examine is enabled: %s" % [rows()])
	panel.examine_button.pressed.emit()
	check(examined == ["look alder"], "and proposes a look by that keyword, not by the line's last word: %s" % [examined])
	check(panel.facts.text.contains("Keywords:[/color] Alder, tree") and panel.facts.text.contains("mobs.yml:[/color] keywords Alder, tree"),
		"its keywords are among its facts: %s" % panel.facts.text)
	type_filter("empty")
	check(rows() == ["line:an empty record sits here   · not met"] and not panel.facts.text.contains("Written down")
		and panel.facts.text.contains("Tags:[/color] An empty record sits here."), "an empty record puts no heading over nothing: %s" % panel.facts.text)
	type_filter("wraith")
	check(not panel.examine_button.disabled and panel.examine_word("dark wraith") == "wraith", "back on a named one, Examine is enabled again")
	type_filter("orc")
	check(rows() == ["big orc   · here, by hand"], "a filter matching one standing here keeps its here mark: %s" % [rows()])
	type_filter("sneering")
	check(rows() == ["renegade uruk   · here, examined"], "found by a tag (its room line), it is still marked as here: %s" % [rows()])
	type_filter("zzzz")
	check(rows().is_empty() and panel.selected.is_empty() and panel.facts.text.contains(NO_ONE), "a filter nothing matches: no row, and it says so")
	type_filter("")
	check(rows().size() == 3 and panel.selected == "renegade uruk", "the filter cleared: the room again, the first selected: %s" % [rows()])
	panel.filter.edit()
	var editing: bool = panel.typing()
	panel.filter.unedit()
	check(editing and not panel.typing(), "typing() is true only while the filter is being typed into")

	# -- Edges --
	var width: float = panel.get_combined_minimum_size().x
	room([{"id": 30, "name": LONG_NAME, "type": "npc"}, {"id": 31, "name": "a [b]bold[/b] thing", "type": "npc"}])
	var long_key: String = MobDatabase.key_of(LONG_NAME)
	check(rows()[0] == long_key + "   · here" and panel.selected == long_key and panel.facts.text.begins_with("[b]%s[/b]" % long_key),
		"a very long name is shown whole in its row and its facts")
	await settle(2)
	check(is_equal_approx(panel.get_combined_minimum_size().x, width), "and does not widen the panel: %s, %s before"
		% [panel.get_combined_minimum_size().x, width])
	examined.clear()
	panel.examine_button.pressed.emit()
	check(examined == ["look rhun"], "its look is by its last word: %s" % [examined])
	click_row(1)
	check(panel.facts.text.begins_with("[b][lb]b]bold[lb]/b] thing[/b]"), "a name with brackets is shown as text, not read as BBCode: %s"
		% panel.facts.text.get_slice("\n", 0))
	for i: int in range(10):
		panel.refresh()
	check(rows().size() == 2 and panel.list.item_count == 2 and panel.selected == "[b]bold[/b] thing",
		"ten refreshes: the same two rows, the same selection")
	panel.toggle()
	room(usual_room())
	check(not panel.visible and rows().size() == 2, "closed, it does not follow the room")
	panel.toggle()
	check(panel.visible and rows().size() == 3 and panel.selected == "renegade uruk", "and opened again it is the room as it is now: %s" % [rows()])

	# -- The helpers --
	var lines: PackedStringArray = []
	MobPanel.add_fact(lines, "Tags", [])
	MobPanel.add_fact(lines, "Tags", null)
	MobPanel.add_fact(lines, "Tags", "orc")
	MobPanel.add_written(lines, null)
	MobPanel.add_written(lines, {})
	MobPanel.add_written(lines, [])
	check(lines.is_empty(), "nothing is written for a fact that is empty, missing or of the wrong type")
	MobPanel.add_fact(lines, "Flags", PackedStringArray(["a[1]", "b"]))
	check(lines == PackedStringArray(["[color=#8a9bb0]Flags:[/color] a[lb]1], b"]), "a fact's values are listed, escaped: %s" % [lines])
	check(MobPanel.describe_choice({}) == "?" and MobPanel.describe_choice({"archetype": "orc"}) == "orc"
		and MobPanel.describe_choice({"archetype": "orc", "model": "res://a/b/c.glb"}) == "orc, c.glb", "describe_choice")

	# -- Nothing left behind --
	check(not db.dirty or not db.persist, "(the database is never saved from here)")
	panel.queue_free()
	db.queue_free()
	chars.queue_free()
	await settle(3)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check(orphans() == orphans_before, "no node is left over: %d orphans, %d before" % [orphans(), orphans_before])

	if not failed:
		print("PASS: the Mobs panel: the room's list, the facts, selection, leaving and arriving, the filter, Examine, bodies by hand, the edges")
	end_test(1 if failed else 0)
