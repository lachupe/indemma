# tier: fast
extends "res://tests/test_support.gd"

const Furniture = preload("res://src/runtime/houses/house_furniture.gd")

func run() -> void:
	writing_tables()
	bath_floor()
	check(not Furniture.excess_hay({"amount_copy": 2}, 2), "A third loose pile fits")
	check(Furniture.excess_hay({"amount_copy": 3}, 3), "Limit extra strewn hay")
	check(not Furniture.excess_hay({"amount_copy": 3, "counted": true}, 3), "Respect an explicit count")
	check(not Furniture.excess_hay({"amount_copy": 3, "at": [2, 4]}, 3), "Keep positioned hay")
	var outline := PackedVector2Array([Vector2(-1, -6), Vector2(1, -6), Vector2(1, 2),
		Vector2(6, 2), Vector2(6, 3), Vector2(-1, 3)])
	var custom := ActiveArea.zoned(outline, Vector3.ZERO, 1, [])
	check(not Furniture.free_area(Rect2(3, 1, 2, 4), custom, []), "Thin bends inside a footprint stay clear")
	check(Furniture.free_area(Rect2(3, -5, 2, 3), custom, []), "Use the alcove beside a bend")
	check(not Furniture.alcoves(custom).is_empty(), "Search away from fixed corner positions")
	var bare := MapRoomView.new()
	bare.sky = BakedRooms.ROOFED
	bare.play_zone = {"dressing": PlayZone.BARE}
	check(Furniture.purpose(bare, null).is_empty(), "Model-only zones remain bare")
	bare.free()
	var layout := Furniture.Layout.new()
	layout.metres = Vector2(0.5, 1)
	for turned: bool in [true, false]:
		var group := Node3D.new()
		layout.add_child(group)
		layout.fit(group, turned)
		var aligned := layout.local_size(Vector2(2.6, 2.5), turned)
		var span := group.basis * Vector3(2.6, 0, 2.5)
		check(Vector2(absf(span.x), absf(span.z)).is_equal_approx(aligned), "Reserved width matches the mesh")
		check(group.basis.scaled(Vector3(0.5, 1, 1)).get_scale().is_equal_approx(Vector3.ONE), "Narrow rooms preserve furniture dimensions")
	layout.free()
	var area := ActiveArea.inside(Rect2(-8, -8, 16, 16), [Vector3.FORWARD * 8, Vector3.BACK * 8])
	var divider := Rect2(3.5, 3.2, 3.65, 0.22)
	check(Furniture.free_area(divider, area, []), "The divider fits against an empty wall")
	check(not Furniture.free_area(Rect2(-1, 3.2, 3.65, 0.22), area, []), "A through aisle stays open")
	check(not Furniture.free_area(Rect2(-0.5, -0.5, 1, 1), area, []), "The stand stays open")
	check(not Furniture.free_area(Rect2(4, 3, 3.65, 0.22), area, []), "No projection into a wall")
	check(not Furniture.free_area(divider, area, [Vector3(7, 3, 0.5)]), "Keep out of occupied end of a proposed divider")
	area.swings.append(Rect2(3.2, 2.8, 2.4, 2.2))
	check(not Furniture.free_area(divider, area, []), "The full swing is reserved")
	var hidden := ActiveArea.new()
	Furniture.reserve_entry(hidden, {"at": [8, -3.2], "width": 3.8}, 2)
	check(not Furniture.free_area(divider, hidden, []), "An offset exit reserves its approach even before discovery")
	check(not Furniture.free_area(Rect2(5.5, 4.1, 0.6, 0.4), hidden, []), "The approach keeps the opening width")
	var room := MapRoomView.new()
	room.bake_sides = [{}, {}, {"walled": true, "stretches": [{"kind": "wall", "face": 6.8, "from": -8.0, "to": 8.0}]}, {}]
	check(not Furniture.within_walls(room, divider), "A thick wall excludes the end of a proposed partition")
	check(Furniture.within_walls(room, Rect2(3.0, 3.2, 3.65, 0.22)), "The same bay fits further inward")
	room.free()
	var holder := Node3D.new()
	Furniture.divider(holder)
	var box := MapProps.extent_of(holder)
	check(is_equal_approx(box.end.y, Furniture.STALL_HEIGHT), "Tall stable posts support the rail")
	check(box.size.x <= Furniture.STALL_DEPTH + 0.001 and box.size.z <= 0.22, "All boards stay inside reserved floor")
	holder.free()
	holder = Node3D.new()
	Furniture.dining(holder, false)
	box = MapProps.extent_of(holder)
	check(box.size.x <= 2.601 and box.size.z <= 2.501 and box.size.y > 0.9, "Tables and benches fit their grouped footprint")
	holder.free()
	end_test()

func writing_tables() -> void:
	var bench: Dictionary = PropNames.kind_row("workbench")
	var looks: Dictionary = bench["appearances"]
	var facets: Dictionary = bench["facets"]
	var reading := "Most of the people in the room are sitting at special writing-tables, copying the works of long dead masters."
	var look := PropLooks.faceted(facets, looks, "", reading, "numenorean", "")
	check(look == "copying", "Scholars have sloping desks with papers and stools")
	check(PropLooks.faceted(facets, looks, "", "A writing table.", "", "") == look, "Spaced singular uses the same desk")
	check(PropLooks.faceted(facets, looks, "", "A workbench for copying keys.", "", "") == "", "Keep the smith's tools")
	check(PropLooks.faceted(facets, looks, "", "A stone workbench.", "dwarven", "") == "dwarven", "Keep culture-specific benches")
	var pieces: Array = TypedRead.arr(TypedRead.dict(looks, look), "pieces")
	check(pieces.size() == 1 and pieces[0]["piece"] == "bmh_drafting_desk", "Replace the bench without adding another prop")

func bath_floor() -> void:
	var rug: Dictionary = PropNames.kind_row("rug")
	var looks: Dictionary = rug["appearances"]
	var facets: Dictionary = rug["facets"]
	var reading := "A mosaic picture of Ulmo, lord of the waters, covers the floor."
	var look := PropLooks.faceted(facets, looks, "", reading, "", "")
	check(look == "water_mosaic", "The bath entrance has a stone inlay")
	check(PropLooks.faceted(facets, looks, "", "A sea mosaic adorns the wall. A rug covers the floor.", "", "") == "", "Keep floor cloths below wall art")
	check(PropLooks.faceted(facets, looks, "", "A sea mosaic adorns the wall above a rug on the floor.", "", "") == "", "Wall mosaics do not replace rugs")
	check(PropLooks.faceted(facets, looks, "", "A broad rug covers the floor near the water.", "", "") == "", "Keep ordinary rugs")
	var holder := Node3D.new()
	MapProps.dress(holder, rug, look, {"position": Vector3.ZERO}, null, false)
	var box := MapProps.extent_of(holder)
	check(box.size.x > 2.9 and box.size.x <= 3.0 and is_equal_approx(box.size.x, box.size.z), "Round motif fits the reserved diameter")
	check(box.position.y >= FloorClear.CLEAR and box.end.y < 0.03, "Medallion clears tiles without raising the walked floor")
	holder.free()
