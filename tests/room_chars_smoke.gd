# tier: fast
extends "res://tests/test_support.gd"

# Checks the room's observed population: decoding MUME's four Room.Chars messages off the
# wire, the naming rules a nameplate depends on, how figures are placed around the room,
# which way they walk in and out, and the plate's own size correction.

func _initialize() -> void:
	call_deferred("run")

const RIDERS: int = 30

var failed: bool = false

## A failed check is reported and the test runs on to its end, which gives the verdict (as creatures_smoke): ending
## it here left awaited checks running on in the shared runner after the verdict, on nodes the runner had freed.
func run() -> void:
	protocol_checks()
	naming_checks()
	mount_checks()
	look_checks()
	change_checks()
	worded_mount_checks()
	await layout_checks()
	await direction_checks()
	await pairing_checks()
	await plate_checks()
	print("room chars smoke OK")
	end_test(1 if failed else 0)

## Riders and mounts as Room.Chars links them (`riding`/`driving`, as an id, a name or "you"), and
## a character that holds no weapon.
func mount_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	# The character's name is CharVitals' (RoomChars asks for it).
	var vitals := CharVitals.new()
	vitals.listen(link)
	chars.name_source = func() -> String: return vitals.character
	link.receive('Char.Name {"name":"Frodo"}')
	link.receive('Room.Chars.Set [' +
		'{"id":1,"name":"*Stolb*","type":"enemy","position":"riding","riding":2},' +
		'{"id":2,"name":"a hungry warg","type":"npc","position":"standing"},' +
		'{"id":3,"name":"a pony","type":"npc","driving":4},' +
		'{"id":4,"name":"Pippin","type":"neutral","position":"riding"},' +
		'{"id":5,"name":"a trained horse","type":"npc","riding":"you"},' +
		'{"id":6,"name":"a burly orc","type":"npc","weapon":false,"riding":null},' +
		'{"id":7,"name":"Sam","type":"neutral","riding":"a black horse"},' +
		'{"id":8,"name":"a black horse","type":"npc","weapon":"a whip"}]')
	check(chars.mount_of(1) == 2 and chars.rider_of(2) == 1, "a rider's own link names its mount by id")
	check(chars.mount_of(4) == 3 and chars.rider_of(3) == 4,
		"a link carried by the mount is read the right way round by who is riding")
	check(chars.mount_of(7) == 8 and chars.rider_of(8) == 7, "a link by name")
	check(chars.own_mount() == 5 and chars.is_own_mount(5) and chars.rider_of(5) == -1,
		"a link naming the player is the player's own mount")
	check(not chars.is_own_mount(2) and chars.mount_of(6) == -1 and chars.rider_of(6) == -1,
		"and nobody else is paired")
	check(RoomChars.unarmed(chars.occupants[6]) and not RoomChars.unarmed(chars.occupants[8])
		and not RoomChars.unarmed(chars.occupants[1]), "weapon false is unarmed; a weapon or nothing said is not")
	link.receive('Room.Chars.Update {"id":1,"riding":null,"position":"standing"}')
	check(chars.mount_of(1) == -1 and chars.rider_of(2) == -1, "getting off ends the pair")
	link.receive('Room.Chars.Update {"id":5,"riding":null}')
	link.receive('Room.Chars.Update {"id":2,"riding":"Frodo"}')
	check(chars.own_mount() == 2, "the player's own name in a link is the player too")
	link.receive("Room.Chars.Remove 2")
	check(chars.own_mount() == -1, "and the mount leaving ends it")
	vitals.free()
	chars.free()
	link.free()

func change_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var told: Array[Array] = []
	chars.people_changed.connect(func() -> void: told.append(chars.order.duplicate()))
	for said: Array in [
			['Room.Chars.Set [{"id":2,"name":"an orc"},{"id":3,"name":"an orc"}]', [2, 3]],
			['Room.Chars.Set [{"id":3,"name":"an orc"},{"id":2,"name":"an orc"}]', [3, 2]],
			['Room.Chars.Set [{"id":4,"name":"a troll"},{"id":2,"name":"an orc","position":"resting"}]', [4, 2]],
			['Room.Chars.Add {"id":5,"name":"a warg"}', [4, 2, 5]],
			['Room.Chars.Update {"id":5,"position":"resting"}', [4, 2, 5]],
			["Room.Chars.Remove 4", [2, 5]]]:
		told.clear()
		link.receive(said[0])
		check(told.size() == 1 and told[0] == said[1], "%s says once that the people changed, when all of it is known: %s" % [said[0], told])
	told.clear()
	link.receive('Room.Chars.Update {"id":5,"position":"resting"}')
	check(told.is_empty(), "and nothing changed says nothing")
	chars.free()
	link.free()

