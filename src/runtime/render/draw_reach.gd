class_name DrawReach
extends RefCounted

# The one owner of how far a drawn piece is drawn (its visibility range) and whether, and how far, it casts the sun's
# shadow (PERF.40 and PERF.41, with PERF.4 and PERF.5 folded in; docs/perf/hlod-lod-study.md). No other script in
# src/ sets a GeometryInstance3D's visibility_range_* or cast_shadow: docs/contracts/facts.json row `draw.reach`
# forbids it (tests/test_fact_owners.py).
#
# The rules:
#   - By size and the Graphics preset (the small-prop detail row: near, normal, far). A decorative piece stops being
#     drawn where it would stand under PIXELS[detail] pixels tall (reach_of()); a piece so big that this lies past
#     MOST has no end (the window's own reach ends it). A piece under SHADOW_LEAST casts no shadow at all.
#   - Measured from the BODY, following the zoom. Godot measures a visibility range from the CAMERA, and the
#     third-person camera stands farther back the more it is zoomed out (FIX.552: whole woods went as the camera drew
#     back). So a range set here is the piece's reach from the body plus eye(), the camera's distance to the body,
#     and follow() sets every such range again when that distance changes by STEP (MapLighting.frame(), each frame,
#     does nothing until it does). In first person the eye is the body and the reach is the reach.
#   - Fade DISABLED with a margin as hysteresis (no transparent-path cost), SELF only for the small near pieces of a
#     prop (small()), where a pop would be seen.
#   - Trees (tree()): their shadow by the Tree shadows row. "all": the tree casts it (the sun's reach,
#     MapLighting.shadow_reach(), ends it; PERF.41 measured that cutting far tree casters or drawing them coarser into
#     the shadow map gains nothing: the cost is the trees near the body, drawn into each of the sun's cascades).
#     "near": the tree does not, a shadow-only twin sharing its mesh or MultiMesh does, ending TREE_SHADOW_NEAR from
#     the body, following the zoom (before PERF.41 it ended 48 from the CAMERA, and from zoom 30 on no tree cast).
#   - Not decorative, never ranged by size: exits and their arrows, entrances, figures, labels, landmarks (the
#     distance dial owns their size). What those set goes through none(), put_back(), camera_end() and no_end(), so
#     the writes are here too and nothing else in src/ touches the fields.
#
# Numbers in this file only: the per-file ranges they replace (PropDetail.DISTANCES, NatureKit.TREE_SHADOW_NEAR (48 from the camera) and the
# trial's kit-tree ranges, SideDraw.SMALL_RANGE, TerrainDressing's 60, CoverClutter's camera range, SurroundCover's
# TUFT_EYE_FAR range) were deleted.

