class_name KeymapOverlay
extends PanelContainer

signal edit_requested
signal edit_key_requested(key_input: String, context: String)

const UNIT: float = 30.0
const LEAST_UNIT: float = 22.0
const GAP: float = 2.0
const CATEGORIES: Array[StringName] = [&"move", &"combat", &"slots", &"dialogs"]
const WORDS: Dictionary[StringName, String] = {
	&"move": "Movement & View", &"combat": "Combat", &"slots": "Action Slots", &"dialogs": "Dialogs & Utility",
}
const TOKENS: Dictionary[StringName, StringName] = {
	&"move": &"mana", &"combat": &"danger", &"slots": &"good", &"dialogs": &"accent",
}
const SLOT_WORDS: Array[String] = ["#slot", "#unslot", "#quick"]
const COMBAT_WORDS: Array[String] = ["kill", "bash", "flee", "rescue", "order", "cast", "backstab", "assist", "wimpy",
	"#target", "#rescue", "#fight", "#select", "#change"]
const MOVE_WORDS: Array[String] = ["#walk", "#ghost", "#turn", "#view", "#aim", "#back", "#pointer", "#travel", "#peek",
	"#cycle", "n", "s", "e", "w", "u", "d", "north", "south", "east", "west", "up", "down", "open", "close", "lock", "unlock",
	"pick", "escape", "search", "look", "enter", "leave", "stand", "sit", "rest"]
const SHORT_BY_SECOND: Array[String] = ["#window", "#walk", "#ghost", "#view", "#turn", "#peek", "#mode", "#dev", "#change",
	"#target", "#select", "#examine"]
const SHORT_LENGTH: int = 5
const SHORT_WORDS: Dictionary[String, String] = {
	"forward": "fwd", "inventory": "inv", "narrate": "narr", "target": "tgt", "escape": "esc",
	"keymap": "keys", "pointer": "ptr", "travel": "go", "reveal": "peek",
}
const LABELS: Dictionary[String, String] = {
	"QuoteLeft": "`", "Minus": "-", "Equal": "=", "BracketLeft": "[", "BracketRight": "]", "Semicolon": ";",
	"Apostrophe": "'", "Comma": ",", "Period": ".", "Slash": "/", "Escape": "Esc",
}
const MOUSE_IDS: Array[String] = ["Mouse Left", "Mouse Middle", "Mouse Right", "Mouse Wheel Up", "Mouse Wheel Down", "Mouse 4", "Mouse 5"]
const IDLE: String = "Hover a key, or click a line below to find its key."
const BAR_ENTRIES: int = 2

const MAIN: Array = [
	[["Escape", 1.0, "Esc"], 1.0, "F1", "F2", "F3", "F4", 0.5, "F5", "F6", "F7", "F8", 0.5, "F9", "F10", "F11", "F12"],
	["QuoteLeft", "1", "2", "3", "4", "5", "6", "7", "8", "9", "0", "Minus", "Equal", ["BackSpace", 2.0, "Bksp"]],
	[["Tab", 1.5, "Tab"], "Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P", "BracketLeft", "BracketRight", ["BackSlash", 1.5, "\\"]],
	[["CapsLock", 1.75, "Caps"], "A", "S", "D", "F", "G", "H", "J", "K", "L", "Semicolon", "Apostrophe", ["Enter", 2.25, "Enter"]],
	[["Shift", 2.25, "Shift"], "Z", "X", "C", "V", "B", "N", "M", "Comma", "Period", "Slash", ["Shift", 2.75, "Shift"]],
	[["Ctrl", 1.5, "Ctrl"], ["Meta", 1.25, "Meta"], ["Alt", 1.25, "Alt"], ["Space", 7.0, "Space"], ["Alt", 1.25, "Alt"], ["Meta", 1.25, "Meta"], ["Ctrl", 1.5, "Ctrl"]],
]
const MAIN_Y: Array[float] = [0.0, 1.5, 2.5, 3.5, 4.5, 5.5]
const NAV: Array = [
	[1.5, [["Insert", 1.0, "Ins"], ["Home", 1.0, "Home"], ["PageUp", 1.0, "PgUp"]]],
	[2.5, [["Delete", 1.0, "Del"], ["End", 1.0, "End"], ["PageDown", 1.0, "PgDn"]]],
	[4.5, [1.0, ["Up", 1.0, "Up"]]],
	[5.5, [["Left", 1.0, "Lt"], ["Down", 1.0, "Dn"], ["Right", 1.0, "Rt"]]],
]
const PAD: Array = [
	[1.5, [["NumLock", 1.0, "Num"], ["Keypad Divide", 1.0, "/"], ["Keypad Multiply", 1.0, "*"], ["Keypad Subtract", 1.0, "-"]]],
	[2.5, [["Keypad 7", 1.0, "7"], ["Keypad 8", 1.0, "8"], ["Keypad 9", 1.0, "9"], ["Keypad Add", 1.0, "+", 2.0]]],
	[3.5, [["Keypad 4", 1.0, "4"], ["Keypad 5", 1.0, "5"], ["Keypad 6", 1.0, "6"]]],
	[4.5, [["Keypad 1", 1.0, "1"], ["Keypad 2", 1.0, "2"], ["Keypad 3", 1.0, "3"], ["Keypad Enter", 1.0, "Ent", 2.0]]],
	[5.5, [["Keypad 0", 2.0, "0"], ["Keypad Period", 1.0, "."]]],
]
const MOUSE: Array = [
	[1.5, [["Mouse Left", 1.0, "Lft"], ["Mouse Middle", 1.0, "Mid"], ["Mouse Right", 1.0, "Rgt"]]],
	[2.5, [["Mouse Wheel Up", 1.5, "Whl Up"], ["Mouse Wheel Down", 1.5, "Whl Dn"]]],
	[3.5, [["Mouse 4", 1.5, "Mse 4"], ["Mouse 5", 1.5, "Mse 5"]]],
]
const NAV_X: float = 15.5
const PAD_X: float = 19.0
const MOUSE_X: float = 23.7
const WIDTH_UNITS: float = 26.7
const HEIGHT_UNITS: float = 6.5

