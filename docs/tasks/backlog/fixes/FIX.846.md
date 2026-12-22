---
id: "FIX.846"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "11974f0f3990 2026-12-18"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "independent reviewer (not named)", "day": "2026-12-17", "sha": "11974f0f39", "verdict": "land", "check": ["attachment_teardown_smoke", "carried_light_smoke"], "source": "<storage>/ticket-analysis-1216/oldbugs-17-review.md", "landed": "11974f0f3990 2026-12-18", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
closed: "2026-12-22"
---

# FIX.846 — A hand prop's settle handler outlives a freed figure (lambda capture freed)
## Goal and scope

BodyProps.attach() hangs a hand prop (staff, light) and connects a settle handler to the skeleton's `skeleton_updated`, disconnected only
once the body is first seen standing. A figure freed before that (a test's figure, a body rebodied or culled at once) leaves the
connection: Godot reports "Lambda capture at index 4 was freed. Passed "null" instead." (seen as a quick_gate WARN in
tests/carried_light_smoke.gd on fix/held-light-2, FIX.844, 2026-12-03). The handler checks is_instance_valid() and returns, so nothing
breaks, but the connection and the error line remain.

Owned paths: src/runtime/bodies/body_props.gd attach() (the settle handler), EntityView's teardown.

Fact and owner: none (a lifetime fix in the one prop builder).

## Acceptance

- Freeing a figure whose hand prop has not settled reports no engine error; no connection to a freed prop remains.

## Validation

tests/carried_light_smoke.gd and tests/attachment_teardown_smoke.gd with no error lines.

## Decisions and evidence

- The coordinator (2026-12-03): "file it as a small ticket for BodyProps, not in this branch".

## Handoff / resume

Updated: 2026-12-17 (old bugs batch 17)
Commit: branch fix/846-hand-settle-lifetime-1217
Implemented: the root cause was the handler itself: a lambda made in a static function belongs to no object, so nothing drops its
connection when the prop or the figure goes, and the meta and connection-list disconnects were there to make up for it. The wait is now a
node, BodyProps.HandSettle (src/runtime/bodies/hand_settle.gd), a child of the prop: it connects skeleton_updated as it enters the tree,
drops it as it leaves, places the prop once the figure is drawn standing and frees itself. EntityView.set_carried_light()'s meta
disconnect is deleted.
Validation: tests/attachment_teardown_smoke.gd (a figure taken out of the tree before its hand prop settled holds no connection, and
every skeleton_updated connection is a node's; red on the old code: "<anonymous lambda>"), tests/carried_light_smoke.gd and
tests/weapons_smoke.gd green.
Next action: land; no bake (runtime only).
Blockers / unverified: none.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: 11974f0f39. That is the landed commit. Verdict: LAND. Original: <storage>/ticket-analysis-1216/oldbugs-17-review.md.

## Independent review 2026-12-17 · 11974f0f39 · independent reviewer (not named)

- reviewer: independent reviewer (not named)
- day: 2026-12-17
- sha: 11974f0f39
- verdict: land
- check: attachment_teardown_smoke, carried_light_smoke
- source: <storage>/ticket-analysis-1216/oldbugs-17-review.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
