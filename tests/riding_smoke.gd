# tier: fast
extends "res://tests/test_support.gd"

# Riders and their mounts: a rider sits on its mount's back and stays there through a move, the two
# come in and go out together through the same side, the pair keeps one place on the floor, and the
# player's own mount stands under the player, walks with them, comes along into the next room's Set,
# is skipped when cycling targets, stumbles when it refuses, and lets the player down again. In the
# small world, the explorer's own step (confirm_room and walk_into) carries the player on the mount, and the
# relocation after the player's death gives the figure its pose from Char.Vitals again. MUME's own words
# (mume_words_checks(), MAPEDIT.1356): the pairs come from the room lines Room.Chars carries as `desc`.
#
#   ./run.sh --headless --script tests/riding_smoke.gd

const SmallWorld = preload("res://tests/small_world.gd")

func _initialize() -> void:
	# A departure's timer once called into freed occupants (room_occupants_departure.gd): fail on that kind of error.
	fail_on_signal_errors = true
	call_deferred("run")

var failed: bool = false

## A failed check is reported and the test runs on to its end, which gives the verdict (as creatures_smoke): ending
## it here left awaited checks running on in the shared runner after the verdict, on nodes the runner had freed.
func run() -> void:
	await crowd_checks()
	await own_mount_checks()
	await mume_words_checks()
	await pillion_checks()
	await map_checks()
	print("riding smoke OK")
	end_test(1 if failed else 0)

## Until a figure has finished walking, or has been freed at the end of its walk.
func wait_for(view: EntityView) -> void:
	# By the clock: a walk in or out is paced since 2026-10-03 (RoomOccupants.entrance_seconds(), up to ENTRANCE_MOST).
	var until: int = Time.get_ticks_msec() + int((RoomOccupants.ENTRANCE_MOST + 1.0) * 1000.0)
	while Time.get_ticks_msec() < until:
		if not is_instance_valid(view) or view.motion == null or not view.motion.is_running():
			break
		await process_frame
	await process_frame

static func flat(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)

## Whether `rider` sits on `mount`'s back now: the rider's feet a seat's height under the saddle.
static func seated(rider: EntityView, mount: EntityView) -> bool:
	var seat: Vector3 = mount.saddle.saddle_point() - Vector3(0.0, rider.saddle.seat_height(), 0.0)
	return rider.saddle.mount == mount and rider.target() == "ride" and rider.global_position.distance_to(seat) < 0.05

