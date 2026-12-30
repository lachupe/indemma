---
id: "BAKE.123"
kind: "bake"
status: "open"
priority: "P1"
area: "feature"
renamed_from: ["FEAT.517"]
owner: "unassigned"
---

# BAKE.123 — Piece store ownership, parity and the change log per kind
## Goal and scope

The user (2026-12-05, verbatim): "Why dont we just push it through? Do all steps almost at once and then debug" ... "I wouldn't even
measure in advance. Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will show
what changes." ... "may 2 transformers mutate the same rooms in different way one after another? This needs to be guarded, i guess. We
want to know." ... "Let fable review the concept and then just push it through. Move faster". And: "This is also fine. Sometimes they
might change alot, but we will notice in game. But we expect the blast radius of changes to be rational and small."

The current scope is the store's ownership guard, change journal and equivalence proof. ADR 0328 supersedes
the original file wrapper plan. Each producer writes its own pieces directly and consumers read them from the
store. Only final exporters write game files, all binary.

- BAKE.123 covers the store guarantees in `bake/shared/store.py` and per-kind reporting in `bake/bake_store_driver.py`.
- FEAT.586 and its step tickets migrate producers and consumers together, including both land stages, and remove
  intermediate files and separate file caches. BAKE.109 owns unchanged-input replay and the measurements that
  show which computations ran again. Keep those proofs as each cache moves.

## Acceptance

- A piece kind has one owner (`WrongOwner`). A second write with different bytes to the same key and kind
  in one transaction raises `SecondWrite` and rolls back. An identical put leaves the piece unchanged.
- Compare cold results with the same-input pre-migration reference at the level of facts and final game
  outputs. A one-room incremental edit matches a clean run of that edit. Report additions, changes and
  removals by kind and writer. No consumer requires a file reconstructed from pieces.

## Validation

Run `python3 -m unittest tests.test_piece_store`. For the coordinator's parity runs compare the change log from
`python3 -m bake.bake_store_driver end --work="$work"` for that run with the edit's reach and check unchanged replay with BAKE.109.

## Decisions and evidence

The following records the original experiment from Fable's concept review, “Fastest safe order”, in
`<storage>/bake-model/FABLE-CONCEPT-REVIEW.md`. Its file splitting, reconstruction and round-trip proofs
are historical. Use the scope above for new work.

- Fable decides: guard = one owner step a kind + one put a piece a transaction; wrap by splitting files, not rewriting stages; caches
  cold on both sides of a proof; found pass 1, manifest, verify, store push stay file tools (FABLE-CONCEPT-REVIEW.md).
- worker decides: kinds are `<step>:<work|out>/<path>` (a file written by two steps is two kinds, F2); keys are JSON member paths
  (`/rooms/<key>`), `~skel` (order and spacing), `~head` (format), `@offset` for 256 KiB chunks of binaries (tiles: Wave 2).
