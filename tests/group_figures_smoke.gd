# tier: fast
extends "res://tests/test_support.gd"

# The group's figures in the room (TODO 12.1), synthetic: GMCP Group and Room.Chars fed by hand, the group's
# column alone (GroupFrames), a fight that only keeps the pick (CombatDirector), and the room's crowd on a floor of
# one cell (RoomOccupants) wired as SessionController wires them. No map, no link.
#
#   - GroupState.figures(), the one matching of members to figures: a player by name; a follower by its label
#     first, then by name where one creature of the name is here; two followers and two creatures of a name are
#     all the player's, in order; with a wild one among them nobody is matched and the data says ambiguous; a
#     label on a creature renamed; a label that is another's; nobody known to be in another room;
#   - standing: the followers right beside the player on their side and the group's players together on the
#     other, on the map and from the eyes, everyone in view, nobody within the middle of the eyes' view, nobody
#     nearer anybody than a person's room, the party facing the way the player does; the camera looking across the
#     way the player faces puts the followers on the side away from it, and nobody in its shadow;
#   - a hand's group spot wins for the group's players, and only for them;
#   - a follower that fights walks to its foe and comes back to its place; one leaving the room, or the group,
#     frees its place and moves nobody else;
#   - a click on a follower's figure picks it for orders (again: all), a click on anyone else changes nothing;
#   - the marks: a ring for a player of the group and for a follower, the wider one for the follower picked,
#     gone when it is no longer the player's.
#
#   ./run.sh --headless --script tests/group_figures_smoke.gd

const EPSILON: float = 0.02

var failed: bool = false
var failures: int = 0

var chars: RoomChars
var group: GroupState
var director: CombatDirector
var column: GroupFrames
var occupants: RoomOccupants
## Whether the room's group spot is a hand's, as the session reads it off the overlay.
var clicked: Array[int] = []

const VIEWER := Vector3(0.0, 0.0, 3.0)
const FACING := Vector3(0.0, 0.0, -1.0)
const FLOOR := Rect2(-8.0, -8.0, 16.0, 16.0)

const GANDALF: int = 21
const SAM: int = 22
const EAGLE: int = 41
const WOLF: int = 44
const HORSE: int = 43
const ORC: int = 51
const PARTY: Array[int] = [GANDALF, SAM, EAGLE, WOLF, HORSE]
const FOLLOWERS: Array[int] = [EAGLE, WOLF, HORSE]
const PLAYERS: Array[int] = [GANDALF, SAM]

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		failures += 1
		push_error(message)
	else:
		print("ok: ", message)

func say(package: String, payload: Variant) -> void:
	for reader: Node in [chars, group]:
		reader.call("receive", package, payload)

static func npc(id: int, name: String, extra: Dictionary = {}) -> Dictionary:
	var member: Dictionary = {"id": id, "name": name, "type": "npc", "mapid": 100, "hp": 100, "hp-string": "fine", "position": "standing"}
	member.merge(extra, true)
	return member

func run() -> void:
	root.size = Vector2i(1280, 800)
	matching()
	await build()
	await standing()
	await group_spot()
	await fighting()
	await clicks_and_marks()
	standing_rings()
	await leaving()
	print("group figures smoke " + ("FAILED (%d)" % failures if failed else "OK"))
	end_test(1 if failed else 0)

# -- Matching -----------------------------------------------------------------------------------

