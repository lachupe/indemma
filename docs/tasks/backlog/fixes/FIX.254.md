---
id: "FIX.254"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.254"
owner: "unassigned"
closed: "2026-10-22"
---

# FIX.254 — MapWindow.renew: stale room without a view (room_moves_smoke flake)
## Goal and scope

`MapWindow.renew(id)` (src/runtime/world/map_window.gd:996) reads `views[id]` whenever `_stale.has(id)`, but under streaming a
stale id can have no view (retired, or not built yet): "Invalid access to property or key '3' on a base object of type
'Dictionary[String, MapRoomView]'" at map_window.gd:999, seen once in room_moves_smoke during a quick gate
(2026-10-22, step P landing; passed alone and in two earlier gates). Fix the source: one place keeps `_stale` and
`views` consistent (a stale mark is dropped when its view is retired), not a guard at this read only.

## Acceptance

- `_stale` never holds an id without a view; a contract check in room_moves_smoke (or a focused smoke) asserts it after
  streaming in and out.
- renew() of a stale id without a view builds the room fresh, no script error.

## Validation

room_moves_smoke repeated (e.g. 10 runs) without the error; `tools/quick_gate.sh room_moves_smoke`.

## Decisions and evidence

- Log: storage/tmp/mume3d-gate-*/tests/room_moves_smoke* of the step P gate (FEAT.83), line 15-16.

## Handoff / resume

Updated: 2026-10-22
Done on branch fix/254-renew. Cause: the gradual reload branch of the window's reload (map_window.gd, "A reload during
another's rebuild") retired and `views.erase(id)`d a room that an earlier reload had already marked stale, leaving `_stale`
holding an id with no view; renew() then read `views[id]`. Fix: `MapWindow.erase_view(id)` is the one place a view leaves
`views` (it drops the stale mark with it), used at all four sites; renew() builds fresh when stale without a view;
`stale_without_view()` is the contract, checked by room_moves_smoke after every `frames()` wait. room_moves_smoke 10 runs
clean. Next action: integrator lands.
