class_name StartController
extends RefCounted

# The start of a run (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"): the start window
# (src/runtime/hud/start_screen.gd) over the map loading behind it, with Log in and Play offline and a line on whether
# MMapper is there. Only Log in connects to MMapper, and the client taking MMapper's session is what makes MMapper
# connect to MUME: starting the game never logs in, and offline play never touches MUME. MMapper not running: a
# message and Try again (MmapperProbe looks at its port without making a frontend of it).
#
# Logging in: the window says how far it has come, with Cancel, and goes as soon as MUME has something to show --
# its login prompt (the login window) or its account menu (the character select) -- or a character is in the game.
#
# The phases: "idle" (the window never asked for: --profile=, --no-profile, a test), "choose" (the window's two
# buttons), "connecting", "in" (logged in or logging in, the windows after it are MUME's), "offline_list" (Play
# offline's list of the stored profiles, OfflineScreen) and "offline" (a stored profile played in free travel).
#
# FEAT.219: no map and no UI until a character is in. One state, `in_game`, drives it (MapGate.set_in_game(): the
# world's view veiled, every in-game panel hidden; everything keeps loading behind). Where the start window is
# asked for it begins false and turns true offline when a profile is played (or made), online when MMapper's session
# state says `game` "playing" (SessionState.playing); it falls back to false when the start window comes back. Runs with no start window (the "idle" phase) are in,
# until a real run (one that keeps its settings: not a test or a capture) hears MMapper's session: then it is logged in
# (phase "in") like any other, so the gate and the start window after a disconnect hold in every online run, the live
# driver's --no-profile too (FEAT.237; decided by Fable, 2026-11-12, user asleep). The void (`game` "void", FEAT.195) is
# in the game: the world stays drawn.

const PROXY_MENU: String = "Proxy"

## The explorer's ports (Contexts, ARCH.17): the HUD, the link and its life, the body's view, the profiles.
var ports: Contexts
## The peers it calls, set by the explorer as it makes them (ExplorerRoot.wire_controllers()).
var session_controller: SessionController
var profiles_controller: ProfilesController
var loading_panel: LoadingPanel
var guide: Guide

var screen: StartScreen
## Play offline: the stored profiles, listed as the account's characters are (step 4).
var offline_screen: OfflineScreen
var probe: MmapperProbe
## Character > Log off… (step 6).
var log_off: LogOffController
var phase: String = "idle"
## Whether a character is in the game (the map is drawn): false from the start window until the character is in.
var in_game: bool = true
## Log in was pressed while the probe had not yet found MMapper: connect once it has.
var _connect_after_probe: bool = false
## Why the built-in core cannot run here ("" where it can), asked once: a missing library is not looked for again
## each time the window opens (FEAT.415). null until asked.
var _core_missing: Variant = null
## The link's signals are listened to (once).
var _wired: bool = false
## MUME was there on this link (MMapper.Session.State `upstream` "connected"): its going is a disconnect.
var _mume_seen: bool = false
## MUME's `game` last said while it was there: a rent or a quit names why it closed the connection.
var _last_game: String = ""

func _init(explorer_ports: Contexts) -> void:
	ports = explorer_ports

