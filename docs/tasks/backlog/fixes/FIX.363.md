---
id: "FIX.363"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: b936ac1f6 (2026-11-11) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.363 — Shop window: print the keeper's words as he said them in the status line; do not parse them into the row
## Goal and scope

The user, 2026-11-03, on the live check of FIX.351 (the Armourer at The King's Armoury, Offer on a soft leather jerkin): after Offer the row field still shows "Well ... I wouldn't give more t..." (cut off), the price offer parsed into the row. "Stop trying to parse everything the mob says and just print it in the dialog down below."

Design: the keeper's reply to Offer (and to any other keeper question: value, mend, resize) is shown whole and verbatim in the dialog's status line at the bottom, and nowhere else in the row. The row keeps only what the list gave it (name, count, condition, price columns from `list`). No wording-based parsing of the keeper's lines into row fields; the only matching is which request the reply answers (FIX.351's request-to-reply match), not what the words say.

Option the user allows (2026-11-03, "maybe only parse the money out of the text if possible, but we failed so far"): the one thing read out of the keeper's line is the amount of money, shown as the coin widget (FEAT.185) in the row's price cells; if the amount cannot be read, the row stays empty and nothing else is guessed. The reading is MMapper's (it already has parseMoney for the list; `shop.offer` would carry `priceCopper` beside the verbatim `text`), the client only draws what it is given. The words themselves are never parsed.

## Acceptance

- After Offer the status line reads the keeper's words in full ("Well ... I wouldn't give more than one silver and thirty-six copper for that."); the row has no truncated reply text.
- A mending quote after an Offer does not replace the offer in the status line (FIX.351) and appears only for a Mend.
- If the money can be read, the row shows it as coins; if not, nothing is shown in the row (never a cut-off sentence).
- Less code: the parsing of keeper wording into row fields is removed (principle 1: one path).

## Validation

A rule test with the two keeper lines in either order after an Offer; a live Offer at an armourer with a damaged item (the jerkin check of 2026-11-03 saw the whole line in the status line and the cut-off one in the row).

## Handoff / resume

Updated: 2026-11-11 (ThinkPad shop-window session, package FIX.351 + FIX.363 + FIX.456 + FEAT.188)
Commit: branch fix/shop-window-package (Indemma)
MMapper: https://github.com/lachupe/MMapper.git feat/shop-value-mend-resize 041b8120
Implemented: the keeper's answer to Offer (and to Mend and Resize) stands whole in the status line at 12 px (MMapper's `said`, or MUME's lines where no tell came); the row shows only the money MMapper read, as coins (MoneyView), or nothing. The client parses no keeper wording (a smoke forbids the old readers).
Validation: MMapper ctest 38/38 on arch (TestTradeLines keeperReplyTest, TestCommandRunner shopValueMendResizeTest); shop_window, trade_windows, inventory_actions, keeper_card, quiet_looks, place_trade, explorer_root smokes pass on arch; live 2026-11-11 with Idwar at The King's Armoury #3887 (sandbox MMapper of the branch, shots arch storage-notes/shop-package-2026-11-11/40-44): "An armourer: 'Well ... I wouldn't give more than one silver and thirty-six copper for that.'" whole in the 12 px status line; the row showed only 1s 36c as coins
Next action: land with the package
Blockers / unverified: none
