# tier: fast
extends "res://tests/crowd_smoke.gd"

const STRIP: Array = [[-1.5, 8.0], [1.5, 8.0], [1.5, -8.0], [-1.5, -8.0]]
const BEND: Array = [[-1.5, 8.0], [1.5, 8.0], [1.5, 1.5], [8.0, 1.5], [8.0, -1.5], [1.5, -1.5], [1.5, -8.0], [-1.5, -8.0]]
const BROKEN: Array = [[-1.5, 1.5], [1.5, 1.5], [1.5, -8.0], [-1.5, -8.0]]
const JUNCTION: Array = [[-1.0, 7.5], [2.5, 7.5], [2.5, 8.0], [3.5, 8.0], [3.5, -8.0], [-1.0, -8.0]]
const ASIDE: Array = [[4.5, 7.0], [7.5, 7.0], [7.5, -6.0], [4.5, -6.0]]
const SHAPES: Dictionary[String, Array] = {"a 4 m strip": STRIP, "a bend with a side arm": BEND, "a broken end": BROKEN, "an offset junction": JUNCTION}
const COUNTS: Array[int] = [1, 10, 24, 36]
const FULL_SIZE_FOR: int = 10
const PROBE: float = 0.25
const LOOKS: int = 20000

func run() -> void:
	routes()
	crossings()
	await holding()
	await crowds()
	await walks_round()
	await ways_in_and_out()
	await backstabs()
	await controls()
	print("open floor smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func outline(points: Array) -> PackedVector2Array:
	return PlayZone.outline_of({"zone": points})

func on_line(zone: PackedVector2Array, line: PackedVector2Array) -> bool:
	for k: int in range(1, line.size()):
		for share: int in 21:
			if not FloorRoute.holds(zone, line[k - 1].lerp(line[k], share / 20.0)):
				return false
	return true

func routes() -> void:
	for label: String in SHAPES:
		var zone: PackedVector2Array = outline(SHAPES[label])
		var held: Array[Vector2] = []
		for x: int in range(-8, 9, 2):
			for z: int in range(-8, 9, 2):
				held.append(FloorRoute.nearest(zone, Vector2(x, z), RoomArea.HOLD_MARGIN))
		for from: Vector2 in held:
			for to: Vector2 in held:
				var line := PackedVector2Array([from])
				line.append_array(FloorRoute.stops(zone, from, to))
				line.append(to)
				check(on_line(zone, line), "%s: the way from %s to %s stays on the floor: %s" % [label, from, to, line])
	var bend: PackedVector2Array = outline(BEND)
	check(not FloorRoute.clear(bend, Vector2(0.0, -6.0), Vector2(6.0, 0.0)), "the straight step cuts the corner")
	check(FloorRoute.stops(bend, Vector2(0.0, -6.0), Vector2(6.0, 0.0)) == PackedVector2Array([Vector2(1.5, -1.5)]), "and the way goes round it")
	check(FloorRoute.stops(outline(STRIP), Vector2(0.0, -7.0), Vector2(1.0, 7.0)).is_empty(), "a clear step stays straight")
	check(FloorRoute.stops(PackedVector2Array(), Vector2.ZERO, Vector2.ONE).is_empty(), "an ordinary floor adds no stop")

func floor_at(points: Array, side: int, at: Vector2) -> FloorRoute.Floor:
	var found := FloorRoute.Floor.new()
	var zone: PackedVector2Array = outline(points)
	for point: Vector2 in zone:
		found.zone.append(point + at)
	for gate: PackedVector2Array in FloorRoute.gates(zone, side):
		found.gates.append(PackedVector2Array([gate[0] + at, gate[1] + at]))
	return found

func crossings() -> void:
	var leaving: FloorRoute.Floor = floor_at(JUNCTION, 3, Vector2.ZERO)
	var entering: FloorRoute.Floor = floor_at(STRIP, 1, Vector2(4.0, 16.0))
	for start: Vector2 in [Vector2(0.0, 0.0), Vector2(3.2, -7.0), Vector2(-0.9, 7.0)]:
		for goal: Vector2 in [Vector2(2.6, 13.0), Vector2(5.4, 20.0), Vector2(4.0, 9.0)]:
			var found: FloorRoute.Crossing = FloorRoute.cross(leaving, entering, start, goal)
			var at: Vector2 = found.stops[found.gate]
			check(found.entry == found.gate, "floors that share a part of the side are crossed in one place")
			check(at.x >= 2.5 - EPSILON and at.x <= 3.5 + EPSILON and is_equal_approx(at.y, 8.0), "the offset junction is crossed on both floors: %s" % at)
			var line := PackedVector2Array([start])
			line.append_array(found.stops)
			line.append(goal)
			check(on_line(leaving.zone, line.slice(0, found.gate + 2)) and on_line(entering.zone, line.slice(found.gate + 1)), "and the way there stays on them: %s" % line)
	var ended: FloorRoute.Crossing = FloorRoute.cross(floor_at(BROKEN, 2, Vector2.ZERO), floor_at([], 0, Vector2(16.0, 0.0)), Vector2.ZERO, Vector2(13.0, 0.0))
	check(ended.stops[0].is_equal_approx(Vector2(1.5, 0.0)), "a way its floor does not reach is left from the floor's edge: %s" % ended.stops)
	check(FloorRoute.gates(outline(BROKEN), 3).size() == 1 and FloorRoute.gates(outline(BROKEN), 1)[0][0].distance_to(FloorRoute.gates(outline(BROKEN), 1)[0][1]) < 4.0,
		"a floor's gate is as wide as the floor there")

func new_view(name_: String) -> MapRoomView:
	var view := MapRoomView.new()
	view.id = name_
	root.add_child(view)
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side()))
	return view

