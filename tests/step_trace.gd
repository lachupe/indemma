extends RefCounted

const STEP_SECONDS: float = 1.0 / 120.0
const STEPS_MOST: int = 6000


static func walk(app: Node, to: String, mover: EntityView = null) -> Array[Dictionary]:
	var walker: EntityView = mover if mover != null else app.actor
	var samples: Array[Dictionary] = []
	app.navigator.request_room(to)
	var tweens: Array[Tween] = []
	for figure: EntityView in [app.actor, walker, app.actor.saddle.mount]:
		if figure == null or not is_instance_valid(figure):
			continue
		if figure.motion != null and figure.motion.is_valid() and not tweens.has(figure.motion):
			tweens.append(figure.motion)
		var door: Tween = app.walker.door_tween(figure)
		if door != null and door.is_valid() and not tweens.has(door):
			tweens.append(door)
	for tween: Tween in tweens:
		tween.pause()
	samples.append(sample(app))
	for step: int in range(STEPS_MOST):
		var left: bool = false
		for tween: Tween in tweens:
			if tween.is_valid() and tween.custom_step(STEP_SECONDS):
				left = true
		samples.append(sample(app))
		if not left:
			break
	return samples


static func sample(app: Node) -> Dictionary:
	var mount: EntityView = app.actor.saddle.mount
	return {"scale": app.actor.scale.x, "mount": mount.scale.x if mount != null else -1.0, "at": app.actor.global_position}
