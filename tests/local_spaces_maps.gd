extends RefCounted

const SpaceFixture = preload("res://tests/space_fixture.gd")

# The made-up maps of the local spaces' tests, as MMapper writes them, and their spaces as a user's overlay would say
# them: tests/local_spaces_synthetic_smoke.gd's, and read by found_stale, found_tool, instance_surround, rectangles,
# roads and segments smokes. Out of tests/local_spaces_smoke.gd since 2026-10-15 (FEAT.37), when its half without a
# map became a test of its own: a library preloaded by its static functions, never run.

## A street under a nook of two rooms, 10 and 11, drawn side by side at half their width in the one cell
## north of the street's second room, whose way north is the nook's door. The street's third room has a
## way north into the nook's far room, drawn along the street from it; a field north of the nook a way
## south into the room its door leads to; the fourth room of the street, further along, and a field west of
## the nook, with the nook's first room between, have ways into the far room as well. The fields are joined
## to the street round the nook's west side, or the rules would take them for the nook's own. A hut of one
## room is drawn inside the street's last room, against its south side, as the Forsaken Inn stands in the
## road east of Bree.
static func side_ways_map() -> String:
	var rooms: PackedStringArray = []
	rooms.append(room_xml("1", "", "Lane", Vector3i(0, 0, 0), "ROAD", {"east": "2", "north": "7"}))
	rooms.append(room_xml("2", "", "Lane", Vector3i(1, 0, 0), "ROAD", {"west": "1", "east": "3", "north": "10"}))
	rooms.append(room_xml("3", "", "Lane", Vector3i(2, 0, 0), "ROAD", {"west": "2", "east": "4", "north": "11"}))
	rooms.append(room_xml("4", "", "Lane", Vector3i(3, 0, 0), "ROAD", {"west": "3", "north": "11", "south": "20"}))
	rooms.append(room_xml("20", "", "Hut", Vector3i(60, 60, 0), "INDOORS", {"north": "4"}))
	rooms.append(room_xml("5", "", "Field", Vector3i(1, 2, 0), "FIELD", {"south": "10", "west": "6"}))
	rooms.append(room_xml("6", "", "Field", Vector3i(0, 2, 0), "FIELD", {"east": "5", "south": "7"}))
	rooms.append(room_xml("7", "", "Field", Vector3i(0, 1, 0), "FIELD", {"east": "11", "south": "1", "north": "6"}))
	rooms.append(room_xml("10", "", "Nook", Vector3i(40, 40, 0), "INDOORS", {"south": "2", "east": "11", "north": "5"}))
	rooms.append(room_xml("11", "", "Back of the Nook", Vector3i(41, 40, 0), "INDOORS", {"west": "10", "south": "3"}))
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

static func side_ways_spaces() -> Dictionary:
	# The nook's front Portal fills the cell north of the street's second room (1, 0); the hut's, a little more than a
	# third of a cell, sits against the south side of the last street room (3, 0).
	return SpaceFixture.file({
		"nook:test": {"rooms": ["10", "11"], "front": "2 north", "origin": "hand", "display": "miniature",
			"portals": {"2 north": {"at": [1, 1], "size": [1, 1]}}},
		"hut:test": {"rooms": ["20"], "front": "4 south", "origin": "hand", "display": "miniature",
			"portals": {"4 south": {"at": [3, -0.28125], "size": [0.4375, 0.4375]}}}})

## One room of a made-up map as MMapper writes it, with an area.
static func area_room(id: String, name: String, cell: Vector3i, terrain: String, area: String, exits: Dictionary) -> String:
	var text: String = '<room id="%s" name="%s"><area>%s</area><coord x="%d" y="%d" z="%d"/><terrain>%s</terrain>' % [
		id, name, area, cell.x, cell.y, cell.z, terrain]
	for direction: String in exits:
		text += '<exit dir="%s"><to>%s</to></exit>' % [direction, exits[direction]]
	return text + "</room>"

