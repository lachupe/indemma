# tier: map
extends "res://tests/test_support.gd"

# Discovery mode (Map > Discovery mode; docs/current/hud-and-input.md, "Discovery mode").
#
#   ./run.sh --headless --script tests/discovery_smoke.gd -- --map=/path/to/arda.xml
#
# On a small map made here: only rooms entered are mapped; the eyes see an ordinary corridor and stop
# at a secret door, which is a plain closed side with no name, no road and no warning until it is seen
# open or walked through; nothing seen is mapped or saved; the minimap and the distant map show only
# what was entered -- a batch built with the mode off is fogged when it comes on, and a road through a
# secret door is gone from its side -- and a deathtrap, a one-way exit and a way in with no return say
# nothing of a room not entered; exit lines join only rooms entered. Through the explorer: a position
# alone discovers nothing; Room.Info with it does; the eyes' rooms go before the map's first frame; a
# hidden flag alone finds nothing, a door seen open does, from both sides, without mapping the room
# beyond; the menu toggle shows the whole map and back, keeping what was found while off; another
# character's word counts for nothing; the Exits menu, the search and the panel name no room not
# entered; the map opens offline in the room entered last. On the map given: a local space's model
# stands once its way in is known, and not through a secret door still to find.

const MapSource = preload("res://tests/map_source.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")

var failed: bool = false
var app: Node3D

func _initialize() -> void: call_deferred("run")

func add_exit(map: MapCatalogue, from: String, direction: String, to: String, flags: Array = ["EXIT"],
		door_flags: Array = [], door_name: String = "") -> void:
	map.rooms[from]["exits"][direction] = {"flags": flags, "door_flags": door_flags, "door_name": door_name,
		"outgoing": [to]}

## Rooms 1-2-3-4 along a cave running east, a secret door named "slab" between 2 and 3 with a trail
## through it; 5 north of 1 a deathtrap; 6 south of 1, entered one way; 7 west of 1, coming in to it
## with no way back; 8 far off to the east, tied to 4 by a long way both ways.
func small_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var places: Dictionary = {"1": [0, 0], "2": [1, 0], "3": [2, 0], "4": [3, 0], "5": [0, 1], "6": [0, -1],
		"7": [-1, 0], "8": [8, 4]}
	for id: String in places:
		var fields: Dictionary = {"terrain": ["CAVERN"]}
		if id == "5":
			fields["loadflag"] = ["DEATHTRAP"]
		map.index_room({"room_id": id, "server_id": str(100 + int(id)), "name": "Room " + id,
			"description": "A plain chamber numbered " + id + ".", "map_position_enu": [places[id][0], places[id][1], 0],
			"fields": fields, "exits": {}})
	for pair: Array in [["1", "east", "2"], ["2", "west", "1"], ["3", "east", "4"], ["4", "west", "3"]]:
		add_exit(map, pair[0], pair[1], pair[2])
	add_exit(map, "2", "east", "3", ["EXIT", "DOOR", "ROAD"], ["HIDDEN"], "slab")
	add_exit(map, "3", "west", "2", ["EXIT", "DOOR", "ROAD"], ["HIDDEN"], "slab")
	add_exit(map, "1", "north", "5")
	add_exit(map, "1", "south", "6")
	add_exit(map, "7", "east", "1")
	add_exit(map, "4", "north", "8")
	add_exit(map, "8", "south", "4")
	return map

func visit(knowledge: ProfileKnowledge, map: MapCatalogue, ids: Array) -> void:
	for id: String in ids:
		knowledge.record_visit(map, id, "live")

## Whether the distant map fogs a room. Read from its own record: a headless run keeps no instance data
## to read back.
func hidden_slot(horizon: MapHorizon, id: String) -> bool:
	return horizon.indices.has(id) and horizon.fogged.has(id)

## The road widths the distant map gives a room with a road through a secret door, by side.
func secret_road(horizon: MapHorizon, map: MapCatalogue, id: String) -> Color:
	var full: Dictionary = horizon._record.get("secret_roads", {})
	return MapHorizon.known_roads(map, id, full[id]) if full.has(id) else Color(-1, -1, -1, -1)

