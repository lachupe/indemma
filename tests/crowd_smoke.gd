# tier: fast
extends "res://tests/test_support.gd"

const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")

const NAMES: Array = ["an orc", "an orc", "an orc", "an orc", "a warg", "a warg", "a warg", "a soldier", "a soldier",
	"a dwarf", "a hobbit", "a crebain"]
const EPSILON: float = 0.02

var failed: bool = false
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		failed = true
		failures += 1
		if failures <= 30:
			push_error(message)

func run() -> void:
	placements()
	await floors()
	await line_floor()
	await beside_the_view()
	await small_floor()
	await tight_floors()
	floor_passes()
	clearance_batches()
	await whole_deck()
	await measured_floors()
	await side_rock_obstacles()
	await what_lies_there()
	await faced_any_way()
	await kind_areas()
	await few_as_ever()
	await steady_size()
	await size_eases()
	await next_room_laid_once()
	await battle_lines()
	await shapes()
	await knots()
	await everyone_drawn()
	await who_goes_first()
	await own_side_first()
	await pairs_together()
	await turns_taken()
	await fallen_after_a_look()
	await mounted_battle()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("crowd smoke: no --map, the map's rooms skipped")
	else:
		await real_rooms(map_path)
	print("crowd smoke " + ("FAILED (%d)" % failures if failed else "OK"))
	end_test(1 if failed else 0)

func room_of(names: Array) -> RoomChars:
	var chars := RoomChars.new()
	var entries: Array = []
	for index: int in range(names.size()):
		entries.append({"id": index + 10, "name": names[index], "position": "standing"})
	chars.apply_set(entries)
	return chars

## A floor for the checks: `size` across and deep in its own axes, its middle at `middle`, turned `turn` radians
## about the vertical, in a room at `scale`.
class Floor:
	var label: String
	var size: Vector2
	var middle: Vector3
	var turn: float
	var scale: float

	func _init(name: String, across: float, deep: float, at: Vector3 = Vector3.ZERO, turned: float = 0.0, room_scale: float = 1.0) -> void:
		label = name
		size = Vector2(across, deep)
		middle = at
		turn = turned
		scale = room_scale

	## The floor's own axes in the world: its east and its south.
	func east() -> Vector3:
		return Vector3(cos(turn), 0.0, -sin(turn))

	func south() -> Vector3:
		return Vector3(sin(turn), 0.0, cos(turn))

	## A point of the floor's own frame (x east, y south of its middle) in the world.
	func at(local: Vector2) -> Vector3:
		return middle + east() * local.x + south() * local.y

	## A world point in the floor's own frame.
	func local(point: Vector3) -> Vector2:
		var offset: Vector3 = point - middle
		return Vector2(offset.dot(east()), offset.dot(south()))

	func rect() -> Rect2:
		return Rect2(Vector2(middle.x, middle.z) - size * 0.5, size)

	## Where the player stands come in by the side `side` of the floor's own frame ((0, 1) its south), as
	## MapExplorer.player_spot() has it: three sixteenths of the floor in from its middle, facing in.
	func viewer(side: Vector2) -> Vector3:
		return at(side * size * (3.0 / 16.0))

	func facing(side: Vector2) -> Vector3:
		return (east() * -side.x + south() * -side.y).normalized()

	func long_side() -> float:
		return maxf(size.x, size.y)

	## How far `points` reach along the floor's long side.
	func spread(points: Array[Vector3]) -> float:
		var low: float = INF
		var high: float = -INF
		for point: Vector3 in points:
			var along: float = local(point).x if size.x >= size.y else local(point).y
			low = minf(low, along)
			high = maxf(high, along)
		return high - low

## Twelve stood on `ground`, the player come in by `side`, seen `from_eyes` or on the map with the camera behind
## the player. The caller frees the two.
func stand(ground: Floor, side: Vector2, from_eyes: bool, names: Array = NAMES) -> RoomOccupants:
	var chars: RoomChars = room_of(names)
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	occupants.set_room_scale(ground.scale)
	var facing: Vector3 = ground.facing(side)
	occupants.set_viewer(ground.viewer(side), facing, true, ground.rect(), [], facing, from_eyes, ground.turn)
	occupants.rebuild()
	await process_frame
	return occupants

func next_room_laid_once() -> void:
	var chars: RoomChars = room_of(NAMES.slice(0, 4))
	var occupants := RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(chars)
	var north := Vector3(0.0, 0.0, -1.0)
	occupants.set_viewer(Vector3(0.0, 0.0, 3.0), north, false, Rect2(-8.0, -8.0, 16.0, 16.0), [], north)
	occupants.rebuild()
	await process_frame
	var stood: Dictionary[int, Vector3] = {}
	for id: int in occupants.views:
		stood[id] = occupants.views[id].position
	var far := Vector3(160.0, 0.0, 0.0)
	occupants.await_floor()
	occupants.set_anchor(far)
	occupants.set_spots({}, far, false)
	occupants.set_room_scale(0.5)
	check(occupants.views.size() == 4 and occupants.views.keys().all(func(id: int) -> bool: return occupants.views[id].position.is_equal_approx(stood[id])),
		"nobody is laid out for the next room before its floor is given")
	var floor_there := Rect2(156.0, -4.0, 8.0, 8.0)
	occupants.set_viewer(far + Vector3(0.0, 0.0, 1.5), north, true, floor_there, [], north)
	check(occupants.views.values().all(func(view: EntityView) -> bool: return floor_there.has_point(Vector2(view.position.x, view.position.z))),
		"and with its floor given everyone stands on it")
	await close(occupants)

func close(occupants: RoomOccupants) -> void:
	var chars: RoomChars = occupants.chars
	occupants.queue_free()
	await process_frame
	chars.free()

const OVER: int = 8
const A_SIDE: int = 13
const LEAVING: int = 12
const LEAVE_BY: Array[String] = ["remove", "death", "set"]

func crowd_of(count: int) -> Array[String]:
	var names: Array[String] = []
	for index: int in range(count):
		names.append(NAMES[index % NAMES.size()])
	return names

func undrawn_ids(occupants: RoomOccupants) -> Array[int]:
	return occupants.chars.order.filter(func(id: int) -> bool: return not occupants.views.has(id))

func everyone_drawn() -> void:
	var ground := Floor.new("a hall", 48.0, 48.0)
	for way: String in LEAVE_BY:
		var occupants: RoomOccupants = await stand(ground, Vector2(0.0, 1.0), false, crowd_of(RoomOccupants.DRAWN_MOST + OVER))
		var chars: RoomChars = occupants.chars
		check(undrawn_ids(occupants).size() == OVER and RoomOccupantsDrawn.undrawn(occupants) == OVER, "%s: a room over the limit has %d without a figure" % [way, undrawn_ids(occupants).size()])
		var leaving: Array[int] = chars.order.slice(0, LEAVING)
		if way == "set":
			var stay: Array[Dictionary] = []
			for id: int in chars.order.slice(LEAVING):
				stay.append(chars.occupants[id])
			chars.apply_restated(stay)
		else:
			for id: int in leaving:
				if way == "death":
					occupants.mark_dead(id)
				chars.apply_remove(id)
		check(RoomOccupantsDrawn.undrawn(occupants) == 0, "%s: and nobody is said to be missing" % way)
		check(undrawn_ids(occupants).is_empty() and occupants.views.size() == chars.order.size(),
			"%s: with room for all, all have a figure: %s have none" % [way, undrawn_ids(occupants)])
		await settle(2)
		on_floor_apart(ground, points_of(occupants), way + ", those drawn late", occupants)
		await close(occupants)

func who_goes_first() -> void:
	var occupants: RoomOccupants = await stand(Floor.new("a hall", 48.0, 48.0), Vector2(0.0, 1.0), false, crowd_of(RoomOccupants.DRAWN_MOST + OVER))
	var chars: RoomChars = occupants.chars
	var before: Array[int] = occupants.views.keys()
	var last: int = chars.order[-1]
	check(not occupants.views.has(last), "the last listed has no figure")
	chars.apply_update({"id": last, "fighting": "you"})
	check(occupants.views.has(last), "one who starts fighting the player has a figure at once")
	check(before.filter(func(id: int) -> bool: return not occupants.views.has(id)).size() == 1, "and one other makes room for it")
	var steed: int = chars.order[-2]
	chars.apply_update({"id": steed, "riding": "you"})
	check(chars.own_mount() == steed and occupants.views.has(steed), "the player's own mount has a figure")
	chars.apply_update({"id": last, "fighting": null})
	check(occupants.views.has(last), "a figure once drawn stays when its fight ends")
	var rider: int = chars.order[-4]
	var mount: int = chars.order[-5]
	chars.apply_update({"id": rider, "riding": mount, "position": "riding", "fighting": "you"})
	check(occupants.views.has(rider) and occupants.views.has(mount) and occupants.partner_of(rider) == mount,
		"a rider who fights the player is drawn on its mount")
	await close(occupants)

func full_hall(names: Array[String]) -> RoomOccupants:
	return await stand(Floor.new("a hall", 48.0, 48.0), Vector2(0.0, 1.0), false, names)

func directed(occupants: RoomOccupants) -> CombatDirector:
	var director := CombatDirector.new()
	director.vitals = CharVitals.new()
	director.chars = occupants.chars
	director.occupants = occupants
	director.add_child(director.vitals)
	director.watch_pick()
	return director

func own_side_first() -> void:
	var names: Array[String] = crowd_of(RoomOccupants.DRAWN_MOST + OVER)
	names[-1] = "a cave troll"
	var occupants: RoomOccupants = await full_hall(names)
	var chars: RoomChars = occupants.chars
	var director: CombatDirector = directed(occupants)
	var opponent: int = chars.order[-1]
	var picked: int = chars.order[-2]
	var member: int = chars.order[-3]
	var follower: int = chars.order[-4]
	for id: int in [opponent, picked, member, follower]:
		check(not occupants.views.has(id), "%d, listed late, has no figure at first" % id)
	director.vitals.receive("Char.Vitals", {"opponent": "a cave troll"})
	check(director.targets.opponent_id() == opponent and occupants.views.has(opponent), "the opponent has a figure though it does not fight back")
	director.targets.select(picked)
	check(occupants.views.has(picked) and occupants.views.has(opponent), "the figure picked is drawn, and the opponent stays")
	occupants.party = func() -> Dictionary: return {"players": [member], "followers": [follower], "picked": -1}
	RoomOccupantsParty.party_changed(occupants)
	check(occupants.views.has(member) and occupants.views.has(follower), "the group and the followers have figures")
	for id: int in chars.order.slice(0, RoomOccupants.DRAWN_MOST - 4):
		chars.apply_update({"id": id, "fighting": "you"})
	for id: int in [opponent, picked, member, follower]:
		check(occupants.views.has(id), "%d keeps its figure while the rest of the room attacks" % id)
	for id: int in chars.order.slice(RoomOccupants.DRAWN_MOST - 4, RoomOccupants.DRAWN_MOST):
		chars.apply_update({"id": id, "fighting": "you"})
	check(occupants.views.has(opponent) and occupants.views.has(picked), "with more attackers than places the target and the opponent stay")
	check(not occupants.views.has(member) and not occupants.views.has(follower), "and the attackers go before the group")
	check(occupants.views.size() == RoomOccupants.DRAWN_MOST, "never more than the limit: %d" % occupants.views.size())
	director.free()
	await close(occupants)

func split_pairs(occupants: RoomOccupants) -> Array[int]:
	var pairs: Dictionary[int, int] = occupants.chars.mount_pairs()
	return pairs.keys().filter(func(rider: int) -> bool:
		return occupants.views.has(rider) != occupants.views.has(pairs[rider]) or (occupants.views.has(rider) and occupants.partner_of(rider) != pairs[rider]))

func pairs_together() -> void:
	var occupants: RoomOccupants = await full_hall([])
	var chars: RoomChars = occupants.chars
	var people: Array[Dictionary] = [{"id": 1, "name": "a soldier", "type": "npc", "position": "standing"}]
	for index: int in range(1, RoomOccupants.DRAWN_MOST / 2 + OVER):
		people.append({"id": index * 2, "name": "*an Orc*", "type": "enemy", "position": "riding", "desc": "*an Orc* is here, riding a hungry warg."})
		people.append({"id": index * 2 + 1, "name": "a hungry warg", "type": "npc", "position": "standing",
			"desc": "A hungry warg is standing here, ridden by *an Orc*."})
	chars.apply_set(people)
	check(split_pairs(occupants).is_empty(), "a room of riders over the limit: no rider without its mount: %s" % [split_pairs(occupants)])
	var last: int = people[-2]["id"]
	check(not occupants.views.has(last), "the last rider has no figure")
	chars.apply_update({"id": last, "fighting": "you"})
	check(occupants.views.has(last) and split_pairs(occupants).is_empty(), "it attacks: drawn with its mount, and a whole pair makes room: %s" % [split_pairs(occupants)])
	chars.apply_update({"id": int(people[-4]["id"]) + 1, "fighting": "you"})
	check(split_pairs(occupants).is_empty(), "a mount that attacks brings its rider: %s" % [split_pairs(occupants)])
	chars.apply_remove(1)
	chars.apply_add({"id": 900, "name": "a dwarf", "type": "npc", "position": "standing", "fighting": "you"})
	check(occupants.views.has(900) and split_pairs(occupants).is_empty(), "one on foot comes in and attacks: still no pair is split: %s" % [split_pairs(occupants)])
	check(occupants.views.size() <= RoomOccupants.DRAWN_MOST, "never more than the limit: %d" % occupants.views.size())
	await close(occupants)

func turns_taken() -> void:
	var names: Array[String] = crowd_of(RoomOccupants.DRAWN_MOST + OVER)
	names[0] = "a cave troll"
	var occupants: RoomOccupants = await full_hall(names)
	var chars: RoomChars = occupants.chars
	var director: CombatDirector = directed(occupants)
	director.vitals.receive("Char.Vitals", {"opponent": "a cave troll"})
	var one: int = chars.order[-1]
	var other: int = chars.order[-2]
	chars.apply_update({"id": one, "fighting": "you"})
	chars.apply_update({"id": one, "fighting": null})
	chars.apply_update({"id": other, "fighting": "you"})
	check(occupants.views.has(one) and occupants.views.has(other), "two listed late attack in turn: both have a figure")
	var figures: Array[EntityView] = [occupants.views[one], occupants.views[other]]
	for turn: int in range(4):
		var attacker: int = one if turn % 2 == 0 else other
		chars.apply_update({"id": other if attacker == one else one, "fighting": null})
		chars.apply_update({"id": attacker, "fighting": "you"})
		check(occupants.view_of(one) == figures[0] and occupants.view_of(other) == figures[1], "turn %d: neither takes the other's figure" % turn)
	director.free()
	await close(occupants)

