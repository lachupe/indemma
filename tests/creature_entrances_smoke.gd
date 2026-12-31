# tier: fast
extends "res://tests/test_support.gd"

# Creatures walk in and out (TODO FIX.26). The user saw them appear and vanish "like insta" in the live test of
# 2026-10-03 (archive: tasks/live-test-2026-10-03 (git tag docs-archive-2026-10-21)). What that session's capture shows, and what is checked here:
#   - "A townsman leaves east." comes a few milliseconds after its `Room.Chars.Remove`; MMapper sends it as a move_in
#     or move_out element with the side and the verb (`say()` feeds that package), so no figure lacks its side.
#   - 22 of its 72 Room.Chars.Set were the same room restated, not a new room: MUME's Set, not a Remove, when the last
#     one leaves, and not an Add when someone comes into an empty room. Each was taken as the room's reset and popped
#     its figure in or out. A Set with no Room.Info before it is told as the arrivals and departures it stands for.
#   - Coming in and going out took half a second whatever the way; now they are walked at the room's pace, and the
#     figure comes into sight at the door and goes out of it there; with no side said, it fades where it stands.
#   - A figure whose body is not built yet walked in unseen and popped up at its place: it now waits for its body.
#
#   ./run.sh --headless --script tests/creature_entrances_smoke.gd
#
# Headless: where the figures are and how faded, not how it looks.

var failed: bool = false

