class_name InfoBar
extends PanelContainer

# The room, top left (docs/specs/hud-v1.md §4; the mockup archive: captures/hud-v1-2026-10-10/play-small-group.png (git tag docs-archive-2026-10-21)): a
# compact, left-aligned MUME-like flow of text in the transcript's monospace type, on a ground that is strongest at
# the upper left and fades out to the right and down (HudFade), no box and no edge:
#
#   Courtyard  ⌂ ☀   #3769 [copy] [details]   the name, and small symbols for what kind of place it is (city, lit,
#                                              sun), then the map's room number and, at the line's right end, the
#                                              copy icon (the number to the clipboard) and the details icon
#                                              (FEAT.27; the user, 2026-10-13: the number and the copy icon belong
#                                              to the right side of the room name, and the details icon is no
#                                              longer alone out there)
#   A big orc is here, fighting YOU!     who is here, a row each, MUME's own sentence where it gave one, the name in
#   Elda the ranger is standing here.    its side's colour (RoomList); then what lies here, the same way
#   A small leather bag lies here.
#   Exits: north, east, [south]          the ways out as MUME writes them: a door in brackets while shut, in
#   n: barndoor                          parentheses while open; under it the doors' names the map knows
#   Trade Practise                       the place's verbs (a shopkeeper's Trade, a guildmaster's Practise)
#
# Details is an icon at the right end of the name's line (FEAT.26; the user, 2026-10-13: "The button must be the last
# button to the right of the room name ... not get overwritten by very long room names"): the name gives way before
# it as it does before the symbols and the number. It asks for the room details window (details_requested), which
# the HUD keeps beside the card (RoomDetailsWindow).
#
# The description is a tooltip on the name (the user, 2026-10-10: "Description should be a tooltip"), and stands in the
# flow under the name while View › Room description is ticked: MUME's line breaks joined into paragraphs and wrapped
# to the card, all of it, the card growing down to the log's top to hold it (FIX.625). Details opens a window with the
# description, what kind of place it is in words, and, with the Developer menu on, what only a developer reads: MUME's
# own room number, where the room stands (Type, X, Y, Z, In, Space) and the raw flags of the ways out. Nothing of
# that stands on the card itself (the user, 2026-10-10: "Shows a lot of info, i think not in developer mode?").
#
# A secret door (the map's "hidden" exit flag) is not on the exits line while it is shut: MUME does not write it
# there either (§4: "Write the exits in the standard textual MUME form provided by the source"). Its name, where the
# map knows one, is on the doors' line, which lists secret doors only (FEAT.27, 2026-10-15); no Secret heading.
# Open, it is written like any open door.
#
# The card is as tall as what it holds (wanted_height()), from its first line down; the HUD grows it downward to the
# log's top at most while Autoresize is on (Hud.layout(), §4 "Autoresize"), and the lists scroll past that.
#
# A row of the lists under the pointer lights and a click on it is said (row_clicked): the explorer picks the figure
# as a click on it in the scene does and opens its card, or a thing's (ThingCard), and the picked figure's row stays
# marked. A row too long for the card wraps onto further lines (RoomList.wrap) and is as tall as its lines, so a
# click lands on the row it is in.

## Emitted when the description is shown in the flow or taken out of it, so the choice can be kept.
signal description_toggled(shown: bool)
## Emitted when Autoresize is switched in the Details window, so the profile can keep it.
signal autoresize_toggled(on: bool)
## A left click on a row of the lists: `kind` PERSON with the figure's Room.Chars id as `key`, or THING with the
## object's index in the room's contents (the first one's, for a merged row).
signal row_clicked(kind: StringName, key: Variant)
## Any button pressed on a row of the lists (RoomList.row_pressed, FIX.239).
signal row_pressed(kind: StringName, key: Variant, press: InputEventMouseButton)
## A press on a place's verb: the keeper's role whose window it opens ("shopkeeper", "guildmaster").
signal place_verb_pressed(role: String)
## A press on the Details icon: the room details window is asked for, or put away when it is open (FEAT.26).
signal details_requested

## How long a passing message stays, in seconds, before it fades.
const NOTICE_SECONDS: float = 4.0
## The gap between the room's name and its symbols, and between the controls under the exits, in pixels.
const ID_GAP: float = 8.0
const COPY_GAP: float = 4.0
## What stands between two lines of the card, in pixels.
const LINE_GAP: int = 1
## The rows' kinds, as row_clicked names them.
const PERSON: StringName = &"person"
const THING: StringName = &"thing"
## The sides a figure's name is coloured by: hostile warm, a keeper the title's gold, a friend the status line's
## green for "on", anyone else the plain text.
const HOSTILE: String = "hostile"
const KEEPER: String = "keeper"
const FRIEND: String = "friend"
const NEUTRAL: String = "neutral"
## The palette's token of each side (FIX.453: a friend is `good`, as the status line's "on").
const SIDE_TOKENS: Dictionary[String, StringName] = {HOSTILE: &"warning", KEEPER: &"title", FRIEND: &"good", NEUTRAL: &"text"}
## A state after a name, and what is known of a container: dim. Only "fighting you" has the danger colour.
static func state_colour_of() -> Color:
	return HudStyle.ink(null, &"text_dim")

static func thing_state_colour() -> Color:
	return Color(HudStyle.ink(null, &"text_dim"), 0.8)
## What the lists say where no one can be seen: the body is in another room, or its room is too dark to see.
const NOT_OBSERVED: String = "Nothing observed here: your body is elsewhere."
const TOO_DARK: String = "Too dark to see who is here."
## FriendRules' reasons for a verdict of neither friend nor "do not anger" that make a figure hostile.
const HOSTILE_REASONS: PackedStringArray = ["fighting you", "other side", "enemy"]
## FriendRules' reasons for a friend who is the player's own: the group, a follower, the own mount, a mark by hand.
## A friend for any other reason ("your side": the townsfolk, an allied player) is drawn plain.
const FRIEND_REASONS: PackedStringArray = ["group", "follower", "your mount", "marked"]
## The words of show_flags() that have a symbol beside the name (§4: "City/lit/outside use optional inline symbols");
## the rest are in the Details window only.
const SYMBOLS: Dictionary[String, String] = {"City": "⌂", "lit": "☼", "dark": "◐", "sunlit": "☀", "no sun": "☾"}
## The type of the room's flow: the transcript's monospace. HUD v1 round 4 (the user, 2026-10-11: "Improve fonts
## handling in the room info dialog. Room name and exits should stand out a bit."): the name two sizes up and bold
## (the face's Bold cut), the exits line a size up in the title colour, the prose (who is here) as it was, and the doors' line
## and the number, Copy and Details quieter: smaller and dim.
## FEAT.26 (the user, 2026-10-13: "room content get -1 reduction of font"): everything under the name one size
## smaller than round 4 had it -- the description and the lists 11 → 10, the exits 13 → 12, the doors 11 → 10 --
## and the name as it was.
const PROSE_SIZE: int = HudStyle.TINY_SIZE
const NAME_SIZE: int = HudStyle.TITLE_SIZE
const EXITS_SIZE: int = HudStyle.BODY_SIZE
const DOORS_SIZE: int = HudStyle.TINY_SIZE
## How many monospace characters of the room's prose the card fits at its default width (FEAT.27): the width is
## measured for them, and the room text is not wrapped while the card is that wide.
const PROSE_CHARS: int = 80

