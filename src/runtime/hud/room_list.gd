class_name RoomList
extends Control

# One list of the room card (docs/current/hud-and-input.md, "Room card, thing card and examine dialog"; InfoBar has two: the people, the things): a row per
# figure or object, 16 high in the small type, drawn by this one control. No node per row: lay() keeps each row's
# top and height. It
# is drawn again only when what it shows differs (set_rows(), set_picked(), the row under the pointer, a
# scroll, its width), since Room.Chars restates the room every few moments in a fight.
#
# A row is plain data, made by whoever fills the list:
#   kind, key      what it stands for and which one: handed back by row_clicked, and `key` is what set_picked() marks
#   name, colour   its name, in its own colour
#   tail           what belongs to the name and is never cut ("×3"), dim; "" for none
#   state, state_colour   one state after a thin dot ("fighting you", "locked"); "" for none
#   word           at the row's end, dim: the word its verbs will use ("2.orc"); "" for none
#   sentence       MUME's own sentence for it ("A big orc is here, fighting YOU!"), drawn in place of the name, the
#                  state and the word where it is given (HUD v1 §4: the room as MUME-like prose), the name in it in
#                  the row's colour and the rest plain; cut with an ellipsis at its end where it is too long
# With `wrap` off nothing wraps: where the row is too narrow the word goes first, then the state takes the ellipsis,
# then the name (lay()). With `wrap` on a row too long for the width goes on over as many lines as it needs, and a
# row is then as tall as its lines, so a click still lands on the row it is in. The room card keeps it off while the
# card is at least as wide as the 80 characters of prose it fits by default, and turns it on only where it is
# narrower (InfoBar._update_prose_wrap(), FEAT.27; FEAT.26 had asked for it always on). A list longer than its height scrolls by the wheel, with a
# thin mark at its left edge (round 4).
#
# The row under the pointer lights; the picked one keeps one ground colour. A left click on a row says so
# (row_clicked), and any of the three buttons (row_pressed, FIX.239), and does nothing itself. With `message` set the list is one dim line and takes no click.

## A left click on a row: its `kind` and `key`.
signal row_clicked(kind: StringName, key: Variant)
## A left, right or middle press on a row, with the press itself (its button and modifiers), FIX.239: a figure's row
## answers every button as the figure does in the world.
signal row_pressed(kind: StringName, key: Variant, press: InputEventMouseButton)

## A row's height, in pixels: HudStyle.ROW, the list rows' target (FIX.452: the most-clicked list in play).
const ROW: float = HudStyle.ROW
## What a row leaves at its left and right edge.
const PAD: float = 4.0
## What is left between the state and the word at the row's end.
const GAP: float = 10.0
## The thin dot between a name and its state.
const DOT: String = " · "
## The least width worth an ellipsis: a state with less room than this is left out.
const LEAST_STATE: float = 30.0
## The scroll mark's width, at the left edge.
const BAR: float = 3.0
## How far one notch of the wheel scrolls, in rows.
const WHEEL_ROWS: float = 2.0
## The ground of the row under the pointer, and of the picked one.
const HOVER_ALPHA: float = 0.09
const PICKED := Color(0.90, 0.82, 0.58, 0.24)
const DOT_COLOUR := Color(0.62, 0.68, 0.72, 0.5)
const BAR_COLOUR := Color(0.62, 0.68, 0.72, 0.4)
## A row whose figure fights the player (`attacker` true; FEAT.25 decision 13): its whole line in the danger colour,
## and at each new hit a red ground that fades over PULSE_SECONDS.
const ATTACKER_PULSE := Color(0.72, 0.16, 0.12, 0.42)
const PULSE_SECONDS: float = 0.7

var rows: Array[Dictionary] = []
## Said in place of the rows ("Nothing observed here: your body is elsewhere."); "" for none.
var message: String = ""
## The key of the row that is marked as picked, or null.
var picked: Variant = null
## The row under the pointer, or -1.
var hovered: int = -1
## How far down the list is scrolled, in pixels.
var scroll: float = 0.0
## How many times a new drawing was asked for: what the tests count to see that an unchanged list is left alone.
var redraws: int = 0
## The type the rows are drawn in: the Label's font where none is given (InfoBar gives the monospace).
var prose_font: Font = null
## The type's size; a size other than SMALL_SIZE makes a line as tall as the type wants (line_height()).
var font_size: int = HudStyle.SMALL_SIZE
## Whether a row too long for the width wraps onto further lines rather than being cut.
var wrap: bool = false

