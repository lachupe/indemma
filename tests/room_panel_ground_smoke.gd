# tier: fast
extends "res://tests/test_support.gd"

# The room panel's things and the inventory's Ground drawer follow one list of what lies here (FIX.845): RoomContents'
# objects. The live test of 2026-12-03 (Market Square): after `get torch` MUME said "You get a torch.", the Ground drawer
# went to (0), but the room panel still read "A large torch lies here among the dust." until MUME showed the room
# again. Synthetic: the world scene on a one-room catalogue, a link fed MMapper.Room.Contents with a torch, then MUME's
# get reply (MMapper.Char.Item): the panel's things list and the drawer both lose the torch in the same frame, with no
# new listing; a drop puts it back in both; a get from a container leaves the floor alone. Rules, not pixels: what the
# panel's list and the drawer's toggle say.
#
#   ./run.sh --headless --script tests/room_panel_ground_smoke.gd

const InventoryScript = preload("res://src/runtime/hud/inventory.gd")

var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

## What the panel's things list says, one row a line.
func panel_things() -> String:
	return (app.hud.info as InfoBar).things_list.text()

func run() -> void:
	root.size = Vector2i(1280, 800)
	var map := MapCatalogue.new()
	map.index_room({"room_id": "1", "server_id": "119803", "name": "Market Square", "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["CITY"], "mobflag": [], "description": ["The square."]}, "exits": {}})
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
	bake_made_up(map, app.overlay)
	app.window.configure(map, app.overlay, "1")
	app.navigator.confirm_room("1", true)
	await settle(3)
	var inventory: InventoryScript = null
	for feature: Node in app.features:
		if feature is InventoryScript:
			inventory = feature
	check(inventory != null, "the inventory joins the explorer")
	if inventory == null:
		end_test(1)
		return
	var window: Variant = inventory.window

	link.feed([[Protocol.ROOM_CHARS_SET, [{"id": 11, "name": "a rugged-looking man", "type": "npc",
		"desc": "A rugged-looking man is standing here.", "position": "standing"}]]])
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 119803, "seen": true, "entered": true, "objects": [
		{"index": 0, "line": "A large torch lies here among the dust.", "name": "a torch", "count": 1, "container": false,
			"keyword": null, "target": "torch", "state": {}}]}]])
	await settle(2)
	check(panel_things().contains("torch") and window.ground_items.size() == 1,
		"the listing lays the torch in the panel and in the drawer: '%s', %d" % [panel_things(), window.ground_items.size()])
	var listings: int = app.readers.room_contents.contents_received

	# MUME's get reply, and nothing else: both lose it in the same frame (no settle between the feed and the checks).
	link.feed([[Protocol.MMAPPER_CHAR_ITEM, {"action": "get", "item": "a torch", "text": "You get a torch."}]])
	check(not panel_things().contains("torch"), "after the get the panel no longer lists the torch: '%s'" % panel_things())
	check(window.ground_items.is_empty() and window.ground_toggle.text.begins_with("Ground (0)"),
		"and the drawer is empty in the same frame: '%s'" % window.ground_toggle.text)
	check(app.readers.room_contents.contents_received == listings, "with no new listing from MUME")
	check((app.hud.info as InfoBar).people_list.text().contains("rugged-looking man"), "MUME's people lines stay as they were")

	# The drop puts it back, in both.
	link.feed([[Protocol.MMAPPER_CHAR_ITEM, {"action": "drop", "item": "a torch", "text": "You drop a torch."}]])
	check(panel_things().contains("torch"), "a drop puts it back in the panel: '%s'" % panel_things())
	check(window.ground_items.size() == 1 and window.ground_toggle.text.begins_with("Ground (1)"),
		"and in the drawer: '%s'" % window.ground_toggle.text)

	# A get out of a container moves nothing on the floor; a refusal neither.
	link.feed([[Protocol.MMAPPER_CHAR_ITEM, {"action": "get", "item": "a torch", "container": "a leather backpack",
		"text": "You get a torch from a leather backpack."}]])
	link.feed([[Protocol.MMAPPER_CHAR_ITEM, {"action": "refused", "reason": "too-many", "text": "You can't carry that many items."}]])
	check(panel_things().contains("torch") and window.ground_items.size() == 1, "a get from a container or a refusal leaves the floor")

	# The next listing has the last word.
	link.feed([[Protocol.MMAPPER_ROOM_CONTENTS, {"serverId": 119803, "seen": true, "entered": false, "objects": []}]])
	check(panel_things().is_empty() and window.ground_items.is_empty(), "the next listing has the last word")
	end_test(1 if failed else 0)