func matching() -> void:
	var room := RoomChars.new()
	var state := GroupState.new()
	state.following.clock = func() -> float: return 10.0
	state.apply_set([
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100},
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100},
		{"id": 3, "name": "Sam", "type": "ally", "mapid": 200},
		npc(30, "a mother eagle", {"label": "one"}),
		npc(31, "a black wolf"),
	])
	room.apply_set([
		{"id": 21, "name": "*Gandalf*", "type": "ally"},
		{"id": 22, "name": "*Sam*", "type": "ally"},
		{"id": 40, "name": "a mother eagle", "type": "npc"},
		{"id": 41, "name": "a mother eagle", "type": "npc", "labels": ["one"]},
		{"id": 44, "name": "a black wolf", "type": "npc"},
		{"id": 51, "name": "an orc", "type": "npc"},
	])
	var found: Dictionary[int, Dictionary] = state.figures(room)
	check(not found.has(1) and found.size() == 4, "everyone of the group but the player has an entry: %s" % [found.keys()])
	check(found[2]["occupant"] == 21 and found[2]["by"] == GroupState.BY_NAME and found[2]["certain"] and not found[2]["follower"],
		"a player is the figure of their name: %s" % found[2])
	check(found[3]["occupant"] == -1 and not found[3]["ambiguous"] and (found[3]["candidates"] as Array).is_empty(),
		"a member known to be in another room is nobody here, whoever of their name is: %s" % found[3])
	check(found[30]["occupant"] == 41 and found[30]["by"] == GroupState.BY_LABEL and found[30]["certain"] and found[30]["follower"],
		"a follower is first the creature carrying its label, of two of its name: %s" % found[30])
	check(found[31]["occupant"] == 44 and found[31]["by"] == GroupState.BY_NAME and found[31]["certain"],
		"without a label, the one creature of its name: %s" % found[31])
	check(state.whose_figure(room, 41) == 30 and state.whose_figure(room, 44) == 31 and state.whose_figure(room, 21) == 2
		and state.whose_figure(room, 40) == 0 and state.whose_figure(room, 51) == 0, "and each figure is known for whose it is; a wild eagle and an orc are nobody's")
	# A wild wolf comes in: which is the follower is not known, and nothing is guessed.
	room.apply_add({"id": 45, "name": "a black wolf", "type": "npc"})
	found = state.figures(room)
	check(found[31]["occupant"] == -1 and found[31]["ambiguous"] and found[31]["candidates"] == [44, 45] and found[31]["by"] == "",
		"two creatures of a follower's name and one follower: unmatched, and the data says ambiguous: %s" % found[31])
	check(state.whose_figure(room, 44) == 0 and state.whose_figure(room, 45) == 0, "neither wolf is said to be the player's")
	# A second follower of the name: both creatures are the player's, in order, though not which is which.
	state.apply_add(npc(33, "a black wolf"))
	found = state.figures(room)
	check(found[31]["occupant"] == 44 and found[33]["occupant"] == 45 and found[31]["by"] == GroupState.BY_ORDER and not found[31]["certain"]
		and not found[31]["ambiguous"], "two followers and two creatures of a name: all the player's, in order, not certain: %s / %s" % [found[31], found[33]])
	# The label settles which.
	state.apply_update({"id": 33, "label": "two"})
	room.apply_update({"id": 44, "labels": ["two"]})
	found = state.figures(room)
	check(found[33]["occupant"] == 44 and found[33]["by"] == GroupState.BY_LABEL and found[31]["occupant"] == 45 and found[31]["by"] == GroupState.BY_NAME
		and found[31]["certain"], "a label settles it, and the other is then the one left: %s / %s" % [found[33], found[31]])
	# A third wolf, wild: the labelled one is still known, the other not.
	room.apply_add({"id": 46, "name": "a black wolf", "type": "npc"})
	found = state.figures(room)
	check(found[33]["occupant"] == 44 and found[31]["occupant"] == -1 and found[31]["ambiguous"] and found[31]["candidates"] == [45, 46],
		"with a wild one among them the labelled one is known and the other is not: %s" % found[31])
	room.apply_remove(46)
	# A follower in another room is nobody here.
	state.apply_update({"id": 31, "mapid": 200})
	found = state.figures(room)
	check(found[31]["occupant"] == -1 and not found[31]["ambiguous"], "a follower in another room has no figure here: %s" % found[31])
	state.apply_update({"id": 31, "mapid": 100})
	# A label that is another's: the one creature of the name carries a label that is not this follower's.
	state.apply_add(npc(34, "a brown bear", {"label": "pet"}))
	room.apply_add({"id": 47, "name": "a brown bear", "type": "npc", "labels": ["nine"]})
	found = state.figures(room)
	check(found[34]["occupant"] == -1 and (found[34]["candidates"] as Array).is_empty(), "a creature carrying another label is not it: %s" % found[34])
	# MUME renames a creature: the label still finds it.
	room.apply_add({"id": 48, "name": "an angry bear", "type": "npc", "labels": ["pet"]})
	found = state.figures(room)
	check(found[34]["occupant"] == 48 and found[34]["by"] == GroupState.BY_LABEL, "the label finds a creature whose name changed: %s" % found[34])
	# Two figures of a player's name: nobody is guessed.
	room.apply_add({"id": 23, "name": "*Gandalf*", "type": "neutral"})
	found = state.figures(room)
	check(found[2]["occupant"] == -1 and found[2]["ambiguous"], "two players' figures of one name: unmatched, ambiguous: %s" % found[2])
	room.free()
	state.free()

