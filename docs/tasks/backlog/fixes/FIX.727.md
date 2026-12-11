---
id: "FIX.727"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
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

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: both shots of 17396 are near-black top-down views full of mist; no door, wall or doorway piece on the east side can be made out, and 9083 has no picture.

Look at: an eye-level, lit view of 17396 east and 9083 north: does each door stand in a wall course or a doorway piece; and tools/entrance_report.py no longer listing them

Pictures:

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 17396, 9083.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: FIX.907 slice 2 d7f8db512b seat course; verify 12-01 unsure; run entrance_report
