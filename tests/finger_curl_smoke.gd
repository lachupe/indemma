# tier: fast
extends "res://tests/test_support.gd"

const BodySweep = preload("res://tests/body_sweep.gd")
const CLIPS: Array[String] = ["Idle", "Walk", "Punch_Cross"]
const SHARES: Array[float] = [0.0, 0.5]
const SLACK_DEGREES: float = 12.0

var failed: bool = false
var sweep: BodySweep
var fingered: int = 0
var most: float = 0.0
var most_where: String = ""

func run() -> void:
	sweep = BodySweep.new(self)
	await sweep.over_bodies(measure, true)
	check(fingered > 5 or not sweep.only.is_empty(), "bodies with finger bones were posed (%d)" % fingered)
	print("finger_curl: %d bodies with fingers; a finger strays from the library's at most %.1f degrees (%s)"
		% [fingered, most, most_where])
	if not failed:
		print("finger curl smoke OK: the fingers bend in their hands as the library's do")
	end_test(1 if failed else 0)

func measure(rig: RetargetedBody, name: String) -> void:
	if rig.target_skeleton.find_bone("LeftIndexIntermediate") < 0:
		return
	fingered += 1
	for clip: String in CLIPS:
		if not rig.has_clip(clip):
			continue
		var length: float = rig.player.get_animation(clip).length
		for share: float in SHARES:
			await sweep.posed_at(rig, clip, length * share)
			var worst: Array = worst_digit(rig.source_skeleton, rig.target_skeleton)
			if float(worst[0]) > most:
				most = float(worst[0])
				most_where = "%s %s in %s" % [name, str(worst[1]), clip]
			if float(worst[0]) > SLACK_DEGREES:
				check(false, "%s: in %s at %.2f s the %s points %.0f degrees away from the library's in its hand"
					% [name, clip, length * share, str(worst[1]), float(worst[0])])

func worst_digit(source: Skeleton3D, target: Skeleton3D) -> Array:
	var worst: Array = [0.0, ""]
	for side: String in RetargetedBody.HAND_SIDES:
		var source_hand: Basis = hand_frame(source, side)
		var target_hand: Basis = hand_frame(target, side)
		if source_hand == Basis() or target_hand == Basis():
			continue
		for digit: Array in RetargetedBody.DIGITS:
			for at: int in range(2):
				var from: String = side + str(digit[at])
				var to: String = side + str(digit[at + 1])
				var source_way: Vector3 = source_hand.inverse() * segment(source, from, to)
				var target_way: Vector3 = target_hand.inverse() * segment(target, from, to)
				if source_way == Vector3.ZERO or target_way == Vector3.ZERO:
					continue
				var apart: float = rad_to_deg(source_way.angle_to(target_way))
				if apart > float(worst[0]):
					worst = [apart, from]
	return worst

func hand_frame(skeleton: Skeleton3D, side: String) -> Basis:
	var along: Vector3 = segment(skeleton, side + "Hand", side + "MiddleProximal")
	var row: Vector3 = segment(skeleton, side + "IndexProximal", side + "LittleProximal")
	var palm: Vector3 = along.cross(row)
	if along == Vector3.ZERO or palm.length_squared() < 0.01:
		return Basis()
	palm = palm.normalized()
	return Basis(along, palm.cross(along), palm)

func segment(skeleton: Skeleton3D, from: String, to: String) -> Vector3:
	var a: int = skeleton.find_bone(from)
	var b: int = skeleton.find_bone(to)
	if a < 0 or b < 0:
		return Vector3.ZERO
	var way: Vector3 = skeleton.get_bone_global_pose(b).origin - skeleton.get_bone_global_pose(a).origin
	return way.normalized() if way.length_squared() > 0.0000001 else Vector3.ZERO
