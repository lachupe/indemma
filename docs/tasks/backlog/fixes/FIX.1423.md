---
id: "FIX.1423"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Settings \u203a Mouse & Controls: the text under Invert vertical look (Y) matches what the ticked setting does"}
topic_plan: "self"
fast_check: "tests/travel_zoom_smoke.gd"
deep_check: "tests/third_person_camera_smoke.gd"
landed: "28bf180c652b 2026-12-23"
landed_work: "f7f6e15f43fe"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Client session", "Game UX/UI", "UX & UI track: finish and land", "f708b176-5c50-4943-8d0a-8f53ec85d8a5"]
review: {"reviewer": "fresh reviewer agents (indemma-reviewer), several rounds", "model": "opus,sonnet", "day": "2026-12-23", "sha": "ae736ceacd5a", "verdict": "land", "check": ["wave5_ux_smoke"], "source": "side-session notes 2026-12-22: review-final-ux-1222.md, recorded again after the landing cleared the entry", "landed": "28bf180c652b 2026-12-23", "topic": {}, "recorded_by": "f708b176-5c50-4943-8d0a-8f53ec85d8a5"}
closed: "2026-12-23"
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

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: wave5_ux_smoke
- source: side-session notes 2026-12-22 and 23: review-final-ux-1222.md, review-deltas-1222.md
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5

## Independent review 2026-12-23 · ae736ceacd5a · fresh reviewer agents (indemma-reviewer), several rounds

- reviewer: fresh reviewer agents (indemma-reviewer), several rounds
- model: opus,sonnet
- day: 2026-12-23
- sha: ae736ceacd5a
- verdict: land
- check: wave5_ux_smoke
- source: side-session notes 2026-12-22: review-final-ux-1222.md, recorded again after the landing cleared the entry
- recorded_by: f708b176-5c50-4943-8d0a-8f53ec85d8a5
