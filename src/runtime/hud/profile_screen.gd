class_name ProfileScreen
extends PanelContainer

# Who is playing: the window that picks a player profile, or makes a new one, before anything
# else. It stands in the middle of the screen, over everything, until a profile is chosen.
#
# With profiles already kept it lists them, the one played last first, with Continue ready for
# Enter. A new profile takes a MUME name, the character's own name where MUME knows it by another,
# a sex, a side, a race and its subrace, a class, and a body among the race's installed ones --
# those of the character's sex first, and of those the ones the class suits -- shown turning in a
# small preview; and the Discovery section (FEAT.9): Discovery mode, which draws only what the character has
# entered (docs/current/hud-and-input.md, "Discovery mode") and Settings > Discovery or the minimap's Map > Discovery mode switch at any time,
# and the options that depend on it. A new profile starts from the shipped defaults, from My profile (the Core rules
# and the settings of the profile played now) or from another profile, with what is copied shown as groups, each
# uncheckable; Log, Gag and Highlight rules are the user's, never a profile's, and never copied. Deleting a profile
# moves its folder aside rather than erasing it.
#
# The keys stay here while it is open: the explorer asks typing() and open() before it lets a key
# act on the world, and the window takes Enter and Escape itself.

## A profile was chosen or made, and the window has closed.
signal chosen(profile: Dictionary)
## Closed without choosing, which is only offered while a profile is already being played.
signal cancelled
## An existing profile was saved; this does not switch who is being played.
signal edited(profile: Dictionary)

const ProfileStoreScript = preload("res://src/runtime/profile/profile_store.gd")
const ProfileRacesScript = preload("res://src/runtime/profile/profile_races.gd")

const AvatarPicker = preload("res://src/runtime/hud/avatar_picker.gd")
const AvatarCatalogue = preload("res://src/runtime/profile/avatar_catalogue.gd")

## The list's width; the creation and edit view is a workspace (HudStyle.WORKSPACE_WIDTH, FEAT.436), fitted to the room
## (fit_room()).
const WIDTH: float = 540.0
const CREATION_WIDTH: float = HudStyle.WORKSPACE_WIDTH.x
## The least width of a column of the form's rows (a section of `sections`).
const FORM_WIDTH: float = 340.0
## What an existing profile's edit view says under its fixed race, sex and side (the user, 2026-12-01: "There should be
## not much selection for an existing char btw - race, sex, side are chosen").
const FIXED_WORDS: String = "Race, sex and side stay as the profile was made. For another, make a new profile."
## The preview's size, left of the fields (the user, 2026-12-01: "Make the window bigger, model take some different poses
## and do some more tricks"); the small one where the room is narrow (fit_width()).
const PREVIEW_SIZE := Vector2i(320, 440)
const PREVIEW_SMALL := Vector2i(160, 220)
## The least room height, in large stages, the large stage stands in (fit_width()).
const TALL_ROOM: float = 1.75
## Render above the display size so the face and thin trim survive UI scaling: four pixels a displayed one for the small
## stage, two for the large (fewer pixels than the small stage at four, per displayed area).
const RENDER_SCALE_SMALL: float = 4.0
const RENDER_SCALE_LARGE: float = 2.0
## The poses the preview's buttons show, in their order (show_pose()).
const POSES: PackedStringArray = ["Stand", "Walk", "Sit", "Rest", "Guard", "Strike", "Cast"]
## What the preview shows by itself while nobody clicks: one step every CYCLE_SECONDS, once IDLE_SECONDS have passed
## since the last click or drag.
const CYCLE: PackedStringArray = ["Stand", "Strike", "Stand", "Cast", "Stand", "Guard", "Strike", "Stand", "Sit", "Stand", "Walk"]
const CYCLE_SECONDS: float = 6.0
const IDLE_SECONDS: float = 20.0
## How far a drag across the preview turns the figure, in radians a pixel.
const DRAG_TURN: float = 0.012
## How long a Cast holds the spell before it is let go.
const CAST_HOLD: float = 1.6
## How much the preview figure is turned from facing the viewer straight on, so that it reads as
## a figure rather than a flat front.
const PREVIEW_TURN: float = 0.35
const CLASS_ORDER: Array[String] = ["warrior", "ranger", "scout", "healer", "mage"]
const SEXES: Array[String] = ["male", "female"]
## What the creation view says while no name is typed yet: a prompt, drawn dim, not a problem.
const NAME_PROMPT: String = "Type the name your character has in MUME."

var store: ProfileStoreScript
var races: ProfileRacesScript
## The colour of the player's own ring, which the preview figure stands in too.
var ring_tint := Color(0.24, 0.8, 0.82)
## The profile being played now, or "": the picker may then be closed without choosing, and that
## profile cannot be deleted from under itself.
var active_slug: String = ""

