class_name LauncherWindow
extends Control

# The launcher's window (FEAT.424), the main scene of launcher.pck (launcher.tscn), on the logo screen (LogoScreen,
# ADR 0209: INDEMMA, the tengwar, the Quenya line, the start-up bar): under the logo one line saying what it does
# (checking, downloading N of M with the bytes, installing, starting), the logo's bar as the progress, the last log lines, and the
# buttons the step allows: Play once installed, Retry after a failure, Offline start when a download broke but a whole
# install is there. When the update server cannot be reached and a whole install is there the window is READY at once:
# Play, the quiet line "Update server not reachable - playing <release>" and a "Check again" link (one click, no
# automatic loop; the user, 2026-12-01: "the launcher should start without updates server being available!"). Go back to <release> while the release before the last update
# is kept; Update and Play when "Update automatically" is off and an update is available. The checkbox "Update
# automatically" shows from the first moment (the user, 2026-12-01: "Automatic updating should be togglable. right
# away on start"). The steps are LauncherRun's; the look is the project's theme.
# "Reset to a fresh start…" (FEAT.510; the user, 2026-12-05: "Add an option to the launcher to completely wipe local
# settings. For me for testing, when i will relaunch new versions, to be able to fully re-live the fresh startup.")
# asks first, listing what goes and where, with a second box to delete the downloaded game too; LauncherWipe does it.
# The same from the command line: `--wipe-settings` (and `--wipe-game` for the game too) wipes without asking, prints
# what went, then the launcher goes on as usual.

const WINDOW_SIZE := Vector2i(1024, 640)
## The logo screen's share of the window's height; the status, details and buttons stand under it.
const LOGO_SHARE: float = 0.72
const LOG_LINES: int = 3
## Wipe for a fresh start without asking (LauncherWipe); the second with the downloaded game too.
const WIPE_FLAG: String = "--wipe-settings"
const WIPE_GAME_FLAG: String = "--wipe-game"

## Starts the check when the window is ready (off in tests, which set `run` and call check themselves).
@export var auto_start: bool = true

var run: LauncherRun = null
var status: Label = null
## The logo screen (ADR 0209), the window's backdrop; its start-up bar is the download's.
var logo: LogoScreen = null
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
## "Reset to a fresh start…" and its confirmation.
var reset_button: Button = null
var reset_dialog: ConfirmationDialog = null
var reset_list: Label = null
var reset_game_box: CheckBox = null


func _ready() -> void:
	if run == null:
		run = LauncherRun.new(LauncherInstaller.install_root())
	run.quit = func() -> void: get_tree().quit()
	run.changed.connect(show_step)
	_build()
	if not DisplayServer.get_name() == "headless":
		var window: Window = get_window()
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		window.title = "Indemma launcher"
		window.min_size = WINDOW_SIZE
		window.size = WINDOW_SIZE
	show_step()
	if auto_start:
		wipe_from_command_line(command_line())
		run.check()


## The program's arguments, before and after "--".
static func command_line() -> PackedStringArray:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	return args


## `--wipe-settings` / `--wipe-game` in `args`: wipes without asking and prints what went. Whether it wiped.
func wipe_from_command_line(args: PackedStringArray) -> bool:
	var game_too: bool = WIPE_GAME_FLAG in args
	if not game_too and WIPE_FLAG not in args:
		return false
	var wipe: LauncherWipe = LauncherWipe.for_release(run.root, game_too)
	for path: String in wipe.targets():
		print("launcher: wiping %s" % path)
	_wiped(wipe, wipe.wipe())
	for line: String in run.installer.said.slice(-1):
		print("launcher: " + line)
	return true


func _process(_delta: float) -> void:
	if run != null and run.step in [LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING]:
		show_step()


## Says the step and shows the buttons it allows.
func show_step() -> void:
	if status == null:
		return
	status.text = step_text()
	logo.set_progress(progress())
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
	reset_button.visible = run.step in [LauncherRun.Step.READY, LauncherRun.Step.AVAILABLE, LauncherRun.Step.FAILED]


