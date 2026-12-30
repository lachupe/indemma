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
	var none: Array[String] = []
	var part: Array[String] = []
	var halls: Dictionary = {}
	var total := 0
	for id: String in laid.catalogue.room_table.ids():
		var hall: Dictionary = Ceiling.hall_of(laid.catalogue, laid.overlay, id)
		if hall.is_empty():
			continue
		total += 1
		var box: Rect2 = hall["box"]
		var rect: Rect2 = laid.catalogue.layout.rect_of(id)
		var across: int = 0 if int(hall["axis"]) == 1 else 1
		var share: float = maxf(0.0, minf(rect.end[across], box.end[across]) - maxf(rect.position[across], box.position[across])) / rect.size[across]
		if share < 0.999:
			var said := "%s %s %s share %.2f room %.2f box %.2f" % [id, laid.catalogue.room_table.name_of(id), hall["id"], share, rect.size[across], box.size[across]]
			if share < 0.001:
				none.append(said)
			else:
				part.append(said)
			halls[hall["id"]] = true
	for id: String in laid.catalogue.room_table.ids():
		var outline: Dictionary = Ceiling.outline_of(laid.catalogue, laid.overlay, id)
		print("PROBE shape %s %s hall %s axis %s edge %.2f rise %.2f lift %.2f box %s" % [id, outline["kind"], outline["hall_id"], outline.get("axis"),
			float(outline["edge"]), float(outline["rise"]), float(outline["lift"]), outline["hall"]])
	print("PROBE rooms in halls %d, outside %d, partly %d, halls %d" % [total, none.size(), part.size(), halls.size()])
	for line: String in none:
		print("PROBE outside ", line)
	for line: String in part:
		print("PROBE partly ", line)
	check(none.is_empty(), "every room of a shared vault stands under it")
	end_test()
