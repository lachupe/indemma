class_name FigurePick

# Which standing figure a point of the screen is on, as a click picks it: RoomOccupants.figure_at() over the room's
# people, and CommandRunner.own_figure_at() for the player's own figure, which a click picks before the ground's
# things (FIX.347). Moved out of room_occupants.gd.

## How tall a figure is drawn before its own scale: the height its body was built at (EntityView.figure_height(), the
## creature catalogue's for its kind and size words: figure.size, FIX.805), a person's for anything else.
static func drawn_height(view: Node3D) -> float:
	return (view as EntityView).figure_height() if view is EntityView else EntityView.HEIGHT

## How near `screen` is to a figure's middle line on screen: 0 on it, 1 at the edge of what still counts as on it
## (BODY_SHARE of its height to either side, at least `reach` pixels), INF where it is hidden, gone or behind the camera.
static func score(view: Node3D, screen: Vector2, camera: Camera3D, reach: float = 42.0) -> float:
	if not is_instance_valid(view) or not view.is_visible_in_tree():
		return INF
	var foot: Vector3 = view.global_position
	var head: Vector3 = foot + Vector3.UP * drawn_height(view) * maxf(view.global_transform.basis.get_scale().y, 0.01)
	if camera.is_position_behind(foot) or camera.is_position_behind(head):
		return INF
	var low: Vector2 = camera.unproject_position(foot)
	var along: Vector2 = camera.unproject_position(head) - low
	var share: float = clampf((screen - low).dot(along) / maxf(along.length_squared(), 0.0001), 0.0, 1.0)
	return (low + along * share).distance_to(screen) / maxf(along.length() * RoomOccupants.BODY_SHARE, reach)
