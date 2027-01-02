extends SceneTree

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Store = preload("res://src/runtime/profile/profile_store.gd")
const Races = preload("res://src/runtime/profile/profile_races.gd")

const PLAYED: String = "Tester"
const LEVER_ROOM: String = "6578299"
const CORE: String = "# Everyday\n#alias k=kill $target\n#alias heal=cast 'cure light' $0\n#alias gt=tell group $0\n#alias eat=get bread pack;eat bread\n" \
	+ "# Things that happen\n#event >enter room=#show banner You reach $event.name\n#event >aimed target=#show notice Target: $event.word\n" \
	+ "#event >gone disconnected=#show log the link is down\n"
const OWN: String = "#include core\n# Mine alone\n#alias k=bash $target\n#alias heal=quaff red\n#alias home=#goto 14805821\n" \
	+ "#quick -mob guard Greet=say Good day to you\n"

var app: MapExplorer
var link: OfflineLink
var out: String = "user://client_windows_capture"
var rules: String = "user://client_windows_capture_rules"
var dry: bool = false
var missing: PackedStringArray = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	dry = HeadlessWorld.flag("dry")
	if not dry and not HeadlessWorld.require_drawing("tools/client_windows_capture.gd"):
		quit(1)
		return
	var limit: float = float(HeadlessWorld.argument("limit", "600"))
	create_timer(limit).timeout.connect(func() -> void:
		push_error("client windows capture: out of time after %.0f s" % limit)
		quit(2))
	out = HeadlessWorld.argument("out", out)
	DirAccess.make_dir_recursive_absolute(out)
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(1)
		return
	root.size = Vector2i(1920, 1080)
	write(ConfigTree.core_path(rules), CORE)
	write(ConfigTree.character_path(rules, PLAYED), OWN)
	link = OfflineLink.new()
	link.attached = true
	link.driving = true
	app = await HeadlessWorld.boot(self, map_path, OverlaySchema.GAME_OVERLAY, link)
	if app.catalogue == null:
		push_error("The map did not load")
		quit(1)
		return
	enter_the_game()
	var only: String = HeadlessWorld.argument("only", "")
	for each: Callable in [place_buttons, event_rules, timers, setup_page, overridden_aliases, starter_choice, key_columns, pinned_comms]:
		if only.is_empty() or only == String(each.get_method()):
			await each.call()
	for line: String in missing:
		print("client windows capture: MISSING ", line)
	print("client windows capture: done, %d missing, in %s" % [missing.size(), out])
	quit(1 if not missing.is_empty() else 0)

static func write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func enter_the_game() -> void:
	app.commands.root = rules
	app.commands.load_rules(PLAYED, PLAYED)
	app.commands.lay_bindings()
	link.feed([[Protocol.MMAPPER_SESSION_STATE, {"role": "driving", "upstream": "connected", "game": "playing", "echo": true}]])
	link.feed([ProtocolFrames.char_name(PLAYED)])
	link.feed([ProtocolFrames.char_vitals({"hp": 94, "maxhp": 120, "mana": 30, "maxmana": 60, "mp": 44, "maxmp": 44, "position": "standing"})])
	app.hud.frame.set_profile("man", PLAYED)

func stand_in(id: String) -> void:
	be_placed(id)
	link.feed([ProtocolFrames.room_chars_set([{"id": 4, "name": "a Bree guard", "type": "npc", "position": "standing"}])])
	for _frame: int in range(90):
		await process_frame
	await HeadlessWorld.settle_quiet(self, app, 6000)
	while app.loading_panel != null and not app.loading_panel.gone():
		await process_frame

func be_placed(id: String) -> void:
	var server: int = app.catalogue.room_table.server_of(id).to_int()
	link.feed([[Protocol.MMAPPER_MAP_POSITION, {"serverId": server, "name": app.catalogue.room_table.name_of(id)}]])

func typed(line: String) -> void:
	app.console.submit(line)

func need(ok: bool, what: String) -> void:
	if not ok:
		missing.append(what)

func said(words: String) -> bool:
	return words in "\n".join(app.console.lines_of("main"))

func place_buttons() -> void:
	var lever: String = app.catalogue.room_table.by_server(LEVER_ROOM)
	need(not lever.is_empty(), "the room %s is on the map" % LEVER_ROOM)
	if lever.is_empty():
		return
	await stand_in(lever)
	typed("#quick -for 60 Rest=rest")
	await take("place-buttons")
	var labels: Array[String] = app.hud.quick.drawn_labels()
	need(app.body_view.body_placed(), "the client knows where the character is")
	need("Pull lever" in labels and "Greet" in labels and "Rest" in labels, "the lever's, the guard's and the session's button stand: %s" % [labels])

func neighbour() -> String:
	var here: String = app.body_view.body_room
	for direction: String in CommandRunner.STEPS:
		for target: String in app.catalogue.known_targets(here, direction):
			if target != here and not app.catalogue.room_table.server_of(target).is_empty():
				return target
	return ""

func event_rules() -> void:
	typed("#event")
	var next: String = neighbour()
	need(not next.is_empty(), "the lever's room has a way out")
	if not next.is_empty():
		be_placed(next)
	await take("event-rules", 6)
	need(said("enter") and said("aimed"), "#event lists the rules")
	need(app.hud.group_calls().banner_text().begins_with("You reach"), "the event rule's banner stands: %s" % app.hud.group_calls().banner_text())

