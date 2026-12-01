---
id: "FIX.342"
kind: "fix"
status: "open"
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
