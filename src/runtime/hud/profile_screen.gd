class_name ProfileScreen
extends PanelContainer


signal chosen(profile: Dictionary)
signal cancelled
signal edited(profile: Dictionary)

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const ProfileRacesScript = preload("res://src/runtime/profile/profile_races.gd")

const AvatarPicker = preload("res://src/runtime/hud/avatar_picker.gd")
const AvatarCatalogue = preload("res://src/runtime/profile/avatar_catalogue.gd")

const WIDTH: float = 540.0
const FIXED_WORDS: String = "Race, sex and side stay as the profile was made. For another, make a new profile."
const PREVIEW_MINIMUM := Vector2(220, 220)
const PREVIEW_RENDER_SCALE: float = 2.0
const POSES: PackedStringArray = ["Stand", "Walk", "Sit", "Rest", "Guard", "Strike", "Cast"]
const CYCLE: PackedStringArray = ["Stand", "Strike", "Stand", "Cast", "Stand", "Guard", "Strike", "Stand", "Sit", "Stand", "Walk"]
const CYCLE_SECONDS: float = 6.0
const IDLE_SECONDS: float = 20.0
const DRAG_TURN: float = 0.012
const CAST_HOLD: float = 1.6
const PREVIEW_TURN: float = 0.35
const CLASS_ORDER: Array[String] = ["warrior", "ranger", "scout", "healer", "mage"]
const SEXES: Array[String] = ["male", "female"]
const NAME_PROMPT: String = "Type the name your character has in MUME."

var store: ProfileStoreScript
var races: ProfileRacesScript
var ring_tint := Color(0.24, 0.8, 0.82)
var active_slug: String = ""

var title := HudStyle.label("Profiles", HudStyle.WINDOW_SIZE, &"title")
var picker := VBoxContainer.new()
var list := ItemList.new()
var continue_button := Button.new()
var new_button := Button.new()
var edit_button := Button.new()
var editing_slug: String = ""
var avatar_picker := AvatarPicker.new()
var _start_controls: Array[Control] = []
var _other_controls: Array[Control] = []
var _identity_controls: Array[Control] = []
var _fixed_controls: Array[Control] = []
var identity_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var identity_note := HudStyle.text(FIXED_WORDS, HudStyle.TINY_SIZE, &"text_dim")
var appearance_heading := HudStyle.text("Appearance", HudStyle.SMALL_SIZE, &"title")
var _room := Vector2.ZERO
var delete_button := Button.new()
var cancel_button := Button.new()
var selection_row := HBoxContainer.new()
var selection_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var confirm_row := HBoxContainer.new()
var confirm_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"warning")
var confirm_yes := Button.new()
var confirm_no := Button.new()
var asked_slug: String = ""
var _slugs: Array[String] = []

var creation := VBoxContainer.new()
var creation_body := HBoxContainer.new()
var stage := VBoxContainer.new()
var details := BoxContainer.new()
var identity := GridContainer.new()
var options := VBoxContainer.new()
var name_field := LineEdit.new()
var sex := OptionButton.new()
var side := OptionButton.new()
var race := OptionButton.new()
var subrace := OptionButton.new()
var klass := OptionButton.new()
var body_label := HudStyle.label("", HudStyle.SMALL_SIZE)
var body_previous := Button.new()
var body_next := Button.new()
var discovery := DiscoverySection.new()
var problem := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var create_button := Button.new()
var back_button := Button.new()
const STARTS: PackedStringArray = [ProfileStoreScript.START_DEFAULTS, ProfileStoreScript.START_MINE, ProfileStoreScript.START_OTHER,
	ProfileStoreScript.START_TEMPLATES]
const START_NAMES: PackedStringArray = ["Defaults", "My profile", "Another profile", "Templates"]
const OFFLINE_NAME_PROMPT: String = "Optional: an offline character may be nameless."
const NO_CLASS_FILE: String = "No class file"
const SHIPPED_KEYS: String = "Shipped keys"
var offline: bool = false
var template_class := OptionButton.new()
var template_keys := OptionButton.new()
var _template_class_ids: Array[String] = []
var _template_key_ids: Array[String] = []
var _template_controls: Array[Control] = []
var start_from := OptionButton.new()
var other_profile := OptionButton.new()
var _other_slugs: Array[String] = []
var copies: Dictionary[String, CheckBox] = {}
var copy_knowledge := CheckBox.new()
var start_note := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var rules_root: String = ScriptRun.players(InputProfile.ROOT)
var for_character: String = ""
var back_cancels: bool = false
var preview := TextureRect.new()
var preview_viewport := FigureStage.new()
var preview_body: EntityView
var pose_row := HFlowContainer.new()
var preview_pose: String = "Stand"
var preview_turn: float = PREVIEW_TURN
var cycle_step: int = 0
var touched_at: float = -1000.0
var _cycle := Timer.new()
var side_ids: Array[String] = []
var race_ids: Array[String] = []
var subrace_ids: Array[String] = []
var class_ids: Array[String] = []
var bodies: PackedStringArray = []
var body_index: int = 0
var _body_avatar: String = ""