var title := HudStyle.label("Profiles", HudStyle.WINDOW_SIZE, &"title")
var picker := VBoxContainer.new()
var list := ItemList.new()
var continue_button := Button.new()
var new_button := Button.new()
var edit_button := Button.new()
var editing_slug: String = ""
var avatar_picker := AvatarPicker.new()
## The creation view's start rows, hidden while an existing profile is edited.
var _start_controls: Array[Control] = []
## The other profile's row, shown only for Another profile.
var _other_controls: Array[Control] = []
## The Sex, Side, Race and Subrace rows: pickers for a new profile, hidden while an existing one is edited.
var _identity_controls: Array[Control] = []
## The edit view's fixed identity rows (identity_line and its note), hidden for a new profile.
var _fixed_controls: Array[Control] = []
## An existing profile's race, sex and side as words ("Orc · Male · Shadow").
var identity_line := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var identity_note := HudStyle.text(FIXED_WORDS, HudStyle.TINY_SIZE, &"text_dim")
## The heading over the appearance (portraits) under the stage; Discovery and the start stand beside it, under Body.
var appearance_heading := HudStyle.text("Appearance", HudStyle.SMALL_SIZE, &"title")
## The most room the window has (WindowPlace.room(), fit_room()), or zero before it is told.
var _room := Vector2.ZERO
var delete_button := Button.new()
var cancel_button := Button.new()
## The row for the selected profile under the list: its name, Edit and Move aside… (FEAT.436).
var selection_row := HBoxContainer.new()
var selection_label := HudStyle.text("", HudStyle.SMALL_SIZE, &"text")
var confirm_row := HBoxContainer.new()
var confirm_label := HudStyle.label("", HudStyle.SMALL_SIZE, &"warning")
var confirm_yes := Button.new()
var confirm_no := Button.new()
## The profile the "Move aside?" confirmation names (FIX.772 P1): the one it acts on, whatever is selected by then.
var asked_slug: String = ""
var _slugs: Array[String] = []

var creation := VBoxContainer.new()
## The creation form's sections, side by side where the window is wide enough (WindowPlace.spread()).
var sections := WindowColumns.new()
var name_field := LineEdit.new()
## The MUME character the profile plays, where it is not called by the profile's name. Left empty,
## the profile's name is taken to be the character's (see map_explorer.check_observed()).
var character_field := LineEdit.new()
var sex := OptionButton.new()
var side := OptionButton.new()
var race := OptionButton.new()
var subrace := OptionButton.new()
var klass := OptionButton.new()
var body_label := HudStyle.label("", HudStyle.SMALL_SIZE)
var body_previous := Button.new()
var body_next := Button.new()
## Discovery mode and its options (FEAT.9).
var discovery := DiscoverySection.new()
var problem := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var create_button := Button.new()
var back_button := Button.new()
## What a new profile starts from (FEAT.9, ProfileStore.START_*): Defaults, My profile or Another profile, by index.
const STARTS: PackedStringArray = [ProfileStoreScript.START_DEFAULTS, ProfileStoreScript.START_MINE, ProfileStoreScript.START_OTHER]
const START_NAMES: PackedStringArray = ["Defaults", "My profile", "Another profile"]
var start_from := OptionButton.new()
## The profile Another profile copies, from the list of those kept.
var other_profile := OptionButton.new()
var _other_slugs: Array[String] = []
## The groups copied (ProfileStore.GROUPS), all ticked to begin with, each uncheckable.
var copies: Dictionary[String, CheckBox] = {}
## The other profile's map knowledge as well: off to begin with, since it is progress, not a setting.
var copy_knowledge := CheckBox.new()
var start_note := HudStyle.label("", HudStyle.TINY_SIZE, &"text_dim")
## Where the rules' files are (CommandRunner.root): the aliases, bindings, variables and buttons copied.
var rules_root: String = ScriptRun.players(InputProfile.ROOT)
## The MUME character the creation view makes a profile for, from the character select (TODO 11.10), or "": Back
## then cancels instead of going to the picker.
var for_character: String = ""
## Back reads Cancel and closes the screen (cancelled) rather than going to the picker: the creation view was asked
## for by another window (Play offline's New profile…), which comes back.
var back_cancels: bool = false
var preview := TextureRect.new()
var preview_viewport := SubViewport.new()
var preview_camera := Camera3D.new()
var preview_body: EntityView
## The pose buttons under the preview (POSES), and the pose shown now.
var pose_row := HFlowContainer.new()
var preview_pose: String = "Stand"
## The figure's turn: PREVIEW_TURN, then where a drag left it.
var preview_turn: float = PREVIEW_TURN
var cycle_step: int = 0
## When the player last clicked a pose or turned the figure, in seconds of the ticks clock.
var touched_at: float = -1000.0
var _cycle := Timer.new()
var side_ids: Array[String] = []
var race_ids: Array[String] = []
var subrace_ids: Array[String] = []
var class_ids: Array[String] = []
var bodies: PackedStringArray = []
var body_index: int = 0
## The portrait the chosen body brought with it (FEAT.110), so that a portrait the player picked by hand is never
## replaced by the next body's.
var _body_avatar: String = ""

