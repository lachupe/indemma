# tier: map own
extends "res://tests/test_support.gd"

# MAPEDIT.12 and FIX.80 (the user, 2026-10-05, The Redhorn Pass): "if you rotate the camera "inside" the mountain" the
# land is an empty shell from inside, and "high mountains which are distant to the character, but close to the camera
# do not go transparent and block the view". The user's call: "Keep camera out". The orbit camera (OrbitRig) is kept
# out of the land: where the land stands in the line from what it follows to where the angle and the zoom would put it,
# it is lifted over the slope, and moved in towards the character where lifting is not enough (OrbitRig.keep_out()).
#
# Held by facts, no picture: with the body in the pass's rooms and the camera turned all the way round at the lowest,
# the usual and a steep angle, at the game's zoom and zoomed out,
#   - the camera stands over the ground drawn under it (GroundField.surface(), what a figure stands on), by OVER;
#   - no point of the line from the camera to the body is under the drawn ground (from NEAR_BODY off the body on);
#   - the angle the user set is not changed (rig.pitch), and with the land out of the way the camera is where the
#     angle and the zoom put it (a level room: The Prancing Pony's street has nothing to keep out of).
# At the lowest tilt the sweep takes third person's rules (OrbitRig.third, ThirdPersonCamera; FIX.558): moved in along its
# line, never lifted, and a side's rock pieces cleared from sight rather than avoided: a third-person pose with the land
# still in the line is held only to have the land's cut on (the rig does not keep it).
#
# And, since 2026-10-08 (the user's pictures of the day: at 15261 the default view was a rock surface), by what is
# DRAWN there, not only by the heights: no mesh of the rock that stands as land (SightLand: cliff faces, the rock over
# a cave, a footprint's ground) is crossed by the line from the eye to the body, asked of every mesh's own triangles
# (the test's own search over every MeshInstance3D drawn, not the rig's); a mesh in the line that is neither marked
# nor a built thing that fades (BUILT) fails too, so rock of a new kind is noticed. A side's border rocks are batches
# (BarrierBatch, FEAT.91 package 2) marked as land: each of their pieces is asked, from the placements kept beside the
# batch. The same in more rooms of the pass and in two other mountain places (the Grey Mountains climb, the Misty
# block), so the rig is not fitted to two rooms; and at 15261 in the poses of the pictures. What a mesh search does not
# see: the other MultiMesh props (the dressing's boulders, trees), which a headless run gives no places for.
#
# The land's own cut along the line of sight (world_terrain.gdshader's `cutaway`) is held as the last resort: off in
# every pose the camera keeps the line itself (all of them here), on when it is panned off the body. Its look (no
# straight limit, a tinted rim) is a picture's matter: captures-2026-10-08/camera/cutaway-*.
#
# Before the map, OrbitRig.kept() alone over made-up land: a low ridge is cleared by a lift, a wall too tall for any
# angle by moving in, level ground and a target under the land change nothing, nor does a low rise behind the target
# seen from far out; a crest two units wide far out is found; a sheet of rock that is in no height is lifted over, or
# stopped short of. And a rig of its own: what the land asks is eased in, a cut takes it at once, and the eye on its
# way is never under the ground. In a town's street (Fornost's
# Guild Street, level floors and house walls) the camera is not lifted or moved at all.
#
#   ./run.sh --headless --script tests/camera_keep_out_smoke.gd -- --map=$(tools/store_paths.py map) [--probe]
#
# --probe: prints every pose's numbers. --before: the rig's land taken away, the camera as it was before the fix (the
# checks then fail: 2026-10-08, 13 to 41 of each room's 144 poses in the land, 54 to 107 with the line through it).
# --no-rock: the rig's rock taken away, the heights alone as 3ccd6f69 left it (the rock checks then fail).

const MapSource = preload("res://tests/map_source.gd")
## The rooms of the user's two screenshots, and two more of the pass: the map must have them.
const ROOMS: PackedStringArray = ["15259", "15261", "15260", "15258"]
## More of the pass, the climb into the Grey Mountains and the Misty block: held the same way where the map has them.
const MORE: PackedStringArray = ["15257", "15262", "15161", "7645", "7646", "7647", "7648", "7649", "8223", "8227", "7897"]
## The poses of the pictures of 2026-10-08 at 15261 (captures-2026-10-08/10-redhorn-e, -k, -l): turn, angle, zoom.
const PICTURES: Array = [[0.0, 0.8, 21.0, "the default view"], [PI / 4.0, 0.8, 21.0, "turned to bearing 315"], [0.0, 0.8, 40.0, "zoomed out to 40"]]
const STREET: String = "3896"
const PITCHES: PackedFloat32Array = [0.25, 0.5, 0.8]
## The tilt of the rig of its own (eased()), the high view's rules (not OrbitRig.third).
const EASED_PITCH: float = 0.7
const YAWS: int = 24
## How far over the drawn ground the camera must stand, and how far from the body the line is looked at from.
const OVER: float = 0.25
const NEAR_BODY: float = 1.5
const STEP: float = 0.5
## Built things and models a line may cross: they fade or are cut away (walls, roofs, a portal's model, a bridge, the
## mist of a maze, the dark in a cave's mouth), as part of a mesh's path; and whatever fades with a side of its room, by construction
## (fades_with_side(): a way's leaf or cover, WayObject, under no name of these since FIX.794). Pieces with no name of their own (the kits'
## walls and props, "@MeshInstance3D@...") are counted with them.
## "/Way/Timber" is the plain steps of a built way up or down (RoomWaysBuilder): since the height field's step 2b the rooms of the
## Grey and Misty Mountains' climbs (7647, 7648, 7649, 8223, 8227) have such steps where the second solver gave them ledges of
## rock; they are scenery the line may cross, as a prop is.
const BUILT: PackedStringArray = ["/Portal_", "/Roof_", "/bridge/", "/MazeMist/", "/Mouth", "/Lid", "/Wall", "/Door", "/Ceiling", "/Way/Timber"]
## The most a reading of the land may take on average in a room, microseconds: 3ccd6f69 measured 1650 to 2280 on this
## sweep's four rooms (the desktop, nice 19); the limit is loose because the test shares the machine.
const READING_USEC: int = 4000
## How many times the ground reads of the line alone a reading may take with the sides read too (FIX.357: 2.0 measured
## on the mountain rooms, 2026-11-12; a loose guard against a return to FIX.344's reading of every point's sides).
const READS_BESIDE: float = 2.2

