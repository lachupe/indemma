class_name TargetMarker
extends Control

# The opponent marker (docs/specs/hud-v1.md §6; the mockup's centre): over the figure the player is fighting, its
# name, MUME's word for its health, a red health bar in steps, and its confirmed states (Bashed, Stunned, Blind,
# Casting). The word is primary: no interpolated health, no smooth decline, nothing measured that MUME did not say;
# an unknown word fills nothing.
#
# The bar (FIX.137; the user, 2026-10-11: "Use consistent red health bars with a segment for each condition
# progression ... Dying -> Awful -> Bad -> Wounded -> Hurt -> Fine -> Healthy. Dying is only the final roughly
# one-pixel sliver, not a full segment."): six segments, Awful to Healthy, filled from the left up to the word's
# own (Healthy all six, Awful one), and Dying a one-pixel sliver at the left end. The target bar's health draws the
# same steps (TargetBar, fill_of()).
#
# Placed every frame from the figure's head (its EntityView's height and the nameplate's lift, as
# ThingCard.figure_rect() and HoverCard do), through the viewport's own camera. Hidden while there is no fight, the
# figure is not in the room's crowd, is not drawn or is fading out, is behind the camera, or the crowd is hidden; never
# placed from anything but a figure that is drawn, so it shows no unseen creature's place. Kept inside the screen
# with a margin where the head is near an edge. What it reads is TargetState's: opponent_id(), the occupants' views,
# the room's characters, the vitals' opponent_condition(), as TargetBar does. Nothing is sent from here.

## MUME's words for another's health, best first (help hit_points); a word not here lights no mark.
const WORDS: PackedStringArray = ["healthy", "fine", "hurt", "wounded", "bad", "awful", "dying"]
## Above the head, in metres: the nameplate's lift (EntityView) and a little more, so the two do not overlap.
const LIFT: float = 0.32 + 0.45
## A figure this faded or more is going: no marker.
const GONE_FADE: float = 0.9
const EDGE: float = 8.0
const WIDTH: float = 190.0
## The marker's height with the name on one line; each further line of the name (wrapped, NAME_LINES at most, as the
## figure's own plate is: the user, 2026-10-10, "Mob names are almost never written fully") adds one.
const HEIGHT: float = 58.0
const NAME_LINES: int = 3

var targets: TargetState
var opponent: int = -1
var title: String = ""
## The name as drawn, wrapped to the marker's width.
var title_lines: PackedStringArray = []
var word: String = ""
var states: PackedStringArray = []

func _init() -> void:
	HudStyle.on_theme(self, queue_redraw)
	name = "TargetMarker"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	size = Vector2(WIDTH, HEIGHT)

func bind(source: TargetState) -> void:
	targets = source

## The index of `said` in WORDS (best first), or -1 for a word MUME's scale lacks (unknown).
static func mark_of(said: String) -> int:
	return WORDS.find(said.strip_edges().to_lower())

## The segments of the health bar, one for each condition from Awful up to Healthy (Dying is no segment).
const SEGMENTS: int = 6
## The health bar's width and height, in pixels.
const BAR_WIDTH: float = 158.0
const BAR_HEIGHT: float = 6.0
## The space between two segments, in pixels.
const SEGMENT_GAP: float = 2.0

## How many segments of the health bar `said` fills: Healthy 6, Fine 5, Hurt 4, Wounded 3, Bad 2, Awful 1, Dying 0
## (a sliver), -1 for a word MUME's scale lacks.
static func steps_of(said: String) -> int:
	var index: int = mark_of(said)
	return -1 if index < 0 else WORDS.size() - 1 - index

## The share of a health bar `width` pixels wide that `said` fills, by steps (steps_of()): Dying a one-pixel sliver,
## -1 unknown.
static func fill_of(said: String, width: float) -> float:
	var steps: int = steps_of(said)
	if steps < 0:
		return -1.0
	if steps == 0:
		return minf(1.0, 1.0 / maxf(width, 1.0))
	return float(steps) / float(SEGMENTS)

## The confirmed states of a figure, in the marker's order, from what its view holds now.
static func states_of(view: EntityView, mob: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = []
	if view == null:
		return found
	var pose: String = view.target()
	if pose == "bashed":
		found.append("Bashed")
	if pose == "stunned" or str(mob.get("position", "")).to_lower() in ["stunned", "incapacitated"]:
		found.append("Stunned")
	if view.has_affect("blind"):
		found.append("Blind")
	if view.casting:
		found.append("Casting")
	return found

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.target_marker")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.target_marker")

func process_frame_work(_delta: float) -> void:
	var shown: bool = step()
	if shown != visible:
		visible = shown
	if shown:
		queue_redraw()

