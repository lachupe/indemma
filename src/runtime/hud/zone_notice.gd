class_name ZoneNotice
extends PanelContainer

# The Zone found notice (FEAT.6 e, decision 9; CONTEXT.md "Zone found notice"): in Discovery mode, the first time the
# character enters a Zone, "New zone found: <Zone>" slides in at the right, stays STAY seconds and fades; a click on
# it opens the Zone card. One at a time: a second Zone found meanwhile waits for the first to go.

signal clicked(zone: String)

const STAY: float = 10.0
const SLIDE: float = 0.35
const FADE: float = 0.8
## From the screen's right edge, and how far down it stands (a share of the screen's height).
const RIGHT: float = 16.0
const DOWN: float = 0.68

## The Zone shown, "" for none, and those waiting: [key, words].
var zone: String = ""
var waiting: Array[Array] = []
var label := HudStyle.label("", HudStyle.BODY_SIZE, &"text")
var _age: float = 0.0

func _init() -> void:
	name = "ZoneNotice"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 9.0, true, 0.88))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	set_process(false)

static func words_of(title: String) -> String:
	return "New zone found: %s" % title

## Says that Zone `key`, named `name`, was found: now, or after the notice up now.
func announce(key: String, title: String) -> void:
	var words: String = words_of(title)
	if visible:
		waiting.append([key, words])
		return
	zone = key
	label.text = words
	_age = 0.0
	visible = true
	reset_size()
	advance(0.0)
	set_process(true)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.zone_notice")
	process_frame_work(delta)
	FrameBudget.end(&"hud.zone_notice")

func process_frame_work(delta: float) -> void:
	advance(delta)

## Steps the notice's clock: sliding in, staying, fading; gone after, and the next waiting one up.
func advance(delta: float) -> void:
	_age += delta
	var screen: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1600.0, 900.0)
	var slid: float = smoothstep(0.0, SLIDE, _age)
	position = Vector2(screen.x - RIGHT - size.x * slid, screen.y * DOWN)
	modulate.a = 1.0 - smoothstep(STAY, STAY + FADE, _age)
	if _age >= STAY + FADE:
		finish()

## The notice gone; the next one waiting, if any, comes up.
func finish() -> void:
	visible = false
	zone = ""
	set_process(false)
	if not waiting.is_empty():
		var next: Array = waiting.pop_front()
		announce(str(next[0]), str(next[1]).trim_prefix("New zone found: "))

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT and not zone.is_empty():
		accept_event()
		var key: String = zone
		finish()
		clicked.emit(key)
