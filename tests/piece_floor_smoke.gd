# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")
const Stage = preload("res://tools/lib/piece_floor_stage.gd")

const PLAYERS: Array[int] = [61, 62]
const FOLLOWER: int = 63
const RIDER: int = 64
const MOUNT: int = 65
const OWN_MOUNT: int = 66
const FOES: Array[String] = ["a large troll", "an orc", "an orc", "a goblin", "a dark orc", "an uruk", "a warg"]
const ITEMS: Array[String] = ["a long sword", "a loaf of bread", "a coil of rope"]
const OFF_STONE: float = 0.22
const FEET: float = 0.18
const WALK_OFF: float = 0.3

var failed: bool = false
var app: MapExplorer
var stone: Stage.Stone

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var rooms: Array[String] = Stage.stage(app.catalogue)
	check(not rooms.is_empty(), "A room stands on a piece: %s" % [rooms])
	app.occupants.party = func() -> Dictionary: return {"players": PLAYERS, "followers": [FOLLOWER]}
	for id: String in rooms:
		var way: String = PieceFloor.strip_of(app.catalogue, id).way
		var far: String = BakedRooms.exit_word(app.catalogue, id, way, "far_end")
		await check_own(id, way)
		await check_hung(far, BakedRooms.opposite(way), id)
		await check_player_walk(far, id, BakedRooms.opposite(way))
	print("piece floor smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func enter(id: String) -> MapRoomView:
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	app.navigator.request_room(id, true)
	await Probe.settle(self, app)
	return app.window.view_of(id)

func check_own(id: String, way: String) -> void:
	var view: MapRoomView = await enter(id)
	var strip: PieceFloor.Strip = PieceFloor.own_of(view)
	check(strip != null, "%s: its view stands on its piece" % id)
	if strip == null:
		return
	var floors: Array[Node] = view.find_children(RoomAttach.GROUND_NODE + "*", "MeshInstance3D", true, false)
	check(floors.size() == 1, "%s: the piece is its one floor, no plate drawn: %s" % [id, floors])
	if floors.is_empty():
		return
	stone = Stage.Stone.of(floors[0] as MeshInstance3D)
	check(view.find_children("Ascent", "", true, false).is_empty() and view.find_children("Descent", "", true, false).is_empty(),
		"%s: no second stair beside the piece" % id)
	check(view.get_node_or_null("Props") == null or view.get_node("Props").get_child_count() == 0, "%s: nothing stands on the piece" % id)
	check_line(id, view, strip)
	await check_crowd(id, view, strip)
	await check_fight(id, view, strip)
	await check_fallen(id, view, strip)
	await check_patrol(id, view, way, 4.0, "a large troll")
	await check_patrol(id, view, way, 4.0, "an orc", true)
	await check_lost(id, view, strip)

func check_line(id: String, view: MapRoomView, strip: PieceFloor.Strip) -> void:
	var worst: float = 0.0
	var holes: int = 0
	for n: int in range(120):
		var s: float = lerpf(0.4, strip.stand_to - 0.05, n / 119.0)
		for across: float in [-0.7, -0.35, 0.0, 0.35, 0.7]:
			var at: Vector3 = strip.at(s, across)
			var top: float = stone.under(view.to_global(at + Vector3.UP * 0.5))
			if is_nan(top):
				holes += 1
			else:
				worst = maxf(worst, absf(view.to_local(Vector3(0.0, top, 0.0)).y - strip.tread(s)))
	check(holes == 0, "%s: sound stone under every point bodies stand or walk on: %d holes" % [id, holes])
	check(worst < 0.3, "%s: the stated treads are the drawn ones, at most a tread's edge apart: %.2f" % [id, worst])

func off_stone(figure: Node3D) -> float:
	var worst: float = 0.0
	for off: Vector3 in [Vector3.ZERO, Vector3(FEET, 0, 0), Vector3(-FEET, 0, 0), Vector3(0, 0, FEET), Vector3(0, 0, -FEET)]:
		var top: float = stone.under(figure.global_position + off + Vector3.UP * 0.5)
		if is_nan(top):
			return INF
		if off == Vector3.ZERO:
			worst = absf(figure.global_position.y - top)
	return worst

func standing() -> Array[Array]:
	var figures: Array[Array] = [["the player", app.actor]]
	for who: int in app.occupants.views:
		var figure: EntityView = app.occupants.views[who]
		figures.append([str(app.occupants.mob_of(who).get("name", who)), figure.saddle.mount if figure.saddle.mount != null else figure])
	return figures

func check_standing(id: String, view: MapRoomView, strip: PieceFloor.Strip, what: String) -> void:
	var spots: Array[String] = []
	var bodies: Array[Vector3] = []
	var on_treads: int = 0
	for entry: Array in standing():
		var figure: Node3D = entry[1]
		if app.actor.saddle.mount != null and figure == app.actor:
			figure = app.actor.saddle.mount
		var local: Vector3 = view.to_local(figure.global_position)
		var on: Vector3 = strip.project(local)
		var off: float = off_stone(figure)
		check(off <= OFF_STONE, "%s (%s): %s stands on stone: %.2f off, %.1f along, %.2f across" % [id, what, entry[0], off, on.x, on.y])
		check(on.x >= strip.stand_from - 0.01 and on.x <= strip.stand_to + 0.01, "%s (%s): %s stands on the sound treads: %.1f along" % [id, what, entry[0], on.x])
		on_treads += int(on.x < strip.foot)
		spots.append("%s %.1f/%.2f" % [entry[0], on.x, on.y])
		if not bodies.any(func(other: Vector3) -> bool: return other.distance_to(local) < 0.01):
			bodies.append(local)
	var nearest: float = INF
	for a: int in range(bodies.size()):
		for b: int in range(a):
			nearest = minf(nearest, bodies[a].distance_to(bodies[b]))
	check(nearest > 0.35, "%s (%s): no two bodies share a place: %.2f" % [id, what, nearest])
	print("piece floor smoke: %s %s: %d bodies, %d on the flight, nearest two %.2f apart, player's scale %.2f: %s" % [
		id, what, bodies.size(), on_treads, nearest, app.occupants.crowd_pitch, ", ".join(spots)])

func check_crowd(id: String, view: MapRoomView, strip: PieceFloor.Strip) -> void:
	var crowd: Array = []
	for k: int in range(FOES.size()):
		crowd.append({"id": 41 + k, "name": FOES[k], "type": "npc", "position": "standing"})
	for player: int in PLAYERS:
		crowd.append({"id": player, "name": "*Player%d*" % player, "type": "ally", "position": "standing"})
	crowd.append({"id": FOLLOWER, "name": "a trained horse", "type": "npc", "position": "standing"})
	crowd.append({"id": MOUNT, "name": "a warhorse", "type": "npc", "position": "standing"})
	crowd.append({"id": RIDER, "name": "*Rider*", "type": "player", "position": "riding", "riding": MOUNT})
	app.link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
	RoomOccupantsParty.party_changed(app.occupants)
	app.objects_view.show_items(PackedStringArray(ITEMS))
	for mode: String in ["behind", "eyes"]:
		app.camera_controller.set_first_person(mode == "eyes")
		await Probe.still(self, app)
		check_standing(id, view, strip, "a crowd, " + mode)
	app.camera_controller.set_first_person(false)
	var pile: Node3D = app.objects_view.pile
	check(pile.visible and off_stone(pile) <= OFF_STONE, "%s: the items lie on stone: %.2f off" % [id, off_stone(pile)])
	app.objects_view.show_items(PackedStringArray())

func check_fight(id: String, view: MapRoomView, strip: PieceFloor.Strip) -> void:
	var crowd: Array = []
	for k: int in range(FOES.size()):
		crowd.append({"id": 41 + k, "name": FOES[k], "type": "npc", "position": "fighting", "fighting": "you" if k < 5 else PLAYERS[k - 5]})
	for k: int in range(PLAYERS.size()):
		crowd.append({"id": PLAYERS[k], "name": "*Player%d*" % PLAYERS[k], "type": "ally", "position": "fighting", "fighting": 41 + k})
	crowd.append({"id": OWN_MOUNT, "name": "a trained horse", "type": "npc", "position": "standing", "riding": "you"})
	app.link.feed([[Protocol.ROOM_CHARS_SET, crowd]])
	await watch_walks(id, view, "forming up")
	check(app.actor.saddle.mount != null, "%s: the player fights from the saddle" % id)
	check_standing(id, view, strip, "a fight of %d" % crowd.size())

func check_fallen(id: String, view: MapRoomView, strip: PieceFloor.Strip) -> void:
	for who: int in [42, 44]:
		app.occupants.mark_dead(who)
		app.link.feed([[Protocol.ROOM_CHARS_REMOVE, who]])
	await watch_walks(id, view, "after two fell")
	check(app.occupants.still_lying().size() == 2, "%s: two lie where they fell: %d" % [id, app.occupants.still_lying().size()])
	for fallen: EntityView in app.occupants.still_lying():
		var on: Vector3 = strip.project(view.to_local(fallen.global_position))
		check(off_stone(fallen) <= OFF_STONE and on.x <= strip.stand_to, "%s: the fallen lies on stone: %.2f off, %.1f along" % [id, off_stone(fallen), on.x])
	check_standing(id, view, strip, "the rest after two fell")

func watch_walks(id: String, view: MapRoomView, what: String) -> void:
	var worst: float = 0.0
	var who: String = ""
	var frames: int = 0
	var quiet: int = 0
	var started: int = Time.get_ticks_msec()
	while quiet < 12 and Time.get_ticks_msec() - started < 8000:
		await process_frame
		var moving: bool = false
		for other: int in app.occupants.views:
			var figure: EntityView = app.occupants.views[other]
			if not figure.moving():
				continue
			moving = true
			frames += 1
			var off: float = height_off(figure.global_position)
			if off > worst:
				worst = off
				who = "%s at %s" % [app.occupants.mob_of(other).get("name", ""), view.to_local(figure.global_position)]
		quiet = 0 if moving else quiet + 1
	check(worst <= WALK_OFF, "%s (%s): walking feet keep to the stone, %.2f off at the worst of %d (%s)" % [id, what, worst, frames, who])

func height_off(at: Vector3) -> float:
	var top: float = stone.under(at + Vector3.UP * 0.6)
	return absf(at.y - top) if not is_nan(top) else INF

func check_patrol(id: String, view: MapRoomView, way: String, rise: float, name: String, flees: bool = false) -> void:
	app.link.feed([[Protocol.ROOM_CHARS_SET, []]])
	await Probe.still(self, app)
	var named: String = RoomOccupants.match_name(name)
	RoomOccupantsHints.hint_seen(app.occupants, "in", named, way)
	app.link.feed([[Protocol.ROOM_CHARS_ADD, {"id": 90, "name": name, "type": "npc", "position": "standing"}]])
	await await_until(func() -> bool: return app.occupants.views.has(90) and (app.occupants.views[90] as EntityView).moving(), 10.0, "%s: %s comes in by %s" % [id, name, way])
	var figure: EntityView = app.occupants.views.get(90)
	if figure == null:
		return
	await follow(id, view, figure, "%s in by %s" % [name, way], rise, true)
	check(figure.visible and off_stone(figure) <= OFF_STONE, "%s: %s has come to a stand on stone" % [id, name])
	if flees:
		RoomOccupantsHints.flee_seen(app.occupants, {"actor": name, "phase": "escaped"})
	RoomOccupantsHints.hint_seen(app.occupants, "out", named, way)
	app.link.feed([[Protocol.ROOM_CHARS_REMOVE, 90]])
	await follow(id, view, figure, "%s %s by %s" % [name, "flees" if flees else "out", way], rise, false)

func follow(id: String, view: MapRoomView, figure: EntityView, what: String, rise: float, inward: bool) -> void:
	var low: float = INF
	var high: float = -INF
	var worst: float = 0.0
	var where := Vector3.ZERO
	var frames: int = 0
	var turned: float = 0.0
	var before := Vector3.INF
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 12000 and is_instance_valid(figure) and not figure.is_queued_for_deletion() and (figure.moving() or frames == 0):
		var at: Vector3 = view.to_local(figure.global_position)
		var off: float = height_off(figure.global_position)
		if off > worst:
			worst = off
			where = at
		low = minf(low, at.y)
		high = maxf(high, at.y)
		if before.is_finite() and Vector2(at.x - before.x, at.z - before.z).length() > 0.02 and frames > 12:
			turned = maxf(turned, absf(angle_difference(figure.global_rotation.y, atan2(at.x - before.x, at.z - before.z))))
		before = at
		frames += 1
		await process_frame
	check(frames > 8 and high - low >= rise * 0.8, "%s: %s walks the flight: %.2f to %.2f in %d frames" % [id, what, low, high, frames])
	check(worst <= WALK_OFF, "%s: %s keeps to the stone: %.2f off at %s" % [id, what, worst, where])
	check(turned < 0.9, "%s: %s looks where it goes: %.2f" % [id, what, turned])
	print("piece floor smoke: %s: %s: %.2f..%.2f in %d frames, %.2f off, %.2f s, %s" % [id, what, low, high, frames, worst, (Time.get_ticks_msec() - began) / 1000.0, "in" if inward else "out"])

func check_lost(id: String, view: MapRoomView, strip: PieceFloor.Strip) -> void:
	app.link.feed([[Protocol.ROOM_CHARS_ADD, {"id": 91, "name": "a goblin", "type": "npc", "position": "standing"}]])
	await Probe.still(self, app)
	check_standing(id, view, strip, "one of whom no line says whence it came")
	var figure: EntityView = app.occupants.views[91]
	app.link.feed([[Protocol.ROOM_CHARS_REMOVE, 91]])
	var worst: float = 0.0
	while is_instance_valid(figure) and not figure.is_queued_for_deletion():
		worst = maxf(worst, height_off(figure.global_position))
		await process_frame
	check(worst <= WALK_OFF, "%s: one that goes with no word of where leaves the stone nowhere: %.2f" % [id, worst])

func check_hung(id: String, way: String, below: String) -> void:
	var view: MapRoomView = await enter(id)
	var hung: Node = view.find_child(PieceFloorView.HUNG, true, false)
	check(hung != null, "%s: the way %s is the piece %s stands on" % [id, way, below])
	if hung == null:
		return
	stone = Stage.Stone.of(hung as MeshInstance3D)
	check(view.find_children("Descent", "", true, false).is_empty(), "%s: no closed well over it" % id)
	var plate := view.get_node_or_null("Ground/" + RoomAttach.GROUND_NODE) as Node3D
	check(plate == null or not plate.visible, "%s: no plate under the bridge hides it" % id)
	var top: Vector3 = PieceFloor.toward(view.floor_strips, way).top()
	check(absf(stone.under(view.to_global(top + Vector3.UP * 0.5)) - view.global_position.y) < 0.1, "%s: its top is level with the deck" % id)
	stone.deck = view.global_position.y
	await check_patrol(id, view, way, 2.0, "a large troll")

func check_player_walk(from: String, to: String, way: String) -> void:
	await enter(from)
	app.navigator.request_room(to, false, way)
	var view: MapRoomView = null
	var low: float = INF
	var high: float = -INF
	var worst: float = 0.0
	var frames: int = 0
	var began: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < 6000 and (frames < 5 or app.actor.moving()):
		await process_frame
		view = app.window.view_of(to)
		if view == null or not app.actor.moving():
			continue
		if frames == 0:
			var drawn: Array[Node] = view.find_children(RoomAttach.GROUND_NODE + "*", "MeshInstance3D", true, false)
			if drawn.is_empty():
				continue
			stone = Stage.Stone.of(drawn[0] as MeshInstance3D)
		frames += 1
		var at: Vector3 = view.to_local(app.actor.global_position)
		low = minf(low, at.y)
		high = maxf(high, at.y)
		worst = maxf(worst, height_off(app.actor.global_position))
	check(frames >= 5 and high - low > 3.0 and worst <= WALK_OFF, "%s to %s: the player walks down the flight: %.2f to %.2f in %d frames, %.2f off" % [from, to, high, low, frames, worst])
	await Probe.still(self, app)
	if view != null:
		check(off_stone(app.actor) <= OFF_STONE, "%s: the player has come to stand on stone: %.2f" % [to, off_stone(app.actor)])
