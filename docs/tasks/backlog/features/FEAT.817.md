---
id: "FEAT.817"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Only needed reads go out and stale replies cannot validate an item action"}
topic_plan: "self"
fast_check: "Count actual writes with inventory, equipment, ground, containers and automatic carried recovery"
deep_check: "Replay idle, gift, theft, drag burst, busy gate, late reply, trade and reopen with dropped answers"
review: {"reviewer": "second817", "model": "Codex high", "day": "2026-12-27", "sha": "787d32c46b03", "verdict": "land", "check": ["inventory_smoke", "char_items_smoke"], "source": "<storage>/feat817-second/review.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "01a2b689-195a-7190-9177-35abab5b144c", "FEAT.817 inventory"]
stage: "handed-over"
branch: "fix/avatar-vitals-2091@2763b6a8bd5d955c2fe9c9ba71e671d962c7d013"
worktree: "mume3d-816"
stage_note: "Combined player/group reconciliation, status and marked hidden reads, inventory. Includes joint 6bd7f906d4. Pushed, two reviews LAND. Rented quick_gate --landing PASSED 82/82 and 32 Python modules in 367 s. No bake. Requires shared core fix/2093-stat @ 526ff3af for marked quiet v2. No live character test."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-816", "branch": "fix/avatar-vitals-2091@2763b6a8bd5d955c2fe9c9ba71e671d962c7d013", "started": "2026-12-27T14:46:32Z"}
---

# FEAT.817 — Coordinate inventory and related dialog reads across idle periods and competing requests

## Goal and scope

User, 2026-12-27, WebCockpit comparison

> Analyse how exactly they update info with hidden info. 
> Compare to ours, esp. in inventory and similar dialogs.

Reduce unnecessary automatic reads without losing silent gifts, theft, container changes or recovery. Measure existing writes before changing cadence.

Existing owners — CharItems.ask_carried, inventory.gd, QuietRead and SessionGate. Preserve FIX.714 and explicit player commands..

## Acceptance

- Trace actual commands across ground, inventory, equipment, container, examine and purse reads. Reuse fresh answers, coalesce overlapping needs and suspend nonessential repeats during inactivity. Resume with needed reads when active.
- No automatic traffic in combat or unsafe input states. Preserve explicit looting, confirmed operations and recovery after close. Reject outdated lists after changes and preserve player text during interrupted answers. Bound repeated failures.

## Validation

Extend inventory_smoke, inventory_operations_smoke, quiet_read_smoke, test_auto_gate_contract.py. Run the scenario and deeper check above before closure.

## Decisions and evidence

Our ground and carried checks have separate 5 and 10 second thresholds. WebCockpit polls character totals, not item lists. Do not infer individual items from burden. [Comparison source](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/src/gmcp/info-filter.ts).

## Handoff / resume

Open for implementation. Source review only.

## Refinement

User 2026-12-27 “Carried inventory periodic poll” “Make it 5” and “Give up waiting for scheduled refresh” “make it 10”. Seconds. Keep safety gates.

## Independent review 2026-12-27 · 8e6059a52ae4 · second817

- reviewer: second817
- model: Codex high
- day: 2026-12-27
- sha: 8e6059a52ae4
- verdict: land
- check: inventory_smoke, char_items_smoke
- remaining: Headless gate in progress. No live traffic measurement.
- source: <storage>/feat817-second/review.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-27 · 787d32c46b03 · second817

- reviewer: second817
- model: Codex high
- day: 2026-12-27
- sha: 787d32c46b03
- verdict: land
- check: inventory_smoke, char_items_smoke
- source: <storage>/feat817-second/review.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
