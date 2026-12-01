extends SceneTree

# The gaps round shut doors (FIX.261, the user, 2026-10-23: "Door leafs leave open gaps, which are way too big. This mystical
# ring place for example"): every doorway the map draws -- a room's side door in its arch (MapRoomView "DoorArch"), a Portal's
# door in its arch (PortalIcon "Arch"), a cave's mouth with a stone leaf (PortalIcon "Mouth") -- with the leaves shut in it,
# measured by rays across the opening: a grid of points over the doorway's piece, each open where a ray through the wall's
# depth passes the piece (the opening is the open region round the doorway's foot), and covered where it meets a leaf. For
# each: the share of the opening a shut door leaves open, and how far the opening runs past the leaves at the top, either
# side and the foot. Headless; builds rooms and Portals as the window does, alone; writes only --out.
#
#   ./run.sh --headless --script tools/door_gaps.gd -- --map=MAP.xml --out=FILE [--rooms=1,2,3] [--no-rooms] [--no-spaces]

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## The grid's step across the opening, in the piece's own units.
const STEP: float = 0.06
## The names a door's leaf goes by among the pieces beside its arch (RoomDoors, PortalIcon).
const LEAF_NAMES: Array[String] = ["DoorLeaf", "DoorLeafPair", "Door"]

var _tri: Dictionary = {}

func _initialize() -> void:
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	var map_path: String = HeadlessWorld.require()
	var out: String = HeadlessWorld.argument("out")
	if map_path.is_empty() or out.is_empty():
		push_error("door_gaps: --map= and --out= are needed")
		quit(2)
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.stack(HeadlessWorld.overlays(arguments)))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var layout: MapLayout = catalogue.layout
	var buildings := MapBuildings.new()
	buildings.configure(catalogue, overlay)
	var found: Array[Dictionary] = []
	if not "--no-rooms" in arguments:
		var ids: Array[String] = []
		var asked: String = HeadlessWorld.argument("rooms")
		if not asked.is_empty():
			ids.assign(asked.split(",", false))
		else:
			for id: String in catalogue.rooms:
				if has_door(catalogue, id):
					ids.append(id)
			ids.sort()
		for id: String in ids:
			if not catalogue.rooms.has(id) or not catalogue.drawn(id):
				continue
			var view := MapRoomView.new()
			view.miniature = layout.realised(id)
			root.add_child(view)
			view.build_map_room(catalogue, overlay, id, buildings)
			for gap: Dictionary in doorways(view):
				gap["where"] = "room %s" % id
				found.append(gap)
			view.free()
	if not "--no-spaces" in arguments:
		for id: StringName in SpaceNesting.space_ids(layout):
			if str(layout.space(id).get("display", "")) != "portal":
				continue
			var made := LocalSpaceRoot.new()
			root.add_child(made)
			made.configure(catalogue, overlay, id, buildings, Vector3i.ZERO, drawn_in(layout, id))
			made.follow("")
			for gap: Dictionary in doorways(made):
				gap["where"] = "space %s (from %s)" % [id, str(layout.front_way(id).get("room", ""))]
				found.append(gap)
			made.free()
	var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify({"doors": found}, "\t", true) + "\n")
	file.close()
	summarise(found)
	quit(0)

## Whether a room has a door on any of its ways.
static func has_door(catalogue: MapCatalogue, id: String) -> bool:
	var exits: Dictionary = catalogue.exits_of(id)
	for side: Variant in exits:
		if "DOOR" in ((exits[side] as Dictionary).get("flags", []) as Array):
			return true
	return false

static func drawn_in(layout: MapLayout, id: StringName) -> StringName:
	var frame: StringName = StringName(str(layout.space(id).get("parent", MapLayout.WORLD)))
	while frame != MapLayout.WORLD and layout.miniature_space(frame):
		frame = StringName(str(layout.space(frame).get("parent", MapLayout.WORLD)))
	return frame