## Nodes whose range follows the zoom (follow()); each keeps its reach from the body under META_REACH.
const GROUP: StringName = &"draw_reach"
const META_REACH: StringName = &"draw_reach"
## Pixels per unit of height at a distance of one unit: the cameras' 40 degree field of view on 1080 rows
## (540 / tan(20 degrees)). At a wider window the cut is the same share of the screen.
const FOCAL: float = 1483.6
## Below this many pixels tall a decorative piece is not drawn, by the small-prop detail row (the presets: laptop near,
## balanced normal, full far). A 0.4 m book ends 25 / 49 / 74 units from the body; with the play framing's camera 29
## back that is about the 45 / 70 / 110 m the props had before from the camera.
const PIXELS: Dictionary[String, float] = {"near": 24.0, "normal": 12.0, "far": 8.0}
## A reach past this (units from the body) is no end: the window builds rooms in detail to 128 units (MapWindow).
const MOST: float = 128.0
## The margin of a range end (hysteresis, no fade), and of a small piece's fade (SELF).
const MARGIN: float = 8.0
const FADE_MARGIN: float = 15.0
## A piece no bigger than this every way casts no shadow (a pot's shadow is a few pixels under it: the user,
## 2026-10-02, "small props only" stop casting).
const SHADOW_LEAST: float = 0.4
## The zoom's change that sets the ranges again (follow()).
const STEP: float = 4.0
## The camera's distance to the body until MapLighting first says (the play framing: zoom 21, 1.37 times it).
const EYE_DEFAULT: float = 29.0
## Tree shadows "near" (GraphicsSettings.live_tree_shadows()): how far from the body a tree's shadow twin casts: the
## character's room and those beside it.
const TREE_SHADOW_NEAR: float = 20.0
## The name of a tree's shadow twin (tree()).
const TREE_SHADOW_TWIN: String = "TreeShadow"
const LOD_PIXELS: Dictionary[String, float] = {"near": 2.0, "normal": 1.0, "far": 1.0}
const WINDOW_CELLS: Dictionary[String, int] = {"near": 5, "normal": 8, "far": 8}
const WHOLE_STOREY: Dictionary[String, bool] = {"near": false, "normal": true, "far": true}
const FAR_CELLS: Dictionary[String, int] = {"near": 7, "normal": 12, "far": 15}
const FAR_CELLS_EYES: Dictionary[String, int] = {"near": 6, "normal": 10, "far": 15}
const FAR_BIAS: Dictionary[String, float] = {"near": 0.25, "normal": 0.5, "far": 1.0}
const GROUP_FAR: StringName = &"far_ring"
const GROUP_FAR_NEW: StringName = &"far_ring_new"
const META_OWN_BIAS: StringName = &"far_ring_own_bias"
const META_PLAN: StringName = &"far_ring_plan"
const META_SQUARE: StringName = &"far_ring_square"
const META_BIAS_LAID: StringName = &"far_ring_bias"
const META_REACH_EYES: StringName = &"draw_reach_eyes"
const META_IN_EYES: StringName = &"draw_reach_in_eyes"

## The camera's distance to the body that the ranges in GROUP were last set for (eye()): kept on the root viewport, which
## is what the camera draws, written by follow() on the main thread only.
const META_EYE: StringName = &"draw_reach_eye"

# --- The rules -------------------------------------------------------------------------------------------------------

## The detail word in force: `detail` where it is one, else the Graphics dialog's small-prop detail.
static func word(detail: String = "") -> String:
	return detail if PIXELS.has(detail) else GraphicsSettings.live_prop_detail()

## How far from the body a piece `size` units big (its largest extent) is drawn, 0 for no end.
static func reach_of(size: float, detail: String = "") -> float:
	var reach: float = maxf(size, 0.0) * FOCAL / float(PIXELS[word(detail)])
	return 0.0 if reach > MOST else reach

## Whether a piece `size` units big casts a shadow at all.
static func casts(size: float) -> bool:
	return size > SHADOW_LEAST

## The mesh level of detail's threshold for the detail in force.
static func lod_pixels(detail: String = "") -> float:
	return float(LOD_PIXELS[word(detail)])

static func window_cells(detail: String = "") -> int:
	return int(WINDOW_CELLS[word(detail)])

static func whole_storey(detail: String = "") -> bool:
	return bool(WHOLE_STOREY[word(detail)])

static func far_cells(detail: String = "", in_eyes: bool = false) -> int:
	return int((FAR_CELLS_EYES if in_eyes else FAR_CELLS)[word(detail)])

static func far_reach(detail: String = "", in_eyes: bool = false) -> float:
	return float(far_cells(detail, in_eyes)) * Grid.SIZE

static func far_bias(detail: String = "") -> float:
	return float(FAR_BIAS[word(detail)])

static func in_eyes() -> bool:
	var tree_now := Engine.get_main_loop() as SceneTree
	return bool(tree_now.root.get_meta(META_IN_EYES, false)) if tree_now != null else false

static func range_of(node: Node) -> float:
	var reach: float = float(node.get_meta(META_REACH, 0.0))
	if in_eyes():
		reach = float(node.get_meta(META_REACH_EYES, reach))
	return camera_range(reach)

