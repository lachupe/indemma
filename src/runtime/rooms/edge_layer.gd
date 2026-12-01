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

## key -> {"node": Node3D, "builder": MapRoomView, "side": int, "claims": Array of [view, side]}
var _edges: Dictionary = {}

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

## Whether `key` is built by another room that keeps it: one that comes before `view` (prefers()). A room that comes after `view` hands
## it over (hand_over()): which of two rooms builds an edge does not hang on which the window built first, so a frame built again
## draws the same (contracts 4 and 7 of docs/current/world-streaming.md).
func taken(key: String, view: MapRoomView, side: int) -> bool:
	if not _edges.has(key):
		return false
	var entry: Dictionary = _edges[key]
	if entry["builder"] == view and int(entry["side"]) == side:
		return false
	# (a second view of the same room, built ahead or woken, keeps to the one that built it: no churn between the two)
	return not is_instance_valid(entry["builder"]) or (entry["builder"] as MapRoomView).id == view.id \
		or prefers(entry["builder"], view, int(entry["side"]))

## Whether room `a` builds an edge it shares with `b`: the lower id (MapWindow.shows_over()'s rule between rooms of one scale). With
## `a_side`, a's side on the edge, a room of water closed there against a room of land open there by a way of its own into it builds it
## (MapPresentation.water_bank_shown(): the river's rocks, not the cliff's gap, at 6982 west under 6819 Cliff over the Bruinen, MAPEDIT.113).
static func prefers(a: MapRoomView, b: MapRoomView, a_side: int = -1) -> bool:
	var map: MapCatalogue = a._catalogue if a._catalogue != null else (a.room_build.catalogue if a.room_build != null else null)
	var b_side: int = (a_side + 2) % 4
	if map != null and a_side >= 0 and a_side < a.open_sides.size() and b_side < b.open_sides.size():
		if MapPresentation.water_bank_shown(map, a.id, a.open_sides[a_side], b.id, b.open_sides[b_side]):
			return true
		if MapPresentation.water_bank_shown(map, b.id, b.open_sides[b_side], a.id, a.open_sides[a_side]):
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
		if MapPresentation.inlaid_door(w.overlay.resolve(w.catalogue, view.id), side):
			owner = true
		elif MapPresentation.inlaid_door(w.overlay.resolve(w.catalogue, neighbor.id), back):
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
		and MapPresentation.water_bank_shown(w.catalogue, water.id, water.open_sides[side], land.id, land.open_sides[back])

## Whether a room's side against a bridge or a deck beside it is a wall of its own (owns_side()): a town's or a building's room
## (MapPresentation.built_room()) with no way out there and a wall built on that side.
static func walled_against_deck(w: EdgeContext, land: MapRoomView, side: int) -> bool:
	if side >= land.open_sides.size() or side >= land.boundary_styles.size():
		return false
	return not bool(land.open_sides[side]) and str(land.boundary_styles[side]) != "none" \
		and MapPresentation.built_room(w.catalogue, w.overlay, land.id)

## `key`'s builder gives it up to the room now building it (taken() said so): its node goes, the claims stay for the new one.
func hand_over(key: String) -> Array:
	if not _edges.has(key):
		return []
	var entry: Dictionary = _edges[key]
	(entry["node"] as Node3D).free()
	_edges.erase(key)
	return (entry["claims"] as Array).filter(func(c: Array) -> bool: return is_instance_valid(c[0]))

## `view`'s side `side` claims `key`, built by another room: the edge shows while it shows, and fades with that side.
func claim(key: String, view: MapRoomView, side: int) -> void:
	var entry: Dictionary = _edges[key]
	for claim_: Array in entry["claims"]:
		if claim_[0] == view and int(claim_[1]) == side:
			return
	(entry["claims"] as Array).append([view, side])
	view.edge_layer = self
	for child: Node in (entry["node"] as Node3D).get_children():
		for piece: GeometryInstance3D in pieces_of(child):
			view.fade_with_side(side, piece)

## The node `view`'s side `side` builds `key`'s barrier into, made at `holder`'s frame (the border holder in the room) and claimed.
func node_for(key: String, view: MapRoomView, side: int, holder: Node3D) -> Node3D:
	if _edges.has(key) and _edges[key]["builder"] == view:
		return _edges[key]["node"]
	var others: Array = hand_over(key).filter(func(c: Array) -> bool: return not (c[0] == view and int(c[1]) == side))
	var node := Node3D.new()
	node.name = "Edge_" + key.replace(":", "_")
	node.transform = view.transform * RoomBorders.frame_to_view(view, holder)
	node.add_to_group(EDGE_GROUP)
	node.add_to_group(RoomBorders.BARRIER)
	add_child(node)
	_edges[key] = {"node": node, "builder": view, "side": side, "claims": [[view, side]] + others}
	view.edge_layer = self
	return node

