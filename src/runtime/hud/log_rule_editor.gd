class_name LogRuleEditor
extends PanelContainer

# The prioritised Log's rule editor (TODO 9.7b; the spec's section 37). Opened for one Log line (open_for(), from a
# right-click on the line in the Log, which the HUD wires), it asks MMapper what it made of the line
# (ImportantLog.explain()) and shows the suggested template as word buttons: a click cycles a word through its
# literal text, `<N>` (a name), `<O>` (a phrase) and `*` (anything); a word MMapper already made a placeholder of
# (`<Q>` quoted words, `<#>` a number, a name as `<N>`) starts there. Below: the priority 0-10 (the current one
# highlighted), "Show on screen" (route `screen`), "Only in a fight" (when.inFight), and Save (ImportantLog.set_rule()).
# Delete removes the user's rule that ranked the line (`u*`); for a default (`d.*`) it reads "Disable default".
# MMapper's refusal (RuleSaved not ok) is one plain line; a saved rule closes the editor. Escape or Cancel closes.
# Small, restrained text.
#
# Use: `var editor := LogRuleEditor.new(); hud.add_child(editor); editor.bind(session_controller.important_log)`,
# then `editor.open_for(entry)` with an ImportantLog entry (or a plain line's text).

## The editor closed, saved or not.
signal closed
## A rule was saved or deleted: RuleSaved's fields.
signal saved(fields: Dictionary)

## A word's placeholders, in the order a click cycles them after the literal text.
const CYCLE: PackedStringArray = ["<N>", "<O>", "*"]
## The placeholders a template may hold (the spec's 37.2), and what each matches.
const PLACEHOLDERS: Dictionary[String, String] = {"<N>": "(.+?)", "<O>": "(.+?)", "<Q>": "([^']*)", "<#>": "([-+]?\\d+)"}
const ERROR_WORDS: Dictionary[String, String] = {
	"invalid-rule": "MMapper did not accept the rule.",
	"unwritable": "MMapper could not write its rules file.",
	"newer-file": "The rules file is from a newer MMapper; it is left as it is.",
	"read-only": "Another client drives the session; only it may change rules.",
}

var feed: ImportantLog
## The line the rule is made from, its plain text; and the entry it came in, if any.
var sample: String = ""
var entry: Dictionary = {}
## MMapper.Log.Explained for the sample, once it came.
var explanation: Dictionary = {}
## The rule that ranked the line (an id), "" for none.
var rule_id: String = ""
## The words: {forms: PackedStringArray, at: int} each; forms[at] is what the template has.
var words: Array[Dictionary] = []
var priority: int = 2
## The request waiting for its RuleSaved, "" for none.
var pending: String = ""

var title := HudStyle.label("Log rule", HudStyle.WINDOW_SIZE, HudStyle.TITLE)
var close_button := Button.new()
var line_label := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.DIM)
var word_row := HFlowContainer.new()
var priority_row := HBoxContainer.new()
var priority_buttons: Array[Button] = []
var screen_box := CheckBox.new()
var fight_box := CheckBox.new()
var error_label := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.WARNING)
var delete_button := Button.new()
var cancel_button := Button.new()
var save_button := Button.new()
## The rule as Save would send it, under the choices (FEAT.432, the dialogs review page 6: Sample, Match, Priority and
## destination, Preview).
var preview := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")

