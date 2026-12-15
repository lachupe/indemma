# Project setup, architecture and verification review — 2026-10-12

> Historical review of the baseline tree. The subsequent organization/test integration
> is recorded in current CHANGELOG, tasks and decisions. Proposed defects below describe
> the inspected baseline, not a claim that the fixes remain unimplemented.

The largest avoidable cost is repeated reconstruction of state from a large,
partly historical document chain. Keep the coordinator as a planning/integration
role, but make the repository sufficient to resume a task with any provider.
The architecture and test infrastructure already have useful boundaries; improve
specific seams and verification guarantees before reorganizing directories.

## Scope and evidence

Inspected mume3d `ebd36fc7` and MMapper `3d83d0ff`, current instruction files,
tracked source/test/tool files, task examples, historical performance reports and
local verifier metadata. Architecture and tests had independent read-only fact
reviews. Three test-tooling failures were reproduced in isolated temporary Git
repositories using the existing fake-engine harness in `tests/test_quick_gate.py`.
No real Godot, GPU captures, live MUME connection or full runtime suite was run.
Historical timings below are explicitly dated; proposed speedups are not measured.

The main checkout had existing TODO/store changes and untracked captures/tools/UIDs.
These were preserved. The review and instruction changes live on separate branches.
The committed TODO has 7,022 lines; the live modified TODO had 7,056 at inspection.

## Findings ranked by consequence

| Priority | Finding | Action |
|---|---|---|
| First | Runner may exit 0 with missing results; Python cache excludes tooling exercised by its tests | Fix runner completeness and Python cache inputs before trusting more cached validation |
| First | Entry instructions force reading huge TODO/changelog and obsolete handovers; Codex lacks project instructions | Shared short `AGENTS.md`, Claude import, navigation and task handoff (prepared in this review) |
| Next | Fast checks can execute optional whole-map branches; 87 smokes silently default to map | Explicit synthetic/map variants and classification, then measure |
| Next | Gate accepts invalid new shell tools without running a covering Python module | Add cheap syntax checks to the existing gate |
| Next | Global TODO/changelog mix decisions, investigation, queue and historical state | Migrate to a short index and fixed task records, preserving IDs/history |
| Later | Large runtime files and remaining upward edges increase task scope | Small boundary extractions with the existing architecture ratchet |
| Later | 110 registered mume3d worktrees including this review | Ownership/dirty/unpushed inventory before selective cleanup; no automatic removal |

## Instructions, state and coordination

Before the review, mume3d had only `CLAUDE.md` (190 lines, 17,257 bytes), with
provider-specific model/adviser requirements and a required startup chain into
TODO, changelog, architecture and handovers. The live TODO was 706,093 bytes /
114,631 whitespace-separated words, CHANGELOG 462,091 bytes / 73,863 words, and
README 156,471 bytes. These are file measurements, **not model token counts**.
The problem is the encouraged reading path as much as permanent instruction size.

Concrete conflicts:

- `CLAUDE.md`'s old docs-only direct-push exception conflicts with the user's
  newer 2026-10-09 single-integrator rule in `docs/handover.md:3`.
- Its fast tier description says "40-odd" tests; there are now 176 base fast smokes.
- Geometry/refactoring startup priorities and successive dated handovers describe
  old state. `docs/handover.md` itself labels much of its content historical.
- MMapper's Claude file says the protocol contract is outside Git. It is tracked
  in mume3d at `docs/specs/mmapper_frontend_protocol_spec.md`; the old absolute path
  is a local symlink. Codex's MMapper AGENTS previously contained only build rules,
  so the two providers saw different architecture/integration constraints.

Prepared solution:

- mume3d `AGENTS.md` owns short shared policy; `CLAUDE.md` imports it with `@AGENTS.md`.
- `docs/project-index.md` locates implementation, contracts and checks by subsystem.
- `docs/agent-workflow.md` holds operational details loaded when needed. Permanent
  instructions no longer require an entire backlog or handover chain.
- `docs/tasks/TEMPLATE.md` records scope, acceptance, dependencies, branch, evidence,
  next action and omissions. Switching provider resumes from this and Git.
