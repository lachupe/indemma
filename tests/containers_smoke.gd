# tier: fast
extends "res://tests/test_support.gd"

const SmallWorld = preload("res://tests/small_world.gd")
const ContainerView = preload("res://src/runtime/features/container_view.gd")

const CHEST_LINE: String = SmallWorld.CHEST_LINE
const TORCH_LINE: String = "A large torch lies here among the dust."
const ZOOMED_IN: float = 20.0
const ZOOMED_OUT: float = 200.0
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
	await zoom_checks()
	await return_checks()
	await unseen_checks()
	await rider_checks()
	mob_names_checks()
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
	for record: Dictionary in view.shown:
		var node: Node3D = record["node"]
		check(not bool(record["matched"]) and node.get_parent() == view.get_node("Observed"), "a chest no prop is stands by itself")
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
	var warm: Array[Dictionary] = ContainerView.warm_drawn()
	check((warm.back()["piece"] as MeshInstance3D).material_override == shared, "the warm-up's ring piece carries the same material")
	for drawn: Dictionary in warm:
		(drawn["piece"] as Node).free()
	check(stone["padlock"] != null and bool((stone["padlock"] as Node).get_meta("pickproof"))
		and ((stone["padlock"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.is_equal_approx(ContainerView.DARK_IRON),
		"pickproof: the padlock in dark iron")
	check("A wooden chest stands in the corner (open, empty)" in app.room_objects.items, "the room panel says open and empty")
	await places_checks(room)

func places_of() -> Dictionary:
	var places: Dictionary = {}
	for record: Dictionary in view.shown:
		places[str(record["line"])] = (record["node"] as Node3D).global_position
	return places

func places_checks(room: String) -> void:
	var listed: Array = [chest(0, CHEST_LINE, "chest", {}), chest(1, STONE_LINE, "chest", {}, "2.chest")]
	feed(room, listed)
	await settle()
	var places: Dictionary = places_of()
	var facing: Vector3 = app.body_facing
	app.body_facing = -facing
	view.refresh()
	await settle()
	check(places_of() == places, "a chest keeps its place whatever way the player faces: %s, %s" % [places_of(), places])
	app.body_facing = facing
	listed.push_front({"index": 0, "line": "A leather backpack has been left here.", "name": "leather backpack", "count": 1,
		"container": true, "keyword": "backpack", "target": "backpack", "state": {}})
	for index: int in range(listed.size()):
		listed[index]["index"] = index
	feed(room, listed)
	await settle()
	var after: Dictionary = places_of()
	for line: String in places:
		check(after.has(line) and (after[line] as Vector3).is_equal_approx(places[line]), "a bag dropped before it does not move a chest: %s" % line)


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
	var kept: Array[RoomCorpses.Corpse] = app.occupants.corpses.here
	check(kept.size() == 1 and kept[0].name == "rooster" and kept[0].place.distance_to(where) < 0.05 and kept[0].view == fowl,
		"the rooster that died is remembered where it fell, with its body")
	var pointed: Dictionary = {}
	var kind: String = app.commands.object_at(aim(fowl), false, pointed)
	check(kind == "item" and pointed.get("item") == "corpse" and pointed.get("fallen") == "corpse of Rooster",
		"the fallen body is under the pointer before the room is looked at again: '%s' %s" % [kind, pointed])
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = aim(fowl)
	link.sent.clear()
	check(app.commands.mouse(press) and link.sent == ["examine corpse"], "and a left click examines it: %s" % [link.sent])
	app.camera_controller.third_person()
	app.camera_controller.set_third_mouse_look(true)
	await settle()
	aim(fowl)
	app.rig.camera.v_offset = 0
	await settle()
	press.position = root.get_visible_rect().get_center()
	link.sent.clear()
	check(app.camera_controller.look.looking and app.commands.mouse(press) and link.sent == ["examine corpse"],
		"so does a left click at the mark in third person: %s" % [link.sent])
	app.camera_controller.set_third_mouse_look(false)
	app.rig.follow_enabled = true
	app.camera_controller.focus_room()
	await settle()
	var corpse_line: String = "The corpse of a rooster is lying here."
	feed(room, [chest(0, corpse_line, "corpse", {})])
	await settle()
	check(view.shown.size() == 1, "the corpse is drawn: %d" % view.shown.size())
	if view.shown.is_empty():
		return
	var drawn: Node3D = view.shown[0]["node"]
	check(drawn == fowl, "and is the rooster itself: nothing takes its place")
	check(flat_away(drawn.global_position, where) < 0.05,
		"and lies where the rooster fell, %.2f units away" % flat_away(drawn.global_position, where))
	check(not fowl in app.occupants.views.values() and app.occupants.figure_at(aim(fowl), app.rig.camera) < 0, "and is nobody to be targeted")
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
	check(view.shown.size() == 2 and view.shown[0]["node"] == fowl and is_zero_approx(fowl.fade) and fowl.dead,
		"after its moment the same body lies there still")
	view.refresh()
	await settle()
	check(view.shown.size() == 2 and view.shown[0]["node"] == fowl and flat_away(fowl.global_position, where) < 0.05,
		"and after the room was laid out afresh")
	await rested(fowl)
	check(not fowl.can_process() and fowl.plate.can_process(), "at rest the body is worked no more, its words still are")
	link.receive('MMapper.Char.Item {"action":"drop","item":"a red apple","text":"You drop a red apple."}')
	await settle()
	check(is_instance_valid(fowl) and view.shown.any(func(record: Dictionary) -> bool: return record["node"] == fowl),
		"a thing dropped beside it leaves it as it is")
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
	check(is_instance_valid(badger) and not badger.is_queued_for_deletion() and app.occupants.corpses.of_view(badger) != null
		and is_zero_approx(badger.fade), "with no listing after the kill, the badger still lies where it fell")
	check(is_instance_valid(badger) and flat_away(badger.global_position, where) < 0.05, "and has not moved")
	feed(room, [chest(0, line, "corpse", {})])
	await settle()
	var corpses: Array = view.shown.filter(func(record: Dictionary) -> bool: return str(record["line"]) == line)
	check(corpses.size() == 1, "the listing draws its corpse once: %d" % corpses.size())
	if corpses.size() == 1:
		check(corpses[0]["node"] == badger and flat_away(badger.global_position, where) < 0.05, "the badger itself, where it fell")
	app.occupants.enter_room("elsewhere")
	check(not app.occupants.corpses.place_of(line).is_finite(), "in another room no badger's corpse is known")
	app.occupants.enter_room(room)
	check(flat_away(app.occupants.corpses.place_of(line), where) < 0.05, "back in the room, the badger's corpse is known where it fell")

func zoom_checks() -> void:
	var before: String = app.body_view.body_room
	var street: String = "5"
	await go(street)
	var shown_size: float = app.rig.camera.size
	app.set_process(false)
	await zoom_to(ZOOMED_OUT)
	var wolf: EntityView = await kill(41, "a wild wolf")
	if wolf == null:
		app.set_process(true)
		return
	await rested(wolf)
	check(wolf.sizing.held > 1.0 and held_right(wolf), "killed far out, the wolf at rest is held at a readable size: %.2f" % wolf.sizing.held)
	var large: float = wolf.model.scale.x
	await zoom_to(ZOOMED_IN)
	check(app.occupants.corpses.of_view(wolf) != null and not wolf.can_process() and view.shown.is_empty(), "no listing came and it rests still")
	check(is_equal_approx(wolf.sizing.held, 1.0) and wolf.model.scale.x < large, "zoomed in it is as large as it was alive: %.2f" % wolf.sizing.held)
	await zoom_to(ZOOMED_OUT)
	check(wolf.sizing.held > 1.0 and held_right(wolf), "zoomed out again it is held again: %.2f" % wolf.sizing.held)
	wolf.sizing.held = 7.0
	await settle()
	check(wolf.sizing.held == 7.0, "while the view stands still a body at rest is not sized again")
	await zoom_to(ZOOMED_IN)
	feed(street, [chest(0, "The corpse of a wild wolf is lying here.", "corpse", {})])
	await settle()
	check(shown_as("The corpse of a wild wolf is lying here.").get("node") == wolf, "the listing finds the same body")
	await rested(wolf)
	var near: AABB = wolf.get_meta("extent")
	await zoom_to(ZOOMED_OUT)
	var far: AABB = wolf.get_meta("extent")
	check(wolf.sizing.held > 1.0 and held_right(wolf) and far.size.is_equal_approx(near.size * wolf.sizing.held),
		"a listed body follows the zoom, and its reach for the pointer with it: %s, %s" % [near.size, far.size])
	await zoom_to(ZOOMED_IN)
	check(is_equal_approx(wolf.sizing.held, 1.0), "and is its true size near")
	feed(street, [])
	link.receive("Room.Chars.Set []")
	await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS + 0.3).timeout
	LabelKinds.end_frame()
	app.rig.camera.size = shown_size
	app.rig.update_camera()
	app.set_process(true)
	await go(before)

func zoom_to(size: float) -> void:
	app.rig.camera.size = size
	app.rig.update_camera()
	var dial: Dictionary = DistanceDial.numbers(app.catalogue)
	LabelKinds.dial_frame(DialFollow.held_rule(dial, app.actor.global_position, DistanceDial.zoom_of(dial, size, false)))
	await settle(6)

func held_right(figure: EntityView) -> bool:
	return absf(figure.sizing.held - ReadableSize.factor(app.rig.camera, figure.global_position)) < 0.01

func shown_as(line: String) -> Dictionary:
	for record: Dictionary in view.shown:
		if str(record["line"]) == line:
			return record
	return {}

func rested(figure: EntityView) -> void:
	await await_until(func() -> bool: return is_instance_valid(figure) and not figure.can_process(), 12.0, "the body to come to rest")

func kill(id: int, name: String, count: int = 1) -> EntityView:
	link.receive('Room.Chars.Set [{"id":%d,"name":"%s","position":"standing","type":"npc"}]' % [id, name])
	var figure: EntityView = app.occupants.views.get(id)
	check(figure != null, "%s is in the room" % name)
	if figure == null:
		return null
	await await_until(func() -> bool: return figure.has_body() and not figure.moving(), 12.0, name + " to come in")
	for time: int in count:
		link.receive("Room.Chars.Remove %d" % id)
	link.receive('MMapper.Combat.Event {"actor":"%s","kind":"death","text":"%s is dead! R.I.P."}' % [name, name])
	return figure

func return_checks() -> void:
	var room: String = app.body_view.body_room
	var away: String = SmallWorld.HALL if room != SmallWorld.HALL else plain_room()
	for name: String in ["a wild wolf", "a magpie"]:
		var line: String = "The corpse of %s is lying here." % name
		var figure: EntityView = await kill(31, name)
		if figure == null:
			return
		feed(room, [chest(0, line, "corpse", {})])
		await settle()
		check(shown_as(line).get("node") == figure, "%s: its corpse is its body" % name)
		check(not figure.plate.mark.visible, "%s: and is no creature still to be examined" % name)
		await rested(figure)
		var where: Vector3 = figure.global_position
		var yaw: float = figure.rotation.y
		var model: String = str(figure.look.get("model", ""))
		var roll: float = figure.model.rotation.z
		var box: AABB = figure.get_meta("extent")
		await go(away)
		feed(away, [])
		await settle()
		check(view.shown.is_empty(), "%s: nothing of it in the next room" % name)
		await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS + 0.2).timeout
		link.receive("Room.Chars.Set []")
		await go(room)
		feed(room, [chest(0, line, "corpse", {})])
		await settle()
		var again: EntityView = shown_as(line).get("node") as EntityView
		check(again != null, "%s: coming back finds its body" % name)
		if again == null:
			return
		var fell: Array[bool] = [false]
		await await_until(func() -> bool:
			fell[0] = fell[0] or again.actions.acting == "die" or again.fader.busy()
			return again.has_body() and not again.can_process(), 12.0, "the body to be laid down")
		check(not fell[0], "%s: it does not fall a second time" % name)
		check(again.dead and again.shown == "die" and str(again.look.get("model", "")) == model, "%s: the same body, dead" % name)
		check(flat_away(again.global_position, where) < 0.05 and is_equal_approx(again.rotation.y, yaw)
			and is_equal_approx(again.model.rotation.z, roll), "%s: in the same place and direction" % name)
		check((again.get_meta("extent") as AABB).size.distance_to(box.size) < 0.15, "%s: and lying the same way: %s, %s" % [name, box, again.get_meta("extent")])
		feed(room, [])
		await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS + 0.3).timeout
		check(view.shown.is_empty() and (not is_instance_valid(again) or again.is_queued_for_deletion()), "%s: gone when MUME lists it no more" % name)

