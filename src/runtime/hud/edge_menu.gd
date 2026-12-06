class_name EdgeMenu
extends HBoxContainer

# The game menu (FEAT.59; the user, 2026-10-17: no menu bar in normal play). Two small muted buttons in the minimap's
# upper row, at the top-right corner of the window, right of the game's time: a magnifier that starts the room search
# in the prompt field (Find a room…) and the game-menu button in the very corner, which opens the Game menu: Settings…,
# Keys and mouse…, Log off…, Quit, and the Developer submenu while Developer is on. The corner was chosen because it
# covers neither the room info panel (under the player's frame, top left) nor the minimap (under this row), stays
# whether the HUD panels are shown or not, and is the one corner the large map leaves free. Left of them stand the room
# grid's toggle and the report flag (FEAT.463), which files a map request as `#createticket` does.
#
# What the menus hold is not said here: features register their entries in `registry` (MenuRegistry;
# docs/current/hud-and-input.md, "Menus and the menu registry" has the tree), and every top-level path of it gets a drop-down drawn from it, again whenever
# it changes. Only "Game" is opened from this corner; the others are opened by their own places: "Minimap" by the
# minimap's right click (RoomMenu), "Settings" is the Settings window's tabs (SettingsWindow), "Character" the system
# buttons (SystemButtons), "HUD" the single controls (the avatar, the link mark, the magnifier). Their drop-downs stay
# drawn all the same, so that a test can read and press any path (popup_of()).
#
# Items show their key in the menu's own key column, right-aligned (FEAT.437 slice 9: labels, keys and checks each in
# their column), as a shortcut that is switched off: it is drawn, but the menu never acts on it, so the key is not
# claimed by the menu whenever it shows and never acts twice (show_key()). text_of() still gives an entry's words with
# its key, for the Settings window's rows and the tests.

## The registry's top-level path the corner button opens.
const GAME: String = "Game"
const SIDE: float = 14.0

## What the menus hold: features register their entries there (MenuRegistry), and the drop-downs are drawn from it.
var registry := MenuRegistry.new()
## Whose keys the entries show (Hud gives its own); none shows none.
var bindings: InputBindings = null
## The game-menu button in the corner, and the magnifier and the room grid's toggle left of it.
var menu_button := GlyphButton.new()
var search_button := GlyphButton.new()
var grid_button := GlyphButton.new()
## The report flag (FEAT.463; the user, 2026-12-02: "Just add a button in the menu up there on the right side"): left of
## the others, it runs the registry's `project.report` (CommandRunner.ask_ticket(): what is wrong, then `#createticket`).
var report_button := GlyphButton.new()
## The tooltip of the report flag.
const REPORT_TIP: String = "Report a map problem here (same as #createticket)"
## Kept for whoever asks (MapExplorer.update_status()): the room's ids and the last notice. No bar shows it any more.
var status_text: String = ""

## A key pressed while a drop-down or one of its submenus is open: they are windows of their own and
## take the keys, so whoever owns the play keys listens here.
signal popup_key(event: InputEvent, popup: PopupMenu)
## The magnifier was pressed.
signal search_pressed
## The report flag was pressed.
signal report_pressed

## Per top-level path: its drop-down, kept between redraws (the Game menu's is the corner button's).
var _menus: Dictionary[String, PopupMenu] = {}
## Per path ("Game", "Developer/Sky"): its drop-down, and the entries behind its item ids.
var _popups: Dictionary[String, PopupMenu] = {}
var _items: Dictionary[String, Array] = {}
## Per path of a list that follows the room: the entry that provides it.
var _providers: Dictionary[String, MenuRegistry.Entry] = {}
## The registry changed since the drop-downs were drawn; drawn again once none is open.
var _dirty: bool = true

func _init() -> void:
	name = "EdgeMenu"
	registry.changed.connect(mark_dirty)
	registry.developer_changed.connect(func(_on: bool) -> void: mark_dirty())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	alignment = BoxContainer.ALIGNMENT_END
	report_button.name = "ReportButton"
	report_button.glyph = &"flag"
	report_button.tooltip_text = REPORT_TIP
	report_button.pressed.connect(func() -> void: report_pressed.emit())
	add_child(report_button)
	grid_button.name = "GridButton"
	grid_button.glyph = &"grid"
	grid_button.pressed.connect(press_grid)
	add_child(grid_button)
	search_button.name = "SearchButton"
	search_button.glyph = &"search"
	search_button.pressed.connect(func() -> void: search_pressed.emit())
	add_child(search_button)
	menu_button.name = "GameMenuButton"
	menu_button.glyph = &"menu"
	menu_button.pressed.connect(open_game_menu)
	add_child(menu_button)

