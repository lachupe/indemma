---
id: "FIX.1518"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "FIX.1518: right names for things in a container"
verification: {"scenario": "After a put and before the next look, and after a wear and before the next equipment list, every word the model gives for a contained or worn thing names that thing in the list MUME gave next in recorded play (tests/inventory_model_smoke.gd)"}
topic_plan: "self"
fast_check: "tests/inventory_model_smoke.gd"
deep_check: "tests/inventory_actions_smoke.gd, tests/inventory_smoke.gd"
review: {"reviewer": "fresh Opus reviewer a0950995", "model": "opus", "day": "2026-12-23", "sha": "c4a62ca40b9e", "verdict": "land", "check": ["inventory_model_smoke", "inventory_actions_smoke", "room_contents_smoke"], "source": "side-session notes, FIX.1518-review.md", "topic": {}, "recorded_by": "137e9d59-3819-4ca7-a168-646c1e31175e"}
implementers: ["137e9d59-3819-4ca7-a168-646c1e31175e", "FIX.1518: right names for things in a container", "Stabilize FIX.1518: container and worn order"]
stage: "handed-over"
branch: "fix/1518-container-order-1223@c4a62ca40b"
worktree: "quizzical-newton-b58eff"
stage_note: "ready for coordinator: landing gate 6 of 6 and 16 Python modules passed, review LAND, no bake"
assignment: {"session": "137e9d59-3819-4ca7-a168-646c1e31175e", "name": "FIX.1518: right names for things in a container", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "quizzical-newton-b58eff", "branch": "fix/1518-container-order-1223@c4a62ca40b", "started": "2026-12-23T19:03:36Z"}
---

# FIX.1518 — Things inside a container under old numbers after a put, where item commands are not confirmed
## Goal and scope

Request: none from the user. Split off from FIX.1512 (carried things under old numbers), found by reading on 2026-12-22, not seen in play.

The fault: after a put into a container last listed by `examine`, the inventory window adds the thing at the end of the container's list. If MUME
lists it elsewhere, "2.helm" in that container names another thing until it is looked into again. Only where MMapper does not confirm item
commands (`itemCommands` below 2); with confirmations a put or get empties the known contents and looks again. `look in` lists are safe: a word
several things answer to is not sent there.

Outcome: a thing in a container is named only by a word that is sure.

## Acceptance

- The order MUME gives a container after a put is counted from `examine` lists in recorded play, as FIX.1512 did for the carried list.
- After a put and before the next look, a word that several things in the container answer to is not sent.
- Worn things are looked at in the same way ("remove 2.ring" after a wear).

## Validation

`tests/inventory_model_smoke.gd`, by the fixture's pattern of FIX.1512.

## Decisions and evidence

- Side-session notes, build-1512.md, section B. SubjectVerbs.item_target() is the guard for grouped lists.

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: none
Implemented: nothing
Next action: after FIX.1512 is on main

## Note 2026-12-23

Cause: InventoryModel put a thing at the end of a container's list after a put, and of the worn list after a wear, and numbered it there. Counted in 1,088 logs: examine lists the newest first (44 of 45 puts), look in groups and sorts; a worn thing takes the first free place of its slot. Now a put stands first and a word the moved thing shares is not sent until the next list. Also mended: copies taken out of a room's container, contents left to the next bag of a name. Branch fix/1518-container-order-1223 @ c4a62ca40b, 17 of 17 affected smokes passed on the same change before the rebase.

## Independent review 2026-12-23 · c4a62ca40b9e · fresh Opus reviewer a0950995

- reviewer: fresh Opus reviewer a0950995
- model: opus
- day: 2026-12-23
- sha: c4a62ca40b9e
- verdict: land
- check: inventory_model_smoke, inventory_actions_smoke, room_contents_smoke
- source: side-session notes, FIX.1518-review.md
- recorded_by: 137e9d59-3819-4ca7-a168-646c1e31175e
