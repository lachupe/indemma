---
id: "FIX.249"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.249"
owner: "unassigned"
closed: "2026-10-29"
---

# FIX.249 — Miniature stretch cap max_stretch 3 -> 2

## Closing evidence

Closed 2026-10-29 as done: be311a72f is on main; max_stretch is 2.0 in data/world/rule_settings.json and rule_settings.gd. Triage 2026-10-29 (critic-tickets TS-11).

## Goal and scope

The user's decision of 2026-10-21: "I would prefer to set max_stretch to 2 actually. 3 is quite insane. Same as
squeezing more than one room is done via miniatures."

`max_stretch` (L-12, how much longer one way than the other a miniature's rooms may be drawn to fill their footprint)
goes from 3.0 to 2.0: `data/world/rule_settings.json`, the default in `tools/found_gd/layout/rule_settings.gd`, and
docs/current/map-layout.md ("The fit and the display").

## Acceptance

- `max_stretch` is 2.0 in the settings file and the default; no doc in docs/current states 3.
- found.json refreshed against the new rule; every changed entry is a miniature whose stretch the cap now limits.

## Validation

`tools/found_refresh.sh --map=<store map>`; `tools/quick_gate.sh` with rule_settings_smoke, found_fresh_smoke,
found_equivalence_smoke, local_spaces_smoke. No world bake: the user decides when to bake.

## Decisions and evidence

- 2026-10-21, user: cap 2, not 3.
- 2026-10-22: baked in the release bake world-b93c5aa2 (grid 4f6e81d9) with the mountain shape (FEAT.87, branch
  terrain/mountain-shape); found_fresh, found_equivalence green on it.

## Handoff / resume

Updated: 2026-10-21
Commit: branch fix/max-stretch-2
Implemented: max_stretch 3.0 -> 2.0
Validation: see commit
Next action: the next world bake, then found pass 2 (FIX.217 order)
Blockers / unverified: none
Proposed TODO / changelog text: Miniatures are stretched at most 2x along their longer side (was 3x).