func worded_mount_checks() -> void:
	var chars := RoomChars.new()
	var people: Array[Dictionary] = []
	for index: int in range(RIDERS):
		people.append({"id": 100 + index, "name": "*an Orc*", "desc": "*an Orc* is here, riding a hungry warg."})
	for index: int in range(RIDERS):
		people.append({"id": 200 + index, "name": "a hungry warg", "desc": "A hungry warg is standing here, ridden by *an Orc*."})
	chars.apply_set(people)
	var expected: Dictionary[int, int] = {}
	for index: int in range(RIDERS):
		expected[100 + index] = 200 + index
	var pairs: Dictionary[int, int] = chars.mount_pairs()
	check(pairs == expected, "%d riders and as many mounts told by words: each rider its own mount, in MUME's order: %s" % [RIDERS, pairs])
	chars.apply_update({"id": 100, "fighting": 101})
	check(is_same(chars.mount_pairs(), pairs), "a blow does not have the pairs worked out again")
	chars.apply_remove(100)
	check(not chars.mount_pairs().has(100) and chars.mount_pairs().size() == RIDERS - 1, "a rider gone rides nothing: %s" % [chars.mount_pairs()])
	chars.apply_remove(201)
	check(not 201 in chars.mount_pairs().values(), "and a mount gone is nobody's")
	chars.apply_add({"id": 300, "name": "a white horse", "desc": "A white horse is standing here, ridden by you."})
	check(chars.own_mount() == 300, "one the player comes in on is the player's own")
	chars.apply_update({"id": 300, "name": "a grey horse", "desc": "A grey horse is standing here."})
	check(chars.own_mount() == -1, "until the player gets off")
	chars.free()

func look_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var said: Array[String] = []
	chars.occupants_reset.connect(func() -> void: said.append("reset"))
	chars.occupant_added.connect(func(id: int, _mob: Dictionary) -> void: said.append("added %d" % id))
	chars.occupant_updated.connect(func(id: int, _mob: Dictionary, _changed: PackedStringArray) -> void: said.append("updated %d" % id))
	chars.occupant_removed.connect(func(id: int, _mob: Dictionary) -> void: said.append("removed %d" % id))
	var people: String = '{"id":2,"name":"an orc","fighting":"you"},{"id":3,"name":"a warg"}'
	var hears: Callable = func(room: String, list: String) -> Array[String]:
		said.clear()
		link.receive("Room.Info " + room)
		link.receive("Room.Chars.Set [%s]" % list)
		return said.duplicate()
	var here: String = '{"id":705,"name":"Market Square"}'
	check(hears.call(here, people) == ["reset"], "the first room is a reset")
	check(hears.call(here, people).is_empty(), "a look with nothing changed says nothing: %s" % [said])
	check(hears.call(here, '{"id":4,"name":"a troll"},{"id":3,"name":"a warg","position":"resting"}') == ["removed 2", "added 4", "updated 3"],
		"a look says who left, came and changed: %s" % [said])
	check(chars.order == [4, 3], "and MUME's order is the look's: %s" % [chars.order])
	var next: String = '{"id":706,"name":"Market Square"}'
	check(hears.call(next, people) == ["reset"], "a room of the same name is another room")
	check(hears.call(here, people) == ["reset"], "and one with the same people in it too")
	link.receive("Room.Info " + next)
	check(hears.call(here, people) == ["reset"], "there and back with no people told between is a reset")
	check(hears.call('{"name":"Market Square"}', people) == ["reset"], "a room without an id is a reset")
	check(hears.call('{"name":"Market Square"}', people) == ["reset"], "and again")
	check(hears.call('{"id":0,"name":"Market Square"}', people) == ["reset"], "the id 0 is no room: a reset")
	check(hears.call('{"id":0,"name":"Market Square"}', people) == ["reset"], "and the next room told as 0 is another")
	hears.call(here, people)
	link.link_state_changed.emit("disconnected")
	check(hears.call(here, people) == ["reset"], "the same room after the link was lost is a reset")
	chars.free()
	link.free()

