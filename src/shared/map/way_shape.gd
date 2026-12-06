class_name WayShape
extends RefCounted

const TABLE: String = "res://data/props/way_shapes.json"

const FLOOR_RISE: String = "floor_rise"

const FINISH_NATURAL: String = "natural"

const FINISH_ROUGH: String = "rough"

const FINISHED: String = "finished"

static var KINDS: Array[String] = []
static var CLIMBED: Array[String] = []
static var TITLES: Dictionary = {}
static var SIZES: Dictionary = {}
static var WATER_TERRAINS: Array[String] = []
static var BUILT_SPACES: Array[String] = []
static var TRAIL: Dictionary = {}
static var EXITS: Dictionary = {}
static var STAIRWELL: Dictionary = {}
static var HOLE: Rect2
static var CLIMB_FACING: Vector3
static var HOLES: Dictionary = {}
static var STANDS: Dictionary = {}
static var HATCHES: Dictionary = {}
static var WALL_KIT: float
static var WALL_NATURAL: float
static var WALL_CANOPY: float
static var WALL_OPEN: float
static var SEAM_AT: float
static var SEAM_HALF: float
static var SEAM_DEPTH: float
static var MOUTH: float
static var EMERGE_CLIMB: float
static var EMERGE_WALK: float
static var LONGEST_STEP: float
static var TOP_GAP: float
static var OPENING_MARGIN: float
static var WAY_STEP: float
static var WAY_MOST: float
static var DECK_WIDTH: float
static var HOLE_RIM: float
static var WINDING_STEPS: int
static var LADDER_LEAN: float
static var WIDTH: float
static var MODEL_WIDEST: float
static var STAIR_MOST: float
static var PATH_GRADE: float
static var LEDGE_INTO: float
static var LEAST_REACH: float
static var FLAT_CLIMB: float
static var WINDING_RADIUS: float
static var WALK_DOWN_START: float

static func _static_init() -> void:
	var table: Dictionary = JsonFile.read(TABLE)
	var numbers: Dictionary = table["numbers"]
	KINDS.assign(table["kinds"])
	CLIMBED.assign(table["climbed"])
	WATER_TERRAINS = Vocab.terrain("water_and_under")
	BUILT_SPACES.assign(table["built_spaces"])
	TITLES = table["titles"]
	TRAIL = table["trail"]
	EXITS = table["exits"]
	HOLES = table["holes"]
	STANDS = table["stands"]
	HATCHES = table["hatches"]
	for kind: String in table["sizes"]:
		SIZES[kind] = pair(table["sizes"][kind])
	for direction: String in table["stairwell"]:
		STAIRWELL[direction] = rect(table["stairwell"][direction])
	HOLE = rect(table["hole"])
	CLIMB_FACING = Vector3(float(table["climb_facing"][0]), float(table["climb_facing"][1]), float(table["climb_facing"][2]))
	WALL_KIT = float(numbers["wall_kit"])
	WALL_NATURAL = float(numbers["wall_natural"])
	WALL_CANOPY = float(numbers["wall_canopy"])
	WALL_OPEN = float(numbers["wall_open"])
	SEAM_AT = float(numbers["seam_at"])
	SEAM_HALF = float(numbers["seam_half"])
	SEAM_DEPTH = float(numbers["seam_depth"])
	MOUTH = float(numbers["mouth"])
	EMERGE_CLIMB = float(numbers["emerge_climb"])
	EMERGE_WALK = float(numbers["emerge_walk"])
	LONGEST_STEP = float(numbers["longest_step"])
	TOP_GAP = float(numbers["top_gap"])
	OPENING_MARGIN = float(numbers["opening_margin"])
	WAY_STEP = float(numbers["way_step"])
	WAY_MOST = float(numbers["way_most"])
	DECK_WIDTH = float(numbers["deck_width"])
	HOLE_RIM = float(numbers["hole_rim"])
	WINDING_STEPS = int(numbers["winding_steps"])
	LADDER_LEAN = float(numbers["ladder_lean"])
	WIDTH = float(numbers["width"])
	MODEL_WIDEST = float(numbers["model_widest"])
	STAIR_MOST = Grid.LEVEL_HEIGHT * float(numbers["stair_most_storeys"])
	PATH_GRADE = float(numbers["path_grade"])
	LEDGE_INTO = float(numbers["ledge_into"])
	LEAST_REACH = float(numbers["least_reach"])
	FLAT_CLIMB = float(numbers["flat_climb"])
	WINDING_RADIUS = float(table["routes"]["winding_radius"])
	WALK_DOWN_START = float(table["routes"]["walk_down_start"])
	for names: Array in [KINDS, CLIMBED, WATER_TERRAINS, BUILT_SPACES]:
		names.make_read_only()
	for rows: Dictionary in [TITLES, TRAIL, EXITS, HOLES, STANDS, HATCHES, SIZES, STAIRWELL]:
		rows.make_read_only()

