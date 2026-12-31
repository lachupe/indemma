# tier: fast
extends "res://tests/test_support.gd"

# A hidden door found by `search` while it is still shut counts as found (the user, 2026-10-01): in Discovery
# mode the room panel and the exits list name it from then on, where the profile shows hidden doors only once
# found. (With the whole map shown they name every hidden door anyway: discovery_smoke.)
# The explorer with a small synthetic map and a link that pretends MUME is there: a hidden door MUME
# does not list is not found, one it lists shut is (FIX.39: MUME lists a hidden exit only once found); DiscoveryController.learn_discovery_search() records it in the profile's
# knowledge with its direction and the evidence "searched", from the room searched in and, the two ways
# being one door, from the room beyond; nothing is learnt for another character, without MUME, for a
# plain way or twice. No map file, no MMapper.
#
# What calls learn_discovery_search() is not built: MUME's line for a search that finds an exit is to be
# read in MMapper, and the user's logs hold no successful one (docs/current/hud-and-input.md, "Discovery mode").
#
#   ./run.sh --headless --script tests/found_doors_smoke.gd

var failed: bool = false
var app: Node3D

func _initialize() -> void:
	call_deferred("run")

func add_exit(map: MapCatalogue, from: String, direction: String, to: String, flags: Array = ["EXIT"],
		door_flags: Array = [], door_name: String = "") -> void:
	map.room_table.set_exit(from, direction, {"flags": flags, "door_flags": door_flags, "door_name": door_name, "outgoing": [to]})

## Rooms 1-2-3 along a cave running east: a plain way between 1 and 2, a hidden door "slab" between 2 and 3.
func small_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	for id: String in ["1", "2", "3"]:
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
			"description": "A plain chamber numbered " + id + ".", "map_position_enu": [int(id) - 1, 0, 0],
			"fields": {"terrain": ["CAVERN"]}, "exits": {}})
	add_exit(map, "1", "east", "2")
	add_exit(map, "2", "west", "1")
	add_exit(map, "2", "east", "3", ["EXIT", "DOOR"], ["HIDDEN"], "slab")
	add_exit(map, "3", "west", "2", ["EXIT", "DOOR"], ["HIDDEN"], "slab")
	return map

func panel() -> String:
	return app.hud.info.exits.text + " " + app.hud.info.doors.text

