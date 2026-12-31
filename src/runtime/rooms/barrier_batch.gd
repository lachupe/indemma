class_name BarrierBatch
extends RefCounted
const LapSpy_barrier_batch = preload("res://tools/lap_spy.gd")
## The pieces of a side's border (RoomBorders.build_land_border(): rocks, a lip, cairns, a hedge, trees, reeds, a wall, a fence
## and what lies by them; RoomBorders.lay_plan(): a town's fence run, a hedgerow, an inline bank or row of shrubs) as plain data, then drawn as one MultiMesh a mesh (FEAT.91 package 2, WP-D2 of
## docs/tasks/natural-separators/ADVICE-DRAWING.md). Each piece was a MeshInstance3D of its own: one draw, one cull entry and one
## shadow draw a piece, 12 to 23 a side, and a node for the window's budget, the cache and the fingerprints to count.
##
## Placement is unchanged: the run builders lay each piece on a scratch node through Placement as before and hand its transform
## here (add()). The look is unchanged: a piece's shade and tone (MapRoomView.shaded_material(), RoomBorders.bank_tone()) were a
## material of their own; the batch is drawn in the piece's material at the white shade and no tone, and the shade times the tone
## is the instance's colour, which the palette's shader multiplies into the tint (palette.gdshaderinc: `tint * instance_tint`),
## so a piece draws the colour it drew. MODEL_MATRIX is the instance's in a MultiMesh, so the grain (detail_point) is too.
##
## What the batch keeps beside it (a MultiMesh's transforms cannot be read back without a renderer, as TerrainDressing.batch()
## keeps them): its BatchPoses (each piece's transform in the batch's frame), "colours", "box" (the batch's bounds, SightLand),
## its BarrierFacts (accent, side, door, growth, and "lifts": how far over the ground Placement stood each piece, what
## placement_contract_smoke and borders_smoke check) and the meta a piece carried: "opaque_material" (the window's fade swaps
## the material, Chamber). Rock that stands as land (ROCK_ACCENTS) is marked SightLand, so the camera is kept out of it
## (MAPEDIT.12, OrbitRig.rock, tests/camera_keep_out_smoke.gd). A batch is made in the order its first piece came, so two
## builds of a side give the same nodes (contracts 4 and 7 of docs/current/world-streaming.md).

## The accents that are rock standing as land: the camera keeps out of them (SightLand). A hedge, trees and reeds are growth,
## a fence is open, a wall fragment is low and built; the line of sight may pass them as it passes a prop.
const ROCK_ACCENTS: Array[String] = ["rocks", "lip", "cairns"]

## The node the batches stand under (a side's frame or its BorderAccents), and the side.
var holder: Node3D
var side: int
## Where the batches stand instead of under the holder: the window's edge layer, under the edge's key, laid by room `edge_view`
## (EdgeLayer.adopt(), FEAT.91 package 11, FEAT.132): moved there once made, at the holder's frame, and only where any piece stands, so
## a side that lays nothing never takes the edge from the room that laid it; null: under the holder.
var edge_layer: EdgeLayer = null
var edge_key: String = ""
var edge_view: MapRoomView = null
## A barrier of growth (RoomBorders._plan_growth(), FEAT.91 package 4): every batch's BarrierFacts says so.
var growth: bool = false
## How a piece casts shadows (add()): as its accent says (SHADOW_DEFAULT: the "trees" accent as trees, DrawReach.tree(),
## the rest always), as trees do (SHADOW_TREE: the tree-shadow setting), or not at all (SHADOW_NONE: thin wood, low scrub).
const SHADOW_DEFAULT: int = 0
const SHADOW_TREE: int = 1
const SHADOW_NONE: int = 2
## The groups by key (mesh, material, accent, door), in the order their first piece came.
var _keys: Array[String] = []
var _groups: Dictionary = {}

func _init(under: Node3D, of_side: int) -> void:
	LapSpy_barrier_batch.lap("barrier_batch:47")
	holder = under
	LapSpy_barrier_batch.lap("barrier_batch:48")
	side = of_side

