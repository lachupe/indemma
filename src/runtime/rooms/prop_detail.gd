class_name PropDetail
extends RefCounted

# Which of a room's props cast a shadow, and how far off they are drawn (TODO P.1 L2, docs/current/world-streaming.md, "Batching").
# The user's decisions of 2026-10-02:
#   - "Small props only" stop casting shadows: small clutter -- pots, tools, sacks, books, cups, bottles, candles --
#     casts none; furniture, carts, wells, statues and anything taller than about knee height keep theirs. The props
#     were the largest single item of Forward+'s shadow pass (Bree at the default zoom: 304 of its shadow draws, 996
#     in first person), and a pot's shadow is a few pixels under it.
#   - Props may thin out with distance: small props fade out beyond a distance, in first person and above a zoom
#     level. Since PERF.41 the distance is the piece's reach from the body by its size (DrawReach), which follows the
#     zoom: zooming out no longer thins out the room the character stands in.
#
# What is small, by size alone, so that a pack piece, a town piece and a built shape are judged alike and no list of
# kinds goes stale:
#   - a whole prop no taller than KNEE and no wider than SMALL_ACROSS, in its own frame (MapProps.extent_of()): a pot,
#     a sack, a pile of books, a skull, a basket, flowers, mushrooms;
#   - in any prop, a piece no bigger than PIECE in every direction: the books, cups and bottles on a shelf, the tools
#     on a rack, a candle on a stand, a lock plate, a ring. The furniture they stand on keeps its shadow.
# Such a piece casts no shadow and is drawn only as far as its size allows, faded out (DrawReach.small(): by the Graphics
# preset, from the body, following the zoom); every other piece is drawn as far as its prop's size allows
# (DrawReach.decor(): a big prop has no end). The Compatibility renderer does not fade a visibility range
# (InstanceSurround's header): there the piece goes at once; not a target the user holds that mode to (2026-10-02). A
# piece of a fire (FireView) keeps the ranges it has, and casts none already.
#
# Picking, tooltips, the editor and the AABB queries read the nodes, which a visibility range leaves visible in the
# tree; a fade of the room's walls (MapWindow's solid_shadow) restores the setting made here.

## A prop no taller than this, about knee height, and no wider than SMALL_ACROSS is small clutter, all of it.
const KNEE: float = 0.5
const SMALL_ACROSS: float = 1.0
## A piece no bigger than this in every direction is small, whatever prop it is part of: up to a tall book on a shelf
## (0.37 m; at 0.3 m Bree's shelves kept most of theirs).
const PIECE: float = 0.4
## The environment switch, for measuring what this gains: INDEMMA_PROP_DETAIL=off leaves every prop as it was built,
## casting and drawn at any distance.
const ENV: String = "INDEMMA_PROP_DETAIL"

## Applies the rule to the prop under `holder`, whose extent in its own frame is `extent`; returns how many pieces
## were found small.
static func apply(holder: Node3D, extent: AABB) -> int:
	if OS.get_environment(ENV) == "off":
		return 0
	var whole: bool = small_prop(extent)
	var prop_size: float = maxf(extent.size.x, maxf(extent.size.y, extent.size.z))
	var found: int = 0
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var piece := child as MeshInstance3D
		if piece.mesh == null or in_fire(piece, holder):
			continue
		var size: float = piece_size(piece, holder)
		if whole or size <= PIECE:
			DrawReach.small(piece, prop_size if whole else size)
			found += 1
		else:
			DrawReach.decor(piece, prop_size)
	return found

## A room's landmark (FEAT.328, DialRanks.LANDMARK) is drawn as far as its room: its pieces keep no end of their own (a fire's
## keep theirs). Their shadows stay as apply() left them.
static func keep(holder: Node3D) -> void:
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		if not in_fire(child, holder):
			DrawReach.no_end(child as MeshInstance3D)

## Whether a prop of this extent is small clutter, all of it.
static func small_prop(extent: AABB) -> bool:
	return extent.size.y <= KNEE and maxf(extent.size.x, extent.size.z) <= SMALL_ACROSS

## Whether `piece` is no bigger than PIECE every way, measured in the prop's frame (its scale counted).
static func small_piece(piece: MeshInstance3D, holder: Node3D) -> bool:
	return piece_size(piece, holder) <= PIECE

## A piece's largest extent in the prop's frame (its scale counted).
static func piece_size(piece: MeshInstance3D, holder: Node3D) -> float:
	var size: Vector3 = (NatureMeshes.relative_transform(piece, holder) * piece.get_aabb()).size
	return maxf(size.x, maxf(size.y, size.z))

## Whether `piece` is part of a fire, which keeps its own ranges (FireView).
static func in_fire(piece: Node, holder: Node3D) -> bool:
	var at: Node = piece.get_parent()
	while at != null and at != holder:
		if at is FireView:
			return true
		at = at.get_parent()
	return false
