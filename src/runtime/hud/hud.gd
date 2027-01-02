class_name Hud
extends Node


signal dock_resized(share: float)
signal windows_resized
signal comms_pin_changed(on: bool)
signal view_kept
signal laid_out
signal exits_peek_changed(active: bool)
signal things_peek_changed(active: bool)

const INSET: float = 0.0
const BOTTOM_INSET: float = 4.0
const EDGE_PAD: float = 8.0
const MAP_TOOLS_ALPHA: float = 0.62
const ROOM_SHARE: float = 0.31
const ROOM_MIN: float = 340.0
const ROOM_HEIGHT: float = 0.27
const ROOM_SHRINK_WAIT: float = 0.45
const ROOM_SHRINK_SECONDS: float = 0.5
const LOG_SHARE: float = 0.35
const LOG_MIN: float = 340.0
const LOG_MAX: float = 556.0
const REGION_GAP: float = 16.0
const HERO_SCALE: float = 0.88

static func hero_portrait(height: float) -> float:
	return roundf(UnitFrame.portrait_for(height) * HERO_SCALE)

static func hero_bars(height: float) -> float:
	return roundf(UnitFrame.portrait_for(height) * UnitFrame.HERO_BARS)
var frame_bottom: float = 0.0
const READER_SHARE: float = 0.48
const READER_LEAST: float = 0.5
const END_SHARE: float = 0.01
const DOCK_GAP: float = 6.0
const NOTICE_SECONDS: float = 6.0
const DOCK_HEIGHT: float = 0.27
const LARGE_MAP_SHARE: float = 0.85
const MARGIN: float = 12.0
const STATUS_HEIGHT: float = StatusCorner.ROW
const STATUS_GUTTER: float = StatusCorner.ROW_GAP
const ORDER_GAP: float = 4.0
const STRIP_GAP: float = 6.0
const MESSAGE_LIFT: float = 0.075
const SELECTED_GAP: float = 10.0
const CORNER_SHARE: float = 0.22
const CORNER_WIDE_SHARE: float = 0.28
const CORNER_WIDEST: float = 520.0
const CORNER_WINDOW_TALL: float = 440.0
const SELECTED_LINE: float = 30.0
const GAME_TIME_HEIGHT: float = 20.0
const GAP_BELOW_MENU: float = 4.0
const CELLS_EACH: int = 6
const POPUP_LAYER: int = 4

var base := CanvasLayer.new()
var gate := MapGate.new()
var log_layer := CanvasLayer.new()
var menu_layer := CanvasLayer.new()
var top := CanvasLayer.new()
var info := InfoBar.new()
var menu := EdgeMenu.new()
var sound_strip := SoundStrip.new()
var pregame_bar := HBoxContainer.new()
var characters_button := Button.new()
var settings_button := Button.new()
var quit_button := Button.new()
var menu_back := Panel.new()
var _menu_panel_pregame: StyleBoxFlat
var _menu_panel_empty := StyleBoxEmpty.new()
var group_shown: bool = true
var hints := KeyHints.new()
var hints_layer := CanvasLayer.new()
## How long Alt is held before the room's usable things show: a chord (Alt+W) comes sooner and shows nothing.
const THINGS_PEEK_AFTER: float = 0.3
var peeks := Peeks.new()
var cycle_strip := CycleStrip.new()
var bindings: InputBindings = InputBindings.as_shipped()
var minimap := Minimap.new()
var art_corner := Control.new()
var place_button := Button.new()
var place_slug: String = ""
var palette := HudPalette.new()
var icons := HudIcons.new()
var frame := UnitFrame.new()
var group := GroupFrames.new()
var bars := Control.new()
var left_row := HBoxContainer.new()
var modes := ModeLetters.new()
var skills := HBoxContainer.new()
var fight_row := VBoxContainer.new()
var selected_row := BoxContainer.new()
var corner_yields: bool = false
var cell_row := BoxContainer.new()
var skill_buttons := ActionButtons.new("skills")
var target := TargetBar.new()
var spell_buttons := ActionButtons.new("spells")
var extra_buttons := ActionButtons.new(ActionButtons.EXTRAS)
var action_bar := ActionBar.new()
var orders := OrderBar.new()
var smart := SmartPanel.new()
var strip := QuickStrip.new()
var doors := DoorRow.new()
var hover_card := HoverCard.new()
var quick := QuickButtons.new()
var effects := EffectsStrip.new()
var needs := NeedOffers.new()
var frame_effects := CharacterEffects.new()
var stats := StatsBar.new()
var messages := FloatingMessages.new()
var _layout_once := LayoutOnce.new(layout, "hud")
var pieces: Array[HudInputs] = []
var console: ConsolePanel
var session_open: Callable
var panels_shown: bool = true
var shared_mode: bool = false
var hide_console_in_shared: bool = true
var console_shown_in_shared: bool = false
var console_hidden_by_user: bool = false
var notice_left: float = 0.0
var bottom_span := Vector2.ZERO
var grip := DockGrip.new()
var room_grips: Array[DockGrip] = []
var log_grips: Array[DockGrip] = []
var compass := Minimap.CompassIndicator.new()
var crosshair := Crosshair.new()
var marker := TargetMarker.new()
var system := SystemButtons.new()
var toolbox := SideColumn.new()
var toolbox_hidden: bool = false
var status_corner := StatusCorner.new()
var link := LinkStatus.new()
var top_strip := TopStrip.new()
var pk_pill: PkPill = null
var _bound_targets: TargetState = null
var map_row := HBoxContainer.new()
var map_tools := PanelContainer.new()
var variables := VariablesLine.new()
var gauges := GaugesRow.new()
var mode_row: ModeBadges
var comms_drawer: Control = null
var comms_pinned: bool = false
var comms_look := CommsLook.new()
var skill_intel: SkillIntelWindow = null
var prompt_field: PromptField = null
var track_pill: Control = null
var thing_card: ThingCard = null
var window_rects: Dictionary = {}
var unread_banner: Control = null
var mode_notice := UnreadBanner.new()

var notices := EffectNotices.new()
var highlight_notice := HighlightNotice.new()
var reaction_places := ReactionPlaces.new()
var reactions: Reactions = ReactionRules.shipped():
	set(value):
		reactions = value
		notices.reactions = value
		messages.reactions = value
var game_clock := GameClockLabel.new()
var map_clock := MapClock.new(game_clock)
var ping_field := PingField.new()
var grounds := HudCorners.new()
var room_height_now: float = 0.0
var _room_shrink_wait: float = 0.0
var side: Array[Control] = []
var dock_share: float = DOCK_HEIGHT
var room_width_share: float = 0.0
var log_width_share: float = 0.0
var reader_width_share: float = 0.0
var reader_height_share: float = 0.0
var room_height_share: float = ROOM_HEIGHT
var log_auto: bool = false
var reader_auto: bool = true
var map_large: bool = false
const VIEWS: PackedStringArray = ["log", "transcript"]
var view_mode: String = "log"
var kept_view: String = "log"
var full_transcript: bool = false
var transcript_ground := ColorRect.new()
var transcript_chip := Button.new()
var map_corner := Rect2()
var free_rect := Rect2()
var left_side: Array[Control] = []
var screen := Vector2.ZERO
var popup_layer: CanvasLayer
var windows := WindowPlace.new(self)

func _init() -> void:
	HeldNodes.own(self)
	name = "Hud"
	reaction_places.hud = self
	notices.reactions = reactions
	messages.reactions = reactions
	add_child(windows)
	base.name = "HudLayer"
	base.layer = 1
	menu_layer.name = "MenuLayer"
	menu_layer.layer = 2
	menu.bindings = bindings
	quick.bindings = bindings
	top.name = "MinimapLayer"
	top.layer = 3
	bars.name = "BottomBars"
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_row.name = "LeftCorner"
	fight_row.name = "FightRow"
	for box: BoxContainer in [left_row, fight_row]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 8 if box == fight_row else 4)
		bars.add_child(box)
	fight_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bars.add_child(orders)
	orders.visibility_changed.connect(func() -> void:
		refresh_skills()
		queue_layout())
	orders.minimum_size_changed.connect(queue_layout)
	bars.add_child(smart)
	selected_row.add_child(quick)
	quick.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quick.visibility_changed.connect(func() -> void:
		refresh_skills()
		queue_layout())
	quick.minimum_size_changed.connect(queue_layout)
	skills.name = "SkillsBar"
	skills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_row.add_child(skills)
	cell_row.name = "SkillCells"
	cell_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell_row.add_theme_constant_override("separation", int(ActionButtons.CELL_GAP))
	cell_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	selected_row.name = "SelectedRow"
	selected_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selected_row.add_theme_constant_override("separation", int(SELECTED_GAP))
	fight_row.add_child(selected_row)
	selected_row.add_child(target)
	selected_row.move_child(target, 0)
	fight_row.add_child(cell_row)
	cell_row.add_child(skill_buttons)
	cell_row.add_child(spell_buttons)
	extra_buttons.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fight_row.add_child(extra_buttons)
	skill_buttons.use_cells(CELLS_EACH, icons)
	spell_buttons.use_cells(CELLS_EACH, icons)
	extra_buttons.use_cells(ActionButtons.EXTRAS_PLACES, icons)
	action_bar.bind(skill_buttons, spell_buttons, extra_buttons)
	add_child(action_bar)
	spell_buttons.first_slot = 1 + CELLS_EACH
	skill_buttons.always_shown = true
	spell_buttons.always_shown = true
	stats.always_shown = true
	target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [skills, skill_buttons, target, spell_buttons, extra_buttons]:
		part.size_flags_vertical = Control.SIZE_SHRINK_END
	skills.visible = false
	for part: Control in [modes, skill_buttons, target, spell_buttons, extra_buttons, stats]:
		part.visibility_changed.connect(func() -> void:
			refresh_skills()
			queue_layout())
	for box: Control in [left_row, fight_row]:
		box.minimum_size_changed.connect(queue_layout)
	refresh_skills()
	frame.gui_input.connect(group.player_frame_input)
	grip.dragged.connect(drag_to)
	grip.drag_ended.connect(func() -> void: dock_resized.emit(dock_share))
	grip.offer_auto(auto_size_view)

