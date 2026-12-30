# tier: fast
extends "res://tests/test_support.gd"

const REACH: float = 96.0

var failed: bool = false
var random := RandomNumberGenerator.new()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	random.seed = 206
	a_growing_list_answers_like_a_fresh_one()
	a_room_added_leaves_the_others_as_they_lie()
	a_room_listed_before_it_stands_is_found_once_it_does()
	print("surface_index_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func room_at(place: Vector3, turn: float = 0.0) -> MapRoomView:
	var room := MapRoomView.new()
	room.transform = Transform3D(Basis(Vector3.UP, turn), place)
	return room

func some_point() -> Vector3:
	return Vector3(random.randf_range(-REACH, REACH), random.randi_range(0, 2) * Grid.LEVEL_HEIGHT, random.randf_range(-REACH, REACH))

func a_growing_list_answers_like_a_fresh_one() -> void:
	var growing := ShapedRooms.new()
	var standing: Array[MapRoomView] = []
	var answered: int = 0
	var differing: int = 0
	for step: int in 240:
		var room := room_at(some_point(), random.randf_range(0.0, TAU))
		root.add_child(room)
		growing.add(room)
		standing.append(room)
		if step % 3 == 2:
			var gone: MapRoomView = standing.pop_at(random.randi_range(0, standing.size() - 1))
			gone.free()
		var fresh := ShapedRooms.new()
		for one: MapRoomView in standing:
			fresh.rooms.append(weakref(one))
		for look: int in 12:
			var point := some_point()
			var found: Dictionary = growing.surface_room(point)
			var wanted: Dictionary = fresh.surface_room(point)
			answered += 1 if wanted.has("room") else 0
			if found != wanted or growing.shaped_top_on(point) != fresh.shaped_top_on(point) and not is_nan(fresh.shaped_top(point)):
				differing += 1
	check(answered > 200, "the points looked at stand on rooms: %d" % answered)
	check_eq(differing, 0, "a list that grew room by room answers like one listed anew")
	check(growing.rooms.size() < 200, "freed rooms are let go of as the list grows: %d entries for %d rooms" % [growing.rooms.size(), standing.size()])
	for room: MapRoomView in standing:
		room.free()

func a_room_added_leaves_the_others_as_they_lie() -> void:
	var index := SurfaceIndex.new()
	var entries: Array[WeakRef] = []
	var first := room_at(Vector3.ZERO)
	var second := room_at(Vector3(320.0, 0.0, 0.0))
	root.add_child(first)
	root.add_child(second)
	index.add(entries, first)
	var lying: Array = index.at(entries, Vector3.ZERO)
	index.add(entries, second)
	check(is_same(index.at(entries, Vector3.ZERO), lying), "a room added far away does not list the others again")
	check_eq(index.at(entries, Vector3(320.0, 0.0, 0.0)).size(), 1, "the room added is found at its place")
	var shaped := ShapedRooms.new()
	var before: int = shaped.version()
	shaped.add(first)
	check(shaped.version() > before, "a room added is told to who stands on the ground")
	first.free()
	second.free()

func a_room_listed_before_it_stands_is_found_once_it_does() -> void:
	var shaped := ShapedRooms.new()
	var room := room_at(Vector3(40.0, 0.0, 0.0))
	shaped.add(room)
	check(shaped.surface_room(Vector3(40.0, 0.0, 0.0)).is_empty(), "a room out of the tree holds nobody")
	root.add_child(room)
	check(shaped.surface_room(Vector3(40.0, 0.0, 0.0)).get("room") == room, "it does once it stands in the tree")
	room.free()
