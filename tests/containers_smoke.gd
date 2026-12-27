# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const ContainerView = preload("res://src/runtime/features/container_view.gd")

const CHEST_LINE: String = SmallWorld.CHEST_LINE
const TORCH_LINE: String = "A large torch lies here among the dust."
const STONE_LINE: String = "A large stone chest is here."

class FakeRoom extends Node3D:
	var anchors: Dictionary = {}

class CountingView extends ContainerView:
	var current: Node3D
	var refreshes: int = 0
	var scans: int = 0

	func _room_view(_room: String) -> Node3D:
		return current

	func refresh() -> void:
		refreshes += 1
		super()

	func _take_footprints(room: Node3D, props: Array[Node3D], taken: Array[Vector3]) -> void:
		scans += 1
		super(room, props, taken)

	func frames(count: int) -> int:
		var before: int = refreshes
		for i: int in count:
			process_frame_work(0.0)
		return refreshes - before

var app: Node3D
var link := OfflineLink.new()
var view: Node3D
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	static_checks()
	refresh_checks()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	if not await SmallWorld.load_into(self, app):
		return
	for feature: Node in app.features:
		if feature.get_script() == ContainerView:
			view = feature
	check(view != null, "the container view joined the explorer")
	if view == null:
		end_test(1)
		return
	check(view.contents in app.features and view.contents.get_parent() == app,
		"and brought the room contents in as a feature of its own")
	check(view in app.context_providers, "it offers items in the room menu")
	var before: String = JSON.stringify(app.overlay.data)

	await spawned_checks()
	await fallen_checks()
	await kill_unlisted_checks()
	await corpse_checks()
	await ordering_checks()
	await matched_checks(SmallWorld.HALL, "contents: " + RoomWords.normalize(CHEST_LINE))
	await forget_checks()
	check(JSON.stringify(app.overlay.data) == before, "nothing observed was written to the overlay")

	if failed:
		print("containers smoke FAILED")
		end_test(1)
		return
	print("containers smoke OK")
	end_test(0)

