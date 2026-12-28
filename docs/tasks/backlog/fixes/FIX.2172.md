---
id: "FIX.2172"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
review: {"reviewer": "small-fixes-review", "model": "claude-opus-5-6", "day": "2026-12-28", "sha": "e210bf335bf8", "verdict": "land", "check": ["group_cards_drag_smoke", "hud_lower_right_smoke"], "source": "<storage>/readings/hardening-five-1227/review-2115-2146.md", "topic": {}, "recorded_by": "1d3cc1f5-008d-4257-be83-b46dd4ebb562"}
verification: {"test": "group_cards_drag_smoke"}
topic_plan: "self"
fast_check: "group_cards_drag_smoke"
deep_check: "none: the smoke drives the real control"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Bugfixing", "Live session bugs"]
stage: "handed-over"
branch: "fix/red-smokes-1228@e210bf335b"
worktree: "mume3d"
stage_note: "PLEASE LAND sent; taken over from Live session bugs 12-28"
assignment: {"session": "Bugfixing", "name": "Bugfixing", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/red-smokes-1228@e210bf335b", "started": "2026-12-28T12:55:54Z"}
---

# FIX.2172 — Dragging the last small group bar onto a card does not swap them (group_cards_drag_smoke is red on main)
## Goal and scope

Request: found on 2026-12-28 while checking a branch; `group_cards_drag_smoke` was red on main 57462a6cf2 (4 checks). Not reported by the user.
Outcome: every group card and small bar can be clicked and dragged, also near the lower right corner.
Cause: the invisible 120 px box for effect notices (`EffectNotices`) took every press, even with no notice on show. The wider corner of FEAT.812 stretched it over the cards.
Remaining: a notice on show still takes the pointer over its row for its 6-10 s.

## Acceptance

- With no notice on show, the pointer reaches what lies under the box.
- The last small bar can be dragged onto a card.

## Validation

group_cards_drag_smoke, hud_lower_right_smoke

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

## Independent review 2026-12-28 · e210bf335bf8 · small-fixes-review

- reviewer: small-fixes-review
- model: claude-opus-5-6
- day: 2026-12-28
- sha: e210bf335bf8
- verdict: land
- check: group_cards_drag_smoke, hud_lower_right_smoke
- source: <storage>/readings/hardening-five-1227/review-2115-2146.md
- recorded_by: 1d3cc1f5-008d-4257-be83-b46dd4ebb562