func _init() -> void:
	name = "ProfileScreen"
	visible = false
	custom_minimum_size.x = WIDTH
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	cancel_button.name = "Close"
	column.add_child(HudStyle.window_head(title, cancel, [], cancel_button))
	column.add_child(picker)
	column.add_child(creation)
	creation.visible = false
	build_picker()
	build_creation()

func bind(profiles: ProfileStoreScript, table: ProfileRacesScript) -> void:
	store = profiles
	races = table
	side_ids.clear()
	side.clear()
	for entry: Dictionary in races.sides:
		side.add_item(str(entry.get("name", "")))
		side_ids.append(str(entry.get("id", "")))
	class_ids.clear()
	klass.clear()
	for id: String in CLASS_ORDER:
		var entry: Dictionary = races.klass(id)
		if not entry.is_empty():
			klass.add_item(str(entry.get("name", id)))
			class_ids.append(id)


func build_picker() -> void:
	picker.add_theme_constant_override("separation", 6)
	list.custom_minimum_size = Vector2(0.0, 150.0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	list.item_activated.connect(func(_index: int) -> void: continue_selected())
	list.item_selected.connect(func(_index: int) -> void: update_picker_buttons())
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	HudStyle.window_button(new_button, "New profile…", &"", show_creation)
	head.add_child(new_button)
	picker.add_child(head)
	picker.add_child(list)
	selection_row.name = "Selection"
	selection_row.add_theme_constant_override("separation", 8)
	selection_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection_label.clip_text = true
	selection_row.add_child(selection_label)
	HudStyle.window_button(edit_button, "Edit", &"", edit_selected)
	selection_row.add_child(edit_button)
	HudStyle.window_button(delete_button, "Move aside…", &"danger", ask_delete)
	selection_row.add_child(delete_button)
	picker.add_child(selection_row)
	picker.add_child(confirm_row)
	confirm_row.visible = false
	confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	confirm_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_row.add_child(confirm_label)
	HudStyle.window_button(continue_button, "Continue", &"primary", continue_selected)
	picker.add_child(HudStyle.window_foot([continue_button] as Array[Button]))
	HudStyle.window_button(confirm_no, "Keep it", &"", close_confirmation)
	HudStyle.window_button(confirm_yes, "Move it aside", &"danger", delete_selected)
	confirm_row.add_child(confirm_no)
	confirm_row.add_child(confirm_yes)
	continue_button.focus_mode = Control.FOCUS_ALL

func build_creation() -> void:
	creation.add_theme_constant_override("separation", HudStyle.GAP)
	creation_body.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	creation.add_child(creation_body)
	stage.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creation_body.add_child(stage)
	details.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_stretch_ratio = 2.0
	creation_body.add_child(details)
	build_fields(identity)
	details.add_child(identity)
	options.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(options)
	name_field.placeholder_text = "Your MUME name"
	name_field.max_length = ProfileStoreScript.NAME_MAX
	name_field.keep_editing_on_text_submit = true
	name_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	name_field.text_changed.connect(func(_text: String) -> void: validate())
	name_field.text_submitted.connect(func(_text: String) -> void: create_profile())
	add_field(identity, "Name", name_field)
	identity_line.name = "Identity"
	identity_line.clip_text = true
	add_field(identity, "Identity", identity_line)
	_fixed_controls.append_array([identity.get_child(identity.get_child_count() - 2), identity_line])
	identity_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	identity.add_child(Control.new())
	identity.add_child(identity_note)
	_fixed_controls.append_array([identity.get_child(identity.get_child_count() - 2), identity_note])
	sex.add_item("Male")
	sex.add_item("Female")
	for pair: Array in [["Sex", sex], ["Side", side], ["Race", race], ["Subrace", subrace]]:
		add_field(identity, str(pair[0]), pair[1] as Control)
		_identity_controls.append_array([identity.get_child(identity.get_child_count() - 2), pair[1] as Control])
	add_field(identity, "Class", klass)
	var body_row := HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 4)
	HudStyle.window_button(body_previous, "<", &"", func() -> void: step_body(-1))
	HudStyle.window_button(body_next, ">", &"", func() -> void: step_body(1))
	body_label.clip_text = true
	body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_row.add_child(body_previous)
	body_row.add_child(body_label)
	body_row.add_child(body_next)
	add_field(identity, "Body", body_row)
	build_preview()
	stage.add_child(preview)
	stage.add_child(pose_row)
	stage.add_child(appearance_heading)
	avatar_picker.selected.connect(follow_avatar_body)
	stage.add_child(avatar_picker)
	options.add_child(discovery)
	var grid := GridContainer.new()
	build_fields(grid)
	options.add_child(grid)
	for words: String in START_NAMES:
		start_from.add_item(words)
	start_from.item_selected.connect(func(_index: int) -> void: update_start(true))
	add_field(grid, "Start from", start_from)
	_start_controls.append_array([grid.get_child(grid.get_child_count() - 2), start_from])
	other_profile.item_selected.connect(func(_index: int) -> void: update_start(true))
	add_field(grid, "Profile", other_profile)
	_other_controls.append_array([grid.get_child(grid.get_child_count() - 2), other_profile])
	template_class.name = "TemplateClass"
	template_class.add_item(NO_CLASS_FILE)
	_template_class_ids.append("")
	for id: String in ConfigTree.template_classes():
		template_class.add_item(id.capitalize())
		_template_class_ids.append(id)
	add_field(grid, "Class file", template_class)
	_template_controls.append_array([grid.get_child(grid.get_child_count() - 2), template_class])
	template_keys.name = "TemplateKeys"
	template_keys.add_item(SHIPPED_KEYS)
	_template_key_ids.append("")
	for id: String in ConfigTree.key_layouts():
		template_keys.add_item(id)
		_template_key_ids.append(id)
	add_field(grid, "Keys layout", template_keys)
	_template_controls.append_array([grid.get_child(grid.get_child_count() - 2), template_keys])
	var parts := HFlowContainer.new()
	parts.add_theme_constant_override("h_separation", 8)
	for group: String in ProfileStoreScript.GROUPS:
		var box := CheckBox.new()
		box.name = group
		box.text = ProfileStoreScript.GROUP_NAMES[group]
		copies[group] = box
		parts.add_child(box)
	copy_knowledge.text = "Map knowledge"
	parts.add_child(copy_knowledge)
	for box: Control in parts.get_children():
		box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(box)
	copies[ProfileStoreScript.GROUP_DISCOVERY].toggled.connect(func(_on: bool) -> void: fill_discovery())
	add_field(grid, "Copy", parts)
	_start_controls.append_array([grid.get_child(grid.get_child_count() - 2), parts])
	start_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grid.add_child(Control.new())
	grid.add_child(start_note)
	_start_controls.append_array([grid.get_child(grid.get_child_count() - 2), start_note])
	side.item_selected.connect(func(_index: int) -> void: fill_races())
	race.item_selected.connect(func(_index: int) -> void: fill_race_choices())
	klass.item_selected.connect(func(_index: int) -> void: class_changed())
	sex.item_selected.connect(func(_index: int) -> void: fill_bodies())
	subrace.item_selected.connect(func(_index: int) -> void: refresh_avatars())
	problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	HudStyle.window_button(back_button, "Back", &"", back)
	HudStyle.window_button(create_button, "Create profile", &"primary", create_profile)
	var foot: HBoxContainer = HudStyle.window_foot([back_button, create_button] as Array[Button])
	problem.name = "Problem"
	problem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	problem.custom_minimum_size.x = 160.0
	problem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(problem)
	var gap: Control = foot.get_node_or_null("Gap") as Control
	foot.move_child(problem, gap.get_index() + 1 if gap != null else 0)
	if gap != null:
		gap.size_flags_stretch_ratio = 0.01
	creation.add_child(foot)