func _init() -> void:
	name = "ProfileScreen"
	visible = false
	custom_minimum_size.x = WIDTH
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	# The list's "Close" is the head's "×" (cancel_button), shown on the list step only: the editor steps keep their
	# "Back"/"Cancel" in the foot (decided by Fable, 2026-11-12).
	cancel_button.name = "Close"
	column.add_child(HudStyle.window_head(title, cancel, [], cancel_button))
	column.add_child(picker)
	column.add_child(creation)
	# One page at a time from the start, the list first (open() picks the page): one primary shown (FEAT.431).
	creation.visible = false
	build_picker()
	build_creation()

## Takes the store the profiles are kept in and the race table the creation view offers.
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

# -- Building -----------------------------------------------------------------------------

func build_picker() -> void:
	picker.add_theme_constant_override("separation", 6)
	list.custom_minimum_size = Vector2(0.0, 150.0)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	list.item_activated.connect(func(_index: int) -> void: continue_selected())
	list.item_selected.connect(func(_index: int) -> void: update_picker_buttons())
	# FEAT.436 (the dialogs review page 3: "Put Continue in the footer and move management actions near the selected
	# profile. Name the removal action for what it does. Use a separate consequence-specific confirmation."): New
	# profile at the list's head; Edit and Move aside… on a row for the selected profile under the list; the foot holds
	# Continue alone.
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
	# The delete's confirmation: [Keep it] [Move it aside], the confirming one in danger.
	HudStyle.window_button(confirm_no, "Keep it", &"", close_confirmation)
	HudStyle.window_button(confirm_yes, "Move it aside", &"danger", delete_selected)
	confirm_row.add_child(confirm_no)
	confirm_row.add_child(confirm_yes)
	# Continue is what Enter does here, so it is the one button that takes the keyboard.
	continue_button.focus_mode = Control.FOCUS_ALL

func build_creation() -> void:
	# The form's sections (FIX.918; the user, 2026-12-05: "Profile editor still has some strange lower sections you have
	# to scroll into"): the stage, who the character is, Discovery and the start, the portraits, in WindowColumns, which
	# WindowPlace lays out side by side as the window's width allows before anything scrolls.
	creation.add_theme_constant_override("separation", 8)
	sections.name = "Sections"
	sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Where no column more fits (the smallest windows) the sections scroll, the one body WindowPlace shortens.
	creation.add_child(HudStyle.scroll_body(sections))
	var grid: GridContainer = form_grid("Identity")
	name_field.placeholder_text = "Your MUME name"
	name_field.max_length = ProfileStoreScript.NAME_MAX
	# A name Enter could not create a profile from is still being corrected: the field keeps taking
	# keys, as the client's other text fields do.
	name_field.keep_editing_on_text_submit = true
	name_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	name_field.text_changed.connect(func(_text: String) -> void: validate())
	name_field.text_submitted.connect(func(_text: String) -> void: create_profile())
	add_field(grid, "Name", name_field)
	character_field.placeholder_text = "Only if MUME knows it by another name"
	character_field.max_length = ProfileStoreScript.NAME_MAX
	character_field.keep_editing_on_text_submit = true
	character_field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	character_field.text_changed.connect(func(_text: String) -> void: validate())
	character_field.text_submitted.connect(func(_text: String) -> void: create_profile())
	add_field(grid, "Character", character_field)
	# FEAT.436 (the dialogs review): identity first; Discovery and what is copied under it, beside the stage (FIX.857); an existing
	# profile's race, sex and side are words, not pickers (FIXED_WORDS).
	identity_line.name = "Identity"
	identity_line.clip_text = true
	add_field(grid, "Identity", identity_line)
	_fixed_controls.append_array([grid.get_child(grid.get_child_count() - 2), identity_line])
	identity_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	grid.add_child(Control.new())
	grid.add_child(identity_note)
	_fixed_controls.append_array([grid.get_child(grid.get_child_count() - 2), identity_note])
	sex.add_item("Male")
	sex.add_item("Female")
	for pair: Array in [["Sex", sex], ["Side", side], ["Race", race], ["Subrace", subrace]]:
		add_field(grid, str(pair[0]), pair[1] as Control)
		_identity_controls.append_array([grid.get_child(grid.get_child_count() - 2), pair[1] as Control])
	add_field(grid, "Class", klass)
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
	add_field(grid, "Body", body_row)
	build_preview()
	var stage := VBoxContainer.new()
	stage.name = "Stage"
	stage.add_theme_constant_override("separation", 4)
	stage.add_child(preview)
	stage.add_child(pose_row)
	sections.add_child(stage)
	sections.move_child(stage, 0)
	# Discovery and the start, a section of their own beside the identity where the width allows (FIX.857 point 4:
	# "Move it beside").
	grid = form_grid("Start")
	add_field(grid, "Discovery", discovery, true)
	for words: String in START_NAMES:
		start_from.add_item(words)
	start_from.item_selected.connect(func(_index: int) -> void: update_start(true))
	add_field(grid, "Start from", start_from)
	_start_controls.append_array([grid.get_child(grid.get_child_count() - 2), start_from])
	other_profile.item_selected.connect(func(_index: int) -> void: update_start(true))
	add_field(grid, "Profile", other_profile)
	_other_controls.append_array([grid.get_child(grid.get_child_count() - 2), other_profile])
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
	var appearance := VBoxContainer.new()
	appearance.name = "Appearance"
	appearance.add_theme_constant_override("separation", 8)
	appearance.add_child(appearance_heading)
	avatar_picker.selected.connect(follow_avatar_body)
	appearance.add_child(avatar_picker)
	sections.add_child(appearance)
	side.item_selected.connect(func(_index: int) -> void: fill_races())
	race.item_selected.connect(func(_index: int) -> void: fill_race_choices())
	klass.item_selected.connect(func(_index: int) -> void: class_changed())
	sex.item_selected.connect(func(_index: int) -> void: fill_bodies())
	subrace.item_selected.connect(func(_index: int) -> void: refresh_avatars())
	problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# [Back/Cancel] [Create]: dismiss left of the primary (FEAT.239). Why Create is greyed stands in the foot, at the
	# left of the buttons, always in sight (FIX.772 P3: at the bottom of the scroll it was out of sight under the stage).
	HudStyle.window_button(back_button, "Back", &"", back)
	HudStyle.window_button(create_button, "Create profile", &"primary", create_profile)
	var foot: HBoxContainer = HudStyle.window_foot([back_button, create_button] as Array[Button])
	problem.name = "Problem"
	problem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	problem.custom_minimum_size.x = 160.0
	problem.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	problem.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(problem)
	# After the foot's gap, right next to the buttons; the gap gives its share to the line.
	var gap: Control = foot.get_node_or_null("Gap") as Control
	foot.move_child(problem, gap.get_index() + 1 if gap != null else 0)
	if gap != null:
		gap.size_flags_stretch_ratio = 0.01
	creation.add_child(foot)

