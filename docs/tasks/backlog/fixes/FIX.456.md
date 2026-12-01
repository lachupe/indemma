---
id: "FIX.456"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: b936ac1f6 (2026-11-11) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FIX.456 — Shop window tidy: tabs, columns, fields, footer
## Goal and scope

Shop window tidy (`12-shop-*.png`, `13-inn.png`): weak tabs (three grey buttons), two unlabeled fields, Show/Buy/spin box on tabs where they do nothing, rows the purse cannot pay greyed whole (most of the list), ragged count and coin columns, a 10 px footer, Mend offered for an apple or a cup, an inn card twice as tall as needed.
One package with FIX.351, FIX.363 and FEAT.188 (same shop window): land together; those records are not edited here.
Files: shop_window.gd, trade_window.gd, inn_dialog.gd.

## Acceptance

- Tabs are a TabBar; Show/Buy/count only on For sale.
- A row too dear dims its price only; count and coin columns align under their headers.
- The two fields are labelled or merged.
- The footer shows the keeper's words at 12 px.
- Mend lists only what can be mended.

## Validation

Shop rule tests with the package; a live check per docs/manual/live-play.md (branch docs/live-play-manual): a shop with a mixed list, Offer, Mend tab.

Source: Fable UI/UX review 2026-11-12, T9. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Handoff / resume

Updated: 2026-11-11 (ThinkPad shop-window session, package FIX.351 + FIX.363 + FIX.456 + FEAT.188)
Commit: branch fix/shop-window-package (Indemma)
MMapper: https://github.com/lachupe/MMapper.git feat/shop-value-mend-resize 041b8120
Implemented: TabBar tabs with the purse beside them; the keeper's filters, the narrowing field (each labelled: Ask the keeper, Narrow), Show, Buy and the count only on For sale; a row too dear dims its price columns only (palette dim, no cool grey); the ceiling's ≤ in its own column, the coins under Gold/Silver/Copper titles, right-aligned; the keeper's words at BODY 12 px; Mend lists only what can be mended or resized. Not done: the inn card's height (the review mentions it; not in this ticket's acceptance).
Validation: MMapper ctest 38/38 on arch (TestTradeLines keeperReplyTest, TestCommandRunner shopValueMendResizeTest); shop_window, trade_windows, inventory_actions, keeper_card, quiet_looks, place_trade, explorer_root smokes pass on arch; live 2026-11-11 with Idwar at The King's Armoury #3887 (sandbox MMapper of the branch, shots arch storage-notes/shop-package-2026-11-11/40-44): TabBar, labelled fields, coins under Gold/Silver/Copper, only prices dimmed, Show/Buy/count on For sale only, window height kept across tabs
Next action: land with the package
Blockers / unverified: the window grows one line when the keeper's words first appear (not a tab change; FIX.451 moves the windows anyway); the inn card is not touched