func _ready() -> void:
	for layer: CanvasLayer in [base, log_layer, menu_layer, top]:
		add_child(layer)
	hints_layer.name = "HintsLayer"
	hints_layer.layer = 9
	add_child(hints_layer)
	hints_layer.add_child(hints)
	hints.scope = self
	add_child(peeks)
	peeks.add(hints.peek())
	peeks.add(TimeGutter.peek(func() -> ConsolePanel: return console))
	var things_peek := Peeks.Peek.new()
	things_peek.name = "things"
	things_peek.show_after = THINGS_PEEK_AFTER
	things_peek.show = func() -> void: things_peek_changed.emit(true)
	things_peek.hide = func() -> void: things_peek_changed.emit(false)
	peeks.add(things_peek)
	var exits_peek := Peeks.Peek.new()
	exits_peek.name = "exits"
	exits_peek.show_after = 0.0
	exits_peek.min_show = 0.0
	exits_peek.max_show = 6.0
	exits_peek.spoiled_by_other_key = false
	exits_peek.show = func() -> void:
		info.set_classical_peek(true)
		exits_peek_changed.emit(true)
	exits_peek.hide = func() -> void:
		info.set_classical_peek(false)
		exits_peek_changed.emit(false)
	peeks.add(exits_peek)
	hints_layer.add_child(cycle_strip)
	cycle_strip.follow(bindings.cycles)
	stats.own_cycles(bindings.cycles)
	mode_row = stats.split_modes()
	grounds.hud = self
	for control: Control in [grounds, marker, info, frame, group, messages, bars, crosshair, status_corner, highlight_notice, toolbox]:
		base.add_child(control)
	status_corner.hold(system, mode_row, stats, variables, effects, modes, notices, gauges)
	variables.visibility_changed.connect(queue_layout)
	gauges.changed.connect(queue_layout)
	mount(doors, Mount.OVERLAY, doors.hide)
	mode_notice.name = "DiscoveryNotice"
	mode_notice.dismiss_button.tooltip_text = "Dismiss"
	mount(mode_notice, Mount.OVERLAY, mode_notice.dismiss)
	mode_notice.visibility_changed.connect(queue_layout)
	doors.visibility_changed.connect(place_door_actions)
	doors.minimum_size_changed.connect(place_door_actions)
	status_corner.stat.shown_changed.connect(func(on: bool) -> void:
		if on:
			doors.hide()
		queue_layout())
	status_corner.stat.minimum_size_changed.connect(queue_layout)
	peeks.add(status_corner.stat.peek())
	peeks.add(status_corner.stat.timer_peek())
	status_corner.stat.bind(null, stats.press_stat, effects)
	for cell: Button in stats.figure_cells.values():
		cell.button_down.connect(func() -> void: peeks.watch_button("stat", cell))
	mode_row.visible = stats.visible
	mode_row.minimum_size_changed.connect(queue_layout)
	status_corner.purse_money.minimum_size_changed.connect(queue_layout)
	stats.visibility_changed.connect(func() -> void:
		mode_row.visible = stats.visible
		queue_layout())
	var hint_of: Callable = func(command: String) -> String: return menu.bindings.hint(command) if menu.bindings != null else ""
	system.bind(menu.registry, hint_of)
	toolbox.bind(menu.registry, hint_of)
	system.refreshed.connect(toolbox.refresh)
	menu.registry.developer_changed.connect(func(on: bool) -> void:
		if console != null:
			console.side_status.visible = on)
	frame_effects.source = effects
	frame_effects.icons = icons
	effects.icons = icons
	frame.hero = true
	frame.with_xp = false
	frame.tooltip_text = ""
	group.view.changed.connect(queue_layout)
	group.block_moved.connect(queue_layout)
	frame.hold_effects(frame_effects)
	frame_effects.minimum_size_changed.connect(func() -> void: layout())
	effects.minimum_size_changed.connect(func() -> void: layout())
	menu_back.name = "MenuBack"
	menu_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_panel_pregame = HudStyle.panel(&"surface_dense", 0.0, true)
	menu_back.add_theme_stylebox_override("panel", _menu_panel_pregame)
	menu_layer.add_child(menu_back)
	menu_layer.add_child(top_strip)
	top.add_child(minimap)
	art_corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_corner.custom_minimum_size = InfoBar.ART_THUMB_SIZE
	map_row.name = "MapRow"
	map_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_row.alignment = BoxContainer.ALIGNMENT_END
	map_row.add_theme_constant_override("separation", int(ORDER_GAP))
	top.add_child(map_row)
	map_row.add_child(place_button)
	map_row.add_child(art_corner)
	map_row.minimum_size_changed.connect(queue_layout)
	HudStyle.framed_button(place_button, "Place", HudStyle.TINY_SIZE)
	place_button.name = "PlaceCardButton"
	place_button.focus_mode = Control.FOCUS_NONE
	place_button.custom_minimum_size = Vector2(0.0, InfoBar.ART_THUMB_SIZE.y)
	place_button.visible = false
	place_button.visibility_changed.connect(queue_layout)
	art_corner.add_child(info.art_thumb)
	info.art_thumb.size = InfoBar.ART_THUMB_SIZE
	info.art_thumb.visibility_changed.connect(queue_layout)
	art_corner.visibility_changed.connect(info.hide_art_preview)
	minimap.corner_size_changed.connect(func() -> void: layout(screen))
	minimap.corner_size_kept.connect(func() -> void: windows_resized.emit())
	windows_resized.connect(queue_layout)
	strip.visibility_changed.connect(queue_layout)
	compass.map = minimap
	top.add_child(compass)
	map_tools.name = "MapTools"
	map_tools.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_corner", 0.0, false, MAP_TOOLS_ALPHA))
	var tools_row := HBoxContainer.new()
	tools_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools_row.add_theme_constant_override("separation", int(ORDER_GAP))
	map_tools.add_child(tools_row)
	menu.grid_button.reparent(tools_row, false)
	menu.search_button.reparent(tools_row, false)
	top.add_child(map_tools)
	minimap.compass_indicator = compass
	minimap.bind_palette(palette)
	palette.changed.connect(apply_palette)
	palette.changed.connect(compass.queue_redraw)
	apply_palette()
	top.add_child(strip)
	build_pregame_bar()
	transcript_chip.name = "TranscriptChip"
	transcript_chip.flat = true
	transcript_chip.focus_mode = Control.FOCUS_NONE
	transcript_chip.visible = false
	transcript_chip.pressed.connect(func() -> void: set_view_mode("log"))
	menu_layer.add_child(transcript_chip)
	ping_field.bind(link.quality)
	var linked: Array[Control] = [ping_field, link]
	top_strip.hold(sound_strip, linked, menu)
	map_clock.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_corner", 0.0, false, MAP_TOOLS_ALPHA))
	map_clock.minimum_size_changed.connect(place_clock)
	top.add_child(map_clock)
	top_strip.minimum_size_changed.connect(queue_layout)
	strip.bind(smart)
	get_viewport().size_changed.connect(func() -> void: layout())
	info.minimum_size_changed.connect(queue_layout)
	layout.call_deferred()
	add_overlay(info.details_host)
	laid_out.connect(func() -> void:
		if info.details.visible:
			info.details.place_beside(info.get_global_rect()))
	add_overlay(hover_card)

func build_pregame_bar() -> void:
	pregame_bar.name = "PregameBar"
	pregame_bar.add_theme_constant_override("separation", 4)
	pregame_bar.visible = false
	settings_button.name = "SettingsButton"
	HudStyle.soft_button(settings_button, "Settings")
	settings_button.pressed.connect(func() -> void: menu.registry.run(&"game.settings"))
	quit_button.name = "QuitButton"
	HudStyle.soft_button(quit_button, "Quit")
	quit_button.pressed.connect(func() -> void: menu.registry.run(&"game.quit"))
	characters_button.name = "BackToCharacters"
	HudStyle.soft_button(characters_button, "Back to characters")
	characters_button.visible = false
	pregame_bar.add_child(characters_button)
	pregame_bar.add_child(settings_button)
	pregame_bar.add_child(quit_button)
	pregame_bar.minimum_size_changed.connect(queue_layout)
	top.add_child(pregame_bar)

func apply_palette() -> void:
	palette.apply(get_tree().root if is_inside_tree() else self)

func attach_capture_mark(mark: Control, rank: TopStrip.Mark) -> void:
	top_strip.add_mark(mark, rank)
	queue_layout()

func bind_clock(clock: WorldClock) -> void:
	map_clock.bind(clock)

func bind_sound(settings: SoundSettings) -> void:
	sound_strip.bind(settings)
	queue_layout()

func show_place_art(entry: Dictionary, slug: String = "", book: PlaceBook = null) -> void:
	place_slug = slug
	place_button.visible = not slug.is_empty()
	if slug.is_empty():
		info.show_place_art(entry)
	else:
		info.show_place_art({"source": "place", "slug": slug, "title": book.title_of(slug), "image": book.image_path(slug)}, book)

