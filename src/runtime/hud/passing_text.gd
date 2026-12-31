class_name PassingText
extends RichTextLabel

# A scrolled text whose free space is no part of it: the Log's and the transcript's labels (ConsolePanel). The lines
# drawn are its own -- selected with the left button, a Log line's right-click menu, the wheel while it scrolls --
# while under the last line there is nothing to take the mouse, so a press there falls through to the world behind
# as on the open view: a click picks, a right click targets, the right and middle drags orbit and pan,
# the wheel zooms (the user, 2026-10-16: "all mouse events landing on 'free' space in room info and log ... should be
# passed further to the ... main game rendering view"). A line's own part is its text: past the end of a short line
# is free space too, a left or right click there reaching the world (FEAT.57, decision 6). A drag begun on a line
# keeps going past it: the engine sends the motion to the control pressed, whatever is under the pointer.

## Room past a line's last letter still counted as the line's, so that a press on its last letter is not lost.
const END_SLACK: float = 4.0
const NEWEST: int = 3

static func is_written(label: RichTextLabel) -> bool:
	return label.get_paragraph_count() > 1 or label.get_total_character_count() > 0

func _has_point(point: Vector2) -> bool:
	if not Rect2(Vector2.ZERO, size).has_point(point):
		return false
	if point.y >= lines_bottom():
		return false
	var line: int = line_at_y(point.y)
	if line < 0:
		return false
	var left: float = get_theme_stylebox(&"normal").get_margin(SIDE_LEFT)
	return point.x <= left + float(get_line_width(line)) + END_SLACK

## The drawn line (a wrapped row) at a height in the label's own coordinates, -1 for none: the last whose top is at or
## above it, found by halving, as a long scrollback has thousands of rows.
func line_at_y(y: float) -> int:
	var count: int = get_line_count()
	if count <= 0:
		return -1
	var top: float = get_theme_stylebox(&"normal").get_margin(SIDE_TOP) - float(get_v_scroll_bar().value)
	var low: int = 0
	var high: int = count - 1
	if top + float(get_line_offset(0)) > y:
		return -1
	while low < high:
		var middle: int = (low + high + 1) / 2
		if top + float(get_line_offset(middle)) <= y:
			low = middle
		else:
			high = middle - 1
	return low

## Where the lines drawn end, in the label's own coordinates: its top margin, the text's height, less how far it is
## scrolled. Past it, the label is free space.
func lines_bottom() -> float:
	var top: float = get_theme_stylebox(&"normal").get_margin(SIDE_TOP)
	return top + float(get_content_height()) - float(get_v_scroll_bar().value)

func kept_clear() -> Array[Rect2]:
	var words: Array[Rect2] = []
	if not is_written(self):
		return words
	var top: float = get_theme_stylebox(&"normal").get_margin(SIDE_TOP) + TimeGutter.bottom_shift(self) - float(get_v_scroll_bar().value)
	var first: float = newest_top()
	var newest: Rect2 = Rect2(0.0, top + first, size.x, float(get_content_height()) - first).intersection(Rect2(Vector2.ZERO, size))
	if newest.has_area():
		words.append(get_global_transform() * newest)
	return words

func newest_top() -> float:
	var paragraph: int = get_paragraph_count() - 1
	var found: int = 0
	var written: bool = false
	for row: int in range(get_line_count() - 1, -1, -1):
		var at: float = float(get_line_offset(row))
		written = written or get_line_width(row) > 0
		if paragraph >= 0 and at <= float(get_paragraph_offset(paragraph)):
			paragraph -= 1
			if written:
				found += 1
				written = false
				if found == NEWEST:
					return at
	return 0.0
