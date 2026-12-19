---
id: "FIX.1248"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Ladder at A Creaking Bridge (8537) does not sink into rock and figure lands on solid footing when coming up"}
topic_plan: "self"
fast_check: "Focused ladder/arrival-spot footing smoke test"
deep_check: "quick_gate --landing + visual check"
implementers: ["agy-ca702afd"]
landed: "555788ae0b0f 2026-12-19"
stage: "shots"
branch: "fix/1248-creaking-bridge-ladder-1219@555788ae0b0f6166914346b45574a994f0bcbe40"
stage_note: "Verifier \u00b7 visual \u00b7 Ladder at A Creaking Bridge (8537) does not sink into rock and figure lands on solid footing when coming up \u00b7 capture --queue"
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
