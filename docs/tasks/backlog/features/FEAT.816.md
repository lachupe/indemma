---
id: "FEAT.816"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "One eligible read updates stale visible values and fresh answers suppress duplicates"}
topic_plan: "self"
fast_check: "Use a fake clock and command trace for open, reopen, gear, posture, affects and manual replies"
deep_check: "Replay combat, paging, reconnect and shared inventory and trade traffic through the quiet queue"
review: {"reviewer": "second816", "model": "Codex high", "day": "2026-12-27", "sha": "cdbb56c7fe61", "verdict": "land", "check": ["character_sheet_smoke", "char_sheet_info_smoke", "test_auto_gate_contract.py"], "source": "<storage>/review816/second.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "01a2b68f-5985-7bd2-b65d-68b7d1a08be9", "FEAT.816 character"]
stage: "handed-over"
branch: "fix/avatar-vitals-2091@2763b6a8bd5d955c2fe9c9ba71e671d962c7d013"
worktree: "mume3d-816"
stage_note: "Combined player/group reconciliation, status and marked hidden reads, inventory. Includes joint 6bd7f906d4. Pushed, two reviews LAND. Rented quick_gate --landing PASSED 82/82 and 32 Python modules in 367 s. No bake. Requires shared core fix/2093-stat @ 526ff3af for marked quiet v2. No live character test."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-816", "branch": "fix/avatar-vitals-2091@2763b6a8bd5d955c2fe9c9ba71e671d962c7d013", "started": "2026-12-27T14:46:32Z"}
---

# FEAT.816 — Refresh stale character figures after changes without repeating fresh reads

## Goal and scope

User, 2026-12-27, WebCockpit comparison

> Analyse how exactly they update info with hidden info. 
> Compare to ours, esp. in inventory and similar dialogs.

Reuse recent manual and automatic reads. Request missing or invalidated visible character data together.

Existing owners — CharSheet field times, character_sheet.gd, SessionGate and QuietRead. Shared C++ owns reply parsing..

## Acceptance

- Fresh reopen sends nothing. Gear, mood, position and affect changes coalesce. A newer manual answer cancels covered needs only. Closing cancels unneeded automatic work. Explicit refresh stays available.
- Compare plain info with a bounded formatted read for missing values including %c, %K and %P. Verify semantics, wrapping, missing fields, interrupted replies and newer GMCP before adopting fields. Preserve MMXP, MMAB, transcript and replay. While visible, refresh stale values on a 10 s default cadence, with 30 s freshness on reopen, inactivity suppression, coalescing and bounded failures. No combat polling or width changes. Use FEAT.819 for marked fields.

## Validation

Extend character_sheet_smoke, char_sheet_info_smoke, quiet_read_smoke, test_auto_gate_contract.py. Run the scenario and deeper check above before closure.

## Decisions and evidence

The one-second redraw only ages the dots. WebCockpit uses a tagged formatted info and accepts manual results. Its combat policy conflicts with FIX.714. [Comparison source](https://github.com/Khazdul/webcockpit/blob/4032ca4e1eb74214618bce5b43ce81633968a09a/src/gmcp/info-poll.ts).

## Handoff / resume

Open for implementation. Source review only.

## Refinement

User 2026-12-27 “Use info trick witk markers for us!” “And how they refresh - apply for us as well!” “Add pieces missing to the char sheet!” “They record the state of the GMCP vitals when a hidden request is sent. copy” “scheduling refreshes on actions is good too.” Preserve intermediate protocol, protect each newer vital, add compact citizenship, war fame and numeric played hours. Keep ban pending explicit decision.

## Independent review 2026-12-27 · 4c98ac1e535c · second816

- reviewer: second816
- model: Codex high
- day: 2026-12-27
- sha: 4c98ac1e535c
- verdict: land
- check: character_sheet_smoke, test_auto_gate_contract.py
- source: <storage>/review816/second.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-27 · cdbb56c7fe61 · second816

- reviewer: second816
- model: Codex high
- day: 2026-12-27
- sha: cdbb56c7fe61
- verdict: land
- check: character_sheet_smoke, char_sheet_info_smoke, test_auto_gate_contract.py
- source: <storage>/review816/second.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
