# tier: fast
extends "res://tests/test_support.gd"

const ROOM: int = 16765941
const ROOTS_LINE: String = "A small tangle of roots is here, snaring YOU."

const CRY: String = 'MMapper.Combat.Event {"actor":"a tangle of roots","kind":"death","text":"You hear a tangle of roots\'s death cry as it collapses."}'
const REST: String = 'MMapper.Combat.Event {"actor":"A tangle of roots","kind":"death","text":"A tangle of roots is dead! R.I.P."}'

var failed: bool = false
var link: MumeLink
var chars: RoomChars
var feed: CombatFeed
var resets: int = 0
var added: int = 0
var removed: int = 0

func run() -> void:
	snared_checks()
	listed_checks()
	leaving_checks()
	twin_checks()
	print("shown people smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func open_room() -> void:
	link = MumeLink.new()
	chars = RoomChars.new()
	chars.listen(link)
	feed = CombatFeed.new()
	feed.listen(link)
	chars.watch(feed)
	resets = 0
	added = 0
	removed = 0
	chars.occupants_reset.connect(func() -> void: resets += 1)
	chars.occupant_added.connect(func(_id: int, _mob: Dictionary) -> void: added += 1)
	chars.occupant_removed.connect(func(_id: int, _mob: Dictionary) -> void: removed += 1)
	enter(ROOM)

func close_room() -> void:
	feed.free()
	chars.free()
	link.free()

func enter(room: int) -> void:
	link.receive("Room.Info %s" % JSON.stringify({"area": "the Road to Fornost", "id": room, "name": "Dense, Tangled Bushes"}))

func show_room(room: int, people: Dictionary[String, String], description: String = "") -> void:
	var children: Array[Dictionary] = [{"category": "room", "tag": "name", "text": "\u001b[32mDense, Tangled Bushes\u001b[0m"}]
	var text: String = "\u001b[32mDense, Tangled Bushes\u001b[0m\r\n"
	if not description.is_empty():
		children.append({"category": "room", "tag": "description", "text": description + "\r\n"})
		text += description + "\r\n"
	for given: String in people:
		children.append({"category": "entity", "tag": "character", "text": given})
		text += people[given] + "\r\n"
	link.receive("MMapper.Xml.Element %s" % JSON.stringify({"attributes": {"id": str(room)}, "category": "room", "children": children,
		"tag": "room", "text": text + "Exits: south, west.\r\n"}))

func names() -> Array[String]:
	var found: Array[String] = []
	for id: int in chars.order:
		found.append(str(chars.occupants[id]["name"]))
	return found

func snared_checks() -> void:
	open_room()
	link.receive("Room.Chars.Set []")
	resets = 0
	show_room(ROOM, {"tangle of roots": "A small, dense tangle of roots covers the ground."}, "Knobby roots and heavy brush.\r\nA tangle of roots here.")
	check(names() == ["tangle of roots"], "roots that MUME's list leaves out are in the room: %s" % str(names()))
	check(resets == 1 and added == 0, "and stand there from the start, they do not walk in")
	var id: int = chars.order[0]
	check(chars.occupants[id]["desc"] == "A small, dense tangle of roots covers the ground.", "with their own line, not the description's")
	show_room(ROOM, {"small tangle of roots": ROOTS_LINE})
	check(chars.order == [id] and chars.occupants[id]["desc"] == ROOTS_LINE and added == 0, "a second look finds the same roots")
	check(chars.target_for(id) == "roots", "and they are addressed by their name: %s" % chars.target_for(id))
	link.receive('Room.Chars.Set [{"id":1,"name":"white wolf","desc":"A white wolf is here.","position":"standing","type":"npc"}]')
	check(names() == ["white wolf", "small tangle of roots"], "a wolf arriving does not take the roots away: %s" % str(names()))
	link.receive("Room.Chars.Set []")
	check(names() == ["small tangle of roots"], "nor does its death")
	added = 0
	removed = 0
	link.receive('Room.Chars.Set [{"id":1,"name":"small tangle of roots","desc":"A small tangle of roots is here fighting YOU.",' +
		'"fighting":"you","position":"fighting","type":"npc"}]')
	check(chars.order == [id] and added == 0 and removed == 0 and RoomChars.fights_you(chars.occupants[id]),
		"once MUME lists them they are the same roots, now fighting")
	link.receive('Room.Chars.Update {"id":1,"position":"dying"}')
	check(chars.occupants[id]["position"] == "dying", "MUME's updates reach them")
	link.receive("Room.Chars.Remove 1")
	check(chars.order.is_empty(), "and its Remove takes them away")
	show_room(ROOM, {"small tangle of roots": ROOTS_LINE})
	enter(ROOM + 1)
	check(chars.order.is_empty() and chars.occupants.is_empty(), "the next room has none of them, though MUME sends no list")
	close_room()

func listed_checks() -> void:
	open_room()
	link.receive('Room.Chars.Set [{"id":3,"name":"rabid, grey wolf","desc":"A rabid, grey wolf is here fighting YOU.","type":"npc"},' +
		'{"id":2,"name":"wild bull","desc":"A wild bull seems ready to charge you.","type":"npc"},' +
		'{"id":1,"name":"wild bull","desc":"A wild bull is here fighting YOU.","type":"npc"}]')
	show_room(ROOM, {"grey wolf": "A grey wolf is here, salivating profusely.", "wild bull": "A wild bull seems ready to charge you."})
	check(chars.order == [3, 2, 1], "whoever MUME lists is not taken twice: %s" % str(names()))
	show_room(ROOM + 5, {"finch": "A finch flies low above the ground."})
	check(chars.order == [3, 2, 1], "another room's display adds nobody here")
	close_room()

func leaving_checks() -> void:
	for gone: String in [
			'MMapper.Xml.Element {"category":"movement","children":[{"category":"entity","tag":"character","text":"A cockroach"}],"direction":"south","tag":"move_out","text":"A cockroach leaves south."}',
			'MMapper.Combat.Event {"actor":"A cockroach","kind":"flee","phase":"escaped","text":"A cockroach flees head over heels."}',
			'MMapper.Combat.Event {"actor":"a cockroach","kind":"death","text":"You hear a cockroach\'s death cry as it collapses."}']:
		open_room()
		link.receive("Room.Chars.Set []")
		show_room(ROOM, {"cockroach": "A cockroach is scuttling across the floor carrying some debris."})
		check(names() == ["cockroach"], "a cockroach shown is here")
		link.receive(gone)
		check(chars.order.is_empty(), "and gone with its line: %s" % gone.left(60))
		close_room()

func twin_checks() -> void:
	open_room()
	link.receive("Room.Chars.Set []")
	show_twins()
	link.receive(CRY)
	link.receive(REST)
	check(chars.order.size() == 1, "two roots, one dies with a cry and a R.I.P.: the other stays")
	close_room()
	for last: String in ["Room.Chars.Set []", "Room.Chars.Remove 1"]:
		open_room()
		link.receive("Room.Chars.Set []")
		show_twins()
		link.receive('Room.Chars.Set [{"id":1,"name":"tangle of roots","desc":"A tangle of roots is here fighting YOU.","fighting":"you","type":"npc"}]')
		check(chars.order.size() == 2, "one of two roots starts to fight: still two")
		link.receive(last)
		link.receive(CRY)
		link.receive(REST)
		check(chars.order.size() == 1, "and its death leaves the other snaring: %s" % last)
		link.receive(CRY)
		link.receive(REST)
		check(chars.order.is_empty(), "until that one dies too")
		close_room()
	open_room()
	link.receive('Room.Chars.Set [{"id":4,"name":"white wolf","desc":"A white wolf is here.","type":"npc"}]')
	show_twins()
	resets = 0
	removed = 0
	enter(ROOM + 1)
	check(resets == 0 and removed == 2 and names() == ["white wolf"], "walking on takes the roots away and tells nobody of the wolf again")
	close_room()

func show_twins() -> void:
	var line: String = "A tangle of roots is here, snaring YOU."
	link.receive("MMapper.Xml.Element %s" % JSON.stringify({"attributes": {"id": str(ROOM)}, "category": "room", "tag": "room",
		"children": [{"category": "entity", "tag": "character", "text": "tangle of roots"}, {"category": "entity", "tag": "character", "text": "tangle of roots"}],
		"text": "Dense, Tangled Bushes\r\n%s\r\n%s\r\nExits: south, west.\r\n" % [line, line]}))
