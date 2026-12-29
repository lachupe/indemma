extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

const LINES: PackedStringArray = [
	"Old East Road", "A stray dog is here, sniffing about.", "Gandalf the Grey is standing here.",
	"A Bree guard is standing here.", "A torch lies here.", "Exits: east, south, west.",
	"Gandalf says 'Well met. Are you ready to leave?'", "You nod.", "The sun rises in the east.",
	"A Bree guard yawns.", "Gandalf tells the group 'We leave by the east gate.'", "You are thirsty.",
]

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
	var limit: float = float(HeadlessWorld.argument("limit", "420"))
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
	app.hud.frame.set_profile("man", "Tester")
	link.feed([ProtocolFrames.char_name("Tester")])
	link.feed([ProtocolFrames.char_status_vars({"name": "Tester", "level": 10, "next-level-xp": 250})])
	link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44,
		"mood": "prudent", "spell-effort": "normal"})])
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "prudent",
		"affects": ["armour", "bless"], "condition": ["thirsty"], "wounds": []})])
	link.feed([ProtocolFrames.group_set([{"id": 1, "name": "Tester", "type": "you"}, {"id": 2, "name": "Gandalf", "type": "player"}])])
	await people_and_things(room)
	for line: String in LINES:
		link.feed([ProtocolFrames.terminal_output(line + "\r\n", "mud", false)])
	await loading_gone()
	if which_set == "fight":
		await capture_fight()
	else:
		if which_set != "world":
			await capture_ui()
		if which_set != "ui":
			await capture_world(room)
	quit(0)


func capture_fight() -> void:
	link.feed([ProtocolFrames.room_chars_set([
		{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
	])])
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})])
	app.commands.run("#target orc")
	await take("bar-fight")


func capture_ui() -> void:
	await take("hud-calm")

	app.commands.run("#select Gandalf")
	await take("target-card")
	app.commands.run("#select")
	app.commands.run("#dismiss")

	app.commands.run("#mode transcript")
	await take("transcript")
	app.commands.run("#mode log")

	await take_corner("stat-numbers")
	app.commands.run("#peek stat")
	link.feed([ProtocolFrames.char_stat({"ob": 60, "db": 42, "pb": 55, "armour": 66, "wimpy": 30, "mood": "prudent",
		"affects": ["armour", "bless"], "condition": ["thirsty"], "wounds": [],
		"text": "OB: 60%, DB: 42%, PB: 55%, Armour: 66%. Wimpy: 30. Mood: prudent.\nNeeded: 250 xp, 0 tp. Gold: 12.\nAffected by:\n- armour\n- bless\n- thirsty"})])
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

	link.feed([ProtocolFrames.room_chars_set([
		{"id": 7, "name": "a big orc", "type": "npc", "position": "resting"},
		{"id": 8, "name": "a big orc", "type": "npc", "fighting": "you"},
	])])
	link.feed([ProtocolFrames.char_vitals({"opponent": "a big orc", "opponent-hits": "hurt", "position": "fighting"})])
	app.commands.run("#target orc")
	await take("bar-fight")

	link.feed([ProtocolFrames.char_vitals({"opponent": "", "position": "standing"})])
	var door_room: String = HeadlessWorld.argument("door-room", "105224")
	await stand_in(door_room)
	await people_and_things(door_room)
	await take("bar-door")

	app.main_menu.open_settings(SettingsWindow.INTERFACE)
	await take("settings-interface")
	app.main_menu.open_settings(SettingsWindow.CONNECTION)
	await take("settings-connection")
	app.main_menu.open_settings(SettingsWindow.CLIENT)
	await take("settings-client")
	app.main_menu.close_settings()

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

	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "trade": 1}]])
	app.trade_windows.open_shop("Angdil")
	link.feed([[Protocol.MMAPPER_SHOP_LIST, {"keeper": "Angdil", "query": "", "paged": false, "complete": true, "rows": [
		{"number": 470, "count": 41, "name": "blood-encrusted helms", "singular": "blood-encrusted helm",
			"condition": "flawless", "age": "new", "priceCopper": 9700, "priceText": "4 gold 17 silver", "group": 0},
		{"number": 513, "count": 14, "name": "great helms", "singular": "great helm",
			"condition": "flawless", "age": "new", "priceCopper": 17500, "priceText": "8 gold 15 silver", "group": 0},
		{"number": 636, "count": 32, "name": "reinforced leather helms", "singular": "reinforced leather helm",
			"condition": "flawless", "age": "new", "priceCopper": 441, "priceText": "4 silver 41 copper", "group": 1},
	]}]])
	await take("shop-keeper")
	app.trade_windows.close_all()


func capture_world(room: String) -> void:
	app.readers.world_clock.set_preview(13.0, 0.0, &"sky.time.noon")
	app.readers.weather.set_preview("clear", "", "", &"sky.weather.clear")
	await stand_in(room)
	app.commands.run("#view high")
	await take("world-high")
	app.commands.run("#view first")
	await take("world-first")
	app.commands.run("#view high")
	app.readers.world_clock.set_preview(1.0, 0.0, &"sky.time.night")
	await take("world-night")
	app.readers.world_clock.set_preview(13.0, 0.0, &"sky.time.noon")
	app.readers.weather.set_preview("rain", "", "", &"sky.weather.rain")
	await take("world-rain")
	app.readers.weather.set_preview("clear", "", "", &"sky.weather.clear")
	await stand_in("117097")
	app.commands.run("#view high")
	await take("inst-outside")
	app.commands.run("#view third")
	await take("world-third")
	app.commands.run("#view high")
	await stand_in("14967")
	await take("moria-gate")
	await stand_in("34357")
	await take("moria-inside")
	await stand_in("117487")
	await take("mini-outside")
	await stand_in("117488")
	await take("mini-inside")
	app.commands.run("#view first")
	await take("world-fp-indoor")
	app.commands.run("#view high")
	app.readers.world_clock.stop_preview()
	app.readers.weather.stop_preview()


func stand_in(room: String) -> void:
	app.navigator.confirm_room(room, true)
	for i: int in range(90):
		await process_frame


func people_and_things(room: String) -> void:
	link.feed([ProtocolFrames.room_chars_set([
		{"id": 3, "name": "Gandalf", "type": "player", "position": "standing"},
		{"id": 4, "name": "a Bree guard", "type": "npc", "position": "standing"},
		{"id": 5, "name": "a stray dog", "type": "npc", "position": "resting"},
	])])
	var server: String = app.catalogue.room_table.server_of(room)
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
	for i: int in range(30):
		await process_frame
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