func run() -> void:
	policy_checks()
	await explorer_checks()
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	await space_checks(map_path)
	if not failed:
		print("PASS: discovery visibility, secrets, hints, maps, exit lines, toggle, evidence and local spaces")
	end_test(1 if failed else 0)

func policy_checks() -> void:
	var map: MapCatalogue = small_map()
	var overlay := MapOverlay.new()
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	visit(knowledge, map, ["1"])
	map.discovery.configure(map, knowledge.data, true)
	check(map.mapped("1") and not map.mapped("2"), "only rooms entered are mapped")
	map.discovery.look(map, "1", true, func(_id: String, _dir: String) -> bool: return false)
	check(map.drawn("2") and not map.drawn("3") and not map.drawn("4"), "the eyes see the corridor and stop at the secret door")
	check(not map.mapped("2") and knowledge.room_count() == 1, "what the eyes see is not discovered")
	check(map.exits_of("2").get("east", {}).is_empty(), "a secret door not found is not an exit")
	check(MapPresentation.door_name(map, "2", "east").is_empty() and MapPresentation.door_entry(map, "2", 2).is_empty(),
		"a secret door not found has no name")
	var secret: Dictionary = MapPresentation.boundary(map, overlay, "2", 2)
	var blank: Dictionary = MapPresentation.boundary(map, overlay, "4", 2)
	check(not secret["opening"] and not secret["door"] and secret["kind"] == blank["kind"],
		"a secret door not found is the side a room with no way out has: %s, %s" % [secret, blank])
	check(not MapPresentation.roads(map, overlay, "2").has("east"), "no road runs through a secret door not found")
	check(MapPresentation.exit_warning(map, "2", "east").is_empty(), "a secret door not found warns of nothing")
	# What a way out says of the room beyond, only for a room entered.
	# A deathtrap is warned of at a way out of a room entered while "Show deathtraps anyway" is on (FEAT.9's option, on
	# as shipped; FEAT.11's death post), and not with it off; the room panel names it only once known either way.
	check(MapPresentation.exit_warning(map, "1", "north") == "DEATH" and not "deathtrap" in MapPresentation.exit_flag_words(map, "1", "north"),
		"deathtraps anyway: a deathtrap not entered is warned of at the room entered, and not named in the panel")
	map.discovery.deathtraps_anyway = false
	check(MapPresentation.exit_warning(map, "1", "north").is_empty(), "with the option off a deathtrap not entered is not warned of")
	map.discovery.deathtraps_anyway = true
	check(MapPresentation.exit_warning(map, "1", "south").is_empty() and not "oneway" in MapPresentation.exit_flag_words(map, "1", "south"),
		"a one-way exit into a room not entered is not marked")
	check(MapPresentation.exit_warning(map, "1", "west").is_empty(), "no return is not told from a room not entered")
	var mini := Minimap.new()
	mini.show_map(map, overlay)
	check(mini.drawn(Vector3i(1, 0, 0)).is_empty(), "a room the eyes see stays off the minimap")
	check(not mini.one_ways("1")[3], "the minimap marks no one-way exit into a room not entered")
	map.discovery.look(map, "1", false, func(_id: String, _dir: String) -> bool: return false)
	check(not map.drawn("2"), "from the map camera the eyes see nothing")
	# The distant map: built with the mode off, then fogged when it comes on, never rebuilt for it.
	map.discovery.configure(map, knowledge.data, false)
	# With the mode off the whole map is shown, and the room panel and the exits list name every exit the map
	# knows, hidden doors too, whatever the profile's "only once found" says (the user, 2026-10-01).
	check(map.discovery.exit_said(map, "2", "east"), "the mode off names every exit, the hidden door too")
	map.discovery.found_doors_only = true
	check(map.discovery.exit_said(map, "2", "east") and map.discovery.exit_said(map, "3", "west")
		and map.discovery.exit_said(map, "2", "west") and not map.discovery.secret_found("2", "east"),
		"with the mode off 'hidden doors only once found' hides nothing: the hidden door is named, found or not")
	check(not map.exits_of("2").get("east", {}).is_empty(), "as the map itself, drawn whole, has it")
	var horizon := MapHorizon.new()
	horizon.build_level(map, overlay, "1", Vector3i.ZERO)
	check(not hidden_slot(horizon, "4"), "with the mode off the distant map draws every room")
	var road_off: float = secret_road(horizon, map, "2")[2]
	map.discovery.configure(map, knowledge.data, true)
	check(not map.discovery.exit_said(map, "2", "east") and not map.discovery.exit_said(map, "3", "west") and map.discovery.exit_said(map, "2", "west"),
		"with the mode on and hidden doors only once found, a hidden door not found is not named, from either side; a plain way is")
	map.discovery.found_doors_only = false
	check(map.discovery.exit_said(map, "2", "east"), "and with that switch off it is")
	map.discovery.found_doors_only = true
	horizon.built = true
	horizon.build_level(map, overlay, "1", Vector3i.ZERO)
	check(horizon.indices.size() == 7 and hidden_slot(horizon, "4") and not hidden_slot(horizon, "1"),
		"the batch kept from before is fogged where nothing was entered")
	check(horizon.minimum.is_equal_approx(Vector3(-8, 0, -8)) and horizon.maximum.is_equal_approx(Vector3(8, 0, 8))
		and horizon.full_maximum.x > 100.0, "the whole-map view frames what was entered, the camera the whole level")
	visit(knowledge, map, ["2"])
	map.discovery.visit("2")
	horizon.apply_discovery(map)
	check(not hidden_slot(horizon, "2") and road_off > 0.0 and secret_road(horizon, map, "2")[2] == 0.0,
		"a room entered shows on the distant map, without its road through the secret door")
	# Exit lines join only rooms entered.
	var lines := preload("res://src/runtime/world/exit_lines.gd").new()
	lines._catalogue = map
	check(lines.shown_jumps("4").is_empty(), "no exit line leaves a room not entered")
	visit(knowledge, map, ["4"])
	map.discovery.visit("4")
	check(lines.shown_jumps("4").is_empty(), "no exit line leads to a room not entered")
	visit(knowledge, map, ["8"])
	map.discovery.visit("8")
	check(lines.shown_jumps("4").size() == 1, "an exit line joins two rooms entered")
	# Entered, the room beyond says what it is.
	visit(knowledge, map, ["5", "6", "7"])
	for id: String in ["5", "6", "7"]:
		map.discovery.visit(id)
	check(MapPresentation.exit_warning(map, "1", "north") == "DEATH", "a deathtrap entered is warned of")
	check(MapPresentation.exit_warning(map, "1", "south") == "ONE WAY", "a one-way exit into a room entered is marked")
	check(MapPresentation.exit_warning(map, "1", "west") == "NO RETURN", "no return is told once the room is entered")
	# Found, a secret door is a door, and its road runs through it.
	knowledge.record_secret(map, "2", "east", "observed-open")
	map.discovery.learn("2", "east")
	check(map.discovery.secret_found("2", "east") and map.discovery.exit_said(map, "2", "east") and not map.discovery.exit_said(map, "3", "west"),
		"found, the hidden door is named on the side it was found from")
	map.discovery.found_doors_only = false
	horizon.apply_discovery(map)
	check(MapPresentation.boundary(map, overlay, "2", 2)["door"] and MapPresentation.door_name(map, "2", "east") == "slab",
		"a secret door found is a named door")
	check(secret_road(horizon, map, "2")[2] > 0.0, "a road runs through a secret door found")
	# Knowledge is kept in the file with what a newer client added, and the mode off grants nothing.
	var folder: String = OS.get_user_data_dir().path_join("discovery-smoke-%d" % OS.get_process_id())
	knowledge.path = folder.path_join("knowledge.json")
	knowledge.persist = true
	knowledge.data["future"] = {"kept": true}
	check(knowledge.flush() == OK, "knowledge saved")
	var reread := ProfileKnowledge.new()
	reread.open(folder, false)
	check(reread.data.get("future", {}).get("kept", false) and reread.data["exits"].has("mume:102"),
		"what was found and what a newer client added survive a restart")
	reread.free()
	DirAccess.remove_absolute(knowledge.path)
	DirAccess.remove_absolute(folder)
	map.discovery.configure(map, knowledge.data, false)
	check(map.mapped("3") and not map.exits_of("3").get("west", {}).is_empty(), "with the mode off the whole map shows")
	map.discovery.configure(map, reread_rooms(knowledge), true)
	check(not map.mapped("3") and map.mapped("2"), "the mode switched off and on grants nothing")
	mini.free()
	horizon.free()
	lines.free()
	knowledge.free()