func attach(transcript: ConsolePanel, panels: Array[Control]) -> void:
	console = transcript
	bindings.cycles.own("view", func() -> String: return view_mode,
		func(option: String) -> String: return "#mode " + option,
		func() -> Rect2: return console.get_global_rect() if console.is_visible_in_tree() else Rect2())
	console.dismiss_foreground = info.details.dismiss
	for panel: Control in panels:
		add_side_panel(panel)
	log_layer.add_child(console)
	console.set_prompt_flags(modes)
	console.side_status.visible = menu.registry.developer
	log_layer.add_child(grip)
	for direction: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var room_handle := DockGrip.new()
		room_handle.configure(direction)
		room_handle.resized_to.connect(func(point: Vector2) -> void: resize_room(point, direction))
		room_handle.drag_ended.connect(func() -> void: windows_resized.emit())
		room_handle.offer_auto(auto_size_room.bind(direction))
		base.add_child(room_handle)
		room_grips.append(room_handle)
		if direction != Vector2(0, 1):
			var log_handle := DockGrip.new()
			log_handle.configure(Vector2(direction.x, -direction.y))
			log_handle.resized_to.connect(func(point: Vector2) -> void: resize_log(point, direction))
			log_handle.drag_ended.connect(func() -> void: windows_resized.emit())
			log_handle.offer_auto(auto_size_view)
			log_layer.add_child(log_handle)
			log_grips.append(log_handle)
	console.expand_toggled.connect(console_toggled)
	console.input.focus_exited.connect(func() -> void: keep_keyboard.call_deferred())
	transcript_ground.name = "TranscriptGround"
	transcript_ground.mouse_filter = Control.MOUSE_FILTER_STOP
	transcript_ground.visible = false
	log_layer.add_child(transcript_ground)
	log_layer.move_child(transcript_ground, 0)
	console.set_expanded(view_mode != "log")
	console.visibility_changed.connect(queue_layout)
	console.minimum_size_changed.connect(func() -> void: layout())
	console.summoned.connect(func() -> void:
		console.visible = true
		layout())
	console.notice_written.connect(func() -> void:
		if not console.visible:
			notice_left = NOTICE_SECONDS
			refresh_console())
	refresh_console()
	layout.call_deferred()

func bind_console(session: Callable) -> void:
	session_open = session
	refresh_console()

func console_wanted() -> bool:
	if console == null:
		return false
	if gate.terminal_login or view_mode != "log" or console.input.has_focus() or notice_left > 0.0:
		return true
	if shared_mode and hide_console_in_shared:
		return console_shown_in_shared
	return panels_shown and not console_hidden_by_user

func set_shared_mode(on: bool) -> void:
	if on == shared_mode:
		return
	shared_mode = on
	console_shown_in_shared = false
	refresh_console()
	queue_layout()

func set_hide_console_in_shared(on: bool) -> void:
	if on == hide_console_in_shared:
		return
	hide_console_in_shared = on
	if not on:
		console_shown_in_shared = false
	refresh_console()
	queue_layout()

func console_shown() -> bool:
	if shared_mode and hide_console_in_shared:
		return console_shown_in_shared
	return panels_shown and not console_hidden_by_user

func set_console_shown(on: bool) -> void:
	if shared_mode and hide_console_in_shared:
		console_shown_in_shared = on
	else:
		console_hidden_by_user = not on
	refresh_console()
	queue_layout()

func set_view_mode(mode: String, keep: bool = true) -> String:
	if mode not in VIEWS:
		return "log or transcript"
	if keep and mode != kept_view:
		kept_view = mode
		view_kept.emit()
	if mode == view_mode:
		return ""
	print("View: %s -> %s." % [view_mode, mode])
	view_mode = mode
	apply_view()
	return ""

func transcript_covers_screen() -> bool:
	return view_mode == "transcript" and full_transcript and not gate.terminal_login

func set_full_transcript(on: bool) -> void:
	if on == full_transcript:
		return
	full_transcript = on
	view_kept.emit()
	apply_view()

func apply_view() -> void:
	var covered: bool = transcript_covers_screen()
	if console != null:
		console.set_expanded(view_mode != "log")
	if is_inside_tree():
		get_viewport().disable_3d = covered
	transcript_ground.visible = covered
	log_layer.layer = base.layer - 1 if covered else base.layer
	messages.visible = not covered
	transcript_chip.visible = covered and top_strip.status.visible
	transcript_chip.text = "Transcript · " + bindings.hint("#cycle view") if not bindings.hint("#cycle view").is_empty() else "Transcript"
	transcript_chip.tooltip_text = "Back to the Log: " + ("#mode log" if bindings.hint("#cycle view").is_empty() else bindings.hint("#cycle view"))
	hold_back_actions()
	if console != null and covered and console.visible:
		console.input.grab_focus()
	refresh_console()
	refresh_skills()
	queue_layout()

func hold_back_actions() -> void:
	var off: bool = not panels_shown or transcript_covers_screen()
	skill_buttons.held_back = off
	spell_buttons.held_back = off
	extra_buttons.held_back = off
	variables.held_back = off
	if off:
		doors.hide()
	quick.held_back = transcript_covers_screen()

func console_toggled(expanded: bool) -> void:
	if expanded and view_mode == "log":
		set_view_mode("transcript")
	elif not expanded and view_mode != "log":
		set_view_mode("log")
	else:
		layout()

func keep_keyboard() -> void:
	if console == null or not transcript_covers_screen() or not console.is_visible_in_tree() or not is_inside_tree():
		return
	if get_viewport().gui_get_focus_owner() == null:
		console.input.grab_focus()

func settings() -> Dictionary:
	return {"dock": dock_share, "room_width": room_width_share, "log_width": log_width_share,
		"room_height": room_height_share, "reader_width": reader_width_share, "reader_height": reader_height_share,
		"log_autosize": log_auto, "reader_auto": reader_auto, "palette": palette.to_settings(), "ui_scale": String(UiScale.setting_of(get_tree().root)),
		"room_description": info.description_shown(), "quick_strip": quick_actions_shown(), "hud_panels": panels_shown, "toolbox": not toolbox_hidden,
		"hide_console_in_shared": hide_console_in_shared,
		"shown_view": kept_view, "transcript_full": full_transcript,
		"windows": WindowFrame.to_settings(window_rects), "comms_pinned": comms_pinned, "comms_look": comms_look.to_settings()}

func restore_settings(kept: Dictionary) -> void:
	dock_share = clampf(TypedRead.num(kept, "dock", DOCK_HEIGHT), 0.05, 0.95)
	room_width_share = clampf(TypedRead.num(kept, "room_width", 0.0), 0.0, 1.0)
	log_width_share = clampf(TypedRead.num(kept, "log_width", 0.0), 0.0, 0.45)
	room_height_share = clampf(TypedRead.num(kept, "room_height", ROOM_HEIGHT), 0.05, 0.95)
	reader_width_share = clampf(TypedRead.num(kept, "reader_width", 0.0), 0.0, READER_SHARE)
	reader_height_share = clampf(TypedRead.num(kept, "reader_height", 0.0), 0.0, 0.95)
	log_auto = TypedRead.flag(kept, "log_autosize", false)
	reader_auto = TypedRead.flag(kept, "reader_auto", reader_width_share <= 0.0 and reader_height_share <= 0.0)
	UiScale.apply(get_tree().root, StringName(TypedRead.text(kept, "ui_scale", String(UiScale.DEFAULT))))
	palette.from_settings(kept.get("palette", {}))
	if console != null:
		for line: String in UiTheme.problems():
			console.write_notice(line)
	info.set_description_shown(TypedRead.flag(kept, "room_description", false))
	set_quick_actions_shown(TypedRead.flag(kept, "quick_strip", false))
	toolbox_hidden = not TypedRead.flag(kept, "toolbox", true)
	set_panels_shown(TypedRead.flag(kept, "hud_panels", true))
	set_hide_console_in_shared(TypedRead.flag(kept, "hide_console_in_shared", true))
	window_rects = WindowFrame.from_settings(kept.get("windows", {}))
	windows.place_all()
	comms_look.from_settings(kept.get("comms_look", {}))
	set_comms_pinned(TypedRead.flag(kept, "comms_pinned", false))
	var old: String = TypedRead.text(kept, "view", "")
	full_transcript = TypedRead.flag(kept, "transcript_full", old == "transcript")
	var view: String = TypedRead.text(kept, "shown_view", "transcript" if old in ["log", "transcript"] else "log")
	set_view_mode(view if view in VIEWS else "log")
	apply_view()

func set_comms_pinned(on: bool) -> void:
	if comms_pinned == on:
		return
	comms_pinned = on
	comms_pin_changed.emit(on)

func set_panels_shown(on: bool) -> void:
	panels_shown = on
	hold_back_actions()
	stats.held_back = not on
	effects.held_back = not on
	system.visible = on
	toolbox.visible = on and not toolbox_hidden
	refresh_console()
	refresh_skills()
	queue_layout()

func set_toolbox_shown(on: bool) -> void:
	toolbox_hidden = not on
	toolbox.visible = panels_shown and on
	queue_layout()

func toolbox_shown() -> bool:
	return toolbox.visible

func strip_reserve() -> float:
	return SideColumn.width() + EDGE_PAD if base.visible and toolbox.visible else 0.0

func right_edge(size: Vector2) -> float:
	return size.x - EDGE_PAD - strip_reserve()

func window_right() -> float:
	return right_edge(screen) if strip_reserve() > 0.0 else screen.x

func refresh_console() -> void:
	if console == null:
		return
	var shown: bool = console_wanted()
	if shown != console.visible:
		console.visible = shown
		layout()

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	status_corner.process_frame_work(delta)
	notice_left = maxf(notice_left - delta, 0.0)
	refresh_console()
	step_room(delta)
	var at: int = 0
	while at < pieces.size():
		if pieces[at].process_mode != Node.PROCESS_MODE_DISABLED:
			pieces[at].look(delta)
		at += 1

