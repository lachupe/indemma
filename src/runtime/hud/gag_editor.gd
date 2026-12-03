class_name GagEditor
extends PanelContainer

# The Gag editor (FEAT.35; docs/tasks/play-readiness/spec.md, Gags, Editor): opened from the Log's menu on a line
# (LogMenu, "Gag this line…"), it makes a Gag from that line: since FEAT.368 a `#gag` action in the player's Core
# rules (save_gag: CommandEngine's #gag), in powwow's pattern syntax (ActionPattern). It stands beside MMapper's rule
# editor (LogRuleEditor), which ranks lines; this one only keeps them out of the Log. It sits on the actions as an
# editor of `#gag` actions only; other actions are typed (#action) or written in actions.txt.
#
# The line (LineStart.clean(), as the Gags read it) is shown twice:
#   - as text to drag over: any span, words or part of a word, becomes any text (mark_span()); "Clear spans" undoes them;
#   - as word buttons: a click cycles a word literal -> one word -> any text (a Gag: `$1`, `&1`; a Highlight: `%w`,
#     `%d` for a number, `*`); in a Highlight Alt-click makes it a choice `{...}`, whose alternatives are typed in the
#     field that opens (the word first, `|` between).
# In a Highlight a word MUME showed in a colour or in bold offers it as a condition (a toggle: "Gandalf: bold").
# The action is ignore (keep the line out of the Log). A Gag may be given a label, a Highlight a group (none by default).
# The preview shows the rule's text and whether it matches the clicked line; Save writes it, and it gags the next
# matching line at once. Escape or Cancel closes. Small, restrained text.
#
# Opened by "Highlight this line…" (open_highlight_for(), FEAT.43) the same editor makes a Highlight instead and saves it
# to highlights.txt (HighlightList): the action row becomes the style -- the part drawn (the whole line, or a word or
# placeholder of the rule), a colour of HighlightRule.PALETTE, bold, and the attention (colour only, pulse, notice).

signal closed
## A step's heading (FEAT.432; HudStyle.group_heading(), the guide's 2.4), its help under it where the words carry
## one after ": ".
static func step(column: Container, words_shown: String) -> void:
	var parts: PackedStringArray = words_shown.split(": ", true, 1)
	HudStyle.group_heading(column, parts[0])
	if parts.size() > 1:
		var help: Label = HudStyle.text(parts[1].left(1).to_upper() + parts[1].substr(1), HudStyle.TINY_SIZE, &"text_dim")
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(help)

## A rule was saved: the Gag's pattern, or the Highlight's text as written to highlights.txt.
signal saved(rule: String)

## What a click cycles a word through; `%d` only for a number.
const FORMS: PackedStringArray = ["text", "word", "number", "any"]

## Saves a Gag: Callable(pattern: String, label: String) -> String, "" when saved, else why not (`#gag` in the Core rules).
var save_gag: Callable
## The Highlight list the editor saves to in highlight mode (FEAT.43).
var highlights: HighlightList
## "gag" (open_for()) or "highlight" (open_highlight_for()).
var mode: String = "gag"
## The highlight mode's part (a word's index, -1 the whole line), colour name, bold, attention (1-3).
var part: int = -1
var colour_name: String = "yellow"
var bold: bool = true
var attention: int = 1
## Each word's key in the rule as rule_text() last wrote it (`$2`, the word's text; absent where it has none).
var keys_of: Dictionary[int, String] = {}
## The line as the Gags read it, and the entry's ANSI text (for its colours).
var sample: String = ""
var ansi: String = ""
## The words: {start, end, form ("text", "word", "number", "any", "choice"), options (a choice's, "a|b"), colour
## (the attributes MUME showed it in, "bold+red", "" for none), condition (bool)}.
var words: Array[Dictionary] = []
## Spans made `*`: [start, end) pairs, kept merged and sorted.
var spans: Array[Vector2i] = []
## The word whose alternatives the choice field edits, -1 for none.
var choosing: int = -1