static func pair(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))

static func rect(values: Array) -> Rect2:
	return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))

static func way_seconds(on_way: float, duration: float) -> float:
	return clampf(duration * (1.0 + maxf(on_way, 0.0) / WAY_STEP), duration, maxf(duration, WAY_MOST))

static func arrow_only(anchor: Dictionary) -> bool:
	return str(anchor.get("facing_way", "")) == "arrow"

static func reach_of(anchor: Dictionary, direction: String) -> float:
	var whole: float = maxf(float(anchor["reach"]), LEAST_REACH) if anchor.has("reach") else reach(direction)
	return maxf(whole - float(anchor.get(FLOOR_RISE, 0.0)), LEAST_REACH)

static func top_of(anchor: Dictionary, direction: String) -> float:
	return float(anchor.get(FLOOR_RISE, 0.0)) + reach_of(anchor, direction)

static func climb_facing(anchor: Dictionary, direction: String) -> Vector3:
	if not anchor.has("ground_route"):
		return CLIMB_FACING
	var route_points: PackedVector3Array = anchor["ground_route"]
	if route_points.size() < 2:
		return CLIMB_FACING
	var low: Vector3 = route_points[0]
	var high: Vector3 = route_points[0]
	for p: Vector3 in route_points:
		if p.y < low.y:
			low = p
		if p.y > high.y:
			high = p
	var uphill := Vector3(high.x - low.x, 0.0, high.z - low.z)
	if uphill.length() < FLAT_CLIMB:
		return CLIMB_FACING
	return (Basis(Vector3.UP, exit_turn(direction, anchor)).inverse() * uphill).normalized()

static func size_of(anchor: Dictionary) -> Vector2:
	var size: Array = anchor.get("size", [])
	if size.size() == 2:
		return Vector2(float(size[0]), float(size[1]))
	return SIZES.get(str(anchor.get("way", "stairs")), SIZES["stairs"])

static func footprint(anchor: Dictionary) -> Rect2:
	var size: Vector2 = size_of(anchor)
	return Rect2(-size / 2.0, size)

static func hole(anchor: Dictionary) -> Rect2:
	var size: Vector2 = size_of(anchor)
	var back: float = size.y / 2.0
	var row: Dictionary = HOLES.get(str(anchor.get("way", "")), {})
	match str(row.get("cut", "whole")):
		"back":
			return Rect2(float(row["x"]), back - float(row["from_back"]), float(row["width"]), float(row["depth"]))
		"sides":
			return Rect2(-size.x / 2.0 + float(row["side"]), back - float(row["from_back"]), size.x - float(row["side"]) * 2.0,
				float(row["depth"]))
		"middle":
			var cut := Vector2(minf(size.x - HOLE_RIM, float(row["most"])), minf(size.y - HOLE_RIM, float(row["most"])))
			return Rect2(-cut / 2.0, cut)
		"rect":
			return rect(row["rect"])
		"front":
			return Rect2(-size.x / 2.0, -back + float(row["front"]), size.x, size.y - float(row["front"]))
		"none":
			return Rect2()
	return Rect2(-size / 2.0, size)