func static_checks() -> void:
	check(not "chest" in TownKit.INDOOR_PROPS, "random town dressing sets down no chest")
	check("meshy-chests-1128" in NatureKit.path_of("chest") and NatureMeshes.mesh("chest") != null,
		"a chest from the room's words is the wooden chest")
	check("loot" in RoomSpots.SPOTS, "the loot spot is one of the room's places, for the editor to set")
	for model: String in ["Chest_Closed", "Chest_Open", "Padlock", "Bag", "Backpack"]:
		check(ContainerView.model_mesh(model) != null, "the %s model is installed" % model)

	var camera := Camera3D.new()
	root.add_child(camera)
	camera.global_position = Vector3(0.0, 30.0, 0.0)
	check(is_equal_approx(ContainerView.ring_alpha(camera, Vector3.ZERO), 1.0), "at room framing the ring shows in full")
	camera.global_position = Vector3(0.0, 100.0, 0.0)
	var halfway: float = ContainerView.ring_alpha(camera, Vector3.ZERO)
	check(halfway > 0.1 and halfway < 0.9, "pulling back fades it")
	camera.global_position = Vector3(0.0, 200.0, 0.0)
	check(is_zero_approx(ContainerView.ring_alpha(camera, Vector3.ZERO)), "and far out it is gone, as a nameplate is")
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 400.0
	check(is_zero_approx(ContainerView.ring_alpha(camera, Vector3.ZERO)), "an orthographic view is judged by its size")
	camera.queue_free()

	var unknown: Array = ContainerView.menu_entries(SessionReaders.new().classifier(), chest(0, CHEST_LINE, "chest", {}))
	check(unknown.size() == 9 and str(unknown[0][0]) == "-" and str(unknown[0][1]) == "A wooden chest stands in the corner",
		"the menu is headed by the container's name, as a labelled separator")
	for entry: Array in unknown.slice(1):
		check(not bool(entry[2]), "while nothing is known every item is offered: " + str(entry[0]))
	var locked: Array = ContainerView.menu_entries(SessionReaders.new().classifier(), chest(0, CHEST_LINE, "chest", {"open": false, "locked": true}))
	check(disabled(locked, "Open") and not disabled(locked, "Unlock") and not disabled(locked, "Pick the lock")
		and disabled(locked, "Lock") and disabled(locked, "Look in") and disabled(locked, "Get everything"),
		"a known locked chest is unlocked or picked, not opened, locked or looked in")
	var open: Array = ContainerView.menu_entries(SessionReaders.new().classifier(), chest(0, CHEST_LINE, "chest", {"open": true, "empty": true}))
	check(disabled(open, "Open") and not disabled(open, "Close") and disabled(open, "Unlock") and not disabled(open, "Look in")
		and disabled(open, "Get everything"), "an open, empty chest is looked in or closed, and has nothing to get")
	var proof: Array = ContainerView.menu_entries(SessionReaders.new().classifier(), chest(0, CHEST_LINE, "chest", {"locked": true, "pickproof": true}))
	check(disabled(proof, "Pick the lock") and not disabled(proof, "Unlock"), "no pick for a lock no pick opens")
	var corpse: Array = ContainerView.menu_entries(SessionReaders.new().classifier(), chest(0, "The corpse of a rooster is lying here.", "corpse", {}))
	check(labels(corpse) == PackedStringArray(["The corpse of a rooster is lying here", "Look in", "Examine", "Butcher", "Get everything", "-", "Drag", "Bury"]),
		"a corpse is looked in, examined, butchered (FIX.29), emptied, and after a line dragged or buried (FEAT.187): " + str(labels(corpse)))
	var looked: Dictionary = {"listingMode": "separate", "items": [
		{"name": "a long sword", "count": 1, "text": "a long sword"},
		{"name": "azure scrolls", "count": 2, "text": "two azure scrolls"},
		{"name": "a short sword", "count": 1, "text": "a short sword"}]}
	var full: Array = ContainerView.menu_entries(SessionReaders.new().classifier(), chest(1, "The corpse of an orc is lying here.", "corpse", {}), looked)
	check(labels(full).slice(-6, -3) == PackedStringArray(["Get a long sword", "Get two azure scrolls", "Get a short sword"]),
		"each thing a corpse was seen to hold has a Get: " + str(labels(full)))
	check(SubjectVerbs.item_target(looked, 0, SessionReaders.new().classifier()) == "sword" and SubjectVerbs.item_target(looked, 1, SessionReaders.new().classifier()) == "scroll"
		and SubjectVerbs.item_target(looked, 2, SessionReaders.new().classifier()) == "2.sword", "named by keyword, numbered among namesakes")
	looked["listingMode"] = "grouped"
	check(SubjectVerbs.item_target(looked, 2, SessionReaders.new().classifier()).is_empty() and SubjectVerbs.item_target(looked, 1, SessionReaders.new().classifier()) == "scroll",
		"a grouped look in numbers no namesakes, which it may have reordered")
	full = ContainerView.menu_entries(SessionReaders.new().classifier(), chest(1, "The corpse of an orc is lying here.", "corpse", {}), looked)
	check(disabled(full, "Get a short sword") and not disabled(full, "Get two azure scrolls"), "so that Get is not offered")
	var seen_empty: Array = ContainerView.menu_entries(SessionReaders.new().classifier(), chest(0, CHEST_LINE, "chest", {}), {"items": [], "listingMode": "unknown"})
	check(disabled(seen_empty, "Get everything"), "a chest seen empty has nothing to get")

	var room := FakeRoom.new()
	room.anchors = {"spot:loot": {"at": [2.0, 3.0], "facing": 90.0, "by_hand": true}}
	check(ContainerView.behind(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, 4)), "a point straight back is behind")
	check(not ContainerView.behind(Vector3.ZERO, Vector3(0, 0, -1), Vector3(4, 0, 0)), "one off to the side is not")
	check(ContainerView.behind(Vector3.ZERO, Vector3(0, 0, -1), Vector3(0.3, 0, -0.3)), "one at the feet is")
	var probe: Node3D = ContainerView.new()
	var none: Array[Vector3] = []
	var props: Array[Node3D] = []
	var first: Dictionary = probe.loot_slot(room, none, 0, props)
	var second: Dictionary = probe.loot_slot(room, none, 1, props)
	check((first["position"] as Vector3).is_equal_approx(Vector3(2.0, 0.0, -3.0)), "a hand's loot spot is where it stands")
	check((second["position"] as Vector3).distance_to(first["position"]) > 1.0, "and a second container stands beside it")
	probe.free()
	room.free()
	long_prop_checks()

func long_prop_checks() -> void:
	var spec: Dictionary = PropNames.kind_row("sleeping_platform")
	var radius: float = float(spec["footprint"])
	var reach := Vector3(float(spec["length"]) * 0.5 - radius, 0.0, 0.0)
	var platform := Node3D.new()
	platform.position = Vector3(0.0, 0.0, ContainerView.WALL_INSET - Grid.SIZE * 0.5)
	platform.rotation.y = PI / 2.0
	platform.set_meta("kind", "sleeping_platform")
	platform.set_meta("footprint", radius)
	var room := FakeRoom.new()
	var probe: Node3D = ContainerView.new()
	var props: Array[Node3D] = [platform]
	var taken: Array[Vector3] = []
	var inside: Array[Vector3] = []
	for order: int in range(6):
		var spot: Vector3 = probe.loot_slot(room, taken, order, props)["position"]
		taken.append(Vector3(spot.x, spot.z, ContainerView.STAND_RADIUS))
		var near: Vector3 = Geometry3D.get_closest_point_to_segment(spot, platform.position - reach, platform.position + reach)
		if spot.distance_to(near) < radius + ContainerView.STAND_RADIUS:
			inside.append(spot)
	check(inside.is_empty(), "No container stands inside any part of a long prop: " + str(inside))
	platform.position = Vector3(0.0, 0.0, -6.4)
	var everywhere: Array[Vector3] = [Vector3(0.0, 0.0, Grid.SIZE)]
	var last: Vector3 = probe.loot_slot(room, everywhere, 1, props)["position"]
	var closest: Vector3 = Geometry3D.get_closest_point_to_segment(last, platform.position - reach, platform.position + reach)
	check(last.distance_to(closest) >= radius + ContainerView.STAND_RADIUS,
		"With no free spot by the walls a container still stands clear of a long prop: " + str(last))
	probe.free()
	room.free()
	platform.free()

