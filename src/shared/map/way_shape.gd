class_name WayShape
extends RefCounted
const LapSpy_way_shape = preload("res://tools/lap_spy.gd")

const TABLE: String = "res://data/props/way_shapes.json"

const FLOOR_RISE: String = "floor_rise"
const REACH: String = "reach"
const FOOT_BY: String = "foot_by"
const FOOT_LAND: String = "land"
const MOUTH_AT: String = "mouth_at"
const ARRIVE_AT: String = "arrive_at"

const FINISH_NATURAL: String = "natural"

const FINISH_ROUGH: String = "rough"

const FINISHED: String = "finished"

static func _table() -> Dictionary:
	LapSpy_way_shape.lap("way_shape:20")
	var parsed: Variant = JsonFile.fixed(TABLE)
	LapSpy_way_shape.lap("way_shape:21")
	if not parsed is Dictionary:
		LapSpy_way_shape.lap("way_shape:22")
		push_error("WayShape: %s is missing or not an object" % TABLE)
		LapSpy_way_shape.lap("way_shape:23")
		return {}
	LapSpy_way_shape.lap("way_shape:24")
	return parsed

static func _rows(name: String) -> Dictionary:
	LapSpy_way_shape.lap("way_shape:27")
	return _table()[name]

static func _names(row: String) -> Array[String]:
	LapSpy_way_shape.lap("way_shape:30")
	var out: Array[String] = []
	LapSpy_way_shape.lap("way_shape:31")
	out.assign(_table()[row])
	LapSpy_way_shape.lap("way_shape:32")
	return out

static func _number(name: String) -> float:
	LapSpy_way_shape.lap("way_shape:35")
	return float(_rows("numbers")[name])

static func kinds() -> Array[String]:
	LapSpy_way_shape.lap("way_shape:38")
	return _names("kinds")

static func climbed() -> Array[String]:
	LapSpy_way_shape.lap("way_shape:41")
	return _names("climbed")

static func open_air_faced() -> Array[String]:
	LapSpy_way_shape.lap("way_shape:44")
	return _names("open_air_faced")

static func overhead_marks() -> Array[String]:
	LapSpy_way_shape.lap("way_shape:47")
	return _names("overhead_marks")

static func standing_over_marks() -> Array[String]:
	LapSpy_way_shape.lap("way_shape:50")
	return _names("standing_over_marks")

static func built_spaces() -> Array[String]:
	LapSpy_way_shape.lap("way_shape:53")
	return _names("built_spaces")

static func title(kind: String) -> String:
	LapSpy_way_shape.lap("way_shape:56")
	return str(_rows("titles").get(kind, kind))

static func size(kind: String) -> Vector2:
	LapSpy_way_shape.lap("way_shape:59")
	var sizes: Dictionary = _rows("sizes")
	LapSpy_way_shape.lap("way_shape:60")
	return pair(sizes.get(kind, sizes["stairs"]))

static func trail() -> Dictionary:
	LapSpy_way_shape.lap("way_shape:63")
	return _rows("trail").duplicate(true)

static func trail_width() -> float:
	LapSpy_way_shape.lap("way_shape:66")
	var width: float = _rows("trail")["width"]
	LapSpy_way_shape.lap("way_shape:67")
	return width

static func exit_place(direction: String) -> Dictionary:
	LapSpy_way_shape.lap("way_shape:70")
	var place: Dictionary = _rows("exits").get(direction, {})
	LapSpy_way_shape.lap("way_shape:71")
	return place.duplicate(true)

static func hole_row(kind: String) -> Dictionary:
	LapSpy_way_shape.lap("way_shape:74")
	var row: Dictionary = _rows("holes").get(kind, {})
	LapSpy_way_shape.lap("way_shape:75")
	return row.duplicate(true)

static func round_hole(anchor: Dictionary) -> bool:
	LapSpy_way_shape.lap("way_shape:78")
	return bool(hole_row(str(anchor.get("way", ""))).get("round", false))

static func default_hole() -> Rect2:
	LapSpy_way_shape.lap("way_shape:81")
	return rect(_table()["hole"])

static func upright_facing() -> Vector3:
	LapSpy_way_shape.lap("way_shape:84")
	var facing: Array = _table()["climb_facing"]
	LapSpy_way_shape.lap("way_shape:85")
	return Vector3(float(facing[0]), float(facing[1]), float(facing[2]))