func timers() -> void:
	typed("#in shield (90000) cast 'shield'")
	typed("#in beat (60000) {#if ($gmcp.Char.Vitals.hp < 50) say I am hurt}")
	typed("#at supper (19:30:00) #show banner Time for supper")
	typed("#in")
	typed("#at")
	await take("timers")
	need(said("shield") and said("supper"), "#in and #at list the timers")
	for line: String in ["#in shield=", "#in beat=", "#at supper="]:
		typed(line)

func setup_page() -> void:
	app.commands.open_setup()
	var dialog: SetupDialog = app.commands.setup_dialog
	dialog.page.starter.select(ConfigTree.template_classes().find("warrior") + 1)
	dialog.page.explain()
	await take("setup-page")
	need(dialog.is_visible_in_tree() and dialog.page.class_chosen() == "warrior", "the setup page is open with the warrior's starter")
	dialog.close()

func overridden_aliases() -> void:
	app.commands.run("#window keys on")
	app.main_menu.open_settings(SettingsWindow.ALIASES)
	var page: AliasesPage = app.commands.aliases_page
	page.shell.set_show_overridden(true)
	page.refresh()
	await take("aliases-overridden")
	need(page.is_visible_in_tree(), "Client Settings is open on Aliases")
	app.commands.run("#window keys off")

func starter_choice() -> void:
	while not app.loading_panel.gone():
		await process_frame
	app.hud.gate.set_in_game(false)
	var screen := ProfileScreen.new()
	app.hud.add_popup(screen, true)
	WindowPlace.lift(screen, MapGate.CHARACTER_LIFT)
	screen.bind(Store.new(rules.path_join("profiles"), true), Races.new())
	screen.rules_root = rules
	screen.visible = true
	screen.show_creation()
	screen.pick("class", "warrior")
	screen.name_field.text = "Newcomer"
	screen.validate()
	while screen.preview_viewport.waiting():
		await process_frame
	need(screen.preview_viewport.shown != null, "the form shows the character's figure")
	await take("new-profile-starter")
	need(screen.creation.is_visible_in_tree() and screen.template_class.is_visible_in_tree(), "the new profile's form offers a starter")
	screen.queue_free()
	app.hud.gate.set_in_game(true)

func key_columns() -> void:
	var before: Vector2i = root.size
	root.size = Vector2i(1280, 720)
	app.commands.open_dialog()
	var settings: SettingsWindow = app.main_menu.settings
	for pair: Array in [[SettingsWindow.BINDINGS, "bindings"], [SettingsWindow.ALIASES, "aliases"], [SettingsWindow.ACTIONS, "actions"]]:
		settings.open(str(pair[0]))
		await take("key-columns-" + str(pair[1]))
	need(settings.is_visible_in_tree(), "Client Settings is open")
	settings.visible = false
	root.size = before

func pinned_comms() -> void:
	var lever: String = app.catalogue.room_table.by_server(LEVER_ROOM)
	need(not lever.is_empty(), "the room %s is on the map" % LEVER_ROOM)
	if lever.is_empty():
		return
	await stand_in(lever)
	for line: Array in [["tell", 32, "Elrond tells you 'Are you near the bridge?'"], ["say", 36, "Beren says 'The guard is asleep.'"],
			["narrate", 33, "Varda narrates 'Good evening, all.'"], ["tell", 32, "Elrond tells you 'We wait at the gate.'"],
			["yell", 35, "Luthien yells 'Trolls on the road!'"]]:
		app.readers.comms_feed.on_speech({"tag": line[0], "text": "\u001b[%dm%s\u001b[0m" % [line[1], line[2]]})
	app.commands.run("#comms pin on")
	var drawer := app.hud.comms_drawer as CommsDrawer
	need(drawer != null and drawer.visible, "Communications is open")
	if drawer == null:
		return
	WindowFrame.keep(drawer, Rect2(app.hud.screen * Vector2(0.52, 0.42), drawer.size))
	app.hud.windows.place(drawer)
	point_at(app.hud.screen * Vector2(0.4, 0.3))
	await take("comms-pinned")
	need(is_equal_approx(drawer.self_modulate.a, HudFade.PINNED_ALPHA), "away from the pointer it is half transparent")
	need(drawer.chips_flow.is_visible_in_tree(), "its channel buttons stay")
	for part: String in ["border", "title", "ornament"]:
		app.commands.run("#comms %s off" % part)
	app.commands.run("#comms times ctrl")
	await take("comms-pinned-bare")
	need(not drawer.title.is_visible_in_tree(), "its title is off")
	for part: String in ["border", "title", "ornament"]:
		app.commands.run("#comms %s on" % part)
	app.commands.run("#comms times always")
	app.commands.run("#comms settings")
	point_at(drawer.get_global_rect().get_center())
	await take("comms-settings-bar")
	need(is_equal_approx(drawer.self_modulate.a, 1.0), "under the pointer it is solid")
	need(drawer.settings_bar.is_visible_in_tree(), "the settings bar is open")
	app.commands.run("#comms pin off")
	drawer.close()

func point_at(place: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = root.get_final_transform() * place
	motion.global_position = motion.position
	Input.parse_input_event(motion)
	if not dry:
		root.warp_mouse(place)

func take(name: String, frames: int = 30) -> void:
	for _frame: int in range(frames):
		await process_frame
	print("client windows capture: %s" % name)
	if dry:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
