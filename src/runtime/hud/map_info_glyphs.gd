class_name MapInfoGlyphs
extends RefCounted
# Map info's marks on the minimap (FEAT.495 slice 4; storage map-split DECISION 4.1 and 4.4, F10 "No own art from
# MMapper ... ours are line glyphs in the minimap's paper-map style"): notes, herbs, mob and load flags, the exit kinds'
# dotted walls and the dark / no-ride / no-sundeath marks, drawn as vector lines into any CanvasItem, coloured only
# through palette tokens (`ink`, a Callable token -> Color, as Minimap.ink).
#
# Each glyph is one drawing in a box two units across centred on the origin, y down; draw() scales it to `size`
# pixels. The candidates the icon sheet (tools/map_info_sheet.gd) puts before the user, side by side:
#   glyph styles   BADGE  a paper disc ringed in the kind's colour, the glyph in dark ink, its body in the colour
#                  BARE   the glyph's lines alone in the kind's colour over a dark rim
#                  SOLID  the glyph's body filled in the kind's colour, heavy lines, over a dark rim
#   exit walls     WALL_MMAPPER  dots in MMapper's colours; WALL_PAPER  dots in muted inks; WALL_PATTERN  one dark ink,
#                  told apart by pattern (rungs, dots, zigzag, dashes, dash-dot)
#   room marks     ROOM_TINT  a shade, a hatch, a warm wash; ROOM_GLYPH  a small moon / crossed shoe / shade glyph;
#                  ROOM_FRAME  an inner band, a dashed frame, a dotted frame
# Slice 4 keeps the user's choice of each and deletes the others.

enum Style { BADGE, BARE, SOLID }
enum WallSet { WALL_MMAPPER, WALL_PAPER, WALL_PATTERN }
enum RoomSet { ROOM_TINT, ROOM_GLYPH, ROOM_FRAME }

## Mob flags, dangers first (DECISION 4.1, STUDY D.2): the first a room has is the one the corner map draws.
const MOB_KINDS: Array[StringName] = [&"aggressive", &"elite", &"super", &"quest", &"passive"]
## Load flags, in the order the one drawn in a room is chosen (the deathtrap is always drawn, above all).
const LOAD_KINDS: Array[StringName] = [&"deathtrap", &"treasure", &"key", &"weapon", &"armour", &"food", &"water", &"boat",
	&"horse", &"stable", &"mail", &"clock", &"attention"]
const EXIT_KINDS: Array[StringName] = [&"climb", &"guarded", &"random", &"damage", &"special"]
const ROOM_KINDS: Array[StringName] = [&"dark", &"noride", &"nosun"]

## MMapper's flag words to our kinds; a flag missing here has no glyph yet (shops and guilds keep their letters).
const MOB_FLAGS: Dictionary[String, StringName] = {"AGGRESSIVE_MOB": &"aggressive", "ELITE_MOB": &"elite",
	"SUPER_MOB": &"super", "QUEST_MOB": &"quest", "PASSIVE_MOB": &"passive"}
const LOAD_FLAGS: Dictionary[String, StringName] = {"DEATHTRAP": &"deathtrap", "TREASURE": &"treasure", "KEY": &"key",
	"WEAPON": &"weapon", "ARMOUR": &"armour", "FOOD": &"food", "WATER": &"water", "BOAT": &"boat", "FERRY": &"boat",
	"HORSE": &"horse", "PACK_HORSE": &"horse", "TRAINED_HORSE": &"horse", "MULE": &"horse", "STABLE": &"stable",
	"MAIL": &"mail", "CLOCK": &"clock", "ATTENTION": &"attention"}
const EXIT_FLAGS: Dictionary[String, StringName] = {"CLIMB": &"climb", "GUARDED": &"guarded", "RANDOM": &"random",
	"DAMAGE": &"damage", "FALL": &"damage", "SPECIAL": &"special"}

