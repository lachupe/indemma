class_name EdgeMenu
extends HBoxContainer

const GAME: String = "Game"
const WORLD_ORDER: int = 70
const SIDE: float = 14.0

var registry := MenuRegistry.new()
var windows := WindowRegistry.new()
var bindings: InputBindings = null
var menu_button := GearButton.new()
var search_button := GlyphButton.new()
var grid_button := GlyphButton.new()
var report_button := GlyphButton.new()
const REPORT_TIP: String = "Report a map problem here (same as #createticket)"
const MENU_TIP: String = "Game menu"
const SEARCH_TIP: String = "Find a room"
const GRID_TIP: String = "Room grid"

signal popup_key(event: InputEvent, popup: PopupMenu)
signal search_pressed
signal report_pressed

var _menus: Dictionary[String, PopupMenu] = {}
var _popups: Dictionary[String, PopupMenu] = {}
var _items: Dictionary[String, Array] = {}
var _providers: Dictionary[String, MenuRegistry.Entry] = {}
var _dirty: bool = true

func _init() -> void:
	name = "EdgeMenu"
	registry.changed.connect(mark_dirty)
	registry.developer_changed.connect(func(_on: bool) -> void: mark_dirty())
	registry.offline_changed.connect(func(_on: bool) -> void: mark_dirty())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 1)
	alignment = BoxContainer.ALIGNMENT_END
	report_button.name = "ReportButton"
	report_button.glyph = &"flag"
	report_button.tooltip_text = REPORT_TIP
	report_button.pressed.connect(func() -> void: report_pressed.emit())
	add_child(report_button)
	grid_button.name = "GridButton"
	grid_button.glyph = &"grid"
	grid_button.tooltip_text = GRID_TIP
	grid_button.pressed.connect(press_grid)
	add_child(grid_button)
	search_button.name = "SearchButton"
	search_button.glyph = &"search"
	search_button.tooltip_text = SEARCH_TIP
	search_button.pressed.connect(func() -> void: search_pressed.emit())
	add_child(search_button)
	menu_button.name = "GameMenuButton"
	menu_button.tooltip_text = MENU_TIP
	menu_button.pressed.connect(open_game_menu)
	add_child(menu_button)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		registry.clear()
		windows.clear()

func mark_dirty() -> void:
	_dirty = true

func ensure_built() -> void:
	if _dirty:
		rebuild()

func rebuild() -> void:
	_dirty = false
	_popups.clear()
	_items.clear()
	_providers.clear()
	var titles: Array[String] = registry.menus()
	var world_shown: bool = registry.offline and MenuRegistry.WORLD in titles
	if world_shown and not GAME in titles:
		titles.push_front(GAME)
	for title: String in titles:
		if title == MenuRegistry.WORLD:
			continue
		if not _menus.has(title):
			var popup := PopupMenu.new()
			popup.name = title.replace(" ", "") + "Menu"
			wire(popup, title)
			add_child(popup)
			_menus[title] = popup
		fill(_menus[title], title, world_shown and title == GAME)

func wire(popup: PopupMenu, path: String) -> void:
	popup.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	popup.add_theme_font_size_override("font_separator_size", HudStyle.SMALL_SIZE)
	popup.id_pressed.connect(func(id: int) -> void: press(path, id))
	popup.about_to_popup.connect(func() -> void: refresh(path))
	popup.window_input.connect(func(event: InputEvent) -> void: popup_key.emit(event, popup))

func fill(popup: PopupMenu, path: String, attach_world: bool = false) -> void:
	popup.clear(true)
	_popups[path] = popup
	var held: Array = []
	var world_pending: bool = attach_world
	for entry: MenuRegistry.Entry in registry.entries(path):
		if world_pending and entry.order >= WORLD_ORDER:
			_append_world(popup, held)
			world_pending = false
		var id: int = held.size()
		held.append(entry)
		match entry.kind:
			MenuRegistry.Kind.SEPARATOR:
				popup.add_separator(entry.label, id)
			MenuRegistry.Kind.CHECK:
				popup.add_check_item(entry.label, id)
				show_key(popup, entry)
			MenuRegistry.Kind.RADIO:
				popup.add_radio_check_item(entry.label, id)
				show_key(popup, entry)
			MenuRegistry.Kind.SUBMENU, MenuRegistry.Kind.PROVIDER:
				var sub := PopupMenu.new()
				wire(sub, entry.child_path())
				popup.add_submenu_node_item(entry.label, sub, id)
				if entry.kind == MenuRegistry.Kind.SUBMENU:
					fill(sub, entry.child_path())
				else:
					_popups[entry.child_path()] = sub
					_providers[entry.child_path()] = entry
					fill_provider(sub, entry)
			_:
				popup.add_item(entry.label, id)
				show_key(popup, entry)
	if world_pending:
		_append_world(popup, held)
	_items[path] = held