## The entries go with the menu: a lambda registered with a feature's local `var registry := menu.registry` holds the
## registry, a cycle that left the whole tree alive at exit (112 objects, 2026-10-01). On deletion, not _exit_tree(),
## which a reparent also sends.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		registry.clear()

# -- Drawn from the registry ------------------------------------------------------------------------

func mark_dirty() -> void:
	_dirty = true

## Draws the drop-downs again if the registry changed. Called by itself between frames; a test that reads a
## drop-down right after registering calls popup_of(), which does it first.
func ensure_built() -> void:
	if _dirty:
		rebuild()

## Every top-level path's drop-down from the registry, kept between redraws and filled anew with its submenus. The
## Developer menu is a submenu of the Game menu, there only while the registry's `developer` is on; it has no
## drop-down of its own otherwise.
func rebuild() -> void:
	_dirty = false
	_popups.clear()
	_items.clear()
	_providers.clear()
	var titles: Array[String] = registry.menus()
	var developer: bool = registry.developer and MenuRegistry.DEVELOPER in titles
	# The Developer submenu hangs from the Game menu, which is there for it even with no entry of its own.
	if developer and not GAME in titles:
		titles.push_front(GAME)
	for title: String in titles:
		if MenuRegistry.is_developer_path(title):
			continue
		if not _menus.has(title):
			var popup := PopupMenu.new()
			popup.name = title.replace(" ", "") + "Menu"
			wire(popup, title)
			add_child(popup)
			_menus[title] = popup
		fill(_menus[title], title)
	var game: PopupMenu = _menus.get(GAME)
	if game != null and developer:
		var sub := PopupMenu.new()
		sub.name = "DeveloperMenu"
		wire(sub, MenuRegistry.DEVELOPER)
		game.add_separator()
		game.add_submenu_node_item(MenuRegistry.DEVELOPER, sub, -1)
		fill(sub, MenuRegistry.DEVELOPER)

## A drop-down's signals, connected once for as long as it lives: none of them reaches a parent menu.
func wire(popup: PopupMenu, path: String) -> void:
	popup.add_theme_font_size_override("font_size", HudStyle.BODY_SIZE)
	popup.add_theme_font_size_override("font_separator_size", HudStyle.SMALL_SIZE)
	popup.id_pressed.connect(func(id: int) -> void: press(path, id))
	popup.about_to_popup.connect(func() -> void: refresh(path))
	popup.window_input.connect(func(event: InputEvent) -> void: popup_key.emit(event, popup))

func fill(popup: PopupMenu, path: String) -> void:
	# Frees the submenus of the last drawing with their items.
	popup.clear(true)
	_popups[path] = popup
	var held: Array = []
	for entry: MenuRegistry.Entry in registry.entries(path):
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
	_items[path] = held

## The entry's key, as the menu's key column draws it: a shortcut switched off, so only drawn (see the top).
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

## The key a drop-down's item shows in its key column, "" for none.
static func key_shown(popup: PopupMenu, index: int) -> String:
	var shown: Shortcut = popup.get_item_shortcut(index)
	return shown.get_as_text() if shown != null and shown.has_valid_event() else ""

## A provider's entries of the moment, as plain items.
func fill_provider(popup: PopupMenu, entry: MenuRegistry.Entry) -> void:
	popup.clear()
	var held: Array = []
	var listed: Array = entry.provider.call() if entry.provider.is_valid() else []
	for pair: Array in listed:
		popup.add_item(str(pair[0]), held.size())
		held.append(pair[1])
	_items[entry.child_path()] = held

## An entry as the menus word it: its label, and its key where it has one.
func text_of(entry: MenuRegistry.Entry) -> String:
	var hint: String = bindings.hint(entry.key) if bindings != null and not entry.key.is_empty() else ""
	return entry.label + ("   [" + hint + "]" if not hint.is_empty() else "")

## A drop-down by its path: "Game", "Developer/Sky/Weather", "Minimap/Map/Go through".
func popup_of(path: String) -> PopupMenu:
	ensure_built()
	if _providers.has(path):
		fill_provider(_popups[path], _providers[path])
	return _popups.get(path)

## The menu's words for a registered entry, key and all; "" when there is none.
func text_for(id: StringName) -> String:
	var entry: MenuRegistry.Entry = registry.find(id)
	return text_of(entry) if entry != null else ""

