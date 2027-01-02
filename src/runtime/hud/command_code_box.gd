class_name CommandCodeBox
extends VBoxContainer

signal changed
signal guide_asked

const MIN_LINES: int = 6
const BUILTIN_VARS: PackedStringArray = ["0", "1", "2", "target", "selected", "selected_kind", "door", "dir", "effort", "cast_effort", "tell", "tellers", "me", "mob", "player", "item", "room", "follower"]
const VAR_HELP: Dictionary[String, String] = {
	"0": "all words typed after the alias or prompt",
	"1": "1st word (use $2..$9 for more words)",
	"2": "2nd word",
	"target": "current combat target (red target)",
	"selected": "current blue selection word (ally, item, or door)",
	"selected_kind": "kind of blue selection (self, figure, room_item, inventory, door)",
	"door": "nearest or named door in this room",
	"dir": "direction of the clicked or named door",
	"effort": "client-local spellcasting speed (quick, fast, normal, careful, thorough)",
	"cast_effort": "current spellcasting speed alias (same value as $effort)",
	"tell": "last player who sent you a tell",
	"tellers": "recent players who sent tells",
	"me": "your character name",
	"mob": "mob clicked (for mouse-on-mob binds)",
	"player": "player clicked (for mouse-on-player binds)",
	"item": "item clicked (for mouse-on-item binds)",
	"room": "room clicked (for mouse-on-room binds)",
	"follower": "last follower name",
	"event.name": "name field of the triggering event",
	"event.id": "id field of the triggering event",
	"event.line": "full line text of a line-kind event",
	"event.who": "speaker of a comms line event",
	"event.said": "spoken message of a comms line event",
}
const CMD_HELP: Dictionary[String, String] = {
	"slot": "trigger an action bar slot (#slot 1)",
	"prompt": "ask for input before running (#prompt label: cmd $0)",
	"var": "set a variable (#var name=value)",
	"cycle": "toggle or step a #list (#cycle mood)",
	"window": "open, close, or toggle a HUD window (#window map)",
	"if": "run commands conditionally (#if ($target != \"\") kill $target)",
	"in": "run commands after a delay in ms (#in label (2000) cmd)",
	"action": "enable or toggle a labelled #action (#action !label)",
	"gag": "enable or toggle a labelled #gag (#gag !label)",
	"mark": "enable or toggle a labelled #mark (#mark !label)",
	"print": "write a local note to the Log (#print text)",
	"notice": "show a banner notice on the HUD (#notice text)",
	"status": "show a short status line (#status text)",
	"audio": "play a client sound cue (#audio id)",
	"target": "pick or clear combat target (#target next)",
	"aim": "hold to aim flee/escape at clicked exit (#aim flee)",
	"walk": "move in a direction (#walk forward)",
	"camera": "camera action (#camera free / zoom-in / orbit)",
}
const QUICK_COMMANDS: Array[Array] = [
	["#slot 1", "#slot 1 — press action bar slot 1"],
	["#prompt target: kill $0", "#prompt — ask for input, substitute into $0"],
	["#var name=value", "#var — set a session variable"],
	["#cycle mood", "#cycle — step through a #list"],
	["#window map", "#window — toggle a HUD window (map, inventory, keys)"],
	["#if ($target != \"\") kill $target", "#if — run only when condition is true"],
	["#in heal (2000) cast 'heal'", "#in — run after a delay (milliseconds)"],
	["#action !label", "#action !label — toggle a labelled action on/off"],
	["#print ", "#print — write a local note to the Log"],
	["#notice ", "#notice — show an alert banner"],
	["#audio ", "#audio — play a client sound"],
]
const HELP_SUMMARY: String = "Write MUME commands (cast 'heal' $target, kill orc) or #client commands (#if, #prompt, #var, #slot), one per line. Type # or $ in the box for live autocomplete."
const HELP_EXAMPLES: String = "Examples:  gtell $0   ·   #prompt who: tell $0 hi   ·   #if ($target != \"\") bash $target"