## A two-column grid of the form's rows (words, control), a section of `sections`.
func form_grid(called: String) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = called
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.custom_minimum_size.x = FORM_WIDTH
	sections.add_child(grid)
	return grid

## A row of the form: `text` dim in the words' column, `control` beside it. `tall`: a control of several lines (the
## Discovery section) has its words at its first line, not floating at its middle (FIX.857 point 4).
func add_field(grid: GridContainer, text: String, control: Control, tall: bool = false) -> void:
	var words: Label = HudStyle.label(text, HudStyle.SMALL_SIZE, &"text_dim")
	if tall:
		words.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		words.custom_minimum_size.y = HudStyle.ROW + 4.0
	grid.add_child(words)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dropdown := control as OptionButton
	if dropdown != null:
		dropdown.clip_text = true
		dropdown.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		# Enter belongs to Create; a focused drop-down would open itself instead.
		HudStyle.keep_keys_away(dropdown)
	grid.add_child(control)

## The small stage the chosen body stands on: a world of its own, so that nothing of the map is
## drawn into it and it costs one small figure, lit from the front.
func build_preview() -> void:
	preview.name = "Preview"
	preview.custom_minimum_size = Vector2(PREVIEW_SIZE)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_SCALE
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# A drag across the stage turns the figure.
	preview.mouse_filter = Control.MOUSE_FILTER_STOP
	preview.mouse_default_cursor_shape = Control.CURSOR_DRAG
	preview.gui_input.connect(preview_input)
	# A SubViewportContainer resizes its viewport to the control's display size. Display its
	# texture directly instead, keeping this stage supersampled even at a low world render scale.
	preview_viewport.size = Vector2i(Vector2(PREVIEW_SIZE) * RENDER_SCALE_LARGE)
	preview_viewport.scaling_3d_scale = 1.0
	preview_viewport.msaa_3d = Viewport.MSAA_4X
	preview_viewport.own_world_3d = true
	preview_viewport.transparent_bg = true
	preview_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	preview.add_child(preview_viewport)
	preview.texture = preview_viewport.get_texture()
	preview.resized.connect(resize_preview)
	preview_camera.fov = 35.0
	preview_viewport.add_child(preview_camera)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-0.6, 0.5, 0.0)
	light.light_energy = 1.3
	preview_viewport.add_child(light)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.74, 0.78)
	# Less uniform fill leaves the armour and facial shape readable under the key light.
	environment.ambient_light_energy = 0.45
	var world := WorldEnvironment.new()
	world.environment = environment
	preview_viewport.add_child(world)
	pose_row.name = "Poses"
	pose_row.add_theme_constant_override("h_separation", 4)
	pose_row.add_theme_constant_override("v_separation", 4)
	pose_row.alignment = FlowContainer.ALIGNMENT_CENTER
	# FIX.776 P4: the poses are toggles in one group, the one shown pressed (show_pose(), the cycle too).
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