# -- The room -----------------------------------------------------------------------------------

func build() -> void:
	chars = RoomChars.new()
	group = GroupState.new()
	director = CombatDirector.new()
	occupants = RoomOccupants.new()
	column = GroupFrames.new()
	for node: Node in [chars, group, director, occupants, column]:
		root.add_child(node)
	group.following.clock = func() -> float: return 10.0
	director.chars = chars
	director.occupants = occupants
	occupants.bind(chars)
	column.watch(group)
	column.bind_fight(director.targets)
	# As SessionController.setup_link() wires them.
	occupants.party = column.party_figures
	group.member_joined.connect(func(_id: int, _member: Dictionary) -> void: RoomOccupantsParty.party_changed(occupants))
	group.member_left.connect(func(_id: int, _member: Dictionary) -> void: RoomOccupantsParty.party_changed(occupants))
	group.member_updated.connect(func(_id: int, _member: Dictionary, _changed: PackedStringArray) -> void: RoomOccupantsParty.party_changed(occupants))
	group.group_reset.connect(RoomOccupantsParty.party_changed.bind(occupants))
	group.following.changed.connect(RoomOccupantsParty.party_changed.bind(occupants))
	column.follower_picked.connect(func(_id: int) -> void: RoomOccupantsParty.party_changed(occupants))
	occupants.figure_clicked.connect(column.click_figure)
	occupants.figure_clicked.connect(func(id: int) -> void: clicked.append(id))
	say("Group.Set", [
		{"id": 1, "name": "Tester", "type": "you", "mapid": 100},
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": 100},
		{"id": 3, "name": "Sam", "type": "ally", "mapid": 100},
		npc(30, "a mother eagle", {"label": "one"}),
		npc(31, "a black wolf", {"label": "two"}),
		npc(32, "a trained horse", {"label": "my"}),
	])
	say("Room.Chars.Set", [
		{"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"},
		{"id": SAM, "name": "*Sam*", "type": "ally", "position": "standing"},
		{"id": EAGLE, "name": "a mother eagle", "type": "npc", "labels": ["one"], "position": "standing"},
		{"id": WOLF, "name": "a black wolf", "type": "npc", "labels": ["two"], "position": "standing"},
		{"id": HORSE, "name": "a trained horse", "type": "npc", "labels": ["my"], "position": "standing"},
		{"id": ORC, "name": "an orc", "type": "npc", "position": "standing"},
		{"id": 52, "name": "an orc", "type": "npc", "position": "standing"},
		{"id": 53, "name": "an orc", "type": "npc", "position": "standing"},
		{"id": 54, "name": "a warg", "type": "npc", "position": "standing"},
		{"id": 55, "name": "a dwarf", "type": "npc", "position": "standing"},
	])
	await settle()

## The room looked at afresh: on the map with the camera looking along `look`, or from the eyes.
func view(from_eyes: bool, look: Vector3 = FACING) -> void:
	occupants.set_viewer(VIEWER, FACING, true, FLOOR, [], look, from_eyes)
	await settle()

func at(id: int) -> Vector3:
	var point: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
	return Vector3(point.x, 0.0, point.z)

## A place as (to the right of `axis`, ahead along it) from the player.
static func beside(point: Vector3, axis: Vector3) -> Vector2:
	var towards: Vector3 = point - VIEWER
	return Vector2(towards.dot(Vector3(-axis.z, 0.0, axis.x)), towards.dot(axis))