## One piece: `mesh` at `place` (in the holder's frame), drawn in `material` times `colour`, stood `lift` over the ground by
## Placement; `accent` and `door` as its metas were; `rock`: rock standing as land (SightLand), by default by its accent; `shadow` how
## it casts shadows (SHADOW_DEFAULT, SHADOW_TREE, SHADOW_NONE).
func add(mesh: Mesh, place: Transform3D, material: ShaderMaterial, colour: Color, lift: float, accent: String, door: bool = false,
		rock: Variant = null, shadow: int = SHADOW_DEFAULT) -> void:
	LapSpy_barrier_batch.lap("barrier_batch:55")
	var land: bool = bool(rock) if rock != null else accent in ROCK_ACCENTS
	LapSpy_barrier_batch.lap("barrier_batch:56")
	var key: String = "%d|%d|%s|%d|%d|%d" % [mesh.get_instance_id(), material.get_instance_id() if material != null else 0, accent, int(door), int(land), shadow]
	LapSpy_barrier_batch.lap("barrier_batch:57")
	if not _groups.has(key):
		LapSpy_barrier_batch.lap("barrier_batch:58")
		_keys.append(key)
		LapSpy_barrier_batch.lap("barrier_batch:59")
		_groups[key] = {"mesh": mesh, "material": material, "accent": accent, "door": door, "rock": land, "shadow": shadow,
			"placements": [] as Array[Transform3D], "colours": PackedColorArray(), "lifts": PackedFloat32Array()}
	LapSpy_barrier_batch.lap("barrier_batch:61")
	var group: Dictionary = _groups[key]
	LapSpy_barrier_batch.lap("barrier_batch:62")
	(group["placements"] as Array[Transform3D]).append(place)
	# (a packed array read out of a Dictionary is a copy: appended to, it is put back)
	LapSpy_barrier_batch.lap("barrier_batch:64")
	var colours: PackedColorArray = group["colours"]
	LapSpy_barrier_batch.lap("barrier_batch:65")
	colours.append(colour)
	LapSpy_barrier_batch.lap("barrier_batch:66")
	group["colours"] = colours
	LapSpy_barrier_batch.lap("barrier_batch:67")
	var lifts: PackedFloat32Array = group["lifts"]
	LapSpy_barrier_batch.lap("barrier_batch:68")
	lifts.append(lift)
	LapSpy_barrier_batch.lap("barrier_batch:69")
	group["lifts"] = lifts

## The batches stand in the window's layer as what room `view` lays along its side on its own (EdgeLayer.own_key(): rim stones, its
## half of a face's dressing), not in the side's copy, which shows for one of the two rooms only (FEAT.132). False where another view
## of the same room holds them (claimed): nothing is to be laid.
func own_edge(view: MapRoomView) -> bool:
	LapSpy_barrier_batch.lap("barrier_batch:75")
	var layer: EdgeLayer = EdgeLayer.of(view) if RoomBorders.edge_layer_on() else null
	LapSpy_barrier_batch.lap("barrier_batch:76")
	if layer == null:
		LapSpy_barrier_batch.lap("barrier_batch:77")
		return true
	LapSpy_barrier_batch.lap("barrier_batch:78")
	return into_edge(layer, EdgeLayer.own_key(view, side), view)

## The batches go to edge `key` of `layer`, laid by `view`'s side (EdgeLayer.adopt()). False where a room before `view` holds the edge
## already (EdgeLayer.taken()): the side claims it, and nothing is to be laid.
func into_edge(layer: EdgeLayer, key: String, view: MapRoomView) -> bool:
	LapSpy_barrier_batch.lap("barrier_batch:83")
	if layer.taken(key, view, side):
		LapSpy_barrier_batch.lap("barrier_batch:84")
		layer.claim(key, view, side)
		LapSpy_barrier_batch.lap("barrier_batch:85")
		return false
	LapSpy_barrier_batch.lap("barrier_batch:86")
	edge_layer = layer
	LapSpy_barrier_batch.lap("barrier_batch:87")
	edge_key = key
	LapSpy_barrier_batch.lap("barrier_batch:88")
	edge_view = view
	LapSpy_barrier_batch.lap("barrier_batch:89")
	return true

## The batches go to edge `key` of `layer`, laid by `view`'s side, whoever holds it now: commit() hands them to EdgeLayer.adopt(),
## which frees them and claims the edge where a room before `view` holds it, and claims nothing where nothing was laid
## (RoomBorders.lay_plan(): a side's fence, hedgerow or inline run, laid in full either way, as both rooms of the edge lay it).
func to_edge(layer: EdgeLayer, key: String, view: MapRoomView) -> void:
	LapSpy_barrier_batch.lap("barrier_batch:95")
	edge_layer = layer
	LapSpy_barrier_batch.lap("barrier_batch:96")
	edge_key = key
	LapSpy_barrier_batch.lap("barrier_batch:97")
	edge_view = view

