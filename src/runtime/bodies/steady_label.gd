class_name SteadyLabel
extends Label3D

# A few words standing in the scene -- the mark on a way out, a door's name, the arrow over a way up or
# down -- that keep their size on the screen however near the eye comes.
#
# A plain billboarded Label3D is drawn in world units, so it grows without limit as the camera closes
# in: in the first-person view, a step from a climb, its label "CLIMB" filled a third of the screen.
# Here the label is scaled with its distance from the camera, which cancels the perspective, as the
# nameplates over people's heads are (Nameplate): TARGET_PIXELS on screen at any distance, in either
# projection, within MIN_SCALE and MAX_SCALE of the size it was given. The label's own font size and
# pixel size stay what the caller set; only the node's scale moves, and only while it is shown.

## How tall a line of the label stands on the screen, in pixels.
var target_pixels: float = 15.0
## How far the label may shrink or grow, as a share of the size it was given in world units: a label
## stood a step away in first person shrinks to a tenth, and one far off is not blown up past MAX.
const MIN_SCALE: float = 0.05
const MAX_SCALE: float = 3.0
## The most it may grow here: MAX_SCALE unless a caller raises it (the far map's place names, seen from thousands of units).
var max_scale: float = MAX_SCALE
## What kind of words these are (LabelKinds): their on/off, size and show-distance in third person. The exits' words by default.
var kind: StringName = LabelKinds.EXITS
var yields: bool = false
var liftable: bool = false
## Whether the kind's setting or reach hides the label now (scaled to nothing, so that it keeps running and comes back).
var hidden_by_kind: bool = false
const HIDDEN_SCALE: float = 0.0001
## The scale the label is drawn at before the crowding (LabelKinds.declutter()): what word_box() measures.
var _drawn: float = 0.0
var _seen: Array = []
const WAYS: Array[String] = ["↑", "↗", "→", "↘", "↓", "↙", "←", "↖"]
const WAY_STEP: float = TAU / 8.0
const WAY_KEEP: float = WAY_STEP * 0.5 + PI / 30.0
const BESIDE_GAP: float = 6.0
var _way_named: String = ""
var _way_from: Node3D = null
var _way_sector: int = -1
var _way_right := Vector3.ZERO

## A label reading `text` at `point`, in `colour`, `pixels` tall on the screen. `font` and `world` are
## the font size and pixel size it is laid out at before the scale moves it.
static func make(text: String, point: Vector3, colour: Color, pixels: float = 15.0, font: int = 48,
		world: float = 0.014) -> SteadyLabel:
	var label := SteadyLabel.new()
	label.text = text
	label.position = point
	label.modulate = colour
	label.font_size = font
	label.pixel_size = world
	label.outline_size = 6
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.target_pixels = pixels
	return label

static func warm_drawn() -> Array[Dictionary]:
	var over: SteadyLabel = make("A", Vector3.ZERO, Color.WHITE)
	over.draw_over()
	return [{"piece": make("A", Vector3.ZERO, Color.WHITE)}, {"piece": over}]

func draw_over() -> void:
	no_depth_test = true
	render_priority = SeeThroughOrder.WORD
	outline_render_priority = SeeThroughOrder.WORD_OUTLINE