## Frames are fed through MumeLink rather than called directly, because the payload shapes
## are the point: three of the four messages are objects or arrays and one is a bare number.
func protocol_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)

	var added: Array[int] = []
	var updated: Array = []
	var removed: Array[int] = []
	var resets: Array[int] = []
	chars.occupant_added.connect(func(id: int, _mob: Dictionary) -> void: added.append(id))
	chars.occupant_updated.connect(func(id: int, _mob: Dictionary, changed: PackedStringArray) -> void:
		updated.append([id, changed]))
	chars.occupant_removed.connect(func(id: int, _mob: Dictionary) -> void: removed.append(id))
	chars.occupants_reset.connect(func() -> void: resets.append(1))

	link.receive('Room.Chars.Set [{"id":2,"name":"a dirty uruk","position":"standing"},' +
		'{"id":3,"name":"*an Orc*","position":"standing"}]')
	check(chars.occupants.size() == 2, "a Set payload is an array of characters")
	check(resets.size() == 1 and added.is_empty(), "a Set replaces the room rather than announcing arrivals")

	link.receive('Room.Chars.Add {"id":4,"name":"an angry troll","position":"standing","fighting":"you"}')
	check(added == [4] and chars.occupants.size() == 3, "an Add is a single character object")

	link.receive('Room.Chars.Update {"id":4,"position":"sleeping"}')
	check(updated.size() == 1, "an update is reported")
	check(updated[0][1] == PackedStringArray(["position"]), "and names only the field that moved")
	check(str(chars.occupants[4]["name"]) == "an angry troll", "fields absent from an update are kept")
	check(RoomChars.fights_you(chars.occupants[4]), "including the one it is fighting")

	link.receive('Room.Chars.Update {"id":4,"position":"sleeping"}')
	check(updated.size() == 1, "an update that changes nothing is not reported")

	# MUME sends the id on its own here, with no object and usually a trailing space.
	link.receive("Room.Chars.Remove 4 ")
	check(removed == [4] and not chars.occupants.has(4), "a Remove payload is a bare number")

	# Cleared fields are sent as false and null rather than being left out, so they are
	# stored: absent has to keep meaning "unchanged".
	link.receive('Room.Chars.Add {"id":7,"name":"a guard","weapon":false,"fighting":null}')
	check(chars.occupants[7]["weapon"] == false, "a weapon MUME cleared is stored as false")
	check(RoomChars.weapon(chars.occupants[7]).is_empty(), "and reads as no weapon")
	check(not RoomChars.in_combat(chars.occupants[7]), "a null fighting target is not a fight")

	# `fighting` (and a mount link) is an id, a name or null, and an update may change it from one kind to
	# another: comparing a number with a String is a script error in GDScript, so the kinds are told apart first.
	var before: int = updated.size()
	link.receive('Room.Chars.Add {"id":9,"name":"a big orc","fighting":3,"weapon":false}')
	link.receive('Room.Chars.Update {"id":9,"fighting":"you"}')
	check(updated.size() == before + 1 and updated[-1][1] == PackedStringArray(["fighting"])
		and RoomChars.fights_you(chars.occupants[9]), "fighting changes from an id to \"you\"")
	link.receive('Room.Chars.Update {"id":9,"fighting":2,"weapon":"a scimitar"}')
	check(updated.size() == before + 2 and updated[-1][1] == PackedStringArray(["fighting", "weapon"])
		and int(chars.occupants[9]["fighting"]) == 2 and RoomChars.weapon(chars.occupants[9]) == "a scimitar",
		"and back to an id; a weapon from false to its name")
	link.receive('Room.Chars.Update {"id":9,"fighting":2.0,"weapon":"a scimitar"}')
	check(updated.size() == before + 2, "the same id again, as JSON's float, is no change")
	link.receive('Room.Chars.Update {"id":9,"fighting":null,"labels":["one"]}')
	link.receive('Room.Chars.Update {"id":9,"labels":"one"}')
	check(updated.size() == before + 4 and chars.occupants[9]["fighting"] == null and chars.occupants[9]["labels"] == "one",
		"to null, and labels from an array to a word")
	link.receive("Room.Chars.Remove 9")

	link.receive('Room.Chars.Add {"id":8,"name":"a scout","flags":["invisible","undead"]}')
	check(chars.occupants[8]["flags"] == PackedStringArray(["invisible", "undead"]),
		"flags arrive as an array of strings")

	# type is MUME's own classification, and is better evidence than the asterisks.
	link.receive('Room.Chars.Add {"id":12,"name":"a hunting warg","type":"npc"}')
	check(RoomChars.kind(chars.occupants[12]) == RoomChars.TYPE_NPC, "a type is kept")
	check(not RoomChars.is_player(chars.occupants[12]), "and settles what is a player")
	link.receive('Room.Chars.Add {"id":13,"name":"Gandalf","type":"ally"}')
	check(RoomChars.is_player(chars.occupants[13]), "an ally is a player even without asterisks")

	# fighting may name a target or give the id of another character in the room.
	link.receive('Room.Chars.Add {"id":14,"name":"a warg","fighting":13}')
	check(RoomChars.in_combat(chars.occupants[14]), "a fight named by id is still a fight")
	check(not RoomChars.fights_you(chars.occupants[14]), "and is not a fight with you")

	link.receive('Room.Chars.Add {"id":0,"name":"nobody"}')
	check(not chars.occupants.has(0), "a character without a usable id is refused")

	# A client that subscribes mid-room can be told about someone it never saw arrive.
	link.receive('Room.Chars.Update {"id":11,"name":"a lithe orc"}')
	check(chars.occupants.has(11) and added.back() == 11, "an update for a stranger is an arrival")

	chars.free()
	link.free()

