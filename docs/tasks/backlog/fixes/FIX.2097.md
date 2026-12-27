---
id: "FIX.2097"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "UX toolbox"
verification: {"scenario": "No button stands after the own hit-point bar; the wimpy line still drags and the key still works"}
topic_plan: "self"
fast_check: "unit_frame_smoke"
deep_check: "landing gate"
requests: []
dropped_requests: ["2b5651b9ca065a59b5e5ede1add715b7"]
review: {"reviewer": "Codex second", "model": "gpt-6.2-sol", "day": "2026-12-27", "sha": "5a67d108c166", "verdict": "land", "check": ["wimpy_bar_smoke"], "source": "storage/mapedits-1227/ui-review2.md", "topic": {}, "recorded_by": "01a2b849-5b39-7700-85b4-8a0a16b65ae4"}
implementers: ["01a2b849-5b39-7700-85b4-8a0a16b65ae4", "01a2b84a-c9a0-7783-93b5-f394b0197c22", "Side buttons", "Toolbox", "UX toolbox", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "handed-over"
branch: "feat/side-buttons-1227c@5a67d108c166dc5d837f1dd643de228bfc9430fc"
worktree: "mume3d-side-buttons"
stage_note: "90/90 landing checks passed, handover_check clean at identical SHA in mume3d-toolbox-check-1227. Eight views reviewed, corrected Who preview shown. User requests landing. Communications stays separate."
assignment: {"session": "01a2b849-5b39-7700-85b4-8a0a16b65ae4", "name": "UX toolbox", "machine": "archalpha", "worktree": "mume3d-side-buttons", "branch": "feat/side-buttons-1227c@5a67d108c166dc5d837f1dd643de228bfc9430fc", "started": "2026-12-27T18:34:15Z"}
---

# FIX.2097 — Remove the wimpy 999 heart button beside the own hit-point bar
## Goal and scope

Request (the user, 2026-12-27): "Remove the max hp button next to avatar btw."
Outcome: the gold heart after the own hit-point bar (`change wimpy 999`, flee at the first blow) is gone.

## Acceptance

- No button stands after the own hit-point bar.
- A click or drag on the bar still sets the wimpy; `#change wimpy 999` and a key bound to it still work.

## Validation

wimpy_bar_smoke, unit_frame_smoke.

## Decisions and evidence

- It is the only button beside the bar (request picture `2b5651b9ca065a59b5e5ede1add715b7`). It takes back the button part of FEAT.512 (the user, 2026-12-03: "there also needs to be a button and bind to set wimpy to 999"); the bind stays.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: own commit on feat/side-buttons-1227
Blockers / unverified: none

## Independent review 2026-12-27 · 4d50d3081fe2 · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 4d50d3081fe2
- verdict: land
- check: wimpy_bar_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Request link 2026-12-27

This picture belongs to FIX.2075 (status icon). It was cited here to identify the heart. The removal was requested separately in chat. (requests none. dropped 2b5651b9ca065a59b5e5ede1add715b7, which held camera in room 74 at 45:21.39:180.1:0:45.8)

## Independent review 2026-12-27 · 149402229bf8 · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 149402229bf8
- verdict: land
- check: wimpy_bar_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Independent review 2026-12-27 · c6b9c6d573ab · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: c6b9c6d573ab
- verdict: land
- check: wimpy_bar_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Independent review 2026-12-27 · 750c1c30595f · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 750c1c30595f
- verdict: land
- check: wimpy_bar_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4

## Independent review 2026-12-27 · 5a67d108c166 · Codex second

- reviewer: Codex second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 5a67d108c166
- verdict: land
- check: wimpy_bar_smoke
- source: storage/mapedits-1227/ui-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4