- MMapper's own review branch adds the fork/protocol/handoff rules to its AGENTS
  and replaces its Claude file with the same import pattern. Existing Linux,
  ccache and formatting requirements are preserved.

This follows [Codex instruction discovery](https://developers.openai.com/codex/guides/agents-md/)
and [Claude's documented shared-file import](https://code.claude.com/docs/en/memory#share-one-file-with-other-coding-tools).
Start tools in the actual repository/worktree: a Codex session in the workspace parent
does not automatically load instructions from the child `mume3d` repository. Other
tools should explicitly read AGENTS or use a supported native include wrapper.
For the current parent-directory saved project, `docs/workspace-AGENTS.example.md`
provides a minimal workspace bridge to install as the parent's `AGENTS.md` after
integration, or change the saved project root to the actual repository. The parent
is not itself a Git repository, so managed worktree creation from it also fails.
No global permission/model configuration is changed. Provider-private memory can
cache convenience notes, but must not be the only copy of project decisions/state.

The coordinator's bounded job: prioritize ready tasks, decide cross-component
contracts, resolve ownership conflicts, review concise evidence and integrate.
It should not relay every research result, poll every worker or maintain a second
queue inside a growing conversation. One implementation session is enough for
most tasks. Keep parallel workers for genuinely independent ownership. Keep one
integrator and the existing landing queue; making context disposable does not
require concurrent merges or removing resource protections.

## Proposed TODO, changelog and document migration

Do this as a separate content migration; the live TODO is dirty and has user
priorities/decisions that a mechanical split cannot safely reclassify.

| Record | Proposed role / budget | Migration rule |
|---|---|---|
| `AGENTS.md` | stable shared policy, roughly 100 lines | no current owners, pending branches or historical run counts |
| `TODO.md` | compact prioritized ID/title/status/link index, target 200–300 lines | keep existing FIX/MAPEDIT/FEAT and section IDs; link details |
| `docs/tasks/<ID>/TASK.md` | one authoritative substantial task record | fixed path; status/dependencies/acceptance/evidence/handoff; no mirrored queue |
| `CHANGELOG.md` | recent meaningful integrated outcomes, target a few hundred lines | link task/commit; detailed coordinates/research stay in task |
| `archive: history/changelog-2026-09.md (git tag docs-archive-2026-10-21)`, `...-2026-10.md` | historical record | archive exact older entries; retain redirects/pointers where needed |
| `docs/architecture/` and `docs/contracts/` | short accepted intent/contracts | extract current conclusions from mixed research; move originals only after checking references |
| Existing research/handover folders | dated supporting evidence | add status/date/implementation links; no mandatory startup read |

First migrate the active HUD/map/performance work and decisions awaiting the user;
then migrate remaining backlog by section. Keep stable anchor aliases or update
links in the same migration. Capture the original file in Git; reconcile the live
dirty TODO before publishing the split. Do not decide that a long item is complete
because its prose is old. A task keeps its original ID when moved; tiny work needs
only a commit body, not a ticket hierarchy. Prefer status fields to directory moves.

Avoid introducing a new scheduler, issue tracker mirror or elaborate YAML schema.
If GitHub Issues become the chosen queue later, migrate once and stop maintaining
an independent Markdown queue. Measure 5–10 comparable tasks using elapsed time,
repeat discovery/tool calls, gate waits and integration conflicts before adding
more coordination machinery. Do not assert token savings without actual usage data.

## Architecture and biggest files

The earlier refactor reduced the top-level playground controller to roughly 910
lines according to October 1's snapshot. New large responsibilities remain:

| Runtime file | Lines at inspected HEAD | Useful seam |
|---|---:|---|
| `src/runtime/world/map_window.gd` | 4,161 | roof/boundary/ceiling coordination at `:3293`; local-space residency at `:2412` |
| `src/world/map_room_view.gd` | 4,120 | pure face planning at `:925`; mesh/cliff construction at `:2172` |
| `src/world/map_elevation.gd` | 2,583 | height inference separated from presentation, preserving provenance |
| `src/placement/object_view.gd` | 2,393 | bridge/deck/quay family at `:781` |
| `src/runtime/rooms/room_bands.gd` | 2,144 | band planning vs build/native handoff; measure before splitting |
| `src/runtime/world/instance_surround.gd` | 2,123 | surround geometry vs shader/material setup |

| Tool | Lines | Useful seam |
|---|---:|---|
| `tools/world_bake.py` | 5,288 | GIS/input/warp helpers (`:122`), then area solver (`:3292`) |
| `tools/relief_read.py` | 3,208 | raw input parsing vs interpretation/output |
| `tools/pandora_place.py` | 3,042 | placement algorithm vs CLI/report/input |
| `tools/pandora_grow.py` | 2,016 | growth rules and input adapters |
| `tools/room_reading.py` | 2,014 | source reader vs authoring workflow |

Do not move everything into new top-level `godot/world/pipeline` folders. Existing
`src/map`, `src/rooms`, `src/ground`, `src/world`, `src/session`, `src/hud` and the
separate MMapper repo already provide a useful map. Moving files now changes many
`res://` paths/imports/dependency records without itself reducing coupling.
Extract coherent behavior, preserve public interfaces, then consider placement.

MMapper's largest tracked C++ files are `tests/TestFrontend.cpp` (3,136 lines),
`src/map/World.cpp` (2,618), `src/global/AnsiTextUtils.cpp` (2,599),
`src/mainwindow/mainwindow.cpp` (2,573), and `tests/TestCombatLines.cpp` (2,317).
Those core upstream files are not a reason to reshape this fork. The relevant
frontend hotspots are `FrontendMessages.cpp` (1,174), `FrontendServer.cpp` (1,164),
`TradeOperations.cpp` (974), and `LogRules.cpp` (938). Improve package contracts
and feature-specific tests here before extracting broadly. MMapper's formatting
instructions currently format all source/test files; a future policy revision
could scope formatting to edited C++ to avoid unrelated diffs. This review keeps
the existing mandatory build/format rules intact.

The existing `tests/architecture_smoke.gd` is valuable: it ratchets string access
to app, protocol literals, static state, material construction, grid constants,
load ordering and upward edges. Keep it. Start with the five allowed upward edges:

1. `src/runtime/profile/profile_races.gd:73` reads `EntityView.HEIGHT`: move the default height
   below the renderer.
2. `src/world/map_lighting.gd:1038` reaches `InstanceSurround` shaders: inject material
   warming inputs or use a lower-level shader provider.
3. `src/world/map_terrain.gd:1060,1131` reaches `LocalSpaceRoot.less/GROUND_TUCK`: move
   shared rectangle math/constants below local-space rendering.
4. `src/world/room_ceiling.gd:252` casts its parent to `MapWindow`: pass a neighbour
   lookup through a small typed interface.
5. `src/world/map_catalogue.gd:29` reaches `DiscoveryPolicy`: inject policy separately;
   the catalogue is widely used, so this is a larger migration.

A read-only approximate class/preload graph found SCCs of 54 world/rendering files,
40 map/profile files, 20 HUD files and 14 app/controller files. Type references
count; dynamic dependencies may be missed. These are structural indicators, not
runtime faults or a promise that every cycle should disappear. Refresh the dated
architecture snapshot rather than treating the old single 49-file knot as current.

## Duplicates and contracts

- No identical runtime `src/` function bodies of at least ten non-comment lines
  were found by the architecture review's exact-body scan. This does not rule out
  semantic duplication; there is no evidence for a broad deduplication rewrite.
- `tools/long_frames_probe.gd:237` and `tools/reach_probe.gd:474` share `way_to()`;
  Blender's `tripo_body_clips.py:66` and `tripo_quadruped_retarget.py:100` share a
  decimation helper. Extract small tool helpers when these tools next change.
- XML readers in `world_bake.py:79`, `room_reading.py:151`, `relief_read.py:153` and
  survey tools repeat parsing but expose different ID types/flags/exit projections.
  A common raw reader plus adapters is appropriate, backed by a tiny XML contract
  fixture with missing fields, multi-target exits and door flags. Blind substitution
  could change semantics.
- Test click/key/room builders are repeated. Reuse setup helpers, not assertions.
  Historical probes in `docs/review-2026-09-30/probes` intentionally preserve old
  experiments; exclude them from active-code metrics rather than merge them into tools.
- `OverlaySchema` already owns runtime schema version 3. Generate/share authoring
  metadata from that owner rather than maintaining a competing JSON Schema by hand.
- Protocol truth is spread across Godot `Protocol`, C++ `FrontendMessages`,
  subscriptions and `FrontendReplayCache`. Add a package catalogue covering payload,
  capability, snapshot/event, replay/reset rules and shared golden frames. Some
  comments still call Followers/Wimpy/Room.Look unavailable while C++ publishes them;
  use capabilities/current publishers rather than these comments as a spec.
- Asset provenance/installers already exist. A pack manifest with required/optional,
  version/hash/path/installer would make clean setup diagnosable. `worktree_setup.sh`
  links EmacEArt only and assumes main's `.godot` exists; Low World is separate.
  Preserve source model, definition/registry and runtime-instance boundaries.

## Tests: current setup and concrete defects

There are **316 base GDScript smoke scripts: 176 fast, 139 effective map, 1 live**;
five explicit variants (three capture, two map); **49 Python modules**. The suite
already supports shared/own Godots, serial runs, targeted picks, isolated test data,
cold/uncached runs, tracing, caches, leaks, watchdogs, thermal slots and verifier
bisects. Another `dev/check.sh` wrapper is not the missing piece.

### Confirmed at the inspected tree

1. **Missing results can pass.** Existing fake-engine harness reproduced
   `tests/run_all.sh --jobs=invalid alpha_smoke beta_smoke`: xargs error, empty results,
   "0 of 2 passed", exit 0. `run_all.sh:344–346` discards scheduling failures;
   `:356–387` examines only recorded rows. Validate options, preserve scheduler status
   and require exactly one result for each requested test, including shared/Python
   workers. Test duplicates, missing rows and legitimate NOSLOT explicitly.
2. **Python cache ignores tested process scripts.** Changing `tools/test_cache.py`
   did not change the `python_unittests` coarse key. `PROCESS_FILES` exclusion at
   `tools/test_cache.py:90–113` is also applied to the Python suite, yet
   `tests/test_quick_gate.py:19–24` imports/copies/tests these files. Include the
   harness/tooling inputs in Python keys; retain runtime-specific exclusions where
   justified. Also check manifest changes and dirty/untracked script inputs.
3. **Gate lacks cheap syntax checks.** Adding a new `tools/uncovered.sh` with `if then`
   returned PASSED in 0 seconds. JSON/GDScript checks at `quick_gate.sh:52–97` do not
   cover shell/Python syntax. Existing tooling changes can select the Python harness;
   this is specifically an uncovered/new-script gap. Add `bash -n` for changed Bash
   scripts and Python `compile()` without `.pyc`, preserving gate speed/exit behavior.
4. **Fast can use the full map.** `run_all.sh:211,286` passes `--map` to standalone
   and shared tests. Optional branches in `crowd_smoke:41`, `terrain_facts_smoke:83`
   and `door_state_smoke:70` then run; TerrainFacts sweeps the map. Separate synthetic
   default from explicit real-map variants, update cache inputs and retain both routes.

Ready-to-scope follow-ups are in [T.18](../tasks/backlog/features/T.18.md) (the project-setup task list was deleted 2026-10-30; git history).
These runner/cache changes are proposed, not silently applied as part of a docs audit.

### Classification and smaller maps

**87 smokes have no tier entry and default to map.** Candidates for explicit fast
classification after one measurement: `hud_action_block`, `hud_edges`, `hud_log_clock`,
`hud_lower_right`, `hud_palette`, `hud_top_band`, `avatar_profiles`, `item_artwork`,
`native_bands`. Their code uses no map loader or timer waits. Require new tests to
declare a tier. Later add input/kind metadata (synthetic/fixture/world and behavior/
stress/timing); current map tier also deliberately contains slow synthetic tests.

Reuse `ground_model_fixture_smoke.gd`: 42 synthetic rooms, independent overlay and
generated surface, no production found/readings/world dependency. Its current run
checks kinds/digests/path toggles, not the parent's full discovery/edit/residency
scenarios. Useful additions, in order:

| Fixture | Coverage to move into routine checks | Coverage to retain on the real map |
|---|---|---|
| Existing ground fixture | discovery increments, move/resize/raise, undo, resident/mipmap equivalence | integration/bake compatibility and scale |
| Small town | street/house/gate, unequal scales, party wall, roofs, timber/stone/hedge | actual Havens/FIX/MAPEDIT and all-town census |
| Bridge set | water under deck, same-room water, dry ravine, miniature, materials, mismatched banks | real topology and all-bridge census |
| World→town→nested frame | cache identity, eviction, discovery/edit invalidation, storey/door | real-map timing and reach contracts |
| Small loader XML | errors, flags, multi-target exits, chunk boundaries | real export parity and engine stress |

`bridges_ground_smoke.gd:503` already supports `--rooms`, `--named`, `--limit`: use
those for focused checks before adding a new mechanism. `frame_cache_smoke` already
tests cache internals synthetically. Move reused `layout_order_smoke.add_room()`
into support so helper users do not depend on another test's executable class.

October 8's all4 run measured 1,835 seconds wall time, about 929 serial; roughly
three quarters of summed map time was test work, not startup. Instance cache, town
sides, ground model, terrain and bridge sweeps were expensive. Thus smaller maps,
bounded view rebuilds and behavior/timing separation are more promising than simply
sharing a single map load. These are historical costs, not today's benchmark.

### Reduction, outdated cases and health limits

- No additional whole test family is proved redundant. Similar char-sheet tests
  cover model vs integrated UI. Require assertion/route equivalence before removal.
- Animation splitting, Pandora consolidation and outdoor-prototype deletion already
  landed. Do not repeat those as new work. The prototype explanation in
  `tests/tiers.txt:211` remains stale and can be removed separately.
- The main checkout has **16 untracked orphan script UIDs**, mostly deleted Pandora
  tests, plus affects-row/support files. There are zero tracked orphan UIDs in the
  review inventory. Inspect references before local cleanup; these are not a source
  deletion proposed by this branch. The gate's blanket untracked-UID check will flag
  them when run in that live checkout.
- `parse_stress_smoke` is an engine crash regression with 1,000 cold rounds. Do not
  replace it with a tiny fixture below the catalogue's **1 MiB** chunk threshold.
- Replace opaque global digest/count churn with deterministic fixture contracts
  and meaningful diffs. Keep intentional shipped-map snapshots where they detect
  real product regressions; do not merely update numbers to make a test green.
- Local verifier metadata is stopped at `e5fe0f76` on October 7. It establishes
  no runtime verdict for `ebd36fc7`. A current desktop result was not obtained.
  There is no checked-in mume3d CI workflow; verification currently depends on
  local tooling/verifier state. A later lightweight CI job for syntax/Python harness
  and contract checks could provide a durable baseline before GPU/full-map jobs.

## Concrete deliverables and recommended order

Prepared now: portable instructions in both repositories, on-demand workflow/index,
task template, this evidence-based review, scoped follow-up tasks, and read-only
`tools/project_audit.py` for repeatable sizes/tier/UID/duplicate/worktree inventory.
The script reports exact whole-file duplicates only; it does not reproduce the
architecture review's function-body or approximate dependency analysis.

Next: runner completeness → Python cache inputs → cheap gate syntax → explicit fast
inputs/classification → existing-ground fixture expansion. In parallel with those
small technical changes, migrate the active backlog into linked task records.
Then extract the small upward dependencies before the large rendering/tool seams.

Validate the instruction changes with links/diff checks and the existing quick gate;
no renderer/C++ behavior changed here. For the follow-up code fixes, use the existing
fake-engine harness for scheduling/cache/gate guarantees, then the normal worker
gate and integrator/verifier checks. Record measured before/after timings on the same
machine/tree/inputs for fixture promotions. No worktree deletion, live-data rewrite,
full-map rerun or broad source move is necessary to deliver this review.

Validation of the prepared review branch: the existing quick gate passed in 2 s,
including 19 tests from `tests.test_store_paths`; Markdown links, shared imports,
inventory JSON/baseline counts, invalid-option handling and diff whitespace passed.
MMapper's wrapper/import and retained build requirements were checked; no C++
source changed, so no rebuild was performed. No runtime-green claim is made.
