---
id: "FIX.846"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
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

Updated: 2026-12-03 (Cities)
Commit: none
Implemented: nothing yet
Validation: none
Next action: disconnect the settle handler when its prop or the figure leaves the tree (tree_exiting), not only once settled.
Blockers / unverified: none.
