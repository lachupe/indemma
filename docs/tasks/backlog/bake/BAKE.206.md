---
id: "BAKE.206"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.206 — Front stairs are placed without the cave shell's rooms, the ways with them: six rooms keep two ways in each other
## Goal and scope

Request: found while working on BAKE.176 (Bugfixing session, 2026-12-25).
Outcome: one step decides where the two ways of a room stand, knowing the same rooms the later steps know.

## Acceptance

- arrange() reports no two ways of one room standing in each other on the baked map; the print then becomes a fault.
- Ways that overlap nothing keep their spots.

## Validation

test_way_doorways.py and the overlap count over the baked map.

## Decisions and evidence

Ways.records() takes one direction from step 3l's stored front record and arranges the other against its own version of it. 3l places without the cave shell's rooms (the list comes from step 6c, after 3l), the way steps with them. Left after a bake: 11795 16520 112629 116187 117544 121139; with the list given to 3l the count is 0 (read, not baked). Three options with their price: storage/topics/bugfixing-1224b/176-findings.md.

## Review

The review of BAKE.176 recommends option 1: step 3l reads the rock's rooms from a fact the cave shell owns.
