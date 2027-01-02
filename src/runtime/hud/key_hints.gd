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
const FAR: float = 100.0
const LOOKUP_SECONDS: float = 0.2
const TESTS_A_FRAME: int = 20000
const LAYOUT: StringName = &"hud.key_hints.layout"

class Bubble:
	var control: Control
	var id: int
	var text: String
	var of: Rect2
	var turn: int
	var box := Vector2()
	var rect := Rect2()
	var leader := PackedVector2Array()

	func _init(whose: Control, words: String, at: Rect2, index: int) -> void:
		control = whose
		id = whose.get_instance_id()
		text = words
		of = at
		turn = index

class Wide:
	var bubble: Bubble
	var best: Rect2
	var least: float
	var area: Rect2
	var level: float
	var lefts := PackedVector2Array()
	var heads: Array[Rect2] = []
	var feet: Array[Rect2] = []
	var at: int = 0

class Layout:
	const PASSES_A_STEP: int = 12
	var seen: Array
	var bubbles: Array[Bubble]
	var tests: int = 0
	var _room: Rect2
	var _heads: Array[Rect2]
	var _feet: Array[Rect2]
	var _stood: Array[Bubble]
	var _order: Array[Bubble]
	var _kept: int = 0
	var _sought: int = 0
	var _traced: int = 0
	var _wide: Wide = null

	func _init(what: Array, view: Rect2, found: Array[Bubble], blocks: Array[Rect2]) -> void:
		seen = what
		bubbles = found
		_room = view.grow(-EDGE)
		_heads = KeyHints.in_order(blocks, false)
		_feet = KeyHints.in_order(blocks, true)
		_stood = found.filter(func(bubble: Bubble) -> bool: return bubble.rect.has_area() and bubble.rect.size == bubble.box)
		_stood.append_array(found.filter(func(bubble: Bubble) -> bool: return bubble.rect.has_area() and bubble.rect.size != bubble.box))
		_order = found.duplicate()
		_order.sort_custom(KeyHints.stands_before)

	func work(most: int) -> bool:
		tests = 0
		while _traced < bubbles.size():
			if tests > 0 and tests + _heads.size() * PASSES_A_STEP > most:
				return false
			step()
		return true

	func placed() -> Array[Bubble]:
		return bubbles.filter(func(bubble: Bubble) -> bool: return bubble.rect.has_area())

	func step() -> void:
		if _kept < _stood.size():
			keep(_stood[_kept])
			_kept += 1
		elif _wide != null:
			widen()
		elif _sought < _order.size():
			seek(_order[_sought])
			_sought += 1
		else:
			trace(bubbles[_traced])
			_traced += 1

	func keep(bubble: Bubble) -> void:
		var kept := Rect2(bubble.rect.position, bubble.box)
		bubble.rect = Rect2()
		if _room.encloses(kept) and not hits(kept):
			settle(bubble, kept)

	func seek(bubble: Bubble) -> void:
		if bubble.rect.has_area():
			return
		var near: Rect2 = nearby(bubble)
		if KeyHints.gap_to(bubble.of, near) <= FAR:
			settle(bubble, near)
		else:
			_wide = opened(bubble, near)

	func trace(bubble: Bubble) -> void:
		if bubble.rect.has_area() and KeyHints.gap_to(bubble.of, bubble.rect) > GAP * 2.0:
			tests += _heads.size() * 2
			bubble.leader = KeyHints.leader_of(bubble, _heads)

	func settle(bubble: Bubble, rect: Rect2) -> void:
		bubble.rect = rect
		if not rect.has_area():
			return
		var taken: Rect2 = rect.grow(APART)
		tests += _heads.size() * 2
		var at: int = 0
		while at < _heads.size() and _heads[at].position.y < taken.position.y:
			at += 1
		_heads.insert(at, taken)
		at = 0
		while at < _feet.size() and _feet[at].end.y > taken.end.y:
			at += 1
		_feet.insert(at, taken)

	func hits(box: Rect2) -> bool:
		tests += _heads.size()
		for other: Rect2 in _heads:
			if other.intersects(box):
				return true
		return false

	func nearby(bubble: Bubble) -> Rect2:
		var box: Vector2 = bubble.box
		var of: Rect2 = bubble.of
		var middle: Vector2 = of.get_center() - box * 0.5
		var lefts: Array[float] = [middle.x, of.end.x - box.x, of.position.x]
		var best: Rect2 = nearest(of, box, lefts, floorf(of.position.y - GAP - box.y), true)
		var least: float = KeyHints.away(of, best)
		if least <= GAP + 1.0:
			return best
		for x: float in [floorf(of.position.x - GAP - box.x), ceilf(of.end.x + GAP)]:
			var beside := Rect2(x, floorf(middle.y), box.x, box.y)
			if _room.encloses(beside) and not hits(beside):
				return beside
		var below: Rect2 = nearest(of, box, lefts, ceilf(of.end.y + GAP), false)
		return below if KeyHints.away(of, below) < least else best

	func nearest(of: Rect2, box: Vector2, lefts: Array[float], top: float, up: bool) -> Rect2:
		var best := Rect2()
		for x: float in lefts:
			var left: float = maxf(_room.position.x, floorf(minf(x, _room.end.x - box.x)))
			var found: Rect2 = slide(Rect2(left, top, box.x, box.y), up, _room, _feet if up else _heads)
			if KeyHints.away(of, found) < KeyHints.away(of, best):
				best = found
		return best

	func slide(box: Rect2, up: bool, room: Rect2, near: Array[Rect2]) -> Rect2:
		if not room.encloses(box):
			return Rect2()
		tests += near.size()
		for other: Rect2 in near:
			if other.intersects(box):
				box.position = Vector2(box.position.x, floorf(other.position.y - box.size.y) if up else ceilf(other.end.y))
		return box if room.encloses(box) else Rect2()

	func opened(bubble: Bubble, known: Rect2) -> Wide:
		var box: Vector2 = bubble.box
		var of: Rect2 = bubble.of
		var wide := Wide.new()
		wide.bubble = bubble
		wide.best = known
		wide.least = KeyHints.gap_to(of, known)
		wide.area = _room
		if known.has_area():
			wide.area = _room.intersection(of.grow_individual(wide.least + box.x, wide.least + box.y, wide.least + box.x, wide.least + box.y))
		wide.level = clampf(floorf(of.get_center().y - box.y * 0.5), wide.area.position.y, wide.area.end.y - box.y)
		tests += _heads.size() * 3
		for other: Rect2 in _feet:
			if other.intersects(wide.area):
				wide.feet.append(other)
		var lefts: Array[float] = [ceilf(wide.area.position.x)]
		for other: Rect2 in _heads:
			if other.intersects(wide.area):
				wide.heads.append(other)
				lefts.append(ceilf(other.end.x))
				lefts.append(floorf(other.position.x - box.x))
		for left: float in lefts:
			wide.lefts.append(Vector2(maxf(maxf(of.position.x - left - box.x, left - of.end.x), 0.0), left))
		wide.lefts.sort()
		return wide

	func widen() -> void:
		if _wide.at >= _wide.lefts.size() or _wide.lefts[_wide.at].x >= _wide.least:
			settle(_wide.bubble, _wide.best)
			_wide = null
			return
		var here: Vector2 = _wide.lefts[_wide.at]
		var box := Rect2(Vector2(here.y, _wide.level), _wide.bubble.box)
		for up: bool in [true, false]:
			var found: Rect2 = slide(box, up, _wide.area, _wide.feet if up else _wide.heads)
			var gap: float = KeyHints.gap_to(_wide.bubble.of, found)
			if gap < _wide.least:
				_wide.least = gap
				_wide.best = found
		while _wide.at < _wide.lefts.size() and _wide.lefts[_wide.at] == here:
			_wide.at += 1