func refresh_checks() -> void:
	var probe := CountingView.new()
	var room := FakeRoom.new()
	var props := Node3D.new()
	props.name = "Props"
	var well := Node3D.new()
	var line: String = "A deep well is here."
	well.set_meta("evidence", line)
	props.add_child(well)
	room.add_child(props)
	probe.add_child(room)
	probe.current = room
	var contexts := Contexts.new()
	var catalogue := MapCatalogue.new()
	catalogue.room_table.add({"room_id": "here", "map_position_enu": [0, 0, 0]})
	contexts.map.bind_ports(func() -> MapCatalogue: return catalogue, func() -> MapOverlay: return null, Callable())
	contexts.body.bind_ports(func() -> String: return "here", func() -> Vector3: return Vector3.FORWARD)
	contexts.session.readers.room_objects = GroundItems.new()
	probe.add_child(contexts.session.readers.room_objects)
	contexts.session.occupants = RoomOccupants.new()
	probe.add_child(contexts.session.occupants)
	probe.bind_contexts(contexts)
	root.add_child(probe)
	var reader := contexts.session.readers.room_contents
	probe.frames(1)
	var unlisted: int = probe.frames(120)
	reader.on_contents({"serverId": 71, "objects": [chest(0, CHEST_LINE, "chest", {}), chest(1, STONE_LINE, "chest", {})]})
	probe.frames(1)
	var unmatched: int = probe.frames(120)
	check(unlisted == 0 and unmatched == 0 and probe.shown.is_empty(), "idle rooms without matching contents stay clear without refreshing")
	catalogue.room_table.set_server("here", "71")
	check(probe.frames(1) == 1 and probe.shown.size() == 2 and probe.scans == 1, "late room mapping draws two chests with one occupancy scan")
	var previous: Node3D = probe.node_of(0)
	var previous_ring: Node3D = probe.shown[0]["ring"] if not probe.shown.is_empty() else null
	probe.current = null
	var missing: int = probe.frames(120)
	check(missing == 1 and not is_instance_valid(previous) and not is_instance_valid(previous_ring) and probe.shown.is_empty(), "a missing view clears chests once")
	probe.current = room
	check(probe.frames(1) == 1 and probe.shown.size() == 2, "the view returning restores both chests")
	var replacement := FakeRoom.new()
	probe.add_child(replacement)
	probe.current = replacement
	check(probe.frames(1) == 1 and probe.shown.size() == 2, "replacing a view in place rebuilds its containers")
	catalogue.room_table.set_server("here", "72")
	check(probe.frames(1) == 1 and probe.shown.is_empty(), "a changed mapping retires the old listing")
	probe.current = room
	var before: int = probe.scans
	reader.on_contents({"serverId": 72, "objects": [{"index": 0, "line": line, "name": "a deep well"}]})
	check(probe.frames(1) == 1 and probe.node_of(0) == well and well.has_meta("observed"), "the fixture alone is tied to its prop")
	var ring: Node3D = probe.shown[0]["ring"] if not probe.shown.is_empty() else null
	reader.on_contents({"serverId": 72, "objects": []})
	check(probe.frames(120) == 1 and not is_instance_valid(ring) and not well.has_meta("observed"), "empty contents release the fixture and ring once")
	check(probe.scans == before, "fixture-only and empty listings skip placement scans")
	print("container refreshes across 120 frames each, unlisted=%d unmatched=%d view lost=%d, fixture and empty scans=%d" % [unlisted, unmatched, missing, probe.scans - before])
	probe.free()

static func chest(index: int, line: String, keyword: Variant, state: Dictionary, target: Variant = null) -> Dictionary:
	var full: Dictionary = {"open": null, "locked": null, "pickproof": null, "empty": null, "known": 0}
	full.merge(state, true)
	return {"index": index, "line": line, "name": null, "count": 1, "container": keyword != null,
		"keyword": keyword, "target": target if target != null else keyword, "state": full}

static func disabled(entries: Array, label: String) -> bool:
	for entry: Array in entries:
		if str(entry[0]) == label:
			return bool(entry[2])
	return true

static func labels(entries: Array) -> PackedStringArray:
	var result := PackedStringArray()
	for entry: Array in entries:
		result.append(str(entry[1]) if str(entry[0]) == "-" and entry.size() > 1 else str(entry[0]))
	return result