var bindings: InputBindings = null
var rows: Array[Dictionary] = []
var laid_shown: int = -1
var caps: Array[Cap] = []
var cap_by_id: Dictionary[String, Array] = {}
var columns: Dictionary[StringName, VBoxContainer] = {}
var line_buttons: Array[Button] = []
var pinned_cap: String = ""
var pinned_row: int = -1
var hovered: String = ""

var title := HudStyle.label("Controls and mapped keys", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var edit_button := Button.new()
var filter := LineEdit.new()
var board := Control.new()
var bar := PanelContainer.new()
var bar_label := HudStyle.text(IDLE, HudStyle.SMALL_SIZE, &"text")
var bar_edit_button := Button.new()
var legend := HBoxContainer.new()
var legend_body: ScrollContainer = null
var count_label := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")

class Cap extends Control:
	signal entered(cap: Cap)
	signal left(cap: Cap)
	signal picked(cap: Cap)

	var id: String = ""
	var key_label: String = ""
	var short: String = ""
	var token: StringName = &""
	var bound: bool = false
	var held: bool = false
	var dim: bool = false
	var lit: bool = false
	var custom: bool = false
	var grid := Rect2()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		mouse_entered.connect(func() -> void: entered.emit(self))
		mouse_exited.connect(func() -> void: left.emit(self))

	func _gui_input(event: InputEvent) -> void:
		var press := event as InputEventMouseButton
		if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
			picked.emit(self)

	func _draw() -> void:
		var ground: Color = HudStyle.ink(self, &"surface_well")
		var edge: Color = HudStyle.ink(self, &"outline")
		var ink: Color = HudStyle.ink(self, &"text_dim")
		var alpha: float = 0.45 if dim else 1.0
		if bound:
			var tint: Color = HudStyle.ink(self, token)
			ground = ground.lerp(tint, 0.4)
			edge = tint
			ink = HudStyle.ink(self, &"text")
		elif held:
			ground = ground.lerp(HudStyle.ink(self, token), 0.12)
		else:
			edge = Color(edge, 0.5)
		if lit:
			edge = HudStyle.ink(self, &"focus")
		ground.a *= alpha
		edge.a *= alpha
		ink.a *= alpha
		var rect := Rect2(Vector2.ZERO, size)
		draw_rect(rect, ground)
		draw_rect(rect, edge, false, 2.0 if lit else 1.0)
		var font: Font = get_theme_default_font()
		draw_string(font, Vector2(4.0, 13.0), key_label, HORIZONTAL_ALIGNMENT_LEFT, size.x - 8.0, HudStyle.TINY_SIZE, ink)
		if bound and not short.is_empty():
			draw_string(font, Vector2(4.0, size.y - 4.0), short, HORIZONTAL_ALIGNMENT_LEFT, size.x - 8.0, HudStyle.TINY_SIZE, ink)
		if custom:
			draw_rect(Rect2(size.x - 7.0, 3.0, 4.0, 4.0), Color(HudStyle.ink(self, &"title"), alpha))

func _init() -> void:
	name = "KeymapOverlay"
	visible = false
	WindowPlace.fit(self, &"workspace", true)
	var inputs: HudInputs = HudInputs.on(self, &"hud.keymap_overlay", follow_bindings)
	inputs.fact(func() -> int: return bindings.laid if visible and bindings != null else -1)
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	close_button.name = "Close"
	filter.name = "Filter"
	filter.placeholder_text = "Filter keys or commands…"
	filter.clear_button_enabled = true
	filter.custom_minimum_size.x = 190.0
	filter.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	filter.text_changed.connect(func(_text: String) -> void: refresh())
	edit_button.name = "EditBindings"
	HudStyle.window_button(edit_button, "Edit bindings…", &"", edit)
	column.add_child(HudStyle.window_head(title, close, [filter, edit_button] as Array[Control], close_button))
	board.name = "Keyboard"
	board.custom_minimum_size = Vector2(WIDTH_UNITS * LEAST_UNIT, HEIGHT_UNITS * UNIT)
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(board)
	build_keyboard()
	board.resized.connect(relayout)
	relayout()
	bar.name = "HoverBar"
	bar.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_well", 6.0, true))
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", HudStyle.GAP)
	bar_label.name = "HoverText"
	bar_label.clip_text = true
	bar_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_label.custom_minimum_size.x = 100.0
	bar_row.add_child(bar_label)
	bar_edit_button.name = "EditKey"
	HudStyle.window_button(bar_edit_button, "Edit key…", &"", edit_selected_key)
	bar_edit_button.visible = false
	bar_row.add_child(bar_edit_button)
	bar.add_child(bar_row)
	column.add_child(bar)
	legend.name = "Legend"
	legend.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	for category: StringName in CATEGORIES:
		var box := VBoxContainer.new()
		box.name = String(category).capitalize()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.custom_minimum_size.x = 120.0
		box.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
		legend.add_child(box)
		columns[category] = box
	legend_body = HudStyle.scroll_body(legend)
	legend_body.custom_minimum_size.y = 120.0
	column.add_child(legend_body)
	column.add_child(count_label)

func build_keyboard() -> void:
	for index: int in MAIN.size():
		place_row(0.0, MAIN_Y[index], MAIN[index] as Array)
	for line: Array in NAV:
		place_row(NAV_X, float(line[0]), line[1] as Array)
	for line: Array in PAD:
		place_row(PAD_X, float(line[0]), line[1] as Array)
	for line: Array in MOUSE:
		place_row(MOUSE_X, float(line[0]), line[1] as Array)

func place_row(x_units: float, y_units: float, keys: Array) -> void:
	var x: float = x_units
	for item: Variant in keys:
		if item is float:
			x += float(item)
			continue
		var spec: Array = item as Array if item is Array else [item, 1.0, str(LABELS.get(item, item))]
		var width: float = float(spec[1])
		var tall: float = float(spec[3]) if spec.size() > 3 else 1.0
		var id: String = id_named(str(spec[0]))
		var cap := Cap.new()
		cap.id = id
		cap.name = "Cap " + id
		cap.key_label = str(spec[2])
		cap.grid = Rect2(x, y_units, width, tall)
		cap.entered.connect(hover)
		cap.left.connect(func(_cap: Cap) -> void: hover(null))
		cap.picked.connect(pick_cap)
		board.add_child(cap)
		caps.append(cap)
		if not cap_by_id.has(id):
			cap_by_id[id] = []
		cap_by_id[id].append(cap)
		x += width

func relayout() -> void:
	var across: float = maxf(board.size.x, WIDTH_UNITS * LEAST_UNIT) / WIDTH_UNITS
	for cap: Cap in caps:
		cap.position = Vector2(cap.grid.position.x * across, cap.grid.position.y * UNIT)
		cap.size = Vector2(cap.grid.size.x * across - GAP, cap.grid.size.y * UNIT - GAP)

static func id_named(written: String) -> String:
	if written in MOUSE_IDS:
		return written
	var chord: InputBindings.Chord = InputBindings.parse_chord(written)
	return written if chord == null else cap_id(chord.keycode)

static func mouse_id(button: MouseButton) -> String:
	var named: String = str(InputBindings.BUTTON_NAMES[button])
	return named if named.begins_with("Mouse") else "Mouse " + named

static func cap_id(code: Key) -> String:
	var named: String = InputBindings.key_name(code)
	if named.begins_with("Kp "):
		return "Keypad " + named.trim_prefix("Kp ")
	return named

static func ids_of(spec: InputBindings.Spec) -> PackedStringArray:
	var ids := PackedStringArray()
	if spec.mouse:
		ids.append(mouse_id(spec.button))
	elif InputBindings.is_combo(spec):
		for code: Key in spec.combo:
			ids.append(cap_id(code))
	else:
		ids.append(cap_id(spec.chord.keycode))
	return ids

static func first_word(command: String) -> String:
	var words: PackedStringArray = command.strip_edges().lstrip("{").split(" ", false)
	return "" if words.is_empty() else words[0].split(";")[0].to_lower()

static func category_of(command: String) -> StringName:
	var word: String = first_word(command)
	if word in SLOT_WORDS:
		return &"slots"
	if word in COMBAT_WORDS:
		return &"combat"
	if word in MOVE_WORDS or word == "#camera":
		return &"move"
	return &"dialogs"

static func short_of(command: String) -> String:
	var words: PackedStringArray = command.strip_edges().lstrip("{").split(" ", false)
	var first: String = first_word(command)
	if first.is_empty():
		return ""
	if first == "#prompt":
		var asked: String = prompted_word(words)
		return SHORT_WORDS.get(asked, asked.substr(0, SHORT_LENGTH))
	if first in SLOT_WORDS and words.size() > 1:
		return ("q" if first == "#quick" else "#") + words[1].substr(0, 2)
	if first in SHORT_BY_SECOND and words.size() > 1:
		var second: String = words[1].to_lower()
		return SHORT_WORDS.get(second, second.substr(0, SHORT_LENGTH))
	var plain: String = first.lstrip("#")
	return SHORT_WORDS.get(plain, plain.substr(0, SHORT_LENGTH))

static func prompted_word(words: PackedStringArray) -> String:
	for word: String in words.slice(1):
		if not word.begins_with("-"):
			return word.get_slice(":", 0).to_lower()
	return ""

func collect() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if bindings == null:
		return out
	for entry: Dictionary in bindings.entries():
		var command: String = str(entry["command"])
		var spec: InputBindings.Spec = InputBindings.parse(str(entry["input"]))
		if command.is_empty() or spec == null:
			continue
		out.append(row_of(str(entry["key"]), command, str(entry["source"]), spec))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var order_a: int = CATEGORIES.find(a["category"])
		var order_b: int = CATEGORIES.find(b["category"])
		return order_a < order_b or (order_a == order_b and str(a["input"]) < str(b["input"])))
	return out