func opened(points: Array) -> Dictionary:
	return {"zone": points, "open": true}

func holding() -> void:
	var view: MapRoomView = new_view("made-up open floor")
	for points: Array in [STRIP, BEND, BROKEN, JUNCTION, ASIDE, square(0.5, 2.5)]:
		view.people_floor = opened(points)
		view.remove_meta(PeopleFloor.META)
		var zone: PackedVector2Array = outline(points)
		var area: ActiveArea = PeopleFloor.measured(view)
		check(area != null and FloorRoute.holds(zone, Vector2(area.stand.x, area.stand.z)), "an open floor is always the floor, wherever the middle is: %s" % [points])
		if area == null:
			continue
		var x: float = -9.0
		while x <= 9.0:
			var z: float = -9.0
			while z <= 9.0:
				var at := Vector3(x, 0.0, z)
				var held: Vector3 = view.to_local(RoomArea.hold_in(view, view.to_global(at)))
				check(FloorRoute.holds(zone, Vector2(held.x, held.z)), "the player is held on it: %s from %s" % [held, at])
				check(not RoomSteps.in_room(view, at) or FloorRoute.holds(zone, Vector2(x, z)), "Shift does not leave it: %s" % at)
				z += PROBE
			x += PROBE
	view.queue_free()
	await process_frame

func least_clearance(zone: PackedVector2Array, points: Array[Vector3]) -> float:
	var least: float = INF
	for at: Vector3 in points:
		var flat := Vector2(at.x, at.z)
		var off: float = FloorRoute.edge_point(zone, flat).distance_to(flat)
		least = minf(least, off if FloorRoute.holds(zone, flat) else -off)
	return least

func area_of(zone: PackedVector2Array) -> float:
	var twice: float = 0.0
	for k: int in zone.size():
		twice += zone[k - 1].cross(zone[k])
	return absf(twice) * 0.5

func crowds() -> void:
	var view: MapRoomView = new_view("made-up crowded floor")
	var place := Place.new(Floor.new("an open floor", 16.0, 16.0))
	place.stands = Vector2(0.0, -1.0)
	for label: String in SHAPES:
		var zone: PackedVector2Array = outline(SHAPES[label])
		for count: int in COUNTS:
			for act: String in ["standing", "pairs", "on the player"]:
				var others: int = count - 1 if act != "pairs" else count - 1 - (count - 1) % 2
				var occupants: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side()), opened(SHAPES[label]), place, people(others, act))
				var points: Array[Vector3] = points_of(occupants)
				points.append_array(occupants.fight_points().values())
				points.append(occupants.viewer)
				var least: float = least_clearance(zone, points)
				var where: String = "%s, %d %s" % [label, count, act]
				print("open floor smoke: %s: area %.1f, size %.2f, spacing %.2f, least from the outline %.2f, %d without a place" % [
					where, area_of(zone), occupants.crowd_scale, occupants.crowd_pitch, least, occupants.overflow_count()])
				check(least >= -EPSILON, "%s: nobody is off the floor: %.2f" % [where, least])
				check(count > FULL_SIZE_FOR or act != "standing" or is_equal_approx(occupants.crowd_scale, 1.0), "%s: a narrow floor alone makes nobody smaller: %.2f" % [where, occupants.crowd_scale])
				await close(occupants)
	view.queue_free()
	await process_frame

