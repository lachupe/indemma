# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const ContainerView = preload("res://src/runtime/features/container_view.gd")

const ORC: int = 41
const HIGH: String = "high view"
const THIRD: String = "third person"
const FIRST: String = "first person"
const SERVER: int = 4200000001

var app: Node3D
var link := OfflineLink.new()
var failed: bool = false
var containers: ContainerView

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(3)
	if not await SmallWorld.load_into(self, app):
		return
	await stand()
	if not OS.get_environment("SNAP_DIR").is_empty():
		await extras()
		end_test(0)
		return
	if place("plant") != Vector3.INF and place("door") != Vector3.INF:
		await compare()
		await doors_and_the_enemy()
	print("click views smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func double_at(at: Vector2) -> void:
	for twice: bool in [false, true]:
		for pressed: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = root.get_final_transform() * at
			event.global_position = event.position
			event.button_index = MOUSE_BUTTON_LEFT
			event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
			event.pressed = pressed
			event.double_click = twice and pressed
			Input.parse_input_event(event)
			await settle(1)
	await settle(4)

func log_line(words: String) -> void:
	link.package_received.emit("MMapper.Log.Line", {"about": "other", "plain": words, "text": words, "priority": 4.0, "route": "log", "rule": "comm.say", "count": 1, "time": 1767100000})

func extras() -> void:
	await create_timer(5.0).timeout
	app.hud.set_view_mode("log", false)
	log_line("Kili says 'before the walk'")
	for lap: int in 3:
		for how: String in [MapMatch.TRACKED, MapMatch.CONFIRMED]:
			app.session_controller.on_remote_position({"sync": {"how": how, "room": "1", "count": 1}, "serverId": SERVER})
			await settle(3)
		log_line("Kili says 'step %d'" % (lap + 1))
	await settle(10)
	await snap("MAPEDIT.1770-log-with-lines-after-six-position-changes")
	await look_from(FIRST)
	await clear_up()
	app.occupants.process_mode = Node.PROCESS_MODE_DISABLED
	var orc: Node3D = app.occupants.view_of(ORC)
	var eye: Vector3 = root.get_camera_3d().global_position
	var found: bool = false
	for turn: int in 16:
		var way := Vector3(sin(turn * TAU / 16.0), 0.0, cos(turn * TAU / 16.0))
		orc.global_position = Vector3(eye.x, app.actor.global_position.y, eye.z) + way * 3.0
		var at: Vector2 = await aim_at(orc.global_position + Vector3(0.0, 1.0, 0.0), FIRST)
		var query := PhysicsRayQueryParameters3D.create(eye, orc.global_position + Vector3.UP)
		var kind: String = app.commands.object_at(at, true, {})
		print("SNAPINFO turn ", turn, " ", kind, " ", root.get_world_3d().direct_space_state.intersect_ray(query).size())
		await snap("person-turn-%02d" % turn)
		if kind == "mob" and not found:
			found = true
			await snap("MAPEDIT.1786-person-%02d-before" % turn)
			await press_at(at, MOUSE_BUTTON_RIGHT)
			print("SNAPINFO ", happened())
			await snap("MAPEDIT.1786-person-%02d-right-clicked" % turn)
			await clear_up()
			await press_at(at, MOUSE_BUTTON_LEFT)
			await snap("MAPEDIT.1783-person-%02d-left-clicked" % turn)
			await clear_up()
	var at: Vector2 = await aim("door", FIRST)
	await snap("MAPEDIT.1783-door-1-before")
	await double_at(at)
	print("SNAPINFO door ", happened())
	await snap("MAPEDIT.1783-door-2-double-clicked")
	await clear_up()
	at = await aim("plant", FIRST)
	await press_at(at, MOUSE_BUTTON_LEFT)
	print("SNAPINFO plant ", happened())
	await snap("MAPEDIT.1783-plant-left-clicked")
	await clear_up()
	await look_from(HIGH)
	link.feed([[Protocol.CHAR_VITALS, {"hp": 394, "maxhp": 394, "mana": 31, "maxmana": 93, "mp": 148, "maxmp": 148}]])
	await set_fight(true)
	await create_timer(2.0).timeout
	await snap("MAPEDIT.1790-fight-strip-full-hits")
	link.feed([[Protocol.CHAR_VITALS, {"hp": 212}]])
	await create_timer(3.0).timeout
	await snap("MAPEDIT.1790-fight-strip-half-hits")
	link.feed([[Protocol.CHAR_VITALS, {"buffer": "Gandalf", "buffer-hits": "wounded", "hp": 89}]])
	app.hud.set_view_mode("transcript", false)
	await create_timer(3.0).timeout
	await snap("MAPEDIT.1790-fight-strip-low-hits-a-friend-tanks-log-open")

func stand() -> void:
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": true}]])
	app.navigator.confirm_room("1", true)
	link.feed([[Protocol.MMAPPER_MAP_POSITION, {"serverId": SERVER}]])
	await settle(10)
	app.session_controller.update_facts()
	app.hud.doors.refresh()
	link.feed([ProtocolFrames.room_chars_set([{"id": ORC, "name": "a big orc", "type": "npc",
		"desc": "A big orc is standing here.", "position": "standing"}])])
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": SERVER, "seen": true, "entered": true, "objects": [
		lying(0, "The corpse of a big orc is lying here.", null, "corpse"),
		lying(1, "A long sword has been left here.", "a long sword", null),
		lying(2, "A bunch of athelas is here.", "some athelas", null)]}]])
	await settle(150)
	for feature: Node in app.features:
		if feature.get_script() == ContainerView:
			containers = feature

