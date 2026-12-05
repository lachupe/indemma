# tier: fast
extends "res://tests/test_support.gd"

# FEAT.512 (the user's request of 2026-12-03: "clicking on HP bar should set wimpy to this level. there also needs to be a button
# and bind to set wimpy to 999"), in the explorer with no map and a link that records what would go out:
#   - the click's level: the share of the hit-point bar under the pointer times the full hit points, rounded;
#   - a click (press and release at one point, no drag) anywhere on the hero's hit-point bar sends `change wimpy N` with
#     that level once; the line keeps MUME's value until MUME's answer moves it there;
#   - a press let go off the bar, or ended by a right click or Escape, sends nothing;
#   - the hero frame's "flee at once" button runs UnitFrame.FLEE_AT_ONCE through the client's commands, which sends
#     `change wimpy 999`, and the bar marks a wimpy above the full hit points at its right end;
#   - a key bound to the same Command (`#bind`) sends what the button sends.
#
#   ./run.sh --headless --script tests/wimpy_bar_smoke.gd

## Loaded before Hud is named (see tests/status_line_smoke.gd).
const FIRST := preload("res://src/runtime/hud/target_bar.gd")

var ROOT: String = "user://wimpy_bar_smoke-%d" % OS.get_process_id()
var failed: bool = false
var app: Node3D
var link: OfflineLink

func _initialize() -> void:
	call_deferred("run")

func say(package: String, payload: Variant) -> void:
	link.feed([[package, payload]])
	app.hud.stats.refresh()

func sent_since(from: int) -> Array[String]:
	return link.sent.slice(from)

## A press at `point` of the canvas and its release at `release` (the same point by default), as the mouse gives them.
func click_at(point: Vector2, release: Variant = null) -> void:
	var at: Vector2 = root.get_final_transform() * point
	var down := InputEventMouseButton.new()
	down.position = at
	down.global_position = at
	down.button_index = MOUSE_BUTTON_LEFT
	down.button_mask = MOUSE_BUTTON_MASK_LEFT
	down.pressed = true
	Input.parse_input_event(down)
	await settle(1)
	var up: InputEventMouseButton = down.duplicate()
	if release is Vector2:
		up.position = root.get_final_transform() * (release as Vector2)
		up.global_position = up.position
	up.button_mask = 0
	up.pressed = false
	Input.parse_input_event(up)
	await settle(2)

## The canvas point at `share` of a bar's inner trough, on its middle line.
func point_of(bar: VitalBar, share: float) -> Vector2:
	return bar.get_global_rect().position + Vector2(bar.x_of(share), bar.size.y * 0.5)

func math(frame: UnitFrame) -> void:
	var bar: VitalBar = frame.hp
	for share: float in [0.0, 0.25, 0.5, 0.73, 1.0]:
		var back: float = bar.share_at(bar.x_of(share))
		check(absf(back - share) < 0.001, "a share's point gives the share back: %f -> %f" % [share, back])
	check(bar.share_at(-50.0) == 0.0 and bar.share_at(bar.size.x + 50.0) == 1.0, "a point off the bar is its nearest end")
	# Worked examples: [full hit points, share, level].
	for case: Array in [[100.0, 0.5, 50], [100.0, 0.0, 0], [160.0, 0.25, 40], [37.0, 0.73, 27], [37.0, 1.0, 37], [90.0, 0.333, 30]]:
		frame.set_wimpy(-1.0, float(case[0]))
		check(frame.wimpy_for(float(case[1])) == int(case[2]),
			"%s of %s hit points is wimpy %d: %d" % [case[1], case[0], case[2], frame.wimpy_for(float(case[1]))])

