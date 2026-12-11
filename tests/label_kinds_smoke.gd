# tier: fast
extends "res://tests/test_support.gd"

# The words over the world in third person (FEAT.316), synthetic, no map: the rules, not today's numbers.
#   - Each kind's setting reaches its words: off hides them (a SteadyLabel is scaled to nothing, a Nameplate and the ground
#     items' row fade out), small/normal/large change their size in that order, and no other kind is touched.
#   - One show-distance rule (DistanceDial.label_reach()): the reach grows with the dial's tier and with the camera's zoom,
#     and a word past it is hidden, one within it shown.
#   - In the high view and the eyes nothing changes: every word is shown at its own size.
#   - The settings are kept and read back.
#
#   ./run.sh --headless --script tests/label_kinds_smoke.gd

const NEAR := Vector3(3.0, 0.0, 0.0)

var failed: bool = false
var camera: Camera3D

func run() -> void:
	camera = Camera3D.new()
	root.add_child(camera)
	camera.current = true
	camera.position = Vector3(0.0, 30.0, 40.0)
	camera.look_at(Vector3.ZERO)
	reach_rule()
	setting_rule()
	size_rule()
	kinds_rule()
	other_views_rule()
	frame_end_rule()
	saved_rule()
	LabelKinds.load_settings({})
	send(36.0, false)
	print("Label kinds smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func send(size: float, third: bool) -> void:
	var dial: Dictionary = DistanceDial.numbers()
	LabelKinds.frame(DialFollow.label_reaches(dial, size), DistanceDial.label_fade(dial), Vector3.ZERO, third)

func fresh() -> void:
	LabelKinds.load_settings({})
	send(36.0, true)

func steady_at(kind: StringName, point: Vector3) -> SteadyLabel:
	var label := SteadyLabel.make("Tharbad", point, Color.WHITE, 15.0)
	label.kind = kind
	root.add_child(label)
	label.global_position = point
	label.steady()
	return label

func reach_rule() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	for kind: StringName in LabelKinds.ORDER:
		var near: float = DistanceDial.label_reach(dial, kind, 36.0, "near")
		var normal: float = DistanceDial.label_reach(dial, kind, 36.0, "normal")
		var far: float = DistanceDial.label_reach(dial, kind, 36.0, "far")
		check(near < normal and normal < far, "%s: the reach grows with the dial's tier (%.0f, %.0f, %.0f)" % [kind, near, normal, far])
		var close: float = DistanceDial.label_reach(dial, kind, 6.0, "normal")
		var out: float = DistanceDial.label_reach(dial, kind, 120.0, "normal")
		check(close < normal and normal < out, "%s: the reach grows with the zoom (%.0f, %.0f, %.0f)" % [kind, close, normal, out])
	fresh()
	var reach: float = DistanceDial.label_reach(dial, LabelKinds.FIGURES, 36.0)
	check(LabelKinds.share(LabelKinds.FIGURES, NEAR) == 1.0, "a word near the figure is shown whole")
	check(LabelKinds.share(LabelKinds.FIGURES, Vector3(reach + 5.0, 0.0, 0.0)) == 0.0, "a word past the reach is hidden")
	var between: float = LabelKinds.share(LabelKinds.FIGURES, Vector3(reach * 0.9, 0.0, 0.0))
	check(between > 0.0 and between < 1.0, "a word at the reach's far end is fading: %.2f" % between)
	# The same word, zoomed in close: out of reach; zoomed out: in reach.
	var point := Vector3(reach * 0.8, 0.0, 0.0)
	send(6.0, true)
	check(LabelKinds.share(LabelKinds.FIGURES, point) == 0.0, "zoomed in close a far word is not drawn")
	send(120.0, true)
	check(LabelKinds.share(LabelKinds.FIGURES, point) == 1.0, "zoomed out the same word is drawn")

func setting_rule() -> void:
	fresh()
	var plate := Nameplate.new()
	plate.kind = LabelKinds.FIGURES
	root.add_child(plate)
	plate.set_title("Orc")
	plate.global_position = NEAR
	var steady: SteadyLabel = steady_at(LabelKinds.EXITS, NEAR)
	plate.frame(0.1)
	check(plate.visible and not steady.hidden_by_kind, "both shown to start with")
	LabelKinds.set_on(LabelKinds.FIGURES, false)
	plate.frame(0.1)
	steady.steady()
	check(not plate.visible, "figures off hides a figure's name")
	check(not steady.hidden_by_kind, "and leaves the exits' words alone")
	LabelKinds.set_on(LabelKinds.FIGURES, true)
	LabelKinds.set_on(LabelKinds.EXITS, false)
	plate.frame(0.1)
	steady.steady()
	check(plate.visible and steady.hidden_by_kind, "exits off hides the exits' words, not the names")
	LabelKinds.set_on(LabelKinds.EXITS, true)
	steady.steady()
	check(not steady.hidden_by_kind and steady.scale.x > 0.01, "turned on again they come back")
	plate.queue_free()
	steady.queue_free()

func size_rule() -> void:
	fresh()
	var label: SteadyLabel = steady_at(LabelKinds.PLACES, NEAR)
	var plate := Nameplate.new()
	root.add_child(plate)
	plate.set_title("Orc")
	plate.global_position = NEAR
	var seen: Dictionary = {}
	for size: StringName in LabelKinds.SIZES:
		LabelKinds.set_size(LabelKinds.PLACES, size)
		LabelKinds.set_size(LabelKinds.FIGURES, size)
		label.steady()
		plate.frame(0.1)
		seen[size] = [label.scale.x, plate.scale.x]
	for at: int in 2:
		check(seen[&"small"][at] < seen[&"normal"][at] and seen[&"normal"][at] < seen[&"large"][at],
			"%s: small < normal < large (%s)" % ["place name" if at == 0 else "figure name", str(seen)])
	LabelKinds.set_size(LabelKinds.PLACES, &"normal")
	label.steady()
	check(is_equal_approx(label.scale.x, seen[&"normal"][0]), "a size change on one kind leaves the other kinds' own")
	label.queue_free()
	plate.queue_free()

func kinds_rule() -> void:
	fresh()
	check(Nameplate.new().kind == LabelKinds.FIGURES and EntityView.name_plate().kind == LabelKinds.FIGURES, "a figure's plate is a figures word")
	var places := PlaceLabelView.new()
	root.add_child(places)
	check(places.label_for(0).kind == LabelKinds.PLACES, "a place name is a places word")
	check(SteadyLabel.make("N", Vector3.ZERO, Color.WHITE).kind == LabelKinds.EXITS, "a SteadyLabel is an exits word unless it says another")
	# The letters and the things are set where they are made; every kind has a setting name and a size.
	for kind: StringName in LabelKinds.ORDER:
		check(LabelKinds.NAMES.has(kind), "%s has a name in the settings" % kind)
	places.queue_free()

func other_views_rule() -> void:
	fresh()
	for kind: StringName in LabelKinds.ORDER:
		LabelKinds.set_on(kind, false)
		LabelKinds.set_size(kind, &"large")
	send(36.0, false)
	for kind: StringName in LabelKinds.ORDER:
		check(LabelKinds.share(kind, Vector3(5000.0, 0.0, 0.0)) == 1.0 and LabelKinds.size_factor(kind) == 1.0,
			"%s: outside third person the word is whole and as sized before" % kind)

func frame_end_rule() -> void:
	fresh()
	LabelKinds.set_size(LabelKinds.THINGS, &"large")
	LabelKinds.dial_frame(func(_point: Vector3, _pixels: float) -> float: return 12.0)
	check(ReadableSize.factor(camera, NEAR) == 12.0, "a frame's held rule sizes what stands in it")
	LabelKinds.end_frame()
	check(not LabelKinds.live.third and not LabelKinds.live.held_at.is_valid() and LabelKinds.live.reaches.is_empty(),
		"the frame ends with its sender: no third person, no held rule, no reaches")
	check(ReadableSize.factor(camera, NEAR) == 1.0, "and nothing is held after it")
	check(LabelKinds.size_name(LabelKinds.THINGS) == &"large", "the settings outlive the frame")
	LabelKinds.load_settings({})

func saved_rule() -> void:
	fresh()
	LabelKinds.set_on(LabelKinds.LETTERS, false)
	LabelKinds.set_size(LabelKinds.THINGS, &"small")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(LabelKinds.saved()))
	LabelKinds.load_settings({})
	check(LabelKinds.is_on(LabelKinds.LETTERS) and LabelKinds.size_name(LabelKinds.THINGS) == &"normal", "a file with nothing says the shipped")
	LabelKinds.load_settings(kept)
	check(not LabelKinds.is_on(LabelKinds.LETTERS) and LabelKinds.size_name(LabelKinds.THINGS) == &"small", "the settings come back from the file")
	check(LabelKinds.is_on(LabelKinds.PLACES), "an untouched kind stays on")
