class_name DemoPanel
extends PanelContainer

# The demo studio's panel (TODO 7.14), down the left of the screen: what to put in the room, what the game drew
# for it, and a button for every action. The panel only asks; DemoStudio sends the frames and says in the
# transcript what was sent and what the figure did.
#
# Who fights whom is said in the figures' own names (the user, 2026-10-06: "You have someone selected, somehow you
# select whom this someone fights"): the list is the one acting, A, the drop-down under it the one against, B, and
# the Fight grid's two columns are headed "A → B" and "B → A", each row the same verb both ways ("bashes": A bashes
# B on the left, B bashes A on the right).

const WIDTH: float = 330.0
const GROUPS: Array[String] = ["Super mobs (proposed looks)", "Notables", "Kinds of creature", "Mob database",
	"Every body in the game", "Specials"]

var studio: DemoStudio
var group := OptionButton.new()
var filter := LineEdit.new()
var found := ItemList.new()
var side := OptionButton.new()
var proposed := CheckButton.new()
var figures := ItemList.new()
var other := OptionButton.new()
## "Acting: A" over the list, and the Fight grid's column heads, "A → B" and "B → A", named as the figures are.
var acting := HudStyle.label("Acting:", HudStyle.BODY_SIZE, &"text_dim")
var forward_head := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var back_head := HudStyle.label("", HudStyle.SMALL_SIZE, &"text_dim")
var readout := RichTextLabel.new()
var socials := OptionButton.new()
var social_other := CheckBox.new()
var weapons := OptionButton.new()
var clips := OptionButton.new()
## The figure's own clips as the list last showed them (refresh_clips()).
var own_shown: Array[String] = []
## Under the Fight grid: a button for each of the chosen figure's own clips (refresh_own_row()), wrapping; empty
## and hidden for a figure with none. `own_row_shown` is what play_own() takes for each button, in their order.
var own_row := HFlowContainer.new()
var own_row_shown: Array[String] = []
var poses := OptionButton.new()
## The results shown in `found`: [label, name to spawn, the group's key] each.
var results: Array[Array] = []
## The ids shown in `figures` and `other`, in their order.
var figure_ids: Array[int] = []

func _init() -> void:
	HeldNodes.own(self)
	name = "DemoPanel"
	custom_minimum_size.x = WIDTH
	add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 8.0, true))