func run() -> void:
	var map: MapCatalogue = small_map()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	var link := OfflineLink.new()
	app.link = link
	root.add_child(app)
	await settle(4)
	app.profile = {"name": "Seeker", "slug": "found-doors-test-%d" % OS.get_process_id(), "mode": "explorer"}
	var overlay := MapOverlay.new()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges and ways are baked")
	app.startup_watch.finish_load(StartupWatch.load_result(map, overlay, "synthetic.xml", ""))
	await settle(4)
	app.vitals.character = "Seeker"
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	link.position_changed.emit({"serverId": 102})
	link.package_received.emit("Room.Info", {"id": 102, "exits": {"w": {"id": 101}}})
	await settle(4)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	app.update_room_details()
	check(app.body_view.body_room == "2" and app.body_view.body_confirmed and policy.found_doors_only and policy.enabled,
		"the character stands in room 2 in Discovery mode, hidden doors named only once found")
	check(not policy.way_found(map, "2", "east") and not panel().contains("east") and not panel().contains("slab") and panel().contains("west"),
		"a hidden door MUME does not list is not found, and the room panel leaves it out: '%s'" % panel())
	check(not app.discovery.learn_discovery_search("west"), "a search towards a plain way finds no hidden door")
	app.vitals.character = "Someoneelse"
	check(not app.discovery.learn_discovery_search("east") and not policy.way_found(map, "2", "east"), "another character's search is not this profile's find")
	app.vitals.character = "Seeker"
	link.attached = false
	check(not app.discovery.learn_discovery_search("east"), "nor is anything found without MUME")
	link.attached = true
	await settle(4)
	app.window.settle_now()
	var before: int = app.window.view_of("2").get_instance_id()
	var made: int = app.window.created_count
	check(app.discovery.learn_discovery_search("east"), "a search that finds the hidden exit to the east is new")
	app.discovery.refresh_discovery(false, [] as Array[String], ["2"] as Array[String])
	check(app.window.created_count == made and app.window.view_of("2").get_instance_id() == before and app.window.stale("2"),
		"the room of a found door is not built in the frame of the find, and stands until its new build is ready")
	app.window.settle_now()
	check(app.window.view_of("2").get_instance_id() != before and not app.window.stale("2") and app.window.settled(),
		"and is replaced by the new build")
	var record: Dictionary = (app.knowledge.data["exits"].get("mume:102", {}) as Dictionary).get("east", {})
	check(str(record.get("evidence", "")) == "searched" and str(record.get("door", "")) == "slab" and record.has("found")
		and record.get("targets") == ["3"], "the profile's knowledge keeps it with its direction, its name and how it was found: %s" % record)
	check(policy.way_found(map, "2", "east") and panel().contains("east") and panel().contains("slab"),
		"and the room panel names the door, still shut: '%s'" % panel())
	var listed: PackedStringArray = []
	for pair: Array in app.main_menu.exit_entries:
		listed.append(str(pair[0]))
	check(", ".join(listed).contains("East"), "Map > Go through lists it too: %s" % [listed])
	var beyond: Dictionary = (app.knowledge.data["exits"].get("mume:103", {}) as Dictionary).get("west", {})
	check(str(beyond.get("evidence", "")) == "same-door" and policy.way_found(map, "3", "west"), "the same door is found from the room beyond: %s" % beyond)
	check(not app.discovery.learn_discovery_search("east"), "found once, a second search is nothing new")
	check_eq(app.input_controller.door_word(), "slab", "the keys' door word is the found hidden door")
	check("slab" in app.main_menu.completion_words(), "Tab offers the found hidden door too")
	add_exit(map, "2", "north", "1", ["EXIT", "DOOR"], [], "gate")
	BakedFixture.rooms(map, overlay)
	check_eq(BakedFixture.ways(map, overlay), "", "the changed map's rooms, edges and ways are baked again")
	policy._exits.clear()
	app.session_controller.update_facts()
	app.hud.doors.refresh()
	check(str(app.hud.doors.door().get("dir", "")) == "north" and app.input_controller.door_word() == "gate"
		and app.hud.orders.door_word() == "gate", "$door is the door row's current door, by its name: '%s'" % app.input_controller.door_word())
	map.room_table.drop_exit("2", "north")
	BakedFixture.rooms(map, overlay)
	check_eq(BakedFixture.ways(map, overlay), "", "the changed map's rooms, edges and ways are baked again")
	policy._exits.clear()
	app.session_controller.update_facts()
	app.hud.doors.refresh()
	add_exit(map, "2", "down", "1", ["EXIT", "DOOR"], ["HIDDEN"], "trapdoor")
	BakedFixture.rooms(map, overlay)
	check_eq(BakedFixture.ways(map, overlay), "", "the changed map's rooms, edges and ways are baked again")
	policy._exits.clear()
	link.package_received.emit("Room.Info", {"id": 102, "exits": {"w": {"id": 101}, "d": {"id": 101, "name": "trapdoor", "flags": ["closed"]}}})
	await settle(4)
	app.update_room_details()
	var listed_down: Dictionary = (app.knowledge.data["exits"].get("mume:102", {}) as Dictionary).get("down", {})
	check(policy.way_found(map, "2", "down") and str(listed_down.get("evidence", "")) == "listed" and panel().contains("down"),
		"a hidden door MUME lists shut is found, evidence 'listed', and named in the room panel: %s, '%s'" % [listed_down, panel()])
	policy.configure(map, app.knowledge.data, true)
	policy.found_doors_only = true
	check(policy.way_found(map, "2", "east") and policy.exit_said(map, "2", "east"), "the find is the profile's, read back from its knowledge")
	app.queue_free()
	await settle(4)
	if not failed:
		print("PASS: a hidden door found by search while shut is recorded with its direction and named in the room panel and the exits list, from both sides, for the profile's own character with MUME there, named by the keys and offered by Tab")
	end_test(1 if failed else 0)
