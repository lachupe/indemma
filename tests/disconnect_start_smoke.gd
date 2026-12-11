# tier: fast
extends "res://tests/test_support.gd"

# After a disconnect, back to the start window (TODO 11.10, docs/current/hud-and-input.md, "Start screen, login and characters"), synthetic: the
# world scene with no map and a link that records being opened and closed, driven through Log in by hand.
#
#   - MMapper saying MUME is not there yet while connecting changes nothing;
#   - logged in, MUME going (after it was there; a rent first) brings the start window back with why, and the link is
#     closed so that the next Log in takes MMapper's session anew;
#   - logged in, the link closing (MMapper gone, or dropped) brings the start window back;
#   - a link opened by hand after Play offline counts as logged in, and its closing does the same.
#
#   ./run.sh --headless --script tests/disconnect_start_smoke.gd

class FakeProbe extends MmapperProbe:
	func probe(_url: String) -> void:
		state = "ready"

var failed: bool = false
var app: Node3D
var link: OfflineLink
var start: StartController

func _initialize() -> void:
	call_deferred("run")

func state(upstream: String, game: String) -> void:
	link.feed([["MMapper.Session.State", {"role": "driving", "upstream": upstream, "game": game, "echo": true}]])
	await settle()

## Log in from the start window, through to MUME's account menu.
func log_in() -> void:
	start.screen.log_in_button.pressed.emit()
	await settle()
	link.attached = true
	link.set_state("connected")
	await state("disconnected", "unknown")
	check(start.phase == "connecting" and start.screen.visible, "MUME not there yet while connecting: still connecting")
	await state("connected", "menu")
	check(start.phase == "in" and not start.screen.visible, "logged in: the start window is away")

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
	var probe := FakeProbe.new()
	app.add_child(probe)
	start.probe.queue_free()
	start.probe = probe
	start.open_start()
	await settle()

	# -- MUME goes after a rent --
	await log_in()
	await state("connected", "playing")
	await state("connected", "rented")
	check(start.phase == "in" and not start.screen.visible, "rented, MUME still there: no start window yet")
	var closed: int = link.closed_count
	await state("disconnected", "unknown")
	check(start.screen.visible and start.phase == "choose", "MUME closed the connection: the start window")
	check("rented" in start.screen.notice.text and "MUME closed" in start.screen.notice.text and "Play offline" in start.screen.notice.text,
		"and it says why: '%s'" % start.screen.notice.text)
	check(link.closed_count == closed + 1 and link.state == "disconnected", "the link is closed with it")

	# -- The link closes --
	var opened: int = link.opened
	await log_in()
	check(link.opened == opened + 1, "Log in again takes the session anew")
	link.last_error = "Connection closed (code 1006)"
	link.close()
	await settle()
	check(start.screen.visible and start.phase == "choose" and "link to MMapper was closed" in start.screen.notice.text,
		"the link closing brings the start window back: '%s'" % start.screen.notice.text)

	# -- A link opened by hand after Play offline --
	link.last_error = ""
	start.screen.offline_button.pressed.emit()
	await settle()
	start.offline_screen.close()
	if app.profile_screen != null:
		app.profile_screen.close()
	start.phase = "offline"
	app.session_controller.open_link()
	await settle()
	check(start.phase == "in", "a link opened by hand after Play offline counts as logged in")
	link.close()
	await settle()
	check(start.screen.visible and start.phase == "choose", "and its closing brings the start window back")
	end_test(0)
