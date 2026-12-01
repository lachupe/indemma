class_name LoadingPanel
extends PanelContainer

# The start-up progress monitor on screen (StartupMonitor has the steps, their words and the sums). Compact, after
# the user's word on the first version (2026-09-30: "a huge window with lots of text and unclear status or
# progress"): a title with the seconds since the start, ticking; one bar for the whole start (StartupMonitor.
# progress_of()); one line naming the step being waited on and how far it has got; and, once that step is slow, one
# short line saying why (StartupMonitor.headline()). Details (the button; F12 until 2026-10-01, when the F keys went to play) opens the full list of
# steps under their two headings, each with its time or count, and the reason of any step running, skipped or
# failed.
#
# It stands centred across the bottom of the window, on the HUD's popup layer (Hud.add_overlay()), over the start window
# and the character screens, which stand in the middle and above it (FEAT.220; Hud.CHARACTER_LIFT). Only the Details
# button takes the pointer. The UI's stretch (project.godot, canvas_items over 1280 x 800) scales it with the window, so
# it reads the same at 1280 x 800 and at 4K.
#
# Once the run has settled it says "Ready in ..." and goes LINGER seconds later, unless its details are open.

const ProfileScreenScript = preload("res://src/runtime/hud/profile_screen.gd")

## How long the one line saying the start is over stays, in seconds; longer where the load failed.
const LINGER: float = 4.0
const LINGER_FAILED: float = 10.0
const MARGIN: float = 12.0
const WIDTH: float = 460.0
## The panel's margins and edge, either side together: the width its wrapping lines get is WIDTH less this.
const INSIDE: float = 22.0
## How often the seconds are brought up to date.
const TICK: float = 0.25
## Where the steps are read from (bind()).
var monitor: StartupMonitor
## The window the panel keeps clear of while it is up: the profile screen (set by MapExplorer).
var beside_of: Control
## What the panel stands above at the bottom of the window: the action bar's row, Target and Door lines included (set by MapExplorer), so it never covers it.
var above_of: Control
## How long the last line stays after the run settled; a test shortens it.
var linger: float = LINGER
var box := VBoxContainer.new()
var title := HudStyle.label("", HudStyle.TITLE_SIZE, HudStyle.TITLE)
## The seconds since the start, on the title's right.
var clock := HudStyle.label("", HudStyle.BODY_SIZE, HudStyle.TEXT)
var details_button := Button.new()
var bar := ProgressBar.new()
## The step being waited on, and how far it has got.
var line := HudStyle.label("", HudStyle.BODY_SIZE, HudStyle.TEXT)
## Why that step takes a while, once it does.
var why := HudStyle.label("", HudStyle.SMALL_SIZE, HudStyle.DIM)
## The full list of steps, shown with Details.
var details := VBoxContainer.new()
var headings: Dictionary[String, Label] = {}
## By step id: {"row": the step's VBoxContainer, "name", "state", "explain": its labels}.
var rows: Dictionary[String, Dictionary] = {}
var _tick: float = 0.0
## Seconds since the run was seen settled, or -1 while it is not.
var _since_settled: float = -1.0
## The most the bar has shown in this run, which it never goes back from, and the run it belongs to.
var _shown: float = 0.0
var _shown_run: String = ""

func _init() -> void:
	name = "LoadingPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Over the profile screen's shade, which is added to the same layer after it.
	z_index = 1
	HudStyle.keep_keys_away(self)
	# Nearly opaque: the room panel's words under it showed through the HUD's DENSE ground.
	add_theme_stylebox_override("panel", HudStyle.panel(Color(HudStyle.DENSE, 0.96), 10.0, true))
	custom_minimum_size.x = WIDTH
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	add_child(box)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 10)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	HudStyle.bare_button(details_button, "Details", HudStyle.SMALL_SIZE)
	details_button.add_theme_color_override("font_color", HudStyle.DIM)
	details_button.pressed.connect(toggle_details)
	head.add_child(title)
	head.add_child(clock)
	head.add_child(details_button)
	box.add_child(head)
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.0
	bar.show_percentage = false
	bar.custom_minimum_size.y = 6.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ground := StyleBoxFlat.new()
	ground.bg_color = HudStyle.fade(0.08)
	ground.set_corner_radius_all(3)
	var fill := StyleBoxFlat.new()
	fill.bg_color = HudStyle.TITLE
	fill.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", ground)
	bar.add_theme_stylebox_override("fill", fill)
	box.add_child(bar)
	for label: Label in [title, clock, line, why]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for label: Label in [line, why]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# A wrapping label is as tall as its words at the width it is given before the layout: given none, one word
		# a line.
		label.custom_minimum_size.x = WIDTH - INSIDE
	box.add_child(line)
	box.add_child(why)
	why.visible = false
	details.mouse_filter = Control.MOUSE_FILTER_IGNORE
	details.add_theme_constant_override("separation", 1)
	details.visible = false
	box.add_child(details)
	for part: String in [StartupMonitor.LOADING, StartupMonitor.SETTLING]:
		var heading := HudStyle.label(StartupMonitor.HEADINGS[part], HudStyle.SMALL_SIZE, HudStyle.WARNING)
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		headings[part] = heading
		details.add_child(heading)
		for stage: Dictionary in StartupMonitor.STAGES:
			if stage["part"] == part:
				add_row(stage)