var title := HudStyle.help_label("", NAME_SIZE, &"title")
## The symbols right after the name ("⌂ ☀"), their words on hover.
var flags := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
## The name and its symbols on one line, placed by _place_name_line(): the name gives way before the symbols.
var name_line := Control.new()
## The flow's column: the name, the description, the lists, the exits, the controls.
var column := VBoxContainer.new()
## Where the player's frame overlaps the panel, in the panel's own coordinates (HUD v1 round 4; the user, 2026-10-11:
## "Overlap the room info"): the flow's lines that start inside its height stop short of it, so the name, the people
## and the exits read beside the portrait, never under it (set_cover(), _process()). Empty while nothing overlaps.
var cover := Rect2()
## On the name's line, before its icons: the map's room number ("#3769"), with the copy icon after it (FEAT.27; it
## stood under the exits before).
var room_id_label := HudStyle.label("", HudStyle.TINY_SIZE, Color(HudStyle.ink(null, &"text_dim"), 0.7))
## A press puts the map's number, digits only ("99114"), on the clipboard and says so in the notice (the user,
## 2026-10-07: the number is read off the card and typed). An icon since FEAT.27, where it was the word "Copy".
var copy_id := Button.new()
## At the right end of the name's line, always there: the room details window (FEAT.26).
var details_button := Button.new()
## The Details icon's side, in pixels.
const DETAILS_ICON: float = 16.0
## How far the room-name icons' hit areas reach past their pictures on each side (HudStyle.pad_to_hit(), FIX.452).
var icon_pad := Vector2.ZERO
const DETAILS_ICON_PATH: String = "res://assets/ui/icons/room_details.svg"
## The copy icon's side, in pixels, and its artwork (FEAT.27).
const COPY_ICON: float = 16.0
const COPY_ICON_PATH: String = "res://assets/ui/icons/copy.svg"
## Left of Details: a mark for how the room's place is drawn, shown for an instance or a miniature only (the user,
## 2026-10-18: "Add instance and miniature icons to the room info, left from details button icon"); its kind on hover.
var place_mark := TextureRect.new()
const PLACE_MARK_PATHS: Dictionary = {
	"Instance": "res://assets/ui/icons/instance.svg",
	"Miniature": "res://assets/ui/icons/miniature.svg",
	# A legend's home (the space display "legendhome", GeometryOps.DRAWN_AS): a small door under a star.
	"Legend home": "res://assets/ui/icons/legend_home.svg",
}
const PLACE_MARK_TIPS: Dictionary = {"Instance": "In an instance", "Miniature": "In a miniature", "Legend home": "In a legend's home"}
var controls := HBoxContainer.new()
## The place's verbs, after Details: one small button per role, in SubjectVerbs.ROLE_WINDOWS' words.
var place_verbs := HBoxContainer.new()
var _place_roles: Array[String] = []
## The room's own words, in the flow under the name while View › Room description is ticked.
var description := RichTextLabel.new()
## Who is here, one row per figure; what is lying about, under them.
var people_list := RoomList.new()
var things_list := RoomList.new()
var exits := RichTextLabel.new()
## Under the exits, the doors' names: "n: barndoor, e: gate".
var doors := RichTextLabel.new()
var notes_lines := RoomNotesLines.new()  # under the doors, for a developer or in free travel (RoomNotesLines)
## What else is out of the ordinary about the ways out, flag by flag, "Flags: climb:n,e": in the room details
## window's own dossier where no fuller one is given (basic_dossier()), for a developer.
var exit_flags := RichTextLabel.new()
var notice := HudStyle.text("", HudStyle.SMALL_SIZE, &"warning")
## The room details window (§4: "A small details button opens a larger room-information window"; FEAT.26): beside
## the card, the room's dossier -- `dossier_source`'s, else basic_dossier() -- and the description and Autoresize
## switches.
var details := RoomDetailsWindow.new()
## Details and its grips have their own foreground canvas; sibling HUD windows cannot draw over them.
var details_layer := CanvasLayer.new()
## What gives the dossier of the room the card shows (RoomDossier.build() for it); none, and the window shows what the
## card itself knows (basic_dossier()).
var dossier_source: Callable = Callable()
## In the Details window: whether the description stands in the room's flow (View › Room description too).
var toggle := CheckBox.new()
## In the Details window: whether the card grows downward with what it holds (§4 "Autoresize", per profile).
var autoresize_box := CheckBox.new()
## Where the room stands, in the Details window while the Developer menu is on: how its place is drawn -- in the
## world, in a miniature, in an instance entered through a model, or hidden -- and its X, Y and Z as MMapper has them,
## with Indemma's own after an arrow where a hand, a rule or a space's layout put it elsewhere
## (docs/current/editor-and-map-edits.md, "Rooms and Spaces with the pointer"), and in a space, its name and the names of those it is nested in.
var place_column := VBoxContainer.new()
var place_labels: Array[Label] = []
## Whether the Developer menu is on: MUME's number, the place column and the exits' raw flags are in Details.
var developer: bool = false
## Whether the HUD grows the card downward with what it holds (Hud.layout()).
var autoresize: bool = true
## Which figure is the picked target, as its Room.Chars id (-1 for nobody), asked every frame so that a pick made
## in the scene or by Tab marks the row too. The explorer sets it; without it nothing is marked.
var selection: Callable = Callable()

var _notice_left: float = 0.0
## Whether the open details window is to be written again on the next frame (write_details()).
var _details_due: bool = false
## Whether the card is at least as wide as the 80 characters of prose it fits by default (FEAT.27): the lists wrap
## only where it is not (the description always wraps, FIX.625).
var _prose_wide: bool = true
## One more pass of _update_prose_wrap() is due after a resize, once the column's lines have their new widths.
var _prose_settling: bool = false
## The description's words as they were given, whole: the name's tooltip and the details window's.
var _description_words: String = ""
var _map_id: String = ""
var _server_id: String = ""
var _flag_words: PackedStringArray = []

