# tier: fast
extends "res://tests/test_support.gd"

# What keeps a readable size far off on the distance dial (FEAT.299: DistanceDial.held(), ReadableSize, EntityView.hold(),
# LabelKinds.declutter()), synthetic, no map: the rules, for any numbers in data/render/distance_dial.json.
#   - Near is true size: at t = 0 every CRITICAL thing is drawn at exactly 1, whatever its size on screen.
#   - The floor: past the ramp a figure-sized thing is at least hold.pixels tall on screen (unless held at hold.most); never
#     drawn smaller than it is; the factor never falls as t rises, nor rises as the thing gets bigger on screen.
#   - ReadableSize.pixels_tall() is the height the camera draws (against unproject_position()).
#   - A figure zoomed out is drawn larger, its own size (scale, figure_height()) unchanged, its rings with it, its plate
#     keeping its pixels; in the play view on the figure's spot, and where the held sizes are off, it is its true size.
#   - Words: two kept never overlap, of two overlapping the more important (or, of one kind, the nearer) stays; a covered word
#     eases out and comes back once clear.
#
#   ./run.sh --headless --script tests/readable_size_smoke.gd

var failed: bool = false
var camera: Camera3D

func run() -> void:
	camera = Camera3D.new()
	root.add_child(camera)
	camera.current = true
	held_rule()
	pixels_rule()
	figure_rule()
	boxes_rule()
	await crowding_rule()
	stack_rule()
	LabelKinds.frame({}, 0.25, Vector3.ZERO, false)
	print("Readable size smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func held_rule() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var floor_px: float = DistanceDial.hold_pixels(dial)
	var hold: Dictionary = dial.get("hold", {})
	check(floor_px > 0.0, "the data file names a floor in pixels: %.1f" % floor_px)
	var ramp: float = float(hold.get("ramp", 0.15))
	var most: float = float(hold.get("most", 12.0))
	var bad: Array[String] = []
	for pixels: float in [0.5, 2.0, 5.0, 12.0, floor_px * 0.9, floor_px, floor_px * 2.0, 200.0]:
		if DistanceDial.held(dial, 0.0, pixels) != 1.0:
			bad.append("t 0, %.1f px: %.3f" % [pixels, DistanceDial.held(dial, 0.0, pixels)])
		var before: float = 1.0
		for step: int in range(0, 21):
			var t: float = step / 20.0
			var factor: float = DistanceDial.held(dial, t, pixels)
			if factor < 1.0:
				bad.append("smaller than true: t %.2f %.1f px %.3f" % [t, pixels, factor])
			if factor < before - 0.0001:
				bad.append("falls as t rises: t %.2f %.1f px" % [t, pixels])
			before = factor
			if t >= ramp and pixels * factor < floor_px - 0.001 and factor < most - 0.001:
				bad.append("under the floor past the ramp: t %.2f %.1f px x %.3f" % [t, pixels, factor])
			if DistanceDial.held(dial, t, pixels * 1.5) > factor + 0.0001:
				bad.append("bigger on screen, held more: t %.2f %.1f px" % [t, pixels])
	check(bad.is_empty(), "held(): true size at t 0, the floor past the ramp, monotone, never under 1: %s" % str(bad.slice(0, 4)))
	check(DistanceDial.held(DistanceDial.with("on", false), 1.0, 1.0) == 1.0, "the dial off holds nothing")

func pixels_rule() -> void:
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(0.0, 0.85, 30.0)
	camera.look_at(Vector3(0.0, 0.85, 0.0))
	var top: Vector2 = camera.unproject_position(Vector3(0.0, 1.7, 0.0))
	var foot: Vector2 = camera.unproject_position(Vector3.ZERO)
	var drawn: float = foot.y - top.y
	var said: float = ReadableSize.pixels_tall(camera, Vector3(0.0, 0.85, 0.0), 1.7)
	check(absf(drawn - said) < 0.03 * drawn, "pixels_tall() is what the camera draws: %.2f against %.2f" % [said, drawn])
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 40.0
	drawn = camera.unproject_position(Vector3.ZERO).y - camera.unproject_position(Vector3(0.0, 1.7, 0.0)).y
	said = ReadableSize.pixels_tall(camera, Vector3(0.0, 0.85, 0.0), 1.7)
	check(absf(drawn - said) < 0.03 * drawn, "and in an orthographic view: %.2f against %.2f" % [said, drawn])
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE

## The camera looking at `at` from `distance` away, the dial's frame on the figure at `focus` with the zoom of a camera of `size`.
func view(at: Vector3, distance: float, focus: Vector3, size: float, holding: bool = true) -> void:
	camera.position = at + Vector3(0.0, distance * 0.5, distance)
	camera.look_at(at)
	var dial: Dictionary = DistanceDial.numbers()
	LabelKinds.frame(DialFollow.label_reaches(dial, size), DistanceDial.label_fade(dial), focus, true)
	LabelKinds.dial_frame(DialFollow.held_rule(dial, focus, DistanceDial.zoom_of(dial, size, false)) if holding else Callable())

func figure_rule() -> void:
	var figure := EntityView.new()
	root.add_child(figure)
	figure.configure(Color(0.6, 0.5, 0.4), "Orc", "orc")
	figure.global_position = Vector3(5.0, 0.0, 5.0)
	var ring: Node3D = null
	for child: Node in figure.get_children():
		if child is MeshInstance3D and child != figure.plate:
			ring = child
	var ring_size: float = ring.scale.x if ring != null else 1.0
	# The play view, the figure at the dial's own point: true size.
	view(figure.global_position, 25.0, figure.global_position, 21.0)
	figure.sizing.to(ReadableSize.factor(camera, figure.global_position))
	check(figure.sizing.held == 1.0 and (ring == null or ring.scale.x == ring_size), "near, in the play view, the figure is its true size: %.3f" % figure.sizing.held)
	figure.plate.frame(0.1)
	var plate_near: float = figure.plate.global_transform.basis.get_scale().x
	# Zoomed far out: drawn larger, at the floor; its own size kept.
	view(figure.global_position, 400.0, figure.global_position, 300.0)
	var factor: float = ReadableSize.factor(camera, figure.global_position)
	figure.sizing.to(factor)
	var tall: float = ReadableSize.pixels_tall(camera, figure.global_position + Vector3.UP * 0.85, EntityView.HEIGHT) * figure.sizing.held
	var dial: Dictionary = DistanceDial.numbers()
	check(figure.sizing.held > 1.0 and (tall >= DistanceDial.hold_pixels(dial) - 0.5 or figure.sizing.held >= float(dial["hold"]["most"]) - 0.01),
		"zoomed out the figure is drawn larger, at least the floor: x%.2f, %.1f px" % [figure.sizing.held, tall])
	check(figure.scale == Vector3.ONE and is_equal_approx(figure.figure_height(), EntityView.HEIGHT), "its own size stays: %s" % str(figure.scale))
	check(ring == null or is_equal_approx(ring.scale.x, ring_size * figure.sizing.held), "the ring at its feet follows the drawn size")
	figure.marks.set_targeted(true)
	figure.sizing.to(factor)
	check(is_equal_approx(figure.marks.target_ring.scale.x, figure.sizing.held), "a selection ring made while held is drawn at the factor: %.2f" % figure.marks.target_ring.scale.x)
	figure.plate.position.y = EntityView.HEIGHT + 0.32
	figure.sizing.to(factor)
	check(is_equal_approx(figure.plate.position.y, (EntityView.HEIGHT + 0.32) * figure.sizing.held), "a plate placed afresh stands over the drawn head: %.2f" % figure.plate.position.y)
	var foot_y: float = figure.model.position.y if figure.model != null else 0.0
	for frame_index: int in 5:
		if figure.model != null:
			figure.model.position.x = 0.01 * frame_index
		figure.sizing.to(factor)
	check(figure.model == null or is_equal_approx(figure.model.position.y, foot_y), "held frame after frame, the body stays where it stood: %.3f" % foot_y)
	figure.plate.frame(0.1)
	var plate_far: float = figure.plate.global_transform.basis.get_scale().x
	var want: float = figure.plate.correction(camera, figure.plate.global_position)
	check(is_equal_approx(plate_far, want), "the plate keeps its pixels, held or not: %.3f against %.3f (near %.3f)" % [plate_far, want, plate_near])
	# Off (the eyes, a room off the dial): true size at any zoom.
	view(figure.global_position, 400.0, figure.global_position, 300.0, false)
	figure.sizing.to(ReadableSize.factor(camera, figure.global_position))
	check(figure.sizing.held == 1.0 and (ring == null or is_equal_approx(ring.scale.x, ring_size)), "where the held sizes are off, true size again: %.3f" % figure.sizing.held)
	figure.queue_free()

func boxes_rule() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 299
	var bad: Array[String] = []
	for round_index: int in range(60):
		var boxes: Array[Rect2] = []
		var ranks: Array[Vector2] = []
		for index: int in range(random.randi_range(2, 14)):
			boxes.append(Rect2(random.randf_range(0.0, 300.0), random.randf_range(0.0, 200.0), random.randf_range(20.0, 90.0), random.randf_range(LabelKinds.LEAST_PIXELS, 30.0)))
			ranks.append(Vector2(random.randi_range(0, LabelKinds.IMPORTANCE.size() - 1), random.randf_range(0.0, 80.0)))
		var kept: PackedInt32Array = LabelKinds.kept(boxes, ranks)
		for a: int in kept:
			for b: int in kept:
				if a < b and boxes[a].intersects(boxes[b]):
					bad.append("round %d: %d and %d overlap" % [round_index, a, b])
		# Every word left out is covered by one kept that ranks before it.
		for index: int in range(boxes.size()):
			if index in kept:
				continue
			var covered: bool = false
			for other: int in kept:
				var before: bool = ranks[other].x < ranks[index].x or (ranks[other].x == ranks[index].x and ranks[other].y <= ranks[index].y)
				if before and not PlaceLabels.box_free([boxes[other]], boxes[index]):
					covered = true
			if not covered:
				bad.append("round %d: %d left out, covered by none before it" % [round_index, index])
	check(bad.is_empty(), "kept words never overlap and a word gives way only to a more important one: %s" % str(bad.slice(0, 4)))
	var pair: Array[Rect2] = [Rect2(0, 0, 50, 10), Rect2(10, 2, 50, 10)]
	var names_first: PackedInt32Array = LabelKinds.kept(pair, [LabelKinds.rank_of(LabelKinds.EXITS, Vector3.ZERO, Vector3.ZERO),
		LabelKinds.rank_of(LabelKinds.FIGURES, Vector3(9, 0, 0), Vector3.ZERO)])
	check(names_first == PackedInt32Array([1]), "a figure's name stays over an exit's word: %s" % str(names_first))
	var nearer: PackedInt32Array = LabelKinds.kept(pair, [LabelKinds.rank_of(LabelKinds.FIGURES, Vector3(9, 0, 0), Vector3.ZERO),
		LabelKinds.rank_of(LabelKinds.FIGURES, Vector3(2, 0, 0), Vector3.ZERO)])
	check(nearer == PackedInt32Array([1]), "of two names the one nearer the figure stays: %s" % str(nearer))
	var speck: PackedInt32Array = LabelKinds.kept([Rect2(0, 0, 50, 10), Rect2(10, 2, 1, 1)] as Array[Rect2], [LabelKinds.rank_of(LabelKinds.PLACES,
		Vector3.ZERO, Vector3.ZERO), LabelKinds.rank_of(LabelKinds.LETTERS, Vector3.ZERO, Vector3.ZERO)])
	check(speck == PackedInt32Array([0]), "a word too small to read takes no room: %s" % str(speck))

func crowding_rule() -> void:
	view(Vector3.ZERO, 30.0, Vector3.ZERO, 36.0)
	var name_plate := Nameplate.new()
	root.add_child(name_plate)
	name_plate.set_title("Orc")
	var exit_word: SteadyLabel = SteadyLabel.make("north", Vector3.ZERO, Color.WHITE, 15.0)
	root.add_child(exit_word)
	name_plate.global_position = Vector3(0.0, 1.0, 0.0)
	exit_word.global_position = Vector3(0.0, 1.0, 0.0)
	for frame_index: int in range(20):
		name_plate.frame(0.05)
		exit_word.steady()
		LabelKinds.declutter(camera, 0.05)
	check(name_plate.word_box(camera).has_area() and exit_word.word_box(camera).has_area(), "both words give a box on screen")
	check(LabelKinds.room(name_plate) == 1.0 and LabelKinds.room(exit_word) == 0.0 and name_plate.visible and exit_word.scale.x < 0.001,
		"the exit's word under a figure's name gives way: %.2f, %.2f" % [LabelKinds.room(name_plate), LabelKinds.room(exit_word)])
	exit_word.global_position = Vector3(12.0, 1.0, 0.0)
	for frame_index: int in range(20):
		name_plate.frame(0.05)
		exit_word.steady()
		LabelKinds.declutter(camera, 0.05)
	check(LabelKinds.room(exit_word) == 1.0 and exit_word.scale.x > 0.001, "clear of it, it comes back: %.2f" % LabelKinds.room(exit_word))
	# FIX.347: the high view crowds too (the inn's names printed over each other there); two names on one spot stack, the
	# nearer one in place, the other a line higher, and neither hides.
	LabelKinds.frame({}, 0.25, Vector3.ZERO, false)
	exit_word.global_position = Vector3(0.0, 1.0, 0.0)
	var other_plate := Nameplate.new()
	root.add_child(other_plate)
	other_plate.set_title("Docile horse")
	other_plate.global_position = Vector3(0.3, 1.0, 0.0)
	for frame_index: int in range(30):
		name_plate.frame(0.05)
		other_plate.frame(0.05)
		exit_word.steady()
		LabelKinds.declutter(camera, 0.05)
	check(LabelKinds.room(exit_word) == 0.0, "outside third person an exit's word under a name gives way too")
	var near_box: Rect2 = LabelKinds.screen_box(camera, name_plate.label)
	var far_box: Rect2 = LabelKinds.screen_box(camera, other_plate.label)
	check(LabelKinds.room(other_plate) == 1.0 and LabelKinds.lift(name_plate) == 0.0 and LabelKinds.lift(other_plate) > 0.0,
		"of two names on one spot the nearer keeps its place, the other stacks: lifts %.1f, %.1f" % [LabelKinds.lift(name_plate), LabelKinds.lift(other_plate)])
	check(near_box.has_area() and far_box.has_area() and not near_box.intersects(far_box) and far_box.end.y <= near_box.position.y + 0.5,
		"drawn, the stacked name stands above the other and they do not meet: %s, %s" % [near_box, far_box])
	check(other_plate.word_box(camera).intersects(near_box), "its box for the crowding is its own place, not the lifted one")
	var arrow: SteadyLabel = MapRoomView.way_arrow("down") as SteadyLabel
	root.add_child(arrow)
	arrow.global_position = Vector3(12.0, 1.0, 0.0)
	var hatch := Node3D.new()
	root.add_child(hatch)
	var door_name: SteadyLabel = RoomExits.door_name_label("trapdoor", Vector3.ZERO, Color.WHITE, hatch, arrow)
	door_name.global_position = arrow.global_position
	for frame_index: int in range(30):
		arrow.steady()
		door_name.steady()
		LabelKinds.declutter(camera, 0.05)
	var arrow_box: Rect2 = LabelKinds.screen_box(camera, arrow)
	var named_box: Rect2 = LabelKinds.screen_box(camera, door_name)
	check(arrow.no_depth_test and LabelKinds.room(arrow) == 1.0 and LabelKinds.room(door_name) == 1.0
		and named_box.end.y <= arrow_box.position.y + 0.5,
		"a way's arrow and its door's name both stay, the name above, the arrow over the lid: %s, %s" % [arrow_box, named_box])
	arrow.queue_free()
	hatch.queue_free()
	other_plate.queue_free()
	name_plate.queue_free()
	exit_word.queue_free()
	await process_frame
	LabelKinds.declutter(null, 0.0)

## FIX.347: the layout's rules for any boxes: a fixed word (the heap's row) is always kept; a liftable word stacks at most
## LIFT_STEPS lines up and never onto a kept one; one with no clear place gives way.
func stack_rule() -> void:
	var row := Rect2(0, 0, 120, 30)
	var name_box := Rect2(10, 10, 60, 12)
	var fixed_rank := Vector2(-1.0, 50.0)
	var name_rank: Vector2 = LabelKinds.rank_of(LabelKinds.FIGURES, Vector3.ZERO, Vector3.ZERO)
	var laid: Dictionary = LabelKinds.laid([row, name_box] as Array[Rect2], [fixed_rank, name_rank], [false, true] as Array[bool])
	check(laid.has(0) and laid.has(1) and float(laid[1]) > 0.0 and not row.intersects(Rect2(name_box.position - Vector2(0, float(laid[1])), name_box.size)),
		"a name over the heap's row stacks clear of it, the row stays: %s" % str(laid))
	var still: Dictionary = LabelKinds.laid([row, name_box] as Array[Rect2], [fixed_rank, name_rank], [false, false] as Array[bool])
	check(still.has(0) and not still.has(1), "a word that cannot stack gives way to the row: %s" % str(still))
	var crowd: Array[Rect2] = []
	var ranks: Array[Vector2] = []
	var lifts: Array[bool] = []
	for index: int in range(8):
		crowd.append(Rect2(0, 100, 60, 12))
		ranks.append(LabelKinds.rank_of(LabelKinds.FIGURES, Vector3(index, 0, 0), Vector3.ZERO))
		lifts.append(true)
	var stacked: Dictionary = LabelKinds.laid(crowd, ranks, lifts)
	check(stacked.size() == LabelKinds.LIFT_STEPS + 1, "eight names on one spot: %d drawn, stacked, the rest give way" % stacked.size())
	var placed: Array[Rect2] = []
	for index: int in stacked:
		placed.append(Rect2(crowd[index].position - Vector2(0, float(stacked[index])), crowd[index].size))
	var meet: bool = false
	for a: int in range(placed.size()):
		for b: int in range(a + 1, placed.size()):
			meet = meet or placed[a].intersects(placed[b])
	check(not meet, "the stacked names never meet")
