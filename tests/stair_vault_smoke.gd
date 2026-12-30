# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var laid: BakedMapLoad.Loaded = open_baked_map(map_path)
	if not laid.error.is_empty():
		end_test(1)
		return
	var reaching: PackedStringArray = []
	var joined := 0
	for id: String in laid.catalogue.room_table.ids():
		var hall: Dictionary = Ceiling.hall_of(laid.catalogue, laid.overlay, id)
		if hall.is_empty() or laid.overlay.rooms().get(id, {}).get("ceiling_hall") is String:
			continue
		joined += 1
		if Ceiling.reaches_floor_over(laid.catalogue, laid.overlay, id):
			reaching.append(id)
	var index := BuildingIndex.new()
	index.configure(laid.catalogue)
	for id: String in ["1", "0", "5", "2"]:
		var view := MapRoomView.new()
		view.build_map_room(laid.catalogue, laid.overlay, id, index)
		var plan := Ceiling.plan_for(view, laid.catalogue, laid.overlay)
		print("PROBE %s up %s anchors %s" % [id, view.vertical_exits, view.anchors.get("exit:up", {})])
		for key: String in ["kind", "edge", "rise", "axis", "turn", "sides", "room_sides", "through", "tops", "skirts", "run_skirts", "seam_skirts", "hole", "room_hole", "hall_id", "painted", "dwarven", "lift", "look", "picture", "open_side"]:
			print("PROBE %s %s %s" % [id, key, plan.get(key)])
		view.free()
	check(joined > 0, "the map has rooms joined to a hall")
	check(reaching.is_empty(), "no joined room's ceiling reaches the floor of a room over it: %s" % ", ".join(reaching))
	end_test()