## Makes the window and the probe, and listens to the link; once. The window stays hidden until open_start().
func setup() -> void:
	if _wired:
		return
	_wired = true
	ports.ui.hud.gate.attach(ports.ui.hud)
	screen = StartScreen.new()
	ports.ui.hud.add_popup(screen)
	screen.log_in_pressed.connect(log_in)
	screen.offline_pressed.connect(play_offline)
	screen.try_again_pressed.connect(look_for_mmapper)
	screen.cancel_pressed.connect(cancel)
	screen.exit_pressed.connect(func() -> void: ports.ui.hud.menu.registry.run(&"game.quit"))
	screen.link_chosen.connect(choose_link)
	screen.address_committed.connect(set_address)
	# The login window and the character select wait behind it while the choices stand.
	screen.visibility_changed.connect(session_controller.update_account_hold)
	# One statement of the link on the screen (FIX.471): the top line is hidden while a start window stands.
	screen.visibility_changed.connect(hide_link_line)
	screen.visibility_changed.connect(uncover)
	# Play offline's list of the stored profiles (step 4).
	offline_screen = OfflineScreen.new()
	ports.ui.hud.add_popup(offline_screen)
	WindowPlace.lift(offline_screen, MapGate.CHARACTER_LIFT)
	offline_screen.play_profile.connect(play_profile_offline)
	offline_screen.new_profile_pressed.connect(new_profile_offline)
	offline_screen.back_pressed.connect(back_from_offline)
	offline_screen.visibility_changed.connect(session_controller.update_account_hold)
	offline_screen.visibility_changed.connect(hide_link_line)
	offline_screen.visibility_changed.connect(uncover)
	var account: Contexts.AccountScreenScript = ports.ui.account_screen()
	if account != null:
		account.offline_requested.connect(offline_from_account)
		account.log_out_requested.connect(log_out)
	probe = MmapperProbe.new()
	# A test run never knocks at the port of an MMapper that may be the player's own.
	probe.enabled = ports.persist()
	ports.ui.add_node(probe)
	probe.probed.connect(on_probed)
	session_controller.held_connect_cancelled.connect(cancel)
	ports.session.lifecycle.on_link_state(SessionLifecycle.Stage.WATCHERS, on_link_state)
	ports.session.lifecycle.on_session_state(SessionLifecycle.Stage.WATCHERS, on_session_state)
	log_off = LogOffController.new(ports)
	log_off.setup()
	register_proxy(ports.ui.hud.menu.registry)

func follow_loading() -> void:
	var monitor: StartupMonitor = loading_panel.monitor if loading_panel != null else null
	if monitor != null and not monitor.changed.is_connected(follow_loading):
		monitor.changed.connect(follow_loading)
	var was: bool = screen.loading
	screen.set_loading(monitor != null and monitor.is_active())
	if was and not screen.loading:
		uncover()

func uncover() -> void:
	var shown: bool = screen.visible or (offline_screen != null and offline_screen.visible)
	if shown and loading_panel != null and loading_panel.details.visible:
		loading_panel.toggle_details()


func register_proxy(registry: MenuRegistry) -> void:
	var target: String = SettingsWindow.PATH + "/" + SettingsWindow.CONNECTION
	registry.add_submenu(target, PROXY_MENU, 18)
	var order: int = 0
	for kind: String in StartScreen.LINK_KINDS:
		var chosen: String = kind
		registry.add_radio(StringName("game.proxy." + chosen), target + "/" + PROXY_MENU, LinkChoice.KIND_WORDS[chosen],
			func() -> void: choose_link(chosen),
			func() -> bool: return LinkChoice.kind_of(ports.session.link_now().current_transport()) == chosen, order) \
			.when(func() -> bool: return proxy_open(chosen), "Only before playing online, and where the built-in core is there.")
		order += 1

func proxy_open(kind: String) -> bool:
	if phase != "choose" or ports.session.link.state != "disconnected" or ports.session.link is OfflineLink:
		return false
	if kind == "embedded":
		if _core_missing == null:
			_core_missing = LinkChoice.core_unavailable()
		return str(_core_missing).is_empty()
	return true

func hide_link_line() -> void:
	ports.ui.hud.link.visible = not blocking()

func blocking() -> bool:
	return (screen != null and screen.visible) or (offline_screen != null and offline_screen.visible) \
		or (guide != null and guide.walking())

func link_wanted() -> bool:
	return ports.session.link.state != "disconnected" or session_controller.connect_held()