func reread_rooms(knowledge: ProfileKnowledge) -> Dictionary:
	return knowledge.data

func explorer_checks() -> void:
	var map: MapCatalogue = small_map()
	# The secret door's way as the bake's "sides" rows give it (FIX.794: WayObject draws every side's leaf, cover and name; this made-up
	# map has no bake): a slab, both faces secret.
	var slab_row: Dictionary = WayFixture.row_between("2", 2, "3", {"kind": "slab", "material": "stone"}, true, 1.4, 2.4, 0.6, true)
	WayRecords.sides(map)[str(slab_row["key"])] = slab_row
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.link.free()
	var link := OfflineLink.new()
	app.link = link
	root.add_child(app)
	# The map editor's commands are a developer's (FEAT.77).
	app.hud.menu.registry.set_developer(true)
	await settle(4)
	app.profile = {"name": "Explorer", "character": "Explorer", "slug": "discovery-test", "mode": "explorer"}
	app.startup_watch.finish_load({"catalogue": map, "overlay": MapOverlay.new(), "map_path": "synthetic.xml", "overlay_path": "", "stale": {}, "landmarks": LandmarkRegistry.read()})
	await settle(4)
	check(app.window.views.is_empty() and app.hud.info.title.text == "Undiscovered",
		"with nothing discovered the map waits over the land: %s" % app.hud.info.title.text)
	app.vitals.character = "Explorer"
	link.session_state_changed.emit({"upstream": "connected", "role": "driving", "echo": true})
	link.position_changed.emit({"serverId": 101})
	await settle(4)
	check(app.knowledge.room_count() == 0 and app.window.views.is_empty(), "a position alone discovers nothing")
	link.package_received.emit("Room.Info", {"id": 101, "exits": {"e": {"id": 102}}})
	link.position_changed.emit({"serverId": 101})
	await settle(4)
	check(app.knowledge.room_count() == 1 and map.mapped("1") and app.window.views.has("1"), "Room.Info with the position discovers the room")
	# The Exits menu and the panel name no room not entered, and count none.
	var labels: Array[String] = menu_labels("Minimap/Map/Go through")
	check("East" in labels and not labels.any(func(text: String) -> bool: return "Room 2" in text),
		"the Exits menu lists the way east, not the room: %s" % [labels])
	check(not labels.any(func(text: String) -> bool: return "DEATHTRAP" in text), "the Exits menu warns of no deathtrap not entered")
	app.camera_controller.set_first_person(true)
	await settle(4)
	app.window.build_all_pending()
	check(app.window.views.has("2") and not app.window.views.has("3"), "the eyes see the corridor and not past the secret door")
	check(app.hud.minimap.drawn(Vector3i(1, 0, 0)).is_empty(), "a room the eyes see stays off the minimap")
	app.camera_controller.set_first_person(false)
	check(not app.window.views.has("2"), "back at the map the eyes' rooms are gone at once")
	link.package_received.emit("Room.Info", {"id": 102, "exits": {"e": {"id": 103, "name": "slab", "flags": ["hidden", "closed"]}, "w": {"id": 101}}})
	link.position_changed.emit({"serverId": 102})
	await settle(4)
	check(map.mapped("2") and map.discovery.secret_unknown(map, "2", "east"), "a hidden flag alone finds nothing")
	app.navigator.step_target("2", "east")
	check(app.contexts.ui.notice() == "No mapped exit east.", "a secret door not found says what a wall says: %s" % app.contexts.ui.notice())
	# Search: the rooms discovered, and what it found stays as more is discovered.
	app.search.text = "Room"
	app.main_menu.find_rooms()
	check(app.results.item_count == 2, "the search finds only rooms discovered: %d" % app.results.item_count)
	link.package_received.emit("Room.UpdateExits", {"e": {"id": 103, "name": "slab", "flags": ["hidden"]}})
	link.package_received.emit("Room.UpdateExits", {"e": false})
	await settle(4)
	check(not map.discovery.secret_unknown(map, "2", "east") and not map.mapped("3"),
		"a secret door seen open is found, without mapping the room beyond")
	check(not map.discovery.secret_unknown(map, "3", "west"), "the same door is found from the room beyond")
	check(app.results.item_count == 2, "what the search found stays")
	# A door with its leaf, and its name over it with a ◇ (the user, 2026-09-30).
	var found_ways: Array[WayObject] = WayObject.of_view(app.window.views["2"]) if app.window.views.has("2") else ([] as Array[WayObject])
	check(found_ways.any(func(way: WayObject) -> bool: return way.direction() == "east" and way.shown == WayObject.LEAF and way.find_child(WayObject.COVER_NODE, true, false) == null)
		and labels_of(app.window.views["2"]).any(func(text: String) -> bool: return text == "◇ slab"),
		"the secret door found is drawn with its name at once: %s" % [labels_of(app.window.views.get("2"))])
	app.discovery.toggle_discovery()
	await settle(4)
	check(map.mapped("4") and not app.discovery.discovery_enabled(), "the menu toggle shows the whole map")
	link.package_received.emit("Room.Info", {"id": 103, "exits": {}})
	link.position_changed.emit({"serverId": 103})
	await settle(4)
	app.discovery.toggle_discovery()
	await settle(4)
	check(map.mapped("3") and not map.mapped("4") and app.discovery.discovery_enabled(), "a room entered with the mode off is kept when it comes on")
	check(app.window.horizon.fogged.has("4") and not app.window.horizon.fogged.has("3"), "the distant map follows the toggle")
	app.vitals.character = "Someoneelse"
	link.package_received.emit("Room.Info", {"id": 104, "exits": {}})
	link.position_changed.emit({"serverId": 104})
	await settle(4)
	check(not map.mapped("4"), "another character's word discovers nothing")
	var found: bool = false
	var popup: PopupMenu = app.hud.menu.popup_of("Minimap/Map")
	for i: int in range(popup.item_count):
		if popup.get_item_text(i) == "Discovery mode":
			found = true
			check(popup.is_item_checkable(i) and popup.get_item_accelerator(i) == 0, "the toggle is a check item with no key")
	check(found, "Map > Discovery mode is in the menu")
	# Offline, the map opens in the room discovered last.
	link.attached = false
	link.session_state_changed.emit({"upstream": "disconnected", "role": "observing", "echo": true})
	app.knowledge.data["rooms"]["mume:102"]["last"] = 4000000000
	app.last_remote_position = {}
	app.startup_watch.finish_load({"catalogue": map, "overlay": MapOverlay.new(), "map_path": "synthetic.xml", "overlay_path": "", "stale": {}, "landmarks": LandmarkRegistry.read()})
	await settle(4)
	check(app.body_view.current == "2", "offline the map opens in the room discovered last: %s" % app.body_view.current)
	await found_doors(map)
	app.queue_free()
	await settle(4)

