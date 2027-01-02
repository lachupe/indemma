class_name WayShape
extends RefCounted

const TABLE: String = "res://data/props/way_shapes.json"

const FLOOR_RISE: String = "floor_rise"
const REACH: String = "reach"
const FOOT_BY: String = "foot_by"
const PANEL: String = "panel"
const FOOT_LAND: String = "land"
const MOUTH_AT: String = "mouth_at"
const ARRIVE_AT: String = "arrive_at"

const FINISH_NATURAL: String = "natural"

const FINISH_ROUGH: String = "rough"

const FINISHED: String = "finished"

static func _table() -> Dictionary:
	var parsed: Variant = JsonFile.fixed(TABLE)
	if not parsed is Dictionary:
		push_error("WayShape: %s is missing or not an object" % TABLE)
		return {}
	return parsed

static func _rows(name: String) -> Dictionary:
	return _table()[name]

static func _names(row: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(_table()[row])
	return out

static func _number(name: String) -> float:
	return float(_rows("numbers")[name])

static func kinds() -> Array[String]:
	return _names("kinds")

static func climbed() -> Array[String]:
	return _names("climbed")

static func open_air_faced() -> Array[String]:
	return _names("open_air_faced")

static func overhead_marks() -> Array[String]:
	return _names("overhead_marks")

static func standing_over_marks() -> Array[String]:
	return _names("standing_over_marks")

static func built_spaces() -> Array[String]:
	return _names("built_spaces")

static func title(kind: String) -> String:
	return str(_rows("titles").get(kind, kind))

static func size(kind: String) -> Vector2:
	var sizes: Dictionary = _rows("sizes")
	return pair(sizes.get(kind, sizes["stairs"]))

static func trail() -> Dictionary:
	return _rows("trail").duplicate(true)

static func trail_width() -> float:
	var width: float = _rows("trail")["width"]
	return width

static func exit_place(direction: String) -> Dictionary:
	var place: Dictionary = _rows("exits").get(direction, {})
	return place.duplicate(true)

static func hole_row(kind: String) -> Dictionary:
	var row: Dictionary = _rows("holes").get(kind, {})
	return row.duplicate(true)

static func round_hole(anchor: Dictionary) -> bool:
	return bool(hole_row(str(anchor.get("way", ""))).get("round", false))

static func default_hole() -> Rect2:
	return rect(_table()["hole"])

static func upright_facing() -> Vector3:
	var facing: Array = _table()["climb_facing"]
	return Vector3(float(facing[0]), float(facing[1]), float(facing[2]))

static func grand_winding(whole: Vector2) -> bool:
	return whole.x >= size("winding").x * 2.0 and is_equal_approx(whole.x, whole.y)

static func grand_turn_steps() -> int:
	return int(_number("grand_winding_steps"))

static func grand_steps(reach: float) -> int:
	return grand_turn_steps() * maxi(1, roundi(reach / Grid.LEVEL_HEIGHT))

static func grand_stands_free(whole: Vector2, reach: float) -> bool:
	return grand_winding(whole) and grand_steps(reach) > grand_turn_steps()

static func grand_post() -> float:
	return _number("grand_post")

static func grand_well_posts(whole: Vector2, reach: float) -> PackedVector3Array:
	var posts := PackedVector3Array()
	if not grand_stands_free(whole, reach):
		return posts
	var radius: float = whole.x / 2.0 + opening_margin() + grand_post() / 2.0
	for k: int in range(int(_number("grand_step_off")), grand_turn_steps() + 1):
		posts.append(grand_spoke(k, false) * radius)
	return posts

static func grand_height(i: int, up: bool, rise: float) -> float:
	return (i + 1 if up else -i) * rise

static func grand_spoke(step: float, up: bool) -> Vector3:
	var angle: float = step * TAU / grand_turn_steps()
	return Vector3((-1.0 if up else 1.0) * sin(angle), 0.0, -cos(angle))

static func winding_steps() -> int:
	return int(_number("winding_steps"))

static func stair_most() -> float:
	return Grid.LEVEL_HEIGHT * _number("stair_most_storeys")

static func ladder_most() -> float:
	return Grid.LEVEL_HEIGHT * _number("ladder_most_storeys")

static func wall_kit() -> float:
	return _number("wall_kit")

static func wall_natural() -> float:
	return _number("wall_natural")

static func wall_canopy() -> float:
	return _number("wall_canopy")

static func wall_open() -> float:
	return _number("wall_open")

static func seam_at() -> float:
	return _number("seam_at")

static func seam_half() -> float:
	return _number("seam_half")

static func seam_depth() -> float:
	return _number("seam_depth")

static func mouth_past() -> float:
	return _number("mouth")

static func longest_step() -> float:
	return _number("longest_step")

static func opening_margin() -> float:
	return _number("opening_margin")

static func deck_width() -> float:
	return _number("deck_width")

static func hole_rim() -> float:
	return _number("hole_rim")

static func ladder_lean() -> float:
	return _number("ladder_lean")

static func width() -> float:
	return _number("width")

static func lane_edge() -> float:
	return _number("lane_edge")

static func way_kept() -> float:
	return _number("way_kept")

static func model_widest() -> float:
	return _number("model_widest")

static func path_grade() -> float:
	return _number("path_grade")

static func ledge_into() -> float:
	return _number("ledge_into")

static func pair(values: Array) -> Vector2:
	return Vector2(float(values[0]), float(values[1]))

static func rect(values: Array) -> Rect2:
	return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))

