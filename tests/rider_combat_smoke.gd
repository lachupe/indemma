# tier: fast
extends "res://tests/test_support.gd"

# Riders in a fight (TODO 8.12, 2026-10-01): a fighting rider's mount goes to the fight and stands quartering,
# the one fought on the weapon's side at the saddle's reach, the rider turned in the saddle to it; whoever
# fights a rider stands at reach of the rider, not inside the mount. From the saddle the rider swings, leans,
# is hit, reels, dodges and parries with its hips where the saddle is; its step into a blow is the mount's
# surge and a blow taken moves mount and rider together and back. The blow still lands at impact_seconds and
# bunched blows keep their order. Two riders fight saddle to saddle, and round the player in the saddle the
# attackers stand in view at reach, clear of the player's mount.
#
#   ./run.sh --headless --script tests/rider_combat_smoke.gd

## How far the rider's hips may leave their place over the saddle, in metres, through anything it does.
const SEAT_TOLERANCE: float = 0.08
## How near the shoulders of the one fought the weapon hand comes at contact: a blade's length.
const HAND_REACH: float = 0.9
## How far off the one fought the rider's shoulders may look, in radians.
const FACING_TOLERANCE: float = 0.5
## How far from EntityView.MOUNT_BEARING the one fought may stand off the mount's heading, in radians.
const BEARING_TOLERANCE: float = 0.3
## Half a horse's width and half a person's: the nearest anyone on foot may stand to the line of a mount's body.
const FLANK: float = 0.55
const BONES: PackedStringArray = ["Hips", "RightHand", "LeftUpperArm", "RightUpperArm", "LeftFoot", "Head"]

var failed: bool = false
var link: MumeLink
var chars: RoomChars
var feed: CombatFeed
var vitals: CharVitals
var occupants: RoomOccupants
var director: CombatDirector
var actor: EntityView
## The watched rider's bones as last posed, in the world, and where its mount's saddle was then.
var posed: Dictionary = {}
var watched: EntityView

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	await pair_checks()
	await two_rider_checks()
	await player_checks()
	print("rider combat smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func stage(player_at: Vector3) -> void:
	link = MumeLink.new()
	chars = RoomChars.new()
	chars.listen(link)
	feed = CombatFeed.new()
	feed.listen(link)
	vitals = CharVitals.new()
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	actor = EntityView.new()
	root.add_child(actor)
	actor.configure_creature({"model": "res://assets/creatures/meshy/players/Man_Warrior_Male_Fists_Meshy.glb", "height": 1.7}, "")
	actor.snap(player_at)
	director = CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(player_at, Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))

func strike() -> void:
	director.queue_free()
	actor.queue_free()
	occupants.queue_free()
	feed.free()
	vitals.free()
	chars.free()
	link.free()
	watched = null
	await process_frame
	await process_frame

## Until the figures have their bodies and nobody walks or turns.
func settled(most: float = 6.0) -> void:
	var waited: float = 0.0
	await create_timer(0.3).timeout
	while waited < most:
		var busy: bool = false
		for id: int in occupants.views:
			var view: EntityView = occupants.views[id]
			busy = busy or view.moving() or (view.turning != null and view.turning.is_running())
		if not busy:
			break
		await create_timer(0.1).timeout
		waited += 0.1
	await create_timer(0.5).timeout

func watch(rider: EntityView) -> void:
	watched = rider
	posed.clear()
	if not rider.skeleton.skeleton_updated.is_connected(on_posed):
		rider.skeleton.skeleton_updated.connect(on_posed)

func on_posed() -> void:
	if watched == null or not is_instance_valid(watched) or watched.skeleton == null:
		return
	var skeleton: Skeleton3D = watched.skeleton
	for bone: String in BONES:
		var index: int = skeleton.find_bone(bone)
		if index >= 0:
			posed[bone] = skeleton.global_transform * skeleton.get_bone_global_pose(index).origin
	if watched.saddle.mount != null:
		posed["saddle"] = watched.saddle.mount.saddle.saddle_point()

static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

## The bearing of `point` from the figure's heading, in radians: negative to its right.
static func bearing(view: EntityView, from: Vector3, point: Vector3) -> float:
	var to: Vector3 = point - from
	return wrapf(atan2(to.x, to.z) - view.global_rotation.y, -PI, PI)