func feed(room: String, objects: Array, entered: bool = true) -> void:
	var payload: Dictionary = {"seen": true, "entered": entered, "objects": objects}
	var server: String = app.catalogue.room_table.server_of(room)
	if server.is_valid_int():
		payload["serverId"] = int(server)
	link.receive("MMapper.Room.Contents " + JSON.stringify(payload))

func go(room: String) -> void:
	app.body_view.confirm_body(true)
	app.navigator.confirm_room(room, true)
	app.session_controller.update_body_look()
	for i: int in range(200):
		await process_frame
		if app.window.views.has(room) and app.window.views[room].has_node("Props") or i > 60 and app.window.views.has(room):
			break
	await settle()

func plain_room() -> String:
	for id: String in app.catalogue.room_table.ids():
		if app.catalogue.field(id, "contents").strip_edges().is_empty() and not "chest" in app.overlay.room_props(app.catalogue, id) \
				and not MapPresentation.is_deathtrap(app.catalogue, id):
			return id
	return ""

func spawned_checks() -> void:
	var room: String = plain_room()
	check(not room.is_empty(), "a room with nothing in its words")
	await go(room)
	check(app.body_view.body_room == room, "the body stands there")
	feed(room, [
		chest(0, CHEST_LINE, "chest", {}),
		chest(1, TORCH_LINE, null, {}),
		chest(2, STONE_LINE, "chest", {"open": false, "locked": true, "known": 1790000000}, "2.chest"),
	])
	await settle()
	check(view.shown.size() == 2, "both chests are drawn")
	check(app.objects_view.items == PackedStringArray(["A large torch lies here among the dust"]),
		"the pile names only what is not a container: " + str(app.objects_view.items))
	check("A large stone chest is here (locked)" in app.room_objects.items and "A wooden chest stands in the corner" in app.room_objects.items,
		"the room panel's list names the chests, with what is known")
	check("chest · locked · 2.chest" in app.hud.info.present_text(), "and the room panel says it: " + app.hud.info.present_text())
	var viewer: Vector3 = app.walker.player_spot(room, app.body_came_from)
	var ahead: Vector3 = app.body_facing
	for record: Dictionary in view.shown:
		var node: Node3D = record["node"]
		check(not bool(record["matched"]) and node.get_parent() == view.get_node("Observed"), "a chest no prop is stands by itself")
		var towards: Vector3 = node.global_position - viewer
		towards.y = 0.0
		check(towards.normalized().dot(Vector3(ahead.x, 0.0, ahead.z).normalized()) > 0.5, "it stands ahead of the player, never behind")
		var within: Vector3 = app.window.placement(room).affine_inverse() * (app.window.global_transform.affine_inverse() * node.global_position)
		check(absf(within.x) <= Grid.SIZE / 2 and absf(within.z) <= Grid.SIZE / 2, "and inside the room: %s in %s" % [within, room])
		var ring: MeshInstance3D = record["ring"]
		var material: StandardMaterial3D = ring.material_override
		check(material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and material.blend_mode == BaseMaterial3D.BLEND_MODE_ADD,
			"its ring is unshaded and added, so it darkens nothing")
	var plain: Dictionary = view.shown[0]
	var stone: Dictionary = view.shown[1]
	check((plain["node"] as Node3D).get_node("Chest").mesh == ContainerView.model_mesh("Chest_Closed"), "nothing known: a closed chest")
	check(plain["padlock"] == null, "with no padlock")
	check(stone["padlock"] != null and not bool((stone["padlock"] as Node).get_meta("pickproof")), "known locked: a padlock")
	check((plain["node"] as Node3D).global_position.distance_to((stone["node"] as Node3D).global_position) > 0.9, "two chests do not stand in one place")

	var point: Vector2 = aim(stone["node"])
	app.room_menu.show_room_context(point)
	check(link.sent.back() == "examine 2.chest" and not app.room_context.visible,
		"a right click on the chest examines it, no menu: " + str(link.sent))
	(app.commands.engine.core as InputProfile).bindings[InputBindings.PLAY + "|Right on item"] = ""
	app.commands.lay_bindings()
	check(app.commands.mouse_binding("Right on item") == [true, ""], "Right on item is unbound")
	app.room_menu.show_room_context(point)
	check(app.room_context.visible, "the room menu opens on the chest")
	var picked: int = item_index(app.room_context, "Unlock")
	var heading: int = item_index(app.room_context, STONE_LINE.trim_suffix("."))
	check(picked >= 0 and heading >= 0, "with the chest's name and its items")
	check(heading >= 0 and app.room_context.is_item_separator(heading), "the name a labelled separator, not a disabled item")
	check(heading > 0 and not app.room_context.is_item_separator(heading - 1), "and the only separator heading the group")
	check(picked >= 0 and app.room_context.is_item_disabled(item_index(app.room_context, "Open")), "Open is pointless while it is locked")
	app.room_menu.on_context_item(ContainerView.ID_UNLOCK)
	check(link.sent.back() == "unlock 2.chest", "Unlock goes to the second chest: " + str(link.sent))
	app.room_context.hide()
	point = aim(plain["node"])
	app.room_menu.show_room_context(point)
	app.room_menu.on_context_item(ContainerView.ID_OPEN)
	check(link.sent.back() == "open chest", "Open goes to the first: " + str(link.sent))
	app.room_menu.on_context_item(ContainerView.ID_GET)
	check(link.sent.back() == "get all chest", "and Get everything empties it")
	app.room_context.hide()
	view.contents.objects[2]["target"] = null
	check(view.target_of(2) == "2.chest", "a target counted from the list")

	link.receive('MMapper.Room.Container {"action":"open","index":0,"result":"opened","target":"chest","text":"Ok."}')
	check(view.contents.events_received > 0, "a reply is passed on")
	feed(room, [
		chest(0, CHEST_LINE, "chest", {"open": true, "empty": true, "known": 1790000060}),
		chest(1, TORCH_LINE, null, {}),
		chest(2, STONE_LINE, "chest", {"open": false, "locked": true, "pickproof": true, "known": 1790000060}, "2.chest"),
	], false)
	await settle()
	plain = view.shown[0]
	stone = view.shown[1]
	check((plain["node"] as Node3D).get_node("Chest").mesh == ContainerView.model_mesh("Chest_Open"), "known open: the open chest")
	check(float((plain["ring"] as Node).get_meta("strength")) < ContainerView.RING_STRENGTH, "known empty: a dimmer ring")
	var plain_ring: MeshInstance3D = plain["ring"]
	var stone_ring: MeshInstance3D = stone["ring"]
	var shared: StandardMaterial3D = ContainerView.ring_material()
	check(plain_ring.material_override == shared and stone_ring.material_override == shared,
		"every ring draws with the one ring material the warm-up holds")
	check(shared.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and shared.blend_mode == BaseMaterial3D.BLEND_MODE_ADD
		and shared.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and shared.albedo_color.a == 1.0,
		"the ring material is the additive unshaded see-through one, at full alpha")
	check(plain_ring.transparency > stone_ring.transparency, "the dimmer ring is more transparent on its instance: %f > %f"
		% [plain_ring.transparency, stone_ring.transparency])
	var colour_before: Color = shared.albedo_color
	ContainerView.shine(stone_ring, 0.5)
	check(is_equal_approx(stone_ring.transparency, 1.0 - ContainerView.RING_STRENGTH * 0.5) and shared.albedo_color == colour_before,
		"fading a ring changes its own transparency and leaves the shared material alone: %f" % stone_ring.transparency)
	var warm_ring: Dictionary = ContainerView.warm_drawn().back()
	check((warm_ring["piece"] as MeshInstance3D).material_override == shared, "the warm-up's ring piece carries the same material")
	(warm_ring["piece"] as Node).free()
	check(stone["padlock"] != null and bool((stone["padlock"] as Node).get_meta("pickproof"))
		and ((stone["padlock"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.is_equal_approx(ContainerView.DARK_IRON),
		"pickproof: the padlock in dark iron")
	check("A wooden chest stands in the corner (open, empty)" in app.room_objects.items, "the room panel says open and empty")

func fallen_checks() -> void:
	var room: String = app.body_view.body_room
	link.receive('Room.Chars.Set [{"id":5,"name":"rooster","position":"standing","type":"npc"},'
		+ '{"id":4,"name":"man","position":"standing","type":"npc"}]')
	await settle()
	check(app.occupants.views.has(5) and app.occupants.views.has(4), "two figures stand in the room")
	if not app.occupants.views.has(5):
		return
	var fowl: EntityView = app.occupants.views[5]
	var where: Vector3 = fowl.global_position
	link.receive("Room.Chars.Remove 5")
	link.receive('MMapper.Combat.Event {"actor":"A rooster","kind":"death","text":"A rooster is dead! R.I.P."}')
	await settle()
	check(app.occupants._corpses.size() == 1 and str(app.occupants._corpses[0]["name"]) == "rooster"
		and (app.occupants._corpses[0]["place"] as Vector3).distance_to(where) < 0.05,
		"the rooster that died is remembered where it fell: %s" % str(app.occupants._corpses))
	var corpse_line: String = "The corpse of a rooster is lying here."
	feed(room, [chest(0, corpse_line, "corpse", {})])
	await settle()
	check(view.shown.size() == 1, "the corpse is drawn: %d" % view.shown.size())
	if view.shown.is_empty():
		return
	var drawn: Node3D = view.shown[0]["node"]
	check(flat_away(drawn.global_position, where) < 0.05,
		"and lies where the rooster fell, %.2f units away" % flat_away(drawn.global_position, where))
	var plate: Nameplate = view.shown[0].get("label")
	check(plate != null and plate.title == "corpse of Rooster",
		"and says whose it is: %s" % (plate.title if plate != null else "nothing"))
	feed(room, [chest(0, corpse_line, "corpse", {}), chest(1, CHEST_LINE, "chest", {})])
	await settle()
	check(view.shown.size() == 2, "and the chest beside it: %d" % view.shown.size())
	if view.shown.size() == 2:
		check((view.shown[0]["node"] as Node3D).global_position.distance_to(
			(view.shown[1]["node"] as Node3D).global_position) > 0.9, "the chest has a place of its own")
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + RoomOccupants.UNSEEN_FADE_SECONDS + 0.2).timeout
	check(not is_instance_valid(fowl) or fowl.is_queued_for_deletion(), "and the rooster's body is gone")
	check(view.shown.size() == 2 and flat_away((view.shown[0]["node"] as Node3D).global_position, where) < 0.05,
		"the corpse still lies where the rooster fell")
	app.occupants._corpses.clear()
	view.refresh()
	await settle()
	check(view.shown.size() == 2 and flat_away((view.shown[0]["node"] as Node3D).global_position, where) < 0.05,
		"and after the room was laid out afresh, still")
	if not app.occupants.views.has(4):
		check(false, "the man still stands in the room")
		return
	var man_at: Vector3 = (app.occupants.views[4] as EntityView).global_position
	link.receive("Room.Chars.Remove 4")
	link.receive('MMapper.Combat.Event {"actor":"A man","kind":"death","text":"A man is dead! R.I.P."}')
	await settle()
	app.occupants.chars.apply_set([])
	await settle()
	feed(room, [chest(0, corpse_line, "corpse", {}), chest(1, "The corpse of a man is lying here.", "corpse", {})])
	await settle()
	var man_corpse: Dictionary = view.shown[1] if view.shown.size() == 2 else {}
	check(not man_corpse.is_empty() and flat_away((man_corpse["node"] as Node3D).global_position, man_at) < 0.05,
		"a corpse listed after a whole Set of the room lies where its figure fell")
	var man_plate: Nameplate = man_corpse.get("label") if not man_corpse.is_empty() else null
	check(man_plate != null and man_plate.title == "corpse of Man",
		"and says whose it is: %s" % (man_plate.title if man_plate != null else "nothing"))

func kill_unlisted_checks() -> void:
	var room: String = app.body_view.body_room
	var line: String = "The corpse of a badger is lying here."
	link.receive('Room.Chars.Set [{"desc":"A badger is here, exploring for food.","flags":[],"id":1.0,"labels":[],"name":"badger","position":"standing","type":"npc"}]')
	var badger: EntityView = app.occupants.views.get(1)
	check(badger != null, "the badger is in the room")
	if badger == null:
		return
	await await_until(func() -> bool: return badger.has_body() and not badger.moving(), 10.0, "the badger to come in")
	await settle()
	var where: Vector3 = badger.global_position
	link.receive('Room.Chars.Update {"desc":"A badger is lying here, stunned.","flags":["opponent"],"id":1.0,"position":"stunned"}')
	await create_timer(0.2).timeout
	link.receive("Room.Chars.Set []")
	link.receive('MMapper.Combat.Event {"actor":"A badger","kind":"death","text":"A badger is dead! R.I.P."}')
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + RoomOccupants.UNSEEN_FADE_SECONDS + 0.6).timeout
	check(is_instance_valid(badger) and not badger.is_queued_for_deletion() and badger in app.occupants._fallen
		and is_zero_approx(badger.fade), "with no listing after the kill, the badger still lies where it fell")
	check(is_instance_valid(badger) and flat_away(badger.global_position, where) < 0.05, "and has not moved")
	feed(room, [chest(0, line, "corpse", {})])
	await settle()
	var corpses: Array = view.shown.filter(func(record: Dictionary) -> bool: return str(record["line"]) == line)
	check(corpses.size() == 1, "the listing draws its corpse once: %d" % corpses.size())
	if corpses.size() == 1:
		check(flat_away((corpses[0]["node"] as Node3D).global_position, where) < 0.05, "where the badger fell")
	await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS + 0.3).timeout
	check(not is_instance_valid(badger) or badger.is_queued_for_deletion(), "and the fallen figure gives way to it")
	var none: Array[Vector3] = []
	app.occupants.forget_corpses("elsewhere")
	check(app.occupants.corpse_of(line, none).is_empty(), "in another room no badger's corpse is known")
	app.occupants.forget_corpses(room)
	var back: Dictionary = app.occupants.corpse_of(line, none)
	check(not back.is_empty() and flat_away(Vector3(back["place"]), where) < 0.05,
		"back in the room, the badger's corpse is known where it fell: %s" % str(back))

