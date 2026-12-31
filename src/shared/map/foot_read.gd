class_name FootRead
extends RefCounted
const LapSpy_foot_read = preload("res://tools/lap_spy.gd")


const RIM_STEPS: int = 16

static func beside_rooms(layout: MapLayout, cells: Array, frame: StringName = MapLayout.WORLD) -> Array:
	LapSpy_foot_read.lap("foot_read:8")
	var beside: Array = []
	LapSpy_foot_read.lap("foot_read:9")
	for cell: Vector3i in cells:
		LapSpy_foot_read.lap("foot_read:10")
		var sides: Array = []
		LapSpy_foot_read.lap("foot_read:11")
		for side: int in range(4):
			LapSpy_foot_read.lap("foot_read:12")
			sides.append(PackedStringArray(layout.rooms_at(frame, cell + Grid.OFFSETS[side])))
		LapSpy_foot_read.lap("foot_read:13")
		beside.append(sides)
	LapSpy_foot_read.lap("foot_read:14")
	return beside

static func record(layout: MapLayout, space: StringName) -> Dictionary:
	LapSpy_foot_read.lap("foot_read:17")
	var found: Variant = layout.space_grounds.get(str(space))
	LapSpy_foot_read.lap("foot_read:18")
	return found if found is Dictionary else {}

static func cuts_land(layout: MapLayout, space: StringName) -> bool:
	LapSpy_foot_read.lap("foot_read:21")
	return str(layout.space(space).get("footing", "")) == "cut"

static func blends_with_land(layout: MapLayout, space: StringName) -> bool:
	LapSpy_foot_read.lap("foot_read:24")
	var space_record: Dictionary = layout.space(space)
	LapSpy_foot_read.lap("foot_read:25")
	return layout.has_land() and not space_record.is_empty() and str(space_record.get("display", "")) != "miniature" \
		and not cuts_land(layout, space) and not bool(space_record.get("inside", true)) and not space_record.has("cells") \
		and StringName(str(space_record.get("parent", MapLayout.WORLD))) == MapLayout.WORLD

static func stated_ground(space_record: Dictionary) -> bool:
	LapSpy_foot_read.lap("foot_read:30")
	return not str((space_record.get("entry", {}) as Dictionary).get("ground", "")).is_empty()

static func ground_terrain(catalogue: MapCatalogue, space_record: Dictionary, outside: String) -> String:
	LapSpy_foot_read.lap("foot_read:33")
	if stated_ground(space_record):
		LapSpy_foot_read.lap("foot_read:34")
		return str((space_record["entry"] as Dictionary)["ground"])
	LapSpy_foot_read.lap("foot_read:35")
	return catalogue.field(outside, "terrain", "FIELD")

static func footprint_rect(layout: MapLayout, space: StringName) -> Rect2:
	LapSpy_foot_read.lap("foot_read:38")
	var fit: Dictionary = layout.space(space).get("front_fit", {})
	LapSpy_foot_read.lap("foot_read:39")
	var half: Vector2 = (fit.get("size", Vector2.ZERO) as Vector2) * 0.5
	LapSpy_foot_read.lap("foot_read:40")
	return Rect2((fit.get("at", Vector2.ZERO) as Vector2) - half, half * 2.0)

static func cut_feet_near(layout: MapLayout, cell: Vector3i) -> Array[Rect2]:
	LapSpy_foot_read.lap("foot_read:43")
	var near: Array[Rect2] = []
	LapSpy_foot_read.lap("foot_read:44")
	if not layout.has_meta(GroundKinds.CUT_FEET_META):
		LapSpy_foot_read.lap("foot_read:45")
		var feet: Array[Rect2] = []
		LapSpy_foot_read.lap("foot_read:46")
		for space: StringName in SpaceRead.space_ids(layout):
			LapSpy_foot_read.lap("foot_read:47")
			if cuts_land(layout, space) and StringName(str(layout.space(space).get("parent", MapLayout.WORLD))) == MapLayout.WORLD:
				LapSpy_foot_read.lap("foot_read:48")
				feet.append(footprint_rect(layout, space))
		LapSpy_foot_read.lap("foot_read:49")
		layout.set_meta(GroundKinds.CUT_FEET_META, feet)
	LapSpy_foot_read.lap("foot_read:50")
	var around := Rect2(cell.x - 1.5, cell.y - 1.5, 3.0, 3.0)
	LapSpy_foot_read.lap("foot_read:51")
	for foot: Rect2 in layout.get_meta(GroundKinds.CUT_FEET_META) as Array[Rect2]:
		LapSpy_foot_read.lap("foot_read:52")
		if foot.size != Vector2.ZERO and around.intersects(foot):
			LapSpy_foot_read.lap("foot_read:53")
			near.append(foot)
	LapSpy_foot_read.lap("foot_read:54")
	return near