var engine: CommandEngine = null
var header := HBoxContainer.new()
var title_label := HudStyle.text("Runs", HudStyle.TINY_SIZE, &"text_dim")
var chips_box := HFlowContainer.new()
var var_button := Button.new()
var var_menu := PopupMenu.new()
var insert_button := Button.new()
var insert_menu := PopupMenu.new()
var help_button := Button.new()
var help_card := PanelContainer.new()
var guide_button := Button.new()
var edit := CodeEdit.new()
var _var_snippets: PackedStringArray = []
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
	title_label.tooltip_text = "MUME or client commands to run, one per line"
	header.add_child(title_label)
	chips_box.name = "VarChips"
	chips_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips_box.add_theme_constant_override("h_separation", HudStyle.GAP_ROW)
	chips_box.add_theme_constant_override("v_separation", HudStyle.GAP_LIST_ROW)
	header.add_child(chips_box)

	HudStyle.window_button(var_button, "+ $var", &"", _open_var_menu)
	var_button.name = "InsertVar"
	var_button.tooltip_text = "Browse and insert built-in or saved variables"
	header.add_child(var_button)
	var_menu.name = "InsertVarMenu"
	var_menu.id_pressed.connect(_on_var_picked)
	add_child(var_menu)

	HudStyle.window_button(insert_button, "+ #client", &"", _open_insert_menu)
	insert_button.name = "InsertCommand"
	insert_button.tooltip_text = "Insert a client command template with description"
	header.add_child(insert_button)
	insert_menu.name = "InsertCommandMenu"
	for index: int in range(QUICK_COMMANDS.size()):
		insert_menu.add_item(str(QUICK_COMMANDS[index][1]), index)
	insert_menu.id_pressed.connect(_on_insert_picked)
	add_child(insert_menu)

	HudStyle.window_button(help_button, "?", &"", _toggle_help)
	help_button.name = "CommandHelpToggle"
	help_button.toggle_mode = true
	help_button.tooltip_text = "Show quick help for commands and variables"
	header.add_child(help_button)

	help_card.name = "CommandHelpCard"
	help_card.visible = false
	help_card.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 8.0, true))
	var help_col := VBoxContainer.new()
	help_col.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	help_card.add_child(help_col)
	var summary_lbl := HudStyle.text(HELP_SUMMARY, HudStyle.TINY_SIZE, &"text")
	summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_col.add_child(summary_lbl)
	var example_lbl := HudStyle.text(HELP_EXAMPLES, HudStyle.TINY_SIZE, &"accent")
	example_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	example_lbl.add_theme_font_override(&"font", HudStyle.monospace())
	help_col.add_child(example_lbl)
	var guide_row := HBoxContainer.new()
	guide_row.add_theme_constant_override("separation", HudStyle.GAP)
	var guide_spacer := Control.new()
	guide_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	guide_row.add_child(guide_spacer)
	HudStyle.window_button(guide_button, "Client language guide…", &"", func() -> void: guide_asked.emit())
	guide_button.name = "OpenLanguageGuide"
	guide_row.add_child(guide_button)
	help_col.add_child(guide_row)
	add_child(help_card)

	edit.name = "Commands"
	edit.placeholder_text = "MUME or #client commands, one per line. Type # or $ for suggestions."
	edit.add_theme_font_override(&"font", HudStyle.monospace())
	edit.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	edit.custom_minimum_size.y = HudStyle.LIST_ROW * MIN_LINES
	edit.gutters_draw_line_numbers = true
	edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	edit.code_completion_enabled = true
	edit.code_completion_prefixes = PackedStringArray(["#", "$"])
	edit.code_completion_requested.connect(_update_completion)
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
		var bare: String = token.trim_prefix("$")
		if VAR_HELP.has(bare):
			chip.tooltip_text = "Insert %s (%s)" % [token, VAR_HELP[bare]]
		chips_box.add_child(chip)

func set_text_silent(value: String) -> void:
	_syncing = true
	edit.text = value
	_syncing = false

func get_text() -> String:
	return edit.text

