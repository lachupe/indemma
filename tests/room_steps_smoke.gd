# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const SeedMaps = preload("res://tests/seed_maps.gd")

const LANE: String = "5"
const EAST_OF_LANE: String = "7"
const BRINK: String = "14"
const PIT: String = "15"
const GUARD: int = 31
const HORSE: int = 32
const WAY_REACH: float = 3.0
const EDGES: Dictionary[Key, String] = {KEY_D: "east", KEY_S: "south"}
const ROOM_HALF: float = 8.0
const DECK: Rect2 = Rect2(-10.0, -1.0, 20.0, 2.0)

var failed: bool = false
var app: Node3D
var least_inside: bool = true
var held_keys: Array[Key] = []

func run() -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.link.attached = false
	app.link.driving = false
	app.persist_settings = false
	root.add_child(app)
	await settle()
	var held: Dictionary = await SmallWorld.made(world_text())
	check(not held.has("error"), "the world bakes: %s" % held.get("error", ""))
	if held.has("error"):
		end_test(1)
		return
	await BakedFixture.within(held["bake"], func() -> void:
		app.startup_watch.begin_load(held["map"], "")
		while app.loading:
			await app.get_tree().process_frame)
	await settle(5)
	var steps: RoomSteps = app.input_controller.steps
	check(not steps.on, "off as shipped")
	await stand(LANE)
	await hold(KEY_D, 2)
	await let_go(KEY_D)
	await await_until(func() -> bool: return app.body_view.body_room != LANE, 2.0, "off, Shift and D take a step")
	check(app.body_view.body_room == EAST_OF_LANE and not steps.about, "off, Shift and a letter take the step they always took")
	steps.set_on(true)
	await stays_in(steps)
	await letting_go_leaves_nowhere(steps)
	await cut_off_goes_nowhere(steps)
	await never_over_the_brink(steps)
	await others_keep_their_place(steps)
	await a_deck_holds_its_walker()
	await a_tower_top_is_walked_to_its_edge()
	await out_of_what_one_stands_in()
	await the_mount_walks(steps)
	await only_from_a_known_place(steps)
	await whatever_the_letters_are_bound_to(steps)
	await a_refusal_says_why(steps)
	only_those_spoken_with()
	steps.set_on(false)
	var remaining: Array[Key] = held_keys.duplicate()
	for code: Key in remaining:
		press(code, false, false)
	await settle(2)
	for code: Key in remaining:
		check(not Input.is_key_pressed(code), "released simulated key %s" % OS.get_keycode_string(code))
	print("Room steps smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

static func world_text() -> String:
	return SeedMaps.join([SmallWorld.rooms_text(),
		SeedMaps.room(BRINK, "4200000014", "A Brink", Vector3i(1, -5, 0), "FIELD", {"east": PIT}),
		SeedMaps.room(PIT, "4200000015", "A Pit", Vector3i(2, -5, 0), "FIELD", {}, [["loadflag", "DEATHTRAP"]])])

func stays_in(steps: RoomSteps) -> void:
	await stand(LANE)
	var from: Vector3 = app.actor.position
	await hold(KEY_W, 1)
	await walked_from(from)
	check(steps.about and app.actor.strolling, "Shift and W step about")
	check(RoomOccupants.flat_distance(app.actor.position, from) > 0.2, "the figure moves: %s from %s" % [app.actor.position, from])
	await let_go(KEY_W)
	check(not steps.about and not app.actor.strolling and not app.actor.moving(), "letting go ends it")
	for code: Key in [KEY_W, KEY_A, KEY_S, KEY_D]:
		await stand(LANE)
		await hold(code, 1)
		for frame: int in range(150):
			await process_frame
			var view: MapRoomView = app.window.view_of(LANE)
			var local: Vector3 = view.to_local(app.actor.global_position)
			least_inside = least_inside and steps.on_floor(view, app.actor.global_position) \
				and absf(local.x) < ROOM_HALF and absf(local.z) < ROOM_HALF
		check(app.body_view.body_room == LANE, "held against the side, %s stays in the room" % OS.get_keycode_string(code))
		app.input_controller.cancel_holds()
		await settle(2)
	check(least_inside, "the figure never leaves the room's floor")

func letting_go_leaves_nowhere(steps: RoomSteps) -> void:
	for code: Key in EDGES:
		var way: String = EDGES[code]
		check(not app.catalogue.known_targets(LANE, way).is_empty(), "the lane has a way %s" % way)
		await walk_up_to(code, way)
		check(steps.about, "still walking about at the %s side" % way)
		var there: Vector3 = app.actor.global_position
		if code == KEY_S:
			press(KEY_S, false, true)
			await settle(3)
		await let_go(code)
		await create_timer(0.5).timeout
		check(app.body_view.body_room == LANE, "letting go at the way %s stays: in %s" % [way, app.body_view.body_room])
		check(not steps.about and RoomOccupants.flat_distance(app.actor.global_position, there) < 0.5, "and the figure stands where it walked to")

func walk_up_to(code: Key, way: String) -> void:
	await stand(EAST_OF_LANE)
	await stand(LANE)
	await hold(code, 1)
	await reach(way)

func reach(way: String) -> void:
	var out: Vector3 = app.walker.doors_of(LANE)[way]
	await await_until(func() -> bool: return RoomOccupants.flat_distance(app.actor.global_position, out) < WAY_REACH, 6.0, "walks up to the way %s" % way)
	var off: float = RoomOccupants.flat_distance(app.actor.global_position, out)
	check(off < WAY_REACH, "stands at the way %s: %.2f from it" % [way, off])

func cut_off_goes_nowhere(steps: RoomSteps) -> void:
	await walk_up_to(KEY_D, "east")
	app.input_controller.cancel_holds()
	await settle(4)
	check(not steps.about and app.body_view.body_room == LANE, "the window losing the keyboard walks nobody out")

func never_over_the_brink(steps: RoomSteps) -> void:
	check(BakedRooms.deathtrap(app.catalogue, PIT), "the pit is a deathtrap")
	check(not app.catalogue.known_targets(BRINK, "east").is_empty(), "the brink has a way over it")
	await stand(BRINK)
	var brink: Vector3 = app.walker.doors_of(BRINK)["east"]
	var from: float = RoomOccupants.flat_distance(app.actor.global_position, brink)
	await hold(KEY_D, 1)
	await settle(150)
	var left: float = RoomOccupants.flat_distance(app.actor.global_position, brink)
	check(steps.about and left < from - 1.0 and left < WAY_REACH, "it walked up to the brink: %.2f from it, %.2f at first" % [left, from])
	await let_go(KEY_D)
	await settle(4)
	await create_timer(0.5).timeout
	check(app.body_view.body_room == BRINK, "letting go at the brink stays: in %s" % app.body_view.body_room)

func others_keep_their_place(steps: RoomSteps) -> void:
	await stand(LANE)
	app.link.feed([["Room.Chars.Set", [{"id": GUARD, "name": "a guard", "type": "npc"}]]])
	await settle(60)
	var guard: EntityView = app.occupants.views.get(GUARD)
	check(guard != null, "the guard stands there")
	if guard == null:
		return
	var at: Vector3 = guard.position
	var faced: float = guard.rotation.y
	await hold(KEY_A, 60)
	check(guard.position.is_equal_approx(at) and is_equal_approx(guard.rotation.y, faced), "the guard neither moves nor turns while one walks about")
	app.input_controller.cancel_holds()
	await settle(2)
	steps.heard("a guard")
	await create_timer(1.0).timeout
	var towards: Vector3 = app.actor.position - guard.position
	check(absf(angle_difference(guard.rotation.y, atan2(towards.x, towards.z))) < 0.1, "spoken with, the guard turns to where one stands")

func a_deck_holds_its_walker() -> void:
	await stand(BRINK)
	var view: MapRoomView = app.window.view_of(BRINK)
	var props := view.get_node_or_null("Props") as Node3D
	var made: Node3D = null
	if props == null:
		props = Node3D.new()
		props.name = "Props"
		view.add_child(props)
		made = props
	var deck := Node3D.new()
	deck.name = "bridge"
	deck.set_meta(ObjectBridges.RECT_META, DECK)
	props.add_child(deck)
	var farthest: float = 0.0
	var along: float = app.actor.global_position.x
	for code: Key in [KEY_W, KEY_S, KEY_A]:
		await hold(code, 1)
		for frame: int in range(90):
			await process_frame
			farthest = maxf(farthest, absf(view.to_local(app.actor.global_position).z))
		app.input_controller.cancel_holds()
		await settle(2)
	check(farthest < 1.0, "a narrow deck is not walked off: %.2f from its middle" % farthest)
	check(along - app.actor.global_position.x > 1.0, "along the deck one walks: %.2f" % (along - app.actor.global_position.x))
	deck.free()
	if made != null:
		made.free()

func a_tower_top_is_walked_to_its_edge() -> void:
	await stand(BRINK)
	var view: MapRoomView = app.window.view_of(BRINK)
	var before: Dictionary = view.anchors
	check(not RoomSteps.in_room(view, Vector3(-6.5, 0.0, -6.5)), "on open ground one keeps to the middle")
	view.on_building = true
	check(RoomSteps.in_room(view, Vector3(-6.5, 0.0, -6.5)), "a built floor is walked to its corner")
	check(not RoomSteps.in_room(view, Vector3(-ROOM_HALF, 0.0, 0.0)), "and not past its edge")
	view.anchors = before.merged({"exit:down": {"way": "trapdoor", "at": [-4.0, 4.0]}}, true)
	var opening: Rect2 = RoomExits.stair_hole(view)
	check(opening.has_area(), "the tower top has a stair hole")
	check(not RoomSteps.in_room(view, Vector3(opening.get_center().x, 0.0, opening.get_center().y)), "nor over its stair hole")
	view.anchors = before
	view.roof_walk = RoofWalk.read({"form": RoofWalk.CAP}, 1)
	check(not RoomSteps.in_room(view, Vector3(-6.5, 0.0, -6.5)), "a round roof has no corner to stand on")
	check(RoomSteps.in_room(view, Vector3(-6.5, 0.0, 0.0)), "and is walked to its rim")
	view.roof_walk = RoofWalk.read({"form": RoofWalk.AIR}, 1)
	check(not RoomSteps.in_room(view, Vector3(-6.5, 0.0, 0.0)), "a room with no roof of its own keeps to the middle")
	view.roof_walk = null
	await hold(KEY_W, 1)
	await walked_out(view)
	var reached: Vector3 = view.to_local(app.actor.global_position)
	check(absf(reached.z) > ActiveArea.RADIUS + 1.0, "held forward, one comes near the edge: %.2f" % reached.z)
	check(absf(reached.z) <= StandClear.IN_ROOM, "and stops at it: %.2f" % reached.z)
	app.input_controller.cancel_holds()
	await stand(LANE)
	await stand(BRINK)
	view = app.window.view_of(BRINK)
	view.on_building = true
	var start: float = view.to_local(app.actor.global_position).z
	check(absf(start) < ActiveArea.RADIUS, "the second walk starts from the middle: %.2f" % start)
	var parapet := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(Grid.SIZE, 1.2, 0.5)
	parapet.mesh = shape
	view.add_child(parapet)
	parapet.position = Vector3(0.0, view.to_local(app.actor.global_position).y + 0.6, signf(reached.z) * 6.0)
	view.remove_meta(StandClear.META)
	await hold(KEY_W, 1)
	await walked_out(view)
	var stopped: Vector3 = view.to_local(app.actor.global_position)
	check(absf(stopped.z) > ActiveArea.RADIUS and absf(stopped.z) < 6.0 - 0.25, "a parapet is walked up to, not through: %.2f" % stopped.z)
	app.input_controller.cancel_holds()
	parapet.free()
	view.remove_meta(StandClear.META)
	view.on_building = false
	await settle(2)

func out_of_what_one_stands_in() -> void:
	await stand(LANE)
	var view: MapRoomView = app.window.view_of(LANE)
	var from: Vector3 = app.actor.global_position
	var bush := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = Vector3(4.0, 1.4, 4.0)
	bush.mesh = shape
	view.add_child(bush)
	bush.global_position = from + Vector3.UP * 0.7
	var next := bush.duplicate() as MeshInstance3D
	view.add_child(next)
	next.global_position = bush.global_position + Vector3.RIGHT * 3.0
	view.remove_meta(StandClear.META)
	check(not StandClear.is_free(StandClear.solids(view), from), "one stands in a bush")
	await hold(KEY_D, 40)
	check(RoomOccupants.flat_distance(app.actor.global_position, from) > 0.5, "and walks out of it through the next")
	next.global_position = app.actor.global_position + Vector3.RIGHT * 6.0
	bush.global_position = app.actor.global_position + Vector3.LEFT * 6.0
	view.remove_meta(StandClear.META)
	var from_there: Vector3 = app.actor.global_position
	var through: bool = false
	for frame: int in range(150):
		await process_frame
		through = through or not StandClear.is_free(StandClear.solids(view), app.actor.global_position)
	check(not through and RoomOccupants.flat_distance(from_there, app.actor.global_position) > 3.0, "once out, the next one is not walked through")
	app.input_controller.cancel_holds()
	await let_go(KEY_D)
	await settle(2)
	bush.free()
	next.free()
	view.remove_meta(StandClear.META)

func the_mount_walks(steps: RoomSteps) -> void:
	await stand(LANE)
	app.room_chars.apply_set([{"id": HORSE, "name": "a trained horse", "type": "npc", "position": "standing", "riding": "you"}])
	await await_until(func() -> bool: return app.actor.saddle.mount != null, 5.0, "the player sits a horse")
	await settle(5)
	var horse: EntityView = app.actor.saddle.mount
	if horse == null:
		return
	var from: Vector3 = horse.global_position
	await hold(KEY_W, 1)
	check(await await_frames_until(func() -> bool: return horse.strolling and RoomOccupants.flat_distance(horse.global_position, from) > 0.2, 2.0), "the horse walks")
	check(steps.feet().is_equal_approx(horse.global_position), "the place is the horse's")
	press(KEY_W, false, true)
	await settle(3)
	check(steps.about and not horse.moving() and horse.gait().is_empty(), "the key up, Shift down: the horse stands")
	press(KEY_W, true, true)
	await settle(3)
	await let_go(KEY_W)
	check(not steps.about and not horse.moving() and horse.gait().is_empty(), "letting go, the horse stands")
	await hold(KEY_W, 3)
	app.room_chars.apply_set([])
	await settle(3)
	check(not steps.about and not app.actor.moving(), "the horse gone, the walk ends")
	app.input_controller.cancel_holds()
	await settle(2)

func only_from_a_known_place(steps: RoomSteps) -> void:
	await stand(LANE)
	app.link.attached = true
	app.link.driving = true
	app.contexts.session.set_mume_upstream("connected")
	app.navigator.moves.directions.clear()
	app.body_view.place_synced(MapMatch.CONFIRMED)
	check(not app.navigator.free_travel(), "in the live game")
	app.link.sent.clear()
	await hold(KEY_D, 1)
	check(steps.about, "placed by the game, one walks about")
	await reach("east")
	await let_go(KEY_D)
	await create_timer(0.5).timeout
	check(app.link.sent.is_empty() and app.body_view.body_room == LANE, "letting go at the east way sends the game nothing: %s" % [app.link.sent])
	app.navigator.moves.sent("north", Time.get_ticks_msec())
	await hold(KEY_D, 1)
	check(not steps.about and app.link.sent.is_empty(), "nor does a walk start, nor a step go out: %s" % [app.link.sent])
	app.input_controller.cancel_holds()
	app.navigator.moves.directions.clear()
	app.body_view.confirm_body(false)
	app.link.sent.clear()
	await hold(KEY_D, 1)
	check(not steps.about and app.link.sent.is_empty(), "a body the game has not placed walks nowhere, and no step goes out: %s" % [app.link.sent])
	app.input_controller.cancel_holds()
	await settle(2)
	app.contexts.session.set_mume_upstream("")
	app.link.attached = false
	app.link.driving = false
	app.navigator.moves.directions.clear()

func whatever_the_letters_are_bound_to(steps: RoomSteps) -> void:
	var bindings: InputBindings = app.hud.bindings
	bindings.lay([InputProfile.parsed("#bind Shift+W=say hail\n#bind W=north\n")])
	var key := InputEventKey.new()
	key.keycode = KEY_W
	key.physical_keycode = KEY_W
	key.shift_pressed = true
	check(bindings.command_for(InputBindings.PLAY, key) == "say hail", "the player's own binding is laid: %s" % bindings.command_for(InputBindings.PLAY, key))
	await stand(LANE)
	var from: Vector3 = app.actor.position
	await hold(KEY_W, 1)
	await walked_from(from)
	check(steps.about and RoomOccupants.flat_distance(app.actor.position, from) > 0.2, "Shift and W walk whatever they are bound to")
	await let_go(KEY_W)
	steps.set_on(false)
	check(not steps.takes(key, ""), "switched off, the player's own binding is left alone")
	steps.set_on(true)
	bindings.lay([])

func a_refusal_says_why(steps: RoomSteps) -> void:
	await stand(LANE)
	check(steps.why_not().is_empty(), "standing in a known room nothing is refused: %s" % steps.why_not())
	app.actor.set_engaged(true)
	check(steps.why_not().contains("fight"), "a fight is named: %s" % steps.why_not())
	app.hud.info.set_notices_shown(false)
	await hold(KEY_W, 2)
	check(not steps.about, "and no walk starts")
	check(app.hud.info.notice.visible and app.hud.info.notice.text.contains("fight"), "the reason shows though arrival notices are off")
	app.hud.info.set_notices_shown(true)
	app.input_controller.cancel_holds()
	app.actor.set_engaged(false)

func only_those_spoken_with() -> void:
	check(RoomSteps.spoken_with({"tag": "say", "text": "Beren says 'Hail.'"}) == "Beren", "one who speaks to the room")
	check(RoomSteps.spoken_with({"tag": "say", "text": "A guard says 'Halt.'"}) == "A guard", "a mob who speaks to the room")
	check(RoomSteps.spoken_with({"tag": "say", "text": "You say 'Hail.'"}).is_empty(), "not oneself")
	check(RoomSteps.spoken_with({"tag": "tell", "text": "You tell Beren 'Hail.'"}) == "Beren", "one you tell something")
	check(RoomSteps.spoken_with({"tag": "say", "text": "Beren says to Luthien 'Hail.'"}).is_empty(), "not one who speaks to another")
	check(RoomSteps.spoken_with({"tag": "yell", "text": "Beren yells 'Hail.'"}).is_empty(), "nor one who yells")

func stand(room: String) -> void:
	app.navigator.confirm_room(room, true)
	await settle(4)
	app.camera_controller.focus_room()
	app.rig.yaw = 0.0
	app.rig.update_camera()
	app.console.input.release_focus()
	await settle(3)

func walked_out(view: MapRoomView) -> void:
	var walk: Dictionary = {"from": app.actor.global_position, "at": app.actor.global_position, "since": Time.get_ticks_msec()}
	await await_until(func() -> bool:
		var at: Vector3 = app.actor.global_position
		if at.distance_to(walk["at"]) > 0.01:
			walk["at"] = at
			walk["since"] = Time.get_ticks_msec()
		return at.distance_to(walk["from"]) > 1.0 * view.scale.x and Time.get_ticks_msec() - int(walk["since"]) > 500, 30.0, "the walk to the edge")

func hold(code: Key, frames: int) -> void:
	press(KEY_SHIFT, true, false)
	press(code, true, true)
	await settle(frames)

func walked_from(from: Vector3) -> void:
	await await_until(func() -> bool: return RoomOccupants.flat_distance(app.actor.position, from) > 0.2, 3.0, "the figure walks off")

func let_go(code: Key) -> void:
	press(KEY_SHIFT, false, false)
	press(code, false, false)
	await settle(3)

func press(code: Key, down: bool, shift: bool) -> void:
	if down:
		if code not in held_keys:
			held_keys.append(code)
	else:
		held_keys.erase(code)
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	event.shift_pressed = shift
	Input.parse_input_event(event)
