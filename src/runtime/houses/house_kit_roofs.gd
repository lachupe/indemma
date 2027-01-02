class_name HouseKitRoofs
extends RefCounted

const PATH: String = "res://data/house_kit/elven_roofs.json"
const STANDALONE_PATH: String = "res://data/house_kit/shack_roofs.json"
const LIDS_PATH: String = "res://data/house_kit/plain_lids.json"
const NEAR: float = 0.002


static func table(section: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), section)


static func read_ahead() -> void:
	JsonFile.fixed(PATH)
	JsonFile.fixed(STANDALONE_PATH)
	JsonFile.fixed(LIDS_PATH)


static func lid_plan(room: String) -> Dictionary:
	var table_of := TypedRead.dict_of(JsonFile.fixed(LIDS_PATH))
	return TypedRead.dict(TypedRead.dict(table_of, "roofs"), TypedRead.text(TypedRead.dict(table_of, "of"), room))


static func standalone_plan(room: String) -> Dictionary:
	return TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(STANDALONE_PATH)), "roofs"), room)


static func plan_of(room: String) -> Dictionary:
	var elven := TypedRead.dict(table("roofs"), room)
	return standalone_plan(room) if elven.is_empty() else elven


static func home_plan(room: String) -> Dictionary:
	return TypedRead.dict(table("homes"), room)


static func planned(room: String) -> Dictionary:
	var plan := plan_of(room)
	return home_plan(room) if plan.is_empty() else plan


static func home_of(layout: MapLayout, room: String) -> Dictionary:
	var record := layout.space(layout.frame_of(room))
	return record if SpaceSchema.legend_house(record) and SpaceSchema.front_into(record) == room else {}


static func stand_of(layout: MapLayout, room: String) -> Rect2:
	var home := home_of(layout, room)
	if not home.is_empty():
		return FootRead.footprint_rect(layout, layout.frame_of(room))
	var size := layout.dims_of(room)
	return Rect2(layout.centre_of(room) - size * 0.5, size)


static func stand_frame(layout: MapLayout, room: String) -> StringName:
	var home := home_of(layout, room)
	return layout.frame_of(room) if home.is_empty() else StringName(TypedRead.text(home, "parent"))


static func same(one: Vector2, other: Vector2) -> bool:
	return one.distance_to(other) < NEAR


static func fits(layout: MapLayout, room: String, plan: Dictionary) -> bool:
	var frame := StringName(TypedRead.text(plan, "frame"))
	if plan.is_empty() or stand_frame(layout, room) != frame:
		return false
	var own := stand_of(layout, room)
	if not same(own.size, span_of(plan)) or (plan.has("tall") and not is_equal_approx(tall_of(plan), layout.scale_of(room))):
		return false
	var beside := TypedRead.dict(plan, "beside")
	for side: String in beside:
		var step := Grid.OFFSETS[Grid.SIDES.find(side)]
		var other := TypedRead.text(beside, side)
		var next := stand_of(layout, other)
		if stand_frame(layout, other) != frame or not same(next.get_center() - own.get_center(), Vector2(step.x, step.y) * (own.size + next.size) * 0.5):
			return false
	return true


static func clear_ceiling(catalogue: MapCatalogue, room: String) -> bool:
	if catalogue == null or catalogue.layout == null:
		return false
	if BuildingIndex.resolved(catalogue, "crowns").has(room):
		return WholeHouse.is_open(catalogue, room)
	var plan := plan_of(room)
	return TypedRead.flag(plan, "clear_ceiling") and not TypedRead.arr(plan, "placements").is_empty() and fits(catalogue.layout, room, plan)


static func stands_on(layout: MapLayout, room: String) -> bool:
	return layout.room_table.has(room) and is_equal_approx(layout.scale_of(room), 1.0) and fits(layout, room, plan_of(room))


static func lies_under(layout: MapLayout, room: String, top: String) -> bool:
	var frame := layout.frame_of(room)
	return top != room and layout.frame_of(top) == frame and stands_on(layout, top) \
			and SpaceRead.floor_in_frame(layout, top, frame) - SpaceRead.floor_in_frame(layout, room, frame) > Grid.LEVEL_HEIGHT * 0.5 \
			and layout.rect_of(top).grow(NEAR).encloses(layout.rect_of(room))


static func roofed(layout: MapLayout, room: String) -> bool:
	if stands_on(layout, room):
		return true
	var building := TypedRead.text(TypedRead.dict(layout.buildings, "keys"), room)
	if building.is_empty() or not layout.room_table.has(room) or not is_equal_approx(layout.scale_of(room), 1.0):
		return false
	var own := TypedRead.dict(TypedRead.dict(layout.buildings, "clusters"), building)
	return TypedRead.arr(own, "rooms").any(func(top: Variant) -> bool: return lies_under(layout, room, str(top)))