## Match the stage's aspect and framing while drawing four pixels per displayed pixel.
func resize_preview() -> void:
	var shown: Vector2 = preview.size.max(preview.custom_minimum_size)
	var scale: float = RENDER_SCALE_LARGE if shown.x >= float(PREVIEW_SIZE.x) else RENDER_SCALE_SMALL
	preview_viewport.size = Vector2i(shown * scale)

## Told the most room the window has before it is placed (WindowPlace, FIX.739): the list keeps a list's width, the
## creation and edit view a workspace's, each fitted to the room.
func fit_room(room: Vector2) -> void:
	_room = room
	fit_width()

func fit_width() -> void:
	var preferred: float = CREATION_WIDTH if creation.visible else WIDTH
	var wanted: float = HudStyle.fitted_width(preferred, _room.x, HudStyle.COMPACT_WIDTH.x) if _room.x > 0.0 else preferred
	# Below a workspace's narrow width the stage shrinks to the small one, so the fields keep their room; and in a room
	# too short for the large stage, its poses and the foot under it (FIX.918: at 1280x720 the form scrolled with no
	# column more to give), so that the form stands whole.
	var short: bool = _room.y > 0.0 and _room.y < PREVIEW_SIZE.y * TALL_ROOM
	preview.custom_minimum_size = Vector2(PREVIEW_SMALL if wanted < HudStyle.NARROW_WIDTH or short else PREVIEW_SIZE)
	if not is_equal_approx(custom_minimum_size.x, wanted):
		custom_minimum_size.x = wanted
		reset_size()

# -- Opening and closing --------------------------------------------------------------------

## Shows the picker where there are profiles to pick from, and the creation view where there are
## none.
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
	character_field.release_focus()
	clear_preview()

func cancel() -> void:
	if active_slug.is_empty():
		return
	close()
	cancelled.emit()

## Whether the name is being typed into, so that no hotkey acts on what is typed.
func typing() -> bool:
	return visible and (name_field.is_editing() or character_field.is_editing())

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

## FIX.776 P5: the form as it opened, and whether Back/Cancel (or Escape) has asked once about dropping changes since.
var _opened_values: Dictionary = {}
var _asked_discard: bool = false
var _back_word: String = ""
const DISCARD_WORDS: String = "Discard changes"
const DISCARD_LINE: String = "Unsaved changes. Press Discard changes to drop them, or go on editing."

## Remembers the form as it stands now, once it has been filled for this opening.
func remember_form() -> void:
	_opened_values = values()
	_asked_discard = false

## Whether the form differs from how it opened.
func form_changed() -> bool:
	return creation.visible and not _opened_values.is_empty() and values() != _opened_values

func show_creation() -> void:
	if races == null:
		return
	remember_form.call_deferred()
	for_character = ""
	back_cancels = false
	editing_slug = ""
	avatar_picker.selected_id = ""
	_body_avatar = ""
	name_field.editable = true
	name_field.tooltip_text = ""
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
	character_field.text = ""
	# An unreadable race table leaves the side and class lists empty, with nothing to select.
	for dropdown: OptionButton in [sex, side, klass]:
		if dropdown.item_count > 0:
			dropdown.select(0)
	fill_races()
	fill_starts()
	validate()
	name_field.grab_focus()
	name_field.edit()

## The creation view for MUME character `character`, from the character select (TODO 11.10: a character never
## played in the client gets its profile on its first play): the name is the character's, the race and class are
## chosen from its row where they are known ("" leaves the first), and Cancel goes back to the character select.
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

## Back: the picker, or, for a character's own new profile, away (the play it was for does not go).
func back() -> void:
	# Asked once where something changed (FIX.776 P5: Cancel and Escape dropped every change silently).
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

## The creation view for another window that comes back on Cancel (see back_cancels).
func show_creation_returning() -> void:
	visible = true
	show_creation()
	back_cancels = true
	back_button.visible = true
	back_button.text = "Cancel"

## The start's choices as the creation view opens: Defaults, every group ticked, the profiles to copy listed (Another
## profile only where there is one), Discovery as shipped.
func fill_starts() -> void:
	other_profile.clear()
	_other_slugs.clear()
	if store != null:
		for entry: Dictionary in store.list():
			other_profile.add_item(str(entry.get("name", "")))
			_other_slugs.append(str(entry.get("slug", "")))
	start_from.set_item_disabled(STARTS.find(ProfileStoreScript.START_OTHER), _other_slugs.is_empty())
	start_from.select(0)
	if not _other_slugs.is_empty():
		other_profile.select(0)
	for group: String in copies:
		copies[group].set_pressed_no_signal(true)
	copy_knowledge.button_pressed = false
	update_start(true)

