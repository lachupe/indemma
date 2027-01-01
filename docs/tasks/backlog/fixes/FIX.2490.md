---
id: "FIX.2490"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
requests: ["FIX.2463"]
verification: {"test": "test_roofless_names.py: both lists equal"}
topic_plan: "self"
fast_check: "test_roofless_names.py"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "in-progress"
branch: "fix/land-bake-d-0101"
worktree: "mume3d-bf-2490"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2490", "branch": "fix/land-bake-d-0101", "started": "2027-01-01T09:27:20Z"}
---

# FIX.2490 — found.gd does not know "path to", "trail to" and "lane to" as open places
## Goal and scope

Request: the review of `integration/cities-0101` @ d8aedf2f70, 2026-12-31. FIX.2463 added "path to", "path towards", "trail to", "trail towards", "lane to" and "lane towards" to `ROOFLESS_OPEN_NAMES` in `bake/room_rules/room_facts/presentation.py`. The same list in `tools/found_gd/rooms/settlements.gd` did not get them.
Outcome: both lists say the same, and a test holds them equal.
Constraints: `settlements.gd` decides which rooms count as buildings when `found.json` is made, so found spaces can move. Compare `found.json` before and after; do it between packages, not in a running one.

## Acceptance

- `ROOFLESS_OPEN_NAMES` is the same list in both files.
- A Python test reads both files and fails when a name stands in only one of them.
- 105227 (Path towards the Northern Part of Elrond's Home), the only room that differs today, is no roofless building in either.
- `found.json` made again differs in nothing else, or each difference is named here.

## Validation

Test: test_roofless_names.py, then `tools/found_refresh.sh` and a comparison of `data/overlays/found.json`.

## Decisions and evidence

Not changed with the shared city bake, on purpose: the coordinator, 2026-12-31.

## Handoff / resume

Next action: the test first, red, then the list.