## Every doorway under `holder` with leaves beside it, measured (measure()).
func doorways(holder: Node) -> Array[Dictionary]:
	var measured: Array[Dictionary] = []
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var name: String = str(piece.name)
		if not (name in ["DoorArch", "Arch"] or name == "Mouth" and piece.mesh is BoxMesh):
			continue
		var leaves: Array[MeshInstance3D] = []
		for other: Node in piece.get_parent().find_children("*", "MeshInstance3D", true, false):
			var mesh := other as MeshInstance3D
			if mesh != piece and (str(mesh.name).get_slice("#", 0) in LEAF_NAMES or mesh.has_meta(Door.META) or str(mesh.name).begins_with("DoorLeaf")):
				leaves.append(mesh)
		if leaves.is_empty() and name != "DoorArch":
			continue
		var openings: Array[MeshInstance3D] = [piece]
		if name == "Mouth":
			# A cave's mouth is its dark hole: the block and the round crown over it.
			openings.clear()
			for other: Node in piece.get_parent().get_children():
				# By its unshaded dark: a second piece of one name is renamed when it is added.
				if other is MeshInstance3D and (other as MeshInstance3D).material_override == piece.material_override:
					openings.append(other as MeshInstance3D)
		var gap: Dictionary = measure(piece, openings, leaves, name == "Mouth")
		if gap.is_empty():
			continue
		gap["kind"] = kind_of(piece, leaves)
		gap["arch"] = piece.mesh.resource_path if not piece.mesh.resource_path.is_empty() else str(piece.mesh)
		gap["arch_scale"] = str(placed(piece).basis.get_scale())
		measured.append(gap)
	return measured

## What a doorway is, for the census: where it stands, its kit, and the leaves hung in it.
static func kind_of(piece: MeshInstance3D, leaves: Array[MeshInstance3D]) -> String:
	var hung: PackedStringArray = []
	for leaf: MeshInstance3D in leaves:
		var file: String = leaf.mesh.resource_path.get_file().get_basename() if leaf.mesh != null and not leaf.mesh.resource_path.is_empty() \
			else str(leaf.name).get_slice("#", 0)
		if file.contains("::"):
			file = file.get_slice("::", 0)
		if not file in hung:
			hung.append(file)
	var arch: String = str(piece.name)
	var kit: String = (DoorArch.of(piece).leaf_kit if DoorArch.of(piece) != null else "")
	return "%s%s: %s" % [arch, "" if kit.is_empty() else " (%s)" % kit, "+".join(hung) if not hung.is_empty() else "no leaf"]

## Where `node` stands under the root it was built in, by its own and its parents' transforms: a piece may be
## built off the tree (a band's body laid later), where global_transform says nothing.
static func placed(node: Node3D) -> Transform3D:
	var at: Transform3D = node.transform
	var up: Node = node.get_parent()
	while up is Node3D and not (up is MapRoomView or up is LocalSpaceRoot):
		at = (up as Node3D).transform * at
		up = up.get_parent()
	return at

func triangles(mesh: Mesh) -> TriangleMesh:
	var key: int = mesh.get_instance_id()
	if not _tri.has(key):
		_tri[key] = mesh.generate_triangle_mesh()
	return _tri[key]

