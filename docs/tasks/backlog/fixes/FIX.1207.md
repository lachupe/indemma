---
id: "FIX.1207"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "e3afa2241380 2026-12-17"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "independent reviewer (not named)", "day": "2026-12-17", "sha": "e26950b07c", "verdict": "land", "check": ["test_way_supports.py", "test_way_placement.py"], "source": "<storage>/ticket-analysis-1216/ladders-1207-review.md", "landed": "e3afa2241380 2026-12-17", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1207 — A way whose words name a ladder (or a climb) is drawn as stairs, a slope, a hole or a trapdoor when nothing stands beside it
## Goal and scope

Request: the user's report on the exits ("Another important tickets were the exits: exits down and doors"); FIX.1200 found 34 ways whose
words name a ladder (and 87 climbs) drawn as stairs, slopes, holes or trapdoors. Decision below (ADR 0408).
Outcome: a climbed way (ladder, rope ladder, rope, climb) keeps its kind; against a support when one is found, else standing free at its
spot (`branch: "free"`, support `none`). Excluded: the bridge rule's flight on the bank (ADR 0228, kept by 0408), the plate's small kind
(FIX.795 step 5), the found tool's GDScript copy (FIX.1208).
Depends on: FIX.1200 (deck_of(), the pier's deck ladder).
Constraints: ADR 0408 (supersedes ADR 0228's free-standing fallback); ADR 0228's support order and deck rules stand.

Fact and owner: way.vertical, owner bake/ways/placed_ways.py:records (which runs bake/ways/way_lean.py lean()).

## Acceptance

- No way whose words name a ladder, rope or climb is drawn as stairs, a slope, a hole or a trapdoor for want of a support; with no support
  it stands free as its climbed kind, its record `branch: "free"`.
- Every support ADR 0228 names is found as before (model, frame front, face, tree, hang, hand; a deck's side through the deck ladder).
- Hand choices and words naming another kind still decide.

## Validation

- Rules, synthetic: tests/test_way_placement.py StandFree (each support found; a free climb keeps kind and spot; a way down over a free
  column stays a ladder).
- Records after the bake: tests/test_way_supports.py ClimbedWaysLean (a world reader: red on today's kept world, 112 old turns, green after
  the bake).
- Forbid in facts way.vertical: `free["way"] =` (the old turn), GDScript copy known (FIX.1208).

## Decisions and evidence

- Census and findings: <storage>/ticket-analysis-1216/ladders-1207.md. 123 ends (112 drawn, 11 arrows) in 119 rooms change kind back
  to their climb; none newly finds a support (the Python lean() already held every ADR 0228 support); all stand free.

## Handoff / resume

Updated: 2026-12-17 (UTC)
Commit: see branch fix/1207-ladders-free-1217
Implemented: way_lean.stand_free() keeps the kind and spot (branch "free"); the column branch's turn deleted; tests; facts row + forbid.
Validation: tests/test_way_placement.py, tests/test_fact_owners.py, way tests green; tests/test_way_supports.py waits for the bake.
Next action: land with a bake (NEEDS BAKE); then a picture of a free ladder (e.g. any `branch: "free"` record).
Blockers / unverified: open: 238/964 (a words-named climb to a bridge drawn as a flight on the bank under ADR 0228's bridge rule).

## Decision (2026-12-17)

The user, asked whether a ladder named in the words should always be drawn as a ladder: "Always a ladder (Recommended)". The option asked: against a deck side, wall or cliff when there is one, otherwise standing free; the fallback reversed; the 34 change and the climbs follow the same rule. Recorded as ADR 0408 (supersedes ADR 0228's free-standing fallback).

Next action: port every support ADR 0228 names to bake/ways/way_lean.py, delete stand_free()'s stairs/slope turn for climbed kinds, stand the way free as its own kind (`branch: "free"`), a rule test; needs a bake.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: e26950b07c. It contains the landed commit e3afa22413. Verdict: LAND, "needs the bake; one follow-up question for the user/Fable, none blocking". Original: <storage>/ticket-analysis-1216/ladders-1207-review.md.

## Independent review 2026-12-17 · e26950b07c · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- day: 2026-12-17
- sha: e26950b07c
- verdict: land
- check: test_way_supports.py, test_way_placement.py
- source: <storage>/ticket-analysis-1216/ladders-1207-review.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
