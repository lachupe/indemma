class_name MinimapTracks
extends RefCounted

const PLAIN_TOKEN: StringName = &"warning"
const BLOODY_TOKEN: StringName = &"danger"
const TRAIL_GOLD_TOKEN: StringName = &"warning"
const TRAIL_BLOODY_TOKEN: StringName = &"danger"
const RIM_TOKEN: StringName = &"map_rim"
const DIR_VECTORS: Dictionary = {
	"north": Vector2.UP,
	"east": Vector2.RIGHT,
	"south": Vector2.DOWN,
	"west": Vector2.LEFT,
}

static func colours_for(control: Control) -> Dictionary:
	return {
		"plain": HudStyle.ink(control, PLAIN_TOKEN),
		"bloody": HudStyle.ink(control, BLOODY_TOKEN),
		"trail_gold": HudStyle.ink(control, TRAIL_GOLD_TOKEN),
		"trail_bloody": HudStyle.ink(control, TRAIL_BLOODY_TOKEN),
		"rim": HudStyle.ink(control, RIM_TOKEN),
	}

static func _resolved(colours: Dictionary, control: Control = null) -> Dictionary:
	var out: Dictionary = colours_for(control)
	for key: Variant in colours:
		out[key] = colours[key]
	return out

static func _with_alpha(base: Color, alpha: float) -> Color:
	var copy: Color = base
	copy.a = alpha
	return copy