## One step's row in the details: its name, and how far it has got on the right; under them, smaller and muted, what
## it is and why it can be slow, shown while it runs and where it was skipped or failed.
func add_row(stage: Dictionary) -> void:
	var row := VBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 0)
	var name_line := HBoxContainer.new()
	name_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var step := HudStyle.label(str(stage["name"]), HudStyle.SMALL_SIZE, HudStyle.TEXT)
	step.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var state := HudStyle.label("waiting", HudStyle.SMALL_SIZE, HudStyle.DIM)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var explain := HudStyle.label(str(stage["explain"]), HudStyle.TINY_SIZE, HudStyle.DIM)
	explain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	explain.custom_minimum_size.x = WIDTH - INSIDE
	explain.visible = false
	for label: Label in [step, state, explain]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_line.add_child(step)
	name_line.add_child(state)
	row.add_child(name_line)
	row.add_child(explain)
	details.add_child(row)
	rows[str(stage["id"])] = {"row": row, "name": step, "state": state, "explain": explain}

## Reads its steps from `source`, from now on.
func bind(source: StartupMonitor) -> void:
	if monitor != null and monitor.changed.is_connected(refresh):
		monitor.changed.disconnect(refresh)
	monitor = source
	monitor.changed.connect(refresh)
	refresh()

func _ready() -> void:
	get_viewport().size_changed.connect(place)
	place()
	set_process(visible)

func _process(delta: float) -> void:
	if monitor == null:
		return
	if _since_settled >= 0.0:
		_since_settled += delta
		if gone():
			visible = false
			# Nothing to tick until the next run (a map loaded again): its start_run() makes the monitor emit
			# `changed`, and refresh() wakes the panel. Measured on an Intel iGPU, 0.25-0.33 ms a frame for nothing.
			set_process(false)
		return
	_tick += delta
	if visible and _tick >= TICK:
		_tick = 0.0
		refresh()

## Opens or closes the full list of steps.
func toggle_details() -> void:
	details.visible = not details.visible
	details_button.text = "Hide details" if details.visible else "Details"
	# Closed after the run settled: the last line stands its time again, then goes.
	if not details.visible and _since_settled >= 0.0:
		_since_settled = 0.0
	refresh()

## Brings the panel up to date from the monitor's snapshot, and shows or hides it.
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
	bar.value = _shown
	clock.text = "%.1f s" % seconds
	var booted: bool = str(shot["stages"][0]["state"]) == "done"
	if settled:
		if _since_settled < 0.0:
			_since_settled = 0.0
		if not error.is_empty():
			title.text = "The map did not load"
			line.text = error
		else:
			title.text = "Ready"
			line.text = "Ready in %.1f s: loading %.1f s, then settling %.1f s." % [seconds,
				float(shot["loaded_ms"]) / 1000.0, (float(shot["settled_ms"]) - float(shot["loaded_ms"])) / 1000.0]
		why.visible = false
	else:
		_since_settled = -1.0
		var percent: int = int(floor(_shown * 100.0))
		if loaded:
			title.text = "Settling · %d %% · you can move" % percent
		else:
			title.text = ("Starting Indemma · %d %%" if booted else "Loading the map · %d %%") % percent
		var lead: Dictionary = StartupMonitor.headline(shot)
		if not str(lead["id"]).is_empty():
			line.text = str(lead["text"])
		elif line.text.is_empty():
			line.text = "Starting…"
		why.text = str(lead["why"])
		why.visible = not why.text.is_empty()
	for row: Dictionary in shot["stages"]:
		var parts: Dictionary = rows.get(str(row["id"]), {})
		if parts.is_empty():
			continue
		var state: String = str(row["state"])
		var status: Label = parts["state"]
		status.text = StartupMonitor.describe(row)
		status.add_theme_color_override("font_color", HudStyle.TITLE if state == "running"
			else HudStyle.DANGER if state == "failed" else HudStyle.DIM)
		(parts["name"] as Label).add_theme_color_override("font_color", HudStyle.DIM if state in ["done", "skipped"]
			else HudStyle.TEXT)
		var explain: Label = parts["explain"]
		explain.text = StartupMonitor.explanation(row)
		explain.visible = state in ["running", "skipped", "failed"]
	visible = not gone()
	# Ticking while it is up (the clock, the linger after the run settled); asleep once gone (_process()).
	set_process(visible)
	place()

## Whether the last line has stood its time since the run settled: `linger`, longer where the load failed; never
## while the details are open.
func gone() -> bool:
	if _since_settled < 0.0 or monitor == null or details.visible:
		return false
	var failed: bool = not str(monitor.snapshot().get("error", "")).is_empty()
	return _since_settled >= (maxf(linger, LINGER_FAILED) if failed else linger)

## Stands centred across the bottom of the window (FEAT.220: the start window and the character screens have the middle
## and above it), clear of the window's edge. Never past the window's edges.
func place() -> void:
	if not is_inside_tree():
		return
	var screen: Vector2 = get_viewport().get_visible_rect().size
	custom_minimum_size.x = minf(WIDTH, screen.x - 2.0 * MARGIN)
	reset_size()
	var height: float = get_combined_minimum_size().y
	var floor_y: float = screen.y
	if above_of != null and above_of.is_visible_in_tree():
		floor_y = minf(floor_y, above_of.get_global_rect().position.y)
	var y: float = clampf(floor_y - MARGIN - height, 0.0, maxf(0.0, floor_y - MARGIN - height))
	position = Vector2(roundf((screen.x - size.x) * 0.5), roundf(y))
