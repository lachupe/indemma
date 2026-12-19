---
id: "FIX.1103"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
branch: "main"
stage_note: "Laptop stabilization round 2, 2026-12-19"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T10:03:11Z"}
---

# FIX.1103 — Camera line through the land at 8223 Mountain Peak (2 of 144 poses) after pkg29
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation
Named checks: camera_keep_out_smoke and camera_keep_out_lines_smoke assert that the camera line never passes through the land at any pose of the 144-pose sweep.

## Decisions and evidence

camera_keep_out at 8223 (Mountain Peak): 2 of 144 poses with the line 0.03 inside the land (OrbitRig.kept). Not fixed in this round; not yet known whether it predates pkg29.

## Handoff / resume

Updated: 2026-12-12 Europe
Commit: branch fix/pkg29-map-reds
Implemented: nothing.
Validation: quick_gate plain on the branch (see PLEASE LAND)
Next action: run camera_keep_out on pre-pkg29 data to see if it predates pkg29, then fix OrbitRig.kept at the root.
Blockers / unverified: open

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: At 8223 (Mountain Peak) the line from the camera to the body is clear of the land in every pose (2 of 144 through it, worst -0.03)

Log: <storage>/tmp/indemma-gate-2266057/main-map/camera_keep_out_smoke.log. pkg29's landing gate did not run this test.

## Capture

Capture rooms: 8223
Capture views: far
Look from the south at the Mountain Peak.