func build_fields(grid: GridContainer) -> void:
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", HudStyle.GAP)
	grid.add_theme_constant_override("v_separation", HudStyle.GAP_ROW)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

func add_field(grid: GridContainer, text: String, control: Control) -> void:
	var words: Label = HudStyle.label(text, HudStyle.SMALL_SIZE, &"text_dim")
	grid.add_child(words)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dropdown := control as OptionButton
	if dropdown != null:
		dropdown.clip_text = true
		dropdown.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.keep_keys_away(dropdown)
	grid.add_child(control)

func build_preview() -> void:
	preview.name = "Preview"
	preview.custom_minimum_size = PREVIEW_MINIMUM
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_SCALE
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	preview.mouse_filter = Control.MOUSE_FILTER_STOP
	preview.mouse_default_cursor_shape = Control.CURSOR_DRAG
	preview.gui_input.connect(preview_input)
	preview_viewport.size = Vector2i(PREVIEW_MINIMUM * PREVIEW_RENDER_SCALE)
	preview_viewport.lit(Vector3(-0.6, 0.5, 0.0), 1.3, Color(0.72, 0.74, 0.78), 0.45)
	preview_viewport.camera.fov = 35.0
	preview_viewport.presented.connect(frame_preview)
	preview.add_child(preview_viewport)
	preview.texture = preview_viewport.get_texture()
	preview.resized.connect(resize_preview)
	pose_row.name = "Poses"
	pose_row.add_theme_constant_override("h_separation", 4)
	pose_row.add_theme_constant_override("v_separation", 4)
	pose_row.alignment = FlowContainer.ALIGNMENT_CENTER
	var poses_group := ButtonGroup.new()
	for word: String in POSES:
		var button := Button.new()
		button.name = word
		button.toggle_mode = true
		button.button_group = poses_group
		button.button_pressed = word == preview_pose
		HudStyle.window_button(button, word, &"", pose_clicked.bind(word))
		button.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
		HudStyle.keep_keys_away(button)
		pose_row.add_child(button)
	_cycle.wait_time = CYCLE_SECONDS
	_cycle.timeout.connect(cycle_pose)
	add_child(_cycle)

