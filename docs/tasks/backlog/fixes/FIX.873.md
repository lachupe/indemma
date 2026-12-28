---
id: "FIX.873"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec"]
landed: "f815bd35cddf 2026-12-25"
landed_work: "ef155d6f801e"
review: {"reviewer": "verify-reviewer-1225", "model": "sonnet", "day": "2026-12-25", "sha": "ef155d6f80", "verdict": "land", "check": ["prop_amount_dial_smoke"], "remaining": "near and far picture of a littered room", "source": "<storage>/verify-queue/review-mapedit-1225.md", "topic": {}, "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec", "landed": "f815bd35cddf 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.873 — Cover kinds of amount many or littered thin far through PiecePlacer.thinning(), as props do (Fable's ruling on FIX.754)
## Goal and scope

Fable's ruling in the review of lane 7 (2026-12-04, storage/coordinator/FABLE-lane7.md; the user asleep, recorded as Fable's): props of
amount many or littered keep FIX.754's direction (every copy near, a half or a third far, PiecePlacer.thinning(), the owner of
prop.amount_dial), and the cover's extra ranks are not flipped; but the cover kinds of amount many or littered (TerrainDressing,
DialRanks) should thin far through the same PiecePlacer.thinning(), so one rule says how a many/littered installation reads by zoom,
whichever builder draws it (FIX.754's acceptance: "one rule for every kind whose installation's amount is many or littered").
Not for the build of 2026-12-04.

Fact and owner: prop.amount_dial (src/runtime/rooms/piece_placer.gd:thinning)

## Acceptance

- A cover kind whose installation's amount is many or littered stands its pieces through thinning() as a prop's do.
- The forbid of prop.amount_dial (no many/littered installation no dial rank owns) covers the cover too.

## Validation

distance_dial_smoke, prop_amount_dial_smoke extended; quick_gate; a near and a far picture of a littered room.

## Decisions and evidence

- Fable, 2026-12-04: props keep the direction; the cover follows through thinning() (this ticket).

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
Implemented: nothing
Validation: none
Next action: find where the cover's many/littered amounts make extra ranks (DialRanks.extras, PiecePlacer.extra_ranks) and route them through thinning()
Blockers / unverified: FIX.754 (fix/lane7-props-drawing) lands first

## State 2026-12-17 (old bugs batch 18): still open; a design step before code

Read on today's main (no code changed):
- The cover's littered amount still runs the other way. src/runtime/world/cover_plan.gd accent_amount() gives an accent slot
  PiecePlacer.amount(LITTERED) when CoverCodecs.littered() says so (bake/surface/cover_stage.py LITTERED words); plan_accents() hands it to
  PiecePlacer.place(), where `amount.far` multiplies count_far: _scatter() gives the extra pieces a start (start_of()) and
  cover_clutter.gd draws them from that start on (custom.r, DialRanks.STARTS). So a littered cover gains pieces as the camera draws back;
  PiecePlacer.thinning() (prop.amount_dial) is called only by src/runtime/rooms/prop_amounts.gd. MANY never reaches the cover.
- The two directions are two mechanisms: a prop's thinning fades a Node3D holder past its end (DialRanks.thin / size_thinned, DialFollow);
  the cover is MultiMesh rows whose custom data and shader know only a start (appear from), no end (fade out past). Routing the cover through
  thinning() needs an end per row in the cover's batches (custom data and the dial shader, or a second rank channel), not a call swap.
- PiecePlacer is in src/shared and DialRanks' cover rows are drawn from the bake's room tiles for trees and plants (PERF.36): a Godot code
  change the bake runs, so this needs a bake (ADR 0273).
- FIX.754's own verification on 2026-12-07 failed ("the same skulls, ribs and bones stand at the same spots at every zoom", 17755), and it
  was closed on the user's order of 2026-12-11 without a new picture. The cover should follow a prop thinning that is seen to work.

Next action: (1) a picture of today's main at 17755 A Scorched Trail, one fixed framing at 16, 46 and 120 m (FIX.754's views), to see whether
props thin at all; (2) then one branch: an end rank for the cover's rows (custom data + dial shader), accent_amount()'s littered through
thinning(), the forbid of prop.amount_dial extended to the cover, prop_amount_dial_smoke and distance_dial_smoke extended; a near and a far
picture of a littered cover room (one with a littered accent, e.g. from cover_stage's LITTERED words). Needs a bake.

## Independent review 2026-12-25 · ef155d6f80 · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: ef155d6f80
- verdict: land
- check: prop_amount_dial_smoke
- remaining: near and far picture of a littered room
- source: <storage>/verify-queue/review-mapedit-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