func _append_world(popup: PopupMenu, held: Array) -> void:
	if not held.is_empty():
		var after_separator: bool = false
		if held[held.size() - 1] is MenuRegistry.Entry:
			var previous: MenuRegistry.Entry = held[held.size() - 1]
			after_separator = previous.kind == MenuRegistry.Kind.SEPARATOR
		if not after_separator:
			popup.add_separator("", held.size())
			held.append(Callable())
	var world := PopupMenu.new()
	world.name = MenuRegistry.WORLD + "Menu"
	wire(world, MenuRegistry.WORLD)
	popup.add_submenu_node_item(MenuRegistry.WORLD, world, held.size())
	held.append(Callable())
	fill(world, MenuRegistry.WORLD)

func show_key(popup: PopupMenu, entry: MenuRegistry.Entry) -> void:
	if bindings == null or entry.key.is_empty():
		return
	var chords: Array[InputBindings.Chord] = bindings.chords_of(entry.key)
	if chords.is_empty():
		return
	var shown := Shortcut.new()
	shown.events = [chords[0].event()]
	var at: int = popup.item_count - 1
	popup.set_item_shortcut(at, shown, false)
	popup.set_item_shortcut_disabled(at, true)

static func key_shown(popup: PopupMenu, index: int) -> String:
	var shown: Shortcut = popup.get_item_shortcut(index)
	return shown.get_as_text() if shown != null and shown.has_valid_event() else ""

func fill_provider(popup: PopupMenu, entry: MenuRegistry.Entry) -> void:
	popup.clear()
	var held: Array = []
	var listed: Array = entry.provider.call() if entry.provider.is_valid() else []
	for pair: Array in listed:
		popup.add_item(str(pair[0]), held.size())
		held.append(pair[1])
	_items[entry.child_path()] = held

func text_of(entry: MenuRegistry.Entry) -> String:
	var hint: String = bindings.hint(entry.key) if bindings != null and not entry.key.is_empty() else ""
	return entry.label + ("   [" + hint + "]" if not hint.is_empty() else "")

func popup_of(path: String) -> PopupMenu:
	ensure_built()
	if _providers.has(path):
		fill_provider(_popups[path], _providers[path])
	return _popups.get(path)

func text_for(id: StringName) -> String:
	var entry: MenuRegistry.Entry = registry.find(id)
	return text_of(entry) if entry != null else ""

func popups() -> Array[PopupMenu]:
	ensure_built()
	var found: Array[PopupMenu] = []
	found.assign(_popups.values())
	return found

func hide_popups() -> void:
	for popup: PopupMenu in _popups.values():
		if popup.visible:
			popup.hide()

func open_game_menu() -> void:
	var popup: PopupMenu = popup_of(GAME)
	if popup == null or not is_inside_tree():
		return
	if popup.visible:
		popup.hide()
		return
	popup.reset_size()
	var corner: Rect2 = menu_button.get_global_rect()
	var at := Vector2(corner.end.x - float(popup.size.x), corner.end.y + 2.0)
	popup.popup(Rect2i(Vector2i(at.max(Vector2.ZERO)), Vector2i.ZERO))

func press(path: String, id: int) -> void:
	var held: Array = _items.get(path, [])
	if id < 0 or id >= held.size():
		return
	var action: Callable
	if held[id] is MenuRegistry.Entry:
		var entry: MenuRegistry.Entry = held[id]
		if not entry.is_enabled():
			return
		action = entry.action
	else:
		action = held[id]
	if action.is_valid():
		action.call()

func refresh(path: String) -> void:
	var popup: PopupMenu = _popups.get(path)
	if popup == null:
		return
	var held: Array = _items.get(path, [])
	for id: int in range(held.size()):
		if not held[id] is MenuRegistry.Entry:
			continue
		var entry: MenuRegistry.Entry = held[id]
		var index: int = popup.get_item_index(id)
		if index < 0:
			continue
		match entry.kind:
			MenuRegistry.Kind.CHECK, MenuRegistry.Kind.RADIO:
				popup.set_item_checked(index, entry.is_ticked())
				popup.set_item_disabled(index, not entry.is_enabled())
			MenuRegistry.Kind.ITEM, MenuRegistry.Kind.SUBMENU:
				popup.set_item_disabled(index, not entry.is_enabled())
			MenuRegistry.Kind.PROVIDER:
				var sub: PopupMenu = _popups.get(entry.child_path())
				if sub != null:
					fill_provider(sub, entry)
					popup.set_item_disabled(index, sub.item_count == 0 or not entry.is_enabled())

func any_popup_open() -> bool:
	for popup: PopupMenu in _popups.values():
		if popup.visible:
			return true
	return false

const GRID_ENTRY: StringName = &"view.grid"
var grid_soft: Callable = Callable()

func press_grid() -> void:
	var entry: MenuRegistry.Entry = registry.find(GRID_ENTRY)
	if entry != null and entry.action.is_valid() and entry.is_enabled():
		entry.action.call()

func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.edge_menu")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.edge_menu")

func process_frame_work(_delta: float) -> void:
	var grid: MenuRegistry.Entry = registry.find(GRID_ENTRY)
	var on: bool = grid != null and grid.is_ticked()
	var soft: bool = on and grid_soft.is_valid() and bool(grid_soft.call())
	if on != grid_button.on or soft != grid_button.soft:
		grid_button.on = on
		grid_button.soft = soft
		grid_button.queue_redraw()
	if _dirty and not any_popup_open():
		rebuild()