var scope: Node = null
var hold_seconds: float = DEFAULT_HOLD
var shown: bool = false
var peeked: bool = false
var tests: int = 0
var layout: Layout = null
var _found: Array[Bubble] = []
var _seen: Array = []
var _view := Rect2()
var _standing: bool = false
var _looked: bool = false
var _worked: bool = false
var _restarted: bool = false
var _sizes: Dictionary[String, Vector2] = {}
var _since_lookup: float = LOOKUP_SECONDS
var _style: StyleBoxFlat = HudStyle.soft_panel(Color(0.04, 0.05, 0.07, 0.92), 5, PAD.x, PAD.y)

func _init() -> void:
	HudStyle.on_theme(self, func() -> void: _sizes.clear())
	name = "KeyHints"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

static func set_hint(control: Control, text: String) -> void:
	if text.is_empty():
		if control.has_meta(META):
			control.remove_meta(META)
	elif str(control.get_meta(META, "")) != text:
		control.set_meta(META, text)

static func hint_from(control: Control, words: Callable) -> void:
	control.set_meta(META, words)

static func hint_of(control: Control) -> String:
	var held: Variant = control.get_meta(META, "")
	if held is Callable:
		var words: Callable = held
		return str(words.call())
	return str(held)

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
	tests = 0
	set_shown(wanted())
	if not shown:
		return
	_since_lookup += delta
	if _looked:
		_looked = false
		return
	var resized: bool = get_viewport_rect() != _view
	var due: bool = _since_lookup >= LOOKUP_SECONDS
	if layout != null and not resized and (_restarted or not (due and _worked)):
		lay_out()
	elif due or resized:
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
	layout = null
	_standing = false
	_looked = on
	if on:
		look_up()
	queue_redraw()

