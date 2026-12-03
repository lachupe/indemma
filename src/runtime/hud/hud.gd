class_name Hud
extends Node

# Where everything drawn over the world stands: HUD v1 (docs/specs/hud-v1.md §2, the mockups in
# archive: captures/hud-v1-2026-10-10/ (git tag docs-archive-2026-10-21)), independent regions each anchored to its own corner or edge, with no
# continuous bottom panel. Sizes follow the window and the type, which does not scale:
#
#   top left      the player's frame (UnitFrame): portrait, bars and watched effects
#   below it      the room (InfoBar): prose, occupants and exits; resizable right and bottom edges
#                 the left editor panels hide the room and the frame while open
#   then          the group (GroupFrames), from the frame's right to the minimap's left
#   top right     the game menu and the magnifier (EdgeMenu, FEAT.59), right of the game time; there is no menu bar
#   top right     the minimap, above everything else, and under it the quick actions (QuickStrip) while View ›
#                 Quick actions is ticked
#   right         the editor's and the mob panel, under the minimap, while they are open, down to the lower right
#   bottom left   the transcript and command line (ConsolePanel), LOG_SHARE of the width, as tall as its top border
#                 was dragged (DOCK_HEIGHT of the height to begin with), standing on the bottom inset
#   bottom middle the action block (the bottom bars: the twelve cells, in two rows of six where one does not fit; over
#                 them the selected-variable line, the fight line and the door row; over that the followers' orders),
#                 centred on the screen, clear of the log and the lower right
#   bottom right  right-aligned, bottom up (round 3, the mockup): the system buttons (SystemButtons),
#                 the modes as bare words (mood and spellcasting: ModeBadges.use_bare()), the figures "OB 60 · DB 42 · PB 55" (StatsBar), the troubles'
#                 column up the right edge (EffectsStrip, ADR 0191) and the change notices over it
#   top center    capture and MMapper connection status
#   top right     MUME game time, above the minimap
#   free          important messages float over the world above the action block (FloatingMessages)
#   middle        a crosshair, while looking out of the character's eyes
#   overlay       the large map (M): centred at 85% of the screen in both dimensions; nothing else moves
#
# Every region stands on the window's edges (INSET, EDGE_PAD), on a ground that fades out from its corner (HudFade) or
# on none: the room's and the log's grounds are light, the lower right's almost nothing, the minimap's none.
#
# Three canvas layers keep the order: the HUD itself, then the game menu, then the minimap, so that
# neither the menu nor the window opened up can cover the minimap. The large map goes under the
# menu instead, which then opens over it as it does over the world.

## Emitted when a drag of the bottom window's top border ends, with the share of the window's
## height it now takes, so that the explorer can keep it for the next run.
signal dock_resized(share: float)
signal windows_resized
## The layout was placed again (a window resized, a panel shown or hidden): whoever fills the free region follows.
signal laid_out

## Where the regions stand from the window's edges: on them (the user, 2026-10-10: "All windows and bars should be
## attached to the window edges, not floating with some margin"). The left column and minimap touch their
## edges, their text kept off the edge by their own grounds' margins (HudFade); what has no ground of its own (the
## frames, the cells, the lower right's rows) stands EDGE_PAD in, the cells BOTTOM_INSET over the bottom edge.
const INSET: float = 0.0
const BOTTOM_INSET: float = 4.0
const EDGE_PAD: float = 8.0
## Matching default widths balance the room and transcript in the left column: the transcript's share of the
## window (LOG_*), and the room's -- the room's own default being the 80 characters of prose its card fits
## (room_card_width(), FEAT.27), ROOM_MIN the least a window may be dragged to, and the viewport's 45% the most
## (window_width()).
const ROOM_SHARE: float = 0.31
const ROOM_MIN: float = 340.0
## The room's normal height as a share of the window's, while Autoresize is off.
const ROOM_HEIGHT: float = 0.27
## Autoresize (§4): the room grows downward at once to hold what it has, up to the log's top; when it holds less it
## waits ROOM_SHRINK_WAIT and returns over ROOM_SHRINK_SECONDS (the spec's tuning start: 450 ms, 950 ms).
const ROOM_SHRINK_WAIT: float = 0.45
const ROOM_SHRINK_SECONDS: float = 0.5
## The log's width as a share of the window's, and its bounds (the spec: about 420-450 px).
const LOG_SHARE: float = 0.31
const LOG_MIN: float = 340.0
const LOG_MAX: float = 460.0
## Between the avatar and group, and between stacked regions.
const REGION_GAP: float = 16.0
## The hero's portrait as a share of UnitFrame.portrait_for() (round 4, the user: "avatar may be a little bit smaller
## and a little bit to the right on the room info window"): 88%, about 85 px where it was 97.
const HERO_SCALE: float = 0.88

## The hero's portrait side for a window `height` high.
static func hero_portrait(height: float) -> float:
	return roundf(UnitFrame.portrait_for(height) * HERO_SCALE)

## The hero's bars keep the length they had before the portrait was made smaller.
static func hero_bars(height: float) -> float:
	return roundf(UnitFrame.portrait_for(height) * UnitFrame.HERO_BARS)
## The frame's foot after the last layout (dock_limits()).
var frame_bottom: float = 0.0
## The selected-variable line (VariablesLine) over the cells.
const VARIABLES_LINE: float = VariablesLine.HEIGHT
## How much of the window's width the opened-up log (Ctrl+T) may take at most (round 3; the user, 2026-10-10: "When
## ctrl+t is pressed open a bit bigger window, at least in horizontal space as well").
const READER_SHARE: float = 0.48
## Kept for what still measures with them: the old dock's ends and the gap between its two windows.
const END_SHARE: float = 0.01
const DOCK_GAP: float = 6.0
## How long the transcript stays up after a notice written while no session is attached.
const NOTICE_SECONDS: float = 6.0
## How much of the window's height the bottom window takes until its border is dragged.
const DOCK_HEIGHT: float = 0.27
const MINIMAP: float = 0.24
const MINIMAP_MIN: float = 140.0
const MINIMAP_MAX: float = 300.0
## The expanded map occupies this share of both viewport dimensions.
const LARGE_MAP_SHARE: float = 0.85
const MARGIN: float = 12.0
## The height of one row of the lower right (the figures, the effects, the switches), and the gap between rows.
const STATUS_HEIGHT: float = HudStyle.HIT
const STATUS_GUTTER: float = 4.0
## Between the fight row and the followers' orders over it, and between the words over Flee and the orders.
const ORDER_GAP: float = 4.0
## Between the minimap and the quick actions under it.
const STRIP_GAP: float = 6.0
## Between the smart panel and the followers' orders on the upper row.
const SMART_GAP: float = 10.0
## Where the smart panel begins, left of the band's middle, as a share of the band's width: about where the fight
## row begins in a fight, and the same place whatever the fight row holds, so that the eye finds it.
const SMART_REACH: float = 0.36
## The lower right's width as a share of the window's: the effects' and the figures' rows.
const CORNER_SHARE: float = 0.22
## The selected-variable line's height over the cells (the fight line, the door row), kept out of free_rect whether
## it shows or not.
const SELECTED_LINE: float = 30.0
## Room kept under the minimap for the game's time (slice 5).
const GAME_TIME_HEIGHT: float = 20.0
## The skill block's cells for each of the skills' and the spells' rows: twelve together (docs/specs/hud-v1.md §9).
const CELLS_EACH: int = 6
## Above the minimap's layer, for the windows add_popup() takes in.
const POPUP_LAYER: int = 4