static func grand_winding(whole: Vector2) -> bool:
	LapSpy_way_shape.lap("way_shape:88")
	return whole.x >= size("winding").x * 2.0 and is_equal_approx(whole.x, whole.y)

static func grand_steps() -> int:
	LapSpy_way_shape.lap("way_shape:91")
	return int(_number("grand_winding_steps"))

static func grand_height(i: int, up: bool, rise: float) -> float:
	LapSpy_way_shape.lap("way_shape:94")
	return (i + 1 if up else -i) * rise

static func grand_spoke(step: float, up: bool) -> Vector3:
	LapSpy_way_shape.lap("way_shape:97")
	var angle: float = step * TAU / grand_steps()
	LapSpy_way_shape.lap("way_shape:98")
	return Vector3((-1.0 if up else 1.0) * sin(angle), 0.0, -cos(angle))

static func winding_steps() -> int:
	LapSpy_way_shape.lap("way_shape:101")
	return int(_number("winding_steps"))

static func stair_most() -> float:
	LapSpy_way_shape.lap("way_shape:104")
	return Grid.LEVEL_HEIGHT * _number("stair_most_storeys")

static func ladder_most() -> float:
	LapSpy_way_shape.lap("way_shape:107")
	return Grid.LEVEL_HEIGHT * _number("ladder_most_storeys")

static func wall_kit() -> float:
	LapSpy_way_shape.lap("way_shape:110")
	return _number("wall_kit")

static func wall_natural() -> float:
	LapSpy_way_shape.lap("way_shape:113")
	return _number("wall_natural")

static func wall_canopy() -> float:
	LapSpy_way_shape.lap("way_shape:116")
	return _number("wall_canopy")

static func wall_open() -> float:
	LapSpy_way_shape.lap("way_shape:119")
	return _number("wall_open")

static func seam_at() -> float:
	LapSpy_way_shape.lap("way_shape:122")
	return _number("seam_at")

static func seam_half() -> float:
	LapSpy_way_shape.lap("way_shape:125")
	return _number("seam_half")

static func seam_depth() -> float:
	LapSpy_way_shape.lap("way_shape:128")
	return _number("seam_depth")

static func longest_step() -> float:
	LapSpy_way_shape.lap("way_shape:131")
	return _number("longest_step")

static func opening_margin() -> float:
	LapSpy_way_shape.lap("way_shape:134")
	return _number("opening_margin")

static func deck_width() -> float:
	LapSpy_way_shape.lap("way_shape:137")
	return _number("deck_width")

static func hole_rim() -> float:
	LapSpy_way_shape.lap("way_shape:140")
	return _number("hole_rim")

static func ladder_lean() -> float:
	LapSpy_way_shape.lap("way_shape:143")
	return _number("ladder_lean")

static func width() -> float:
	LapSpy_way_shape.lap("way_shape:146")
	return _number("width")

static func lane_edge() -> float:
	LapSpy_way_shape.lap("way_shape:149")
	return _number("lane_edge")

static func way_kept() -> float:
	LapSpy_way_shape.lap("way_shape:152")
	return _number("way_kept")

static func model_widest() -> float:
	LapSpy_way_shape.lap("way_shape:155")
	return _number("model_widest")

static func path_grade() -> float:
	LapSpy_way_shape.lap("way_shape:158")
	return _number("path_grade")

static func ledge_into() -> float:
	LapSpy_way_shape.lap("way_shape:161")
	return _number("ledge_into")

static func pair(values: Array) -> Vector2:
	LapSpy_way_shape.lap("way_shape:164")
	return Vector2(float(values[0]), float(values[1]))

static func rect(values: Array) -> Rect2:
	LapSpy_way_shape.lap("way_shape:167")
	return Rect2(float(values[0]), float(values[1]), float(values[2]), float(values[3]))

static func way_seconds(on_way: float, duration: float) -> float:
	LapSpy_way_shape.lap("way_shape:170")
	return clampf(duration * (1.0 + maxf(on_way, 0.0) / _number("way_step")), duration, maxf(duration, _number("way_most")))

static func arrow_only(anchor: Dictionary) -> bool:
	LapSpy_way_shape.lap("way_shape:173")
	return str(anchor.get("facing_way", "")) == "arrow"