static func lying(index: int, line: String, name: Variant, keyword: Variant) -> Dictionary:
	return {"index": index, "line": line, "name": name, "count": 1, "container": keyword != null, "keyword": keyword,
		"target": keyword, "state": {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}}

func middle_of(node: Node3D) -> Vector3:
	var extent: AABB = node.get_meta("extent", AABB())
	return node.global_transform * extent.get_center()

func place(thing: String) -> Vector3:
	match thing:
		"person":
			return app.occupants.view_of(ORC).global_position + Vector3(0.0, 1.0, 0.0)
		"corpse":
			return middle_of(containers.node_of(0))
		"object on the ground":
			var icon: Node3D = app.ground_loot.view.heap_icons.get_child(0)
			return icon.global_position + icon.global_transform.basis.y * 1.0
		"plant":
			var herbs: Node3D = app.ground_loot.view.herb_icons
			check(herbs.get_child_count() > 0, "the herb patch has a picture to click")
			if herbs.get_child_count() == 0:
				return Vector3.INF
			var herb: Node3D = herbs.get_child(0)
			return herb.global_position + herb.global_transform.basis.y * 1.0
	var view: MapRoomView = app.window.view_of("1")
	var leaves: Array[MeshInstance3D] = WayLid.door_parts(view, "north")
	check(not leaves.is_empty(), "the lane's north door has a leaf in the world")
	if leaves.is_empty():
		return Vector3.INF
	var leaf: MeshInstance3D = leaves[0]
	return leaf.global_transform * leaf.get_aabb().get_center()

func look_from(how: String) -> void:
	var controller: CameraController = app.camera_controller
	if how != FIRST and app.first_person:
		controller.set_first_person(false)
		await settle(60)
	match how:
		HIGH:
			controller.focus_room()
		THIRD:
			controller.third_person()
			controller.set_third_mouse_look(true)
			app.rig.camera.size = 14
			app.rig.update_camera()
		FIRST:
			controller.set_first_person(true)
			controller.look.set_looking(true)
	await settle(60)

func aim(thing: String, how: String) -> Vector2:
	var at: Vector2 = await aim_at(place(thing), how)
	if how == THIRD:
		check(await follow_to_mark(thing), "the mouse follows the %s to the mark" % thing)
	return root.get_camera_3d().unproject_position(place(thing)) if how == HIGH else at

