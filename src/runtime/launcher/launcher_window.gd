class_name LauncherWindow
extends Control


const WINDOW_SIZE := Vector2i(1080, 680)
const LOGO_SHARE: float = 0.72
const LEFT_WIDTH: float = 340.0
const LOG_LINES: int = 4
const NOTES_HEIGHT: float = 420.0
const WIPE_FLAG: String = "--wipe-settings"
const WIPE_GAME_FLAG: String = "--wipe-game"

const CARD_BG := Color8(23, 20, 17, 238)
const WELL_BG := Color8(18, 15, 13, 244)
const CARD_BORDER := Color8(84, 70, 52)
const ORNAMENT_LINE := Color(0.69, 0.55, 0.34, 0.24)
const ORNAMENT_MARK := Color(0.76, 0.62, 0.39, 0.45)
const PRIMARY_BG := Color8(184, 147, 88)
const PRIMARY_HOVER := Color8(204, 166, 104)
const PRIMARY_PRESSED := Color8(152, 120, 68)
const PRIMARY_INK := Color8(22, 18, 14)
const BUTTON_BG := Color8(38, 33, 27)
const BUTTON_HOVER := Color8(52, 45, 37)
const BUTTON_PRESSED := Color8(29, 25, 20)
const TEXT_DIM := Color8(176, 165, 145)
const DOT_GOOD := Color8(134, 176, 114)
const DOT_WARN := Color8(216, 164, 82)
const DOT_BAD := Color8(211, 107, 82)
const DISK_FILL := DOT_GOOD

const TOOL_ROLLBACK: int = 1
const TOOL_CHECK: int = 2
const TOOL_RESET: int = 3
const TOOL_GPU: int = 4

@export var auto_start: bool = true

var run: LauncherRun = null
var status: Label = null
var status_dot: Label = null
var logo: LogoScreen = null
var bar: ProgressBar = null
var disk_bar: ProgressBar = null
var download_value: Label = null
var disk_value: Label = null
var details: Label = null
var details_panel: PanelContainer = null
var summary_label: Label = null
var log_toggle: Button = null
var log_expanded: bool = false
var notes_card: PanelContainer = null
var notes_heading: Label = null
var notes_badge: Label = null
var notes_view: RichTextLabel = null
var notes_empty: Label = null
var notes_source: String = ""
var play_button: Button = null
var retry_button: Button = null
var check_again_button: LinkButton = null
var offline_button: Button = null
var back_button: Button = null
var update_button: Button = null
var tools_button: MenuButton = null
var automatic_box: CheckBox = null
var reset_button: Button = null
var reset_dialog: ConfirmationDialog = null
var reset_list: Label = null
var reset_game_box: CheckBox = null
var graphics_button: Button = null
var graphics_dialog: AcceptDialog = null
var graphics_why: Label = null
var graphics_pickers: Dictionary[String, OptionButton] = {}
var performance_boxes: Dictionary[String, CheckBox] = {}
var graphics_shown: bool = false
var notice: VBoxContainer = null
var notice_text: Label = null
var notice_folder_button: Button = null
var notice_copy_button: Button = null
var open_folder: Callable = func(folder: String) -> void: OS.shell_open(folder)
var copy_text: Callable = func(text: String) -> void: DisplayServer.clipboard_set(text)


func _ready() -> void:
	if run == null:
		run = LauncherRun.new(LauncherInstaller.install_root())
	run.quit = func() -> void: get_tree().quit()
	if run.graphics == null:
		run.graphics = LauncherGraphics.load_state(run.root.path_join(LauncherRun.SETTINGS))
	run.changed.connect(show_step)
	run.notice_unclean()
	_build()
	show_unclean()
	if not DisplayServer.get_name() == "headless":
		var window: Window = get_window()
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		window.title = "Indemma launcher"
		window.min_size = WINDOW_SIZE
		window.size = WINDOW_SIZE
	show_step()
	if auto_start:
		if run.start_from_app(handed_over(command_line())):
			return
		await wipe_from_command_line(command_line())
		run.check()


static func handed_over(args: PackedStringArray) -> PackedStringArray:
	var out: PackedStringArray = []
	for flag: String in [WIPE_FLAG, WIPE_GAME_FLAG]:
		if flag in args:
			out.append(flag)
	return out