## What the room panel says of the exits, the doors and their flags, and Map > Go through's lines.
func exits_said() -> String:
	return "%s %s %s | %s" % [app.hud.info.exits.text, app.hud.info.doors.text, app.hud.info.exit_flags.text, ", ".join(menu_labels("Minimap/Map/Go through"))]

## Settings > Discovery's Secrets in room info early (FEAT.9; before it the Map menu's hidden doors' switch, inverted):
## [whether it can be pressed, whether it is ticked].
func secrets_entry() -> Array:
	var entry: MenuRegistry.Entry = app.hud.menu.registry.find(&"discovery.secrets_early")
	return [entry.is_enabled(), entry.is_ticked()] if entry != null else []

func toggle_secrets() -> void:
	app.discovery.toggle_option(DiscoveryOptions.SECRETS_EARLY)

## Hidden doors in the room panel and Map > Go through, in both modes with the profile's option in both states.
## With Discovery mode off (the whole map shown) a hidden door is named whatever the option says, as the minimap
## draws it (the user, 2026-10-01: "even the full map mode does not show secrets in the room info. And exits."), and
## the option is greyed. With the mode on it is left out until the character has found it, unless Secrets in room
## info early is ticked.
func found_doors(map: MapCatalogue) -> void:
	check(app.hud.menu.registry.find(&"map.found_doors") == null and secrets_entry().size() == 2,
		"the hidden doors' switch is Settings > Discovery's Secrets in room info early, no longer in the Map menu")
	# The whole map shown.
	app.profile["mode"] = "cartographer"
	app.discovery.refresh_discovery(true)
	map.discovery.secrets.clear()
	app.navigator.request_room("2", true)
	await settle(4)
	app.update_room_details()
	check(not map.discovery.enabled and app.discovery.found_doors_only() and app.discovery.secrets_early(),
		"with the mode off the option stands at its default, off, and the whole map's secrets are named")
	var said: String = exits_said()
	check(said.contains("[lb]east[rb]") and said.contains("slab") and said.contains("hidden") and said.contains("East → ")
		and said.contains("hidden door") and said.contains("West"),
		"with the whole map shown the room panel and the exits list name the hidden door, marked as hidden: '%s'" % said)
	check(secrets_entry() == [false, false], "and the option is greyed and unticked: %s" % [secrets_entry()])
	toggle_secrets()
	said = exits_said()
	check(not app.discovery.found_doors_only() and said.contains("[lb]east[rb]") and said.contains("slab") and said.contains("East → "),
		"and the same with it ticked: '%s'" % said)
	toggle_secrets()
	# Discovery mode.
	app.profile["mode"] = "explorer"
	app.discovery.refresh_discovery(true)
	app.navigator.request_room("2", true)
	await settle(4)
	map.discovery.secrets.clear()
	map.discovery._exits.clear()
	app.update_room_details()
	said = exits_said()
	check(map.discovery.enabled and map.discovery.found_doors_only and secrets_entry() == [true, false],
		"in Discovery mode the option applies, live and unticked: %s" % [secrets_entry()])
	check(not said.contains("East") and not said.contains("east") and not said.contains("slab") and not said.contains("hidden") and said.contains("West"),
		"a hidden door not found is left out of the room panel and the exits list, the plain way named: '%s'" % said)
	toggle_secrets()
	said = exits_said()
	check(not app.discovery.found_doors_only() and said.contains("[lb]east[rb]") and said.contains("slab") and said.contains("East · hidden door")
		and not said.contains("East → ") and secrets_entry() == [true, true]
		and bool(DiscoveryOptions.of(app.profile)[DiscoveryOptions.SECRETS_EARLY]),
		"ticked, the door is named and nothing beyond it, and the profile keeps the choice: '%s'" % said)
	toggle_secrets()
	check(app.discovery.found_doors_only() and not exits_said().contains("East") and not exits_said().contains("east"), "and unticked, it is left out again")
	map.discovery.learn("2", "east")
	app.update_room_details()
	said = exits_said()
	check(said.contains("[lb]east[rb]") and said.contains("slab") and said.contains("hidden"), "found, it is named: '%s'" % said)
	var plain: Dictionary = app.profile
	app.profile = {}
	check(not app.discovery.found_doors_only(), "with no profile played the map's word stands")
	app.profile = plain

