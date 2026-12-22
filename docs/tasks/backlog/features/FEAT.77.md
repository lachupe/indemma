---
id: "FEAT.77"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.77"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.77 — Editor commands (m*, s*) only in developer mode: on by default on the user's machines (machine.conf), off in release
## Goal and scope

The user, 2026-10-21: "all editor commands, m* and s* should only be available in developer mode. Per default ON for my machines, but off in release."
Today the Developer menu is ticked in Settings › Data and logs; the geometry editor's words (GeometryEditor.takes()) are taken whatever it says. Gate every m*/s* word (and the editor's pointer and panel) on developer mode; refused words fall through as an unknown command, never sent to MUME. Default: on where `<git common dir>/machine.conf` says DEV_MODE=1 (written on the user's machines, read by run.sh into the game), off in an exported release.

Part of FEAT.76 (map-edit sessions) where it says so; built before the first Edit pack (Q26).

## Acceptance

- Outside developer mode (Settings › Data and logs › Developer menu, `MenuRegistry.developer`) every m*/s* word the
  editor takes is refused as no command and never sent to MUME; `mrequest` and `mgoto` stay. Turning it off shuts the
  editor (its panel and pointer).
- `machine.conf` `DEV_MODE=1` starts a game run in developer mode (run.sh passes `MUME3D_DEV_MODE`, never to a
  `--script` run); an exported release ignores it (`OS.has_feature("template")`).

## Validation

room_moves_smoke (developer off: mincx refused, nothing moved, the editor shut); editor_smoke, review_views_smoke,
discovery_smoke, ground_model_smoke set developer mode themselves; the branch's quick gate. `DEV_MODE=1` is not written
into any machine.conf by this branch.

## Decisions and evidence

- Developer mode is the existing Developer menu switch; the machine's DEV_MODE turns it on at start (OR with the saved
  setting: a saved "developer": false must not hide the editor on the user's machines, which is what "default ON for my
  machines" asks). Turning it off for one run still works.
- Only a game run gets it: tests and tools behave the same on every machine (the desktop runs everyone's tests).
- `mrequest` stays for every player (map-edit requests from players); `mgoto` moves the view only.

## Handoff / resume

Updated: 2026-10-23
Commit: branch editor/toolkit
Implemented: MenuRegistry.machine_developer(); map_explorer's start; main_menu's developer_changed shuts the editor;
GeometryEditor.developer() and the refusal in command(); tools/machine.sh DEV_MODE; run.sh MUME3D_DEV_MODE for game
runs; tests set developer mode; docs (setup, editor-and-map-edits).
Validation: see the branch hand-over.
Next action: the user (or the coordinator) adds `DEV_MODE=1` to `<git common dir>/machine.conf` on the machines the user
plays on.
Blockers / unverified: not tried in a live game; release export not built.
Proposed TODO / changelog text: FEAT.77: the map editor's commands, panel and pointer only in developer mode, on at
start where machine.conf says DEV_MODE=1, never in a release.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; the editor toolkit landed 10-22/23, only the look is left (critic TS-3 upheld)

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