func _init() -> void:
	name = "InfoBar"
	add_theme_stylebox_override("panel", HudStyle.margins(10.0)) # on the HUD's corner ground under it (HudCorners)
	clip_contents = true
	# The ground, its margins and the column take no pointer, and nor does the description, which cannot be selected:
	# a press on the card's free space goes on to the world behind it, as on the open view (the user, 2026-10-16).
	# The name (its tooltip), the exits, the buttons and the lists' rows (RoomList._has_point()) keep theirs.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mono: Font = HudStyle.monospace()
	var bold_mono: Font = HudStyle.monospace(true)
	column.add_theme_constant_override("separation", LINE_GAP)
	add_child(column)
	# The name and its symbols.
	for label: Label in [title, flags]:
		label.add_theme_font_override("font", bold_mono if label == title else mono)
		HudStyle.shadowed(label)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	# The description is the name's tooltip.
	title.mouse_filter = Control.MOUSE_FILTER_PASS
	flags.mouse_filter = Control.MOUSE_FILTER_PASS
	name_line.clip_contents = true
	name_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_line.add_child(title)
	name_line.add_child(flags)
	# The Details icon, at the line's right end.
	HudStyle.bare_button(details_button, "", HudStyle.TINY_SIZE)
	details_button.name = "RoomDetails"
	details_button.tooltip_text = "Room details"
	details_button.icon = load(DETAILS_ICON_PATH) if ResourceLoader.exists(DETAILS_ICON_PATH) else null
	if details_button.icon == null:
		details_button.text = "…"
	details_button.expand_icon = true
	details_button.add_theme_color_override("icon_normal_color", HudStyle.fade(0.6))
	details_button.add_theme_color_override("icon_hover_color", HudStyle.fade(1.0))
	details_button.add_theme_color_override("icon_pressed_color", HudStyle.fade(1.0))
	details_button.focus_mode = Control.FOCUS_NONE
	# Drawn DETAILS_ICON large in a HudStyle.HIT target (FIX.452).
	icon_pad = HudStyle.pad_to_hit(details_button, Vector2(DETAILS_ICON, DETAILS_ICON))
	details_button.pressed.connect(func() -> void: details_requested.emit())
	name_line.add_child(details_button)
	# The room's number and the copy icon, on the name's line before Details (FEAT.27).
	room_id_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.follow(room_id_label, [&"font_color"], func(c: Control) -> Color: return Color(HudStyle.ink(c, &"text_dim"), 0.7))
	room_id_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	HudStyle.shadowed(room_id_label)
	name_line.add_child(room_id_label)
	HudStyle.bare_button(copy_id, "", HudStyle.TINY_SIZE)
	copy_id.icon = load(COPY_ICON_PATH) if ResourceLoader.exists(COPY_ICON_PATH) else null
	if copy_id.icon == null:
		# The artwork is missing: the word it had before stands in for it.
		copy_id.text = "Copy"
	copy_id.expand_icon = true
	copy_id.add_theme_color_override("icon_normal_color", HudStyle.fade(0.6))
	copy_id.add_theme_color_override("icon_hover_color", HudStyle.fade(1.0))
	copy_id.add_theme_color_override("icon_pressed_color", HudStyle.fade(1.0))
	copy_id.tooltip_text = "Copy the map room number"
	copy_id.name = "CopyRoomId"
	if copy_id.icon != null:
		HudStyle.pad_to_hit(copy_id, Vector2(COPY_ICON, COPY_ICON))
	copy_id.pressed.connect(copy_room_id)
	name_line.add_child(copy_id)
	# The place mark, between the copy icon and Details.
	place_mark.name = "PlaceMark"
	place_mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	place_mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	place_mark.modulate = HudStyle.fade(0.6)
	place_mark.mouse_filter = Control.MOUSE_FILTER_PASS
	place_mark.visible = false
	name_line.add_child(place_mark)
	name_line.resized.connect(_place_name_line)
	column.add_child(name_line)
	# The description, in the flow while asked for.
	description.bbcode_enabled = false
	description.fit_content = true
	description.scroll_active = false
	description.selection_enabled = false
	description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_override("normal_font", mono)
	description.add_theme_font_size_override("normal_font_size", PROSE_SIZE)
	HudStyle.follow(description, [&"default_color"], func(c: Control) -> Color: return HudStyle.ink(c, &"text_dim"))
	HudStyle.shadowed(description)
	HudStyle.keep_keys_away(description)
	description.visible = false
	column.add_child(description)
	# Who is here and what lies here, a row each; they scroll rather than push the exits away.
	people_list.name = "People"
	things_list.name = "Things"
	for list: RoomList in [people_list, things_list]:
		list.prose_font = mono
		list.font_size = PROSE_SIZE
		# Wrap follows the card's width (FEAT.27, _update_prose_wrap()): off while 80 characters of prose fit.
		list.wrap = false
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		list.visible = false
		list.row_clicked.connect(func(kind: StringName, key: Variant) -> void: row_clicked.emit(kind, key))
		list.row_pressed.connect(func(kind: StringName, key: Variant, press: InputEventMouseButton) -> void: row_pressed.emit(kind, key, press))
		column.add_child(list)
	# The ways out, the doors' names, a passing notice.
	for line: RichTextLabel in [exits, doors, notes_lines.drawn, notes_lines.missing, notes_lines.read]:
		line.bbcode_enabled = true
		line.fit_content = true
		line.scroll_active = false
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.selection_enabled = false
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		line.add_theme_font_override("normal_font", mono)
		line.add_theme_font_size_override("normal_font_size", EXITS_SIZE if line == exits else DOORS_SIZE)
		if line == exits:
			HudStyle.follow(line, [&"default_color"], func(c: Control) -> Color: return HudStyle.ink(c, &"title"))
		else:
			HudStyle.follow(line, [&"default_color"], func(c: Control) -> Color: return Color(HudStyle.ink(c, &"text_dim"), 0.85))
		HudStyle.shadowed(line)
		HudStyle.keep_keys_away(line)
		column.add_child(line)
	doors.visible = false
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.max_lines_visible = 1
	notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	notice.visible = false
	HudStyle.shadowed(notice)
	column.add_child(notice)
	# Under the exits: the place's verbs (the number and the copy icon stand on the name's line, FEAT.27).
	controls.name = "RoomControls"
	controls.add_theme_constant_override("separation", int(ID_GAP))
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place_verbs.name = "PlaceVerbs"
	place_verbs.add_theme_constant_override("separation", 2)
	place_verbs.visible = false
	controls.add_child(place_verbs)
	room_id_label.visible = false
	copy_id.visible = false
	column.add_child(controls)
	_build_details()
	set_description_shown(false)

## The details window's footer (its two switches), and the lines the card keeps for basic_dossier(): the exits' raw
## flags and the developer's place column, never shown themselves.
func _build_details() -> void:
	var box: VBoxContainer = details.footer
	exit_flags.bbcode_enabled = true
	exit_flags.fit_content = true
	exit_flags.scroll_active = false
	exit_flags.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	exit_flags.add_theme_font_size_override("normal_font_size", HudStyle.SMALL_SIZE)
	HudStyle.follow(exit_flags, [&"default_color"], func(c: Control) -> Color: return HudStyle.ink(c, &"text_dim"))
	exit_flags.visible = false
	place_column.add_theme_constant_override("separation", 0)
	place_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for index: int in range(6):
		var line := HudStyle.label("", HudStyle.TINY_SIZE, Color(HudStyle.ink(null, &"text_dim"), 0.85))
		HudStyle.follow(line, [&"font_color"], func(c: Control) -> Color: return Color(HudStyle.ink(c, &"text_dim"), 0.85))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		place_column.add_child(line)
		place_labels.append(line)
	place_column.visible = false
	toggle.text = "Description in the room"
	toggle.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	toggle.toggled.connect(func(on: bool) -> void:
		set_description_shown(on)
		description_toggled.emit(on))
	HudStyle.keep_keys_away(toggle)
	box.add_child(toggle)
	autoresize_box.text = "Autoresize: grow downward with what the room holds"
	autoresize_box.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	autoresize_box.button_pressed = autoresize
	autoresize_box.toggled.connect(func(on: bool) -> void:
		set_autoresize(on)
		autoresize_toggled.emit(on))
	HudStyle.keep_keys_away(autoresize_box)
	box.add_child(autoresize_box)
	# A separate canvas also clears the minimap, later popups and the room/log resize grips (FIX.149).
	details_layer.name = "RoomDetailsLayer"
	details_layer.layer = RoomDetailsWindow.FOREGROUND_LAYER
	add_child(details_layer)
	details_layer.add_child(details)
	details_requested.connect(toggle_details)
	set_notify_transform(true)

