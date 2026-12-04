---
id: "FIX.860"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "404e139b18d9 2026-12-04"
stage: "shots"
stage_note: "landed 2026-12-04; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.860 — Side pieces ignore vacated cells: the side stage's re-lay facing them never runs in the bake
## Goal and scope

FIX.442 lays a course facing a vacated cell (a cell a space's room left) again from VACATED_IN into the cell when all its pieces fell
(bake/side_pieces.py, `faces_vacated()`, counts `vacated_relaid`). It reads `world["vacated"]`, which only the side stage's command line
(main()) ever set from heights.json's `vacated`; the bake's call, extras(), never did. So the side pieces' re-lay has never run in a bake.
The LAND does lay the cells (tools/world_bake.py land_stage, lay_vacated(); world.json `vacated_cells_laid`: 550 of 857 in the exits3
release world, 2026-12-03, Fable's review): this ticket is only the side pieces' part. FIX.442 stays open for its owner.

Since fix/holds-proof-799 @ 0c85ac518 (FIX.793 S4b) both run one stage() and main() no longer sets it either, so trials and bake agree: the
re-lay is inert everywhere. This ticket decides: wire `world["vacated"]` in stage() (one place), or delete the re-lay and its counter.

Fact and owner: side.stretch_owner neighbours it; the fact "a course facing a vacated cell" has no row yet (new: side.vacated, owner
bake/side_pieces.py:stage if kept).

## Acceptance

- Either stage() sets `world["vacated"]` from heights.json and the side stage's report shows `vacated_relaid` > 0 where pieces fell,
  T0-T10 still 0; or faces_vacated() and the re-lay are deleted with a forbid.
- Views of a few vacated cells' sides before and after (development captures).

## Validation

Side stage on a copy of a release world folder (`python3 -m bake.side_pieces --map MAP --world COPY --out OUT`, the bake's own path);
python3 -m pytest -q tests/test_side_*.py; quick_gate.

## Decisions and evidence

- Found while fixing exits3's T10 (Cities, 2026-12-03): main() and extras() built their worlds differently; main() alone set `vacated`.
  The Coordinator asked for this ticket; behaviour was kept as the bake had it.

## Handoff / resume

Updated: 2026-12-03 (Cities)
Commit: none
Implemented: nothing; ticket only.
Validation: none yet.
Next action: decide wire-or-delete, measure `vacated_relaid` on a release world copy.
Blockers / unverified: whether the client or the land stage already covers vacated cells otherwise (unverified).
Slice 1 (Cities, 2026-12-04, wide2/cities): wired. stage() sets `world["vacated"]` from heights.json's `vacated` (one place; the bake and every
trial run it). Measured on bake1204's world (side_compose + side_pieces on two copies, before/after): T0-T10 0 on both, unproven 4 on both;
side_pieces.bin byte-identical. 67 one-room sides face a vacated cell, none had all its pieces fall, so `vacated_relaid` is 0 today: the rule
is live and inert on this map, tested by tests/test_vacated_cells.py Sides. Kept rather than deleted: the land lays the cells (550 of 857), and
a course facing one must not be emptied when its pieces fall.
