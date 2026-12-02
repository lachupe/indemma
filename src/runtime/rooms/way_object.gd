class_name WayObject
extends Node3D

# The game's ONE drawer of a way's leaf, cover and frame in a side's window (FIX.794 step 2), from its row of the "sides" section of
# data/world/ways.json.gz (WaySides, written by bake/steps/bake_ways.gd; read through WayRecords.sides()). One WayObject per face: it hangs
# under that face's room view, whose own frame the row's window is in ([east, north] from the room's middle, on its floor).
#
# The user (2026-12-02): "The cover of the secret should go away as soon as its discovered." What fills the window (filling()):
#   open (from either face)                   nothing: no mesh and no collider in the window, from either face
#   this face secret, the way found by neither the cover: the face's own wall wear (or, with no wall, the door's concealing leaf)
#   closed (found, or no secret)              the leaf: its file, else built from its kind and material
# The state is the game's, never the row's: the door's open or shut as DoorState holds it, and "found" as DiscoveryPolicy holds it, for
# either face's room and direction. follow() listens to both, so opening or finding from either room changes the window at once,
# without the room built again (draw_state() swaps only this node's children). A row drawn by a model ("model:<space id>") gets no WayObject.
# Door names come from the map at run time (MMapper's exit data), never from the row: nothing here names a door.

## What fills the window (filling(), `shown`).
const COVER: String = "cover"
const LEAF: String = "leaf"
const NOTHING: String = "none"
## The children's names, for whoever looks for them.
const COVER_NODE: String = "WayCover"
const LEAF_NODE: String = "WayLeaf"
const FRAME_NODE: String = "WayFrame"
## The room view's child that holds its WayObjects (hang_all()).
const HOLDER: String = "Ways"
## How deep a leaf or cover is at least where the face stands in no wall (depth 0): a board, not a plane.
const THIN: float = 0.12
## A leaf's thickness inside the window's depth.
const LEAF_DEPTH: float = 0.12
## The drawer the row names for the ways WayObject draws.
const DRAWER: String = "way_object"
## Leaves one walks through when closed: drawn, with no collider.
const SOFT_LEAVES: Array[String] = ["cloth", "curtain", "growth", "thicket"]
## A leaf built from its material, where it has no file: the board's colour by the row's material word.
const MATERIAL_COLOURS: Dictionary = {"timber": Color(0.36, 0.24, 0.14), "stone": Color(0.45, 0.44, 0.42), "iron": Color(0.22, 0.22, 0.24),
		"cloth": Color(0.34, 0.27, 0.15), "rock": Color(0.40, 0.38, 0.35)}
const PLAIN_COLOUR: Color = Color(0.36, 0.24, 0.14)

## The row (WaySides), shared and read only.
var row: Dictionary = {}
## The face this object draws: "a" or "b".
var face: String = "a"
## What fills the window now: COVER, LEAF or NOTHING ("" before the first draw_state()).
var shown: String = ""
## How many times the window's filling was made again (for the tests: a find is one, not a room rebuild).
var made: int = 0

var _catalogue: MapCatalogue = null
var _doors: Node = null
var _discovery: DiscoveryPolicy = null

## The WayObject of face `f` of `row`, placed at its window; null where the row is drawn by a model, or has no such face.
static func make(row_in: Dictionary, f: String) -> WayObject:
	if str(row_in.get("drawer", "")) != DRAWER:
		return null
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	if not faces.has(f):
		return null
	var way := WayObject.new()
	way.row = row_in
	way.face = f
	way.name = "Way_%s_%s" % [str((faces[f] as Dictionary).get("room", "")), str((faces[f] as Dictionary).get("dir", ""))]
	way.transform = window_transform(faces[f])
	return way

## Hangs one WayObject per face `view`'s room has in the "sides" rows (WayRecords.sides_of()), under one holder (HOLDER), each at its
## window in the room's frame, following the finds at once (DiscoveryPolicy) and the doors once DoorState hands itself over
## (follow_doors()). Built once with the room; the state changes only what fills each window, never the room.
static func hang_all(view: Node3D, room_id: String, catalogue: MapCatalogue) -> void:
	if catalogue == null:
		return
	var holder: Node3D = null
	for pair: Array in WayRecords.sides_of(catalogue, room_id):
		var way: WayObject = make(WayRecords.sides(catalogue).get(str(pair[0]), {}), str(pair[1]))
		if way == null:
			continue
		if holder == null:
			holder = Node3D.new()
			holder.name = HOLDER
			view.add_child(holder)
		holder.add_child(way)
		way.follow(catalogue, null, catalogue.discovery)

## Hands `doors` (DoorState) to every WayObject `view` holds, so opening from either face's room changes its window at once.
static func follow_doors(view: Node3D, doors: Node) -> void:
	var holder: Node = view.get_node_or_null(HOLDER)
	if holder == null:
		return
	for way: Node in holder.get_children():
		if way is WayObject:
			(way as WayObject).follow((way as WayObject)._catalogue, doors, (way as WayObject)._discovery)

