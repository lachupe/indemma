---
id: "FIX.2402"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "stairs_smoke passes at 101440 and 105225 and still fails a railed stair whose treads are off its climb"}
topic_plan: "self"
fast_check: "stairs_smoke railed_checks"
deep_check: "stairs_smoke on the baked map"
landed: "c2d39b1417ae 2026-12-31"
implementers: ["6f05406a-8f1e-50de-9ca7-a08a71901553", "Hause Kit Worker"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-31", "sha": "7905a77fa8", "verdict": "land", "check": ["stairs_smoke"], "source": "<storage>/topics/bugfixing-1230/review-357.md", "landed": "c2d39b1417ae 2026-12-31", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
closed: "2026-12-31"
---

# FIX.2402 — stairs_smoke measures a stair's treads, not the leaf rail over them
## Goal and scope

Request: House kit Rivendell, board c7c777e24987, 2026-12-30: "Take stairs_smoke investigation. User: “Keep going”. Check existing claims and latest main first, document both failures and isolate structural treads vs rails at 101440 and 105225. Separate ticket/worktree if still red. Prove with base and negative control that excess step height still fails; never just raise tolerance. Return diagnosis and scoped diff before gate, no bake input edits or package changes, no Godot before reviews."
Outcome: stairs_smoke measures a stair that carries leaf rails by its treads, and the rail by a limit of its own. No change to the game, the data or the bake.
Depends on: none.
Constraints: the height limits of the treads stay as they were (0.25 m under to 0.05 m over the far end).

Fact and owner: none new; the test reads KitStair.has_tracery() and WayShape.

## Acceptance

- stairs_smoke passes on the baked map with 101440 up and 105225 up measured.
- A railed flight or spiral that climbs too high or too short, or has one raised step, still fails under its rail.
- A stair without leaf rails is measured as before.

## Validation

stairs_smoke (railed_checks on the fixture, map_checks on the baked map).

## Decisions and evidence

Both failures are on main without any other branch: a4ff71d72f, storage/jobs/smoke-stairs-main-base.log. The test and the stair code are unchanged up to bfe3f8e1bf.
- 105225 up, spiral, reach 4.60, 18 steps, set rivendell_house: the last railed tread stands at 17/18 x 4.60 = 4.344; its post ends 1.19 higher (1.02 to the crown, 0.17 to the tip) = 5.534. Measured 5.53. Rail from 81ef2ba1cd (FIX.2330).
- 101440 up, straight flight 1.8 x 4.15, reach 2.30, set havens_house: the rail ends 0.16 before the head, at 2.211; its post ends 1.26 higher (1.02, 0.07 sweep, 0.17) = 3.471. Measured 3.47. Rail from 7693f2f8a7.
The numbers of the treads are from the code and the baked records (ways.json.gz), not from a run.

## Handoff / resume

Updated: 2026-12-30
Commit: fix/2402-stairs-smoke-treads-1230 @ e1bee648476659c8fb89cb492ccd735c761b4344
Implemented: tests/stairs_smoke.gd only.
Validation: gdlint; not run in Godot yet, reviews first.
Next action: independent review, then stairs_smoke once and the landing gate.
Blockers / unverified: the new checks have not run.

## Review 1 and its fixes, 2026-12-30

Independent read-only review of e1bee64847 (Opus, asked for by the user): land after named fixes; report storage/topics/forge-return-1230/2402-review-1.md. It confirmed the diagnosis by its own arithmetic. Fixed in 96c99760894788e5dbd23ad248377eb0c823548a: (1) a step raised by up to 0.3 m still passed; every step is now held to its own height within 0.05 m, and the fixture proves 0.10 and 0.25 m; (2) the ledge is asked for only on stone flights; (3) 101440 and 105225 are always measured. Left as it is: stray stone off the walking strip passes up to 1.30 m over the far end on railed stairs. Still not run in Godot.

## Review 2, 2026-12-30

Second independent review of 96c9976089 (Opus, high effort, asked for by the user): run it; report storage/topics/forge-return-1230/2402-review-2.md. Fixed in 9680d3c58945fa53bff3fe90ee6f3e493b98cddd: the steps are counted from the reach the builder used, not from the measured far end, whose rounding can turn 11 steps into 12. Known limits, left as they are: a grand winding of 32 steps would go falsely red (none in the sample); stray stone beside the walking strip passes up to 1.30 m; a missing tread of a flight can be hidden by the core. stairs_smoke on 9680d3c589 is queued behind package bake1230e (job smoke-2402); the landing gate follows if it is green.

## First run and its fix, 2026-12-30

stairs_smoke on 9680d3c589 (log storage/jobs/smoke-2402.engine.log): all 645 checks passed, 69 real ways measured as on the base, 101440 and 105225 among them, but exit 1: the test asked built rooms for their catalogue four times. Fixed by handing the catalogue in; tip 2e8e1c5309c6dceab2186dd6aed9f7e5150e786b, main 121fed1e14 (baked, bake1230e) merged. The rail there now follows the room's scale, which is never over 1, so the 1.30 m limit holds. Next: the landing gate, job gate-2402.

## Landing gate 2026-12-30

Green on 2e8e1c5309c6dceab2186dd6aed9f7e5150e786b with tonight's world (bake1230e): quick_gate --landing with stairs_smoke added passed in 1124 s, 4 of 4 Godot tests, 11 python modules. stairs_smoke: 645 checks, 69 real ways, normal end. Two independent reviews came before the run; the last change (the map is handed in instead of read from a built room) is later than review 2 and was judged by this gate only. Test only, no bake.

## Independent review 2026-12-31 · 7905a77fa8 · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-31
- sha: 7905a77fa8
- verdict: land
- check: stairs_smoke
- source: <storage>/topics/bugfixing-1230/review-357.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
