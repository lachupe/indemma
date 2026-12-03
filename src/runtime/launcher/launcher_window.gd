class_name LauncherWindow
extends Control

# The launcher's window (FEAT.424), the main scene of launcher.pck (launcher.tscn): one line saying what it does
# (checking, downloading N of M with the bytes, installing, starting), a progress bar, the last log lines, and the
# buttons the step allows: Play once installed, Retry after a failure, Offline start when a download broke but a whole
# install is there. When the update server cannot be reached and a whole install is there the window is READY at once:
# Play, the quiet line "Update server not reachable - playing <release>" and a "Check again" link (one click, no
# automatic loop; the user, 2026-12-01: "the launcher should start without updates server being available!"). Go back to <release> while the release before the last update
# is kept; Update and Play when "Update automatically" is off and an update is available. The checkbox "Update
# automatically" shows from the first moment (the user, 2026-12-01: "Automatic updating should be togglable. right
# away on start"). The steps are LauncherRun's; the look is the project's theme.
#
# When the game's last run did not close cleanly (it froze and its watchdog stopped it, it crashed, or the system
# killed it: UncleanExit, FEAT.473), a notice above the rest says so, once, and offers its log: Open the log's folder,
# Copy its path, Dismiss. A #createticket cannot carry a log (a map request takes only a picture of the view, and the
# launcher has no map), so the player attaches the copied path's file by hand.

const WINDOW_SIZE := Vector2i(560, 300)
## The window's extra height while the unclean-exit notice shows.
const NOTICE_HEIGHT: int = 110
const LOG_LINES: int = 4

## Starts the check when the window is ready (off in tests, which set `run` and call check themselves).
@export var auto_start: bool = true

var run: LauncherRun = null
var status: Label = null
var bar: ProgressBar = null
var details: Label = null
var play_button: Button = null
var retry_button: Button = null
## "Check again" beside the READY line when the update server could not be reached.
var check_again_button: LinkButton = null
var offline_button: Button = null
var back_button: Button = null
var update_button: Button = null
var automatic_box: CheckBox = null
## The unclean-exit notice (FEAT.473): its box, its words and its buttons.
var notice: VBoxContainer = null
var notice_text: Label = null
var notice_folder_button: Button = null
var notice_copy_button: Button = null
## (folder: String) -> void, and (text: String) -> void: a test stubs them.
var open_folder: Callable = func(folder: String) -> void: OS.shell_open(folder)
var copy_text: Callable = func(text: String) -> void: DisplayServer.clipboard_set(text)


func _ready() -> void:
	if run == null:
		run = LauncherRun.new(LauncherInstaller.install_root())
	run.quit = func() -> void: get_tree().quit()
	run.changed.connect(show_step)
	run.notice_unclean()
	_build()
	show_unclean()
	if not DisplayServer.get_name() == "headless":
		var window: Window = get_window()
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		window.title = "Indemma launcher"
		var window_size: Vector2i = WINDOW_SIZE + (Vector2i(0, NOTICE_HEIGHT) if notice.visible else Vector2i.ZERO)
		window.min_size = window_size
		window.size = window_size
	show_step()
	if auto_start:
		run.check()


func _process(_delta: float) -> void:
	if run != null and run.step in [LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING]:
		show_step()


## Says the step and shows the buttons it allows.
func show_step() -> void:
	if status == null:
		return
	status.text = step_text()
	bar.visible = run.step in [LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING, LauncherRun.Step.SWITCHING]
	bar.max_value = maxi(1, run.bytes_total)
	bar.value = run.bytes_done()
	var lines: PackedStringArray = run.installer.said.slice(-LOG_LINES)
	details.text = run.problem if run.step in [LauncherRun.Step.FAILED, LauncherRun.Step.RETRYING] \
		else "\n".join(lines)
	play_button.visible = run.step == LauncherRun.Step.READY \
		or (run.step == LauncherRun.Step.AVAILABLE and run.can_start_offline())
	update_button.visible = run.step == LauncherRun.Step.AVAILABLE
	retry_button.visible = run.step == LauncherRun.Step.FAILED
	check_again_button.visible = run.step == LauncherRun.Step.READY and run.offline
	offline_button.visible = run.step == LauncherRun.Step.FAILED and run.can_start_offline()
	var previous: String = run.installer.previous_release() \
		if run.step in [LauncherRun.Step.READY, LauncherRun.Step.AVAILABLE, LauncherRun.Step.FAILED] else ""
	back_button.visible = not previous.is_empty()
	back_button.text = "Go back to %s" % previous


