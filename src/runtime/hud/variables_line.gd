class_name VariablesLine
extends HBoxContainer

# The selected variables over the twelve cells (docs/specs/hud-v1.md §9, "Target, quick actions, door": "Keep target
# and door together in the selected-variable row above the action/skill cluster"; the mockup's "Target: big orc
# Door: barndoor n"). The user, 2026-10-10 (HUD v1 round 3): "Target and door variables are missing".
#
#     Target: big orc    Door: barndoor n
#
# They are the two variables his powwow kept and the keys still use: `$target` and `$door` (the player's own variables, CommandRunner, a
# binding such as `#bind Alt+B=cast 'block door' $door`):
#   Target   the figure picked (a click, Tab), else whoever the character fights: its name as its plate has it, else
#            the word a command names it by (TargetState.target_id(), target_word()); "—" for none. A click is Tab:
#            the next target (TargetState.cycle()).
#   Door     the player's own `$door` where set (a click on a door, #var), else the door row's current door (DoorRow.door(): the one picked, else the room's first, from the action
#            model's facts -- the map's doors that are not hidden, the names typed or printed this session, MMapper.Room
#            .Door), its name ("exit" where none is known) and its direction's letter; "—" in a room with none. A click
#            goes to the room's next door (DoorRow.next_door()).
# The line stands always, in the game or not, at its own height, so the cells under it do not move; an empty pair
# ("—") is not shown, so out of the game, or with neither a target nor a door, the line is blank and takes no click
# (FIX.455, decided by Fable 2026-11-12, user asleep). The fight line (TargetBar) and the door row with their buttons
# stand over it while they have something to do. No tooltips; nothing is sent.

const NONE: String = "—"
const LETTERS: Dictionary = {"north": "n", "south": "s", "east": "e", "west": "w", "up": "u", "down": "d"}
const REFRESH_SECONDS: float = 0.2
## The line's height whether a pair shows or not (Hud.VARIABLES_LINE keeps the same room in the free area).
## HudStyle.HIT, so that Target and Door are full click targets (the user, 2026-11-12, FIX.452).
const HEIGHT: float = HudStyle.HIT

var targets: TargetState
var doors: DoorRow
## The player's own `$door` (a click on a door, #var door=...): CommandRunner's variable, read where set.
var door_var: Callable = Callable()
var gate: SessionGate
var target_name := Label.new()
var target_value := Button.new()
var door_name := Label.new()
var door_value := Button.new()
## Between the two pairs, shown while both are.
var gap := Control.new()
var _since: float = 1.0

func _init() -> void:
	name = "VariablesLine"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 4)
	custom_minimum_size.y = HEIGHT
	var pairs: Array = [[target_name, "Target:", target_value], [door_name, "Door:", door_value]]
	for index: int in range(pairs.size()):
		var label: Label = pairs[index][0]
		label.text = str(pairs[index][1])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
		HudStyle.tint(label, &"text_dim")
		HudStyle.shadowed(label)
		if index > 0:
			gap.custom_minimum_size.x = 18.0
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(gap)
		add_child(label)
		var value: Button = pairs[index][2]
		HudStyle.bare_button(value, NONE, HudStyle.SMALL_SIZE)
		value.custom_minimum_size = Vector2(HudStyle.HIT, HEIGHT)
		value.size_flags_vertical = Control.SIZE_FILL
		HudStyle.tint(value, &"accent")
		HudStyle.shadowed(value)
		add_child(value)
	target_name.name = "TargetName"
	target_value.name = "Target"
	door_name.name = "DoorName"
	door_value.name = "Door"
	target_value.pressed.connect(func() -> void:
		if targets != null and playing():
			targets.cycle(1)
			refresh())
	door_value.pressed.connect(func() -> void:
		if doors != null and doors.next_door():
			refresh())
	refresh()

func bind(source: TargetState, door_row: DoorRow, session_gate: SessionGate) -> void:
	targets = source
	doors = door_row
	gate = session_gate
	refresh()

func playing() -> bool:
	return gate != null and gate.playing()

## "big orc", the target as the line writes it; NONE for nobody.
func target_text() -> String:
	if targets == null or not playing():
		return NONE
	var id: int = targets.target_id()
	if id >= 0 and targets.chars != null and targets.chars.occupants.has(id):
		var title: String = RoomChars.title(targets.chars.occupants[id])
		if not title.is_empty():
			return title
	var word: String = targets.target_word()
	return word if not word.is_empty() else NONE

## The door as the line writes it: the player's own `$door` where one is set, else "barndoor n", the door row's current
## door; NONE in a room without one.
func door_text() -> String:
	if doors == null or not playing():
		return NONE
	var mine: String = str(door_var.call()).strip_edges() if door_var.is_valid() else ""
	if not mine.is_empty():
		return mine
	var one: Dictionary = doors.door()
	if one.is_empty():
		return NONE
	var way: String = str(one.get("dir", ""))
	return ("%s %s" % [DoorRow.word_of(one), LETTERS.get(way, way)]).strip_edges()

func refresh() -> void:
	_since = 0.0
	var target_now: String = target_text()
	if target_value.text != target_now:
		target_value.text = target_now
	var door_now: String = door_text()
	if door_value.text != door_now:
		door_value.text = door_now
	for pair: Array in [[target_name, target_value, target_now != NONE], [door_name, door_value, door_now != NONE]]:
		for part: Control in [pair[0], pair[1]]:
			if part.visible != bool(pair[2]):
				part.visible = bool(pair[2])
				queue_redraw()
	gap.visible = target_value.visible and door_value.visible

## A pill under the line while it says anything (FEAT.266, 0.72), so that it reads over a daylight scene.
func _draw() -> void:
	if target_value.visible or door_value.visible:
		draw_style_box(HudStyle.soft_panel(Color(HudStyle.ink(self, &"surface_corner"), HudFade.TARGET_PILL_ALPHA), HudStyle.ROUND, 4.0, 2.0),
			Rect2(Vector2(-6.0, 0.0), size + Vector2(12.0, 0.0)))

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.variables_line")
	process_frame_work(delta)
	FrameBudget.end(&"hud.variables_line")

func process_frame_work(delta: float) -> void:
	_since += delta
	if _since >= REFRESH_SECONDS:
		refresh()
