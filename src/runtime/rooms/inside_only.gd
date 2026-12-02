class_name InsideOnly
extends RefCounted
## What shows only while the body stands in one of a building model's rooms (MAPEDIT.971): the model's kit walls (the bake's header
## `inside_only`, SideKitDraw) and the rooms' door leaves hung in those walls' doorways, shown and hidden with them as the model is taken off
## (MapRoof.take_off(), SideDraw.follow_inside()). From outside the model is the door. FIX.632: the bake typed such a doorway's row "model", so
## no leaf hung at all and every door of a building FEAT.271 gave a model stood leafless inside.

## The meta naming the building's rooms on such a node.
const META: StringName = &"inside_only"
## The group of the rooms' door leaves in such doorways.
const LEAVES: StringName = &"inside_only_leaves"

## Whether `node` shows with the body in room `room`: always, but one carrying META only while `room` is one of its building's rooms.
static func shows(node: Node, room: String) -> bool:
	return not node.has_meta(META) or room in (node.get_meta(META) as PackedStringArray)

## Marks the ways room `view` has on side `side` (their WayObjects: leaf and cover) as the building's (LEAVES), where that side is a
## building model's kit wall (WayObject.hang_all()).
static func tag_leaves(view: MapRoomView, side: int) -> void:
	var rooms: PackedStringArray = view.room_build.inside_only(view.id, side) if view.room_build != null else PackedStringArray()
	if rooms.is_empty():
		return
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == Grid.SIDES[side]:
			way.set_meta(META, rooms)
			way.add_to_group(LEAVES)

## Shows or hides every tagged leaf of `tree` for the body in room `room`, those just hung too.
static func follow(tree: SceneTree, room: String) -> void:
	for leaf: Node in tree.get_nodes_in_group(LEAVES):
		var shown: bool = shows(leaf, room)
		if (leaf as Node3D).visible != shown:
			(leaf as Node3D).visible = shown
