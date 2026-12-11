class_name WayShape
extends RefCounted

const KINDS: Array[String] = ["stairs", "winding", "ladder", "rope", "rope_ladder", "trapdoor", "slope", "climb",
	"tree", "hole", "water", "ledge"]

const CLIMBED: Array[String] = ["ladder", "rope", "rope_ladder", "trapdoor", "climb", "tree", "hole"]

const TITLES: Dictionary = {"stairs": "stairs", "winding": "winding stair", "ladder": "ladder", "rope": "rope",
	"rope_ladder": "rope ladder", "trapdoor": "trapdoor and ladder", "slope": "slope", "climb": "climb over rock",
	"tree": "tree", "hole": "hole", "water": "open water", "ledge": "zigzag ledge"}

const SIZES: Dictionary = {
	"ladder": Vector2(1.4, 1.3), "rope": Vector2(1.2, 1.4), "rope_ladder": Vector2(1.4, 1.2),
	"trapdoor": Vector2(1.6, 1.4), "climb": Vector2(2.2, 1.3), "hole": Vector2(2.0, 2.0),
	"tree": Vector2(2.2, 2.2), "winding": Vector2(3.2, 3.2), "stairs": Vector2(1.8, 5.0), "slope": Vector2(2.4, 5.0),
	"water": Vector2(2.2, 2.2),
}

const WATER_TERRAINS: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]

const WALL_KIT: float = 1.25

const WALL_NATURAL: float = 2.9

const WALL_CANOPY: float = 2.9

const WALL_OPEN: float = 0.3

const SEAM_AT: float = 4.0

const SEAM_HALF: float = 0.85

const SEAM_DEPTH: float = 1.95

const MOUTH: float = 0.25

const EMERGE_CLIMB: float = 1.9

const EMERGE_WALK: float = 2.3

const LONGEST_STEP: float = 1.2

const TOP_GAP: float = 0.1

const BUILT_SPACES: Array[String] = ["house", "compact", "keep", "village", "quarter", "stack", "tower"]

const OPENING_MARGIN: float = 0.3

const TRAIL: Dictionary = {"classification": "trail", "style": "trail", "width": 1.6}

const WAY_STEP: float = 10.0

const WAY_MOST: float = 1.0

static func way_seconds(on_way: float, duration: float) -> float:
	return clampf(duration * (1.0 + maxf(on_way, 0.0) / WAY_STEP), duration, maxf(duration, WAY_MOST))

const DECK_WIDTH: float = 7.0

static func arrow_only(anchor: Dictionary) -> bool:
	return str(anchor.get("facing_way", "")) == "arrow"

static func drawn_room_end(anchor: Dictionary) -> bool:
	return anchor.has("way") and not arrow_only(anchor) and not anchor.has("ground_way")

static func reach_of(anchor: Dictionary, direction: String) -> float:
	if not drawn_room_end(anchor) or not anchor.has(REACH):
		push_error("WayShape.reach_of: %s %s end at %s toward %s has no room reach" % [
			direction, anchor.get("way", ""), anchor.get("at", []), anchor.get("to", anchor.get("facing_to", ""))])
		return NAN
	return float(anchor[REACH])

static func foot_of(anchor: Dictionary) -> float:
	return point(anchor).y + float(anchor.get(FLOOR_RISE, 0.0))

static func top_of(anchor: Dictionary, direction: String) -> float:
	var height: float = reach_of(anchor, direction)
	return foot_of(anchor) + (height if direction == "up" else -height)

const FLOOR_RISE: String = "floor_rise"
const REACH: String = "reach"
const FOOT_BY: String = "foot_by"
const FOOT_LAND: String = "land"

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
	if uphill.length() < 0.01:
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
	match str(anchor.get("way", "")):
		"ladder":
			return Rect2(-0.6, back - 1.0, 1.2, 1.0)
		"rope":
			return Rect2(-0.5, back - 1.1, 1.0, 1.0)
		"rope_ladder":
			return Rect2(-0.6, back - 0.9, 1.2, 0.9)
		"trapdoor":
			return Rect2(-0.55, back - 1.05, 1.1, 0.95)
		"climb":
			return Rect2(-size.x / 2.0 + 0.2, back - 1.05, size.x - 0.4, 1.0)
		"hole":
			var cut := Vector2(minf(size.x - HOLE_RIM, 1.4), minf(size.y - HOLE_RIM, 1.4))
			return Rect2(-cut / 2.0, cut)
		"tree":
			return Rect2(-0.8, -0.8, 1.6, 1.6)
		"winding":
			return Rect2(-size / 2.0, size)
		"stairs", "slope":
			return Rect2(-size.x / 2.0, -back + 0.3, size.x, size.y - 0.3)
		"water":
			return Rect2()
	return Rect2(-size / 2.0, size)

const HOLE_RIM: float = 0.6

static func opening(anchor: Dictionary) -> Vector3:
	var middle: Vector3 = hatch(anchor, "down")["center"]
	return Vector3(middle.x, 0.0, middle.z)

const MOUTH_AT: String = "mouth_at"

static func mouth(anchor: Dictionary) -> Vector3:
	var at: Variant = anchor.get(MOUTH_AT)
	if at is Array and (at as Array).size() == 2:
		return Vector3(float(at[0]), 0.0, float(at[1]))
	return Vector3(0.0, 0.0, -size_of(anchor).y / 2.0 - MOUTH)

const ARRIVE_AT: String = "arrive_at"