## Shows the room's own words in the flow under its name, or takes them out. Out to begin with.
func set_description_shown(on: bool) -> void:
	description.visible = on and not _description_words.is_empty()
	_refresh_description()
	toggle.set_pressed_no_signal(on)
	_shown_description = on

var _shown_description: bool = false

func description_shown() -> bool:
	return _shown_description

## Autoresize on or off (kept in the profile, Hud.layout() reads it).
func set_autoresize(on: bool) -> void:
	autoresize = on
	autoresize_box.set_pressed_no_signal(on)
	update_minimum_size()

## The Details icon's press: the window opens beside the card, or goes when it is open.
func toggle_details() -> void:
	if details.visible:
		details.dismiss()
	else:
		open_details()

## The details window, beside the card; it says nothing to the game.
func open_details() -> void:
	details.visible = true
	write_details(true)
	if is_inside_tree():
		details.open_beside(get_global_rect())

## Keeps the open window beside the card when the card moves or is resized (Hud.layout()).
func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		details_layer.visible = is_visible_in_tree()
	if what == NOTIFICATION_RESIZED:
		# The column's lines take their new widths after the card's own, so the prose pass runs again next frame.
		_prose_settling = true
		_update_prose_wrap()
	if what == NOTIFICATION_PREDELETE:
		# The lines kept for basic_dossier() stand in no tree: they go with the card.
		for kept: Node in [place_column, exit_flags]:
			if is_instance_valid(kept) and kept.get_parent() == null:
				kept.free()
		return
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_TRANSFORM_CHANGED:
		if details.visible and is_inside_tree():
			details.place_beside(get_global_rect())

## What the details window says: `dossier_source`'s dossier for the room, else basic_dossier(); a pinned window keeps
## its room unless `force`. Nothing is built while the window is shut, and a room's several updates (its name, its
## flags, its exits) build it once, on the next frame.
func write_details(force: bool = false) -> void:
	if not force:
		_details_due = details.visible
		return
	_details_due = false
	var shown: Dictionary = {}
	if dossier_source.is_valid():
		var given: Variant = dossier_source.call()
		if given is Dictionary and not (given as Dictionary).is_empty():
			shown = given
	if shown.is_empty():
		shown = basic_dossier()
	details.set_developer(developer)
	details.show_dossier(shown, force and not details.pinned)

## What the card itself knows of the room, as a dossier (RoomDossier's shape): its name, its words, the kind of place,
## and for a developer the map's and MUME's numbers, where it stands and the exits' raw flags.
func basic_dossier() -> Dictionary:
	var general: Array = [{"label": "Name", "value": title.text}]
	if not _flag_words.is_empty():
		general.append({"label": "Kind", "value": " · ".join(_flag_words)})
	if not _description_words.is_empty():
		general.append({"label": "Description", "value": _description_words})
	var exits_rows: Array = [{"label": "Exits", "value": exits.get_parsed_text().trim_prefix("Exits: ")}]
	if doors.visible:
		exits_rows.append({"label": "Doors", "value": doors.get_parsed_text()})
	var developer_rows: Array = []
	if not _map_id.is_empty():
		developer_rows.append({"label": "Number", "value": "#" + _map_id + ("" if _server_id.is_empty() else " · mume " + _server_id)})
	for line: Label in place_labels:
		if not line.text.is_empty():
			var at: int = line.text.find("  ")
			developer_rows.append({"label": line.text.left(at) if at > 0 else "", "value": line.text.substr(at + 2) if at > 0 else line.text})
	if not exit_flags.text.is_empty():
		developer_rows.append({"label": "Exit flags", "value": exit_flags.get_parsed_text().trim_prefix("Flags: ")})
	return {"name": title.text, "key": _map_id, "sections": [{"title": "Room", "developer": false, "rows": general},
		{"title": "Exits", "developer": false, "rows": exits_rows},
		{"title": "Where", "developer": true, "rows": developer_rows}]}

## The place's verbs for `roles` ("shopkeeper": Trade, "guildmaster": Practise; others have none here), made again
## only when they change; none hides them.
func show_place_verbs(roles: Array[String]) -> void:
	var wanted: Array[String] = []
	for role: String in roles:
		if SubjectVerbs.ROLE_WINDOWS.has(role) and role not in wanted:
			wanted.append(role)
	if wanted == _place_roles:
		return
	_place_roles = wanted
	for child: Node in place_verbs.get_children():
		place_verbs.remove_child(child)
		child.queue_free()
	for role: String in wanted:
		var button := Button.new()
		HudStyle.bare_button(button, str(SubjectVerbs.ROLE_WINDOWS[role][1]), HudStyle.TINY_SIZE)
		HudStyle.tint(button, &"title")
		button.name = "Place" + str(SubjectVerbs.ROLE_WINDOWS[role][1])
		button.pressed.connect(func() -> void: place_verb_pressed.emit(role))
		place_verbs.add_child(button)
	place_verbs.visible = not wanted.is_empty()

## The place's verbs as they read ("Trade", "Practise"), for comparing.
func place_verbs_read() -> PackedStringArray:
	var words: PackedStringArray = []
	for child: Node in place_verbs.get_children():
		if child is Button and not child.is_queued_for_deletion():
			words.append((child as Button).text)
	return words

## The Developer menu went on or off: with it on, the Details window has MUME's number, the place column and the
## exits' raw flags. The card itself is the same either way.
func set_developer(on: bool) -> void:
	developer = on
	place_column.visible = on
	exit_flags.visible = on and not exit_flags.text.is_empty()
	notes_lines.refresh(on)
	details.set_developer(on)
	write_details()

## Names the room and keeps its words: the name's tooltip, the flow's description while it is asked for, the
## Details window. `map_id` is the number beside the name; `server_id` MUME's, for a developer's Details.
func show_room(room_name: String, text: String, map_id: String = "", server_id: String = "") -> void:
	if room_name != title.text or map_id != _map_id:
		# Another room: its lists start at their top.
		people_list.scroll_to(0.0)
		things_list.scroll_to(0.0)
	title.text = room_name
	_map_id = map_id
	_server_id = server_id
	_description_words = text.strip_edges()
	title.tooltip_text = _description_words if not _description_words.is_empty() else room_name
	description.visible = _shown_description and not _description_words.is_empty()
	# The flow's text follows the room at once; it was cut only on a toggle or a resize, so it lagged one room.
	_refresh_description()
	room_id_label.text = "" if map_id.is_empty() else "#" + map_id
	room_id_label.visible = not map_id.is_empty()
	copy_id.visible = not map_id.is_empty()
	_place_name_line()
	write_details()

## What the Copy button puts on the clipboard: the map's number as plain digits, no "#"; "" where the room has none.
func room_id_copied() -> String:
	return _map_id