func run() -> void:
	fast_rooms_off() # its time budgets were set without fast rooms (test_support.fast_rooms_off())
	restated_checks()
	await walk_checks()
	await body_checks()
	print("creature entrances smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

## A Set with no room shown before it is the same room restated.
func restated_checks() -> void:
	var chars := RoomChars.new()
	var added: Array[int] = []
	var removed: Array[int] = []
	var resets: Array[int] = [0]
	chars.occupant_added.connect(func(id: int, _mob: Dictionary) -> void: added.append(id))
	chars.occupant_removed.connect(func(id: int, _mob: Dictionary) -> void: removed.append(id))
	chars.occupants_reset.connect(func() -> void: resets[0] += 1)
	chars.receive("Room.Info", {"name": "Market Square"})
	chars.receive("Room.Chars.Set", [{"id": 1, "name": "old man", "type": "npc"}])
	check(resets[0] == 1 and added.is_empty(), "a Set after a room shown is the room as it is")
	# 11:11:12: "Room.Chars.Set []", then "An old man leaves south."
	chars.receive("Room.Chars.Set", [])
	check(resets[0] == 1 and removed == [1] and chars.occupants.is_empty(), "a Set emptying the same room is a departure: %s" % [removed])
	# 11:14:22: "Room.Chars.Set [soldier]", then "A Dúnadan soldier has arrived from the east."
	chars.receive("Room.Chars.Set", [{"id": 1, "name": "Dúnadan soldier", "type": "npc"}])
	check(resets[0] == 1 and added == [1] and chars.order == [1], "a Set filling the empty room is an arrival")
	# The same id for someone else: one leaves and the other comes.
	chars.receive("Room.Chars.Set", [{"id": 1, "name": "townsman", "type": "npc"}, {"id": 2, "name": "dog", "type": "npc"}])
	check(removed == [1, 1] and added == [1, 1, 2] and chars.order == [1, 2], "an id naming someone else is a departure and an arrival")
	# A field the Set leaves out is cleared.
	chars.receive("Room.Chars.Set", [{"id": 1, "name": "townsman", "type": "npc", "fighting": "you"}, {"id": 2, "name": "dog", "type": "npc"}])
	chars.receive("Room.Chars.Set", [{"id": 1, "name": "townsman", "type": "npc"}, {"id": 2, "name": "dog", "type": "npc"}])
	check(not RoomChars.in_combat(chars.occupants[1]), "a fight the Set no longer states is over")
	chars.receive("Room.Info", {"name": "Black Hill Market Square"})
	chars.receive("Room.Chars.Set", [{"id": 1, "name": "merchant", "type": "npc"}])
	check(resets[0] == 2, "and a Set after the next room shown is that room's")
	chars.free()

func make_room() -> Array:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var stream := XmlStream.new()
	stream.listen(link)
	stream.movement_seen.connect(func(element: Dictionary) -> void: RoomOccupantsHints.movement_seen(occupants, element))
	var centre := Vector3(32, 0, -16)
	occupants.set_anchor(centre)
	occupants.doors = {
		"north": centre + Vector3(0, 0, -7.4), "south": centre + Vector3(0, 0, 7.4),
		"east": centre + Vector3(7.4, 0, 0), "west": centre + Vector3(-7.4, 0, 0),
	}
	link.receive('Room.Info {"name":"Market Square"}')
	link.receive("Room.Chars.Set []")
	return [link, chars, occupants, stream]

func free_room(made: Array) -> void:
	(made[2] as RoomOccupants).queue_free()
	await process_frame
	for node: Object in [made[3], made[1], made[0]]:
		node.free()

## MUME's text, as MMapper relays it.
## A line about coming or going, as MMapper sends it: a move_in or move_out element with the side and the verb.
func say(link: MumeLink, text: String) -> void:
	var arrived := RegEx.create_from_string("^(.+) has arrived from (?:the )?(\\w+)\\.$").search(text)
	var left := RegEx.create_from_string("^(.+) (leaves|swims|flies) (\\w+)\\.$").search(text)
	var tag: String = "move_in" if arrived != null else "move_out"
	var name: String = (arrived.get_string(1) if arrived != null else left.get_string(1))
	var side: String = (arrived.get_string(2) if arrived != null else left.get_string(3))
	var verb: String = "arrives" if arrived != null else left.get_string(2)
	link.receive(('MMapper.Xml.Element {"tag":"%s","category":"movement","text":"%s","direction":"%s","verb":"%s",' +
		'"children":[{"tag":"character","category":"entity","text":"%s"}]}') % [tag, text, side, verb, name])

func walk_checks() -> void:
	var made: Array = make_room()
	var link: MumeLink = made[0]
	var chars: RoomChars = made[1]
	var occupants: RoomOccupants = made[2]

	# 11:09:33: the Add, then the line.
	link.receive('Room.Chars.Add {"id":3,"name":"old man","position":"standing","type":"npc"}')
	var old_man: EntityView = occupants.views[3]
	say(link, "An old man has arrived from the north.")
	var spot: Vector3 = occupants.stand_point(3, chars.occupants[3])
	check(old_man.position.distance_to(occupants.doors["north"]) < 0.01, "an old man arriving from the north starts at the north door")
	check(old_man.target_position.distance_to(spot) < 0.05, "and walks to his place")
	check(old_man.fade > 0.9, "out of sight at the door: %.2f" % old_man.fade)
	var seconds: float = occupants.entrance_seconds(occupants.doors["north"], spot)
	check(seconds >= RoomOccupants.ENTRANCE_LEAST and seconds <= RoomOccupants.ENTRANCE_MOST and seconds < 1.0,
		"brisk walk under a second, not multi-second stroll: %.2f s" % seconds)
	await create_timer(RoomOccupants.FADE_SECONDS + 0.1).timeout
	check(is_zero_approx(old_man.fade) and old_man.motion != null and old_man.motion.is_running(),
		"in sight once through it, still walking: %.2f" % old_man.fade)
	await wait_for(old_man)
	check(old_man.position.distance_to(spot) < 0.05, "and there")

	link.receive("Room.Chars.Remove 3")
	say(link, "An old man leaves north.")
	check(is_instance_valid(old_man) and old_man.target_position.distance_to(occupants.doors["north"]) < 0.01,
		"leaving north, he walks to the north door")
	await create_timer(0.15).timeout
	timing_check(is_instance_valid(old_man) and old_man.fade < 0.5, "in sight on the way: %.2f" % old_man.fade)
	await wait_for(old_man)
	check(not is_instance_valid(old_man) or old_man.is_queued_for_deletion(), "and gone at it")

	# 11:14:22 and 11:14:52: the room filled and emptied by Sets, each with its line after it.
	link.receive('Room.Chars.Set [{"id":1,"name":"Dúnadan soldier","position":"standing","type":"npc"}]')
	check(occupants.views.has(1), "a soldier coming into the empty room is drawn")
	var soldier: EntityView = occupants.views[1]
	say(link, "A Dúnadan soldier has arrived from the east.")
	check(soldier.position.distance_to(occupants.doors["east"]) < 0.01, "walking in from the east, not popping up")
	await wait_for(soldier)
	link.receive("Room.Chars.Set []")
	say(link, "A Dúnadan soldier leaves south.")
	check(is_instance_valid(soldier) and not soldier.is_queued_for_deletion()
		and soldier.target_position.distance_to(occupants.doors["south"]) < 0.01, "and out by the south, not vanishing")
	await wait_for(soldier)

	# No line at all: a short fade where it stands, in and out.
	link.receive('Room.Chars.Add {"id":7,"name":"little dog","position":"standing","type":"npc"}')
	var dog: EntityView = occupants.views[7]
	check(dog.position.distance_to(occupants.stand_point(7, chars.occupants[7])) < 0.01 and dog.fade > 0.9,
		"with no line, a dog comes into sight where it stands")
	await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS + 0.1).timeout
	check(is_zero_approx(dog.fade), "and is whole after a moment")
	var stood: Vector3 = dog.position
	link.receive("Room.Chars.Remove 7")
	await create_timer(RoomOccupants.LATE_HINT_SECONDS + 0.2).timeout
	check(is_instance_valid(dog) and dog.position.distance_to(stood) < 0.01 and dog.fade > 0.0, "and goes out of sight there")
	await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS).timeout
	check(not is_instance_valid(dog) or dog.is_queued_for_deletion(), "and is taken away then")

	await rapid_reentry_checks()
	await free_room(made)