func room_target() -> float:
	var least: float = info.get_combined_minimum_size().y
	var floor_at: float = maxf(dock_bottom() - dock_height(screen) - EDGE_PAD, INSET + 80.0) if console != null and console.visible \
		else screen.y * 0.6
	var ceiling: float = maxf(floor_at - info.position.y, least)
	var wanted: float = room_fit() if view_auto() else room_wanted()
	return clampf(maxf(wanted, least), least, ceiling)

func room_wanted() -> float:
	return info.wanted_height() if info.autoresize else screen.y * room_height_share

func step_room(delta: float) -> void:
	if screen.y <= 0.0:
		return
	info.fit_description(room_most())
	var target: float = room_target()
	if console != null and console.expanded and console.visible and info.visible and not transcript_covers_screen() \
			and info.position.y + room_kept_height() + EDGE_PAD > console.position.y + 0.5 and dock_limits().y > dock_limits().x:
		layout()
		return
	if target >= room_height_now - 0.5:
		_room_shrink_wait = 0.0
		if not is_equal_approx(target, room_height_now):
			set_room_height(target)
		return
	_room_shrink_wait += delta
	if _room_shrink_wait < ROOM_SHRINK_WAIT:
		return
	var speed: float = maxf((room_height_now - target) / ROOM_SHRINK_SECONDS, 120.0)
	set_room_height(target if view_auto() else maxf(target, room_height_now - speed * delta))

func set_room_height(height: float) -> void:
	room_height_now = height
	if view_auto():
		layout()
		return
	info.size.y = room_height_now
	DockGrip.place_edges(room_grips, info.get_rect(), false, info.visible)

func set_group_shown(on: bool) -> void:
	group_shown = on
	layout()

func set_quick_actions_shown(on: bool) -> void:
	strip.set_wanted(on)
	smart.set_wanted(on)
	layout()

func quick_actions_shown() -> bool:
	return strip.wanted

func under_map() -> float:
	return map_row.get_rect().end.y if map_row.visible else map_corner.end.y

enum Mount {
	POPUP,
	MODAL,
	OVERLAY,
	BACKGROUND,
	LEFT,
	SIDE,
	SKILL,
	BASE,
	ROOT,
}

func mount(panel: Node, kind: Mount, dismiss: Callable = Callable()) -> void:
	match kind:
		Mount.BASE:
			base.add_child(panel)
		Mount.ROOT:
			add_child(panel)
		_:
			var control := panel as Control
			assert(control != null, "Hud.mount(%s, %s) needs a Control" % [panel.name, Mount.find_key(kind)])
			match kind:
				Mount.POPUP:
					add_popup(control)
				Mount.MODAL:
					add_popup(control, true)
				Mount.OVERLAY:
					if control is PromptField:
						prompt_field = control as PromptField
						prompt_field.visibility_changed.connect(queue_layout)
						prompt_field.minimum_size_changed.connect(queue_layout)
					add_overlay(control)
				Mount.BACKGROUND:
					log_layer.add_child(control)
				Mount.LEFT:
					add_left_panel(control)
				Mount.SIDE:
					add_side_panel(control)
				Mount.SKILL:
					add_skill(control)
	if dismiss.is_valid() and panel is Control:
		DialogStack.join(panel as Control, dismiss)

func singleton(script: GDScript, kind: Mount = Mount.ROOT) -> Node:
	assert(kind == Mount.BASE or kind == Mount.ROOT, "a singleton stands at BASE or ROOT")
	var parent: Node = base if kind == Mount.BASE else self
	var found: Node = parent.get_node_or_null(NodePath(script.get_global_name()))
	if found == null:
		found = script.new()
		found.set("hud", self)
		mount(found, kind)
	return found

func fight_keys() -> FightKeys:
	return singleton(FightKeys) as FightKeys

func notice() -> ActionNotice:
	return singleton(ActionNotice, Mount.BASE) as ActionNotice

func show_status(words: String, colour: String, bold: bool = false) -> void:
	if words.is_empty():
		notice().say("", ActionNotice.STATUS_SECONDS, HudStyle.ink(null, &"text"), true, false)
		return
	var tint: Color = HudStyle.told(colour, HudStyle.ink(null, &"text")) if not colour.is_empty() else HudStyle.ink(null, &"text")
	notice().say(words, ActionNotice.STATUS_SECONDS, tint, true, bold)

func group_calls() -> GroupCalls:
	return singleton(GroupCalls, Mount.BASE) as GroupCalls

func ensure_popup_layer() -> void:
	if popup_layer == null:
		popup_layer = CanvasLayer.new()
		popup_layer.name = "PopupLayer"
		popup_layer.layer = POPUP_LAYER
		add_child(popup_layer)

func add_left_panel(panel: Control) -> void:
	base.add_child(panel)
	left_side.append(panel)
	panel.visibility_changed.connect(func() -> void: layout())
	if is_inside_tree():
		layout.call_deferred()

func add_side_panel(panel: Control) -> void:
	base.add_child(panel)
	side.append(panel)
	panel.set_meta(WindowFrame.ABOVE_BARS, true)
	WindowFrame.adopt(panel, layout)
	panel.visibility_changed.connect(func() -> void: layout())
	if is_inside_tree():
		layout.call_deferred()

func add_skill(control: Control) -> void:
	skills.add_child(control)
	control.visibility_changed.connect(func() -> void:
		refresh_skills()
		layout())
	refresh_skills()
	if is_inside_tree():
		layout.call_deferred()

func refresh_skills() -> void:
	skills.visible = any_visible(skills)
	left_row.visible = any_visible(left_row)
	cell_row.visible = skill_buttons.visible or spell_buttons.visible
	selected_row.visible = target.visible or quick.visible
	fight_row.visible = any_visible(fight_row)
	bars.visible = left_row.visible or fight_row.visible or orders.visible

static func any_visible(box: Node) -> bool:
	for child: Node in box.get_children():
		if child is Control and (child as Control).visible:
			return true
	return false

func queue_layout() -> void:
	if is_inside_tree():
		_layout_once.request()

func bind_reactions(table: Reactions, console_panel: ConsolePanel, feed: CommsFeed) -> void:
	reactions = table
	reaction_places.console = console_panel
	if feed != null:
		feed.reactions = table
		reaction_places.comms = feed.on_placed

func bind_bars(targets: TargetState, vitals: CharVitals, sheet: CharSheet, char_modes: CharModes,
		group_state: GroupState, send: Callable, session_gate: SessionGate, quiet: QuietRead = null) -> void:
	target.bind(targets, send, session_gate, group_state)
	marker.bind(targets)
	group.timer_sheet = sheet
	group.bind_fight(targets)
	if not group.assist_requested.is_connected(target.request_assist):
		group.assist_requested.connect(target.request_assist)
	stats.bind(sheet, vitals, char_modes, send, session_gate, quiet)
	status_corner.bind(vitals, sheet)
	status_corner.stat.bind(sheet, stats.press_stat, effects)
	frame.wimpy_set = stats.badges.ask_wimpy
	modes.bind(char_modes, send, session_gate, func(words: String) -> void: notice().say(words, ActionNotice.SHOW_SECONDS, HudStyle.ink(null, &"text")))
	skill_buttons.bind(targets, send, session_gate)
	spell_buttons.bind(targets, send, session_gate)
	extra_buttons.bind(targets, send, session_gate)
	for row: ActionButtons in [skill_buttons, spell_buttons, extra_buttons]:
		row.effort_source = stats.effort_for_cast
		row.effort_mode_of = action_bar.spell_effort_of
		row.door_source = doors.command_word
	if not stats.effort_changed.is_connected(_refresh_slot_rows):
		stats.effort_changed.connect(_refresh_slot_rows)
	if _bound_targets != null and _bound_targets != targets:
		if _bound_targets.selection_changed.is_connected(_refresh_slot_rows):
			_bound_targets.selection_changed.disconnect(_refresh_slot_rows)
		if _bound_targets.target_changed.is_connected(_refresh_slot_rows_bare):
			_bound_targets.target_changed.disconnect(_refresh_slot_rows_bare)
	_bound_targets = targets
	if targets != null:
		if not targets.selection_changed.is_connected(_refresh_slot_rows):
			targets.selection_changed.connect(_refresh_slot_rows)
		if not targets.target_changed.is_connected(_refresh_slot_rows_bare):
			targets.target_changed.connect(_refresh_slot_rows_bare)
	fight_keys().bind(bindings, target, stats.badges, skill_buttons, spell_buttons, targets, session_gate, extra_buttons)
	orders.bind(targets, send, session_gate, group_state, group)
	orders.bind_keys(bindings)
	doors.bind(send, session_gate, null, quick)
	doors.chars = targets.chars if targets != null else null
	variables.bind(targets, doors, session_gate)
	smart.bind(self, targets, send, session_gate, group_state)
	effects.flags.bind(vitals, sheet, group_state, session_gate)
	effects.bind(sheet.affects if sheet != null else null, spell_buttons, send, session_gate)
	notices.bind(sheet.affects if sheet != null else null, icons, sheet.needs if sheet != null else null, session_gate,
		reaction_places.warn)
	notices.timer_of = effects.countdown

func _refresh_slot_rows(_ignored: Variant = null) -> void:
	_refresh_slot_rows_bare()

func _refresh_slot_rows_bare() -> void:
	for row: ActionButtons in [skill_buttons, spell_buttons, extra_buttons]:
		if row != null:
			row.refresh()
	if frame != null:
		var self_picked: bool = _bound_targets != null and _bound_targets.selection_kind() == TargetState.KIND_SELF
		if frame.chosen != self_picked:
			frame.chosen = self_picked
			frame.queue_redraw()