## What the new profile starts from: a ProfileStore.START_* name.
func start_choice() -> String:
	return STARTS[clampi(start_from.selected, 0, STARTS.size() - 1)]

## The profile whose own settings are copied: the one picked for Another profile; for My profile the one played now,
## else the one played last; "" for Defaults or none.
func record_source() -> String:
	match start_choice():
		ProfileStoreScript.START_OTHER:
			return current(other_profile, _other_slugs)
		ProfileStoreScript.START_MINE:
			if not active_slug.is_empty():
				return active_slug
			return store.last_slug() if store != null else ""
	return ""

## The groups ticked, for a start that copies anything.
func groups_ticked() -> PackedStringArray:
	var ticked: PackedStringArray = []
	if start_choice() == ProfileStoreScript.START_DEFAULTS:
		return ticked
	for group: String in copies:
		if copies[group].button_pressed:
			ticked.append(group)
	return ticked

## The start's rows as chosen: the other profile's list for Another profile, the groups live where there is anything to
## copy, and one dim line saying where My profile's parts come from. `refill`: the Discovery section is shown afresh.
func update_start(refill: bool = false) -> void:
	var start: String = start_choice()
	for control: Control in _other_controls:
		control.visible = start == ProfileStoreScript.START_OTHER and _start_controls[0].visible
	for group: String in copies:
		copies[group].disabled = start == ProfileStoreScript.START_DEFAULTS
	copy_knowledge.visible = start == ProfileStoreScript.START_OTHER
	match start:
		ProfileStoreScript.START_DEFAULTS:
			start_note.text = "As shipped: nothing is copied."
		ProfileStoreScript.START_MINE:
			var mine: Dictionary = store.row(record_source()) if store != null else {}
			start_note.text = "Your Core aliases, bindings, variables and buttons; other settings from %s." % str(mine.get("name", "")) \
				if not mine.is_empty() else "Your Core aliases, bindings, variables and buttons."
		_:
			start_note.text = ""
	start_note.visible = not start_note.text.is_empty() and _start_controls[0].visible
	if refill:
		fill_discovery()

## The Discovery section from the profile copied, where its group is ticked; as shipped otherwise.
func fill_discovery() -> void:
	var source: String = record_source()
	var copied: Dictionary = store.load_profile(source) if store != null and not source.is_empty() \
		and start_choice() != ProfileStoreScript.START_DEFAULTS and copies[ProfileStoreScript.GROUP_DISCOVERY].button_pressed else {}
	discovery.show_profile(copied)

## Copies the user folder's rules files of the ticked groups (ProfileStore.GROUPS: aliases, bindings, variables, the
## action bar's buttons) from the Character profile of `from_character` ("" for the Core profile) to `to_character`'s,
## under `root`. A file the new character has already is kept, never overwritten, and the Core is never written. The
## files copied.
static func copy_rules(root: String, from_character: String, to_character: String, groups: PackedStringArray) -> PackedStringArray:
	var kinds: Dictionary[String, String] = {ProfileStoreScript.GROUP_ALIASES: "aliases", ProfileStoreScript.GROUP_BINDINGS: "bindings",
		ProfileStoreScript.GROUP_VARIABLES: "vars", ProfileStoreScript.GROUP_ACTION_BAR: "buttons"}
	var copied: PackedStringArray = []
	if to_character.is_empty():
		return copied
	var source := InputProfile.new(from_character)
	var target := InputProfile.new(to_character)
	for group: String in groups:
		if not kinds.has(group):
			continue
		var from: String = source.path_of(kinds[group], root)
		var into: String = target.path_of(kinds[group], root)
		if from == into or not FileAccess.file_exists(from) or FileAccess.file_exists(into):
			continue
		if DirAccess.copy_absolute(from, into) == OK:
			copied.append(into)
	return copied

## A row of the picker: the name, the race and class, and when it was last played.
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
	# A confirmation about another profile goes when the selection moves (FIX.772 P1).
	if asking_delete() and slug != asked_slug:
		close_confirmation()
	continue_button.disabled = slug.is_empty()
	delete_button.disabled = slug.is_empty() or slug == active_slug
	edit_button.disabled = slug.is_empty()
	selection_row.visible = not slug.is_empty()
	selection_label.text = str(store.row(slug).get("name", slug)) + (" (playing now)" if slug == active_slug else "") \
		if not slug.is_empty() and store != null else ""

# -- Picking ------------------------------------------------------------------------------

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

## Reuse the identity form, retaining all other profile data on Save.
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
	name_field.tooltip_text = "The profile name stays fixed. Change Character to link a different MUME name."
	character_field.text = str(profile.get("character", ""))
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
	character_field.grab_focus()

