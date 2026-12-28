---
id: "BAKE.150"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "step 3 and 6e together at least 30 s shorter in a full run, every edge equal but for climb_doorway"}
topic_plan: "self"
fast_check: "tests/test_edges_per_room.py, tests/test_edges_doorways.py, tests/test_edges_portals.py"
deep_check: "old against new on a store copy; next full bake"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "6a2e467fe07b 2026-12-26"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.150 — Step 3 asks the land about sides that cannot touch it, and writes one vote on the wall style into 3,180 edges
## Goal and scope

Request: the user, 2026-12-21, on the study of every bake step: "Is the calculation efficient? Is it workin in parallel? May it be simplified, trimmed down?"
On 2026-12-22 the user gave the bake to the Bake session: "Take over, decide what you do."
Outcome: step 3, which decides doors, walls and fences for each pair of neighbouring rooms, does two needless things less, and its result keeps its bytes but for one field that nobody reads.

1. **Questions about the land that have only one answer.** `Asked.face()` (`bake/edges/land_ask.py`) writes a question for step 6e also where no land can stand between the two rooms: a room without a frame, on storey 0 and not
   `realised`. 17,232 of 20,939 questions are of this kind; 6,768 of 17,826 edges then ask nothing. The function answers "no" itself. About 28 s of step 6e.
2. **One vote written thousands of times.** All rooms of a place vote on the style of its walls (`wear.chosen()`, `bake/room_rules/room_facts/wear.py:98`), and every asker's list of reads takes the whole vote: 342 of 448 MB of the kind
   `edge_reads`, and most of a worker's memory. The vote becomes a derived fact of its own (`w.facts.of("wall_vote.<family>.<hewn>", <the group's lowest room>, ...)` with an entry in `ASKED` of `bake/edges/per_room.py`). About 36 s of a full run
   together with BAKE.106 (the pools' memory record that never falls), and 5 s for an edit in Moria.
3. **A field without a reader.** `climb_doorway` (`bake/edges/kit_face.py:452, 495`) goes: 7 % of the edges' bytes, and it moved about 20,000 edges when one table changed. `src/shared/map/edge_way.gd:54` still copies it; `tests/test_edges_doorways.py`,
   `tests/edge_kinds_smoke.gd` and `tools/found_gd/edges/kit_face.gd` name it.

Constraints: rules 1.5, 3.1, 4.2 and 4.7 of `docs/contracts/bake-rules.md`. It wakes 3 and every step after it once, so it rides with BAKE.103, which does the same.
Not in scope: explanation texts in the pieces (`by`, `disagree`).

Fact and owner: the style of a place's walls, owner `bake/room_rules/room_facts/wear.py`; how it is kept is new, the answer is not.

## Acceptance

- No question is written for a pair whose answer the function knows; the answered edges are the same.
- The vote stands once in the store for each group; every edge keeps its style.
- `climb_doorway` stands nowhere; every other field of every edge keeps its bytes.

## Validation

Fast: `tests/test_edges_per_room.py`, `tests/test_edges_doorways.py`, `tests/test_edges_portals.py`. Deeper: old against new on a copy of the last landing's store, the rehearsal bake, the next normal bake.

## Decisions and evidence

- `<storage>/bake-review-1221/steps/3.md`, sections 7, 12 and 13 (measured on bake1219t and win1221r).

## Handoff / resume

Updated: 2026-12-22 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: a worker, together with BAKE.103 or right after it
Blockers / unverified: none

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