## The rows as they are drawn at the width they were last laid out for: {name, state, word}, cut as lay() cut them.
var _laid: Array[Dictionary] = []
var _laid_width: float = -1.0
## Where the pointer is, in the list's own coordinates; outside it, (-1, -1).
var _pointer := Vector2(-1.0, -1.0)
## Each row's top and height, in pixels from the list's top unscrolled, as lay() last measured them.
var _tops: PackedFloat32Array = []
var _heights: PackedFloat32Array = []
## The rows pulsing after a hit, by key: how much of the pulse is left, 1 down to 0.
var pulses: Dictionary = {}

func _init() -> void:
	set_process(false)
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.keep_keys_away(self)
	resized.connect(_resized)
	mouse_exited.connect(func() -> void: point_at(Vector2(-1.0, -1.0)))

## The list's rows, or with `said` one dim line in their place. The same rows again change nothing, and the
## list stays scrolled where it was.
func set_rows(fresh: Array[Dictionary], said: String = "") -> void:
	if fresh == rows and said == message:
		return
	rows = fresh
	message = said
	_laid_width = -1.0
	scroll = clampf(scroll, 0.0, max_scroll())
	hovered = row_at(_pointer)
	_changed()

## A hit by the figure of row `key`: its row pulses once (FEAT.25 decision 13). False where no row has that key.
func pulse(key: Variant) -> bool:
	for row: Dictionary in rows:
		var own: Variant = row.get("key")
		if typeof(own) == typeof(key) and own == key:
			pulses[key] = 1.0
			set_process(true)
			queue_redraw()
			return true
	return false

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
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

## Marks the row whose key is `key` as the picked one; null for none.
func set_picked(key: Variant) -> void:
	if typeof(key) == typeof(picked) and key == picked:
		return
	picked = key
	_changed()

## The rows' width with wrap on or off (`wrap`), laid out again where it changes.
func set_wrap(on: bool) -> void:
	if on == wrap:
		return
	wrap = on
	_laid_width = -1.0
	_changed()

func _changed() -> void:
	redraws += 1
	queue_redraw()

func _resized() -> void:
	_laid_width = -1.0
	scroll = clampf(scroll, 0.0, max_scroll())
	_changed()

# -- Where the rows are -----------------------------------------------------------------------------------------

## How tall one line of a row is: the type's height and a little air, never under ROW (FIX.452: a row is a 20 px
## target whatever the type).
func line_height() -> float:
	if font_size == HudStyle.SMALL_SIZE:
		return ROW
	return maxf(ROW, ceilf(font().get_height(font_size)) + 3.0)

## How tall all the rows are together.
func total_height() -> float:
	lay()
	return _tops[-1] + _heights[-1] if not _tops.is_empty() else 0.0

## How far the list can be scrolled: nothing while every row fits.
func max_scroll() -> float:
	return maxf(total_height() - size.y, 0.0)

## The row at `point` of the list, or -1: none outside the list, under its last row, or while it says its message.
func row_at(point: Vector2) -> int:
	if not message.is_empty() or point.x < 0.0 or point.y < 0.0 or point.x >= size.x or point.y >= size.y:
		return -1
	lay()
	var y: float = point.y + scroll
	for index: int in range(_tops.size()):
		if y >= _tops[index] and y < _tops[index] + _heights[index]:
			return index
	return -1

## Where row `index` is drawn, in the list's own coordinates (above or below it while scrolled out of sight).
func row_rect(index: int) -> Rect2:
	lay()
	if index < 0 or index >= _tops.size():
		return Rect2(0.0, index * line_height() - scroll, size.x, line_height())
	return Rect2(0.0, _tops[index] - scroll, size.x, _heights[index])

## How many rows are in sight whole.
func rows_in_sight() -> int:
	lay()
	var count: int = 0
	for index: int in range(_tops.size()):
		if _tops[index] + _heights[index] <= size.y + 0.01:
			count += 1
	return count

