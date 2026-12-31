class_name GemLeaves
extends RefCounted
const LapSpy_gem_leaves = preload("res://tools/lap_spy.gd")
## The movable leaves of a gem's cut model (FEAT.324; tools/gem_leaves.py cuts them, bake/sockets/socket_bed.py leaves_of() ties each to its exit in the
## row's `leaves`). The user's rule of 2026-11-09: the bake decides the look, the game only the state. So this hangs what the row names, in the
## view of the room the exit leaves, under Door.GEM_GATE + direction, as DoorLeaf and DoorLeafB: WayLid.door_leaves() finds them there and
## the exit's door state moves them, the one door path. They open outward whoever opens them (Door.fixed). A stone block is the wall's own
## faces, so hidden and shut it is that wall; open it is pushed out and slid aside (Door.slide). A model with no cut has no `leaves`, and
## draws as it always did.

const FRONT_YAW: float = PI
## What a cut model's leaf node is called.
const NODE_PREFIX: String = "leaf_"

## Whether `entry` (a piece's) is a cut model: only then are its leaf nodes kept out of its body, whatever another model's nodes are called.
static func is_cut(entry: Dictionary) -> bool:
	LapSpy_gem_leaves.lap("gem_leaves:16")
	return (entry.get("gem", {}) as Dictionary).has("leaves")

## Whether `node` is a leaf node of a cut model, or the mesh under one (an importer may nest it).
static func is_leaf(node: Node) -> bool:
	LapSpy_gem_leaves.lap("gem_leaves:20")
	return str(node.name).begins_with(NODE_PREFIX) or (node.get_parent() != null and str(node.get_parent().name).begins_with(NODE_PREFIX))

## `root` (a model's scene, in no tree) with its leaves taken out where `entry` is a cut model: what NatureKit merges as the model's body.
static func body_of(root: Node3D, entry: Dictionary) -> Node3D:
	LapSpy_gem_leaves.lap("gem_leaves:24")
	if not is_cut(entry):
		LapSpy_gem_leaves.lap("gem_leaves:25")
		return root
	LapSpy_gem_leaves.lap("gem_leaves:26")
	for child: Node in root.find_children(NODE_PREFIX + "*", "Node3D", true, false):
		LapSpy_gem_leaves.lap("gem_leaves:27")
		if is_instance_valid(child) and child.get_parent() != null:
			LapSpy_gem_leaves.lap("gem_leaves:28")
			child.get_parent().remove_child(child)
			LapSpy_gem_leaves.lap("gem_leaves:29")
			child.free()
	LapSpy_gem_leaves.lap("gem_leaves:30")
	return root

## The leaves of cut model `piece`: {node name: {"mesh", "at": where it lies shut in the piece's drawn frame (the body's centring applied)}}.
static func parts(piece: String) -> Dictionary:
	LapSpy_gem_leaves.lap("gem_leaves:34")
	var found: Dictionary = {}
	LapSpy_gem_leaves.lap("gem_leaves:35")
	var entry: Dictionary = NatureKit.entry_of(piece)
	LapSpy_gem_leaves.lap("gem_leaves:36")
	var path: String = NatureKit.path_of(piece)
	LapSpy_gem_leaves.lap("gem_leaves:37")
	if is_cut(entry) and not path.is_empty() and ResourceLoader.exists(path):
		LapSpy_gem_leaves.lap("gem_leaves:38")
		var scene: PackedScene = KitLoad.scene(path, &"kit.load")
		LapSpy_gem_leaves.lap("gem_leaves:39")
		var root: Node3D = scene.instantiate() as Node3D if scene != null else null
		LapSpy_gem_leaves.lap("gem_leaves:40")
		if root != null:
			LapSpy_gem_leaves.lap("gem_leaves:41")
			var meshes: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
			LapSpy_gem_leaves.lap("gem_leaves:42")
			var shift: Vector3 = centring(root, meshes) if bool(entry.get("centre", false)) else Vector3.ZERO
			LapSpy_gem_leaves.lap("gem_leaves:43")
			for child: Node in meshes:
				LapSpy_gem_leaves.lap("gem_leaves:44")
				if is_leaf(child):
					LapSpy_gem_leaves.lap("gem_leaves:45")
					var at: Transform3D = NatureMeshes.relative_transform(child as Node3D, root)
					LapSpy_gem_leaves.lap("gem_leaves:46")
					var named: Node = child if str(child.name).begins_with(NODE_PREFIX) else child.get_parent()
					LapSpy_gem_leaves.lap("gem_leaves:47")
					found[str(named.name)] = {"mesh": (child as MeshInstance3D).mesh, "at": Transform3D(at.basis, at.origin + shift)}
			LapSpy_gem_leaves.lap("gem_leaves:48")
			root.free()
	LapSpy_gem_leaves.lap("gem_leaves:49")
	return found

