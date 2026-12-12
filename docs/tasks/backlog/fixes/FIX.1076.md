---
id: "FIX.1076"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "d290aa14d95e 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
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
Commit: branch fix/inventory-sync (SHA in the hand-over)
Implemented: cause: with the bridge's confirmations (itemCommands >= 2, every current MMapper) `Inventory.on_item_event`
skipped `InventoryModel.apply_event` and only scheduled listing reads, so a move showed only when `equipment` and
`inventory` came back (1.2 s delay plus two serial round trips, each waiting for its prompt: the 5 s), and never while
the read chain was latched off by a read that was not `observed` (an overlapping command, a fight) until the window was
reopened; a drag made during the window's own read was queued and showed nothing. Now `InventoryModel` owns the shown
move (facts row `inventory.shown_items`): `predict()` shows it at once marked pending (drawn fainter, card "Waiting for
MUME's answer"), `confirm()` takes MUME's reply (a pending move stays, anything else is applied as MUME's own move, typed
commands included), `settle()` on `observed`, `revert()` on a refusal, unknown, ambiguous or cancel (keeping what MUME
did answer); a listing is still the truth and drops predictions. A move queued behind a read shows pending too.
Validation: inventory_actions_smoke check_sync (hold, wield refused, remove, close before the answer, a move queued
behind a read, a gift handed back, an overlapped read and a cancelled read asked again without a reopen, on a fed
session): against main's inventory.gd and inventory_model.gd (origin/main fa9ecbf310) 21 of its 127 checks fail, all
of them check_sync's; with the branch all pass. inventory_smoke, inventory_model_smoke, inventory_operations_smoke
green; quick_gate in the hand-over.
Second round (the coordinator, same day): a read of the window's own that comes back other than `observed` (an
overlapping command, a fight's cancel, a timeout) no longer stops the background reads until a reopen
(`_automatic_refresh_failed`, kept now only for a delayed action such as butchering). It goes back to the head of the
recovery queue, the one owner of what the window still has to read (`Inventory.read_again()`), and goes again at the
next quiet moment: no command of another in flight, no fight, ASK_GAP_MS after the failure.
Next action: land; the user's live look at a drag to the Hand.
Blockers / unverified: no log of the user's play (the test machine's logs are frame budgets only), so the cause is from
the code; not tried live. 

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (d290aa14d9 2026-12-11 Inventory: show a move at once, settle it on MUME's reply, put it back); not re-verified by picture.
