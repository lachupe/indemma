---
id: "FIX.1059"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1059 — One owner of 'this cell touches the true sea': the sea mask's three cell reductions beside land.cell's sea
## Goal and scope

Four bake sites decide "is this cell sea", each with its own reduction, beside one another and beside land.cell's `sea` (bake/land_cells.py, FEAT.586):
the blue cut over the mean of the cell's classes.bin texels (READ_SEA; it counts a lake as sea, bake/land_codecs.py), and three readers of the sea mask
(the sea apart from lakes, bake/sea.py) that reduce it to a cell differently:

- tools/side_kinds.py:422 any sea_mask texel of the cell at or over 128;
- bake/planes_faces.py:1556 sea_at(), the sea_mask texel at the cell's middle;
- bake/frame_land.py:1002 and :1104, the sea mask at the room's cell.

Goal: one owner of "this cell touches the true sea" (sea mask, no lakes) and one of "this cell is sea or lake" (land.cell), the three mask readers calling the first. Fable's review of FEAT.586 slices 2a+2b, F9: the three run inside or before the stage that writes land_cells, so FEAT.586 left them as they are.

Fact and owner: new: land.sea_cell (the sea mask's cell reduction); land.cell stays the owner of the blue-cut sea.

## Acceptance

- The four sites ask one function for their cell, or the difference is named in facts.json and kept on purpose.
- The bake's outputs move only where a reduction differed (a trial bake lists them).

## Validation

tests/test_fact_owners.py with the new row; a rule test on the reduction; quick_gate plain.

## Decisions and evidence

The review: <storage>/bake-model/switch/FABLE-REVIEW-EDGE-LAND.md, F9.

## Handoff / resume

Updated: 2026-12-10
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing; opened from the FEAT.586 review.
Validation: none.
Next action: read the four sites and decide the one reduction.
Blockers / unverified: none
