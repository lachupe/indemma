# tier: parked
extends "res://tests/test_support.gd"

# The containers MUME lists in the body's room, as the explorer draws them and offers them in the
# room menu. MMapper.Room.Contents and MMapper.Room.Container frames go through a fake link into the
# real explorer with a map loaded, and the checks are on what comes out: a chest drawn apart from
# the pile, which stops naming it; placed ahead of the player where no prop of the room's words is
# it, and that prop used where one is, marked observed on its node only, with nothing written to
# the overlay; its state shown by its model -- the open chest, a padlock, dark iron -- and by a
# ring that fades with distance and dims when empty; the room menu's items, disabled where the
# state makes them pointless, and the commands they send with MUME's N.keyword targets; the name
# heading the group as a labelled separator; for two corpses and a chest looked into, a Get for
# everything and for each thing inside ("get all 2.corpse", "get sword 2.corpse"), sent through the
# explorer's send path with the figure's "interact" asked for; none for a chest only the words
# name; a chest of the words behind the player stood ahead of them while listed; and contents that
# survive the move they arrived around.
#
#   ./run.sh --headless --script tests/containers_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")
const ContainerView = preload("res://src/runtime/features/container_view.gd")

const CHEST_LINE: String = "A wooden chest stands in the corner."
const TORCH_LINE: String = "A large torch lies here among the dust."
const STONE_LINE: String = "A large stone chest is here."

## A room as loot_slot() reads it: only its places.
class FakeRoom extends Node3D:
	var anchors: Dictionary = {}

var app: Node3D
var link := OfflineLink.new()
var view: Node3D
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	static_checks()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	await settle()
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	if app.catalogue == null:
		check(false, "the map loads")
		end_test(1)
		return
	await settle()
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
	await matched_checks()
	check(JSON.stringify(app.overlay.data) == before, "nothing observed was written to the overlay")
	await forget_checks()

	if failed:
		print("containers smoke FAILED")
		end_test(1)
		return
	print("containers smoke OK")
	end_test(0)

## What needs no map: the vocabulary, the ring's fade, the menu's items, the loot spot.
func static_checks() -> void:
	check(not "chest" in TownKit.INDOOR_PROPS, "random town dressing sets down no chest")
	check("quaternius-items" in NatureKit.path_of("chest") and NatureKit.mesh("chest") != null,
		"a chest from the room's words is the iron-banded chest")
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
	# Looked into: a Get for each thing inside, named as MUME counts them.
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
	var first: Dictionary = probe.loot_slot(room, none, 0)
	var second: Dictionary = probe.loot_slot(room, none, 1)
	check((first["position"] as Vector3).is_equal_approx(Vector3(2.0, 0.0, -3.0)), "a hand's loot spot is where it stands")
	check((second["position"] as Vector3).distance_to(first["position"]) > 1.0, "and a second container stands beside it")
	probe.free()
	room.free()

## An object as MMapper.Room.Contents lists it.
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

## Sends MMapper.Room.Contents for a room of the map, as MMapper writes it.
func feed(room: String, objects: Array, entered: bool = true) -> void:
	var payload: Dictionary = {"seen": true, "entered": entered, "objects": objects}
	var server: String = str(app.catalogue.rooms[room].get("server_id", ""))
	if server.is_valid_int():
		payload["serverId"] = int(server)
	link.receive("MMapper.Room.Contents " + JSON.stringify(payload))

func go(room: String) -> void:
	# As MMapper's position puts the body (SessionController.apply_remote_position()): confirmed, so its room is observed
	# (FIX.464: a body the explorer alone sent, a spirit, observes nothing).
	app.body_view.confirm_body(true)
	app.navigator.confirm_room(room, true)
	app.session_controller.update_body_look()
	for i: int in range(200):
		await process_frame
		if app.window.views.has(room) and app.window.views[room].has_node("Props") or i > 60 and app.window.views.has(room):
			break
	await settle()

## Rooms of the map with no chest among the words, and rooms whose saved contents hold the chest
## line and whose built props hold that chest.
func plain_room() -> String:
	for id: String in app.catalogue.rooms:
		if app.catalogue.field(id, "contents").strip_edges().is_empty() and not "chest" in app.overlay.room_props(app.catalogue, id) \
				and not MapPresentation.is_deathtrap(app.catalogue, id):
			return id
	return ""

