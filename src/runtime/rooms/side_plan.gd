class_name SidePlan
extends RefCounted
## What a natural side (rock or hedge) lays along its edge, decided once (ARCH.15 step 2, FEAT.132): the one place that says which
## of the side's builders runs, and over which stretches (one or several: each a stretch() of the side, laid in turn). RoomBorders.side_facts() reads the room; decide() reads only those facts
## (pure data, tests/side_plan_smoke.gd); RoomBorders.lay_plan() draws it, every run but the land's and the band's through one
## BarrierBatch on the window's EdgeLayer.
##
##   NONE    nothing: rock against a miniature (it closes its own edge), the top of a single boulder, rock against such a top
##   LAND    the land holds the side (RoomBorders.build_land_border()): its relief, and the accents on it
##   BAND    a band of growth or rock across the edge (RoomBands.build_band()), `band` its reach (RoomBands.band_reach()); one
##           stretch (the band's body reads one span), so a side of several stretches lays an inline run on each instead
##   FENCE   a town's fence in a room that bands no side: post and rail from corner to corner (RoomBorders.fence_run())
##   HEDGE   a closed hedge: a hedgerow of its own (RoomHedges.hedge_run())
##   INLINE  a bank of stones or a row of shrubs along the side, round an opening or a free door (RoomBorders.inline_run())

const NONE: String = "none"
const LAND: String = "land"
const BAND: String = "band"
const FENCE: String = "fence"
const HEDGE: String = "hedge"
const INLINE: String = "inline"

## Which builder: one of the kinds above.
var kind: String = NONE
## The side's kind: "rock" or "hedge".
var material: String = ""
## The stretches it lays, each {"centre", "half_span", "opening", "door"} (stretch()): `half_span` either side of `centre` along the
## side (INF the whole side), a way out by it in the middle (`opening`), a door in that way (`door`); in order along the side. Empty
## for NONE; one for LAND, BAND, FENCE and HEDGE; one or more for INLINE.
var stretches: Array[Dictionary] = []
## The band's reach (RoomBands.band_reach()) where kind is BAND, for build_band() not to read it again.
var band: Dictionary = {}

## The plan of a side from its facts (RoomBorders.side_facts()); reads nothing else:
##   kind             "rock" or "hedge"
##   stretches        the stretches the side lays (stretch()): the whole side's, or a free door's (half_span finite), or several;
##                    [the whole side, closed] where not given
##   clean_top        the room is the top of a single boulder or rock (TerrainDressing.clean_top())
##   faces_clean_top  the cell across holds such a top (RoomBorders.faces_clean_top())
##   surfaced         the surface owns the room's ground (R2)
##   band             the band's reach, empty where the side bands nothing (RoomBands.band_reach())
##   town_fence       the side's style is a town's stated fence (MapPresentation.TOWN_FENCE_EVIDENCE)
static func decide(facts: Dictionary) -> SidePlan:
	var plan := SidePlan.new()
	plan.material = str(facts.get("kind", ""))
	var given: Array[Dictionary] = []
	for one: Variant in facts.get("stretches", [stretch()]):
		given.append(stretch(float(one.get("centre", 0.0)), float(one.get("half_span", INF)), bool(one.get("opening", false)),
			bool(one.get("door", false))))
	given.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["centre"]) - float(a["half_span"]) < float(b["centre"]) - float(b["half_span"]))
	var opening: bool = given.any(func(one: Dictionary) -> bool: return bool(one["opening"]))
	var whole: bool = given.size() == 1 and float(given[0]["half_span"]) == INF
	var rock: bool = plan.material == "rock"
	if not plan.material in ["rock", "hedge"]:
		return plan
	if bool(facts.get("clean_top", false)):
		return plan
	if rock and bool(facts.get("faces_clean_top", false)):
		return plan
	if given.is_empty():
		return plan
	if bool(facts.get("surfaced", false)) and whole:
		plan.kind = LAND
	elif not (facts.get("band", {}) as Dictionary).is_empty() and given.size() == 1:
		plan.kind = BAND
		plan.band = facts["band"]
	elif not rock and not opening and whole and bool(facts.get("town_fence", false)):
		plan.kind = FENCE
	elif not rock and not opening and whole:
		plan.kind = HEDGE
	else:
		plan.kind = INLINE
	plan.stretches = given
	return plan

## A stretch of a side: `half_span` either side of `centre` along it (INF the whole side), a way out by it in its middle (`opening`),
## a door in that way (`door`).
static func stretch(centre: float = 0.0, half_span: float = INF, opening: bool = false, door: bool = false) -> Dictionary:
	return {"centre": centre, "half_span": half_span, "opening": opening, "door": door}

## Whether any of the plan's stretches has a way out by it.
func opening() -> bool:
	return stretches.any(func(one: Dictionary) -> bool: return bool(one["opening"]))

## Whether the plan's pieces go through RoomBorders.lay_plan()'s one BarrierBatch (a fence, a hedgerow, an inline run).
func batched() -> bool:
	return kind in [FENCE, HEDGE, INLINE]