## The ways of a room view: its holder's WayObjects, [] where it has none.
static func of_view(view: Node3D) -> Array[WayObject]:
	var out: Array[WayObject] = []
	var holder: Node = view.get_node_or_null(HOLDER)
	if holder != null:
		for way: Node in holder.get_children():
			if way is WayObject:
				out.append(way as WayObject)
	return out

## The window's frame in its room's frame: origin at the window's middle on the wall's face line on the floor, +Z out of the room through
## the wall, +X across.
static func window_transform(face_row: Dictionary) -> Transform3D:
	var window: Dictionary = face_row.get("window", {})
	var at: Array = window.get("at", [0.0, 0.0])
	var side: int = Grid.SIDES.find(str(face_row.get("dir", "")))
	var out: Vector3 = RectIndex.side_normal(side) if side >= 0 else Vector3.BACK
	var across: Vector3 = Vector3.UP.cross(out)
	return Transform3D(Basis(across, Vector3.UP, out), Vector3(float(at[0]), 0.0, -float(at[1])))

## What fills face `f`'s window of `row`, given the way's state from either room: `open` (MUME says the door is open, or the way has no
## door) and `found` (either face's room has found it).
static func filling(row_in: Dictionary, f: String, open: bool, found: bool) -> String:
	if open:
		return NOTHING
	var face_row: Dictionary = (row_in.get("faces", {}) as Dictionary).get(f, {})
	if bool(face_row.get("secret", false)) and not found and face_row.get("cover") is Dictionary:
		return COVER
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	if str(leaf.get("kind", "none")) in ["none", ""] or not "closed" in (row_in.get("states", []) as Array):
		return NOTHING
	# One leaf per way: only the hinge face (leaf.hinge, "a" where the door names none) draws it; the other face's window stays empty
	# behind it.
	if f != hinge_of(row_in):
		return NOTHING
	return LEAF

## The face that draws the way's leaf: leaf.hinge, "a" where the row names none.
static func hinge_of(row_in: Dictionary) -> String:
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	var hinge: String = str(leaf.get("hinge", ""))
	return hinge if hinge in ["a", "b"] else "a"

## Draws the window as the state says; swaps the children only when what fills it changes.
func draw_state(open: bool, found: bool) -> void:
	var now: String = filling(row, face, open, found)
	if now == shown:
		return
	shown = now
	made += 1
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	match now:
		COVER:
			add_child(cover_node())
		LEAF:
			add_child(leaf_node())

## Follows the game's state of the way: DoorState's word on either face's door (its `changed`) and the profile's finds (DiscoveryPolicy's
## `secrets_changed`), and draws it as it stands now.
func follow(catalogue: MapCatalogue, doors: Node, discovery: DiscoveryPolicy) -> void:
	_catalogue = catalogue
	_doors = doors
	_discovery = discovery
	if _doors != null and _doors.has_signal(&"changed") and not _doors.is_connected(&"changed", refresh):
		_doors.connect(&"changed", refresh)
	if _discovery != null and not _discovery.secrets_changed.is_connected(_on_secrets):
		_discovery.secrets_changed.connect(_on_secrets)
	refresh()

func _on_secrets(_id: String, _direction: String) -> void:
	refresh()

## Draws the way as the followed state holds it now.
func refresh() -> void:
	draw_state(is_open(), is_found())

## Whether MUME says the door is open from either face's room (DoorState keys rooms by DoorState.key_of(), door.state_key), or the way
## has no door to shut. `doors` is DoorState (a Node here, as rooms/ may not reach up into features/): its key_of() and is_open().
func is_open() -> bool:
	if not "closed" in (row.get("states", []) as Array):
		return true
	if _doors == null or not _doors.has_method(&"is_open") or not _doors.has_method(&"key_of"):
		return false
	for f: String in faces():
		var face_row: Dictionary = row["faces"][f]
		var key: String = str(_doors.call(&"key_of", _catalogue, str(face_row.get("room", ""))))
		if bool(_doors.call(&"is_open", key, str(face_row.get("dir", "")))):
			return true
	return false

## Whether either face's room has found the way (DiscoveryPolicy.secret_found(), the profile's knowledge).
func is_found() -> bool:
	if _discovery == null:
		return false
	for f: String in faces():
		var face_row: Dictionary = row["faces"][f]
		if _discovery.secret_found(str(face_row.get("room", "")), str(face_row.get("dir", ""))):
			return true
	return false

func faces() -> Array:
	return (row.get("faces", {}) as Dictionary).keys()

## The window's size on this face: [width, height, depth], depth at least THIN.
func window_size() -> Vector3:
	var window: Dictionary = (row["faces"][face] as Dictionary).get("window", {})
	return Vector3(float(window.get("width", 1.4)), float(window.get("height", 2.4)), maxf(float(window.get("depth", 0.0)), THIN))

