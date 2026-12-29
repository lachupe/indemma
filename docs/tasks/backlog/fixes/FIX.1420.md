---
id: "FIX.1420"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Reset bindings asks first; after confirming, the earlier rules of Core and the character stand in their backups; a failing backup clears nothing"}
topic_plan: "self"
fast_check: "the ticket's new headless test"
deep_check: "tests/client_settings_smoke.gd"
implementers: ["96ff51b8-285d-54ed-8f78-e3f52b4c9a1c", "Game UX/UI"]
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.1420 — Copy / Reset rules: Reset bindings asks first and keeps a backup of every file it clears
## Goal and scope

Request: the user, 2026-12-22: "Review all older dialogs, look for bad design, UI style not compatible with, for example Settings." Found by that review, by reading.

`CommandRunner.reset_bindings()` clears the player's own bindings in Core, shared by all characters, and in the character's file, and saves
both at one press. It asks nothing and writes no backup, while the window's intro says that the previous file is saved as .bak (FEAT.597
asked for a backup always). Copy, Reset and Wipe also act on one press.

Outcome: each destructive action in this window is confirmed inside the window (guide 8.6) with a line that names what goes and for whom, and
no file is cleared without its backup, Core included. Reset bindings uses the same backup path as Copy, Reset and Wipe.
Out of scope: the window's redesign.

## Acceptance

- After Reset bindings, Core's and the character's earlier rules stand in their backups, and the window names them.
- One press never clears anything; the question says that Core's keys belong to all characters.
- Where a backup cannot be written, nothing is cleared and the window says so.

## Validation

A headless test with rules in Core and in a character: press, confirm, read the backups; and a backup that fails.

## Decisions and evidence

`<storage>/topics/ux-review-1221/dialogs-review.md`, section 4; checked again in the code at f8f05de054 by the UX session.

## Handoff / resume

Updated: 2026-12-22 Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build
Blockers / unverified: none

## Built 2026-12-22

fix/settings-rules-1222 @ 2f8b07d4ad (FIX.1420 at 0a10d3ca01, FIX.1421 at 2f8b07d4ad), base main bce1b9c746, never compiled or run. Next: fresh review, then tests.

## Review 2026-12-22

Fix first (<storage>/topics/ux-review-1221/review-1420.md): the save waited on the main thread; it becomes one job on the writer thread. The rollback's result is checked. Decided by the UX session, reversible: the last three backups per file are kept (.bak, .bak2, .bak3). Same branch also takes FIX.1434 (assistant's import) and FIX.1435 (Line fate loses label, {$1} and off state).

## Reworked 2026-12-22

fix/settings-rules-1222 @ 08ca1b662a: saving is one job on the writer thread (RulesWriter), nothing waits on the main thread but the quit; the last three backups per file stay. Never compiled or run. Next: second look, then tests.

## Second look 2026-12-22

One fault left: a rule changed while a save runs can be lost when the rules are read again meanwhile (review-1420b.md, finding 2). In repair.

## Note 2026-12-22

Repaired after the second review: held edits are carried over every replaced file, a restored file is a byte copy, Edit asks the engine for the rule as it is now. Branch fix/settings-rules-1222 @ 6030f60d08, two reviews done, tests queued.

## Note 2026-12-22

fix/settings-rules-1222 does not land: Client's merge/client-1222 rebuilds the same saving and covers this ticket (comparison: <storage>/topics/ux-review-1221/rules-overlap.md, by reading). Small remainders went to Client on the board. Close when that branch has landed and the remainders are done.

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