static func opening(anchor: Dictionary) -> Vector3:
	var middle: Vector3 = hatch(anchor, "down")["center"]
	return Vector3(middle.x, 0.0, middle.z)

static func mouth(anchor: Dictionary) -> Vector3:
	return Vector3(0.0, 0.0, -size_of(anchor).y / 2.0 - MOUTH)

static func in_room(direction: String, anchor: Dictionary, local: Vector3) -> Vector3:
	return point(anchor) + Basis(Vector3.UP, exit_turn(direction, anchor)) * local

static func stand(anchor: Dictionary, direction: String) -> Vector2:
	var rows: Dictionary = STANDS.get(str(anchor.get("way", "")), {})
	if rows.is_empty():
		return Vector2.ZERO
	var row: Dictionary = rows["up" if direction == "up" else "down"]
	var along: float = size_of(anchor).y / 2.0 if row["from"] is String else float(row["from"])
	for less: Variant in row["less"]:
		along -= float(less["ladder_lean"]) * LADDER_LEAN if less is Dictionary else float(less)
	return Vector2(float(row["x"]), along)

static func route(anchor: Dictionary, direction: String) -> PackedVector3Array:
	var kind: String = str(anchor.get("way", "stairs"))
	var size: Vector2 = size_of(anchor)
	var back: float = size.y / 2.0
	var up: bool = direction == "up"
	var sign_y: float = 1.0 if up else -1.0
	var points := PackedVector3Array()
	if anchor.has("ground_route"):
		var into := Basis(Vector3.UP, exit_turn(direction, anchor)).inverse()
		for p: Vector3 in anchor["ground_route"] as PackedVector3Array:
			points.append(into * (p - point(anchor)))
		return points
	if arrow_only(anchor):
		points.append(Vector3(0.0, 0.0, 0.0))
		points.append(mouth(anchor))
		return points
	if kind in CLIMBED or kind == "water":
		var at: Vector2 = stand(anchor, direction)
		points.append(Vector3(at.x, sign_y * EMERGE_CLIMB, at.y))
		points.append(Vector3(at.x, 0.0, at.y))
	elif kind == "winding":
		var rise: float = reach(direction) / WINDING_STEPS
		var sx: float = 1.0 if up else -1.0
		for i: int in range(WINDING_STEPS >> 1, -1, -1):
			var angle: float = (i + 0.5) * TAU / WINDING_STEPS
			points.append(Vector3(sx * sin(angle) * WINDING_RADIUS, sign_y * (i + 1) * rise, -cos(angle) * WINDING_RADIUS))
	else:
		var start: float = -back if up else -back + WALK_DOWN_START
		var fraction: float = EMERGE_WALK / reach(direction)
		points.append(Vector3(0.0, sign_y * EMERGE_WALK, lerpf(start, back, fraction)))
		points.append(Vector3(0.0, 0.0, start))
	points.append(mouth(anchor))
	return points

static func reach(direction: String) -> float:
	return Grid.LEVEL_HEIGHT - TOP_GAP if direction == "up" else Grid.LEVEL_HEIGHT

static func hatch(anchor: Dictionary, direction: String) -> Dictionary:
	if anchor.has("ground_way"):
		var lid: Dictionary = HATCHES["ground"]
		return {"center": Vector3(float(lid["center"][0]), float(lid["center"][1]), float(lid["center"][2])), "size": pair(lid["size"])}
	var size: Vector2 = size_of(anchor)
	var back: float = size.y / 2.0
	if direction == "up":
		var top: float = reach_of(anchor, direction) - float(HATCHES["below_top"])
		var row: Dictionary = HATCHES["up"].get(str(anchor.get("way", "")), HATCHES["other"])
		var along: float = float(row["z"]) if row.has("z") else back - float(row["from_back"])
		var wide: Vector2 = pair(row["size"]) if row.has("size") \
			else Vector2(minf(size.x - float(row["narrower"]), float(row["widest"])), float(row["depth"]))
		return {"center": Vector3(0.0, top, along), "size": wide}
	var cut: Rect2 = hole(anchor)
	return {"center": Vector3(cut.get_center().x, float(HATCHES["down_y"]), cut.get_center().y), "size": cut.size}