func row_of(key: String, command: String, source: String, spec: InputBindings.Spec) -> Dictionary:
	var input: String = key.substr(key.find("|") + 1)
	var shown: String = InputBindings.shown_key(key)
	return {
		"key": key, "input": input, "shown": shown, "command": command, "source": source,
		"category": category_of(command),
		"ids": ids_of(spec), "plain": not (spec.ctrl or spec.alt or spec.shift or spec.meta),
		"custom": source.begins_with("character"),
		"blob": ("%s %s %s" % [shown, command, source]).to_lower(),
	}

func open() -> void:
	filter.text = ""
	pinned_cap = ""
	pinned_row = -1
	hovered = ""
	reread()
	visible = true

func reread() -> void:
	rows = collect()
	laid_shown = bindings.laid if bindings != null else -1
	refresh()

func follow_bindings() -> void:
	if visible and bindings != null and bindings.laid != laid_shown:
		pinned_row = -1
		reread()

func close() -> void:
	visible = false

func edit() -> void:
	close()
	edit_requested.emit()

func edit_selected_key() -> void:
	var target_input: String = ""
	var target_context: String = InputBindings.PLAY
	if pinned_row >= 0 and pinned_row < rows.size():
		var row: Dictionary = rows[pinned_row]
		target_input = str(row["input"])
		var key: String = str(row["key"])
		target_context = key.get_slice("|", 0) if key.contains("|") else InputBindings.PLAY
	elif not pinned_cap.is_empty():
		var mine: Array[Dictionary] = rows_of_cap(pinned_cap)
		var bare: int = mine.find_custom(func(row: Dictionary) -> bool: return bool(row["plain"]))
		if bare >= 0:
			var row: Dictionary = mine[bare]
			target_input = str(row["input"])
			var key: String = str(row["key"])
			target_context = key.get_slice("|", 0) if key.contains("|") else InputBindings.PLAY
		else:
			target_input = pinned_cap
	if target_input.is_empty():
		edit()
		return
	close()
	edit_key_requested.emit(target_input, target_context)

