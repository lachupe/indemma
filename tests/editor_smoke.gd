# tier: parked
extends "res://tests/test_support.gd"

# Checks the overlay editor and the model under it:
#
# - every prop says why it is in the room -- seeded at random, from the room's words with the
#   evidence, from a reading, by hand, or listed without a record -- and keeps saying so when a
#   hand moves it, removes it or bakes the room;
# - a hand's changes are written as changes -- `place`, `remove`, `hand` -- rather than as a new
#   list that would claim every prop in the room for the hand;
# - the room's places move: its ways up and down with the floor and the stairwell exclusion,
#   the spots the player and a guildmaster stand on, the slots the rules place props into;
# - undo and redo, and a save that writes only the edited file's own layer;
# - a click and a drag on the 3D view select and move a prop;
# - the overlay file watched on disk: a change made elsewhere taken up with nothing unsaved, told of
#   once and answered by Keep mine or Reload from disk with changes unsaved, and the game's own save
#   never taken for one;
# - the Way dropdown (TODO 1.11): a kind picked for a way up is written by hand and shown, the words' own takes it off.
#
#   ./run.sh --headless --script tests/editor_smoke.gd
#
# Headless and self-contained: a small synthetic map, the shipped regions under a made-up
# reading, and the explorer scene built around them. Nothing is drawn to a window.

const PropsLayerFixture = preload("res://tests/props_layer_fixture.gd")

var failed: bool = false
var app: Node3D
var scratch: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, fields: Dictionary = {}) -> void:
	var record: Dictionary = {"room_id": id, "server_id": str(1000 + int(id)), "name": str(fields.get("name", "Room " + id)),
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}}
	for key: String in fields:
		if key == "name":
			continue
		var value: Variant = fields[key]
		record["fields"][key] = value if value is Array else [value]
	map.index_room(record)

func link(map: MapCatalogue, id: String, direction: String, target: String) -> void:
	map.rooms[id]["exits"][direction] = {"flags": ["EXIT"], "door_flags": [], "door_name": "", "outgoing": [target]}

func write_json(path: String, data: Dictionary) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	scratch.append(path)

func frames(count: int) -> void:
	for i: int in range(count):
		await process_frame

func item_in(items: Array[Dictionary], id: String) -> Dictionary:
	for item: Dictionary in items:
		if item["id"] == id:
			return item
	return {}

func first_of(items: Array[Dictionary], kind: String) -> String:
	for item: Dictionary in items:
		if RoomProps.kind_of(str(item["prop"])) == kind:
			return str(item["id"])
	return ""

func near(a: Vector3, b: Vector3) -> bool:
	return a.distance_to(b) < 0.02

func run() -> void:
	# Disabled 2026-11-17 (the user: "Retire the editor, retire its tests. For now just disable the tests. We will clean
	# up and decide later"). The checks below stay until that clean-up; none of them runs.
	# test_support fails a test in which no check ran, so the one check says what this is.
	check(true, "editor_smoke is disabled: the room editor is being retired (the user, 2026-11-17)")
	end_test(0)
	return
	@warning_ignore("unreachable_code")
	check(RoomProps.load_rules(), "Rules load: " + RoomProps.error)
	check_schema()
	var map := MapCatalogue.new()
	# A square in the Shire with a fountain, a street-lamp, a chest and herbs in its words, a way
	# up, and neighbours on two sides.
	add_room(map, "4", Vector3i(1, 1, 0), "FIELD", {"name": "Fountain Square", "loadflag": ["HERB"], "area": "the Shire",
		"contents": "There is an old street-lamp on the border of the street.\nA wooden chest stands in the corner."})
	add_room(map, "5", Vector3i(2, 1, 0), "FIELD", {"area": "the Shire"})
	add_room(map, "7", Vector3i(1, 0, 0), "FIELD")
	add_room(map, "9", Vector3i(1, 1, 1), "FIELD")
	link(map, "4", "east", "5")
	link(map, "5", "west", "4")
	link(map, "4", "south", "7")
	link(map, "7", "north", "4")
	link(map, "4", "up", "9")
	# The way up comes out on a storey of more than the one room: a lone room reached only from the
	# square would be a perch (SpaceRules), squeezed into the square's cell with it and drawn there as
	# a miniature, the square too.
	add_room(map, "20", Vector3i(2, 1, 1), "FIELD")
	link(map, "9", "east", "20")
	link(map, "20", "west", "9")
	# A hall with a way down.
	add_room(map, "12", Vector3i(-2, 1, 0), "FIELD", {"name": "Guild Hall"})
	add_room(map, "13", Vector3i(-2, 1, -1), "FIELD")
	link(map, "12", "down", "13")
	# A block of Shire fields close enough to room 4 to be built in detail whatever the window's
	# radius happens to be tuned to. The region's accents fall in about one room in nine, so some
	# of these have one.
	for i: int in range(42):
		add_room(map, str(200 + i), Vector3i(-5 + i % 14, 3 + i / 14, 0), "FIELD", {"area": "the Shire"})

	var reading_file: String = "user://editor-test-reading-%d.json" % OS.get_process_id()
	var user_file: String = "user://editor-test-user-%d.json" % OS.get_process_id()
	write_json(reading_file, {"schema": 2, "world": "mume", "rooms": {"mume:1004": {"add": ["well"], "note": "a reader saw a well in the square"}}})
	write_json(user_file, {"schema": 2, "world": "mume", "rooms": {}})
	var overlay := MapOverlay.new()
	overlay.seeding = RoomSeeding.seeded_items
	check(OverlayIO.load_files(overlay, [MapOverlay.REGIONS, reading_file, user_file], map), overlay.error)
	PropsLayerFixture.lay(overlay, map)

	# Why each thing is in the room.
	var items: Array[Dictionary] = overlay.room_items(map, "4")
	var chest: String = first_of(items, "chest")
	var well: String = first_of(items, "well")
	check(chest.begins_with("baked:") and item_in(items, chest)["origin"] == "words"
		and "chest" in str(item_in(items, chest)["evidence"]), "A chest the words earned says so, with the words: " + str(item_in(items, chest)))
	check(well.begins_with("reading:") and item_in(items, well)["origin"] == "reading"
		and str(item_in(items, well)["evidence"]) == "a reader saw a well in the square", "A reader's well says it came from the reading")
	var seeded_room: String = ""
	var seeded: Dictionary = {}
	for i: int in range(42):
		for item: Dictionary in overlay.room_items(map, str(200 + i)):
			if item["origin"] == "seeded" and seeded.is_empty():
				seeded = item
				seeded_room = str(200 + i)
	check(not seeded.is_empty() and str(seeded["prop"]) in ["fence", "crate", "flag"] and "shire" in str(seeded["evidence"])
		and str(seeded["id"]).begins_with("seed:") and seeded.has("at"), "A Shire accent is a seeded prop with its place: " + str(seeded))
	if not seeded_room.is_empty():
		check(not overlay.room_props(map, seeded_room).has(str(seeded["prop"])), "Seeded accents are not reported as prop kinds")
	var listed := MapOverlay.new()
	listed.data["rooms"]["4"] = {"props": ["chest", {"prop": "barrel", "origin": "words", "evidence": "contents: a barrel"}]}
	var listed_items: Array[Dictionary] = listed.room_items(map, "4")
	check(listed_items[0]["origin"] == MapOverlay.LISTED and listed_items[1]["origin"] == "words", "A list's own entries say what they know of their origin")
	var laid := MapOverlay.new()
	PropsLayerFixture.lay(laid, map)
	var baked: Dictionary = laid.bake_entry(map, "4")
	var baked_origin: bool = not (baked.get("props", []) as Array).is_empty()
	for entry: Variant in baked.get("props", []):
		baked_origin = baked_origin and entry is Dictionary and entry["origin"] == "words"
	check(baked_origin, "A bake says each prop came from the words")

	# A save writes only the edited file's own layer.
	var probe_file: String = "user://editor-test-probe-%d.json" % OS.get_process_id()
	scratch.append(probe_file)
	overlay.set_room_entry("5", {"environment": "outdoor", "server_id": "1005"})
	check(OverlayIO.save_file(overlay, probe_file) == OK, "The probe saves")
	var probe: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(probe_file))
	check((probe["regions"] as Dictionary).is_empty() and (probe["areas"] as Dictionary).is_empty()
		and (probe["rooms"] as Dictionary).keys() == ["mume:1005"], "A save writes only what the edited file says: " + str(probe["rooms"].keys()))
	overlay.set_room_entry("5", {})
	check(not overlay.data["rooms"].has("5"), "Resetting a room the layers under it do not mention leaves no entry")

	await check_editor(map, overlay, user_file, reading_file, chest, seeded_room, str(seeded.get("id", "")))
	check_group_refusals()
	for path: String in scratch:
		DirAccess.remove_absolute(path)
	print("PASS: overlay editor, provenance, the room's places, undo, saving the edited layer" if not failed else "FAIL: overlay editor")
	end_test(1 if failed else 0)

