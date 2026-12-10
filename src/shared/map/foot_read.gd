class_name FootRead
extends RefCounted


const RIM_STEPS: int = 16

static func beside_rooms(layout: MapLayout, cells: Array, frame: StringName = MapLayout.WORLD) -> Array:
	var beside: Array = []
	for cell: Vector3i in cells:
		var sides: Array = []
		for side: int in range(4):
			sides.append(PackedStringArray(layout.rooms_at(frame, cell + Grid.OFFSETS[side])))
		beside.append(sides)
	return beside

static func record(layout: MapLayout, space: StringName) -> Dictionary:
	var found: Variant = layout.space_grounds.get(str(space))
	return found if found is Dictionary else {}

static func cuts_land(layout: MapLayout, space: StringName) -> bool:
	return str(layout.space(space).get("footing", "")) == "cut"

static func blends_with_land(layout: MapLayout, space: StringName) -> bool:
	var space_record: Dictionary = layout.space(space)
	return layout.has_land() and not space_record.is_empty() and str(space_record.get("display", "")) != "miniature" \
		and not cuts_land(layout, space) and not bool(space_record.get("inside", true)) and not space_record.has("cells") \
		and StringName(str(space_record.get("parent", MapLayout.WORLD))) == MapLayout.WORLD

static func stated_ground(space_record: Dictionary) -> bool:
	return not str((space_record.get("entry", {}) as Dictionary).get("ground", "")).is_empty()

static func ground_terrain(catalogue: MapCatalogue, space_record: Dictionary, outside: String) -> String:
	if stated_ground(space_record):
		return str((space_record["entry"] as Dictionary)["ground"])
	return catalogue.field(outside, "terrain", "FIELD")

static func footprint_rect(layout: MapLayout, space: StringName) -> Rect2:
	var fit: Dictionary = layout.space(space).get("front_fit", {})
	var half: Vector2 = (fit.get("size", Vector2.ZERO) as Vector2) * 0.5
	return Rect2((fit.get("at", Vector2.ZERO) as Vector2) - half, half * 2.0)

static func cut_feet_near(layout: MapLayout, cell: Vector3i) -> Array[Rect2]:
	var near: Array[Rect2] = []
	if not layout.has_meta(GroundKinds.CUT_FEET_META):
		var feet: Array[Rect2] = []
		for space: StringName in SpaceRead.space_ids(layout):
			if cuts_land(layout, space) and StringName(str(layout.space(space).get("parent", MapLayout.WORLD))) == MapLayout.WORLD:
				feet.append(footprint_rect(layout, space))
		layout.set_meta(GroundKinds.CUT_FEET_META, feet)
	var around := Rect2(cell.x - 1.5, cell.y - 1.5, 3.0, 3.0)
	for foot: Rect2 in layout.get_meta(GroundKinds.CUT_FEET_META) as Array[Rect2]:
		if foot.size != Vector2.ZERO and around.intersects(foot):
			near.append(foot)
	return near

static func stands_on_land(layout: MapLayout, space: StringName) -> bool:
	return bool(record(layout, space).get("on", false))

static func ground_cells(layout: MapLayout, space: StringName, cells: Array) -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	if str(layout.space(space).get("display", "")) != "miniature":
		found.assign(cells)
		return found
	var taken: Array = record(layout, space).get("taken", [])
	for cell: Vector3i in cells:
		if taken.has(Vector2i(cell.x, cell.y)):
			found.append(cell)
	return found

static func land_owns_foot(layout: MapLayout, space: StringName, cells: Array) -> bool:
	var own: Dictionary = record(layout, space)
	if layout.ground == null or not layout.ground.owns_any() or not bool(own.get("may_own", false)):
		return false
	if bool(own.get("apart", false)):
		return true
	var asked: Array = cells.duplicate()
	if asked.is_empty():
		var claimed: Dictionary = SpaceRead.footprints(layout, MapLayout.WORLD)
		for cell: Variant in claimed:
			if StringName(str(claimed[cell])) == space:
				asked.append(cell)
	if asked.is_empty():
		return false
	for cell: Vector3i in asked:
		if cell.z != 0 or not layout.ground.owns(Vector2i(cell.x, cell.y)):
			return false
	return true

static func under_land(layout: MapLayout, space: StringName, cells: Array) -> bool:
	if not layout.miniature_space(space) or layout.ground == null or not layout.ground.has_land():
		return false
	var entrance: int = int(layout.space(space).get("front_level", 0))
	var floor_y: float = (layout.frame_transform(space) * Vector3(0.0, RectIndex.units(Vector3i(0, 0, entrance)).y, 0.0)).y
	for cell: Vector3i in cells:
		for j: int in range(5):
			for i: int in range(5):
				var land: float = layout.ground.land_at_point((cell.x - 0.5 + i * 0.25) * Grid.SIZE, -(cell.y - 0.5 + j * 0.25) * Grid.SIZE)
				if land - ReliefMaths.LAND_UNDER - floor_y > Grid.LEVEL_HEIGHT:
					return true
	return false

static func rim(layout: MapLayout, space: StringName, cell: Vector3i) -> Dictionary:
	var cells: Variant = record(layout, space).get("rim")
	if not cells is Dictionary:
		return {}
	var found: Variant = (cells as Dictionary).get(cell)
	return found if found is Dictionary else {}