func follow_to_mark(thing: String) -> bool:
	for step: int in range(600):
		var camera: Camera3D = root.get_camera_3d()
		var stood: Transform3D = camera.global_transform
		await settle(1)
		var error: Vector2 = camera.unproject_position(place(thing)) - root.get_visible_rect().get_center()
		if error.length() < 4.0:
			if stood.is_equal_approx(camera.global_transform):
				return true
			continue
		app.rig.turn_by(error.limit_length(200.0) * 0.1)
		app.rig.update_camera()
	return false

func aim_at(target: Vector3, how: String) -> Vector2:
	if how == FIRST:
		var toward: Vector3 = target - root.get_camera_3d().global_position
		app.fps.yaw = atan2(-toward.x, -toward.z)
		app.fps.pitch = atan2(toward.y, Vector2(toward.x, toward.z).length())
		app.fps.orient()
	elif how == THIRD:
		check(await turn_to_mark(app.rig, target), "the mouse turns %s under the mark in third person" % target)
		app.rig.follow_enabled = false
	else:
		app.rig.follow_enabled = false
		app.rig.focus = target
		app.rig.camera.size = 14
		app.rig.camera.h_offset = 0
		app.rig.update_camera()
	await settle(6)
	return root.get_camera_3d().unproject_position(target) if how == HIGH else root.get_visible_rect().get_center()

func press_at(at: Vector2, button: MouseButton) -> void:
	var point: Vector2 = root.get_final_transform() * at
	var motion := InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	if not app.camera_controller.look.looking:
		Input.parse_input_event(motion)
		await settle(2)
	var down := InputEventMouseButton.new()
	down.position = point
	down.global_position = point
	down.button_index = button
	down.button_mask = MOUSE_BUTTON_MASK_LEFT if button == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(4)

func menus() -> Array[PopupMenu]:
	var found: Array[PopupMenu] = []
	for window: Window in root.get_embedded_subwindows():
		if window is PopupMenu and window.visible:
			found.append(window)
	return found

func happened() -> Dictionary:
	var opened: PackedStringArray = []
	if app.examine_popup.up():
		opened.append("figure dialog %d" % app.examine_popup.figure)
	if app.thing_card.up():
		opened.append("card %s %d" % [app.thing_card.kind, app.thing_card.key])
	if app.ground_loot.dialog.visible:
		opened.append("on the ground")
	for menu: PopupMenu in menus():
		var words: PackedStringArray = []
		for index: int in range(menu.item_count):
			words.append(menu.get_item_text(index))
		opened.append("menu " + ", ".join(words))
	return {"sent": link.sent.duplicate(), "opened": Array(opened), "target": app.combat.targets.selected,
		"shown": app.combat.targets.shown, "door": str(app.commands.engine.vars.get("door", ""))}

func clear_up() -> void:
	for menu: PopupMenu in menus():
		menu.hide()
	app.examine_popup.close()
	app.thing_card.close()
	app.ground_loot.dialog.close()
	app.combat.targets.show(-1)
	app.combat.targets.selected = -1
	app.commands.engine.vars.erase("door")
	await settle(6)
	link.sent.clear()

func compare() -> void:
	var high: Dictionary = {}
	for how: String in [HIGH, THIRD, FIRST]:
		await look_from(how)
		check(app.camera_controller.look.looking == (how != HIGH), "the pointer is taken in %s as it should be" % how)
		if how == THIRD:
			check(is_zero_approx(root.get_camera_3d().v_offset),
				"the HUD lifts nothing while the mouse looks: %.3f" % root.get_camera_3d().v_offset)
		await click_each(how, high, false)
	await look_from(THIRD)
	await click_each(THIRD, high, true)
	await card_while_the_camera_settles()
	await clear_up()
	for how: String in [HIGH, THIRD, FIRST]:
		await look_from(how)
		await bare_room(how)
	await minimap_menu()

