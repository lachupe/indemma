---
id: "FIX.1077"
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
Commit: branch fix/inventory-sync, with FIX.1076 (SHA in the hand-over)
Implemented: what is sent: `give <item> <RoomChars.exact_for word>`, one per copy. What comes back: MMapper.Char.Item
`give` ("You give X to Y.") and the outcome `observed`; a mob handing it back is a Char.Item `receive` ("The X gives you
Y."). Before, the list did not change until the listing reads, and the receive only queued an `inventory` read and its
line was never shown, so a gift looked like nothing happened. Same path as FIX.1076: the item leaves the list at once
(pending), a refusal puts it back, a hand-back is applied at once and its line is said in the window's status line and
on the give receipt ("Gave a torch to the cityguard. The cityguard gives you a torch.").
Validation: inventory_actions_smoke check_sync (give and hand-back) and check_give (give receipts).
Next action: land with FIX.1076.
Blockers / unverified: MUME's own wording when a mob refuses or hands back is not in any saved log; MMapper's receive
pattern `^([A-Z*][^'"]*?) gives you (.+)\.$` (indemma-libs mumetext ItemLines.cpp) rejects a giver whose name holds an
apostrophe ("The keeper of Elrond's stable gives you the ticket."), so such a hand-back still waits for the inventory
read; a MMapper ticket if it matters.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (d290aa14d9 2026-12-11 Inventory: show a move at once, settle it on MUME's reply, put it back); not re-verified by picture.
