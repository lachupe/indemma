class_name RoomList
extends Control


signal row_clicked(kind: StringName, key: Variant)
signal row_pressed(kind: StringName, key: Variant, press: InputEventMouseButton)
signal unfold_pressed(members: Array)

const ROW: float = HudStyle.ROW
const PAD: float = 4.0
const GAP: float = 10.0
const DOT: String = " · "
const LEAST_STATE: float = 30.0
const BAR: float = 3.0
const WHEEL_ROWS: float = 2.0
const HOVER_ALPHA: float = 0.09
const PICKED := Color(0.90, 0.82, 0.58, 0.24)
const DOT_COLOUR := Color(0.62, 0.68, 0.72, 0.5)
const BAR_COLOUR := Color(0.62, 0.68, 0.72, 0.4)
const ATTACKER_PULSE := Color(0.72, 0.16, 0.12, 0.42)
const PULSE_SECONDS: float = 0.7
const MARKS_WIDTH: float = 22.0
const SETTLE_MSEC: int = 400
const ATTACK_MARK: String = "!"

var rows: Array[Dictionary] = []
var message: String = ""
var picked: Variant = null
var target: Variant = null
var marked: bool = false
var hovered: int = -1
var scroll: float = 0.0
var redraws: int = 0
var prose_font: Font = null
var font_size: int = HudStyle.SMALL_SIZE
var wrap: bool = false

var _just_unfolded: bool = false
var _laid: Array[Dictionary] = []
var _laid_width: float = -1.0
var _drawn_width: float = -1.0
var _pointer := Vector2(-1.0, -1.0)
var _tops: PackedFloat32Array = []
var _heights: PackedFloat32Array = []
var pulses: Dictionary = {}
var clock: Callable = Time.get_ticks_msec
var _shifted_at: int = -SETTLE_MSEC

func _init() -> void:
	set_process(false)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.keep_keys_away(self)
	resized.connect(_resized)
	mouse_exited.connect(func() -> void: point_at(Vector2(-1.0, -1.0)))

func set_rows(fresh: Array[Dictionary], said: String = "") -> void:
	if fresh == rows and said == message:
		return
	var under: Variant = key_at(hovered)
	rows = fresh
	message = said
	_laid_width = -1.0
	scroll = clampf(scroll, 0.0, max_scroll())
	hovered = row_at(_pointer)
	if marked and under != null and not same_key(under, key_at(hovered)):
		_shifted_at = now()
	_changed()

func now() -> int:
	return int(clock.call())

func key_at(index: int) -> Variant:
	return rows[index].get("key") if index >= 0 and index < rows.size() else null

static func same_key(one: Variant, other: Variant) -> bool:
	return typeof(one) == typeof(other) and one == other

func settling() -> bool:
	return marked and now() - _shifted_at < SETTLE_MSEC

func set_marked(on: bool) -> void:
	if on == marked:
		return
	marked = on
	_laid_width = -1.0
	_changed()

func set_target(key: Variant) -> void:
	if same_key(key, target):
		return
	target = key
	_changed()

func pulse(key: Variant) -> bool:
	for row: Dictionary in rows:
		var own: Variant = row.get("key")
		if typeof(own) == typeof(key) and own == key:
			pulses[key] = 1.0
			set_process(true)
			queue_redraw()
			return true
	return false

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.room_list")
	process_frame_work(delta)
	FrameBudget.end(&"hud.room_list")

func process_frame_work(delta: float) -> void:
	for key: Variant in pulses.keys():
		pulses[key] = float(pulses[key]) - delta / PULSE_SECONDS
		if float(pulses[key]) <= 0.0:
			pulses.erase(key)
	queue_redraw()
	if pulses.is_empty():
		set_process(false)

func set_picked(key: Variant) -> void:
	if typeof(key) == typeof(picked) and key == picked:
		return
	picked = key
	_changed()

func set_wrap(on: bool) -> void:
	if on == wrap:
		return
	wrap = on
	_laid_width = -1.0
	_changed()