func bind_profiles(store: ProfileStore) -> void:
	if store == null:
		return
	var keepers: Array[Callable] = [group.open_profile, stats.badges.open_profile, skill_buttons.open_profile,
			spell_buttons.open_profile, extra_buttons.open_profile, effects.open_profile]
	for keeper: Callable in keepers:
		if not store.profile_opened.is_connected(keeper):
			store.profile_opened.connect(keeper)
		if not store.opened.is_empty():
			keeper.call(store, store.opened)

func bind_actions(model: ActionModel, session_gate: SessionGate) -> void:
	target.bind_actions(model)
	skill_buttons.bind_actions(model)
	spell_buttons.bind_actions(model)
	extra_buttons.bind_actions(model)
	orders.bind_actions(model)
	doors.bind_actions(model)
	smart.bind_actions(model)
	effects.bind_actions(model)
	notice().bind(model, session_gate)

func bind_items(items: NeedOffers.CharItemsScript, here: NeedOffers.RoomContentsScript, fixed: FixedObjects) -> void:
	needs.bind(quick, effects.flags, items, here, fixed)
	if not effects.refreshed.is_connected(needs.sync):
		effects.refreshed.connect(needs.sync)

func bind_pk(switch: PkSwitch) -> void:
	if switch == null:
		return
	if pk_pill == null:
		pk_pill = PkPill.attach(self, switch)
	else:
		pk_pill.bind(switch)
	target.bind_pk(switch)
	group_calls().offers.bind_pk(switch, self)

func add_popup(panel: Control, blocking: bool = false) -> void:
	ensure_popup_layer()
	windows.take(panel, blocking)

func add_overlay(panel: Control) -> void:
	ensure_popup_layer()
	popup_layer.add_child(panel)

func set_map_large(on: bool) -> void:
	if on == map_large:
		return
	map_large = on
	top.layer = 2 if on else 3
	menu_layer.layer = 3 if on else 2
	layout()

func bind_avatar(source: AvatarState) -> void:
	var show := func() -> void: frame.set_state(source.player())
	source.changed.connect(show)
	show.call()
	group.bind_avatar(source)

func layout(size: Vector2 = Vector2.ZERO) -> void:
	if size == Vector2.ZERO:
		if not is_inside_tree():
			return
		size = get_viewport().get_visible_rect().size
	FrameBudget.begin(&"hud.layout")
	screen = size
	var margin: float = MARGIN
	frame.layout_for(hero_portrait(size.y), hero_bars(size.y))
	frame_bottom = EDGE_PAD + frame.size.y
	info.fit_description(room_most())
	var height: float = dock_height(size)
	var dock_top: float = dock_bottom() - height
	var left_edge: float = margin
	var left_top: float = margin
	for panel: Control in left_side:
		if not panel.visible:
			continue
		var width: float = panel.get_combined_minimum_size().x
		panel.position = Vector2(left_edge, left_top)
		panel.size = Vector2(width, maxf(dock_top - margin - left_top, 160.0))
		left_edge += width + margin
	var free_left: bool = left_edge <= margin

	var room_width: float = room_card_width()
	info.position = Vector2(0.0, frame_bottom + EDGE_PAD)
	info.size.x = room_width
	var room_floor: float = maxf(dock_top - EDGE_PAD - info.position.y, 80.0)
	var target: float = room_target()
	if target > room_height_now or not info.autoresize:
		room_height_now = target
	room_height_now = clampf(room_height_now, info.get_combined_minimum_size().y, maxf(room_floor, info.get_combined_minimum_size().y))
	info.size = Vector2(room_width, room_height_now)
	var covered: bool = transcript_covers_screen()
	info.visible = free_left and not covered

	frame.position = Vector2(frame_left() if free_left else left_edge + margin, EDGE_PAD)
	frame.visible = free_left
	place_top_strip(size)
	var over: Rect2 = frame.get_rect().intersection(info.get_rect())
	info.set_cover(Rect2(over.position - info.position, over.size) if free_left and over.has_area() else Rect2())
	var log_width: float = window_width(0.0 if log_auto else log_width_share, LOG_SHARE, screen.x * 0.45)
	if console != null and console.expanded:
		log_width = reader_width(size, log_width) if reader_auto or reader_width_share <= 0.0 else window_width(reader_width_share, LOG_SHARE, screen.x * READER_SHARE)
	if console != null:
		console.position = Vector2(INSET, dock_top)
		console.size = Vector2(log_width, height)
		if console.expanded and console.visible and free_left and not covered and not reader_auto and reader_height_share <= 0.0:
			keep_view_size()
	var log_right: float = INSET + log_width if console != null and console.visible and not covered else left_edge
	grip.cover(INSET, dock_top, log_width)
	grip.visible = console != null and console.visible and not covered
	DockGrip.place_edges(room_grips, info.get_rect(), false, info.visible)
	DockGrip.place_edges(log_grips, console.get_rect() if console != null else Rect2(), true, grip.visible)

	var corner_width: float = corner_room(log_right, covered)
	status_corner.size = size
	status_corner.place_rows(Rect2(right_edge(size) - corner_width, 0.0, corner_width, size.y - BOTTOM_INSET), size.x - EDGE_PAD)
	var menu_bottom: float = menu_back.get_rect().end.y + GAP_BELOW_MENU
	map_row.visible = minimap.visible and not map_large
	art_corner.visible = map_row.visible and info.art_thumb.visible
	var row_size: Vector2 = map_row.get_combined_minimum_size()
	var row_gap: float = MARGIN if row_size.y > 0.0 else 0.0
	var clock_row: float = map_clock.get_combined_minimum_size().y + HudStyle.GAP_ROW if map_row.visible and map_clock.visible else 0.0
	var stats_top: float = status_corner.minimap_floor() - (row_size.y + row_gap + clock_row if map_row.visible else 0.0)
	var awareness_right: float = maxf(room_panel_rect().end.x, frame.get_rect().end.x if frame.visible else 0.0)
	map_corner = minimap.corner_rect(Vector2(size.x - strip_reserve(), size.y), menu_bottom, stats_top - MARGIN, awareness_right + REGION_GAP)
	var default_map_side: float = Minimap.default_side(size.y)
	map_row.size = row_size
	map_row.position = Vector2(map_corner.end.x - row_size.x, map_corner.end.y + clock_row + row_gap)
	status_corner.place_upper(under_map() + MARGIN)
	var notice_left: float = frame.get_rect().end.x + margin
	highlight_notice.position = Vector2(notice_left, below_line(maxf(frame.position.y, GAME_TIME_HEIGHT + 6.0)))
	highlight_notice.size = Vector2(maxf(minf(460.0, map_corner.position.x - margin - notice_left), 0.0), HighlightNotice.height_for())
	var corner_left: float = status_corner.left()
	var corner_top: float = status_corner.top()

	var bar_left: float = log_right + margin
	var bar_width: float = corner_left - margin - bar_left
	bottom_span = Vector2(bar_left, corner_left - margin)
	var bar_height: float = place_bars(bar_width, bar_width * 0.5 if covered else size.x * 0.5 - bar_left)
	bars.position = Vector2(bar_left, size.y - BOTTOM_INSET - bar_height)
	if covered:
		place_transcript(Rect2(Vector2.ZERO, size), left_edge, minf(map_corner.position.x, corner_left) - margin,
			below_line(top_strip.get_rect().end.y + EDGE_PAD),
			size.y - BOTTOM_INSET - (bar_height if bars.visible else 0.0) - margin)
	Nameplate.covered = Rect2(bars.position + fight_row.position, fight_row.size).grow(4.0) if bars.visible and fight_row.visible else Rect2()
	var bars_top: float = bars.position.y if bars.visible else size.y - BOTTOM_INSET

	var group_left: float = awareness_right + REGION_GAP
	var group_width: float = maxf(map_corner.position.x - REGION_GAP - group_left, 0.0)
	var group_top: float = top_strip.get_rect().end.y + EDGE_PAD
	var band_bottom: float = bars_top - margin
	if group.view.across():
		var lowered: float = below_line(group_top) - group_top
		group_top += lowered
		band_bottom = minf(maxf(map_corner.end.y, frame.get_rect().end.y) + lowered, band_bottom)
	group.place(Vector2(group_left, group_top), group_width, band_bottom)
	group.visible = frame.visible and group_shown

	var side_top: float = under_map() + margin
	var side_bottom: float = minf(corner_top, bars_top) - margin
	var edge: float = right_edge(size)
	for panel: Control in side:
		if not panel.visible:
			continue
		var width: float = panel.get_combined_minimum_size().x
		panel.position = Vector2(edge - width, side_top)
		panel.size = Vector2(width, maxf(side_bottom - side_top, 120.0))
		if WindowFrame.kept(panel):
			WindowFrame.settle(panel, layout)
			continue
		edge -= width + margin

	if map_large:
		var map_size: Vector2 = size * LARGE_MAP_SHARE
		minimap.place(Rect2((size - map_size) * 0.5, map_size),
			true, default_map_side / float(Minimap.RADIUS * 2 + 1) * Minimap.LARGE_SCALE)
	else:
		minimap.place(map_corner, false)
	compass.size = Vector2(HudStyle.HIT, HudStyle.HIT)
	compass.position = map_corner.position + Vector2(2.0, 0.0)
	compass.visible = minimap.visible and not map_large and map_corner.size.x >= compass.size.x + 12.0
	compass.queue_redraw()
	map_tools.visible = map_row.visible
	map_tools.size = map_tools.get_combined_minimum_size()
	map_tools.position = Vector2(right_edge(size) - map_tools.size.x, map_corner.position.y)
	place_clock()
	toolbox.size = toolbox.get_combined_minimum_size()
	var toolbox_foot: float = system.position.y if system.visible else size.y - BOTTOM_INSET
	toolbox.position = Vector2(size.x - EDGE_PAD - toolbox.size.x, toolbox_foot - HudStyle.GAP_LIST_ROW - toolbox.size.y)
	var strip_top: float = (bars_top if bars.visible else size.y - BOTTOM_INSET) - STRIP_GAP - QuickStrip.HEIGHT
	strip.place(Rect2(size.x * 0.5 - default_map_side * 0.5, strip_top, default_map_side, QuickStrip.HEIGHT), map_large or covered)

	var message_width: float = clampf(size.x * 0.32, 260.0, 560.0)
	var message_top: float = size.y * 0.45
	var message_left: float = (size.x - message_width) * 0.5
	if console != null and console.visible and console.expanded and message_left < log_right + margin:
		var message_right: float = message_left + message_width
		message_left = log_right + margin
		message_width = maxf(message_right - message_left, 160.0)
	messages.position = Vector2(message_left, message_top)
	messages.size = Vector2(message_width, maxf(strip_top - margin - size.y * MESSAGE_LIFT - message_top, 40.0))

	crosshair.centre_on(size * 0.5)
	var top_band: float = maxf(frame.get_rect().end.y if frame.visible else EDGE_PAD,
		map_corner.position.y + minf(map_corner.size.y, default_map_side))
	var free_bottom: float = action_rest_top()
	free_rect = Rect2(left_edge, top_band, size.x - margin - left_edge, maxf(free_bottom - margin - top_band, 40.0))
	windows.place_all()
	place_text_overlays(log_right, corner_left, bars_top, awareness_right)
	grounds.refresh()
	place_door_actions()
	laid_out.emit()
	FrameBudget.end(&"hud.layout")

