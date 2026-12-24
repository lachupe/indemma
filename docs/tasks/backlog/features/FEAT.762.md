---
id: "FEAT.762"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.762 — Layout editor: find a room by ID or name, served on the board's port
## Goal and scope

Request: "Let layout editor search by room ID and room name" and "Also, would it be possible to keep it on the same port
as main board?" (the user, 2026-12-24).
Outcome: the editor has Find room (map ID, server ID, room key or part of a name) that opens the place drawing the room
and selects it. The status board serves the editor under `/layout-editor/`; the editor's own server and port are gone.
Depends on: none.
Constraints: FEAT.562 (the editor), FEAT.583 (the board).

Fact and owner: new: `layout_editor.find`, `tools/layout_editor/export.py:find_rooms`.

## Acceptance

- Typing a room ID or name and pressing Enter shows the matches; one match, or a click on one, centres and selects it.
- The editor opens at the board's address and port; drafts save, check and export there.
- A write to the editor from another origin is refused.

## Validation

tests/test_layout_editor_server.py, tests/test_layout_editor_page.py, tests/test_layout_editor_export.py,
tests/test_layout_editor_moves.py, tests/test_status_page.py, tests/test_fact_owners.py; then one look in a browser.

## Decisions and evidence

The editor runs inside the board's process rather than behind a proxy, so there is one server (Claude's choice).

## Handoff / resume

Updated: 2026-12-24
Commit: branch feat/layout-editor-search
Implemented: find, board mount.
Validation: none yet; arch is frozen for bake nb1233. Ruff clean.
Next action: run the tests after the bake, then review and hand over.
Blockers / unverified: tests and a browser look.
