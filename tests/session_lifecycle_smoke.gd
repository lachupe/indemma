# tier: fast
extends "res://tests/test_support.gd"

# ARCH.5 part 3: the session's life in one owner. The listeners of the link's state and of MMapper's session state react
# in a defined order on every transition (connect, login, in game, quit, MUME gone, disconnect, reconnect); the order
# below was recorded on main before SessionLifecycle existed and must not change (the three that joined it, MapMatch, Collector and DoorState, took the session state from the package router instead of the raw package: ARCH.5; MapMatch left it again with ADR 0169, which stopped reading MMapper's map; SessionGate joined after the important log with FIX.714, its quiet clock). The same smoke checks the lifecycle's
# own contract: the phases it reports, the one forget(reason), and that its stages run in their defined order.
# Synthetic: the world scene with no map and a link that never opens.
#
#   ./run.sh --headless --script tests/session_lifecycle_smoke.gd

## The listeners of the link's state, in the order they are called (file of the object that owns each).
const LINK_ORDER: Array[String] = [
	"coin_loot.gd", "room_chars.gd", "collector.gd", "quiet_read.gd", "transcript_filter.gd", "important_log.gd", "session_gate.gd", "session_controller.gd", "teleport_look.gd",
	"account_screen.gd", "session_controller.gd", "text_dialogs.gd", "live_capture.gd", "profiles_controller.gd", "start_controller.gd",
	"log_off_controller.gd",
]
## The same for MMapper's session state.
const SESSION_ORDER: Array[String] = [
	"char_vitals.gd", "hold_present", "group_frames.gd", "coin_loot.gd", "collector.gd", "quiet_read.gd", "transcript_filter.gd", "important_log.gd", "session_gate.gd", "char_level_request.gd",
	"known_skills.gd",
	"char_stat_request.gd", "teleport_look.gd", "session_controller.gd", "account_screen.gd", "session_controller.gd", "startup_watch.gd", "client_events.gd", "inventory.gd",
	"text_dialogs.gd", "trade_state.gd", "door_state.gd", "live_capture.gd", "profiles_controller.gd", "start_controller.gd", "log_off_controller.gd",
	"char_vitals.gd", "release_present", "group_frames.gd",
]

var failed: bool = false
var app: Node3D
var link: OfflineLink
var trace: Array[String] = []
## The phase changes seen, [from, to].
var phases: Array[Array] = []
const PHASES: Array[String] = ["0>1", "1>2", "2>4", "4>3", "3>4", "4>0", "0>1", "1>3"]

func _initialize() -> void:
	call_deferred("run")

func owner_file(handler: Callable) -> String:
	var target: Object = handler.get_object()
	var script: Script = target.get_script() as Script if target != null else null
	if script == null:
		return "?"
	return script.resource_path.get_file() if not script.resource_path.is_empty() else String(handler.get_method())

## Every listener of the link's state and of the session's state notes its owner as it is called: the router says so for its
## own and the lifecycle's, and the lifecycle's own hooks (which only pass the notification on) are left out.
func instrument() -> void:
	PackageRouter.of(link).observer = func(handler: Callable) -> void:
		var who: String = owner_file(handler)
		if who != "session_lifecycle.gd":
			trace.append(who)

func session(upstream: String, game: String, extra: Dictionary = {}) -> Array[String]:
	trace.clear()
	var payload: Dictionary = {"role": "driving", "upstream": upstream, "game": game, "echo": true}
	payload.merge(extra, true)
	link.feed([["MMapper.Session.State", payload]])
	return trace.duplicate()

func link_state(state: String) -> Array[String]:
	trace.clear()
	link.set_state(state)
	return trace.duplicate()

func fresh_order() -> void:
	var wire := MumeLink.new()
	var lifecycle := SessionLifecycle.new()
	lifecycle.link = wire
	var router := PackageRouter.of(wire)
	var events: Array[String] = []
	lifecycle.on_link_state(SessionLifecycle.Stage.WATCHERS, func(_s: String) -> void: events.append("watch"))
	lifecycle.on_session_state(SessionLifecycle.Stage.CONTROL, func(_s: Dictionary) -> void: events.append("control"))
	router.on_link_state(func(_s: String) -> void: events.append("link"))
	router.on_session_state(func(_s: Dictionary) -> void: events.append("session"))
	router.on(Protocol.MMAPPER_SESSION_STATE, func(_p: String, _s: Variant) -> void: events.append(wire.role))
	lifecycle.on_session_state(SessionLifecycle.Stage.LOGIN, func(_s: Dictionary) -> void: events.append("login"))
	lifecycle.on_link_state(SessionLifecycle.Stage.REQUESTS, func(_s: String) -> void: events.append("request"))
	wire.set_state("connected")
	wire.dispatch(Protocol.MMAPPER_SESSION_STATE, {"role": "driving"})
	check(events == ["request", "link", "watch", "driving", "login", "session", "control"],
		"fresh stages run in order with current role and independent listeners in place: %s" % [events])
	wire.free()