static func flat_away(at: Vector3, where: Vector3) -> float:
	return Vector2(at.x - where.x, at.z - where.z).length()

func corpse_checks() -> void:
	var room: String = app.body_view.body_room
	var corpse_line: String = "The corpse of an orc is lying here."
	feed(room, [
		chest(0, corpse_line, "corpse", {}),
		chest(1, TORCH_LINE, null, {}),
		chest(2, corpse_line, "corpse", {}, "2.corpse"),
		chest(3, CHEST_LINE, "chest", {"open": true}),
	])
	await settle()
	check(view.shown.size() == 3, "both corpses and the chest are drawn: %d" % view.shown.size())
	if view.shown.size() != 3:
		return
	link.receive('MMapper.Char.Container {"keyword":"corpse","where":"here","closed":false,"target":"2.corpse",'
		+ '"listingMode":"separate","contentsKnown":true,"items":[{"name":"a long sword","count":1,"text":"a long sword"},'
		+ '{"name":"azure scrolls","count":2,"text":"two azure scrolls"}]}')
	link.receive('MMapper.Room.Container {"action":"look","index":3,"result":"contents","target":"chest",'
		+ '"items":[{"name":"a gold ring","count":1,"text":"a gold ring"}],"text":"chest (here) :\na gold ring"}')
	check(view.contents.looked_into(2).get("items", []).size() == 2 and view.contents.looked_into(0).is_empty(),
		"the listing goes to the corpse it named, not the first")
	check(view.contents.looked_into(3).get("items", []).size() == 1, "and the chest's to the chest")
	var sent: int = link.sent.size()
	var reached: int = view.reaches

	app.room_menu.show_room_context(aim(view.shown[0]["node"]))
	var heading: int = item_index(app.room_context, corpse_line.trim_suffix("."))
	check(heading >= 0 and app.room_context.is_item_separator(heading), "the first corpse's menu is headed by its name")
	check(item_index(app.room_context, "Get a long sword") < 0, "and holds no Get for what the other held")
	app.room_menu.on_context_item(ContainerView.ID_GET)
	check(link.sent.size() == sent + 1 and link.sent.back() == "get all corpse", "Get everything: " + str(link.sent.slice(sent)))
	check(view.reaches == reached + 1, "and the figure reaches for it")
	print("the player's figure %s the interact clip" % ("has" if app.actor.has_action(ContainerView.ACTION) else "lacks"))
	if app.actor.has_action(ContainerView.ACTION):
		check(app.actor.actions.acting == ContainerView.ACTION or not app.actor.actions.queue.is_empty(),
			"playing the interact clip")

	app.room_menu.show_room_context(aim(view.shown[1]["node"]))
	check(item_index(app.room_context, "Get a long sword") >= 0 and item_index(app.room_context, "Get two azure scrolls") >= 0,
		"the second corpse's menu lists what it held")
	app.room_menu.on_context_item(ContainerView.ID_GET)
	check(link.sent.back() == "get all 2.corpse", "Get everything from the second: " + str(link.sent.back()))
	app.room_menu.show_room_context(aim(view.shown[1]["node"]))
	app.room_menu.on_context_item(ContainerView.ID_ITEMS)
	check(link.sent.back() == "get sword 2.corpse", "Get a long sword: " + str(link.sent.back()))
	app.room_menu.show_room_context(aim(view.shown[1]["node"]))
	app.room_menu.on_context_item(ContainerView.ID_ITEMS + 1)
	check(link.sent.back() == "get scroll 2.corpse", "Get two azure scrolls: " + str(link.sent.back()))
	app.room_menu.show_room_context(aim(view.shown[1]["node"]))
	app.room_menu.on_context_item(ContainerView.ID_EXAMINE)
	check(link.sent.back() == "examine 2.corpse", "Examine: " + str(link.sent.back()))
	check(view.reaches == reached + 5, "the figure reaches each time")
	check(view.contents.looked_into(2).size() > 0, "a Get sent changes nothing before MUME answers")

	app.room_menu.show_room_context(aim(view.shown[2]["node"]))
	check(item_index(app.room_context, "Get a gold ring") >= 0, "the chest's menu lists its ring")
	app.room_menu.on_context_item(ContainerView.ID_ITEMS)
	check(link.sent.back() == "get ring chest", "Get a gold ring: " + str(link.sent.back()))
	app.room_context.hide()

	link.receive('MMapper.Char.Item {"action":"get","item":"a long sword","container":"the corpse of an orc",'
		+ '"text":"You get a long sword from the corpse of an orc."}')
	check(view.contents.looked.is_empty(), "a get MUME answered forgets what was seen inside")
	app.room_menu.show_room_context(aim(view.shown[1]["node"]))
	check(item_index(app.room_context, "Get two azure scrolls") < 0, "and the menu offers only Get everything")
	app.room_context.hide()

