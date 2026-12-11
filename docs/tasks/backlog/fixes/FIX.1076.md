---
id: "FIX.1076"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1076 — Inventory and equipment lag about 5 s and miss moves: a torch dragged to the hand never shows until the window reopens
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

Owned paths: src/runtime/hud/inventory.gd, inventory_window.gd, equipment_doll.gd; the inventory/equipment packages
from MMapper (itemCommands 7) and the asks the window sends. The window shows what is worn and carried about 5 s late;
a drag from the carried list to a hand slot sends the command but the doll never shows the item and no confirmation
comes until the window is closed and opened; a drag back shows only after about 5 s. Find where the state is lost
(a request not sent, a confirmation not applied, a refresh not asked) and fix it at that one place.

Fact and owner: to be named by the worker (`tools/facts.py who src/runtime/hud/inventory.gd`).

## Acceptance

- A move dragged in the window shows at once as pending on its target slot and settles on MUME's confirmation, or
  goes back with the refusal; nothing waits for an unrelated refresh.
- After every item command the window holds what MUME reports, with no reopen.
- A smoke drives wield/hold/remove from the window on a fed session and checks the doll and list after each step.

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
