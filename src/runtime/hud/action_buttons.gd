class_name ActionButtons
extends Container

signal used(place: int)
signal entries_changed
signal slot_dropped(from_slot: int, to_slot: int)

const DUMMY_PATH: String = "res://data/ui/dummy_skills.json"
const TABLE_PATH: String = "res://data/ui/skills.json"
const SLOTS_FIELD: String = "slots"
const EXTRAS: String = "extras"
const EXTRAS_PLACES: int = 12
const PLACES: int = 4
const MISSING_ALPHA: float = 0.45
const ADD_ALPHA: float = 0.6
const ADD_WORD: String = "+"
const ART_PREFIX: String = "art:"
const EMPTY_WORDS: String = "Empty this slot"
const EMPTY_ID: int = 1000
const REFRESH_WORDS: String = "Refresh skills"
const REFRESH_ID: int = 1001
const MENU_MARGIN: float = 8.0
const ADD_NOTE: String = "add a %s · right click a slot: change"
const CHANGE_NOTE: String = "right click: change"
const IMPROVED_NOTE: String = ", improved since"
const HEIGHT: float = 26.0
const PILL_HEIGHT: float = 22.0
const WHOLE_LETTERS: int = 8
const CUT_LETTERS: int = 7
const DIM_ALPHA: float = 0.38
const PRESS_SECONDS: float = 0.22

class Face extends Control:
	const HINT_SIZE: int = HudStyle.TINY_SIZE
	const RING_WIDTH: float = 2.0
	const INSET: float = 8.0
	var _light: StyleBoxFlat = HudStyle.soft_panel(HudStyle.fade(1.0), HudStyle.ROUND, 0.0, 0.0)
	var hint: String = ""
	var mark: String = ""
	var corner: bool = false
	var lit: float = 0.0
	var state: String = ""
	var progress: float = 0.0
	var finish: float = 0.0

	func _init() -> void:
		name = "Face"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if lit > 0.0:
			_light.bg_color = Color(1.0, 0.96, 0.82, 0.3 * lit)
			draw_style_box(_light, Rect2(Vector2.ZERO, size))
		var from := Vector2(INSET, size.y - RING_WIDTH)
		var to := Vector2(maxf(size.x - INSET, INSET), size.y - RING_WIDTH)
		match state:
			"holding":
				draw_line(from, to, CastRing.TRACK, RING_WIDTH, true)
				draw_line(from, from.lerp(to, progress), CastRing.ARC, RING_WIDTH, true)
			"done":
				var flash: Color = CastRing.FLASH
				flash.a = 1.0 - finish * finish
				draw_line(from, to, flash, RING_WIDTH + finish * 2.5, true)
			"broken":
				var red: Color = CastRing.BROKEN
				red.a = 1.0 - finish
				for i: int in range(4):
					var start: Vector2 = from.lerp(to, (float(i) + 0.15) / 4.0) + Vector2(0.0, finish * 3.0 * (1.0 if i % 2 == 0 else -1.0))
					draw_line(start, start + Vector2((to.x - from.x) * 0.7 / 4.0, 0.0), red, RING_WIDTH, true)
			"fading":
				var faint: Color = CastRing.ARC
				faint.a *= 1.0 - finish
				draw_line(from, from.lerp(to, progress), faint, RING_WIDTH, true)
		if corner and not hint.is_empty():
			var font: Font = get_theme_default_font()
			var width: float = font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE).x
			var at := Vector2(size.x - width - 3.0, size.y - 3.0)
			draw_string_outline(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE, 3, Color(0.0, 0.0, 0.0, 0.6))
			draw_string(font, at, hint, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE, Color(HudStyle.ink(null, &"text_dim"), 0.85))
		if corner and not mark.is_empty():
			var letters: Font = get_theme_default_font()
			var top := Vector2(3.0, 1.0 + letters.get_ascent(HINT_SIZE))
			draw_string_outline(letters, top, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE, 3, Color(HudStyle.SHADOW, 0.6))
			draw_string(letters, top, mark, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_SIZE, HudStyle.ink(null, &"text" if mark == "on" else &"text_dim"))

class CellButton extends Button:
	var owner_row: ActionButtons = null
	var cell_place: int = -1
	var cell_empty: bool = false
	var _drop_lit: bool = false

	func drag_payload() -> Variant:
		if owner_row == null or cell_empty or not owner_row.can_drag_cell():
			return null
		return {"kind": "indemma_slot", "slot": owner_row.first_slot + cell_place}

	func accepts_drop(data: Variant) -> bool:
		if owner_row == null or not data is Dictionary:
			return false
		var payload: Dictionary = data
		if TypedRead.text(payload, "kind") != "indemma_slot":
			return false
		var from_slot: int = TypedRead.int_of(payload, "slot")
		return from_slot > 0 and from_slot != owner_row.first_slot + cell_place and owner_row.can_drag_cell()

	func receive_drop(data: Variant) -> void:
		if not accepts_drop(data):
			return
		var payload: Dictionary = data
		owner_row.slot_dropped.emit(TypedRead.int_of(payload, "slot"), owner_row.first_slot + cell_place)

	func _get_drag_data(_at_position: Vector2) -> Variant:
		var payload: Variant = drag_payload()
		if payload == null:
			return null
		if is_inside_tree() and get_viewport().gui_is_dragging():
			var preview := Button.new()
			preview.custom_minimum_size = Vector2(38.0, 38.0)
			preview.size = Vector2(38.0, 38.0)
			preview.icon = icon
			preview.expand_icon = true
			preview.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			preview.text = text
			preview.clip_text = true
			preview.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
			owner_row.cell_style(preview, false)
			preview.modulate = HudStyle.fade(0.85)
			set_drag_preview(preview)
		return payload

	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return accepts_drop(data)

	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		receive_drop(data)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAG_BEGIN:
			_drop_lit = is_inside_tree() and _can_drop_data(Vector2.ZERO, get_viewport().gui_get_drag_data())
			queue_redraw()
		elif what == NOTIFICATION_DRAG_END:
			_drop_lit = false
			queue_redraw()

	func _draw() -> void:
		if _drop_lit:
			draw_rect(Rect2(Vector2.ZERO, size), HudStyle.ink(self, &"focus"), false, 2.0)

var kind: String = "skills"
var entries: Array = []
var targets: TargetState
var send: Callable
var gate: SessionGate
var always_shown: bool = false:
	set(value):
		always_shown = value
		touched()
var held_back: bool = false:
	set(value):
		held_back = value
		touched()
var buttons: Dictionary[int, Button] = {}
var faces: Dictionary[int, Face] = {}
var run: Callable = Callable()
var run_cell: Callable = Callable()
var effort_source: Callable = Callable()
var effort_mode_of: Callable = Callable()
var door_source: Callable = Callable()
var drag_allowed: Callable = Callable()
var bindings: InputBindings:
	set(value):
		bindings = value
		touched()
var engine: CommandEngine:
	set(value):
		engine = value
		touched()
var slots: Dictionary[int, int] = {}
var casting_slot: bool = false:
	set(value):
		casting_slot = value
		touched()
var dimmed: bool = false
var model: ActionModel
var answers: Dictionary[int, Dictionary] = {}
var _asked: String = ""
var ring: Dictionary = {}
var _lit: Dictionary[int, float] = {}
var known: KnownSkills
var table: Dictionary = {}
var defaults: Array = []
var default_slots: Dictionary = {}
var store: ProfileStore = null
var profile: Dictionary = {}
var _unkept: Dictionary = {}
var exchanged: Dictionary = {}
var _under: Dictionary = {}
var _shown_for: String = ""
var _kept_name: String = ""
var _kept_slug: String = ""
var inputs: HudInputs
var add: Button
var menu: PopupMenu
var menu_place: int = -1
var menu_names: PackedStringArray = []

