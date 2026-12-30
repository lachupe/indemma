class_name DeckArms
extends RefCounted

static func rows(room: MapRoomView, yaw: float) -> Array[Vector3]:
	var result: Array[Vector3] = []
	if room.shell_facts == null:
		return result
	var unturn := Basis(Vector3.UP, -yaw)
	var half: float = WayShape.deck_width() / 2.0
	for side: int in range(4):
		var way: Vector3 = room.shell_facts.deck_ways[side]
		var out: Vector3 = unturn * room.normals[side]
		if way.y <= 0.0 or absf(out.z) < 0.5:
			continue
		var along: float = (unturn * Vector3(way.x, 0.0, way.z)).x
		result.append(Vector3(along - half, along + half, signf(out.z) * way.y))
	return result