static func centring(root: Node3D, meshes: Array[Node]) -> Vector3:
	LapSpy_gem_leaves.lap("gem_leaves:52")
	var body := AABB()
	LapSpy_gem_leaves.lap("gem_leaves:53")
	var started: bool = false
	LapSpy_gem_leaves.lap("gem_leaves:54")
	for child: Node in meshes:
		LapSpy_gem_leaves.lap("gem_leaves:55")
		if is_leaf(child):
			LapSpy_gem_leaves.lap("gem_leaves:56")
			continue
		LapSpy_gem_leaves.lap("gem_leaves:57")
		var box: AABB = NatureMeshes.relative_transform(child as Node3D, root) * (child as MeshInstance3D).mesh.get_aabb()
		LapSpy_gem_leaves.lap("gem_leaves:58")
		body = body.merge(box) if started else box
		LapSpy_gem_leaves.lap("gem_leaves:59")
		started = true
	LapSpy_gem_leaves.lap("gem_leaves:60")
	return Vector3(-body.get_center().x, -body.position.y, -body.get_center().z)

## Whether gem `row` has a leaf of its own on room `id`'s exit `direction`: the room's side then hangs none.
static func holds(row: Dictionary, id: String, direction: String) -> bool:
	LapSpy_gem_leaves.lap("gem_leaves:64")
	for leaf: Variant in row.get("leaves", []) as Array:
		LapSpy_gem_leaves.lap("gem_leaves:65")
		if str((leaf as Dictionary).get("room", "")) == id and str((leaf as Dictionary).get("direction", "")) == direction:
			LapSpy_gem_leaves.lap("gem_leaves:66")
			return true
	LapSpy_gem_leaves.lap("gem_leaves:67")
	return false

