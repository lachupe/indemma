class_name ProfileScreen
extends PanelContainer


signal chosen(profile: Dictionary)
signal cancelled
signal edited(profile: Dictionary)
signal rules_changed(character: String, words: String)
signal own_config_asked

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
var slugs: Array[String] = []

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
var discovery := DiscoverySection.new()
var problem := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var create_button := Button.new()
var back_button := Button.new()
const STARTS: PackedStringArray = [ProfileStoreScript.START_TEMPLATES, ProfileStoreScript.START_OTHER, ProfileStoreScript.START_IMPORT]
const START_NAMES: PackedStringArray = ["Use Core defaults", "Copy from another character…", "Import config…"]
const RULES_HEADING: String = "Binds, Rules & Aliases"
const FIRST_LOGIN_FACTS: String = "From MUME; change them in MUME."
const OFFLINE_SCOPE: String = "Offline Sandbox character: race, sex, side and subrace are yours to choose; nothing is sent to MUME."
const SAVE_AND_ENTER: String = "Save & Enter World"
const CAMERA_VIEWS: Array[StringName] = [&"high", &"third", &"first"]
const CAMERA_NAMES: Array[String] = ["High view", "Third person", "First person"]
const OFFLINE_NAME_PROMPT: String = "Optional: an offline character may be nameless."
const NO_CLASS_FILE: String = "None"
const LEFT_OUT_SHOWN: int = 5
const GROUP_KINDS: Dictionary[String, String] = {"aliases": ProfileStoreScript.GROUP_ALIASES,
	"bindings": ProfileStoreScript.GROUP_BINDINGS, "vars": ProfileStoreScript.GROUP_VARIABLES, "buttons": ProfileStoreScript.GROUP_ACTION_BAR}
