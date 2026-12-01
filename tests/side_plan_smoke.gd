# tier: fast
extends "res://tests/test_support.gd"

# A natural side's plan (SidePlan, ARCH.15 step 2, FEAT.132): given a side's facts, which one builder lays it and over which
# stretch, read off SidePlan.decide() alone, no map, no room:
#   none     rock against a miniature, the top of a single boulder, rock against such a top: nothing; a kind not rock or hedge
#   land     a side the surface owns, whole: the land's border, whatever else is said of it
#   band     a side with a band's reach: the band, carrying that reach; a free door's stretch of a surfaced room bands too
#   fence    a closed whole hedge side stated a town's fence, banding nothing
#   hedge    a closed whole hedge side banding nothing: the hedgerow
#   inline   the rest: an opening, a door, a free door's stretch, rock banding nothing
# and each plan lays one stretch, the side's own (centre, half_span, opening, door), but nothing for none; a side given several
# stretches lays them all, in order along it, as inline runs (a band is one stretch, the land and a whole hedge or fence one whole one).
#
#   ./run.sh --headless --script tests/side_plan_smoke.gd

var failed: bool = false

const REACH: Dictionary = {"near_ok": true, "far_ok": true}

## A side's facts, its one stretch from `more`'s centre, half_span, opening and door (kept on the facts too, for expect() to compare).
func facts(kind: String, more: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"kind": kind, "opening": false, "door": false, "centre": 0.0, "half_span": INF, "surfaced": false,
		"band": {}, "town_fence": false, "clean_top": false, "faces_clean_top": false}
	out.merge(more, true)
	out["stretches"] = [SidePlan.stretch(out["centre"], out["half_span"], out["opening"], out["door"])]
	return out

## A side's facts with several stretches.
func facts_of(kind: String, stretches: Array, more: Dictionary = {}) -> Dictionary:
	var out: Dictionary = facts(kind, more)
	out["stretches"] = stretches
	return out

func expect(given: Dictionary, kind: String, message: String) -> SidePlan:
	var plan: SidePlan = SidePlan.decide(given)
	check(plan.kind == kind, "%s: %s (got %s)" % [message, kind, plan.kind])
	if kind == SidePlan.NONE:
		check(plan.stretches.is_empty(), "%s: no stretch" % message)
		return plan
	check(plan.stretches.size() == 1, "%s: one stretch (%d)" % [message, plan.stretches.size()])
	if plan.stretches.size() == 1:
		var stretch: Dictionary = plan.stretches[0]
		check(float(stretch["centre"]) == float(given["centre"]) and float(stretch["half_span"]) == float(given["half_span"])
			and bool(stretch["opening"]) == bool(given["opening"]) and bool(stretch["door"]) == bool(given["door"]),
			"%s: the side's own stretch (%s)" % [message, stretch])
	check(plan.material == str(given["kind"]), "%s: of its kind" % message)
	check(plan.batched() == (kind in [SidePlan.FENCE, SidePlan.HEDGE, SidePlan.INLINE]), "%s: batched by lay_plan() or not" % message)
	return plan

func run() -> void:
	# none
	expect(facts("hedge", {"clean_top": true, "surfaced": true}), SidePlan.NONE, "the top of a single boulder")
	expect(facts("rock", {"faces_clean_top": true}), SidePlan.NONE, "rock against a boulder's top")
	expect(facts("hedge", {"faces_clean_top": true, "band": REACH}), SidePlan.BAND, "a hedge against a boulder's top bands")
	expect(facts("stone"), SidePlan.NONE, "a stone side is no natural side")
	# land
	expect(facts("rock", {"surfaced": true, "band": REACH}), SidePlan.LAND, "a surfaced side, its band's reach aside")
	expect(facts("hedge", {"surfaced": true, "opening": true, "door": true}), SidePlan.LAND, "a surfaced side with a door in its way")
	expect(facts("hedge", {"surfaced": true, "town_fence": true}), SidePlan.LAND, "a surfaced town fence")
	# band
	var banded: SidePlan = expect(facts("rock", {"band": REACH}), SidePlan.BAND, "a side with a band's reach")
	check(banded.band == REACH, "the band's plan carries its reach")
	expect(facts("hedge", {"surfaced": true, "centre": 3.0, "half_span": 3.0, "opening": true, "door": true, "band": REACH}),
		SidePlan.BAND, "a surfaced room's free door's stretch bands")
	expect(facts("hedge", {"band": REACH, "town_fence": true}), SidePlan.BAND, "a band before a town's fence run")
	# fence
	expect(facts("hedge", {"town_fence": true}), SidePlan.FENCE, "a closed hedge stated a town's fence, banding nothing")
	expect(facts("rock", {"town_fence": true}), SidePlan.INLINE, "a town's fence is a hedge side's")
	expect(facts("hedge", {"town_fence": true, "opening": true}), SidePlan.INLINE, "a town's fence with a way through it")
	# hedge
	expect(facts("hedge"), SidePlan.HEDGE, "a closed hedge side banding nothing")
	expect(facts("hedge", {"centre": -2.0, "half_span": 3.0}), SidePlan.INLINE, "a free door's stretch of hedge")
	# inline
	expect(facts("hedge", {"opening": true}), SidePlan.INLINE, "a hedge side with a way out")
	expect(facts("hedge", {"opening": true, "door": true, "centre": 1.5}), SidePlan.INLINE, "a hedge side with a door")
	expect(facts("rock"), SidePlan.INLINE, "a closed rock side banding nothing")
	expect(facts("rock", {"surfaced": true, "centre": 4.0, "half_span": 3.0, "opening": true}), SidePlan.INLINE,
		"a surfaced room's free door's stretch banding nothing")
	# several stretches
	var two: Array = [SidePlan.stretch(4.0, 2.0, true, true), SidePlan.stretch(-4.0, 2.0)]
	for given: Dictionary in [facts_of("hedge", two), facts_of("rock", two, {"band": REACH}), facts_of("hedge", two, {"surfaced": true}),
			facts_of("hedge", two, {"town_fence": true})]:
		var plan: SidePlan = SidePlan.decide(given)
		check(plan.kind == SidePlan.INLINE, "two stretches of %s are inline runs (got %s)" % [given["kind"], plan.kind])
		check(plan.stretches.size() == 2 and float(plan.stretches[0]["centre"]) == -4.0 and float(plan.stretches[1]["centre"]) == 4.0,
			"both stretches, in order along the side: %s" % [plan.stretches])
		check(plan.opening() and bool(plan.stretches[1]["door"]), "the stretch with a way out keeps it and its door")
	check(SidePlan.decide(facts_of("hedge", [])).kind == SidePlan.NONE, "no stretch, nothing laid")
	if not failed:
		print("PASS: side plan: one builder a side, decided from its facts, over the side's own stretch")
	end_test(1 if failed else 0)
