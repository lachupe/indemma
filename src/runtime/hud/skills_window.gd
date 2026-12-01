extends "res://src/runtime/hud/trade_window.gd"

# The skills window (the user, 2026-10-16: "Cannot open 'prac' or guild in just some room, to see all my skills with
# percentages and manacost and so on. In a nice, readable form"): the character's own skills and spells from MUME's
# general `prac` table as KnownSkills keeps it (MMapper.Char.Skills), openable in any room (SkillsList). One line per
# skill or spell, the skills and the spells each under their word: the name, MUME's knowledge word, the percentage
# with a thin bar under it, the mana and the casting time (spells only: MUME gives none for a skill, and no move
# cost for either), the difficulty and the class.
#
# MUME's table gives a word, not a figure, so the percentage is the word's band (Fair: 61-70%) unless a teacher gave
# the exact figure that still fits the word (KnownSkills.exact_pct()); the bar stands at the band's middle, or at the
# exact figure. A skill not being trained (the table's `*`) is dim and says so; one improved by use since the table
# has a small mark, for its word may have moved. A click on a column's title sorts by it, again turns the order
# round; the search narrows by name and asks nobody.
#
# Skill and knowledge stand first (FEAT.435, the review page 5); with less room than HudStyle.NARROW_WIDTH (fit_room())
# the mana, casting, difficulty and class columns fold away and the selected line's stand on a details line under the
# table.
#
# The small "Refresh skills" button (FEAT.435; "prac" before) sends the quiet `prac` (KnownSkills.request(), as "Refresh skills" in the slots' menu does;
# the user, 2026-10-18: "Add a small button to execute prac and see current manacost and other values in the prac
# output"): MMapper answers MUME's pager, reads the table in whichever heading the player's settings give it
# (MMapper.Char.Skills) and the window and its tooltips show the new figures; a table the pager cut short says so in
# the summary. A `prac` the player types fills the window the same way.
#
# Tooltips (the user, 2026-10-18: "Add tooltips to the skills panel. Name and then book values from the help files"):
# the pointer resting on a line shows its name, then MUME's book values from the help files (data/ui/skill_help.json,
# built by tools/skill_help_build.py: the help's category, its header fields such as Type, Casting, Level, Class and
# Min. Mana, and the first paragraph of what it says), then what the last `prac` said for this character (the word and
# its percentage, the mana a cast costs now, the casting time, the difficulty, the class). A name with no help page
# shows its name and the `prac` figures only. The card shows the skill's or spell's own picture, the one its slot
# cell uses (HudIcons), larger beside the name (the user, 2026-10-18: "Also, place a bigger icon in that tooltip");
# a name with no picture has none. The window's other controls have no hover text. A list kept from an earlier session (SkillsList) is shown, dimmed in
# its summary, until MUME's comes.

const COLUMNS: PackedStringArray = ["Skill or spell", "Knowledge", "%", "Mana", "Casting", "Difficulty", "Class"]
## The columns that stay when the window is narrow: the name, the word and the percentage.
const KEPT_NARROW: int = 3
## What each column sorts by.
const KEYS: PackedStringArray = ["name", "pct", "pct", "mana", "casting", "difficulty", "class"]
const WIDTHS: PackedFloat32Array = [170.0, 74.0, 74.0, 44.0, 74.0, 74.0, 84.0]
## The orders MUME's own words go in, for sorting.
const DIFFICULTIES: PackedStringArray = ["very easy", "easy", "normal", "hard", "very hard", "extremely hard"]
const CASTING: PackedStringArray = ["instant", "very short", "short", "normal", "long", "very long"]
## The bar's colours: its track, and the part filled.
const TRACK := Color(0.23, 0.20, 0.16, 0.9)
const FILL := Color(0.69, 0.553, 0.337, 0.95)
## MUME's help pages for skills and spells, by name in lower case (tools/skill_help_build.py).
const HELP_PATH: String = "res://data/ui/skill_help.json"
## The width a tooltip's longer lines are wrapped at, in letters.
const TIP_WIDTH: int = 60
## The tooltip's picture, a square of this many pixels.
const TIP_ICON: float = 48.0