## The cover: the face's wall wear across the window, through its depth, solid. The family's wall piece where its pack is installed,
## else a plain block (a secret never shows for want of a pack).
func cover_node() -> Node3D:
	var size: Vector3 = window_size()
	var cover: Dictionary = row["faces"][face]["cover"]
	var node := Node3D.new()
	node.name = COVER_NODE
	node.set_meta("cover", cover)
	var mesh: Mesh = null
	if str(cover["of"]) == "wall":
		var family: String = str(cover.get("family", ""))
		if family.is_empty():
			family = CaveRule.DEFAULT_FAMILY
		if CaveRule.available(family):
			mesh = CaveKit.mesh("wall", family, str(cover.get("kit", "")))
	var piece := MeshInstance3D.new()
	piece.name = "CoverPiece"
	if mesh != null:
		var box: AABB = mesh.get_aabb()
		piece.mesh = mesh
		# A kit's wall faces into the room that built it (-Z): its back on the face line, its body through the wall's depth, stretched to
		# the window.
		var stretch := Vector3(size.x / maxf(box.size.x, 0.01), size.y / maxf(box.size.y, 0.01), size.z / maxf(box.size.z, 0.01))
		piece.transform = Transform3D(Basis.from_scale(stretch), Vector3(0.0, 0.0, size.z * 0.5)) \
				* Transform3D(Basis(), -box.get_center() + Vector3(0.0, box.size.y * 0.5, 0.0))
	else:
		piece.mesh = block(size, MATERIAL_COLOURS.get(str(cover.get("family", "")), Color(0.42, 0.41, 0.39)))
		piece.position = Vector3(0.0, size.y * 0.5, size.z * 0.5)
	node.add_child(piece)
	node.add_child(collider(size, Vector3(0.0, size.y * 0.5, size.z * 0.5)))
	return node

## The leaf, shut in the window, as large as the row's leaf.size: its file where the row names one (assets/<file>.glb), else built from its kind and material. Hung on its
## pivot post (seen from face a; mirrored from face b), in the middle of the window's depth. Solid unless it is a hanging or growth.
func leaf_node() -> Node3D:
	var size: Vector3 = window_size()
	var leaf: Dictionary = row["leaf"]
	var kind: String = str(leaf.get("kind", ""))
	var node := Node3D.new()
	node.name = LEAF_NODE
	node.set_meta("leaf", kind)
	var pivot: String = str(leaf.get("pivot", "left"))
	node.set_meta("pivot", pivot if face == "a" else ("right" if pivot == "left" else "left"))
	node.set_meta("hinge", hinge_of(row))
	var colour: Color = MATERIAL_COLOURS.get(str(leaf.get("material", "")), PLAIN_COLOUR)
	# The leaf's size is the row's (leaf.size, which the bake decided with the folk's door, data/folk_sizes.json), never a constant
	# here; the window's where a row has none.
	var said: Array = leaf.get("size", []) if leaf.get("size") is Array else []
	var board := Vector3(float(said[0]), float(said[1]), LEAF_DEPTH) if said.size() == 2 else Vector3(size.x, size.y, LEAF_DEPTH)
	var middle := Vector3(0.0, board.y * 0.5, size.z * 0.5)
	var file: String = str(leaf.get("file", ""))
	var mesh: Mesh = CaveKit.loaded("way_leaf/" + file, "res://assets/%s.glb" % file) if not file.is_empty() else null
	if mesh != null:
		var box: AABB = mesh.get_aabb()
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = mesh
		var stretch := Vector3(board.x / maxf(box.size.x, 0.01), board.y / maxf(box.size.y, 0.01), 1.0)
		piece.transform = Transform3D(Basis.from_scale(stretch), middle) * Transform3D(Basis(), -box.get_center())
		node.add_child(piece)
	elif kind == "pair":
		for half: float in [-0.25, 0.25]:
			var part := MeshInstance3D.new()
			part.name = "LeafHalf"
			part.mesh = block(Vector3(board.x * 0.5 - 0.02, board.y, board.z), colour)
			part.position = middle + Vector3(board.x * half, 0.0, 0.0)
			node.add_child(part)
	elif kind in ["cloth", "curtain"]:
		var sheet := MeshInstance3D.new()
		sheet.name = "LeafPiece"
		sheet.mesh = RoomDoors.hanging_sheet(board.x, board.y, "folded")
		sheet.position = middle
		node.add_child(sheet)
	else:
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = block(board, colour)
		piece.position = middle
		node.add_child(piece)
	if not kind in SOFT_LEAVES:
		node.add_child(collider(board, middle))
	return node

## A plain block `size`, centred on itself, of one colour.
static func block(size: Vector3, colour: Color) -> Mesh:
	var box := BoxMesh.new()
	box.size = size
	box.material = Palette.shade(null, colour, 1.0, 0.0, Palette.DETAIL_NONE)
	return box

## A static body with one box `size` at `at`.
static func collider(size: Vector3, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = "Collider"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	return body