## The Copy button's press: the map's number to the clipboard, where the display has one (a headless run has
## not), and a passing notice that says which number went. False where there is no number to copy.
func copy_room_id() -> bool:
	var number: String = room_id_copied()
	if number.is_empty():
		return false
	if ConsolePanel.has_clipboard():
		DisplayServer.clipboard_set(number)
	show_notice("Copied room number " + number)
	return true

## Lays the name's line out (FEAT.27): the name and its symbols at the left, then, right after them, the map's room
## number, the copy icon and the Details icon, in that order (`Kizdin Crafts [light] [terrain] #1 [copy] [details]`;
## the user, 2026-10-15: they follow the name, they are not pushed to the line's right end). Where the line is too
## short for all of it, the name is cut short; its symbols, the number and the two icons always stay.
## The name's line laid out by hand (RoomNameLine.place()).
func _place_name_line() -> void:
	RoomNameLine.place(self)

## Where the room stands: `kind` how its place is drawn (World, Miniature, Instance, Hidden), `mmapper`
## its cell on MMapper's map, `ours` its cell in Indemma's frame, shown after an arrow where it differs. Kept
## whether or not the Developer menu shows it (in the Details window).
func show_place(kind: String, mmapper: Vector3i, ours: Vector3i, inside: String = "", space: String = "") -> void:
	place_labels[0].text = "Type  " + kind
	var mark_path: String = str(PLACE_MARK_PATHS.get(kind, ""))
	place_mark.texture = load(mark_path) if not mark_path.is_empty() and ResourceLoader.exists(mark_path) else null
	if place_mark.visible != (place_mark.texture != null):
		place_mark.visible = place_mark.texture != null
		_place_name_line()
	place_mark.tooltip_text = str(PLACE_MARK_TIPS.get(kind, ""))
	for axis: int in range(3):
		var text: String = "%s  %d" % ["XYZ"[axis], mmapper[axis]]
		if ours[axis] != mmapper[axis]:
			text += " → %d" % ours[axis]
		place_labels[axis + 1].text = text
	# The space's name, kept short.
	var shown: String = inside if inside.length() <= PLACE_NAME_CHARS else inside.left(PLACE_NAME_CHARS - 1) + "…"
	place_labels[4].text = "In  " + shown if not inside.is_empty() else ""
	place_labels[4].visible = not inside.is_empty()
	# The space itself, for the developer (FIX.72): id, drawn as, hand or rule, storey.
	place_labels[5].text = "Space  " + space if not space.is_empty() else ""
	place_labels[5].visible = not space.is_empty()
	place_column.visible = developer

## How long a space's name in the place column may be before it is cut short.
const PLACE_NAME_CHARS: int = 28

## The column's lines as they read, for the tests; "" while the Developer menu is off and the column with it.
func place_text() -> String:
	if not place_column.visible:
		return ""
	var parts: PackedStringArray = []
	for line: Label in place_labels:
		parts.append(line.text)
	return " | ".join(parts)

## What kind of place the room is, as short words: its terrain, whether it is dark, whether the sun reaches it, and
## whatever else about it is out of the ordinary. Beside the name as symbols, where a word has one (SYMBOLS), the words
## on hover; all of them in the Details window.
func show_flags(words: PackedStringArray) -> void:
	_flag_words = words
	var marks: PackedStringArray = []
	for word: String in words:
		if SYMBOLS.has(word):
			marks.append(SYMBOLS[word])
	flags.text = " ".join(marks)
	flags.tooltip_text = " · ".join(words)
	_place_name_line()

## The words show_flags() was given, for the tests and the Details window.
func flag_words() -> PackedStringArray:
	return _flag_words

## How tall the card wants to be to hold all it has: its least height (the name, the description, the exits, the
## doors, the notice, the controls) and every row of its lists. The HUD grows it to this, downward, while Autoresize
## is on (Hud.layout()).
## The part of the panel the player's frame covers, in the panel's coordinates; Rect2() for none.
func set_cover(rect: Rect2) -> void:
	if rect == cover:
		return
	cover = rect
	wrap_cover()

## The column's lines that start inside the cover's height take the width left of it; the rest the whole width. A
## line's height follows its width, so this runs again after a layout until nothing changes.
func wrap_cover() -> void:
	var inside: float = maxf(cover.position.x - column.position.x, 40.0)
	for child: Node in column.get_children():
		var line := child as Control
		if line == null:
			continue
		var narrow: bool = cover.has_area() and line.visible and line.position.y + column.position.y < cover.end.y
		var width: float = inside if narrow else 0.0
		if not is_equal_approx(line.custom_minimum_size.x, width) or (line.size_flags_horizontal == Control.SIZE_SHRINK_BEGIN) != narrow:
			line.custom_minimum_size.x = width
			line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if narrow else Control.SIZE_FILL
			if line is RoomList:
				line.size_flags_horizontal = (Control.SIZE_SHRINK_BEGIN if narrow else Control.SIZE_EXPAND_FILL)

## The card's default width (FEAT.27): PROSE_CHARS characters of the prose in the content's own type, the lists'
## edge padding and their scroll mark, and the card's ground margins -- measured with the actual font, so that a
## line of 80 monospace characters stands whole. The HUD asks for it when the width has not been set by hand.
func prose_card_width() -> float:
	var font: Font = HudStyle.monospace()
	var words: float = font.get_string_size("0".repeat(PROSE_CHARS), HORIZONTAL_ALIGNMENT_LEFT, -1.0, PROSE_SIZE).x
	var panel: StyleBox = get_theme_stylebox("panel")
	var margins: float = panel.get_content_margin(SIDE_LEFT) + panel.get_content_margin(SIDE_RIGHT) if panel != null else 20.0
	return ceilf(words + RoomList.PAD * 2.0 + (RoomList.BAR + 2.0) + margins)

## Whether the room's prose wraps, and how (FEAT.27): where the card is at least as wide as the 80 characters it
## fits by default, the lists cut a long row at its end with an ellipsis. Where the card is narrower than that (a
## small screen, or the card dragged narrow by hand), their rows wrap instead of running out of sight: the viewport
## fallback the user asked for. The description always wraps (_refresh_description()).
func _update_prose_wrap() -> void:
	var wide: bool = size.x + 0.5 >= prose_card_width()
	if wide != _prose_wide:
		_prose_wide = wide
		for list: RoomList in [people_list, things_list]:
			list.set_wrap(not wide)
		_show_lists()

## The description as the flow shows it: all its words, MUME's lines joined into paragraphs (reflow()) and wrapped
## to the card (FIX.625: cut to the line it had, a long description showed two lines and an ellipsis).
func _refresh_description() -> void:
	description.text = reflow(_description_words)

## MUME's text with its line breaks joined: a blank line, or a line that starts indented, begins a new paragraph;
## any other break is a space, so the card wraps the words to its own width and no line comes out ragged.
static func reflow(text: String) -> String:
	var paragraphs: PackedStringArray = []
	var current: String = ""
	for line: String in text.replace("\r", "").split("\n"):
		var words: String = line.strip_edges()
		if (words.is_empty() or line.begins_with(" ") or line.begins_with("\t")) and not current.is_empty():
			paragraphs.append(current)
			current = ""
		if not words.is_empty():
			current = words if current.is_empty() else current + " " + words
	if not current.is_empty():
		paragraphs.append(current)
	return "\n".join(paragraphs)