var base := CanvasLayer.new()
var gate := MapGate.new() # FEAT.219: the map is drawn only while a character is in the game
var log_layer := CanvasLayer.new() # the transcript and its borders, apart from `base` so MapGate can let it through (LOGIN_TRANSCRIPT)
var menu_layer := CanvasLayer.new()
var top := CanvasLayer.new()
var info := InfoBar.new()
var menu := EdgeMenu.new()
## Whether the group's column stands under the player's frame (View › Group frames): the one switch for
## the whole column, where a frame's own menu hides one member.
var group_shown: bool = true
## The keys and short notes of the HUD's controls, drawn as small bubbles only while Alt has been held
## (KeyHints): buttons carry no key labels of their own.
var hints := KeyHints.new()
var hints_layer := CanvasLayer.new()
## The one resolver of every key and click (InputBindings, FEAT.365): which command a key is, which key a command is on.
## Laid by MainMenu.load_key_layers(); as shipped until then.
var bindings: InputBindings = InputBindings.as_shipped()
var minimap := Minimap.new()
## The palette every HUD component and the minimap take their colours from (docs/specs/hud-v1.md §3): a change
## rewrites the project theme's HUD variations, tells every control and drops the minimap's cached tiles.
var palette := HudPalette.new()
## The generated spell, skill and effect pictures (assets/ui/generated/v1), for the action cells and the effects.
var icons := HudIcons.new()
## The player's frame, top left: the pools, the name and level, the experience line.
var frame := UnitFrame.new()
## The group's column under the player's frame (TODO 8.1 phase 2).
var group := GroupFrames.new()
## The bottom bars above the bottom window (TODO 11.7): a band as wide as the window, as tall as its
## tallest part, holding the left corner, the fight row in the middle and the right corner, each
## placed by place_bars(). Hidden, taking no room, while all three are.
var bars := Control.new()
## Bottom left: the controls features add (add_skill()).
var left_row := HBoxContainer.new()
## The status line's left group, at the transcript's left edge: the switches with their state.
var modes := ModeLetters.new()
## The controls features add to the left corner, such as the inventory's bag; shown while any is.
var skills := HBoxContainer.new()
## The middle: skill buttons, the fight line, spell buttons.
## HUD v1: a column, the fight line (TargetBar: the target and Flee, Hit, Assist) over the block of twelve skill
## and spell cells (cell_row), the skills' six then the spells' six (ActionButtons.use_cells()).
var fight_row := VBoxContainer.new()
## The selected-variable line over the cells (docs/specs/hud-v1.md §2, §9; the mockup's "Target: big orc  Door:
## barndoor n"): the fight line and the door row side by side, the door under the target where the two do not fit
## (place_bars()).
var selected_row := BoxContainer.new()
## The twelve cells, one row of the skills' six and the spells' six, or the spells' under the skills' where the
## band is too narrow for one row (place_bars(); §11 "Skill cells can wrap into a compact block").
var cell_row := BoxContainer.new()
var skill_buttons := ActionButtons.new("skills")
## The player's current target, with Flee and Hit (it replaced CombatBar).
var target := TargetBar.new()
var spell_buttons := ActionButtons.new("spells")
## FEAT.60: the commands row under the twelve cells (kind "extras", slots 13-24, no keys): what the twelve cannot hold,
## such as the buttons moved from buttons.txt; stands only while it holds a cell (FIX.243).
var extra_buttons := ActionButtons.new(ActionButtons.EXTRAS)
## The three rows' housekeeping (the buttons.txt move).
var action_bar := ActionBar.new()
## The followers' orders (TODO 12.0): a row of its own over the fight row, while the group has a creature to order.
var orders := OrderBar.new()
## The smart panel (TODO 8.13 step 4): the quick actions' ranking, press and arming, at work while the strip or the
## panel shows them; itself drawn at the upper row's left end only where set_band_panel_shown() asked for it.
var smart := SmartPanel.new()
## The quick actions under the minimap (View › Quick actions, off as shipped): the smart panel's offers as three cells.
var strip := QuickStrip.new()
## The door row (TODO 8.13 step 6): beside the fight line over the cells (selected_row), while the body's room has a
## door the client may name.
var doors := DoorRow.new()
## Bottom right: nothing stands there now; hidden, taking no room, while it is empty.
var corner := VBoxContainer.new()
## The status line's middle, between the switches and the figures: the good spells as switches, the troubles at
## its right end (docs/current/hud-and-input.md, "Lower right: effects, modes and figures").
var effects := EffectsStrip.new()
var frame_effects := preload("res://src/runtime/hud/character_effects.gd").new()
## The status line's right group, flush right at the room panel's right edge: OB, DB, PB, mood, effort, alertness.
var stats := StatsBar.new()
## The faint darker strip behind the status line, across the whole width, while its cells show.
var status_strip := ColorRect.new()
## Important messages floating on the left (the tells the player receives).
var messages := FloatingMessages.new()
## layout() and place_sheet() as the layout signals ask them: once per frame, with a lap cap (LayoutOnce, FIX.818).
var _layout_once := LayoutOnce.new(layout, "hud")
var _sheet_once := LayoutOnce.new(place_sheet, "sheet")
var console: ConsolePanel
## Whether a session is attached (MMapper's link is open). Unbound, always.
var session_open: Callable
## View › HUD panels (set_panels_shown()): the log and command line, the twelve cells, the figures and modes, the
## ongoing states and the system strip stand whether or not a character is in the game -- the user, 2026-10-10: "Do
## show skills, log window, stat window, buttons etc. There should be a way to disable all in menu, but default is
## as in the game." -- until this switch is unticked. Kept in map-loader.json under its own key ("hud_panels"), so no
## setting saved by an older HUD can hide them. Unticked, the log stands only while it is typed into, opened up (F2,
## Ctrl+T) or for NOTICE_SECONDS after a notice ("Hide telnet window offline", the user, 2026-09-30, now the
## switch's work), and the rest not at all.
var panels_shown: bool = true
## How much longer a notice written offline keeps the transcript up.
var notice_left: float = 0.0
## The bottom window's top border, which drags it taller or shorter.
var grip := DockGrip.new()
var room_grips: Array[DockGrip] = []
var log_grips: Array[DockGrip] = []
var compass := Minimap.CompassIndicator.new()
var crosshair := Crosshair.new()
## The opponent marker over the fought figure (docs/specs/hud-v1.md §6).
var marker := TargetMarker.new()
## The lower right (docs/specs/hud-v1.md §8 and §9), bottom up: the system strip (Account, Inventory, Info,
## Trading, Inn, Guild, …), the modes (mood, spellcasting, alertness, taken out of the stats row), OB/DB/PB (stats), the
## ongoing states (the effects strip), the switches, and over them the change notices ("Shield lost").
var system := SystemButtons.new()
## The equipment swap placeholders of round 3 (the mockup's "Sword | Shield | Travel gear"), retired: they never sent
## anything, and the swaps are the player's own aliases on the alias row (FEAT.38's decision, 2026-10-15), which stands
## in their place since the first live play-test (2026-10-16). Kept, hidden, for their tests and FEAT.38's later look.
var equip := EquipButtons.new()
## The thin rule between the modes and the alias row under them, as the mockup draws it over the equipment.
var corner_rule := ColorRect.new()
## The thin rule between OB/DB/PB and the modes' row under them, so that the two read as rows of their own (the user,
## 2026-10-15).
var stats_rule := ColorRect.new()
## The alias row of FEAT.46 stood here until FEAT.60 (2026-10-17): its buttons are cells of the action bar now
## (ActionBar.migrate()).
## MMapper's link and who drives, beside capture at the top.
var link := LinkStatus.new()
var top_status := HBoxContainer.new()
## "Target: big orc   Door: barndoor n" over the twelve cells (round 3; docs/specs/hud-v1.md §9).
var variables := VariablesLine.new()
var mode_row: ModeBadges

## A line that went to MUME (the sink's tap): a `change` of a mode makes its word wait, faded, for MUME's answer, from
## wherever the line came (FEAT.413: typed, an alias, a key or a button).
func line_sent(text: String) -> void:
	var change: Array[String] = CharModes.change_of(text)
	if change.is_empty():
		return
	if change[0] == "spell-effort":
		stats.expect(change[0])
	elif mode_row != null:
		mode_row.expect(change[0])
var notices := EffectNotices.new()
## A level-3 Highlight's notice (FEAT.43), beside the player's frame, right of it.
var highlight_notice := HighlightNotice.new()
## MUME's game time in the top-right corner (bind_clock()).
var game_clock := GameClockLabel.new()
## The lower right's ground (§8, §9): almost transparent, strongest at the corner and fading left and up (HudFade;
## the user, 2026-10-10: "lower right corner to be almost fully transparent, though text should appear").
var grounds := HudCorners.new()
## The room's height as drawn now, and how long it has wanted to be shorter (Autoresize, step_room()).
var room_height_now: float = 0.0
var _room_shrink_wait: float = 0.0
## Panels that stand down the right-hand side, under the minimap, while they are open.
var side: Array[Control] = []
## The share of the window's height the bottom window takes, as last dragged.
var dock_share: float = DOCK_HEIGHT
## Zero uses the balanced default; dragged sizes are saved as viewport shares.
var room_width_share: float = 0.0
var log_width_share: float = 0.0
var room_height_share: float = ROOM_HEIGHT
## Whether the minimap is opened up large (M, set_map_large()).
var map_large: bool = false
## Where the minimap stands in its corner, opened up or not: the menu, the bottom window and the
## side panels are placed by it, so that none of them moves when the large map opens.
var map_corner := Rect2()
## The part of the window the world is seen through, above the bottom window. The camera frames
## the character in its middle.
var free_rect := Rect2()
## Where the lower panels (the log, the quick strip and action block, the notices corner) begin; set by layout().
var lower_top: float = 0.0
## The panels standing down the left-hand side while open (add_left_panel()).
var left_side: Array[Control] = []
var screen := Vector2.ZERO
## Windows that stand over everything else, the minimap included: every add_popup() window (in dialog_region()),
## the sheet, and the overlays that place themselves. Made on the first add_popup().
var popup_layer: CanvasLayer
## The windows add_popup() took in, and where they stand (FIX.451).
var windows := WindowPlace.new(self)
## The one sheet the character's windows are tabs of (add_sheet_page()); null until the first page.
var sheet: SheetHost = null

