---
id: "FEAT.868"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Exercise successful, unknown, paged, changed-target and interrupted reads without repeating an action"}
topic_plan: "self"
fast_check: "TestCommandRunner"
deep_check: "Trade and inventory integration with paging and unknown answers"
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "Dialog reads", "codex-dialogs"]
landed: "4ea5278cce2a 2026-12-28"
landed_work: "4ea5278cce2a"
review: {"reviewer": "markers2", "model": "Codex high", "day": "2026-12-28", "sha": "4ea5278cce2a", "verdict": "land", "check": ["trade_windows_smoke", "quiet_read_smoke", "inventory_actions_smoke", "indemma-libs:TestCommandRunner"], "source": "storage/readings/indemma-info/flash/markers2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "landed": "4ea5278cce2a 2026-12-28"}
closed: "2026-12-28"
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
