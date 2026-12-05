# tier: fast
extends "res://tests/test_support.gd"

# TODO P.1's landing test (docs/current/world-streaming.md, "Batching"), without a map: made-up rooms of real built props
# (RoomObjectView) and wall pieces under frame nodes, put through what the window does to its rooms, the way
# MapWindow does it to the nodes:
#
#   - the invariant: after each of build, rest and wake, an owner flip of a shared wall, a rebuild of a room (the
#     editor, a door), a reveal of a room built hidden (Discovery), a frame hidden and shown again, a room retired and
#     freed, and a room detached from its block and attached again (fades, the editor), every piece that should show is
#     drawn exactly once, and every other piece not at all. A piece is drawn by its own node while it is visible in the
#     tree, and, once a block batcher draws it (L3), by an instance in a drawn block: drawn() counts both, so the same
#     invariant holds with batching on and off. Until L3 lands, block_draws() is 0 for every piece and the rooms draw
#     their own nodes;
#   - the shared shapes (L1, MaterialLibrary.shapes()): equal props hold the very same meshes, a shape asked for twice
#     is one mesh with the parameters asked for, a different one is another, and clear() lets go of the library;
#   - which props cast a shadow and how far off they are drawn (L2, PropDetail, DrawReach): a pot casts none and fades out
#     where its size says; a chest, a well, a cart, a statue, a bench and a shelf keep the shadows of their larger
#     pieces and lose only their small ones'; a rug is no clutter; INDEMMA_PROP_DETAIL=off leaves every piece casting.
#
#   ./run.sh --headless --script tests/block_batch_smoke.gd

var failed: bool = false
var world: Node3D
## The frame nodes by name: a frame stands for the window's frame and storey (MapWindow.hide_frame()).
var frames: Dictionary[String, Node3D] = {}
## The room nodes by id, and the frame each is in.
var rooms: Dictionary[String, Node3D] = {}
var frame_of: Dictionary[String, String] = {}
## The test's own account of what should show: the rooms drawn (not at rest, not hidden for Discovery) and the frames
## shown. A piece should be drawn once when its room and its frame are; never otherwise.
var room_shown: Dictionary[String, bool] = {}
var frame_shown: Dictionary[String, bool] = {}
## The shared wall between two rooms: its copy in each, and which room owns it (draws its copy).
var shared: Dictionary[String, MeshInstance3D] = {}
var owner_room: String = ""
## The rooms detached from their block (L3: a room whose walls fade draws its own nodes, outside the batch).
var detached: Dictionary[String, bool] = {}

func run() -> void:
	await process_frame
	check_shapes()
	check_detail()
	world = Node3D.new()
	world.name = "Window"
	root.add_child(world)
	build_world()
	await process_frame
	ledger("after the build")
	await check_ledger_steps()
	root.remove_child(world)
	world.queue_free()
	await process_frame
	print("block_batch_smoke: ", "FAILED" if failed else "passed")
	end_test(1 if failed else 0)

# --- the ledger ---------------------------------------------------------------------------------------------------

## The draws of `piece` made by a block batcher: its instances in blocks that are drawn. 0 until L3 lands a batcher;
## L3 counts here the piece's instances in the visible blocks (BlockBatcher), so that drawn() stays one for a piece
## shown, however it is drawn.
func block_draws(_piece: GeometryInstance3D) -> int:
	return 0

## How many times `piece` is drawn: by its own node, and by a block.
func drawn(piece: GeometryInstance3D) -> int:
	return (1 if piece.is_inside_tree() and piece.is_visible_in_tree() else 0) + block_draws(piece)

## Whether `piece` of `room` should be drawn, by the test's own account.
func should_show(room: String, piece: GeometryInstance3D) -> bool:
	if not room_shown.get(room, false) or not frame_shown.get(frame_of[room], false):
		return false
	for side: String in shared:
		if shared[side] == piece:
			return side == owner_room
	return true

## Every piece of every room, with the room it is of.
func pieces() -> Array[Array]:
	var found: Array[Array] = []
	for id: String in rooms:
		if not is_instance_valid(rooms[id]):
			continue
		for child: Node in rooms[id].find_children("*", "GeometryInstance3D", true, false):
			found.append([id, child])
	return found