func _changed() -> void:
	_drawn_width = -1.0
	redraws += 1
	queue_redraw()

func _resized() -> void:
	_laid_width = -1.0
	scroll = clampf(scroll, 0.0, max_scroll())
	_changed()


func line_height() -> float:
	if font_size == HudStyle.SMALL_SIZE:
		return ROW
	return maxf(ROW, ceilf(font().get_height(font_size)) + 3.0)

func total_height() -> float:
	lay()
	return _tops[-1] + _heights[-1] if not _tops.is_empty() else 0.0

func max_scroll() -> float:
	return maxf(total_height() - size.y, 0.0)

func row_at(point: Vector2) -> int:
	if not message.is_empty() or point.x < 0.0 or point.y < 0.0 or point.x >= size.x or point.y >= size.y:
		return -1
	lay()
	var y: float = point.y + scroll
	for index: int in range(_tops.size()):
		if y >= _tops[index] and y < _tops[index] + _heights[index]:
			return index
	return -1

func row_rect(index: int) -> Rect2:
	lay()
	if index < 0 or index >= _tops.size():
		return Rect2(0.0, index * line_height() - scroll, size.x, line_height())
	return Rect2(0.0, _tops[index] - scroll, size.x, _heights[index])

func rows_in_sight() -> int:
	lay()
	var count: int = 0
	for index: int in range(_tops.size()):
		if _tops[index] + _heights[index] <= size.y + 0.01:
			count += 1
	return count

func scroll_to(to: float) -> void:
	var wanted: float = clampf(to, 0.0, max_scroll())
	if is_equal_approx(wanted, scroll):
		return
	scroll = wanted
	hovered = row_at(_pointer)
	_changed()

func point_at(point: Vector2) -> void:
	_pointer = point
	var under: int = row_at(point)
	if under != hovered:
		hovered = under
		_changed()
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hovered >= 0 else Control.CURSOR_ARROW