func open_start(why: String = "") -> void:
	setup()
	follow_loading()
	set_in_game(false)
	if ports.body.look.looking:
		ports.body.look.set_looking(false)
	ports.ui.end_peek()
	ports.ui.viewport().gui_release_focus()
	if link_wanted():
		phase = "connecting"
		sync_map()
		screen.visible = true
		screen.show_connecting(connecting_words())
		return
	phase = "choose"
	sync_map()
	show_link()
	if guide != null:
		guide.beside = screen
		guide.at_start(ports.ui.hud.gate.veil)
	if guide != null and guide.walking():
		look_for_mmapper()
		hide_link_line()
		guide.walk_ended.connect(func() -> void:
			hide_link_line()
			if phase == "choose" and not screen.visible:
				screen.open(why)
				look_for_mmapper(), CONNECT_ONE_SHOT)
		return
	screen.open(why)
	look_for_mmapper()

## The start window's picker as the link stands: a separate MMapper or the built-in core (FEAT.415).
func show_link() -> void:
	var transport: LinkTransport = ports.session.link_now().current_transport()
	if _core_missing == null:
		_core_missing = LinkChoice.core_unavailable()
	var address: Dictionary = {}
	if ports.session.mmapper_fixed():
		address = LinkChoice.parse_mmapper_url(ports.session.mmapper_url())
	else:
		var saved: Dictionary = ports.session.connection_settings()
		address = {"host": str(saved.get("mmapper_host", LinkChoice.DEFAULT_MMAPPER_HOST)),
			"port": TypedRead.int_of(saved, "mmapper_port", LinkChoice.DEFAULT_MMAPPER_PORT)}
	address["fixed"] = ports.session.mmapper_fixed()
	screen.show_link(LinkChoice.kind_of(transport), str(_core_missing), OS.has_feature("web"), address)
	ports.ui.hud.link.use(transport)

func set_address(host: String, port: int) -> void:
	if phase != "choose" or ports.session.mmapper_fixed():
		return
	var saved: Dictionary = ports.session.connection_settings()
	var clean_host: String = host.strip_edges()
	if clean_host.is_empty():
		clean_host = LinkChoice.DEFAULT_MMAPPER_HOST
	if clean_host == str(saved.get("mmapper_host", "")) and port == TypedRead.int_of(saved, "mmapper_port", 0):
		return
	ports.session.update_connection_settings({"mmapper_host": clean_host, "mmapper_port": port})

## The picker changed: the link takes that transport (kept as the setting `link`) and the window looks again.
func choose_link(kind: String) -> void:
	if phase != "choose" or ports.session.link.state != "disconnected":
		return
	_connect_after_probe = false
	ports.session.choose_link(kind)
	show_link()
	screen.say_notice("")
	look_for_mmapper()

## Try again, and each time the window opens: is MMapper's port answered?
func look_for_mmapper() -> void:
	if probe == null:
		return
	# The embedded core (CoreTransport) has no port to knock at: it is there where its library loads.
	var transport: LinkTransport = ports.session.link_now().current_transport()
	if not transport.probes_port():
		var missing: String = transport.unavailable()
		probe.stop()
		probe.state = "ready" if missing.is_empty() else "absent"
		screen.show_mmapper("core" if missing.is_empty() else "core-missing")
		ports.ui.hud.link.show_probe("core" if missing.is_empty() else "core-missing")
		if not missing.is_empty():
			screen.say_notice(missing)
		return
	screen.show_mmapper("probing")
	ports.ui.hud.link.show_probe("probing")
	probe.probe(ports.session.mmapper_url())

func on_probed(ready: bool) -> void:
	screen.show_mmapper("ready" if ready else "absent")
	ports.ui.hud.link.show_probe("ready" if ready else "absent")
	if not _connect_after_probe:
		return
	_connect_after_probe = false
	if ready:
		connect_now()
	else:
		screen.say_notice("Play online did not connect. Press it again once MMapper answers.")

## Log in: connects to MMapper where it is there (looking first where that is not known yet).
func log_in() -> void:
	if phase != "choose" or not blocking():
		return
	if link_wanted():
		phase = "connecting"
		sync_map()
		screen.show_connecting(connecting_words())
		return
	if probe.state == "ready":
		connect_now()
		return
	_connect_after_probe = true
	look_for_mmapper()