## How many pieces were added.
func size() -> int:
	LapSpy_barrier_batch.lap("barrier_batch:101")
	var count: int = 0
	LapSpy_barrier_batch.lap("barrier_batch:102")
	for key: String in _keys:
		LapSpy_barrier_batch.lap("barrier_batch:103")
		count += (_groups[key]["placements"] as Array).size()
	LapSpy_barrier_batch.lap("barrier_batch:104")
	return count

## Draws the pieces: a MultiMeshInstance3D a group under the holder, from its child `at` on where given (a side laid later, where
## its batches would have stood: RoomPlans.finish()), else after its children. How many batches were made.
func commit(at: int = -1) -> int:
	LapSpy_barrier_batch.lap("barrier_batch:109")
	var made: Array[Node] = []
	LapSpy_barrier_batch.lap("barrier_batch:110")
	for index: int in range(_keys.size()):
		LapSpy_barrier_batch.lap("barrier_batch:111")
		var group: Dictionary = _groups[_keys[index]]
		LapSpy_barrier_batch.lap("barrier_batch:112")
		var placements: Array[Transform3D] = group["placements"]
		LapSpy_barrier_batch.lap("barrier_batch:113")
		var colours: PackedColorArray = group["colours"]
		LapSpy_barrier_batch.lap("barrier_batch:114")
		var mesh: Mesh = group["mesh"]
		LapSpy_barrier_batch.lap("barrier_batch:115")
		var many := MultiMesh.new()
		LapSpy_barrier_batch.lap("barrier_batch:116")
		many.transform_format = MultiMesh.TRANSFORM_3D
		LapSpy_barrier_batch.lap("barrier_batch:117")
		many.use_colors = true
		LapSpy_barrier_batch.lap("barrier_batch:118")
		many.mesh = mesh
		LapSpy_barrier_batch.lap("barrier_batch:119")
		many.instance_count = placements.size()
		LapSpy_barrier_batch.lap("barrier_batch:120")
		var box := AABB()
		LapSpy_barrier_batch.lap("barrier_batch:121")
		var own: AABB = mesh.get_aabb()
		LapSpy_barrier_batch.lap("barrier_batch:122")
		for i: int in range(placements.size()):
			LapSpy_barrier_batch.lap("barrier_batch:123")
			many.set_instance_transform(i, placements[i])
			LapSpy_barrier_batch.lap("barrier_batch:124")
			many.set_instance_color(i, colours[i])
			LapSpy_barrier_batch.lap("barrier_batch:125")
			var one: AABB = placements[i] * own
			LapSpy_barrier_batch.lap("barrier_batch:126")
			box = one if i == 0 else box.merge(one)
		LapSpy_barrier_batch.lap("barrier_batch:127")
		var accent: String = group["accent"]
		LapSpy_barrier_batch.lap("barrier_batch:128")
		var node: MultiMeshInstance3D = DrawReach.batch(many, FarLevels.bias_of(placements))
		LapSpy_barrier_batch.lap("barrier_batch:129")
		node.name = "Barrier%d_%s_%d" % [side, accent, index]
		LapSpy_barrier_batch.lap("barrier_batch:130")
		var material: ShaderMaterial = group["material"]
		LapSpy_barrier_batch.lap("barrier_batch:131")
		if material != null:
			LapSpy_barrier_batch.lap("barrier_batch:132")
			node.material_override = material
			LapSpy_barrier_batch.lap("barrier_batch:133")
			node.set_meta("opaque_material", material)
		else:
			LapSpy_barrier_batch.lap("barrier_batch:135")
			node.set_meta("fade_hides", true)
		LapSpy_barrier_batch.lap("barrier_batch:136")
		var facts := BarrierFacts.new()
		LapSpy_barrier_batch.lap("barrier_batch:137")
		facts.accent = accent
		LapSpy_barrier_batch.lap("barrier_batch:138")
		facts.side = side
		LapSpy_barrier_batch.lap("barrier_batch:139")
		facts.door = bool(group["door"])
		LapSpy_barrier_batch.lap("barrier_batch:140")
		facts.growth = growth
		LapSpy_barrier_batch.lap("barrier_batch:141")
		facts.lifts = group["lifts"]
		LapSpy_barrier_batch.lap("barrier_batch:142")
		node.set_meta(BarrierFacts.META, facts)
		LapSpy_barrier_batch.lap("barrier_batch:143")
		BatchPoses.keep(node, placements)
		LapSpy_barrier_batch.lap("barrier_batch:144")
		node.set_meta("colours", colours)
		LapSpy_barrier_batch.lap("barrier_batch:145")
		node.set_meta("box", box)
		LapSpy_barrier_batch.lap("barrier_batch:146")
		if bool(group["rock"]):
			LapSpy_barrier_batch.lap("barrier_batch:147")
			SightLand.mark(node)
		LapSpy_barrier_batch.lap("barrier_batch:148")
		var shadow: int = group["shadow"]
		LapSpy_barrier_batch.lap("barrier_batch:149")
		if shadow == SHADOW_NONE:
			LapSpy_barrier_batch.lap("barrier_batch:150")
			DrawReach.none(node)
		elif shadow == SHADOW_TREE or accent == "trees":
			LapSpy_barrier_batch.lap("barrier_batch:152")
			DrawReach.tree(node)
		LapSpy_barrier_batch.lap("barrier_batch:153")
		holder.add_child(node)
		LapSpy_barrier_batch.lap("barrier_batch:154")
		made.append(node)
		LapSpy_barrier_batch.lap("barrier_batch:155")
		if at >= 0 and edge_layer == null:
			LapSpy_barrier_batch.lap("barrier_batch:156")
			holder.move_child(node, mini(at + index, holder.get_child_count() - 1))
	LapSpy_barrier_batch.lap("barrier_batch:157")
	if edge_layer != null and is_instance_valid(edge_view):
		LapSpy_barrier_batch.lap("barrier_batch:158")
		edge_layer.adopt(edge_key, edge_view, side, holder, made)
		LapSpy_barrier_batch.lap("barrier_batch:159")
		return 0
	LapSpy_barrier_batch.lap("barrier_batch:160")
	return _keys.size()

