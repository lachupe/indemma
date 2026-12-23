class_name LoadingPanel
extends PanelContainer

# The start-up progress monitor on screen (StartupMonitor has the steps, their words and the sums): one line, not a
# card (docs/current/ui-style.md 8.7; the user, 2026-12-03: "The window is covered by shader loading status. Shader
# loading may be wider, take less vertical space"; the Fable review of 2026-12-03, L1-L3):
#
#   [Starting Indemma · 59 %] [the bar, expanding] [Compiling shaders · 206 / 348, dim] [114 s] [Details]
#
# Before a character is in, the line runs along the very bottom edge of the screen, full width less MARGIN either side,
# LINE high. In play (the "Settling · you can move" part, the action bar showing) the same line, at most IN_PLAY_WIDTH
# wide, stands over the action block (Fable's answer to Q6), never over the bar or the lower right. Which of the two
# is in_play()'s one decision, taken again at every placing (each tick, each HUD layout, the action block showing or
# hiding). It is not a window and never stands over one: in both forms it reports its band, from its top to the bottom
# edge (WindowPlace.set_bottom_band()), and every window region stops above it (Hud.window_floor()). Once the run has
# settled it says "Ready in ..." and goes LINGER seconds later, unless its details are open.
#
# Why a step is slow is never on the line: after SLOW_STEP_MS of one step its words gain "· first start only", the one
# fact that matters (L2). Details opens the steps as a Compact window of its own in the middle of the screen (L3): each
# step and its state, the running step's reason, × to close. It hangs under the line (top_level), so it shows only while
# the line does. The line is on the HUD's popup layer (Hud.add_overlay()); only Details and the window take the pointer.

## How long the one line saying the start is over stays, in seconds; longer where the load failed.
const LINGER: float = 4.0
const LINGER_FAILED: float = 10.0
## The space between the line and the screen's edges, and between it and the action block in play.
const MARGIN: float = 12.0
const DETAILS_WIDTH: float = 520.0
var _active_row_box: StyleBoxFlat
var _idle_row_box: StyleBoxEmpty
## The line's height (guide 8.7).
const LINE: float = 28.0
## The most the line is wide in play, over the action block (Q6).
const IN_PLAY_WIDTH: float = 560.0
## A step running this long gains "· first start only" on the line (L2).
const SLOW_STEP_MS: int = 20000
## How often the seconds are brought up to date.
const TICK: float = 0.25
## The title's widest words, for its fixed width (guide 5.6: nothing on the line changes width while it shows).
const TITLES: PackedStringArray = ["Starting Indemma · 100 %", "Loading the map · 100 %", "Settling · 100 % · you can move",
	"Preparing the view · 100 %", "The map did not load"]
## Where the steps are read from (bind()).
var monitor: StartupMonitor
## What the line stands above in play: the action bar's row, Target and Door lines included (set by MapExplorer). While
## it shows, a character is in and the line stands over it; while not, the line runs along the bottom edge.
var above_of: Control:
	set(value):
		if above_of != null and above_of.visibility_changed.is_connected(place):
			above_of.visibility_changed.disconnect(place)
		above_of = value
		if above_of != null:
			above_of.visibility_changed.connect(place)
			place()
## How long the last line stays after the run settled; a test shortens it.
var linger: float = LINGER
var row := HBoxContainer.new()
var title := HudStyle.text("", HudStyle.TITLE_SIZE, &"title")
## The bar for the whole start (StartupMonitor.progress_of()), never going back.
var bar := Meter.new(&"accent")
## The step being waited on, and how far it has got.
var line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## The seconds since the start.
var clock := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var details_button := Button.new()
var let_in_button := Button.new()
var let_in_offered: Callable
var let_in: Callable
## The Details window (L3): the steps, and why the running one takes a while.
var details := PanelContainer.new()
## The Details window's size while open: the largest its contents have asked for since it opened (place()).
var _details_size := Vector2.ZERO
## Why the step being waited on takes a while, once it does: in Details only (L2).
var why := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var headings: Dictionary[String, Label] = {}
## By step id: {"row": the step's VBoxContainer, "name", "state", "explain": its labels}.
var rows: Dictionary[String, Dictionary] = {}
var _tick: float = 0.0
## Seconds since the run was seen settled, or -1 while it is not.
var _since_settled: float = -1.0
## The most the bar has shown in this run, which it never goes back from, and the run it belongs to.
var _shown: float = 0.0
var _shown_run: String = ""
## The title's fixed width (fix_title_width()).
var _title_width: float = 0.0

