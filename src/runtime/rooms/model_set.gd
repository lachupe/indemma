class_name ModelSet
extends RefCounted
## The model set of 2026-11-21 (PERF.35, docs/tasks/backlog/perf/PERF.35.md; data/props/meshy_kits/models-1121.json) where it stands in for
## older pieces and code shapes, in one place: the Nature Kit's and the Quaternius pieces it replaces by name (REPLACED, read by
## NatureKit.entry_of()), the leaf crown every hedge crown is grown from (NatureKit.crown(), BarrierPreload), and the barrier walls, canes
## and fallen log a barrier of growth stands (RoomBorders._plan_growth()). Each falls back to what was there where its model is not installed.

## The pieces the set replaces: each name answers with its model wherever it is asked for (a prop kind's piece, a pool, a hedge's foot), so
## no caller names the old file. The bracken for the fern, the cut stump, the fallen log for both logs, the forest mushrooms, the wildflower
## patch for the three flowers, the wild rose for the flowering bush.
const REPLACED: Dictionary = {
	"fern": "m1121_bracken", "stump": "m1121_stump_cut", "log": "m1121_log_fallen", "log_small": "m1121_log_fallen",
	"mushrooms_tan": "m1121_mushrooms", "mushrooms_red": "m1121_mushrooms",
	"flower_yellow": "m1121_wildflowers", "flower_red": "m1121_wildflowers", "flower_purple": "m1121_wildflowers",
	"bush_flowering": "m1121_wild_rose",
}

## The light level (PERF.34 "Two levels"; Graphics > Trees "light", the laptop preset): each full model drawn as its family's light model
## (data/props/meshy_kits/models-1121-light.json, 512 px, 100 to 900 faces). A model not named here keeps its full model on both levels: the
## tussock, fern, weeds, thistle, mushrooms and wattle gate (their light takes failed), the barrier walls (their light ones are not made yet).
const LIGHT_OF: Dictionary = {
	"trees_1119_broad_oak": "m1121l_tree_broadleaf", "trees_1119_beech": "m1121l_tree_broadleaf", "trees_1119_elm": "m1121l_tree_broadleaf",
	"m1121_ash": "m1121l_tree_broadleaf", "trees_1119_ancient_giant": "m1121l_tree_ancient_giant", "m1121_mirkwood_oak": "m1121l_tree_ancient_giant",
	"trees_1119_pine": "m1121l_tree_pine", "trees_1119_fir": "m1121l_tree_fir", "m1121_young_fir": "m1121l_tree_fir",
	"trees_1119_birch": "m1121l_tree_slender", "m1121_poplar": "m1121l_tree_slender", "trees_1119_willow": "m1121l_tree_willow",
	"trees_1119_holly": "m1121l_tree_round_dark", "m1121_yew": "m1121l_tree_round_dark", "trees_1119_mallorn": "m1121l_tree_mallorn",
	"m1121_dead_spreading": "m1121l_tree_dead_spreading", "m1121_dead_leaning": "m1121l_tree_dead_spreading",
	"m1121_dead_tall": "m1121l_tree_dead_tall", "m1121_dead_snag": "m1121l_tree_dead_tall", "m1121_young_broadleaf": "m1121l_tree_young",
	"m1121_thicket_dense": "m1121l_thicket", "m1121_thicket_open": "m1121l_thicket", "m1121_leaf_crown": "m1121l_leaf_crown",
	"m1121_wildflowers": "m1121l_flower_patch", "m1121_clover": "m1121l_flower_patch",
	"m1121_wild_rose": "m1121l_bush", "m1121_blackthorn": "m1121l_bush", "m1121_hawthorn": "m1121l_bush",
	"m1121_stump_cut": "m1121l_stump", "m1121_stump_splintered": "m1121l_stump", "m1121_log_fallen": "m1121l_log",
	"m1121_boulder": "m1121l_boulder", "m1121_rock_slab": "m1121l_boulder", "m1121_rock_angular": "m1121l_rock_angular",
	"m1121_scree": "m1121l_rock_angular", "m1121_stones": "m1121l_stones",
	"m1121_fence_split_rail": "m1121l_fence_split_rail", "m1121_fence_wattle": "m1121l_fence_wattle",
	"m1121_gate_field": "m1121l_gate_field", "m1121_gate_palisade": "m1121l_gate_palisade",
}

## Whether the light level is chosen (Graphics > Trees, GraphicsSettings.live_tree_kit()).
static func light() -> bool:
	return GraphicsSettings.live_tree_kit() == "light"

## The entry `piece` is drawn with where the set answers for it, else {}: the model REPLACED names, as the level draws it (LIGHT_OF on
## the light level), where installed. NatureKit.entry_of() asks first, so every caller draws the level's model under the piece's own name.
static func entry(piece: String) -> Dictionary:
	var name: String = REPLACED.get(piece, piece)
	if light() and LIGHT_OF.has(name) and NatureKit.imported_pieces().has(LIGHT_OF[name]):
		name = LIGHT_OF[name]
	return {} if name == piece else NatureKit.imported_pieces().get(name, {})

