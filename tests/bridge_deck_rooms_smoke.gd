# tier: map
extends "res://tests/bridge_deck_checks.gd"

const Stage = preload("res://tools/battle_line_capture.gd")
const SHORT_BEHIND: float = 1.0
const FIGHTS: Array[String] = ["3184", "11312", "118738"]
const FLOORS: Array[String] = ["8548", "111754", "116752", "14678", "5925", "17903"]
const ROOMS: Array[String] = ["3184", "2434", "11312", "117014", "3986", "118677", "118738", "21229", "37894"]
const BODY: float = 0.2
const ITEMS: Array[String] = ["a long sword", "a loaf of bread", "a coil of rope"]

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty() or not await boot(map_path):
		return
	var measured: int = 0
	for id: String in ROOMS:
		if not app.catalogue.room_table.has(id):
			check(false, "room %s is on the map" % id)
			continue
		measured += await survey(id)
	for id: String in FIGHTS:
		for stage: String in ["lines", "hit"]:
			await survey_fight(id, stage)
	for id: String in FLOORS:
		await survey_floor(id)
	check(measured >= ROOMS.size() * 2 * (Probe.CROWD.size() + PLAYERS.size() + 2), "Every figure was measured in every room: %d" % measured)
	print("bridge deck rooms smoke: %d placements in %d rooms %s" % [measured, ROOMS.size(), "FAILED" if failed else "OK"])
	end_test(1 if failed else 0)

func survey(id: String) -> int:
	if app.first_person:
		app.camera_controller.set_first_person(false)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	var crowd: Array[Dictionary] = []
	for k: int in range(Probe.CROWD.size()):
		crowd.append({"id": 41 + k, "name": Probe.CROWD[k], "type": "npc", "position": "standing"})
	for player: int in PLAYERS:
		crowd.append({"id": player, "name": "*Player%d*" % player, "type": "ally", "position": "standing"})
	crowd.append({"id": FOLLOWER, "name": "a trained horse", "type": "npc", "position": "standing"})
	app.link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
	RoomOccupantsParty.party_changed(app.occupants)
	app.objects_view.show_items(PackedStringArray(ITEMS))
	var count: int = 0
	for mode: String in ["behind", "eyes"]:
		app.camera_controller.set_first_person(mode == "eyes")
		await Probe.still(self, app)
		count += measure(id, mode)
	app.camera_controller.set_first_person(false)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	return count

func survey_fight(id: String, stage: String) -> void:
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	app.objects_view.show_items(PackedStringArray())
	app.link.feed([[Protocol.ROOM_CHARS_SET, Stage.crowd_of(stage)]])
	await Probe.still(self, app)
	var occupants: RoomOccupants = app.occupants
	measure(id, "a fight, %s" % stage, false)
	var where: String = "%s, 13 against 13, %s" % [id, stage]
	var rows: Dictionary[Vector2i, Vector2] = {}
	var people: Dictionary[int, Vector3] = {RoomChars.PLAYER: occupants.viewer}
	for who: int in occupants.views:
		people[who] = occupants.stand_point(who, occupants.mob_of(who))
	for who: int in people:
		var ahead: float = (people[who] - occupants.viewer).dot(occupants.field.axis)
		if who == RoomChars.PLAYER and occupants.line.is_hit(who) and occupants.field.front > 0.001:
			continue
		var row := Vector2i(occupants.line.camp_of(who), int(occupants.line.stands_first(who)))
		var span: Vector2 = rows.get(row, Vector2(INF, -INF))
		rows[row] = Vector2(minf(span.x, ahead), maxf(span.y, ahead))
	var free := Vector2(INF, -INF)
	for place: Vector3 in occupants.legal_places():
		var along: float = (place - occupants.viewer).dot(occupants.field.axis)
		free = Vector2(minf(free.x, along), maxf(free.y, along))
	print("bridge deck rooms smoke: %s: scale %.2f, size %.2f, spacing %.2f, free floor %s, rows %s" % [where, occupants.room_scale, occupants.crowd_scale, occupants.crowd_pitch, free, rows])
	check(occupants.obstacles == occupants.things, "%s: nothing lies there, nothing is kept free for it" % where)
	check(free.y - free.x > maxf(occupants.room_rect.size.x, occupants.room_rect.size.y) * 0.75, "%s: the fight has the deck's length, not the outdoor circle's: %s" % [where, free])
	var our_back: Vector2 = rows[Vector2i(RoomOccupantsLine.Camp.OURS, 0)]
	var our_front: Vector2 = rows[Vector2i(RoomOccupantsLine.Camp.OURS, 1)]
	var their_front: Vector2 = rows[Vector2i(RoomOccupantsLine.Camp.THEIRS, 1)]
	var their_back: Vector2 = rows[Vector2i(RoomOccupantsLine.Camp.THEIRS, 0)]
	check(our_back.y < our_front.x and our_front.y < their_front.x and their_front.y < their_back.x,
		"%s: each side keeps its half, whoever is hit in front: %s" % [where, rows])
	check(their_front.x > 0.0, "%s: nobody of the other side stands behind the player: %s" % [where, rows])
	check(not occupants.line.is_hit(RoomChars.PLAYER) or occupants.field.front < 0.001 or free.x > -SHORT_BEHIND,
		"%s: a player who is hit stands in front wherever his side has room behind him: %.2f, floor %s" % [where, occupants.field.front, free])
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])

