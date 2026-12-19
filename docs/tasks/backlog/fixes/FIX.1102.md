---
id: "FIX.1102"
kind: "fix"
status: "open"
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

Updated: 2026-12-12 Europe
Commit: branch fix/pkg29-map-reds
Implemented: nothing.
Validation: quick_gate plain on the branch (see PLEASE LAND)
Next action: a land/planes worker finds why the ring-0 points near 4770 float.
Blockers / unverified: open

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: ring 0's drawn land is at() in the cut quads within 0.1 but for 3.1% (191 of 6139 off, worst 2.44 at (3762.451, 1191.04))
    ERROR: FAIL: ring 0's drawn land is at() in the cut quads within 0.1 but for 3.1% (191 of 6139 off, worst 2.44 at (3762.451, 1191.04))

Log: <storage>/tmp/indemma-gate-2266057/main-map/float_smoke.log. pkg29's landing gate did not run this test.