func connect_now() -> void:
	phase = "connecting"
	sync_map()
	_mume_seen = false
	screen.show_connecting(connecting_words())
	session_controller.open_link()
	if session_controller.connect_held():
		screen.show_connecting(connecting_words())

## Cancel while connecting: the link is closed (MMapper drops MUME with it) and the choices come back.
func cancel() -> void:
	if phase != "connecting":
		return
	phase = "choose"
	sync_map()
	_connect_after_probe = false
	session_controller.drop_held_connect()
	ports.session.link.close()
	screen.open()
	look_for_mmapper()

## Play offline: the profiles to play, and free travel; nothing goes to MMapper or MUME.
func play_offline() -> void:
	if phase != "choose":
		return
	phase = "offline_list"
	_connect_after_probe = false
	session_controller.drop_held_connect()
	probe.stop()
	screen.close()
	offline_screen.bind(ports.session.profiles(), ports.session.race_table() as ProfileRaces)
	if ports.session.profiles() != null and ports.session.profiles().list_offline().is_empty():
		open_offline_wizard()
		return
	offline_screen.open()

## Log out from the character select: the link closes and the start window stands again.
func log_out() -> void:
	back_to_start("You logged out.")

## Play Offline from the character select: the same, then the offline list at once where the link is already down.
func offline_from_account() -> void:
	back_to_start("You left MUME.")
	if phase == "choose":
		play_offline()

## A stored profile chosen offline: played, in free travel (no link is opened).
func play_profile_offline(slug: String) -> void:
	if phase != "offline_list" or ports.session.profiles() == null:
		return
	var chosen: Dictionary = ports.session.profiles().load_profile(slug)
	if chosen.is_empty():
		return
	phase = "offline"
	offline_screen.close()
	profiles_controller.apply_profile(chosen)
	set_in_game(true)

## New profile… from the offline list: the creation view; made, it is played offline; cancelled, the list again.
func new_profile_offline() -> void:
	if phase != "offline_list":
		return
	open_offline_wizard()

## The new offline character's wizard (ADR 0333): made, it is played offline; cancelled, the list, or the start window when there is none.
func open_offline_wizard() -> void:
	offline_screen.close(true)
	profiles_controller.open_profiles()
	var creation: ProfileScreen = ports.ui.profile_screen()
	creation.show_offline_creation()
	if not creation.chosen.is_connected(on_offline_profile_made):
		creation.chosen.connect(on_offline_profile_made)
		creation.cancelled.connect(on_offline_profile_cancelled)

func on_offline_profile_made(_chosen: Dictionary) -> void:
	if phase == "offline_list":
		offline_screen.close()
		phase = "offline"
		set_in_game(true)

func on_offline_profile_cancelled() -> void:
	if phase != "offline_list":
		return
	if ports.session.profiles() != null and ports.session.profiles().list_offline().is_empty():
		phase = "choose"
		open_start()
		return
	offline_screen.open()

## Back from the offline list: the start window again.
func back_from_offline() -> void:
	if phase != "offline_list":
		return
	offline_screen.close(true)
	open_start()

func set_in_game(on: bool) -> void:
	var entering: bool = on and not in_game
	in_game = on
	sync_map()
	var world: OfflineWorld = OfflineWorld.of(ports.ui.hud) if ports != null and ports.ui != null else null
	if world != null:
		world.set_on(on and phase == "offline")
	if entering and session_controller != null and session_controller.console != null:
		session_controller.console.write_notice(REPORT_LINE)
		if phase == "offline":
			session_controller.console.write_notice(ONLINE_LINE)

const REPORT_LINE: String = "To report a bug, click the flag at the top right, say what went wrong and press Enter; it goes to the Indemma project with this room."
const ONLINE_LINE: String = "You are offline. A click on the link mark at the top connects to MUME through MMapper."

func sync_map() -> void:
	if ports != null and ports.ui != null and ports.ui.hud != null:
		ports.ui.hud.gate.set_in_game(in_game, phase in ["offline", "offline_list"])

