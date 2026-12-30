---
id: "FIX.2238"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At 111069 no flat brown face shows behind the stones of the shut heap from either side, and the heap still closes the opening"}
topic_plan: "self"
fast_check: "heap_door_smoke"
deep_check: "pictures of 111069 from both sides"
---

# FIX.2238 — A shut heap of stones shows a flat brown board behind its stones (111069)
## Goal and scope

Request: seen on the pictures of FIX.2171 (2026-12-28), which cures the opened heap.
Outcome: a shut heap reads as piled stones filling the opening, with no flat board behind them.

## Acceptance

- At 111069 no flat brown face shows behind the stones of the shut heap, from either side.
- The heap still closes the opening: nothing of the space behind is seen.

## Validation

heap_door_smoke, a picture of 111069.

## Decisions and evidence

Read from the meshes, not yet compared by picture: the board is the rubble mesh itself, stretched over the opening (2.76 wide, 4.85 tall, 1.84 deep) with its turned twin. No second door leaf hangs there. storage/topics/bugfixing-1224b/2171-findings.md.

## Handoff / resume

Next action: build after FIX.2171 has landed (same files).
