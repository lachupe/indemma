---
id: "FIX.810"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
implementers: ["Vegetation", "e0f06ebb-e2f5-5894-a9cd-12baaa4c4a24"]
landed: "9c3bb752d8f5 2026-12-22"
landed_work: "9c3bb752d8f5"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.810 — How tall a tree stands: one size table per growth class, not six ranges
## Goal and scope

One fact, one writer. The player sees the fact below; more than one code path decides it today, and the drift counts show each side being fixed alone when something breaks (the user, 2026-12-02: "I esp. did not like the conclusion, that we do the same things at multiple plaes and only fix one when something breaks.").

A step of FIX.798 (terrain), owner UI Fixes; filed as its own ticket and linked to FIX.798: FIX.798 owns the species half, this ticket the size half.

Done looks like: one owner (named below), every copy deleted or calling it, and a forbid test in docs/contracts/facts.json that fails when a copy comes back.

From the one-writer sweep 2, 2026-12-02; registry row tree.size (state open, copies listed as `known`). Source: storage/one-writer-1202/SWEEP2.md, finding S9.

Fact and owner: tree.size (new row in docs/contracts/facts.json; `python3 tools/facts.py who tree.size`)

## Sweep finding S9 (copied from SWEEP2.md)

- Fact (player): the height of a room's trees, of the trees along its sides, of a wood's canopy and of a lone big tree; a
  forest room next to its own side band reads as one wood or as two.
- Candidate owner: one tree-size table per growth class (data, beside NatureKit's catalogue: wood, shaded wood, lone, band,
  side) read by the game's dressers and the bake's side pieces. Today none: TerrainDressing.MAX_TREE_HEIGHT calls itself the cap.
