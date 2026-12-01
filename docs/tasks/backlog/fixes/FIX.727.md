---
id: "FIX.727"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-30; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.727 — Two doors into a roofed place with no wall and no doorway piece on their side: 17396 E, 9083 N (entrance_report, on main)
## Goal and scope

tools/entrance_report.py (the edge table's own lines) lists two ways drawn as a door into a roofed place whose side has no wall and
no doorway piece, so the door has nothing to stand in: 17396 east (indoors>indoors/into-space) and 9083 north (land>indoors/into-space).
Present on main's world and on the s1130c bake (2026-11-30); not from B9 (the floor rule touches no edge). Block B5 (every side
answered once): a door's side needs its wall course or a doorway piece.

## Acceptance

- entrance_report: 0 doors into a roofed place with nothing to stand in; both doors stand in a wall or a doorway piece.

## Validation

python3 tools/entrance_report.py <world>; a look at 17396 and 9083.

## Decisions and evidence

Found by the laptop's B9 trial notes, 2026-11-30.