## The edited profile's race (and subrace), sex and side as one line: "Orc · Male · Shadow".
func identity_words() -> String:
	var race_words: String = str(races.race(current(race, race_ids)).get("name", current(race, race_ids)))
	if not subrace.disabled and subrace.selected >= 0:
		race_words += " (%s)" % subrace.get_item_text(subrace.selected)
	var side_words: String = side.get_item_text(side.selected) if side.selected >= 0 else ""
	return " · ".join(PackedStringArray([race_words, sex.get_item_text(maxi(sex.selected, 0)), side_words]))

func refresh_avatars() -> void:
	avatar_picker.configure(values(), avatar_picker.selected_id)
	# A subrace chosen after the body may make the body's portrait fit (the Zaugurz woman).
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
	# Enter must not Continue while this asks: the keyboard goes to Keep it, the safe answer (FIX.772 P1).
	confirm_no.focus_mode = Control.FOCUS_ALL
	if confirm_no.is_inside_tree():
		confirm_no.grab_focus()

## Closes the confirmation and forgets the profile it named.
func close_confirmation() -> void:
	var had_focus: bool = confirm_no.has_focus()
	confirm_row.visible = false
	asked_slug = ""
	if had_focus and continue_button.is_inside_tree():
		continue_button.grab_focus()

## Whether the "Move aside?" question is up (Enter does not Continue then).
func asking_delete() -> bool:
	return confirm_row.visible and confirm_yes.visible and not asked_slug.is_empty()

## Moves aside the profile the confirmation named (asked_slug), never another selected since.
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

# -- Creating -----------------------------------------------------------------------------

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

## A new class sorts the bodies and portraits again, while class filtering is on; while it is off (FEAT.110 review,
## 2026-10-25) the body and portrait stay as they are.
func class_changed() -> void:
	if AvatarCatalogue.CLASS_FILTERS:
		fill_bodies()

## The race's bodies, those of the chosen sex first and (with class filtering on) the class's favourites first among
## them, starting with the best of them.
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
		# FIX.776 P4: "Body 2 of 5", not a model's file name (the file stays in the tooltip, for whoever needs it).
		body_label.text = "Body %d of %d" % [body_index + 1, bodies.size()]
		body_label.tooltip_text = bodies[body_index].get_file()
		update_preview()
	follow_body_avatar()
	validate()

## A body and the portrait it was made from are one choice (FEAT.110 review, 2026-10-25): a body with a portrait
## selects it. A body without one leaves a portrait picked by hand alone and drops the last body's own portrait.
func follow_body_avatar() -> void:
	var own: String = avatar_picker.catalogue.for_body(chosen_body(), values())
	var current_id: String = avatar_picker.selected_id
	if not own.is_empty() or current_id.is_empty() or current_id == _body_avatar:
		if own != current_id:
			avatar_picker.configure(values(), own)
	_body_avatar = own

## The other way round: a portrait picked in the picker selects its body when the race offers it. A portrait without a
## body (or with one the race does not list) leaves the body as it is.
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

## Selects `id` in one of the creation view's lists -- "side", "race", "subrace", "class", "sex"
## -- as a click would, with what depends on it following. Returns whether it was there.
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

