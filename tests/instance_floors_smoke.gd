# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

const WATER_OFF: float = 1.6
const GROUND_STEP: float = 1.0

var failed: bool = false

func run() -> void:
	var result: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(result.error.is_empty(), "the map loads: " + result.error)
	if not result.error.is_empty():
		end_test(1)
		return
	var catalogue: MapCatalogue = result.catalogue
	var layout: MapLayout = result.layout
	var tables: Dictionary = PlaceFloor.table(catalogue)
	var candidates: Dictionary = (tables["plain"] as Dictionary).duplicate()
	for id: Variant in (tables["open"] as Dictionary):
		if catalogue.open_skies.has(str(id)):
			candidates[id] = (tables["open"] as Dictionary)[id]
	var instance_rooms: int = 0
	var natural_floors: int = 0
	var built_spaces: int = 0
	var laid_floors: int = 0
	var floorless: Array[String] = []
	for id: String in catalogue.room_table.ids():
		if layout.frame_of(id) == MapLayout.WORLD:
			continue
		instance_rooms += 1
		var floor: String = PlaceFloor.terrain_of(catalogue, id, "")
		if floor.is_empty():
			floorless.append("%s %s" % [id, catalogue.room_table.name_of(id)])
		if candidates.has(id):
			if PlaceFloor.built_space(catalogue, id):
				built_spaces += 1
				continue
			if catalogue.laid_floors.has(id):
				laid_floors += 1
				continue
			natural_floors += 1
			if PlaceFloor.natural_terrain(catalogue, id) != str(candidates[id]):
				floorless.append("%s %s (natural floor %s hidden by its frame)" % [id, catalogue.room_table.name_of(id), candidates[id]])
	print("instance_floors_smoke: %d instance rooms, %d natural floors, %d built by their building's space, %d on a laid floor, %d floorless %s" % [
		instance_rooms, natural_floors, built_spaces, laid_floors, floorless.size(), floorless.slice(0, 12)])
	check(instance_rooms > 0, "the map has instance rooms to check")
	check(floorless.is_empty(), "Every instance room has its floor terrain; no natural floor is hidden by its frame: %s" % [floorless.slice(0, 12)])
	check_land_under_floors(layout)
	check_water_rooms(catalogue, layout)
	BuildingIndex.new().configure(catalogue, HouseKitCrown.wall_plans(catalogue), SideKitDraw.site_facts)
	check_land_under_drawn_floors(result)
	end_test(1 if failed else 0)

func check_land_under_floors(layout: MapLayout) -> void:
	var land: FrameLandFile = FrameLandFile.of(layout.catalogue())
	if not land.loaded:
		print("instance_floors_smoke: no frame_land.bin (%s), the land census skipped" % land.reason)
		return
	var per: int = int(land.header.get("per", 8))
	var frames: int = 0
	var rooms: int = 0
	var covered_without: int = 0
	var covered: Array[String] = []
	for name: Variant in (land.header.get("frames", {}) as Dictionary):
		var frame := StringName(str(name))
		var e: Dictionary = land.entry(frame)
		frames += 1
		var storeys: Array = e.get("storeys", [0, 0])
		for shown: int in range(int(storeys[0]), int(storeys[1]) + 1):
			var holes: Array[Dictionary] = []
			for id: String in SpaceRead.members_at(layout, frame, shown):
				if layout.frame_of(id) != frame:
					continue
				holes.append({"rect": SurroundMesh.window_rect(layout.rect_of(id), Vector3i.ZERO),
					"floor": RectIndex.room_transform(layout, id, frame, Vector3i.ZERO).origin.y, "id": id})
			if holes.is_empty():
				continue
			var floors: Array = FrameLand.floors_of(holes)
			var bare: PackedFloat32Array = FrameLand.drawn_heights(land, frame, Vector3i.ZERO, shown)
			var kept: PackedFloat32Array = FrameLand.drawn_heights(land, frame, Vector3i.ZERO, shown, floors)
			var count: int = int(e["count"])
			var kinds: PackedByteArray = land.body.slice(int(e["offset"]) + 2 * count, int(e["offset"]) + 3 * count)
			for k: int in range(holes.size()):
				rooms += 1
				var top: float = float((floors[k] as Dictionary)["floor"])
				if highest_in(bare, kinds, e, per, holes[k]["rect"]) > top + 0.01:
					covered_without += 1
				var drawn: float = highest_in(kept, kinds, e, per, holes[k]["rect"])
				if drawn > top + 0.001:
					covered.append("%s %s (land %.2f over its floor)" % [frame, holes[k]["id"], drawn - top])
	print("instance_floors_smoke: frame land over %d frames, %d rooms; %d would be covered by the land without their floors, %d covered %s" % [
		frames, rooms, covered_without, covered.size(), covered.slice(0, 12)])
	check(covered.is_empty(), "No frame land stands over a drawn room's floor: %s" % [covered.slice(0, 12)])

