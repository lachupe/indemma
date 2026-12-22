---
id: "FIX.1512"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1512 — Inventory window: Sell and Offer use the places of before a deal until the list is read again
## Goal and scope

Request: none from the user yet. Found by the independent review of FIX.1511, 2026-12-22, by reading; not seen in play.

The fault: after a sale MUME counts the carried things anew ("2.helm" becomes "helm"). The inventory window keeps its rows, with the old
words, until it has read the list again. A second Sell on the same row in that time names the next thing of that name and sells it without
a question. Older than FIX.1511, which mends the same fault in the shop window.

Outcome: between a deal and the next listing the inventory window sells, offers and mends nothing by an old word, and says why.
Depends on: FIX.1511 (TradeWindows knows from a deal until the next listing that the carried list is out of date).
Smallest fix, the reviewer's: TradeWindows.sell_carried() refuses while `_carried_moved`, with a reason; the same for Offer, Mend and Resize.

## Acceptance

- Two helms carried: sell the first from the inventory window, press Sell on its row again before a new listing: nothing is sent and the
  window says why. After the listing it works again.
- Drop, give and wear are looked at too: do they use the same old words after a sale?

## Validation

`tests/inventory_actions_smoke.gd`, a case with the Deal and no new listing.

## Decisions and evidence

- Side-session notes, review-shop-1222.md, finding 7. Code: src/runtime/hud/inventory.gd carried_target(), copies(); trade_windows.gd sell_carried().

## Handoff / resume

Updated: 2026-12-22 (CET)
Commit: none
Implemented: nothing
Next action: build after FIX.1511 is on main
