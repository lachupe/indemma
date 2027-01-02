class_name DeckArms
extends RefCounted

const STOOD_ON: Array[NodePath] = [^"Props/bridge", ^"Props/drawbridge"]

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

static func deck_of(view: MapRoomView) -> Node3D:
	if view == null or not is_instance_valid(view):
		return null
	for path: NodePath in STOOD_ON:
		var deck := view.get_node_or_null(path) as Node3D
		if deck == null or not deck.is_inside_tree():
			continue
		for child: Node in deck.get_children():
			if child is RoomObjectView:
				return child as Node3D
		return deck
	return null
