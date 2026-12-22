---
id: "FIX.1333"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "indemma-libs readers and rules, fed the ticket's lines, give the result the acceptance names"}
worker_size: "medium"
topic_plan: "self"
fast_check: "the ticket's own test in indemma-libs"
deep_check: "indemma-libs ctest, all suites"
landed: "d63f5da32b70 2026-12-22"
implementers: ["650beea8-1922-568e-b4e9-39c31cd8a06e", "C++ libraries review and sync"]
review: {"reviewer": "indemma-reviewer, fresh subagent of 2026-12-22", "day": "2026-12-22", "sha": "c5a55d0882", "verdict": "land", "check": ["indemma-libs:TestPager", "shop_window_smoke", "char_items_smoke", "inventory_actions_smoke"], "source": "<storage>/topics/feat-715/review-second-look.md", "landed": "d63f5da32b70 2026-12-22", "topic": {}, "recorded_by": "930ca363-2328-486c-9f19-35345df82498"}
closed: "2026-12-22"
---

# FIX.1333 — A listing cut by MUME's pager is published as complete and its rest is dropped (equipment, stat)
## Goal and scope

The user, 2026-12-21: "Review the C++ libs we use. [...] The review the WHOLE code we use in indemma. For the pieces that we use shared with mmapper - try to avoid changes whatsoever. However warn for real critical things."

Outcome: a listing that goes on after a pager is published once, whole.

MUME sends a blank line before the pager line (249 of 261 pager lines in the kept logs). ItemLines and CharLines close a listing at a blank
line, so the items after the pager are lost, and `stat` cut inside `Affected by:` removes affects that are still active. ContainerLines
closes the same way (not shown). TradeLines and AccountLines already go on after a pager.

Constraints: indemma-libs code is also built into the MMapper fork, so its own suites and the fork's ctest both hold.

Fact and owner: the pager's state, owner mumetext/src/mumetext/ChunkFrame.cpp.

## Acceptance

- `equipment` and `stat` cut by a pager publish every row, as the uncut listing does.
- A listing without a pager is published as soon as before.

## Validation

Reader tests in indemma-libs with a pager inside equipment, stat, info effects and a container listing.

## Decisions and evidence

Found by the C++ review of 2026-12-21 on indemma-libs 841c82a: `<storage>/readings/cpp-review-1221/mumetext.md`. M3.

## Handoff / resume

Updated: 2026-12-21 Europe/Berlin
Commit: none
Implemented: nothing yet
Validation: none
Next action: refine, then fix on an indemma-libs branch.
Blockers / unverified: none

## Fixed 2026-12-22

indemma-libs fix/review-batch-1222 @ 923a4f244776ea2f516f8dd54a7d271f8eb30c88, on FIX.1330. Worker's run: all 35 suites. A fresh review is running. FIX.1336's items one by one: <storage>/readings/cpp-review-1221/fix-1336-items.md. FIX.1333 adds complete:false to a listing left at the pager; the protocol spec must name it. PERF.163: an edited rule 77-103 ms before, 0.007 ms after.

## Review 2026-12-22

Fresh review: FIX FIRST. Paging back or redisplaying (b, r) publishes page 1 as whole or doubles rows; repair under way on the same branch. FIX.1335, PERF.163, FIX.1336 and the FIX.1440 part: LAND. Client, later and no regression: a listing with complete:false may only add or update things, never conclude that one is gone, and must not mark equipment or inventory as known. Details: <storage>/readings/cpp-review-1221/review-batch.md.

## Ready to land 2026-12-22

indemma-libs fix/review-batch-1222 @ 56b0a5aad199a52d72dcfd38a3392589dca5b502: review findings repaired and read again by the lead session, 35 of 35 suites (worker's run). Lands after FIX.1406 and FIX.1330, on which it is built.

## Client half 2026-12-22

Client docs/command-list-protocol-1222 @ d63f5da32b: a listing marked complete false takes nothing away from what is known (equipment, inventory, containers, stat, score, languages). Tests written in char_items_smoke, char_sheet_smoke and room_contents_smoke, not run yet: the quiet hour ends 07:15.

## Second review 2026-12-22

Independent second look at client c5a55d0882 and ffd87fb596 with libraries c3cade6f and 3b9f3ba4: LAND, by reading only; tests run after the quiet hour. Review: storage/topics/feat-715/review-second-look.md. Known limits, all low, not fixed: a bag's tab can stay 'Contents not loaded' when a new listing shows other bags and the next look is cut; after an item event and a cut second look a client that attaches late gets the bag's list from before the move; two bags of one keyword are doubted together; a cut stat leaves the figures of the last whole one for a late client.

## Independent review 2026-12-22 · c5a55d0882 · indemma-reviewer, fresh subagent of 2026-12-22

- reviewer: indemma-reviewer, fresh subagent of 2026-12-22
- day: 2026-12-22
- sha: c5a55d0882
- verdict: land
- check: indemma-libs:TestPager, shop_window_smoke, char_items_smoke, inventory_actions_smoke
- source: <storage>/topics/feat-715/review-second-look.md
- recorded_by: 930ca363-2328-486c-9f19-35345df82498
