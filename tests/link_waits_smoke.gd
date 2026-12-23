# tier: fast
extends "res://tests/test_support.gd"

const HOLDER: String = "holding"
const PHRASE: String = "correct horse battery"

class FakeProbe extends MmapperProbe:
	func probe(_url: String) -> void:
		state = "ready"

var failed: bool = false
var app: MapExplorer
var link: OfflineLink
var start: StartController
var held: Dictionary[String, bool] = {HOLDER: true}
var notices: Array[String] = []

func _initialize() -> void:
	run.call_deferred()

func holding(on: bool) -> void:
	held[HOLDER] = on

func waits_said() -> int:
	return notices.count(SessionController.LINK_WAIT)

func build(by_itself: bool = false) -> void:
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	app.auto_connect = by_itself
	link = OfflineLink.new()
	link.attached = false
	link.accepts_while_detached = false
	app.link.free()
	app.link = link
	if by_itself:
		app.startup_watch.warmup.stage = ShaderWarmup.Stage.HOLD
	root.add_child(app)
	app.startup_watch.warmup.stage = ShaderWarmup.Stage.OFF
	app.contexts.session.host_link_held = func() -> bool: return held[HOLDER]
	notices.clear()
	app.console.line_shown.connect(func(text: String) -> void: notices.append(text))
	await settle(5)
	start = app.start_controller

func build_real() -> void:
	await build()
	app.contexts.start.host_auto_load = func() -> bool: return true
	app.startup_watch.warm_wanted = func() -> bool: return true
	app.contexts.session.host_link_held = app.startup_watch.holds_link

func finish_pass() -> void:
	var warmup: ShaderWarmup = app.startup_watch.warmup
	for frame: int in range(8):
		warmup.process_frame_work(0.016)
	check(warmup.stage == ShaderWarmup.Stage.OFF, "the pass has ended")

func made_once(way: String, end: Callable) -> void:
	await build_real()
	app.session_controller.open_link()
	await settle(5)
	check(link.opened == 0 and app.session_controller.connect_held(), "%s: the real gate holds the connect" % way)
	await end.call()
	await settle(10)
	check_eq(link.opened, 1, "%s: the connect is made exactly once" % way)
	check(not app.session_controller.connect_held(), "%s: nothing is held after it" % way)
	await leave()

func leave() -> void:
	app.queue_free()
	await settle(3)

func session(upstream: String, game: String, echo: bool = true) -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": upstream, "game": game, "echo": echo}]])
	await settle()

func connect_link() -> void:
	link.attached = true
	link.set_state("connected")
	await settle()

func goes_through(way: String) -> void:
	check(link.opened == 0 and app.session_controller.connect_held(), "%s: held while the shaders compile" % way)
	check_eq(waits_said(), 1, "%s: the wait is said once" % way)
	holding(false)
	await settle(5)
	check_eq(link.opened, 1, "%s: made by itself, once" % way)
	check(not app.session_controller.connect_held(), "%s: nothing is held after it" % way)
	check_eq(waits_said(), 1, "%s: nothing more is said" % way)

func run() -> void:
	root.size = Vector2i(1600, 900)
	await owner_rule()
	await reconnect_in_play()
	await way_in("a connect asked for", func() -> void: app.session_controller.open_link())
	await way_in("Play online in the menu", func() -> void: app.hud.menu.registry.run(&"game.link"))
	await way_in("the inspector", func() -> void: await app.inspector_attach.connect_again(""))
	await connect_at_start()
	await ends_of_the_hold()
	await inspector_waits()
	await start_window()
	await start_buttons()
	await given_up()
	await typed_unconnected()
	await already_connected()
	await text_client()
	end_test(1 if failed else 0)

func owner_rule() -> void:
	var yes := func() -> bool: return true
	var no := func() -> bool: return false
	check(StartupWatch.pass_coming(true, false, yes), "a pass that is going to come holds before it has begun")
	check(not StartupWatch.pass_coming(true, false, no), "the warm-up off, or headless: no hold")
	check(not StartupWatch.pass_coming(false, false, yes), "a start that loads nothing by itself: no hold")
	check(not StartupWatch.pass_coming(true, true, yes), "once the load has begun or cannot come, only the pass itself holds")
	await build()
	var watch: StartupWatch = app.startup_watch
	check(not watch.holds_link(), "no pass: no hold")
	watch.warmup.stage = ShaderWarmup.Stage.HOLD
	check(watch.holds_link() and watch.holds_link() == watch.warmup.holds_play(), "a pass that runs holds, as it holds Play")
	watch.warmup.warm_start = true
	check(not watch.holds_link(), "a start proven warm: no hold")
	watch.warmup.warm_start = false
	watch.warmup.stage = ShaderWarmup.Stage.OFF
	check(not watch.holds_link(), "a pass that ended or gave up: no hold")
	await leave()