static func has_down_opening(anchor: Dictionary) -> bool:
	LapSpy_way_shape.lap("way_shape:176")
	return anchor.has("way") and not anchor.has("ground_way") and not bool(anchor.get("no_opening", false))

static func drawn_room_end(anchor: Dictionary) -> bool:
	LapSpy_way_shape.lap("way_shape:179")
	return anchor.has("way") and not arrow_only(anchor) and not anchor.has("ground_way")

static func reach_of(anchor: Dictionary, direction: String) -> float:
	LapSpy_way_shape.lap("way_shape:182")
	if not drawn_room_end(anchor) or not anchor.has(REACH):
		LapSpy_way_shape.lap("way_shape:183")
		push_error("WayShape.reach_of: %s %s end at %s toward %s has no room reach" % [
			direction, anchor.get("way", ""), anchor.get("at", []), anchor.get("to", anchor.get("facing_to", ""))])
		LapSpy_way_shape.lap("way_shape:185")
		return NAN
	LapSpy_way_shape.lap("way_shape:186")
	return float(anchor[REACH])

static func foot_of(anchor: Dictionary) -> float:
	LapSpy_way_shape.lap("way_shape:189")
	return point(anchor).y + float(anchor.get(FLOOR_RISE, 0.0))

static func top_of(anchor: Dictionary, direction: String) -> float:
	LapSpy_way_shape.lap("way_shape:192")
	var height: float = reach_of(anchor, direction)
	LapSpy_way_shape.lap("way_shape:193")
	return foot_of(anchor) + (height if direction == "up" else -height)

static func climb_facing(anchor: Dictionary, direction: String) -> Vector3:
	LapSpy_way_shape.lap("way_shape:196")
	if not anchor.has("ground_route"):
		LapSpy_way_shape.lap("way_shape:197")
		return upright_facing()
	LapSpy_way_shape.lap("way_shape:198")
	var route_points: PackedVector3Array = anchor["ground_route"]
	LapSpy_way_shape.lap("way_shape:199")
	if route_points.size() < 2:
		LapSpy_way_shape.lap("way_shape:200")
		return upright_facing()
	LapSpy_way_shape.lap("way_shape:201")
	var low: Vector3 = route_points[0]
	LapSpy_way_shape.lap("way_shape:202")
	var high: Vector3 = route_points[0]
	LapSpy_way_shape.lap("way_shape:203")
	for p: Vector3 in route_points:
		LapSpy_way_shape.lap("way_shape:204")
		if p.y < low.y:
			LapSpy_way_shape.lap("way_shape:205")
			low = p
		LapSpy_way_shape.lap("way_shape:206")
		if p.y > high.y:
			LapSpy_way_shape.lap("way_shape:207")
			high = p
	LapSpy_way_shape.lap("way_shape:208")
	var uphill := Vector3(high.x - low.x, 0.0, high.z - low.z)
	LapSpy_way_shape.lap("way_shape:209")
	if uphill.length() < _number("flat_climb"):
		LapSpy_way_shape.lap("way_shape:210")
		return upright_facing()
	LapSpy_way_shape.lap("way_shape:211")
	return (turned(direction, anchor).inverse() * uphill).normalized()

static func size_of(anchor: Dictionary) -> Vector2:
	LapSpy_way_shape.lap("way_shape:214")
	var stated: Array = anchor.get("size", [])
	LapSpy_way_shape.lap("way_shape:215")
	if stated.size() == 2:
		LapSpy_way_shape.lap("way_shape:216")
		return Vector2(float(stated[0]), float(stated[1]))
	LapSpy_way_shape.lap("way_shape:217")
	return size(str(anchor.get("way", "stairs")))

static func footprint(anchor: Dictionary) -> Rect2:
	LapSpy_way_shape.lap("way_shape:220")
	var whole: Vector2 = size_of(anchor)
	LapSpy_way_shape.lap("way_shape:221")
	return Rect2(-whole / 2.0, whole)