func _init() -> void:
	name = "Hud"
	add_child(windows)
	base.name = "HudLayer"
	base.layer = 1
	menu_layer.name = "MenuLayer"
	menu_layer.layer = 2
	menu.bindings = bindings
	top.name = "MinimapLayer"
	top.layer = 3
	bars.name = "BottomBars"
	bars.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_row.name = "LeftCorner"
	fight_row.name = "FightRow"
	corner.name = "RightCorner"
	for box: BoxContainer in [left_row, fight_row, corner]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_theme_constant_override("separation", 8 if box == fight_row else 4)
		bars.add_child(box)
	fight_row.alignment = BoxContainer.ALIGNMENT_CENTER
	corner.alignment = BoxContainer.ALIGNMENT_END
	bars.add_child(orders)
	orders.visibility_changed.connect(func() -> void:
		refresh_skills()
		queue_layout())
	orders.minimum_size_changed.connect(queue_layout)
	bars.add_child(smart)
	smart.visibility_changed.connect(func() -> void:
		refresh_skills()
		queue_layout())
	smart.minimum_size_changed.connect(queue_layout)
	selected_row.add_child(doors)
	doors.visibility_changed.connect(func() -> void:
		refresh_skills()
		queue_layout())
	doors.minimum_size_changed.connect(queue_layout)
	skills.name = "SkillsBar"
	skills.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_row.add_child(skills)
	cell_row.name = "SkillCells"
	cell_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell_row.add_theme_constant_override("separation", int(ActionButtons.CELL_GAP))
	cell_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	selected_row.name = "SelectedRow"
	selected_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	selected_row.add_theme_constant_override("separation", int(SMART_GAP))
	fight_row.add_child(selected_row)
	selected_row.add_child(target)
	selected_row.move_child(target, 0)
	variables.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fight_row.add_child(variables)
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
	# The twelve cells are F1-F12 in their order (FightKeys.slot_plan()): the spells' six follow the skills' six.
	spell_buttons.first_slot = 1 + CELLS_EACH
	# Shown out of the game too, as in it (panels_shown).
	skill_buttons.always_shown = true
	spell_buttons.always_shown = true
	stats.always_shown = true
	# The line takes what the door row leaves of the block's width and wraps inside it (TargetBar.row).
	target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	doors.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for part: Control in [skills, skill_buttons, target, spell_buttons, extra_buttons]:
		part.size_flags_vertical = Control.SIZE_SHRINK_END
	status_strip.name = "StatusStrip"
	status_strip.color = Color(0.03, 0.05, 0.07, 0.78)
	status_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_strip.visible = false
	# Out of sight, and taking no room, while there is nothing in them.
	skills.visible = false
	for part: Control in [modes, skill_buttons, target, spell_buttons, extra_buttons, stats]:
		part.visibility_changed.connect(func() -> void:
			refresh_skills()
			queue_layout())
	for box: Control in [left_row, fight_row, corner]:
		box.minimum_size_changed.connect(queue_layout)
	refresh_skills()
	# A right-click on the player's frame lists the group's members, to show a hidden one again.
	frame.gui_input.connect(group.player_frame_input)
	grip.dragged.connect(drag_to)
	grip.drag_ended.connect(func() -> void: dock_resized.emit(dock_share))

func _ready() -> void:
	for layer: CanvasLayer in [base, log_layer, menu_layer, top]:
		add_child(layer)
	# Over everything, the windows too, and taking no pointer.
	hints_layer.name = "HintsLayer"
	hints_layer.layer = 9
	add_child(hints_layer)
	hints_layer.add_child(hints)
	hints.scope = self
	# The frame first, so that everything added to the layer later draws over it: the transcript,
	# the room panel and the left and side panels (the editor).
	mode_row = stats.split_modes()
	corner_rule.name = "CornerRule"
	corner_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	corner_rule.color = Color(HudStyle.EDGE, 0.45)
	stats_rule.name = "StatsRule"
	stats_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_rule.color = Color(HudStyle.EDGE, 0.3)
	# Room and avatar occupy separate parts of the left column.
	grounds.hud = self
	for control: Control in [grounds, marker, info, frame, group, messages, bars, crosshair, status_strip, modes, effects, stats,
			mode_row, notices, highlight_notice, corner_rule, stats_rule, equip, system]:
		base.add_child(control)
	equip.visible = false
	mode_row.visible = stats.visible
	# The settings' cells are as wide as their words on the bare row (the play-test, 2026-10-16): a word that changes
	# changes the row's width, which stands right-aligned.
	mode_row.minimum_size_changed.connect(queue_layout)
	stats.visibility_changed.connect(func() -> void:
		mode_row.visible = stats.visible
		queue_layout())
	system.bind(menu.registry)
	# The collector's and the capture's words in the log's header are a developer's.
	menu.registry.developer_changed.connect(func(on: bool) -> void:
		if console != null:
			console.side_status.visible = on)
	frame_effects.source = effects
	frame_effects.icons = icons
	effects.icons = icons
	frame.hero = true
	# Round 4: no experience bar on the hero's frame (the user: "remove the xp bar from avatar bars").
	frame.with_xp = false
	frame.tooltip_text = ""
	group.across = true
	frame.add_child(frame_effects)
	frame_effects.minimum_size_changed.connect(func() -> void: layout())
	# The troubles' column grows and shrinks a row at a time; the notices over it move with it.
	effects.minimum_size_changed.connect(func() -> void: layout())
	menu_layer.add_child(menu)
	top.add_child(minimap)
	compass.map = minimap
	top.add_child(compass)
	minimap.compass_indicator = compass
	minimap.bind_palette(palette)
	palette.changed.connect(apply_palette)
	palette.changed.connect(compass.queue_redraw)
	apply_palette()
	top.add_child(strip)
	top.add_child(game_clock)
	game_clock.minimum_size_changed.connect(queue_layout)
	top_status.name = "TopStatus"
	top_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_status.add_theme_constant_override("separation", 12)
	top.add_child(top_status)
	top_status.add_child(link)
	top_status.minimum_size_changed.connect(queue_layout)
	strip.bind(smart)
	get_viewport().size_changed.connect(func() -> void: layout())
	# Showing or hiding the description changes how low the window may be dragged.
	info.minimum_size_changed.connect(queue_layout)
	layout.call_deferred()
	add_overlay(HoverCard.new()) # what is known of the figure under a resting pointer (TODO 12.7); it wires itself

## Writes the palette into the project theme and tells every control under the window (HudPalette.apply()).
func apply_palette() -> void:
	palette.apply(get_tree().root if is_inside_tree() else self)

## Capture and connection status share a centered top row. Capture owns its button's state.
func attach_capture_mark(mark: Control) -> void:
	if mark.get_parent() != null:
		mark.reparent(top_status)
	else:
		top_status.add_child(mark)
	mark.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_status.move_child(mark, 0)
	queue_layout()

## The game's clock for the time under the minimap.
func bind_clock(clock: WorldClock) -> void:
	game_clock.bind(clock)

## Takes in the transcript and the side panels, which are built by their owners.
func attach(transcript: ConsolePanel, panels: Array[Control]) -> void:
	console = transcript
	# Escape dismisses foreground Details before taking the caret away from the command line.
	console.dismiss_foreground = info.details.dismiss
	for panel: Control in panels:
		add_side_panel(panel)
	log_layer.add_child(console)
	# The prompt's flags in the command row, at the input's left (docs/specs/hud-v1.md §7).
	console.set_prompt_flags(modes)
	console.side_status.visible = menu.registry.developer
	# Over the transcript and the room panel, so that their top border can be caught.
	log_layer.add_child(grip)
	for direction: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var room_handle := DockGrip.new()
		room_handle.configure(direction)
		room_handle.resized_to.connect(func(point: Vector2) -> void: resize_room(point, direction))
		room_handle.drag_ended.connect(func() -> void: windows_resized.emit())
		base.add_child(room_handle)
		room_grips.append(room_handle)
		if direction != Vector2(0, 1):
			var log_handle := DockGrip.new()
			log_handle.configure(Vector2(direction.x, -direction.y))
			log_handle.resized_to.connect(func(point: Vector2) -> void: resize_log(point, direction))
			log_handle.drag_ended.connect(func() -> void: windows_resized.emit())
			log_layer.add_child(log_handle)
			log_grips.append(log_handle)
	console.expand_toggled.connect(func(_expanded: bool) -> void: layout())
	# The grip goes with the log (layout()).
	console.visibility_changed.connect(queue_layout)
	console.minimum_size_changed.connect(func() -> void: layout())
	# Shown at once, so that the field can take the caret or the notice be read this frame.
	console.summoned.connect(func() -> void:
		console.visible = true
		layout())
	console.notice_written.connect(func() -> void:
		if not console.visible:
			notice_left = NOTICE_SECONDS
			refresh_console())
	refresh_console()
	layout.call_deferred()

