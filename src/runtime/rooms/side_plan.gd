class_name SidePlan
extends RefCounted
const LapSpy_side_plan = preload("res://tools/lap_spy.gd")
## What a natural side (rock or hedge) lays along its edge, decided once (ARCH.15 step 2, FEAT.132): the one place that says which
## of the side's builders runs, and over which stretches (one or several: each a stretch() of the side, laid in turn). RoomBorders.side_facts() reads the room; decide() reads only those facts
## (pure data, tests/side_plan_smoke.gd); RoomBorders.lay_plan() draws it, every run but the land's and the band's through one
## BarrierBatch on the window's EdgeLayer.
##
##   NONE    nothing: rock against a miniature (it closes its own edge), the top of a single boulder, rock against such a top
##   LAND    the land holds the side (RoomBorders.build_land_border()): its relief, and the accents on it
##   BAND    a band of growth or rock across the edge drawn by the bake, `band` its reach; one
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
## The band's reach where kind is BAND.
var band: Dictionary = {}

static func decide(facts: Dictionary) -> SidePlan:
	LapSpy_side_plan.lap("side_plan:35")
	var plan := SidePlan.new()
	LapSpy_side_plan.lap("side_plan:36")
	plan.material = str(facts.get("kind", ""))
	LapSpy_side_plan.lap("side_plan:37")
	var given: Array[Dictionary] = []
	LapSpy_side_plan.lap("side_plan:38")
	for one: Variant in facts.get("stretches", [stretch()]):
		LapSpy_side_plan.lap("side_plan:39")
		given.append(stretch(float(one.get("centre", 0.0)), float(one.get("half_span", INF)), bool(one.get("opening", false)),
			bool(one.get("door", false))))
	LapSpy_side_plan.lap("side_plan:41")
	given.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["centre"]) - float(a["half_span"]) < float(b["centre"]) - float(b["half_span"]))
	LapSpy_side_plan.lap("side_plan:42")
	var opening: bool = given.any(func(one: Dictionary) -> bool: return bool(one["opening"]))
	LapSpy_side_plan.lap("side_plan:43")
	var whole: bool = given.size() == 1 and float(given[0]["half_span"]) == INF
	LapSpy_side_plan.lap("side_plan:44")
	var rock: bool = plan.material == "rock"
	LapSpy_side_plan.lap("side_plan:45")
	if not plan.material in ["rock", "hedge"]:
		LapSpy_side_plan.lap("side_plan:46")
		return plan
	LapSpy_side_plan.lap("side_plan:47")
	if bool(facts.get("clean_top", false)):
		LapSpy_side_plan.lap("side_plan:48")
		return plan
	LapSpy_side_plan.lap("side_plan:49")
	if rock and bool(facts.get("faces_clean_top", false)):
		LapSpy_side_plan.lap("side_plan:50")
		return plan
	LapSpy_side_plan.lap("side_plan:51")
	if given.is_empty():
		LapSpy_side_plan.lap("side_plan:52")
		return plan
	LapSpy_side_plan.lap("side_plan:53")
	if bool(facts.get("surfaced", false)) and whole:
		LapSpy_side_plan.lap("side_plan:54")
		plan.kind = LAND
	elif not (facts.get("band", {}) as Dictionary).is_empty() and given.size() == 1:
		LapSpy_side_plan.lap("side_plan:56")
		plan.kind = BAND
		LapSpy_side_plan.lap("side_plan:57")
		plan.band = facts["band"]
	elif not rock and not opening and whole and bool(facts.get("town_fence", false)):
		LapSpy_side_plan.lap("side_plan:59")
		plan.kind = FENCE
	elif not rock and not opening and whole:
		LapSpy_side_plan.lap("side_plan:61")
		plan.kind = HEDGE
	else:
		LapSpy_side_plan.lap("side_plan:63")
		plan.kind = INLINE
	LapSpy_side_plan.lap("side_plan:64")
	plan.stretches = given
	LapSpy_side_plan.lap("side_plan:65")
	return plan

## A stretch of a side: `half_span` either side of `centre` along it (INF the whole side), a way out by it in its middle (`opening`),
## a door in that way (`door`).
static func stretch(centre: float = 0.0, half_span: float = INF, opening: bool = false, door: bool = false) -> Dictionary:
	LapSpy_side_plan.lap("side_plan:70")
	return {"centre": centre, "half_span": half_span, "opening": opening, "door": door}

## Whether any of the plan's stretches has a way out by it.
func opening() -> bool:
	LapSpy_side_plan.lap("side_plan:74")
	return stretches.any(func(one: Dictionary) -> bool: return bool(one["opening"]))

## Whether the plan's pieces go through RoomBorders.lay_plan()'s one BarrierBatch (a fence, a hedgerow, an inline run).
func batched() -> bool:
	LapSpy_side_plan.lap("side_plan:78")
	return kind in [FENCE, HEDGE, INLINE]