static func command_line() -> PackedStringArray:
	var args: PackedStringArray = OS.get_cmdline_args()
	args.append_array(OS.get_cmdline_user_args())
	return args


func wipe_from_command_line(args: PackedStringArray) -> bool:
	if run.checking:
		return false
	var game_too: bool = WIPE_GAME_FLAG in args
	if not game_too and WIPE_FLAG not in args:
		return false
	var wipe: LauncherWipe = LauncherWipe.for_release(run.root, game_too)
	for path: String in wipe.targets():
		print("launcher: wiping %s" % path)
	await wipe_when_saved(wipe)
	for line: String in run.installer.said.slice(-1):
		print("launcher: " + line)
	return true


func _process(_delta: float) -> void:
	if run != null and run.step in [LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING]:
		show_step()


func show_unclean() -> void:
	notice.visible = not run.unclean.is_empty()
	if not notice.visible:
		return
	var log_path: String = run.unclean_log()
	var at: String = str(run.unclean.get("time", "")).replace("T", " ")
	notice_text.text = "The game did not close cleanly last time%s: it %s.\n%s" % [
		" (%s UTC)" % at if not at.is_empty() else "", UncleanExit.words(run.unclean),
		"Its log: %s" % log_path if not log_path.is_empty() else "Its log is no longer there."]
	var earlier: Dictionary = TypedRead.dict_of(run.unclean.get(UncleanExit.EARLIER, {}))
	if not earlier.is_empty():
		var earlier_log: String = str(earlier.get("log", ""))
		notice_text.text += "\nAn earlier run did not close cleanly either: it %s.%s" % [UncleanExit.words(earlier),
			" Its log: %s" % earlier_log if not earlier_log.is_empty() and FileAccess.file_exists(earlier_log) else ""]
	notice_folder_button.visible = not log_path.is_empty()
	notice_copy_button.visible = not log_path.is_empty()


func open_log_folder() -> void:
	open_folder.call(run.unclean_log().get_base_dir())


func copy_log_path() -> void:
	copy_text.call(run.unclean_log())


func show_step() -> void:
	if status == null:
		return
	var text_now: String = step_text()
	status.text = text_now
	status_dot.add_theme_color_override("font_color", _status_colour())
	var download_frac: float = progress()
	var disk_frac: float = disk_progress()
	logo.set_progress(download_frac)
	bar.value = download_frac
	disk_bar.value = disk_frac
	download_value.text = _download_readout()
	disk_value.text = _disk_readout()
	var lines: PackedStringArray = run.installer.said.slice(-LOG_LINES)
	var is_error: bool = run.step in [LauncherRun.Step.FAILED, LauncherRun.Step.RETRYING]
	details.text = run.problem if is_error else "\n".join(lines)
	summary_label.text = _summary_text(text_now, lines)
	details_panel.visible = (log_expanded or is_error) and not details.text.strip_edges().is_empty()
	log_toggle.text = "Log ▾" if details_panel.visible else "Log ▸"
	if run.notes != notes_source:
		notes_source = run.notes
		notes_view.text = LauncherNotes.to_bbcode(notes_source)
		notes_view.scroll_to_line(0)
	var has_notes: bool = not notes_source.is_empty() and run.step != LauncherRun.Step.FAILED
	notes_view.visible = has_notes
	notes_empty.visible = not has_notes
	notes_empty.text = run.problem if run.step == LauncherRun.Step.FAILED else "Release notes appear here once an update is checked."
	var version_tag: String = _notes_version()
	notes_heading.text = "What's New"
	notes_badge.text = version_tag
	notes_badge.visible = not version_tag.is_empty()
	play_button.visible = run.step == LauncherRun.Step.READY \
		or (run.step == LauncherRun.Step.AVAILABLE and run.can_start_offline())
	update_button.visible = run.step == LauncherRun.Step.AVAILABLE
	_style_button(play_button, not update_button.visible)
	retry_button.visible = run.step == LauncherRun.Step.FAILED
	check_again_button.visible = run.step == LauncherRun.Step.READY and run.offline
	offline_button.visible = run.step == LauncherRun.Step.FAILED and run.can_start_offline()
	var previous: String = run.installer.previous_release() \
		if run.step in [LauncherRun.Step.READY, LauncherRun.Step.AVAILABLE, LauncherRun.Step.FAILED] else ""
	back_button.visible = not previous.is_empty()
	back_button.text = "Go back to %s" % previous
	var can_reset: bool = run.step in [LauncherRun.Step.READY, LauncherRun.Step.AVAILABLE, LauncherRun.Step.FAILED]
	reset_button.visible = can_reset
	graphics_button.visible = play_button.visible
	_refresh_tools(previous, can_reset)
	if graphics_button.visible and not graphics_shown and run.graphics.open and DisplayServer.get_name() != "headless":
		graphics_shown = true
		open_graphics()


