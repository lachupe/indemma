class_name GemLeaves
extends RefCounted
## The movable leaves of a gem's cut model (FEAT.324; tools/gem_leaves.py cuts them, bake/sockets/socket_bed.py leaves_of() ties each to its exit in the
## row's `leaves`). The user's rule of 2026-11-09: the bake decides the look, the game only the state. So this hangs what the row names, in the
## view of the room the exit leaves, under Door.GEM_GATE + direction, as DoorLeaf and DoorLeafB: WayLid.door_leaves() finds them there and
## the exit's door state moves them, the one door path. They open outward whoever opens them (Door.fixed). A stone block is the wall's own
## faces, so hidden and shut it is that wall; open it is pushed out and slid aside (Door.slide). A model with no cut has no `leaves`, and
## draws as it always did.

## What a cut model's leaf node is called.
const NODE_PREFIX: String = "leaf_"

## Whether `entry` (a piece's) is a cut model: only then are its leaf nodes kept out of its body, whatever another model's nodes are called.
static func is_cut(entry: Dictionary) -> bool:
	return (entry.get("gem", {}) as Dictionary).has("leaves")

## Whether `node` is a leaf node of a cut model, or the mesh under one (an importer may nest it).
static func is_leaf(node: Node) -> bool:
	return str(node.name).begins_with(NODE_PREFIX) or (node.get_parent() != null and str(node.get_parent().name).begins_with(NODE_PREFIX))

## `root` (a model's scene, in no tree) with its leaves taken out where `entry` is a cut model: what NatureKit merges as the model's body.
static func body_of(root: Node3D, entry: Dictionary) -> Node3D:
	if not is_cut(entry):
		return root
	for child: Node in root.find_children(NODE_PREFIX + "*", "Node3D", true, false):
		if is_instance_valid(child) and child.get_parent() != null:
			child.get_parent().remove_child(child)
			child.free()
	return root

## The leaves of cut model `piece`: {node name: {"mesh", "at": where it lies shut in the piece's drawn frame (the body's centring applied)}}.
static func parts(piece: String) -> Dictionary:
	var found: Dictionary = {}
	var entry: Dictionary = NatureKit.entry_of(piece)
	var path: String = NatureKit.path_of(piece)
	if is_cut(entry) and not path.is_empty() and ResourceLoader.exists(path):
		var scene: PackedScene = KitLoad.scene(path, &"kit.load")
		var root: Node3D = scene.instantiate() as Node3D if scene != null else null
		if root != null:
			var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
			var shift: Vector3 = centring(root, meshes) if bool(entry.get("centre", false)) else Vector3.ZERO
			for child: Node in meshes:
				if is_leaf(child):
					var at: Transform3D = NatureMeshes.relative_transform(child as Node3D, root)
					var named: Node = child if str(child.name).begins_with(NODE_PREFIX) else child.get_parent()
					found[str(named.name)] = {"mesh": (child as MeshInstance3D).mesh, "at": Transform3D(at.basis, at.origin + shift)}
			root.free()
	return found

static func centring(root: Node3D, meshes: Array[Node]) -> Vector3:
	var body := AABB()
	var started: bool = false
	for child: Node in meshes:
		if is_leaf(child):
			continue
		var box: AABB = NatureMeshes.relative_transform(child as Node3D, root) * (child as MeshInstance3D).mesh.get_aabb()
		body = body.merge(box) if started else box
		started = true
	return Vector3(-body.get_center().x, -body.position.y, -body.get_center().z)

## Whether gem `row` has a leaf of its own on room `id`'s exit `direction`: the room's side then hangs none.
static func holds(row: Dictionary, id: String, direction: String) -> bool:
	for leaf: Variant in row.get("leaves", []) as Array:
		if str((leaf as Dictionary).get("room", "")) == id and str((leaf as Dictionary).get("direction", "")) == direction:
			return true
	return false

