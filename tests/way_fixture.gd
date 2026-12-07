extends RefCounted

# Made-up "sides" rows hung into a built room (FIX.794): what the leaf and cover smokes use now the one drawer is WayObject. A row has
# the faces, the window and the leaf the way's door has; WayObject draws it as for a real map (WayLooks for its kind). No map state.

## A catalogue's rooms keyed to a server id, and a DoorState stand-in: `opened` holds "key:direction" for each door that is open.
class FakeDoors extends Node:
	signal changed
	var opened: Dictionary = {}
	func key_of(catalogue: MapCatalogue, id: String) -> String:
		return str(catalogue.rooms[id].get("server_id", id))
	func is_open(key: String, direction: String) -> bool:
		return opened.has(key + ":" + direction)
	func open(key: String, direction: String, value: bool) -> void:
		if value:
			opened[key + ":" + direction] = true
		else:
			opened.erase(key + ":" + direction)
		changed.emit()

## One row of a way from `view`'s room through side `side` to `other`, drawn by WayObject: `leaf` is the leaf (kind, material, size ...,
## merged over a plain one), `secret` hides face a under a cover of the wall, `state` the row's states.
static func row_of(view: MapRoomView, side: int, other: String, leaf: Dictionary, secret: bool = false, width: float = 1.4,
		height: float = 2.4, depth: float = 0.6) -> Dictionary:
	return row_between(view.id, side, other, leaf, secret, width, height, depth)

## The same row for room `room_id` through side `side` to room `other` (no view needed); `both` makes both faces secret.
static func row_between(room_id: String, side: int, other: String, leaf: Dictionary, secret: bool = false, width: float = 1.4,
		height: float = 2.4, depth: float = 0.6, both: bool = false) -> Dictionary:
	var out: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][side]
	var back: int = (side + 2) % 4
	var cover: Variant = {"of": "wall", "kit": "", "look": "", "family": "", "walls": ""} if secret else null
	var plain: Dictionary = {"kind": "plank", "material": "timber", "file": "", "hinge": "a", "pivot": "left", "size": [width, height]}
	plain.merge(leaf, true)
	return {"key": "%s:%s|%s:%s" % [room_id, Grid.SIDES[side], other, Grid.SIDES[back]], "kind": "door", "states": ["open", "closed"],
		"drawer": WayObject.DRAWER, "frame": {"kind": "none", "file": "", "piece": ""}, "leaf": plain, "faces": {
			"a": {"room": room_id, "frame": "world", "dir": Grid.SIDES[side], "exit": true, "secret": secret, "cover": cover, "wall": "kit",
				"window": {"at": [out.x * 2.0, -out.z * 2.0], "width": width, "height": height, "depth": depth}},
			"b": {"room": other, "frame": "world", "dir": Grid.SIDES[back], "exit": true, "secret": secret and both, "cover": cover if both else null, "wall": "kit",
				"window": {"at": [-out.x * 2.0, out.z * 2.0], "width": width, "height": height, "depth": depth}}}}

## The row of the door record `door` (EdgeWays.door_on(), the record the bake's rows come from) on `side` of `view`: its leaf word and
## material (and a secret's found leaf and cover), sized by `width` x `height`.
static func row_of_door(view: MapRoomView, side: int, other: String, door: Dictionary, width: float = 1.4, height: float = 2.4,
		catalogue: MapCatalogue = null) -> Dictionary:
	return row_door(view.id, side, other, door, width, height, catalogue)

## The same for room `room_id`, no view needed; both faces secret where the record's way is.
static func row_door(room_id: String, side: int, other: String, door: Dictionary, width: float = 1.4, height: float = 2.4,
		catalogue: MapCatalogue = null) -> Dictionary:
	var leaf: Dictionary = {"kind": str(door.get("leaf", "plank")), "material": str(door.get("material", "timber")),
			"found_leaf": str(door.get("found_leaf", "")), "found_material": str(door.get("found_material", "")), "cover": str(door.get("cover", "")),
			"hinge": "a", "size": [width, height]}
	# The leaf's look details from the one owner the bake's rows use (WaySides.leaf_details()): the edge here is made up, its wall wear the door's own.
	var edge: Dictionary = {"a": room_id, "dir_a": Grid.SIDES[side], "kit_a": {"kit": str(door.get("kit", "")), "family": str(door.get("family", ""))}}
	WaySides.leaf_details(leaf, door, edge, catalogue, {})
	var secret: bool = bool(door.get("secret", false))
	var row: Dictionary = row_between(room_id, side, other, leaf, secret, width, height, 0.6, true)
	if secret:
		var cover: Dictionary = {"of": "leaf" if str(door.get("leaf", "")) in ["growth", "thicket", "boulder", "rock", "branches", "burrow", "heap"] else "wall",
				"kit": "", "look": "", "family": "", "walls": ""}
		row["faces"]["a"]["cover"] = cover
		row["faces"]["b"]["cover"] = cover
	return row

## Puts a row into `catalogue`'s "sides" for every door of its horizontal exits, made from the door records the rooms' words give (what the
## bake does for the real map; a made-up map has none), so a built room draws its doors as WayObject does. Call before the rooms are built.
static func inject(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	for id: String in catalogue.rooms:
		var exits: Dictionary = catalogue.rooms[id].get("exits", {})
		for side: int in range(4):
			var direction: String = Grid.SIDES[side]
			if not exits.has(direction) or not "DOOR" in (exits[direction] as Dictionary).get("flags", []):
				continue
			var outgoing: Array = (exits[direction] as Dictionary).get("outgoing", [])
			var door: Dictionary = EdgeWays.door_on(catalogue, overlay, id, side)
			if outgoing.is_empty() or door.is_empty() or not catalogue.rooms.has(str(outgoing[0])):
				continue
			var row: Dictionary = row_door(id, side, str(outgoing[0]), door, 1.4, 2.4, catalogue)
			var back: String = "%s:%s|%s:%s" % [outgoing[0], Grid.SIDES[(side + 2) % 4], id, direction]
			if not WayRecords.sides(catalogue).has(back):
				WayRecords.sides(catalogue)[str(row["key"])] = row

## Hangs face a of `row` under `view` as hang_all() does (holder, ground, label, follow) and returns it. The look reads the row alone.
static func hang(view: MapRoomView, catalogue: MapCatalogue, doors: Node, row: Dictionary, _overlay: MapOverlay = null) -> WayObject:
	var way: WayObject = WayObject.make(row, "a")
	var holder: Node3D = view.get_node_or_null(WayObject.HOLDER) as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = WayObject.HOLDER
		view.add_child(holder)
	holder.add_child(way)
	way.stand_on(Placement.view_ground(view))
	way.labelled(view)
	way.follow(catalogue, doors, DiscoveryPolicy.of(catalogue))
	return way

## The pieces a way's leaf (or cover) draws: the meshes under WayLeaf (WayCover), the look's own children, not the plain board.
static func pieces(way: WayObject, node_name: String = WayObject.LEAF_NODE) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var node: Node = way.get_node_or_null(node_name)
	if node == null:
		return out
	for found: Node in node.find_children("*", "MeshInstance3D", true, false):
		out.append(found as MeshInstance3D)
	return out

## True where the leaf drawn is a look's (WayLooks), not the plain board WayObject draws for a kind it has no look for: some piece is hung
## as a door leaf (a Door on it) or names what it was made as (the metas the looks put on their pieces).
static func looked(way: WayObject) -> bool:
	for found: MeshInstance3D in pieces(way):
		if Door.of(found) != null or found.has_meta("made") or found.has_meta("piece") or found.has_meta("growth_look"):
			return true
	return false
