class_name EdgeLayer
extends Node3D
const LapSpy_edge_layer = preload("res://tools/lap_spy.gd")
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
	LapSpy_edge_layer.lap("edge_layer:31")
	var known: Variant = view.get("edge_layer") if view != null else null
	LapSpy_edge_layer.lap("edge_layer:32")
	if known is EdgeLayer and is_instance_valid(known):
		LapSpy_edge_layer.lap("edge_layer:33")
		return known
	LapSpy_edge_layer.lap("edge_layer:34")
	var window: Node = view.get_parent() if view != null else null
	LapSpy_edge_layer.lap("edge_layer:35")
	if window == null:
		LapSpy_edge_layer.lap("edge_layer:36")
		return null
	LapSpy_edge_layer.lap("edge_layer:37")
	return window.get("edges") as EdgeLayer

## Whether `key` is built by another room that keeps it: one that comes before `view` (prefers()). A room that comes after `view` hands
## it over (hand_over()): which of two rooms builds an edge does not hang on which the window built first, so a frame built again
## draws the same (contracts 4 and 7 of docs/current/world-streaming.md).
func taken(key: String, view: MapRoomView, side: int) -> bool:
	LapSpy_edge_layer.lap("edge_layer:43")
	if not _edges.has(key):
		LapSpy_edge_layer.lap("edge_layer:44")
		return false
	LapSpy_edge_layer.lap("edge_layer:45")
	var entry: Dictionary = _edges[key]
	LapSpy_edge_layer.lap("edge_layer:46")
	if entry["builder"] == view and int(entry["side"]) == side:
		LapSpy_edge_layer.lap("edge_layer:47")
		return false
	# (a second view of the same room, built ahead or woken, keeps to the one that built it: no churn between the two)
	LapSpy_edge_layer.lap("edge_layer:49")
	return not is_instance_valid(entry["builder"]) or (entry["builder"] as MapRoomView).id == view.id \
		or prefers(entry["builder"], view, int(entry["side"]))

## Whether room `a` builds an edge it shares with `b`: the lower id (MapWindow.shows_over()'s rule between rooms of one scale). With
## `a_side`, a's side on the edge, a room of water closed there against a room of land open there by a way of its own into it builds it
## (MapPresentation.water_bank_shown(): the river's rocks, not the cliff's gap, at 6982 west under 6819 Cliff over the Bruinen, MAPEDIT.113).
static func prefers(a: MapRoomView, b: MapRoomView, a_side: int = -1) -> bool:
	LapSpy_edge_layer.lap("edge_layer:56")
	var map: MapCatalogue = a._catalogue if a._catalogue != null else (a.room_build.catalogue if a.room_build != null else null)
	LapSpy_edge_layer.lap("edge_layer:57")
	var b_side: int = (a_side + 2) % 4
	LapSpy_edge_layer.lap("edge_layer:58")
	if map != null and a_side >= 0 and a_side < a.open_sides.size() and b_side < b.open_sides.size():
		LapSpy_edge_layer.lap("edge_layer:59")
		if BakedRooms.water_bank_shown(map, a.id, a.open_sides[a_side], b.id, b.open_sides[b_side]):
			LapSpy_edge_layer.lap("edge_layer:60")
			return true
		LapSpy_edge_layer.lap("edge_layer:61")
		if BakedRooms.water_bank_shown(map, b.id, b.open_sides[b_side], a.id, a.open_sides[a_side]):
			LapSpy_edge_layer.lap("edge_layer:62")
			return false
	LapSpy_edge_layer.lap("edge_layer:63")
	if a.id.is_valid_int() and b.id.is_valid_int():
		LapSpy_edge_layer.lap("edge_layer:64")
		return int(a.id) < int(b.id)
	LapSpy_edge_layer.lap("edge_layer:65")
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
	LapSpy_edge_layer.lap("edge_layer:81")
	var neighbor: MapRoomView = null
	LapSpy_edge_layer.lap("edge_layer:82")
	var wins: bool = true
	# Against every room across that the window draws, not the first only: a side shared with a field and a hut drawn small in the
	# field's cell is the hut's wall where the hut stands.
	LapSpy_edge_layer.lap("edge_layer:85")
	for candidate: String in w.catalogue.layout.beside(view.id, side):
		LapSpy_edge_layer.lap("edge_layer:86")
		if w.views.has(candidate):
			LapSpy_edge_layer.lap("edge_layer:87")
			if neighbor == null:
				LapSpy_edge_layer.lap("edge_layer:88")
				neighbor = w.views[candidate]
			LapSpy_edge_layer.lap("edge_layer:89")
			wins = wins and bool(w.shows_over.call(view.id, candidate))
	LapSpy_edge_layer.lap("edge_layer:90")
	var owner: bool = neighbor == null or wins
	LapSpy_edge_layer.lap("edge_layer:91")
	var back: int = (side + 2) % 4
	LapSpy_edge_layer.lap("edge_layer:92")
	if neighbor != null and view.bridge != neighbor.bridge and walled_against_deck(w, neighbor if view.bridge else view, back if view.bridge else side):
		LapSpy_edge_layer.lap("edge_layer:93")
		owner = not view.bridge
	LapSpy_edge_layer.lap("edge_layer:94")
	if neighbor != null:
		LapSpy_edge_layer.lap("edge_layer:95")
		if BakedRooms.on_side(w.catalogue, view.id, "inlaid", side):
			LapSpy_edge_layer.lap("edge_layer:96")
			owner = true
		elif BakedRooms.on_side(w.catalogue, neighbor.id, "inlaid", back):
			LapSpy_edge_layer.lap("edge_layer:98")
			owner = false
		LapSpy_edge_layer.lap("edge_layer:99")
		if water_bank_over(w, view, side, neighbor):
			LapSpy_edge_layer.lap("edge_layer:100")
			owner = true
		elif water_bank_over(w, neighbor, back, view):
			LapSpy_edge_layer.lap("edge_layer:102")
			owner = false
	LapSpy_edge_layer.lap("edge_layer:103")
	if under_model(w, view, side):
		LapSpy_edge_layer.lap("edge_layer:104")
		owner = false
	LapSpy_edge_layer.lap("edge_layer:105")
	return owner