func resize_preview() -> void:
	var shown: Vector2 = preview.size.max(preview.custom_minimum_size)
	preview_viewport.size = Vector2i(shown * PREVIEW_RENDER_SCALE)

func fit_room(room: Vector2) -> void:
	_room = room
	fit_width()

func fit_width() -> void:
	var preferred: float = WindowPlace.class_width(&"workspace", Vector2.ZERO) if creation.visible else WIDTH
	var wanted: float = HudStyle.fitted_width(preferred, _room.x, HudStyle.COMPACT_WIDTH.x) if _room.x > 0.0 else preferred
	if creation.visible:
		var columns_width: float = stage.get_combined_minimum_size().x + identity.get_combined_minimum_size().x \
			+ options.get_combined_minimum_size().x + float(creation_body.get_theme_constant(&"separation")) \
			+ float(details.get_theme_constant(&"separation")) + 2.0 * HudStyle.WINDOW_MARGIN
		details.vertical = columns_width > wanted
	if not is_equal_approx(custom_minimum_size.x, wanted):
		custom_minimum_size.x = wanted
		reset_size()


func open() -> void:
	visible = true
	if store != null and not store.list().is_empty():
		show_picker()
	else:
		show_creation()

func close() -> void:
	visible = false
	confirm_row.visible = false
	name_field.release_focus()
	clear_preview()

func cancel() -> void:
	if active_slug.is_empty():
		return
	close()
	cancelled.emit()

func typing() -> bool:
	return visible and name_field.is_editing()

func show_picker() -> void:
	editing_slug = ""
	if store == null or store.list().is_empty():
		show_creation()
		return
	title.text = "Profiles"
	picker.visible = true
	creation.visible = false
	fit_width()
	confirm_row.visible = false
	name_field.release_focus()
	clear_preview()
	list.clear()
	_slugs.clear()
	var wanted: String = active_slug if not active_slug.is_empty() else store.last_slug()
	for entry: Dictionary in store.list():
		list.add_item(describe(entry))
		_slugs.append(str(entry.get("slug", "")))
	var index: int = maxi(_slugs.find(wanted), 0)
	list.select(index)
	cancel_button.visible = not active_slug.is_empty()
	update_picker_buttons()
	continue_button.grab_focus()

var _opened_values: Dictionary = {}
var _asked_discard: bool = false
var _back_word: String = ""
const DISCARD_WORDS: String = "Discard changes"
const DISCARD_LINE: String = "Unsaved changes. Press Discard changes to drop them, or go on editing."

func remember_form() -> void:
	_opened_values = values()
	_asked_discard = false

func form_changed() -> bool:
	return creation.visible and not _opened_values.is_empty() and values() != _opened_values

func show_creation() -> void:
	if races == null:
		return
	remember_form.call_deferred()
	for_character = ""
	back_cancels = false
	offline = false
	editing_slug = ""
	avatar_picker.selected_id = ""
	_body_avatar = ""
	name_field.editable = true
	name_field.tooltip_text = ""
	name_field.placeholder_text = "Your MUME name"
	create_button.text = "Create profile"
	for control: Control in _start_controls + _identity_controls:
		control.visible = true
	for control: Control in _fixed_controls:
		control.visible = false
	preview_turn = PREVIEW_TURN
	preview_pose = "Stand"
	title.text = "New profile"
	picker.visible = false
	creation.visible = true
	fit_width()
	cancel_button.visible = false
	back_button.visible = store != null and not store.list().is_empty()
	back_button.text = "Back"
	name_field.text = ""
	for dropdown: OptionButton in [sex, side, klass]:
		if dropdown.item_count > 0:
			dropdown.select(0)
	fill_races()
	fill_starts()
	validate()
	name_field.grab_focus()
	name_field.edit()

func show_creation_for(character: String, race_id: String = "", class_id: String = "") -> void:
	visible = true
	show_creation()
	for_character = character
	title.text = "New profile for %s" % character
	back_button.visible = true
	back_button.text = "Cancel"
	name_field.text = character
	if not race_id.is_empty():
		var race_side: String = str(races.race(race_id).get("side", ""))
		if not race_side.is_empty():
			pick("side", race_side)
		pick("race", race_id)
	if not class_id.is_empty():
		pick("class", class_id)
	validate()