func _status_colour() -> Color:
	match run.step:
		LauncherRun.Step.READY, LauncherRun.Step.SAVING, LauncherRun.Step.STARTING:
			return DOT_WARN if run.offline else DOT_GOOD
		LauncherRun.Step.AVAILABLE, LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING, LauncherRun.Step.SWITCHING, LauncherRun.Step.RESTARTING:
			return DOT_WARN
		LauncherRun.Step.FAILED, LauncherRun.Step.RETRYING:
			return DOT_BAD
	return TEXT_DIM


func _notes_version() -> String:
	if not run.available_release.is_empty():
		return run.available_release
	return run.release


func _summary_text(step_line: String, lines: PackedStringArray) -> String:
	if run.step == LauncherRun.Step.READY and not run.offline and not run.release.is_empty():
		return "Up to date · Release %s" % run.release
	if not lines.is_empty() and run.step in [LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING, LauncherRun.Step.SWITCHING]:
		return lines[lines.size() - 1]
	return step_line


func _refresh_tools(previous: String, can_reset: bool) -> void:
	if tools_button == null:
		return
	var popup: PopupMenu = tools_button.get_popup()
	popup.clear()
	if not previous.is_empty():
		popup.add_item("Go back to %s" % previous, TOOL_ROLLBACK)
	if can_reset:
		popup.add_item("Check for updates", TOOL_CHECK)
	popup.add_check_item("Profile GPU on next Play", TOOL_GPU)
	popup.set_item_checked(popup.get_item_index(TOOL_GPU), run.profile_gpu)
	if can_reset:
		popup.add_separator()
		popup.add_item("Reset to a fresh start…", TOOL_RESET)
	tools_button.visible = popup.item_count > 0


func _on_tool_pressed(id: int) -> void:
	match id:
		TOOL_GPU:
			run.profile_gpu = not run.profile_gpu
			var popup: PopupMenu = tools_button.get_popup()
			popup.set_item_checked(popup.get_item_index(id), run.profile_gpu)
		TOOL_ROLLBACK:
			run.go_back()
		TOOL_CHECK:
			run.check()
		TOOL_RESET:
			ask_reset()


func progress() -> float:
	match run.step:
		LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING:
			return float(run.bytes_done()) / float(maxi(1, run.bytes_total))
		LauncherRun.Step.SWITCHING, LauncherRun.Step.READY, LauncherRun.Step.RESTARTING, LauncherRun.Step.SAVING, LauncherRun.Step.STARTING:
			return 1.0
	return 0.0


func disk_progress() -> float:
	match run.step:
		LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING:
			if run.disk_bytes_total <= 0:
				return 0.0
			return float(run.disk_bytes_done()) / float(run.disk_bytes_total)
		LauncherRun.Step.SWITCHING, LauncherRun.Step.READY, LauncherRun.Step.RESTARTING, LauncherRun.Step.SAVING, LauncherRun.Step.STARTING:
			return 1.0
	return 0.0


func _download_readout() -> String:
	match run.step:
		LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING:
			if run.bytes_total > 0:
				return "%s / %s" % [String.humanize_size(run.bytes_done()), String.humanize_size(run.bytes_total)]
			return ""
		LauncherRun.Step.AVAILABLE:
			return String.humanize_size(run.available_bytes) if run.available_bytes > 0 else ""
		LauncherRun.Step.SWITCHING, LauncherRun.Step.READY, LauncherRun.Step.RESTARTING, LauncherRun.Step.SAVING, LauncherRun.Step.STARTING:
			if run.bytes_total > 0:
				return "%s / %s" % [String.humanize_size(run.bytes_total), String.humanize_size(run.bytes_total)]
			return "100%"
	if run.bytes_total > 0 and run.bytes_done() > 0:
		return "%s / %s" % [String.humanize_size(run.bytes_done()), String.humanize_size(run.bytes_total)]
	return "—"


