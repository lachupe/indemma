---
id: "FIX.1077"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1077 — Giving an item to a mob does nothing visible (maybe the mob gives it straight back)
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

Giving an item to a mob from the window or the figure menu: find what is sent, what MUME answers and what the window
does with it (a refusal, the mob handing it back, or an answer the client drops).

Fact and owner: to be named by the worker (`tools/facts.py who src/runtime/hud/inventory.gd`).

## Acceptance

- Giving shows the item leaving the list; a refusal or a hand-back is shown and the list is right afterwards.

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
