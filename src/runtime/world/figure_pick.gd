class_name FigurePick

const BODY_REACH: float = 16.0

static func drawn_height(view: Node3D) -> float:
	return (view as EntityView).figure_height() if view is EntityView else EntityView.HEIGHT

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
	var middle: Vector3 = (foot + head) * 0.5
	var beside: Vector3 = middle + camera.global_basis.x * foot.distance_to(head)
	var tall: float = camera.unproject_position(middle).distance_to(camera.unproject_position(beside))
	return (low + along * share).distance_to(screen) / maxf(minf(along.length(), tall) * RoomOccupants.BODY_SHARE, reach)

static func stands_behind(view: Node3D, thing: Vector3, camera: Camera3D) -> bool:
	var beyond: Vector3 = view.global_position - Vector3(thing.x, view.global_position.y, thing.z)
	return beyond.dot(-camera.global_basis.z) > 0.0
