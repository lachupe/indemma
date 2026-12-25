---
id: "FEAT.721"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "Every way to a renamed ticket by its old id, the first number 101, the old draft names and the rename hold"}
topic_plan: "self"
fast_check: "tests/test_ticket_ids.py"
deep_check: "the ticket, landing, board, acceptance and records tests, and a dry run of the 59 renames on a scratch copy"
implementers: ["Orga bake kind", "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"]
landed: "d436b6486d02 2026-12-22"
landed_work: "d436b6486d02"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.721 — Ticket kind BAKE for bake speed and bake quality, and a rename that keeps the old ids working
## Goal and scope

Request: the user, 2026-12-22, in the Bake session: "I'd say, rename all bake performance tickets to BAKE, and tell orga session to add one moreticket category to the board. Everything that is only concerned with bake speed and bake quality, not runtime."
Outcome: the kind `bake` in every ticket tool, one owner of the kinds and the id pattern, one resolver of former ids, and the command `task_index.py rename`.
Excluded: the renaming itself (the Bake session, list <storage>/bake-review-1221/BAKE-TICKETS.md) and the draft names BAKE.1 to BAKE.22 in code.
Depends on: FIX.1412 (the closing rule; the branch starts from it)
Constraints: ADR 0522, ADR 0521 (closing), ADR 0519 (records on ledger, tools write every state).

Fact and owner: no registry fact (process tool); the owner is tools/ticket_ids.py.

## Acceptance

- `new --kind=bake` gives BAKE.101 or higher; the board, the acceptance page and the release notes draft show the kind.
- BAKE.1 to BAKE.22 are read as tickets nowhere.
- A renamed ticket is found by its old id in every command, in a `Fixes:` trailer at the landing and on the board, with its events.
- `rename` publishes one commit or nothing; its dry run writes and reserves nothing and shows each line.
- Quotes, dated lines, decisions and finished tickets keep the old id.
- A BAKE ticket closes on its measured number or its named check, else says what is missing.
- A ticket of a kind added later stops no command and is counted; a damaged record is refused.
- After any failure or interrupt of a rename the records copy is as it was.

## Validation

test_ticket_ids.py, test_task_index.py, test_closing_rule.py, test_fixes_trailer.py, test_status_board.py, test_records.py

## Decisions and evidence

- Trap for older checkouts, tried on a scratch copy with the tools of main 9bb3d5e71c and 59 renamed records: every command that loads tickets stops with "invalid task metadata"; the board's counts stop with KeyError 'bake'; `records.py` still syncs and publishes but rebuilds no views.
- The 59 renames took 58 s there, one commit, 12 other records changed.

## Handoff / resume

Updated: 2026-12-22 CET
Commit: branch feat/bake-kind-1222 (it contains feat/closing-rule-1222)
Next action: an independent review, the landing, then the order for the switch in <storage>/orga-audit-1221/do-bakekind.md.
Blockers / unverified: none known

## State 2026-12-22

Built and pushed at 54f7476999. The landing gate was stopped by the coordinator's freeze of single gates; the tests of the touched files pass. Next: independent review, landing, then the switch order in <storage>/orga-audit-1221/do-bakekind.md.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