static func marks_for(data: Dictionary, view: Dictionary, cell_of: Callable, room_shown: Callable, colours: Dictionary = {}) -> Dictionary:
	var trail_dots: Array[Dictionary] = []
	var room_arrows: Array[Dictionary] = []
	var active_arrow: Dictionary = {}
	if data.is_empty() or view.is_empty() or not cell_of.is_valid():
		return {"trail_dots": trail_dots, "room_arrows": room_arrows, "active_arrow": active_arrow}
	var pal: Dictionary = _resolved(colours)
	var plain_colour: Color = pal["plain"]
	var bloody_colour: Color = pal["bloody"]
	var trail_gold: Color = pal["trail_gold"]
	var trail_bloody: Color = pal["trail_bloody"]
	var extent: Vector2 = view.get("size", Vector2.ZERO)
	var step: float = float(view.get("step", 0.0))
	var middle: Vector2 = view.get("middle", Vector2.ZERO)
	var level: int = int(view.get("level", 0))
	if step <= 0.0:
		return {"trail_dots": trail_dots, "room_arrows": room_arrows, "active_arrow": active_arrow}
	var frame := Rect2(Vector2.ZERO, extent).grow(step)
	var followed: Array = TypedRead.arr(data, "followed")
	var prev_room: String = ""
	var prev_at := Vector2.ZERO
	var first_dot: Dictionary = {}
	var dot_radius: float = maxf(1.5, step * 0.11)
	var dot_spacing: float = maxf(4.0, step * 0.28)
	for raw: Variant in followed:
		if not raw is Dictionary:
			continue
		var step_entry: Dictionary = raw
		var room: String = TypedRead.text(step_entry, "room")
		if room.is_empty() or (room_shown.is_valid() and not bool(room_shown.call(room))):
			prev_room = ""
			continue
		var cell: Vector3i = cell_of.call(room)
		if cell.z != level:
			prev_room = ""
			continue
		var at: Vector2 = _screen_pos(cell, extent, middle, step)
		var fade: float = clampf(TypedRead.num(step_entry, "fade", 1.0), 0.12, 1.0)
		var base: Color = bloody_colour if TypedRead.flag(step_entry, "bloody") else plain_colour
		var colour: Color = _with_alpha(base, fade * 0.9)
		if not prev_room.is_empty() and prev_room != room:
			var span: float = prev_at.distance_to(at)
			var pts := PackedVector2Array()
			var count: int = maxi(2, ceili(span / dot_spacing))
			for i: int in range(count):
				var t: float = float(i) / float(count)
				var pt: Vector2 = prev_at.lerp(at, t)
				if frame.has_point(pt):
					pts.append(pt)
			if not pts.is_empty():
				trail_dots.append({"points": pts, "colour": colour, "radius": dot_radius})
		elif first_dot.is_empty() and frame.has_point(at):
			first_dot = {"points": PackedVector2Array([at]), "colour": colour, "radius": dot_radius}
		prev_room = room
		prev_at = at
	if trail_dots.is_empty() and not first_dot.is_empty():
		trail_dots.append(first_dot)
	var cur_room: String = TypedRead.text(data, "current_room")
	if cur_room.is_empty() or (room_shown.is_valid() and not bool(room_shown.call(cur_room))):
		return {"trail_dots": trail_dots, "room_arrows": room_arrows, "active_arrow": active_arrow}
	var cur_cell: Vector3i = cell_of.call(cur_room)
	if cur_cell.z != level:
		return {"trail_dots": trail_dots, "room_arrows": room_arrows, "active_arrow": active_arrow}
	var centre: Vector2 = _screen_pos(cur_cell, extent, middle, step)
	var grouped: Dictionary = {}
	var has_out: Dictionary = {}
	var has_in: Dictionary = {}
	for raw: Variant in TypedRead.arr(data, "room_tracks"):
		if not raw is Dictionary:
			continue
		var entry: Dictionary = raw
		var dir: String = TypedRead.text(entry, "dir").strip_edges().to_lower()
		if dir.is_empty():
			continue
		var is_from: bool = TypedRead.flag(entry, "from")
		var key: String = "%s|%d" % [dir, 1 if is_from else 0]
		var strength: float = clampf(TypedRead.num(entry, "strength", 0.55), 0.2, 1.0)
		var is_bloody: bool = TypedRead.flag(entry, "bloody")
		if not grouped.has(key):
			grouped[key] = {"dir": dir, "from": is_from, "strength": strength, "bloody": is_bloody}
		else:
			var existing: Dictionary = grouped[key]
			existing["strength"] = maxf(float(existing["strength"]), strength)
			existing["bloody"] = bool(existing["bloody"]) or is_bloody
		if is_from:
			has_in[dir] = true
		else:
			has_out[dir] = true
	for key: Variant in grouped:
		var item: Dictionary = grouped[key]
		var dir: String = str(item["dir"])
		var is_from: bool = bool(item["from"])
		var strength: float = float(item["strength"])
		var is_bloody: bool = bool(item["bloody"])
		var both: bool = has_in.has(dir) and has_out.has(dir)
		var base: Color = bloody_colour if is_bloody else plain_colour
		var alpha: float = clampf(0.45 + 0.55 * strength, 0.45, 1.0)
		var colour: Color = _with_alpha(base, alpha)
		var width: float = maxf(1.2, 1.0 + 1.4 * strength)
		var pts: PackedVector2Array
		if dir == "up" or dir == "down":
			var anchor: Vector2 = Minimap.sign_centre(dir, centre, step)
			if both:
				anchor.x += (-1.0 if is_from else 1.0) * maxf(2.5, step * 0.14)
			var tri_h: float = maxf(3.0, step * (0.14 + 0.08 * strength))
			var tri_w: float = tri_h * 0.85
			var vdir: float = -1.0 if dir == "up" else 1.0
			if is_from:
				pts = PackedVector2Array([
					anchor - Vector2(0.0, vdir * tri_h * 0.6),
					anchor + Vector2(tri_w * 0.6, vdir * tri_h * 0.4),
					anchor + Vector2(-tri_w * 0.6, vdir * tri_h * 0.4),
				])
			else:
				pts = PackedVector2Array([
					anchor + Vector2(0.0, vdir * tri_h * 0.6),
					anchor - Vector2(tri_w * 0.6, vdir * tri_h * 0.4),
					anchor + Vector2(tri_w * 0.6, -vdir * tri_h * 0.4),
				])
		elif DIR_VECTORS.has(dir):
			var ahead: Vector2 = DIR_VECTORS[dir]
			var across := Vector2(-ahead.y, ahead.x)
			var lat: Vector2 = across * step * (0.16 if not is_from else -0.16) if both else Vector2.ZERO
			var wing: float = maxf(2.5, step * (0.14 + 0.08 * strength))
			if is_from:
				pts = PackedVector2Array([
					centre + lat + ahead * step * 0.18,
					centre + lat + ahead * step * 0.44 + across * wing,
					centre + lat + ahead * step * 0.44 - across * wing,
				])
			else:
				pts = PackedVector2Array([
					centre + lat + ahead * step * 0.48,
					centre + lat + ahead * step * 0.22 + across * wing,
					centre + lat + ahead * step * 0.22 - across * wing,
				])
		else:
			continue
		room_arrows.append({
			"dir": dir,
			"from": is_from,
			"filled": not is_from,
			"points": pts,
			"colour": colour,
			"width": width,
		})
	var active_dir: String = TypedRead.text(data, "direction").strip_edges().to_lower()
	if TypedRead.flag(data, "tracking") and not active_dir.is_empty():
		var strength: float = clampf(TypedRead.num(data, "strength", 0.55), 0.2, 1.0)
		var is_bloody: bool = TypedRead.flag(data, "bloody")
		var base: Color = trail_bloody if is_bloody else trail_gold
		var alpha: float = clampf(0.55 + 0.45 * strength, 0.55, 1.0)
		var colour: Color = _with_alpha(base, alpha)
		var width: float = maxf(2.0, step * (0.10 + 0.08 * strength))
		if active_dir == "up" or active_dir == "down":
			var anchor: Vector2 = Minimap.sign_centre(active_dir, centre, step)
			var vdir: float = -1.0 if active_dir == "up" else 1.0
			var span: float = maxf(5.0, step * (0.28 + 0.12 * strength))
			var tip: Vector2 = anchor + Vector2(0.0, vdir * span * 0.55)
			var tail: Vector2 = anchor - Vector2(0.0, vdir * span * 0.45)
			var wing: float = maxf(3.5, step * (0.18 + 0.08 * strength))
			active_arrow = {
				"dir": active_dir,
				"stem": PackedVector2Array([tail, tip]),
				"head": PackedVector2Array([tip + Vector2(-wing, -vdir * wing * 0.8), tip, tip + Vector2(wing, -vdir * wing * 0.8)]),
				"colour": colour,
				"width": width,
			}
		elif DIR_VECTORS.has(active_dir):
			var ahead: Vector2 = DIR_VECTORS[active_dir]
			var across := Vector2(-ahead.y, ahead.x)
			var stem_start: Vector2 = centre + ahead * step * 0.08
			var stem_end: Vector2 = centre + ahead * step * (0.48 + 0.18 * strength)
			var tip: Vector2 = centre + ahead * step * (0.68 + 0.22 * strength)
			var head_w: float = maxf(4.0, step * (0.22 + 0.10 * strength))
			var head_base: Vector2 = stem_end - ahead * maxf(2.0, step * 0.08)
			active_arrow = {
				"dir": active_dir,
				"stem": PackedVector2Array([stem_start, stem_end]),
				"head": PackedVector2Array([tip, head_base + across * head_w, head_base - across * head_w]),
				"colour": colour,
				"width": width,
			}
	return {"trail_dots": trail_dots, "room_arrows": room_arrows, "active_arrow": active_arrow}

