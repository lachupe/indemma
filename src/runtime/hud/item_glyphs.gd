extends RefCounted

# Plain drawn shapes for the kinds of item the icon pack has no picture of: helmets, boots,
# greaves, cloaks, belts, shields, torches, lanterns, waterskins, bread, herbs, pipes, spears,
# staves, and a tied bundle for whatever nothing else describes.
#
# Flat silhouettes in the pack's muted colours -- leather, iron, wool, flame -- with a dark
# outline, drawn into whatever rectangle the slot gives, so that they sit beside the pack's
# low-poly renders without shouting. Each shape is written in a unit square, 0 to 1 across and
# down.

const OUTLINE := Color(0.10, 0.08, 0.06, 0.95)
const LEATHER := Color(0.55, 0.38, 0.24)
const DARK_LEATHER := Color(0.40, 0.27, 0.17)
const IRON := Color(0.62, 0.64, 0.67)
const DARK_IRON := Color(0.42, 0.44, 0.47)
const WOOL := Color(0.34, 0.42, 0.33)
const WOOD := Color(0.47, 0.33, 0.20)
const FLAME := Color(0.98, 0.66, 0.24)
const GLOW := Color(1.0, 0.86, 0.46)
const CRUST := Color(0.78, 0.56, 0.30)
const LEAF := Color(0.40, 0.62, 0.30)
const BRASS := Color(0.80, 0.66, 0.32)

## The shapes this draws. Anything else is drawn as the bundle.
const KINDS: PackedStringArray = ["helmet", "boots", "greaves", "cloak", "belt", "shield", "torch", "lantern",
	"waterskin", "bread", "herb", "pipe", "spear", "staff", "bundle"]

static func draw(canvas: CanvasItem, kind: String, rect: Rect2) -> void:
	match kind:
		"helmet":
			_shape(canvas, rect, [Vector2(0.18, 0.66), Vector2(0.2, 0.42), Vector2(0.3, 0.26), Vector2(0.5, 0.18),
				Vector2(0.7, 0.26), Vector2(0.8, 0.42), Vector2(0.82, 0.66), Vector2(0.82, 0.74), Vector2(0.18, 0.74)], IRON)
			_shape(canvas, rect, [Vector2(0.45, 0.5), Vector2(0.55, 0.5), Vector2(0.55, 0.86), Vector2(0.45, 0.86)], DARK_IRON)
			_line(canvas, rect, [Vector2(0.18, 0.62), Vector2(0.82, 0.62)])
		"boots":
			_shape(canvas, rect, [Vector2(0.28, 0.14), Vector2(0.56, 0.14), Vector2(0.56, 0.6), Vector2(0.8, 0.68),
				Vector2(0.86, 0.78), Vector2(0.86, 0.86), Vector2(0.28, 0.86)], LEATHER)
			_shape(canvas, rect, [Vector2(0.26, 0.14), Vector2(0.58, 0.14), Vector2(0.58, 0.24), Vector2(0.26, 0.24)], DARK_LEATHER)
		"greaves":
			for x: float in [0.22, 0.54]:
				_shape(canvas, rect, [Vector2(x, 0.14), Vector2(x + 0.24, 0.14), Vector2(x + 0.22, 0.84),
					Vector2(x + 0.02, 0.84)], IRON)
				_line(canvas, rect, [Vector2(x + 0.02, 0.46), Vector2(x + 0.22, 0.46)])
		"cloak":
			_shape(canvas, rect, [Vector2(0.4, 0.14), Vector2(0.6, 0.14), Vector2(0.67, 0.24), Vector2(0.82, 0.86),
				Vector2(0.5, 0.8), Vector2(0.18, 0.86), Vector2(0.33, 0.24)], WOOL)
			_circle(canvas, rect, Vector2(0.5, 0.2), 0.06, BRASS)
		"belt":
			_shape(canvas, rect, [Vector2(0.06, 0.42), Vector2(0.94, 0.42), Vector2(0.94, 0.58), Vector2(0.06, 0.58)], LEATHER)
			_shape(canvas, rect, [Vector2(0.38, 0.34), Vector2(0.58, 0.34), Vector2(0.58, 0.66), Vector2(0.38, 0.66)], BRASS)
			_shape(canvas, rect, [Vector2(0.44, 0.42), Vector2(0.52, 0.42), Vector2(0.52, 0.58), Vector2(0.44, 0.58)], DARK_LEATHER)
		"shield":
			_shape(canvas, rect, [Vector2(0.2, 0.16), Vector2(0.8, 0.16), Vector2(0.8, 0.48), Vector2(0.5, 0.88),
				Vector2(0.2, 0.48)], WOOD)
			_line(canvas, rect, [Vector2(0.5, 0.16), Vector2(0.5, 0.86)])
			_line(canvas, rect, [Vector2(0.2, 0.4), Vector2(0.8, 0.4)])
			_circle(canvas, rect, Vector2(0.5, 0.4), 0.08, IRON)
		"torch":
			_shape(canvas, rect, [Vector2(0.44, 0.4), Vector2(0.56, 0.4), Vector2(0.54, 0.9), Vector2(0.46, 0.9)], WOOD)
			_shape(canvas, rect, [Vector2(0.5, 0.08), Vector2(0.66, 0.26), Vector2(0.62, 0.4), Vector2(0.38, 0.4),
				Vector2(0.34, 0.26)], FLAME)
			_shape(canvas, rect, [Vector2(0.5, 0.2), Vector2(0.57, 0.3), Vector2(0.54, 0.38), Vector2(0.46, 0.38),
				Vector2(0.43, 0.3)], GLOW, false)
		"lantern":
			_ring(canvas, rect, Vector2(0.5, 0.22), 0.1)
			_shape(canvas, rect, [Vector2(0.3, 0.3), Vector2(0.7, 0.3), Vector2(0.7, 0.82), Vector2(0.3, 0.82)], DARK_IRON)
			_shape(canvas, rect, [Vector2(0.37, 0.38), Vector2(0.63, 0.38), Vector2(0.63, 0.74), Vector2(0.37, 0.74)], GLOW)
		"waterskin":
			_shape(canvas, rect, [Vector2(0.3, 0.36), Vector2(0.5, 0.3), Vector2(0.72, 0.4), Vector2(0.78, 0.64),
				Vector2(0.62, 0.84), Vector2(0.36, 0.84), Vector2(0.22, 0.62)], LEATHER)
			_shape(canvas, rect, [Vector2(0.43, 0.14), Vector2(0.57, 0.14), Vector2(0.56, 0.32), Vector2(0.44, 0.32)], DARK_LEATHER)
		"bread":
			_shape(canvas, rect, _ellipse(Vector2(0.5, 0.56), Vector2(0.36, 0.22)), CRUST)
			for x: float in [0.36, 0.5, 0.64]:
				_line(canvas, rect, [Vector2(x - 0.05, 0.46), Vector2(x + 0.05, 0.6)])
		"herb":
			_line(canvas, rect, [Vector2(0.5, 0.88), Vector2(0.5, 0.2)], LEAF.darkened(0.3), 2.0)
			for leaf: Array in [[Vector2(0.36, 0.42), -0.6], [Vector2(0.64, 0.34), 0.6], [Vector2(0.38, 0.66), -0.5],
					[Vector2(0.62, 0.58), 0.5], [Vector2(0.5, 0.16), 0.0]]:
				_shape(canvas, rect, _ellipse(leaf[0], Vector2(0.13, 0.06), float(leaf[1])), LEAF)
		"pipe":
			_line(canvas, rect, [Vector2(0.16, 0.36), Vector2(0.62, 0.62)], WOOD.darkened(0.2), 3.0)
			_shape(canvas, rect, [Vector2(0.56, 0.44), Vector2(0.8, 0.44), Vector2(0.78, 0.74), Vector2(0.6, 0.76)], WOOD)
		"spear":
			_line(canvas, rect, [Vector2(0.16, 0.9), Vector2(0.72, 0.28)], WOOD, 3.0)
			_shape(canvas, rect, [Vector2(0.86, 0.1), Vector2(0.78, 0.36), Vector2(0.64, 0.24)], IRON)
		"staff":
			_line(canvas, rect, [Vector2(0.24, 0.9), Vector2(0.7, 0.22)], WOOD, 3.5)
			_circle(canvas, rect, Vector2(0.72, 0.18), 0.09, DARK_LEATHER)
		_:
			_shape(canvas, rect, [Vector2(0.4, 0.3), Vector2(0.6, 0.3), Vector2(0.78, 0.5), Vector2(0.8, 0.76),
				Vector2(0.66, 0.86), Vector2(0.34, 0.86), Vector2(0.2, 0.76), Vector2(0.22, 0.5)], DARK_LEATHER.lightened(0.15))
			_shape(canvas, rect, [Vector2(0.42, 0.16), Vector2(0.58, 0.16), Vector2(0.6, 0.3), Vector2(0.4, 0.3)], DARK_LEATHER)
			_line(canvas, rect, [Vector2(0.38, 0.3), Vector2(0.62, 0.3)], BRASS, 2.0)