func card_while_the_camera_settles() -> void:
	await look_from(THIRD)
	await clear_up()
	var at: Vector2 = await aim("corpse", THIRD)
	await press_at(at, MOUSE_BUTTON_LEFT)
	check(app.thing_card.up(), "the mark opens the corpse's card in third person")
	app.rig.focus += Vector3(0.05, 0.0, 0.0)
	app.rig.update_camera()
	await settle(3)
	check(app.thing_card.up(), "the card stays while the camera settles")
	app.rig.yaw += 1.0
	app.rig.update_camera()
	await settle(3)
	check(not app.thing_card.up(), "the card goes once the view turns away")

func bare_room(how: String) -> void:
	await clear_up()
	var at := Vector2.ZERO
	var kind: String = "none"
	for offset: Vector3 in [Vector3(2, 0, 2), Vector3(-2, 0, 2), Vector3(2, 0, -2), Vector3(-2, 0, -2), Vector3(0, 0, 3), Vector3(3, 0, 0)]:
		at = await aim_at(app.window.center("1") + offset, how)
		kind = app.commands.object_at(at, app.camera_controller.look.looking, {})
		if kind not in ["mob", "player", "item", "door"]:
			break
	check(kind not in ["mob", "player", "item", "door"], "%s: there is bare room to click: '%s'" % [how, kind])
	await press_at(at, MOUSE_BUTTON_RIGHT)
	var got: Dictionary = happened()
	check(got["sent"].is_empty() and got["opened"].is_empty() and got["target"] == -1 and got["door"] == "",
		"%s: a right click on bare room opens nothing and sends nothing: %s" % [how, got])

func minimap_menu() -> void:
	await look_from(HIGH)
	await clear_up()
	app.hud.minimap.room_menu_requested.emit("1", Vector2(700, 120))
	await settle(2)
	check(app.room_context.visible and app.room_menu.room_id == "1", "a right click on a room of the minimap still opens its menu")
	app.room_context.hide()

func click_each(how: String, high: Dictionary, behind_body: bool) -> void:
	var kinds: Dictionary = {"person": "mob", "corpse": "item", "object on the ground": "item", "door": "door", "plant": "item"}
	for thing: String in kinds:
		for button: MouseButton in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			await clear_up()
			var at: Vector2 = await aim(thing, how)
			var stood: Vector3 = app.actor.global_position
			var click: String = "%s click on %s, " % ["left" if button == MOUSE_BUTTON_LEFT else "right", thing]
			var what: String = click + ("third person with the own body under the mark" if behind_body else how)
			if behind_body:
				var camera: Camera3D = root.get_camera_3d()
				app.actor.global_position = camera.global_position.lerp(place(thing), 0.7) - Vector3(0.0, 1.0, 0.0)
				await settle(2)
				check(app.commands.own_figure_at(at, camera), "%s: the body is there" % what)
			var pointed: Dictionary = {}
			var kind: String = app.commands.object_at(at, app.camera_controller.look.looking, pointed)
			check(kind == kinds[thing], "%s: it is under the pointer: '%s' %s" % [what, kind, pointed])
			await press_at(at, button)
			if how == FIRST and not behind_body and thing in ["person", "corpse", "object on the ground", "door"]:
				await snap("%s-first-person-%s-%s" % ["MAPEDIT.1783" if button == MOUSE_BUTTON_LEFT else "MAPEDIT.1786", "left" if button == MOUSE_BUTTON_LEFT else "right", thing.replace(" ", "-")])
			var got: Dictionary = happened()
			if behind_body:
				check(app.commands.own_figure_at(at, root.get_camera_3d()), "%s: the body stayed there" % what)
				app.actor.global_position = stood
			if how == HIGH:
				high[click] = got
				check(not got["sent"].is_empty() or not got["opened"].is_empty() or got["door"] != "" or got["target"] != -1, "%s does something: %s" % [what, got])
				if thing == "person" and button == MOUSE_BUTTON_RIGHT:
					check(got["target"] == ORC, "%s targets the figure: %s" % [what, got])
			else:
				check(got == high[click], "%s does what it does from the high view: %s, there %s" % [what, got, high[click]])

