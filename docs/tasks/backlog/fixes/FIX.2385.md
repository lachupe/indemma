---
id: "FIX.2385"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"
verification: {"visual": "the flat roofs at 11571 and 3855 show stone, no plain slab"}
worker_size: "small"
topic_plan: "self"
fast_check: "roof smoke and focused Python tests"
deep_check: "stills of 11567 and 17860 beside a slate roof"
implementers: ["bc410bdf-7d74-5f6b-bc84-caa0fd7f992c"]
stage: "handed-over"
branch: "fix/stone-roof-surface-1230@d5d6f76ccb"
worktree: "mume3d"
stage_note: "Gate --landing passed, no bake. Before and after: <storage>/topics/after-bake2-1230/stone-roofs-before-after.jpg"
assignment: {"session": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "name": "bc410bdf-7d74-5f6b-bc84-caa0fd7f992c", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/stone-roof-surface-1230@d5d6f76ccb", "started": "2026-12-30T05:51:37Z"}
---

# FIX.2385 — Flat stone roofs are a bare beige slab without any stone surface
## Goal and scope

Request: seen by the House kit session in its pictures of the landed bake, 2026-12-30.
Outcome: flat stone roofs show the scanned stone on deck, parapet and outer face; no other roof kind changes.
Depends on: none
Constraints: client only, no bake input.

Fact and owner: none new

## Acceptance

- The flat roofs at 11571 (Tharbad) and 3855 (Fornost) show stone courses near and at map distance, no plain slab.
- A roof still opens round the figure behind it and is gone over the room you stand in.

## Validation

tests/roof_dome_smoke.gd, tests/variance_smoke.gd, tests/test_warm_declared.py; pictures 11567 and 17860.

## Decisions and evidence

Cause and count: <storage>/topics/after-bake2-1230/FAULTS.md section 2; review: REVIEW-roofs.md beside it. No snow and no wet look, as on kit roofs.

## Handoff / resume

Updated: 2026-12-30. Commit: d5d6f76ccb on fix/stone-roof-surface-1230.

## Note 2026-12-30

Capture rooms: 11567 17860. Built on fix/stone-roof-surface-1230 @ 4273a9e73c (House kit), first review by the lead done, second review running; no bake.

## Note 2026-12-30

Second review: opening one roof cannot open others. After it: the slab edge beside a tower cell closed, test list row added. Known limit, as on kit roofs: no snow and no wet look on this stone. Smokes and pictures running.