## Scrolls to `to` pixels from the top, as far as the list goes.
func scroll_to(to: float) -> void:
	var wanted: float = clampf(to, 0.0, max_scroll())
	if is_equal_approx(wanted, scroll):
		return
	scroll = wanted
	hovered = row_at(_pointer)
	_changed()

## The pointer moved to `point` of the list: the row under it lights.
func point_at(point: Vector2) -> void:
	_pointer = point
	var under: int = row_at(point)
	if under != hovered:
		hovered = under
		_changed()

## The list is where its rows are, and the whole of it while it scrolls (the wheel is its own then, at its end too,
## FIX.23); under the last row of a list that fits, and over its dim message, the pointer is the world's (the user,
## 2026-10-16: the free space of the room info passes clicks, right drags and the wheel to the view behind).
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
				row_pressed.emit(rows[index].get("kind", &""), rows[index].get("key"), press)
				if press.button_index == MOUSE_BUTTON_LEFT:
					row_clicked.emit(rows[index].get("kind", &""), rows[index].get("key"))

# -- What the rows say ------------------------------------------------------------------------------------------

## A row as it reads in full: its name with its tail, its state after the dot, its word last.
static func row_text(row: Dictionary) -> String:
	var parts: PackedStringArray = [str(row.get("name", "")) + str(row.get("tail", ""))]
	for field: String in ["state", "word"]:
		if not str(row.get(field, "")).is_empty():
			parts.append(str(row[field]))
	return DOT.join(parts)

## The list as it reads, one row to a line; its message where it says one.
func text() -> String:
	if not message.is_empty():
		return message
	var lines: PackedStringArray = []
	for row: Dictionary in rows:
		lines.append(row_text(row))
	return "\n".join(lines)

## Row `index` as it is drawn at the list's width: {name, state, word}, each as cut ("" for one left out).
func laid(index: int) -> Dictionary:
	lay()
	return _laid[index] if index >= 0 and index < _laid.size() else {}

func font() -> Font:
	return prose_font if prose_font != null else get_theme_font(&"font", &"Label")

## How tall the list is with every row in sight: what the room's card grows to while Autoresize is on.
func natural_height() -> float:
	return line_height() if not message.is_empty() else total_height()

func width_of(words: String) -> float:
	return font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x if not words.is_empty() else 0.0

## The width the rows have: the list's, less its edges and the scroll mark's room. A wrapping list keeps the mark's
## room always, so that its lines do not change as it starts or stops scrolling.
func row_width() -> float:
	if wrap:
		return size.x - PAD * 2.0 - (BAR + 2.0)
	return size.x - PAD * 2.0 - (BAR + 2.0 if rows.size() * ROW > size.y else 0.0)

## Cuts every row to the list's width, once per content and width: the word at the end goes first, then the state
## takes the ellipsis (or goes, with less than LEAST_STATE left for it), then the name does. A tail is never cut.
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

## Lays every row out over as many lines as it needs at the list's width (`wrap`): each row's pieces in their
## colours, as `lines` of [words, colour] runs, broken between words; a word wider than a whole line is cut. Too
## narrow a list (not yet laid out) keeps each row to one line.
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

## A row's pieces as [words, colour] runs, in the order they are read: MUME's sentence with the figure's name in its
## colour, or the name, its tail, the dot and the state, and the word last; the tail after a sentence.
func row_runs(row: Dictionary) -> Array:
	var runs: Array = []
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

## `runs` broken into lines no wider than `room`: between words, a word wider than a line cut to it. Each line is a
## list of [words, colour] runs; a line's leading spaces are dropped.
func wrap_runs(runs: Array, room: float) -> Array:
	var lines: Array = [[]]
	var used: float = 0.0
	for run: Array in runs:
		var colour: Color = run[1]
		# Words with the spaces before them, so that "a  b" keeps its spacing within a line.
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
			if not line.is_empty() and line[-1][1] == colour:
				line[-1][0] += piece
			else:
				line.append([piece, colour])
			used += width
	return lines

## `words` as they fit in `room` pixels, in `face` at `size`: whole, or their start with an ellipsis. What cuts a
## row that is not wrapped, and the room description's words on an unwrapped card (FEAT.27).
static func fit_words(words: String, room: float, face: Font, size: int) -> String:
	return fit_with(words, room, func(text: String) -> float:
		return face.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x)

