---
id: "PERF.78"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.78 — Cave shell: tasks read back from the piece store, and the largest tasks split
## Goal and scope

The cave shell took 308 s of release stage 2 (801 s): 6 workers, 3,113 tasks baked and 0 read back from the store, the slowest
single task 136 s (`rooms` of space:goblin-town). Two things are wrong: a shell whose inputs did not change is baked again
instead of read back, and one town's task sets the floor of the step whatever the worker count.

Wanted: every cave shell task keyed by the pieces it reads and read back from the piece store when they are unchanged; the
largest tasks split (by storey part or tile) so no single task is longer than a stated bound; the worker count taken from
BAKE_WORKERS like the other steps, within what memory allows.

Owned paths: `bake/cave_shell/`.

Fact and owner: none new; the cave shell step stays the one writer of `cave_shell.bin`.

## Acceptance

- A second bake with unchanged cave inputs reads every task back; the step log says how many were read and how many baked.
- No single task takes longer than 30 s on the test machine, or the reason is written here.
- `cave_shell.bin` is byte-identical between a cold bake and a replay.

## Validation

The Python tests of `bake/cave_shell`; one cold and one warm release bake; timings warn, never fail.

## Decisions and evidence

Evidence: the release bake of package huntbake, 2026-12-09 on the test machine (12 cores, 30 GB): step logs `<storage>/bake-logs/20261209-182545-world` (first run, 48 min) and `<storage>/bake-logs/20261209-192609-world` (the resume, inputs unchanged). Stage 2 log: "6 workers, 308 s, slowest task 136 s ('rooms', 'space:goblin-town', 0); 0 tasks read back from the store, 3113 baked".

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing
Validation: none
Next action: key the tasks by their inputs
Blockers / unverified: none
