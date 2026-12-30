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
	var outside: PackedStringArray = []
	var members := 0
	for id: String in laid.catalogue.room_table.ids():
		var hall: Dictionary = Ceiling.hall_of(laid.catalogue, laid.overlay, id)
		if hall.is_empty():
			continue
		members += 1
		if not Ceiling.stands_under(hall["box"], laid.catalogue.layout.rect_of(id)):
			outside.append(id)
	check(members > 0, "the map has rooms under shared vaults")
	check(outside.is_empty(), "every room of a shared vault stands under it, not: %s" % ", ".join(outside))
	var halls := "h5|1236|-3 h97309 h13399 h34367 h34393 h34431 h37246 h37929 h41099 h96469 h97395 h109675 h112173 h116201 h118592 h17840".split(" ")
	var left := "7 9 51 13404 34366 34399 34430 37257 37929 37931 42142 42156 96689 96692 97405 99008 109674 109677 112190 112191 116203 116204 118594 118595".split(" ")
	for id: String in laid.catalogue.room_table.ids():
		var hall_id := str(Ceiling.hall_of(laid.catalogue, laid.overlay, id).get("id", ""))
		var named := ""
		for head: String in halls:
			if hall_id == head or hall_id.begins_with(head + "|"):
				named = head
		if not named.is_empty() or id in left:
			print("PROBE look %s hall %s left %s own '%s' drawn '%s'" % [id, named, id in left, Ceiling.own_look(laid.catalogue, laid.overlay, id),
				Ceiling.ceiling_look(laid.catalogue, laid.overlay, id)])
	end_test()