## The table, with the tooltip card of its lines (tip_card()).
class TipTree extends Tree:
	var card: Callable

	func _make_custom_tooltip(for_text: String) -> Object:
		return card.call(for_text) if card.is_valid() and not for_text.is_empty() else null


var skills: KnownSkills = null
var search := search_field("Find a skill or spell…")
var refresh_button := small_button("Refresh skills")
var list := table(COLUMNS.size(), TipTree.new())
## The skill and spell pictures (HudIcons), as the slot cells show them.
var icons := HudIcons.new()
## Each shown line's tooltip name (lower case) -> "skill" or "spell", to find its picture.
var tip_kinds: Dictionary = {}
## skill_help.json's entries, read on the first tooltip.
var book: Dictionary = {}
var book_read: bool = false
var summary := HudStyle.label("", HudStyle.TINY_SIZE, HudStyle.DIM)
## The selected line's folded columns (mana, casting, difficulty, class) while narrow.
var details := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var narrowed: bool = false
## A list kept from an earlier session, shown while MUME's has not come: KnownSkills.snapshot() with "saved" (a date).
var remembered: Dictionary = {}
var sort_column: int = 0
var descending: bool = false

func _init() -> void:
	super()
	name = "SkillsWindow"
	title.text = "Skills and spells"
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	column.add_child(tools)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(func(_text: String) -> void: rebuild())
	tools.add_child(search)
	refresh_button.name = "RefreshSkills"
	refresh_button.pressed.connect(refresh)
	tools.add_child(refresh_button)
	var width: float = 0.0
	for i: int in range(COLUMNS.size()):
		list.set_column_title(i, COLUMNS[i])
		list.set_column_expand(i, i == 0)
		list.set_column_custom_minimum_width(i, int(WIDTHS[i]))
		width += WIDTHS[i]
	list.custom_minimum_size = Vector2(width + 24.0, 420)
	(list as TipTree).card = tip_card
	list.column_title_clicked.connect(func(index: int, _button: int) -> void: sort_by(index))
	list.item_selected.connect(show_details)
	column.add_child(list)
	details.name = "Details"
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.visible = false
	column.add_child(details)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size = Vector2(width, 0)
	column.add_child(summary)
	# The status line under it (the prac button's word); also parents the base's footer controls, which are freed with it.
	add_footer()

func bind_skills(source: KnownSkills) -> void:
	skills = source
	skills.changed.connect(func() -> void:
		if visible:
			rebuild())

func open() -> void:
	visible = true
	rebuild()

## Asks MUME for its table again, quietly; the summary says when it could not go.
func refresh() -> void:
	if skills == null or not skills.request():
		say("Not sent: no character in the game, or a request is still out.", HudStyle.WARNING)
	else:
		say("Asked MUME for the list…")

## Fits the window to the room beside the room panel (FIX.739, WindowPlace.place()): with less than
## HudStyle.NARROW_WIDTH the columns after the percentage fold away (no title, no width, no text) and the selected
## line's figures stand on the details line; the name, word and percentage always show (FEAT.435).
func fit_room(room: Vector2) -> void:
	var narrow_now: bool = room.x < HudStyle.NARROW_WIDTH
	if narrow_now == narrowed:
		return
	narrowed = narrow_now
	var width: float = 0.0
	for i: int in range(COLUMNS.size()):
		var shown: bool = i < KEPT_NARROW or not narrowed
		list.set_column_custom_minimum_width(i, int(WIDTHS[i]) if shown else 0)
		list.set_column_clip_content(i, not shown)
		width += WIDTHS[i] if shown else 0.0
	list.custom_minimum_size.x = width + 24.0
	summary.custom_minimum_size.x = width
	rebuild()

## The selected line's folded columns on the details line, while narrow.
func show_details() -> void:
	var item: TreeItem = list.get_selected()
	var line: Variant = item.get_metadata(0) if item != null else null
	details.visible = narrowed and line is Dictionary
	if not details.visible:
		return
	var parts: PackedStringArray = []
	var row: Dictionary = line
	if float(row["mana"]) >= 0.0:
		parts.append("mana %d" % int(row["mana"]))
	for pair: Array in [["casting", "casting"], ["difficulty", "difficulty"], ["class", "class"]]:
		if not str(row[pair[0]]).is_empty():
			parts.append("%s %s" % [pair[1], str(row[pair[0]]).to_lower()])
	details.text = "%s: %s." % [str(row["name"]), ", ".join(parts) if not parts.is_empty() else "no more figures"]