func build(owner_studio: DemoStudio) -> void:
	studio = owner_studio
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH - 28
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	column.add_child(HudStyle.label("Demo studio", HudStyle.TITLE_SIZE, &"title"))

	column.add_child(HudStyle.label("Put in the room", HudStyle.BODY_SIZE, &"text_dim"))
	for entry: String in GROUPS:
		group.add_item(entry)
	group.item_selected.connect(func(_index: int) -> void: refresh_found())
	column.add_child(group)
	filter.placeholder_text = "Filter"
	filter.text_changed.connect(func(_text: String) -> void: refresh_found())
	column.add_child(filter)
	found.custom_minimum_size.y = 150
	found.item_activated.connect(func(_index: int) -> void: spawn(false))
	column.add_child(found)
	var row := HBoxContainer.new()
	column.add_child(row)
	add_button(row, "Stand here", func() -> void: spawn(false))
	add_button(row, "Walk in", func() -> void: spawn(true))
	for entry: String in DemoActions.SIDES:
		side.add_item("from/to " + entry)
	side.select(3)
	row.add_child(side)
	var row2 := HBoxContainer.new()
	column.add_child(row2)
	add_button(row2, "Clear the room", func() -> void: studio.clear_room())
	proposed.text = "Proposed looks"
	proposed.button_pressed = true
	proposed.toggled.connect(func(on: bool) -> void: studio.set_proposed(on))
	row2.add_child(proposed)

	ellipsize(acting)
	column.add_child(acting)
	figures.custom_minimum_size.y = 90
	figures.item_selected.connect(func(_index: int) -> void: refresh_readout())
	column.add_child(figures)
	var other_row := HBoxContainer.new()
	column.add_child(other_row)
	other_row.add_child(HudStyle.label("Against:", HudStyle.SMALL_SIZE, &"text_dim"))
	other.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	other.item_selected.connect(func(_index: int) -> void: refresh_readout())
	other_row.add_child(other)
	readout.fit_content = true
	readout.bbcode_enabled = true
	readout.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	readout.custom_minimum_size.x = WIDTH - 32
	column.add_child(readout)

	var sections: Dictionary = {}
	for button: Array in DemoActions.BUTTONS:
		var section: String = str(button[0])
		if not sections.has(section):
			column.add_child(HudStyle.label(section, HudStyle.BODY_SIZE, &"text_dim"))
			if section == "Fight":
				column.add_child(fight_grid())
				column.add_child(own_row)
			var grid := GridContainer.new()
			grid.columns = 4
			column.add_child(grid)
			sections[section] = grid
		var action: String = str(button[2])
		var section_grid: GridContainer = sections[section]
		add_button(section_grid, str(button[1]), func() -> void: studio.perform(action))

	column.add_child(HudStyle.label("Weapon (Room.Chars' weapon)", HudStyle.BODY_SIZE, &"text_dim"))
	var weapon_row := HBoxContainer.new()
	column.add_child(weapon_row)
	for entry: String in DemoActions.weapon_names():
		weapons.add_item(entry)
	weapons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapon_row.add_child(weapons)
	add_button(weapon_row, "Wield", func() -> void: studio.perform_wield(weapons.get_item_text(weapons.selected)))
	add_button(weapon_row, "Unarm", func() -> void: studio.perform("unarm"))

	column.add_child(HudStyle.label("Socials", HudStyle.BODY_SIZE, &"text_dim"))
	for entry: Dictionary in studio.social_table():
		socials.add_item(str(entry.get("name", "")))
	column.add_child(socials)
	var social_row := HBoxContainer.new()
	column.add_child(social_row)
	social_other.text = "to the other"
	social_row.add_child(social_other)
	add_button(social_row, "Do", func() -> void:
		studio.perform_social(socials.get_item_text(socials.selected), social_other.button_pressed))

	column.add_child(HudStyle.label("Clips and poses (direct, no MUME message)", HudStyle.BODY_SIZE, &"text_dim"))
	var clip_row := HBoxContainer.new()
	column.add_child(clip_row)
	refresh_clips()
	clips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip_row.add_child(clips)
	add_button(clip_row, "Play", func() -> void:
		if clips.selected < 0:
			return
		var own: Variant = clips.get_item_metadata(clips.selected)
		if own is String:
			studio.play_own(str(own))
		else:
			studio.play_clip(clips.get_item_text(clips.selected)))
	var pose_row := HBoxContainer.new()
	column.add_child(pose_row)
	for entry: String in EntityView.POSES:
		poses.add_item(entry)
	poses.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pose_row.add_child(poses)
	add_button(pose_row, "Pose", func() -> void: studio.show_pose(poses.get_item_text(poses.selected)))
	for control: Control in [group, filter, found, side, proposed, figures, other, socials, social_other,
			weapons, clips, poses]:
		small(control)
	refresh_found()

## The Fight grid: the column heads, then a row per DemoActions.FIGHT_ROWS, the left button the one acting's
## action on the other, the right the same action the other way round (DemoActions.BY).
func fight_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	for head: Label in [forward_head, back_head]:
		ellipsize(head)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		grid.add_child(head)
	for row: Array in DemoActions.FIGHT_ROWS:
		var action: String = str(row[1])
		for suffix: String in ["", DemoActions.BY]:
			var button: Button = add_button(grid, str(row[0]), func() -> void: studio.perform(action + suffix))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return grid

## A label that keeps to its column, ending in "…" where a name is too long for it.
static func ellipsize(label: Label) -> void:
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

## A figure's name as the column heads say it: without MUME's article ("studio orc", "Broghha"), "?" for nobody.
static func short_name(name: String) -> String:
	if name.is_empty():
		return "?"
	for word: String in ["a ", "an ", "the "]:
		if name.to_lower().begins_with(word):
			return name.substr(word.length())
	return name

## The HUD's small type on a control and on its drop-down, where Godot's default is larger than the HUD's.
static func small(control: Control) -> void:
	control.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	if control is OptionButton:
		(control as OptionButton).get_popup().add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	if not control is LineEdit:
		HudStyle.keep_keys_away(control)