const SETUP_TITLE: String = "Keys, aliases and actions"
var setup_page := SetupPage.new()
var picker_rules := RulesChoice.new()
var form_rules := RulesChoice.new()
var _form_title: String = ""
var _template_touched: bool = false
var offline: bool = false
var template_class := OptionButton.new()
var _template_class_ids: Array[String] = []
var _template_controls: Array[Control] = []
var _look_controls: Array[Control] = []
var first_login_open_sex: bool = true
var first_login_open_class: bool = true
var _import_controls: Array[Control] = []
var _take_over_controls: Array[Control] = []
var start_from := OptionButton.new()
var other_profile := OptionButton.new()
var _other_slugs: Array[String] = []
var copies: Dictionary[String, CheckBox] = {}
var copy_knowledge := CheckBox.new()
var start_note := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
var import_path := LineEdit.new()
var camera_choice := OptionButton.new()
var palette_choice := OptionButton.new()
var default_view: StringName = &"high"
var first_login: bool = false
var scope_note := HudStyle.text(OFFLINE_SCOPE, HudStyle.TINY_SIZE, &"text_dim")
var facts_box := VBoxContainer.new()
var facts_grid := GridContainer.new()
var fact_name := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var fact_race := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var fact_subrace := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var fact_side := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var fact_sex := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var fact_class := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var sex_pick := OptionButton.new()
var class_pick := OptionButton.new()
var _palette_ids: Array[StringName] = []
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
	column.add_child(setup_page)
	setup_page.visible = false
	setup_page.use_asked.connect(func(class_id: String) -> void: finish_setup(class_id, false))
	setup_page.empty_asked.connect(func() -> void: finish_setup("", true))
	setup_page.own_done.connect(func() -> void: finish_setup("", false))
	setup_page.own_asked.connect(func() -> void: own_config_asked.emit())
	setup_page.back_asked.connect(leave_setup)
	for choice: RulesChoice in [picker_rules, form_rules]:
		choice.changed.connect(func(character: String, words: String) -> void: rules_changed.emit(character, words))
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
	picker.add_child(picker_rules)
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
	scope_note.name = "ScopeNote"
	scope_note.visible = false
	scope_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	creation.add_child(scope_note)
	creation.add_child(creation_body)
	stage.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	creation_body.add_child(stage)
	details.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.size_flags_stretch_ratio = 2.0
	creation_body.add_child(details)
	build_fields(identity)
	build_first_login_facts()
	details.add_child(facts_box)
	details.add_child(identity)
	options.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	options.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	options.size_flags_stretch_ratio = 2.0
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
	build_preview()
	stage.add_child(preview)
	stage.add_child(pose_row)
	stage.add_child(appearance_heading)
	avatar_picker.selected.connect(func(_id: String) -> void: show_body())
	stage.add_child(avatar_picker)
	options.add_child(discovery)
	build_look_choices()
	var start_heading: Control = HudStyle.text(RULES_HEADING, HudStyle.SMALL_SIZE, &"title")
	options.add_child(form_rules)
	form_rules.visible = false
	options.add_child(start_heading)
	_start_controls.append(start_heading)
	var grid := GridContainer.new()
	build_fields(grid)
	options.add_child(grid)
	for words: String in START_NAMES:
		start_from.add_item(words)
	start_from.item_selected.connect(func(_index: int) -> void: update_start(true))
	add_field(grid, "Start from", start_from)
	_start_controls.append_array([grid.get_child(grid.get_child_count() - 2), start_from])
	other_profile.item_selected.connect(func(_index: int) -> void: update_start(true))
	other_profile.tooltip_text = "Its actions, gags, levels, marks, events and quick buttons of places come too, whatever is ticked"
	add_field(grid, "Profile", other_profile)
	_other_controls.append_array([grid.get_child(grid.get_child_count() - 2), other_profile])
	template_class.name = "TemplateClass"
	template_class.add_item(NO_CLASS_FILE)
	_template_class_ids.append("")
	for id: String in ConfigTree.template_classes():
		template_class.add_item(id.capitalize())
		_template_class_ids.append(id)
	template_class.item_selected.connect(func(_index: int) -> void: _template_touched = true)
	add_field(grid, "Class template", template_class)
	_template_controls.append_array([grid.get_child(grid.get_child_count() - 2), template_class])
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
	add_field(grid, "Take over", parts)
	_start_controls.append_array([grid.get_child(grid.get_child_count() - 2), parts])
	_take_over_controls.append_array([grid.get_child(grid.get_child_count() - 2), parts])
	import_path.name = "ImportPath"
	import_path.placeholder_text = "A file of Client commands (import.txt in the config folder)"
	import_path.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	import_path.text_changed.connect(func(_text: String) -> void:
		update_start()
		validate())
	add_field(grid, "Config file", import_path)
	_import_controls.append_array([grid.get_child(grid.get_child_count() - 2), import_path])
	_start_controls.append_array(_import_controls)
	start_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grid.add_child(Control.new())
	grid.add_child(start_note)
	_start_controls.append_array([grid.get_child(grid.get_child_count() - 2), start_note])
	side.item_selected.connect(func(_index: int) -> void: fill_races())
	race.item_selected.connect(func(_index: int) -> void: fill_race_choices())
	klass.item_selected.connect(func(_index: int) -> void: refresh_avatars())
	sex.item_selected.connect(func(_index: int) -> void: refresh_avatars())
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

func build_first_login_facts() -> void:
	facts_box.name = "MumeFacts"
	facts_box.visible = false
	facts_box.add_theme_constant_override("separation", HudStyle.GAP_ROW)
	facts_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts_box.add_child(HudStyle.text(FIRST_LOGIN_FACTS, HudStyle.TINY_SIZE, &"text_dim"))
	build_fields(facts_grid)
	facts_box.add_child(facts_grid)
	sex_pick.add_item("Male")
	sex_pick.add_item("Female")
	sex_pick.item_selected.connect(func(index: int) -> void:
		sex.select(index)
		refresh_avatars())
	for row: Array in [["Name", fact_name], ["Race", fact_race], ["Subrace", fact_subrace], ["Side", fact_side],
			["Sex", fact_sex], ["Class", fact_class]]:
		add_field(facts_grid, str(row[0]), row[1] as Control)
	add_field(facts_grid, "Sex", sex_pick)
	add_field(facts_grid, "Class", class_pick)
	class_pick.item_selected.connect(func(index: int) -> void:
		klass.select(index)
		refresh_avatars())