## The leaf crown: every crown a hedgerow's masses are grown from (NatureKit.HEDGE_CROWNS), in place of the Nature Kit trees' leaves, each
## fitted as wide as the tree it stands for (crown_width()), so the masses keep the parts' places and sizes they were written for; and the
## crown of a tree room's clumps (TreeLeaves.crown()).
const LEAF_CROWN: String = "m1121_leaf_crown"

## The piece a crown of `piece` is made from: LEAF_CROWN for one of HEDGE_CROWNS where it is installed, else `piece`.
static func crown_source(piece: String) -> String:
	return LEAF_CROWN if piece in NatureKit.HEDGE_CROWNS and NatureKit.has(LEAF_CROWN) else piece

## How wide the crown of `piece` is drawn when it is made from LEAF_CROWN (crown_source()): the tree's own width; 0 for a tree's own leaves.
static func crown_width(piece: String) -> float:
	return NatureKit.width_of(piece) if crown_source(piece) != piece else 0.0

## The crown of `piece` made of `whole` (the mesh of crown_source()): LEAF_CROWN's first surface standing on the origin, scaled evenly to
## crown_width(), or the tree's own leaves (NatureKit.crown_of()). Thread-safe (BarrierPreload).
static func crown_of(whole: Mesh, piece: String) -> Mesh:
	var width: float = crown_width(piece)
	if width <= 0.0 or whole.get_surface_count() == 0:
		return NatureKit.crown_of(whole)
	var arrays: Array = GpuReadback.arrays(whole, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var box := AABB(points[0], Vector3.ZERO)
	for point: Vector3 in points:
		box = box.expand(point)
	var fit: float = width / maxf(maxf(box.size.x, box.size.z), 0.001)
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for i: int in range(points.size()):
		points[i] = (points[i] - foot) * fit
	arrays[Mesh.ARRAY_VERTEX] = points
	var own := ArrayMesh.new()
	GpuReadback.add_surface(own, whole.surface_get_primitive_type(0), arrays)
	own.surface_set_material(0, whole.surface_get_material(0))
	return own

## A barrier of growth's models: its stems and snags are the hawthorn hedge or the tangled undergrowth, one or the other by the piece's pick,
## its brambles the bramble wall's low row of canes, its fallen trunks the fallen log; each upright, turned along the side a little either way
## and scaled a little (as the thicket is, never tiled end to end), overlapping where the plan's pieces crowd. GrowthStems' shapes where a
## model is not installed.
const GROWTH_STEMS: Array[String] = ["m1121_barrier_thorn_hedge", "m1121_barrier_undergrowth"]
const GROWTH_BRAMBLE: String = "m1121_barrier_bramble"
const GROWTH_LOG: String = "m1121_log_fallen"
## How tall a wall model stands for a stem of length `size`: this share of it, within WALL_TALL; a bramble row BRAMBLE_RISE times its size,
## within BRAMBLE_TALL; how far either way of the side's line a model turns.
const WALL_SHARE: float = 0.65
const WALL_TALL := Vector2(2.2, 3.2)
const BRAMBLE_RISE: float = 1.3
const BRAMBLE_TALL := Vector2(1.2, 2.2)
const WALL_TURN: float = 0.35

## Puts the barrier's models into `site`'s meshes ("model:" and the piece), those installed.
static func add_growth(site: BorderSite) -> void:
	for model: String in GROWTH_STEMS + [GROWTH_BRAMBLE, GROWTH_LOG]:
		if NatureKit.has(model):
			site.meshes["model:" + model] = NatureKit.mesh(model)

## The model a barrier's piece of `layer` is drawn with (add_growth()), null for a layer with none or where it is not installed.
static func growth_mesh(site: BorderSite, layer: String, pick: float) -> Mesh:
	match layer:
		"stem", "snag":
			return site.mesh("model:" + GROWTH_STEMS[int(pick * 997.0) % GROWTH_STEMS.size()])
		"bramble":
			return site.mesh("model:" + GROWTH_BRAMBLE)
		"log":
			return site.mesh("model:" + GROWTH_LOG)
	return null

## The basis of model `model` for a barrier's piece of `layer`, `size` and `pick`, its side's line turned `line_turn`; a log along its fall
## `dir` (the room's frame), lying on the ground, as long as the plan's trunk.
static func growth_basis(model: Mesh, layer: String, size: float, pick: float, line_turn: float, dir: Vector3) -> Basis:
	var box: AABB = model.get_aabb()
	var crosswise: float = PI * 0.5 if box.size.z > box.size.x else 0.0   # the model's long side onto the line
	if layer == "log":
		return Basis(Vector3.UP, atan2(-dir.z, dir.x) + crosswise).scaled(Vector3.ONE * size / maxf(maxf(box.size.x, box.size.z), 0.01))
	var tall: float = clampf(size * BRAMBLE_RISE, BRAMBLE_TALL.x, BRAMBLE_TALL.y) if layer == "bramble" \
		else clampf(size * WALL_SHARE, WALL_TALL.x, WALL_TALL.y)
	var wobble: float = (pick - 0.5) * 2.0 * WALL_TURN + (PI if fmod(pick * 7.0, 1.0) < 0.5 else 0.0)
	return Basis(Vector3.UP, line_turn + wobble + crosswise).scaled(Vector3.ONE * tall / maxf(box.size.y, 0.01))
