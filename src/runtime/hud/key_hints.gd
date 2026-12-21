class_name KeyHints
extends Control

const META: StringName = &"key_hint"
const KEPT_CLEAR: StringName = &"kept_clear"
const DEFAULT_HOLD: float = 3.0
const HOLDS: Array[float] = [1.0, 3.0, 5.0, 0.0, -1.0]
const FONT_SIZE: int = HudStyle.TINY_SIZE
const PAD := Vector2(5.0, 2.0)
const GAP: float = 3.0
const EDGE: float = 2.0
const APART: float = 1.0
const LOOKUP_SECONDS: float = 0.2

class Bubble:
	var control: Control
	var text: String
	var of: Rect2
	var turn: int
	var rect := Rect2()
	var leader := PackedVector2Array()

	func _init(whose: Control, words: String, at: Rect2, index: int) -> void:
		control = whose
		text = words
		of = at
		turn = index

var scope: Node = null
var hold_seconds: float = DEFAULT_HOLD
var shown: bool = false
var peeked: bool = false
var _found: Array[Bubble] = []
var _seen: Array = []
var _since_lookup: float = LOOKUP_SECONDS
var _style: StyleBoxFlat = HudStyle.soft_panel(Color(0.04, 0.05, 0.07, 0.92), 5, PAD.x, PAD.y)

func _init() -> void:
	name = "KeyHints"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

static func set_hint(control: Control, text: String) -> void:
	if text.is_empty():
		if control.has_meta(META):
			control.remove_meta(META)
	elif str(control.get_meta(META, "")) != text:
		control.set_meta(META, text)

static func hint_of(control: Control) -> String:
	return str(control.get_meta(META, ""))

static func worded(key: String, note: String = "") -> String:
	return key if note.is_empty() else note if key.is_empty() else "%s · %s" % [key, note]

func peek() -> Peeks.Peek:
	var row := Peeks.Peek.new()
	row.name = "keys"
	row.delay = func() -> float: return hold_seconds if hold_seconds > 0.0 else -1.0
	row.spoiled_by_other_key = true
	row.show = func() -> void: peek_shown(true)
	row.hide = func() -> void: peek_shown(false)
	return row

func peek_shown(on: bool) -> void:
	peeked = on
	set_shown(wanted())

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.key_hints")
	process_frame_work(delta)
	FrameBudget.end(&"hud.key_hints")

func process_frame_work(delta: float) -> void:
	set_shown(wanted())
	if shown:
		_since_lookup += delta
		if _since_lookup >= LOOKUP_SECONDS:
			look_up()

func wanted() -> bool:
	if hold_seconds < 0.0:
		return false
	if hold_seconds == 0.0:
		return true
	return peeked

func set_shown(on: bool) -> void:
	if on == shown:
		return
	shown = on
	if on:
		look_up()
	else:
		_found.clear()
		_seen.clear()
	queue_redraw()

func look_up() -> void:
	_since_lookup = 0.0
	var found: Array[Bubble] = []
	var blocks: Array[Rect2] = []
	var view := Rect2()
	if scope != null and is_inside_tree():
		view = get_viewport_rect()
		collect(scope, view, false, found, blocks)
	var now: Array = [view, blocks]
	for bubble: Bubble in found:
		now.append([bubble.control.get_instance_id(), bubble.text])
	if now == _seen:
		return
	_seen = now
	_found = found
	var taken: Array[Rect2] = blocks.duplicate()
	place(view.grow(-EDGE), taken)
	queue_redraw()

func collect(node: Node, seen: Rect2, inside: bool, found: Array[Bubble], blocks: Array[Rect2]) -> void:
	for child: Node in node.get_children():
		if child == self or child is Viewport:
			continue
		var part: Rect2 = seen
		var within: bool = inside
		var control := child as Control
		if control != null:
			if not control.visible:
				continue
			var whole: Rect2 = control.get_global_rect()
			var at: Rect2 = whole.intersection(seen)
			if at.has_area() and control.is_visible_in_tree():
				var text: String = hint_of(control)
				if not text.is_empty():
					found.append(Bubble.new(control, text, at, found.size()))
					blocks.append(at)
					within = true
				elif not inside:
					for words: Rect2 in words_at(control):
						if words.intersects(seen):
							blocks.append(words.intersection(seen))
							within = true
					within = within or control.has_method(KEPT_CLEAR)
			if control.clip_contents:
				part = at
		elif child is CanvasItem and not (child as CanvasItem).visible:
			continue
		collect(child, part, within, found, blocks)

static func words_at(control: Control) -> Array[Rect2]:
	var words: Array[Rect2] = []
	if control.has_method(KEPT_CLEAR):
		words = control.call(KEPT_CLEAR)
	elif speaks(control):
		words.append(control.get_global_rect())
	return words

static func speaks(control: Control) -> bool:
	if control is RichTextLabel:
		var lines := control as RichTextLabel
		return (lines.fit_content or not lines.scroll_active) and lines.get_total_character_count() > 0
	if control is Label:
		return not (control as Label).text.is_empty()
	if control is Range:
		return not control is ScrollBar
	return control is BaseButton or control is LineEdit or control is TextEdit or control is ItemList or control is Tree \
		or control.has_method(&"_draw")

static func stands_before(one: Bubble, other: Bubble) -> bool:
	if one.of.position.y != other.of.position.y:
		return one.of.position.y < other.of.position.y
	if one.of.position.x != other.of.position.x:
		return one.of.position.x < other.of.position.x
	return one.turn < other.turn