func rapid_reentry_checks() -> void:
	var made: Array = make_room()
	var link: MumeLink = made[0]
	var occupants: RoomOccupants = made[2]
	link.receive('Room.Chars.Add {"id":10,"name":"Idwar","position":"standing","type":"player"}')
	say(link, "Idwar has arrived from the south.")
	var first: EntityView = occupants.views[10]
	await wait_for(first)
	link.receive("Room.Chars.Remove 10")
	say(link, "Idwar leaves south.")
	check(is_instance_valid(first) and not first.is_queued_for_deletion(), "first copy starts walking out south")
	link.receive('Room.Chars.Add {"id":11,"name":"Idwar","position":"standing","type":"player"}')
	say(link, "Idwar has arrived from the south.")
	var second: EntityView = occupants.views[11]
	check(not is_instance_valid(first) or first.is_queued_for_deletion(),
		"rapid re-entry retires the departing copy instead of duplicating the player")
	check(is_instance_valid(second) and not second.is_queued_for_deletion() and occupants.departing.is_empty(),
		"only the returning player figure remains active")
	await wait_for(second)
	link.receive("Room.Chars.Remove 11")
	link.receive('Room.Chars.Add {"id":12,"name":"Idwar","position":"standing","type":"player"}')
	var third: EntityView = occupants.views[12]
	check(not is_instance_valid(second) or second.is_queued_for_deletion(),
		"unrouted rapid Remove then Add also retires the departing copy")
	check(is_instance_valid(third) and not third.is_queued_for_deletion() and occupants.departing.is_empty(),
		"and leaves only the third copy active")
	link.receive("Room.Chars.Remove 12")
	say(link, "Idwar leaves south.")
	link.receive('Room.Chars.Add {"id":13,"name":"Idwar","position":"standing","type":"player"}')
	say(link, "Idwar has arrived from the south.")
	var fourth: EntityView = occupants.views[13]
	check(not is_instance_valid(third) or third.is_queued_for_deletion(),
		"second out-then-in cycle also retires the departing copy")
	await wait_for(fourth)
	check(is_instance_valid(fourth) and not fourth.is_queued_for_deletion(), "returning player reaches their spot")
	link.receive('Room.Chars.Set [{"id":20,"name":"Bereg","position":"riding","riding":21,"type":"player"},'
		+ '{"id":21,"name":"horse","position":"standing","type":"npc"}]')
	var rider_first: EntityView = occupants.views[20]
	var mount_first: EntityView = occupants.views[21]
	link.receive("Room.Chars.Remove 20")
	link.receive("Room.Chars.Remove 21")
	say(link, "Bereg leaves south.")
	check(is_instance_valid(mount_first) and not mount_first.is_queued_for_deletion(),
		"mounted pair starts walking out south")
	link.receive('Room.Chars.Add {"id":22,"name":"Bereg","position":"riding","riding":23,"type":"player"}')
	link.receive('Room.Chars.Add {"id":23,"name":"horse","position":"standing","type":"npc"}')
	say(link, "Bereg has arrived from the south.")
	check((not is_instance_valid(mount_first) or mount_first.is_queued_for_deletion())
		and (not is_instance_valid(rider_first) or rider_first.is_queued_for_deletion()),
		"rapid mounted re-entry retires both departing rider and mount")
	check(not occupants.departing.any(func(entry: Dictionary) -> bool: return "bereg" in (entry["names"] as Array))
		and occupants.views.has(22) and occupants.views.has(23),
		"and only the returning mounted pair remains")
	await free_room(made)