var title := HudStyle.label("Gag", HudStyle.WINDOW_SIZE, HudStyle.TITLE)
var close_button := Button.new()
var span_field := LineEdit.new()
var word_row := HFlowContainer.new()
var choice_field := LineEdit.new()
var colour_row := HFlowContainer.new()
var group_field := LineEdit.new()
var group_label := HudStyle.label("Label", HudStyle.SMALL_SIZE, HudStyle.TEXT)
var rule_label := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.TEXT)
var verdict_label := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.DIM)
var error_label := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.WARNING)
var clear_button := Button.new()
## The rule written by hand (FEAT.432: the raw expression as an advanced detail), "" while it is built from the words.
## A click on a word or a drag builds it anew.
var raw_text: String = ""
var raw_button := Button.new()
var raw_field := LineEdit.new()
var cancel_button := Button.new()
var save_button := Button.new()
var word_buttons: Array[Button] = []
var colour_buttons: Array[Button] = []
var action_label := HudStyle.label("Action: ignore", HudStyle.SMALL_SIZE, HudStyle.TEXT)
var style_row := HFlowContainer.new()
var part_button := OptionButton.new()
var colour_button := OptionButton.new()
var bold_box := CheckBox.new()
var attention_button := OptionButton.new()

func _init() -> void:
	name = "GagEditor"
	visible = false
	# The Compact class's width (guide 8.2), without WindowPlace.fit()'s two sizes: an editor of one line has one size.
	custom_minimum_size.x = WindowPlace.class_width(&"compact", Vector2.ZERO)
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "Close"
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	span_field.editable = false
	span_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	span_field.gui_input.connect(on_span_input)
	# In the review's order (FEAT.432, page 6): the selected Line, the Match, the Effect, the Preview.
	step(column, "Line")
	column.add_child(span_field)
	var spans_row := HBoxContainer.new()
	spans_row.add_child(HudStyle.label("Drag over text to make it *", HudStyle.SMALL_SIZE, HudStyle.DIM))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spans_row.add_child(gap)
	clear_button.text = "Clear spans"
	spans_row.add_child(clear_button)
	column.add_child(spans_row)
	word_row.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	word_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	step(column, "Match: click a word to make it a word, a number or anything")
	column.add_child(word_row)
	choice_field.placeholder_text = "one|other"
	choice_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	choice_field.visible = false
	choice_field.text_changed.connect(func(text: String) -> void: set_choice(choosing, text))
	column.add_child(choice_field)
	colour_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	column.add_child(colour_row)
	step(column, "Effect")
	var group_row := HBoxContainer.new()
	group_row.add_theme_constant_override("separation", HudStyle.GAP)
	group_row.add_child(action_label)
	var gap2 := Control.new()
	gap2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group_row.add_child(gap2)
	group_row.add_child(group_label)
	group_field.placeholder_text = "none"
	group_field.custom_minimum_size.x = 120.0
	group_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	group_row.add_child(group_field)
	column.add_child(group_row)
	build_style_row()
	column.add_child(style_row)
	rule_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	step(column, "Preview")
	column.add_child(rule_label)
	column.add_child(verdict_label)
	# The advanced detail: the rule as written, to change by hand.
	raw_button.name = "EditByHand"
	raw_button.toggle_mode = true
	HudStyle.window_button(raw_button, "Edit the rule by hand")
	raw_button.toggled.connect(func(on: bool) -> void:
		raw_field.visible = on
		if not on:
			raw_text = ""
		refresh())
	column.add_child(raw_button)
	raw_field.name = "RuleByHand"
	raw_field.visible = false
	raw_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	raw_field.text_changed.connect(func(text: String) -> void:
		raw_text = text
		refresh())
	column.add_child(raw_field)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.visible = false
	column.add_child(error_label)
	# [Cancel] [Save], Save the primary (FEAT.239).
	HudStyle.window_button(cancel_button, "Cancel")
	HudStyle.window_button(save_button, "Save gag", &"primary")
	column.add_child(HudStyle.window_foot([cancel_button, save_button] as Array[Button]))
	clear_button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	HudStyle.keep_keys_away(clear_button)
	clear_button.pressed.connect(clear_spans)
	cancel_button.pressed.connect(close)
	save_button.pressed.connect(save)
	# Enter in a field is the primary, Save (FEAT.239: the editor holds the keyboard while it is typed in).
	for field: LineEdit in [choice_field, group_field, raw_field]:
		field.text_submitted.connect(func(_text: String) -> void:
			if not save_button.disabled:
				save_button.pressed.emit())

