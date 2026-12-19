---
id: "FIX.1103"
kind: "fix"
status: "done"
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

Updated: 2026-12-19 Europe/Berlin
Commit: none (records only)
Implemented: nothing; green on current main.
Validation: camera_keep_out_smoke green on main 4171ecc092 (test machine, current store): 8223 Mountain Peak 0 of 144 poses with the line through the land; ok, 147 checks ran.
Next action: none. Closed. File a fresh recurrence if it returns.
Blockers / unverified: why it went green: OrbitRig.kept() and its readers are unchanged since 028fef2d33 (v0.2.1, still red); only input and zoom code changed in camera_rig.gd. So the bakes since moved the land at 8223. The sampling holes kept() documents (a blade narrower than KEEP_COARSE steps) remain by design.

## Found 2026-12-12 (release map tier on main ca67ec5aba, pkg29; blocks v0.2.0 by the user's hold)

    ERROR: FAIL: At 8223 (Mountain Peak) the line from the camera to the body is clear of the land in every pose (2 of 144 through it, worst -0.03)

Log: <storage>/tmp/indemma-gate-2266057/main-map/camera_keep_out_smoke.log. pkg29's landing gate did not run this test.

## Capture

Capture rooms: 8223
Capture views: far
Look from the south at the Mountain Peak.

## Closed 2026-12-19 (Laptop stabilization round 2)

Release map tier test on the test machine, main 4171ecc092, current store:

    8223 Mountain Peak: 144 poses, the camera in the land in 0 (worst 0.00), the line to the body through the land in 0 (worst 0.00), through rock in 0, through a mesh of no known kind in 0
    At 8223 0 of 144 third-person poses leave the land in the line to its cut
    test_support: ok, 147 checks ran (0 FAIL; the reading-cost check SKIPPED as the machine was busy)

Red on ca67ec5aba (v0.2.0) and 028fef2d33 (v0.2.1). `git diff 028fef2d33 4171ecc092 -- src/runtime/world/camera_rig.gd` touches only input, wheel zoom and align_yaw, not kept(), read_line(), widen() or line_asks(); third_person_camera.gd and sight_land.gd are unchanged. The change is in the baked land at 8223. FIX.1125 (the same red, P2) is closed as its duplicate.