## A camera range for a reach from the body (0 stays 0: no end).
static func camera_range(reach: float) -> float:
	return reach + eye() if reach > 0.0 else 0.0

## The camera's distance to the body the ranges are set for: EYE_DEFAULT until follow() first says.
static func eye() -> float:
	var tree_now := Engine.get_main_loop() as SceneTree
	return float(tree_now.root.get_meta(META_EYE, EYE_DEFAULT)) if tree_now != null else EYE_DEFAULT

# --- Laying them on a node -------------------------------------------------------------------------------------------

## A decorative piece `size` units big: drawn to reach_of() from the body (no fade), casting only if casts(). Its
## shadow otherwise stays as it was made (on).
static func decor(node: GeometryInstance3D, size: float, detail: String = "") -> void:
	if not casts(size):
		none(node)
	_follow(node, reach_of(size, detail), MARGIN, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED)

## A small piece of a prop (PropDetail): no shadow, drawn to reach_of() from the body and faded out over FADE_MARGIN
## (SELF; the Compatibility renderer does not fade: there it goes at once).
static func small(node: GeometryInstance3D, size: float, detail: String = "") -> void:
	none(node)
	_follow(node, reach_of(size, detail), FADE_MARGIN, GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF)

## A batch whose pieces its owner builds within `reach` of the body (a chunked cover, a side's tile): drawn to that
## reach from the body, following the zoom, without a fade.
static func within(node: GeometryInstance3D, reach: float, margin: float = MARGIN) -> void:
	_follow(node, reach, margin, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED)

static func ring(node: GeometryInstance3D, extent: float, detail: String = "") -> void:
	node.set_meta(META_REACH_EYES, far_reach(detail, true) + extent)
	_follow(node, far_reach(detail) + extent, MARGIN, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED)

static func levels(node: GeometryInstance3D, bias: float) -> void:
	node.lod_bias = bias

static func far(node: GeometryInstance3D, bias: float, plan: Rect2) -> void:
	node.set_meta(META_OWN_BIAS, bias)
	node.set_meta(META_PLAN, plan)
	node.add_to_group(GROUP_FAR)
	node.add_to_group(GROUP_FAR_NEW)
	node.lod_bias = bias

static func plan_of(node: Node3D) -> Rect2:
	var plan: Rect2 = node.get_meta(META_PLAN, Rect2())
	var placed: Transform3D = node.global_transform
	var low: Vector3 = placed * Vector3(plan.position.x, 0.0, plan.position.y)
	var high: Vector3 = placed * Vector3(plan.end.x, 0.0, plan.end.y)
	return Rect2(low.x, low.z, 0.0, 0.0).expand(Vector2(high.x, high.z))

static func bias_in(node: GeometryInstance3D, square: Rect2, bias: float) -> float:
	var own: float = float(node.get_meta(META_OWN_BIAS, 1.0))
	return own if square.intersects(plan_of(node), true) else own * bias

static func no_end(node: GeometryInstance3D) -> void:
	if node.is_in_group(GROUP):
		node.remove_from_group(GROUP)
	node.remove_meta(META_REACH)
	node.remove_meta(META_REACH_EYES)
	node.visibility_range_end = 0.0

## Not decorative: a set distance from the CAMERA (an effect's sparks and smoke, a waterfall's sheet, an exit's word),
## not following the zoom, `fade` SELF where it fades.
static func camera_end(node: GeometryInstance3D, end: float, margin: float = 0.0, fade: bool = false) -> void:
	node.visibility_range_end = end
	node.visibility_range_end_margin = margin
	node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF if fade \
		else GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED

## Casts no shadow: ground, water, effects, marks, glass, and what is too small (casts()).
static func none(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Casts its shadow (a piece whose kind says so, at any distance the sun's shadow reaches).
static func cast(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

## Draws only into the shadow map (a layer of shadows for pieces drawn elsewhere: MapFiller's).
static func shadow_only(node: GeometryInstance3D) -> void:
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY

## The setting a node had before a fade or a hide took it away (WallFade, a figure's pool): put back as it was.
static func put_back(node: GeometryInstance3D, setting: Variant) -> void:
	node.cast_shadow = int(setting) as GeometryInstance3D.ShadowCastingSetting

## Lays Game > Graphics… > Tree shadows (GraphicsSettings.live_tree_shadows(), or `mode`) on a tree's node, once it has
## its mesh and material: "off" no shadow, "all" its own, "near" none from the node itself but from a twin child
## (TREE_SHADOW_TWIN) that shares its mesh or MultiMesh and material, draws only into the shadow map and ends
## TREE_SHADOW_NEAR from the body (or sooner, where the tree itself ends sooner), following the zoom. The Shadows row
## off turns the sun's shadow off, these with it. Trees built from then on.
static func tree(node: GeometryInstance3D, mode: String = "") -> void:
	if mode.is_empty():
		mode = GraphicsSettings.live_tree_shadows()
	if mode == "all":
		cast(node)
		return
	none(node)
	if mode != "near":
		return
	var twin: GeometryInstance3D
	if node is MultiMeshInstance3D:
		var many := MultiMeshInstance3D.new()
		many.multimesh = (node as MultiMeshInstance3D).multimesh
		twin = many
	elif node is MeshInstance3D:
		var one := MeshInstance3D.new()
		one.mesh = (node as MeshInstance3D).mesh
		twin = one
	else:
		return
	twin.name = TREE_SHADOW_TWIN
	twin.material_override = node.material_override
	shadow_only(twin)
	twin.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	twin.layers = node.layers
	levels(twin, node.lod_bias)
	var reach: float = TREE_SHADOW_NEAR
	var own: float = float(node.get_meta(META_REACH, 0.0))
	if own > 0.0 and own < reach:
		reach = own
	_follow(twin, reach, MARGIN, GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED)
	node.add_child(twin)

# --- Following the zoom ----------------------------------------------------------------------------------------------

static func follow(tree_now: SceneTree, distance: float, eyes: bool = false) -> void:
	if tree_now == null:
		return
	var threshold: float = lod_pixels()
	if not is_equal_approx(tree_now.root.mesh_lod_threshold, threshold):
		tree_now.root.mesh_lod_threshold = threshold
	if absf(distance - eye()) < STEP and eyes == in_eyes():
		return
	tree_now.root.set_meta(META_EYE, maxf(distance, 0.0))
	tree_now.root.set_meta(META_IN_EYES, eyes)
	for node: Node in tree_now.get_nodes_in_group(GROUP):
		var shown := node as GeometryInstance3D
		if shown != null:
			shown.visibility_range_end = range_of(shown)

static func follow_window(tree_now: SceneTree, square: Rect2, detail: String = "") -> void:
	if tree_now == null:
		return
	var bias: float = far_bias(detail)
	var square_laid: Rect2 = tree_now.root.get_meta(META_SQUARE, Rect2())
	var bias_laid: float = float(tree_now.root.get_meta(META_BIAS_LAID, 1.0))
	var moved: bool = square != square_laid or not is_equal_approx(bias, bias_laid)
	if moved:
		tree_now.root.set_meta(META_SQUARE, square)
		tree_now.root.set_meta(META_BIAS_LAID, bias)
	for node: Node in tree_now.get_nodes_in_group(GROUP_FAR if moved else GROUP_FAR_NEW):
		var shown := node as GeometryInstance3D
		if shown != null:
			shown.remove_from_group(GROUP_FAR_NEW)
			shown.lod_bias = bias_in(shown, square, bias)

static func _follow(node: GeometryInstance3D, reach: float, margin: float, fade: GeometryInstance3D.VisibilityRangeFadeMode) -> void:
	if reach <= 0.0:
		no_end(node)
		return
	node.set_meta(META_REACH, reach)
	node.add_to_group(GROUP)
	node.visibility_range_end = range_of(node)
	node.visibility_range_end_margin = margin
	node.visibility_range_fade_mode = fade