func fallen_after_a_look() -> void:
	var occupants: RoomOccupants = await full_hall(["an orc", "a warg"])
	var chars: RoomChars = occupants.chars
	var info: Dictionary = {"id": 705, "name": "Market Square"}
	chars.receive("Room.Info", info)
	chars.receive("Room.Chars.Set", [{"id": 20, "name": "an orc"}, {"id": 21, "name": "a warg"}, {"id": 22, "name": "a troll"}])
	occupants.mark_dead(20)
	chars.receive("Room.Chars.Remove", 20)
	check(occupants.corpse_points().size() == 1, "the dead lies where it fell")
	occupants.mark_dead(21)
	chars.receive("Room.Chars.Set", [{"id": 22, "name": "a troll"}])
	check(occupants.corpse_points().size() == 2, "a list of the people alone leaves the dead lying")
	var troll: EntityView = occupants.view_of(22)
	chars.receive("Room.Info", info)
	chars.receive("Room.Chars.Set", [{"id": 22, "name": "a troll"}])
	check(occupants.corpse_points().size() == 2, "a look leaves the dead to the listing that comes with it")
	occupants.corpses.listed([{"index": 0, "line": "The corpse of a warg is lying here.", "keyword": "corpse"}], true)
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + 0.2).timeout
	check(occupants.corpse_points().size() == 1 and occupants.corpses.here[0].name == "warg", "and the one it leaves out goes")
	check(occupants.view_of(22) == troll, "and nobody else is drawn anew")
	await close(occupants)

func mounted_battle() -> void:
	var occupants: RoomOccupants = await stand(Floor.new("a hall", 48.0, 48.0), Vector2(0.0, 1.0), false, [])
	occupants.player = EntityView.new()
	root.add_child(occupants.player)
	var chars: RoomChars = occupants.chars
	var people: Array[Dictionary] = [{"id": 1, "name": "a white horse", "type": "npc", "position": "standing", "riding": "you"}]
	for index: int in range(1, A_SIDE * 2):
		var rider: int = index * 2
		var foe: Variant = "you" if index == A_SIDE else ((index + A_SIDE) % (A_SIDE * 2)) * 2
		people.append({"id": rider, "name": "*an Orc*" if index >= A_SIDE else "Rider%d" % index, "type": "enemy" if index >= A_SIDE else "ally",
			"position": "riding", "riding": rider + 1, "fighting": foe})
		people.append({"id": rider + 1, "name": "a hungry warg" if index >= A_SIDE else "a pony", "type": "npc", "position": "standing"})
	chars.apply_set(people)
	check(RoomOccupantsDrawn.undrawn(occupants) == 0 and occupants.views.size() == people.size(),
		"%d against %d, all mounted: everyone is drawn, %d of %d" % [A_SIDE, A_SIDE, occupants.views.size(), people.size()])
	check(occupants.riders() == A_SIDE * 2 - 1 and occupants.own_mount_view() == occupants.views[1], "and every rider sits its mount: %d" % occupants.riders())
	await settle(2)
	occupants.player.queue_free()
	await close(occupants)

## Where everyone in `occupants` stands, on the level.
func points_of(occupants: RoomOccupants) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for id: int in occupants.views:
		var at: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
		points.append(Vector3(at.x, 0.0, at.z))
	return points

func on_floor_apart(ground: Floor, points: Array[Vector3], where: String, occupants: RoomOccupants) -> void:
	var s: float = ground.scale
	var margin: float = (RoomOccupants.WALL_MARGIN if occupants.crowd_pitch > 0.999 else RoomOccupants.HALF_WIDTH) * s * occupants.crowd_scale
	var half := Vector2(maxf(0.0, ground.size.x * 0.5 - margin), maxf(0.0, ground.size.y * 0.5 - margin))
	for point: Vector3 in points:
		var local: Vector2 = ground.local(point)
		check(absf(local.x) <= half.x + EPSILON * s and absf(local.y) <= half.y + EPSILON * s,
			"%s: %s is on the floor (%s of ±%s in its own frame)" % [where, point, local, half])
	var nearest: float = INF
	for a: int in range(points.size()):
		for b: int in range(a + 1, points.size()):
			nearest = minf(nearest, points[a].distance_to(points[b]))
	check(nearest >= occupants.person_room() - 0.01 * s, "%s: nobody stands on anybody, %.2f apart at the nearest (scale %.2f)" % [where, nearest, s])

## Everyone where the view sees them: no nearer than a keeper stands; on the map ahead of the player within its
## limits, from the eyes within theirs.
func in_view(ground: Floor, viewer: Vector3, facing: Vector3, from_eyes: bool, points: Array[Vector3], where: String) -> void:
	var s: float = ground.scale
	for point: Vector3 in points:
		var towards: Vector3 = point - Vector3(viewer.x, 0.0, viewer.z)
		check(towards.length() >= (RoomSpots.KEEPER_NEAREST - EPSILON) * s, "%s: %s is no nearer than a keeper (%.2f)" % [where, point, towards.length()])
		if from_eyes:
			check(towards.angle_to(facing) <= RoomOccupants.EYES_LIMIT + 0.001, "%s: %s is in the eyes' view (%.2f rad off)" % [where, point, towards.angle_to(facing)])
		else:
			check(towards.dot(facing) >= (RoomOccupants.MAP_AHEAD - EPSILON) * s and towards.angle_to(facing) <= RoomOccupants.MAP_LIMIT + 0.001,
				"%s: %s is ahead of the player on the map (%.2f ahead, %.2f rad off)" % [where, point, towards.dot(facing), towards.angle_to(facing)])
			# On a floor larger than a cell, inside the map camera's picture too (the camera behind the player here).
			if ground.long_side() > Grid.SIZE * s * 1.01:
				var across: float = absf(towards.dot(Vector3(-facing.z, 0.0, facing.x)))
				check(across <= (RoomOccupants.MAP_FRAME_SIDE + EPSILON) * s and towards.dot(facing) <= (RoomOccupants.MAP_FRAME_FAR + EPSILON) * s,
					"%s: %s is in the map camera's picture (%.1f across, %.1f beyond the player)" % [where, point, across, towards.dot(facing)])

## The floors of the task: a room of a cell, a room of two, a corridor, a rectangle turned thirty degrees off the
## world's axes away from the world's middle, a miniature's room and a miniature's wide room. On each, come in by an
## end and by a long side, on the map and from the eyes.
func floors() -> void:
	var grounds: Array[Floor] = [
		Floor.new("16 x 16", 16.0, 16.0),
		Floor.new("32 x 16", 32.0, 16.0, Vector3(100.0, 0.0, -40.0)),
		Floor.new("corridor 6 x 20", 6.0, 20.0, Vector3(-30.0, 2.0, 12.0)),
		Floor.new("24 x 12 turned 30 degrees", 24.0, 12.0, Vector3(40.0, 0.0, -25.0), deg_to_rad(30.0)),
		Floor.new("16 x 32 turned 90 degrees", 16.0, 32.0, Vector3(-12.0, 0.0, 7.0), deg_to_rad(90.0)),
		Floor.new("5.6 x 5.6 at 0.35", 5.6, 5.6, Vector3(3.0, 0.0, 3.0), 0.0, 0.35),
		Floor.new("11.2 x 5.6 at 0.35, turned 30 degrees", 11.2, 5.6, Vector3(3.0, 0.0, 3.0), deg_to_rad(-30.0), 0.35),
	]
	for ground: Floor in grounds:
		var long_x: bool = ground.size.x >= ground.size.y
		# By an end, looking along the long side; by a long side, looking across.
		var sides: Array[Vector2] = [Vector2(-1.0, 0.0) if long_x else Vector2(0.0, 1.0), Vector2(0.0, 1.0) if long_x else Vector2(-1.0, 0.0)]
		for side_index: int in range(2):
			var side: Vector2 = sides[side_index]
			for from_eyes: bool in [false, true]:
				var where: String = "%s, in by %s, %s" % [ground.label, "an end" if side_index == 0 else "a long side",
					"from the eyes" if from_eyes else "on the map"]
				var occupants: RoomOccupants = await stand(ground, side, from_eyes)
				var points: Array[Vector3] = points_of(occupants)
				check(points.size() == NAMES.size(), "%s: all twelve have a figure (%d)" % [where, points.size()])
				on_floor_apart(ground, points, where, occupants)
				# Whoever the view has no place for stands beside it (beside_the_view()); the rest are in view.
				var seen: Array[Vector3] = []
				var beside: int = 0
				for id: int in occupants.views:
					var at: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
					if RoomOccupantsFloor.on_floor(occupants, at):
						seen.append(Vector3(at.x, 0.0, at.z))
					else:
						beside += 1
				in_view(ground, ground.viewer(side), ground.facing(side), from_eyes, seen, where)
				check(occupants.overflow_count() == 0, "%s: nobody is left without a place (%d)" % [where, occupants.overflow_count()])
				# How much of the long side the view has places on at all: across a corridor the eyes see a few
				# units of it.
				var reach: float = ground.spread(spots_of(occupants))
				var spread: float = ground.spread(points)
				var wanted: float = minf(ground.long_side() * 0.5, reach * 0.7)
				print("crowd: %s: %.1f of %.1f along the long side (the view's places reach %.1f), %d beside the view" % [where,
					spread, ground.long_side(), reach, beside])
				if not from_eyes or side_index == 0:
					check(beside == 0, "%s: everyone is in view (%d beside it)" % [where, beside])
				# More than half of the long side, or seven tenths of what the view has places on where that is
				# less: looking along a room from three sixteenths short of its middle, the places begin a
				# keeper's distance ahead and end at the far wall or at the edge of the map camera's picture,
				# and the eyes see a cone. A square floor's long side is the one across the view.
				if ground.size.x != ground.size.y or side_index == 1:
					check(spread > wanted, "%s: the crowd covers more than half of the long side, or of what is seen of it: %.1f of %.1f, wanted %.1f" % [
						where, spread, ground.long_side(), wanted])
				await close(occupants)

func spots_of(occupants: RoomOccupants) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for spot: Vector3 in occupants._spots:
		spots.append(Vector3(spot.x, 0.0, spot.z))
	return spots

## A floor no wider than its walls' margins -- a ledge, a plank, a bridge's deck one unit across -- is a line of
## places along its middle, and six stand along it in view, in MUME's order.
func line_floor() -> void:
	for turn: float in [0.0, deg_to_rad(30.0)]:
		var ground := Floor.new("a line 1 x 20, turned %.0f" % rad_to_deg(turn), 1.0, 20.0, Vector3(5.0, 0.0, -9.0), turn)
		for from_eyes: bool in [false, true]:
			var where: String = "%s, %s" % [ground.label, "from the eyes" if from_eyes else "on the map"]
			var side := Vector2(0.0, 1.0)
			var occupants: RoomOccupants = await stand(ground, side, from_eyes, ["an orc", "an orc", "an orc", "a warg", "a warg", "a dwarf"])
			var spots: Array[Vector3] = spots_of(occupants)
			check(spots.size() >= 6, "%s: the line has places (%d)" % [where, spots.size()])
			for spot: Vector3 in spots:
				check(absf(ground.local(spot).x) <= EPSILON, "%s: a place %s is on the middle line" % [where, spot])
			var points: Array[Vector3] = points_of(occupants)
			on_floor_apart(ground, points, where, occupants)
			in_view(ground, ground.viewer(side), ground.facing(side), from_eyes, points, where)
			check(occupants.overflow_count() == 0, "%s: nobody is left without a place" % where)
			await close(occupants)

## Where the view has fewer places than there are figures -- the eyes looking across a corridor -- the rest stand on
## the floor beside the view, in front of the player or level with them, nobody on anybody and nobody through a
## wall; and one of them comes into view when a place there is left.
func beside_the_view() -> void:
	var ground := Floor.new("corridor 6 x 20 looked across", 6.0, 20.0, Vector3(-30.0, 2.0, 12.0))
	var side := Vector2(-1.0, 0.0)
	var occupants: RoomOccupants = await stand(ground, side, true)
	var where: String = ground.label
	var viewer: Vector3 = ground.viewer(side)
	var facing: Vector3 = ground.facing(side)
	var points: Array[Vector3] = points_of(occupants)
	on_floor_apart(ground, points, where, occupants)
	var beside: Array[int] = []
	for id: int in occupants.views:
		var at: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
		var towards := Vector3(at.x - viewer.x, 0.0, at.z - viewer.z)
		check(towards.dot(facing) >= -0.5 - EPSILON, "%s: %d is not behind the player (%.2f ahead)" % [where, id, towards.dot(facing)])
		if not RoomOccupantsFloor.on_floor(occupants, at):
			beside.append(id)
	check(not beside.is_empty() and beside.size() < NAMES.size(), "%s: some stand in view and some beside it (%d beside)" % [where, beside.size()])
	check(occupants.overflow_count() == 0, "%s: nobody is left without a place (%d)" % [where, occupants.overflow_count()])
	# Nobody beside the view moves when the room is laid out again with nothing changed.
	var before: Dictionary = {}
	for id: int in occupants.views:
		before[id] = occupants.stand_point(id, occupants.mob_of(id))
	occupants.relayout(false)
	for id: int in occupants.views:
		check(occupants.stand_point(id, occupants.mob_of(id)).is_equal_approx(before[id]), "%s: %d keeps its place when nothing changed" % [where, id])
	await close(occupants)

## The floor a placement gives: an unturned room of two cells by one is the rectangle its corners span, as it was;
## a turned one keeps its own width and depth and says how far it is turned.
func placements() -> void:
	var plain := Transform3D(Basis.from_scale(Vector3(2.0, 1.0, 1.0)), Vector3(48.0, 1.5, -80.0))
	check(RoomOccupants.floor_turn_of(plain) == 0.0, "an unturned placement has no turn: %f" % RoomOccupants.floor_turn_of(plain))
	check(RoomOccupants.floor_rect_of(plain).is_equal_approx(Rect2(32.0, -88.0, 32.0, 16.0)), "its floor is the rectangle it draws: %s" % RoomOccupants.floor_rect_of(plain))
	var cell := Transform3D(Basis.IDENTITY, Vector3(-16.0, 0.0, 32.0))
	check(RoomOccupants.floor_turn_of(cell) == 0.0 and RoomOccupants.floor_rect_of(cell) == Rect2(-24.0, 24.0, 16.0, 16.0),
		"a room of one cell has its cell: %s" % RoomOccupants.floor_rect_of(cell))
	for degrees: float in [30.0, 90.0, -135.0]:
		var turned := Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)) * Basis.from_scale(Vector3(1.5, 0.4, 0.75)), Vector3(40.0, 0.0, -25.0))
		var turn: float = RoomOccupants.floor_turn_of(turned)
		var rect: Rect2 = RoomOccupants.floor_rect_of(turned)
		check(absf(angle_difference(turn, deg_to_rad(degrees))) < 0.001, "a placement turned %.0f degrees says so: %.4f" % [degrees, turn])
		check(rect.size.is_equal_approx(Vector2(24.0, 12.0)) and rect.get_center().is_equal_approx(Vector2(40.0, -25.0)),
			"and its floor keeps its own width and depth about its middle: %s" % rect)
		# A corner of the room's own frame, through the placement and through the floor's own axes, is one point.
		var ground := Floor.new("turned", rect.size.x, rect.size.y, Vector3(rect.get_center().x, 0.0, rect.get_center().y), turn)
		var corner: Vector3 = turned * Vector3(8.0, 0.0, -8.0)
		check(ground.at(Vector2(12.0, -6.0)).distance_to(Vector3(corner.x, 0.0, corner.z)) < 0.001, "its north-east corner is where the placement draws it: %s against %s" % [
			ground.at(Vector2(12.0, -6.0)), corner])

