# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

func stand_at(window: MapWindow, id: String) -> Array[String]:
	window.current = id
	window.active_frame = window.catalogue.layout.frame_of(id)
	window.horizon.level = window.shown_storey(id)
	window.lowest_storey = window.floor_storey(id)
	window.hillside_top = window.hillside_above(id)
	return window.window_rooms(id, window.reach_for(id) * Grid.SIZE)

func halls_of(laid: BakedMapLoad.Loaded) -> Dictionary[String, Dictionary]:
	var halls: Dictionary[String, Dictionary] = {}
	for key: Variant in laid.overlay.rooms():
		var hall := RoomCeiling.hall_of(laid.catalogue, laid.overlay, str(key))
		if not hall.is_empty():
			halls[str(hall["id"])] = hall
	return halls

func beside_hall(laid: BakedMapLoad.Loaded, members: Array) -> Array[String]:
	var found: Array[String] = []
	for member: String in members:
		for side: int in 4:
			for to: String in laid.catalogue.known_outgoing(member, Grid.SIDES[side]):
				if to not in members and to not in found and to in laid.catalogue.layout.beside(member, side) and not laid.catalogue.layout.undrawn(to):
					found.append(to)
	return found

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var layout := laid.catalogue.layout
	var window := MapWindow.new()
	window.catalogue = laid.catalogue
	window.overlay = laid.overlay
	window.buildings = BuildingIndex.new()
	window.buildings.configure(laid.catalogue)
	window.regime = ViewRegime.EYES
	var budget: int = (window.get_script() as Script).get_script_constant_map().get("HALL_HELD", 1000000)
	var halls := halls_of(laid)
	var long_halls := 0
	var cut_halls := 0
	var eyes := 0
	var cut_eyes := 0
	var most_needed := 0
	var short: Array[String] = []
	for name: String in halls:
		var members: Array = halls[name]["members"]
		var box: Rect2 = halls[name]["box"]
		if maxf(box.size.x, box.size.y) > 2.0:
			long_halls += 1
		var cut := false
		for eye: String in members:
			if layout.undrawn(eye) or layout.deathtrap(eye):
				continue
			eyes += 1
			var held := stand_at(window, eye)
			var reach: float = window.reach_for(eye)
			var near := RectIndex.near_point(layout, layout.centre_of(eye), reach, layout.frame_of(eye), layout.storey_of(eye))
			var far := 0
			var missing := 0
			for member: String in members:
				if layout.undrawn(member) or layout.deathtrap(member):
					continue
				if member not in near:
					far += 1
				if member not in held:
					missing += 1
			most_needed = maxi(most_needed, far)
			if far > 0:
				cut_eyes += 1
				cut = true
			if missing > maxi(0, far - budget):
				short.append("%s: %d of hall %s" % [eye, missing, name])
		if cut:
			cut_halls += 1
		for door: String in beside_hall(laid, members):
			var held := stand_at(window, door)
			var near := RectIndex.near_point(layout, layout.centre_of(door), float(window.reach_for(door)), layout.frame_of(door), layout.storey_of(door))
			var far := 0
			var missing := 0
			for member: String in members:
				if layout.undrawn(member) or layout.deathtrap(member):
					continue
				if member not in near:
					far += 1
				if member not in held:
					missing += 1
			eyes += 1
			if far > 0:
				cut_eyes += 1
			if missing > maxi(0, far - budget):
				short.append("%s beside: %d of hall %s" % [door, missing, name])
	print("halls: %d; longer than two cells: %d; reaching past the eye's reach: %d; eyes so placed: %d of %d; most rooms past reach: %d" % [
		halls.size(), long_halls, cut_halls, cut_eyes, eyes, most_needed])
	for line: String in short.slice(0, 20):
		print("  " + line)
	check(not halls.is_empty(), "the map has halls under one ceiling")
	check(short.is_empty(), "every room of a hall is held from every room in it, up to the budget: %d eyes miss some" % short.size())
	window.free()
	end_test(1 if failed else 0)