## A street with, off it: a cellar drawn far away and entered by a way down; a platform up a ladder,
## drawn far away too; a place of one area drawn in two pieces joined to each other more than to
## the street; and a walled yard whose only way in is the room of a building in it.
static func rules_map() -> String:
	var rooms: PackedStringArray = []
	var street: Dictionary = {"1": {"east": "2", "north": "50"}, "2": {"west": "1", "east": "3", "down": "20"},
		"3": {"west": "2", "east": "4", "north": "60"}, "4": {"west": "3", "east": "5", "north": "70"}, "5": {"west": "4", "up": "40"}}
	for id: String in street:
		rooms.append(area_room(id, "Village Street", Vector3i(int(id) - 1, 0, 0), "ROAD", "Testshire", street[id]))
	rooms.append(area_room("20", "Root Cellar", Vector3i(30, 30, -1), "TUNNEL", "Testshire", {"up": "2", "east": "21"}))
	rooms.append(area_room("21", "Dark Cellar", Vector3i(31, 30, -1), "TUNNEL", "Testshire", {"west": "20"}))
	rooms.append(area_room("40", "Top of the Ladder", Vector3i(50, 50, 1), "FIELD", "Testshire", {"down": "5", "east": "41"}))
	rooms.append(area_room("41", "High Branches", Vector3i(51, 50, 1), "FIELD", "Testshire", {"west": "40"}))
	rooms.append(area_room("50", "Twintown Square", Vector3i(100, 100, 0), "FIELD", "Twintown", {"south": "1", "north": "51"}))
	rooms.append(area_room("51", "Twintown Lane", Vector3i(100, 101, 0), "FIELD", "Twintown", {"south": "50", "north": "52"}))
	rooms.append(area_room("52", "Twintown End", Vector3i(100, 102, 0), "FIELD", "Twintown", {"south": "51", "east": "60"}))
	rooms.append(area_room("60", "Twintown Market", Vector3i(130, 100, 0), "FIELD", "Twintown", {"south": "3", "west": "52", "north": "61"}))
	rooms.append(area_room("61", "Twintown Well", Vector3i(130, 101, 0), "FIELD", "Twintown", {"south": "60"}))
	rooms.append(area_room("70", "Gatehouse", Vector3i(200, 200, 0), "INDOORS", "Testshire", {"south": "4", "east": "71", "north": "72"}))
	rooms.append(area_room("71", "Guard Room", Vector3i(201, 200, 0), "INDOORS", "Testshire", {"west": "70", "east": "74"}))
	rooms.append(area_room("74", "Armoury", Vector3i(202, 200, 0), "INDOORS", "Testshire", {"west": "71"}))
	rooms.append(area_room("72", "Courtyard", Vector3i(200, 201, 0), "FIELD", "Testshire", {"south": "70", "east": "73"}))
	rooms.append(area_room("73", "Yard", Vector3i(201, 201, 0), "FIELD", "Testshire", {"west": "72"}))
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

## One room of the made-up map as MMapper writes it.
static func room_xml(id: String, server: String, name: String, cell: Vector3i, terrain: String, exits: Dictionary) -> String:
	var text: String = '<room id="%s"%s name="%s"><coord x="%d" y="%d" z="%d"/><terrain>%s</terrain>' % [id,
		' server_id="%s"' % server if not server.is_empty() else "", name, cell.x, cell.y, cell.z, terrain]
	if terrain == "INDOORS":
		text += "<sundeath>NO_SUNDEATH</sundeath>"
	for direction: String in exits:
		text += '<exit dir="%s"><to>%s</to></exit>' % [direction, exits[direction]]
	return text + "</room>"

