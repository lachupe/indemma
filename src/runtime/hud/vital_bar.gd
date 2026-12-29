class_name VitalBar
extends Control

# One of the three pools -- hit points, mana, moves -- as a flat bar in the player's frame
# (UnitFrame). The fill is the share MUME reports, in a muted colour of its own; the figures stand
# inside the bar, right-aligned, over fill and trough alike ("94/120"), with MUME's word -- "hurt",
# "hot", "slow" -- beside them, because that word is what a MUME player reads.
#
# Where MUME sent only the word and no figures, the fill is the middle of the word's range
# (CharVitals.share_of_word()) and is drawn hatched, so that an estimate never looks exact, and the
# word stands alone in the middle. Before MUME has said anything the trough is empty and says "—".
#
# The fill eases towards a new share rather than jumping, so a blow reads as a drop and not as a
# flicker; the bar is drawn again only while it moves or when something new is reported.

## How quickly the fill follows a change, per second.
const EASE: float = 5.0
## The hatching of an estimate: stripes this wide, the gaps between them at this alpha.
const HATCH: float = 3.0
const HATCH_ALPHA: float = 0.6
## Space kept between the text and the bar's ends.
const INSET: float = 4.0
## The dark outline round the bar's text, in pixels (shadowed()).
const TEXT_OUTLINE: int = 3

var _trough: StyleBoxFlat = HudStyle.soft_panel(HudStyle.ink(null, &"surface_dense"), 3, 0.0, 0.0)
var _fill_box: StyleBoxFlat = HudStyle.soft_panel(HudStyle.fade(1.0), 2, 0.0, 0.0)
var _edge_box: StyleBoxFlat = HudStyle.soft_panel(Color.TRANSPARENT, 3, 0.0, 0.0)

var fill := Color(0.5, 0.5, 0.5)
## What the bar shows, 0..1, and where it is heading. The names are the orbs' were, for the tests.
var level: float = 0.0
var target: float = 0.0
## Whether MUME has said anything about this pool yet.
var known: bool = false
var word: String = "—"
## "94/120" where MUME sent the current figure and the maximum, otherwise "".
var figures: String = ""
## True when the fill is only the word's estimate.
var estimated: bool = false
## A mark across the trough at this share of the pool, or -1 for none: the wimpy threshold on
## hit points (UnitFrame.set_wimpy(), from MMapper.Char.Stat or .Score through
## CharVitals.wimpy()).
var marker: float = -1.0
## The marker can be dragged (the hero's wimpy line; the user, 2026-10-15): a press anywhere on the bar takes it
## there (FEAT.512: a click sets the level under the pointer; grabs()); while held it follows
## the pointer and the bar says `drag_text` of the share instead of its figures; let go, `marker_dropped` gives the
## share. The marker itself stays what the owner says (MUME's value) until the owner says otherwise.
signal marker_dropped(share: float)
var marker_draggable: bool = false
## Turns a share into the words shown while dragging ("wimpy 34"); unset, the share as a percentage.
var drag_text: Callable
## The share under the pointer while dragging, -1 when not.
var dragging: float = -1.0
## A share asked for and not yet confirmed, drawn as a faint line until `ghost_until` (seconds) or set_marker()
## brings the asked value; -1 for none.
var ghost: float = -1.0
var ghost_until: float = 0.0
## How near the marker (pixels) a press takes it.
const GRAB: float = 6.0
## How long an unconfirmed asked value is shown faintly.
const GHOST_SECONDS: float = 5.0
const MARK_TOKEN: StringName = &"mood_cool"
const MARK_WIDTH: float = 3.0
const MARK_CASE: float = 2.0
const MARK_HEAD := Vector2(6.0, 8.0)
const MARK_LIFT: float = 2.0
const MARK_HEAD_CASE: float = 1.0
const MARK_CASING := Color(0.02, 0.03, 0.03, 0.95)
const GHOST_ALPHA: float = 0.45
enum Tier { NONE, GOOD, HURT, WOUNDED, DANGER, DYING }
const TIER_OF_WORD: Dictionary[String, Tier] = {
	"healthy": Tier.GOOD, "fine": Tier.GOOD, "hurt": Tier.HURT, "wounded": Tier.WOUNDED,
	"bad": Tier.DANGER, "awful": Tier.DANGER, "dying": Tier.DYING}
