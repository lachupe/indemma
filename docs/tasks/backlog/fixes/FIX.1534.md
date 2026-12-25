---
id: "FIX.1534"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["64000360554edf060e551e2d485824b1"]
verification: {"scenario": "Releasing the left button anywhere (over a window, outside the game, after focus loss) ends the drag"}
topic_plan: "self"
fast_check: "a smoke that presses over the map and releases over a window or loses focus"
deep_check: "tools/quick_gate.sh --landing"
landed: "7b5b5bfcce8b 2026-12-24"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "a Sonnet worker led by the Bugfixing session, which wrote the last commits", "mume-9f"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "0786aa6219ee", "verdict": "land", "check": ["drag_release_smoke"], "source": "<storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session", "landed": "7b5b5bfcce8b 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1534 — Left mouse button stays held: in high view every mouse move pans the map
## Goal and scope

Request: the user in play, 2026-12-22: "Somehow I cannot "unclick" the left mouse. In high viev every mouse move panes the map"
Outcome: releasing the left button always ends the drag.
Depends on: not analysed yet
Constraints: not analysed yet

Fact and owner: not analysed yet

## Acceptance

- releasing the left button always ends the drag.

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

## Request

The user in play, 2026-12-22, version 0.3.0, at Under the Bridge (11595), verbatim: "Somehow I cannot "unclick" the left mouse. In high viev every mouse move panes the map"

| Request | Room | Words | Picture |
| --- | --- | --- | --- |
| 64000360554edf060e551e2d485824b1 | 11595 | Somehow I cannot "unclick" the left mouse. In high viev every mouse move panes the map | <keep>/finds/request-pictures/64000360554edf060e551e2d485824b1.webp |

Capture rooms: 11595

Done when: releasing the left button always ends the drag.

## Note 2026-12-23

Reading only, cause NOT proven (side session, stood down): left-button state is kept in camera_rig.gd (_primary_down, _alt_orbit_down), InputBindings.Pointer.held and minimap.gd _dragging. The rig clears _primary_down in _input before windows see the release, but with preview=true, so Pointer.held keeps its entry when a window swallows the release; world panning also needs the motion's own button_mask, so a stale held entry alone should not pan. Check next: minimap motion against the real mask, map_explorer.gd focus-out, a mask the engine leaves set after a release outside the game.

## Independent review 2026-12-23 · eeba8a585a85 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: eeba8a585a85
- verdict: land
- check: drag_release_smoke
- source: <storage>/topics/bugfixing-1223/review-mouse.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 0786aa6219ee · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 0786aa6219ee
- verdict: land
- check: drag_release_smoke
- source: <storage>/topics/bugfixing-1223/review-landed-1224.md; judged as landed; started by the Bugfixing session
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): stills cannot show this: releasing the left mouse button ending a drag is an input and timing behaviour; the stills show only the map view, not mouse-button state or panning
Missing view: runtime play in high view: mouse-button hold/release and mouse movement, not a still picture
Capture plan: bedacad464a8ef60f155e33edc42405f57821fb366a1883b2803dd3583b1686f

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
