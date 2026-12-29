---
id: "FEAT.726"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "Camera 726"
verification: {"scenario": "As shipped a run leaves the height alone; a wheel turn while moving sets only the moving height, one at rest only the resting height"}
topic_plan: "self"
fast_check: "tests/travel_zoom_smoke.gd"
deep_check: "tests/menu_smoke.gd, tests/map_smoke.gd, tests/third_person_camera_smoke.gd"
review: {"reviewer": "indemma-reviewer-medium (4f27666f-6f3a-47eb-94d0-8696c60e9855) + Fable (claude-fable-5-2)", "model": "inherit", "day": "2026-12-29", "sha": "a7b8d6d8ea", "verdict": "land", "check": ["travel_zoom_smoke", "menu_smoke", "map_smoke", "body_scale_smoke", "view_modes_smoke", "first_person_smoke", "third_person_camera_smoke"], "source": "storage/small-fixes-1225/review-726-final.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Camera 726"]
stage: "handed-over"
branch: "feat/726-high-view-moving-camera@a7b8d6d8ea21b3ee5d328edeabe44423c35374e6"
worktree: "mume3d-cam-726"
stage_note: "Fable + fresh reviews LAND, landing gate PASSED in 271 s, ADR 0594 published"
assignment: {"session": "Camera 726", "name": "Camera 726", "machine": "archalpha", "worktree": "mume3d-cam-726", "branch": "feat/726-high-view-moving-camera@a7b8d6d8ea21b3ee5d328edeabe44423c35374e6", "started": "2026-12-29T11:16:28Z"}
---

# FEAT.726 — High view: a setting for the camera on the move, with a resting height and a moving height
## Goal and scope

Request: the user, 2026-12-22: "high view. Actually third person is way better in exactly handling of the moving or running camera.
Somehow I am never satisfied with the height. ... It zooms out too much. Do we have a setting for that? In the global menu?"
Answer, 2026-12-22, to which choice is the default of the new setting: "Two heights".

Outcome: Settings > Camera & View has "Moving camera in the high view", under "Walking camera in third person", with four choices:

| Choice | What it does |
| --- | --- |
| Two heights (default) | One height for resting, one for moving. The wheel sets the one you are in. |
| One height | The camera never changes height by itself. |
| Out a little | Out to 1.25 times your height while moving. |
| Frame the route | As today. |

Not included: third person and first person (their proposals in the study are separate), a view shifted ahead (design D of the study).
Depends on: FIX.1422 and FIX.1423 (fix/camera-move-1222) on main.
Constraints: ADR 0381 (left drag pans; the reset restores following). FEAT.309 left the high view open ("ask"); this answers it.

Fact and owner: new row, proposed id camera.travel_size: how far out the camera stands while the character moves, and which height a wheel
turn sets. Owner src/runtime/world/travel_zoom.gd. It has no row today.

## Acceptance

Decided by the user:
- As shipped the choice is "Two heights". Until the wheel is turned while moving, a run or a walk does not change the height at all.
- A wheel turn while moving sets the moving height, one at rest sets the resting height, and neither changes the other. After that the
  camera goes to the moving height on the move and back to the resting height when it stops.
- The other three choices are in the setting and do what the table says.

Follows from it, proposed by the study (section 1.6), the builder may adjust with a reason:
- The moving height may be nearer than the resting one; neither goes under the wheel's own nearest size.
- One step every 2 s does not move the camera in and out, under any choice but "Frame the route".
- Both heights and the choice are saved per character and survive a restart. Escape and Reset view go to the resting height.
- A turn begun on the move belongs to the moving height until the wheel has rested about half a second.
- At a near height the figure stays well inside the picture on a run (the follow is tightened).
- A fight eases back to the resting height.

## Validation

- `tests/travel_zoom_smoke.gd` with a case for each choice and for both heights; `tests/menu_smoke.gd` for the setting;
  `tests/third_person_camera_smoke.gd` and `tests/map_smoke.gd` unchanged in what they protect.