static func way_seconds(on_way: float, duration: float) -> float:
	return clampf(duration * (1.0 + maxf(on_way, 0.0) / _number("way_step")), duration, maxf(duration, _number("way_most")))

static func arrow_only(anchor: Dictionary) -> bool:
	return str(anchor.get("facing_way", "")) == "arrow"

static func has_down_opening(anchor: Dictionary) -> bool:
	return anchor.has("way") and not anchor.has("ground_way") and not bool(anchor.get("no_opening", false))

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

static func climb_facing(anchor: Dictionary, direction: String) -> Vector3:
	if not anchor.has("ground_route"):
		return upright_facing()
	var route_points: PackedVector3Array = anchor["ground_route"]
	if route_points.size() < 2:
		return upright_facing()
	var low: Vector3 = route_points[0]
	var high: Vector3 = route_points[0]
	for p: Vector3 in route_points:
		if p.y < low.y:
			low = p
		if p.y > high.y:
			high = p
	var uphill := Vector3(high.x - low.x, 0.0, high.z - low.z)
	if uphill.length() < _number("flat_climb"):
		return upright_facing()
	return (turned(direction, anchor).inverse() * uphill).normalized()

static func size_of(anchor: Dictionary) -> Vector2:
	var stated: Array = anchor.get("size", [])
	if stated.size() == 2:
		return Vector2(float(stated[0]), float(stated[1]))
	return size(str(anchor.get("way", "stairs")))

static func footprint(anchor: Dictionary) -> Rect2:
	var whole: Vector2 = size_of(anchor)
	return Rect2(-whole / 2.0, whole)

static func hole(anchor: Dictionary) -> Rect2:
	var whole: Vector2 = size_of(anchor)
	var back: float = whole.y / 2.0
	var row: Dictionary = _rows("holes").get(str(anchor.get("way", "")), {})
	match str(row.get("cut", "whole")):
		"back":
			return Rect2(float(row["x"]), back - float(row["from_back"]), float(row["width"]), float(row["depth"]))
		"sides":
			return Rect2(-whole.x / 2.0 + float(row["side"]), back - float(row["from_back"]), whole.x - float(row["side"]) * 2.0,
				float(row["depth"]))
		"middle":
			var rim: float = hole_rim()
			var cut := Vector2(minf(whole.x - rim, float(row["most"])), minf(whole.y - rim, float(row["most"])))
			return Rect2(-cut / 2.0, cut)
		"rect":
			return rect(row["rect"])
		"front":
			var run := Vector2(whole.x, whole.y - float(row["front"]))
			var lid: Dictionary = row.get("under_door", {}) if bool(anchor.get("way_door", false)) else {}
			if not lid.is_empty():
				run = run.min(Vector2(float(lid["width"]), float(lid["depth"])))
			return Rect2(-run.x / 2.0, -back + float(row["front"]), run.x, run.y)
		"none":
			return Rect2()
	return Rect2(-whole / 2.0, whole)

static func opening(anchor: Dictionary) -> Vector3:
	var cut: Rect2 = hole(anchor).grow(opening_margin())
	return Vector3(cut.get_center().x, 0.0, cut.get_center().y)

static func mouth(anchor: Dictionary) -> Vector3:
	var at: Variant = anchor.get(MOUTH_AT)
	if at is Array and (at as Array).size() == 2:
		return Vector3(float(at[0]), 0.0, float(at[1]))
	return Vector3(0.0, 0.0, -size_of(anchor).y / 2.0 - _number("mouth"))