const TIER_INKS: Dictionary[Tier, StringName] = {
	Tier.GOOD: &"good", Tier.HURT: &"partial", Tier.WOUNDED: &"warning", Tier.DANGER: &"danger"}
const PULSE_SECONDS: float = 0.7
const PULSE_DEPTH: float = 0.35
const PLATE_ALPHA: float = 0.68
const PLATE_PAD: float = 5.0
const LARGE_FROM: float = 16.0
var tier: Tier = Tier.NONE
var levels: bool = false
var danger: bool = false
var dying: bool = false
var pulse: float = 0.0
var _pulse_tween: Tween = null
## False for the thin bars of a group member's compact frame (GroupFrames), too low for type.
var show_text: bool = true
## The palette token the fill is drawn in (HUD v1): when set it wins over `fill`, and follows a palette change.
var fill_token: StringName = &""
## Visual subdivisions of the known pool (docs/specs/hud-v1.md §5: "segments are visual subdivisions of known resource
## values, not invented precision"): thin dark lines at each 1/segments of the trough; 0 or 1 for none. Drawn only
## while the pool is known.
var segments: int = 0
## The figures in the middle of the bar rather than at its right end, with no word beside them: the player's own
## long hit-point track (the mockup's "94/120").
var centred: bool = false
var plated: bool = true
## The dying bar's trough, its near-black fill and its edge.
const DYING_TROUGH := Color(0.0, 0.0, 0.0, 0.95)
const DYING_FILL := Color(0.14, 0.13, 0.13)
const DYING_EDGE := Color(0.96, 0.42, 0.36, 0.7)

func _init() -> void:
	HudStyle.on_theme(self, repaint)
	mouse_filter = Control.MOUSE_FILTER_STOP
	tooltip_text = "Not reported yet"
	set_process(false)
	set_process_input(false)

func configure(colour: Color, tip: String) -> void:
	fill = colour
	tooltip_text = tip
	queue_redraw()

## The fill from the palette's `token` (&"hp", &"mana", &"moves"), following a palette change.
func configure_token(token: StringName, tip: String) -> void:
	fill_token = token
	fill = HudStyle.ink(self, token)
	tooltip_text = tip
	queue_redraw()

func repaint() -> void:
	if not fill_token.is_empty():
		fill = HudStyle.ink(self, fill_token)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		if not is_visible_in_tree():
			cancel_drag()
		sync_pulse()
	elif what == NOTIFICATION_ENTER_TREE:
		sync_pulse()
	elif what == NOTIFICATION_EXIT_TREE:
		stop_pulse()

## `fraction` is the pool's fill, 0..1, or negative when unknown; `figures_text` is "94/120" or "";
## `is_estimate` is true when the fill comes from the word alone.
## The same report again (MUME repeats Char.Vitals with one pool changed) draws nothing.
func set_state(fraction: float, text: String, figures_text: String, is_estimate: bool, tip: String) -> void:
	var now_known: bool = fraction >= 0.0
	var now_target: float = clampf(fraction, 0.0, 1.0) if now_known else 0.0
	var now_word: String = text if now_known else "—"
	var now_figures: String = figures_text if now_known else ""
	var now_estimated: bool = now_known and is_estimate
	if tooltip_text != tip:
		tooltip_text = tip
	if now_known == known and now_target == target and now_word == word and now_figures == figures and now_estimated == estimated:
		return
	known = now_known
	target = now_target
	word = now_word
	figures = now_figures
	estimated = now_estimated
	if near_enough():
		level = target
	set_process(level != target or ghost >= 0.0)
	queue_redraw()

## Whether the fill is within half a pixel of where it is heading, where easing on would draw the same.
func near_enough() -> bool:
	return absf(level - target) * maxf(size.x, 1.0) < 0.5 or absf(level - target) <= 0.001

## Jumps straight to the target, for a first report: nothing drained, it was just not known.
func settle() -> void:
	level = target
	set_process(false)
	queue_redraw()

func set_marker(share: float) -> void:
	var now: float = clampf(share, 0.0, 1.0) if share >= 0.0 else -1.0
	if now != marker:
		marker = now
		# The owner's new value is the answer: an asked one is no longer shown apart.
		ghost = -1.0
		queue_redraw()

## The share of the pool at local x `at`, on the inner trough.
func share_at(at: float) -> float:
	var inner := Rect2(Vector2.ZERO, size).grow(-1.0)
	return clampf((at - inner.position.x) / maxf(inner.size.x, 1.0), 0.0, 1.0)

