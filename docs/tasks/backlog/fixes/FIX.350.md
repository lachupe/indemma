---
id: "FIX.350"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-03"
---

# FIX.350 — Shop window: after a sale the sold item stays in Yours and the purse stays 0c (stale)
## Goal and scope

Live test 2026-11-02, the Armourer at The King's Armoury (#3887): Yours listed "a small wooden shield"; Offer gave 5 silver 3
copper; Sell was pressed. MUME confirmed ("Here is five silver and three copper for that", "You sell a small wooden shield")
and the inventory no longer held it, but the window kept the shield in Yours (still with Offer and Sell) and the purse read
"0c (stale)" 8 s later and after a score. Selling the row again would send a command for an item the character no longer has.

## Acceptance

- After a confirmed sale the item leaves Yours (or its count drops) without a manual re-list.
- The purse follows the money MUME reports (the keeper's payment line, the score line) and drops "(stale)" once it is known.
- The same after a buy: the purse falls by the price (the apple's 7c at The Grocery left it at "0c (stale)").

## Validation

A rule test over the trade state: a sale line and a buy line change the window's lists and purse; a live check with a cheap item.

## Handoff / resume

Updated: 2026-11-02 (verify-tickets session)
Commit: none
Implemented: nothing
Validation: seen live only (tools/live_play_driver.gd, the user's character Idwar at The King's Armoury #3887, Fornost;
pictures storage/play-test/out/shots/16-armoury-yours.png, 17-offer.png, 18-sold.png, 19-after-wait.png on the desktop)
Next action: a worker finds where the window re-lists after Sell
Blockers / unverified: whether the window refreshes after an explicit "list" or a reopen

Verified live 2026-11-02 23:00 (Idwar, fix/play-test-bugs-1102-2 at 6fa443439 and later): after buying an apple at The Grocery the purse reads "Purse 5s 7c"
(5s 14c minus 7c) with no "(stale)", the carried list is read again. The cause of the stuck "(stale)" was that `info` states no gold where
there is none, so the gold's old statement held the purse in doubt; the purse is now out of doubt when a statement of the silver or copper
comes after the deal, and the purse is read quietly a second after a deal (MMapper's quiet reads wait while a trade operation runs).
Closed on the user's word; the code is on fix/play-test-bugs-1102-2 (not landed).

