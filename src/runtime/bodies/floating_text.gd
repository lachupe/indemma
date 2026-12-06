class_name FloatingText
extends Nameplate

# A few words beside a blow for half a second -- "Extremely hard and shatters it!" -- then gone.
#
# Built on the nameplate, so it keeps the same constant size on screen at any zoom and never
# grows to cover the room; it only rises a little and fades. Several landing on the same figure
# at once are stacked rather than drawn over each other, which is common: incoming blows bunch.

## How long the words stay fully visible, then how long they take to fade.
const HOLD_SECONDS: float = 0.5
const FADE_SECONDS: float = 0.35
## How far they drift upwards over their life, in room units.
const RISE: float = 0.5
## Vertical gap between stacked texts on one figure.
const STACK_STEP: float = 0.24

## Words that must stand out -- a blow that shatters, "Dead" -- are drawn this much larger; a tickle
## a little smaller. 1 is the nameplate's own size.
const LARGE: float = 1.45
const SMALL: float = 0.85

var age: float = 0.0
## How large, against the nameplate's constant size on screen: see LARGE and SMALL.
var size: float = 1.0
var _start_height: float = 0.0

static func spawn(parent: Node, at: Vector3, words: String, colour: Color, stack: int = 0,
		size: float = 1.0) -> FloatingText:
	var text := FloatingText.new()
	text.size = size
	parent.add_child(text)
	text.global_position = at + Vector3(0.0, STACK_STEP * float(stack), 0.0)
	text._start_height = text.position.y
	text.set_title(words)
	text.set_colour(colour)
	return text

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"bodies.floating_text")
	process_frame_work(delta)
	FrameBudget.end(&"bodies.floating_text")

func process_frame_work(delta: float) -> void:
	age += delta
	var life: float = HOLD_SECONDS + FADE_SECONDS
	if age >= life:
		queue_free()
		return
	position.y = _start_height + RISE * (age / life)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera != null:
		scale = Vector3.ONE * correction(camera, camera.global_position.distance_to(global_position)) * size
	var alpha: float = 1.0 if age < HOLD_SECONDS else 1.0 - (age - HOLD_SECONDS) / FADE_SECONDS
	label.modulate = Color(_colour, _colour.a * alpha)
	label.outline_modulate = Color(label.outline_modulate, 0.85 * alpha)
