class_name FaceDressing
extends RefCounted
## What grows and lies along a soft face of the land (FEAT.91 package 8; the user, 2026-10-25, on two photos of an eroded river
## cut bank and chalk sea cliffs: "Hollows, undercuts, hanging roots and scree ... This is almost the biggest win there"; the
## photos of 2026-10-23: pines on top, grass and bushes at the foot). A closed side that is a cliff is bordered by its face
## (RoomBorders.cliff_side()); where the bake calls that face clay, sandstone, a cut bank or chalk (bake/planes/face_kinds.py,
## heights.json `faces`), the room on top stands bushes, tufts and, on sandstone, a pine or two back from the crest, and the room
## at the foot its apron: scree on sandstone, a slump of stones and bushes on clay, pale shingle on chalk, grass and reeds by a cut
## bank. Grey rock and ice keep their bare faces, as before. Each room dresses its own half of the edge (its top or its foot), so
## a shared edge is dressed once, by both rooms together; drawn through BarrierBatch, one MultiMesh a mesh, nothing on the cell
## line (BorderSite.off_the_lines()), nothing on the face itself (RoomBorders.on_a_face()), nothing where a way leaves or the room
## keeps clear. Barrier detail "light" (GraphicsSettings.live_barrier_detail(), Auto on Mobile and Compatibility): half the
## pieces and no tufts.
##
## plan() is the rule as data (a test reads it); dress() lays it out in a room.

## The families dressed (HeightStory.FAMILY_OF_LETTER names all of them).
const DRESSED: Array[String] = ["clay", "sandstone", "bank", "chalk"]
## How the high room's land must stand over the low room's across the side for this room to be the face's top (and under it
## to be its foot), at the side's middle.
const TOP_LEAST: float = 1.0
## How far in from the cell line a piece stands (least, most), before it steps further in off the face.
const DEPTH := Vector2(1.6, 3.6)
const FACE_STEP: float = 0.4
const FACE_IN_MOST: float = 3.2
const ALONG_END: float = 7.0
const PLAN: Dictionary = {
	"clay": {
		"top": [["bush", "shrubs", Vector2i(3, 5), Vector2(0.9, 1.6), "green"], ["tuft", "tufts", Vector2i(4, 6), Vector2(0.4, 0.8), "green"]],
		"foot": [["bush", "shrubs", Vector2i(2, 3), Vector2(0.8, 1.4), "green"], ["stone", "stones", Vector2i(3, 4), Vector2(0.3, 0.7), "clay"],
			["tuft", "tufts", Vector2i(3, 5), Vector2(0.4, 0.8), "green"]],
	},
	"sandstone": {
		"top": [["pine", "pines", Vector2i(1, 2), "face_pine", "green"], ["bush", "shrubs", Vector2i(2, 4), Vector2(0.9, 1.6), "green"],
			["tuft", "tufts", Vector2i(3, 4), Vector2(0.4, 0.8), "green"]],
		"foot": [["stone", "scree", Vector2i(5, 8), Vector2(0.3, 0.9), "sandstone"], ["bush", "shrubs", Vector2i(1, 2), Vector2(0.8, 1.3), "green"],
			["tuft", "tufts", Vector2i(3, 4), Vector2(0.4, 0.8), "green"]],
	},
	"bank": {
		"top": [["tuft", "tufts", Vector2i(6, 8), Vector2(0.5, 0.9), "green"], ["bush", "shrubs", Vector2i(2, 3), Vector2(0.9, 1.5), "green"]],
		"foot": [["reed", "reeds", Vector2i(3, 5), Vector2(0.6, 1.0), "green"], ["tuft", "tufts", Vector2i(2, 4), Vector2(0.4, 0.7), "green"]],
	},
	"chalk": {
		"top": [["tuft", "tufts", Vector2i(5, 7), Vector2(0.4, 0.7), "green"], ["bush", "shrubs", Vector2i(1, 2), Vector2(0.7, 1.1), "green"]],
		"foot": [["stone", "shingle", Vector2i(8, 12), Vector2(0.2, 0.5), "chalk"], ["stone", "scree", Vector2i(2, 3), Vector2(0.4, 0.8), "chalk"]],
	},
}
## The stones' tones by family (times the piece's shade): ochre scree, brown clay, pale chalk; the growth as it is.
const TONES: Dictionary = {
	"green": Color.WHITE,
	"clay": Color(0.86, 0.74, 0.6),
	"sandstone": Color(1.0, 0.78, 0.56),
	"chalk": Color(1.1, 1.1, 1.06),
}
## The pools of the layers.
const POOLS: Dictionary = {
	"shrubs": ["plant", "bush", "bush_large", "bush_small"],
	"tufts": ["grass", "grass_large", "grass_leafs", "fern"],
	"stones": ["rock_small", "rock_small_a", "rock_flat", "cobble_a", "stones"],
	"scree": ["scree", "rock_flat", "rock_small_flat", "slab", "rock_small_c", "cathead_a"],
	"shingle": ["pebble_a", "pebble_b", "pebble_c", "pebble_d", "pebble_e", "pebble_h", "cobble_a"],
	"reeds": [NatureKit.SHORT_REED],
}