func _disk_readout() -> String:
	match run.step:
		LauncherRun.Step.FETCHING, LauncherRun.Step.VERIFYING:
			if run.disk_bytes_total > 0:
				return "%s / %s" % [String.humanize_size(run.disk_bytes_done()), String.humanize_size(run.disk_bytes_total)]
			return ""
		LauncherRun.Step.SWITCHING, LauncherRun.Step.READY, LauncherRun.Step.RESTARTING, LauncherRun.Step.SAVING, LauncherRun.Step.STARTING:
			if run.disk_bytes_total > 0:
				return "%s / %s" % [String.humanize_size(run.disk_bytes_total), String.humanize_size(run.disk_bytes_total)]
			return "100%"
	if run.disk_bytes_total > 0 and run.disk_bytes_done() > 0:
		return "%s / %s" % [String.humanize_size(run.disk_bytes_done()), String.humanize_size(run.disk_bytes_total)]
	return "—"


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
		LauncherRun.Step.SAVING:
			return run.saving_words
		LauncherRun.Step.STARTING:
			return "Starting the game…"
		LauncherRun.Step.FAILED:
			return "The update server cannot be reached." if run.offline else "The update did not go through."
	return ""


func _build() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	logo = LogoScreen.new()
	logo.logo_share = LOGO_SHARE
	logo.show_name(false)
	logo.bar.visible = false
	add_child(logo)

	var frame := PanelContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 22))
	frame.draw.connect(func() -> void: _draw_ornaments(frame, 10.0))
	add_child(frame)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 16)
	frame.add_child(root_col)

	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 22)
	root_col.add_child(columns)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(LEFT_WIDTH, 0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", _box(CARD_BG, CARD_BORDER, 1, 20))
	columns.add_child(left_panel)

	var left_col := VBoxContainer.new()
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_col.add_theme_constant_override("separation", 12)
	left_panel.add_child(left_col)

	var brand := VBoxContainer.new()
	brand.alignment = BoxContainer.ALIGNMENT_CENTER
	brand.add_theme_constant_override("separation", 6)
	left_col.add_child(brand)

	var tengwar := TextureRect.new()
	tengwar.texture = LogoScreen.TENGWAR
	tengwar.custom_minimum_size = Vector2(210, 96)
	tengwar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tengwar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tengwar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(tengwar)

	var title_font := FontVariation.new()
	title_font.base_font = LogoScreen.TITLE_FONT
	title_font.spacing_glyph = 4
	var title := Label.new()
	title.text = LogoScreen.TITLE_TEXT
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", title_font)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", LogoScreen.TITLE_COLOUR)
	brand.add_child(title)

	var meaning := Label.new()
	meaning.text = LogoScreen.MEANING
	meaning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meaning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meaning.add_theme_font_override("font", LogoScreen.MEANING_FONT)
	meaning.add_theme_font_size_override("font_size", 14)
	meaning.add_theme_color_override("font_color", TEXT_DIM)
	brand.add_child(meaning)

	var brand_rule := Control.new()
	brand_rule.custom_minimum_size = Vector2(0, 12)
	brand_rule.draw.connect(func() -> void: _draw_divider(brand_rule))
	left_col.add_child(brand_rule)

	var status_pill := PanelContainer.new()
	status_pill.add_theme_stylebox_override("panel", _box(WELL_BG, CARD_BORDER, 1, 10))
	left_col.add_child(status_pill)

	var status_row := HBoxContainer.new()
	status_row.alignment = BoxContainer.ALIGNMENT_CENTER
	status_row.add_theme_constant_override("separation", 8)
	status_pill.add_child(status_row)

	status_dot = Label.new()
	status_dot.text = "●"
	status_dot.add_theme_font_size_override("font_size", 11)
	status_row.add_child(status_dot)

	status = Label.new()
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.add_theme_font_size_override("font_size", 13)
	status.add_theme_color_override("font_color", LogoScreen.TEXT_COLOUR)
	status_row.add_child(status)

	check_again_button = LinkButton.new()
	check_again_button.text = "Check again"
	check_again_button.pressed.connect(func() -> void: run.check())
	status_row.add_child(check_again_button)

	notice = VBoxContainer.new()
	notice.visible = false
	notice.add_theme_constant_override("separation", 6)
	left_col.add_child(notice)
	notice_text = Label.new()
	notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice_text.custom_minimum_size = Vector2(LEFT_WIDTH - 40.0, 0)
	notice_text.add_theme_font_size_override("font_size", 12)
	notice_text.add_theme_color_override("font_color", DOT_WARN)
	notice.add_child(notice_text)
	var notice_row := HBoxContainer.new()
	notice_row.add_theme_constant_override("separation", 6)
	notice.add_child(notice_row)
	notice_folder_button = _button(notice_row, "Open log folder", open_log_folder, false, 28)
	notice_copy_button = _button(notice_row, "Copy path", copy_log_path, false, 28)
	var dismiss: Button = _button(notice_row, "Dismiss", func() -> void: notice.visible = false, false, 28)
	for button: Button in [notice_folder_button, notice_copy_button, dismiss]:
		button.custom_minimum_size.x = 0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var cta_col := VBoxContainer.new()
	cta_col.add_theme_constant_override("separation", 8)
	left_col.add_child(cta_col)

	update_button = _button(cta_col, "Update", run.update, true, 42)
	play_button = _button(cta_col, "Play Indemma", run.play, true, 42)
	retry_button = _button(cta_col, "Retry", run.check, true, 38)
	offline_button = _button(cta_col, "Offline start", run.play, false, 36)

	var secondary_row := HBoxContainer.new()
	secondary_row.add_theme_constant_override("separation", 8)
	left_col.add_child(secondary_row)

	graphics_button = _button(secondary_row, "Graphics…", open_graphics, false, 34)
	graphics_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	tools_button = MenuButton.new()
	tools_button.text = "Tools ▾"
	tools_button.flat = false
	tools_button.custom_minimum_size = Vector2(0, 34)
	tools_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_button(tools_button, false)
	tools_button.get_popup().id_pressed.connect(_on_tool_pressed)
	secondary_row.add_child(tools_button)

	automatic_box = CheckBox.new()
	automatic_box.text = "Update automatically"
	automatic_box.button_pressed = run.automatic
	automatic_box.add_theme_color_override("font_color", TEXT_DIM)
	automatic_box.add_theme_font_size_override("font_size", 13)
	automatic_box.toggled.connect(_on_automatic)
	left_col.add_child(automatic_box)

	var compat_holder := Control.new()
	compat_holder.visible = false
	left_col.add_child(compat_holder)
	back_button = Button.new()
	back_button.text = "Go back"
	back_button.pressed.connect(func() -> void: run.go_back())
	compat_holder.add_child(back_button)
	reset_button = Button.new()
	reset_button.text = "Reset to a fresh start…"
	reset_button.pressed.connect(ask_reset)
	compat_holder.add_child(reset_button)

	notes_card = PanelContainer.new()
	notes_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_card.add_theme_stylebox_override("panel", _box(WELL_BG, CARD_BORDER, 1, 20))
	notes_card.draw.connect(func() -> void: _draw_ornaments(notes_card, 5.0))
	columns.add_child(notes_card)

	var notes_col := VBoxContainer.new()
	notes_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_col.add_theme_constant_override("separation", 10)
	notes_card.add_child(notes_col)

	var notes_head := HBoxContainer.new()
	notes_head.add_theme_constant_override("separation", 10)
	notes_col.add_child(notes_head)

	notes_heading = Label.new()
	notes_heading.text = "What's New"
	notes_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	notes_heading.add_theme_font_override("font", LogoScreen.TITLE_FONT)
	notes_heading.add_theme_font_size_override("font_size", 18)
	notes_heading.add_theme_color_override("font_color", LogoScreen.TITLE_COLOUR)
	notes_head.add_child(notes_heading)

	notes_badge = Label.new()
	notes_badge.visible = false
	notes_badge.add_theme_font_size_override("font_size", 12)
	notes_badge.add_theme_color_override("font_color", LogoScreen.TITLE_COLOUR)
	var badge_box: StyleBoxFlat = _box(CARD_BG, CARD_BORDER, 1, 0, 4)
	badge_box.content_margin_left = 10
	badge_box.content_margin_right = 10
	badge_box.content_margin_top = 3
	badge_box.content_margin_bottom = 3
	notes_badge.add_theme_stylebox_override("normal", badge_box)
	notes_head.add_child(notes_badge)

	var notes_rule := Control.new()
	notes_rule.custom_minimum_size = Vector2(0, 6)
	notes_rule.draw.connect(func() -> void: _draw_divider(notes_rule))
	notes_col.add_child(notes_rule)

	notes_view = RichTextLabel.new()
	notes_view.bbcode_enabled = true
	notes_view.scroll_active = true
	notes_view.selection_enabled = true
	notes_view.focus_mode = Control.FOCUS_CLICK
	notes_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_view.custom_minimum_size = Vector2(0, NOTES_HEIGHT)
	notes_view.add_theme_color_override("default_color", LogoScreen.TEXT_COLOUR)
	notes_view.add_theme_font_size_override("normal_font_size", 14)
	notes_view.add_theme_font_size_override("bold_font_size", 14)
	var bold_font := FontVariation.new()
	bold_font.base_font = get_theme_font("font", "Label")
	bold_font.variation_embolden = 0.55
	notes_view.add_theme_font_override("bold_font", bold_font)
	notes_view.visible = false
	notes_col.add_child(notes_view)

	notes_empty = Label.new()
	notes_empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
	notes_empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	notes_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notes_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notes_empty.add_theme_color_override("font_color", TEXT_DIM)
	notes_col.add_child(notes_empty)

	var bottom_col := VBoxContainer.new()
	bottom_col.add_theme_constant_override("separation", 6)
	root_col.add_child(bottom_col)

	var bars_col := VBoxContainer.new()
	bars_col.add_theme_constant_override("separation", 4)
	bottom_col.add_child(bars_col)

	var download_row: Array = _build_progress_row(bars_col, "Download", LogoScreen.ACCENT)
	bar = download_row[0]
	download_value = download_row[1]

	var disk_row: Array = _build_progress_row(bars_col, "Disk", DISK_FILL)
	disk_bar = disk_row[0]
	disk_value = disk_row[1]

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 10)
	bottom_col.add_child(bottom_row)

	summary_label = Label.new()
	summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary_label.clip_text = true
	summary_label.add_theme_font_size_override("font_size", 12)
	summary_label.add_theme_color_override("font_color", TEXT_DIM)
	bottom_row.add_child(summary_label)

	log_toggle = Button.new()
	log_toggle.text = "Log ▸"
	log_toggle.flat = true
	log_toggle.add_theme_font_size_override("font_size", 12)
	log_toggle.add_theme_color_override("font_color", TEXT_DIM)
	log_toggle.pressed.connect(func() -> void:
		log_expanded = not log_expanded
		show_step())
	bottom_row.add_child(log_toggle)

	details_panel = PanelContainer.new()
	details_panel.visible = false
	details_panel.add_theme_stylebox_override("panel", _box(WELL_BG, CARD_BORDER, 1, 8))
	bottom_col.add_child(details_panel)

	details = Label.new()
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.add_theme_font_size_override("font_size", 12)
	details.add_theme_color_override("font_color", TEXT_DIM)
	details_panel.add_child(details)

	_build_reset_dialog()
	_build_graphics_dialog()