## Whether side `side` of `view` is nobody's because a hobbit-house model stands over its room or the room across it (owns_side()'s
## clause 6): what changes as the body goes into the house and out, unlike the rest of the rule. The window frees such a side as any
## other it does not show and builds the room again when the body goes in (MapWindow.update_owners(), side_stale()).
static func under_model(w: EdgeContext, view: MapRoomView, side: int) -> bool:
	LapSpy_edge_layer.lap("edge_layer:111")
	if bool(w.turf_walled.call(view.id)):
		LapSpy_edge_layer.lap("edge_layer:112")
		return true
	LapSpy_edge_layer.lap("edge_layer:113")
	for candidate: String in w.catalogue.layout.beside(view.id, side):
		LapSpy_edge_layer.lap("edge_layer:114")
		if w.views.has(candidate):
			LapSpy_edge_layer.lap("edge_layer:115")
			return bool(w.turf_walled.call(candidate))
	LapSpy_edge_layer.lap("edge_layer:116")
	return false

## Whether room `water`'s copy of side `side` is shown over `land`'s (owns_side()): `water` a room of water closed there, `land` a
## room of land open there by a way of its own into it (MapPresentation.water_one_way()).
static func water_bank_over(w: EdgeContext, water: MapRoomView, side: int, land: MapRoomView) -> bool:
	LapSpy_edge_layer.lap("edge_layer:121")
	var back: int = (side + 2) % 4
	LapSpy_edge_layer.lap("edge_layer:122")
	return side < water.open_sides.size() and back < land.open_sides.size() \
		and BakedRooms.water_bank_shown(w.catalogue, water.id, water.open_sides[side], land.id, land.open_sides[back])

## Whether a room's side against a bridge or a deck beside it is a wall of its own (owns_side()): a town's or a building's room
## (MapPresentation.built_room()) with no way out there and a wall built on that side.
static func walled_against_deck(w: EdgeContext, land: MapRoomView, side: int) -> bool:
	LapSpy_edge_layer.lap("edge_layer:128")
	if side >= land.open_sides.size() or side >= land.boundary_styles.size():
		LapSpy_edge_layer.lap("edge_layer:129")
		return false
	LapSpy_edge_layer.lap("edge_layer:130")
	return not bool(land.open_sides[side]) and str(land.boundary_styles[side]) != "none" \
		and BakedRooms.built(w.catalogue, land.id)

