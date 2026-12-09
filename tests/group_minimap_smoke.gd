# tier: fast
extends "res://tests/test_support.gd"

# The group on the minimap (TODO 12.4), synthetic: a GroupState fed GMCP Group packages by hand, the minimap's
# model of the marks worked out against a made-up map (a lookup from MUME's room id to a cell), and a bare Hud for
# the frames. No map.
#
# That every member but the player has a colour of its own from a palette whose colours stay apart from one another
# and from the danger red; that the colours are kept across the same snapshot again and a reordered one, given back
# by one who leaves and taken by the next to join; that the group's data for the minimap carries the name, short,
# the colour, the room and whether it is a follower; that a member is a dot where its room is, relative to the
# player's, a follower's smaller, two in one room side by side with both names, none for one in the player's room,
# for a room id of 0, for a room the map does not have and for a room Discovery mode hides; that one outside the
# map in sight is an arrowhead at the right edge, inside the frame, with its name; that one on another level says
# so; that the names stand inside the frame and off one another; that a frame and a follower's line carry the
# member's colour; and that an identical snapshot draws nothing again.
#
#   ./run.sh --headless --script tests/group_minimap_smoke.gd

var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

static func apart(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

## The made-up map: MUME's room id -> where it is, and whether Discovery mode lets it be shown.
const PLACES: Dictionary = {
	100: [Vector3i(0, 0, 0), true],    # the player's room
	101: [Vector3i(2, 0, 0), true],    # two rooms east
	102: [Vector3i(1, -1, 0), true],   # south-east
	103: [Vector3i(-3, 0, 0), true],   # three rooms west
	104: [Vector3i(40, 1, 0), true],   # far east, off the map in sight
	105: [Vector3i(0, 2, 1), true],    # two north, a level up
	106: [Vector3i(1, 2, -1), true],   # a level down
	107: [Vector3i(2, 3, 0), false],   # not entered (Discovery mode)
	108: [Vector3i(-40, 2, 0), false], # not entered, and off the map in sight
	109: [Vector3i(1, 40, 0), true],   # far north
	110: [Vector3i(-40, -3, 0), true], # far west
	111: [Vector3i(3, -40, 0), true],  # far south
}

static func place(mapid: int) -> Dictionary:
	if not PLACES.has(mapid):
		return {}
	return {"cell": PLACES[mapid][0], "known": PLACES[mapid][1]}

const SIDE: float = 255.0
const STEP: float = 15.0

static func view() -> Dictionary:
	return {"size": Vector2(SIDE, SIDE), "step": STEP, "middle": Vector2.ZERO, "level": 0, "own": 100, "body": Vector3i.ZERO}

static func member(id: int, name: String, mapid: int, follower: bool = false, colour: Color = Color.WHITE) -> Dictionary:
	return {"id": id, "name": name, "colour": colour, "mapid": mapid, "follower": follower}

static func marks_of(list: Array[Dictionary]) -> Array[Dictionary]:
	return Minimap.group_marks_for(list, view(), place)

static func mark_with(marks: Array[Dictionary], id: int) -> Dictionary:
	for mark: Dictionary in marks:
		if id in mark["ids"]:
			return mark
	return {}

static func you() -> Dictionary:
	return {"id": 1, "name": "Tester", "type": "you", "mapid": 100, "hp": 50, "maxhp": 100}

static func ally(id: int, name: String, mapid: int) -> Dictionary:
	return {"id": id, "name": name, "type": "ally", "mapid": mapid, "hp": 80, "maxhp": 100, "position": "standing"}

static func creature(id: int, name: String, mapid: int, label: String = "") -> Dictionary:
	var result: Dictionary = {"id": id, "name": name, "type": "npc", "mapid": mapid, "hp": 80, "maxhp": 100, "position": "standing"}
	if not label.is_empty():
		result["label"] = label
	return result

func run() -> void:
	root.size = Vector2i(1920, 1080)

	# -- The colours ---------------------------------------------------------------------------------
	var palette: Array[Color] = GroupState.MEMBER_COLOURS
	var least: float = INF
	for i: int in range(palette.size()):
		for j: int in range(i + 1, palette.size()):
			least = minf(least, apart(palette[i], palette[j]))
		least = minf(least, minf(apart(palette[i], HudStyle.ink(null, &"danger")), apart(palette[i], Color.WHITE)))
	check(palette.size() >= 6 and least > 0.25, "the palette: %d colours, apart from one another, the danger red and white by %.2f at least" % [palette.size(), least])

	var group := GroupState.new()
	root.add_child(group)
	group.receive("Group.Set", [you(), ally(10, "Gandalf", 101), ally(11, "Sam", 102), creature(30, "a black wolf", 103, "one")])
	var gandalf: Color = group.colour_of(10)
	var sam: Color = group.colour_of(11)
	var wolf: Color = group.colour_of(30)
	check(gandalf == palette[0] and sam == palette[1] and wolf == palette[2], "the colours are given in the group's order")
	check(group.colour_of(1) == GroupState.NO_COLOUR and group.colour_of(99) == GroupState.NO_COLOUR, "none for the player, none for a stranger")
	group.receive("Group.Set", [you(), ally(10, "Gandalf", 101), ally(11, "Sam", 102), creature(30, "a black wolf", 103, "one")])
	check(group.colour_of(10) == gandalf and group.colour_of(11) == sam and group.colour_of(30) == wolf, "kept across the same snapshot")
	group.receive("Group.Set", [creature(30, "a black wolf", 103, "one"), ally(11, "Sam", 102), you(), ally(10, "Gandalf", 101)])
	check(group.members.keys() == [30, 11, 1, 10] and group.colour_of(10) == gandalf and group.colour_of(11) == sam
		and group.colour_of(30) == wolf, "and across a reordered one")
	group.receive("Group.Remove", 11)
	check(group.colour_of(11) == GroupState.NO_COLOUR and group.colour_of(10) == gandalf and group.colour_of(30) == wolf,
		"one who leaves gives the colour back, the others keep theirs")
	group.receive("Group.Add", ally(12, "Merry", 100))
	check(group.colour_of(12) == sam, "the next to join takes the colour that is free")
	group.receive("Group.Set", [you(), ally(12, "Merry", 100), creature(30, "a black wolf", 103, "one"), ally(13, "Pippin", 104)])
	check(group.colour_of(13) == gandalf and group.colour_of(12) == sam and group.colour_of(30) == wolf and group.colour_of(10) == GroupState.NO_COLOUR,
		"a snapshot without one and with another: the colour passes on, the rest stay")
	var crowd: Array = [you()]
	for index: int in range(palette.size() + 2):
		crowd.append(ally(50 + index, "M%d" % index, 101))
	group.receive("Group.Set", crowd)
	var given: Dictionary[Color, int] = {}
	for index: int in range(palette.size() + 2):
		var colour: Color = group.colour_of(50 + index)
		given[colour] = int(given.get(colour, 0)) + 1
	check(given.size() == palette.size() and not given.has(GroupState.NO_COLOUR) and given.values().max() == 2,
		"more members than colours: everyone has one, none shared by more than two")

	# -- The group's data for the minimap ------------------------------------------------------------
	group.receive("Group.Set", [])
	group.receive("Group.Set", [you(), ally(10, "*Gandalf*", 101), ally(11, "Sam", 102), creature(30, "a black wolf", 103, "one"),
		creature(31, "a mother eagle", 0), ally(12, "Merry", 100)])
	var data: Array[Dictionary] = group.map_marks()
	check(data.size() == 5 and data[0] == {"id": 10, "name": "Gandalf", "colour": group.colour_of(10), "mapid": 101, "follower": false},
		"the group for the minimap: plain data, the player left out: %s" % str(data[0]))
	check(data[2]["name"] == "one" and data[2]["follower"] and data[3]["name"] == "eagle" and data[3]["mapid"] == 0,
		"a follower by its label, else by the last word of its name; no room is 0")

	# -- The marks -----------------------------------------------------------------------------------
	var middle := Vector2(SIDE, SIDE) * 0.5
	var marks: Array[Dictionary] = Minimap.group_marks_for(data, view(), place)
	check(marks.size() == 3, "three marks: none for the one in the player's room, none for the one with no room: %d" % marks.size())
	var leader: Dictionary = mark_with(marks, 10)
	var south_east: Dictionary = mark_with(marks, 11)
	var behind: Dictionary = mark_with(marks, 30)
	check(leader["kind"] == "dot" and (leader["at"] as Vector2).is_equal_approx(middle + Vector2(2.0, 0.0) * STEP)
		and leader["dots"][0]["colour"] == group.colour_of(10) and leader["names"][0]["text"] == "Gandalf" and leader["level"] == 0,
		"two rooms east: a dot two squares right of the player's, in the member's colour, with the name")
	check((south_east["at"] as Vector2).is_equal_approx(middle + Vector2(1.0, 1.0) * STEP), "south-east: one right, one down")
	check((behind["at"] as Vector2).is_equal_approx(middle + Vector2(-3.0, 0.0) * STEP) and behind["names"][0]["text"] == "one"
		and float(behind["dots"][0]["radius"]) < float(leader["dots"][0]["radius"]) and behind["dots"][0]["follower"],
		"a follower left behind to the west: a smaller dot: %.1f against %.1f" % [behind["dots"][0]["radius"], leader["dots"][0]["radius"]])
	check(leader["label"] == "right" and behind["label"] == "left", "the names on the side away from the player's mark")
	check(mark_with(marks, 12).is_empty() and mark_with(marks, 31).is_empty(), "nobody else is marked")

	# By the player's cell too, where the group does not say which room the player is in.
	var unsaid: Dictionary = view()
	unsaid["own"] = 0
	check(Minimap.group_marks_for([member(12, "Merry", 100)], unsaid, place).is_empty(), "none in the player's room by its cell alone")
	check(marks_of([member(20, "Lost", 999)]).is_empty() and marks_of([member(20, "Lost", 0)]).is_empty()
		and marks_of([{"id": 20, "name": "Lost"}]).is_empty(), "a room the map does not have, 0, or none at all: nothing")

	# Two in one room.
	var pair: Array[Dictionary] = marks_of([member(10, "Gandalf", 101, false, palette[0]), member(11, "Sam", 101, false, palette[1])])
	check(pair.size() == 1 and pair[0]["dots"].size() == 2 and pair[0]["names"].size() == 2
		and (pair[0]["dots"][0]["at"] as Vector2).x < (pair[0]["dots"][1]["at"] as Vector2).x
		and pair[0]["dots"][0]["colour"] == palette[0] and pair[0]["dots"][1]["colour"] == palette[1]
		and is_equal_approx(((pair[0]["dots"][0]["at"] as Vector2).x + (pair[0]["dots"][1]["at"] as Vector2).x) * 0.5, middle.x + 2.0 * STEP),
		"two in one room: one mark, two dots side by side about the room's middle, both names")

	# Off the map in sight.
	var far: Array[Dictionary] = marks_of([member(13, "Pippin", 104, false, palette[3])])
	var frame := Rect2(0.0, 0.0, SIDE, SIDE)
	var inside: bool = true
	for point: Vector2 in far[0]["points"]:
		inside = inside and frame.has_point(point)
	check(far.size() == 1 and far[0]["kind"] == "arrow" and far[0]["side"] == "east" and far[0]["names"][0]["text"] == "Pippin"
		and far[0]["colour"] == palette[3] and inside and (far[0]["at"] as Vector2).x > SIDE - 20.0 and (far[0]["towards"] as Vector2).x > 0.99
		and (far[0]["points"][0] as Vector2).x > (far[0]["points"][1] as Vector2).x,
		"off the map to the east: an arrowhead at the east edge, inside the frame, pointing east, with the name: %s" % str(far[0]["at"]))
	var sides: Dictionary = {109: "north", 110: "west", 111: "south"}
	for mapid: int in sides:
		var one: Array[Dictionary] = marks_of([member(13, "Pippin", mapid)])
		check(one.size() == 1 and one[0]["kind"] == "arrow" and one[0]["side"] == sides[mapid], "off the map to the %s: at that edge (%s)" % [sides[mapid], str(one[0].get("side"))])

	# Another level.
	var levels: Array[Dictionary] = marks_of([member(14, "Up", 105), member(15, "Down", 106), member(10, "Level", 101)])
	check(levels.size() == 3 and levels[0]["kind"] == "dot" and levels[0]["level"] == 1 and levels[1]["level"] == -1 and levels[2]["level"] == 0
		and (levels[0]["at"] as Vector2).is_equal_approx(middle + Vector2(0.0, -2.0) * STEP)
		and float(levels[0]["dots"][0]["radius"]) < float(levels[2]["dots"][0]["radius"]),
		"another level: the dot where the room is, smaller, marked as above or below")

	# Discovery mode.
	check(marks_of([member(16, "Scout", 107)]).is_empty(), "a room not entered: no dot")
	check(marks_of([member(16, "Scout", 108)]).is_empty(), "a room not entered and off the map: no arrow either")
	check(marks_of([member(16, "Scout", 107), member(10, "Gandalf", 101)]).size() == 1, "the others are marked as ever")

	# The names: inside the frame, off one another.
	var font: Font = ThemeDB.fallback_font
	var width_of: Callable = func(text: String) -> float: return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
	var everyone: Array[Dictionary] = marks_of([member(10, "Gandalf", 101), member(11, "Sam", 102), member(30, "one", 103, true),
		member(13, "Pippin", 104), member(17, "Meriadoc Brandybuck", 104), member(18, "Bilbo", 109), member(19, "Frodo", 110), member(21, "Boromir", 111)])
	var labels: Array[Dictionary] = Minimap.group_labels(everyone, frame, 11.0, width_of)
	var clear: bool = true
	var held: bool = true
	for i: int in range(labels.size()):
		held = held and frame.encloses(labels[i]["box"])
		for j: int in range(i + 1, labels.size()):
			clear = clear and not (labels[i]["box"] as Rect2).intersects(labels[j]["box"])
	check(labels.size() == 8 and held and clear, "eight names, each inside the frame and off the others")
	var long: Dictionary = labels.filter(func(label: Dictionary) -> bool: return str(label["text"]).begins_with("Meriadoc"))[0]
	check(str(long["text"]).length() <= Minimap.GROUP_NAME_LONGEST and str(long["text"]).ends_with("…"), "a long name is cut: %s" % long["text"])
	var pippin: Dictionary = labels.filter(func(label: Dictionary) -> bool: return label["text"] == "Pippin")[0]
	var east: Dictionary = mark_with(everyone, 13)
	check((pippin["box"] as Rect2).end.x <= (east["points"][1] as Vector2).x and absf((pippin["box"] as Rect2).position.y - (east["at"] as Vector2).y) < 24.0,
		"the name of one off the map stands beside its arrowhead, on the inner side")

	# -- The frames carry the colour, and nothing is drawn again for the same snapshot -----------------
	var hud := Hud.new()
	root.add_child(hud)
	await settle()
	hud.layout(Vector2(1920, 1080))
	hud.group.watch(group)
	var map: Minimap = hud.minimap
	map.group_place = place
	var feeds: Array[int] = [0]
	var feed: Callable = func() -> void:
		feeds[0] += 1
		map.show_group(group.map_marks(), group.following.own_room())
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: feed.call())
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: feed.call())
	group.group_reset.connect(feed)
	group.member_updated.connect(func(_id: int, _member: Dictionary, changed: PackedStringArray) -> void:
		if "mapid" in changed or "name" in changed or "label" in changed or "type" in changed:
			feed.call())
	var snapshot: Array = [you(), ally(10, "Gandalf", 101), ally(11, "Sam", 100), creature(30, "a black wolf", 103, "one")]
	group.receive("Group.Set", snapshot)
	await settle()
	var full: Control = hud.group.item_of(10)
	var line: GroupFrames.FollowerLine = hud.group.follower_items.get(30)
	check(full != null and full.get("colour") == group.colour_of(10) and hud.group.item_of(11).get("colour") == group.colour_of(11)
		and group.colour_of(10) != group.colour_of(11), "a member's frame carries the member's colour")
	var edge: ColorRect = hud.group.edge_of(10)
	check(edge != null and edge.color == group.colour_of(10) and edge.modulate.a == 1.0 and full.modulate.a < 1.0
		and is_equal_approx(edge.position.y, full.position.y + 1.0) and edge.size.x == GroupFrames.COLOUR_EDGE
		and hud.group.edge_of(11) != null and hud.group.edge_of(11).color == group.colour_of(11),
		"shown as an edge down its left side, undimmed over the dimmed frame of one out of the room")
	check(line != null and line.colour == group.colour_of(30) and line.colour.a > 0.0 and hud.group.edge_of(30) == null, "and so does a follower's line, which draws its own")
	group.receive("Group.Update", {"id": 10, "hp": 3, "hp-string": "awful"})
	check(full.get("peril") == 2 and edge.position.x == GroupFrames.PERIL_EDGE_WORSE and edge.color == group.colour_of(10),
		"close to death: the colour moves inside the danger edge, which stays whole")
	group.receive("Group.Update", {"id": 10, "hp": 80, "hp-string": "fine"})
	check(map.group_members.size() == 3 and map.group_own == 100 and map.group_members[0]["colour"] == full.get("colour"),
		"the minimap has the same colour for the same member")
	var changes: int = map.group_changes
	var fed: int = feeds[0]
	group.receive("Group.Set", snapshot.duplicate(true))
	check(feeds[0] == fed and map.group_changes == changes, "the same snapshot again: nothing said, nothing drawn again")
	group.receive("Group.Update", {"id": 10, "hp": 40})
	check(map.group_changes == changes and feeds[0] == fed, "hit points alone: nothing drawn again")
	check(not map.show_group(group.map_marks(), group.following.own_room()) and map.group_changes == changes, "the same list handed over again: nothing")
	group.receive("Group.Update", {"id": 10, "mapid": 102})
	check(map.group_changes == changes + 1 and map.group_members[0]["mapid"] == 102, "a member's new room: drawn again, once")
	group.receive("Group.Remove", 10)
	check(map.group_changes == changes + 2 and map.group_members.size() == 2 and hud.group.edge_of(10) == null, "a member gone: its mark goes, and its edge")
	group.clear()
	check(map.group_members.is_empty(), "the link gone: no marks")
	check(map.group_marks().is_empty(), "and with no map shown the minimap marks nobody")
	hud.queue_free()
	group.queue_free()
	await settle()
	end_test(1 if failed else 0)