static func hole(anchor: Dictionary) -> Rect2:
	LapSpy_way_shape.lap("way_shape:224")
	var whole: Vector2 = size_of(anchor)
	LapSpy_way_shape.lap("way_shape:225")
	var back: float = whole.y / 2.0
	LapSpy_way_shape.lap("way_shape:226")
	var row: Dictionary = _rows("holes").get(str(anchor.get("way", "")), {})
	LapSpy_way_shape.lap("way_shape:227")
	match str(row.get("cut", "whole")):
		"back":
			LapSpy_way_shape.lap("way_shape:229")
			return Rect2(float(row["x"]), back - float(row["from_back"]), float(row["width"]), float(row["depth"]))
		"sides":
			LapSpy_way_shape.lap("way_shape:231")
			return Rect2(-whole.x / 2.0 + float(row["side"]), back - float(row["from_back"]), whole.x - float(row["side"]) * 2.0,
				float(row["depth"]))
		"middle":
			LapSpy_way_shape.lap("way_shape:234")
			var rim: float = hole_rim()
			LapSpy_way_shape.lap("way_shape:235")
			var cut := Vector2(minf(whole.x - rim, float(row["most"])), minf(whole.y - rim, float(row["most"])))
			LapSpy_way_shape.lap("way_shape:236")
			return Rect2(-cut / 2.0, cut)
		"rect":
			LapSpy_way_shape.lap("way_shape:238")
			return rect(row["rect"])
		"front":
			LapSpy_way_shape.lap("way_shape:240")
			var run := Vector2(whole.x, whole.y - float(row["front"]))
			LapSpy_way_shape.lap("way_shape:241")
			var lid: Dictionary = row.get("under_door", {}) if bool(anchor.get("way_door", false)) else {}
			LapSpy_way_shape.lap("way_shape:242")
			if not lid.is_empty():
				LapSpy_way_shape.lap("way_shape:243")
				run = run.min(Vector2(float(lid["width"]), float(lid["depth"])))
			LapSpy_way_shape.lap("way_shape:244")
			return Rect2(-run.x / 2.0, -back + float(row["front"]), run.x, run.y)
		"none":
			LapSpy_way_shape.lap("way_shape:246")
			return Rect2()
	LapSpy_way_shape.lap("way_shape:247")
	return Rect2(-whole / 2.0, whole)

static func opening(anchor: Dictionary) -> Vector3:
	LapSpy_way_shape.lap("way_shape:250")
	var cut: Rect2 = hole(anchor).grow(opening_margin())
	LapSpy_way_shape.lap("way_shape:251")
	return Vector3(cut.get_center().x, 0.0, cut.get_center().y)

static func mouth(anchor: Dictionary) -> Vector3:
	LapSpy_way_shape.lap("way_shape:254")
	var at: Variant = anchor.get(MOUTH_AT)
	LapSpy_way_shape.lap("way_shape:255")
	if at is Array and (at as Array).size() == 2:
		LapSpy_way_shape.lap("way_shape:256")
		return Vector3(float(at[0]), 0.0, float(at[1]))
	LapSpy_way_shape.lap("way_shape:257")
	return Vector3(0.0, 0.0, -size_of(anchor).y / 2.0 - _number("mouth"))

static func arrive(anchor: Dictionary) -> Vector3:
	LapSpy_way_shape.lap("way_shape:260")
	var at: Variant = anchor.get(ARRIVE_AT)
	LapSpy_way_shape.lap("way_shape:261")
	if at is Array and (at as Array).size() == 2:
		LapSpy_way_shape.lap("way_shape:262")
		return Vector3(float(at[0]), 0.0, float(at[1]))
	LapSpy_way_shape.lap("way_shape:263")
	return mouth(anchor)

const BACK: String = "back"

static func back_of(anchor: Dictionary) -> Basis:
	LapSpy_way_shape.lap("way_shape:268")
	var back: Array = anchor.get(BACK, [1.0, 1.0])
	LapSpy_way_shape.lap("way_shape:269")
	return Basis.from_scale(Vector3(float(back[0]), 1.0, float(back[1])))

static func turned(direction: String, anchor: Dictionary) -> Basis:
	LapSpy_way_shape.lap("way_shape:272")
	return back_of(anchor) * Basis(Vector3.UP, exit_turn(direction, anchor))

static func in_room(direction: String, anchor: Dictionary, local: Vector3) -> Vector3:
	LapSpy_way_shape.lap("way_shape:275")
	return point(anchor) + turned(direction, anchor) * local