func add_button(parent: Control, label: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func typing() -> bool:
	return filter.has_focus()

func side_chosen() -> String:
	return DemoActions.SIDES[maxi(side.selected, 0)]

func refresh_found() -> void:
	results = studio.candidates(group.selected, filter.text.strip_edges().to_lower())
	found.clear()
	for entry: Array in results:
		found.add_item(str(entry[0]))
	if found.item_count > 0:
		found.select(0)

func spawn(walking: bool) -> void:
	var picked: PackedInt32Array = found.get_selected_items()
	if picked.is_empty():
		return
	var entry: Array = results[picked[0]]
	studio.spawn(entry, walking, side_chosen())

## The figures in the room, keeping the one selected where it still is.
func refresh_figures(entries: Array[Array]) -> void:
	var kept: int = selected_id()
	var kept_other: int = other_id()
	figures.clear()
	other.clear()
	figure_ids.clear()
	for entry: Array in entries:
		figure_ids.append(TypedRead.int_val(entry[0]))
		figures.add_item(str(entry[1]))
		other.add_item(str(entry[1]))
	var at: int = figure_ids.find(kept)
	if at < 0 and not figure_ids.is_empty(): at = figure_ids.size() - 1
	if at >= 0: figures.select(at)
	var other_at: int = figure_ids.find(kept_other)
	if other_at < 0 or other_at == at: other_at = 0 if figure_ids.size() < 2 or at != 0 else 1
	if not figure_ids.is_empty(): other.select(other_at)
	refresh_readout()

func selected_id() -> int:
	var picked: PackedInt32Array = figures.get_selected_items()
	return figure_ids[picked[0]] if not picked.is_empty() and picked[0] < figure_ids.size() else -1

func other_id() -> int:
	return figure_ids[other.selected] if other.selected >= 0 and other.selected < figure_ids.size() else -1

## The clips list: first what the figure chosen has of its own (DemoStudio.own_clips(): a super mob's own attacks
## and other clips, each with what play_own() takes as the item's metadata), then the list every body shares. Made
## again when another figure is chosen or one gets another body; the entry chosen is kept where it is still there.
## The same clips get a button each under the Fight grid (refresh_own_row()).
func refresh_clips() -> void:
	var own: Array[Array] = []
	if studio != null and studio.app != null and studio.app.occupants != null:
		own = studio.own_clips(selected_id())
	var labels: Array[String] = []
	for entry: Array in own:
		labels.append(str(entry[0]))
	refresh_own_row(own)
	if labels == own_shown and clips.item_count > 0:
		return
	own_shown = labels
	var kept: String = clips.get_item_text(clips.selected) if clips.selected >= 0 else ""
	clips.clear()
	for entry: Array in own:
		clips.add_item(str(entry[0]))
		clips.set_item_metadata(clips.item_count - 1, str(entry[1]))
	if not own.is_empty():
		clips.add_separator()
	for entry: Array in EntityView.ACTION_CLIPS:
		clips.add_item(str(entry[0]))
	for entry: String in EntityView.PROCEDURAL:
		clips.add_item(entry)
	for index: int in clips.item_count:
		if clips.get_item_text(index) == kept and not clips.is_item_separator(index):
			clips.select(index)
			return
	clips.select(0)

## The row of buttons under the Fight grid: one for each of `own` (DemoStudio.own_clips() of the figure chosen),
## labelled as the clips list labels it and playing it as the list's Play does (DemoStudio.play_own()). Made again
## when the figure chosen, or its body, has other clips; hidden where it has none.
func refresh_own_row(own: Array[Array]) -> void:
	var wanted: Array[String] = []
	for entry: Array in own:
		wanted.append("%s|%s" % [entry[1], entry[0]])
	own_row.visible = not own.is_empty()
	if wanted == own_row_shown:
		return
	own_row_shown = wanted
	for child: Node in own_row.get_children():
		own_row.remove_child(child)
		child.queue_free()
	for entry: Array in own:
		var what: String = str(entry[1])
		add_button(own_row, str(entry[0]), func() -> void: studio.play_own(what))

func refresh_readout() -> void:
	refresh_clips()
	readout.text = studio.describe(selected_id())
	var a: String = studio.name_of(selected_id())
	var b: String = studio.name_of(other_id()) if other_id() != selected_id() else ""
	acting.text = "Acting: " + (a if not a.is_empty() else "(choose one)")
	forward_head.text = "%s → %s" % [short_name(a), short_name(b)]
	back_head.text = "%s → %s" % [short_name(b), short_name(a)]