## The start-up bar's fill: the bytes so far while downloading, full once installed or starting, empty otherwise.
func progress() -> float:
	match run.step:
		LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING:
			return float(run.bytes_done()) / float(maxi(1, run.bytes_total))
		LauncherRun.Step.SWITCHING, LauncherRun.Step.READY, LauncherRun.Step.RESTARTING, LauncherRun.Step.STARTING:
			return 1.0
	return 0.0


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
	logo = LogoScreen.new()
	logo.logo_share = LOGO_SHARE
	add_child(logo)
	bar = logo.bar
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for side: String in ["margin_left", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 16)
	logo.footer.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	margin.add_child(column)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(line)
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
	line.add_child(status)
	check_again_button = LinkButton.new()
	check_again_button.text = "Check again"
	check_again_button.pressed.connect(func() -> void: run.check())
	line.add_child(check_again_button)
	details = Label.new()
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.size_flags_vertical = Control.SIZE_EXPAND_FILL
	details.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
	details.modulate = Color(1, 1, 1, 0.6)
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
	# "Reset to a fresh start…" stands in the top right corner, apart from the steps' buttons.
	reset_button = Button.new()
	reset_button.text = "Reset to a fresh start…"
	reset_button.flat = true
	reset_button.modulate = Color(1, 1, 1, 0.7)
	reset_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
	reset_button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	reset_button.pressed.connect(ask_reset)
	add_child(reset_button)
	_build_reset_dialog()


func _button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, 0)
	button.pressed.connect(func() -> void: action.call())
	row.add_child(button)
	return button


func _build_reset_dialog() -> void:
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Reset to a fresh start"
	reset_dialog.ok_button_text = "Delete"
	var box := VBoxContainer.new()
	reset_dialog.add_child(box)
	reset_game_box = CheckBox.new()
	reset_game_box.text = "Also delete the downloaded game (re-download everything)"
	reset_game_box.toggled.connect(func(_on: bool) -> void: list_reset())
	box.add_child(reset_game_box)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 150)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	reset_list = Label.new()
	reset_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(reset_list)
	reset_dialog.confirmed.connect(reset)
	add_child(reset_dialog)


## Shows the confirmation: what the wipe deletes and where, what stays.
func ask_reset() -> void:
	reset_game_box.button_pressed = false
	list_reset()
	reset_dialog.popup_centered(Vector2i(540, 280))


func list_reset() -> void:
	var wipe: LauncherWipe = LauncherWipe.for_release(run.root, reset_game_box.button_pressed)
	var gone: PackedStringArray = wipe.targets()
	var lines: PackedStringArray = ["The next start will be like a first install. This deletes:"]
	if gone.is_empty():
		lines.append("  (nothing: it is a fresh start already)")
	for path: String in gone:
		lines.append("  " + path)
	lines.append("Kept:")
	for line: String in wipe.kept():
		lines.append("  " + line)
	reset_list.text = "\n".join(lines)


## Deletes what the confirmation listed (the box as it is now).
func reset() -> void:
	var wipe: LauncherWipe = LauncherWipe.for_release(run.root, reset_game_box.button_pressed)
	_wiped(wipe, wipe.wipe())


func _wiped(wipe: LauncherWipe, failed: PackedStringArray) -> void:
	run.automatic = LauncherRun.read_automatic(run.root)
	if automatic_box != null:
		automatic_box.set_pressed_no_signal(run.automatic)
	run.installer.said.append("reset to a fresh start%s%s" % [" (the downloaded game too)" if wipe.with_game else "",
		"; not deleted: " + "; ".join(failed) if not failed.is_empty() else ""])
	if wipe.with_game and auto_start and status != null and run.step != LauncherRun.Step.CHECKING:
		run.check()
	else:
		show_step()


func _on_automatic(on: bool) -> void:
	run.set_automatic(on)
	if on and run.step == LauncherRun.Step.AVAILABLE:
		run.update()