## fit_words() with `width` (a text -> its width in pixels) as the measure. The longest start that fits is found by
## halving (a start and its ellipsis grow no narrower as it grows), so a room's description of some 600 letters is
## measured ~11 times, not once a letter dropped: cut a letter at a time it was ~600 text shapings on every step, most
## of the laptop's 216-301 ms step.panel (FEAT.154, 2026-10-29).
static func fit_with(words: String, room: float, width: Callable) -> String:
	if words.is_empty() or float(width.call(words)) <= room:
		return words
	# The longest `low` whose start and ellipsis fit: `low` always does (0 is ""), `high` + 1 never.
	var low: int = 0
	var high: int = words.length() - 1
	while low < high:
		var middle: int = (low + high + 1) / 2
		if float(width.call(words.left(middle).strip_edges() + "…")) <= room:
			low = middle
		else:
			high = middle - 1
	return words.left(low).strip_edges() + "…" if low > 0 else ""

## `words` as they fit in `room` pixels: whole, or their start with an ellipsis.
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
		if key != null and pulses.has(key):
			draw_rect(Rect2(0.0, top, size.x, tall), Color(ATTACKER_PULSE, ATTACKER_PULSE.a * float(pulses[key])))
		var shown: Dictionary = _laid[index]
		if shown.has("lines"):
			var y: float = top + baseline
			for runs: Array in shown["lines"]:
				var x: float = text_left()
				for run: Array in runs:
					x += write(face, Vector2(x, y), str(run[0]), run[1])
				y += line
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
			# In `text` with the glance outline: the far end of the card stands on the least ground (FEAT.266).
			var word_at := Vector2(text_left() + room - width_of(word), top + baseline)
			draw_string_outline(face, word_at, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, HudStyle.GLANCE_OUTLINE,
				HudStyle.ink(self, &"glance_outline"))
			draw_string(face, word_at, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, HudStyle.ink(self, &"text"))
	if max_scroll() > 0.0:
		var whole: float = total_height()
		# On the left edge (HUD v1 round 4; the user, 2026-10-11: "put the scroll bar on the left side of the room info
		# and log windows"), the rows' words after it.
		draw_rect(Rect2(0.0, scroll / whole * size.y, BAR, size.y / whole * size.y), BAR_COLOUR)

## The colour of a row's words around the figure's name: dim for a thing, the danger colour for one fighting the
## player (its whole line red, decision 13), else the plain text.
static func plain_colour(row: Dictionary) -> Color:
	if bool(row.get("attacker", false)):
		return HudStyle.ink(null, &"danger")
	return HudStyle.ink(null, &"text_dim") if row.get("kind") == &"thing" else HudStyle.ink(null, &"text")

## Where the rows' words begin: after the scroll mark while the list scrolls.
func text_left() -> float:
	return PAD + (BAR + 2.0 if wrap or max_scroll() > 0.0 else 0.0)

## Writes `words` at `at` with a soft shadow under them (HudStyle.SHADOW), and says how wide they are.
func write(face: Font, at: Vector2, words: String, colour: Color) -> float:
	if words.is_empty():
		return 0.0
	draw_string(face, at + Vector2.ONE, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, HudStyle.SHADOW)
	draw_string(face, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, colour)
	return width_of(words)

## Writes MUME's `sentence` at `at`, the figure's `named` part of it (found without regard to case) in `colour` and
## the rest in `plain`; says how wide it is.
func write_sentence(face: Font, at: Vector2, sentence: String, named: String, colour: Color, plain: Color) -> float:
	var start: int = sentence.to_lower().find(named.to_lower()) if not named.is_empty() else -1
	if start < 0:
		return write(face, at, sentence, plain if colour == HudStyle.ink(null, &"text") else colour)
	var x: float = at.x
	x += write(face, Vector2(x, at.y), sentence.left(start), plain)
	x += write(face, Vector2(x, at.y), sentence.substr(start, named.length()), colour)
	x += write(face, Vector2(x, at.y), sentence.substr(start + named.length()), plain)
	return x - at.x