func joined_commands() -> String:
	return CommandCodeBox.joined(edit.text)

func _toggle_help() -> void:
	help_card.visible = help_button.button_pressed

func _insert_text(snippet: String) -> void:
	edit.insert_text_at_caret(snippet)
	if edit.is_inside_tree():
		edit.grab_focus()

func _open_var_menu() -> void:
	var_menu.clear()
	_var_snippets.clear()
	for name_v: String in BUILTIN_VARS:
		var idx: int = _var_snippets.size()
		_var_snippets.append("$" + name_v)
		var desc: String = VAR_HELP.get(name_v, "")
		var_menu.add_item("$%s — %s" % [name_v, desc] if not desc.is_empty() else "$" + name_v, idx)
	if engine != null:
		var custom: Dictionary[String, String] = {}
		for v: String in engine.core.vars:
			custom[v] = str(engine.core.vars[v])
		for v: String in engine.character.vars:
			custom[v] = str(engine.character.vars[v])
		for v: String in engine.vars:
			if v not in BUILTIN_VARS:
				custom[v] = str(engine.vars[v])
		if not custom.is_empty():
			var_menu.add_separator("Your variables")
			var keys: Array = custom.keys()
			keys.sort()
			for v: Variant in keys:
				var k: String = str(v)
				var idx: int = _var_snippets.size()
				_var_snippets.append("$" + k)
				var val: String = custom[k]
				var shown: String = val if val.length() <= 24 else val.substr(0, 24) + "…"
				var_menu.add_item("$%s = %s" % [k, shown], idx)
	WindowPlace.menu_at(var_menu, var_button.get_global_rect().position)

func _on_var_picked(index: int) -> void:
	if index >= 0 and index < _var_snippets.size():
		_insert_text(_var_snippets[index])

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

func _help_for_cmd(cmd: String) -> String:
	if CMD_HELP.has(cmd):
		return CMD_HELP[cmd]
	if engine != null and engine.help.has(cmd):
		var first: String = str(engine.help[cmd]).split("\n")[0].strip_edges()
		return first if first.length() <= 48 else first.substr(0, 48) + "…"
	return ""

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
				var desc: String = _help_for_cmd(cmd)
				var display: String = ("#%s  — %s" % [cmd, desc]) if not desc.is_empty() else "#" + cmd
				edit.add_code_completion_option(CodeEdit.KIND_FUNCTION, display, "#" + cmd)
				added += 1
	elif token.begins_with("$"):
		var needle: String = token.substr(1).to_lower()
		var vars: Dictionary[String, String] = {}
		for v: String in BUILTIN_VARS:
			vars[v] = VAR_HELP.get(v, "")
		if engine != null:
			for v: String in engine.core.vars:
				vars[v] = str(engine.core.vars[v])
			for v: String in engine.character.vars:
				vars[v] = str(engine.character.vars[v])
			for v: String in engine.vars:
				var cur: String = str(engine.vars[v])
				if not cur.is_empty():
					vars[v] = cur
		var sorted_vars: Array = vars.keys()
		sorted_vars.sort()
		for v: Variant in sorted_vars:
			var name_v: String = str(v)
			if needle.is_empty() or name_v.to_lower().begins_with(needle):
				var info: String = vars[name_v]
				var display: String = ("$%s  — %s" % [name_v, info]) if not info.is_empty() else "$" + name_v
				edit.add_code_completion_option(CodeEdit.KIND_VARIABLE, display, "$" + name_v)
				added += 1
	if added > 0:
		edit.update_code_completion_options(true)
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
	var steps: PackedStringArray = []
	for line: String in command.split("\n"):
		var trimmed: String = line.strip_edges()
		if not trimmed.is_empty():
			steps.append(trimmed)
	return steps

static func joined(text: String) -> String:
	var lines: PackedStringArray = lines_of(text)
	if lines.is_empty():
		return ""
	if lines.size() == 1:
		return lines[0]
	var out: String = "\n"
	for line: String in lines:
		out += "  " + line + "\n"
	return out