func unseen_checks() -> void:
	var room: String = app.body_view.body_room
	var names: Array[String] = ["a wild wolf", "an orc", "a magpie", "a cave troll", "Zorbeldane", "*an Orc*"]
	link.receive('Room.Chars.Set [{"id":51,"name":"a stout hobbit","position":"standing","type":"npc"},{"id":52,"name":"a stout hobbit","position":"standing","type":"npc"}]')
	var listed: Array = []
	for name: String in names:
		listed.append(chest(listed.size(), "The corpse of %s is lying here." % name, "corpse", {}, "%d.corpse" % (listed.size() + 1)))
	for more: int in 6:
		listed.append(chest(listed.size(), "The corpse of an orc is lying here.", "corpse", {}, "%d.corpse" % (listed.size() + 1)))
	listed.append(chest(listed.size(), "A corpse is lying here.", "corpse", {}))
	listed.append(chest(listed.size(), "The remains of an orc are lying here.", "remains", {}))
	var nameless: Array = []
	for at: int in listed.size():
		nameless.append(chest(at, "A corpse is lying here.", "corpse", {}, "%d.corpse" % (at + 1)))
	var named_times: Array[float] = []
	var nameless_times: Array[float] = []
	for turn: int in 4:
		nameless_times.append(await listing_time(room, nameless))
		named_times.append(await listing_time(room, listed))
	check(view.shown.size() == listed.size(), "all are drawn: %d of %d" % [view.shown.size(), listed.size()])
	var bodies: Array[EntityView] = []
	for record: Dictionary in view.shown:
		if record["node"] is EntityView:
			bodies.append(record["node"])
	check(bodies.size() == listed.size() - 2, "every one with a name has a body: %d" % bodies.size())
	var frames: Array[int] = [0]
	await await_until(func() -> bool:
		frames[0] += 1
		return bodies.all(func(body: EntityView) -> bool: return body.has_body() and not body.can_process()), 30.0, "a dozen corpses to lie at rest")
	var began: int = Time.get_ticks_usec()
	for turn: int in 200:
		app.occupants.corpses.tick()
	print("LISTING of %d: first and warm ms %s with bodies, %s all human pieces; at rest after %d frames, then %.4f ms a frame" % [
		listed.size(), named_times, nameless_times, frames[0], (Time.get_ticks_usec() - began) / 200000.0])
	for at: int in names.size():
		var living: Dictionary = {"name": names[at], "type": "player" if names[at] == "Zorbeldane" else "npc"}
		if names[at].begins_with("*"):
			living.erase("type")
		var wanted: Dictionary = RoomOccupantsBodies.dressed(app.occupants, living)
		var body := view.node_of(at) as EntityView
		check(body != null and body.dead and str(body.look.get("model", "")) == str(wanted.get("model", ""))
			and is_equal_approx(float(body.look.get("height", 0.0)), float(wanted.get("height", 0.0))),
			"%s lies as the body the living one has: %s" % [names[at], wanted.get("model", "")])
	check(not view.node_of(listed.size() - 2) is EntityView and not view.node_of(listed.size() - 1) is EntityView,
		"a corpse of nobody named and the remains keep their pieces")
	check(app.occupants.views.size() == 2 and app.room_chars.occupants.size() == 2, "none of the dead is somebody in the room")
	for id: int in app.occupants.views:
		var living: EntityView = app.occupants.views[id]
		for body: EntityView in bodies:
			check(flat_away(living.bound_for(), body.global_position) > RoomOccupants.CORPSE_CLEARANCE * app.occupants.unit(), "nobody stands on a corpse")
	var first: EntityView = bodies[0]
	app.room_menu.show_room_context(aim(first))
	check(app.room_context.item_count > 0 and item_index(app.room_context, "Butcher") >= 0, "a body has the corpse's menu")
	app.room_context.hide()
	link.receive("Room.Chars.Set []")
	feed(room, [])
	await settle()

