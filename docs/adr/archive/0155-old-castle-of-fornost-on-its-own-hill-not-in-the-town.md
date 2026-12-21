# 0155 — Fornost's Old Castle stands on its own hill west of the town, not inside it
Status: superseded by 0496
Date: 2026-11-28   Decided by: the user
Tags: special-places, models, instances, walls, entrances, land   Tickets: MAPEDIT.1107, MAPEDIT.329   Refines: 0147; applies 0151 and 0154

## The user's words
> old castle is in western room, close to the fornost city, but not inside

(of the town icon's citadel part and the Old Castle, 2026-11-28.) On the land: "Hill stops at ruins". The rule that a hand model is
drawn as told and the land shaped to it is [0151](../0151-a-hand-model-row-is-authoritative.md); Fornost is the first city icon of
[0154](../0154-city-icons-order-fornost-tharbad-bree-rivendell.md).

## Context
The town icon (gems_hand.json `gem.fornost-town`, cell (218,-28)) stood a citadel part inside its walls, while the Old Castle
(`space:the-old-castle`, 45 rooms) was drawn on the hill cell (217,-28) west of it as an overgrown watchtower on a draped plate.
The town's rooms see the castle on its cliff as the citadel: 3851 "On its top lies the even taller tower of the citadel", 3862 "the
high cliff on which the old castle of Fornost is situated", 17856 "A high cliff with a castle on its top blocks your view westwards".
ADR 0147 had put the castle hill on the ruins' south cell; the castle hill is the cell east of them.

## Decision
- The town's icon has no citadel: walls, towers, gate, square and barracks only.
- The Old Castle's outside icon stands on the hill cell (217,-28), between the ruins (216,-27/-28) and the town: its gate wall
  facing west down the old road to the ruins with the dike dug in front of it and a deck across, the citadel's tall tower behind it
  in the north-east, the tallest thing of Fornost, pale Arnor walls round the rest, broken where the rooms say.
- The ruins' outside icon on (216,-27) and (216,-28): the old city wall's north-west corner, the breach, ruined runs, roofless
  houses, an open way in from the west (no door, no gate); no town-house roofs, wattle or bush rows (0147).
- As 0151 has it, the land is shaped to the two icons: the castle's bed at the castle hill's height, the ruins' bed narrower than its
  cells so the hill rises from it; the models are not fitted down.
- A castle's dike before its gate is the land's, dug under the gem's bed (`ditch` on the hand row), not a model.

## Why
The user: the castle is close to the city but not inside it; the rooms' words put it on its own cliff.

## Consequences
gems_hand.json rows `gem.fornost-old-castle` and `gem.fornost-ruins` (parts built per 0088), the citadel part dropped from
`gem.fornost-town`. bake/curtain_walls.py `bare` corners (a building part closes them), socket_fit.ditch_part() (the bed's ditch,
held by hold_beds(), left out of post()'s reading). Refines 0147's line on the outside icon ("the castle hill with gate and round
tower on the south one"). Open: 0151's rule in the fit check (today a hand gem row can still fail R1-R8 and fall back to the old drawing) is
not built by this record; the inside of both instances (battlements, ruined walls,
roofless houses) is a later step.

## Sources
MAPEDIT.1107, MAPEDIT.329; data/overlays/gems_hand.json; data/props/meshy_kits/fornost-ruins-1128.json.