func places() -> Dictionary[int, Vector3]:
	var found: Dictionary[int, Vector3] = {}
	for id: int in occupants.views:
		found[id] = at(id)
	return found

## Everyone at least a person's room apart, on the floor inside its walls.
func apart(where: String) -> void:
	var all: Dictionary[int, Vector3] = places()
	var ids: Array = all.keys()
	var nearest: float = INF
	for a: int in range(ids.size()):
		var point: Vector3 = all[ids[a]]
		check(absf(point.x) <= 7.0 + EPSILON and absf(point.z) <= 7.0 + EPSILON, "%s: %d is on the floor inside its walls (%s)" % [where, ids[a], point])
		check(point.distance_to(VIEWER) >= RoomOccupants.PARTY_NEAREST - EPSILON, "%s: %d is not on the player (%.2f)" % [where, ids[a], point.distance_to(VIEWER)])
		for b: int in range(a + 1, ids.size()):
			nearest = minf(nearest, point.distance_to(all[ids[b]]))
	check(nearest >= occupants.person_room() - 0.01, "%s: nobody stands on anybody: %.2f apart at the nearest, of %d" % [where, nearest, ids.size()])

## The party on its sides, in view, facing the way the player does; the crowd where the crowd is seen.
func formation(where: String, from_eyes: bool, look: Vector3, followers_side: float) -> void:
	check(occupants.views.size() == 10, "%s: all ten have a figure (%d)" % [where, occupants.views.size()])
	var axis: Vector3 = look if from_eyes else FACING
	for id: int in PARTY:
		var place: Vector2 = beside(at(id), axis)
		var side: float = followers_side if id in FOLLOWERS else -followers_side
		check(occupants._party_at.has(id) and not occupants._spot_of.has(id), "%s: %d has a place of the party's, not the crowd's" % [where, id])
		check(place.x * side > 0.5, "%s: %d stands on its side of the player (%.2f to the right, wanted %s)" % [where, id, place.x, "right" if side > 0.0 else "left"])
		var towards: Vector3 = at(id) - VIEWER
		if from_eyes:
			var off: float = towards.angle_to(look)
			check(off >= RoomOccupants.PARTY_CENTRE_CONE - 0.001, "%s: %d is off the middle of the view (%.2f rad)" % [where, id, off])
			check(off <= RoomOccupants.EYES_LIMIT - atan2(RoomOccupants.BODY_HALF_WIDTH, towards.length()) + 0.001,
				"%s: %d is whole in the eyes' view (%.2f rad off at %.2f)" % [where, id, off, towards.length()])
			check(place.y > 1.0, "%s: %d is ahead of the player (%.2f)" % [where, id, place.y])
			# Nobody of the crowd right behind it, where it would hide them.
			var behind: Vector3 = at(id) + towards.normalized() * RoomOccupants.PARTY_PITCH
			for other: int in occupants.views:
				if not other in PARTY:
					check(at(other).distance_to(behind) >= occupants.person_room() - 0.01, "%s: %d of the crowd does not stand hidden behind %d" % [where, other, id])
		else:
			check(place.y >= -0.001, "%s: %d is not behind the player (%.2f ahead)" % [where, id, place.y])
			check(not (towards.length() < RoomOccupants.CAMERA_SHADOW_REACH and towards.angle_to(-look) < RoomOccupants.CAMERA_SHADOW),
				"%s: %d does not hide the player from the camera (%.2f rad off its side at %.2f)" % [where, id, towards.angle_to(-look), towards.length()])
		# Facing the way the player does.
		var heading: Vector3 = occupants.views[id].global_transform.basis.z
		check(Vector3(heading.x, 0.0, heading.z).normalized().dot(axis) > 0.99, "%s: %d faces the way the player does (%s)" % [where, id, heading])
	# The followers right beside the player, the group's players together.
	var first: Vector3 = at(EAGLE)
	var reach: float = 0.0
	for id: int in FOLLOWERS:
		reach = maxf(reach, at(id).distance_to(VIEWER))
	check(first.distance_to(VIEWER) <= (RoomOccupants.PARTY_EYES_PLACES[0].y + 0.1 if from_eyes else 1.5), "%s: the first follower is right by the player (%.2f)" % [where, first.distance_to(VIEWER)])
	check(reach <= (RoomOccupants.PARTY_EYES_PLACES[2].y + 0.1 if from_eyes else 4.2), "%s: the followers stay by the player (%.2f at the farthest)" % [where, reach])
	check(at(GANDALF).distance_to(at(SAM)) <= 2.0, "%s: the group's players stand together (%.2f apart)" % [where, at(GANDALF).distance_to(at(SAM))])
	var near: float = RoomOccupants.PARTY_EYES_PLACES[1].y + 0.1 if from_eyes else 5.0
	check(at(GANDALF).distance_to(VIEWER) <= near and at(SAM).distance_to(VIEWER) <= near, "%s: and near the player (%.2f, %.2f)" % [where,
		at(GANDALF).distance_to(VIEWER), at(SAM).distance_to(VIEWER)])
	# The crowd is where the crowd is seen, and nobody of it is the party's.
	for id: int in occupants.views:
		if id in PARTY:
			continue
		check(RoomOccupantsFloor.on_floor(occupants, at(id)) and RoomOccupantsFloor.seen(occupants, at(id)) and not occupants._party_at.has(id), "%s: %d of the crowd stands on a place of the floor in view" % [where, id])
	apart(where)