const CELL_SIZE: float = 42.0
const CELL_GAP: float = 6.0
const MIN_CELL_SIZE: float = 32.0
const MIN_CELL_GAP: float = 4.0
var cells: bool = false
var places: int = PLACES
var cell_side: float = CELL_SIZE
var cell_gap: float = CELL_GAP
var wrap_columns: int = 0
var alignment: BoxContainer.AlignmentMode = BoxContainer.ALIGNMENT_BEGIN:
	set(value):
		if alignment == value:
			return
		alignment = value
		queue_sort()
var _sep: int = 4
var icons: HudIcons
var empties: Array[Button] = []

func cell_children() -> Array[Control]:
	var items: Array[Control] = []
	for child: Node in get_children():
		var control := child as Control
		if control != null and control.visible and not control.top_level:
			items.append(control)
	return items

func row_count() -> int:
	if not cells or wrap_columns <= 0:
		return 1
	var shown_count: int = cell_children().size()
	if shown_count <= 0:
		return 1
	var cols: int = mini(wrap_columns, shown_count)
	return ceili(float(shown_count) / float(maxi(cols, 1)))

func set_wrap_columns(columns: int) -> void:
	var target_cols: int = maxi(columns, 0)
	if target_cols == wrap_columns:
		return
	wrap_columns = target_cols
	refresh_cell_height()
	update_minimum_size()
	queue_sort()

func refresh_cell_height() -> void:
	if not cells:
		return
	var rows: int = row_count()
	custom_minimum_size = Vector2(0.0, float(rows) * cell_side + float(maxi(rows - 1, 0)) * cell_gap)

func _get_minimum_size() -> Vector2:
	var items: Array[Control] = cell_children()
	if cells and wrap_columns > 0 and not items.is_empty():
		var cols: int = mini(wrap_columns, items.size())
		var rows: int = ceili(float(items.size()) / float(maxi(cols, 1)))
		return Vector2(float(cols) * cell_side + float(maxi(cols - 1, 0)) * cell_gap,
			float(rows) * cell_side + float(maxi(rows - 1, 0)) * cell_gap)
	var sep: float = float(_sep)
	var width: float = 0.0
	var height: float = 0.0
	for index: int in range(items.size()):
		var item_min: Vector2 = items[index].get_combined_minimum_size()
		width += item_min.x + (sep if index > 0 else 0.0)
		height = maxf(height, item_min.y)
	return Vector2(width, height)

func _notification(what: int) -> void:
	if what != NOTIFICATION_SORT_CHILDREN:
		return
	var items: Array[Control] = cell_children()
	if items.is_empty():
		return
	if cells and wrap_columns > 0:
		var cols: int = mini(wrap_columns, items.size())
		var rows: int = ceili(float(items.size()) / float(maxi(cols, 1)))
		for row_idx: int in range(rows):
			var start: int = row_idx * cols
			var finish: int = mini(start + cols, items.size())
			var count: int = finish - start
			var row_w: float = float(count) * cell_side + float(maxi(count - 1, 0)) * cell_gap
			var origin_x: float = floorf((size.x - row_w) * 0.5)
			var y: float = float(row_idx) * (cell_side + cell_gap)
			for col_idx: int in range(count):
				fit_child_in_rect(items[start + col_idx],
					Rect2(origin_x + float(col_idx) * (cell_side + cell_gap), y, cell_side, cell_side))
		return
	var sep: float = float(_sep)
	var total_w: float = 0.0
	for index: int in range(items.size()):
		total_w += items[index].get_combined_minimum_size().x + (sep if index > 0 else 0.0)
	var x: float = 0.0
	if alignment == BoxContainer.ALIGNMENT_END:
		x = size.x - total_w
	elif alignment == BoxContainer.ALIGNMENT_CENTER:
		x = floorf((size.x - total_w) * 0.5)
	for item: Control in items:
		var item_min: Vector2 = item.get_combined_minimum_size()
		var y: float = size.y - item_min.y
		fit_child_in_rect(item, Rect2(x, y, item_min.x, item_min.y))
		x += item_min.x + sep

func use_cells(count: int, library: HudIcons) -> void:
	cells = true
	places = count
	icons = library
	_sep = int(cell_gap)
	add_theme_constant_override("separation", int(cell_gap))
	refresh_cell_height()
	load_entries(entries.duplicate())
	rebuild()

func set_cell_size(side: float, gap: float) -> void:
	var target_side: float = clampf(floorf(side), MIN_CELL_SIZE, CELL_SIZE)
	var target_gap: float = clampf(floorf(gap), MIN_CELL_GAP, CELL_GAP)
	if is_equal_approx(target_side, cell_side) and is_equal_approx(target_gap, cell_gap):
		return
	cell_side = target_side
	cell_gap = target_gap
	if not cells:
		return
	_sep = int(cell_gap)
	add_theme_constant_override("separation", int(cell_gap))
	refresh_cell_height()
	var cell_dim := Vector2(cell_side, cell_side)
	for button: Button in buttons.values():
		button.custom_minimum_size = cell_dim
	for empty: Button in empties:
		empty.custom_minimum_size = cell_dim
	update_minimum_size()
	queue_sort()

func use_pills() -> void:
	cells = false
	places = PLACES
	wrap_columns = 0
	_sep = 4
	add_theme_constant_override("separation", 4)
	custom_minimum_size = Vector2(0.0, HEIGHT)
	load_entries(entries.duplicate())
	update_minimum_size()
	queue_sort()

func cell_style(button: Button, empty: bool) -> void:
	var ground := StyleBoxFlat.new()
	ground.bg_color = HudStyle.ink(button, &"surface_dense") if not empty else HudStyle.ink(button, &"surface_soft")
	ground.border_color = HudStyle.ink(button, &"outline") if not empty else Color(HudStyle.ink(button, &"outline"), 0.45)
	ground.set_border_width_all(1)
	ground.set_corner_radius_all(4)
	ground.set_content_margin_all(4.0)
	ground.anti_aliasing = true
	var hover: StyleBoxFlat = ground.duplicate()
	hover.border_color = HudStyle.ink(button, &"focus")
	var pressed: StyleBoxFlat = hover.duplicate()
	pressed.bg_color = HudStyle.ink(button, &"button_pressed")
	for pair: Array in [["normal", ground], ["disabled", ground], ["hover", hover], ["pressed", pressed], ["hover_pressed", pressed]]:
		button.add_theme_stylebox_override(pair[0], pair[1])
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func make_cell(button: Button, entry: Dictionary) -> void:
	var picture: Texture2D = null
	if is_command(entry):
		picture = picture_of(str(entry.get("icon", "")) if not str(entry.get("icon", "")).is_empty() else ART_PREFIX + skill_run(entry))
	elif icons != null:
		picture = icons.texture(TypedRead.text(entry, "name"), "spell" if is_spell(entry) else "skill")
	button.text = "" if picture != null else short_of(entry) + ("…" if not str(entry.get("ask", "")).is_empty() else "")
	button.icon = picture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	button.custom_minimum_size = Vector2(cell_side, cell_side)
	button.clip_text = true
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cell_style(button, false)

func picture_of(icon: String) -> Texture2D:
	if not icon.begins_with(ART_PREFIX):
		return AliasButtons.icon_texture(icon)
	var skill: String = icon.trim_prefix(ART_PREFIX)
	if icons == null or skill.is_empty():
		return null
	return icons.texture(skill, "spell" if is_spell({"name": skill}) else "skill")

func skill_run(entry: Dictionary) -> String:
	var line: String = str(entry.get("command", "")).strip_edges().to_lower()
	var named: String = line.trim_prefix("cast '").trim_suffix("'") if line.begins_with("cast '") else line
	return named if table.has(named) and command_for({"name": named}, "") == line else ""

