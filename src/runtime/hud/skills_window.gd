extends "res://src/runtime/hud/trade_window.gd"

# The skills window (the user, 2026-10-16: "Cannot open 'prac' or guild in just some room, to see all my skills with
# percentages and manacost and so on. In a nice, readable form"): the character's own skills and spells from MUME's
# general `prac` table as KnownSkills keeps it (MMapper.Char.Skills), openable in any room (SkillsList). A size class
# List (WindowPlace.fit()) of ListRows under one HudStyle.list_head(), the guild's columns (docs/current/ui-style.md 9;
# the Fable review of 2026-12-03, K1): the name, MUME's knowledge word, the percentage as a Meter, the mana and the
# casting time (spells only: MUME gives none for a skill, and no move cost for either); the skills and the spells each
# under their heading. The picked row's difficulty and class stand under the list (K2), and in its hover card.
#
# MUME's table gives a word, not a figure, so the percentage is the word's band (Fair: 61-70%) unless a teacher gave
# the exact figure that still fits the word (KnownSkills.exact_pct()); the bar stands at the band's middle, or at the
# exact figure. A skill not being trained (the table's `*`) is dim and says so in its card; one improved by use since the
# table has a small mark, for its word may have moved. A click on a column's head sorts by it, again turns the order
# round; the search narrows by name and asks nobody.
#
# Refresh, in the head where every list window has it (T4, P3; "Refresh skills" before, "prac" before that), sends the
# quiet `prac` (KnownSkills.request(), as "Refresh skills" in the slots' menu does;
# the user, 2026-10-18: "Add a small button to execute prac and see current manacost and other values in the prac
# output"): MMapper answers MUME's pager, reads the table in whichever heading the player's settings give it
# (MMapper.Char.Skills) and the window and its tooltips show the new figures; a table the pager cut short says so in
# the count under the list. A `prac` the player types fills the window the same way.
#
# Tooltips (the user, 2026-10-18: "Add tooltips to the skills panel. Name and then book values from the help files"):
# the pointer resting on a line shows its name, then MUME's book values from the help files (data/ui/skill_help.json,
# built by tools/skill_help_build.py: the help's category, its header fields such as Type, Casting, Level, Class and
# Min. Mana, and the first paragraph of what it says), then what the last `prac` said for this character (the word and
# its percentage, the mana a cast costs now, the casting time, the difficulty, the class). A name with no help page
# shows its name and the `prac` figures only. The card shows the skill's or spell's own picture, the one its slot
# cell uses (HudIcons), larger beside the name (the user, 2026-10-18: "Also, place a bigger icon in that tooltip");
# a name with no picture has none (K3: the user's own ask, kept). A list kept from an earlier session (SkillsList) is
# shown, said so in the count under the list, until MUME's comes.

## The list's columns (guide 9.2): the name expands; the knowledge word; the percentage as a meter; mana and casting.
const COLUMNS: Array[Dictionary] = [
	{"title": "Skill or spell", "width": 0.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"name"},
	{"title": "Knowledge", "width": 72.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"word"},
	{"title": "%", "width": 120.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"pct"},
	{"title": "Mana", "width": 40.0, "align": HORIZONTAL_ALIGNMENT_RIGHT, "sort_key": &"mana"},
	{"title": "Casting", "width": 72.0, "align": HORIZONTAL_ALIGNMENT_LEFT, "sort_key": &"casting"},
]
## The orders MUME's own words go in, for sorting.
const DIFFICULTIES: PackedStringArray = ["very easy", "easy", "normal", "hard", "very hard", "extremely hard"]
const CASTING: PackedStringArray = ["instant", "very short", "short", "normal", "long", "very long"]
## MUME's help pages for skills and spells, by name in lower case (tools/skill_help_build.py).
const HELP_PATH: String = "res://data/ui/skill_help.json"
## The width a tooltip's longer lines are wrapped at, in letters.
const TIP_WIDTH: int = 60
## The tooltip's picture, a square of this many pixels.
const TIP_ICON: float = 48.0

const SkillCell = preload("res://src/runtime/hud/skill_cell.gd")

signal slot_requested(entry_name: String, at: Vector2)