func crowd_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var stream := XmlStream.new()
	stream.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	stream.movement_seen.connect(func(element: Dictionary) -> void: RoomOccupantsHints.movement_seen(occupants, element))
	var centre := Vector3(0, 0, 0)
	occupants.set_anchor(centre)
	occupants.set_viewer(centre + Vector3(0, 0, 3), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	occupants.doors = {
		"north": centre + Vector3(0, 0, -7.4), "south": centre + Vector3(0, 0, 7.4),
		"east": centre + Vector3(7.4, 0, 0), "west": centre + Vector3(-7.4, 0, 0),
	}
	chars.apply_set([{"id": 10, "name": "a scholar", "type": "npc", "position": "standing"},
		{"id": 11, "name": "*Stolb*", "type": "enemy", "position": "riding", "riding": 12},
		{"id": 12, "name": "a hungry warg", "type": "npc", "position": "standing"}])
	var stolb: EntityView = occupants.views[11]
	var warg: EntityView = occupants.views[12]
	await process_frame
	await process_frame
	check(stolb.saddle.mount == warg, "a rider in the room's Set is put on its mount")
	check(seated(stolb, warg), "and sits on its back")
	check(occupants.has_place(12) and not occupants.has_place(11), "the mount takes the place on the floor, not the rider")
	check(occupants.stand_point(11, chars.occupants[11]).distance_to(occupants.stand_point(12, chars.occupants[12])) < 0.01,
		"and the rider stands wherever the mount does")

	# Through a move: the mount walks, the rider stays on its back all the way.
	var goal := Vector3(-3.0, 0.0, -2.0)
	occupants.walk_to(stolb, goal)
	check(warg.moving(), "walking a rider walks its mount")
	# The mount turns to its way at once and the rider takes that turn on its next frame, so the
	# first frame is not measured.
	await process_frame
	var drift: float = 0.0
	for frame: int in range(120):
		if not warg.moving():
			break
		await process_frame
		var seat: Vector3 = warg.saddle.saddle_point() - Vector3(0.0, stolb.saddle.seat_height(), 0.0)
		drift = maxf(drift, stolb.global_position.distance_to(seat))
	await process_frame
	check(drift < 0.3, "the rider stays over the saddle through the move: %.2f" % drift)
	check(flat(warg.position).distance_to(flat(goal)) < 0.05 and seated(stolb, warg), "and is still on its back at the end")

	# Arriving together: the rider's Add first, from the west, then its mount's.
	link.receive('MMapper.Xml.Element {"tag":"move_in","category":"movement",' +
		'"text":"Pippin has arrived from the west riding a pony.","direction":"west",' +
		'"children":[{"tag":"character","category":"entity","text":"Pippin"}]}')
	link.receive('Room.Chars.Add {"id":20,"name":"Pippin","type":"neutral","position":"riding","riding":21}')
	var pippin: EntityView = occupants.views[20]
	check(pippin.position.distance_to(occupants.doors["west"]) < 0.01, "the rider comes in by the west door")
	link.receive('Room.Chars.Add {"id":21,"name":"a pony","type":"npc","position":"standing"}')
	var pony: EntityView = occupants.views[21]
	check(pippin.saddle.mount == pony, "its mount coming in after it takes it on its back")
	check(pony.position.distance_to(occupants.doors["west"]) < 0.5, "where the rider was, at the west door")
	await wait_for(pony)
	check(flat(pony.position).distance_to(flat(occupants.stand_point(21, chars.occupants[21]))) < 0.05 and seated(pippin, pony),
		"and the pair goes on to the mount's place as one")

	# The other order: the mount's Add first, then the rider's, with the line after both.
	link.receive('Room.Chars.Add {"id":30,"name":"a trained horse","type":"npc","position":"standing"}')
	link.receive('Room.Chars.Add {"id":31,"name":"Merry","type":"neutral","position":"riding","riding":30}')
	link.receive('MMapper.Xml.Element {"tag":"move_in","category":"movement",' +
		'"text":"Merry has arrived from the east riding a trained horse.","direction":"east",' +
		'"children":[{"tag":"character","category":"entity","text":"Merry"}]}')
	var horse: EntityView = occupants.views[30]
	var merry: EntityView = occupants.views[31]
	check(merry.saddle.mount == horse, "a rider coming in after its mount gets on it")
	check(horse.position.distance_to(occupants.doors["east"]) < 0.01,
		"and the line naming the rider sends the pair in by its side: %s" % str(horse.position))
	await wait_for(horse)

	# Leaving together: the line, the rider's Remove, then the mount's.
	link.receive('MMapper.Xml.Element {"tag":"move_out","category":"movement",' +
		'"text":"Pippin leaves north riding a pony.","direction":"north",' +
		'"children":[{"tag":"character","category":"entity","text":"Pippin"}]}')
	link.receive("Room.Chars.Remove 20")
	check(is_instance_valid(pippin) and pippin.saddle.mount == pony and not pony.moving(),
		"the rider going first waits on its mount for it")
	link.receive("Room.Chars.Remove 21")
	check(pony.moving() and pony.target_position.distance_to(occupants.doors["north"]) < 0.01,
		"then the mount walks out by the rider's side")
	check(pippin.saddle.mount == pony, "with the rider still on it")
	await wait_for(pony)
	check(not is_instance_valid(pony) or pony.is_queued_for_deletion(), "the mount is gone once through")
	check(not is_instance_valid(pippin) or pippin.is_queued_for_deletion(), "and its rider with it")

	# The mount's Remove first, then the rider's.
	link.receive("Room.Chars.Remove 30")
	check(is_instance_valid(horse) and not horse.moving(), "a mount going first waits for its rider")
	link.receive("Room.Chars.Remove 31")
	# With no line saying which way, the pair waits a moment for one (FIX.13), then fades out together where it
	# stands (FIX.26: no side is made up for it).
	check(not horse.moving() and merry.saddle.mount == horse, "and waits a moment for the line with its rider on")
	await create_timer(RoomOccupants.LATE_HINT_SECONDS + 0.1).timeout
	check(not horse.moving() and merry.saddle.mount == horse and horse.fade > 0.0 and merry.fade > 0.0,
		"and goes out of sight carrying it")
	await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS).timeout
	check((not is_instance_valid(horse) or horse.is_queued_for_deletion()) and (not is_instance_valid(merry) or merry.is_queued_for_deletion()),
		"both together")

	# Only the rider goes: after a moment it gets down and goes alone, and the mount stays.
	link.receive("Room.Chars.Remove 11")
	await create_timer(RoomOccupants.PAIR_WAIT_SECONDS + 0.2).timeout
	check(occupants.views.has(12) and is_instance_valid(warg), "a mount whose rider went alone stays")
	check(not is_instance_valid(stolb) or stolb.saddle.mount == null, "and the rider went on foot")
	check(occupants.has_place(12), "and the mount keeps its place")

	# Getting off: a rider whose link goes stands beside the mount and takes a place of its own.
	chars.apply_add({"id": 40, "name": "Sam", "type": "neutral", "position": "riding", "riding": 12})
	var sam: EntityView = occupants.views[40]
	check(sam.saddle.mount == warg, "someone mounting a mount in the room gets on it")
	chars.apply_update({"id": 40, "riding": null, "position": "standing"})
	check(sam.saddle.mount == null and occupants.has_place(40), "and getting off takes a place on the floor")
	# A mount that dies puts its rider down.
	chars.apply_update({"id": 40, "riding": 12, "position": "riding"})
	check(sam.saddle.mount == warg, "back on")
	occupants.mark_dead(12)
	check(sam.saddle.mount == null, "a dead mount leaves its rider on the ground")
	occupants.queue_free()
	stream.free()
	chars.free()
	link.free()
	await process_frame