## How far `point` stands off the line of the mount's body, flat.
static func off_flank(mount: EntityView, point: Vector3) -> float:
	var local: Vector3 = mount.global_transform.affine_inverse() * point
	# Beyond the head or the tail the distance is to the end of the body, about 1.4 ahead and 0.9 behind on a horse.
	var along: float = maxf(0.0, maxf(local.z - 1.45, -0.95 - local.z))
	return Vector2(local.x, along).length()

## Whether the player sees someone standing at `point` (the world's): ahead of them within the map view's limit
## (RoomOccupants.MAP_LIMIT), not behind. RoomOccupants.seen() also keeps the crowd's places a keeper's distance
## off, which a fighter at arm's reach is not.
func in_view(point: Vector3) -> bool:
	var towards: Vector3 = occupants.to_local(point) - occupants.viewer
	towards.y = 0.0
	return towards.angle_to(occupants.viewer_facing) <= RoomOccupants.MAP_LIMIT and towards.dot(occupants.viewer_facing) > 0.5

## Which way the rider's shoulders look, flat, as last posed.
func shoulders() -> Vector3:
	var across: Vector3 = Vector3(posed["LeftUpperArm"]) - Vector3(posed["RightUpperArm"])
	return Vector3(-across.z, 0.0, across.x).normalized()

func blow(attacker: String, target: String, outcome: String, severity: String = "", verb: String = "slash") -> void:
	link.receive('MMapper.Combat.Event {"kind":"blow","outcome":"%s","actor":"%s","target":"%s","verb":"%s","part":"body","severity":"%s"}'
		% [outcome, attacker, target, verb, severity])

## Samples the watched rider for `seconds`: the furthest its hips leave `seat` (their place from the saddle),
## what it and `other` play, and the extremes asked for.
func sample(seconds: float, seat: Vector3, others: Array[EntityView] = []) -> Dictionary:
	var seen: Dictionary = {"hips": 0.0, "acts": {}, "mount_acts": {}, "bend": Vector2.ZERO,
		"recoil": Vector2.ZERO, "foot": 0.0, "other_acts": {}}
	var mount: EntityView = watched.saddle.mount
	var began: int = Time.get_ticks_msec()
	var foot: Vector3 = watched.global_transform.affine_inverse() * Vector3(posed.get("LeftFoot", Vector3.ZERO))
	while Time.get_ticks_msec() - began < int(seconds * 1000.0):
		await process_frame
		seen["hips"] = maxf(float(seen["hips"]), (Vector3(posed["Hips"]) - Vector3(posed["saddle"]) - seat).length())
		seen["foot"] = maxf(float(seen["foot"]), (watched.global_transform.affine_inverse() * Vector3(posed["LeftFoot"]) - foot).length())
		if not watched.actions.acting.is_empty():
			seen["acts"][watched.actions.acting] = true
		if mount != null and not mount.actions.acting.is_empty():
			seen["mount_acts"][mount.actions.acting] = true
		for other: EntityView in others:
			if not other.actions.acting.is_empty():
				seen["other_acts"][other.actions.acting] = true
		if watched.saddle.lock != null and (watched.saddle.lock.bend as Vector2).length() > (seen["bend"] as Vector2).length():
			seen["bend"] = watched.saddle.lock.bend
		if mount != null:
			if mount.moves.recoil_by.length() > (seen["recoil"] as Vector2).length():
				seen["recoil"] = mount.moves.recoil_by
	return seen

# -- A rider and one on foot -------------------------------------------------------------