## Each kind's palette token: dangers in the mob red, loads in the object gold, as the mapper's own text classes.
const TONES: Dictionary[StringName, StringName] = {
	&"note": &"map_info_note", &"herb": &"map_mark_herb",
	&"aggressive": &"map_mark_mob", &"elite": &"map_mark_mob", &"super": &"map_mark_mob",
	&"quest": &"map_info_quest", &"passive": &"map_info_calm",
	&"deathtrap": &"map_info_bone", &"attention": &"map_mark_mob",
	&"dark": &"map_info_bone", &"noride": &"map_info_noride", &"nosun": &"map_info_nosun",
}
const EXIT_TONES: Array[Dictionary] = [
	{&"climb": &"map_exit_mm_climb", &"guarded": &"map_exit_mm_guarded", &"random": &"map_exit_mm_random",
		&"damage": &"map_exit_mm_damage", &"special": &"map_exit_mm_special"},
	{&"climb": &"map_exit_climb", &"guarded": &"map_exit_guarded", &"random": &"map_exit_random",
		&"damage": &"map_exit_damage", &"special": &"map_exit_special"},
]

## Where in a room's square (a fraction of its side from the centre) a kind stands: a note's pin in the top left
## corner (the way up's ring holds the top right, the way down's the bottom left), the room's mob in the bottom
## right, its load or herb in the middle (where a shop's letter stands, which wins).
static func slot(group: StringName) -> Vector2:
	match group:
		&"note":
			return Vector2(-0.29, -0.29)
		&"mob":
			return Vector2(0.29, 0.29)
		&"room":
			return Vector2(0.0, -0.31)
	return Vector2.ZERO

## The shapes worked out once (a const Dictionary is filled in place: no static var, ARCH.27).
const _SHAPES: Dictionary = {}

## The glyph `kind` in `style`, `size` pixels across, centred at `at`.
static func draw(canvas: CanvasItem, kind: StringName, at: Vector2, size: float, style: Style, ink: Callable) -> void:
	var parts: Array = shape(kind)
	if parts.is_empty():
		return
	var tone: Color = Color(ink.call(TONES.get(kind, &"map_mark_object")), 1.0)
	var half: float = size * 0.5
	var width: float = maxf(1.0, size * 0.11)
	var rim: Color = ink.call(&"map_rim")
	var dark: Color = Color(ink.call(&"map_wall"), 1.0)
	if style == Style.BADGE:
		var ring: float = maxf(1.0, size * 0.09)
		canvas.draw_circle(at, half * 1.18, ink.call(&"map_info_badge"))
		canvas.draw_arc(at, half * 1.18, 0.0, TAU, 24, tone, ring, true)
		half *= 0.78
		width = maxf(1.0, size * 0.085)
	var placed: Array[Dictionary] = []
	for part: Dictionary in parts:
		var points := PackedVector2Array()
		for point: Vector2 in part["points"]:
			points.append(at + point * half)
		placed.append({"points": points, "kind": part["kind"], "radius": float(part.get("radius", 0.0)) * half})
	var heavy: float = width * (1.7 if style == Style.SOLID else 1.0)
	if style != Style.BADGE:
		var edge: float = maxf(1.0, width * 0.7)
		for part: Dictionary in placed:
			_stroke(canvas, part, rim, heavy + edge * 2.0, style == Style.SOLID, edge)
	for part: Dictionary in placed:
		match style:
			Style.BADGE:
				if part["kind"] == &"solid":
					canvas.draw_colored_polygon(part["points"], tone)
				_stroke(canvas, part, dark, width, false, 0.0)
			Style.BARE:
				_stroke(canvas, part, tone, width, false, 0.0)
			Style.SOLID:
				_stroke(canvas, part, tone, heavy, true, 0.0)
	for part: Dictionary in placed:
		if part["kind"] == &"hole":
			canvas.draw_colored_polygon(part["points"], dark if style == Style.BADGE else rim)

static func _stroke(canvas: CanvasItem, part: Dictionary, colour: Color, width: float, fill: bool, grow: float) -> void:
	var points: PackedVector2Array = part["points"]
	match part["kind"]:
		&"dot":
			canvas.draw_circle(points[0], part["radius"] + grow, colour)
		&"hole":
			if grow > 0.0:
				canvas.draw_colored_polygon(points, colour)
		&"solid":
			if fill:
				canvas.draw_colored_polygon(points, colour)
			var closed := PackedVector2Array(points)
			closed.append(points[0])
			canvas.draw_polyline(closed, colour, width, true)
		_:
			canvas.draw_polyline(points, colour, width, true)