## Hangs, in `view`, the leaves of gem `row` on the exits of its room, the model standing at `spot` in the view (GemStand.spot_in(); `given`:
## the model's parts() where the caller has them). Returns the leaves hung. The model file is read only for a room that has a leaf.
static func hang(view: MapRoomView, spot: Transform3D, row: Dictionary, given: Dictionary = {}, catalogue: MapCatalogue = null) -> Array[MeshInstance3D]:
	var hung: Array[MeshInstance3D] = []
	var row_piece: String = str(row["piece"]) if row.get("piece") is String else ""
	var cache: Dictionary = {}
	if not row_piece.is_empty() and not given.is_empty():
		cache[row_piece] = given
	for way: Variant in row.get("leaves", []) as Array:
		if str((way as Dictionary).get("room", "")) != view.id:
			continue
		var own: String = str((way as Dictionary).get("piece", ""))
		var piece: String = own if not own.is_empty() else row_piece
		var base: Transform3D = spot
		if not own.is_empty():
			var part: Dictionary = part_of(row, own)
			if part.is_empty():
				continue
			base = spot * part_spot(part, float(row.get("sink", 0.0)))
		if not cache.has(piece):
			cache[piece] = parts(piece)
		var found: Dictionary = cache[piece]
		var nodes: Array = ((way as Dictionary).get("nodes", []) as Array).filter(func(n: Variant) -> bool: return found.has(str((n as Dictionary)["node"])))
		if nodes.is_empty():
			continue
		var holder := Node3D.new()
		holder.name = Door.GEM_GATE + str((way as Dictionary)["direction"])
		holder.transform = base * Transform3D(Basis(), Vector3(0.0, -NatureKit.base_of(piece), 0.0))
		view.add_child(holder)
		# The door's frame stands at the opening's middle: where the walk goes through it (WayObject.middle_of()).
		var middle := Vector3.ZERO
		for node: Variant in nodes:
			middle += (found[str((node as Dictionary)["node"])]["at"] as Transform3D).origin / float(nodes.size())
		for i: int in range(mini(nodes.size(), WayLid.LEAF_NAMES.size())):
			var leaf: MeshInstance3D = hang_one(view, holder, nodes[i], found[str((nodes[i] as Dictionary)["node"])], WayLid.LEAF_NAMES[i], middle)
			if not own.is_empty():
				leaf.set_meta(PART, own)
			hung.append(leaf)
		stand_panel(view, holder, way as Dictionary, piece, catalogue)
	return hung

const PANEL: String = "GemPanel_"
const PART: StringName = &"gem_part"
const PANEL_FILE: String = "res://data/props/gem_panels.json"
static var cut_panels: Dictionary = {}
static var panel_file: Dictionary = {}

class Switch extends Node:
	var policy: DiscoveryPolicy
	var catalogue: MapCatalogue
	var way_row: Dictionary
	var room: String
	var leaves: Node3D
	var panel: Node3D

	func follow() -> void:
		policy.secrets_changed.connect(_on_secrets)
		update()

	func _on_secrets(_id: String, _direction: String) -> void:
		update()

	func update() -> void:
		var hidden: bool = policy.face_hidden(way_row, func() -> bool: return HouseDoor.in_house_wall(catalogue, way_row, room))
		panel.visible = hidden
		leaves.visible = not hidden

static func stand_panel(view: MapRoomView, leaves: Node3D, way: Dictionary, piece: String, catalogue: MapCatalogue) -> Switch:
	if catalogue == null or not way.get("panel") is Dictionary:
		return null
	var way_row: Dictionary = WayRecords.side_row(catalogue, view.id, str(way["direction"]))
	if way_row.is_empty() or not DiscoveryPolicy.row_conceals(way_row):
		return null
	var made: Dictionary = panel_mesh(piece, way["panel"] as Dictionary)
	if made.is_empty():
		return null
	var mesh: ArrayMesh = made["mesh"]
	var holder := Node3D.new()
	holder.name = PANEL + str(way["direction"])
	holder.transform = leaves.transform
	var wall := MeshInstance3D.new()
	wall.name = "Wall"
	wall.mesh = mesh
	wall.position = made["shift"]
	if not str(way.get("piece", "")).is_empty():
		wall.set_meta(PART, piece)
	for surface: int in range(mesh.get_surface_count()):
		wall.set_surface_override_material(surface, view.kit_surface_material(mesh, surface))
	holder.add_child(wall)
	view.add_child(holder)
	var switch := Switch.new()
	switch.policy = DiscoveryPolicy.of(catalogue)
	switch.catalogue = catalogue
	switch.way_row = way_row
	switch.room = view.id
	switch.leaves = leaves
	switch.panel = holder
	holder.add_child(switch)
	switch.follow()
	return switch