## The frames MUME sent live (2026-12-03, the user's pack horse in Market Square, MAPEDIT.1356): no `riding`
## field, only the mount's room line "..., ridden by you."; another player's pair as MUME's room lines say it,
## the rider's ", riding X." and the mount's ", ridden by X." (keep/mume-logs room lines).
func mume_words_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var actor := EntityView.new()
	root.add_child(actor)
	actor.configure(Color.WHITE, "")
	actor.snap(Vector3(0, 0, 3))
	occupants.player = actor
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 3), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	link.receive('Room.Chars.Set [{"desc":"An old innkeeper stands here, talking to some guests.","flags":[],"id":3.0,' +
		'"labels":[],"name":"innkeeper","position":"standing","type":"npc"},{"desc":"A sturdy pack horse is standing here.",' +
		'"flags":[],"id":2.0,"labels":[],"name":"pack horse","position":"standing","type":"npc"}]')
	var horse: EntityView = occupants.views[2]
	await process_frame
	check(actor.saddle.mount == null and chars.own_mount() == -1, "a pack horse standing by is nobody's mount")
	# "ride horse": Char.Vitals {"ride":true}, then the horse's line.
	link.receive('Room.Chars.Update {"desc":"A pack horse is standing here, ridden by you.","id":2.0}')
	await process_frame
	await process_frame
	check(chars.own_mount() == 2, "MUME's line \"ridden by you\" makes it the player's mount")
	check(actor.saddle.mount == horse and seated(actor, horse), "and the player sits on its back")
	var seat_y: float = horse.saddle.saddle_point().y - actor.saddle.seat_height()
	check(absf(actor.global_position.y - seat_y) < 0.05 and actor.global_position.y > 0.3,
		"at the saddle's height: %.2f" % actor.global_position.y)
	check(not occupants.has_place(2), "the mount stands under the player, out of the crowd")
	# A step north: MUME sends only the other occupants' Remove and Add; the horse keeps its id and its rider.
	actor.move_to(Vector3(0, 0, -5), MovementTiming.STEP_SECONDS)
	link.receive('Room.Chars.Remove 3.0')
	link.receive('Room.Chars.Add {"desc":"An insolent scholar is here, pondering.","flags":[],"id":4.0,"labels":[],' +
		'"name":"scholar","position":"standing","type":"npc"}')
	check(horse.moving(), "the player's step walks their mount")
	await wait_for(horse)
	check(flat(horse.position).distance_to(Vector2(0, -5)) < 0.05 and seated(actor, horse), "and carries the player")
	# "lead": the line loses its rider, and the player stands where the horse stood.
	link.receive('Room.Chars.Update {"desc":"A sturdy pack horse is standing here.","id":2.0}')
	check(actor.saddle.mount == null and actor.target() != "ride", "the line without a rider lets the player down")
	check(absf(actor.position.y) < 0.01 and flat(actor.position).distance_to(Vector2(0, -5)) < 0.05,
		"on their feet where the horse stood: %s" % str(actor.position))
	check(occupants.has_place(2), "and the horse joins the crowd")

	# Another player and their warg, each with its room line; an orc on foot shares the rider's words.
	link.receive('Room.Chars.Set [{"desc":"*an Orc* is here, riding a hungry warg.","flags":[],"id":20.0,"labels":[],' +
		'"name":"*an Orc*","position":"standing","type":"enemy"},{"desc":"A hungry warg is standing here, ridden by *an Orc*.",' +
		'"flags":[],"id":21.0,"labels":[],"name":"warg","position":"standing","type":"npc"},{"desc":"*an Orc* is here.",' +
		'"flags":[],"id":22.0,"labels":[],"name":"*an Orc*","position":"standing","type":"enemy"},' +
		'{"desc":"*Taramikir the Half-Elf* (my) is here, riding a horse of the Rohirrim, fighting *an Orc*!","flags":[],' +
		'"id":23.0,"labels":[],"name":"Taramikir","position":"standing","type":"ally"},{"desc":"A horse of the Rohirrim ' +
		'is standing here, ridden by *Taramikir the Half-Elf*.","flags":[],"id":24.0,"labels":[],"name":"horse",' +
		'"position":"standing","type":"npc"}]')
	await process_frame
	await process_frame
	var pairs: Dictionary[int, int] = chars.mount_pairs()
	check(pairs.get(20, -1) == 21 and pairs.get(23, -1) == 24 and not pairs.has(22) and pairs.size() == 2,
		"the room lines pair each rider with its mount, and nobody else: %s" % str(pairs))
	var orc: EntityView = occupants.views[20]
	var warg: EntityView = occupants.views[21]
	check(orc.saddle.mount == warg and seated(orc, warg), "another player sits on their warg's back")
	check(occupants.views[23].saddle.mount == occupants.views[24], "and the Half-Elf on the horse of the Rohirrim")
	check(occupants.views[22].saddle.mount == null, "the orc on foot stands")
	link.receive('Room.Chars.Update {"desc":"A hungry warg is standing here.","id":21.0}')
	link.receive('Room.Chars.Update {"desc":"*an Orc* is standing here.","id":20.0}')
	check(orc.saddle.mount == null and occupants.has_place(20), "getting off, the orc takes a place on the floor")
	actor.queue_free()
	occupants.queue_free()
	chars.free()
	link.free()
	await process_frame

