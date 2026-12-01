# tier: fast
extends "res://tests/test_support.gd"

# FEAT.137 P5: the far map's place names (PlaceLabelView) on a fake camera and a made-up candidate list:
#   - labels exist only for the chosen candidates (none past a tier's farthest share, none for an undiscovered entry, none while the
#     share is INF);
#   - they are the names PlaceLabels.choose() gives for the same candidates, tier, boxes and projection (the minimap's chooser);
#   - the nodes are reused: a second choice makes no new label;
#   - a place the world draws nowhere ('world' false) gets no label.
#
#   ./run.sh --headless --script tests/place_label_view_smoke.gd

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func cand(id: String, text: String, tier: int, x: float, room: String) -> Dictionary:
	return {"id": id, "text": text, "tier": tier, "rank": 1, "kind": "", "cell": Vector2(x, 0.0), "stand": Vector2.INF, "level": 0,
		"rooms": PackedStringArray([room]), "space": &""}

func run() -> void:
	var port := SubViewport.new()
	port.size = Vector2i(1000, 1000)
	root.add_child(port)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 200.0
	port.add_child(camera)
	camera.position = Vector3(45.0, 100.0, 0.0)
	camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var view := PlaceLabelView.new()
	port.add_child(view)
	var cands: Array[Dictionary] = [cand("a", "Alpha", 1, 0.0, "1"), cand("b", "Beta", 2, 30.0, "2"), cand("c", "Gamma", 3, 60.0, "3"),
		cand("d", "Delta", 1, 90.0, "4")]
	view.set_places(cands)
	var seen: Callable = func(room: String) -> bool: return room != "4"
	var spaces: Callable = func(_id: StringName) -> bool: return true
	var place_of: Callable = func(c: Dictionary) -> Vector3: return Vector3((c["cell"] as Vector2).x, 0.0, -(c["cell"] as Vector2).y)
	await process_frame
	view.frame(1.0, camera, seen, spaces, place_of)
	check(view.shown_texts() == ["Alpha"] and view.shown_count() == 1,
		"at the whole map only tier 1 is written, and not the undiscovered Delta: %s" % str(view.shown_texts()))
	view.frame(0.7, camera, seen, spaces, place_of, 1)
	check(view.shown_texts() == ["Alpha", "Beta"] and view.shown_count() == 2, "nearer in, tier 2 as well: %s" % str(view.shown_texts()))
	var count: int = view.get_child_count()
	view.frame(0.2, camera, seen, spaces, place_of, 2)
	check(view.shown_texts() == ["Alpha", "Beta", "Gamma"] and view.shown_count() == 3, "nearer still, tier 3: %s" % str(view.shown_texts()))
	check(view.get_child_count() >= count, "the labels are kept")
	view.frame(1.0, camera, seen, spaces, place_of, 3)
	check(view.shown_count() == 1 and view.get_child_count() == 3, "back out, the extra labels are hidden, not freed")
	var all: Callable = func(_room: String) -> bool: return true
	view.frame(1.0, camera, all, spaces, place_of, 4)
	check(view.shown_texts() == ["Alpha", "Delta"], "once a room of Delta is discovered it is written: %s" % str(view.shown_texts()))
	view.frame(INF, camera, all, spaces, place_of, 5)
	check(view.shown_count() == 0 and view.shown_texts().is_empty(), "looking out of the eyes (share INF) there are none")
	# The same names as the chooser gives the minimap for the same inputs.
	view.frame(0.2, camera, seen, spaces, place_of, 6)
	var project: Callable = func(c: Dictionary) -> Vector2:
		return camera.unproject_position(place_of.call(c))
	var measure: Callable = func(text: String, style: StringName) -> Vector2:
		var pixels: float = PlaceLabelView.pixels_of(style)
		return Vector2(text.length() * pixels * PlaceLabelView.CHARACTER_WIDTH, pixels * 1.2)
	var chosen: Array[Dictionary] = PlaceLabels.choose(cands, 0, PlaceLabels.visible_tiers(&"far", 0.2), seen, spaces, project, Rect2(0, 0, 1000, 1000),
		measure, [])
	var names: Array[String] = []
	for each: Dictionary in chosen:
		names.append(each["text"])
	check(names == view.shown_texts(), "the names are PlaceLabels.choose()'s: %s / %s" % [names, view.shown_texts()])
	# A place the world draws nowhere (an anchor in a frame with no icon in the world) is not written on the far map.
	var parked: Dictionary = cand("e", "Parked", 1, 20.0, "5")
	parked["world"] = false
	view.set_places([cand("a", "Alpha", 1, 0.0, "1"), parked])
	view.frame(1.0, camera, func(_room: String) -> bool: return true, spaces, place_of, 7)
	check(view.shown_texts() == ["Alpha"], "a place the world does not draw has no far label: %s" % str(view.shown_texts()))
	end_test(1 if failed else 0)