func real_rooms(map_path: String) -> void:
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack([]))
	check(not loaded.has("error"), "the map loads: %s" % loaded.get("error", ""))
	if loaded.has("error"):
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var layout: MapLayout = catalogue.layout
	var large: String = ""
	var small: String = ""
	var odd: String = ""
	var sized: int = 0
	var turned: int = 0
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	for value: Variant in ids:
		var id: String = str(value)
		var dims: Vector2 = layout.dims_of(id)
		if dims == Vector2.ONE:
			continue
		sized += 1
		var placed: Transform3D = RectIndex.room_transform(layout, id, layout.frame_of(id), layout.cell_of(id))
		if RoomOccupants.floor_turn_of(placed) != 0.0:
			turned += 1
		var area: float = dims.x * dims.y
		if maxf(dims.x, dims.y) > 1.01 and (large.is_empty() or area > layout.dims_of(large).x * layout.dims_of(large).y):
			large = id
		if layout.realised(id) and maxf(dims.x, dims.y) < 0.99 and (small.is_empty() or area < layout.dims_of(small).x * layout.dims_of(small).y):
			small = id
		var aspect: float = maxf(dims.x, dims.y) / minf(dims.x, dims.y)
		if aspect > 1.3 and (odd.is_empty() or aspect > maxf(layout.dims_of(odd).x, layout.dims_of(odd).y) / minf(layout.dims_of(odd).x, layout.dims_of(odd).y)):
			odd = id
	print("crowd: the map has %d rooms that are not a cell, %d of them turned in their own frame" % [sized, turned])
	check(turned == 0, "no room is turned in the frame it is drawn in (%d are): a turned floor is not met in play yet" % turned)
	var done: Dictionary = {}
	for id: String in [large, small, odd]:
		if id.is_empty() or done.has(id):
			continue
		done[id] = true
		var dims: Vector2 = layout.dims_of(id)
		var scale: float = clampf(layout.scale_of(id), 0.01, 1.0)
		var placed: Transform3D = RectIndex.room_transform(layout, id, layout.frame_of(id), layout.cell_of(id))
		var rect: Rect2 = RoomOccupants.floor_rect_of(placed)
		check(rect.size.is_equal_approx(dims * Grid.SIZE), "room %s: the floor is its rectangle, %s for %s cells" % [id, rect.size, dims])
		check(rect.get_center().distance_to(Vector2(placed.origin.x, placed.origin.z)) < 0.001, "room %s: about its middle" % id)
		var ground := Floor.new("room %s (%.2f x %.2f cells at %.2f)" % [id, dims.x, dims.y, scale], rect.size.x, rect.size.y,
			Vector3(placed.origin.x, 0.0, placed.origin.z), 0.0, scale)
		var long_x: bool = dims.x >= dims.y
		for from_eyes: bool in [false, true]:
			var side: Vector2 = Vector2(-1.0, 0.0) if long_x else Vector2(0.0, 1.0)
			var where: String = "%s %s" % [ground.label, "from the eyes" if from_eyes else "on the map"]
			var occupants: RoomOccupants = await stand(ground, side, from_eyes)
			var points: Array[Vector3] = points_of(occupants)
			on_floor_apart(ground, points, where, occupants)
			var placed_on: int = 0
			for point_id: int in occupants.views:
				placed_on += 1 if occupants._spot_of.has(point_id) else 0
			print("crowd: %s: %d places in view, %d of 12 on the floor, %.1f of %.1f along the long side" % [where,
				occupants._spots.size(), placed_on, ground.spread(points), ground.long_side()])
			check(occupants._spots.size() > 0, "%s: the floor has places in view" % where)
			check(placed_on == NAMES.size(), "%s: all twelve stand on the floor (%d)" % [where, placed_on])
			await close(occupants)

func small_floor() -> void:
	for case: Array in [[Floor.new("small deck 4 x 8", 4.0, 8.0, Vector3(60.0, 2.0, -40.0)), NAMES, false],
			[Floor.new("small deck 2 x 5", 2.0, 5.0, Vector3(80.0, 2.0, -40.0)), NAMES + NAMES, true]]:
		var ground: Floor = case[0]
		var names: Array = case[1]
		var shrinks: bool = case[2]
		var side := Vector2(0.0, 1.0)
		for from_eyes: bool in [false, true]:
			var where: String = "%s, %d, %s" % [ground.label, names.size(), "from the eyes" if from_eyes else "on the map"]
			var occupants: RoomOccupants = await stand(ground, side, from_eyes, names)
			occupants.ease_crowd(60.0)
			var points: Array[Vector3] = points_of(occupants)
			check(points.size() == names.size(), "%s: all have a figure (%d)" % [where, points.size()])
			check(occupants.crowd_pitch < 1.0 and occupants.crowd_pitch >= RoomOccupants.TIGHTEST - 0.0001,
				"%s: the crowd stands closer, no closer than the tightest (%.2f)" % [where, occupants.crowd_pitch])
			check(occupants.crowd_scale > 0.9999 or is_equal_approx(occupants.crowd_pitch, RoomOccupants.TIGHTEST),
				"%s: figures shrink only once the spacing is at its tightest (%.2f, %.2f)" % [where, occupants.crowd_pitch, occupants.crowd_scale])
			if shrinks:
				check(occupants.crowd_scale < 1.0, "%s: a crowd past the floor's places shrinks (%.2f)" % [where, occupants.crowd_scale])
			var crowded: float = occupants.crowd_pitch
			check(occupants.overflow_count() == 0, "%s: everyone has a place (%d have none)" % [where, occupants.overflow_count()])
			for id: int in occupants.views:
				var size: float = occupants.views[id].scale.x
				check(is_equal_approx(size, ground.scale * occupants.crowd_scale),
					"%s: %d is drawn at the crowd's size (%.2f)" % [where, id, size])
			on_floor_apart(ground, points, where, occupants)
			print("crowd smoke: %s: spacing %.2f, size %.2f" % [where, occupants.crowd_pitch, occupants.crowd_scale])
			occupants.chars.apply_set([{"id": 10, "name": "an orc", "position": "standing"}, {"id": 11, "name": "a warg", "position": "standing"}])
			occupants.rebuild()
			await process_frame
			occupants.ease_crowd(60.0)
			check(occupants.crowd_pitch >= crowded and is_equal_approx(occupants.crowd_scale, 1.0) and is_equal_approx(occupants.crowd_shown, 1.0),
				"%s: with the crowd gone they stand their own size again, no closer (%.2f, %.2f)" % [where, occupants.crowd_pitch, occupants.crowd_shown])
			for id: int in occupants.views:
				check(is_equal_approx(occupants.views[id].scale.x, ground.scale), "%s, two left: %d is drawn at the room's size" % [where, id])
			on_floor_apart(ground, points_of(occupants), where + ", two left", occupants)
			await close(occupants)

const SQUEEZED: Array[int] = [26, 52]
const ACTS: Array[String] = ["standing", "pairs", "on the player", "riders"]
const SLACK: float = 0.01

class Place:
	var ground: Floor
	var zone := PackedVector2Array()
	var things: Array[Vector3] = []
	var doors: Dictionary[String, Vector3] = {}
	var stands := Vector2.INF

	func _init(on: Floor, outline: PackedVector2Array = PackedVector2Array()) -> void:
		ground = on
		zone = outline

static func people(count: int, act: String, first: int = 10) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for index: int in range(count):
		var one := {"id": first + index, "name": NAMES[index * NAMES.size() / count], "type": "npc", "position": "standing"}
		match act:
			"pairs":
				one["fighting"] = first + (index + 1 if index % 2 == 0 else index - 1)
			"on the player":
				one["fighting"] = "you"
			"riders":
				if index % 2 == 0:
					one.merge({"name": "*an Orc*", "position": "riding", "riding": first + index + 1, "fighting": "you" if index % 4 == 0 else first + index - 2}, true)
				else:
					one["name"] = "a hungry warg"
		list.append(one)
	return list

func tight_places() -> Array[Place]:
	var places: Array[Place] = [
		Place.new(Floor.new("a deck 2.0 wide", 2.0, 16.0)),
		Place.new(Floor.new("a deck 1.4 wide", 1.4, 16.0)),
		Place.new(Floor.new("a deck 2.0 wide turned 30 degrees", 2.0, 16.0, Vector3(40.0, 0.0, -25.0), deg_to_rad(30.0))),
		Place.new(Floor.new("a ledge 3 wide", 16.0, 16.0), PackedVector2Array([Vector2(-1.5, -8.0), Vector2(1.5, -8.0), Vector2(1.5, 8.0), Vector2(-1.5, 8.0)])),
		Place.new(Floor.new("an L", 16.0, 16.0), PackedVector2Array([Vector2(-1.5, -6.0), Vector2(6.0, -6.0), Vector2(6.0, -3.0), Vector2(1.5, -3.0),
			Vector2(1.5, 6.0), Vector2(-1.5, 6.0)])),
	]
	var cluttered := Place.new(Floor.new("a room with four things and two doors", 16.0, 16.0))
	cluttered.things = [Vector3(0.0, 0.8, 0.5), Vector3(-1.6, 1.2, 0.5), Vector3(1.6, 1.2, 0.6), Vector3(0.0, -1.5, 0.8)]
	cluttered.doors = {"north": Vector3(0.0, 0.0, -7.0), "east": Vector3(6.5, 0.0, 0.0)}
	places.append(cluttered)
	return places

func tight_floors() -> void:
	var view := MapRoomView.new()
	view.id = "made-up"
	root.add_child(view)
	for place: Place in tight_places():
		var occupants: RoomOccupants = await stand(place.ground, Vector2(0.0, 1.0), false, [])
		occupants.bodies_per_frame = 0
		occupants.doors = place.doors
		if not place.zone.is_empty():
			occupants.ground_view = view
			RoomArea.keep(view, ActiveArea.zoned(place.zone, Vector3.ZERO, 1.0, []))
		for count: int in SQUEEZED:
			for act: String in ACTS:
				occupants.chars.apply_set(people(count, act))
				for from_eyes: bool in [false, true]:
					var where: String = "%s, %d %s, %s" % [place.ground.label, count, act, "from the eyes" if from_eyes else "on the map"]
					look_on(occupants, place, from_eyes)
					check(occupants.views.size() == count, "%s: all have a figure (%d)" % [where, occupants.views.size()])
					stands_rightly(occupants, place, where)
					print("crowd smoke: %s: spacing %.2f, size %.3f" % [where, occupants.crowd_pitch, occupants.crowd_scale])
		await close(occupants)
	view.queue_free()
	await process_frame

func clearance_batches() -> void:
	var occ := RoomOccupants.new()
	var door := Vector3(8, 2, 0)
	occ.doors = {"west": door, "up": null}
	occ.obstacles.append(Vector3(0, 0, 0.75))
	var edge: float = RoomOccupantsFloor.body_radius(occ) + 0.75 + PropSlots.MARGIN
	var points: Array[Vector3] = [door, Vector3.ZERO, Vector3(edge, 1, 0), Vector3(edge - 0.001, 0, 0),
		Vector3(edge + 0.001, 0, 0), Vector3(6.5, 0, 0), Vector3(6.501, 0, 0), Vector3(6.5, 0, 0)]
	var original: Array[Vector3] = points.duplicate()
	for step: int in range(3):
		var expected: Array[Vector3] = []
		for point: Vector3 in original:
			if RoomOccupantsFloor.clear_floor(occ, point):
				expected.append(point)
		var floor_pass := RoomOccupantsFloor.FloorPass.new(occ, points)
		var actual: Array[Vector3] = []
		for point: Vector3 in floor_pass.points:
			if RoomOccupantsFloor.clear_floor(occ, point, floor_pass):
				actual.append(point)
		check(actual == expected and points == original, "preserve order, duplicates, boundary and inputs")
		if step == 0:
			print("Native crowd clearance active: ", floor_pass.filtered)
			occ.obstacles.clear()
		else:
			occ.doors.clear()
	occ.free()

func floor_passes() -> void:
	var occ := RoomOccupants.new()
	occ.crowd_level = RoomOccupantsCrowd.TIGHT_LEVEL
	var view := MapRoomView.new()
	view.id = "floor checks"
	root.add_child(view)
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, []))
	var lattice: Array[Vector3] = []
	for x: int in range(-5, 6):
		for z: int in range(-5, 6):
			lattice.append(Vector3(x, 0, z))
	check_floor_passes(occ, lattice)
	occ.ground_view = view
	view.position = Vector3(1, 0, -1)
	view.scale = Vector3.ONE * 1.25
	occ.doors = {"west": Vector3(-3, 0, 0), "north": Vector3(0, 0, -4), "south": Vector3(0, 0, 3), "up": null}
	occ.obstacles.append(Vector3(3, -2, 0.75))
	check_floor_passes(occ, lattice)
	const PASSES: int = 12
	var single_usec: int = 0
	var batch_usec: int = 0
	for run_index: int in range(PASSES):
		for batch: bool in [run_index % 2 == 0, run_index % 2 != 0]:
			var start: int = Time.get_ticks_usec()
			var floor_pass: RoomOccupantsFloor.FloorPass = RoomOccupantsFloor.FloorPass.new(occ) if batch else null
			for point: Vector3 in lattice:
				RoomOccupantsFloor.clear_floor(occ, point, floor_pass)
			if batch:
				batch_usec += Time.get_ticks_usec() - start
			else:
				single_usec += Time.get_ticks_usec() - start
	print("crowd floor: %d checks, single %d us, prepared %d us" % [PASSES * lattice.size(), single_usec, batch_usec])
	view.position = Vector3(-2, 0, 2)
	occ.crowd_scale = 0.6
	occ.eyes = true
	occ.doors.erase("south")
	occ.obstacles.clear()
	check_floor_passes(occ, lattice)
	view.position = Vector3(0, 0, -10)
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, [Vector3(0, 0, 7)]))
	var middle := Vector3(0, 0, -8)
	var approach := Vector3(0, 0, -3)
	occ.doors.clear()
	check(RoomOccupantsFloor.seen_spots(occ, RoomOccupantsFloor.FloorPass.new(occ, [approach, middle])) == PackedVector3Array([middle, approach]), "the transformed middle precedes the nearer approach")
	occ.free()
	view.free()

func check_floor_passes(occ: RoomOccupants, lattice: Array[Vector3]) -> void:
	var floor_pass := RoomOccupantsFloor.FloorPass.new(occ, lattice)
	var visible: PackedVector3Array = RoomOccupantsFloor.seen_spots(occ, floor_pass)
	var spare: PackedVector3Array = RoomOccupantsFloor.spare_spots(occ, floor_pass)
	var reference := RoomOccupantsFloor.FloorPass.new(occ)
	reference.points = lattice
	check(visible == RoomOccupantsFloor.seen_spots(occ, reference), "visible floor order matches the script pass")
	check(spare == RoomOccupantsFloor.spare_spots(occ, reference), "spare floor order matches the script pass")
	occ.take_spots()
	var expected_grid: Array[Vector3] = []
	for candidate: Vector3 in RoomOccupantsFloor.floor_grid(occ):
		if RoomOccupantsFloor.clear_floor(occ, candidate):
			expected_grid.append(candidate)
	check(occ.legal_places() == expected_grid, "combat grid matches ordered individual checks on each floor")
	check(not visible.is_empty() and not spare.is_empty(), "both floor passes have candidates")
	for point: Vector3 in lattice:
		var allowed: bool = point.distance_to(occ.viewer) >= RoomSpots.KEEPER_NEAREST * occ.unit() and RoomOccupantsFloor.clear_floor(occ, point)
		var seen: bool = RoomOccupantsFloor.seen(occ, point)
		check(visible.has(point) == (allowed and seen) and spare.has(point) == (allowed and not seen), "floor passes agree with single checks at %s" % point)

