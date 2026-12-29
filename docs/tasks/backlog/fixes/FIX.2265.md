---
id: "FIX.2265"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "Show a higher continuous waterfall from the upper river down to the pool. Keep paths, water and terrain joined."}
topic_plan: "self"
fast_check: "tests.test_hillside"
deep_check: "Inspect both approaches after bake"
---

# FIX.2265 — Give the Bruinen waterfall a high visible plunge into the lower gorge
## Goal and scope

House kit chat, 29 December 2026. “Fix the bridge above, fix the old wall use, fix missing buildings on some lanes and continuity of the long rooms, and placement of the connected rooms on long rooms sides.” “Our main goal, main goal of the whole work is to remove wall kits. So, when handling some place, replace it. Am I right, or are any issues with it?”
“Long rooms also is somewhat complicated, but solves other problems.”

Show a higher continuous waterfall from the upper river down to the pool. Keep paths, water and terrain joined.

## Acceptance

- Show a higher continuous waterfall from the upper river down to the pool. Keep paths, water and terrain joined.

## Validation

Capture rooms: 8030, 8027, 8029
Run tests.test_hillside. Inspect the installed approaches with the new bake.

## Decisions and evidence

House kit work from chat. Intake remains with Hardening. See storage/topics/rv-outdoor-28/wallsource.md and queue.
> this is not really the waterfall i expected, it should be much, much higher

## Handoff / resume

Initial implementation on fix/rv-cascade-29.