## Takes in whether a session is attached (see session_open).
func bind_console(session: Callable) -> void:
	session_open = session
	refresh_console()

## Whether the transcript and command line should stand now.
func console_wanted() -> bool:
	return console != null and (gate.transcript_for_login or panels_shown or console.expanded or console.input.has_focus() or notice_left > 0.0)

## View › HUD panels: shows or hides, together, the log, the twelve cells, the figures and modes, the ongoing states
## and the system strip (see panels_shown). The room, the frames and the minimap are not among them.
func set_panels_shown(on: bool) -> void:
	panels_shown = on
	skill_buttons.held_back = not on
	spell_buttons.held_back = not on
	extra_buttons.held_back = not on
	stats.held_back = not on
	effects.held_back = not on
	system.visible = on
	variables.visible = on
	refresh_console()
	refresh_skills()
	queue_layout()

## Shows or hides the transcript as console_wanted() says, laying the window out again on a change.
func refresh_console() -> void:
	if console == null:
		return
	var shown: bool = console_wanted()
	if shown != console.visible:
		console.visible = shown
		layout()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud")
	process_frame_work(delta)
	FrameBudget.end()

func process_frame_work(delta: float) -> void:
	notice_left = maxf(notice_left - delta, 0.0)
	refresh_console()
	step_room(delta)

## The room's height for what it holds now (Autoresize on: its wanted height, downward to the log's top at most;
## off: ROOM_HEIGHT of the window), never less than its least.
func room_target() -> float:
	var least: float = info.get_combined_minimum_size().y
	var floor_at: float = maxf(dock_bottom() - dock_height(screen) - EDGE_PAD, INSET + 80.0) if console != null and console.visible \
		else screen.y * 0.6
	var ceiling: float = maxf(floor_at - info.position.y, least)
	var wanted: float = info.wanted_height() if info.autoresize else screen.y * room_height_share
	return clampf(maxf(wanted, least), least, ceiling)

## Autoresize's motion: the room grows at once, and shrinks back after a pause, gently (§4).
func step_room(delta: float) -> void:
	if screen.y <= 0.0:
		return
	var target: float = room_target()
	if target >= room_height_now - 0.5:
		_room_shrink_wait = 0.0
		if not is_equal_approx(target, room_height_now):
			room_height_now = target
			info.size.y = room_height_now
			place_resize_grips(room_grips, info.get_rect(), false, info.visible)
		return
	_room_shrink_wait += delta
	if _room_shrink_wait < ROOM_SHRINK_WAIT:
		return
	var speed: float = maxf((room_height_now - target) / ROOM_SHRINK_SECONDS, 120.0)
	room_height_now = maxf(target, room_height_now - speed * delta)
	info.size.y = room_height_now
	place_resize_grips(room_grips, info.get_rect(), false, info.visible)

func set_group_shown(on: bool) -> void:
	group_shown = on
	layout()

## View › Quick actions: whether the strip of three cells stands under the minimap (QuickStrip). The side panels
## and the opened-up bottom window then start under its place (under_map()).
func set_quick_actions_shown(on: bool) -> void:
	strip.set_wanted(on)
	smart.set_wanted(on or smart.band)
	layout()

func quick_actions_shown() -> bool:
	return strip.wanted

## Whether the smart panel itself stands on the band's upper row (SmartPanel.set_band()): no menu entry, off as
## shipped; kept for the panel's tests and for comparison. Off, the row is laid out as if there were no panel.
func set_band_panel_shown(on: bool) -> void:
	smart.set_band(on)
	smart.set_wanted(on or strip.wanted)
	refresh_skills()
	layout()

func band_panel_shown() -> bool:
	return smart.band

## Where the room under the minimap begins: under the map, and with the quick actions switched on under their
## place, whether they show now or not, so that nothing jumps when an action appears.
func under_map() -> float:
	return map_corner.end.y

## The ways a window or a part stands in the HUD (mount()).
enum Mount {
	## In Hud.dialog_region(), clear of the room panel, over everything, showing and hiding itself (add_popup()).
	POPUP,
	## As POPUP, with the pointer kept off the world behind it, under a light shade.
	MODAL,
	## Over everything on the popup layer, placing itself (add_overlay()).
	OVERLAY,
	## Down the left-hand side while open (add_left_panel()).
	LEFT,
	## Down the right-hand side, under the minimap, while open (add_side_panel()).
	SIDE,
	## In the bottom-left skills box (add_skill()).
	SKILL,
	## On the HUD's own layer, over the bars (a part that places itself; singleton()'s home for the notices).
	BASE,
	## A plain child of the HUD, with no layout of its own (a timer, a button the feature places). Never a field that asks the
	## player (FIX.828: it would stand under the windows): that is OVERLAY.
	ROOT,
}

## The one way to take a window or part in: `kind` says where it stands. A window Close dialog should close gives
## `dismiss`, which joins it to DialogStack (Escape closes the newest). Kinds that need a Control say so.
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
					add_overlay(control)
				Mount.LEFT:
					add_left_panel(control)
				Mount.SIDE:
					add_side_panel(control)
				Mount.SKILL:
					add_skill(control)
	if dismiss.is_valid() and panel is Control:
		DialogStack.join(panel as Control, dismiss)

## The HUD's one `script` part (FightKeys, ActionNotice, GroupCalls: each has a `hud` property), made on
## the first asking and standing at `kind` (BASE or ROOT). Found again by the script's class name.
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

func group_calls() -> GroupCalls:
	return singleton(GroupCalls, Mount.BASE) as GroupCalls

## The popup layer (popups, overlays and the sheet), made with its first user.
func ensure_popup_layer() -> void:
	if popup_layer == null:
		popup_layer = CanvasLayer.new()
		popup_layer.name = "PopupLayer"
		popup_layer.layer = POPUP_LAYER
		add_child(popup_layer)

## Takes in a panel to stand down the left-hand side while it is open, from under the menu to over the
## bottom window, as tall as the window leaves: the editor's, which needs the height its lists and
## fields take, where a side panel under the minimap had only a strip.
func add_left_panel(panel: Control) -> void:
	base.add_child(panel)
	left_side.append(panel)
	panel.visibility_changed.connect(func() -> void: layout())
	if is_inside_tree():
		layout.call_deferred()

## Hook: takes in one more panel to stand down the right-hand side, under the minimap, while it is
## open. What attach() does for each of its panels, and callable later by a feature.
func add_side_panel(panel: Control) -> void:
	base.add_child(panel)
	side.append(panel)
	panel.visibility_changed.connect(func() -> void: layout())
	if is_inside_tree():
		layout.call_deferred()

## Hook: takes in a control for the bottom-left corner of the band over the bottom window. The skills box shows
## while any of its controls is visible, and takes no room otherwise.
func add_skill(control: Control) -> void:
	skills.add_child(control)
	control.visibility_changed.connect(func() -> void:
		refresh_skills()
		layout())
	refresh_skills()
	if is_inside_tree():
		layout.call_deferred()

## Shows the skills box while any control in it is visible, each part of the bottom bars while
## anything in it is, and the bottom bars while any part is.
func refresh_skills() -> void:
	skills.visible = any_visible(skills)
	left_row.visible = any_visible(left_row)
	cell_row.visible = skill_buttons.visible or spell_buttons.visible
	selected_row.visible = target.visible or doors.visible
	fight_row.visible = any_visible(fight_row)
	corner.visible = any_visible(corner)
	bars.visible = left_row.visible or fight_row.visible or corner.visible or orders.visible or smart.visible or doors.visible

static func any_visible(box: Node) -> bool:
	for child: Node in box.get_children():
		if child is Control and (child as Control).visible:
			return true
	return false

## Lays everything out once, at the end of the frame, however many parts asked.
func queue_layout() -> void:
	if is_inside_tree():
		_layout_once.request()