func ordering_checks() -> void:
	var first: String = app.body_view.body_room
	var next: String = ""
	for id: String in app.catalogue.neighborhood(first, 3, 40):
		if id != first and not MapPresentation.is_deathtrap(app.catalogue, id):
			next = id
			break
	check(not next.is_empty(), "a room to move to")
	feed(next, [chest(0, CHEST_LINE, "chest", {})])
	await settle()
	check(view.shown.is_empty(), "contents for another room are not drawn where the body is")
	await go(next)
	check(app.room_objects.items.size() == 1, "the move into the room they name keeps them")
	check(view.shown.size() == 1, "and draws them there")
	await go(first)
	check(app.room_objects.items.is_empty() and view.shown.is_empty(), "moving on leaves the last room's objects behind")
	feed(first, [chest(0, TORCH_LINE, null, {})])
	await settle()
	check(app.room_objects.items.size() == 1 and view.shown.is_empty(), "and the next contents fill the floor")

func matched_checks(room: String, evidence: String) -> void:
	await go(room)
	var built: Node3D = app.window.views.get(room)
	var props: Node = built.get_node_or_null("Props") if built != null else null
	var prop: Node3D = null
	if props != null:
		for child: Node in props.get_children():
			if child.get_meta("kind", "") == "chest" and child.get_meta("evidence", "") == evidence \
					and bool(child.get_meta("authored", false)):
				prop = child as Node3D
				break
	check(app.catalogue.field(room, "contents") == CHEST_LINE and prop != null,
		"a room whose words hold the wooden chest, built with it")
	if prop == null:
		return
	var pieces: int = prop.get_child_count()
	var placed: Transform3D = prop.transform
	feed(room, [chest(0, TORCH_LINE, null, {})])
	await settle()
	check(view.shown.is_empty(), "a chest only the words name is not drawn as observed")
	var point: Vector2 = aim(prop)
	check(view.context_items(point, room).is_empty(), "and has nothing in the room menu")
	app.room_menu.show_room_context(point)
	check(item_index(app.room_context, "Look in") < 0, "the explorer's menu shows none either")
	app.room_context.hide()

	var saved_facing: Vector3 = app.body_facing
	var authored_spot: Vector3 = prop.global_position
	var viewer: Vector3 = app.walker.player_spot(room, app.body_came_from)
	var towards: Vector3 = authored_spot - viewer
	towards.y = 0.0
	check(towards.length() >= ContainerView.AT_FEET, "the player starts clear of the authored chest")
	var facing_chest: Vector3 = towards.normalized()
	app.body_facing = facing_chest
	feed(room, [chest(0, TORCH_LINE, null, {}), chest(1, CHEST_LINE, "chest", {"open": true})])
	await settle()
	check(view.shown.size() == 1 and bool(view.shown[0]["matched"]) and view.shown[0]["node"] == prop,
		"the listed chest is the one the words placed")
	check(bool(prop.get_meta("observed", false)) and int(prop.get_meta("container_index", -1)) == 1,
		"marked observed on its node, with its place in MUME's list")
	check(view.get_node("Observed").get_child_count() == 1, "nothing is stood beside it but its ring")
	check(prop.get_node_or_null("OpenChest") != null, "known open, it is shown open")
	check(prop.transform.is_equal_approx(placed), "facing the listed chest, it stays where the words put it")
	viewer = app.walker.player_spot(room, app.body_came_from)
	check(not ContainerView.behind(viewer, app.body_facing, prop.global_position),
		"it does not stand behind the player")
	app.body_facing = -facing_chest
	check(ContainerView.behind(viewer, app.body_facing, authored_spot), "after turning away, the authored spot is behind the player")
	view.refresh()
	viewer = app.walker.player_spot(room, app.body_came_from)
	check(not prop.transform.is_equal_approx(placed), "turned away from the words' chest, the player finds it stood ahead")
	check(not ContainerView.behind(viewer, app.body_facing, prop.global_position), "no longer behind them")
	check(prop.get_node_or_null("OpenChest") != null and view.shown[0]["node"] == prop, "still the same chest, still open")
	app.body_facing = facing_chest
	view.refresh()
	check(prop.transform.is_equal_approx(placed), "facing it again, it is back where the words put it")
	check(not view.context_items(aim(prop), room).is_empty(), "and it has the menu's items")
	check(str(app.overlay.room_items(app.catalogue, room).filter(func(item: Dictionary) -> bool: return item.has("observed"))) == "[]",
		"the overlay's items know nothing of it")
	feed(room, [chest(0, TORCH_LINE, null, {})])
	await settle()
	check(not prop.has_meta("observed") and prop.get_node_or_null("OpenChest") == null and prop.get_child_count() == pieces
		and prop.transform.is_equal_approx(placed), "once it is not listed the prop is as the words built it, where they put it")
	app.body_facing = saved_facing

func forget_checks() -> void:
	feed(app.body_view.body_room, [chest(0, CHEST_LINE, "chest", {})])
	await settle()
	app.session_controller.on_link_state("disconnected")
	await settle()
	check(view.shown.is_empty() and app.room_objects.items.is_empty() and not app.room_objects.from_contents,
		"nothing observed outlives the link")

func aim(node: Node3D) -> Vector2:
	var extent: AABB = node.get_meta("extent", AABB())
	var centre: Vector3 = node.global_transform * extent.get_center()
	app.rig.follow_enabled = false
	app.rig.focus = centre
	app.rig.camera.size = 14
	app.rig.camera.h_offset = 0
	app.rig.update_camera()
	return app.rig.camera.unproject_position(centre)

func item_index(menu: PopupMenu, text: String) -> int:
	for index: int in range(menu.item_count):
		if menu.get_item_text(index) == text:
			return index
	return -1