func place_empties() -> void:
	for empty: Button in empties:
		remove_child(empty)
		empty.queue_free()
	empties.clear()
	if not cells:
		return
	var until: int = mini(places, end_place() + 1) if kind == EXTRAS else places
	for index: int in range(until):
		if occupied(index):
			continue
		var empty := CellButton.new()
		empty.owner_row = self
		empty.cell_place = index
		empty.cell_empty = true
		empty.name = "Empty%d" % (index + 1)
		empty.set_meta(&"place", index)
		HudStyle.keep_keys_away(empty)
		empty.custom_minimum_size = Vector2(cell_side, cell_side)
		empty.size_flags_vertical = Control.SIZE_SHRINK_END
		empty.mouse_filter = Control.MOUSE_FILTER_STOP
		cell_style(empty, true)
		empty.pressed.connect(func() -> void: open_slot(index))
		KeyHints.set_hint(empty, ADD_NOTE % one())
		var face := Face.new()
		face.corner = true
		empty.add_child(face)
		add_child(empty)
		empties.append(empty)

func place_of(entry: Dictionary) -> int:
	return int(entry.get("place", entries.find(entry)))

func occupied(place: int) -> bool:
	return not entry_at(place).is_empty()

func entry_at(place: int) -> Dictionary:
	for entry: Dictionary in entries:
		if place_of(entry) == place:
			return entry
	return {}

func first_free() -> int:
	for place: int in range(places):
		if not occupied(place):
			return place
	return -1

func end_place() -> int:
	var end: int = 0
	for entry: Dictionary in entries:
		end = maxi(end, place_of(entry) + 1)
	return end

func order_cells() -> void:
	if not cells:
		return
	var placed: Array = []
	for entry: Dictionary in entries:
		placed.append([place_of(entry), buttons[place_of(entry)]])
	for empty: Button in empties:
		placed.append([int(empty.get_meta(&"place", 0)), empty])
	placed.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	var at: int = 0
	for pair: Array in placed:
		move_child(pair[1] as Node, at)
		at += 1
	refresh_cell_height()
	update_minimum_size()
	queue_sort()

func repaint() -> void:
	if cells:
		for button: Button in buttons.values():
			cell_style(button, false)
		for empty: Button in empties:
			cell_style(empty, true)

func _init(which: String = "skills") -> void:
	HudStyle.on_theme(self, repaint)
	kind = which
	name = "Skills" if which == "skills" else "Commands" if which == EXTRAS else "Spells"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sep = 4
	add_theme_constant_override("separation", 4)
	custom_minimum_size = Vector2(0.0, HEIGHT)
	alignment = BoxContainer.ALIGNMENT_END if which == "skills" else BoxContainer.ALIGNMENT_BEGIN
	if which == EXTRAS:
		places = EXTRAS_PLACES
		first_slot = 1 + 2 * 6
	visible = false
	inputs = HudInputs.on(self, &"hud.action_buttons", update)
	inputs.follow_fight(func() -> Object: return targets)
	inputs.follow(func() -> Object: return model, ["changed"])
	inputs.follow(func() -> Object: return known, ["changed"])
	inputs.follow(func() -> Object: return engine, ["changed"])
	inputs.fact(playing)
	inputs.fact(character)
	inputs.fact(func() -> int: return model.revision if model != null else -1)
	inputs.fact(func() -> int: return bindings.laid if bindings != null else -1)
	load_table()

func load_table() -> void:
	var read: Variant = JsonFile.read(TABLE_PATH)
	var data: Dictionary = read if read is Dictionary else {}
	table = data.get("entries", {}) if data.get("entries") is Dictionary else {}
	var steps: Variant = (data["defaults"] as Dictionary).get(kind) if data.get("defaults") is Dictionary else null
	defaults = steps if steps is Array else []
	var fixed: Variant = (data["default_slots"] as Dictionary).get(kind) if data.get("default_slots") is Dictionary else null
	default_slots = fixed if fixed is Dictionary else {}
	starters = data.get("starters", {}) if data.get("starters") is Dictionary else {}

var starters: Dictionary = {}

func with_default_slots(fill: Array) -> Array:
	if not cells or default_slots.is_empty():
		return fill
	var out: Array = []
	out.resize(places)
	out.fill("")
	for key: Variant in default_slots:
		var at: int = int(str(key))
		if at >= 0 and at < places:
			var item: Variant = default_slots[key]
			out[at] = (item as Dictionary).duplicate(true) if item is Dictionary else item
	var cursor: int = 0
	for item: Variant in fill:
		while cursor < places and not (out[cursor] is String and str(out[cursor]).is_empty()):
			cursor += 1
		if cursor >= places:
			break
		out[cursor] = item
		cursor += 1
	return trimmed(out)

func starter_names() -> Array:
	var lists: Dictionary = starters.get("classes", {}) if starters.get("classes") is Dictionary else {}
	var people: Dictionary = starters.get("characters", {}) if starters.get("characters") is Dictionary else {}
	var who: String = character().to_lower()
	var own: Dictionary = people.get(who, {}) if people.get(who) is Dictionary else {}
	var of_class: String = str(own.get("class", starters.get("fallback", "")))
	var base: Dictionary = lists.get(of_class, {}) if lists.get(of_class) is Dictionary else {}
	var found: Variant = own.get(kind) if own.get(kind) is Array else base.get(kind)
	var picked: Array = (found as Array).slice(0, places) if found is Array else []
	return with_default_slots(picked)

static func read_dummy(which: String) -> Array:
	var parsed: Variant = JsonFile.read(DUMMY_PATH)
	if parsed is Dictionary and (parsed as Dictionary).get(which) is Array:
		return (parsed as Dictionary)[which]
	return []

func load_entries(list: Array) -> void:
	for child: Node in get_children():
		if child == add or child == menu:
			continue
		remove_child(child)
		child.queue_free()
	empties.clear()
	buttons.clear()
	faces.clear()
	slots = {}
	ring = {}
	_lit.clear()
	dimmed = false
	answers = {}
	_asked = ""
	_under = {}
	entries = []
	for item: Variant in list:
		if not item is Dictionary or str((item as Dictionary).get("name", "")).is_empty():
			continue
		var entry: Dictionary = item
		entries.append(entry)
		var place: int = place_of(entry)
		var button: Button = CellButton.new() if cells else Button.new()
		if button is CellButton:
			var cell_btn := button as CellButton
			cell_btn.owner_row = self
			cell_btn.cell_place = place
			cell_btn.cell_empty = false
		HudStyle.soft_button(button, short_of(entry))
		button.name = str(entry["name"]).capitalize().replace(" ", "")
		button.custom_minimum_size = Vector2(0.0, PILL_HEIGHT)
		if cells:
			make_cell(button, entry)
		button.size_flags_vertical = Control.SIZE_SHRINK_END
		button.pressed.connect(func() -> void: use(entry))
		button.gui_input.connect(func(event: InputEvent) -> void: on_button_input(event, place))
		var face := Face.new()
		button.add_child(face)
		add_child(button)
		buttons[place] = button
		faces[place] = face
	place_add()
	place_empties()
	order_cells()
	update_minimum_size()
	queue_sort()
	touched()
	entries_changed.emit()

static func short_of(entry: Dictionary) -> String:
	var given: String = str(entry.get("short", "")).strip_edges()
	if not given.is_empty():
		return given
	var words: PackedStringArray = str(entry.get("name", "")).strip_edges().split(" ", false)
	if words.is_empty():
		return ""
	var word: String = words[0]
	return (word if word.length() <= WHOLE_LETTERS else word.left(CUT_LETTERS)).capitalize()

func bind(source: TargetState, sender: Callable, session_gate: SessionGate) -> void:
	targets = source
	send = sender
	gate = session_gate
	if gate != null and not gate.vitals_source.is_valid():
		gate.vitals_source = func() -> CharVitals: return targets.vitals if targets != null else null

func bind_actions(source: ActionModel) -> void:
	if model != null and model.noticed.is_connected(on_noticed):
		model.noticed.disconnect(on_noticed)
	model = source
	if model != null:
		model.noticed.connect(on_noticed)
	_asked = ""

func touched() -> void:
	if inputs != null:
		inputs.touch()

