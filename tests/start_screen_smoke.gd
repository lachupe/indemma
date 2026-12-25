# tier: fast
extends "res://tests/test_support.gd"

class FakeProbe extends MmapperProbe:
	var asked: int = 0

	func probe(_url: String) -> void:
		asked += 1
		state = "probing"

var failed: bool = false
var app: Node3D
var link: OfflineLink
var probe: FakeProbe
var start: StartController

func _initialize() -> void:
	call_deferred("run")

func escape_once() -> void:
	var escape := InputEventKey.new()
	escape.pressed = true
	escape.keycode = KEY_ESCAPE
	root.push_input(escape)
	await settle()

func run() -> void:
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	link.attached = false
	link.accepts_while_detached = false
	app.link.free()
	app.link = link
	root.add_child(app)
	await settle(5)
	start = app.start_controller
	check(start.screen != null and not start.screen.visible and start.phase == "idle", "a test run makes the window and shows nothing")
	probe = FakeProbe.new()
	app.add_child(probe)
	probe.probed.connect(start.on_probed)
	start.probe.queue_free()
	start.probe = probe

	app.profiles_controller.choose_profile_at_start(PackedStringArray())
	await settle()
	var screen: StartScreen = start.screen
	check(screen.visible and start.phase == "choose", "with no profile named the start window asks")
	check(not app.hud.menu.visible and app.hud.sound_strip.visible and app.hud.pregame_bar.visible
		and app.hud.settings_button.text == "Settings" and app.hud.quit_button.text == "Quit",
		"before the game the corner holds Sound, Settings and Quit, no game menu")
	var corner: Rect2 = app.hud.menu_back.get_global_rect()
	for control: Control in [app.hud.sound_strip, app.hud.settings_button, app.hud.quit_button]:
		var rect: Rect2 = control.get_global_rect()
		check(corner.encloses(rect.grow(3.0)) and absf(rect.get_center().y - corner.get_center().y) <= 0.5,
			"%s has room inside the frame and is centred vertically: %s in %s" % [control.name, rect, corner])
	var loading: LoadingPanel = app.loading_panel
	app.startup.start_run("demo.xml")
	app.startup.poll()
	loading.details_button.pressed.emit()
	await settle()
	check(screen.log_in_button.disabled and screen.offline_button.disabled,
		"while the world loads, Play online and Play offline wait")
	check(loading.details.is_visible_in_tree(), "the startup details open over the start screen")
	for step: int in 2:
		await escape_once()
		check(not loading.details.visible and screen.is_visible_in_tree() and start.phase == "choose",
			"Escape %d leaves the startup choices accessible" % (step + 1))
	loading.details_button.pressed.emit()
	await settle()
	app.hud.settings_button.pressed.emit()
	await settle()
	check(app.main_menu.settings.is_visible_in_tree() and not loading.details.visible
		and loading.details_button.is_visible_in_tree() and loading.details_button.text == "Details",
		"Settings dismisses the details and leaves their button on the loading line")
	app.main_menu.settings.close()
	loading.details_button.pressed.emit()
	await settle()
	check(loading.details.is_visible_in_tree(), "the details can be reopened after Settings")
	loading.details_button.pressed.emit()
	await settle()
	check(not app.hud.top_strip.status.visible, "and no status pills: frame times, link, capture and examine wait for the game")
	loading.details_button.pressed.emit()
	await settle()
	app.startup.settle()
	app.startup.poll()
	await settle()
	check(not screen.log_in_button.disabled and not screen.offline_button.disabled,
		"once the world has loaded, Play online and Play offline open")
	check(not loading.details.visible, "and the startup details close so they do not cover the start window")
	var original_link := screen.link_picker.selected
	var original_opens: int = link.opened
	app.hud.settings_button.pressed.emit()
	await settle()
	check(app.main_menu.settings.is_visible_in_tree(), "Settings opens over the ready choices")
	for step: int in 3:
		await escape_once()
		check(not app.main_menu.settings.visible and screen.is_visible_in_tree() and start.phase == "choose"
			and not screen.log_in_button.disabled and not screen.offline_button.disabled
			and screen.link_picker.selected == original_link and link.opened == original_opens,
			"Escape %d leaves both play choices ready without changing or opening the link" % (step + 1))
	var veil: LogoScreen = app.hud.gate.veil
	check(veil.mouse_filter == Control.MOUSE_FILTER_STOP and veil.ground.mouse_filter == Control.MOUSE_FILTER_STOP,
		"the backdrop takes the clicks, so none reaches the world behind it")
	app.room_menu.show_room_context(Vector2(800, 450))
	await settle()
	check(not app.room_context.visible, "a right click before the game opens no room menu")
	check(screen.title.text == "Indemma" and screen.proxy_pill.visible and screen.proxy_words.text == "Separate MMapper",
		"the start window is Indemma's, with the proxy in a pill: %s" % screen.proxy_words.text)
	screen.show_link("embedded", "")
	check(screen.proxy_words.text == "Built-in core", "the pill follows the proxy chosen: %s" % screen.proxy_words.text)
	screen.show_link("websocket", "")
	check(screen.get_parent() is Control and (screen.get_parent() as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"the start window takes no clicks outside itself: the corner's buttons and Details stay pressable")
	check(screen.exit_button.visible and screen.exit_button.text == "Exit", "the start window has Exit")
	check(screen.log_in_button.visible and screen.offline_button.visible and not screen.cancel_button.visible,
		"Play online and Play offline stand, Cancel not")
	check(screen.log_in_button.text == "Play online" and screen.online_choice.is_ancestor_of(screen.log_in_button)
		and screen.online_choice.is_ancestor_of(screen.status) and screen.online_choice.is_ancestor_of(screen.link_picker)
		and screen.offline_choice.is_ancestor_of(screen.offline_button) and screen.default_button() == screen.log_in_button,
		"Play online holds the MMapper line and is the default; Play offline is its own choice")
	check(screen.link_row.get_index() < screen.log_in_button.get_parent().get_index() and screen.link_picker.get_item_text(0) == "MMapper"
		and screen.link_picker.get_item_text(1) == "Integrated MMapper core", "Proxy: MMapper / Integrated MMapper core, then Play online")
	check(probe.asked == 1 and "Looking" in screen.status.text, "the window looks for MMapper: '%s'" % screen.status.text)
	check(link.opened == 0, "starting the game opens no link")
	check(app.profiles_controller.profile_open(), "the window takes the world's keys as the profile screen does")
	check(app.profile_screen == null or not app.profile_screen.visible, "the profile screen is not asked for")

	probe.finish(false)
	await settle()
	check("not running" in screen.status.text and screen.try_again_button.visible,
		"MMapper not running: the message and Try again: '%s'" % screen.status.text)
	check(screen.online_choice.is_ancestor_of(screen.try_again_button) and screen.default_button() == screen.offline_button
		and screen.offline_button.get_meta(HudStyle.ROLE, &"") == &"primary" and screen.log_in_button.get_meta(HudStyle.ROLE, &"") == &"",
		"Try again inside Play online, and Play offline, the route open, becomes the default")
	screen.try_again_button.pressed.emit()
	await settle()
	check(probe.asked == 2 and not screen.try_again_button.visible, "Try again looks again")
	probe.finish(true)
	await settle()
	check(screen.status.text == "MMapper ready" and not screen.try_again_button.visible and screen.default_button() == screen.log_in_button,
		"found, and Play online is the default again: '%s'" % screen.status.text)
	check(not app.hud.link.visible and app.hud.link.reading() == LinkStatus.PROBE_WORDS["ready"],
		"one reading of the link: the top line says the same and is hidden behind the start window (FIX.471): %s" % [app.hud.link.reading()])
	check(link.opened == 0, "looking for MMapper opens no link")

	screen.log_in_button.pressed.emit()
	await settle()
	check(link.opened == 1 and start.phase == "connecting", "Log in opens the link")
	check(screen.visible and screen.cancel_button.visible and not screen.log_in_button.visible and not screen.exit_button.visible, "the window says it connects, with Cancel")
	screen.cancel_button.pressed.emit()
	await settle()
	check(link.closed_count >= 1 and start.phase == "choose" and screen.log_in_button.visible and screen.exit_button.visible, "Cancel closes the link and the choices come back, with Exit")

	probe.finish(false)
	await settle()
	var opened: int = link.opened
	screen.log_in_button.pressed.emit()
	await settle()
	check(link.opened == opened and probe.state == "probing", "Log in with MMapper not found looks again first")
	probe.finish(false)
	await settle()
	check(link.opened == opened and screen.notice.visible and "MMapper did not answer" in screen.notice.text,
		"still not there: nothing opens, and the window says so")
	screen.log_in_button.pressed.emit()
	await settle()
	probe.finish(true)
	await settle()
	check(link.opened == opened + 1 and start.phase == "connecting", "once it answers, the link opens")

	link.attached = true
	link.set_state("connected")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "disconnected", "game": "unknown", "echo": true}]])
	await settle()
	check(screen.visible and "connecting to MUME" in screen.status.text, "connected: MMapper connects to MUME: '%s'" % screen.status.text)
	check(not app.login_dialog.visible, "nothing of MUME's yet")
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": "connected", "game": "menu", "echo": true,
		"login": {"kind": "name", "text": "By what name do you wish to be known?", "serial": 1}}]])
	await settle()
	check(not screen.visible and start.phase == "in", "MUME's login prompt: the start window goes")
	check(app.login_dialog.visible, "and the login window comes")
	check(not app.profiles_controller.profile_open(), "the world's keys are free of the start window again")

	link.close()
	await settle()
	start.open_start()
	await settle()
	opened = link.opened
	screen.offline_button.pressed.emit()
	await settle()
	check(not screen.visible and start.phase == "offline_list" and link.opened == opened, "Play offline opens no link")
	var wizard: bool = app.profile_screen != null and app.profile_screen.visible and app.profile_screen.offline
	check(start.offline_screen.visible or wizard, "and offers the offline characters, or the wizard when there are none (tests/offline_wizard_smoke.gd)")

	if wizard:
		app.profile_screen.back_button.pressed.emit()
	start.back_from_offline()
	await settle()
	check(screen.visible and start.phase == "choose" and screen.link_row.visible and not screen.link_picker.disabled,
		"the picker stands with the choices")
	check(screen.link_picker.selected == 0, "a separate MMapper is chosen by default")
	screen.show_link("embedded", "")
	check(screen.link_picker.selected == 1 and not screen.link_picker.is_item_disabled(1) and not screen.link_reason.visible,
		"the built-in core shown as chosen where it loads")
	screen.show_link("websocket", "no library here", false)
	check(screen.link_picker.selected == 0 and screen.link_picker.is_item_disabled(1) and screen.link_reason.visible
		and "no library here" in screen.link_reason.text, "the core disabled, with why: '%s'" % screen.link_reason.text)
	screen.show_link("websocket", "", true)
	check(not screen.link_row.visible, "the web export has no picker")
	var chosen: Array[String] = []
	app.contexts.session.host_choose_link = func(kind: String) -> void: chosen.append(kind)
	screen.link_picker.item_selected.emit(1)
	await settle()
	check(chosen.size() == 1 and chosen[0] == "embedded", "a choice goes to the explorer: %s" % [chosen])
	start.connect_now()
	screen.link_picker.item_selected.emit(0)
	check(chosen.size() == 1 and screen.link_picker.disabled, "while connecting the picker is held and nothing changes")
	var line: LinkStatus = app.hud.link
	line.side = "Built-in core"
	line.show_state("connecting")
	check(line.words.text == "MUME connecting", "with the built-in core the HUD speaks of MUME (FEAT.465): %s" % line.words.text)
	line.side = LinkStatus.side_of(WebSocketTransport.new())
	check(line.words.text == "MMapper connecting", "and a separate MMapper: %s" % line.words.text)
	end_test(0)