func build_look_choices() -> void:
	var heading: Control = HudStyle.text("Camera & Palette", HudStyle.SMALL_SIZE, &"title")
	options.add_child(heading)
	var grid := GridContainer.new()
	build_fields(grid)
	options.add_child(grid)
	camera_choice.name = "CameraChoice"
	palette_choice.name = "PaletteChoice"
	for name_of_view: String in CAMERA_NAMES:
		camera_choice.add_item(name_of_view)
	for mode: StringName in HudPalette.ORNAMENT_MODES:
		palette_choice.add_item(str(HudPalette.ORNAMENT_LABELS[mode]))
		_palette_ids.append(mode)
	add_field(grid, "Camera", camera_choice)
	add_field(grid, "Window ornaments", palette_choice)
	_look_controls.append_array([heading, grid])

func fill_look_choices() -> void:
	camera_choice.select(maxi(CAMERA_VIEWS.find(default_view), 0))
	palette_choice.select(0)

func fill_first_login_facts() -> void:
	fact_name.text = name_field.text
	fact_race.text = race.get_item_text(race.selected) if race.selected >= 0 else "—"
	fact_subrace.text = subrace.get_item_text(subrace.selected) if not subrace.disabled and subrace.selected >= 0 else "—"
	fact_side.text = side.get_item_text(side.selected) if side.selected >= 0 else "—"
	for pair: Array in [[sex_pick, sex, fact_sex], [class_pick, klass, fact_class]]:
		var mirror: OptionButton = pair[0]
		var source: OptionButton = pair[1]
		mirror.clear()
		for at: int in source.item_count:
			mirror.add_item(source.get_item_text(at))
		mirror.select(source.selected)
	_toggle_fact(fact_sex, sex_pick, first_login_open_sex)
	_toggle_fact(fact_class, class_pick, first_login_open_class)
	fact_sex.text = sex.get_item_text(maxi(sex.selected, 0))
	fact_class.text = klass.get_item_text(maxi(klass.selected, 0)) if klass.selected >= 0 else "—"

func _toggle_fact(label: Control, pick_control: Control, open: bool) -> void:
	label.visible = not open
	pick_control.visible = open
	var cells: Array[Node] = facts_grid.get_children()
	var at: int = cells.find(label)
	if at > 0:
		(cells[at - 1] as Control).visible = not open
	var pick_at: int = cells.find(pick_control)
	if pick_at > 0:
		(cells[pick_at - 1] as Control).visible = open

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
	setup_page.visible = false
	fit_width()
	confirm_row.visible = false
	name_field.release_focus()
	clear_preview()
	list.clear()
	slugs.clear()
	var wanted: String = active_slug if not active_slug.is_empty() else store.last_slug()
	for entry: Dictionary in store.list():
		list.add_item(describe(entry))
		slugs.append(str(entry.get("slug", "")))
	var index: int = maxi(slugs.find(wanted), 0)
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
	name_field.editable = true
	name_field.tooltip_text = ""
	name_field.placeholder_text = "Your MUME name"
	create_button.text = "Create profile"
	for control: Control in _start_controls + _identity_controls + _look_controls:
		control.visible = true
	for control: Control in _fixed_controls:
		control.visible = false
	set_first_login(false)
	scope_note.visible = false
	preview_turn = PREVIEW_TURN
	preview_pose = "Stand"
	title.text = "New profile"
	picker.visible = false
	setup_page.visible = false
	form_rules.visible = false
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
	fill_look_choices()
	validate()
	name_field.grab_focus()
	name_field.edit()

