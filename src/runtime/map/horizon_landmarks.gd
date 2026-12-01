class_name HorizonLandmarks
extends RefCounted

# What stands on the horizon and from where it is seen: the landmarks in data/landmarks.json,
# their parts resolved to map cells, and the choice made on each room step of which of them the
# character can see from where they stand. See docs/current/water-sky-weather.md, "The horizon".
#
# A part is chosen when the viewer is outdoors, stands in or near one of the regions whose words
# see it, and the part lies within 45 degrees of the direction those words give. A range marked
# open is also seen from any outdoor room within its sight distance. Nothing is chosen that the
# viewer stands in. Whether a chosen part is drawn is the window's question: a part whose every
# cell lies inside the rooms built in detail is left to them (beyond_window()).
#
# Map cells here are MMapper's: x grows east and y grows north, one room each. Parts may lie at
# fractional cells and past the level's edges.

const PATH: String = "res://data/landmarks.json"
## How far past a region's box its landmark is still seen, in rooms, fading from full inside the
## box to nothing at this distance, so walking into a region raises the landmark over a few steps.
const MARGIN: float = 3.0
## How far from the stated direction a part may lie and still be the one the words mean.
const DIRECTION_TOLERANCE: float = 45.0
## How far a range may lie from its evidence rooms and still pass the ridge check, and how near.
const RIDGE_TOLERANCE: float = 30.0
const RIDGE_NEAREST: float = 25.0
## The compass in degrees, clockwise from north.
const COMPASS: Dictionary = {"north": 0.0, "northeast": 45.0, "east": 90.0, "southeast": 135.0,
	"south": 180.0, "southwest": 225.0, "west": 270.0, "northwest": 315.0}
## How closely ridges and walls are sampled into cells, in rooms.
const SAMPLE_STEP: float = 1.0

## The file as read.
var data: Dictionary = {}
## The landmarks, as read.
var landmarks: Array[Dictionary] = []
## Every part, resolved: "key" (landmark/part), "landmark", "id", "shape", "height", "open",
## "sight", "cells" (PackedVector2Array of map cells), "footprint" and the part's own entry.
var parts: Array[Dictionary] = []
## The regions each part is seen from: "box" (Rect2 in cells), "directions" (degrees), "keys".
var groups: Array[Dictionary] = []
var error: String = ""
var resolved: bool = false

func load_file(path: String = PATH) -> bool:
	if not FileAccess.file_exists(path):
		error = "No landmarks file at " + path
		return false
	var parsed: Variant = JsonFile.read(path)
	var doc: Dictionary = TypedRead.dict_of(parsed)
	if not doc.get("landmarks") is Array:
		error = "The landmarks file does not parse: " + path
		return false
	data = parsed
	landmarks.clear()
	for entry: Variant in data["landmarks"]:
		if entry is Dictionary:
			landmarks.append(entry)
	resolved = false
	return true

