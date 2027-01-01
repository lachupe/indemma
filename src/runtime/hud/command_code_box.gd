class_name CommandCodeBox
extends VBoxContainer

signal changed

const MIN_LINES: int = 6
const BUILTIN_VARS: PackedStringArray = ["target", "door", "mob", "player", "item", "follower", "me", "tell", "tellers", "0", "1", "2"]
const QUICK_COMMANDS: Array[Array] = [
	["#slot 1", "#slot N (press action bar slot)"],
	["#prompt label: cmd $0", "#prompt (ask for input before running)"],
	["#var name=value", "#var (set variable)"],
	["#cycle mood", "#cycle LIST (step a #list)"],
	["#window ", "#window NAME (toggle a window)"],
	["#print ", "#print (local log note)"],
	["#notice ", "#notice (alert banner)"],
	["#if ($target != \"\") ", "#if (condition)"],
	["#in label (2000) ", "#in (delayed timer)"],
	["#action !label", "#action !label (toggle rule)"],
	["#audio ", "#audio ID (play sound)"],
]

var engine: CommandEngine = null
var header := HBoxContainer.new()
var title_label := HudStyle.text("Commands", HudStyle.TINY_SIZE, &"text_dim")
var chips_box := HFlowContainer.new()
var insert_button := Button.new()
var insert_menu := PopupMenu.new()
var edit := CodeEdit.new()
var _syncing: bool = false

func _init() -> void:
	name = "CommandCodeBox"
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", HudStyle.GAP_ROW)
	header.name = "Header"
	header.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	add_child(header)
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title_label)
	chips_box.name = "VarChips"
	chips_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips_box.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	chips_box.add_theme_constant_override("v_separation", HudStyle.GAP_LIST_ROW)
	header.add_child(chips_box)
	HudStyle.window_button(insert_button, "+ #cmd", &"", _open_insert_menu)
	insert_button.name = "InsertCommand"
	insert_button.tooltip_text = "Insert a client command snippet"
	header.add_child(insert_button)
	insert_menu.name = "InsertCommandMenu"
	for index: int in range(QUICK_COMMANDS.size()):
		insert_menu.add_item(str(QUICK_COMMANDS[index][1]), index)
	insert_menu.id_pressed.connect(_on_insert_picked)
	add_child(insert_menu)
	edit.name = "Commands"
	edit.placeholder_text = "One command per line (e.g. cast 'heal' $target)"
	edit.add_theme_font_override(&"font", HudStyle.monospace())
	edit.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size.y = HudStyle.LIST_ROW * MIN_LINES
	edit.gutters_draw_line_numbers = true
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.code_completion_enabled = true
	edit.text_changed.connect(_on_text_changed)
	add_child(edit)
	set_chips(PackedStringArray(["$target", "$door", "$0"]))

func set_heading(words: String) -> void:
	title_label.text = words

func set_chips(tokens: PackedStringArray) -> void:
	for child: Node in chips_box.get_children():
		chips_box.remove_child(child)
		child.queue_free()
	for token: String in tokens:
		var chip := HudStyle.window_button(null, token, &"", _insert_text.bind(token))
		chip.name = "Chip_" + token.replace("$", "").replace(".", "_").replace("^", "start").replace("&", "any").replace("\\", "esc").replace("=", "eq")
		chip.add_theme_font_override(&"font", HudStyle.monospace())
		chips_box.add_child(chip)

func set_text_silent(value: String) -> void:
	_syncing = true
	edit.text = value
	_syncing = false

func get_text() -> String:
	return edit.text

func joined_commands() -> String:
	return CommandCodeBox.joined(edit.text)

func _insert_text(snippet: String) -> void:
	edit.insert_text_at_caret(snippet)
	if edit.is_inside_tree():
		edit.grab_focus()

func _open_insert_menu() -> void:
	WindowPlace.menu_at(insert_menu, insert_button.get_global_rect().position)

func _on_insert_picked(index: int) -> void:
	if index < 0 or index >= QUICK_COMMANDS.size():
		return
	_insert_text(str(QUICK_COMMANDS[index][0]))

