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
	for id: String in laid.catalogue.room_table.ids():
		var outline: Dictionary = Ceiling.outline_of(laid.catalogue, laid.overlay, id)
		print("PROBE shape %s %s hall %s axis %s edge %.2f rise %.2f lift %.2f box %s" % [id, outline["kind"], outline["hall_id"], outline.get("axis"),
			float(outline["edge"]), float(outline["rise"]), float(outline["lift"]), outline["hall"]])
	check(joined > 0, "the map has rooms joined to a hall")
	check(reaching.is_empty(), "no joined room's ceiling reaches the floor of a room over it: %s" % ", ".join(reaching))
	end_test()
