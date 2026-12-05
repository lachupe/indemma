class_name KeyHints
extends Control

# The keys and the short notes of the HUD's controls, out of sight until asked for. The user, 2026-10-01:
# hotkey hints off by default; "show them only while the user holds Alt for 3-4 seconds, as small bubbles
# next to each actionable control (the key, plus the short note: 'Assist F4', 'click to change',
# 'climb'...)". So a button says only what it is ("Hit", "Assist Gandalf"), and what it would take to
# know more -- its key, what a click does -- is its hint.
#
# A control's owner gives it a hint with KeyHints.set_hint(control, text); "" takes it away. Nothing else
# is asked of the owner. While the hints are shown this overlay draws one small bubble over every visible
# control under `scope` (the HUD) that has one. It never takes the pointer.
#
# Shown while the peek `keys` is (Peeks, FEAT.478: the shipped `Alt=#peek reveal`, Alt held alone for `hold_seconds`,
# 3 by default; Game › Key hints, kept in the user settings), and gone when it is let go. Nothing here reads a key or
# times a hold: Peeks does, and calls peek_shown(). Alt with another key is not asking: Alt and a walking key send a
# ghost ahead (docs/current/hud-and-input.md, "Keys, bindings and input contexts"), so the row is spoiled by another
# key. `hold_seconds` 0 shows them always; below 0 never.
#
# Why Alt: it is free by itself everywhere. First person takes no modifier (Escape frees the pointer), the
# overlay editor snaps with Ctrl, the command line edits with Ctrl, and Shift is typing. Alt's one use is
# as the ghost's modifier, which the rule above keeps apart.

const META: StringName = &"key_hint"
const DEFAULT_HOLD: float = 3.0
## The choices Game › Key hints offers: seconds of Alt, 0 for always, -1 for never.
const HOLDS: Array[float] = [1.0, 3.0, 5.0, 0.0, -1.0]
const FONT_SIZE: int = HudStyle.TINY_SIZE
const PAD := Vector2(5.0, 2.0)
const GAP: float = 3.0
## How often the controls with a hint are looked up while the hints are shown.
const LOOKUP_SECONDS: float = 0.2

## The node under which controls with hints are looked for.
var scope: Node = null
var hold_seconds: float = DEFAULT_HOLD
## Whether the bubbles are drawn now.
var shown: bool = false

## The peek `keys` shows them now (Peeks).
var peeked: bool = false
var _found: Array[Dictionary] = []
var _since_lookup: float = LOOKUP_SECONDS
var _style: StyleBoxFlat = HudStyle.soft_panel(Color(0.04, 0.05, 0.07, 0.92), 5, PAD.x, PAD.y)

func _init() -> void:
	name = "KeyHints"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

## Gives a control its hint: its key, a short note, or both ("F4", "click to change"). "" takes it away.
static func set_hint(control: Control, text: String) -> void:
	if text.is_empty():
		if control.has_meta(META):
			control.remove_meta(META)
	elif str(control.get_meta(META, "")) != text:
		control.set_meta(META, text)

static func hint_of(control: Control) -> String:
	return str(control.get_meta(META, ""))

## "Space · flee" from a key and a note; either alone where the other is empty.
static func worded(key: String, note: String = "") -> String:
	return key if note.is_empty() else note if key.is_empty() else "%s · %s" % [key, note]

## The hints' row of Peeks: `keys`, after the setting's hold, spoiled by another key.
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

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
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

## Whether the hints should show now: always, or Alt alone held long enough.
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
	queue_redraw()

## The visible controls under the scope that have a hint, each {control, text}.
func look_up() -> void:
	_since_lookup = 0.0
	_found.clear()
	if scope != null:
		collect(scope)
	place()
	queue_redraw()

## Gives every bubble its place: over its control, and where that would cover a bubble already placed
## (narrow controls side by side, such as the mode letters) or another hinted cell (the lower right's rows stand a
## gutter apart, closer than a bubble is high), a step higher until it is clear.
func place() -> void:
	var placed: Array[Rect2] = []
	var cells: Array[Rect2] = []
	for entry: Dictionary in _found:
		cells.append((entry["control"] as Control).get_global_rect().grow(-0.5))
	for entry: Dictionary in _found:
		var rect: Rect2 = bubble_rect(entry["control"], str(entry["text"]))
		var tries: int = 0
		# A full bubble's height at a time for those over their controls; those beside one are a line
		# apart already, and only need to be clear.
		while tries < maxi(8, _found.size()) and (placed.any(func(other: Rect2) -> bool: return other.intersects(rect))
				or cells.any(func(other: Rect2) -> bool: return other.intersects(rect))):
			rect.position.y -= rect.size.y + 1.0
			tries += 1
		if rect.position.y < 2.0:
			rect.position.y = 2.0
		placed.append(rect)
		entry["rect"] = rect

## Where the bubbles stand now, in the order of texts().
func rects() -> Array[Rect2]:
	var found: Array[Rect2] = []
	for entry: Dictionary in _found:
		found.append(entry["rect"])
	return found

func collect(node: Node) -> void:
	for child: Node in node.get_children():
		var control := child as Control
		if control != null:
			if not control.visible:
				continue
			var text: String = hint_of(control)
			if not text.is_empty() and control.is_visible_in_tree():
				_found.append({"control": control, "text": text})
		elif child is CanvasItem and not (child as CanvasItem).visible:
			continue
		collect(child)

## The hints that would be drawn now, as their words: for the tests, and a glance in a debugger.
func texts() -> PackedStringArray:
	var said: PackedStringArray = []
	for entry: Dictionary in _found:
		said.append(str(entry["text"]))
	return said

## Where a control's bubble would stand by itself: over it, centred, kept inside the window.
func bubble_rect(control: Control, text: String) -> Rect2:
	var font: Font = get_theme_default_font()
	var words: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
	var bubble := Vector2(words.x + PAD.x * 2.0, font.get_height(FONT_SIZE) + PAD.y * 2.0)
	var of: Rect2 = control.get_global_rect()
	var at := Vector2(of.get_center().x - bubble.x * 0.5, of.position.y - bubble.y - GAP)
	var room: Vector2 = get_viewport_rect().size if is_inside_tree() else Vector2(1280.0, 720.0)
	# By the right edge a bubble wider than its control would be pushed back over the lines it explains
	# (the stats corner): there it stands to the control's left, level with it.
	if bubble.x > of.size.x and of.end.x > room.x - bubble.x:
		at = Vector2(of.position.x - bubble.x - GAP, of.get_center().y - bubble.y * 0.5)
	at.x = clampf(at.x, 2.0, maxf(2.0, room.x - bubble.x - 2.0))
	if at.y < 2.0:
		at.y = of.end.y + GAP
	return Rect2(at, bubble)

func _draw() -> void:
	if not shown:
		return
	var font: Font = get_theme_default_font()
	for entry: Dictionary in _found:
		var control := entry["control"] as Control
		if not is_instance_valid(control) or not control.is_visible_in_tree():
			continue
		var text: String = entry["text"]
		var rect: Rect2 = entry["rect"]
		draw_style_box(_style, rect)
		draw_string(font, rect.position + Vector2(PAD.x, PAD.y + font.get_ascent(FONT_SIZE)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, HudStyle.ink(null, &"title"))

## A hold as Game › Key hints words it.
static func hold_name(seconds: float) -> String:
	if seconds < 0.0:
		return "Never"
	if seconds == 0.0:
		return "Always shown"
	return "Hold Alt for %d s" % roundi(seconds)
