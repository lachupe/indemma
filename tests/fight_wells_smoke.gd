# tier: fast
extends "res://tests/test_support.gd"

const HALL: Dictionary = {
	"1": {"cell": Vector3i(0, 0, 0), "terrain": "INDOORS", "name": "A Wide Hall", "exits": {"up": "2", "down": "3"}},
	"2": {"cell": Vector3i(0, 0, 1), "terrain": "INDOORS", "name": "A Loft", "exits": {"down": "1"}},
	"3": {"cell": Vector3i(0, 0, -1), "terrain": "INDOORS", "name": "A Cellar", "exits": {"up": "1"}},
}
const FLOOR: Rect2 = Rect2(-8.0, -8.0, 16.0, 16.0)
const NORTH := Vector3(0.0, 0.0, -1.0)
const COUNTS: Array[int] = [1, 3, 10]
const BODY: float = 0.6
const FEET: float = 0.2
const LAST_ROW: float = 7.0
const STAIR_WELL: float = 1.8
const PINPOINT: float = 0.1
const FIRST: int = 41
const HORDE: int = 30

var failed: bool = false
var app: MapExplorer
var link: OfflineLink = detached_link()
var chars: RoomChars
var occupants: RoomOccupants
var view: MapRoomView
var viewer: Vector3
var facing: Vector3
var from_eyes: bool

