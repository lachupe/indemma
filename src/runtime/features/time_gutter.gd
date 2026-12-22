class_name TimeGutter
extends Control

# The time gutter (FEAT.485; facts row `console.line`, Fable's UI plan owner 7): at the left of the Transcript's and the
# Log's lines, each line's arrival time, drawn beside the label in the theme's dim text, never written into it. The
# user: "press a key and timestamps blend in on the left side, release they are gone. Or tick a box in the settings. to
# show always". So it shows while `always` (the setting Log and Transcript › Always show times) or while `peeked` (the
# peek `times` in Alt's reveal, Peeks), blending in and out over BLEND seconds.
#
# Nothing here runs per frame and nothing walks the scrollback: hidden it is 0 wide and draws nothing; shown it draws
# only the paragraphs in view, found by halving, and is redrawn when a label it watches scrolls, changes size or is
# written (ConsolePanel asks after each render). Its width is set once when it shows and once when it has faded out,
# so the label lays its lines out again then, never while a key is held.
#
# Which time a paragraph of a label has is its owner's to say (`times`, ConsolePanel.paragraph_times()): this only draws.

## How long the times take to blend in and out, seconds.
const BLEND: float = 0.15
## How long Alt is held before they start to blend in (Peeks' row `times`).
const SHOW_AFTER: float = 0.2
## What the widest time is measured on.
const SAMPLE: String = "00:00:00"
## Room between the times and the lines.
const PAD: float = 6.0

## (label: RichTextLabel, first: int, count: int) -> PackedFloat64Array: the arrival of each paragraph from `first`, 0
## for a paragraph that shows none (a line's second paragraph, one whose time is gone).
var times: Callable
## (unix seconds) -> String: a time as the gutter writes it.
var clock_text: Callable
## The setting: shown always.
var always: bool = false
## The peek: shown while Alt is held.
var peeked: bool = false
var labels: Array[RichTextLabel] = []
var _tween: Tween

func _init() -> void:
	name = "TimeGutter"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	visible = false
	modulate.a = 0.0
	size_flags_vertical = Control.SIZE_EXPAND_FILL

## The peek `times` (Peeks; Alt's reveal): shown after SHOW_AFTER, gone on release, spoiled by another key. `target`
## gives the console whose gutter it is, null while there is none.
static func peek(target: Callable) -> Peeks.Peek:
	var row := Peeks.Peek.new()
	row.name = "times"
	row.show_after = SHOW_AFTER
	row.spoiled_by_other_key = true
	row.show = func() -> void:
		var console: ConsolePanel = target.call()
		if console != null:
			console.peek_times(true)
	row.hide = func() -> void:
		var console: ConsolePanel = target.call()
		if console != null:
			console.peek_times(false)
	return row

## Draws the times of `label`'s lines while it is shown.
func watch(label: RichTextLabel) -> void:
	labels.append(label)
	label.get_v_scroll_bar().value_changed.connect(func(_value: float) -> void: redraw())
	label.resized.connect(redraw)
	label.visibility_changed.connect(redraw)

func redraw() -> void:
	if visible:
		queue_redraw()

## Whether the times are wanted now.
func wanted() -> bool:
	return always or peeked

## Shows or hides the times as `always` and `peeked` say: blending, or at once with `blend` false.
func update_shown(blend: bool = true) -> void:
	var on: bool = wanted()
	if _tween != null:
		_tween.kill()
		_tween = null
	if on:
		custom_minimum_size.x = width()
		visible = true
		queue_redraw()
	var target: float = 1.0 if on else 0.0
	if not blend or not is_inside_tree() or is_equal_approx(modulate.a, target):
		modulate.a = target
		if not on:
			collapse()
		return
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", target, BLEND)
	if not on:
		_tween.tween_callback(collapse)

func collapse() -> void:
	visible = false
	custom_minimum_size.x = 0.0

## How wide a time is, in the labels' type, with the room beside it.
func width() -> float:
	if labels.is_empty():
		return 0.0
	var label: RichTextLabel = labels[0]
	var font: Font = label.get_theme_font(&"normal_font")
	var font_size: int = label.get_theme_font_size(&"normal_font_size")
	return ceilf(font.get_string_size(SAMPLE, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + PAD)

## Where each time shown stands now: [{label, paragraph, y (the line's top, in this control), time}], in view only.
func rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not times.is_valid():
		return out
	for label: RichTextLabel in labels:
		if not label.is_visible_in_tree():
			continue
		var count: int = label.get_paragraph_count()
		if count <= 0:
			continue
		var top: float = label.global_position.y - global_position.y
		var style: StyleBox = label.get_theme_stylebox(&"normal")
		var scroll: float = float(label.get_v_scroll_bar().value)
		var origin: float = top + style.get_margin(SIDE_TOP) - scroll + bottom_shift(label)
		var first: int = paragraph_at(label, scroll - bottom_shift(label))
		var last: int = first
		while last < count and origin + float(label.get_paragraph_offset(last)) < top + label.size.y:
			last += 1
		var shown: PackedFloat64Array = times.call(label, first, last - first)
		for index: int in shown.size():
			if shown[index] <= 0.0:
				continue
			var y: float = origin + float(label.get_paragraph_offset(first + index))
			if y < top - 1.0:
				continue
			out.append({"label": label, "paragraph": first + index, "y": y, "time": shown[index]})
	return out

## How far the label's lines stand below its top: a label aligned to its bottom with fewer lines than it has room for
## draws them at the bottom.
static func bottom_shift(label: RichTextLabel) -> float:
	if label.vertical_alignment != VERTICAL_ALIGNMENT_BOTTOM:
		return 0.0
	var style: StyleBox = label.get_theme_stylebox(&"normal")
	var room: float = label.size.y - style.get_margin(SIDE_TOP) - style.get_margin(SIDE_BOTTOM)
	return maxf(0.0, room - float(label.get_content_height()))

## The last paragraph whose top is at or above `y` (the label's content, from its first line), found by halving.
static func paragraph_at(label: RichTextLabel, y: float) -> int:
	var low: int = 0
	var high: int = label.get_paragraph_count() - 1
	while low < high:
		var middle: int = (low + high + 1) / 2
		if float(label.get_paragraph_offset(middle)) <= y:
			low = middle
		else:
			high = middle - 1
	return maxi(low, 0)

func kept_clear() -> Array[Rect2]:
	var words: Array[Rect2] = []
	for label: RichTextLabel in labels:
		if label is PassingText and label.is_visible_in_tree():
			for newest: Rect2 in (label as PassingText).kept_clear():
				words.append(Rect2(global_position.x, newest.position.y, size.x, newest.size.y))
	return words

func _draw() -> void:
	if labels.is_empty() or not clock_text.is_valid():
		return
	var label: RichTextLabel = labels[0]
	var font: Font = label.get_theme_font(&"normal_font")
	var font_size: int = label.get_theme_font_size(&"normal_font_size")
	var ascent: float = font.get_ascent(font_size)
	var ink: Color = HudStyle.ink(self, &"text_dim")
	var shadow: Color = label.get_theme_color(&"font_shadow_color")
	var offset := Vector2(label.get_theme_constant(&"shadow_offset_x"), label.get_theme_constant(&"shadow_offset_y"))
	for row: Dictionary in rows():
		var at := Vector2(0.0, float(row["y"]) + ascent)
		var words: String = clock_text.call(float(row["time"]))
		if shadow.a > 0.0:
			draw_string(font, at + offset, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, shadow)
		draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