func set_first_login(on: bool) -> void:
	first_login = on
	facts_box.visible = on
	identity.visible = not on

func show_creation_for(character: String, race_id: String = "", class_id: String = "", subrace_id: String = "", sex_id: String = "") -> void:
	visible = true
	show_creation()
	for_character = character
	title.text = "%s: set up for Indemma" % character
	back_button.visible = true
	back_button.text = "Cancel"
	create_button.text = SAVE_AND_ENTER
	name_field.text = character
	if not race_id.is_empty():
		var race_side: String = str(races.race(race_id).get("side", ""))
		if not race_side.is_empty():
			pick("side", race_side)
		pick("race", race_id)
		if not subrace_id.is_empty():
			pick("subrace", subrace_id)
	if not class_id.is_empty():
		pick("class", class_id)
	if not sex_id.is_empty():
		pick("sex", sex_id)
	first_login_open_sex = sex_id.is_empty()
	first_login_open_class = class_id.is_empty()
	set_first_login(true)
	fill_first_login_facts()
	name_field.release_focus()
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
	title.text = "New Offline Sandbox character"
	scope_note.visible = true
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
	start_from.select(STARTS.find(ProfileStoreScript.START_TEMPLATES))
	_template_touched = false
	suggest_template()
	if not _other_slugs.is_empty():
		other_profile.select(0)
	for group: String in copies:
		copies[group].set_pressed_no_signal(true)
	copy_knowledge.button_pressed = false
	update_start(true)

func suggest_template() -> void:
	if not _template_touched:
		var wanted: String = ConfigTree.template_for(current(klass, class_ids), current(race, race_ids))
		template_class.select(maxi(0, _template_class_ids.find(wanted)))

func other_labels() -> Dictionary:
	var labels: Dictionary = {}
	if store == null:
		return labels
	for entry: Dictionary in store.list():
		labels[InputProfile.slug(str(entry.get("name", "")))] = str(entry.get("name", ""))
	for entry: Dictionary in store.list_offline():
		labels[InputProfile.slug(str(entry.get("slug", "")))] = "%s (offline)" % ProfileStoreScript.label_of(entry)
	return labels

func show_rules_of(choice: RulesChoice, profile: Dictionary) -> void:
	choice.show_for(rules_root, ProfileStoreScript.plays_of(profile) if not profile.is_empty() else "",
		ProfileStoreScript.label_of(profile) if not profile.is_empty() else "", str(profile.get("class", "")),
		str(profile.get("race", "")), other_labels(), store != null and store.persist)

func needs_setup() -> bool:
	return store != null and store.persist and editing_slug.is_empty() and start_choice() == ProfileStoreScript.START_TEMPLATES \
		and _start_controls[0].visible and not ConfigTree.has(ConfigTree.core_path(rules_root))

func show_setup() -> void:
	_form_title = title.text
	title.text = SETUP_TITLE
	creation.visible = false
	setup_page.open("", "", true, true)
	setup_page.starter.select(template_class.selected)
	setup_page.explain()
	setup_page.visible = true
	fit_width()

func leave_setup() -> void:
	setup_page.visible = false
	creation.visible = true
	title.text = _form_title
	fit_width()

func finish_setup(class_id: String, empty: bool) -> void:
	if not empty:
		make_set_up(class_id)
		return
	setup_page.wait(true)
	IoQueue.ask(CharConfigCopy.set_up.bind(rules_root, "", "", true), ConfigTree.folder(rules_root), emptied)

func emptied(made: CharConfigCopy.Outcome) -> void:
	setup_page.wait(false)
	if not made.why.is_empty():
		setup_page.say("Nothing changed: %s." % made.why)
	elif setup_page.visible:
		make_set_up("")

func make_set_up(class_id: String) -> void:
	template_class.select(maxi(0, _template_class_ids.find(class_id)))
	leave_setup()
	make_profile()