func _init() -> void:
	name = "LoadingPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over the profile screen's shade, which is added to the same layer after it.
	z_index = 1
	HudStyle.keep_keys_away(self)
	var ground := HudStyle.panel(HudStyle.ink(null, &"surface_window"), 0.0, true)
	ground.border_color = HudStyle.ink(null, &"outline")
	ground.content_margin_left = MARGIN
	ground.content_margin_right = MARGIN
	add_theme_stylebox_override("panel", ground)
	custom_minimum_size.y = LINE
	row.name = "Line"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(row)
	bar.name = "Bar"
	bar.figures.visible = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_stretch_ratio = 2.0
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.clip_text = true
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	HudStyle.bare_button(details_button, "Details", HudStyle.SMALL_SIZE)
	details_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	details_button.pressed.connect(toggle_details)
	HudStyle.bare_button(let_in_button, "Let me in", HudStyle.SMALL_SIZE)
	let_in_button.name = "LetMeIn"
	let_in_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	let_in_button.tooltip_text = "Play now. Shaders keep compiling in the background, so the first sights may stutter."
	let_in_button.visible = false
	let_in_button.pressed.connect(press_let_in)
	for part: Control in [title, line, clock]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		(part as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	for part: Control in [title, bar, line, clock, let_in_button, details_button]:
		row.add_child(part)
	build_details()

func build_details() -> void:
	details.name = "StartupDetails"
	details.visible = false
	DialogStack.join(details, toggle_details)
	details.top_level = true
	details.z_index = 2
	HudStyle.window_ground(details, HudStyle.WINDOW_MARGIN)
	WindowPlace.fit(details, &"compact")
	details.custom_minimum_size.x = DETAILS_WIDTH
	_active_row_box = HudStyle.soft_panel(&"surface_soft", HudStyle.ROUND, 6.0, 2.0)
	_active_row_box.border_width_left = 2
	_active_row_box.border_color = HudStyle.ink(null, &"accent")
	_idle_row_box = StyleBoxEmpty.new()
	_idle_row_box.content_margin_left = 8.0
	_idle_row_box.content_margin_right = 6.0
	_idle_row_box.content_margin_top = 2.0
	_idle_row_box.content_margin_bottom = 2.0
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	details.add_child(column)
	column.add_child(HudStyle.window_head(HudStyle.text("Start-up"), toggle_details))
	var wrap: float = DETAILS_WIDTH - 2.0 * HudStyle.WINDOW_MARGIN - 14.0
	why.name = "Why"
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.custom_minimum_size.x = wrap
	why.visible = false
	column.add_child(why)
	var steps := VBoxContainer.new()
	steps.name = "Steps"
	steps.add_theme_constant_override("separation", 2)
	column.add_child(steps)
	for part: String in [StartupMonitor.LOADING, StartupMonitor.SETTLING]:
		var heading := HudStyle.text(StartupMonitor.HEADINGS[part].to_upper(), HudStyle.TINY_SIZE, &"text_dim")
		headings[part] = heading
		steps.add_child(heading)
		steps.add_child(HudStyle.rule())
		for stage: Dictionary in StartupMonitor.STAGES:
			if stage["part"] == part:
				add_row(steps, stage, wrap)
	add_child(details)
	HudStyle.window_type(details)

func add_row(steps: VBoxContainer, stage: Dictionary, wrap: float) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _idle_row_box)
	var step_row := VBoxContainer.new()
	step_row.add_theme_constant_override("separation", 0)
	var name_line := HBoxContainer.new()
	name_line.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	var step := HudStyle.text(str(stage["name"]), HudStyle.SMALL_SIZE, &"text")
	step.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var short := HudStyle.text(str(stage.get("short", "")), HudStyle.TINY_SIZE, &"text_dim")
	short.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	short.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	short.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	short.clip_text = true
	short.tooltip_text = str(stage.get("short", ""))
	var state := HudStyle.text("...", HudStyle.SMALL_SIZE, &"text_dim")
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var explain := HudStyle.text(str(stage["explain"]), HudStyle.TINY_SIZE, &"text_dim")
	explain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explain.custom_minimum_size.x = wrap
	explain.visible = false
	name_line.add_child(step)
	name_line.add_child(short)
	name_line.add_child(state)
	step_row.add_child(name_line)
	step_row.add_child(explain)
	frame.add_child(step_row)
	steps.add_child(frame)
	rows[str(stage["id"])] = {"frame": frame, "row": step_row, "name": step, "short": short, "state": state, "explain": explain}

## Reads its steps from `source`, from now on.
func bind(source: StartupMonitor) -> void:
	if monitor != null and monitor.changed.is_connected(refresh):
		monitor.changed.disconnect(refresh)
	monitor = source
	monitor.changed.connect(refresh)
	refresh()