## What `sdraw group` refuses (R4), on the real map given with --map and the shipped layers, writing nothing: a
## miniature drawn turned, whose rooms would not stand where they are drawn; a miniature nested in another (Hobbiton's
## Small Street, in the user's square space:mume:13574054 since 2026-10-02), whose outer one is grouped first; an
## instance. Skipped without a map. The fit turns no miniature of the real map since TODO 1.18 (The Tube, keep:mume:6049569, the last it turned, stands unturned in the room its
## anchor's storey has on level -1), so the turned one is a miniature turned by a hand's facing, in memory only: The Entrance
## Hall (keep:mume:2508372), a keep of the world entered across a side. It was The Tube until FIX.60 (2026-10-05) made that
## keep the dungeons of Tharbad, entered by its way down under The Cellar and drawn apart, which `sdraw group` rightly
## refuses for that reason before any turn.
func check_group_refusals() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty() or not FileAccess.file_exists(map_path):
		print("sdraw group's refusals: skipped, no --map")
		return
	var tool: Object = load("res://tools/geo_tool.gd").new()
	var stack: Dictionary = tool.call("stack_for", PackedStringArray(["--shipped"]))
	var trouble: String = tool.call("load_world", map_path, stack["layers"], stack["edited"])
	check(trouble.is_empty(), "The real map loads with the shipped layers: %s" % trouble)
	if not trouble.is_empty():
		return
	var ops: GeometryOps = tool.get("ops")
	var before: String = JSON.stringify(ops.overlay.data)
	for case: Array in [[str(space_holding(ops.layout, "mume:8135276")), "is nested in the miniature hobbitonsquare"],
			[str(space_holding(ops.layout, "mume:1424457")), "only a miniature's rooms stand in the frame round it"]]:
		var chosen: GeometryOps.Selection = ops.run("sselect " + str(case[0]), GeometryOps.Selection.new()).selection
		var result: GeometryOps.OpResult = ops.run("sdraw group", chosen)
		check(not result.ok and str(case[1]) in result.message and GeometryOps.diff_empty(result.diff),
			"sdraw group on %s is refused, saying it %s: %s" % [case[0], case[1], result.message])
	check(JSON.stringify(ops.overlay.data) == before, "and nothing is written")

## The real map laid out again from the overlay as it now stands (the rules' spaces from their cache), taken up.
static func relayout_real(catalogue: MapCatalogue, ops: GeometryOps) -> void:
	catalogue.layout.apply_spaces(ops.overlay.spaces(), SpaceRulesLoad.derive(catalogue, ops.overlay), ops.overlay.room_positions())
	ops.laid_out_again(catalogue.layout)

func check_schema() -> void:
	check(OverlaySchema.patch_error({"place": {"baked:chest#0": {"at": [1, 2], "facing": 90}}}).is_empty(), "A derived prop may be placed by id")
	check(not OverlaySchema.patch_error({"place": {"hand:bench#0": {"at": [0, 0]}}}).is_empty(), "A hand's prop is placed where it is written, not by id")
	check(not OverlaySchema.patch_error({"place": {"baked:chest#0": {"at": [9, 0]}}}).is_empty(), "A place outside the room is refused")
	check(not OverlaySchema.patch_error({"place": {"baked:chest#0": {"colour": 1}}}).is_empty(), "An unknown placement key is refused")
	check(not OverlaySchema.patch_error({"place": {"exit:sideways": {"at": [0, 0]}}}).is_empty(), "Only up and down are exits")
	check(OverlaySchema.patch_error({"place": {"spot:guildmaster": {"at": [2, 3], "facing": 180}, "slot:quadrant:nw": {"at": [1, 1]}}}).is_empty(),
		"Spots and slots may be placed")
	check(OverlaySchema.patch_error({"remove": ["baked:chest#0", "seed:crate#0", "reading:well#0"]}).is_empty(), "What the lists did not write may be removed by id")
	check(not OverlaySchema.patch_error({"remove": ["exit:up"]}).is_empty(), "A room's places cannot be removed")
	check(OverlaySchema.patch_error({"hand": ["bench", {"prop": "bench", "at": [1, 1], "facing": 45, "scale": 1.5}]}).is_empty(), "A hand's props validate")
	check(not OverlaySchema.patch_error({"hand": [{"prop": "bench", "origin": "aliens"}]}).is_empty(), "An unknown origin is refused")
	check(OverlaySchema.patch_error({"props": [{"prop": "chest", "origin": "words", "evidence": "contents: a chest"}]}).is_empty(),
		"A listed prop may say where it came from")
	check(OverlaySchema.item_name("list:archway:worked@south#2") == "archway:worked@south" and OverlaySchema.item_ordinal("list:archway:worked@south#2") == 2,
		"An id's name keeps its look and side")
	# The floor around a way down, at the default place (the north-west corner, since the ways stand in
	# the far corners), is cut round the hole and nowhere else.
	var legacy: Array[Rect2] = [Rect2(-8, -8, 1.1, 16), Rect2(-4.3, -8, 12.3, 16), Rect2(-6.9, -8, 2.6, 1.8), Rect2(-6.9, -2.8, 2.6, 10.8)]
	var around: Array[Rect2] = MapTerrain.floor_around(RoomLayout.hole_rect(RoomLayout.EXITS["down"]))
	var same_floor: bool = around.size() == legacy.size()
	for i: int in range(mini(around.size(), legacy.size())):
		same_floor = same_floor and around[i].position.is_equal_approx(legacy[i].position) and around[i].size.is_equal_approx(legacy[i].size)
	check(same_floor, "An unmoved way down cuts the floor exactly as before: " + str(around))

