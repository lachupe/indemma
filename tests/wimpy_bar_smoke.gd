# tier: fast
extends "res://tests/test_support.gd"

# FEAT.512 (the user, 2026-12-03: "clicking on HP bar should set wimpy to this level. there also needs to be a button
# and bind to set wimpy to 999"), in the explorer with no map and a link that records what would go out:
#   - the click's level: the share of the hit-point bar under the pointer times the full hit points, rounded, never
#     below 0, whatever the bar's width and the maximum;
#   - a click (press and release at one point, no drag) anywhere on the hero's hit-point bar sends `change wimpy N` with
#     that level once; the line keeps MUME's value until MUME's answer moves it there;
#   - the hero frame's "flee at once" button runs UnitFrame.FLEE_AT_ONCE through the client's commands, which sends
#     `change wimpy 999`, and the bar marks a wimpy above the full hit points at its right end;
#   - the same Command ships on no key, and bound to one (`#bind`) the key sends what the button sends.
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

## A press and release at `point` of the canvas, as the mouse gives it.
func click_at(point: Vector2) -> void:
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
	for maximum: float in [100.0, 160.0, 37.0]:
		frame.set_wimpy(-1.0, maximum)
		for share: float in [0.0, 0.25, 0.5, 0.73, 1.0]:
			check(frame.wimpy_for(share) == maxi(roundi(share * maximum), 0),
				"the level is the share of the full hit points, rounded: %f of %f -> %d" % [share, maximum, frame.wimpy_for(share)])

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

	# The binding: shipped on no key; a key bound to the button's Command sends what the button sends.
	var resolver: InputBindings = hud.bindings
	var none: Array[String] = []
	for entry: Dictionary in resolver.entries():
		if str(entry["command"]).strip_edges() == UnitFrame.FLEE_AT_ONCE:
			none.append(str(entry["key"]))
	check(none.is_empty(), "no shipped key runs %s: %s" % [UnitFrame.FLEE_AT_ONCE, none])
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