func back() -> void:
	if form_changed() and not _asked_discard:
		_asked_discard = true
		_back_word = back_button.text
		problem.text = DISCARD_LINE
		HudStyle.tint(problem, &"warning")
		back_button.text = DISCARD_WORDS
		return
	_opened_values = {}
	if _asked_discard:
		_asked_discard = false
		back_button.text = _back_word
	if not for_character.is_empty() or back_cancels:
		for_character = ""
		back_cancels = false
		close()
		cancelled.emit()
		return
	show_picker()

func show_creation_returning() -> void:
	visible = true
	show_creation()
	back_cancels = true
	back_button.visible = true
	back_button.text = "Cancel"

func show_offline_creation() -> void:
	show_creation_returning()
	offline = true
	title.text = "New offline character"
	name_field.placeholder_text = "Optional"
	create_button.text = "Create and play"
	fill_starts()
	validate()
	remember_form.call_deferred()

func fill_starts() -> void:
	other_profile.clear()
	_other_slugs.clear()
	if store != null:
		for entry: Dictionary in store.list():
			other_profile.add_item(str(entry.get("name", "")))
			_other_slugs.append(str(entry.get("slug", "")))
		if offline:
			for entry: Dictionary in store.list_offline():
				other_profile.add_item("%s (offline)" % ProfileStoreScript.label_of(entry))
				_other_slugs.append(str(entry.get("slug", "")))
	start_from.set_item_disabled(STARTS.find(ProfileStoreScript.START_OTHER), _other_slugs.is_empty())
	for start: String in [ProfileStoreScript.START_DEFAULTS, ProfileStoreScript.START_MINE]:
		start_from.set_item_disabled(STARTS.find(start), offline)
	start_from.select(STARTS.find(ProfileStoreScript.START_TEMPLATES) if offline else 0)
	template_class.select(maxi(0, _template_class_ids.find(current(klass, class_ids))))
	template_keys.select(0)
	if not _other_slugs.is_empty():
		other_profile.select(0)
	for group: String in copies:
		copies[group].set_pressed_no_signal(true)
	copy_knowledge.button_pressed = false
	update_start(true)

func start_choice() -> String:
	return STARTS[clampi(start_from.selected, 0, STARTS.size() - 1)]

func record_source() -> String:
	match start_choice():
		ProfileStoreScript.START_OTHER:
			return current(other_profile, _other_slugs)
		ProfileStoreScript.START_MINE:
			if not active_slug.is_empty():
				return active_slug
			return store.last_slug() if store != null else ""
	return ""

func groups_ticked() -> PackedStringArray:
	var ticked: PackedStringArray = []
	if start_choice() == ProfileStoreScript.START_DEFAULTS:
		return ticked
	for group: String in copies:
		if copies[group].button_pressed:
			ticked.append(group)
	return ticked

func update_start(refill: bool = false) -> void:
	var start: String = start_choice()
	for control: Control in _other_controls:
		control.visible = start == ProfileStoreScript.START_OTHER and _start_controls[0].visible
	for control: Control in _template_controls:
		control.visible = start == ProfileStoreScript.START_TEMPLATES and _start_controls[0].visible
	for group: String in copies:
		copies[group].disabled = start == ProfileStoreScript.START_DEFAULTS
	copy_knowledge.visible = start == ProfileStoreScript.START_OTHER
	match start:
		ProfileStoreScript.START_DEFAULTS:
			start_note.text = "As shipped: nothing is copied."
		ProfileStoreScript.START_TEMPLATES:
			start_note.text = "The ticked parts of the class file, and the keys layout as an include."
		ProfileStoreScript.START_MINE:
			var mine: Dictionary = store.row(record_source()) if store != null else {}
			start_note.text = "Your core.txt is shared by every character; other settings from %s." % str(mine.get("name", "")) \
				if not mine.is_empty() else "Your core.txt is shared by every character."
		_:
			start_note.text = ""
	start_note.visible = not start_note.text.is_empty() and _start_controls[0].visible
	if refill:
		fill_discovery()

func fill_discovery() -> void:
	var source: String = record_source()
	var copied: Dictionary = store.load_profile(source) if store != null and not source.is_empty() \
		and start_choice() != ProfileStoreScript.START_DEFAULTS and copies[ProfileStoreScript.GROUP_DISCOVERY].button_pressed else {}
	discovery.show_profile(copied)

func describe(entry: Dictionary) -> String:
	var race_name: String = str(races.race(str(entry.get("race", ""))).get("name", entry.get("race", ""))) if races != null else str(entry.get("race", ""))
	var class_name_text: String = str(races.klass(str(entry.get("class", ""))).get("name", entry.get("class", ""))) if races != null else str(entry.get("class", ""))
	var last: int = int(entry.get("last_used", 0))
	var when: String = Time.get_date_string_from_unix_time(last) if last > 0 else "never"
	return "%s  ·  %s %s  ·  last played %s" % [str(entry.get("name", "")), race_name, class_name_text.to_lower(), when]

