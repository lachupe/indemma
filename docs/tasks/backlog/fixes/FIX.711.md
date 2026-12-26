---
id: "FIX.711"
kind: "fix"
status: "needs-decision"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
stage: "in-progress"
branch: "fix/711-higher-land-face-1225"
worktree: "mume3d-bf-711"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-711", "branch": "fix/711-higher-land-face-1225", "started": "2026-12-25T13:02:59Z"}
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "89c8481869c9", "verdict": "hold", "check": ["frame_land_made_up_smoke", "land_holes_smoke"], "remaining": "build the sight triangles only where land is raised, on the worker thread; then pictures", "source": "storage/topics/bugfixing-1224b/review-independent-711.md", "holders": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
---

# FIX.711 — Ost-in-Edhil, a few rooms south of the bridge: closed west side to rooms on higher land, nothing drawn in the west rooms seen from the lower level
## Goal and scope

The user, 2026-11-29: "going in Ost-in-Edhil from that bridge, a few rooms south there is a wall to the west and one exit up, I think.
Rooms to the west are lower parts of the higher terrain, but when standing on the lower level there is nothing in the rooms west."
Room ids not yet found: start at the bridge into Ost-in-Edhil, walk south a few rooms to the room whose west side is closed and that has an
exit up. Likely block B5 (a closed side drawn as nothing) or B7 (the land of rooms on another level not drawn from below): check which.

## Acceptance

- From the lower room, the rooms to the west show their land (the higher terrain's lower parts) and the closed west side shows as a face.

## Validation

A before/after capture from the lower room looking west.

Named checks: a new test: test_lower_level_land_seen_from_below.py (to be written by the fix: land of rooms on a higher level is drawn when seen from the lower room, and a closed side shows a face).

## Decisions and evidence

Reported in chat; no capture yet.

## Handoff / resume

Updated: 2026-11-29 (+01:00)
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet (filed).
Validation: none.
Next action: find the room ids on the map.
Blockers / unverified: room ids

## Capture

Room: unknown, ask the ticket's owner (the room a few south of the bridge into Ost-in-Edhil; look from it to the west).
## State 2026-12-17 (old-bugs batch 11): the rooms

From the bridge: 12833 On a Plank Bridge, 12834 East of a Small Bridge, up to 12638 Ost-in-Edhil's Gate, south 13320 Remnants of the City
Gate, 13305 Cobblestone Street, then 13304 Remains of the City Steps: exits north, south, east and up (13326 In the Shadow of the
Citadel, the plaza level); its west side is closed (edges.json.gz `13304:west|`, kind closed, no exit, nothing across). The rooms west of
it are the ruined shops' ground floors under that plaza: 13318 Remiss Armoury (up 13330), 13313 Regressed Emporium (up 13332), 13307
Grotesque Remains of a Grocery (up 13328), with the street 13312 beyond.
Picture wanted on today's main: from 13304 at eye height looking west (and northwest, southwest), noon; one from 13326 looking east down
to 13304. Then tell B5 (a closed side drawn as nothing) from B7 (another level's land not drawn from below).

## Diagnosis 2026-12-25 (no code change)

Not B5/B7 missing data: in space:ost-in-edhil the column directly west of 13304 (lattice 293.5,-194.5) has no storey-0 room; its land takes the plaza room 13326 (storey 1, 4.6). With storey 0 shown FrameLand.drawn_heights() lowers every higher-storey point to the storey cut (0 + CUT_RISE 0.15), so from 13304 it is flat ground with no face on the closed west side. Read from data/world/frame_land.bin; not seen in game. Meeting the acceptance means land standing above the shown storey's cut, which changes the FEAT.231 storey cut for every frame and the guarded rule in tests/frame_land_made_up_smoke.gd (no land over its cut). Needs the user's decision: may higher-storey land stand whole, with faces, where its column holds no room of the shown storey or below (it can then hide rooms behind it from the camera)? Discovery hiding the western shops was not ruled out.

## User decision 2026-12-25

Asked: may higher ground with no room at or below the shown level under it stand at full height with a rock face (recommended: yes, judged on pictures; caveat: it may hide rooms behind it, and the rule changes everywhere)? The user: "Yes".

## Note 2026-12-25

Branch fix/711-1225: land of a higher storey is cut only over a frame room at or below the shown level (ADR 0552). Acceptance not verified: judge on pictures after the bake (13304 looking west to 13326; hidden rooms behind tall ground in terraced towns and cave frames; dry beds of higher water with no room under).

## Independent review 2026-12-25 · b3f815140a2f · verify-reviewer-1225

- reviewer: verify-reviewer-1225
- model: sonnet
- day: 2026-12-25
- sha: b3f815140a2f
- verdict: land
- check: frame_land_made_up_smoke
- remaining: Judge pictures after the bake (13304 looking west to 13326; hidden rooms; dry beds of higher water). Merge main first: docstring conflict in bake/side_pieces/frame_land.py. Smoke not run by the reviewer; the gather_state beneath wiring has no test.
- source: message: verify-reviewer-1225 review of fix/711-1225, 2026-12-25
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Bugfixing 12-25: round 1 held by the main session

35a05c01ee makes 154 spaces' raised land stand whole. Ost-in-Edhil is right in kind, but the stair at 13304 now runs into the raised ground, the face looks like flat earth, and in Moria 34290 the rock covers a room's arches and wall (storage/topics/bugfixing-1224b/711-before-after.png). Round 2: only under the open sky, the stair's corridor stays free, the frame's own rock face.

## Taken over 2026-12-25

Session 945cc9a8 gave this ticket to Bugfixing (its answers 9de172808ca6 and da24d22ba074). FIX.711: its branch fix/711-1225 is not to be landed again; round 2 on fix/711-higher-land-face-1225 narrows the user's Yes to land outdoors, which the user is to be told when it is shown. FIX.1719: joined on fix/1719-joined-1225 from 9c0b7f8a44 and cfb46a517a.

## Independent review 2026-12-25 · 426a7815f51d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 426a7815f51d
- verdict: hold
- check: land_holes_smoke
- remaining: pictures: the figure in sight in 108079, Tharbad, Ost, Rivendell
- source: storage/topics/bugfixing-1224b/review-independent-711.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-25 · 89c8481869c9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 89c8481869c9
- verdict: hold
- check: frame_land_made_up_smoke, land_holes_smoke
- remaining: build the sight triangles only where land is raised, on the worker thread; then pictures
- source: storage/topics/bugfixing-1224b/review-independent-711.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