func wanted_height() -> float:
	var rows: float = 0.0
	for list: RoomList in [people_list, things_list]:
		if list.visible:
			rows += list.natural_height() + float(LINE_GAP)
	return get_combined_minimum_size().y + rows

# -- The lists ---------------------------------------------------------------------------------------------------

## Who is standing here and what is lying about, from their names alone: `people` and `items` are
## short names, each a row the way show_present_entries() shows a record that has nothing but its name.
## `observed` false is a room the body is not in, where no one can be seen.
func show_present(people: PackedStringArray, items: PackedStringArray, observed: bool = true) -> void:
	var mobs: Array[Dictionary] = []
	for name: String in people:
		mobs.append({"name": name})
	var objects: Array[Dictionary] = []
	for name: String in items:
		objects.append({"name": name})
	show_present_entries(mobs, objects, observed)

## Who is standing here and what is lying about, a row each: the people in MUME's order (person_row()), the
## things beside them (thing_rows()). `people` are Room.Chars records, each with whatever person_entry() adds
## for its row; `objects` are MMapper.Room.Contents objects, or records with a name alone. `observed` false is
## a room the body is not in; `seen` false one MUME could not show (darkness, fog), which is said only where
## Room.Chars names nobody either. The lists then say so and take no click.
func show_present_entries(people: Array[Dictionary], objects: Array[Dictionary], observed: bool = true, seen: bool = true) -> void:
	var folk: Array[Dictionary] = []
	var things: Array[Dictionary] = []
	var said: String = ""
	if not observed:
		said = NOT_OBSERVED
	else:
		for mob: Dictionary in people:
			if not person_name(mob).is_empty():
				folk.append(person_row(mob))
		# Whoever fights the player stands at the top, in MUME's order among themselves (FEAT.25 decision 13).
		var first: Array[Dictionary] = []
		var rest: Array[Dictionary] = []
		for row: Dictionary in folk:
			(first if bool(row.get("attacker", false)) else rest).append(row)
		folk = first
		folk.append_array(rest)
		if not seen and folk.is_empty():
			said = TOO_DARK
		else:
			things = thing_rows(objects)
	# While the rows are the same (a fight's Room.Chars) the lists are left alone (RoomList.set_rows()), not redrawn or scrolled.
	people_list.set_rows(folk, said)
	things_list.set_rows(things)
	_show_lists()
	write_details() # its Who is here follows who comes and goes (FIX.466), not only a new room

## A blow that hit the player, by `actor` as MMapper.Combat.Event named them: the row of whoever fights the player
## under that name pulses once (FEAT.25 decision 13); where no attacker's name answers, the first attacker's row,
## since MUME's name for a blow and the room's for a figure may differ ("The orc" and "a big orc"). False where
## nobody in the room fights the player.
func note_hit(actor: String) -> bool:
	var wanted: String = actor.strip_edges().to_lower().trim_prefix("the ").trim_prefix("a ").trim_prefix("an ")
	var first: Variant = null
	for row: Dictionary in people_list.rows:
		if not bool(row.get("attacker", false)):
			continue
		if first == null:
			first = row.get("key")
		var named: String = str(row.get("name", "")).to_lower()
		if not wanted.is_empty() and (named == wanted or named.ends_with(wanted) or wanted.ends_with(named)):
			return people_list.pulse(row.get("key"))
	return first != null and people_list.pulse(first)

## Which of the lists stand: each only while it has rows, or the people's while they say a line in their place.
func _show_lists() -> void:
	things_list.visible = not things_list.rows.is_empty()
	people_list.visible = not people_list.rows.is_empty() or not people_list.message.is_empty()
	# The height the two share goes by their rows, so that a card grown to hold them all (wanted_height()) has each
	# whole, and a shorter one cuts both alike.
	for list: RoomList in [people_list, things_list]:
		list.size_flags_stretch_ratio = maxf(list.natural_height(), list.line_height())
	update_minimum_size()

## The lists as they read, one row to a line, the people and then the things: "big orc · fighting you · orc",
## "A torch lies here ×2", "chest · locked"; or the one line they say instead. What is read, whether or not the
## description has their place.
func present_text() -> String:
	var parts: PackedStringArray = []
	for list: RoomList in [people_list, things_list]:
		if not list.text().is_empty():
			parts.append(list.text())
	return "\n".join(parts)

## Whether the lists are on the card: not in a room with nobody and nothing in it.
func present_shown() -> bool:
	return people_list.visible or things_list.visible

## How many rows each list has in sight whole, and how many it has: {"people": [in sight, all], "things": [...]}.
func rows_shown() -> Dictionary:
	return {"people": [people_list.rows_in_sight() if people_list.visible else 0, people_list.rows.size()],
		"things": [things_list.rows_in_sight() if things_list.visible else 0, things_list.rows.size()]}

## A figure of the room as its row takes it: its Room.Chars record with its `id`, and what the row needs that the
## record does not say by itself -- `target` the word its verbs will use (RoomChars.exact_for()), `fighting_name`
## whom it fights where MUME gave an id, `mount_name` what it rides, `rider_name` who rides it ("you" for the
## player's own mount), `verdict` the friend rules' verdict on it, `other_side` whether, the mob database saying
## nothing of its side, its name says it is of the other one (an orc, to a man), and `role` what it keeps
## ("innkeeper", or ""). `opponent` is the Room.Chars id of whoever the player fights, as FriendRules takes it.
## The caller may add `unexamined` (RoomOccupants.unexamined()): its row then ends in the muted mark (FEAT.125).
static func person_entry(chars: RoomChars, id: int, friends: FriendRules = null, group: GroupState = null, opponent: int = -2,
		role: String = "") -> Dictionary:
	var mob: Dictionary = chars.occupants[id]
	var entry: Dictionary = mob.duplicate()
	entry["id"] = id
	entry["target"] = chars.exact_for(id)
	entry["role"] = role
	if friends != null:
		entry["verdict"] = friends.verdict_of(chars, group, id, opponent)
		if not RoomChars.is_player(mob) and not friends.sides_of(mob).has("side"):
			entry["other_side"] = FriendRules.sided_of(FriendRules.pieces(str(mob.get("name", ""))),
				friends.rules.get("side_words", {}) as Dictionary, friends.side) == "other"
	var foe: Variant = mob.get("fighting")
	if (foe is int or foe is float) and chars.occupants.has(int(foe)):
		entry["fighting_name"] = RoomChars.bare_name(chars.occupants[int(foe)])
	var pairs: Dictionary[int, int] = chars.mount_pairs()
	if pairs.has(id) and chars.occupants.has(pairs[id]):
		entry["mount_name"] = RoomChars.bare_name(chars.occupants[pairs[id]])
	for rider: int in pairs:
		if pairs[rider] == id:
			entry["rider_name"] = "you" if rider == RoomChars.PLAYER else RoomChars.bare_name(chars.occupants.get(rider, {}))
	return entry