func _ready() -> void:
	get_viewport().size_changed.connect(place)
	visibility_changed.connect(place)
	var board: Hud = WindowPlace.hud_of(self)
	if board != null and not board.laid_out.is_connected(place):
		# The action block moves at every layout; the line follows it.
		board.laid_out.connect(place)
	place()
	set_process(visible)

func _exit_tree() -> void:
	WindowPlace.set_bottom_band(0.0)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.loading_panel")
	process_frame_work(delta)
	FrameBudget.end(&"hud.loading_panel")

func process_frame_work(delta: float) -> void:
	if monitor == null:
		return
	_tick += delta
	var ticked: bool = _tick >= TICK
	if ticked:
		_tick = 0.0
	if _since_settled >= 0.0:
		_since_settled += delta
		if gone():
			visible = false
			# Nothing to tick until the next run (a map loaded again): its start_run() makes the monitor emit
			# `changed`, and refresh() wakes the panel. Measured on an Intel iGPU, 0.25-0.33 ms a frame for nothing.
			set_process(false)
		elif ticked:
			# "Ready" lingers while a character comes in: its form follows (the verdict of 2026-12-03, in-game.png).
			place()
		return
	if visible and ticked:
		refresh()

func press_let_in() -> void:
	if let_in.is_valid():
		let_in.call()
	refresh()

## Opens or closes the Details window.
func toggle_details() -> void:
	details.visible = not details.visible
	_details_size = Vector2.ZERO
	details_button.text = "Hide details" if details.visible else "Details"
	# Closed after the run settled: the last line stands its time again, then goes.
	if not details.visible and _since_settled >= 0.0:
		_since_settled = 0.0
	refresh()

## Brings the line up to date from the monitor's snapshot, and shows or hides it.
func refresh() -> void:
	if monitor == null:
		return
	var shot: Dictionary = monitor.snapshot()
	if not bool(shot.get("active", false)):
		visible = false
		set_process(false)
		return
	if str(shot["run"]) != _shown_run:
		_shown_run = str(shot["run"])
		_shown = 0.0
	var settled: bool = bool(shot["settled"])
	var loaded: bool = bool(shot["loaded"])
	var error: String = str(shot["error"])
	var seconds: float = float(shot["elapsed_ms"]) / 1000.0
	_shown = maxf(_shown, StartupMonitor.progress_of(shot))
	bar.set_value(_shown * 100.0, 100.0)
	clock.text = "%d s" % floori(seconds)
	var booted: bool = str(shot["stages"][0]["state"]) == "done"
	if settled:
		if _since_settled < 0.0:
			_since_settled = 0.0
		if not error.is_empty():
			title.text = "The map did not load"
			line.text = error
			HudStyle.tint(line, &"danger")
		else:
			title.text = "Ready"
			line.text = "Ready in %.1f s" % seconds
		why.visible = false
	else:
		_since_settled = -1.0
		HudStyle.tint(line, &"text_dim")
		var percent: int = int(floor(_shown * 100.0))
		if loaded and TypedRead.flag(shot, "world_held", false):
			title.text = "Preparing the view · %d %%" % percent
		elif loaded:
			title.text = "Settling · %d %% · you can move" % percent
		else:
			title.text = ("Starting Indemma · %d %%" if booted else "Loading the map · %d %%") % percent
		var lead: Dictionary = StartupMonitor.headline(shot)
		if not str(lead["id"]).is_empty():
			line.text = bar_words(shot, str(lead["id"]))
		elif line.text.is_empty():
			line.text = "Starting…"
		why.text = str(lead["why"])
		why.visible = not why.text.is_empty()
	line.tooltip_text = line.text
	for step: Dictionary in shot["stages"]:
		var parts: Dictionary = rows.get(str(step["id"]), {})
		if parts.is_empty():
			continue
		var state: String = str(step["state"])
		var running: bool = state == "running"
		var frame: PanelContainer = parts["frame"]
		frame.add_theme_stylebox_override("panel", _active_row_box if running else _idle_row_box)
		var status: Label = parts["state"]
		status.text = "..." if state == "waiting" else StartupMonitor.describe(step)
		HudStyle.tint(status, &"title" if running else &"danger" if state == "failed" else &"text_dim")
		HudStyle.tint(parts["name"] as Label, &"title" if running else &"text_dim" if state in ["done", "skipped"] else &"text")
		HudStyle.tint(parts["short"] as Label, &"text" if running else &"text_dim")
		var explain: Label = parts["explain"]
		explain.text = StartupMonitor.explanation(step)
		explain.visible = state in ["running", "skipped", "failed"]
	visible = not gone()
	# Ticking while it is up (the clock, the linger after the run settled); asleep once gone (_process()).
	set_process(visible)
	place()