## A row with the tooltip card of its line (tip_card(), K3).
class SkillRow extends ListRow:
	var card: Callable

	func _make_custom_tooltip(for_text: String) -> Object:
		return card.call(for_text) if card.is_valid() and not for_text.is_empty() else null


var skills: KnownSkills = null
var search := search_field("Find a skill or spell…")
var role_all_button := small_button("All")
var role_skills_button := small_button("Skills")
var role_spells_button := small_button("Spells")
var role_filter: String = "all"
var refresh_button := small_button("↻")
var body_split := BoxContainer.new()
var list_pane := VBoxContainer.new()
var list_head: ListRow.Head = HudStyle.list_head(COLUMNS) as ListRow.Head
var rows_box := VBoxContainer.new()
## The list's scrolling body (HudStyle.scroll_body()).
var list: ScrollContainer = null
## The skill and spell pictures (HudIcons), as the slot cells show them.
var icons := HudIcons.new()
var slot_of: Callable
## Each shown line's tooltip name (lower case) -> "skill" or "spell", to find its picture.
var tip_kinds: Dictionary = {}
## skill_help.json's entries, read on the first tooltip.
var book: Dictionary = {}
var book_read: bool = false
## The count under the list, TINY dim.
var summary := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
## The picked row's details beside the list when wide, or below when narrow.
var details_scroll := ScrollContainer.new()
var details := VBoxContainer.new()
var details_rule: Control = null
## The name of the picked row (lower case), "" for none.
var chosen: String = ""
## A list kept from an earlier session, shown while MUME's has not come: KnownSkills.snapshot() with "saved" (a date).
var remembered: Dictionary = {}
var sorted_by: StringName = &"name"
var descending: bool = false

func _init() -> void:
	super()
	HeldNodes.own(self)
	name = "SkillsWindow"
	WindowPlace.fit(self, &"list")
	title.text = "Skills and spells"
	refresh_button.name = "RefreshSkills"
	refresh_button.custom_minimum_size = Vector2(HudStyle.WINDOW_HIT, HudStyle.WINDOW_HIT)
	refresh_button.tooltip_text = "Refresh skills and spells"
	refresh_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	refresh_button.pressed.connect(refresh)
	head_row.add_child(refresh_button)
	head_row.move_child(refresh_button, close_button.get_index())

	var tools := HBoxContainer.new()
	tools.name = "Tools"
	tools.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	column.add_child(tools)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(_text: String) -> void: rebuild())
	tools.add_child(search)
	for spec: Array in [[role_all_button, "all", "Show all skills and spells"],
			[role_skills_button, "skills", "Show skills only"],
			[role_spells_button, "spells", "Show spells only"]]:
		var btn: Button = spec[0]
		var mode: String = str(spec[1])
		btn.name = "Role_" + mode.capitalize()
		btn.toggle_mode = true
		btn.tooltip_text = str(spec[2])
		btn.set_pressed_no_signal(mode == role_filter)
		btn.pressed.connect(_set_role_filter.bind(mode))
		tools.add_child(btn)

	body_split.name = "BodySplit"
	body_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_split.add_theme_constant_override("separation", HudStyle.GAP)
	column.add_child(body_split)

	list_pane.name = "ListPane"
	list_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_pane.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	body_split.add_child(list_pane)
	list_head.sort.connect(sort_by)
	list_head.set_sorted(sorted_by, descending)
	list_pane.add_child(list_head)
	rows_box.name = "Rows"
	rows_box.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	list = HudStyle.scroll_body(rows_box)
	list_pane.add_child(list)

	details_rule = HudStyle.rule(true)
	details_rule.visible = false
	body_split.add_child(details_rule)

	details_scroll.name = "DetailsScroll"
	details_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details_scroll.visible = false
	body_split.add_child(details_scroll)

	details.name = "Details"
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	details_scroll.add_child(details)

	summary.name = "Count"
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(summary)
	# The status line in the foot (Refresh's word).
	add_footer()
	resized.connect(_on_resized)

func bind_skills(source: KnownSkills) -> void:
	skills = source
	skills.changed.connect(func() -> void:
		if visible:
			rebuild())

func open() -> void:
	DialogStack.present(self)
	if not status.is_pending():
		status.clear()
	rebuild()

