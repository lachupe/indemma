---
id: "PERF.300"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "728 builds in steps under 15 ms"}
topic_plan: "self"
fast_check: "the room build timing of FIX.2147"
deep_check: "the same timing over all rooms with props and no floor record"
---

# PERF.300 — Room 728 takes about 70 ms to build in one go and has no baked floor row
## Goal and scope

Request: found while measuring FIX.2147, 2026-12-28.
Outcome: building room 728 blocks no frame for more than about 15 ms (the user's limit).

## Acceptance

- 728 builds in steps under 15 ms each on the rented machine's measure, or uses its baked floor.
- Rooms with props and trees but no floor record in their baked row are counted.

## Validation

The room build timing used for FIX.2147, before and after.

## Decisions and evidence

- 2026-12-28 (2147-findings.md): 728 rebuilds in 68-71 ms, 480 in 16-25 ms, 774 in 11-15 ms. 728's baked row has trees and props but no ground;
  the ground phase is only about 10 of the 70 ms, the rest is not measured.

## Handoff / resume

Next action: split the 70 ms by phase.
Blockers / unverified: none