func check_editor(map: MapCatalogue, overlay: MapOverlay, user_file: String, reading_file: String, chest: String,
		seeded_room: String, seeded: String) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.catalogue = map
	app.overlay = overlay
	app.overlay_path = user_file
	app.window.configure(map, overlay, "4")
	app.navigator.confirm_room("4", true)
	# The window's rooms are built over the next frames, by the clock: forty frames were enough until the map tier of
	# 2026-10-04, where only the current room stood after them (the rest took 5.3 s headless), so the Shire room with an
	# accent and the hall were not built. Wait for them, up to 30 s.
	await frames(40)
	var waited: int = Time.get_ticks_msec()
	while (not app.window.pending.is_empty() or app.window.views.size() < app.window.desired.size()) and Time.get_ticks_msec() - waited < 30000:
		await process_frame
	check(app.window.pending.is_empty() and app.window.views.size() >= app.window.desired.size(),
		"The window's rooms are built: %d of %d, %d pending" % [app.window.views.size(), app.window.desired.size(), app.window.pending.size()])
	var editor: OverlayEditor = app.editor
	editor.set_enabled(true)
	check(editor.panel.visible and editor.selected_room() == "4", "Editing starts on the current room")
	# The panel stands down the left-hand side, from the top (no menu bar since FEAT.59: the game menu is in the
	# corner, clear of the panel) to over the log, and the world is framed in what it leaves free.
	await frames(2)
	var hud: Hud = app.hud
	var panel_rect: Rect2 = editor.panel.get_rect()
	check(editor.panel in hud.left_side and panel_rect.position.x <= Hud.MARGIN + 0.5 and panel_rect.size.x >= OverlayEditorPanel.WIDTH
		and panel_rect.position.y >= 0.0 and not panel_rect.intersects(hud.menu.get_rect()) and panel_rect.end.y <= hud.console.position.y
		and panel_rect.size.y >= hud.console.position.y * 0.8,
		"The editor stands down the left side as tall as the window leaves: %s (the menu %s)" % [panel_rect, hud.menu.get_rect()])
	check(hud.free_rect.position.x >= panel_rect.end.x and not hud.frame.visible
		and hud.frame.get_index() < editor.panel.get_index() and hud.frame.get_parent() == editor.panel.get_parent(),
		"The world is framed right of the editor, which draws over the player's frame, hidden while it is open")
	check(editor.panel.things.visible, "The editor column shows Things")
	var room: MapRoomView = app.window.views["4"]
	check(room.has_node("Props") and editor.holder_for("4", chest) != null, "The chest is built in the room")
	# An accent is built as a prop of its own, which can be taken hold of like any other.
	check(app.window.views.has(seeded_room), "The Shire room with an accent is built in detail: %s, the window holds %s" % [seeded_room, app.window.views.keys()])
	if app.window.views.has(seeded_room):
		var accent: Node3D = editor.holder_for(seeded_room, seeded)
		check(accent != null and accent.get_meta("origin") == "seeded",
			"A seeded accent stands in its room as a prop, seeded")
		if accent != null:
			var tall: float = MapProps.extent_of(accent).size.y
			check(tall <= PropLooks.ACCENT_HEIGHT.y + 0.05, "and stands no taller than %.2f: %.2f" % [PropLooks.ACCENT_HEIGHT.y, tall])
			# It is scenery (2026-09-29): out of the way against a side, named as scenery, passed over by
			# the mouse in play and taken hold of only in the editor.
			var at: Vector3 = accent.position
			check(maxf(absf(at.x), absf(at.z)) >= Grid.SIZE / 2 - 2.3 and RoomArea.plain().keeps_clear(Vector3(at.x, 0.0, at.z), 0.0),
				"and stands against a side, out of the middle and the ways: %s" % str(at))
			check(bool(accent.get_meta("scenery", false)) and PropTooltip.describe(accent, seeded_room, map, overlay).begins_with("Scenery"),
				"and is scenery, and says so: " + PropTooltip.describe(accent, seeded_room, map, overlay))
			var only: Dictionary = {seeded_room: app.window.views[seeded_room]}
			var over: Vector2 = PropTooltip.screen_rect(app.rig.camera, accent.global_transform, accent.get_meta("extent")).get_center()
			var in_play: Dictionary = PropTooltip.pick(app.rig.camera, only, over)
			var editing: Dictionary = PropTooltip.pick(app.rig.camera, only, over, [], true)
			check(in_play.is_empty() or in_play["holder"] != accent, "Play's pointer passes over it")
			check(not editing.is_empty() and editing["holder"] == accent and PropTooltip.show_scenery, "The editor's takes hold of it")
			# Where a hand puts one, it stays: nothing tucks it away again.
			editor.place_item(seeded_room, seeded, {"at": [1.5, -1.0]}, "Place the accent")
			var moved: Node3D = editor.holder_for(seeded_room, seeded)
			check(moved != null and moved.position.distance_to(Vector3(1.5, moved.position.y, 1.0)) < 0.01,
				"and where a hand puts it, it stands: " + (str(moved.position) if moved != null else "gone"))
			editor.undo()
		editor.remove_item(seeded_room, seeded)
		check(editor.holder_for(seeded_room, seeded) == null and (overlay.room_entry(seeded_room).get("remove", []) as Array).has(seeded),
			"and a hand can take it out")
		editor.undo()

	# Moving a prop the words earned keeps it the words'.
	var original: Vector3 = editor.holder_for("4", chest).position
	editor.select("4", chest)
	editor.place_item("4", chest, {"at": [2.5, 3.0], "facing": 90.0}, "Move the chest")
	var entry: Dictionary = overlay.room_entry("4")
	check(entry.get("place", {}).has(chest) and OverlayIO.same(entry["place"][chest]["at"], [2.5, 3.0]) and not entry.has("props"),
		"A move is written under place, by id, and the room's list is not rewritten: " + str(entry))
	var moved: Dictionary = editor.item_of("4", chest)
	check(moved["origin"] == "words" and "chest" in str(moved["evidence"]) and bool(moved["by_hand"]), "The moved chest still came from the words")
	var holder: Node3D = editor.holder_for("4", chest)
	check(holder != null and near(holder.position, Vector3(2.5, 0.0, -3.0)) and is_equal_approx(Compass.bearing_of(holder.rotation.y), 90.0),
		"The chest stands where it was put, facing east: " + (str(holder.position) if holder != null else "missing"))
	# No hover says where a prop came from: that is the room's details' (ADR 0226 as the user amended it, 2026-12-03).
	check(holder != null and not "by hand" in PropTooltip.describe(holder, "4", map, overlay)
		and not "words" in PropTooltip.describe(holder, "4", map, overlay), "The hover names the chest, never why or who placed it: "
		+ (PropTooltip.describe(holder, "4", map, overlay) if holder != null else "missing"))
	check(editor.dirty, "An edit leaves unsaved changes")

	# Undo and redo.
	editor.undo()
	check(not overlay.edits_room("4") and near(editor.holder_for("4", chest).position, original), "Undo puts the chest back where the rules had it")
	editor.redo()
	check(near(editor.holder_for("4", chest).position, Vector3(2.5, 0.0, -3.0)), "Redo moves it again")

	# With everything pinned, moving one thing moves nothing else.
	editor.pin_all("4")
	var before: Dictionary = {}
	for item: Dictionary in editor.items("4"):
		var standing: Node3D = editor.holder_for("4", item["id"])
		if standing != null:
			before[item["id"]] = standing.position
	editor.place_item("4", chest, {"at": [2.5, 2.0], "facing": 90.0}, "Move the chest")
	var others_stayed: bool = true
	for id: String in before:
		if id != chest and editor.holder_for("4", id) != null:
			others_stayed = others_stayed and near(editor.holder_for("4", id).position, before[id])
	check(others_stayed and before.size() > 2, "Once pinned, nothing moves when one thing does")
	var still_words: bool = true
	for item: Dictionary in editor.items("4"):
		still_words = still_words and (item["origin"] != "hand")
	check(still_words, "Pinning everything claims nothing for the hand")

	# Taking one out, and adding one by hand.
	var herbs: String = first_of(editor.items("4"), "herbs")
	check(not herbs.is_empty(), "The square grows herbs")
	editor.select("4", herbs)
	editor.remove_selected()
	check((overlay.room_entry("4").get("remove", []) as Array).has(herbs) and item_in(editor.items("4"), herbs).is_empty(),
		"Removing a derived prop names it under remove")
	editor.add_target = {"room": "4", "at": [-2.0, -5.0]}
	editor.add_prop("bench")
	var bench: Dictionary = item_in(editor.items("4"), "hand:bench#0")
	check(not bench.is_empty() and bench["origin"] == "hand" and bool(bench["by_hand"]) and editor.selected_item() == "hand:bench#0",
		"A prop added by hand is the hand's, and selected: " + str(bench))
	check(editor.holder_for("4", "hand:bench#0") != null and near(editor.holder_for("4", "hand:bench#0").position, Vector3(-2.0, 0.0, 5.0)),
		"It stands where it was asked for")
	editor.place_item("4", "hand:bench#0", {"at": [-1.0, -5.0], "facing": 0.0}, "Move the bench")
	var hand: Array = overlay.room_entry("4").get("hand", [])
	check(hand.size() == 1 and OverlayIO.same(MapOverlay.entry_of(hand[0])["at"], [-1.0, -5.0])
		and not overlay.room_entry("4").get("place", {}).has("hand:bench#0"), "A hand's prop is moved where it is written")
	editor.replace_item("4", chest, "barrel")
	var replaced: Array = overlay.room_entry("4").get("hand", [])
	check((overlay.room_entry("4").get("remove", []) as Array).has(chest) and MapOverlay.names_in(replaced).has("barrel"),
		"Replacing a derived prop takes it out and puts the hand's in its place")
	check(near(editor.holder_for("4", "hand:barrel#0").position, Vector3(2.5, 0.0, -2.0)), "The replacement stands where the chest stood")

	# The room's places.
	var unmoved: Vector3 = RoomLayout.point(app.window.views["4"].anchors["exit:up"])
	editor.place_item("4", "exit:up", {"at": [-4.0, 4.0], "facing": 90.0}, "Move the way up")
	room = app.window.views["4"]
	check(OverlayIO.same(room.anchors["exit:up"]["at"], [-4.0, 4.0]) and near(room.get_node("Ground/Ascent").position, Vector3(-4.0, 0.0, -4.0))
		and is_equal_approx(room.get_node("Ground/Ascent").rotation.y, -PI / 2), "The stairwell goes where the way up was put, turned to face east")
	check(RoomExits.in_stairwell(room, Vector3(-4.0, 0.0, -4.0), 0.0) and not RoomExits.in_stairwell(room, unmoved, 0.0),
		"Props and scatter keep out of the stairwell where it now is")
	editor.place_item("12", "exit:down", {"at": [3.0, 3.0], "facing": 100.0}, "Move the way down")
	check(app.window.views.has("12"), "The hall with a way down is built")
	if not app.window.views.has("12"):
		return
	var hall: MapRoomView = app.window.views["12"]
	var hole: Rect2 = RoomExits.stair_hole(hall)
	# The opening is the one its kind of way cuts (RoomWays.hole), carried and turned with it.
	var cut: Rect2 = RoomWays.hole(hall.anchors["exit:down"])
	var cut_middle: Vector3 = RoomWays.in_room("down", hall.anchors["exit:down"], Vector3(cut.get_center().x, 0.0, cut.get_center().y))
	check(is_equal_approx(float(hall.anchors["exit:down"]["facing"]), 90.0) and hole.get_center().is_equal_approx(Vector2(cut_middle.x, cut_middle.z))
		and hole.size.is_equal_approx(Vector2(cut.size.y, cut.size.x)), "A way down turns in quarters, and its opening goes with it: " + str(hole))
	var covered: bool = false
	for piece: Rect2 in MapTerrain.floor_around(hole):
		covered = covered or piece.has_point(hole.get_center())
	check(not covered, "The floor is open where the way down now is")
	# The Way dropdown (TODO 1.11): a kind picked writes the room's `ways` by hand, the words' own takes it off.
	editor.select("4", "exit:up")
	await frames(2)
	var choice: OptionButton = editor.panel.way_choice
	check(editor.panel.way_row.visible and choice.item_count == RoomWays.KINDS.size() + 1 and choice.selected == 0,
		"The way up offers the words' own kind and every kind, the words' chosen: %d items, %d" % [choice.item_count, choice.selected])
	var ladder: int = -1
	for index: int in range(choice.item_count):
		if str(choice.get_item_metadata(index)) == "ladder":
			ladder = index
	choice.select(ladder)
	choice.item_selected.emit(ladder)
	await frames(2)
	check(str((overlay.room_entry("4").get("ways", {}) as Dictionary).get("up", "")) == "ladder" and choice.selected == ladder,
		"Picking a ladder makes the way up a ladder by hand, and the dropdown says so: %s" % [overlay.room_entry("4").get("ways")])
	choice.select(0)
	choice.item_selected.emit(0)
	await frames(2)
	check(not overlay.room_entry("4").has("ways") and choice.selected == 0, "The words' own takes the hand's kind off: %s" % [overlay.room_entry("4").get("ways")])
	editor.place_item("4", "spot:player", {"at": [3.0, 0.0]}, "Move the player's spot")
	check(near(app.actor.position, app.window.center("4") + Vector3(3.0, 0.0, 0.0)), "The player stands on the player's spot: " + str(app.actor.position))
	editor.place_item("4", "spot:guildmaster", {"at": [-5.0, 5.0], "facing": 180.0}, "Set the guildmaster's spot")
	# FEAT.125: examined, so that no dot follows a name in the room panel (examine_marks_smoke has the dot).
	for who: String in ["guildmaster", "hobbit"]:
		app.mob_db.record_examined(who, "examine " + who, who, "Nothing special.")
	app.room_chars.apply_set([{"id": 77, "name": "the guildmaster", "type": "npc", "desc": "The guildmaster is standing here, watching you."}, {"id": 78, "name": "a hobbit", "type": "npc"}])
	await frames(2)
	check(app.body_view.current == app.body_view.body_room and app.hud.info.present_text().split("\n") == PackedStringArray(["guildmaster", "hobbit"]),
		"The room panel has a row for each who is here: the bare name, with no word after it where the word its verbs take is the name over again: " + app.hud.info.present_text())
	var master: EntityView = app.occupants.views.get(77)
	check(master != null and near(master.position, app.window.center("4") + Vector3(-5.0, 0.0, -5.0)),
		"The guildmaster stands on the guildmaster's spot: " + (str(master.position) if master != null else "missing"))
	check(app.occupants.views.has(78) and not near(app.occupants.views[78].position, app.window.center("4") + Vector3(-5.0, 0.0, -5.0)),
		"Anyone else stands in the ring")
	editor.place_item("4", "slot:quadrant:nw", {"at": [-1.0, 3.0]}, "Move a slot")
	room = app.window.views["4"]
	var found_slot: bool = false
	for candidate: Dictionary in PropSlots.quadrant_slots(RandomNumberGenerator.new(), PropSlots.QUADRANT, room, "quadrant"):
		found_slot = found_slot or near(candidate["position"], Vector3(-1.0, 0.0, -3.0))
	check(found_slot, "The rules offer the moved slot to a landmark")

	# Saving, and reading it back.
	check(app.document.save_overlay(user_file) and not editor.dirty, "Saving clears the unsaved mark")
	var written: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(user_file))
	var square: Dictionary = written["rooms"].get("mume:1004", {})
	check((written["regions"] as Dictionary).is_empty() and not square.is_empty() and square.has("place") and square.has("hand")
		and square.has("remove") and not square.has("note") and not square.has("add") and not square.has("props"),
		"The file holds the hand's changes and none of the reading's: " + str(square.keys()))
	var again := MapOverlay.new()
	again.seeding = RoomSeeding.seeded_items
	check(OverlayIO.load_files(again, [MapOverlay.REGIONS, reading_file, user_file], map), again.error)
	PropsLayerFixture.lay(again, map)
	var live: Array[Dictionary] = overlay.room_items(map, "4")
	var reread: Array[Dictionary] = again.room_items(map, "4")
	var alike: bool = live.size() == reread.size()
	for i: int in range(mini(live.size(), reread.size())):
		alike = alike and live[i]["id"] == reread[i]["id"] and live[i]["origin"] == reread[i]["origin"] \
			and OverlayIO.same(live[i].get("at", []), reread[i].get("at", []))
	check(alike, "The saved file reads back to the same room")

	# Unsaved changes are asked about before they are lost.
	editor.place_item("4", "hand:bench#0", {"at": [-1.5, -5.0], "facing": 0.0}, "Move the bench")
	var ran: Array[bool] = [false]
	editor.confirm_discard(func() -> void: ran[0] = true, "test")
	check(not ran[0] and editor.discard_dialog.visible, "Unsaved changes are asked about first")
	check(editor.discard_dialog.ok_button_text == "Discard and test" and editor.discard_dialog.dialog_text.contains("Discard them and test"),
		"the confirmation names the action, on its button too (FEAT.438): %s" % editor.discard_dialog.ok_button_text)
	editor._on_discard_confirmed()
	editor.discard_dialog.hide()
	check(ran[0] and not editor.dirty, "and discarded only when that is confirmed")

	# Resetting the room.
	editor.reset_room("4")
	check(not overlay.edits_room("4") and item_in(editor.items("4"), "hand:bench#0").is_empty()
		and not item_in(editor.items("4"), chest).is_empty(), "Reset returns the room to what the layers under the file say")

	# Keeping the room's props writes them as the room's own list, and what a hand did to them
	# goes along: a move beside its prop, a removal as a prop left out, and the words as evidence.
	var lamp: String = first_of(editor.items("4"), "lamp")
	var weeds: String = first_of(editor.items("4"), "herbs")
	editor.place_item("4", lamp, {"at": [1.0, -6.0], "facing": 0.0}, "Move the lamp")
	editor.remove_item("4", weeds)
	app.document.keep_room_props()
	var kept_entry: Dictionary = overlay.room_entry("4")
	var kept_lamp: Dictionary = {}
	for value: Variant in kept_entry.get("props", []):
		if MapOverlay.entry_of(value)["prop"] == "lamp":
			kept_lamp = MapOverlay.entry_of(value)
	check(OverlayIO.same(kept_lamp.get("at", []), [1.0, -6.0]) and kept_lamp.get("origin") == "words"
		and not MapOverlay.names_in(kept_entry.get("props", [])).has("herbs") and not kept_entry.has("place") and not kept_entry.has("remove"),
		"Keeping the props carries the hand's move and removal into the list: " + str(kept_entry))
	var kept_holder: Node3D = editor.holder_for("4", "list:lamp#0")
	check(kept_holder != null and near(kept_holder.position, Vector3(1.0, 0.0, 6.0)) and kept_holder.get_meta("origin") == "words",
		"and the lamp stands where the hand put it, still from the words")
	editor.undo()
	check((overlay.room_entry("4").get("remove", []) as Array).has(weeds) and not overlay.room_entry("4").has("props"),
		"Keeping the props can be undone like anything else")
	editor.reset_room("4")
	await check_file_layout(editor, map, overlay, user_file)
	await check_fingerprints(editor, map, overlay, chest)
	await check_recovery(editor, overlay, user_file, chest)
	await check_pointer(editor)
	await check_file_watch(editor, user_file)
	app.queue_free()
	await process_frame
	app = null