func refresh() -> void:
	if CommandButton.awaits(refresh_button):
		return
	status.clear()
	if skills == null or not (skills.request() or skills.outstanding()):
		status.dropped("Not sent: no character in the game, or another request is still out.")
		return
	CommandButton.follow(refresh_button, skills.asked)
	status.follow(skills.asked, "Asked MUME for the list…", "The list is up to date.")

func _set_role_filter(mode: String) -> void:
	role_filter = mode
	role_all_button.set_pressed_no_signal(mode == "all")
	role_skills_button.set_pressed_no_signal(mode == "skills")
	role_spells_button.set_pressed_no_signal(mode == "spells")
	rebuild()

func _on_resized() -> void:
	if size.x > 0.0:
		fit_room(size)

func fit_room(room: Vector2) -> void:
	var wide: bool = room.x >= WindowShell.SPLIT_BREAKPOINT
	body_split.vertical = not wide
	details_scroll.custom_minimum_size.x = WindowShell.DETAIL_MIN_WIDTH if wide else 0.0
	details_scroll.size_flags_horizontal = Control.SIZE_FILL if wide else Control.SIZE_EXPAND_FILL
	if details_rule != null:
		details_rule.custom_minimum_size = Vector2(1.0, 0.0) if wide else Vector2(0.0, 1.0)
		details_rule.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_SHRINK_CENTER
		details_rule.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if wide else Control.SIZE_EXPAND_FILL

## The picked row's details beside the list when wide, or below when narrow.
func show_details() -> void:
	for child: Node in details.get_children():
		details.remove_child(child)
		child.queue_free()
	var line: Dictionary = {}
	for row: Node in rows_box.get_children():
		if row is ListRow and (row as ListRow).is_picked:
			line = row.get_meta(&"line", {})
	var has_detail: bool = not line.is_empty()
	details.visible = has_detail
	details_scroll.visible = has_detail
	if details_rule != null:
		details_rule.visible = has_detail
	if not has_detail:
		return
	var entry_name: String = TypedRead.text(line, "name")
	var heading := HudStyle.label(entry_name.left(1).to_upper() + entry_name.substr(1), HudStyle.TITLE_SIZE, &"title")
	details.add_child(heading)
	var pairs: Array = []
	var pct: String = pct_text(line)
	var word_text: String = TypedRead.text(line, "word")
	if not word_text.is_empty():
		pairs.append(["Knowledge", word_text + ((" · " + pct) if not pct.is_empty() else "")
			+ ("" if TypedRead.flag(line, "trained", true) else " · not training")])
	var mana_val: float = TypedRead.num(line, "mana", -1.0)
	if mana_val >= 0.0:
		pairs.append(["Mana", "%d" % int(mana_val)])
	for pair: Array in [["Casting", "casting"], ["Difficulty", "difficulty"], ["Class", "class"]]:
		var val: String = TypedRead.text(line, str(pair[1]))
		if not val.is_empty():
			pairs.append([pair[0], val])
	var facts: GridContainer = HudStyle.fact_rows(pairs)
	facts.name = "Facts"
	details.add_child(facts)
	var help: Dictionary = help_of(entry_name)
	var help_summary: String = TypedRead.text(help, "summary")
	if not help_summary.is_empty():
		var prose := HudStyle.text(help_summary, HudStyle.SMALL_SIZE, &"text_dim")
		prose.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(prose)

## Sorts by the column `key` (a sort_key of COLUMNS); the same column again turns the order round. Names and words go A
## to Z (and easy to hard) first, figures highest first.
func sort_by(key: StringName) -> void:
	if key == sorted_by:
		descending = not descending
	else:
		sorted_by = key
		descending = key in [&"word", &"pct", &"mana"]
	list_head.set_sorted(sorted_by, descending)
	rebuild()

## What is shown: MUME's table where it came whole, else the one remembered with what came over it. Name (lower
## case) -> row.
func source_rows() -> Dictionary:
	var kept: Dictionary = remembered.get("rows", {}) if remembered.get("rows") is Dictionary else {}
	if skills == null or not skills.known:
		return kept
	return skills.rows if skills.whole else kept.merged(skills.rows, true)