## The rays across `piece`'s doorway. `hole`: the opening is where the rays meet `openings` (a cave mouth's dark), else
## where they pass `openings` (an arch). In the piece's own frame: x across, y up, z through the wall.
func measure(piece: MeshInstance3D, openings: Array[MeshInstance3D], leaves: Array[MeshInstance3D], hole: bool) -> Dictionary:
	var box: AABB = AABB()
	for each: MeshInstance3D in openings:
		var local: Transform3D = placed(piece).affine_inverse() * placed(each)
		box = local * each.mesh.get_aabb() if box.size == Vector3.ZERO else box.merge(local * each.mesh.get_aabb())
	var columns: int = maxi(1, ceili(box.size.x / STEP))
	var rows: int = maxi(1, ceili(box.size.y / STEP))
	var open: Dictionary[Vector2i, bool] = {}
	var dir := Vector3(0.0, 0.0, 1.0)
	for row: int in range(rows):
		for column: int in range(columns):
			var at := Vector3(box.position.x + (column + 0.5) * STEP, box.position.y + (row + 0.5) * STEP, box.position.z - 2.0)
			var hit: bool = false
			for each: MeshInstance3D in openings:
				var into: Transform3D = placed(each).affine_inverse() * placed(piece)
				if not triangles(each.mesh).intersect_ray(into * at, into.basis * dir).is_empty():
					hit = true
					break
			if hit == hole:
				open[Vector2i(column, row)] = true
	if not hole:
		open = doorway_cells(open, columns, rows)
	if open.size() < 10:
		return {}
	var covered: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in open:
		var at := Vector3(box.position.x + (cell.x + 0.5) * STEP, box.position.y + (cell.y + 0.5) * STEP, box.position.z - 2.0)
		for leaf: MeshInstance3D in leaves:
			var into: Transform3D = placed(leaf).affine_inverse() * placed(piece)
			if not triangles(leaf.mesh).intersect_ray(into * at, into.basis * dir).is_empty():
				covered[cell] = true
				break
	var low := Vector2i(columns, rows)
	var high := Vector2i(-1, -1)
	var cover_low := Vector2i(columns, rows)
	var cover_high := Vector2i(-1, -1)
	for cell: Vector2i in open:
		low = low.min(cell)
		high = high.max(cell)
		if covered.has(cell):
			cover_low = cover_low.min(cell)
			cover_high = cover_high.max(cell)
	var gap: Dictionary = {"open": snappedf(open.size() * STEP * STEP, 0.01), "width": snappedf((high.x - low.x + 1) * STEP, 0.01),
		"height": snappedf((high.y - low.y + 1) * STEP, 0.01), "uncovered": snappedf(1.0 - float(covered.size()) / open.size(), 0.001)}
	if covered.is_empty():
		gap.merge({"top": gap["height"], "bottom": 0.0, "left": gap["width"], "right": 0.0})
	else:
		gap.merge({"top": snappedf((high.y - cover_high.y) * STEP, 0.01), "bottom": snappedf((cover_low.y - low.y) * STEP, 0.01),
			"left": snappedf((cover_low.x - low.x) * STEP, 0.01), "right": snappedf((high.x - cover_high.x) * STEP, 0.01)})
	return gap

## CaveKit.doorway_cells()'s region, copied so that the tool measures a tree without it too (main before FIX.261).
static func doorway_cells(open: Dictionary[Vector2i, bool], columns: int, rows: int) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	var middle: int = columns / 2
	var row: int = 0
	while row < maxi(rows / 4, 1) and not open.has(Vector2i(middle, row)):
		row += 1
	while open.has(Vector2i(middle, row)):
		var left: int = middle
		while open.has(Vector2i(left - 1, row)):
			left -= 1
		var right: int = middle
		while open.has(Vector2i(right + 1, row)):
			right += 1
		if left > 0 and right < columns - 1:
			for column: int in range(left, right + 1):
				cells[Vector2i(column, row)] = true
		row += 1
	return cells

## Per kind: how many, the mean and worst share left open, the worst gaps, and the worst doorway.
static func summarise(found: Array[Dictionary]) -> void:
	var kinds: Dictionary = {}
	for gap: Dictionary in found:
		var kind: String = gap["kind"]
		if not kinds.has(kind):
			kinds[kind] = []
		(kinds[kind] as Array).append(gap)
	var names: Array = kinds.keys()
	names.sort_custom(func(a: Variant, b: Variant) -> bool: return (kinds[a] as Array).size() > (kinds[b] as Array).size())
	print("door_gaps: %d doorways, %d kinds" % [found.size(), names.size()])
	for kind: Variant in names:
		var list: Array = kinds[kind]
		var total: float = 0.0
		var worst: Dictionary = list[0]
		for gap: Dictionary in list:
			total += float(gap["uncovered"])
			if float(gap["uncovered"]) > float(worst["uncovered"]):
				worst = gap
		print("  %-60s %4d  open %.0f%% mean, %.0f%% worst (top %.2f, sides %.2f/%.2f, foot %.2f of %.2f x %.2f) at %s" % [kind, list.size(),
			100.0 * total / list.size(), 100.0 * float(worst["uncovered"]), worst["top"], worst["left"], worst["right"], worst["bottom"],
			worst["width"], worst["height"], worst["where"]])