## Every drop-down, submenus too.
func popups() -> Array[PopupMenu]:
	ensure_built()
	var found: Array[PopupMenu] = []
	found.assign(_popups.values())
	return found

func hide_popups() -> void:
	for popup: PopupMenu in _popups.values():
		if popup.visible:
			popup.hide()

## The corner button: the Game menu under it, its right edge on the window's.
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

## An item of a drop-down was chosen.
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

## A drop-down is about to open: its ticks and greyed entries as they are now, and the lists that
## follow the room.
func refresh(path: String) -> void:
	var popup: PopupMenu = _popups.get(path)
	if popup == null:
		return
	var held: Array = _items.get(path, [])
	for id: int in range(held.size()):
		# A list that follows the room holds its entries' Callables, which have no tick or greying.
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

func set_status(text: String) -> void:
	status_text = text

func any_popup_open() -> bool:
	for popup: PopupMenu in _popups.values():
		if popup.visible:
			return true
	return false

## The room grid's registered entry: the icon, the Settings > Interface item and the key all run its one action.
const GRID_ENTRY: StringName = &"view.grid"
## Whether the grid is in its soft mode (FEAT.385), set by the menu: the icon is then half lit.
var grid_soft: Callable = Callable()

## The grid icon was pressed: the entry's action, as the menu item runs it.
func press_grid() -> void:
	var entry: MenuRegistry.Entry = registry.find(GRID_ENTRY)
	if entry != null and entry.action.is_valid() and entry.is_enabled():
		entry.action.call()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.edge_menu")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.edge_menu")

func process_frame_work(_delta: float) -> void:
	# The icon shows the entry's tick, as the menu item does.
	var grid: MenuRegistry.Entry = registry.find(GRID_ENTRY)
	var on: bool = grid != null and grid.is_ticked()
	var soft: bool = on and grid_soft.is_valid() and bool(grid_soft.call())
	if on != grid_button.on or soft != grid_button.soft:
		grid_button.on = on
		grid_button.soft = soft
		grid_button.queue_redraw()
	# Never under an open drop-down: a tick chosen there registers nothing, but a feature may.
	if _dirty and not any_popup_open():
		rebuild()

## A small drawn button, muted, the accent under the pointer: the game menu's three lines, the magnifier, the room grid's
## hash (lit while the grid is on) or the report flag. Drawn rather than a glyph, which the font may not have (as
## GearButton). A click only; no key. Only the report flag has a tooltip.
class GlyphButton extends Button:
	var glyph: StringName = &"menu"
	## A toggle's state: drawn in the accent on a faint ground while on.
	var on: bool = false
	## The grid's soft mode (FEAT.385): on, but half lit (the ground fainter, the lines dimmer).
	var soft: bool = false
	var fill: float = 1.0

	func _init() -> void:
		flat = true
		focus_mode = Control.FOCUS_NONE
		# Drawn SIDE large in the middle of a HudStyle.HIT target (FIX.452).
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
			# A hash: two verticals and two horizontals.
			for step: float in [-0.33, 0.33]:
				draw_line(centre + Vector2(step * half * 2.0, -half * 0.8), centre + Vector2(step * half * 2.0, half * 0.8), colour, 1.6, true)
				draw_line(centre + Vector2(-half * 0.8, step * half * 2.0), centre + Vector2(half * 0.8, step * half * 2.0), colour, 1.6, true)
			return
		if glyph == &"flag":
			# A pole and a pennant: report a problem here.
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
			return
		for row: int in 3:
			var y: float = centre.y + (float(row) - 1.0) * half * 0.6
			draw_line(Vector2(centre.x - half * 0.7, y), Vector2(centre.x + half * 0.7, y), colour, 1.6, true)

	func draw_speaker(centre: Vector2, half: float, colour: Color) -> void:
		var left: float = centre.x - half * 0.85
		var body: PackedVector2Array = [Vector2(left, centre.y - half * 0.3), Vector2(left + half * 0.4, centre.y - half * 0.3),
			Vector2(left + half * 0.9, centre.y - half * 0.75), Vector2(left + half * 0.9, centre.y + half * 0.75),
			Vector2(left + half * 0.4, centre.y + half * 0.3), Vector2(left, centre.y + half * 0.3)]
		draw_colored_polygon(body, Color(colour, 0.55))
		draw_polyline(body + PackedVector2Array([body[0]]), colour, 1.2, true)