func pair_checks() -> void:
	stage(Vector3(0, 0, 6))
	chars.apply_set([{"id": 1, "name": "a trained horse", "type": "npc", "position": "standing"},
		{"id": 2, "name": "a soldier", "type": "npc", "position": "riding", "riding": 1, "weapon": "a longsword"},
		{"id": 3, "name": "an orc", "type": "npc", "position": "standing", "weapon": "a scimitar"},
		{"id": 4, "name": "a scholar", "type": "npc", "position": "standing"}])
	await settled()
	var horse: EntityView = occupants.views[1]
	var rider: EntityView = occupants.views[2]
	var orc: EntityView = occupants.views[3]
	check(rider.saddle.mount == horse and rider.saddle.riding_fights(), "the soldier sits the horse, its legs held in the saddle")
	var home: Vector3 = horse.position
	watch(rider)
	await create_timer(0.3).timeout
	var seat: Vector3 = Vector3(posed["Hips"]) - Vector3(posed["saddle"])
	link.receive('Room.Chars.Update {"id":2,"fighting":3}')
	link.receive('Room.Chars.Update {"id":3,"fighting":2}')
	check(occupants.has_place(1) and not occupants.has_place(2), "the mount still has the place, not the rider")
	check(horse.moving() or flat(horse.position).distance_to(flat(home)) > 0.3, "a fighting rider's mount goes to the fight")
	var drift: float = 0.0
	while horse.moving() or orc.moving():
		await process_frame
		drift = maxf(drift, (Vector3(posed["Hips"]) - Vector3(posed["saddle"]) - seat).length())
	check(drift < SEAT_TOLERANCE, "the rider stays in the saddle on the way (%.3f)" % drift)
	await settled()

	# The stance: the orc at the saddle's reach, on the weapon's side, clear of the mount; each turned to the other.
	var apart: float = flat(rider.global_position).distance_to(flat(orc.global_position))
	var side: float = bearing(horse, rider.global_position, orc.global_position)
	print("rider stance: saddle to foe %.2f, bearing %.2f rad, off the flank %.2f, aim %.2f" % [apart, side,
		off_flank(horse, orc.global_position), rider.saddle.lock.aim])
	check(absf(apart - EntityView.SADDLE_REACH) < 0.15, "the mount stands with its saddle at reach of the one fought: %.2f" % apart)
	check(absf(side + EntityView.MOUNT_BEARING) < BEARING_TOLERANCE, "the one fought is on the weapon's side of the mount: %.2f" % side)
	check(off_flank(horse, orc.global_position) > FLANK, "and not inside the mount: %.2f off its body" % off_flank(horse, orc.global_position))
	var to_orc: Vector3 = (orc.global_position - rider.global_position)
	to_orc.y = 0.0
	var facing: float = shoulders().angle_to(to_orc.normalized())
	check(facing < FACING_TOLERANCE, "the rider is turned in the saddle to the one it fights: %.2f rad off" % facing)
	var orc_looks: float = absf(bearing(orc, orc.global_position, rider.global_position))
	check(orc_looks < 0.2, "the one on foot faces the rider, not the mount's middle: %.2f" % orc_looks)
	check((Vector3(posed["Hips"]) - Vector3(posed["saddle"]) - seat).length() < SEAT_TOLERANCE, "turned, the rider's hips are where the saddle is")
	check(in_view(orc.global_position) and in_view(rider.global_position), "both in the player's view")

	# Through a relayout and a newcomer the mount keeps its place and its heading.
	var stood: Vector3 = horse.position
	var heading: float = horse.rotation.y
	occupants.relayout(true)
	link.receive('Room.Chars.Add {"id":5,"name":"a farmer","type":"npc","position":"standing"}')
	await settled()
	check(horse.position.distance_to(stood) < 0.05 and absf(wrapf(horse.rotation.y - heading, -PI, PI)) < 0.05,
		"a relayout and a newcomer leave the fighting mount where it stands (%.2f, %.2f)" % [horse.position.distance_to(stood),
			wrapf(horse.rotation.y - heading, -PI, PI)])

	# The rider's attack: from the saddle, leaning into it, the mount surging, the hand at the one fought at contact.
	rider.actions.brace(0.55, "hit")
	var lands: float = rider.actions.impact_seconds("attack_slash")
	var started: int = Time.get_ticks_msec()
	blow("a soldier", "an orc", "hit", "hard")
	check(rider.actions.swinging(), "the rider swings from the saddle (%s)" % rider.actions.acting)
	check(absf(rider.actions.impact_in() - lands) < 0.03, "its blow lands at impact_seconds: %.3f against %.3f" % [rider.actions.impact_in(), lands])
	var hand_at_contact: float = INF
	var hand_height: float = INF
	var hips_off: float = 0.0
	var surge: float = 0.0
	var lean: float = 0.0
	var answered: float = -1.0
	var rider_at: Vector3 = rider.global_position
	var carried: float = 0.0
	while rider.actions.swinging():
		await process_frame
		var now: float = float(Time.get_ticks_msec() - started) / 1000.0
		hips_off = maxf(hips_off, (Vector3(posed["Hips"]) - Vector3(posed["saddle"]) - seat).length())
		surge = maxf(surge, horse.moves.nudge_z)
		carried = maxf(carried, flat(rider.global_position).distance_to(flat(rider_at)))
		lean = maxf(lean, rider.saddle.lock.bend.y)
		if absf(now - lands) < 0.05:
			hand_at_contact = minf(hand_at_contact, Vector3(posed["RightHand"]).distance_to(orc.global_position
				+ Vector3.UP * orc.figure_height() * EntityView.SHOULDER_HEIGHT))
			hand_height = minf(hand_height, Vector3(posed["RightHand"]).y)
		if answered < 0.0 and not orc.actions.acting.is_empty():
			answered = now
	print("rider attack: hips %.3f off, surge %.2f (rider carried %.2f), lean %.2f rad, hand %.2f from the foe's shoulders at contact, answered at %.2f (lands %.2f)"
		% [hips_off, surge, carried, lean, hand_at_contact, answered, lands])
	check(hips_off < SEAT_TOLERANCE, "through the swing the rider's hips stay on the saddle: %.3f" % hips_off)
	check(lean > 0.05, "the rider leans into the blow from the saddle: %.2f rad" % lean)
	check(surge > 0.03 and carried > 0.03, "the step into the blow is the mount's surge, the rider on it: %.2f, %.2f" % [surge, carried])
	check(hand_at_contact < HAND_REACH, "the weapon hand is within a blade of the other's shoulders at contact: %.2f" % hand_at_contact)
	check(hand_height < orc.figure_height() + 0.1, "stooped to one on foot, the hand no higher than their head: %.2f against %.2f"
		% [hand_height, orc.figure_height()])
	# The stoop is the rider's chest over the foe's shoulders (BodySaddle.stoop()): a soldier on a horse has its chest
	# 1.45 over the floor against an orc's shoulders at 1.24, so about 0.17 rad of trunk; the blade reaches regardless
	# (HAND_REACH above). The threshold was 0.2 before the body heights were reworked (TODO A.18).
	check(rider.saddle.stoop() > 0.15, "the rider stoops to one on foot: %.2f rad" % rider.saddle.stoop())
	check(answered >= lands - 0.03 and answered < lands + 0.2, "the one struck answers at the contact: %.2f against %.2f" % [answered, lands])
	check(absf(rider.model.position.x) < 0.001 and absf(rider.model.position.z - rider.model_z) < 0.001,
		"the rider's own body is not slid along the saddle")
	await create_timer(1.2).timeout
	check(horse.moves.nudge_z < 0.01 and flat(rider.global_position).distance_to(flat(rider_at)) < 0.03, "and the mount is back where it stood")

	# A hard hit on the rider: mount and rider give ground together and come back; the mount shies.
	var mount_at: Vector3 = horse.model.global_position
	rider_at = rider.global_position
	var away: Vector3 = (rider.global_position - orc.global_position)
	away.y = 0.0
	away = away.normalized()
	blow("an orc", "a soldier", "hit", "extremely hard")
	var furthest_mount: float = 0.0
	var furthest_rider: float = 0.0
	var seen: Dictionary = {"hips": 0.0, "acts": {}, "mount_acts": {}, "bend": Vector2.ZERO}
	started = Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 1400:
		await process_frame
		var mount_moved: Vector3 = horse.model.global_position - mount_at
		var rider_moved: Vector3 = rider.global_position - rider_at
		if not horse.moves.recoil_by.is_zero_approx():
			furthest_mount = maxf(furthest_mount, mount_moved.dot(away))
			furthest_rider = maxf(furthest_rider, Vector3(rider_moved.x, 0.0, rider_moved.z).dot(away))
		seen["hips"] = maxf(float(seen["hips"]), (Vector3(posed["Hips"]) - Vector3(posed["saddle"]) - seat).length())
		if not rider.actions.acting.is_empty():
			seen["acts"][rider.actions.acting] = true
		if not horse.actions.acting.is_empty():
			seen["mount_acts"][horse.actions.acting] = true
		if rider.saddle.lock.bend.length() > (seen["bend"] as Vector2).length():
			seen["bend"] = rider.saddle.lock.bend
	print("rider hit: mount %.3f back, rider %.3f back, hips %.3f off, rider %s, mount %s, thrown %s" % [furthest_mount,
		furthest_rider, seen["hips"], str(seen["acts"].keys()), str(seen["mount_acts"].keys()), str(seen["bend"])])
	check(furthest_mount > 0.05 and furthest_rider > 0.05, "a hard hit moves the mount and its rider back along the blow: %.3f, %.3f"
		% [furthest_mount, furthest_rider])
	check(furthest_mount < EntityView.RECOIL.y * 0.75, "less than it would throw one on foot: %.3f" % furthest_mount)
	check(seen["acts"].has("stagger"), "the rider staggers in the saddle: %s" % str(seen["acts"].keys()))
	check(seen["mount_acts"].has("flinch"), "and the mount shies with its own clip: %s" % str(seen["mount_acts"].keys()))
	check(float(seen["hips"]) < SEAT_TOLERANCE, "the rider's hips stay on the saddle through it: %.3f" % float(seen["hips"]))
	check((seen["bend"] as Vector2).y < -0.05, "thrown back in the saddle, away from the blow: %s" % str(seen["bend"]))
	await create_timer(0.6).timeout
	check((horse.model.global_position - mount_at).length() < 0.02 and flat(rider.global_position).distance_to(flat(rider_at)) < 0.04,
		"and both are back where they stood: %.3f, %.3f" % [(horse.model.global_position - mount_at).length(),
			flat(rider.global_position).distance_to(flat(rider_at))])

	# A reel: the hardest blow, taken in the saddle. The legs are measured against where they are when the blow
	# comes, so the rider and its mount are first let back into the riding pose: on a loaded machine the stagger
	# above was still blending out after the fixed 0.6 s, and the leg's way back counted as its leaving the mount
	# (0.064 against 0.06, once, 2026-10-02).
	await await_until(func() -> bool: return rider.actions.acting.is_empty() and horse.actions.acting.is_empty(), 5.0, "the rider and its mount at rest")
	for i: int in 12:
		await process_frame
	blow("an orc", "a soldier", "hit", "incredibly hard")
	var reel: Dictionary = await sample(1.6, seat)
	print("rider reel: hips %.3f off, foot %.3f, rider %s, mount %s" % [reel["hips"], reel["foot"], str(reel["acts"].keys()),
		str(reel["mount_acts"].keys())])
	check(reel["acts"].has("reel"), "the hardest blow reels the rider: %s" % str(reel["acts"].keys()))
	check(float(reel["hips"]) < SEAT_TOLERANCE, "and it keeps its seat: hips %.3f off" % float(reel["hips"]))
	check(float(reel["foot"]) < 0.06, "its legs on the mount: %.3f" % float(reel["foot"]))
	check(rider.saddle.mount == horse, "still mounted")
	await create_timer(0.8).timeout

	# A parry and a dodge from the saddle.
	blow("an orc", "a soldier", "parry")
	var parry: Dictionary = await sample(1.2, seat)
	check(parry["acts"].has("parry") or parry["acts"].has("block"), "a rider parries from the saddle: %s" % str(parry["acts"].keys()))
	check(float(parry["hips"]) < SEAT_TOLERANCE, "seated: %.3f" % float(parry["hips"]))
	blow("an orc", "a soldier", "dodge")
	var dodge: Dictionary = await sample(1.4, seat)
	check(dodge["acts"].has("dodge"), "a rider dodges from the saddle: %s" % str(dodge["acts"].keys()))
	check(absf((dodge["bend"] as Vector2).x) > 0.1, "leaning aside: %s" % str(dodge["bend"]))
	check(float(dodge["hips"]) < SEAT_TOLERANCE, "seated: %.3f" % float(dodge["hips"]))
	await create_timer(0.5).timeout

	# Blows bunched in one packet play in order: the rider's lands before the orc's begins.
	blow("a soldier", "an orc", "hit")
	blow("an orc", "a soldier", "hit")
	check(rider.actions.swinging() and not orc.actions.swinging(), "of two blows in one packet the first swings first")
	var first_lands: float = rider.actions.impact_in()
	started = Time.get_ticks_msec()
	var second_began: float = -1.0
	while second_began < 0.0 and Time.get_ticks_msec() - started < 3000:
		await process_frame
		if orc.actions.swinging():
			second_began = float(Time.get_ticks_msec() - started) / 1000.0
	check(second_began >= first_lands - 0.03, "and the answer begins once it has landed: %.2f against %.2f" % [second_began, first_lands])
	await create_timer(1.6).timeout

	# The mount itself attacked reacts with its own clip, its rider carried, its stance kept.
	heading = horse.rotation.y
	blow("an orc", "a trained horse", "hit", "hard", "pound")
	var struck: Dictionary = await sample(1.2, seat)
	print("mount hit: mount %s, recoil %s, hips %.3f" % [str(struck["mount_acts"].keys()), str(struck["recoil"]), struck["hips"]])
	check(struck["mount_acts"].has("hit_body") or struck["mount_acts"].has("hit_head"), "a mount struck reacts with its own clip: %s"
		% str(struck["mount_acts"].keys()))
	check(float(struck["hips"]) < SEAT_TOLERANCE, "its rider carried: %.3f" % float(struck["hips"]))
	await settled()
	check(absf(wrapf(horse.rotation.y - heading, -PI, PI)) < 0.05, "and the mount keeps the rider's stance: %.2f"
		% wrapf(horse.rotation.y - heading, -PI, PI))

	# The fight over, the mount goes back and the rider looks ahead again.
	link.receive('Room.Chars.Update {"id":2,"fighting":null}')
	link.receive('Room.Chars.Update {"id":3,"fighting":null}')
	after_the_hold(occupants)
	await settled()
	await create_timer(EntityView.AIM_HOLD + 0.6).timeout
	check(absf(rider.saddle.lock.aim) < 0.02, "the fight over, the rider looks ahead again: %.2f" % rider.saddle.lock.aim)
	check(not occupants._fight_at.has(1), "and the mount has its own place again")
	rider.skeleton.skeleton_updated.disconnect(on_posed)
	await strike()