func walks_round() -> void:
	var view: MapRoomView = new_view("made-up bend")
	var place := Place.new(Floor.new("a bend", 16.0, 16.0))
	var zone: PackedVector2Array = outline(BEND)
	var occupants: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side()), opened(BEND), place, people(1, "standing"))
	var figure: EntityView = occupants.views.values()[0]
	var spots: Array[Vector3] = [Vector3(0.0, 0.0, -7.0), Vector3(7.0, 0.0, 0.5), Vector3(0.0, 0.0, 7.0)]
	for k: int in spots.size():
		var goal: Vector3 = spots[(k + 1) % spots.size()]
		figure.snap(spots[k])
		RoomOccupantsFloor.walk(occupants, figure, goal, 0.4)
		check(figure.moving() and figure.target_position.is_equal_approx(goal), "a figure sets out for %s" % goal)
		var seen: int = 0
		while figure.moving() and seen < 2000:
			check(FloorRoute.holds(zone, Vector2(figure.position.x, figure.position.z)), "and walks round the corner, not over it: %s" % figure.position)
			seen += 1
			await process_frame
		check(seen > 1 and figure.position.distance_to(goal) < EPSILON, "and gets there: %s in %d looks" % [figure.position, seen])
	await close(occupants)
	view.queue_free()
	await process_frame

func feet_stay(zone: PackedVector2Array, figure: EntityView, where: String) -> void:
	var kept: WeakRef = weakref(figure)
	var seen: int = 0
	while seen < LOOKS:
		var walking: EntityView = kept.get_ref() as EntityView
		if walking == null or walking.is_queued_for_deletion() or not walking.moving():
			break
		var at := Vector2(walking.position.x, walking.position.z)
		check(FloorRoute.nearest(zone, at, 0.0).distance_to(at) < EPSILON, "%s: the feet stay on the floor: %s" % [where, at])
		seen += 1
		await process_frame
	check(seen > 1, "%s: the walk was looked at %d times" % [where, seen])

func ways_in_and_out() -> void:
	var view: MapRoomView = new_view("made-up bend with ways")
	var place := Place.new(Floor.new("a bend", 16.0, 16.0))
	var zone: PackedVector2Array = outline(BEND)
	var occupants: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side()), opened(BEND), place, people(1, "standing"))
	var doors: Dictionary = {"north": Vector3(0.0, 0.0, -7.5), "east": Vector3(7.5, 0.0, 0.0), "south": Vector3(0.0, 0.0, 7.5)}
	occupants.doors = doors
	occupants.bodies_per_frame = 2
	await await_until(func() -> bool: return (occupants.views.values()[0] as EntityView).has_body(), 5.0, "the figure has its body")
	var id: int = occupants.views.keys()[0]
	var figure: EntityView = occupants.views[id]
	for direction: String in doors:
		var spot: Vector3 = occupants.stand_point(id, occupants.mob_of(id))
		occupants.arrive(id, direction)
		check(figure.target_position.is_equal_approx(spot), "coming from the %s it goes to its place" % direction)
		await feet_stay(zone, figure, "coming from the %s" % direction)
	figure.snap(Vector3(0.0, 0.0, -7.0))
	occupants.views.erase(id)
	RoomOccupantsDeparture.walk_off(occupants, figure, occupants.way_point("east"))
	await feet_stay(zone, figure, "leaving by the east")
	await close(occupants)
	view.queue_free()
	await process_frame

