extends RefCounted

# What stands on a room's side in the window, found by node (FEAT.67 P2.2: every closed side drawn by one drawer): the one reader
# of tools/world_capture.gd's --dump-sides and tests/side_one_drawer_smoke.gd. A side is drawn by up to three kinds of node: the room
# view's own (its wall shell and the ground twin of its wall group: RoomSides, RoomBorders, RoomBands, the hedges, LowWallRun), the
# edge layer's node of the side's edge (EdgeLayer), and SideDraw's pieces (one MultiMesh a mesh per tile, no node per edge).

## The visible geometry nodes of `view`'s copy of side `side`: under its wall group when `whole` is false, else under its wall shell
## (the group's parent: also what the side lifts and fades) and the ground twin of the group.
static func copy_nodes(view: MapRoomView, side: int, whole: bool = false) -> Array[VisualInstance3D]:
	var roots: Array[Node] = []
	if whole:
		if side < view.wall_shells.size():
			roots.append(view.wall_shells[side])
		if side < view.wall_groups.size():
			var twin: Node3D = view.ground_twins.get(view.wall_groups[side].get_instance_id())
			if twin != null and is_instance_valid(twin):
				roots.append(twin)
	elif side < view.wall_groups.size():
		roots.append(view.wall_groups[side])
	var found: Array[VisualInstance3D] = []
	for root: Node in roots:
		for child: Node in root.find_children("*", "VisualInstance3D", true, false):
			if (child as VisualInstance3D).is_visible_in_tree():
				found.append(child as VisualInstance3D)
	return found

## The visible geometry nodes the edge layer holds for `view`'s side `side` (the nodes whose path names the side's edge key); without
## `with_own` the room's own pieces along the edge (EdgeLayer.OWN: its rim stones, its half of a soft face's dressing) are left out.
static func edge_nodes(window: MapWindow, view: MapRoomView, side: int, with_own: bool = true) -> Array[VisualInstance3D]:
	var found: Array[VisualInstance3D] = []
	var key: String = view.edge_key(side)
	for child: Node in window.edges.find_children("*", "VisualInstance3D", true, false):
		if (child as VisualInstance3D).is_visible_in_tree() and str(child.get_path()).contains(key) \
				and (with_own or not str(child.get_path()).contains(EdgeLayer.OWN)):
			found.append(child as VisualInstance3D)
	return found

## The SideDraw of `window`, null where it has none.
static func side_draw_of(window: MapWindow) -> SideDraw:
	for child: Node in window.get_children():
		if child is SideDraw:
			return child as SideDraw
	return null

static func side_draw_whole(draw: SideDraw) -> bool:
	if draw == null or draw.pieces == null or draw.fill().stage == SideFill.IDLE:
		return false
	var frame: int = draw.pieces.frames.find(str(draw.attached.active_frame))
	return draw.waiting().is_empty() \
		and not draw.fill().waiting_tiles().any(func(tile: Vector4i) -> bool: return tile.x == frame and draw.within_reach(tile))

## The edges (indexes into `pieces.edges`) SideDraw has a built, visible tile of, as {edge index: true}: an edge is drawn when its
## index is here and pieces.draws() (SideDraw gives a tile one MultiMesh a mesh, not a node an edge).
static func side_draw_edges(draw: SideDraw) -> Dictionary[int, bool]:
	var present: Dictionary[int, bool] = {}
	if draw == null or draw.pieces == null or not draw.is_visible_in_tree():
		return present
	for tile: Vector4i in draw.built:
		if not draw.built[tile].is_visible_in_tree():
			continue
		for edge: int in PackedInt32Array(draw.posed_of(tile)["edges"]):
			if edge >= 0:
				present[edge] = true
	return present