func standing() -> void:
	await view(false)
	check(RoomOccupantsParty.followers_side(occupants) == RoomOccupants.PARTY_FOLLOWERS_SIDE, "the camera behind the player: the followers on their own side")
	formation("on the map", false, FACING, RoomOccupants.PARTY_FOLLOWERS_SIDE)
	var first: Vector2 = beside(at(EAGLE), FACING)
	check(first.is_equal_approx(Vector2(RoomOccupants.PARTY_MAP_FOLLOWERS[0].x * RoomOccupants.PARTY_FOLLOWERS_SIDE, RoomOccupants.PARTY_MAP_FOLLOWERS[0].y)),
		"the first follower takes the first place of the list: %s" % first)
	# Nothing changes when the room is laid out again with nothing changed.
	var before: Dictionary[int, Vector3] = places()
	occupants.relayout(true)
	check(places() == before, "laid out again with nothing changed, nobody moves")
	# The camera looking across the way the player faces, from either side.
	for across: float in [1.0, -1.0]:
		var look := Vector3(across, 0.0, 0.0)
		await view(false, look)
		check(RoomOccupantsParty.followers_side(occupants) == across, "the camera looking across (%s): the followers on the side away from it" % look)
		formation("on the map, the camera looking %s" % look, false, look, across)
	# The camera looking back at the player's face.
	await view(false, -FACING)
	formation("on the map, the camera in front", false, -FACING, RoomOccupants.PARTY_FOLLOWERS_SIDE)
	await view(false)
	before = places()
	occupants.change_view(FACING, FACING, true)
	check(places() == before, "into the eyes: the party stays where it stands")
	occupants.forget_places()
	occupants.relayout(true)
	check(occupants.views[EAGLE].moving() and not at(EAGLE).is_equal_approx(before[EAGLE]), "laid out for the eyes, the party walks to where that view sees it")
	await view(true)
	formation("from the eyes", true, FACING, RoomOccupants.PARTY_FOLLOWERS_SIDE)
	# A room at a miniature's scale: the same, as much smaller.
	occupants.set_room_scale(0.35)
	occupants.set_viewer(VIEWER * 0.35, FACING, true, Rect2(-2.8, -2.8, 5.6, 5.6), [], FACING, false)
	await settle()
	var small: Vector3 = occupants.stand_point(EAGLE, occupants.mob_of(EAGLE)) - VIEWER * 0.35
	check(absf(small.length() - RoomOccupants.PARTY_MAP_FOLLOWERS[0].length() * 0.35) < 0.01 and occupants._party_at.size() == 5,
		"in a room at 0.35 the party stands as much nearer: %.3f" % small.length())
	occupants.set_room_scale(1.0)
	await view(false)