static func draw(canvas: CanvasItem, marks: Dictionary, colours: Dictionary = {}) -> void:
	var pal: Dictionary = _resolved(colours, canvas as Control)
	var plain_colour: Color = pal["plain"]
	var trail_gold: Color = pal["trail_gold"]
	var rim_base: Color = pal["rim"]
	for dot: Dictionary in TypedRead.arr(marks, "trail_dots"):
		var radius: float = float(dot.get("radius", 2.0))
		var colour: Color = dot.get("colour", plain_colour)
		var dot_rim: Color = _with_alpha(rim_base, colour.a * 0.85)
		for pt: Vector2 in dot.get("points", PackedVector2Array()):
			canvas.draw_circle(pt, radius + 0.9, dot_rim)
			canvas.draw_circle(pt, radius, colour)
	for arrow: Dictionary in TypedRead.arr(marks, "room_arrows"):
		var pts: PackedVector2Array = arrow.get("points", PackedVector2Array())
		if pts.size() < 3:
			continue
		var colour: Color = arrow.get("colour", plain_colour)
		var width: float = float(arrow.get("width", 1.5))
		var loop: PackedVector2Array = pts.duplicate()
		loop.append(pts[0])
		var arrow_rim: Color = _with_alpha(rim_base, colour.a * 0.9)
		if bool(arrow.get("filled", true)):
			canvas.draw_polyline(loop, arrow_rim, width + 1.4, true)
			canvas.draw_colored_polygon(pts, colour)
		else:
			canvas.draw_polyline(loop, arrow_rim, width + 1.8, true)
			canvas.draw_polyline(loop, colour, width, true)
	var active: Dictionary = TypedRead.dict(marks, "active_arrow")
	if active.is_empty():
		return
	var stem: PackedVector2Array = active.get("stem", PackedVector2Array())
	var head: PackedVector2Array = active.get("head", PackedVector2Array())
	var colour: Color = active.get("colour", trail_gold)
	var width: float = float(active.get("width", 2.5))
	var rim: Color = _with_alpha(rim_base, colour.a * 0.9)
	if stem.size() >= 2:
		canvas.draw_line(stem[0], stem[1], rim, width + 2.2, true)
		canvas.draw_line(stem[0], stem[1], colour, width, true)
	var dir: String = TypedRead.text(active, "dir")
	if dir == "up" or dir == "down":
		if head.size() >= 3:
			canvas.draw_polyline(head, rim, width + 2.0, true)
			canvas.draw_polyline(head, colour, width, true)
	elif head.size() >= 3:
		var loop: PackedVector2Array = head.duplicate()
		loop.append(head[0])
		canvas.draw_polyline(loop, rim, 2.2, true)
		canvas.draw_colored_polygon(head, colour)

static func _screen_pos(cell: Vector3i, extent: Vector2, middle: Vector2, step: float) -> Vector2:
	return extent * 0.5 + Vector2(cell.x - middle.x, middle.y - cell.y) * step