## A room's face side `side` (0..3) as the bake wrote it: {"family", "variant"}, or {} where the side is no face of the bake's.
static func face_of(story: HeightStory, id: String, side: int) -> Dictionary:
	if story == null:
		return {}
	return face_in(story.baked(id), side)

## A side's face in a baked room entry (heights.json `faces`, "nB2wS0"): {"family", "variant"}, or {}.
static func face_in(entry: Dictionary, side: int) -> Dictionary:
	var found: Dictionary = HeightStory.side_in(entry, side)
	if int(found["variant"]) < 0:
		return {}
	return {"family": found["family"], "variant": found["variant"]}

## The pieces of a face's dressing as data: [{"layer", "pool", "along", "depth", "tall", "tone", "pick", "turn"}], `along` from the side's
## middle (-ALONG_END..ALONG_END, the same way in both rooms of the edge), `depth` in from the cell line, for `family` and `variant` on
## `place` ("top" or "foot"), seeded by `key` (the edge's), `light` the light barrier detail. Uneven along the side: each piece's
## slot drawn at random, never a row.
static func plan(family: String, variant: int, place: String, key: String, light: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not PLAN.has(family):
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = (key + ":face:" + place).hash()
	for layer: Array in PLAN[family][place]:
		var name: String = layer[0]
		if light and name == "tuft":
			continue
		var count: Vector2i = layer[2]
		# the variant leans the count: fewer on 0, more on 3 (root density's cousin on top: how grown the lip is)
		var n: int = count.x + int(round(float(count.y - count.x) * float(variant) / 3.0))
		if light:
			n = maxi(1, ceili(n * 0.5))
		var tall: Vector2 = TreeHeights.span(str(layer[3])) if layer[3] is String else layer[3]
		for k: int in range(n):
			var along: float = rng.randf_range(-ALONG_END, ALONG_END)
			var depth: float = rng.randf_range(DEPTH.x, DEPTH.y) + (0.6 if name in ["pine", "bush"] and place == "top" else 0.0)
			out.append({"layer": name, "pool": layer[1], "along": along, "depth": depth, "tall": rng.randf_range(tall.x, tall.y),
				"tone": layer[4], "pick": rng.randf(), "turn": rng.randf_range(0.0, TAU), "shade": rng.randi() % 5})
	return out

## Whether this room is the face's top (true) or its foot (false) across `side`, or neither (null): the land a little inside the side
## against a little across it, at the side's middle.
static func top_or_foot(ground: Callable, normal: Vector3, line: Vector3) -> Variant:
	var inside: float = float(ground.call(line - normal * 1.5))
	var across: float = float(ground.call(line + normal * 2.5))
	if inside - across >= TOP_LEAST:
		return true
	if across - inside >= TOP_LEAST:
		return false
	return null

## The pool a plan's layer draws from, as here.
static func pool_of(view: MapRoomView, name: String) -> Array[String]:
	var listed: Array[String] = []
	if name == "pines":
		listed.assign(NatureKit.TREES["tree_conifer"])
		listed = NatureKit.trial_swap_pool(NatureKit.trial_looks(), listed)
	else:
		listed.assign(POOLS.get(name, []))
	return NatureKit.present(listed)

## The dressing of a room's face side `side` (RoomBorders.build_land_border(), a cliff side: no other border stands there), in the
## room's frame (RoomBorders.border_holder()). Nothing where the bake wrote no soft face there. How many pieces stood.
static func dress(view: MapRoomView, surface: Node3D, side: int, plane: Vector3) -> int:
	if view.room_build == null:
		return 0
	var face: Dictionary = face_of(view.room_build.catalogue.layout.story, view.id, side)
	if face.is_empty() or not str(face["family"]) in DRESSED:
		return 0
	var holder: Node3D = RoomBorders.border_holder(view, surface)
	var ground: Callable = Placement.under_ground(view, holder)
	var normal: Vector3 = view.normals[side]
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	var along_dir: Vector3 = tangent * (tangent.x + tangent.z)
	var line: Vector3 = normal * Grid.SIZE * 0.5
	var top: Variant = top_or_foot(ground, normal, line)
	if top == null:
		return 0
	# The terrains whose room is water (terrain_kinds.json water_and_under): no apron at a face's foot there (the water is its foot).
	if not bool(top) and view.terrain in Vocab.terrain("water_and_under"):
		return 0
	var cover: Vector2 = RoomBorders.side_cover(view, surface, side, plane)
	var light: bool = GraphicsSettings.live_barrier_detail() == "light"
	var key: String = view.edge_key(side)
	# the side read as a BorderSite (package 13): its frame, what the room keeps clear, its ways' spans; laid on the main thread
	var site: BorderSite = RoomBorders.border_site(view, holder, side, line, "face", key, false, cover, ground)
	var node := Node3D.new()
	var stood: int = 0
	for piece: Dictionary in plan(str(face["family"]), int(face["variant"]), "top" if bool(top) else "foot", key, light):
		var along: float = piece["along"]
		if along < cover.x or along > cover.y or RoomTrees.spans_hold(site.kept, along):
			continue
		var pool: Array[String] = pool_of(view, str(piece["pool"]))
		if pool.is_empty():
			continue
		var name: String = pool[int(float(piece["pick"]) * pool.size()) % pool.size()]
		var mesh: Mesh = NatureMeshes.mesh(name)
		if mesh == null:
			continue
		RoomBorders.scratch(node)
		var s: float = NatureKit.scale_for(name, float(piece["tall"]))
		var reach: float = NatureMeshes.drawn_radius_of(name) * s
		node.scale = Vector3.ONE * s
		node.rotation = Vector3(0.0, float(piece["turn"]), 0.0)
		var depth: float = piece["depth"]
		node.position = site.off_the_lines(line - normal * depth + along_dir * along, reach, DEPTH.x)
		# off the face, in toward the room: a piece astride a cut would hang half in the air, one the face rises through stand stuck on
		# it (RoomBorders.against_a_face(), FIX.299)
		var tall: float = NatureKit.height_of(name) * s
		var further: float = 0.0
		while (RoomBorders.on_a_face(ground, node.position) or RoomBorders.against_a_face(ground, node.position, reach, tall)) \
				and further < FACE_IN_MOST:
			further += FACE_STEP
			node.position = site.off_the_lines(line - normal * (depth + further) + along_dir * along, reach, DEPTH.x)
		if RoomBorders.on_a_face(ground, node.position) or RoomBorders.against_a_face(ground, node.position, reach, tall) \
				or site.in_kept_clear(node.position, reach + RoomBorders.ACCENT_CLEAR):
			continue
		var layer: String = piece["layer"]
		var where: Placement.Spot = Placement.spot(ground, Vector2.INF, -0.25 * NatureKit.height_of(name) * s if layer == "stone" else -0.05)
		where.lean = layer == "stone"
		Placement.place(node, where, Placement.Footing.SLOPE)
		var shadow: int = BarrierBatch.SHADOW_TREE if layer == "pine" else BarrierBatch.SHADOW_NONE
		var placed: Dictionary = node.get_meta(Placement.META, {})
		site.add(mesh, node.transform, int(piece["shade"]), TONES[str(piece["tone"])], float(placed.get("lift", 0.0)), "face_" + layer, false,
			false, shadow)
		stood += 1
	node.free()
	site.stood = stood
	site.planned = true
	# Each room's half its own in the window's layer (EdgeLayer.own_key(), FEAT.132): both halves show, whichever copy of the side does.
	var layer: EdgeLayer = EdgeLayer.of(view) if RoomBorders.edge_layer_on() else null
	if layer != null:
		site.edge_layer = layer
		site.edge_key = EdgeLayer.own_key(view, side)
	RoomBorders.lay_border(view, holder, site)
	return stood

## A face's column (build_cliff(), lay_face()) held back to the side's line where a great gate stands against it
## (`hold`, MapRoomView.gate_hold()): its rock, its toe and its scree stood out from the line into the room across, up to 2.3 in front
## of the gate's façade and doors (Ground/Side2/Face/Rock of On the Slopes of a Rising Ridge, 16435), so the gate stood
## half buried and could not sit deeper in the mountain: "the amount of rock around should be reduced, gate deepened
## inside and down" (the user, 2026-10-15, MAPEDIT.13). Behind the gate, under its top, the rock stands on the line, where
## the gate's own rock covers it; past its width and over its top it eases back out as it was, so no stretch the eye
## meets stands on the cell's line. `plane` is a point of the line, `toward` the way to the lower side.
static func held_back(column: Array[Vector3], plane: Vector3, toward: Vector3, side: int, hold: Vector3) -> Array[Vector3]:
	var result: Array[Vector3] = []
	for point: Vector3 in column:
		var along: float = point.z if side % 2 == 0 else point.x
		var held: float = (1.0 - smoothstep(hold.y, hold.y + GATE_HOLD_EASE, absf(along - hold.x))) \
			* (1.0 - smoothstep(hold.z - GATE_HOLD_TOP, hold.z + 0.5, point.y))
		var out: float = (point - plane).dot(toward)
		result.append(point - toward * out * held if out > 0.0 and held > 0.0 else point)
	return result

## How far either side of a hand-sized gate's middle, along a face, the face is held back past the gate's width, in
## metres (held_back()), and how far under the gate's top it begins to stand out again.
const GATE_HOLD_EASE: float = 1.2
const GATE_HOLD_TOP: float = 1.0

static func stairs_at(catalogue: MapCatalogue, id: String, side: int) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var rows: Dictionary = WayRecords.sides(catalogue)
	var ways: BakedEdges = BakedEdges.of(catalogue)
	for pair: Variant in WayRecords.sides_of(catalogue, id):
		var face: Dictionary = TypedRead.dict(TypedRead.dict(TypedRead.dict(rows, str((pair as Array)[0])), "faces"), str((pair as Array)[1]))
		var window: Dictionary = TypedRead.dict(face, "window")
		if MapLayout.HORIZONTAL.find(str(face.get("dir", ""))) != side or TypedRead.text(face, "stands").is_empty() or TypedRead.flag(face, "secret") \
				or not window.has("at") or not window.has("width"):
			continue
		found.append(Vector3(MapRoomView.opening_centre(catalogue.layout, SidePieces.of(ways), ways, id, id, side, window), float(window["width"]) * 0.5, 0.0))
	return found

static func on_stair(stairs: Array[Vector3], along: float, half: float) -> bool:
	return stairs.any(func(stair: Vector3) -> bool: return along + half > stair.x and along - half < stair.y)
