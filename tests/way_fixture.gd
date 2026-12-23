extends RefCounted

# Made-up "sides" rows hung into a built room (FIX.794): what the leaf and cover smokes use now the one drawer is WayObject. A row has
# the faces, the window and the leaf the way's door has; WayObject draws it as for a real map (WayLooks for its kind). No map state.

const DoorStateScript = preload("res://src/runtime/features/door_state.gd")

class FakeDoors extends Node:
	var opened: Dictionary = {}
	var ways: Dictionary = {}
	func key_of(catalogue: MapCatalogue, id: String) -> String:
		return DoorStateScript.key_of(catalogue, id)
	func is_open(key: String, direction: String) -> bool:
		return opened.has(key + ":" + direction)
	func watch(way: WayObject, keys: PackedStringArray) -> void:
		for key: String in keys:
			if not ways.has(key):
				ways[key] = {}
			(ways[key] as Dictionary)[way.get_instance_id()] = way
	func unwatch(way: WayObject, keys: PackedStringArray) -> void:
		for key: String in keys:
			(ways.get(key, {}) as Dictionary).erase(way.get_instance_id())
	func open(key: String, direction: String, value: bool) -> void:
		if value:
			opened[key + ":" + direction] = true
		else:
			opened.erase(key + ":" + direction)
		for way: WayObject in (ways.get(key, {}) as Dictionary).values():
			way.refresh()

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
	var cover: Variant = {"of": "kit", "family": "worked", "kit": "", "reach": [0.7, 0.7]} if secret else null
	var plain: Dictionary = {"kind": "plank", "material": "timber", "file": "", "hinge": "a", "pivot": "left", "size": [width, height]}
	plain.merge(leaf, true)
	return {"key": "%s:%s|%s:%s" % [room_id, Grid.SIDES[side], other, Grid.SIDES[back]], "kind": "door", "states": ["open", "closed"],
		"drawer": WayObject.DRAWER, "frame": {"kind": "none", "file": "", "piece": ""}, "leaf": plain, "faces": {
			"a": {"room": room_id, "frame": "world", "dir": Grid.SIDES[side], "exit": true, "secret": secret, "covered": secret, "cover": cover, "wall": "kit",
				"window": {"at": [out.x * 2.0, -out.z * 2.0], "width": width, "height": height, "depth": depth}},
			"b": {"room": other, "frame": "world", "dir": Grid.SIDES[back], "exit": true, "secret": secret and both, "covered": secret and both, "cover": cover if both else null, "wall": "kit",
				"window": {"at": [-out.x * 2.0, out.z * 2.0], "width": width, "height": height, "depth": depth}}}}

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

static func way_on(view: MapRoomView, side: int, doors: Node) -> WayObject:
	for way: WayObject in WayObject.of_view(view):
		way.follow_doors(doors)
	for way: WayObject in WayObject.of_view(view):
		if way.direction() == Grid.SIDES[side]:
			return way
	return null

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

static func leaf_as_baked(leaf: Dictionary, kit: String = "") -> Dictionary:
	match str(leaf.get("kind", "")):
		"kit":
			var own: WallKits.Leaf = WallKits.leaf_of(kit, "")
			leaf["per_face"] = {"a": {"model": {"kit": kit, "file": own.path, "size": [own.size.x, own.size.y, own.size.z], "pair": own.pair}} if own != null else {}}
		"slab":
			leaf["per_face"] = {"a": {"slab": {"kit": "", "family": ""}}}
	leaf["scale"] = 1.0
	return leaf

static func swung_open(way: WayObject) -> bool:
	var node: Node3D = way.get_node_or_null(WayObject.LEAF_NODE) as Node3D
	if node == null or not node.visible:
		return true
	var body: Node = node.get_node_or_null("Collider")
	if body != null:
		for shape: Node in body.get_children():
			if not (shape as CollisionShape3D).disabled:
				return false
	var leaves: Array[MeshInstance3D] = WayObject.hung_leaves(node)
	return not leaves.is_empty() and leaves.all(func(leaf: MeshInstance3D) -> bool: return Door.of(leaf).open)