## Hangs, in `view`, the leaves of gem `row` on the exits of its room, the model standing at `spot` in the view (GemStand.spot_in(); `given`:
## the model's parts() where the caller has them). Returns the leaves hung. The model file is read only for a room that has a leaf.
static func hang(view: MapRoomView, spot: Transform3D, row: Dictionary, given: Dictionary = {}, catalogue: MapCatalogue = null) -> Array[MeshInstance3D]:
	LapSpy_gem_leaves.lap("gem_leaves:72")
	var hung: Array[MeshInstance3D] = []
	LapSpy_gem_leaves.lap("gem_leaves:73")
	var row_piece: String = str(row["piece"]) if row.get("piece") is String else ""
	LapSpy_gem_leaves.lap("gem_leaves:74")
	var cache: Dictionary = {}
	LapSpy_gem_leaves.lap("gem_leaves:75")
	if not row_piece.is_empty() and not given.is_empty():
		LapSpy_gem_leaves.lap("gem_leaves:76")
		cache[row_piece] = given
	LapSpy_gem_leaves.lap("gem_leaves:77")
	for way: Variant in row.get("leaves", []) as Array:
		LapSpy_gem_leaves.lap("gem_leaves:78")
		if str((way as Dictionary).get("room", "")) != view.id:
			LapSpy_gem_leaves.lap("gem_leaves:79")
			continue
		LapSpy_gem_leaves.lap("gem_leaves:80")
		var own: String = str((way as Dictionary).get("piece", ""))
		LapSpy_gem_leaves.lap("gem_leaves:81")
		var piece: String = own if not own.is_empty() else row_piece
		LapSpy_gem_leaves.lap("gem_leaves:82")
		var base: Transform3D = spot
		LapSpy_gem_leaves.lap("gem_leaves:83")
		if not own.is_empty():
			LapSpy_gem_leaves.lap("gem_leaves:84")
			var part: Dictionary = part_of(row, own)
			LapSpy_gem_leaves.lap("gem_leaves:85")
			if part.is_empty():
				LapSpy_gem_leaves.lap("gem_leaves:86")
				continue
			LapSpy_gem_leaves.lap("gem_leaves:87")
			base = spot * part_spot(part, float(row.get("sink", 0.0)))
		LapSpy_gem_leaves.lap("gem_leaves:88")
		if not cache.has(piece):
			LapSpy_gem_leaves.lap("gem_leaves:89")
			cache[piece] = parts(piece)
		LapSpy_gem_leaves.lap("gem_leaves:90")
		var found: Dictionary = cache[piece]
		LapSpy_gem_leaves.lap("gem_leaves:91")
		var nodes: Array = ((way as Dictionary).get("nodes", []) as Array).filter(func(n: Variant) -> bool: return found.has(str((n as Dictionary)["node"])))
		LapSpy_gem_leaves.lap("gem_leaves:92")
		if nodes.is_empty():
			LapSpy_gem_leaves.lap("gem_leaves:93")
			continue
		LapSpy_gem_leaves.lap("gem_leaves:94")
		var holder := Node3D.new()
		LapSpy_gem_leaves.lap("gem_leaves:95")
		holder.name = Door.GEM_GATE + str((way as Dictionary)["direction"])
		LapSpy_gem_leaves.lap("gem_leaves:96")
		holder.transform = base * Transform3D(Basis(), Vector3(0.0, -NatureKit.base_of(piece), 0.0))
		LapSpy_gem_leaves.lap("gem_leaves:97")
		view.add_child(holder)
		# The door's frame stands at the opening's middle: where the walk goes through it (WayObject.middle_of()).
		LapSpy_gem_leaves.lap("gem_leaves:99")
		var middle := Vector3.ZERO
		LapSpy_gem_leaves.lap("gem_leaves:100")
		for node: Variant in nodes:
			LapSpy_gem_leaves.lap("gem_leaves:101")
			middle += (found[str((node as Dictionary)["node"])]["at"] as Transform3D).origin / float(nodes.size())
		LapSpy_gem_leaves.lap("gem_leaves:102")
		for i: int in range(mini(nodes.size(), WayLid.LEAF_NAMES.size())):
			LapSpy_gem_leaves.lap("gem_leaves:103")
			var leaf: MeshInstance3D = hang_one(view, holder, nodes[i], found[str((nodes[i] as Dictionary)["node"])], WayLid.LEAF_NAMES[i], middle)
			LapSpy_gem_leaves.lap("gem_leaves:104")
			if not own.is_empty():
				LapSpy_gem_leaves.lap("gem_leaves:105")
				leaf.set_meta(PART, own)
			LapSpy_gem_leaves.lap("gem_leaves:106")
			hung.append(leaf)
		LapSpy_gem_leaves.lap("gem_leaves:107")
		stand_panel(view, holder, way as Dictionary, piece, catalogue)
	LapSpy_gem_leaves.lap("gem_leaves:108")
	return hung

const PANEL: String = "GemPanel_"
const PART: StringName = &"gem_part"
const PANELS: JSON = preload("res://data/props/gem_panels.json")
const CUT: StringName = &"cut"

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
		var hidden: bool = policy.face_hidden(way_row, func() -> bool: return HouseDoor.in_whole_wall(catalogue, way_row, room))
		panel.visible = hidden
		leaves.visible = not hidden