func naming_checks() -> void:
	check(RoomChars.title({"name": "a renegade uruk"}) == "Renegade uruk", "the article is dropped")
	check(RoomChars.title({"name": "*Fallout*"}) == "Fallout", "a player loses their asterisks")
	check(RoomChars.is_player({"name": "*an Orc*"}), "asterisks mark a player")
	check(not RoomChars.is_player({"name": "an angry troll"}), "a mob has none")
	check(RoomChars.fights_you({"fighting": "you"}), "fighting you is recognised")
	check(not RoomChars.fights_you({"fighting": "a mother eagle"}), "fighting someone else is not")
	check(RoomChars.in_combat({"fighting": "a mother eagle"}), "but it is still a fight")

	var long: String = RoomChars.title({"name": "a large spotted mountain lion"})
	check(long.ends_with("…"), "an overlong name is cut")
	check(long.length() <= RoomChars.TITLE_LIMIT + 1, "to something a nameplate can hold")
	check(" " in long and not long.begins_with(" "), "at a word boundary where there is one")

	# The body is chosen by name, so the same creature looks the same in every session.
	check(RoomChars.identity({"name": "a dirty uruk"}) == RoomChars.identity({"name": "the dirty uruk"}),
		"identity ignores the article MUME happens to use")

func layout_checks() -> void:
	var chars := RoomChars.new()
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var centre := Vector3(32.0, 0.0, -16.0)
	occupants.set_anchor(centre)

	chars.apply_set([
		{"id": 2, "name": "a dirty uruk", "position": "standing"},
		{"id": 3, "name": "a renegade uruk", "position": "standing"},
		{"id": 5, "name": "*an Orc*", "position": "sleeping"},
	])
	await process_frame
	check(occupants.views.size() == 3, "every occupant gets a figure")

	for id: int in occupants.views:
		var offset: Vector3 = (occupants.views[id] as EntityView).position - centre
		check(offset.length() < Grid.SIZE / 2.0, "figures stand inside the room")
		check(offset.length() > 1.5, "and not on top of the player at its centre")

	# An update reaches the existing figure rather than building a new one.
	chars.apply_update({"id": 3, "position": "sleeping", "fighting": "you"})
	await process_frame
	check(occupants.views.size() == 3, "an update does not add a body")
	chars.apply_update({"id": 3, "name": "an angry renegade uruk"})
	await process_frame
	check(occupants.views.has(3), "nor does a rename replace one")

	# MUME renumbers the room when someone leaves, and the crowd follows its numbers: the people
	# after the one who left move up. The uruks are one line whatever their adjectives, so the
	# renamed renegade keeps its place in it rather than going to the back as a new kind of creature.
	check(occupants.slots[2] == 0 and occupants.slots[3] == 1 and occupants.slots[5] == 2,
		"the two uruks stand together, in MUME's order, before the orc: %s" % str(occupants.slots))
	chars.apply_remove(2)
	await process_frame
	check(not occupants.views.has(2), "someone who leaves is taken away")
	check(occupants.slots[3] == 0 and occupants.slots[5] == 1,
		"the people after them move up, a renamed uruk still first in its line: %s" % str(occupants.slots))

	# Re-anchoring is what happens on every move; nobody should end up in the old room.
	var moved := Vector3(-48.0, 4.6, 80.0)
	occupants.set_anchor(moved)
	await process_frame
	for id: int in occupants.views:
		check(((occupants.views[id] as EntityView).position - moved).length() < Grid.SIZE / 2.0,
			"a move brings the crowd along")

	chars.name_source = func() -> String: return "Boromir"
	chars.apply_add({"id": 9, "name": "Boromir", "position": "standing"})
	await process_frame
	check(not occupants.views.has(9), "the player is not drawn a second time in their own room")

	occupants.queue_free()
	chars.free()

