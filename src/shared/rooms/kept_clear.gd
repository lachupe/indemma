class_name KeptClear
extends RefCounted
const LapSpy_kept_clear = preload("res://tools/lap_spy.gd")

static func mouth_seats(catalogue: Object) -> Variant:
	LapSpy_kept_clear.lap("kept_clear:5")
	return WorldPack.cached(MapBake.in_map(catalogue, BakeFolder.MOUTH_SEATS))

static func front_no_ground(front: Dictionary) -> String:
	LapSpy_kept_clear.lap("kept_clear:8")
	return str(front.get("no_ground", ""))

static func in_wells(wells: Array[Rect2], point: Vector3, radius: float) -> bool:
	LapSpy_kept_clear.lap("kept_clear:11")
	for rect: Rect2 in wells:
		LapSpy_kept_clear.lap("kept_clear:12")
		if rect.grow(radius).has_point(Vector2(point.x, point.z)):
			LapSpy_kept_clear.lap("kept_clear:13")
			return true
	LapSpy_kept_clear.lap("kept_clear:14")
	return false

const WAY_APPROACH: float = 2.0

static func wells(vertical_exits: Array[String], anchors: Dictionary, kept: Array[Rect2]) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:19")
	var out: Array[Rect2] = []
	LapSpy_kept_clear.lap("kept_clear:20")
	for direction: String in vertical_exits:
		LapSpy_kept_clear.lap("kept_clear:21")
		var anchor: Dictionary = anchors.get("exit:" + direction, {})
		LapSpy_kept_clear.lap("kept_clear:22")
		if anchor.is_empty():
			LapSpy_kept_clear.lap("kept_clear:23")
			continue
		LapSpy_kept_clear.lap("kept_clear:24")
		var well: Rect2 = WayShape.stairwell_rect(direction, anchor)
		LapSpy_kept_clear.lap("kept_clear:25")
		if anchor.has("border"):
			LapSpy_kept_clear.lap("kept_clear:26")
			var normal: Vector3 = RectIndex.side_normal(int(anchor["border"]))
			LapSpy_kept_clear.lap("kept_clear:27")
			var inward: Vector2 = -Vector2(normal.x, normal.z) * WAY_APPROACH
			LapSpy_kept_clear.lap("kept_clear:28")
			well = well.merge(Rect2(well.position + inward, well.size))
		LapSpy_kept_clear.lap("kept_clear:29")
		out.append(well)
	LapSpy_kept_clear.lap("kept_clear:30")
	out.append_array(kept)
	LapSpy_kept_clear.lap("kept_clear:31")
	return out

const CUT_MARGIN: float = 3.0