## The figures of one line: {name, word, low, high, exact, mana, casting, difficulty, class, trained, improved, spell}.
## `low` and `high` are the word's band (-1 without a word); `exact` the teacher's figure, -1 where there is none.
func line_of(key: String, row: Dictionary) -> Dictionary:
	var word: String = str(row.get("knowledge", ""))
	var range_of: Array = KnownSkills.band(word)
	var exact: int = -1
	var spell: bool = false
	var improved: bool = false
	if skills != null and skills.known:
		exact = skills.exact_pct(key)
		improved = skills.improved_since(key)
	if skills != null and skills.known and skills.rows.has(key):
		spell = skills.is_spell(key)
	else:
		var kept: Dictionary = remembered.get("pct", {}) if remembered.get("pct") is Dictionary else {}
		if kept.has(key) and (range_of.is_empty() or (int(kept[key]) >= int(range_of[0]) and (int(kept[key]) <= int(range_of[1]) or int(range_of[0]) > 100))):
			exact = int(kept[key]) if exact < 0 else exact
		var kind: String = str(row.get("kind", ""))
		spell = kind == "spell" if not kind.is_empty() else float(row.get("mana", -1.0)) >= 0.0 or not str(row.get("casting", "")).is_empty()
	return {"name": str(row.get("name", key)) if not str(row.get("name", "")).is_empty() else key.capitalize(),
		"word": word, "low": int(range_of[0]) if not range_of.is_empty() else -1,
		"high": int(range_of[1]) if not range_of.is_empty() else -1, "exact": exact,
		"mana": float(row.get("mana", -1.0)), "casting": str(row.get("casting", "")),
		"difficulty": str(row.get("difficulty", "")), "class": str(row.get("class", "")),
		"trained": bool(row.get("trained", true)), "improved": improved, "spell": spell}

## The percentage a line sorts by and its bar stands at: the exact figure, else the band's middle; -1 with neither.
static func pct_of(line: Dictionary) -> float:
	if int(line["exact"]) >= 0:
		return float(line["exact"])
	if int(line["low"]) < 0:
		return -1.0
	return (float(line["low"]) + float(line["high"])) / 2.0

## How a line's percentage reads: "64 %", "61–70 %", "101 %+", "" without a word (guide 2.5: the unit after a thin space).
static func pct_text(line: Dictionary) -> String:
	if int(line["exact"]) >= 0:
		return "%d %%" % int(line["exact"])
	if int(line["low"]) < 0:
		return ""
	if int(line["low"]) > 100:
		return "%d %%+" % int(line["low"])
	return "%d–%d %%" % [int(line["low"]), int(line["high"])]

## The lines as shown, narrowed by the search and sorted: [skills, spells].
func shown_lines() -> Array:
	var wanted: String = search.text.strip_edges().to_lower()
	var groups: Array = [[], []]
	var rows: Dictionary = source_rows()
	for key: String in rows:
		var line: Dictionary = line_of(key, rows[key])
		var is_spell: bool = TypedRead.flag(line, "spell")
		if role_filter == "skills" and is_spell:
			continue
		if role_filter == "spells" and not is_spell:
			continue
		if wanted.is_empty() or TypedRead.text(line, "name").to_lower().contains(wanted):
			(groups[1 if is_spell else 0] as Array).append(line)
	var key_of: String = "pct" if sorted_by == &"word" else String(sorted_by)
	var down: bool = descending
	for group: Array in groups:
		group.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var x: Variant = sort_value(a, key_of)
			var y: Variant = sort_value(b, key_of)
			if x == y:
				return str(a["name"]).naturalnocasecmp_to(str(b["name"])) < 0
			if x is String:
				var before: bool = str(x).naturalnocasecmp_to(str(y)) < 0
				return not before if down else before
			return float(x) > float(y) if down else float(x) < float(y))
	return groups

static func sort_value(line: Dictionary, key: String) -> Variant:
	match key:
		"pct":
			return pct_of(line)
		"mana":
			return float(line["mana"])
		"difficulty":
			var at: int = DIFFICULTIES.find(str(line["difficulty"]).to_lower())
			return float(at) if at >= 0 else 99.0
		"casting":
			var at: int = CASTING.find(str(line["casting"]).to_lower())
			return float(at) if at >= 0 else 99.0
	return str(line[key])

