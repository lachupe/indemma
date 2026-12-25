# tier: fast
extends "res://tests/test_support.gd"

const INN: Array = [{"id": 51, "name": "an old innkeeper", "type": "npc", "desc": "An old innkeeper stands here, talking to some guests."},
	{"id": 52, "name": "an insolent scholar", "type": "npc", "desc": "An insolent scholar is here, pondering."}]

var app: Node3D
var link: OfflineLink
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	map.index_room({"room_id": "5", "server_id": "705", "name": "The Crown of Arnor Inn", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["CITY"], "mobflag": ["RENT"], "description": ["A large rectangular room."]}, "exits": {}})
	map.index_room({"room_id": "6", "server_id": "706", "name": "A Street", "map_position_enu": [0, -1, 0],
		"fields": {"terrain": ["CITY"]}, "exits": {}})
	map.room_table.set_exit("5", "south", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["6"]})
	map.room_table.set_exit("6", "north", {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": ["5"]})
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
	await settle(2)
	link.feed([ProtocolFrames.room_chars_set(INN)])
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 705, "seen": true, "entered": true, "objects": [
		thing(0, "A large bulletin board is mounted here.", "a bulletin board"),
		thing(1, "A large stone fireplace with a roaring fire warms the room.", "a fireplace"),
		thing(2, "A torch lies here.", "a torch")]}]])
	await still()
	checks()
	print("keeper in view smoke %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

static func thing(index: int, line: String, name: String) -> Dictionary:
	return {"index": index, "line": line, "name": name, "count": 1, "container": false, "keyword": null, "target": null,
		"state": {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}}

func still() -> void:
	var state: Dictionary = {"at": PackedVector2Array(), "still": 0}
	await await_until(func() -> bool:
		var camera: Camera3D = app.get_viewport().get_camera_3d()
		var at: PackedVector2Array = [camera.unproject_position(app.actor.global_position)]
		for id: Variant in app.occupants.views:
			at.append(camera.unproject_position((app.occupants.views[id] as EntityView).global_position))
		var same: bool = at == state["at"]
		state["still"] = int(state["still"]) + 1 if same else 0
		state["at"] = at
		return int(state["still"]) >= 10, 10.0, "the people standing still")

func checks() -> void:
	var camera: Camera3D = app.get_viewport().get_camera_3d()
	var keeper: EntityView = app.occupants.view_of(51)
	check(keeper != null and app.occupants.role_spots.has("innkeeper"), "the innkeeper is drawn on his spot")
	if keeper == null:
		return
	var free: Rect2 = app.hud.free_rect
	var foot: Vector2 = camera.unproject_position(keeper.global_position)
	var head: Vector2 = camera.unproject_position(keeper.global_position + Vector3.UP * keeper.figure_height())
	check(free.has_point(foot) and free.has_point(head), "the innkeeper stands where no panel covers him: %s..%s in %s" % [foot, head, free])
	var inn: MapRoomView = app.window.view_of("5")
	var doors: Array[Vector3] = FigureFloor.doorways(inn) if inn != null else ([] as Array[Vector3])
	check(not doors.is_empty(), "the inn has its way in")
	for door: Vector3 in doors:
		var way: Vector3 = inn.to_global(door)
		check(Vector2(keeper.global_position.x - way.x, keeper.global_position.z - way.z).length() >= FigureFloor.DOOR_CLEARANCE - 0.01,
			"the innkeeper keeps off the way in at %s: he stands at %s" % [way, keeper.global_position])
	check(app.objects_view.pile.visible and not app.objects_view.icons().is_empty(), "the room's things lie in a heap, with pictures")
	for id: Variant in app.occupants.views:
		var at: Vector3 = (app.occupants.views[id] as EntityView).global_position
		for circle: Vector3 in app.objects_view.taken():
			check(Vector2(at.x - circle.x, at.z - circle.y).length() >= circle.z - 0.01, "figure %s at %s stands off the heap's floor %s" % [id, at, circle])
	var context: Dictionary = {}
	var chest: Vector2 = camera.unproject_position(keeper.global_position + Vector3(0.0, 1.0, 0.0))
	check(app.commands.thing_at(chest, false, context) == "mob" and context.get("figure", -1) == 51,
		"a click on the innkeeper's figure picks him, not the ground's heap: %s" % [context])
	same_pick(chest, "the innkeeper")
	for icon: Node3D in app.objects_view.icons():
		context = {}
		var middle: Vector2 = app.objects_view.icon_rect(icon, camera).get_center()
		check(app.commands.thing_at(middle, false, context) == "item" and context.has("loot"), "a click on a heap's picture at %s picks it: %s" % [middle, context])
		same_pick(middle, "a heap's picture at %s" % [middle])
	var own: Vector2 = camera.unproject_position(app.actor.global_position + Vector3(0.0, 1.0, 0.0))
	check(app.objects_view.loot_at(own, camera).is_empty(), "the heap's pictures are not over the player's own figure")
	context = {}
	check(app.commands.thing_at(own, false, context).is_empty() and context.is_empty(), "a click on the player's own figure picks nothing: %s" % [context])
	check_eq(app.commands.object_at(own, false, {}), CommandRunner.OWN_FIGURE, "the pointer's pick on the player's own figure is the own figure")
	var ground: Vector2 = bare_ground()
	check(ground.x >= 0.0, "some point of the screen is bare ground of a room")
	if ground.x < 0.0:
		return
	context = {}
	check_eq(app.commands.object_at(ground, false, context), "", "the pointer's pick on bare ground at %s is nothing" % [ground])
	check(not context.has("room"), "the pointer's pick does not look up the room under it: %s" % [context])

func same_pick(point: Vector2, what: String) -> void:
	var clicked: Dictionary = {}
	var pointed: Dictionary = {}
	var kind: String = app.commands.thing_at(point, false, clicked)
	check_eq(app.commands.object_at(point, false, pointed), kind, "the pointer and the click pick the same kind on %s" % what)
	check_eq(pointed, clicked, "the pointer and the click pick the same thing on %s" % what)

func bare_ground() -> Vector2:
	var free: Rect2 = app.hud.free_rect
	for row: int in range(1, 12):
		for column: int in range(1, 16):
			var point: Vector2 = free.position + free.size * Vector2(column / 16.0, row / 12.0)
			var context: Dictionary = {}
			if app.commands.thing_at(point, false, context) == "room" and context.has("room"):
				return point
	return Vector2(-1.0, -1.0)
