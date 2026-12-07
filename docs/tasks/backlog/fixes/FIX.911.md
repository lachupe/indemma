---
id: "FIX.911"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "7364b2cfc82c 2026-12-05"
stage: "user"
stage_note: "verified by shots 2026-12-07: yes. With the swimmer in 11595, the bridge deck 11530 is seen through. 11595-close.png (night, lit by the player) and FIX.904's 11595-close.png (day): the deck'"
---

# FIX.911 — The deck over the body seen through: a room of a storey drawn over the body's room (Tharbad's bridge over Under the Bridge)
## Goal and scope

FIX.908 R6 draws a room of open water with its banks' storey (Storeys.bank_rooms(), MapWindow.shown_storey(), the fact
`window.storeys`). From 11595 Under the Bridge (the Greyflood under Tharbad, storey -1) the bridge deck 11530 (storey 0,
same cell) was then drawn solid over the body from the map's camera. What stands over the body's room is seen through
while the body is there, by the one rule that already saw the bridge through over a swimmer (WallFade.update_bridge(),
DECK_OPACITY 0.17, the user's choice of 2026-09-30): it now also takes every room of a storey drawn over the body's
(up to shown_storey(), read only) whose rectangle shares area with the body's room. Affected by the bank rule: Tharbad
11591-11597 and 11599, Ost-in-Edhil 13392, Lorien 21973 and 22531.

Owned path: src/runtime/world/wall_fade.gd (decks_over(), update_bridge()).

Fact and owner: new: sight.deck_over_body (owner src/runtime/world/wall_fade.gd:decks_over); reads window.storeys.

## Acceptance

- From a room of water under a room of the storey drawn over it (in plan), that room's view is seen through; solid
  again once the body is on it or in water with nothing over it.
- The old cases keep: the bridge over a river placed under it, a deck in the body's cell well over its floor
  (LayoutLand.deck_over(), under_bridge_smoke).
- No storey is decided here: the storeys drawn are MapWindow.shown_storey()'s.

## Validation

tests/bank_storey_smoke.gd (fast, made-up frame: bridge B over river room R2): ok; red with decks_over() limited to the
body's own storey. Related smokes alone with tests/run_all.sh --jobs=1 (logs <storage>/caves/wide5/t1). Real map: a
scratch probe of decks_over() for the affected rooms (not committed: tests guard rules, not map state).

## Decisions and evidence

- The owner is WallFade.update_bridge() (the deck seen through over the body), not WindowRoofs.update_roofs() (the
  lids, which take a roof off whole): a deck over a swimmer was chosen see-through at 17% by the user; one rule for
  every deck, no second fading system.
- Study: <storage>/wide-1203/tharbad2-STATE.md (the hand-over from FIX.908 R6); notes <storage>/caves/wide5/LID.md.

## Handoff / resume

Updated: 2026-12-04 CET
Commit: branch wide5/caves
Implemented: WallFade.decks_over(layout, id, shown) = LayoutLand.deck_over() + the rooms of storeys over the body's up
to shown_storey() sharing area with its rectangle; update_bridge() fades all of them (was one).
Validation: bank_storey_smoke, under_bridge_smoke, horizon_smoke, storeys_below_smoke, window_seen_smoke ok (run_all
--jobs=1, <storage>/caves/wide5/t1); bank_storey_smoke red with decks_over() held to the body's storey
(<storage>/caves/wide5/t1-red). Real-map probe (<storage>/caves/wide5/deck-probe.log): 11595 -> 11530 On the Bridge,
11592 -> 11526 A Small Bridge, 11593 -> 11534 The Stable, 11599 -> 11553 The River Bank, 22531 -> 21972 Fountain Stream;
11591, 11594, 11596, 11597, 13392, 21973: nothing over them.
Next action: after the landing bake, a picture from the water at 11595 (the laptop): the bridge seen through, the body
seen under it.
Blockers / unverified: the picture; the real-map rooms other than Tharbad by probe only.

## Verification 2026-12-07: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11595-play-north.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11595-play-south.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11595-overview.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11595-close.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11530-play-north.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11530-play-south.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11530-overview.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11530-close.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11526-play-north.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11526-play-south.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11526-overview.png
- <keep>/finds/after-pictures/FIX.911/2026-12-07-11526-close.png