## Turns every part into map cells and every region into a box, from the map it will be drawn on.
## Reads the map's terrain and MapLighting.sky_of() for "outdoor", so it runs on the main thread;
## it looks only at the cells in each part's box, a few hundred at most.
func resolve(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	parts.clear()
	groups.clear()
	var level: int = TypedRead.int_of(TypedRead.dict_of(data.get("world", {})), "level")
	for landmark: Dictionary in landmarks:
		var id: String = str(landmark.get("id", ""))
		var open: bool = TypedRead.flag(landmark, "open")
		for part: Dictionary in landmark.get("parts", []):
			var resolved_part: Dictionary = {
				"key": "%s/%s" % [id, str(part.get("id", ""))], "landmark": id, "id": str(part.get("id", "")),
				"shape": str(part.get("shape", "")), "height": TypedRead.num(part, "height"),
				"open": open, "sight": 0.0, "entry": part,
			}
			resolved_part["cells"] = part_cells(part, catalogue, overlay, level)
			resolved_part["footprint"] = footprint_of(part)
			parts.append(resolved_part)
		for group: Dictionary in landmark.get("visible_from", []):
			var keys: PackedStringArray = []
			for part_id: Variant in group.get("parts", []):
				keys.append("%s/%s" % [id, str(part_id)])
			groups.append({"box": box_of(group.get("box", [])), "directions": directions(str(group.get("direction", ""))),
				"keys": keys, "from": str(group.get("from", ""))})
		if open:
			var factor: float = TypedRead.num(landmark, "sight_factor", 1.25)
			for part: Dictionary in parts:
				if part["landmark"] == id:
					var part_points: PackedVector2Array = part["cells"]
					part["sight"] = farthest_evidence(landmark, part_points, catalogue) * factor
	resolved = true

## The map cells a part stands on, by its kind: a ridge sampled every room, a wall line every half
## room, or the cells of a box chosen by terrain, whether they are outdoors, and whether a room
## holds them.
static func part_cells(part: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay, level: int) -> PackedVector2Array:
	if part.has("ridge"):
		return sample_line(points_of(part["ridge"]), SAMPLE_STEP)
	if part.has("line"):
		# The gateway is part of the walls: its piers stand in it, and it is what the words on the
		# road and the downs look at.
		return sample_line(points_of(part["line"]), SAMPLE_STEP * 0.5)
	var rule: Dictionary = part.get("cells", {})
	var box: Rect2 = box_of(rule.get("box", []))
	var terrains: Array = rule.get("terrain", [])
	var outdoor: bool = TypedRead.flag(rule, "outdoor")
	var result := PackedVector2Array()
	for y: int in range(int(box.position.y), int(box.end.y) + 1):
		for x: int in range(int(box.position.x), int(box.end.x) + 1):
			if terrains.is_empty() and not outdoor:
				result.append(Vector2(x, y))
				continue
			if catalogue == null or not catalogue.cells.has(Vector3i(x, y, level)):
				continue
			var room: String = str(catalogue.cells[Vector3i(x, y, level)][0])
			if not terrains.is_empty() and not catalogue.field(room, "terrain", "") in terrains:
				continue
			if outdoor and RoomSky.look_sky_of(catalogue, overlay, room) != RoomSky.OPEN:
				continue
			result.append(Vector2(x, y))
	return result

## What a viewer standing in counts as being inside: the part's box, or for a ridge the land
## within half its width, or for a wall the cells it passes through. {"box": Rect2} or
## {"line": PackedVector2Array, "reach": float}. A part drawn away from the rooms it stands for
## (Fornost's city and keep on its tile, its rooms an instance elsewhere on MMapper's grid) names
## those rooms' box as "inside".
static func footprint_of(part: Dictionary) -> Dictionary:
	if part.has("inside"):
		return {"box": box_of(part["inside"])}
	if part.has("ridge"):
		return {"line": sample_line(points_of(part["ridge"]), SAMPLE_STEP), "reach": TypedRead.num(part, "width") * 0.5}
	if part.has("line"):
		return {"line": sample_line(points_of(part["line"]), SAMPLE_STEP * 0.5), "reach": 0.5}
	return {"box": box_of(TypedRead.dict_of(part.get("cells", {})).get("box", []))}

static func inside_footprint(footprint: Dictionary, cell: Vector2) -> bool:
	if footprint.has("box"):
		var box: Rect2 = footprint["box"]
		return cell.x >= box.position.x and cell.x <= box.end.x and cell.y >= box.position.y and cell.y <= box.end.y
	var reach: float = TypedRead.num(footprint, "reach")
	for point: Vector2 in footprint.get("line", PackedVector2Array()):
		if absf(point.x - cell.x) <= reach and absf(point.y - cell.y) <= reach:
			return true
	return false

## The farthest any of a landmark's evidence rooms stands from the part, in rooms: how far the
## words say it is seen.
static func farthest_evidence(landmark: Dictionary, cells: PackedVector2Array, catalogue: MapCatalogue) -> float:
	var farthest: float = 0.0
	for item: Dictionary in evidence_of(landmark):
		var at: Vector2 = evidence_cell(item, catalogue)
		if at.x == INF:
			continue
		farthest = maxf(farthest, nearest(cells, at))
	return farthest

## Every quoted sentence a landmark carries, its parts' and its regions'.
static func evidence_of(landmark: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for part: Dictionary in landmark.get("parts", []):
		for item: Variant in part.get("evidence", []):
			if item is Dictionary: found.append(item)
	for group: Dictionary in landmark.get("visible_from", []):
		for item: Variant in group.get("evidence", []):
			if item is Dictionary: found.append(item)
	return found

## Where an evidence room stands: the map's cell for it, or the one the file gives.
static func evidence_cell(item: Dictionary, catalogue: MapCatalogue) -> Vector2:
	var room: String = str(TypedRead.int_of(item, "room", -1))
	if catalogue != null and catalogue.rooms.has(room):
		var cell: Vector3i = catalogue.coordinate(room)
		return Vector2(cell.x, cell.y)
	if item.get("at") is Array:
		var at_cell: Array = TypedRead.arr(item, "at")
		if at_cell.size() >= 2:
			return Vector2(TypedRead.num_of(at_cell[0]), TypedRead.num_of(at_cell[1]))
	return Vector2(INF, INF)

## The parts the viewer sees from this cell, with how strongly: 1 inside a region that sees
## them, easing to 0 at MARGIN rooms outside it. Empty indoors and underground.
func visible(cell: Vector2, outdoor: bool) -> Dictionary[String, float]:
	var chosen: Dictionary[String, float] = {}
	if not outdoor:
		return chosen
	for part: Dictionary in parts:
		var key: String = part["key"]
		var footprint: Dictionary = part["footprint"]
		if inside_footprint(footprint, cell):
			continue
		var part_points: PackedVector2Array = part["cells"]
		var strength: float = 0.0
		for group: Dictionary in groups:
			var group_keys: PackedStringArray = group["keys"]
			if not key in group_keys:
				continue
			var group_box: Rect2 = group["box"]
			var outside: float = distance_outside(group_box, cell)
			if outside >= MARGIN:
				continue
			var wanted: Array[float] = group["directions"]
			if not faces(part_points, cell, wanted):
				continue
			strength = maxf(strength, 1.0 - smoothstep(0.0, MARGIN, outside))
		var sight: float = TypedRead.num(part, "sight")
		if TypedRead.flag(part, "open") and sight > 0.0:
			var away: float = nearest(part_points, cell)
			if away <= sight:
				strength = maxf(strength, 1.0 - smoothstep(sight * 0.9, sight, away))
		if strength > 0.0:
			chosen[key] = strength
	return chosen

## Whether any of the cells lies within DIRECTION_TOLERANCE of one of the directions, seen from
## `from`. A region with no direction stated sees its parts every way.
static func faces(cells: PackedVector2Array, from: Vector2, wanted: Array[float], tolerance: float = DIRECTION_TOLERANCE) -> bool:
	if wanted.is_empty():
		return true
	for point: Vector2 in cells:
		if point.is_equal_approx(from):
			continue
		var towards: float = bearing(from, point)
		for direction: float in wanted:
			if angle_between(towards, direction) <= tolerance:
				return true
	return false

## The cells of a part that lie outside the window of rooms built in detail around `center`, the
## ones the horizon draws; the rest collapse into the window's own rooms.
static func beyond_window(cells: PackedVector2Array, center: Vector2, radius: int) -> PackedVector2Array:
	var outer := PackedVector2Array()
	for point: Vector2 in cells:
		if not in_window(point, center, radius):
			outer.append(point)
	return outer

## Whether a cell lies inside the square of rooms built in detail: `radius` rooms each way from
## the one in the middle, as MapWindow builds them. A point between cells counts as the cell it
## rounds to, as the shader collapses whole cells.
static func in_window(point: Vector2, center: Vector2, radius: int) -> bool:
	var cell: Vector2 = point.round()
	return absf(cell.x - center.x) <= float(radius) and absf(cell.y - center.y) <= float(radius)

## Degrees clockwise from north, from one map cell to another.
static func bearing(from: Vector2, to: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(to.x - from.x, to.y - from.y)), 360.0)

static func angle_between(a: float, b: float) -> float:
	return absf(fposmod(a - b + 180.0, 360.0) - 180.0)

## "west/northwest" as [270, 315]; an empty or unknown direction as none.
static func directions(text: String) -> Array[float]:
	var found: Array[float] = []
	for word: String in text.to_lower().replace(" ", "").split("/", false):
		if COMPASS.has(word):
			found.append(TypedRead.num_of(COMPASS[word]))
	return found

## How far outside a box a cell is, in rooms; 0 inside it.
static func distance_outside(box: Rect2, cell: Vector2) -> float:
	var dx: float = maxf(maxf(box.position.x - cell.x, 0.0), cell.x - box.end.x)
	var dy: float = maxf(maxf(box.position.y - cell.y, 0.0), cell.y - box.end.y)
	return Vector2(dx, dy).length()

static func nearest(cells: PackedVector2Array, cell: Vector2) -> float:
	var best: float = INF
	for point: Vector2 in cells:
		best = minf(best, point.distance_to(cell))
	return best

## [x_min, y_min, x_max, y_max] as a Rect2 whose end is the last cell, in either order.
static func box_of(values: Variant) -> Rect2:
	if not values is Array:
		return Rect2(Vector2(INF, INF), Vector2.ZERO)
	var list: Array = values
	if list.size() < 4:
		return Rect2(Vector2(INF, INF), Vector2.ZERO)
	var a := Vector2(TypedRead.num_of(list[0]), TypedRead.num_of(list[1]))
	var b := Vector2(TypedRead.num_of(list[2]), TypedRead.num_of(list[3]))
	return Rect2(a.min(b), (b - a).abs())

static func points_of(values: Variant) -> PackedVector2Array:
	var points := PackedVector2Array()
	if values is Array:
		for point: Variant in values:
			if point is Array:
				var pair: Array = point
				if pair.size() >= 2:
					points.append(Vector2(TypedRead.num_of(pair[0]), TypedRead.num_of(pair[1])))
	return points

## Points along a polyline no further apart than `step`, its ends included.
static func sample_line(points: PackedVector2Array, step: float) -> PackedVector2Array:
	var samples := PackedVector2Array()
	for i: int in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var count: int = maxi(1, ceili(a.distance_to(b) / step))
		for j: int in range(count):
			samples.append(a.lerp(b, float(j) / count))
	if not points.is_empty():
		samples.append(points[points.size() - 1])
	return samples

## The resolved part by its key, or an empty dictionary.
func find_part(key: String) -> Dictionary:
	for candidate: Dictionary in parts:
		if candidate["key"] == key:
			return candidate
	return {}

## The landmark by its id, as read.
func find_landmark(id: String) -> Dictionary:
	for candidate: Dictionary in landmarks:
		if str(candidate.get("id", "")) == id:
			return candidate
	return {}
