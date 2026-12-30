# tier: map
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const ON_WALK := 0.12
const SLOWER := 0.2

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path := real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	await settle(3)
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var walked := 0
	for id: String in app.catalogue.room_table.ids():
		if not BakedRooms.flag(app.catalogue, id, "bridge"):
			continue
		var slot: Dictionary = {}
		if PropLooks.bridge_look(app.catalogue, id, OverlayKeys.stable_key(app.catalogue, id), "bridge", "", slot) != BridgeModel.LOOK + BridgeModel.GARDEN_ARCH:
			continue
		walked += 1
		await cross(id)
	check(walked > 0, "%d garden crossings were walked" % walked)
	app.queue_free()
	await settle(3)
	print("Garden crossing walk smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func cross(arch: String) -> void:
	var map: MapCatalogue = app.catalogue
	var garden := RoomFloor.room_under(map.layout, arch)
	var out := ""
	var curve := ""
	for direction: String in MapLayout.HORIZONTAL:
		for other: String in map.room_table.leads(arch, direction):
			if PropLooks.bridge_model(OverlayKeys.stable_key(map, other)) == BridgeModel.GARDEN:
				out = direction
				curve = other
	var knowledge := DiscoveryPolicy.of(map)
	var beyond := KnownWays.far_end(map, curve, "down", knowledge)
	check(not beyond.is_empty(), "The curve past %s comes down to a room" % arch)
	if beyond.is_empty():
		return
	var rooms: Array[String] = [garden, arch, curve, beyond]
	app.navigator.confirm_room(garden, true)
	if not await settle_window(app.window):
		return
	for i: int in range(1, rooms.size()):
		await take(rooms[i - 1], rooms[i], arch, out)
	rooms.reverse()
	for i: int in range(1, rooms.size()):
		await take(rooms[i - 1], rooms[i], arch, out)

func take(from: String, to: String, arch: String, out: String) -> void:
	var said := "%s to %s" % [from, to]
	var way: String = app.walker.step_way(from, to)
	check(not way.is_empty(), "%s: there is a way to walk" % said)
	Engine.time_scale = SLOWER
	app.navigator.confirm_room(to)
	var drawn: MapRoomView = app.window.view_of(arch)
	var ready := drawn != null and drawn.has_meta(DrawnGround.DECK_ARCH)
	var actor: EntityView = app.actor
	var start := actor.position
	check(actor.motion != null and actor.motion.is_running(), "%s: the figure walks, it does not jump" % said)
	var low: float = minf(app.window.center(from).y, app.window.center(to).y)
	var high: float = maxf(app.window.center(from).y, app.window.center(to).y)
	var over_arch := 0
	var aside := 0.0
	var off := 0.0
	var under := 0.0
	var above := 0.0
	var limit := Time.get_ticks_msec() + 30000
	while actor.motion != null and actor.motion.is_running() and Time.get_ticks_msec() < limit:
		var at := actor.position
		under = maxf(under, low - at.y)
		above = maxf(above, at.y - high)
		var deck: MapRoomView = app.window.view_of(arch)
		if deck != null and not way in ["up", "down"]:
			var local: Vector3 = at - app.window.center(arch)
			var along := MapLayout.HORIZONTAL.find(out) % 2 == 0
			var size: Vector2 = app.catalogue.layout.rect_of(arch).size * Grid.SIZE
			if absf(local.x if along else local.z) < (size.x if along else size.y) * 0.5 - GardenCrossing.FLARE:
				over_arch += 1
				aside = maxf(aside, absf(local.z if along else local.x))
				off = maxf(off, absf(at.y - Walker.deck_height(deck, at)))
		await process_frame
	Engine.time_scale = 1.0
	check(actor.motion == null or not actor.motion.is_running(), "%s: the walk ends" % said)
	await settle_window(app.window)
	while actor.motion != null and actor.motion.is_running() and Time.get_ticks_msec() < limit:
		await process_frame
	check(actor.position.distance_to(app.walker.player_spot(to, app.walker.came_in_by(from, to, way))) < 0.05, "%s: on the figure's own spot" % said)
	check(under < 0.1 and above < GardenCrossing.RISE + 0.1, "%s: the figure never leaves the way: %.2f under, %.2f over" % [said, under, above])
	check(aside <= GardenCrossing.NARROW * 0.5 and off < ON_WALK, "%s: on the arch it keeps between the rails and on the stone: %.2f aside, %.2f off" % [said, aside, off])
	check(over_arch > 0 or way in ["up", "down"], "%s: the figure was seen on the arch" % said)
	if way == "up":
		check(start.y < high - 0.5, "%s: it comes up the flight, not out of the air: %.2f under" % [said, high - start.y])
	print("Walked %s (%s), the arch %s at the first step: from %s to %s, %d frames on the arch, %.2f aside, %.2f off its height" % [
		said, way, "drawn" if ready else "not drawn", start, actor.position, over_arch, aside, off])
