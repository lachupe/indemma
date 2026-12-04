# tier: map
extends "res://tests/test_support.gd"

# The hooks features plug into, one check each. A feature added to the explorer is given the
# explorer as `app`, joins the tree, forgets what it saw when the link drops and keeps the keypad
# off the world while it is typed into; a command it sends goes to MUME, echoed or not. A flag
# source's words reach the room panel's flags line. A context provider's items stand in the room
# menu, and an item picked from it is routed to the provider by its id while the explorer's and
# the editor's keep going where they went. The HUD takes a side panel and a skill after it was
# built, and shows the skills bar only while something in it is visible. An appearance hook
# decides a creature's body before the catalogue reads its name, the first answer winning.
#
#   ./run.sh --headless --script tests/hooks_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

## A feature that does nothing but say what happened to it.
class Dummy extends Node:
	var contexts: Contexts = null
	var ready_with_contexts: bool = false
	var forgotten: int = 0
	var editing: bool = false

	func bind_contexts(given: Contexts) -> void:
		contexts = given

	func _ready() -> void:
		ready_with_contexts = contexts != null

	func forget() -> void:
		forgotten += 1

	func typing() -> bool:
		return editing

## A context provider owning ids 400-499.
class Provider extends RefCounted:
	var asked_room: String = ""
	var handled: Array[int] = []

	func context_items(_point: Vector2, room_id: String) -> Array:
		asked_room = room_id
		return [["Greet the keeper", 401], ["-"], ["Buy (closed)", 402, true]]

	func context_action(id: int) -> bool:
		if id < 400 or id > 499:
			return false
		handled.append(id)
		return true

var app: Node3D
var failed: bool = false

func _initialize() -> void:
	call_deferred("run")

func aim(id: String) -> Vector2:
	app.rig.follow_enabled = false
	app.rig.focus = app.window.center(id) + Vector3.UP * 0.7
	app.rig.camera.size = 48
	app.rig.camera.h_offset = 0
	app.rig.update_camera()
	return app.rig.camera.unproject_position(app.window.center(id) + Vector3(2, 0, 2))

