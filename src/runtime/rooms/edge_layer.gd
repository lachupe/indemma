class_name EdgeLayer
extends Node3D
## One barrier per edge (FEAT.91 package 11, WP-D10 of docs/tasks/natural-separators/ADVICE-DRAWING.md): the land border of a closed
## edge between two rooms is built ONCE, by the first of the two rooms the window builds, into this layer's node for the edge
## (MapRoomView.edge_key(): the line between the two cells, the same from either side), not into the room. The second room's build
## finds the edge claimed and builds nothing. Before, each room built its own copy and the window hid one (MapWindow.update_owners()):
## a third to a half of the barrier pieces were the hidden copy (package 1's baseline), and the shown copy flipped as rooms came and
## went.
##
## - The node stands where the builder's border holder stands (the room's frame), under the window as the rooms do; the batches are
##   moved into it from the holder once made (adopt(), BarrierBatch `edge_key`), so they stand where they stood.
## - It shows while any room that claimed it shows (sync(): discovery hides an unentered room, a resting room is out of the tree);
##   its batches fade with each claiming room's side (Chamber.fade_with_side()), and stay SightLand (OrbitRig keeps out of them).
## - A room freed releases its claims (MapRoomView's predelete); the edge stays while another room claims it (that room holds it now,
##   as built), and goes with the last claim. A room that rests keeps its claims.
## - Rooms' digests and fingerprints no longer hold the barrier (it is the layer's), so a room built after its neighbour and one built
##   before are the same room (contracts 4 and 7 of docs/current/world-streaming.md).

## Group of the layer's edge nodes beside RoomBorders.BARRIER (frame_cost_probe's borders_off hides them with the sides).
const EDGE_GROUP: StringName = &"barrier_edge"

## What own_node() keys a room's own pieces of an edge by, after the edge's key and before the room's id.
const OWN: String = ":own:"

class Edge:
	var node: Node3D
	var builder: int = 0
	var side: int = 0
	var views: PackedInt64Array = PackedInt64Array()
	var sides: PackedInt32Array = PackedInt32Array()

var _edges: Dictionary[String, Edge] = {}
var _of_view: Dictionary[int, PackedStringArray] = {}
var _watched: Dictionary[int, Callable] = {}
var _stale: Dictionary[String, bool] = {}

## The layer of the window `view` stands in, or null (a view built outside a window: a test's, a tool's).
static func of(view: Node) -> EdgeLayer:
	# The window gives its rooms its layer as it makes them: a room laying what it deferred while it rests out of the tree.
	var known: Variant = view.get("edge_layer") if view != null else null
	if known is EdgeLayer and is_instance_valid(known):
		return known
	var window: Node = view.get_parent() if view != null else null
	if window == null:
		return null
	return window.get("edges") as EdgeLayer

func taken(key: String, view: MapRoomView, side: int) -> bool:
	var edge: Edge = _edges.get(key)
	if edge == null:
		return false
	if edge.builder == view.get_instance_id() and edge.side == side:
		return false
	var builder: MapRoomView = instance_from_id(edge.builder) as MapRoomView
	return builder == null or builder.id == view.id or prefers(builder, view, edge.side)

## Whether room `a` builds an edge it shares with `b`: the lower id (MapWindow.shows_over()'s rule between rooms of one scale). With
## `a_side`, a's side on the edge, a room of water closed there against a room of land open there by a way of its own into it builds it
## (MapPresentation.water_bank_shown(): the river's rocks, not the cliff's gap, at 6982 west under 6819 Cliff over the Bruinen, MAPEDIT.113).
static func prefers(a: MapRoomView, b: MapRoomView, a_side: int = -1) -> bool:
	var map: MapCatalogue = a._catalogue if a._catalogue != null else (a.room_build.catalogue if a.room_build != null else null)
	var b_side: int = (a_side + 2) % 4
	if map != null and a_side >= 0 and a_side < a.open_sides.size() and b_side < b.open_sides.size():
		if BakedRooms.water_bank_shown(map, a.id, a.open_sides[a_side], b.id, b.open_sides[b_side]):
			return true
		if BakedRooms.water_bank_shown(map, b.id, b.open_sides[b_side], a.id, a.open_sides[a_side]):
			return false
	if a.id.is_valid_int() and b.id.is_valid_int():
		return int(a.id) < int(b.id)
	return a.id < b.id