func survey_floor(id: String) -> void:
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	app.link.feed([[Protocol.ROOM_CHARS_SET, Stage.crowd_of("third")]])
	await Probe.still(self, app)
	var occupants: RoomOccupants = app.occupants
	var view: MapRoomView = occupants.ground_view
	var area: ActiveArea = PeopleFloor.measured(view)
	check(view.id == id and area != null, "%s: the built room stands its people on the floor the bake measured" % id)
	if area != null:
		var points: Array[Vector3] = [occupants.viewer]
		for who: int in occupants.views:
			points.append(occupants.stand_point(who, occupants.mob_of(who)))
		var off: Array[Vector3] = points.filter(func(at: Vector3) -> bool: return not PeopleFloor.takes(view, view.to_local(at)))
		print("bridge deck rooms smoke: %s: measured floor, size %.2f, spacing %.2f, %d without a place" % [id, occupants.crowd_scale, occupants.crowd_pitch, occupants.overflow_count()])
		check(off.is_empty(), "%s: nobody stands off the measured floor: %s" % [id, off])
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])

func measure(id: String, mode: String, items: bool = true) -> int:
	var deck: Node3D = deck_of(id)
	if deck == null:
		check(false, "%s %s has a deck" % [id, app.catalogue.room_table.name_of(id)])
		return 0
	var rect: Rect2 = ObjectBridges.deck_rect(deck)
	var half := Vector2(rect.size.x, rect.size.y) * 0.5
	var middle: Vector2 = rect.get_center()
	check(half.y > 0.0 and half.y * 2.0 < 12.0, "%s: the deck is built narrower than 12: %.2f" % [id, half.y * 2.0])
	if id == "118677":
		check(deck is RoomObjectView and (deck as RoomObjectView).turn != 0, "%s turns a corner (an L)" % id)
	var to_deck: Transform3D = deck.global_transform.affine_inverse()
	var name: String = app.catalogue.room_table.name_of(id)
	var count: int = 0
	var worst: float = -INF
	var figures: Array[Array] = [["the player", app.actor]]
	for who: int in app.occupants.views:
		figures.append([str(app.occupants.mob_of(who).get("name", who)), app.occupants.views[who]])
	for entry: Array in figures:
		var figure: Node3D = entry[1]
		if figure == null or not figure.is_inside_tree() or not figure.is_visible_in_tree():
			check(false, "%s %s (%s): %s is drawn" % [id, name, mode, entry[0]])
			continue
		var local: Vector3 = to_deck * figure.global_position - Vector3(middle.x, 0.0, middle.y)
		var over: float = maxf(absf(local.x) - half.x, absf(local.z) - (half.y - BODY * app.occupants.crowd_scale))
		worst = maxf(worst, over)
		check(over <= 0.001, "%s %s (%s): %s stands on the deck (%.2f along, %.2f across of %.2f)" % [
			id, name, mode, entry[0], local.x, local.z, half.y])
		count += 1
	var pile: Node3D = app.objects_view.pile
	if pile.visible:
		var at: Vector3 = to_deck * pile.global_position - Vector3(middle.x, 0.0, middle.y)
		check(absf(at.x) <= half.x and absf(at.z) <= half.y - 0.3, "%s %s (%s): the items lie on the deck (%.2f across of %.2f)" % [
			id, name, mode, at.z, half.y])
	elif items:
		check(false, "%s %s (%s): the items are drawn" % [id, name, mode])
	print("bridge deck rooms smoke: %s %s (%s): %d on a deck %.1f wide, the nearest to its edge %.2f in" % [
		id, name, mode, count, half.y * 2.0, -worst])
	return count