func rebuild() -> void:
	for child: Node in rows_box.get_children():
		rows_box.remove_child(child)
		child.queue_free()
	tip_kinds.clear()
	var groups: Array = shown_lines()
	var count: int = 0
	for g: int in range(2):
		var group: Array = groups[g]
		if group.is_empty():
			continue
		var heading := HudStyle.text("%s (%d)" % [["SKILLS", "SPELLS"][g], group.size()], HudStyle.TINY_SIZE, &"text_dim")
		heading.name = ["GroupSkills", "GroupSpells"][g]
		rows_box.add_child(heading)
		var index: int = 0
		for line: Dictionary in group:
			add_line(line, index)
			index += 1
			count += 1
	list_head.visible = count > 0
	show_details()
	summary.text = summary_text(count)
	if skills != null and skills.known and not skills.outstanding() and status.press == null:
		say("")
	HudStyle.allow(refresh_button, skills != null)

## One line's row: the name (with a mark when improved by use), the word, the percentage as a meter, mana and casting;
## dim while not being trained; its card the hover card (K3).
func add_line(line: Dictionary, index: int) -> void:
	var key: String = str(line["name"]).to_lower()
	var meter := Meter.new(&"accent")
	var at: float = pct_of(line)
	meter.set_value(maxf(at, 0.0), 100.0 if at >= 0.0 else 0.0)
	meter.figures.text = pct_text(line) if at >= 0.0 else "—"
	var kind: String = "spell" if bool(line["spell"]) else "skill"
	var named := SkillCell.new(str(line["name"]), str(line["name"]) + ("  ·" if bool(line["improved"]) else ""),
		icons.texture(key, kind), int(slot_of.call(str(line["name"]))) if slot_of.is_valid() else 0)
	named.slot_requested.connect(slot_requested.emit)
	var row := SkillRow.new([named, str(line["word"]), meter,
		str(int(line["mana"])) if float(line["mana"]) >= 0.0 else "", str(line["casting"])], COLUMNS)
	row.name = "Row_" + key.replace(" ", "_")
	row.index = index
	row.card = tip_card
	row.set_meta(&"line", line)
	row.set_picked(key == chosen)
	if not bool(line["trained"]):
		row.set_state(&"text_dim")
	var tip: String = tooltip_of(line, help_of(str(line["name"])))
	tip_kinds[tip.get_slice("\n", 0).to_lower()] = "spell" if bool(line["spell"]) else "skill"
	HudStyle.game_info(row, tip)
	row.picked.connect(func(picked: ListRow) -> void:
		chosen = key
		for other: Node in rows_box.get_children():
			if other is ListRow:
				(other as ListRow).set_picked(other == picked)
		show_details())
	rows_box.add_child(row)

func summary_text(count: int) -> String:
	var parts: PackedStringArray = []
	var fresh: bool = skills != null and skills.known
	var total: int = source_rows().size()
	if total == 0:
		return "No skills listed yet" if skills == null or not skills.outstanding() else "Asking MUME…"
	parts.append("%d known%s" % [total, (", %d shown" % count) if count != total else ""])
	var left: int = skills.sessions_left if fresh else int(remembered.get("sessionsLeft", -1))
	if left >= 0:
		parts.append("%d practice session%s left" % [left, "" if left == 1 else "s"])
	if not fresh:
		parts.append("kept from %s" % str(remembered.get("saved", "an earlier session")))
	elif not skills.whole:
		parts.append("list cut short")
	return " · ".join(parts)

## MUME's help page for `key` (lower case) from skill_help.json; {} where there is none.
func help_of(key: String) -> Dictionary:
	if not book_read:
		book_read = true
		var read: Variant = JsonFile.read(HELP_PATH)
		if read is Dictionary and (read as Dictionary).get("entries") is Dictionary:
			book = read["entries"]
	var found: Variant = book.get(key.to_lower())
	return found if found is Dictionary else {}