func update() -> void:
	if known != null and character() != _shown_for:
		rebuild()
	var show: bool = not held_back and ((cells and always_shown) or (playing() and (cells or not entries.is_empty() or (add != null and add.visible))))
	if kind == EXTRAS:
		show = not held_back and cells and not entries.is_empty()
	if show != visible:
		visible = show
	refresh()

func animate_step(delta: float) -> bool:
	advance(delta)
	refresh()
	return not ring.is_empty() or not _lit.is_empty()

func light(place: int) -> void:
	_lit[place] = PRESS_SECONDS
	inputs.animate(animate_step)

func playing() -> bool:
	return gate != null and gate.playing()

func set_slots(numbers: Dictionary) -> void:
	slots = {}
	for place: int in numbers:
		if buttons.has(place):
			slots[place] = int(numbers[place])
	refresh()

func slot_of(entry_name: String) -> int:
	var wanted: String = entry_name.to_lower()
	for entry: Dictionary in entries:
		if str(entry["name"]).to_lower() == wanted and not is_command(entry):
			return slots.get(place_of(entry), 0)
	return 0

func name_in_slot(number: int) -> String:
	return str(entry_in_slot(number).get("name", ""))

func entry_in_slot(number: int) -> Dictionary:
	for entry: Dictionary in entries:
		if slots.get(place_of(entry), 0) == number:
			return entry
	return {}

func hint_of(place: int) -> String:
	return key_in(bindings, entry_at(place), slots.get(place, 0))

static func key_in(keys: InputBindings, entry: Dictionary, number: int) -> String:
	if keys == null:
		return ""
	if is_command(entry):
		var own: String = keys.own_hint(str(entry["command"]))
		if not own.is_empty():
			return own
	if number > 0:
		var slot_cmd: String = FightKeys.slot_command(number)
		var own_slot: String = keys.own_hint(slot_cmd)
		if not own_slot.is_empty():
			return own_slot
		var slot_key: String = keys.hint(slot_cmd)
		if not slot_key.is_empty():
			return slot_key
	return keys.hint(str(entry["command"])) if is_command(entry) else ""

func mark_of(entry: Dictionary) -> String:
	var switch: Array[String] = CommandEngine.switch_of(str(entry["command"]) if is_command(entry) else "")
	if switch.is_empty() or engine == null:
		return ""
	var state: String = engine.switch_state(switch[0], switch[1])
	return state if not state.is_empty() else "gone"

func state_words(entry: Dictionary) -> String:
	var mark: String = mark_of(entry)
	if mark.is_empty():
		return ""
	var switch: Array[String] = CommandEngine.switch_of(str(entry["command"]))
	return "no %s labelled %s" % switch if mark == "gone" else "%s %s is %s" % [switch[0], switch[1], mark]

func busy() -> String:
	return "busy" if casting_slot else ""

func action_of(entry: Dictionary) -> StringName:
	if is_command(entry):
		return &""
	var entry_name: String = str(entry["name"])
	return StringName("slot." + entry_name) if is_spell(entry) else StringName(entry_name)

func opponent() -> int:
	if targets == null or gate == null or not gate.in_fight_self():
		return -1
	var id: int = targets.opponent_id()
	return id if id >= 0 else -2

func about(entry: Dictionary) -> Dictionary:
	var facts: Dictionary = {"kind": "none"}
	if targets != null and bool(entry.get("target", false)):
		var resolved: Dictionary = resolve_aim(entry)
		var against: int = opponent()
		var mode: String = str(entry.get("aim", "none"))
		if bool(resolved.get("from_red_figure", false)):
			facts = ActionFacts.about(targets.chars, targets.group, targets.target_id(), against)
		elif mode in ["ally", "ally_or_self", "ally_only", "ally_or_object"] and targets.selection_is_ally():
			facts = ActionFacts.about(targets.chars, targets.group, targets.shown_id(), against)
		elif mode in ["ally", "ally_or_self", "ally_only", "ally_or_object"] and targets.selection_kind() == TargetState.KIND_NONE and ally_picked():
			facts = ActionFacts.about(targets.chars, targets.group, targets.target_id(), against)
		elif not str(resolved.get("word", "")).is_empty():
			var is_door: bool = mode == "door" or targets.target_is_door() or targets.selection_is_door() \
				or (mode == "door_or_object" and not targets.selection_is_object() and not targets.target_is_object())
			facts = {"kind": "door" if is_door else "object"}
		elif mode in ["foe", "foe_or_obstacle", "foe_or_object"]:
			facts = ActionFacts.about(targets.chars, targets.group, targets.target_id(), against)
	facts["action"] = "cast" if is_spell(entry) else str(entry["name"])
	if lacking(entry):
		facts["known"] = false
	if is_spell(entry) and known != null and entry.get("mana") is float:
		facts["mana_cost"] = entry["mana"]
	return facts

func lacking(entry: Dictionary) -> bool:
	return known != null and not entry.is_empty() and not is_command(entry) and known.knows(str(entry["name"])) == ActionFacts.NO

func answer_of(place: int) -> Dictionary:
	return answers.get(place, {})

func ask() -> void:
	if model == null:
		if not answers.is_empty():
			answers = {}
		return
	var sel_part: String = "%s:%s:%s" % [targets.selection_kind(), targets.selection_word(), str(targets.selection_at())] if targets != null else ""
	var tgt_part: String = "%s:%s:%s" % [targets.target_kind, targets.target_word(), str(targets.target_at)] if targets != null else ""
	var asked: String = "%d|%d|%d|%s|%s|%s" % [model.revision, targets.target_id() if targets != null else -1, opponent(), sel_part, tgt_part, _door_word()]
	if asked == _asked:
		return
	_asked = asked
	answers = {}
	for entry: Dictionary in entries:
		if is_command(entry):
			continue
		answers[place_of(entry)] = model.state_of(action_of(entry), null, about(entry))

func on_noticed(action: StringName, answer: Dictionary) -> void:
	if bool(answer.get("sent", false)):
		return
	for entry: Dictionary in entries:
		if not is_command(entry) and action_of(entry) == action:
			ActionNotice.flash(buttons[place_of(entry)])

func start_ring(place: int) -> void:
	if not buttons.has(place):
		return
	ring = {"place": place, "state": "holding", "steps": 0, "stepped": 0.0, "age": 0.0, "ending": 0.0, "quiet": 0.0}
	inputs.animate(animate_step)
	refresh()

func step_ring() -> void:
	if not ring_holding():
		return
	if int(ring["steps"]) == 0:
		ring["stepped"] = CastRing.indeterminate(float(ring["age"]))
	ring["steps"] = int(ring["steps"]) + 1
	ring["stepped"] = maxf(float(ring["stepped"]), CastRing.stepped(int(ring["steps"])))
	ring["quiet"] = 0.0
	refresh()

func end_ring(how: String) -> void:
	if not ring_holding():
		return
	ring["state"] = how if how in ["done", "broken"] else "fading"
	ring["ending"] = 0.0
	refresh()

func ring_holding() -> bool:
	return str(ring.get("state", "")) == "holding"

func ring_state(place: int) -> String:
	return str(ring.get("state", "")) if int(ring.get("place", -1)) == place else ""

func ring_progress() -> float:
	if ring.is_empty():
		return 0.0
	return float(ring["stepped"]) if int(ring["steps"]) > 0 else CastRing.indeterminate(float(ring["age"]))

func ring_quiet() -> float:
	return float(ring.get("quiet", 0.0))

static func ending_seconds(state: String) -> float:
	match state:
		"done": return CastRing.FLASH_SECONDS
		"broken": return CastRing.SHATTER_SECONDS
	return CastRing.FADE_SECONDS

func advance(delta: float) -> void:
	for place: int in _lit.keys():
		_lit[place] -= delta
		if _lit[place] <= 0.0:
			_lit.erase(place)
	if ring.is_empty():
		return
	if ring_holding():
		ring["age"] = float(ring["age"]) + delta
		ring["quiet"] = float(ring["quiet"]) + delta
	else:
		ring["ending"] = float(ring["ending"]) + delta
		if float(ring["ending"]) >= ending_seconds(str(ring["state"])):
			ring = {}