func selected_slug() -> String:
	var chosen_rows: PackedInt32Array = list.get_selected_items()
	if chosen_rows.is_empty() or chosen_rows[0] >= _slugs.size():
		return ""
	return _slugs[chosen_rows[0]]

func update_picker_buttons() -> void:
	var slug: String = selected_slug()
	if asking_delete() and slug != asked_slug:
		close_confirmation()
	continue_button.disabled = slug.is_empty()
	delete_button.disabled = slug.is_empty() or slug == active_slug
	edit_button.disabled = slug.is_empty()
	selection_row.visible = not slug.is_empty()
	selection_label.text = str(store.row(slug).get("name", slug)) + (" (playing now)" if slug == active_slug else "") \
		if not slug.is_empty() and store != null else ""


func continue_selected() -> void:
	var slug: String = selected_slug()
	if slug.is_empty():
		return
	var profile: Dictionary = store.load_profile(slug)
	if profile.is_empty():
		confirm_label.text = store.error
		confirm_row.visible = true
		confirm_yes.visible = false
		return
	close()
	chosen.emit(profile)

func edit_selected() -> void:
	var profile: Dictionary = store.load_profile(selected_slug())
	if profile.is_empty():
		return
	show_creation()
	editing_slug = str(profile.get("slug", ""))
	title.text = "Edit %s" % str(profile.get("name", ""))
	create_button.text = "Save profile"
	back_button.visible = true
	back_button.text = "Cancel"
	name_field.text = str(profile.get("name", ""))
	name_field.editable = false
	name_field.tooltip_text = "The character's name in MUME"
	pick("sex", str(profile.get("sex", "male")))
	pick("side", str(profile.get("side", "free")))
	pick("race", str(profile.get("race", "")))
	pick("subrace", str(profile.get("subrace", "")))
	pick("class", str(profile.get("class", "")))
	var kept_model: int = bodies.find(str(profile.get("model", "")))
	if kept_model >= 0:
		body_index = kept_model
		show_body()
	discovery.show_profile(profile)
	for control: Control in _start_controls + _other_controls + _identity_controls:
		control.visible = false
	for control: Control in _fixed_controls:
		control.visible = true
	identity_line.text = identity_words()
	avatar_picker.configure(values(), str(profile.get("avatar_id", "")))
	validate()

func identity_words() -> String:
	var race_words: String = str(races.race(current(race, race_ids)).get("name", current(race, race_ids)))
	if not subrace.disabled and subrace.selected >= 0:
		race_words += " (%s)" % subrace.get_item_text(subrace.selected)
	var side_words: String = side.get_item_text(side.selected) if side.selected >= 0 else ""
	return " · ".join(PackedStringArray([race_words, sex.get_item_text(maxi(sex.selected, 0)), side_words]))

func refresh_avatars() -> void:
	avatar_picker.configure(values(), avatar_picker.selected_id)
	follow_body_avatar()

func ask_delete() -> void:
	var slug: String = selected_slug()
	if slug.is_empty() or slug == active_slug:
		return
	asked_slug = slug
	confirm_label.text = ("Move %s aside? It leaves this list; nothing is erased: its folder moves to the profiles' .deleted "
		+ "folder, from where it can be moved back by hand.") % str(store.row(slug).get("name", slug))
	confirm_yes.visible = true
	confirm_row.visible = true
	confirm_no.focus_mode = Control.FOCUS_ALL
	if confirm_no.is_inside_tree():
		confirm_no.grab_focus()

func close_confirmation() -> void:
	var had_focus: bool = confirm_no.has_focus()
	confirm_row.visible = false
	asked_slug = ""
	if had_focus and continue_button.is_inside_tree():
		continue_button.grab_focus()

func asking_delete() -> bool:
	return confirm_row.visible and confirm_yes.visible and not asked_slug.is_empty()

func delete_selected() -> void:
	var slug: String = asked_slug
	close_confirmation()
	if slug.is_empty() or slug == active_slug:
		return
	if store.delete(slug) != OK:
		confirm_label.text = store.error
		confirm_yes.visible = false
		confirm_row.visible = true
		return
	show_picker()


func fill_races() -> void:
	race_ids.clear()
	race.clear()
	for entry: Dictionary in races.races_of(current(side, side_ids)):
		race.add_item(str(entry.get("name", "")))
		race_ids.append(str(entry.get("id", "")))
	if not race_ids.is_empty():
		race.select(0)
	fill_race_choices()

