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
	var near: PackedStringArray = ["1"]
	for hop: int in 2:
		for id: String in near.duplicate():
			for side: int in 4:
				var other: String = Ceiling.beside_one(laid.catalogue, id, side)
				if not other.is_empty() and not other in near:
					near.append(other)
	for id: String in near:
		var o: Dictionary = Ceiling.outline_of(laid.catalogue, laid.overlay, id)
		var beside: Array = []
		for side: int in 4:
			beside.append(Ceiling.beside_one(laid.catalogue, id, side))
		print("PROBE %s %s hall %s axis %s edge %.2f rise %.2f sides %s tops %s across %s beside %s beams %s kit %s floor %.2f scale %.2f up %s rect %s" % [id, o["kind"], o["hall_id"], o.get("axis"), o["edge"], o["rise"], o["sides"], o["tops"], o["across"], beside, o["beams"], Ceiling.kit_roofed(laid.catalogue, id), Ceiling.floor_of(laid.catalogue, id), MapLayout.room_scale(laid.catalogue.layout, id), laid.catalogue.field(id, "terrain", ""), laid.catalogue.layout.rect_of(id)])
	check(joined > 0, "the map has rooms joined to a hall")
	check(reaching.is_empty(), "no joined room's ceiling reaches the floor of a room over it: %s" % ", ".join(reaching))
	end_test()