## A figure's row (RoomList): its name in its side's colour, one state, and the word its verbs will use where that
## says more than the name does ("2.orc", "orc" for a big orc, a label): not where it only repeats the name
## ("gandalf" after Gandalf, "bree-lander" after Bree-lander).
static func person_row(mob: Dictionary) -> Dictionary:
	var id: Variant = mob.get("id")
	var state: Array = person_state(mob)
	var named: String = person_name(mob)
	var word: String = str(mob.get("target", ""))
	var attacker: bool = RoomChars.fights_you(mob)
	return {"kind": PERSON, "key": int(id) if id is int or id is float else -1, "name": named,
		"colour": HudStyle.ink(null, &"danger" if attacker else SIDE_TOKENS[person_side(mob)]),
		"tail": " " + Nameplate.MARK_GLYPH if bool(mob.get("unexamined", false)) else "", "state": state[0],
		"state_colour": state[1], "word": word if word != named.to_lower() else "", "sentence": person_sentence(mob),
		"attacker": attacker}

## MUME's own sentence for a figure, as the room's text has it ("A big orc is here, fighting YOU!"), which its row
## shows in place of the name and state where MUME gave one (§4: "original occupant/object sentences"); "" for none.
static func person_sentence(mob: Dictionary) -> String:
	var given: Variant = mob.get("desc")
	return AnsiText.strip(str(given)).strip_edges() if given is String else ""

## What a figure's row calls it: its name without MUME's decoration ("big orc", "Gandalf"), or, where none can be
## made, MUME's sentence for it, which the row cuts to its width.
static func person_name(mob: Dictionary) -> String:
	var bare: String = RoomChars.bare_name(mob)
	if not bare.is_empty():
		return bare
	var given: Variant = mob.get("desc")
	return AnsiText.strip(str(given)).strip_edges() if given is String else ""

## Whose a figure is, for its name's colour. The first that holds: HOSTILE, the one fighting the player, one of
## the other side (by the mob database, else by its name), an enemy's player, one marked a foe by hand; KEEPER,
## one with a role; FRIEND, the player's own people by FriendRules' verdict: the group, the followers, the own
## mount, a friend marked by hand (FRIEND_REASONS); NEUTRAL, anyone else -- the townsfolk and players of the own
## side too (the user, 2026-10-02: green only for your group, friends and followers, not everyone the friend
## rules call your side).
static func person_side(mob: Dictionary) -> String:
	if RoomChars.fights_you(mob):
		return HOSTILE
	var verdict: Dictionary = mob.get("verdict", {}) if mob.get("verdict") is Dictionary else {}
	var type: String = RoomChars.kind(mob)
	if type.is_empty() and RoomChars.is_player(mob):
		# Asterisks and no type: MUME wraps the names of enemies' players in them.
		type = RoomChars.TYPE_ENEMY
	var reason: String = str(verdict.get("reason", ""))
	var friend: bool = str(verdict.get("verdict", "")) == FriendRules.FRIEND
	var own: bool = friend and reason in FRIEND_REASONS
	var foe: bool = reason in HOSTILE_REASONS or (reason == "marked" and str(verdict.get("verdict", "")).is_empty()) \
		or (reason.is_empty() and bool(mob.get("other_side", false)))
	if not friend and (foe or type == RoomChars.TYPE_ENEMY):
		return HOSTILE
	if not str(mob.get("role", "")).is_empty():
		return KEEPER
	return FRIEND if own else NEUTRAL

## The one state a figure's row gives, as [words, colour]; ["", ...] for none. The first that holds: fighting
## you, in the danger colour; fighting someone; its position where it is not standing; riding, or ridden by
## someone; its role; your mount.
static func person_state(mob: Dictionary) -> Array:
	if RoomChars.fights_you(mob):
		return ["fighting you", HudStyle.ink(null, &"danger")]
	var position: String = str(mob.get("position", "")).strip_edges().to_lower()
	if RoomChars.in_combat(mob) or position == "fighting":
		var foe: Variant = mob.get("fighting")
		var named: String = RoomChars.bare_name({"name": foe}) if foe is String else str(mob.get("fighting_name", ""))
		return ["fighting" if named.is_empty() else "fighting " + named, state_colour_of()]
	if not position.is_empty() and position != "standing" and position != "riding":
		return [position, state_colour_of()]
	var mount: String = str(mob.get("mount_name", ""))
	if not mount.is_empty() or position == "riding":
		return ["riding" if mount.is_empty() else "riding " + mount, state_colour_of()]
	var rider: String = str(mob.get("rider_name", ""))
	if not rider.is_empty() and not GroupState.names_you(rider):
		return ["ridden by " + rider, state_colour_of()]
	if not str(mob.get("role", "")).is_empty():
		return [str(mob["role"]), state_colour_of()]
	if GroupState.names_you(rider):
		return ["your mount", state_colour_of()]
	return ["", state_colour_of()]

## The things' rows (RoomList), in MUME's order, dim: alike ones as one row with how many it stands for
## ("torch ×3", its key the first one's index: any one will do); a container never merged, with what is known
## of it as its state ("chest · locked") and, where it differs from its name, the word its verbs take ("2.chest").
static func thing_rows(objects: Array[Dictionary]) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var merged: Dictionary[String, int] = {}
	var totals: Dictionary[String, int] = {}
	for place: int in range(objects.size()):
		var object: Dictionary = objects[place]
		var named: String = thing_name(object)
		if named.is_empty():
			continue
		var index: Variant = object.get("index")
		var line: Variant = object.get("line")
		var row: Dictionary = {"kind": THING, "key": int(index) if index is int or index is float else place, "name": named,
			"colour": HudStyle.ink(null, &"text_dim"), "tail": "", "state": "", "state_colour": thing_state_colour(), "word": "",
			"sentence": AnsiText.strip(str(line)).strip_edges() if line is String else ""}
		if object.get("container") == true:
			row["state"] = GroundItems.state_words(object.get("state", {})).trim_prefix(" (").trim_suffix(")")
			var target: String = str(object["target"]) if object.get("target") is String else ""
			row["word"] = target if target != named else ""
			rows.append(row)
			continue
		var count: Variant = object.get("count", 1)
		var many: int = maxi(int(count), 1) if count is int or count is float else 1
		if merged.has(named):
			totals[named] += many
		else:
			merged[named] = rows.size()
			totals[named] = many
			rows.append(row)
		if totals[named] > 1:
			rows[merged[named]]["tail"] = " ×%d" % totals[named]
	return rows

## What a thing's row calls it: MUME's name for it without its article ("long sword"); for a container MUME
## gave no name, the word it answers to ("chest", "corpse"); else its line in the room, which the row cuts.
static func thing_name(object: Dictionary) -> String:
	var given: Variant = object.get("name")
	if given is String and not (given as String).strip_edges().is_empty():
		return RoomChars.bare_name({"name": AnsiText.strip(given)})
	if object.get("container") == true and object.get("keyword") is String and not str(object["keyword"]).is_empty():
		return str(object["keyword"])
	var line: Variant = object.get("line")
	return AnsiText.strip(str(line)).strip_edges().trim_suffix(".") if line is String else ""