static func _build_progress_row(parent: Container, label_text: String, fill_colour: Color) -> Array:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var caption := Label.new()
	caption.text = label_text
	caption.custom_minimum_size = Vector2(72, 0)
	caption.add_theme_font_size_override("font_size", 11)
	caption.add_theme_color_override("font_color", TEXT_DIM)
	row.add_child(caption)

	var meter := ProgressBar.new()
	meter.show_percentage = false
	meter.max_value = 1.0
	meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meter.custom_minimum_size = Vector2(0, 6)
	meter.add_theme_stylebox_override("background", _box(LogoScreen.TRACK, Color(0, 0, 0, 0), 0, 0, 3))
	meter.add_theme_stylebox_override("fill", _box(fill_colour, Color(0, 0, 0, 0), 0, 0, 3))
	row.add_child(meter)

	var readout := Label.new()
	readout.custom_minimum_size = Vector2(150, 0)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.add_theme_font_size_override("font_size", 11)
	readout.add_theme_color_override("font_color", TEXT_DIM)
	row.add_child(readout)

	return [meter, readout]


static func _box(bg: Color, border: Color, border_width: int, pad: int, radius: int = 4) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	if border_width > 0:
		box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	if pad > 0:
		box.set_content_margin_all(pad)
	return box


static func _style_button(button: BaseButton, primary: bool) -> void:
	var bg: Color = PRIMARY_BG if primary else BUTTON_BG
	var hover: Color = PRIMARY_HOVER if primary else BUTTON_HOVER
	var pressed: Color = PRIMARY_PRESSED if primary else BUTTON_PRESSED
	var border: Color = PRIMARY_HOVER if primary else CARD_BORDER
	var ink: Color = PRIMARY_INK if primary else LogoScreen.TEXT_COLOUR
	button.add_theme_stylebox_override("normal", _box(bg, border, 1, 8))
	button.add_theme_stylebox_override("hover", _box(hover, border, 1, 8))
	button.add_theme_stylebox_override("pressed", _box(pressed, border, 1, 8))
	button.add_theme_stylebox_override("focus", _box(hover, LogoScreen.ACCENT, 1, 8))
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", ink)
	button.add_theme_color_override("font_pressed_color", ink)
	button.add_theme_color_override("font_focus_color", ink)


