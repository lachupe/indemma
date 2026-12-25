# The bake goal: where each step stands

History, the state of 2026-12-11. The plan that holds is [the bake track](bake-track.md#current-plan-2026-12-25).

The rule is [ADR 0328](../adr/archive/0328-the-bake-inputs-python-transformers-pieces-in-the-store-exporters-at-t.md) (the user, 2026-12-11):
inputs, Python transformers, every intermediate as pieces in the store, every step resumable and per edit, binary files only from the
exporters at the end, a step's code independent. The first state of each step comes from the read-only review of 2026-12-11
(`<storage>/bake-review-1211/REVIEW.md`); owners mark their rows on the branch that changes them.

Owners: **R** the Bake reshaping session (store, step rules, ways and layout port), **P** the perf session (room tiles).
Goal points: **P** Python · **D** intermediates in the store only · **R** resumable · **E** per edit · **X** binary export only at
the end · **I** code independent. `+` holds, `~` partly, `-` not yet.

## Steps

| Tag | Step | Owner | P | D | R | E | X | I | Work that closes it | State |
|---|---|---|---|---|---|---|---|---|---|---|
| begin | ingest | R | + | + | + | + | + | + | — | holds |
| 1 | found pass 1 (Godot found tool) | R | - | - | - | - | - | + | ways and layout port (the found derive, F22) | in progress, feat/ways-store |
| 1s | readings' sides | R | + | - | - | - | - | + | pieces instead of the committed JSON | open |
| 2 | reading facts | R | + | ~ | + | + | - | + | stages read `fact` pieces, not `reading_facts.json` | open |
| 2p | people | R | + | ~ | + | + | - | + | stages read `people` pieces, not `people.json` | open |
| 3l | rooms layout (Godot) | R | - | ~ | ~ | - | - | + | ways and layout port; Godot hand-over home | in progress, feat/ways-store |
| 3 | edges | R | + | ~ | + | + | - | + | stages read `edge` pieces, not `edges.json.gz` | open |
| 3r | rooms | R | + | ~ | + | + | - | + | stages read `room_fact` pieces | open |
| 4 | bake facts (Godot) | R | - | - | - | - | - | + | ways and layout port | in progress, feat/ways-store |
| 5 | stage 1, land (`tools/world_bake.py`) | R | + | ~ | - | ~ | - | ~ | file caches into the store; stage split into steps | open |
| 6e | edges on the land | R | ~ | + | + | ~ | - | + | reads land pieces, not stage 1's folder | open |
| 6c | cave shell's rooms | R | + | - | ~ | - | - | + | a piece, not `shell_rooms.json` | open |
| 6w, 6m | ledges and way records (Godot), put in place | R | - | - | - | - | - | ~ | ways and layout port; way facts as pieces, one export | in progress, feat/ways-store |
| 7 | stage 2, world | R | + | ~ | - | ~ | - | ~ | file caches into the store; stage split; ledges in one pass | open |
| 8s, 8r | ways seated | R | ~ | + | ~ | - | - | + | seat in Python (W8) | partly: seat pieces and the hand-over home on feat/ways-store |
| 8 | found land, layout into the store (Godot) | R | - | ~ | ~ | ~ | + | + | ways and layout port | in progress, feat/ways-store |
| 8o | ground owners | R | + | - | ~ | - | - | + | pieces, binary export | open |
| 8i | land's inputs | R | + | + | + | + | + | + | — | holds |
| 8x | layout export | R | + | + | + | ~ | + | + | — | holds |
| 8f | far levels (Godot draws dirty tiles) | R | ~ | + | + | + | + | + | — | holds (Godot draws only) |
| 8t | room tiles produce (Godot produces only changed rooms; Python driver) | P | ~ | + | + | + | + | + | — (Godot stays the producer; candidates from Dirty keys once layout and ways are pieces) | holds on perf/36-tiles-store |
| 8tp | room tiles packed (changed tiles only) | P | + | + | + | + | + | + | — | holds on perf/36-tiles-store |
| 8te | room tiles export (`room_tiles.bin`, RTL1 tables) | P | + | + | + | ~ | + | + | — (whole file from pieces, as 8x) | holds on perf/36-tiles-store |
| 9 | manifest and binary twins | R | + | ~ | + | - | - | + | exporters from pieces, not twins of JSON | open |
| 10 | verify | R | + | + | + | + | + | + | — | holds (a check) |

## Work, in order

| # | Work | Owner | Branch or ticket | State |
|---|---|---|---|---|
| 1 | Room tiles onto the store (8t, 8tp, 8te; ground and trees; props next) | P | perf/36-tiles-store; PERF.97 (cave shell onto the RTL1 tables) | done on the branch |
| 2 | One hand-over home for Godot steps (`paths.handover`), ignored by the read recorder | R | feat/ways-store 8e4851ea6e | done on the branch |
| 3 | Ways and layout to Python, way facts as per-room pieces, one export of the game's file | R | feat/ways-store | in progress |
| 4 | Stages 1 and 2 read pieces, not the JSON exports | R | — | open |
| 5 | File caches into the store (cave shell tasks, coarse bodies, side plan, story shifts, stamp and constraints) | R | — | open |
| 6 | Stages 1 and 2 split into release steps; ledges in one pass | R | — | open |
| 7 | File keep and resume file sums deleted; every game file exported from pieces | R | — | open |
| — | Each step owns a code folder; a code set holds the code that ran and decides output (ADR 0314, 0324) | R | BAKE.110 (main); perf/pkg28-cold | BAKE.110 done; code sets in pkg28 |