func listing_time(room: String, objects: Array) -> float:
	feed(room, [])
	await create_timer(RoomOccupants.UNSEEN_FADE_SECONDS + 0.3).timeout
	var began: int = Time.get_ticks_usec()
	feed(room, objects)
	view.process_frame_work(0.0)
	return snappedf((Time.get_ticks_usec() - began) / 1000.0, 0.01)

func rider_checks() -> void:
	var room: String = app.body_view.body_room
	link.receive('Room.Chars.Set [{"id":61,"name":"a hunting warg","position":"standing","type":"npc"},'
		+ '{"id":62,"name":"an orc rider","position":"riding","riding":61,"type":"npc"}]')
	var rider: EntityView = app.occupants.views.get(62)
	check(rider != null and rider.saddle.mount != null, "a rider sits on its warg")
	if rider == null:
		return
	link.receive("Room.Chars.Remove 62")
	link.receive('MMapper.Combat.Event {"actor":"An orc rider","kind":"death","text":"An orc rider is dead! R.I.P."}')
	check(app.occupants.corpses.of_view(rider) != null and rider.saddle.mount == null, "killed in the saddle it falls, and leaves its own body")
	var line: String = "The corpse of an orc rider is lying here."
	feed(room, [chest(0, line, "corpse", {})])
	await settle()
	check(shown_as(line).get("node") == rider, "which is its corpse")
	link.receive("Room.Chars.Set []")
	feed(room, [])
	await settle()

