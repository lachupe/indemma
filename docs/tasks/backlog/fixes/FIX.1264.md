---
id: "FIX.1264"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Clicking a mob opens one examine window with properly wrapped text and no vertical distortion"}
topic_plan: "self"
fast_check: "Focused GDScript examine window smoke test"
deep_check: "quick_gate.sh + visual check"
landed: "a4463354da62 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer c9693a93 (Antigravity subagent)", "day": "2026-12-18", "sha": "a4463354da", "verdict": "land", "check": ["examine_popup_smoke"], "source": "reviewer's own transcript, Antigravity session c9693a93 (verdict PASS at a4463354da)", "landed": "a4463354da62 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["128622edb3f87a4529ffeada2b119900"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1264 — Clicking a mob opens two examine windows and big window distorts right-side text vertically
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Clicking a mob opens exactly one examine window (never two simultaneously).
- Examine window right-side text wraps horizontally without vertical character stacking or distortion.

## Validation

- `tests/first_person_smoke.gd`
- `tests/room_card_smoke.gd`
- `tests/examine_popup_smoke.gd` (or focused examine window smoke test)
- `tools/quick_gate.sh --landing`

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

## Player request
- Request `128622edb3f87a4529ffeada2b119900` (2026-12-18T21:39:37.245Z, install `2d367134`), rooms: The Prancing Pony Lounge (117610)
  > Clicking on a mob opened two examine windows at the same time. Small one and a bit one. Big one also has distorted right side, where some text is presented vertically

## Request picture

- `<keep>/finds/request-pictures/128622edb3f87a4529ffeada2b119900.webp` (The Prancing Pony Lounge (117610))

## Independent review 2026-12-18 · a4463354da · fresh reviewer c9693a93 (Antigravity subagent)

- reviewer: fresh reviewer c9693a93 (Antigravity subagent)
- day: 2026-12-18
- sha: a4463354da
- verdict: land
- check: examine_popup_smoke
- source: reviewer's own transcript, Antigravity session c9693a93 (verdict PASS at a4463354da)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 128622edb3f87a4529ffeada2b119900 (<keep>/finds/remote/records), room 117610, camera pose 3474.62:17.63:1215.33:0.7:28.4, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing a4463354da62 2026-12-19. The review of 2026-12-22 and its named check stand.

## Taken up 2026-12-22

The UX session checks from code and that evening's recording whether main fixes this, on branch fix/log-group-1222 (worktree mume3d-loggroup1222); findings in <storage>/topics/ux-review-1221/verify-1264-1266-1268.md.

## Checked 2026-12-22

Fixed on main by a4463354da: a click asked for the big window beside the small card. The recording of that evening shows the doubled examine. examine_popup, first_person and room_card smokes would notice a return. Not run tonight on its own; they run in every package gate.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 128622edb3f87a4529ffeada2b119900)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): No examine window is visible in 117610-player or 117610-overview: they show only the inn room with the player and mobs (Storyteller, Clint, Barliman Butterbur, Mountain mules, Pack horse, Nob the Hobbit, Pony, Mercenary), and the request picture shows the same room with no examine window either. The result of clicking a mob (whether one or two examine windows open, and whether the big window distorts the right-side text vertically) is not shown, so the fix cannot be judged.
Missing view: room 117610, player eye height, the examine window state after clicking a mob: the examine window(s) open, including the big window's right-side text, with the UI visible
Capture plan: ad80d857012d0d8f23119ab3b820f84db4bf19cd4b570bbb577d0686fc632890

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
