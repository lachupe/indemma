---
status: current
checked: 2026-10-30
---
# docs/ map

Start with the assigned [ticket](agents/issue-tracker.md) and its [project index](project-index.md) row.
[Goals](plan/goals.md) set the order. [Decisions](adr/INDEX.md) preserve user intent.
Use [current docs](current/) and checks to compare implementation with that intent.

## Current reference

- [`contracts/`](contracts/README.md): boundaries, owners and checks. [`decisions/`](decisions/current-project-decisions.md): standing decisions.
- [`specs/`](specs/): the MMapper protocol and the HUD specs. [`adr/`](adr/), [`agents/`](agents/): ADRs and agent-skill config.
- [`agent-workflow.md`](agent-workflow.md), [`setup.md`](setup.md): how to work, test and land.
- [`tasks/backlog/`](tasks/backlog/README.md): every task record (`tools/task_index.py`). Consult effort folders only through a relevant record.
- [`references/`](references/), [`relief/`](relief/cliff-second-route.md), [`reviews/`](reviews/2026-10-12-project-setup.md): facts and one review that code or data cites.
- Game and lore studies (special-place studies, statues, picture batch prompts, room-object reviews) live in the sibling
  indemma-knowledge repository (`tools/store_paths.py knowledge`, [ADR 0096](adr/0096-knowledge-repo-is-the-shareable-study-base.md)).
- [`map-model.md`](map-model.md), [`renderer-choice.md`](renderer-choice.md), [`mapedit-requests.md`](mapedit-requests.md): the map model shipped with a release, the renderer decision, the map-edit intake.

## Current state

What the code does now, one document per area (each names its files, rules and tests; code wins where they differ):

- [architecture](current/architecture.md): layers, the ratchet, contexts, core services, native twins.
- [testing and tools](current/testing-and-tools.md): smokes, tiers, the gate, the verifier, landing, captures, the map report.
- [bake pipeline](current/bake-pipeline.md): the world bake's stages, inputs, outputs and recipes.
- [map knowledge](current/map-knowledge.md): readings, proofreading, terrain facts, Pandora, relief, the found layer.
- [ground and ways](current/ground-and-ways.md): one ground, heights, edges, bridges, ways up and down, paths.
- [props and figures](current/props-and-figures.md): where props come from and stand, the room's people.
- [map layout](current/map-layout.md): the grid, the overlay, regions, rooms as rectangles, local spaces.
- [overlay layers](current/overlay-layers.md): the shipped layers in order (generated from `MapOverlay.DEFAULTS`).
- [room rendering](current/room-rendering.md): a room's build, sides, bands, doors, buildings, ceilings.
- [world streaming](current/world-streaming.md): loading, the window, caches, the reach preload, start-up.
- [performance](current/performance.md): measuring frame cost, the land's cost, the 2026-10-23 round, dead ends, open points.
- [water, sky and weather](current/water-sky-weather.md): water, what is over a room, light, weather, the horizon.
- [HUD and input](current/hud-and-input.md): HUD regions, menus, keys, dialogs, cards, inventory.
- [player guide](current/player-guide.md): how to play the client.
- [session and protocol](current/session-and-protocol.md): the MUME link, gags, combat, group, shops, actions.
- [editor and map edits](current/editor-and-map-edits.md): the overlay editor, commands, review views, requests.
- [assets and models](current/assets-and-models.md): where files live, provenance, kits, Meshy, Tripo, things.

The dated design documents these replaced are in git under the tag `docs-archive-d6`
(`git show docs-archive-d6:docs/<old>.md`).

## History

- Finished task workspaces, old changelogs and handovers, perf and reading studies, pictures and raw data were moved
  out of the tree on 2026-10-21. They are in the archive beside the repo (`archive/indemma-docs/<topic>/`, with
  `MANIFEST.sha256` and a README table of original paths) and in git under the tag `docs-archive-2026-10-21`.
- A citation `archive: <topic>/<file> (git tag docs-archive-2026-10-21)` means the file was `docs/<topic>/<file>`
  (topics `tasks`, `history`, `perf`, ...; `root-2026-09-30` was the repo root). Read it with
  `git show docs-archive-2026-10-21:docs/<topic>/<file>`; restore a folder with
  `git restore --source=docs-archive-2026-10-21 -- docs/<topic>`.
- [`history/`](history/todo-before-2026-10-12.md) keeps the two old TODO files that task hashes and `tests/test_task_migration.py` read.

## Searching

The root `.ignore` hides `docs/history/`, finished task workspaces and `*.html` from plain `rg`.
Use `rg -uu PATTERN` to include them, and `git grep PATTERN docs-archive-2026-10-21 -- docs` for the archived files.
`tools/project_audit.py` lists broken local Markdown links.
