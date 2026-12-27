---
id: "FIX.2107"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"
verification: {"scenario": "Unsent reads end immediately and another client cannot satisfy a read"}
topic_plan: "self"
fast_check: "quiet_read_smoke and shared_input_smoke"
deep_check: "combined client landing gate"
review: {"reviewer": "nethigh", "model": "Codex high", "day": "2026-12-27", "sha": "9b11d053831a", "verdict": "land", "check": ["shared_input_smoke", "quiet_read_smoke", "weather_smoke"], "source": "storage/readings/indemma-info/nethigh.md", "topic": {}, "recorded_by": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0"}
implementers: ["01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "dispatch"]
stage: "handed-over"
branch: "fix/link-acceptance-1227@9b11d053831a8fc59a9818d7dce71785396f5b77"
worktree: "mume3d-link-ack"
stage_note: "Both reviews LAND. Gate 125/128, Python red. Identical offline_link and trade_windows failures reproduced on release 6392f45581. Warm kinds catalogue, project audit and landing tests unresolved. Logs storage/rented/results/fix-link-acceptance-1227-1227-193220-1689235 and integration-release-050-joint-1227-195222-2108115. Hold pending green integration."
assignment: {"session": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "name": "01a2b54e-b36a-7660-93ef-dec2dde4b5f0", "machine": "archalpha", "worktree": "mume3d-link-ack", "branch": "fix/link-acceptance-1227@9b11d053831a8fc59a9818d7dce71785396f5b77", "started": "2026-12-27T19:06:12Z"}
---

# FIX.2107 — End unsent quiet reads immediately and distinguish requests across clients
## Goal and scope

User “Proofreading our network code.” and “Ok, go one, point per point”. Keep the existing core queue under ADR 0520. User “About dynamic weather and sky - don't we have it already? The game controls the dynamic we draw?” Retain existing server-driven weather.

## Acceptance

- Return local refusal without claiming a command, package, purchase or filter was sent.
- End failed quiet reads immediately. Distinguish replies between clients and preserve synchronous replies.
- Pass absent, clear and sheltered weather through the decoder.

## Validation

quiet_read_smoke, shared_input_smoke, weather_smoke, link_transports_smoke and transcript_filter_smoke.

## Decisions and evidence

See storage/readings/indemma-info/protocol-audit.md. Local acceptance cannot prove execution. No new automatic traffic.

## Handoff / resume

Review and gate on fix/link-acceptance-1227.

## Independent review 2026-12-27 · 97fd715bbf29 · nethigh

- reviewer: nethigh
- model: Codex high
- day: 2026-12-27
- sha: 97fd715bbf29
- verdict: land
- check: shared_input_smoke, quiet_read_smoke, weather_smoke
- source: storage/readings/indemma-info/nethigh.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

## Independent review 2026-12-27 · 9b11d053831a · nethigh

- reviewer: nethigh
- model: Codex high
- day: 2026-12-27
- sha: 9b11d053831a
- verdict: land
- check: shared_input_smoke, quiet_read_smoke, weather_smoke
- source: storage/readings/indemma-info/nethigh.md
- recorded_by: 01a2b54e-b36a-7660-93ef-dec2dde4b5f0

### Joint client verification, 27 December

Pushed fix/client-reads-joint-1227 with the reviewed files on release main da3e28cd31. Implementation 560ee1ff4a, ticket trailers only at 6a6e05e598. Diff of all 22 changed files against reviewed b79678f320 is empty. Requires indemma-libs feat/combat-reads @ ffb844cb82ce73e71324a413346bca436e14b894 for quiet version 3 and marker evidence, including e47d874. See storage/readings/indemma-info/ctest838.log (5/5), joint-560ee1ff4a.log (15/15 Godot and 22 Python), joint-python.log (45/45, union of available modules from prior gate and current landing list plus automatic gate contract). No live session. A one-shot XP or stat request refused in a race with input may wait until the next trigger. Command success cannot be inferred. No extra commands sent for checkpoints.