func whole_deck() -> void:
	var view := MapRoomView.new()
	view.id = "made-up deck"
	root.add_child(view)
	var props := Node3D.new()
	props.name = "Props"
	view.add_child(props)
	var deck := Node3D.new()
	deck.name = "bridge"
	deck.set_meta(ObjectBridges.WIDTH_META, 7.0)
	deck.rotation.y = PI * 0.5
	props.add_child(deck)
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, []))
	var none: Array[Vector3] = []
	var far := Vector3(2.5, 0.0, ActiveArea.RADIUS + 2.0)
	check(FigureFloor.allows(view, far, 0.6, none, none), "a bridge's floor is its whole deck, not the outdoor circle")
	check(not FigureFloor.allows(view, Vector3(3.4, 0.0, 0.0), 0.6, none, none), "half a figure's width in from the deck's edge")
	check(not FigureFloor.allows(view, Vector3(far.z, 0.0, 0.0), 0.6, none, none), "and never beside the deck")
	RoomArea.keep(view, ActiveArea.zoned(PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]), Vector3.ZERO, 1.0, []))
	check(not FigureFloor.allows(view, far, 0.6, none, none), "a measured zone stays the floor, on a deck too")
	props.remove_child(deck)
	deck.queue_free()
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, []))
	check(not FigureFloor.allows(view, far, 0.6, none, none), "with no deck the outdoor circle holds")
	view.queue_free()
	await process_frame

const LEDGE_HALF: float = 1.5
const OPEN_HALF: float = ActiveArea.INDOOR_SHARE * Grid.SIZE * 0.5
const MANY: int = 52

func square(half_x: float, half_z: float, middle_x: float = 0.0) -> Array:
	return [[middle_x - half_x, -half_z], [middle_x + half_x, -half_z], [middle_x + half_x, half_z], [middle_x - half_x, half_z]]

func stood_on(view: MapRoomView, today: ActiveArea, record: Dictionary, place: Place, list: Array[Dictionary]) -> RoomOccupants:
	RoomArea.keep(view, today)
	view.people_floor = record
	var occupants: RoomOccupants = await stand(place.ground, Vector2(0.0, 1.0), false, [])
	occupants.bodies_per_frame = 0
	occupants.ground_view = view
	occupants.chars.apply_set(list)
	look_on(occupants, place, false)
	return occupants

func beyond(view: MapRoomView, occupants: RoomOccupants, half_x: float, half_z: float) -> Array[Vector3]:
	var points: Array[Vector3] = points_of(occupants)
	points.append_array(occupants.fight_points().values())
	return points.filter(func(at: Vector3) -> bool:
		var local: Vector3 = view.to_local(at)
		return absf(local.x) > half_x + EPSILON or absf(local.z) > half_z + EPSILON)

func outside_area(view: MapRoomView, occupants: RoomOccupants) -> Array[Vector3]:
	return points_of(occupants).filter(func(at: Vector3) -> bool: return not RoomArea.of(view).takes(view.to_local(at)))

func measured_floors() -> void:
	var view := MapRoomView.new()
	view.id = "made-up measured floor"
	root.add_child(view)
	var place := Place.new(Floor.new("a measured floor", 16.0, 16.0))
	await measured_ledge(view, place)
	await measured_flat(view, place)
	await wet_beach(view, place)
	await stretched_ledge(view, "a half-size land room", Vector2(0.5, 0.5), Vector2(1.5, 3.6))
	await stretched_ledge(view, "an oblong land room", Vector2(1.0, 0.5), Vector2(6.0, 1.5))
	view.queue_free()
	await process_frame

func measured_ledge(view: MapRoomView, place: Place) -> void:
	var record: Dictionary = {"zone": square(LEDGE_HALF, OPEN_HALF)}
	var today: ActiveArea = ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	for count: int in [8, 26]:
		for act: String in ["standing", "pairs", "on the player"]:
			var where: String = "a measured ledge, %d %s" % [count, act]
			var occupants: RoomOccupants = await stood_on(view, today, record, place, people(count, act))
			check(occupants.overflow_count() == 0, "%s: everyone has a place, %d have none" % [where, occupants.overflow_count()])
			var off: Array[Vector3] = beyond(view, occupants, LEDGE_HALF, OPEN_HALF)
			check(off.is_empty(), "%s: nobody is off the ledge: %s" % [where, off])
			await close(occupants)
	check(RoomArea.of(view) == today and RoomArea.dressing_of(view) == today and today.zone.is_empty(), "scenery keeps its own area")
	var held: Vector3 = view.to_local(RoomArea.hold_in(view, view.to_global(Vector3(3.0, 0.0, 0.0))))
	check(absf(held.x) <= LEDGE_HALF + EPSILON, "the player is held on the ledge: %s" % held)
	var none: Array[Vector3] = []
	check(FigureFloor.allows(view, Vector3(0.0, 0.0, 6.0), 0.6, none, none), "the measured floor reaches past the circle")
	check(not FigureFloor.allows(view, Vector3(3.0, 0.0, 0.0), 0.6, none, none), "and the circle past the ledge is no floor")

func wet_beach(view: MapRoomView, place: Place) -> void:
	var today: ActiveArea = ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	var none: Array[Vector3] = []
	var in_sea := Vector3(0.0, 0.0, 3.0)
	RoomArea.keep(view, today)
	view.people_floor = {}
	check(FigureFloor.allows(view, in_sea, 0.6, none, none), "a floor without drawn water is stood on")
	view.set_meta(DrawnGround.WET_FLOOR, func(local: Vector3) -> bool: return local.z > 1.0)
	for on_area: bool in [true, false]:
		check(not FigureFloor.allows(view, in_sea, 0.6, none, none, Transform3D.IDENTITY, on_area), "nobody stands in a beach's water, a keeper neither (%s)" % on_area)
	check(FigureFloor.allows(view, -in_sea, 0.6, none, none), "the dry part of the beach is stood on")
	var held: Vector3 = view.to_local(RoomArea.hold_in(view, view.to_global(in_sea)))
	check(held.z <= 1.0 + EPSILON and held.z > 0.0, "who arrives in the water is held on the shore beside it: %s" % held)
	var occupants: RoomOccupants = await stood_on(view, today, {}, place, people(8, "standing"))
	for point: Vector3 in points_of(occupants):
		check(view.to_local(point).z <= 1.0 + EPSILON, "the crowd keeps to the dry part: %s" % view.to_local(point))
	await close(occupants)
	var far_in := {"position": Vector3(4.5, 0.0, 5.0), "yaw": 0.0, "side": -1}
	var post := {"footprint": 0.4, "place": "quadrant"}
	check(not PropSlots.usable(view, far_in, post, none), "a post is not put up in the water")
	view.remove_meta(DrawnGround.WET_FLOOR)
	check(PropSlots.usable(view, far_in, post, none), "the same place on dry ground takes it")
	check(PropSlots.usable(null, far_in, post, none), "a place beside a room is judged without a room")

func measured_flat(view: MapRoomView, place: Place) -> void:
	var record: Dictionary = {"zone": square(OPEN_HALF, OPEN_HALF)}
	for count: int in [2, 4, 8]:
		var bare_few: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side()), {}, place, people(count, "standing"))
		var before: Dictionary[int, Vector3] = by_id(bare_few)
		await close(bare_few)
		var floored: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side()), record, place, people(count, "standing"))
		var after: Dictionary[int, Vector3] = by_id(floored)
		for id: int in before:
			check(after.has(id) and after[id].is_equal_approx(before[id]), "%d of %d on a flat measured floor stands as without it: %s, was %s" % [
				id, count, after.get(id), before[id]])
		await close(floored)
	var bare: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, []), {}, place, people(MANY, "standing"))
	var bare_size: float = bare.crowd_pitch * bare.crowd_scale
	await close(bare)
	var wide: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, []), record, place, people(MANY, "standing"))
	check(bare_size < 0.999, "many are squeezed into the circle (%.2f)" % bare_size)
	check(is_equal_approx(wide.crowd_pitch, 1.0) and is_equal_approx(wide.crowd_scale, 1.0), "and use the measured floor before they are (%.2f, %.2f)" % [
		wide.crowd_pitch, wide.crowd_scale])
	check(not outside_area(view, wide).is_empty(), "some stand past the circle")
	await close(wide)
	var missed: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, []), {"zone": square(2.0, 2.0, 5.0)}, place, people(8, "standing"))
	check(PeopleFloor.measured(view) == null, "a record that misses the stand point is not used")
	check(outside_area(view, missed).is_empty(), "and today's area holds: %s" % [outside_area(view, missed)])
	await close(missed)
	var tiny: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, []), {"zone": square(0.5, 2.5)}, place, people(8, "standing"))
	check(PeopleFloor.measured(view) == null, "a floor too small for a few people is not used")
	check(is_equal_approx(tiny.crowd_scale, 1.0), "and nobody shrinks to fit it: %.2f" % tiny.crowd_scale)
	await close(tiny)

func stretched_ledge(view: MapRoomView, label: String, stretch: Vector2, ledge: Vector2) -> void:
	view.scale = Vector3(stretch.x, 1.0, stretch.y)
	var place := Place.new(Floor.new(label, Grid.SIZE * stretch.x, Grid.SIZE * stretch.y))
	var record: Dictionary = {"zone": square(ledge.x / stretch.x, ledge.y / stretch.y)}
	for count: int in [2, 8]:
		for act: String in ["standing", "pairs", "on the player"]:
			var where: String = "%s, %d %s" % [label, count, act]
			var occupants: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, []), record, place, people(count, act))
			check(occupants.overflow_count() == 0, "%s: everyone has a place, %d have none" % [where, occupants.overflow_count()])
			var points: Array[Vector3] = points_of(occupants)
			points.append_array(occupants.fight_points().values())
			var off: Array[Vector3] = points.filter(func(at: Vector3) -> bool:
				return absf(at.x) > ledge.x + EPSILON or absf(at.z) > ledge.y + EPSILON)
			check(off.is_empty(), "%s: nobody is off the ledge: %s" % [where, off])
			await close(occupants)
	var long: Vector3 = Vector3(ledge.x, 0.0, 0.0) if ledge.x > ledge.y else Vector3(0.0, 0.0, ledge.y)
	var none: Array[Vector3] = []
	var inward: Transform3D = view.global_transform.affine_inverse()
	check(FigureFloor.allows(view, long * 0.9, 0.3, none, none, inward), "%s: the floor reaches to the ledge's end" % label)
	check(not FigureFloor.allows(view, long * 1.1, 0.3, none, none, inward), "%s: and ends there" % label)
	view.scale = Vector3.ONE

func pack_side_piece(x: float, y: float, z: float, w: float, h: float, edge_idx: int, mesh_idx: int) -> PackedByteArray:
	var rec := PackedByteArray()
	rec.resize(SidePieces.RECORD)
	rec[0] = 0
	rec[1] = 0x80
	rec.encode_u16(2, clampi(int(roundf(x / SidePieces.TILE * 65535.0)), 0, 65535))
	rec.encode_u16(4, clampi(int(roundf(y / SidePieces.TILE * 65535.0)), 0, 65535))
	rec.encode_s16(6, int(roundf(z * 100.0)))
	rec.encode_u16(8, 0)
	rec.encode_u16(10, int(roundf(w * 100.0)))
	rec.encode_u16(12, int(roundf(h * 100.0)))
	rec[14] = 128
	rec[15] = 128
	rec[16] = 128
	rec.encode_u32(17, edge_idx)
	rec.encode_u16(SidePieces.MESH_AT, mesh_idx)
	return rec

func side_rock_obstacles() -> void:
	var LayoutOrder := preload("res://tests/layout_order_smoke.gd")
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "0", Vector3i(1, 1, 0), "FIELD", {})
	bake_made_up(map)
	var meshes: Array[String] = ["rock", "tuft", "crown", "kit:wallkits/mannish/wall", "field_wall"]
	var records := PackedByteArray()
	records.append_array(pack_side_piece(18.0, 16.0, 0.0, 2.0, 1.8, 0, 0))
	records.append_array(pack_side_piece(14.0, 16.0, 0.0, 1.0, 0.8, 0, 1))
	records.append_array(pack_side_piece(16.0, 18.0, 0.0, 2.0, 2.0, 0, 2))
	records.append_array(pack_side_piece(16.0, 14.0, 0.0, 4.0, 3.0, 0, 3))
	records.append_array(pack_side_piece(16.0, 15.0, 0.0, 4.0, 1.5, 0, 4))
	records.append_array(pack_side_piece(15.0, 16.0, 6.0, 2.0, 1.8, 0, 0))
	var header: Dictionary = {
		"schema": SidePiecesFile.SCHEMA, "inside_only": {}, "meshes": meshes, "roles": ["core"],
		"edges": ["0:east|"], "frames": [""], "tile": SidePieces.TILE,
		"side_index": {"flags": [SidePiecesFile.CLOSED], "shell": [0], "role_flags": [0], "tile_edges": [[0]], "walls": [-1], "layouts": [], "shapes": []},
		"count": 6, "tiles": [[0, 0, 0, 6]],
	}
	var text: PackedByteArray = JSON.stringify(header).to_utf8_buffer()
	var raw := PackedByteArray()
	raw.append_array("SIDP".to_ascii_buffer())
	raw.resize(8)
	raw.encode_u32(4, text.size())
	raw.append_array(text)
	raw.append_array(records)
	var pieces := SidePieces.new()
	check(pieces.from_raw(raw), "synthetic side pieces read: " + pieces.reason)
	BakedEdges.of(map).bake_pieces = pieces
	var view: MapRoomView = built_room(map, "0")
	view.position = Vector3(16.0, 0.0, -16.0)
	root.add_child(view)
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, []))
	var taken_local: Array[Vector3] = FigureFloor.taken(view, view)
	check(taken_local.size() == 1, "only the solid round side rock is an obstacle (%d)" % taken_local.size())
	if taken_local.size() == 1:
		check(Vector2(taken_local[0].x - 2.0, taken_local[0].y).length() < 0.05, "side rock local position matches (%s)" % taken_local[0])
		check(absf(taken_local[0].z - 1.0) < 0.02, "side rock radius matches (%.2f)" % taken_local[0].z)
	var taken_world: Array[Vector3] = FigureFloor.taken(view)
	check(taken_world.size() == 1 and Vector2(taken_world[0].x - 18.0, taken_world[0].y + 16.0).length() < 0.05,
		"side rock world position matches (%s)" % str(taken_world))
	var none: Array[Vector3] = []
	check(not FigureFloor.allows(view, Vector3(2.0, 0.0, 0.0), 0.6, taken_local, none), "figure cannot stand inside the side rock")
	check(FigureFloor.allows(view, Vector3(-2.0, 0.0, 0.0), 0.6, taken_local, none), "figure may stand where only a tuft sits")
	var occupants: RoomOccupants = RoomOccupants.new()
	root.add_child(occupants)
	occupants.bind(room_of(NAMES))
	occupants.ground_view = view
	occupants.set_viewer(Vector3(16.0, 0.0, -16.0), Vector3(1.0, 0.0, 0.0), true, Rect2(8.0, -24.0, 16.0, 16.0), taken_world)
	occupants.rebuild()
	await process_frame
	check(occupants.views.size() == NAMES.size(), "crowd stands around the side rock (%d)" % occupants.views.size())
	var rock_clear: float = 1.0 + RoomOccupants.PROP_CLEARANCE - SLACK
	for id: int in occupants.views:
		var at: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
		check(Vector2(at.x - 18.0, at.z + 16.0).length() >= rock_clear, "occupant %d stands clear of the side rock (%s)" % [id, at])
	await close(occupants)
	map.layout.ground_rows = null
	map.layout.grounds["0"] = {"f": 0.0, "s": 0.75}
	view.queue_free()
	view = built_room(map, "0")
	view.position = Vector3(16.0, 0.0, -16.0)
	view.basis = RectIndex.size_basis(map.layout, "0")
	root.add_child(view)
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, []))
	var relief_world: Array[Vector3] = FigureFloor.taken(view)
	check(relief_world.size() == 1 and Vector2(relief_world[0].x - 18.0, relief_world[0].y + 16.0).length() < 0.05
		and absf(relief_world[0].z - 1.0) < 0.02, "relief-scaled room keeps side rock world position and radius (%s)" % str(relief_world))
	var relief_local: Array[Vector3] = FigureFloor.taken(view, view)
	check(relief_local.size() == 1 and Vector2(relief_local[0].x - 2.0 / 0.75, relief_local[0].y).length() < 0.05
		and absf(relief_local[0].z - 1.0 / 0.75) < 0.02, "relief-scaled room scales side rock in room-local space (%s)" % str(relief_local))
	view.queue_free()
	await process_frame