func run() -> void:
	fresh_order()
	root.size = Vector2i(1600, 900)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.link.free()
	app.link = OfflineLink.new()
	app.persist_settings = false
	root.add_child(app)
	link = app.link
	await settle(5)
	instrument()
	app.lifecycle.transitioned.connect(func(from: int, to: int) -> void: phases.append([from, to]))

	# Connect, login, in the game, left it, MUME gone, disconnect, reconnect: each notification calls every listener once
	# in the recorded order.
	var steps: Array[Dictionary] = []
	steps.append({"what": "link connecting", "trace": link_state("connecting"), "expect": LINK_ORDER})
	steps.append({"what": "link connected", "trace": link_state("connected"), "expect": LINK_ORDER})
	steps.append({"what": "session: MUME not there yet", "trace": session("disconnected", "unknown"), "expect": SESSION_ORDER})
	steps.append({"what": "session: login prompt", "trace": session("connected", "menu", {"login": {"stage": "name"}}), "expect": SESSION_ORDER})
	steps.append({"what": "session: character in the game", "trace": session("connected", "playing"), "expect": SESSION_ORDER})
	var readers: SessionReaders = app.readers
	var loot: GroundLoot = app.ground_loot
	check(loot.coins == readers.coin_loot, "the loot view uses the session's coin reader")
	loot.coins.configure("on")
	steps.append({"what": "session: rented", "trace": session("connected", "rented"), "expect": SESSION_ORDER})
	check(not loot.coins.enabled, "renting resets coin collection")
	steps.append({"what": "session: quit", "trace": session("connected", "quit"), "expect": SESSION_ORDER})
	steps.append({"what": "session: MUME gone", "trace": session("disconnected", "unknown"), "expect": SESSION_ORDER})
	steps.append({"what": "link disconnected", "trace": link_state("disconnected"), "expect": LINK_ORDER})
	steps.append({"what": "link reconnecting", "trace": link_state("connecting"), "expect": LINK_ORDER})
	steps.append({"what": "link reconnected", "trace": link_state("connected"), "expect": LINK_ORDER})
	steps.append({"what": "session: back in the game", "trace": session("connected", "playing"), "expect": SESSION_ORDER})
	for step: Dictionary in steps:
		var got: Array = step["trace"]
		check(got == step["expect"], "%s: listeners in the recorded order (%s)" % [step["what"], ", ".join(got)])
		if got != step["expect"]:
			failed = true
	lifecycle_checks()
	if failed:
		print("session lifecycle smoke FAILED")
		end_test(1)
		return
	print("session lifecycle smoke OK")
	end_test(0)

class CountingClock extends WorldClock:
	var cleared: int = 0
	func clear() -> void:
		cleared += 1
		super()

func lifecycle_checks() -> void:
	check(app.lifecycle.phase == SessionLifecycle.Phase.IN_GAME, "the phase after the last step: in the game")
	var moves: Array[String] = []
	for change: Array in phases:
		moves.append("%d>%d" % change)
	check(moves == PHASES, "the phases the steps went through: %s" % ", ".join(moves))

	# The stages run in their defined order, whichever subscribed first.
	var order: Array[String] = []
	for stage: int in [SessionLifecycle.Stage.WATCHERS, SessionLifecycle.Stage.CONTROL, SessionLifecycle.Stage.LOGIN,
			SessionLifecycle.Stage.REQUESTS]:
		app.lifecycle.on_session_state(stage as SessionLifecycle.Stage, func(_payload: Dictionary) -> void:
			order.append(SessionLifecycle.Stage.keys()[stage]))
	session("connected", "playing")
	check(order == ["REQUESTS", "LOGIN", "CONTROL", "WATCHERS"], "the stages run in order: %s" % ", ".join(order))

	# forget(reason): the readers, with the game's clock going only with the link, then the higher layers' hook.
	var fresh := SessionLifecycle.new()
	var registry := SessionReaders.new()
	var clock := CountingClock.new()
	registry.world_clock = clock
	var extra: Array[int] = [0]
	fresh.bind_forget(registry, func() -> void: extra[0] += 1)
	fresh.forget(SessionReaders.LEFT_GAME)
	check(clock.cleared == 0 and extra[0] == 1, "left the game: the clock stays, the features forget")
	fresh.forget(SessionReaders.LINK_DOWN)
	check(clock.cleared == 1 and extra[0] == 2, "link down: the clock goes too")
