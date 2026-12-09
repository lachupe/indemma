---
id: "FEAT.586"
kind: "feature"
status: "open"
priority: "P0"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.586 — The bake is Python: every Godot step ported, steps talk through the store, the last step writes the game's binaries
## Goal and scope

The user, 2026-12-09, on the bake of package huntbake:

> We said each step writes into the store. At the very end we produce binary for the game. This was agreed design

> What I said was - instead of json files in the end, write binary. Game reads only binary. THIS was desired, not twins.

> why is this not passed throug the store? THis is the idea. steps communicated data through the store

> Write this down as one topic ticket, to convert everything to python.

> Every step is SINGLE, every step is RESUMABLE (...) This is a MUST

One topic, three parts, in this order.

**1. Every Godot step of the bake becomes Python**, computing per room or per piece and putting its results into the piece
store (ADR 0256), as the edge step already does. The Godot steps of a release bake today, with the time of the 2026-12-09
bake (first run / the resume with unchanged inputs):

| Step | Script | What it does | Result today | Time |
|---|---|---|---|---|
| found pass 1 | `tools/found.gd refresh` | the found layer's placement answers before the bake | a file in git | left out in landings |
| rooms layout | `bake/steps/layout_rooms.gd` | the map laid out without land: each room's storey and rectangle for the room facts | the store, by a transformer | 410 s (306 s waiting for a slot) / 3 s |
| settle input and census | `tools/found.gd bake-input` | rooms on the land, rivers under bridges, decks, deathtraps, spaces, rects, paths | files | 57 s / 55 s |
| edges on the land | `bake/steps/edge_land.gd` | the land's answers for the edges that ask it | the store, by a transformer | 234 s / 211 s |
| ledge courses and way records | `bake/steps/bake_ways.gd` | ledge courses; stairs, ladders and slopes fitted on stage 1's land | files | 94 s / 93 s |
| ground ways seated | `bake/steps/bake_ways.gd --seat=ground` | the ways' ground ends on the final land | a file | 81 s / 82 s |
| found land | `tools/found.gd land` | placement answers on the final land and the layout the game draws | files | 87 s / 88 s |
| props layer | `tools/bake_props.gd` | props per room, before the bake when stale | a file | not run |

About 16 of 48 minutes in the first run and 9 of 27 in the resume; only the rooms layout replays. Order by time saved:
edges on the land; the ways (two steps, one port); found land with the layout (the same layout code as the rooms layout:
one port); the census; the found layer; the props.

**2. Steps talk through the store, never through files.** No step reads another step's file. The baked layout is the worst
case: one Godot run writes the whole map as `layout.json` (135 MB of type-tagged values for 30,035 rooms; over the store's
file limit, it stopped the push of package huntbake), and the twin writer, the ground owners, the layout pieces check and the
verify read that file. ADR 0266's words asked for "per room and per space pieces/binary files written by the bake".

**3. The last step writes the game's binaries from the store; the pack holds no JSON.** ADR 0262's words: "we want godot
binaries", "Just do the conversion to godots binary". What was built keeps every JSON output and adds a binary twin beside
it, so the world pack carries the data twice (`rooms.json.gz` 13 MB and `rooms.var` 17 MB) and every new output inherits the
pattern. Wanted: one export at the end of the bake writes the files the game reads, binary only; the bake's checks and tools
read the store; a person who wants JSON asks an export command for it.

Not in this ticket: the land stages' own time (PERF.76, PERF.77, PERF.79), the cave shell (PERF.78), the landing tools'
resume (PERF.80).

Owned paths: `bake/steps/`, `bake/layout/`, `tools/found.gd` and its tool, `bake/release.sh`, `bake/godot_variant.py`,
`bake/manifest.py`, the transformers.

Fact and owner: each ported step keeps its facts' one owner (docs/contracts/facts.json); the Godot writer is deleted in the
same branch as its Python one lands (rip out, never two writers side by side).

## Acceptance

- A release bake starts no Godot.
- No bake step opens a file another step wrote: every hand-over is a piece kind in the store with one owner
  (a contract test forbids the rest, ratchet 0).
- The world pack holds no JSON the game does not read, and no file with a twin; the game reads binary only.
- A bake with unchanged inputs runs no step's computation; a one-room edit re-runs what that room reaches, stated per step.
- Every step of the bake can be run alone and resumed alone, by name.
- The baked world is the same within the verify's tolerances before and after each port (one cold bake compared per slice).

## Validation

Per slice: the Python tests of the ported step, an equality proof against the Godot step's output on the whole map, then one
cold and one warm release bake (COORDINATOR.md R3: bake-pipeline branches land alone). Timings warn, never fail.

## Decisions and evidence

- ADR 0256 (piece store), ADR 0262 (binary files for the game), ADR 0266 (baked layout): the decision texts of 0262 and 0266
  describe JSON files with twins; the user's words in them and above ask for pieces and binary. A new ADR for part 3 marks
  0262's decision text superseded where it differs.
- Step logs of the 2026-12-09 bake: `<storage>/bake-logs/20261209-182545-world` and `<storage>/bake-logs/20261209-192609-world`.
- Tonight's stopgap: `layout.json` is kept in the bake's folder only (`bake/manifest.py` OUTPUTS, kept "bake"); the branch
  `fix/layout-gz` (the file gzipped, a size check before the release is placed) is superseded by part 2 except for its size
  check, which is worth keeping.
- Godot cannot open the store (no SQLite without an addon, ADR 0220): until a step is ported, a Python wrapper puts its
  output into the store as pieces, as the rooms layout and the edges on the land already do.

## Handoff / resume

Updated: 2026-12-09
Commit: none
Implemented: nothing
Validation: none
Next action: the Bake reshaping session plans the slices (FEAT.517 is theirs) and starts with the edges on the land
Blockers / unverified: why the edges on the land took 211 s with unchanged inputs is not read yet