static func frame(direction: String, anchor: Dictionary) -> Transform3D:
	LapSpy_way_shape.lap("way_shape:278")
	return Transform3D(turned(direction, anchor), point(anchor) * Vector3(1.0, 0.0, 1.0) + Vector3.UP * foot_of(anchor))

static func walk_in_room(direction: String, anchor: Dictionary, local: Vector3) -> Vector3:
	LapSpy_way_shape.lap("way_shape:281")
	return in_room(direction, anchor, local) if anchor.has("ground_route") else frame(direction, anchor) * local

static func ground_in_frame(way_frame: Transform3D, room_height: float, local: Vector3) -> float:
	LapSpy_way_shape.lap("way_shape:284")
	var at: Vector3 = way_frame * local
	LapSpy_way_shape.lap("way_shape:285")
	return (way_frame.affine_inverse() * Vector3(at.x, room_height, at.z)).y

static func stand(anchor: Dictionary, direction: String) -> Vector2:
	LapSpy_way_shape.lap("way_shape:288")
	var rows: Dictionary = _rows("stands").get(str(anchor.get("way", "")), {})
	LapSpy_way_shape.lap("way_shape:289")
	if rows.is_empty():
		LapSpy_way_shape.lap("way_shape:290")
		return Vector2.ZERO
	LapSpy_way_shape.lap("way_shape:291")
	var row: Dictionary = rows["up" if direction == "up" else "down"]
	LapSpy_way_shape.lap("way_shape:292")
	var along: float = size_of(anchor).y / 2.0 if row["from"] is String else float(row["from"])
	LapSpy_way_shape.lap("way_shape:293")
	for less: Variant in row["less"]:
		LapSpy_way_shape.lap("way_shape:294")
		along -= float(less["ladder_lean"]) * ladder_lean() if less is Dictionary else float(less)
	LapSpy_way_shape.lap("way_shape:295")
	return Vector2(float(row["x"]), along)

static func route(anchor: Dictionary, direction: String) -> PackedVector3Array:
	LapSpy_way_shape.lap("way_shape:298")
	var kind: String = str(anchor.get("way", "stairs"))
	LapSpy_way_shape.lap("way_shape:299")
	var back: float = size_of(anchor).y / 2.0
	LapSpy_way_shape.lap("way_shape:300")
	var up: bool = direction == "up"
	LapSpy_way_shape.lap("way_shape:301")
	var sign_y: float = 1.0 if up else -1.0
	LapSpy_way_shape.lap("way_shape:302")
	var points := PackedVector3Array()
	LapSpy_way_shape.lap("way_shape:303")
	if anchor.has("ground_route"):
		LapSpy_way_shape.lap("way_shape:304")
		var into: Basis = turned(direction, anchor).inverse()
		LapSpy_way_shape.lap("way_shape:305")
		for p: Vector3 in anchor["ground_route"] as PackedVector3Array:
			LapSpy_way_shape.lap("way_shape:306")
			points.append(into * (p - point(anchor)))
		LapSpy_way_shape.lap("way_shape:307")
		return points
	LapSpy_way_shape.lap("way_shape:308")
	if arrow_only(anchor):
		LapSpy_way_shape.lap("way_shape:309")
		points.append(Vector3(0.0, 0.0, 0.0))
		LapSpy_way_shape.lap("way_shape:310")
		points.append(mouth(anchor))
		LapSpy_way_shape.lap("way_shape:311")
		return points
	LapSpy_way_shape.lap("way_shape:312")
	if kind in climbed() or kind == "water":
		LapSpy_way_shape.lap("way_shape:313")
		var at: Vector2 = stand(anchor, direction)
		LapSpy_way_shape.lap("way_shape:314")
		points.append(Vector3(at.x, sign_y * minf(_number("emerge_climb"), reach_of(anchor, direction)), at.y))
		LapSpy_way_shape.lap("way_shape:315")
		points.append(Vector3(at.x, 0.0, at.y))
	elif kind == "winding" and grand_winding(size_of(anchor)):
		LapSpy_way_shape.lap("way_shape:317")
		var radius: float = back * 0.72
		LapSpy_way_shape.lap("way_shape:318")
		var rise: float = reach_of(anchor, direction) / grand_steps()
		LapSpy_way_shape.lap("way_shape:319")
		for i: int in range((grand_steps() >> 1) - 1, -1, -1):
			LapSpy_way_shape.lap("way_shape:320")
			points.append(grand_spoke(i + 0.5, up) * radius + Vector3.UP * grand_height(i, up, rise))
		LapSpy_way_shape.lap("way_shape:321")
		points.append(grand_spoke(0.5, up) * (back - 0.2) + Vector3.UP * grand_height(0, up, rise))
	elif kind == "winding":
		LapSpy_way_shape.lap("way_shape:323")
		var steps: int = winding_steps()
		LapSpy_way_shape.lap("way_shape:324")
		var radius: float = float(_rows("routes")["winding_radius"])
		LapSpy_way_shape.lap("way_shape:325")
		var rise: float = reach_of(anchor, direction) / steps
		LapSpy_way_shape.lap("way_shape:326")
		var sx: float = 1.0 if up else -1.0
		LapSpy_way_shape.lap("way_shape:327")
		for i: int in range(steps >> 1, -1, -1):
			LapSpy_way_shape.lap("way_shape:328")
			var angle: float = (i + 0.5) * TAU / steps
			LapSpy_way_shape.lap("way_shape:329")
			points.append(Vector3(sx * sin(angle) * radius, sign_y * (i + 1) * rise, -cos(angle) * radius))
	else:
		LapSpy_way_shape.lap("way_shape:331")
		var start: float = -back if up else -back + float(_rows("routes")["walk_down_start"])
		LapSpy_way_shape.lap("way_shape:332")
		var tall: float = reach_of(anchor, direction)
		LapSpy_way_shape.lap("way_shape:333")
		var emerge: float = minf(_number("emerge_walk"), tall)
		LapSpy_way_shape.lap("way_shape:334")
		points.append(Vector3(0.0, sign_y * emerge, lerpf(start, back, emerge / tall)))
		LapSpy_way_shape.lap("way_shape:335")
		points.append(Vector3(0.0, 0.0, start))
	LapSpy_way_shape.lap("way_shape:336")
	points.append(mouth(anchor))
	LapSpy_way_shape.lap("way_shape:337")
	return points

