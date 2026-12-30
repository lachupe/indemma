---
id: "FIX.2238"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "mume-7c"
verification: {"scenario": "At 111069 no flat brown face shows behind the stones of the shut heap from either side, and the heap still closes the opening"}
topic_plan: "self"
fast_check: "heap_door_smoke"
deep_check: "pictures of 111069 from both sides"
review: {"reviewer": "ab2a311a402b43acd", "model": "opus", "day": "2026-12-30", "sha": "4b7c4f4388b9", "verdict": "land", "check": ["heap_door_smoke"], "source": "<storage>/topics/mapfix-1230/review-2238.md", "topic": {}, "recorded_by": "2e348d3e-1bd7-53f9-a43e-a98404ee970d"}
implementers: ["2e348d3e-1bd7-53f9-a43e-a98404ee970d", "mume-7c"]
stage: "handed-over"
branch: "fix/2238-fallen-stones-1230@4b7c4f4388b918b63a95e457af40418c09e54e35"
worktree: "mume3d-me-heap"
stage_note: "ready for coordinator"
assignment: {"session": "2e348d3e-1bd7-53f9-a43e-a98404ee970d", "name": "mume-7c", "machine": "archalpha", "worktree": "mume3d-me-heap", "branch": "fix/2238-fallen-stones-1230@4b7c4f4388b918b63a95e457af40418c09e54e35", "started": "2026-12-30T19:14:22Z"}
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

## Note 2026-12-30

Round 1 at 1ae2d95bee: the stretched rubble mesh (the brown board) is gone in all 174 shut heaps of cave shells, but the stones stand in rows like a dry-stone wall; sent back for a tumbled pile. Pictures: storage/topics/mapfix-1230/shots-2238/compare.jpg

## Note 2026-12-30

Round 2 at f8e4385716: tumbled boulders, look accepted by the session lead, pictures shown to the user (shots-2238/compare2.jpg), answer open. Review: HOLD for main-thread build time (8.6 ms median, 39.5 most) and one architecture red; builder resumed. review-2238.md

## Note 2026-12-30

Round 3 at 901bbd5c67: gate rule and duplicate merge cured, heaps kept once built, but the first build of a heap still takes 6.6 ms median, 24.8 most in one piece. Next: boulders of about 250 triangles instead of 800, same piles.

## Note 2026-12-30

Decision (session lead): boulders of 225 triangles (compare3.jpg); large openings get larger boulders, so the count stays bounded.

## Independent review 2026-12-30 · 4b7c4f4388b9 · ab2a311a402b43acd

- reviewer: ab2a311a402b43acd
- model: opus
- day: 2026-12-30
- sha: 4b7c4f4388b9
- verdict: land
- check: heap_door_smoke
- source: <storage>/topics/mapfix-1230/review-2238.md
- recorded_by: 2e348d3e-1bd7-53f9-a43e-a98404ee970d

## Note 2026-12-30

Ready: fix/2238-fallen-stones-1230 @ 4b7c4f4388 (one clean commit, replaces fix/2238-stone-heap-1230), review LAND, landing gate passed, no bake. Held only for the user's word on the new look in 174 places; pictures shown 2026-12-30.

## User's word 2026-12-30

The user, shown the before/after picture and asked whether to hand over the new look on its right side: "hand over".
