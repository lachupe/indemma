---
id: "FIX.324"
kind: "fix"
status: "done"
priority: "P2"
area: "layout"
legacy_id: "FIX.324"
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.324 — layout_pipeline_smoke: the-tomb-2 and the-tomb-4 seat differently on two loads of one tree (nondeterministic layout)
## Goal and scope

`tests/layout_pipeline_smoke.gd` loads the map twice in one process and holds the two layouts' fingerprints equal. On
origin/main fd1f46340 (2026-10-29, `tests/run_all.sh --no-cache layout_pipeline_smoke`) and on every branch since, it fails three
checks: "the fingerprint is stable across two loads" (`:267`), "the ways worked out ahead give the same fingerprint" (`:271`) and
"the ways relayout() worked out give the same fingerprint" (`:305`). Two loads of one tree seat two spaces differently, so the
layout is not a function of its inputs. Owned paths: to be found (the space placement of the-tomb's levels); the test is the
contract. Not fixed yet.

What the first check printed (both loads, the same tree):

```
space space:the-tomb-2 (-7.169922, 0.0, -17.65002) / (-5.369873, 0.0, -17.65002)
space space:the-tomb-4 (-7.169922, 0.0, -17.65002) / (-5.369873, 0.0, -15.04993)
17850: space:the-tomb-2 (180, -123, -1) 0.000 0.000 (3067.649, 3.546514, 1347.005) / ... (3067.677, 3.546514, 1347.005)
17896: space:the-tomb-4 (185, -116, -1) 0.000 0.000 (3068.861, 3.546514, 1345.308) / ... (3068.888, 3.546514, 1345.348)
```

The two spaces' frames move by 1.8 units in x (the-tomb-4 also 2.6 in z) and their rooms by about 0.03; both are storey -1 spaces
of one place, so an order that is not fixed (a dictionary or set walked in insertion or hash order, a fit search that takes the
first of equal answers) is the likely source. Seen first by lane A of the bake track (BAKE.1, FIX.320) on 2026-10-29.

## Acceptance

- `layout_pipeline_smoke` passes its three fingerprint checks on two runs in a row.
- The cause is named (which walk decides the-tomb-2/-4's seat) and fixed at its source, not by sorting at the check.

## Validation

`tests/run_all.sh --no-cache layout_pipeline_smoke`; `tools/quick_gate.sh layout_pipeline_smoke`.

## Decisions and evidence

Log: `storage/tmp/bake-lane-a/lp-base/layout_pipeline_smoke.log` (origin/main fd1f46340). Red on main as well as on the BAKE.1
branch, with the same numbers, so not caused by BAKE.1.

## Diagnosis (2026-10-29, laptop agent)

Not an iteration order: **found.json's stored way spots for the-tomb-2 and the-tomb-4 are out of date.**
- `MapLayout.seat_vertical()` works the ways out itself (RoomLayout) when it has no prepared ways; `Storeys.prepare_vertical()`
  (a load or relayout with `prepare_vertical`) takes found.json's stored seats (`MapLayout.found_placed`, R.4 landing 6)
  where `FoundLayer.placed_holds()` says they hold. The two answers differ for these two spaces (0.03 in the spots, which
  moves their fitted frames 1.8 units), so the loads with the ways ahead differ from those without.
- Trial (branch fix/layout-deterministic f61453947, reverted in 8cfaaef73): seat_vertical() given the stored seats too.
  Then both loads agree (the three original checks pass), but `check_parity`'s reference, laid out without found.json,
  no longer does ("every space has the same parent, display and transform: the-tomb-2, the-tomb-4"; "the fingerprints
  of the two are equal"). So stored != computed for exactly these two spaces.
- The gate on the same tree says "bake data/world: stale: data/overlays/found.json, code:..." -- found.json was recorded
  before code that changed these spots; placed_holds() checks the layout (`was`), not the code that answered.

## Handoff / resume

Updated: 2026-10-29 13:30 (the laptop agent as integrator)
Commit: fix/fix324-found-refresh (found.json's two stale seats; no code change)
Implemented: found refresh by hand: `tools/found_refresh.sh --dry-run` found exactly two open entries, the placed seats
of space:the-tomb-2 and space:the-tomb-4, "unexplained" since no shipped layer changed (the code that answers did);
`found.gd run` + `accept --all` took them; the layers stamp, which accept cleared, put back as it was (no layer changed).
Validation: on the desktop, `tests/run_all.sh --no-cache layout_pipeline_smoke discovery_smoke found_fresh_smoke`: 3 of 3
passed; `found.gd status` exit 0, a new run's diff 0 entries.
Next action: none; the verifier's next whole run.
Blockers / unverified: placed_holds() still trusts seats recorded by other code (follow-up idea above).

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