static func of(catalogue: MapCatalogue, id: String, miniature: bool, vertical_exits: Array[String], anchors: Dictionary) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:36")
	var kept: Array[Rect2] = tower_legs(catalogue, id)
	LapSpy_kept_clear.lap("kept_clear:37")
	if miniature:
		LapSpy_kept_clear.lap("kept_clear:38")
		kept.append_array(of_buildings(catalogue, id))
		LapSpy_kept_clear.lap("kept_clear:39")
		return kept
	LapSpy_kept_clear.lap("kept_clear:40")
	kept.append_array(of_ways(vertical_exits, anchors))
	LapSpy_kept_clear.lap("kept_clear:41")
	kept.append_array(MallornFrames.kept_clear(id))
	LapSpy_kept_clear.lap("kept_clear:42")
	for side: int in range(4):
		LapSpy_kept_clear.lap("kept_clear:43")
		var inner: Dictionary = SpaceRead.inner_footprint(catalogue.layout, id, side)
		LapSpy_kept_clear.lap("kept_clear:44")
		if inner.is_empty():
			LapSpy_kept_clear.lap("kept_clear:45")
			continue
		LapSpy_kept_clear.lap("kept_clear:46")
		var at: Vector2 = inner["at"]
		LapSpy_kept_clear.lap("kept_clear:47")
		var size: Vector2 = inner["size"]
		LapSpy_kept_clear.lap("kept_clear:48")
		kept.append(Rect2(Vector2(at.x - size.x * 0.5, -at.y - size.y * 0.5), size))
	LapSpy_kept_clear.lap("kept_clear:49")
	kept.append_array(inside_fronts(catalogue.layout, id))
	LapSpy_kept_clear.lap("kept_clear:50")
	kept.append_array(mouth_approaches(catalogue.layout, id))
	LapSpy_kept_clear.lap("kept_clear:51")
	var layout: MapLayout = catalogue.layout
	LapSpy_kept_clear.lap("kept_clear:52")
	var frame: StringName = layout.frame_of(id)
	LapSpy_kept_clear.lap("kept_clear:53")
	var placed: Transform3D = RectIndex.room_transform(layout, id, frame)
	LapSpy_kept_clear.lap("kept_clear:54")
	var cell := Rect2(Vector2(-Grid.SIZE * 0.5, -Grid.SIZE * 0.5), Vector2(Grid.SIZE, Grid.SIZE))
	LapSpy_kept_clear.lap("kept_clear:55")
	for space: StringName in grown_models(layout):
		LapSpy_kept_clear.lap("kept_clear:56")
		var parent: StringName = StringName(str(layout.space(space).get("parent", "")))
		LapSpy_kept_clear.lap("kept_clear:57")
		if parent.is_empty():
			LapSpy_kept_clear.lap("kept_clear:58")
			parent = MapLayout.WORLD
		LapSpy_kept_clear.lap("kept_clear:59")
		var reach: Rect2 = grown_model_rect(layout, space, placed.affine_inverse() * RectIndex.frame_in(layout, parent, frame))
		LapSpy_kept_clear.lap("kept_clear:60")
		if reach.has_area() and reach.intersects(cell):
			LapSpy_kept_clear.lap("kept_clear:61")
			kept.append(reach)
	LapSpy_kept_clear.lap("kept_clear:62")
	if frame == MapLayout.WORLD:
		LapSpy_kept_clear.lap("kept_clear:63")
		var home: Vector3i = layout.cell_of(id)
		LapSpy_kept_clear.lap("kept_clear:64")
		for rect: Rect2 in water_fronts_over(layout, home):
			LapSpy_kept_clear.lap("kept_clear:65")
			var here: AABB = placed.affine_inverse() * AABB(Vector3(rect.position.x, 0.0, rect.position.y), Vector3(rect.size.x, 0.0, rect.size.y))
			LapSpy_kept_clear.lap("kept_clear:66")
			kept.append(Rect2(here.position.x, here.position.z, here.size.x, here.size.z))
		LapSpy_kept_clear.lap("kept_clear:67")
		for foot: Rect2 in FootRead.cut_feet_near(layout, home):
			LapSpy_kept_clear.lap("kept_clear:68")
			var near := Rect2(Vector2((foot.position.x - home.x) * Grid.SIZE, -(foot.end.y - home.y) * Grid.SIZE), foot.size * Grid.SIZE)
			LapSpy_kept_clear.lap("kept_clear:69")
			kept.append(near.grow(CUT_MARGIN))
	LapSpy_kept_clear.lap("kept_clear:70")
	return kept

const GATE_TOWER: String = "gate_tower"