var app: Node
var failed: bool = false
var probe: bool = false
var feet_y: float = 0.0
## The points line_clearance() looked at, and those with no drawn ground under them (skipped: counted, then checked).
var line_points: int = 0
var line_unread: int = 0
## How many times the rig read the ground (rig.land wrapped in run()): per reading of the land, the cost FIX.357 holds down.
var grounds: int = 0
## Over every room swept: the rig's ground reads and readings, and the line alone's reads and the poses (reads_held()).
var swept_grounds: int = 0
var swept_readings: int = 0
var swept_centre: int = 0
var swept_poses: int = 0
## Every mesh drawn round the room under test (gather()), and the meshes' triangles by mesh.
var meshes: Array = []
var triangles: Dictionary = {}
var unnamed := RegEx.create_from_string("^@?MeshInstance3D")

## The drawn ground under `point`, for the body where it stands: what it would stand on there (GroundField.surface()
## from its feet's height, a bridge's deck left out) or the shaped floor of a room there at any height, the higher.
## (The land's own height where a room is built is not drawn: the room's floor is.)
func ground_at(point: Vector3) -> float:
	var found: Dictionary = app.walker.ground_field().surface(point.x, point.z, feet_y, false)
	var y: float = NAN if str(found.get("kind", "")) == GroundField.DECK else float(found.get("ground_y", NAN))
	var top: float = app.window.shaped.shaped_top(point)
	if not is_nan(top):
		y = top if is_nan(y) else maxf(y, top)
	return y

## How far the lowest point of the line from `eye` to `body` stands over the drawn ground (negative: under it), from
## NEAR_BODY off the body to the eye.
func line_clearance(eye: Vector3, body: Vector3) -> float:
	var length: float = eye.distance_to(body)
	var least: float = INF
	var along: float = NEAR_BODY
	while along <= length:
		var point: Vector3 = body.lerp(eye, along / length)
		var ground: float = ground_at(point)
		line_points += 1
		if is_nan(ground):
			line_unread += 1
		if not is_nan(ground):
			if probe and point.y - ground < least and point.y - ground < 0.0:
				print("    under at %.1f of %.1f: line %.2f, ground %.2f; body %.2f lift %.3f share %.2f" % [along, length,
					point.y, ground, body.y, app.rig.keep_lift, app.rig.keep_share])
			least = minf(least, point.y - ground)
		along += STEP
	return least