func _init() -> void:
	name = "LogRuleEditor"
	visible = false
	# The Compact class's width (guide 8.2), without WindowPlace.fit()'s two sizes: an editor of one line has one size.
	custom_minimum_size.x = WindowPlace.class_width(&"compact", Vector2.ZERO)
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "Close"
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	# In the review's order (FEAT.432): the Sample line, the Match pattern with its errors beside it, Priority and
	# destination, the Preview.
	step(column, "Sample")
	line_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(line_label)
	step(column, "Match: click a word for a name, a phrase or anything")
	word_row.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	word_row.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	column.add_child(word_row)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error_label.visible = false
	column.add_child(error_label)
	step(column, "Priority and destination")
	priority_row.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	priority_row.add_child(HudStyle.label("Priority", HudStyle.SMALL_SIZE, HudStyle.TEXT))
	for value: int in range(11):
		var button := Button.new()
		button.text = str(value)
		button.toggle_mode = true
		button.custom_minimum_size.x = 22.0
		button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(button)
		button.pressed.connect(set_priority.bind(value))
		priority_row.add_child(button)
		priority_buttons.append(button)
	column.add_child(priority_row)
	var checks := HBoxContainer.new()
	checks.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	for box: CheckBox in [screen_box, fight_box]:
		box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(box)
		checks.add_child(box)
	screen_box.text = "Show on screen"
	fight_box.text = "Only in a fight"
	column.add_child(checks)
	step(column, "Preview")
	preview.name = "Preview"
	preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(preview)
	for box: CheckBox in [screen_box, fight_box]:
		box.toggled.connect(func(_on: bool) -> void: show_preview())
	# [Delete] apart at the left in danger; [Cancel] [Save], Save the primary (FEAT.239). "Disable default" is
	# reversible, so it is a plain button in the same place (decided by Fable, 2026-11-12).
	HudStyle.window_button(delete_button, "Delete", &"danger")
	HudStyle.window_button(cancel_button, "Cancel")
	HudStyle.window_button(save_button, "Save rule", &"primary")
	column.add_child(HudStyle.window_foot([cancel_button, save_button] as Array[Button], [delete_button] as Array[Button]))
	delete_button.pressed.connect(delete_or_disable)
	cancel_button.pressed.connect(close)
	save_button.pressed.connect(save)

## The feed the editor asks and sends through.
func bind(log_feed: ImportantLog) -> void:
	if feed != null:
		feed.explained.disconnect(on_explained)
		feed.rule_saved.disconnect(on_rule_saved)
	feed = log_feed
	feed.explained.connect(on_explained)
	feed.rule_saved.connect(on_rule_saved)

## Opens the editor for an ImportantLog entry, or a line's plain text, and asks MMapper to explain it. Until the
## answer comes the words are the line's own, literal.
func open_for(entry_or_text: Variant) -> void:
	entry = entry_or_text if entry_or_text is Dictionary else {}
	sample = str(entry.get("plain", "")) if entry_or_text is Dictionary else str(entry_or_text)
	sample = sample.strip_edges()
	explanation = {}
	rule_id = str(entry.get("rule", "")) if entry.get("rule") is String else ""
	pending = ""
	show_error("")
	words = words_of("", sample)
	set_priority(int(entry.get("priority", 2)) if entry.get("priority") is int or entry.get("priority") is float else 2)
	screen_box.button_pressed = str(entry.get("route", "log")) == "screen"
	fight_box.button_pressed = false
	line_label.text = sample
	refresh()
	visible = true
	if feed != null:
		feed.explain(sample)

func close() -> void:
	if not visible:
		return
	visible = false
	pending = ""
	closed.emit()

func on_explained(fields: Dictionary) -> void:
	if not visible or str(fields.get("text", "")).strip_edges() != sample:
		return
	explanation = fields
	var ranked: Variant = fields.get("rule")
	rule_id = str(ranked) if ranked is String else ""
	var value: Variant = fields.get("priority")
	if value is int or value is float:
		set_priority(int(value))
	var template: String = str(fields.get("template", ""))
	# A rule of the user's own that ranked the line is edited as it stands: its words, route and fight condition.
	var own: Dictionary = feed.user_rule(rule_id) if feed != null and is_user_rule() else {}
	if own.get("text") is String and not str(own["text"]).is_empty():
		template = str(own["text"])
	if not own.is_empty():
		screen_box.button_pressed = str(own.get("route", "log")) == "screen"
		var when: Variant = own.get("when", {})
		fight_box.button_pressed = when is Dictionary and bool((when as Dictionary).get("inFight", false))
	words = words_of(template, sample)
	refresh()

func on_rule_saved(fields: Dictionary) -> void:
	if pending.is_empty() or str(fields.get("requestId", "")) != pending:
		return
	pending = ""
	if bool(fields.get("ok", false)):
		saved.emit(fields)
		close()
		return
	var code: String = str(fields.get("error", fields.get("code", fields.get("reason", ""))))
	show_error(str(ERROR_WORDS.get(code, "MMapper refused the rule%s." % ((": " + code) if not code.is_empty() else ""))))

