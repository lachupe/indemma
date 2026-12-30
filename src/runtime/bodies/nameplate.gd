class_name Nameplate
extends Node3D

# A short name floating over someone's head.
#
# Two rules, both of them what games do rather than what Label3D does by default:
#
#   * Constant apparent size. A plain billboarded label is drawn in world space, so it
#     grows without limit as the camera dollies in and ends up covering the room. Here the
#     node is scaled in proportion to its distance from the camera, which cancels the
#     perspective divide and holds the text at TARGET_PIXELS on screen at any zoom.
#   * It gets out of the way. Past FADE_NEAR the plate fades, and past FADE_FAR it is not
#     drawn at all, so pulling the camera back to look at the map does not carpet the
#     screen with labels for people who are no longer the subject.
#
# The scale is derived from the camera and the viewport rather than tuned by hand, so the
# result is the same on a small window, a large one, and in either projection.

## Height of the text on screen, in pixels, wherever the camera happens to be.
const TARGET_PIXELS: float = 15.0
## A figure's name (EntityView's plate) is a little smaller and wraps onto up to NAME_LINES lines, about WRAP_WIDTH
## font units (some eighteen letters) wide, centred over the head and growing upwards; past the last line the rest is
## cut at a word with an ellipsis. The user, 2026-10-10: "Mob names are almost never written fully, reduce font, allow
## word wrap"; they were cut at sixteen letters on one line (RoomChars.title()). Other plates (the blows' words, the
## flee marks) keep one line at TARGET_PIXELS.
const NAME_PIXELS: float = 13.0
const NAME_LINES: int = 3
const WRAP_WIDTH: float = 340.0
## Bounds on the correction. Past these the plate is allowed to shrink or grow on screen,
## which is what keeps a very distant one visibly distant instead of pinned at full size.
const MIN_SCALE: float = 0.35
const MAX_SCALE: float = 16.0
## Distances, in room units. A room is sixteen across.
const FADE_NEAR: float = 70.0
const FADE_FAR: float = 130.0

const FONT_SIZE: int = 30
## The HUD's fight row on screen (the cells and the lines over them; Hud sets it on every layout), empty for none: a
## plate whose anchor falls in it fades out over COVER_SECONDS, as over the distance fade, so no name shows through the
## cells (FIX.455, decided by Fable 2026-11-12, user asleep).
static var covered := Rect2()
const COVER_SECONDS: float = 0.25
## The mark after the name of a creature still to be examined (FEAT.125; the user, 2026-10-27: "A small muted glyph
## (like a magnifier or a dot) after the name on the nameplate and in the room panel"), and its colour.
const MARK_GLYPH: String = "•"
const MARK_COLOUR := Color(0.62, 0.6, 0.55)
## Room between the name's last line and the mark, in font units at FONT_SIZE.
const MARK_GAP: float = 10.0
const PIXEL_SIZE: float = 0.0032

var label := Label3D.new()
## FEAT.125: a small muted dot after the name's last line, for a creature nobody has examined yet (set_marked()).
var mark := Label3D.new()
var _colour := Color(0.92, 0.91, 0.86)
## How much of the plate is drawn, 0 to 1, besides its fade with distance: its figure's (EntityView.fade).
var shown: float = 1.0
## Off for a thing's words until it is hovered or revealed (ThingOutlines).
var told: bool = true
## How tall a line stands on the screen, in pixels: TARGET_PIXELS, or NAME_PIXELS for a figure's name (wrap_names()).
var pixels: float = TARGET_PIXELS
## How many lines the text may wrap onto; 1 keeps it on one line, as given.
var most_lines: int = 1
## The text as given, before it was wrapped.
var title: String = ""
## 1 while the plate is clear of the HUD's cells, falling to 0 while it stands under them (covered).
var clear: float = 1.0
## What kind of words these are (LabelKinds): a figure's name by default; the flee marks and the corpse words say theirs.
var kind: StringName = LabelKinds.FIGURES
## The factor the node it hangs on is drawn at (a corpse's stand-in, ContainerView, FEAT.299): the plate keeps its pixels.
var held: float = 1.0
## The share of the plate drawn before the crowding (LabelKinds.declutter()): what word_box() asks.
var drawn: float = 0.0
## A plate stacks a line higher where its place is taken by a more important word (LabelKinds.laid(), FIX.347).
var liftable: bool = true
## The lift drawn now, in font units (the label's and the mark's offset up): what word_box() takes back off.
var lift_units: float = 0.0
var _seen: Array = []

