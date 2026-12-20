---
id: "FIX.1307"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "Ticket metadata uses landing in session backlogs and adrift rows while the live job remains independent"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_status_board"
deep_check: "Compare status.py board with live Topics and run landing gate"
implementers: ["01a292c6-c934-7aa3-b948-b9415db90fe7", "Board and orga"]
landed: "524c4e12bc8b 2026-12-20"
proven: "524c4e12bc8b 2026-12-20 test_status_board.py"
proof_landing: "524c4e12bc8b 2026-12-20"
stage: "live"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FIX.1307"
---

# FIX.1307 — Use the landing label in the board CLI session backlogs and adrift tickets
## Goal and scope

User, Board and orga, 2026-12-20, “Fix the board please”. After FIX.1306 the CLI still printed the internal stage for the failed package in the session backlog. Keep ADR 0441 stages unchanged. Use tools/status_board.py stage_label throughout CLI output. The status.event owner stays tools/status_store.py append.

## Acceptance

- CLI session backlogs and adrift ticket rows label the internal baking stage as landing. Keep other stage labels unchanged.
- Actual live job activity still reports Baking when a step confirms it.

## Validation

Run tests/test_status_board.py and compare tools/status.py board against the web view. Run the landing gate.

## Handoff / resume

Use this ticket for CLI display only. No data migration or new bake needed.
