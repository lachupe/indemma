# tier: fast
extends "res://tests/test_support.gd"

const HORSE_PIECE: String = "horse_still"
const SEAT_SLACK: float = 0.02
const EYE_SLACK: float = 0.02

func _initialize() -> void:
	call_deferred("run")

func figure(at: Vector3) -> EntityView:
	var view := EntityView.new()
	root.add_child(view)
	view.configure(Color.WHITE, "")
	view.snap(at)
	return view

func horse(at: Vector3) -> EntityView:
	var view := EntityView.new()
	root.add_child(view)
	view.configure_creature({"model": String(NatureKit.PIECES[HORSE_PIECE]["path"]), "height": 1.7}, "")
	view.snap(at)
	return view

static func flat(point: Vector3) -> Vector3:
	return Vector3(point.x, 0.0, point.z)

func seat_gap(rider: EntityView) -> float:
	var seat: Vector3 = rider.saddle.mount.saddle.saddle_point() - Vector3(0.0, rider.saddle.seat_height(), 0.0)
	return rider.global_position.distance_to(seat)

func run() -> void:
	var player: EntityView = figure(Vector3.ZERO)
	var steed: EntityView = horse(Vector3.ZERO)
	var other: EntityView = figure(Vector3(4.0, 0.0, 0.0))
	var other_steed: EntityView = horse(Vector3(4.0, 0.0, 0.0))
	await settle(2)
	player.saddle.set_mounted(steed)
	other.saddle.set_mounted(other_steed)
	var eyes := FirstPersonView.new()
	root.add_child(eyes)
	await settle(1)
	eyes.enable(player, 0.0)
	player.set_first_person(true)
	await settle(30)
	check(player.saddle.carried() and other.saddle.carried(), "both riders sit their horses")
	var ways: Array[Vector3] = [Vector3(0.0, 0.0, -16.0), Vector3(16.0, 0.0, 0.0), Vector3(0.0, 0.0, 16.0)]
	var frames: int = 0
	var worst_seat: float = 0.0
	var worst_eye: float = 0.0
	var worst_lead: float = 0.0
	for way: Vector3 in ways:
		player.face_towards(way)
		other.face_towards(way)
		player.move_to(player.target_position + way, MovementTiming.STEP_SECONDS)
		other.move_to(other.target_position + way, MovementTiming.STEP_SECONDS)
		var until: int = Time.get_ticks_msec() + int(MovementTiming.STEP_SECONDS * 1000.0) + 300
		while Time.get_ticks_msec() < until:
			await process_frame
			frames += 1
			worst_seat = maxf(worst_seat, maxf(seat_gap(player), seat_gap(other)))
			worst_eye = maxf(worst_eye, eyes.global_position.distance_to(FirstPersonView.eye_of(player)))
			var ahead: Vector3 = flat(steed.saddle.saddle_point()) - flat(eyes.global_position)
			worst_lead = maxf(worst_lead, ahead.dot(way.normalized()))
	check(frames > 20, "the ride was watched frame by frame: %d frames" % frames)
	check(worst_seat < SEAT_SLACK, "every frame each rider sits its saddle: worst %.3f off" % worst_seat)
	check(worst_eye < EYE_SLACK, "every frame the first-person eye is at the rider's eyes: worst %.3f off" % worst_eye)
	check(worst_lead < EYE_SLACK, "the horse never runs ahead of the eye: its saddle at most %.3f ahead" % worst_lead)
	print("riding eye smoke: %d frames, seat %.4f, eye %.4f, saddle ahead %.4f" % [frames, worst_seat, worst_eye, worst_lead])
	end_test(0)