## `key`'s builder gives it up to the room now building it (taken() said so): its node goes, the claims stay for the new one.
func hand_over(key: String) -> Array:
	LapSpy_edge_layer.lap("edge_layer:135")
	if not _edges.has(key):
		LapSpy_edge_layer.lap("edge_layer:136")
		return []
	LapSpy_edge_layer.lap("edge_layer:137")
	var entry: Dictionary = _edges[key]
	LapSpy_edge_layer.lap("edge_layer:138")
	(entry["node"] as Node3D).free()
	LapSpy_edge_layer.lap("edge_layer:139")
	_edges.erase(key)
	LapSpy_edge_layer.lap("edge_layer:140")
	return (entry["claims"] as Array).filter(func(c: Array) -> bool: return is_instance_valid(c[0]))

## `view`'s side `side` claims `key`, built by another room: the edge shows while it shows, and fades with that side.
func claim(key: String, view: MapRoomView, side: int) -> void:
	LapSpy_edge_layer.lap("edge_layer:144")
	var entry: Dictionary = _edges[key]
	LapSpy_edge_layer.lap("edge_layer:145")
	for claim_: Array in entry["claims"]:
		LapSpy_edge_layer.lap("edge_layer:146")
		if claim_[0] == view and int(claim_[1]) == side:
			LapSpy_edge_layer.lap("edge_layer:147")
			return
	LapSpy_edge_layer.lap("edge_layer:148")
	(entry["claims"] as Array).append([view, side])
	LapSpy_edge_layer.lap("edge_layer:149")
	view.edge_layer = self
	LapSpy_edge_layer.lap("edge_layer:150")
	for child: Node in (entry["node"] as Node3D).get_children():
		LapSpy_edge_layer.lap("edge_layer:151")
		for piece: GeometryInstance3D in pieces_of(child):
			LapSpy_edge_layer.lap("edge_layer:152")
			view.fade_with_side(side, piece)

## The node `view`'s side `side` builds `key`'s barrier into, made at `holder`'s frame (the border holder in the room) and claimed.
func node_for(key: String, view: MapRoomView, side: int, holder: Node3D) -> Node3D:
	LapSpy_edge_layer.lap("edge_layer:156")
	if _edges.has(key) and _edges[key]["builder"] == view:
		LapSpy_edge_layer.lap("edge_layer:157")
		return _edges[key]["node"]
	LapSpy_edge_layer.lap("edge_layer:158")
	var others: Array = hand_over(key).filter(func(c: Array) -> bool: return not (c[0] == view and int(c[1]) == side))
	LapSpy_edge_layer.lap("edge_layer:159")
	var node := Node3D.new()
	LapSpy_edge_layer.lap("edge_layer:160")
	node.name = "Edge_" + key.replace(":", "_")
	LapSpy_edge_layer.lap("edge_layer:161")
	node.transform = view.transform * RoomBorders.frame_to_view(view, holder)
	LapSpy_edge_layer.lap("edge_layer:162")
	node.add_to_group(EDGE_GROUP)
	LapSpy_edge_layer.lap("edge_layer:163")
	node.add_to_group(RoomBorders.BARRIER)
	LapSpy_edge_layer.lap("edge_layer:164")
	add_child(node)
	LapSpy_edge_layer.lap("edge_layer:165")
	_edges[key] = {"node": node, "builder": view, "side": side, "claims": [[view, side]] + others}
	LapSpy_edge_layer.lap("edge_layer:166")
	view.edge_layer = self
	LapSpy_edge_layer.lap("edge_layer:167")
	return node

