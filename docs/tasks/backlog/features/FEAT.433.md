---
id: "FEAT.433"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "aed458f61 2026-12-01"
closed: "2026-12-18"
---

# FEAT.433 — Shared window states: pending, error, empty and selected, with a receipt beside the action
## Goal and scope

The user, 2026-11-30 (via the coordinator, the laptop channel): a Codex review of the UI dialogs, to be turned into tickets, one per root cause, with an order. The review: `docs/reviews/mume3d-dialogs-ux-review.pdf` (8 pages, main aa61ddb92). Order of the set: FIX.739 and FEAT.431 together (tried first on the shop, Log off and Settings, as the review proposes), then FEAT.432, FEAT.433, FEAT.434, FEAT.435, FEAT.436, FEAT.437, FEAT.438.

Windows that send something to MUME show its progress, refusal or result in different ways, often far from the action
(review pages 4, 5: give, quantity, loot, shop, inn). One shared set of states for a window's list and action: pending
(the selection stays visible, the action disabled while it waits), error (beside the row or field), empty (a short
line, no empty frame), selected; and a short receipt beside the action that caused it, naming a partial result or a
refusal (MUME's words). A quote stays distinct from a completed action (the inn's offer is not its rent).

Standing references: docs/current/ui-style.md, docs/current/hud-and-input.md, ADR 0016, ADR 0165. Colours from HudStyle, never literals; no new play-mode tooltips; the room panel is never covered (the large map excepted).

## Acceptance

- The states and the receipt are one helper used by inventory give, loot Grab all, the shop and the inn first.
- Bulk actions are disabled while pending; partial results are named beside the affected items.

## Validation

The windows' smokes drive pending, refusal and partial results through the offline link; quick_gate.

## Plan (2026-12-01, the UI worker)

1. One helper, `ActionReceipt` (src/runtime/hud/action_receipt.gd): a small line that stands beside the action it
   reports on, with the states idle, pending ("Giving…", the guarded buttons disabled, given up after a while),
   done, quote (an offer, never "done"), partial and refused (MUME's words), each in a palette token; plus the empty
   line (`ActionReceipt.show_empty()`: a short line, the list's frame hidden). Selection: windows keep theirs while
   pending (nothing clears `chosen` or the clicked row).
2. Loot: the receipt in the foot left of Grab all; Grab all and the rows wait while pending; the quiet look's reply
   settles it: rows still listed are marked "left", the receipt says "Took N of M; K left".
3. Give: the receipt in give mode's strip; with the bridge's confirmations the clicks and Give wait, and the outcome
   is "Gave X to Bob", "Gave 1 of 2 …" plus MUME's line, or MUME's refusal; without them "Sent: give …".
4. Shop and inn (TradeWindow): the footer's status line becomes a receipt; the shop puts one beside Buy and one
   beside Sell ticked, the inn one in its action foot; each request's states go to its action's receipt; every
   asking button waits while one is pending; Offer and Value are quotes; the keeper's refusal is the receipt's words.
5. Smokes: action_receipt_smoke (the helper's rules) and the loot, inventory actions and trade windows smokes drive
   pending, refusal and partial through the offline link.

## Decisions and evidence

Review pages 4, 5, 8 ("Apply the same pending, error, empty and selected states across each flow").

## Handoff / resume

Updated: 2026-12-01 CET
Commit: feat/window-states-433 (see git log)
Implemented: ActionReceipt (src/runtime/hud/action_receipt.gd) and its use in the loot dialog (Grab all and row
takes, settled by the listing after GroundLoot's quiet look), give mode (inventory.gd began_giving()/gift_settled(),
Operations.steps_done), the shop (receipts beside Buy and Sell ticked, Buy/Sell partial from the keeper's deal) and
the inn (receipt in the action foot; Offer a quote); TradeWindow's status line is a receipt and every asking button
waits while one is pending. docs/current/ui-style.md "Action states and the receipt".
Validation: action_receipt_smoke, loot_dialog_smoke, trade_windows_smoke, inventory_actions_smoke pass; quick_gate.
Next action: land; then FEAT.434. The guild, skills and trophies windows still report on the status line only.
Blockers / unverified: no live MUME run (the receipts' words against real refusals); no picture taken.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/window-states-433
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Loot, give, shop and inn: a receipt beside the button shows what happened; the buttons wait while one is pending.

Still open: the guild, skills and trophies windows report on the status line only (FEAT.434).

## Answer 2026-12-08

The question: Colours: done is `good`, a quote `accent`, partial `partial`, refused `warning`, pending `text_dim`. Keep, or done in plain `text` so that only trouble is coloured?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> I have no idea

## Answer 2026-12-08

The question: A pending action is given up after 20 s ("No answer seen from MUME; nothing was resent."). Longer or shorter?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> 20 is too much for actions in mume, i think

## Answer 2026-12-08

The question: The inventory's own status line still repeats MUME's line for a gift (other inventory actions use it); the gift's receipt stands in give mode's strip. Move every inventory action onto receipts (FEAT.434 onwards), or keep the line?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> Which receipts are you taslkin about?
> inventory receipts are long gone, nevermind them

## Answer 2026-12-08

The question: Loot without MUME's words: a take MUME refused says "Nothing was taken; MUME's answer is in the log." (the bare `get` gives no confirmed reply). Enough, or wait for MMapper to confirm `get` as it does item commands?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> I do not understand. get returns Ok. or some failure messages. 
> Not sure what you mean.

## Answer 2026-12-17

The question: Landed and never pictured: is it right when you try it in the game? (The user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab.")

The user's words (tools/accept.py, 2026-12-17-2313.json):

> done, close