- worker decides: JSON pieces are the file's own text spans (never re-encoded), containers over 16 KiB split into members; a list of
  scalars stays one piece; a list of records is keyed by index (an insertion renames later members: Wave 2's order piece).
- worker decides: a .gz keeps its header and the deflate level that remakes it; with none found the writer's container stays and
  equality is on the decompressed bytes (slice 2 D9).
- worker decides: the ingest runs once at the bake's start (`begin`); under the driver release.sh passes `--no-ingest` to the people
  and facts steps (transform.run reads the inputs, puts none). The edge step still ingests in its own transform.run (no flag yet);
  `end` warns when any ingest after `begin` changed a piece (an input edited mid-bake, F3).
- worker decides: PYTHONHASHSEED=0 is exported by release.sh for every step and pinned by transform.main() (re-exec, F7).
- After merging slice 2 (0c03fee66): the edge step is not wrapped (its edge kinds own work/edges.json.gz;
  else a second writer and 90 MB twice); the new bake modules are named in tests/test_code_stages.py; the piece table is a rowid
  table (WITHOUT ROWID left 176 of 412 MB unused; an older store keeps its table).
- Commit slip: fb080e886 (bake/piece_formats.py, the helper's) says "FEAT.516 Wave 0" in its subject; it belongs to BAKE.123.
- Hidden channels named, not pieces (driver PRIVATE): runs/ snapshots, surface/ resume state, planes/tiles keeps.

## Handoff / resume

For the next proof use the direct piece and journal checks above. The Wave 1 wrapper is superseded.

### Original handoff, 2026-12-05
Commit: (this branch, feat/piece-store-all)
Implemented: Wave 0, the Wave 1 wiring, slice 2 merged
Validation: Proof 0 0 of 90 files differ (3 Python-gzip files: content equal, container level not found)
Next action: Wave 1 proof bakes (Proof 1)
Blockers / unverified: the bakes wait for the coordinator's window

Slice C (per change, edges; feat/pc-c): the edge step computes the rooms its changed inputs wake (bake/transform_edges.py on
bake/dirty.py; bake_edges.gd --only/--view; EdgeWays.sides_of(), closed_reach(), rank_of()). Proofs (tools/edges_proof.py 2, 3 on the
real map): incremental == cold == whole emit, byte for byte; 8 rooms decided each; producer 30 s (whole 293-436 s), the step's Python
15-18 s. Open: the producer reads the last release's land from data/world (open() trace), which D3 of ADR 0257 says it does not;
per change it is caught only through the rooms' views (layout, ledge, border way).

## Branch review 2026-12-16

Branch origin/feat/pc-masks (reviewed 2026-12-16): 'needles': bake/land_mask.py write() cleans the mask and settles needles and pits; the surface passes (borders, rivers, blades, water beds, valleys, tile corridor clip) write through it; test_land_mask.py and a ratchet; it also amends ADR 0261 (the user: "Fill under a room is the correct thing to take"; branch feat/pc-tiles holds that paragraph alone and is its ancestor). Not on main: all touched files moved into bake/surface, bake/water, bake/land, bake/inputs. Left: port about 150 lines of new module plus 8 small call-site edits, first check on a recent land bake whether the needles still show, prove with one land bake in the next batch; at least copy the ADR 0261 paragraph. Note this ticket on main became the piece-store ticket, so the needles work has no text here.

Slice needles (feat/517-mask-needles-1216, re-done from feat/pc-masks on main's folders): the user, "would be great to find what
leads to the needles. This points to some mistake or issue with calculation". Every surface and water pass that wrote new heights
through a hard-edged mask now writes through bake/shared/land_mask.py write() (fact `land.masked_write`): the mask closed and opened by
one point, only finite heights put, then no point the write made a needle or a pit stays one (held points stay, the change beside them
gives way). bake/needles.py moved to bake/shared/needles.py. tests/test_land_mask.py (rules, the notch and the drain on made-up land,
which make 1 pit and 6 needles on the old code; contract with tests/land_mask_ratchet.json for the later stages). ADR 0261 carries the
user's 2026-12-05 "Fill under a room is the correct thing to take". The shipped land on 16 Dec held 1064 needles and 288 pits (reach 1,
rise 1 unit). Needs the next land bake; the planes, hand, door and side stages' raw writes stay in the ratchet.
Follow-ups filed: FIX.1180 (piece keys must include the producing code: the landing bake of this slice must not read old surface and water pieces), FEAT.643 (the ratchet's raw writes onto land_mask.write(), ratchet deleted).

## Audit 2026-12-20

Stale stage `gate` and deleted branch `feat/517-mask-needles-1216` cleared: slice `508bbc4cb4` landed 2026-12-16 with follow-ups FIX.1180 and FEAT.643 filed; remaining FEAT.517 scope stays open.

## Audit 2026-12-30

Built and on main: one owner and one write per piece (bake/shared/store.py WrongOwner, SecondWrite) and the change log per kind (bake/bake_store_driver.py, called by bake/release.sh). Open: a one-edit bake compared with a clean bake of the same edit, for the whole bake; only pieces of it were compared (BAKE.109, 2026-12-15).