func _has_point(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	return max_scroll() > 0.0 or row_at(point) >= 0

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		point_at((event as InputEventMouseMotion).position)
		return
	var press := event as InputEventMouseButton
	if press == null or not press.pressed:
		return
	match press.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			if max_scroll() > 0.0:
				var step: float = line_height() * WHEEL_ROWS
				scroll_to(scroll + (step if press.button_index == MOUSE_BUTTON_WHEEL_DOWN else -step))
				accept_event()
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			point_at(press.position)
			var index: int = row_at(press.position)
			if index >= 0:
				accept_event()
				if settling() or (press.double_click and _just_unfolded):
					return
				_just_unfolded = false
				if press.button_index == MOUSE_BUTTON_LEFT and fold_rect(index).has_point(press.position):
					_just_unfolded = true
					unfold_pressed.emit(TypedRead.arr(rows[index], "members"))
					return
				row_pressed.emit(rows[index].get("kind", &""), rows[index].get("key"), press)
				if press.button_index == MOUSE_BUTTON_LEFT:
					row_clicked.emit(rows[index].get("kind", &""), rows[index].get("key"))


func _get_tooltip(at: Vector2) -> String:
	var index: int = row_at(at)
	return TypedRead.text(rows[index], "sentence") if index >= 0 and rows[index].has("runs") else ""

func fold_rect(index: int) -> Rect2:
	lay()
	if index < 0 or index >= _laid.size() or not _laid[index].has("lines"):
		return Rect2()
	var y: float = _tops[index] - scroll
	for runs: Array in _laid[index]["lines"]:
		var x: float = text_left()
		for run: Array in runs:
			var width: float = width_of(str(run[0]))
			if run.size() > 3 and run[3] == RoomRows.UNFOLD:
				return Rect2(x, y, width, line_height())
			x += width
		y += line_height()
	return Rect2()

func attackers_out_of_sight() -> Vector2i:
	lay()
	var out := Vector2i.ZERO
	for index: int in range(_tops.size()):
		if not TypedRead.flag(rows[index], "attacker"):
			continue
		if _tops[index] + _heights[index] * 0.5 <= scroll:
			out.x += 1
		elif _tops[index] + _heights[index] * 0.5 >= scroll + size.y:
			out.y += 1
	return out

static func row_text(row: Dictionary) -> String:
	if row.has("runs"):
		var said: String = RoomRows.words_of(row).strip_edges()
		var last: String = TypedRead.text(row, "word")
		return said if last.is_empty() else said + DOT + last
	var parts: PackedStringArray = [str(row.get("name", "")) + str(row.get("tail", ""))]
	for field: String in ["state", "word"]:
		if not str(row.get(field, "")).is_empty():
			parts.append(str(row[field]))
	return DOT.join(parts)

func text() -> String:
	if not message.is_empty():
		return message
	var lines: PackedStringArray = []
	for row: Dictionary in rows:
		lines.append(row_text(row))
	return "\n".join(lines)

func laid(index: int) -> Dictionary:
	lay()
	return _laid[index] if index >= 0 and index < _laid.size() else {}

func font() -> Font:
	return prose_font if prose_font != null else get_theme_font(&"font", &"Label")

func natural_height() -> float:
	return line_height() if not message.is_empty() else total_height()

func width_of(words: String) -> float:
	return font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x if not words.is_empty() else 0.0

func drawn_width() -> float:
	if _drawn_width < 0.0:
		_drawn_width = _measure_drawn_width()
	return _drawn_width

func _measure_drawn_width() -> float:
	if not message.is_empty():
		return minf(size.x, PAD + width_of(cut(message, size.x - PAD * 2.0)))
	lay()
	var far: float = BAR if max_scroll() > 0.0 else 0.0
	var left: float = text_left()
	for index: int in range(_laid.size()):
		if _tops[index] + _heights[index] <= scroll:
			continue
		if _tops[index] >= scroll + size.y:
			break
		var shown: Dictionary = _laid[index]
		if not str(shown["word"]).is_empty():
			return minf(size.x, left + row_width())
		if shown.has("lines"):
			var y: float = _tops[index] - scroll
			var line_height_now: float = line_height()
			for runs: Array in shown["lines"]:
				if y + line_height_now > 0.0 and y < size.y:
					var width: float = left
					for run: Array in runs:
						width += width_of(str(run[0]))
					far = maxf(far, width)
				y += line_height_now
		else:
			var line: String = str(shown.get("sentence", shown["name"]))
			var state: String = str(shown["state"])
			var width: float = left + width_of(line) + width_of(str(rows[index].get("tail", "")))
			if not state.is_empty():
				width += width_of(DOT) + width_of(state)
			far = maxf(far, width)
	return minf(size.x, far)

func row_width() -> float:
	if wrap:
		return size.x - PAD * 2.0 - (BAR + 2.0) - marks_width()
	return size.x - PAD * 2.0 - marks_width() - (BAR + 2.0 if rows.size() * ROW > size.y else 0.0)

func lay() -> void:
	if is_equal_approx(_laid_width, size.x) and _laid.size() == rows.size() and _tops.size() == rows.size():
		return
	_laid_width = size.x
	_laid.clear()
	_tops.clear()
	_heights.clear()
	if wrap:
		_lay_wrapped()
		return
	var room: float = row_width()
	var dot: float = width_of(DOT)
	for row: Dictionary in rows:
		if row.has("runs"):
			_laid.append(laid_runs(row, room))
			continue
		var named: String = str(row.get("name", ""))
		var state: String = str(row.get("state", ""))
		var word: String = str(row.get("word", ""))
		var sentence: String = str(row.get("sentence", ""))
		if not sentence.is_empty():
			_laid.append({"name": named, "state": "", "word": "", "sentence": cut(sentence, room - width_of(str(row.get("tail", ""))))})
			continue
		var kept: float = width_of(named) + width_of(str(row.get("tail", "")))
		var stated: float = dot + width_of(state) if not state.is_empty() else 0.0
		if not word.is_empty() and kept + stated + GAP + width_of(word) > room:
			word = ""
		if kept + stated > room:
			var left: float = room - kept - dot
			if left >= LEAST_STATE:
				state = cut(state, left)
			else:
				state = ""
				named = cut(named, room - width_of(str(row.get("tail", ""))))
		_laid.append({"name": named, "state": state, "word": word})
	var line: float = line_height()
	for index: int in range(rows.size()):
		_tops.append(index * line)
		_heights.append(line)

func laid_runs(row: Dictionary, room: float) -> Dictionary:
	var word: String = TypedRead.text(row, "word")
	var kept: float = width_of(word) + GAP if not word.is_empty() else 0.0
	if kept > room * 0.5:
		word = ""
		kept = 0.0
	return {"name": TypedRead.text(row, "name"), "state": "", "word": word, "lines": [fit_runs(TypedRead.arr(row, "runs"), room - kept)]}

func fit_runs(runs: Array, room: float) -> Array:
	var fitted: Array = []
	var used: float = 0.0
	for run: Array in runs:
		var words: String = run[0]
		if words.is_empty():
			continue
		var width: float = width_of(words)
		if used + width > room:
			var short: Array = run.duplicate()
			short[0] = cut(words, room - used)
			fitted.append(short)
			break
		fitted.append(run)
		used += width
	return fitted

func _lay_wrapped() -> void:
	var room: float = row_width()
	var line: float = line_height()
	var top: float = 0.0
	for row: Dictionary in rows:
		var runs: Array = row_runs(row)
		var lines: Array = [[]] if room < 40.0 else wrap_runs(runs, room)
		if room < 40.0:
			for run: Array in runs:
				lines[0].append(run)
		_laid.append({"name": str(row.get("name", "")), "state": str(row.get("state", "")), "word": str(row.get("word", "")),
			"sentence": str(row.get("sentence", "")), "lines": lines})
		if str(row.get("sentence", "")).is_empty():
			_laid[-1].erase("sentence")
		_tops.append(top)
		_heights.append(line * maxi(lines.size(), 1))
		top += _heights[-1]

func row_runs(row: Dictionary) -> Array:
	var runs: Array = []
	if row.has("runs"):
		runs = TypedRead.arr(row, "runs").duplicate()
		if not TypedRead.text(row, "word").is_empty():
			runs.append(["  " + TypedRead.text(row, "word"), HudStyle.ink(null, &"text_dim")])
		return runs
	var colour: Color = row.get("colour", HudStyle.ink(null, &"text"))
	var sentence: String = str(row.get("sentence", ""))
	var tail: String = str(row.get("tail", ""))
	if not sentence.is_empty():
		var plain: Color = plain_colour(row)
		var named: String = str(row.get("name", ""))
		var start: int = sentence.to_lower().find(named.to_lower()) if not named.is_empty() else -1
		if start < 0:
			runs.append([sentence, plain if colour == HudStyle.ink(null, &"text") else colour])
		else:
			runs.append([sentence.left(start), plain])
			runs.append([sentence.substr(start, named.length()), colour])
			runs.append([sentence.substr(start + named.length()), plain])
		runs.append([tail, HudStyle.ink(null, &"text_dim")])
		return runs
	runs.append([str(row.get("name", "")), colour])
	runs.append([tail, HudStyle.ink(null, &"text_dim")])
	if not str(row.get("state", "")).is_empty():
		runs.append([DOT, DOT_COLOUR])
		runs.append([str(row["state"]), row.get("state_colour", HudStyle.ink(null, &"text_dim"))])
	if not str(row.get("word", "")).is_empty():
		runs.append(["  " + str(row["word"]), HudStyle.ink(null, &"text_dim")])
	return runs

func wrap_runs(runs: Array, room: float) -> Array:
	var lines: Array = [[]]
	var used: float = 0.0
	for run: Array in runs:
		var colour: Color = run[1]
		var pieces: PackedStringArray = []
		var current: String = ""
		for character: String in str(run[0]):
			if character == " " and not current.strip_edges().is_empty():
				pieces.append(current)
				current = ""
			current += character
		if not current.is_empty():
			pieces.append(current)
		for piece: String in pieces:
			var width: float = width_of(piece)
			if used + width > room and used > 0.0:
				lines.append([])
				used = 0.0
				piece = piece.strip_edges(true, false)
				width = width_of(piece)
			if width > room:
				piece = cut(piece, room)
				width = width_of(piece)
			var line: Array = lines[-1]
			if not line.is_empty() and line[-1].slice(1) == run.slice(1):
				line[-1][0] += piece
			else:
				line.append([piece] + run.slice(1))
			used += width
	return lines

static func fit_words(words: String, room: float, face: Font, size: int) -> String:
	return fit_with(words, room, func(text: String) -> float:
		return face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x)

static func fit_with(words: String, room: float, width: Callable) -> String:
	if words.is_empty() or float(width.call(words)) <= room:
		return words
	var low: int = 0
	var high: int = words.length() - 1
	while low < high:
		var middle: int = (low + high + 1) / 2
		if float(width.call(words.left(middle).strip_edges() + "…")) <= room:
			low = middle
		else:
			high = middle - 1
	return words.left(low).strip_edges() + "…" if low > 0 else ""

func cut(words: String, room: float) -> String:
	return fit_words(words, room, font(), font_size)

func _draw() -> void:
	var face: Font = font()
	var type: int = font_size
	var line: float = line_height()
	var baseline: float = (line - face.get_height(type)) * 0.5 + face.get_ascent(type)
	if not message.is_empty():
		draw_string(face, Vector2(PAD, baseline), cut(message, size.x - PAD * 2.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, type, HudStyle.ink(null, &"text_dim"))
		return
	lay()
	var room: float = row_width()
	for index: int in range(rows.size()):
		var row: Dictionary = rows[index]
		var top: float = _tops[index] - scroll
		var tall: float = _heights[index]
		if top + tall < 0.0:
			continue
		if top > size.y:
			break
		var key: Variant = row.get("key")
		if picked != null and typeof(key) == typeof(picked) and key == picked:
			draw_rect(Rect2(0.0, top, size.x, tall), PICKED)
		if index == hovered:
			draw_rect(Rect2(0.0, top, size.x, tall), HudStyle.fade(HOVER_ALPHA))
		elif marked and hovered >= 0 and same_key(rows[hovered].get("foe"), key):
			draw_rect(Rect2(0.0, top, size.x, tall), HudStyle.fade(HOVER_ALPHA))
		if marked:
			draw_marks(face, row, top, baseline)
		if key != null and pulses.has(key):
			draw_rect(Rect2(0.0, top, size.x, tall), Color(ATTACKER_PULSE, ATTACKER_PULSE.a * float(pulses[key])))
		var shown: Dictionary = _laid[index]
		if shown.has("lines"):
			var y: float = top + baseline
			for runs: Array in shown["lines"]:
				var x: float = text_left()
				for run: Array in runs:
					x += write(HudStyle.monospace(true) if run.size() > 2 and run[2] else face, Vector2(x, y), str(run[0]), run[1])
				y += line
			if row.has("runs") and not wrap and not str(shown["word"]).is_empty():
				write(face, Vector2(text_left() + room - width_of(str(shown["word"])), top + baseline), str(shown["word"]), HudStyle.ink(null, &"text_dim"))
			continue
		var at := Vector2(text_left(), top + baseline)
		if shown.has("sentence"):
			at.x += write_sentence(face, at, str(shown["sentence"]), str(row.get("name", "")), row.get("colour", HudStyle.ink(null, &"text")),
				plain_colour(row))
			write(face, at, str(row.get("tail", "")), HudStyle.ink(null, &"text_dim"))
			continue
		at.x += write(face, at, str(shown["name"]), row.get("colour", HudStyle.ink(null, &"text")))
		at.x += write(face, at, str(row.get("tail", "")), HudStyle.ink(null, &"text_dim"))
		if not str(shown["state"]).is_empty():
			at.x += write(face, at, DOT, DOT_COLOUR)
			write(face, at, str(shown["state"]), row.get("state_colour", HudStyle.ink(null, &"text_dim")))
		var word: String = str(shown["word"])
		if not word.is_empty():
			var word_at := Vector2(text_left() + room - width_of(word), top + baseline)
			draw_string_outline(face, word_at, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, HudStyle.GLANCE_OUTLINE,
				HudStyle.ink(self, &"glance_outline"))
			draw_string(face, word_at, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, HudStyle.ink(self, &"text"))
	if marked:
		draw_out_of_sight(face, baseline)
	if max_scroll() > 0.0:
		var whole: float = total_height()
		draw_rect(Rect2(0.0, scroll / whole * size.y, BAR, size.y / whole * size.y), BAR_COLOUR)

static func plain_colour(row: Dictionary) -> Color:
	if bool(row.get("attacker", false)):
		return HudStyle.ink(null, &"danger")
	return HudStyle.ink(null, &"text_dim") if row.get("kind") == &"thing" else HudStyle.ink(null, &"text")

func draw_marks(face: Font, row: Dictionary, top: float, baseline: float) -> void:
	var left: float = PAD + bar_width()
	if TypedRead.flag(row, "attacker"):
		write(HudStyle.monospace(true), Vector2(left, top + baseline), ATTACK_MARK, HudStyle.ink(null, &"danger"))
	var centre := Vector2(left + 13.0, top + line_height() * 0.5)
	var key: Variant = row.get("key")
	if target != null and same_key(key, target):
		draw_circle(centre, 2.5, HudStyle.ink(null, &"danger"), true, -1.0, true)
	if picked != null and same_key(key, picked):
		draw_circle(centre, 4.5, HudStyle.ink(null, &"mana").lightened(0.4), false, 1.5, true)

func draw_out_of_sight(face: Font, baseline: float) -> void:
	var out: Vector2i = attackers_out_of_sight()
	for side: Array in [["↑", out.x, 0.0], ["↓", out.y, size.y - line_height()]]:
		var count: int = side[1]
		if count == 0:
			continue
		var words: String = "%s %d attacking you" % [side[0], count]
		var top: float = side[2]
		var at := Vector2(size.x - PAD - width_of(words), top)
		draw_rect(Rect2(at - Vector2(PAD, 0.0), Vector2(size.x - at.x + PAD, line_height())), HudStyle.ink(self, &"surface_dense"))
		write(face, at + Vector2(0.0, baseline), words, HudStyle.ink(null, &"danger"))

func marks_width() -> float:
	return MARKS_WIDTH if marked else 0.0

func bar_width() -> float:
	return BAR + 2.0 if wrap or max_scroll() > 0.0 else 0.0

func text_left() -> float:
	return PAD + marks_width() + (BAR + 2.0 if wrap or max_scroll() > 0.0 else 0.0)

func write(face: Font, at: Vector2, words: String, colour: Color) -> float:
	if words.is_empty():
		return 0.0
	draw_string(face, at + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, HudStyle.SHADOW)
	draw_string(face, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, colour)
	return width_of(words)

func write_sentence(face: Font, at: Vector2, sentence: String, named: String, colour: Color, plain: Color) -> float:
	var start: int = sentence.to_lower().find(named.to_lower()) if not named.is_empty() else -1
	if start < 0:
		return write(face, at, sentence, plain if colour == HudStyle.ink(null, &"text") else colour)
	var x: float = at.x
	x += write(face, Vector2(x, at.y), sentence.left(start), plain)
	x += write(face, Vector2(x, at.y), sentence.substr(start, named.length()), colour)
	x += write(face, Vector2(x, at.y), sentence.substr(start + named.length()), plain)
	return x - at.x
