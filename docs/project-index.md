---
status: current
checked: 2026-12-21
---
# Project navigation

Read the row relevant to the task, not every document. Check the implementation and
a design's dated status before treating it as accepted. Shared working policy is in
`AGENTS.md` and [agent-workflow.md](agent-workflow.md). Commands with worked examples: [the manual](manual/README.md).

| Area | Implementation / executable contract | Explanation | Verification entry |
|---|---|---|---|
| Architecture and contexts | `src/runtime/app/`, `src/shared/core/` and `src/runtime/core/`, `tests/architecture_smoke.gd`, `tests/architecture_allowlist.json` | [architecture](current/architecture.md) | quick gate, `architecture_smoke` |
| Repositories and storage | `bake/shared/paths.py`, `data/store.json`, `tools/status_store.py` | [Where files go](manual/store-and-machine.md#where-a-file-goes), [setup](setup.md) | `tools/store.sh check`, `python3 tools/native_libs.py libs-dir` |
| Protocol and game state | `src/runtime/session/`, sibling indemma-libs and MMapper | `specs/mmapper_frontend_protocol_spec.md`, [session and protocol](current/session-and-protocol.md) | `protocol_smoke`, relevant replay test; MMapper Qt tests separately |
| Layout and overlays | `src/shared/map/` and `src/runtime/map/`, `bake/rooms/` and `src/runtime/rooms/`, `data/overlays/` | [map layout](current/map-layout.md), [editor and map edits](current/editor-and-map-edits.md), [room rendering](current/room-rendering.md) | relevant fixture smoke; map regressions via verifier |
| Mapedit requests and batch intake | `src/runtime/features/edit/mapedit_request.gd`, `src/runtime/features/finds_share.gd`, `tools/finds.py` | [Client command and intake](mapedit-requests.md), [batch workflow](agent-workflow.md#small-map-edits-in-batches) | `mapedit_request_smoke`, `finds_share_smoke`, `tests/test_finds_pull.py`, `tests/test_mapedit_inbox.py` |
| Ground, relief, bake | `bake/ground/` and `src/runtime/ground/`, `src/runtime/world/`, `tools/world_bake.py`, `data/world/` | [the rules of the bake](contracts/bake-rules.md), [bake pipeline](current/bake-pipeline.md), [ground and ways](current/ground-and-ways.md), [water, sky and weather](current/water-sky-weather.md) | Python bake tests, `ground_model_fixture_smoke`; full census separately |
| Readings and authoring | `tools/room_reading.py`, `data/world/readings/` | [map knowledge](current/map-knowledge.md) | relevant Python reading tests; consumer smoke |
| Rendering and performance | `src/runtime/world/`, `src/runtime/render/`, `native/` | [performance](current/performance.md), [world streaming](current/world-streaming.md), `renderer-choice.md`, `../native/README.md` | relevant headless smoke; serial timing/capture separately |
| Bodies, animation, assets | `src/runtime/bodies/`, `src/runtime/world/`, `data/asset-provenance.json`, `tools/meshy/` | [props and figures](current/props-and-figures.md), [assets and models](current/assets-and-models.md), [model process](current/model-process.md), [asset stores](current/asset-stores.md), [animation lab](current/animation-lab.md) | relevant figure/animation smoke and pipeline tests |
| HUD, input, inventory, combat | `src/runtime/hud/`, `src/runtime/session/`, `src/runtime/app/` | [HUD and input](current/hud-and-input.md), [HUD style](current/ui-style.md), [player guide](current/player-guide.md), [session and protocol](current/session-and-protocol.md) | named HUD/model/command smoke; replay |
| Sessions, tickets and coordination | `tools/status.py`, `tools/task_index.py`, `tools/land_stages.py`, `tools/verify_tickets.py` | [refinement and closure](agents/issue-tracker.md), [board](manual/status-board.md), [handover](manual/landing.md#hand-over) | `test_session_brief`, `test_stage_evidence`, `test_tied_feed`, `test_status_messages` |
| Machine image | `tools/image/` | [machine image](current/machine-image.md) | `tests/test_machine_image.py`, `tools/image/start_check.py` in the image |
| Development and tests | `tools/quick_gate.sh`, `tools/pick_tests.py`, `tools/verifier.sh`, `tests/run_all.sh`, `tests/tiers.txt` | [testing and tools](current/testing-and-tools.md), [GDScript style](current/gdscript-style.md), `agent-workflow.md`, `setup.md` | quick gate, Python harness tests, verifier status |

## State and records

- `TODO.md` is a generated priority view. Use `tools/status.py brief ID` and `tools/task_index.py show ID`
  for one record. The [board](manual/status-board.md) shows what waits for the user's look.
- [Current decisions](decisions/current-project-decisions.md) and
  [contract navigation](contracts/README.md) retain accepted policy outside the archive.
- The [ticket](agents/issue-tracker.md) holds scope, acceptance and handoff. A separate design is for shared
  detail. A dated task folder alone says nothing about whether the work is active.
- `CHANGELOG.md`: recent integrated outcomes; older entries have a historical index
  at `archive: history/changelog-index.md (git tag docs-archive-2026-10-21)` and detailed reasons can stay in commit bodies.
- `docs/history/`: dated context to read on demand, not a session startup chain.
  Older material (captures, review-2026-09-30, handovers, room-survey, research,
  HUD/powwow proposals) lives outside the repo in the archive beside the checkout (README there); old
  paths resolve at the git tag `docs-archive-2026-10-21`. The design docs that `docs/current/` replaced
  resolve at `docs-archive-d6`.

Refresh structural facts with `python3 tools/project_audit.py` (`--json` for saved
output). It reads tracked files only and runs no Godot or tests.