## Checks the invariant over every piece: drawn once when it should show, else never.
func ledger(step: String) -> void:
	var total: int = 0
	var once: int = 0
	var wrong: PackedStringArray = []
	for entry: Array in pieces():
		var id: String = entry[0]
		var piece: GeometryInstance3D = entry[1]
		var expected: int = 1 if should_show(id, piece) else 0
		var count: int = drawn(piece)
		total += 1
		once += 1 if expected == 1 else 0
		if count != expected and wrong.size() < 6:
			wrong.append("%s/%s drawn %d, wanted %d" % [id, piece.name, count, expected])
		elif count != expected:
			wrong.append("...")
	check(wrong.is_empty() and total > 0, "%s: each of %d pieces drawn as it should (%d once, the rest never)%s" % [step, total, once,
		"" if wrong.is_empty() else ": " + ", ".join(wrong)])

# --- the made-up world ---------------------------------------------------------------------------------------------

## Two frames (the surface and a local space), three rooms in the first and one in the second; each room a floor slab,
## two wall pieces and a few props, as MapRoomView holds them under "Props".
func build_world() -> void:
	for name: String in ["surface", "space"]:
		var frame := Node3D.new()
		frame.name = name
		world.add_child(frame)
		frames[name] = frame
		frame_shown[name] = true
	add_room("a", "surface", Vector3(0, 0, 0), ["chest", "barrel", "well"])
	add_room("b", "surface", Vector3(16, 0, 0), ["bench", "lamp", "sign"])
	add_room("c", "surface", Vector3(32, 0, 0), ["chest", "cauldron"])
	add_room("d", "space", Vector3(0, 0, 0), ["barrel", "shelf"])
	# The wall between a and b: each room builds its copy; the owner's is drawn (MapWindow.update_owners()).
	for id: String in ["a", "b"]:
		var copy := MeshInstance3D.new()
		copy.name = "SharedWall"
		copy.mesh = box(Vector3(0.4, 3.0, 16.0))
		copy.position = Vector3(8.0 if id == "a" else -8.0, 1.5, 0.0)
		rooms[id].add_child(copy)
		shared[id] = copy
	flip_owner("a")

func add_room(id: String, frame: String, at: Vector3, props: Array[String]) -> void:
	var room := Node3D.new()
	room.name = "Room_" + id
	room.position = at
	frames[frame].add_child(room)
	rooms[id] = room
	frame_of[id] = frame
	room_shown[id] = true
	var floor_slab := MeshInstance3D.new()
	floor_slab.name = "Floor"
	floor_slab.mesh = box(Vector3(16.0, 0.2, 16.0))
	room.add_child(floor_slab)
	for side: int in range(2):
		var wall := MeshInstance3D.new()
		wall.name = "Wall%d" % side
		wall.mesh = box(Vector3(16.0, 3.0, 0.4))
		wall.position = Vector3(0.0, 1.5, -8.0 if side == 0 else 8.0)
		room.add_child(wall)
	build_props(room, props)

static func box(size: Vector3) -> BoxMesh:
	var made := BoxMesh.new()
	made.size = size
	return made

func build_props(room: Node3D, props: Array[String]) -> void:
	var holder := Node3D.new()
	holder.name = "Props"
	room.add_child(holder)
	for index: int in range(props.size()):
		var view := RoomObjectView.new()
		view.build(props[index], "")
		view.position = Vector3(-5.0 + index * 3.0, 0.0, -5.0)
		holder.add_child(view)

## The shared wall drawn by `id`'s copy, the other hidden: what MapWindow.update_owners() does.
func flip_owner(id: String) -> void:
	owner_room = id
	for side: String in shared:
		shared[side].visible = side == id

# --- the window's steps --------------------------------------------------------------------------------------------