## Arrivals come in through the side MUME named and departures leave through it, whichever of
## the two messages -- the Room.Chars change or the move_in / move_out line -- comes first.
func direction_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var stream := XmlStream.new()
	stream.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	stream.movement_seen.connect(func(element: Dictionary) -> void: RoomOccupantsHints.movement_seen(occupants, element))
	var centre := Vector3(32, 0, -16)
	occupants.set_anchor(centre)
	occupants.doors = {
		"north": centre + Vector3(0, 0, -7.4), "south": centre + Vector3(0, 0, 7.4),
		"east": centre + Vector3(7.4, 0, 0), "west": centre + Vector3(-7.4, 0, 0),
		"up": centre + Vector3(5.6, 0, 4.5),
	}
	chars.apply_set([])

	# The usual order for an arrival: MUME moves the character in, then says where from.
	link.receive('Room.Chars.Add {"id":21,"name":"a scholar","type":"npc"}')
	link.receive('MMapper.Xml.Element {"tag":"move_in","category":"movement",' +
		'"text":"A scholar has arrived from the west.","direction":"west",' +
		'"children":[{"tag":"character","category":"entity","text":"A scholar"}]}')
	var scholar: EntityView = occupants.views[21]
	check(scholar.position.distance_to(occupants.doors["west"]) < 0.01, "a scholar arriving from the west starts at the west door")
	await wait_for(scholar)
	check(scholar.position.distance_to(occupants.stand_point(21, chars.occupants[21])) < 0.05, "and walks to its place")

	# The other order: the line first, then the arrival it describes.
	link.receive('MMapper.Xml.Element {"tag":"move_in","category":"movement",' +
		'"text":"Tundur the Lamplighter has arrived from the north.","direction":"north",' +
		'"children":[{"tag":"character","category":"entity","text":"Tundur the Lamplighter"}]}')
	link.receive('Room.Chars.Add {"id":22,"name":"Tundur the Lamplighter","type":"npc"}')
	check((occupants.views[22] as EntityView).position.distance_to(occupants.doors["north"]) < 0.01,
		"a word that came first is kept for the arrival it describes")

	# MUME's own dir attribute is taken where MUME states one, and up comes from the stairwell.
	link.receive('Room.Chars.Add {"id":23,"name":"a dwarf","type":"npc"}')
	link.receive('MMapper.Xml.Element {"tag":"move_in","category":"movement",' +
		'"text":"A dwarf has arrived from above.","attributes":{"dir":"up"},' +
		'"children":[{"tag":"character","category":"entity","text":"A dwarf"}]}')
	check((occupants.views[23] as EntityView).position.distance_to(occupants.doors["up"]) < 0.01,
		"an arrival from above comes down the stairwell")

	# A departure: the line comes first, and the Remove walks the figure out through that side.
	await wait_for(occupants.views[22])
	link.receive('MMapper.Xml.Element {"tag":"move_out","category":"movement",' +
		'"text":"Tundur the Lamplighter leaves east.","direction":"east",' +
		'"children":[{"tag":"character","category":"entity","text":"Tundur the Lamplighter"}]}')
	var tundur: EntityView = occupants.views[22]
	link.receive("Room.Chars.Remove 22")
	check(is_instance_valid(tundur) and tundur.target_position.distance_to(occupants.doors["east"]) < 0.01,
		"someone leaving east walks to the east door")
	await wait_for(tundur)
	check(not is_instance_valid(tundur) or tundur.is_queued_for_deletion(), "and is gone once through it")

	# And in the other order: removed first, then told which way, and turned towards it.
	var scholar_view: EntityView = occupants.views[21]
	link.receive("Room.Chars.Remove 21")
	link.receive('MMapper.Xml.Element {"tag":"move_out","category":"movement",' +
		'"text":"A scholar leaves south.","direction":"south",' +
		'"children":[{"tag":"character","category":"entity","text":"A scholar"}]}')
	check(is_instance_valid(scholar_view) and scholar_view.target_position.distance_to(occupants.doors["south"]) < 0.01,
		"a figure already walking out is sent through the side it was said to leave by")

	# Nobody said which way: no side is invented. It comes into sight where it is to stand (FIX.26, the user: "no
	# direction known: a short fade").
	link.receive('Room.Chars.Add {"id":24,"name":"an old man","type":"npc"}')
	var old_man: EntityView = occupants.views[24]
	check(old_man.position.distance_to(occupants.stand_point(24, chars.occupants[24])) < 0.01 and old_man.fade > 0.5,
		"with no direction an arrival fades in where it stands: %.2f" % old_man.fade)
	link.receive('MMapper.Xml.Element {"tag":"move_out","category":"movement",' +
		'"text":"An old man leaves with a sigh.",' +
		'"children":[{"tag":"character","category":"entity","text":"An old man"}]}')
	check(occupants._hints.is_empty(), "a departure line without a direction leaves nothing waiting")
	check(RoomOccupants.movement_direction({"tag": "move_in", "direction": "sideways"}).is_empty(),
		"only the six directions are accepted")
	occupants.queue_free()
	stream.free()
	chars.free()
	link.free()

