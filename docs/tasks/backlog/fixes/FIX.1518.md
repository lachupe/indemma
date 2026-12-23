---
id: "FIX.1518"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "After a put and before the next look, and after a wear and before the next equipment list, every word the model gives for a contained or worn thing names that thing in the list MUME gave next in recorded play (tests/inventory_model_smoke.gd)"}
topic_plan: "self"
fast_check: "tests/inventory_model_smoke.gd"
deep_check: "tests/inventory_actions_smoke.gd, tests/inventory_smoke.gd"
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