# -- Two riders ---------------------------------------------------------------------------

func two_rider_checks() -> void:
	stage(Vector3(0, 0, 6))
	chars.apply_set([{"id": 1, "name": "a trained horse", "type": "npc", "position": "standing"},
		{"id": 2, "name": "a soldier", "type": "npc", "position": "riding", "riding": 1, "weapon": "a longsword"},
		{"id": 3, "name": "a hungry warg", "type": "npc", "position": "standing"},
		{"id": 4, "name": "an orc", "type": "npc", "position": "riding", "riding": 3, "weapon": "a scimitar"}])
	await settled()
	var horse: EntityView = occupants.views[1]
	var soldier: EntityView = occupants.views[2]
	var warg: EntityView = occupants.views[3]
	var orc: EntityView = occupants.views[4]
	check(soldier.saddle.mount == horse and orc.saddle.mount == warg, "two riders on their mounts")
	# The combat text first: the hint places them before Room.Chars says who fights.
	blow("a soldier", "an orc", "hit")
	await settled()
	var hinted: float = flat(soldier.global_position).distance_to(flat(orc.global_position))
	check(occupants._fight_at.has(1) and hinted > 1.0 and hinted < 2.0,
		"the text's blow alone brings the rider's mount to the fight: %.2f apart" % hinted)
	link.receive('Room.Chars.Update {"id":2,"fighting":4}')
	link.receive('Room.Chars.Update {"id":4,"fighting":2}')
	await settled()
	var apart: float = flat(soldier.global_position).distance_to(flat(orc.global_position))
	var soldier_side: float = bearing(horse, soldier.global_position, orc.global_position)
	var orc_side: float = bearing(warg, orc.global_position, soldier.global_position)
	print("two riders: saddles %.2f apart, bearings %.2f and %.2f, flanks %.2f and %.2f" % [apart, soldier_side, orc_side,
		off_flank(horse, orc.global_position), off_flank(warg, soldier.global_position)])
	check(absf(apart - EntityView.SADDLES_APART) < 0.2, "two riders fight saddle to saddle at their reach: %.2f" % apart)
	check(absf(soldier_side + EntityView.MOUNT_BEARING) < BEARING_TOLERANCE and absf(orc_side + EntityView.MOUNT_BEARING) < BEARING_TOLERANCE,
		"each with the other on its weapon's side: %.2f, %.2f" % [soldier_side, orc_side])
	check(off_flank(horse, orc.global_position) > 0.8 and off_flank(warg, soldier.global_position) > 0.8,
		"neither saddle over the other's mount: %.2f, %.2f" % [off_flank(horse, orc.global_position), off_flank(warg, soldier.global_position)])
	# A blow between them: only the attacker's mount surges.
	watch(soldier)
	await create_timer(0.3).timeout
	var seat: Vector3 = Vector3(posed["Hips"]) - Vector3(posed["saddle"])
	blow("a soldier", "an orc", "hit", "very hard")
	var seen: Dictionary = await sample(1.5, seat, [orc])
	check(float(seen["hips"]) < SEAT_TOLERANCE, "the attacker keeps its seat: %.3f" % float(seen["hips"]))
	check(warg.moves.nudge_z < 0.01, "the one struck does not surge")
	check(not (seen["other_acts"] as Dictionary).is_empty(), "the rider struck answers from its saddle: %s" % str(seen["other_acts"].keys()))
	soldier.skeleton.skeleton_updated.disconnect(on_posed)
	await strike()

