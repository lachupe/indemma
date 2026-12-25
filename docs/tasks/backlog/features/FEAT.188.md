---
id: "FEAT.188"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.188 — Mend and resize from the inventory and the right-click menu: a tool dropped on the item, a resize offer when the worn size is wrong, in the armourer's room
## Goal and scope

The user, 2026-11-03: mend (and resize) should be possible from the inventory too: a hammer dropped on the item, or a resize offered when the worn piece is the wrong size, while standing in the armourer's room; both also in the right-click context menu and the actions menu. Today the shop window's Mend and resize tab lists every carried item with Mend and Resize buttons, but MMapper does not run shop.mend and shop.resize yet (they are refused as unsupported), so the buttons do nothing useful.

## Acceptance

- Mend and Resize are verbs of a carried or worn item in the inventory's menu and the right-click menu, offered only in a room with the matching trade (an armourer or weaponsmith: the room's flags) and only where they make sense (Mend where the item is damaged, by its condition words).
- Moved to FEAT.254 (2026-11-11, adviser): dropping a repair tool on an item asks the same Mend; wearing a piece that
  does not fit offers Resize in the armourer's room (both need MUME wording not yet seen).
- MMapper runs shop.mend and shop.resize.

## Validation

MMapper tests for the two requests; a rule test for when each verb is offered; a live pass at the armourer with a damaged item (it costs money: ask the user first).

## Handoff / resume

Updated: 2026-11-11 (ThinkPad shop-window session, package FIX.351 + FIX.363 + FIX.456 + FEAT.188)
Commit: branch fix/shop-window-package (Indemma)
MMapper: https://github.com/lachupe/MMapper.git feat/shop-value-mend-resize 041b8120
Implemented: MMapper runs shop.mend and shop.resize (`mend <item>`, `resize <item>`), the keeper's words as said (their wording is unseen, so nothing judges success; the purse and inventory are read again). One rule, ShopWindow.repair_verbs(): Mend where the condition says worn and the shop deals in the kind, Resize on armour in an armour shop; used by the shop's Mend tab and by the inventory's right-click (actions) menu; a mending quote from an Offer offers Mend whatever the condition (the keeper quoted 2c for a flawless jerkin live). The tool drop and the misfit Resize moved to FEAT.254.
Validation: MMapper ctest 38/38 on arch (TestTradeLines keeperReplyTest, TestCommandRunner shopValueMendResizeTest); shop_window, trade_windows, inventory_actions, keeper_card, quiet_looks, place_trade, explorer_root smokes pass on arch; live 2026-11-11 with Idwar at The King's Armoury #3887 (sandbox MMapper of the branch, shots arch storage-notes/shop-package-2026-11-11/40-44): the Mend tab listed only the jerkin (Resize; the 2c quote from the Offer), not the apples, torches, cup, map or sack; no paid mend or resize (the user's choice). Mend/resize wording taken from the user's MUME logs (keep/info/logs) into MMapper's tests
Next action: land with the package; FEAT.254 for the gestures
Blockers / unverified: a live mend and resize (costs money; ask the user); worn pieces get no verb (the user's logs show `resize`/`mend` on carried things, then `wear`): whether MUME takes a worn one is unchecked

## Refresh 2026-12-22

On main: `repair_verbs()` gives Mend and Resize in the inventory and the shop window. "Next action: land with the package" is over. The gestures are FEAT.254. Open: an independent review, the named check (tests/inventory_actions_smoke.gd), and the live mend and resize, which cost the character money.

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
