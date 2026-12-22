---
status: current
checked: 2026-12-21
---
# Indemma documentation

| Task | Start here |
|---|---|
| Install and play | [Installing Indemma](../Installing.md), [player guide](current/player-guide.md), [report a problem](mapedit-requests.md) |
| Build and test | [Development setup](setup.md), [repository and storage guide](manual/store-and-machine.md#where-a-file-goes), [tests and gates](manual/tests-and-gates.md) |
| Understand the map | [Map model](map-model.md), [map seed](current/map-seed.md), [bake stages](current/bake-steps.md) |
| Resume work | [Session entry](../AGENTS.md#start), [goals](plan/goals.md), [project index](project-index.md), [ticket procedure](agents/issue-tracker.md) |
| Check a rule | [Standing decisions](decisions/current-project-decisions.md), [ADR index](adr/INDEX.md), [contracts](contracts/README.md), [specifications](specs/) |
| Operate the project | [Manual](manual/README.md), [status board](manual/status-board.md), [releases](manual/releasing.md) |

Use the implementation and tests to check current behavior. Use accepted decisions to determine intended
behavior. Record any difference in the affected ticket.

## Current state

What the code does now, one document per area (each names its files, rules and tests; code wins where they differ):

- [architecture](current/architecture.md): layers, the ratchet, contexts, core services, native twins.
- [testing and tools](current/testing-and-tools.md): smokes, tiers, the gate, the verifier, landing, captures, the map report.
- [the rules of the bake](contracts/bake-rules.md): what a step and bake code may do, each rule with what holds it.
- [bake pipeline](current/bake-pipeline.md): the world bake's stages, inputs, outputs and recipes.
- [bake steps](current/bake-steps.md): every release bake step, its inputs and outputs, resume.
- [map seed](current/map-seed.md): the room and exit seed in `data/map/` and how a new export comes in.
- [map knowledge](current/map-knowledge.md): readings, proofreading, terrain facts, Pandora, relief, the found layer.
- [ground and ways](current/ground-and-ways.md): one ground, heights, edges, bridges, ways up and down, paths.
- [props and figures](current/props-and-figures.md): where props come from and stand, the room's people.
- [map layout](current/map-layout.md): the grid, the overlay, regions, rooms as rectangles, local spaces.
- [overlay layers](current/overlay-layers.md): the shipped layers in order (generated from `MapOverlay.DEFAULTS`).
- [room rendering](current/room-rendering.md): a room's build, sides, bands, doors, buildings, ceilings.
- [room kinds](current/room-kinds.md): the kinds of room and what draws each.
- [world streaming](current/world-streaming.md): loading, the window, caches, the reach preload, start-up.
- [performance](current/performance.md): measuring frame cost, the land's cost, the 2026-10-23 round, dead ends, open points.
- [water, sky and weather](current/water-sky-weather.md): water, what is over a room, light, weather, the horizon.
- [HUD and input](current/hud-and-input.md): HUD regions, menus, keys, dialogs, cards, inventory.
- [HUD style](current/ui-style.md): the HUD's look and its rules.
- [player guide](current/player-guide.md): how to play the client.
- [session and protocol](current/session-and-protocol.md): the MUME link, gags, combat, group, shops, actions.
- [game messages](current/game-messages.md): MUME's lines, their sources and the census.
- [editor and map edits](current/editor-and-map-edits.md): the overlay editor, script commands, requests.
- [map-edit process](current/mapedit-process.md): how a map edit goes from request to bake.
- [assets and models](current/assets-and-models.md): where files live, provenance, kits, Meshy, Tripo, things.
- [model process](current/model-process.md): how a model is made and installed.
- [asset stores](current/asset-stores.md): where large files are kept.
- [animation lab](current/animation-lab.md), [animation library](current/animation-library.md): figures' animations.

## History

[Superseded decisions](adr/archive/README.md) link to their replacements. [Historical plans and reviews](history/)
describe earlier work. The old task lists remain available for migration checks.
Earlier design documents and task workspaces are available at Git tags `docs-archive-d6` and
`docs-archive-2026-10-21`. Use `git show TAG:docs/PATH` to read a file without changing the checkout.
Documents removed on 2026-12-21 (the October setup review, the ThinkPad queue, the landscape plan's pointer page, the
edge parity dump, raw performance measurements, the November elven house pictures, the cliff design, the Blender import
proof) are last in commit `f8f05de054`: `git show f8f05de054:PATH`.

## Searching

The root `.ignore` hides `docs/history/`, finished task workspaces and `*.html` from plain `rg`.
Use `rg -uu PATTERN` to include them, and `git grep PATTERN docs-archive-2026-10-21 -- docs` for the archived files.
Tickets closed more than 14 days ago are hidden too ([closed tickets](agents/issue-tracker.md#searching-tickets)).
`tools/project_audit.py` lists broken local Markdown links.