- Rules in travel_zoom_smoke that state today's framing hold for "Frame the route" only.
- The user tries it in the game: the same road north and east with each choice, and one walk with a step every two seconds.

## Decisions and evidence

- Decided by the user, 2026-12-22, relayed by the session "Wrapping up", which put the question: the default is "Two heights"; the camera
  remembers one height for resting and one for moving, the wheel sets the one you are in, and it stays put until the wheel is turned while
  moving. The user was told that the other choices stay in Settings and that it is built later.
- Study: `<storage>/topics/ux-review-1221/camera-study.md`, section 1. By its formula any run of 2 to 4 rooms ended at size 68.6 whatever the
  own zoom, 3.3 times out from 21.
- The study is older than FIX.1422. That fix already gives the wheel its own size on the move (TravelZoom.turned(), choose(),
  forget_choice()), keeps the resting zoom through a run and holds longer between uneven steps. Read it first. Left to do: the camera still
  goes out by itself until the wheel is turned, the moving size is not saved as a height of its own, and there is no setting.
- Other places named by the study: CameraController (keep_view, saved_view, restore_view, chosen_base), OrbitRig (FOLLOW_RESPONSE),
  main_menu.gd. ADR to write with the build: the high view does not go out by itself.

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: none
Implemented: nothing
Validation: none
Next action: build it once fix/camera-move-1222 is on main. Not started on purpose: the user was told that it comes later.
Blockers / unverified: the numbers are computed, nobody has felt them in the game; trial proposed by the study: resting 26, moving 21.

## Request and proposal 2026-12-22

The user: 'high view. Actually third person is way better in exactly handling of the moving or running camera. Somehow I am never satisfied with the height. ... It zooms out too much. Do we have a setting for that? In the global menu?' Today there is none; a run goes to size 68.6 whatever the own zoom (3.3 times from 21). Proposal, not decided: Settings > Camera & View > 'Moving camera in the high view': My two heights (default; the wheel sets the resting or the moving height, whichever is active), One height, Out a little (1.25 times), Frame the route (as today). Trial: resting 26, moving 21. Waits for the user's answer. FEAT.309 left the high view open ('ask'). Study: <storage>/topics/ux-review-1221/camera-study.md

## Independent review 2026-12-29 · d53518a305 · indemma-reviewer-medium (e323b79e-a60d-4f3d-aa4a-e58aec8c5593)

- reviewer: indemma-reviewer-medium (e323b79e-a60d-4f3d-aa4a-e58aec8c5593)
- model: inherit
- day: 2026-12-29
- sha: d53518a305
- verdict: land
- check: travel_zoom_smoke, menu_smoke, map_smoke, body_scale_smoke, view_modes_smoke, first_person_smoke, third_person_camera_smoke
- source: storage/small-fixes-1225/review-726-pre2.md
- recorded_by: unregistered

## Independent review 2026-12-29 · a7b8d6d8ea · indemma-reviewer-medium (4f27666f-6f3a-47eb-94d0-8696c60e9855) + Fable (claude-fable-5-2)

- reviewer: indemma-reviewer-medium (4f27666f-6f3a-47eb-94d0-8696c60e9855) + Fable (claude-fable-5-2)
- model: inherit
- day: 2026-12-29
- sha: a7b8d6d8ea
- verdict: land
- check: travel_zoom_smoke, menu_smoke, map_smoke, body_scale_smoke, view_modes_smoke, first_person_smoke, third_person_camera_smoke
- source: storage/small-fixes-1225/review-726-final.md
- recorded_by: unregistered

## Handover 2026-12-29

Published ADR 0594 (The high view does not go out by itself). Applied Fable review (storage/small-fixes-1225/review-726-fable.md) P2-1/P2-2/P2-3 fixes; fresh review (storage/small-fixes-1225/review-726-final.md) LAND on a7b8d6d8ea; landing gate PASSED in 271 s. Deferred Fable follow-ups for after in-game trial: explicit wheel intent + single zoom owner (enables smooth wheel zoom), zoom/look weight in OrbitRig.at_rest(), pace-smoothed follow, and one Reduce camera movement switch.
