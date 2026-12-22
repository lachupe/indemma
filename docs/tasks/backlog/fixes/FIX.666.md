---
id: "FIX.666"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.793"
superseded_by: "FIX.793"
closed: "2026-12-12"
---

# FIX.666 — Small-room courses laid along a multi-cell run, far past their own side (side_small.lay; Fornost A077, MAPEDIT.615)
## Goal and scope

<Observable behavior; owned paths; relevant contract/design links.>

## Acceptance

- <Behavior or invariant distinguishing success.>
- <Compatibility requirement when relevant.>

## Validation

<Named development check; quick-gate invocation; broader verifier/visual/live
follow-up if required. NO SLOT is incomplete, never a pass.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Preserve existing FIX/MAPEDIT/FEAT IDs when migrating from TODO.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Goal and scope (filed by the coordinator, 2026-11-26, from the MAPEDIT.615 worker's finding)

At Fornost's Ruined King's Road 3952 the north exit 3952<->3953 is an open edge with nothing of its own on its line, yet
bushes and a wattle fence close it: they belong to OTHER sides of the miniature A077, laid far beyond their own stretch:
`3983:south|` (four rooms west) runs 8.05 units along that line where its side is 1.46; `3973:east|` runs 14.3 (side 2.9);
`3963:east|` 12 (side 2.9). So bake/side_small.lay() lays a small room's course along a multi-cell run instead of its own
side. Fix at the source: each side's pieces stay on its own stretch; a map-wide check (pieces of a side beyond its stretch,
ratchet to 0). MAPEDIT.615 closes with this ticket (its picture: 3952 looking north is a clear opening).

Evidence: MAPEDIT.615 Handoff (d58d7f0b8 on fix/batch-h); pictures storage/tmp/h3-final/3952-eyes0.png, h3-before/.

## Handoff 2026-11-26 (batch F worker, F1)

Cause: bake/side_small.in_units() divided a composed record's lengths along the side (its secondary stretches' `from`/`to`, a join's
`units`) by the room's scale, as if they were world units of the real side. They are a cell side's units already (side_compose lays a run
cell by cell, `at` a cell long), which is exactly what the room-unit side virtual() lays on: so a secondary of 3983:south| (field fence
2.66..8.07) landed at 29..89 on a 16-unit room-unit side, lay_side() laid the main course up to 29 and the fence past it, and shrink() put
them 8 units along a 1.46-unit side, across 3953|3952's open exit (3973:east| and 3963:east| the same); a join's 6 units became 66, the
whole side.

Fix (by rule, at the source): in_units() keeps the record's lengths as composed (moves only its points: joins' corners, the entrance), and
side_pieces.lay_side() lays a secondary on the side's own stretch only (cut at [0, L]; one wholly past the end lays nothing), for every side.
Map-wide check: side_pieces.past_stretch() names each side with a piece whose middle stands past its stretch's ends by more than its own half
size and PAST_REACH (2 room units, a kit's corner module) at its scale; the report's line and the header's `past_stretch` (side_frames.encode());
tests/test_side_small.py OwnStretch holds the shipped header at none (before: 3 sides of A077 at 6.6..11 units; after: 0). Decided by the
worker (Fable unavailable), 2026-11-26: PAST_REACH 2 room units (the largest legitimate overshoot measured map-wide was a kit corner at 1.7).

Validation: preview_bake.sh --steps=sides on fix/batch-f (report: "sides with pieces past their own stretch: 0"); the python tests reading
the baked world against it (tests/test_side_*.py, test_world_bake_found, test_house_walls_baked, test_open_world_kits, test_place_walls: 544
passed). Pictures (off screen): storage/tmp/batchf/F1/3952-eyes0.png (3952 looking north: an open paved way, no bush row or wattle; before:
storage/tmp/h3-final/3952-eyes0.png), 3952-play.png, 3952-wide.png (A077's courses still drawn), 3983-eyes0/play/wide.png.
Stale bake stage: sides (side_pieces.bin; sides.json unchanged).
Next action: the coordinator's gate. Blockers / unverified: none.

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: no pictures of its own; the only evidence is MAPEDIT.615's 3952 set, where north at eye level is open but from above lines still lie inside the paved way (a wall down the road's middle, a stub at the label, a hedge across the flagstones), which may be courses past their stretch

Look at: rooms 3952, 3953, 3983, 3973, 3963 (Fornost A077 miniature), from above: no course across or along an open exit; compare with storage/tmp/h3-final/3952-eyes0.png

Pictures:

Capture rooms: 3952, 3953

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit d58d7f0b8; main commit b9bbb1a3f: MAPEDIT.615: Fornost 3952's
- the branch field was: fix/batch-f@068f6d60a

## Covered by FIX.793 (2026-12-02)

This defect is one case of root-cause ticket FIX.793, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.793's proof must cover: when FIX.793 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.793

Small-room courses along a multi-cell run are a one-course-per-stretch case. Closed 2026-12-11 in the Track C triage: duplicate of FIX.793.