## A saved overlay has a line for each thing in it, so that moving one prop changes one line,
## and it reads back to exactly what was saved.
func check_file_layout(editor: OverlayEditor, map: MapCatalogue, overlay: MapOverlay, user_file: String) -> void:
	var chest: String = first_of(editor.items("4"), "chest")
	editor.place_item("4", chest, {"at": [2.5, 3.0], "facing": 90.0}, "Move the chest")
	editor.add_target = {"room": "4", "at": [-2.0, -5.0]}
	editor.add_prop("bench")
	check(app.document.save_overlay(user_file), "The layout test saves")
	var first: PackedStringArray = FileAccess.get_file_as_string(user_file).split("\n")
	var placement: String = JSON.stringify(chest) + ": {\"at\": [2.5, 3.0], \"facing\": 90.0}"
	var chest_lines: int = 0
	for line: String in first:
		if placement in line:
			chest_lines += 1
	check(chest_lines == 1, "A moved prop is one line of the file, and the line says where it went")
	editor.place_item("4", "hand:bench#0", {"at": [-1.0, -5.0], "facing": 0.0}, "Move the bench")
	check(app.document.save_overlay(user_file), "The layout test saves again")
	var second: PackedStringArray = FileAccess.get_file_as_string(user_file).split("\n")
	var differing: int = 0
	for i: int in range(maxi(first.size(), second.size())):
		if i >= first.size() or i >= second.size() or first[i] != second[i]:
			differing += 1
	check(first.size() == second.size() and differing == 1, "Moving one prop changes one line of the file, not %d" % differing)
	var reread: Variant = JSON.parse_string(FileAccess.get_file_as_string(user_file))
	# Written in overlay schema 4 (FEAT.83 step 6, OverlayIO.saved()).
	check(reread is Dictionary and OverlayIO.same(reread, OverlayIO.saved(overlay)["file"]) and int(reread.get("schema", 0)) == OverlaySchema.SCHEMA,
		"The file reads back to exactly what was saved, in schema 4")
	check(FileAccess.get_file_as_string(user_file) == OverlayIO.layout(OverlayIO.saved(overlay)["file"]), "Saving twice writes the same file")
	editor.reset_room("4")