static func _draw_ornaments(control: Control, inset: float) -> void:
	var w: float = control.size.x
	var h: float = control.size.y
	if w < 64.0 or h < 64.0:
		return
	var rect := Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0)
	control.draw_rect(rect, ORNAMENT_LINE, false, 1.0)
	var tick: float = 10.0
	for corner: Array in [
		[Vector2(rect.position.x, rect.position.y), Vector2(1, 0), Vector2(0, 1)],
		[Vector2(rect.end.x, rect.position.y), Vector2(-1, 0), Vector2(0, 1)],
		[Vector2(rect.position.x, rect.end.y), Vector2(1, 0), Vector2(0, -1)],
		[Vector2(rect.end.x, rect.end.y), Vector2(-1, 0), Vector2(0, -1)],
	]:
		var p: Vector2 = corner[0]
		var dx: Vector2 = corner[1]
		var dy: Vector2 = corner[2]
		control.draw_line(p, p + dx * tick, ORNAMENT_MARK, 1.0)
		control.draw_line(p, p + dy * tick, ORNAMENT_MARK, 1.0)


static func _draw_divider(control: Control) -> void:
	var w: float = control.size.x
	var y: float = control.size.y * 0.5
	if w < 24.0:
		return
	var mid: float = w * 0.5
	control.draw_line(Vector2(0.0, y), Vector2(mid - 6.0, y), ORNAMENT_LINE, 1.0)
	control.draw_line(Vector2(mid + 6.0, y), Vector2(w, y), ORNAMENT_LINE, 1.0)
	var pts := PackedVector2Array([
		Vector2(mid, y - 3.5), Vector2(mid + 3.5, y),
		Vector2(mid, y + 3.5), Vector2(mid - 3.5, y),
	])
	control.draw_colored_polygon(pts, ORNAMENT_MARK)


