# tier: fast
extends "res://tests/test_support.gd"

# The skills window in any room (src/runtime/hud/skills_window.gd, skills_list.gd; the user, 2026-10-16): MUME's general
# `prac` table as MMapper reads it (MMapper.Char.Skills) fills KnownSkills, with the difficulty and the `*` kept; a
# teacher's table (MMapper.Guild.Teacher) and a practice (MMapper.Guild.Practised) give exact percentages, trusted only
# while they fit the word of the next table. The window groups skills and spells, shows the word's band or the exact
# figure, the mana and casting time of spells, sorts by a column and narrows by a search. SkillsList keeps the table
# per character and shows the kept one before MUME's comes, without making anything known.
#
#   ./run.sh --headless --script tests/skills_window_smoke.gd

const WindowScript = preload("res://src/runtime/hud/skills_window.gd")
const SlotMenuScript = preload("res://src/runtime/hud/slot_menu.gd")
const ListScript = preload("res://src/runtime/hud/skills_list.gd")

const TABLE: Dictionary = {"sessionsLeft": 3, "complete": true, "paged": false, "rows": [
	{"name": "bash", "knowledge": "Fair", "trained": true, "difficulty": "Normal", "class": "Warrior"},
	{"name": "rescue", "knowledge": "Superb", "trained": true, "difficulty": "Easy", "class": "Warrior"},
	{"name": "concussion weapons", "knowledge": "Poor", "trained": false, "difficulty": "Hard", "class": "Warrior"},
	{"name": "armour", "knowledge": "Good", "trained": true, "difficulty": "Easy", "class": "Magic User",
		"mana": 20, "casting": "Short"},
	{"name": "magic missile", "knowledge": "Average", "trained": true, "difficulty": "Normal", "class": "Magic User",
		"mana": 10, "casting": "Very short"}]}

var failed: bool = false