## The local x of a share on the inner trough.
func x_of(share: float) -> float:
	var inner := Rect2(Vector2.ZERO, size).grow(-1.0)
	return inner.position.x + inner.size.x * share

## Whether a press at local x `at` takes the marker: anywhere on the bar (FEAT.512, the user's request of 2026-12-03: "clicking on HP
## bar should set wimpy to this level"), so that a click is a drag that went nowhere: the marker jumps to the press
## and the release drops it there.
func grabs(_at: float) -> bool:
	return marker_draggable and dragging < 0.0

## Whether local x `at` is within GRAB of the marker: the pointer there shows the drag's cursor, elsewhere a click's.
func near_marker(at: float) -> bool:
	return absf(at - x_of(maxf(marker, 0.0))) <= GRAB

func _gui_input(event: InputEvent) -> void:
	if not marker_draggable:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if dragging >= 0.0:
			dragging = share_at(motion.position.x)
			queue_redraw()
			accept_event()
		else:
			mouse_default_cursor_shape = Control.CURSOR_HSIZE if near_marker(motion.position.x) else Control.CURSOR_POINTING_HAND
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		# A right click while held lets the line go, nothing sent.
		if (event as InputEventMouseButton).pressed and dragging >= 0.0:
			cancel_drag()
			accept_event()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button := event as InputEventMouseButton
		if button.pressed and grabs(button.position.x):
			dragging = share_at(button.position.x)
			set_process_input(true)
			queue_redraw()
			accept_event()
		elif not button.pressed and dragging >= 0.0:
			accept_event()
			# Let go off the bar: the press is dropped, nothing sent (a share clamped to an end would send 0 or the most).
			if not Rect2(Vector2.ZERO, size).has_point(button.position):
				cancel_drag()
				return
			var share: float = share_at(button.position.x)
			dragging = -1.0
			set_process_input(false)
			if not is_equal_approx(share, maxf(marker, 0.0)):
				ghost = share
				ghost_until = Time.get_ticks_msec() / 1000.0 + GHOST_SECONDS
				set_process(true)
			queue_redraw()
			marker_dropped.emit(share)

## Escape (Godot's ui_cancel) while the line is held lets it go, nothing sent (listened to only while held).
func _input(event: InputEvent) -> void:
	if dragging >= 0.0 and event is InputEventKey and event.is_action_pressed(&"ui_cancel"):
		cancel_drag()
		get_viewport().set_input_as_handled()

## Lets the marker go without a drop (the pointer left the window or the bar, a right click, Escape, the bar was hidden).
func cancel_drag() -> void:
	set_process_input(false)
	if dragging >= 0.0:
		dragging = -1.0
		queue_redraw()

## The words drawn while dragging.
func dragging_words() -> String:
	return str(drag_text.call(dragging)) if drag_text.is_valid() else "%d%%" % roundi(dragging * 100.0)

func grade(said: String, current: float) -> void:
	var now: Tier = Tier.NONE
	if known:
		var key: String = said.to_lower()
		if key == "dying" or current <= 0.0:
			now = Tier.DYING
		elif TIER_OF_WORD.has(key):
			now = TIER_OF_WORD[key]
	if now == tier:
		return
	tier = now
	danger = tier == Tier.DANGER
	dying = tier == Tier.DYING
	sync_pulse()
	queue_redraw()

func sync_pulse() -> void:
	if levels and tier == Tier.DANGER and is_visible_in_tree():
		if _pulse_tween == null:
			_pulse_tween = create_tween().set_loops()
			_pulse_tween.tween_method(set_pulse, 0.0, 1.0, PULSE_SECONDS).set_trans(Tween.TRANS_SINE)
			_pulse_tween.tween_method(set_pulse, 1.0, 0.0, PULSE_SECONDS).set_trans(Tween.TRANS_SINE)
	elif _pulse_tween != null:
		stop_pulse()
		queue_redraw()

func stop_pulse() -> void:
	if _pulse_tween != null:
		_pulse_tween.kill()
		_pulse_tween = null
	pulse = 0.0

func pulsing() -> bool:
	return _pulse_tween != null and _pulse_tween.is_valid()

func set_pulse(value: float) -> void:
	pulse = value
	queue_redraw()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.vital_bar")
	process_frame_work(delta)
	FrameBudget.end(&"hud.vital_bar")