## A change made to one of the words' props that the words now give to something else is caught,
## not applied to it, and can be dropped or kept on what the id names now.
func check_fingerprints(editor: OverlayEditor, map: MapCatalogue, overlay: MapOverlay, chest: String) -> void:
	editor.place_item("4", chest, {"at": [2.5, 3.0], "facing": 90.0}, "Move the chest")
	var entry: Dictionary = overlay.room_entry("4")
	check((entry.get("fingerprints", {}) as Dictionary).has(chest), "A change to one of the words' props records what it was made to")
	check(overlay.stale_edits(map, "4").is_empty(), "and still matches it")
	# The layer is baked again and holds another chest first: the chest the first chest now is was read from other words.
	var layer: Array = (overlay.data["rooms"]["4"]["baked_props"] as Array).duplicate(true)
	var changed: Array = layer.duplicate(true)
	changed.push_front({"prop": "chest", "origin": "words", "builder": "props", "evidence": "contents: an iron-bound chest sits by the wall"})
	overlay.data["rooms"]["4"]["baked_props"] = changed
	overlay.forget_resolved()
	var stale: Array[Dictionary] = overlay.stale_edits(map, "4")
	check(stale.size() == 1 and stale[0]["id"] == chest and stale[0]["state"] == "changed", "The change is caught once the id names another chest: " + str(stale))
	var now: Dictionary = item_in(overlay.room_items(map, "4"), chest)
	check(not now.is_empty() and bool(now["stale"]) and not bool(now["by_hand"]) and not OverlayIO.same(now.get("at", []), [2.5, 3.0]),
		"and is not applied to the other chest")
	check(overlay.check_edits(map)["changed"] == 1, "The whole-file check counts it")
	editor.adopt_stale("4")
	check(overlay.stale_edits(map, "4").is_empty() and bool(item_in(overlay.room_items(map, "4"), chest)["by_hand"]),
		"Keeping it applies it to the chest the id names now")
	# Now the layer stops holding a chest at all.
	overlay.data["rooms"]["4"]["baked_props"] = layer.filter(func(item: Dictionary) -> bool: return RoomProps.kind_of(str(item["prop"])) != "chest")
	overlay.forget_resolved()
	stale = overlay.stale_edits(map, "4")
	check(stale.size() == 1 and stale[0]["state"] == "missing", "A change whose id names nothing is caught too: " + str(stale))
	editor.drop_stale("4")
	check(overlay.stale_edits(map, "4").is_empty() and not (overlay.room_entry("4").get("place", {}) as Dictionary).has(chest),
		"Dropping it takes it out of the file")
	overlay.data["rooms"]["4"]["baked_props"] = layer
	overlay.forget_resolved()
	editor.reset_room("4")
	var square: Array[String] = ["4"]
	app.window.rebuild_rooms(square)