func built_room(map: MapCatalogue, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	var overlay := MapOverlay.new()
	overlay.looks = func(_id: String) -> Variant: return {}
	view.begin_build(map, overlay, id)
	view.end_build()
	return view

func what_lies_there() -> void:
	var occupants: RoomOccupants = await stand(Floor.new("a room where something drops", 16.0, 16.0), Vector2(0.0, 1.0), false)
	var before: Dictionary[int, Vector3] = by_id(occupants)
	var under: int = before.keys()[0]
	var heap := Vector3(before[under].x, before[under].z, 0.6)
	var lying: Array[Vector3] = [heap]
	occupants.set_lying(lying)
	var after: Dictionary[int, Vector3] = by_id(occupants)
	var near: float = heap.z + RoomOccupants.PROP_CLEARANCE
	var moved: String = RoomChars.keyword(occupants.mob_of(under))
	for id: int in after:
		check(Vector2(after[id].x - heap.x, after[id].z - heap.y).length() >= near - SLACK, "%d stands off what dropped" % id)
		if Vector2(before[id].x - heap.x, before[id].z - heap.y).length() >= near and RoomChars.keyword(occupants.mob_of(id)) != moved:
			check(after[id].is_equal_approx(before[id]), "%d, not in its way and of another group, stays" % id)
	await close(occupants)

func look_on(occupants: RoomOccupants, place: Place, from_eyes: bool) -> void:
	var facing: Vector3 = place.ground.facing(Vector2(0.0, 1.0))
	var viewer: Vector3 = place.ground.at(place.stands) if place.stands.is_finite() else place.ground.viewer(Vector2(0.0, 1.0))
	occupants.set_viewer(viewer, facing, true, place.ground.rect(), place.things, facing, from_eyes, place.ground.turn)

func stands_rightly(occupants: RoomOccupants, place: Place, where: String) -> void:
	var size: float = place.ground.scale * occupants.crowd_scale
	var half: float = RoomOccupants.HALF_WIDTH * size - SLACK
	check(occupants.overflow_count() == 0, "%s: everyone has a place, %d have none" % [where, occupants.overflow_count()])
	check(occupants.crowd_scale > 0.9999 or is_equal_approx(occupants.crowd_pitch, RoomOccupants.TIGHTEST),
		"%s: closer first, then smaller (%.2f, %.2f)" % [where, occupants.crowd_pitch, occupants.crowd_scale])
	var wrong: PackedStringArray = []
	var points: Array[Vector3] = [occupants.viewer]
	var bodies: Array[Vector3] = []
	for id: int in occupants.views:
		if occupants.views[id].saddle.mount != null:
			continue
		var body: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
		bodies.append(body)
		points.append(occupants.fight_points().get(id, body))
	for at: Vector3 in points.slice(1) + bodies:
		if not off_the_edge(place, at, half).is_empty():
			wrong.append("%s %s" % [at, off_the_edge(place, at, half)])
	check(wrong.is_empty(), "%s: nobody stands off the floor, in a thing or in a doorway: %s" % [where, wrong])
	var nearest: float = INF
	for one: int in range(points.size()):
		for other: int in range(one):
			nearest = minf(nearest, RoomOccupants.flat_distance(points[one], points[other]))
	check(nearest >= (RoomOccupants.TIGHTEST - SLACK) * size, "%s: nobody stands inside another: %.2f apart at the nearest, at size %.2f" % [where, nearest, size])

func off_the_edge(place: Place, at: Vector3, half: float) -> String:
	var local: Vector2 = place.ground.local(at)
	if absf(local.x) > place.ground.size.x * 0.5 - half or absf(local.y) > place.ground.size.y * 0.5 - half:
		return "is over the floor's edge"
	if not place.zone.is_empty():
		if not Geometry2D.is_point_in_polygon(local, place.zone):
			return "is outside the zone"
		for index: int in range(place.zone.size()):
			var on: Vector2 = Geometry2D.get_closest_point_to_segment(local, place.zone[index], place.zone[(index + 1) % place.zone.size()])
			if on.distance_to(local) < half:
				return "is over the zone's edge"
	for thing: Vector3 in place.things:
		if Vector2(at.x - thing.x, at.z - thing.y).length() < thing.z + half:
			return "is in a thing"
	for door: Vector3 in place.doors.values():
		if RoomOccupants.flat_distance(at, door) < RoomOccupants.HALF_WIDTH:
			return "is in a doorway"
	return ""

func faced_any_way() -> void:
	for width: float in [2.0, 1.4]:
		var place := Place.new(Floor.new("a deck %.1f wide" % width, width, 16.0))
		for act: String in ACTS:
			var occupants: RoomOccupants = await stand(place.ground, Vector2(0.0, 1.0), false, [])
			occupants.bodies_per_frame = 0
			occupants.chars.apply_set(people(14, act))
			for along: float in [0.0, 6.0]:
				for facing: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
					for from_eyes: bool in [false, true]:
						var where: String = "%s, 14 %s, the player %.0f from its middle facing %s, %s" % [place.ground.label, act, along, facing,
							"from the eyes" if from_eyes else "on the map"]
						occupants.set_viewer(place.ground.at(Vector2(0.0, along)), facing, true, place.ground.rect(), [], facing, from_eyes)
						stands_rightly(occupants, place, where)
						check(is_equal_approx(occupants.crowd_scale, 1.0), "%s: nobody is smaller while the deck has room behind them (%.2f)" % [where, occupants.crowd_scale])
			await close(occupants)

const DWARVES: Array[int] = [20, 21, 22, 23]
const NEAR_AREA: float = 2.0

static func kin(id: int, name: String, foe: Variant = null) -> Dictionary:
	return {"id": id, "name": name, "type": "npc", "position": "standing", "fighting": foe}

static func middle_of(stood: Dictionary[int, Vector3], ids: Array[int]) -> Vector3:
	var sum := Vector3.ZERO
	for id: int in ids:
		sum += stood[id]
	return sum / float(ids.size())

static func vacant_areas(occupants: RoomOccupants) -> Array[String]:
	return occupants._kind_centre.keys().filter(func(kind: String) -> bool: return occupants.chars.answering(kind).is_empty())

func left_to_right(occupants: RoomOccupants, word: String, where: String) -> void:
	var ids: Array[int] = occupants.chars.answering(word)
	check(ids.size() == DWARVES.size(), "%s: everyone is there: %s" % [where, ids])
	var bearings: Array[float] = []
	for id: int in ids:
		bearings.append(RoomOccupantsFloor.bearing_of(occupants, occupants.stand_point(id, occupants.mob_of(id))))
	for index: int in range(1, bearings.size()):
		check(bearings[index] >= bearings[index - 1] - SLACK, "%s: the %ss stand left to right in MUME's order: %s" % [where, word, bearings])

func kind_areas() -> void:
	check(RoomChars.goes_by_own_name({"name": "*Torin*", "type": "ally"}), "a player listed by name goes by his own name")
	check(not RoomChars.goes_by_own_name({"name": "*an Orc*", "type": "enemy"}), "an unknown enemy is one of his kind")
	check(not RoomChars.goes_by_own_name({"name": "a dwarf", "type": "npc"}), "a mob is one of its kind")
	for from_eyes: bool in [false, true]:
		await areas_of(from_eyes)
		await named_steps_aside(from_eyes)

func named_steps_aside(from_eyes: bool) -> void:
	var place := Place.new(Floor.new("a room of a cell", 16.0, 16.0))
	var where: String = "a named player steps aside, " + ("from the eyes" if from_eyes else "on the map")
	var occupants: RoomOccupants = await stand(place.ground, Vector2(0.0, 1.0), false, [])
	occupants.bodies_per_frame = 0
	var crowd: Array = [{"id": 51, "name": "*Torin*", "type": "ally", "position": "standing"}]
	for id: int in range(10, 13):
		crowd.append(kin(id, "an orc"))
	for id: int in DWARVES:
		crowd.append(kin(id, "a dwarf"))
	occupants.chars.apply_set(crowd)
	look_on(occupants, place, from_eyes)
	var before: Vector3 = by_id(occupants)[51]
	var lying: Array[Vector3] = [Vector3(before.x, before.z, 0.6)]
	occupants.set_lying(lying)
	var moved: float = RoomOccupants.flat_distance(by_id(occupants)[51], before)
	check(moved > SLACK and moved < 2.0 * RoomOccupants.SPOT_PITCH + SLACK, "%s: only out of the way of what dropped: %.2f" % [where, moved])
	await close(occupants)

func areas_of(from_eyes: bool) -> void:
	var place := Place.new(Floor.new("a room of a cell", 16.0, 16.0))
	var where: String = "areas by kind, " + ("from the eyes" if from_eyes else "on the map")
	var occupants: RoomOccupants = await stand(place.ground, Vector2(0.0, 1.0), false, [])
	occupants.bodies_per_frame = 0
	var time: Array[int] = [1000]
	occupants.line.clock = func() -> int: return time[0]
	var chars: RoomChars = occupants.chars
	var crowd: Array = []
	for id: int in range(10, 13):
		crowd.append(kin(id, "an orc"))
	for id: int in DWARVES:
		crowd.append(kin(id, "a dwarf"))
	chars.apply_set(crowd)
	look_on(occupants, place, from_eyes)
	var area: Vector3 = middle_of(by_id(occupants), DWARVES)

	for id: int in DWARVES:
		chars.apply_remove(id)
	chars.apply_add(kin(30, "a hobbit"))
	var guest: float = RoomOccupants.flat_distance(by_id(occupants)[30], area)
	check(guest > NEAR_AREA, "%s: a newcomer keeps off the area the dwarves left: %.2f" % [where, guest])
	var back: Array[int] = [40, 41, 42, 43]
	for id: int in back:
		chars.apply_add(kin(id, "a dwarf"))
	var off: float = RoomOccupants.flat_distance(middle_of(by_id(occupants), back), area)
	check(off < NEAR_AREA, "%s: the dwarves come back to their area: %.2f away" % [where, off])
	left_to_right(occupants, "dwarf", where + ", all back")

	chars.apply_remove(41)
	chars.apply_add(kin(41, "a dwarf"))
	check(chars.order[-1] == 41, "%s: the one who came back is listed last" % where)
	left_to_right(occupants, "dwarf", where + ", one back")
	check(RoomOccupants.flat_distance(by_id(occupants)[41], area) < NEAR_AREA * 2.0, "%s: the one who came back stands with his kind" % where)

	for index: int in range(back.size()):
		chars.apply_update({"id": back[index], "fighting": 10 + index % 3})
	check(occupants.line.camps.size() > 1, "%s: the dwarves fight" % where)
	for id: int in back:
		chars.apply_update({"id": id, "fighting": null})
	time[0] += 2 * RoomOccupantsLine.HOLD_MSEC
	occupants.line.refresh(occupants)
	occupants.relayout(true)
	check(occupants.line.camps.is_empty(), "%s: the fight is over" % where)
	off = RoomOccupants.flat_distance(middle_of(by_id(occupants), back), area)
	check(off < NEAR_AREA, "%s: after a fight the dwarves return to their area: %.2f away" % [where, off])
	left_to_right(occupants, "dwarf", where + ", after a fight")

	for word: String in ["bat", "cat", "deer", "eagle", "fox", "goat", "hen", "imp", "jackal", "kite"]:
		chars.apply_add(kin(50, "a " + word))
		chars.apply_remove(50)
	check(vacant_areas(occupants).size() == RoomOccupants.AREAS_KEPT, "%s: only the last areas left are kept: %s" % [where, vacant_areas(occupants)])
	check("kite" in vacant_areas(occupants) and not "bat" in vacant_areas(occupants), "%s: the area left longest ago goes first" % where)
	chars.apply_add({"id": 51, "name": "*Torin*", "type": "ally", "position": "standing"})
	chars.apply_remove(51)
	check(not "torin" in vacant_areas(occupants), "%s: no player's own spot is remembered" % where)
	await close(occupants)

func few_as_ever() -> void:
	var place := Place.new(Floor.new("a room of a cell", 16.0, 16.0))
	for act: String in ACTS:
		for count: int in [2, 4, 8, 12]:
			for from_eyes: bool in [false, true]:
				var where: String = "%s, %d %s, %s" % [place.ground.label, count, act, "from the eyes" if from_eyes else "on the map"]
				var occupants: RoomOccupants = await stand(place.ground, Vector2(0.0, 1.0), false, [])
				occupants.bodies_per_frame = 0
				occupants.chars.apply_set(people(count, act))
				look_on(occupants, place, from_eyes)
				var stood: Dictionary[int, Vector3] = by_id(occupants)
				check(is_equal_approx(occupants.crowd_scale, 1.0) and is_equal_approx(occupants.crowd_pitch, 1.0), "%s: few stand at full size and spacing (%.2f, %.2f)" % [
					where, occupants.crowd_scale, occupants.crowd_pitch])
				if act == "on the player":
					var near: float = RoomOccupants.flat_distance(stood[10], occupants.viewer)
					check(absf(near - RoomOccupantsFight.FULL_REACH) < SLACK, "%s: the first stands at its full reach: %.2f" % [where, near])
				elif act == "pairs":
					for id: int in range(10, 10 + count, 2):
						var gap: float = RoomOccupants.flat_distance(stood[id], stood[id + 1])
						check(absf(gap - RoomOccupants.PAIR_GAP) < SLACK or (count > 8 and gap > RoomOccupants.PAIR_GAP),
							"%s: a pair fights at its reach, or behind the first in its files: %.2f" % [where, gap])
				elif act == "standing":
					for id: int in stood:
						for other: int in stood:
							check(id == other or RoomOccupants.flat_distance(stood[id], stood[other]) >= RoomOccupants.PERSON_ROOM - SLACK,
								"%s: %d and %d have a person's full room" % [where, id, other])
				await close(occupants)

func by_id(occupants: RoomOccupants) -> Dictionary[int, Vector3]:
	var found: Dictionary[int, Vector3] = {}
	for id: int in occupants.views:
		found[id] = occupants.stand_point(id, occupants.mob_of(id))
	return found

func steady_size() -> void:
	var place := Place.new(Floor.new("a deck 2.0 wide and 8 long", 2.0, 8.0))
	for act: String in ["standing", "on the player"]:
		var occupants: RoomOccupants = await stand(place.ground, Vector2(0.0, 1.0), false, [])
		occupants.bodies_per_frame = 0
		var chars: RoomChars = occupants.chars
		var newcomer := {"id": 900, "name": "a bat", "type": "npc", "position": "standing"}
		if act == "on the player":
			newcomer["fighting"] = "you"
		for count: int in range(20, 30):
			var where: String = "%s, %d %s" % [place.ground.label, count, act]
			chars.apply_set(people(count, act))
			look_on(occupants, place, false)
			chars.apply_add(newcomer.duplicate())
			var size: float = occupants.crowd_scale
			for turn: int in range(3):
				var stood: Dictionary[int, Vector3] = by_id(occupants)
				chars.apply_remove(900)
				check(is_equal_approx(occupants.crowd_scale, size), "%s: one leaving does not change the size (%.3f, was %.3f)" % [where, occupants.crowd_scale, size])
				if act == "standing":
					var moved: Array[int] = occupants.views.keys().filter(func(id: int) -> bool: return not occupants.stand_point(id, occupants.mob_of(id)).is_equal_approx(stood[id]))
					check(moved.is_empty(), "%s: one leaving moves nobody: %s" % [where, moved])
				chars.apply_add(newcomer.duplicate())
				check(is_equal_approx(occupants.crowd_scale, size), "%s: one coming back does not change the size (%.3f, was %.3f)" % [where, occupants.crowd_scale, size])
			stands_rightly(occupants, place, where + " and one who comes and goes")
		await close(occupants)

func size_eases() -> void:
	var place := Place.new(Floor.new("a deck 1.4 wide", 1.4, 16.0))
	var occupants: RoomOccupants = await stand(place.ground, Vector2(0.0, 1.0), false, [])
	occupants.set_process(false)
	occupants.bodies_per_frame = 0
	occupants.chars.apply_set(people(52, "on the player"))
	look_on(occupants, place, false)
	var small: float = occupants.crowd_scale
	check(small < 1.0 and is_equal_approx(occupants.crowd_shown, 1.0), "a crowd on a deck is to be drawn smaller, and is not at once (%.2f, %.2f)" % [small, occupants.crowd_shown])
	var last: float = occupants.crowd_shown
	for step: int in range(5):
		occupants.ease_crowd(0.05)
		check(occupants.crowd_shown < last and occupants.crowd_shown > small, "it shrinks step by step: %.3f after %.3f" % [occupants.crowd_shown, last])
		last = occupants.crowd_shown
	occupants.ease_crowd(60.0)
	check(is_equal_approx(occupants.crowd_shown, small), "down to the size laid out: %.3f of %.3f" % [occupants.crowd_shown, small])
	for id: int in occupants.chars.order.slice(2):
		occupants.chars.apply_remove(id)
	check(is_equal_approx(occupants.crowd_scale, 1.0) and is_equal_approx(occupants.crowd_shown, small), "the crowd gone, two grow back, not at once (%.2f, %.2f)" % [
		occupants.crowd_scale, occupants.crowd_shown])
	occupants.ease_crowd(60.0)
	for id: int in occupants.views:
		check(is_equal_approx(occupants.views[id].scale.x, 1.0), "%d is drawn at full size again (%.2f)" % [id, occupants.views[id].scale.x])
	await close(occupants)

const OURS_FROM: int = 100
const THEIRS_FROM: int = 200
const WILD_FROM: int = 300
const YOU: int = RoomChars.PLAYER

class Battle:
	var place: Place
	var from_eyes: bool
	var occupants: RoomOccupants
	var where: String
	var time: Array[int] = [100000]

	func at(id: int) -> Vector3:
		return occupants.viewer if id == RoomChars.PLAYER else occupants.stand_point(id, occupants.mob_of(id))

	func forward() -> Vector3:
		return occupants.field.axis

	func ahead(id: int) -> float:
		return at(id).dot(forward())

	func aside(id: int) -> float:
		return at(id).dot(forward().cross(Vector3.UP))

	func ids(from: int) -> Array[int]:
		var found: Array[int] = []
		for id: int in occupants.views:
			if id >= from and id < from + 100 and occupants.views[id].saddle.mount == null:
				found.append(id)
		return found

	func told() -> String:
		var rows: PackedStringArray = ["player %.2f" % ahead(RoomChars.PLAYER)]
		for id: int in ids(OURS_FROM) + ids(THEIRS_FROM) + ids(WILD_FROM):
			rows.append("%d%s %.2f/%.2f" % [id, " first" if occupants.line.stands_first(id) else "", ahead(id), aside(id)])
		return "front %.2f, dense %s, spacing %.2f, %s" % [occupants.field.front, occupants.field.dense, occupants.crowd_pitch, " ".join(rows)]

	func say(id: int, foe: Variant) -> void:
		occupants.chars.apply_update({"id": id, "fighting": foe})

	func wait(msec: int) -> void:
		time[0] += msec
		if occupants.line.refresh(occupants):
			occupants.relayout(true)

static func side_of(id: int) -> FightSides.Whose:
	return FightSides.Whose.NOBODYS if id >= WILD_FROM else (FightSides.Whose.ENEMYS if id >= THEIRS_FROM else FightSides.Whose.OURS)

static func soldiers(from: int, count: int, foe: Variant) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for index: int in range(count):
		list.append({"id": from + index, "name": NAMES[index % NAMES.size()], "type": "npc", "position": "standing", "fighting": foe})
	return list

func battle(place: Place, from_eyes: bool, crowd: Array[Dictionary], what: String) -> Battle:
	var fight := Battle.new()
	fight.place = place
	fight.from_eyes = from_eyes
	fight.where = "%s, %s, %s" % [place.ground.label, what, "from the eyes" if from_eyes else "on the map"]
	fight.occupants = await stand(place.ground, Vector2(0.0, 1.0), from_eyes, [])
	fight.occupants.bodies_per_frame = 0
	fight.occupants.line.sides = side_of
	fight.occupants.line.clock = func() -> int: return fight.time[0]
	fight.occupants.chars.apply_set(crowd)
	look_on(fight.occupants, place, from_eyes)
	return fight

func battle_lines() -> void:
	var places: Array[Place] = [Place.new(Floor.new("a room of a cell", 16.0, 16.0)), Place.new(Floor.new("a deck 2.0 wide", 2.0, 16.0)),
		Place.new(Floor.new("a deck 2.0 wide turned 30 degrees", 2.0, 16.0, Vector3(40.0, 0.0, -25.0), deg_to_rad(30.0)))]
	for place: Place in places:
		for from_eyes: bool in [false, true]:
			await all_hit_two_are_hit(place, from_eyes)
			await everyone_is_hit(place, from_eyes)
			await blows_move_nobody(place, from_eyes)
			await rescue_swaps(place, from_eyes)
			await hold_runs_out(place, from_eyes)
			await player_hit_or_not(place, from_eyes)
			await third_on_a_flank(place, from_eyes)
			await comes_and_goes(place, from_eyes)
			await riders_in_lines(place, from_eyes)
	await sides_from_names(places[0])
	for from_eyes: bool in [false, true]:
		await small_fight(places[0], from_eyes)
		await charmed_beside_its_owner(places[0], from_eyes)
		await sides_change_with_the_fight(places[0], from_eyes)
		await strangers_and_the_company(places[0], from_eyes)
		await two_of_one_side(places[0], from_eyes)
		await bashing_the_third_of_three(places[0], from_eyes)
		await group_member_hit_last(places[0], from_eyes)
		var amid := Place.new(Floor.new("the middle of a short deck", 2.0, 7.5))
		amid.stands = Vector2.ZERO
		for place: Place in [amid, Place.new(Floor.new("a short deck", 2.0, 5.0)), Place.new(Floor.new("a small room", 8.0, 8.0))]:
			await no_room_ahead(place, from_eyes)

func two_lines(fight: Battle, hit: Array[int], player: bool = true) -> void:
	var sides: Array[Array] = [fight.ids(OURS_FROM), fight.ids(THEIRS_FROM)]
	if player:
		sides[0].append(YOU)
	var ours_ahead: float = sides[0].map(fight.ahead).max()
	var theirs_ahead: float = sides[1].map(fight.ahead).min()
	check(ours_ahead < theirs_ahead, "%s: each side keeps its half: ours up to %.2f, theirs from %.2f" % [fight.where, ours_ahead, theirs_ahead])
	for index: int in range(2):
		var towards: float = 1.0 if index == 0 else -1.0
		var first := sides[index].filter(func(id: int) -> bool: return id in hit)
		var behind := sides[index].filter(func(id: int) -> bool: return not id in hit)
		if first.is_empty() or behind.is_empty():
			continue
		var last_first: float = first.map(func(id: int) -> float: return fight.ahead(id) * towards).min()
		for id: int in behind:
			check(fight.ahead(id) * towards < last_first - 0.2, "%s: %d, whom nobody hits, stands behind the ones who are hit: %.2f against %.2f; %s" % [
				fight.where, id, fight.ahead(id) * towards, last_first, fight.told()])

func same_places(fight: Battle, before: Dictionary[int, Vector3], but: Array[int], what: String) -> void:
	var moved: Array[int] = []
	var now: Dictionary[int, Vector3] = by_id(fight.occupants)
	for id: int in before:
		if now.has(id) and not id in but and not now[id].is_equal_approx(before[id]):
			moved.append(id)
	check(moved.is_empty(), "%s: %s moves nobody else: %s; %s" % [fight.where, what, moved, fight.told()])

func all_hit_two_are_hit(place: Place, from_eyes: bool) -> void:
	var fight: Battle = await battle(place, from_eyes, soldiers(OURS_FROM, 13, 200) + soldiers(THEIRS_FROM, 13, 100), "13 on 13, one of each hit")
	check(fight.occupants.views.size() == 26, "%s: all are drawn" % fight.where)
	two_lines(fight, [100, 200])
	stands_rightly(fight.occupants, place, fight.where)
	check(is_equal_approx(fight.occupants.crowd_scale, 1.0), "%s: at full size (%.2f)" % [fight.where, fight.occupants.crowd_scale])
	var reach: float = RoomOccupants.flat_distance(fight.at(100), fight.at(200))
	check(reach < RoomOccupantsFight.FULL_REACH, "%s: the two who are hit are at each other's reach: %.2f" % [fight.where, reach])
	for id: int in fight.ids(OURS_FROM) + fight.ids(THEIRS_FROM):
		fight.occupants.place(id)
		var towards: float = 1.0 if id < THEIRS_FROM else -1.0
		check(fight.occupants.views[id].global_transform.basis.z.dot(fight.forward()) * towards > 0.0, "%s: %d faces the other side" % [fight.where, id])
	await close(fight.occupants)

func no_room_ahead(place: Place, from_eyes: bool) -> void:
	for player: bool in [false, true]:
		var crowd: Array[Dictionary] = soldiers(OURS_FROM, 12, 200) + soldiers(THEIRS_FROM, 13, 100)
		if player:
			crowd[13]["fighting"] = "you"
		var fight: Battle = await battle(place, from_eyes, crowd, "13 on 13, the player %s" % ("hit" if player else "not hit"))
		print("crowd smoke: %s: spacing %.2f, size %.3f" % [fight.where, fight.occupants.crowd_pitch, fight.occupants.crowd_scale])
		var hit: Array[int] = [100, 200]
		if player:
			hit.append(YOU)
		two_lines(fight, hit)
		stands_rightly(fight.occupants, place, fight.where)
		await close(fight.occupants)

func everyone_is_hit(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = soldiers(OURS_FROM, 13, 200) + soldiers(THEIRS_FROM, 13, 100)
	for index: int in range(26):
		crowd[index]["fighting"] = (THEIRS_FROM if index < 13 else OURS_FROM) + index % 13
	var fight: Battle = await battle(place, from_eyes, crowd, "13 pairs of two sides")
	two_lines(fight, fight.ids(OURS_FROM) + fight.ids(THEIRS_FROM))
	stands_rightly(fight.occupants, place, fight.where)
	await close(fight.occupants)

func blows_move_nobody(place: Place, from_eyes: bool) -> void:
	var fight: Battle = await battle(place, from_eyes, soldiers(OURS_FROM, 6, 200) + soldiers(THEIRS_FROM, 6, 100), "hitting and leaving off")
	var before: Dictionary[int, Vector3] = by_id(fight.occupants)
	for turn: int in range(3):
		for id: int in [103, 105, 204]:
			fight.say(id, null)
			fight.wait(3000)
			same_places(fight, before, [], "%d leaving off" % id)
			fight.say(id, 200 if id < THEIRS_FROM else 100)
			fight.wait(3000)
			same_places(fight, before, [], "%d hitting again" % id)
	two_lines(fight, [100, 200])
	await close(fight.occupants)

func rescue_swaps(place: Place, from_eyes: bool) -> void:
	for known: Vector2i in [Vector2i(103, 100), Vector2i(-1, 100), Vector2i(103, -1)]:
		var crowd: Array[Dictionary] = soldiers(OURS_FROM, 6, 200) + soldiers(THEIRS_FROM, 6, 100)
		crowd[7]["fighting"] = 101
		var fight: Battle = await battle(place, from_eyes, crowd, "a rescue by %d of %d" % [known.x, known.y])
		two_lines(fight, [100, 101, 200])
		fight.occupants.line.rescued(fight.occupants, known.x, known.y)
		var hit: Array[int] = [101, 200]
		if known.y < 0:
			hit.append(100)
		if known.x >= 0:
			hit.append(103)
		two_lines(fight, hit)
		fight.say(202, 100 if known.x < 0 else 103)
		fight.wait(100)
		if known.x >= 0:
			two_lines(fight, hit)
		stands_rightly(fight.occupants, place, fight.where)
		await close(fight.occupants)

func hold_runs_out(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = soldiers(OURS_FROM, 6, 200) + soldiers(THEIRS_FROM, 6, 100)
	crowd[7]["fighting"] = 101
	var fight: Battle = await battle(place, from_eyes, crowd, "no longer hit")
	var before: Dictionary[int, Vector3] = by_id(fight.occupants)
	for id: int in [200, 202, 203, 204, 205]:
		fight.say(id, 101)
	fight.wait(9000)
	same_places(fight, before, [], "9 s after the last blow, time")
	two_lines(fight, [100, 101, 200])
	fight.wait(1500)
	two_lines(fight, [101, 200])
	same_places(fight, before, [100], "one falling back")
	fight.occupants.line.struck(fight.occupants, 104, 200)
	two_lines(fight, [101, 104, 200])
	await close(fight.occupants)

func player_hit_or_not(place: Place, from_eyes: bool) -> void:
	var fight: Battle = await battle(place, from_eyes, soldiers(OURS_FROM, 6, 200) + soldiers(THEIRS_FROM, 6, 100), "the player not hit, then hit")
	two_lines(fight, [100, 200])
	fight.say(201, "you")
	two_lines(fight, [YOU, 100, 200])
	stands_rightly(fight.occupants, place, fight.where)
	fight.say(201, 100)
	fight.wait(9000)
	two_lines(fight, [YOU, 100, 200])
	fight.wait(1500)
	two_lines(fight, [100, 200])
	await close(fight.occupants)

func third_on_a_flank(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = soldiers(OURS_FROM, 9, 200) + soldiers(THEIRS_FROM, 9, 100) + soldiers(WILD_FROM, 2, 100)
	crowd[3]["fighting"] = 300
	crowd[10]["fighting"] = 300
	crowd[11]["fighting"] = 301
	var fight: Battle = await battle(place, from_eyes, crowd, "three sides")
	two_lines(fight, [100, 200])
	stands_rightly(fight.occupants, place, fight.where)
	var fighters: Array[int] = fight.ids(OURS_FROM) + fight.ids(THEIRS_FROM)
	var wild: Array[int] = fight.ids(WILD_FROM)
	var low: float = fighters.map(fight.aside).min()
	var high: float = fighters.map(fight.aside).max()
	var far: float = fighters.map(fight.ahead).max()
	for id: int in wild:
		var beside: bool = fight.aside(id) < low or fight.aside(id) > high
		check(fight.ahead(id) > far if place.ground.size.x < 3.0 else beside, "%s: %d stands apart from both sides: %.2f aside of %.2f to %.2f, %.2f ahead of %.2f" % [
			fight.where, id, fight.aside(id), low, high, fight.ahead(id), far])
	check((fight.aside(wild[0]) > high) == (fight.aside(wild[1]) > high), "%s: the third side stands on one flank" % fight.where)
	await close(fight.occupants)

func comes_and_goes(place: Place, from_eyes: bool) -> void:
	var fight: Battle = await battle(place, from_eyes, soldiers(OURS_FROM, 9, 200) + soldiers(THEIRS_FROM, 9, 100), "one coming and going")
	var hit: Array[int] = [100, 200]
	for from: int in [OURS_FROM, THEIRS_FROM]:
		var before: Dictionary[int, Vector3] = by_id(fight.occupants)
		fight.occupants.chars.apply_add(soldiers(from + 50, 1, 300 - from)[0])
		same_places(fight, before, [], "one joining")
		two_lines(fight, hit)
		fight.occupants.chars.apply_remove(from + 50)
		same_places(fight, before, [], "one leaving")
		var gone: int = from + 4
		fight.occupants.chars.apply_remove(gone)
		same_places(fight, before, [], "%d leaving" % gone)
		fight.say(from + 5, null)
		before = by_id(fight.occupants)
		fight.say(300 - from + 6, from + 5)
		same_places(fight, before, [from + 5], "one hit for the first time")
		hit.append(from + 5)
		two_lines(fight, hit)
	stands_rightly(fight.occupants, place, fight.where)
	await close(fight.occupants)

func riders_in_lines(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = []
	for from: int in [OURS_FROM, THEIRS_FROM]:
		for index: int in range(4):
			crowd.append({"id": from + index, "name": "*a Rider*", "type": "npc", "position": "riding", "riding": from + 50 + index, "fighting": 300 - from})
			crowd.append({"id": from + 50 + index, "name": "a trained horse", "type": "npc", "position": "standing"})
	var fight: Battle = await battle(place, from_eyes, crowd, "riders, one of each side hit")
	two_lines(fight, [150, 250])
	stands_rightly(fight.occupants, place, fight.where)
	await close(fight.occupants)

func small_fight(place: Place, from_eyes: bool) -> void:
	for count: int in [1, 2, 3]:
		var fight: Battle = await battle(place, from_eyes, soldiers(THEIRS_FROM, count, "you"), "%d on the player" % count)
		var near: float = RoomOccupants.flat_distance(fight.at(THEIRS_FROM), fight.occupants.viewer)
		check(absf(near - RoomOccupantsFight.FULL_REACH) < SLACK, "%s: the first stands at its reach: %.2f" % [fight.where, near])
		for id: int in fight.ids(THEIRS_FROM):
			check(RoomOccupantsFloor.in_sight(fight.occupants, fight.at(id)), "%s: %d is in view" % [fight.where, id])
		await close(fight.occupants)
	var beside: Battle = await battle(place, from_eyes, soldiers(OURS_FROM, 1, 200) + soldiers(THEIRS_FROM, 1, "you"), "two against one")
	check(absf(beside.ahead(100) - beside.ahead(200)) > 1.0 and beside.ahead(100) < beside.ahead(200), "%s: the helper stands on the player's side" % beside.where)
	await close(beside.occupants)

func bridge() -> Place:
	var place := Place.new(Floor.new("a bridge 7 wide and 8 long", 7.0, 8.0))
	place.stands = Vector2.ZERO
	return place

func shapes() -> void:
	for from_eyes: bool in [false, true]:
		for place: Place in [Place.new(Floor.new("a room of a cell", 16.0, 16.0)), bridge()]:
			await rows_and_gaps(place, from_eyes)
			await big_bodies(place, from_eyes)
			await third_together(place, from_eyes)
		await third_together(Place.new(Floor.new("a deck 2.0 wide", 2.0, 16.0)), from_eyes)

func rows_and_gaps(place: Place, from_eyes: bool) -> void:
	for player: bool in [false, true]:
		var crowd: Array[Dictionary] = soldiers(OURS_FROM, 12, 200) + soldiers(THEIRS_FROM, 13, 100)
		if player:
			crowd[13]["fighting"] = "you"
		var fight: Battle = await battle(place, from_eyes, crowd, "the shape of 13 on 13, the player %s" % ("hit" if player else "not hit"))
		check(is_equal_approx(fight.occupants.crowd_scale, 1.0), "%s: nobody shrinks (%.2f); %s" % [fight.where, fight.occupants.crowd_scale, fight.told()])
		stands_rightly(fight.occupants, place, fight.where)
		var sides: Array[Array] = [fight.ids(OURS_FROM) + [YOU], fight.ids(THEIRS_FROM)]
		var middles: Array[float] = []
		for index: int in range(2):
			var towards: float = 1.0 if index == 0 else -1.0
			var first := sides[index].filter(fight.occupants.line.stands_first)
			var behind := sides[index].filter(func(id: int) -> bool: return not fight.occupants.line.stands_first(id))
			var front: float = first.map(func(id: int) -> float: return fight.ahead(id) * towards).min()
			var rows := behind.map(func(id: int) -> float: return fight.ahead(id) * towards)
			rows.sort()
			rows.reverse()
			var between: float = 0.0
			for at: int in range(1, rows.size()):
				between = maxf(between, rows[at - 1] - rows[at])
			var gap: float = front - rows[0]
			check(gap > 0.8 and gap > between * 1.2, "%s: the front stands clear of the back line: %.2f, %.2f between its rows; %s" % [fight.where, gap, between, fight.told()])
			var asides := sides[index].map(fight.aside)
			middles.append((asides.min() + asides.max()) * 0.5 - fight.aside(YOU))
		var file: float = RoomOccupantsFight.file_of(fight.occupants)
		check(absf(middles[0] - middles[1]) <= file and (player or (absf(middles[0]) <= file and absf(middles[1]) <= file)),
			"%s: both sides stand on one axis: %.2f and %.2f off the player; %s" % [fight.where, middles[0], middles[1], fight.told()])
		if not player:
			beside_and_behind(fight)
		await close(fight.occupants)

func beside_and_behind(fight: Battle) -> void:
	var row: float = fight.ahead(YOU)
	var left: int = 0
	var right: int = 0
	var behind: int = 0
	for id: int in fight.ids(OURS_FROM):
		if fight.occupants.line.stands_first(id):
			continue
		var off: float = fight.ahead(id) - row
		check(off < 0.2, "%s: %d of the back line stands beside or behind the player, not before him: %.2f; %s" % [fight.where, id, off, fight.told()])
		if off < -0.2:
			behind += 1
		elif fight.aside(id) < fight.aside(YOU):
			left += 1
		else:
			right += 1
	check(left > 0 and right > 0 and behind > 0, "%s: the back line goes on at both sides of the player and behind him: %d, %d, %d; %s" % [
		fight.where, left, right, behind, fight.told()])

func big_bodies(place: Place, from_eyes: bool) -> void:
	var fight: Battle = await battle(place, from_eyes, soldiers(OURS_FROM, 9, 200) + soldiers(THEIRS_FROM, 10, 100), "trolls among them")
	var trolls: Array[int] = [103, 201, 204, 207]
	for id: int in trolls:
		fight.occupants.views[id].rebody({"height": 2.6, "model": Silhouettes.path_of("troll")}, "a troll")
	fight.occupants.forget_places()
	fight.occupants.relayout(false)
	two_lines(fight, [100, 200])
	stands_rightly(fight.occupants, place, fight.where)
	var everyone: Array[int] = fight.ids(OURS_FROM) + fight.ids(THEIRS_FROM)
	everyone.append(YOU)
	for one: int in everyone:
		for other: int in everyone:
			if other <= one:
				continue
			var need: float = ((1.2 if one in trolls else 0.6) + (1.2 if other in trolls else 0.6)) * 0.5 * fight.occupants.crowd_scale
			var apart: float = RoomOccupants.flat_distance(fight.at(one), fight.at(other))
			check(apart > need - SLACK, "%s: %d and %d stand apart by their widths: %.2f of %.2f" % [fight.where, one, other, apart, need])
	await close(fight.occupants)

func third_together(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = soldiers(OURS_FROM, 6, 200) + soldiers(THEIRS_FROM, 7, 100) + soldiers(WILD_FROM, 3, 102)
	crowd[2]["fighting"] = 300
	crowd[3]["fighting"] = 301
	crowd[4]["fighting"] = 302
	crowd[8]["fighting"] = 300
	crowd[9]["fighting"] = 301
	crowd[10]["fighting"] = 302
	var fight: Battle = await battle(place, from_eyes, crowd, "a third side of three")
	stands_rightly(fight.occupants, place, fight.where)
	var wild: Array[int] = fight.ids(WILD_FROM)
	for one: int in wild:
		check(fight.occupants.line.camp_of(one) == RoomOccupantsLine.Camp.THIRD, "%s: %d is of the third side" % [fight.where, one])
		for other: int in wild:
			var apart: float = RoomOccupants.flat_distance(fight.at(one), fight.at(other))
			check(apart < 3.5, "%s: the third side stays together: %d and %d are %.2f apart; %s" % [fight.where, one, other, apart, fight.told()])
	await close(fight.occupants)

func knots() -> void:
	var place := Place.new(Floor.new("a room of a cell", 16.0, 16.0))
	for from_eyes: bool in [false, true]:
		await rings_stand_together(place, from_eyes)
		await duels_stand_apart(place, from_eyes)
		await chain_of_three_sides(place, from_eyes)
		await one_changes_target(place, from_eyes)
		await look_in_a_fight(place, from_eyes)

static func ring(ours: Vector2i, theirs: Vector2i) -> Array[Dictionary]:
	return [person(ours.x, "a soldier", theirs.x), person(theirs.x, "an orc", ours.y), person(ours.y, "a soldier", theirs.y), person(theirs.y, "an orc", ours.x)]

func knots_apart(fight: Battle, groups: Array[Array]) -> void:
	var spans: Array[Vector2] = []
	var inside: float = 0.0
	for group: Array in groups:
		var span := Vector2(INF, -INF)
		for from: int in [OURS_FROM, THEIRS_FROM]:
			var asides := group.filter(func(id: int) -> bool: return id >= from and id < from + 100).map(fight.aside)
			asides.sort()
			for index: int in range(asides.size()):
				span = Vector2(minf(span.x, asides[index]), maxf(span.y, asides[index]))
				if index > 0:
					inside = maxf(inside, asides[index] - asides[index - 1])
		spans.append(span)
	inside = maxf(inside, RoomOccupantsFight.BODY_APART)
	spans.sort_custom(func(one: Vector2, other: Vector2) -> bool: return one.x < other.x)
	for index: int in range(1, spans.size()):
		var between: float = spans[index].x - spans[index - 1].y
		check(between > inside * 1.3, "%s: clearly more room between the knots than inside one: %.2f against %.2f; %s" % [fight.where, between, inside, fight.told()])

func rings_stand_together(place: Place, from_eyes: bool) -> void:
	var fight: Battle = await battle(place, from_eyes, ring(Vector2i(100, 102), Vector2i(203, 201)) + ring(Vector2i(101, 103), Vector2i(200, 202)), "two rings of four")
	knots_apart(fight, [[100, 102, 201, 203], [101, 103, 200, 202]])
	stands_rightly(fight.occupants, place, fight.where)
	for pair: Vector2i in [Vector2i(100, 203), Vector2i(102, 201), Vector2i(101, 200), Vector2i(103, 202)]:
		var file: float = RoomOccupantsFight.file_of(fight.occupants)
		check(absf(fight.aside(pair.x) - fight.aside(pair.y)) < file * 1.5, "%s: %s stand opposite each other; %s" % [fight.where, pair, fight.told()])
	await close(fight.occupants)

func duels_stand_apart(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = [person(100, "a soldier", 200), person(200, "an orc", 100), person(101, "a soldier", 201), person(201, "an orc", 101)]
	var fight: Battle = await battle(place, from_eyes, crowd, "two duels")
	check(fight.occupants.line.knots.get(100) == fight.occupants.line.knots.get(200) and fight.occupants.line.knots.get(100) != fight.occupants.line.knots.get(101),
		"%s: two knots: %s" % [fight.where, fight.occupants.line.knots])
	var reach: float = RoomOccupants.flat_distance(fight.at(100), fight.at(200))
	var between: float = absf(fight.aside(100) - fight.aside(101))
	check(between > reach, "%s: more room between the duels than between two who fight: %.2f, %.2f; %s" % [fight.where, between, reach, fight.told()])
	await close(fight.occupants)

func chain_of_three_sides(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = ring(Vector2i(100, 101), Vector2i(200, 201))
	crowd.append_array([person(102, "a soldier", 300), person(300, "a grey wolf", 202), person(202, "an orc", 102)])
	var fight: Battle = await battle(place, from_eyes, crowd, "a chain across three sides")
	if not from_eyes:
		knots_apart(fight, [[100, 101, 200, 201], [102, 202]])
	for near: int in [102, 202]:
		for far: int in [100, 101, 200, 201]:
			check(absf(fight.aside(near) - fight.aside(300)) < absf(fight.aside(far) - fight.aside(300)),
				"%s: %d, linked with the wolf, stands on its side of %d; %s" % [fight.where, near, far, fight.told()])
	await close(fight.occupants)

func one_changes_target(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = []
	for index: int in range(3):
		crowd.append(person(OURS_FROM + index, "a soldier", THEIRS_FROM + index))
		crowd.append(person(THEIRS_FROM + index, "an orc", OURS_FROM + index))
	crowd.append(person(103, "a soldier", 200))
	var fight: Battle = await battle(place, from_eyes, crowd, "three duels and a helper")
	var before: Dictionary[int, Vector3] = by_id(fight.occupants)
	fight.say(103, null)
	fight.wait(5000)
	same_places(fight, before, [], "a short pause")
	fight.say(103, 202)
	same_places(fight, before, [103], "a new target")
	check(absf(fight.aside(103) - fight.aside(202)) < absf(fight.aside(103) - fight.aside(200)), "%s: he stands by the one he hits now; %s" % [fight.where, fight.told()])
	await close(fight.occupants)

func look_in_a_fight(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = []
	for index: int in range(3):
		crowd.append(person(OURS_FROM + index, "a soldier", THEIRS_FROM + index))
		crowd.append(person(THEIRS_FROM + index, "an orc", OURS_FROM + index))
	crowd.append(person(103, "a soldier", 200))
	var fight: Battle = await battle(place, from_eyes, crowd, "a look in three duels")
	looked_again(fight, crowd)
	var before: Dictionary[int, Vector3] = by_id(fight.occupants)
	var bodies: Dictionary[int, EntityView] = fight.occupants.views.duplicate()
	looked_again(fight, crowd)
	same_places(fight, before, [], "a look that changes nothing")
	crowd[-1]["fighting"] = 202
	looked_again(fight, crowd)
	same_places(fight, before, [103], "a look that tells of a new target")
	check(absf(fight.aside(103) - fight.aside(202)) < absf(fight.aside(103) - fight.aside(200)), "%s: after the look he stands by the one he fights; %s" % [fight.where, fight.told()])
	check(fight.occupants.views == bodies, "%s: a look builds nobody anew" % fight.where)
	await close(fight.occupants)

func looked_again(fight: Battle, crowd: Array[Dictionary]) -> void:
	fight.occupants.chars.receive(Protocol.ROOM_INFO, {"id": 700})
	fight.occupants.chars.receive(Protocol.ROOM_CHARS_SET, crowd.duplicate(true))

func background() -> Array[Dictionary]:
	return soldiers(OURS_FROM, 3, 200) + soldiers(THEIRS_FROM, 3, 100)

static func person(id: int, name: String, foe: Variant) -> Dictionary:
	var one := {"id": id, "name": name, "type": "npc", "position": "standing"}
	if foe != null:
		one["fighting"] = foe
	return one

func sided_fight(place: Place, from_eyes: bool, extras: Array, what: String) -> Battle:
	var crowd: Array[Dictionary] = background()
	crowd.append_array(extras)
	return await battle(place, from_eyes, crowd, what)

func charmed_beside_its_owner(place: Place, from_eyes: bool) -> void:
	for troll_first: bool in [true, false]:
		var troll := person(250, "a cave troll", 251)
		var orc := person(251, "an orc", 250)
		var fight: Battle = await sided_fight(place, from_eyes, [troll, orc] if troll_first else [orc, troll],
			"an ungrouped ally's troll against an orc, %s listed first" % ("the troll" if troll_first else "the orc"))
		fight.occupants.line.struck(fight.occupants, 251, YOU)
		var line: RoomOccupantsLine = fight.occupants.line
		check(line.camp_of(251) == RoomOccupantsLine.Camp.THEIRS and line.camp_of(250) == RoomOccupantsLine.Camp.OURS,
			"%s: the orc stands opposite, the troll on our half: %d, %d" % [fight.where, line.camp_of(251), line.camp_of(250)])
		var kept: Dictionary[int, RoomOccupantsLine.Camp] = line.camps.duplicate()
		fight.wait(0)
		check(line.camps == kept, "%s: asked again, the same sides" % fight.where)
		line.struck(fight.occupants, 251, 250)
		fight.wait(RoomOccupantsLine.HOLD_MSEC + 1000)
		line.refresh(fight.occupants)
		check(line.camp_of(251) == RoomOccupantsLine.Camp.THEIRS and line.camp_of(250) == RoomOccupantsLine.Camp.OURS,
			"%s: the player leaves off, the two keep their sides: %d, %d" % [fight.where, line.camp_of(251), line.camp_of(250)])
		await close(fight.occupants)
		var mob := person(150, "a charmed warg", 151)
		var ally := person(151, "a ranger", 150)
		fight = await sided_fight(place, from_eyes, [ally, mob] if troll_first else [mob, ally],
			"an enemy's charmed mob against an ungrouped ally, %s listed first" % ("the ally" if troll_first else "the mob"))
		fight.occupants.line.struck(fight.occupants, YOU, 150)
		line = fight.occupants.line
		check(line.camp_of(151) == RoomOccupantsLine.Camp.OURS and line.camp_of(150) == RoomOccupantsLine.Camp.THEIRS,
			"%s: the ally on our half, the mob opposite: %d, %d" % [fight.where, line.camp_of(151), line.camp_of(150)])
		await close(fight.occupants)
		var owner := person(151, "a ranger", 251)
		fight = await sided_fight(place, from_eyes, [owner, troll, orc] if troll_first else [orc, troll, owner],
			"an ally and his troll against an orc, the player looks on, %s listed first" % ("the ally" if troll_first else "the orc"))
		line = fight.occupants.line
		check(line.camp_of(151) == RoomOccupantsLine.Camp.OURS and line.camp_of(250) == RoomOccupantsLine.Camp.OURS and line.camp_of(251) == RoomOccupantsLine.Camp.THEIRS,
			"%s: the troll stands with the ally: %d, %d, %d" % [fight.where, line.camp_of(151), line.camp_of(250), line.camp_of(251)])
		fight.say(151, null)
		fight.wait(RoomOccupantsLine.HOLD_MSEC + 1000)
		line.refresh(fight.occupants)
		check(line.camp_of(250) == RoomOccupantsLine.Camp.OURS and line.camp_of(251) == RoomOccupantsLine.Camp.THEIRS,
			"%s: the ally leaves off, the troll stays: %d, %d" % [fight.where, line.camp_of(250), line.camp_of(251)])
		await close(fight.occupants)

func sides_change_with_the_fight(place: Place, from_eyes: bool) -> void:
	var fight: Battle = await sided_fight(place, from_eyes, [person(151, "a ranger", 251), person(251, "an orc", 151), person(301, "a grey wolf", 151)],
		"a wolf on an ally, then on the orc too, the player looks on")
	var line: RoomOccupantsLine = fight.occupants.line
	check(line.camp_of(301) == RoomOccupantsLine.Camp.THEIRS, "%s: the wolf stands opposite the ally first: %d" % [fight.where, line.camp_of(301)])
	line.struck(fight.occupants, 251, 301)
	check(line.camp_of(151) == RoomOccupantsLine.Camp.OURS and line.camp_of(251) == RoomOccupantsLine.Camp.THEIRS and line.camp_of(301) == RoomOccupantsLine.Camp.THIRD,
		"%s: it attacks both, it stands on the flank: %d, %d, %d" % [fight.where, line.camp_of(151), line.camp_of(251), line.camp_of(301)])
	await close(fight.occupants)
	fight = await sided_fight(place, from_eyes, [person(151, "a ranger", 251), person(250, "a cave troll", 251), person(251, "an orc", 151)],
		"a troll turns on its owner, the player looks on")
	line = fight.occupants.line
	check(line.camp_of(250) == RoomOccupantsLine.Camp.OURS, "%s: the troll stands with its owner first: %d" % [fight.where, line.camp_of(250)])
	fight.say(250, 151)
	fight.wait(0)
	check(line.camp_of(151) == RoomOccupantsLine.Camp.OURS and line.camp_of(250) == RoomOccupantsLine.Camp.THEIRS and line.camp_of(251) == RoomOccupantsLine.Camp.THEIRS,
		"%s: the owner on our half, the troll and the orc opposite: %d, %d, %d" % [fight.where, line.camp_of(151), line.camp_of(250), line.camp_of(251)])
	await close(fight.occupants)
	fight = await sided_fight(place, from_eyes, [person(151, "a ranger", 251), person(251, "an orc", 151)], "both are marked the other way, the player looks on")
	line = fight.occupants.line
	line.sides = func(id: int) -> FightSides.Whose:
		return FightSides.Whose.ENEMYS if id == 151 else (FightSides.Whose.OURS if id == 251 else side_of(id))
	line.forget_sides()
	fight.wait(0)
	check(line.camp_of(151) == RoomOccupantsLine.Camp.THEIRS and line.camp_of(251) == RoomOccupantsLine.Camp.OURS,
		"%s: they change sides at once: %d, %d" % [fight.where, line.camp_of(151), line.camp_of(251)])
	await close(fight.occupants)
	for owner: Array in [[], [person(151, "a ranger", 251)]]:
		var whose: Dictionary[int, FightSides.Whose] = {}
		fight = await sided_fight(place, from_eyes, owner + [person(250, "a cave troll", 251), person(251, "an orc", 250)],
			"names are lost and come back%s" % (", the owner fights too" if not owner.is_empty() else ""))
		line = fight.occupants.line
		line.sides = func(id: int) -> FightSides.Whose: return whose[id] if whose.has(id) else side_of(id)
		line.struck(fight.occupants, 251, YOU)
		var rename: Callable = func(id: int, name: String, side: FightSides.Whose) -> void:
			whose[id] = side
			fight.occupants.chars.apply_update({"id": id, "name": name})
			fight.wait(1000)
			check(line.camp_of(250) == RoomOccupantsLine.Camp.OURS and line.camp_of(251) == RoomOccupantsLine.Camp.THEIRS,
				"%s: %d is now %s, the troll and the orc keep their sides: %d, %d" % [fight.where, id, name, line.camp_of(250), line.camp_of(251)])
		rename.call(251, "someone", FightSides.Whose.NOBODYS)
		line.struck(fight.occupants, 251, 250)
		rename.call(251, "an orc", FightSides.Whose.ENEMYS)
		rename.call(251, "someone", FightSides.Whose.NOBODYS)
		rename.call(250, "someone", FightSides.Whose.NOBODYS)
		rename.call(250, "a cave troll", FightSides.Whose.ENEMYS)
		rename.call(251, "an orc", FightSides.Whose.ENEMYS)
		await close(fight.occupants)
	var marked: Dictionary[int, FightSides.Whose] = {301: FightSides.Whose.OURS}
	fight = await sided_fight(place, from_eyes, [person(301, "a grey wolf", 302), person(302, "a brown bear", 301)], "a mark is set and taken back, the player looks on")
	line = fight.occupants.line
	line.sides = func(id: int) -> FightSides.Whose: return marked[id] if marked.has(id) else side_of(id)
	for word: Array in [[FightSides.Whose.OURS, FightSides.Whose.NOBODYS], [FightSides.Whose.NOBODYS, FightSides.Whose.OURS]]:
		marked[301] = word[0]
		marked[302] = word[1]
		line.forget_sides()
		fight.wait(0)
		var friend: int = 301 if word[0] == FightSides.Whose.OURS else 302
		check(line.camp_of(friend) == RoomOccupantsLine.Camp.OURS and line.camp_of(603 - friend) == RoomOccupantsLine.Camp.THEIRS,
			"%s: %d is the friend, the other stands opposite: %d, %d" % [fight.where, friend, line.camp_of(301), line.camp_of(302)])
	await close(fight.occupants)
	fight = await sided_fight(place, from_eyes, [person(151, "a ranger", 251), person(251, "an orc", 252), person(252, "an orc", 151)],
		"two orcs on an ally hit each other, the player looks on")
	line = fight.occupants.line
	line.struck(fight.occupants, 151, 251)
	check(line.camp_of(151) == RoomOccupantsLine.Camp.OURS and line.camp_of(251) == RoomOccupantsLine.Camp.THEIRS and line.camp_of(252) == RoomOccupantsLine.Camp.THIRD,
		"%s: the lower id stays opposite, the other goes to the flank: %d, %d, %d" % [fight.where, line.camp_of(151), line.camp_of(251), line.camp_of(252)])
	await close(fight.occupants)

func strangers_and_the_company(place: Place, from_eyes: bool) -> void:
	for wolf_first: bool in [true, false]:
		var wolf := person(300, "a grey wolf", 301)
		var bear := person(301, "a brown bear", 300)
		var fight: Battle = await sided_fight(place, from_eyes, [wolf, bear] if wolf_first else [bear, wolf],
			"a wolf and a bear, %s listed first" % ("the wolf" if wolf_first else "the bear"))
		var line: RoomOccupantsLine = fight.occupants.line
		check(line.camp_of(300) != RoomOccupantsLine.Camp.NONE and line.camp_of(300) != line.camp_of(301),
			"%s: strangers fighting stand on two sides" % fight.where)
		var kept: Dictionary[int, RoomOccupantsLine.Camp] = line.camps.duplicate()
		fight.wait(0)
		check(line.camps == kept, "%s: asked again, the same sides" % fight.where)
		line.struck(fight.occupants, 301, YOU)
		check(line.camp_of(301) == RoomOccupantsLine.Camp.THEIRS and line.camp_of(300) == RoomOccupantsLine.Camp.OURS,
			"%s: the player attacks the bear: it stands opposite, the wolf on our half: %d, %d" % [fight.where, line.camp_of(301), line.camp_of(300)])
		await close(fight.occupants)

func two_of_one_side(place: Place, from_eyes: bool) -> void:
	for first_listed: bool in [true, false]:
		var one := person(260, "an orc", 261)
		var other := person(261, "an orc", 260)
		var fight: Battle = await sided_fight(place, from_eyes, [one, other] if first_listed else [other, one], "two orcs fight each other, the player looks on")
		var line: RoomOccupantsLine = fight.occupants.line
		check(line.camp_of(260) == RoomOccupantsLine.Camp.THEIRS and line.camp_of(261) == RoomOccupantsLine.Camp.THIRD,
			"%s: one keeps his side, the other stands on the flank, neither on our half: %d, %d" % [fight.where, line.camp_of(260), line.camp_of(261)])
		var kept: Dictionary[int, RoomOccupantsLine.Camp] = line.camps.duplicate()
		fight.wait(0)
		check(line.camps == kept, "%s: asked again, the same sides" % fight.where)
		await close(fight.occupants)

func bashing_the_third_of_three(place: Place, from_eyes: bool) -> void:
	var fight: Battle = await battle(place, from_eyes, soldiers(THEIRS_FROM, 3, "you"), "three on the player, the third bashed")
	fight.occupants.line.struck(fight.occupants, 202, YOU)
	var before: Dictionary[int, Vector3] = by_id(fight.occupants)
	for turn: int in range(2):
		fight.wait(11000)
		same_places(fight, before, [], "11 s after the bash")
		fight.occupants.line.struck(fight.occupants, 202, YOU)
		same_places(fight, before, [], "bashing again")
	await close(fight.occupants)

func group_member_hit_last(place: Place, from_eyes: bool) -> void:
	var crowd: Array[Dictionary] = [person(100, "a tall man", 201), person(200, "an orc", 100), person(201, "an orc", null), person(202, "an orc", null)]
	var fight: Battle = await battle(place, from_eyes, crowd, "a group member hit last")
	fight.occupants.party = func() -> Dictionary: return {"players": [100], "followers": [], "picked": -1}
	RoomOccupantsParty.party_changed(fight.occupants)
	fight.occupants.line.struck(fight.occupants, 201, YOU)
	fight.wait(3000)
	fight.say(200, null)
	fight.wait(3000)
	var before: Dictionary[int, Vector3] = by_id(fight.occupants)
	fight.wait(11000)
	same_places(fight, before, [], "11 s after the last blow on him")
	fight.occupants.line.struck(fight.occupants, 100, 200)
	same_places(fight, before, [], "hit again")
	await close(fight.occupants)

func sides_from_names(place: Place) -> void:
	var sides := FightSides.new()
	check(sides.load_rules(), "the shipped side words are read")
	sides.set_side("free")
	var crowd: Array[Dictionary] = []
	for index: int in range(3):
		crowd.append(person(OURS_FROM + index, "an elven ranger", THEIRS_FROM))
		crowd.append(person(THEIRS_FROM + index, "an orc scout", OURS_FROM))
	crowd.append(person(WILD_FROM, "a grey wolf", OURS_FROM))
	var fight: Battle = await battle(place, false, crowd, "sides from names")
	var chars: RoomChars = fight.occupants.chars
	var line: RoomOccupantsLine = fight.occupants.line
	line.clear()
	line.sides = func(id: int) -> FightSides.Whose: return sides.whose(chars, null, id)
	fight.wait(0)
	for index: int in range(3):
		check(line.camp_of(OURS_FROM + index) == RoomOccupantsLine.Camp.OURS, "%s: an elven ranger is on our half" % fight.where)
		check(line.camp_of(THEIRS_FROM + index) == RoomOccupantsLine.Camp.THEIRS, "%s: an orc scout is opposite" % fight.where)
	check(line.camp_of(WILD_FROM) == RoomOccupantsLine.Camp.THEIRS, "%s: a wolf of no side stands opposite whom it fights" % fight.where)
	await close(fight.occupants)
