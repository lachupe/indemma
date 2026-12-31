extends "res://tests/test_support.gd"

const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var laid: BakedMapLoad.Loaded = open_baked_map(real_map_path())
	if not laid.error.is_empty():
		print(laid.error)
		end_test(1)
		return
	var lines: PackedStringArray = []
	for id: String in laid.catalogue.room_table.ids():
		var hall: Dictionary = Ceiling.hall_of(laid.catalogue, laid.overlay, id)
		var outline: Dictionary = Ceiling.outline_of(laid.catalogue, laid.overlay, id)
		var up: int = Ceiling.nearest_over(laid.catalogue.layout, id)
		var high: float = Ceiling.lid_of(outline) * MapLayout.room_scale(laid.catalogue.layout, id)
		var through: bool = up > 0 and not str(outline.get("kind", "")).is_empty() and high > Ceiling.cap_under(up) + 0.001
		lines.append("%s|%s|%.2f|%.2f|%.2f|%s|%d|%.2f|%d" % [id, outline["kind"], outline["edge"], outline["rise"], outline["lift"],
			str(hall.get("id", "")), up, high, int(through)])
	var file := FileAccess.open(OS.get_environment("SHAPE_OUT"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()
	end_test()