func _init() -> void:
	label.font_size = FONT_SIZE
	label.pixel_size = PIXEL_SIZE
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	# Readable against bright grass and dark cave floor alike, without a backing quad.
	label.outline_size = 8
	label.outline_modulate = Color(0.04, 0.05, 0.07, 0.85)
	# Occupants are in the player's own room, where a wall between them and the camera is
	# the camera's fault rather than a reason to lose track of who is present.
	label.no_depth_test = true
	label.render_priority = SeeThroughOrder.WORD
	label.outline_render_priority = SeeThroughOrder.WORD_OUTLINE
	label.modulate = _colour
	add_child(label)
	add_to_group(LabelKinds.WORDS)
	for setting: String in ["font_size", "pixel_size", "billboard", "outline_size", "no_depth_test", "render_priority",
			"outline_render_priority"]:
		mark.set(setting, label.get(setting))
	mark.text = MARK_GLYPH
	mark.modulate = MARK_COLOUR
	mark.outline_modulate = label.outline_modulate
	mark.visible = false
	# On the label, so it stands where the name's lines do (wrap_names() moves the label, not the mark).
	label.add_child(mark)

## Makes this plate a figure's name: NAME_PIXELS high, wrapped onto up to NAME_LINES lines growing upwards from where
## the one line stood.
func wrap_names(of: StringName = LabelKinds.FIGURES) -> void:
	kind = of
	pixels = NAME_PIXELS
	most_lines = NAME_LINES
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# The bottom line where the single centred line stood: half a line down.
	label.position.y = -0.5 * float(FONT_SIZE) * PIXEL_SIZE
	mark.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	if not title.is_empty():
		set_title(title)

func set_title(text: String) -> void:
	title = text
	label.text = "\n".join(wrapped(text, label_font(), most_lines)) if most_lines > 1 else text
	visible = told and not text.is_empty()
	place_mark()
	LabelKinds.words_changed()

func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_VISIBILITY_CHANGED:
		LabelKinds.words_changed()

func tell(on: bool) -> void:
	if told == on:
		return
	told = on
	visible = on and not title.is_empty()
	if not on:
		drawn = 0.0
	LabelKinds.words_changed()

## Shows the mark after the name, or hides it.
func set_marked(on: bool) -> void:
	mark.visible = on
	place_mark()