func refresh() -> void:
	ask()
	var held: bool = not busy().is_empty()
	dimmed = held or (not answers.is_empty() and answers.values().all(func(found: Dictionary) -> bool:
		return str(found["status"]) != ActionModel.AVAILABLE))
	for entry: Dictionary in entries:
		var place: int = place_of(entry)
		var button: Button = buttons[place]
		var face: Face = faces[place]
		var state: String = ring_state(place)
		var command_cell: bool = is_command(entry)
		var held_here: bool = held and not command_cell
		if button.disabled != held_here:
			button.disabled = held_here
		var alpha: float = 1.0
		if state.is_empty():
			alpha = DIM_ALPHA if held_here else ActionNotice.alpha_of(answer_of(place))
			if not held_here and lacking(entry):
				alpha = minf(alpha, MISSING_ALPHA)
		if not is_equal_approx(button.modulate.a, alpha):
			button.modulate.a = alpha
		var hint: String = hint_of(place)
		var mark: String = mark_of(entry)
		var lit: float = clampf(_lit.get(place, 0.0) / PRESS_SECONDS, 0.0, 1.0)
		var progress: float = ring_progress() if not state.is_empty() else 0.0
		var finish: float = 0.0
		if not state.is_empty() and state != "holding":
			finish = clampf(float(ring["ending"]) / ending_seconds(state), 0.0, 1.0)
		KeyHints.set_hint(button, describe(entry))
		face.corner = cells
		if face.hint != hint or face.mark != mark or face.lit != lit or face.state != state or face.progress != progress or face.finish != finish:
			face.hint = hint
			face.mark = mark
			face.lit = lit
			face.state = state
			face.progress = progress
			face.finish = finish
			face.queue_redraw()
	var least: float = 1.0
	for button: Button in buttons.values():
		least = minf(least, button.modulate.a)
	for index: int in range(empties.size()):
		var empty: Button = empties[index]
		var face: Face = empty.get_node_or_null("Face") as Face
		var key: String = bindings.hint(FightKeys.slot_command(first_slot + int(empty.get_meta(&"place", entries.size() + index)))) if bindings != null else ""
		if face != null and face.hint != key:
			face.hint = key
			face.queue_redraw()
		var alpha: float = least if dimmed else 1.0
		if not is_equal_approx(empty.modulate.a, alpha):
			empty.modulate.a = alpha

func place_named(entry_name: String) -> int:
	for entry: Dictionary in entries:
		if str(entry["name"]) == entry_name:
			return place_of(entry)
	return -1

func cell_names() -> Array[String]:
	var found: Array[String] = []
	for entry: Dictionary in entries:
		found.append(str(entry["name"]))
	return found

func describe(entry: Dictionary) -> String:
	if entry.is_empty():
		return ""
	var parts: PackedStringArray = []
	var key: String = hint_of(place_of(entry))
	if not cells and not key.is_empty():
		parts.append(key)
	parts.append(command_for(entry, aim_of(entry)))
	if not str(entry.get("ask", "")).is_empty():
		parts.append("asks " + str(entry["ask"]))
	var values: Dictionary = entry.get("values", {})
	for named: String in values:
		parts.append("$%s = %s" % [named, values[named]])
	var state: String = state_words(entry)
	if not state.is_empty():
		parts.append(state)
	var how: Variant = entry.get("knowledge")
	if how is String and not (how as String).is_empty():
		parts.append(how)
	elif how is int or how is float:
		parts.append("%d%%" % int(how))
	if entry.get("mana") is int or entry.get("mana") is float:
		parts.append("%d mana" % int(entry["mana"]))
	if entry.get("moves") is int or entry.get("moves") is float:
		parts.append("%d moves" % int(entry["moves"]))
	if known != null and not add.visible and entry == entries[0 if kind == "skills" else entries.size() - 1]:
		parts.append(CHANGE_NOTE)
	return " · ".join(parts)

func _door_word() -> String:
	if not door_source.is_valid():
		return ""
	var raw: String = str(door_source.call()).strip_edges()
	return "" if raw.is_empty() or raw == "exit" or raw == "—" else raw

func resolve_aim(entry: Dictionary) -> Dictionary:
	var empty_res: Dictionary = {"word": "", "error": "", "prompt": "", "from_red_figure": false}
	if targets == null:
		return empty_res
	var spell_name: String = str(entry.get("name", ""))
	var mode: String = str(entry.get("aim", ""))
	if mode.is_empty():
		if table.has(spell_name):
			mode = str(TypedRead.dict(table, spell_name).get("aim", ""))
		if mode.is_empty():
			mode = "foe" if bool(entry.get("target", false)) else "none"
	if mode in ["none", "self", "area"]:
		return empty_res
	match mode:
		"foe":
			if targets.target_is_object() or targets.target_is_door():
				return {"word": "", "error": "Target a creature for %s." % spell_name, "prompt": "", "from_red_figure": false}
			return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": targets.target_id() >= 0}
		"foe_or_obstacle":
			var red_word: String = "" if targets.target_kind in [TargetState.KIND_INVENTORY, TargetState.KIND_EQUIPMENT] else targets.target_word()
			if not red_word.is_empty():
				return {"word": red_word, "error": "", "prompt": "", "from_red_figure": targets.target_id() >= 0}
			if spell_name == "bash" and (gate == null or not gate.in_fight_self()):
				if targets.selection_is_door():
					return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
				var door_w: String = _door_word()
				if not door_w.is_empty():
					return {"word": door_w, "error": "", "prompt": "", "from_red_figure": false}
			return empty_res
		"foe_or_object":
			var in_fight: bool = gate != null and gate.in_fight_self()
			var red_word: String = "" if targets.target_is_door() else targets.target_word()
			var sel_obj: bool = targets.selection_is_object()
			if in_fight and not red_word.is_empty():
				return {"word": red_word, "error": "", "prompt": "", "from_red_figure": targets.target_id() >= 0}
			if sel_obj and (red_word.is_empty() or targets.selection_at() >= targets.target_at):
				var bag: String = targets.selection_container()
				if not bag.is_empty():
					return {"word": "", "error": "Take it out of %s first." % bag, "prompt": "", "from_red_figure": false}
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if not red_word.is_empty():
				return {"word": red_word, "error": "", "prompt": "", "from_red_figure": targets.target_id() >= 0}
			if sel_obj:
				var bag: String = targets.selection_container()
				if not bag.is_empty():
					return {"word": "", "error": "Take it out of %s first." % bag, "prompt": "", "from_red_figure": false}
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			return {"word": "", "error": "Target a foe or select an object first.", "prompt": "", "from_red_figure": false}
		"ally", "ally_or_self":
			if targets.selection_kind() == TargetState.KIND_SELF:
				return empty_res
			if targets.selection_is_ally():
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.selection_kind() == TargetState.KIND_NONE and ally_picked():
				return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": false}
			return empty_res
		"ally_only":
			if targets.selection_is_ally():
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.selection_kind() == TargetState.KIND_NONE and ally_picked():
				return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": false}
			if spell_name == "rescue":
				return empty_res
			return {"word": "", "error": "Select an ally first.", "prompt": "", "from_red_figure": false}
		"ally_or_object":
			if targets.selection_is_object():
				var bag: String = targets.selection_container()
				if not bag.is_empty():
					return {"word": "", "error": "Take it out of %s first." % bag, "prompt": "", "from_red_figure": false}
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.selection_kind() == TargetState.KIND_SELF:
				return empty_res
			if targets.selection_is_ally():
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.selection_kind() == TargetState.KIND_NONE and ally_picked():
				return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": false}
			return empty_res
		"object":
			if targets.selection_is_object():
				var bag: String = targets.selection_container()
				if not bag.is_empty():
					return {"word": "", "error": "Take it out of %s first." % bag, "prompt": "", "from_red_figure": false}
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.target_is_object():
				return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": false}
			var wanted: String = str(entry.get("prefer_tag", "object"))
			return {"word": "", "error": "Select a %s first." % wanted, "prompt": "", "from_red_figure": false}
		"object_or_figure":
			if spell_name == "divination":
				if targets.selection_kind() == TargetState.KIND_FIGURE:
					return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
				if targets.target_id() >= 0:
					return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": false}
				return {"word": "", "error": "Select a figure first.", "prompt": "", "from_red_figure": false}
			if targets.selection_is_object():
				var bag: String = targets.selection_container()
				if not bag.is_empty():
					return {"word": "", "error": "Take it out of %s first." % bag, "prompt": "", "from_red_figure": false}
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.selection_kind() == TargetState.KIND_FIGURE:
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if not targets.target_word().is_empty():
				return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": false}
			return {"word": "", "error": "Select an item or figure first.", "prompt": "", "from_red_figure": false}
		"door":
			if targets.target_is_door():
				return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.selection_is_door():
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			var door_w: String = _door_word()
			if not door_w.is_empty():
				return {"word": door_w, "error": "", "prompt": "", "from_red_figure": false}
			return {"word": "", "error": "Select a door first.", "prompt": "", "from_red_figure": false}
		"door_or_object":
			if targets.selection_is_door():
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.selection_is_object():
				var bag: String = targets.selection_container()
				if not bag.is_empty():
					return {"word": "", "error": "Take it out of %s first." % bag, "prompt": "", "from_red_figure": false}
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			if targets.target_is_door() or targets.target_is_object():
				return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": false}
			var door_w: String = _door_word()
			if not door_w.is_empty():
				return {"word": door_w, "error": "", "prompt": "", "from_red_figure": false}
			return {"word": "", "error": "Select a door or object first.", "prompt": "", "from_red_figure": false}
		"effort_or_dir":
			if spell_name == "search" and (targets.selection_is_door() or targets.selection_kind() == TargetState.KIND_ROOM_ITEM):
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			return empty_res
		"prompted":
			if bool(entry.get("bare_ok", false)):
				return empty_res
			if spell_name in ["track", "locate life", "summon"] and targets.selection_kind() == TargetState.KIND_FIGURE:
				return {"word": targets.selection_word(), "error": "", "prompt": "", "from_red_figure": false}
			return {"word": "", "error": "", "prompt": str(entry.get("prompt", spell_name + ":")), "from_red_figure": false}
		_:
			return {"word": targets.target_word(), "error": "", "prompt": "", "from_red_figure": targets.target_id() >= 0}