# -- The player in the saddle -------------------------------------------------------------

func player_checks() -> void:
	stage(Vector3(0, 0, 4))
	chars.apply_set([{"id": 50, "name": "a trained horse", "type": "npc", "position": "standing", "riding": "you"},
		{"id": 51, "name": "a burly orc", "type": "npc", "position": "standing", "weapon": "a scimitar"},
		{"id": 52, "name": "a snaga", "type": "npc", "position": "standing"}])
	await settled()
	var horse: EntityView = occupants.views[50]
	var orc: EntityView = occupants.views[51]
	check(actor.saddle.mount == horse, "the player sits their own mount")
	link.receive('Room.Chars.Update {"id":51,"fighting":"you"}')
	await settled()
	var apart: float = flat(actor.global_position).distance_to(flat(orc.global_position))
	var side: float = bearing(horse, actor.global_position, orc.global_position)
	print("player riding: attacker %.2f from the saddle, bearing %.2f, off the flank %.2f" % [apart, side,
		off_flank(horse, orc.global_position)])
	check(in_view(orc.global_position), "the attacker of the player in the saddle stands in view")
	check(absf(apart - RoomOccupantsFight.SADDLE_ROW) < 0.25, "at the saddle's reach: %.2f" % apart)
	check(off_flank(horse, orc.global_position) > FLANK, "not inside the player's mount: %.2f" % off_flank(horse, orc.global_position))
	check(absf(side + EntityView.MOUNT_BEARING) < 0.45, "the player's mount turns its weapon side to the fight: %.2f" % side)
	check(absf(bearing(orc, orc.global_position, actor.global_position)) < 0.2, "and the attacker faces the player in the saddle")
	# The player struck: the mount gives ground with the player on it.
	var at: Vector3 = actor.global_position
	blow("a burly orc", "you", "hit", "very hard")
	var moved: float = 0.0
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 1500:
		await process_frame
		moved = maxf(moved, flat(actor.global_position).distance_to(flat(at)))
	check(moved > 0.04, "a blow on the player in the saddle moves their mount back with them: %.3f" % moved)
	check(actor.saddle.mount == horse, "still in the saddle")
	# A second attacker stands beside the first, both clear of the mount.
	link.receive('Room.Chars.Update {"id":52,"fighting":"you"}')
	await settled()
	var snaga: EntityView = occupants.views[52]
	check(off_flank(horse, snaga.global_position) > FLANK and off_flank(horse, orc.global_position) > FLANK,
		"two attackers fan clear of the player's mount: %.2f, %.2f" % [off_flank(horse, snaga.global_position), off_flank(horse, orc.global_position)])
	check(flat(snaga.global_position).distance_to(flat(orc.global_position)) > 0.5, "apart from each other")
	await strike()

	# A rider attacking the player on foot: its saddle at reach, the player on its weapon's side.
	stage(Vector3(0, 0, 4))
	chars.apply_set([{"id": 60, "name": "a hungry warg", "type": "npc", "position": "standing"},
		{"id": 61, "name": "an orc", "type": "npc", "position": "riding", "riding": 60, "weapon": "a scimitar"}])
	await settled()
	link.receive('Room.Chars.Update {"id":61,"fighting":"you"}')
	await settled()
	var warg: EntityView = occupants.views[60]
	var raider: EntityView = occupants.views[61]
	apart = flat(raider.global_position).distance_to(flat(actor.global_position))
	side = bearing(warg, raider.global_position, actor.global_position)
	print("rider on the player: saddle %.2f from the player, bearing %.2f, player %.2f off its flank" % [apart, side,
		off_flank(warg, actor.global_position)])
	check(absf(apart - EntityView.SADDLE_REACH) < 0.2, "a rider fighting the player stands its saddle at reach: %.2f" % apart)
	check(absf(side + EntityView.MOUNT_BEARING) < BEARING_TOLERANCE, "the player on its weapon's side: %.2f" % side)
	check(off_flank(warg, actor.global_position) > FLANK, "its mount not on the player: %.2f" % off_flank(warg, actor.global_position))
	check(in_view(raider.global_position), "and in view")
	await strike()
