---
id: "FIX.1410"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Rael's Alcove in Dwaling shows the hill houses on the drawn ground without a square turf patch"}
topic_plan: "self"
fast_check: "house roof smoke"
deep_check: "picture of Rael's Alcove after landing"
landed: "a1958a8322fe 2026-12-22"
landed_work: "36cf47104c5f"
implementers: ["91013d92-6920-40ba-89b2-c14c56704d00", "House kit"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["smial_roofs_smoke", "named_house_lid_smoke"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "a1958a8322fe 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: camera unclear: the text of FIX.1410 names FIX.1289; say whose request it is with task_index.py set FIX.1410 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 Rael's Alcove in Dwaling shows the hill houses on the drawn ground without a square turf patch"
requests: []
dropped_requests: ["FIX.1289"]
---

# FIX.1410 — Hill houses in an instance lie on a square turf patch of their own (Rael's Alcove in Dwaling, 22 houses in 13 instances): MapRoof lays its apron although the frame has land
## Goal and scope

Request: split from FIX.1289 by Big Stabilization, 2026-12-22 (evidence below).
Outcome: a hill house in an instance stands on the land of its frame, without a turf patch of its own. World houses and planned houses stay as they are.
Depends on: none

## Acceptance

- No turf apron is laid under a hill house whose frame has baked land (22 houses in 13 instances, Rael's Alcove in Dwaling first).
- A hill house whose frame has no land there, and every house in the open world, keeps its apron.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Evidence and plan 2026-12-22

Split from FIX.1289 (the holes under the Dunland huts, gone on main). Picture: <storage>/topics/stabilize-1221/shots/FIX.1289/dwaling-square.png, upper left (17233, orbit 180). Cause: MapRoof.build_turf_model() lays a TurfApron because on_house_floor() is false for a smial with no named model; it takes the fallback colour Smial.TURF #666b5a where the outside room is paving. The frame's land is baked under it. Count: 22 houses in 13 instances share their frame with a room that could see it. Proposed: no apron where the frame has land (on_house_floor() asks FrameLandFile.has() for the lid's frame, legend_house.gd passes the parent frame); world and planned houses unchanged; no bake. To accept with it: the raised turf bank and the worn earth at the door go too in those instances. Needs src/runtime/rooms/map_roof.gd, held by House Kit. Full plan with the smoke to write: <storage>/topics/stabilize-1221/plans/FIX.1289-hut-patch.md. Views: 17233:orbit:180:0.8:50, 17235:orbit:0:0.8:50, 119749, 2444.

## Note 2026-12-22

House kit takes it, 2026-12-22: after feat/house-cities-1221 and feat/house-kit-parts-1221 meet, together with FIX.1360 (same file, map_roof.gd). Plan: storage topics/stabilize-1221/plans/FIX.1289-hut-patch.md

## Note 2026-12-22

House Kit took it (board e694c70f86e1): after their two open branches on map_roof.gd meet, together with FIX.1360.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: smial_roofs_smoke, named_house_lid_smoke
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered

## Request link 2026-12-23

Split from FIX.1289 by the Big Stabilization session (2026-12-22); FIX.1289's cameras show the holes under the Dunland huts, not this turf square (requests none. dropped FIX.1289, which held camera in room 13230 at 5003.22:79.6:2493.93:1.6:44; camera in room 13228 at 5012.28:9.36:2366.86:192.4:14.3)