func place(room: Rect2, taken: Array[Rect2]) -> void:
	var order: Array[Bubble] = _found.duplicate()
	order.sort_custom(stands_before)
	for bubble: Bubble in order:
		bubble.rect = spot(bubble, room, taken)
		if bubble.rect.has_area():
			taken.append(bubble.rect.grow(APART))
	_found.assign(_found.filter(func(bubble: Bubble) -> bool: return bubble.rect.has_area()))
	for bubble: Bubble in _found:
		bubble.leader = leader_of(bubble, taken)

func bubble_size(text: String) -> Vector2:
	var font: Font = get_theme_default_font()
	var words: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	return Vector2(words.x + PAD.x * 2.0, font.get_height(FONT_SIZE) + PAD.y * 2.0).ceil()

func spot(bubble: Bubble, room: Rect2, taken: Array[Rect2]) -> Rect2:
	var box: Vector2 = bubble_size(bubble.text)
	var of: Rect2 = bubble.of
	var from: float = of.position.x - GAP - box.x - APART
	var to: float = of.end.x + GAP + box.x + APART
	var near: Array[Rect2] = []
	for other: Rect2 in taken:
		if other.position.x < to and other.end.x > from:
			near.append(other)
	var over: float = floorf(of.position.y - GAP - box.y)
	var under: float = ceilf(of.end.y + GAP)
	var middle: Vector2 = of.get_center() - box * 0.5
	var best: Rect2 = nearest(of, box, [middle.x, of.end.x - box.x, of.position.x], over, true, room, near)
	var least: float = away(of, best)
	if least <= GAP + 1.0:
		return best
	for x: float in [floorf(of.position.x - GAP - box.x), ceilf(of.end.x + GAP)]:
		var beside := Rect2(x, floorf(middle.y), box.x, box.y)
		if room.encloses(beside) and not near.any(func(other: Rect2) -> bool: return other.intersects(beside)):
			return beside
	var below: Rect2 = nearest(of, box, [middle.x, of.end.x - box.x, of.position.x], under, false, room, near)
	return below if away(of, below) < least else best

func nearest(of: Rect2, box: Vector2, lefts: Array[float], top: float, up: bool, room: Rect2, near: Array[Rect2]) -> Rect2:
	var best := Rect2()
	for x: float in lefts:
		var left: float = maxf(room.position.x, floorf(minf(x, room.end.x - box.x)))
		var found: Rect2 = slide(Rect2(left, top, box.x, box.y), up, room, near)
		if away(of, found) < away(of, best):
			best = found
	return best

static func away(of: Rect2, box: Rect2) -> float:
	return maxf(of.position.y - box.end.y, box.position.y - of.end.y) if box.has_area() else INF

static func slide(box: Rect2, up: bool, room: Rect2, near: Array[Rect2]) -> Rect2:
	while room.encloses(box):
		var top: float = box.position.y
		for other: Rect2 in near:
			if other.intersects(box):
				top = minf(top, floorf(other.position.y - box.size.y)) if up else maxf(top, ceilf(other.end.y))
		if top == box.position.y:
			return box
		box = Rect2(box.position.x, top, box.size.x, box.size.y)
	return Rect2()

static func leader_of(bubble: Bubble, taken: Array[Rect2]) -> PackedVector2Array:
	var line := PackedVector2Array()
	var over: bool = bubble.rect.end.y <= bubble.of.position.y
	var at: float = bubble.rect.end.y if over else bubble.of.end.y
	var end: float = bubble.of.position.y if over else bubble.rect.position.y
	if end - at <= GAP * 2.0:
		return line
	var x: float = clampf(floorf(bubble.of.get_center().x) + 0.5, bubble.rect.position.x + PAD.x, bubble.rect.end.x - PAD.x)
	var cuts: Array[Rect2] = taken.filter(func(other: Rect2) -> bool:
		return other.position.x < x and other.end.x > x and other.end.y > at and other.position.y < end)
	cuts.sort_custom(func(one: Rect2, other: Rect2) -> bool: return one.position.y < other.position.y)
	for cut: Rect2 in cuts:
		if cut.position.y > at:
			line.append_array([Vector2(x, at), Vector2(x, cut.position.y)])
		at = maxf(at, cut.end.y)
	if end > at:
		line.append_array([Vector2(x, at), Vector2(x, end)])
	return line

func rects() -> Array[Rect2]:
	var stood: Array[Rect2] = []
	for bubble: Bubble in _found:
		stood.append(bubble.rect)
	return stood

func texts() -> PackedStringArray:
	var said: PackedStringArray = []
	for bubble: Bubble in _found:
		said.append(bubble.text)
	return said

func _draw() -> void:
	if not shown:
		return
	var font: Font = get_theme_default_font()
	var standing: Array[Bubble] = _found.filter(func(bubble: Bubble) -> bool:
		return is_instance_valid(bubble.control) and bubble.control.is_visible_in_tree())
	for bubble: Bubble in standing:
		if not bubble.leader.is_empty():
			draw_multiline(bubble.leader, HudStyle.ink(null, &"text_dim"), 1.0)
	for bubble: Bubble in standing:
		draw_style_box(_style, bubble.rect)
		draw_string(font, bubble.rect.position + Vector2(PAD.x, PAD.y + font.get_ascent(FONT_SIZE)), bubble.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, HudStyle.ink(null, &"title"))

static func hold_name(seconds: float) -> String:
	if seconds < 0.0:
		return "Never"
	if seconds == 0.0:
		return "Always shown"
	return "Hold Alt for %d s" % roundi(seconds)
