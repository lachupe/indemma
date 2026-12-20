class_name BridgeModel
extends RefCounted

## A bridge drawn by a model of its own (FIX.491): one of the deck's looks, never a prop of its own. The bridge catalogue
## (data/props/bridges.json) names the model for the room (`model`, PropLooks.bridge_model()), PropLooks.catalogue_look()
## gives the deck the look "model:<piece>", and MapProps.place() stands this in the deck's own holder, turned along the
## crossing as the built deck would be: one owner per bridge, so a model and the generic deck are never both drawn (the
## Last Bridge 5549 and Durin's Bridge 34275 were, a model stood by a hand line beside the deck). Where the model is not
## installed the deck is built as the catalogue's plain look (ObjectBridges.build_bridge()).
##
## An arched stone span stands by the two ends of the road, with its sampled crown shared with walkers.
## Other models stand at their installed size (data/props/imported_pieces.json: the install finished it to its words' length),
## times its room's `model_scale` in the catalogue, turned off the crossing by its `model_yaw` (degrees; FIT_SCALE, FIT_YAW: the
## Last Bridge 5549 shorter and a little askew over the Mitheithel, the user, 2026-11-22), its long side along the deck's X, its middle over the deck's middle and the top of its roadway at the walk: the highest
## point within WALK_ALONG and WALK_ACROSS of its middle (its parapet stubs and abutment blocks, nearer the edges and the
## ends, stand over the walk as they should). The holder's people stand on its own width (ObjectBridges.WIDTH_META):
## Durin's Bridge is walked in files on its narrow span, not on a deck's width over the abyss. No generic abutment, arch or
## parapet goes with it: BridgeAbutment and BridgeArch leave a model's bridge alone (owns()).

## The look a model's deck has: this, then the piece's name (ObjectBridges.build_bridge() builds it as stone where no model stands).
const LOOK: String = "model:"
const BOARDWALK := "mud_boardwalk"
const Boardwalk = preload("res://src/runtime/rooms/mud_boardwalk.gd")
const HIGH := "high_masonry_span"
const HighBridge = preload("res://src/runtime/rooms/high_bridge.gd")
## Of the model's length and width, the part about its middle whose highest point is the roadway's top.
const WALK_ALONG: float = 0.08
const WALK_ACROSS: float = 0.25
## Its roadway this far under the walk, as the built decks' slabs are flush with it.
const SINK: float = 0.03
## The meta on a model's mesh: its roadway's height in its own frame (walk_top()), read once.
const WALK_META: StringName = &"bridge_walk_top"
## Pieces that are the whole of a deck that turns a corner (an L), standing in the deck's own frame: its long arm comes in at the
## -X edge and runs over the middle to the turn's far side, its short arm leaves by the +Z edge (a turn of -1 is the mirror).
## FEAT.120: the Great Causeway's corner, fitted to the cell (tools/blender/fit_corner.py), arms along the cell's middle like
## the span's. Such a piece is not centred (`centre` false in data/props/imported_pieces.json): its origin is the deck's middle.
const CORNER_PIECES: Array[String] = ["ks2_dwarven_causeway_corner"]
## The keys of a room's catalogue record (data/props/bridges.json) that fit its model to the crossing: a uniform scale of its installed
## size, and a turn about the vertical off the crossing in degrees. MapProps carries the record's fit in the slot (FIT_SLOT).
const FIT_ARCH: String = "arch_span"
const PROFILE: StringName = &"bridge_road_profile"
const INTERVALS := 32
# Sample just inside the posts so the continuous road reaches slightly into each approach.
const ROAD_SHARE := 0.95
const FIT_SCALE: String = "model_scale"
const FIT_YAW: String = "model_yaw"
## The slot key MapProps.place() reads the fit from (PropLooks.bridge_fit()).
const FIT_SLOT: String = "model_fit"
## The name of the model's deck under the bridge's holder.
const NODE: String = "BridgeModelDeck"

## The piece of a model's look ("model:opening_last_bridge"), "" for any other look.
static func piece_of(look: String) -> String:
	return look.trim_prefix(LOOK) if look.begins_with(LOOK) else ""

## Whether the holder of a bridge prop (a view's "Props/bridge") is drawn by a model, which brings its own arches, piers
## and abutments.
static func owns(holder: Node) -> bool:
	return holder != null and holder.get_node_or_null(NODE) != null

## Whether MapProps.place() stands a model as the deck of look `appearance` in `slot`: a model's look (its model installed), or
## the rope deck's (RopeBridgeModel) where no way down opens beside it; a deck that turns a corner is built (ObjectBridges).
static func stands(appearance: String, slot: Dictionary) -> bool:
	var turn: int = int(slot.get("turn", 0))
	var piece: String = piece_of(appearance)
	if (turn != 0) != (piece in CORNER_PIECES):
		return false
	if not piece.is_empty():
		return piece in [HIGH, BOARDWALK] or NatureMeshes.mesh(piece) != null
	return appearance == "rope" and (slot.get("openings", []) as Array).is_empty() and NatureMeshes.mesh(RopeBridgeModel.PIECE) != null

## The model stood as the deck of `appearance` (stands()) under `holder`, whose people stand on its width; `fit` its room's
## FIT_SCALE and FIT_YAW (none: as installed, along the crossing).
static func stand(appearance: String, holder: Node3D, turn: int = 0, fit: Dictionary = {}) -> Node3D:
	if piece_of(appearance).is_empty():
		return RopeBridgeModel.make()
	var deck: Node3D = make_corner(piece_of(appearance), turn) if piece_of(appearance) in CORNER_PIECES \
			else make(piece_of(appearance), float(fit.get(FIT_SCALE, 1.0)), deg_to_rad(float(fit.get(FIT_YAW, 0.0))), bool(fit.get(FIT_ARCH, false)), float(fit.get("bed_drop", 0.0)), TypedRead.arr(fit, "landings"))
	holder.set_meta(ObjectBridges.WIDTH_META, deck.get_meta(ObjectBridges.WIDTH_META))
	return deck