func set_fight(on: bool) -> void:
	app.occupants.process_mode = Node.PROCESS_MODE_INHERIT
	link.feed([[Protocol.CHAR_VITALS, {"position": "fighting" if on else "standing", "opponent": "a big orc" if on else null}]])
	link.feed([ProtocolFrames.room_chars_set([{"id": ORC, "name": "a big orc", "type": "npc",
		"desc": "A big orc is standing here.", "position": "fighting" if on else "standing", "fighting": "you" if on else null}])])
	await settle(60)
	check(app.contexts.session.gate.in_fight_self() == on, "the fight is %s" % on)
	app.occupants.process_mode = Node.PROCESS_MODE_DISABLED

func fade_door(on: bool) -> void:
	for part: MeshInstance3D in WayLid.door_parts(app.window.view_of("1"), "north"):
		PieceSurfaces.ask_side(part, get_instance_id(), 0, on)

func stand_orc(at: Vector2, door: Vector3, deeper: float, beside: bool) -> void:
	var camera: Camera3D = root.get_camera_3d()
	var view: Node3D = app.occupants.view_of(ORC)
	var middle: Vector3 = door + camera.project_ray_normal(at) * deeper
	view.global_position = middle - Vector3.UP * FigurePick.drawn_height(view) * 0.5
	if not beside:
		return
	for step: int in range(400):
		if FigurePick.score(view, at, camera, FigurePick.BODY_REACH) >= 1.0:
			break
		view.global_position += camera.global_basis.x * 0.01
	check(FigurePick.score(view, at, camera) < 1.0, "the pointer is a near miss of the orc: %.2f" % FigurePick.score(view, at, camera))

func hover_card() -> HoverCard:
	for child: Node in app.hud.popup_layer.get_children():
		if child is HoverCard:
			return child
	return null

func doors_and_the_enemy() -> void:
	var places: Array[Array] = [["behind the door, on the body", 1.5, false], ["behind the door, beside", 1.5, true],
		["before the door, on the body", -1.5, false], ["before the door, beside", -1.5, true]]
	app.combat_camera.framing_enabled = false
	for how: String in [HIGH, FIRST]:
		for fight: bool in [false, true]:
			await look_from(how)
			await clear_up()
			await set_fight(fight)
			var door: Vector3 = place("door")
			for faded: bool in [false, true]:
				fade_door(faded)
				for spot: Array in places:
					var deeper: float = spot[1]
					var beside: bool = spot[2]
					var what: String = "%s, %s, door %s, orc %s" % [how, "fighting" if fight else "no fight",
						"faded" if faded else "solid", spot[0]]
					var mob: bool = (fight or faded) if deeper > 0.0 and not beside else deeper < 0.0 and (fight or not beside)
					await clear_up()
					var at: Vector2 = await aim_at(door, how)
					stand_orc(at, door, deeper, beside)
					await enemy_or_door(what, at, how, mob)
			fade_door(false)
	await set_fight(false)
	app.occupants.process_mode = Node.PROCESS_MODE_INHERIT
	app.combat_camera.framing_enabled = true

func enemy_or_door(what: String, at: Vector2, how: String, mob: bool) -> void:
	var camera: Camera3D = root.get_camera_3d()
	var looking: bool = app.camera_controller.look.looking
	check(app.commands.thing_under(at, camera).get("kind", "") == "door", "%s: the door is under the pointer too" % what)
	var kind: String = app.commands.object_at(at, looking, {})
	check(kind == ("mob" if mob else "door"), "%s: the click takes the %s: '%s'" % [what, "orc" if mob else "door", kind])
	if how == HIGH:
		var card: HoverCard = hover_card()
		card.figure_under(root, Vector2(-1.0, -1.0), camera)
		var named: int = card.figure_under(root, at, camera)
		check(named == (ORC if mob else -1), "%s: the hover card names what the click takes: %d" % [what, named])
	var stood: Transform3D = camera.global_transform
	await press_at(at, MOUSE_BUTTON_RIGHT)
	check(stood.is_equal_approx(camera.global_transform), "%s: the view held still for the press" % what)
	var got: Dictionary = happened()
	check((got["target"] == ORC) == mob and (got["door"] == "") == mob, "%s: the press does the same: %s" % [what, got])