func look_up() -> void:
	_since_lookup = 0.0
	_worked = false
	var found: Array[Bubble] = []
	var blocks: Array[Rect2] = []
	var view := Rect2()
	if scope != null and is_inside_tree():
		view = get_viewport_rect()
		collect(scope, view, Rect2(), found, blocks)
	if view != _view:
		_view = view
		layout = null
		_standing = false
		queue_redraw()
	var now: Array = [view, blocks]
	for bubble: Bubble in found:
		bubble.box = bubble_size(bubble.text)
		now.append([bubble.id, bubble.box, bubble.of])
	if now == _seen:
		layout = null
		var changed: bool = reworded(_found, found)
		if changed or not _standing:
			_standing = true
			queue_redraw()
	elif layout != null and now == layout.seen:
		reworded(layout.bubbles, found)
	else:
		var last: Dictionary[int, Bubble] = last_places()
		for bubble: Bubble in found:
			if last.has(bubble.id) and last[bubble.id].of == bubble.of:
				bubble.rect = last[bubble.id].rect
		_restarted = layout != null
		layout = Layout.new(now, view, found, blocks)

static func reworded(stood: Array[Bubble], found: Array[Bubble]) -> bool:
	var words: Dictionary[int, String] = {}
	for bubble: Bubble in found:
		words[bubble.id] = bubble.text
	var changed: bool = false
	for bubble: Bubble in stood:
		if bubble.text != words[bubble.id]:
			bubble.text = words[bubble.id]
			changed = true
	return changed

func last_places() -> Dictionary[int, Bubble]:
	var last: Dictionary[int, Bubble] = {}
	if _standing:
		for bubble: Bubble in _found:
			last[bubble.id] = bubble
	if layout != null:
		for bubble: Bubble in layout.placed():
			last[bubble.id] = bubble
	return last

func busy() -> bool:
	return layout != null

func settle() -> void:
	if not shown:
		return
	look_up()
	while busy():
		lay_out()

func lay_out() -> void:
	FrameBudget.begin(LAYOUT)
	var done: bool = layout.work(TESTS_A_FRAME)
	_worked = true
	tests = layout.tests
	if done:
		_seen = layout.seen
		_found = layout.placed()
		layout = null
		_standing = true
		queue_redraw()
	FrameBudget.end(LAYOUT)

func collect(node: Node, seen: Rect2, over: Rect2, found: Array[Bubble], blocks: Array[Rect2]) -> void:
	for child: Node in node.get_children():
		if child == self or child is Viewport:
			continue
		var part: Rect2 = seen
		var covered: Rect2 = over
		var control := child as Control
		if control != null:
			if not control.visible:
				continue
			var at: Rect2 = control.get_global_rect().intersection(seen)
			if at.has_area() and control.is_visible_in_tree():
				var text: String = hint_of(control)
				if not text.is_empty():
					found.append(Bubble.new(control, text, at, found.size()))
					blocks.append(at)
					covered = at
				else:
					for whole: Rect2 in words_at(control):
						var words: Rect2 = whole.intersection(seen)
						if words.has_area() and not over.encloses(words):
							blocks.append(words)
							covered = words
					if control.has_method(KEPT_CLEAR):
						covered = at
			if control.clip_contents:
				if not at.has_area():
					continue
				part = at
		elif child is CanvasItem and not (child as CanvasItem).visible:
			continue
		elif child is CanvasLayer and not (child as CanvasLayer).visible:
			continue
		collect(child, part, covered, found, blocks)

static func words_at(control: Control) -> Array[Rect2]:
	var words: Array[Rect2] = []
	if control.has_method(KEPT_CLEAR):
		words = control.call(KEPT_CLEAR)
	elif control is TabContainer:
		var pages := control as TabContainer
		if pages.tabs_visible:
			words.append(pages.get_tab_bar().get_global_rect())
	elif speaks(control):
		words.append(control.get_global_rect())
	return words

static func speaks(control: Control) -> bool:
	if control is RichTextLabel:
		return PassingText.is_written(control as RichTextLabel)
	if control is Label:
		return not (control as Label).text.is_empty()
	if control is Range:
		return not control is ScrollBar
	return control is BaseButton or control is LineEdit or control is TextEdit or control is ItemList or control is Tree \
		or control is TabBar or control is MenuBar or control.has_method(&"_draw")

static func stands_before(one: Bubble, other: Bubble) -> bool:
	if one.of.position.y != other.of.position.y:
		return one.of.position.y < other.of.position.y
	if one.of.position.x != other.of.position.x:
		return one.of.position.x < other.of.position.x
	return one.turn < other.turn

