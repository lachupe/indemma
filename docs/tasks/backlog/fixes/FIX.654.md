---
id: "FIX.654"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.654 — The cave shell's rock runs through built rooms of the same place
## Goal and scope

The user, 2026-11-25: "there seems to be an issues connecting caves like this" and "Another case of cave being broken behind normal walls". Where a shell place holds built rooms (a kit, INDOORS or a cellar kept in repair) beside its cave rooms, the shell's floor, walls, ceiling, cap slabs and rim ran through the built rooms.

Cases: 5591 Storage Room (mume:14384935) and 5595 Granite Chamber in space:the-last-bridge-fortress (wave 3; the new map's stacked tunnels 123172-123187 below), and 101109 A Fallen Cellar (mume:10466845) in space:a-secret-cave (wave 2).

## Acceptance

- One look per room: a built room is rock last; a way's hollow stops at its side, where its door stands; no cap, rim or bed over a built room; no ceiling rises into a built room above.
- 0 shell triangles inside any built room on every storey (rule test in tests/test_cave_shell.py).

## Validation

Pictures after the bake: 5591 (play, eyes0, eyes180), 5595, 5599, 5592, 5594, 123174, 101109 and 101110 (play, eyes0).

## Decisions and evidence

Fixed by Cave on fix/shell-built-overlap 0762c2c92 (gate passed): three causes in bake/cave_shell/field.py and mesh.py. Lands in package s1125u with fix/cave-20680-on-houses.

## Handoff / resume

Coordinator lands s1125u after s1125t, then pictures and the verdict.

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: fixed 0762c2c92 on fix/shell-built-overlap (gate passed), landed in package s1125u; no picture verdict