## OrbitRig.kept() over made-up land: the camera stands south (+z) of a target at the origin.
func made_up() -> void:
	var target := Vector3(0.0, 0.7, 0.0)
	var level: Callable = func(_x: float, _z: float, _feet: float) -> float: return 0.0
	var ridge: Callable = func(_x: float, z: float, _feet: float) -> float: return 10.0 if z >= 20.0 and z <= 30.0 else 0.0
	var wall: Callable = func(_x: float, z: float, _feet: float) -> float: return 200.0 if z >= 5.0 else 0.0
	var buried: Callable = func(_x: float, _z: float, _feet: float) -> float: return 6.0
	var none := Vector2(0.0, 1.0)
	check(OrbitRig.kept(target, 0.0, 0.0, 0.3, 40.0, 1.0, Vector2.ZERO, level) == none, "Over level ground the camera is left where the angle and the zoom put it")
	check(OrbitRig.kept(target, 0.0, 0.0, 0.8, 40.0, 1.0, Vector2.ZERO, ridge) == none, "A ridge under the line of sight is not in the way")
	var over: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.3, 40.0, 1.0, Vector2.ZERO, ridge)
	# The line at the lifted angle passes the ridge's near edge (20 out) over its top and the clearance.
	var passes: float = target.y + 20.0 * tan(0.3 + over.x)
	check(over.x > 0.0 and over.y == 1.0 and passes >= 10.0 + OrbitRig.KEEP_CLEAR and 0.3 + over.x < 0.6,
		"A ridge in the line of sight lifts the camera over it and no more (lift %.3f, the line passes at %.2f over a ridge of 10)" % [over.x, passes])
	var before: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.3, 40.0, 1.0, Vector2.ZERO, wall)
	var stands: float = 40.0 * before.y * cos(0.3 + before.x)
	check(absf(0.3 + before.x - OrbitRig.KEEP_STEEPEST) < 0.001 and before.y < 1.0 and stands < 5.0,
		"A wall too tall for any angle moves the camera in, in front of it (the angle %.3f, %.1f out, the wall at 5, share %.3f)" % [0.3 + before.x, stands, before.y])
	check(OrbitRig.kept(target, 0.0, 0.0, 0.3, 40.0, 1.0, Vector2.ZERO, buried) == none, "A target under the land (a room under the ground) is not kept out of it")
	var turned: Vector2 = OrbitRig.kept(target, 0.0, PI, 0.3, 40.0, 1.0, Vector2.ZERO, ridge)
	check(turned == none, "Turned to the other side, where no ridge stands, nothing is asked")
	# Zoomed out (camera.size 400 is 879 away): a rise of 7 that begins 20 behind the target is far under the line at
	# the usual angle. With the points spaced evenly, 29 apart, the point 1.5 out took its height and the camera went
	# to its steepest (the Grey Havens at 1191, tests/local_spaces_smoke.gd's picks, red on bd9f6e76).
	var rise: Callable = func(_x: float, z: float, _feet: float) -> float: return 7.0 if z >= 20.0 else 0.0
	for offset: Vector2 in [Vector2.ZERO, Vector2(0.0, -91.4)]:
		var far: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.8, 879.2, 1.0, offset, rise)
		check(far == none, "Zoomed out, a low rise behind the target does not lift the camera (eye offset %s: %s)" % [offset, far])
	# 15258's pose of 2026-10-08: zoomed out twice at the lowest angle, a crest 47 out. 3ccd6f69's points stood 9 apart
	# there. A crest five units wide is found wherever it stands; one two units wide where the line passes within
	# OrbitRig.KEEP_NEAR of the ground beside it (further over the ground every third point is read: KEEP_COARSE).
	for crest_at: Vector2 in [Vector2(40.3, 5.0), Vector2(47.0, 5.0), Vector2(53.9, 5.0), Vector2(71.2, 5.0), Vector2(12.1, 2.0), Vector2(20.3, 2.0), Vector2(31.3, 2.0)]:
		var crest: Callable = func(_x: float, z: float, _feet: float) -> float: return 12.0 if z >= crest_at.x and z <= crest_at.x + crest_at.y else 0.0
		var found: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.25, 92.8, 1.0, Vector2(0.0, -9.6), crest)
		var at_crest: float = target.y + crest_at.x * tan(0.25 + found.x + atan2(-9.6, 92.8))
		check(found.x > 0.0 and at_crest >= 12.0 + OrbitRig.KEEP_CLEAR, "A crest %.0f units wide %.1f out is lifted over (lift %.3f, the line passes at %.2f over a crest of 12)" % [
			crest_at.y, crest_at.x, found.x, at_crest])
	# 7645's pose (FIX.255): the same line, a cliff up from 2 under the target's ground to a plateau 5.5 over it, its top edge a
	# lip of 14 that the line passes under. The points always read either side of the lip stand on the plateau, more than
	# OrbitRig.KEEP_NEAR under the line; the land rises fast (KEEP_FAST) to the one before, so those between are read too.
	var cliff: Callable = func(_x: float, z: float, _feet: float) -> float:
		return -2.0 if z < 79.0 else 14.0 if z >= 81.2 and z <= 82.4 else 5.5
	var lipped: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.25, 92.8, 1.0, Vector2(0.0, -9.6), cliff)
	var at_lip: float = target.y + 81.2 * tan(0.25 + lipped.x + atan2(-9.6, 92.8))
	check(lipped.x > 0.0 and at_lip >= 14.0, "A cliff's lip between the points read far under the line is lifted over (lift %.3f, the line passes at %.2f over a lip of 14)" % [
		lipped.x, at_lip])
	var spread: PackedFloat32Array = OrbitRig.kept_points(1.5, 90.0, 1.0)
	var widest: float = 0.0
	for index: int in range(1, spread.size()):
		widest = maxf(widest, spread[index] - spread[index - 1])
	check(spread.size() <= OrbitRig.KEEP_SAMPLES and widest <= OrbitRig.KEEP_STEP + 0.001 and spread[spread.size() - 1] > 90.0,
		"The ground under a line 90 long is read at %d points, %.2f apart at the most, the last past its end" % [spread.size(), widest])
	check(OrbitRig.kept_points(1.5, 9000.0, 1.0).size() <= OrbitRig.KEEP_SAMPLES + 4, "A line 9000 long is read at no more points (%d)" % OrbitRig.kept_points(1.5, 9000.0, 1.0).size())
	# Rock that is in no height: a sheet standing across the line 20 out, 10 high; and one 200 high 6 out.
	var sheet: Callable = func(_body: Vector3, from: Vector3, to: Vector3) -> float: return crossing(from, to, 20.0, 10.0)
	var tower: Callable = func(_body: Vector3, from: Vector3, to: Vector3) -> float: return crossing(from, to, 6.0, 200.0)
	var lifted: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.3, 40.0, 1.0, Vector2.ZERO, level, sheet)
	var clears: float = target.y + 20.0 * tan(0.3 + lifted.x) - OrbitRig.KEEP_CLEAR
	check(lifted.x > 0.0 and lifted.y == 1.0 and clears >= 10.0 and clears < 10.6,
		"A sheet of rock in the line that is in no height lifts the camera over it and little more (lift %.3f, the lowered line passes at %.2f over a sheet of 10)" % [lifted.x, clears])
	check(OrbitRig.kept(target, 0.0, 0.0, 0.8, 40.0, 1.0, Vector2.ZERO, level, sheet) == none, "A sheet of rock under the line is not in the way")
	var short: Vector2 = OrbitRig.kept(target, 0.0, 0.0, 0.3, 40.0, 1.0, Vector2.ZERO, level, tower)
	var out: float = 40.0 * short.y * cos(0.3 + short.x)
	check(absf(0.3 + short.x - OrbitRig.KEEP_STEEPEST) < 0.001 and short.y < 1.0 and out < 6.0 and out > 4.0 * cos(OrbitRig.KEEP_STEEPEST) - 0.01,
		"Rock too tall for any angle moves the camera in, in front of it (the angle %.3f, %.2f out, the rock at 6, share %.3f)" % [0.3 + short.x, out, short.y])

