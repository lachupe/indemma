class_name LoadingPanel
extends PanelContainer

# The start-up progress monitor on screen (StartupMonitor has the steps, their words and the sums): one line, not a
# card (docs/current/ui-style.md 8.7; the user, 2026-12-03: "The window is covered by shader loading status. Shader
# loading may be wider, take less vertical space"; the Fable review of 2026-12-03, L1-L3):
#
#   [Starting Indemma · 59 %] [the bar, expanding] [Compiling shaders · 206 / 348, dim] [114 s] [Details]
#
# Before a character is in, the line runs along the very bottom edge of the screen, full width less MARGIN either side,
# LINE high, and reports its band to the windows (WindowPlace.set_bottom_band()). In play (the "Settling · you can move"
# part, a character in) it is a slim line, at most IN_PLAY_WIDTH wide, at the top centre right under the status
# strip and beside the minimap (Hud.loading_slot(); the user, 2026-12-22: "well, ok"); it takes no band at the bottom
# then. Which of the two is in_play()'s one decision, taken again at every placing (each tick, each HUD layout, the
# gate going in or out). Once the run has settled it says "Ready in ..." and goes LINGER seconds later,
# unless its details are open.
#
# Why a step is slow is never on the line: after SLOW_STEP_MS of one step its words gain "· first start only", the one
# fact that matters (L2). Details opens the steps as a Compact window of its own in the middle of the screen (L3): each
# step and its state, the running step's reason, × to close. It hangs under the line (top_level), so it shows only while
# the line does. The line is on the HUD's popup layer (Hud.add_overlay()); only Details and the window take the pointer.

const LINGER: float = 4.0
const LINGER_FAILED: float = 10.0
const MARGIN: float = 12.0
const DETAILS_WIDTH: float = 420.0
var _active_row_box: StyleBoxFlat
var _idle_row_box: StyleBoxEmpty
const LINE: float = 28.0
const IN_PLAY_WIDTH: float = 560.0
const SLOW_STEP_MS: int = 20000
const TICK: float = 0.25
const TITLES: PackedStringArray = ["Starting Indemma · 100 %", "Loading the map · 100 %", "Settling · 100 % · you can move",
	"Preparing the view · 100 %", "The map did not load"]
var monitor: StartupMonitor
var gate: MapGate
var linger: float = LINGER
var row := HBoxContainer.new()
var title := HudStyle.text("", HudStyle.TITLE_SIZE, &"title")
var bar := Meter.new(&"accent")
var line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var clock := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var details_button := Button.new()
var let_in_button := Button.new()
var let_in_offered: Callable
var let_in: Callable
var details := PanelContainer.new()
var _details_size := Vector2.ZERO
var summary := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var renderer_footer := HudStyle.text("", HudStyle.TINY_SIZE, &"text_dim")
var why := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var headings: Dictionary[String, Label] = {}
var rows: Dictionary[String, Dictionary] = {}
var _tick: float = 0.0
var _since_settled: float = -1.0
var _shown: float = 0.0
var _shown_run: String = ""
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
	summary.name = "Summary"
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary.custom_minimum_size.x = wrap
	column.add_child(summary)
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
			if stage["part"] == part and str(stage["id"]) != StartupMonitor.RENDERER:
				add_row(steps, stage, wrap)
	renderer_footer.name = "RendererFooter"
	renderer_footer.mouse_filter = Control.MOUSE_FILTER_PASS
	renderer_footer.visible = false
	column.add_child(renderer_footer)
	add_child(details)
	HudStyle.window_type(details)

func add_row(steps: VBoxContainer, stage: Dictionary, wrap: float) -> void:
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_PASS
	frame.add_theme_stylebox_override("panel", _idle_row_box)
	var step_row := VBoxContainer.new()
	step_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	step_row.add_theme_constant_override("separation", 0)
	var name_line := HBoxContainer.new()
	name_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_line.add_theme_constant_override("separation", HudStyle.GAP_COLUMN)
	var mark := HudStyle.text("○", HudStyle.SMALL_SIZE, &"text_dim")
	mark.custom_minimum_size.x = 14.0
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var step := HudStyle.text(str(stage["name"]), HudStyle.SMALL_SIZE, &"text")
	step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	step.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	step.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var state := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	state.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var explain := HudStyle.text(str(stage["explain"]), HudStyle.TINY_SIZE, &"text_dim")
	explain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explain.custom_minimum_size.x = wrap
	explain.visible = false
	explain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_line.add_child(mark)
	name_line.add_child(step)
	name_line.add_child(state)
	step_row.add_child(name_line)
	step_row.add_child(explain)
	frame.add_child(step_row)
	steps.add_child(frame)
	rows[str(stage["id"])] = {"frame": frame, "row": step_row, "mark": mark, "name": step, "state": state, "explain": explain}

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
		board.laid_out.connect(place)
	place()
	set_process(visible)

