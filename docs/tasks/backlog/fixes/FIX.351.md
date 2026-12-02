---
id: "FIX.351"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "fixing"
stage_note: "verification 2026-12-01: failed, see the record"
---

# FIX.351 — Shop window: Offer's answer is shown as the Mending line; the price offer is only in the Log
## Goal and scope

Live test 2026-11-02, the Armourer at The King's Armoury: pressing Offer on the shield, MUME sent two lines: the price ("Well
... I wouldn't give more than five silver and three copper for that.") and a mending quote ("Mending will cost you six copper").
The window showed the Mending line on the row and in its status line; the price offer was only in the Log (pictures
storage/play-test/out/shots/17-offer.png).

## Acceptance

- Offer shows the keeper's price offer on the row and in the status line; a mending quote is shown only on a Mend action.
- Replies are matched to the request that asked for them (offer, mend, list), not taken as the newest keeper line.

## Validation

A rule test with the two lines in either order after an Offer; a live check with a shield at an armourer.

## Handoff / resume

Updated: 2026-11-11 (ThinkPad shop-window session, package FIX.351 + FIX.363 + FIX.456 + FEAT.188)
Commit: branch fix/shop-window-package (Indemma)
MMapper: https://github.com/lachupe/MMapper.git feat/shop-value-mend-resize 041b8120
Implemented: MMapper runs shop.value (`value <item>`) as an operation and publishes one Shop.Deal of kind value with the request's id and item; the price tell and the mending quote are told apart in MMapper (readKeeperReply: price in said/amountCopper, quote in mendCopper/mendSaid), in either order and over wrapped lines. The client's quiet-read Offer, its wording reader (offer_answer, keeper_words) and the newest-request guessing (pending_args, offering, offer_lines) are deleted, and MMapper no longer lets `value` through as a quiet read (TestTradeLines forbids it): one path. Only the first teller's tells count, so another player's tell is not the price.
Validation: MMapper ctest 38/38 on arch (TestTradeLines keeperReplyTest, TestCommandRunner shopValueMendResizeTest); shop_window, trade_windows, inventory_actions, keeper_card, quiet_looks, place_trade, explorer_root smokes pass on arch; live: see the hand-over note; live 2026-11-11 with Idwar at The King's Armoury #3887 (sandbox MMapper of the branch, shots arch storage-notes/shop-package-2026-11-11/40-44): Offer on a soft leather jerkin: the status line held the price tell, the mending quote (sent in the same reply) was not shown; the reply was matched to its request
Next action: land with the package
Blockers / unverified: none

Capture rooms: 3887

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: a shop window UI ticket; the shots only show the cobbled room 3887 from above, and the shop window's Offer answer cannot be seen in them.

Look at: A live or UI test at The King's Armoury (3887): Offer on an item shows the price line, not the Mending line, in the row and status line.

Pictures:
