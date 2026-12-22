# 0171 — Rivendell is shaped from the lore: the trial valley model retired, a deep gorge with falls, parts first, the instance kept
Status: accepted
Date: 2026-11-29   Decided by: the user (via the Cities Icons session)
Tags: cities, icons, water, land, instances, special-places   Tickets: MAPEDIT.903, FIX.308, FEAT.137

## The user's words
> About rivendell - yes, retire the model and i guess prepare the valley according to the lore.

> try to make it higher

(on the depth of the gorge, after the study proposed 20-30 units from rim to river)

> lets first try to place some parts and see how it works out

(on the far-view icon)

The instance was kept on the study's recommendation; the user did not ask to move the valley onto the open land.

## Context
space:rivendell-2's look was the Hi3D trial `assets/town/hi3d/Rivendell_Valley.glb` on the gate cells (386,-76)/(387,-76),
first cut into the land (FIX.308's square pit), then draped (MAPEDIT.903), which the user found "completelly distorted", with
"the water east and watern west is same level. While the rivendell sits on at least two rapids and waterfalls, east and west".
The study (mume3d-knowledge readings/rivendell-2026-11-29/STUDY.md) found the great fall drawn one cell upstream (a 3.2 step at
7065->7064, only foam at the Roaring Waterfall 7136), the South Fork climbing westward round the Ford, and the rapids level.

## Decision
- The trial model is retired as Rivendell's look (space:rivendell-2 loses `model`, `model_rim`, `model_scale`, `footing`; the
  file stays in keep/hi3d as a source; its thing record is `not-needed`).
- The world side follows the rooms' words, in data: the Bruinen runs downhill westward round the Ford (HS.801-808, HS.73-74),
  falls at 7136 (a `fall` fact 7135 to 6969) and steps again at the Rapids (6969 to 6945), LM.rivendell-falls. The water is
  lowered, the banks never raised (0033); the rim rooms (HS.60-72) keep their floors.
- (Superseded in part, the user, 2026-12-22: "The valley is too deep, is a huge cliff (shouldn't be i guess)"; the new shape is FEAT.733.) Depth: as deep as the water may go and still not rise downstream. The aim is about 40 units from rim to river ("several
  hundred feet" at the user's tenth-of-the-feet rule) at the falls, less westward. The pictures decide whether it reads.
- From outside, Rivendell is a composed gem of installed parts (gem.rivendell-house): the Last Homely House on a numeric-level
  shelf of the north bank in the vale cell (386,-76), stairs toward the rim, an Elven arch, and the one railless pale stone
  bridge over the river. No new model, no Meshy spend.
- Rivendell stays an instance (space:rivendell-2): its rooms keep their places, the ways in stay the rims' portals.
- The far-view icon waits until the parts have been seen.

## Why
The user's words above: the model was distorted; the valley should come from the lore; parts first, then judge.

## Consequences
- The depth by data is bounded by the water downstream. With the rims kept and the Bruinen never rising downstream, the
  foot of the falls can sink only to just above the Meeting of the Forks (6303, 8.2, six cells west): this round reaches
  about 12.7 from the Massive Spur (7058, 22.5) to the pool under the falls (6969, 9.8), not 40. More needs either the rims
  and moors raised round the valley or the lower Bruinen sunk all the way down; that is the user's next call, after pictures.
- Refines 0151 (the hand model row): here the hand look is the gem's parts and the land is shaped to the lore, not to a model.
- Follows 0154 (city icons in order); the far icon (HorizonView or a dial class) stays open.

## Sources
MAPEDIT.903, FIX.308; the Rivendell study in mume3d-knowledge (readings/rivendell-2026-11-29: the study, its water and terrain-height tables);
data/overlays/heights_hand.json HS.73-76 and HS.801-808; data/overlays/landmarks_hand.json LM.rivendell-falls;
data/overlays/gems_hand.json gem.rivendell-house; tools/place_by_hand/rivendell_icon_1129.json; the Cities Icons session's
notes, 2026-11-29.