func chest_rooms() -> Array[String]:
	var result: Array[String] = []
	for id: String in app.catalogue.rooms:
		if CHEST_LINE.to_lower() in app.catalogue.field(id, "contents").to_lower() and not MapPresentation.is_deathtrap(app.catalogue, id):
			result.append(id)
	return result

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
		# Inside the room as it is drawn: its own rectangle, which a room the map sizes larger than a cell stretches
		# (window.placement(), its size included), not one cell about its middle.
		var within: Vector3 = app.window.placement(room).affine_inverse() * (app.window.global_transform.affine_inverse() * node.global_position)
		check(absf(within.x) <= Grid.SIZE / 2 and absf(within.z) <= Grid.SIZE / 2, "and inside the room: %s in %s" % [within, room])
		var ring: MeshInstance3D = record["ring"]
		var material: StandardMaterial3D = ring.material_override
		check(material.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and material.blend_mode == BaseMaterial3D.BLEND_MODE_ADD,
			"its ring is unshaded and added, so it darkens nothing")
		check(not material.albedo_color.is_equal_approx(Color(SelectionMarker.COLOUR, material.albedo_color.a)), "and is not the editor's gold")
	var plain: Dictionary = view.shown[0]
	var stone: Dictionary = view.shown[1]
	check((plain["node"] as Node3D).get_node("Chest").mesh == ContainerView.model_mesh("Chest_Closed"), "nothing known: a closed chest")
	check(plain["padlock"] == null, "with no padlock")
	check(stone["padlock"] != null and not bool((stone["padlock"] as Node).get_meta("pickproof")), "known locked: a padlock")
	check((plain["node"] as Node3D).global_position.distance_to((stone["node"] as Node3D).global_position) > 0.9, "two chests do not stand in one place")

	# FEAT.125: the shipped right click on a chest is its examine (play:Right on item), and no menu opens.
	var point: Vector2 = aim(stone["node"])
	app.room_menu.show_room_context(point)
	check(link.sent.back() == "examine 2.chest" and not app.room_context.visible,
		"a right click on the chest examines it, no menu: " + str(link.sent))
	# The menu, through the explorer: a player who unbinds Right on item gets the room menu there (as thing_card_smoke
	# reads it), and so it is for the rest of this test.
	# Unbound as #unbind leaves it (an empty entry over the shipped one), and the Bindings laid again as the game lays them
	# after a change (CommandRunner.lay_bindings()): the resolver reads its laid table, not the profile.
	(app.commands.engine.core as InputProfile).bindings[InputBindings.PLAY + "|Right on item"] = ""
	app.commands.lay_bindings(app.commands.bindings().preset)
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
	# Without MMapper's target the keyword is counted in MUME's order.
	view.contents.objects[2]["target"] = null
	check(view.target_of(2) == "2.chest", "a target counted from the list")

	# A reply, then the contents that carry what it showed.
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
	check(stone["padlock"] != null and bool((stone["padlock"] as Node).get_meta("pickproof"))
		and ((stone["padlock"] as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.is_equal_approx(ContainerView.DARK_IRON),
		"pickproof: the padlock in dark iron")
	check("A wooden chest stands in the corner (open, empty)" in app.room_objects.items, "the room panel says open and empty")

## A figure that dies in the body's room: the corpse MUME then lists lies where it fell, says whose it
## is, and keeps that place (TODO FIX.138).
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
	# As in the live test of 2026-10-03 (archive: tasks/live-test-2026-10-03 (git tag docs-archive-2026-10-21), 11:13:28.828): out of the
	# list, and the death 3 ms after it.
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
	# It is not given a place of its own on the floor: a chest listed with it stands elsewhere.
	feed(room, [chest(0, corpse_line, "corpse", {}), chest(1, CHEST_LINE, "chest", {})])
	await settle()
	check(view.shown.size() == 2, "and the chest beside it: %d" % view.shown.size())
	if view.shown.size() == 2:
		check((view.shown[0]["node"] as Node3D).global_position.distance_to(
			(view.shown[1]["node"] as Node3D).global_position) > 0.9, "the chest has a place of its own")
	# The body is gone in a moment, and MUME lists the corpse still: it stays where it fell.
	await create_timer(RoomOccupants.DEAD_LINGER_SECONDS + RoomOccupants.UNSEEN_FADE_SECONDS + 0.2).timeout
	check(not is_instance_valid(fowl) or fowl.is_queued_for_deletion(), "and the rooster's body is gone")
	check(view.shown.size() == 2 and flat_away((view.shown[0]["node"] as Node3D).global_position, where) < 0.05,
		"the corpse still lies where the rooster fell")
	# A whole Set of the room -- as a room display makes of it -- lays the figures out afresh and
	# forgets the death, and the corpse keeps the place it was given.
	app.occupants._corpses.clear()
	view.refresh()
	await settle()
	check(view.shown.size() == 2 and flat_away((view.shown[0]["node"] as Node3D).global_position, where) < 0.05,
		"and after the room was laid out afresh, still")
	# The man dies too, and the room display that lists his corpse first sends a whole Set of the room
	# (a `look`): the Set lays the crowd out afresh, and his corpse still lies where he fell.
	if not app.occupants.views.has(4):
		check(false, "the man still stands in the room")
		return
	var man_at: Vector3 = (app.occupants.views[4] as EntityView).global_position
	link.receive("Room.Chars.Remove 4")
	link.receive('MMapper.Combat.Event {"actor":"A man","kind":"death","text":"A man is dead! R.I.P."}')
	await settle()
	# A `look`: MUME's room display (Room.Info) makes the next Set the room's reset (RoomChars.apply_set()).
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

## A kill with no room listing after it (FIX.187), as the user's live capture had the badger on the Road to Fornost
## (captures/live/all-2026-10-14-230826.log, 23:27:18-23:27:45): stunned, the room's Set emptied before the death
## line, and no MMapper.Room.Contents until the room was entered again. The badger lies where it fell past its
## moment; the listing that comes draws its corpse there, once, and the figure gives way to it. Stepping out and
## back, the corpse listed again still lies where it fell.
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
	# Out to the next room and back (Navigator.place_people() forgets per room): where it fell is still known.
	var none: Array[Vector3] = []
	app.occupants.forget_corpses("elsewhere")
	check(app.occupants.corpse_of(line, none).is_empty(), "in another room no badger's corpse is known")
	app.occupants.forget_corpses(room)
	var back: Dictionary = app.occupants.corpse_of(line, none)
	check(not back.is_empty() and flat_away(Vector3(back["place"]), where) < 0.05,
		"back in the room, the badger's corpse is known where it fell: %s" % str(back))

## How far `at` is from `where` across the floor, where the corpse's own height says nothing.
static func flat_away(at: Vector3, where: Vector3) -> float:
	return Vector2(at.x - where.x, at.z - where.z).length()

## MMapper.Room.Contents comes after the move it belongs to, except when a position is applied late;
## either way the objects stand in the room they name, and only there.
## Two corpses and a chest in the body's room, looked into: the menus of each, with the right
## numbered keywords, and the commands going out through the explorer with the figure's reach.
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
	# What a look into the second corpse showed (MMapper.Char.Container, where "here"), and a look
	# into the chest that MMapper paired with its object (MMapper.Room.Container).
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

	# The first corpse: nothing known inside, so only Get everything.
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

	# The second: numbered, with a Get for each thing inside.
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

	# The chest, looked into through MMapper.Room.Container.
	app.room_menu.show_room_context(aim(view.shown[2]["node"]))
	check(item_index(app.room_context, "Get a gold ring") >= 0, "the chest's menu lists its ring")
	app.room_menu.on_context_item(ContainerView.ID_ITEMS)
	check(link.sent.back() == "get ring chest", "Get a gold ring: " + str(link.sent.back()))
	app.room_context.hide()

	# MUME's answer: something moved, so what was seen inside is no longer known.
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
	# The contents of the room moved into arrive before the explorer applies the move.
	feed(next, [chest(0, CHEST_LINE, "chest", {})])
	await settle()
	check(view.shown.is_empty(), "contents for another room are not drawn where the body is")
	await go(next)
	check(app.room_objects.items.size() == 1, "the move into the room they name keeps them")
	check(view.shown.size() == 1, "and draws them there")
	# The usual order: the move, then the contents.
	await go(first)
	check(app.room_objects.items.is_empty() and view.shown.is_empty(), "moving on leaves the last room's objects behind")
	feed(first, [chest(0, TORCH_LINE, null, {})])
	await settle()
	check(app.room_objects.items.size() == 1 and view.shown.is_empty(), "and the next contents fill the floor")

func matched_checks() -> void:
	var room: String = ""
	var prop: Node3D = null
	var evidence: String = "contents: " + RoomWords.normalize(CHEST_LINE)
	# The props layer holds the readings' props, not what a contents line names (FEAT.126), so the chest a contents line names is a
	# hand prop here: what is checked is that an observed container finds the built prop of its line, whoever put it there.
	var first: String = chest_rooms()[0]
	var was: Variant = (app.overlay.data["rooms"][first] as Dictionary).duplicate(true) if app.overlay.data["rooms"].has(first) else null
	var entry: Dictionary = (app.overlay.data["rooms"].get(first, {}) as Dictionary).duplicate(true)
	entry["hand"] = [{"prop": "chest", "origin": "words", "evidence": evidence}]
	app.overlay.data["rooms"][first] = entry
	app.overlay.forget_resolved()
	for id: String in chest_rooms().slice(0, 12):
		await go(id)
		var built: Node3D = app.window.views.get(id)
		if built == null or not built.has_node("Props"):
			continue
		for child: Node in built.get_node("Props").get_children():
			if str(child.get_meta("evidence", "")) == evidence:
				room = id
				prop = child
				break
		if prop != null:
			break
	# The hand prop was the test's, not the overlay's: put the room's entry back as it was.
	var kept: Variant = was
	if kept == null:
		app.overlay.data["rooms"].erase(first)
	else:
		app.overlay.data["rooms"][first] = kept
	app.overlay.forget_resolved()
	check(prop != null, "a room whose words hold the wooden chest, built with it")
	if prop == null:
		return
	var pieces: int = prop.get_child_count()
	var placed: Transform3D = prop.transform
	# Only the words name it: no items in the room menu.
	feed(room, [chest(0, TORCH_LINE, null, {})])
	await settle()
	check(view.shown.is_empty(), "a chest only the words name is not drawn as observed")
	var point: Vector2 = aim(prop)
	check(view.context_items(point, room).is_empty(), "and has nothing in the room menu")
	app.room_menu.show_room_context(point)
	check(item_index(app.room_context, "Look in") < 0, "the explorer's menu shows none either")
	app.room_context.hide()

	feed(room, [chest(0, TORCH_LINE, null, {}), chest(1, CHEST_LINE, "chest", {"open": true})])
	await settle()
	check(view.shown.size() == 1 and bool(view.shown[0]["matched"]) and view.shown[0]["node"] == prop,
		"the listed chest is the one the words placed")
	check(bool(prop.get_meta("observed", false)) and int(prop.get_meta("container_index", -1)) == 1,
		"marked observed on its node, with its place in MUME's list")
	check(view.get_node("Observed").get_child_count() == 1, "nothing is stood beside it but its ring")
	check(prop.get_node_or_null("OpenChest") != null, "known open, it is shown open")
	var sight: Array[Vector3] = view._viewpoint(app.window.views[room])
	var moved: bool = not prop.transform.is_equal_approx(placed)
	print("the words' chest was %s" % ("stood ahead of the player" if moved else "already in view"))
	check(not ContainerView.behind(sight[0], sight[1], app.window.views[room].to_local(prop.global_position)),
		"it does not stand behind the player")
	# The player turned away from it: it is stood ahead of them while listed, and the editor still
	# takes it for where the words put it.
	var built: Node3D = app.window.views[room]
	var saved_facing: Vector3 = app.body_facing
	var towards: Vector3 = built.to_local(prop.global_position) - sight[0]
	towards.y = 0.0
	app.body_facing = built.global_basis * (-towards.normalized() if towards.length() > 0.01 else Vector3(0, 0, 1))
	view.refresh()
	sight = view._viewpoint(built)
	check(not prop.transform.is_equal_approx(placed), "turned away from the words' chest, the player finds it stood ahead")
	check(not ContainerView.behind(sight[0], sight[1], built.to_local(prop.global_position)), "no longer behind them")
	check(prop.get_node_or_null("OpenChest") != null and view.shown[0]["node"] == prop, "still the same chest, still open")
	var authored := Node3D.new()
	authored.transform = placed
	check(OverlayEditor.placement_of(prop) == OverlayEditor.placement_of(authored),
		"and the editor takes it for where it was authored")
	authored.free()
	app.body_facing = saved_facing
	view.refresh()
	check(prop.transform.is_equal_approx(placed) or moved, "facing it again, it is back where the words put it")
	check(not view.context_items(aim(prop), room).is_empty(), "and it has the menu's items")
	check(str(app.overlay.room_items(app.catalogue, room).filter(func(item: Dictionary) -> bool: return item.has("observed"))) == "[]",
		"the overlay's items know nothing of it")
	feed(room, [chest(0, TORCH_LINE, null, {})])
	await settle()
	check(not prop.has_meta("observed") and prop.get_node_or_null("OpenChest") == null and prop.get_child_count() == pieces
		and prop.transform.is_equal_approx(placed), "once it is not listed the prop is as the words built it, where they put it")

func forget_checks() -> void:
	feed(app.body_view.body_room, [chest(0, CHEST_LINE, "chest", {})])
	await settle()
	app.session_controller.on_link_state("disconnected")
	await settle()
	check(view.shown.is_empty() and app.room_objects.items.is_empty() and not app.room_objects.from_contents,
		"nothing observed outlives the link")

## Points the camera at a node and gives the point on screen over its middle.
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
