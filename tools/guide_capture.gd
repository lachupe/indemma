extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const LINES: PackedStringArray = [
	"Gandalf says 'Well met. Are you ready to leave?'", "You nod.", "A Bree guard yawns.",
	"\u001b[32mGandalf tells the group 'We leave by the east gate.'\u001b[0m",
	"\u001b[32mYou tell the group 'Lead on.'\u001b[0m",
	"A stray dog wags its tail.", "Gandalf smiles.", "You are thirsty.",
]
const ROOM_LINES: PackedStringArray = [
	"\u001b[32mOld East Road\u001b[0m", "A leather backpack lies here.", "A loaf of bread has been left here.", "A torch lies here.",
	"\u001b[33mGandalf the Grey is standing here.\u001b[0m", "\u001b[33mA Bree guard is standing here.\u001b[0m",
	"\u001b[33mA stray dog is resting here.\u001b[0m", "Exits: east, south, west.", "", "*W CB>",
]

const NOON: Dictionary = {"precision": "minute", "hour": 13, "minute": 0, "dawnHour": 6, "duskHour": 20, "season": "Summer",
	"day": 12, "monthName": "Forelithe", "year": 2901}
const PING_MS: float = 24.0
const REST := Vector2(3.0, 486.0)

var app: Node3D
var link: OfflineLink
var out: String = "user://guide_capture"
var dry: bool = false


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	dry = HeadlessWorld.flag("dry")
	if not dry and not HeadlessWorld.require_drawing("tools/guide_capture.gd"):
		quit(1)
		return
	var limit: float = float(HeadlessWorld.argument("limit", "840"))
	create_timer(limit).timeout.connect(func() -> void:
		push_warning("guide capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	app = HeadlessWorld.open_world(self, "guide_capture")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	link.attached = true
	link.driving = true
	app.link.free()
	app.link = link
	root.add_child(app)
	current_scene = app
	app.readers.use_clock(link.clock)
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	app.startup_watch.begin_load(map_path, OverlaySchema.GAME_OVERLAY)
	while app.loading:
		await process_frame
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	var room: String = HeadlessWorld.argument("room", "117089")
	var which_set: String = HeadlessWorld.argument("set", "all")
	await stand_in(room)
	app.contexts.session.set_profile({"name": "Tester", "race": "man", "sex": "male", "class": "ranger"})
	app.actor.marks.set_spirit(false)
	app.profiles_controller.apply_appearance(true)
	app.actor.marks.set_spirit(false)
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10, "next-level-xp": 250})])
	link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44,
		"mood": "prudent", "spell-effort": "normal", "ride": false, "climb": null, "swim": false, "sneak": null, "hidden": false,
		"position": "standing"})])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "prudent",
		"affects": ["armour", "bless"], "condition": ["thirsty"], "wounds": []})])
	link.feed([ProtocolFrames.session_state()])
	link.feed([ProtocolFrames.frame(Protocol.MMAPPER_TIME_STATE, NOON)])
	link.feed([ProtocolFrames.frame(Protocol.MMAPPER_CHAR_SKILLS, {"complete": true, "rows": [
		{"name": "rescue", "knowledge": "Good"}, {"name": "escape", "knowledge": "Good"}, {"name": "kick", "knowledge": "Good"}]})])
	steady_strip()
	await people_and_things(room)
	await loading_gone()
	for line: String in ROOM_LINES + LINES:
		link.feed([ProtocolFrames.terminal_output(line + "\r\n", "mud", false)])
	fill_log()
	if which_set == "fight":
		await capture_fight()
	elif which_set == "column":
		await capture_column()
	elif which_set == "page":
		await capture_page(HeadlessWorld.argument("page", ""))
	else:
		if which_set != "world":
			await capture_ui()
		if which_set != "ui":
			await capture_world(room)
	quit(0)


func fill_log() -> void:
	for line: String in LINES:
		link.feed([ProtocolFrames.frame(Protocol.MMAPPER_LOG_LINE, {"plain": AnsiText.strip(line), "text": line, "priority": 2,
			"route": "log", "tags": ["text"]})])


func steady_strip() -> void:
	app.hud.link.show_state("connected", "connected", "driving")
	app.window.tooltip.hide()
	for node: Node in root.find_children("*", "FrameStats", true, false):
		(node as Control).hide()
	var quality: LinkQuality = app.hud.link.quality
	quality.launch = func() -> void: pass
	quality.live = true
	for _sample: int in range(LinkQuality.WINDOW):
		quality.take(PING_MS)