## The street, the house in place, the cottage drawn far away, the tower on its long exit with its
## guardroom, the hamlet at the street's east end with a hut in it that has a loft and a cellar, and
## the rooms no exit reaches.
static func made_up_map() -> String:
	var rooms: PackedStringArray = []
	for x: int in range(7):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = str(x)
		exits["east"] = str(x + 2) if x < 6 else "8"
		match x:
			0: exits["north"] = "70"
			2: exits["north"] = "30"
			4: exits["north"] = "40"
			6: exits["north"] = "50"
		rooms.append(room_xml(str(x + 1), "", "Street", Vector3i(x, 0, 0), "ROAD", exits))
	for field: Array in [["20", Vector3i(1, 1, 0)], ["21", Vector3i(3, 1, 0)], ["22", Vector3i(5, 1, 0)],
			["23", Vector3i(2, 3, 0)], ["24", Vector3i(4, 2, 0)], ["25", Vector3i(6, 1, 0)]]:
		rooms.append(room_xml(field[0], "", "Field", field[1], "FIELD", {}))
	rooms.append(room_xml("30", "5030", "Front Room", Vector3i(2, 1, 0), "INDOORS", {"south": "3", "north": "31"}))
	rooms.append(room_xml("31", "5031", "Back Room", Vector3i(2, 2, 0), "INDOORS", {"south": "30"}))
	rooms.append(room_xml("40", "", "Cottage Kitchen", Vector3i(40, 40, 0), "INDOORS", {"south": "5", "east": "41"}))
	rooms.append(room_xml("41", "", "Cottage Bedroom", Vector3i(41, 40, 0), "INDOORS", {"west": "40"}))
	rooms.append(room_xml("50", "", "Base of the Tower", Vector3i(60, 20, 0), "INDOORS", {"south": "7", "up": "51", "north": "56"}))
	for storey: int in range(1, 6):
		var exits: Dictionary = {"down": str(49 + storey)}
		if storey < 5: exits["up"] = str(51 + storey)
		rooms.append(room_xml(str(50 + storey), "", "Tower Stair" if storey < 5 else "Top of the Tower",
			Vector3i(60 + storey, 20, 0), "INDOORS", exits))
	rooms.append(room_xml("56", "", "Guardroom", Vector3i(60, 21, 0), "INDOORS", {"south": "50"}))
	rooms.append(room_xml("70", "", "Cave Mouth", Vector3i(80, 80, 0), "TUNNEL", {"south": "1", "east": "71"}))
	rooms.append(room_xml("71", "", "Deep Cave", Vector3i(81, 80, 0), "TUNNEL", {"west": "70"}))
	rooms.append(room_xml("8", "", "Street", Vector3i(7, 0, 0), "ROAD", {"west": "7", "north": "80"}))
	rooms.append(room_xml("80", "", "Hamlet Green", Vector3i(7, 1, 0), "FIELD", {"south": "8", "east": "81"}))
	rooms.append(room_xml("81", "", "Hamlet Lane", Vector3i(8, 1, 0), "FIELD", {"west": "80", "north": "82"}))
	rooms.append(room_xml("82", "", "Hut", Vector3i(8, 2, 0), "INDOORS", {"south": "81", "up": "83", "down": "84"}))
	rooms.append(room_xml("83", "", "Hut Loft", Vector3i(8, 2, 1), "INDOORS", {"down": "82"}))
	rooms.append(room_xml("84", "", "Hut Cellar", Vector3i(8, 2, -1), "INDOORS", {"up": "82"}))
	rooms.append(room_xml("90", "", "Hall of Waiting", Vector3i(-50, -50, 0), "INDOORS", {"east": "91"}))
	rooms.append(room_xml("91", "", "Hall of Waiting", Vector3i(-49, -50, 0), "INDOORS", {"west": "90"}))
	return '<map type="mmapper2xml" version="1.0.0">' + "".join(rooms) + "</map>"

## The spaces of the made-up map, as a user's overlay would say them: the house keyed by MUME's
## ids, the tower found by the displaced rule, the guardroom nested in the tower, the hut nested in
## the hamlet, and the rooms no exit reaches with no anchor at all.
static func made_up_spaces() -> Dictionary:
	return SpaceFixture.file({
		"house:test": {"rooms": ["mume:5030", "mume:5031"], "front": "3 north", "origin": "hand", "evidence": "two rooms behind one door"},
		"cottage:test": {"rooms": ["40", "41"], "front": "5 north", "origin": "hand"},
		"tower:test": {"rule": "displaced", "seed": "50", "front": "7 north", "origin": "hand"},
		"closet:test": {"rooms": ["56"], "front": "50 north", "origin": "hand"},
		"special:test": {"rooms": ["90", "91"], "origin": "hand"},
		"cave:test": {"rooms": ["70", "71"], "front": "1 north", "origin": "hand"},
		"hamlet:test": {"rooms": ["80", "81", "82", "83", "84"], "front": "8 north", "origin": "hand"},
		# Three storeys stacked in one cell are taken for a tower, drawn as its model; a hand says hut.
		"hut:test": {"rooms": ["82", "83", "84"], "front": "81 north", "origin": "hand", "display": "miniature"}})