static func stands_on_land(layout: MapLayout, space: StringName) -> bool:
	LapSpy_foot_read.lap("foot_read:57")
	return bool(record(layout, space).get("on", false))

static func ground_cells(layout: MapLayout, space: StringName, cells: Array) -> Array[Vector3i]:
	LapSpy_foot_read.lap("foot_read:60")
	var found: Array[Vector3i] = []
	LapSpy_foot_read.lap("foot_read:61")
	if str(layout.space(space).get("display", "")) != "miniature":
		LapSpy_foot_read.lap("foot_read:62")
		found.assign(cells)
		LapSpy_foot_read.lap("foot_read:63")
		return found
	LapSpy_foot_read.lap("foot_read:64")
	var taken: Array = record(layout, space).get("taken", [])
	LapSpy_foot_read.lap("foot_read:65")
	for cell: Vector3i in cells:
		LapSpy_foot_read.lap("foot_read:66")
		if taken.has(Vector2i(cell.x, cell.y)):
			LapSpy_foot_read.lap("foot_read:67")
			found.append(cell)
	LapSpy_foot_read.lap("foot_read:68")
	return found

static func land_owns_foot(layout: MapLayout, space: StringName, cells: Array) -> bool:
	LapSpy_foot_read.lap("foot_read:71")
	var own: Dictionary = record(layout, space)
	LapSpy_foot_read.lap("foot_read:72")
	if layout.ground == null or not layout.ground.owns_any() or not bool(own.get("may_own", false)):
		LapSpy_foot_read.lap("foot_read:73")
		return false
	LapSpy_foot_read.lap("foot_read:74")
	if bool(own.get("apart", false)):
		LapSpy_foot_read.lap("foot_read:75")
		return true
	LapSpy_foot_read.lap("foot_read:76")
	var asked: Array = cells.duplicate()
	LapSpy_foot_read.lap("foot_read:77")
	if asked.is_empty():
		LapSpy_foot_read.lap("foot_read:78")
		var claimed: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
		LapSpy_foot_read.lap("foot_read:79")
		for cell: Variant in claimed:
			LapSpy_foot_read.lap("foot_read:80")
			if StringName(str(claimed[cell])) == space:
				LapSpy_foot_read.lap("foot_read:81")
				asked.append(cell)
	LapSpy_foot_read.lap("foot_read:82")
	if asked.is_empty():
		LapSpy_foot_read.lap("foot_read:83")
		return false
	LapSpy_foot_read.lap("foot_read:84")
	for cell: Vector3i in asked:
		LapSpy_foot_read.lap("foot_read:85")
		if cell.z != 0 or not layout.ground.owns(Vector2i(cell.x, cell.y)):
			LapSpy_foot_read.lap("foot_read:86")
			return false
	LapSpy_foot_read.lap("foot_read:87")
	return true

static func under_land(layout: MapLayout, space: StringName, cells: Array) -> bool:
	LapSpy_foot_read.lap("foot_read:90")
	if not layout.miniature_space(space) or layout.ground == null or not layout.ground.has_land():
		LapSpy_foot_read.lap("foot_read:91")
		return false
	LapSpy_foot_read.lap("foot_read:92")
	var entrance: int = int(layout.space(space).get("front_level", 0))
	LapSpy_foot_read.lap("foot_read:93")
	var floor_y: float = (layout.frame_transform(space) * Vector3(0.0, RectIndex.units(Vector3i(0, 0, entrance)).y, 0.0)).y
	LapSpy_foot_read.lap("foot_read:94")
	for cell: Vector3i in cells:
		LapSpy_foot_read.lap("foot_read:95")
		for j: int in range(5):
			LapSpy_foot_read.lap("foot_read:96")
			for i: int in range(5):
				LapSpy_foot_read.lap("foot_read:97")
				var land: float = layout.ground.land_at_point((cell.x - 0.5 + i * 0.25) * Grid.SIZE, -(cell.y - 0.5 + j * 0.25) * Grid.SIZE)
				LapSpy_foot_read.lap("foot_read:98")
				if land - SurfaceRank.LAND_UNDER - floor_y > Grid.LEVEL_HEIGHT:
					LapSpy_foot_read.lap("foot_read:99")
					return true
	LapSpy_foot_read.lap("foot_read:100")
	return false

static func rim(layout: MapLayout, space: StringName, cell: Vector3i) -> Dictionary:
	LapSpy_foot_read.lap("foot_read:103")
	var cells: Variant = record(layout, space).get("rim")
	LapSpy_foot_read.lap("foot_read:104")
	if not cells is Dictionary:
		LapSpy_foot_read.lap("foot_read:105")
		return {}
	LapSpy_foot_read.lap("foot_read:106")
	var found: Variant = (cells as Dictionary).get(cell)
	LapSpy_foot_read.lap("foot_read:107")
	return found if found is Dictionary else {}