## The highlight mode's style controls: part, colour, bold, attention.
func build_style_row() -> void:
	style_row.add_theme_constant_override("h_separation", HudStyle.GAP)
	style_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	style_row.visible = false
	style_row.add_child(HudStyle.label("Part", HudStyle.SMALL_SIZE, HudStyle.TEXT))
	style_row.add_child(part_button)
	for name_of: String in HighlightRule.PALETTE:
		colour_button.add_item(name_of)
	colour_button.add_item("none")
	style_row.add_child(colour_button)
	bold_box.text = "bold"
	style_row.add_child(bold_box)
	for words: String in ["colour only", "pulse", "notice"]:
		attention_button.add_item(words)
	style_row.add_child(attention_button)
	for control: Control in [part_button, colour_button, bold_box, attention_button]:
		control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(control)
	part_button.item_selected.connect(func(index: int) -> void:
		part = part_button.get_item_id(index) - 1
		refresh())
	colour_button.item_selected.connect(func(index: int) -> void:
		colour_name = colour_button.get_item_text(index) if colour_button.get_item_text(index) != "none" else ""
		refresh())
	bold_box.toggled.connect(func(on: bool) -> void:
		bold = on
		refresh())
	attention_button.item_selected.connect(func(index: int) -> void:
		attention = index + 1
		refresh())

## Opens the editor to make a Highlight of an ImportantLog entry ({plain, text}) or a line's plain text (FEAT.43).
func open_highlight_for(entry_or_text: Variant) -> void:
	open_for(entry_or_text)
	mode = "highlight"
	part = -1
	colour_name = "yellow"
	bold = true
	attention = 1
	colour_button.select(HighlightRule.PALETTE.keys().find(colour_name))
	bold_box.set_pressed_no_signal(bold)
	attention_button.select(attention - 1)
	refresh()

## Opens the editor for an ImportantLog entry ({plain, text}) or a line's plain text.
func open_for(entry_or_text: Variant) -> void:
	mode = "gag"
	var entry: Dictionary = entry_or_text if entry_or_text is Dictionary else {}
	var plain: String = str(entry.get("plain", AnsiText.strip(str(entry.get("text", ""))))) if entry_or_text is Dictionary else str(entry_or_text)
	sample = LineStart.clean(plain)
	ansi = str(entry.get("text", ""))
	spans.clear()
	choosing = -1
	raw_text = ""
	raw_button.set_pressed_no_signal(false)
	raw_field.visible = false
	words = words_of(sample, ansi)
	span_field.text = sample
	group_field.text = ""
	group_field.placeholder_text = "none"
	show_error("")
	build_buttons()
	refresh()
	visible = true

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