## Pieces `view`'s side `side` laid under `from` (the side's frame: a band's batches, a run's pieces) that are the edge `key`'s, moved
## into the layer's node for it at `from`'s frame, as node_for()'s (FEAT.132). A piece of an edge stood in the copy of the side the
## room built, and the window shows one copy of a shared side: where only one of the two rooms laid it (a town's fence in the village's
## room, none in the river's across) and the window showed the other's copy, nobody saw it. In the layer it shows while its room shows,
## whichever copy of the side does. Where a room that comes before `view` holds the edge (taken()) they are freed and the side claims
## that room's: one copy of the edge, whichever room was built first (contracts 4 and 7 of docs/current/world-streaming.md). A side
## that laid nothing claims nothing.
func adopt(key: String, view: MapRoomView, side: int, from: Node3D, nodes: Array[Node]) -> void:
	LapSpy_edge_layer.lap("edge_layer:177")
	if nodes.is_empty():
		LapSpy_edge_layer.lap("edge_layer:178")
		return
	LapSpy_edge_layer.lap("edge_layer:179")
	if taken(key, view, side):
		LapSpy_edge_layer.lap("edge_layer:180")
		for node: Node in nodes:
			LapSpy_edge_layer.lap("edge_layer:181")
			from.remove_child(node)
			LapSpy_edge_layer.lap("edge_layer:182")
			node.free()
		LapSpy_edge_layer.lap("edge_layer:183")
		claim(key, view, side)
		LapSpy_edge_layer.lap("edge_layer:184")
		return
	LapSpy_edge_layer.lap("edge_layer:185")
	var edge: Node3D = node_for(key, view, side, from)
	LapSpy_edge_layer.lap("edge_layer:186")
	for node: Node in nodes:
		LapSpy_edge_layer.lap("edge_layer:187")
		from.remove_child(node)
		LapSpy_edge_layer.lap("edge_layer:188")
		edge.add_child(node)
	LapSpy_edge_layer.lap("edge_layer:189")
	laid(edge, nodes)
	LapSpy_edge_layer.lap("edge_layer:190")
	MaterialLibrary.keep_under(edge)

## The key `view`'s side `side` lays what is its own along the edge under: what each of the two rooms lays for itself and both show
## (its rim stones, its half of a soft face's dressing: RoomBorders.build_land_border(), FaceDressing), kept out of the side's copy,
## which shows for one of them only (FEAT.132). Another view of the same room claims it (taken()).
static func own_key(view: MapRoomView, side: int) -> String:
	LapSpy_edge_layer.lap("edge_layer:196")
	return view.edge_key(side) + OWN + view.id

## The batches laid into `node` fade with every claiming room's side (called once they stand: BarrierBatch.commit()).
func laid(node: Node3D, batches: Array[Node]) -> void:
	LapSpy_edge_layer.lap("edge_layer:200")
	for key: Variant in _edges:
		LapSpy_edge_layer.lap("edge_layer:201")
		var entry: Dictionary = _edges[key]
		LapSpy_edge_layer.lap("edge_layer:202")
		if entry["node"] != node:
			LapSpy_edge_layer.lap("edge_layer:203")
			continue
		LapSpy_edge_layer.lap("edge_layer:204")
		for claim_: Array in entry["claims"]:
			LapSpy_edge_layer.lap("edge_layer:205")
			var view: MapRoomView = claim_[0]
			LapSpy_edge_layer.lap("edge_layer:206")
			if is_instance_valid(view):
				LapSpy_edge_layer.lap("edge_layer:207")
				for batch: Node in batches:
					LapSpy_edge_layer.lap("edge_layer:208")
					for piece: GeometryInstance3D in pieces_of(batch):
						LapSpy_edge_layer.lap("edge_layer:209")
						view.fade_with_side(int(claim_[1]), piece)
		LapSpy_edge_layer.lap("edge_layer:210")
		return

## The geometry of a laid piece: itself and what stands under it (a run's piece may carry its foot).
static func pieces_of(node: Node) -> Array[GeometryInstance3D]:
	LapSpy_edge_layer.lap("edge_layer:214")
	var out: Array[GeometryInstance3D] = []
	LapSpy_edge_layer.lap("edge_layer:215")
	if node is GeometryInstance3D:
		LapSpy_edge_layer.lap("edge_layer:216")
		out.append(node as GeometryInstance3D)
	LapSpy_edge_layer.lap("edge_layer:217")
	for child: Node in node.find_children("*", "GeometryInstance3D", true, false):
		LapSpy_edge_layer.lap("edge_layer:218")
		out.append(child as GeometryInstance3D)
	LapSpy_edge_layer.lap("edge_layer:219")
	return out