## The words standing over a built room's doors and ways.
func labels_of(view: Node) -> Array[String]:
	var found: Array[String] = []
	if view == null:
		return found
	for node: Node in view.find_children("*", "Label3D", true, false):
		found.append((node as Label3D).text)
	return found

func menu_labels(menu: String) -> Array[String]:
	var labels: Array[String] = []
	var popup: PopupMenu = app.hud.menu.popup_of(menu)
	for i: int in range(popup.item_count):
		labels.append(popup.get_item_text(i))
	return labels

## A miniature drawn in the world whose way in is known, its rooms not entered: the land runs on over them, as over
## any room not found, so no hole shows where they are and nothing of them either; once one is entered the land
## gives way to it (TODO FIX.12). Its footprint grows no ground of its own over them (LocalSpaceRoot.build_ground()).
func miniature_cover(map: MapCatalogue, knowledge: ProfileKnowledge) -> void:
	var layout: MapLayout = map.layout
	var terrain: Node = app.world_terrain
	if terrain == null or app.world_surface == null or not app.world_surface.loaded:
		check(false, "the world's land is loaded for the miniature's check")
		return
	var chosen: StringName = &""
	for space: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(space)
		var anchor: String = SpaceEntries.front_room(record)
		if not layout.miniature_space(space) or anchor.is_empty() or layout.frame_of(anchor) != MapLayout.WORLD \
				or not SpaceNesting.members_at(layout, space, int(record.get("front_level", 0)) - 1).is_empty():
			continue
		var side: int = SpaceEntries.front_side(record)
		if side < 0 or MapPresentation.secret_door(map.rooms[anchor]["exits"].get(MapPresentation.SIDES[side], {})):
			continue
		# Its room stands off the room it is entered from: a miniature drawn inside its front room's cell (a small building
		# fitted against a busy street, the Wooden Shelter 110488 in 110487's cell) stands where the land gives way to that
		# room once it is entered, so the check below would read the front room's hole as its own. Since FEAT.119 the houses
		# on their own cells that were chosen here (the Abandoned Farmhouse 929) are rooms of the world.
		if layout.rect_of(SpaceEntries.front_into(record)).intersects(layout.rect_of(anchor)):
			continue
		chosen = space
		if space == space_holding(layout, "mume:9060161"):
			break
	check(not chosen.is_empty(), "the map has a miniature drawn in the world")
	if chosen.is_empty():
		return
	var record: Dictionary = layout.space(chosen)
	var member: String = SpaceEntries.front_into(record)
	print("Discovery smoke: the miniature %s, its room %s" % [chosen, member])
	visit(knowledge, map, [SpaceEntries.front_room(record)])
	map.discovery.configure(map, knowledge.data, true)
	check(map.discovery.space_drawn(map, chosen) and not map.discovery.visited.has(member),
		"the miniature %s stands, its room %s not entered" % [chosen, member])
	var cut: Callable = func() -> int:
		terrain.build_mask_base(map, app.window, true)
		var centre: Vector2 = layout.rect_of(member).get_center()
		var surface: Variant = terrain.surface
		var i: int = floori((centre.x - surface.west + 0.5) * WorldTerrainScript.MASK_TEXELS)
		var j: int = floori((surface.north + 0.5 - centre.y) * WorldTerrainScript.MASK_TEXELS)
		return int(terrain._mask_base[j * surface.width * WorldTerrainScript.MASK_TEXELS + i])
	check(int(cut.call()) == 0, "the land runs on over the miniature's room %s not entered: no hole where it is" % member)
	var root := LocalSpaceRoot.new()
	app.window.add_child(root)
	root.configure(map, app.window.overlay, chosen, app.window.buildings, app.window.origin)
	check(root.ground == null, "and the footprint lays no ground of its own over it")
	root.queue_free()
	# The window's own root for it follows its rooms drawn a room at a time (LocalSpaces.sync_spaces()), not only on a
	# full refresh: a room seen then unseen leaves nothing of it, one entered later is drawn (FIX.12).
	var window: MapWindow = app.window
	window.refresh(SpaceEntries.front_room(record))
	var held: Callable = func() -> LocalSpaceRoot: return window.local_spaces.space_roots.get(chosen) as LocalSpaceRoot
	check(held.call() != null and not member in (held.call() as LocalSpaceRoot).wanted,
		"the window's root for %s draws nothing of its room %s not entered" % [chosen, member])
	map.discovery.seen[member] = true
	window.local_spaces.resync_spaces()
	check(held.call() != null and member in (held.call() as LocalSpaceRoot).wanted,
		"seen from the eyes, the room %s is drawn by the root" % member)
	map.discovery.seen.erase(member)
	window.local_spaces.resync_spaces()
	check(held.call() != null and not member in (held.call() as LocalSpaceRoot).wanted,
		"seen then unseen, the root leaves nothing of the room %s" % member)
	visit(knowledge, map, [member])
	map.discovery.configure(map, knowledge.data, true)
	window.local_spaces.resync_spaces()
	check(held.call() != null and member in (held.call() as LocalSpaceRoot).wanted,
		"entered later, the room %s is drawn by the root kept for its miniature" % member)
	check(int(cut.call()) != 0, "once entered, the land gives way to the room %s" % member)
	map.discovery.configure(map, knowledge.data, false)
	await settle(4)

