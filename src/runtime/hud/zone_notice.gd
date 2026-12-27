class_name ZoneNotice
extends Control

signal clicked(zone: String)

const STAY: float = 10.0
const SLIDE: float = 0.35
const FADE: float = 0.8
const RIGHT: float = 16.0
const DOWN: float = 0.68

var zone: String = ""
var waiting: Array[Array] = []
var label := HudStyle.label("", HudStyle.BODY_SIZE, &"text")
var _age: float = 0.0
var _panel := PanelContainer.new()
var _board: Hud

func _init() -> void:
	name = "ZoneNotice"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", HudStyle.panel(&"surface_dense", 9.0, true, 0.88))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(label)
	add_child(_panel)
	set_process(false)

func _ready() -> void:
	_board = WindowPlace.hud_of(self)
	if _board != null:
		_board.laid_out.connect(_place)
		_board.toolbox.visibility_changed.connect(_place)
	_place()

static func words_of(title: String) -> String:
	return "New zone found: %s" % title

func announce(key: String, title: String) -> void:
	var words: String = words_of(title)
	if visible:
		waiting.append([key, words])
		return
	zone = key
	label.text = words
	_age = 0.0
	visible = true
	_panel.reset_size()
	advance(0.0)
	set_process(true)

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.zone_notice")
	process_frame_work(delta)
	FrameBudget.end(&"hud.zone_notice")

func process_frame_work(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	_age += delta
	_place()
	modulate.a = 1.0 - smoothstep(STAY, STAY + FADE, _age)
	if _age >= STAY + FADE:
		finish()

func _place() -> void:
	if not visible or not is_inside_tree():
		return
	var screen: Vector2 = _board.screen if _board != null else get_viewport_rect().size
	var right: float = screen.x - (_board.strip_reserve() if _board != null else 0.0)
	var exposed: float = RIGHT + _panel.size.x * smoothstep(0.0, SLIDE, _age)
	position = Vector2(right - exposed, screen.y * DOWN)
	size = Vector2(minf(exposed, _panel.size.x), _panel.size.y)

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