## Sorts by column `index`; the same column again turns the order round. Names and words go A to Z (and easy to hard)
## first, figures highest first.
func sort_by(index: int) -> void:
	if KEYS[index] == KEYS[sort_column]:
		descending = not descending
	else:
		descending = KEYS[index] in ["pct", "mana"]
	sort_column = index
	rebuild()

## What is shown: MUME's table where it came, else the one remembered. Name (lower case) -> row.
func source_rows() -> Dictionary:
	if skills != null and skills.known:
		return skills.rows
	return remembered.get("rows", {}) if remembered.get("rows") is Dictionary else {}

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
		spell = skills.is_spell(key)
		improved = skills.improved_since(key)
	else:
		var kept: Dictionary = remembered.get("pct", {}) if remembered.get("pct") is Dictionary else {}
		if kept.has(key) and (range_of.is_empty() or (int(kept[key]) >= int(range_of[0]) and (int(kept[key]) <= int(range_of[1]) or int(range_of[0]) > 100))):
			exact = int(kept[key])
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

## How a line's percentage reads: "64%", "61–70%", "101%+", "" without a word.
static func pct_text(line: Dictionary) -> String:
	if int(line["exact"]) >= 0:
		return "%d%%" % int(line["exact"])
	if int(line["low"]) < 0:
		return ""
	if int(line["low"]) > 100:
		return "%d%%+" % int(line["low"])
	return "%d–%d%%" % [int(line["low"]), int(line["high"])]

## The lines as shown, narrowed by the search and sorted: [skills, spells].
func shown_lines() -> Array:
	var wanted: String = search.text.strip_edges().to_lower()
	var groups: Array = [[], []]
	var rows: Dictionary = source_rows()
	for key: String in rows:
		var line: Dictionary = line_of(key, rows[key])
		if wanted.is_empty() or str(line["name"]).to_lower().contains(wanted):
			(groups[1 if bool(line["spell"]) else 0] as Array).append(line)
	var key_of: String = KEYS[sort_column]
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
	list.clear()
	tip_kinds.clear()
	var root: TreeItem = list.create_item()
	var groups: Array = shown_lines()
	var count: int = 0
	for g: int in range(2):
		var group: Array = groups[g]
		if group.is_empty():
			continue
		var head: TreeItem = list.create_item(root)
		head.set_text(0, "%s (%d)" % [["Skills", "Spells"][g], group.size()])
		head.set_custom_color(0, HudStyle.ACCENT)
		head.set_selectable(0, false)
		for i: int in range(COLUMNS.size()):
			head.set_selectable(i, false)
		for line: Dictionary in group:
			add_line(head, line)
			count += 1
	for i: int in range(COLUMNS.size()):
		var marked: bool = KEYS[i] == KEYS[sort_column] and (i == sort_column or KEYS[i] != "pct")
		list.set_column_title(i, "" if narrowed and i >= KEPT_NARROW else COLUMNS[i] + ((" ▾" if descending else " ▴") if marked else ""))
	show_details()
	summary.text = summary_text(count)
	if skills != null and skills.known and not skills.outstanding():
		say("")
	refresh_button.disabled = skills == null or skills.outstanding()