# -- A hand's group spot ------------------------------------------------------------------------

func group_spot() -> void:
	var before: Dictionary[int, Vector3] = places()
	var spot := Vector3(4.0, 0.0, -3.0)
	# As Navigator.place_people() gives it: the spot, and that a hand placed it (the overlay's `by_hand`).
	occupants.set_spots({}, spot, true)
	await settle()
	check(occupants.group_anchored, "set_spots() is told that the group's spot is a hand's")
	check(at(GANDALF).is_equal_approx(spot) and absf(at(SAM).distance_to(spot) - RoomOccupants.PARTY_PITCH) < 0.01,
		"a hand's group spot wins for the group's players: %s, %s" % [at(GANDALF), at(SAM)])
	var moved: bool = false
	for id: int in FOLLOWERS:
		moved = moved or not at(id).is_equal_approx(before[id])
	check(not moved, "the followers stay beside the player")
	occupants.place(GANDALF)
	var heading: Vector3 = occupants.views[GANDALF].global_transform.basis.z
	check(Vector3(heading.x, 0.0, heading.z).normalized().dot((VIEWER - spot).normalized()) > 0.99, "and face the player there: %s" % heading)
	apart("round a hand's group spot")
	# The role spots passed on with the group's spot as it is (NotableMobs.keep_spots()) leave the hand's word alone.
	occupants.set_spots({}, occupants.group_anchor)
	check(occupants.group_anchored and at(GANDALF).is_equal_approx(spot), "the spot passed on as it is stays a hand's: %s" % at(GANDALF))
	# What `party` says of it is not read any more: the crowd asks nobody but set_spots().
	var asked: Callable = occupants.party
	occupants.party = func() -> Dictionary:
		var said: Dictionary = column.party_figures()
		said["anchored"] = false
		return said
	RoomOccupantsParty.party_changed(occupants)
	occupants.relayout(false)
	check(occupants.group_anchored and at(GANDALF).is_equal_approx(spot), "and `party` no longer says whose the spot is")
	occupants.party = asked
	# The same spot, a hand's no longer (the overlay's line reverted): they go back to the player's side.
	occupants.set_spots({}, spot, false)
	check(not occupants.group_anchored and at(GANDALF).is_equal_approx(before[GANDALF]), "the same spot, no hand's any more, is not stood at: %s" % at(GANDALF))
	occupants.set_spots({}, spot, true)
	check(at(GANDALF).is_equal_approx(spot), "and a hand's again is")
	# The spot is the room's middle and no hand's again: back to the player's side, walking.
	occupants.set_spots({}, Vector3.ZERO, false)
	check(at(GANDALF).is_equal_approx(before[GANDALF]) and at(SAM).is_equal_approx(before[SAM]), "with no hand's spot they stand by the player again: %s" % at(GANDALF))
	await view(false)

# -- A follower in a fight ----------------------------------------------------------------------

func fighting() -> void:
	var before: Dictionary[int, Vector3] = places()
	say("Room.Chars.Update", {"id": WOLF, "fighting": ORC})
	say("Room.Chars.Update", {"id": ORC, "fighting": WOLF})
	var gap: float = at(WOLF).distance_to(at(ORC))
	check(not at(WOLF).is_equal_approx(before[WOLF]) and absf(gap - RoomOccupants.PAIR_GAP) < 0.01,
		"a follower sent to fight stands by its foe as any fighter: %.2f from it" % gap)
	check(occupants.views[WOLF].moving(), "and walks there")
	for id: int in [GANDALF, SAM, EAGLE, HORSE]:
		check(at(id).distance_to(at(ORC)) > at(WOLF).distance_to(at(ORC)) and (at(id) - at(WOLF)).dot(at(ORC) - at(WOLF)) < 0.0,
			"the rest of the party stands behind the one that is hit: %d at %s" % [id, at(id)])
	apart("a follower fighting")
	say("Room.Chars.Update", {"id": WOLF, "fighting": false})
	say("Room.Chars.Update", {"id": ORC, "fighting": false})
	after_the_hold(occupants)
	check(at(WOLF).is_equal_approx(before[WOLF]), "the fight over, it comes back to its place: %s against %s" % [at(WOLF), before[WOLF]])
	say("Room.Chars.Update", {"id": 52, "fighting": "you"})
	apart("an attacker on the player")
	say("Room.Chars.Update", {"id": 52, "fighting": false})
	after_the_hold(occupants)
	await view(false)