static func reach(direction: String) -> float:
	LapSpy_way_shape.lap("way_shape:340")
	return Grid.LEVEL_HEIGHT - _number("top_gap") if direction == "up" else Grid.LEVEL_HEIGHT

static func shell_cut(anchor: Dictionary) -> bool:
	LapSpy_way_shape.lap("way_shape:343")
	return bool(anchor.get("shell_cut", false))

static func hatch(anchor: Dictionary, direction: String) -> Dictionary:
	LapSpy_way_shape.lap("way_shape:346")
	var lids: Dictionary = _rows("hatches")
	LapSpy_way_shape.lap("way_shape:347")
	if anchor.has("ground_way") and not arrow_only(anchor):
		LapSpy_way_shape.lap("way_shape:348")
		var lid: Dictionary = lids["ground"]
		LapSpy_way_shape.lap("way_shape:349")
		return {"center": Vector3(float(lid["center"][0]), float(lid["center"][1]), float(lid["center"][2])), "size": pair(lid["size"])}
	LapSpy_way_shape.lap("way_shape:350")
	if not drawn_room_end(anchor):
		LapSpy_way_shape.lap("way_shape:351")
		return {}
	LapSpy_way_shape.lap("way_shape:352")
	var whole: Vector2 = size_of(anchor)
	LapSpy_way_shape.lap("way_shape:353")
	var back: float = whole.y / 2.0
	LapSpy_way_shape.lap("way_shape:354")
	if direction == "up":
		LapSpy_way_shape.lap("way_shape:355")
		var top: float = reach_of(anchor, direction) - float(lids["below_top"])
		LapSpy_way_shape.lap("way_shape:356")
		var row: Dictionary = lids["up"].get(str(anchor.get("way", "")), lids["other"])
		LapSpy_way_shape.lap("way_shape:357")
		var along: float = float(row["z"]) if row.has("z") else back - float(row["from_back"])
		LapSpy_way_shape.lap("way_shape:358")
		var wide: Vector2 = pair(row["size"]) if row.has("size") \
			else Vector2(minf(whole.x - float(row["narrower"]), float(row["widest"])), float(row["depth"]))
		LapSpy_way_shape.lap("way_shape:360")
		return {"center": Vector3(0.0, top, along), "size": wide}
	LapSpy_way_shape.lap("way_shape:361")
	var cut: Rect2 = hole(anchor).grow(opening_margin())
	LapSpy_way_shape.lap("way_shape:362")
	return {"center": Vector3(cut.get_center().x, float(lids["down_y"]), cut.get_center().y), "size": cut.size}

