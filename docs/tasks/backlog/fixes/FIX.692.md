---
id: "FIX.692"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.692 — Zaram Durinul's pool: a basin of water in a dry room, not a pale raised patch
## Goal and scope

66 Zaram Durinul in Gabil Felak: "The ground slopes gently down to a wide clear pool ... Several Dwarves peer into the pool". The room
is CITY, not water, so no pool is drawn: its rough ground shows as a pale, raised patch in the cavern's paving (trial 1128i,
`cavern-pool`, `cavern-above`; the same on main, the before tour of 2026-11-24). The cave shell gives a bed with a bank only to a room
whose terrain is water; a basin of water inside a dry room is missing (the Cave session, 2026-11-24).

## Acceptance

- A dry room whose words name a pool in it (a pool, a basin, a pond in the room) draws a basin of still water with a low rim, the
  ground sloping to it, its people standing at the shore; never a pale raised patch.
- Zaram Durinul reads as a clear pool in the open cavern, the Mirrormere's copy.

## Validation

Census of dry rooms with a pool in their words; quick_gate; a laptop trial capture of 66 from 62 and 67.

Named checks: a new test: test_pool_in_dry_room.py (to be written by the fix: a dry room whose words name a pool, basin or pond draws a still-water basin with a low rim).

## Decisions and evidence

- The pool is FEAT.285's set piece "the pool lies east of the towers". The basin tool serves other dry rooms with a pool in them.

## Handoff / resume

Updated: 2026-11-29 (Europe)
Commit: none (ticket only; filed with the halls layout, landed s1128n 9420ca4bf)
Implemented: nothing
Validation: none
Next action: a census of dry rooms whose words hold a pool. Needs a hand pool basin (no tool yet; the Cave systems session
  said a pool in a dry room needs one, 2026-11-24).
Paused: 2026-11-29, the BM study waits for the user (not a current goal, docs/plan/goals.md).
Blockers / unverified: none

## Capture

Capture rooms: 66, 62, 67
Look from the south at the pool of Zaram Durinul.
## State 2026-12-17 (old-bugs batch 11)

Since FIX.1062 (2026-12-10, tools/readings_ground.py stated_ground()) the reading's still water ("a wide clear pool") gives 66 a ground
cover: data/overlays/readings_ground.json mume:5313378 ground_cover family "puddle", kind "pool" (the place cover's patches). That is
not the basin of still water with a rim this record asks for, and no basin builder for a dry room exists yet: a new builder is a
feature-size job, and the record is paused with the Blue Mountains study (not a current goal). 66 also moved to the cavern storey (-2)
with FEAT.285's layout since the record was filed.
Picture wanted on today's main: 66 from 62 and from 67, eye height toward the pool, noon: whether the pale raised patch is gone and
what the puddle cover shows. Then decide the basin builder with the Blue Mountains goal.

## Look 2026-12-25

Still there: room 66 is flat cracked paving with a path, no basin and no water. Nothing builds a pool in a dry room. Pictures in storage/topics/bugfixing-1224b/look-findings.md.

## Design 2026-12-25 (not built)

Root cause: the reading of room 66 says water.kind pool ("a wide clear pool"), but pool_shape() (bake/room_rules/room_facts/water.py:48) answers only for water and shallow rooms, so in a dry room only a flat puddle patch is left. Counted by rule, not each read by hand: 271 dry rooms name one pool, pond, basin or tarn; 72 of them show nothing, 72 only a patch, 127 a prop. Design: pool_shape() answers for dry rooms too; a basin clear of ways, doors and pads, size by the words, low stone rim, the existing water surface; prop and patch go there. Open: how a dry room's floor gets the dip (the largest part). Whole text: storage/topics/bugfixing-1224b/692-findings.md. Held: a feature that changes 271 rooms; needs the user's yes. First slice recommended: room 66 and the large named pools only.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: No basin in room 66 or other dry pool rooms.. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