func backstabs() -> void:
	var view: MapRoomView = new_view("made-up walk with a fight")
	var place := Place.new(Floor.new("a walk", 16.0, 16.0))
	var zone: PackedVector2Array = outline(STRIP)
	var occupants: RoomOccupants = await stood_on(view, ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side()), opened(STRIP), place, people(1, "standing"))
	var victim: EntityView = occupants.views.values()[0]
	var actor := EntityView.new()
	root.add_child(actor)
	actor.configure(Color.WHITE, "You")
	var vitals := CharVitals.new()
	var feed := CombatFeed.new()
	var director := CombatDirector.new()
	root.add_child(director)
	director.bind(feed, vitals, occupants.chars, occupants, actor)
	await process_frame
	var reach: float = EntityView.REACH * SkillActs.scale_of(victim)
	for aside: float in [0.0, 1.0, 1.5, -1.0, -1.5]:
		for quarter: int in 8:
			for along: float in [2.0, -2.0]:
				victim.snap(Vector3(aside, 0.0, 0.0))
				victim.rotation.y = quarter * PI / 4.0
				actor.snap(Vector3(0.0, 0.0, along))
				var where: String = "a victim %.1f aside, turned %d eighths, from %.0f" % [aside, quarter, along]
				var path: PackedVector3Array = director.acts.round_behind(actor, victim)
				var line := PackedVector2Array([Vector2(0.0, along)])
				for point: Vector3 in path:
					line.append(Vector2(point.x, point.z))
				check(on_line(zone, line), "%s: the way to its back stays on the floor: %s" % [where, line])
				check(absf(line[-1].distance_to(Vector2(aside, 0.0)) - reach) < EPSILON, "%s: it ends within reach" % where)
				check(SkillActs.passes(actor.global_position, path, victim.global_position) > reach * 0.5, "%s: it goes round the victim, not through" % where)
	victim.snap(Vector3(1.5, 0.0, 0.0))
	victim.rotation.y = -PI * 0.5
	actor.snap(Vector3(0.0, 0.0, 2.0))
	feed.receive("MMapper.Combat.Event", {"kind": "backstab", "phase": "attempt", "actor": "you", "target": "orc"})
	await process_frame
	check(actor.moving(), "the player steals up on the victim")
	await feet_stay(zone, actor, "stealing up on a victim at the edge")
	occupants.ground_view = null
	victim.rotation.y = -PI * 0.5
	check(director.acts.round_behind(actor, victim) == SkillActs.behind(actor, victim), "in an ordinary room the way round is today's")
	director.queue_free()
	actor.queue_free()
	await process_frame
	feed.free()
	vitals.free()
	await close(occupants)
	view.queue_free()
	await process_frame

func controls() -> void:
	var view: MapRoomView = new_view("made-up ordinary room")
	var today: ActiveArea = RoomArea.of(view)
	var far := Vector3(6.0, 0.0, 5.0)
	check(PeopleFloor.measured(view) == null and PeopleFloor.way(view, Vector3.ZERO, far) == PackedVector3Array([far]), "an ordinary room keeps its area and its straight walk")
	check(RoomArea.hold_in(view, far).is_equal_approx(today.clamp_in(far, RoomArea.HOLD_MARGIN)), "and holds the player as before")
	check(PeopleFloor.off_open(view, far) == 0.0 and PeopleFloor.stand_in(view) == today.stand, "nobody is off an ordinary room's floor by the open floor's measure")
	view.people_floor = {"zone": BEND}
	view.remove_meta(PeopleFloor.META)
	check(PeopleFloor.measured(view) != null and PeopleFloor.opened_here(view).is_empty(), "a measured floor that is not open keeps its straight walks")
	var span: Dictionary = {"scale": 0.4, "zone": [[-3.0, 0.45], [3.0, 0.45], [3.0, -0.45], [-3.0, -0.45]], "stand": [0.0, 0.0], "dressing": "none"}
	view.play_zone = span
	RoomArea.keep(view, RoomArea.make(view))
	check(PeopleFloor.opened_here(view).is_empty() and PeopleFloor.measured(view) == null, "a bridge's hand-made zone stays the floor, no record beside it counts")
	check(is_equal_approx(RoomArea.of(view).play_scale, 0.4) and is_equal_approx(PlayZone.scale_in(span), 0.4), "at its own scale")
	view.play_zone = {}
	RoomArea.keep(view, ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side()))
	view.people_floor = opened(STRIP)
	view.remove_meta(PeopleFloor.META)
	check(PeopleFloor.measured(view) != null and not PeopleFloor.opened_here(view).is_empty(), "a room without a deck takes its open floor")
	var props := Node3D.new()
	props.name = "Props"
	view.add_child(props)
	var deck := Node3D.new()
	deck.name = "bridge"
	props.add_child(deck)
	check(DeckShape.deck_of(view) == deck, "a room with a bridge stands on its deck")
	check(PeopleFloor.measured(view) == null and PeopleFloor.opened_here(view).is_empty(), "and no open floor beside it counts, for the crowd or for the walks")
	view.play_zone = span.merged({"open": true})
	check(PeopleFloor.opened_here(view) == outline(span["zone"]), "a hand's zone may say that its floor is open")
	check(PeopleFloor.stand_in(view) == RoomArea.of(view).stand, "and keeps the hand's standing place")
	check(is_equal_approx(PeopleFloor.off_open(view, Vector3(0.0, 0.0, 1.45)), 1.0), "off it is off by the way back to it")
	view.queue_free()
	await process_frame