func reconnect_in_play() -> void:
	await build()
	app.contexts.session.host_link_held = app.startup_watch.holds_link
	app.session_controller.open_link()
	await connect_link()
	await session("connected", "menu")
	app.startup_watch.warmup.stage = ShaderWarmup.Stage.HOLD
	check(app.contexts.session.link_held(), "the account menu is not play yet")
	app.startup_watch.warmup.stage = ShaderWarmup.Stage.OFF
	await session("connected", "playing")
	link.close()
	await settle()
	var opened: int = link.opened
	app.startup_watch.warmup.stage = ShaderWarmup.Stage.HOLD
	app.session_controller.open_link()
	app.startup_watch.warmup.stage = ShaderWarmup.Stage.OFF
	check(link.opened == opened + 1 and not app.session_controller.connect_held(), "after play has begun a reconnect is made at once")
	await leave()

func way_in(way: String, ask: Callable) -> void:
	holding(true)
	await build()
	ask.call()
	await settle(5)
	app.session_controller.open_link()
	await settle(5)
	await goes_through(way)
	await leave()

func connect_at_start() -> void:
	holding(true)
	await build(true)
	await goes_through("a connect at the start")
	await leave()

func open_window() -> void:
	var probe := FakeProbe.new()
	app.add_child(probe)
	start.setup()
	start.probe.queue_free()
	start.probe = probe
	start.open_start()
	await settle()

func start_window() -> void:
	holding(true)
	await build()
	await open_window()
	start.screen.log_in_button.pressed.emit()
	await settle(5)
	check(start.phase == "connecting" and start.screen.visible, "the start window stays while the connection waits")
	check_eq(start.screen.status.text, SessionController.LINK_WAIT, "and says what it waits for")
	await goes_through("the start window")
	check(start.phase == "connecting" and start.screen.status.text.begins_with("Connecting to"), "then it says it connects: %s" % start.screen.status.text)
	await leave()

func given_up() -> void:
	holding(true)
	await build()
	await open_window()
	start.screen.log_in_button.pressed.emit()
	await settle()
	start.screen.cancel_pressed.emit()
	await settle()
	check(start.phase == "choose" and not app.session_controller.connect_held(), "Cancel gives the waiting connection up")
	start.screen.log_in_button.pressed.emit()
	await settle()
	app.hud.menu.registry.run(&"game.link")
	await settle()
	check(start.phase == "choose" and not app.session_controller.connect_held(), "so does Play online in the menu, pressed again")
	app.session_controller.open_link()
	start.play_offline()
	await settle()
	check(start.phase == "offline_list" and not app.session_controller.connect_held(), "the connection gate never holds offline play; it gives the waiting connection up")
	holding(false)
	await settle(5)
	check_eq(link.opened, 0, "a connection given up is not made")
	await leave()

func typed_unconnected() -> void:
	holding(true)
	await build()
	app.session_controller.submit_typed("play Tester")
	check(notices.has(CommandSink.NOT_CONNECTED), "typed with no connection asked for: not connected")
	app.session_controller.open_link()
	notices.clear()
	app.session_controller.submit_typed("play Tester")
	check(notices.has(SessionController.LINK_WAIT) and not notices.has(CommandSink.NOT_CONNECTED), "typed while the connection waits: the wait is said")
	check(link.sent.is_empty() and link.opened == 0, "and nothing goes out")
	await leave()

func already_connected() -> void:
	holding(false)
	await build()
	app.session_controller.open_link()
	await connect_link()
	await session("connected", "menu")
	holding(true)
	app.session_controller.submit_typed("play Tester")
	check(not link.sent.has("play Tester") and notices.has(SessionController.LINE_WAIT), "connected before a pass: a typed play waits")
	await session("connected", "menu", false)
	app.session_controller.submit_typed(PHRASE)
	check(not link.sent.has(PHRASE), "and so does a typed pass phrase")
	check(not "\n".join(notices).contains(PHRASE), "which is shown nowhere")
	holding(false)
	app.session_controller.submit_typed(PHRASE)
	check(link.sent.has(PHRASE), "after the pass it is sent")
	await leave()