## The words of `line` with their places, and the attributes each is shown in (from `ansi`, "" for none).
static func words_of(line: String, ansi_text: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	var styles: Array = []
	var offset: int = -1
	if not ansi_text.is_empty():
		var shown: Array = LineRuleList.attributes_of(ansi_text)
		offset = str(shown[0]).find(line)
		styles = shown[1]
	var at: int = 0
	while at < line.length():
		if line[at] == " ":
			at += 1
			continue
		var end: int = at
		while end < line.length() and line[end] != " ":
			end += 1
		found.append({"start": at, "end": end, "form": "text", "options": "", "condition": false,
			"colour": style_of(styles, offset + at, offset + end) if offset >= 0 else ""})
		at = end
	return found

## The attributes every character of [from, to) is shown in, "bold+red" or "" for none or mixed.
static func style_of(styles: Array, from: int, to: int) -> String:
	if from < 0 or to > styles.size() or from >= to:
		return ""
	var first: Array = styles[from]
	for at: int in range(from, to):
		if styles[at] != first:
			return ""
	var names: PackedStringArray = []
	if bool(first[0]):
		names.append("bold")
	if int(first[1]) >= 0:
		names.append(GagRule.ATTRIBUTES[int(first[1]) + 1])
	return "+".join(names)

func build_buttons() -> void:
	for button: Button in word_buttons + colour_buttons:
		button.queue_free()
	word_buttons.clear()
	colour_buttons.clear()
	for index: int in words.size():
		var button := Button.new()
		button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(button)
		button.gui_input.connect(on_word_input.bind(index))
		button.pressed.connect(cycle.bind(index))
		word_row.add_child(button)
		word_buttons.append(button)
		var toggle := Button.new()
		toggle.toggle_mode = true
		toggle.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(toggle)
		toggle.toggled.connect(func(on: bool) -> void:
			words[index]["condition"] = on
			refresh())
		toggle.visible = false
		colour_row.add_child(toggle)
		colour_buttons.append(toggle)

## A plain click on word `index`: its next form (literal, %w, %d for a number, *). A choice goes back to literal.
func cycle(index: int) -> void:
	if index < 0 or index >= words.size() or covered(index):
		return
	raw_text = ""
	var word: Dictionary = words[index]
	var text: String = word_text(index)
	if str(word["form"]) == "choice":
		word["form"] = "text"
	else:
		var at: int = (FORMS.find(str(word["form"])) + 1) % FORMS.size()
		if FORMS[at] == "number" and (mode == "gag" or not text.is_valid_int()):
			at = (at + 1) % FORMS.size()
		word["form"] = FORMS[at]
	if choosing == index:
		end_choice()
	refresh()

## Alt-click on a word: a choice of alternatives, the word first; the field opens to type them.
func on_word_input(event: InputEvent, index: int) -> void:
	var press := event as InputEventMouseButton
	if press == null or not press.pressed or press.button_index != MOUSE_BUTTON_LEFT or not press.alt_pressed or mode == "gag":
		return
	make_choice(index)
	word_buttons[index].accept_event()

func make_choice(index: int, options: String = "") -> void:
	if index < 0 or index >= words.size() or covered(index):
		return
	var word: Dictionary = words[index]
	word["form"] = "choice"
	word["options"] = options if not options.is_empty() else (str(word["options"]) if not str(word["options"]).is_empty() else word_text(index))
	choosing = index
	choice_field.text = str(word["options"])
	choice_field.visible = true
	refresh()

func set_choice(index: int, options: String) -> void:
	if index < 0 or index >= words.size():
		return
	raw_text = ""
	words[index]["options"] = options
	refresh()

func end_choice() -> void:
	choosing = -1
	choice_field.visible = false

## The mouse let go over the line's text: the selection, if any, becomes a `*` span.
func on_span_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if press == null or press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if span_field.has_selection():
		mark_span(span_field.get_selection_from_column(), span_field.get_selection_to_column())
		span_field.deselect()

## Makes [from, to) of the line `*`; the words it covers go back to literal.
func mark_span(from: int, to: int) -> void:
	from = clampi(from, 0, sample.length())
	to = clampi(to, 0, sample.length())
	if to <= from:
		return
	raw_text = ""
	spans.append(Vector2i(from, to))
	spans.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x)
	var merged: Array[Vector2i] = []
	for span: Vector2i in spans:
		if not merged.is_empty() and span.x <= merged[-1].y:
			merged[-1].y = maxi(merged[-1].y, span.y)
		else:
			merged.append(span)
	spans = merged
	for index: int in words.size():
		if covered(index):
			words[index]["form"] = "text"
			words[index]["condition"] = false
			if choosing == index:
				end_choice()
	refresh()

func clear_spans() -> void:
	raw_text = ""
	spans.clear()
	refresh()

func word_text(index: int) -> String:
	return sample.substr(int(words[index]["start"]), int(words[index]["end"]) - int(words[index]["start"]))

## Whether word `index` overlaps a `*` span.
func covered(index: int) -> bool:
	for span: Vector2i in spans:
		if span.x < int(words[index]["end"]) and span.y > int(words[index]["start"]):
			return true
	return false