# -- Clicks, and the marks ----------------------------------------------------------------------

func bond(id: int) -> EntityView.Bond:
	return occupants.views[id].bond

func clicks_and_marks() -> void:
	check(bond(GANDALF) == EntityView.Bond.GROUP and bond(SAM) == EntityView.Bond.GROUP and bond(EAGLE) == EntityView.Bond.FOLLOWER
		and bond(WOLF) == EntityView.Bond.FOLLOWER and bond(HORSE) == EntityView.Bond.FOLLOWER and bond(ORC) == EntityView.Bond.NONE,
		"the group's players and the followers are marked, the crowd is not")
	var ring: MeshInstance3D = occupants.views[EAGLE].get_node_or_null("Bond")
	check(ring != null and ring.visible and occupants.views[ORC].get_node_or_null("Bond") == null, "the mark is a ring on the ground")
	# A click on the screen where the wolf stands, as InputController has it: pick(), then the fight's select.
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 14.0, 14.0), Vector3(0.0, 0.0, 0.0))
	camera.current = true
	await settle()
	var point: Vector2 = camera.unproject_position(occupants.views[WOLF].global_position + Vector3(0.0, 1.0, 0.0))
	clicked.clear()
	var hit: int = occupants.pick(point, camera)
	director.targets.select(hit)
	check(hit == WOLF and clicked == [WOLF], "a click where the wolf stands is a click on its figure: %d, %s" % [hit, clicked])
	check(column.picked == 31 and director.targets.selected == WOLF, "a click on a follower's figure makes it the one orders go to: %d, %d" % [column.picked, director.targets.selected])
	check(bond(WOLF) == EntityView.Bond.PICKED and bond(EAGLE) == EntityView.Bond.FOLLOWER, "and its figure shows the pick")
	var wide: TorusMesh = (occupants.views[WOLF].get_node("Bond") as MeshInstance3D).mesh
	check(is_equal_approx(wide.outer_radius, EntityView.BOND_RING_PICKED.y), "with the wider ring: %.2f" % wide.outer_radius)
	# The same as its line clicked.
	var by_figure: Array = [column.picked, director.targets.selected]
	hit = occupants.pick(point, camera)
	director.targets.select(hit)
	check(column.picked == 0 and director.targets.selected == WOLF and bond(WOLF) == EntityView.Bond.FOLLOWER,
		"a second click on it: orders go to all again, the mark is the follower's again")
	column.click_follower(31)
	check([column.picked, director.targets.selected] == by_figure and bond(WOLF) == EntityView.Bond.PICKED, "a click on its line does what the click on its figure did: %s" % [by_figure])
	column.click_follower(31)
	check(column.picked == 0 and bond(WOLF) == EntityView.Bond.FOLLOWER, "and again, what the second did")
	director.targets.select(ORC)
	var picked_before: int = column.picked
	occupants.figure_clicked.emit(GANDALF)
	check(director.targets.selected == ORC and column.picked == picked_before and not column.click_figure(GANDALF),
		"a click on a member's figure changes neither the target nor the orders")
	# The eagle picked, then an orc clicked: the orc is the target, the eagle still the one.
	occupants.figure_clicked.emit(EAGLE)
	director.targets.select(EAGLE)
	check(column.picked == 30 and not column.click_figure(ORC), "an orc's figure is nobody of the group")
	director.targets.select(ORC)
	check(column.picked == 30 and bond(EAGLE) == EntityView.Bond.PICKED and director.targets.selected == ORC, "the target changes, the follower picked stays")
	column.set_picked(0)
	check(bond(EAGLE) == EntityView.Bond.FOLLOWER, "back to all: no figure shows the pick")
	camera.queue_free()

