---
id: "FIX.2198"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "UX & UI"
requests: ["89d36e00b0d7d42bbfeeac566b3a147e"]
track: "UX & UI track"
verification: {"scenario": "see acceptance"}
topic_plan: "self"
fast_check: "wave4_text_core_smoke, wave4_dialogs_smoke"
deep_check: "landing gate"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-28", "sha": "45d88ad5db21", "verdict": "land", "check": ["thing_card_smoke", "examine_popup_smoke"], "remaining": "Not tried live.", "source": "storage/topics/ux-ui/review-ui-reports-1228.md", "topic": {}, "recorded_by": "005b2e50-c771-5afe-acc0-00004e09fa6d"}
implementers: ["005b2e50-c771-5afe-acc0-00004e09fa6d", "UX & UI"]
stage: "baking"
branch: "feat/ui-reports-1228@45d88ad5db"
worktree: "mume3d-uxui"
stage_note: "package nb7"
assignment: {"session": "005b2e50-c771-5afe-acc0-00004e09fa6d", "name": "UX & UI", "machine": "archalpha", "worktree": "mume3d-uxui", "branch": "feat/ui-reports-1228@45d88ad5db", "started": "2026-12-28T19:15:51Z"}
---

# FIX.2198 — Right-click on a carp highlights it but leaves the player with No target at A Big Pond

## Goal and scope

Check the two identical targets and the world and text click paths against FEAT.797.

## Acceptance

- The target ring, HUD and action recipient agree after the click. Examine still works.

## Validation

Capture rooms: 84

## Covers

Blue Mountains, 2026-12-28. Reporter 86c4c606.

| Room | Request | Picture |
| --- | --- | --- |
| A Big Pond (84) | right mouse button does not set target | <keep>/finds/request-pictures/89d36e00b0d7d42bbfeeac566b3a147e.webp |

The first of two carp has a yellow ring and the HUD says target Carp. Chat has two No target messages. Reproduce in isolation and check world and text clicks against FEAT.797 before changing behavior. The still cannot establish the order of the clicks.

## Independent review 2026-12-28 · 45d88ad5db21 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-28
- sha: 45d88ad5db21
- verdict: land
- check: thing_card_smoke, examine_popup_smoke
- remaining: Not tried live.
- source: storage/topics/ux-ui/review-ui-reports-1228.md
- recorded_by: 005b2e50-c771-5afe-acc0-00004e09fa6d