func process_frame_work(delta: float) -> void:
	level = lerpf(level, target, 1.0 - exp(-EASE * delta))
	if near_enough():
		level = target
	if ghost >= 0.0 and Time.get_ticks_msec() / 1000.0 >= ghost_until:
		ghost = -1.0
	set_process(level != target or ghost >= 0.0)
	queue_redraw()

static func shade(ink: Color, level_tier: Tier, beat: float) -> Color:
	return ink.darkened(PULSE_DEPTH * beat) if level_tier == Tier.DANGER else ink

func fill_colour() -> Color:
	if tier == Tier.DYING:
		return DYING_FILL
	if levels and TIER_INKS.has(tier):
		return shade(HudStyle.ink(self, TIER_INKS[tier]), tier, pulse)
	if danger:
		return HudStyle.ink(self, &"danger").darkened(0.2)
	if not levels and marker >= 0.0 and level < marker:
		return HudStyle.ink(self, &"warning").darkened(0.3)
	return HudStyle.ink(self, fill_token) if not fill_token.is_empty() else fill

func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	_trough.bg_color = DYING_TROUGH if dying else HudStyle.ink(self, &"bar_back")
	draw_style_box(_trough, area)
	var inner := area.grow(-1.0)
	if known and level > 0.001:
		var filled := Rect2(inner.position, Vector2(inner.size.x * level, inner.size.y))
		var colour: Color = fill_colour()
		if estimated:
			draw_hatched(filled, colour)
		else:
			_fill_box.bg_color = colour
			draw_style_box(_fill_box, filled)
		draw_rect(Rect2(filled.position, Vector2(filled.size.x, 1.0)), HudStyle.fade(0.18))
	if known and segments > 1:
		var line := Color(0.0, 0.0, 0.0, 0.55)
		for index: int in range(1, segments):
			var at: float = roundf(inner.position.x + inner.size.x * float(index) / float(segments))
			if beside_mark(at):
				continue
			draw_line(Vector2(at, inner.position.y), Vector2(at, inner.end.y), line, 2.0 if size.y > 12.0 else 1.0)
	if dragging >= 0.0 and marker >= 0.0:
		draw_mark(marker, GHOST_ALPHA)
	elif dragging < 0.0 and ghost >= 0.0:
		draw_mark(ghost, GHOST_ALPHA)
	if shown_mark() >= 0.0:
		draw_mark(shown_mark(), 1.0)
	if show_text and levels and plated and not dying:
		draw_plate()
	_edge_box.border_color = DYING_EDGE if dying else Color(0, 0, 0, 0.55)
	_edge_box.set_border_width_all(1)
	draw_style_box(_edge_box, area)
	if show_text:
		draw_text()

func shown_mark() -> float:
	return dragging if dragging >= 0.0 else marker

func mark_rect(share: float) -> Rect2:
	var middle: float = clampf(roundf(x_of(share)), MARK_WIDTH * 0.5 + MARK_CASE, size.x - MARK_WIDTH * 0.5 - MARK_CASE)
	return Rect2(floorf(middle - MARK_WIDTH * 0.5), 0.0, MARK_WIDTH, size.y)

func mark_head(share: float, grown: float = 0.0) -> PackedVector2Array:
	var line: Rect2 = mark_rect(share)
	var middle: float = line.get_center().x
	return PackedVector2Array([Vector2(middle - MARK_HEAD.x - grown, -MARK_LIFT - grown),
		Vector2(middle + MARK_HEAD.x + grown, -MARK_LIFT - grown), Vector2(middle, MARK_HEAD.y - MARK_LIFT + grown)])

func beside_mark(at: float) -> bool:
	return shown_mark() >= 0.0 and absf(at - mark_rect(shown_mark()).get_center().x) <= MARK_WIDTH * 0.5 + MARK_CASE * 2.0

func draw_mark(share: float, alpha: float) -> void:
	var line: Rect2 = mark_rect(share)
	var casing := Color(MARK_CASING, MARK_CASING.a * alpha)
	var ink := Color(HudStyle.ink(self, MARK_TOKEN), alpha)
	draw_rect(line.grow_individual(MARK_CASE, 0.0, MARK_CASE, 0.0), casing)
	draw_colored_polygon(mark_head(share, MARK_HEAD_CASE), casing)
	draw_rect(line, ink)
	draw_colored_polygon(mark_head(share), ink)