static func finish(hewn: bool, masonry: String, in_rock: bool, natural_ground: bool) -> String:
	LapSpy_way_shape.lap("way_shape:365")
	if hewn:
		LapSpy_way_shape.lap("way_shape:366")
		return FINISH_ROUGH
	LapSpy_way_shape.lap("way_shape:367")
	if masonry == "natural":
		LapSpy_way_shape.lap("way_shape:368")
		return FINISH_NATURAL
	LapSpy_way_shape.lap("way_shape:369")
	if in_rock:
		LapSpy_way_shape.lap("way_shape:370")
		return FINISHED
	LapSpy_way_shape.lap("way_shape:371")
	return FINISH_NATURAL if natural_ground else FINISHED

static func point(anchor: Dictionary) -> Vector3:
	LapSpy_way_shape.lap("way_shape:374")
	var at: Array = anchor.get("at", [0.0, 0.0])
	LapSpy_way_shape.lap("way_shape:375")
	return Vector3(float(at[0]), float(at[2]) if at.size() > 2 else 0.0, -float(at[1]))

static func exit_turn(direction: String, anchor: Dictionary) -> float:
	LapSpy_way_shape.lap("way_shape:378")
	var default_facing: float = float(_rows("exits")[direction]["facing"])
	LapSpy_way_shape.lap("way_shape:379")
	return deg_to_rad(default_facing - float(anchor.get("facing", default_facing)))

static func exit_pivot(direction: String) -> Vector3:
	LapSpy_way_shape.lap("way_shape:382")
	return point(_rows("exits")[direction])

static func turned_rect(offsets: Rect2, pivot: Vector3, turn: float, back := Basis.IDENTITY) -> Rect2:
	LapSpy_way_shape.lap("way_shape:385")
	var basis: Basis = back * Basis(Vector3.UP, turn)
	LapSpy_way_shape.lap("way_shape:386")
	var corners: Array[Vector2] = [offsets.position, Vector2(offsets.end.x, offsets.position.y), offsets.end,
		Vector2(offsets.position.x, offsets.end.y)]
	LapSpy_way_shape.lap("way_shape:388")
	var result := Rect2()
	LapSpy_way_shape.lap("way_shape:389")
	for i: int in range(corners.size()):
		LapSpy_way_shape.lap("way_shape:390")
		var turned: Vector3 = pivot + basis * Vector3(corners[i].x, 0.0, corners[i].y)
		LapSpy_way_shape.lap("way_shape:391")
		var flat := Vector2(turned.x, turned.z)
		LapSpy_way_shape.lap("way_shape:392")
		result = Rect2(flat, Vector2.ZERO) if i == 0 else result.expand(flat)
	LapSpy_way_shape.lap("way_shape:393")
	return result

static func stairwell_rect(direction: String, anchor: Dictionary) -> Rect2:
	LapSpy_way_shape.lap("way_shape:396")
	var reach_rect: Rect2 = footprint(anchor) if anchor.has("way") else rect(_rows("stairwell")[direction])
	LapSpy_way_shape.lap("way_shape:397")
	return turned_rect(reach_rect, point(anchor), exit_turn(direction, anchor), back_of(anchor))

static func valid_ways(value: Variant) -> bool:
	LapSpy_way_shape.lap("way_shape:400")
	if not value is Dictionary:
		LapSpy_way_shape.lap("way_shape:401")
		return false
	LapSpy_way_shape.lap("way_shape:402")
	var known: Array[String] = kinds()
	LapSpy_way_shape.lap("way_shape:403")
	for key: Variant in value:
		LapSpy_way_shape.lap("way_shape:404")
		if key in Grid.SIDES and value[key] == "stairs":
			LapSpy_way_shape.lap("way_shape:405")
			continue
		LapSpy_way_shape.lap("way_shape:406")
		if not key in ["up", "down"] or not value[key] in known:
			LapSpy_way_shape.lap("way_shape:407")
			return false
	LapSpy_way_shape.lap("way_shape:408")
	return true

