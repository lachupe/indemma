---
id: "PERF.212"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
worker_size: "medium"
landed: "9cadeaaf146d 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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
Commit: perf/idle-scans-1223 @ cb247d18951657ef2a4346fce08af4070bf1f1f0 (pushed), origin/main 9622e3a4d8 merged.
Implemented: five items; review fixes (longest slow frame of each second and the number left out; the idle smokes' weak
and missing cases). Merge with FEAT.737: a client connected to the game's port counts as the attached session.
Validation: independent review "land after fixes", fixes made. On the rented machine 8 of 8 (scripts_compile,
architecture, inspector, client_inspect, client_port, filler_idle, wall_idle, land_idle). wall_idle goes red when the
reset in wall_fade.gd fade_room (line 264 then) is removed. Red on main too: instance_cache_smoke (node count after
everything is freed), space_shell_smoke (guard-tower walls).
Gate: tools/quick_gate.sh --landing passed on the rented machine for this commit (8 of 8, 6 cached); handover_check ok, bake fresh.
Next action: the coordinator lands.
Blockers / unverified: no saving in ms measured; no pictures; the character sheet item has no test of its own.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