func stats_width() -> float:
	return clampf(screen.x * CORNER_SHARE, 240.0, 420.0)

func corner_room(log_right: float, covered: bool) -> float:
	var least: float = maxf(stats_width() - strip_reserve(), minf(240.0, stats_width()))
	if covered:
		return least
	var before_cells: float = left_row.get_combined_minimum_size().x + 12.0 if left_row.visible else 0.0
	var row_start: float = log_right + MARGIN + before_cells
	var row_limit: float = right_edge(screen) - MARGIN
	var line_width: float = cells_width(line_cells())
	if row_start + line_width > row_limit - least:
		line_width = cells_width()
	var cells_end: float = maxf(row_start + line_width, screen.x * 0.5 + line_width * 0.5)
	var wanted: float = minf(screen.x * CORNER_WIDE_SHARE, CORNER_WIDEST) - strip_reserve()
	var wide: float = maxf(least, minf(wanted, row_limit - cells_end))
	var line: float = action_line_width()
	corner_yields = line > 0.0 and (corner_yields or line > row_limit - wide - row_start)
	return least if corner_yields else wide

func action_line_width() -> float:
	if not target.visible:
		return quick.full_width() if quick.visible else 0.0
	return target.full_width() + (float(selected_row.get_theme_constant("separation")) + quick.full_width() if quick.visible else 0.0)

func line_cells() -> int:
	return CELLS_EACH * 2 + (extra_buttons.cell_children().size() if extra_buttons.visible else 0)

static func cells_width(count: int = CELLS_EACH * 2) -> float:
	return ActionButtons.CELL_SIZE * count + ActionButtons.CELL_GAP * (count - 1)

func corner_region(least: Vector2) -> Rect2:
	var area: Rect2 = window_area()
	var ceiling: float = maxf(under_map() + MARGIN, area.position.y)
	var extent := Vector2(maxf(stats_width(), least.x), clampf(area.end.y - ceiling, least.y, CORNER_WINDOW_TALL))
	return Rect2(area.end - extent, extent)

func place_clock() -> void:
	map_clock.size = map_clock.get_combined_minimum_size()
	if map_row.visible:
		map_clock.position = Vector2(map_corner.end.x - EDGE_PAD - map_clock.size.x, map_corner.end.y + HudStyle.GAP_ROW)
	else:
		map_clock.position = Vector2(right_edge(screen) - map_clock.size.x, top_strip.get_rect().end.y + HudStyle.GAP_ROW)

func place_top_strip(size: Vector2) -> void:
	var pregame_size: Vector2 = pregame_bar.get_combined_minimum_size()
	if sound_strip.visible:
		pregame_size.y = maxf(pregame_size.y, sound_strip.get_combined_minimum_size().y)
	var inset: float = EDGE_PAD + HudStyle.GAP_ROW
	pregame_bar.size = pregame_size
	pregame_bar.position = Vector2(size.x - inset - pregame_size.x, inset)
	if pregame_bar.visible:
		top_strip.place(pregame_bar.position.x - EDGE_PAD, pregame_bar.position.y, pregame_size.y)
	else:
		top_strip.place(size.x - EDGE_PAD, TopStrip.TOP, GAME_TIME_HEIGHT)
	transcript_chip.size = transcript_chip.get_combined_minimum_size()
	transcript_chip.position = Vector2(top_strip.position.x - HudStyle.GAP - transcript_chip.size.x, top_strip.position.y)
	var backing: Rect2 = top_strip.get_rect()
	if pregame_bar.visible:
		backing = (backing.merge(pregame_bar.get_rect()) if backing.has_area() else pregame_bar.get_rect()).grow(HudStyle.GAP_ROW)
	else:
		backing = backing.grow_individual(6.0, 1.0, 6.0, 1.0)
	menu_back.position = backing.position
	menu_back.size = backing.size
	menu_back.add_theme_stylebox_override("panel", _menu_panel_empty if top_strip.status.visible else _menu_panel_pregame)

func place_text_overlays(log_right: float, corner_left: float, bars_top: float, awareness_right: float) -> void:
	var top_bar_end: float = top_strip.get_rect().end.y + EDGE_PAD
	var pill_bottom: float = strip.position.y - MARGIN if strip.visible else bars_top - MARGIN
	if is_instance_valid(track_pill) and track_pill.visible:
		var pill_cap: float = minf(maxf(corner_left - log_right - 2.0 * MARGIN, 320.0), 620.0)
		if track_pill.has_method("fit_width"):
			track_pill.call("fit_width", pill_cap)
		var pill_min: Vector2 = track_pill.get_combined_minimum_size()
		var pill_w: float = minf(pill_min.x, pill_cap)
		var pill_h: float = pill_min.y
		var pill_x: float = clampf(screen.x * 0.5 - pill_w * 0.5, log_right + MARGIN, maxf(log_right + MARGIN, corner_left - MARGIN - pill_w))
		track_pill.position = Vector2(roundf(pill_x), roundf(pill_bottom - pill_h))
		track_pill.size = Vector2(roundf(pill_w), roundf(pill_h))
		pill_bottom = track_pill.position.y - MARGIN
	if is_instance_valid(skill_intel):
		skill_intel.set_covered(transcript_covers_screen())
		if skill_intel.visible:
			var intel_area: Rect2 = window_area()
			var comms_rect: Rect2 = Rect2(comms_drawer.position, comms_drawer.size) if is_instance_valid(comms_drawer) and comms_drawer.visible else Rect2()
			skill_intel.place_at_default(SkillIntelWindow.anchored_rect(intel_area, skill_intel.preferred_size(), MARGIN, comms_rect))
	if is_instance_valid(prompt_field) and prompt_field.visible:
		var bottom_offset: float = PromptField.DEFAULT_BOTTOM_OFFSET
		var shift_x: float = 0.0
		var prompt_min: Vector2 = prompt_field.get_combined_minimum_size()
		var prompt_rect := Rect2(Vector2((screen.x - prompt_min.x) * 0.5, screen.y + bottom_offset - prompt_min.y), prompt_min)
		if is_instance_valid(skill_intel) and skill_intel.visible:
			var intel_rect := Rect2(skill_intel.position, skill_intel.size)
			if prompt_rect.intersects(intel_rect):
				var above_bottom: float = intel_rect.position.y - MARGIN
				if above_bottom - prompt_min.y >= top_bar_end:
					bottom_offset = minf(bottom_offset, above_bottom - screen.y)
				elif intel_rect.position.x - MARGIN - prompt_min.x >= MARGIN:
					shift_x = intel_rect.position.x - MARGIN - prompt_min.x * 0.5 - screen.x * 0.5
				elif intel_rect.end.x + MARGIN + prompt_min.x <= window_right():
					shift_x = intel_rect.end.x + MARGIN + prompt_min.x * 0.5 - screen.x * 0.5
				else:
					bottom_offset = minf(bottom_offset, maxf(above_bottom, top_bar_end + prompt_min.y) - screen.y)
		var want_left: float = shift_x - prompt_min.x * 0.5
		var want_right: float = shift_x + prompt_min.x * 0.5
		var want_top: float = bottom_offset - prompt_min.y
		var needs_place: bool = (not is_equal_approx(prompt_field.offset_left, want_left)
			or not is_equal_approx(prompt_field.offset_right, want_right)
			or not is_equal_approx(prompt_field.offset_top, want_top)
			or not is_equal_approx(prompt_field.offset_bottom, bottom_offset)
			or not prompt_field.size.is_equal_approx(prompt_min))
		if needs_place:
			prompt_field.offset_left = want_left
			prompt_field.offset_right = want_right
			prompt_field.offset_top = want_top
			prompt_field.offset_bottom = bottom_offset
			prompt_field.reset_size()
	var banner_top: float = maxf(below_line(top_bar_end), window_top())
	for banner: Control in [unread_banner, mode_notice]:
		if not is_instance_valid(banner) or not banner.visible:
			continue
		var right_cap: float = map_corner.position.x - MARGIN if minimap.visible and not map_large else right_edge(screen)
		var max_w: float = maxf(right_cap - awareness_right - MARGIN, 240.0)
		if banner.has_method("fit_width"):
			banner.call("fit_width", max_w)
		var ban_min: Vector2 = banner.get_combined_minimum_size()
		var ban_w: float = minf(ban_min.x, max_w)
		var ban_x: float = clampf(screen.x * 0.5 - ban_w * 0.5, awareness_right + MARGIN, maxf(awareness_right + MARGIN, right_cap - ban_w))
		banner.position = Vector2(roundf(ban_x), roundf(banner_top))
		banner.size = Vector2(roundf(ban_w), roundf(ban_min.y))
		banner_top += roundf(ban_min.y) + MARGIN