static func finish(hewn: bool, masonry: String, in_rock: bool, natural_ground: bool) -> String:
	if hewn:
		return FINISH_ROUGH
	if masonry == "natural":
		return FINISH_NATURAL
	if in_rock:
		return FINISHED
	return FINISH_NATURAL if natural_ground else FINISHED

static func point(anchor: Dictionary) -> Vector3:
	var at: Array = anchor.get("at", [0.0, 0.0])
	return Vector3(float(at[0]), float(at[2]) if at.size() > 2 else 0.0, -float(at[1]))

static func exit_turn(direction: String, anchor: Dictionary) -> float:
	var default_facing: float = float(EXITS[direction]["facing"])
	return deg_to_rad(default_facing - float(anchor.get("facing", default_facing)))

static func exit_pivot(direction: String) -> Vector3:
	return point(EXITS[direction])

static func turned_rect(offsets: Rect2, pivot: Vector3, turn: float) -> Rect2:
	var basis := Basis(Vector3.UP, turn)
	var corners: Array[Vector2] = [offsets.position, Vector2(offsets.end.x, offsets.position.y), offsets.end,
		Vector2(offsets.position.x, offsets.end.y)]
	var result := Rect2()
	for i: int in range(corners.size()):
		var turned: Vector3 = pivot + basis * Vector3(corners[i].x, 0.0, corners[i].y)
		var flat := Vector2(turned.x, turned.z)
		result = Rect2(flat, Vector2.ZERO) if i == 0 else result.expand(flat)
	return result

static func stairwell_rect(direction: String, anchor: Dictionary) -> Rect2:
	var reach: Rect2 = WayShape.footprint(anchor) if anchor.has("way") else STAIRWELL[direction]
	return turned_rect(reach, point(anchor), exit_turn(direction, anchor))

static func valid_ways(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for key: Variant in value:
		if not key in ["up", "down"] or not value[key] in WayShape.KINDS:
			return false
	return true

static func local_faces(_layout: MapLayout, id: String, way: Dictionary) -> Array:
	var faces: Array = way.get("faces", [])
	if str(way["lo"]) == id:
		return faces
	var n: int = (way["profile"] as PackedVector3Array).size()
	var out: Array = []
	for face: Array in faces:
		out.append([n - 1 - int(face[1]), n - 1 - int(face[0])])
	return out

static func local_profile(layout: MapLayout, id: String, way: Dictionary) -> PackedVector3Array:
	var out: PackedVector3Array = local_points(layout, id, way["profile"])
	if str(way["lo"]) != id:
		out.reverse()
	return out

static func local_points(layout: MapLayout, id: String, points: PackedVector3Array) -> PackedVector3Array:
	var middle: Vector2 = layout.rect_of(id).get_center()
	var base := Vector3(middle.x * Grid.SIZE, layout.ground.stand_height(id), -middle.y * Grid.SIZE)
	var out := PackedVector3Array()
	for p: Vector3 in points:
		out.append(p - base)
	return out

static func walked(way: Dictionary) -> PackedVector3Array:
	var section: PackedVector3Array = way["profile"]
	var course: PackedVector3Array = way.get("course", PackedVector3Array())
	if course.size() < 2 or (way.get("face", []) as Array).size() != 2:
		return section
	var first: int = int(way["face"][0])
	var last: int = int(way["face"][1])
	var ordered := PackedVector3Array(course)
	if section[first].y > section[last].y:
		ordered.reverse()
	var out := PackedVector3Array(section.slice(0, first))
	out.append_array(ordered)
	out.append_array(section.slice(last + 1))
	return out

static func ground_route(layout: MapLayout, id: String, way: Dictionary) -> PackedVector3Array:
	var points: PackedVector3Array = local_points(layout, id, walked(way))
	if str(way["lo"]) == id:
		points.reverse()
	return points