## The bottom bars' sources (TODO 11.7): the fight, the character's figures, pools and modes, the
## group (for the player's own affects, and for whom to assist or rescue), the way a command goes to MUME
## (returning whether it went), and whether a character is in the game. The group's frames take the fight
## in here too (a click picks a member's figure, a double click assists through the fight line), and the
## badges the profile the frames were given (the wimpy's share is kept in it). The fight's keys (FightKeys,
## TODO 8.7) are bound here as well: assist, rescue, the slots and the mood, each calling what its click calls.
func bind_bars(targets: TargetState, vitals: CharVitals, sheet: CharSheet, char_modes: CharModes,
		group_state: GroupState, send: Callable, session_gate: SessionGate) -> void:
	target.bind(targets, send, session_gate, group_state)
	marker.bind(targets)
	group.bind_fight(targets)
	if not group.assist_requested.is_connected(target.request_assist):
		group.assist_requested.connect(target.request_assist)
	stats.bind(sheet, vitals, char_modes, send, session_gate)
	# The hero's wimpy line is dragged on the hit-point bar to change the wimpy, sent as the badges send it.
	frame.wimpy_set = stats.badges.ask_wimpy
	# A mode letter's click is answered on the line over the band (ActionNotice), with the state MUME
	# confirms for the toggle (FIX.143: "Climb on", "Swim off"), in the plain text colour.
	modes.bind(char_modes, send, session_gate, func(words: String) -> void: notice().say(words, ActionNotice.SHOW_SECONDS, HudStyle.TEXT))
	skill_buttons.bind(targets, send, session_gate)
	spell_buttons.bind(targets, send, session_gate)
	extra_buttons.bind(targets, send, session_gate)
	fight_keys().bind(bindings, target, stats.badges, skill_buttons, spell_buttons, targets, session_gate)
	# The followers' orders (TODO 12.0): the bar reads which follower is the one from the group's column.
	orders.bind(targets, send, session_gate, group_state, group)
	orders.bind_keys(bindings)
	# The door row: the current door and its buttons, each one command a press.
	doors.bind(send, session_gate)
	doors.chars = targets.chars if targets != null else null
	variables.bind(targets, doors, session_gate)
	equip.bind(icons, send, session_gate, func() -> String:
		return targets.vitals.character if targets != null and targets.vitals != null else "")
	# The smart panel presses what the fight line, the slots, the order row and the door row press.
	smart.bind(self, targets, send, session_gate, group_state)
	# The effects strip: the troubles from the live flags, the spells from the sheet's effects; a click on a spell
	# asks the spells' row what it sends.
	effects.flags.bind(vitals, sheet, group_state, session_gate)
	effects.bind(sheet.affects if sheet != null else null, spell_buttons, send, session_gate)
	# The change notices: where each moment is said is the place table's (MessagePlaces); an alert goes beside the frame.
	notices.bind(sheet.affects if sheet != null else null, icons, sheet.needs if sheet != null else null, session_gate,
		func(words: String) -> void: highlight_notice.add(words, HudStyle.ink(highlight_notice, &"warning").to_html(false)))

## The profile the player plays (ProfileStore.profile_opened): the group's pins, the slots' choices, the wimpy's share, the
## spells' lengths and the equipment rows are kept in it. Bound once; a profile already open is taken in at once.
func bind_profiles(store: ProfileStore) -> void:
	if store == null:
		return
	var keepers: Array[Callable] = [group.open_profile, stats.badges.open_profile, skill_buttons.open_profile,
			spell_buttons.open_profile, extra_buttons.open_profile, effects.open_profile, equip.open_profile]
	for keeper: Callable in keepers:
		if not store.profile_opened.is_connected(keeper):
			store.profile_opened.connect(keeper)
		if not store.opened.is_empty():
			keeper.call(store, store.opened)

## What the character can do now (TODO 8.13 step 2, docs/current/session-and-protocol.md, "Action rules"): the fight line, the slots and the order
## row ask the action model before they send and are dimmed by its answers, and the reason of a press it stopped
## stands on the line over the band (ActionNotice). Whoever owns the model keeps its facts (the session).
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

## Takes in a window that shows and hides itself over everything else: WindowPlace stands it in dialog_region(), clear
## of the room info panel (FIX.451). A `blocking` one also keeps the pointer off the world behind it, under a shade.
func add_popup(panel: Control, blocking: bool = false) -> void:
	ensure_popup_layer()
	windows.take(panel, blocking)

## Takes in a panel that stands over everything, on the same layer as add_popup()'s windows and over
## them, but where it places itself rather than in the middle, with no shade: the loading panel
## (LoadingPanel), beside the profile screen.
func add_overlay(panel: Control) -> void:
	ensure_popup_layer()
	popup_layer.add_child(panel)

## Opens the minimap up large over the world, or puts it back in its corner. Opened up, it goes
## under the game menu, so that the game menu still opens over it.
func set_map_large(on: bool) -> void:
	if on == map_large:
		return
	map_large = on
	top.layer = 2 if on else 3
	menu_layer.layer = 3 if on else 2
	layout()