func rest_pointer() -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * REST
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	if not dry:
		root.warp_mouse(REST)


func show_hud(on: bool) -> void:
	for layer: Node in app.hud.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = on
	app.window.tooltip.visible = on


func capture_fight() -> void:
	link.feed([ProtocolFrames.room_chars_set([
		{"id": 3, "name": "*Gandalf*", "type": "ally", "fighting": 7},
		{"id": 7, "name": "a big orc", "type": "npc", "fighting": 3},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
	])])
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})])
	app.hud.target.targets.select(8)
	await take("bar-fight")


func capture_ui() -> void:
	await take("hud-calm")
	await capture_column()

	app.commands.run("#select Gandalf")
	await take("target-card")
	app.commands.run("#dismiss")
	app.hud.target.targets.show(-1)
	app.hud.target.targets.drop_pick()

	app.commands.run("#mode transcript")
	await take("transcript")
	app.commands.run("#mode log")

	await take_corner("stat-numbers")
	app.commands.run("#peek stat")
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "prudent",
		"affects": ["armour", "bless"], "condition": ["thirsty"], "wounds": [],
		"text": "OB: 60%, DB: 42%, PB: 55%, Armour: 66%. Wimpy: 30. Mood: prudent.\nNeeded: 250 xp, 0 tp. Gold: 12.\nAffected by:\n- armour\n- bless"})])
	await take_corner("stat-text")
	for peek: Node in root.find_children("*", "StatPeek", true, false):
		if peek is StatPeek:
			(peek as StatPeek).close()

	app.commands.run("#prompt gtell: tell group $0")
	type_in_prompt("regroup at the east gate")
	await take("prompt-gtell")
	leave_prompt()
	app.commands.run("#prompt -pick=tellers -value=Gandalf tell: tell $0")
	type_in_prompt("where now?")
	await take("prompt-tell")
	leave_prompt()

	await capture_fight()

	link.feed([ProtocolFrames.char_vitals({"opponent": "", "opponent-hits": "", "position": "standing"})])
	app.hud.target.targets.drop_pick()
	var door_room: String = HeadlessWorld.argument("door-room", "117095")
	await stand_in(door_room)
	await people_and_things(door_room)
	fill_log()
	link.feed([ProtocolFrames.frame(Protocol.MMAPPER_ROOM_DOOR, {"room": int(app.catalogue.room_table.server_of(door_room)), "doors": [
		{"dir": HeadlessWorld.argument("door", "e"), "name": "gate", "state": "closed"}]})])
	await take("bar-door")

	app.main_menu.open_settings(SettingsWindow.INTERFACE)
	await take("settings-interface")
	app.main_menu.open_settings(SettingsWindow.CONNECTION)
	show_built_in_core()
	await take("settings-connection")
	app.main_menu.open_settings(SettingsWindow.CLIENT)
	await take("settings-client")
	app.main_menu.close_settings()

	app.commands.run("#window map")
	await take("large-map")
	app.commands.run("#window map")

	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1}]])
	steady_strip()
	link.feed([[Protocol.MMAPPER_CHAR_EQUIPMENT, {"owner": "you", "items": [
		{"slot": "head", "label": "worn on head", "name": "a reinforced leather helm", "count": 1, "condition": "flawless", "flags": []},
		{"slot": "body", "label": "worn on body", "name": "a weathered travelling cloak", "count": 1, "condition": "good", "flags": []},
		{"slot": "wielded", "label": "wielded", "name": "a steel longsword", "count": 1, "condition": "flawless", "flags": []},
		{"slot": "back", "label": "worn on back", "name": "a leather backpack", "count": 1, "condition": "good", "flags": ["container"]},
	]}]])
	link.feed([[Protocol.MMAPPER_CHAR_INVENTORY, {"items": [
		{"name": "a loaf of waybread", "count": 3, "condition": null, "flags": []},
		{"name": "a waterskin", "count": 1, "condition": "full", "flags": []},
		{"name": "a brass lantern", "count": 1, "condition": "lit", "flags": []},
		{"name": "a healing herb", "count": 2, "condition": null, "flags": []},
	]}]])
	app.commands.run("#window inventory")
	await take("inventory")
	app.commands.run("#window inventory")

	app.trade_windows.open_shop("Angdil")
	link.feed([[Protocol.MMAPPER_SHOP_LIST, {"keeper": "Angdil", "query": "", "paged": false, "complete": true, "rows": [
		{"number": 470, "count": 41, "name": "blood-encrusted helms", "singular": "blood-encrusted helm",
			"condition": "flawless", "age": "new", "priceCopper": 9700, "priceText": "4 gold 17 silver", "group": 0},
		{"number": 513, "count": 14, "name": "great helms", "singular": "great helm",
			"condition": "flawless", "age": "new", "priceCopper": 17500, "priceText": "8 gold 15 silver", "group": 0},
		{"number": 636, "count": 32, "name": "reinforced leather helms", "singular": "reinforced leather helm",
			"condition": "flawless", "age": "new", "priceCopper": 441, "priceText": "4 silver 41 copper", "group": 1},
	]}]])
	steady_strip()
	await take("shop-keeper")
	app.trade_windows.close_all()

	await stand_in("3184")
	await people_and_things("3184")
	fill_log()
	steady_strip()
	app.commands.run("#view third")
	await take("hud-third")
	app.commands.run("#view high")


