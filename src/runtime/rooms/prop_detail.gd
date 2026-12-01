class_name PropDetail
extends RefCounted

# Which of a room's props cast a shadow, and how far off they are drawn (TODO P.1 L2, docs/current/world-streaming.md, "Batching").
# The user's decisions of 2026-10-02:
#   - "Small props only" stop casting shadows: small clutter -- pots, tools, sacks, books, cups, bottles, candles --
#     casts none; furniture, carts, wells, statues and anything taller than about knee height keep theirs. The props
#     were the largest single item of Forward+'s shadow pass (Bree at the default zoom: 304 of its shadow draws, 996
#     in first person), and a pot's shadow is a few pixels under it.
#   - Props may thin out with distance: small props fade out beyond a distance, in first person and above a zoom
#     level. The orbit camera stands farther off the more it is zoomed out (OrbitRig.update_camera(): about 1.37 times
#     the zoom), so one distance from the camera does both.
#
# What is small, by size alone, so that a pack piece, a town piece and a built shape are judged alike and no list of
# kinds goes stale:
#   - a whole prop no taller than KNEE and no wider than SMALL_ACROSS, in its own frame (MapProps.extent_of()): a pot,
#     a sack, a pile of books, a skull, a basket, flowers, mushrooms;
#   - in any prop, a piece no bigger than PIECE in every direction: the books, cups and bottles on a shelf, the tools
#     on a rack, a candle on a stand, a lock plate, a ring. The furniture they stand on keeps its shadow.
# Such a piece casts no shadow and is drawn only within THIN_END of the camera, faded out over THIN_MARGIN beyond it
# (VISIBILITY_RANGE_FADE_SELF). The Compatibility renderer does not fade a visibility range (InstanceSurround's
# header): there the piece goes at once, past THIN_END + THIN_MARGIN; not a target the user holds that mode to
# (2026-10-02). A piece of a fire (FireView) keeps the ranges it has, and casts none already.
#
# Picking, tooltips, the editor and the AABB queries read the nodes, which a visibility range leaves visible in the
# tree; a fade of the room's walls (MapWindow's solid_shadow) restores the setting made here.

## A prop no taller than this, about knee height, and no wider than SMALL_ACROSS is small clutter, all of it.
const KNEE: float = 0.5
const SMALL_ACROSS: float = 1.0
## A piece no bigger than this in every direction is small, whatever prop it is part of: up to a tall book on a shelf
## (0.37 m; at 0.3 m Bree's shelves kept most of theirs).
const PIECE: float = 0.4
## Small pieces are drawn within this distance of the camera, and faded out over THIN_MARGIN beyond it. The default
## play zoom (21) stands the camera about 29 m off the character, so its whole view is well within; zoomed out to
## about 45 (a camera some 60 m off) the farthest of them start to go, and in first person they go some four rooms
## away.
const THIN_END: float = 70.0
const THIN_MARGIN: float = 15.0
## Game > Graphics…, small-prop detail (TODO P.17): THIN_END is "normal"; "near" and "far" draw small pieces to these
## distances instead. Read when a prop is built (thin_end()), so a change reaches the props built from then on.
const DISTANCES: Dictionary[String, float] = {"near": 45.0, "normal": THIN_END, "far": 110.0}

## How far small pieces are drawn in this run: the stored detail's distance (GraphicsSettings).
static func thin_end() -> float:
	return float(DISTANCES.get(GraphicsSettings.live_prop_detail(), THIN_END))

## The environment switch, for measuring what this gains: INDEMMA_PROP_DETAIL=off leaves every prop as it was built,
## casting and drawn at any distance.
const ENV: String = "INDEMMA_PROP_DETAIL"

## Applies the rule to the prop under `holder`, whose extent in its own frame is `extent`; returns how many pieces
## were found small.
static func apply(holder: Node3D, extent: AABB) -> int:
	if OS.get_environment(ENV) == "off":
		return 0
	var whole: bool = small_prop(extent)
	var found: int = 0
	var reach: float = thin_end()
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		if piece.mesh == null or in_fire(piece, holder):
			continue
		if not whole and not small_piece(piece, holder):
			continue
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.visibility_range_end = reach
		piece.visibility_range_end_margin = THIN_MARGIN
		piece.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		found += 1
	return found

## A room's landmark (FEAT.328, DialRanks.LANDMARK) is drawn as far as its room: its pieces keep no end of their own (a fire's
## keep theirs). Their shadows stay as apply() left them.
static func keep(holder: Node3D) -> void:
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		if not in_fire(child, holder):
			(child as MeshInstance3D).visibility_range_end = 0.0

## Whether a prop of this extent is small clutter, all of it.
static func small_prop(extent: AABB) -> bool:
	return extent.size.y <= KNEE and maxf(extent.size.x, extent.size.z) <= SMALL_ACROSS

## Whether `piece` is no bigger than PIECE every way, measured in the prop's frame (its scale counted).
static func small_piece(piece: MeshInstance3D, holder: Node3D) -> bool:
	var size: Vector3 = (NatureKit.relative_transform(piece, holder) * piece.get_aabb()).size
	return maxf(size.x, maxf(size.y, size.z)) <= PIECE

## Whether `piece` is part of a fire, which keeps its own ranges (FireView).
static func in_fire(piece: Node, holder: Node3D) -> bool:
	var at: Node = piece.get_parent()
	while at != null and at != holder:
		if at is FireView:
			return true
		at = at.get_parent()
	return false