func add_line(parent: TreeItem, line: Dictionary) -> void:
	var item: TreeItem = list.create_item(parent)
	# The mode first: setting it clears the cell's text.
	item.set_cell_mode(2, TreeItem.CELL_MODE_CUSTOM)
	var colour: Color = HudStyle.TEXT if bool(line["trained"]) else HudStyle.DIM
	item.set_text(0, str(line["name"]) + ("  ·" if bool(line["improved"]) else ""))
	item.set_text(1, str(line["word"]) + ("" if bool(line["trained"]) else " (not training)"))
	item.set_text(2, pct_text(line))
	item.set_metadata(0, line)
	if not narrowed:
		item.set_text(3, str(int(line["mana"])) if float(line["mana"]) >= 0.0 else "")
		item.set_text(4, str(line["casting"]))
		item.set_text(5, str(line["difficulty"]))
		item.set_text(6, str(line["class"]))
	item.set_text_alignment(2, HORIZONTAL_ALIGNMENT_RIGHT)
	item.set_text_alignment(3, HORIZONTAL_ALIGNMENT_RIGHT)
	for i: int in range(COLUMNS.size()):
		item.set_custom_color(i, colour if i < 3 else HudStyle.DIM)
	var tip: String = tooltip_of(line, help_of(str(line["name"])))
	tip_kinds[tip.get_slice("\n", 0).to_lower()] = "spell" if bool(line["spell"]) else "skill"
	for i: int in range(COLUMNS.size()):
		item.set_tooltip_text(i, tip)
	item.set_metadata(2, pct_of(line))
	item.set_custom_draw_callback(2, draw_bar)

## The thin bar under a line's percentage: the track, and the part filled up to it (Superb fills it).
func draw_bar(item: TreeItem, rect: Rect2) -> void:
	var value: float = float(item.get_metadata(2))
	if value < 0.0:
		return
	var bar := Rect2(rect.position.x + 4.0, rect.end.y - 4.0, rect.size.x - 8.0, 2.0)
	list.draw_rect(bar, TRACK)
	list.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(value / 100.0, 0.0, 1.0), bar.size.y)), FILL)

func summary_text(count: int) -> String:
	var parts: PackedStringArray = []
	var fresh: bool = skills != null and skills.known
	var total: int = source_rows().size()
	if total == 0:
		return "No list yet: press Refresh skills, or type prac." if skills == null or not skills.outstanding() else "Asked MUME for the list…"
	parts.append("%d known%s" % [total, (", %d shown" % count) if count != total else ""])
	var left: int = skills.sessions_left if fresh else int(remembered.get("sessionsLeft", -1))
	if left >= 0:
		parts.append("%d practice session%s left" % [left, "" if left == 1 else "s"])
	if not fresh:
		parts.append("kept from %s; Refresh skills for MUME's list" % str(remembered.get("saved", "an earlier session")))
	elif not skills.whole:
		parts.append("the list was cut short; Refresh skills to try again")
	parts.append("percentages are the word's range unless a teacher gave one")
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
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", HudStyle.panel(HudStyle.GROUND, 8.0, true))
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
	var name_label: Label = HudStyle.label(title, HudStyle.SMALL_SIZE, HudStyle.ACCENT)
	name_label.name = "Name"
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(name_label)
	var rest: String = text.substr(title.length() + 1) if text.length() > title.length() else ""
	if not rest.is_empty():
		var body: Label = HudStyle.label(rest, HudStyle.TINY_SIZE, HudStyle.TEXT)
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

## One shown line's tooltip, by name; "" where it is not shown. For the tests.
func tip(name_of: String) -> String:
	var root: TreeItem = list.get_root()
	if root != null:
		for head: TreeItem in root.get_children():
			for item: TreeItem in head.get_children():
				if item.get_text(0).trim_suffix("  ·") == name_of:
					return item.get_tooltip_text(0)
	return ""

## The names in the order shown, skills then spells, for the tests.
func shown_names() -> PackedStringArray:
	var names: PackedStringArray = []
	var root: TreeItem = list.get_root()
	if root != null:
		for head: TreeItem in root.get_children():
			for item: TreeItem in head.get_children():
				names.append(item.get_text(0))
	return names

## One shown line's text in column `index`, by name; "" where it is not shown.
func cell(name_of: String, index: int) -> String:
	var root: TreeItem = list.get_root()
	if root != null:
		for head: TreeItem in root.get_children():
			for item: TreeItem in head.get_children():
				if item.get_text(0).trim_suffix("  ·") == name_of:
					return item.get_text(index)
	return ""

## The group titles shown, for the tests: "Skills (3)", "Spells (2)".
func group_titles() -> PackedStringArray:
	var titles: PackedStringArray = []
	var root: TreeItem = list.get_root()
	if root != null:
		for head: TreeItem in root.get_children():
			titles.append(head.get_text(0))
	return titles