static func tower_legs(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:75")
	var kept: Array[Rect2] = []
	LapSpy_kept_clear.lap("kept_clear:76")
	var layout: MapLayout = catalogue.layout
	LapSpy_kept_clear.lap("kept_clear:77")
	if not layout.room_table.has(id) or not WayRecords.held(catalogue):
		LapSpy_kept_clear.lap("kept_clear:78")
		return kept
	LapSpy_kept_clear.lap("kept_clear:79")
	var active: StringName = layout.frame_of(id)
	LapSpy_kept_clear.lap("kept_clear:80")
	var own := Rect2(Vector2(-Grid.SIZE * 0.5, -Grid.SIZE * 0.5), Vector2(Grid.SIZE, Grid.SIZE))
	LapSpy_kept_clear.lap("kept_clear:81")
	for row: Dictionary in WayRecords.framed(catalogue, GATE_TOWER):
		LapSpy_kept_clear.lap("kept_clear:82")
		var frame: Dictionary = TypedRead.dict(row, "frame")
		LapSpy_kept_clear.lap("kept_clear:83")
		var room: String = TypedRead.text(frame, "room")
		LapSpy_kept_clear.lap("kept_clear:84")
		if not layout.room_table.has(room) or layout.frame_of(room) != active or layout.cell_of(room).z != layout.cell_of(id).z:
			LapSpy_kept_clear.lap("kept_clear:85")
			continue
		LapSpy_kept_clear.lap("kept_clear:86")
		var legs: Dictionary = TypedRead.dict(frame, "legs")
		LapSpy_kept_clear.lap("kept_clear:87")
		var inner: float = TypedRead.num(legs, "inner")
		LapSpy_kept_clear.lap("kept_clear:88")
		var outer: float = TypedRead.num(legs, "outer")
		LapSpy_kept_clear.lap("kept_clear:89")
		var deep: float = TypedRead.num(legs, "deep")
		LapSpy_kept_clear.lap("kept_clear:90")
		var placed: Transform3D = RectIndex.room_transform(layout, room, active)
		LapSpy_kept_clear.lap("kept_clear:91")
		var into: Transform3D = RectIndex.room_transform(layout, id, active).affine_inverse() * placed
		LapSpy_kept_clear.lap("kept_clear:92")
		for side: int in range(4):
			LapSpy_kept_clear.lap("kept_clear:93")
			if not is_same(WayRecords.side_row(catalogue, room, Grid.SIDES[side]), row):
				LapSpy_kept_clear.lap("kept_clear:94")
				continue
			LapSpy_kept_clear.lap("kept_clear:95")
			for hand: float in [-1.0, 1.0]:
				LapSpy_kept_clear.lap("kept_clear:96")
				var leg: Rect2 = strip_in(placed, side, hand * (inner + outer) * 0.5, TypedRead.num(legs, "back") - deep, deep * 2.0, outer - inner)
				LapSpy_kept_clear.lap("kept_clear:97")
				var moved: AABB = into * AABB(Vector3(leg.position.x, 0.0, leg.position.y), Vector3(leg.size.x, 0.0, leg.size.y))
				LapSpy_kept_clear.lap("kept_clear:98")
				var here := Rect2(moved.position.x, moved.position.z, moved.size.x, moved.size.z)
				LapSpy_kept_clear.lap("kept_clear:99")
				if here.intersects(own):
					LapSpy_kept_clear.lap("kept_clear:100")
					kept.append(here)
	LapSpy_kept_clear.lap("kept_clear:101")
	return kept

static func inside_fronts(layout: MapLayout, room: String) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:104")
	var found: Array[Rect2] = []
	LapSpy_kept_clear.lap("kept_clear:105")
	var seats: Variant = mouth_seats(layout.catalogue())
	LapSpy_kept_clear.lap("kept_clear:106")
	if not seats is Dictionary:
		LapSpy_kept_clear.lap("kept_clear:107")
		return found
	LapSpy_kept_clear.lap("kept_clear:108")
	for side: int in range(4):
		LapSpy_kept_clear.lap("kept_clear:109")
		var front: Variant = ((seats as Dictionary).get("buildings", {}) as Dictionary).get("%s:%s" % [room, Grid.SIDES[side]])
		LapSpy_kept_clear.lap("kept_clear:110")
		if front is Dictionary and bool((front as Dictionary).get("inside", false)) and (front as Dictionary).has("width") \
				and front_no_ground(front as Dictionary).is_empty():
			LapSpy_kept_clear.lap("kept_clear:112")
			var row: Dictionary = front
			LapSpy_kept_clear.lap("kept_clear:113")
			found.append_array(side_strip(layout, room, side, float(row.get("along", 0.0)), float(row.get("back", 0.0)), float(row["depth"]), float(row["width"])))
	LapSpy_kept_clear.lap("kept_clear:114")
	return found

static func water_front_rect(front: Dictionary, placed: Transform3D, side: int) -> Rect2:
	LapSpy_kept_clear.lap("kept_clear:117")
	if not bool(front.get("on_water", false)) or bool(front.get("inside", false)) or front.has("with") or not front_no_ground(front).is_empty() \
			or not front.has("depth"):
		LapSpy_kept_clear.lap("kept_clear:119")
		return Rect2()
	LapSpy_kept_clear.lap("kept_clear:120")
	var depth: float = float(front["depth"])
	LapSpy_kept_clear.lap("kept_clear:121")
	var local: Rect2 = strip_in(placed, side, float(front.get("along", 0.0)), -(float(front.get("gap", 0.0)) + depth), depth, float(front["width"]))
	LapSpy_kept_clear.lap("kept_clear:122")
	var moved: AABB = placed * AABB(Vector3(local.position.x, 0.0, local.position.y), Vector3(local.size.x, 0.0, local.size.y))
	LapSpy_kept_clear.lap("kept_clear:123")
	return Rect2(moved.position.x, moved.position.z, moved.size.x, moved.size.z)

static func sides_about(cell: Vector3i) -> Array[Array]:
	LapSpy_kept_clear.lap("kept_clear:126")
	var found: Array[Array] = []
	LapSpy_kept_clear.lap("kept_clear:127")
	for side: int in range(4):
		LapSpy_kept_clear.lap("kept_clear:128")
		found.append([cell, side])
		LapSpy_kept_clear.lap("kept_clear:129")
		found.append([cell + Grid.OFFSETS[side], (side + 2) % 4])
	LapSpy_kept_clear.lap("kept_clear:130")
	return found

static func water_fronts_over(layout: MapLayout, cell: Vector3i) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:133")
	var found: Array[Rect2] = []
	LapSpy_kept_clear.lap("kept_clear:134")
	if layout.catalogue() == null:
		LapSpy_kept_clear.lap("kept_clear:135")
		return found
	LapSpy_kept_clear.lap("kept_clear:136")
	var seats: Variant = mouth_seats(layout.catalogue())
	LapSpy_kept_clear.lap("kept_clear:137")
	if not seats is Dictionary:
		LapSpy_kept_clear.lap("kept_clear:138")
		return found
	LapSpy_kept_clear.lap("kept_clear:139")
	var buildings: Dictionary = (seats as Dictionary).get("buildings", {})
	LapSpy_kept_clear.lap("kept_clear:140")
	for about: Array in sides_about(cell):
		LapSpy_kept_clear.lap("kept_clear:141")
		var side: int = about[1]
		LapSpy_kept_clear.lap("kept_clear:142")
		for id: Variant in layout.rooms_at(MapLayout.WORLD, about[0]):
			LapSpy_kept_clear.lap("kept_clear:143")
			var front: Variant = buildings.get("%s:%s" % [id, Grid.SIDES[side]])
			LapSpy_kept_clear.lap("kept_clear:144")
			if not front is Dictionary:
				LapSpy_kept_clear.lap("kept_clear:145")
				continue
			LapSpy_kept_clear.lap("kept_clear:146")
			var rect: Rect2 = water_front_rect(front as Dictionary, RectIndex.room_transform(layout, str(id), MapLayout.WORLD), side)
			LapSpy_kept_clear.lap("kept_clear:147")
			if rect.has_area():
				LapSpy_kept_clear.lap("kept_clear:148")
				found.append(rect)
	LapSpy_kept_clear.lap("kept_clear:149")
	return found

const MOUTH_CLEAR: float = 7.0
const MOUTH_APPROACH: float = 4.0

static func mouth_approaches(layout: MapLayout, room: String) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:155")
	var found: Array[Rect2] = []
	LapSpy_kept_clear.lap("kept_clear:156")
	var seats: Variant = mouth_seats(layout.catalogue())
	LapSpy_kept_clear.lap("kept_clear:157")
	if not seats is Dictionary:
		LapSpy_kept_clear.lap("kept_clear:158")
		return found
	LapSpy_kept_clear.lap("kept_clear:159")
	for side: int in range(4):
		LapSpy_kept_clear.lap("kept_clear:160")
		var key: String = "%s:%s" % [room, Grid.SIDES[side]]
		LapSpy_kept_clear.lap("kept_clear:161")
		var seat: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get(key)
		LapSpy_kept_clear.lap("kept_clear:162")
		var unlaid: String = str(((seats as Dictionary).get("unlaid", {}) as Dictionary).get(key, ""))
		LapSpy_kept_clear.lap("kept_clear:163")
		if seat is Array and (seat as Array).size() >= 2:
			LapSpy_kept_clear.lap("kept_clear:164")
			var inside: float = maxf(-float((seat as Array)[0]), 0.0)
			LapSpy_kept_clear.lap("kept_clear:165")
			found.append_array(side_strip(layout, room, side, float((seat as Array)[1]), 0.0, inside + MOUTH_APPROACH, MOUTH_CLEAR))
		elif not unlaid.is_empty():
			LapSpy_kept_clear.lap("kept_clear:167")
			found.append_array(side_strip(layout, room, side, 0.0, 0.0, MOUTH_APPROACH, MOUTH_CLEAR))
	LapSpy_kept_clear.lap("kept_clear:168")
	return found

static func side_strip(layout: MapLayout, room: String, side: int, along: float, back: float, depth: float, width: float) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:171")
	if not layout.room_table.has(room) or layout.frame_of(room) != MapLayout.WORLD:
		LapSpy_kept_clear.lap("kept_clear:172")
		return []
	LapSpy_kept_clear.lap("kept_clear:173")
	return [strip_in(RectIndex.room_transform(layout, room, MapLayout.WORLD), side, along, back, depth, width)]

static func strip_in(placed: Transform3D, side: int, along: float, back: float, depth: float, width: float) -> Rect2:
	LapSpy_kept_clear.lap("kept_clear:176")
	var half := Vector2(placed.basis.x.length(), placed.basis.z.length()) * Grid.SIZE * 0.5
	LapSpy_kept_clear.lap("kept_clear:177")
	var normal: Vector3 = RectIndex.side_normal(side)
	LapSpy_kept_clear.lap("kept_clear:178")
	var tangent := Vector3(absf(normal.z), 0.0, -absf(normal.x))
	LapSpy_kept_clear.lap("kept_clear:179")
	var line: Vector3 = placed.origin + normal * (half.x if absf(normal.x) > 0.5 else half.y) + tangent * along
	LapSpy_kept_clear.lap("kept_clear:180")
	var low := Vector2(INF, INF)
	LapSpy_kept_clear.lap("kept_clear:181")
	var high := Vector2(-INF, -INF)
	LapSpy_kept_clear.lap("kept_clear:182")
	for corner: Vector2 in [Vector2(-0.5, back), Vector2(0.5, back), Vector2(-0.5, back + depth), Vector2(0.5, back + depth)]:
		LapSpy_kept_clear.lap("kept_clear:183")
		var at: Vector3 = placed.affine_inverse() * (line + tangent * corner.x * width - normal * corner.y)
		LapSpy_kept_clear.lap("kept_clear:184")
		low = low.min(Vector2(at.x, at.z))
		LapSpy_kept_clear.lap("kept_clear:185")
		high = high.max(Vector2(at.x, at.z))
	LapSpy_kept_clear.lap("kept_clear:186")
	return Rect2(low, high - low)

static func of_buildings(catalogue: MapCatalogue, id: String) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:189")
	var kept: Array[Rect2] = []
	LapSpy_kept_clear.lap("kept_clear:190")
	var layout: MapLayout = catalogue.layout
	LapSpy_kept_clear.lap("kept_clear:191")
	if not layout.room_table.has(id) or not layout.realised(id) or GroundHeight.building(layout, id):
		LapSpy_kept_clear.lap("kept_clear:192")
		return kept
	LapSpy_kept_clear.lap("kept_clear:193")
	var frame: StringName = layout.frame_of(id)
	LapSpy_kept_clear.lap("kept_clear:194")
	var inverse: Transform3D = RectIndex.room_transform(layout, id, frame).affine_inverse()
	LapSpy_kept_clear.lap("kept_clear:195")
	for other: String in layout.taken_by(layout.rect_of(id).grow(0.5), frame, layout.storey_of(id), [id]):
		LapSpy_kept_clear.lap("kept_clear:196")
		if not layout.realised(other) or not GroundHeight.building(layout, other):
			LapSpy_kept_clear.lap("kept_clear:197")
			continue
		LapSpy_kept_clear.lap("kept_clear:198")
		var rect: Rect2 = layout.rect_of(other)
		LapSpy_kept_clear.lap("kept_clear:199")
		var low := Vector2(INF, INF)
		LapSpy_kept_clear.lap("kept_clear:200")
		var high := Vector2(-INF, -INF)
		LapSpy_kept_clear.lap("kept_clear:201")
		for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
			LapSpy_kept_clear.lap("kept_clear:202")
			var at: Vector3 = inverse * Vector3(corner.x * Grid.SIZE, 0.0, -corner.y * Grid.SIZE)
			LapSpy_kept_clear.lap("kept_clear:203")
			low = low.min(Vector2(at.x, at.z))
			LapSpy_kept_clear.lap("kept_clear:204")
			high = high.max(Vector2(at.x, at.z))
		LapSpy_kept_clear.lap("kept_clear:205")
		kept.append(Rect2(low, high - low))
	LapSpy_kept_clear.lap("kept_clear:206")
	return kept

static func of_ways(vertical_exits: Array[String], anchors: Dictionary) -> Array[Rect2]:
	LapSpy_kept_clear.lap("kept_clear:209")
	var kept: Array[Rect2] = []
	LapSpy_kept_clear.lap("kept_clear:210")
	for direction: String in vertical_exits:
		LapSpy_kept_clear.lap("kept_clear:211")
		var anchor: Dictionary = anchors.get("exit:" + direction, {})
		LapSpy_kept_clear.lap("kept_clear:212")
		if anchor.is_empty():
			LapSpy_kept_clear.lap("kept_clear:213")
			continue
		LapSpy_kept_clear.lap("kept_clear:214")
		if anchor.has("ground_route"):
			LapSpy_kept_clear.lap("kept_clear:215")
			kept.append_array(RoomSpots.route_kept(anchor))
			LapSpy_kept_clear.lap("kept_clear:216")
			continue
		LapSpy_kept_clear.lap("kept_clear:217")
		if WayShape.drawn_room_end(anchor):
			LapSpy_kept_clear.lap("kept_clear:218")
			kept.append(WayShape.stairwell_rect(direction, anchor))
		elif direction == "down" and WayShape.has_down_opening(anchor):
			LapSpy_kept_clear.lap("kept_clear:220")
			var cut: Rect2 = RoomSpots.hole_rect(anchor)
			LapSpy_kept_clear.lap("kept_clear:221")
			if cut.has_area():
				LapSpy_kept_clear.lap("kept_clear:222")
				kept.append(cut)
	LapSpy_kept_clear.lap("kept_clear:223")
	return kept

const GROWN: StringName = &"grown_models"

static func grown_models(layout: MapLayout) -> Array[StringName]:
	LapSpy_kept_clear.lap("kept_clear:228")
	var kept: Dictionary = layout.get_meta(GROWN, {})
	LapSpy_kept_clear.lap("kept_clear:229")
	if int(kept.get("count", -1)) == layout.frames.spaces.size():
		LapSpy_kept_clear.lap("kept_clear:230")
		return kept["spaces"]
	LapSpy_kept_clear.lap("kept_clear:231")
	var ids: Array[StringName] = SpaceRead.space_ids(layout)
	LapSpy_kept_clear.lap("kept_clear:232")
	var found: Array[StringName] = []
	LapSpy_kept_clear.lap("kept_clear:233")
	for space: StringName in ids:
		LapSpy_kept_clear.lap("kept_clear:234")
		var record: Dictionary = layout.space(space)
		LapSpy_kept_clear.lap("kept_clear:235")
		if not str(record.get("model", "")).is_empty() and float(record.get("model_scale", 1.0)) > 1.0 + 0.001:
			LapSpy_kept_clear.lap("kept_clear:236")
			found.append(space)
	LapSpy_kept_clear.lap("kept_clear:237")
	layout.set_meta(GROWN, {"count": ids.size(), "spaces": found})
	LapSpy_kept_clear.lap("kept_clear:238")
	return found

static func grown_model_rect(layout: MapLayout, space: StringName, into: Transform3D) -> Rect2:
	LapSpy_kept_clear.lap("kept_clear:241")
	var record: Dictionary = layout.space(space)
	LapSpy_kept_clear.lap("kept_clear:242")
	var size: Vector2 = SpaceSchema.fit_units(record, Vector2.ONE * Grid.SIZE)
	LapSpy_kept_clear.lap("kept_clear:243")
	var quarter: bool = posmod(roundi(SpaceSchema.fit_facing(record) / 90.0), 2) == 1
	LapSpy_kept_clear.lap("kept_clear:244")
	var wide: float = size.y if quarter else size.x
	LapSpy_kept_clear.lap("kept_clear:245")
	var deep: float = size.x if quarter else size.y
	LapSpy_kept_clear.lap("kept_clear:246")
	var grown: float = float(record.get("model_scale", 1.0))
	LapSpy_kept_clear.lap("kept_clear:247")
	var to_room: Transform3D = into * RectIndex.footprint_transform(layout, space)
	LapSpy_kept_clear.lap("kept_clear:248")
	var result := Rect2()
	LapSpy_kept_clear.lap("kept_clear:249")
	var first: bool = true
	LapSpy_kept_clear.lap("kept_clear:250")
	for corner: Vector2 in [Vector2(-wide * grown * 0.5, -deep * 0.5), Vector2(wide * grown * 0.5, -deep * 0.5),
			Vector2(-wide * grown * 0.5, -deep * 0.5 + deep * grown), Vector2(wide * grown * 0.5, -deep * 0.5 + deep * grown)]:
		LapSpy_kept_clear.lap("kept_clear:252")
		var at: Vector3 = to_room * Vector3(corner.x, 0.0, corner.y)
		LapSpy_kept_clear.lap("kept_clear:253")
		var point := Vector2(at.x, at.z)
		LapSpy_kept_clear.lap("kept_clear:254")
		result = Rect2(point, Vector2.ZERO) if first else result.expand(point)
		LapSpy_kept_clear.lap("kept_clear:255")
		first = false
	LapSpy_kept_clear.lap("kept_clear:256")
	return result