func capture_column() -> void:
	await take_part("column", app.hud.toolbox)
	app.hud.toolbox.button_of(&"game.war").pressed.emit()
	for window: Node in root.find_children("*", "GlobalReaderWindow", true, false):
		await take_part("war-window", window as Control)
		(window as GlobalReaderWindow).close()


func capture_page(id: String) -> void:
	root.size = Vector2i(1280, 720)
	app.hud.menu.registry.run(&"help.guide")
	for i: int in range(10):
		await process_frame
	var index: int = app.guide.order.find(id)
	if index < 0:
		push_error("The guide has no page " + id)
		return
	app.guide.go_to(index)
	await take("page-" + id)


func take_part(name: String, control: Control) -> void:
	await take(name)
	if dry:
		return
	var image: Image = root.get_texture().get_image()
	var box := Rect2i(root.get_final_transform() * control.get_global_rect())
	image.get_region(box).save_png(out.path_join(name + "-crop.png"))


func show_built_in_core() -> void:
	for node: Node in root.find_children("*", "ConnectionPage", true, false):
		var page := node as ConnectionPage
		page.mode_picker.select(0)
		page.update_preview()


func capture_world(room: String) -> void:
	show_hud(false)
	app.readers.world_clock.set_preview(13.0, 0.0, &"sky.time.noon")
	app.readers.weather.set_preview("clear", "", "", &"sky.weather.clear")
	for shot: Dictionary in world_shots(room):
		app.readers.world_clock.set_preview(float(shot.get("hour", 13.0)), 0.0, &"sky.time.noon")
		app.readers.weather.set_preview(str(shot.get("weather", "clear")), "", "", StringName("sky.weather." + str(shot.get("weather", "clear"))))
		if app.body_view.body_room != str(shot["room"]):
			await stand_in(str(shot["room"]))
			await people_and_things(str(shot["room"]))
		app.commands.run("#view " + str(shot["view"]))
		await take(str(shot["name"]))
	show_hud(true)
	app.readers.world_clock.stop_preview()
	app.readers.weather.stop_preview()


func world_shots(room: String) -> Array[Dictionary]:
	var shots: Array[Dictionary] = [
		{"name": "world-high", "room": room, "view": "high"},
		{"name": "world-first", "room": room, "view": "first"},
		{"name": "world-night", "room": room, "view": "high", "hour": 1.0},
		{"name": "world-rain", "room": room, "view": "high", "weather": "rain"},
		{"name": "inst-outside", "room": "117097", "view": "high"},
		{"name": "world-third", "room": "3184", "view": "third"},
		{"name": "mini-outside", "room": "117487", "view": "high"},
		{"name": "mini-inside", "room": "117488", "view": "high"},
		{"name": "world-fp-indoor", "room": "117488", "view": "first"},
	]
	var named: PackedStringArray = HeadlessWorld.list("shots")
	if named.is_empty():
		return shots
	var chosen: Array[Dictionary] = []
	for one: String in named:
		var parts: PackedStringArray = one.split(":")
		if parts.size() >= 2:
			chosen.append({"name": "try-%s-%s" % [parts[0], parts[1]], "room": parts[0], "view": parts[1]})
			continue
		chosen.append_array(shots.filter(func(shot: Dictionary) -> bool: return shot["name"] == one))
	return chosen