func check_ledger_steps() -> void:
	# Rest and wake (RestingPool.put_to_rest(), wake()): the view hidden, then shown.
	rooms["b"].visible = false
	room_shown["b"] = false
	await process_frame
	ledger("b put to rest")
	rooms["b"].visible = true
	room_shown["b"] = true
	await process_frame
	ledger("b woken")
	# The owner of the shared wall flips (a segmented side, a rebuilt neighbour).
	flip_owner("b")
	await process_frame
	ledger("the shared wall's owner flipped to b")
	# A rebuild (the editor, a door): the room's props freed and built again.
	var old: Node = rooms["c"].get_node("Props")
	rooms["c"].remove_child(old)
	old.free()
	build_props(rooms["c"], ["chest", "cauldron", "barrel"] as Array[String])
	await process_frame
	ledger("c rebuilt")
	# A reveal (Discovery): a room built hidden, then shown when entered.
	add_room("e", "surface", Vector3(48, 0, 0), ["well"])
	rooms["e"].visible = false
	room_shown["e"] = false
	await process_frame
	ledger("e built hidden (not yet discovered)")
	rooms["e"].visible = true
	room_shown["e"] = true
	await process_frame
	ledger("e revealed")
	# A frame hidden and shown again (MapWindow.hide_frame(), show_frame(); FrameCache): every view hidden.
	for id: String in rooms:
		if frame_of[id] == "surface":
			rooms[id].visible = false
	frame_shown["surface"] = false
	await process_frame
	ledger("the surface frame hidden (a local space entered)")
	for id: String in rooms:
		if frame_of[id] == "surface":
			rooms[id].visible = room_shown[id]
	frame_shown["surface"] = true
	await process_frame
	ledger("the surface frame shown again")
	# Detach and attach (L3: a room whose walls fade, a bridge under fade_all, the editor's selection): the room draws
	# its own nodes while detached; the count is the same.
	detached["a"] = true
	await process_frame
	ledger("a detached")
	detached.erase("a")
	await process_frame
	ledger("a attached again")
	# Retire and free (MapWindow.retire(), free_retiring()): hidden, then gone.
	rooms["d"].visible = false
	room_shown["d"] = false
	await process_frame
	ledger("d retired")
	var gone: Node3D = rooms["d"]
	gone.get_parent().remove_child(gone)
	gone.queue_free()
	rooms.erase("d")
	await process_frame
	ledger("d freed")

# --- L1: the shared shapes -----------------------------------------------------------------------------------------

func check_shapes() -> void:
	MaterialLibrary.clear()
	var library: ShapeLibrary = MaterialLibrary.shapes()
	check(library != null and MaterialLibrary.shapes() == library, "MaterialLibrary holds one ShapeLibrary")
	var first: BoxMesh = library.box(Vector3(0.4, 0.5, 0.6))
	check(library.box(Vector3(0.4, 0.5, 0.6)) == first, "a box asked for twice is one mesh")
	check(library.box(Vector3(0.4, 0.5, 0.61)) != first, "a box of another size is another mesh")
	check(first.size.is_equal_approx(Vector3(0.4, 0.5, 0.6)), "the box has the size asked for: %s" % first.size)
	var cone: CylinderMesh = library.cylinder(0.3, 0.06, 0.5, 6, 1)
	check(is_equal_approx(cone.bottom_radius, 0.3) and is_equal_approx(cone.top_radius, 0.06) and cone.radial_segments == 6 and cone.rings == 1
		and library.cylinder(0.3, 0.06, 0.5, 6, 1) == cone and library.cylinder(0.3, 0.06, 0.5) != cone,
		"a cylinder is keyed by its radii, height, segments and rings")
	var plain := CylinderMesh.new()
	var bare: CylinderMesh = library.cylinder(0.2, 0.2, 1.0)
	check(bare.radial_segments == plain.radial_segments and bare.rings == plain.rings,
		"segments left out are the mesh's own defaults (%d, %d)" % [bare.radial_segments, bare.rings])
	var bowl: SphereMesh = library.sphere(0.42, 0.42, -1, -1, true)
	check(bowl.is_hemisphere and library.sphere(0.42, 0.42) != bowl, "a hemisphere is not the sphere")
	check(library.torus(0.05, 0.075, 12, 6).rings == 12 and is_equal_approx(library.capsule(0.2, 0.64).height, 0.64), "rings and capsules as asked")
	# Equal props hold the very same meshes; a whole set of props is a handful of shapes.
	var made: int = library.size()
	var kinds: Array[String] = ["chest", "barrel", "well", "bench", "cauldron", "jewel_case", "bones", "key_rack"]
	var views: Array[RoomObjectView] = []
	for round_index: int in range(2):
		for kind: String in kinds:
			var view := RoomObjectView.new()
			view.build(kind, "")
			views.append(view)
	var same: bool = true
	var pieces_count: int = 0
	var distinct: Dictionary[Mesh, bool] = {}
	for index: int in range(kinds.size()):
		var mine: Array[Mesh] = meshes_of(views[index])
		var theirs: Array[Mesh] = meshes_of(views[index + kinds.size()])
		same = same and not mine.is_empty() and mine == theirs
		pieces_count += mine.size() + theirs.size()
		for mesh: Mesh in mine:
			distinct[mesh] = true
	check(same, "two of each prop hold the very same meshes")
	check(distinct.size() * 2 < pieces_count, "%d pieces of %d props in %d meshes (%d shapes made)" % [pieces_count, views.size(),
		distinct.size(), library.size() - made])
	for view: RoomObjectView in views:
		view.free()
	MaterialLibrary.clear()
	check(MaterialLibrary.shapes() != library and MaterialLibrary.shapes().size() == 0, "clear() lets go of the shapes")

