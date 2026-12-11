# tier: fast
extends "res://tests/test_support.gd"

# The start window (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"), synthetic: the world scene with no map, a
# link that records whether it was opened and closed, and a probe that answers when the test says. It checks:
#
#   - the start asks on the start window: Log in and Play offline, the probe looking for MMapper; nothing connects;
#   - MMapper not running: the message and Try again, which looks again; found: "MMapper ready", in the link status's words, whose top line is hidden meanwhile (FIX.471);
#   - the window takes the world's keys (it counts as a profile window) and holds the login window back;
#   - Log in opens the link (and only Log in does); Cancel closes it and the choices come back;
#   - Log in while MMapper is not there looks first and connects only once it answers;
#   - the window goes when MUME shows its login prompt, and the login window comes;
#   - Play offline never opens the link;
#   - the MMapper picker (FEAT.415): a separate MMapper or the built-in core, shown as the link stands, the core disabled
#     with the reason where its library is missing, a choice going to the explorer only while the choices stand, and the
#     HUD's link line naming the side.
#
#   ./run.sh --headless --script tests/start_screen_smoke.gd

## A probe that answers when the test calls finish().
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
	# The probe the test answers.
	probe = FakeProbe.new()
	app.add_child(probe)
	probe.probed.connect(start.on_probed)
	start.probe.queue_free()
	start.probe = probe

	# -- The start asks --
	app.profiles_controller.choose_profile_at_start(PackedStringArray())
	await settle()
	var screen: StartScreen = start.screen
	check(screen.visible and start.phase == "choose", "with no profile named the start window asks")
	check(not app.hud.menu.visible and app.hud.sound_strip.visible, "before the game the corner holds the sound buttons alone, no game menu")
	check(screen.get_parent() is Control and (screen.get_parent() as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"the start window takes no clicks outside itself: the corner's buttons and Details stay pressable")
	check(screen.exit_button.visible and screen.exit_button.text == "Exit", "the start window has Exit")
	check(screen.log_in_button.visible and screen.offline_button.visible and not screen.cancel_button.visible,
		"Play online and Play offline stand, Cancel not")
	# FEAT.436: two choices, each with its outcome; what Play online needs (the picker, the status) inside its own.
	check(screen.log_in_button.text == "Play online" and screen.online_choice.is_ancestor_of(screen.log_in_button)
		and screen.online_choice.is_ancestor_of(screen.status) and screen.online_choice.is_ancestor_of(screen.link_picker)
		and screen.offline_choice.is_ancestor_of(screen.offline_button) and screen.default_button() == screen.log_in_button,
		"Play online holds the MMapper line and is the default; Play offline is its own choice")
	# The user, 2026-12-02: the Proxy line first, Play online under it, no subtitle or outcome line.
	check(screen.link_row.get_index() < screen.log_in_button.get_parent().get_index() and screen.link_picker.get_item_text(0) == "MMapper"
		and screen.link_picker.get_item_text(1) == "Integrated MMapper core", "Proxy: MMapper / Integrated MMapper core, then Play online")
	check(probe.asked == 1 and "Looking" in screen.status.text, "the window looks for MMapper: '%s'" % screen.status.text)
	check(link.opened == 0, "starting the game opens no link")
	check(app.profiles_controller.profile_open(), "the window takes the world's keys as the profile screen does")
	check(app.profile_screen == null or not app.profile_screen.visible, "the profile screen is not asked for")

	# -- MMapper not running --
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

	# -- Log in --
	screen.log_in_button.pressed.emit()
	await settle()
	check(link.opened == 1 and start.phase == "connecting", "Log in opens the link")
	check(screen.visible and screen.cancel_button.visible and not screen.log_in_button.visible and not screen.exit_button.visible, "the window says it connects, with Cancel")
	screen.cancel_button.pressed.emit()
	await settle()
	check(link.closed_count >= 1 and start.phase == "choose" and screen.log_in_button.visible and screen.exit_button.visible, "Cancel closes the link and the choices come back, with Exit")

	# -- Log in while MMapper is not there yet: looks first --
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

	# -- MMapper's state while connecting --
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

	# -- Play offline --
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

	# -- The MMapper picker (FEAT.415) --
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
