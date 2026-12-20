---
id: "FIX.1306"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Board and orga"
verification: {"test": "Distinct jobs and correct bake phase, map intake follows current stages"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_status_board tests.test_mapedit_inbox"
deep_check: "Status page and landing gate, no map bake"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
stage: "handed-over"
branch: "fix/board-bake-phase-1220"
worktree: "mume3d"
stage_note: "104 tests passed, including live preview step and map intake"
assignment: {"session": "01a292c6-c934-7aa3-b948-b9415db90fe7", "name": "Board and orga", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/board-bake-phase-1220", "started": "2026-12-20T10:00:03Z"}
---

# FIX.1306 — Show a bake once with its actual phase and keep map intake compatible with ticket stages
## Goal and scope

User, 2026-12-20 in Board and orga: "Why are there two bakings running at the same time, according to the boarD?" "And which state is the bake in?" "Fix the board please".
Report the actual activity of preview and landing jobs. Keep ticket stage compatibility after ADR 0441 so map intake and the board release preflight work. Preserve ADR 0398 deployment and existing job controls.

## Acceptance

- A preview and its launcher appear once with phase information. Keep separate previews separate.
- A landing in preflight, checks without a bake, or a screenshot job referencing preview output must not say Baking. An active release shows its step when reported.
- A new request in the same room follows the existing in-progress ticket, including an older fixing alias. Other rooms stay untouched.

## Validation

tests/test_status_board.py, tests/test_status_page.py, tests/test_mapedit_inbox.py. Check the rendered job row and real job formats.

## Decisions and evidence

The Bree preview produced two job records. The package phase classifier matched the word bake in negative messages. On main the map intake test failed with a missing follows field because pickup stores in-progress now.

## Handoff / resume

Updated 2026-12-20 CET. Tools only.