## Every mesh a built prop's pieces hold, in order.
static func meshes_of(node: Node) -> Array[Mesh]:
	var found: Array[Mesh] = []
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		if (child as MeshInstance3D).mesh is PrimitiveMesh:
			found.append((child as MeshInstance3D).mesh)
	return found

# --- L2: which props cast a shadow and how far they are drawn ------------------------------------------------------

func check_detail() -> void:
	var holder := Node3D.new()
	# A pot: a whole prop under knee height and narrow, all of it small.
	var pot := Node3D.new()
	holder.add_child(pot)
	for part: Vector3 in [Vector3(0.36, 0.42, 0.36), Vector3(0.2, 0.06, 0.2)]:
		var piece := MeshInstance3D.new()
		piece.mesh = MaterialLibrary.shapes().box(part)
		pot.add_child(piece)
	var found: int = PropDetail.apply(pot, MapProps.extent_of(pot))
	var quiet: bool = found == 2
	var pot_end: float = DrawReach.camera_range(DrawReach.reach_of(0.42))
	for child: Node in pot.get_children():
		var piece := child as MeshInstance3D
		quiet = quiet and piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
			and is_equal_approx(piece.visibility_range_end, pot_end) and piece.visibility_range_end_margin == DrawReach.FADE_MARGIN \
			and piece.visibility_range_fade_mode == GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	check(quiet and pot_end > 0.0, "a pot (0.42 m tall) casts no shadow and fades out beyond %.0f m (DrawReach, by its size)" % pot_end)
	var small_end: float = DrawReach.camera_range(DrawReach.reach_of(PropDetail.PIECE))
	# Furniture and landmarks keep their shadows; only their small pieces (a lock plate, a ring) lose theirs.
	for kind: String in ["chest", "well", "cart", "statue", "bench", "shelf"]:
		var view := RoomObjectView.new()
		view.build(kind, "")
		holder.add_child(view)
		PropDetail.apply(view, MapProps.extent_of(view))
		var big_cast: bool = true
		var small_quiet: bool = true
		var big: int = 0
		for child: Node in view.find_children("*", "MeshInstance3D", true, false):
			var piece := child as MeshInstance3D
			if PropDetail.in_fire(piece, view):
				continue
			if PropDetail.small_piece(piece, view):
				small_quiet = small_quiet and piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF \
					and piece.visibility_range_end > 0.0 and piece.visibility_range_end <= small_end
			else:
				big += 1
				big_cast = big_cast and piece.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON \
					and (piece.visibility_range_end == 0.0 or piece.visibility_range_end > small_end)
		check(big > 0 and big_cast and small_quiet, "a %s keeps the shadows of its %d larger pieces; its small ones cast none" % [kind, big])
	# A low but wide thing is no clutter: a rug keeps its shadow, a stool-high bench too.
	check(not PropDetail.small_prop(AABB(Vector3.ZERO, Vector3(3.3, 0.04, 2.0))) and PropDetail.small_prop(AABB(Vector3.ZERO, Vector3(0.6, 0.5, 0.6)))
		and not PropDetail.small_prop(AABB(Vector3.ZERO, Vector3(0.6, 0.55, 0.6))), "small is under knee height and narrow")
	# The switch leaves every prop as it was built.
	OS.set_environment(PropDetail.ENV, "off")
	var plain := RoomObjectView.new()
	plain.build("chest", "")
	holder.add_child(plain)
	var none: int = PropDetail.apply(plain, MapProps.extent_of(plain))
	OS.unset_environment(PropDetail.ENV)
	var all_cast: bool = true
	for child: Node in plain.find_children("*", "MeshInstance3D", true, false):
		all_cast = all_cast and (child as MeshInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	check(none == 0 and all_cast, "%s=off leaves every piece casting" % PropDetail.ENV)
	holder.free()
