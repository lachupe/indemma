---
id: "FEAT.517"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.517 — Every bake step's output in the piece store: cold store bake == plain bake, the change log per kind
## Goal and scope

The user (2026-12-05, verbatim): "Why dont we just push it through? Do all steps almost at once and then debug" ... "I wouldn't even
measure in advance. Transformers shall be allowed to read inputs they need and write outputs they deem as changed. Change log will show
what changes." ... "may 2 transformers mutate the same rooms in different way one after another? This needs to be guarded, i guess. We
want to know." ... "Let fable review the concept and then just push it through. Move faster". And: "This is also fine. Sometimes they
might change alot, but we will notice in game. But we expect the blast radius of changes to be rational and small."

Plan: Fable's concept review (storage bake-model/FABLE-CONCEPT-REVIEW.md, section 2: Wave 0, Proof 0, Wave 1, Proof 1; Wave 2 later).
Every step of the release bake keeps its old writer; with BAKE_STORE_WRAP=1 bake/release.sh wraps each step (bake/bake_store_driver.py):
the files it wrote are split into pieces of the step's own kinds (bake/file_pieces.py), put read-on-write in one transaction, and the
file the next step reads is exported back from the pieces. The journal is the change log per kind.

Owned paths: bake/store.py (guard, put_bytes; additive), bake/file_pieces.py, bake/bake_store_driver.py, bake/release.sh (the hooks,
PYTHONHASHSEED, RELEASE_WORK), tests/test_piece_store.py, tests/test_file_pieces.py.

Fact and owner: none new (the store wraps the files their writers already own; one owner per piece kind is the store's guard).

## Acceptance

- Guard: a piece kind has one owner step (WrongOwner); one (kind, key) written twice in a transaction with other bytes raises
  SecondWrite; the transaction rolls back.
- Proof 0: join(split(f)) == f for every manifest OUTPUT of a release and every scratch input of its keep folder.
- Proof 1: a cold store bake == the same commit's plain bake file by file (content; .gz decompressed), files that differ on their own
  in two plain bakes excluded by name; one edit: incremental == cold; the change log per kind beside the edit's size.

## Validation

python3 -m pytest tests/test_piece_store.py tests/test_file_pieces.py; `python3 -m bake.bake_store_driver roundtrip` (Proof 0);
proof bakes in storage bake-model/all (Proof 1). State: storage bake-model/ALL-STATE.md.

## Decisions and evidence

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
- After merging slice 2 (0c03fee66, Fable's review section 5): the edge step is not wrapped (its edge kinds own work/edges.json.gz;
  else a second writer and 90 MB twice); the new bake modules are named in tests/test_code_stages.py; the piece table is a rowid
  table (WITHOUT ROWID left 176 of 412 MB unused; an older store keeps its table).
- Commit slip: fb080e886 (bake/piece_formats.py, the helper's) says "FEAT.516 Wave 0" in its subject; it belongs to FEAT.517.
- Hidden channels named, not pieces (driver PRIVATE): runs/ snapshots, surface/ resume state, planes/tiles keeps.

## Handoff / resume

Updated: 2026-12-05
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