func place_transcript(screen_rect: Rect2, left: float, right: float, top: float, bottom: float) -> void:
	transcript_ground.position = screen_rect.position
	transcript_ground.size = screen_rect.size
	transcript_ground.color = Color(HudStyle.ink(transcript_ground, &"surface_dense"), 1.0)
	if console == null:
		return
	console.position = Vector2(left, top)
	console.size = Vector2(maxf(right - left, 240.0), maxf(bottom - top, console.get_combined_minimum_size().y))

static func sheet_region(size: Vector2, left_edge: float, top: float) -> Rect2:
	var finish: Vector2 = (size - Vector2.ONE * MARGIN).floor().max(Vector2.ZERO)
	var start: Vector2 = Vector2(left_edge + MARGIN, top).ceil().clamp(Vector2.ZERO, finish)
	return Rect2(start, finish - start)

func action_rest_top() -> float:
	var rows: float = 2.0 if cell_row.vertical else 1.0
	if extra_buttons.visible and extra_buttons.get_parent() == fight_row:
		rows += float(extra_buttons.row_count())
	var resting: float = rows * skill_buttons.cell_side + (rows - 1.0) * skill_buttons.cell_gap + SELECTED_LINE
	return screen.y - BOTTOM_INSET - resting

func window_floor(from_x: float = -INF, to_x: float = INF) -> float:
	var bottom: float = screen.y - maxf(MARGIN, WindowPlace.bottom_band())
	if bars.is_visible_in_tree():
		bottom = minf(bottom, bars.position.y)
	if strip.is_visible_in_tree():
		bottom = minf(bottom, strip.position.y)
	if status_corner.is_visible_in_tree() and to_x > status_corner.left() and from_x < window_right():
		bottom = minf(bottom, status_corner.window_top())
	return bottom

func keep_dialog(window: Window, key: String) -> void:
	if WindowFrame.dialog_moved(window):
		window_rects[key] = Rect2(Vector2(window.position), Vector2(window.size))
		windows_resized.emit()

func block_left(top: float = -INF, bottom: float = INF) -> float:
	var left: float = room_panel_rect().end.x
	for panel: Control in left_side:
		if panel.is_visible_in_tree():
			left = maxf(left, panel.get_rect().end.x)
	if base.visible and frame.is_visible_in_tree() and top < frame.get_rect().end.y and bottom > frame.position.y:
		left = maxf(left, frame.get_rect().end.x)
	if console != null and log_layer.visible and console.is_visible_in_tree() and not transcript_covers_screen():
		if top < console.get_rect().end.y and bottom > console.position.y:
			left = maxf(left, console.get_rect().end.x)
	return left

func window_left() -> float:
	var left: float = block_left()
	var members: Rect2 = group_band()
	if members.has_area() and not group.view.across():
		left = maxf(left, members.end.x)
	return left

func group_rect() -> Rect2:
	if not base.visible or not group.is_visible_in_tree():
		return Rect2()
	var union := Rect2()
	for part: Node in group.get_children():
		var card := part as Control
		if card == null or not card.visible or not card.get_rect().has_area():
			continue
		var at := Rect2(group.position + card.position, card.size)
		union = at if not union.has_area() else union.merge(at)
	return union

func group_band() -> Rect2:
	return group_rect() if group.at_home() else Rect2()

func window_area(_wanted: Vector2 = Vector2.ZERO, over_roster: bool = false) -> Rect2:
	return sheet_region(Vector2(screen.x - strip_reserve(), window_floor()), window_left(), window_top(over_roster))

func above_floor(placed: Rect2) -> Rect2:
	var floor_y: float = window_floor() - MARGIN
	if placed.end.y <= floor_y:
		return placed
	var ceiling: float = WindowPlace.top_band() + MARGIN if WindowPlace.top_band() > 0.0 else 0.0
	return Rect2(Vector2(placed.position.x, maxf(floor_y - placed.size.y, ceiling)), placed.size)

func dialog_region(wanted: Vector2 = Vector2.ZERO, over_roster: bool = false) -> Rect2:
	return window_area(wanted, over_roster)

func window_top(over_roster: bool = false) -> float:
	var top: float = maxf(MARGIN, menu_back.get_rect().end.y + GAP_BELOW_MENU)
	if WindowPlace.top_band() > 0.0:
		top = maxf(top, WindowPlace.top_band() + MARGIN)
	var members: Rect2 = group_band()
	if members.has_area() and group.view.across() and not over_roster:
		top = maxf(top, members.end.y + MARGIN)
	return top

func below_line(top_y: float) -> float:
	return maxf(top_y, WindowPlace.top_band() + GAP_BELOW_MENU) if WindowPlace.top_band() > 0.0 else top_y

func loading_slot() -> Rect2:
	var top_y: float = top_strip.get_rect().end.y + GAP_BELOW_MENU if top_strip.status.visible else MARGIN
	var left: float = maxf(room_panel_rect().end.x, frame.get_rect().end.x if base.visible and frame.is_visible_in_tree() else 0.0) + MARGIN
	var right: float = (shown_map().position.x if shown_map().has_area() and not map_large else screen.x - strip_reserve()) - MARGIN
	var members: Rect2 = group_band()
	if members.has_area() and not group.view.across():
		left = maxf(left, members.end.x + MARGIN)
	return Rect2(left, top_y, maxf(right - left, 0.0), 0.0)

func roster_across() -> bool:
	return group_band().has_area() and group.view.across()

func shown_map() -> Rect2:
	return map_corner if minimap.visible and top.visible else Rect2()

func room_panel_rect() -> Rect2:
	return info.get_rect() if info.visible and base.visible else Rect2()

func full_dialog_region() -> Rect2:
	return window_area()

func settings_region() -> Rect2:
	var left: float = 0.0
	for panel: Control in left_side:
		if panel.is_visible_in_tree():
			left = maxf(left, panel.get_rect().end.x)
	if base.visible and frame.is_visible_in_tree():
		left = maxf(left, frame.get_rect().end.x)
	var members: Rect2 = group_band()
	if members.has_area() and not group.view.across():
		left = maxf(left, members.end.x)
	var bottom: float = screen.y - maxf(MARGIN, WindowPlace.bottom_band())
	if bars.is_visible_in_tree():
		bottom = minf(bottom, bars.position.y)
	if strip.is_visible_in_tree():
		bottom = minf(bottom, strip.position.y)
	return sheet_region(Vector2(screen.x - strip_reserve(), bottom), left, window_top())

func place_door_actions() -> void:
	if not doors.visible:
		return
	var area: Rect2 = full_dialog_region()
	var anchor: Rect2 = variables.get_global_rect()
	var right: float = minf(anchor.end.x, area.end.x)
	var wanted: Vector2 = doors.get_combined_minimum_size()
	var width: float = minf(maxf(wanted.x, variables.size.x), area.size.x)
	var above: float = minf(area.end.y, anchor.position.y - EDGE_PAD)
	doors.size = Vector2(width, minf(wanted.y, maxf(above - area.position.y, 0.0)))
	doors.position = Vector2(maxf(area.position.x, right - doors.size.x), maxf(area.position.y, above - doors.size.y))

func place_bars(width: float, middle: float) -> float:
	var left_size: Vector2 = left_row.get_combined_minimum_size()
	var least: float = left_size.x + 12.0 if left_row.visible else 0.0
	var most: float = width
	var fight_width: float = fit_fight_row(maxf(most - least, 0.0), 2.0 * minf(middle - least, most - middle))
	var fight_size := Vector2(fight_width, fight_row.get_combined_minimum_size().y)
	var height: float = 0.0
	for box: Control in [left_row, fight_row]:
		if box.visible:
			height = maxf(height, box.get_combined_minimum_size().y)
	if orders.visible:
		var line_room: float = 0.0 if selected_row.visible else target.get_combined_minimum_size().y + float(fight_row.get_theme_constant("separation"))
		var order_lift: float = (fight_size.y + line_room if fight_row.visible else 0.0) + ORDER_GAP
		var row_least: float = left_size.x + 12.0 if left_row.visible and left_size.y > order_lift else 0.0
		var order_size: Vector2 = orders.get_combined_minimum_size()
		height = maxf(height, order_lift + order_size.y)
		orders.size = order_size
		orders.position = Vector2(clampf(middle - order_size.x * 0.5, row_least, maxf(row_least, width - order_size.x)),
			height - order_lift - order_size.y)
	left_row.size = left_size
	left_row.position = Vector2(0.0, height - left_size.y)
	fight_row.size = fight_size
	fight_row.position = Vector2(clampf(middle - fight_size.x * 0.5, least, maxf(least, most - fight_size.x)), height - fight_size.y)
	bars.size = Vector2(width, height)
	return height