static func bar_words(shot: Dictionary, id: String) -> String:
	for step: Dictionary in shot.get("stages", []):
		if str(step.get("id", "")) != id:
			continue
		var words: String = str(step.get("name", ""))
		var done: int = TypedRead.int_of(step, "done", 0)
		var total: int = TypedRead.int_of(step, "total", 0)
		if total > 0:
			words += " · %s / %s" % [StartupMonitor.grouped(done), StartupMonitor.grouped(total)]
		elif done > 0:
			words += " · %s" % StartupMonitor.grouped(done)
		var waits: String = TypedRead.text(step, "waits")
		if not waits.is_empty():
			words += " · " + waits
		elif TypedRead.int_of(step, "elapsed_ms", 0) >= SLOW_STEP_MS:
			words += " · first start only"
		return words
	return ""

## Whether the last line has stood its time since the run settled: `linger`, longer where the load failed; never
## while the details are open.
func gone() -> bool:
	if _since_settled < 0.0 or monitor == null or details.visible:
		return false
	var failed: bool = not str(monitor.snapshot().get("error", "")).is_empty()
	return _since_settled >= (maxf(linger, LINGER_FAILED) if failed else linger)

## Whether a character is in: the action block shows, and the line stands over it (Q6).
func in_play() -> bool:
	return above_of != null and above_of.is_visible_in_tree()

## Before play, along the bottom edge, full width less MARGIN either side; in play, at most IN_PLAY_WIDTH wide,
## centred over the action block at rest. In both, its band to the windows (WindowPlace.set_bottom_band()): the screen's height
## less its top, so that no window lies under it; a change places the HUD's windows again. The Details window in the
## middle above the band.
func place() -> void:
	if not is_inside_tree():
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	fix_title_width()
	var floor_y: float = screen.y
	var width: float = screen.x - 2.0 * MARGIN
	var playing: bool = in_play()
	if playing:
		width = minf(IN_PLAY_WIDTH, width)
		# Over the action block at rest (Hud.action_rest_top()), not its height of the moment: a fight growing the block
		# must not move the line, its band, and with them every open window (the review of 2026-12-03, A3).
		var board: Hud = WindowPlace.hud_of(self)
		floor_y = minf(floor_y, board.action_rest_top() if board != null else above_of.get_global_rect().position.y)
	# In play the title takes its words' own width, not its widest words', so the line holds IN_PLAY_WIDTH.
	title.custom_minimum_size.x = 0.0 if playing else _title_width
	custom_minimum_size.x = maxf(width, 0.0)
	reset_size()
	var height: float = get_combined_minimum_size().y
	position = Vector2(roundf((screen.x - size.x) * 0.5), roundf(maxf(0.0, floor_y - MARGIN - height)))
	var band: float = screen.y - position.y if visible else 0.0
	if not is_equal_approx(band, WindowPlace.bottom_band()):
		WindowPlace.set_bottom_band(band)
		var board: Hud = WindowPlace.hud_of(self)
		if board != null:
			board.windows.place_all.call_deferred()
	if details.visible:
		details.reset_size()
		_details_size = _details_size.max(details.get_combined_minimum_size())
		var room := Vector2(screen.x, screen.y - WindowPlace.bottom_band())
		details.size = _details_size
		details.position = details_corner(room)

func details_corner(room: Vector2) -> Vector2:
	var middle: Vector2 = ((room - _details_size) * 0.5).max(Vector2.ZERO).round()
	var taken: Rect2 = windows_under(Rect2(middle, _details_size))
	if not taken.has_area():
		return middle
	if room.x - taken.end.x >= _details_size.x + 2.0 * MARGIN:
		return Vector2(roundf(taken.end.x + MARGIN), middle.y)
	if taken.position.x >= _details_size.x + 2.0 * MARGIN:
		return Vector2(roundf(taken.position.x - MARGIN - _details_size.x), middle.y)
	return middle

func windows_under(spot: Rect2) -> Rect2:
	var taken := Rect2()
	for node: Node in get_tree().get_nodes_in_group(HudStyle.WINDOW_GROUP):
		var window := node as Control
		if window == null or window == details or not window.is_visible_in_tree():
			continue
		var rect: Rect2 = window.get_global_rect()
		if rect.intersects(spot):
			taken = rect if not taken.has_area() else taken.merge(rect)
	return taken

## The title's width, fixed at its widest words (TITLES) so that the bar does not move as the percent grows (before
## play; place()).
func fix_title_width() -> void:
	var font: Font = title.get_theme_font(&"font")
	if font == null or _title_width > 0.0:
		return
	var size_of: int = title.get_theme_font_size(&"font_size")
	var widest: float = 0.0
	for words: String in TITLES:
		widest = maxf(widest, font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, size_of).x)
	_title_width = ceilf(widest)