func _on_text_changed() -> void:
	if _syncing:
		return
	_update_completion()
	changed.emit()

func _update_completion() -> void:
	if not edit.has_focus():
		return
	var line_text: String = edit.get_line(edit.get_caret_line())
	var col: int = mini(edit.get_caret_column(), line_text.length())
	var left: String = line_text.substr(0, col)
	var start: int = col
	while start > 0 and not left[start - 1] in [" ", "\t", ";", "{", "}", "="]:
		start -= 1
	var token: String = left.substr(start)
	if token.is_empty():
		edit.cancel_code_completion()
		return
	var added: int = 0
	if token.begins_with("#"):
		var needle: String = token.substr(1).to_lower()
		var names: Dictionary[String, bool] = {}
		for word: String in CommandEngine.BUILT_INS:
			names[word] = true
		if engine != null:
			for word: String in engine.handlers:
				names[word] = true
			for word: String in engine.help:
				names[word] = true
		var sorted_cmds: Array = names.keys()
		sorted_cmds.sort()
		for word: Variant in sorted_cmds:
			var cmd: String = str(word)
			if needle.is_empty() or cmd.begins_with(needle):
				edit.add_code_completion_option(CodeEdit.KIND_FUNCTION, "#" + cmd, "#" + cmd)
				added += 1
	elif token.begins_with("$"):
		var needle: String = token.substr(1).to_lower()
		var vars: Dictionary[String, bool] = {}
		for v: String in BUILTIN_VARS:
			vars[v] = true
		if engine != null:
			for v: String in engine.vars:
				vars[v] = true
			for v: String in engine.core.vars:
				vars[v] = true
			for v: String in engine.character.vars:
				vars[v] = true
		var sorted_vars: Array = vars.keys()
		sorted_vars.sort()
		for v: Variant in sorted_vars:
			var name_v: String = str(v)
			if needle.is_empty() or name_v.to_lower().begins_with(needle):
				edit.add_code_completion_option(CodeEdit.KIND_VARIABLE, "$" + name_v, "$" + name_v)
				added += 1
	if added > 0:
		edit.update_code_completion_options(false)
	else:
		edit.cancel_code_completion()

func syntax_problems() -> PackedStringArray:
	return CommandCodeBox.check_commands(edit.text, engine)

static func check_commands(text: String, with_engine: CommandEngine) -> PackedStringArray:
	var found: PackedStringArray = []
	var depth: int = 0
	var lines: PackedStringArray = text.split("\n")
	for at: int in range(lines.size()):
		var line: String = lines[at].strip_edges()
		if InputProfile.is_comment(line):
			continue
		var escaped: bool = false
		for c: String in line:
			if escaped:
				escaped = false
			elif c == "\\":
				escaped = true
			elif c == "{":
				depth += 1
			elif c == "}":
				depth -= 1
				if depth < 0:
					found.append("line %d: a } with no { before it" % (at + 1))
					depth = 0
		for part: String in CommandEngine.split_commands(line, true):
			var step: String = part.strip_edges()
			if not step.begins_with("#") or with_engine == null:
				continue
			var client: Array[String] = CommandEngine.split_client(step)
			if client.is_empty():
				found.append("line %d: # needs a command's name" % (at + 1))
			elif not (CommandEngine.BUILT_INS.has(client[0]) or with_engine.handlers.has(client[0]) or with_engine.help.has(client[0])):
				found.append("line %d: #%s is no client command (#help lists them)" % [at + 1, client[0]])
	if depth > 0:
		found.append("%d { not closed" % depth)
	return found

static func lines_of(command: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for part: String in CommandEngine.split_commands(command, true):
		if not part.strip_edges().is_empty():
			out.append(part.strip_edges())
	return out

static func joined(text: String) -> String:
	var steps: PackedStringArray = []
	for line: String in text.split("\n"):
		if not line.strip_edges().is_empty():
			steps.append(line.strip_edges())
	if steps.is_empty():
		return ""
	if steps.size() == 1:
		return steps[0]
	return "\n  " + "\n  ".join(steps) + "\n"