static func in_order(blocks: Array[Rect2], by_foot: bool) -> Array[Rect2]:
	var levels := PackedVector2Array()
	for index: int in range(blocks.size()):
		levels.append(Vector2(-blocks[index].end.y if by_foot else blocks[index].position.y, index))
	levels.sort()
	var ordered: Array[Rect2] = []
	for level: Vector2 in levels:
		ordered.append(blocks[int(level.y)])
	return ordered

func bubble_size(text: String) -> Vector2:
	var widest: String = text
	for digit: int in range(1, 10):
		widest = widest.replace(str(digit), "0")
	if not _sizes.has(widest):
		var font: Font = get_theme_default_font()
		var words: Vector2 = font.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		_sizes[widest] = Vector2(words.x + PAD.x * 2.0, font.get_height(FONT_SIZE) + PAD.y * 2.0).ceil()
	return _sizes[widest]

static func gap_to(of: Rect2, box: Rect2) -> float:
	return (of.position - box.end).max(box.position - of.end).max(Vector2.ZERO).length() if box.has_area() else INF

static func away(of: Rect2, box: Rect2) -> float:
	return maxf(of.position.y - box.end.y, box.position.y - of.end.y) if box.has_area() else INF

static func leader_of(bubble: Bubble, taken: Array[Rect2]) -> PackedVector2Array:
	var line := PackedVector2Array()
	var of: Rect2 = bubble.of
	var rect: Rect2 = bubble.rect
	var middle: Vector2 = of.get_center().floor() + Vector2(0.5, 0.5)
	var edge: float = of.position.y if rect.end.y <= of.position.y else of.end.y
	var left: float = maxf(of.position.x, rect.position.x + PAD.x)
	var right: float = minf(of.end.x, rect.end.x - PAD.x)
	if left <= right:
		var x: float = clampf(middle.x, left, right)
		return broken(Vector2(x, edge), Vector2(x, rect.end.y if rect.end.y <= of.position.y else rect.position.y), taken)
	var side: float = rect.end.x if rect.end.x < middle.x else rect.position.x
	var y: float = floorf(rect.get_center().y) + 0.5
	if y < of.position.y or y > of.end.y:
		line.append_array(broken(Vector2(middle.x, edge), Vector2(middle.x, y), taken))
	line.append_array(broken(Vector2(middle.x, y), Vector2(side, y), taken))
	return line

static func broken(one: Vector2, other: Vector2, taken: Array[Rect2]) -> PackedVector2Array:
	var line := PackedVector2Array()
	var upright: bool = one.x == other.x
	var along: int = Vector2.AXIS_Y if upright else Vector2.AXIS_X
	var across: int = Vector2.AXIS_X if upright else Vector2.AXIS_Y
	var from: Vector2 = one if one[along] < other[along] else other
	var to: Vector2 = other if one[along] < other[along] else one
	var cuts: Array[Rect2] = []
	for cut: Rect2 in taken:
		if cut.position[across] < one[across] and cut.end[across] > one[across] \
				and cut.end[along] > from[along] and cut.position[along] < to[along]:
			cuts.append(cut)
	cuts.sort_custom(func(first: Rect2, second: Rect2) -> bool: return first.position[along] < second.position[along])
	for cut: Rect2 in cuts:
		if cut.position[along] > from[along]:
			var stop: Vector2 = from
			stop[along] = cut.position[along]
			line.append_array([from, stop])
		from[along] = maxf(from[along], cut.end[along])
	if to[along] > from[along]:
		line.append_array([from, to])
	return line

func standing() -> Array[Bubble]:
	var stood: Array[Bubble] = []
	if shown and _standing:
		stood = _found
	return stood

func rects() -> Array[Rect2]:
	var stood: Array[Rect2] = []
	for bubble: Bubble in standing():
		stood.append(bubble.rect)
	return stood

func texts() -> PackedStringArray:
	var said: PackedStringArray = []
	for bubble: Bubble in standing():
		said.append(bubble.text)
	return said

func _draw() -> void:
	var font: Font = get_theme_default_font()
	var drawn: Array[Bubble] = standing().filter(func(bubble: Bubble) -> bool:
		return is_instance_valid(bubble.control) and bubble.control.is_visible_in_tree())
	for bubble: Bubble in drawn:
		if not bubble.leader.is_empty():
			draw_multiline(bubble.leader, HudStyle.ink(null, &"text_dim"), 1.0)
	for bubble: Bubble in drawn:
		draw_style_box(_style, bubble.rect)
		draw_string(font, bubble.rect.position + Vector2(PAD.x, PAD.y + font.get_ascent(FONT_SIZE)), bubble.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, HudStyle.ink(null, &"title"))

static func hold_name(seconds: float) -> String:
	if seconds < 0.0:
		return "Never"
	if seconds == 0.0:
		return "Always shown"
	return "Hold Alt for %d s" % roundi(seconds)