## FIX.357 (Fable, 2026-11-12): the ground beside the line costs at most about as much again as the line, loosely: over
## every room swept, a reading reads at most READS_BESIDE times the grounds the line alone would. Counts, not time; the
## rooms one by one measured 1.97 to 2.27 on 2026-11-12, so the bound is on the whole sweep.
func reads_held() -> void:
	if swept_readings == 0 or swept_poses == 0:
		return
	var per_reading: float = float(swept_grounds) / float(swept_readings)
	var centre_only: float = float(swept_centre) / float(swept_poses)
	print("Over %d poses: %.1f ground reads a reading, %.1f with the line alone, %.2fx" % [swept_poses, per_reading, centre_only,
		per_reading / maxf(1.0, centre_only)])
	check(per_reading <= READS_BESIDE * maxf(1.0, centre_only), "A reading of the land reads the ground %.1f times, %.2f times the line alone's %.1f (at most %.1f), over every room swept" % [
		per_reading, per_reading / maxf(1.0, centre_only), centre_only, READS_BESIDE])

## How far along the line from `from` to `to` it crosses a sheet standing across z = `at` from the ground to `high`.
func crossing(from: Vector3, to: Vector3, at: float, high: float) -> float:
	if (from.z - at) * (to.z - at) > 0.0 or is_equal_approx(from.z, to.z):
		return -1.0
	var share: float = (at - from.z) / (to.z - from.z)
	return share if lerpf(from.y, to.y, share) <= high and lerpf(from.y, to.y, share) >= 0.0 else -1.0

## A rig of its own over a made-up ridge, at a tilt over the low camera's (ThirdPersonCamera, which eases by its own
## rules: tests/third_person_camera_smoke.gd): what the land asks is eased in over frames, a cut takes it at once, and
## the eye on its way is never under the ground (it is there at once where it would be).
func eased() -> void:
	var rig := OrbitRig.new()
	root.add_child(rig)
	rig.camera.h_offset = 0.0
	var ridge: Callable = func(_x: float, z: float, _feet: float) -> float: return 25.0 if z >= 20.0 and z <= 30.0 else 0.0
	rig.land = ridge
	rig.focus = Vector3(0.0, 0.7, 0.0)
	rig.pitch = EASED_PITCH
	rig.camera.size = 29.12
	rig.yaw = PI
	rig.settle_keep()
	check(rig.keep_lift == 0.0 and rig.keep_share == 1.0, "Turned away from the ridge the rig asks for nothing")
	# Turned to the ridge in one frame: eased in.
	rig.yaw = 0.0
	rig.update_camera()
	var want: float = rig._keep_want.x
	var steps: PackedFloat32Array = []
	var lowest: float = INF
	for frame: int in range(40):
		rig.keep_ease(1.0 / 60.0)
		rig.update_camera()
		steps.append(rig.keep_lift)
		var eye: Vector3 = rig.camera.get_camera_transform().origin
		lowest = minf(lowest, eye.y - float(ridge.call(eye.x, eye.z, 0.0)))
	check(want > 0.1 and steps[0] > 0.0 and steps[0] < want * 0.3 and steps[5] < want and steps[39] == want and rig.keep_snaps == 0,
		"A ridge turned into the line swings the camera up over frames (asked %.3f; after 1 frame %.3f, after 6 %.3f, after 40 %.3f)" % [want, steps[0], steps[5], steps[39]])
	check(lowest > 0.0, "On its way up the eye is over the ground (%.2f at the least)" % lowest)
	check(is_equal_approx(rig.pitch, EASED_PITCH) and is_equal_approx(rig.camera.size, 29.12), "The angle and the zoom the player set are left as set")
	# Given back slowly.
	rig.yaw = PI
	rig.update_camera()
	rig.keep_ease(1.0 / 60.0)
	check(rig.keep_lift < want and rig.keep_lift > want - 0.03, "Turned away again the lift is given back slowly (%.3f of %.3f after a frame)" % [rig.keep_lift, want])
	# A cut takes it at once.
	rig.settle_keep()
	rig.yaw = 0.0
	rig.settle_keep()
	check(rig.keep_lift == want, "A cut takes what the land asks at once (%.3f of %.3f)" % [rig.keep_lift, want])
	# The eye on its way is not let into the land: a slope that would hold it under takes it at once.
	var bank: Callable = func(_x: float, z: float, _feet: float) -> float: return maxf(0.0, z - 6.0) * 1.2
	rig.land = bank
	rig.yaw = PI
	rig.settle_keep()
	rig.yaw = 0.0
	rig.update_camera()
	var eye_now: Vector3 = rig.camera.get_camera_transform().origin
	check(rig.keep_snaps > 0 and rig.keep_lift == rig._keep_want.x and eye_now.y > float(bank.call(eye_now.x, eye_now.z, 0.0)),
		"Turned into a slope that would hold the eye under the ground, the camera is over it at once (%d times; the eye %.2f over)" % [
			rig.keep_snaps, eye_now.y - float(bank.call(eye_now.x, eye_now.z, 0.0))])
	# Whether the rig keeps the line to a body itself (the land's cut is for when it does not).
	rig.land = ridge
	rig.yaw = 0.0
	rig.settle_keep()
	var feet := Vector3.ZERO
	check(rig.keeps(feet) and not rig.keeps(feet + Vector3(5.0, 0.0, 0.0)), "The rig keeps the line to the body it looks at, and to no body 5 off it")
	rig.yaw = PI
	rig.settle_keep()
	rig.yaw = 0.0
	rig.update_camera()
	check(not rig.keeps(feet), "With the lift still on its way it does not keep it yet")
	rig.land = func(_x: float, _z: float, _feet: float) -> float: return 6.0
	rig.settle_keep()
	check(not rig.keeps(feet), "nor a body under the land")
	rig.land = Callable()
	rig.update_camera()
	check(not rig.keeps(feet), "nor with no land to read")
	root.remove_child(rig)
	rig.free()