## The rule's text as gags.txt writes it, its colour condition included.
func rule_text() -> String:
	var out: String = ""
	var placeholders: int = 0
	var keys: PackedStringArray = []
	var at: int = 0
	var word_at: Dictionary[int, int] = {}
	keys_of.clear()
	for index: int in words.size():
		word_at[int(words[index]["start"])] = index
	while at < sample.length():
		var span: Vector2i = span_at(at)
		if span.y > at:
			if not out.ends_with("*"):
				out += "*"
				placeholders += 1
			at = span.y
			continue
		if word_at.has(at) and not covered(word_at[at]):
			var index: int = word_at[at]
			var word: Dictionary = words[index]
			var form: String = word["form"]
			var key: String = ""
			if form != "text":
				var piece: String = {"word": "%w", "number": "%d", "any": "*"}.get(form, "")
				if form == "choice":
					var options: PackedStringArray = []
					for option: String in str(word["options"]).split("|"):
						options.append(escaped(option, true))
					piece = "{%s}" % "|".join(options)
				if piece == "*" and out.ends_with("*"):
					piece = ""
				else:
					placeholders += 1
				out += piece
				key = "$%d" % placeholders
				at = int(word["end"])
			else:
				var text: String = word_text(index)
				out += escaped(text, false)
				key = text if offers_word_key(index) else ""
				at = int(word["end"])
			if not key.is_empty():
				keys_of[index] = key
			if bool(word["condition"]) and not key.is_empty() and not str(word["colour"]).is_empty():
				keys.append("%s=%s" % [key, word["colour"]])
			continue
		out += escaped(sample[at], false)
		at += 1
	if not keys.is_empty():
		out += GagRule.SEPARATOR + ", ".join(keys)
	return out

## The `*` span holding `at`, or (at, at).
func span_at(at: int) -> Vector2i:
	for span: Vector2i in spans:
		if span.x <= at and at < span.y:
			return span
	return Vector2i(at, at)

## Whether a literal word can carry a colour condition by its own text: no `,` `=` or `$` in it, and no earlier
## literal word with the same text (the condition names the first one).
func offers_word_key(index: int) -> bool:
	var text: String = word_text(index)
	if text.contains(",") or text.contains("=") or text.begins_with("$"):
		return false
	for earlier: int in index:
		if word_text(earlier) == text:
			return false
	return true

## A piece of the line as the rule's text writes it: `\`, `*`, `%` and `{` escaped; in a choice `|` and `}` too.
static func escaped(text: String, in_choice: bool) -> String:
	var out: String = ""
	for character: String in text:
		if character in ["\\", "*", "%", "{"] or (in_choice and character in ["|", "}"]):
			out += "\\"
		out += character
	return out

## A Gag's pattern (ActionPattern's syntax), from the start of the line: a word's "word" form is `$N`, "any" and a
## span `&N` (N counting up; two in a row are one).
func pattern_text() -> String:
	var out: String = "^"
	var slot: int = 0
	var at: int = 0
	var word_at: Dictionary[int, int] = {}
	for index: int in words.size():
		word_at[int(words[index]["start"])] = index
	while at < sample.length():
		var span: Vector2i = span_at(at)
		var any: bool = span.y > at
		var index: int = word_at.get(at, -1)
		if not any and index >= 0 and not covered(index) and str(words[index]["form"]) != "text":
			if str(words[index]["form"]) == "any":
				any = true
			elif slot < 9:
				slot += 1
				out += "$%d" % slot
				at = int(words[index]["end"])
				continue
		if any:
			if not (out.length() >= 2 and out[-2] == "&"):
				slot += 1
				out += "&%d" % mini(slot, 9)
			at = span.y if span.y > at else int(words[index]["end"])
			continue
		out += ActionPattern.literal_piece(sample[at])
		at += 1
	return out

## The text the editor saves: the Gag's pattern, or in highlight mode the rule and its style after " => ".
func saved_text() -> String:
	return raw_text if not raw_text.is_empty() else built_text()