## The mark just right of the name's last line: Label3D's offset is in font units, in the billboard's own plane, so it
## follows the name whichever way the camera looks.
func place_mark() -> void:
	if not mark.visible:
		return
	var last: String = label.text.get_slice("\n", label.text.count("\n"))
	var font: Font = label_font()
	var width: float = font.get_string_size(last, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x if font != null else last.length() * FONT_SIZE * 0.5
	var own: float = font.get_string_size(MARK_GLYPH, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x if font != null else FONT_SIZE * 0.5
	mark.offset = Vector2(0.5 * width + MARK_GAP + 0.5 * own, 0.0)

## How many lines the plate's text stands on.
func lines() -> int:
	return 0 if label.text.is_empty() else label.text.count("\n") + 1

## The font the label draws with: its own, else the project theme's, else the engine's.
func label_font() -> Font:
	if label.font != null:
		return label.font
	var theme: Theme = ThemeDB.get_project_theme()
	if theme != null and theme.has_default_font():
		return theme.default_font
	return ThemeDB.fallback_font

## `text` broken at its spaces into lines of at most `width` (WRAP_WIDTH font units at FONT_SIZE), at most `most` of them; a word longer than
## a line keeps a line of its own, and what does not fit in the last line is cut at a word with an ellipsis.
static func wrapped(text: String, font: Font, most: int, width: float = WRAP_WIDTH, font_size: int = FONT_SIZE) -> PackedStringArray:
	var lines_made: PackedStringArray = []
	if text.is_empty():
		return lines_made
	var measure := func(words: String) -> float:
		return font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if font != null else words.length() * font_size * 0.5
	var line: String = ""
	var words: PackedStringArray = text.split(" ", false)
	for index: int in range(words.size()):
		var word: String = words[index]
		var longer: String = word if line.is_empty() else line + " " + word
		if line.is_empty() or measure.call(longer) <= width:
			line = longer
			continue
		lines_made.append(line)
		line = word
		if lines_made.size() == most - 1:
			# The last line takes the rest, cut where it must be.
			line = " ".join(words.slice(index))
			break
	if lines_made.size() == most - 1 and measure.call(line) > width:
		var kept: PackedStringArray = line.split(" ", false)
		while kept.size() > 1 and measure.call(" ".join(kept) + "…") > width:
			kept.remove_at(kept.size() - 1)
		line = " ".join(kept) + ("…" if kept.size() < line.split(" ", false).size() else "")
	lines_made.append(line)
	return lines_made

func set_colour(colour: Color) -> void:
	_colour = colour
	label.modulate = colour

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"bodies.nameplate")
	process_frame_work(delta)
	FrameBudget.end(&"bodies.nameplate")

func process_frame_work(delta: float) -> void:
	frame(delta)

func frame(delta: float) -> void:
	if label.text.is_empty():
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var distance: float = camera.global_position.distance_to(global_position)
	scale = Vector3.ONE * correction(camera, global_position) * LabelKinds.size_factor(kind) / maxf(held, 0.0001)
	clear = move_toward(clear, 0.0 if under_cells(camera) else 1.0, delta / COVER_SECONDS)
	drawn = (1.0 - clampf((distance - FADE_NEAR) / maxf(FADE_FAR - FADE_NEAR, 0.001), 0.0, 1.0)) * shown * clear * LabelKinds.share(kind, global_position) * float(told)
	var alpha: float = drawn * LabelKinds.room(self)
	visible = alpha > 0.02
	var per_unit: float = LabelKinds.pixels_per_unit(camera, label) if not camera.is_position_behind(global_position) else 0.0
	lift_units = LabelKinds.lift(self) / per_unit if per_unit > 0.0001 else 0.0
	label.offset.y = lift_units
	mark.offset.y = lift_units
	label.modulate = Color(_colour, _colour.a * alpha)
	label.outline_modulate = Color(label.outline_modulate, 0.85 * alpha)
	mark.modulate = Color(MARK_COLOUR, alpha)
	mark.outline_modulate = label.outline_modulate
	var parent := get_parent() as Node3D
	var seen: Array = [label.global_position, label.global_transform.basis.get_scale().y, drawn, label.text,
		parent == null or parent.is_visible_in_tree()]
	if seen != _seen:
		_seen = seen
		LabelKinds.words_changed()

## Whether the plate's anchor stands on screen inside `covered`, the HUD's cells.
func under_cells(camera: Camera3D) -> bool:
	return covered.has_area() and not camera.is_position_behind(global_position) \
		and covered.has_point(camera.unproject_position(global_position))

func correction(camera: Camera3D, point: Vector3) -> float:
	var world: float = LabelKinds.world_per_pixel(camera, point)
	var world_height: float = float(FONT_SIZE) * PIXEL_SIZE
	if world <= 0.0 or world_height <= 0.0:
		return 1.0
	return clampf(pixels * world / world_height, MIN_SCALE, MAX_SCALE)

## The plate's box on `camera`'s screen as drawn without the crowding (LabelKinds.WORDS), empty while it is not drawn.
func word_box(camera: Camera3D) -> Rect2:
	# Its own visibility follows the crowding: its parent's says whether it could be drawn.
	var parent := get_parent() as Node3D
	if drawn <= 0.02 or label.text.is_empty() or not is_inside_tree() or (parent != null and not parent.is_visible_in_tree()):
		return Rect2()
	var box: Rect2 = LabelKinds.screen_box(camera, label)
	# Its own place: the lift it is drawn at now taken back off (screen y grows down).
	return Rect2(box.position + Vector2(0.0, lift_units * LabelKinds.pixels_per_unit(camera, label)), box.size) if box.has_area() else box