func text_client() -> void:
	holding(true)
	await build()
	app.session_controller.open_link()
	await settle(5)
	var chooser := TCPServer.new()
	chooser.listen(0, "127.0.0.1")
	var number: int = chooser.get_local_port()
	chooser.stop()
	app.client_port.use(true, number)
	var caller := StreamPeerTCP.new()
	caller.connect_to_host("127.0.0.1", number)
	var heard: String = ""
	var deadline: int = Time.get_ticks_msec() + 3000
	while Time.get_ticks_msec() < deadline and not heard.contains(SessionController.LINK_WAIT):
		await process_frame
		heard += read_from(caller)
	for frame: int in range(20):
		await process_frame
		heard += read_from(caller)
	check_eq(heard.count(SessionController.LINK_WAIT), 1, "a text client is told once that the connection waits")
	check(not heard.contains("Not sent"), "and is not told of a line it never sent")
	caller.disconnect_from_host()
	app.client_port.use(false, number)
	await leave()

func read_from(caller: StreamPeerTCP) -> String:
	caller.poll()
	if caller.get_status() != StreamPeerTCP.STATUS_CONNECTED or caller.get_available_bytes() <= 0:
		return ""
	var text: String = ""
	for number: int in range(caller.get_available_bytes()):
		var byte: int = caller.get_u8()
		if byte > 0 and byte < 128:
			text += String.chr(byte)
	return text

func ends_of_the_hold() -> void:
	var warmup := func() -> ShaderWarmup: return app.startup_watch.warmup
	await made_once("no load", func() -> void: app.startup_watch.no_load())
	await made_once("a failed load", func() -> void:
		app.startup_watch.no_load()
		warmup.call().stage = ShaderWarmup.Stage.AWAIT_VIEW
		warmup.call().view_opening(null, true)
		await finish_pass())
	await made_once("a pass that gives up", func() -> void:
		app.startup_watch.no_load()
		warmup.call().stage = ShaderWarmup.Stage.CLOSE
		warmup.call().capped = true
		await finish_pass())
	await made_once("LET ME IN", func() -> void:
		app.startup_watch.no_load()
		warmup.call().stage = ShaderWarmup.Stage.HOLD
		warmup.call().set_done = true
		warmup.call().let_in())
	await made_once("the normal end", func() -> void:
		app.startup_watch.no_load()
		warmup.call().stage = ShaderWarmup.Stage.CLOSE
		await finish_pass())

func inspector_waits() -> void:
	holding(true)
	await build()
	var attach: InspectorAttach = app.inspector_attach
	attach.server = StreamPeerTCP.new()
	var answers: Array[Dictionary] = []
	var ask := func() -> void: answers.append(await attach.connect_again(""))
	ask.call()
	await settle(10)
	check(answers.is_empty() and link.opened == 0 and app.session_controller.connect_held(), "the inspector waits while the connect is held")
	holding(false)
	await settle(10)
	check_eq(link.opened, 1, "and the connect is made once the hold ends")
	check(answers.is_empty() or str(answers[0].get("error", "")) != SessionController.LINK_WAIT, "the wait is not what it fails with")
	await leave()

func start_buttons() -> void:
	holding(false)
	await build()
	await open_window()
	var monitor: StartupMonitor = start.loading_panel.monitor
	monitor.start_run()
	start.follow_loading()
	check(start.screen.log_in_button.disabled and start.screen.offline_button.disabled, "both Play buttons are greyed out while the start loads")
	for stage: Dictionary in StartupMonitor.STAGES:
		if stage["id"] != StartupMonitor.GRAPHICS:
			monitor.skip(stage["id"], "not run")
	monitor.begin(StartupMonitor.GRAPHICS)
	start.follow_loading()
	check(start.screen.log_in_button.disabled and start.screen.offline_button.disabled, "and while it compiles: the buttons open only when loading and compiling are done")
	monitor.end(StartupMonitor.GRAPHICS)
	monitor.settle_if_done()
	start.follow_loading()
	check(not start.screen.log_in_button.disabled and not start.screen.offline_button.disabled, "both open once loading and compiling are done")
	await leave()
