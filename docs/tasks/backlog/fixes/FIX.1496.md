---
id: "FIX.1496"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "No Rivendell roof stands through the room above in 8048, 1709 and the rooms listed"}
topic_plan: "docs/plan/house-kit-track.md"
fast_check: "Tests not named, not decided"
deep_check: "Pictures inside 8048 looking east and 1709 looking west"
implementers: ["1b0ba1fc-e8ab-51b9-9c7a-69533e84f92a", "House kit"]
landed: "842882473c54 2026-12-26"
landed_work: "ca7a9dacebb3"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1496 — Roofs in Rivendell stand up through the rooms above them (8015 and 8056 to 8057, 103176, 105212; 114395, 114396; 1638)
## Goal and scope

Request: Title of the ticket; closing review 2026-12-24.
Outcome: Roofs in Rivendell do not stand up through the rooms above them: 8015, 8056, 8057, 103176, 105212, 114395, 114396, 1638.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- In 8015, 8056, 8057, 103176 and 105212 no roof pokes through (proved after nb1233).
- A picture from inside 8048 looking east and one from inside 1709 looking west show no roof through the room above.
- 114395, 114396 and 1638: not shown as proved in the notes; look at them.

## Validation

Pictures only (after the bake nb1233): inside 8048 looking east, inside 1709 looking west; tests: not named, not decided. Review: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md.

Capture rooms: 8048, 1709

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume
Mostly cured already: proved after nb1233 for 8015, 8056, 8057, 103176, 105212; only the two pictures (8048 east, 1709 west) are missing.

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Closing review 2026-12-24

Kept open. Proved after nb1233: 8015, 8056, 8057, 103176, 105212. Missing: one picture inside 8048 looking east and one inside 1709 looking west. Review: storage/topics/feat-633/review-43/claude-1221/review-after-bake-closing-1224.md

## Closing review 2026-12-25

Held. 8048 east and 1709 west show no roof through the ceiling. Missing: bullet 3 (114395, 114396, 1638) was never looked at. Cheapest proof: an orbit from above and an eyes-inside view of those three rooms. Test tests/test_roofs_through_floors.py names no room of this ticket, so it does not close it.

## Roof spire 2026-12-25

Cause: 119420 (half size, no plan) got the older lid; MapRoof.drawn_eaves asked only rooms beside on its own storey, so its east verge and spire stood in 1709 over open ground 1608. Rule: an older lid side is shut where a room whose floor stands 0.5 to 2.5 storeys over its own meets the overhang strip (MapRoof.shut_over, MapLayout.stands_over_reach, floor_height), for every room of the lid; corners only where the side at the end is open. 1638 north: a 2.08 m wall of the half-size houses under a 4.15 m ceiling left a slot (skirt capped at 1.3 m); the skirt of a wall side of a worked room now meets the wall (RoomCeiling.skirt_start); 95192b7a58 did not touch it (no posts on that edge). Checks: tests/roof_clear_of_upper_rooms_smoke (every cluster of the baked map), ceilings_smoke, tools/roofs_through_floors.py (0 rows; --eaves-by-ground-only shows the old sides). Red run: the branch without the rule line (tmp branch d601c31c59, not main) named 119420 side 2 under 1709 among 118 sides, results tmp-roof-spire-1496-red-1225-1225-031628-3199488. Pictures: 1709 west (no gable or spire, floor clean) and 1638 eyes (slot closed) opened by the reviewer on f594cc7f72. Not proven: the node by a probe, all 25 changed lids seen. Separate fault: FIX.1700 (stone wall at 105228).

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
