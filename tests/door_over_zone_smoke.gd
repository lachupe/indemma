# tier: fast
extends "res://tests/test_support.gd"

class EveryZone extends ZoneController:
	var asked: int = 0
	func zone_under(_point: Vector2) -> String:
		asked += 1
		return "lhun-valley"

var app: Node3D
var link: OfflineLink
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	map.index_room({"room_id": "5", "server_id": "705", "name": "Dark Alcove", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["CAVERN"], "description": ["A dark alcove in the rock."]}, "exits": {}})
	map.index_room({"room_id": "6", "server_id": "706", "name": "A Tunnel", "map_position_enu": [0, -1, 0],
		"fields": {"terrain": ["CAVERN"]}, "exits": {}})
	map.room_table.set_exit("5", "south", {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "scree", "outgoing": ["6"]})
	map.room_table.set_exit("6", "north", {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "scree", "outgoing": ["5"]})
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle(3)
	app.catalogue = map
	app.overlay = MapOverlay.new()
	check_eq(BakedFixture.layout(map, app.overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, app.overlay), "", "the made-up map's edges are baked")
	app.window.configure(map, app.overlay, "5")
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1, "echo": true}]])
	app.navigator.confirm_room("5", true)
	link.feed([[Protocol.MMAPPER_MAP_POSITION, {"serverId": 705}]])
	await settle(10)
	app.session_controller.update_facts()
	app.hud.doors.refresh()
	await door_wins()
	outside_marks()
	print("door over zone smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func door_point(camera: Camera3D) -> Vector2:
	var view: MapRoomView = app.window.view_of("5")
	if view == null:
		return Vector2.INF
	var parts: Array[MeshInstance3D] = WayLid.door_leaves(view, "south")
	parts.append_array(WayObject.meshes_at(view, "south"))
	for part: MeshInstance3D in parts:
		if part.is_inside_tree() and part.visible:
			var at: Vector2 = CommandRunner.box_on_screen(part, camera).get_center()
			if app.get_viewport().get_visible_rect().has_point(at):
				return at
	return Vector2.INF

func pointer(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()
	await settle(2)

func left_press(at: Vector2) -> void:
	var mapped: Vector2 = root.get_final_transform() * at
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = mapped
	press.global_position = mapped
	Input.parse_input_event(press)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = mapped
	release.global_position = mapped
	Input.parse_input_event(release)
	Input.flush_buffered_events()

func door_wins() -> void:
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var real: ZoneController = app.commands.land_zones
	check(real == app.zones, "the click order asks the explorer's Zones")
	var every := EveryZone.new(null, app.zones.book)
	app.commands.land_zones = every
	var point: Vector2 = door_point(camera)
	check(point.is_finite(), "the alcove's door is drawn on the screen")
	if point.is_finite():
		var context: Dictionary = {}
		check(app.commands.thing_at(point, false, context) == "door" and str(context.get("dir", "")) == "south",
			"a click on the door picks the door, with a Zone under it too: %s" % [context])
	var corner: Vector2 = app.hud.free_rect.position + Vector2(4, 4)
	var bare: Dictionary = {}
	check(app.commands.thing_at(corner, false, bare) == "zone" and str(bare.get("zone", "")) == "lhun-valley",
		"away from the room's things a Zone is picked: %s" % [bare])
	await pointer(corner)
	check(app.world_hover.zone == "lhun-valley" and app.zones.hovered == "lhun-valley", "the pointer over it hovers the Zone")
	resting_pointer(every, corner)
	await pointer(corner)
	left_press(corner)
	check(every.card.visible and every.card.zone == "lhun-valley", "a left click on it opens its card")
	if point.is_finite():
		await pointer(point)
		check(app.world_hover.zone.is_empty() and app.zones.hovered.is_empty(),
			"moved straight onto the door, the Zone is no longer hovered: '%s'" % app.world_hover.zone)
		every.card.dismiss()
		left_press(point)
		check(not every.card.visible, "a left click on the door opens no Zone card")
	await pointer(Vector2(-10, -10))
	app.commands.land_zones = real
	every.card.free()
	every.notice.free()
	every.tip.free()

func hover(looking: bool = false) -> void:
	app.world_hover.update(app.contexts, app.commands, app.thing_card, app.ground_loot, app.room_context, looking)

func move_now(at: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * at
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	Input.flush_buffered_events()

func resting_pointer(every: EveryZone, corner: Vector2) -> void:
	app.world_hover.clear()
	var started: int = Time.get_ticks_msec()
	hover()
	var asked: int = every.asked
	for frame: int in range(200):
		hover()
	var due: int = floori(float(Time.get_ticks_msec() - started) / RestingPick.REPICK_MSEC)
	check(every.asked - asked <= due and app.world_hover.zone == "lhun-valley",
		"resting, it is picked again only as time passes: %d for %d" % [every.asked - asked, due])
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var changes: Dictionary[String, Callable] = {
		"the pointer": func() -> void: move_now(corner + Vector2(3, 3)),
		"the camera's place": func() -> void: camera.global_position += Vector3(0.5, 0.0, 0.0),
		"the picture's lift": func() -> void: camera.v_offset += 0.5,
		"the camera's lens": func() -> void: camera.near += 0.01,
		"the window's size": func() -> void: root.size = Vector2i(1400, 800),
		"the body's room": func() -> void: app.contexts.body_view.stand("6"),
		"a short time": func() -> void: OS.delay_msec(120),
	}
	var room: String = app.contexts.body_view.body_room
	for name: String in changes:
		app.world_hover.clear()
		hover()
		asked = every.asked
		changes[name].call()
		hover()
		check(every.asked > asked, "a change of %s picks again in the same frame" % name)
	app.contexts.body_view.stand(room)
	root.size = Vector2i(1280, 800)
	hover()
	hover(true)
	check(app.world_hover.zone.is_empty(), "a look clears the hover at once")
	hover()
	check(app.world_hover.zone == "lhun-valley", "and the pointer is picked again when the look ends")
	app.room_context.visible = true
	hover()
	check(app.world_hover.zone.is_empty(), "a menu opened over it clears it at once")
	app.room_context.visible = false
	hover()
	move_now(Vector2(-10, -10))
	hover()
	check(app.world_hover.zone.is_empty(), "a pointer off the window clears it at once")

func outside_marks() -> void:
	var two_storey := MapCatalogue.new()
	two_storey.index_room({"room_id": "101", "server_id": "101", "name": "West Field", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"]}, "exits": {}})
	two_storey.index_room({"room_id": "102", "server_id": "102", "name": "East Field", "map_position_enu": [40, 0, 0],
		"fields": {"terrain": ["FIELD"]}, "exits": {}})
	two_storey.index_room({"room_id": "103", "server_id": "103", "name": "Tower Room", "map_position_enu": [0, 0, 1],
		"fields": {"terrain": ["INDOORS"]}, "exits": {}})
	var upper := MapHorizon.new()
	upper.build_level(two_storey, null, "103", Vector3i.ZERO)
	var ground_kept: Dictionary = upper.kept_level(0)
	var ground_span: Vector3 = (ground_kept["maximum"] as Vector3) - (ground_kept["minimum"] as Vector3)
	var upper_span: Vector3 = upper.maximum - upper.minimum
	check(upper.level == 1 and upper.ground_span() == maxf(ground_span.x, ground_span.z)
		and upper.ground_span() > maxf(upper_span.x, upper_span.z),
		"on an upper storey the outside map is measured on the world's ground")
	upper.free()
	check(CameraController.outside_map_size(MapLayout.WORLD, 1000.0) > 0.0, "on the outside map it has a whole size")
	check(CameraController.outside_map_size(&"instance:alcove", 1000.0) < 0.0 and CameraController.outside_map_size(MapLayout.WORLD, -1.0) < 0.0,
		"in an instance, or before the world's ground is made, it has none")
	check(app.camera_controller.whole_map_size() == CameraController.outside_map_size(MapLayout.WORLD, app.window.horizon.ground_span())
		and app.camera_controller.whole_map_size() > 0.0, "the explorer's whole size is the world ground's")
	var kept: StringName = app.window.active_frame
	app.window.active_frame = &"instance:alcove"
	check(app.camera_controller.area_amount() == 0.0 and app.camera_controller.far_share() == INF,
		"in an instance: no Zone tint and no far place names, at any zoom")
	check(app.zones.zone_under(app.hud.free_rect.get_center()).is_empty(), "nor a Zone under the pointer to hover or click")
	app.window.active_frame = kept
