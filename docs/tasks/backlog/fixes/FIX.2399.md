---
id: "FIX.2399"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "From 5944 at noon the Caravanserai's house casts a shadow on the grass, as the trees and fences near it do"}
topic_plan: "self"
fast_check: "a smoke that a house model standing in the open casts"
deep_check: "picture from the camera of MAPEDIT.1611 at noon"
implementers: ["46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "Hardening"]
landed: "902104af90df 2026-12-30"
landed_work: "902104af90df"
review: {"reviewer": "indemma-reviewer (fresh agent)", "day": "2026-12-30", "sha": "902104af90df", "verdict": "land", "check": ["named_house_lid_smoke"], "remaining": "At the MAPEDIT.1611 camera (5944, noon) the Caravanserai's house still shows no shadow: it stands about 77 from the eye, past the sun-shadow reach of about 75 there (MapLighting.shadow_reach). Either the reach changes, with its cost measured, or the user accepts the shadow only from cameras whose reach covers the house.", "source": "<storage>/topics/hardening-1230/review-FIX.2399.md", "topic": {}, "recorded_by": "46f91bd7-5e26-53a3-a65b-c0a9a926bf40", "landed": "902104af90df 2026-12-30"}
stage: "live"
stage_note: "Missing to close: the rest of the work: At the MAPEDIT.1611 camera (5944, noon) the Caravanserai's house still shows no shadow: it stands about 77 from the eye, past the sun-shadow reach of about 75 there (MapLighting.shadow_reach). Either the reach changes, with its cost measured, or the user accepts the shadow only from cameras whose reach covers the house.; camera unclear: the text of FIX.2399 names MAPEDIT.1611; say whose request it is with task_index.py set FIX.2399 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 From 5944 at noon the Caravanserai's house casts a shadow on the grass, as the trees and fences near it do"
---

# FIX.2399 — The Caravanserai's house casts no shadow on the grass
## Goal and scope

Request: split from MAPEDIT.1611 on 2026-12-30, whose own request (ground and place of the house) is met.
Outcome: the Caravanserai's house (model on 6164) casts a shadow in daylight like the trees and fences near it. Cause unknown; check whether other house models standing in the open share it.

## Acceptance

- From 5944 at noon, at the camera of MAPEDIT.1611, the house casts a shadow on the grass.
- Other house models standing alone in the open do too, or are listed.

Capture rooms: 5944 6164

## Evidence

- <storage>/topics/mapfix-1230/shots/MAPEDIT.1611/5944-player.png
- The note of 2026-12-30 on MAPEDIT.1611.

## Note 2026-12-30

Not the cause (read in the code, 12-30): a missing DrawReach.cast() in PortalIcon.place_model; a new MeshInstance3D casts by default. Seen: storage/rented/results/main-1230-054448-4067215/pics/cv-wide-ne.png, the house has no shadow while the loose door leaf and the trees beside it do. Next: a probe on scratch/shadow-probe-2399 lists the house's pieces with cast_shadow, layers and material.

## Independent review 2026-12-30 · 902104af90df · indemma-reviewer (fresh agent)

- reviewer: indemma-reviewer (fresh agent)
- day: 2026-12-30
- sha: 902104af90df
- verdict: land
- check: named_house_lid_smoke
- remaining: At the MAPEDIT.1611 camera (5944, noon) the Caravanserai's house still shows no shadow: it stands about 77 from the eye, past the sun-shadow reach of about 75 there (MapLighting.shadow_reach). Either the reach changes, with its cost measured, or the user accepts the shadow only from cameras whose reach covers the house.
- source: <storage>/topics/hardening-1230/review-FIX.2399.md
- recorded_by: 46f91bd7-5e26-53a3-a65b-c0a9a926bf40