static func house_row(room: String) -> Dictionary:
	return TypedRead.dict(table("houses"), room)


static func house_of(room: String) -> Array:
	return TypedRead.arr(house_row(room), "rooms")


static func joined_to(room: String) -> Array:
	return TypedRead.arr(house_row(room), "joined")


static func one_house(catalogue: MapCatalogue, room: String) -> bool:
	var rooms := joined_to(room)
	return not rooms.is_empty() and catalogue != null and catalogue.layout != null \
			and rooms.all(func(one: String) -> bool: return roofed(catalogue.layout, one)) and not catalogue.house_parted(rooms)


static func house_seen(catalogue: MapCatalogue, room: String) -> Array:
	var mates := joined_to(room)
	return house_of(room) if mates.is_empty() or one_house(catalogue, room) \
			else house_of(room).filter(func(one: String) -> bool: return one == room or not mates.has(one))


static func stood_over(entrance: String) -> Array[String]:
	var found: Array[String] = []
	for section: String in ["roofs", "homes"]:
		var rows := table(section)
		for room: String in rows:
			for variant: Variant in TypedRead.arr(TypedRead.dict(rows, room), "alone"):
				if TypedRead.arr(TypedRead.dict_of(variant), "without").has(entrance) and not found.has(room):
					found.append(room)
	return found


static func seen_as(catalogue: MapCatalogue, rooms: Array) -> Array:
	return rooms.map(func(room: String) -> Array: return [one_house(catalogue, room), left_by(catalogue, room)]) \
			+ [HouseKitCrown.boarded(catalogue, rooms), HouseKitCrown.ways_seen(catalogue, rooms)]


