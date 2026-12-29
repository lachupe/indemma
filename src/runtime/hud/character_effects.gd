class_name CharacterEffects
extends Control

const ICON_SIZE: float = HudStyle.HIT
const ICON_DRAWN: float = 20.0
const ICON_GAP: float = 0.0
var max_rows: int = 1
var _icon_rows: int = 1

var source: EffectsStrip
var icons: HudIcons
var cells: Dictionary = {}
var more := Button.new()
var left_out: PackedStringArray = []
var _elapsed: float = 0.0

class Strike extends Control:
	var on: bool = false

	func _init() -> void:
		name = "Strike"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var button := get_parent() as Button
		if not on or button == null:
			return
		draw_line(Vector2(3.0, size.y - 3.0), Vector2(size.x - 3.0, 3.0), button.get_theme_color("icon_normal_color"), 1.5, true)

func _init() -> void:
	name = "CharacterEffects"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	more.name = "More"
	more.flat = true
	more.visible = false
	more.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	more.theme_type_variation = UiTheme.BUTTON_VARIATION
	HudStyle.keep_keys_away(more)
	more.pressed.connect(list_all)
	add_child(more)

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.character_effects")
	process_frame_work(delta)
	FrameBudget.end(&"hud.character_effects")

func process_frame_work(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.1:
		_elapsed = 0.0
		refresh()

func icon_height(width: float) -> float:
	var columns: int = maxi(1, int((width + ICON_GAP) / (ICON_SIZE + ICON_GAP)))
	var count: int = source.places.size() + source.troubles.size() if source != null else 0
	var rows: int = clampi(ceili(float(count) / columns), 1, maxi(max_rows, 1))
	return rows * (ICON_SIZE + ICON_GAP) - ICON_GAP

func capacity(count: int, columns: int) -> int:
	var room: int = columns * maxi(max_rows, 1)
	return count if count <= room else maxi(room - 1, 0)

func refresh() -> void:
	visible = source != null and source.visible
	if source == null:
		return
	var placed: Array[Button] = []
	var names: Array = source.places.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return source.order_of(a) < source.order_of(b) if source.order_of(a) != source.order_of(b) else a < b)
	var columns: int = maxi(1, int((size.x + ICON_GAP) / (ICON_SIZE + ICON_GAP)))
	var everything: Array = []
	for effect: String in names:
		if source.affects != null and source.affects.places.state_of(effect) == MessagePlaces.STATUS:
			continue
		everything.append([effect, false])
	var shown: int = capacity(everything.size(), columns)
	left_out.clear()
	var index: int = 0
	for pair: Array in everything:
		var key: String = pair[0]
		var harmful: bool = pair[1]
		if index >= shown:
			left_out.append(key)
			continue
		var button: Button = cell_for(key, harmful)
		if harmful:
			for trouble: Dictionary in source.troubles:
				if str(trouble["key"]) == key:
					KeyHints.set_hint(button, str(trouble["hint"]))
					HudStyle.game_info(button, str(trouble.get("tooltip", str(trouble["word"]))))
		else:
			button.disabled = source.waiting(key) or not source.can_cast(key)
			button.modulate = ModeLetters.waiting_fade(source.waiting(key))
			var hint: String = source.hint_of(key)
			var remaining: String = source.countdown_words(key)
			KeyHints.set_hint(button, hint if remaining.is_empty() else hint + " · " + remaining)
			HudStyle.game_info(button, source.affects.tooltip_of(key) if source.affects != null else key.capitalize())
			var strike: Strike = button.get_node("Strike")
			strike.on = source.state_of(key) == "faded"
			strike.queue_redraw()
		place_icon(button, key, index, columns, harmful)
		placed.append(button)
		index += 1
	for cell: Button in cells.values():
		if not cell in placed:
			cell.visible = false
	more.visible = not left_out.is_empty()
	if more.visible:
		more.text = "+%d" % left_out.size()
		more.size = more.get_combined_minimum_size()
		more.position = Vector2((index % columns) * (ICON_SIZE + ICON_GAP), (index / columns) * (ICON_SIZE + ICON_GAP)
			+ (ICON_SIZE - more.size.y) * 0.5)
	var rows: int = maxi(1, ceili(float(index + (1 if more.visible else 0)) / columns))
	if rows != _icon_rows:
		_icon_rows = rows
		minimum_size_changed.emit()