## Diagonal stripes, HATCH wide, the gaps between them fainter.
func draw_hatched(rect: Rect2, colour: Color) -> void:
	draw_rect(rect, Color(colour, colour.a * HATCH_ALPHA))
	var box := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
		Vector2(rect.position.x, rect.end.y)])
	var height: float = rect.size.y
	var x: float = rect.position.x - height
	while x < rect.end.x:
		var stripe := PackedVector2Array([Vector2(x + height, rect.position.y), Vector2(x + height + HATCH, rect.position.y),
			Vector2(x + HATCH, rect.end.y), Vector2(x, rect.end.y)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(stripe, box):
			draw_colored_polygon(piece, colour)
		x += HATCH * 2.0

func text_size() -> int:
	return HudStyle.BODY_SIZE if centred and size.y >= LARGE_FROM else HudStyle.SMALL_SIZE

func draw_text() -> void:
	var font: Font = get_theme_default_font()
	var font_size: int = text_size()
	var baseline: float = (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
	var room: float = size.x - INSET * 2.0
	var text_colour: Color = HudStyle.ink(self, &"text")
	if dragging >= 0.0:
		shadowed(font, Vector2(INSET, baseline), dragging_words(), HORIZONTAL_ALIGNMENT_CENTER, room, font_size, HudStyle.ink(self, &"title"))
		return
	if not known:
		shadowed(font, Vector2(INSET, baseline), "—", HORIZONTAL_ALIGNMENT_CENTER, room, font_size, HudStyle.ink(self, &"text_dim"))
		return
	if figures.is_empty():
		shadowed(font, Vector2(INSET, baseline), word, HORIZONTAL_ALIGNMENT_CENTER, room, font_size, text_colour)
		return
	if centred:
		shadowed(font, Vector2(INSET, baseline), figures, HORIZONTAL_ALIGNMENT_CENTER, room, font_size, text_colour)
		return
	shadowed(font, Vector2(INSET, baseline), figures, HORIZONTAL_ALIGNMENT_RIGHT, room, font_size, text_colour)
	if not word.is_empty():
		var used: float = font.get_string_size(figures, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 6.0
		var available: float = maxf(0.0, room - used)
		var short_word: String = word
		if font.get_string_size(short_word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available:
			while not short_word.is_empty() and font.get_string_size(short_word + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > available:
				short_word = short_word.left(short_word.length() - 1)
			short_word = short_word + "…" if not short_word.is_empty() else ""
		shadowed(font, Vector2(INSET, baseline), short_word, HORIZONTAL_ALIGNMENT_RIGHT, available, font_size,
			text_colour if dying else HudStyle.ink(self, &"text_dim"))

static func behind_words(ink: Color, plate: Color) -> Color:
	return ink.lerp(Color(plate, 1.0), PLATE_ALPHA)

func draw_plate() -> void:
	var words: String = figures
	if dragging >= 0.0:
		words = dragging_words()
	elif not known:
		words = "—"
	elif figures.is_empty():
		words = word
	var right: bool = words == figures and dragging < 0.0 and not centred
	draw_rect(plate_rect(get_theme_default_font(), INSET, words, HORIZONTAL_ALIGNMENT_RIGHT if right else HORIZONTAL_ALIGNMENT_CENTER,
		size.x - INSET * 2.0, text_size()), Color(HudStyle.ink(self, &"shadow"), PLATE_ALPHA))

func plate_rect(font: Font, left: float, text: String, align: HorizontalAlignment, width: float, font_size: int) -> Rect2:
	var words: float = minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, width)
	var spare: float = 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else 1.0
	var from: float = left + (width - words) * spare - PLATE_PAD
	return Rect2(from, 1.0, words + PLATE_PAD * 2.0, size.y - 2.0).intersection(Rect2(Vector2.ONE, size - Vector2(2.0, 2.0)))

## Text with a dark outline all round, so that it reads over the fill and the trough alike, and where it stands across
## the fill's end ("70/120" half on red, half on the dark trough: the picture verdict of 2026-12-03, FIX.857 point 12; a
## one-pixel drop shadow did not carry it there).
func shadowed(font: Font, at: Vector2, text: String, align: HorizontalAlignment, width: float, font_size: int, colour: Color) -> void:
	draw_string_outline(font, at, text, align, width, font_size, TEXT_OUTLINE, Color(HudStyle.ink(self, &"shadow"), 0.85))
	draw_string(font, at, text, align, width, font_size, colour)