func run() -> void:
	stage()
	for eyes: bool in [false, true]:
		for way: Vector3 in [NORTH, Vector3.RIGHT]:
			for count: int in COUNTS:
				look(eyes, way)
				one_well_under_a_fighter(count)
				every_place_a_well(count)
				no_wells(count)
			look(eyes, way)
			shrinking_fight()
			horde()
		look(eyes, NORTH)
		pair_and_joiner()
		await rider()
		join_and_leave()
		moved_one_stays_when_its_wanted_place_clears()
		target_moves_away()
		pair_formed_anew()
		strip_of_floor()
		narrow_strip()
		all_well()
		await look_in_fight()
	squeezed_out_of_wells()
	fights_on_ledges()
	lines_beside_a_well()
	occupants.queue_free()
	view.queue_free()
	chars.free()
	await settle()
	await room_drawn_late()
	print("fight wells smoke " + ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func stage() -> void:
	chars = RoomChars.new()
	occupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	view = MapRoomView.new()
	view.id = "made-up"
	root.add_child(view)
	RoomArea.keep(view, whole_floor())

func whole_floor() -> ActiveArea:
	return zone_of([FLOOR.position, Vector2(FLOOR.end.x, FLOOR.position.y), FLOOR.end, Vector2(FLOOR.position.x, FLOOR.end.y)])

func zone_of(outline: Array[Vector2]) -> ActiveArea:
	return ActiveArea.zoned(PackedVector2Array(outline), Vector3.ZERO, 1.0, [])

func look(eyes: bool, way: Vector3) -> void:
	from_eyes = eyes
	facing = way
	viewer = -way * 3.0

func says(what: String) -> String:
	return "%s, facing %s, %s" % ["from the eyes" if from_eyes else "on the map", facing, what]

func fighters(count: int, foe: Variant = "you") -> void:
	var crowd: Array = []
	for index: int in range(count):
		crowd.append({"id": FIRST + index, "name": "an orc", "type": "npc", "position": "standing", "fighting": foe})
	chars.apply_set(crowd)

func lay(drawn: bool, floor_rect: Rect2 = FLOOR) -> Dictionary[int, Vector3]:
	occupants.ground_view = view if drawn else null
	occupants.set_viewer(viewer, facing, true, floor_rect, [], facing, from_eyes)
	return places()

func places() -> Dictionary[int, Vector3]:
	var found: Dictionary[int, Vector3] = {}
	for id: int in occupants.views:
		found[id] = occupants.stand_point(id, occupants.mob_of(id))
	return found

func set_wells(wells: Array[Rect2]) -> void:
	view.kept_clear.assign(wells)

func well_at(at: Vector3, size: float) -> Rect2:
	return Rect2(at.x - size * 0.5, at.z - size * 0.5, size, size)

func in_well(at: Vector3, radius: float = BODY) -> bool:
	return RoomExits.in_stairwell(view, view.to_local(at), radius)

func nobody_in_a_well(found: Dictionary[int, Vector3], where: String) -> void:
	var radius: float = BODY * occupants.crowd_scale - 0.001
	var inside: PackedStringArray = []
	for id: int in found:
		if in_well(found[id], radius):
			inside.append("%d at %s" % [id, found[id]])
	check(inside.is_empty(), "%s: nobody stands in a well: %s" % [where, inside])

func nobody_on_another(found: Dictionary[int, Vector3], where: String) -> void:
	var least: float = BODY * occupants.crowd_scale
	var ids: Array[int] = []
	ids.assign(found.keys())
	for a: int in range(ids.size()):
		check(flat(found[ids[a]], viewer) >= least - 0.01, "%s: %d is off the player: %.2f" % [where, ids[a], flat(found[ids[a]], viewer)])
		for b: int in range(a):
			var gap: float = flat(found[ids[a]], found[ids[b]])
			check(gap >= least - 0.01, "%s: %d and %d stand apart: %.2f" % [where, ids[a], ids[b], gap])

func flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

func round_the_player(found: Dictionary[int, Vector3], where: String) -> void:
	for id: int in found:
		check(flat(found[id], viewer) <= LAST_ROW, "%s: %d stands round the player: %.2f away" % [where, id, flat(found[id], viewer)])
		var heading: Vector3 = occupants.views[id].global_transform.basis.z
		var towards: Vector3 = viewer - found[id]
		check(Vector2(heading.x, heading.z).normalized().dot(Vector2(towards.x, towards.z).normalized()) > 0.99, "%s: %d faces the player" % [where, id])

func one_well_under_a_fighter(count: int) -> void:
	fighters(count)
	var plain: Dictionary[int, Vector3] = lay(false)
	check(plain.size() == count, says("%d fighters stand: %d" % [count, plain.size()]))
	for hit: int in plain:
		var where: String = says("%d fighters, a well where %d would stand" % [count, hit])
		set_wells([well_at(plain[hit], STAIR_WELL)])
		check(in_well(plain[hit], FEET), where + ": the well is under it")
		var found: Dictionary[int, Vector3] = lay(true)
		nobody_in_a_well(found, where)
		nobody_on_another(found, where)
		round_the_player(found, where)
		if count == 1 and from_eyes:
			var towards: Vector3 = found[hit] - viewer
			towards.y = 0.0
			check(towards.angle_to(facing) <= RoomOccupants.EYES_LIMIT - atan2(RoomOccupants.BODY_HALF_WIDTH, towards.length()) + 0.001,
				"%s: it stays in view: %s" % [where, towards])
		occupants.relayout(false)
		var again: Dictionary[int, Vector3] = places()
		for id: int in found:
			check(again[id].is_equal_approx(found[id]), "%s: %d stays when nothing changed" % [where, id])

func every_place_a_well(count: int) -> void:
	fighters(count)
	var plain: Dictionary[int, Vector3] = lay(false)
	var wells: Array[Rect2] = []
	for id: int in plain:
		wells.append(well_at(plain[id], PINPOINT))
	set_wells(wells)
	var where: String = says("%d fighters, a well at each one's place" % count)
	var found: Dictionary[int, Vector3] = lay(true)
	nobody_in_a_well(found, where)
	nobody_on_another(found, where)

func no_wells(count: int) -> void:
	fighters(count)
	set_wells([])
	var plain: Dictionary[int, Vector3] = lay(false)
	var found: Dictionary[int, Vector3] = lay(true)
	for id: int in plain:
		check(found[id].is_equal_approx(plain[id]), says("%d fighters, no well: %d stands as ever" % [count, id]))

func pair_and_joiner() -> void:
	chars.apply_set([{"id": 10, "name": "an orc", "type": "npc", "position": "standing", "fighting": 11},
		{"id": 11, "name": "a dwarf", "type": "npc", "position": "standing", "fighting": 10},
		{"id": 12, "name": "a warg", "type": "npc", "position": "standing", "fighting": 10}])
	set_wells([])
	var plain: Dictionary[int, Vector3] = lay(true)
	for hit: int in plain:
		var where: String = says("a pair and a joiner, a well where %d would stand" % hit)
		set_wells([well_at(plain[hit], PINPOINT)])
		check(in_well(plain[hit], 0.0), where + ": the well is under it")
		var found: Dictionary[int, Vector3] = lay(true)
		nobody_in_a_well(found, where)
		nobody_on_another(found, where)
		check(absf(flat(found[10], found[11]) - RoomOccupants.PAIR_GAP) < 0.01, "%s: the pair stands at its reach: %.2f" % [where, flat(found[10], found[11])])

func rider() -> void:
	chars.apply_set([{"id": 1, "name": "a trained horse", "type": "npc", "position": "standing"},
		{"id": 2, "name": "an orc", "type": "npc", "position": "riding", "riding": 1, "fighting": "you"}])
	await settle(20)
	set_wells([])
	var plain: Vector3 = lay(true)[1]
	var where: String = says("a rider, a well under its mount")
	set_wells([well_at(plain, PINPOINT)])
	check(in_well(plain, 0.0), where + ": the well is under it")
	var found: Vector3 = lay(true)[1]
	check(not in_well(found), "%s: the mount stands out of it: %s" % [where, found])
	check(flat(found, viewer) <= LAST_ROW + 1.0, "%s: and by the player: %.2f" % [where, flat(found, viewer)])

func join_and_leave() -> void:
	var middle: Vector3 = viewer + facing * RoomOccupantsFight.FULL_REACH
	set_wells([well_at(middle, 2.0)])
	for count: int in [1, 2, 3]:
		fighters(count)
		var plain: Dictionary[int, Vector3] = lay(false)
		check(in_well(plain[FIRST]), says("%d fighters: the first would stand in the well" % count))
	fighters(1)
	var before: Dictionary[int, Vector3] = lay(true)
	var lead: int = lead_of(before)
	for step: int in range(4):
		var where: String = says("joining and leaving, step %d" % step)
		if step < 2:
			chars.apply_add({"id": FIRST + 1 + step, "name": "an orc", "type": "npc", "position": "standing", "fighting": "you"})
		else:
			chars.apply_remove(FIRST + step - 2)
		var found: Dictionary[int, Vector3] = places()
		var last: int = lead
		lead = lead_of(found)
		check(found.size() == [2, 3, 2, 1][step], "%s: %d stand" % [where, found.size()])
		nobody_in_a_well(found, where)
		nobody_on_another(found, where)
		for id: int in found:
			if before.has(id) and (id != lead or id == last):
				check(found[id].is_equal_approx(before[id]), "%s: %d keeps the place it has: %s, was %s" % [where, id, found[id], before[id]])
		before = found

func lead_of(found: Dictionary[int, Vector3]) -> int:
	return found.keys().filter(func(id: int) -> bool: return occupants.line.stands_first(id))[0]

func shrinking_fight() -> void:
	var near: float = RoomOccupantsFight.FULL_REACH
	set_wells([])
	fighters(10)
	var plain: Dictionary[int, Vector3] = lay(false)
	var wells: Array[Rect2] = []
	for id: int in plain:
		if id > FIRST:
			wells.append(well_at(plain[id], PINPOINT))
	for last: int in range(FIRST + 1, FIRST + 10):
		var where: String = says("ten fighters falling until %d is left" % last)
		set_wells([])
		fighters(1)
		var alone: Vector3 = lay(false)[FIRST]
		fighters(10)
		set_wells(wells)
		check(not in_well(alone), where + ": the place of one alone is clear")
		var found: Dictionary[int, Vector3] = lay(true)
		check(flat(found[last], viewer) > near + 0.5, "%s: it starts in a farther row: %.2f" % [where, flat(found[last], viewer)])
		for id: int in range(FIRST, FIRST + 10):
			if id == last:
				continue
			chars.apply_remove(id)
			var before: float = flat(found[last], viewer)
			found = places()
			nobody_in_a_well(found, where)
			nobody_on_another(found, where)
			check(flat(found[last], viewer) <= before + 0.01, "%s: it never steps back: %.2f, was %.2f" % [where, flat(found[last], viewer), before])
		check(found.size() == 1 and flat(found[last], viewer) <= near + 0.01, "%s: it stands in reach: %.2f" % [where, flat(found[last], viewer)])
		occupants.relayout(false)
		check(places()[last].is_equal_approx(found[last]), where + ": and stays there")

func horde() -> void:
	set_wells([])
	fighters(HORDE)
	var plain: Dictionary[int, Vector3] = lay(false)
	check(plain.size() == HORDE, says("%d fighters stand: %d" % [HORDE, plain.size()]))
	var wells: Array[Rect2] = []
	for id: int in plain:
		wells.append(well_at(plain[id], PINPOINT))
	set_wells(wells)
	var where: String = says("%d fighters, a well at each one's place" % HORDE)
	var found: Dictionary[int, Vector3] = lay(true)
	nobody_in_a_well(found, where)
	nobody_on_another(found, where)
	occupants.relayout(false)
	var again: Dictionary[int, Vector3] = places()
	for id: int in found:
		check(again[id].is_equal_approx(found[id]), "%s: %d stays when nothing changed" % [where, id])

func fighter(id: int, name: String, foe: Variant) -> Dictionary:
	return {"id": id, "name": name, "type": "npc", "position": "standing", "fighting": foe}

func moved_one_stays_when_its_wanted_place_clears() -> void:
	set_wells([well_at(viewer + facing * RoomOccupantsFight.FULL_REACH, PINPOINT)])
	fighters(1)
	check(in_well(lay(false)[FIRST]), says("alone, the fighter would stand in the well"))
	var moved: Vector3 = lay(true)[FIRST]
	var where: String = says("a fighter moved off a well")
	for change: int in range(4):
		if change < 2:
			chars.apply_add(fighter(FIRST + 1 + change, "an orc", "you"))
		else:
			chars.apply_remove(FIRST + change - 1)
		var found: Dictionary[int, Vector3] = places()
		check(found[FIRST].is_equal_approx(moved), "%s: it keeps its place at change %d: %s, was %s" % [where, change, found[FIRST], moved])
		nobody_in_a_well(found, where)
		nobody_on_another(found, where)

func target_moves_away() -> void:
	var spot: Vector3 = viewer + facing * 4.0
	set_wells([])
	chars.apply_set([fighter(20, "a shopkeeper", null), fighter(12, "a warg", 20)])
	occupants.set_spots({"shopkeeper": spot}, Vector3.ZERO)
	var plain: Dictionary[int, Vector3] = lay(false)
	var where: String = says("one fighting a keeper")
	check(flat(plain[20], spot) < 0.01, "%s: the keeper is at its spot: %s" % [where, plain[20]])
	set_wells([well_at(plain[12], PINPOINT)])
	var moved: Vector3 = lay(true)[12]
	check(not in_well(moved), "%s: it is moved off the well: %s" % [where, moved])
	occupants.set_spots({"shopkeeper": spot}, Vector3.ZERO)
	check(places()[12].is_equal_approx(moved), "%s: it keeps its place while the keeper stands: %s" % [where, places()[12]])
	var away: Vector3 = spot - (moved - spot).normalized() * 3.0
	check(flat(moved, away) > flat(moved, spot) + 0.5, where + ": the keeper's new spot is farther from it")
	occupants.set_spots({"shopkeeper": away}, Vector3.ZERO)
	var found: Vector3 = places()[12]
	check(absf(flat(found, away) - RoomOccupants.PAIR_GAP) < 0.01, "%s: the keeper gone from it, it follows: %.2f off" % [where, flat(found, away)])
	check(not in_well(found), "%s: and stands in no well: %s" % [where, found])
	occupants.set_spots({}, Vector3.ZERO)

func pair_formed_anew() -> void:
	chars.apply_set([fighter(10, "an orc", 11), fighter(11, "a dwarf", 10), fighter(12, "a warg", 10)])
	set_wells([])
	var plain: Dictionary[int, Vector3] = lay(true)
	set_wells([well_at(plain[12], PINPOINT)])
	var where: String = says("a joiner moved off a well, then fought by its foe")
	check(not in_well(lay(true)[12]), where + ": it is moved")
	chars.apply_update({"id": 10, "fighting": 12})
	var found: Dictionary[int, Vector3] = places()
	var between: Vector3 = found[12] - found[10]
	check(flat(found[10], found[12]) < Vector2(RoomOccupants.PAIR_GAP, RoomOccupantsFight.FILE_PITCH).length() + 0.01 and absf(between.dot(occupants.field.axis)) > RoomOccupants.PAIR_GAP * 0.5,
		"%s: the new pair stands a file apart at the most, each on its own half: %s" % [where, between])
	nobody_in_a_well(found, where)
	nobody_on_another(found, where)

func strip_of_floor() -> void:
	set_wells([Rect2(-9.0, -9.0, 18.0, 14.0)])
	viewer = Vector3(0.0, 0.0, 6.0)
	for count: int in COUNTS:
		fighters(count)
		var where: String = says("%d fighters, a strip of floor out of the wells" % count)
		for id: int in lay(false):
			check(in_well(places()[id]), "%s: %d would stand in the well" % [where, id])
		var found: Dictionary[int, Vector3] = lay(true)
		nobody_in_a_well(found, where)
		nobody_on_another(found, where)

func narrow_strip() -> void:
	set_wells([Rect2(-9.0, -9.0, 18.0, 15.6)])
	viewer = Vector3(0.0, 0.0, 5.0)
	check(in_well(Vector3(0.0, 0.0, 7.0)) and not in_well(Vector3(0.0, 0.0, 7.0), FEET), says("a full step in from the wall there is no room for a body"))
	fighters(3)
	var where: String = says("3 fighters, a narrow strip along the wall")
	var found: Dictionary[int, Vector3] = lay(true)
	nobody_in_a_well(found, where)
	nobody_on_another(found, where)

func all_well() -> void:
	set_wells([Rect2(-9.0, -9.0, 18.0, 18.0)])
	viewer = -facing * 3.0
	for count: int in COUNTS:
		fighters(count)
		var found: Dictionary[int, Vector3] = lay(true)
		for id: int in found:
			check(flat(found[id], viewer) < 0.01, says("%d fighters, no floor but wells: %d stands on the player's own place: %s" % [count, id, found[id]]))

func look_in_fight() -> void:
	set_wells([])
	viewer = -facing * 3.0
	fighters(6)
	chars.receive(Protocol.ROOM_INFO, {"id": 705, "name": "A Wide Hall"})
	chars.receive(Protocol.ROOM_CHARS_SET, chars.occupants.values().duplicate(true))
	lay(true)
	chars.apply_remove(FIRST)
	await settle(2)
	chars.apply_add({"id": FIRST + 9, "name": "an orc", "type": "npc", "position": "standing", "fighting": "you"})
	for id: int in occupants.views:
		occupants.place(id)
	var people: Array[Dictionary] = []
	for id: int in chars.order:
		people.append(chars.occupants[id].duplicate())
	var stood: Dictionary[int, Vector3] = places()
	var drawn: Dictionary[int, EntityView] = occupants.views.duplicate()
	chars.receive(Protocol.ROOM_INFO, {"id": 705, "name": "A Wide Hall"})
	chars.receive(Protocol.ROOM_CHARS_SET, people)
	check(places() == stood, says("a look in a fight moves nobody: %s, stood %s" % [places(), stood]))
	for id: int in drawn:
		check(is_instance_valid(drawn[id]) and occupants.views.get(id) == drawn[id], says("a look builds nobody anew: %d" % id))
		check(not is_instance_valid(drawn[id]) or not drawn[id].moving(), says("a look walks nobody: %d" % id))
	chars.receive(Protocol.ROOM_INFO, {"id": 706, "name": "A Wide Hall"})
	chars.receive(Protocol.ROOM_CHARS_SET, people)
	for id: int in drawn:
		check(occupants.views.get(id) != drawn[id], says("another room builds everyone anew: %d" % id))

func squeezed_out_of_wells() -> void:
	look(false, NORTH)
	viewer = Vector3(0.0, 0.0, 6.0)
	set_wells([Rect2(-9.0, -9.0, 18.0, 13.0)])
	fighters(8, null)
	var found: Dictionary[int, Vector3] = lay(true, Rect2(-3.0, -8.0, 6.0, 16.0))
	check(occupants.overflow_count() == 0, "a crowd squeezed between a well and the wall all have a place: %d have none" % occupants.overflow_count())
	nobody_in_a_well(found, "the squeezed crowd")
	nobody_on_another(found, "the squeezed crowd")

const LEDGES: Dictionary[String, Array] = {
	"a ledge 3 wide": [Vector2(-1.5, -8.0), Vector2(1.5, -8.0), Vector2(1.5, 8.0), Vector2(-1.5, 8.0)],
	"a ledge 4 wide": [Vector2(-2.0, -8.0), Vector2(2.0, -8.0), Vector2(2.0, 8.0), Vector2(-2.0, 8.0)],
	"a ledge that turns a corner": [Vector2(-1.5, -6.0), Vector2(6.0, -6.0), Vector2(6.0, -3.0), Vector2(1.5, -3.0), Vector2(1.5, 6.0), Vector2(-1.5, 6.0)],
}
const LEDGE_FIGHTERS: Array[int] = [1, 5, 25]

func fights_on_ledges() -> void:
	set_wells([])
	for ledge: String in LEDGES:
		var outline: Array[Vector2] = []
		outline.assign(LEDGES[ledge])
		RoomArea.keep(view, zone_of(outline))
		for eyes: bool in [false, true]:
			look(eyes, NORTH)
			for count: int in LEDGE_FIGHTERS:
				for foe: String in ["you", "each other"]:
					fighters(count, "you")
					if foe != "you":
						for index: int in range(count / 2 * 2):
							chars.apply_update({"id": FIRST + index, "fighting": FIRST + (index + 1 if index % 2 == 0 else index - 1)})
					var where: String = says("%d on %s fighting %s" % [count, ledge, foe])
					var found: Dictionary[int, Vector3] = lay(true)
					var off: Array[int] = found.keys().filter(func(id: int) -> bool:
						return not Geometry2D.is_point_in_polygon(Vector2(found[id].x, found[id].z), PackedVector2Array(outline)))
					check(off.is_empty(), "%s: nobody stands off it: %s" % [where, off])
					nobody_on_another(found, where)
	RoomArea.keep(view, whole_floor())

func lines_beside_a_well() -> void:
	var outline: Array[Vector2] = [Vector2(-3.5, -1.0), Vector2(3.5, -1.0), Vector2(3.5, 7.0), Vector2(-3.5, 7.0)]
	RoomArea.keep(view, zone_of(outline))
	occupants.line.sides = func(id: int) -> FriendRules.Whose: return FriendRules.Whose.OURS if id < 200 else FriendRules.Whose.ENEMYS
	for eyes: bool in [false, true]:
		look(eyes, NORTH)
		set_wells([well_at(viewer + Vector3(-2.0, 0.0, 2.0), 0.6)])
		var crowd: Array[Dictionary] = []
		for index: int in range(8):
			crowd.append(fighter(100 + index, "a guard", 200))
			crowd.append(fighter(200 + index, "an orc", 100))
		chars.apply_set(crowd)
		var where: String = says("8 on 8 on a short floor with a well, the player not hit")
		var found: Dictionary[int, Vector3] = lay(true)
		nobody_in_a_well(found, where)
		nobody_on_another(found, where)
		check(is_equal_approx(occupants.crowd_scale, 1.0), "%s: nobody shrinks: %.2f" % [where, occupants.crowd_scale])
		var front: float = facing.dot(found[100] - viewer)
		var foremost: float = -INF
		var hindmost: float = INF
		for id: int in range(101, 108):
			foremost = maxf(foremost, facing.dot(found[id] - viewer))
			hindmost = minf(hindmost, facing.dot(found[id] - viewer))
		check(foremost < 0.2 and hindmost < -0.2, "%s: the back line stands beside the player and behind him: %.2f to %.2f" % [where, foremost, hindmost])
		check(front - foremost > 0.9, "%s: the front stands clear of it: %.2f of %.2f" % [where, front, foremost])
	occupants.line.sides = Callable()
	chars.apply_set([])
	set_wells([])
	RoomArea.keep(view, whole_floor())

const NARROW: float = 2.0

func crowd_and_camera() -> void:
	set_wells([])
	view.kept_clear.clear()
	app.navigator.place_people("1")
	var rig: OrbitRig = app.rig
	await wait_for_size(1.0)
	var full: float = rig.camera.size
	var eyes: float = FirstPersonView.eye_of(app.actor).y - app.actor.global_position.y
	var crowd: Array = []
	for index: int in range(HORDE):
		crowd.append({"id": FIRST + index, "name": "an orc", "type": "npc", "position": "standing"})
	link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
	var middle: Vector3 = occupants.viewer
	occupants.set_viewer(middle, NORTH, true, Rect2(middle.x - NARROW * 0.5, middle.z - 8.0, NARROW, 16.0), [], NORTH, false)
	var small: float = occupants.crowd_scale
	check(small < 0.95, "%d on a deck %.1f wide are drawn smaller: %.2f" % [HORDE, NARROW, small])
	await process_frame
	check(app.actor.scale.x > small and rig.camera.size > full * small, "not at once: the player at %.2f, the camera at %.1f of %.1f" % [app.actor.scale.x, rig.camera.size, full])
	await wait_for_size(small)
	check(absf(app.actor.scale.x - small) < 0.01, "the player shrinks with the rest: %.2f of %.2f" % [app.actor.scale.x, small])
	check(absf(rig.camera.size / full - small) < 0.02, "and the camera comes as much closer: %.2f of %.2f" % [rig.camera.size / full, small])
	var lower: float = FirstPersonView.eye_of(app.actor).y - app.actor.global_position.y
	check(absf(lower / eyes - small) < 0.02, "the eyes stand at the smaller player's height: %.2f of %.2f" % [lower / eyes, small])
	rig.camera.size *= 1.5
	var chosen: float = rig.camera.size
	await settle(10)
	check(absf(rig.camera.size - chosen) < 0.05 * chosen, "a zoom of the player's own is kept in a crowd: %.1f of %.1f" % [rig.camera.size, chosen])
	link.feed([[Protocol.ROOM_CHARS_SET, crowd.slice(0, 1)]])
	await wait_for_size(1.0)
	check(is_equal_approx(app.actor.scale.x, 1.0), "the crowd gone, the player has the size of before: %.2f" % app.actor.scale.x)
	check(absf(rig.camera.size / (chosen / small) - 1.0) < 0.03, "and the camera goes back out by as much: %.1f of %.1f" % [rig.camera.size, chosen / small])

func wait_for_size(size: float) -> void:
	await await_until(func() -> bool: return is_equal_approx(occupants.crowd_shown, size) and absf(app.walker.room_scale - size) < 0.005, 20.0, "the crowd's size %.2f" % size)
	await settle(30)

func room_drawn_late() -> void:
	var map: MapCatalogue = made_up_catalogue(HALL)
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await process_frame
	app.catalogue = map
	app.overlay = overlay
	app.window.configure(map, overlay, "1")
	app.navigator.confirm_room("1", true)
	await settle(20)
	app.window.settle_now()
	await settle()
	occupants = app.occupants
	view = app.window.view_of("1")
	check(view != null and app.body_view.body_room == "1", "the hall is drawn with the body in it")
	if view == null:
		return
	var kept: Array[Rect2] = view.kept_clear.duplicate()
	for count: int in COUNTS:
		var crowd: Array[Dictionary] = []
		for index: int in range(count):
			crowd.append({"id": FIRST + index, "name": "an orc", "type": "npc", "position": "standing", "fighting": "you"})
		link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
		set_wells(kept)
		app.navigator.place_people("1")
		viewer = occupants.viewer
		occupants.ground_view = null
		occupants.set_viewer(viewer, occupants.viewer_facing, true, occupants.room_rect, [], occupants.look, occupants.eyes)
		var plain: Dictionary[int, Vector3] = {}
		for id: int in occupants.views:
			plain[id] = occupants.world_of(occupants.stand_point(id, occupants.mob_of(id)))
		check(plain.size() == count, "%d fighters stand in the hall: %d" % [count, plain.size()])
		view.kept_clear.append(well_at(view.to_local(plain[FIRST]), STAIR_WELL))
		var where: String = "%d fighters, the hall drawn after they were placed" % count
		check(in_well(plain[FIRST], FEET), where + ": one was put where a well turns out to be")
		app.navigator.room_dressed("1")
		check(occupants.ground_view == view and occupants.viewer.is_equal_approx(viewer), where + ": the room is laid again round the same place")
		var found: Dictionary[int, Vector3] = {}
		for id: int in occupants.views:
			found[id] = occupants.world_of(occupants.stand_point(id, occupants.mob_of(id)))
		nobody_in_a_well(found, where)
		nobody_on_another(found, where)
	await crowd_and_camera()