## On the real map: a space's model stands once the room it is entered from is discovered and the way
## in is no secret still to find.
## The overlay reloaded from disk on its thread (take_overlay_laid_out()), which works the vertical ways out reading
## the catalogue's Discovery policy (package 1.12c), and Discovery mode switched on while it runs: the reload is taken
## up first, its ways still taken, and the layout is the load's.
func reload_race(map: MapCatalogue) -> void:
	var before: MapLayout = map.layout
	var loaded := LayoutPipeline.LayoutResult.new()
	loaded.catalogue = map
	loaded.overlay = app.overlay
	loaded.layout = before
	var expected: String = LayoutPipeline.fingerprint(loaded)
	app.document.take_overlay_laid_out()
	var worker: Thread = app.document.overlay_worker
	check(worker != null and worker.is_alive(), "the overlay reload runs on its thread")
	var mode: Variant = app.profile.get("mode")
	app.profile["mode"] = "explorer"
	app.discovery.refresh_discovery(true)
	check(app.document.overlay_worker == null and map.layout != before, "Discovery switched on takes the running reload up first")
	check(map.discovery.enabled, "and then switches the mode on")
	# Read from the layout, not the clock: 200 ms failed under a load of 8-10 (coordinator's gate, 2026-10-17: 285 ms).
	check(map.layout.seat_took_prepared, "the reload's ways were taken, not worked out again (seated in %.0f ms)" % map.layout.seat_ms)
	loaded.overlay = app.overlay
	loaded.layout = map.layout
	check(LayoutPipeline.fingerprint(loaded) == expected, "the layout reloaded is the load's")
	if mode == null:
		app.profile.erase("mode")
	else:
		app.profile["mode"] = mode
	app.discovery.refresh_discovery(true)
	check(not map.discovery.enabled, "the mode switched back off")
	await settle(4)