func mob_names_checks() -> void:
	var occupants: RoomOccupants = app.occupants
	var stored: Dictionary = (JsonFile.read("res://data/mobs/mobs.json") as Dictionary)["mobs"]
	var pieces: PackedStringArray = []
	var plain: Dictionary[String, int] = {}
	var plain_names: PackedStringArray = []
	var apart: PackedStringArray = []
	var asked: int = 0
	for key: String in stored:
		var names: Array = (stored[key] as Dictionary).get("names", [])
		if key.begins_with("line:"):
			continue
		asked += 1
		var name: String = key if names.is_empty() else str(names[0])
		var mob: Dictionary = occupants.corpses.mob_in({"line": "The corpse of %s is lying here." % name})
		if occupants.corpses.nameless(mob):
			pieces.append(key)
			continue
		var dead: Dictionary = RoomOccupantsBodies.dressed(occupants, mob)
		var living: Dictionary = RoomOccupantsBodies.dressed(occupants, {"name": name, "type": "npc"})
		if str(dead.get("model", "")) != str(living.get("model", "")) or dead.get("height") != living.get("height"):
			apart.append(key)
		if str(dead.get("archetype", "")).is_empty():
			var race: String = occupants.database.race_of(MobDatabase.key_of(name))
			plain[race] = int(plain.get(race, 0)) + 1
			plain_names.append(key)
	print("mobs asked: %d; the human piece: %d %s; neutral townsfolk: %d by race %s: %s" % [asked, pieces.size(), pieces, plain_names.size(), plain, ", ".join(plain_names.slice(0, 40))])
	check(asked > 800, "the mob database was read: %d" % asked)
	check(pieces.size() <= 2, "almost no mob's corpse is the human piece: %s" % str(pieces))
	check(apart.is_empty(), "every mob's corpse has the living one's body: %s" % str(apart))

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
	feed(room, [chest(0, TORCH_LINE, null, {}), chest(1, CHEST_LINE, "chest", {"open": true})])
	await settle()
	check(view.shown.size() == 1 and bool(view.shown[0]["matched"]) and view.shown[0]["node"] == prop,
		"the listed chest is the one the words placed")
	check(bool(prop.get_meta("observed", false)) and int(prop.get_meta("container_index", -1)) == 1,
		"marked observed on its node, with its place in MUME's list")
	check(view.get_node("Observed").get_child_count() == 1, "nothing is stood beside it but its ring")
	check(prop.get_node_or_null("OpenChest") != null, "known open, it is shown open")
	check(prop.transform.is_equal_approx(placed), "it stays where the words put it")
	app.body_facing = -saved_facing
	view.refresh()
	check(prop.transform.is_equal_approx(placed), "and stays there with the player turned away")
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