## One entry per way out, as {"direction", "door", "door_name", "open", "flags"}, `flags` being the short words
## MapPresentation.exit_flag_words() gives. Two lines on the card, the first always there, the second only where there is
## a secret door (door_line()), and a third, the map's raw flags, in the Details window while the Developer menu is on:
##
##   Exits: north, [east], (west), down
##   w: stone              (w is a secret door)
##   Flags: climb:d · random:n,w · nobreak:e
##
## The exits line is only the ways out, the way MUME writes them: a door in square brackets while it is shut and in
## parentheses while it is open, a way into a deathtrap in the danger colour. A known door is always on it, a secret
## ("hidden") one too, shut or open (HUD v1 round 4; the user, 2026-10-11, at 13787 A Large Tent, which read "Exits:
## none": "There is an exit, it is a door. It must be shown in the exits like this [West]. If the door is open (West)");
## Discovery mode leaves out, before this, only what has not been discovered (DiscoveryPolicy.exit_said()). What a door
## is called is under it, never on it, so the line the next keystroke depends on reads at a glance. `notes` (RoomNotes.of()) and
## `free_travel` fill the Drawn and Missing lines under the doors (RoomNotesLines).
func show_exits(entries: Array[Dictionary], notes: Dictionary = {}, free_travel: bool = false) -> void:
	var line: String = exit_line(entries)
	exits.text = "Exits: " + (line if not line.is_empty() else ("none" if not entries.is_empty() else "none mapped"))
	doors.text = door_line(entries)
	doors.visible = not doors.text.is_empty()
	exit_flags.text = flag_line(entries)
	exit_flags.visible = developer and not exit_flags.text.is_empty()
	notes_lines.show(notes, free_travel, developer)
	update_minimum_size()

## How a direction is written after a door's name or a flag, as MUME's commands take it.
const SHORT: Dictionary = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}
## The order the flags line gives the flags in, the dangers first; a word not here comes last, in the
## order the exits give it. `rooms` stands for "2 rooms" and the like.
const FLAG_ORDER: PackedStringArray = ["deathtrap", "oneway", "fall", "damage", "noflee", "guarded", "noride",
	"climb", "random", "special", "flow", "hidden", "needkey", "noblock", "nobreak", "nopick", "nobash",
	"delayed", "action", "rooms", "unmapped"]
## Flags written in the warning colour; deathtrap has the danger colour, and the rest are dim.
const WARNING_FLAGS: PackedStringArray = ["oneway", "fall", "damage", "noflee", "guarded"]

## The exits as the room's flow writes them, in BBCode, MUME's way: "north, [east], (west), down". A secret door is
## written as any door (round 4).
static func exit_line(entries: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for entry: Dictionary in entries:
		var word: String = AnsiText.escape(str(entry["direction"]).to_lower())
		var flags: PackedStringArray = entry.get("flags", PackedStringArray())
		var colour: Color = HudStyle.ink(null, &"text")
		var opened: bool = bool(entry.get("open", false))
		# MUME's own way of writing a door on the exits line: in square brackets while it is shut, in parentheses while
		# it is open. A door is shut until the game says otherwise.
		if bool(entry.get("door", false)):
			word = ("(%s)" if opened else "[lb]%s[rb]") % word
		if "deathtrap" in flags:
			colour = HudStyle.ink(null, &"danger")
		parts.append(word if colour == HudStyle.ink(null, &"text") else "[color=#%s]%s[/color]" % [colour.to_html(false), word])
	return ", ".join(parts)

## The secret doors by name, each after the way it is in, "n: slab, u: door"; "" where no way out has one. Only
## secret doors (the map's "hidden" exit flag; FEAT.27, the user, 2026-10-15): an ordinary door already reads as
## [north]/(north) on the exits line, so this narrows round 4's "every door by name". A secret door the map gives no
## name is "door"; its listing, discovered or not, is Discovery mode's to hide, and nothing marks it secret: no Secret
## heading (§4).
static func door_line(entries: Array[Dictionary]) -> String:
	var parts: PackedStringArray = []
	for entry: Dictionary in entries:
		if not bool(entry.get("door", false)) or not "hidden" in (entry.get("flags", PackedStringArray()) as PackedStringArray):
			continue
		var name: String = str(entry.get("door_name", "")).strip_edges()
		parts.append("%s: %s" % [SHORT.get(str(entry["direction"]), str(entry["direction"])),
			AnsiText.escape(name if not name.is_empty() else "door")])
	return ", ".join(parts)

## The flags of all the ways out, each once with the ways that have it, "Flags: climb:n,e · random:s";
## "" where none has any.
static func flag_line(entries: Array[Dictionary]) -> String:
	var ways: Dictionary[String, PackedStringArray] = {}
	var seen: PackedStringArray = []
	for entry: Dictionary in entries:
		for flag: String in entry.get("flags", PackedStringArray()):
			if not ways.has(flag):
				ways[flag] = PackedStringArray()
				seen.append(flag)
			ways[flag].append(str(SHORT.get(str(entry["direction"]), str(entry["direction"]))))
	if seen.is_empty():
		return ""
	var ordered: Array[String] = []
	ordered.assign(seen)
	ordered.sort_custom(func(a: String, b: String) -> bool:
		return flag_rank(a, seen) < flag_rank(b, seen))
	var parts: PackedStringArray = []
	for flag: String in ordered:
		var colour: Color = HudStyle.ink(null, &"danger") if flag == "deathtrap" else HudStyle.ink(null, &"warning") if flag in WARNING_FLAGS else HudStyle.ink(null, &"text_dim")
		parts.append("[color=#%s]%s:%s[/color]" % [colour.to_html(false), AnsiText.escape(flag), ",".join(ways[flag])])
	return "Flags: " + " · ".join(parts)

## Where a flag comes in the flags line: by FLAG_ORDER, then as the exits gave it.
static func flag_rank(flag: String, seen: PackedStringArray) -> int:
	var key: String = "rooms" if flag.ends_with(" rooms") else flag
	var at: int = FLAG_ORDER.find(key)
	return (at if at >= 0 else FLAG_ORDER.size()) * 100 + seen.find(flag)

## The exits as plain text, the way they read: the exits line and the doors' line under it where it is shown, and the
## flags line (the Details window's) while the Developer menu is on, one to a line.
func exits_text() -> String:
	var shown: PackedStringArray = [exits.get_parsed_text()]
	for line: RichTextLabel in [doors, notes_lines.drawn, notes_lines.missing, notes_lines.read, exit_flags]:
		if line.visible:
			shown.append(line.get_parsed_text())
	return "\n".join(shown)

## A passing message -- a blocked step, a missing exit -- under the exits, where the eye already is.
func show_notice(text: String, seconds: float = NOTICE_SECONDS) -> void:
	notice.text = text
	notice.visible = not text.is_empty()
	notice.modulate.a = 1.0
	_notice_left = seconds

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.info_bar")
	process_frame_work(delta)
	FrameBudget.end(&"hud.info_bar")

func process_frame_work(delta: float) -> void:
	if _details_due:
		write_details(true)
	if _prose_settling:
		_prose_settling = false
		_update_prose_wrap()
	if cover.has_area():
		wrap_cover()
	if selection.is_valid():
		var picked: int = int(selection.call())
		people_list.set_picked(picked if picked >= 0 else null)
	if _notice_left <= 0.0:
		return
	_notice_left -= delta
	notice.modulate.a = clampf(_notice_left / 0.6, 0.0, 1.0)
	if _notice_left <= 0.0:
		notice.visible = false
