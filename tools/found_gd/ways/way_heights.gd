class_name WayHeights
extends RefCounted

const FOOT_BY: String = WayShape.FOOT_BY
const REACH_BY: String = "reach_by"
const REACH: String = WayShape.REACH
const BY_PAIR: String = "pair"
const BY_STOREY: String = "storey"
const BY_SHELL: String = "shell"
const BY_LAND: String = WayShape.FOOT_LAND
const BY_PLANE: String = "plane"
const BY_SPOT: String = "spot"
const BY_HAND: String = "hand"
const SEATED_BY: String = "seated_by"
const SAMPLES: int = 5
const LAND_KINDS: Array[String] = ["hole", "trapdoor", "ladder", "rope", "rope_ladder", "stairs", "winding"]
const LEAST: float = 0.3
const MOST_STOREYS: float = 2.0

static func drawn(anchor: Dictionary) -> bool:
	return not anchor.is_empty() and anchor.has("way") and not WayShape.arrow_only(anchor) and not anchor.has("ground_way")

static func into_rules(catalogue: MapCatalogue, id: String, ways: Dictionary, far_ways: Callable) -> void:
	var anchors: Callable = func(room: String, direction: String) -> Dictionary:
		return ways.get(direction, {}) if room == id else far_ways.call(room, direction)
	for direction: String in ways.keys():
		var row: Dictionary = row_of(catalogue, id, direction, anchors)
		if not row.is_empty():
			var held: Dictionary = (ways[direction] as Dictionary).duplicate()
			held.merge(row, true)
			ways[direction] = held

static func row_of(catalogue: MapCatalogue, id: String, direction: String, anchors: Callable) -> Dictionary:
	var anchor: Dictionary = anchors.call(id, direction)
	if not drawn(anchor):
		return {}
	var layout: MapLayout = catalogue.layout
	var frame: StringName = layout.frame_of(id)
	var near: Dictionary = foot(layout, id, direction, anchor, frame)
	var row: Dictionary = {FOOT_BY: near["by"]}
	if near["by"] != BY_SPOT:
		row[WayShape.FLOOR_RISE] = snappedf(float(near["rise"]), 0.01)
	var far: String = RoomWays.far_end(catalogue, id, direction)
	var length: float = NAN
	if catalogue.room_table.has(far) and related(layout, frame, layout.frame_of(far)):
		var back: String = "down" if direction == "up" else "up"
		var there: Dictionary = foot(layout, far, back, anchors.call(far, back), frame)
		var climb: float = float(there["y"]) - float(near["y"])
		length = climb if direction == "up" else -climb
	if str(anchor.get("placed_by", "")) == BY_HAND and anchor.has(REACH) and str(anchor.get(REACH_BY, BY_HAND)) == BY_HAND:
		row[REACH] = snappedf(float(anchor[REACH]), 0.01)
		row[REACH_BY] = BY_HAND
	elif is_finite(length) and length >= LEAST and length <= Grid.LEVEL_HEIGHT * MOST_STOREYS:
		row[REACH] = snappedf(length, 0.01)
		row[REACH_BY] = BY_PAIR
	else:
		row[REACH] = snappedf(WayShape.reach(direction), 0.01)
		row[REACH_BY] = BY_STOREY
	return row

static func related(layout: MapLayout, a: StringName, b: StringName) -> bool:
	return a == b or seated_in(layout, a, b) or seated_in(layout, b, a)

static func seated_in(layout: MapLayout, inner: StringName, outer: StringName) -> bool:
	var up: StringName = inner
	var steps: int = 0
	while layout.frames.spaces.has(up) and steps < 64:
		up = layout.frames.spaces[up]["parent"]
		if up == outer:
			return true
		steps += 1
	return false

static func foot(layout: MapLayout, id: String, direction: String, anchor: Dictionary, frame: StringName) -> Dictionary:
	var own: StringName = layout.frame_of(id)
	var local: Transform3D = RectIndex.room_transform(layout, id, own)
	var spot := Vector3(WayShape.point(anchor).x, 0.0, WayShape.point(anchor).z) if anchor.has("at") else Vector3.ZERO
	var rise: float = 0.0
	var by: String = BY_PLANE
	var at: Array = anchor.get("at", [])
	if at.size() > 2:
		rise = float(at[2])
		by = BY_SPOT
	elif anchor.has(WayShape.FLOOR_RISE) and str(anchor.get(SEATED_BY, "")) == BY_SHELL:
		rise = float(anchor[WayShape.FLOOR_RISE])
		by = BY_SHELL
	elif on_land(direction, anchor):
		var low: float = lowest_ground(layout.catalogue(), id, direction, anchor)
		if is_finite(low):
			rise = low - WayShape.point(anchor).y
			by = BY_LAND
	var placed: Vector3 = RectIndex.frame_in(layout, own, frame) * (local * (spot + Vector3.UP * rise))
	return {"y": placed.y, "rise": rise, "by": by}

static func on_land(direction: String, anchor: Dictionary) -> bool:
	var stands: bool = str(anchor.get("way", "")) in LAND_KINDS or str(anchor.get("small_kind", "")) == "slope"
	return direction == "down" and stands and not WayShape.arrow_only(anchor)

static func lowest_ground(catalogue: MapCatalogue, id: String, direction: String, anchor: Dictionary) -> float:
	var ground: GroundHeight = catalogue.layout.ground
	if ground.relief(id).is_empty():
		return INF
	var low: float = INF
	for point: Vector3 in samples(direction, anchor):
		var y: float = ground.drawn_floor(id, point)
		if is_nan(y):
			return INF
		low = minf(low, y)
	return low

static func samples(direction: String, anchor: Dictionary) -> Array[Vector3]:
	var cut: Rect2 = WayShape.hole(anchor) if direction == "down" else WayShape.footprint(anchor)
	var points: Array[Vector3] = []
	for i: int in range(SAMPLES):
		for j: int in range(SAMPLES):
			points.append(WayShape.in_room(direction, anchor, Vector3(cut.position.x + cut.size.x * i / (SAMPLES - 1.0), 0.0,
				cut.position.y + cut.size.y * j / (SAMPLES - 1.0))))
	return points