func highest_in(heights: PackedFloat32Array, kinds: PackedByteArray, e: Dictionary, per: int, rect: Rect2) -> float:
	var wide: int = int(e["wide"]) * per
	var deep: int = int(e["deep"]) * per
	var step: float = Grid.SIZE / float(per)
	var west: float = FrameLand.window_x(e, per, Vector3i.ZERO, 0)
	var north: float = FrameLand.window_z(e, per, Vector3i.ZERO, 0)
	var most: float = -INF
	for j: int in range(maxi(ceili((rect.position.y - north) / step - 0.5), 0), mini(floori((rect.end.y - north) / step - 0.5), deep - 1) + 1):
		for i: int in range(maxi(ceili((rect.position.x - west) / step - 0.5), 0), mini(floori((rect.end.x - west) / step - 0.5), wide - 1) + 1):
			var k: int = j * wide + i
			if kinds[k] == FrameLandFile.ROCK or kinds[k] == FrameLandFile.SHELL:
				continue
			most = maxf(most, heights[k])
	return most

func check_land_under_drawn_floors(world: BakedMapLoad.Loaded) -> void:
	var catalogue: MapCatalogue = world.catalogue
	var layout: MapLayout = world.layout
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	if not land.loaded:
		return
	var window := MapWindow.new()
	var per: int = TypedRead.int_of(land.header, "per", 8)
	var frames: int = 0
	var rooms: int = 0
	var shaped: int = 0
	var covered: Array[String] = []
	var made_most: int = 0
	var made_frame: String = ""
	var claims: int = 0
	var lost: Array[String] = []
	var buried: Array[String] = []
	for name: String in TypedRead.dict(land.header, "frames"):
		var frame := StringName(name)
		var e: Dictionary = land.entry(frame)
		frames += 1
		var storeys: Array = e["storeys"]
		for shown: int in range(int(str(storeys[0])), int(str(storeys[1])) + 1):
			var state: Dictionary = InstanceSurround.gather_begin(catalogue, world.overlay, window, frame, shown, "land census")
			InstanceSurround.gather_some(state, -1)
			var known: Dictionary = InstanceSurround.gather_end(state)
			if known.is_empty():
				continue
			var values: Dictionary = known["land"]
			var grounds: Array = values["grounds"]
			var floors: Array = values["floors"]
			claims += check_ground_kept(world, state, floors, lost, buried)
			var started: int = Time.get_ticks_usec()
			var made: Dictionary = FrameLand.make(land, frame, Vector3i.ZERO, grounds, shown, floors)
			var took: int = Time.get_ticks_usec() - started
			if took > made_most:
				made_most = took
				made_frame = "%s storey %d" % [frame, shown]
			var corner := Vector2(FrameLand.window_x(e, per, Vector3i.ZERO, 0), FrameLand.window_z(e, per, Vector3i.ZERO, 0))
			var plates: Dictionary[String, Rect2] = {}
			var columns: Dictionary[Vector2i, PackedVector3Array] = {}
			for id: String in SpaceRead.members_at(layout, frame, shown):
				if layout.frame_of(id) != frame or not catalogue.drawn(id) or BakedRooms.flag(catalogue, id, "bridge") \
						or layout.ground.surfaced(id) or FrameLandFile.sheet_room(layout, id):
					continue
				var rect: Rect2 = SurroundMesh.window_rect(layout.rect_of(id), Vector3i.ZERO)
				plates[id] = rect
				for column: Vector2i in columns_of(rect, corner, per):
					columns[column] = PackedVector3Array()
			var ground: Array = made["ground"]
			var points: PackedVector3Array = ground[0]
			tops_by_column(columns, points, corner, per)
			for id: String in plates:
				rooms += 1
				var relief := PackedFloat32Array()
				var edge := PackedFloat32Array()
				if not layout.ground.relief(id).is_empty():
					var laid: RoomFloor = RoomFloor.of(catalogue, world.overlay, id, WayKnowledge.new())
					relief = laid.facts.relief
					edge = laid.facts.land_edge
				shaped += 0 if relief.is_empty() else 1
				var level: float = RectIndex.room_transform(layout, id, frame, Vector3i.ZERO).origin.y
				var most: float = land_over(plates[id], level, relief, edge, columns, corner, per)
				if most > 0.001:
					covered.append("%s %s (land %.2f over its drawn floor)" % [frame, id, most])
	window.free()
	print("instance_floors_smoke: land as drawn over %d frames, %d rooms (%d with relief), %d covered %s; the longest land %s, %.0f ms" % [
		frames, rooms, shaped, covered.size(), covered.slice(0, 12), made_frame, made_most / 1000.0])
	check(rooms > 0, "Some frame with a land draws a room's floor")
	check(covered.is_empty(), "No frame land as drawn stands over a room's floor as drawn: %s" % [covered.slice(0, 12)])
	print("instance_floors_smoke: %d claimed cells cut from a frame's land; %d rooms and claimed cells lose their ground %s; %d claimed cells stand under land %s" % [
		claims, lost.size(), lost.slice(0, 12), buried.size(), buried.slice(0, 12)])
	check(claims > 0, "Some frame with a land has a space's claimed cells cut from it")
	check(lost.is_empty(), "A room or claimed cell on the land loses no more than a step of the land under its floor, unless something lower stands there: %s" % [lost.slice(0, 12)])
	check(buried.is_empty(), "The land under a claimed cell is cut to the height its space stands at: %s" % [buried.slice(0, 12)])