func own_config_imported(files: PackedStringArray) -> void:
	if setup_page.visible:
		setup_page.imported(files)
	elif picker.visible:
		update_picker_buttons()

func start_choice() -> String:
	return STARTS[clampi(start_from.selected, 0, STARTS.size() - 1)]

func record_source() -> String:
	return current(other_profile, _other_slugs) if start_choice() == ProfileStoreScript.START_OTHER else ""

func groups_ticked() -> PackedStringArray:
	var ticked: PackedStringArray = []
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
	for control: Control in _import_controls:
		control.visible = start == ProfileStoreScript.START_IMPORT and _start_controls[0].visible
	copy_knowledge.visible = start == ProfileStoreScript.START_OTHER
	for control: Control in _take_over_controls:
		control.visible = start != ProfileStoreScript.START_IMPORT and _start_controls[0].visible
	start_note.text = {ProfileStoreScript.START_TEMPLATES: "The ticked parts of the class template, with the shipped keys.",
		ProfileStoreScript.START_IMPORT: import_words()}.get(start, "")
	start_note.visible = not start_note.text.is_empty() and _start_controls[0].visible
	if refill:
		fill_discovery()

func import_words() -> String:
	var words: String = "The Core defaults first, then the lines of the file."
	if import_path.text.strip_edges().is_empty() or not FileAccess.file_exists(import_file()):
		return words
	var cleaned: Dictionary = ConfigText.cleaned(FileAccess.get_file_as_string(import_file()), import_file().get_file())
	var left_out: PackedStringArray = cleaned["left_out"]
	if left_out.is_empty():
		return words
	var more: int = left_out.size() - LEFT_OUT_SHOWN
	return "%s Left out:\n%s%s" % [words, "\n".join(left_out.slice(0, LEFT_OUT_SHOWN)),
		"\nand %d more; all stand in the file as comments." % more if more > 0 else ""]

func fill_discovery() -> void:
	var source: String = record_source()
	var copied: Dictionary = store.load_profile(source) if store != null and not source.is_empty() \
		and copies[ProfileStoreScript.GROUP_DISCOVERY].button_pressed else {}
	discovery.show_profile(copied)

func describe(entry: Dictionary) -> String:
	var race_name: String = str(races.race(str(entry.get("race", ""))).get("name", entry.get("race", ""))) if races != null else str(entry.get("race", ""))
	var class_name_text: String = str(races.klass(str(entry.get("class", ""))).get("name", entry.get("class", ""))) if races != null else str(entry.get("class", ""))
	var last: int = int(entry.get("last_used", 0))
	var when: String = Time.get_date_string_from_unix_time(last) if last > 0 else "never"
	return "%s  ·  %s %s  ·  last played %s" % [str(entry.get("name", "")), race_name, class_name_text.to_lower(), when]

func selected_slug() -> String:
	var chosen_rows: PackedInt32Array = list.get_selected_items()
	if chosen_rows.is_empty() or chosen_rows[0] >= slugs.size():
		return ""
	return slugs[chosen_rows[0]]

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
	picker_rules.visible = not slug.is_empty()
	if store != null and not slug.is_empty():
		show_rules_of(picker_rules, store.load_profile(slug))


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
	discovery.show_profile(profile)
	for control: Control in _start_controls + _other_controls + _identity_controls + _look_controls:
		control.visible = false
	for control: Control in _fixed_controls:
		control.visible = true
	identity_line.text = identity_words()
	form_rules.visible = true
	show_rules_of(form_rules, profile)
	avatar_picker.configure(values(), str(profile.get("avatar_id", "")), str(profile.get("model", "")))
	show_body()

func identity_words() -> String:
	var race_words: String = str(races.race(current(race, race_ids)).get("name", current(race, race_ids)))
	if not subrace.disabled and subrace.selected >= 0:
		race_words += " (%s)" % subrace.get_item_text(subrace.selected)
	var side_words: String = side.get_item_text(side.selected) if side.selected >= 0 else ""
	return " · ".join(PackedStringArray([race_words, sex.get_item_text(maxi(sex.selected, 0)), side_words]))