func _button(row: Container, text: String, action: Callable, primary: bool = false, height: float = 34.0) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(110, height)
	_style_button(button, primary)
	button.pressed.connect(func() -> void: action.call())
	row.add_child(button)
	return button


static func _style_dialog(dialog: AcceptDialog) -> void:
	var panel: StyleBoxFlat = _box(Color8(25, 21, 18, 252), LogoScreen.ACCENT, 1, 16, 4)
	var frame: StyleBoxFlat = _box(Color8(25, 21, 18, 252), LogoScreen.ACCENT, 1, 0, 4)
	frame.expand_margin_top = 32
	frame.shadow_size = 18
	frame.shadow_color = Color(0, 0, 0, 0.78)
	dialog.add_theme_stylebox_override("panel", panel)
	dialog.add_theme_stylebox_override("embedded_border", frame)
	dialog.add_theme_stylebox_override("embedded_unfocused_border", frame)
	dialog.add_theme_color_override("title_color", LogoScreen.TITLE_COLOUR)


func _build_reset_dialog() -> void:
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Reset to a fresh start"
	reset_dialog.ok_button_text = "Delete"
	_style_dialog(reset_dialog)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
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


func _build_graphics_dialog() -> void:
	graphics_dialog = AcceptDialog.new()
	graphics_dialog.title = "Graphics"
	graphics_dialog.ok_button_text = "Done"
	_style_dialog(graphics_dialog)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	graphics_dialog.add_child(box)
	graphics_why = Label.new()
	graphics_why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	graphics_why.custom_minimum_size = Vector2(480, 0)
	graphics_why.add_theme_color_override("font_color", TEXT_DIM)
	box.add_child(graphics_why)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	var keys: Array[String] = ["preset"]
	keys.append_array(LauncherGraphics.ROW_KEYS)
	if run.supports_display_choice():
		keys.insert(2, "display_driver")
	for key: String in keys:
		var label := Label.new()
		label.text = LauncherGraphics.ROW_LABELS[key]
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(label)
		var picker := OptionButton.new()
		picker.custom_minimum_size = Vector2(200, 0)
		for choice: Variant in LauncherGraphics.choices_of(key):
			picker.add_item(LauncherGraphics.word_of(key, choice))
		picker.item_selected.connect(_on_graphics_row.bind(key))
		grid.add_child(picker)
		graphics_pickers[key] = picker
	graphics_pickers["preset"].set_item_disabled(LauncherGraphics.PRESET_CHOICES.find("custom"), true)
	box.add_child(HSeparator.new())
	var perf_title := Label.new()
	perf_title.text = "Performance options"
	box.add_child(perf_title)
	var perf_box := VBoxContainer.new()
	perf_box.add_theme_constant_override("separation", 4)
	box.add_child(perf_box)
	for entry: Dictionary in LauncherGraphics.performance_rows():
		var key: String = str(entry["key"])
		var toggle := CheckBox.new()
		toggle.text = str(entry["name"])
		toggle.tooltip_text = str(entry["words"])
		toggle.toggled.connect(_on_performance_toggled.bind(key))
		perf_box.add_child(toggle)
		performance_boxes[key] = toggle
	add_child(graphics_dialog)