## Whether `view`'s copy of its side `side` is the one the window shows: the wall shell, and what the side puts on the ground (its
## face, a lip), with its door leaf and its way. A fixed, pure function of the edge and the rooms on it (the rooms across, their
## scales, buildings and words), so it never hangs on which of the rooms the window built first nor on the order of two builds
## (contracts 4 and 7 of docs/current/world-streaming.md). The one place that says whose look wins on a shared edge; before, it was
## a chain of clauses in MapWindow.update_owners(), each with the place that taught it:
##
##   1. a room at the edge of the window has no neighbour built yet and shows its own wall rather than wait for one;
##   2. else the room that `shows_over()` every room across it: the smaller at a different scale, a building's room over one in the
##      open, otherwise the lower id (numerically: as strings "9" sorts after "104481");
##   3. over that: a built room's wall against a bridge or a deck, which builds each side as open air (the deck keeps its open edge);
##   4. a hidden door a hand inlaid a picture in (MapPresentation.inlaid_door(), InlayDoor) is its room's own face, whoever stands across;
##   5. the water's closed copy of a bank a land room has a one-way into (MapPresentation.water_bank_shown(): the river's rocks);
##   6. nobody's where a hobbit-house model stands over the house, or beside it: the model is the house, open ground round it.
static func owns_side(w: EdgeContext, view: MapRoomView, side: int) -> bool:
	var neighbor: MapRoomView = null
	var wins: bool = true
	# Against every room across that the window draws, not the first only: a side shared with a field and a hut drawn small in the
	# field's cell is the hut's wall where the hut stands.
	for candidate: String in w.catalogue.layout.beside(view.id, side):
		if w.views.has(candidate):
			if neighbor == null:
				neighbor = w.views[candidate]
			wins = wins and bool(w.shows_over.call(view.id, candidate))
	var owner: bool = neighbor == null or wins
	var back: int = (side + 2) % 4
	if neighbor != null and view.bridge != neighbor.bridge and walled_against_deck(w, neighbor if view.bridge else view, back if view.bridge else side):
		owner = not view.bridge
	if neighbor != null:
		if BakedRooms.on_side(w.catalogue, view.id, "inlaid", side):
			owner = true
		elif BakedRooms.on_side(w.catalogue, neighbor.id, "inlaid", back):
			owner = false
		if water_bank_over(w, view, side, neighbor):
			owner = true
		elif water_bank_over(w, neighbor, back, view):
			owner = false
	if under_model(w, view, side):
		owner = false
	return owner

## Whether side `side` of `view` is nobody's because a hobbit-house model stands over its room or the room across it (owns_side()'s
## clause 6): what changes as the body goes into the house and out, unlike the rest of the rule. The window frees such a side as any
## other it does not show and builds the room again when the body goes in (MapWindow.update_owners(), side_stale()).
static func under_model(w: EdgeContext, view: MapRoomView, side: int) -> bool:
	if bool(w.turf_walled.call(view.id)):
		return true
	for candidate: String in w.catalogue.layout.beside(view.id, side):
		if w.views.has(candidate):
			return bool(w.turf_walled.call(candidate))
	return false

## Whether room `water`'s copy of side `side` is shown over `land`'s (owns_side()): `water` a room of water closed there, `land` a
## room of land open there by a way of its own into it (MapPresentation.water_one_way()).
static func water_bank_over(w: EdgeContext, water: MapRoomView, side: int, land: MapRoomView) -> bool:
	var back: int = (side + 2) % 4
	return side < water.open_sides.size() and back < land.open_sides.size() \
		and BakedRooms.water_bank_shown(w.catalogue, water.id, water.open_sides[side], land.id, land.open_sides[back])

## Whether a room's side against a bridge or a deck beside it is a wall of its own (owns_side()): a town's or a building's room
## (MapPresentation.built_room()) with no way out there and a wall built on that side.
static func walled_against_deck(w: EdgeContext, land: MapRoomView, side: int) -> bool:
	if side >= land.open_sides.size() or side >= land.boundary_styles.size():
		return false
	return not bool(land.open_sides[side]) and str(land.boundary_styles[side]) != "none" \
		and BakedRooms.built(w.catalogue, land.id)

func claim(key: String, view: MapRoomView, side: int) -> void:
	var edge: Edge = _edges[key]
	var me: int = view.get_instance_id()
	for at: int in edge.views.size():
		if edge.views[at] == me and edge.sides[at] == side:
			return
	edge.views.append(me)
	edge.sides.append(side)
	_index(key, view)
	for child: Node in edge.node.get_children():
		for piece: GeometryInstance3D in pieces_of(child):
			view.fade_with_side(side, piece)

func node_for(key: String, view: MapRoomView, side: int, holder: Node3D) -> Node3D:
	var me: int = view.get_instance_id()
	var held: Edge = _edges.get(key)
	if held != null and held.builder == me:
		return held.node
	var edge := Edge.new()
	edge.builder = me
	edge.side = side
	edge.views.append(me)
	edge.sides.append(side)
	if held != null:
		held.node.free()
		for at: int in held.views.size():
			if is_instance_id_valid(held.views[at]) and not (held.views[at] == me and held.sides[at] == side):
				edge.views.append(held.views[at])
				edge.sides.append(held.sides[at])
	edge.node = Node3D.new()
	edge.node.name = "Edge_" + key.replace(":", "_")
	edge.node.transform = view.transform * RoomBorders.frame_to_view(view, holder)
	edge.node.add_to_group(EDGE_GROUP)
	edge.node.add_to_group(RoomBorders.BARRIER)
	add_child(edge.node)
	_edges[key] = edge
	_index(key, view)
	return edge.node

