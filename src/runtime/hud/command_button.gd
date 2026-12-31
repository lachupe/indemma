class_name CommandButton
extends Node

signal ended(press: CommandPress)

enum Look { LOCKED, LIGHT }

const NODE: NodePath = ^"CommandButton"

var press: CommandPress = null
var look: Look = Look.LOCKED
var mark := CommandMark.new()
var _shown: CommandPress.Outcome = CommandPress.Outcome.WAITING

static func send(control: Control, sender: Callable, how: Look = Look.LOCKED) -> bool:
	if how == Look.LOCKED and awaits(control):
		return false
	return follow(control, CommandPress.during(sender, str(control.name)), how)

static func follow(control: Control, made: CommandPress, how: Look = Look.LOCKED) -> bool:
	if made.went:
		joined(control).take(made, how)
	return made.went

static func leave(control: Control, made: CommandPress) -> void:
	var button: CommandButton = control.get_node_or_null(NODE) as CommandButton
	if button == null or button.press != made or not made.waits():
		return
	made.changed.disconnect(button.refresh)
	button.press = null
	if button.look == Look.LOCKED:
		HudStyle.hold(control, false)
	else:
		HudStyle.foot_line(control, false)

static func awaits(control: Control) -> bool:
	var button: CommandButton = control.get_node_or_null(NODE) as CommandButton if control != null else null
	return button != null and button.press != null and button.press.waits()

static func joined(control: Control) -> CommandButton:
	var button: CommandButton = control.get_node_or_null(NODE) as CommandButton
	if button == null:
		button = CommandButton.new()
		button.name = "CommandButton"
		control.add_child(button, false, Node.INTERNAL_MODE_BACK)
		control.add_child(button.mark, false, Node.INTERNAL_MODE_BACK)
		button.mark.sit_on_corner()
	return button

func take(made: CommandPress, how: Look) -> void:
	if press != null and press.changed.is_connected(refresh):
		press.changed.disconnect(refresh)
	press = made
	look = how
	_shown = CommandPress.Outcome.WAITING
	press.changed.connect(refresh)
	refresh()

func refresh() -> void:
	var control: Control = get_parent() as Control
	var waits: bool = press.waits()
	if look == Look.LOCKED:
		HudStyle.hold(control, waits)
	else:
		HudStyle.foot_line(control, waits)
	if waits:
		mark.show_outcome(CommandPress.Outcome.FREE)
		return
	if press.outcome() == _shown:
		return
	_shown = press.outcome()
	if look == Look.LOCKED or press.failed():
		mark.flash(press.outcome())
	ended.emit(press)

static func words_above(made: CommandPress) -> String:
	if made.shown_beside():
		return ""
	if made.has_window() or made.outcome() in [CommandPress.Outcome.REFUSED, CommandPress.Outcome.UNCLEAR]:
		return made.words()
	return ""

static func token_of(made: CommandPress) -> StringName:
	return CommandMark.TOKENS.get(made.outcome(), &"text")
