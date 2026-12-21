class_name WayObject
extends Node3D

# The game's ONE drawer of a way's leaf, cover and frame in a side's window (FIX.794 step 2), from its row of the "sides" section of
# data/world/ways.json.gz (WaySides, written by bake/steps/bake_ways.gd; read through WayRecords.sides()). One WayObject per face: it hangs
# under that face's room view, whose own frame the row's window is in ([east, north] from the room's middle, on its floor).
#
# The state is the game's, never the row's: the door's open or shut as DoorState holds it, and "found" as DiscoveryPolicy holds it, for
# either face's room and direction. follow() listens to both, so opening or finding from either room changes the window at once,
# without the room built again (draw_state() swaps only this node's children). A row drawn by a model ("model:<space id>") gets no WayObject.
# A one-face row (a bent exit's own record, FIX.833) is drawn by its one face. A way the bake left under another room's closed face
# (SidePieces.over_wall, Fable's calls A and D) is its marker alone (MARKER): the wall stands, the window holds nothing.
# Door names come from the map at run time (MMapper's exit data), never from the row: nothing here names a door.
# FIX.907 (Fable, 2026-12-04; fact face.wall): what stands on each face (`wall`), the window's depth and the face the leaf hangs on
# (leaf.hinge, its seat) are the side stage's (bake/side_pieces/side_pieces.py face_walls(), stamped by bake/ways/way_records.py set_walls()); this drawer
# reads them and decides none. A row that lacks them is an unfinished bake: refused loudly (refusal()), never drawn on a default.

## What fills the window (filling(), `shown`).
const COVER: String = "cover"
const LEAF: String = "leaf"
const NOTHING: String = "none"
## FIX.833 (Fable's calls A, D): a way whose side another room's closed face stands on (SidePieces.over_wall): the wall stands whole, the
## window holds nothing, and the way is shown by its marker alone (marker()), the arrow naming the room it leads to (the face's `far`).
const MARKER: String = "marker"
const MARKER_NODE: String = "WayMarker"
## How much of a segment a kit's wall piece must span to be a cover (cover_node()).
const COVER_WHOLE: float = 0.75
## The children's names, for whoever looks for them.
const COVER_NODE: String = "WayCover"
const LEAF_NODE: String = "WayLeaf"
const FRAME_NODE: String = "WayFrame"
## The room view's child that holds its WayObjects (hang_all()).
const HOLDER: String = "Ways"
## A leaf's own thickness where it names no model (leaf.model.size), and a cover's where its face stands in no wall (depth 0): a board.
const LEAF_DEPTH: float = 0.12
## The drawer the row names for the ways WayObject draws.
const DRAWER: String = "way_object"
## The leaves drawn as a gate (gate_mesh(), the gate set's models): the door record's own words for one.
const GATE_LEAVES: Array[String] = ["field_gate", "timber_gate", "palisade_gate"]
## Leaves one walks through when closed: drawn, with no collider.
const SOFT_LEAVES: Array[String] = ["cloth", "curtain", "growth", "thicket"]
const TIMBER: Color = Color(0.36, 0.24, 0.14)

## The row (WaySides), shared and read only.
var row: Dictionary = {}
## The face this object draws: "a" or "b".
var face: String = "a"
## What fills the window now: COVER, LEAF or NOTHING ("" before the first draw_state()).
var shown: String = ""
## How many times the window's filling was made again (for the tests: a find is one, not a room rebuild).
var made: int = 0
## The door's name over the window (labelled()), kept through every draw_state(); null for none.
var label: Label3D = null
## Drawn open whatever DoorState says (hold_open(): a capture's "#doors open"); false in play.
var held_open: bool = false
## FIX.833: the key of the closed side this way's window lies under (SidePieces.over_wall), "" for none: drawn as its marker alone.
var over_wall: String = ""

var _catalogue: MapCatalogue = null
var _doors: Node = null
var _watched: PackedStringArray = []
var _discovery: DiscoveryPolicy = null

## The group every WayObject in the tree is in, for use_doors().
const GROUP: StringName = &"way_objects"
## The group the game's door state (DoorState) is in while it stands in the tree (use_doors(), doors_in()): every WayObject follows it
## from the moment either joins, in any order; a state that left the tree is in no tree's group.
const DOORS_GROUP: StringName = &"way_doors"

## DoorState joins the tree: every WayObject standing follows it now; those built later take it when they join (_enter_tree()).
static func use_doors(doors: Node) -> void:
	doors.add_to_group(DOORS_GROUP)
	if not doors.is_inside_tree():
		return
	for node: Node in doors.get_tree().get_nodes_in_group(GROUP):
		var way: WayObject = node as WayObject
		if way != null:
			way.follow_doors(doors)

## The door state standing in `tree`, null for none.
static func doors_in(tree: SceneTree) -> Node:
	return tree.get_first_node_in_group(DOORS_GROUP)

## Follows `doors` with what it already follows (its catalogue and discovery), where it follows another state or none.
func follow_doors(doors: Node) -> void:
	if _doors != doors:
		follow(_catalogue, doors, _discovery)

func _enter_tree() -> void:
	add_to_group(GROUP)
	var doors: Node = doors_in(get_tree())
	if _catalogue != null and doors != null:
		follow_doors(doors)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		unwatch()

func unwatch() -> void:
	if _doors != null and is_instance_valid(_doors) and not _watched.is_empty():
		_doors.call(&"unwatch", self, _watched)
	_watched = PackedStringArray()

func door_keys() -> PackedStringArray:
	var keys := PackedStringArray()
	if _doors == null or not _doors.has_method(&"key_of"):
		return keys
	for f: String in faces():
		var key: String = str(_doors.call(&"key_of", _catalogue, str((row["faces"][f] as Dictionary).get("room", ""))))
		if not key.is_empty() and not key in keys:
			keys.append(key)
	return keys

const KIT_DOORS: String = "kit:"

static func model_space(row_in: Dictionary) -> String:
	var drawer: String = str(row_in.get("drawer", ""))
	if drawer.begins_with("model:gem:"):
		return drawer.trim_prefix("model:gem:")
	if drawer.begins_with("model:"):
		return drawer.trim_prefix("model:")
	return ""

static func draws_face(row_in: Dictionary, f: String) -> bool:
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	if not faces.has(f) or bool((faces[f] as Dictionary).get("falls", false)):
		return false
	if str(row_in.get("drawer", "")) == DRAWER:
		return true
	var space: String = model_space(row_in)
	if space.is_empty():
		return false
	if frames_of(row_in).size() > 1:
		return TypedRead.text(TypedRead.dict(faces, f), "frame") == space
	return WayRecords.shuts(row_in) and not space.begins_with(KIT_DOORS) and f != model_face(row_in)