static func stand_panel(view: MapRoomView, leaves: Node3D, way: Dictionary, piece: String, catalogue: MapCatalogue) -> Switch:
	LapSpy_gem_leaves.lap("gem_leaves:136")
	if catalogue == null or not way.get("panel") is Dictionary:
		LapSpy_gem_leaves.lap("gem_leaves:137")
		return null
	LapSpy_gem_leaves.lap("gem_leaves:138")
	var way_row: Dictionary = WayRecords.side_row(catalogue, view.id, str(way["direction"]))
	LapSpy_gem_leaves.lap("gem_leaves:139")
	if way_row.is_empty() or not DiscoveryPolicy.row_conceals(way_row):
		LapSpy_gem_leaves.lap("gem_leaves:140")
		return null
	LapSpy_gem_leaves.lap("gem_leaves:141")
	var mesh: ArrayMesh = panel_mesh(piece, way["panel"] as Dictionary)
	LapSpy_gem_leaves.lap("gem_leaves:142")
	if mesh == null:
		LapSpy_gem_leaves.lap("gem_leaves:143")
		return null
	LapSpy_gem_leaves.lap("gem_leaves:144")
	var holder := Node3D.new()
	LapSpy_gem_leaves.lap("gem_leaves:145")
	holder.name = PANEL + str(way["direction"])
	LapSpy_gem_leaves.lap("gem_leaves:146")
	holder.transform = leaves.transform
	LapSpy_gem_leaves.lap("gem_leaves:147")
	var wall := MeshInstance3D.new()
	LapSpy_gem_leaves.lap("gem_leaves:148")
	wall.name = "Wall"
	LapSpy_gem_leaves.lap("gem_leaves:149")
	wall.mesh = mesh
	LapSpy_gem_leaves.lap("gem_leaves:150")
	if not str(way.get("piece", "")).is_empty():
		LapSpy_gem_leaves.lap("gem_leaves:151")
		wall.set_meta(PART, piece)
	LapSpy_gem_leaves.lap("gem_leaves:152")
	for surface: int in range(mesh.get_surface_count()):
		LapSpy_gem_leaves.lap("gem_leaves:153")
		wall.set_surface_override_material(surface, view.kit_surface_material(mesh, surface))
	LapSpy_gem_leaves.lap("gem_leaves:154")
	holder.add_child(wall)
	LapSpy_gem_leaves.lap("gem_leaves:155")
	view.add_child(holder)
	LapSpy_gem_leaves.lap("gem_leaves:156")
	var switch := Switch.new()
	LapSpy_gem_leaves.lap("gem_leaves:157")
	switch.policy = DiscoveryPolicy.of(catalogue)
	LapSpy_gem_leaves.lap("gem_leaves:158")
	switch.catalogue = catalogue
	LapSpy_gem_leaves.lap("gem_leaves:159")
	switch.way_row = way_row
	LapSpy_gem_leaves.lap("gem_leaves:160")
	switch.room = view.id
	LapSpy_gem_leaves.lap("gem_leaves:161")
	switch.leaves = leaves
	LapSpy_gem_leaves.lap("gem_leaves:162")
	switch.panel = holder
	LapSpy_gem_leaves.lap("gem_leaves:163")
	holder.add_child(switch)
	LapSpy_gem_leaves.lap("gem_leaves:164")
	switch.follow()
	LapSpy_gem_leaves.lap("gem_leaves:165")
	return switch