static func local_faces(id: String, way: Dictionary) -> Array:
	LapSpy_way_shape.lap("way_shape:411")
	var faces: Array = way.get("faces", [])
	LapSpy_way_shape.lap("way_shape:412")
	if str(way["lo"]) == id:
		LapSpy_way_shape.lap("way_shape:413")
		return faces
	LapSpy_way_shape.lap("way_shape:414")
	var n: int = (way["profile"] as PackedVector3Array).size()
	LapSpy_way_shape.lap("way_shape:415")
	var out: Array = []
	LapSpy_way_shape.lap("way_shape:416")
	for face: Array in faces:
		LapSpy_way_shape.lap("way_shape:417")
		out.append([n - 1 - int(face[1]), n - 1 - int(face[0])])
	LapSpy_way_shape.lap("way_shape:418")
	return out

static func local_profile(layout: MapLayout, id: String, way: Dictionary) -> PackedVector3Array:
	LapSpy_way_shape.lap("way_shape:421")
	var out: PackedVector3Array = local_points(layout, id, way["profile"])
	LapSpy_way_shape.lap("way_shape:422")
	if str(way["lo"]) != id:
		LapSpy_way_shape.lap("way_shape:423")
		out.reverse()
	LapSpy_way_shape.lap("way_shape:424")
	return out

static func local_points(layout: MapLayout, id: String, points: PackedVector3Array) -> PackedVector3Array:
	LapSpy_way_shape.lap("way_shape:427")
	var middle: Vector2 = layout.rect_of(id).get_center()
	LapSpy_way_shape.lap("way_shape:428")
	var base := Vector3(middle.x * Grid.SIZE, layout.ground.stand_height(id), -middle.y * Grid.SIZE)
	LapSpy_way_shape.lap("way_shape:429")
	var out := PackedVector3Array()
	LapSpy_way_shape.lap("way_shape:430")
	for p: Vector3 in points:
		LapSpy_way_shape.lap("way_shape:431")
		out.append(p - base)
	LapSpy_way_shape.lap("way_shape:432")
	return out

static func walked(way: Dictionary) -> PackedVector3Array:
	LapSpy_way_shape.lap("way_shape:435")
	var section: PackedVector3Array = way["profile"]
	LapSpy_way_shape.lap("way_shape:436")
	var legs: Array = way.get("legs", [])
	LapSpy_way_shape.lap("way_shape:437")
	if legs.size() != 2:
		LapSpy_way_shape.lap("way_shape:438")
		return section
	LapSpy_way_shape.lap("way_shape:439")
	var course: PackedVector3Array = way["course"]
	LapSpy_way_shape.lap("way_shape:440")
	var back: PackedVector3Array = legs[1]
	LapSpy_way_shape.lap("way_shape:441")
	back = back.duplicate()
	LapSpy_way_shape.lap("way_shape:442")
	back.reverse()
	LapSpy_way_shape.lap("way_shape:443")
	var out := PackedVector3Array(legs[0])
	LapSpy_way_shape.lap("way_shape:444")
	out.append_array(course.slice(1, -1))
	LapSpy_way_shape.lap("way_shape:445")
	out.append_array(back)
	LapSpy_way_shape.lap("way_shape:446")
	if section[int(way["face"][0])].y > section[int(way["face"][1])].y:
		LapSpy_way_shape.lap("way_shape:447")
		out.reverse()
	LapSpy_way_shape.lap("way_shape:448")
	return out

static func ground_route(layout: MapLayout, id: String, way: Dictionary) -> PackedVector3Array:
	LapSpy_way_shape.lap("way_shape:451")
	var dims: Vector2 = layout.dims_of(id)
	LapSpy_way_shape.lap("way_shape:452")
	var points: PackedVector3Array = local_points(layout, id, walked(way))
	LapSpy_way_shape.lap("way_shape:453")
	for i: int in points.size():
		LapSpy_way_shape.lap("way_shape:454")
		points[i] /= Vector3(dims.x, 1.0, dims.y)
	LapSpy_way_shape.lap("way_shape:455")
	if str(way["lo"]) == id:
		LapSpy_way_shape.lap("way_shape:456")
		points.reverse()
	LapSpy_way_shape.lap("way_shape:457")
	return points

