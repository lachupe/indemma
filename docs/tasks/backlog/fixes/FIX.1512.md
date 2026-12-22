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

## From the C++ and testing side, 2026-12-22

By reading, nothing run. (1) On fix/shop-one-selection-1222 @ 874cbeb1df doubt_carried() asks for a listing only while the shop window is visible, and on_inventory_cut() returns when it is not: after a sale from the inventory window with the shop closed nobody reads again, and a refusal while `_carried_moved` would never end. (2) Proposal: the doubt lives in CharItems, set by a deal or an operation that may have gone through, cleared only by a whole listing; one place asks. (3) Ask by QuietRead: the core turns the pages of a long list. A visible `inventory` stops at the pager, and a listing cut there leaves the old rows, so the doubt must stay. (4) Drop, give and wear send item events and the model follows; after a sale they use the same old words until the listing. (5) The play server has no keeper, no `sell`, no `2.helm` and no pager; inventory_actions_smoke is the place for the proof, with the shop open and closed.

## Wider than Sell, alignment under way 2026-12-22

The user: "What is wrong with the inventory? Align with C++ and testing sessions". Alignment first, no yes to build. Findings by reading: the client works out "2.helm" from two copies of the carried list. The inventory window corrects its copy after drop, give, put and wear, but not after a deal or a meal, and adds a new thing last where MUME lists it first (109 of 120 cases in keep/info/logs), so every get, remove and receive leaves wrong numbers until the next listing. The copy of the shop window hears no item event at all. Automatic listings do not go in a fight, so there the wrong number stays. Harmless for a thing with no namesake. Proposal and questions sent to the C++ session and the Tests role; the agreed text comes here.

## Split confirmed by the C++ side, 2026-12-22

Answers to carried-numbers-1222.md, by reading on libraries 3b9f3ba4. The client (CharItems) alone knows that the carried list is out of date and asks after every clear change; FEAT.715 step 5 reads only after an unclear costly command. No new item event for eat, drink or butcher: MMapper.Char.Command already tells them (CharItems.command_observed), doubt on any status but refused. Ask by QuietRead: the core answers the pager and publishes the list once, whole (TestPager quietItemsTest, for equipment; needs 3b9f3ba4 on main). A gain is first in 109 of 120 cases, so it sets the doubt for namesakes as well. Theft, burning out and crumbling have no signal: the poll stays. Play server: things first, `N.word` and the refusal are about 20 lines in stand_in.py, to be built with the fix after FEAT.707 is on main. This replaces point 4 of the note above for get, remove and receive.