- Copies:
  - src/runtime/rooms/terrain_dressing.gd:31 MAX_TREE_HEIGHT 7.5 ("one filling half the room reads as a mistake"), :531 the room's
    trees; also caps side_dressing.gd:224 (3.0-4.4) and feature_dressing.gd:379,445 (3 or 6 default).
  - src/runtime/rooms/canopy_wood.gd:17-18 TALL closed 9-13, shaded 8-12, LONE_TALL 11-14 (Fable's look, 2026-11-14): past the cap.
  - src/runtime/rooms/band_growth.gd:11,14 BAND_TALLEST 3.6, BAND_TREES 3.6-5.4 (+ :550 a 2.4-3.4 literal); read by
    side_kind_bands.gd:592 and native_band_config.gd:43.
  - bake/side_pieces.py:84 forest_edge (tree 5.5 tall element), :87 lone_tree 7.0; bake/side_canopy.py:20-22 LAYERS, LIMB.
- Drift: terrain_dressing.gd 84 lone / canopy_wood.gd 3 lone / 6 together; terrain_dressing.gd vs bake/side_pieces.py 89 / 180 / 1.
- Proposed row: {"id": "tree.size", "sees": "how tall a tree is drawn, by where it grows (room, wood, side band, lone)",
  "owner": "planned: one table (data/props or NatureKit catalogue) per growth class", "readers": ["terrain_dressing.gd",
  "canopy_wood.gd", "band_growth.gd", "side_dressing.gd", "feature_dressing.gd", "bake/side_pieces.py"], "forbid":
  [{"pattern": "const (MAX_TREE_HEIGHT|LONE_TALL|BAND_TREES|BAND_TALLEST)\\b|\"(lone_tree|forest_edge)\":\\s*\\(", "known":
  [the files above]}]}.

## Acceptance

- The owner above is the only place that decides the fact; the copies listed are deleted or read it.
- The forbid pattern of row tree.size has an empty `known` list and passes.
- A drawn check (a test that reads what is drawn) for the fact is named in the row's `drawn_check`.
- Rooms the player sees: pictures of the rooms named above before and after, read by the picture verifier.

## Validation

Named: `python3 tools/facts.py check`, tests/test_fact_owners.py, plus the guards the owner file already has; quick_gate; a picture check on the rooms that show the fact. NO SLOT is incomplete, never a pass.

## Decisions and evidence

- Who deletes: FIX.798 (land and growth follow the room's words; its step on ForestStand.kind_of() tables is the species half);
  the size half is a new step there.

Proposed fix: one owner, the copies deleted, the forbid test above. Evidence: storage/one-writer-1202/SWEEP2.md (S9); main at fdebc2276.

## Handoff / resume

Updated: 2026-12-02 (CET)
Commit: none (filed from the one-writer sweep 2)
Implemented: nothing yet; the registry row tree.size lists the copies.
Validation: none
Next action: a session takes the ticket, reads the owner and the listed copies, and moves them one at a time (delete the copy, drop its `known` line).
Blockers / unverified: the counts and line numbers are from the read-only sweep at fdebc2276; re-read before editing.

## State 2026-12-17 (old-bugs batch 15)

Re-read against main df13338e84: nothing moved; the owner is still "planned". The tree.size forbid knows 7 files today
(paths changed since the sweep): src/shared/rooms/terrain_placing.gd MAX_TREE_HEIGHT 7.5; src/shared/rooms/canopy_stand.gd
TALL closed 9-13 / shaded 8-12 and LONE_TALL 11-14; src/runtime/rooms/band_growth.gd BAND_TALLEST 3.6, BAND_TREES 3.6-5.4;
bake/side_pieces/side_pieces.py forest_edge (tree 5.5) and lone_tree (7.0); bake/side_pieces/side_compose.py and
bake/side_pieces/canyon_dress.py (match the pattern by the names forest_edge/lone_tree as keys of other tables: footprint and
class, not heights; the pattern should be narrowed for them); tools/feature_catalogue.py lone_tree h 8.0.
The real remainder is one size table per growth class read by the game's dressers and the bake's side pieces. It touches the
bake (side_pieces.py) and changes how tall trees stand where today's ranges disagree (the canopy's 9-14 against the cap 7.5 and
the band's 3.6-5.4), so it needs a design call on the heights (Fable's look 2026-11-14 vs the cap), a package bake and pictures.
Not done in this batch (a sprawling change, owned with FIX.798's size half).
Pictures wanted on today's main: a closed wood room beside its own side band (does it read as one wood?), a lone big tree room,
and a forest edge side piece, from the landscape view.

## One table built, heights unchanged; open choices 2026-12-22

Built: data/tree_heights.json is the one table of tree heights per growth class. The game's dressers read it through TreeHeights (src/shared/rooms/tree_heights.gd), the C++ bands through NativeBandConfig, the bake's side pieces through bake/side_pieces/tree_heights.py, the feature catalogue directly. No drawn height was changed: where two copies disagreed, each has its own class. Open choices of looks, not taken. For each: A keeps today's heights, B evens them out. 1. A plain forest room beside a closed wood. Room trees are drawn from 3-4.6 and capped at 7.5 before the tree's own factors; the closed wood's stand 9-13, shaded 8-12, for the same species. Rooms: 10033 (closed) with 10032 and 10034 (plain forest); 10074 with 10091. A: the closed wood reads as a different, older wood. B: plain forest rooms rise towards the wood's range, or its rooms next to a closed one do. 2. A closed wood beside its own side. The wood stands 9-13, the trees of its side band 3.6-5.4, barriers of growth 3.8-7.2 by look. Rooms with a wood edge: 10033 south, 107278 north, 109570 east (closed); 118365 north, east, south (shaded). A: the edge reads as young growth at the wood's foot. B: a wood's own edge takes a class nearer the wood's height. 3. The baked side pieces of a closed wood. They stand lower than its trees: 20273 east 5.2-9.0, 20281 east 4.6-9.0, 20307 east 6.2-8.8, 14239 west 4.1-8.2 in the present bake. A: as today. B: the side piece takes the wood's class where the room is closed or shaded; this one needs a bake. 4. The lone tree. One named in the words stands 6 when no height is said and at most 7.5, so the catalogue's 8.0 is cut to 7.5; one under a lone canopy stands 11-14; a baked side piece 6-10. Rooms: 20819 (named in the words), 2492 ("under a big tree", lone canopy), 13055, 1418 east and west (side pieces beside a lone canopy). A: as today. B: a tree the words call huge takes the lone class wherever it is drawn. 5. The far wood, 5-8, beside rooms whose trees are 3-4.6 before their factors; a region's own height in data/overlays/regions.json overrides both. A: as today. B: the far wood takes the height of the wood it continues. The pictures the acceptance asks for have not been taken. The rooms above are read from the baked data, not looked at.

## Note 2026-12-22

2026-12-22: reviewed LAND after the gate; repaired round 2 @ 9c3bb752d8; handed to the coordinator for the combined gate. Before/after pictures of the named rooms are still owed for the acceptance (no visible change expected).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
