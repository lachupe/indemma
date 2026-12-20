---
id: "FIX.1290"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "window_region_smoke passes at 1280x800 and all sizes"}
topic_plan: "self"
fast_check: "tests/window_region_smoke.gd"
deep_check: "none: pure layout smoke test"
implementers: ["agy-ca702afd"]
stage: "gate"
branch: "fix/1290-window-region-global-reader-1220"
stage_note: "quick_gate --landing PASS, fresh review PASS; NO BAKE"
assignment: {"session": "agy-ca702afd", "machine": "archalpha", "started": "2026-12-20T09:03:37Z"}
---

# FIX.1290 — window_region_smoke red on main: the Global Reader stands over the top bar at 1280x800
## Goal and scope

Found 2026-12-19 by the FEAT.684 session: `tests/window_region_smoke.gd` fails on origin/main (63e97d4a48), with
main's own HUD files: "global_reader_window at (1280, 800) stands inside the free region: [P: (460.0, 24.0),
S: (808.0, 752.0)] (region [P: (460.0, 31.0), S: (808.0, 624.0)])". The Global Reader (`WindowPlace.set_full_height`,
`fill_height`) takes the whole screen height and starts above the free region (top bar) and runs below it.
Outcome: find which landing changed the region or the full-height rule and make them agree.

## Acceptance

- window_region_smoke passes at 1280x800 and its other sizes.

## Validation

- tests/window_region_smoke.gd