## A line's tooltip, given its help page (help_of(), {} for none): its name; MUME's book values (the help's category, header fields and first paragraph); then what
## the last `prac` said. Plain text, the longer lines wrapped.
static func tooltip_of(line: Dictionary, help: Dictionary) -> String:
	var shown: String = str(line["name"])
	var lines: PackedStringArray = [shown.left(1).to_upper() + shown.substr(1)]
	if not help.is_empty():
		if not str(help.get("category", "")).is_empty():
			lines.append(str(help["category"]))
		for pair: Variant in help.get("fields", []):
			if pair is Array and (pair as Array).size() == 2:
				lines.append("%s: %s" % [str(pair[0]), str(pair[1])])
		if not str(help.get("summary", "")).is_empty():
			lines.append_array(wrapped(str(help["summary"])))
	var now: PackedStringArray = []
	if not str(line["word"]).is_empty():
		var pct: String = pct_text(line)
		now.append(str(line["word"]) + ((" (%s)" % pct) if not pct.is_empty() else "")
			+ ("" if bool(line["trained"]) else ", not training"))
	if float(line["mana"]) >= 0.0:
		now.append("mana %d" % int(line["mana"]))
	for key: String in ["casting", "difficulty", "class"]:
		if not str(line[key]).is_empty():
			now.append("%s %s" % [key, str(line[key])])
	if not now.is_empty():
		lines.append("")
		lines.append_array(wrapped("Your prac: " + ", ".join(now)))
	return "\n".join(lines)

## The card a line's tooltip text is shown in: the picture beside the name, the rest small under them.
func tip_card(text: String) -> Control:
	var card := VBoxContainer.new()
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 4)
	card.add_child(rows)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	rows.add_child(head)
	var title: String = text.get_slice("\n", 0)
	var picture: Texture2D = icons.texture(title.to_lower(), str(tip_kinds.get(title.to_lower(), "")))
	if picture != null:
		var image := TextureRect.new()
		image.name = "Icon"
		image.texture = picture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.custom_minimum_size = Vector2(TIP_ICON, TIP_ICON)
		head.add_child(image)
	var name_label: Label = HudStyle.label(title, HudStyle.SMALL_SIZE, &"accent")
	name_label.name = "Name"
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(name_label)
	var rest: String = text.substr(title.length() + 1) if text.length() > title.length() else ""
	if not rest.is_empty():
		var body: Label = HudStyle.label(rest, HudStyle.TINY_SIZE, &"text")
		body.name = "Body"
		rows.add_child(body)
	return card

## `text` broken at spaces into lines of at most TIP_WIDTH letters.
static func wrapped(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	var current: String = ""
	for word: String in text.split(" ", false):
		if not current.is_empty() and current.length() + 1 + word.length() > TIP_WIDTH:
			out.append(current)
			current = word
		else:
			current = word if current.is_empty() else current + " " + word
	if not current.is_empty():
		out.append(current)
	return out

## The shown rows, skills then spells.
func shown_rows() -> Array[ListRow]:
	var found: Array[ListRow] = []
	for row: Node in rows_box.get_children():
		if row is ListRow:
			found.append(row as ListRow)
	return found

## The shown row of `name_of`, or null.
func row_of(name_of: String) -> ListRow:
	for row: ListRow in shown_rows():
		if str((row.get_meta(&"line", {}) as Dictionary).get("name", "")) == name_of:
			return row
	return null

## One shown line's tooltip, by name; "" where it is not shown. For the tests.
func tip(name_of: String) -> String:
	var row: ListRow = row_of(name_of)
	return row.tooltip_text if row != null else ""

## The names in the order shown, skills then spells, for the tests.
func shown_names() -> PackedStringArray:
	var names: PackedStringArray = []
	for row: ListRow in shown_rows():
		names.append(str((row.cells()[0] as SkillCell).label.text))
	return names

## One shown line's text in column `index` (the meter's figures for the percentage), by name; "" where it is not shown.
func cell(name_of: String, index: int) -> String:
	var row: ListRow = row_of(name_of)
	if row == null:
		return ""
	var at: Control = row.cells()[index]
	return (at as Meter).figures.text if at is Meter else (at as SkillCell).label.text if at is SkillCell else (at as Label).text

## The group titles shown, for the tests: "SKILLS (3)", "SPELLS (2)".
func group_titles() -> PackedStringArray:
	var titles: PackedStringArray = []
	for child: Node in rows_box.get_children():
		if child is Label:
			titles.append((child as Label).text)
	return titles
