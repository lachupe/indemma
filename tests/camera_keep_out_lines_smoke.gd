# tier: fast
extends "res://tests/test_support.gd"

# OrbitRig.kept() over made-up land, no map (FIX.357, decided by Fable 2026-11-12, user asleep): the lift is found on
# the ground on the line, then the ground beside the line is read once against the lifted line, with no gate that can
# miss a corner.
#   - A cliff standing beside the line and parallel to it over flat ground, within KEEP_LIP of the line, lifts the
#     camera so the line passes over it: 9 over the line's ground (between the old gate's KEEP_NEAR 6 and KEEP_LIP 12,
#     which the steep gate let through) and 5.8 (just under KEEP_NEAR).
#   - Over smooth ground (no corner beside the line) the sides are read once: at most two reads beside for each on the
#     line (both sides of each point within KEEP_LIP of the line, no second side pass); on a long line, where most of
#     the ground stands further than KEEP_LIP under it, no more reads beside than on it. (A short line low over the
#     ground has every point within KEEP_LIP: about 1.4 to 1.7 reads beside for each on it, the cost of reading every
#     corner that can clip the line; FIX.357.)
# Counts of reads, never milliseconds.
#
#   ./run.sh --headless --script tests/camera_keep_out_lines_smoke.gd

var failed: bool = false
var reads: int = 0

## `ground` that counts its reads in `reads`.
func counted(ground: Callable) -> Callable:
	return func(x: float, z: float, feet: float) -> float:
		reads += 1
		return float(ground.call(x, z, feet))

func run() -> void:
	var target := Vector3(0.0, 0.7, 0.0)
	# The camera stands south (+z) of the target; the line runs along x = 0. The game's zoom and zoomed out twice.
	var poses: Array = [[40.0, Vector2.ZERO], [92.8, Vector2(0.0, -9.6)]]
	for high: float in [9.0, 5.8]:
		# A cliff's top 0.4 to 4 to the side of the line, from 12 to 40 out; the line's own ground is flat.
		var cliff: Callable = func(x: float, z: float, _feet: float) -> float:
			return high if x >= 0.4 and x <= 4.0 and z >= 12.0 and z <= 40.0 else 0.0
		for pose: Array in poses:
			var distance: float = float(pose[0])
			var offset: Vector2 = pose[1]
			var tilt: float = atan2(offset.y, distance)
			var plain: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.25, distance, 1.0, offset, cliff, Callable(), false)
			var found: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.25, distance, 1.0, offset, cliff)
			var at_cliff: float = target.y + 12.0 * tan(0.25 + found.x + tilt)
			check(plain.x == 0.0 and found.x > 0.0 and found.y == 1.0 and at_cliff >= high,
				"A cliff %.1f high beside the line, %.0f out, lifts the camera (the line alone asks %.3f; lift %.3f, the line passes its near end at %.2f)" % [
					high, distance, plain.x, found.x, at_cliff])
	# Smooth land: rolling ground and a long rounded ridge across the line that lifts the camera; nothing stands beside the
	# line higher than on it but the slope's own rise.
	var rolling: Callable = func(x: float, z: float, _feet: float) -> float:
		return 2.0 * sin(z * 0.15) + 1.5 * sin(x * 0.2 + z * 0.05)
	var ridge: Callable = func(x: float, z: float, _feet: float) -> float:
		return 14.0 * exp(-pow((z - 25.0) / 8.0, 2.0)) + 0.5 * sin(x * 0.3)
	var slope: Callable = func(_x: float, z: float, _feet: float) -> float:
		return 0.18 * z + sin(z * 0.2)
	var named: Dictionary = {"rolling ground": rolling, "a rounded ridge": ridge, "a smooth slope up": slope}
	for name: String in named:
		for pose: Array in poses:
			for angle: float in [0.25, 0.5]:
				var distance: float = float(pose[0])
				var offset: Vector2 = pose[1]
				var ground: Callable = counted(named[name])
				reads = 0
				OrbitRig.kept(target, 0.0, 0.0, angle, distance, 1.0, offset, ground, Callable(), false)
				var centre: int = reads
				reads = 0
				OrbitRig.kept(target, 0.0, 0.0, angle, distance, 1.0, offset, ground)
				var beside: int = reads - centre
				print("  %s, %.0f out, angle %.2f: %d reads on the line, %d beside it" % [name, distance, angle, centre, beside])
				check(beside <= 2 * centre, "Over %s (%.0f out, angle %.2f) the ground beside the line is read once, against the lifted line (%d beside, %d on it)" % [
					name, distance, angle, beside, centre])
				if distance > 90.0 and angle < 0.3:
					check(beside <= centre, "Over %s on a long line (%.0f out, angle %.2f) the reads beside it cost no more than those on it (%d beside, %d on it)" % [
						name, distance, angle, beside, centre])
	print("Camera keep-out lines smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)
