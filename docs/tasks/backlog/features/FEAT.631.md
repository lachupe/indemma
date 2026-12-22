---
id: "FEAT.631"
kind: "feature"
status: "done"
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
review: {"reviewer": "01a27c44-7c4f-7d33-bce9-6315c878f92b", "model": "GPT-6", "day": "2026-12-16", "scope": "fc0b7c7fc3ccaddf9911bf918533b7f10fe467a27ee2706ad0c1e0538bd2b735", "topic": {}, "checks": {"ticket-1": ["pass", "Persistent indemma-disk.timer fired at midnight with 123.2 GiB free and next check 04:00. Board note 10f60fa7b917 recorded 525.703 MiB removed."], "ticket-2": ["pass", "test_status_disk passed active, recent, contested lock, link and replaced-file cases. Low alert at 60 GiB precedes critical at 25."], "ticket-3": ["pass", "Systemd service runs status_disk.py directly. Midnight service exited successfully without a model call."], "fast_check": ["pass", "All five test_status_disk cases passed including publication retry."], "deep_check": ["pass", "Verified systemctl timer and successful service journal, Arch disk maintenance notes and protected file fixtures."], "test": ["pass", "Midnight run found no expired caches. Disposable-cache test retained unrelated files."], "regression": ["pass", "Reviewed 61ca11ee60 and four-hour revision 4c5bbb2e72. Lock exclusion, identity recheck and no link traversal guard active or replaced outputs."]}}
closed: "2026-12-16"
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

## Independent review 2026-12-16 · 61ca11ee60db 2026-12-15 · GPT-6 · 01a27c44-7c4f-7d33-bce9-6315c878f92b

- ticket-1 pass · Persistent indemma-disk.timer fired at midnight with 123.2 GiB free and next check 04:00. Board note 10f60fa7b917 recorded 525.703 MiB removed.
- ticket-2 pass · test_status_disk passed active, recent, contested lock, link and replaced-file cases. Low alert at 60 GiB precedes critical at 25.
- ticket-3 pass · Systemd service runs status_disk.py directly. Midnight service exited successfully without a model call.
- fast_check pass · All five test_status_disk cases passed including publication retry.
- deep_check pass · Verified systemctl timer and successful service journal, Arch disk maintenance notes and protected file fixtures.
- test pass · Midnight run found no expired caches. Disposable-cache test retained unrelated files.
- regression pass · Reviewed 61ca11ee60 and four-hour revision 4c5bbb2e72. Lock exclusion, identity recheck and no link traversal guard active or replaced outputs.