func point_out(named: String, from: Node3D, fixed: String) -> void:
	_way_named = named
	_way_from = from if fixed.is_empty() else null
	text = (fixed if not fixed.is_empty() else "→") + " " + named
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	offset.x = LabelKinds.font_of(self).get_string_size("→ " + named, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5

func name_only() -> void:
	_way_from = null
	text = _way_named
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	offset.x = 0.0

func name_beside(arrow: SteadyLabel) -> void:
	name_only()
	horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var wide: float = LabelKinds.font_of(arrow).get_string_size(arrow.text, HORIZONTAL_ALIGNMENT_LEFT, -1, arrow.font_size).x
	var half: float = wide * arrow.target_pixels / float(arrow.font_size) * 0.5
	offset.x = (half + BESIDE_GAP) * float(font_size) / target_pixels

func turn_way(camera: Camera3D) -> void:
	if _way_from == null:
		return
	var right: Vector3 = camera.global_basis.x
	if right.is_equal_approx(_way_right):
		return
	var out: Vector3 = global_position - _way_from.global_position
	out.y = 0.0
	if out.is_zero_approx():
		return
	_way_right = right
	var angle: float = atan2(out.dot(right), out.dot(Vector3.UP.cross(right)))
	if _way_sector < 0 or absf(angle_difference(float(_way_sector) * WAY_STEP, angle)) > WAY_KEEP:
		_way_sector = wrapi(roundi(angle / WAY_STEP), 0, WAYS.size())
		text = WAYS[_way_sector] + " " + _way_named

func _ready() -> void:
	add_to_group(LabelKinds.WORDS)
	set_process(is_visible_in_tree())

func _notification(what: int) -> void:
	if what == NOTIFICATION_ENTER_TREE or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_VISIBILITY_CHANGED:
		LabelKinds.words_changed()
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		set_process(is_visible_in_tree())
		if is_visible_in_tree():
			steady()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"bodies.steady_label")
	process_frame_work(_delta)
	FrameBudget.end(&"bodies.steady_label")

func process_frame_work(_delta: float) -> void:
	steady()

func steady() -> void:
	var viewport: Viewport = get_viewport()
	var camera: Camera3D = viewport.get_camera_3d() if viewport != null else null
	if camera == null:
		return
	turn_way(camera)
	var wanted: float = correction(camera, global_position)
	var share: float = LabelKinds.share(kind, global_position)
	hidden_by_kind = share <= 0.0
	_drawn = wanted * LabelKinds.size_factor(kind) * share
	var seen: Array = [global_position, _drawn, text]
	if seen != _seen:
		_seen = seen
		LabelKinds.words_changed()
	wanted = maxf(_drawn * LabelKinds.room(self), HIDDEN_SCALE)
	# Under a room drawn smaller -- a miniature -- the label's parent is scaled already.
	# In a miniature stretched to fill its footprint the parent is longer one way than the other, and the
	# label is kept square: each axis by its own.
	var parent := get_parent() as Node3D
	var inherited: Vector3 = parent.global_transform.basis.get_scale() if parent != null else Vector3.ONE
	var local := Vector3(wanted / maxf(inherited.x, 0.0001), wanted / maxf(inherited.y, 0.0001), wanted / maxf(inherited.z, 0.0001))
	if not scale.is_equal_approx(local):
		scale = local
	if liftable:
		var per_unit: float = 0.0 if camera.is_position_behind(global_position) else LabelKinds.pixels_per_unit(camera, self)
		offset.y = LabelKinds.lift(self) / per_unit if per_unit > 0.0001 else 0.0

func correction(camera: Camera3D, point: Vector3) -> float:
	var world: float = LabelKinds.world_per_pixel(camera, point)
	var world_height: float = float(font_size) * pixel_size
	if world <= 0.0 or world_height <= 0.0:
		return 1.0
	return clampf(target_pixels * world / world_height, MIN_SCALE, max_scale)

## The label's box on `camera`'s screen as drawn without the crowding (LabelKinds.WORDS), empty while it is hidden.
func word_box(camera: Camera3D) -> Rect2:
	if hidden_by_kind or _drawn <= HIDDEN_SCALE or not is_visible_in_tree():
		return Rect2()
	var box: Rect2 = LabelKinds.screen_box(camera, self)
	if liftable and box.has_area():
		box = Rect2(box.position + Vector2(0.0, offset.y * LabelKinds.pixels_per_unit(camera, self)), box.size)
	# Measured at the scale it is drawn at now: brought to the one without the crowding.
	var now: float = maxf(global_transform.basis.get_scale().y, HIDDEN_SCALE)
	var parent := get_parent() as Node3D
	var inherited: float = parent.global_transform.basis.get_scale().y if parent != null else 1.0
	var grow: float = _drawn / maxf(now / maxf(inherited, 0.0001), HIDDEN_SCALE)
	var anchor: Vector2 = camera.unproject_position(global_position)
	return Rect2(anchor + (box.get_center() - anchor) * grow - box.size * grow * 0.5, box.size * grow)
