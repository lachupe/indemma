---
id: "FIX.1248"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Ladder at A Creaking Bridge (8537) does not sink into rock and figure lands on solid footing when coming up"}
topic_plan: "self"
fast_check: "Focused ladder/arrival-spot footing smoke test"
deep_check: "quick_gate --landing + visual check"
landed: "555788ae0b0f 2026-12-19"
implementers: ["agy-ca702afd"]
review: {"reviewer": "fresh reviewer 79c72b9a (Antigravity subagent)", "day": "2026-12-19", "sha": "555788ae0b", "verdict": "land", "check": ["test_ground_ways.py", "way_records_smoke"], "source": "reviewer's own transcript, Antigravity session 79c72b9a (verdict PASS); it judged the diff of 555788ae0b, compared line by line on 2026-12-22", "landed": "555788ae0b0f 2026-12-19", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
requests: ["680ce309e92b31aedd22e55b0da7dc03", "ab56e06e6b77f9cd6539f116db46e23d"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1248 — A Creaking Bridge (8537): its ladder sinks into the rock, and the figure stands in the air when coming up
## Goal and scope

Request: the user, 2026-12-17 evening, in play on the user's install: 8537 A Creaking Bridge: "The ladder disappears in the rock." (request 680ce309e92b31aedd22e55b0da7dc03, picture <keep>/finds/request-pictures/680ce309e92b31aedd22e55b0da7dc03.webp: a ladder at the bridge's end going down into the rock); 8537 A Creaking Bridge: "When coming from down, the char floats in the air" (request ab56e06e6b77f9cd6539f116db46e23d, picture <keep>/finds/request-pictures/ab56e06e6b77f9cd6539f116db46e23d.webp: the figure standing in the air beside the bridge's end).
Outcome: A ladder at a bridge stands against free air or its support and ends on the ground it reaches, never inside rock; the figure arriving up the ladder stands on the deck or the ground at its top. Root class: the ladder's foot and head and the arrival spot come from different heights (the deck, the rock, the room's floor); find the writer and make the way's two ends and the arrival one record.
Depends on: FIX.1207 (ladder words drawn as stairs or a hole); FIX.1214 (a climb up to a bridge turned into stairs); FIX.1200 (a pier's ladder beside the deck); ADR 0228, ADR 0408.
Constraints: ADR 0228 (a climbed way stands against something; a bridge's way down is a ladder); ADR 0408.

Fact and owner: to look up (`tools/facts.py who way.vertical`) when work starts.

## Acceptance

- 8537: the ladder does not enter the rock.
- 8537: coming up, the figure stands on the deck or ground.
- A rule test: no ladder's rungs inside rock or land; the arrival spot of every way up is on a walkable surface.

Capture rooms: 8537

## Validation

The rule test; pictures at 8537 after the bake.

## Decisions and evidence

- Filed 2026-12-17 by the intake of the user's evening requests (<storage>/ticket-analysis-1216/intake-1217b.md). Duplicate check: task_index titles of the 247 open fixes and a body search of the rooms; the related tickets are under Depends on.

## Covers

| Request | Room | Words (verbatim) | Picture | What the picture shows |
|---|---|---|---|---|
| 680ce309e92b31aedd22e55b0da7dc03 (2026-12-17 21:56, the user's install) | 8537 A Creaking Bridge | "The ladder disappears in the rock." | <keep>/finds/request-pictures/680ce309e92b31aedd22e55b0da7dc03.webp | a ladder at the bridge's end going down into the rock |
| ab56e06e6b77f9cd6539f116db46e23d (2026-12-17 21:57, the user's install) | 8537 A Creaking Bridge | "When coming from down, the char floats in the air" | <keep>/finds/request-pictures/ab56e06e6b77f9cd6539f116db46e23d.webp | the figure standing in the air beside the bridge's end |

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: find the writer of the fact named above and confirm the cause on today's bake.
Blockers / unverified: the pictures only; nothing measured yet.

## Independent review 2026-12-19 · 555788ae0b · fresh reviewer 79c72b9a (Antigravity subagent)

- reviewer: fresh reviewer 79c72b9a (Antigravity subagent)
- day: 2026-12-19
- sha: 555788ae0b
- verdict: land
- check: test_ground_ways.py, way_records_smoke
- source: reviewer's own transcript, Antigravity session 79c72b9a (verdict PASS); it judged the diff of 555788ae0b, compared line by line on 2026-12-22
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17

## Note 2026-12-22

Reopened 2026-12-22: request camera in request 680ce309e92b31aedd22e55b0da7dc03 (<keep>/finds/remote/records), room 8537, camera pose 6898.69:93.63:162.58:300.3:46.5, field of view 40; request ab56e06e6b77f9cd6539f116db46e23d (<keep>/finds/remote/records), room 8537, camera pose 6896.79:92.24:179.53:334.8:29, field of view 40. Picture missing: no passed picture of the whole room from this camera on or after the landing 555788ae0b0f 2026-12-19. The review of 2026-12-22 and its named check stand.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests 680ce309e92b31aedd22e55b0da7dc03, ab56e06e6b77f9cd6539f116db46e23d)

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): the ladder half is met: 8537-player and 8537-player2 show the whole ladder hanging from the bridge's east end against free air down to the rock and water, no longer sunk into the rock. The second ask ("When coming from down, the char floats in the air") is not shown: every picture has the figure at the deck's centre, the room's own spot, none after climbing up the ladder.
Missing view: room 8537, the request camera of ab56e06e (pose 6896.79:92.24:179.53:334.8:29), taken right after going up from the room below, the figure at the ladder head
Capture plan: 1bdd7b8d859c73712cf0cda0db7c7f275e4b887642ede6e3dac818e917a221cb

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