func _exit_tree() -> void:
	WindowPlace.set_bottom_band(0.0)
	WindowPlace.set_top_band(0.0)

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
	var remaining: int = StartupMonitor.remaining_ms(shot)
	_shown = maxf(_shown, StartupMonitor.progress_of(shot))
	bar.set_value(_shown * 100.0, 100.0)
	if not settled and remaining >= 0:
		clock.text = "%d s · %s" % [floori(seconds), StartupMonitor.format_remaining(remaining)]
	else:
		clock.text = "%d s" % floori(seconds)
	var booted: bool = str(shot["stages"][0]["state"]) == "done"
	if settled:
		if _since_settled < 0.0:
			_since_settled = 0.0
		if not error.is_empty():
			title.text = "The map did not load"
			line.text = error
			summary.text = error
			HudStyle.tint(line, &"danger")
		else:
			title.text = "Ready"
			line.text = "Ready in %.1f s" % seconds
			summary.text = line.text
		why.visible = false
	else:
		_since_settled = -1.0
		HudStyle.tint(line, &"text_dim")
		summary.text = "%d s elapsed · %s" % [floori(seconds), StartupMonitor.format_remaining(remaining)]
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
		var step_id: String = str(step["id"])
		if step_id == StartupMonitor.RENDERER:
			var label: String = str(step.get("label", ""))
			renderer_footer.text = "Renderer: %s" % label if not label.is_empty() else ""
			renderer_footer.tooltip_text = StartupMonitor.explanation(step)
			renderer_footer.visible = not label.is_empty()
			continue
		var parts: Dictionary = rows.get(step_id, {})
		if parts.is_empty():
			continue
		var state: String = str(step["state"])
		var running: bool = state == "running"
		var frame: PanelContainer = parts["frame"]
		frame.add_theme_stylebox_override("panel", _active_row_box if running else _idle_row_box)
		var short_text: String = str(step.get("short", ""))
		var full_explain: String = StartupMonitor.explanation(step)
		frame.tooltip_text = "%s — %s" % [short_text, full_explain] if not short_text.is_empty() else full_explain
		var mark_label: Label = parts["mark"]
		mark_label.text = status_mark(state)
		HudStyle.tint(mark_label, &"title" if running else &"danger" if state == "failed" else &"text_dim")
		mark_label.modulate.a = 0.55 if state == "skipped" else 1.0
		var status: Label = parts["state"]
		status.text = row_state_text(step)
		HudStyle.tint(status, &"title" if running else &"danger" if state == "failed" else &"text_dim")
		HudStyle.tint(parts["name"] as Label, &"title" if running else &"danger" if state == "failed" else &"text_dim" if state in ["done", "skipped"] else &"text")
		var explain: Label = parts["explain"]
		explain.text = full_explain
		explain.visible = state == "failed"
	visible = not gone()
	set_process(visible)
	place()

static func status_mark(state: String) -> String:
	match state:
		"done":
			return "✓"
		"running":
			return "▶"
		"skipped":
			return "–"
		"failed":
			return "!"
	return "○"

static func row_state_text(step: Dictionary) -> String:
	var state: String = str(step.get("state", "waiting"))
	match state:
		"done":
			return "%.1f s" % (TypedRead.num(step, "elapsed_ms", TypedRead.num(step, "ms")) / 1000.0)
		"skipped":
			return "skipped"
		"failed":
			return "failed"
		"waiting":
			var typical: int = TypedRead.int_of(step, "typical_ms", 0)
			if typical >= 1000:
				return "~%d s" % int(round(float(typical) / 1000.0))
			return ""
	var done: int = TypedRead.int_of(step, "done", 0)
	var total: int = TypedRead.int_of(step, "total", 0)
	var elapsed: int = TypedRead.int_of(step, "elapsed_ms", 0)
	if total > 0:
		var text: String = "%s / %s" % [StartupMonitor.grouped(done), StartupMonitor.grouped(total)]
		if done > 0 and total > done and elapsed >= 500:
			var left_ms: int = int(round(float(elapsed) * float(total - done) / float(done)))
			text += " · ~%d s" % maxi(1, int(ceil(float(left_ms) / 1000.0)))
		return text
	if done > 0:
		return "%s · %.1f s" % [StartupMonitor.grouped(done), float(elapsed) / 1000.0]
	return "%.1f s" % (float(elapsed) / 1000.0)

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

## Whether a character is in: the gate says so.
func in_play() -> bool:
	return gate != null and gate.in_game

func place() -> void:
	if not is_inside_tree():
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	fix_title_width()
	var board: Hud = WindowPlace.hud_of(self)
	var playing: bool = in_play()
	var width: float = screen.x - 2.0 * MARGIN
	var slot := Rect2(MARGIN, MARGIN, width, 0.0)
	if playing:
		if board != null:
			slot = board.loading_slot()
		width = minf(IN_PLAY_WIDTH, slot.size.x)
	title.custom_minimum_size.x = 0.0 if playing else _title_width
	custom_minimum_size.x = maxf(width, 0.0)
	reset_size()
	var height: float = get_combined_minimum_size().y
	if playing:
		var left: float = clampf((screen.x - size.x) * 0.5, slot.position.x, maxf(slot.end.x - size.x, slot.position.x))
		position = Vector2(roundf(left), roundf(slot.position.y))
	else:
		position = Vector2(roundf((screen.x - size.x) * 0.5), roundf(maxf(0.0, screen.y - MARGIN - height)))
	var band: float = screen.y - position.y if visible and not playing else 0.0
	var top_edge: float = position.y + size.y if visible and playing else 0.0
	if not is_equal_approx(band, WindowPlace.bottom_band()) or not is_equal_approx(top_edge, WindowPlace.top_band()):
		WindowPlace.set_bottom_band(band)
		WindowPlace.set_top_band(top_edge)
		if board != null:
			board.queue_layout()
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
