---
id: "FEAT.841"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Exercise char_items_smoke and TestCommandRunner against the acceptance cases"}
topic_plan: "self"
fast_check: "char_items_smoke"
deep_check: "TestCommandRunner"
stage: "handed-over"
branch: "feat/coin-loot-1227@78062f1a1f"
worktree: "mume3d-coin"
stage_note: "Merged deb2541994. Repaired malformed container and score handling, give click and simulated movement. Landing gate passed including all 20 suites."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-coin", "branch": "feat/coin-loot-1227@78062f1a1f", "started": "2026-12-28T08:52:35Z"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "codex-inventory"]
review: {"reviewer": "hightimers", "model": "Codex high", "day": "2026-12-28", "sha": "4990a64130", "verdict": "land", "check": ["inventory_actions_smoke", "net_fuzz_smoke", "protocol_decoder_smoke", "room_steps_smoke"], "source": "storage/readings/indemma-info/timers2.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
---

# FEAT.841 — Bound an inventory read with two info markers and preserve hard timeout
## Goal and scope

User request from the WebCockpit comparison, 2026-12-27

> send info with first marker, send inventory command, send info with second marker. But still, cap it with a timeout as before

## Acceptance

- Use opt-in quiet version 4 boundaries for important inventory and equipment reads. Respect the shared burst budget. A processed command may still have an unreadable reply. Retain the five second core timeout.

## Validation

char_items_smoke, quiet_read_smoke and indemma-libs TestCommandRunner. Synthetic checks only. No live character session.

## Decisions and evidence

Use existing MMapper packages and Indemma session readers. Evidence in storage/readings/indemma-info/.

## Handoff / resume

Review and gate the combined client and core branches before landing.

## Independent review 2026-12-28 · ad2488b70e · reviewhighbags

- reviewer: reviewhighbags
- model: Codex high
- day: 2026-12-28
- sha: ad2488b70e
- verdict: land
- check: char_items_smoke, indemma-libs:TestCommandRunner
- source: storage/readings/indemma-info/bags2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-28 · 78062f1a1f · hightimers

- reviewer: hightimers
- model: Codex high
- day: 2026-12-28
- sha: 78062f1a1f
- verdict: land
- check: inventory_actions_smoke, net_fuzz_smoke, protocol_decoder_smoke, room_steps_smoke
- source: storage/readings/indemma-info/timers2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-28 · 4990a64130 · hightimers

- reviewer: hightimers
- model: Codex high
- day: 2026-12-28
- sha: 4990a64130
- verdict: land
- check: inventory_actions_smoke, net_fuzz_smoke, protocol_decoder_smoke, room_steps_smoke
- source: storage/readings/indemma-info/timers2.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0
