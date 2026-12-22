---
id: "PERF.168"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Claude fixer PERF.168"
verification: {"measurement": "Heap and map stage before and after, every room equal to the seed"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "A test over every room of the shipped map"
deep_check: "The next shared bake and the map tests"
worker_size: "large"
implementers: ["4f4a5afe-0022-41a6-8fa0-daefc59ac77b", "Claude fixer PERF.168", "worker-fixer-PERF.168-16169cfb"]
stage: "in-progress"
branch: "perf/168-room-table-packed"
worktree: "mume3d-roomtable"
assignment: {"session": "worker-fixer-PERF.168-16169cfb", "name": "Claude fixer PERF.168", "machine": "archalpha", "worktree": "mume3d-roomtable", "branch": "perf/168-room-table-packed", "started": "2026-12-22T01:33:11Z"}
---

# PERF.168 — The room table as one packed file behind the typed readers (ADR world store, step 2)

## Goal and scope

Request: the user, 2026-12-21: "May we invent a nice optimal in memory structure for the world storage? Which would profit all access types we have?", then on the study: "Ok, this may be done, centralized room data. File a ticket, add to the track, start a subsession implementing it".
Design: [ADR 0453](../../../adr/archive/0453-the-world-lives-in-packed-columns-and-shared-records-behind-the-typed.md). Study and logs: `<storage>/perf/world-store-1221/STUDY.md`; prototype on `poc/world-store-1221`, `tools/poc_world` (never to land).
Outcome: the map's rooms, exits and texts are one packed file the bake exports, read behind `MapCatalogue`'s typed functions; `MapCatalogue.rooms` and `cells` as dictionaries are gone. Measured in the study: 475 MB of heap to 21 MB, 30,057 of 30,057 rooms rebuilt equal, one fact by text id 4,253 to 68-458 ns.
Depends on: PERF.167 (the pattern).
Constraints: ADR 0265 (the seed in `data/map/` stays the source), ADR 0310 (row files; packed files have one writer in the bake), ADR 0328 (exporters write files last), ADR 0140 (workers do not bake). Room numbers live in the file and in memory only, never in a bake key.
Known: about 75 direct readers of `rooms[...]` in `src/`, most ask a name, a server id or the exits; one writer, `src/runtime/demo/demo_stage.gd:98`. `ExitRule.of_room(catalogue.rooms, ...)` takes the whole table at 18 or more sites. The editor and tests make catalogues of their own.
To settle first: what a development checkout reads after an edit of the seed text, before a bake.

Fact and owner: run `tools/facts.py who map_catalogue.gd`; the file's shape gets a row beside `world.row_tables`.

## Acceptance

- Every room of the shipped map answers the same through the typed functions as the seed text says.
- A contract check forbids reading the table directly (ratchet to 0).
- A one-room edit of the seed re-bakes what it does today, no more.
- Heap and the start's `map` stage before and after, written here.

## Validation

- Fast: a test over the whole shipped map, `architecture_smoke`.
- Deep: the coordinator's next shared bake; the map tests.

## Decisions and evidence

- The mechanical move of the readers suits a Sonnet worker once the typed functions stand; the file, the bake step and the functions are the Opus part.

## Handoff / resume

Updated: 2026-12-21
Commit: none
Implemented: nothing
Validation: none
Next action: after PERF.167, the design of the file and the typed functions
Blockers / unverified: needs a coordinator bake to land