static func arrive(anchor: Dictionary) -> Vector3:
	var at: Variant = anchor.get(ARRIVE_AT)
	if at is Array and (at as Array).size() == 2:
		return Vector3(float(at[0]), 0.0, float(at[1]))
	return mouth(anchor)

const BACK: String = "back"
const OPENING_WOBBLE: float = 0.22
const WOBBLE_SHARE: float = 0.3

static func back_of(anchor: Dictionary) -> Basis:
	var back: Array = anchor.get(BACK, [1.0, 1.0])
	return Basis.from_scale(Vector3(float(back[0]), 1.0, float(back[1])))

static func turned(direction: String, anchor: Dictionary) -> Basis:
	return back_of(anchor) * Basis(Vector3.UP, exit_turn(direction, anchor))

static func in_room(direction: String, anchor: Dictionary, local: Vector3) -> Vector3:
	return point(anchor) + turned(direction, anchor) * local

static func frame(direction: String, anchor: Dictionary) -> Transform3D:
	return Transform3D(turned(direction, anchor), point(anchor) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * foot_of(anchor))

static func walk_in_room(direction: String, anchor: Dictionary, local: Vector3) -> Vector3:
	return in_room(direction, anchor, local) if anchor.has("ground_route") else frame(direction, anchor) * local

static func ground_in_frame(way_frame: Transform3D, room_height: float, local: Vector3) -> float:
	var at: Vector3 = way_frame * local
	return (way_frame.affine_inverse() * Vector3(at.x, room_height, at.z)).y

static func stand(anchor: Dictionary, direction: String) -> Vector2:
	var rows: Dictionary = _rows("stands").get(str(anchor.get("way", "")), {})
	if rows.is_empty():
		return Vector2.ZERO
	var row: Dictionary = rows["up" if direction == "up" else "down"]
	var along: float = size_of(anchor).y / 2.0 if row["from"] is String else float(row["from"])
	for less: Variant in row["less"]:
		along -= float(less["ladder_lean"]) * ladder_lean() if less is Dictionary else float(less)
	return Vector2(float(row["x"]), along)

static func route(anchor: Dictionary, direction: String) -> PackedVector3Array:
	var kind: String = str(anchor.get("way", "stairs"))
	var back: float = size_of(anchor).y / 2.0
	var up: bool = direction == "up"
	var sign_y: float = 1.0 if up else -1.0
	var points := PackedVector3Array()
	if anchor.has("ground_route"):
		var into: Basis = turned(direction, anchor).inverse()
		for p: Vector3 in anchor["ground_route"] as PackedVector3Array:
			points.append(into * (p - point(anchor)))
		return points
	if arrow_only(anchor):
		points.append(Vector3(0.0, 0.0, 0.0))
		points.append(mouth(anchor))
		return points
	if kind in climbed() or kind == "water":
		var at: Vector2 = stand(anchor, direction)
		points.append(Vector3(at.x, sign_y * minf(_number("emerge_climb"), reach_of(anchor, direction)), at.y))
		points.append(Vector3(at.x, 0.0, at.y))
	elif kind == "winding" and grand_winding(size_of(anchor)):
		var radius: float = back * 0.72
		var count: int = grand_steps(reach_of(anchor, direction))
		var rise: float = reach_of(anchor, direction) / count
		for i: int in range((count >> 1) - 1, -1, -1):
			points.append(grand_spoke(i + 0.5, up) * radius + Vector3.UP * grand_height(i, up, rise))
		points.append(grand_spoke(0.5, up) * (back - 0.2) + Vector3.UP * grand_height(0, up, rise))
	elif kind == "winding":
		var steps: int = winding_steps()
		var radius: float = float(_rows("routes")["winding_radius"])
		var rise: float = reach_of(anchor, direction) / steps
		var sx: float = 1.0 if up else -1.0
		for i: int in range(steps >> 1, -1, -1):
			var angle: float = (i + 0.5) * TAU / steps
			points.append(Vector3(sx * sin(angle) * radius, sign_y * (i + 1) * rise, -cos(angle) * radius))
	else:
		var start: float = -back if up else -back + float(_rows("routes")["walk_down_start"])
		var tall: float = reach_of(anchor, direction)
		var emerge: float = minf(_number("emerge_walk"), tall)
		points.append(Vector3(0.0, sign_y * emerge, lerpf(start, back, emerge / tall)))
		points.append(Vector3(0.0, 0.0, start))
	points.append(mouth(anchor))
	return points

