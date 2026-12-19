---
id: "FIX.1102"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "main"
stage_note: "Laptop stabilization round 2, 2026-12-19"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T10:03:05Z"}
---

# FIX.1102 — Ring 0 land off its height in 3.1% of cut quads after pkg29 (worst 2.44 at 3762,1191)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: ring0_tiles_smoke and land_rings_smoke assert that ring 0 land of every cut quad stays on its height within a set tolerance, as a rule over the baked world.

## Decisions and evidence

float_smoke: 191 of 6139 points off vs the 0.031 share (190); worst 2.44 at (3762.451,1191.04) near room 4770. The same 191 showed on 06ba917e97 with pre-pkg29 bake data, so pkg29 did not cause it. Root not found in this round; land/planes work. Ceiling not raised.

## Handoff / resume

Updated: 2026-12-19 Europe/Berlin
Commit: none (records only)
Implemented: nothing; the check that was red no longer exists.
Validation: float_smoke green on main 4171ecc092 (test machine, current store, --quads=1000 as the map tier runs it): ok, 15 checks ran.
Next action: none. Closed.
Blockers / unverified: the 2.7% of ring 0's cut-quad points off at() remain as the mesh leaves them (one vertex per lattice corner); a mesh with a vertex on each side of a cut line would be new work, not this red.

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: ring 0's drawn land is at() in the cut quads within 0.1 but for 3.1% (191 of 6139 off, worst 2.44 at (3762.451, 1191.04))
    ERROR: FAIL: ring 0's drawn land is at() in the cut quads within 0.1 but for 3.1% (191 of 6139 off, worst 2.44 at (3762.451, 1191.04))

Log: <storage>/tmp/indemma-gate-2266057/main-map/float_smoke.log. pkg29's landing gate did not run this test.

## Closed 2026-12-19 (Laptop stabilization round 2)

The red check was the held share OTHER_MOST (3.1%) of ring 0's points off at(). The user, 2026-12-16, on float_smoke's 3.18% against that share: "Remove the share check" (commit 9f553ef70c: the share was map state, AGENTS principle 2). The rule checks stay and hold on main 4171ecc092 with the current store:

    Sampling about 1000 of 18902 cut quads: every 18-th from the 1-th (--seed=19)
    Cut quads: 1051, points: 6186; ring 0 off at() by more than 0.1: before 1240, after 144 (worst 2.88), by a cut's loose end 90, in a quad of more lines 17
    test_support: ok, 15 checks ran

Full map (every cut quad, first pass): 111256 points, before 23788, after 3048, loose ends 1367 (1.2%, under LOOSE_MOST 2.3%), more lines 690; far fewer than before holds. Closed by the user's decision and the green rule checks; no code change.
