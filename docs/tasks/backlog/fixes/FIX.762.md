---
id: "FIX.762"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.762 — found.json behind the rules: 40 spaces differ (found_equivalence, found_fresh, found_live_area red on main)
## Goal and scope

Red on main in the map tier (FIX.746). Owner: the coordinator (the found layer has one writer).

found_equivalence_smoke ("the shipped layers: every space laid out is equal, field by field" and "the rules' layer is
the rules' own but the spaces turned down": dum-khazdul, abandoned-dwarven-mine, gloomy-cave, inhabited-cave, ...),
found_fresh_smoke ("found.json holds the rules' 1225 spaces as they find them now (40 turned down by a shipped layer):
space:dum-khazdul differs, ..."), found_live_area_smoke ("the rules' answer for a few spaces, found.json's for the other 1:
1224"). data/overlays/found.json lags the rules on main; a found refresh (tools/found_refresh.sh, the designated writer)
is the first step, then whatever still differs is a rule bug. Possibly near FIX.342.

## Acceptance

- the three found smokes green after a found refresh; a remaining difference filed as a rule bug. No ratchet ceiling raised; a check that turns out to assert map state is removed or made a warning (AGENTS.md
  principle 2), not re-recorded.

## Validation

`tests/run_all.sh --no-cache NAME_smoke ...` for the smokes named above.

## Decisions and evidence

Logs: `stab/map-main/` and `stab/map-main2/` in the scratch folder (SCRATCH, machine.conf) (NAME.log), main 8aab442da, 2026-12-01, found by FIX.746.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing
Validation: the reds above on main 8aab442da
Next action: read the first named smoke's log and find the cause
Blockers / unverified: whether a red needs a bake to show its fix

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: fae01300b7 found spaces binding in no room dropped; found smokes (tests/found_*_smoke.gd) exist; not re-run