static func reach(direction: String) -> float:
	return Grid.LEVEL_HEIGHT - _number("top_gap") if direction == "up" else Grid.LEVEL_HEIGHT

static func shell_cut(anchor: Dictionary) -> bool:
	return bool(anchor.get("shell_cut", false))

static func hatch(anchor: Dictionary, direction: String) -> Dictionary:
	var lids: Dictionary = _rows("hatches")
	if anchor.has("ground_way") and not arrow_only(anchor):
		var lid: Dictionary = lids["ground"]
		return {"center": Vector3(float(lid["center"][0]), float(lid["center"][1]), float(lid["center"][2])), "size": pair(lid["size"])}
	if not drawn_room_end(anchor):
		return {}
	var whole: Vector2 = size_of(anchor)
	var back: float = whole.y / 2.0
	if direction == "up":
		var top: float = reach_of(anchor, direction) - float(lids["below_top"])
		var row: Dictionary = lids["up"].get(str(anchor.get("way", "")), lids["other"])
		var along: float = float(row["z"]) if row.has("z") else back - float(row["from_back"])
		var wide: Vector2 = pair(row["size"]) if row.has("size") \
			else Vector2(minf(whole.x - float(row["narrower"]), float(row["widest"])), float(row["depth"]))
		return {"center": Vector3(0.0, top, along), "size": wide}
	var cut: Rect2 = hole(anchor).grow(opening_margin())
	return {"center": Vector3(cut.get_center().x, float(lids["down_y"]), cut.get_center().y), "size": cut.size}

static func whole_hatch(size: Vector2, top: float, scale: float) -> Dictionary:
	var wobble: float = minf(OPENING_WOBBLE / scale, minf(size.x, size.y) / 2.0 * WOBBLE_SHARE)
	return {"center": Vector3(0.0, top, 0.0), "size": size + Vector2.ONE * 2.0 * wobble}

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
	var default_facing: float = float(_rows("exits")[direction]["facing"])
	return deg_to_rad(default_facing - float(anchor.get("facing", default_facing)))

static func exit_pivot(direction: String) -> Vector3:
	return point(_rows("exits")[direction])

static func turned_rect(offsets: Rect2, pivot: Vector3, turn: float, back := Basis.IDENTITY) -> Rect2:
	var basis: Basis = back * Basis(Vector3.UP, turn)
	var corners: Array[Vector2] = [offsets.position, Vector2(offsets.end.x, offsets.position.y), offsets.end,
		Vector2(offsets.position.x, offsets.end.y)]
	var result := Rect2()
	for i: int in range(corners.size()):
		var turned: Vector3 = pivot + basis * Vector3(corners[i].x, 0.0, corners[i].y)
		var flat := Vector2(turned.x, turned.z)
		result = Rect2(flat, Vector2.ZERO) if i == 0 else result.expand(flat)
	return result

static func stairwell_rect(direction: String, anchor: Dictionary) -> Rect2:
	var reach_rect: Rect2 = footprint(anchor) if anchor.has("way") else rect(_rows("stairwell")[direction])
	return turned_rect(reach_rect, point(anchor), exit_turn(direction, anchor), back_of(anchor))

static func valid_ways(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	var known: Array[String] = kinds()
	for key: Variant in value:
		if key in Grid.SIDES and value[key] == "stairs":
			continue
		if not key in ["up", "down"] or not value[key] in known:
			return false
	return true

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
	var legs: Array = way.get("legs", [])
	if legs.size() != 2:
		return section
	var course: PackedVector3Array = way["course"]
	var back: PackedVector3Array = legs[1]
	back = back.duplicate()
	back.reverse()
	var out := PackedVector3Array(legs[0])
	out.append_array(course.slice(1, -1))
	out.append_array(back)
	if section[int(way["face"][0])].y > section[int(way["face"][1])].y:
		out.reverse()
	return out

static func ground_route(layout: MapLayout, id: String, way: Dictionary) -> PackedVector3Array:
	var dims: Vector2 = layout.dims_of(id)
	var points: PackedVector3Array = local_points(layout, id, walked(way))
	for i: int in points.size():
		points[i] /= Vector3(dims.x, 1.0, dims.y)
	if str(way["lo"]) == id:
		points.reverse()
	return points