func space_checks(map_path: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	# The map editor's commands are a developer's (FEAT.77).
	app.hud.menu.registry.set_developer(true)
	await settle(4)
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	var layout: MapLayout = map.layout
	var plain: StringName = &""
	var hidden: StringName = &""
	for space: StringName in SpaceNesting.space_ids(layout):
		var record: Dictionary = layout.space(space)
		var anchor: String = SpaceEntries.front_room(record)
		var side: int = SpaceEntries.front_side(record)
		if anchor.is_empty() or side < 0 or record.get("display", "") == "hidden":
			continue
		var entry: Dictionary = map.rooms[anchor]["exits"].get(MapPresentation.SIDES[side], {})
		if not SpaceEntries.front_into(record) in ExitRule.of_room(map.rooms, anchor, MapPresentation.SIDES[side]):
			continue
		if MapPresentation.secret_door(entry):
			if hidden.is_empty(): hidden = space
		elif plain.is_empty():
			plain = space
	check(not plain.is_empty() and not hidden.is_empty(), "the map has spaces entered openly and by a secret door")
	await reload_race(map)
	layout = map.layout
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	map.discovery.configure(map, knowledge.data, true)
	check(not map.discovery.space_drawn(map, plain), "a space whose way in is not known stands nowhere")
	visit(knowledge, map, [SpaceEntries.front_room(layout.space(plain)), SpaceEntries.front_room(layout.space(hidden))])
	map.discovery.configure(map, knowledge.data, true)
	check(map.discovery.space_drawn(map, plain), "a space stands once the room it is entered from is discovered")
	check(not map.discovery.space_drawn(map, hidden), "a space behind a secret door not found stands nowhere")
	var anchor: String = SpaceEntries.front_room(layout.space(hidden))
	var direction: String = MapPresentation.SIDES[SpaceEntries.front_side(layout.space(hidden))]
	knowledge.record_secret(map, anchor, direction, "observed-open")
	map.discovery.learn(anchor, direction)
	check(map.discovery.space_drawn(map, hidden), "a space behind a secret door found stands")
	check(not layout.space(plain).get("members", []).any(func(id: String) -> bool: return map.mapped(id)),
		"a space standing shows none of its rooms not entered")
	await miniature_cover(map, knowledge)
	knowledge.free()
	app.queue_free()
	await settle(4)