## Every mesh drawn under `node`, into `meshes`: [the node, the mesh's own box, the mesh's place in the node's frame, the mesh].
## A batch of rock marked as land (SightLand: a side's border rocks, BarrierBatch) by each of its pieces, as the rig asks them.
func gather(node: Node) -> void:
	var mesh: MeshInstance3D = node as MeshInstance3D
	if mesh != null and mesh.mesh != null and mesh.is_visible_in_tree():
		meshes.append([mesh, mesh.mesh.get_aabb().grow(0.01), Transform3D.IDENTITY, mesh.mesh])
	var batch: MultiMeshInstance3D = node as MultiMeshInstance3D
	if batch != null and batch.is_in_group(SightLand.GROUP) and batch.is_visible_in_tree():
		for part: Array in SightLand.parts_of(batch):
			meshes.append([batch, (part[0] as Mesh).get_aabb().grow(0.01), part[1], part[0]])
	for child: Node in node.get_children():
		gather(child)

## The meshes the line from `from` to `to` crosses, by their own triangles: {the node: how far from `from`, the nearest of its pieces}.
func crossed(from: Vector3, to: Vector3) -> Dictionary:
	var found: Dictionary = {}
	for entry: Array in meshes:
		# A room the sweep's window let go of frees its meshes: asked of the Variant before a typed hold of a freed one errs.
		if not is_instance_valid(entry[0]):
			continue
		var node: GeometryInstance3D = entry[0]
		if not node.is_inside_tree() or not node.is_visible_in_tree():
			continue
		var world: Transform3D = node.global_transform * (entry[2] as Transform3D)
		var into: Transform3D = world.affine_inverse()
		var a: Vector3 = into * from
		var b: Vector3 = into * to
		if not (entry[1] as AABB).intersects_segment(a, b):
			continue
		var mesh: Mesh = entry[3]
		var key: int = mesh.get_instance_id()
		if not triangles.has(key):
			triangles[key] = mesh.generate_triangle_mesh() if mesh.get_surface_count() > 0 else null
		if triangles[key] == null:
			continue
		var hit: Dictionary = (triangles[key] as TriangleMesh).intersect_segment(a, b)
		if not hit.is_empty():
			var far: float = from.distance_to(world * Vector3(hit["position"]))
			found[node] = minf(far, float(found.get(node, INF)))
	return found

## What kind of thing a mesh in the line is: "rock" (marked: the rig keeps the line clear of it), "built" (fades), or
## "unknown" (neither: a failure).
func kind_of(mesh: GeometryInstance3D) -> String:
	if mesh.is_in_group(SightLand.GROUP):
		return "rock"
	if fades_with_side(mesh):
		return "built"
	var path: String = str(mesh.get_path())
	if unnamed.search(str(mesh.name)) != null:
		return "built"
	for part: String in BUILT:
		if path.contains(part):
			return "built"
	return "unknown"

## Whether `mesh` fades with a side of the room it stands in, whatever its name: a piece of the side's wall group or one that follows it
## (Chamber.wall_meshes(), Chamber.fade_with_side(): a way's leaf, cover and frame, WayObject; a side's bands).
func fades_with_side(mesh: GeometryInstance3D) -> bool:
	var node: Node = mesh.get_parent()
	while node != null and not node is Chamber:
		node = node.get_parent()
	var room := node as Chamber
	if room == null:
		return false
	for side: int in room.side_followers:
		if (room.side_followers[side] as Array).has(mesh):
			return true
	for group: Node3D in room.wall_groups:
		if Chamber.wall_meshes(group).has(mesh):
			return true
	return false