class GlyphButton extends Button:
	var glyph: StringName = &"grid"
	var on: bool = false
	var soft: bool = false
	var fill: float = 1.0

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = Vector2(HudStyle.HIT, HudStyle.HIT)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)

	func _draw() -> void:
		var colour: Color = HudStyle.ink(null, &"accent") if is_hovered() or on else Color(HudStyle.ink(null, &"text_dim"), 0.85)
		var centre: Vector2 = size * 0.5
		var half: float = SIDE * 0.5
		if glyph == &"grid":
			if on:
				draw_rect(Rect2(centre - Vector2(half, half), Vector2(half, half) * 2.0), Color(colour, 0.08 if soft else 0.18))
				if soft and not is_hovered():
					colour = Color(colour, 0.6)
			for step: float in [-0.33, 0.33]:
				draw_line(centre + Vector2(step * half * 2.0, -half * 0.8), centre + Vector2(step * half * 2.0, half * 0.8), colour, 1.6, true)
				draw_line(centre + Vector2(-half * 0.8, step * half * 2.0), centre + Vector2(half * 0.8, step * half * 2.0), colour, 1.6, true)
			return
		if glyph == &"flag":
			var foot: Vector2 = centre + Vector2(-half * 0.55, half * 0.9)
			var head: Vector2 = centre + Vector2(-half * 0.55, -half * 0.9)
			draw_line(foot, head, colour, 1.6, true)
			var cloth: PackedVector2Array = [head, head + Vector2(half * 1.3, half * 0.35), head + Vector2(0.0, half * 0.8)]
			draw_colored_polygon(cloth, Color(colour, 0.55))
			draw_polyline(cloth + PackedVector2Array([head]), colour, 1.4, true)
			return
		if glyph == &"speaker" or glyph == &"volume":
			draw_speaker(centre, half, colour)
			if glyph == &"speaker" and on:
				draw_line(centre + Vector2(-half * 0.9, half * 0.9), centre + Vector2(half * 0.9, -half * 0.9), colour, 1.8, true)
			if glyph == &"volume":
				for bar: int in 3:
					var lit: bool = fill > float(bar) / 3.0
					var x: float = centre.x + half * (0.25 + 0.28 * float(bar))
					var tall: float = half * (0.35 + 0.25 * float(bar))
					draw_line(Vector2(x, centre.y + tall), Vector2(x, centre.y - tall), colour if lit else Color(colour, 0.3), 1.6, true)
			return
		if glyph == &"note":
			var stem: float = centre.x + half * 0.35
			draw_line(Vector2(stem, centre.y + half * 0.55), Vector2(stem, centre.y - half * 0.9), colour, 1.6, true)
			draw_line(Vector2(stem, centre.y - half * 0.9), Vector2(stem + half * 0.5, centre.y - half * 0.6), colour, 1.6, true)
			draw_circle(Vector2(stem - half * 0.32, centre.y + half * 0.6), half * 0.34, colour)
			if not on:
				draw_line(centre + Vector2(-half * 0.9, half * 0.9), centre + Vector2(half * 0.9, -half * 0.9), colour, 1.6, true)
			return
		if glyph == &"wind":
			for row: int in 3:
				var y: float = centre.y + (float(row) - 1.0) * half * 0.6
				var wave := PackedVector2Array()
				for step: int in 7:
					var x: float = centre.x - half * 0.8 + half * 1.6 * float(step) / 6.0
					wave.append(Vector2(x, y + sin(float(step) * 1.2 + float(row)) * half * 0.15))
				draw_polyline(wave, colour, 1.4, true)
			if not on:
				draw_line(centre + Vector2(-half * 0.9, half * 0.9), centre + Vector2(half * 0.9, -half * 0.9), colour, 1.6, true)
			return
		if glyph == &"search":
			var lens: Vector2 = centre + Vector2(-half * 0.18, -half * 0.18)
			draw_arc(lens, half * 0.55, 0.0, TAU, 20, colour, 1.6, true)
			var along: Vector2 = Vector2(1.0, 1.0).normalized()
			draw_line(lens + along * half * 0.55, lens + along * half * 1.2, colour, 2.2, true)

	func draw_speaker(centre: Vector2, half: float, colour: Color) -> void:
		var left: float = centre.x - half * 0.85
		var body: PackedVector2Array = [Vector2(left, centre.y - half * 0.3), Vector2(left + half * 0.4, centre.y - half * 0.3),
			Vector2(left + half * 0.9, centre.y - half * 0.75), Vector2(left + half * 0.9, centre.y + half * 0.75),
			Vector2(left + half * 0.4, centre.y + half * 0.3), Vector2(left, centre.y + half * 0.3)]
		draw_colored_polygon(body, Color(colour, 0.55))
		draw_polyline(body + PackedVector2Array([body[0]]), colour, 1.2, true)
