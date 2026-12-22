---
id: "FIX.201"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.201"
owner: "unassigned"
closed: "2026-10-15"
---

# FIX.201 — mapedit_request_smoke red on main: the fixture app has no window for GeometryEditor._exit_tree()
## Goal and scope

`mapedit_request_smoke` (fast tier) is red on main (`/home/aza/mume/storage/long-6525a62f2/base-fast/mapedit_request_smoke.log`): "SCRIPT ERROR: Invalid access
to property or key 'window' on a base object of type 'Node (RequestApp)'" at `RequestEditor._exit_tree
(src/runtime/editor/geometry_editor.gd:828)`. Owned path: `tests/mapedit_request_smoke.gd`.

## Acceptance

- The editor's teardown runs in the fixture without a SCRIPT ERROR; every request check as before.

## Validation

`./run.sh --headless --script tests/mapedit_request_smoke.gd`: 22 checks, exit 0. The three "Could not create
directory ... not-a-directory" ERROR lines are the test's own failure paths and were there before.

## Decisions and evidence

Bisect --first-parent from 1968514e8 (the test's first commit) .. 414237e1e: first bad 89eeaaf49, a merge of main
into `claude/feat-26-room-details`; inside its second parent: 7d42425ec, a merge of main into
`opencode/fix-131`; inside that one's second parent, **d1d25aad4** "Improve editor room position feedback and
coalesce layout work" (its parent b00f97edf green, it red, both run). d1d25aad4 added to
`GeometryEditor._exit_tree()`: `if app != null and is_instance_valid(app.window): app.window.layout_pending =
false`. The game's app always has `window`; the test's fake `RequestApp` did not.

Verdict: **stale test fixture**. The fake app carries `var window: MapWindow = null` with a comment citing
d1d25aad4; geometry_editor.gd is not touched (not this package's file). No check changed.

## Handoff / resume

Updated: 2026-10-15 (CEST)
Commit: on branch mume-da/fast-reds2 (the commit named "FIX.201")
Implemented: test only; no game code changed.
Validation: `GODOT_SLOT_STAGGER=0 nice -n 19 ./run.sh --headless --script tests/mapedit_request_smoke.gd`: 22 checks, exit 0; the branch's quick gate.
Next action: none
Blockers / unverified: none; nothing drawn or shown changes.
Proposed TODO / changelog text: "mapedit_request_smoke green again (FIX.201): its fake app has the `window` field
GeometryEditor._exit_tree() reads since d1d25aad4."