static func frames_of(row_in: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var faces := TypedRead.dict(row_in, "faces")
	for f: String in faces:
		var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
		if not frame in out:
			out.append(frame)
	return out

static func model_face(row_in: Dictionary) -> String:
	var space := model_space(row_in)
	if space.is_empty():
		return ""
	var faces := TypedRead.dict(row_in, "faces")
	var crosses := frames_of(row_in).size() > 1
	var hinge := hinge_of(row_in)
	var found := ""
	for f: String in faces:
		var side := TypedRead.dict(faces, f)
		var stands := TypedRead.text(side, "frame") != space if crosses else TypedRead.text(side, "wall").begins_with("model:")
		if stands and (found.is_empty() or f == hinge):
			found = f
	return found

static func behind_model(row_in: Dictionary, f: String) -> bool:
	var stood := model_face(row_in)
	return not stood.is_empty() and stood != f and frames_of(row_in).size() == 1

static func make(row_in: Dictionary, f: String, tall: float = 1.0) -> WayObject:
	if not draws_face(row_in, f):
		return null
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	var why: String = refusal(row_in, f)
	if not why.is_empty():
		push_error("WayObject: way row %s %s: an unfinished bake (FIX.907, fact face.wall: bake/ways/way_records.py set_walls() never stamped it); nothing drawn"
				% [str(row_in.get("key", "")), why])
		return null
	var way := WayObject.new()
	way.row = portal_gate(row_in, f)
	way.face = f
	way.name = "Way_%s_%s" % [str((faces[f] as Dictionary).get("room", "")), str((faces[f] as Dictionary).get("dir", ""))]
	way.transform = window_transform(faces[f], tall)
	return way

static func portal_gate(source: Dictionary, f: String) -> Dictionary:
	if source.get("kind") != "portal" or source.get("drawer") != DRAWER or not WayRecords.shuts(source) or TypedRead.dict(source, "leaf").get("kind") != "none":
		return source
	var model := HouseKitCrown.gate_model(TypedRead.text(source, "key"))
	var frame := TypedRead.text(model, "lift_frame")
	if frame.is_empty() or TypedRead.dict(TypedRead.dict(source, "faces"), f).get("frame") != frame:
		return source
	var local := source.duplicate(true)
	local["leaf"].merge({"kind":"portcullis", "material":"iron", "model":model, "opening":source["opening"]}, true)
	return local

static func refusal(row_in: Dictionary, f: String = "") -> String:
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	var own: bool = str(row_in.get("drawer", "")) == DRAWER
	for key: String in faces:
		if not own and not f.is_empty() and key != f:
			continue
		if not own and f.is_empty() and not draws_face(row_in, key):
			continue
		var face_row: Dictionary = faces[key] if faces[key] is Dictionary else {}
		if str(face_row.get("wall", "")).is_empty():
			return "face %s has no wall" % key
		var window: Dictionary = face_row.get("window", {}) if face_row.get("window") is Dictionary else {}
		if not window.has("depth"):
			return "face %s's window has no depth" % key
	if not own:
		return ""
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	if not str(leaf.get("kind", "none")) in ["none", ""] and not faces.has(hinge_of(row_in)):
		return "its leaf has no seat (leaf.hinge %s)" % [leaf.get("hinge")]
	return ""

static func hang_all(view: Node3D, room_id: String, catalogue: MapCatalogue, overlay: MapOverlay = null) -> void:
	if catalogue == null:
		return
	var holder: Node3D = null
	var walls: Dictionary = over_walls(catalogue, overlay)
	for pair: Array in WayRecords.sides_of(catalogue, room_id):
		var way: WayObject = make(WayRecords.sides(catalogue).get(str(pair[0]), {}), str(pair[1]), MapLayout.room_scale(catalogue.layout, room_id) if catalogue.layout != null else 1.0)
		if way == null:
			continue
		way.over_wall = str(walls.get(str(pair[0]), ""))
		if holder == null:
			holder = Node3D.new()
			holder.name = HOLDER
			view.add_child(holder)
		holder.add_child(way)
		if not way.seat_mouth(catalogue, room_id):
			way.stand_on(Placement.view_ground(view))
		way.frame_node(Placement.view_ground(view))
		if view is MapRoomView:
			way.labelled(view as MapRoomView)
		way.follow(catalogue, doors_in(way.get_tree()) if way.is_inside_tree() else null, DiscoveryPolicy.of(catalogue))
	if holder != null and view is MapRoomView:
		for side: int in range(Grid.SIDES.size()):
			InsideOnly.tag_leaves(view as MapRoomView, side)

## FIX.833: the bake's ways under another room's wall (SidePieces.over_wall), {} with no baked pieces.
static func over_walls(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	if overlay == null:
		return {}
	var ways: BakedEdges = BakedEdges.of(catalogue)
	var pieces: SidePieces = SidePieces.of(ways) if ways != null and ways.loaded() else null
	return pieces.over_wall if pieces != null else {}

## The middle of the way room `view` has on side `side`, in the view's frame: its WayObject's window (window.at on the floor), what the
## walker and the window read of a side's door once the room stands (ARCH.15); for a side the window freed (RoomSides.free_side()), what it
## kept. Vector3.INF where the room has no way drawn there.
static func middle_of(view: MapRoomView, side: int) -> Vector3:
	if view.freed_sides.has(side):
		return view.freed_sides[side]["door"]
	for way: WayObject in of_view(view):
		if way.direction() == Grid.SIDES[side]:
			return (way.get_parent() as Node3D).transform * way.position
	return Vector3.INF

## Every mesh the WayObjects of `view` in `direction` draw now (a leaf, a cover): what a click on a door hits (CommandRunner.door_at()).
static func meshes_at(view: Node3D, direction: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for way: WayObject in of_view(view):
		if way.direction() == direction:
			for node: Node in way.find_children("*", "MeshInstance3D", true, false):
				out.append(node as MeshInstance3D)
	return out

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
static func window_transform(face_row: Dictionary, tall: float = 1.0) -> Transform3D:
	var window: Dictionary = face_row.get("window", {})
	var at: Array = window.get("at", [0.0, 0.0])
	var side: int = Grid.SIDES.find(str(face_row.get("dir", "")))
	var out: Vector3 = RectIndex.side_normal(side) if side >= 0 else Vector3.BACK
	var across: Vector3 = Vector3.UP.cross(out)
	return Transform3D(Basis(across, Vector3.UP * tall, out), Vector3(float(at[0]), 0.0, -float(at[1])))

func stand_on(ground: Callable) -> void:
	var height: float = float(ground.call(position)) if ground.is_valid() else NAN
	position = Vector3(position.x, height if is_finite(height) else 0.0, position.z)

func seat_mouth(catalogue: MapCatalogue, room_id: String) -> bool:
	_catalogue = catalogue
	var face_row: Dictionary = row["faces"][face]
	var mouth: Dictionary = mouth_of(catalogue, face_row)
	var dims: Vector2 = catalogue.layout.dims_of(room_id) if catalogue != null and catalogue.layout != null and catalogue.rooms.has(room_id) else Vector2.ONE
	return seat_mouth_of(mouth, dims)

func seat_mouth_of(mouth: Dictionary, dims: Vector2 = Vector2.ONE) -> bool:
	if mouth.is_empty():
		return false
	var face_row: Dictionary = row["faces"][face]
	var side: int = Grid.SIDES.find(str(face_row.get("dir", "")))
	if side < 0:
		return false
	var seat: Vector2 = mouth["seat"] as Vector2
	var out: Vector3 = RectIndex.side_normal(side) * (seat.x + CaveMouth.SEAT_FRONT)
	var along: Vector3 = Vector3(seat.y, 0.0, 0.0) if side == 1 or side == 3 else Vector3(0.0, 0.0, -seat.y)
	var shift: Vector3 = out + along
	position = Vector3(position.x + shift.x / maxf(dims.x, 0.01), -float(mouth.get("sink", 0.0)), position.z + shift.z / maxf(dims.y, 0.01))
	return true

static func mouth_of_seats(seats: Variant, face_row: Dictionary) -> Dictionary:
	if not seats is Dictionary:
		return {}
	var key: String = "%s:%s" % [str(face_row.get("room", "")), str(face_row.get("dir", ""))]
	var drawn_row: Variant = ((seats as Dictionary).get(CaveMouth.DRAWN, {}) as Dictionary).get(key)
	if not drawn_row is Dictionary or str((drawn_row as Dictionary).get("drawn", "")) != "pocket":
		return {}
	var frame_row: Variant = ((seats as Dictionary).get("frames", {}) as Dictionary).get(key)
	if not frame_row is Dictionary:
		return {}
	var opening: Dictionary = MouthFrame.opening_of(frame_row as Dictionary)
	if opening.is_empty():
		return {}
	var seat_row: Variant = ((seats as Dictionary).get("seats", {}) as Dictionary).get(key)
	opening["seat"] = Vector2(float((seat_row as Array)[0]), float((seat_row as Array)[1])) if seat_row is Array and (seat_row as Array).size() >= 2 else Vector2.ZERO
	return opening

static func mouth_of(catalogue: MapCatalogue, face_row: Dictionary) -> Dictionary:
	if catalogue == null:
		return {}
	return mouth_of_seats(KeptClear.mouth_seats(catalogue), face_row)

static func course_height(face_row: Dictionary) -> float:
	if not str(face_row.get("wall", "")).begins_with("course:"):
		return NAN
	var flanks: Variant = face_row.get("flanks")
	if not flanks is Array:
		return NAN
	var low: float = INF
	for value: Variant in flanks as Array:
		var h: float = float(value)
		if h > 0.0:
			low = minf(low, h)
	return low if low < INF else NAN

static func opening_of_seats(row_in: Dictionary, f: String, seats: Variant) -> Dictionary:
	var face_row: Dictionary = (row_in.get("faces", {}) as Dictionary).get(f, {})
	var mouth: Dictionary = mouth_of_seats(seats, face_row)
	if not mouth.is_empty():
		return mouth
	var window: Dictionary = face_row.get("window", {}) if face_row.get("window") is Dictionary else {}
	var leaf: Dictionary = seated_leaf(row_in, f)
	var said: Array = leaf.get("size", []) if leaf.get("size") is Array else []
	var width: float = float(said[0]) if said.size() == 2 else float(window.get("width", 1.4))
	var height: float = float(said[1]) if said.size() == 2 else float(window.get("height", 2.4))
	var course_h: float = course_height(face_row)
	if not is_nan(course_h):
		height = minf(height, course_h)
	return {"width": width, "height": height, "depth": float(window.get("depth", 0.0)), "sink": 0.0}

static func opening_of(row_in: Dictionary, f: String, catalogue: MapCatalogue = null) -> Dictionary:
	return opening_of_seats(row_in, f, KeptClear.mouth_seats(catalogue) if catalogue != null else null)

static func filling(row_in: Dictionary, f: String, open: bool, found: bool) -> String:
	if not open and not found and covered(row_in, f):
		return COVER
	return LEAF if hangs_leaf(row_in, f) else NOTHING

static func covered(row_in: Dictionary, f: String) -> bool:
	var face_row: Dictionary = (row_in.get("faces", {}) as Dictionary).get(f, {})
	return bool(face_row.get("secret", false)) and face_row.get("cover") is Dictionary

static func hangs_leaf(row_in: Dictionary, f: String) -> bool:
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	return not str(leaf.get("kind", "none")) in ["none", ""] and WayRecords.shuts(row_in) and seats(row_in).has(f)

static func seats(row_in: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var faces: Dictionary = row_in.get("faces", {}) if row_in.get("faces") is Dictionary else {}
	if str(row_in.get("drawer", "")) != DRAWER:
		var seated: Array[String] = []
		for f: String in faces:
			var frame := TypedRead.text(TypedRead.dict(faces, f), "frame")
			if draws_face(row_in, f) and not frame in seated:
				seated.append(frame)
				out.append(f)
		return out
	var hinge: String = hinge_of(row_in)
	if not faces.has(hinge):
		return out
	var drawn_in: String = str((faces[hinge] as Dictionary).get("frame", ""))
	for f: String in faces:
		if f == hinge or str((faces[f] as Dictionary).get("frame", "")) != drawn_in:
			out.append(f)
	return out

## The face that draws the way's leaf: leaf.hinge, the seat the side stage chose (fact face.wall); "" where the row names none (refusal()).
static func hinge_of(row_in: Dictionary) -> String:
	var leaf: Dictionary = row_in.get("leaf", {}) if row_in.get("leaf") is Dictionary else {}
	var frame := TypedRead.text(TypedRead.dict(leaf, "model"), "lift_frame")
	if not frame.is_empty() and not leaf.has("hinge"):
		var faces := TypedRead.dict(row_in, "faces")
		for side: String in faces:
			if TypedRead.dict(faces, side).get("frame") == frame:
				return side
	return str(leaf.get("hinge", ""))

static func seated_leaf(row_in: Dictionary, f: String = "") -> Dictionary:
	var leaf: Dictionary = (row_in.get("leaf", {}) as Dictionary).duplicate() if row_in.get("leaf") is Dictionary else {}
	var per_face: Dictionary = leaf.get("per_face", {}) if leaf.get("per_face") is Dictionary else {}
	var seat: Variant = per_face.get(f if per_face.has(f) else hinge_of(row_in))
	if seat is Dictionary:
		leaf.merge(seat as Dictionary, true)
	leaf.erase("per_face")
	return leaf

## The leaf's own thickness: its model's (leaf.model.size, the seat's) where it names one, else a board's (LEAF_DEPTH).
func leaf_thickness() -> float:
	return thickness_of(row, face)

static func thickness_of(row_in: Dictionary, f: String) -> float:
	var model: Variant = seated_leaf(row_in, f).get("model")
	var size: Array = (model as Dictionary).get("size", []) if model is Dictionary and (model as Dictionary).get("size") is Array else []
	return float(size[2]) if size.size() == 3 and float(size[2]) > 0.0 else LEAF_DEPTH

## Draws the window as the state says; swaps the children only when what fills it changes.
func draw_state(open: bool, found: bool) -> void:
	var now: String = MARKER if not over_wall.is_empty() else filling(row, face, open, found)
	if now == shown:
		if now == LEAF:
			swing(open, true)
		return
	shown = now
	made += 1
	for child: Node in get_children():
		if child == label or child.name == FRAME_NODE:
			continue
		remove_child(child)
		child.queue_free()
	if label != null:
		label.visible = now != COVER
	match now:
		COVER:
			fade_with_side(cover_node())
		LEAF:
			fade_with_side(leaf_node())
			swing(open, false)
		MARKER:
			marker()

func swing(open: bool, animate: bool) -> void:
	var node: Node3D = get_node_or_null(LEAF_NODE) as Node3D
	if node == null:
		return
	var view: MapRoomView = room_view()
	var leaves: Array[MeshInstance3D] = hung_leaves(node)
	var body: StaticBody3D = node.get_node_or_null("Collider") as StaticBody3D
	if body != null:
		for shape: Node in body.get_children():
			(shape as CollisionShape3D).disabled = open
	if leaves.is_empty():
		node.visible = not open
		return
	WayLid.swing_leaves(view, leaves, open, animate and view != null and is_inside_tree())

static func hung_leaves(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child: Node in node.get_children():
		if child is MeshInstance3D and Door.of(child) != null:
			out.append(child as MeshInstance3D)
		out.append_array(hung_leaves(child))
	return out

## What fills the window (a leaf, a cover) and the frame fade with the side's wall they stand in, as the old drawers' leaves did standing
## in its wall group: every drawn piece under `node` follows the side (Chamber.fade_with_side()). Hung under the room view's HOLDER, not in
## the wall group, a cover or leaf in the line from the camera stood solid in front of the figure (camera_keep_out_smoke at The Redhorn
## Pass 15257's rockfall, 2026-12-05).
func fade_with_side(node: Node) -> void:
	var view: MapRoomView = room_view()
	var side: int = Grid.SIDES.find(direction())
	if view == null or node == null or side < 0:
		return
	for piece: Node in node.find_children("*", "GeometryInstance3D", true, false):
		view.fade_with_side(side, piece as GeometryInstance3D)

## The frame WayObject draws (the row's `frame`, FRAME_NODE), kept through every draw_state(): today a palisade gate's towers ("gate_towers", WaySides.frame_of()).
## The gate towers: as tall as this, their middles this far past the gate's posts on the side's line (the old FenceDoors.build_gate_towers()).
const FREE_FRAME: String = "posts"
const FREE_POST: float = 0.24

func free_frame(frame: Dictionary) -> void:
	var said: Array = frame.get("size", []) if frame.get("size") is Array else []
	var width: float = float(said[0]) if said.size() > 1 else window_size().x
	var height: float = float(said[1]) if said.size() > 1 else window_size().y
	var node := Node3D.new()
	node.name = FRAME_NODE
	add_child(node)
	var parts: Array[Transform3D] = []
	for x: float in [-(width + FREE_POST) * 0.5, (width + FREE_POST) * 0.5]:
		parts.append(Transform3D(Basis.from_scale(Vector3(FREE_POST, height + FREE_POST, FREE_POST)), Vector3(x, (height + FREE_POST) * 0.5, 0.0)))
	parts.append(Transform3D(Basis.from_scale(Vector3(width + FREE_POST * 3.0, FREE_POST, FREE_POST * 1.2)), Vector3(0.0, height + FREE_POST * 0.5, 0.0)))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := BoxMesh.new()
	for part: Transform3D in parts:
		GpuReadback.append(tool, bar, 0, part)
	tool.generate_normals()
	var posts := MeshInstance3D.new()
	posts.name = "FreeFrame"
	posts.mesh = GpuReadback.made(tool)
	var material: Material = Palette.shade(null, TIMBER.darkened(0.25), 1.0, 0.0, Palette.DETAIL_NONE)
	posts.material_override = material
	posts.set_meta("opaque_material", material)
	node.add_child(posts)
	fade_with_side(node)

class StoneGatehouse:
	var stone := SurfaceTool.new()
	var trim := SurfaceTool.new()
	var oak := SurfaceTool.new()
	var iron := SurfaceTool.new()

	func block(tool: SurfaceTool, at: Vector3, size: Vector3) -> void:
		HouseKitCrown._append_box(tool, size, Transform3D(Basis.IDENTITY, at))

	func arch(radius: float, spring: float) -> void:
		var centre := Vector3.UP * spring
		var deep := Vector3.BACK * 4.0
		for i: int in 13:
			var a := PI * i / 13.0
			var b := PI * (i + 1) / 13.0
			var left := centre + Vector3(cos(b), sin(b), 0) * radius - Vector3.BACK * 0.75
			var right := centre + Vector3(cos(a), sin(a), 0) * radius - Vector3.BACK * 0.75
			var top_left := Vector3(left.x, 4.6, left.z)
			var top_right := Vector3(right.x, 4.6, right.z)
			HouseKitCrown._emit_quad(stone, left, top_left, top_right, right, Vector3.FORWARD)
			HouseKitCrown._emit_quad(stone, left + deep, right + deep, top_right + deep, top_left + deep, Vector3.BACK)
			HouseKitCrown._emit_quad(stone, left, right, right + deep, left + deep, (right - left).cross(deep).normalized())
			var angle := (a + b) * 0.5
			var radial := Vector3(cos(angle), sin(angle), 0)
			var length := 0.7 if i == 6 else 0.5
			var width := 2.0 * (radius + length * 0.5) * tan((b - a) * 0.5)
			var depth := 4.48 if i == 6 else 4.3 + 0.06 * (i % 2)
			var at := centre + radial * (radius + length * 0.5) + Vector3.BACK * 1.25
			HouseKitCrown._append_box(trim, Vector3(length, width, depth), Transform3D(Basis(Vector3.BACK, angle), at))

	func tower(sign_x: float, radius: float) -> void:
		var x := sign_x * (radius + 1.55)
		block(stone, Vector3(x, 3.1, 1.25), Vector3(3.1, 6.4, 4.4))
		block(trim, Vector3(x, 0.3, 1.25), Vector3(3.46, 0.8, 4.8))
		block(trim, Vector3(x, 2.53, 1.25), Vector3(3.28, 0.26, 4.65))
		block(trim, Vector3(x, 6.52, 1.25), Vector3(3.66, 0.44, 4.96))
		block(stone, Vector3(x, 7.0, 1.25), Vector3(3.5, 0.52, 4.8))
		for s: float in [-1.0, 1.0]:
			for dx: float in [-1.37, 0.0, 1.37]:
				block(stone, Vector3(x + dx, 7.67, 1.25 + 2.02 * s), Vector3(0.76, 0.82, 0.76))
				block(trim, Vector3(x + dx, 6.04, 1.25 + 2.26 * s), Vector3(0.37, 0.52, 0.34))
			for z: float in [0.58, 1.92]:
				block(stone, Vector3(x + 1.37 * s, 7.67, z), Vector3(0.76, 0.82, 0.76))
			for dx: float in [-0.29, 0.29]:
				block(trim, Vector3(x + dx, 4.45, 1.25 + 2.25 * s), Vector3(0.4, 1.45, 0.25))
			for y: float in [3.65, 5.25]:
				block(trim, Vector3(x, y, 1.25 + 2.26 * s), Vector3(1.16, 0.19, 0.35))

	func build(opening: Vector2, radius: float) -> Node3D:
		var materials := {stone:"stone", trim:"stone", oak:"oak", iron:"iron"}
		for tool: SurfaceTool in materials:
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var half := opening.x * 0.5
		for sign_x: float in [-1.0, 1.0]:
			tower(sign_x, radius)
			var x := sign_x * (radius + half) * 0.5
			block(oak, Vector3(x, opening.y * 0.5, -0.49), Vector3(radius - half, opening.y, 0.2))
			for y: float in [0.28, 1.28, 2.28]:
				block(iron, Vector3(x, y, -0.49), Vector3(radius - half, 0.15, 0.26))
			block(iron, Vector3(sign_x * (half + 0.07), opening.y * 0.5, -0.49), Vector3(0.14, opening.y, 0.24))
		block(oak, Vector3(0, opening.y + 0.16, -0.49), Vector3(2 * radius, 0.32, 0.22))
		for i: int in range(-4, 5):
			var x := radius * i / 5.0
			var height := sqrt(radius * radius - x * x) - 0.27
			block(iron, Vector3(x, opening.y + 0.32 + height * 0.5, -0.49), Vector3(0.095, height, 0.095))
		arch(radius, opening.y)
		block(stone, Vector3(0, 5.2, 1.25), Vector3(2 * radius, 1.2, 4.0))
		block(trim, Vector3(0, 5.74, 1.25), Vector3(2 * radius, 0.22, 4.34))
		for dx: float in [-0.8, 0.8]:
			block(stone, Vector3(dx, 6.2, 1.25), Vector3(0.68, 0.7, 4.0))
		var node := Node3D.new()
		for tool: SurfaceTool in materials:
			var piece := MeshInstance3D.new()
			piece.mesh = GpuReadback.made(tool)
			piece.material_override = HouseKitCrown.material_for(str(materials[tool]), "8b877d" if tool == stone else "")
			piece.set_meta("opaque_material", piece.material_override)
			node.add_child(piece)
		return node

const GATE_TOWER: float = 6.5
const GATE_TOWER_OUT: float = 2.6

## The row's frame where WayObject draws it: a palisade gate's two timber watchtowers, one each side just past the gate's posts on the
## side's line, each stood on its own room's ground (`ground`, as stand_on()). Drawn once, by the hinge face only (both rooms would draw
## it twice), whatever the leaf shows. FIX.861.
func frame_node(ground: Callable) -> void:
	var frame: Dictionary = row.get("frame", {}) if row.get("frame") is Dictionary else {}
	if not seats(row).has(face):
		return
	if str(frame.get("kind", "")) == "kit_gate" and hangs_leaf(row, face) and not covered(row, face):
		var model := HouseKitCrown.gate_model(str(row.get("key", "")))
		var radius := TypedRead.num(model, "arch_radius")
		var opening := leaf_size()
		if radius > opening.x * 0.5 and opening.y + radius < 4.6:
			var gate := StoneGatehouse.new().build(opening, radius)
			gate.name = FRAME_NODE
			add_child(gate)
			fade_with_side(gate)
		return
	if str(frame.get("kind", "")) == FREE_FRAME:
		free_frame(frame)
		return
	if str(frame.get("kind", "")) != "gate_towers":
		return
	var piece: String = str(frame.get("piece", ""))
	var mesh: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
	if mesh == null:
		return
	var node := Node3D.new()
	node.name = FRAME_NODE
	add_child(node)
	var scale_by: float = NatureKit.scale_for(piece, GATE_TOWER)
	var half: float = window_size().x * 0.5
	for sign_value: float in [-1.0, 1.0]:
		var tower := MeshInstance3D.new()
		tower.name = "GateTower%d" % (1 if sign_value < 0.0 else 2)
		tower.mesh = mesh
		var x: float = sign_value * (half + GATE_TOWER_OUT)
		var at: Vector3 = transform * Vector3(x, 0.0, 0.0)
		var height: float = float(ground.call(at)) if ground.is_valid() else NAN
		tower.transform = Transform3D(Basis.from_scale(Vector3.ONE * scale_by), Vector3(x, (height - position.y) / transform.basis.y.length() if is_finite(height) else 0.0, 0.0))
		var view: MapRoomView = room_view()
		if view != null:
			tower.material_override = view.kit_material(mesh)
			# It fades with its side (Chamber.update_wall_visibility()), which needs the material it fades from (FIX.318).
			tower.set_meta("opaque_material", tower.material_override)
		node.add_child(tower)
	fade_with_side(node)

## FIX.833: the marker of a way the wall stands over (Fable's call A: "the exit is the marker"): RoomExits.way_marker(), the one drawer of an
## exit's marker, naming the room it leads to (the face's `far`) at the window's middle; no mesh and no collider in the window.
func marker() -> Node3D:
	var holder := Node3D.new()
	holder.name = MARKER_NODE
	add_child(holder)
	var view: MapRoomView = room_view()
	RoomExits.way_marker(view, _catalogue, str((row["faces"][face] as Dictionary).get("far", "")), Vector3.UP * (window_size().y * 0.5), holder)
	return holder

func follow(catalogue: MapCatalogue, doors: Node, discovery: DiscoveryPolicy) -> void:
	unwatch()
	_catalogue = catalogue
	_doors = doors
	_discovery = discovery
	if _doors != null and _doors.has_method(&"watch"):
		_watched = door_keys()
		_doors.call(&"watch", self, _watched)
	if _discovery != null and not _discovery.secrets_changed.is_connected(_on_secrets):
		_discovery.secrets_changed.connect(_on_secrets)
	refresh()

func _on_secrets(_id: String, _direction: String) -> void:
	refresh()

## Draws the way as the followed state holds it now.
func refresh() -> void:
	if label == null and _catalogue != null and is_found() and room_view() != null:
		labelled(room_view())
	draw_state(held_open or is_open(), is_found())

## Draws every way of `view` open (`open`) whatever the game says, or as the game says again: the capture console's "#doors open|shut".
static func hold_open(view: Node3D, open: bool) -> void:
	for way: WayObject in of_view(view):
		way.held_open = open
		way.refresh()

## Whether a way of `view` in `direction` is drawn open now (its window empty for an open door), for the window's digest.
static func open_at(view: Node3D, direction: String) -> bool:
	for way: WayObject in of_view(view):
		if way.direction() == direction and WayRecords.shuts(way.row) and (way.held_open or way.is_open()):
			return true
	return false

## Whether MUME says the door is open from either face's room (DoorState keys rooms by DoorState.key_of(), door.state_key), or the way
## has no door to shut. `doors` is DoorState (a Node here, as rooms/ may not reach up into features/): its key_of() and is_open().
func is_open() -> bool:
	if not WayRecords.shuts(row):
		return true
	if _doors == null or not _doors.has_method(&"is_open") or not _doors.has_method(&"key_of"):
		return false
	for f: String in faces():
		var face_row: Dictionary = row["faces"][f]
		var key: String = str(_doors.call(&"key_of", _catalogue, str(face_row.get("room", ""))))
		if bool(_doors.call(&"is_open", key, str(face_row.get("dir", "")))):
			return true
	return false

func is_found() -> bool:
	return _discovery != null and _discovery.row_known(row)

## The direction of this face's window out of its room.
func direction() -> String:
	return str((row["faces"][face] as Dictionary).get("dir", ""))

## The room view this way hangs under (hang_all(): the view's HOLDER), null for a WayObject standing alone (a fixture's).
func room_view() -> MapRoomView:
	var holder: Node = get_parent()
	return holder.get_parent() as MapRoomView if holder != null else null

func leaf_kind() -> String:
	var leaf: Dictionary = seated_leaf(row, face)
	var found_as: String = str(WayLid.FOUND_AS.get(str(leaf.get("found_leaf", "")), ""))
	if not found_as.is_empty() and secret_way() and is_found():
		return found_as
	return str(leaf.get("kind", ""))

func leaf_material() -> String:
	var leaf: Dictionary = seated_leaf(row, face)
	if leaf_kind() != str(leaf.get("kind", "")) and not str(leaf.get("found_material", "")).is_empty():
		return str(leaf["found_material"])
	return str(leaf.get("material", ""))

func secret_way() -> bool:
	for f: String in faces():
		if bool((row["faces"][f] as Dictionary).get("secret", false)):
			return true
	return false

func leaf_size() -> Vector2:
	var open: Dictionary = opening_of(row, face, _catalogue)
	return Vector2(float(open["width"]), float(open["height"]))

## The kit family the side's wall is built of where this face stands in a wall (the row's face `wall`, the side stage's: anything but
## "none"): the room's cave family on that side, else its masonry; "" for none or no kit family: what a slab, a bookcase or a hanging is cut
## from (WayLooks).
func wall_family(view: MapRoomView) -> String:
	if str((row["faces"][face] as Dictionary).get("wall", "")) == NOTHING:
		return ""
	var side: int = Grid.SIDES.find(direction())
	var family: String = view.cave_sides[side] if side >= 0 and side < view.cave_sides.size() else ""
	if family.is_empty() or not WallKits.available(family):
		family = view.masonry if WallKits.available(view.masonry) else ""
	return family

func labelled(view: MapRoomView) -> void:
	var side: int = Grid.SIDES.find(direction())
	if side < 0 or side >= view.door_entries.size():
		return
	var entry: Dictionary = view.door_entries[side]
	if entry.is_empty() and _catalogue != null and is_found():
		entry = KnownExits.entry_on(_catalogue, str((row["faces"][face] as Dictionary).get("room", "")), side)
	if entry.is_empty() or int(entry.get("shown_face", 0)) != 0:
		return
	var text: String = str(entry.get("label", ""))
	if text.is_empty():
		return
	var secret: bool = bool((row["faces"][face] as Dictionary).get("secret", false))
	label = RoomExits.marker_label(text, Vector3.UP * (window_size().y + 0.45), Color("aad6d5") if secret else Color("d0c9ae"), self)
	label.name = "WayLabel"

func faces() -> Array:
	return (row.get("faces", {}) as Dictionary).keys()

func window_size() -> Vector3:
	var face_row: Dictionary = row["faces"][face]
	var mouth: Dictionary = mouth_of(_catalogue, face_row)
	if not mouth.is_empty():
		return Vector3(float(mouth["width"]), float(mouth["height"]), float(mouth["depth"]))
	var window: Dictionary = face_row.get("window", {})
	return Vector3(float(window.get("width", 1.4)), float(window.get("height", 2.4)), float(window["depth"]))

func cover_node() -> Node3D:
	var size: Vector3 = window_size()
	var cover: Dictionary = row["faces"][face]["cover"]
	var node := Node3D.new()
	node.name = COVER_NODE
	node.set_meta("cover", cover)
	add_child(node)
	var view: MapRoomView = room_view()
	match str(cover.get("of", "")):
		"leaf":
			if view == null:
				return node
			var side: int = Grid.SIDES.find(direction())
			var leaf: Dictionary = seated_leaf(row, face)
			if WayLooks.cover(view, node, side, str(leaf.get("cover", ""))) or WayLooks.build(view, node, side, leaf, str(leaf.get("kind", "")),
					str(leaf.get("material", "")), leaf_size(), wall_family(view), true, _catalogue):
				node.add_child(collider(size, Vector3(0.0, size.y * 0.5, size.z * 0.5)))
		"kit":
			kit_cover(node, cover, size, view)
		"course":
			course_cover(node, cover, size, view)
	return node

func kit_cover(node: Node3D, cover: Dictionary, size: Vector3, view: MapRoomView) -> void:
	var family: String = str(cover.get("family", ""))
	if not WallKits.available(family):
		return
	var made: Array = cover_cut(row, face, cover, size)
	if made.is_empty():
		return
	var mesh: Mesh = made[0]
	var cut: Mesh = made[1]
	var span: Vector2 = made[2]
	var piece := MeshInstance3D.new()
	piece.name = "CoverPiece"
	piece.mesh = cut
	if view != null:
		var rng := RandomNumberGenerator.new()
		rng.seed = (str(row.get("key", "")) + ":face-cover").hash()
		piece.material_override = view.shaded_material(mesh, 1 + rng.randi() % 3)
	node.add_child(piece)
	node.add_child(collider(Vector3(size.x, size.y, span.y - span.x), Vector3(0.0, size.y * 0.5, (span.x + span.y) * 0.5)))

static func cover_cut(row_in: Dictionary, f: String, cover: Dictionary, size: Vector3) -> Array:
	var family: String = str(cover.get("family", ""))
	var mesh: Mesh = CaveKit.mesh("wall", family, str(cover.get("kit", "")))
	if mesh != null and mesh.get_aabb().size.x < COVER_WHOLE * CaveKit.SEGMENT:
		mesh = CaveKit.mesh("wall", family)
	if mesh == null:
		return []
	var span: Vector2 = cover_span(row_in, f, float((cover["reach"] as Array)[0]))
	var key: String = "cut:%s:%.3f:%.3f:%.3f:%.3f" % [mesh.resource_path if not mesh.resource_path.is_empty() else str(mesh.get_instance_id()), size.x, size.y,
			span.x, span.y]
	var cut: Mesh = ModelMeshes.keep(_made, key, cut_to_window.bind(mesh, Vector2(size.x, size.y), span))
	return [] if cut == null else [mesh, cut, span]

static func board_of(row_in: Dictionary, f: String, catalogue: MapCatalogue = null) -> Vector3:
	var open: Dictionary = opening_of(row_in, f, catalogue)
	return Vector3(float(open["width"]), float(open["height"]), thickness_of(row_in, f))

static func gate_leaf(kind: String, leaf: Dictionary, board: Vector3) -> Mesh:
	var gate: Mesh = leaf_model(leaf_piece(kind == "palisade_gate", str(leaf.get("named", ""))), board.x, board.y)
	return gate if gate != null else gate_mesh(board.x, board.y)

static func prepare(catalogue: MapCatalogue) -> Array[Callable]:
	var out: Array[Callable] = [func() -> void: woven_source(), func() -> void: web_material()]
	for row_in: Variant in WayRecords.sides(catalogue).values():
		if not row_in is Dictionary:
			continue
		var row_dict: Dictionary = row_in as Dictionary
		var faces_of: Dictionary = row_dict.get("faces", {}) if row_dict.get("faces") is Dictionary else {}
		for f: String in faces_of:
			if draws_face(row_dict, f) and refusal(row_dict, f).is_empty():
				out.append(prepare_face.bind(row_dict, f))
	return out

static func prepare_face(row_in: Dictionary, f: String) -> void:
	var face_row: Dictionary = row_in["faces"][f]
	var cover: Variant = face_row.get("cover")
	if cover is Dictionary and str((cover as Dictionary).get("of", "")) == "kit" and WallKits.available(str((cover as Dictionary).get("family", ""))):
		var window: Dictionary = face_row.get("window", {})
		cover_cut(row_in, f, cover, Vector3(float(window.get("width", 1.4)), float(window.get("height", 2.4)), float(window["depth"])))
	var leaf: Dictionary = seated_leaf(row_in, f)
	var kind: String = str(leaf.get("kind", ""))
	if not str(leaf.get("file", "")).is_empty():
		return
	var board: Vector3 = board_of(row_in, f)
	if kind in GATE_LEAVES:
		gate_leaf(kind, leaf, board)
	elif kind in ["cloth", "curtain"]:
		hanging_sheet(board.x, board.y, "folded")

static func cover_span(row_in: Dictionary, f: String, half: float) -> Vector2:
	var back: float = 0.0
	for seat: String in seats(row_in):
		if seat != f and hangs_leaf(row_in, seat) and not covered(row_in, seat):
			var depth: float = float(((row_in["faces"][seat] as Dictionary).get("window", {}) as Dictionary).get("depth", 0.0))
			back = minf(back, -(depth + thickness_of(row_in, seat)) * 0.5 - COVER_CLEAR)
	return Vector2(minf(-half, back - COVER_THIN), back)

const WINDOW_PLANES: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(1, -1), Vector2i(1, 1)]

const COVER_CLEAR: float = 0.01

const COVER_THIN: float = 0.04

static func cut_to_window(wall: Mesh, window: Vector2, span: Vector2) -> ArrayMesh:
	var box: AABB = wall.get_aabb()
	if box.size.x <= 0.01 or box.size.y <= 0.01:
		return null
	var across: int = ceili(window.x / box.size.x)
	var up: int = ceili(window.y / box.size.y)
	var limits: Array[float] = [-window.x * 0.5, window.x * 0.5, 0.0, window.y]
	var press: float = minf(1.0, (span.y - span.x) / maxf(box.size.z, 0.001))
	var lay := Basis.from_scale(Vector3(1.0, 1.0, press))
	var turn := Basis.from_scale(Vector3(1.0, 1.0, 1.0 / press))
	var result := ArrayMesh.new()
	for surface: int in range(wall.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(wall, surface)
		if arrays.is_empty() or arrays[Mesh.ARRAY_VERTEX] == null:
			continue
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV] if arrays[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var laid: int = 0
		for i: int in across:
			for j: int in up:
				var shift := Vector3(-across * box.size.x * 0.5 + (i + 0.5) * box.size.x - box.get_center().x, j * box.size.y - box.position.y,
						span.x / press - box.position.z)
				for t: int in range(0, order.size() - 2, 3):
					var polygon: Array = []
					for k: int in 3:
						var at: int = order[t + k]
						polygon.append([lay * (points[at] + shift), (turn * (normals[at] if at < normals.size() else Vector3.BACK)).normalized(),
								uvs[at] if at < uvs.size() else Vector2.ZERO])
					for plane: Vector2i in WINDOW_PLANES:
						polygon = clipped(polygon, plane.x, plane.y, limits[plane.x * 2 + (1 if plane.y > 0 else 0)])
						if polygon.size() < 3:
							break
					for k: int in range(1, polygon.size() - 1):
						for corner: Array in [polygon[0], polygon[k], polygon[k + 1]]:
							tool.set_normal(corner[1])
							tool.set_uv(corner[2])
							tool.add_vertex(corner[0])
							laid += 1
		if laid == 0:
			continue
		if not uvs.is_empty():
			tool.generate_tangents()
		GpuReadback.made(tool, result)
		result.surface_set_material(result.get_surface_count() - 1, wall.surface_get_material(surface))
	return result if result.get_surface_count() > 0 else null

static func clipped(polygon: Array, axis: int, side: int, limit: float) -> Array:
	var out: Array = []
	for i: int in polygon.size():
		var here: Array = polygon[i]
		var next: Array = polygon[(i + 1) % polygon.size()]
		var a: float = side * ((here[0] as Vector3)[axis] - limit)
		var b: float = side * ((next[0] as Vector3)[axis] - limit)
		if a <= 0.0:
			out.append(here)
		if (a < 0.0 and b > 0.0) or (a > 0.0 and b < 0.0):
			var t: float = a / (a - b)
			out.append([(here[0] as Vector3).lerp(next[0], t), (here[1] as Vector3).lerp(next[1], t).normalized(), (here[2] as Vector2).lerp(next[2], t)])
	return out

func course_cover(node: Node3D, cover: Dictionary, size: Vector3, view: MapRoomView) -> void:
	var stones: Array = cover.get("stones", []) if cover.get("stones") is Array else []
	if view == null or not view.course_stones.is_valid() or stones.is_empty():
		return
	var laid: Node3D = view.course_stones.call(stones)
	if laid == null:
		return
	laid.name = "CoverStones"
	var box: AABB = laid.get_meta(&"box")
	var span: Vector2 = cover_span(row, face, box.size.z * 0.5)
	var press: float = (span.y - span.x) / maxf(box.size.z, 0.001)
	laid.transform = Transform3D(Basis.from_scale(Vector3(1.0, 1.0, press)), Vector3(0.0, 0.0, (span.x + span.y) * 0.5 - box.get_center().z * press))
	node.add_child(laid)
	node.add_child(collider(Vector3(size.x, box.end.y, span.y - span.x), Vector3(0.0, box.end.y * 0.5, (span.x + span.y) * 0.5)))

func leaf_node() -> Node3D:
	var size: Vector3 = window_size()
	var leaf: Dictionary = seated_leaf(row, face)
	var kind: String = leaf_kind()
	if kind == "iron_gate" and not secret_way():
		var model := HouseKitCrown.gate_model(str(row.get("key", "")))
		if not model.is_empty():
			leaf["model"] = model
	var node := Node3D.new()
	node.name = LEAF_NODE
	node.set_meta("leaf", kind)
	add_child(node)
	var pivot: String = str(leaf.get("pivot", "left"))
	var side_pivot: String = pivot if face == "a" else ("right" if pivot == "left" else "left")
	node.set_meta("pivot", side_pivot)
	node.set_meta("hinge", hinge_of(row) if not hinge_of(row).is_empty() else face)
	var board: Vector3 = board_of(row, face, _catalogue)
	var lift := TypedRead.dict(leaf, "model").has("lift_frame")
	if lift:
		var wall := RoomBuild.side(room_view(), Grid.SIDES.find(direction()))
		for span: Dictionary in TypedRead.arr(wall, "stretches"):
			if span["kind"] == "gap":
				board.x = float(span["to"]) - float(span["from"])
				board.y = TypedRead.num(span, "top", board.y)
				break
	var middle := Vector3(0.0, board.y * 0.5, 0.0 if lift else size.z * 0.5)
	var file: String = str(leaf.get("file", ""))
	var mesh: Mesh = CaveKit.loaded("way_leaf/" + file, "res://assets/%s.glb" % file) if not file.is_empty() else null
	var view: MapRoomView = room_view()
	if mesh == null and view != null and WayLooks.build(view, node, Grid.SIDES.find(direction()), leaf, kind, leaf_material(),
			Vector2(board.x, board.y), wall_family(view), secret_way(), _catalogue):
		pass
	elif mesh != null:
		var box: AABB = mesh.get_aabb()
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = mesh
		var stretch := Vector3(board.x / maxf(box.size.x, 0.01), board.y / maxf(box.size.y, 0.01), 1.0)
		piece.transform = Transform3D(Basis.from_scale(stretch), middle) * Transform3D(Basis(), -box.get_center())
		node.add_child(piece)
	elif kind in GATE_LEAVES:
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = gate_leaf(kind, leaf, board)
		piece.material_override = Palette.shade(piece.mesh.surface_get_material(0) as StandardMaterial3D, Color.WHITE, 1.0) \
				if piece.mesh.has_meta(LEAF_MODEL) else Palette.shade(null, RoomDoors.GATE_TIMBER, 1.0, 0.0, Palette.DETAIL_NONE)
		piece.position = Vector3(board.x * 0.5, 0.0, size.z * 0.5)
		node.add_child(piece)
	elif kind in ["iron_gate", "portcullis"] and WayLid.bars_leaf() != null:
		var bars: WallKits.Leaf = WayLid.bars_leaf()
		var mesh_bars: Mesh = CaveKit.loaded("look/leaf/%s" % bars.path.get_file(), bars.path)
		var box_bars: AABB = mesh_bars.get_aabb()
		var piece := MeshInstance3D.new()
		piece.name = "LeafPiece"
		piece.mesh = mesh_bars
		piece.transform = Transform3D(Basis.from_scale(Vector3(board.x / maxf(box_bars.size.x, 0.01), board.y / maxf(box_bars.size.y, 0.01), 1.0)),
				middle) * Transform3D(Basis(), -box_bars.get_center())
		node.add_child(piece)
	elif kind in ["cloth", "curtain"]:
		var sheet := MeshInstance3D.new()
		sheet.name = "LeafPiece"
		sheet.mesh = hanging_sheet(board.x, board.y, "folded")
		sheet.position = middle
		node.add_child(sheet)
	if node.get_child_count() == 0:
		return node
	var right: bool = kind in GATE_LEAVES or side_pivot == "right"
	var hinge := Vector3(board.x * 0.5 if right else -board.x * 0.5, 0.0, middle.z - board.z * 0.5)
	for piece: Node in node.get_children():
		if not kind in SOFT_LEAVES and piece is MeshInstance3D and piece.name == "LeafPiece" and Door.of(piece) == null:
			var mesh_piece := piece as MeshInstance3D
			WayLid.hang_leaf(view, mesh_piece, Transform3D.IDENTITY, Vector3.DOWN if right else Vector3.UP, hinge, Vector3.ONE,
				Transform3D(Basis(), -hinge) * mesh_piece.transform, WayLid.DOOR_SWING)
	if not kind in SOFT_LEAVES:
		node.add_child(collider(board, middle))
	return node

# The hangings (moved here from RoomDoors with the old leaf drawers, FIX.794): a cloth leaf's sheet and dress, the web's veil, the weave.
## The colours a hanging is woven in, muted: a red, an ochre, a green and a blue for a tapestry or a curtain, grey
## for a web and brown for a hide.
const CLOTH_COLOURS: Array[Color] = [Color(0.28, 0.15, 0.12), Color(0.34, 0.27, 0.15), Color(0.19, 0.24, 0.17), Color(0.17, 0.20, 0.26)]

const WEB_COLOUR := Color(0.62, 0.62, 0.60)

const HIDE_COLOUR := Color(0.30, 0.22, 0.15)

static var _made: Dictionary[String, Mesh] = {}

## A hanging `width` by `height`, centred on itself as a box is, in vertical folds as deep as its name says
## (CLOTH_FLAT): a plain box read as a painted board. One sheet drawn from both sides, one mesh and one material, so
## that it is one leaf and fades with the wall as one piece. Made once per size and kind.
static func hanging_sheet(width: float, height: float, make: String) -> Mesh:
	var flat: bool = make in ["web", "woven"]
	var key: String = "%.2f:%.2f:%s" % [width, height, flat]
	if _made.has(key):
		return _made[key]
	# Peak to peak, and how many folds across.
	var depth: float = 0.035 if flat else 0.12
	var folds: int = maxi(2, roundi(width / (1.1 if flat else 0.42)))
	var steps: int = folds * 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each face its own smooth group, so the two faces of the one sheet are shaded apart.
	for face: int in range(2):
		tool.set_smooth_group(face)
		for i: int in range(steps):
			var corners: Array[Vector3] = []
			for step: int in [i, i + 1]:
				var x: float = -width * 0.5 + width * float(step) / float(steps)
				var z: float = depth * 0.5 * sin(TAU * float(folds * step) / float(steps))
				corners.append(Vector3(x, -height * 0.5, z))
				corners.append(Vector3(x, height * 0.5, z))
			# a b at the foot, c d at the top; one winding for one face, the other for the other.
			var order: Array[int] = [0, 1, 3, 0, 3, 2]
			if face == 1:
				order.assign([0, 3, 1, 0, 2, 3])
			for index: int in order:
				var corner: Vector3 = corners[index]
				tool.set_uv(Vector2(corner.x / width + 0.5, 0.5 - corner.y / height))
				tool.add_vertex(corner)
	tool.generate_normals()
	var mesh: ArrayMesh = GpuReadback.made(tool)
	_made[key] = mesh
	return mesh

## What a hanging of the baked make `make` (the bake: web, woven, hide, folded) is drawn in, chosen by `key` among the cloths. Woven is
## woven (woven_source()); folded or hide is plain; a web is a grey veil the gap shows through (web_material()).
static func hanging_dress(make: String, key: String) -> Material:
	if make == "web":
		return web_material()
	var colour: Color = HIDE_COLOUR if make == "hide" else CLOTH_COLOURS[absi(key.hash()) % CLOTH_COLOURS.size()]
	var woven: bool = make == "woven"
	return Palette.shade(woven_source() if woven else null, colour, 1.0, 0.0, Palette.DETAIL_NONE)

static var _woven: StandardMaterial3D
static var _web: StandardMaterial3D

## A web across a way: a grey veil, mostly see-through, drawn from both sides. Opaque it stood in a cave as a pale
## board. Made once.
static func web_material() -> StandardMaterial3D:
	if _web == null:
		_web = StandardMaterial3D.new()
		_web.albedo_color = web_colour()
		_web.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_web.cull_mode = BaseMaterial3D.CULL_DISABLED
		_web.roughness = 1.0
	return _web

## The veil's colour: the web's grey, or a plain mist while spiders are drawn as ladybirds (SpiderComfort).
static func web_colour() -> Color:
	return SpiderComfort.MIST_COLOUR if SpiderComfort.ladybirds else Color(WEB_COLOUR, 0.3)

## The weave a tapestry or a carpet is drawn with, in grey for its colour to tint: a darker border, two bands and
## a lozenge in the middle, so that a hanging reads as woven rather than as a painted board. Made once.
static func woven_source() -> StandardMaterial3D:
	if _woven != null:
		return _woven
	var size := Vector2i(16, 12)
	var image := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	for y: int in range(size.y):
		for x: int in range(size.x):
			var grey: float = 0.85
			var lozenge: float = absf(x - 7.5) / 8.0 + absf(y - 5.5) / 6.0
			if x == 0 or y == 0 or x == size.x - 1 or y == size.y - 1:
				grey = 0.5
			elif y == 2 or y == size.y - 3:
				grey = 0.68
			elif lozenge < 0.3:
				grey = 1.0
			elif lozenge < 0.42:
				grey = 0.66
			image.set_pixel(x, y, Color(grey, grey, grey))
	_woven = StandardMaterial3D.new()
	_woven.albedo_texture = ImageTexture.create_from_image(image)
	return _woven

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


# The gates (moved here from FenceDoors, FIX.794): a gate leaf's model or its built mesh, for a row's gate leaf and a gem's ring gate.
## PERF.35 (PERF.29): the gate leaves of the model set of 2026-11-21 (data/props/meshy_kits/models-1121.json): a field gate's five bars, a
## wattle hurdle where the door's name says wattle or hurdle, a palisade's pointed logs. gate_mesh() where the model is not installed.
const LEAF_PIECES: Dictionary = {"field": "m1121_gate_field", "wattle": "m1121_gate_wattle", "palisade": "m1121_gate_palisade"}
const WATTLE_WORDS: Array[String] = ["wattle", "hurdle"]

## The model of a gate's leaf (LEAF_PIECES) for a palisade's gate or a fence's of door name `name`.
static func leaf_piece(palisade: bool, name: String) -> String:
	if palisade:
		return LEAF_PIECES["palisade"]
	var words: String = name.to_lower()
	for word: String in WATTLE_WORDS:
		if words.contains(word):
			return LEAF_PIECES["wattle"]
	return LEAF_PIECES["field"]

## The leaf model `piece` as gate_mesh() shapes a leaf: `width` across along -X from its hinge at the origin, `height` tall from y 0, as
## deep as its width scales it, turned so its long side lies along X; null where the model is not installed.
const LEAF_MODEL: StringName = &"leaf_model"

static func leaf_model(piece: String, width: float, height: float) -> Mesh:
	var key: String = "leaf:%s:%.3f:%.3f" % [piece, width, height]
	if _made.has(key):
		return _made[key]
	var whole: Mesh = NatureMeshes.mesh(piece) if NatureKit.has(piece) else null
	if whole == null:
		return null
	var box: AABB = whole.get_aabb()
	var turn: bool = box.size.z > box.size.x
	var long: float = maxf(box.size.z if turn else box.size.x, 0.001)
	var fit := Vector3(width / long, height / maxf(box.size.y, 0.001), width / long)
	var centre: Vector3 = box.get_center()
	var made := ArrayMesh.new()
	for surface: int in range(whole.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(whole, surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		for i: int in range(vertices.size()):
			var v := Vector3(vertices[i].x - centre.x, vertices[i].y - box.position.y, vertices[i].z - centre.z)
			if turn:
				v = Vector3(v.z, v.y, -v.x)
			vertices[i] = Vector3(v.x * fit.x - width * 0.5, v.y * fit.y, v.z * fit.z)
		for i: int in range(normals.size()):
			var n: Vector3 = Vector3(normals[i].z, normals[i].y, -normals[i].x) if turn else normals[i]
			normals[i] = (n / fit).normalized()
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if not normals.is_empty():
			arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_TANGENT] = null
		GpuReadback.add_surface(made, whole.surface_get_primitive_type(surface), arrays)
		made.surface_set_material(surface, whole.surface_get_material(surface))
	made.set_meta(LEAF_MODEL, piece)
	if not ModelMeshes.is_stand_in(whole):
		_made[key] = made
	return made

## A field gate `width` across and `height` tall, as one mesh hinged at its origin and reaching along -X: two stiles,
## three rails and a brace from the foot of the hinge stile to the top of the far one.
static func gate_mesh(width: float, height: float) -> Mesh:
	var key: String = "gate:%.3f:%.3f" % [width, height]
	if _made.has(key):
		return _made[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bar := BoxMesh.new()
	var parts: Array[Transform3D] = []
	var stile: float = 0.12
	for x: float in [-stile * 0.5, -width + stile * 0.5]:
		parts.append(Transform3D(Basis.from_scale(Vector3(stile, height, 0.1)), Vector3(x, height * 0.5, 0.0)))
	for y: float in [0.18, height * 0.55, height - 0.07]:
		parts.append(Transform3D(Basis.from_scale(Vector3(width, 0.11, 0.07)), Vector3(-width * 0.5, y, 0.0)))
	var rise: float = height - 0.25
	var span: float = width - stile
	var long: float = sqrt(rise * rise + span * span)
	parts.append(Transform3D(Basis(Vector3.BACK, -atan2(rise, span)) * Basis.from_scale(Vector3(long, 0.1, 0.06)),
		Vector3(-width * 0.5, 0.18 + rise * 0.5 - 0.06, 0.0)))
	for part: Transform3D in parts:
		GpuReadback.append(tool, bar, 0, part)
	tool.generate_normals()
	_made[key] = GpuReadback.made(tool)
	return _made[key]
