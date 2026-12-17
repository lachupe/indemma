---
id: "FIX.342"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.342 — Found: a hand line on a stored rules space found in pieces makes a load derive it smaller than the found run
## Goal and scope

Found while landing mapedit batch 2026-11-01: a hand line on a rules space id that found.json already holds (a turned-down
line, or `rooms` listed on a stored id) is put "apart" (S-18), so `merge_one_places()` does not merge it. With found.json
loaded, the live derive then comes out smaller than the stored space (the Hobbit Hole lost 19847 Hillside, the
Rock-covered Corridor 119961 Bedroom), while the found run derives without that effect, so `accept` never sees the
difference and found_fresh_smoke / found_equivalence_smoke fail forever. Only stored spaces found in pieces are hit.
Batch 2 worked round it in data (a new `-home` id, the rules space `state: rejected`, found.json's two entries dropped by
its writer). Remove the inconsistency at its source: the found run and a load must derive the same.

## Acceptance

- A hand line on a stored, multi-piece rules space gives the same space in the found run and in a load (a rule test).

## Handoff / resume

Updated: 2026-11-01, Europe/Berlin
Next action: find where S-18 sets a line apart and make the found run do the same.

## Closed (2026-12-17)

Done on main at the source the ticket names. The found run and a load now build S-18's "apart" set from the same input:
tools/found_gd/steps/found_tool.gd run() reads found.json into the overlay before `SpaceRules.new(catalogue, overlay)`, so
SpaceRules._apart_stored (stored_apart_rooms()) and _apart_listed are what a load's SpaceRulesLoad.derive() /
_derive_fresh() sees with found.json loaded; the found run no longer derives without it. stored_apart() asks as the matcher
asks (SpaceIds.KEEP_SHARE of both rooms), so a piece of a place turned down as one whole is not held apart and merges in both
paths. The check that the two agree is tests/found_fresh_smoke.gd (map tier: every stored space equals the rules run afresh
with the shipped layers and found.json, SpaceRulesLoad.same_space()) and tests/found_equivalence_smoke.gd (nightly: a stored
load lays the map out exactly as a computed one). Both are comparisons of two paths, a rule, not a recorded state; FIX.762's
found refresh brought them green. No synthetic fixture added: S-18 needs a place's pieces under one parent and area, which
these two checks already exercise on the real map.