static func panels_of(view: Node) -> Array[MeshInstance3D]:
	LapSpy_gem_leaves.lap("gem_leaves:168")
	var out: Array[MeshInstance3D] = []
	LapSpy_gem_leaves.lap("gem_leaves:169")
	for child: Node in view.get_children():
		LapSpy_gem_leaves.lap("gem_leaves:170")
		if str(child.name).begins_with(PANEL):
			LapSpy_gem_leaves.lap("gem_leaves:171")
			for wall: Node in child.find_children("*", "MeshInstance3D", true, false):
				LapSpy_gem_leaves.lap("gem_leaves:172")
				out.append(wall as MeshInstance3D)
	LapSpy_gem_leaves.lap("gem_leaves:173")
	return out

static func panel_mesh(piece: String, spec: Dictionary) -> ArrayMesh:
	LapSpy_gem_leaves.lap("gem_leaves:176")
	var key: String = str(spec.get("key", ""))
	LapSpy_gem_leaves.lap("gem_leaves:177")
	var cut: Dictionary = PANELS.get_meta(CUT) as Dictionary if PANELS.has_meta(CUT) else {}
	LapSpy_gem_leaves.lap("gem_leaves:178")
	if cut.has(key):
		LapSpy_gem_leaves.lap("gem_leaves:179")
		return cut[key] as ArrayMesh
	LapSpy_gem_leaves.lap("gem_leaves:180")
	var held: Dictionary = (PANELS.data as Dictionary).get(key, {}) if PANELS.data is Dictionary else {}
	LapSpy_gem_leaves.lap("gem_leaves:181")
	var body: Mesh = NatureMeshes.mesh(piece)
	LapSpy_gem_leaves.lap("gem_leaves:182")
	if held.is_empty() or body == null or not is_cut(NatureKit.entry_of(piece)):
		LapSpy_gem_leaves.lap("gem_leaves:183")
		return null
	LapSpy_gem_leaves.lap("gem_leaves:184")
	var arrays: Array = []
	LapSpy_gem_leaves.lap("gem_leaves:185")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_gem_leaves.lap("gem_leaves:186")
	arrays[Mesh.ARRAY_VERTEX] = Marshalls.base64_to_raw(str(held["pos"])).to_vector3_array()
	LapSpy_gem_leaves.lap("gem_leaves:187")
	arrays[Mesh.ARRAY_NORMAL] = Marshalls.base64_to_raw(str(held["nrm"])).to_vector3_array()
	LapSpy_gem_leaves.lap("gem_leaves:188")
	arrays[Mesh.ARRAY_TEX_UV] = Marshalls.base64_to_raw(str(held["uv"])).to_vector2_array()
	LapSpy_gem_leaves.lap("gem_leaves:189")
	var mesh := ArrayMesh.new()
	LapSpy_gem_leaves.lap("gem_leaves:190")
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_gem_leaves.lap("gem_leaves:191")
	mesh.surface_set_material(0, body.surface_get_material(mini(int(spec["surface"]), body.get_surface_count() - 1)))
	LapSpy_gem_leaves.lap("gem_leaves:192")
	cut[key] = mesh
	LapSpy_gem_leaves.lap("gem_leaves:193")
	PANELS.set_meta(CUT, cut)
	LapSpy_gem_leaves.lap("gem_leaves:194")
	return mesh

## Where a floor model stands in its room's frame (the frame's 0 is the room's floor): its bottom on the floor (less a sunk base), `at`
## [east, north] units from the room's middle, turned by its `turn`, at its `scale`. The bake's numbers only.
static func floor_spot(row: Dictionary) -> Transform3D:
	LapSpy_gem_leaves.lap("gem_leaves:199")
	var at: Array = row.get("at", [0.0, 0.0])
	LapSpy_gem_leaves.lap("gem_leaves:200")
	var scale: float = float(row.get("scale", 1.0))
	LapSpy_gem_leaves.lap("gem_leaves:201")
	var place := Vector3(float(at[0]), -float(row.get("sink", 0.0)) * scale, -float(at[1]))
	LapSpy_gem_leaves.lap("gem_leaves:202")
	return Transform3D(Basis(Vector3.UP, FRONT_YAW + deg_to_rad(float(row.get("turn", 0.0)))).scaled(Vector3.ONE * scale), place)