## The rock and the unknown meshes the line from `eye` to `body` crosses from NEAR_BODY off the body on, those over the
## body's own head left out (a lid): {"rock": how many, "unknown": how many, "built": how many, "names": what}.
## `low`: for the low camera, which clears a side's rock pieces (a BarrierBatch) from sight rather than moving for them
## (ThirdPersonCamera): counted as built.
func line_meshes(eye: Vector3, body: Vector3, tally: Dictionary, low: bool = false) -> Dictionary:
	var result: Dictionary = {"rock": 0, "unknown": 0, "built": 0, "names": PackedStringArray()}
	var from: Vector3 = body.lerp(eye, NEAR_BODY / eye.distance_to(body))
	var lids: Dictionary = crossed(body, body + Vector3.UP * (eye.distance_to(body) + 1.0))
	var found: Dictionary = crossed(from, eye)
	var listed := PackedStringArray()
	for mesh: GeometryInstance3D in found:
		var kind: String = kind_of(mesh)
		if kind == "rock" and (lids.has(mesh) or (low and mesh is MultiMeshInstance3D)):
			kind = "built"
		result[kind] = int(result[kind]) + 1
		var parts: PackedStringArray = str(mesh.get_path()).split("/")
		var name: String = "%s %s, %.1f from the body" % [kind, "/".join(parts.slice(maxi(0, parts.size() - 3))), float(found[mesh])]
		if kind != "built":
			listed.append(name)
		var short: String = "%s %s" % [kind, str(mesh.name)]
		tally[short] = int(tally.get(short, 0)) + 1
	# (A PackedStringArray read out of a Dictionary is a copy: appending to `result["names"]` named nothing.)
	result["names"] = listed
	return result

## The most of the land's cut along the line of sight any material of the land is drawn with (0 to 1); -1 with none.
func land_cut() -> float:
	var most: float = -1.0
	for material: ShaderMaterial in app.world_terrain.materials:
		most = maxf(most, float(material.get_shader_parameter("cutaway")))
	return most