## Unsaved changes are written to a recovery file shortly after they are made, offered back when
## the same overlay is opened again, and gone once they are saved.
func check_recovery(editor: OverlayEditor, overlay: MapOverlay, user_file: String, chest: String) -> void:
	var recovery: String = "user://editor-test-recovery-%d.json" % OS.get_process_id()
	scratch.append(recovery)
	editor.recovery_path = recovery
	editor.recovery_delay = 0.0
	check(app.document.save_overlay(user_file) and not FileAccess.file_exists(recovery), "A saved overlay leaves no recovery file")
	editor.place_item("4", chest, {"at": [-3.0, 2.0], "facing": 45.0}, "Move the chest")
	await frames(3)
	var info: Dictionary = editor.recovery_info()
	check(FileAccess.file_exists(recovery) and str(info.get("overlay", "")) == user_file,
		"An unsaved change is written to the recovery file, with the overlay it was made to")
	# The explorer goes away with the change unsaved, and the same overlay is opened again.
	app.document.load_overlay(user_file)
	check(not (app.overlay.room_entry("4").get("place", {}) as Dictionary).has(chest), "Opening the file again has only what was saved")
	check(editor.recovery_dialog.visible, "and offers the unsaved changes back")
	check(editor.recovery_dialog.get_ok_button().text == "Restore changes" and editor.recovery_dialog.dialog_text.contains(" from "),
		"the recovery says when the changes are from, with Restore changes and Later")
	editor.recovery_dialog.hide()
	check(editor.restore_recovery() and editor.dirty
		and OverlayIO.same((app.overlay.room_entry("4").get("place", {}) as Dictionary).get(chest, {}).get("at", []), [-3.0, 2.0]),
		"Restoring them brings the change back, still unsaved")
	check(app.document.save_overlay(user_file) and not FileAccess.file_exists(recovery), "Saving them clears the recovery file")
	# Later puts them aside, so that the next change made in this session is not written over them.
	editor.place_item("4", chest, {"at": [-3.5, 2.0], "facing": 45.0}, "Move the chest")
	await frames(3)
	app.document.load_overlay(user_file)
	check(editor.recovery_dialog.visible, "Unsaved changes are offered again after another reload")
	editor.recovery_dialog.hide()
	editor.defer_recovery()
	var later: String = editor.deferred_path()
	scratch.append(later)
	check(FileAccess.file_exists(later) and not FileAccess.file_exists(recovery), "Later moves them aside")
	editor.place_item("4", chest, {"at": [-4.0, 2.0], "facing": 45.0}, "Move the chest")
	await frames(3)
	check(FileAccess.file_exists(recovery) and OverlayIO.same(
		(JSON.parse_string(FileAccess.get_file_as_string(later))["rooms"]["mume:1004"]["place"] as Dictionary).get(chest, {}).get("at", []), [-3.5, 2.0]),
		"This session's changes go to the recovery file and leave the ones put aside as they were")
	editor.mark_saved()
	app.document.load_overlay(user_file)
	check(editor.recovery_dialog.visible and editor._offered == later, "The ones put aside are offered when nothing newer is waiting")
	editor.recovery_dialog.hide()
	editor.discard_offered()
	check(not FileAccess.file_exists(later), "and Discard deletes them")
	app.editor.reset_room("4")
	app.document.save_overlay(user_file)
	editor.recovery_path = ""

