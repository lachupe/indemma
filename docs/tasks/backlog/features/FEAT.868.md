---
id: "FEAT.868"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Dialog reads"
verification: {"scenario": "Exercise successful, unknown, paged, changed-target and interrupted reads without repeating an action"}
topic_plan: "self"
fast_check: "TestCommandRunner"
deep_check: "Trade and inventory integration with paging and unknown answers"
review: {"reviewer": "markers2", "model": "Codex high", "day": "2026-12-28", "sha": "4ea5278cce2a", "verdict": "land", "check": ["trade_windows_smoke", "quiet_read_smoke", "inventory_actions_smoke", "indemma-libs:TestCommandRunner"], "source": "storage/readings/indemma-info/flash/markers2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "Dialog reads", "codex-dialogs"]
stage: "handed-over"
branch: "feat/dialog-markers-1228@4ea5278cce"
worktree: "mume3d-markers"
stage_note: "Pair with indemma-libs feat/dialog-markers-1228 @ bc18ea76786801cb14be5b1ad31bd7e4ef093216. Seven core suites and rented landing gate passed. No live MUME test."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "Dialog reads", "machine": "archalpha", "worktree": "mume3d-markers", "branch": "feat/dialog-markers-1228@4ea5278cce", "started": "2026-12-28T12:01:04Z"}
---

# FEAT.868 — Bound read-only dialog replies with paired info markers
## Goal and scope

User on 2026-12-28 — “Yeah, add it as a transport level security and use everywhere” and “I mean everywhere where you mentioned it makes sense”. Extend the existing paired info command boundaries to suitable read-only dialogs. No additional network layer.

## Acceptance

- Distinguish MUME processing a read from recognising and completing its answer. Never promote unknown, interrupted or partial rows to authoritative state.
- Cover container and item examination, shop lists, details and valuations, practice listings, inn offers and trophies where available. Keep carried and equipment checks after a transfer or trade.
- Never repeat a purchase, transfer or other mutation. Preserve pager ownership, combat restrictions, the shared three-in-five-second instant budget, timeouts and legacy fallback.

## Validation

TestCommandRunner, inventory_actions_smoke, quiet_read_smoke and trade_windows_smoke. Exercise old connections, interruptions, absent and incorrect markers and missing replies offline.

## Decisions and evidence

Existing FEAT.841 inventory boundaries. The closing marker establishes ordering only.

## Handoff / resume

Initial scope approved on 2026-12-28.

## Independent review 2026-12-28 · 4ea5278cce2a · markers2

- reviewer: markers2
- model: Codex high
- day: 2026-12-28
- sha: 4ea5278cce2a
- verdict: land
- check: trade_windows_smoke, quiet_read_smoke, inventory_actions_smoke, indemma-libs:TestCommandRunner
- source: storage/readings/indemma-info/flash/markers2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
