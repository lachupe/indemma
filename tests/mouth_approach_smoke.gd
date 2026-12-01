# tier: fast
extends "res://tests/test_support.gd"

# The floor before a cave's mouth is kept clear (MAPEDIT.606, the screenshot check of 2026-11-16 at 116709 S: "no dark opening ... blocked
# by a grey boulder"): RoomExits.strip_in(), the rectangle of a room's kept_clear before a mouth (mouth_approaches()) and under a building
# the bake stood inside the room (inside_fronts(), FIX.539), on a room of one cell at the origin and on one drawn two cells wide. On each
# side the strip spans the opening's width across, centred where the mouth stands along the side, and reaches from the side line into
# the room by its depth: a stone standing in the mouth's opening at the side line is inside it, one at the room's middle is not.

const EDGE: float = 0.01
var failed: bool = false

func run() -> void:
	check(RoomExits.MOUTH_CLEAR >= 4.6 + 1.0, "The approach is wider than the opening (4.6): %.1f" % RoomExits.MOUTH_CLEAR)
	for placed: Transform3D in [Transform3D.IDENTITY, Transform3D(Basis.from_scale(Vector3(2.0, 1.0, 1.0)), Vector3(40.0, 0.0, -24.0))]:
		var half := Vector2(placed.basis.x.length(), placed.basis.z.length()) * Grid.SIZE * 0.5
		for side: int in range(4):
			var normal: Vector3 = RectIndex.side_normal(side)
			var tangent := Vector3(absf(normal.z), 0.0, -absf(normal.x))
			var rect: Rect2 = RoomExits.strip_in(placed, side, 1.5, 0.0, RoomExits.MOUTH_APPROACH, RoomExits.MOUTH_CLEAR)
			var line: Vector3 = placed.origin + normal * (half.x if absf(normal.x) > 0.5 else half.y) + tangent * 1.5
			var inverse: Transform3D = placed.affine_inverse()
			for probe: Array in [[0.0, 0.2, true], [RoomExits.MOUTH_CLEAR * 0.5 - 0.2, 0.2, true], [0.0, RoomExits.MOUTH_APPROACH - 0.2, true],
					[0.0, RoomExits.MOUTH_APPROACH + 0.5, false], [RoomExits.MOUTH_CLEAR * 0.5 + 0.5, 1.0, false]]:
				var at: Vector3 = inverse * (line + tangent * float(probe[0]) - normal * float(probe[1]))
				check(rect.grow(-EDGE).has_point(Vector2(at.x, at.z)) == bool(probe[2]),
					"%s side %s: a stone %.1f along and %.1f in is %s the approach %s" % [placed.origin, Grid.SIDES[side], float(probe[0]),
						float(probe[1]), "inside" if bool(probe[2]) else "outside", rect])
			var middle: Vector3 = inverse * placed.origin
			check(not rect.has_point(Vector2(middle.x, middle.z)), "%s side %s: the room's middle is not before the mouth" % [placed.origin, Grid.SIDES[side]])
	end_test(1 if failed else 0)