## A click on a prop selects it, and a drag moves it and writes the move.
func check_pointer(editor: OverlayEditor) -> void:
	# The overlay was loaded again from its file by now, over the real shipped layers, which know nothing of this synthetic map:
	# its props layer is laid again (the word rules' answer for these rooms, as a bake would hold it).
	PropsLayerFixture.lay(app.overlay, app.catalogue)
	var everywhere: Array[String] = []
	everywhere.assign(app.catalogue.rooms.keys())
	app.window.rebuild_rooms(everywhere)
	await frames(2)
	app.rig.follow_enabled = false
	app.rig.focus = app.window.center("4") + Vector3.UP * 0.7
	app.rig.camera.size = 30
	app.rig.camera.h_offset = 0
	app.rig.update_camera()
	await frames(2)
	var target: String = ""
	var holder: Node3D = null
	for item: Dictionary in editor.items("4"):
		var candidate: Node3D = editor.holder_for("4", item["id"])
		if candidate != null and bool(candidate.get_meta("movable", true)) and item["origin"] != "seeded":
			target = item["id"]
			holder = candidate
			break
	check(holder != null, "A movable prop to aim at")
	if holder == null:
		return
	var rect: Rect2 = PropTooltip.screen_rect(app.rig.camera, holder.global_transform, holder.get_meta("extent"))
	var point: Vector2 = rect.get_center()
	var found: Dictionary = PropTooltip.pick(app.rig.camera, app.window.views, point)
	target = str((found["holder"] as Node3D).get_meta("item", "")) if not found.is_empty() else target
	editor.clear_selection()
	push_button(point, true)
	push_button(point, false)
	await frames(1)
	check(editor.selected_item() == target, "A click on a prop selects it: " + editor.selected_item() + " for " + target)
	var start: Vector3 = editor.holder_for("4", target).position
	push_button(point, true)
	var motion := InputEventMouseMotion.new()
	motion.position = point + Vector2(0, 40)
	motion.relative = Vector2(0, 40)
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(motion, true)
	push_button(motion.position, false)
	await frames(2)
	var placed: Dictionary = editor.places("4")
	var after: Node3D = editor.holder_for("4", target)
	check(after != null and after.position.distance_to(start) > 0.5 and bool(editor.item_of("4", target).get("by_hand", false)),
		"A drag moves the prop and writes where it now stands")
	check(placed.has("spot:player"), "The room's places are still there")

	# Several places share the middle of the room; clicking there again takes the next of them,
	# and comes back round.
	editor.select("4")
	var middle: Vector2 = app.rig.camera.unproject_position(app.window.center("4"))
	var taken: Array[String] = []
	for click: int in range(5):
		push_button(middle, true)
		push_button(middle, false)
		await frames(1)
		taken.append(editor.selected_item())
	check(RoomLayout.is_place(taken[0]) and taken[1] != taken[0] and taken[2] != taken[1] and taken[4] == taken[0],
		"Clicking one point again takes the next thing there, round and back: " + str(taken))

	# The room menu gains the editor's items while editing, and loses them again after.
	var floor_point: Vector2 = app.rig.camera.unproject_position(app.window.center("4") + Vector3(-3.0, 0.0, 3.0))
	app.room_menu.show_room_context(floor_point)
	var labels: Array[String] = []
	for index: int in range(app.room_context.item_count):
		labels.append(app.room_context.get_item_text(index))
	check(app.room_context.get_item_text(1) == "Go to this room" and "Add a prop here…" in labels and "Set the guildmaster's spot here" in labels,
		"The room menu offers the editor's items: " + str(labels))
	app.room_menu.on_context_item(OverlayEditor.ITEM_ADD_HERE)
	check(str(editor.add_target.get("room", "")) == "4" and absf(float(editor.add_target["at"][0]) + 3.0) < 0.05
		and absf(float(editor.add_target["at"][1]) + 3.0) < 0.05, "Add a prop here marks the point under the pointer: " + str(editor.add_target))
	# Typing a number into one of the panel's fields keeps the keypad for digits.
	var line: LineEdit = editor.panel.east.get_line_edit()
	line.grab_focus()
	line.edit()
	push_key(KEY_KP_6)
	await frames(1)
	check(app.body_view.current == "4", "The keypad types into the editor's field instead of walking east")
	push_key(KEY_ESCAPE)
	await frames(1)
	check(not editor.editing_text(), "Escape leaves the field")
	# The editor's key is a developer's: dead until the Developer menu is on the bar.
	push_key(KEY_E, true, true)
	await frames(1)
	check(editor.enabled, "Ctrl+Shift+E does nothing while the Developer menu is off")
	app.main_menu.set_developer(true)
	push_key(KEY_F6)
	await frames(1)
	check(editor.enabled, "F6 is free for play and leaves the editor open")
	push_key(KEY_E, true, true)
	await frames(1)
	check(not editor.enabled and not editor.panel.visible, "Ctrl+Shift+E leaves editing")
	app.room_menu.show_room_context(floor_point)
	check(app.room_context.item_count == 2, "Outside editing the room menu is the explorer's own again")
	app.room_context.hide()