## The text built from the words, the spans and the style.
func built_text() -> String:
	if mode != "highlight":
		return pattern_text()
	var text: String = rule_text()
	if not keys_of.has(part):
		part = -1
	return text + HighlightRule.SEPARATOR + HighlightRule.style_text(keys_of.get(part, ""), colour_name, bold, attention)

## The rule, compiled, and whether it matches the clicked line (its colours included).
func preview() -> Dictionary:
	var text: String = saved_text()
	if mode != "highlight":
		var pattern: Dictionary = ActionPattern.compile(text)
		return {"text": "#gag " + text, "error": str(pattern["error"]), "matches": not ActionPattern.captures(pattern, sample).is_empty()}
	var compiled: GagRule = GagRule.compile(text)
	if mode == "highlight":
		var lit: HighlightRule = HighlightRule.compile(text)
		compiled = lit.rule if lit.rule != null and lit.error.is_empty() else GagRule.new()
		compiled.error = lit.error
	if not compiled.error.is_empty():
		return {"text": text, "error": compiled.error, "matches": false}
	var hits: bool = false
	if compiled.colour.is_empty():
		hits = RegEx.create_from_string(compiled.regex).search(sample) != null
	else:
		hits = LineRuleList.colour_matches({"regex": compiled.regex, "colour": compiled.colour}, sample, ansi)
	return {"text": text, "error": "", "matches": hits}

func refresh() -> void:
	for index: int in word_buttons.size():
		var word: Dictionary = words[index]
		var button: Button = word_buttons[index]
		var form: String = word["form"]
		var shapes: Dictionary = {"word": "%w", "number": "%d", "any": "*"} if mode == "highlight" else {"word": "$", "any": "&"}
		button.text = word_text(index) if form == "text" else shapes.get(form, "{%s}" % word["options"])
		button.disabled = covered(index)
		var toggle: Button = colour_buttons[index]
		toggle.visible = mode == "highlight" and not str(word["colour"]).is_empty() and not covered(index) and (form != "text" or offers_word_key(index))
		toggle.text = "%s: %s" % [word_text(index), str(word["colour"]).replace("+", ", ")]
		toggle.set_pressed_no_signal(bool(word["condition"]))
	var shown: Dictionary = preview()
	refresh_style()
	rule_label.text = str(shown["text"])
	if raw_text.is_empty() and raw_field.text != saved_text():
		raw_field.text = saved_text()
	if not str(shown["error"]).is_empty():
		verdict_label.text = "Not a valid rule: %s" % shown["error"]
	else:
		verdict_label.text = "Matches this line" if bool(shown["matches"]) else "Does not match this line"
	save_button.disabled = not str(shown["error"]).is_empty()

## The highlight mode's controls as the state says: the title, the action row, the parts the rule offers now.
func refresh_style() -> void:
	var lit: bool = mode == "highlight"
	title.text = "Highlight" if lit else "Gag"
	action_label.text = "Action: highlight" if lit else "Action: ignore"
	style_row.visible = lit
	group_label.text = "Group" if lit else "Label"
	if not lit:
		return
	part_button.clear()
	part_button.add_item("whole line", 0)
	var indexes: Array = keys_of.keys()
	indexes.sort()
	for index: int in indexes:
		var key: String = keys_of[index]
		part_button.add_item(key if key == word_text(index) else "%s (%s)" % [word_text(index), key], index + 1)
	part_button.select(maxi(part_button.get_item_index(part + 1), 0))

func show_error(text: String) -> void:
	error_label.text = text
	error_label.visible = not text.is_empty()

## Saves the Gag (a `#gag` action) or the Highlight (highlights.txt); it applies to the next matching line at once.
## Closes when saved.
func save() -> void:
	var text: String = saved_text()
	var why: String = ""
	if mode == "highlight":
		if highlights == null:
			show_error("No Highlight list.")
			return
		why = highlights.add_rule(text, group_field.text.strip_edges())
	elif not save_gag.is_valid():
		show_error("No rules to save a Gag to.")
		return
	else:
		why = str(save_gag.call(text, group_field.text.strip_edges()))
	if not why.is_empty():
		show_error("Not saved: %s" % why)
		return
	saved.emit(text)
	close()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