func aim_of(entry: Dictionary) -> String:
	return str(resolve_aim(entry).get("word", ""))

func ally_picked() -> bool:
	var id: int = targets.target_id()
	return ActionFacts.about(targets.chars, targets.group, id, opponent())["kind"] in ["ally", "follower", "self"] \
		or (targets.sides != null and targets.sides.with_us(targets.chars, targets.group, id, opponent()))

func effective_effort(entry: Dictionary) -> String:
	if not is_spell(entry):
		return ""
	var skill_name: String = str(entry.get("name", ""))
	var mode: String = str(effort_mode_of.call(skill_name)) if effort_mode_of.is_valid() else str(entry.get("effort_default", "none"))
	if mode == "none" or mode.is_empty():
		return ""
	if mode == "hud":
		var hud_eff: String = str(effort_source.call()) if effort_source.is_valid() else ""
		return hud_eff if hud_eff in CharModes.SPELL_EFFORTS else ""
	return mode if mode in CharModes.SPELL_EFFORTS else ""

func command_for(entry: Dictionary, aim: String) -> String:
	var verb: String = str(entry.get("command", ""))
	if verb.is_empty():
		if is_spell(entry):
			var eff: String = effective_effort(entry)
			verb = "cast %s '%s'" % [eff, str(entry["name"])] if not eff.is_empty() else "cast '%s'" % str(entry["name"])
		else:
			verb = str(entry["name"])
	return verb if aim.is_empty() else "%s %s" % [verb, aim]

func is_spell(entry: Dictionary) -> bool:
	if is_command(entry):
		return false
	var what: String = str((table.get(str(entry.get("name", "")), {}) as Dictionary).get("kind", ""))
	return what == "spell" if not what.is_empty() else kind == "spells"

func use(entry: Dictionary) -> void:
	if is_command(entry):
		use_command(entry)
		return
	if not send.is_valid() or not playing() or not busy().is_empty():
		return
	if not bool((table.get(str(entry.get("name", "")), {}) as Dictionary).get("usable", true)):
		var hud: Hud = hud_of()
		if hud != null:
			hud.notice().say("%s is passive: nothing to use" % str(entry["name"]).capitalize())
		if buttons.has(place_of(entry)):
			ActionNotice.flash(buttons[place_of(entry)])
		return
	var resolved: Dictionary = resolve_aim(entry)
	var err: String = str(resolved.get("error", ""))
	if not err.is_empty():
		var hud: Hud = hud_of()
		if hud != null:
			hud.notice().say(err)
		if buttons.has(place_of(entry)):
			ActionNotice.flash(buttons[place_of(entry)])
		return
	var ask_label: String = str(resolved.get("prompt", ""))
	if not ask_label.is_empty() and run_cell.is_valid():
		if model != null and not model.press(action_of(entry), about(entry)):
			return
		send_from(entry, func() -> void: run_cell.call(command_for(entry, "") + " $0", ask_label, {}))
		light(place_of(entry))
		used.emit(place_of(entry))
		refresh()
		return
	if targets != null and bool(resolved.get("from_red_figure", false)) and targets.aim_held():
		return
	if model != null and not model.press(action_of(entry), about(entry)):
		return
	if send_from(entry, send.bind(command_for(entry, str(resolved.get("word", ""))))):
		if known != null:
			known.note_used(str(entry["name"]))
		light(place_of(entry))
		used.emit(place_of(entry))
		refresh()

func send_from(entry: Dictionary, sender: Callable) -> bool:
	var press: CommandPress = CommandPress.during(sender, "skills")
	var button: Button = buttons.get(place_of(entry))
	if press.went and button != null:
		CommandButton.follow(button, press, CommandButton.Look.LIGHT)
	return press.went

static func is_command(entry: Dictionary) -> bool:
	return bool(entry.get("custom", false))

func use_command(entry: Dictionary) -> void:
	var line: String = str(entry.get("command", ""))
	if line.is_empty():
		return
	if run_cell.is_valid():
		send_from(entry, func() -> void: run_cell.call(line, str(entry.get("ask", "")), entry.get("values", {})))
	elif run.is_valid():
		send_from(entry, run.bind(line))
	elif send.is_valid() and playing():
		send_from(entry, send.bind(line))
	else:
		return
	light(place_of(entry))
	refresh()

func bind_skills(source: KnownSkills) -> void:
	if known != null and known.changed.is_connected(rebuild):
		known.changed.disconnect(rebuild)
	known = source
	if known == null:
		return
	known.changed.connect(rebuild)
	if add == null:
		add = Button.new()
		HudStyle.soft_button(add, ADD_WORD)
		add.name = "Add"
		add.custom_minimum_size = Vector2(0.0, PILL_HEIGHT)
		add.size_flags_vertical = Control.SIZE_SHRINK_END
		add.modulate.a = ADD_ALPHA
		add.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
		add.pressed.connect(func() -> void: open_menu(entries.size()))
		KeyHints.set_hint(add, ADD_NOTE % one())
		add_child(add)
		menu = PopupMenu.new()
		menu.name = "SlotMenu"
		menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		menu.id_pressed.connect(choose)
		add_child(menu)
	rebuild()

func open_profile(with: ProfileStore, chosen: Dictionary) -> void:
	store = with
	profile = chosen
	rebuild()

func one() -> String:
	return "spell" if kind == "spells" else "skill"

func filled_by_table() -> bool:
	return kind != EXTRAS