## Turns the camera all the way round at `id` at three angles and two zooms and holds every pose.
func sweep(id: String, rig: OrbitRig) -> void:
	app.navigator.confirm_room(id, true)
	for i: int in range(120):
		await process_frame
	# The land outside the rooms answers too (the walker's, made as a walk makes it).
	app.walker.land_height()
	meshes.clear()
	gather(app)
	var zoom: float = rig.camera.size
	var reads: int = rig.keep_reads
	var began: int = rig.keep_usec
	var read_grounds: int = grounds
	var centre_grounds: int = 0
	var inside: int = 0
	var hidden: int = 0
	var poses: int = 0
	var worst_under: float = 0.0
	var worst_line: float = 0.0
	var turned: int = 0
	var unread: int = 0
	var rocked: int = 0
	var unknown: int = 0
	var lifted: int = 0
	var moved_in: int = 0
	var unkept: int = 0
	var cleared: int = 0
	var tally: Dictionary = {}
	var named: PackedStringArray = []
	line_points = 0
	line_unread = 0
	for wide: float in [1.0, 2.0]:
		for pitch: float in PITCHES:
			for step: int in range(YAWS):
				rig.yaw = TAU * float(step) / float(YAWS)
				rig.pitch = pitch
				# The lowest tilt is swept as third person (its own rules), the others as the high view.
				rig.third = pitch == PITCHES[0]
				rig.camera.size = zoom * wide
				# One frame, for the explorer's pace to take the zoom set (pace_zoom()). Then the pose as its own land
				# asks, with no easing and nothing left of the pose before (settle_keep()).
				await process_frame
				rig.settle_keep()
				poses += 1
				# What the same reading costs with the line alone (OrbitRig.kept(beside = false)): the measure of FIX.357.
				var asked: Array = rig.keep_asked()
				if rig.land.is_valid() and not asked.is_empty():
					var counted: int = grounds
					var looked: Vector3 = asked[0]
					OrbitRig.kept(looked, looked.y - rig.follow_offset().y, rig.yaw, rig.pitch, float(asked[1]), rig.room_scale,
						Vector2(rig.camera.h_offset, rig.camera.v_offset), rig.land, Callable(), false,
						OrbitRig.keep_nearest_for(rig.third, float(asked[1]), rig.room_scale), rig.third)
					centre_grounds += grounds - counted
					grounds = counted
				# The eye as drawn: the camera's h_offset moves it sideways off the node.
				var eye: Vector3 = rig.camera.get_camera_transform().origin
				var body: Vector3 = app.contexts.body.actor.global_position + rig.follow_offset()
				feet_y = app.contexts.body.actor.global_position.y
				var under: float = ground_at(eye)
				# No drawn ground under the eye says nothing of the pose: counted, and none is allowed.
				if is_nan(under):
					unread += 1
				var over: float = INF if is_nan(under) else eye.y - under
				var line: float = line_clearance(eye, body)
				var low: bool = rig.third
				var solid: Dictionary = line_meshes(eye, body, tally, low)
				# Where the land still stands in third person's line, the land's cut clears it (the rig does not keep the
				# line: the cut is on).
				var cut_on: bool = low and not rig.keeps(app.contexts.body.actor.global_position)
				if cut_on and (over < OVER or line < 0.0 or int(solid["rock"]) > 0):
					cleared += 1
				else:
					if over < OVER:
						inside += 1
						worst_under = minf(worst_under, over)
					if line < 0.0:
						hidden += 1
						worst_line = minf(worst_line, line)
					if int(solid["rock"]) > 0:
						rocked += 1
				if int(solid["unknown"]) > 0:
					unknown += 1
				if (int(solid["rock"]) > 0 or int(solid["unknown"]) > 0) and named.size() < 6:
					named.append("x%d pitch %.2f yaw %d/%d: %s" % [int(wide), pitch, step, YAWS, "; ".join(solid["names"] as PackedStringArray)])
				if not rig.keeps(app.contexts.body.actor.global_position) and not cut_on:
					unkept += 1
				if rig.keep_lift > 0.0:
					lifted += 1
				if rig.keep_share < 1.0:
					moved_in += 1
				if not is_equal_approx(rig.pitch, pitch):
					turned += 1
				if probe:
					print("  %s zoom %.0f pitch %.2f yaw %.2f: eye over ground %.2f, line's least %.2f, %.1f from the body, lift %.3f share %.2f, rock %d unknown %d built %d" % [
						id, zoom * wide, pitch, rig.yaw, over, line, eye.distance_to(body), rig.keep_lift, rig.keep_share, solid["rock"], solid["unknown"], solid["built"]])
	rig.camera.size = zoom
	rig.third = false
	var name: String = str((app.catalogue.rooms[id] as Dictionary).get("name", ""))
	var each: int = (rig.keep_usec - began) / maxi(1, rig.keep_reads - reads)
	var per_reading: float = float(grounds - read_grounds) / maxf(1.0, float(rig.keep_reads - reads))
	var centre_only: float = float(centre_grounds) / maxf(1.0, float(poses))
	print("  %s: %d readings of the land, %d microseconds and %.1f ground reads each (%.1f with the line alone, %.2fx); lifted in %d poses, moved in in %d; %d meshes drawn" % [
		id, rig.keep_reads - reads, each, per_reading, centre_only, per_reading / maxf(1.0, centre_only), lifted, moved_in, meshes.size()])
	print("  %s %s: %d poses, the camera in the land in %d (worst %.2f), the line to the body through the land in %d (worst %.2f), through rock in %d, through a mesh of no known kind in %d" % [
		id, name, poses, inside, worst_under, hidden, worst_line, rocked, unknown])
	print("  %s: meshes the lines crossed (poses): %s" % [id, tally])
	for line: String in named:
		print("    %s %s" % [id, line])
	print("  %s: no drawn ground under the eye in %d poses, under %d of the lines' %d points" % [id, unread, line_unread, line_points])
	check(unread == 0 and line_unread == 0 and line_points > poses,
		"At %s every pose's eye and every point of its line has drawn ground under it to be held against (%d eyes and %d of %d points have none)" % [
			id, unread, line_unread, line_points])
	check(inside == 0, "At %s (%s) the camera stands over the drawn ground in every pose (%d of %d in the land, worst %.2f)" % [
		id, name, inside, poses, worst_under])
	check(hidden == 0, "At %s (%s) the line from the camera to the body is clear of the land in every pose (%d of %d through it, worst %.2f)" % [
		id, name, hidden, poses, worst_line])
	check(rocked == 0, "At %s (%s) the line from the camera to the body crosses no mesh of the rock that stands as land (%d of %d poses)" % [id, name, rocked, poses])
	check(unknown == 0, "At %s (%s) every mesh in the line is rock the rig knows or a built thing that fades (%d of %d poses cross another)" % [id, name, unknown, poses])
	check(turned == 0, "At %s the angle the user set is left as set (%d changed)" % [id, turned])
	print("At %s %d of %d third-person poses leave the land in the line to its cut" % [id, cleared, poses])
	# The land's own cut along the line of sight (world_terrain.gdshader) is the last resort: in every pose the camera
	# keeps the line itself, so the cut is asked for nothing and takes none of the land (its wedges onto the
	# background, 2026-10-08), and with the camera at rest its strength is 0 on every material of the land.
	var closed: bool = await await_until(func() -> bool: return land_cut() == 0.0, 10.0, "the land's cut to close at %s" % id)
	check(unkept == 0 and closed, "At %s the camera keeps the line to the body itself in every pose (%d of %d not), and the land's cut along it is off (strength %.2f)" % [
		id, unkept, poses, land_cut()])
	swept_grounds += grounds - read_grounds
	swept_readings += rig.keep_reads - reads
	swept_centre += centre_grounds
	swept_poses += poses
	timing_check(each <= READING_USEC, "At %s a reading of the land takes %d microseconds on average (%d at the most)" % [id, each, READING_USEC])