## FIX.13, the client's half: a line naming nobody, group labels, a line coming late, and fleeing.
func pairing_checks() -> void:
	var link := MumeLink.new()
	var chars := RoomChars.new()
	chars.listen(link)
	var stream := XmlStream.new()
	stream.listen(link)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	stream.movement_seen.connect(func(element: Dictionary) -> void: RoomOccupantsHints.movement_seen(occupants, element))
	var centre := Vector3(32, 0, -16)
	occupants.set_anchor(centre)
	occupants.doors = {
		"north": centre + Vector3(0, 0, -7.4), "south": centre + Vector3(0, 0, 7.4),
		"east": centre + Vector3(7.4, 0, 0), "west": centre + Vector3(-7.4, 0, 0),
	}
	var leaves: Callable = func(text: String, direction: String, named: String) -> void:
		var children: String = ',"children":[{"tag":"character","category":"entity","text":"%s"}]' % named \
			if not named.is_empty() else ""
		link.receive('MMapper.Xml.Element {"tag":"move_out","category":"movement","text":"%s","direction":"%s"%s}' % [
			text, direction, children])
	var arrives: Callable = func(text: String, direction: String) -> void:
		link.receive('MMapper.Xml.Element {"tag":"move_in","category":"movement","text":"%s","direction":"%s"}' % [
			text, direction])

	# 2. Names are matched without group labels, player asterisks, articles or case.
	check(RoomOccupants.match_name("*Buh* (buh)") == "buh", "a player's group label and asterisks are off: %s" % RoomOccupants.match_name("*Buh* (buh)"))
	check(RoomOccupants.match_name("(buh) Buh") == "buh" and RoomOccupants.match_name("A Dirty Uruk [K]") == "dirty uruk",
		"a label before the name or in square brackets too, and the article")
	check(RoomOccupants.who({"name": "a dirty uruk"}) == RoomOccupants.match_name("The dirty uruk (k)"), "Room.Chars' name and a line's agree")
	chars.apply_set([{"id": 40, "name": "Buh", "type": "player"}, {"id": 41, "name": "a dirty uruk", "type": "npc"}])
	var buh: EntityView = occupants.views[40]
	leaves.call("*Buh* (buh) leaves west.", "west", "*Buh* (buh)")
	link.receive("Room.Chars.Remove 40")
	check(is_instance_valid(buh) and buh.target_position.distance_to(occupants.doors["west"]) < 0.01,
		"a line naming \"*Buh* (buh)\" sends Room.Chars' Buh out west")

	# 1. A line naming nobody: with one figure in the room it can only mean that one.
	var uruk: EntityView = occupants.views[41]
	leaves.call("Someone leaves east.", "east", "")
	check(occupants._hints.size() == 1 and occupants._hints[0]["who"] == "dirty uruk",
		"a nameless departure with one figure in the room is that figure's: %s" % [occupants._hints])
	link.receive("Room.Chars.Remove 41")
	check(is_instance_valid(uruk) and uruk.target_position.distance_to(occupants.doors["east"]) < 0.01, "and it leaves east")
	await wait_for(uruk)
	# With two in the room it is nobody's, and neither is sent by it.
	chars.apply_set([{"id": 42, "name": "a hill troll", "type": "npc"}, {"id": 43, "name": "a cave troll", "type": "npc"}])
	var hill: EntityView = occupants.views[42]
	var start: Vector3 = hill.position
	var nearest: Vector3 = occupants.door_point(42, chars.occupants[42])
	leaves.call("Someone leaves %s." % farthest(occupants, nearest), farthest(occupants, nearest), "")
	check(occupants._hints.is_empty(), "a nameless departure with two in the room is dropped")
	link.receive("Room.Chars.Remove 42")
	check(is_instance_valid(hill) and hill.position.distance_to(start) < 0.01 and hill.target_position.distance_to(start) < 0.01,
		"and a troll's Remove after it is not sent by it, but waits for its own line")
	await create_timer(RoomOccupants.LATE_HINT_SECONDS + 0.1).timeout
	# With no line in the wait nobody knows which way it went: it fades where it stands (FIX.26).
	check(is_instance_valid(hill) and hill.position.distance_to(start) < 0.01 and hill.fade > 0.0,
		"then fades out where it stands, walking to no side made up for it")
	await wait_for(hill)
	# Arrivals: the one walking in unrouted is the only one a nameless line can mean; two are nobody.
	link.receive('Room.Chars.Add {"id":44,"name":"a stray dog","type":"npc"}')
	arrives.call("Something has arrived from the south.", "south")
	check((occupants.views[44] as EntityView).position.distance_to(occupants.doors["south"]) < 0.01,
		"a nameless arrival with one figure walking in is that figure's")
	await wait_for(occupants.views[44])
	link.receive('Room.Chars.Add {"id":45,"name":"a black cat","type":"npc"}')
	link.receive('Room.Chars.Add {"id":46,"name":"a white cat","type":"npc"}')
	var black: Vector3 = (occupants.views[45] as EntityView).position
	var white: Vector3 = (occupants.views[46] as EntityView).position
	arrives.call("Something has arrived from the west.", "west")
	check((occupants.views[45] as EntityView).position.distance_to(black) < 0.01
		and (occupants.views[46] as EntityView).position.distance_to(white) < 0.01 and occupants._hints.is_empty(),
		"with two walking in, a nameless arrival sends neither")

	# 3. A line coming after the Remove: the figure waits a moment for it, and one already walking
	# is re-aimed rather than walking on to the wrong wall.
	chars.apply_set([{"id": 47, "name": "a ranger", "type": "npc"}, {"id": 48, "name": "a hobbit", "type": "npc"}])
	var ranger: EntityView = occupants.views[47]
	var stood: Vector3 = ranger.position
	link.receive("Room.Chars.Remove 47")
	await create_timer(RoomOccupants.LATE_HINT_SECONDS * 0.5).timeout
	check(is_instance_valid(ranger) and ranger.position.distance_to(stood) < 0.01, "a Remove with no line yet waits where it stood")
	leaves.call("A ranger leaves south.", "south", "A ranger")
	check(is_instance_valid(ranger) and ranger.target_position.distance_to(occupants.doors["south"]) < 0.01,
		"and a line coming in the wait sends it straight to its side")
	var hobbit: EntityView = occupants.views[48]
	var bearing: Vector3 = occupants.door_point(48, chars.occupants[48])
	var side: String = farthest(occupants, bearing)
	link.receive("Room.Chars.Remove 48")
	await create_timer(RoomOccupants.LATE_HINT_SECONDS + 0.15).timeout
	check(is_instance_valid(hobbit) and not (hobbit.motion != null and hobbit.motion.is_running()) and hobbit.fade > 0.0,
		"with none in the wait it fades where it is, walking nowhere")
	leaves.call("A hobbit leaves %s." % side, side, "A hobbit")
	check(is_instance_valid(hobbit) and hobbit.target_position.distance_to(occupants.doors[side]) < 0.01,
		"and a line later still turns it to the %s door on the way: %s" % [side, hobbit.target_position if is_instance_valid(hobbit) else "gone"])
	await wait_for(hobbit)
	check(not is_instance_valid(hobbit) or hobbit.is_queued_for_deletion(), "where it goes out")

	# 5. Fleeing: others' flee carries no direction; "X leaves north." after it is paired as ever, and run.
	chars.apply_set([{"id": 49, "name": "a goblin", "type": "npc"}, {"id": 50, "name": "a wolf", "type": "npc"}])
	var goblin: EntityView = occupants.views[49]
	var wolf: EntityView = occupants.views[50]
	RoomOccupantsHints.flee_seen(occupants, {"kind": "flee", "phase": "attempt", "actor": "A goblin"})
	leaves.call("A goblin leaves north.", "north", "A goblin")
	link.receive("Room.Chars.Remove 49")
	check(is_instance_valid(goblin) and goblin.target_position.distance_to(occupants.doors["north"]) < 0.01 and goblin.hurry,
		"a goblin that tried to flee runs out north")
	leaves.call("A wolf leaves north.", "north", "A wolf")
	link.receive("Room.Chars.Remove 50")
	check(is_instance_valid(wolf) and wolf.target_position.distance_to(occupants.doors["north"]) < 0.01 and not wolf.hurry,
		"a wolf that did not walks")
	occupants.queue_free()
	stream.free()
	chars.free()
	link.free()