## Whether the overlay differs from `before` (JSON) in no room's entry but `room`'s.
func only_room_changed(before: String, room: String) -> bool:
	var was: Dictionary = JSON.parse_string(before)
	var now: Dictionary = JSON.parse_string(JSON.stringify(app.overlay.data))
	(was.get("rooms", {}) as Dictionary).erase(room)
	(now.get("rooms", {}) as Dictionary).erase(room)
	return JSON.stringify(was) == JSON.stringify(now)

static func overlay_position(overlay: MapOverlay, room: String) -> Dictionary:
	var position: Variant = overlay.room_entry(room).get("position")
	return position if position is Dictionary else {}

## The open overlay file, looked at while the explorer runs: changed on disk with nothing unsaved it is
## taken up at once; with changes unsaved it is told of once, and Keep mine or Reload from disk answers it;
## the explorer's own save is never taken for a change.
func check_file_watch(editor: OverlayEditor, user_file: String) -> void:
	# Looked at every frame here, rather than once a second.
	app.document.overlay_watch_seconds = 0.0
	app.document.overlay_watch_due = 0.0
	check(app.document.save_overlay(user_file) and not editor.dirty, "Saved, nothing is unsaved")
	await frames(3)
	var before: int = app.console.all_lines().size()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(user_file))
	var rooms: Dictionary = data.get("rooms", {})
	rooms["mume:1007"] = {"environment": "interior", "server_id": "1007"}
	data["rooms"] = rooms
	check(AtomicFile.write_text(user_file, OverlayIO.layout(data)) == OK, "Another tool writes the file")
	await frames(4)
	check(app.overlay.room_entry("7").get("environment") == "interior" and "Overlay reloaded from disk." in "\n".join(app.console.all_lines().slice(before))
		and not editor.dirty, "Changed on disk with nothing unsaved, the file is taken up: %s" % app.overlay.room_entry("7"))
	# With changes unsaved it is told of once, and not taken up.
	editor.place_item("4", "spot:player", {"at": [2.0, 0.0]}, "Move the player's spot")
	check(editor.dirty, "A change leaves the overlay unsaved")
	before = app.console.all_lines().size()
	rooms["mume:1007"] = {"environment": "outdoor", "server_id": "1007"}
	AtomicFile.write_text(user_file, OverlayIO.layout(data))
	await frames(6)
	var told: String = "\n".join(app.console.all_lines().slice(before))
	check(not app.document.disk_changed.is_empty() and app.overlay.room_entry("7").get("environment") == "interior" and told.count("changed on disk") == 1
		and editor.panel.disk_row.visible and editor.panel.disk_label.visible,
		"With changes unsaved the change on disk is told of once, and the File section offers the two answers: " + told)
	app.document.keep_unsaved_overlay()
	check(app.document.disk_changed.is_empty() and not editor.panel.disk_row.visible and editor.dirty and app.overlay.room_entry("7").get("environment") == "interior",
		"Keep mine keeps the changes here and hides the answers")
	await frames(3)
	check("\n".join(app.console.all_lines().slice(before)).count("changed on disk") == 1, "and the change it kept is not told of again")
	# Reload from disk asks first, and then takes the file up in place of the changes here.
	rooms["mume:1007"] = {"environment": "interior", "note": "written elsewhere", "server_id": "1007"}
	AtomicFile.write_text(user_file, OverlayIO.layout(data))
	await frames(4)
	check(not app.document.disk_changed.is_empty(), "A further change on disk is told of again")
	app.document.reload_overlay_from_disk()
	check(editor.discard_dialog.visible and app.overlay.room_entry("7").get("note", "") == "", "Reload from disk asks before dropping the changes here")
	editor._on_discard_confirmed()
	editor.discard_dialog.hide()
	check(app.overlay.room_entry("7").get("note") == "written elsewhere" and not editor.dirty and app.document.disk_changed.is_empty() and not editor.panel.disk_row.visible,
		"and then takes the file up as it is on disk: %s" % app.overlay.room_entry("7"))
	# The explorer's own save is not taken for a change.
	editor.place_item("4", "spot:player", {"at": [1.5, 0.0]}, "Move the player's spot")
	before = app.console.all_lines().size()
	check(app.document.save_overlay(user_file), "The explorer saves")
	await frames(4)
	var after_save: String = "\n".join(app.console.all_lines().slice(before))
	check(not "reloaded from disk" in after_save and not "changed on disk" in after_save and app.document.disk_changed.is_empty(),
		"and its own save is not taken for a change made elsewhere: " + after_save)
	# A save never writes over a file changed on disk that the watch has not looked at yet (the user, 2026-09-30:
	# "do not overwrite newer file"): the file stays, the game's version goes beside it, and it is told of once.
	app.document.overlay_watch_seconds = 3600.0
	app.document.overlay_watch_due = 3600.0
	data = JSON.parse_string(FileAccess.get_file_as_string(user_file))
	rooms = data.get("rooms", {})
	rooms["mume:1008"] = {"note": "landed meanwhile", "server_id": "1008"}
	data["rooms"] = rooms
	AtomicFile.write_text(user_file, OverlayIO.layout(data))
	var newer: String = FileAccess.get_md5(user_file)
	editor.place_item("4", "spot:player", {"at": [1.0, 0.0]}, "Move the player's spot")
	before = app.console.all_lines().size()
	var refused: bool = not app.document.save_overlay(user_file)
	var beside_files: Array[String] = []
	for name: String in DirAccess.get_files_at(user_file.get_base_dir()):
		if name.begins_with(user_file.get_file().get_basename() + ".game-"):
			beside_files.append(user_file.get_base_dir().path_join(name))
	scratch.append_array(beside_files)
	var beside_holds: bool = beside_files.size() == 1 and "spot:player" in FileAccess.get_file_as_string(beside_files[0])
	told = "\n".join(app.console.all_lines().slice(before))
	check(refused and FileAccess.get_md5(user_file) == newer and beside_holds and editor.dirty and not app.document.disk_changed.is_empty()
		and told.count("changed on disk") == 1,
		"A save over a file changed on disk keeps the file, writes the game's version beside it and says so: %s %s" % [beside_files, told])
	# Keep mine is the user's word to write over it.
	app.document.keep_unsaved_overlay()
	check(app.document.save_overlay(user_file) and FileAccess.get_md5(user_file) != newer and not editor.dirty,
		"After Keep mine the save writes over the file")
	app.document.overlay_watch_seconds = 1.0

func push_key(code: Key, ctrl: bool = false, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.ctrl_pressed = ctrl
		event.shift_pressed = shift
		event.pressed = pressed
		root.push_input(event)

func push_button(point: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.global_position = point
	event.button_index = MOUSE_BUTTON_LEFT
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.pressed = pressed
	root.push_input(event, true)