## The dotted wall of an exit of `kind` along a square's side from `a` to `b`, `width` the wall's pixels.
static func draw_exit_wall(canvas: CanvasItem, a: Vector2, b: Vector2, kind: StringName, which: WallSet, width: float,
		ink: Callable) -> void:
	var along: Vector2 = b - a
	var length: float = along.length()
	if length <= 0.0:
		return
	var unit: Vector2 = along / length
	var across := Vector2(-unit.y, unit.x)
	var rim: Color = ink.call(&"map_rim")
	if which != WallSet.WALL_PATTERN:
		var tone: Color = Color(ink.call(EXIT_TONES[which][kind]), 1.0)
		var dot: float = maxf(1.0, width * 0.75)
		var count: int = maxi(2, floori(length / (dot * 3.2)))
		for i: int in range(count):
			var point: Vector2 = a + along * ((float(i) + 0.5) / float(count))
			if which == WallSet.WALL_PAPER:
				canvas.draw_circle(point, dot + maxf(0.7, dot * 0.45), rim)
			canvas.draw_circle(point, dot, tone)
		return
	var ink_of: Color = Color(ink.call(&"map_wall"), 1.0)
	var pen: float = maxf(1.0, width * 0.7)
	var beat: float = maxf(3.0, width * 2.6)
	var beats: int = maxi(2, floori(length / beat))
	match kind:
		&"climb":
			canvas.draw_line(a, b, ink_of, pen * 0.6, true)
			for i: int in range(beats):
				var point: Vector2 = a + along * ((float(i) + 0.5) / float(beats))
				canvas.draw_line(point - across * width * 1.1, point + across * width * 1.1, ink_of, pen, true)
		&"guarded":
			for i: int in range(beats):
				canvas.draw_circle(a + along * ((float(i) + 0.5) / float(beats)), pen * 1.1, ink_of)
		&"random":
			var zig := PackedVector2Array()
			for i: int in range(beats * 2 + 1):
				zig.append(a + along * (float(i) / float(beats * 2)) + across * width * (0.9 if i % 2 == 1 else -0.9))
			canvas.draw_polyline(zig, ink_of, pen, true)
		&"damage":
			for i: int in range(beats):
				var from: Vector2 = a + along * (float(i) / float(beats))
				canvas.draw_line(from + unit * beat * 0.12, from + unit * beat * 0.78, ink_of, pen * 1.8)
		&"special":
			for i: int in range(beats):
				var from: Vector2 = a + along * (float(i) / float(beats))
				canvas.draw_line(from + unit * beat * 0.1, from + unit * beat * 0.55, ink_of, pen)
				canvas.draw_circle(from + unit * beat * 0.78, pen * 0.75, ink_of)

## The one tint a room takes, as the mapper decides it (MapCanvasRoomDrawer.cpp: dark wins over no-sundeath, a room
## has at most one): &"dark", &"nosun" or &"" for none.
static func room_tint(dark: bool, nosun: bool) -> StringName:
	return &"dark" if dark else (&"nosun" if nosun else &"")

## `ground` as the mapper tints it: its colour multiplied by the tint's (MODULATE, glBlendFunc(ZERO, SRC_COLOR)); the
## tokens map_info_dark / map_info_nosun are the mapper's own default colours, opaque, so the product is opaque too.
static func tinted(ground: Color, kind: StringName, ink: Callable) -> Color:
	var tint: Color = ink.call(&"map_info_dark" if kind == &"dark" else &"map_info_nosun")
	return Color(ground.r * tint.r, ground.g * tint.g, ground.b * tint.b, ground.a)