## A figure whose body comes a few frames late walks in once it has it, rather than unseen.
func body_checks() -> void:
	var made: Array = make_room()
	var link: MumeLink = made[0]
	var chars: RoomChars = made[1]
	var occupants: RoomOccupants = made[2]
	occupants.bodies_per_frame = 0
	link.receive('Room.Chars.Add {"id":4,"name":"townsman","position":"standing","type":"npc"}')
	say(link, "A townsman has arrived from the west.")
	var townsman: EntityView = occupants.views[4]
	check(not townsman.has_body() and occupants._entering.get(4, "?") == "west"
		and not (townsman.motion != null and townsman.motion.is_running()),
		"with no body yet, a townsman waits at the west door: %s" % [occupants._entering])
	check(townsman.position.distance_to(occupants.doors["west"]) < 0.01, "out of sight there")
	occupants.bodies_per_frame = 2
	for frame: int in range(30):
		await process_frame
		if townsman.has_body():
			break
	check(townsman.has_body() and not occupants._entering.has(4), "its body comes")
	check(townsman.motion != null and townsman.motion.is_running()
		and townsman.target_position.distance_to(occupants.stand_point(4, chars.occupants[4])) < 0.05,
		"and then it walks in")
	occupants.bodies_per_frame = 0
	link.receive('Room.Chars.Add {"id":5,"name":"shepherd","position":"standing","type":"npc"}')
	say(link, "A shepherd has arrived from the east.")
	var shepherd: EntityView = occupants.views[5]
	check(not shepherd.has_body() and is_equal_approx(shepherd.fade, 1.0), "a shepherd waits unseen for a body")
	RoomOccupantsBodies.refresh_appearance(occupants, MobDatabase.key_of("shepherd"))
	check(shepherd.has_body(), "a look refreshed meanwhile gives the body")
	check(shepherd.motion != null and shepherd.motion.is_running(), "and the shepherd walks in")
	await create_timer(RoomOccupants.FADE_SECONDS + 0.5).timeout
	check(is_zero_approx(shepherd.fade), "and is seen: %.2f" % shepherd.fade)
	await free_room(made)

## Until a figure has finished walking, or has been freed at the end of its walk.
func wait_for(view: EntityView) -> void:
	var until: int = Time.get_ticks_msec() + int((RoomOccupants.ENTRANCE_MOST + 1.0) * 1000.0)
	while Time.get_ticks_msec() < until:
		if not is_instance_valid(view) or view.motion == null or not view.motion.is_running():
			return
		await process_frame