func check_ground_kept(world: BakedMapLoad.Loaded, state: Dictionary, floors: Array, lost: Array[String], buried: Array[String]) -> int:
	var catalogue: MapCatalogue = world.catalogue
	var layout: MapLayout = world.layout
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	var frame: StringName = state["space"]
	var shown: int = state["storey"]
	var e: Dictionary = land.entry(frame)
	var per: int = TypedRead.int_of(land.header, "per", 8)
	var size: Vector2i = Vector2i(TypedRead.int_of(e, "wide", 0), TypedRead.int_of(e, "deep", 0)) * per
	var corner := Vector2(FrameLand.window_x(e, per, Vector3i.ZERO, 0), FrameLand.window_z(e, per, Vector3i.ZERO, 0))
	var stands: Array[Dictionary] = []
	for id: String in SpaceRead.members_at(layout, frame, shown):
		if layout.frame_of(id) != frame or not catalogue.drawn(id) or BakedRooms.flag(catalogue, id, "bridge"):
			continue
		var floor: float = RectIndex.room_transform(layout, id, frame, Vector3i.ZERO).origin.y
		var relief: PackedFloat32Array = RoomFloor.of(catalogue, world.overlay, id, WayKnowledge.new()).facts.relief \
			if not layout.ground.relief(id).is_empty() else PackedFloat32Array()
		for height: float in relief:
			floor = minf(floor, RectIndex.room_transform(layout, id, frame, Vector3i.ZERO).origin.y + height)
		stands.append({"name": id, "rect": SurroundMesh.window_rect(layout.rect_of(id), Vector3i.ZERO), "floor": floor, "claimed": false})
	var claimed: Dictionary = SpaceRead.footprints(layout, frame)
	var claims: int = 0
	for cell: Vector3i in claimed:
		var space := StringName(str(claimed[cell]))
		if cell.z != shown or not DiscoveryPolicy.of(catalogue).space_drawn(catalogue, space) or SpaceRead.is_ship(layout, space):
			continue
		for cut: Rect2 in InstanceSurround.claimed_cut(layout, frame, cell, space, state["inside"], state["left"]):
			claims += 1
			stands.append({"name": str(space), "rect": SurroundMesh.window_rect(cut, Vector3i.ZERO),
				"floor": RectIndex.footprint_transform(layout, space).origin.y, "claimed": true})
	var lowest: Dictionary[int, float] = {}
	for thing: Dictionary in stands:
		for column: Vector2i in columns_of(thing["rect"], corner, per):
			var k: int = column.y * size.x + column.x
			lowest[k] = minf(lowest.get(k, INF), float(str(thing["floor"])))
	for found: Dictionary in floors:
		if found.has("behind"):
			for column: Vector2i in columns_of((found["rect"] as Rect2).grow(Grid.SIZE / per), corner, per):
				var k: int = column.y * size.x + column.x
				lowest[k] = minf(lowest.get(k, INF), float(str(found["floor"])))
	var baked: PackedFloat32Array = FrameLand.drawn_heights(land, frame, Vector3i.ZERO, shown)
	var kept: PackedFloat32Array = FrameLand.drawn_heights(land, frame, Vector3i.ZERO, shown, floors)
	for thing: Dictionary in stands:
		var rect: Rect2 = thing["rect"]
		var floor: float = thing["floor"]
		var fall: float = 0.0
		var over: float = 0.0
		for column: Vector2i in columns_of(rect, corner, per):
			if not Rect2i(Vector2i.ZERO, size).has_point(column) or not rect.has_point(corner + (Vector2(column) + Vector2.ONE * 0.5) * Grid.SIZE / per):
				continue
			var k: int = column.y * size.x + column.x
			over = maxf(over, kept[k] - floor)
			if baked[k] >= floor - GROUND_STEP and lowest[k] >= floor - 0.01:
				fall = maxf(fall, minf(baked[k], floor) - kept[k])
		if fall > GROUND_STEP:
			lost.append("%s storey %d %s (%.2f of its land gone)" % [frame, shown, thing["name"], fall])
		if over > 0.01 and bool(thing["claimed"]):
			buried.append("%s storey %d %s (land %.2f over its floor)" % [frame, shown, thing["name"], over])
	return claims