func character() -> String:
	var named: String = ProfileStore.tidy_name(targets.vitals.character) if targets != null and targets.vitals != null else ""
	var slug: String = str(profile.get("slug", ""))
	if not named.is_empty() or slug != _kept_slug:
		_kept_name = named
		_kept_slug = slug
	return _kept_name

func record(create: bool) -> Dictionary:
	var kept: bool = profile.has("slug")
	var all: Variant = profile.get(SLOTS_FIELD) if kept else _unkept
	if not all is Dictionary:
		if not create:
			return {}
		all = {}
		if kept:
			ProfileStore.put_field(profile, SLOTS_FIELD, all)
	var mine: Variant = (all as Dictionary).get(character())
	if not mine is Dictionary:
		if not create:
			return {}
		mine = {}
		(all as Dictionary)[character()] = mine
	return mine

func choice() -> Variant:
	var names: Variant = record(false).get(kind)
	return names if names is Array else null

func save_record() -> void:
	if profile.has("slug") and store != null:
		store.set_field_now(profile, SLOTS_FIELD, ProfileStore.get_field(profile, SLOTS_FIELD, {}))

func set_choice(names: Array) -> void:
	record(true)[kind] = trimmed(names.duplicate(true))
	save_record()
	rebuild()

func extra(key: String, fallback: Variant = null) -> Variant:
	return record(false).get(key, fallback)

func set_extra(key: String, value: Variant) -> void:
	record(true)[key] = value
	save_record()

func is_kind(skill: String) -> bool:
	var what: String = str((table.get(skill, {}) as Dictionary).get("kind", ""))
	if what.is_empty() and known != null and known.rows.has(skill):
		what = str((known.rows[skill] as Dictionary).get("kind", ""))
		if what.is_empty():
			what = "spell" if known.mana(skill) >= 0.0 else "skill"
	return what == one()

func usable_known() -> PackedStringArray:
	var found: PackedStringArray = []
	if known == null:
		return found
	for skill: String in known.rows:
		if is_kind(skill) and bool((table.get(skill, {}) as Dictionary).get("usable", true)):
			found.append(skill)
	return found

func default_names() -> Array:
	var can: PackedStringArray = usable_known()
	var found: Array = []
	var passed: Array = []
	for step: Variant in defaults:
		if not step is Dictionary:
			continue
		var take: int = int((step as Dictionary).get("take", places))
		for skill: Variant in (step as Dictionary).get("names", []):
			if not str(skill) in can or str(skill) in found:
				continue
			if take > 0 and found.size() < places:
				found.append(str(skill))
				take -= 1
			else:
				passed.append(str(skill))
	for skill: String in can:
		var info: Dictionary = table.get(skill, {})
		if not skill in passed and bool(info.get("usable", false)) and bool(info.get("fight", false)):
			passed.append(skill)
	for skill: String in passed:
		if found.size() < places and not skill in found:
			found.append(skill)
	return with_default_slots(found)

func entry_of(skill: String) -> Dictionary:
	var info: Dictionary = table.get(skill, {})
	var aim: String = str(info.get("aim", info.get("target", "none")))
	var entry: Dictionary = {"name": skill, "target": aim not in ["none", "self", "area"], "aim": aim}
	for field: String in ["short", "command", "prompt", "prefer_tag", "effort_default"]:
		if not str(info.get(field, "")).is_empty():
			entry[field] = str(info[field])
	if bool(info.get("bare_ok", false)):
		entry["bare_ok"] = true
	if known != null and known.rows.has(skill):
		if not known.knowledge(skill).is_empty():
			entry["knowledge"] = known.knowledge(skill) + (IMPROVED_NOTE if known.improved_since(skill) else "")
		if known.mana(skill) >= 0.0:
			entry["mana"] = known.mana(skill)
	return entry

func entry_of_item(item: Variant) -> Dictionary:
	if item is Dictionary:
		var label: String = str((item as Dictionary).get("label", "")).strip_edges()
		var command: String = str((item as Dictionary).get("command", "")).strip_edges()
		if command.is_empty():
			return {}
		if label.is_empty():
			label = command_label(command)
		var entry: Dictionary = {"name": label, "custom": true, "command": command, "short": label, "target": false, "aim": "none"}
		if not str((item as Dictionary).get("icon", "")).is_empty():
			entry["icon"] = str((item as Dictionary)["icon"])
		if not str((item as Dictionary).get("ask", "")).strip_edges().is_empty():
			entry["ask"] = str((item as Dictionary)["ask"]).strip_edges()
		var values: Dictionary = (item as Dictionary).get("values", {})
		if not values.is_empty():
			entry["values"] = values
		return entry
	return entry_of(str(item)) if not str(item).is_empty() else {}

static func saved_of(entry: Dictionary) -> Variant:
	if not is_command(entry):
		return str(entry["name"])
	var item: Dictionary = {"label": str(entry["name"]), "command": str(entry["command"])}
	if not str(entry.get("icon", "")).is_empty():
		item["icon"] = str(entry["icon"])
	if not str(entry.get("ask", "")).is_empty():
		item["ask"] = str(entry["ask"])
	return item

func saved_items() -> Array:
	var items: Array = []
	var end: int = end_place()
	for place: int in _under:
		end = maxi(end, place + 1)
	items.resize(end)
	items.fill("")
	for entry: Dictionary in entries:
		items[place_of(entry)] = saved_of(entry)
	for place: int in _under:
		items[place] = _under[place]
	return items

static func trimmed(names: Array) -> Array:
	var kept: Array = names.duplicate()
	while not kept.is_empty() and kept[-1] is String and str(kept[-1]).is_empty():
		kept.pop_back()
	return kept

static func command_label(command: String) -> String:
	var words: PackedStringArray = command.strip_edges().trim_prefix("#").split(" ", false)
	return "" if words.is_empty() else (words[0] if words[0].length() <= WHOLE_LETTERS else words[0].left(CUT_LETTERS)).capitalize()

func unique_label(label: String, place: int) -> String:
	var names: Array = saved_items()
	var taken: PackedStringArray = []
	for at: int in range(names.size()):
		if at != place:
			taken.append(str(entry_of_item(names[at]).get("name", "")))
	var found: String = label
	var number: int = 2
	while found in taken:
		found = "%s %d" % [label, number]
		number += 1
	return found

func exchange(place: int, item: Variant) -> void:
	if not cells or place < 0 or place >= places:
		return
	var who: String = character()
	var mine: Dictionary = exchanged.get(who, {})
	if mine.has(place) and JSON.stringify(mine[place]) == JSON.stringify(item):
		return
	if item is String and not str(item).is_empty():
		for entry: Dictionary in entries:
			if is_command(entry) or str(entry["name"]) != str(item):
				continue
			var was: int = place_of(entry)
			if was == place:
				return
			var saved: Array = saved_items()
			mine[was] = mine[place] if mine.has(place) else saved[place] if place < saved.size() else ""
			break
	mine[place] = item
	exchanged[who] = mine
	rebuild()

func is_exchanged(place: int) -> bool:
	return _under.has(place)

func forget_exchange(place: int, skill: String = "") -> bool:
	var mine: Dictionary = exchanged.get(character(), {})
	var forgot: bool = mine.erase(place)
	for at: int in mine.keys():
		if not skill.is_empty() and mine[at] is String and str(mine[at]) == skill:
			forgot = mine.erase(at) or forgot
	return forgot

func lay_exchanged(names: Array) -> Dictionary:
	var laid: Dictionary = (exchanged.get(character(), {}) as Dictionary).duplicate()
	while true:
		var under: Dictionary = {}
		var shown: Array = names.duplicate()
		for place: int in laid:
			while shown.size() <= place:
				shown.append("")
			under[place] = shown[place]
			shown[place] = laid[place]
		var twice: int = -1
		for place: int in laid:
			if laid[place] is String and not str(laid[place]).is_empty() and shown.count(laid[place]) > 1:
				twice = place
		if twice < 0:
			names.assign(shown)
			return under
		laid.erase(twice)
	return {}