## Puts everything where it belongs for a window of `size`, the current one by default.
func layout(size: Vector2 = Vector2.ZERO) -> void:
	if size == Vector2.ZERO:
		if not is_inside_tree():
			return
		size = get_viewport().get_visible_rect().size
	screen = size
	var margin: float = MARGIN
	var map_side: float = clampf(size.y * MINIMAP, MINIMAP_MIN, MINIMAP_MAX)
	map_corner = Rect2(size.x - map_side, GAME_TIME_HEIGHT + 4.0, map_side, map_side)
	top_status.size = Vector2(top_status.get_combined_minimum_size().x, GAME_TIME_HEIGHT)
	top_status.position = Vector2((size.x - top_status.size.x) * 0.5, 2.0)
	# The game menu and the magnifier in the very corner, on the game time's row over the minimap (FEAT.59; HIT high, FIX.452).
	var corner_buttons: Vector2 = menu.get_combined_minimum_size()
	menu.size = Vector2(corner_buttons.x, maxf(GAME_TIME_HEIGHT, corner_buttons.y))
	# The game clock in the very corner, the glyphs left of it (FEAT.266; the user, 2026-11-12: "yes" to the clock moving).
	game_clock.size = Vector2(game_clock.get_combined_minimum_size().x, GAME_TIME_HEIGHT)
	game_clock.position = Vector2(size.x - EDGE_PAD - game_clock.size.x, 2.0)
	menu.position = Vector2(game_clock.position.x - EDGE_PAD - corner_buttons.x, clampf(map_corner.position.y - menu.size.y, 0.0, 2.0))

	# Open left panels stand next to one another from the left edge, from under the menu to over the
	# log. They draw over the room and the player's frame, which are hidden while one is open.
	# The player's frame is sized first: the log's highest reach stands under its foot (dock_limits()).
	frame.layout_for(hero_portrait(size.y), hero_bars(size.y))
	var effects_first: Rect2 = frame.effects_rect()
	frame.size.y = maxf(frame.size.y, effects_first.position.y + frame_effects.icon_height(effects_first.size.x) + UnitFrame.PAD)
	frame_bottom = EDGE_PAD + frame.size.y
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

	# The room below the avatar, growing downward as far as the log's top.
	var room_width: float = room_card_width()
	info.position = Vector2(0.0, frame_bottom + EDGE_PAD)
	info.size.x = room_width
	var room_floor: float = maxf(dock_top - EDGE_PAD - info.position.y, 80.0)
	var target: float = room_target()
	if target > room_height_now or not info.autoresize:
		room_height_now = target
	room_height_now = clampf(room_height_now, info.get_combined_minimum_size().y, maxf(room_floor, info.get_combined_minimum_size().y))
	info.size = Vector2(room_width, room_height_now)
	info.visible = free_left

	# The player's frame in the top-left corner, with effects inside its bottom edge.
	frame.layout_for(hero_portrait(size.y), hero_bars(size.y))
	frame.position = Vector2(frame_left() if free_left else left_edge + margin, EDGE_PAD)
	var effects_at: Rect2 = frame.effects_rect()
	frame_effects.position = effects_at.position
	frame_effects.size = Vector2(effects_at.size.x, frame_effects.icon_height(effects_at.size.x))
	frame.size.y = maxf(frame.size.y, frame_effects.get_rect().end.y + UnitFrame.PAD)
	frame_bottom = maxf(frame_bottom, frame.get_rect().end.y)
	frame_effects.refresh()
	frame.visible = free_left
	# A level-3 Highlight's notice: right of the frame (where it stands, also while open panels hide it), under the
	# game time, short of the minimap.
	var notice_left: float = frame.get_rect().end.x + margin
	highlight_notice.position = Vector2(notice_left, maxf(frame.position.y, GAME_TIME_HEIGHT + 6.0))
	highlight_notice.size = Vector2(maxf(minf(460.0, map_corner.position.x - margin - notice_left), 0.0), HighlightNotice.height_for())
	# Clear any cover left by an earlier layout.
	var over: Rect2 = frame.get_rect().intersection(info.get_rect())
	info.set_cover(Rect2(over.position - info.position, over.size) if free_left and over.has_area() else Rect2())

	# The log and command line, bottom left, standing on the bottom inset.
	var log_width: float = window_width(log_width_share, LOG_SHARE)
	if console != null and console.expanded:
		log_width = reader_width(size, log_width)
	if console != null:
		console.position = Vector2(INSET, dock_top)
		console.size = Vector2(log_width, height)
	var log_right: float = INSET + log_width if console != null and console.visible else INSET
	grip.cover(INSET, dock_top, log_width)
	# Only over a log that shows: offline the log is hidden and its border with it.
	grip.visible = console != null and console.visible
	place_resize_grips(room_grips, info.get_rect(), false, info.visible)
	place_resize_grips(log_grips, console.get_rect() if console != null else Rect2(), true, grip.visible)

	# The lower right, right-aligned and bottom up: the system strip, the modes, OB/DB/PB, the ongoing states, the
	# switches, and the change notices over them.
	var right_edge: float = size.x - EDGE_PAD
	var row_top: float = size.y - EDGE_PAD * 0.5 - STATUS_HEIGHT
	status_strip.visible = false
	var corner_width: float = clampf(size.x * CORNER_SHARE, 240.0, 420.0)
	# Round 3 (the mockup, bottom up): the system buttons, the alias row (where the equipment buttons stood), a thin rule,
	# the modes, the figures.
	var system_size: Vector2 = system.get_combined_minimum_size()
	var system_width: float = system_size.x
	var system_height: float = maxf(STATUS_HEIGHT, system_size.y)
	row_top = size.y - EDGE_PAD * 0.5 - system_height
	system.position = Vector2(right_edge - system_width, row_top)
	system.size = Vector2(system_width, system_height)
	if system.visible:
		row_top -= STATUS_GUTTER * 2.0
	var modes_needed: float = mode_row.get_combined_minimum_size().x
	var block_width: float = maxf(system_width, maxf(modes_needed, stats.get_combined_minimum_size().x))
	corner_rule.position = Vector2(right_edge - block_width, row_top - 1.0)
	corner_rule.size = Vector2(block_width, 1.0)
	corner_rule.visible = false
	row_top -= STATUS_GUTTER * 2.0 + STATUS_HEIGHT
	# The modes: bare words, never named (ModeBadges.use_bare(); round 3).
	mode_row.position = Vector2(right_edge - modes_needed, row_top)
	mode_row.size = Vector2(modes_needed, STATUS_HEIGHT)
	if mode_row.visible:
		row_top -= STATUS_HEIGHT + STATUS_GUTTER
	stats.fit(corner_width)
	var stats_width: float = stats.get_combined_minimum_size().x
	# A thin rule between the figures and the modes, a gutter either side of it.
	stats_rule.visible = mode_row.visible and stats.visible
	if stats_rule.visible:
		var rule_width: float = maxf(modes_needed, stats_width)
		stats_rule.position = Vector2(right_edge - rule_width, row_top + STATUS_HEIGHT - 1.0)
		stats_rule.size = Vector2(rule_width, 1.0)
		row_top -= STATUS_GUTTER + 1.0
	stats.position = Vector2(right_edge - stats_width, row_top)
	stats.size = Vector2(stats_width, STATUS_HEIGHT)
	if stats.visible:
		row_top -= STATUS_HEIGHT + STATUS_GUTTER
	if stats.visible:
		row_top -= STATUS_GUTTER * 3.0
	# The troubles' column (ADR 0191): its foot where the status line stood, the newest trouble there, the column
	# reaching up at most to the minimap's foot less the change notices' room over it.
	var notice_height: float = EffectNotices.MOST * EffectNotices.CRITICAL_ROW
	var column_top: float = map_corner.end.y + MARGIN
	var column_foot: float = row_top + STATUS_HEIGHT
	effects.size = Vector2(corner_width, maxf(column_foot - column_top, STATUS_HEIGHT))
	effects.position = Vector2(right_edge - corner_width, column_foot - effects.size.y)
	effects.max_rows = maxi(1, int((effects.size.y - notice_height + EffectsStrip.ROW_GAP) / (STATUS_HEIGHT + EffectsStrip.ROW_GAP)))
	if effects.visible and effects.rows_used > 0:
		row_top -= effects.column_height() + STATUS_GUTTER
	# The switches stand here only until a command row takes them (attach()).
	if modes.get_parent() == base:
		var letters_width: float = modes.get_combined_minimum_size().x
		modes.position = Vector2(right_edge - letters_width, row_top)
		modes.size = Vector2(letters_width, STATUS_HEIGHT)
		if modes.visible:
			row_top -= STATUS_HEIGHT + STATUS_GUTTER
	notices.position = Vector2(right_edge - corner_width, row_top + STATUS_HEIGHT - notice_height)
	notices.size = Vector2(corner_width, notice_height)
	var corner_left: float = right_edge - maxf(maxf(corner_width, modes_needed if mode_row.visible else 0.0), maxf(stats_width, system_width))
	var corner_top: float = notices.position.y

	# The action block in the middle of the screen, standing on the bottom inset, clear of the log and the corner.
	var bar_left: float = log_right + margin
	var bar_height: float = place_bars(corner_left - margin - bar_left, size.x * 0.5 - bar_left)
	bars.position = Vector2(bar_left, size.y - BOTTOM_INSET - bar_height)
	# No figure's name shows through the cells (FIX.455): a plate over the fight row fades out (Nameplate.covered).
	Nameplate.covered = Rect2(bars.position + fight_row.position, fight_row.size).grow(4.0) if bars.visible and fight_row.visible else Rect2()
	var bars_top: float = bars.position.y if bars.visible else size.y - BOTTOM_INSET

	# The group across the top, from the frame's right to the minimap's left.
	var group_left: float = frame.get_rect().end.x + REGION_GAP
	var group_width: float = maxf(map_corner.position.x - 56.0 - REGION_GAP - group_left, 0.0)
	var group_top: float = top_status.get_rect().end.y + EDGE_PAD
	# Down to the minimap's foot at most: a large group is a roster of columns, never a column down the screen.
	var band_bottom: float = minf(maxf(map_corner.end.y, frame.get_rect().end.y), bars_top - margin) if group.across else bars_top - margin
	group.place(Vector2(group_left, group_top), group_width, band_bottom, frame.portrait_side)
	group.visible = frame.visible and group_shown

	# Open side panels stand next to one another, the first against the right edge, down to the lower right.
	var side_top: float = under_map() + margin
	var side_bottom: float = minf(corner_top, bars_top) - margin
	var edge: float = size.x - EDGE_PAD
	for panel: Control in side:
		if not panel.visible:
			continue
		var width: float = panel.get_combined_minimum_size().x
		panel.position = Vector2(edge - width, side_top)
		panel.size = Vector2(width, maxf(side_bottom - side_top, 120.0))
		edge -= width + margin

	# A centred map overlay, independent of the others. Closing restores the corner.
	if map_large:
		var map_size: Vector2 = size * LARGE_MAP_SHARE
		minimap.place(Rect2((size - map_size) * 0.5, map_size),
			true, map_side / float(Minimap.RADIUS * 2 + 1) * Minimap.LARGE_SCALE)
	else:
		minimap.place(map_corner, false)
	compass.position = Vector2(minf(map_corner.position.x, menu.position.x) - 56.0, 2.0)
	compass.size = Vector2(50, 50)
	compass.visible = minimap.visible and not map_large
	compass.queue_redraw()
	# The quick actions over the action block, in the middle (HUD v1's provisional place, the mockup's "Bash [1] |
	# Flee [2]"), as wide as the minimap.
	var strip_top: float = (bars_top if bars.visible else size.y - BOTTOM_INSET) - STRIP_GAP - QuickStrip.HEIGHT
	strip.place(Rect2(size.x * 0.5 - map_side * 0.5, strip_top, map_side, QuickStrip.HEIGHT), map_large)

	# The messages float over the world above the action block, in the middle; clear of an opened-up log.
	var message_width: float = clampf(size.x * 0.32, 260.0, 560.0)
	var message_top: float = size.y * 0.45
	var message_left: float = (size.x - message_width) * 0.5
	if console != null and console.visible and console.expanded and message_left < log_right + margin:
		var message_right: float = message_left + message_width
		message_left = log_right + margin
		message_width = maxf(message_right - message_left, 160.0)
	messages.position = Vector2(message_left, message_top)
	messages.size = Vector2(message_width, maxf(strip_top - margin - message_top, 40.0))

	crosshair.centre_on(size * 0.5)
	var top_band: float = maxf(frame.get_rect().end.y if frame.visible else EDGE_PAD, map_corner.end.y)
	# The world's free part ends over the action block at rest, the cells and one selected-variable line, whether the
	# bars show or not and however tall a fight makes them: the camera frames by it, and a target picked (the line
	# appearing) must not reframe the scene and close a card opened on it (ThingCard.stale()).
	var rows: float = 2.0 if cell_row.vertical else 1.0
	if extra_buttons.visible:
		rows += 1.0
	var resting: float = rows * ActionButtons.CELL_SIZE + (rows - 1.0) * ActionButtons.CELL_GAP + SELECTED_LINE + VARIABLES_LINE
	var free_bottom: float = size.y - BOTTOM_INSET - resting
	lower_top = size.y - BOTTOM_INSET
	for top: float in [dock_top if console != null and console.visible else lower_top, strip_top, corner_top]:
		lower_top = minf(lower_top, top)
	free_rect = Rect2(left_edge, top_band, size.x - margin - left_edge, maxf(free_bottom - margin - top_band, 40.0))
	grounds.refresh()
	place_sheet()
	windows.place_all()
	laid_out.emit()