## `view` is gone: its claims go. An edge another room still claims stays, held by that room as it was built (the room that built it
## takes it back when built again: taken()); one no room claims any more goes.
func release(view: Object) -> void:
	LapSpy_edge_layer.lap("edge_layer:224")
	for key: Variant in _edges.keys():
		LapSpy_edge_layer.lap("edge_layer:225")
		var entry: Dictionary = _edges[key]
		LapSpy_edge_layer.lap("edge_layer:226")
		var left: Array = (entry["claims"] as Array).filter(func(c: Array) -> bool: return c[0] != view and is_instance_valid(c[0]))
		LapSpy_edge_layer.lap("edge_layer:227")
		entry["claims"] = left
		LapSpy_edge_layer.lap("edge_layer:228")
		if left.is_empty():
			LapSpy_edge_layer.lap("edge_layer:229")
			(entry["node"] as Node3D).free()
			LapSpy_edge_layer.lap("edge_layer:230")
			_edges.erase(key)
		elif entry["builder"] == view:
			LapSpy_edge_layer.lap("edge_layer:232")
			entry["builder"] = left[0][0]
			LapSpy_edge_layer.lap("edge_layer:233")
			entry["side"] = left[0][1]

## Each edge shows while a room that claimed it shows (discovery, resting).
func sync() -> void:
	LapSpy_edge_layer.lap("edge_layer:237")
	for key: Variant in _edges:
		LapSpy_edge_layer.lap("edge_layer:238")
		var entry: Dictionary = _edges[key]
		LapSpy_edge_layer.lap("edge_layer:239")
		var shown: bool = false
		LapSpy_edge_layer.lap("edge_layer:240")
		for claim_: Array in entry["claims"]:
			LapSpy_edge_layer.lap("edge_layer:241")
			var view: Node3D = claim_[0]
			LapSpy_edge_layer.lap("edge_layer:242")
			if is_instance_valid(view) and view.is_inside_tree() and view.is_visible_in_tree():
				LapSpy_edge_layer.lap("edge_layer:243")
				shown = true
				LapSpy_edge_layer.lap("edge_layer:244")
				break
		LapSpy_edge_layer.lap("edge_layer:245")
		(entry["node"] as Node3D).visible = shown

## The edge nodes `view` claimed, with the side it claimed each by, whether it built it and its key: [[node, side, built, key]].
func claimed_by(view: Node) -> Array:
	LapSpy_edge_layer.lap("edge_layer:249")
	var out: Array = []
	LapSpy_edge_layer.lap("edge_layer:250")
	for key: Variant in _edges:
		LapSpy_edge_layer.lap("edge_layer:251")
		var entry: Dictionary = _edges[key]
		LapSpy_edge_layer.lap("edge_layer:252")
		for claim_: Array in entry["claims"]:
			LapSpy_edge_layer.lap("edge_layer:253")
			if claim_[0] == view:
				LapSpy_edge_layer.lap("edge_layer:254")
				out.append([entry["node"], int(claim_[1]), entry["builder"] == view, str(key)])
	LapSpy_edge_layer.lap("edge_layer:255")
	return out

## How many edges, how many claims beyond the first (copies not built), and the edge nodes: of all, or of those a room of `views`
## claimed (a window's rooms, not its resting ones).
func counters(views: Dictionary = {}) -> Dictionary:
	LapSpy_edge_layer.lap("edge_layer:260")
	var shared: int = 0
	LapSpy_edge_layer.lap("edge_layer:261")
	var nodes: Array[Node3D] = []
	LapSpy_edge_layer.lap("edge_layer:262")
	for key: Variant in _edges:
		LapSpy_edge_layer.lap("edge_layer:263")
		var claims: Array = _edges[key]["claims"]
		LapSpy_edge_layer.lap("edge_layer:264")
		if not views.is_empty() and not claims.any(func(c: Array) -> bool: return is_instance_valid(c[0]) and views.has((c[0] as MapRoomView).id) \
				and views[(c[0] as MapRoomView).id] == c[0]):
			LapSpy_edge_layer.lap("edge_layer:266")
			continue
		LapSpy_edge_layer.lap("edge_layer:267")
		shared += maxi(claims.size() - 1, 0)
		LapSpy_edge_layer.lap("edge_layer:268")
		nodes.append(_edges[key]["node"])
	LapSpy_edge_layer.lap("edge_layer:269")
	return {"edges": nodes.size(), "shared": shared, "nodes": nodes}