## What the creation view has chosen, as the store takes it.
func values() -> Dictionary:
	return {
		"name": name_field.text,
		"character": character_field.text.strip_edges(),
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

## Says what stands in the way of creating the profile, and lets Create be pressed once nothing does.
func validate() -> bool:
	var reason: String = store.name_problem(name_field.text, editing_slug) if store != null else "No profile store."
	if races == null or races.sides.is_empty() or race_ids.is_empty():
		reason = races.error if races != null and not races.error.is_empty() else "The race table lists no races."
	elif name_field.text.strip_edges().is_empty():
		reason = NAME_PROMPT
	elif reason.is_empty() and chosen_body().is_empty():
		reason = "This race has no body installed."
	elif reason.is_empty():
		reason = ProfileStoreScript.character_problem(character_field.text)
	problem.text = reason
	problem.add_theme_color_override("font_color", HudStyle.ink(null, &"text_dim") if reason == NAME_PROMPT else HudStyle.ink(null, &"warning"))
	var fine: bool = reason.is_empty()
	create_button.disabled = not fine
	if fine:
		# A name typed in another case is kept as MUME writes it, and says so.
		var tidy: String = ProfileStoreScript.tidy_name(name_field.text)
		problem.text = "Kept as %s." % tidy if tidy != name_field.text else ""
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
	var profile: Dictionary = store.create(values())
	if profile.is_empty():
		problem.text = store.error
		problem.add_theme_color_override("font_color", HudStyle.ink(null, &"warning"))
		return
	var groups: PackedStringArray = groups_ticked()
	var source: String = record_source()
	match start_choice():
		ProfileStoreScript.START_MINE:
			if store.persist:
				copy_rules(rules_root, "", ProfileStoreScript.plays_of(profile), groups)
		ProfileStoreScript.START_OTHER:
			if store.persist and not source.is_empty():
				copy_rules(rules_root, ProfileStoreScript.plays_of(store.load_profile(source)), ProfileStoreScript.plays_of(profile), groups)
	if store.persist:
		seed_class_files(profile, groups)
	if not source.is_empty() and (not groups.is_empty() or copy_knowledge.button_pressed):
		store.copy_groups(profile, source, groups, copy_knowledge.button_pressed and start_choice() == ProfileStoreScript.START_OTHER)
	for_character = ""
	back_cancels = false
	close()
	chosen.emit(profile)

## The class's starter files (InputProfile.seed_class) for the rules the new character has none of yet: all kinds when
## it starts from Defaults, else only those whose group is ticked (an unticked group stays empty, as the player chose).
func seed_class_files(profile: Dictionary, groups: PackedStringArray) -> void:
	var kinds: Array[String] = []
	var by_group: Dictionary[String, String] = {ProfileStoreScript.GROUP_ALIASES: "aliases", ProfileStoreScript.GROUP_BINDINGS: "bindings",
		ProfileStoreScript.GROUP_VARIABLES: "vars", ProfileStoreScript.GROUP_ACTION_BAR: "buttons"}
	for group: String in by_group:
		if start_choice() == ProfileStoreScript.START_DEFAULTS or group in groups:
			kinds.append(by_group[group])
	InputProfile.seed_class(str(profile.get("class", "")), ProfileStoreScript.plays_of(profile), rules_root, kinds)

# -- The preview ----------------------------------------------------------------------------

func update_preview() -> void:
	clear_preview()
	var path: String = chosen_body()
	if path.is_empty() or not visible:
		return
	var height: float = races.height(current(race, race_ids))
	preview_body = EntityView.new()
	preview_body.high_quality_preview = true
	preview_viewport.add_child(preview_body)
	preview_body.configure_creature({"model": path, "height": height, "tint": ring_tint}, "")
	preview_body.rotation.y = preview_turn
	show_pose(preview_pose)
	if _cycle.is_inside_tree():
		_cycle.start()
	# Framed to the figure's own height, so that a hobbit and a troll both fill the stage.
	var distance: float = height * 2.1
	preview_camera.position = Vector3(0.0, height * 0.52, distance)
	preview_camera.look_at(Vector3(0.0, height * 0.48, 0.0))

## Shows one of POSES on the preview figure: standing, walking in place, sitting, resting, on guard, a blow, a spell
## held and let go. A figure whose body has no clip for it keeps what it shows.
func show_pose(word: String) -> void:
	preview_pose = word
	# Pressed without a press's signal, so the group is set by hand: the shown pose alone pressed.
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

## A Cast's spell let go, if the figure still shows Cast.
func release_cast(figure: EntityView) -> void:
	if preview_body == figure and preview_pose == "Cast":
		figure.set_casting(false)
		figure.actions.act("cast_release")

func pose_clicked(word: String) -> void:
	touch()
	show_pose(word)

## The next step of CYCLE, while nobody has clicked or dragged for IDLE_SECONDS.
func cycle_pose() -> void:
	if preview_body == null or not is_visible_in_tree():
		return
	if Time.get_ticks_msec() / 1000.0 - touched_at < IDLE_SECONDS:
		return
	cycle_step = (cycle_step + 1) % CYCLE.size()
	show_pose(CYCLE[cycle_step])

## A click or drag by the player: the slow cycle waits IDLE_SECONDS.
func touch() -> void:
	touched_at = Time.get_ticks_msec() / 1000.0

## A drag across the stage with the left button turns the figure.
func preview_input(event: InputEvent) -> void:
	var drag := event as InputEventMouseMotion
	if drag == null or (drag.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return
	touch()
	preview_turn = wrapf(preview_turn + drag.relative.x * DRAG_TURN, -PI, PI)
	if preview_body != null:
		preview_body.rotation.y = preview_turn
	accept_event()

func clear_preview() -> void:
	_cycle.stop()
	if preview_body != null:
		preview_body.queue_free()
		preview_body = null

# -- Keys -----------------------------------------------------------------------------------

## Close dialog on this screen (TODO 9.7, DialogStack): creating, Back; picking, Cancel.
func escape() -> void:
	if creation.visible and back_button.visible:
		back()
	elif picker.visible:
		cancel()

## Enter, wherever the focus is: continues with the chosen profile or creates the new one. Escape is Close dialog,
## escape() above. Nothing else that gets this far goes on to the world.
func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			if picker.visible and asking_delete():
				pass # Enter is not Continue while "Move aside?" asks: the buttons answer it.
			elif picker.visible:
				continue_selected()
			else:
				create_profile()
			get_viewport().set_input_as_handled()
		# Escape is Close dialog (TODO 9.7): escape(), through DialogStack.
