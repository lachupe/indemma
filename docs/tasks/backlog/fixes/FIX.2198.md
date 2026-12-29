---
id: "FIX.2198"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["89d36e00b0d7d42bbfeeac566b3a147e"]
track: "UX & UI track"
verification: {"scenario": "see acceptance"}
topic_plan: "self"
fast_check: "wave4_text_core_smoke, wave4_dialogs_smoke"
deep_check: "landing gate"
implementers: ["005b2e50-c771-5afe-acc0-00004e09fa6d", "UX & UI"]
landed: "ae905d2e84ba 2026-12-28"
landed_work: "45d88ad5db21"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-28", "sha": "45d88ad5db21", "verdict": "land", "check": ["thing_card_smoke", "examine_popup_smoke"], "remaining": "Not tried live.", "source": "storage/topics/ux-ui/review-ui-reports-1228.md", "topic": {}, "recorded_by": "005b2e50-c771-5afe-acc0-00004e09fa6d", "landed": "ae905d2e84ba 2026-12-28"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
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

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
