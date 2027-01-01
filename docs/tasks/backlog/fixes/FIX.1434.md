---
id: "FIX.1434"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Two imports in a row keep the first rules in a backup; a failing backup changes nothing"}
topic_plan: "self"
fast_check: "the ticket's new headless test"
deep_check: "tests/client_settings_smoke.gd"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI"]
user_word: {"quote": "1 (Close the 3 already-landed P1s FIX.1964, FIX.1434, FIX.2502)", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.1434 — The import of an assistant's rules overwrites whole files without checking the backup, and a second import destroys the good one
## Goal and scope

client_docs_dialog.gd:221-226 writes its own .bak, does not check that it worked, and overwrites it at the next import.
Outcome: the import uses the one backup path of FIX.1420 (CharConfigCopy.replace_files()).

## Acceptance

- Where a backup cannot be written, the import changes nothing and says so.
- After two imports the rules from before the first one still stand in a backup.

## Validation

A headless test with a failing backup and with two imports in a row.

## Decisions and evidence

Found and confirmed by reading in the review of FIX.1420 (<storage>/topics/ux-review-1221/review-1420.md), 2026-12-22. Older than that branch.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build on fix/settings-rules-1222, after its reworked replace_files()
Blockers / unverified: none

## Reworked 2026-12-22

fix/settings-rules-1222 @ 08ca1b662a: saving is one job on the writer thread (RulesWriter), nothing waits on the main thread but the quit; the last three backups per file stay. Never compiled or run. Next: second look, then tests.

## Note 2026-12-22

Repaired after the second review: held edits are carried over every replaced file, a restored file is a byte copy, Edit asks the engine for the rule as it is now. Branch fix/settings-rules-1222 @ 6030f60d08, two reviews done, tests queued.

## Note 2026-12-22

fix/settings-rules-1222 does not land: Client's merge/client-1222 rebuilds the same saving and covers this ticket (comparison: <storage>/topics/ux-review-1221/rules-overlap.md, by reading). Small remainders went to Client on the board. Close when that branch has landed and the remainders are done.

## Closed by the user, 2027-01-01

> 1 (Close the 3 already-landed P1s FIX.1964, FIX.1434, FIX.2502)

Source: chat 2027-01-01. Recorded by unregistered.
