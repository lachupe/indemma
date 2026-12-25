---
id: "FEAT.668"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Player and mob context menus include a Group action that dispatches the group command"}
topic_plan: "self"
fast_check: "Focused GDScript context menu smoke test"
deep_check: "quick_gate.sh"
landed: "b699fdec848d 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 4ee6e93f (Antigravity subagent)", "day": "2026-12-19", "sha": "b699fdec84", "verdict": "land", "check": ["thing_card_smoke", "keeper_card_smoke"], "source": "reviewer's own transcript, Antigravity session 4ee6e93f (verdict PASS at b699fdec84)", "landed": "b699fdec848d 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["87b56c54177ea871accdbee7e639eb40"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.668 — Add group action to player and mob context menus
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Player context menu includes a Group action that dispatches the group command for that player.
- Mob context menu includes a Group action that dispatches the group command for that mob.

## Validation

- `tests/thing_card_smoke.gd`
- `tests/keeper_card_smoke.gd`
- `tests/menu_registry_smoke.gd` (or focused context menu smoke test)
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
- Request `87b56c54177ea871accdbee7e639eb40` (2026-12-18T21:40:42.769Z, install `2d367134`), rooms: Lodging Foyer (117080)
  > add group action to the player menu, and mobs menu.

## Request picture

- `<keep>/finds/request-pictures/87b56c54177ea871accdbee7e639eb40.webp` (Lodging Foyer (117080))

## Independent review 2026-12-19 · b699fdec84 · fresh reviewer 4ee6e93f (Antigravity subagent)

- reviewer: fresh reviewer 4ee6e93f (Antigravity subagent)
- day: 2026-12-19
- sha: b699fdec84
- verdict: land
- check: thing_card_smoke, keeper_card_smoke
- source: reviewer's own transcript, Antigravity session 4ee6e93f (verdict PASS at b699fdec84)
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 87b56c54177ea871accdbee7e639eb40 (<keep>/finds/remote/records), room 117080, camera pose 3487.87:6.6:1181.92:0.7:28.4, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing b699fdec848d 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 87b56c54177ea871accdbee7e639eb40)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): No context menu is visible in 117080-player or 117080-overview: 117080-player shows the room with the player and labelled mobs (Nob the Hobbit, Clint, Barliman Butterbur, Pack horse, Mountain mules) but no opened menu, and the request picture shows the room with Woden and Barliman but no menu either. The group action on player and mob context menus is not shown.
Missing view: room 117080, player eye height, the context menu opened on a player and on a mob with the Group action item visible
Capture plan: 892e39d68ac6ecb609f63b3591f7370cee58b6b460ebaace99f18f01c92abb9d

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