func fit_fight_row(room: float, line_room: float = INF) -> float:
	var visible_rows: Array[ActionButtons] = []
	var total_cells: int = 0
	for row: ActionButtons in [skill_buttons, spell_buttons]:
		if row.visible:
			visible_rows.append(row)
			total_cells += row.places
	var chosen_side: float = ActionButtons.CELL_SIZE
	var chosen_gap: float = ActionButtons.CELL_GAP
	if total_cells > 0:
		var full_need: float = float(total_cells) * ActionButtons.CELL_SIZE + float(maxi(total_cells - 1, 0)) * ActionButtons.CELL_GAP
		if room >= full_need:
			cell_row.vertical = false
		else:
			chosen_gap = ActionButtons.MIN_CELL_GAP
			var single_fit: float = floorf((room - float(maxi(total_cells - 1, 0)) * chosen_gap) / float(total_cells))
			if single_fit >= ActionButtons.MIN_CELL_SIZE:
				cell_row.vertical = false
				chosen_side = clampf(single_fit, ActionButtons.MIN_CELL_SIZE, ActionButtons.CELL_SIZE)
			else:
				cell_row.vertical = true
				var half_cells: int = maxi(skill_buttons.places if skill_buttons.visible else 0, spell_buttons.places if spell_buttons.visible else 0)
				var half_fit: float = floorf((room - float(maxi(half_cells - 1, 0)) * chosen_gap) / float(maxi(half_cells, 1)))
				chosen_side = clampf(half_fit, ActionButtons.MIN_CELL_SIZE, ActionButtons.CELL_SIZE)
		cell_row.add_theme_constant_override("separation", int(chosen_gap))
		for row: ActionButtons in [skill_buttons, spell_buttons, extra_buttons]:
			row.set_cell_size(chosen_side, chosen_gap)
	skill_buttons.set_wrap_columns(0)
	spell_buttons.set_wrap_columns(0)
	if extra_buttons.visible:
		var extra_count: int = extra_buttons.cell_children().size()
		var extra_need: float = float(extra_count) * chosen_side + float(maxi(extra_count - 1, 0)) * chosen_gap
		if extra_count > 0 and extra_need > room:
			var fit_cols: int = maxi(1, int(floorf((room + chosen_gap) / maxf(chosen_side + chosen_gap, 1.0))))
			var wrap_rows: int = ceili(float(extra_count) / float(fit_cols))
			extra_buttons.set_wrap_columns(ceili(float(extra_count) / float(wrap_rows)))
		else:
			extra_buttons.set_wrap_columns(0)
	else:
		extra_buttons.set_wrap_columns(0)
	var one_line: bool = false
	if cell_row.visible and not cell_row.vertical and extra_buttons.visible:
		var line_cells: int = total_cells + extra_buttons.cell_children().size()
		one_line = float(line_cells) * chosen_side + float(maxi(line_cells - 1, 0)) * chosen_gap <= room
	var home: BoxContainer = cell_row if one_line else fight_row
	if extra_buttons.get_parent() != home:
		extra_buttons.reparent(home, false)
	var cells: float = cell_row.get_combined_minimum_size().x if cell_row.visible else 0.0
	if extra_buttons.visible and not one_line:
		cells = maxf(cells, extra_buttons.get_combined_minimum_size().x)
	var line: float = target.full_width() if target.visible else 0.0
	var gap: float = float(selected_row.get_theme_constant("separation"))
	var wanted: float = line
	selected_row.vertical = false
	if quick.visible:
		var beside: float = wanted + gap if target.visible else 0.0
		if not selected_row.vertical and beside + quick.least_width() > room:
			selected_row.vertical = true
		quick.fit(room if selected_row.vertical else room - beside)
		var quick_width: float = quick.get_combined_minimum_size().x
		wanted = maxf(wanted, quick_width) if selected_row.vertical else beside + quick_width
	selected_row.visible = target.visible or quick.visible
	var width: float = clampf(maxf(cells, wanted), cells, maxf(cells, minf(room, line_room)))
	return maxf(width, fight_row.get_combined_minimum_size().x)

func reader_width(size: Vector2, resting: float) -> float:
	var one_row: float = cells_width()
	var line: float = cells_width(line_cells())
	var cells: float = one_row if size.x * 0.5 - one_row * 0.5 - MARGIN * 2.0 > resting else one_row * 0.5
	if size.x * 0.5 - line * 0.5 - MARGIN * 2.0 > resting:
		cells = line
	var room: float = size.x * 0.5 - cells * 0.5 - MARGIN * 2.0
	return clampf(minf(room, size.x * READER_SHARE), resting, maxf(resting, size.x * READER_SHARE))

func frame_left() -> float:
	return EDGE_PAD

func window_width(share: float, default_share: float, widest: float) -> float:
	var wanted: float = clampf(screen.x * default_share, LOG_MIN, LOG_MAX) if share <= 0.0 else screen.x * share
	var least: float = minf(LOG_MIN, screen.x * 0.4)
	return clampf(wanted, least, maxf(least, widest))

func room_card_width() -> float:
	if room_width_share > 0.0:
		return window_width(room_width_share, ROOM_SHARE, room_widest())
	return clampf(info.prose_card_width(), minf(ROOM_MIN, screen.x * 0.45), window_width(0.0, LOG_SHARE, screen.x * 0.45))

func room_widest() -> float:
	var right: float = right_edge(screen)
	if minimap.visible and not map_large:
		right = minf(right, screen.x - strip_reserve() - minimap.wanted_width(screen.y))
	var edge: float = right_edge(screen)
	for panel: Control in side:
		if panel.visible:
			edge -= panel.get_combined_minimum_size().x + MARGIN
	return minf(right, edge) - REGION_GAP - info.position.x

func resize_room(point: Vector2, axes: Vector2) -> void:
	if axes.x != 0:
		room_width_share = window_width(maxf(point.x, 1.0) / screen.x, ROOM_SHARE, room_widest()) / screen.x
	if axes.y != 0:
		if info.autoresize:
			info.set_autoresize(false)
			info.autoresize_toggled.emit(false)
		room_height_share = maxf(point.y - info.position.y, info.get_combined_minimum_size().y) / screen.y
	layout()

func auto_size_room(axes: Vector2) -> void:
	if axes.x != 0:
		room_width_share = 0.0
	info.set_autoresize(true)
	info.autoresize_toggled.emit(true)
	layout()

func view_auto() -> bool:
	return console != null and console.visible and (reader_auto if console.expanded else log_auto)

func auto_sized(transcript: bool) -> bool:
	return reader_auto if transcript else log_auto

func set_auto_sized(transcript: bool, on: bool) -> void:
	if transcript:
		if not on and view_auto() and console.expanded and reader_height_share <= 0.0 and not transcript_covers_screen():
			keep_view_size()
		reader_auto = on
	else:
		log_auto = on
	layout()
	windows_resized.emit()

func auto_size_view() -> void:
	set_auto_sized(console.expanded, true)

func keep_view_size() -> void:
	var shares: Vector2 = console.size / screen
	if console.expanded:
		reader_width_share = shares.x
		reader_height_share = shares.y
	else:
		log_width_share = shares.x
		dock_share = shares.y

func size_view_by_hand() -> void:
	if not view_auto():
		return
	keep_view_size()
	if console.expanded:
		reader_auto = false
	else:
		log_auto = false

func resize_log(point: Vector2, axes: Vector2) -> void:
	size_view_by_hand()
	if axes.x != 0:
		if console != null and console.expanded:
			reader_width_share = window_width(maxf(point.x, 1.0) / screen.x, LOG_SHARE, screen.x * READER_SHARE) / screen.x
		else:
			log_width_share = window_width(maxf(point.x, 1.0) / screen.x, LOG_SHARE, screen.x * 0.45) / screen.x
	if axes.y != 0:
		drag_to(point.y)
	else:
		layout()

func dock_bottom() -> float:
	return screen.y

func dock_height(size: Vector2) -> float:
	var limits: Vector2 = dock_limits()
	var share: float = reader_height_share if console != null and console.expanded else dock_share
	return limits.y if view_auto() or share <= 0.0 else clampf(size.y * share, limits.x, limits.y)

func dock_limits() -> Vector2:
	var lowest: float = 80.0
	if console != null and console.visible:
		lowest = maxf(lowest, console.get_combined_minimum_size().y)
	var top_of: float = maxf(EDGE_PAD + 120.0, frame_bottom + EDGE_PAD * 2 + room_kept_height() if frame.visible else 0.0)
	var highest: float = dock_bottom() - top_of
	return Vector2(lowest, maxf(highest, lowest))

func room_kept_height() -> float:
	var least: float = info.get_combined_minimum_size().y
	if view_auto():
		return maxf(room_fit(), minf(room_height_now, room_most()) if info.autoresize else 0.0)
	return room_fit() if console != null and console.expanded else least

func room_fit() -> float:
	return maxf(info.get_combined_minimum_size().y, minf(room_wanted(), room_most()))

func room_most() -> float:
	var view_least: float = DOCK_HEIGHT
	if console != null and console.expanded:
		view_least = READER_LEAST if reader_auto or reader_height_share <= 0.0 else clampf(reader_height_share, DOCK_HEIGHT, READER_LEAST)
	return screen.y * (1.0 - view_least) - frame_bottom - EDGE_PAD * 2.0

func drag_to(y: float) -> void:
	if screen.y <= 0.0:
		return
	size_view_by_hand()
	var limits: Vector2 = dock_limits()
	var share: float = clampf(dock_bottom() - y, limits.x, limits.y) / screen.y
	if console != null and console.expanded:
		reader_height_share = share
	else:
		dock_share = share
	layout()

func view_lift() -> float:
	if screen.y <= 0.0:
		return 0.0
	return (screen.y * 0.5 - free_rect.get_center().y) / screen.y

func action_rows() -> Array[ActionButtons]:
	return [skill_buttons, spell_buttons, extra_buttons]

func slot_of(entry_name: String) -> int:
	for row: ActionButtons in action_rows():
		var number: int = row.slot_of(entry_name)
		if number > 0:
			return number
	return 0

func name_in_slot(number: int) -> String:
	for row: ActionButtons in action_rows():
		var found: String = row.name_in_slot(number)
		if not found.is_empty():
			return found
	return ""