## The compass side whose door is farthest from `point`: a way out that cannot be mistaken for it.
func farthest(occupants: RoomOccupants, point: Vector3) -> String:
	var best: String = "north"
	for direction: String in ["north", "south", "east", "west"]:
		if occupants.doors[direction].distance_to(point) > occupants.doors[best].distance_to(point):
			best = direction
	return best

## Until a figure has finished walking, or has been freed at the end of its walk: a walk in or out is paced
## (RoomOccupants.entrance_seconds(), up to ENTRANCE_MOST) since 2026-10-03, so this waits by the clock.
func wait_for(view: EntityView) -> void:
	var until: int = Time.get_ticks_msec() + int((RoomOccupants.ENTRANCE_MOST + 1.0) * 1000.0)
	while Time.get_ticks_msec() < until:
		if not is_instance_valid(view) or view.motion == null or not view.motion.is_running():
			return
		await process_frame

func drawn_size_checks(camera: Camera3D, plate: Nameplate) -> void:
	camera.make_current()
	var screen: Vector2 = camera.get_viewport().get_visible_rect().size
	var aside: float = 0.8 * tan(deg_to_rad(camera.fov) * 0.5) * 10.0 * screen.x / screen.y
	for point: Vector3 in [Vector3(0.0, 0.0, -10.0), Vector3(aside, 0.0, -10.0)]:
		plate.global_position = point
		plate.frame(0.1)
		var line: float = float(Nameplate.FONT_SIZE) * Nameplate.PIXEL_SIZE * plate.global_transform.basis.get_scale().y
		var drawn: float = camera.unproject_position(point).distance_to(camera.unproject_position(point + camera.global_transform.basis.y * line))
		var wanted: float = plate.pixels * LabelKinds.size_factor(plate.kind) / maxf(plate.held, 0.0001)
		check(absf(drawn - wanted) < 0.02 * wanted, "a line of the plate at %s is drawn %.2f px tall, as asked: %.2f" % [str(point), drawn, wanted])
		var measured: float = LabelKinds.pixels_per_unit(camera, plate.label) * float(Nameplate.FONT_SIZE)
		check(absf(measured - drawn) < 0.02 * drawn, "the crowding measures it at the size drawn: %.2f against %.2f" % [measured, drawn])
	plate.global_position = Vector3.ZERO

func plate_checks() -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	var plate := Nameplate.new()
	root.add_child(plate)
	plate.set_title("Renegade uruk")
	await process_frame

	var near: float = plate.correction(camera, Vector3(0.0, 0.0, -10.0))
	var far: float = plate.correction(camera, Vector3(0.0, 0.0, -20.0))
	check(near > Nameplate.MIN_SCALE and far < Nameplate.MAX_SCALE, "the sample distances are unclamped")
	check(is_equal_approx(far, near * 2.0), "apparent size does not change with distance")
	check(plate.correction(camera, Vector3(0.0, 0.0, -40000.0)) == Nameplate.MAX_SCALE, "the correction is bounded far away")
	check(plate.correction(camera, Vector3(0.0, 0.0, -0.01)) == Nameplate.MIN_SCALE, "and up close")
	drawn_size_checks(camera, plate)

	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 20.0
	check(is_equal_approx(plate.correction(camera, Vector3(0.0, 0.0, -10.0)), plate.correction(camera, Vector3(0.0, 0.0, -200.0))),
		"an orthographic view has nothing to cancel")

	plate.set_title("")
	check(not plate.visible, "a figure with no name shows no plate")

	plate.queue_free()
	camera.queue_free()
