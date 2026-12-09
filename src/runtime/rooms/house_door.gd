class_name HouseDoor
extends RefCounted

## The meta PortalIcon.place_model() marks a leaf piece with, the leaf node's name.
const LEAF: StringName = &"house_leaf"
## The meta a hung leaf keeps its way under: {"room", "direction", "map"}.
const WAY: StringName = &"house_way"
## How far a leaf swings, outward.
const OPEN_DEGREES: float = 80.0

## The scene group of a way's leaves, under the room outside and, for the same door, the room inside: a leaf leaves it when its model goes.
static func group_of(room: String, direction: String) -> StringName:
	return StringName("house_door:%s:%s" % [room, direction])

## Whether `icon` is the model of a free-standing house (SpaceRead.house_model()): it fades to its nearest surface (MaterialLibrary.see_through()).
static func of_house(icon: PortalIcon) -> bool:
	var catalogue: MapCatalogue = icon.catalogue_of()
	return catalogue != null and SpaceRead.house_model(catalogue.layout, icon.space)

static func adopt(catalogue: MapCatalogue, icon: Node3D, room: String, direction: String, drop: Callable) -> int:
	var count: int = 0
	var back: String = BakedRooms.SIDES[(BakedRooms.SIDES.find(direction) + 2) % 4]
	var way: Dictionary = WayRecords.side_row(catalogue, room, direction)
	for child: Node in icon.get_children():
		if not child is MeshInstance3D or str(child.get_meta(LEAF, "")).is_empty():
			continue
		if not way.is_empty() and not WayRecords.shuts(way):
			drop.call(child)
			icon.remove_child(child)
			child.queue_free()
			continue
		hang(child as MeshInstance3D)
		child.set_meta(WAY, {"room": room, "direction": direction, "map": weakref(catalogue)})
		child.add_to_group(group_of(room, direction))
		for inside: String in ExitRule.of_room(catalogue.rooms, room, direction):
			child.add_to_group(group_of(inside, back))
		count += 1
	return count

## One leaf, shut where the model has it, on its hinge (the node's origin); it opens outward, the model's door facing the icon's -Z.
static func hang(leaf: MeshInstance3D) -> void:
	var rest: Transform3D = leaf.transform
	var reach: float = (rest.basis * leaf.mesh.get_aabb().get_center()).x
	WayLid.hang_leaf(null, leaf, Transform3D.IDENTITY, Vector3.UP if reach >= 0.0 else Vector3.DOWN, rest.origin, Vector3.ONE,
		Transform3D(rest.basis, Vector3.ZERO), deg_to_rad(OPEN_DEGREES))
	Door.of(leaf).fixed = true

## The leaves the door state may move on the way `direction` of `view`'s room: none while the way is a secret the character has not found.
static func leaves_of(view: MapRoomView, direction: String) -> Array[Node]:
	var found: Array[Node] = []
	if not view.is_inside_tree():
		return found
	for leaf: Node in view.get_tree().get_nodes_in_group(group_of(view.id, direction)):
		var way: Dictionary = leaf.get_meta(WAY)
		var map := (way["map"] as WeakRef).get_ref() as MapCatalogue
		if map != null and not DiscoveryPolicy.of(map).way_unknown(map, str(way["room"]), str(way["direction"])):
			found.append(leaf)
	return found