static func panels_of(view: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child: Node in view.get_children():
		if str(child.name).begins_with(PANEL):
			for wall: Node in child.find_children("*", "MeshInstance3D", true, false):
				out.append(wall as MeshInstance3D)
	return out

static func panel_mesh(piece: String, spec: Dictionary) -> Dictionary:
	var key: String = str(spec.get("key", ""))
	if cut_panels.has(key):
		return cut_panels[key]
	var entry: Dictionary = NatureKit.entry_of(piece)
	var path: String = NatureKit.path_of(piece)
	var sidecar: Dictionary = panel_data().get(key, {})
	if sidecar.is_empty() or not is_cut(entry) or path.is_empty() or not ResourceLoader.exists(path):
		return {}
	var scene: PackedScene = KitLoad.scene(path, &"kit.load")
	var root: Node3D = scene.instantiate() as Node3D if scene != null else null
	if root == null:
		return {}
	var meshes: Array[Node] = root.find_children(str(spec["node"]), "MeshInstance3D", true, false)
	var shift: Vector3 = centring(root, root.find_children("*", "MeshInstance3D", true, false)) if bool(entry.get("centre", false)) else Vector3.ZERO
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = Marshalls.base64_to_raw(str(sidecar["pos"])).to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = Marshalls.base64_to_raw(str(sidecar["nrm"])).to_vector3_array()
	arrays[Mesh.ARRAY_TEX_UV] = Marshalls.base64_to_raw(str(sidecar["uv"])).to_vector2_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if not meshes.is_empty():
		mesh.surface_set_material(0, (meshes[0] as MeshInstance3D).mesh.surface_get_material(int(spec["surface"])))
	root.free()
	var made: Dictionary = {"mesh": mesh, "shift": shift}
	cut_panels[key] = made
	return made

static func panel_data() -> Dictionary:
	if panel_file.is_empty():
		var file := FileAccess.open(PANEL_FILE, FileAccess.READ)
		panel_file = JSON.parse_string(file.get_as_text()) as Dictionary if file != null else {}
	return panel_file

## A part's place in the gem's frame: `at` [east, north] units of the gem's front at turn 0, on the bed (`sink` over the model's
## bottom, less the piece's own sink), turned by its `turn` (degrees counter clockwise), at its `scale`.
static func part_spot(part: Dictionary, sink: float) -> Transform3D:
	var at: Array = part["at"]
	var scale: float = float(part.get("scale", 1.0))
	var own: float = float(NatureKit.entry_of(str(part.get("piece", ""))).get("sink", 0.0))
	var place := Vector3(-float(at[0]), sink - own * scale + float(part.get("rise", 0.0)), float(at[1]))
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(part.get("turn", 0.0)))).scaled(Vector3.ONE * scale), place)

static func part_of(row: Dictionary, piece: String) -> Dictionary:
	for part: Variant in row.get("parts", []) as Array:
		if str((part as Dictionary).get("piece", "")) == piece:
			return part as Dictionary
	return {}

## One leaf, shut, on its hinge: its baked open pose (`turn` degrees about up, or `slide` in the model's frame) is the Door's.
static func hang_one(view: MapRoomView, holder: Node3D, node: Dictionary, part: Dictionary, leaf_name: String, middle: Vector3) -> MeshInstance3D:
	var leaf := MeshInstance3D.new()
	leaf.name = leaf_name
	leaf.mesh = part["mesh"]
	for surface: int in range(leaf.mesh.get_surface_count()):
		leaf.set_surface_override_material(surface, view.kit_surface_material(leaf.mesh, surface))
	holder.add_child(leaf)
	var at: Transform3D = part["at"]
	var turn: float = float(node.get("turn", 0.0))
	var axis: Vector3 = Vector3.UP if turn >= 0.0 else Vector3.DOWN
	var open_angle: float = deg_to_rad(absf(turn)) if node.has("turn") else 1.0
	WayLid.hang_leaf(view, leaf, Transform3D(Basis(), middle), axis, at.origin - middle, Vector3.ONE, Transform3D(at.basis, Vector3.ZERO), open_angle)
	var door: Door = Door.of(leaf)
	door.fixed = true
	if node.has("slide"):
		var slide: Array = node["slide"]
		door.slide = Vector3(float(slide[0]), float(slide[1]), float(slide[2]))
	return leaf

static func outer_pair(catalogue: MapCatalogue, id: String, row: Dictionary) -> Dictionary:
	if not row.has("space") or not row.has("parts") or row.has("leaves"):
		return {}
	for direction: String in Grid.SIDES:
		var way := WayRecords.side_row(catalogue, id, direction)
		if way.get("kind") != "portal" or not WayRecords.shuts(way) or TypedRead.dict(way, "leaf").get("kind") != "none":
			continue
		var model := HouseKitCrown.gate_model(TypedRead.text(way, "key"))
		if model.has("outer_pair") and model.get("lift_frame") == row["space"]:
			return {"direction":direction, "outer_pair":model["outer_pair"]}
	return {}

static func hang_pair(view: MapRoomView, model: Node3D, direction: String, halves: Array[MeshInstance3D]) -> void:
	var holder := Node3D.new()
	holder.name = Door.GEM_GATE + direction
	holder.transform = model.transform
	var normal := holder.basis.inverse() * RectIndex.side_normal(Grid.SIDES.find(direction))
	var centres: Array[Vector3] = []
	for half: MeshInstance3D in halves:
		centres.append(half.transform * half.get_aabb().get_center())
	var middle := (centres[0] + centres[1]) * 0.5
	view.add_child(holder)
	for i: int in halves.size():
		var leaf := halves[i]
		var shut := leaf.transform
		var offset := centres[i] - middle
		var pin := centres[i] + offset
		var axis := Vector3.UP if (-offset).cross(normal).y > 0 else Vector3.DOWN
		model.remove_child(leaf)
		leaf.name = WayLid.LEAF_NAMES[i]
		holder.add_child(leaf)
		WayLid.hang_leaf(view, leaf, Transform3D(Basis.IDENTITY, middle), axis, offset * 2.0, Vector3.ONE,
				Transform3D(shut.basis, shut.origin - pin), WayLid.DOOR_SWING)
		Door.of(leaf).fixed = true