static func arrive(anchor: Dictionary) -> Vector3:
	var at: Variant = anchor.get(ARRIVE_AT)
	if at is Array and (at as Array).size() == 2:
		return Vector3(float(at[0]), 0.0, float(at[1]))
	return mouth(anchor)

static func in_room(direction: String, anchor: Dictionary, local: Vector3) -> Vector3:
	return point(anchor) + Basis(Vector3.UP, exit_turn(direction, anchor)) * local

static func frame(direction: String, anchor: Dictionary, up: float = 1.0) -> Transform3D:
	var tall := Vector3(1.0, up, 1.0)
	return Transform3D(Basis(Vector3.UP, exit_turn(direction, anchor)) * Basis.from_scale(tall), Vector3(0.0, foot_of(anchor), 0.0) * tall + point(anchor) * Vector3(1.0, 0.0, 1.0))

static func ground_in_frame(way_frame: Transform3D, room_height: float, local: Vector3) -> float:
	var at: Vector3 = way_frame * local
	return (way_frame.affine_inverse() * Vector3(at.x, room_height, at.z)).y

static func stand(anchor: Dictionary, direction: String) -> Vector2:
	var size: Vector2 = size_of(anchor)
	var back: float = size.y / 2.0
	var sx: float = 1.0 if direction == "up" else -1.0
	var up: bool = direction == "up"
	match str(anchor.get("way", "")):
		"ladder":
			return Vector2(0.0, (back - 0.08 - LADDER_LEAN * 0.5 if up else back - 0.1) - 0.3)
		"rope":
			return Vector2(0.15 * sx if up else 0.0, (back - 0.35 if up else back - 0.6) - 0.25)
		"rope_ladder", "trapdoor":
			return Vector2(0.0, back - 0.12 - 0.3)
		"climb":
			return Vector2(0.0, back - 0.85 - 0.3 if up else back - 0.4)
		"hole":
			return Vector2(0.0, back - 0.85 - 0.3 if up else 0.1)
		"tree":
			return Vector2(0.3 * sx, 0.3 - 0.62) if up else Vector2(0.0, 0.1 - 0.55)
	return Vector2.ZERO

const CLIMB_FACING := Vector3(0.0, 0.0, 1.0)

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
			points.append(Vector3(sx * sin(angle) * 0.9, sign_y * (i + 1) * rise, -cos(angle) * 0.9))
	else:
		var start: float = -back if up else -back + 0.3
		var fraction: float = EMERGE_WALK / reach(direction)
		points.append(Vector3(0.0, sign_y * EMERGE_WALK, lerpf(start, back, fraction)))
		points.append(Vector3(0.0, 0.0, start))
	points.append(mouth(anchor))
	return points

const WINDING_STEPS: int = 18

const LADDER_LEAN: float = 0.35

static func reach(direction: String) -> float:
	return Grid.LEVEL_HEIGHT - TOP_GAP if direction == "up" else Grid.LEVEL_HEIGHT

static func shell_cut(anchor: Dictionary) -> bool:
	return bool(anchor.get("shell_cut", false))

static func hatch(anchor: Dictionary, direction: String) -> Dictionary:
	if anchor.has("ground_way") and not arrow_only(anchor):
		return {"center": Vector3(0.0, 0.12, 0.0), "size": Vector2(1.6, 1.2)}
	if not drawn_room_end(anchor):
		return {}
	var size: Vector2 = size_of(anchor)
	var back: float = size.y / 2.0
	var kind: String = str(anchor.get("way", ""))
	if direction == "up":
		var top: float = reach_of(anchor, direction) - 0.25
		match kind:
			"winding":
				return {"center": Vector3(0.0, top, -0.9), "size": Vector2(1.2, 1.0)}
			"stairs", "slope":
				return {"center": Vector3(0.0, top, back - 0.65), "size": Vector2(minf(size.x - 0.2, 1.6), 1.2)}
			"tree":
				return {"center": Vector3(0.0, top, -0.3), "size": Vector2(1.1, 0.9)}
		return {"center": Vector3(0.0, top, back - 0.55), "size": Vector2(1.1, 0.9)}
	var cut: Rect2 = hole(anchor).grow(OPENING_MARGIN)
	return {"center": Vector3(cut.get_center().x, -0.02, cut.get_center().y), "size": cut.size}

const FINISH_NATURAL: String = "natural"

const FINISH_ROUGH: String = "rough"

const FINISHED: String = "finished"

static func finish(hewn: bool, masonry: String, in_rock: bool, natural_ground: bool) -> String:
	if hewn:
		return FINISH_ROUGH
	if masonry == "natural":
		return FINISH_NATURAL
	if in_rock:
		return FINISHED
	return FINISH_NATURAL if natural_ground else FINISHED

const EXITS: Dictionary = {
	"up": {"at": [5.6, 4.5], "facing": 0.0},
	"down": {"at": [-5.6, 4.5], "facing": 180.0},
}

const STAIRWELL: Dictionary = {
	"up": Rect2(-1.9, -2.5, 4.3, 6.0),
	"down": Rect2(-2.4, -2.5, 4.3, 6.0),
}

const HOLE := Rect2(-1.3, -1.7, 2.6, 3.4)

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

const WIDTH: float = 1.6

const MODEL_WIDEST: float = 9.0

static func local_faces(id: String, way: Dictionary) -> Array:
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

const STAIR_MOST: float = Grid.LEVEL_HEIGHT * 1.5

const PATH_GRADE: float = 0.45

const LEDGE_INTO: float = 1.2
