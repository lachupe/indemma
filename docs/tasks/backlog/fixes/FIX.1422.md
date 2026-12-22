---
id: "FIX.1422"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Game UX/UI"
verification: {"scenario": "On a steady run a wheel notch stays on screen and the resting zoom is unchanged after stopping; one step every 2 s does not move the camera in and out"}
topic_plan: "self"
fast_check: "tests/travel_zoom_smoke.gd"
deep_check: "tests/third_person_camera_smoke.gd"
stage: "handed-over"
branch: "fix/camera-move-1222@0df31b5993ec2fc4f0daba67a6bcfe81c5679b1b"
worktree: "mume3d-camera1222"
stage_note: "Two reviews, the second LAND after tests (<storage>/topics/ux-review-1221/review-1422b.md); after it only tests/map_smoke.gd changed (waits for the room a teleport ends in). 12 smokes green: 6 on 9bd798b4a6, map, hud, view_modes, first_person, architecture on this commit. camera_edge_smoke (tier parked) is red with the same two checks and numbers on a branch without these changes. No landing gate (night order). No bake."
assignment: {"session": "96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "name": "Game UX/UI", "machine": "archalpha", "worktree": "mume3d-camera1222", "branch": "fix/camera-move-1222@0df31b5993ec2fc4f0daba67a6bcfe81c5679b1b", "started": "2026-12-22T07:12:05Z"}
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI"]
review: {"reviewer": "fresh reviewer agent (indemma-reviewer)", "model": "opus", "day": "2026-12-22", "sha": "0df31b5993ec", "verdict": "land", "check": ["travel_zoom_smoke"], "source": "side-session notes, review-six-tips-1222.md, 2026-12-22", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
---

# FIX.1422 — Camera on the move: the wheel is undone while you run and spoils your resting zoom; a slow walk pumps in and out
## Goal and scope

Request: the user, 2026-12-22: "I keep zooming out a bit, when it's queiet And i keep zooming in and constantly willing that it
will zoom back in as soon as i start spamming. It zooms out too much."
Outcome: in the high view the wheel on a run sets one fixed height on the move, for the session, nearer than the resting zoom if the
player wants; at rest it sets the resting zoom; Reset view and a new framing clear the height on the move. Steps at an even pace never
send the camera in and out.
Not included: saving the height and the other choices in Settings (FEAT.726). Known and left: a notch after a door that cuts the
camera, before the next step, sets the resting zoom; one height serves caves and open land.

Fact and owner: `camera.moving_size`, `src/runtime/world/travel_zoom.gd`

## Acceptance

- On a steady run in the high view a wheel notch stays on the screen; after the stop the resting zoom is what it was before the run.
- No path sets a resting zoom nearer than the wheel's own limit of the view.
- Steps at an even pace, from 4 a second to one every 2.5 s, never send the camera in and out, in the high view or third person.
- After a fast run the camera comes back no later than today.

## Validation

`tests/travel_zoom_smoke.gd`, `tests/map_smoke.gd`, `tests/third_person_camera_smoke.gd`, `tests/examine_popup_smoke.gd`, `tests/body_scale_smoke.gd`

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

## Finding 2026-12-22

The user, 2026-12-22: 'I keep zooming out a bit, when it's queiet And i keep zooming in and constantly willing that it will zoom back in as soon as i start spamming.' Cause 1, camera_controller.gd:735-736: a wheel notch during a run is divided by the pace's scale into the base; travel_zoom.gd goal_of() then goes back out to the same cap (68.6), so the notch vanishes on screen but the resting zoom has shrunk (computed: five notches, 21 to 12.4), and it can fall under OrbitRig.CLOSEST (8). Cause 2, travel_zoom.gd moving(): steps up to 2.6 s apart (STEADY_GAP_MS) count as steady but the hold is 1.2 s (HOLD_MS), so a step every 1.3 to 2.6 s sends the camera out and in each time, in third person too. Read and computed, not tried in the game: write a rule test that shows each before the repair. Same branch as the high view setting. Study: <storage>/topics/ux-review-1221/camera-study.md

## Built 2026-12-22

fix/camera-move-1222 @ 23fe0665eb (FIX.1422 at 99fede119f, FIX.1423 on top), never compiled or run. A wheel turn during a run sets the pace's own size for the session (TravelZoom.chosen), the resting zoom stays; one time, HOLD_MS 1.2 s, for both the steady gap and the hold, so steps slower than one per 1.2 s no longer open the view. Modelled: 12, 9 and 7 swings in 24 s at a step every 1.5, 2, 2.5 s before, none after; the return after a fast run as today. Open: no way back to the automatic size but the wheel. Next: fresh review, then tests.

## Reviewed and repaired 2026-12-22

First review: fix first (<storage>/topics/ux-review-1221/review-1422.md). Repaired: fix/camera-move-1222 @ 6af4ee5f41 on main bce1b9c746. On a run in the high view the wheel always sets the size on the move, which may be nearer than the resting zoom; it is one fixed height for every run, for the session, until the high view is reset (Escape, Reset view). The view opens at steps up to 1.2 s apart and then holds 1.5 times the longest of the last three gaps, 1.2 to 2.6 s. Model: even steps never pump; one step 1.25 s late barely moves it, 1.3 s dips as before the branch. Next: a second look by a fresh reviewer, then tests. FEAT.726 is left with saving the height and the other choices.

## Independent review 2026-12-22 · 0df31b5993ec · fresh reviewer agent (indemma-reviewer)

- reviewer: fresh reviewer agent (indemma-reviewer)
- model: opus
- day: 2026-12-22
- sha: 0df31b5993ec
- verdict: land
- check: travel_zoom_smoke
- source: side-session notes, review-six-tips-1222.md, 2026-12-22
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