static func behind(back: EntityView, front: EntityView, mount: EntityView) -> float:
	return (front.global_position - back.global_position).dot(mount.global_basis.z.normalized())

func pillion_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var actor := EntityView.new()
	root.add_child(actor)
	actor.configure(Color.WHITE, "")
	actor.snap(Vector3(0, 0, 3))
	occupants.player = actor
	occupants.set_anchor(Vector3.ZERO)
	occupants.set_viewer(Vector3(0, 0, 3), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	link.receive('Room.Chars.Set [{"desc":"Gandalf is here riding a horse of the Rohirrim.","driving":2.0,"flags":[],' +
		'"id":1.0,"labels":[],"name":"Gandalf","position":"standing","type":"npc"},{"desc":"A horse of the Rohirrim is ' +
		'standing here, ridden by Gandalf.","flags":[],"id":2.0,"labels":[],"name":"horse of the Rohirrim",' +
		'"position":"standing","type":"npc"}]')
	await process_frame
	await process_frame
	var horse: EntityView = occupants.views[2]
	var driver: EntityView = occupants.views[1]
	check(driver.saddle.mount == horse and seated(driver, horse) and actor.saddle.mount == null, "Gandalf rides, the player stands")
	link.receive('Room.Chars.Update {"desc":"A horse of the Rohirrim is standing here, ridden by Gandalf and you.","id":2.0}')
	await process_frame
	await process_frame
	check(chars.own_mount() == 2 and chars.mount_of(1) == 2 and chars.seat_of(1) == 0 and chars.seat_of(RoomChars.PLAYER) == 1,
		"both ride the horse, Gandalf in front: %s" % str(chars.mount_pairs()))
	check(actor.saddle.mount == horse and actor.target() == "ride" and driver.saddle.mount == horse, "both figures sit it")
	check(seated(driver, horse) and behind(actor, driver, horse) > 0.2 and absf(actor.global_position.y - driver.global_position.y) < 0.2,
		"the player behind Gandalf on its back: %.2f" % behind(actor, driver, horse))
	check(not occupants.has_place(1) and not occupants.has_place(2), "neither stands in the crowd")

	actor.move_to(Vector3(0, 0, -13), MovementTiming.STEP_SECONDS)
	link.receive('Room.Chars.Set [{"desc":"Gandalf is here riding a horse of the Rohirrim.","driving":2.0,"flags":[],' +
		'"id":1.0,"labels":[],"name":"Gandalf","position":"standing","type":"npc"},{"desc":"A horse of the Rohirrim is ' +
		'standing here, ridden by Gandalf and you.","flags":[],"id":2.0,"labels":[],"name":"horse of the Rohirrim",' +
		'"position":"standing","type":"npc"}]')
	check(occupants.views.get(2) == horse, "the next room keeps the horse under the player")
	await wait_for(horse)
	driver = occupants.views[1]
	check(driver.saddle.mount == horse and seated(driver, horse) and actor.saddle.mount == horse
		and behind(actor, driver, horse) > 0.2, "and both ride on: %.2f" % behind(actor, driver, horse))

	link.receive('Room.Chars.Update {"desc":"A horse of the Rohirrim is standing here, ridden by Gandalf.","id":2.0}')
	await process_frame
	check(actor.saddle.mount == null and actor.saddle.seat == 0 and driver.saddle.mount == horse,
		"dismounting leaves Gandalf in the saddle")
	check(occupants.has_place(2), "and the horse joins the crowd")

	link.receive('Room.Chars.Update {"desc":"A horse of the Rohirrim is standing here, ridden by you and Gandalf.","id":2.0}')
	link.receive('Room.Chars.Update {"desc":"Gandalf is here riding a horse of the Rohirrim.","driving":null,"riding":2.0,"id":1.0}')
	await process_frame
	await process_frame
	check(chars.seat_of(RoomChars.PLAYER) == 0 and chars.seat_of(1) == 1 and behind(driver, actor, horse) > 0.2,
		"driving, the player sits in front and the passenger behind: %s" % str(chars.mount_pairs()))

	link.receive('Room.Chars.Remove 1.0')
	await process_frame
	check(actor.saddle.mount == horse and seated(actor, horse), "a passenger leaving does not take the player's horse")

	link.receive('Room.Chars.Set [{"desc":"A hungry warg is standing here, ridden by *an Orc*.","flags":[],"id":30.0,' +
		'"labels":[],"name":"warg","position":"standing","type":"npc"},{"desc":"*an Orc* is here, riding a hungry warg.",' +
		'"driving":33.0,"flags":[],"id":31.0,"labels":[],"name":"*an Orc*","position":"standing","type":"enemy"},' +
		'{"desc":"*an Orc* is here, riding a hungry warg.","driving":30.0,"flags":[],"id":32.0,"labels":[],' +
		'"name":"*an Orc*","position":"standing","type":"enemy"},{"desc":"A hungry warg is standing here, ridden by *an Orc*.",' +
		'"flags":[],"id":33.0,"labels":[],"name":"warg","position":"standing","type":"npc"}]')
	var pairs: Dictionary[int, int] = chars.mount_pairs()
	check(pairs.get(31, -1) == 33 and pairs.get(32, -1) == 30 and pairs.size() == 2,
		"two orcs with ids for their wargs keep one warg each: %s" % str(pairs))

	link.receive('Room.Chars.Set [{"desc":"A grey mule is standing here, ridden by you.","flags":[],"id":5.0,"labels":[],' +
		'"name":"mule","position":"standing","type":"npc"},{"desc":"Gandalf is here riding a horse of the Rohirrim.",' +
		'"driving":2.0,"flags":[],"id":1.0,"labels":[],"name":"Gandalf","position":"standing","type":"npc"},{"desc":' +
		'"A horse of the Rohirrim is standing here, ridden by Gandalf.","flags":[],"id":2.0,"labels":[],' +
		'"name":"horse of the Rohirrim","position":"standing","type":"npc"}]')
	await process_frame
	link.receive('Room.Chars.Update {"desc":"A horse of the Rohirrim is standing here, ridden by Gandalf and you.","id":2.0}')
	link.receive('Room.Chars.Update {"desc":"A grey mule is standing here.","id":5.0}')
	await process_frame
	horse = occupants.views[2]
	check(actor.saddle.mount == horse and actor.saddle.seat == 1 and behind(actor, occupants.views[1], horse) > 0.2,
		"from a mule straight to behind Gandalf, still behind him: seat %d" % actor.saddle.seat)
	actor.queue_free()
	occupants.queue_free()
	chars.free()
	link.free()
	await process_frame

func own_mount_checks() -> void:
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var actor := EntityView.new()
	root.add_child(actor)
	actor.configure(Color.WHITE, "")
	actor.snap(Vector3(0, 0, 3))
	var vitals := CharVitals.new()
	var feed := CombatFeed.new()
	var director := CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, chars, occupants, actor)
	check(occupants.player == actor, "the director hands the player's figure to the crowd, to ride")
	occupants.set_viewer(Vector3(0, 0, 3), Vector3(0, 0, -1), true, Rect2(-8, -8, 16, 16))
	chars.apply_set([{"id": 50, "name": "a trained horse", "type": "npc", "position": "standing", "riding": "you"},
		{"id": 51, "name": "a burly orc", "type": "npc", "position": "standing"}])
	var horse: EntityView = occupants.views[50]
	await process_frame
	await process_frame
	check(actor.saddle.mount == horse, "the player sits on their own mount")
	check(seated(actor, horse), "on its back")
	check(flat(horse.position).distance_to(Vector2(0, 3)) < 0.05, "the mount stands where the player stood")
	check(not occupants.has_place(50) and occupants.has_place(51), "and not in the crowd")
	vitals.receive("Char.Vitals", {"position": "standing", "ride": true})
	check(director.state_words() == "Riding", "the fight line says riding: " + director.state_words())

	# Cycling targets never picks the player's own mount.
	director.targets.cycle()
	check(director.targets.selected == 51, "cycling picks the orc")
	director.targets.cycle()
	check(director.targets.selected == 51, "and never the player's mount")

	# The player walks; the mount carries them.
	actor.move_to(Vector3(0, 0, -13), MovementTiming.STEP_SECONDS)
	check(horse.moving(), "the player's step walks their mount")
	await wait_for(horse)
	check(flat(horse.position).distance_to(Vector2(0, -13)) < 0.05 and seated(actor, horse),
		"and the player arrives on its back")

	# The next room's Set keeps the same mount under the player.
	chars.apply_set([{"id": 60, "name": "a trained horse", "type": "npc", "position": "standing", "riding": "you"},
		{"id": 61, "name": "a scholar", "type": "npc", "position": "standing"}])
	check(occupants.views.get(60) == horse and is_instance_valid(horse), "the mount comes along into the next room")
	check(actor.saddle.mount == horse, "with the player still on it")
	check(chars.is_own_mount(60) and not occupants.has_place(60), "and still out of the crowd")

	# The mount refusing stumbles the mount, and says so.
	await process_frame
	feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "mount-refuses",
		"text": "Your mount refuses to follow your orders!"})
	check(horse.actions.acting == "stumble", "a mount refusing stumbles: %s" % horse.actions.acting)
	check(actor.actions.acting != "stumble", "not the rider, who stays in the saddle")

	# Getting off: the mount joins the crowd, and the player stands where it stood.
	chars.apply_update({"id": 60, "riding": null})
	check(actor.saddle.mount == null, "dismounting lets the player down")
	check(absf(actor.position.y) < 0.01 and flat(actor.position).distance_to(Vector2(0, -13)) < 0.05,
		"onto the ground where the mount stood: %s" % str(actor.position))
	check(occupants.has_place(60), "and the mount takes a place in the crowd")
	director.targets.cycle()
	director.targets.cycle()
	check(director.targets.selected == 60 or director.targets.selected == 61, "and can be picked out now")

	# The player's mount riding off without them, and a Set without it, leave the player standing.
	chars.apply_update({"id": 60, "riding": "you"})
	check(actor.saddle.mount == horse, "back on")
	chars.apply_set([{"id": 70, "name": "a scholar", "type": "npc", "position": "standing"}])
	check(actor.saddle.mount == null and absf(actor.position.y) < 0.01, "a room without the mount leaves the player on foot")
	director.queue_free()
	actor.queue_free()
	occupants.queue_free()
	feed.free()
	vitals.free()
	chars.free()
	await process_frame