## A room's dark / no-ride / no-sundeath mark over its square `box`; `ground` is the square's own colour, which the
## room-tint set multiplies by the tint instead of laying a translucent rectangle over it.
static func draw_room_mark(canvas: CanvasItem, box: Rect2, kind: StringName, which: RoomSet, ink: Callable, ground: Color = Color.WHITE) -> void:
	var side: float = box.size.x
	match which:
		RoomSet.ROOM_TINT:
			match kind:
				&"dark", &"nosun":
					canvas.draw_rect(box, tinted(ground, kind, ink))
				&"noride":
					var gap: float = maxf(3.0, side * 0.25)
					var pen: float = maxf(1.0, side * 0.06)
					var reach: float = gap
					while reach < side * 2.0:
						var start := Vector2(box.position.x + maxf(0.0, reach - side), box.position.y + minf(reach, side))
						var end := Vector2(box.position.x + minf(reach, side), box.position.y + maxf(0.0, reach - side))
						canvas.draw_line(start, end, ink.call(&"map_info_noride"), pen, true)
						reach += gap
		RoomSet.ROOM_GLYPH:
			var offset: Vector2 = slot(&"room")
			var nudge: float = (ROOM_KINDS.find(kind) - 1) * 0.27
			draw(canvas, kind, box.get_center() + Vector2(nudge, offset.y) * side, side * 0.3, Style.BARE, ink)
		RoomSet.ROOM_FRAME:
			var inset: float = maxf(1.0, side * 0.1)
			var inner := box.grow(-inset)
			match kind:
				&"dark":
					var band: float = maxf(1.5, side * 0.14)
					canvas.draw_rect(box.grow(-band * 0.5), Color(ink.call(&"map_info_dark"), 0.7), false, band)
				&"noride":
					_dashed_frame(canvas, inner, Color(ink.call(&"map_info_noride"), 1.0), maxf(1.0, side * 0.07), maxf(3.0, side * 0.2), false)
				&"nosun":
					_dashed_frame(canvas, inner, Color(ink.call(&"map_info_nosun"), 1.0), maxf(1.0, side * 0.07), maxf(3.0, side * 0.2), true)

static func _dashed_frame(canvas: CanvasItem, box: Rect2, colour: Color, pen: float, dash: float, dots: bool) -> void:
	var corners: Array[Vector2] = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for i: int in range(4):
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var length: float = a.distance_to(b)
		var count: int = maxi(2, floori(length / dash))
		for j: int in range(count):
			var from: Vector2 = a.lerp(b, float(j) / float(count))
			if dots:
				canvas.draw_circle(from, pen * 0.8, colour)
			else:
				canvas.draw_line(from, a.lerp(b, (float(j) + 0.55) / float(count)), colour, pen)

## The glyph's parts: each {"kind": &"line" (an open polyline), &"solid" (a closed shape, its body), &"dot" (a round
## dot, "radius"), &"hole" (a cut in the body, drawn last in the dark), "points"}.
static func shape(kind: StringName) -> Array:
	if _SHAPES.is_empty():
		_SHAPES.merge(_make_shapes())
	return _SHAPES.get(kind, [])

static func _line(points: Array) -> Dictionary:
	return {"kind": &"line", "points": PackedVector2Array(points)}

static func _solid(points: PackedVector2Array) -> Dictionary:
	return {"kind": &"solid", "points": points}

static func _dot(at: Vector2, radius: float) -> Dictionary:
	return {"kind": &"dot", "points": PackedVector2Array([at]), "radius": radius}

static func _hole(points: PackedVector2Array) -> Dictionary:
	return {"kind": &"hole", "points": points}

static func _arc(centre: Vector2, radius: float, from: float, to: float, steps: int = 16) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in range(steps + 1):
		var angle: float = lerpf(from, to, float(i) / float(steps))
		points.append(centre + Vector2(cos(angle), sin(angle)) * radius)
	return points

static func _circle(centre: Vector2, radius: float, steps: int = 20) -> PackedVector2Array:
	var points: PackedVector2Array = _arc(centre, radius, 0.0, TAU, steps)
	points.remove_at(points.size() - 1)
	return points

static func _rect(from: Vector2, to: Vector2) -> PackedVector2Array:
	return PackedVector2Array([from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)])