func run() -> void:
	var skills := KnownSkills.new()
	root.add_child(skills)
	skills.receive(Protocol.MMAPPER_CHAR_SKILLS, TABLE)
	check(skills.known and skills.whole and skills.rows.size() == 5, "the table is known: %s" % [skills.rows])
	check(skills.sessions_left == 3, "the sessions left: %d" % skills.sessions_left)
	check(str(skills.rows["bash"]["difficulty"]) == "Normal", "the difficulty is kept")
	check(not bool(skills.rows["concussion weapons"]["trained"]), "the `*` is kept as trained false")
	check(skills.is_spell("armour") and not skills.is_spell("bash"), "spells are told by their mana")
	check(KnownSkills.band("Very good") == [81, 90] and KnownSkills.band("nonsense").is_empty(), "the bands")
	check(skills.exact_pct("bash") == -1, "no exact figure before a teacher")

	# A teacher, then a practice: exact figures where they fit the word.
	skills.receive(Protocol.MMAPPER_GUILD_TEACHER, {"teacher": "Grimbold", "kind": "skills", "rows": [
		{"name": "bash", "used": 4, "most": 10, "knowledgePct": 64, "difficulty": "Normal", "advice": ""}]})
	check(skills.exact_pct("bash") == 64, "the teacher's figure: %d" % skills.exact_pct("bash"))
	check(str(skills.rows["bash"]["kind"]) == "skill", "the teacher's kind is kept")
	skills.receive(Protocol.MMAPPER_GUILD_PRACTISED, {"name": "bash", "used": 5, "most": 10, "knowledgePct": 68})
	check(skills.exact_pct("bash") == 68, "the practice's figure: %d" % skills.exact_pct("bash"))
	# A new table where bash is Good now: 68 no longer fits, the band is all that is known; the kind survives.
	var moved: Dictionary = TABLE.duplicate(true)
	moved["rows"][0]["knowledge"] = "Good"
	skills.receive(Protocol.MMAPPER_CHAR_SKILLS, moved)
	check(skills.exact_pct("bash") == -1, "a figure outside the new word's band is not trusted")
	check(str(skills.rows["bash"]["kind"]) == "skill", "the kind outlives a new table")
	skills.receive(Protocol.MMAPPER_CHAR_SKILLS, TABLE)
	check(skills.exact_pct("bash") == 68, "back in the band, the figure is trusted again")
	skills.receive(Protocol.MMAPPER_CHAR_SKILLS, {"sessionsLeft": 3, "complete": false, "paged": true, "rows": [TABLE["rows"][0]]})
	check(skills.rows.size() == 5 and not skills.whole, "a table the pager cut takes no line away: %s" % [skills.rows.keys()])

	skills.receive(Protocol.MMAPPER_CHAR_SKILLS, TABLE)

	# The window.
	var window: Control = WindowScript.new()
	root.add_child(window)
	window.call("bind_skills", skills)
	window.set("slot_of", func(name_of: String) -> int: return 3 if name_of == "bash" else 0)
	var asked: Array = []
	window.connect("slot_requested", func(name_of: String, _at: Vector2) -> void: asked.append(name_of))
	window.call("open")
	var bash_cell: Control = window.call("row_of", "bash").cells()[0]
	var rescue_cell: Control = window.call("row_of", "rescue").cells()[0]
	check(bash_cell.pill.text == "In Slot 3" and rescue_cell.pill.text == "+ Put in Slot…", "the slot pills: %s / %s" % [bash_cell.pill.text, rescue_cell.pill.text])
	check(bash_cell.icon.custom_minimum_size == Vector2(28, 28), "28 px icons beside the names")
	rescue_cell.pill.pressed.emit()
	check(asked == ["rescue"], "a pill asks for the slot menu of its row: %s" % [asked])
	check(SlotMenuScript.put_command(5, "lightning bolt") == "#slot 5 lightning bolt", "the menu's choice is the #slot command")
	var titles: PackedStringArray = window.call("group_titles")
	check(titles == PackedStringArray(["SKILLS (3)", "SPELLS (2)"]), "the groups: %s" % [titles])
	var names: PackedStringArray = window.call("shown_names")
	check(names == PackedStringArray(["bash", "concussion weapons", "rescue", "armour", "magic missile"]),
		"sorted by name: %s" % [names])
	check(window.call("cell", "bash", 2) == "68 %", "the exact figure: %s" % window.call("cell", "bash", 2))
	check(window.call("cell", "rescue", 2) == "101 %+", "Superb: %s" % window.call("cell", "rescue", 2))
	check(window.call("cell", "magic missile", 2) == "46–60 %", "a band: %s" % window.call("cell", "magic missile", 2))
	check(window.call("cell", "armour", 3) == "20" and window.call("cell", "armour", 4) == "Short", "mana and casting")
	check(window.call("cell", "bash", 3) == "", "no mana for a skill")
	var untrained: ListRow = window.call("row_of", "concussion weapons")
	check(untrained.state == &"text_dim", "the `*` is said: the row is dim")
	check(window.call("shown_rows")[0] is ListRow and window.get_meta(WindowPlace.SIZE_CLASS, &"") == &"list",
		"ListRows (guide 9.1), the window a List (WindowPlace.fit())")
	check(str(window.get("summary").text).contains("3 practice sessions left"), "the summary: %s" % window.get("summary").text)
	# Tooltips (the user, 2026-10-18): the name, then the help file's book values, then the character's `prac`.
	var tip: String = window.call("tip", "magic missile")
	var tip_lines: PackedStringArray = tip.split("\n")
	check(tip_lines[0] == "Magic missile", "the tooltip starts with the name: %s" % tip)
	check(tip.contains("Min. Mana: 3") and tip.contains("Level: Level 1") and tip.contains("Class: Magic User"),
		"the book values from the help file: %s" % tip)
	check(tip.contains("Your prac: Average (46–60 %), mana 10, casting Very short"), "the prac figures: %s" % tip)
	check(tip.find("Min. Mana") < tip.find("Your prac"), "the book before the prac")
	var bash_tip: String = window.call("tip", "bash")
	check(bash_tip.begins_with("Bash\nWarrior Skill") and bash_tip.contains("knock a person down"),
		"a skill's category and what it does: %s" % bash_tip)
	check(bash_tip.contains("Fair (68 %)") and not bash_tip.contains("mana "), "a skill has no mana: %s" % bash_tip)
	for tip_line: String in bash_tip.split("\n"):
		check(tip_line.length() <= 80, "tooltip lines are wrapped: %s" % tip_line)
	check(str(window.call("tip", "concussion weapons")).contains("not training"), "the `*` in the tooltip")
	check(WindowScript.tooltip_of({"name": "unheard of", "word": "", "low": -1, "high": -1, "exact": -1, "mana": -1.0,
		"casting": "", "difficulty": "", "class": "", "trained": true}, {}) == "Unheard of", "no help page: the name only")
	# The card: the spell's own picture, larger, beside the name; the book and the prac under them.
	var card: Control = window.call("tip_card", tip)
	var icon: TextureRect = card.find_child("Icon", true, false)
	var icons := HudIcons.new()
	check(icon != null and icon.texture == icons.texture("magic missile", "spell") and icon.texture != null,
		"the spell's picture in the card")
	check(icon != null and icon.custom_minimum_size.x >= 40.0, "a bigger picture than the slot's")
	check((card.find_child("Name", true, false) as Label).text == "Magic missile", "the name beside it")
	check(str((card.find_child("Body", true, false) as Label).text).contains("Min. Mana: 3"), "the book under it")
	var bare: Control = window.call("tip_card", "Unheard of")
	check(bare.find_child("Icon", true, false) == null, "no picture where none is known")
	card.free()
	bare.free()
	var prac: Button = window.get("refresh_button")
	check(prac.text == "↻" and prac.name == "RefreshSkills" and prac.get_parent() == window.get("head_row"),
		"Refresh stands in the head: %s" % prac.text)
	# The picked row's difficulty and class stand under the list (K2).
	var missile: ListRow = window.call("row_of", "magic missile")
	missile.picked.emit(missile)
	var details: Control = window.get("details")
	var facts: Node = details.get_node_or_null("Facts")
	check(details.visible and facts != null and missile.is_picked, "the picked row's facts under the list")

	window.call("sort_by", &"pct")
	names = window.call("shown_names")
	check(names == PackedStringArray(["rescue", "bash", "concussion weapons", "armour", "magic missile"]),
		"sorted by percentage, highest first: %s" % [names])
	(window.get("search") as LineEdit).text = "miss"
	window.call("rebuild")
	names = window.call("shown_names")
	check(names == PackedStringArray(["magic missile"]), "the search: %s" % [names])
	check(window.call("group_titles") == PackedStringArray(["SPELLS (1)"]), "an empty group is not shown")

	# Kept between sessions, per character.
	var dir: String = OS.get_user_data_dir().path_join("test_skills_%d" % OS.get_process_id())
	var contexts := Contexts.new()
	contexts.session._profile = func() -> Dictionary: return {"slug": "aragorn"}
	var feature: Node = ListScript.new()
	feature.set("store_dir", dir)
	feature.call("bind_contexts", contexts)
	root.add_child(feature)
	feature.call("bind", skills)
	skills.receive(Protocol.MMAPPER_CHAR_SKILLS, TABLE)
	IoQueue.flush_shared()
	var path: String = dir.path_join("aragorn.json")
	check(FileAccess.file_exists(path), "the table is kept at %s" % path)

	var fresh := KnownSkills.new()
	root.add_child(fresh)
	var later: Node = ListScript.new()
	later.set("store_dir", dir)
	later.call("bind_contexts", contexts)
	root.add_child(later)
	later.call("bind", fresh)
	later.call("open")
	window.hide()
	var shown: Control = later.get("window")
	check(shown.visible, "the window opens")
	names = shown.call("shown_names")
	check(names.size() == 5, "the kept table is shown before MUME's: %s" % [names])
	if shown.get_parent() == null:
		root.add_child(shown)
	shown.size = Vector2(760, 560)
	shown.position = Vector2(40, 40)
	await create_timer(2.0).timeout
	print("SNAPINFO ", shown.is_inside_tree(), shown.is_visible_in_tree(), shown.get_global_rect(), shown.modulate)
	await snap("MAPEDIT.1793-1-first-opening-kept-list")
	check(shown.call("cell", "bash", 2) == "68 %", "with its kept figure: %s" % shown.call("cell", "bash", 2))
	check(str(shown.get("summary").text).contains("kept from"), "and says it is kept: %s" % shown.get("summary").text)
	check(not fresh.known and fresh.knows("bash") == ActionFacts.UNSAID, "nothing is known from the file")
	check(int(fresh.pct.get("bash", -1)) == 68, "the kept figures join KnownSkills'")
	var cut: Dictionary = {"sessionsLeft": 3, "complete": false, "paged": true, "rows": [{"name": "bash", "knowledge": "Good"}]}
	fresh.receive(Protocol.MMAPPER_CHAR_SKILLS, cut)
	IoQueue.flush_shared()
	names = shown.call("shown_names")
	check(names.size() == 5 and shown.call("cell", "bash", 1) == "Good", "a cut table replaces no line of the kept list: %s" % [names])
	check(shown.call("group_titles") == PackedStringArray(["SKILLS (3)", "SPELLS (2)"]), "and the kept spells stay spells: %s" % [shown.call("group_titles")])
	await snap("MAPEDIT.1793-2-after-short-answer")
	check((JsonFile.read(path) as Dictionary).get("rows", {}).size() == 5, "and is not kept in its place")
	skills.receive(Protocol.MMAPPER_CHAR_SKILLS, cut)
	check(skills.rows.size() == 5 and str(skills.rows["bash"]["knowledge"]) == "Good" and not skills.whole,
		"nor of the list MUME gave before: %s" % [skills.rows.keys()])
	later.call("close")
	check(not shown.visible, "close closes it")

	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(dir)
	for node: Node in [skills, window, feature, fresh, later]:
		node.queue_free()
	await process_frame
	await process_frame
	end_test(1 if failed else 0)