func ground_rings(id: int) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for child: Node in occupants.views[id].get_children():
		var piece := child as MeshInstance3D
		if piece != null and piece.visible and piece.mesh is TorusMesh:
			found.append(piece)
	return found

func standing_rings() -> void:
	director.targets.select(ORC)
	for id: int in [52, 53, 54, 55]:
		check(ground_rings(id).is_empty(), "a figure that is nobody of the group has no circle: %d has %d" % [id, ground_rings(id).size()])
	for id: int in [GANDALF, SAM, EAGLE, WOLF]:
		var rings: Array[MeshInstance3D] = ground_rings(id)
		check(rings.size() == 1, "one of the group has one circle: %d has %d" % [id, rings.size()])
		if rings.size() != 1:
			continue
		var torus: TorusMesh = rings[0].mesh
		var drawn := rings[0].material_override as StandardMaterial3D
		check(torus.outer_radius - torus.inner_radius < 0.03 and drawn != null and drawn.albedo_color.a <= 0.4
			and drawn.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "and it is thin and faint: %d" % id)
	occupants.views[SAM].marks.set_peril(true)
	var hurt := ground_rings(SAM)[0].material_override as StandardMaterial3D
	check(Color(hurt.albedo_color, 1.0).is_equal_approx(EntityView.PERIL_COLOUR) and hurt.albedo_color.a <= 0.4,
		"close to death the circle is the danger colour, as faint: %s" % hurt.albedo_color)
	occupants.views[SAM].marks.set_peril(false)

# -- Leaving ------------------------------------------------------------------------------------

func leaving() -> void:
	var before: Dictionary[int, Vector3] = places()
	# The eagle leaves the group but stays in the room: no mark, a place with the crowd, nobody else moved.
	say("Group.Remove", 30)
	check(bond(EAGLE) == EntityView.Bond.NONE and not occupants.views[EAGLE].get_node("Bond").visible, "out of the group: the mark is gone")
	check(not occupants._party_at.has(EAGLE) and RoomOccupantsFloor.on_floor(occupants, at(EAGLE)) and occupants.views[EAGLE].moving(), "and it walks to a place of the crowd's")
	var kept: bool = true
	for id: int in [GANDALF, SAM, WOLF, HORSE]:
		kept = kept and at(id).is_equal_approx(before[id])
	check(kept, "nobody else of the party moves")
	# A member leaves the room: their place is free, the others keep theirs.
	say("Room.Chars.Remove", GANDALF)
	check(not occupants.views.has(GANDALF) and at(SAM).is_equal_approx(before[SAM]) and at(WOLF).is_equal_approx(before[WOLF])
		and at(HORSE).is_equal_approx(before[HORSE]), "a member leaving the room moves nobody")
	# Back in the room: the first free place of the side, which is the one left.
	say("Room.Chars.Add", {"id": GANDALF, "name": "*Gandalf*", "type": "ally", "position": "standing"})
	check(at(GANDALF).is_equal_approx(before[GANDALF]) and bond(GANDALF) == EntityView.Bond.GROUP, "back, they take the place left free: %s" % at(GANDALF))
	# A follower left behind in another room: the wolf's figure here, if any, is not it.
	say("Group.Update", {"id": 31, "mapid": 200})
	check(bond(WOLF) == EntityView.Bond.NONE and not occupants._party_at.has(WOLF), "a follower known to be elsewhere: the wolf here is not it")
	say("Group.Update", {"id": 31, "mapid": 100})
	check(bond(WOLF) == EntityView.Bond.FOLLOWER and occupants._party_at.has(WOLF), "back in the room, it is the player's again")
	# The group gone: everyone is the crowd's.
	say("Group.Set", [])
	var none: bool = occupants._party_at.is_empty()
	for id: int in occupants.views:
		none = none and bond(id) == EntityView.Bond.NONE
	check(none, "no group: nobody is marked, nobody stands by the player")
	apart("no group")
	for node: Node in [column, occupants, director, group, chars]:
		node.queue_free()
	await settle()