## Pieces `view`'s side `side` laid under `from` (the side's frame: a band's batches, a run's pieces) that are the edge `key`'s, moved
## into the layer's node for it at `from`'s frame, as node_for()'s (FEAT.132). A piece of an edge stood in the copy of the side the
## room built, and the window shows one copy of a shared side: where only one of the two rooms laid it (a town's fence in the village's
## room, none in the river's across) and the window showed the other's copy, nobody saw it. In the layer it shows while its room shows,
## whichever copy of the side does. Where a room that comes before `view` holds the edge (taken()) they are freed and the side claims
## that room's: one copy of the edge, whichever room was built first (contracts 4 and 7 of docs/current/world-streaming.md). A side
## that laid nothing claims nothing.
func adopt(key: String, view: MapRoomView, side: int, from: Node3D, nodes: Array[Node]) -> void:
	if nodes.is_empty():
		return
	if taken(key, view, side):
		for node: Node in nodes:
			from.remove_child(node)
			node.free()
		claim(key, view, side)
		return
	var edge: Node3D = node_for(key, view, side, from)
	for node: Node in nodes:
		from.remove_child(node)
		edge.add_child(node)
	laid(edge, nodes)
	MaterialLibrary.keep_under(edge)

## The key `view`'s side `side` lays what is its own along the edge under: what each of the two rooms lays for itself and both show
## (its rim stones, its half of a soft face's dressing: RoomBorders.build_land_border(), FaceDressing), kept out of the side's copy,
## which shows for one of them only (FEAT.132). Another view of the same room claims it (taken()).
static func own_key(view: MapRoomView, side: int) -> String:
	return view.edge_key(side) + OWN + view.id

## The batches laid into `node` fade with every claiming room's side (called once they stand: BarrierBatch.commit()).
func laid(node: Node3D, batches: Array[Node]) -> void:
	for key: Variant in _edges:
		var entry: Dictionary = _edges[key]
		if entry["node"] != node:
			continue
		for claim_: Array in entry["claims"]:
			var view: MapRoomView = claim_[0]
			if is_instance_valid(view):
				for batch: Node in batches:
					for piece: GeometryInstance3D in pieces_of(batch):
						view.fade_with_side(int(claim_[1]), piece)
		return

## The geometry of a laid piece: itself and what stands under it (a run's piece may carry its foot).
static func pieces_of(node: Node) -> Array[GeometryInstance3D]:
	var out: Array[GeometryInstance3D] = []
	if node is GeometryInstance3D:
		out.append(node as GeometryInstance3D)
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		out.append(child as GeometryInstance3D)
	return out

## Every node a room's pieces of its edges stand under: the room, and the layer's nodes it built or claimed (a band's trees, a run's
## rocks, a fence: FEAT.132), for what reads them (the crowd keeping off a band's pieces: RoomMobs, NotableMobs).
static func held_by(view: MapRoomView) -> Array[Node]:
	var roots: Array[Node] = [view]
	if view.edge_layer != null and is_instance_valid(view.edge_layer):
		for claim_: Array in view.edge_layer.claimed_by(view):
			roots.append(claim_[0])
	return roots

## `view` is gone: its claims go. An edge another room still claims stays, held by that room as it was built (the room that built it
## takes it back when built again: taken()); one no room claims any more goes.
func release(view: Object) -> void:
	for key: Variant in _edges.keys():
		var entry: Dictionary = _edges[key]
		var left: Array = (entry["claims"] as Array).filter(func(c: Array) -> bool: return c[0] != view and is_instance_valid(c[0]))
		entry["claims"] = left
		if left.is_empty():
			(entry["node"] as Node3D).free()
			_edges.erase(key)
		elif entry["builder"] == view:
			entry["builder"] = left[0][0]
			entry["side"] = left[0][1]

## Each edge shows while a room that claimed it shows (discovery, resting).
func sync() -> void:
	for key: Variant in _edges:
		var entry: Dictionary = _edges[key]
		var shown: bool = false
		for claim_: Array in entry["claims"]:
			var view: Node3D = claim_[0]
			if is_instance_valid(view) and view.is_inside_tree() and view.is_visible_in_tree():
				shown = true
				break
		(entry["node"] as Node3D).visible = shown

## The edge nodes `view` claimed, with the side it claimed each by, whether it built it and its key: [[node, side, built, key]].
func claimed_by(view: Node) -> Array:
	var out: Array = []
	for key: Variant in _edges:
		var entry: Dictionary = _edges[key]
		for claim_: Array in entry["claims"]:
			if claim_[0] == view:
				out.append([entry["node"], int(claim_[1]), entry["builder"] == view, str(key)])
	return out

## How many edges, how many claims beyond the first (copies not built), and the edge nodes: of all, or of those a room of `views`
## claimed (a window's rooms, not its resting ones).
func counters(views: Dictionary = {}) -> Dictionary:
	var shared: int = 0
	var nodes: Array[Node3D] = []
	for key: Variant in _edges:
		var claims: Array = _edges[key]["claims"]
		if not views.is_empty() and not claims.any(func(c: Array) -> bool: return is_instance_valid(c[0]) and views.has((c[0] as MapRoomView).id) \
				and views[(c[0] as MapRoomView).id] == c[0]):
			continue
		shared += maxi(claims.size() - 1, 0)
		nodes.append(_edges[key]["node"])
	return {"edges": nodes.size(), "shared": shared, "nodes": nodes}