static func _make_shapes() -> Dictionary[StringName, Array]:
	var shapes: Dictionary[StringName, Array] = {}
	# A pin: a round head, its needle slanting down to the left.
	shapes[&"note"] = [_line([Vector2(0.05, -0.15), Vector2(-0.7, 0.8)]), _solid(_circle(Vector2(0.25, -0.38), 0.45))]
	# A leaf: two arcs meeting at the tip, a midrib and a stalk.
	var leaf := PackedVector2Array()
	var base := Vector2(-0.65, 0.65)
	var tip := Vector2(0.8, -0.8)
	var axis: Vector2 = tip - base
	var normal := Vector2(-axis.y, axis.x).normalized()
	for i: int in range(13):
		var t: float = float(i) / 12.0
		leaf.append(base + axis * t + normal * sin(PI * t) * 0.5)
	for i: int in range(11, 0, -1):
		var t: float = float(i) / 12.0
		leaf.append(base + axis * t - normal * sin(PI * t) * 0.5)
	shapes[&"herb"] = [_solid(leaf), _line([Vector2(-0.95, 0.95), base, base + axis * 0.8])]
	# Aggressive: two crossed blades with their hilts.
	shapes[&"aggressive"] = [_line([Vector2(-0.8, 0.8), Vector2(0.85, -0.85)]), _line([Vector2(0.8, 0.8), Vector2(-0.85, -0.85)]),
		_line([Vector2(-0.85, 0.35), Vector2(-0.35, 0.85)]), _line([Vector2(0.85, 0.35), Vector2(0.35, 0.85)])]
	# Elite: two chevrons, a rank.
	shapes[&"elite"] = [_line([Vector2(-0.75, 0.05), Vector2(0.0, -0.6), Vector2(0.75, 0.05)]),
		_line([Vector2(-0.75, 0.75), Vector2(0.0, 0.1), Vector2(0.75, 0.75)])]
	# Super: a five-pointed star.
	var star := PackedVector2Array()
	for i: int in range(10):
		var angle: float = -PI * 0.5 + PI * float(i) / 5.0
		star.append(Vector2(cos(angle), sin(angle)) * (0.95 if i % 2 == 0 else 0.4))
	shapes[&"super"] = [_solid(star)]
	# Quest: a question mark.
	var hook: PackedVector2Array = _arc(Vector2(0.0, -0.38), 0.42, PI, TAU + PI * 0.4, 14)
	hook.append(Vector2(0.0, 0.05))
	hook.append(Vector2(0.0, 0.32))
	shapes[&"quest"] = [_line(Array(hook)), _dot(Vector2(0.0, 0.72), 0.14)]
	# Passive: an open ring, nothing in it.
	var ring: PackedVector2Array = _circle(Vector2.ZERO, 0.6)
	ring.append(ring[0])
	shapes[&"passive"] = [_line(Array(ring))]
	# Treasure: a chest, its rounded lid, its lock.
	var lid: PackedVector2Array = _arc(Vector2(0.0, -0.1), 0.8, PI, TAU, 10)
	for i: int in range(lid.size()):
		lid[i] = Vector2(lid[i].x, -0.1 + (lid[i].y + 0.1) * 0.6)
	shapes[&"treasure"] = [_solid(_rect(Vector2(-0.8, -0.1), Vector2(0.8, 0.75))), _solid(lid),
		_hole(_rect(Vector2(-0.12, 0.0), Vector2(0.12, 0.3)))]
	# Key: a ring bow, a shaft, two teeth.
	var bow: PackedVector2Array = _circle(Vector2(-0.5, 0.0), 0.33, 14)
	bow.append(bow[0])
	shapes[&"key"] = [_line(Array(bow)), _line([Vector2(-0.17, 0.0), Vector2(0.9, 0.0)]),
		_line([Vector2(0.55, 0.0), Vector2(0.55, 0.35)]), _line([Vector2(0.82, 0.0), Vector2(0.82, 0.35)])]
	# Weapon: one upright sword.
	shapes[&"weapon"] = [_solid(PackedVector2Array([Vector2(0.0, -0.95), Vector2(0.14, -0.75), Vector2(0.14, 0.35),
		Vector2(-0.14, 0.35), Vector2(-0.14, -0.75)])), _line([Vector2(-0.5, 0.38), Vector2(0.5, 0.38)]),
		_line([Vector2(0.0, 0.38), Vector2(0.0, 0.9)])]
	# Armour: a shield.
	shapes[&"armour"] = [_solid(PackedVector2Array([Vector2(-0.72, -0.78), Vector2(0.72, -0.78), Vector2(0.72, 0.0),
		Vector2(0.45, 0.5), Vector2(0.0, 0.9), Vector2(-0.45, 0.5), Vector2(-0.72, 0.0)]))]
	# Food: an apple with its stalk and a leaf.
	shapes[&"food"] = [_solid(_circle(Vector2(0.0, 0.2), 0.62)), _line([Vector2(0.0, -0.38), Vector2(0.12, -0.85)]),
		_line([Vector2(0.06, -0.62), Vector2(0.45, -0.75)])]
	# Water: a drop.
	var drop: PackedVector2Array = _arc(Vector2(0.0, 0.3), 0.58, -PI * 0.15, PI * 1.15, 14)
	drop.append(Vector2(0.0, -0.9))
	shapes[&"water"] = [_solid(drop)]
	# Boat: a hull, a mast, a sail.
	shapes[&"boat"] = [_solid(PackedVector2Array([Vector2(-0.9, 0.35), Vector2(0.9, 0.35), Vector2(0.55, 0.82),
		Vector2(-0.55, 0.82)])), _line([Vector2(0.0, 0.35), Vector2(0.0, -0.9)]),
		_solid(PackedVector2Array([Vector2(0.1, -0.8), Vector2(0.7, 0.18), Vector2(0.1, 0.18)]))]
	# Horses: a horseshoe, open below, with its nails.
	shapes[&"horse"] = [_line(Array(_arc(Vector2(0.0, -0.05), 0.65, PI * 0.72, PI * 2.28, 18))),
		_dot(Vector2(-0.6, -0.15), 0.1), _dot(Vector2(0.6, -0.15), 0.1)]
	# Stable: a barn, its doors crossed.
	shapes[&"stable"] = [_solid(PackedVector2Array([Vector2(-0.85, 0.85), Vector2(-0.85, -0.15), Vector2(0.0, -0.85),
		Vector2(0.85, -0.15), Vector2(0.85, 0.85)])), _hole(_rect(Vector2(-0.35, 0.2), Vector2(0.35, 0.85)))]
	# Mail: an envelope.
	shapes[&"mail"] = [_solid(_rect(Vector2(-0.88, -0.58), Vector2(0.88, 0.58))),
		_line([Vector2(-0.88, -0.58), Vector2(0.0, 0.1), Vector2(0.88, -0.58)])]
	# Clock: a face with two hands.
	shapes[&"clock"] = [_solid(_circle(Vector2.ZERO, 0.82)), _line([Vector2(0.0, -0.55), Vector2.ZERO, Vector2(0.42, 0.18)])]
	# Attention: a warning triangle with its bar and dot.
	shapes[&"attention"] = [_solid(PackedVector2Array([Vector2(0.0, -0.9), Vector2(0.92, 0.75), Vector2(-0.92, 0.75)])),
		_hole(PackedVector2Array([Vector2(-0.08, -0.35), Vector2(0.08, -0.35), Vector2(0.05, 0.2), Vector2(-0.05, 0.2)])),
		_hole(_circle(Vector2(0.0, 0.45), 0.1, 8))]
	# Deathtrap: a skull, its jaw and its eyes.
	shapes[&"deathtrap"] = [_solid(_circle(Vector2(0.0, -0.15), 0.72)), _solid(_rect(Vector2(-0.42, 0.3), Vector2(0.42, 0.85))),
		_hole(_circle(Vector2(-0.28, -0.12), 0.2, 10)), _hole(_circle(Vector2(0.28, -0.12), 0.2, 10)),
		_hole(PackedVector2Array([Vector2(0.0, 0.18), Vector2(0.1, 0.38), Vector2(-0.1, 0.38)]))]
	# Dark: a crescent moon.
	var moon: PackedVector2Array = _arc(Vector2.ZERO, 0.8, PI * 0.35, PI * 1.65, 14)
	var bite: PackedVector2Array = _arc(Vector2(0.38, -0.12), 0.62, PI * 1.45, PI * 0.62, 12)
	moon.append_array(bite)
	shapes[&"dark"] = [_solid(moon)]
	# No-ride: a horseshoe struck through.
	shapes[&"noride"] = [_line(Array(_arc(Vector2(0.0, -0.05), 0.6, PI * 0.72, PI * 2.28, 16))),
		_line([Vector2(-0.85, 0.85), Vector2(0.85, -0.85)])]
	# No-sundeath: a sun half hidden under a roof line, a shade.
	var sun: Array = [_solid(_arc(Vector2(0.0, 0.25), 0.5, PI, TAU, 10))]
	for i: int in range(5):
		var angle: float = PI + PI * (float(i) + 0.5) / 5.0
		sun.append(_line([Vector2(0.0, 0.25) + Vector2(cos(angle), sin(angle)) * 0.65, Vector2(0.0, 0.25) + Vector2(cos(angle), sin(angle)) * 0.92]))
	sun.append(_line([Vector2(-0.95, 0.4), Vector2(0.95, 0.4)]))
	shapes[&"nosun"] = sun
	return shapes