static func part_spot(part: Dictionary, sink: float) -> Transform3D:
	LapSpy_gem_leaves.lap("gem_leaves:205")
	var at: Array = part["at"]
	LapSpy_gem_leaves.lap("gem_leaves:206")
	var scale: float = float(part.get("scale", 1.0))
	LapSpy_gem_leaves.lap("gem_leaves:207")
	var own: float = float(NatureKit.entry_of(str(part.get("piece", ""))).get("sink", 0.0))
	LapSpy_gem_leaves.lap("gem_leaves:208")
	var place := Vector3(-float(at[0]), sink - own * scale + float(part.get("rise", 0.0)), float(at[1]))
	LapSpy_gem_leaves.lap("gem_leaves:209")
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(part.get("turn", 0.0)))).scaled(Vector3.ONE * scale), place)

static func part_of(row: Dictionary, piece: String) -> Dictionary:
	LapSpy_gem_leaves.lap("gem_leaves:212")
	for part: Variant in row.get("parts", []) as Array:
		LapSpy_gem_leaves.lap("gem_leaves:213")
		if str((part as Dictionary).get("piece", "")) == piece:
			LapSpy_gem_leaves.lap("gem_leaves:214")
			return part as Dictionary
	LapSpy_gem_leaves.lap("gem_leaves:215")
	return {}

## One leaf, shut, on its hinge: its baked open pose (`turn` degrees about up, or `slide` in the model's frame) is the Door's.
static func hang_one(view: MapRoomView, holder: Node3D, node: Dictionary, part: Dictionary, leaf_name: String, middle: Vector3) -> MeshInstance3D:
	LapSpy_gem_leaves.lap("gem_leaves:219")
	var leaf := MeshInstance3D.new()
	LapSpy_gem_leaves.lap("gem_leaves:220")
	leaf.name = leaf_name
	LapSpy_gem_leaves.lap("gem_leaves:221")
	leaf.mesh = part["mesh"]
	LapSpy_gem_leaves.lap("gem_leaves:222")
	for surface: int in range(leaf.mesh.get_surface_count()):
		LapSpy_gem_leaves.lap("gem_leaves:223")
		leaf.set_surface_override_material(surface, view.kit_surface_material(leaf.mesh, surface))
	LapSpy_gem_leaves.lap("gem_leaves:224")
	holder.add_child(leaf)
	LapSpy_gem_leaves.lap("gem_leaves:225")
	var at: Transform3D = part["at"]
	LapSpy_gem_leaves.lap("gem_leaves:226")
	var turn: float = float(node.get("turn", 0.0))
	LapSpy_gem_leaves.lap("gem_leaves:227")
	var axis: Vector3 = Vector3.UP if turn >= 0.0 else Vector3.DOWN
	LapSpy_gem_leaves.lap("gem_leaves:228")
	var open_angle: float = deg_to_rad(absf(turn)) if node.has("turn") else 1.0
	LapSpy_gem_leaves.lap("gem_leaves:229")
	WayLid.hang_leaf(view, leaf, Transform3D(Basis(), middle), axis, at.origin - middle, Vector3.ONE, Transform3D(at.basis, Vector3.ZERO), open_angle)
	LapSpy_gem_leaves.lap("gem_leaves:230")
	var door: Door = Door.of(leaf)
	LapSpy_gem_leaves.lap("gem_leaves:231")
	door.fixed = true
	LapSpy_gem_leaves.lap("gem_leaves:232")
	if node.has("slide"):
		LapSpy_gem_leaves.lap("gem_leaves:233")
		var slide: Array = node["slide"]
		LapSpy_gem_leaves.lap("gem_leaves:234")
		door.slide = Vector3(float(slide[0]), float(slide[1]), float(slide[2]))
	LapSpy_gem_leaves.lap("gem_leaves:235")
	return leaf

