class_name HouseKitRoofs
extends RefCounted
const LapSpy_house_kit_roofs = preload("res://tools/lap_spy.gd")

const PATH: String = "res://data/house_kit/elven_roofs.json"
const STANDALONE_PATH: String = "res://data/house_kit/shack_roofs.json"
const LIDS_PATH: String = "res://data/house_kit/plain_lids.json"
const NEAR: float = 0.002


static func table(section: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:11")
	return TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(PATH)), section)


static func read_ahead() -> void:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:15")
	JsonFile.fixed(PATH)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:16")
	JsonFile.fixed(STANDALONE_PATH)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:17")
	JsonFile.fixed(LIDS_PATH)


static func lid_plan(room: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:21")
	var table_of := TypedRead.dict_of(JsonFile.fixed(LIDS_PATH))
	LapSpy_house_kit_roofs.lap("house_kit_roofs:22")
	return TypedRead.dict(TypedRead.dict(table_of, "roofs"), TypedRead.text(TypedRead.dict(table_of, "of"), room))


static func standalone_plan(room: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:26")
	return TypedRead.dict(TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(STANDALONE_PATH)), "roofs"), room)


static func plan_of(room: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:30")
	var elven := TypedRead.dict(table("roofs"), room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:31")
	return standalone_plan(room) if elven.is_empty() else elven


static func home_plan(room: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:35")
	return TypedRead.dict(table("homes"), room)


static func planned(room: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:39")
	var plan := plan_of(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:40")
	return home_plan(room) if plan.is_empty() else plan


static func home_of(layout: MapLayout, room: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:44")
	var record := layout.space(layout.frame_of(room))
	LapSpy_house_kit_roofs.lap("house_kit_roofs:45")
	return record if SpaceSchema.legend_house(record) and SpaceSchema.front_into(record) == room else {}


static func stand_of(layout: MapLayout, room: String) -> Rect2:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:49")
	var home := home_of(layout, room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:50")
	if not home.is_empty():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:51")
		return FootRead.footprint_rect(layout, layout.frame_of(room))
	LapSpy_house_kit_roofs.lap("house_kit_roofs:52")
	var size := layout.dims_of(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:53")
	return Rect2(layout.centre_of(room) - size * 0.5, size)


static func stand_frame(layout: MapLayout, room: String) -> StringName:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:57")
	var home := home_of(layout, room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:58")
	return layout.frame_of(room) if home.is_empty() else StringName(TypedRead.text(home, "parent"))


static func same(one: Vector2, other: Vector2) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:62")
	return one.distance_to(other) < NEAR


static func fits(layout: MapLayout, room: String, plan: Dictionary) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:66")
	var frame := StringName(TypedRead.text(plan, "frame"))
	LapSpy_house_kit_roofs.lap("house_kit_roofs:67")
	if plan.is_empty() or stand_frame(layout, room) != frame:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:68")
		return false
	LapSpy_house_kit_roofs.lap("house_kit_roofs:69")
	var own := stand_of(layout, room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:70")
	if not same(own.size, span_of(plan)) or (plan.has("tall") and not is_equal_approx(tall_of(plan), layout.scale_of(room))):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:71")
		return false
	LapSpy_house_kit_roofs.lap("house_kit_roofs:72")
	var beside := TypedRead.dict(plan, "beside")
	LapSpy_house_kit_roofs.lap("house_kit_roofs:73")
	for side: String in beside:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:74")
		var step := Grid.OFFSETS[Grid.SIDES.find(side)]
		LapSpy_house_kit_roofs.lap("house_kit_roofs:75")
		var other := TypedRead.text(beside, side)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:76")
		var next := stand_of(layout, other)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:77")
		if stand_frame(layout, other) != frame or not same(next.get_center() - own.get_center(), Vector2(step.x, step.y) * (own.size + next.size) * 0.5):
			LapSpy_house_kit_roofs.lap("house_kit_roofs:78")
			return false
	LapSpy_house_kit_roofs.lap("house_kit_roofs:79")
	return true


static func clear_ceiling(catalogue: MapCatalogue, room: String) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:83")
	if catalogue == null or catalogue.layout == null or BuildingIndex.resolved(catalogue, "crowns").has(room):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:84")
		return false
	LapSpy_house_kit_roofs.lap("house_kit_roofs:85")
	var plan := plan_of(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:86")
	return TypedRead.flag(plan, "clear_ceiling") and not TypedRead.arr(plan, "placements").is_empty() and fits(catalogue.layout, room, plan)


static func stands_on(layout: MapLayout, room: String) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:90")
	return layout.room_table.has(room) and is_equal_approx(layout.scale_of(room), 1.0) and fits(layout, room, plan_of(room))


static func lies_under(layout: MapLayout, room: String, top: String) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:94")
	var frame := layout.frame_of(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:95")
	return top != room and layout.frame_of(top) == frame and stands_on(layout, top) \
			and SpaceRead.floor_in_frame(layout, top, frame) - SpaceRead.floor_in_frame(layout, room, frame) > Grid.LEVEL_HEIGHT * 0.5 \
			and layout.rect_of(top).grow(NEAR).encloses(layout.rect_of(room))


static func roofed(layout: MapLayout, room: String) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:101")
	if stands_on(layout, room):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:102")
		return true
	LapSpy_house_kit_roofs.lap("house_kit_roofs:103")
	var building := TypedRead.text(TypedRead.dict(layout.buildings, "keys"), room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:104")
	if building.is_empty() or not layout.room_table.has(room) or not is_equal_approx(layout.scale_of(room), 1.0):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:105")
		return false
	LapSpy_house_kit_roofs.lap("house_kit_roofs:106")
	var own := TypedRead.dict(TypedRead.dict(layout.buildings, "clusters"), building)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:107")
	return TypedRead.arr(own, "rooms").any(func(top: Variant) -> bool: return lies_under(layout, room, str(top)))


static func house_row(room: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:111")
	return TypedRead.dict(table("houses"), room)


static func house_of(room: String) -> Array:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:115")
	return TypedRead.arr(house_row(room), "rooms")


static func joined_to(room: String) -> Array:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:119")
	return TypedRead.arr(house_row(room), "joined")


static func one_house(catalogue: MapCatalogue, room: String) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:123")
	var rooms := joined_to(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:124")
	return not rooms.is_empty() and catalogue != null and catalogue.layout != null \
			and rooms.all(func(one: String) -> bool: return roofed(catalogue.layout, one)) and not catalogue.house_parted(rooms)


static func house_seen(catalogue: MapCatalogue, room: String) -> Array:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:129")
	var mates := joined_to(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:130")
	return house_of(room) if mates.is_empty() or one_house(catalogue, room) \
			else house_of(room).filter(func(one: String) -> bool: return one == room or not mates.has(one))


static func stood_over(entrance: String) -> Array[String]:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:135")
	var found: Array[String] = []
	LapSpy_house_kit_roofs.lap("house_kit_roofs:136")
	for section: String in ["roofs", "homes"]:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:137")
		var rows := table(section)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:138")
		for room: String in rows:
			LapSpy_house_kit_roofs.lap("house_kit_roofs:139")
			for variant: Variant in TypedRead.arr(TypedRead.dict(rows, room), "alone"):
				LapSpy_house_kit_roofs.lap("house_kit_roofs:140")
				if TypedRead.arr(TypedRead.dict_of(variant), "without").has(entrance) and not found.has(room):
					LapSpy_house_kit_roofs.lap("house_kit_roofs:141")
					found.append(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:142")
	return found


static func seen_as(catalogue: MapCatalogue, rooms: Array) -> Array:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:146")
	return rooms.map(func(room: String) -> Array: return [one_house(catalogue, room), left_by(catalogue, room)]) \
			+ [HouseKitCrown.boarded(catalogue, rooms), HouseKitCrown.ways_seen(catalogue, rooms)]


static func seams_of(layout: MapLayout, room: String) -> Array[Vector3]:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:151")
	var found: Array[Vector3] = []
	LapSpy_house_kit_roofs.lap("house_kit_roofs:152")
	for seam: Array in TypedRead.arr(house_row(room), "runs_on"):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:153")
		var rect := layout.rect_of(str(seam[0]))
		LapSpy_house_kit_roofs.lap("house_kit_roofs:154")
		found.append(RectIndex.stretch_middle(rect, Grid.SIDES.find(str(seam[1])), Vector2.ONE * RectIndex.side_line(rect, Grid.SIDES.find(str(seam[2])))))
	LapSpy_house_kit_roofs.lap("house_kit_roofs:155")
	return found


static func away(catalogue: MapCatalogue, room: String) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:159")
	if catalogue == null or not catalogue.discovering():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:160")
		return false
	LapSpy_house_kit_roofs.lap("house_kit_roofs:161")
	if not home_of(catalogue.layout, room).is_empty():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:162")
		return not DiscoveryPolicy.of(catalogue).space_drawn(catalogue, catalogue.layout.frame_of(room))
	LapSpy_house_kit_roofs.lap("house_kit_roofs:163")
	return HouseReach.rooms_away(catalogue).has(room)


static func left_by(catalogue: MapCatalogue, room: String) -> int:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:167")
	return TypedRead.arr(planned(room), "alone").find_custom(func(without: Variant) -> bool:
		return TypedRead.arr(TypedRead.dict_of(without), "without").all(func(other: Variant) -> bool: return away(catalogue, str(other))))


static func known_plan(catalogue: MapCatalogue, room: String) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:172")
	var plan := planned(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:173")
	var left := left_by(catalogue, room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:174")
	if left >= 0:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:175")
		plan = plan.merged(TypedRead.dict_of(TypedRead.arr(plan, "alone")[left]), true)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:176")
	var joined := plan.merged(TypedRead.dict(plan, "joined"), true) if plan.has("joined") and one_house(catalogue, room) else plan
	LapSpy_house_kit_roofs.lap("house_kit_roofs:177")
	return joined if fits(catalogue.layout, room, joined) else plan


static func kit_of(room: String) -> String:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:181")
	return TypedRead.text(house_row(room), "family")


static func painted_side(layout: MapLayout, room: String) -> int:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:185")
	var side := Grid.SIDES.find(TypedRead.text(house_row(room), "painted"))
	LapSpy_house_kit_roofs.lap("house_kit_roofs:186")
	return side if side >= 0 and house_of(room).all(func(one: String) -> bool: return roofed(layout, one)) else -1


static func arch_file(kit: String) -> String:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:190")
	return WallKits.kit_file(TypedRead.text(TypedRead.dict(WallKits.row(kit), "files"), "gate_open"))


static func painted_leaf(layout: MapLayout, room: String, side: int) -> float:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:194")
	return DoorwayOpenings.clear(arch_file(kit_of(room))).x * 2.0 if painted_side(layout, room) == side else 0.0


static func housemates(rooms: Array) -> Array[String]:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:198")
	var found: Array[String] = []
	LapSpy_house_kit_roofs.lap("house_kit_roofs:199")
	for room: String in rooms:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:200")
		for mate: String in house_of(room):
			LapSpy_house_kit_roofs.lap("house_kit_roofs:201")
			if not rooms.has(mate) and not found.has(mate):
				LapSpy_house_kit_roofs.lap("house_kit_roofs:202")
				found.append(mate)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:203")
	return found


static func tall_of(plan: Dictionary) -> float:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:207")
	return TypedRead.num(plan, "tall", 1.0)


static func one_column(roof: MapRoof, room: String) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:211")
	var layout := roof.map_catalogue.layout
	LapSpy_house_kit_roofs.lap("house_kit_roofs:212")
	return roof.rooms.all(func(other: String) -> bool:
		return same(layout.centre_of(other), layout.centre_of(room)) and same(layout.dims_of(other), layout.dims_of(room)))


static func shift_of(roof: MapRoof, room: String, step: Vector3i, tall: float) -> Vector3:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:217")
	if tall == 1.0:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:218")
		return MapRoof.offset(step)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:219")
	var layout := roof.map_catalogue.layout
	LapSpy_house_kit_roofs.lap("house_kit_roofs:220")
	var frame := layout.frame_of(room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:221")
	return Vector3.UP * (SpaceRead.floor_in_frame(layout, room, frame) - SpaceRead.floor_in_frame(layout, roof.anchor_id, frame)) / tall


static func single_multi_cell(roof: MapRoof) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:225")
	return roof.cells.size() > 1 and roof.covered_cells.size() == roof.cells.size() \
			and roof.rooms.all(func(r: String) -> bool: return r == roof.anchor_id)


static func boxed_rect(roof: MapRoof) -> Rect2:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:230")
	var boxed := Rect2()
	LapSpy_house_kit_roofs.lap("house_kit_roofs:231")
	for i: int in roof.cells.size():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:232")
		var c: Vector3i = roof.cells[i]
		LapSpy_house_kit_roofs.lap("house_kit_roofs:233")
		var sq := Rect2(Vector2(float(c.x) - 0.5, float(c.y) - 0.5), Vector2.ONE)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:234")
		boxed = sq if i == 0 else boxed.merge(sq)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:235")
	return boxed


static func over(roof: MapRoof) -> Array[Dictionary]:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:239")
	var targets: Array[Dictionary] = []
	LapSpy_house_kit_roofs.lap("house_kit_roofs:240")
	if roof.map_catalogue == null or roof.map_catalogue.layout == null:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:241")
		return targets
	LapSpy_house_kit_roofs.lap("house_kit_roofs:242")
	var standalone := roof.covering != MapRoof.ELVEN_CULTURE
	LapSpy_house_kit_roofs.lap("house_kit_roofs:243")
	var lid := plain_lid(roof)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:244")
	var beside: Array[Dictionary] = []
	LapSpy_house_kit_roofs.lap("house_kit_roofs:245")
	if not standalone and not lid.is_empty():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:246")
		beside = elven_beside(roof, lid)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:247")
	if not lid.is_empty() and (standalone or not beside.is_empty()):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:248")
		targets.append(lid)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:249")
		targets.append_array(beside)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:250")
		return targets
	LapSpy_house_kit_roofs.lap("house_kit_roofs:251")
	if standalone and standalone_plan(roof.anchor_id).is_empty():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:252")
		return targets
	LapSpy_house_kit_roofs.lap("house_kit_roofs:253")
	if roof.cells.size() != roof.rooms.size() or not roof.rooms.has(roof.anchor_id):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:254")
		return targets
	LapSpy_house_kit_roofs.lap("house_kit_roofs:255")
	var layout := roof.map_catalogue.layout
	LapSpy_house_kit_roofs.lap("house_kit_roofs:256")
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	LapSpy_house_kit_roofs.lap("house_kit_roofs:257")
	if single_multi_cell(roof):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:258")
		var plan := standalone_plan(roof.anchor_id) if standalone else known_plan(roof.map_catalogue, roof.anchor_id)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:259")
		if not fits(layout, roof.anchor_id, plan):
			LapSpy_house_kit_roofs.lap("house_kit_roofs:260")
			return []
		LapSpy_house_kit_roofs.lap("house_kit_roofs:261")
		if not (plan.has("tall") and one_column(roof, roof.anchor_id)):
			LapSpy_house_kit_roofs.lap("house_kit_roofs:262")
			var boxed := boxed_rect(roof)
			LapSpy_house_kit_roofs.lap("house_kit_roofs:263")
			var span := span_of(plan)
			LapSpy_house_kit_roofs.lap("house_kit_roofs:264")
			var stretch := Vector2(span.x / boxed.size.x, span.y / boxed.size.y) if boxed.has_area() else Vector2.ONE
			LapSpy_house_kit_roofs.lap("house_kit_roofs:265")
			var delta := boxed.get_center() - Vector2(float(anchor.x), float(anchor.y))
			LapSpy_house_kit_roofs.lap("house_kit_roofs:266")
			var tall := tall_of(plan)
			LapSpy_house_kit_roofs.lap("house_kit_roofs:267")
			var shift := Vector3(delta.x * stretch.x / tall, 0.0, -delta.y * stretch.y / tall) * Grid.SIZE
			LapSpy_house_kit_roofs.lap("house_kit_roofs:268")
			targets.append({"crown": plan, "shift": shift})
			LapSpy_house_kit_roofs.lap("house_kit_roofs:269")
			return targets
	LapSpy_house_kit_roofs.lap("house_kit_roofs:270")
	if not standalone and cut_short(roof):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:271")
		return true_sized(roof, anchor)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:272")
	for cell: Vector3i in roof.covered_cells:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:273")
		var room := roof.rooms[roof.cells.find(cell)]
		LapSpy_house_kit_roofs.lap("house_kit_roofs:274")
		var plan := standalone_plan(room) if standalone else known_plan(roof.map_catalogue, room)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:275")
		if not fits(layout, room, plan) or (span_of(plan) != Vector2.ONE and roof.cells.size() > 1 and not (plan.has("tall") and one_column(roof, room))):
			LapSpy_house_kit_roofs.lap("house_kit_roofs:276")
			return []
		LapSpy_house_kit_roofs.lap("house_kit_roofs:277")
		var step := cell - anchor
		LapSpy_house_kit_roofs.lap("house_kit_roofs:278")
		if not same(layout.centre_of(room) - layout.centre_of(roof.anchor_id), Vector2(step.x, step.y)):
			LapSpy_house_kit_roofs.lap("house_kit_roofs:279")
			return []
		LapSpy_house_kit_roofs.lap("house_kit_roofs:280")
		targets.append({"crown": plan, "shift": shift_of(roof, room, step, tall_of(plan))})
	LapSpy_house_kit_roofs.lap("house_kit_roofs:281")
	return targets


static func cut_short(roof: MapRoof) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:285")
	return roof.cells.size() > 1 and roof.rooms.any(func(room: String) -> bool:
		var plan := known_plan(roof.map_catalogue, room)
		return span_of(plan) != Vector2.ONE and not plan.has("tall"))


static func true_sized(roof: MapRoof, anchor: Vector3i) -> Array[Dictionary]:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:291")
	var targets: Array[Dictionary] = []
	LapSpy_house_kit_roofs.lap("house_kit_roofs:292")
	var moved := LidPlacement.drawn_over(roof.map_catalogue.layout, roof.rooms, roof.cells, anchor).position
	LapSpy_house_kit_roofs.lap("house_kit_roofs:293")
	for i: int in roof.cells.size():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:294")
		if not roof.cells[i] in roof.covered_cells:
			LapSpy_house_kit_roofs.lap("house_kit_roofs:295")
			continue
		LapSpy_house_kit_roofs.lap("house_kit_roofs:296")
		var target := true_target(roof, i, anchor, moved)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:297")
		if target.is_empty():
			LapSpy_house_kit_roofs.lap("house_kit_roofs:298")
			return []
		LapSpy_house_kit_roofs.lap("house_kit_roofs:299")
		targets.append(target)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:300")
	return targets


static func true_target(roof: MapRoof, i: int, anchor: Vector3i, moved: Vector2) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:304")
	var layout := roof.map_catalogue.layout
	LapSpy_house_kit_roofs.lap("house_kit_roofs:305")
	var room := roof.rooms[i]
	LapSpy_house_kit_roofs.lap("house_kit_roofs:306")
	var plan := known_plan(roof.map_catalogue, room)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:307")
	if plan.has("tall") or not fits(layout, room, plan):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:308")
		return {}
	LapSpy_house_kit_roofs.lap("house_kit_roofs:309")
	var from_origin := layout.centre_of(room) - Vector2(anchor.x, anchor.y) - moved
	LapSpy_house_kit_roofs.lap("house_kit_roofs:310")
	return {"crown": plan.merged({"true_size": true}, true),
			"shift": Vector3(from_origin.x * Grid.SIZE, MapRoof.offset(roof.cells[i] - anchor).y, -from_origin.y * Grid.SIZE)}


static func elven_beside(roof: MapRoof, lid: Dictionary) -> Array[Dictionary]:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:315")
	var targets: Array[Dictionary] = []
	LapSpy_house_kit_roofs.lap("house_kit_roofs:316")
	var bare := TypedRead.arr(TypedRead.dict(lid, "crown"), "bare")
	LapSpy_house_kit_roofs.lap("house_kit_roofs:317")
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	LapSpy_house_kit_roofs.lap("house_kit_roofs:318")
	var moved := LidPlacement.drawn_over(roof.map_catalogue.layout, roof.rooms, roof.cells, anchor).position
	LapSpy_house_kit_roofs.lap("house_kit_roofs:319")
	for i: int in roof.cells.size():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:320")
		var room := roof.rooms[i]
		LapSpy_house_kit_roofs.lap("house_kit_roofs:321")
		if not roof.cells[i] in roof.covered_cells or not bare.has(room) or TypedRead.dict(table("roofs"), room).is_empty():
			LapSpy_house_kit_roofs.lap("house_kit_roofs:322")
			continue
		LapSpy_house_kit_roofs.lap("house_kit_roofs:323")
		var target := true_target(roof, i, anchor, moved)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:324")
		if not target.is_empty():
			LapSpy_house_kit_roofs.lap("house_kit_roofs:325")
			var crown := TypedRead.dict(target, "crown")
			LapSpy_house_kit_roofs.lap("house_kit_roofs:326")
			crown.erase("wall_head")
			LapSpy_house_kit_roofs.lap("house_kit_roofs:327")
			targets.append(target)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:328")
	return targets


static func plain_lid(roof: MapRoof) -> Dictionary:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:332")
	if roof.cells.size() != roof.rooms.size() or not roof.rooms.has(roof.anchor_id) or roof.model_over or roof.dug_in or not roof.named_model.is_empty():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:333")
		return {}
	LapSpy_house_kit_roofs.lap("house_kit_roofs:334")
	var plan := {}
	LapSpy_house_kit_roofs.lap("house_kit_roofs:335")
	for room: String in roof.rooms:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:336")
		plan = lid_plan(room)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:337")
		if not plan.is_empty():
			LapSpy_house_kit_roofs.lap("house_kit_roofs:338")
			break
	LapSpy_house_kit_roofs.lap("house_kit_roofs:339")
	if plan.is_empty() or not lid_fits(roof, plan):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:340")
		return {}
	LapSpy_house_kit_roofs.lap("house_kit_roofs:341")
	var layout := roof.map_catalogue.layout
	LapSpy_house_kit_roofs.lap("house_kit_roofs:342")
	var base := TypedRead.text(plan, "block")
	LapSpy_house_kit_roofs.lap("house_kit_roofs:343")
	var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
	LapSpy_house_kit_roofs.lap("house_kit_roofs:344")
	var moved := LidPlacement.drawn_over(layout, roof.rooms, roof.cells, anchor).position
	LapSpy_house_kit_roofs.lap("house_kit_roofs:345")
	var from_origin := layout.centre_of(base) - Vector2(anchor.x, anchor.y) - moved
	LapSpy_house_kit_roofs.lap("house_kit_roofs:346")
	var up := MapRoof.offset(roof.cells[roof.rooms.find(base)] - anchor).y
	LapSpy_house_kit_roofs.lap("house_kit_roofs:347")
	return {"crown": HouseKitCrown.shut_plan(roof.map_catalogue, plan, roof.rooms),
			"shift": Vector3(from_origin.x * Grid.SIZE, up, -from_origin.y * Grid.SIZE)}


static func lid_fits(roof: MapRoof, plan: Dictionary) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:352")
	var layout := roof.map_catalogue.layout
	LapSpy_house_kit_roofs.lap("house_kit_roofs:353")
	var frame := StringName(TypedRead.text(plan, "frame"))
	LapSpy_house_kit_roofs.lap("house_kit_roofs:354")
	var base := TypedRead.text(plan, "block")
	LapSpy_house_kit_roofs.lap("house_kit_roofs:355")
	var at := TypedRead.dict(plan, "at")
	LapSpy_house_kit_roofs.lap("house_kit_roofs:356")
	for room: String in at:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:357")
		var own := TypedRead.arr(at, room)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:358")
		if not roof.rooms.has(room) or layout.frame_of(room) != frame or not same(layout.dims_of(room), Vector2(TypedRead.num_of(own[2]), TypedRead.num_of(own[3]))) \
				or not same(layout.centre_of(room) - layout.centre_of(base), Vector2(TypedRead.num_of(own[0]), TypedRead.num_of(own[1]))):
			LapSpy_house_kit_roofs.lap("house_kit_roofs:360")
			return false
	LapSpy_house_kit_roofs.lap("house_kit_roofs:361")
	var bare := TypedRead.arr(plan, "bare")
	LapSpy_house_kit_roofs.lap("house_kit_roofs:362")
	return roof.covered_cells.all(func(cell: Vector3i) -> bool:
		var room := roof.rooms[roof.cells.find(cell)]
		return at.has(room) or bare.has(room))


static func span_of(plan: Dictionary) -> Vector2:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:368")
	var size := TypedRead.arr(plan, "size")
	LapSpy_house_kit_roofs.lap("house_kit_roofs:369")
	return Vector2(TypedRead.num_of(size[0], 1.0), TypedRead.num_of(size[1], 1.0)) if size.size() == 2 else Vector2.ONE


static func block_of(targets: Array[Dictionary], anchor: String) -> String:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:373")
	return TypedRead.text(TypedRead.dict(targets[0], "crown"), "block", anchor) if not targets.is_empty() else anchor


static func stays_inside(roof: MapRoof, targets: Array[Dictionary]) -> bool:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:377")
	return roof.keeps_inside or (not targets.is_empty() and TypedRead.flag(TypedRead.dict(targets[0], "crown"), "clear_ceiling"))


static func keep_true(roof: MapRoof, targets: Array[Dictionary]) -> void:
	LapSpy_house_kit_roofs.lap("house_kit_roofs:381")
	if targets.is_empty():
		LapSpy_house_kit_roofs.lap("house_kit_roofs:382")
		return
	LapSpy_house_kit_roofs.lap("house_kit_roofs:383")
	var plan := TypedRead.dict(targets[0], "crown")
	LapSpy_house_kit_roofs.lap("house_kit_roofs:384")
	if TypedRead.flag(plan, "true_size"):
		LapSpy_house_kit_roofs.lap("house_kit_roofs:385")
		var anchor := roof.cells[roof.rooms.find(roof.anchor_id)]
		LapSpy_house_kit_roofs.lap("house_kit_roofs:386")
		var stretch := LidPlacement.drawn_over(roof.map_catalogue.layout, roof.rooms, roof.cells, anchor).size
		LapSpy_house_kit_roofs.lap("house_kit_roofs:387")
		roof.own_tall = 1.0
		LapSpy_house_kit_roofs.lap("house_kit_roofs:388")
		roof.own_measure = Vector3(1.0 / stretch.x, 1.0, 1.0 / stretch.y)
		LapSpy_house_kit_roofs.lap("house_kit_roofs:389")
		for piece: MeshInstance3D in roof.pieces:
			LapSpy_house_kit_roofs.lap("house_kit_roofs:390")
			piece.scale = roof.own_measure
		LapSpy_house_kit_roofs.lap("house_kit_roofs:391")
		if roof.window_panes != null:
			LapSpy_house_kit_roofs.lap("house_kit_roofs:392")
			roof.window_panes.scale = roof.own_measure
		LapSpy_house_kit_roofs.lap("house_kit_roofs:393")
		return
	LapSpy_house_kit_roofs.lap("house_kit_roofs:394")
	var span := span_of(plan)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:395")
	var boxed := boxed_rect(roof).size if single_multi_cell(roof) else Vector2.ONE
	LapSpy_house_kit_roofs.lap("house_kit_roofs:396")
	if boxed.x <= 0.0 or boxed.y <= 0.0:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:397")
		boxed = Vector2.ONE
	LapSpy_house_kit_roofs.lap("house_kit_roofs:398")
	roof.keeps_inside = stays_inside(roof, targets)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:399")
	roof.own_tall = tall_of(plan)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:400")
	roof.own_measure = Vector3(roof.own_tall * boxed.x / span.x, 1.0, roof.own_tall * boxed.y / span.y)
	LapSpy_house_kit_roofs.lap("house_kit_roofs:401")
	for piece: MeshInstance3D in roof.pieces:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:402")
		piece.scale = roof.own_measure
	LapSpy_house_kit_roofs.lap("house_kit_roofs:403")
	if roof.window_panes != null:
		LapSpy_house_kit_roofs.lap("house_kit_roofs:404")
		roof.window_panes.scale = roof.own_measure
