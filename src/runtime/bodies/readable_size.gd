class_name ReadableSize
extends RefCounted
## What keeps a readable size far off on the distance dial (FEAT.299; the user, 2026-11-16: "Char adapts, tries to keep sensible
## size and still make sense and stay visible. The same for critical items - players, mobs, loot, corpses."). The CRITICAL things
## (EntityView through BodyHold: the figure, players, mobs, mounts; GroundItemsView's markers; ContainerView's stand-ins: corpses and chests) ask
## factor() each frame and draw themselves at it; their own size (a figure's room size, its gaits, the camera's measure) stays.
##
## One rule, DistanceDial.held(): 1 at t = 0, so near (the play and landscape views in the figure's room) everything is its true
## size; where t (the dial's value at the thing: its distance from the figure, the zoom) is past 0, the factor that holds a
## figure-sized thing (EntityView.HEIGHT) at the dial's hold.pixels on screen, reached over hold.ramp of t. Every thing at one
## point takes the same factor, so their proportions stay (a rat beside a man, a pile beside its finder). Off in the eyes and
## where the figure's room is off the dial (indoors, a miniature, an instance): DialFollow binds the rule for each frame
## (DialFollow.held_rule(), LabelKinds.dial_frame()).

## How tall a figure of `height` standing at `point` is drawn on `camera`'s screen, in pixels (0 behind the camera).
static func pixels_tall(camera: Camera3D, point: Vector3, height: float) -> float:
	if camera == null or camera.is_position_behind(point):
		return 0.0
	var screen: float = float(camera.get_viewport().get_visible_rect().size.y)
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return height * screen / maxf(camera.size, 0.0001)
	var depth: float = -(camera.global_transform.affine_inverse() * point).z
	return height * screen / maxf(2.0 * tan(deg_to_rad(camera.fov) * 0.5) * depth, 0.0001)

## The factor a CRITICAL thing standing at `point` is drawn at now (1 where the held sizes do not apply).
static func factor(camera: Camera3D, point: Vector3) -> float:
	var rule: Callable = LabelKinds.live.held_at
	if not rule.is_valid() or camera == null:
		return 1.0
	return TypedRead.num_of(rule.call(point, pixels_tall(camera, point, EntityView.HEIGHT)))

## Draws a container ContainerView shows (its record: "node", "matched", "label") at the factor where it stands: a stand-in of the
## view's own (a corpse, a chest no prop draws) keeps a readable size far off and the words over a corpse their pixels
## (Nameplate.held); a prop of the room's ("matched") is scenery and stays.
static func hold_stand_in(camera: Camera3D, record: Dictionary) -> void:
	var node_value: Variant = record.get("node")
	var node: Node3D = node_value if is_instance_valid(node_value) and node_value is Node3D else null
	if node == null or TypedRead.flag(record, "matched"):
		return
	var held: float = factor(camera, node.global_position)
	if not is_equal_approx(node.scale.x, held):
		node.scale = Vector3.ONE * held
	var words_value: Variant = record.get("label")
	var words: Nameplate = words_value if is_instance_valid(words_value) and words_value is Nameplate else null
	if words != null:
		words.held = held
