---
id: "FEAT.593"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "7bd1f2e8da1c 2026-12-13"
asked_user: "2026-12-16 7bd1f2e8da1c cf8504fa2c070763 the user decided 2026-12-16: \"Yes, do as you said, close and put stuff on acceptance tab.\" (features and the board fixes to the acceptance page)"
stage: "user"
---

# FEAT.593 — Lines like 'X gives you Y' appear in the inventory window
## Goal and scope

The user, 2026-12-11 (live play the night before, as reported):

> Also, last night I reported a bunch of live gameplay issues, mainly with inventory and possibly other game content matching.
> Inventory is very slow to react.
>
> What you wear and actual inventory shows up like 5 seconds later.
> You drag torch from inventory into hand, it never shows up. does not confirm either. Closing opening the dialog helps.
>
> You drag it back, it appears 5 seconds later.
>
> It seems something is off in the synchronizaiton and handling of the dialog.
> Possibly requests like inventory and equipment and not sent.
> Equipment is not shown as moved optimistically and waits for the next refresh, which not always happen.
>
> Giving equipment to mobs also just does not work. May be they give it back right away?
> May be the lines like "X gives you Y" should appear in the inventory dialog below.

The item lines of the session ("X gives you Y", "You give Y to X", get/drop/wear/remove answers) shown in a strip at
the foot of the inventory window, so the player sees what happened to their things without the log.

Fact and owner: to be named by the worker (`tools/facts.py who src/runtime/hud/inventory.gd`).

## Acceptance

- The strip shows the last few item lines for this character; it follows the shared window states (FEAT.433).

## Validation

inventory_actions_smoke and a new fed-session smoke; quick_gate.

## Decisions and evidence

Filed 2026-12-11 from the user's words above; last night's report never became a ticket. Related: FIX.921 (closed as
FIX.818), FEAT.433 (pending states with a receipt).

## Handoff / resume

Updated: 2026-12-11 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: find the cause
Blockers / unverified: none