func _index(key: String, view: MapRoomView) -> void:
	var me: int = view.get_instance_id()
	var keys: PackedStringArray = _of_view.get(me, PackedStringArray())
	if not keys.has(key):
		keys.append(key)
		_of_view[me] = keys
	if not _watched.has(me):
		var touch: Callable = _touch.bind(me)
		_watched[me] = touch
		view.visibility_changed.connect(touch)
		view.tree_entered.connect(touch)
		view.tree_exited.connect(touch)
	_stale[key] = true
	view.edge_layer = self

func _touch(view: int) -> void:
	var keys: PackedStringArray = _of_view.get(view, PackedStringArray())
	for key: String in keys:
		_stale[key] = true

func adopt(key: String, view: MapRoomView, side: int, from: Node3D, nodes: Array[Node]) -> void:
	if nodes.is_empty():
		return
	if taken(key, view, side):
		for node: Node in nodes:
			from.remove_child(node)
			node.free()
		claim(key, view, side)
		return
	var into: Node3D = node_for(key, view, side, from)
	for node: Node in nodes:
		from.remove_child(node)
		into.add_child(node)
	laid(_edges[key], nodes)
	MaterialLibrary.keep_under(into)

## The key `view`'s side `side` lays what is its own along the edge under: what each of the two rooms lays for itself and both show
## (its rim stones, its half of a soft face's dressing: RoomBorders.build_land_border(), FaceDressing), kept out of the side's copy,
## which shows for one of them only (FEAT.132). Another view of the same room claims it (taken()).
static func own_key(view: MapRoomView, side: int) -> String:
	return view.edge_key(side) + OWN + view.id

func laid(edge: Edge, batches: Array[Node]) -> void:
	for at: int in edge.views.size():
		var view: MapRoomView = instance_from_id(edge.views[at]) as MapRoomView
		if view == null:
			continue
		for batch: Node in batches:
			for piece: GeometryInstance3D in pieces_of(batch):
				view.fade_with_side(edge.sides[at], piece)

## The geometry of a laid piece: itself and what stands under it (a run's piece may carry its foot).
static func pieces_of(node: Node) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	if node is GeometryInstance3D:
		out.append(node as GeometryInstance3D)
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		out.append(child as GeometryInstance3D)
	return out

func release(view: Object) -> void:
	var gone: int = view.get_instance_id()
	var keys: PackedStringArray = _of_view.get(gone, PackedStringArray())
	for key: String in keys:
		var edge: Edge = _edges.get(key)
		if edge == null:
			continue
		var views := PackedInt64Array()
		var sides := PackedInt32Array()
		for at: int in edge.views.size():
			if edge.views[at] != gone and is_instance_id_valid(edge.views[at]):
				views.append(edge.views[at])
				sides.append(edge.sides[at])
		edge.views = views
		edge.sides = sides
		if views.is_empty():
			edge.node.free()
			_edges.erase(key)
			_stale.erase(key)
			continue
		if edge.builder == gone:
			edge.builder = views[0]
			edge.side = sides[0]
		_stale[key] = true
	_of_view.erase(gone)
	var room: MapRoomView = view as MapRoomView
	if room != null and _watched.has(gone):
		var touch: Callable = _watched[gone]
		room.visibility_changed.disconnect(touch)
		room.tree_entered.disconnect(touch)
		room.tree_exited.disconnect(touch)
	_watched.erase(gone)

func sync() -> void:
	if _stale.is_empty():
		return
	for key: String in _stale:
		var edge: Edge = _edges.get(key)
		if edge != null:
			edge.node.visible = shown(edge)
	_stale.clear()

static func shown(edge: Edge) -> bool:
	for id: int in edge.views:
		var view: Node3D = instance_from_id(id) as Node3D
		if view != null and view.is_inside_tree() and view.is_visible_in_tree():
			return true
	return false

func claimed_by(view: Node) -> Array:
	var out: Array = []
	var me: int = view.get_instance_id()
	var keys: PackedStringArray = _of_view.get(me, PackedStringArray())
	for key: String in keys:
		var edge: Edge = _edges.get(key)
		if edge == null:
			continue
		for at: int in edge.views.size():
			if edge.views[at] == me:
				out.append([edge.node, edge.sides[at], edge.builder == me, key])
	return out

func counters(views: Dictionary = {}) -> Dictionary:
	var shared: int = 0
	var nodes: Array[Node3D] = []
	for key: String in _edges:
		var edge: Edge = _edges[key]
		if not views.is_empty() and not claimed_among(edge, views):
			continue
		shared += maxi(edge.views.size() - 1, 0)
		nodes.append(edge.node)
	return {"edges": nodes.size(), "shared": shared, "nodes": nodes}

static func claimed_among(edge: Edge, views: Dictionary) -> bool:
	for id: int in edge.views:
		var view: MapRoomView = instance_from_id(id) as MapRoomView
		if view != null and views.get(view.id) == view:
			return true
	return false