func is_user_rule() -> bool:
	return rule_id.begins_with("u")

func is_default_rule() -> bool:
	return rule_id.begins_with("d.")

## A click on word `index`: its next form.
func cycle(index: int) -> void:
	if index < 0 or index >= words.size():
		return
	var word: Dictionary = words[index]
	word["at"] = (int(word["at"]) + 1) % (word["forms"] as PackedStringArray).size()
	refresh()

func set_priority(value: int) -> void:
	priority = clampi(value, 0, 10)
	for at: int in priority_buttons.size():
		priority_buttons[at].set_pressed_no_signal(at == priority)
	show_preview()

## A step's heading (FEAT.432; HudStyle.group_heading(), the guide's 2.4), its help under it where the words carry
## one after ": ".
func step(column: Container, words_shown: String) -> void:
	var parts: PackedStringArray = words_shown.split(": ", true, 1)
	HudStyle.group_heading(column, parts[0])
	if parts.size() > 1:
		var help: Label = HudStyle.text(parts[1].left(1).to_upper() + parts[1].substr(1), HudStyle.TINY_SIZE, &"text_dim")
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(help)

## The Preview line: the pattern, its priority and where a line it matches goes (FEAT.432).
func show_preview() -> void:
	var where: PackedStringArray = ["the Log"]
	if screen_box.button_pressed:
		where.append("on screen")
	preview.text = "\"%s\" ranks %d, shown in %s%s." % [template(), priority, " and ".join(where),
		", only in a fight" if fight_box.button_pressed else ""]

## The template the words make now.
func template() -> String:
	var parts: PackedStringArray = []
	for word: Dictionary in words:
		parts.append((word["forms"] as PackedStringArray)[int(word["at"])])
	return " ".join(parts)

## The rule Save would send: the user's own rule that ranked the line kept as it was but for its text, priority,
## route and fight condition, or a new one.
func rule() -> Dictionary:
	var made: Dictionary = {}
	if is_user_rule() and feed != null:
		made = feed.user_rule(rule_id).duplicate(true)
		made.erase("created")
		made["id"] = rule_id
	made["text"] = template()
	made["priority"] = priority
	if screen_box.button_pressed:
		made["route"] = "screen"
	else:
		made.erase("route")
	var when: Dictionary = made.get("when", {}) if made.get("when") is Dictionary else {}
	if fight_box.button_pressed:
		when["inFight"] = true
	else:
		when.erase("inFight")
	if when.is_empty():
		made.erase("when")
	else:
		made["when"] = when
	return made

## Sends the rule; returns the requestId, or "" with the reason on the error line.
func save() -> String:
	var made: Dictionary = rule()
	var wrong: String = ImportantLog.validate(made)
	if not wrong.is_empty():
		show_error("Not saved: %s." % wrong)
		return ""
	if feed == null:
		show_error("Not saved: no link to MMapper.")
		return ""
	pending = feed.set_rule(made, sample)
	show_error("" if not pending.is_empty() else "Not saved: no link to MMapper.")
	return pending

## Deletes the user's rule, or disables the default, that ranked the line; returns the requestId or "".
func delete_or_disable() -> String:
	if feed == null or not (is_user_rule() or is_default_rule()):
		return ""
	pending = feed.delete_rule(rule_id)
	show_error("" if not pending.is_empty() else "Not deleted: no link to MMapper.")
	return pending

func show_error(text: String) -> void:
	error_label.text = text
	error_label.visible = not text.is_empty()

## Redraws the word buttons and the delete button from the state.
func refresh() -> void:
	for child: Node in word_row.get_children():
		word_row.remove_child(child)
		child.queue_free()
	for at: int in words.size():
		var button := Button.new()
		button.text = (words[at]["forms"] as PackedStringArray)[int(words[at]["at"])]
		button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(button)
		button.pressed.connect(cycle.bind(at))
		word_row.add_child(button)
	delete_button.visible = is_user_rule() or is_default_rule()
	# Named for what it does (FEAT.432): a default is switched off, a rule of yours is deleted.
	delete_button.text = "Disable default" if is_default_rule() else "Delete local rule"
	show_preview()
	HudStyle.set_role(delete_button, &"" if is_default_rule() else &"danger")