func refresh_avatars() -> void:
	avatar_picker.configure(values(), avatar_picker.selected_id)
	suggest_template()
	if first_login:
		fill_first_login_facts()
	show_body()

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
	refresh_avatars()

func show_body() -> void:
	if chosen_body().is_empty():
		clear_preview()
	else:
		update_preview()
	validate()

func chosen_body() -> String:
	return avatar_picker.body()

static func current(dropdown: OptionButton, ids: Array[String]) -> String:
	var index: int = dropdown.selected
	return ids[index] if index >= 0 and index < ids.size() else ""

func pick(field: String, id: String) -> bool:
	match field:
		"side": return pick_in(side, side_ids, id, fill_races)
		"race": return pick_in(race, race_ids, id, fill_race_choices)
		"subrace": return pick_in(subrace, subrace_ids, id, refresh_avatars)
		"class": return pick_in(klass, class_ids, id, refresh_avatars)
		"sex": return pick_in(sex, SEXES, id, refresh_avatars)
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
		"prefs": look_prefs(),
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
	elif reason.is_empty() and import_problem() != "":
		reason = import_problem()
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

func import_file() -> String:
	var typed: String = import_path.text.strip_edges()
	if typed.is_empty():
		return ""
	return typed if typed.is_absolute_path() or typed.begins_with("user://") else ConfigTree.folder(rules_root).path_join(typed)

func import_problem() -> String:
	if start_choice() != ProfileStoreScript.START_IMPORT or not _start_controls[0].visible:
		return ""
	if import_path.text.strip_edges().is_empty():
		return "Name the file to import, or choose Use Core defaults."
	return "" if FileAccess.file_exists(import_file()) else "No file %s." % import_file().get_file()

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
	if needs_setup():
		show_setup()
		return
	make_profile()

func make_profile() -> void:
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

func creation_look_visible() -> bool:
	return not _look_controls.is_empty() and _look_controls[0].visible

func look_prefs() -> Dictionary:
	var prefs: Dictionary = {}
	if not creation_look_visible():
		return prefs
	var view: StringName = CAMERA_VIEWS[clampi(camera_choice.selected, 0, CAMERA_VIEWS.size() - 1)]
	if view != default_view:
		prefs["view_mode"] = String(view)
	var ornament: StringName = _palette_ids[clampi(palette_choice.selected, 0, _palette_ids.size() - 1)]
	if ornament != &"auto":
		prefs["ornament"] = String(ornament)
	return prefs

static func kinds_of(groups: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	for kind: String in InputProfile.KINDS:
		if GROUP_KINDS.get(kind, "") in groups or not GROUP_KINDS.has(kind):
			out.append(kind)
	return out

func start_config(profile: Dictionary, groups: PackedStringArray, source: String) -> PackedStringArray:
	var kinds: Array[String] = kinds_of(groups)
	if start_choice() == ProfileStoreScript.START_IMPORT:
		return ConfigTree.start_character_text(rules_root, ProfileStoreScript.plays_of(profile), FileAccess.get_file_as_string(import_file()))
	if start_choice() == ProfileStoreScript.START_TEMPLATES:
		return ConfigTree.start_character(rules_root, ProfileStoreScript.plays_of(profile), current(template_class, _template_class_ids), kinds)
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
	if setup_page.visible:
		leave_setup()
	elif form_rules.asking():
		form_rules.keep_it()
	elif creation.visible and back_button.visible:
		back()
	elif picker.visible:
		if confirm_row.visible:
			close_confirmation()
		elif picker_rules.asking():
			picker_rules.keep_it()
		else:
			cancel()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if setup_page.visible or picker_rules.asking() or form_rules.asking() or (picker.visible and asking_delete()):
				pass
			elif picker.visible:
				continue_selected()
			else:
				create_profile()
			get_viewport().set_input_as_handled()