## In the small world: the explorer's own step carries the player on their mount, and the relocation after
## the player's death gives the figure its pose from Char.Vitals again.
func map_checks() -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await process_frame
	if not await SmallWorld.load_into(self, app):
		return
	app.navigator.confirm_room("1", true)
	for frame: int in range(5):
		await process_frame
	var actor: EntityView = app.actor
	app.room_chars.apply_set([{"id": 80, "name": "a trained horse", "type": "npc", "position": "standing", "riding": "you"}])
	var horse: EntityView = app.occupants.views[80]
	check(actor.saddle.mount == horse, "in the explorer the player sits on their mount")
	app.navigator.confirm_room("5")
	check(horse.moving(), "and a step walks the mount")
	await wait_for(horse)
	var spot: Vector3 = app.walker.player_spot("5", app.body_came_from)
	check(flat(horse.global_position).distance_to(flat(spot)) < 0.1 and actor.saddle.mount == horse,
		"which carries the player to their place in the next room")
	await remount_checks(app)
	# The player's death, then the relocation.
	app.vitals.receive("Char.Vitals", {"position": "standing"})
	app.combat_feed.receive("MMapper.Combat.Event", {"kind": "death", "actor": "you", "text": "You are dead! Sorry..."})
	check(actor.target() == "die" and actor.saddle.mount == null, "the player dies, out of the saddle")
	app.vitals.receive("Char.Vitals", {"position": "resting"})
	check(actor.target() == "die", "and lies dead until moved")
	app.room_chars.apply_set([])
	app.navigator.confirm_room("69", true)
	check(actor.target() == "rest", "after the relocation the pose is Char.Vitals' again: %s" % actor.target())
	app.queue_free()
	await process_frame