func load_kept(list: Array) -> void:
	var ringing: Dictionary = ring
	var ringed: Dictionary = entry_at(int(ring.get("place", -1)))
	var lights: Array = []
	for place: int in _lit:
		lights.append([entry_at(place), _lit[place]])
	load_entries(list)
	var rung: int = place_again(ringed)
	if rung >= 0:
		ring = ringing
		ring["place"] = rung
	for pair: Array in lights:
		var shining: int = place_again(pair[0])
		if shining >= 0:
			_lit[shining] = pair[1]

func place_again(was: Dictionary) -> int:
	if was.is_empty():
		return -1
	var at: int = place_of(was)
	var found: int = -1
	for entry: Dictionary in entries:
		if str(entry["name"]) == str(was["name"]) and is_command(entry) == is_command(was) and (found < 0 or place_of(entry) == at):
			found = place_of(entry)
	return found

func rebuild() -> void:
	if known == null and not cells:
		return
	_shown_for = character()
	var chosen: Variant = choice()
	var names: Array = []
	if chosen is Array:
		names = chosen
	elif known != null and known.known and filled_by_table():
		names = default_names()
		if not character().is_empty():
			set_choice(names)
			return
	elif cells:
		names = starter_names()
	var list: Array = []
	var cut: Array = names.slice(0, places)
	var under: Dictionary = lay_exchanged(cut) if cells else {}
	for index: int in range(cut.size()):
		var entry: Dictionary = entry_of_item(cut[index])
		if not entry.is_empty():
			entry["place"] = index if cells else list.size()
			if under.has(index):
				entry["session"] = true
			list.append(entry)
	if JSON.stringify(list) != JSON.stringify(entries):
		load_kept(list)
	else:
		_asked = ""
		place_add()
	_under = under

func offered() -> PackedStringArray:
	var found: PackedStringArray = []
	var held: PackedStringArray = []
	for entry: Dictionary in entries:
		if not is_command(entry):
			held.append(str(entry["name"]))
	for skill: String in usable_known():
		if not skill in held:
			found.append(skill)
	return found

func place_add() -> void:
	if add == null:
		return
	add.visible = not cells and known != null and known.known and entries.size() < places and not offered().is_empty()
	move_child(add, 0 if kind == "skills" else get_child_count() - 1)
	touched()

func on_button_input(event: InputEvent, place: int) -> void:
	var press := event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_RIGHT:
		if cells:
			open_slot(place)
		else:
			open_menu(place)

func open_menu(place: int) -> void:
	if menu == null or known == null:
		return
	menu_place = place
	menu_names = offered()
	menu.clear()
	for index: int in range(menu_names.size()):
		var how: String = known.knowledge(menu_names[index])
		if not how.is_empty() and known.improved_since(menu_names[index]):
			how += IMPROVED_NOTE
		var written: String = menu_names[index].left(1).to_upper() + menu_names[index].substr(1)
		menu.add_item(written if how.is_empty() else "%s · %s" % [written, how], index)
	if place < entries.size():
		if not menu_names.is_empty():
			menu.add_separator()
		menu.add_item(EMPTY_WORDS, EMPTY_ID)
	if menu.item_count > 0:
		menu.add_separator()
	menu.add_item(REFRESH_WORDS, REFRESH_ID)
	menu.set_item_disabled(menu.get_item_index(REFRESH_ID), known.outstanding())
	if not is_inside_tree():
		return
	var over: Control = buttons[place_of(entries[place])] if place < entries.size() else (empties[0] if cells and not empties.is_empty() else add)
	var top: Vector2 = over.get_global_rect().position
	var scale: float = 1.0
	if not menu.is_embedded():
		scale = get_viewport().get_final_transform().get_scale().y
		top = get_viewport().get_final_transform() * top + Vector2(get_window().position)
	var room: float = maxf((over.get_global_rect().position.y - MENU_MARGIN - 4.0) * scale, 60.0)
	menu.max_size = Vector2i(16384, int(room))
	menu.reset_size()
	var height: float = minf(float(menu.get_contents_minimum_size().y), room)
	menu.popup(Rect2i(Vector2i(top - Vector2(0.0, height + 4.0 * scale)), Vector2i.ZERO))

func menu_words() -> PackedStringArray:
	var found: PackedStringArray = []
	for index: int in range(menu.item_count if menu != null else 0):
		if not menu.is_item_separator(index):
			found.append(menu.get_item_text(index))
	return found

func choose(id: int) -> void:
	if id == REFRESH_ID:
		if known != null:
			known.request()
		return
	var names: Array = saved_items()
	if id == EMPTY_ID:
		if menu_place >= 0 and menu_place < names.size():
			names.remove_at(menu_place)
	elif id >= 0 and id < menu_names.size():
		if menu_place >= 0 and menu_place < names.size():
			names[menu_place] = menu_names[id]
		elif names.size() < places:
			names.append(menu_names[id])
	set_choice(names)

var edit_slot: Callable = Callable()
var first_slot: int = 1

func can_drag_cell() -> bool:
	if not cells:
		return false
	if not drag_allowed.is_valid():
		return true
	var allowed: Variant = drag_allowed.call()
	return allowed is bool and bool(allowed)

func cell_rect(place: int) -> Rect2:
	if buttons.has(place) and is_instance_valid(buttons[place]):
		return buttons[place].get_global_rect()
	for empty: Button in empties:
		if is_instance_valid(empty):
			var at_place: Variant = empty.get_meta(&"place", -1)
			if at_place is int and int(at_place) == place:
				return empty.get_global_rect()
	return Rect2()

func usable_skill(skill: String) -> bool:
	return TypedRead.flag(TypedRead.dict(table, skill), "usable", true)

func usable_table_names() -> PackedStringArray:
	var out: PackedStringArray = []
	var names_all: Array = table.keys()
	names_all.sort()
	for skill: Variant in names_all:
		var named: String = str(skill)
		if usable_skill(named):
			out.append(named)
	return out

func open_slot(place: int) -> void:
	if not cells:
		open_menu(place)
		return
	if edit_slot.is_valid():
		edit_slot.call(first_slot + place)

func put(place: int, entry_name: String) -> void:
	var forgot: bool = forget_exchange(place, entry_name)
	var names: Array = saved_items()
	if entry_name.is_empty():
		if place >= 0 and place < names.size():
			if cells:
				names[place] = ""
			else:
				names.remove_at(place)
		set_choice(names)
		return
	var was: int = names.find(entry_name)
	var at: int = target_place(place, names)
	if at < 0:
		return
	if was >= 0:
		if was == at:
			if forgot:
				rebuild()
			return
		while names.size() <= at:
			names.append("")
		var other: Variant = names[at]
		names[at] = names[was]
		names[was] = other
	else:
		while names.size() <= at:
			names.append("")
		names[at] = entry_name
	set_choice(names)

func target_place(place: int, names: Array) -> int:
	if cells:
		return place if place >= 0 and place < places else -1
	if place >= 0 and place < names.size():
		return place
	return names.size() if names.size() < places else -1

func put_command(place: int, label: String, command: String, icon: String = "", ask: String = "") -> bool:
	if command.strip_edges().is_empty():
		return false
	var names: Array = saved_items()
	var at: int = target_place(place, names)
	if at < 0 or at >= places:
		return false
	forget_exchange(at)
	var item: Dictionary = {"label": unique_label(label.strip_edges() if not label.strip_edges().is_empty() else command_label(command), at),
		"command": command.strip_edges()}
	if not icon.is_empty():
		item["icon"] = icon
	if not ask.strip_edges().is_empty():
		item["ask"] = ask.strip_edges()
	while names.size() <= at:
		names.append("")
	names[at] = item
	set_choice(names)
	return true

func hud_of() -> Hud:
	var at: Node = get_parent()
	while at != null and not at is Hud:
		at = at.get_parent()
	return at as Hud