## Every piece of the batches under `root`, for the checks that read the pieces one by one: [{"batch": the batch, "place": the
## piece's transform in the batch's frame, "lift": its lift, "accent", "side", "door"}].
## A room's edges in the window's edge layer (EdgeLayer, FEAT.91 package 11) count as its: those it built ("own" true, its side) and
## those the room across built that it claimed ("own" false, by the side it claimed: they stand in the other room's cell).
static func pieces_under(root: Node) -> Array[Dictionary]:
	LapSpy_barrier_batch.lap("barrier_batch:167")
	var found: Array[Dictionary] = []
	LapSpy_barrier_batch.lap("barrier_batch:168")
	_pieces_of(root, found, -1, true)
	LapSpy_barrier_batch.lap("barrier_batch:169")
	var layer: EdgeLayer = root.get("edge_layer") as EdgeLayer
	LapSpy_barrier_batch.lap("barrier_batch:170")
	if layer != null and is_instance_valid(layer):
		LapSpy_barrier_batch.lap("barrier_batch:171")
		for claim: Array in layer.claimed_by(root):
			LapSpy_barrier_batch.lap("barrier_batch:172")
			_pieces_of(claim[0], found, -1 if bool(claim[2]) else int(claim[1]), bool(claim[2]))
	LapSpy_barrier_batch.lap("barrier_batch:173")
	return found

static func _pieces_of(root: Node, found: Array[Dictionary], side: int, own: bool) -> void:
	LapSpy_barrier_batch.lap("barrier_batch:176")
	for node: Node in root.find_children("*", "MultiMeshInstance3D", true, false):
		LapSpy_barrier_batch.lap("barrier_batch:177")
		var facts: BarrierFacts = BarrierFacts.of(node)
		LapSpy_barrier_batch.lap("barrier_batch:178")
		if facts == null:
			LapSpy_barrier_batch.lap("barrier_batch:179")
			continue
		LapSpy_barrier_batch.lap("barrier_batch:180")
		var placements: Array = BatchPoses.of(node)
		LapSpy_barrier_batch.lap("barrier_batch:181")
		var lifts: PackedFloat32Array = facts.lifts
		LapSpy_barrier_batch.lap("barrier_batch:182")
		for i: int in range(placements.size()):
			LapSpy_barrier_batch.lap("barrier_batch:183")
			found.append({"batch": node, "place": placements[i], "lift": lifts[i] if i < lifts.size() else 0.0,
				"accent": facts.accent, "side": side if side >= 0 else facts.side,
				"door": facts.door, "growth": facts.growth, "own": own})