func stand_in(room: String) -> void:
	app.navigator.confirm_room(room, true)
	tell_room(room)
	rest_pointer()
	for i: int in range(90):
		await process_frame
	if not dry:
		await HeadlessWorld.view_drawn(self, app, room, 60.0)
		await HeadlessWorld.settle_ground(self, app, 60.0)


func tell_room(room: String) -> void:
	var rooms: RoomTable = app.catalogue.room_table
	var server: String = rooms.server_of(room)
	if server.is_empty():
		return
	var exits: Dictionary = {}
	for way: String in app.catalogue.exits_of(room):
		exits[way.left(1)] = {}
	link.feed([ProtocolFrames.frame(Protocol.ROOM_INFO, {"id": int(server), "name": rooms.name_of(room), "exits": exits})])


func people_and_things(room: String) -> void:
	var rooms: RoomTable = app.catalogue.room_table
	var server: String = rooms.server_of(room)
	link.feed([ProtocolFrames.group_set([
		{"id": 1, "name": "Tester", "type": "you", "mapid": int(server)},
		{"id": 2, "name": "Gandalf", "type": "ally", "mapid": int(server), "hp": 80, "maxhp": 100, "mana": 70, "maxmana": 90,
			"mp": 60, "maxmp": 80},
	])])
	var people: Array = [{"id": 3, "name": "*Gandalf*", "type": "ally", "position": "standing"}]
	if rooms.field(room, "area") == "Bree":
		people.append({"id": 4, "name": "a Bree guard", "type": "npc", "position": "standing"})
		people.append({"id": 5, "name": "a stray dog", "type": "npc", "position": "resting"})
	link.feed([ProtocolFrames.room_chars_set(people)])
	if not server.is_empty():
		link.feed([ProtocolFrames.room_contents({"serverId": int(server)}, [
			ProtocolFrames.room_object(0, "A torch lies here.", {"name": "a torch", "keyword": "torch"}),
			ProtocolFrames.room_object(1, "A loaf of bread has been left here.", {"name": "a loaf of bread", "keyword": "bread"}),
			ProtocolFrames.room_object(2, "A leather backpack lies here.", {"name": "a leather backpack", "keyword": "backpack", "container": true}),
		])])
	for i: int in range(20):
		await process_frame


func loading_gone() -> void:
	var waited: float = 0.0
	while app.loading_panel.visible and waited < 180.0:
		await create_timer(1.0).timeout
		waited += 1.0


func type_in_prompt(words: String) -> void:
	for prompt: Node in root.find_children("*", "PromptField", true, false):
		var field: LineEdit = prompt.get("field")
		if field != null:
			field.text = words
			field.caret_column = words.length()


func leave_prompt() -> void:
	app.commands.run("#leave")
	for prompt: Node in root.find_children("*", "PromptField", true, false):
		(prompt as Control).hide()


func facts() -> String:
	var seen: PackedStringArray = []
	for kind: String in ["DoorRow", "TargetBar", "PromptField", "StatPeek", "StatsBar", "SettingsWindow"]:
		for node: Node in root.find_children("*", kind, true, false):
			var control := node as Control
			seen.append("%s %s %s" % [kind, "shown" if control.is_visible_in_tree() else "hidden", control.get_global_rect()])
	seen.append("people %d things %d" % [app.hud.info.people_list.rows.size(), app.hud.info.things_list.rows.size()])
	seen.append("at %s body %s observed %s chars %d" % [app.body_view.current, app.body_view.body_room, app.navigator.body_observed(), app.room_chars.order.size()])
	return "; ".join(seen)


func take(name: String) -> void:
	rest_pointer()
	app.window.tooltip.hide()
	for i: int in range(30):
		await process_frame
	if not dry:
		await HeadlessWorld.view_drawn(self, app, app.body_view.body_room, 60.0)
	print("guide capture: %s: %s" % [name, facts()])
	if dry:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))


func take_corner(name: String) -> void:
	await take(name)
	if dry:
		return
	var image: Image = root.get_texture().get_image()
	var box := Rect2i(image.get_width() - 700, image.get_height() - 520, 700, 520)
	var crop: Image = image.get_region(box)
	crop.resize(box.size.x * 2, box.size.y * 2, Image.INTERPOLATE_LANCZOS)
	crop.save_png(out.path_join(name + "-crop.png"))