func matches(row: Dictionary) -> bool:
	var needle: String = filter.text.strip_edges().to_lower()
	return needle.is_empty() or str(row["blob"]).contains(needle)

func rows_of_cap(id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for row: Dictionary in rows:
		if id in (row["ids"] as PackedStringArray):
			found.append(row)
	return found

func refresh() -> void:
	var needle: String = filter.text.strip_edges()
	var lit_ids := PackedStringArray()
	if pinned_row >= 0 and pinned_row < rows.size():
		lit_ids = rows[pinned_row]["ids"] as PackedStringArray
	elif not pinned_cap.is_empty():
		lit_ids = PackedStringArray([pinned_cap])
	for cap: Cap in caps:
		var mine: Array[Dictionary] = rows_of_cap(cap.id)
		var bare: int = mine.find_custom(func(row: Dictionary) -> bool: return bool(row["plain"]))
		cap.bound = bare >= 0
		cap.held = not cap.bound and not mine.is_empty()
		cap.dim = not needle.is_empty() and not mine.any(matches)
		cap.lit = cap.id in lit_ids
		cap.custom = mine.any(func(row: Dictionary) -> bool: return bool(row["custom"]))
		cap.short = short_of(str(mine[bare]["command"])) if cap.bound else ""
		if not mine.is_empty():
			cap.token = TOKENS[mine[maxi(bare, 0)]["category"]]
		cap.queue_redraw()
	rebuild_legend()
	show_bar()

func rebuild_legend() -> void:
	line_buttons.clear()
	for category: StringName in CATEGORIES:
		var box: VBoxContainer = columns[category]
		for child: Node in box.get_children():
			box.remove_child(child)
			child.queue_free()
		HudStyle.group_heading(box, WORDS[category])
	var shown: int = 0
	for index: int in rows.size():
		var row: Dictionary = rows[index]
		if not matches(row):
			continue
		shown += 1
		var line := Button.new()
		HudStyle.bare_button(line, "%s  %s" % [row["shown"], row["command"]], HudStyle.TINY_SIZE)
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.clip_text = true
		line.custom_minimum_size = Vector2(60.0, 20.0)
		line.set_meta(HudStyle.WINDOW_TYPED, true)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.name = "Line %d" % index
		HudStyle.keep_keys_away(line)
		if index == pinned_row:
			HudStyle.tint(line, &"focus")
		line.pressed.connect(pick_row.bind(index))
		line.mouse_entered.connect(func() -> void: show_row(row))
		line.mouse_exited.connect(show_bar)
		columns[row["category"]].add_child(line)
		line_buttons.append(line)
	count_label.text = "%d of %d inputs" % [shown, rows.size()]

func entry_words(row: Dictionary) -> String:
	return "#bind %s = %s  ·  %s" % [row["shown"], row["command"], row["source"]]

func words_for_cap(id: String) -> String:
	var mine: Array[Dictionary] = rows_of_cap(id)
	if mine.is_empty():
		return "%s: not bound" % id
	var parts := PackedStringArray()
	for row: Dictionary in mine.slice(0, BAR_ENTRIES):
		parts.append(entry_words(row))
	var more: String = "  (+%d more)" % (mine.size() - BAR_ENTRIES) if mine.size() > BAR_ENTRIES else ""
	return "Hovering %s:  %s%s" % [id, "   |   ".join(parts), more]

func show_row(row: Dictionary) -> void:
	bar_label.text = entry_words(row)

func show_bar() -> void:
	if not hovered.is_empty():
		bar_label.text = words_for_cap(hovered)
	elif pinned_row >= 0 and pinned_row < rows.size():
		bar_label.text = entry_words(rows[pinned_row])
	elif not pinned_cap.is_empty():
		bar_label.text = words_for_cap(pinned_cap)
	else:
		bar_label.text = IDLE
	var has_pick: bool = (pinned_row >= 0 and pinned_row < rows.size()) or not pinned_cap.is_empty()
	bar_edit_button.visible = has_pick
	if pinned_row >= 0 and pinned_row < rows.size():
		bar_edit_button.text = "Edit %s…" % str(rows[pinned_row]["shown"])
	elif not pinned_cap.is_empty():
		var has_plain: bool = rows_of_cap(pinned_cap).any(func(row: Dictionary) -> bool: return bool(row["plain"]))
		bar_edit_button.text = ("Edit %s…" if has_plain else "+ Bind %s…") % pinned_cap

func hover(cap: Cap) -> void:
	hovered = cap.id if cap != null else ""
	show_bar()

func pick_cap(cap: Cap) -> void:
	pinned_row = -1
	pinned_cap = "" if pinned_cap == cap.id else cap.id
	refresh()

func pick_row(index: int) -> void:
	pinned_cap = ""
	pinned_row = -1 if pinned_row == index else index
	refresh()

func _input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if visible and press != null and press.pressed and not get_global_rect().has_point(press.position):
		close()