## Where the one sheet may stand (P7, FEAT.25): right of the room info panel, which no window covers (the user,
## 2026-10-16), and of any open left panel, under the menu. Above the log where the sheet fits there, else beside it
## down to the bottom; left of the minimap where it fits there, else on to the right edge (the minimap stays above it,
## on its own layer). `room` is the room panel's rect, `left_edge` where the open left panels end, `log` the log's
## rect (empty where it is hidden), `wanted` the sheet's own size.
static func sheet_region(size: Vector2, room: Rect2, left_edge: float, top: float, log: Rect2, map: Rect2, wanted: Vector2) -> Rect2:
	var left: float = maxf(room.end.x if room.has_area() else 0.0, left_edge) + MARGIN
	var right: float = map.position.x - MARGIN if map.has_area() else size.x - MARGIN
	if right - left < wanted.x:
		right = size.x - MARGIN
	var bottom: float = (log.position.y if log.has_area() else size.y) - MARGIN
	if bottom - top < wanted.y and log.has_area():
		# Too tall for the room above the log: beside it, down to the bottom edge.
		left = maxf(left, log.end.x + MARGIN)
		bottom = size.y - MARGIN
	return Rect2(left, top, maxf(right - left, 0.0), maxf(bottom - top, 0.0))

func place_sheet() -> void:
	if sheet == null:
		return
	HudStyle.window_type(sheet)
	# The pages lay themselves out by the width beside the room panel first (the inventory's wide or narrow, FEAT.434).
	sheet.fit_width(dialog_region().size.x)
	var wanted: Vector2 = sheet.get_combined_minimum_size()
	var placed: Rect2 = SheetHost.place_in(dialog_region(wanted), wanted)
	sheet.position = placed.position
	sheet.size = placed.size

## Where a window may stand that must not cover the room info panel (the sheet's region, sheet_region()): right of
## the room panel and any open left panel, under the menu, above the log where `wanted` fits there. The Log &
## Transcript settings (FEAT.57) stand in it too.
func dialog_region(wanted: Vector2 = Vector2.ZERO) -> Rect2:
	var left_edge: float = 0.0
	for panel: Control in left_side:
		if panel.visible:
			left_edge = maxf(left_edge, panel.get_rect().end.x)
	var log: Rect2 = console.get_rect() if console != null and console.visible and log_layer.visible else Rect2()
	return sheet_region(screen, room_panel_rect(), left_edge, maxf(MARGIN, menu.get_rect().end.y + 2.0), log, shown_map(), wanted)

## The minimap's corner while it shows, else empty.
func shown_map() -> Rect2:
	return map_corner if minimap.visible and top.visible else Rect2()

## The room info panel's rect while it shows (in the game, no left panel open), else empty: what no window covers.
func room_panel_rect() -> Rect2:
	return info.get_rect() if info.visible and base.visible else Rect2()

## Where a full-size dialog stands (FEAT.57's Log & Transcript settings): all of the free area, from the right of the
## room info panel and any open left panel (the room panel is never covered) and under the menu, to the right edge, down
## to the top of the lower panels (lower_top). dialog_region() stays the sheet's.
func full_dialog_region() -> Rect2:
	var left: float = MARGIN
	for panel: Control in left_side:
		if panel.visible:
			left = maxf(left, panel.get_rect().end.x + MARGIN)
	if info.visible:
		left = maxf(left, info.get_rect().end.x + MARGIN)
	var top: float = maxf(MARGIN, menu.get_rect().end.y + 2.0)  # under the corner row's HIT-high glyphs (FIX.452)
	return Rect2(left, top, maxf(screen.x - MARGIN - left, 0.0), maxf(lower_top - MARGIN - top, 0.0))

## Where the Settings window stands (SettingsWindow): full_dialog_region() taken down over the lower panels to the
## screen's bottom edge (the user, 2026-10-21: "make the setting dialog bigger vertically"; the Graphics tab had grown
## to twelve rows). The room info panel is still never covered.
func settings_region() -> Rect2:
	var area: Rect2 = full_dialog_region()
	area.size.y = maxf(screen.y - MARGIN - area.position.y, 0.0)
	return area

## Takes `panel` in as a page of the one sheet, called `title`, its tab placed by `order`; `open` opens it (its
## feature's own open()). The sheet is made with its first page, on the popup layer, and placed by layout().
func add_sheet_page(title: String, panel: Control, open: Callable, order: int = 100) -> void:
	if sheet == null:
		ensure_popup_layer()
		sheet = SheetHost.new()
		popup_layer.add_child(sheet)
		sheet.visibility_changed.connect(func() -> void:
			if sheet.visible:
				place_sheet())
		sheet.minimum_size_changed.connect(func() -> void:
			if sheet.visible:
				_sheet_once.request())
	sheet.add_page(title, panel, open, order)

## Places the three parts of the bottom bars in a band `width` wide, the fight row centred on `middle`
## (clear of the corners), each standing on the band's bottom; returns the band's height. The fight row (HUD v1,
## docs/specs/hud-v1.md §2, §9, §11) is the selected-variable line over the cells; the fight line wraps within the room
## symmetric about `middle` (or the cells' width), so the cells hold still whatever it holds (FIX.455; fit_fight_row()): the cells in one row where they fit, else two rows
## of six; the fight line and door row side by side, else the door folded (DoorRow.set_folded()) or under the line.
##
## The upper row stands over the fight row: the smart panel at its left end (SMART_REACH left of `middle`; off as
## shipped) and the followers' orders right of it, centred on `middle` where the panel leaves them the room. Where the
## two do not fit side by side the order row folds its orders that have no key into a "…" pill
## (OrderBar.set_folded()), and failing that stands over the panel. The words that float over Flee ("Space + click:
## escape") have their room between the rows while Space has that key, in a fight or not, so that the upper row does
## not move when a fight begins: none is added where the cells stand taller than the fight line by as much.
func place_bars(width: float, middle: float) -> float:
	var left_size: Vector2 = left_row.get_combined_minimum_size()
	var corner_size: Vector2 = corner.get_combined_minimum_size()
	var least: float = left_size.x + 12.0 if left_row.visible else 0.0
	var most: float = width - corner_size.x - 12.0 if corner.visible else width
	var fight_width: float = fit_fight_row(maxf(most - least, 0.0), 2.0 * minf(middle - least, most - middle))
	var fight_size := Vector2(fight_width, fight_row.get_combined_minimum_size().y)
	var height: float = 0.0
	for box: Control in [left_row, fight_row, corner]:
		if box.visible:
			height = maxf(height, box.get_combined_minimum_size().y)
	if orders.visible or smart.visible:
		var gap: float = ORDER_GAP
		if bindings.binds(InputBindings.PLAY, InputBindings.parse_chord("Space").event()):
			var line: float = target.get_combined_minimum_size().y
			var above: float = maxf(fight_size.y - line, 0.0) if skill_buttons.visible or spell_buttons.visible else 0.0
			gap = maxf(gap, target.escape.get_combined_minimum_size().y + ORDER_GAP - above)
		var order_lift: float = (fight_size.y if fight_row.visible else 0.0) + gap
		# Clear of a corner only where the two overlap in height: the bag is lower than the row stands.
		var row_least: float = left_size.x + 12.0 if left_row.visible and left_size.y > order_lift else 0.0
		var row_most: float = width - corner_size.x - 12.0 if corner.visible and corner_size.y > order_lift else width
		var smart_size: Vector2 = smart.get_combined_minimum_size() if smart.visible else Vector2.ZERO
		var smart_left: float = clampf(middle - width * SMART_REACH, row_least, maxf(row_least, row_most - smart_size.x))
		var taken: float = smart_size.x + SMART_GAP if smart.visible else 0.0
		# How high the orders stand over the fight row: over the panel where the two do not fit side by side.
		var order_over: float = order_lift
		if orders.visible:
			# Folded only beside the panel, and only where the whole row would not fit.
			orders.set_folded(smart.visible and orders.full_width() > row_most - row_least - taken)
			var order_size: Vector2 = orders.get_combined_minimum_size()
			var beside: bool = not smart.visible or order_size.x <= row_most - row_least - taken
			if beside:
				smart_left = minf(smart_left, maxf(row_least, row_most - order_size.x - taken))
			else:
				order_over += smart_size.y + ORDER_GAP
			height = maxf(height, order_over + order_size.y)
			orders.size = order_size
			var order_least: float = smart_left + taken if smart.visible and beside else row_least
			orders.position = Vector2(clampf(middle - order_size.x * 0.5, order_least, maxf(order_least, row_most - order_size.x)),
				height - order_over - order_size.y)
		if smart.visible:
			height = maxf(height, order_lift + smart_size.y)
			smart.size = smart_size
			smart.position = Vector2(smart_left, height - order_lift - smart_size.y)
			if orders.visible:
				orders.position.y = height - order_over - orders.size.y
	left_row.size = left_size
	left_row.position = Vector2(0.0, height - left_size.y)
	corner.size = corner_size
	corner.position = Vector2(width - corner_size.x, height - corner_size.y)
	fight_row.size = fight_size
	fight_row.position = Vector2(clampf(middle - fight_size.x * 0.5, least, maxf(least, most - fight_size.x)), height - fight_size.y)
	bars.size = Vector2(width, height)
	return height