## FIX.868, MUME's lines live in Bree: thrown by the pony ("ZBLAM!"), the daze, the remount, then a step. The
## figure is knocked out of the saddle, MUME has the player riding again (Char.Vitals `ride`, Room.Chars "ridden by
## you"), and the next step carries the player into the next room in the pony's saddle, never the pony alone.
func remount_checks(app: Node3D) -> void:
	var actor: EntityView = app.actor
	var pony_line: String = "A pony is standing here, ridden by you."
	app.room_chars.apply_set([{"id": 90, "name": "a pony", "type": "npc", "position": "standing", "desc": pony_line}])
	app.vitals.receive("Char.Vitals", {"position": "standing", "ride": true})
	var pony: EntityView = app.occupants.views.get(90)
	check(pony != null and actor.saddle.mount == pony, "remount: the player rides the pony")
	await process_frame
	app.combat_feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "thrown",
		"target": "A pony", "text": "ZBLAM! A pony doesn't want you riding him anymore."})
	check(actor.saddle.mount == null, "remount: ZBLAM throws the player out of the saddle")
	# "You shake off your daze ..." and "You find and remount a pony, and begin to ride again.": the remount is a `self`
	# event, and the player is back in the saddle of the pony Room.Chars pairs them with.
	for frame: int in range(3):
		await process_frame
	app.combat_feed.receive("MMapper.Combat.Event", {"kind": "self", "phase": "remounted", "actor": "you",
		"target": "a pony", "text": "You find and remount a pony, and begin to ride again."})
	check(actor.saddle.mount == pony and actor.target() == "ride", "remount: the remount line seats the player again: %s" % actor.target())
	check(await settled_in(actor, pony), "remount: on the pony's back" + saddle_state(actor, pony))
	# Thrown again, and no remount line (a mapper without the pattern): the step alone must carry the figure.
	app.combat_feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "thrown",
		"target": "A pony", "text": "ZBLAM! A pony doesn't want you riding him anymore."})
	for frame: int in range(3):
		await process_frame
	# The step north: the next room's Set (the pony "ridden by you"), then the position.
	app.room_chars.apply_set([{"id": 91, "name": "a pony", "type": "npc", "position": "standing", "desc": pony_line}])
	app.navigator.confirm_room("1")
	var carried: EntityView = app.occupants.views.get(91)
	check(carried != null and actor.saddle.mount == carried, "remount: after the step the player sits the pony: %s" % str(actor.saddle.mount))
	await wait_for(RoomOccupants.mover(actor))
	var spot: Vector3 = app.walker.player_spot("1", app.body_came_from)
	check(flat(actor.global_position).distance_to(flat(spot)) < 0.3,
		"remount: the player's figure reaches the next room: %s, the spot %s" % [str(actor.global_position), str(spot)])
	check(await settled_in(actor, carried), "remount: in the pony's saddle" + saddle_state(actor, carried))
	# Thrown again, and the step the other way round: the position first, then the Set.
	app.combat_feed.receive("MMapper.Combat.Event", {"kind": "refused", "actor": "you", "detail": "thrown",
		"target": "A pony", "text": "ZBLAM! A pony doesn't want you riding him anymore."})
	for frame: int in range(3):
		await process_frame
	app.navigator.confirm_room("5")
	app.room_chars.apply_set([{"id": 92, "name": "a pony", "type": "npc", "position": "standing", "desc": pony_line}])
	carried = app.occupants.views.get(92)
	await wait_for(RoomOccupants.mover(actor))
	spot = app.walker.player_spot("5", app.body_came_from)
	check(flat(actor.global_position).distance_to(flat(spot)) < 0.3,
		"remount: position first, the figure reaches the next room too: %s, the spot %s" % [str(actor.global_position), str(spot)])
	check(await settled_in(actor, carried), "remount: position first, in the pony's saddle" + saddle_state(actor, carried))

## Whether `rider` comes to sit `mount`'s back within a few seconds, by the clock: the mount ends its walk, turns to rest
## and settles its gait over frames that are long under load, and the rider is set on the saddle each frame after it.
func settled_in(rider: EntityView, mount: EntityView) -> bool:
	if mount == null:
		return false
	var until: int = Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < until:
		if seated(rider, mount):
			return true
		await process_frame
	return seated(rider, mount)

## What a failed seat check shows: the rider's mount, pose and distance from the seat.
static func saddle_state(rider: EntityView, mount: EntityView) -> String:
	if mount == null:
		return ": no mount in the room"
	var seat: Vector3 = mount.saddle.saddle_point() - Vector3(0.0, rider.saddle.seat_height(), 0.0)
	return ": sits %s, pose %s, %.3f from the seat" % [str(rider.saddle.mount == mount), rider.target(), rider.global_position.distance_to(seat)]
