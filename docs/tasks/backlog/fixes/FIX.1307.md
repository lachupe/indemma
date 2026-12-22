---
id: "FIX.1307"
kind: "fix"
status: "done"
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
review: {"reviewer": "01a292eb-c562-76a2-b361-5d0643a296a7", "model": "GPT-6", "day": "2026-12-20", "scope": "fb935c854a85268ab6e79fa8d943a720326124bc847a5fcbddd5a6118a7021e8", "topic": {}, "checks": {"ticket-1": ["pass", "CLI FEAT.682 shows P2 landing. Replayed synthetic adrift rows via status_board.lost_lines and observed P1 landing and P1 handed-over. The real adrift selector excludes package stages."], "ticket-2": ["pass", "tools/status.py board shows bree-fit-1220 Baking \u00b7 step 5 land bake while FEAT.682 says landing."], "fast_check": ["pass", "FIX.1307 proof at 524c4e12bc8b records passing test_status_board.py."], "deep_check": ["pass", "Landed 4193dfe228. CLI and freshly rendered Topics via tools/status.py page both show FEAT.682 landing. The older service started at 10:08 UTC still serves baking in Topics. Reported that deployment gap separately to the parent for refresh outside this CLI-only ticket."], "test": ["pass", "tests/test_status_board.py:188 exercises landing and handed-over together, preserves adrift exclusion, and the preview row test asserts Baking for step 8c."], "regression": ["pass", "Only session_lines and lost_lines output at tools/status_board.py:762,1184 changed. Both use stage_label without mutating stages, job classification or ADR 0441 workflow."]}}
closed: "2026-12-20"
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

## Independent review 2026-12-20 · 524c4e12bc8b 2026-12-20 · GPT-6 · 01a292eb-c562-76a2-b361-5d0643a296a7

- ticket-1 pass · CLI FEAT.682 shows P2 landing. Replayed synthetic adrift rows via status_board.lost_lines and observed P1 landing and P1 handed-over. The real adrift selector excludes package stages.
- ticket-2 pass · tools/status.py board shows bree-fit-1220 Baking · step 5 land bake while FEAT.682 says landing.
- fast_check pass · FIX.1307 proof at 524c4e12bc8b records passing test_status_board.py.
- deep_check pass · Landed 4193dfe228. CLI and freshly rendered Topics via tools/status.py page both show FEAT.682 landing. The older service started at 10:08 UTC still serves baking in Topics. Reported that deployment gap separately to the parent for refresh outside this CLI-only ticket.
- test pass · tests/test_status_board.py:188 exercises landing and handed-over together, preserves adrift exclusion, and the preview row test asserts Baking for step 8c.
- regression pass · Only session_lines and lost_lines output at tools/status_board.py:762,1184 changed. Both use stage_label without mutating stages, job classification or ADR 0441 workflow.
