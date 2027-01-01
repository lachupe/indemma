extends RefCounted

const OFF_WAY: float = 0.25
const SAME: float = 0.001
const TURN_IN: int = 3

var off: float = 0.0
var least: float = 1.0
var turned: float = 0.0
var looks: int = 0

func follow(figure: EntityView, way: PackedVector3Array, stair: Vector2i) -> void:
	var leg: int = 0
	var was: float = figure.rotation.y
	while figure.moving():
		leg = leg_at(way, figure.position, leg)
		off = maxf(off, away(way, leg, figure.position))
		if leg >= stair.x and leg < stair.y:
			looks += 1
			turned += absf(wrapf(figure.rotation.y - was, -PI, PI))
			least = minf(least, figure.basis.z.normalized().dot(RectIndex.flat(way[leg + 1] - way[leg])))
		was = figure.rotation.y
		await figure.get_tree().process_frame

static func legs(before: int, climb: int) -> Vector2i:
	return Vector2i(before + TURN_IN, before + climb - 1)

static func away(way: PackedVector3Array, leg: int, at: Vector3) -> float:
	return at.distance_to(Geometry3D.get_closest_point_to_segment(at, way[leg], way[leg + 1]))

static func leg_at(way: PackedVector3Array, at: Vector3, from: int) -> int:
	var nearest: int = from
	for k: int in range(from + 1, way.size() - 1):
		if away(way, k, at) < away(way, nearest, at) - SAME:
			nearest = k
	return nearest
