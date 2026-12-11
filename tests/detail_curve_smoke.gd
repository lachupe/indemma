# tier: fast
extends "res://tests/test_support.gd"

const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")

var failed: bool = false

func run() -> void:
	var eye_own: float = DrawReach.eye()
	var flat_own: float = DrawReach.flat_depth()
	check_table()
	check_screen_size()
	check_orthographic()
	check_trees()
	check_counts()
	DrawReach.follow(self, eye_own, false, flat_own)
	print("detail_curve_smoke: %s (%d checks)" % ["FAIL" if failed else "ok", checks_run])
	end_test(1 if failed else 0)

func words() -> Array[String]:
	var all: Array[String] = []
	for name: String in ["minimum", "laptop", "balanced", "full"]:
		all.append(str(GraphicsSettings.PRESETS[name]["props"]))
	return all

func check_table() -> void:
	var order: Array[String] = words()
	for i: int in range(order.size() - 1):
		var weak: String = order[i]
		var strong: String = order[i + 1]
		check(DrawReach.reach_of(0.3, weak) <= DrawReach.reach_of(0.3, strong), "%s draws a piece no farther than %s" % [weak, strong])
		check(DrawReach.hold(weak) <= DrawReach.hold(strong), "%s keeps no more round the body than %s" % [weak, strong])
		check(DrawReach.tree_pixels(weak) >= DrawReach.tree_pixels(strong), "%s takes the simple tree no later than %s" % [weak, strong])
	check(is_equal_approx(DrawReach.hold(order[-1]), 1.0), "full keeps its look: a piece's reach is from the body")
	check(DrawReach.hold(order[0]) < 1.0 and DrawReach.hold(order[1]) < 1.0, "minimum and laptop thin pieces out as the view zooms out")

func check_screen_size() -> void:
	DrawReach.follow(self, 20.0)
	for word: String in words():
		var piece := MeshInstance3D.new()
		var band := MeshInstance3D.new()
		root.add_child(piece)
		root.add_child(band)
		DrawReach.small(piece, 0.3, word)
		DrawReach.ring(band, 10.0, word)
		var reach: float = DrawReach.reach_of(0.3, word)
		var share: float = DrawReach.hold(word)
		var ends: Array[float] = []
		for distance: float in [20.0, 60.0, 200.0]:
			DrawReach.follow(self, distance)
			ends.append(piece.visibility_range_end)
			check(is_equal_approx(piece.visibility_range_end, reach + share * distance),
				"%s at %.0f: a small piece ends at its screen-size reach plus %.2f of the eye (%.1f)" % [word, distance, share, piece.visibility_range_end])
			check(is_equal_approx(band.visibility_range_end, DrawReach.far_reach(word) + 10.0 + distance),
				"%s at %.0f: a band layer keeps its reach from the body" % [word, distance])
			var past: float = piece.visibility_range_end + 1.0
			check(share > 0.0 or 0.3 * DrawReach.FOCAL / past < DrawReach.PIXELS[word],
				"%s at %.0f: past its end a piece stands under the row's pixels" % [word, distance])
		var thinned: float = (ends[2] - 200.0) - (ends[0] - 20.0)
		check(share >= 1.0 or thinned < 0.0, "%s: zooming out draws a small piece less far round the body (%.1f)" % [word, thinned])
		piece.free()
		band.free()

func check_orthographic() -> void:
	for word: String in words():
		var piece := MeshInstance3D.new()
		root.add_child(piece)
		DrawReach.small(piece, 0.3, word)
		var reach: float = DrawReach.reach_of(0.3, word)
		var share: float = DrawReach.hold(word)
		for seen: float in [10.0, 200.0]:
			var depth: float = DrawReach.flat_depth_of(seen)
			DrawReach.follow(self, 50.0, false, depth)
			var pixels: float = 0.3 * DrawReach.SCREEN / seen
			var shown: bool = not is_equal_approx(piece.visibility_range_end, DrawReach.HIDDEN_END)
			check(shown == (reach >= (1.0 - share) * depth), "%s, flat camera of %.0f: shown %s" % [word, seen, shown])
			check(share > 0.0 or shown == (pixels >= DrawReach.PIXELS[word]),
				"%s, flat camera of %.0f: a piece %.1f px tall is shown only from the row's pixels" % [word, seen, pixels])
		DrawReach.follow(self, 50.0)
		check(is_equal_approx(piece.visibility_range_end, reach + share * 50.0), "%s: back in perspective the piece's end is its reach again" % word)
		piece.free()

func check_trees() -> void:
	for word: String in words():
		var threshold: float = DrawReach.lod_pixels(word)
		var key: float = DrawReach.far_tree_error(word)
		var switch_at: float = DrawReach.tree_pixels(word)
		check(key * (switch_at * 0.9) < threshold and key * (switch_at * 1.1) > threshold,
			"%s: the simple tree takes over under %.0f px tall" % [word, switch_at])

func check_counts() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var order: Array[String] = words()
	for kind: int in [DistanceDial.TREE, DistanceDial.UNDERGROWTH, DistanceDial.STONE]:
		for i: int in range(order.size() - 1):
			check(PiecePlacer.wanted(dial, kind, 40, order[i]) <= PiecePlacer.wanted(dial, kind, 40, order[i + 1]),
				"%s adds no more extra %s than %s" % [order[i], DistanceDial.NAMES[kind], order[i + 1]])
		for word: String in order:
			check(PiecePlacer.wanted(dial, kind, 40, word) <= PiecePlacer.wanted(dial, kind, 40, DistanceDial.RICHEST),
				"%s shows a prefix of the richest list of extra %s" % [word, DistanceDial.NAMES[kind]])
	check(PiecePlacer.wanted(dial, DistanceDial.TREE, 40, order[1]) == 0 and DistanceDial.filler_extra(dial, order[1]) == 0,
		"the laptop preset adds no tree as the view zooms out")
	for i: int in range(order.size() - 1):
		var weak: int = DistanceDial.filler_extra(dial, order[i])
		var strong: int = DistanceDial.filler_extra(dial, order[i + 1])
		check(strong < 0 or (weak >= 0 and weak <= strong), "%s caps the band's extra trees no higher than %s" % [order[i], order[i + 1]])
		var low: Dictionary = CoverClutterScript.budgets(dial, order[i])
		var high: Dictionary = CoverClutterScript.budgets(dial, order[i + 1])
		for key: String in ["clump", "model", "grass"]:
			check(int(low[key]) <= int(high[key]), "%s lays no more ground cover %s than %s" % [order[i], key, order[i + 1]])