func item_index(menu: PopupMenu, text: String) -> int:
	for index: int in range(menu.item_count):
		if menu.get_item_text(index) == text:
			return index
	return -1

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	var link := OfflineLink.new()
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

	# -- Features --
	var dummy := Dummy.new()
	app.add_feature(dummy)
	check(dummy.ready_with_contexts and dummy.contexts == app.contexts, "a feature is given the typed contexts before its _ready")
	check(dummy.get_parent() == app and dummy in app.features, "a feature joins the tree and the list")
	var plain := Node.new()
	app.add_feature(plain)
	check(plain.get_parent() == app, "a feature with no bind_contexts, forget or typing is taken in too")
	check(not app.input_controller.editing_field(), "nothing is typed into to begin with")
	dummy.editing = true
	check(app.input_controller.editing_field(), "a feature that is typed into keeps the keypad off the world")
	dummy.editing = false
	check(not app.input_controller.editing_field(), "and gives it back")
	app.session_controller.on_link_state("disconnected")
	check(dummy.forgotten == 1, "a feature forgets when the link drops")

	# -- Commands --
	var lines: int = app.console.all_lines().size()
	app.session_controller.sink.send("look chest", false)
	check(link.sent.back() == "look chest", "a quiet command is sent")
	check(app.console.all_lines().size() == lines, "and kept out of the transcript")
	app.session_controller.sink.send("open chest")
	check(link.sent.back() == "open chest" and app.console.all_lines().size() == lines + 1,
		"an echoed command is sent and shown")

	# -- Flags --
	app.flag_sources.append(func(room_id: String) -> PackedStringArray:
		return PackedStringArray(["hooked " + room_id]))
	check("hooked 5" in app.room_flags("5"), "a flag source's words are among the room's flags")
	app.update_room_details()
	# Since 7613ea0ac (HUD v1 second round, merged in 60bb172cb) the flags line beside the name holds only the symbols of
	# InfoBar.SYMBOLS; a word without one is on its hover and in the Details window's Kind (flag_words()).
	check(app.hud.info.flag_words()[-1] == "hooked " + app.body_view.current and app.hud.info.flags.tooltip_text.ends_with("hooked " + app.body_view.current),
		"and reach the flags line's hover and Details: %s" % app.hud.info.flags.tooltip_text)

	# -- Room menu --
	var provider := Provider.new()
	app.context_providers.append(provider)
	var point: Vector2 = aim("5")
	app.room_menu.show_room_context(point)
	var menu: PopupMenu = app.room_context
	check(menu.visible and provider.asked_room == "5", "the provider is asked about the room under the pointer")
	check(menu.get_item_text(1) == "Go to this room", "the explorer's own item keeps its place")
	var greet: int = item_index(menu, "Greet the keeper")
	var buy: int = item_index(menu, "Buy (closed)")
	check(greet > 1 and menu.get_item_id(greet) == 401 and not menu.is_item_disabled(greet), "a provider's item stands in the menu")
	check(buy > greet + 1 and menu.is_item_separator(buy - 1), "a provider's separator stands between its items")
	check(buy > 0 and menu.is_item_disabled(buy), "a provider's item can be disabled")
	app.room_menu.on_context_item(401)
	check(provider.handled == [401] and not menu.visible, "an item from the provider's range is routed to it")
	app.room_menu.on_context_item(250)
	check(provider.handled == [401], "an id nobody owns is dropped")
	app.room_menu.on_context_item(101)
	check(provider.handled == [401], "the editor's ids never reach the providers")

	# -- HUD --
	var hud: Hud = app.hud
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(200, 100)
	panel.visible = false
	hud.add_side_panel(panel)
	check(panel.get_parent() == hud.base and panel in hud.side, "a side panel joins the HUD layer and the side list")
	panel.visible = true
	await settle()
	check(panel.position.y >= hud.minimap.get_rect().end.y and panel.get_rect().end.x <= hud.screen.x,
		"a side panel shown stands under the minimap")
	panel.visible = false
	var had_bar: bool = hud.skills.visible
	check(not had_bar, "the skills bar is hidden with nothing in it")
	var skill := Button.new()
	skill.text = "Hide"
	skill.visible = false
	hud.add_skill(skill)
	check(skill.get_parent() == hud.skills and not hud.skills.visible, "a hidden skill leaves the bar hidden")
	skill.visible = true
	check(hud.skills.visible, "a visible skill shows the bar")
	skill.visible = false
	check(not hud.skills.visible, "and hiding it hides the bar again")

	# -- Appearance --
	var occupants: RoomOccupants = app.occupants
	var archetypes: Array = occupants.catalogue.archetypes.keys()
	var wanted: String = str(archetypes[0]) if not archetypes.is_empty() else ""
	var mob: Dictionary = {"id": 900, "name": "a peculiar test creature"}
	var before: Dictionary = RoomOccupantsBodies.appearance_for(occupants, mob)
	occupants.appearance_hooks.append(func(_mob: Dictionary, _identity: String) -> Dictionary:
		return {})
	occupants.appearance_hooks.append(func(_mob: Dictionary, identity: String) -> Dictionary:
		return {"archetype": wanted, "tint": Color(0.1, 0.2, 0.3)} if identity.contains("peculiar") else {})
	occupants.appearance_hooks.append(func(_mob: Dictionary, _identity: String) -> Dictionary:
		return {"tint": Color(0.9, 0.9, 0.9)})
	var after: Dictionary = RoomOccupantsBodies.appearance_for(occupants, mob)
	check(str(after.get("archetype", "")) == wanted and after.get("tint") == Color(0.1, 0.2, 0.3),
		"the first appearance hook with an answer overrides the catalogue (was %s)" % str(before.get("archetype", "")))
	check(after.has("model"), "the hook's fields are laid over a whole appearance")
	occupants.appearance_hooks.clear()
	check(RoomOccupantsBodies.appearance_for(occupants, mob) == before, "without hooks the catalogue decides again")

	if failed:
		end_test(1)
		return
	print("Hooks smoke OK")
	end_test(0)