func open_graphics() -> void:
	fill_graphics()
	graphics_dialog.popup_centered()


func fill_graphics() -> void:
	graphics_why.text = run.graphics.why
	graphics_why.visible = not run.graphics.why.is_empty()
	for key: String in graphics_pickers:
		var value: Variant = run.graphics.display_driver if key == "display_driver" else run.graphics.selection[key]
		var choices: Array = LauncherGraphics.choices_of(key)
		var index: int = -1
		for at: int in range(choices.size()):
			if typeof(choices[at]) == typeof(value) and (choices[at] == value or (value is float and is_equal_approx(TypedRead.num_of(value), TypedRead.num_of(choices[at])))):
				index = at
		graphics_pickers[key].select(index)
	for entry: Dictionary in LauncherGraphics.performance_rows():
		var key: String = str(entry["key"])
		if performance_boxes.has(key):
			performance_boxes[key].set_pressed_no_signal(TypedRead.flag_of(run.graphics.performance.get(key, entry["default"])))


func _on_performance_toggled(on: bool, key: String) -> void:
	run.graphics.choose_performance(key, on)


func _on_graphics_row(index: int, key: String) -> void:
	var value: Variant = LauncherGraphics.choices_of(key)[index]
	if key == "preset":
		run.graphics.choose_preset(str(value))
	else:
		run.graphics.choose(key, value)
	fill_graphics()


func ask_reset() -> void:
	if run.checking:
		return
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


func reset() -> void:
	if run.checking or run.step == LauncherRun.Step.SAVING:
		return
	await wipe_when_saved(LauncherWipe.for_release(run.root, reset_game_box.button_pressed))


func wipe_when_saved(wipe: LauncherWipe) -> void:
	var why: String = await run.wait_to_change(true)
	_wiped(wipe, wipe.wipe() if why.is_empty() else PackedStringArray([why]))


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