## Shows the unclean-exit notice where the last run left one (run.unclean), with its log's buttons where the log is
## still there.
func show_unclean() -> void:
	notice.visible = not run.unclean.is_empty()
	if not notice.visible:
		return
	var log_path: String = run.unclean_log()
	var at: String = str(run.unclean.get("time", "")).replace("T", " ")
	notice_text.text = "The game did not close cleanly last time%s: it %s.\n%s" % [
		" (%s UTC)" % at if not at.is_empty() else "", UncleanExit.words(run.unclean),
		"Its log: %s" % log_path if not log_path.is_empty() else "Its log is no longer there."]
	notice_folder_button.visible = not log_path.is_empty()
	notice_copy_button.visible = not log_path.is_empty()


## Opens the folder of the unclean run's log.
func open_log_folder() -> void:
	open_folder.call(run.unclean_log().get_base_dir())


## Copies the unclean run's log's path.
func copy_log_path() -> void:
	copy_text.call(run.unclean_log())


## The one line for the step.
func step_text() -> String:
	match run.step:
		LauncherRun.Step.CHECKING:
			return "Checking for updates…"
		LauncherRun.Step.FETCHING:
			return "Downloading %d of %d: %s of %s" % [run.fetch_index + 1, run.fetch_count,
				String.humanize_size(run.bytes_done()), String.humanize_size(run.bytes_total)]
		LauncherRun.Step.VERIFYING:
			return "Checking %s…" % run.verifying_file.get_file()
		LauncherRun.Step.RETRYING:
			return "The download broke; trying once more in %d s…" % ceili(run.retry_after_s)
		LauncherRun.Step.SWITCHING:
			return "Installing…"
		LauncherRun.Step.AVAILABLE:
			return "Update available: %s, %s." % [run.available_release, String.humanize_size(run.available_bytes)]
		LauncherRun.Step.READY:
			if run.offline:
				return "Update server not reachable - playing %s" % (run.release if not run.release.is_empty()
					else "the installed release")
			return "Release %s is installed." % run.release if not run.release.is_empty() else "Installed."
		LauncherRun.Step.RESTARTING:
			return "The launcher was updated; starting it again…"
		LauncherRun.Step.STARTING:
			return "Starting the game…"
		LauncherRun.Step.FAILED:
			return "The update server cannot be reached." if run.offline else "The update did not go through."
	return ""


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var margin := MarginContainer.new()
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var title := Label.new()
	title.text = "Indemma"
	title.add_theme_font_size_override("font_size", 22)
	column.add_child(title)
	notice = VBoxContainer.new()
	notice.visible = false
	column.add_child(notice)
	notice_text = Label.new()
	notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_text.add_theme_color_override("font_color", Color(1.0, 0.8, 0.45))
	notice.add_child(notice_text)
	var notice_buttons := HBoxContainer.new()
	notice.add_child(notice_buttons)
	notice_folder_button = _button(notice_buttons, "Open log folder", open_log_folder)
	notice_copy_button = _button(notice_buttons, "Copy path", copy_log_path)
	_button(notice_buttons, "Dismiss", func() -> void: notice.visible = false)
	var line := HBoxContainer.new()
	column.add_child(line)
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(status)
	check_again_button = LinkButton.new()
	check_again_button.text = "Check again"
	check_again_button.pressed.connect(func() -> void: run.check())
	line.add_child(check_again_button)
	bar = ProgressBar.new()
	bar.show_percentage = false
	column.add_child(bar)
	details = Label.new()
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.modulate = Color(1, 1, 1, 0.7)
	column.add_child(details)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(buttons)
	automatic_box = CheckBox.new()
	automatic_box.text = "Update automatically"
	automatic_box.button_pressed = run.automatic
	automatic_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	automatic_box.toggled.connect(_on_automatic)
	buttons.add_child(automatic_box)
	back_button = _button(buttons, "Go back", run.go_back)
	offline_button = _button(buttons, "Offline start", run.play)
	retry_button = _button(buttons, "Retry", run.check)
	update_button = _button(buttons, "Update", run.update)
	play_button = _button(buttons, "Play", run.play)


func _button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, 0)
	button.pressed.connect(func() -> void: action.call())
	row.add_child(button)
	return button


func _on_automatic(on: bool) -> void:
	run.set_automatic(on)
	if on and run.step == LauncherRun.Step.AVAILABLE:
		run.update()