func columns_of(area: Rect2, corner: Vector2, per: int) -> Array[Vector2i]:
	var from := Vector2i(((area.position - corner) * per / Grid.SIZE + Vector2.ONE * 0.001).floor())
	var to := Vector2i(((area.end - corner) * per / Grid.SIZE - Vector2.ONE * 0.001).ceil())
	var found: Array[Vector2i] = []
	for j: int in range(from.y, to.y):
		for i: int in range(from.x, to.x):
			found.append(Vector2i(i, j))
	return found

func tops_by_column(columns: Dictionary[Vector2i, PackedVector3Array], points: PackedVector3Array, corner: Vector2, per: int) -> void:
	for k: int in range(0, points.size(), 3):
		var a := Vector2(points[k].x, points[k].z)
		var b := Vector2(points[k + 1].x, points[k + 1].z)
		var c := Vector2(points[k + 2].x, points[k + 2].z)
		var area := Rect2(a, Vector2.ZERO).expand(b).expand(c)
		if absf((b - a).cross(c - a)) < 0.001 or area.size.x > Grid.SIZE or area.size.y > Grid.SIZE:
			continue
		for column: Vector2i in columns_of(area, corner, per):
			if columns.has(column):
				columns[column].append_array(points.slice(k, k + 3))

func land_over(rect: Rect2, level: float, relief: PackedFloat32Array, edge: PackedFloat32Array, columns: Dictionary[Vector2i, PackedVector3Array],
		corner: Vector2, per: int) -> float:
	var steps := Vector2i((rect.size * 0.5).ceil()) + Vector2i.ONE
	if not relief.is_empty():
		steps = steps.maxi(16)
	var heights: Dictionary = {}
	var most: float = -INF
	for j: int in range(steps.y + 1):
		for i: int in range(steps.x + 1):
			var share := (Vector2(i, j) / Vector2(steps)).clampf(0.002, 0.998)
			var at := rect.position + rect.size * share
			var floor: float = level
			if not relief.is_empty():
				floor += SoilSkirt.drawn(relief, edge, heights, (share - Vector2.ONE * 0.5) * Grid.SIZE)
			var column := Vector2i(((at - corner) * per / Grid.SIZE).floor())
			var tops: PackedVector3Array = columns.get(column, PackedVector3Array())
			for k: int in range(0, tops.size(), 3):
				var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(at.x, 1000.0, at.y), Vector3.DOWN, tops[k], tops[k + 1], tops[k + 2])
				if hit is Vector3:
					var top: Vector3 = hit
					most = maxf(most, top.y - floor)
	return most

func check_water_rooms(catalogue: MapCatalogue, layout: MapLayout) -> void:
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	if not land.loaded:
		return
	var water_rooms: int = 0
	var sheet_rooms: int = 0
	var lost_without: int = 0
	var wrong: Array[String] = []
	for id: String in catalogue.room_table.ids():
		var frame: StringName = layout.frame_of(id)
		if frame == MapLayout.WORLD or not land.has_frame(frame) or catalogue.layout.ground.ground_type(id) < GroundKinds.TYPES["WATER"]:
			continue
		water_rooms += 1
		var rect: Rect2 = layout.rect_of(id)
		var body: Dictionary = land.body_at(frame, rect.position + rect.size * 0.5)
		var own: bool = (body.get("rooms", []) as Array).has(id)
		if not body.is_empty() and not own:
			lost_without += 1
		if not FrameLandFile.sheet_room(layout, id):
			continue
		sheet_rooms += 1
		var floor: float = RectIndex.room_transform(layout, id, frame, Vector3i.ZERO).origin.y
		if not own or absf(float(body.get("level", 0.0)) - floor) > WATER_OFF:
			wrong.append("%s %s (body %s level %.2f, floor %.2f)" % [id, catalogue.room_table.name_of(id), body.get("id", "-"),
				float(body.get("level", NAN)), floor])
	print("instance_floors_smoke: %d rooms of water in frames with a land, %d drawn by their body's sheet; %d would have neither floor nor water by the old rule, %d wrong %s" % [
		water_rooms, sheet_rooms, lost_without, wrong.size(), wrong.slice(0, 12)])
	check(wrong.is_empty(), "A room of water whose own floor the land hides stands in its own body, its sheet at its floor: %s" % [wrong.slice(0, 12)])
