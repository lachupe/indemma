class_name GreetingSplash
extends PanelContainer

const HOLD_SECONDS: float = 4.0
const FADE_SECONDS: float = 3.0
const MAX_LINES: int = 24
const START_PREFIXES: PackedStringArray = [
	"~~~",
	"~~ ",
	"----|_----|",
	"_ _ _/\\",
	"]-I-I--I-I-[",
]
const ART_PREFIXES: PackedStringArray = [
	"~~~",
	"~~ ",
	"----|_----|",
	"_ _ _/\\",
	"]-I-I--I-I-[",
	"\\_`   '__/",
	"[&] `__",
	"|__   ,|",
	"___| ___ ,|__",
	"I_I__I_I__I_I",
	"\\-\\--|-|--/-/",
	"|[] `    '|_",
	"/ \\  [] ` .|",
	"<===>",
	"| []|` ` []",
	"\\T/    1--",
	"__/|' v .",
	"..   . ",
	"MUME: Multi-Users in Middle-earth",
]

var clock: Callable = func() -> float: return Time.get_ticks_msec() / 1000.0
var label := Label.new()
var _collecting: bool = false
var _lines: PackedStringArray = []
var _shown_at: float = -INF
var _viewport_size := Vector2.ZERO
var _fade_tween: Tween = null

func _init() -> void:
	name = "GreetingSplash"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var box := StyleBoxFlat.new()
	box.bg_color = Color(HudStyle.ink(self, &"shadow"), 0.72)
	box.set_corner_radius_all(8)
	box.content_margin_left = 18.0
	box.content_margin_right = 18.0
	box.content_margin_top = 14.0
	box.content_margin_bottom = 14.0
	add_theme_stylebox_override("panel", box)
	label.name = "Art"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.add_theme_font_size_override("font_size", 11)
	label.add_theme_color_override("font_color", HudStyle.ink(self, &"title"))
	add_child(label)

func feed_text(text: String) -> void:
	var clean: String = text.replace("\r", "")
	for raw: String in clean.split("\n"):
		_feed_line(raw)

func _feed_line(raw: String) -> void:
	var trimmed: String = raw.strip_edges()
	if trimmed.is_empty():
		return
	if not _collecting:
		if _matches_any(trimmed, START_PREFIXES):
			_collecting = true
			_lines = PackedStringArray([raw])
		return
	if _matches_any(trimmed, ART_PREFIXES) and _lines.size() < MAX_LINES:
		_lines.append(raw)
		if trimmed.begins_with("MUME: Multi-Users in Middle-earth"):
			_show_collected()
		return
	_show_collected()

static func _matches_any(text: String, prefixes: PackedStringArray) -> bool:
	for prefix: String in prefixes:
		if text.begins_with(prefix):
			return true
	return false

func _show_collected() -> void:
	_collecting = false
	if _lines.size() < 4:
		_lines.clear()
		return
	label.text = "\n".join(_lines)
	_lines.clear()
	_shown_at = float(clock.call())
	modulate.a = 1.0
	visible = true
	reset_size()
	place_in(_viewport_size)
	if _fade_tween != null and _fade_tween.is_valid():
		_fade_tween.kill()
	if is_inside_tree():
		_fade_tween = create_tween()
		_fade_tween.tween_interval(HOLD_SECONDS)
		_fade_tween.tween_property(self, "modulate:a", 0.0, FADE_SECONDS)
		_fade_tween.tween_callback(_finish)

func _finish() -> void:
	visible = false
	modulate.a = 1.0

func place_in(viewport_size: Vector2) -> void:
	_viewport_size = viewport_size
	if not visible or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return
	var wanted: Vector2 = get_combined_minimum_size()
	size = wanted
	position = Vector2((viewport_size.x - wanted.x) * 0.5, maxf((viewport_size.y - wanted.y) * 0.35, 32.0))

func step() -> void:
	if not visible:
		return
	var age: float = float(clock.call()) - _shown_at
	if age <= HOLD_SECONDS:
		modulate.a = 1.0
		return
	var left: float = 1.0 - (age - HOLD_SECONDS) / FADE_SECONDS
	if left <= 0.0:
		_finish()
		return
	modulate.a = left
