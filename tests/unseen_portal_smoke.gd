# tier: fast
extends "res://tests/test_support.gd"

const HOME_WAY: String = "1:east|2:west"

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var doc := TypedRead.dict_of(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/way_sides_rows.json")))
	var seen: Dictionary = TypedRead.dict(TypedRead.dict(doc, "rows"), HOME_WAY)
	var row: Dictionary = seen.duplicate(true)
	var outer: Dictionary = TypedRead.dict(TypedRead.dict(row, "faces"), "a")
	outer["unseen"] = true
	outer["wall"] = "none"
	(TypedRead.dict(row, "leaf"))["hinge"] = "b"
	check(WayRecords.unseen(outer) and not WayObject.draws_face(row, "a") and WayObject.make(row, "a") == null,
			"an unseen face draws nothing: no leaf, frame, cover, label or collider")
	check(not WayObject.seats(row).has("a") and not WayObject.closes_wall(row, "a") and not WaySeat.waits(row, "a"),
			"an unseen face seats no leaf and closes no wall")
	check(WayObject.seats(row) == ["b"], "the face inside still seats the leaf (%s)" % [WayObject.seats(row)])
	var holder := Node3D.new()
	root.add_child(holder)
	var inner: WayObject = WayObject.make(row, "b")
	check(inner != null, "the face inside is drawn")
	holder.add_child(inner)
	for open: bool in [false, true]:
		inner.draw_state(open, true)
		check(inner.shown == WayObject.LEAF, "open=%s: the door inside stands (%s)" % [open, inner.shown])
	holder.free()
	check_model_face()
	end_test(0)

func check_model_face() -> void:
	var home := "space:a-home"
	check(owner_of({}, "", "") == "a", "a model outside owns the leaf of the face it stands on")
	check(owner_of({WaySeat.SEAT: WaySeat.LINE}, "", "") == "", "a leaf the way hangs itself is not the model's")
	check(owner_of({"unseen": true}, "", "") == "", "a model owns no leaf on an unseen face")
	check(owner_of({"unseen": true, WaySeat.SEAT: WaySeat.LINE}, "", "") == "", "nor on an unseen face whose leaf the way hangs")
	check(owner_of({}, home, "") == "a", "inside one place the model's own wall owns the leaf")
	check(owner_of({"unseen": true}, home, "") == "", "but not on its unseen face")
	check(owner_of({"unseen": true}, home, "model:" + home) == "b", "there the visible face's model wall takes it")

func owner_of(more: Dictionary, frame: String, inner_wall: String) -> String:
	var outer := {"room": "1", "dir": "east", "frame": frame, "wall": "model:space:a-home"}
	outer.merge(more)
	var inner := {"room": "2", "dir": "west", "frame": "space:a-home", "wall": inner_wall}
	return WayObject.model_face({"drawer": "model:space:a-home", "faces": {"a": outer, "b": inner}, "leaf": {"hinge": "a"}})
