---
id: "FEAT.631"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Scheduled checks report space and delete only expired idle outputs"}
topic_plan: "self"
fast_check: "Run isolated maintenance tests"
deep_check: "Verify timer, live board report, lock exclusion and retained data on Arch"
implementers: ["01a275e7-9015-79e0-9f03-dfbd5a1bfd9f"]
landed: "61ca11ee60db 2026-12-15"
proven: "ba80a9fc6ee6 2026-12-15 test_status_disk.py"
proof_landing: "61ca11ee60db 2026-12-15"
stage: "live"
branch: "feat/coordinator-disk-dec15"
stage_note: "Fresh reviewer \u00b7 verify all criteria and regressions \u00b7 tools/ticket_review.py prepare FEAT.631"
---

# FEAT.631 — Coordinator checks disk space, cleans idle disposable files and reports on the board

## Goal and scope

User, 2026-12-15. “Have the coordinator regularly check disk space, clean up what is safe and report on the status board.”

Coordinator maintenance on Arch owns local scratch housekeeping. No new game facts or worker authority.

## Acceptance

- Scheduled checks survive chat closure. Show space remaining, cleanup and deferrals on the board.
- Keep production data, evidence, recordings and active jobs intact. Skip contested locks. Alert before worker admission stops.
- Routine checks require no agent tokens.

## Validation

tests/test_status_disk.py

## Decisions and evidence

Only expired, disposable graphics caches in known trial areas qualify. Record manual recovery decisions separately.

Arch timer enabled on 2026-12-15. First run removed nine expired graphics cache files (526 MiB).
Board report 10f60fa7b917 visible in Messages. Immediate repeat posted no duplicate.

User, 2026-12-15. “every 4 hours” for the maintenance timer. Daily summaries and alert thresholds stay unchanged.