func run() -> void:
	probe = "--probe" in OS.get_cmdline_user_args()
	made_up()
	eased()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	for id: String in ROOMS:
		if not app.catalogue.rooms.has(id):
			skip("the map has no room %s of The Redhorn Pass" % id)
			return
	var rig: OrbitRig = app.rig
	if "--before" in OS.get_cmdline_user_args():
		rig.land = Callable()
	if "--no-rock" in OS.get_cmdline_user_args():
		rig.rock = Callable()
	if rig.land.is_valid():
		var read_land: Callable = rig.land
		rig.land = func(x: float, z: float, feet: float) -> float:
			grounds += 1
			return float(read_land.call(x, z, feet))
	for id: String in ROOMS:
		await sweep(id, rig)
	# The poses of the pictures of 2026-10-08 at 15261.
	app.navigator.confirm_room("15261", true)
	for i: int in range(120):
		await process_frame
	app.walker.land_height()
	meshes.clear()
	gather(app)
	for picture: Array in PICTURES:
		rig.yaw = float(picture[0])
		rig.pitch = float(picture[1])
		rig.camera.size = float(picture[2])
		await process_frame
		rig.settle_keep()
		var eye: Vector3 = rig.camera.get_camera_transform().origin
		var body: Vector3 = app.contexts.body.actor.global_position + rig.follow_offset()
		feet_y = app.contexts.body.actor.global_position.y
		var line: float = line_clearance(eye, body)
		var solid: Dictionary = line_meshes(eye, body, {})
		check(line >= 0.0 and int(solid["rock"]) == 0 and int(solid["unknown"]) == 0 and eye.y - ground_at(eye) >= OVER,
			"At 15261 in the picture's pose (%s) the body is seen: the line %.2f over the land, through %d rock meshes, the eye %.2f over the ground (lift %.3f, share %.2f, %.1f from the body) %s" % [
				picture[3], line, solid["rock"], eye.y - ground_at(eye), rig.keep_lift, rig.keep_share, eye.distance_to(body), solid["names"]])
	rig.camera.size = 21.0
	var more: int = 0
	for id: String in MORE:
		if app.catalogue.rooms.has(id):
			more += 1
			await sweep(id, rig)
	reads_held()
	# The last resort: panned off the body the camera keeps another line, and the land's cut to the body comes on;
	# following again it goes.
	var before_pan: Vector3 = rig.focus
	rig.fold_look()
	rig.follow_enabled = false
	rig.focus += Vector3(12.0, 0.0, 0.0)
	rig.update_camera()
	var opened: bool = await await_until(func() -> bool: return land_cut() == 1.0, 10.0, "the land's cut to open, panned off the body")
	check(opened and not rig.keeps(app.contexts.body.actor.global_position), "Panned 12 off the body the land's cut along the line to it is on (strength %.2f)" % land_cut())
	rig.focus = before_pan
	rig.resume_follow()
	rig.settle_keep()
	var shut: bool = await await_until(func() -> bool: return land_cut() == 0.0, 10.0, "the land's cut to close, following again")
	check(shut, "Following the body again it is off (strength %.2f)" % land_cut())
	check(more >= 8, "The sweep took in %d more mountain rooms of the pass, the Grey Mountains and the Misty block" % more)
	# The camera only looks at the land: the walker's own (Walker.land, what a walk stands on and the click reads) is
	# the one its last walk worked out, not each frame's (red on bd9f6e76 as local_spaces_smoke's picks at 117063).
	var held: LandHeight = app.walker.land
	var reads: int = rig.keep_reads
	rig.yaw += 0.3
	for i: int in range(3):
		await process_frame
	rig.update_camera()
	check(rig.keep_reads > reads and is_same(app.walker.land, held), "The camera's reading of the land leaves the walker's land as it was (%d readings)" % (rig.keep_reads - reads))
	# The click reads the land as it is drawn now, not the walker's (FIX.92): with the walker's land taken away, as
	# before the first walk, a ray onto the land between the rooms meets it where it meets the land as drawn. It read
	# Walker.ground_field() and so no land at all there (and a stale one after the land was drawn anew).
	var screen: Vector2 = app.get_viewport().get_visible_rect().size
	var on_land: int = 0
	var same: int = 0
	for u: int in range(1, 12):
		for v: int in range(1, 8):
			var point := Vector2(screen.x * u / 12.0, screen.y * v / 8.0)
			var ray_origin: Vector3 = rig.camera.project_ray_origin(point)
			var ray: Vector3 = rig.camera.project_ray_normal(point)
			app.walker.land = app.walker.land_now()
			var drawn: Dictionary = app.room_menu.ground_hit(ray_origin, ray)
			if drawn.is_empty() or not str(drawn["room"]).is_empty():
				continue
			on_land += 1
			app.walker.land = null
			var without: Dictionary = app.room_menu.ground_hit(ray_origin, ray)
			if not without.is_empty() and (without["point"] as Vector3).distance_to(drawn["point"]) < 0.05:
				same += 1
	app.walker.land = held
	check(on_land > 0 and same == on_land,
		"A click onto the land reads the land as drawn, not the walker's: %d of %d points the same without it" % [same, on_land])
	if app.catalogue.rooms.has(STREET):
		app.navigator.confirm_room(STREET, true)
		for i: int in range(120):
			await process_frame
		var moved: int = 0
		for pitch: float in PITCHES:
			for step: int in range(YAWS):
				rig.yaw = TAU * float(step) / float(YAWS)
				rig.pitch = pitch
				await process_frame
				rig.settle_keep()
				if rig._keep_want != Vector2(0.0, 1.0):
					moved += 1
					if probe:
						print("  %s pitch %.2f yaw %.2f: asked %s" % [STREET, pitch, rig.yaw, rig._keep_want])
		check(moved == 0, "In Guild Street (%s) the camera is where the angle and the zoom put it in every pose (%d lifted or moved in)" % [STREET, moved])
	end_test(1 if failed else 0)