## The connecting phase's words for the link as it stands.
func connecting_words() -> String:
	if session_controller.connect_held():
		return SessionController.LINK_WAIT
	# The embedded core is in the game: the wait is MUME's (CoreTransport).
	var peer: String = ports.session.link.current_transport().peer_name()
	match ports.session.link.state:
		"connecting":
			return "Connecting to %s…" % peer
		"connected":
			if ports.session.link.role != "driving" and ports.session.link.role != "":
				return "Connected. Another client holds MMapper's session: this one can only watch it."
			return "Connected. MMapper is connecting to MUME…"
	return "Connecting to %s…" % peer

## The link's state. While connecting, a link that failed brings the choices back with the reason. After logging in
## (phase "in"), the link closing -- MMapper gone, or the player dropping it -- brings the start window back (the
## user's decision 4). A link opened by hand (Game > Play online) after Play offline counts as logged in.
func on_link_state(state: String) -> void:
	if state == "connecting" and phase == "offline":
		phase = "in"
		sync_map()
		_mume_seen = false
		return
	if state == "disconnected" and phase == "in":
		back_to_start("The link to MMapper was closed%s." % (" (%s)" % ports.session.link.last_error if not ports.session.link.last_error.is_empty() else ""))
		return
	if phase != "connecting":
		return
	if state == "disconnected":
		phase = "choose"
		sync_map()
		var error: String = ports.session.link.last_error
		screen.open("Could not reach MMapper%s." % (" (%s)" % error if not error.is_empty() else ""))
		look_for_mmapper()
		return
	screen.show_connecting(connecting_words())

## What a disconnect's notice ends with: the ways on (FEAT.436, the dialogs review page 3: the reason and the
## available reconnect or offline route).
const WAY_BACK: String = "Play online to connect again, or Play offline."

## After a disconnect, the start window (Log in or Play offline), with why. MUME gone with MMapper still there: the
## link is closed too, so that the next Log in takes MMapper's session anew and MMapper connects to MUME again.
func back_to_start(why: String) -> void:
	phase = "closing"
	_mume_seen = false
	_last_game = ""
	session_controller.drop_held_connect()
	if ports.session.link.state != "disconnected":
		ports.session.link.close()
	open_start(("%s %s" % [why, WAY_BACK]) if not why.is_empty() else WAY_BACK)

## While connecting: the window goes once MUME has something to show -- a login prompt, its account menu -- or a
## character is in the game; until then it says how far MMapper has come. Logged in: MUME going (after it was
## there) brings the start window back.
func on_session_state(payload: Dictionary) -> void:
	var state: SessionState = SessionState.of(payload)
	var upstream: String = state.upstream
	var game: String = state.game
	# A real run with no start window (--no-profile, --profile= with a link) hearing MMapper: logged in, as Log in is.
	if phase == "idle" and state.has_upstream and ports.persist():
		phase = "in"
	if phase in ["in", "connecting"]:
		# A character is in once MMapper says `game` "playing" or "void" (and MUME is not gone).
		set_in_game(state.in_game)
		if upstream == "connected":
			_mume_seen = true
			if game in ["rented", "quit", "playing", "menu", "void"]:
				_last_game = game
		elif upstream == "disconnected" and _mume_seen:
			var said: String = {"rented": "The character rented. ", "quit": "The character quit. ",
				"void": "Idle too long. "}.get(_last_game, "")
			back_to_start(said + "MUME closed the connection.")
			return
	if phase != "connecting":
		return
	if upstream == "connected" and (payload.get("login") is Dictionary or game in ["menu", "playing", "void", "rented", "quit"]):
		phase = "in"
		sync_map()
		screen.close()
		return
	# MMapper's own remembered login (TODO 11.10): it logs in by itself, silently, and says as whom.
	var remembered: String = str(payload["rememberedAccount"]) if payload.get("rememberedAccount") is String else ""
	if not remembered.is_empty():
		screen.show_connecting("MMapper logs in as %s…" % remembered)
	elif upstream == "connected":
		screen.show_connecting("MMapper is connected to MUME…")
	else:
		screen.show_connecting(connecting_words())
