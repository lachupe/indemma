---
id: "FEAT.549"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.549 — Speedwalk and paths
## Goal and scope

The user (2026-12-06): "Srnd another fable agent to check yhe built in client and its connectivity with the game UI and engine.
What can the user do, what can they redefine?
Is it enough? How to fix?"

From Fable's built-in client review, <storage>/ui/client-review-fable.md, section 5.4 row 8. Section 4 row 8 (speedwalk and saved paths) and section 5.4 step 8, P3. tt++'s `#path` subset over MoveQueue: MoveQueue and the map are there, no command uses them. Run-to-room over the map graph comes later. It may come any time after step 1.

Deletes: nothing.

Place in Fable's order (review 5.4): after FEAT.457 slice 3 (step 1); order 1, then 2 and 7, then 3, then 4, then 5 and 6; 8 and 9 any time after 1. The Coordinator routes the client-language plan, steps 1-8, to Spells and skills as one track.

Fact and owner: the move queue (MoveQueue); find the owner with tools/facts.py who.

## Acceptance

- A path sends its steps in order.
- A path stops on a refused move.

## Validation

Rule tests on a made path with a refused move; quick_gate.

## Decisions and evidence

- Fable, 2026-12-06 (the user away): <storage>/ui/client-review-fable.md, sections 4, 5.1, 5.2, 5.4.
- ADR 0213, ADR 0214, ADR 0272 item 1.
- The plan was written without a live test; nothing here was run.

## Handoff / resume

Updated: 2026-12-06 CET
Commit: none
Implemented: nothing
Validation: none
Next action: Read MoveQueue and write the `#path` subset's verbs against it.
Blockers / unverified: FEAT.457 slice 3 (step 1).

### 2026-12-09 (ADR 0302: powwow form stays)

Parked by ADR 0302 item 4: not part of the minimal client.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted HUD and MMapper list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