func list_all() -> void:
	var menu := PopupMenu.new()
	menu.name = "EffectsList"
	for index: int in range(left_out.size()):
		var key: String = left_out[index]
		var remaining: String = source.countdown_words(key)
		menu.add_item(key.capitalize() if remaining.is_empty() else key.capitalize() + " · " + remaining, index)
	menu.id_pressed.connect(func(id: int) -> void:
		var key: String = left_out[id] if id < left_out.size() else ""
		if source != null and source.places.has(key):
			source.press(key)
			source.refresh())
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	menu.popup(Rect2i(Vector2i(get_global_rect().position + more.position + Vector2(0.0, more.size.y)), Vector2i.ZERO))

func cell_for(key: String, harmful: bool) -> Button:
	var id: String = ("bad:" if harmful else "good:") + key
	if cells.has(id):
		return cells[id]
	var button := Button.new()
	HudStyle.keep_keys_away(button)
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	if not harmful:
		button.pressed.connect(func() -> void:
			source.press(key)
			source.refresh()
			refresh())
		button.add_child(Strike.new())
	button.add_child(StateMark.new())
	add_child(button)
	cells[id] = button
	return button

func place_icon(button: Button, key: String, index: int, columns: int, harmful: bool) -> void:
	if not button.has_meta(&"effect_icon"):
		button.set_meta(&"effect_icon", true)
		button.icon = icons.effect_picture(key, "effect" if harmful else "spell") if icons != null else null
		button.text = "" if button.icon != null else EffectsStrip.Mark.letters_of(source.word_of(key))
		button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		button.clip_text = true
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width", int(ICON_DRAWN) - 2)
		var ground := StyleBoxFlat.new()
		ground.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		ground.set_content_margin_all(1.0 + (ICON_SIZE - ICON_DRAWN) * 0.5)
		for state: String in ["normal", "disabled", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, ground)
	button.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	button.position = Vector2(index % columns, index / columns) * (ICON_SIZE + ICON_GAP)
	button.size = Vector2(ICON_SIZE, ICON_SIZE)
	button.visible = true
	var mark: StateMark = button.get_node("StateMark")
	mark.state = "trouble" if harmful else ("waiting" if source.waiting(key) else source.state_of(key))
	mark.timer = source.countdown(key) if mark.state in ["bright", "on"] else {}
	mark.queue_redraw()
	var dim: float = 1.0 if harmful or mark.state in ["bright", "on"] else 0.55
	for state: String in ["icon_normal_color", "icon_disabled_color", "icon_hover_color", "icon_pressed_color"]:
		button.add_theme_color_override(state, HudStyle.fade(dim))

class StateMark extends Control:
	var state: String = ""
	var timer: Dictionary = {}

	func _init() -> void:
		name = "StateMark"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)
		HudStyle.on_theme(self, queue_redraw)

	func _draw() -> void:
		var low: float = size.y - 1.0
		match state:
			"bright", "on":
				var colour: Color = HudStyle.ink(self, &"effect_gained")
				if timer.is_empty():
					draw_line(Vector2(3.0, low), Vector2(size.x - 3.0, low), colour if state == "bright" else Color(colour, 0.7), 2.0)
					return
				var radius: float = minf(size.x, size.y) * 0.5 - 1.5
				var reach: float = TAU * clampf(timer.left, 0.0, 1.0)
				var start: float = -TAU * 0.25
				draw_arc(size * 0.5, radius, start, start + TAU, 40, Color(colour, 0.2), 1.5, true)
				if timer.seconds_left <= 0.0:
					draw_circle(Vector2(size.x - 4.0, low - 3.0), 2.5, HudStyle.ink(self, &"warning"), true, -1.0, true)
					return
				if timer.seconds_left <= 30.0:
					colour = HudStyle.ink(self, &"warning")
				if timer.measured:
					draw_arc(size * 0.5, radius, start, start + reach, 40, colour, 2.0, true)
				else:
					for dash: int in range(ceili(reach * 16.0 / TAU)):
						var angle: float = start + dash * TAU / 16.0
						draw_arc(size * 0.5, radius, angle, minf(angle + TAU / 32.0, start + reach), 4, colour, 1.5, true)
			"waiting":
				var x: float = 3.0
				while x < size.x - 3.0:
					draw_line(Vector2(x, low), Vector2(minf(x + 2.0, size.x - 3.0), low), HudStyle.ink(self, &"partial"), 2.0)
					x += 4.0
			"trouble":
				var ring := StyleBoxFlat.new()
				ring.bg_color = Color(0.0, 0.0, 0.0, 0.0)
				ring.border_color = HudStyle.ink(self, &"effect_lost")
				ring.border_width_bottom = 2
				ring.border_width_top = 1
				ring.border_width_left = 1
				ring.border_width_right = 1
				ring.set_corner_radius_all(4)
				draw_style_box(ring, Rect2(Vector2.ZERO, size))