func fill_race_choices() -> void:
	subrace_ids.clear()
	subrace.clear()
	for entry: Dictionary in races.subraces(current(race, race_ids)):
		subrace.add_item(str(entry.get("name", "")))
		subrace_ids.append(str(entry.get("id", "")))
	if subrace_ids.is_empty():
		subrace.add_item("None")
		subrace.disabled = true
	else:
		subrace.disabled = false
	subrace.select(0)
	fill_bodies()

func class_changed() -> void:
	if AvatarCatalogue.CLASS_FILTERS:
		fill_bodies()

func fill_bodies() -> void:
	var class_id: String = current(klass, class_ids) if AvatarCatalogue.CLASS_FILTERS else ""
	bodies = races.bodies(current(race, race_ids), class_id, current(sex, SEXES))
	body_index = 0
	show_body()
	refresh_avatars()

func step_body(by: int) -> void:
	if bodies.is_empty():
		return
	body_index = posmod(body_index + by, bodies.size())
	show_body()

func show_body() -> void:
	var many: bool = bodies.size() > 1
	body_previous.disabled = not many
	body_next.disabled = not many
	if bodies.is_empty():
		body_label.text = "No body installed"
		clear_preview()
	else:
		body_label.text = "Body %d of %d" % [body_index + 1, bodies.size()]
		body_label.tooltip_text = bodies[body_index].get_file()
		update_preview()
	follow_body_avatar()
	validate()

func follow_body_avatar() -> void:
	var own: String = avatar_picker.catalogue.for_body(chosen_body(), values())
	var current_id: String = avatar_picker.selected_id
	if not own.is_empty() or current_id.is_empty() or current_id == _body_avatar:
		if own != current_id:
			avatar_picker.configure(values(), own)
	_body_avatar = own

func follow_avatar_body(id: String) -> void:
	var body: String = str(avatar_picker.catalogue.entry(id).get("body", ""))
	var at: int = bodies.find(body) if not body.is_empty() else -1
	if at < 0 or at == body_index:
		return
	body_index = at
	show_body()

func chosen_body() -> String:
	return bodies[body_index] if body_index < bodies.size() else ""

static func current(dropdown: OptionButton, ids: Array[String]) -> String:
	var index: int = dropdown.selected
	return ids[index] if index >= 0 and index < ids.size() else ""

func pick(field: String, id: String) -> bool:
	match field:
		"side": return pick_in(side, side_ids, id, fill_races)
		"race": return pick_in(race, race_ids, id, fill_race_choices)
		"subrace": return pick_in(subrace, subrace_ids, id, refresh_avatars)
		"class": return pick_in(klass, class_ids, id, class_changed)
		"sex": return pick_in(sex, SEXES, id, fill_bodies)
	return false

static func pick_in(dropdown: OptionButton, ids: Array[String], id: String, then: Callable) -> bool:
	var index: int = ids.find(id)
	if index < 0:
		return false
	dropdown.select(index)
	then.call()
	return true

func values() -> Dictionary:
	return {
		"name": name_field.text,
		"sex": "female" if sex.selected == 1 else "male",
		"side": current(side, side_ids),
		"race": current(race, race_ids),
		"subrace": current(subrace, subrace_ids),
		"class": current(klass, class_ids),
		"model": chosen_body(),
		"avatar_id": avatar_picker.selected_id,
		"mode": "explorer" if discovery.enabled() else "cartographer",
		"discovery": discovery.values(),
	}

func validate() -> bool:
	var reason: String = "No profile store."
	if store != null:
		reason = store.offline_name_problem(name_field.text) if offline else store.name_problem(name_field.text, editing_slug)
	if races == null or races.sides.is_empty() or race_ids.is_empty():
		reason = races.error if races != null and not races.error.is_empty() else "The race table lists no races."
	elif name_field.text.strip_edges().is_empty() and not offline:
		reason = NAME_PROMPT
	elif reason.is_empty() and chosen_body().is_empty():
		reason = "This race has no body installed."
	problem.text = reason
	problem.add_theme_color_override("font_color", HudStyle.ink(null, &"text_dim") if reason == NAME_PROMPT else HudStyle.ink(null, &"warning"))
	var fine: bool = reason.is_empty()
	create_button.disabled = not fine
	if fine:
		var tidy: String = ProfileStoreScript.tidy_name(name_field.text)
		problem.text = "Kept as %s." % tidy if tidy != name_field.text else ""
		if offline and tidy.is_empty():
			problem.text = OFFLINE_NAME_PROMPT
		problem.add_theme_color_override("font_color", HudStyle.ink(null, &"text_dim"))
	return fine

