class_name ActionNotice
extends Label

# Why a press sent nothing (TODO 8.13 step 2, docs/current/session-and-protocol.md, "Action rules"), and what a mode toggle's
# press did once MUME confirmed it (FIX.143): one short line just above the fight band, for SHOW_SECONDS,
# each new one replacing the last. There are no tooltips in play, so this is where the reason of a blocked
# button or key is read:
#
#     No way! You are fighting for your life! · press again to send anyway
#
# The words are the model's (ActionModel.noticed): MUME's own line where the rule has one, else the rule's short
# words; "· press again to send anyway" while a second press within a second would send, "· sent anyway" once it
# did, "· not verified, sent" for a rule nobody has checked, which only warns; "Bashed: MUME runs it when the bash
# ends" for a press MUME holds, and the reason alone for a useless one, both sent. Every control that asks the model
# (the fight line, the slots, the order row, the fight's keys through the explorer) is answered here, whichever
# was pressed.
#
# A mode letter's click is answered here too, once the next Char.Vitals confirms where the toggle went
# (ModeLetters' `answer`): "Climb on", "Swim off", "Sneak blocked", in the plain text colour -- the user, live
# play 2026-10-11: toggling climb said nothing while turning swim on did, and every toggle was to confirm its
# resulting state the same way. Nothing is said for a click MUME never answered, or refused.
#
# A right click on the line reports the block it shows as wrong (ActionModel.report_last(): one line to
# user://action_reports.log, Godot's log and the transcript), and the line says "reported" for a moment. It takes
# no other click and no key. It stands above the group's calls while one of them is shown in the same place.
#
# The dimming of the controls is here too, so that every one of them draws a blocked button alike (alpha_of()),
# and so is the flash of a button whose press was stopped (flash()). The model's clock is moved on from here
# (ActionModel.tick(), a few times a second): a bash that ran out, a refusal grown old.

const SHOW_SECONDS: float = 2.5
const STATUS_SECONDS: float = 5.0
const FADE_SECONDS: float = 0.5
const REPORTED_SECONDS: float = 1.2
const REPORTED_TEXT: String = "reported"
## Between the band and the line.
const LIFT: float = 4.0
const TICK_SECONDS: float = 0.25
## How a button is drawn whose action is blocked now by a rule that was checked; useless, or blocked by a rule
## nobody has checked (a warning: it still sends); and free.
const BLOCKED_ALPHA: float = 0.45
const USELESS_ALPHA: float = 0.72
const FLASH_SECONDS: float = 0.35
const FLASH_TINT := Color(1.0, 0.55, 0.4, 0.55)

var hud: Hud
var model: ActionModel
var gate: SessionGate
## Seconds from anywhere; a test sets it.
var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var until: float = -INF
var unconnected: bool = false
var _ticked: float = -INF

func _init() -> void:
	name = "ActionNotice"
	add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	add_theme_color_override("font_color", HudStyle.ink(null, &"warning"))
	add_theme_constant_override("outline_size", 4)
	add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.8))
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func bind(source: ActionModel, session_gate: SessionGate) -> void:
	if model != null and model.noticed.is_connected(on_noticed):
		model.noticed.disconnect(on_noticed)
	model = source
	gate = session_gate
	if model != null:
		model.noticed.connect(on_noticed)

func now() -> float:
	return float(clock.call())

func on_noticed(_action: StringName, answer: Dictionary) -> void:
	say(str(answer.get("line", "")))

func say(words: String, seconds: float = SHOW_SECONDS, color: Color = HudStyle.ink(null, &"warning"), status: bool = false, bold: bool = false) -> void:
	unconnected = status
	mouse_filter = Control.MOUSE_FILTER_IGNORE if status else Control.MOUSE_FILTER_STOP
	text = words
	add_theme_color_override("font_color", color)
	if bold:
		var face := FontVariation.new()
		face.base_font = get_theme_default_font()
		face.variation_embolden = 0.55
		add_theme_font_override("font", face)
	else:
		remove_theme_font_override("font")
	until = now() + seconds if not words.is_empty() else -INF
	refresh()

## The line's words while it shows, else "".
func shown_text() -> String:
	return text if now() < until else ""

## A right click: the block the line shows is reported as wrong.
func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
		report()
		accept_event()

## Reports the block the line shows (the last one the model noticed); true when there was one.
func report() -> bool:
	if model == null or unconnected or shown_text().is_empty() or text == REPORTED_TEXT or model.report_last().is_empty():
		return false
	say(REPORTED_TEXT, REPORTED_SECONDS)
	return true

func refresh() -> void:
	var left: float = until - now()
	var playing: bool = gate == null or gate.playing()
	visible = left > 0.0 and (unconnected or playing)
	if not visible:
		return
	modulate.a = clampf(left / FADE_SECONDS, 0.0, 1.0)
	var screen: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1600, 900)
	var span: Vector2 = hud.bottom_span if hud != null else Vector2(0.0, screen.x)
	var room: float = maxf(span.y - span.x, 0.0)
	var wraps: bool = get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, get_theme_font_size("font_size")).x > room
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
	custom_minimum_size.x = room if wraps else 0.0
	reset_size()
	var wanted: Vector2 = get_combined_minimum_size()
	var top: float = band_top()
	var calls: Control = hud.base.get_node_or_null("GroupCalls/Heard") as Control if hud != null else null
	if calls != null and calls.is_visible_in_tree() and calls.get_children().any(func(one: Node) -> bool: return (one as Control).visible):
		top = minf(top, calls.position.y)
	size = wanted
	position = Vector2(roundf(clampf((screen.x - wanted.x) * 0.5, span.x, maxf(span.x, span.y - wanted.x))), roundf(top - LIFT - wanted.y))

## Where the fight band begins: the bottom bars' top, or the bottom window's while there are none.
func band_top() -> float:
	if hud == null:
		return (get_viewport_rect().size.y if is_inside_tree() else 900.0) * 0.7
	if hud.bars.visible and hud.bars.size.y > 0.0:
		return hud.bars.position.y
	return hud.dock_bottom() - hud.dock_height(hud.screen)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.action_notice")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.action_notice")

func process_frame_work(_delta: float) -> void:
	if model != null and now() - _ticked >= TICK_SECONDS:
		_ticked = now()
		model.tick()
	if visible or now() < until:
		refresh()

# -- How a control shows its action's answer ------------------------------------------------------------------

## How lit a button is for its action's answer (ActionModel.state_of()): dimmed for a block that was checked,
## lighter for a useless answer or a block nobody has checked, full for an available one or no answer at all.
static func alpha_of(answer: Dictionary) -> float:
	match str(answer.get("status", ActionModel.AVAILABLE)):
		ActionModel.BLOCKED:
			return BLOCKED_ALPHA if bool(answer.get("verified", false)) else USELESS_ALPHA
		ActionModel.USELESS:
			return USELESS_ALPHA
	return 1.0

## The button whose press was stopped flashes: its own drawing goes warm and thin, and comes back. `modulate`,
## which says how dimmed it is, is left alone.
static func flash(control: Control) -> void:
	if control == null or not control.is_inside_tree():
		return
	control.self_modulate = FLASH_TINT
	control.set_meta(&"action_flash", Time.get_ticks_msec())
	control.create_tween().tween_property(control, "self_modulate", HudStyle.fade(1.0), FLASH_SECONDS)