# -- Templates --------------------------------------------------------------------------------------------------

## The words of `template` for the line `text`: each with its forms in click order (literal, the suggested form where
## it is none of the others, <N>, <O>, *) and starting at the suggested one. An empty template is the line's own words.
static func words_of(template_text: String, text: String) -> Array[Dictionary]:
	var tokens: Array = parse(template_text) if not template_text.strip_edges().is_empty() else []
	if tokens.is_empty():
		for word: String in text.split(" ", false):
			tokens.append([{"lit": word}])
	var captures: PackedStringArray = match_captures(tokens, text)
	var taken: int = 0
	var made: Array[Dictionary] = []
	for token: Array in tokens:
		var suggested: String = ""
		var plain: String = ""
		var resolved: bool = true
		for part: Dictionary in token:
			if part.has("lit"):
				suggested += escape(str(part["lit"]))
				plain += str(part["lit"])
			else:
				suggested += str(part["ph"])
				if taken < captures.size():
					plain += captures[taken]
				else:
					resolved = false
				taken += 1
		var literal: String = escape(plain) if resolved else suggested
		var forms: PackedStringArray = [literal]
		if not suggested in forms and not suggested in CYCLE:
			forms.append(suggested)
		for each: String in CYCLE:
			if not each in forms:
				forms.append(each)
		made.append({"forms": forms, "at": forms.find(suggested)})
	return made

## `template` as tokens (split at unescaped whitespace), each a list of parts {lit: text} or {ph: "<N>"|...|"*"}.
static func parse(template_text: String) -> Array:
	var tokens: Array = []
	var parts: Array = []
	var literal: String = ""
	var at: int = 0
	var source: String = template_text.strip_edges()
	while at < source.length():
		var c: String = source[at]
		if c == "\\" and at + 1 < source.length():
			literal += source[at + 1]
			at += 2
			continue
		if c == " " or c == "\t":
			if not literal.is_empty():
				parts.append({"lit": literal})
				literal = ""
			if not parts.is_empty():
				tokens.append(parts)
				parts = []
			at += 1
			continue
		var holder: String = source.substr(at, 3)
		if c == "*" or PLACEHOLDERS.has(holder):
			if not literal.is_empty():
				parts.append({"lit": literal})
				literal = ""
			parts.append({"ph": "*" if c == "*" else holder})
			at += 1 if c == "*" else 3
			continue
		literal += c
		at += 1
	if not literal.is_empty():
		parts.append({"lit": literal})
	if not parts.is_empty():
		tokens.append(parts)
	return tokens

## What each placeholder of `tokens` matched in `text`, in order; empty when the template does not match.
static func match_captures(tokens: Array, text: String) -> PackedStringArray:
	var pieces: PackedStringArray = []
	for token: Array in tokens:
		var piece: String = ""
		for part: Dictionary in token:
			if part.has("lit"):
				piece += regex_escape(str(part["lit"]))
			else:
				piece += "(.*?)" if part["ph"] == "*" else PLACEHOLDERS[str(part["ph"])]
		pieces.append(piece)
	var expression := RegEx.new()
	if expression.compile("^" + "\\s+".join(pieces) + "$") != OK:
		return PackedStringArray()
	var found: RegExMatch = expression.search(text.strip_edges())
	var captures: PackedStringArray = []
	if found == null:
		return captures
	for group: int in range(1, found.get_group_count() + 1):
		captures.append(found.get_string(group))
	return captures

## A literal as a template writes it: `\`, `*` and `<` escaped.
static func escape(literal: String) -> String:
	return literal.replace("\\", "\\\\").replace("*", "\\*").replace("<", "\\<")

static func regex_escape(literal: String) -> String:
	var out: String = ""
	for c: String in literal:
		out += ("\\" + c) if c in "\\^$.|?*+()[]{}/-" else c
	return out

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
