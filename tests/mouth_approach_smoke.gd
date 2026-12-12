# tier: fast
extends "res://tests/test_support.gd"


const EDGE: float = 0.01
var failed: bool = false

func run() -> void:
	check(KeptClear.MOUTH_CLEAR >= 4.6 + 1.0, "The approach is wider than the opening (4.6): %.1f" % KeptClear.MOUTH_CLEAR)
	for placed: Transform3D in [Transform3D.IDENTITY, Transform3D(Basis.from_scale(Vector3(2.0, 1.0, 1.0)), Vector3(40.0, 0.0, -24.0))]:
		var half := Vector2(placed.basis.x.length(), placed.basis.z.length()) * Grid.SIZE * 0.5
		for side: int in range(4):
			var normal: Vector3 = RectIndex.side_normal(side)
			var tangent := Vector3(absf(normal.z), 0.0, -absf(normal.x))
			var rect: Rect2 = KeptClear.strip_in(placed, side, 1.5, 0.0, KeptClear.MOUTH_APPROACH, KeptClear.MOUTH_CLEAR)
			var line: Vector3 = placed.origin + normal * (half.x if absf(normal.x) > 0.5 else half.y) + tangent * 1.5
			var inverse: Transform3D = placed.affine_inverse()
			for probe: Array in [[0.0, 0.2, true], [KeptClear.MOUTH_CLEAR * 0.5 - 0.2, 0.2, true], [0.0, KeptClear.MOUTH_APPROACH - 0.2, true],
					[0.0, KeptClear.MOUTH_APPROACH + 0.5, false], [KeptClear.MOUTH_CLEAR * 0.5 + 0.5, 1.0, false]]:
				var at: Vector3 = inverse * (line + tangent * float(probe[0]) - normal * float(probe[1]))
				check(rect.grow(-EDGE).has_point(Vector2(at.x, at.z)) == bool(probe[2]),
					"%s side %s: a stone %.1f along and %.1f in is %s the approach %s" % [placed.origin, Grid.SIDES[side], float(probe[0]),
						float(probe[1]), "inside" if bool(probe[2]) else "outside", rect])
			var middle: Vector3 = inverse * placed.origin
			check(not rect.has_point(Vector2(middle.x, middle.z)), "%s side %s: the room's middle is not before the mouth" % [placed.origin, Grid.SIDES[side]])
	end_test(1 if failed else 0)
