---
id: "FIX.1426"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "110713 shows a short ladder at the pier's water end reaching into the water"}
worker_size: "small"
topic_plan: "self"
fast_check: "tests/test_ground_ways.py PierWays"
deep_check: "a picture of 110713 after the bake with the pier edit"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
landed: "76766a4e4085 2026-12-22"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1426 — A deck less than 1.0 over its water gets a short ladder reaching into the water, not only an arrow

## Goal and scope

Request, the user's words at Narrow Pier 110713 (MAPEDIT.1409, 2026-12-08):

> this concrete squarew block as exit down is strange here. ladder would be better

The pier edit (MAPEDIT.1460, MAPEDIT.568) brings the deck down to 0.5 over its water, where the bake made no deck ladder and the way
fell through to a default ladder standing free in the room's corner. The adviser, 2026-12-22 (second stabilization batch, FIX.1353): a
ladder, as asked, reaching into the water, as its own ticket; the pier edit waits for it.

Outcome: a deck nearer its water than a ladder is long has a ladder at least 1.0 long, its way ending on the surface and its base going
on under it. Extends FIX.1200. Fact: `way.vertical`, `bake/ways/deck_ends.py`.

### Cause

Proven by running: `deck_ends.LADDER_LEAST = 1.0` refused every ladder shorter than 1.0. It was chosen in FIX.795 step 4 (003f02848e)
for bridges over a bank: beside a bridge the search passes the high end of the bank and takes the first spot at least 1.0 lower. On the
shipped map four bridges (11924, 220, 238, 116112) would climb up their banks without it. A pier's end over water (FIX.1200) took the
same number, though no bank stands there to step onto.

## Acceptance

- Made-up case: a deck 0.5 over its water has a deck ladder. Its way ends on the surface and its base is 1.0 under the deck, or on the
  bed where that is higher.
- A deck less than 1.0 over a bank still has no ladder, and one 1.0 or more over its water keeps its record.
- Every deck of the shipped map keeps its way (none is a low deck with a ladder). The held pier 110713 at 0.5 gets its ladder.

## Validation

tests/test_ground_ways.py, tests/test_climb_to_bridge_no_stairs.py; 110713 on a picture after the bake with the pier edit.
Capture rooms: 110713

## Handoff / resume

## Handoff 2026-12-22

Implemented on fix/1353-pier-over-water-1222 @ 5be167571e, second commit. Shipped world: 23 deck pairs, none changes; the one other deck under 1.0 is Wooden Landing 13452 (0.5 over 13448), whose words name a hatch, so no ladder is asked. With the pier edit and its deck at 0.5: ladder at the west end, way 0.5 to 0.0, base -0.5, bed -0.92 on the shipped land. Heights: <storage>/topics/stabilize-1221/runs/fix1353impl/decks-base.txt. Not run: way_builder_smoke, way_records_smoke; no picture, no bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