static func seams_of(layout: MapLayout, room: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for seam: Array in TypedRead.arr(house_row(room), "runs_on"):
		var rect := layout.rect_of(str(seam[0]))
		found.append(RectIndex.stretch_middle(rect, Grid.SIDES.find(str(seam[1])), Vector2.ONE * RectIndex.side_line(rect, Grid.SIDES.find(str(seam[2])))))
	return found


static func away(catalogue: MapCatalogue, room: String) -> bool:
	if catalogue == null or not catalogue.discovering():
		return false
	if not home_of(catalogue.layout, room).is_empty():
		return not DiscoveryPolicy.of(catalogue).space_drawn(catalogue, catalogue.layout.frame_of(room))
	return HouseReach.rooms_away(catalogue).has(room)


static func left_by(catalogue: MapCatalogue, room: String) -> int:
	return TypedRead.arr(planned(room), "alone").find_custom(func(without: Variant) -> bool:
		return TypedRead.arr(TypedRead.dict_of(without), "without").all(func(other: Variant) -> bool: return away(catalogue, str(other))))


static func known_plan(catalogue: MapCatalogue, room: String) -> Dictionary:
	var plan := planned(room)
	var left := left_by(catalogue, room)
	if left >= 0:
		plan = plan.merged(TypedRead.dict_of(TypedRead.arr(plan, "alone")[left]), true)
	var joined := plan.merged(TypedRead.dict(plan, "joined"), true) if plan.has("joined") and one_house(catalogue, room) else plan
	return joined if fits(catalogue.layout, room, joined) else plan


static func kit_of(room: String) -> String:
	return TypedRead.text(house_row(room), "family")


static func painted_side(layout: MapLayout, room: String) -> int:
	var side := Grid.SIDES.find(TypedRead.text(house_row(room), "painted"))
	return side if side >= 0 and house_of(room).all(func(one: String) -> bool: return roofed(layout, one)) else -1


static func arch_file(kit: String) -> String:
	return WallKits.kit_file(TypedRead.text(TypedRead.dict(WallKits.row(kit), "files"), "gate_open"))


static func painted_leaf(layout: MapLayout, room: String, side: int) -> float:
	return DoorwayOpenings.clear(arch_file(kit_of(room))).x * 2.0 if painted_side(layout, room) == side else 0.0


static func housemates(rooms: Array) -> Array[String]:
	var found: Array[String] = []
	for room: String in rooms:
		for mate: String in house_of(room):
			if not rooms.has(mate) and not found.has(mate):
				found.append(mate)
	return found


static func tall_of(plan: Dictionary) -> float:
	return TypedRead.num(plan, "tall", 1.0)


static func one_column(roof: MapRoof, room: String) -> bool:
	var layout := roof.map_catalogue.layout
	return roof.rooms.all(func(other: String) -> bool:
		return same(layout.centre_of(other), layout.centre_of(room)) and same(layout.dims_of(other), layout.dims_of(room)))


static func shift_of(roof: MapRoof, room: String, step: Vector3i, tall: float) -> Vector3:
	if tall == 1.0:
		return MapRoof.offset(step)
	var layout := roof.map_catalogue.layout
	var frame := layout.frame_of(room)
	return Vector3.UP * (SpaceRead.floor_in_frame(layout, room, frame) - SpaceRead.floor_in_frame(layout, roof.anchor_id, frame)) / tall


static func single_multi_cell(roof: MapRoof) -> bool:
	return roof.cells.size() > 1 and roof.covered_cells.size() == roof.cells.size() \
			and roof.rooms.all(func(r: String) -> bool: return r == roof.anchor_id)


static func boxed_rect(roof: MapRoof) -> Rect2:
	var boxed := Rect2()
	for i: int in roof.cells.size():
		var c: Vector3i = roof.cells[i]
		var sq := Rect2(Vector2(float(c.x) - 0.5, float(c.y) - 0.5), Vector2.ONE)
		boxed = sq if i == 0 else boxed.merge(sq)
	return boxed


static func over(roof: MapRoof) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if roof.map_catalogue == null or roof.map_catalogue.layout == null:
		return targets
	var standalone := roof.covering != MapRoof.ELVEN_CULTURE
	var lid := plain_lid(roof)
	var beside: Array[Dictionary] = []
	if not standalone and not lid.is_empty():
		beside = elven_beside(roof, lid)
	if not lid.is_empty() and (standalone or not beside.is_empty()):
		targets.append(lid)
		targets.append_array(beside)
		return targets
	if standalone and standalone_plan(roof.anchor_id).is_empty():
		return targets
	if roof.cells.size() != roof.rooms.size() or not roof.rooms.has(roof.anchor_id):
		return targets
	var layout := roof.map_catalogue.layout
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	if single_multi_cell(roof):
		var plan := standalone_plan(roof.anchor_id) if standalone else known_plan(roof.map_catalogue, roof.anchor_id)
		if not fits(layout, roof.anchor_id, plan):
			return []
		if not (plan.has("tall") and one_column(roof, roof.anchor_id)):
			var boxed := boxed_rect(roof)
			var span := span_of(plan)
			var stretch := Vector2(span.x / boxed.size.x, span.y / boxed.size.y) if boxed.has_area() else Vector2.ONE
			var delta := boxed.get_center() - Vector2(float(anchor.x), float(anchor.y))
			var tall := tall_of(plan)
			var shift := Vector3(delta.x * stretch.x / tall, 0.0, -delta.y * stretch.y / tall) * Grid.SIZE
			targets.append({"crown": plan, "shift": shift})
			return targets
	if not standalone and cut_short(roof):
		return true_sized(roof, anchor)
	for cell: Vector3i in roof.covered_cells:
		var room := roof.rooms[roof.cells.find(cell)]
		var plan := standalone_plan(room) if standalone else known_plan(roof.map_catalogue, room)
		if not fits(layout, room, plan) or (span_of(plan) != Vector2.ONE and roof.cells.size() > 1 and not (plan.has("tall") and one_column(roof, room))):
			return []
		var step := cell - anchor
		if not same(layout.centre_of(room) - layout.centre_of(roof.anchor_id), Vector2(step.x, step.y)):
			return []
		targets.append({"crown": plan, "shift": shift_of(roof, room, step, tall_of(plan))})
	return targets


static func cut_short(roof: MapRoof) -> bool:
	return roof.cells.size() > 1 and roof.rooms.any(func(room: String) -> bool:
		var plan := known_plan(roof.map_catalogue, room)
		return span_of(plan) != Vector2.ONE and not plan.has("tall"))


static func true_sized(roof: MapRoof, anchor: Vector3i) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	var moved := LidPlacement.drawn_over(roof.map_catalogue.layout, roof.rooms, roof.cells, anchor).position
	for i: int in roof.cells.size():
		if not roof.cells[i] in roof.covered_cells:
			continue
		var target := true_target(roof, i, anchor, moved)
		if target.is_empty():
			return []
		targets.append(target)
	return targets


static func true_target(roof: MapRoof, i: int, anchor: Vector3i, moved: Vector2) -> Dictionary:
	var layout := roof.map_catalogue.layout
	var room := roof.rooms[i]
	var plan := known_plan(roof.map_catalogue, room)
	if plan.has("tall") or not fits(layout, room, plan):
		return {}
	var from_origin := layout.centre_of(room) - Vector2(anchor.x, anchor.y) - moved
	return {"crown": plan.merged({"true_size": true}, true),
			"shift": Vector3(from_origin.x * Grid.SIZE, MapRoof.offset(roof.cells[i] - anchor).y, -from_origin.y * Grid.SIZE)}


static func elven_beside(roof: MapRoof, lid: Dictionary) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	var bare := TypedRead.arr(TypedRead.dict(lid, "crown"), "bare")
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	var moved := LidPlacement.drawn_over(roof.map_catalogue.layout, roof.rooms, roof.cells, anchor).position
	for i: int in roof.cells.size():
		var room := roof.rooms[i]
		if not roof.cells[i] in roof.covered_cells or not bare.has(room) or TypedRead.dict(table("roofs"), room).is_empty():
			continue
		var target := true_target(roof, i, anchor, moved)
		if not target.is_empty():
			var crown := TypedRead.dict(target, "crown")
			crown.erase("wall_head")
			targets.append(target)
	return targets


static func plain_lid(roof: MapRoof) -> Dictionary:
	if roof.cells.size() != roof.rooms.size() or not roof.rooms.has(roof.anchor_id) or roof.model_over or roof.dug_in or not roof.named_model.is_empty():
		return {}
	var plan := {}
	for room: String in roof.rooms:
		plan = lid_plan(room)
		if not plan.is_empty():
			break
	if plan.is_empty() or not lid_fits(roof, plan):
		return {}
	var layout := roof.map_catalogue.layout
	var base := TypedRead.text(plan, "block")
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	var moved := LidPlacement.drawn_over(layout, roof.rooms, roof.cells, anchor).position
	var from_origin := layout.centre_of(base) - Vector2(anchor.x, anchor.y) - moved
	var up := MapRoof.offset(roof.cells[roof.rooms.find(base)] - anchor).y
	return {"crown": HouseKitCrown.shut_plan(roof.map_catalogue, plan, roof.rooms),
			"shift": Vector3(from_origin.x * Grid.SIZE, up, -from_origin.y * Grid.SIZE)}


static func lid_fits(roof: MapRoof, plan: Dictionary) -> bool:
	var layout := roof.map_catalogue.layout
	var frame := StringName(TypedRead.text(plan, "frame"))
	var base := TypedRead.text(plan, "block")
	var at := TypedRead.dict(plan, "at")
	for room: String in at:
		var own := TypedRead.arr(at, room)
		if not roof.rooms.has(room) or layout.frame_of(room) != frame or not same(layout.dims_of(room), Vector2(TypedRead.num_of(own[2]), TypedRead.num_of(own[3]))) \
				or not same(layout.centre_of(room) - layout.centre_of(base), Vector2(TypedRead.num_of(own[0]), TypedRead.num_of(own[1]))):
			return false
	var bare := TypedRead.arr(plan, "bare")
	return roof.covered_cells.all(func(cell: Vector3i) -> bool:
		var room := roof.rooms[roof.cells.find(cell)]
		return at.has(room) or bare.has(room))


static func span_of(plan: Dictionary) -> Vector2:
	var size := TypedRead.arr(plan, "size")
	return Vector2(TypedRead.num_of(size[0], 1.0), TypedRead.num_of(size[1], 1.0)) if size.size() == 2 else Vector2.ONE


static func block_of(targets: Array[Dictionary], anchor: String) -> String:
	return TypedRead.text(TypedRead.dict(targets[0], "crown"), "block", anchor) if not targets.is_empty() else anchor


static func stays_inside(roof: MapRoof, targets: Array[Dictionary]) -> bool:
	return roof.keeps_inside or (not targets.is_empty() and TypedRead.flag(TypedRead.dict(targets[0], "crown"), "clear_ceiling"))


static func keep_true(roof: MapRoof, targets: Array[Dictionary]) -> void:
	if targets.is_empty():
		return
	var plan := TypedRead.dict(targets[0], "crown")
	if TypedRead.flag(plan, "true_size"):
		var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
		var stretch := LidPlacement.drawn_over(roof.map_catalogue.layout, roof.rooms, roof.cells, anchor).size
		roof.own_tall = 1.0
		roof.own_measure = Vector3(1.0 / stretch.x, 1.0, 1.0 / stretch.y)
		for piece: MeshInstance3D in roof.pieces:
			piece.scale = roof.own_measure
		if roof.window_panes != null:
			roof.window_panes.scale = roof.own_measure
		return
	var span := span_of(plan)
	var boxed := boxed_rect(roof).size if single_multi_cell(roof) else Vector2.ONE
	if boxed.x <= 0.0 or boxed.y <= 0.0:
		boxed = Vector2.ONE
	roof.keeps_inside = stays_inside(roof, targets)
	roof.own_tall = tall_of(plan)
	roof.own_measure = Vector3(roof.own_tall * boxed.x / span.x, 1.0, roof.own_tall * boxed.y / span.y)
	for piece: MeshInstance3D in roof.pieces:
		piece.scale = roof.own_measure
	if roof.window_panes != null:
		roof.window_panes.scale = roof.own_measure
