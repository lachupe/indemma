# tier: live
extends "res://tests/test_support.gd"

# Live check against a running MMapper. Starts the real scene, takes MMapper's downstream
# session, and verifies that terminal output, a confirmed position and typed input all work
# over the WebSocket alone.
#
# Requires MMapper built with WITH_FRONTEND, "Frontend protocol enabled" set, and a map
# loaded. Run it with the same map MMapper has open, or room identities will not resolve:
#
#   ./run.sh --script tests/session_live_smoke.gd -- \
#       --map=/path/to/map.xml --mmapper=ws://127.0.0.1:4243 --no-profile
#
# --no-profile keeps the profile screen from opening over the scene, so that the capture shows the
# map and nothing chooses a profile or writes map progress for one.
#
# Nothing else may be attached to MMapper: this client takes the session and drives it.

const CaptureDir = preload("res://tests/capture_dir.gd")

var app: Node3D
var capture_path: String = CaptureDir.path("session-live.png")

func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, message: String) -> void:
	checks_run += 1
	if not condition:
		push_error(message)
		end_test(1)
		assert(condition, message)

## Waits until `predicate` returns true, or fails after `seconds`.
func until(predicate: Callable, seconds: float, message: String) -> void:
	var deadline: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if predicate.call():
			return
	check(false, "timed out waiting for " + message)

func run() -> void:
	check("--no-profile" in OS.get_cmdline_user_args(), "pass --no-profile so the profile screen stays shut")
	var packed: PackedScene = load("res://scenes/world.tscn")
	app = packed.instantiate()
	root.add_child(app)
	await process_frame

	check(app.auto_connect, "pass --mmapper=ws://host:port so the link opens on start")
	await until(func() -> bool: return app.catalogue != null, 60.0, "the map to load")
	print("map loaded: %d rooms" % app.catalogue.rooms.size())

	await until(func() -> bool: return not app.session_controller.connect_held(), 300.0, "no connect to be held")
	await until(func() -> bool: return app.link.state == "connected", 10.0, "the MMapper link")
	print("link connected to " + app.link.url)

	# MMapper replays its position the moment a frontend subscribes, which normally happens
	# while the map is still loading. Assert on the stored payload rather than on the signal,
	# so the check does not depend on which finished first.
	await until(func() -> bool: return not app.last_remote_position.is_empty(), 10.0, "a confirmed position")
	var payload: Dictionary = app.last_remote_position
	var resolved: String = app.readers.map_match.resolve_room(app.catalogue, payload)
	print("live position: serverId=%s -> local %s" % [MumeLink.server_token(payload), resolved])
	check(not resolved.is_empty(), "the reported room's MUME id resolves in the loaded map (a room MUME gives no id cannot)")
	check(app.body_view.current == resolved, "the scene followed MMapper to " + str(payload.get("name", "")))

	# MMapper offers its single downstream session to the first frontend that connects, so
	# this client should be driving rather than watching someone else.
	check(app.link.is_driving(), "the link owns the session (is another client connected?)")
	print("role: " + app.link.role)

	# The transcript already holds MUME's banner: it streamed in while the map was loading,
	# so wait for content rather than for growth.
	await until(func() -> bool: return app.console.all_lines().size() > ConsolePanel.VISIBLE_LINES,
		20.0, "terminal output")
	print("transcript holds %d lines" % app.console.all_lines().size())

	# Scrollback must hold more than the window shows, and Shift+PageUp must move within it.
	# RichTextLabel lays text out deferred, so the scrollbar range is only correct after a
	# frame has been drawn with the new content.
	await process_frame
	await RenderingServer.frame_post_draw
	var bar: VScrollBar = app.console.transcript.get_v_scroll_bar()
	print("scrollbar: value=%f min=%f max=%f page=%f height=%f" % [bar.value, bar.min_value, bar.max_value, bar.page, app.console.transcript.size.y])
	var bottom: float = bar.value
	app.console.scroll_by(-app.console.page_lines())
	check(bar.value < bottom, "Shift+PageUp scrolls back through the transcript")
	check(not app.console.transcript.scroll_following, "scrolled back, incoming text does not yank the view")
	app.console.scroll_by(app.console.page_lines() * 4)
	check(app.console.transcript.scroll_following, "returning to the bottom resumes following")

	# Input goes through MMapper's normal downstream path, so a mapper command is answered
	# by MMapper itself: MUME has never heard of "_help".
	var before_command: int = app.console.all_lines().size()
	app.session_controller.sink.send("_help")
	await until(func() -> bool: return app.console.all_lines().size() > before_command + 3, 10.0,
		"a reply to _help")
	check("Mapping commands" in app.console.transcript.get_parsed_text(), "the mapper answered the command")
	print("input accepted; mapper replied")

	# Position changes must move the scene, not merely arrive. MMapper's own "_map goto"
	# relocates the player without needing a MUME login, and reports it the same way a real
	# movement would.
	var start_room: String = app.body_view.current
	var moves: Array[Dictionary] = []
	app.link.position_changed.connect(func(payload: Dictionary) -> void: moves.append(payload))
	app.session_controller.sink.send("_map goto 1")
	await until(func() -> bool: return not moves.is_empty(), 15.0, "a position change")
	await until(func() -> bool: return app.body_view.current != start_room, 5.0, "the scene to follow it")
	print("moved: %s -> %s (%s)" % [start_room, app.body_view.current, app.catalogue.rooms[app.body_view.current]["name"]])
	check(app.body_view.current == app.readers.map_match.resolve_room(app.catalogue, moves.back()),
		"the scene is standing in the room MMapper reported")

	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(capture_path)
	print("captured " + capture_path)
	print("session live smoke OK")
	end_test(0)