func run() -> void:
	root.size = Vector2i(1280, 800)
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	link = OfflineLink.new()
	app.link.free()
	app.link = link
	app.commands.root = ROOT
	DirAccess.make_dir_recursive_absolute(ROOT)
	root.add_child(app)
	await settle(5)
	var hud: Hud = app.hud
	var frame: UnitFrame = hud.frame
	var bar: VitalBar = frame.hp

	link.feed([["Char.StatusVars", {"name": "Tester", "level": 10}]])
	link.feed([["Char.Vitals", {"hp": 90, "maxhp": 100, "mana": 40, "maxmana": 50, "mp": 80, "maxmp": 90}]])
	say(Protocol.MMAPPER_CHAR_WIMPY, {"wimpy": 20})
	await settle(5)
	math(frame)
	say(Protocol.MMAPPER_CHAR_WIMPY, {"wimpy": 21})
	say("Char.Vitals", {"hp": 90, "maxhp": 100})
	await settle(3)
	check(bar.marker_draggable and is_equal_approx(bar.marker, 0.21), "MUME's wimpy (21 of 100) is the line on the bar: %f" % bar.marker)

	# A click away from the line sets the wimpy to the hit points under the pointer.
	var mark: int = link.sent.size()
	await click_at(point_of(bar, 0.6))
	check(sent_since(mark) == ["change wimpy 60"] and is_equal_approx(bar.marker, 0.21) and is_equal_approx(bar.ghost, 0.6),
		"a click at 60%% of the bar sends `change wimpy 60` once; the line waits for MUME: %s, %f" % [sent_since(mark), bar.marker])
	say(Protocol.MMAPPER_CHAR_WIMPY, {"wimpy": 60})
	await settle(2)
	check(is_equal_approx(bar.marker, 0.6) and bar.ghost < 0.0, "MUME's answer moves the line to the click: %f" % bar.marker)

	# A press let go off the bar sends nothing (a clamped share would send 0); a right click or Escape while held neither.
	mark = link.sent.size()
	await click_at(point_of(bar, 0.4), bar.get_global_rect().position + Vector2(-30.0, bar.size.y * 0.5))
	check(sent_since(mark).is_empty() and bar.dragging < 0.0 and is_equal_approx(bar.marker, 0.6),
		"a press let go left of the bar sends nothing and the line stays: %s" % [sent_since(mark)])
	var held := InputEventMouseButton.new()
	held.position = root.get_final_transform() * point_of(bar, 0.4)
	held.global_position = held.position
	held.button_index = MOUSE_BUTTON_LEFT
	held.button_mask = MOUSE_BUTTON_MASK_LEFT
	held.pressed = true
	for ender: InputEvent in [InputBindings.parse_chord("Escape").event(), null]:
		Input.parse_input_event(held)
		await settle(1)
		var how: String = "Escape"
		if ender == null:
			var right := InputEventMouseButton.new()
			right.position = held.position
			right.global_position = held.position
			right.button_index = MOUSE_BUTTON_RIGHT
			right.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
			right.pressed = true
			ender = right
			how = "a right click"
		check(bar.dragging >= 0.0, "a press takes the line (%s next)" % how)
		Input.parse_input_event(ender)
		await settle(1)
		var up: InputEventMouseButton = held.duplicate()
		up.button_mask = 0
		up.pressed = false
		Input.parse_input_event(up)
		await settle(2)
		check(sent_since(mark).is_empty() and bar.dragging < 0.0 and is_equal_approx(bar.marker, 0.6),
			"%s while held lets the line go and the release sends nothing: %s" % [how, sent_since(mark)])
		if ender is InputEventMouseButton:
			var right_up: InputEventMouseButton = (ender as InputEventMouseButton).duplicate()
			right_up.pressed = false
			right_up.button_mask = 0
			Input.parse_input_event(right_up)
			await settle(1)

	# The button: the client's Command, sent as `change wimpy 999`; the line then stands at the bar's right end.
	check(frame.flee_now.visible and frame.flee_now.get_global_rect().position.x >= bar.get_global_rect().end.x
		and frame.get_rect().encloses(frame.flee_now.get_rect()), "the flee-at-once button stands after the hit-point bar, inside the frame")
	mark = link.sent.size()
	frame.flee_now.pressed.emit()
	await settle(2)
	check(sent_since(mark) == ["change wimpy 999"], "the button sends `change wimpy 999`: %s" % [sent_since(mark)])
	say(Protocol.MMAPPER_CHAR_WIMPY, {"wimpy": 999})
	await settle(2)
	check(is_equal_approx(bar.marker, 1.0), "a wimpy above the full hit points is marked at the bar's right end: %f" % bar.marker)

	# The binding: a key bound to the button's Command sends what the button sends.
	app.commands.engine.run_typed("#bind Ctrl+F9=" + UnitFrame.FLEE_AT_ONCE)
	await settle(2)
	app.get_viewport().gui_release_focus()
	mark = link.sent.size()
	Input.parse_input_event(InputBindings.parse_chord("Ctrl+F9").event())
	await settle(3)
	check(sent_since(mark) == ["change wimpy 999"], "a key bound to it sends `change wimpy 999`: %s" % [sent_since(mark)])

	app.queue_free()
	await settle(2)
	if not failed:
		print("PASS: a click on the hit-point bar sets the wimpy there; the button and a key send change wimpy 999")
	end_test(1 if failed else 0)
