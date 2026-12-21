---
id: "FIX.1290"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "window_region_smoke passes at 1280x800 and all sizes"}
topic_plan: "self"
fast_check: "tests/window_region_smoke.gd"
deep_check: "none: pure layout smoke test"
implementers: ["agy-ca702afd"]
landed: "696b6804f7ef 2026-12-20"
stage: "live"
branch: "fix/1290-window-region-global-reader-1220"
stage_note: "Coordinator \u00b7 test-only proof unavailable, check scope and named tests in Validation"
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

## Independent review

Reviewer: fresh reviewer 3b445730, 2026-12-20. Handed over at 696b6804f7; the message names no separate SHA for the review. That is the landed commit. Verdict: PASS. Original: status board, message 508d54902bdd, from agy-ca702afd.