func create_profile() -> void:
	if not visible or not creation.visible or not validate():
		return
	if not editing_slug.is_empty():
		var saved: Dictionary = store.update_identity(editing_slug, values())
		if saved.is_empty():
			problem.text = store.error
			return
		close()
		edited.emit(saved)
		return
	var profile: Dictionary = store.create_offline(values()) if offline else store.create(values())
	if profile.is_empty():
		problem.text = store.error
		problem.add_theme_color_override("font_color", HudStyle.ink(null, &"warning"))
		return
	var groups: PackedStringArray = groups_ticked()
	var source: String = record_source()
	if store.persist:
		start_config(profile, groups, source)
	if not source.is_empty() and (not groups.is_empty() or copy_knowledge.button_pressed):
		store.copy_groups(profile, source, groups, copy_knowledge.button_pressed and start_choice() == ProfileStoreScript.START_OTHER)
	for_character = ""
	back_cancels = false
	offline = false
	close()
	chosen.emit(profile)

func start_config(profile: Dictionary, groups: PackedStringArray, source: String) -> PackedStringArray:
	var kinds: Array[String] = []
	var by_group: Dictionary[String, String] = {ProfileStoreScript.GROUP_ALIASES: "aliases", ProfileStoreScript.GROUP_BINDINGS: "bindings",
		ProfileStoreScript.GROUP_VARIABLES: "vars", ProfileStoreScript.GROUP_ACTION_BAR: "buttons"}
	for group: String in by_group:
		if start_choice() == ProfileStoreScript.START_DEFAULTS or group in groups:
			kinds.append(by_group[group])
	if start_choice() == ProfileStoreScript.START_TEMPLATES:
		var layout: String = current(template_keys, _template_key_ids)
		return ConfigTree.start_character(rules_root, ProfileStoreScript.plays_of(profile), current(template_class, _template_class_ids), kinds, "",
			PackedStringArray([layout]) if not layout.is_empty() else PackedStringArray())
	var from: String = ProfileStoreScript.plays_of(store.load_profile(source)) if start_choice() == ProfileStoreScript.START_OTHER and not source.is_empty() else ""
	return ConfigTree.start_character(rules_root, ProfileStoreScript.plays_of(profile), str(profile.get("class", "")), kinds, from)


func update_preview() -> void:
	_cycle.stop()
	var path: String = chosen_body()
	if path.is_empty() or not visible:
		clear_preview()
		return
	var height: float = races.height(current(race, race_ids))
	preview_body = EntityView.new()
	preview_body.high_quality_preview = true
	preview_viewport.present(preview_body)
	preview_body.configure_creature({"model": path, "height": height, "tint": ring_tint}, "")
	preview_body.rotation.y = preview_turn
	show_pose(preview_pose)
	if _cycle.is_inside_tree():
		_cycle.start()

func frame_preview(figure: Node3D) -> void:
	var height: float = (figure as EntityView).figure_height()
	preview_viewport.camera.position = Vector3(0.0, height * 0.52, height * 2.1)
	preview_viewport.camera.look_at(Vector3(0.0, height * 0.48, 0.0))
	figure.rotation.y = preview_turn

func show_pose(word: String) -> void:
	preview_pose = word
	for one: Node in pose_row.get_children():
		if one is Button:
			(one as Button).set_pressed_no_signal(one.name == word)
	var figure: EntityView = preview_body
	if figure == null:
		return
	figure.set_casting(false)
	figure.set_engaged(word == "Guard" or word == "Strike")
	match word:
		"Sit": figure.set_pose("sitting")
		"Rest": figure.set_pose("resting")
		_: figure.set_pose("standing")
	match word:
		"Walk":
			figure.actions.play("walk")
		"Strike":
			figure.actions.act("attack")
		"Cast":
			figure.set_casting(true)
			Later.after(figure, CAST_HOLD, release_cast.bind(figure))

func release_cast(figure: EntityView) -> void:
	if preview_body == figure and preview_pose == "Cast":
		figure.set_casting(false)
		figure.actions.act("cast_release")

func pose_clicked(word: String) -> void:
	touch()
	show_pose(word)

func cycle_pose() -> void:
	if preview_body == null or not is_visible_in_tree():
		return
	if Time.get_ticks_msec() / 1000.0 - touched_at < IDLE_SECONDS:
		return
	cycle_step = (cycle_step + 1) % CYCLE.size()
	show_pose(CYCLE[cycle_step])

func touch() -> void:
	touched_at = Time.get_ticks_msec() / 1000.0

func preview_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag == null or (drag.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return
	touch()
	preview_turn = wrapf(preview_turn + drag.relative.x * DRAG_TURN, -PI, PI)
	for figure: Variant in [preview_viewport.shown, preview_body]:
		if is_instance_valid(figure):
			(figure as Node3D).rotation.y = preview_turn
	accept_event()

func clear_preview() -> void:
	_cycle.stop()
	preview_viewport.clear()
	preview_body = null


func escape() -> void:
	if creation.visible and back_button.visible:
		back()
	elif picker.visible:
		cancel()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if picker.visible and asking_delete():
				pass
			elif picker.visible:
				continue_selected()
			else:
				create_profile()
			get_viewport().set_input_as_handled()