## Arranges the fight row for `room` wide at most and returns the width it takes: the cells in one row where they
## fit, else in two; the fight line and the door row side by side where they fit (the door folded first), else
## stacked; as wide as the widest of these on one line, within `room`, and never narrower than the cells.
func fit_fight_row(room: float, line_room: float = INF) -> float:
	cell_row.vertical = false
	if cell_row.get_combined_minimum_size().x > room:
		cell_row.vertical = true
	var cells: float = cell_row.get_combined_minimum_size().x if cell_row.visible else 0.0
	if extra_buttons.visible:
		cells = maxf(cells, extra_buttons.get_combined_minimum_size().x)
	var line: float = target.full_width() if target.visible else 0.0
	var gap: float = float(selected_row.get_theme_constant("separation"))
	var wanted: float = line
	selected_row.vertical = false
	if doors.visible:
		doors.set_folded(false)
		if (line + gap if target.visible else 0.0) + doors.full_width() > room:
			doors.set_folded(true)
		var door: float = doors.get_combined_minimum_size().x
		if target.visible and line + gap + door > room:
			selected_row.vertical = true
			wanted = maxf(line, door)
		else:
			wanted = line + (gap if target.visible else 0.0) + door
	selected_row.visible = target.visible or doors.visible
	var width: float = clampf(maxf(cells, wanted), cells, maxf(cells, minf(room, line_room))) # the line within `line_room`
	return maxf(width, fight_row.get_combined_minimum_size().x)

## The opened-up log's width (Ctrl+T; round 3): wider than at rest, up to READER_SHARE of the window, and never over
## the action block, which stands centred: its widest row (the twelve cells in one row where the band would hold them,
## the variables line) and margins are kept free about the window's middle line.
func reader_width(size: Vector2, resting: float) -> float:
	var one_row: float = ActionButtons.CELL_SIZE * CELLS_EACH * 2 + ActionButtons.CELL_GAP * (CELLS_EACH * 2 - 1)
	# The cells in one row where that still leaves the log wider than at rest, else in their two rows of six: decided by
	# the window alone, so that a layout does not change the next one's answer.
	var cells: float = one_row if size.x * 0.5 - one_row * 0.5 - MARGIN * 2.0 > resting else one_row * 0.5
	var block: float = maxf(maxf(cells, variables.get_combined_minimum_size().x),
		selected_row.get_combined_minimum_size().x if selected_row.visible else 0.0)
	var room: float = size.x * 0.5 - block * 0.5 - MARGIN * 2.0
	return clampf(minf(room, size.x * READER_SHARE), resting, maxf(resting, size.x * READER_SHARE))

## The avatar stands at the top-left inset.
func frame_left() -> float:
	return EDGE_PAD

## Keep a wide log clear of the action block and the lower-right controls.
func window_width(share: float, default_share: float) -> float:
	var wanted: float = clampf(screen.x * default_share, LOG_MIN, LOG_MAX) if share <= 0.0 else screen.x * share
	return clampf(wanted, minf(LOG_MIN, screen.x * 0.4), screen.x * 0.45)

## The room card's width (FEAT.27): the share the user dragged it to, else the width that fits 80 monospace
## characters of the room's prose (InfoBar.prose_card_width()) -- never wider than the viewport's share allows, nor
## narrower than the least a drag may make it. On a screen too small for 80 characters the card takes what the
## viewport allows and its prose wraps (InfoBar._update_prose_wrap()).
func room_card_width() -> float:
	if room_width_share > 0.0:
		return window_width(room_width_share, ROOM_SHARE)
	return clampf(info.prose_card_width(), minf(ROOM_MIN, screen.x * 0.45), screen.x * 0.45)

func place_resize_grips(handles: Array[DockGrip], rect: Rect2, bottom_up: bool, shown: bool) -> void:
	for handle: DockGrip in handles:
		handle.visible = shown
		var edge_y: float = rect.position.y if bottom_up else rect.end.y
		if handle.axes.y == 0:
			handle.position = Vector2(rect.end.x - DockGrip.REACH, rect.position.y + DockGrip.REACH)
			handle.size = Vector2(DockGrip.REACH * 2, maxf(rect.size.y - DockGrip.REACH * 2, 0))
		elif handle.axes.x == 0:
			handle.cover(rect.position.x, edge_y, rect.size.x)
		else:
			handle.position = Vector2(rect.end.x - 8, edge_y - 8)
			handle.size = Vector2(16, 16)

func resize_room(point: Vector2, axes: Vector2) -> void:
	if axes.x != 0:
		room_width_share = window_width(maxf(point.x, 1.0) / screen.x, ROOM_SHARE) / screen.x
	if axes.y != 0:
		if info.autoresize:
			info.set_autoresize(false)
			info.autoresize_toggled.emit(false)
		room_height_share = maxf(point.y - info.position.y, info.get_combined_minimum_size().y) / screen.y
	layout()

func resize_log(point: Vector2, axes: Vector2) -> void:
	if axes.x != 0:
		log_width_share = window_width(maxf(point.x, 1.0) / screen.x, LOG_SHARE) / screen.x
	if console != null and console.expanded:
		console.set_expanded(false)
	if axes.y != 0:
		drag_to(point.y)
	else:
		layout()

## Where the log's lower edge is: on the window's bottom edge.
func dock_bottom() -> float:
	return screen.y

## How tall the bottom window stands in a window of `size`: the share it was dragged to, or opened
## up as far as the minimap allows, and never so short that the room panel or the command line
## would be cut.
func dock_height(size: Vector2) -> float:
	var limits: Vector2 = dock_limits()
	if console != null and console.expanded:
		return limits.y
	return clampf(size.y * dock_share, limits.x, limits.y)

## The least and the most height the bottom window can be given, as x and y: enough for the room
## panel and the command line not to be cut, and no higher than just under the minimap.
func dock_limits() -> Vector2:
	var lowest: float = 80.0
	if console != null and console.visible:
		lowest = maxf(lowest, console.get_combined_minimum_size().y)
	# Up to the room's first lines at most: the room grows downward and gives way to the log.
	# And clear of the player's frame, which stands beside the room's first lines.
	# The frame's foot for this layout's window size (frame_bottom, set at the start of layout()).
	var top_of: float = maxf(EDGE_PAD + 120.0, frame_bottom + EDGE_PAD * 2 + info.get_combined_minimum_size().y if frame.visible else 0.0)
	var highest: float = dock_bottom() - top_of
	return Vector2(lowest, maxf(highest, lowest))

## The top border dragged to `y`: the window stands from there down, within what it may be. A drag
## brings an opened-up window back to the height it is dragged to.
func drag_to(y: float) -> void:
	if screen.y <= 0.0:
		return
	var limits: Vector2 = dock_limits()
	dock_share = clampf(dock_bottom() - y, limits.x, limits.y) / screen.y
	if console != null and console.expanded:
		console.set_expanded(false)
	layout()

## How far above the middle of the window the character should be framed, as a share of the
## window's height: the middle of the free band, not of the screen.
func view_lift() -> float:
	if screen.y <= 0.0:
		return 0.0
	return (screen.y * 0.5 - free_rect.get_center().y) / screen.y
