---
id: "FIX.1423"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Game UX/UI"
verification: {"scenario": "Settings \u203a Mouse & Controls: the text under Invert vertical look (Y) matches what the ticked setting does"}
topic_plan: "self"
fast_check: "tests/travel_zoom_smoke.gd"
deep_check: "tests/third_person_camera_smoke.gd"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI"]
stage: "handed-over"
branch: "fix/camera-move-1222@0df31b5993ec2fc4f0daba67a6bcfe81c5679b1b"
worktree: "mume3d-camera1222"
stage_note: "Two reviews, the second LAND after tests (<storage>/topics/ux-review-1221/review-1422b.md); after it only tests/map_smoke.gd changed (waits for the room a teleport ends in). 12 smokes green: 6 on 9bd798b4a6, map, hud, view_modes, first_person, architecture on this commit. camera_edge_smoke (tier parked) is red with the same two checks and numbers on a branch without these changes. No landing gate (night order). No bake."
assignment: {"session": "96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "name": "Game UX/UI", "machine": "archalpha", "worktree": "mume3d-camera1222", "branch": "fix/camera-move-1222@0df31b5993ec2fc4f0daba67a6bcfe81c5679b1b", "started": "2026-12-22T07:12:19Z"}
---

# FIX.1423 — Settings: the help text of Invert vertical look (Y) describes the setting switched off
## Goal and scope

Request: found by the camera study the user asked for on 2026-12-22 ("missing settings? inverted mouse etc").
Outcome: the help text of "Invert vertical look (Y)" and of the rows beside it says what the setting does when ticked. Text only.

## Acceptance

- With the setting ticked, pushing the mouse forward looks down in first person and in the orbit camera, and the text says so.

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

input_settings_page.gd:36 says 'Push mouse forward to look up'; first_person_view.gd:86-88 does that with invert OFF. With it on, forward looks down. Put it on the branch of FIX.1422 (camera on the move).