## Works out where and what the marker is this frame; false where it should not show.
func step() -> bool:
	if targets == null or targets.occupants == null or not is_instance_valid(targets.occupants) or not targets.occupants.visible:
		return false
	opponent = targets.opponent_id()
	if opponent < 0 or targets.chars == null or not targets.chars.occupants.has(opponent):
		return false
	var view: EntityView = targets.occupants.view_of(opponent)
	if view == null or not is_instance_valid(view) or not view.is_inside_tree() or not view.visible or view.fade >= GONE_FADE:
		return false
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or get_viewport().disable_3d:
		return false
	var head: Vector3 = view.global_position + Vector3(0.0, view.figure_height() + LIFT, 0.0)
	if camera.is_position_behind(head):
		return false
	var mob: Dictionary = targets.chars.occupants[opponent]
	set_title(RoomChars.plate_title(mob))
	word = targets.vitals.opponent_condition() if targets.vitals != null else ""
	states = states_of(view, mob)
	var at: Vector2 = camera.unproject_position(head)
	# Over the figure's own name, however many lines it wrapped onto.
	at.y -= maxf(0.0, float(view.plate.lines() - 1)) * view.plate.pixels * 1.2
	var screen: Vector2 = get_viewport().get_visible_rect().size
	position = Vector2(clampf(at.x - size.x * 0.5, EDGE, maxf(screen.x - size.x - EDGE, EDGE)),
		clampf(at.y - size.y, EDGE, maxf(screen.y - size.y - EDGE, EDGE)))
	return true

## The name, wrapped to the marker's width onto NAME_LINES lines at most, and the marker's height for it.
func set_title(text: String) -> void:
	if text == title and not title_lines.is_empty():
		return
	title = text
	var font: Font = get_theme_default_font()
	title_lines = Nameplate.wrapped(text, font, NAME_LINES, WIDTH - 8.0, HudStyle.BODY_SIZE)
	size = Vector2(WIDTH, HEIGHT + maxf(0.0, float(title_lines.size() - 1)) * font.get_height(HudStyle.BODY_SIZE))

## The health bar in `box`: a dark trough of SEGMENTS segments, the first `steps` filled in the hit points' red, and
## a one-pixel sliver at the left for Dying (steps 0); nothing filled for an unknown word (-1).
func draw_health(box: Rect2, steps: int) -> void:
	draw_rect(box.grow(1.0), Color(0.0, 0.0, 0.0, 0.6))
	var red: Color = HudStyle.ink(self, &"hp")
	var width: float = (box.size.x - SEGMENT_GAP * (SEGMENTS - 1)) / float(SEGMENTS)
	for index: int in range(SEGMENTS):
		var segment := Rect2(box.position.x + index * (width + SEGMENT_GAP), box.position.y, width, box.size.y)
		draw_rect(segment, red if index < steps else HudStyle.ink(self, &"bar_back"))
	if steps == 0:
		draw_rect(Rect2(box.position, Vector2(1.0, box.size.y)), red.lightened(0.2))

func kept_clear() -> Array[Rect2]:
	return []

func _draw() -> void:
	FrameBudget.begin(&"draw.target_marker")
	draw_timed()
	FrameBudget.end(&"draw.target_marker")

func draw_timed() -> void:
	var font: Font = get_theme_default_font()
	var y: float = font.get_ascent(HudStyle.BODY_SIZE)
	for index: int in range(title_lines.size()):
		if index > 0:
			y += font.get_height(HudStyle.BODY_SIZE)
		shadowed(font, Vector2(0.0, y), title_lines[index], HudStyle.BODY_SIZE, HudStyle.ink(self, &"accent").lightened(0.2))
	y += font.get_height(HudStyle.SMALL_SIZE) + 1.0
	var said: String = word.capitalize() if not word.is_empty() else "—"
	shadowed(font, Vector2(0.0, y), said, HudStyle.SMALL_SIZE, HudStyle.ink(self, &"text"))
	y += 5.0
	draw_health(Rect2((size.x - BAR_WIDTH) * 0.5, y, BAR_WIDTH, BAR_HEIGHT), steps_of(word))
	y += BAR_HEIGHT + font.get_ascent(HudStyle.SMALL_SIZE) + 4.0
	if not states.is_empty():
		shadowed(font, Vector2(0.0, y), " · ".join(states), HudStyle.SMALL_SIZE, HudStyle.ink(self, &"warning").lightened(0.15))

## Centred text with a dark outline, readable over a bright or a dark scene.
func shadowed(font: Font, at: Vector2, text: String, font_size: int, colour: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, 4, HudStyle.ink(self, &"shadow"))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, size.x, font_size, colour)