static func outer_pair(catalogue: MapCatalogue, id: String, row: Dictionary) -> Dictionary:
	LapSpy_gem_leaves.lap("gem_leaves:238")
	if not row.has("space") or not row.has("parts") or row.has("leaves"):
		LapSpy_gem_leaves.lap("gem_leaves:239")
		return {}
	LapSpy_gem_leaves.lap("gem_leaves:240")
	for direction: String in Grid.SIDES:
		LapSpy_gem_leaves.lap("gem_leaves:241")
		var way := WayRecords.side_row(catalogue, id, direction)
		LapSpy_gem_leaves.lap("gem_leaves:242")
		if way.get("kind") != "portal" or not WayRecords.shuts(way) or TypedRead.dict(way, "leaf").get("kind") != "none":
			LapSpy_gem_leaves.lap("gem_leaves:243")
			continue
		LapSpy_gem_leaves.lap("gem_leaves:244")
		var model := HouseKitCrown.gate_model(TypedRead.text(way, "key"))
		LapSpy_gem_leaves.lap("gem_leaves:245")
		if model.has("outer_pair") and model.get("lift_frame") == row["space"]:
			LapSpy_gem_leaves.lap("gem_leaves:246")
			return {"direction":direction, "outer_pair":model["outer_pair"]}
	LapSpy_gem_leaves.lap("gem_leaves:247")
	return {}

static func hang_pair(view: MapRoomView, model: Node3D, direction: String, halves: Array[MeshInstance3D]) -> void:
	LapSpy_gem_leaves.lap("gem_leaves:250")
	var holder := Node3D.new()
	LapSpy_gem_leaves.lap("gem_leaves:251")
	holder.name = Door.GEM_GATE + direction
	LapSpy_gem_leaves.lap("gem_leaves:252")
	holder.transform = model.transform
	LapSpy_gem_leaves.lap("gem_leaves:253")
	var normal := holder.basis.inverse() * RectIndex.side_normal(Grid.SIDES.find(direction))
	LapSpy_gem_leaves.lap("gem_leaves:254")
	var centres: Array[Vector3] = []
	LapSpy_gem_leaves.lap("gem_leaves:255")
	for half: MeshInstance3D in halves:
		LapSpy_gem_leaves.lap("gem_leaves:256")
		centres.append(half.transform * half.get_aabb().get_center())
	LapSpy_gem_leaves.lap("gem_leaves:257")
	var middle := (centres[0] + centres[1]) * 0.5
	LapSpy_gem_leaves.lap("gem_leaves:258")
	view.add_child(holder)
	LapSpy_gem_leaves.lap("gem_leaves:259")
	for i: int in halves.size():
		LapSpy_gem_leaves.lap("gem_leaves:260")
		var leaf := halves[i]
		LapSpy_gem_leaves.lap("gem_leaves:261")
		var shut := leaf.transform
		LapSpy_gem_leaves.lap("gem_leaves:262")
		var offset := centres[i] - middle
		LapSpy_gem_leaves.lap("gem_leaves:263")
		var pin := centres[i] + offset
		LapSpy_gem_leaves.lap("gem_leaves:264")
		var axis := Vector3.UP if (-offset).cross(normal).y > 0 else Vector3.DOWN
		LapSpy_gem_leaves.lap("gem_leaves:265")
		model.remove_child(leaf)
		LapSpy_gem_leaves.lap("gem_leaves:266")
		leaf.name = WayLid.LEAF_NAMES[i]
		LapSpy_gem_leaves.lap("gem_leaves:267")
		holder.add_child(leaf)
		LapSpy_gem_leaves.lap("gem_leaves:268")
		WayLid.hang_leaf(view, leaf, Transform3D(Basis.IDENTITY, middle), axis, offset * 2.0, Vector3.ONE,
				Transform3D(shut.basis, shut.origin - pin), WayLid.DOOR_SWING)
		LapSpy_gem_leaves.lap("gem_leaves:270")
		Door.of(leaf).fixed = true
