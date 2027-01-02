class_name BodyHold
extends RefCounted
# A figure's drawn size on the distance dial (FEAT.299, ReadableSize): 1 near; far off larger, so that it keeps a readable size
# on screen. One per figure (EntityView.sizing), asked each frame by the figure (hold()). Only what is drawn: the figure's
# children (the body, the rings at its feet, the selection ring, the plate's place over the head; the plate keeps its own
# scale, so its pixels) are scaled about its feet. The figure's own scale (its room's size, which Walker, the camera and the
# occupants read), figure_height(), EntityView.HEIGHT and its gaits are untouched.
#
# A child's scale and place are scaled from what its owner last gave it: what this part last wrote is kept by child, and a
# child whose scale or place differs from it (axis by axis) was given a new one since (a new body, a ring made, the plate placed afresh, the
# body lowered into water, place_model()'s offsets), which is then taken as its true size.

## The figure this draws.
var view: EntityView
## The factor the figure is drawn at now.
var held: float = 1.0
## By child (instance id): [the factor it was drawn at, the scale and the place written then].
var _written: Dictionary[int, Array] = {}

func _init(figure: EntityView) -> void:
	view = figure

## Draws the figure at the factor ReadableSize gives where it stands now (1 in the eyes).
func hold() -> void:
	if not view.is_inside_tree():
		return
	to(1.0 if view.first_person else ReadableSize.factor(view.get_viewport().get_camera_3d(), view.global_position))

func to(factor: float) -> void:
	held = factor
	var standing: int = 0
	for child: Node in view.get_children():
		var node := child as Node3D
		if node == null:
			continue
		standing += 1
		var id: int = node.get_instance_id()
		var was: float = 1.0
		var last_scale: Vector3 = node.scale
		var last_place: Vector3 = node.position
		if _written.has(id):
			var last: Array = _written[id]
			was = TypedRead.num_of(last[0])
			last_scale = last[1]
			last_place = last[2]
		var scaled: Vector3 = node.scale if node == view.plate else given(node.scale, last_scale, was) * factor
		var placed: Vector3 = given(node.position, last_place, was) * factor
		if _written.has(id) and node.scale.is_equal_approx(scaled) and node.position.is_equal_approx(placed):
			continue
		node.scale = scaled
		node.position = placed
		_written[id] = [factor, node.scale, node.position]
	if _written.size() > standing:
		forget_gone()

func forget_gone() -> void:
	var here: Dictionary[int, bool] = {}
	for child: Node in view.get_children():
		here[child.get_instance_id()] = true
	for id: int in _written.keys():
		if not here.has(id):
			_written.erase(id)

## What an owner gave a child, axis by axis: `now` where it differs from what this part wrote (`written`, at factor `was`),
## else that write undone. By axis, since an owner may write one and leave the others (place_model() the body's x and z).
static func given(now: Vector3, written: Vector3, was: float) -> Vector3:
	var own: Vector3 = now
	for axis: int in 3:
		if is_equal_approx(now[axis], written[axis]):
			own[axis] = now[axis] / was
	return own
