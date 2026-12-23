---
id: "PERF.212"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "medium"
---

# PERF.212 — Per-frame main-thread scans run again although nothing changed (filler, storey cuts, land keys, character sheet, inspector)
## Goal and scope

Request: the user, 2026-12-23: "we need to continue work on finding out, what still makes use slow."
Outcome: per-frame main-thread jobs skip their work while nothing changed, with the same picture and behaviour: the forest
filler's missing-chunk scan, storey cuts and the bridge over the body, the land's way holes and held floors, the closed
character sheet, the inspector's noting of slow frames. Excluded: picks, light, audio, ground cover, explorer.dial (PERF.208).
Depends on: none.
Constraints: none beyond AGENTS.md.

## Acceptance

- A settled scene does none of the filler scan, the storey-cut and bridge lookups or the land's gathering, and each
  input's change still does the work.
- A closed character sheet is not filled again. With no session attached slow frames are noted at most once a second.

## Validation

filler_idle_smoke, wall_idle_smoke, land_idle_smoke; review and a measured number (none taken yet).

## Decisions and evidence

- The layout's version is practically never raised at run time, so the keys hold the places' version too.
- The closed character sheet was redrawn because Godot turns processing on when the node becomes ready.
- On the old sources the three idle smokes fail on the standing work (65 chunks looked at, 10 floor asks and 10 layout
  asks in 5 settled frames).

## Handoff / resume

Updated: 2026-12-23
Commit: perf/idle-scans-1223 (pushed)
Implemented: five items, one commit each.
Validation: idle smokes and covering fast and map smokes pass on the test machine; no full gate.
Next action: independent review, frame measurement.
Blockers / unverified: no saving in ms measured; items 4 and 5 have no test of their own.