static func _at(rect: Rect2, point: Vector2) -> Vector2:
	return rect.position + point * rect.size

static func _shape(canvas: CanvasItem, rect: Rect2, unit: Array, fill: Color, outlined: bool = true) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in unit:
		points.append(_at(rect, point))
	canvas.draw_colored_polygon(points, fill)
	if outlined:
		var closed: PackedVector2Array = points.duplicate()
		closed.append(points[0])
		canvas.draw_polyline(closed, OUTLINE, maxf(1.0, rect.size.x / 48.0), true)

static func _line(canvas: CanvasItem, rect: Rect2, unit: Array, colour: Color = OUTLINE, width: float = 1.0) -> void:
	var points := PackedVector2Array()
	for point: Vector2 in unit:
		points.append(_at(rect, point))
	canvas.draw_polyline(points, colour, maxf(1.0, width * rect.size.x / 48.0), true)

static func _circle(canvas: CanvasItem, rect: Rect2, centre: Vector2, radius: float, fill: Color) -> void:
	_shape(canvas, rect, _ellipse(centre, Vector2(radius, radius)), fill)

static func _ring(canvas: CanvasItem, rect: Rect2, centre: Vector2, radius: float) -> void:
	var points: Array = _ellipse(centre, Vector2(radius, radius))
	points.append(points[0])
	_line(canvas, rect, points, DARK_IRON, 2.0)

static func _ellipse(centre: Vector2, radii: Vector2, turn: float = 0.0) -> Array:
	var points: Array = []
	for i: int in range(16):
		var angle: float = TAU * float(i) / 16.0
		points.append(centre + Vector2(cos(angle) * radii.x, sin(angle) * radii.y).rotated(turn))
	return points
