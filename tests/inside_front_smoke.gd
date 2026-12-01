# tier: fast
extends "res://tests/test_support.gd"

# The squeeze-in (FIX.539, the screenshot check of 2026-11-16 at 117032 E and W: "two huts stand inside the room on grey boulder feet, short
# of the walls"): a building the bake stood inside the room it is entered from (mouth_seats.json `buildings`, `inside`) stands with its BACK
# `back` short of the side line and fills the bake's row, its whole box within the row (width across, depth into the room), whichever
# side it stands on; a front the bake stood beyond its line keeps its front on the line. Inside its room a wild house or hut is no rough
# cabin with a heap of rock behind it (PortalIcon.build_cabin(), PortalIcon.INSIDE_ROW). Pure: BuildingFront.placed_of() on a hut.

const TOLERANCE: float = 0.3
const EDGE: float = 0.05
var failed: bool = false

func run() -> void:
	var icon := PortalIcon.new()
	root.add_child(icon)
	icon.set_meta(PortalIcon.INSIDE_ROW, true)
	icon.build_cabin(5.56, 4.45, {})
	var names: Array[String] = []
	for piece: MeshInstance3D in icon.pieces:
		names.append(str(piece.name))
	check(not names.is_empty() and not "Rock" in names, "Inside its room the cabin is a hut, no heap of rock: %s" % [names])
	var box: AABB = ModelFooting.bounds(icon)
	check(box.size.x > 0.5 and box.size.z > 0.5, "The hut has a size: %s" % box.size)
	var row: Dictionary = {"inside": true, "width": 5.56, "depth": 4.45, "back": 0.25}
	var point := Vector3(10.0, 2.0, -6.0)
	for normal: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var tangent := Vector3(normal.z, 0.0, -normal.x)
		var placed: Transform3D = BuildingFront.placed_of(box, point, normal, row)
		var back: Vector3 = placed * Vector3(box.get_center().x, box.position.y, box.end.z)
		check(absf((back - point).dot(normal) + float(row["back"])) <= TOLERANCE,
			"%s: the back stands `back` short of the line: %.3f" % [normal, (back - point).dot(normal)])
		var deep := Vector2(INF, -INF)
		var across := Vector2(INF, -INF)
		for corner: int in range(8):
			var at: Vector3 = placed * box.get_endpoint(corner) - point
			deep = Vector2(minf(deep.x, at.dot(normal)), maxf(deep.y, at.dot(normal)))
			across = Vector2(minf(across.x, at.dot(tangent)), maxf(across.y, at.dot(tangent)))
		check(deep.x >= -float(row["back"]) - float(row["depth"]) - EDGE and deep.y <= -float(row["back"]) + EDGE
			and across.x >= -float(row["width"]) * 0.5 - EDGE and across.y <= float(row["width"]) * 0.5 + EDGE,
			"%s: the box lies within the row: deep %s, across %s" % [normal, deep, across])
		check(deep.y - deep.x >= float(row["depth"]) - EDGE or across.y - across.x >= float(row["width"]) - EDGE,
			"%s: the model fills the row: deep %.2f, across %.2f" % [normal, deep.y - deep.x, across.y - across.x])
	# Beyond the line (no `inside`): the front on the line, never grown.
	var beyond: Transform3D = BuildingFront.placed_of(box, point, Vector3.RIGHT, {"width": 20.0, "depth": 20.0})
	var front: Vector3 = beyond * Vector3(box.get_center().x, box.position.y, box.position.z)
	check(absf((front - point).dot(Vector3.RIGHT)) <= EDGE and is_equal_approx(beyond.basis.get_scale().x, 1.0),
		"A front beyond the line stands on it at its own size: %.3f, scale %.2f" % [(front - point).x, beyond.basis.get_scale().x])
	end_test(1 if failed else 0)