## The model of `piece` stood as a deck in a holder of its own, null where it is not installed: `grown` times its installed
## size, turned `yaw` (radians) off the crossing about its middle. Its width walked is left on the returned node
## (ObjectBridges.WIDTH_META), which MapProps.place() carries to the holder.
static func make(piece: String, grown: float = 1.0, yaw: float = 0.0, arch := false, bed_drop := 0.0, landings: Array = []) -> Node3D:
	if piece in [HIGH, BOARDWALK]:
		var span := Node3D.new()
		span.name = NODE
		var drop := maxf(Grid.LEVEL_HEIGHT, bed_drop) + BridgeAbutment.FOOT
		if piece == BOARDWALK:
			Boardwalk.build(span, drop, landings)
		else:
			HighBridge.build(span, drop)
		return span
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return null
	var box: AABB = mesh.get_aabb()
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	var along_z: bool = box.size.z > box.size.x
	drawn.rotation.y = (PI / 2 if along_z else 0.0) + yaw
	drawn.scale = Vector3.ONE * grown
	var deck := Node3D.new()
	var profile := road_profile(mesh) if arch and grown == 1.0 and yaw == 0.0 else PackedFloat32Array()
	var seat: float
	if profile.is_empty():
		seat = walk_top(piece, mesh) * grown
	else:
		var factor := ObjectBridges.DECK_LENGTH / (ROAD_SHARE * maxf(box.size.x, box.size.z))
		drawn.scale = Vector3(1, 1, factor) if along_z else Vector3(factor, 1, 1)
		seat = (profile[0] + profile[-1]) * 0.5
		profile = profile.duplicate()
		for i: int in profile.size():
			profile[i] -= seat
		deck.set_meta(PROFILE, profile)
	var middle: Vector3 = drawn.transform.basis * box.get_center()
	drawn.position = Vector3(-middle.x, -seat - SINK, -middle.z)
	deck.name = NODE
	deck.add_child(drawn)
	deck.set_meta(ObjectBridges.WIDTH_META, minf((box.size.x if along_z else box.size.z) * grown, WayShape.deck_width()))
	return deck

## A corner piece (CORNER_PIECES) of `turn` (+1 or -1) stood as a deck: in its own frame, as fitted, mirrored across Z for -1.
static func make_corner(piece: String, turn: int) -> Node3D:
	var mesh: Mesh = NatureMeshes.mesh(piece)
	if mesh == null:
		return null
	var drawn := MeshInstance3D.new()
	drawn.name = "BridgeModel"
	drawn.mesh = mesh
	if turn < 0:
		drawn.scale = Vector3(1, 1, -1)
	drawn.position = Vector3(0, -walk_top(piece, mesh) - SINK, 0)
	var deck := Node3D.new()
	deck.name = NODE
	deck.add_child(drawn)
	deck.set_meta(ObjectBridges.WIDTH_META, WayShape.deck_width())
	return deck

## The height of the model's roadway in its own frame: the highest vertex near its middle (WALK_ALONG, WALK_ACROSS), the top
## of its box where the mesh keeps no arrays. Read once a mesh (WALK_META).
static func walk_top(piece: String, mesh: Mesh) -> float:
	if mesh.has_meta(WALK_META):
		return float(mesh.get_meta(WALK_META))
	var box: AABB = mesh.get_aabb()
	var middle: Vector3 = box.get_center()
	var along_z: bool = box.size.z > box.size.x
	var long: float = box.size.z if along_z else box.size.x
	var wide: float = box.size.x if along_z else box.size.z
	var top: float = -INF
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		if arrays.is_empty() or not arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array:
			continue
		for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var a: float = absf((vertex.z if along_z else vertex.x) - (middle.z if along_z else middle.x))
			var c: float = absf((vertex.x if along_z else vertex.z) - (middle.x if along_z else middle.z))
			if a <= long * WALK_ALONG and c <= wide * WALK_ACROSS:
				top = maxf(top, vertex.y)
	if top == -INF:
		top = box.end.y
	mesh.set_meta(WALK_META, top)
	return top

## A sparsely triangulated road can have no centre vertices at all. Intersect
## the actual faces down the centreline, excluding parapets, once per mesh.
static func road_profile(mesh: Mesh) -> PackedFloat32Array:
	if mesh.has_meta(PROFILE):
		return mesh.get_meta(PROFILE)
	var box := mesh.get_aabb()
	var axis := Vector3.RIGHT if box.size.x >= box.size.z else Vector3.BACK
	var extent := maxf(box.size.x, box.size.z) * ROAD_SHARE
	var profile := PackedFloat32Array()
	profile.resize(INTERVALS + 1)
	var triangles := GpuReadback.triangles(mesh)
	var up := Vector3.UP * (box.size.y + 1.0)
	for k: int in profile.size():
		var centre := box.get_center() + axis * (extent * (float(k) / INTERVALS - 0.5))
		var hit := triangles.intersect_segment(centre + up, centre - up)
		if hit.is_empty():
			profile.clear()
			break
		var point: Vector3 = hit["position"]
		profile[k] = point.y
	if not profile.is_empty() and (absf(profile[0] - profile[-1]) > SINK or profile[INTERVALS >> 1] <= maxf(profile[0], profile[-1])):
		profile.clear()
	mesh.set_meta(PROFILE, profile)
	return profile
